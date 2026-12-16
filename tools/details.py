"""Rasterize moving district and interior props at every in-game size.

Run from the project root. The strip layout lives with the placements in
nh_details.gml. Each animation has eight frames with the same center pivot.
"""

import json
import re
from math import cos, sin, tau
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

INK = "#1a113e"
SHADE = "#2b2549"
STEEL = "#4f4770"
RIM = "#b08795"
WOOD = "#774a45"
RUST = "#a3453b"
BRONZE = "#c38025"
YELLOW = "#fec367"
GOLD = "#ffe98d"
LUMEN = "#fffadc"
PINK = "#ff6a59"
ROSE = "#aa5956"
AQUA = "#55d6eb"
TEAL = "#308089"
BLUE = "#3c5a8e"
CYAN = "#98d4f6"
LAV = "#a89eda"


def xy(x, y):
    return (52 + round(x * scale), 48 + round(y * scale))


def rect(x, y, x1, y1, c):
    pen.rectangle([xy(x, y), xy(x1, y1)], c)


def dot(x, y, c):
    pen.point(xy(x, y), c)


def line(c, *coords, w=1):
    pen.line(
        [xy(x, y) for x, y in zip(coords[::2], coords[1::2])],
        c,
        width=max(1, round(w * scale)),
    )


def poly(c, *coords):
    pen.polygon([xy(x, y) for x, y in zip(coords[::2], coords[1::2])], c)


def oval(x, y, rx, ry, c):
    pen.ellipse([xy(x - rx, y - ry), xy(x + rx, y + ry)], c)


def disc(r, c):
    oval(0, 0, r, r, c)


def gear(f):
    # The fixed teeth are part of the architectural backing. Rotate the inner
    # forged wheel and the two rows of rivets at a common angular velocity.
    disc(29, INK)
    disc(28, "#a3453b")
    disc(27, "#3f2b36")
    disc(26, "#774a45")
    disc(24, INK)
    disc(23, "#3f2b36")
    for i in range(8):
        a = tau * (i / 8 + f / 64)
        x, y = cos(a), sin(a)
        line(INK, 6 * x, 6 * y, 24 * x, 24 * y, w=7)
        line("#6c3f22", 6 * x, 6 * y, 24 * x, 24 * y, w=5)
        line("#aa5956", 6 * x - y, 6 * y + x, 24 * x - y, 24 * y + x, w=2)
        line("#db795e", 7 * x - y, 7 * y + x - 1, 17 * x - y, 17 * y + x - 1)
        for j in (0, 1):
            b = a + tau * j / 16
            u, v = 26 * cos(b), 26 * sin(b)
            dot(u, v, INK)
            dot(u, v - 1, "#db995f")
    for r, c in [
        (9, INK),
        (8, "#a3453b"),
        (7, "#6a2631"),
        (6, INK),
        (5, BRONZE),
        (4, "#3f2b36"),
        (2, INK),
    ]:
        disc(r, c)
    dot(-1, -2, YELLOW)


def fan(f):
    disc(10, INK)
    disc(9, STEEL)
    disc(8, INK)
    for i in range(4):
        a = tau * (i / 4 + f / 32)
        u, v = cos(a), sin(a)
        poly(
            "#4f5a70",
            u,
            v,
            4 * u - 2 * v,
            4 * v + 2 * u,
            7 * u - v,
            7 * v + u,
            6 * u + 3 * v,
            6 * v - 3 * u,
            3 * u + v,
            3 * v - u,
        )
        line("#928690", u, v, 4 * u - 2 * v, 4 * v + 2 * u, 7 * u - v, 7 * v + u)
    disc(2, SHADE)
    dot(-1, 0, RIM)
    for r in (5, 7):
        pen.ellipse([xy(-r, -r), xy(r, r)], outline="#9286906c")
    line(SHADE, 0, -9, 0, 9)
    line(SHADE, -9, 0, 9, 0)


