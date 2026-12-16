#!/bin/bash
# Run after tools/build.sh. --full repeats each exterior at all sky settings.
# The native probe bypasses joining, controls and profile saves.
set -euo pipefail
cd "$(dirname "$0")/.."
exec "${NH_PYTHON:-.venv/bin/python}" - "$@" <<'PY'
import argparse
import hashlib
import html
import itertools
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
from PIL import Image

parser = argparse.ArgumentParser(description="Render and audit the offline native gallery")
parser.add_argument("--full", action="store_true", help="all outdoor combinations")
parser.add_argument("--motion", action="store_true", help="also capture four three-second lighting sequences at 15 fps")
parser.add_argument("--output", type=Path)
args = parser.parse_args()
out = args.output or Path(".build/gallery-full" if args.full else ".build/gallery")
out.mkdir(exist_ok=True, parents=True)
city = json.loads(Path("data/world.json").read_text())
sites = json.loads(Path("data/buildings.json").read_text())
cast = json.loads(Path("server-rs/src/world/cast.json").read_text())
palette = {bytes.fromhex(s[1:]) for s in Path("art/palette.hex").read_text().split()}
assert len(palette) == 256 and len(sites) == 48 and len(city) == 8
skies = ("clear", "overcast", "drizzle", "rain", "heavy", "storm", "fog", "wind", "snow")
hours = {"dawn": 390, "noon": 720, "dusk": 1074, "night": 1380}
menus = dict(title="", lobby="", invite="", name="Mica", code="HARBOR",
             server="127.0.0.1:8787", style="")
panels = "chat phone map bag players journal emote dialogue settings bindings".split()
cases = {}


def actor(person, d, room, x, y, profile, job="", emote=""):
    return dict(id=person, d=d, inside=room, x=x, y=y, dx=0, dy=0, dir=270,
                sprint=False, chat="", job=job, emote=emote, name=profile["name"],
                look=profile.get("look", []), motion=profile.get("motion", []))


def add(tag, d=6, room=-1, x=720, y=218, sky="clear", minutes=720, q=2,
        zoom=1, relay=0, flash=False, panel="", page=0, pose="", tick=405):
    assert tag not in cases
    if room >= 0 and room != 13:
        x, y = (192, 212) if room == 6 else (240, 203)
    npcs = []
    label = city[d]["name"]
    players = [actor(1, d, room, x, y, dict(name="Mica"), emote=pose)]
    if panel and panel not in menus:
        players.append(actor(2, d, room, x+72, y+10, dict(name="Pax"), emote="wave"))
    if room == 6:
        for i, job in enumerate(("lamplighter", "historian")):
            k = d*2+i
            npcs.append(actor(-200-k, d, room, (92,375)[i], (183,219)[i], cast["terrace"][k], job))
        label += " terrace"
    elif room == 13:
        label = "Bellwake Bay"
    elif room >= 0:
        door = room % 7
        k = d*6+door
        site = sites[k]
        assert (site["d"], site["door"], site["kind"]) == (d, door, city[d]["doors"][door])
        if room >= 7:
            label = site["upper"]
            resident = cast["regular"][d*6+(door+3)%6]
            npcs.append(actor(-400-k, d, room, 240, 121, resident, "resident"))
        else:
            label = site["name"]
            npcs.append(actor(-100-k, d, room, 240, 121, cast["hosts"][k], site["kind"]))
            if site["kind"] == "station" and sky in ("heavy", "storm"):
                npcs.append(actor(-300-d, d, room, 100, 164, cast["music"][0], "musician", "dance"))
    else:
        for i, job in enumerate(city[d]["doors"]):
            k = d*6+i
            center = 120+240*i
            npcs.append(actor(-1-k, d, room, center+(46 if i%2==0 else -46), 196,
                              cast["regular"][k], job))
            if job == "station" and sky not in ("heavy", "storm"):
                npcs.append(actor(-300-d, d, room, center+64, 240, cast["music"][0], "musician", "dance"))
        # Spread all the street cast across the three base views, outside the doorways.
        if tag.endswith(("-block0", "-block1", "-block2")):
            block = x//480
            for i in range(3):
                k = d*9 + block*3 + i
                walker = cast["walkers"][k]
                npcs.append(actor(-600-k, d, room, x+(-176,-77,143)[i], 234+8*i,
                                  walker, walker["job"]))
            for i in range(block, 4, 3):
                k = d*4+i
                job = ("porter", "commuter", "vendor", "diner")[i]
                npcs.append(actor(-500-k, d, room, x+(58 if i<3 else -112), 225,
                                  cast["shifts"][k], job))
    lights = [False]*8
    lights[d] = relay == 2
    state = dict(minutes=minutes, tick=tick, weather=sky, nextWeather=sky, blend=0,
                 players=players, npcs=npcs, coins=42, findPrice=5, place=label, train=0, hint="", action="",
                 signal="green", doors=[False]*6, occupancy=[0]*6, lights=lights,
                 charge=5 if relay==1 else 0, restored=sum(lights),
                 event="Lantern dance" if 1150 <= minutes < 1320 else "",
                 drops=[dict(x=480, y=230), dict(x=960, y=230)] if room<0 else [],
                 items=["Miso bowl", "Mint tea"], secrets=[], unlocked=[], quest="Ask a resident for a delivery.",
                 arcade=dict(active=False))
    cases[tag] = dict(state=state, zoom=zoom, quality=q, flash=flash,
                      menu=panel in menus, panel=panel, page=page, input=menus.get(panel,""))


