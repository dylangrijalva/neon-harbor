// Native GameMaker sends unframed UTF-8 JSON via network_send_raw on a WebSocket.
mod contacts;
mod discord;
mod hub;
mod protocol;
mod social;
mod storage;
mod world;
use axum::{
    Extension, Json, Router,
    extract::{
        State,
        ws::{CloseFrame, Message, WebSocket, WebSocketUpgrade},
    },
    http::{HeaderMap, StatusCode},
    response::{IntoResponse, Response},
    routing::get,
};
use futures_util::{SinkExt, StreamExt};
use hub::Hub;
use serde_json::{Value, json};
use std::{
    sync::{Arc, Mutex, MutexGuard},
    time::Duration,
};
use tokio::{
    sync::mpsc,
    time::{Instant, MissedTickBehavior, interval, timeout},
};

type Shared = Arc<Mutex<Hub>>;
fn lock(state: &Shared) -> MutexGuard<'_, Hub> {
    state.lock().expect("simulation unavailable")
}
async fn health(State(state): State<Shared>) -> Json<Value> {
    Json(json!({"ok":true,"players":lock(&state).peers.len()}))
}
async fn upgrade(
    ws: WebSocketUpgrade,
    headers: HeaderMap,
    State(state): State<Shared>,
    Extension(discord): Extension<discord::Service>,
) -> Response {
    if let Some(origin) = headers.get("origin") {
        let allowed = std::env::var("ALLOWED_ORIGIN").ok();
        if allowed.as_deref() != origin.to_str().ok() || allowed.is_none() {
            return StatusCode::FORBIDDEN.into_response();
        }
    }
    ws.max_frame_size(4096)
        .max_message_size(4096)
        .on_upgrade(move |socket| session(socket, state, discord))
}
async fn session(socket: WebSocket, state: Shared, discord: discord::Service) {
    let (tx, mut rx) = mpsc::channel::<Message>(64);
    let (mut out, mut incoming) = socket.split();
    let mut id = None;
    let mut budget = 130.0f64;
    let mut last = Instant::now();
    let mut deadline = last + Duration::from_secs(10);
    loop {
        let frame = tokio::select! {
            _ = tokio::time::sleep_until(deadline) => break,
            Some(message) = rx.recv() => {
                let closing = matches!(message, Message::Close(_));
                let sent = timeout(Duration::from_secs(2), out.send(message)).await;
                if closing || !matches!(sent, Ok(Ok(()))) {
                    break;
                }
                continue;
            }
            frame = incoming.next() => frame,
        };
        let bytes = match frame {
            Some(Ok(Message::Text(text))) => text.as_bytes().to_vec(),
            Some(Ok(Message::Binary(bytes))) => bytes.to_vec(),
            Some(Ok(Message::Ping(_) | Message::Pong(_))) => continue,
            _ => break,
        };
        let now = Instant::now();
        budget = (budget + (now - last).as_secs_f64() * 105.).min(130.) - 1.;
        last = now;
        if budget < 0. {
            let _ = out
                .send(Message::Close(Some(CloseFrame {
                    code: 1008,
                    reason: "Message rate".into(),
                })))
                .await;
            break;
        }
        let packet = match protocol::decode(&bytes) {
            Ok(packet) => packet,
            Err(text) => {
                let reply = json!({"t":"error", "text": text, "v": protocol::VERSION});
                let _ = out.send(Message::Text(reply.to_string().into())).await;
                let _ = out
                    .send(Message::Close(Some(CloseFrame {
                        code: 1007,
                        reason: "Bad packet".into(),
                    })))
                    .await;
                break;
            }
        };
        // The sign-in socket never enters the simulation. No game lock is
        // held while the browser or Discord answers.
        if id.is_none()
            && matches!(
                packet["t"].as_str(),
                Some("discord_start" | "discord_signout")
            )
        {
            let response = if packet["t"] == "discord_signout" {
                discord::sign_out(&state, &packet)
            } else {
                discord::sign_in(&discord, &state, &packet, &mut out, &mut incoming).await
            };
            let reply = response.unwrap_or_else(|text| json!({"t":"error", "text":text}));
            let _ = out.send(Message::Text(reply.to_string().into())).await;
            break;
        }
        let mut hub = lock(&state);
        match id {
            Some(player) if hub.owns(player, &tx) => {
                deadline = now + Duration::from_secs(20);
                hub.message(player, &packet);
            }
            Some(_) => (), // A replaced connection drains its queued close.
            None if packet["t"] == "hello" => {
                match hub.login(&packet, tx.clone(), discord.is_some()) {
                    Ok(player) => {
                        id = player;
                        if id.is_some() {
                            deadline = now + Duration::from_secs(20);
                        }
                    }
                    Err(error) => {
                        eprintln!("Login failed: {error}");
                        let reply = json!({"t":"error","text":"Could not load your save."});
                        let _ = tx.try_send(Message::Text(reply.to_string().into()));
                    }
                }
            }
            None => {
                let reply = json!({"t":"error","text":"Send a v1 hello first."});
                let _ = tx.try_send(Message::Text(reply.to_string().into()));
            }
        }
    }
    if let Some(i) = id {
        let mut hub = lock(&state);
        if hub.owns(i, &tx) {
            hub.remove(i);
        }
    }
}
async fn shutdown() {
    let mut term =
        tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate()).unwrap();
    tokio::select! {_=tokio::signal::ctrl_c()=>(),_=term.recv()=>()}
}
#[tokio::main(worker_threads = 2)]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    dotenvy::dotenv().ok();
    let env = |name, default: &str| std::env::var(name).unwrap_or_else(|_| default.to_owned());
    let host = env("HOST", "127.0.0.1");
    let port = env("PORT", "8787").parse::<u16>()?;
    let listener = tokio::net::TcpListener::bind((host.as_str(), port)).await?;
    let state = Arc::new(Mutex::new(Hub {
        peers: Default::default(),
        rooms: Default::default(),
        store: storage::Store::open(&env("DB_PATH", ".local/neon-harbor.sqlite"))?,
        tick: 0,
        rate: env("CALENDAR_RATE", "1").parse::<u64>()?.clamp(1, 120),
    }));
    let app = routes(state.clone(), discord::Discord::from_env()?);
    let simulation = state.clone();
    let timer = tokio::spawn(async move {
        let mut every = interval(Duration::from_secs_f64(1. / 30.));
        every.set_missed_tick_behavior(MissedTickBehavior::Skip);
        loop {
            every.tick().await;
            lock(&simulation).step();
        }
    });
    println!("Neon Harbor listening on {}", listener.local_addr()?);
    axum::serve(listener, app)
        .with_graceful_shutdown(shutdown())
        .await?;
    timer.abort();
    let mut hub = lock(&state);
    for id in hub.peers.keys().copied().collect::<Vec<_>>() {
        hub.peers[&id].close(1001, "Server stopping");
        hub.remove(id);
    }
    Ok(())
}

fn routes(state: Shared, discord: discord::Service) -> Router {
    Router::new()
        .route("/health", get(health))
        .route("/", get(upgrade))
        .route("/ws", get(upgrade))
        .route(discord::CALLBACK, get(discord::callback))
        .layer(Extension(discord))
        .with_state(state)
}
