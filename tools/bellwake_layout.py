"""Room Editor poses for the ferry stop and the seventeen deck challengers."""

import json
from pathlib import Path

from PIL import Image, ImageDraw


def ferry(add):
    # Brass bell in a red lacquered arch mounted on the quay.
    marker = Image.new("RGBA", (36, 40))
    pen = ImageDraw.Draw(marker)
    ink, shadow, trim = "#0c0e25", "#2b2549", "#a9784d"
    gold, shine, coral = "#fec367", "#fff6cb", "#f98765"
    pen.ellipse((0, 34, 35, 39), ink)
    pen.rectangle((4, 30, 31, 37), ink)
    pen.rectangle((6, 32, 29, 35), shadow)
    pen.line((6, 31, 29, 31), trim)
    for x in (6, 26):
        pen.rectangle((x - 1, 7, x + 3, 33), ink)
        pen.rectangle((x, 8, x + 2, 32), trim)
        pen.line((x, 10, x, 30), gold)
        for y in (11, 23, 27):
            pen.line((x - 1, y, x + 3, y), shadow)
    pen.polygon([(1, 9), (9, 2), (26, 2), (34, 9), (34, 11), (1, 11)], ink)
    pen.polygon([(3, 8), (10, 3), (25, 3), (32, 8)], "#822c45")
    pen.line([(2, 8), (10, 2), (25, 2), (33, 8)], coral)
    pen.line((2, 9, 33, 9), gold)
    pen.rectangle((16, 10, 19, 14), ink)
    pen.ellipse((15, 23, 20, 28), gold, ink)
    pen.ellipse((11, 12, 24, 26), trim, ink)
    pen.rectangle((11, 19, 24, 24), trim, ink)
    pen.rectangle((12, 19, 23, 22), gold)
    pen.ellipse((13, 13, 21, 22), gold)
    pen.line((14, 16, 14, 20), shine)
    pen.rectangle((9, 22, 26, 25), gold, ink)
    pen.line((10, 23, 18, 23), shine)
    add("Signs", "bellwake_ferry", 840, 272, [marker], (18, 36))


def challengers(add):
    cast = json.loads(Path("data/bellwake.json").read_text())
    with Image.open("art/bellwake_cast.png") as sheet:
        assert sheet.size == (len(cast) * 32, 120)
        poses = [sheet.crop((i * 32, 0, i * 32 + 32, 40)) for i in range(len(cast))]
    for index, rival in enumerate(cast):
        add(
            "Residents",
            "bellwake_challenger",
            rival["x"],
            rival["y"],
            poses,
            (16, 36),
            frame=index,
        )