def washer(f):
    # Flecked fabric tumbles behind the glass, small bubbles cling to its rim.
    disc(14, INK)
    disc(13, STEEL)
    disc(12, "#2b2549")
    for i in range(3):
        a = tau * (i / 3 + f / 8)
        x, y = 7 * sin(a), 7 * cos(a)
        oval(x, y, 4, 4, ["#308089", "#974261", "#b1936d"][i])
        line([CYAN, PINK, GOLD][i], x - 3, y, x, y - 2, x + 2, y - 1)
    for j in range(8):
        x = -8 + j * 2
        y = 6 + round(sin(f + j))
        oval(x, y, 1, 1, "#d2d2b8")
        dot(x, y - 1, LUMEN)
    line("#ceffff88", -10, -3, -7, -7, -4, -9, w=2)
    dot(-6, -8, LUMEN)
    line("#ceffff5a", 6, 8, 9, 6)


def conveyor(f):
    # Conveyor curb with moving lugs and rollers, crates disappear behind hoods.
    rect(-46, -3, 45, 9, INK)
    rect(-45, -2, 44, 6, "#435058")
    rect(-44, -1, 43, 3, INK)
    for i in range(-43, 40, 8):
        oval(i + 3, 1, 2, 2, STEEL)
        dot(i + 3 + cos(f * tau / 8), 1 + sin(f * tau / 8), RIM)
        line(BRONZE, i, 5, i + 2, 5)
    for i in range(-48, 39, 8):
        line(RIM, i + f, -2, i + f + 3, -2)
    for i in range(-46, 43, 11):
        line(BRONZE, i, 8, i + 3, 6, w=2)
    for i in range(-46, 46, 86):
        rect(i, -8, i + 5, 9, INK)
        rect(i + 1, -7, i + 4, 7, STEEL)
        line(YELLOW, i + 1, -6, i + 4, -6)
        dot(i + 2, 1, INK)


def crate(f):
    rect(-8, -7, 7, 6, INK)
    rect(-7, -6, 6, 5, "#774a45")
    for y in (-5, -2, 1, 4):
        line("#6a2631", -6, y, 5, y)
    for x in (-7, 5):
        rect(x, -6, x + 1, 5, BRONZE)
        dot(x, -5, YELLOW)
        dot(x, 3, INK)
    line(BRONZE, -5, 4, 5, -5, w=2)
    line(YELLOW, -6, -6, 6, -6)
    if f % 2:
        rect(0, 0, 3, 3, GOLD)
        dot(2, 2, WOOD)
    else:
        rect(-4, -4, -1, -2, LUMEN)
        line(ROSE, -3, -3, -2, -3)


def rotor(f):
    for i in range(3):
        a = tau * (i / 3 + f / 24)
        u, v = cos(a), sin(a)
        line(INK, u, v, 18 * u, 18 * v, w=3)
        poly(
            "#e4cfd6", 0, 0, 5 * u - v, 5 * v + u, 19 * u, 19 * v, 5 * u + v, 5 * v - u
        )
        line("#fffadc", 3 * u, 3 * v, 14 * u, 14 * v)
        line(PINK, 16 * u, 16 * v, 18 * u, 18 * v)
    disc(2, "#776066")
    dot(0, -1, LUMEN)


def laundry(f):
    # Individual pieces are pinned at their top corners.
    line(INK, -44, -7, -23, -4, 0, -2, 24, -4, 44, -6)
    for i, (x, y, c) in enumerate(
        [
            (-36, -6, BLUE),
            (-19, -4, "#c0baaa"),
            (0, -2, "#974261"),
            (18, -4, "#db795e"),
            (34, -5, TEAL),
        ]
    ):
        dx = round(3 * sin((f + i) * tau / 8))
        lift = abs(dx) // 2
        if i in (1, 3):
            poly(
                INK,
                x - 5,
                y,
                x - 9,
                y + 4,
                x - 6,
                y + 7,
                x - 4,
                y + 6,
                x - 4 + dx,
                y + 13,
                x + 5 + dx,
                y + 13,
                x + 5,
                y + 6,
                x + 7,
                y + 7,
                x + 9,
                y + 4,
                x + 5,
                y,
            )
            poly(
                c,
                x - 4,
                y + 1,
                x - 8,
                y + 4,
                x - 6,
                y + 6,
                x - 3,
                y + 4,
                x - 3 + dx,
                y + 12,
                x + 4 + dx,
                y + 12,
                x + 4,
                y + 4,
                x + 7,
                y + 6,
                x + 8,
                y + 4,
                x + 4,
                y + 1,
            )
            line(SHADE, x - 1, y + 1, x + 1, y + 2, x + 2, y + 1)
        else:
            poly(
                INK,
                x - 5,
                y,
                x + 5,
                y,
                x + 5 + dx,
                y + 11 - lift,
                x - 5 + dx,
                y + 12 - lift,
            )
            poly(
                c,
                x - 4,
                y + 1,
                x + 4,
                y + 1,
                x + 4 + dx,
                y + 10 - lift,
                x - 4 + dx,
                y + 11 - lift,
            )
            line(LAV, x - 3 + dx, y + 9 - lift, x + 4 + dx, y + 8 - lift)
        line("#2b25497d", x - 2, y + 2, x - 2 + dx, y + 8)
        dot(x - 3, y, BRONZE)
        dot(x + 3, y, YELLOW)


