# Asset register

The game uses **39 PNGs** in [art](art). The 38 artwork and type sheets contain the city, its residents and its interface. The remaining file, `ink.png`, is a color lookup table shared by every scene. The [visual inventory](documentation/visual-inventory.md) tracks the drawings and the [visual study](documentation/visual-reference.md) explains the measurements behind the palette, perspective and scale.

The drawing programs below start from pixel coordinates, shapes, color ramps and animation poses. To regenerate the game images and their GameMaker imports, follow the [developer guide](DEVELOPING.md#edit-an-asset) and run `npm run art`. The build runs without the reference images.

| Source | Contents | Origin and terms |
| --- | --- | --- |
| [Master palette](art/palette.hex), [palette generator](tools/palette.mjs) and [final shader](shaders/sh_palette_mapping/sh_palette_mapping.fsh) | 256 RGB colors and the 512 × 512 lookup texture `ink.png` | Swatches sampled from twelve stills in the [official Eastward gallery](https://eastwardgame.com/media/). The color table and shader are original project code. The reference stills remain outside the game. |
| [Street plans](data/frontages.json), [street drawings](tools/streets.mjs) and [drawing tools](tools/mosaic.mjs) | `quay0.png` through `quay7.png`, `verge.png` and `train.png` | Original district panoramas, 48 facades, pavement, rooflines, foreground scenery and railcar |
| [Street details](tools/streetside.mjs) | `props.png` and `weather.png` | Original benches, vehicles, animals, suspended decorations, coins, lanterns, leaves, rain, splashes, steam, glints, snowflakes and drifts |
| [Ground floors](tools/ground.mjs) and [building records](data/buildings.json) | `floor0.png` through `floor7.png` | Original cutaways of all 48 public interiors, six per district |
| [Upstairs rooms](tools/lofts.py), [terraces](tools/terraces.py) and [shared drawing tools](tools/lofts_art.py) | `loft0.png` through `loft7.png`, `sheetj.png` and `sheetk.png` | Original drawings for 48 upper rooms and eight district overlooks |
| [Room fittings](tools/life.py) and [animated details](tools/details.py) | `life.png` and `details.png` | Original stairs, keepsakes, gates, counter staff, machinery and animated signs |
| [Character layers](tools/actors.py) and [cast animation](tools/cast.py) | `actors_head.png`, `actors_body.png`, `actors_legs.png` and `cast.png` | Original faces, hair, clothing, gestures, gait, accessories, animated props and canopies |
| [Interface drawings](tools/interface.mjs) and [menu renderer](scripts/scr_interface_components/scr_interface_components.gml) | `interface.png`, a 512 × 560 sheet | Original station clock and marquee, ticket frames, coast and railway map, portrait window, train and 41 pictograms |
| [Station lettering](tools/lettering.py), [importer](tools/resources.py) and [Tiny5](fonts/Tiny5.ttf) | `type.png`, a tintable glyph atlas | Original Latin lettering, numbers, punctuation and accents. Additional glyphs come from Tiny5, copyright 2022–2024 The Tiny5 Project Authors. [Google Fonts distribution](https://github.com/google/fonts/tree/main/ofl/tiny5). Retain the [SIL Open Font License 1.1 and notice](fonts/OFL.txt) when distributing. |
| tools/music.py and audio/ | 15 original compositions, two adaptive parts, 12 ambience loops, 28 one-shots including the Citrus Shuffle | Project-authored synthesis with NumPy and SoundFile. No sampled recordings, soundfonts or existing music. |
| shaders/sh_environment_lighting, scripts and objects | Drawing, lighting, surface effects, terrain, UI, motion and audio mixing | Original project code |
| [Tilesets](tools/tilesets.py) | 26 GameMaker tilesets in `tilesets/` | Compiled from the street, interior and terrace art with one reserved row |
| sprites/ and sounds/ | GameMaker import copies | Same terms as the corresponding files in art/ and audio/ |
| [Mac launcher](tools/Harbor.swift) and [app assembly](tools/app.sh) | Central Station backdrop, marquee and railcar icon | The launcher uses `quay6.png` and `interface.png`. Original Swift drawing code generates the icon. |
| marketing/public/assets | Original sunset illustrations generated with OpenAI image generation using Neon Harbor references, hand-coded SVG title and emblem, theme and gameplay media | Project artwork and recordings. The trailer uses game captures and synthesized audio. |
| marketing/public/assets fonts | Tiny5 and DM Sans | SIL Open Font License 1.1. See the [Tiny5](marketing/public/assets/tiny5-license.txt) and [DM Sans](marketing/public/assets/dm-sans-license.txt) notices. |
| documentation/screenshots, documentation/shuffle.gif and documentation/shuffle.mp4 | Native application-surface captures | Generated during test play, subject to the embedded assets' terms |

The original project assets have no separate third-party asset license. The project owner decides their distribution terms. The GameMaker runtime is installed separately. Its tools and runner are subject to GameMaker's own terms. The Rust server uses Axum, Tokio and rusqlite with bundled SQLite. [Dependency notices](documentation/THIRD-PARTY.txt) are generated from the [locked source packages](server-rs/Cargo.lock). The Node test harness uses MIT-licensed ws. The native launcher, railcar icon and microphone permission bridge are original project code. No third-party game artwork, maps, characters, source code, or recordings are included.

## Visual and sound references

I reviewed the [official Eastward site](https://eastwardgame.com/), its [media gallery](https://eastwardgame.com/media/), the [launch trailer on Steam](https://store.steampowered.com/app/977880/Eastward/), and the [publisher's composer discussion](https://store.steampowered.com/news/posts/?appids=977880&enddate=1632824631&feed=steam_community_announcements). These informed the following choices.

The street compositions concentrate hardware, signage and small stories around windows and entrances. A quieter walking band carries the silhouettes. Warm shop interiors meet blue-green shadows, and the lower foreground moves across the picture as the camera follows. The station clock and the relay pylons connect the neighborhoods visually. The trailer's shop and conversation scenes around 72–78 seconds show how a steady camera and high-contrast dialogue can hold attention in a busy environment. Neon Harbor uses small floating names, a separate dialogue panel and distinct colors for locals and friends.

Short characters leave space for overhead signs and weather. Clothing, hair, eyes and limbs animate independently. Small loops on the counter and roofline keep stationary views active. District arrangements use different chords, instrumentation and rhythm, with a recurring signal figure under weather changes. The native mixer separates nearby street sounds, UI cues and the score.

The [building inventory](BUILDINGS.md) pairs the two stories at each address. At Mikan Grocer, a fruit delivery downstairs and a plant in the Roof Nursery tell two parts of the same story. Both rooms keep the same district and door number in their respective sheets. Runtime layers add furniture clues, stair signs, character shadows and moving details to each view.

GameMaker references for the renderer include [dynamic texture loading](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Textures/texturegroup_load.htm), [readiness states](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Textures/texturegroup_get_status.htm) and [manual application-surface presentation](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Drawing/Surfaces/application_surface_draw_enable.htm).
