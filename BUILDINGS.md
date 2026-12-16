# Neon Harbor building inventory

The 48 street doors each lead to two floors. Each row pairs a public room with a private or work space upstairs. The two keepsakes tell one small story. Floor-specific names, stories and artwork assignments live in [data/buildings.json](data/buildings.json).

## Visit and test

1. Approach the wall at a door center below, within 35 pixels either side and at or above street y 206. Use **E** to enter. Check that the building name matches and a friend on the street sees the door open and occupancy rise.
2. Use **F** at the sparkling display on the left. The server checks a radius of 35 around (96, 168). In a heavy downpour or thunderstorm, Reed occupies the station display and offers a song. Return after the weather changes for the usual keepsake.
3. Visit the center counter with **E**. Walk to the stairs on the right near (392, 158) and use **E**. A friend downstairs should remain there. Compare the upper room, resident and keepsake to the same row. Use **F** on the left to complete the paired story.
4. Use the stairs or the lower center exit to descend. From the ground floor, leave through the lower center exit and check that the street position is (original door x, 211).

These are world coordinates. The renderer maps the shared navigation rectangle into the open floor of each individual background. The activity prompts follow the server's interaction rules. The tables describe the authored inventory. They do not imply a separate native playtest of every combination.

## Address key

The door index runs west to east from 0 through 5. Street scenes use area −1, ground floors use their door index, district terraces use 6, and upper floors use the door index plus 7. The address array is indexed by district × 6 + door. All addresses have both story fields, a ground host and an upper resident. The two keepsake columns describe their physical appearance in the game.

## Lantern Market

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Dragon Passage | hidden | Keeper | Letter | Lantern Stitchery | Nan | Sewing basket |
| 360 | Mikan Grocer | shop | Bento | Crate | Roof Nursery | Yaro | Plant |
| 600 | Goldfin Noodles | ramen | Juniper | Teapot | Goldfin Family Flat | Cleo | Photograph |
| 840 | Teacup Terrace | cafe | Pear | Teapot | Tea Tin Studio | Luma | Radio |
| 1080 | Gatehouse Halt | station | Rue | Tickets | Kite Line Signals | Pep | Clock |
| 1320 | Lantern Flats | apartment | Nori | Photograph | Reed's Workroom | Aki | Radio |

## Rustworks

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Foundry Nine | workshop | Cato | Clock | Coil Bench | Jax | Radio |
| 360 | Stack House | apartment | Nori | Sewing basket | Orla's Spare Room | Otta | Letter |
| 600 | Kiln Repair | workshop | Cato | Crate | Mould Archive | Bram | Photograph |
| 840 | Boiler Platform | station | Rue | Tickets | Pressure Control | Rill | Clock |
| 1080 | Rivet Supply | shop | Bento | Crate | Parts Loft | Venn | Radio |
| 1320 | Lift Twelve | hidden | Keeper | Letter | Lift Survey | Mina | Clock |

## Neon Heights

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Orchid Tower | apartment | Nori | Plant | Balcony Garden | Hana | Photograph |
| 360 | Rose Monorail | station | Rue | Tickets | Monorail Control | Petal | Letter |
| 600 | Starlight Arcade | arcade | Patch | Radio | Chiptune Room | Niko | Photograph |
| 840 | Sunset Canteen | cafe | Pear | Teapot | Staff Bunks | Ivo | Clock |
| 1080 | Cloud Wash | laundry | Lina | Sewing basket | Ribbon Workshop | Cora | Letter |
| 1320 | Lotus Hotel | hotel | Dove | Tickets | Moon Suite | Pico | Photograph |

## Old Harbor

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Minnow Bait | shop | Bento | Crate | Tide Charts | Bo | Letter |
| 360 | Skiff Yard | workshop | Cato | Radio | Marine Radio | Ada | Clock |
| 600 | Mackerel Bar | ramen | Juniper | Teapot | Galley Bunks | Fin | Photograph |
| 840 | Quay Station | station | Rue | Tickets | Harbor Dispatch | Sola | Anchor |
| 1080 | Beacon Hotel | hotel | Dove | Clock | Pilot's Suite | Koi | Letter |
| 1320 | Crane Vault | hidden | Keeper | Anchor | Customs Attic | Anri | Photograph |

## Underground City

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Blue Culvert | hidden | Keeper | Anchor | River Survey | Pia | Letter |
| 360 | Spore Wash | laundry | Lina | Sewing basket | Lost Property | Rune | Plant |
| 600 | Tunnel Exchange | station | Rue | Tickets | Night Dispatch | Buzz | Radio |
| 840 | Below Market | shop | Bento | Crate | Moss Lab | Noa | Plant |
| 1080 | Dynamo Service | workshop | Cato | Clock | Valve Clinic | Wisp | Radio |
| 1320 | Dripstone Flats | apartment | Nori | Photograph | Poolside Flat | Oren | Teapot |

## Green District

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Branch Library | library | Aster | Letter | Roof Herbarium | Taro | Plant |
| 360 | Canopy House | apartment | Nori | Sewing basket | Dyer's Attic | Lin | Plant |
| 600 | Glasshouse | greenhouse | Zinnia | Plant | Seed Vault | Fern | Crate |
| 840 | Wisteria Cafe | cafe | Pear | Teapot | Listening Room | Aster | Radio |
| 1080 | Pavilion Halt | station | Rue | Tickets | Garden Signals | Maple | Plant |
| 1320 | Root Shrine | hidden | Keeper | Letter | Canopy Lookout | Iris | Photograph |