def boat(f):
    # Small orange-hulled chugger, viewed broadside.
    poly(INK, -24, 1, 22, 1, 17, 9, -20, 9)
    poly("#822c45", -22, 2, 20, 2, 16, 8, -19, 8)
    line(BRONZE, -21, 3, 19, 3)
    line(GOLD, -18, 3, 8, 3)
    line(INK, -19, 6, 17, 6)
    for x in (-18, -9, 3, 15):
        oval(x, 4, 2, 2, INK)
        dot(x - 1, 3, STEEL)
    rect(-10, -8, 7, 1, INK)
    rect(-9, -7, 6, 0, "#4f5a70")
    for x in (-8, -3, 2):
        rect(x, -6, x + 3, -3, INK)
        rect(x + 1, -5, x + 2, -4, YELLOW)
        dot(x + 1, -5, LUMEN)
    rect(-12, -9, 9, -8, INK)
    line(ROSE, -10, -9, 8, -9)
    line(INK, -3, -9, -3, -19)
    line(INK, -18, 1, -18, -12, -4, -17, 15, -6, 15, 1)
    line(RIM, -17, -11, -5, -16)
    dot(-3, -19, GOLD)
    if f < 4:
        line(PINK, -2, -17, 3, -18)
    else:
        line(PINK, -2, -17, 2, -16)
    for i in range(10):
        x = -28 + (i * 11 + f * 2) % 49
        y = 9 + i % 3
        line([AQUA, BLUE, LAV][i % 3], x, y, x + 3, y)


def fish(f):
    dy = round(sin(f * tau / 8))
    poly(ROSE, -7, dy - 3, -3, 0, -7, dy + 2)
    oval(0, 0, 4, 2, BRONZE)
    line(YELLOW, -2, -1, 2, -1)
    dot(2, 0, INK)
    dot(3, 0, LUMEN)
    line("#fff6cb", -1, -1, -1, 1)


