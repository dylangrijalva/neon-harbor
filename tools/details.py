"""Original moving fittings, people and signs for Neon Harbor.

Coordinates in each drawing are offsets from a mechanical pivot. Draw each
requested size directly at integer resolution. Runtime strip order and size
keys live in scr_building_details.gml. Run .venv/bin/python tools/details.py.
"""

import json
import re
from math import cos, sin, tau
from pathlib import Path
from PIL import Image, ImageDraw

paints = Path("art/palette.hex").read_text().split()
ink, night, wine, oak, steel, teal, rust = 3, 19, 35, 69, 72, 76, 78
azure, brass, peach, rose, turquoise, gold, cream = 165, 134, 226, 161, 200, 225, 253
pen, scale = None, 1


def xy(x, y):
    return 52 + round(x * scale), 48 + round(y * scale)


def box(x, y, u, v, c):
    pen.rectangle([xy(x, y), xy(u, v)], paints[c])


def dot(x, y, c):
    pen.point(xy(x, y), paints[c])


def line(c, *points, w=1):
    pen.line(
        [xy(x, y) for x, y in zip(points[::2], points[1::2])],
        paints[c],
        width=max(1, round(w * scale)),
    )


def poly(c, *points):
    pen.polygon([xy(x, y) for x, y in zip(points[::2], points[1::2])], paints[c])


def oval(x, y, rx, ry, c):
    pen.ellipse([xy(x - rx, y - ry), xy(x + rx, y + ry)], paints[c])


def rings(x, y, *values):
    for radius, c in values:
        oval(x, y, radius, radius, c)


def spoke(angle, *points):
    """Rotate the blade outline, including its bevel, before rasterization."""
    u, v = cos(angle), sin(angle)
    return [
        p
        for x, y in zip(points[::2], points[1::2])
        for p in (u * x - v * y, v * x + u * y)
    ]


def rivet(x, y, c=225):
    oval(x, y, 1.5, 1.5, ink)
    dot(x, y, 153)
    dot(x - 0.5, y - 0.5, c)


def gear(f):
    # Twenty-four teeth move by three tooth spaces per cycle. The inner
    # curved spokes return after one sector, including the brass rivets.
    for i in range(24):
        a = tau * (i / 24 + f / 64)
        poly(ink, *spoke(a, 21, -4, 30, -2, 30, 2, 21, 4))
        poly(78, *spoke(a, 23, -3, 29, -1.5, 29, 1.5, 23, 3))
        line(183, *spoke(a, 25, -2, 29, -1.5, 29, 1))
    rings(0, 0, (27, ink), (26, 134), (25, 69), (22, 35), (21, ink), (20, 25))
    for i in range(8):
        a = tau * (i / 8 + f / 64)
        poly(ink, *spoke(a, 3, -4, 12, -1, 21, -4, 21, 6, 14, 5, 3, 3))
        poly(78, *spoke(a, 5, -3, 12, 0, 21, -3, 21, 4, 14, 4, 6, 2))
        line(155, *spoke(a, 6, -2, 13, 0, 20, -2), w=2)
        line(207, *spoke(a, 9, -1, 13, 0, 15, -1))
        rivet(*spoke(a, 24, 0))
    rings(0, 0, (10, ink), (9, 153), (8, 69), (6, 35), (5, ink), (4, 134), (2, 25))
    line(225, -6, -5, -3, -8, 1, -8)
    dot(-2, -2, 253)


def fan(f):
    # Five broad scimitar vanes behind a stamped pressed-metal grille.
    rings(0, 0, (10.5, ink), (9.5, 116), (8.5, 38), (8, ink))
    for i in range(5):
        a = tau * (i / 5 + f / 40)
        poly(72, *spoke(a, 0, 0, 3, -3, 6, -4, 8, -2, 7, 1, 4, 1))
        line(163, *spoke(a, 1, 0, 4, -3, 6, -3, 7, -2))
        dot(*spoke(a, 5, -2), 210)
    rings(0, 0, (3, ink), (2, 76), (1, 116))
    dot(-1, -1, 253)
    for i in range(4):
        x, y = spoke(tau * (i / 4 + 1 / 8), 9.5, 0)
        dot(x, y, ink)
        dot(x - 0.5, y - 0.5, 153)


