"""Architectural fittings for Neon Harbor, drawn at native resolution.

Each 64 x 72 tile uses the same floor pivot (32,64). Daylight catches the
top planes of the boards and metal, the front faces stay in cool shadow.
Build with .venv/bin/python tools/life.py from the project root.
"""

from math import sin, cos, pi
from pathlib import Path
from PIL import Image, ImageDraw

palette = Path("art/palette.hex").read_text().split()
# Hand-chosen local ramps for lacquer, metals, glass and ceramic.
paint = [
    (25, 45, 77, 153, 225),
    (14, 38, 63, 121, 246),
    (25, 40, 78, 155, 207),
    (24, 35, 48, 137, 233),
    (22, 43, 76, 163, 253),
    (19, 36, 64, 119, 218),
    (7, 30, 57, 148, 211),
    (14, 38, 70, 116, 200),
]

ink, night, wine, brass, gold, silk = 3, 19, 35, 134, 225, 253
tide, foam, coral = 76, 200, 161
shadow = palette[3] + "76"
d = None


def color(c):
    return palette[c] if isinstance(c, int) else c


def box(x, y, u, v, c):
    d.rectangle((x, y, u, v), color(c))


def oval(x, y, rx, ry, c):
    d.ellipse((x - rx, y - ry, x + rx, y + ry), color(c))


def line(c, *points, w=1):
    d.line(points, color(c), width=w)


def poly(c, *points):
    d.polygon(points, color(c))


def dot(x, y, c):
    d.point((x, y), color(c))


def nail(x, y, c=gold):
    box(x - 1, y - 1, x + 1, y + 1, ink)
    line(134, x, y, x + 1, y)
    dot(x, y - 1, c)


def molding(x, y, u, v, r):
    a, b, c, m, h = r
    box(x, y, u, v, ink)
    box(x + 1, y + 1, u - 1, v - 1, b)
    box(x + 1, y + 1, u - 2, v - 2, c)
    line(m, x + 1, y + 1, u - 2, y + 1)
    line(h, x + 2, y + 1, min(x + 6, u - 2), y + 1)
    if u - x > 13:
        line(b, u - 6, y + 2, u - 4, y + 2)


def bead(x, y, r):
    a, b, c, m, h = r
    oval(x, y, 4, 4, ink)
    oval(x, y - 1, 3, 3, c)
    oval(x - 1, y - 2, 2, 2, h)
    dot(x - 2, y - 3, silk)
    line(b, x - 2, y + 1, x + 2, y + 1)


def rail(x, y, bottom, r):
    a, b, c, m, h = r
    box(x - 2, y, x + 2, bottom, ink)
    box(x - 1, y + 1, x + 1, bottom - 2, b)
    line(m, x - 1, y + 1, x - 1, bottom - 2)
    for v in (bottom - 5, y + 3):
        molding(x - 3, v, x + 3, v + 5, r)
    bead(x, y, r)


def roof(x, y, w, r, profile):
    # Ridge beam with paired eaves, glazed pantiles, pins and brass end caps.
    a, b, c, m, h = r
    crest = 4 + profile % 3 * 2
    poly(
        ink,
        x,
        y + 2,
        x + 5,
        y - crest,
        x + w - 5,
        y - crest,
        x + w,
        y + 2,
        x + w - 2,
        y + 5,
        x + 2,
        y + 5,
    )
    for j in range(crest + 1):
        v = y - crest + j + 1
        l = x + 6 - j * 4 // crest
        u = x + w - 6 + j * 4 // crest
        line(c if j % 4 in (1, 2) else b, l, v, u, v)
        for i in range(l + 2, u - 2, 5):
            dot(i, v, m if j % 3 else h)
            dot(i + 1, v, a)
    molding(x - 1, y + 1, x + w + 1, y + 5, r)
    for u in (x + 2, x + w - 2):
        oval(u, y, 3, 2, ink)
        oval(u - 1, y, 1, 1, m)
        dot(u - 1, y - 1, h)


