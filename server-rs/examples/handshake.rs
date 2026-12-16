// Diagnostic peer for early runtime compatibility checks. It never reads or saves a profile.
use axum::{
    Router,
    extract::ws::{Message, WebSocketUpgrade},
    routing::get,
};
#[allow(dead_code)]
#[path = "../src/protocol.rs"]
mod protocol;
#[tokio::main]
async fn main() {
    let app = Router::new().route(
        "/",
        get(|ws: WebSocketUpgrade| async {
            ws.on_upgrade(|mut socket| async move {
                if let Some(Ok(m)) = socket.recv().await {
                    let check = protocol::decode(&m.into_data());
                    let text = match check {
                        Ok(m) if m["t"] == "hello" => "GameMaker and Rust negotiated v1.",
                        Err(e) => e,
                        _ => "Expected hello.",
                    };
                    println!("{text}");
                    let _ = socket
                        .send(Message::Text(
                            serde_json::json!({"t":"error","text":text})
                                .to_string()
                                .into(),
                        ))
                        .await;
                    tokio::time::sleep(std::time::Duration::from_millis(500)).await;
                }
            })
        }),
    );
    axum::serve(
        tokio::net::TcpListener::bind("127.0.0.1:9882")
            .await
            .unwrap(),
        app,
    )
    .await
    .unwrap();
}
