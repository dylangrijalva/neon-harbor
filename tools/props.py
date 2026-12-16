"""Pixel atlas for street furniture, signal cables, plants and urban wildlife.
Run at the project root. No input files are needed. The upper eight rows use a
96×80 grid (anchor 48,72), the last eight use 240×48 spans for the cables.
"""

from random import Random

from PIL import Image, ImageDraw

INK = "#0c0e25"
NAVY = "#2b2549"
SLATE = "#3f2f53"
LILAC = "#928690"
ICE = "#e4cfd6"
WHITE = "#fff6cb"
BRASS = "#d99323"
GOLD = "#fec367"
WOOD = "#a3453b"
PINK = "#ff6a59"
CYAN = "#55d6eb"
PALE = "#a3fdff"
SHADOW = (12, 14, 37, 109)

# Dark casing, lacquer, edge, ornament, lantern core, warm reflected light.
PAINT = [
    ("#501b39", "#a3453b", "#e1682f", "#fec367", "#fefb9a", "#ff6a59"),
    ("#2b2549", "#6c3f22", "#a76821", "#fca055", "#ffe98d", "#ff864b"),
    ("#2b2549", "#47366c", "#834a81", "#f67d8c", "#fff6cb", "#df6164"),
    ("#1d3738", "#235755", "#517b8b", "#55d6eb", "#a3fdff", "#4db3e3"),
    ("#17254c", "#2d4463", "#4f5a70", "#add08e", "#f9ffb8", "#6dafa3"),
    ("#1d3738", "#235755", "#578255", "#d4dd74", "#fefb9a", "#a1e773"),
    ("#17254c", "#2f4b35", "#3a6f73", "#fca055", "#f9ffb8", "#fca055"),
    ("#2b2549", "#47366c", "#916f80", "#fcbb93", "#fff6cb", "#e6ab7f"),
]


def dot(x, y, c):
    pen.point((x, y), c)


def rect(x, y, x1, y1, c):
    pen.rectangle((x, y, x1, y1), c)


def oval(x, y, x1, y1, c):
    pen.ellipse((x, y, x1, y1), c)


def line(c, *coords, w=1):
    pen.line(coords, c, width=w)


def poly(c, *coords):
    pen.polygon(coords, c)


def tile(x, y, ramp, rows):
    for j, row in enumerate(rows):
        for i, code in enumerate(row):
            if code != ".":
                dot(x + i, y + j, ramp[int(code, 16)])


def bench(d):
    dark, body, edge, trim, core, _light = PAINT[d]
    rng = Random(86 + d)
    # Sunken illuminated island keeps the platform distinct from through traffic.
    oval(13, 67, 82, 77, SHADOW)
    poly(INK, 15, 72, 21, 65, 75, 65, 81, 72, 80, 75, 16, 75)
    poly(SLATE, 16, 72, 21, 66, 75, 66, 80, 72)
    line(NAVY, 17, 73, 79, 73)
    line(edge, 17, 72, 26, 72)
    line(edge, 65, 72, 79, 72)
    for x in (17, 74):
        line(trim, x, 73, x + 4, 73)
    rect(23, 70, 71, 71, NAVY)
    # Cast iron end supports, with a highlight on the left rolled edge.
    for x in (24, 68):
        rect(x, 51, x + 3, 71, INK)
        rect(x + 1, 52, x + 2, 69, body)
        line(edge, x + 1, 52, x + 1, 67)
        rect(x - 1, 69, x + 4, 71, INK)
        line(edge, x, 70, x + 2, 70)
        dot(x + 1, 52, trim)
    palette = (
        ("#3f2b36", "#784c25", "#b9624f", "#db995f")
        if d in (0, 1, 3, 5, 6)
        else (dark, body, edge, trim)
    )
    for y in (52, 56, 60):
        rect(22, y, 73, y + 3, INK)
        rect(23, y + 1, 72, y + 2, palette[1])
        line(palette[2], 25, y + 1, 69, y + 1)
        for _ in range(4):
            x = rng.randrange(26, 65)
            line(palette[3], x, y + 1, x + rng.randrange(1, 5), y + 1)
            dot(x + 2, y + 2, palette[0])
        for x in (25, 70):
            dot(x, y + 1, trim)
    poly(INK, 22, 62, 73, 62, 76, 66, 76, 68, 19, 68, 19, 66)
    poly(palette[1], 22, 63, 73, 63, 75, 66, 20, 66)
    line(palette[2], 23, 63, 73, 63)
    line(palette[0], 22, 64, 74, 64)
    line(palette[3], 21, 66, 74, 66)
    line(palette[1], 22, 67, 73, 67)
    for x in (21, 71):
        rect(x, 60, x + 3, 70, INK)
        rect(x + 1, 61, x + 2, 67, body)
        line(trim, x, 61, x + 3, 61)
        dot(x + 1, 65, edge)
    if d in (0, 5, 6, 7):
        line(INK, 23, 52, 26, 49, 42, 49, 47, 46, 53, 49, 69, 49, 72, 52, w=3)
        line(edge, 23, 51, 26, 49, 42, 49, 47, 46, 53, 49, 69, 49, 72, 51)
        tile(
            44,
            46,
            [INK, body, trim, core],
            ["..020..", ".02120.", "0213120", ".02120.", "..020.."],
        )
    elif d in (1, 4):
        rect(23, 50, 72, 51, INK)
        for x in range(24, 71, 6):
            line(trim, x, 51, x + 1, 50, w=2)
    elif d == 2:
        line(PINK, 24, 52, 71, 52)
        line(CYAN, 22, 68, 73, 68)
    else:
        for x in (23, 68):
            rect(x, 49, x + 4, 52, INK)
            rect(x + 1, 50, x + 3, 51, WOOD)
            line(GOLD, x, 52, x + 4, 52)


