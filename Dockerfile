FROM rust:1.94-slim-bookworm AS builder
WORKDIR /app
COPY server-rs/Cargo.toml server-rs/Cargo.lock ./server-rs/
COPY server-rs/src ./server-rs/src
COPY data/world.json data/buildings.json data/tilemaps.json data/bellwake.json ./data/
RUN cargo build --locked --release --manifest-path server-rs/Cargo.toml

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/* && mkdir /saves && chown 1000:1000 /saves
COPY --from=builder /app/server-rs/target/release/harbor-server /usr/local/bin/harbor-server
ENV HOST=0.0.0.0 PORT=8787 DB_PATH=/saves/neon-harbor.sqlite
EXPOSE 8787
VOLUME /saves
USER 1000:1000
HEALTHCHECK --interval=5s --timeout=3s CMD curl -fsS "http://127.0.0.1:${PORT}/health" || exit 1
ENTRYPOINT ["harbor-server"]
