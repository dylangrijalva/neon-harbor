# Your first evening

Run `bash "Play Neon Harbor.command"` from the repository after installing the [Mac build prerequisites](../DEVELOPING.md). With a local development kit, extract it, open **Neon Harbor.app** and choose **Play locally**. The kit uses the same installed GameMaker runtime.

Press **Enter** at the title. Type your name and use **Space** to try Mica, Pax, Zuri and Taro. Change individual features with the arrows and press **Enter** to save.

Guest play is available immediately. On a configured host, choose [Sign in with Discord](DISCORD.md) in Central Lobby and confirm the eight-digit code from your browser. Your guest and Discord travelers keep separate balances and inventories.

## Play with friends

Use **Esc → Settings** to switch between 1× and 2× street views. Interiors and terraces stay fully visible at either setting. In a tight crowd, your name and active speakers get priority. Other labels return as people spread out. **Tab** always opens the player list outside chat.

1. On a trusted network, the host selects **Host on LAN**. Copy the displayed address and click **Start LAN host**. Allow inbound connections if macOS asks. Keep the host game running.
2. On the other Mac, select **Join a friend**, enter the host's address including the port, and click **Open game and join**. Use the same public world or the same room code in the game.
3. To share a private room, press **Tab** and then **C** in the game. The invitation looks like `neonharbor://192.168.1.20:8787/QJ7P8T`. Paste it with **F2** at **Join with code**, or enter just the six characters if already on that server. Confirm a new host only if you trust it. The invitation is text for the game. No URL handler is installed.
4. To change rooms, use **Esc → Return to lobby**. A temporary connection loss triggers automatic retry. Use Esc to cancel. Quitting a host game stops the server it started.

For a friend on another network, use a reachable Rust host with TLS and enter its DNS name with port 443. See [hosting and backups](../server/hosting.md). No public host is bundled. A local address such as 127.0.0.1 refers only to the Mac that enters it.

## First evening

- Find **Tess**, the dispatcher by the central clock. Talk with **E** and accept a delivery. Meet **Aki** in Lantern Market and **Sola** in Old Harbor. Use **J** for the recipient and **M** to ride a train. Work on the same delivery and stay together for a cooperative bonus.
- Open the satchel with **I**, then press **Left** or **Right** for the [wallet](ECONOMY.md). New travelers receive 15 coins. Talk to a shopkeeper with **E** to compare two offers or sell your finds.
- Enter Last Train Ramen with **E**. Buy a bowl with **F**. Look for a glint on the left and inspect it with F. Walk to the staircase on the right and press E. A second clue waits upstairs. Use the stairs or the center exit to descend.
- Follow the striped crossings south to a terrace. Press **F** on the relay. Your friend can respond immediately. Solo players can pulse it again after three seconds. Restore all eight lights for a Core prism.
- Watch for the snowflake on the clock. [Snow](WEATHER.md) gathers on exposed roofs and streets. The covered station terrace and Underground City stay clear.
- Listen for Reed at a station during a downpour. At 17:00, the courtyard shortcut opens between the two ends of the shopping street. The evening dance runs from 19:10 until 22:00.

| Input | Action |
| --- | --- |
| WASD or arrows, Shift | Move in eight directions, sprint |
| E, F | Enter, talk or take the stairs, perform the displayed action |
| Enter, Tab while typing | Open or send chat, switch between nearby and session |
| Up / Down, Page Up / Down, wheel | Read chat history. F2 pastes text. Timestamps are UTC |
| P | Open Harbor Chat to add a traveler or send a private message |
| Q then 9 | Start the four-second Citrus Shuffle |
| Q, Tab inside wheel, 1–8 | Open the wheel, change page, use a gesture directly |
| Mouse or arrows and Enter | Select and play the highlighted gesture |
| F inside wheel, G in play | Save one favorite, play it |
| H, X | Offer or accept a high-five within 66 pixels, cancel a gesture |
| I, J, M | Bag, journal, rail map |
| Left or Right in bag | Wallet and latest six transactions |
| Tab, then C or R | Travelers, copy an invitation or change appearance |
| Tab, select a player, M / B | Mute text and voice, block social contact. Repeat to clear |
| Tab, select a player, Left / Right | Adjust that speaker's volume |
| Esc, F11, F3 | Settings or back, fullscreen, performance overlay |

To high-five, stand together. One player presses **H** or chooses **High five** on the wheel. The other presses **H** within five seconds. Movement cancels most gestures. Escape closes the wheel. **Voice starts off.** Enable **Nearby voice** in settings, return to play and hold **V** to speak. Releasing V closes capture. The [voice guide](VOICE.md) covers the microphone prompt, distance, room boundaries and privacy.

The left stick moves, right shoulder sprints, south interacts, west performs the contextual action, north opens the bag and left shoulder opens gestures. Select opens the map and Start opens settings. Use a keyboard for text and push-to-talk. Physical controller testing is pending.

## Bellwake Bay

Open the rail map with **M**, select **Old Harbor** and confirm with **Enter**. Walk straight down from Quay Station to the brass bell beside the Bellwake sign. Press **E** to board the ferry.

Walk up to a challenger and press **E** for their introduction. Start with **Enter**. You have three hearts. When a cue lights up, tap its matching key before the gold bar runs out. A correct response costs the rival one heart. A wrong or late response costs you one.

| Cue | Keyboard | Controller |
| --- | --- | --- |
| Strike | Left arrow or A | D-pad left |
| Guard | Up arrow or W | D-pad up |
| Dodge | Right arrow or D | D-pad right |

| Opponents | Hearts | Time per cue | First win each |
| --- | ---: | ---: | ---: |
| Tide Choir pirates · Captain Vesper, Oona, Kiln, Purl, Crick, Flax, Morrow, Dot, Glaze and Rook | 3 | 1.8 s | 8 coins |
| Lantern Admirals · Solace, Nacre and Bramble | 4 | 1.4 s | 14 coins |
| Sea Emperors · Fig, Auric, Thaw and Cinder | 5 | 1.1 s | 22 coins |

A star marks each first victory. The counter at the top shows how many of the 17 challengers you’ve beaten. Friends can take on the same challenger at the same time. Each player has their own match, win record and rewards.

**Enter** starts a rematch. **Esc** leaves the match at any time. On a controller, use the bottom face button to meet or start and the right face button to leave. Walk to the gangplank at the bottom center and press **E** to return to Old Harbor.
