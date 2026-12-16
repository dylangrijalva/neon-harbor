# Mac playtest report · 16 December 2026

[Run log](test-results.txt) · [ResourceTool report](project-check.txt) · [Screenshots](screenshots) · [Checksums](SHA256SUMS)

The test Mac was a MacBook Pro (Mac17,2), Apple M5, 16 GB, macOS 27.2.1, with a 3024 × 1964 built-in Retina display. GameMaker LTS runtime 2026.1.1.30 compiled the Mac VM. Rust 1.94.1 built the service. Node 24.13.0 drove protocol clients. The development app and the extracted kit used the installed Mac runner.

## Playable route

| Test | Observed result |
| --- | --- |
| Build and launch | GameMaker ResourceTool verified 370 resources, including 113 playable rooms and the startup room. Igor linked and compiled the project. The native [launcher](screenshots/launcher.png) and server are arm64. The development ZIP was extracted into a clean folder and the ad hoc signature and embedded game and server bytes were verified. |
| Host and join | Two launcher instances on the same Mac hosted and joined through its LAN interface. Sol and Bea restored a relay, received 12 coins each and returned to the street. Quitting closed the listener. |
| Late join and social | Maple arrived first, Juniper joined on tick 180, and both saw a [high-five](screenshots/nh-Maple-five.png) at tick 468. Each client received Latin, Greek and Cyrillic text. Both entered separate buildings and received the other player’s session chat. Each got only its own nearby message. |
| Floors and travel | Both met [upstairs](screenshots/nh-Maple-upstairs.png), saw the [same floor](screenshots/nh-Juniper-upstairs.png), read [nearby history](screenshots/nh-Juniper-chat.png), disconnected, recovered both player IDs and positions, and rode to [Lantern Market](screenshots/nh-Maple-market.png) and [Old Harbor](screenshots/nh-Juniper-harbor.png). |
| Movement and lighting | [Iris](screenshots/nh-Iris-street.png) and [Wren](screenshots/nh-Wren-street.png) each saw movement, chat and gestures. Iris stopped at y=176, entered ramen, exited, disconnected and rejoined at 840,211. Both reported an active shader and music. The two 17-second runs averaged 58.47 and 60.26 FPS, including captures, transitions and a forced disconnect. |
| World | A native tour rode all eight lines and entered all 12 ground-floor categories in a separate door run. The Rust tests visited every one of the 48 addresses on both floors and checked all 96 clues, stairs, exits, schedules, quests and duplicate rewards. The native gallery also renders every ground and upper room. |
| Environment | The weather check accelerated the calendar 40×, captured nine conditions and exercised high, medium and low settings. Movement and simulation ticks ran normally. Rain, snow, wind and fog vary as the clock advances. |
| Audio | 57 decoded cues including 15 scores passed the asset audit. The native mixer test checked transitions, positional attenuation and different interior rain levels. The room migration tests used synthetic voice data. A previous approved local microphone check sent 42 × 20 ms frames and received all 42. No microphone audio was saved. See the [voice report](VOICE.md) for the denied-permission stub and room isolation tests. |

## Visual, social and website checks