def lamp(d):
    dark, body, edge, trim, core, light = PAINT[d]
    oval(35, 69, 60, 74, SHADOW)
    rect(45, 24, 50, 71, INK)
    rect(46, 24, 49, 69, dark)
    line(body, 46, 27, 46, 67)
    line(edge, 47, 28, 47, 65)
    line(INK, 44, 33, 51, 33, w=3)
    line(trim, 45, 32, 50, 32)
    for i in range(3):
        y = 57 + i * 5
        rect(44 - i, y, 51 + i, y + 5, INK)
        rect(45 - i, y + 1, 50 + i, y + 4, dark)
        line(body, 45 - i, y + 1, 50 + i, y + 1)
        dot(46 - i, y + 1, edge)
    line(trim, 45, 55, 50, 55)
    if d in (0, 5, 6, 7):
        for s in (-1, 1):
            line(INK, 48, 40, 48 + 8 * s, 33, 48 + 8 * s, 28, w=3)
            line(body, 48, 39, 48 + 8 * s, 32, 48 + 8 * s, 28)
            dot(48 + s * 8, 30, trim)
        rect(39, 26, 56, 29, INK)
        rect(40, 27, 55, 27, body)
        line(trim, 43, 27, 52, 27)
        poly(INK, 38, 15, 46, 10, 47, 6, 49, 6, 50, 10, 57, 15, 57, 17, 38, 17)
        poly(body, 40, 15, 48, 10, 55, 15)
        line(edge, 41, 15, 47, 11)
        dot(47, 8, trim)
        line(trim, 39, 16, 56, 16)
        if d == 0:
            oval(40, 16, 55, 27, INK)
            oval(41, 17, 54, 26, light)
            oval(43, 17, 52, 26, trim)
            oval(45, 18, 50, 25, core)
            for y in (18, 21, 24):
                line("#cd4b35", 41, y, 54, y)
            for x in (42, 53):
                line(PINK, x, 28, x, 33)
                dot(x, 34, GOLD)
        else:
            poly(INK, 39, 16, 56, 16, 54, 27, 41, 27)
            poly(light, 41, 17, 54, 17, 53, 25, 42, 25)
            rect(43, 17, 52, 24, trim)
            rect(44, 18, 51, 24, core)
            line(WHITE, 45, 19, 45, 23)
            for x in (43, 52):
                line(dark, x, 17, x, 25)
            if d == 6:
                line(body, 48, 17, 48, 26)
    elif d == 2:
        line(INK, 47, 37, 38, 30, 38, 12, 45, 6, 54, 6, 59, 11, 59, 29, 49, 37, w=3)
        line(edge, 47, 37, 38, 30, 38, 12, 45, 6, 54, 6, 59, 11, 59, 29, 49, 37)
        oval(38, 12, 57, 31, INK)
        oval(39, 13, 56, 30, light)
        oval(40, 14, 55, 29, core)
        oval(41, 15, 54, 28, dark)
        line(CYAN, 44, 20, 48, 17, 52, 20, 48, 24, 44, 20)
        dot(48, 20, PALE)
    else:
        rect(39, 11, 56, 31, INK)
        rect(40, 12, 55, 30, body)
        rect(41, 14, 54, 28, INK)
        rect(42, 15, 53, 27, light)
        rect(43, 16, 52, 26, core)
        for x in (44, 51):
            line(dark, x, 15, x, 27)
        line(dark, 42, 21, 53, 21)
        for y in (10, 30):
            rect(38, y, 57, y + 2, INK)
            line(edge, 39, y + 1, 56, y + 1)
        if d == 1:
            for x in range(40, 55, 4):
                line(trim, x, 11, x + 1, 11)
        if d == 3:
            oval(44, 5, 51, 11, INK)
            oval(45, 6, 50, 10, body)
            dot(46, 7, trim)
    if d in (1, 3, 4, 6, 7):
        rect(42, 38, 53, 46, INK)
        rect(43, 39, 52, 45, body)
        line(trim, 44, 40, 51, 40)
        tile(44, 41, [core], ["....0...", "000000..", "....0..."])


