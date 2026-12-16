# Developer guide

The client runs in GameMaker. A Rust process owns each world. The optional marketing site runs as a separate Node process. You can work on the server, site, data or documentation without a GameMaker account.

## Choose a starting point

From the repository root, install Node 24+, Rust 1.89+ with Cargo and a C compiler for bundled SQLite. Use the committed lockfiles.

```sh
npm ci
npm test
```

The test command builds the release server, runs Rust unit tests, then starts temporary servers for network and wishlist tests. No manual server startup is required. Start the Rust host with `npm run dev`. Its default WebSocket endpoint is `ws://127.0.0.1:8787/`. The [hosting guide](server/hosting.md) covers persistent storage and TLS.

Run `npm run marketing` for the [website](http://127.0.0.1:4173). Run `npm run test:browser` with Chrome installed to test desktop and mobile interactions against a disposable database. See [site operations](marketing/README.md).

## Build the game on Apple Silicon

Install Xcode command line tools, GameMaker LTS 2026 with the Mac runtime and the GameMaker command line tools. The tested runtime is 2026.1.1.30. Install the ProjectTool that ships with the GameMaker tools. The checkout includes the generated game resources. Open [Eastward-Multiplayer.yyp](Eastward-Multiplayer.yyp) in the IDE or use these commands.

```sh
npm run build:server
npm run build
bash tools/app.sh
open "dist/Neon Harbor.app"
```

The historical project filename stays in use for compatibility. The app is named Neon Harbor. Its Swift launcher starts the compiled VM with the installed GameMaker runner. Keep `dist/NeonHarbor.vm.zip` zipped. This development app is ad hoc signed and requires the runtime on the destination Mac.

| Environment variable | When to override it |
| --- | --- |
| `GM_RUNTIME` | Your runtime differs from `/Users/Shared/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30` |
| `GM_PROJECT_TOOL` | Your executable is outside `~/gmpm-lts/GMTools/gm-tools/project-tool-osx-arm64/Contents/MacOS/ProjectTool` and the project cache |
| `GM_USER` | The local GameMaker profile differs from the guest profile under `~/Library/Application Support/GameMakerStudio2-LTS2026` |
| `GM_PREFABS` | The engine prefabs are outside `/Users/Shared/GameMakerStudio2-LTS2026/Prefabs` |

For rapid iteration, leave `npm run dev` in one terminal. Rebuild with `npm run build`, then run `npm run play` in another terminal. Start a second player with `bash tools/play.sh --profile=friend`. Rebuild and restart the Rust host after editing server code or its embedded JSON.

## Find the code

| I want to change… | Start here |
| --- | --- |
| Input, menus or controller behavior | [Step](objects/obj_game_controller/Step_0.gml) dispatches once per frame to [controls](scripts/scr_input_and_menus/scr_input_and_menus.gml). [UI routing](scripts/scr_interface_router/scr_interface_router.gml) draws the result. |
| A street or room | [Room Editor guide](#inspect-and-edit-a-room), [saved rooms](rooms/), [world drawing](scripts/scr_world_rendering/scr_world_rendering.gml), [camera](scripts/scr_camera_tracking/scr_camera_tracking.gml), [districts](data/world.json), [frontage plans](data/frontages.json) and [addresses](data/buildings.json) |
| Menu screens and status | [Components](scripts/scr_interface_components/scr_interface_components.gml), [screens](scripts/scr_menu_screens/scr_menu_screens.gml), [HUD](scripts/scr_head_up_display/scr_head_up_display.gml) and [nameplates](scripts/scr_nameplates/scr_nameplates.gml) |
| Prices, rewards and wallet | [Economy](server-rs/src/world/economy.rs), [wallet](scripts/scr_satchel_and_wallet/scr_satchel_and_wallet.gml) and [price list](documentation/ECONOMY.md) |
| Discord | [Server configuration](documentation/DISCORD.md), [OAuth](server-rs/src/discord.rs) and [client](scripts/scr_discord_sign_in/scr_discord_sign_in.gml) |
| Snow and weather transitions | [Weather guide](documentation/WEATHER.md) and [particle layers](scripts/scr_weather_effects/scr_weather_effects.gml) |
| An NPC | [Profiles](server-rs/src/world/cast.json), [schedules](server-rs/src/world/town.rs) and [pose layers](scripts/scr_resident_animation/scr_resident_animation.gml) |
| Server rules and rewards | [Simulation](server-rs/src/world.rs) and [actions](server-rs/src/world/actions.rs) |
| Synchronization | [Network client](scripts/scr_multiplayer_client/scr_multiplayer_client.gml), [server hub](server-rs/src/hub.rs) and [wire messages](server/protocol.md) |
| Contact permissions or direct messages | [Contacts service](server-rs/src/contacts.rs), [phone](scripts/scr_contacts_and_messages/scr_contacts_and_messages.gml) and [tests](tests/server-contacts.test.mjs) |
| Character emotes and sound | [Rig](scripts/scr_player_animation/scr_player_animation.gml), [wheel](scripts/scr_player_gestures/scr_player_gestures.gml), [mixer](scripts/scr_audio_mixer/scr_audio_mixer.gml) and [score generator](tools/music.py) |
| Pixel colors | [Master palette](art/palette.hex), [lookup table generator](tools/palette.mjs) and [final pass](shaders/sh_palette_mapping/sh_palette_mapping.fsh) |
| Scenery, animation or interface art | [Visual inventory](documentation/visual-inventory.md), [asset register](ASSETS.md) and [visual reference](documentation/visual-reference.md) |
| The Mac app | [Launcher](tools/Harbor.swift), [assembly](tools/app.sh) and [bundle](tools/bundle.sh) |

## Inspect and edit a room

Open the project in GameMaker LTS 2026. In the Asset Browser, expand **Rooms** and choose a district. Every folder has a street, a terrace and six pairs of floors. The door number runs west to east from 01 to 06. The filenames include the district, door number, floor and location name. For example, `rm_lantern_market_02_1f_mikan_grocer` and `rm_lantern_market_02_2f_roof_nursery` are in the same building.

| Room Editor layer | How to use it |
| --- | --- |
| Scenery | Paint the native tilemap. It carries the architecture, terrain and permanent background details. Keep this layer name for the lighting pass. |
| Frontage, StreetFurniture, Signs, Crossings, Wildlife and Foreground | Select or move individual props. A moving object such as a cat or car shows a pose along its route. A door anchors its threshold and effects over the painted façade. |
| Fixtures, Furnishings, Stairs, Exits and Relay | Inspect counters, animated machinery, clues, stairs, exit signs and relay pedestals. Preserve the subimage that identifies the object variant or door. |
| Spawns and Residents | Inspect the player arrival point and sample cast. Shopkeepers and upstairs residents animate around their placed anchors. The server selects the live roster, shifts, player positions and walking routes. |
| Collisions | Toggle the hidden layer to see hatched solid footprints projected onto the floor. Change the shared collision data to change movement. |

Save room edits in the IDE. The regular `npm run resources` import refreshes shared sprite frames and registers missing rooms while preserving existing playable room files. To deliberately discard edits to **one** room, close the IDE and use its exact resource name, for example `npm run resources -- --reset-room rm_central_station_street`. The [street](tools/street_layout.py), [interior](tools/interior_layout.py) and [actor](tools/actor_layout.py) layouts supply initial positions for new or reset rooms.

Keep `rm_neon_harbor` first in the Room Manager. It creates one persistent controller. [Travel](scripts/scr_display_and_streaming/scr_display_and_streaming.gml) chooses a room by district and server location. The [Room Start event](objects/obj_game_controller/Other_4.gml) binds its existing tilemap and clears the previous instance cache. The renderer uses the saved positions for animated props and draws the world onto the lit game surface. Moving art alone leaves spawn points, entrances, pickups and multiplayer interaction distances unchanged. Coordinate changes to playable routes with the [Rust simulation](server-rs/src/world/).

For a read-only offline view, run `npm run rooms:inspect` after saving. Open `dist/NeonHarbor-Rooms.html` and use the arrow keys or district and location lists. Toggle layers, turn on the grid, zoom or click overlapping objects repeatedly to select each one. This view reads the saved tiles and poses directly. For the live lighting, animation and camera, use the native gallery below.

## Edit a tileset or collision

The [tileset importer](tools/tilesets.py) turns each district's drawings into a native GameMaker tileset. Street cells measure 16 × 16. Interior and terrace cells measure 16 × 15 so the 270-pixel canvas fits exactly. Leave the source drawings edge to edge. The importer inserts an empty first row and writes the packed tile images. Each [room](rooms/) stores its own tile IDs, including mirrored lofts. The [room loader](scripts/scr_world_tiles/scr_world_tiles.gml) binds the active map for drawing at the camera's integer origin.

1. Edit [tilemaps.json](data/tilemaps.json). Bounds are left, right, top and bottom in world pixels. A solid starts at a zero-based tile column and row. Its span counts tiles horizontally and its depth counts pixels vertically. A bench at column 43, row 16, span 4 and depth 12 blocks x from 688 through 751 and y from 256 through 267. Seated feet at y = 269 remain free to leave.
2. Keep obstacles wider and deeper than a four-pixel sprint step. Leave an open aisle in each column and test doorway, stair, seat and relay access. Collision uses feet in simulation coordinates before projection onto a narrower indoor floor. Stairs and displays stay on their interaction side when a loft background flips.
3. Add a before-and-after step to [movement-cases.json](data/movement-cases.json). The [Rust simulation](server-rs/src/world/collision.rs) and [client prediction](scripts/scr_tile_collision/scr_tile_collision.gml) both run these cases. Both try the horizontal component first so players slide along an edge. Existing saves on solid tiles move to the closest free row.
4. Run `npm run resources`, `npm test`, `npm run build` and `bash tests/gallery.sh`. Update the matching Collisions guides in the affected rooms. The map tests verify every cell in all 113 areas. The palette test compares each packed tileset against the authored pixels.

## Edit an asset

Close the IDE first so it cannot save stale metadata. For resource imports, install Python 3 with a virtual environment and the macOS developer toolchain.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r tools/requirements.txt
```

Run the following from the project root to redraw the game, import the results and check the 41 source PNGs against their GameMaker copies. The checkout already includes the generated files, so this step is optional for a normal client build.

```sh
npm run art
npm run build:server
npm run build
.venv/bin/python tools/audit.py
```

The [art build](tools/art.sh) includes the resource import and palette tests. For a focused edit, run the relevant drawing command below, then `npm run resources` and `npm run test:palette`. The importer rebuilds the client data, type atlas and sprite resources. Each sprite has a frame and layer copy with deterministic IDs. The [resource catalog](data/resource-names.json) maps editable sprite and audio filenames to Asset Browser names. Keep source keys stable when renaming a resource. The importer also builds the local microphone permission bridge from Rust and Objective-C. The audit uses `gm-cli` ResourceTool MCP.

| Change | Drawing command or source |
| --- | --- |
| Streets, roofs, signs, foreground and train | `node tools/streets.mjs` reads `data/frontages.json` and `data/buildings.json`. Its drawing primitives live in `tools/mosaic.mjs`. |
| Street props and weather animation | `node tools/streetside.mjs` produces `props.png` and `weather.png`. |
| Ground-floor rooms | `node tools/ground.mjs` draws six interiors per district. To preview a room type, `node tools/ground.mjs --proof ramen` writes separate frames under `.build/renewal/ground/` and leaves the game sheets untouched. |
| Upper rooms and terraces | `.venv/bin/python tools/lofts.py` and `.venv/bin/python tools/terraces.py` share drawing functions in `tools/lofts_art.py`. |
| Furniture, stairs, moving fittings and signs | `.venv/bin/python tools/life.py` and `.venv/bin/python tools/details.py` |
| Character layers, held objects and canopies | `.venv/bin/python tools/actors.py` and `.venv/bin/python tools/cast.py` |
| Menus, map, tickets, HUD icons and cursors | `node tools/interface.mjs` draws the atlas. The UI places and animates its pieces in `scripts/scr_interface_components/scr_interface_components.gml`. |
| Text and glyph widths | Edit `tools/lettering.py` and run `npm run resources` directly. The importer combines the custom lettering and Tiny5 fallback in a tintable mask. |
| Color lookup | `npm run palette` rebuilds `art/ink.png` from the 256 approved swatches. Many drawing programs reference colors by position, so preserve the order in `art/palette.hex`. |

### Match the artwork to the world

Keep district and door indices stable for existing saves. Each row of [frontages.json](data/frontages.json) holds six plans in street order. A plan gives the left and right spans from the door, eave height, roof material, wall material, sign and architectural detail. Each district has one continuous 1,440 × 320 street. The [world renderer](scripts/scr_world_rendering/scr_world_rendering.gml) takes a 480 × 270 window from it. Keep vertical walls upright, expose roof planes and leave room for feet, hats and nameplates along the walking route.

Ground and upper sheets each fit six 480 × 270 rooms in three columns and two rows. Door 0 is at the upper left, door 5 at the lower right. Each of the two terrace sheets holds four views. The [display code](scripts/scr_display_and_streaming/scr_display_and_streaming.gml) requests the active scenery group from **27 dynamic texture groups**. These are eight each for streets, ground floors and upper rooms, plus `Atlas9` and `Atlas10` for terraces and `Bellwake` for the festival deck and its cast. The boarding animation covers the wait for the next group.

Match the scenery to the residents and props at native resolution. Use dark plum contours, connected patches of shadow and short highlights on exposed edges. Save isolated pixels for details such as the tip of a leaf or a catchlight. The [art test](tests/art.mjs) flags sheets where 4% or more of the pixels have no matching horizontal or vertical neighbor.

Keep camera interpolation continuous and round the shared drawing origin once. The normal street view uses 1× scale. At 2× the renderer crops on integer coordinates and keeps names at reading size. Rooms and terraces use the full view. After lighting, overlays and text, the final shader maps the frame to the [master palette](art/palette.hex). Check warm highlights, cool shadows and legibility at both zoom settings against the [measurement guide](documentation/visual-reference.md).

The [environment shader](shaders/sh_environment_lighting/sh_environment_lighting.fsh) lights the scenery before the characters are drawn. Sample texel centers and use map coordinates for the light patterns so they stay in place as the camera moves. Update `glazing` when a window moves. The street pass takes lamp positions from the room. Highlights and ripples advance at eight steps per second. The second pass adjusts the whole scene for the time of day without blurring adjacent pixels. Text and menus come last.

For a resident change, find the profile in `server-rs/src/world/cast.json`. The eleven clothing and appearance choices follow the order in [the protocol](server/protocol.md). The three motion values select the prop, gait and tempo. Keep profile names and combinations distinct. Run `cargo test --locked --manifest-path server-rs/Cargo.toml` after editing. Read [the cast guide](documentation/CAST.md) for frame layout.

After changing shared data in `data/`, regenerate the client data and rebuild both the server and client. For a new script, use matching names such as `scripts/scr_train_schedule/scr_train_schedule.gml` and run the importer.

## Check and package

Run `npm run format` for GML, Rust and web sources. The GML formatter verifies that all non-whitespace tokens and comments are unchanged. Use `npm run lint:gml` for a read-only check. For Python, install `tools/requirements-dev.txt` and run `.venv/bin/black tools tests`.

| Command | Coverage |
| --- | --- |
| `npm test` | Rust rules, WebSocket clients, mock Discord sign-in, wallet, tiles, collision prediction, camera, artwork and SQLite wishlist |
| `npm run rooms:inspect` and `node --test tests/room-inspector.mjs` | Export the offline room inspector and check the 113 layouts, layers, object selection and navigation in Chrome |
| `npm run test:palette` | Every art sheet, imported sprite copy, lookup table and GML color literal |
| `bash tests/gallery.sh` | 462 deterministic native views including 52 interface states. Open `.build/gallery/index.html` to review them. |
| `bash tests/gallery.sh --motion --output .build/motion` | Standard views plus 180 frames of sun, rain, glass and harbor reflections on High |
| `bash tests/gallery.sh --full` | 5,250 native frames, including all 96 floors, 3,456 exterior lighting and weather combinations, 384 pose frames, both zoom levels and the same interface states |
| `.venv/bin/python tests/lighting.py .build/gallery-full` | Full gallery exposure checks, exact 2× pixels in 24 close-ups, frame hashes and side-by-side review in `review.html` |
| `npm run test:load` | 16 connected protocol clients and capacity handling |
| `npm run test:browser` | Wishlist, trailer, music, gallery and rail map on two viewport sizes |
| `npm run check` | Mac compilation and self-closing native integration runs, including two-player tests and display scaling |
| `bash tests/impairment.sh` | Two peers under simulated delay and packet loss, followed by a reconnect |
| `bash tests/contacts.sh` · `bash tests/shuffle.sh` | Two real local clients for the phone and the synchronized dance |
| `.venv/bin/python tests/audio_native.py` | Playback, transitions, positional audio and dance timing |
| `npm run test:tls` | Optional reverse proxy test with Docker Compose |

Run native tests one suite at a time. They create windows and overwrite their own test captures. Use `bash tools/bundle.sh` after compilation, then `bash tools/verify-bundle.sh` to verify the extracted development app. `bash tools/source-archive.sh` packages the source inputs separately.

### Bellwake Bay

Open **Rooms → Old Harbor → rm_old_harbor_bellwake_bay** to inspect the festival deck. The ferry bell in `rm_old_harbor_street` is directly south of Quay Station. Old Harbor alone has a room numbered 13. The client and host use the `bellwake` layout in [tilemaps.json](data/tilemaps.json) for the capstans and rail bounds.

The [challenger roster](data/bellwake.json) supplies display names, greetings and encounter coordinates. Each index identifies a column in [the cast sheet](art/bellwake_cast.png), the Room Editor subimage and one bit of a saved win record. Keep the order stable. When moving a rival, update the room instance and its roster coordinates together. Run `npm run resources` to regenerate the data functions and editor frames, then rebuild both binaries. The resource test compares saved placements with the host data.

Change heart counts and cue timing in [spar.rs](server-rs/src/world/spar.rs), and rewards in [economy.rs](server-rs/src/world/economy.rs). The client sends a move and round number. [The fight panel](scripts/scr_sparring/scr_sparring.gml) animates the server response. Run `bash tests/bellwake.sh` after building to exercise the ferry, a win, a lost rematch and the return trip with a temporary server. The native screenshots are in `.build/check/bellwake/`.

### Offline visual tour

After the full gallery run, `node tools/review.mjs .build/gallery-full` checks the selected RGB hashes and writes a standalone `dist/NeonHarbor-Visual-Review.html` with all districts, both floors at each address, the eight terraces, the menu states and two crowded platform views. Use `node tools/visual-inventory.mjs .build/gallery-full` with that same VM to regenerate the [inventory](documentation/visual-inventory.md).

After the motion run, assemble the [12-second preview](documentation/lighting-in-motion.png) without resizing or color conversion.

```sh
ffmpeg -y -framerate 15 -start_number 0 -i .build/motion/motion-%03d.png \
  -frames:v 180 -c:v apng -plays 0 -pix_fmt rgb24 -f apng documentation/lighting-in-motion.png
```
