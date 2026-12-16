// Local OAuth fixture. No external credentials, live Discord users or persistent database.
use super::*;
use crate::{hub::Hub, routes, storage::Store};
use axum::{
    Form, Json, Router,
    http::HeaderMap,
    routing::{get, post},
};
use tokio::net::{TcpListener, TcpStream};
use tokio_tungstenite::{
    MaybeTlsStream, WebSocketStream, connect_async, tungstenite::Message as Frame,
};

type Game = WebSocketStream<MaybeTlsStream<TcpStream>>;

async fn spawn(app: Router) -> String {
    let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    tokio::spawn(async move { axum::serve(listener, app).await.unwrap() });
    address.to_string()
}

const REDIRECT: &str = "https://game.example/auth/discord/callback";

async fn server(enabled: bool) -> String {
    let service = if enabled {
        let mut config = Discord::new("42".into(), "fixture".into(), REDIRECT.into()).unwrap();
        let mock = Router::new()
            .route(
                "/oauth2/token",
                post(|Form(fields): Form<HashMap<String, String>>| async move {
                    assert_eq!(fields["client_id"], "42");
                    assert_eq!(fields["client_secret"], "fixture");
                    assert_eq!(fields["grant_type"], "authorization_code");
                    assert_eq!(fields["redirect_uri"], REDIRECT);
                    if fields["code"] != "approval" {
                        return StatusCode::UNAUTHORIZED.into_response();
                    }
                    Json(json!({"access_token":"mock", "refresh_token":"private"})).into_response()
                }),
            )
            .route(
                "/users/@me",
                get(|headers: HeaderMap| async move {
                    assert_eq!(headers[header::AUTHORIZATION], "Bearer mock");
                    Json(json!({"id":"123456789123456789", "username":"private"}))
                }),
            );
        config.api_base = format!("http://{}", spawn(mock).await);
        Some(Arc::new(config))
    } else {
        None
    };
    let hub = Arc::new(Mutex::new(Hub {
        peers: Default::default(),
        rooms: Default::default(),
        store: Store::open(":memory:").unwrap(),
        tick: 0,
        rate: 1,
    }));
    spawn(routes(hub, service)).await
}

async fn read(game: &mut Game) -> Value {
    let raw = timeout(Duration::from_secs(5), game.next())
        .await
        .unwrap()
        .unwrap()
        .unwrap();
    let text = raw.into_text().unwrap();
    for secret in ["mock", "private", "fixture", "123456789123456789"] {
        assert!(!text.contains(secret));
    }
    serde_json::from_str(&text).unwrap()
}

async fn request(game: &mut Game, packet: Value) -> Value {
    game.send(Frame::Text(packet.to_string().into()))
        .await
        .unwrap();
    read(game).await
}

async fn connect(address: &str) -> Game {
    connect_async(format!("ws://{address}/ws")).await.unwrap().0
}

async fn start(address: &str, redirect: &str) -> (Game, Value) {
    let mut game = connect(address).await;
    let reply = request(
        &mut game,
        json!({"t":"discord_start", "v":1, "redirect":redirect}),
    )
    .await;
    (game, reply)
}

async fn browser(address: &str, state: &str, params: &str) -> reqwest::Response {
    reqwest::get(format!("http://{address}{CALLBACK}?state={state}&{params}"))
        .await
        .unwrap()
}

async fn confirm(address: &str, correct: bool) -> Value {
    let (mut game, auth) = start(address, REDIRECT).await;
    assert_eq!(auth["t"], "discord_authorize");
    let state = auth["state"].as_str().unwrap();
    assert_eq!(state.len(), 64);
    let duplicate = browser(address, state, "code=approval&code=duplicate").await;
    assert_eq!(duplicate.status(), StatusCode::BAD_REQUEST);
    let page = browser(
        address,
        state,
        "code=approval&iss=https%3A%2F%2Fdiscord.com",
    )
    .await;
    assert_eq!(page.status(), StatusCode::OK);
    assert_eq!(page.headers()["cache-control"], "no-store");
    let html = page.text().await.unwrap();
    let pin = html
        .split_once("<h2>")
        .unwrap()
        .1
        .split_once("</h2>")
        .unwrap()
        .0;
    assert_eq!(pin.len(), 8);
    assert!(pin.bytes().all(|c| c.is_ascii_digit()));
    assert_eq!(
        browser(address, state, "code=approval").await.status(),
        StatusCode::BAD_REQUEST
    );
    assert_eq!(read(&mut game).await, json!({"t":"discord_ready"}));
    request(
        &mut game,
        json!({"t":"discord_finish","pin":if correct {pin}else{"wrong"}}),
    )
    .await
}

