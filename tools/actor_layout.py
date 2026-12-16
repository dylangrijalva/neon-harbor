"""Populate room editor poses from the same layered artwork as the live cast.

The editor shows a dry evening with the market open. Rust owns the actual
roster, schedules and movement, so these poses never create network actors.
"""

import json
from functools import lru_cache
from math import sin
from pathlib import Path

from PIL import Image

from interior_layout import floor_bounds
from room_palette import restore_palette

ORIGIN = (24, 46)
PLAYER_LOOK = [1, 1, 1, 0, 2, 3, 1, 3, 0, 0, 2]
ROOT = Path(__file__).resolve().parents[1]
DISTRICTS = json.loads((ROOT / "data/world.json").read_text())
CAST = json.loads((ROOT / "server-rs/src/world/cast.json").read_text())

# Counter lips in room coordinates. Hosts stand twelve pixels behind the lip.
# The apartment has an open aisle instead of a counter.
COUNTER_Y = {
    "station": 154,
    "ramen": 146,
    "shop": 136,
    "arcade": 150,
    "hotel": 146,
    "laundry": 142,
    "workshop": 145,
    "cafe": 120,
    "library": 153,
    "greenhouse": 141,
    "hidden": 141,
}


@lru_cache(maxsize=None)
def atlas(name):
    with Image.open(ROOT / "art" / f"{name}.png") as source:
        return source.convert("RGBA")


def standing_pose(look, tool=None, behind_counter=False):
    """Front-facing rest pose, following nh_actor_layer and nh_cast_actor."""
    image = Image.new("RGBA", (48, 48))
    skin, style, dye, eyes, shirt, coat, pants, shoes, hat, glasses, bag = look
    hair = style * 60 + dye * 10
    top = 5 + coat if coat else shirt
    # One action has five directional cells. Tool frame zero uses bent
    # sleeves for carried loads, with both hands free for the player.
    upper = 14 if tool in (1, 2, 3, 8, 9, 11, 13, 14, 16, 23) else 16
    sleeve = 0 if tool is None else upper * 5

    def layer(name, cell, height, trim, offset=0):
        left = cell % 48 * 32
        y = cell // 48 * height
        pixels = atlas(name).crop((left, y, left + 32, y + height))
        image.alpha_composite(pixels, (8, 6 + trim + offset))

    def head(cell, offset=0):
        layer("actors_head", cell, 40, 0, offset)

    def body(cell):
        layer("actors_body", cell, 21, 13)

    if not behind_counter:
        head(960, 2)  # Contact shadow
    if style == 1 or style >= 3:
        head(600 + hair)
    if bag:
        body(2040 + bag * 5)
    layer("actors_legs", pants * 80, 12, 28)
    layer("actors_legs", (6 + shoes) * 80, 12, 28)
    body(top * 120 + sleeve)
    if bag:
        body(2070 + bag * 5)
    body((11 + skin) * 120 + sleeve)
    head(skin * 5)
    head(30 + eyes * 5)
    head(120 + hair)
    if glasses:
        head(510 + glasses * 5)
    if hat:
        head(480 + hat * 5)
    if tool is not None:
        y = tool * 48
        image.alpha_composite(atlas("cast").crop((0, y, 48, y + 48)))
    if behind_counter:
        image.paste((0, 0, 0, 0), (0, ORIGIN[1] - 12, 48, 48))
    return restore_palette(image)


@lru_cache(maxsize=None)
def frames(group):
    if group == "player":
        return [standing_pose(PLAYER_LOOK)]
    poses = []
    for index, actor in enumerate(CAST[group]):
        district, door = divmod(index, 6)
        clipped = group == "hosts" and DISTRICTS[district]["doors"][door] in COUNTER_Y
        poses.append(standing_pose(actor["look"], actor["motion"][0], clipped))
    return poses


def populate(district, inside, add):
    """Add one default player arrival and the residents of this location."""
    doors = DISTRICTS[district]["doors"]

    def player(x, y):
        add("Spawns", "player_spawn", x, y, frames("player"), ORIGIN)

    def resident(kind, group, index, x, y):
        add("Residents", kind, x, y, frames(group), ORIGIN, frame=index)

    if inside == -1:
        station = 120 + 240 * doors.index("station")
        if district == 6:
            player(720, 218)
        else:
            player(station, 211)
        for door in range(6):
            x = 120 + 240 * door + (36 if door % 2 == 0 else -36)
            resident("street_resident", "regular", district * 6 + door, x, 193)
        resident("station_musician", "music", 0, station + 64, 240)
        for index, (x, y) in enumerate(((192, 211), (288, 218))):
            resident("market_vendor", "shifts", district * 4 + index, x, y)
        # Both ends of a lane in world/town.rs::walkers have the same
        # vertical bend. Use the far end if a lamp would hide the curb walker.
        for lane in range(9):
            index = district * 9 + lane
            block, row = divmod(lane, 3)
            x = block * 480 + (35, 104, 52)[row]
            if row == 2 and (district * 2 + block * 3) % 5 == 0:
                x += 372
            y = round((208, 238, 264)[row] + (6, 8, 9)[row] * sin(index))
            resident("pedestrian", "walkers", index, x, y)
        return

    if inside == 13:
        player(240, 237)
        return

    if inside == 6:
        player(240, 150)
        resident("terrace_resident", "terrace", district * 2, 92, 183)
        resident("terrace_resident", "terrace", district * 2 + 1, 375, 219)
        return

    left, right, top = floor_bounds(district, inside)
    # Match the projection of the server's 50..430 × 138..238 walking area.
    upper = inside >= 7
    x, y = (368, 190) if upper else (240, 202)
    player(
        round(left + (x - 50) / 380 * (right - left)),
        round(top + (y - 138) / 100 * (244 - top)),
    )
    if upper:
        neighbor = (inside - 7 + 3) % 6
        x = round((left + right) / 2) + (29 if (district + inside) % 2 == 0 else -29)
        resident("upstairs_resident", "regular", district * 6 + neighbor, x, top - 2)
    else:
        kind = doors[inside]
        x, y = (208, 196) if kind == "apartment" else (240, COUNTER_Y[kind] + 12)
        resident("shopkeeper", "hosts", district * 6 + inside, x, y)
