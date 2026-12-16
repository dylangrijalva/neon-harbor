# Visual inventory

The [starting register](visual-baseline.json) records 26 source textures and 66 drawing functions or events before the replacement. The current build contains 39 masters. Each visible source has new artwork. The lookup table retains the approved swatches.

The native run recorded 5,222 frames at 480 × 270, including 52 interface states. No captured pixel fell outside the [palette](../art/palette.hex). The tables identify captures by their filenames in the local gallery. Image and frame identifiers below are SHA-256 prefixes. File hashes use PNG bytes. Frame hashes use decoded RGB.

GameMaker VM SHA-256 `5ed236cbb434235f463bbbdb3eabee722a9bd136a8475e0767d2e66bd0baf3ff`

## Current masters

| Source | Size | Generator | Coverage | File hash |
| --- | --- | --- | --- | --- |
| [actors_body](../art/actors_body.png) | 1536 × 924 | [actors.py](../tools/actors.py) | Torsos, sleeves, hands, equipment and gestures | bb4f91921db4 |
| [actors_head](../art/actors_head.png) | 1536 × 840 | [actors.py](../tools/actors.py) | Faces, expressions, hair and accessories | e2a80966b8c8 |
| [actors_legs](../art/actors_legs.png) | 1536 × 240 | [actors.py](../tools/actors.py) | Legs, soles, stepping, sitting and dance poses | 8ee7e258c915 |
| [cast](../art/cast.png) | 576 × 1536 | [cast.py](../tools/cast.py) | Carried items, clothing details and weather poses | db3e12fac09e |
| [details](../art/details.png) | 768 × 1908 | [details.py](../tools/details.py) | 16 animation strips in 59 size rows, eight frames per row | cade1c7ec13a |
| [floor0](../art/floor0.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Lantern Market, six separate ground floors | 17911ae84657 |
| [floor1](../art/floor1.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Rustworks, six separate ground floors | 423cb0b762d2 |
| [floor2](../art/floor2.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Neon Heights, six separate ground floors | ee2e57f65cef |
| [floor3](../art/floor3.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Old Harbor, six separate ground floors | 2034fcfcade9 |
| [floor4](../art/floor4.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Underground City, six separate ground floors | 0c20a4c7e034 |
| [floor5](../art/floor5.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Green District, six separate ground floors | 3ebd5f76c89b |
| [floor6](../art/floor6.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Central Station, six separate ground floors | da5d875dbea6 |
| [floor7](../art/floor7.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Sky District, six separate ground floors | a2aadf07d5fa |
| [ink](../art/ink.png) | 512 × 512 | [palette.mjs](../tools/palette.mjs) | Unchanged 64³ lookup for the 256 approved swatches | b7dc55883bab |
| [interface](../art/interface.png) | 512 × 560 | [interface.mjs](../tools/interface.mjs) | Panels, title, pass, train, skyline, route map, 41 pictograms, cursor and menu states | 41fc58538e08 |
| [life](../art/life.png) | 1024 × 216 | [life.py](../tools/life.py) | 16 stairs, eight cabinets, ten objects, three signals, two notes, eight canopies | 4892a1fe001e |
| [loft0](../art/loft0.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Lantern Market, six separate upstairs rooms | 079c5220872a |
| [loft1](../art/loft1.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Rustworks, six separate upstairs rooms | 94c6ea36e6a5 |
| [loft2](../art/loft2.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Neon Heights, six separate upstairs rooms | 83c0938e1b1b |
| [loft3](../art/loft3.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Old Harbor, six separate upstairs rooms | 2ba2c7fde5e9 |
| [loft4](../art/loft4.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Underground City, six separate upstairs rooms | d4294fe1e376 |
| [loft5](../art/loft5.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Green District, six separate upstairs rooms | 36aa5260719b |
| [loft6](../art/loft6.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Central Station, six separate upstairs rooms | e7b921ca6daa |
| [loft7](../art/loft7.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Sky District, six separate upstairs rooms | 856e680b5308 |
| [props](../art/props.png) | 1536 × 1024 | [streetside.mjs](../tools/streetside.mjs) | Benches, street lights, fence spans, reeds, fans, cats, birds, vehicles, plaques and suspended spans | b8e93cb2f444 |
| [quay0](../art/quay0.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Lantern Market, skyline, alleys, roofs, six facades, doors, paving and curb | f6649c7667dc |
| [quay1](../art/quay1.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Rustworks, skyline, alleys, roofs, six facades, doors, paving and curb | 7b8139792f7b |
| [quay2](../art/quay2.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Neon Heights, skyline, alleys, roofs, six facades, doors, paving and curb | c4c29e093c05 |
| [quay3](../art/quay3.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Old Harbor, skyline, alleys, roofs, six facades, doors, paving and curb | dccc6238bc91 |
| [quay4](../art/quay4.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Underground City, skyline, alleys, roofs, six facades, doors, paving and curb | 397e26d47f87 |
| [quay5](../art/quay5.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Green District, skyline, alleys, roofs, six facades, doors, paving and curb | 082dd5e99042 |
| [quay6](../art/quay6.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Central Station, skyline, alleys, roofs, six facades, doors, paving and curb | 02a9cb664260 |
| [quay7](../art/quay7.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Sky District, skyline, alleys, roofs, six facades, doors, paving and curb | b4bd0523dd31 |
| [sheetj](../art/sheetj.png) | 960 × 540 | [terraces.py](../tools/terraces.py) | Lantern Market through Old Harbor, four terraces | 98a8f7c3287a |
| [sheetk](../art/sheetk.png) | 960 × 540 | [terraces.py](../tools/terraces.py) | Underground City through Sky District, four terraces | 7c326d86e9f2 |
| [train](../art/train.png) | 282 × 37 | [streets.mjs](../tools/streets.mjs) | Three-car station window animation | 3b6508160bd2 |
| [type](../art/type.png) | 192 × 1488 | [lettering.py](../tools/lettering.py) | Custom alphabet, numerals, punctuation and accented characters with Tiny5 fallback | acf8119ce62f |
| [verge](../art/verge.png) | 1440 × 768 | [streets.mjs](../tools/streets.mjs) | Eight foreground strips for locally faded foliage, trusses, pipes and mooring posts | cf60b696bc55 |
| [weather](../art/weather.png) | 192 × 288 | [streetside.mjs](../tools/streetside.mjs) | Nine eight-cell rows for pickups, lanterns, leaves, rain, splashes, steam, motes, snowflakes and drifts | 83f7fc904b51 |

## Frame coverage

The layered character sheets retain the original frame keys. The redraw covers 764 populated head and accessory cells, 2,015 upper body cells, 960 leg cells and 384 carried prop frames. The animation review includes 23 actions, with 32 shuffle frames and 16 frames per other action. Separate fixtures use 47 occupied cells, and the animated detail sheet contains 472 occupied cells.

## Retired sources

The corresponding GameMaker sprites and groups were removed. The import test checks the master, sprite metadata, frame and editable layer against one another.

| Former master | File hash | Current source |
| --- | --- | --- |
| block61 | 988a0f41622c | quay0–7 |
| gates | e27b16478332 | quay0–7 |
| paving | 1842c19d9179 | quay0–7 |
| roofs | dcea21907094 | quay0–7 |
| sheeta | b42ed67a0007 | quay0–7 |
| sheetb | c060027ef282 | quay0–7 |
| sheetc | a7b295cb9fde | quay0–7 |
| sheetd | 78234c6d3a5a | quay0–7 |
| sheete | e55426b6cb61 | quay0–7 |
| sheetf | 032d1b29bd88 | quay0–7 and train |
| sheetg | 0b0147e1f455 | floor0–7 |
| sheeth | 75e8ea0a5d41 | floor0–7 |
| sheeti | 462862ce1055 | floor0–7 |
| sheetl | a64ff510ce67 | loft0–7 |
| sheetm | 1441dcd80c06 | loft0–7 |

## Address review

Every row has a native street view and independent ground and upper room captures. The location number in the first column is the shared gameplay address. Frontage plans share threshold y = 174 with the server. The camera follows the original walkable limits.

| District and door | Entrance | Roof and facade | Ground capture | Upper room | Upper capture |
| --- | --- | --- | --- | --- | --- |
| Lantern Market / 0 | Dragon Passage | rose / cedar | d0-door0 · 5dce3b8233ca | Lantern Stitchery | d0-upper0 · e9e8b96363ba |
| Lantern Market / 1 | Mikan Grocer | jade / ivory | d0-door1 · 17c0c2c9691f | Roof Nursery | d0-upper1 · f7838a816a35 |
| Lantern Market / 2 | Goldfin Noodles | slate / rose | d0-door2 · 189016b57ae2 | Goldfin Family Flat | d0-upper2 · a182db645024 |
| Lantern Market / 3 | Teacup Terrace | pine / ivory | d0-door3 · e808e4bd370d | Tea Tin Studio | d0-upper3 · c0c2901dfdaa |
| Lantern Market / 4 | Gatehouse Halt | brass / cedar | d0-door4 · 8e74306f6af0 | Kite Line Signals | d0-upper4 · ccd9693b15b3 |
| Lantern Market / 5 | Lantern Flats | clay / ivory | d0-door5 · 5902a3f3c00e | Reed's Workroom | d0-upper5 · f1ae25ef5bd0 |
| Rustworks / 0 | Foundry Nine | zinc / clay | d1-door0 · 0cfb81608018 | Coil Bench | d1-upper0 · d1f18acb8153 |
| Rustworks / 1 | Stack House | rose / zinc | d1-door1 · 2b2ab7b0cabf | Orla's Spare Room | d1-upper1 · 986bda8d8ad4 |
| Rustworks / 2 | Kiln Repair | cedar / clay | d1-door2 · 6b24c3a3e112 | Mould Archive | d1-upper2 · 4f9a17dc55e0 |
| Rustworks / 3 | Boiler Platform | slate / brass | d1-door3 · 00a5322f5f99 | Pressure Control | d1-upper3 · 63219e032bbd |
| Rustworks / 4 | Rivet Supply | clay / ivory | d1-door4 · 0e05d9b2a9d1 | Parts Loft | d1-upper4 · 3d049d7fe251 |
| Rustworks / 5 | Lift Twelve | zinc / cedar | d1-door5 · 25ac83e1f0cd | Lift Survey | d1-upper5 · 5d7fdb083086 |
| Neon Heights / 0 | Orchid Tower | jade / ice | d2-door0 · a5c7543a6f69 | Balcony Garden | d2-upper0 · f989ff67635c |
| Neon Heights / 1 | Rose Monorail | lilac / indigo | d2-door1 · 507e5bda07b8 | Monorail Control | d2-upper1 · 7a9f7a437377 |
| Neon Heights / 2 | Starlight Arcade | indigo / lilac | d2-door2 · af9080d3b2f6 | Chiptune Room | d2-upper2 · d1a40859c125 |
| Neon Heights / 3 | Sunset Canteen | rose / ivory | d2-door3 · 4a0891b587a7 | Staff Bunks | d2-upper3 · 0aedbb07007d |
| Neon Heights / 4 | Cloud Wash | ice / zinc | d2-door4 · 98ea7a748761 | Ribbon Workshop | d2-upper4 · 70c36674b3a7 |
| Neon Heights / 5 | Lotus Hotel | lilac / clay | d2-door5 · 33e3c2364071 | Moon Suite | d2-upper5 · df20b868c271 |
| Old Harbor / 0 | Minnow Bait | rose / ivory | d3-door0 · d33a9a9f5108 | Tide Charts | d3-upper0 · a5d8f8f7b8f2 |
| Old Harbor / 1 | Skiff Yard | jade / cedar | d3-door1 · 6fe7b50275d4 | Marine Radio | d3-upper1 · 3b077ff06b5f |
| Old Harbor / 2 | Mackerel Bar | slate / ivory | d3-door2 · 02387b7c6712 | Galley Bunks | d3-upper2 · d37a1050b4b6 |
| Old Harbor / 3 | Quay Station | ice / clay | d3-door3 · 60e261554e15 | Harbor Dispatch | d3-upper3 · 08688e0d8824 |
| Old Harbor / 4 | Beacon Hotel | rose / ivory | d3-door4 · 28b0831be4a7 | Pilot's Suite | d3-upper4 · b54989074c40 |
| Old Harbor / 5 | Crane Vault | zinc / indigo | d3-door5 · 517c2af23c3f | Customs Attic | d3-upper5 · e3691e3450f1 |
| Underground City / 0 | Blue Culvert | jade / slate | d4-door0 · 33e106944872 | River Survey | d4-upper0 · d401dfd40d49 |
| Underground City / 1 | Spore Wash | lilac / ice | d4-door1 · 57725e22d991 | Lost Property | d4-upper1 · 8e82fc442993 |
| Underground City / 2 | Tunnel Exchange | indigo / zinc | d4-door2 · b5c4fc8daa78 | Night Dispatch | d4-upper2 · 5b85bd424e34 |
| Underground City / 3 | Below Market | brass / cedar | d4-door3 · 572e6f458e74 | Moss Lab | d4-upper3 · 71606eff5e20 |
| Underground City / 4 | Dynamo Service | zinc / pine | d4-door4 · d274350b2d3c | Valve Clinic | d4-upper4 · 8eaedce27493 |
| Underground City / 5 | Dripstone Flats | ice / slate | d4-door5 · c3ef7fc9d96e | Poolside Flat | d4-upper5 · 69499122facd |
| Green District / 0 | Branch Library | pine / ivory | d5-door0 · 1d265b41c4c5 | Roof Herbarium | d5-upper0 · 1cf985eebba3 |
| Green District / 1 | Canopy House | clay / pine | d5-door1 · 4ba144ba6889 | Dyer's Attic | d5-upper1 · 7aa0648ebdd1 |
| Green District / 2 | Glasshouse | jade / ivory | d5-door2 · 2c8eae9b6599 | Seed Vault | d5-upper2 · 632f89be1e80 |
| Green District / 3 | Wisteria Cafe | lilac / cedar | d5-door3 · 2ffe1b125bf2 | Listening Room | d5-upper3 · 42a805541162 |
| Green District / 4 | Pavilion Halt | pine / brass | d5-door4 · 238aa43d41fe | Garden Signals | d5-upper4 · 8539103971b9 |
| Green District / 5 | Root Shrine | cedar / jade | d5-door5 · 08e0be4760c3 | Canopy Lookout | d5-upper5 · 95c00d745269 |
| Central Station / 0 | Clockside Rooms | slate / ivory | d6-door0 · 6c8e15ecb7bd | Porter's Flat | d6-upper0 · c641860dd84a |
| Central Station / 1 | Star Palace | rose / ice | d6-door1 · cbe38c389c07 | Whale Studio | d6-upper1 · 01b9fe55ed4e |
| Central Station / 2 | Central Station | jade / ivory | d6-door2 · 5ee924144441 | Signal Office | d6-upper2 · b58f754cc229 |
| Central Station / 3 | Last Train Ramen | clay / cedar | d6-door3 · c4635ec201f1 | Family Apartment | d6-upper3 · ee2b5d223f04 |
| Central Station / 4 | Night Basket | ice / ivory | d6-door4 · c5597550c559 | Stock Room | d6-upper4 · 765b59d2d085 |
| Central Station / 5 | Bubble Wash | zinc / clay | d6-door5 · b924753ffef7 | Mending Loft | d6-upper5 · 4d2f1096d7d7 |
| Sky District / 0 | Sunline Hotel | lilac / ivory | d7-door0 · 46ca2d7c2152 | Dawn Suite | d7-upper0 · c8bb91370351 |
| Sky District / 1 | Cloud Deck Cafe | jade / cedar | d7-door1 · 4171986fd0c5 | Wind Garden | d7-upper1 · a135afe35b6a |
| Sky District / 2 | High Line | ice / ivory | d7-door2 · 55bdf79db786 | Sky Dispatch | d7-upper2 · 83edce235b39 |
| Sky District / 3 | Aerial House | clay / ice | d7-door3 · 3b877073d25d | Weather Studio | d7-upper3 · 24daa768600e |
| Sky District / 4 | Relay Workshop | zinc / cedar | d7-door4 · 605710f75f3a | Antenna Bench | d7-upper4 · 79bccf188c61 |
| Sky District / 5 | Wind Door | indigo / ivory | d7-door5 · 1b5484f8e8c2 | Survey Loft | d7-upper5 · ed476546c6db |

| District | West | Midpoint | East | Terrace at night |
| --- | --- | --- | --- | --- |
| Lantern Market | d0-block0 · b1f5d070c155 | d0-block1 · 025388ebd27e | d0-block2 · a173ecb0ec95 | d0-terrace0 · fedd9b7f9e37 |
| Rustworks | d1-block0 · e5b7f47367f8 | d1-block1 · 54a079c39709 | d1-block2 · c7590a9b04ae | d1-terrace0 · 10e51abd1b80 |
| Neon Heights | d2-block0 · 33734cf3356e | d2-block1 · 5a67b7bca3e4 | d2-block2 · 3c71291b4337 | d2-terrace0 · 4ec59d1ef440 |
| Old Harbor | d3-block0 · 850326d534e0 | d3-block1 · 5daa4343afa2 | d3-block2 · 7dc9766a0364 | d3-terrace0 · 383b2314d987 |
| Underground City | d4-block0 · d52eaf729dc7 | d4-block1 · 3f92edea11f2 | d4-block2 · 3d70ca4cc576 | d4-terrace0 · f69c7c585367 |
| Green District | d5-block0 · 0e5317ca2c04 | d5-block1 · 544701e759fa | d5-block2 · 8a6962791d47 | d5-terrace0 · 9c771a65e85a |
| Central Station | d6-block0 · 60f7319cf9a5 | d6-block1 · b306c453e417 | d6-block2 · d0364289bb75 | d6-terrace0 · 2c6ed3c853c5 |
| Sky District | d7-block0 · 926aeb8f471f | d7-block1 · b9493298879d | d7-block2 · 9c802c692ed4 | d7-terrace0 · 2752638f71a2 |

## Interface review

| Capture | Colors | Frame hash |
| --- | --- | --- |
| ui-actions | 76 | a92dbe84407c |
| ui-bag | 62 | f383f51747bf |
| ui-bag-empty | 55 | e430786a6452 |
| ui-bag-finds | 62 | 473432f13ec4 |
| ui-bindings | 54 | 86ec588c0a3a |
| ui-bindings-rebind | 54 | c3d74586a1a2 |
| ui-chat | 121 | 8b5a94b36bb1 |
| ui-chat-session | 121 | d1ca572fb9ee |
| ui-code | 54 | 9be04935bddd |
| ui-dialogue | 136 | 790c13dde659 |
| ui-discord-browser | 54 | 4da7b541878a |
| ui-discord-checking | 54 | 7d84268b4b32 |
| ui-discord-code | 53 | 24a75077cea6 |
| ui-discord-connecting | 37 | 2df331161c0b |
| ui-discord-signout | 54 | feb930ae1a98 |
| ui-emote | 70 | 919a9d9121f6 |
| ui-emote-center | 70 | 6386fd0a1f2a |
| ui-emote-hover | 70 | 0bd74053a322 |
| ui-hud-arcade | 141 | 75ee4c1eee37 |
| ui-hud-departure | 144 | 093b85350cab |
| ui-hud-notifications | 144 | d0031150b478 |
| ui-hud-voice | 144 | e450b1f4826f |
| ui-invite | 54 | fb0026ebe55c |
| ui-invite-address | 54 | ecd4c4cda8cb |
| ui-journal | 58 | ff1151a970fb |
| ui-lobby | 67 | d6960dfd4234 |
| ui-lobby-boarding | 23 | 78115bbd59ef |
| ui-lobby-connecting | 39 | d51edab893d9 |
| ui-map | 59 | 18fde60041c0 |
| ui-map-home | 59 | 949553cc65d6 |
| ui-name | 53 | f5337bc1a57e |
| ui-name-accent | 53 | 443af58a9dfe |
| ui-phone | 69 | dc44964fc546 |
| ui-phone-away | 52 | 9e8bee2efe26 |
| ui-phone-blocked | 70 | 825d05dbcfeb |
| ui-phone-empty | 65 | 49b0574cbb55 |
| ui-phone-pending | 69 | 987520bd47bc |
| ui-phone-remove | 70 | 71c0130f1a3c |
| ui-phone-request | 69 | 76f06ddd58cb |
| ui-phone-thread | 52 | 843544a609eb |
| ui-players | 66 | b52999958d6f |
| ui-players-peer | 71 | 2b872d09d81f |
| ui-server | 53 | dd585cabb707 |
| ui-settings | 55 | 11664c5f40e1 |
| ui-settings-pressed | 56 | 6e7b354a7159 |
| ui-settings-toggle | 54 | 003b6bc25848 |
| ui-style | 67 | 3c08863d9d8f |
| ui-title | 130 | 14d7f3e751c7 |
| ui-title-hover | 130 | 81e3e27b5ba7 |
| ui-title-pressed | 130 | 2a0cee75aa39 |
| ui-wallet | 57 | 7053bcb4dd86 |
| ui-wallet-empty | 44 | 28e89d09d75c |

## Drawing code

These functions and events draw or compose content directly. Some retain their original control flow and now consume the new artwork. The table separates rendering code from movement, interaction and protocol logic.

| Source | Drawing functions or events | File hash |
| --- | --- | --- |
| [Draw_0.gml](../objects/obj_game_controller/Draw_0.gml) | Draw_0.gml | d1bad3d40723 |
| [scr_building_details.gml](../scripts/scr_building_details/scr_building_details.gml) | nh_detail_frame, nh_detail_window, nh_detail_water, nh_detail_garden, nh_detail_interior, nh_details | 42ffe5bade5a |
| [scr_contacts_and_messages.gml](../scripts/scr_contacts_and_messages/scr_contacts_and_messages.gml) | nh_phone_badge, nh_phone_list, nh_phone_card, nh_phone_conversation, nh_phone_draw | eea45bb62984 |
| [scr_discord_sign_in.gml](../scripts/scr_discord_sign_in/scr_discord_sign_in.gml) | nh_discord_draw | 71926bdc6481 |
| [scr_display_and_streaming.gml](../scripts/scr_display_and_streaming/scr_display_and_streaming.gml) | nh_present, nh_boarding | 24e53fa67588 |
| [scr_head_up_display.gml](../scripts/scr_head_up_display/scr_head_up_display.gml) | nh_meter, nh_coin_hud, nh_hud | deef82071f97 |
| [scr_interface_components.gml](../scripts/scr_interface_components/scr_interface_components.gml) | nh_inlay, nh_box, nh_stamp, nh_rivet, nh_keycap, nh_pointer, nh_shade, nh_field, nh_text, nh_center, nh_host_label, nh_wrap, nh_row, nh_card_stamp, nh_platform, nh_card | 728694afc4b2 |
| [scr_interface_router.gml](../scripts/scr_interface_router/scr_interface_router.gml) | nh_interface | 8241c2ae8425 |
| [scr_interior_fixtures.gml](../scripts/scr_interior_fixtures/scr_interior_fixtures.gml) | nh_life_cell, nh_upper, nh_stitch, nh_house_runner, nh_fixtures, nh_door_activity, nh_job_detail, nh_crossing | 6a98bb8368d8 |
| [scr_menu_screens.gml](../scripts/scr_menu_screens/scr_menu_screens.gml) | nh_marquee, nh_title, nh_route, nh_input_pass, nh_roster_pass, nh_log_page, nh_speech, nh_preferences | 787dc913a491 |
| [scr_nameplates.gml](../scripts/scr_nameplates/scr_nameplates.gml) | nh_plates | 575853bf947d |
| [scr_palette_mapping.gml](../scripts/scr_palette_mapping/scr_palette_mapping.gml) | nh_palette_apply | 666c0cae2682 |
| [scr_player_animation.gml](../scripts/scr_player_animation/scr_player_animation.gml) | nh_actor_layer, nh_actor | ace8dcf0f4e3 |
| [scr_player_gestures.gml](../scripts/scr_player_gestures/scr_player_gestures.gml) | nh_chat_draw, nh_wheel | 6e9544f739f8 |
| [scr_resident_animation.gml](../scripts/scr_resident_animation/scr_resident_animation.gml) | nh_cast_prop, nh_cast_actor | daac3cf631d9 |
| [scr_satchel_and_wallet.gml](../scripts/scr_satchel_and_wallet/scr_satchel_and_wallet.gml) | nh_satchel, nh_wallet | 20ef414ccba7 |
| [scr_shopfront_lighting.gml](../scripts/scr_shopfront_lighting/scr_shopfront_lighting.gml) | nh_gates | 6b8ea3373c4f |
| [scr_street_props.gml](../scripts/scr_street_props/scr_street_props.gml) | nh_prop_cell, nh_props | 96f35d704a39 |
| [scr_terrace_relays.gml](../scripts/scr_terrace_relays/scr_terrace_relays.gml) | nh_junctions, nh_relay, nh_deck_lights, nh_terrace | b0873fb83a6f |
| [scr_voice_chat.gml](../scripts/scr_voice_chat/scr_voice_chat.gml) | nh_voice_mic_badge, nh_voice_peer_badge, nh_voice_hud | 55ab2f884372 |
| [scr_weather_effects.gml](../scripts/scr_weather_effects/scr_weather_effects.gml) | nh_weather_frame, nh_snowfall, nh_snow_banks, nh_festival, nh_atmosphere, nh_cast_shadow, nh_contact | d7e60952fa8b |
| [scr_world_rendering.gml](../scripts/scr_world_rendering/scr_world_rendering.gml) | nh_init_world, nh_backdrop, nh_glow, nh_steam, nh_backdrop_light, nh_street, nh_particles, nh_people, nh_scene | d628a7e01563 |
| [scr_camera_tracking.gml](../scripts/scr_camera_tracking/scr_camera_tracking.gml) | Lead, room bounds, scripted framing and rail arrival | 3d415c67cd64 |
| [sh_environment_lighting.fsh](../shaders/sh_environment_lighting/sh_environment_lighting.fsh) | Apertures, exposure, wet surfaces, fog and local illumination | b6ba5558cd91 |
| [sh_palette_mapping.fsh](../shaders/sh_palette_mapping/sh_palette_mapping.fsh) | Final palette mapping including labels and menus | b27743fd83ce |
| [Harbor.swift](../tools/Harbor.swift) | Native launcher, selector, keycaps and editable host field | 53d335b612d4 |
| [app.sh](../tools/app.sh) | macOS railcar icon | bf10e0025d4b |

Former drawing entry points that are now delegated or retired include `objects/obj_harbor/Draw_0.gml`, `nh_sign_letters`.

## Reproduce

Run `npm run art`, `npm run build` and `bash tests/gallery.sh --full --output .build/visual-redraw`. Follow the [lighting and camera comparison](visual-reference.md), then run `node tools/visual-inventory.mjs .build/visual-redraw` to refresh the tables.