for d in range(8):
    for block in range(3):
        add(f"d{d}-block{block}", d, x=240+block*480)
    for join in (1,2):
        add(f"d{d}-join{join}", d, x=join*480, y=273, minutes=1074)
    for door in range(6):
        add(f"d{d}-threshold{door}", d, x=120+240*door, y=176)
    for zoom in (1,2):
        add(f"d{d}-canopy-{zoom}", d, x=600, y=176, pose="umbrella", sky="rain", zoom=zoom)
        add(f"d{d}-courtyard-{zoom}", d, x=240, y=176, pose="cheer", minutes=1080, zoom=zoom)
    for relay in range(3):
        add(f"d{d}-terrace{relay}", d, 6, relay=relay, minutes=1380)
    for door in range(6):
        add(f"d{d}-door{door}", d, door)
        add(f"d{d}-upper{door}", d, door+7)
        if args.full:
            for room in (door, door+7):
                for hour, q in itertools.product(hours, range(3)):
                    if hour != "noon" or q != 2:
                        add(f"floor-d{d}-r{room}-{hour}-q{q}", d, room, minutes=hours[hour], q=q)
    station = city[d]["doors"].index("station")
    add(f"d{d}-shelter", d, station, sky="storm", minutes=1380)
    add(f"d{d}-zoom", d, zoom=2, sky="rain", minutes=1074)
    add(f"d{d}-festival", d, minutes=1170, pose="dance")
for panel in [*menus,*panels]:
    add("ui-"+panel, panel=panel, sky="rain", minutes=1128)
add("ui-wallet", panel="wallet", sky="rain", minutes=1128)
cases["ui-wallet"]["state"]["receipts"] = [
    dict(label="Miso bowl", delta=-4, balance=42),
    dict(label="Sold finds", delta=5, balance=46),
    dict(label="Street find", delta=2, balance=41),
    dict(label="Delivery", delta=12, balance=39),
    dict(label="Relay", delta=6, balance=27),
    dict(label="Team delivery", delta=18, balance=21),
]
add("ui-wallet-empty", panel="wallet")
cases["ui-wallet-empty"]["state"]["receipts"] = []
for stage in ("connecting", "browser", "code", "checking", "signout"):
    tag = "ui-discord-"+stage
    add(tag, panel="discord", sky="rain", minutes=1128)
    cases[tag].update(ui=stage, menu=True)
# Show every stocked item, the relay reward and all eight district finds.
cases["ui-bag"]["state"]["items"] += [
    "Copper cap", "Star apple", "Brass bell", "Indigo flower", "Sky atlas", "Core prism"
]
add("ui-bag-finds", panel="bag", sky="rain", minutes=1128)
cases["ui-bag-finds"]["state"]["items"] = [
    "Silk knot", "Brass cog", "Prism", "Sea glass", "Quartz", "Fern seed", "Rail pin", "Sky shell"
]
add("ui-actions", panel="emote", page=1)
# Input states are recorded by the renderer without changing the OS cursor,
# synthesizing a click, contacting a server or opening a microphone.
for panel, ui, focus in [
    ("title", "hover", 0), ("title", "pressed", 0),
    ("lobby", "connecting", 0), ("lobby", "boarding", 0),
    ("bindings", "rebind", 5), ("settings", "pressed", 2),
    ("settings", "toggle", 7), ("players", "peer", 1), ("bag", "empty", 0),
    ("emote", "center", 8), ("emote", "hover", 2),
    ("chat", "session", 0), ("map", "home", 6),
    ("phone", "thread", 0), ("phone", "request", 0), ("phone", "blocked", 0),
    ("phone", "remove", 0), ("phone", "pending", 0), ("phone", "away", 0),
    ("phone", "empty", 0), ("name", "accent", 0),
    ("", "notifications", 0), ("", "arcade", 0), ("", "departure", 0),
    ("", "voice", 0), ("invite", "address", 0),
]:
    tag = "ui-" + (panel or "hud") + "-" + ui
    add(tag, panel=panel, sky="rain", minutes=1128)
    fixture = cases[tag]
    fixture.update(ui=ui, focus=focus)
    if ui in ("thread", "session"):
        fixture["input"] = "I'll bring tea."
    if ui == "accent":
        fixture["input"] = "Inés Ávila"
    if ui == "address":
        fixture["input"] = "west-terminal.departures.the-long-coastal-railway.tideline-station.example.invalid:443"
    if ui == "away":
        fixture["state"]["players"].pop()
    if ui == "empty":
        fixture["state"]["items"] = []
    if ui == "notifications":
        fixture["state"].update(hint="Talk", action="Pulse relay")
    if ui == "arcade":
        fixture["state"]["arcade"].update(active=True, target=.63, marker=.39, seconds=8, best=12)
    if ui == "departure":
        fixture["state"]["train"] = 12
