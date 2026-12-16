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
| Input, menus or controller behavior | [Step](objects/obj_harbor/Step_0.gml) dispatches once per frame to [controls](scripts/nh_controls/nh_controls.gml). [UI](scripts/nh_ui/nh_ui.gml) draws the result. |
| A street or room | [World drawing](scripts/nh_world/nh_world.gml), [camera](scripts/nh_camera/nh_camera.gml), [districts](data/world.json) and [addresses](data/buildings.json) |
| An NPC | [Profiles](server-rs/src/world/cast.json), [schedules](server-rs/src/world/town.rs) and [pose layers](scripts/nh_cast/nh_cast.gml) |
| Server rules and rewards | [Simulation](server-rs/src/world.rs) and [actions](server-rs/src/world/actions.rs) |
| Synchronization | [Network client](scripts/nh_network/nh_network.gml), [server hub](server-rs/src/hub.rs) and [wire messages](server/protocol.md) |
| Contact permissions or direct messages | [Contacts service](server-rs/src/contacts.rs), [phone](scripts/nh_contacts/nh_contacts.gml) and [tests](tests/server-contacts.test.mjs) |
| Character emotes and sound | [Rig](scripts/nh_actors/nh_actors.gml), [wheel](scripts/nh_social/nh_social.gml), [mixer](scripts/nh_score/nh_score.gml) and [score generator](tools/music.py) |
| Pixel colors | [Master palette](art/palette.hex), [lookup table generator](tools/palette.mjs) and [final pass](shaders/sh_ink/sh_ink.fsh) |
| The Mac app | [Launcher](tools/Harbor.swift), [assembly](tools/app.sh) and [bundle](tools/bundle.sh) |

## Edit an asset

Close the IDE first so it cannot save stale metadata. For resource imports, install Python 3 with a virtual environment and the macOS developer toolchain.

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r tools/requirements.txt
```

**Change a resident.** Find the profile in `server-rs/src/world/cast.json`. The eleven clothing and appearance choices follow the order in [the protocol](server/protocol.md). The three motion values select the prop, gait and tempo. Keep profile names and combinations distinct. Run `cargo test --locked --manifest-path server-rs/Cargo.toml` after editing. Read [the cast guide](documentation/CAST.md) for frame layout.

**Change a location.** Edit the source JSON in `data/`. Keep district indices stable for existing saves. Regenerate the client data, then rebuild both the server and client. For a new script, use matching names such as `scripts/nh_example/nh_example.gml` and run the importer.

**Change a sprite.** Edit the relevant generator in `tools/` and run it, for example `.venv/bin/python tools/cast.py`. The other drawing generators are `actors.py`, `props.py`, `details.py` and `life.py`. The editable 1:1 scenery masters live in `art/`. For a new set of larger paintings, run `node tools/scenery.mjs INPUT OUTPUT` with separate directories and inspect the output before replacing the masters. See [the visual guide](documentation/visual-reference.md) for scale and color references. The importer copies sprite frames and layers by deterministic IDs. The type atlas is a silhouette mask tinted by the UI. `npm run palette` rebuilds the color table after a deliberate swatch change.

```sh
npm run resources
npm run build:server
npm run build
.venv/bin/python tools/audit.py
```

The importer also builds the local microphone permission bridge from Rust and Objective-C. The audit uses `gm-cli` ResourceTool MCP. No external image or code generator is needed for these steps.

## Check and package

Run `npm run format` for GML, Rust and web sources. The GML formatter verifies that all non-whitespace tokens and comments are unchanged. Use `npm run lint:gml` for a read-only check. For Python, install `tools/requirements-dev.txt` and run `.venv/bin/black tools tests`.

| Command | Coverage |
| --- | --- |
| `npm test` | Rust rules, WebSocket clients, the camera, artwork and SQLite wishlist |
| `npm run test:palette` | Every art sheet, imported sprite copy, lookup table and GML color literal |
| `bash tests/gallery.sh --full` | Native frames across outdoor lighting and weather combinations, interiors and menus |
| `npm run test:load` | 16 connected protocol clients and capacity handling |
| `npm run test:browser` | Wishlist, trailer, music, gallery and rail map on two viewport sizes |
| `npm run check` | Mac compilation and self-closing native integration runs, including two-player tests and display scaling |
| `bash tests/gallery.sh` | Deterministic native scene and palette checks |
| `bash tests/contacts.sh` · `bash tests/shuffle.sh` | Two real local clients for the phone and the synchronized dance |
| `.venv/bin/python tests/audio_native.py` | Playback, transitions, positional audio and dance timing |
| `npm run test:tls` | Optional reverse proxy test with Docker Compose |

Run native tests one suite at a time. They create windows and overwrite their own test captures. Use `bash tools/bundle.sh` after compilation, then `bash tools/verify-bundle.sh` to verify the extracted development app. `bash tools/source-archive.sh` packages the source inputs separately.
