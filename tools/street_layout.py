"""Seed street rooms using the same artwork and anchors as the live renderer.

Frames select the fixture variant. Door and pickup frames also identify the
corresponding server slot, so dragging an instance does not reorder its state.
"""

import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw

from interior_layout import details

ART = Path(__file__).resolve().parents[1] / "art"
FRONTAGES = json.loads((ART.parent / "data/frontages.json").read_text())
SEALS = (55, 1010, 410, 1370, 650, 810, 320, 1120)


def _sheet(name):
    with Image.open(ART / f"{name}.png") as image:
        return image.convert("RGBA")


def _trim(frames, origin):
    """Remove shared transparent margins without moving the anchor or clipping it."""
    ox, oy = origin
    bounds = [frame.getbbox() for frame in frames] + [(ox, oy, ox + 1, oy + 1)]
    left, top, right, bottom = zip(*bounds)
    box = min(left), min(top), max(right), max(bottom)
    return [frame.crop(box) for frame in frames], (ox - box[0], oy - box[1])


def _cells(sheet, size, anchor, indices, mirror_odd=False):
    width, height = size
    columns = sheet.width // width
    frames = []
    for index in indices:
        row, column = divmod(index, columns)
        x, y = column * width, row * height
        frame = sheet.crop((x, y, x + width, y + height))
        if mirror_odd and len(frames) % 2:
            frame = frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        frames.append(frame)
    return _trim(frames, anchor)


@lru_cache(maxsize=1)
def _previews():
    props = _sheet("props")
    life = _sheet("life")

    def furniture(indices, mirror_odd=False, anchor=(48, 72)):
        return _cells(props, (96, 80), anchor, indices, mirror_odd)

    def fixture(strip, *sizes):
        frames = details(strip, sizes)
        return _trim(frames, (48, frames[0].height // 2))

    doors, festoons = [], []
    for district in range(8):
        street = _sheet(f"quay{district}")
        for x in range(120, 1440, 240):
            doors.append(street.crop((x - 20, 122, x + 20, 175)))
        y = 640 + 48 * district
        festoons.append(props.crop((0, y, 240, y + 48)))

    crossing = Image.new("RGBA", (66, 16))
    stripes = ImageDraw.Draw(crossing)
    for x in range(0, 61, 10):
        stripes.rectangle((x, 0, x + 5, 15), fill=(210, 210, 184, 128))

    return {
        "roof_fan": fixture(1, 112),
        "roof_turbine": fixture(5, 87),
        "clothesline": fixture(6, 75, 83),
        "harbor_skiff": fixture(7, 45),
        "butterfly_patch": fixture(13, 80),
        "street_door": (doors, (20, 52)),
        "courtyard_gate": _cells(life, (64, 72), (32, 64), range(40, 48)),
        "traffic_signal": _cells(life, (64, 72), (32, 64), [34]),
        "terrace_crossing": ([crossing], (33, 4)),
        "street_find": _cells(_sheet("weather"), (24, 32), (12, 23), [0, 1]),
        "bench": furniture(range(8)),
        "street_lamp": furniture(range(8, 16)),
        "railing": furniture(range(16, 32)),
        "verge_plant": furniture(range(32, 64), mirror_odd=True, anchor=(48, 64)),
        "cat": furniture([64, 68]),
        "seabird": furniture([72, 72, 76, 76], mirror_odd=True),
        "flock": furniture([80, 83, 86]),
        "traffic": furniture([88, 89, 90, 94]),
        "district_seal": furniture(range(96, 104)),
        "festoon": (festoons, (0, 0)),
        "foreground_strip": _cells(_sheet("verge"), (1440, 96), (0, 0), range(8)),
    }


def _facades(district, place):
    """Seed separately selectable fixtures from each shop's architectural plan."""
    for slot, (left, right, eave, *_, style) in enumerate(FRONTAGES[district]):
        x = 120 + 240 * slot
        place("Frontage", "street_door", x, 174, district * 6 + slot)
        place("Signs", "festoon", 240 * slot, 5, district)
        if style in ("bay", "wash", "hotel"):
            place("Frontage", "roof_fan", x + right - 36, eave - 31)
        elif style in ("stack", "lift"):
            place("Frontage", "roof_fan", round(x - (left + 10) / 2), eave + 30)
        if style == "wash":
            place("Frontage", "clothesline", x - left + 39, eave - 23, 1)
        elif style == "terrace":
            place("Frontage", "clothesline", x + right - 26, eave - 29)
        if style in ("glass", "terrace", "books"):
            place("Wildlife", "butterfly_patch", x + 53, 155)
        if style == "market" and district == 3:
            place("Frontage", "harbor_skiff", x - 111, 116)
        if district == 7 and slot % 2:
            place("Frontage", "roof_turbine", x + 116, 51)


def populate(district, add):
    """Populate one 1440 × 320 street. Positions are world pixels, before camera offset."""
    previews = _previews()

    def place(layer, kind, x, y, frame=0):
        frames, origin = previews[kind]
        add(layer, kind, x, y, frames, origin, frame)

    _facades(district, place)
    for x in (240, 1200):
        place("Frontage", "courtyard_gate", x, 175, district)
    for slot, x in enumerate((480, 960)):
        place("Crossings", "terrace_crossing", x, 278)
        place("StreetFurniture", "street_find", x, 230, slot)

    place("StreetFurniture", "district_seal", SEALS[district], 285, district)
    birds = district not in (1, 4)
    vehicle_districts = (0, 1, 2, 6)
    for block in range(3):
        left = 480 * block
        place("StreetFurniture", "bench", left + 240, 269, district)
        place("Crossings", "traffic_signal", left + 280, 264)
        slot = (district * 2 + block * 3) % 5
        pole = left + 54 + 53 * slot + (115 if slot >= 3 else 0)
        place("Foreground", "street_lamp", pole, 306, district)
        if district in vehicle_districts:
            place(
                "Crossings",
                "traffic",
                left + 185,
                302,
                vehicle_districts.index(district),
            )
        place("Wildlife", "cat", left + 134, 207, (district + block) % 2)
        if birds:
            gull = district in (3, 7)
            for bird in range(2):
                place(
                    "Wildlife",
                    "seabird",
                    left + 350 + 24 * bird,
                    221 + 6 * bird,
                    2 * gull + bird,
                )
            place("Wildlife", "flock", 180 - 47 * block, 91 - 10 * block, block)

    for span in range(15):
        x = 48 + 96 * span
        variant = 8 if (span + district) % 3 == 0 else 0
        place("Foreground", "railing", x, 316, district + variant)
        pattern = (span * 7 + district * 3) % 13
        if pattern < (9 if district == 5 else 5):
            # The lower eight pixels of the fan/plant anchor lie below its visible art.
            place(
                "Foreground", "verge_plant", x, 310 + pattern, district * 4 + span % 4
            )
    place("Foreground", "foreground_strip", 0, 224, district)
