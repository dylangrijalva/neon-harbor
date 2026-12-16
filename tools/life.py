"""Pixel-drawn stairs, keepsakes and district event assets for Neon Harbor.
The 64 x 72 cells are anchored at (32,64). Rebuild from the project root.
"""

from PIL import Image, ImageDraw

d = ImageDraw.Draw(Image.new("RGBA", (64, 72)))
ink = "#1a113e"
navy = "#2b2549"
plum = "#573452"
rust = "#a3453b"
tan = "#c38025"
gold = "#fec367"
white = "#fff6cb"
mint = "#55d6eb"
red = "#ff6a59"
brass = "#866240"
paper = "#ffd4a7"
teal = "#308089"
ice = "#98d4f6"
shadow = (12, 14, 37, 116)

# Eight local paint finishes: wood, brass signal steel, workbench, lacquer,
# porcelain, greenhouse iron, violet enamel and marine trim.
paint = [
    ("#3f2b36", "#784c25", "#b7873b", "#fec367"),
    ("#17254c", "#235755", "#44a091", "#fec367"),
    ("#3f2b36", "#774a45", "#b9624f", "#fca055"),
    ("#501b39", "#822c45", "#b9624f", "#f6d86a"),
    ("#1d3738", "#3a6f73", "#6dafa3", "#fff6cb"),
    ("#1d3738", "#235755", "#798d58", "#e5ee7b"),
    ("#1a113e", "#4f4770", "#905fa1", "#f89ba5"),
    ("#17254c", "#2d4463", "#517b8b", "#55d6eb"),
]


def box(x, y, x1, y1, c):
    d.rectangle((x, y, x1, y1), c)


def oval(x, y, x1, y1, c):
    d.ellipse((x, y, x1, y1), c)


def line(c, *coords, w=1):
    d.line(coords, c, width=w)


def dot(x, y, c):
    d.point((x, y), c)


def poly(c, *coords):
    d.polygon(coords, c)


def stairs(k, down):
    a, b, c, h = paint[k]
    oval(3, 59, 60, 68, shadow)
    if down:
        # Stairwell cut into the floor with a guard rail across the back.
        poly(ink, 12, 41, 51, 41, 58, 63, 5, 63)
        poly(navy, 14, 43, 49, 43, 55, 61, 8, 61)
        for i in range(5):
            y = 46 + i * 3
            line(a if i < 2 else b, 15 - i, y, 48 + i, y, w=2)
            line(b if i < 3 else c, 15 - i, y, 48 + i, y)
        box(13, 28, 50, 31, ink)
        line(c, 14, 29, 49, 29)
        for x in (13, 25, 37, 49):
            line(ink, x, 30, x, 43, w=2)
            line(b, x, 31, x, 42)
        line(h, 15, 29, 23, 29)
    else:
        # Wide landing and decorated lintel.
        box(11, 22, 52, 60, ink)
        oval(11, 3, 52, 41, ink)
        oval(13, 5, 50, 39, b)
        box(13, 22, 50, 55, b)
        oval(16, 8, 47, 39, ink)
        box(16, 22, 47, 53, ink)
        line(c, 12, 23, 13, 17, 17, 11, 24, 6, 32, 5)
        line(h, 20, 9, 26, 6)
        line(h, 15, 15, 13, 20)
        box(28, 4, 35, 10, ink)
        box(29, 5, 34, 9, c)
        dot(30, 6, h)
        for x in (13, 48):
            line(c, x, 23, x, 47)
            dot(x, 22, h)
            box(x - 1, 23, x + 2, 26, ink)
            line(h, x, 24, x + 1, 24)
        for i in range(9):
            y = 28 + i * 4
            x = 21 - i
            box(x, y, 63 - x, y + 3, ink)
            box(x + 1, y, 62 - x, y + 2, a if i < 5 else b)
            line(b if i < 3 else c, x + 1, y, 62 - x, y)
            line(c if i < 4 else h, x + 1, y, x + 4 + i, y)
        line(c, 10, 63, 53, 63)
    for s in (-1, 1):
        x = 32 + s * 23
        y = 39 if down else 26
        u = 32 + s * 17
        line(ink, u, y - 6, u, y + 9, w=4)
        line(b, u, y - 6, u, y + 8)
        line(ink, u, y - 6, x, 46, x, 61, w=5)
        line(c, u, y - 6, x, 46, x, 61, w=2)
        box(x - 3, 57, x + 3, 63, ink)
        box(x - 2, 58, x + 2, 62, b)
        line(c, x - 2, 58, x + 2, 58)
        box(x - 3, 42, x + 3, 48, ink)
        box(x - 2, 43, x + 2, 47, h)
        box(x - 1, 43, x, 46, white)
        line(b, x - 3, 41, x + 3, 41)
    arrow_y = 36 if down else 15
    for j in (0, 4):
        y = arrow_y + j
        v = 3 if down else -3
        line(ink, 25, y, 32, y + v, 39, y, w=5)
        line(h, 26, y, 32, y + v, 38, y, w=2)
        dot(32, y + v, white)


