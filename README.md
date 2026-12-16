<p align="center">
  <a href="marketing/public/assets/teaser.mp4">
    <img src="documentation/visual/ui-title.png" width="960" alt="Neon Harbor. The illuminated Tideline Railway sign hangs over a rain-soaked street at Central Station.">
  </a>
</p>

<p align="center">
  <strong>A multiplayer city at the end of the line.</strong><br>
  Apple Silicon Mac &nbsp; · &nbsp; 1–16 players &nbsp; · &nbsp; GameMaker and Rust
</p>

<p align="center">
  <a href="marketing/public/assets/teaser.mp4"><strong>▶ Watch One More Stop · 28 seconds</strong></a>
  &nbsp; / &nbsp; <a href="marketing/public/assets/teaser.vtt">Captions</a>
  &nbsp; / &nbsp; <a href="#along-the-tideline">Screenshots</a>
  &nbsp; / &nbsp; <a href="#spar-at-bellwake-bay">Bellwake Bay</a>
  &nbsp; / &nbsp; <a href="#play-on-mac">Play on Mac</a>
  &nbsp; / &nbsp; <a href="#inspect-the-city-in-gamemaker">Room Editor</a>
  &nbsp; / &nbsp; <a href="DEVELOPING.md">Developer guide</a>
</p>

## One more stop?

Tess has a parcel for you at Central Station. Follow the lights to Lantern Market, find Aki, and take the last train down to the docks. Bring a friend for the delivery bonus. There’s time for a bowl of ramen on the way back.

The Tideline Railway connects **eight districts** built around the remains of an old power grid. The city has **48 two-story addresses** and **217 named residents**. Look for a yo-yo on the platform, follow the sound of Reed’s guitar indoors when it pours, or find the second clue upstairs.

## Along the Tideline

Meet under the clock at Central Station, then ride to Lantern Market. At Mikan Grocer, look for the fruit delivery downstairs. Take the stairs to the Roof Nursery to see what grew from a single pip.

[Watch the new lighting in motion · 12 seconds](documentation/lighting-in-motion.png)

The redrawn streets, interiors and terraces use the same dark outlines and crisp blocks of color as the characters and props. On **High** graphics, sunlight catches dust near the windows, rain breaks up neon reflections in Neon Heights, and moonlight glints on the water at Old Harbor. Watch for snow collecting on exposed roofs and railings.

Open **Esc → Settings** to switch between **1×** and **2×** street views or reduce flashes. The camera follows your direction of travel and stops at the edge of each street. Indoors and on the decks, the whole room stays in view.

<table>
  <tr>
    <td width="50%"><img src="documentation/screenshots/nh-Iris-street.png" width="100%" alt="Iris and Wren chat under umbrellas outside the station"><br><strong>Central Station</strong> · Evening rain</td>
    <td width="50%"><img src="documentation/visual/light-d0-v1-clear-noon-q2.png" width="100%" alt="A street musician plays between the noodle shop and a striped cafe awning"><br><strong>Lantern Market</strong> · Noon on the shopping street</td>
  </tr>
  <tr>
    <td><img src="documentation/visual/d0-door1.png" width="100%" alt="Crates of mandarins under the counter at Mikan Grocer"><br><strong>Mikan Grocer</strong> · Ground floor</td>
    <td><img src="documentation/visual/d0-upper1.png" width="100%" alt="A potted citrus tree in the arched window above the grocer"><br><strong>Roof Nursery</strong> · Upstairs</td>
  </tr>
  <tr>
    <td><img src="documentation/visual/d2-door2.png" width="100%" alt="Four glowing arcade cabinets flank a small ticket counter"><br><strong>Starlight Arcade</strong> · Neon Heights</td>
    <td><img src="documentation/visual/light-d3-v3-clear-night-q2.png" width="100%" alt="A lighthouse shines over the moonlit pier and its relay pedestal"><br><strong>Old Harbor</strong> · Relay terrace at night</td>
  </tr>
  <tr>
    <td><img src="documentation/visual/snow-deck.png" width="100%" alt="Snow collecting by the harbor steps under the lighthouse"><br><strong>Old Harbor</strong> · First snow on the deck</td>
    <td><img src="documentation/visual/light-d0-v1-snow-dusk-q2.png" width="100%" alt="Snow falls over the Lantern Market shopping street at dusk"><br><strong>Lantern Market</strong> · Snow at dusk</td>
  </tr>
</table>

