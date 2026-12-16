# Asset register

| Source | Contents | Origin and terms |
| --- | --- | --- |
| art/block61.png, art/sheeta.png through art/sheetm.png | Central Station, city streets, interiors, ferry and rail scenery, district terraces and eight upstairs layouts | Redrawn with OpenAI image generation using the original Neon Harbor illustrations for layout. Compiled into 14 editable 1:1 pixel sheets with tools/scenery.mjs. Retain under the terms applicable to the project owner’s generated output. |
| [art/palette.hex](art/palette.hex), art/ink.png, tools/palette.mjs and shaders/sh_ink | 256 RGB swatches and an original lookup texture for the final image | Selected from twelve JPEGs in the [Eastward gallery](https://eastwardgame.com/media/). This is a measured selection of visible colors. The source images stay outside the project. See [the study](documentation/visual-reference.md). |
| tools/paving.mjs, tools/roofs.mjs and corresponding sheets | Street surfaces, borders and roof details | Original project drawings |
| tools/cast.py and art/cast.png | Animated character props and umbrellas | Original project pixel drawings |
| tools/actors.py, art/actors_*.png | Layered faces, hair, clothing, gestures, gait and accessories | Original project pixel drawings, deterministic Pillow generation |
| tools/props.py, tools/details.py and tools/life.py, corresponding art PNGs | Animated street and shop props, animals, counter staff, machines, and lights | Original project pixel drawings |
| tools/music.py and audio/ | 15 original compositions, two adaptive parts, 12 ambience loops, 28 one-shots including the Citrus Shuffle | Project-authored synthesis with NumPy and SoundFile. No sampled recordings, soundfonts or existing music. |
| shaders/sh_city, scripts and objects | Drawing, lighting, surface effects, terrain, UI, motion and audio mixing | Original project code |
| fonts/Tiny5.ttf and art/type.png | Tiny5 and rasterized glyphs | Copyright 2022–2024 The Tiny5 Project Authors. [Google Fonts distribution](https://github.com/google/fonts/tree/main/ofl/tiny5). [SIL Open Font License 1.1](fonts/OFL.txt) included. Retain the notice and license when distributing. |
| sprites/ and sounds/ | GameMaker import copies | Same terms as the corresponding files in art/ and audio/ |
| marketing/public/assets | Original sunset illustrations generated with OpenAI image generation using Neon Harbor references, hand-coded SVG title and emblem, theme and gameplay media | Project artwork and recordings. The trailer uses game captures and synthesized audio. |
| marketing/public/assets fonts | Tiny5 and DM Sans | SIL Open Font License 1.1. See the [Tiny5](marketing/public/assets/tiny5-license.txt) and [DM Sans](marketing/public/assets/dm-sans-license.txt) notices. |
| documentation/screenshots, documentation/shuffle.gif and documentation/shuffle.mp4 | Native application-surface captures | Generated during test play, subject to the embedded assets' terms |

The original project assets have no separate third-party asset license. The project owner decides their distribution terms. The GameMaker runtime is installed separately. Its tools and runner are subject to GameMaker's own terms. The Rust server uses Axum, Tokio and rusqlite with bundled SQLite. [Dependency notices](documentation/THIRD-PARTY.txt) are generated from the [locked source packages](server-rs/Cargo.lock). The Node test harness uses MIT-licensed ws. The native launcher, railcar icon and microphone permission bridge are original project code. No third-party game artwork, maps, characters, source code, or recordings are included.

## Visual and sound references

I reviewed the [official Eastward site](https://eastwardgame.com/), its [media gallery](https://eastwardgame.com/media/), the [launch trailer on Steam](https://store.steampowered.com/app/977880/Eastward/), and the [publisher's composer discussion](https://store.steampowered.com/news/posts/?appids=977880&enddate=1632824631&feed=steam_community_announcements). These informed the following choices.

The street compositions concentrate hardware, signage and small stories around windows and entrances. A quieter walking band carries the silhouettes. Warm shop interiors meet blue-green shadows, and the lower foreground moves across the picture as the camera follows. The station clock and the relay pylons connect the neighborhoods visually. The trailer's shop and conversation scenes around 72–78 seconds show how a steady camera and high-contrast dialogue can hold attention in a busy environment. Neon Harbor uses small floating names, a separate dialogue panel and distinct colors for locals and friends.

Short characters leave space for overhead signs and weather. Clothing, hair, eyes and limbs animate independently. Small loops on the counter and roofline keep stationary views active. District arrangements use different chords, instrumentation and rhythm, with a recurring signal figure under weather changes. The native mixer separates nearby street sounds, UI cues and the score.

The eight upstairs arrangements use sheets L and M. The [building inventory](BUILDINGS.md) pairs floor stories with rooms. The game draws furniture clues, traffic, stair signs and animated inserts from tools/life.py. The macOS launcher uses the original station illustration and generates its railcar icon from Swift drawing commands in tools/app.sh.

GameMaker references for the renderer include [dynamic texture loading](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Textures/texturegroup_load.htm), [readiness states](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Textures/texturegroup_get_status.htm) and [manual application-surface presentation](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Surfaces/application_surface_draw_enable.htm).
