"""Draw the Harbor cast's 12-frame prop cycles. Run from the project root."""

from math import cos, pi, sin

from PIL import Image, ImageDraw

INK, BLUE, STEEL, ICE = "#2b2549", "#335e6e", "#6dafa3", "#bae9df"
RED, DARK, ROSE = "#df6164", "#822c45", "#fca055"
GOLD, RUST, MILK = "#fec367", "#aa5956", "#fff6cb"
LEAF, TEAL, SEA = "#a1e773", "#308089", "#55d6eb"
INK2, VIOLET, LILAC = "#573452", "#905fa1", "#f89ba5"
CANOPIES = [
    (DARK, RED, ROSE),
    (RUST, GOLD, MILK),
    ("#2d4d73", TEAL, SEA),
    (INK2, VIOLET, LILAC),
    ("#694f6a", "#b08795", "#ffd4a7"),
    ("#2d4463", "#4873a8", "#86c6b6"),
    ("#974261", "#f67d8c", "#ffd4a7"),
    ("#436253", "#7fb14e", "#fefb9a"),
]


def frame(kind, f):
    out = Image.new("RGBA", (48, 48))
    d = ImageDraw.Draw(out)
    a = f * pi / 6
    u, v = round(2 * sin(a)), round(2 * cos(a))

    def dot(x, y, c):
        d.point((x + 24, y + 46), c)

    def rect(x, y, r, b, c):
        d.rectangle((x + 24, y + 46, r + 24, b + 46), c)

    def oval(x, y, r, b, c):
        d.ellipse((x + 24, y + 46, r + 24, b + 46), c)

    def points(xy):
        return [(x + 24, y + 46) for x, y in zip(xy[::2], xy[1::2])]

    def line(c, *xy, w=1):
        d.line(points(xy), c, width=w)

    def poly(c, *xy):
        d.polygon(points(xy), c)

    def glint(x, y, c):
        line(c, x - 1, y, x + 1, y)
        line(c, x, y - 1, x, y + 1)
        dot(x, y, MILK)

    def steam(x, y):
        for q in range(2):
            t = (f + q * 6) % 12
            dx = x + 2 * q + round(sin(t * 0.6))
            line((255, 246, 203, 215 - t * 16), dx, y - t // 2, dx - 1, y - 1 - t // 2)

    if kind == 0:  # silk lantern and tassel
        x = 6 + u
        line(INK, 3, -16, x, -20, x + 3, -16)
        line(GOLD, x, -9, x + u, -5)
        rect(x - 2, -18, x + 2, -7, INK)
        oval(x - 5, -17, x + 5, -8, INK)
        oval(x - 4, -16, x + 4, -9, DARK)
        oval(x - 3, -16, x + 2, -9, RED)
        rect(x - 1, -16, x + 1, -9, ROSE)
        line(GOLD, x - 3, -12, x + 3, -12)
        glint(x, -12, MILK if v > 0 else GOLD)
        dot(x + u, -5, RED)
    elif kind in (1, 14):  # fruit basket or sourdough
        for i in range(3):
            x = i * 4 - 4
            y = -16 - int(i == 1) - int(f in (3 + i, 4 + i))
            if kind == 14:
                oval(x - 2, y - 6 + i, x + 3, -14, INK)
                oval(x - 1, y - 5 + i, x + 2, -14, GOLD)
                for j in (-2, 0):
                    line(MILK, x, y + j + i - 1, x + 1, y + j + i - 2)
            else:
                oval(x - 3, y - 3, x + 3, y + 3, INK)
                oval(x - 2, y - 2, x + 2, y + 2, [RED, GOLD, ROSE][i])
                line(LEAF, x, y - 3, x + 1, y - 4)
                dot(x - 1, y - 1, MILK)
        poly(INK, -8, -16, 8, -16, 6, -10, -5, -10)
        rect(-5, -14, 5, -11, RUST)
        rect(-7, -15, 7, -15, GOLD)
        for i in range(-4, 6, 2):
            line(ROSE, i, -14, i + 1, -12)
        if kind == 14:
            steam(3, -20)
    elif kind == 2:  # a pancake flips out of the pan
        y = -16 - round(9 * sin(f * pi / 12))
        x = 9 + u
        oval(x - 4, y - abs(v), x + 4, y + 1, RUST)
        oval(x - 3, y - abs(v), x + 3, y, GOLD)
        line(MILK, x - 2, y - abs(v), x, y - abs(v))
        line(INK, 0, -16, 8, -14, w=3)
        line(RUST, 0, -16, 8, -14)
        poly(INK, 4, -16, 17, -16, 14, -12, 7, -12)
        line(STEEL, 5, -15, 15, -15)
        line(BLUE, 7, -14, 14, -14)
        if f in (4, 5, 6):
            glint(16, y + 2, GOLD)
    elif kind in (3, 23):  # air mail or the folded morning paper
        x = (u + 1) // 2
        rect(-5, -20, 6, -13, INK)
        rect(-4, -19, 5, -14, MILK)
        if kind == 3:
            line(RUST, -4, -19, x, -16, 5, -19)
            rect(x, -17, x + 1, -16, RED)
            dot(4, -18, BLUE)
        else:
            rect(-4, -19, 4, -18, BLUE)
            rect(-3, -16, -1, -15, RED)
            for j in (-16, -14):
                line(STEEL, 1, j, 4 + x, j)
            line(ICE, 4 + x, -17, 4 + x, -15)
    elif kind == 4:  # blossom stems and a loose petal
        for i in range(5):
            x = 3 + 2 * i + u
            y = -20 - [1, 4, 2, 5, 1][i]
            line(TEAL, 2, -11, x, y, w=2)
            line(LEAF, 3, -13, x + 2, y + 2)
            oval(x - 2, y - 2, x + 2, y + 2, [RED, LILAC, MILK, GOLD, RED][i])
            glint(x, y, [ROSE, MILK, GOLD, MILK, ROSE][i])
        poly(INK, 0, -13, 3, -18, 10, -16, 3, -10)
        poly(MILK, 1, -13, 3, -17, 8, -16, 3, -11)
        line(RED, 2, -13, 5, -13)
        if f < 9:
            line(LILAC, 12 + v, -19 + f, 13 + v, -19 + f)
    elif kind in (5, 20, 21):  # socket, sign brush, platform wand
        x, y = 10 + u * 2, -23 + v
        line(INK, 1, -13, x, y, w=4)
        line([STEEL, GOLD, RED][[5, 20, 21].index(kind)], 1, -13, x, y, w=2)
        if kind == 5:
            oval(x - 4, y - 4, x + 3, y + 3, INK)
            oval(x - 3, y - 3, x + 2, y + 2, STEEL)
            line((0, 0, 0, 0), x, y, x + 4, y - 4, w=3)
            line(ICE, x - 2, y - 2, x - 1, y - 3)
        if kind == 20:
            poly(INK, x - 3, y - 1, x + 4, y - 7, x + 3, y + 2)
            poly(RED, x - 2, y - 1, x + 3, y - 6, x + 2, y + 1)
            line(MILK, x - 2, y - 1, x + 1, y + 1)
            dot(x + 4, y + f // 3, ROSE)
        if kind == 21:
            line(MILK, 6 + u, -18 + v // 2, x, y)
            if f < 4 or f > 8:
                glint(x + 1, y - 1, GOLD)
    elif kind == 6:  # revolving pinwheel
        line(RUST, 3, -12, 11, -24, w=2)
        line(GOLD, 3, -12, 11, -24)
        for i, c in enumerate([RED, SEA, MILK, GOLD]):
            r = a + i * pi / 2
            x, y = round(cos(r) * 7), round(sin(r) * 7)
            poly(c, 11, -24, 11 + x, -24 + y, 11 + (x - y) // 2, -24 + (x + y) // 2)
        oval(10, -25, 12, -23, INK)
        dot(11, -24, MILK)
    elif kind == 7:  # the broom scatters dust
        x = 9 + 3 * u
        line(INK, 0, -21, x, -5, w=3)
        line(GOLD, 0, -21, x, -5)
        poly(INK, x - 3, -8, x + 2, -8, x + 6, -1, x - 4, -1)
        poly(RUST, x - 2, -7, x + 1, -7, x + 5, -2, x - 3, -2)
        for q in (-2, 0, 2):
            line(GOLD, x + q // 2, -5, x + q + 1, -2)
        line(RED, x - 2, -7, x + 2, -7)
        if f < 7:
            dot(x + 7, -2 - f // 2, MILK)
            dot(x + 5, -3 - f // 2, GOLD)
    elif kind == 8:
        y = -19 + v
        oval(3, y, 8, y + 5, INK)
        oval(4, y + 1, 7, y + 4, ICE)
        rect(-4, y, 5, y + 6, INK)
        rect(-3, y + 1, 4, y + 5, MILK)
        rect(-2, y + 1, 3, y + 1, RUST)
        rect(-3, y + 4, 4, y + 5, TEAL)
        steam(1, y - 2)
    elif kind == 9:  # page turn
        poly(INK, -7, -20, 0, -18, 7, -20, 7, -12, 0, -11, -7, -12)
        poly(DARK, -6, -19, 0, -17, 6, -19, 6, -13, 0, -12, -6, -13)
        line(GOLD, 0, -17, 0, -12)
        line(MILK, -6, -20, 0, -18, 6, -20)
        if f < 8:
            poly(MILK, 0, -18, 5 - f * 2, -21, 5 - f * 2, -17, 0, -15)
        line(GOLD, 2, -16, 4, -17)
    elif kind == 10:
        x = 7 + u
        line(INK, 3, -17, x, -8)
        poly(TEAL, x, -11, x + 4, -6, x - 4, -6)
        oval(x - 4, -16, x + 4, -7, INK)
        oval(x - 3, -15, x + 3, -8, TEAL)
        oval(x - 3, -14, x, -9, ICE)
        dot(x - 1, -13, INK)
        line(SEA, x, -11, x + 2, -12)
        dot(x + 5, -8 + v, ICE)
    elif kind == 11:
        y = -20 + max(v, 0)
        rect(-5, y, 6, y + 7, INK)
        rect(-3, y - 2, 1, y, INK)
        rect(-4, y + 1, 5, y + 3, STEEL)
        oval(-2, y, 4, y + 6, BLUE)
        oval(-1, y + 1, 3, y + 5, INK)
        dot(2, y + 2, ICE)
        if f in (2, 3, 4):
            glint(5, y - 1, MILK)
    elif kind in (12, 18):
        if kind == 12:
            line(INK, 4, -12, 8, -32, w=2)
            line(GOLD, 4, -12, 8, -32)
            poly(DARK, 8, -31, 20, -29 + u, 16, -25 + v, 18, -22 + v, 7, -24)
            poly(RED, 8, -31, 20, -29 + u, 15, -25 + v, 7, -26)
            line(GOLD, 8, -29, 14, -28 + u, 17, -28 + u)
            glint(10, -28, MILK)
        else:
            x, y = 14 + u, -35 + v
            line(MILK, 4, -16, 11, -23, x, y)
            line(GOLD, x, y + 5, x + u, y + 10, x + 4, y + 14 + v)
            poly(INK, x, y - 7, x + 6, y, x, y + 8, x - 6, y)
            poly(GOLD, x, y - 6, x + 5, y, x, y + 7, x - 5, y)
            poly(RED, x, y - 6, x + 5, y, x, y + 1, x - 5, y)
            line(MILK, x, y - 6, x, y + 6)
            dot(x + u, y + 10, RED)
    elif kind == 13:
        line(INK, 6, -16, 11 + u, -27, w=2)
        line(STEEL, 6, -16, 11 + u, -27)
        rect(-4, -19, 8, -11, INK)
        rect(-3, -18, 7, -12, BLUE)
        rect(-2, -17, 2, -13, INK)
        for i in range(3):
            line(STEEL, -2, -17 + i * 2, 2, -17 + i * 2)
        rect(4, -17, 6, -16, SEA)
        dot(5, -14, RED)
        if f < 6:
            line(ICE, 13 + u, -26, 14 + u, -28)
    elif kind == 15:
        oval(1, -19, 8, -12, INK)
        oval(2, -18, 7, -13, GOLD)
        oval(3, -17, 6, -14, INK2)
        for i in range(3):
            x = 2 + 2 * i + u
            line(INK, 4, -13, x, -8 + i, w=3)
            line([GOLD, ICE, ROSE][i], 4, -13, x, -8 + i)
            dot(x + 1, -9 + i, MILK)
        if f in (2, 3):
            glint(7, -17, GOLD)
    elif kind == 16:
        line(INK, -4, -12, 15, -23 + v, w=5)
        line(RUST, -4, -12, 15, -23 + v, w=3)
        oval(-9, -19, 2, -8, INK)
        oval(-8, -18, 1, -9, RED)
        oval(-3, -20, 5, -11, INK)
        oval(-3, -19, 4, -12, ROSE)
        oval(-2, -17, 2, -13, INK)
        line(MILK, -5, -13, 15, -23 + v)
        line(GOLD, -6, -15 + u, -2, -12 + u, w=2)
        dot(15, -24 + v, ICE)
    elif kind == 17:
        x = 9 + u
        y = -11 + round(cos(a) * 7)
        line(MILK, 5, -16, x, y)
        oval(x - 3, y - 3, x + 3, y + 3, INK)
        oval(x - 2, y - 2, x + 2, y + 2, RED)
        line(GOLD, x - u, y - v, x + u, y + v)
        dot(x, y, ICE)
    elif kind == 19:
        rect(-4, -20, 5, -11, INK)
        rect(-3, -19, 4, -12, TEAL)
        rect(-2, -21, 3, -20, RUST)
        line(ICE, -3, -18, -3, -14)
        glint(1 + u, -16 + v, GOLD)
        dot(1 - u, -15 - v, MILK)
        dot(7 + u, -21 + v, GOLD)
    elif kind == 22:
        poly(INK, 1, -13, 4, -25, 9 + u, -25, 14 + u, -22, 16 + u, -18, 14 + u, -15)
        poly(RED, 2, -14, 5, -24, 9 + u, -24, 13 + u, -22, 15 + u, -18, 14 + u, -16)
        for x, y in [(5, -24), (9 + u, -24), (13 + u, -22), (15 + u, -18)]:
            line(GOLD, 2, -14, x, y)
        dot(2, -14, MILK)
    else:
        # Profile stripes, a lifted rim and droplets falling independently.
        low, mid, high = CANOPIES[kind - 24]
        k = round(sin(a))
        rect(-1, -45, 0, -41, INK)
        dot(-1, -44, high)
        poly(
            INK,
            -18,
            -32 + k,
            -14,
            -38 + k,
            -7,
            -42,
            0,
            -43,
            7,
            -42,
            14,
            -38 - k,
            18,
            -32 - k,
            18,
            -30 - k,
            10,
            -31,
            5,
            -30,
            0,
            -31,
            -5,
            -30,
            -10,
            -31,
            -18,
            -30 + k,
        )
        poly(
            low,
            -17,
            -32 + k,
            -13,
            -37 + k,
            -7,
            -41,
            0,
            -42,
            7,
            -41,
            13,
            -37 - k,
            17,
            -32 - k,
            10,
            -32,
            5,
            -31,
            -5,
            -31,
            -10,
            -32,
        )
        poly(mid, -16, -34 + k, -10, -39, 0, -42, 9, -39, 14, -35 - k, 7, -33, -11, -33)
        poly(high, -9, -37, -5, -40, 0, -42, -2, -40, -5, -37)
        line(low, -8, -32, -6, -38, -1, -42)
        line(low, 8, -32, 6, -38, 0, -42)
        for x in range(-15, 16, 5):
            dot(x, -33 - round(x * k / 16), high)
        for i in (-1, 1):
            q = (f + 5 * i + 12) % 12
            line(ICE, 17 * i, -30 + q - i * k, 17 * i, -29 + q - i * k)
    return out


def build():
    atlas = Image.new("RGBA", (12 * 48, 32 * 48))
    for kind in range(32):
        stamps = []
        for f in range(12):
            im = frame(kind, f)
            assert im.getbbox(), (kind, f)
            stamps.append(im.tobytes())
            atlas.paste(im, (f * 48, kind * 48))
        assert len(set(stamps)) > 1, kind
    atlas.save("art/cast.png", optimize=True)


if __name__ == "__main__":
    build()