def rail(d, variant):
    dark, body, edge, trim, _core, light = PAINT[d]
    rng = Random(110 + d + variant)
    rect(0, 67, 95, 79, INK)
    rect(0, 68, 95, 69, dark)
    line(body, 0, 67, 95, 67)
    for x in range(0, 96, 16):
        line(NAVY, x, 70, x + 11, 70)
    if d == 3:
        for x in (0, 48):
            line(INK, x, 50, x + 12, 55, x + 24, 57, x + 36, 55, x + 48, 50, w=3)
            line(WOOD, x, 50, x + 12, 55, x + 24, 57, x + 36, 55, x + 48, 50)
            line(BRASS, x + 2, 50, x + 12, 54, x + 21, 56)
    else:
        for x in range(0, 96, 12 if d in (0, 5, 6) else 24):
            rect(x + 1, 53, x + 4, 67, INK)
            line(dark, x + 2, 54, x + 2, 66)
            dot(x + 2, 54, edge)
            if d in (0, 5, 6):
                line(body, x + 3, 65, x + 8, 57, x + 14, 65)
                dot(x + 8, 57, trim)
            elif d in (2, 7):
                line(body, x + 3, 63, x + 11, 55, x + 19, 63)
            else:
                line(body, x + 3, 53, x + 25, 66, w=2)
        rect(0, 50, 95, 54, INK)
        rect(0, 51, 95, 52, body)
        line(edge, 0, 51, 95, 51)
        if d == 2:
            line(light, 0, 52, 95, 52)
        if d == 1:
            for x in range(0, 96, 12):
                line(trim, x, 53, x + 2, 51, w=2)
        for _ in range(3):
            x = rng.randint(0, 84)
            line(trim, x, 51, x + 6, 51)
    for x in (2, 50):
        rect(x - 2, 47, x + 4, 69, INK)
        rect(x - 1, 48, x + 3, 67, body if d == 3 else dark)
        line(edge, x, 48, x, 64)
        rect(x - 2, 46, x + 4, 48, INK)
        line(body, x - 1, 47, x + 3, 47)
        if d in (0, 6, 7):
            dot(x, 47, trim)
        if d == 3:
            for y in (50, 52, 54):
                line(WOOD, x - 2, y, x + 4, y)
    if variant:
        for x in (22, 50, 80):
            rect(x - 5, 62, x + 5, 71, INK)
            line(edge, x - 4, 62, x + 4, 62)
            dot(x - 3, 65, body)
            dot(x + 3, 65, body)