- The art tests compare **41 source sheets** against the GameMaker frame and layer copies. All 27 compiled tilesets preserve the authored pixels below their reserved row. Every visible pixel, every GML hex color literal and all 256 entries in the lookup table passed the [art tests](../tests/art.mjs). The full native gallery checked **5,250** separate 480 × 270 scenes with zero colors outside the [master palette](../art/palette.hex). The run covers streets, interiors, different times and skies, screen overlays, and menus. The resized and fullscreen display captures also passed. The [visual study](visual-reference.md) compares the 480 × 270 grid, scale and light against the reference gallery and explains how to reproduce the [lighting checks](../tests/lighting.py).
- Rust checks enforce distinct appearance and motion profiles for 217 residents. The eight districts gained 72 street walkers. The test checks route bounds and stable identities.
- Two Mac clients exchanged a request, accepted it, verified an unread message and showed the same four-message [Harbor Chat conversation](screenshots/nh-Pal-messages.png). Protocol tests cover private routing, restart, declined requests, blocks and duplicate names.
- Two dancers started on the same tick and both canceled correctly. The four-second [Citrus Shuffle clip](shuffle.mp4) uses all 64 native frames sampled during the duet.
- Chrome loaded all 394 pictures in the offline visual review at 1440 × 965 and 390 × 844. Both passes decoded the original 480 × 270 PNGs without page overflow or JavaScript errors. The [launcher](screenshots/launcher.png), [host](screenshots/host-view.png) and [join](screenshots/join-view.png) previews use the app’s own view tree. The host preview substitutes an example address for the local interface.
- On an earlier clean copy of the tracked files, the dependency install, GML formatting check, Rust and Node tests, browser checks and Mac VM compile passed. Chrome exercised navigation, trailer playback and captions, music, gallery and wishlist signup, reload and withdrawal at desktop and mobile sizes. The service tests used disposable databases.

## Bellwake Bay

The [native test](../tests/bellwake.sh) rode to Old Harbor, used the ferry, challenged Kiln, won 8 coins, lost a rematch and returned with 23 coins. The [host tests](../server-rs/src/world/tests/bellwake.rs) checked every first win and receipt, simultaneous bouts, late replies, timeouts and recovery from a SQLite save. The native gallery includes 28 Bellwake views covering the ferry, the deck in three conditions, all 17 introductions and seven fight states.

The performance samples below were taken on the preceding scenery build. The Bellwake pass repeated the native route and gallery checks.

## Tiles, coins and sign-in

- GameMaker ResourceTool read 1,664 placed instances and the Scenery cells in all 113 playable rooms, including mirrored lofts. The native gallery checks actual Room Start events against the project directory. The offline inspector test loads every layout and toggles its collision layer.
- The native zoom check verified exact 2× world pixels in 24 close-ups. All 180 frames in the [lighting preview](lighting-in-motion.png) matched the RGB hashes of the native captures.
- In a disposable project copy, moving a streetlamp and painting a tile survived the regular resource import. Resetting a different room preserved both edits. Recompiling changed only five views in the affected district.
- Each room loaded the expected tileset. Rust and GML executed the same [movement cases](../data/movement-cases.json), with additional Rust checks for older saves and access to every column.
- The wallet tests covered both offers at each of seven types of counter, failed purchases, signed balance changes and private receipts after a SQLite restart.
- The Discord tests used a local mock provider for an authorization code exchange, browser confirmation, sign-out, replay rejection and profile recovery. The client tests exercised guest-save isolation and host switching. No live Discord account was used.

## Performance

High graphics, 480 × 270 internal surface, 960 × 540 window. The benchmark measured about ten seconds per scene after joining. Fifteen protocol peers moved and gestured to load the rendered street alongside the native player. They remained outdoors during the interior run. Resident set size (RSS) was sampled with ps about four times per second. Traffic counts include JSON payloads at the rendered client, excluding TCP/WebSocket headers and voice.

| Scene | Average FPS | Peak client RSS | Peak server RSS | Receive KiB/s | Send KiB/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Rainy Central Station](screenshots/nh-Benchmark-crowd.png), 16 players with evening residents | 58.39 | 199.38 MiB | 8.06 MiB | 114.63 | 1.69 |
| [Last Train Ramen](screenshots/nh-Benchmark-dinner.png), player and host | 59.16 | 135.36 MiB | 8.20 MiB | 33.08 | 1.70 |

The [resized frame](screenshots/nh-Benchmark-resized-frame.png) held an exact 2× image in a 1240 × 768 window. In the [fullscreen check](screenshots/nh-Benchmark-fullscreen-frame.png) the runner reported a 1512 × 949 viewport and produced exact 3× blocks. The two display tests compared every RGB block with the corresponding source pixel. The camera tests cover 1× and 2× zoom, window-to-world input, all four boundaries, room changes, interrupted reveals, label clearance and simulated frame rates of 30, 60 and 120 Hz.

