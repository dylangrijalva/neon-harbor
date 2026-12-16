# Running the Neon Harbor server

## Host from the Mac app

Open Neon Harbor.app and select **Host on LAN**. Copy the address shown, then choose **Start LAN host**. This mode binds the Rust server to all IPv4 interfaces. Use it only on a trusted network. If macOS asks, allow incoming connections. A friend on the same network chooses **Join a friend**, types the address, and joins your public world or enters your six-character private code. A guest Wi-Fi network with device isolation can prevent direct connections. Quit the host game to stop the server.

## Run a separate Rust host

From the project root use Rust 1.94.1 with Cargo and a C compiler. The release build includes SQLite. The development ZIP has a prebuilt Apple Silicon service in `Neon Harbor.app/Contents/Resources/harbor-server`. Use a separate terminal to keep the world running after the host player leaves.

```sh
cargo build --locked --release --manifest-path server-rs/Cargo.toml
HOST=127.0.0.1 PORT=8787 DB_PATH=.local/neon-harbor.sqlite bash tools/server.sh
```

The default endpoints are `ws://127.0.0.1:8787/ws` for gameplay and `http://127.0.0.1:8787/health` for the player count. You can copy `.env.example` to `.env` to change defaults. Process variables take precedence. For LAN hosting set HOST to this Mac's LAN address, allow TCP 8787 through its firewall and tell both players to use the same address. Choose **Join a friend** on the host Mac too if you have already started the server manually. Plain WS carries the session token, voice and chat in cleartext. Use WSS over public networks.

The service maintains one authoritative simulation per process. Keep one instance with its own persistent storage. A private room code grants access to that room. It does not authenticate an individual. A profile token resumes a character and replaces that character's previous connection. Do not share or log tokens. The server stores a SHA-256 digest instead of the token itself. The profile survives server restarts. Chat, weather, room occupancy and active arcade attempts are ephemeral.

## Optional Discord sign-in

The game supports guest play with no credentials configured. Follow the [Discord setup guide](../documentation/DISCORD.md) to let players recover a separate character on this host with a verified Discord account. Keep the application secret on the Rust host. Send `/auth/discord/callback` to the same instance as WebSocket traffic and exclude query strings from access logs. Use loopback for local development or HTTPS and WSS on port 443 for a public host.

## Remote host with TLS

Use a host with Docker and the Compose plugin, a DNS hostname pointing to that host and inbound TCP ports 80 and 443. Run these commands from the project root, replacing the example hostname.

```sh
export HARBOR_DOMAIN=play.example.org
docker compose -p neon-harbor -f server/compose.yml up -d --build --wait
curl --fail "https://$HARBOR_DOMAIN/health"
```

The proxy terminates TLS and routes WebSocket upgrades to the game process. See [Caddy automatic HTTPS](https://caddyserver.com/docs/automatic-https) and [reverse proxy documentation](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy). Wait for the certificate to issue before connecting. Use the host name with a WSS-capable client on port 443. The endpoint accepts both / and /ws. In the Mac launcher choose **Join a friend** and enter `play.example.org:443` with your real DNS name. The client selects WSS on port 443. No special URL handler is required. On a home network, forward inbound TCP 80 and 443 to the proxy and point DNS to a reachable public IP. If your ISP uses carrier-grade NAT, use a reachable VPS or a mutually trusted private network. Keep port 8787 behind the proxy. One server owns the SQLite file at a time. Do not expose that file or your player tokens. This friends-and-family server still accepts guests when Discord is enabled. Room codes control access to individual rooms. The service includes no staff moderation tools or uptime guarantee.

Keep the named volumes. The profiles volume stores game data and the TLS volume holds certificates. To take a consistent backup, stop the game process, copy the entire /saves directory to an unused destination and restart the service.

```sh
docker compose -p neon-harbor -f server/compose.yml stop game
docker compose -p neon-harbor -f server/compose.yml cp game:/saves ./harbor-backup
docker compose -p neon-harbor -f server/compose.yml start game
```

For a local verification of both containers, run `npm run test:tls` with Docker running. It binds ephemeral ports on loopback and checks the HTTPS health route and WSS login using a short-lived test stack. Only the test processes trust its local CA. The script removes its own containers and volumes afterwards. This test cannot verify a public DNS record, public certificate or external reachability.

Run `npm test` for protocol and gameplay checks. Run `npm run test:load` for 16 WebSocket peers moving for eight seconds on loopback. The load harness measures server traffic and timing. Rendering performance must be measured separately in the Mac game.