def plant(d, phase):
    dark, body, edge, trim, core, _light = PAINT[d]
    rng = Random(4325 + d)
    if d in (1, 4):
        # A pipe cluster and rotating extractor under the service rail.
        for x in (19, 28, 66, 74):
            y = rng.randint(31, 53)
            rect(x, y, x + 7, 71, INK)
            rect(x + 1, y + 1, x + 6, 70, dark)
            line(body, x + 2, y + 1, x + 2, 69, w=2)
            rect(x - 1, y, x + 8, y + 3, INK)
            line(edge, x, y + 1, x + 7, y + 1)
            line(trim, x + 1, y + 2, x + 4, y + 2)
        rect(34, 43, 64, 73, INK)
        rect(35, 44, 63, 72, body)
        oval(36, 45, 62, 71, INK)
        oval(38, 47, 60, 69, dark)
        for dx, dy in [(8, 0), (0, 8), (-8, 0), (0, -8)]:
            ex = 49 + round(dx * (3 - phase) / 3) - round(dy * phase / 3)
            ey = 58 + round(dy * (3 - phase) / 3) + round(dx * phase / 3)
            line(edge, 49, 58, ex, ey, w=3)
            dot(ex, ey, trim)
        oval(46, 55, 52, 61, INK)
        dot(49, 58, trim)
        for y in (49, 53, 57, 61, 65):
            line(INK, 38, y, 60, y)
        return
    # Little green islands. The same seeds retain leaves through each gust.
    verdant = ["#1d3738", "#235755", "#2f6a54", "#6aa23f", "#c2c760"]
    if d in (2, 7):
        verdant = ["#2b2549", "#3f2f53", "#4f4770", "#905fa1", "#d4718e"]
    if d == 3:
        verdant = ["#1d3738", "#2f4b35", "#2f6a54", "#308089", "#8ab776"]
    for x in (18, 40, 58, 71):
        y = rng.randrange(36, 52) if d != 5 else rng.randrange(29, 41)
        for _ in range(15):
            i = rng.randrange(-14, 15)
            j = rng.randrange(y, 68)
            dx = [-1, 0, 1, 0][phase] * (j < 52)
            u = x + i + dx
            oval(u - 5, j - 4, u + 5, j + 6, INK)
            oval(u - 4, j - 3, u + 4, j + 5, verdant[0])
            for _ in range(7):
                v = u + rng.randint(-4, 4)
                k = j + rng.randint(-3, 4)
                c = rng.randrange(1, 4) if k <= j else rng.randrange(0, 2)
                line(verdant[c], v, k, v + 1, k - 1, v + 3, k - 1, w=2)
                dot(v + 1, k - 1, verdant[c + 1])
        for _ in range(4):
            i = x + rng.randint(-10, 10) + [0, 1, 1, 0][phase]
            j = y + rng.randint(-1, 13)
            c = [PINK, "#f371c7", GOLD, "#a89eda"][rng.randrange(4)]
            oval(i - 2, j - 1, i + 1, j + 1, c)
            dot(i, j - 1, core)
    rect(14, 68, 81, 78, INK)
    line(dark, 15, 69, 80, 69)
    line(edge, 22, 69, 26, 69)


def cat(frame):
    odd = frame // 4
    phase = frame % 4
    ramp = [INK, "#3f2b36", "#a3453b", "#d99323", "#fec367", WHITE]
    if odd:
        ramp = [INK, "#2b2549", "#3f2f53", "#4f5a70", "#9a9ea1", PALE]
    oval(36, 69, 58, 72, SHADOW)
    y = 61 + (phase % 2)
    line(INK, 42, y + 4, 38, y + 4, 36, y + 1, 36 - (phase % 3), y - 4, w=4)
    line(ramp[3], 42, y + 4, 38, y + 4, 36, y + 1, 36 - (phase % 3), y - 4, w=2)
    dot(36 - (phase % 3), y - 4, ramp[5])
    for i, x in enumerate((41, 44, 49, 52)):
        stride = [0, -2, 0, 2][(phase + i * 2) % 4]
        yf = 70 - (phase % 2 if i in (0, 3) else 0)
        line(INK, x, 66, x + stride, yf, w=3)
        line(ramp[2 if i % 2 else 3], x, 67, x + stride, yf)
        dot(x + stride + 1, yf, ramp[4])
    oval(39, y, 54, y + 7, INK)
    oval(40, y + 1, 53, y + 6, ramp[2])
    line(ramp[3], 41, y + 3, 51, y + 3, w=3)
    line(ramp[4], 43, y + 1, 50, y + 1)
    for x in (44, 47):
        line(ramp[1], x, y + 1, x + 1, y + 3)
    tile(
        49,
        y - 4,
        ramp,
        [
            ".00....00.",
            ".030..030.",
            ".02300330.",
            "0233333330",
            "0234343430",
            "0230333030",
            "012355550.",
            ".0125510..",
            "..00000...",
        ],
    )