def washer(f):
    # Cloth tumbles around the spindle. The two glints stay on the glass.
    rings(0, 0, (14, ink), (13, 116), (12, 38), (11, 14))
    for i, (fill, trim) in enumerate(((137, 211), (89, 200), (183, 246))):
        a = tau * (i / 3 + f / 8)
        poly(fill, *spoke(a, 3, -4, 6, -6, 9, -4, 10, 1, 8, 4, 4, 3))
        line(trim, *spoke(a, 5, -3, 7, -2, 7, 2, 9, 3), w=2)
        dot(*spoke(a, 5, -2), cream)
    oval(0, 7, 7, 3, 89)
    for i in range(9):
        x = -8 + i * 2
        y = 6 + round(1.1 * sin(tau * (f / 8 + i / 5)))
        oval(x, y, 1, 1, 198)
        dot(x, y - 1, 253)
    for i in range(4):
        x = -5 + 3 * i
        dot(x, 5 - (f + 2 * i) % 7, 223)
    line(210, -10, -3, -8, -7, -5, -9, w=2)
    line(250, -8, -5, -6, -7)
    line(145, 7, 7, 9, 5)


def conveyor(f):
    poly(ink, -46, -3, -42, -6, 42, -6, 46, -3, 46, 6, 42, 9, -42, 9, -46, 6)
    box(-44, -4, 44, 6, 38)
    box(-43, 0, 43, 5, ink)
    for i in range(-40, 41, 8):
        rings(i, 2, (3, 72), (2, 49), (1, 19))
        dot(i + cos(tau * f / 8), 2 + sin(tau * f / 8), 210)
        line(134, i - 3, 7, i + 1, 6, w=2)
    for i in range(-43, 38, 8):
        x = i + f
        if x > 41:
            continue
        poly(116, x, -4, x + 4, -4, x + 2, -1, x - 2, -1)
        line(210, x, -4, x + 3, -4)
    for x in (-42, 42):
        box(x - 3, -8, x + 3, 7, ink)
        box(x - 2, -6, x + 2, 5, 72)
        line(gold, x - 2, -6, x + 1, -6)
        rivet(x, 1)


def crate(f):
    # Two different deliveries share the porter's hand anchor.
    poly(ink, -8, -4, -5, -8, 5, -8, 8, -4, 8, 6, -8, 6)
    poly(153, -7, -4, -4, -7, 5, -7, 7, -4)
    box(-7, -3, 7, 5, 69 if not f else 44)
    for y in (-3, 0, 3):
        line(35 if not f else 38, -7, y, 7, y)
    for x in (-6, 5):
        line(134, x, -4, x, 5, w=2)
        dot(x, -3, cream)
        dot(x, 4, ink)
    line(225, -6, -5, 6, -5)
    if f:
        line(153, -4, 4, 4, -4, w=2)
        oval(1, 1, 2, 2, 161)
        dot(0, 0, 246)
    else:
        box(-4, -2, 2, 2, 242)
        line(76, -3, -1, 1, -1)
        dot(0, 1, 161)


def rotor(f):
    # Stamped, tapered blades with individually painted warning tips.
    for i in range(3):
        a = tau * (i / 3 + f / 24)
        poly(ink, *spoke(a, 1, -2, 8, -4, 20, 0, 18, 3, 7, 2, 1, 1))
        poly(175, *spoke(a, 2, -1, 8, -3, 19, 0, 18, 2, 9, 1))
        line(253, *spoke(a, 3, -1, 8, -3, 17, 0))
        line(161, *spoke(a, 16, -1, 16, 2), w=2)
        dot(*spoke(a, 18, 0), cream)
    rings(0, 0, (4, ink), (3, 116), (2, 38), (1, 153))
    dot(-1, -1, cream)


def laundry(f):
    # Every row of the hanging fabric has its own rounded wind displacement.
    line(ink, -44, -7, -30, -5, -10, -3, 12, -3, 30, -5, 44, -7, w=2)
    line(153, -44, -8, -30, -6, -10, -4, 12, -4, 30, -6, 44, -8)
    outfits = ((70, 184), (163, 239), (79, 211), (115, 225), (76, 198))
    for i, (mid, trim) in enumerate(outfits):
        x = -35 + i * 17
        y = -3 - abs(i - 2)
        for row in range(14):
            breeze = sin(tau * (f / 8 + i / 7 - row / 45))
            u = x + round(row * 0.24 * breeze)
            v = y + row
            if i in (1, 3):
                width = 5 + row if row < 4 else (7 if row < 6 else 5)
            elif i == 2:
                width = 5 + row // 5
            else:
                width = 5
            line(ink, u - width, v, u + width, v)
            if 0 < row < 13:
                line(mid, u - width + 1, v, u + width - 1, v)
                dot(u - width + 2, v, trim)
                dot(u + 2, v, 38 if i != 2 else 48)
                if row in (2, 10):
                    line(trim, u - 4, v, u + 4, v)
            if i == 4 and row >= 7:
                line(ink, u - 1, v, u + 1, v)
            if i in (1, 3) and row <= 2:
                line(ink, x - 2 + row, v, x + 2 - row, v)
        for offset in (-3, 3):
            line(ink, x + offset, y - 2, x + offset, y + 1, w=2)
            line(225, x + offset, y - 2, x + offset, y)