[Watch the weather](documentation/WEATHER.md) · [Compare day and night](documentation/visual-reference.md#native-comparison-after-the-redraw) · [Explore all 48 addresses](BUILDINGS.md) · [Browse the artwork](documentation/visual-inventory.md)

## Spar at Bellwake Bay

Press **M** and take the train to **Old Harbor**. Walk south from Quay Station to the [brass bell](documentation/visual/bellwake-ferry.png) and press **E** to board the ferry. On the festival deck, meet [17 original challengers](documentation/visual-inventory.md#bellwake-bay). Start with Captain Vesper near the gangplank or head to the far rail to face the Sea Emperors.

<table>
  <tr>
    <td width="50%"><img src="documentation/visual/bellwake-clear.png" width="100%" alt="Seventeen challengers on the compass deck at Bellwake Bay"><br><strong>Bellwake Bay</strong> · Choose a challenger</td>
    <td width="50%"><img src="documentation/visual/bellwake-guard.png" width="100%" alt="A sparring match with Admiral Nacre showing the guard cue and both heart meters"><br><strong>Lantern Admiral</strong> · Guard before the timer runs out</td>
  </tr>
</table>

Press **E** beside a rival, then **Enter** to fight. You have three hearts. Match the cue before the gold bar runs out with **← / A** to strike, **↑ / W** to guard or **→ / D** to dodge. A correct move costs your rival a heart. A wrong or late move costs you one.

| Rivals | Hearts | Time per cue | First win per rival |
| --- | ---: | ---: | ---: |
| 10 Tide Choir pirates | 3 | 1.8 s | 8 coins |
| 3 Lantern Admirals | 4 | 1.4 s | 14 coins |
| 4 Sea Emperors | 5 | 1.1 s | 22 coins |

Friends can challenge the same rival at the same time. The host tracks each bout separately and saves [first wins](documentation/visual/bellwake-won.png) to your profile. Collect all 17 gold stars to earn **210 coins** in total. Press **Enter** for a free rematch or **Esc** to leave. Press **E** on the gangplank to sail back. [Full roster and controller guide](documentation/PLAY.md#bellwake-bay)

## Meet the regulars

<p align="center">
  <a href="documentation/shuffle.mp4"><img width="960" src="documentation/shuffle.gif" alt="Two players performing the synchronized Citrus Shuffle outside the station"></a>
  <br><a href="documentation/shuffle.mp4"><strong>▶ Citrus Shuffle with sound · 4 seconds</strong></a>
</p>

Press **Q**, then **9** to dance to an original chiptune. Players nearby hear the same beat. Save the dance with **F** on the wheel and replay it with **G**. Walk or press **X** to stop.

<img align="right" width="46%" src="documentation/screenshots/nh-Pal-messages.png" alt="Harbor Chat with two travelers making plans for the pier">

**Harbor Chat** is your pocket address book. Press **P**, choose a traveler, and send a request. Once they accept, you can message each other from opposite ends of the city in the same room. Contacts stay on that host. Conversation history lives in memory for the session.

[Contacts and privacy](documentation/CONTACTS.md) · [Nearby voice](documentation/VOICE.md) · [Cast and motion](documentation/CAST.md) · [Dance controls](documentation/SHUFFLE.md)

<br clear="right">

## Play on Mac

This is a development build for **Apple Silicon**. Install the GameMaker LTS 2026 Mac runtime **2026.1.1.30**, Xcode command line tools and Rust 1.89 or newer with Cargo. The [build guide](DEVELOPING.md) explains how to point the build at your local GameMaker tools. The commercial GameMaker runtime is distributed separately.

```sh
git clone https://github.com/dylangrijalva/neon-harbor.git
cd neon-harbor
bash "Play Neon Harbor.command"
```

Press **Enter**, name your character, and use **Space** to cycle through four starting looks in the [wardrobe](documentation/visual/ui-style.png). Choose **Join world** to play as a guest. On a [Discord-enabled host](documentation/DISCORD.md), choose **Sign in with Discord** in Central Lobby to use a separate character you can recover on another Mac. For a private session choose **Create room** instead. Read the [play guide](documentation/PLAY.md) to [host a LAN game](documentation/screenshots/host-view.png) or [join a friend](documentation/screenshots/join-view.png).

<table>
  <tr>
    <td width="50%"><img src="documentation/visual/ui-map.png" width="100%" alt="The illustrated Tideline route with Central Station marked HERE and Lantern Market selected"><br><strong>M · Rail map</strong><br>Use the arrows to choose a stop, then press <strong>Enter</strong> to travel.</td>
    <td width="50%"><img src="documentation/visual/ui-bag.png" width="100%" alt="The satchel shows a list of carried items and an illustrated bowl of miso"><br><strong>I · Satchel</strong><br>Select an item to see what you can do with it.</td>
  </tr>
  <tr>
    <td><img src="documentation/visual/ui-wallet.png" width="100%" alt="Six wallet receipts showing purchases, deliveries and sales"><br><strong>Left or Right · Wallet</strong><br>Open the satchel first. Check your balance and six latest transactions.</td>
    <td><img src="documentation/visual/ui-lobby.png" width="100%" alt="Central Lobby with a guest pass and optional Discord sign-in"><br><strong>Central Lobby · Discord</strong><br>Approve in your browser, then <a href="documentation/visual/ui-discord-code.png">enter the one-time code</a> in the game.</td>
  </tr>
</table>

Start with **15 coins**. Earn more by finishing deliveries, repairing relays, selling finds or winning your first bout against each Bellwake rival. Talk to a shopkeeper with **E** to compare offers. The [coin guide](documentation/ECONOMY.md) lists prices and shows how to earn a Copper cap.

| Controls | In town |
| --- | --- |
| WASD or arrows · Shift | Walk or run |
| E · F | Talk, enter, climb stairs or use a nearby object |
| M · I · J | Railway map, inventory or journal |
| P · Tab | Harbor Chat or player roster |
| Enter · V | Type a message or hold to talk after enabling voice |
| Q · H | Emote wheel or high five |
| Esc · F11 | Settings or fullscreen |

## Inspect the city in GameMaker

Open [Eastward-Multiplayer.yyp](Eastward-Multiplayer.yyp) and expand **Rooms** in the Asset Browser. The eight district folders contain **113 playable rooms** with editable tilemaps and **1,664 placed instances**. The separate `rm_neon_harbor` startup room holds the persistent controller.

| Open in the Room Editor | What to inspect |
| --- | --- |
| [`rm_central_station_street`](rooms/rm_central_station_street/) | Shopfronts, street furniture, lights and crossings |
| [`rm_central_station_04_1f_last_train_ramen`](rooms/rm_central_station_04_1f_last_train_ramen/) | Counter, shopkeeper, stairs and exit |
| [`rm_old_harbor_street`](rooms/rm_old_harbor_street/) | The ferry bell on the Signs layer |
| [`rm_old_harbor_bellwake_bay`](rooms/rm_old_harbor_bellwake_bay/) | All 17 challengers on the Residents layer, the player spawn and capstan collisions |

The editor shows starting positions and idle poses. The Rust host synchronizes live players, movement and rewards. When moving a challenger, update the matching coordinates in [the roster](data/bellwake.json) too.

To browse without the IDE, run `npm run rooms:inspect` with Node 24 and open `dist/NeonHarbor-Rooms.html`. Select an object for its instance name, frame and coordinates. Toggle **Collisions** to see the footprints. The [room editing guide](DEVELOPING.md#inspect-and-edit-a-room) explains which changes affect live play.

[![Lantern Market with a bench selected, its coordinates and the room layer controls](documentation/room-inspector.png)](DEVELOPING.md#inspect-and-edit-a-room)

## Work on the project

Neon Harbor draws on a **480 × 270** grid. Eight streets, 96 interiors, eight terraces and the Bellwake deck share a [256-color palette](art/palette.hex) with the characters, effects and interface. The game streams **27 GameMaker tilesets**. The client and Rust host use the same [collision layouts](data/tilemaps.json).

The checkout includes the artwork and GameMaker resources. After [setting up the drawing tools](DEVELOPING.md#edit-an-asset), run `npm run art` to regenerate them. Regular imports preserve room edits.

With [both binaries built](DEVELOPING.md#build-the-game-on-apple-silicon), run the Bellwake playtest and build the offline tour from **5,250 native captures**.

```sh
bash tests/bellwake.sh
bash tests/gallery.sh --full --output .build/visual-redraw
npm run review
open dist/NeonHarbor-Visual-Review.html
```

The tour includes **394 views**. Choose Bellwake Bay to see all 17 introductions, compare the deck in different weather and inspect the sparring cues.

| Start here | What you’ll find |
| --- | --- |
| [Tilesets and movement](DEVELOPING.md#edit-a-tileset-or-collision) | Room grids, collision footprints and movement tests |
| [Bellwake Bay](DEVELOPING.md#bellwake-bay) | Challenger placement, character poses, cue timing and rewards |
| [Development](DEVELOPING.md) | Build steps, source map, editing recipes and tests |
| [Marketing page and wishlist](marketing/README.md) | Run the site with `npm run marketing` on Node 24 |
| [City directory](BUILDINGS.md) | Buildings, upstairs layouts and clues |
| [Server](server/hosting.md) · [Protocol](server/protocol.md) | Hosting, backups, room rules and messages |
| [Verification](documentation/TESTS.md) · [Progress](PROGRESS.md) | Playtests, performance and remaining limits |
| [Visual study](documentation/visual-reference.md) | Camera framing, master palette, lighting comparisons and native review instructions |
| [Visual inventory](documentation/visual-inventory.md) | Artwork, animation and interface coverage across the city |
| [Original art and credits](ASSETS.md) | Music, artwork and font licenses |

<p align="center"><img src="documentation/visual/light-d7-v3-clear-night-q2.png" alt="A balloon floats beside the Sky District terrace in the moonlight" width="960"></p>