def bird(frame):
    gull = frame >= 4
    p = [INK, "#3f2f53", "#4f5a70", "#7c817a", "#8ea4bc", CYAN, GOLD]
    if gull:
        p = [INK, "#435058", "#928690", "#d2d2b8", "#fffadc", "#fffadc", GOLD]
    f = frame % 4
    oval(40, 69, 55, 71, SHADOW)
    y = 61 + (f == 1)
    for s in (-1, 1):
        x = 48 + s * 2
        line(BRASS, x, y + 5, x + s * (f == 1), 70)
    tile(
        39,
        y,
        p,
        [
            "....00000000..",
            "..00233333440.",
            "0022223333340.",
            "0121222223340.",
            "..01111123340.",
            "....01223340..",
            ".....000000...",
        ],
    )
    if f == 2:
        line(INK, 51, 64, 54, 67, w=4)
        line(p[4], 51, 64, 54, 67, w=2)
        x, y = 52, 65
    else:
        x, y = 49, 57 + (f == 3)
    tile(
        x,
        y,
        p,
        [".0000...", "044440..", "044040..", "03444660", "033550..", ".2450..."],
    )


def wings(frame):
    y = [-8, -5, 0, 4, 7, 3, 0, -6][frame]
    for s in (-1, 1):
        x = 48 + s * 9
        mid = 49 + min(y, 0)
        poly(INK, 48, 51, x, mid, x + 5 * s, 48 + y, x, mid + 3, 48, 54)
        line(ICE, 48, 52, x, mid + 1, x + 4 * s, 48 + y, w=1)
    oval(43, 50, 53, 54, INK)
    line(WHITE, 46, 52, 52, 52)
    dot(54, 52, GOLD)


def traffic(d):
    dark, body, edge, trim, core, light = PAINT[d]
    oval(4, 65, 93, 73, SHADOW)
    for x in (23, 73):
        oval(x - 8, 56, x + 8, 72, INK)
        oval(x - 5, 59, x + 5, 69, SLATE)
        oval(x - 3, 61, x + 3, 67, NAVY)
        line(edge, x - 2, 63, x + 2, 63)
    poly(INK, 3, 47, 17, 45, 28, 31, 60, 31, 76, 46, 89, 49, 92, 63, 4, 63)
    poly(dark, 5, 48, 18, 46, 29, 32, 59, 32, 76, 48, 88, 50, 90, 61, 5, 61)
    line(edge, 24, 38, 29, 32, 59, 32, 72, 45, w=2)
    poly(NAVY, 20, 46, 29, 34, 58, 34, 72, 46)
    for x in (31, 39, 53, 56):
        line(body, x, 35, x - 7, 45, w=3)
        line(edge, x + 1, 35, x - 6, 45)
    line(INK, 44, 34, 44, 46, w=3)
    line(INK, 61, 38, 61, 46, w=2)
    rect(6, 48, 87, 55, body)
    line(edge, 7, 48, 85, 48)
    line(light, 5, 51, 87, 51)
    line(trim, 7, 50, 42, 50)
    rect(4, 51, 10, 55, PINK)
    rect(84, 51, 90, 54, core)
    rect(40, 51, 43, 52, INK)
    rect(60, 51, 63, 52, INK)
    rect(36, 27, 49, 31, INK)
    rect(37, 28, 48, 30, GOLD)
    for x in range(38, 48, 3):
        dot(x, 29, INK)
    for x in (23, 73):
        oval(x - 7, 57, x + 7, 69, INK)
        oval(x - 4, 60, x + 4, 68, SLATE)
        oval(x - 2, 62, x + 2, 66, NAVY)
        dot(x - 1, 62, LILAC)
    line(trim, 85, 55, 90, 55)
    line(light, 14, 65, 17, 65)
    line(light, 31, 65, 65, 65)


