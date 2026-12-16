//! Browser authorization is tied to one short-lived game socket. The web
//! callback never sees a profile token and the game never sees a Discord token.
use crate::{Shared, lock, protocol, storage::random_key};
use axum::{
    Extension,
    extract::{
        Query,
        rejection::QueryRejection,
        ws::{Message, WebSocket},
    },
    http::{StatusCode, header},
    response::{Html, IntoResponse, Response},
};
use futures_util::{
    SinkExt, StreamExt,
    stream::{SplitSink, SplitStream},
};
use rand::Rng;
use reqwest::{Client, Url};
use serde_json::{Value, json};
use std::{
    collections::HashMap,
    env,
    sync::{Arc, Mutex},
    time::Duration,
};
use tokio::{
    sync::{Semaphore, oneshot},
    time::timeout,
};

pub const CALLBACK: &str = "/auth/discord/callback";
const SIGN_IN_WINDOW: Duration = Duration::from_secs(180);
const MAX_CHALLENGES: usize = 64;
const FAILED: &str = "Discord sign-in failed. Please try again.";
const DISABLED: &str = "This host has not enabled Discord sign-in.";

type Outgoing = SplitSink<WebSocket, Message>;
type Incoming = SplitStream<WebSocket>;
type Challenge = oneshot::Sender<Option<Confirmation>>;
pub type Service = Option<Arc<Discord>>;

struct Confirmation {
    discord_id: String,
    pin: String,
}

#[derive(serde::Deserialize)]
pub struct CallbackParams {
    state: String,
    code: Option<String>,
    error: Option<String>,
    iss: Option<String>,
}

pub struct Discord {
    client_id: String,
    client_secret: String,
    redirect: String,
    api_base: String,
    http: Client,
    active: Semaphore,
    challenges: Mutex<HashMap<String, Challenge>>,
}

impl Discord {
    pub fn from_env() -> Result<Service, &'static str> {
        let var = |name| env::var(name).unwrap_or_default();
        let id = var("DISCORD_CLIENT_ID");
        let secret = var("DISCORD_CLIENT_SECRET");
        let redirect = var("DISCORD_REDIRECT_URI");
        if id.is_empty() && secret.is_empty() && redirect.is_empty() {
            return Ok(None);
        }
        Self::new(id, secret, redirect).map(|config| Some(Arc::new(config)))
    }

    fn new(
        client_id: String,
        client_secret: String,
        redirect: String,
    ) -> Result<Self, &'static str> {
        let invalid = "Set DISCORD_CLIENT_ID, DISCORD_CLIENT_SECRET and a valid DISCORD_REDIRECT_URI. See documentation/DISCORD.md.";
        let url = Url::parse(&redirect).map_err(|_| invalid)?;
        let local = matches!(url.host_str(), Some("127.0.0.1" | "localhost"));
        let transport_ok = match url.scheme() {
            "http" => local && url.port_or_known_default() != Some(443),
            "https" => url.port_or_known_default() == Some(443),
            _ => false,
        };
        if !transport_ok
            || url.path() != CALLBACK
            || url.query().is_some()
            || url.fragment().is_some()
            || !url.username().is_empty()
            || url.password().is_some()
            || !snowflake(&client_id)
            || client_secret.trim().is_empty()
        {
            return Err(invalid);
        }
        let http = Client::builder()
            .redirect(reqwest::redirect::Policy::none())
            .timeout(Duration::from_secs(10))
            .user_agent("NeonHarbor/1.0")
            .build()
            .map_err(|_| "Failed to initialize Discord HTTPS client.")?;
        Ok(Self {
            client_id,
            client_secret,
            redirect: url.to_string(),
            api_base: "https://discord.com/api/v10".into(),
            http,
            active: Semaphore::new(MAX_CHALLENGES),
            challenges: Mutex::default(),
        })
    }

    fn begin(&self) -> Result<(String, oneshot::Receiver<Option<Confirmation>>), &'static str> {
        let mut challenges = self.challenges.lock().unwrap();
        challenges.retain(|_, sender| !sender.is_closed());
        if challenges.len() >= MAX_CHALLENGES {
            return Err("Discord sign-in is busy. Try later.");
        }
        let state = random_key();
        let (sender, receiver) = oneshot::channel();
        challenges.insert(state.clone(), sender);
        Ok((state, receiver))
    }

    // Read identity once. Neither access/refresh tokens nor Discord names
    // are retained, returned to the client, or included in error messages.
    async fn identify(&self, code: &str) -> Option<String> {
        let tokens: Value = self
            .http
            .post(format!("{}/oauth2/token", self.api_base))
            .form(&[
                ("client_id", self.client_id.as_str()),
                ("client_secret", self.client_secret.as_str()),
                ("grant_type", "authorization_code"),
                ("code", code),
                ("redirect_uri", self.redirect.as_str()),
            ])
            .send()
            .await
            .ok()?
            .error_for_status()
            .ok()?
            .json()
            .await
            .ok()?;
        let profile: Value = self
            .http
            .get(format!("{}/users/@me", self.api_base))
            .bearer_auth(tokens["access_token"].as_str()?)
            .send()
            .await
            .ok()?
            .error_for_status()
            .ok()?
            .json()
            .await
            .ok()?;
        let id = profile["id"].as_str()?;
        snowflake(id).then(|| id.to_owned())
    }

    async fn authorize(
        &self,
        outgoing: &mut Outgoing,
        incoming: &mut Incoming,
    ) -> Result<String, &'static str> {
        let (state, mut response) = self.begin()?;
        let request = json!({"t":"discord_authorize","state":state,"clientId": self.client_id});
        outgoing
            .send(Message::Text(request.to_string().into()))
            .await
            .map_err(|_| FAILED)?;
        // A closed socket invalidates the pending authorization. Receiving an
        // OAuth callback alone cannot sign in whoever created the original URL.
        let confirmation = tokio::select! {
            reply = &mut response => reply.ok().flatten().ok_or(FAILED)?,
            _ = next_packet(incoming) => return Err(FAILED),
        };
        outgoing
            .send(Message::Text(
                json!({"t":"discord_ready"}).to_string().into(),
            ))
            .await
            .map_err(|_| FAILED)?;
        let packet = next_packet(incoming).await.ok_or(FAILED)?;
        if packet["t"] != "discord_finish" || packet["pin"] != confirmation.pin {
            return Err("Incorrect sign-in code. Start again.");
        }
        Ok(confirmation.discord_id)
    }
}

