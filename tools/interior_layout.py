"""GameMaker editor sprites and initial placements for shops, lofts and terraces.

All origins are in the same 480 × 270 projection as the room artwork. Animated
fixtures show their first pose in the IDE. The live scene advances their poses
and draws lighting from the placed instance coordinates.
"""

import json
import math
import re
from functools import cache
from pathlib import Path

from PIL import Image, ImageDraw

from room_palette import restore_palette

ROOT = Path(__file__).resolve().parents[1]
SITES = json.loads((ROOT / "data/buildings.json").read_text())
DISTRICTS = json.loads((ROOT / "data/world.json").read_text())
INK, SEA, GOLD = "#0c0e25", "#86e3b6", "#fec367"


def source(name):
    script = f"scr_{name}"
    return (ROOT / "scripts" / script / f"{script}.gml").read_text()


def array(script, name):
    """Read the same literal art tables as the native renderer."""
    raw = re.search(rf"{name}\s*=\s*(\[.*?\])\s*;", source(script), re.S)[1]
    return json.loads(re.sub(r"//[^\n]*", "", raw))


@cache
def floor_tables():
    floors = re.search(r"_floors\s*=\s*\{(.*?)\};", source("world_rendering"), re.S)[1]
    ground = {k: json.loads(v) for k, v in re.findall(r"(\w+):\s*(\[[^\]]+\])", floors)}
    return ground, array("interior_fixtures", "_limits")


def floor_bounds(district, inside):
    """Return the projected left, right and north edges of a walkable floor."""
    if inside == 6:
        return (50, 430, 138)
    ground, upper = floor_tables()
    site = SITES[district * 6 + inside % 7]
    return tuple(upper[site["layout"]] if inside >= 7 else ground[site["kind"]])


@cache
def atlas(name):
    return Image.open(ROOT / "art" / f"{name}.png").convert("RGBA")


def life_cell(index):
    x, y = index % 16 * 64, index // 16 * 72
    return atlas("life").crop((x, y, x + 64, y + 72))


@cache
def staircases():
    # A flat threshold keeps the painted stairs and machine fronts visible.
    pad = Image.new("RGBA", (64, 72))
    draw = ImageDraw.Draw(pad)
    draw.rectangle((11, 59, 53, 68), INK)
    draw.rectangle((12, 60, 52, 67), "#2d4463")
    for x in (20, 32, 44):
        draw.line([(x - 4, 65), (x, 62), (x + 4, 65)], GOLD)
    return [life_cell(n) for n in range(16)] + [pad]


@cache
def patterns():
    return array("interior_fixtures", "_patterns")


def stitch(draw, address, x, y, thread, trim, width=1):
    for j, row in enumerate(patterns()[address]):
        for i, cell in enumerate(row):
            if cell != ".":
                start = x + (i - 4) * width
                draw.line(
                    (start, y + j - 3, start + width - 1, y + j - 3),
                    thread if cell == "1" else trim,
                )


def cabinet(address, up):
    site = SITES[address]
    image = life_cell(16 + (site["d"] + site["door"] * 3) % 8)
    image.alpha_composite(life_cell(24 + site["upperProp" if up else "groundProp"]))
    draw = ImageDraw.Draw(image)
    for y in range(48, 59):
        cut = max(0, 2 - min(y - 48, 58 - y))
        draw.line((26 + cut, y, 38 - cut, y), INK)
    stitch(draw, address, 32, 53, "#e0b566", SEA)
    return restore_palette(image)


def runner(address, up):
    site = SITES[address]
    half = 61 + 6 * (site["door"] % 3)
    colors = runner_colors()
    cloth, trim = (row[site["d"]] for row in colors)
    thread = "#e0b566" if up else "#ffd4a7"
    image = Image.new("RGBA", (153, 22))
    draw = ImageDraw.Draw(image)
    draw.rectangle((76 - half, 0, 76 + half, 21), INK + "ab")
    draw.rectangle((76 - half, 0, 76 + half, 19), cloth + "ab")
    draw.rectangle((78 - half, 2, 74 + half, 17), outline=trim)
    for side in (-1, 1):
        end = 76 + side * half
        for y in range(2, 19, 3):
            draw.line((end, y, end + side * 3, y), thread)
        stitch(draw, address, end - side * 18, 10, thread, trim, 2)
    for x in range(52, 101, 12):
        draw.line([(x - 6, 10), (x, 6), (x + 6, 10), (x, 14), (x - 6, 10)], trim)
    return image