def cable(d, phase):
    dark, body, edge, trim, core, light = PAINT[d]
    rng = Random(d)

    # A main tensioned bundle, plus a lower slack wire with decorations.
    def height(x, lane):
        arc = (x * (240 - x)) / 14400.0
        return 1 + lane * 4 + round((10 + lane * 7 + [0, 1, 2, 1, 0, -1][phase]) * arc)

    for lane in range(3):
        for x in range(240):
            y = height(x, lane)
            dot(x, y, INK)
            if lane == 0:
                dot(x, y + 1, INK)
                if (x // 17) % 3 == 0:
                    dot(x, y, SLATE)
    for x in (7, 9, 231, 233, 114, 116):
        line(INK, x, height(x, 0), x + 1, height(x, 1))
    for x in range(14, 236, 27):
        y = height(x, 2)
        dx = [0, 1, 1, 0, -1, -1][phase]
        line(INK, x, y, x + dx, y + 3)
        if d in (1, 4):
            if x % 3:
                continue
            rect(x - 1, y + 1, x + 2, y + 3, INK)
            dot(x, y + 2, edge)
        elif d == 0:
            oval(x - 4 + dx, y + 1, x + 4 + dx, y + 12, INK)
            oval(x - 3 + dx, y + 2, x + 3 + dx, y + 11, light)
            oval(x - 1 + dx, y + 2, x + 1 + dx, y + 11, trim)
            for j in (4, 7, 10):
                line("#cd4b35", x - 3 + dx, y + j, x + 3 + dx, y + j)
            line(PINK, x + dx, y + 12, x + 2 * dx, y + 14)
        elif d in (3, 5, 7):
            # Pegged tea towels, little flags and washed shirts.
            c = rng.choice([body, edge, "#b9624f", "#db995f", "#928690"])
            poly(INK, x - 5, y, x + 5, y, x + 4 + dx, y + 10, x - 5 + dx, y + 10)
            poly(c, x - 4, y + 1, x + 4, y + 1, x + 3 + dx, y + 9, x - 4 + dx, y + 9)
            line(ICE, x - 3 + dx, y + 8, x + 2 + dx, y + 8)
            line(dark, x + 1, y + 1, x + dx, y + 6)
            dot(x - 3, y, WOOD)
        else:
            rect(x - 1 + dx, y + 2, x + 1 + dx, y + 5, INK)
            if (phase + x) % 12:
                rect(x - 1 + dx, y + 3, x + 1 + dx, y + 4, light)
                dot(x + dx, y + 3, core)
            else:
                dot(x + dx, y + 3, edge)


def plaque(d, glint):
    # The old infrastructure has a different small enamel seal in each borough.
    dark, body, edge, trim, core, _light = PAINT[d]
    oval(36, 69, 59, 74, SHADOW)
    poly(INK, 39, 64, 56, 64, 59, 72, 36, 72)
    poly(edge, 40, 65, 55, 65, 57, 70, 38, 70)
    rect(40, 66, 55, 69, dark)
    line(trim, 41, 65, 54, 65)
    line(body, 38, 71, 57, 71)
    dot(41, 68, core)
    dot(54, 68, core)
    for i in range(3):
        x = 44 + i * 3
        if d & (1 << i):
            line(trim, x, 67, x, 69, w=2)
        else:
            line(trim, x, 68, x + 1, 68)
    if glint:
        tile(51, 62, [trim, core, WHITE], ["..1..", "..1..", "01210", "..1..", "..0.."])


def build():
    global pen
    sheet = Image.new("RGBA", (1536, 1024))

    def part(i, draw, *args):
        global pen
        img = Image.new("RGBA", (96, 80))
        pen = ImageDraw.Draw(img)
        draw(*args)
        sheet.paste(img, (96 * (i % 16), 80 * (i // 16)))

    for d in range(8):
        part(d, bench, d)
        part(8 + d, lamp, d)
        part(16 + d, rail, d, 0)
        part(24 + d, rail, d, 1)
        for phase in range(4):
            part(32 + 4 * d + phase, plant, d, phase)
        part(64 + d, cat, d)
        part(72 + d, bird, d)
        part(80 + d, wings, d)
        part(88 + d, traffic, d)
        part(96 + d, plaque, d, False)
        part(104 + d, plaque, d, True)
        for phase in range(6):
            span = Image.new("RGBA", (240, 48))
            pen = ImageDraw.Draw(span)
            cable(d, phase)
            sheet.paste(span, (phase * 240, 640 + 48 * d))
    sheet.save("art/props.png", optimize=True)


if __name__ == "__main__":
    build()