fn snowflake(id: &str) -> bool {
    id.bytes().all(|c| c.is_ascii_digit()) && id.parse::<u64>().is_ok_and(|n| n > 0)
}

async fn next_packet(incoming: &mut Incoming) -> Option<Value> {
    while let Some(Ok(message)) = incoming.next().await {
        return match message {
            Message::Text(text) => protocol::decode(text.as_bytes()).ok(),
            Message::Binary(bytes) => protocol::decode(&bytes).ok(),
            Message::Pong(_) | Message::Ping(_) => continue,
            Message::Close(_) => None,
        };
    }
    None
}

pub async fn sign_in(
    service: &Service,
    hub: &Shared,
    start: &Value,
    outgoing: &mut Outgoing,
    incoming: &mut Incoming,
) -> Result<Value, &'static str> {
    let discord = service.as_ref().ok_or(DISABLED)?;
    // The client derives the callback host from the connected WS address.
    // No untrusted game host can choose an arbitrary URL for the browser.
    if start["redirect"] != discord.redirect {
        return Err("Use this host's registered Discord sign-in address.");
    }
    // Keep the concurrency bound while exchanging the code and waiting for
    // the PIN too, after the callback has consumed its entry in challenges.
    let _slot = discord
        .active
        .try_acquire()
        .map_err(|_| "Discord sign-in is busy. Try later.")?;
    let id = timeout(SIGN_IN_WINDOW, discord.authorize(outgoing, incoming))
        .await
        .map_err(|_| "Discord sign-in timed out.")??;
    lock(hub)
        .discord_profile(&id)
        .map_err(|_| "Could not load your Discord profile.")
}

pub fn sign_out(hub: &Shared, request: &Value) -> Result<Value, &'static str> {
    let token = request["token"].as_str().unwrap_or_default();
    if token.len() != 64 || !token.bytes().all(|b| b.is_ascii_hexdigit()) {
        return Err("Invalid session token.");
    }
    lock(hub)
        .sign_out_discord(token)
        .map_err(|_| "Could not end this session.")?;
    Ok(json!({"t":"discord_signed_out"}))
}

pub async fn callback(
    Extension(service): Extension<Service>,
    params: Result<Query<CallbackParams>, QueryRejection>,
) -> Response {
    let Some(discord) = service else {
        return StatusCode::NOT_FOUND.into_response();
    };
    let Ok(Query(params)) = params else {
        return page(
            StatusCode::BAD_REQUEST,
            "Invalid sign-in link. Return to Neon Harbor.",
        );
    };
    // Consume state exactly once, including denial. Release the lock before any await.
    let challenge = discord.challenges.lock().unwrap().remove(&params.state);
    let Some(mut sender) = challenge.filter(|sender| !sender.is_closed()) else {
        return page(
            StatusCode::BAD_REQUEST,
            "That sign-in link expired. Start again in Neon Harbor.",
        );
    };
    let code = params
        .code
        .as_deref()
        .filter(|code| !code.is_empty() && code.len() <= 1024);
    let issuer_ok = params
        .iss
        .is_none_or(|issuer| issuer == "https://discord.com");
    let Some(code) = code.filter(|_| issuer_ok && params.error.is_none()) else {
        let _ = sender.send(None);
        return page(
            StatusCode::BAD_REQUEST,
            "Sign-in cancelled. Return to Neon Harbor.",
        );
    };
    let identity = tokio::select! {
        _ = sender.closed() => return page(StatusCode::GONE, "Sign-in expired. Return to Neon Harbor."),
        result = discord.identify(code) => result,
    };
    let Some(discord_id) = identity else {
        let _ = sender.send(None);
        return page(StatusCode::BAD_GATEWAY, FAILED);
    };
    let pin = format!("{:08}", rand::rng().random_range(0..100_000_000u32));
    if sender
        .send(Some(Confirmation {
            discord_id,
            pin: pin.clone(),
        }))
        .is_err()
    {
        return page(StatusCode::GONE, "Sign-in expired. Return to Neon Harbor.");
    }
    page(
        StatusCode::OK,
        &format!(
            "Type this code in your game window.<h2>{pin}</h2>Never share this code. If you did not start sign-in, close this tab."
        ),
    )
}

// Only fixed strings and server-generated decimal digits are interpolated.
fn page(status: StatusCode, message: &str) -> Response {
    let html = format!(
        r#"<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>Neon Harbor · Discord</title>
<style>body{{background:#0c0e25;color:#fff6cb;font:18px/1.6 monospace;max-width:31rem;margin:12vh auto;padding:1rem}}h1{{color:#86e3b6}}h2{{font-size:2rem;letter-spacing:.15em;color:#fec367}}</style>
<main><h1>Neon Harbor</h1>{message}</main></html>"#
    );
    (status, [
        (header::CACHE_CONTROL, "no-store"),
        (header::REFERRER_POLICY, "no-referrer"),
        (header::CONTENT_SECURITY_POLICY, "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'"),
    ], Html(html)).into_response()
}

#[cfg(test)]
mod tests;