def boat(f):
    # A short cabin launches from a high, curved red bow. The pennant
    # curls independently of the wake, which repeats once per frame strip.
    for i in range(3):
        x = -25 + (i * 13 + 2 * f) % 32
        line((76, 116, 198)[i], x, 10 + i, x + 8, 10 + i)
    poly(ink, -25, -1, -15, 1, 12, 1, 25, -3, 23, 3, 16, 9, -19, 9)
    poly(78, -23, 1, -14, 3, 14, 2, 23, -1, 18, 7, -18, 7)
    line(155, -20, 3, 12, 3, 21, 1, w=2)
    line(225, -22, 1, -12, 2, 11, 2, 23, -2)
    line(43, -17, 8, 15, 8)
    for x in (-15, -7, 10, 17):
        rings(x, 4, (2, ink), (1, 72))
        dot(x - 1, 3, 210)
    poly(ink, -16, 1, -13, -7, -6, -7, -5, -12, 7, -12, 11, 1)
    box(-13, -6, 9, 0, 76)
    box(-4, -11, 6, -6, 153)
    for x in (-11, -5, 1):
        box(x, -6, x + 4, -2, ink)
        box(x + 1, -5, x + 3, -3, gold)
        dot(x + 1, -5, 253)
    line(ink, -15, -8, 10, -8, w=3)
    line(198, -14, -9, 9, -9)
    line(ink, -4, -9, -4, -19, w=2)
    line(ink, -21, 0, -20, -12, -4, -17, 14, -10, 17, 0)
    line(210, -20, -12, -5, -17)
    for x in (-13, -9, 5, 10):
        dot(x, -13, 246)
    dot(-4, -19, gold)
    flag = round(2 * sin(tau * f / 8))
    poly(161, -3, -18, 6, -17 + flag, 1, -15 + flag, -3, -15)
    dot(-1, -17, cream)
    for i in range(12):
        u = -30 + (5 * i + f * 3) % 48
        line((193, 70, 210)[i % 3], u, 10 + i % 4, u + 3, 10 + i % 4)


def fish(f):
    dy = round(2 * sin(tau * f / 8))
    poly(78, -7, -3 + dy, -2, 0, -7, 3 + dy)
    oval(0, 0, 5, 3, 35)
    oval(0, 0, 4, 2, 155)
    line(246, -3, -1, 2, -1)
    line(253, -1, -1, -1, 1)
    fin = round(2 * cos(tau * f / 8))
    line(134, -1, 1, -2 + fin, 3)
    dot(-2 + fin, 3, 225)
    dot(3, 0, ink)
    dot(4, 0, 253)