## Central Station

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Clockside Rooms | apartment | Nori | Tickets | Porter's Flat | Ola | Clock |
| 360 | Star Palace | arcade | Patch | Photograph | Whale Studio | Lux | Radio |
| 600 | Central Station | station | Rue | Tickets | Signal Office | Roe | Clock |
| 840 | Last Train Ramen | ramen | Juniper | Teapot | Family Apartment | Yu | Letter |
| 1080 | Night Basket | shop | Bento | Crate | Stock Room | Milo | Radio |
| 1320 | Bubble Wash | laundry | Lina | Sewing basket | Mending Loft | Tess | Photograph |

## Sky District

| Street x | Ground floor | Type | Host | Keepsake | Upper floor | Resident | Keepsake |
|---:|---|---|---|---|---|---|---|
| 120 | Sunline Hotel | hotel | Dove | Clock | Dawn Suite | Ori | Photograph |
| 360 | Cloud Deck Cafe | cafe | Pear | Teapot | Wind Garden | Ash | Plant |
| 600 | High Line | station | Rue | Tickets | Sky Dispatch | Echo | Anchor |
| 840 | Aerial House | apartment | Nori | Photograph | Weather Studio | Lyra | Radio |
| 1080 | Relay Workshop | workshop | Cato | Radio | Antenna Bench | Rem | Crate |
| 1320 | Wind Door | hidden | Keeper | Anchor | Survey Loft | Zia | Letter |

## Scene and content sources

- The 12 ground-floor plans come from the four quadrants of each of `art/sheetg.png` through `art/sheeti.png`. District terraces use `art/sheetj.png` and `art/sheetk.png`.
- The eight upper-floor plans use `art/sheetl.png` and `art/sheetm.png`. Their layouts are family apartment, signal office, radio workshop, guest room, fabric workshop, glass garden, music studio and surveying loft. The window light, floor trim and keepsake placement change with the address.
- `tools/life.py` draws `art/life.png` from original pixel primitives. It contains the metalwork, timber stairs, handrails, cabinets, story objects, crossing signals, evening gates and musical notes.
- `nh_life` draws the fixtures and activity cues. `nh_world` maps playable bounds and handles composition. The authority in `server-rs/src/world/actions.rs` validates room changes and discoveries. The daily schedule and host assignments are in `server-rs/src/world/town.rs`.

## Upper room artwork

The built-in imagegen tool created both original four-room sheets. The two generation prompts are retained for future art passes.

### art/sheetl.png

Wide 16:9 pixel art game background atlas, perfectly divided into a TWO BY TWO grid of four equal-size full bleed landscapes, no gutters, no borders or words, full image 16:9. Each of four quadrants is an entire distinct upstairs room in a futuristic seaside railway town. Orthographic frontal cutaway like a JRPG, flat back wall, warm luminous interior, intricate lovingly hand-shaped pixel clusters, clean square pixels, blue and plum colored outlines, soft amber and cyan neon illumination, deep colored shadow, retro 16-bit highly polished, every quadrant has its OWN special landmark and layout. The furniture and all props hug the BACK and side walls leaving the lower 40 percent of every room completely clear open walkable horizontal floor. Floor meets wall at 60 percent down each quadrant. Center of room empty so playable characters can be added later. No people, characters, UI, labels, letters, stairs, nor perspective vanishing point. Top left: family flat above a noodle bar, paper globe shade, bunk beds by the left wall, glowing violet city lights through open square window, drying herbs and little bowls. Top right: brass railway signal staff office with banks of blinking switchboards and tiny model locomotive against tall arched windows, amber lamps and turquoise trim. Bottom left: attic repair studio half-finished valve radios, soldering bench and hanging copper cable spiral, blue metal framed windows, tubular red lamps. Bottom right: cozy hotel attic bedroom with a single red plush brass-frame bed and bedspread by the left wall, green wallpaper and iridescent sunset view through a round porthole window framed with ivy, warm lamps and many personal details.

### art/sheetm.png

Wide 16:9 pixel art game background atlas, perfectly divided into a TWO BY TWO grid of four equal-size full bleed landscapes, no gutters, no borders or words, full image 16:9. Each of four quadrants is an entire distinct upstairs room in a futuristic seaside railway town. Orthographic frontal cutaway like a JRPG, flat back wall, warm luminous interior, intricate lovingly hand-shaped pixel clusters, clean square pixels, blue and plum colored outlines, soft amber and cyan neon illumination, deep colored shadow, retro 16-bit highly polished, every quadrant has its OWN special landmark and layout. The furniture and all props hug the BACK and side walls leaving the lower 40 percent of every room completely clear open walkable horizontal floor. Floor meets wall at 60 percent down each quadrant. Center of room empty so playable characters can be added later. No people, characters, UI, labels, letters, stairs, nor perspective vanishing point. Top left: upstairs boutique loft for sewing kites and linen, shelves of colorful silk rolls, sewing machine, suspended paper kites and pink lamps, mint tiles. Top right: rooftop orchid conservatory, flourishing hanging plants and terrariums on either side, translucent glass rooftop revealing turquoise sunset over towers, ornate mosaic floor. Bottom left: attic music studio with analog electronics, electric piano against the wall, records, circular monitor, hot pink and blue neon ambience, low city skyline. Bottom right: coastguard map room by the sea, shelves of faded ocean maps, blueprints and glowing brass telescope facing east through large blue arched windows with boats below, warm lamps, industrial paneling.