@cache
def runner_colors():
    script = source("interior_fixtures")
    return [
        re.findall(r"#[\da-f]{6}", re.search(rf"_{key} = (\[.*?\]);", script)[1])
        for key in ("cloth", "trim")
    ]


@cache
def family_frames(make):
    return [make(address, up) for up in (False, True) for address in range(len(SITES))]


@cache
def glyph_widths():
    # resources.py rasterises the lettering and exports its advances first.
    return json.loads(
        re.search(
            r"function nh_widths\(\)\s*\{ return (\[.*?\]);", source("city_data"), re.S
        )[1]
    )


def plate(label, width=0, height=14, edge="#866240", color="#ffe98d", fill=INK, top=2):
    codes = [ord(c) - 32 for c in label]
    widths = glyph_widths()
    length = sum(widths[c] for c in codes)
    width = width or length + 16
    image = Image.new("RGBA", (width, height))
    draw = ImageDraw.Draw(image)
    cut = 3 if height >= 15 else 2
    for border, tone in enumerate((edge, fill)):
        for y in range(border, height - border):
            dx = max(border, cut - min(y, height - 1 - y))
            draw.line((dx, y, width - 1 - dx, y), tone)
    if height >= 15:
        draw.line((4, 1, width - 5, 1), "#5f8697")
        draw.line((4, height - 2, width - 5, height - 2), "#000112")
    x = round((width - length) / 2) - 1
    for code in codes:
        u, v = code % 16 * 12, code // 16 * 12
        glyph = atlas("type").crop((u, v, u + 12, v + 12))
        image.paste(color, (x, top, x + 12, top + 12), glyph.getchannel("A"))
        x += widths[code]
    return image


@cache
def exit_plates():
    signs = [plate("v   EXIT   v"), plate("v   DOWNSTAIRS   v")]
    width = max(sign.width for sign in signs)
    frames = []
    for sign in signs:
        image = Image.new("RGBA", (width, 14))
        image.alpha_composite(sign, (round(width / 2) - round(sign.width / 2), 0))
        frames.append(image)
    return frames


@cache
def relay():
    # Uncharged pose, with the eight sockets visible in their floor positions.
    image = Image.new("RGBA", (75, 54))
    draw = ImageDraw.Draw(image)
    for bounds, tone in [
        ((19, 38, 55, 48), "#1a113e"),
        ((20, 36, 54, 45), "#866240"),
        ((21, 35, 53, 43), "#e0b566"),
        ((23, 36, 51, 42), "#3f2f53"),
    ]:
        draw.ellipse(bounds, tone)
    for n in range(8):
        a = n * math.pi / 4
        x, y = round(37 + 14 * math.cos(a)), round(39 + 4 * math.sin(a))
        draw.rectangle((x - 1, y - 1, x + 1, y + 1), "#573452")
        x, y = round(37 + 35 * math.cos(a)), round(41 + 12 * math.sin(a))
        draw.line((x - 2, y, x + 2, y), "#3f2f53")
    draw.rectangle((31, 23, 43, 38), "#17254c")
    draw.rectangle((32, 23, 41, 37), "#774a45")
    draw.rectangle((34, 23, 36, 36), GOLD)
    draw.rounded_rectangle((27, 19, 47, 25), radius=2, fill="#c28952", outline=INK)
    for y, tone in [(20, "#e0b566"), (23, "#573452"), (31, "#573452"), (34, "#e0b566")]:
        draw.line((29 if y < 30 else 32, y, 45 if y < 30 else 41, y), tone)
    draw.line((37, 26, 37, 30), "#a2c1d5")
    draw.polygon([(28, 11), (37, 0), (46, 11), (37, 22)], INK)
    draw.polygon([(30, 11), (37, 2), (44, 11), (37, 20)], "#a2c1d5")
    draw.polygon([(32, 11), (37, 3), (37, 11)], "#fff6cb")
    draw.polygon([(37, 11), (44, 11), (37, 19)], "#517b8b")
    return [image]