def waiter(f, chef):
    # Two counter workers. A cook stirs a bowl while the clerk wraps
    # parcels. Head turns and the off-beat blink share a seated eye line.
    x = round(sin(tau * f / 8))
    y = -5 + (f in (2, 6))
    cloth, trim, apron = (137, 242, 253) if chef else (76, 198, 116)
    skin, light, hair = (155, 226, 25) if chef else (123, 207, 19)
    poly(ink, -8, 8, -7, 0, -3, -3, 4, -3, 8, 2, 8, 9)
    box(-6, 0, 6, 8, cloth)
    poly(apron, -4, 0, -2, 3, 2, 3, 4, 0, 5, 7, -4, 7)
    line(ink, -3, 0, 0, 3, 3, 0)
    dot(0, 4, gold)
    if not chef:
        oval(x - 6, y + 1, 3, 3, ink)
        oval(x - 6, y, 2, 2, 40)
        dot(x - 7, y - 1, 155)
    oval(x, y, 7, 7, ink)
    oval(x, y, 6, 6, hair)
    for s in (-1, 1):
        oval(x + 6 * s, y + 1, 1, 2, skin)
    oval(x + 1, y + 1, 5, 4, skin)
    oval(x + 1, y, 4, 4, light)
    line(hair, x - 5, y - 3, x - 4, y, x - 2, y - 3, x, y - 2, x + 3, y - 4, w=2)
    for s in (-1, 1):
        u = x + 2 * s + 1
        if f == 6:
            line(ink, u - 1, y + 1, u, y + 1)
        else:
            line(ink, u, y, u, y + 1)
        dot(u + s, y + 2, 155)
    line(69, x, y + 3, x + 1, y + 3)
    if chef:
        # Floppy paper cap, folded band and knotted scarf.
        poly(
            ink,
            x - 6,
            y - 4,
            x - 8,
            y - 8,
            x - 5,
            y - 11,
            x + 4,
            y - 11,
            x + 7,
            y - 8,
            x + 5,
            y - 4,
        )
        poly(
            209,
            x - 5,
            y - 5,
            x - 7,
            y - 8,
            x - 5,
            y - 10,
            x + 4,
            y - 10,
            x + 6,
            y - 8,
            x + 4,
            y - 5,
        )
        line(253, x - 6, y - 8, x - 3, y - 10, x + 3, y - 10, w=2)
        line(253, x - 5, y - 5, x + 5, y - 5, w=2)
        dot(x + 3, y - 5, 137)
        line(78, -4, 0, 0, 2, 3, 0)
        dot(-1, 2, 161)
    else:
        # Teal visor and round gold station badge.
        poly(ink, x - 7, y - 3, x - 6, y - 8, x, y - 10, x + 6, y - 8, x + 7, y - 4)
        poly(43, x - 6, y - 4, x - 5, y - 7, x, y - 9, x + 5, y - 7, x + 6, y - 4)
        line(163, x - 6, y - 5, x + 5, y - 5)
        line(ink, x - 2, y - 4, x + 8, y - 4, w=2)
        line(76, x, y - 4, x + 7, y - 4)
        rivet(x, y - 7)
    for s in (-1, 1):
        u = s * 6 + round(2 * sin(tau * f / 8))
        v = 4 + round(s * 2 * cos(tau * f / 8))
        line(ink, s * 5, 2, s * 8, 4, u, v, w=5)
        line(cloth, s * 5, 2, s * 8, 4, u, v, w=3)
        oval(u, v, 2, 2, ink)
        oval(u, v, 1, 1, light)
        dot(u, v - 1, trim)
    box(-11, 8, 11, 10, ink)
    line(153, -10, 8, 10, 8)
    line(gold, -8, 8, -3, 8)
    if chef:
        poly(ink, -6, 4, 6, 4, 4, 8, -4, 8)
        line(253, -5, 5, 5, 5)
        line(161, -4, 6, 4, 6)
        line(153, 1, 5, 6 + x * 2, 1)
    else:
        box(-4, 4, 5, 8, 69)
        box(-3, 4, 4, 7, 153)
        line(246, 0, 4, 0, 8)
        dot(1, 5, 161)


def silhouette(f):
    shift = round(sin(tau * f / 8))
    stride = round(2 * cos(tau * f / 8))
    y = -4 + abs(shift)
    oval(0, y, 4, 4, 10)
    line(19, -6, y - 1, 2, y - 1, w=2)
    poly(10, 0, y, -5, 4, -4, 7, 5, 7, 3, 2)
    line(30, -2, y + 3, -4, 4, 3, 4, w=2)
    line(10, -2, 2, -5 + shift, 3, -7 + shift, 1 + stride, w=2)
    line(40, 1, 0, 4, 2, 6 + stride, 3 - shift, w=2)
    dot(-3, y, 194)
    dot(-4, 4, 148)


def pipe(f):
    # Brass elbow, corroded rim, falling bead and split splash.
    box(-6, -14, 4, -7, ink)
    box(-5, -13, 3, -8, 72)
    line(145, -5, -12, 0, -12, 1, -11)
    box(-4, -10, 4, -4, ink)
    box(-3, -10, 3, -5, 76)
    line(198, -2, -11, -2, -6)
    box(-5, -8, 5, -4, ink)
    box(-4, -7, 4, -5, 134)
    line(225, -4, -7, 2, -7)
    dot(-2, -5, 89)
    if f < 3:
        oval(0, -3 + f, 1, 1 + f, 89)
        line(198, 0, -3, 0, -2 + f)
        dot(0, -2 + f, 250)
    elif f < 7:
        y = (f - 3) ** 2
        oval(0, y + 1, 1, 2, 89)
        line(200, 0, y - 1, 0, y + 1)
        dot(-1, y, 253)
    else:
        line(200, -5, 11, -2, 13, 2, 13, 5, 11)
        dot(-4, 9, 250)
        dot(6, 10, 198)


def butterfly(f):
    span = (2, 4, 6, 7, 5, 3, 2, 1)[f]
    y = 0 if f < 5 else -1
    for s in (-1, 1):
        x = s * span
        poly(35, 0, y, x, -4, x, 0, round(x * 0.5), 3, 0, 2)
        line(181, 0, 0, x, -3, w=2)
        dot(x, -3, 246)
        dot(x - s, y - 1, 161)
        dot(round(x * 0.6), 1, 225)
    line(ink, 0, -2, 0, 3)


