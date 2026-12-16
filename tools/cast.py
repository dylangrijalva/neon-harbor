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

    def stamp(x, y, colors, rows):
        for j, row in enumerate(rows):
            for k, c in enumerate(row):
                if c != ".":
                    dot(x + k, y + j, colors[int(c)])

    # Sway, height and the brief high point of a gesture are offset. Hard
    # edges move in whole pixels even on a prop resting in a stationary hand.
    arc = round(2 * sin(a - 0.55))
    dip = round(cos(a + 0.6))
    if kind == 0:
        # Collapsible paper lamp. The tassel lags behind its wire bail.
        x, y = 7 + u, -13 + dip
        line(INK, 3, -15, x - 1, y - 8, x + 4, y - 3)
        line(GOLD, x, y + 4, x + arc, y + 9)
        rect(x - 3, y - 6, x + 3, y + 5, INK)
        oval(x - 5, y - 5, x + 5, y + 4, INK)
        oval(x - 4, y - 4, x + 4, y + 3, DARK)
        oval(x - 3, y - 4, x + 2, y + 3, RED)
        rect(x - 1, y - 4, x + 1, y + 3, ROSE)
        for j in (-3, 0, 2):
            line(RUST, x - 3, y + j, x + 3, y + j)
        line(GOLD, x - 2, y - 6, x + 2, y - 6)
        line(GOLD, x - 2, y + 4, x + 2, y + 4)
        glint(x - 1, y - 1, MILK if v > 0 else GOLD)
        line(RED, x + arc - 1, y + 8, x + arc + 1, y + 8)
        dot(x + arc, y + 9, GOLD)
    elif kind in (1, 14):
        y = -15 + dip
        line(INK, -7, y + 1, -5, y - 5, 4, y - 5, 7, y + 1, w=2)
        line(RUST, -7, y, -5, y - 5, 4, y - 5, 7, y)
        for j in range(3):
            x = j * 5 - 5
            b = y - (3 if j == 1 else 1) - int(f in (3 + j, 4 + j))
            if kind == 14:
                line(INK, x - 1, y + 1, x + 1, b - 5, w=5)
                line(GOLD, x - 1, y, x + 1, b - 4, w=3)
                for k in (0, 2):
                    line(MILK, x - 1, b - k, x + 1, b - k - 1)
            else:
                col = (RED, GOLD, ROSE)[j]
                oval(x - 3, b - 3, x + 3, b + 3, INK)
                oval(x - 2, b - 2, x + 2, b + 2, col)
                dot(x - 1, b - 1, MILK)
                line(LEAF, x, b - 3, x + 2, b - 4)
                dot(x + 1, b - 3, TEAL)
        poly(INK, -9, y, 9, y, 6, y + 6, -6, y + 6)
        rect(-5, y + 1, 5, y + 4, RUST)
        line(GOLD, -7, y + 1, 7, y + 1)
        line(ROSE, -5, y + 4, 5, y + 4)
        for x in range(-5, 6, 3):
            line(GOLD, x, y + 2, x + 1, y + 3)
        if kind == 14:
            steam(2, y - 7)
        elif f in (3, 4, 5):
            glint(6, y - 4, MILK)
    elif kind == 2:
        # Flat at takeoff and landing, edge on near the apex of the toss.
        h = round(11 * sin(pi * f / 12))
        x = 10 + u
        y = -16 - h
        b = round(2 * abs(cos(a / 2)))
        oval(x - 5, y - b - 1, x + 5, y + b, INK)
        oval(x - 4, y - b, x + 4, y + b, RUST)
        line(GOLD, x - 3, y - b, x + 3, y - b, w=1 + (b > 0))
        dot(x - 2, y - b, MILK)
        line(INK, 0, -16, 9, -13, w=4)
        line(RUST, 0, -16, 9, -13, w=2)
        line(GOLD, 1, -16, 5, -15)
        poly(INK, 3, -16, 18, -16, 15, -11, 7, -11)
        line(STEEL, 5, -15, 16, -15)
        line(BLUE, 7, -14, 15, -14, 14, -13, 8, -13)
        dot(8, -13, ICE)
        if f in (4, 5, 6):
            glint(16, y + 3, GOLD)
    elif kind in (3, 23):
        x = u // 2
        y = -18 + dip
        poly(INK, -7, y - 2, 6, y - 3, 7, y + 5, -6, y + 6)
        poly(MILK, -6, y - 1, 5, y - 2, 6, y + 4, -5, y + 5)
        if kind == 3:
            line(RUST, -6, y - 1, x, y + 2, 5, y - 2)
            line(RUST, -5, y + 4, -2, y + 2)
            rect(3, y - 1, 4, y, BLUE)
            rect(x - 1, y + 1, x + 1, y + 3, DARK)
            dot(x, y + 1, RED)
        else:
            line(BLUE, -5, y, 5, y - 1, w=2)
            rect(-4, y + 2, -1, y + 3, RED)
            for z in (1, 3):
                line(STEEL, 1, y + z, 4 + x, y + z)
            line(ICE, 5 + x, y - 1, 6 + x, y + 4)
    elif kind == 4:
        for j in range(5):
            x = 3 + j * 2 + u
            y = -19 - (1, 4, 2, 5, 0)[j] + dip
            line(TEAL, 3, -11, x, y, w=2)
            line(LEAF, 4, -13, x + 1, y + 3)
            c = (RED, LILAC, MILK, GOLD, RED)[j]
            stamp(
                x - 2,
                y - 2,
                [INK, c, GOLD, MILK],
                [".11..", "11311", ".121.", "11.11", "..1.."],
            )
        poly(INK, -1, -14, 3, -19, 11, -16, 3, -9)
        poly(MILK, 0, -14, 3, -18, 9, -16, 3, -11)
        line(RED, 1, -14, 5, -12)
        dot(3, -13, GOLD)
        if f < 10:
            line(LILAC, 12 + arc, -21 + f, 13 + arc, -20 + f)
    elif kind in (5, 20, 21):
        x, y = 11 + u * 2, -22 + v
        line(INK, 2, -13, x, y, w=4)
        line((STEEL, GOLD, RED)[(5, 20, 21).index(kind)], 2, -13, x, y, w=2)
        line(RUST, 1, -12, 5, -16, w=2)
        dot(3, -14, GOLD)
        if kind == 5:
            oval(x - 4, y - 4, x + 4, y + 4, INK)
            oval(x - 3, y - 3, x + 3, y + 3, STEEL)
            line((0, 0, 0, 0), x, y, x + 4, y - 4, w=3)
            line(ICE, x - 2, y - 1, x - 2, y - 2, x, y - 3)
            line(BLUE, x, y + 2, x + 2, y + 1)
        if kind == 20:
            poly(INK, x - 3, y - 1, x + 3, y - 8, x + 4, y + 1, x, y + 3)
            poly(RED, x - 2, y - 1, x + 2, y - 6, x + 3, y, x, y + 2)
            line(MILK, x - 2, y - 1, x + 1, y + 1)
            line(GOLD, x + 1, y - 4, x + 2, y - 5)
            if f < 8:
                line(ROSE, x + 4, y + f // 2, x + 4, y + 1 + f // 2)
        if kind == 21:
            line(MILK, 7 + u, -18 + v // 2, x, y)
            rect(x - 1, y - 2, x + 1, y, GOLD)
            if f < 4 or f > 8:
                glint(x, y - 2, MILK)
    elif kind == 6:
        # Each folded vane has a lighter turned edge.
        line(INK, 3, -12, 12, -24, w=3)
        line(GOLD, 3, -12, 12, -24)
        for i, c in enumerate((RED, SEA, MILK, GOLD)):
            angle = a + i * pi / 2
            x = round(cos(angle) * 8)
            y = round(sin(angle) * 8)
            p = 12 + (x - y) // 2
            q = -24 + (x + y) // 2
            poly(INK, 12, -24, 12 + x, -24 + y, p, q)
            poly(c, 12, -24, 12 + x, -24 + y, p - 1, q)
            line((ROSE, ICE, GOLD, MILK)[i], 12 + x, -24 + y, p, q)
        oval(10, -26, 14, -22, INK)
        oval(11, -25, 13, -23, GOLD)
        dot(12, -24, MILK)
    elif kind == 7:
        x = 9 + 3 * u
        line(INK, 0, -20, x, -5, w=3)
        line(GOLD, 0, -20, x, -5)
        poly(INK, x - 3, -9, x + 2, -9, x + 6, -1, x - 4, -1)
        poly(RUST, x - 2, -8, x + 1, -8, x + 5, -2, x - 3, -2)
        for k in (-2, 0, 2):
            line(GOLD, x + k // 2, -6, x + k + 1, -2)
        line(RED, x - 2, -7, x + 2, -7)
        dot(x, -8, MILK)
        if f < 7:
            dot(x + 7, -2 - f // 2, MILK)
            dot(x + 5, -3 - f // 2, GOLD)
            dot(x + 4, -3 - f // 3, ROSE)
    elif kind == 8:
        y = -19 + v
        oval(3, y, 9, y + 6, INK)
        oval(4, y + 1, 8, y + 5, MILK)
        oval(5, y + 2, 7, y + 4, BLUE)
        poly(INK, -5, y, 6, y, 5, y + 7, -3, y + 7)
        rect(-3, y + 1, 4, y + 5, MILK)
        oval(-5, y - 2, 6, y + 2, INK)
        oval(-4, y - 1, 5, y + 1, RUST)
        line(GOLD, -2, y - 1, 2, y - 1)
        line(TEAL, -3, y + 4, 4, y + 4)
        line(ICE, -2, y + 5, 3, y + 5)
        steam(1, y - 3)
    elif kind == 9:
        y = -18 + dip
        poly(INK, -8, y - 2, 0, y, 8, y - 2, 8, y + 6, 0, y + 8, -8, y + 6)
        poly(DARK, -7, y - 1, 0, y + 1, 7, y - 1, 7, y + 5, 0, y + 7, -7, y + 5)
        line(GOLD, 0, y + 1, 0, y + 6)
        line(MILK, -7, y - 2, 0, y, 7, y - 2)
        if f < 9:
            x = round(cos(f * pi / 8) * 6)
            poly(MILK, 0, y, x, y - 3, x, y + 2, 0, y + 4)
            line(ICE, x, y - 3, x, y + 2)
        line(GOLD, 2, y + 3, 5, y + 2)
        line(RUST, -6, y + 3, -3, y + 4)
    elif kind == 10:
        x = 7 + u
        y = -12 + dip
        line(INK, 3, -17, x, y - 3)
        poly(INK, x, y + 1, x + 5, y + 7, x - 5, y + 7)
        poly(TEAL, x, y + 2, x + 3, y + 6, x - 3, y + 6)
        oval(x - 4, y - 5, x + 4, y + 5, INK)
        oval(x - 3, y - 4, x + 3, y + 4, TEAL)
        oval(x - 3, y - 3, x + 1, y + 2, ICE)
        dot(x - 1, y - 2, INK)
        line(SEA, x, y + 1, x + 3, y)
        line(BLUE, x - 1, y + 2, x + 1, y + 3)
        dot(x + 6, y + 4 + v, ICE)
    elif kind == 11:
        y = -20 + max(v, 0)
        stamp(
            -6,
            y - 2,
            [INK, BLUE, STEEL, ICE, RUST, MILK],
            [
                "..00000.......",
                "..03330.......",
                "00000000000000",
                "02322222222520",
                "02222000002220",
                "01110233320110",
                "01410230320110",
                "01110200320110",
                "01111022201110",
                "00000000000000",
            ],
        )
        dot(1 + dip, y + 3, ICE)
        if f in (2, 3, 4):
            glint(5, y - 1, MILK)
    elif kind == 12:
        line(INK, 4, -12, 9, -34, w=2)
        line(GOLD, 4, -12, 9, -34)
        oval(8, -35, 10, -33, INK)
        dot(9, -34, MILK)
        poly(DARK, 9, -32, 21, -29 + u, 17, -25 + v, 20, -21 + v, 7, -23)
        poly(RED, 9, -32, 20, -29 + u, 15, -25 + v, 8, -26)
        line(GOLD, 10, -30, 14, -29 + u, 18, -29 + u)
        line(ROSE, 9, -25, 16, -24 + v)
        glint(12, -28, MILK)
    elif kind == 13:
        line(INK, 6, -16, 12 + u, -28, w=2)
        line(STEEL, 6, -16, 12 + u, -28)
        rect(-5, -19, 9, -10, INK)
        rect(-4, -18, 8, -11, BLUE)
        rect(-3, -17, 2, -12, INK)
        for k in range(3):
            line(STEEL, -3, -17 + k * 2, 2, -17 + k * 2)
        rect(4, -17, 7, -15, TEAL)
        line(SEA, 4, -16, 6, -16)
        dot(5, -13, RED)
        dot(7, -13, GOLD)
        dot(12 + u, -28, ICE)
        if f < 6:
            line(ICE, 14 + u, -26, 15 + u, -28)
            dot(17 + u, -29, STEEL)
    elif kind == 15:
        oval(0, -20, 8, -12, INK)
        oval(1, -19, 7, -13, GOLD)
        oval(2, -18, 6, -14, INK2)
        for j in range(3):
            x = 1 + 3 * j + u
            y = -7 + j + dip
            line(INK, 4, -13, x, y, w=3)
            line((GOLD, ICE, ROSE)[j], 4, -13, x, y)
            line((GOLD, ICE, ROSE)[j], x, y, x + 2, y - 1)
            dot(x + 1, y - 1, MILK)
        if f in (2, 3):
            glint(7, -17, GOLD)
    elif kind == 16:
        line(INK, -4, -12, 16, -23 + v, w=5)
        line(RUST, -4, -12, 16, -23 + v, w=3)
        oval(-10, -19, 2, -7, INK)
        oval(-9, -18, 1, -8, DARK)
        oval(-4, -21, 6, -11, INK)
        oval(-3, -20, 5, -12, ROSE)
        oval(-6, -18, 2, -10, RED)
        oval(-3, -18, 2, -13, INK)
        line(GOLD, -8, -15, -7, -12, -6, -12)
        line(MILK, -6, -12, 16, -23 + v)
        line(RUST, -7, -16 + u, -3, -12 + u, w=2)
        line(GOLD, -6, -15 + u, -2, -12 + u, w=2)
        for x in (14, 16):
            dot(x, -24 + v, ICE)
            dot(x + 1, -21 + v, GOLD)
    elif kind == 17:
        x = 10 + u
        y = -11 + round(cos(a) * 7)
        line(MILK, 5, -16, x, y)
        oval(x - 4, y - 3, x + 4, y + 3, INK)
        oval(x - 3, y - 2, x + 3, y + 2, RED)
        line(GOLD, x - u, y - v, x + u, y + v)
        line(ROSE, x - 2, y - 1, x, y - 2)
        dot(x, y, ICE)
    elif kind == 18:
        x = 14 + u
        y = -35 + v
        line(MILK, 4, -16, 10, -23, x, y)
        line(GOLD, x, y + 5, x + u, y + 10, x + 4, y + 14 + arc)
        poly(INK, x, y - 7, x + 7, y, x, y + 9, x - 7, y)
        poly(GOLD, x, y - 6, x + 6, y, x, y + 8, x - 6, y)
        poly(RED, x, y - 6, x + 6, y, x, y + 1, x - 6, y)
        line(MILK, x, y - 6, x, y + 7)
        line(RUST, x - 5, y, x + 5, y)
        line(RED, x + u - 1, y + 10, x + u + 1, y + 10)
        dot(x + 3, y + 13 + arc, ICE)
    elif kind == 19:
        stamp(
            -5,
            -22,
            [INK, TEAL, STEEL, ICE, RUST, BLUE],
            [
                "..0000000..",
                "..0444440..",
                ".000000000.",
                "03222222220",
                "03111111150",
                "03111111150",
                "03111111150",
                "03111111150",
                "02111111150",
                "05222222250",
                ".000000000.",
            ],
        )
        glint(u, -16 + v, GOLD)
        dot(2 - u, -15 - v, MILK)
        dot(8 + u, -21 + v, GOLD)
    elif kind == 22:
        poly(INK, 1, -13, 3, -25, 9 + u, -26, 14 + u, -23, 17 + u, -18, 14 + u, -14)
        poly(RED, 2, -14, 4, -24, 9 + u, -25, 13 + u, -22, 16 + u, -18, 14 + u, -15)
        for x, y in ((4, -24), (9 + u, -25), (13 + u, -22), (16 + u, -18)):
            line(GOLD, 2, -14, x, y)
            dot(x - 1, y + 1, MILK)
        line(DARK, 2, -14, 6, -22)
        dot(2, -14, MILK)
    else:
        low, mid, high = CANOPIES[kind - 24]
        tilt = round(sin(a))
        # Four individually edged gores, alternating piping and a lowered
        # front scallop. Adjacent ribs share the same swinging outer rim.
        rect(-1, -45, 0, -41, INK)
        dot(-1, -44, high)
        poly(
            INK,
            -19,
            -31 + tilt,
            -15,
            -37 + tilt,
            -8,
            -41,
            0,
            -43,
            8,
            -41,
            15,
            -37 - tilt,
            19,
            -31 - tilt,
            18,
            -29 - tilt,
            12,
            -30,
            6,
            -29,
            0,
            -30,
            -6,
            -29,
            -12,
            -30,
            -18,
            -29 + tilt,
        )
        poly(
            low,
            -18,
            -31 + tilt,
            -14,
            -37 + tilt,
            -7,
            -40,
            0,
            -42,
            7,
            -40,
            14,
            -37 - tilt,
            18,
            -31 - tilt,
            12,
            -31,
            6,
            -30,
            0,
            -31,
            -6,
            -30,
            -12,
            -31,
        )
        poly(
            mid,
            -15,
            -33 + tilt,
            -10,
            -38,
            -2,
            -41,
            4,
            -40,
            12,
            -37 - tilt,
            15,
            -33 - tilt,
            7,
            -32,
            -6,
            -32,
        )
        poly(high, -11, -35, -7, -39, -1, -41, -4, -38, -6, -35)
        for sign in (-1, 1):
            line(low, sign * 11, -31, sign * 8, -37, sign * 2, -41)
            line(high, sign * 15, -34 - sign * tilt, sign * 12, -36 - sign * tilt)
            line(
                INK, sign * 17, -31 - sign * tilt, sign * 11, -32, sign * 6, -31, 0, -32
            )
            if kind % 2:
                line(high, sign * 10, -33, sign * 6, -34, sign * 2, -33)
            else:
                dot(sign * 8, -34, high)
                dot(sign * 4, -33, high)
            t = (f + 5 * sign + 12) % 12
            line(
                ICE, 18 * sign, -30 + t - sign * tilt, 18 * sign, -29 + t - sign * tilt
            )
        dot(-2, -41, MILK)
        line(high, 0, -40, 0, -34)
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
