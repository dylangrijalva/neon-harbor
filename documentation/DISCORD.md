# Sign in with Discord

## Play

Choose **Sign in with Discord** in Central Lobby. On your first visit, choose an in-game name and appearance to reach the lobby. Check the host and application name before approving Discord in your browser. Enter the eight-digit code in the game, or copy the digits and press **F2**, then press **Enter**. The code works once on the original connection. Finish within three minutes. Press **Esc** to cancel.

**Discord pass** means your next room uses the character saved for that Discord account on this host. First-time players start a separate character with their chosen name and appearance. Your guest save, coins, contacts and belongings stay separate. Choose **Sign out of Discord** to switch back to your guest. Changing servers or closing the game also forgets the Discord session on this device. Use the same host and Discord account to recover your traveler on another Mac.

Only enter the code in your game. Never send it to a player or administrator. If you did not initiate the request, close the tab.

## Configure the Rust host

Guest play works without any setup. To enable sign-in, create a confidential application in the [Discord Developer Portal](https://discord.com/developers/applications) and open its OAuth2 settings. Register the exact redirect URI for this host. The game uses the [authorization code flow](https://docs.discord.com/developers/topics/oauth2) and requests only the [identify scope](https://docs.discord.com/developers/resources/user#get-current-user). It never asks for a password, a bot token, access to guilds or access to email.

Set all three variables in the Rust process environment or a private `.env` in its working directory. Use the application ID and the OAuth2 client secret from that application. Keep the secret off client machines, out of source archives and out of logs.

| Variable | Example value or source |
| --- | --- |
| `DISCORD_CLIENT_ID` | Application ID from the portal |
| `DISCORD_CLIENT_SECRET` | Client secret from the portal |
| `DISCORD_REDIRECT_URI` | `https://play.example.org/auth/discord/callback` |

For a local test, register and use `http://127.0.0.1:8787/auth/discord/callback` and connect the game to `127.0.0.1:8787` on that Mac. Use the same spelling on both sides. For public hosting, follow [the TLS guide](../server/hosting.md#remote-host-with-tls) and connect to your DNS name on port 443. Route both WebSocket upgrades and the callback to the same Rust process. Suppress callback query strings in proxy logs. The server needs outbound HTTPS access to Discord. Plain LAN sockets do not offer this sign-in option.

Restart the Rust service after configuration changes. The included Compose file passes the three variables to the game container. Export them in its environment or use `docker compose -p neon-harbor --env-file .env -f server/compose.yml up -d --build` from the project root with your existing project name and domain settings. To disable the feature, clear all three settings and restart.

## Session and protocol notes

1. A dedicated WebSocket sends `discord_start` with protocol version 1 and the callback URI derived from the game host. The server checks it against its configuration and sends `discord_authorize` with an application ID and a random state. The game builds the authorization URL for Discord.
2. The callback consumes the state and the Rust service exchanges Discord's authorization code. It reads the verified user ID once. Only the browser receives the confirmation digits. No Discord token is written to SQLite, included in game messages or stored in the player profile.
3. The server sends `discord_ready`. The same socket gets one `discord_finish` attempt with the digits. Success returns `discord_signed_in` with a fresh game token and the saved in-game name and appearance. The temporary socket closes.
4. The usual `hello` includes `provider` set to `discord` and the game token. SQLite stores hashes for the Discord identity and game token. Each fresh authorization replaces the previous token. Reconnection credentials expire after 12 hours. Existing guest clients can omit `provider`.
5. **Sign out of Discord** sends `discord_signout` with version 1 and the current game token on a temporary socket. The server revokes that session and replies with `discord_signed_out`. Local sign-out still completes if the host is unreachable. The game warns you if revocation could not be confirmed. Signing in again rotates the previous token.

Run `cargo test --locked --manifest-path server-rs/Cargo.toml discord` for the local OAuth fixture, replay and cancellation checks, token expiry and profile recovery. These tests use loopback HTTP, WebSockets and in-memory SQLite. They require no Discord credentials.
