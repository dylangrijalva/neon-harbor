# Visual inventory

The [starting register](visual-baseline.json) records 26 source textures and 66 drawing functions or events before the replacement. The current build contains 41 masters. Each visible source has new artwork. The lookup table retains the approved swatches.

The native run recorded 5,250 frames at 480 × 270, including 52 interface states. No captured pixel fell outside the [palette](../art/palette.hex). The tables identify captures by their filenames in the local gallery. Image and frame identifiers below are SHA-256 prefixes. File hashes use PNG bytes. Frame hashes use decoded RGB.

GameMaker VM SHA-256 `c01daff360ba4d332bf0b6634f4ccbe984878871ead733c01d1dbb5470682d26`

## Room Editor layouts

The [room directory](../rooms/) contains 113 playable rooms with 1,664 placed instances. 46 object types use 683 selectable sprite frames. The startup controller lives in a separate room. [Inspect and edit the layouts](../DEVELOPING.md#inspect-and-edit-a-room).

| District | Street | Terrace | Ground floors | Upstairs | Instances | Collision guides |
| --- | --- | --- | --- | --- | --- | --- |
| Lantern Market | [Open](../rooms/rm_lantern_market_street/) | [Open](../rooms/rm_lantern_market_terrace/) | 6 | 6 | 205 | 33 |
| Rustworks | [Open](../rooms/rm_rustworks_street/) | [Open](../rooms/rm_rustworks_terrace/) | 6 | 6 | 201 | 33 |
| Neon Heights | [Open](../rooms/rm_neon_heights_street/) | [Open](../rooms/rm_neon_heights_terrace/) | 6 | 6 | 210 | 33 |
| Old Harbor | [Open](../rooms/rm_old_harbor_street/) | [Open](../rooms/rm_old_harbor_terrace/) | 6 | 6 | 227 | 35 |
| Underground City | [Open](../rooms/rm_underground_city_street/) | [Open](../rooms/rm_underground_city_terrace/) | 6 | 6 | 198 | 33 |
| Green District | [Open](../rooms/rm_green_district_street/) | [Open](../rooms/rm_green_district_terrace/) | 6 | 6 | 207 | 33 |
| Central Station | [Open](../rooms/rm_central_station_street/) | [Open](../rooms/rm_central_station_terrace/) | 6 | 6 | 207 | 33 |
| Sky District | [Open](../rooms/rm_sky_district_street/) | [Open](../rooms/rm_sky_district_terrace/) | 6 | 6 | 209 | 33 |

## Bellwake Bay

The [festival deck](../rooms/rm_old_harbor_bellwake_bay/) is an extra destination in Old Harbor. See `bellwake-ferry`, `bellwake-clear`, `bellwake-rain` and `bellwake-snow` for the route and lighting.

| Challenger | Group | Deck position | Native introduction |
| --- | --- | --- | --- |
| Captain Vesper | Tide Choir | 64, 202 | bellwake-rival-00 |
| Oona | Tide Choir | 152, 202 | bellwake-rival-01 |
| Kiln | Tide Choir | 240, 202 | bellwake-rival-02 |
| Purl | Tide Choir | 328, 202 | bellwake-rival-03 |
| Crick | Tide Choir | 416, 202 | bellwake-rival-04 |
| Flax | Tide Choir | 64, 145 | bellwake-rival-05 |
| Morrow | Tide Choir | 152, 145 | bellwake-rival-06 |
| Dot | Tide Choir | 240, 145 | bellwake-rival-07 |
| Glaze | Tide Choir | 328, 145 | bellwake-rival-08 |
| Rook | Tide Choir | 416, 145 | bellwake-rival-09 |
| Solace | Lantern Admiral | 48, 83 | bellwake-rival-10 |
| Nacre | Lantern Admiral | 112, 83 | bellwake-rival-11 |
| Bramble | Lantern Admiral | 176, 83 | bellwake-rival-12 |
| Fig | Sea Emperor | 240, 83 | bellwake-rival-13 |
| Auric | Sea Emperor | 304, 83 | bellwake-rival-14 |
| Thaw | Sea Emperor | 368, 83 | bellwake-rival-15 |
| Cinder | Sea Emperor | 432, 83 | bellwake-rival-16 |

## Current masters

| Source | Size | Generator | Coverage | File hash |
| --- | --- | --- | --- | --- |
| [actors_body](../art/actors_body.png) | 1536 × 924 | [actors.py](../tools/actors.py) | Torsos, sleeves, hands, equipment and gestures | bb4f91921db4 |
| [actors_head](../art/actors_head.png) | 1536 × 840 | [actors.py](../tools/actors.py) | Faces, expressions, hair and accessories | e2a80966b8c8 |
| [actors_legs](../art/actors_legs.png) | 1536 × 240 | [actors.py](../tools/actors.py) | Legs, soles, stepping, sitting and dance poses | 8ee7e258c915 |
| [bellwake](../art/bellwake.png) | 480 × 270 | [bellwake.py](../tools/bellwake.py) | Bellwake Bay, sparring compass, harbor, rigging and gangplank | 5782e03ae4ae |
| [bellwake_cast](../art/bellwake_cast.png) | 544 × 120 | [bellwake_cast.py](../tools/bellwake_cast.py) | Seventeen original challengers in three poses each | 4d4ba6f1c338 |
| [cast](../art/cast.png) | 576 × 1536 | [cast.py](../tools/cast.py) | Carried items, clothing details and weather poses | db3e12fac09e |
| [details](../art/details.png) | 768 × 1908 | [details.py](../tools/details.py) | 16 animation strips in 59 size rows, eight frames per row | cade1c7ec13a |
| [floor0](../art/floor0.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Lantern Market, six separate ground floors | 4d899aafd7cc |
| [floor1](../art/floor1.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Rustworks, six separate ground floors | c9af9b8b54fd |
| [floor2](../art/floor2.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Neon Heights, six separate ground floors | 21ae598ab39c |
| [floor3](../art/floor3.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Old Harbor, six separate ground floors | c46466fb03be |
| [floor4](../art/floor4.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Underground City, six separate ground floors | d636841edae4 |
| [floor5](../art/floor5.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Green District, six separate ground floors | aa1010b4e053 |
| [floor6](../art/floor6.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Central Station, six separate ground floors | 1c5b75d5065d |
| [floor7](../art/floor7.png) | 1440 × 540 | [ground.mjs](../tools/ground.mjs) | Sky District, six separate ground floors | 9a1a5dea7acb |
| [ink](../art/ink.png) | 512 × 512 | [palette.mjs](../tools/palette.mjs) | Unchanged 64³ lookup for the 256 approved swatches | b7dc55883bab |
| [interface](../art/interface.png) | 512 × 560 | [interface.mjs](../tools/interface.mjs) | Panels, title, pass, train, skyline, route map, 41 pictograms, cursor and menu states | 41fc58538e08 |
| [life](../art/life.png) | 1024 × 216 | [life.py](../tools/life.py) | 16 stairs, eight cabinets, ten objects, three signals, two notes, eight canopies | 4892a1fe001e |
| [loft0](../art/loft0.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Lantern Market, six separate upstairs rooms | e789ea89fd8a |
| [loft1](../art/loft1.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Rustworks, six separate upstairs rooms | 0478dc5e724b |
| [loft2](../art/loft2.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Neon Heights, six separate upstairs rooms | b74e661d03f6 |
| [loft3](../art/loft3.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Old Harbor, six separate upstairs rooms | 6cecdd1610d3 |
| [loft4](../art/loft4.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Underground City, six separate upstairs rooms | c39c9ac2dcff |
| [loft5](../art/loft5.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Green District, six separate upstairs rooms | 9c26ef8aff29 |
| [loft6](../art/loft6.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Central Station, six separate upstairs rooms | 506f0423a449 |
| [loft7](../art/loft7.png) | 1440 × 540 | [lofts.py](../tools/lofts.py) | Sky District, six separate upstairs rooms | 2c67489faf02 |
| [props](../art/props.png) | 1536 × 1024 | [streetside.mjs](../tools/streetside.mjs) | Benches, street lights, fence spans, reeds, fans, cats, birds, vehicles, plaques and suspended spans | b8e93cb2f444 |
| [quay0](../art/quay0.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Lantern Market, skyline, alleys, roofs, six facades, doors, paving and curb | d528a3ec129c |
| [quay1](../art/quay1.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Rustworks, skyline, alleys, roofs, six facades, doors, paving and curb | 6110254b9715 |
| [quay2](../art/quay2.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Neon Heights, skyline, alleys, roofs, six facades, doors, paving and curb | 1ff8d2dc38f5 |
| [quay3](../art/quay3.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Old Harbor, skyline, alleys, roofs, six facades, doors, paving and curb | e3dab4adf952 |
| [quay4](../art/quay4.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Underground City, skyline, alleys, roofs, six facades, doors, paving and curb | 1026ae2d0c36 |
| [quay5](../art/quay5.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Green District, skyline, alleys, roofs, six facades, doors, paving and curb | 92977dffe47a |
| [quay6](../art/quay6.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Central Station, skyline, alleys, roofs, six facades, doors, paving and curb | d54d46c6e347 |
| [quay7](../art/quay7.png) | 1440 × 320 | [streets.mjs](../tools/streets.mjs) | Sky District, skyline, alleys, roofs, six facades, doors, paving and curb | 3ac8851bb812 |
| [sheetj](../art/sheetj.png) | 960 × 540 | [terraces.py](../tools/terraces.py) | Lantern Market through Old Harbor, four terraces | fc3a672a44bd |
| [sheetk](../art/sheetk.png) | 960 × 540 | [terraces.py](../tools/terraces.py) | Underground City through Sky District, four terraces | 2c2d5e32ebf1 |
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
| Lantern Market / 0 | Dragon Passage | rose / cedar | d0-door0 · bed775a6c503 | Lantern Stitchery | d0-upper0 · eadbc7a7a04e |
| Lantern Market / 1 | Mikan Grocer | jade / ivory | d0-door1 · b0e62051eda6 | Roof Nursery | d0-upper1 · c19c0f92226b |
| Lantern Market / 2 | Goldfin Noodles | slate / rose | d0-door2 · 1fbff8fb1d5d | Goldfin Family Flat | d0-upper2 · b3b6353cf530 |
| Lantern Market / 3 | Teacup Terrace | pine / ivory | d0-door3 · da396ab1d23c | Tea Tin Studio | d0-upper3 · 4450cff7894b |
| Lantern Market / 4 | Gatehouse Halt | brass / cedar | d0-door4 · bf89299295ff | Kite Line Signals | d0-upper4 · 9c58df122052 |
| Lantern Market / 5 | Lantern Flats | clay / ivory | d0-door5 · 0ff1abd42bb8 | Reed's Workroom | d0-upper5 · 46564ed463a3 |
| Rustworks / 0 | Foundry Nine | zinc / clay | d1-door0 · 5bcf1fb1b93c | Coil Bench | d1-upper0 · 84530078df6d |
| Rustworks / 1 | Stack House | rose / zinc | d1-door1 · c036c2c738f1 | Orla's Spare Room | d1-upper1 · 3491268bad67 |
| Rustworks / 2 | Kiln Repair | cedar / clay | d1-door2 · 339605c8fbc3 | Mould Archive | d1-upper2 · 12386080a376 |
| Rustworks / 3 | Boiler Platform | slate / brass | d1-door3 · ca98fa2b4bd4 | Pressure Control | d1-upper3 · 9363133df905 |
| Rustworks / 4 | Rivet Supply | clay / ivory | d1-door4 · 7b49f595212a | Parts Loft | d1-upper4 · d491517a9669 |
| Rustworks / 5 | Lift Twelve | zinc / cedar | d1-door5 · 7bac3c03697e | Lift Survey | d1-upper5 · b71c695693a0 |
| Neon Heights / 0 | Orchid Tower | jade / ice | d2-door0 · b6a5caea01ee | Balcony Garden | d2-upper0 · 488028803fa0 |
| Neon Heights / 1 | Rose Monorail | lilac / indigo | d2-door1 · b9e1764ba5f4 | Monorail Control | d2-upper1 · 21ae40073024 |
| Neon Heights / 2 | Starlight Arcade | indigo / lilac | d2-door2 · 13ea66e86595 | Chiptune Room | d2-upper2 · 849ed2c1bb29 |
| Neon Heights / 3 | Sunset Canteen | rose / ivory | d2-door3 · d107b04d36b4 | Staff Bunks | d2-upper3 · 0d71fcd5d516 |
| Neon Heights / 4 | Cloud Wash | ice / zinc | d2-door4 · 857735d1ecd7 | Ribbon Workshop | d2-upper4 · 8340ec9d96f3 |
| Neon Heights / 5 | Lotus Hotel | lilac / clay | d2-door5 · ef286d8bdf46 | Moon Suite | d2-upper5 · f8d395012ec6 |
| Old Harbor / 0 | Minnow Bait | rose / ivory | d3-door0 · c80517c1820e | Tide Charts | d3-upper0 · 32273a96f8de |
| Old Harbor / 1 | Skiff Yard | jade / cedar | d3-door1 · 0077893c962e | Marine Radio | d3-upper1 · fe7c9ca7b569 |
| Old Harbor / 2 | Mackerel Bar | slate / ivory | d3-door2 · 0686e0d298db | Galley Bunks | d3-upper2 · 4fadcae7cd02 |
| Old Harbor / 3 | Quay Station | ice / clay | d3-door3 · 3ef81a9f94c8 | Harbor Dispatch | d3-upper3 · f3a7eee02b22 |
| Old Harbor / 4 | Beacon Hotel | rose / ivory | d3-door4 · 150dda2a7fbc | Pilot's Suite | d3-upper4 · 2fff6ddb1f7d |
| Old Harbor / 5 | Crane Vault | zinc / indigo | d3-door5 · c205d95c72d7 | Customs Attic | d3-upper5 · 50b00a39a821 |
| Underground City / 0 | Blue Culvert | jade / slate | d4-door0 · d78873feda39 | River Survey | d4-upper0 · 879f0b5e2128 |
| Underground City / 1 | Spore Wash | lilac / ice | d4-door1 · 8c7490f5ca36 | Lost Property | d4-upper1 · 795ebb6a81d8 |
| Underground City / 2 | Tunnel Exchange | indigo / zinc | d4-door2 · 04e8d5472b09 | Night Dispatch | d4-upper2 · 35e497874448 |
| Underground City / 3 | Below Market | brass / cedar | d4-door3 · fa556e9bc20a | Moss Lab | d4-upper3 · f7392ead6983 |
| Underground City / 4 | Dynamo Service | zinc / pine | d4-door4 · eafbe4f50f13 | Valve Clinic | d4-upper4 · b288b29bd103 |
| Underground City / 5 | Dripstone Flats | ice / slate | d4-door5 · 24aae4e29e74 | Poolside Flat | d4-upper5 · c326e435df76 |
| Green District / 0 | Branch Library | pine / ivory | d5-door0 · 78d3eb750e64 | Roof Herbarium | d5-upper0 · b2f88bd9c25e |
| Green District / 1 | Canopy House | clay / pine | d5-door1 · 568b857e03d3 | Dyer's Attic | d5-upper1 · 426b9c4f973a |
| Green District / 2 | Glasshouse | jade / ivory | d5-door2 · 0fc738f8d3fc | Seed Vault | d5-upper2 · a1d8f830b31c |
| Green District / 3 | Wisteria Cafe | lilac / cedar | d5-door3 · b3b04af5ba5e | Listening Room | d5-upper3 · 0d1cfb5b26dd |
| Green District / 4 | Pavilion Halt | pine / brass | d5-door4 · 6e639985e185 | Garden Signals | d5-upper4 · 1b1aa26372ff |
| Green District / 5 | Root Shrine | cedar / jade | d5-door5 · 9e8142b1c6c1 | Canopy Lookout | d5-upper5 · 0a192b22b736 |
| Central Station / 0 | Clockside Rooms | slate / ivory | d6-door0 · 940efc40d35d | Porter's Flat | d6-upper0 · c781dfd27590 |
| Central Station / 1 | Star Palace | rose / ice | d6-door1 · 148066a2f2d4 | Whale Studio | d6-upper1 · 35668f0cdf44 |
| Central Station / 2 | Central Station | jade / ivory | d6-door2 · 095ffeaddb2d | Signal Office | d6-upper2 · 9d0bc063ce9d |
| Central Station / 3 | Last Train Ramen | clay / cedar | d6-door3 · eff8fff18ea2 | Family Apartment | d6-upper3 · 28f59977455a |
| Central Station / 4 | Night Basket | ice / ivory | d6-door4 · 6877bc8f69d0 | Stock Room | d6-upper4 · fb60cf1b23d8 |
| Central Station / 5 | Bubble Wash | zinc / clay | d6-door5 · 35aa69d0b084 | Mending Loft | d6-upper5 · b96fb830f97b |
| Sky District / 0 | Sunline Hotel | lilac / ivory | d7-door0 · 22cf228f6663 | Dawn Suite | d7-upper0 · 3a7f39c52e17 |
| Sky District / 1 | Cloud Deck Cafe | jade / cedar | d7-door1 · e630a10f042d | Wind Garden | d7-upper1 · 45304cd95fee |
| Sky District / 2 | High Line | ice / ivory | d7-door2 · f39fd23cdc28 | Sky Dispatch | d7-upper2 · 4b44641c9d6d |
| Sky District / 3 | Aerial House | clay / ice | d7-door3 · 5a157efccc1a | Weather Studio | d7-upper3 · 73ca410b7af9 |
| Sky District / 4 | Relay Workshop | zinc / cedar | d7-door4 · c93c3aeb3427 | Antenna Bench | d7-upper4 · a08e4d23369c |
| Sky District / 5 | Wind Door | indigo / ivory | d7-door5 · e0cd5cadffdb | Survey Loft | d7-upper5 · 60b943e66bf9 |

| District | West | Midpoint | East | Terrace at night |
| --- | --- | --- | --- | --- |
| Lantern Market | d0-block0 · a952873fc4d2 | d0-block1 · ded8ca0e3efa | d0-block2 · 034602ec4a50 | d0-terrace0 · f2fd969a9dd2 |
| Rustworks | d1-block0 · 116f4f53c066 | d1-block1 · ada3d653c09d | d1-block2 · ea5e27c9d906 | d1-terrace0 · abf291128c55 |
| Neon Heights | d2-block0 · bb2b6810edc3 | d2-block1 · 549adb9f4e78 | d2-block2 · 23e7e3d558bc | d2-terrace0 · 995da5347672 |
| Old Harbor | d3-block0 · 7581a59c4cca | d3-block1 · 901218161913 | d3-block2 · e6e1338b0f85 | d3-terrace0 · fe11d771cc3e |
| Underground City | d4-block0 · 6bcc1e7ca131 | d4-block1 · f49f0f9cd374 | d4-block2 · 2b552fdd8efc | d4-terrace0 · 15cf5d53b0c4 |
| Green District | d5-block0 · 80f37bbf5daa | d5-block1 · b8e99b9b81f6 | d5-block2 · 4113939fe984 | d5-terrace0 · 9bad5893f67e |
| Central Station | d6-block0 · 84654e60b0fb | d6-block1 · 809bb1d13aa6 | d6-block2 · eb388625ef91 | d6-terrace0 · 8169552beaed |
| Sky District | d7-block0 · 2ef79857b35c | d7-block1 · 92fb7c3c7da5 | d7-block2 · 9eca2dbe0d52 | d7-terrace0 · eec794f4bad4 |

## Interface review

| Capture | Colors | Frame hash |
| --- | --- | --- |
| ui-actions | 78 | 62a011d4a375 |
| ui-bag | 57 | 66c4db466495 |
| ui-bag-empty | 50 | a41ceffdf2de |
| ui-bag-finds | 57 | b15a3e2b3f7f |
| ui-bindings | 49 | 47d2d2094ed1 |
| ui-bindings-rebind | 49 | 2e02836453ef |
| ui-chat | 104 | 8166e3676f68 |
| ui-chat-session | 103 | 27a0d3af3720 |
| ui-code | 49 | e5c1cdd39ef2 |
| ui-dialogue | 128 | 6e7f69a61530 |
| ui-discord-browser | 49 | 49de4508f118 |
| ui-discord-checking | 49 | 8bd1efe1f812 |
| ui-discord-code | 48 | 63082b035c56 |
| ui-discord-connecting | 36 | 76c108240ed9 |
| ui-discord-signout | 49 | cd13d126c632 |
| ui-emote | 69 | a76806cf6965 |
| ui-emote-center | 69 | 6782ac94bda0 |
| ui-emote-hover | 69 | 97830312f4d1 |
| ui-hud-arcade | 129 | 29dd40c3a7c1 |
| ui-hud-departure | 131 | a323b5a47074 |
| ui-hud-notifications | 131 | cbbc1132b4c9 |
| ui-hud-voice | 131 | 6d5ebb6070c0 |
| ui-invite | 49 | 85fd27790cad |
| ui-invite-address | 49 | 96623248b09c |
| ui-journal | 53 | 8f47b08b2b13 |
| ui-lobby | 62 | 136e87453566 |
| ui-lobby-boarding | 23 | 78115bbd59ef |
| ui-lobby-connecting | 38 | c69e1d62fead |
| ui-map | 54 | 8083b2015e31 |
| ui-map-home | 54 | 5f424dc08661 |
| ui-name | 48 | 786681cef8da |
| ui-name-accent | 48 | c5cec38e49c0 |
| ui-phone | 66 | 9f2e426658cf |
| ui-phone-away | 47 | 590a82b1ff3d |
| ui-phone-blocked | 67 | 10f9012b334c |
| ui-phone-empty | 60 | 30a1bc91bef3 |
| ui-phone-pending | 66 | 72dfb1c394b8 |
| ui-phone-remove | 67 | 7754ae26201c |
| ui-phone-request | 66 | 1364638a38a0 |
| ui-phone-thread | 47 | 3b117e9a6bf8 |
| ui-players | 61 | 9c995a8276d9 |
| ui-players-peer | 67 | 908ba7e06453 |
| ui-server | 48 | c8a32fd12cef |
| ui-settings | 50 | 982f48d1ad81 |
| ui-settings-pressed | 51 | ded0ee065593 |
| ui-settings-toggle | 49 | eb4c6fbf953b |
| ui-style | 62 | 3b5977b813fb |
| ui-title | 123 | eae51bdd4e3f |
| ui-title-hover | 123 | debfc234fcee |
| ui-title-pressed | 123 | adfe2b51bacb |
| ui-wallet | 52 | 041906a93f92 |
| ui-wallet-empty | 46 | ee3fcde683ce |

## Drawing code

These functions and events draw or compose content directly. Some retain their original control flow and now consume the new artwork. The table separates rendering code from movement, interaction and protocol logic.

| Source | Drawing functions or events | File hash |
| --- | --- | --- |
| [Draw_0.gml](../objects/obj_game_controller/Draw_0.gml) | Draw_0.gml | d1bad3d40723 |
| [scr_bellwake.gml](../scripts/scr_bellwake/scr_bellwake.gml) | nh_bellwake_ferry, nh_bellwake_record, nh_deck_challenger | 499dda995d91 |
| [scr_building_details.gml](../scripts/scr_building_details/scr_building_details.gml) | nh_detail_frame, nh_detail_window, nh_detail_water, nh_detail_garden, nh_window_boats, nh_interior_machines, nh_detail_interior, nh_roof_animation, nh_frontage_fixtures, nh_details | 9ae7aa499087 |
| [scr_contacts_and_messages.gml](../scripts/scr_contacts_and_messages/scr_contacts_and_messages.gml) | nh_phone_badge, nh_phone_list, nh_phone_card, nh_phone_conversation, nh_phone_draw | eea45bb62984 |
| [scr_discord_sign_in.gml](../scripts/scr_discord_sign_in/scr_discord_sign_in.gml) | nh_discord_draw | 71926bdc6481 |
| [scr_display_and_streaming.gml](../scripts/scr_display_and_streaming/scr_display_and_streaming.gml) | nh_present, nh_boarding | 299d38b2a4d1 |
| [scr_head_up_display.gml](../scripts/scr_head_up_display/scr_head_up_display.gml) | nh_meter, nh_coin_hud, nh_hud | 8ccb39e530cc |
| [scr_interface_components.gml](../scripts/scr_interface_components/scr_interface_components.gml) | nh_inlay, nh_box, nh_stamp, nh_rivet, nh_keycap, nh_pointer, nh_shade, nh_field, nh_text, nh_center, nh_host_label, nh_wrap, nh_row, nh_card_stamp, nh_platform, nh_card | 728694afc4b2 |
| [scr_interface_router.gml](../scripts/scr_interface_router/scr_interface_router.gml) | nh_interface | e53c67327949 |
| [scr_interior_fixtures.gml](../scripts/scr_interior_fixtures/scr_interior_fixtures.gml) | nh_life_cell, nh_upper, nh_stitch, nh_house_runner, nh_draw_staircase, nh_draw_clue, nh_fixtures, nh_door_activity, nh_job_detail, nh_crossing | 5bcbe1cad7cd |
| [scr_menu_screens.gml](../scripts/scr_menu_screens/scr_menu_screens.gml) | nh_marquee, nh_title, nh_route, nh_input_pass, nh_roster_pass, nh_log_page, nh_speech, nh_preferences | 787dc913a491 |
| [scr_nameplates.gml](../scripts/scr_nameplates/scr_nameplates.gml) | nh_plates | 67bb8d1eb5e7 |
| [scr_palette_mapping.gml](../scripts/scr_palette_mapping/scr_palette_mapping.gml) | nh_palette_apply | 666c0cae2682 |
| [scr_player_animation.gml](../scripts/scr_player_animation/scr_player_animation.gml) | nh_actor_layer, nh_actor | ace8dcf0f4e3 |
| [scr_player_gestures.gml](../scripts/scr_player_gestures/scr_player_gestures.gml) | nh_chat_draw, nh_wheel | 6e9544f739f8 |
| [scr_resident_animation.gml](../scripts/scr_resident_animation/scr_resident_animation.gml) | nh_cast_prop, nh_cast_actor | daac3cf631d9 |
| [scr_satchel_and_wallet.gml](../scripts/scr_satchel_and_wallet/scr_satchel_and_wallet.gml) | nh_satchel, nh_wallet | 20ef414ccba7 |
| [scr_shopfront_lighting.gml](../scripts/scr_shopfront_lighting/scr_shopfront_lighting.gml) | nh_gates | 9753b8e25658 |
| [scr_sparring.gml](../scripts/scr_sparring/scr_sparring.gml) | nh_spar_hearts, nh_spar_fighters, nh_spar_echo, nh_spar_buttons, nh_spar_card | 316e675edc2b |
| [scr_street_props.gml](../scripts/scr_street_props/scr_street_props.gml) | nh_prop_cell, nh_street_sprite, nh_street_contacts, nh_street_decor, nh_street_wildlife, nh_street_foreground, nh_street_fringe, nh_props | 6b563fac8a9c |
| [scr_terrace_relays.gml](../scripts/scr_terrace_relays/scr_terrace_relays.gml) | nh_junctions, nh_relay, nh_deck_lights, nh_terrace | 313b5cfb3d09 |
| [scr_voice_chat.gml](../scripts/scr_voice_chat/scr_voice_chat.gml) | nh_voice_mic_badge, nh_voice_peer_badge, nh_voice_hud | 55ab2f884372 |
| [scr_weather_effects.gml](../scripts/scr_weather_effects/scr_weather_effects.gml) | nh_weather_frame, nh_snowfall, nh_snow_banks, nh_festival, nh_atmosphere, nh_cast_shadow, nh_contact | 4b85886c5396 |
| [scr_world_rendering.gml](../scripts/scr_world_rendering/scr_world_rendering.gml) | nh_init_world, nh_backdrop, nh_glow, nh_steam, nh_backdrop_light, nh_street, nh_particles, nh_people, nh_station_platform, nh_scene | f4a1d00d62b6 |
| [scr_camera_tracking.gml](../scripts/scr_camera_tracking/scr_camera_tracking.gml) | Lead, room bounds, scripted framing and rail arrival | 3d415c67cd64 |
| [sh_environment_lighting.fsh](../shaders/sh_environment_lighting/sh_environment_lighting.fsh) | Apertures, exposure, wet surfaces, fog and local illumination | f9fc1065ea88 |
| [sh_palette_mapping.fsh](../shaders/sh_palette_mapping/sh_palette_mapping.fsh) | Final palette mapping including labels and menus | b27743fd83ce |
| [Harbor.swift](../tools/Harbor.swift) | Native launcher, selector, keycaps and editable host field | 53d335b612d4 |
| [app.sh](../tools/app.sh) | macOS railcar icon | bf10e0025d4b |

Former drawing entry points that are now delegated or retired include `objects/obj_harbor/Draw_0.gml`, `nh_sign_letters`.

## Reproduce

Run `npm run art`, `npm run build` and `bash tests/gallery.sh --full --output .build/visual-redraw`. Follow the [lighting and camera comparison](visual-reference.md), then run `node tools/visual-inventory.mjs .build/visual-redraw` to refresh the tables.