def cabinet(k):
    a, b, c, h = paint[k]
    oval(7, 59, 56, 67, shadow)
    for x in (12, 47):
        box(x, 50, x + 4, 63, ink)
        box(x + 1, 50, x + 3, 61, b)
        dot(x + 1, 60, h)
    box(11, 45, 52, 59, ink)
    box(12, 46, 51, 57, b)
    for x in (14, 33):
        box(x, 49, x + 16, 56, a)
        box(x + 1, 50, x + 15, 54, b)
        line(c, x + 1, 50, x + 15, 50)
        line(ink, x + 6, 53, x + 10, 53, w=2)
        line(h, x + 7, 53, x + 9, 53)
    box(8, 42, 55, 48, ink)
    box(9, 43, 54, 46, b)
    line(c, 9, 43, 54, 43)
    line(h, 10, 43, 19, 43)
    line(c, 9, 46, 54, 46)
    for i in range(3):
        x = 12 + i * 2
        line(a, x, 44, x + 1, 44)


def keepsake(n):
    if n == 0:  # Letter with postage and a wax seal
        box(21, 29, 42, 43, ink)
        box(22, 30, 41, 42, paper)
        line(tan, 22, 41, 32, 34, 41, 41)
        line(rust, 22, 31, 32, 37, 41, 31)
        oval(29, 34, 35, 40, red)
        dot(30, 35, white)
        box(37, 31, 39, 33, teal)
    elif n == 1:  # Valve receiver
        line(ink, 39, 30, 45, 19, w=2)
        dot(45, 19, white)
        box(19, 29, 44, 43, ink)
        box(20, 30, 43, 42, rust)
        line(tan, 21, 30, 42, 30)
        oval(22, 31, 32, 41, navy)
        for y in (33, 35, 37, 39):
            line(brass, 23, y, 31, y)
        box(34, 32, 41, 35, ink)
        line(mint, 35, 33, 40, 33)
        dot(36, 34, white)
        for x in (35, 40):
            oval(x - 1, 37, x + 1, 40, ink)
            dot(x, 38, gold)
    elif n == 2:
        oval(18, 31, 30, 39, ink)
        oval(20, 32, 29, 38, rust)
        poly(ink, 21, 30, 27, 32, 33, 32, 25, 38)
        oval(24, 29, 43, 43, ink)
        oval(25, 30, 42, 42, teal)
        line(mint, 26, 35, 41, 35)
        line(ice, 26, 39, 41, 39)
        box(28, 28, 39, 30, ink)
        box(29, 28, 38, 29, gold)
        dot(34, 26, white)
        box(32, 27, 35, 28, rust)
        line(ice, 28, 32, 29, 31, 32, 31)
        oval(40, 37, 48, 43, ink)
        oval(41, 38, 47, 42, white)
        line(brass, 41, 39, 47, 39)
    elif n == 3:  # Mending basket
        for i, c in enumerate((teal, red, gold)):
            x = 20 + 7 * i
            oval(x, 27 - i, x + 10, 37, ink)
            oval(x + 1, 28 - i, x + 9, 36, c)
            line(white, x + 2, 31, x + 5, 29)
        line(ink, 36, 34, 46, 22)
        line(ink, 35, 34, 42, 21)
        poly(ink, 17, 32, 46, 32, 43, 43, 20, 43)
        poly(tan, 19, 33, 44, 33, 41, 42, 22, 42)
        for y in (35, 38, 41):
            line(rust, 22, y, 41, y)
        rect_color = ice
        box(24, 33, 29, 43, rect_color)
        line(teal, 24, 41, 29, 41)
    elif n == 4:
        for x, y in [(24, 28), (38, 26), (32, 19), (21, 23), (43, 29)]:
            line(teal, 32, 35, x, y, w=2)
            oval(x - 4, y - 3, x + 4, y + 3, ink)
            oval(x - 3, y - 2, x + 3, y + 2, "#46934b")
            line("#a1e773", x - 2, y, x + 1, y - 1)
        box(24, 33, 39, 36, ink)
        box(26, 36, 37, 43, ink)
        box(27, 36, 36, 42, rust)
        line(tan, 27, 37, 36, 37)
        line(gold, 25, 34, 38, 34)
    elif n == 5:
        for i in range(3):
            x = 19 + i * 3
            y = 33 - i * 3
            box(x, y, x + 19, y + 10, ink)
            box(x + 1, y + 1, x + 18, y + 9, paper)
            line(teal, x + 2, y + 2, x + 17, y + 2)
            line(tan, x + 2, y + 6, x + 10, y + 6)
            line(ink, x + 14, y + 3, x + 14, y + 7)
            dot(x + 17, y + 6, rust)
    elif n == 6:
        box(20, 24, 43, 43, ink)
        box(21, 25, 42, 42, tan)
        box(22, 26, 41, 41, paper)
        box(23, 27, 40, 39, teal)
        for x in (28, 36):
            oval(x - 3, 29, x + 3, 35, navy)
            oval(x - 2, 31, x + 2, 35, tan)
            line(red, x - 3, 38, x + 3, 38, w=2)
        line(white, 22, 27, 25, 27)
    elif n == 7:
        box(18, 26, 45, 43, ink)
        box(19, 27, 44, 42, rust)
        for y in (29, 33, 37, 41):
            line(plum, 19, y, 44, y)
        for x in (20, 40):
            box(x, 27, x + 2, 42, tan)
            dot(x + 1, 28, white)
        line(tan, 23, 41, 40, 27, w=2)
        box(29, 32, 36, 37, paper)
        line(teal, 30, 34, 35, 34)
        dot(33, 36, red)
    elif n == 8:
        oval(22, 22, 41, 42, ink)
        oval(23, 23, 40, 41, brass)
        oval(24, 24, 39, 40, white)
        for x, y in ((32, 25), (25, 32), (38, 32), (32, 39)):
            dot(x, y, rust)
        line(ink, 27, 30, 32, 32, 33, 26)
        dot(32, 32, red)
        for x in (25, 37):
            box(x - 1, 40, x + 1, 43, ink)
    else:
        line(gold, 21, 31, 32, 41, 43, 31, w=3)
        line(brass, 31, 27, 31, 40, w=3)
        line(gold, 32, 27, 32, 40)
        line(gold, 25, 32, 38, 32, w=2)
        oval(28, 21, 35, 29, ink)
        oval(29, 22, 34, 28, gold)
        oval(30, 23, 33, 27, ink)
        for x in (21, 42):
            box(x - 2, 30, x + 1, 33, white)