def stairs(k, down):
    r = paint[k]
    a, b, c, m, h = r
    oval(32, 63, 29, 4, shadow)
    if down:
        # Open return stair with a glimpse of the warm light downstairs.
        poly(ink, 12, 39, 51, 39, 59, 63, 4, 63)
        poly(night, 14, 41, 49, 41, 55, 61, 8, 61)
        poly(a, 17, 42, 46, 42, 52, 61, 11, 61)
        for i in range(5):
            l = 18 - i * 2
            y = 44 + i * 4
            line(ink, l, y + 2, 63 - l, y + 2)
            line(c if i > 1 else b, l, y + 1, 63 - l, y + 1)
            line(m if i >= 3 else c, l, y, 63 - l, y)
            line(h if i > 3 else m, l + 2, y, l + 5 + i, y)
        for x in (14, 21, 28, 35, 42, 49):
            box(x - 1, 28, x + 1, 42, ink)
            line(m, x, 28, x, 41)
            nail(x, 38, h)
        molding(10, 25, 53, 30, r)
        molding(8, 60, 55, 64, r)
        for x in (14, 49):
            bead(x, 25, r)
        sign_y = 35
    else:
        # Distinct workshop, brass, lacquer and glazed doorway profiles.
        box(10, 17, 53, 60, ink)
        box(12, 15, 51, 52, a)
        for x in (13, 50):
            rail(x, 14, 49, r)
        if k in (0, 3, 5):
            roof(8, 10, 47, r, k)
            for x in range(19, 47, 6):
                line(c, x, 15, x, 21)
                line(h, x + 1, 16, x + 1, 18)
        elif k in (4, 6, 7):
            for radius, col in (
                (22, ink),
                (21, b),
                (19, m),
                (18, c),
                (16, ink),
                (15, a),
            ):
                d.pieslice(
                    (32 - radius, 23 - radius, 32 + radius, 23 + radius),
                    180,
                    360,
                    color(col),
                )
            for i in range(1, 8):
                x = 32 + round(cos(i * pi / 8) * 19)
                y = 23 - round(sin(i * pi / 8) * 19)
                nail(x, y, h)
        else:
            poly(ink, 8, 20, 8, 13, 20, 3, 43, 3, 55, 13, 55, 20)
            poly(c, 10, 17, 10, 14, 21, 5, 42, 5, 53, 14, 53, 17)
            line(h, 10, 14, 21, 5, 42, 5)
            poly(a, 13, 17, 22, 9, 41, 9, 51, 17)
            for x in (13, 49):
                nail(x, 13, h)
        for j in range(8):
            y = 30 + 4 * j
            x = 21 - j - (1 if j >= 6 else 0)
            box(x, y, 63 - x, y + 4, ink)
            box(x + 1, y, 62 - x, y + 2, b if j < 4 else c)
            line(m if j > 2 else c, x + 1, y, 62 - x, y)
            line(h if j >= 4 else m, x + 1, y, x + 3 + j, y)
            line(a, 33 + (j % 3) * 4, y + 1, 35 + (j % 3) * 4, y + 1)
            if k in (0, 3, 6):
                box(28 - j // 2, y, 35 + j // 2, y + 2, wine)
                line(155, 28 - j // 2, y, 35 + j // 2, y)
                dot(29 - j // 2, y, gold)
        molding(9, 59, 54, 64, r)
        sign_y = 18
    for x, tx in ((8, 16), (55, 47)):
        sy = 32 if down else 23
        line(ink, tx, sy, x, 46, w=5)
        line(c, tx, sy, x, 46, w=3)
        line(h, tx - 1, sy - 1, x - 1, 45)
        rail(x, 44, 63, r)
    oval(32, sign_y, 10, 8, ink)
    oval(32, sign_y, 9, 7, b)
    oval(32, sign_y, 8, 6, night)
    for j in (-2, 2):
        y = sign_y + j
        v = 3 if down else -3
        line(h, 26, y, 32, y + v, 38, y, w=2)
        line(silk, 30, y + v, 33, y + v)
    dot(23, sign_y, h)
    dot(41, sign_y, h)


def cabinet(k):
    # Countertops line up with the bottom row of all ten keepsakes. Leave
    # the center plain for the address-specific enamel inlay drawn in GML.
    r = paint[k]
    a, b, c, m, h = r
    oval(32, 63, 24, 4, shadow)
    for x in (14, 49):
        rail(x, 48, 63, r)
    box(11, 43, 52, 58, ink)
    box(12, 44, 51, 57, b)
    for x in (13, 39):
        molding(x, 48, x + 11, 57, r)
        line(a, x + 2, 51, x + 8, 51)
        nail(x + 5, 53, h)
    poly(ink, 8, 45, 12, 39, 51, 39, 55, 45, 55, 48, 8, 48)
    poly(m, 10, 44, 13, 40, 50, 40, 53, 44)
    line(c, 12, 43, 49, 43)
    line(h, 12, 41, 20, 41)
    molding(8, 44, 55, 48, r)
    for x in (10, 52):
        dot(x, 45, h)
    line(a, 18, 46, 23, 46)
    line(h, 41, 45, 48, 45)


def keepsake(n):
    # Each group has one dominant contour, one material, one bright accent.
    oval(32, 43, 16, 2, shadow)
    if n == 0:
        # Sealed mail tucked into the folds of a leather dispatch wallet.
        poly(ink, 16, 28, 29, 20, 39, 22, 47, 30, 45, 43, 18, 43)
        poly(69, 17, 29, 30, 21, 38, 23, 46, 30, 44, 40, 19, 42)
        poly(ink, 21, 25, 43, 23, 45, 38, 23, 40)
        poly(242, 22, 26, 42, 24, 44, 37, 24, 39)
        line(silk, 23, 26, 42, 24)
        for y in (28, 30, 32):
            line(153, 25, y, 34, y - 1)
        box(37, 26, 40, 29, tide)
        poly(ink, 16, 30, 31, 35, 47, 29, 46, 44, 17, 44)
        poly(155, 18, 32, 31, 36, 45, 31, 44, 42, 19, 42)
        line(gold, 18, 32, 31, 36, 45, 31)
        for x in range(20, 43, 3):
            dot(x, 41, 35)
        oval(32, 37, 4, 4, wine)
        oval(32, 36, 3, 3, coral)
        line(gold, 30, 36, 32, 38, 34, 35)
    elif n == 1:
        # Bent telescopic antenna and a brass grille.
        line(ink, 38, 28, 43, 21, 41, 16, w=2)
        line(210, 39, 27, 44, 21, 42, 16)
        dot(42, 16, silk)
        line(ink, 22, 30, 22, 24, 35, 24, 35, 30, w=3)
        line(134, 23, 28, 23, 24, 35, 24)
        molding(16, 27, 47, 44, paint[0])
        oval(26, 35, 7, 7, ink)
        oval(26, 35, 6, 6, 69)
        for x in range(22, 31, 2):
            line(153, x, 31, x, 39)
        line(225, 21, 33, 25, 30)
        box(35, 30, 44, 35, ink)
        line(tide, 36, 31, 43, 31)
        line(foam, 36, 33, 43, 33)
        line(253, 39, 31, 39, 34)
        for x in (37, 43):
            bead(x, 40, paint[0])
    elif n == 2:
        # Celadon gooseneck pot, reflected sky and a single cup.
        oval(32, 29, 10, 10, ink)
        oval(32, 29, 9, 9, 153)
        oval(32, 30, 7, 8, ink)
        poly(ink, 25, 32, 19, 31, 15, 26, 11, 26, 16, 35, 24, 39)
        line(163, 24, 35, 18, 33, 15, 28, w=3)
        line(253, 23, 33, 18, 32, 15, 27)
        oval(32, 35, 11, 9, ink)
        oval(32, 35, 10, 8, 43)
        oval(30, 34, 8, 6, 89)
        oval(28, 33, 5, 3, 163)
        line(foam, 23, 37, 29, 39, 38, 38, 41, 36)
        line(253, 25, 32, 27, 30, 29, 30)
        molding(24, 26, 40, 29, paint[0])
        oval(32, 24, 2, 2, gold)
        oval(44, 41, 7, 3, ink)
        oval(44, 41, 6, 2, silk)
        box(40, 36, 48, 41, 153)
        oval(44, 36, 5, 2, silk)
        oval(44, 36, 3, 1, 65)
    elif n == 3:
        # Wicker basket, a pair of crossed needles and loose wool.
        for x, y, c in ((21, 27, 155), (31, 29, 198), (39, 26, 148)):
            oval(x, y, 7, 7, ink)
            oval(x, y, 6, 6, c)
            for j in (-2, 2):
                line(253, x - 4, y + j + 2, x, y + j - 2, x + 3, y + j - 2)
        for x in (39, 48):
            line(ink, 34, 32, x, 17, w=2)
            line(gold, 34, 32, x, 17)
            oval(x, 17, 1, 1, 253)
        poly(ink, 14, 30, 49, 30, 44, 44, 19, 44)
        for j in range(5):
            for x in range(17 + j, 45 - j, 5):
                line(
                    153 if (j + x // 5) % 2 else 134,
                    x,
                    32 + j * 2,
                    x + 3,
                    32 + j * 2,
                    w=2,
                )
        line(gold, 17, 31, 47, 31)
        box(21, 31, 28, 43, 70)
        box(22, 31, 26, 43, 210)
        line(116, 22, 40, 27, 40)
    elif n == 4:
        # A cutting blossoming again above its cracked pot.
        for x, y in ((18, 23), (25, 29), (29, 18), (42, 22), (46, 28), (36, 28)):
            line(22, 32, 36, x, y, w=3)
            line(119, 32, 35, x, y)
            side = -1 if x < 32 else 1
            poly(
                22,
                x - 4 * side,
                y + 3,
                x + side,
                y - 5,
                x + 6 * side,
                y - 6,
                x + 3 * side,
                y + 2,
            )
            poly(
                97,
                x - 3 * side,
                y + 2,
                x + side,
                y - 4,
                x + 5 * side,
                y - 5,
                x + 3 * side,
                y,
            )
            line(218, x - 3 * side, y + 2, x + 3 * side, y - 3)
        for x, y in ((22, 19), (37, 15), (45, 25)):
            oval(x, y, 3, 3, 79)
            oval(x - 1, y - 1, 2, 2, 211)
            dot(x, y, 246)
        poly(ink, 20, 33, 43, 33, 40, 44, 23, 44)
        poly(115, 22, 34, 41, 34, 39, 42, 24, 42)
        line(wine, 35, 35, 32, 38, 34, 39, 33, 42)
        molding(19, 31, 44, 35, paint[2])
        dot(25, 37, gold)
    elif n == 5:
        # Stub fan with scraps still visible between the punch marks.
        for i, (x, y, c) in enumerate(((15, 31, 198), (26, 22, 211), (20, 28, silk))):
            poly(ink, x, y + 3, x + 20, y, x + 23, y + 10, x + 2, y + 13)
            poly(c, x + 1, y + 4, x + 19, y + 1, x + 21, y + 9, x + 3, y + 12)
            line(44, x + 3, y + 5, x + 14, y + 3)
            line(115, x + 4, y + 8, x + 11, y + 7)
            for j in range(4):
                dot(x + 16 + j // 2, y + 3 + 2 * j, 69)
            oval(x + 19, y + 6, 1, 1, 161)
        line(ink, 16, 41, 45, 41, 45, 44, 16, 44, 16, 41)
        line(134, 17, 42, 44, 42)
    elif n == 6:
        # Portrait in a scalloped frame.
        poly(ink, 17, 43, 19, 23, 25, 19, 38, 19, 44, 23, 46, 43)
        molding(18, 21, 45, 44, paint[0])
        box(21, 24, 42, 40, 198)
        line(253, 22, 26, 28, 25, 35, 25)
        for x, c in ((27, 79), (36, 44)):
            oval(x, 31, 4, 5, night)
            oval(x, 33, 3, 3, 207)
            dot(x - 1, 32, ink)
            dot(x + 2, 32, ink)
            oval(x, 38, 4, 2, c)
            dot(x - 1, 37, silk)
        for x in (20, 43):
            nail(x, 23)
            nail(x, 42)
        line(253, 23, 24, 29, 24)
    elif n == 7:
        # Freight trunk, chipped corners, anchor stamps and a paper seal.
        poly(ink, 16, 43, 16, 27, 21, 22, 43, 22, 48, 27, 48, 43)
        poly(153, 18, 27, 22, 23, 42, 23, 46, 27)
        for y in (28, 33, 38):
            molding(16, y, 48, y + 5, paint[2])
        for x in (19, 41):
            box(x, 26, x + 3, 43, 45)
            line(gold, x + 1, 26, x + 1, 41)
            nail(x + 1, 28)
            nail(x + 1, 41)
        box(26, 30, 37, 37, 242)
        line(76, 28, 32, 35, 32)
        line(153, 28, 34, 32, 34)
        oval(35, 36, 2, 2, 161)
    elif n == 8:
        # Twin-bell clock with enamel face.
        for x in (23, 40):
            line(ink, 32, 35, x, 43, w=4)
            line(134, 32, 35, x, 43)
            oval(x, 21, 6, 4, ink)
            oval(x, 20, 5, 3, 134)
            line(246, x - 3, 20, x, 18, x + 2, 18)
        for rad, c in ((12, ink), (11, 134), (10, 225), (9, 69), (8, 253)):
            oval(32, 31, rad, rad, c)
        for j in range(12):
            dot(32 + round(7 * cos(pi * j / 6)), 31 + round(7 * sin(pi * j / 6)), 69)
        line(ink, 27, 29, 32, 31, 35, 25)
        dot(32, 31, 161)
    else:
        # Brass anchor, cord loop and cast shadows on its flukes.
        for c, width in ((ink, 6), (134, 4), (246, 2)):
            line(c, 32, 25, 32, 41, w=width)
            line(c, 24, 29, 40, 29, w=width)
            line(c, 19, 33, 23, 38, 32, 41, 41, 38, 45, 33, w=width)
        for s in (-1, 1):
            x = 32 + s * 13
            poly(225, x - s * 6, 34, x + s * 2, 30, x + s * 2, 38)
            dot(x, 32, 253)
        for rad, c in ((5, ink), (4, 225), (2, ink)):
            oval(32, 21, rad, rad, c)
        line(155, 28, 24, 36, 28, 28, 34, 36, 38)


def signal(n):
    oval(32, 64, 11, 3, shadow)
    molding(26, 59, 37, 64, paint[1])
    box(29, 49, 34, 59, ink)
    line(116, 30, 49, 30, 58)
    line(63, 31, 49, 31, 58)
    for y in (51, 57):
        line(153, 29, y, 34, y)
    poly(ink, 23, 22, 27, 17, 36, 17, 40, 22, 40, 47, 36, 51, 27, 51, 23, 47)
    box(25, 22, 38, 47, 38)
    line(163, 25, 23, 25, 46)
    molding(23, 19, 40, 23, paint[1])
    for i, (hue, rim) in enumerate(((161, 78), (246, 134), (217, 89))):
        y = 26 + i * 8
        oval(32, y, 5, 4, ink)
        oval(32, y, 4, 3, rim if i == n else 19)
        if i == n:
            oval(31, y, 3, 2, hue)
            line(253, 29, y, 31, y - 1)
        else:
            line(72, 29, y, 31, y - 1)
        line(63, 27, y - 2, 29, y - 4, 35, y - 4, 37, y - 2)
    nail(32, 48)


def alley(k):
    r = paint[k]
    a, b, c, m, h = r
    oval(32, 63, 30, 4, shadow)
    box(7, 23, 56, 62, ink)
    for i in range(3):
        x = 11 + i * 5
        u = 63 - x
        line((c, b, a)[i], x, 61, x, 27 + i * 4, u, 27 + i * 4, u, 61, w=2)
        for j in range(3):
            dot(x + 1, 37 + j * 8, h)
    poly(a, 11, 62, 27, 48, 36, 48, 52, 62)
    for i in range(4):
        y = 51 + i * 3
        line(c, 25 - i * 3, y, 38 + i * 3, y)
        line(m, 25 - i * 3, y, 29 - i * 3, y)
    for x in (8, 55):
        rail(x, 27, 63, r)
        oval(x, 37, 5, 8, ink)
        oval(x, 37, 4, 7, 78)
        oval(x - 1, 36, 3, 6, 161)
        oval(x - 1, 36, 2, 5, h)
        for j in (-3, 0, 3):
            line(137, x - 3, 37 + j, x + 3, 37 + j)
        dot(x - 2, 35, silk)
    roof(2, 21, 59, r, k)
    for x in range(17, 48, 6):
        poly(b, x - 2, 27, x + 3, 27, x + 3, 32, x + 1, 35, x - 2, 32)
        line(m, x - 1, 27, x - 1, 31)
        dot(x, 32, h)
    line(h, 25, 44, 32, 39, 39, 44, w=2)
    line(253, 27, 47, 32, 43, 37, 47)
    bead(32, 18, r)


def note(n):
    # The lower note clears the performer's hair even on the lowest beat.
    hue = 211 if n else foam
    for c, w in ((ink, 4), (hue, 2)):
        line(c, 30, 31, 30, 21, 40, 18, 40, 28, w=w)
    line(silk, 30, 21, 39, 19)
    for x, y in ((28, 31), (38, 28)):
        oval(x, y, 3, 2, ink)
        oval(x, y, 2, 1, hue)
        dot(x - 1, y - 1, 253)
    for x, y in ((35, 24), (23, 25)):
        dot(x + n, y, 253)


def build():
    sheet = Image.new("RGBA", (1024, 216))

    def put(n, fn, *args):
        global d
        frame = Image.new("RGBA", (64, 72))
        d = ImageDraw.Draw(frame)
        fn(*args)
        assert frame.getbbox()
        sheet.paste(frame, (64 * (n % 16), 72 * (n // 16)))

    for k in range(8):
        put(k, stairs, k, False)
        put(8 + k, stairs, k, True)
        put(16 + k, cabinet, k)
        put(40 + k, alley, k)
    for i in range(10):
        put(24 + i, keepsake, i)
    for i in range(3):
        put(34 + i, signal, i)
    for i in range(2):
        put(37 + i, note, i)
    allowed = {bytes.fromhex(p[1:]) for p in palette}
    assert all(bytes(c[:3]) in allowed for _, c in sheet.getcolors() if c[3])
    sheet.save("art/life.png", optimize=True)


if __name__ == "__main__":
    build()