add("flash", sky="storm", minutes=1380, flash=True, tick=486)
add("flash-reduced", sky="storm", minutes=1380, tick=486)
add("snow-close", 0, x=360, sky="snow", zoom=2)
add("snow-shop", 0, 1, sky="snow")
add("snow-upstairs", 0, 8, sky="snow")
add("snow-covered", 6, 6, sky="snow")
add("snow-deck", 3, 6, sky="snow")
add("snow-thaw", sky="snow")
cases["snow-thaw"]["state"].update(nextWeather="rain", blend=.5)
for zoom in (1,2):
    tag = f"crowd-{zoom}"
    add(tag, sky="rain", minutes=1140, zoom=zoom)
    riders = cases[tag]["state"]["players"]
    for i in range(15):
        riders.append(actor(2+i, 6, -1, 720+(i%5-2)*37, 208+(i//5)*26,
                            dict(name=f"Rider {i+1}"), emote="wave"))
    riders[1]["chat"] = "Train's in!"
    riders[5]["chat"] = "Meet at the stairs"
if args.full:
    for pose in ("idle walk run turn wave cheer laugh point sit dance shrug highfive sleep "
                 "phone drink eat umbrella pickup interact offer five cancel shuffle").split():
        rate = {"shuffle": 8, "walk": 11, "run": 16}.get(pose, 12)
        for beat in range(32 if pose=="shuffle" else 16):
            # Pick the first server tick inside the requested animation beat.
            tick = (beat * 30 + rate - 1) // rate
            assert int(tick / 30 * rate) == beat
            add(f"pose-{pose}-{beat:02d}", tick=tick, pose=pose, zoom=2)
            cases[f"pose-{pose}-{beat:02d}"]["state"]["players"][0]["dir"] = (270 + (beat//2)*45)%360
locations = itertools.product(range(8), range(4)) if args.full else [(6,1)]
for d, view in locations:
    for sky, hour, q in itertools.product(skies, hours, range(3)):
        add(f"light-d{d}-v{view}-{sky}-{hour}-q{q}", d, 6 if view==3 else -1,
            x=240+480*view, sky=sky, minutes=hours[hour], q=q)

# The ferry is a distinct room, outside the six-address building loop.
add("bellwake-ferry", 3, x=807, y=255, minutes=1074)
for sky, hour in (("clear", "noon"), ("rain", "night"), ("snow", "dusk")):
    tag = "bellwake-" + sky
    add(tag, 3, 13, x=285, y=175, minutes=hours[hour], sky=sky)
    cases[tag]["state"].update(sparWins=5)
rivals = json.loads(Path("data/bellwake.json").read_text())

def spar(tag, foe, phase, move=""):
    add(tag, 3, 13, x=215, y=188)
    group = rivals[foe]["group"]
    hearts, ticks, coins = {"Tide Choir":(3,54,8),"Lantern Admiral":(4,42,14),"Sea Emperor":(5,33,22)}[group]
    cases[tag]["state"]["spar"] = dict(
        foe=foe, phase=phase, hp=0 if phase=="lost" else 3,
        maxEnemy=hearts, enemy=0 if phase=="won" else hearts-(phase=="hit"),
        round=0 if phase=="intro" else 1, move=move, remaining=ticks//2,
        duration=ticks, reward=coins if phase in ("won","intro") else 0)

for index in range(len(rivals)):
    spar(f"bellwake-rival-{index:02}", index, "intro")
for i, move in enumerate(("strike","guard","dodge")):
    spar("bellwake-" + move, (0,11,15)[i], "cue", move)
for phase in ("hit", "miss", "won", "lost"):
    spar("bellwake-" + phase, 16, phase, "strike")

# Use the actual 30 Hz simulation clock, not interpolation between captures.
# Each shot is three seconds long. Optional motion frames remain outside
# the normal gallery count so old and new frame hashes stay comparable.
if args.motion:
    shots = [
        dict(d=0, x=240, minutes=720),
        dict(d=2, x=1200, sky="rain", minutes=1380),
        dict(d=5, room=7, minutes=1074),
        dict(d=3, room=6, minutes=1380, relay=2),
    ]
    for scene, shot in enumerate(shots):
        for frame in range(45):
            add(f"motion-{scene*45+frame:03}", tick=360+2*frame, **shot)

# GameMaker sandbox on the installed macOS development runner. Every run gets
# a fresh directory. Stale screenshots can never satisfy the route checks.
save = Path(os.environ.get("NH_RUNNER_SAVE", Path.home()/"Library/Application Support/com.yoyogames.macyoyorunner"))
save.mkdir(exist_ok=True, parents=True)
run = secrets.token_hex(10)
work = save / ("nhgallery"+run)
work.mkdir()
log = out / "runner.log"
try:
    with (work/"views.jsonl").open("w") as f:
        for case in cases.values():
            print(json.dumps(case, separators=(",",":")), file=f)
    print(f"Capturing {len(cases)} native frames. See {log}", flush=True)
    with log.open("w") as f:
        process = subprocess.run(["bash","tools/play.sh","--probe=Gallery","--gallery-id="+run],
                                 stdout=f, stderr=subprocess.STDOUT, timeout=1200 if args.full else 150)
    report = log.read_text(errors="replace")
    if (process.returncode or "SHADER 1" not in report or "Palette shader unavailable" in report
            or f"GALLERY DONE {len(cases)}" not in report.splitlines()
            or re.search(r"^(ERROR|TIMEOUT|HANDSHAKE|WELCOME|TextureLoadManager::)", report, re.M)):
        raise SystemExit(f"Gallery did not complete cleanly. Inspect {log}\n"+report[-1300:])
    project = json.loads(re.sub(r",(\s*[}\]])", r"\1", Path("Eastward-Multiplayer.yyp").read_text()))
    expected = {node["roomId"]["name"] for node in project["RoomOrderNodes"]} - {"rm_neon_harbor"}
    visited = set(re.findall(r"^ROOM (rm_\w+)$", report, re.M))
    assert visited == expected, f"Room coverage differs: {sorted(visited ^ expected)}"
    assert len(list(work.glob("*.png"))) == len(cases)
    cards = []
    errors = []
    audit = {}
    for i, (tag, case) in enumerate(cases.items()):
        path = out / (tag+".png")
        shutil.move(work/f"{i}.png", path)
        with Image.open(path) as frame:
            assert frame.size == (480, 270), (tag, frame.size)
            pixels = frame.convert("RGB")
            colors = {bytes(c) for _, c in pixels.getcolors(480*270)}
            extras = colors - palette
            if extras or len(colors)<10:
                errors.append(f"{tag} has {len(colors)} colors, {len(extras)} outside palette")
            state = case["state"]
            audit[tag] = dict(colors=len(colors), outside=len(extras), place=state["place"],
                              weather=state["weather"], minutes=state["minutes"], quality=case["quality"],
                              sha256=hashlib.sha256(pixels.tobytes()).hexdigest())
            cards.append(f'<figure><a href="{tag}.png"><img loading="lazy" width="480" height="270" src="{tag}.png"></a>'
                         f'<figcaption>{tag} · {html.escape(state["place"])} · {len(colors)} colors</figcaption></figure>')
    (out/"audit.json").write_text(json.dumps(audit,indent=2)+"\n")
    (out/"index.html").write_text('<!doctype html><meta charset="utf-8"><title>Neon Harbor gallery</title>'
        '<style>body{display:flex;flex-wrap:wrap;background:#0c0e25;color:#fff6cb;font:14px monospace}'
        'figure{margin:6px} img{image-rendering:pixelated}</style>\n'+"\n".join(cards))
    print(f"Checked {len(cases)} native surfaces. Open {out}/index.html for artwork inspection.")
    if errors:
        raise SystemExit(f"{len(errors)} failed frame checks. See {out}/audit.json\n"+"\n".join(errors[:10]))
    assert audit["flash"]["sha256"] != audit["flash-reduced"]["sha256"]
    assert len({audit["ui-title"+suffix]["sha256"] for suffix in ("","-hover","-pressed")}) == 3
    assert len({audit["ui-phone-"+mode]["sha256"] for mode in ("thread","request","blocked","remove","pending","away","empty")}) == 7
    if args.motion:
        for scene in range(len(shots)):
            hashes = {audit[f"motion-{scene*45+frame:03}"]["sha256"] for frame in range(45)}
            assert len(hashes) >= 16, f"Frozen lighting sequence {scene}"
    print("All frames are 480 × 270 and use only master swatches.")
finally:
    shutil.rmtree(work)
PY
