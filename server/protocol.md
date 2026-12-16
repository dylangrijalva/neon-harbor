# Neon Harbor protocol v1

The native Mac client connects to the Rust service over WebSocket. The default development endpoint is `ws://127.0.0.1:8787/`. Both `/` and `/ws` accept upgrades. In the Mac app enter a host or `host:port`. Port 443 selects secure WebSocket. Other ports select plain WS. Use WSS through a TLS proxy for remote play. See [hosting](hosting.md).

## Framing and version negotiation

Each WebSocket message contains one UTF-8 JSON object. GameMaker uses `network_connect_raw_async`, `buffer_text` and `network_send_raw` with `network_send_text`. No GameMaker packet header, newline or length prefix is required. The server also accepts binary JSON and strips one optional trailing NUL. Its replies are text. Client messages and individual client frames are limited to 4,096 bytes. Server snapshots can be larger.

Every message requires a string `t`. Start a gameplay connection with `hello` and numeric `v` equal to 1. The optional [Discord sign-in flow](../documentation/DISCORD.md#session-and-protocol-notes) uses a separate temporary socket for `discord_start` or `discord_signout`, also with `v` equal to 1. The server confirms the selected version in `welcome`. Check that version before processing the session. Subsequent messages may omit `v`. If present, it must equal 1. Integral JSON numbers such as `1.000000` are accepted. Ignore unknown fields.

Example request for a private room and illustrative response, sent separately. The token below is an example only.

```json
{"t":"hello","v":1,"room":"create","name":"Jun","look":[0,1,2,3,4,5,4,3,2,1,0],"token":""}
```

```json
{"t":"welcome","v":1,"id":42,"room":"QJ7P8T","token":"0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"}
```

- Set `room` to `public`, `create` or an existing six-character room code. Code lookup trims whitespace and folds to uppercase. Each room allows 16 connected players.
- Send a nonempty display name for a new profile. Names are normalized to Unicode NFKC, filtered and truncated to 18 Unicode scalar values. `look` is optional. Send eleven integers from 0 through 5 for skin, hairstyle, hair color, eyes, shirt, jacket, pants, shoes, hat, accessory and backpack. The server enforces purchases for hat 5 and accessory 5. Use the accepted appearance in the snapshot.
- Keep the 64-hex-character bearer token private. Share the host and room code only. Reconnect with the returned token and actual room code. Omit name and look to keep saved values. For guest play, omit `provider` or use `guest`. An unknown guest token starts a new profile if a valid name is provided. For Discord characters send `provider` set to `discord` and the game token from `discord_signed_in`. Invalid or expired Discord credentials return an error with reason `discord_expired`, so the game can offer sign-in again. A successful reconnect restores the numeric player ID, saved position, progress and social preferences. Restart input sequencing for the new connection.
- A second login using the same profile replaces the earlier session. The old socket receives `{"t":"replaced"}` and close code 4001. Stop automatic retries on that socket. Closing a socket leaves the room.

Send the handshake within 10 seconds. After login, send valid application traffic at least once every 20 seconds, including while idle. A numeric `{"t":"ping","at":1234}` receives `{"t":"pong","at":1234}`. Measure elapsed time using the same local clock. WebSocket control pings do not refresh the application deadline.

A malformed JSON message, missing string type or incompatible version produces `{"t":"error","v":1,"text":"..."}` followed by close code 1007 when the transport permits. An oversized frame may terminate earlier. Failed room or name checks return an error without creating a session. Invalid gameplay parameters are ignored or produce a notice. The inbound budget starts at 130 messages and refills at 105 per second up to 130. Exhaustion closes with 1008. A server shutdown may close with 1001.

## Client messages

Every row specifies fields in addition to `t`. Coordinates, indices and IDs are numbers. Indexing starts at zero.

| Type | Fields | Effect |
|---|---|---|
| `input` | `seq` nonnegative increasing integer, `dx`, `dy` numbers in [-1,1], `sprint` boolean or 0/1 | Send a direction per 30 Hz step. The server normalizes nonzero vectors to 2 pixels per tick walking or 4 sprinting. Send zeros to stop. |
| `interact` | None | E at a door, exit, stair, counter, evening shortcut, relay, ferry, resident or challenger. |
| `spar` | `move` string, `round` integer for a cue response | Send `start`, `leave` or the indicated response during a [Bellwake bout](#bellwake-bay). |
| `action` | None | F performs the contextual action advertised by the snapshot. |
| `choice` | `id` integer from the dialogue, `choice` integer | Select the indexed response from the current dialogue. |
| `travel` | `d` integer 0 through 7 | Join the next synchronized train to the district. |
| `use` | `item` string | Use an item by its exact inventory name. |
| `wallet` | None | Request the signed-in character's six most recent transactions. Send when opening the wallet and after a balance change while it is open. |
| `look` | `look` array | Replace the eleven appearance slots. |
| `emote` | `emote` string | Play a gesture, cancel it or offer or accept a high-five. |
| `chat` | `text` string, optional `channel` string | Send to `nearby` or `session`, defaulting to session. |
| `contact` | `id` and `op` | Request, accept or remove a contact. See [Harbor Chat](../documentation/CONTACTS.md). |
| `dm` | `id` and `text` | Send a private message to a mutually accepted contact in the same room. |
| `social` | `id` of an online player or saved contact, `mode` string | Persist `mute`, `block` or `clear` for that player. |
| `listen` | `enabled` boolean | Enable or disable voice routing for this connection. Default off. |
| `voice` | `data` string | Send a single base64 PCM chunk while enabled. |
| `ping` | `at` number | Request an application-level round trip. |

Example movement, interaction and reply messages. Each line occupies a separate WebSocket message.

```jsonl
{"t":"input","seq":21,"dx":-1,"dy":1,"sprint":true}
{"t":"input","seq":22,"dx":0,"dy":0,"sprint":false}
{"t":"interact"}
{"t":"choice","id":-39,"choice":0}
{"t":"travel","d":0}
```

## State and reconciliation

The server advances at 30 Hz and sends a full `state` snapshot every two ticks, nominally 15 Hz. It processes at most one movement command per tick, ignores old or duplicate sequences and keeps the most recent six queued commands. Missing inputs leave the player stationary. Clients send intent. The server computes position, scene, collision, inventory, prices, rewards and shared state.

Reconcile local prediction from the actor with the ID in `welcome`. Drop pending inputs with `seq <= ack`, reset to authoritative coordinates and replay the remaining inputs. On district or floor changes discard local predictions and the old interpolation history. Interpolate remote actors by ID only within the current scene. Each snapshot stands alone, including after a missed update or late join.

| State fields | Types and meaning |
|---|---|
| `t`, `tick`, `ack` | Literal `state`, server simulation tick and latest consumed or discarded input sequence. Initial ack is zero. Start at sequence 1. |
| `minutes`, `weather`, `nextWeather`, `blend`, `event`, `signal` | Fractional minutes after midnight, two weather strings, transition factor 0 through 1, event string and traffic signal string. |
| `online` | All room members. Each has numeric `id`, string `name`, numeric `d` and `inside`, and `look` array. The receiving player's saved `social` value, if present, is `mute` or `block`. |
| `players`, `npcs` | Local actor arrays. Each actor includes identity fields plus numeric `x`, `y`, `dir`, `dx`, `dy`, boolean `sprint`, and strings `emote`, `chat`. NPCs have negative IDs and a string `job`. Directions are GameMaker degrees, with right 0 and up 90. |
| `doors`, `occupancy` | Six booleans for ground doors open in the current district and six integer occupant counts including both floors of each building. A door opens for 45 ticks after entrance or exit. |
| `place`, `story` | Current floor name and local story. Outside, these contain the district name and an empty string. |
| `coins`, `items`, `unlocked`, `secrets`, `quest` | Integer balance, three arrays of strings and a journal objective string for this character. |
| `findPrice` | Coins paid per district find when selling at a counter. Its presence indicates support for the wallet request. |
| `hint`, `action` | Context labels for E and F, possibly empty. |
| `train` | Integer seconds until a booked departure, zero if idle. |
| `drops` | Array of objects with numeric `x`, `y` and string `item` for available street collectibles. |
| `lights`, `restored`, `charge` | Eight booleans in district order, integer total lit and integer seconds left for a pending pulse in the current district, zero if idle. |
| `arcade` | Object containing boolean `active`, numeric `marker` and `target` in [0,1], and integer `seconds` and `best`. |
| `sparWins`, `spar` | Private 17-bit record of first wins and an optional object for the current bout. Other players in the bay only see a numeric `sparFoe` field on the challenger's actor while the encounter is open. |

The server filters actors by room, district and exact floor. Outside, it additionally limits street actors to within two 240-pixel blocks of the viewer's block. Room presence, district door counts and the shared relay grid remain visible independently of actor filtering.

## Other server messages

| Type | Fields and handling |
|---|---|
| `welcome` | `v`, `id`, `room`, `token` as above. |
| `notice`, `error` | `text` string for the user. Errors may also include `v`. |
| `dialogue` | `id` numeric speaker ID, `name` and `text` strings, `choices` array of strings. A choice is single-use and expires after 30 seconds, a scene change or moving over 55 pixels from the original conversation. Counter choices require the player to remain near the counter. |
| `wallet` | Private reply to the requester. `entries` holds up to six receipts, newest first. Each has a string `label`, signed integer `delta` and integer `balance` after the transaction. An empty array means no history. |
| `chat` | `id`, `name`, `channel`, `text`, `at` integer Unix seconds. The sender receives an echo. |
| `voice` | Numeric sender `id`, numeric `gain` greater than zero and at most 1, and base64 `data`. |
| `pong` | Echoed numeric `at`. |
| `replaced` | No other fields. End the old session. |

## Social rules and voice

```jsonl
{"t":"chat","channel":"nearby","text":"Meet me at the stairs 🌊"}
{"t":"chat","channel":"session","text":"Train to Old Harbor?"}
{"t":"social","id":17,"mode":"mute"}
{"t":"emote","emote":"highfive"}
{"t":"listen","enabled":true}
```

Chat is NFKC-normalized, whitespace-cleaned and limited to 100 Unicode scalar values. The server filters links, configured blocked words and abusive phrases. Four chat attempts are allowed per 150 ticks. A nearby message reaches eligible players in the same scene within 240 pixels at send time. Session chat reaches eligible players in the room. The latest bubble lasts up to 180 ticks and is only sent to original recipients who can currently see that actor. The server does not persist text history.

Mute suppresses incoming chat and voice and prevents high-five pairing. Block also prevents reciprocal communication and hides emotes between the two players. Clear removes the preference. Private room codes grant access to a room. They do not replace the profile token.

Supported gesture requests include `wave`, `cheer`, `laugh`, `point`, `sit`, `dance`, `shuffle`, `shrug`, `sleep`, `phone`, `drink`, `eat`, `umbrella`, `interact`, `pickup`, `highfive` and `cancel`. Movement cancels gestures except the umbrella. A high-five request near a willing peer within 66 pixels produces `offer` for five seconds. A second player sends the same request to accept while in range. Each actor then faces the other and receives `five` for 48 ticks. Offers are limited to one every 90 ticks per connection.

Voice requires both connections to opt in. The native client sends only while push-to-talk is active and capture is permitted. A chunk is 320 signed 16-bit little-endian mono samples at 16 kHz, or 20 ms. Encode 640 bytes as 856 characters with standard padded base64. The server validates length and decoding, allows 60 chunks per 30 ticks and relays only within the same scene. Gain is `clamp((240 - distance) / 192, 0, 1)`. Zero-gain packets are omitted. Audio is transient and never written to the profile database. The voice message schema alone does not verify microphone permissions or hardware.

## World coordinates and activities

District indices follow [world.json](../data/world.json), from Lantern Market at 0 through Sky District at 7. New players spawn at (720,218) in Central Station, district 6. Ground and upper names and stories follow [buildings.json](../data/buildings.json) at index `6*d + door`.

| Scene | Bounds and transitions |
|---|---|
| Street, `inside=-1` | x 10–1430, y 176–286. Cross the left or right end to wrap to the adjacent district. E enters at y ≤ 206 within 35 px of a door center, x = 120 + 240 × door. |
| Ground, `inside=0..5` | x 50–430, y 138–238. E near (392,158) within 38 px ascends to floor index 7 + door. At y ≥ 206 within 45 px of x=240, E returns to that door's street at y=211. |
| Upper, `inside=7..12` | Same bounds. E on the stairs or at the lower threshold descends to the matching ground floor. A stair transition arrives at (368,190). |
| Terrace, `inside=6` | Walk south through y=286 within 40 px of x=480 or 960. Enter at (240,150), move within x 30–450, y 130–243. Walk north through y=130 within 42 px of x=240 to return at the original junction, y=263. |
| Bellwake Bay, `d=3`, `inside=13` | E within 32 px of (840,272) on the Old Harbor street. Enter at (240,237), move within x 30–450, y 76–243. E within 22 px of the landing returns to (840,261). |

The client and host load [the same tile layouts](../data/tilemaps.json). Resolve the normalized step in world coordinates at the player's feet. Clamp and test x before y, retaining the previous component on contact. The solid intervals include the left and top edges and exclude the right and bottom edges. Benches, signal bases, display stands, stair risers, terrace railings and the relay base block movement. Returning players whose saved position lies inside a solid move to the nearest open point on the same column. No collision information is accepted from the client.

Interact and action requests share a three-tick cooldown. Use E within 90 px of (240,148) for a counter. F within 35 px of (96,168) examines a floor discovery. Elsewhere indoors F selects the primary service. The arcade pulse cabinet scores when F stops the marker within 0.13 of its target before eight seconds expire. F on the street collects a glint within 38 pixels, takes a bench seat within 35 pixels, reads a plaque or performs the prompted action. Street glints at (480,230) and (960,230) respawn after 40 seconds.

At retail counters, choice 0 buys or uses the primary product, 1 sells all district finds, 2 shares a meal and 3 selects the second offer. Sharing requires food and another player within 112 pixels on the same floor. The server determines prices, funds and ownership. Display the supplied labels and send only the speaker ID and choice index. See [Harbor coins](../documentation/ECONOMY.md) for prices, rewards and save behavior.

Talk to Tess on Central Station block 3, then visit Aki on Lantern Market block 3 and Sola on Old Harbor block 1. Partners with the same delivery target within 88 px receive cooperative credit. Trains depart on a common 90-tick schedule. The next stop is the selected district's station.

E within 62 px of the terrace relay at (240,204) or F anywhere on the terrace sends a pulse. A second player there can answer immediately. Solo players wait at least three seconds and pulse again before twelve seconds elapse. Each character earns 12 coins for a duet or six solo once per district. After all eight lights are lit, claim the Core prism and 24 coins at any relay with space in the bag. Lit relays persist per room. Unfinished pulses expire when the room empties.

## Bellwake Bay

The [roster](../data/bellwake.json) gives the room's 17 fixed challengers in sprite frame order. Their positions use world pixels. They are local room objects, so `npcs` is empty here. Bit `i` of `sparWins` records a victory over roster entry `i`. Keep this order stable across releases.

Press E within 32 px to meet the closest rival. The ferry exit takes priority at the landing. A pending departure prevents starting a bout. The server includes `spar` on each subsequent state until the encounter ends. It contains `foe` (zero-based index), `phase`, `hp`, `enemy`, `maxEnemy`, `round`, `move`, `remaining`, `duration` and `reward`. Times are 30 Hz simulation ticks for the current phase. The player's three hearts and the rival's hearts reset on each start.

```jsonl
{"t":"interact"}
{"t":"spar","move":"start"}
{"t":"spar","move":"guard","round":1}
{"t":"spar","move":"leave"}
```

- During `intro`, send `start` to begin. Each `cue` asks for `strike`, `guard` or `dodge`. Echo the current round, starting at 1. The server accepts one valid move for that round. A match costs the rival one heart. A wrong response or timeout costs the player one heart.
- `hit` and `miss` last 15 ticks before the next cue. At zero hearts, the server switches directly to `won` or `lost`. Send `start` from either result for a rematch. The intro closes after 60 seconds of inactivity and results after 20 seconds. Send `leave` at any time to close immediately.
- The server acknowledges movement without changing position and ignores travel and other world actions during a bout. Each player has an independent clock and result. Disconnecting clears the encounter. The player's position, wins and wallet survive a reconnect through the normal profile save.
- `reward` reports the available coins at introduction and the actual payment on a win. It is zero otherwise. The server credits each first win once, subject to wallet capacity. The win record and receipt share one profile checkpoint.

| Group | Rival hearts | Ticks per cue | First win |
| --- | ---: | ---: | ---: |
| Tide Choir | 3 | 54 | 8 coins |
| Lantern Admiral | 4 | 42 | 14 coins |
| Sea Emperor | 5 | 33 | 22 coins |

## Clock and events

At normal speed the simulation starts at 18:30, advances two game minutes per real second and completes a day in twelve minutes. [Weather](../documentation/WEATHER.md) changes every 90 seconds through `rain`, `heavy`, `storm`, `fog`, `overcast`, `drizzle`, `clear`, `wind` and `snow`. During the last 20 seconds of each condition, `blend` rises from zero toward one. During the thaw, `weather` is `snow` and `nextWeather` is `rain`. `CALENDAR_RATE` multiplies calendar speed only, from 1 to 120. Movement, cooldowns, train departures and relay timers remain on simulation ticks.

Commuters gather at stations during rush hours. Heavy rain and storms move Reed from the street to (100,164) inside the station, unlocking a song discovery. From 17:00 until 23:00, E within 32 pixels of either (240,185) or (1200,185) crosses the evening courtyard. From 19:10 until 22:00, `event` is `Lantern dance` and dancing earns coins on a 20-second cooldown. Otherwise `event` is empty. Traffic `signal` cycles through `green` for five seconds, `amber` for one and `red` for four.

For round-trip timing, loss assumptions and repeatable commands, see [the impairment report](../documentation/IMPAIRMENT.md).

## Actor timing and contacts

The server attaches `shuffleEnd` to an actor performing [Citrus Shuffle](../documentation/SHUFFLE.md). Derive playback position from this deadline and the 30 Hz simulation clock. NPCs carry a `motion` tuple for prop, gait and tempo. See [resident animation](../documentation/CAST.md).

[Harbor Chat](../documentation/CONTACTS.md) documents contact status, requests, consent, opt-out, message validation, and delivery. Direct messages are routed to the two participants and excluded from room snapshots and chat history. Contact preferences persist on the host.