def signal(n):
    oval(23, 62, 40, 66, shadow)
    box(30, 28, 33, 63, ink)
    line("#4f5a70", 31, 31, 31, 61)
    box(28, 59, 35, 64, ink)
    line(brass, 29, 60, 34, 60)
    box(25, 20, 38, 48, ink)
    box(26, 21, 37, 47, plum)
    for i, col in enumerate((red, gold, mint)):
        y = 26 + i * 8
        oval(28, y - 3, 35, y + 3, ink)
        oval(29, y - 2, 34, y + 2, col if i == n else "#3f2f53")
        if i == n:
            line(white, 30, y, 31, y - 1, 32, y - 1)
    line(tan, 27, 21, 36, 21)


def alley(k):
    _a, b, c, h = paint[k]
    oval(0, 59, 63, 67, shadow)
    box(8, 24, 55, 62, ink)
    box(12, 28, 51, 61, navy)
    poly(plum, 15, 61, 30, 48, 36, 48, 49, 61)
    for i in range(4):
        y = 49 + i * 3
        line(b, 28 - i * 4, y, 36 + i * 4, y)
    for x in (7, 52):
        box(x, 21, x + 4, 63, ink)
        box(x + 1, 23, x + 3, 61, b)
        line(c, x + 1, 25, x + 1, 58)
        box(x - 1, 57, x + 5, 63, ink)
        line(h, x, 58, x + 4, 58)
        oval(x - 3, 30, x + 7, 44, ink)
        oval(x - 2, 31, x + 6, 43, red)
        oval(x, 32, x + 4, 42, h)
        line(white, x + 1, 33, x + 1, 40)
    poly(ink, 1, 23, 11, 17, 51, 17, 62, 23, 59, 26, 3, 26)
    poly(b, 4, 23, 13, 18, 50, 18, 59, 23)
    line(c, 9, 20, 54, 20)
    line(h, 3, 24, 60, 24)
    for x in (19, 25, 31, 37, 43):
        y = 28 + (3 - abs(x - 31) // 5)
        line(plum, x, 25, x, y)
        dot(x, y, h)
    line(h, 26, 42, 32, 37, 38, 42, w=2)
    line(white, 27, 46, 32, 42, 37, 46)


def note(n):
    line(ink, 31, 36, 31, 28, 39, 26, 39, 34, w=4)
    line(mint, 31, 36, 31, 28, 39, 26, 39, 34, w=2)
    for x, y in ((29, 36), (37, 34)):
        oval(x - 3, y - 1, x + 2, y + 2, ink)
        oval(x - 2, y, x + 1, y + 1, white if n == 0 else mint)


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
    sheet.save("art/life.png", optimize=True)


if __name__ == "__main__":
    build()
