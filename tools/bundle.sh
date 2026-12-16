#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.cargo/bin:$PATH"
cargo build --release --locked --manifest-path server-rs/Cargo.toml
bash tools/app.sh
python3 tools/notices.py
mkdir -p .build
stage=$(mktemp -d "$PWD/.build/kit.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
game="$stage/Neon Harbor"
mkdir -p "$game"/{documentation,fonts}
ditto 'dist/Neon Harbor.app' "$game/Neon Harbor.app"
# Keep project references usable outside the source tree.
# The development kit ships the game and notices. Refer to editable art and
# tools by their source paths in the accompanying source archive.
python3 - "$game/ASSETS.md" <<'PYTHON'
import pathlib, re, sys
def local_link(match):
    title, path = match.groups()
    if path.startswith(("https:", "http:")) or path == "fonts/OFL.txt":
        return match.group()
    return f"{title} (`{path}` in the source archive)"
pathlib.Path(sys.argv[1]).write_text(re.sub(r"\[([^\]]+)\]\(([^)]+)\)", local_link, pathlib.Path("ASSETS.md").read_text()))
PYTHON
cp fonts/OFL.txt "$game/fonts/"
cp documentation/{VOICE.md,CONTACTS.md,SHUFFLE.md,CAST.md,WEATHER.md,ECONOMY.md,DISCORD.md,THIRD-PARTY.txt} "$game/documentation/"
cat >"$game/START HERE.txt" <<'TEXT'
NEON HARBOR     /     The Tideline Railway

Extract the folder first. Open Neon Harbor.app. This Apple Silicon
development build requires the GameMaker LTS 2026 Mac runtime 2026.1.1.30
installed locally. The Rust server is included. The launcher has a local
ad hoc signature. It has not been notarized by Apple.

Play locally starts a server on this Mac. Choose Host on LAN for a trusted
network, copy its address, then click Start LAN host. Your friend opens
Join a friend, enters that address and clicks Open game and join. The game
closes the local server when the host quits. Keep the host running.

Press Enter to begin. Enter a name, use Space to try crew presets, arrows
to edit clothes and Enter to save. Pick Join world or Create room. In a
private room press Tab then C and send the invitation to your friend.
They choose Join with code and press F2 to paste. A code works only on
the host that made it. A remote host needs a reachable server and TLS.
Use the form example.org:443 for secure WebSockets.

WASD or arrows move. Shift runs. E talks, enters, climbs and exits.
F uses the contextual action. M opens the rail map. I opens the bag.
Use Left or Right in the bag to view your wallet and the last six receipts.
Guest play works immediately. Hosts can enable Discord in documentation/DISCORD.md.
J opens the journal. Ask Tess at Central Station for a delivery, then
look for Aki in Lantern Market and Sola in Old Harbor.
For Bellwake Bay, ride to Old Harbor and walk south from Quay Station.
Press E at the bell and E again beside a rival. Enter starts a match.
Use Left to strike, Up to guard and Right to dodge. Esc leaves the bout.
Q opens the emote wheel. Press 9 there for the Citrus Shuffle.
P opens Harbor Chat for contacts and messages. H offers or accepts a high-five.
Enter opens chat. Tab switches chat channels. Esc opens settings.
Voice starts off. Enable Nearby voice in Settings, then hold V while
exploring to speak. See documentation/VOICE.md for privacy and controls.
Tab outside chat opens players. M mutes the selected player, B blocks.

This extracted copy stores its server database under your home folder in
Library/Application Support/Neon Harbor/.local/neon-harbor.sqlite.
Keep local GameMaker profile settings together with the matching host
database. This app does not upload or sync your saves to another server.
TEXT
dest="$PWD/dist/NeonHarbor-Mac-Development.zip"
(cd "$stage" && /usr/bin/zip -q -0 -r bundle.zip "Neon Harbor")
mv "$stage/bundle.zip" "$dest"
unzip -tq "$dest"
