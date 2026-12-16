# Harbor Chat

Press **P** while exploring. Open **Travelers** with **Tab** and choose another player with **Up** or **Down**. Nearby travelers appear first. Check the portrait and character number to tell people with similar names apart.

1. Press **Enter** to send a request. The other player gets a notification.
2. They press **P**, choose your request under **Contacts** and press **Enter** to accept.
3. Choose the saved contact and press **Enter** to chat. Type a message and press **Enter** to send it. Both players must be in the same multiplayer room. You can chat across districts and floors.

You can also select a player in the regular **Tab** roster and press **P** or **Enter** to jump to their card. If you are alone, press **C** in the roster to copy a room invitation.

[Choose a traveler](screenshots/nh-Pen-travelers.png) · [Accept a request](screenshots/nh-Pal-request.png) · [View contacts](screenshots/nh-Pen-contacts.png) · [Read a conversation](screenshots/nh-Pen-messages.png)

## Controls

| Where | Keys | Action |
| --- | --- | --- |
| List | Tab or Left / Right | Switch between saved contacts and travelers in this room |
| List | Up / Down | Select a character |
| List | Enter | Send a request, accept one or open an existing chat |
| List | D, then Enter | Decline, withdraw or remove for both players |
| List | M or B | Toggle mute or block for that player |
| List | Esc or P | Close the phone |
| Conversation | Enter | Send up to 100 characters |
| Conversation | F2 or Ctrl+V | Paste |
| Conversation | Up / Down, Page Up / Page Down or mouse wheel | Browse earlier messages |
| Conversation | Esc | Return to the list and discard the draft |

The badge counts incoming requests and unread messages. Opening a conversation marks it read on your device. Scrolling up holds your place when new messages arrive. Times are UTC. **Away** means the contact is outside this room or offline. Harbor Chat never shows another room's code.

## What gets saved

The server saves pending requests, accepted contacts and mute or block preferences with your character. Rejoin the same server with the same profile to keep them. Changing a display name or outfit keeps the character number. Contact cards show the name and outfit from the live roster or latest saved profile. Removing a contact leaves any separate mute or block setting in place.

Each player keeps the latest 160 display lines per conversation in memory. Returning to the lobby or quitting clears them. Muting, blocking or removing a contact also clears that conversation locally. A temporary reconnect to the same room and profile preserves local history. The server has no offline delivery, message archive or read receipts.

The game server routes private messages to the two participants only. They stay out of screen bubbles, nearby chat, session chat, world snapshots and saved profiles. The server processes message text for moderation, so a trusted host matters. Harbor Chat does not provide end-to-end encryption. Use a trusted WSS server on port 443 for encrypted transport across the internet.

Either player's mute or block stops private messages and new requests between the pair. A mute also hides incoming public chat and voice. Blocking adds mutual restrictions on public chat, voice, gestures and high-fives. The other player receives a generic unavailable notice if they try to message you. They cannot see your moderation preference.

## Protocol v1 extension

Use the existing authenticated WebSocket connection. A character can keep up to 64 entries, including up to 12 outgoing requests. The server allows ten contact operations per ten seconds and four chat attempts per five seconds across the public and private channels. The same Unicode normalization, message length limit and content filter apply to all text chat.

After `welcome`, the server sends that character's address book. It sends a fresh copy after a relationship or personal moderation change. An empty book has `entries: []`. Each entry has a positive profile ID, display name, eleven appearance values, a status of `incoming`, `outgoing` or `friend` and the owner's `social` preference of `clear`, `mute` or `block`.

```json
{"t":"contacts","entries":[{"id":15,"name":"Pal","look":[2,3,2,0,4,2,3,1,2,1,1],"status":"friend","social":"clear"}]}
```

For example, character 8 requests character 15. Character 15 accepts.

```json
{"t":"contact","id":15,"op":"request"}
{"t":"contact","id":8,"op":"accept"}
```

Only the recipient can accept. Either player can remove a relationship at any stage with `{"t":"contact","id":15,"op":"remove"}`, using the other player's ID. Use the existing `social` message to mute, block or clear a saved contact, including while they are away.

Character 8 sends the first frame below. Both participants receive the second frame after the server validates the relationship, room, moderation preferences and message. The server supplies the sender ID and timestamp in Unix seconds. The sender's echo confirms that the server queued the message for the recipient.

```json
{"t":"dm","id":15,"text":"Meet at the pier?"}
{"t":"dm","id":8,"recipient":15,"text":"Meet at the pier?","at":1788988660}
```

## Verification

Run `npm run build:server` and `node --test tests/server-contacts.test.mjs` for the protocol suite. It starts isolated servers with temporary SQLite databases, exercises consent and revocation, checks delivery with a third observer, verifies moderation and restarts the server to check persistence.

With a current Mac game build, run `bash tests/contacts.sh` to launch two scripted players on a temporary local server. Pen and Pal use normal keyboard handlers to request and accept, check the unread indicator, exchange four messages, verify the timestamps and close the phone. The harness copies screenshots to `documentation/screenshots/nh-Pen-*.png` and `documentation/screenshots/nh-Pal-*.png`.
