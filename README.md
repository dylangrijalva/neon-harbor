<p align="center">
  <a href="https://raw.githubusercontent.com/dylangrijalva/neon-harbor/main/marketing/public/assets/teaser.mp4">
    <img src="marketing/public/assets/cover.png" width="100%" alt="Neon Harbor. Two travelers and a cat watch a train wind along the bay at sunset.">
  </a>
</p>

<p align="center">
  <strong>A multiplayer city at the end of the line.</strong><br>
  Apple Silicon Mac &nbsp; · &nbsp; 1–16 players &nbsp; · &nbsp; GameMaker and Rust
</p>

<p align="center">
  <a href="https://raw.githubusercontent.com/dylangrijalva/neon-harbor/main/marketing/public/assets/teaser.mp4"><strong>▶ Watch One More Stop · 28 seconds</strong></a>
  &nbsp; / &nbsp; <a href="marketing/public/assets/teaser.vtt">Captions</a>
  &nbsp; / &nbsp; <a href="#play-on-mac">Play on Mac</a>
  &nbsp; / &nbsp; <a href="DEVELOPING.md">Developer guide</a>
</p>

## One more stop?

Tess has a parcel for you at Central Station. Follow the lights to Lantern Market, find Aki, and take the last train down to the docks. Bring a friend for the delivery bonus. There’s time for a bowl of ramen on the way back.

The Tideline Railway connects **eight districts** built around the remains of an old power grid. The city has **48 two-story addresses** and **217 named residents**. Look for a yo-yo on the platform, follow the sound of Reed’s guitar indoors when it pours, or find the second clue upstairs.

<table>
  <tr>
    <td width="50%"><img src="documentation/screenshots/nh-Iris-street.png" width="100%" alt="Two friends beneath the station clock"><br><strong>Central Station</strong> · Meet at the clock</td>
    <td width="50%"><img src="documentation/screenshots/nh-Tour-line0.png" width="100%" alt="Lantern Market during a shower"><br><strong>Lantern Market</strong> · Take the evening shortcut</td>
  </tr>
  <tr>
    <td><img src="documentation/screenshots/nh-Doors-ramen.png" width="100%" alt="Inside Last Train Ramen"><br><strong>Last Train Ramen</strong> · Share a meal</td>
    <td><img src="documentation/screenshots/nh-Maple-upstairs.png" width="100%" alt="Friends above the ramen shop"><br><strong>Upstairs</strong> · Find a story behind each door</td>
  </tr>
</table>

## Meet the regulars

<p align="center">
  <a href="https://raw.githubusercontent.com/dylangrijalva/neon-harbor/main/documentation/shuffle.mp4"><img width="100%" src="documentation/shuffle.gif" alt="Two players performing the synchronized Citrus Shuffle outside the station"></a>
  <br><a href="https://raw.githubusercontent.com/dylangrijalva/neon-harbor/main/documentation/shuffle.mp4"><strong>▶ Citrus Shuffle with sound · 4 seconds</strong></a>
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

Press **Enter**, name your character, and use **Space** to cycle through four starting looks. Choose **Join world**. For a private session choose **Create room** instead. Read the [play guide](documentation/PLAY.md) to host a LAN game or join a friend.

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

| Start here | What you’ll find |
| --- | --- |
| [Development](DEVELOPING.md) | Build steps, source map, editing recipes and tests |
| [Marketing page and wishlist](marketing/README.md) | Run the site with `npm run marketing` on Node 24 |
| [City directory](BUILDINGS.md) | Buildings, upstairs layouts and clues |
| [Server](server/hosting.md) · [Protocol](server/protocol.md) | Hosting, backups, room rules and messages |
| [Verification](documentation/TESTS.md) · [Progress](PROGRESS.md) | Playtests, performance and remaining limits |
| [Original art and credits](ASSETS.md) | Color study, music, artwork and font licenses |

<p align="center"><img src="documentation/screenshots/nh-Tour-line7.png" alt="The High Line at sunset in the Sky District" width="100%"></p>
