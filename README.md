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
  &nbsp; / &nbsp; <a href="#play-on-mac">Play on Mac</a>
  &nbsp; / &nbsp; <a href="DEVELOPING.md">Developer guide</a>
</p>

## One more stop?

Tess has a parcel for you at Central Station. Follow the lights to Lantern Market, find Aki, and take the last train down to the docks. Bring a friend for the delivery bonus. There’s time for a bowl of ramen on the way back.

The Tideline Railway connects **eight districts** built around the remains of an old power grid. The city has **48 two-story addresses** and **217 named residents**. Look for a yo-yo on the platform, follow the sound of Reed’s guitar indoors when it pours, or find the second clue upstairs.

## Along the Tideline

Meet under the clock at Central Station, then ride to Lantern Market. At Mikan Grocer, look for the fruit delivery downstairs. Take the stairs to the Roof Nursery to see what grew from a single pip.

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

Start with **15 coins**. Earn more by finishing deliveries, repairing relays or selling finds. Talk to a shopkeeper with **E** to compare offers. The [coin guide](documentation/ECONOMY.md) lists prices and shows how to earn a Copper cap.

| Controls | In town |
| --- | --- |
| WASD or arrows · Shift | Walk or run |
| E · F | Talk, enter, climb stairs or use a nearby object |
| M · I · J | Railway map, inventory or journal |
| P · Tab | Harbor Chat or player roster |
| Enter · V | Type a message or hold to talk after enabling voice |
| Q · H | Emote wheel or high five |
| Esc · F11 | Settings or fullscreen |

## Work on the project

Neon Harbor draws the city on a **480 × 270** grid. The streets, 96 interiors, eight terraces, character layers and station signs share a [256-color palette](art/palette.hex). The game streams **26 GameMaker tilesets** and shares [collision layouts](data/tilemaps.json) between the client and the Rust host. After [setting up the drawing tools](DEVELOPING.md#edit-an-asset), run `npm run art` to regenerate the images and GameMaker resources. A normal build uses the included files. After a full gallery capture, `npm run review` creates an offline tour of 366 verified native views in `dist/NeonHarbor-Visual-Review.html`.

| Start here | What you’ll find |
| --- | --- |
| [Tilesets and movement](DEVELOPING.md#edit-a-tileset-or-collision) | Room grids, collision footprints and movement tests |
| [Development](DEVELOPING.md) | Build steps, source map, editing recipes and tests |
| [Marketing page and wishlist](marketing/README.md) | Run the site with `npm run marketing` on Node 24 |
| [City directory](BUILDINGS.md) | Buildings, upstairs layouts and clues |
| [Server](server/hosting.md) · [Protocol](server/protocol.md) | Hosting, backups, room rules and messages |
| [Verification](documentation/TESTS.md) · [Progress](PROGRESS.md) | Playtests, performance and remaining limits |
| [Visual study](documentation/visual-reference.md) | Camera framing, master palette, lighting comparisons and native review instructions |
| [Visual inventory](documentation/visual-inventory.md) | Artwork, animation and interface coverage across the city |
| [Original art and credits](ASSETS.md) | Music, artwork and font licenses |

<p align="center"><img src="documentation/visual/light-d7-v3-clear-night-q2.png" alt="A balloon floats beside the Sky District terrace in the moonlight" width="960"></p>