## Networking

- **33 Rust tests and 60 Node tests passed.** They cover malformed frames, incompatible versions, binary JSON, an older SQLite profile, room isolation, disconnects, token takeover, channel boundaries, timed actions, inventory, social controls and progress after a service restart.
- Sixteen protocol peers each sent 239 inputs over eight seconds. The lowest sampled snapshot rate was 15 Hz. Aggregate snapshot payload was 1,763 KiB/s. Local ping p95 was 5.37 ms. A seventeenth player was refused.
- The [impairment proxy](IMPAIRMENT.md) added 65 ms in each direction. Two native clients saw each other move and emote and completed the disconnect test with 100 missing inputs and 49 missing snapshots. They averaged 58.00 and 60.06 FPS. This drops selected game messages above TCP. It does not emulate raw IP packet loss.
- A temporary Docker Compose stack with Rust and Caddy passed HTTPS health and a certificate-verified WSS login from a protocol client. No public service was created.

## Reproduction and limits

Use the [build and test commands](../README.md). The first full run exposed a checkerboard during initial texture loading. After adding an arrival screen, the [first title frame](screenshots/nh-Tour-title.png) and every subsequent district loaded correctly. The [inventory](visual-inventory.md) records the final VM hash. The native game and service ran the multiplayer route with controlled inputs. After the route we tightened Discord reply validation and hid the paste prompt until code entry. The final build passed the native gallery and extracted launcher checks. Of the 4,825 previously captured views, 4,820 kept identical RGB hashes after the move to tilemaps. Only five lobby and inventory views changed.

Separate physical Macs, WAN behavior, real system-level microphone denial, physical speaker quality, gamepad hardware and Apple distribution remain unverified. The runtime is an external prerequisite. See [delivery limits](../PROGRESS.md).

## Visual inspection

[Lantern Market](screenshots/nh-Tour-line0.png) · [Rustworks](screenshots/nh-Tour-line1.png) · [Neon Heights](screenshots/nh-Tour-line2.png) · [Old Harbor](screenshots/nh-Tour-line3.png) · [Underground City](screenshots/nh-Tour-line4.png) · [Green District](screenshots/nh-Tour-line5.png) · [Central Station](screenshots/nh-Tour-line6.png) · [Sky District](screenshots/nh-Tour-line7.png)

[Ramen](screenshots/nh-Doors-ramen.png) · [Shop](screenshots/nh-Doors-shop.png) · [Laundry](screenshots/nh-Doors-laundry.png) · [Station](screenshots/nh-Doors-station.png) · [Apartment](screenshots/nh-Doors-apartment.png) · [Arcade](screenshots/nh-Doors-arcade.png) · [Cafe](screenshots/nh-Doors-cafe.png) · [Hotel](screenshots/nh-Doors-hotel.png) · [Hidden room](screenshots/nh-Doors-hidden.png) · [Workshop](screenshots/nh-Doors-workshop.png) · [Greenhouse](screenshots/nh-Doors-greenhouse.png) · [Library](screenshots/nh-Doors-library.png)

[Overcast](screenshots/nh-Skywatch-overcast2.png) · [Drizzle](screenshots/nh-Skywatch-drizzle2.png) · [Clear](screenshots/nh-Skywatch-clear2.png) · [Rain](screenshots/nh-Skywatch-rain2.png) · [Heavy rain](screenshots/nh-Skywatch-heavy2.png) · [Thunderstorm](screenshots/nh-Skywatch-storm2.png) · [Fog](screenshots/nh-Skywatch-fog2.png) · [Wind](screenshots/nh-Skywatch-wind2.png)

[Snow](screenshots/nh-Skywatch-snow2.png) · [Fog on Medium](screenshots/nh-Skywatch-fog1.png) · [Drizzle on Medium](screenshots/nh-Skywatch-drizzle1.png) · [Drizzle on Low](screenshots/nh-Skywatch-drizzle0.png) · [Clear on Low](screenshots/nh-Skywatch-clear0.png)