@cache
def details(strip, sizes):
    strips = array("building_details", "_strips")
    top = sum(h * len(keys) for h, keys, *_ in strips[:strip])
    h, keys = strips[strip][:2]
    frames = []
    for size in sizes:
        y = top + h * keys.index(size)
        frames.append(atlas("details").crop((0, y, 96, y + h)))
    return frames


@cache
def station_boards():
    return [
        plate(
            "NEXT   /   " + district["name"].upper(),
            150,
            19,
            "#a9784d",
            "#f6d86a",
            "#1a113e",
            6,
        )
        for district in DISTRICTS
    ]


def fixtures(district, site, up, add):
    def fixture(name, x, y, strip, sizes=(100,), frame=0):
        frames = details(strip, sizes)
        add("Fixtures", name, x, y, frames, (48, frames[0].height // 2), frame)

    if up:
        if site["layout"] == 7:
            flip = (district + site["door"]) % 2
            fixture("window_boat", 226 if flip else 253, 107, 7, (48, 52), 1)
        return
    kind = site["kind"]
    if kind == "station":
        add(
            "Signs",
            "station_board",
            240,
            24,
            station_boards(),
            (75, 0),
            (district + 1) % 8,
        )
        train = atlas("train").crop((40, 0, 203, 37))
        draw = ImageDraw.Draw(train)
        for x in range(-1, 163, 41):
            draw.rectangle((x, 0, x + 2, 36), "#2b2549")
        add("Furnishings", "station_train", 118, 99, [train], (-40, 0))
    clerks = {
        "station": (164, 145),
        "shop": (282, 127),
        "hotel": (283, 137),
        "library": (192, 145),
    }
    if kind in clerks:
        fixture("counter_clerk", *clerks[kind], 10)
    if kind == "ramen":
        fixture("counter_chef", 171, 138, 9)
        fixture("stove_flame", 206, 132, 15, (46, 86))
    elif kind == "cafe":
        fixture("counter_chef", 145, 126, 9)
    elif kind == "apartment":
        fixture("window_boat", 203, 102, 7, (48, 52))
    elif kind == "laundry":
        for x in (82, 180, 364, 414):
            fixture("laundry_drum", x, 128, 2, (93,))
    elif kind == "workshop":
        fixture("workshop_gear", 242, 12, 0, (68, 102), 1)
        fixture("workshop_gear", 176, 15, 0, (68, 102))
        fixture("stove_flame", 410, 88, 15, (46, 86), 1)


def populate(district, inside, add):
    if inside == 6:
        add("Relay", "relay_pedestal", 240, 204, relay(), (37, 42))
        add(
            "Exits",
            "terrace_exit",
            240,
            95,
            [plate("^   STREET   ^", 80, edge=SEA, color=SEA, top=3)],
            (40, 0),
        )
        return

    door = inside % 7
    address = district * 6 + door
    up = inside >= 7
    site = SITES[address]
    left, right, top = floor_bounds(district, inside)
    fixtures(district, site, up, add)

    def floor_x(x):
        return round(left + (right - left) * (x - 50) / 380)

    index = address + (len(SITES) if up else 0)
    x = 212 + (door * 13 + district * 19) % 57 if up else 240
    y = 222 if up else max(225, top + 13)
    add("Furnishings", "house_runner", x, y, family_frames(runner), (76, 10), index)
    add(
        "Fixtures",
        "clue_display",
        floor_x(96),
        top,
        family_frames(cabinet),
        (32, 64),
        index,
    )
    flat = not up and site["kind"] in ("arcade", "laundry", "hotel")
    frame = 16 if flat else (district + door * 3) % 8 + (8 if up else 0)
    y = round(top + (244 - top) * 0.2) if flat else top
    add("Stairs", "staircase", floor_x(392), y, staircases(), (32, 64), frame)
    signs = exit_plates()
    add("Exits", "room_exit", 240, 246, signs, (round(signs[0].width / 2), 0), int(up))