#[tokio::test]
async fn discord_websocket_to_browser_to_saved_traveler() {
    let address = server(true).await;
    assert_eq!(confirm(&address, false).await["t"], "error");
    let signed = confirm(&address, true).await;
    assert_eq!(signed["t"], "discord_signed_in");
    let mut game = connect(&address).await;
    let login = json!({"t":"hello","v":1,"name":"Pip","room":"public","provider":"discord","token":signed["token"]});
    let first = request(&mut game, login.clone()).await;
    assert_eq!(first["t"], "welcome");
    let new = confirm(&address, true).await;
    assert_eq!(new["name"], "Pip");
    assert_ne!(new["token"], signed["token"]);
    let mut again = connect(&address).await;
    assert_eq!(
        request(&mut again, login.clone()).await["reason"],
        "discord_expired"
    );
    let mut refreshed = login;
    refreshed["token"] = new["token"].clone();
    assert_eq!(request(&mut again, refreshed).await["id"], first["id"]);
}

#[tokio::test]
async fn signout_only_revokes_the_current_discord_token() {
    let address = server(true).await;
    let first = confirm(&address, true).await;
    let latest = confirm(&address, true).await;
    let login = json!({"t":"hello","v":1,"name":"Pip","room":"public","provider":"discord","token":latest["token"]});
    let logout = |token: &Value| json!({"t":"discord_signout","v":1,"token":token});
    let stale = request(&mut connect(&address).await, logout(&first["token"])).await;
    assert_eq!(stale["t"], "discord_signed_out");
    let mut current = connect(&address).await;
    assert_eq!(request(&mut current, login.clone()).await["t"], "welcome");
    let malformed = request(&mut connect(&address).await, logout(&json!("no"))).await;
    assert_eq!(malformed["t"], "error");
    let signed_out = request(&mut connect(&address).await, logout(&latest["token"])).await;
    assert_eq!(signed_out["t"], "discord_signed_out");
    let expired = request(&mut connect(&address).await, login).await;
    assert_eq!(expired["reason"], "discord_expired");
    let mut guest = connect(&address).await;
    let mut hello = json!({"t":"hello","v":1,"name":"Mica","room":"public"});
    let profile = request(&mut guest, hello.clone()).await;
    request(&mut connect(&address).await, logout(&profile["token"])).await;
    hello["token"] = profile["token"].clone();
    assert_eq!(
        request(&mut connect(&address).await, hello).await["id"],
        profile["id"]
    );
}

#[test]
fn closed_or_timed_out_sockets_release_challenge_slots() {
    let discord = Discord::new("42".into(), "fixture".into(), REDIRECT.into()).unwrap();
    let mut pending = Vec::new();
    for _ in 0..MAX_CHALLENGES {
        pending.push(discord.begin().unwrap());
    }
    assert!(discord.begin().is_err());
    let (old_state, receiver) = pending.pop().unwrap();
    drop(receiver);
    assert!(discord.begin().is_ok());
    assert!(!discord.challenges.lock().unwrap().contains_key(&old_state));
}

#[tokio::test]
async fn disabled_host_invalid_state_denial_and_token_failure() {
    let disabled = server(false).await;
    assert_eq!(start(&disabled, REDIRECT).await.1["text"], DISABLED);
    let address = server(true).await;
    assert_eq!(
        start(&address, "https://another.example").await.1["t"],
        "error"
    );
    assert_eq!(
        browser(&address, "unknown", "code=approval").await.status(),
        StatusCode::BAD_REQUEST
    );
    for params in [
        "error=access_denied",
        "iss=untrusted&code=approval",
        "code=invalid",
    ] {
        let (mut game, auth) = start(&address, REDIRECT).await;
        let response = browser(&address, auth["state"].as_str().unwrap(), params).await;
        assert!(!response.status().is_success());
        assert_eq!(read(&mut game).await["t"], "error");
    }
}

#[test]
fn callback_accepts_only_supported_secure_or_loopback_urls() {
    let valid = |url: &str| Discord::new("42".into(), "fixture".into(), url.into()).is_ok();
    assert!(valid("http://127.0.0.1:8787/auth/discord/callback"));
    assert!(valid(REDIRECT));
    for url in [
        "http://public.example/auth/discord/callback",
        "https://host.example/other",
        "https://name@host.example/auth/discord/callback",
        "https://host.example/auth/discord/callback?extra=1",
    ] {
        assert!(!valid(url));
    }
}