def waiter(f, chef):
    # Small counter staff, independent from the full-size resident on duty.
    c = ("#ffd4a7", "#c28952", "#a3453b") if chef else ("#86c6b6", "#436253", "#2d4463")
    k = (f // 4) * 2 - 1
    x = round(sin(tau * f / 8))
    y = -5 + (f % 4 == 1)
    rect(-6, -1, 6, 9, INK)
    rect(-5, 0, 5, 8, c[1])
    rect(-3, 3, 3, 9, c[0])
    line("#bb6b50", -3, 0, 0, 4, 3, 0)
    oval(x, y, 6, 6, INK)
    oval(x, y, 5, 5, "#db795e")
    oval(x + 1, y + 1, 4, 4, "#fcbb93")
    for i in (-2, 2):
        dot(x + i + k, y, INK)
        if f != 6:
            dot(x + i + k, y + 1, INK)
    line(WOOD, x + k - 1, y + 3, x + k, y + 3)
    rect(x - 5, y - 4, x + 5, y - 2, "#3f2b36")
    if chef:
        for i in (-4, 0, 4):
            oval(x + i, y - 7, 3, 3, INK)
            oval(x + i, y - 7, 2, 2, LUMEN)
        rect(x - 5, y - 7, x + 5, y - 4, LUMEN)
        line("#ba9ead", x - 5, y - 4, x + 5, y - 4)
    else:
        oval(x, y - 6, 6, 3, INK)
        oval(x, y - 6, 5, 2, c[1])
        line(c[0], x - 3, y - 7, x + 2, y - 7)
        line(INK, x - 5, y - 4, x + 6, y - 4)
    for s in (-1, 1):
        dx = round(s * 6 + x * 2)
        dy = 6 - round(sin(f * tau / 8) * 3) * s
        line(INK, s * 5, 2, dx, dy, w=5)
        line(c[1], s * 5, 2, dx, dy, w=3)
        oval(dx, dy, 2, 2, INK)
        oval(dx, dy, 1, 1, "#e6ab7f")
    rect(-11, 8, 11, 10, INK)
    line("#ff864b", -10, 8, 10, 8)
    line("#774a45", -10, 9, 10, 9)
    if chef:
        poly(INK, -6, 5, 6, 5, 4, 8, -4, 8)
        line(LUMEN, -5, 5, 5, 5)
        line(ROSE, -4, 6, 4, 6)
    else:
        rect(-3, 5, 4, 8, WOOD)
        line(BRONZE, -3, 5, 4, 5)
        line(GOLD, 0, 5, 0, 8)


def silhouette(f):
    c = "#300d35"
    y = -4 + f % 2
    oval(0, y, 3, 3, c)
    line(c, 2, y, 4, y + 1)
    poly(c, 0, y + 1, -4, 2, -5, 7, 5, 7, 4, 3)
    line(c, 3, 2, 5, 4 - f % 3, 6, 3 - f % 3)
    dot(2, y, LAV)


def pipe(f):
    rect(-4, -12, 4, -3, INK)
    rect(-3, -12, 3, -4, STEEL)
    line(RIM, -2, -12, -2, -5)
    rect(-5, -7, 5, -4, INK)
    line(STEEL, -4, -6, 4, -6)
    dot(-2, -6, RIM)
    if f < 3:
        line(TEAL, 0, -3, 0, -2 + f)
        dot(0, -2 + f, CYAN)
    elif f < 7:
        y = (f - 3) ** 2
        line(AQUA, 0, y, 0, y + 2)
        dot(0, y, LUMEN)
    else:
        line(CYAN, -4, 12, -2, 13, 2, 13, 4, 12)


def butterfly(f):
    r = [1, 2, 3, 4, 3, 2, 2, 1][f]
    for s in (-1, 1):
        oval(s * r, 0, r, 2, INK)
        oval(s * r, -1, r - 1, 1, "#ff864b")
        dot(s * r, -2, GOLD)
        dot(s * r, 1, ROSE)
    line(INK, 0, -1, 0, 2)


def jelly(f):
    # A high-contrast animated advertising panel with a drifting jellyfish.
    rect(-18, -34, 18, 34, INK)
    rect(-17, -33, 17, 33, BLUE)
    rect(-16, -32, 16, 32, "#2b2549")
    for y in range(-30, 31, 3):
        line("#38275d", -16, y, 16, y)
    line(AQUA, -17, -31, -17, 30)
    line(PINK, 17, -31, 17, 30)
    for i in range(9):
        x = (i * 17) % 29 - 14
        y = (i * 23 + 60 - f * 2) % 58 - 29
        dot(x, y, CYAN)
    x = round(sin(tau * f / 8) * 2)
    y = -7 + round(cos(tau * f / 8) * 3)
    for i in range(5):
        u = x - 8 + i * 4
        for j in range(18):
            a = round(2 * sin(tau * (f / 8 + i / 5 + j / 16)))
            dot(u + a, y + j, [PINK, AQUA, LAV][i % 3])
    oval(x, y - 2, 10, 9, "#b371af")
    oval(x, y - 2, 9, 8, "#f371c7")
    rect(x - 10, y - 1, x + 10, y + 6, "#38275d")
    line("#ffe2ff", x - 8, y - 6, x - 5, y - 9, x - 2, y - 9)
    line(AQUA, x - 10, y - 1, x + 10, y - 1)
    dot(x - 4, y - 6, LUMEN)
    for i in range(5):
        u = x - 8 + i * 4
        line(AQUA, u - 2, y - 1, u, y + 1, u + 2, y - 1)
        for j in range(1, 8):
            dot(
                u + round(2 * sin(tau * (f / 8 + i / 5 + j / 16))),
                y + j,
                [PINK, AQUA, LAV][i % 3],
            )
    for u in (-8, 0, 8):
        line(PINK if u != f * 4 - 12 else LUMEN, u - 2, 20, u + 1, 23, u - 2, 26, w=2)


def fire(f):
    rng = Random(f)
    for i in range(8):
        x = -13 + 4 * i
        h = rng.randint(4, 15)
        poly("#fb4e23", x - 2, 7, x - 1, 7 - h // 2, x + 2, 7 - h, x + 2, 7)
        line(YELLOW, x, 7, x + 1, 10 - h, w=2)
        dot(x + 1, 8 - h, GOLD)


def hanging_ad(f):
    # Floating lantern courier, neon edge chasing around the display.
    rect(-23, -11, 22, 11, INK)
    rect(-22, -10, 21, 10, "#3f2f53")
    for i in range(10):
        col = [PINK, ROSE, BLUE, BLUE][(i + f) % 4]
        line(col, -20 + i * 4, -9, -18 + i * 4, -9)
        line(col, -20 + i * 4, 9, -18 + i * 4, 9)
    oval(-10, 0, 6, 6, "#ff6a59")
    oval(-10, 0, 4, 5, "#df6164")
    line(GOLD, -14, -4, -6, -4)
    line(GOLD, -14, 4, -6, 4)
    line(LUMEN, -11, -2, -11, 2)
    for i in range(3):
        x = 0 + i * 6
        line(LUMEN if (f + i) % 3 == 1 else AQUA, x, -3, x + 3, 0, x, 3, w=2)
    line(PINK, -16, 12, -8, 12)
    line(AQUA, 8, 12, 16, 12)


def build():
    global pen, scale
    source = Path("scripts/nh_details/nh_details.gml").read_text()
    layout = re.search(r"var\s+_strips\s*=\s*(\[.*?\])\s*;", source, re.S)[1]
    strips = json.loads(re.sub(r"//[^\n]*", "", layout))
    sheet = Image.new("RGBA", (96 * 8, sum(h * len(keys) for h, keys, *_ in strips)))
    frames = [
        gear,
        fan,
        washer,
        conveyor,
        crate,
        rotor,
        laundry,
        boat,
        fish,
        lambda f: waiter(f, True),
        lambda f: waiter(f, False),
        silhouette,
        pipe,
        butterfly,
        jelly,
        fire,
    ]
    top = 0
    for fn, (height, keys, *alternate) in zip(frames, strips, strict=True):
        assert height % 2 == 0 and len(set(keys)) == len(keys)
        for row, size in enumerate(keys):
            for f in range(8):
                # Two crate cells leave six frames for the suspended sign.
                sign = fn == crate and f >= 2
                scale = (alternate[0][row] if sign else size) / 100
                # Draw through the pivot with a guard band. Even the largest
                # turbine or panel must fit without touching its neighbors.
                img = Image.new("RGBA", (104, 96))
                pen = ImageDraw.Draw(img)
                if sign:
                    hanging_ad(f - 2)
                else:
                    fn(f)
                left, upper, right, lower = img.getbbox()
                y = 48 - height // 2
                assert 4 <= left < right <= 100 and y <= upper < lower <= y + height, (
                    fn.__name__,
                    scale,
                    f,
                    img.getbbox(),
                )
                sheet.paste(img.crop((4, y, 100, y + height)), (96 * f, top))
            top += height
    palette = {
        bytes.fromhex(line[1:]) for line in Path("art/palette.hex").read_text().split()
    }
    assert all(bytes(c[:3]) in palette for _, c in sheet.getcolors() if c[3])
    sheet.save("art/details.png", optimize=True)


if __name__ == "__main__":
    build()