def jelly(f):
    # An advertising pylon for the pearl divers. Chasing bulbs surround a
    # bell that contracts as the individual ribbons sweep out behind it.
    poly(ink, -19, -28, -13, -34, 13, -34, 19, -28, 19, 29, 14, 34, -14, 34, -19, 29)
    box(-18, -28, 18, 29, 38)
    box(-16, -29, 16, 29, 27)
    for y in range(-27, 29, 4):
        line(39, -15, y, 15, y)
    for s in (-1, 1):
        x = s * 17
        for i in range(13):
            y = -25 + 4 * i
            line((145, 200, 194, 216)[(i + f) % 4], x, y, x, y + 2)
        line(148, 11 * s, -32, x, -27)
        line(76, 11 * s, 32, x, 28)
    for i in range(9):
        x = (i * 17) % 27 - 13
        y = (i * 11 - 7 * f) % 56 - 28
        dot(x, y, 200 if i % 3 else 253)
    x = round(1.5 * sin(f * tau / 8))
    y = -9 + round(3 * cos(f * tau / 8))
    width = 10 + round(sin(f * tau / 8))
    for i in range(5):
        for j in range(21):
            u = x - 8 + i * 4 + round(2.5 * sin(tau * (f / 8 + i / 5 + j / 17)))
            v = y + j
            dot(u, v, (188, 165, 211, 194, 200)[i])
            if not j % 5:
                dot(u + 1, v, 250)
    for i in range(10):
        w = round(width * (1 - (1 - i / 10) ** 2) ** 0.5)
        line(148 if i > 6 else 188, x - w, y + i - 11, x + w, y + i - 11)
        dot(x - w, y + i - 11, 244)
        dot(x + w, y + i - 11, 131)
    line(251, x - 8, y - 7, x - 5, y - 10, x - 1, y - 10)
    dot(x - 5, y - 7, 253)
    for i in range(5):
        u = x + (i - 2) * 4
        line(200, u - 2, y - 2, u, y, u + 2, y - 2, w=2)
        dot(u, y, 250)
    for i in range(5):
        x = -10 + i * 5
        y = 22 + round(2 * sin(tau * (i + f) / 8))
        oval(x, y, 1, 1, 253 if (i + f) % 4 == 0 else 211)
    for y in (-32, 31):
        line(223, -6, y, 6, y)


def fire(f):
    # The inner core remains rooted at the grate. Sine offsets avoid a
    # discontinuity where the eight-frame flame animation wraps.
    oval(0, 5, 15, 2, 78)
    for i in range(8):
        a = tau * (i * 3 + f) / 8
        x = -13 + i * 4
        h = 9 + round(4 * cos(a)) + int(i in (2, 3, 4, 5))
        drift = round(2.5 * sin(a))
        poly(120, x - 3, 6, x - 3, 2, x + drift, 6 - h, x + 3, 4, x + 3, 6)
        poly(203, x - 2, 6, x + drift, 9 - h, x + 2, 6)
        line(246, x, 6, x + drift, 11 - h)
        if h > 11:
            dot(x + drift, 5 - h, 225)
    line(253, -9, 6, 10, 6)


def hanging_ad(f):
    # Six exposures of the paper swallow courier. Neon bulbs chase the
    # arrow along a brass marquee with clipped corners.
    poly(ink, -23, -8, -18, -12, 18, -12, 23, -8, 23, 8, 18, 12, -18, 12, -23, 8)
    box(-21, -8, 21, 8, 27)
    for i in range(9):
        c = (165, 200, 250, 211, 137, 79)[(i + f) % 6]
        x = -17 + i * 4
        for y in (-10, 10):
            line(c, x, y, x + 2, y)
    for x in (-21, 21):
        for y in (-6, 6):
            rivet(x, y)
    flap = round(3 * sin(tau * f / 6))
    poly(163, -17, -5, -11, -1, -5, -5 + flap, -6, 0, 0, 0, -10, 4, -17, 5, -13, 1)
    poly(253, -15, -3, -11, 0, -5, -5 + flap, -9, 2, -13, 2)
    dot(-7, 0, 19)
    line(225, -11, 3, -11, 5)
    box(-13, 4, -8, 7, 161)
    line(253, -13, 4, -11, 6, -8, 4)
    for i in range(3):
        x = 2 + i * 6
        line(253 if (i - f) % 3 == 0 else 200, x, -4, x + 4, 0, x, 4, w=2)


def build():
    global pen, scale
    source = Path("scripts/scr_building_details/scr_building_details.gml").read_text()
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
