"""Build the layered 32×40 sprite sheets for the Harbor residents.
Run from the project root with Pillow. Coordinates are measured up from the feet.
Each group is organized by costume, motion frame and five right-facing views.
Left-facing art is reflected in GML. All palettes go from umbra to rim light.
"""

from PIL import Image, ImageDraw

INK = "#2b2549"
CREAM = "#fff6cb"
GOLD = "#fec367"
PINK = "#f98765"


def ramps(data):
    return [
        [INK, *("#" + c for c in line.split())] for line in data.splitlines() if line
    ]


SKIN = ramps("""
aa5956 f98765 fcbb93 ffd4a7 fff6cb
974261 bb6b50 db995f fec367 ffe98d
774a45 aa5956 bb6b50 fca055 fec367
573452 774a45 aa5956 db795e e0b566
3f2b36 573452 774a45 b9624f db795e
974261 df6164 f98765 fcbb93 ffd4a7""")
HAIR = ramps("""
2b2549 3f2f53 4f4770 776066 ba9ead
573452 a3453b cd4b35 ff864b fec367
774a45 bb6b50 fca055 f6d86a fefb9a
3f2f53 694f6a 916f80 c0baaa ffe2ff
1d3738 235755 308089 44a091 86e3b6
573452 974261 df6164 f67d8c fcbb93""")
IRIS = ["#694f6a", "#5a9eb5", "#6dafa3", "#c38025", "#b371af", "#df6164"]
CLOTH = ramps("""
6a2631 cd4b35 ff864b fec367 ffe98d
2d4463 235755 308089 6dafa3 86e3b6
822c45 a3453b cd4b35 ff6a59 fcbb93
3f2f53 633c73 905fa1 a89eda ffc1f8
694f6a a68075 c0baaa ffd4a7 fffadc
2b2549 3f2f53 4f5a70 5f8697 a2c1d5
774a45 b9624f fca055 fec367 fefb9a
822c45 a3453b df6164 f98765 ffe98d
2b2549 435058 517b8b 5a9eb5 a7d7b1
3f2f53 694f6a a9784d db995f ffd4a7
38275d 633c73 834a81 b371af f89ba5""")
PANTS = ramps("""
2b2549 2d4463 4f5a70 517b8b 6dafa3
3f2f53 774a45 aa5956 c28952 fec367
2b2549 3f2f53 633c73 834a81 b08795
2f4b35 436253 5d7869 909e7b c8c38b
573452 776066 b08795 c8c38b fff6cb
2b2549 2b2549 3f2f53 4f4770 776066""")


# Tiny pixel drawing vocabulary. The exclusive right/bottom convention isn't
# used here: pixel spans include both endpoints.
def box(x, y, r, b, c):
    pen.rectangle((x + 16, y + 40, r + 16, b + 40), c)


def dot(x, y, c):
    pen.point((x + 16, y + 40), c)


def line(c, *xy, w=1):
    pen.line([(x + 16, y + 40) for x, y in zip(xy[::2], xy[1::2])], fill=c, width=w)


def poly(c, *xy):
    pen.polygon([(x + 16, y + 40) for x, y in zip(xy[::2], xy[1::2])], fill=c)


def oval(x, y, r, b, c):
    pen.ellipse((x + 16, y + 40, r + 16, b + 40), c)


def clear(x, y, r, b):
    box(x, y, r, b, (0, 0, 0, 0))


def stamp(x, y, colors, rows):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                dot(x + i, y + j, colors[int(c, 16)])


def face(d, h):
    # Six skin tones, warm shadow under the fringe and a luminous near cheek.
    p = SKIN[h]
    stamp(
        -8,
        -32,
        p,
        [
            "....00000000....",
            "..001111111100..",
            ".01222222222210.",
            ".01222333332210.",
            "0122333333332210",
            "0123333333333210",
            "0123344444443310",
            "0123344444444310",
            "0123334444444310",
            ".01233344444320.",
            "..012333333320..",
            "...0122222220...",
            "....00111100....",
            "......0000......",
        ],
    )
    if d < 3:
        c = [0, 2, 5][d]
        if d < 2:
            box(-5 + c, -23, -4 + c, -23, p[2])
            box(3 + c, -23, 4 + c, -23, p[2])
            dot(c, -23, p[5])
        else:
            dot(7, -24, p[4])
            dot(8, -24, p[0])
            dot(7, -23, p[0])
        line(p[1], c - 1, -22, c, -22)
    if d in (1, 2, 3):
        q = [0, -6, -2, -1][d]
        stamp(q - 1, -26, p, [".00.", "0330", "0412", "0232", ".11."])


def eyes(d, h, state):
    if d > 2:
        return
    for x in [[-4, 3], [-2, 5], [4]][d]:
        if state == 0:
            box(x, -26, x + 1, -24, INK)
            dot(x + 1, -24, IRIS[h])
            dot(x, -26, CREAM)
            if h == 3:
                dot(x - 1, -26, INK)
            if h == 4:
                line(INK, x, -27, x + 1, -27)
            if h == 5:
                dot(x + 2, -26, INK)
        elif state == 1:
            line(INK, x - 1, -24, x + 1, -24)
            dot(x + 2, -25, INK)
        else:
            line(INK, x - 1, -24, x, -25, x + 1, -25, x + 2, -24)
    if state == 2:
        x = [0, 2, 5][d]
        box(x - 1, -22, x + 1, -21, INK)
        dot(x, -21, PINK)


def hair(d, style, tone, sway, back):
    p = HAIR[tone]
    r = [0, 1, 2, 1, 0][d]
    if back:
        if style == 1:  # Long river braids
            for s in (-1, 1):
                x = s * 6 - r
                for j in range(4):
                    q = x + s * (j % 2 + sway * (j > 1))
                    y = -24 + j * 3
                    oval(q - 2, y - 1, q + 2, y + 4, INK)
                    oval(q - 1, y, q + 1, y + 3, p[2])
                    line(p[3], q - 1, y + 2, q + 1, y + 1)
                box(q - 1, y + 2, q + 1, y + 3, PINK)
                dot(q + 1, y + 2, GOLD)
        elif style == 3:  # Tied high ponytail and hanging wisp
            x = -4 - r * 2
            oval(x - 4, -38, x + 5, -29, INK)
            oval(x - 3, -37, x + 4, -30, p[3])
            line(p[5], x - 2, -35, x, -36, x + 1, -36)
            line(p[2], x - 2, -34, x - 1, -33, x + 3, -33)
            oval(x - 5, -35, x + 1, -24, INK)
            oval(x - 4, -34, x, -25, p[2])
            line(p[4], x - 4, -31, x - 3, -33, x - 1, -33)
            line(INK, x - 3, -27, x - 3 - sway, -23, x - 5 - sway, -21)
            line(p[3], x - 2, -27, x - 2 - sway, -23, x - 4 - sway, -21)
        elif style == 4:  # Bell-shaped bob
            oval(-9 - r, -34, 8 - r, -17, INK)
            oval(-8 - r, -33, 7 - r, -18, p[2])
            box(-9 - r, -24, -6 - r, -19, p[1])
            line(p[3], -7 - r, -24, -7 - r, -19, -5 - r, -19)
        elif style == 5:
            oval(-10, -31, 9, -19, INK)
            oval(-9, -30, 8, -20, p[1])
        return
    # The crown, shaded from underneath. A second fill wraps around the nape.
    if d >= 3:
        oval(-8, -33, 7, -20, INK)
        oval(-7, -32, 6, -21, p[2])
        line(p[1], -6, -24, -4, -22, 2, -22, 4, -23, w=2)
        line(p[3], -5, -27, -4, -25, -2, -25)
        if d == 3:
            clear(6, -25, 7, -23)
    stamp(
        -9,
        -35,
        p,
        [
            "......000000......",
            "....0033433300....",
            "...033333233330...",
            "..03433333333330..",
            ".0343333333333330.",
            ".0233333333333330.",
            "012233333333333320",
            "012222222222222210",
            ".0111111111111110.",
        ],
    )
    # Fringe tips break the circular head outline, with one strong highlight.
    if style == 0:
        stamp(
            -8 + r,
            -37 - sway,
            p,
            [
                ".....00...0.....",
                "..0.0330030.....",
                "..033333330.....",
                ".0233333333330..",
                ".03333333333330.",
                ".23444333344330.",
                "1235534433343330",
                "1223333333333230",
                "0122332233322210",
                ".01232112321010.",
                ".01210.0120..0..",
                ".010....10......",
            ],
        )
    if style == 1:
        oval(-8, -34, 6, -27, p[3])
        line(p[4], -7, -29, -4, -32, -2, -32, 0, -30)
        line(p[5], -6, -30, -4, -31)
        line(p[4], 2, -31, 5, -30)
        for i in range(3):
            line(p[1], i * 3 - 5 + r, -28, i * 3 - 6 + r, -27)
        if d < 3:
            box(-8 + r, -30, -6 + r, -27, PINK)
            box(-7 + r, -30, -6 + r, -29, GOLD)
    if style == 2:
        # Lightweight undercut with a contrasting central crest.
        box(-7, -29, -2 + r, -27, p[1])
        line(p[2], -6, -29, -3 + r, -29)
        stamp(
            -6 + r,
            -37 - sway,
            p,
            [
                "..0.....00...",
                ".0300.0030...",
                ".033303330.0.",
                "0233333333030",
                "0244444333330",
                "0235534433430",
                "0123333333320",
                "012222332210.",
                ".011112210...",
            ],
        )
    if style == 3:
        line(PINK, -8, -33, -5, -34, -2, -34)
        line(p[2], -6, -29, -2, -31, 0, -33)
        line(p[4], -7, -30, -4, -32, -3, -32)
        line(p[5], -6, -30, -5, -31)
        line(p[4], 2, -32, 4, -30, 6, -30)
        line(p[1], 1 + r, -30, 4 + r, -28, 6 + r, -28)
        line(p[2], 2 + r, -30, 5 + r, -28)
    if style == 4:
        box(-7, -31, 6, -28, p[3])
        line(p[4], -6, -30, -5, -31, 4, -31)
        box(-5, -31, -3, -30, p[5])
        dot(-1, -31, p[5])
        dot(3, -30, p[4])
        for i in range(3):
            dot(-3 + i * 3 + r, -27, p[2])
        line(INK, -8, -28, -8, -23, -7 - sway, -20)
        box(-7, -28, -6, -22, p[2])
        line(p[4], -7, -27, -7, -25)
    if style == 5:
        for x, y in [
            (-7, -28),
            (-6, -31),
            (-3, -33),
            (1, -34 - sway),
            (5, -32),
            (7, -30),
            (-3, -30),
            (1, -30),
            (4, -30),
        ]:
            oval(x - 3, y - 3, x + 3, y + 3, INK)
            oval(x - 2, y - 2, x + 2, y + 2, p[3])
            line(p[4], x - 2, y, x - 1, y - 1, x, y - 1)
            line(p[2], x - 1, y + 2, x + 1, y + 2, x + 2, y + 1)
    if d == 0 or d == 4:
        for x in (-8, 6):
            box(x, -28, x + 1, -25, p[2])
            dot(x, -24, INK)
    if d in (1, 2, 3):
        x = -7 + (1 if d == 1 else 4)
        line(INK, -8, -28, -8, -23, x, -21)
        poly(p[2], -7, -28, x + 1, -28, x, -25, x - 1, -24, x, -22, -6, -23)
        line(p[3], -7, -29, -6, -27, x - 1, -27)
        dot(x + 2, -27, p[1])
    if d > 2 and style == 1:
        for x in (-6, 4):
            oval(x - 2, -26, x + 2, -21, p[1])
            line(p[3], x - 1, -25, x + 1, -23)
            line(PINK, x - 1, -22, x + 1, -22)


def hat(d, h):
    dx = [0, 2, 4, 2, 0][d]
    if h == 1:  # Courier's peak
        p = CLOTH[2]
        oval(-9, -37, 8, -28, INK)
        oval(-8, -36, 7, -29, p[2])
        box(-7, -33, 6, -30, p[3])
        line(p[4], -7, -33, -5, -35, -1, -35)
        line(p[5], -5, -35, -3, -35)
        if d < 3:
            box(-7 + dx, -30, 7 + dx, -28, INK)
            box(-6 + dx, -30, 6 + dx, -29, p[1])
            box(dx, -34, dx + 2, -32, CREAM)
            dot(dx + 2, -32, GOLD)
        else:
            box(dx - 2, -31, dx + 2, -30, INK)
    if h == 2:  # Slouchy wool cap
        p = CLOTH[1]
        oval(-9, -38, 8, -28, INK)
        oval(-8, -37, 7, -29, p[3])
        line(p[4], -7, -34, -5, -36, -1, -36)
        dot(-4, -36, p[5])
        box(-9, -33, 8, -29, INK)
        box(-8, -32, 7, -30, p[2])
        for x in range(-7, 7, 3):
            line(p[4], x, -32, x, -31)
        box(-4 + dx, -32, -2 + dx, -30, CREAM)
        dot(-3 + dx, -31, PINK)
    if h == 3:  # Bamboo rain brim
        poly(
            INK, -14, -30, -2, -38, 2, -38, 13, -30, 13, -29, 8, -28, -9, -28, -14, -29
        )
        poly("#cd4b35", -13, -30, -1, -37, 1, -37, 12, -30, 6, -29, -6, -29)
        poly("#d99323", -10, -30, -1, -37, 1, -37, 6, -30)
        line(GOLD, -9, -31, -1, -36, -4, -31)
        line(CREAM, -12, -30, -2, -30)
        line(PINK, -4, -34, 4, -34)
    if h == 4:  # Metal tiara
        stamp(
            -8,
            -37,
            [INK, "#b9624f", GOLD, CREAM, "#df6164"],
            [
                ".......00.......",
                ".0....0330....0.",
                ".300.032230.003.",
                ".02333244233320.",
                "..022224422220..",
                "..011222222110..",
                "...0011111100...",
            ],
        )
    if h == 5:  # Copper cap
        stamp(
            -10,
            -37,
            [INK, "#3f2b36", "#a3453b", "#fca055", GOLD, CREAM],
            [
                ".....0000000000.....",
                "..0002222222222000..",
                ".022333333222222220.",
                ".023332222222222220.",
                "..0222111111111120..",
                "...01111111111110...",
                "...04444444444440...",
                "...00000000000000...",
            ],
        )
        if d <= 2:
            box(-5 + dx, -30, 6 + dx, -28, INK)
            line("#3f2f53", -4 + dx, -30, 5 + dx, -30)
            oval(-2 + dx, -35, 2 + dx, -31, GOLD)
            dot(dx, -34, CREAM)
            dot(dx, -33, PINK)


def accessory(d, h):
    x = [0, 2, 5, 2, 0][d]
    if h == 1 and d < 3:
        for a in [[-4, 3], [-2, 5], [4]][d]:
            line(
                INK,
                a - 2,
                -26,
                a - 1,
                -27,
                a + 2,
                -27,
                a + 3,
                -26,
                a + 3,
                -24,
                a + 2,
                -23,
                a - 1,
                -23,
                a - 2,
                -24,
                a - 2,
                -26,
            )
            dot(a - 1, -26, CREAM)
        line(INK, x, -25, x + 1, -25) if d != 2 else line(INK, -1, -26, 2, -26)
    if h == 2:  # headphones
        line(INK, -9, -27, -9, -31, -5, -35, 4, -35, 8, -31, 8, -27, w=2)
        for q in [[-8, 7], [-6, 8], [-3], [-5, 8], [-8, 7]][d]:
            oval(q - 2, -28, q + 2, -22, INK)
            box(q - 1, -27, q + 1, -23, "#5f8697")
            line("#bae9df", q - 1, -26, q + 1, -26)
    if h == 3 and d <= 2:
        box(x - 4, -23, min(x + 3, 7), -21, "#3f2f53")
        line("#5f8697", x - 3, -23, min(x + 2, 7), -23)
        dot(x, -22, "#a7d7b1")
    if h == 4:
        q = [-7, -5, -1, -4, -7][d]
        dot(q, -23, CREAM)
        line(GOLD, q, -22, q, -21)
        dot(q, -20, PINK)
        if d == 0:
            dot(6, -23, CREAM)
            line(GOLD, 6, -22, 6, -21)
            dot(6, -20, PINK)
    if h == 5:  # Indigo flower
        q = [-6, -5, -2, -4, -7][d]
        stamp(
            q - 2,
            -32,
            [INK, "#5535a2", "#a89eda", CREAM],
            ["..22..", "222222", ".2332.", ".1322.", "11.11."],
        )


def legs(d, costume, pose):
    pants = costume < 6
    p = PANTS[costume] if pants else CLOTH[[5, 2, 1, 0, 4, 10][costume - 6]]
    stride = [0, 1, 2, 1, -1, -2, -1, 2, 3, 2, -2, -3, -2, 0, 0, 0][pose]
    side = [0, 1, 2, 1, 0][d]
    down = 1 if d < 2 else -1
    # Late swing lifts the trailing heel. In profile draw the far leg first.
    for s in (1, -1):
        a = s * stride
        x0 = s * (3 - side)
        x = x0 + side * a
        y = -1 - (max(0, -a * down) if side != 2 else 0)
        if pose in (3, 6, 9, 12) and a < 0:
            y -= 3 if pose > 6 else 2
        if pose in (7, 10) and a > 0:
            y -= 1
        if pose in (13, 14):
            x = x0 + side * 2 + s
            y = -2 if pose == 13 else -1
        if pose == 15:
            x = x0 + s * 2
        # The high knees of the seated pose leave room to read the shoes.
        knee = x + (2 if pose in (13, 14) and side else 0)
        far = s == 1 and side > 0
        if pants:
            line(INK, x0, -10, knee, -6, x, y - 2, w=6)
            line(p[1 if far else 2], x0, -10, knee, -6, x, y - 2, w=4)
            line(p[2 if far else 3], x0 - 1, -9, knee - 1, -6, x - 1, y - 3, w=2)
            line(p[4 if not far else 3], x0 - 1, -9, knee - 1, -7)
            if costume == 1:
                box(knee - 2, -8, knee, -7, p[2])
                dot(knee, -7, p[4])
            if costume == 3:
                line(p[5], x0, -8, knee, -7)
            if costume == 5:
                dot(knee - 1, -6, p[4])
            if costume == 4:
                line(p[1], knee - 1, -6, knee + 1, -6)
        else:
            r = x + (1 if side and d <= 3 else 0)
            k = y - 4 if costume in (6, 9) else y - 3
            box(x - 2, k, x + 2, y, INK)
            box(x - 1, k + 1, x + 1, y - 1, p[2])
            box(r - 2, y - 2, r + 2, y, INK)
            box(r - 1, y - 2, r + 1, y - 1, p[3 if not far else 2])
            line(p[4 if not far else 3], r - 1, y - 2, r, y - 2)
            if costume in (7, 8, 10):
                line(CREAM, r - 1, y - 1, r + 1, y - 1)
            if costume in (9, 11):
                dot(x - 1, k + 1, GOLD)


def pack(d, h, front):
    if h == 0:
        return
    p = CLOTH[[0, 9, 1, 2, 5, 10][h]]
    if d < 2 and front:
        for s in (-1, 1):
            x = s * 4 + d
            line(p[1], x, -19, x, -14, w=2)
            line(p[3], x - 1, -18, x - 1, -15)
            dot(x, -15, GOLD)
        return
    if front != (d >= 2):
        return
    x = [0, -3, -6, -2, 0][d]
    w = 3 if d == 2 else 5
    y = -20 + (h == 4)
    box(x - w, y + 1, x + w, -10, INK)
    box(x - w + 1, y, x + w - 1, -9, INK)
    box(x - w + 1, y + 1, x + w - 1, -10, p[2])
    box(x - w + 1, y + 1, x + w - 1, y + 4, p[3])
    line(p[4], x - w + 2, y + 1, x + 1, y + 1)
    box(x - w + 2, -14, x + w - 2, -11, p[1])
    line(p[4], x - w + 2, -14, x + w - 2, -14)
    box(x, -16, x + 1, -15, GOLD)
    if h == 2:
        line(CREAM, x, -13, x, -11)
        line(CREAM, x - 1, -12, x + 1, -12)
    if h == 3:
        box(x - w - 1, y - 1, x + w + 1, y + 2, INK)
        box(x - w, y, x + w, y + 1, GOLD)
    if h == 4:
        line("#55d6eb", x - w + 1, -12, x + w - 1, -12)
    if h == 5:
        dot(x - 2, y + 1, CREAM)
        dot(x + 1, y + 2, CREAM)


def torso(d, c):
    p = CLOTH[c]
    q = [0, 1, 2, 1, 0][d]
    w = 5 - (d == 2)
    box(1 - w, -21, w - 1, -10, INK)
    box(-w, -19, w, -11, INK)
    box(1 - w, -19, w - 1, -11, p[2])
    box(2 - w, -20, w - 2, -12, p[3])
    line(p[4], 2 - w, -18, 2 - w, -14)
    if c in (4, 8, 10):
        box(1 - w, -11, w - 1, -9, p[2])
        line(INK, 1 - w, -8, w - 1, -8)
    if d < 3:
        if c == 0:
            box(q - 1, -17, q + 1, -15, CREAM)
            dot(q, -16, PINK)
        if c == 1:
            for j in (-17, -14, -11):
                line(CREAM, 1 - w, j, w - 1, j)
        if c == 2:
            box(q - 2, -17, q, -14, p[4])
            line(GOLD, q, -16, q + 1, -16)
        if c == 3:
            line(CREAM, q - 3, -19, q, -16, q + 2, -19, w=2)
            line(PINK, q, -16, q, -14)
        if c == 4:
            line(p[2], q, -19, q, -10)
            dot(q, -15, GOLD)
            dot(q, -12, GOLD)
        if c == 5:
            box(q - 3, -15, q + 1, -13, p[2])
            line(p[4], q - 3, -15, q + 1, -15)
            line(CREAM, q - 2, -18, q - 2, -16)
            line(CREAM, q + 1, -18, q + 1, -16)
        if c == 6:
            line(p[1], q, -19, q, -11)
            box(q - 3, -14, q - 2, -13, p[1])
            dot(q + 1, -18, CREAM)
        if c == 7:
            line(CREAM, q + 2, -19, q - 3, -13, w=2)
            box(1 - w, -13, w - 1, -12, "#573452")
        if c == 8:
            line(p[1], q - 2, -19, q + 1, -17, q + 1, -10)
            line(p[4], q + 2, -16, q + 2, -11)
            dot(q, -15, GOLD)
            dot(q, -12, GOLD)
        if c == 9:
            box(q - 3, -17, q - 1, -15, p[1])
            dot(q - 2, -16, GOLD)
            line(p[1], q + 1, -19, q + 1, -11)
        if c == 10:
            line(GOLD, q - 3, -19, q - 3, -14)
            line(GOLD, q + 2, -19, q + 2, -14)
            box(q - 2, -15, q + 1, -13, p[2])
            dot(q, -14, p[5])
    elif c in (5, 6, 8):
        line(p[1], -4, -18, -2, -15, 2, -15, 4, -18, w=2)
        line(p[4], -3, -18, -1, -16, 1, -16, 3, -18)
    elif c in (0, 2, 9):
        line(p[4], -2, -17, 1, -17)
        dot(0, -16, p[5])
    elif c == 7:
        box(1 - w, -13, w - 1, -12, "#573452")
    line(p[1], -4, -20, 0, -19, 4, -20, w=2)
    line(p[4], -3, -19, 0, -18, 2, -19)


def arms(d, c, pose, near):
    hands = c >= 11
    p = SKIN[c - 11] if hands else CLOTH[c]
    side = [0, 1, 2, 1, 0][d]
    for s in (1, -1):
        if (s == -1) != near:
            continue
        stride = [0, 1, 2, -1, -2, 2, 3, -2, -3][pose] if pose < 9 else 0
        x0 = s * (5 - side * 2)
        y0 = -18
        x = s * (6 - side * 2) - s * side * stride
        y = -12 - abs(stride) + (1 if pose == 0 else 0)
        if pose == 9:
            x = s * 3 + side
            y = -11
        if pose in (10, 11) and near:
            x = -13 if pose == 10 else -10
            y = -23 if pose == 10 else -25
        if pose in (12, 13):
            x = s * 10
            y = -23 if (s == 1) == (pose == 12) else -14
        if pose == 14:
            x = s * 3 + side
            y = -16 if near else -15
        if pose == 15:
            x = s * 2 + side
            y = -14
        if pose == 16:
            x = s * 4 + side * 3
            y = -16
        if pose == 17:
            x = s * 3 + side * 2
            y = -9
        if pose == 18:
            x = side * 2 + (-2 if near else 3)
            y = -19 if near else -14
        if pose == 19:
            x = s * (5 - side)
            y = -16 if near else -11
        if pose == 20:  # Both arms reaching on the up-beat
            x, y = s * 10, -24
        if pose == 21 and near:  # Point down the street
            x, y = 13, -18
        if pose == 22:  # Open palms
            x, y = s * 11, -19
        if pose == 23 and near:  # Reach towards a partner
            x, y = 13, -23
        far = not near and side > 0
        if hands:
            if far and x < 5 and y < -10:
                continue
            if d >= 3 and pose in (9, 14, 15, 16, 18):
                continue
            box(x - 2, y - 1, x + 1, y + 1, INK)
            box(x - 1, y - 2, x, y + 2, INK)
            box(x - 1, y - 1, x, y + 1, p[2 if far else 3])
            dot(x - 1, y - 1, p[4])
            dot(x, y + 1, p[1])
        else:
            kx = (x + x0) // 2 + s
            ky = (y + y0) // 2 + (1 if pose >= 5 else 0)
            if pose in (5, 6, 7, 8, 18):
                ky = -13
            if pose in (10, 11, 12, 13) and y <= -20:
                kx = s * 8
                ky = -18
            line(INK, x0, y0, kx, ky, x, y, w=5)
            line(p[1 if far else 2], x0, y0, kx, ky, x, y, w=3)
            line(p[2 if far else 3], x0 - 1, y0, kx - 1, ky, x - 1, y)
            line(p[3 if far else 4], x0 - 1, y0, x0, y0)
            if c in (1, 3, 5, 6, 9):
                line(CREAM, kx - 1, ky, kx + 1, ky)


def body(d, c, pose):
    arms(d, c, pose, False)
    if c < 11:
        torso(d, c)
    arms(d, c, pose, True)


def prop(d, h):
    q = [0, 2, 4, 2, 0][d]
    if h == 0:  # Phone
        box(q - 5, -23, q - 2, -17, INK)
        box(q - 4, -22, q - 3, -19, "#a3fdff")
        dot(q - 3, -18, CREAM)
    if h == 1:  # Soda
        box(q - 5, -22, q - 1, -17, INK)
        box(q - 4, -21, q - 2, -18, "#fb4e23")
        line(CREAM, q - 4, -21, q - 2, -21)
        dot(q - 3, -20, GOLD)
    if h == 2:  # Bun
        oval(q - 6, -23, q, -18, INK)
        oval(q - 5, -22, q - 1, -19, GOLD)
        line(CREAM, q - 4, -21, q - 3, -21)
        dot(q - 2, -20, PINK)
    if h == 3:  # Parcel
        box(q - 4, -14, q + 3, -9, INK)
        box(q - 3, -13, q + 2, -10, "#e1682f")
        line(GOLD, q - 3, -13, q + 2, -13)
        box(q - 1, -13, q, -10, CREAM)
    if h == 4:  # Umbrella stem
        line(INK, -5 + q // 2, -31, -5 + q // 2, -15, w=2)
        line("#b08795", -5 + q // 2, -30, -5 + q // 2, -15)
    if h == 5:  # Umbrella crown, held above the head
        poly(
            INK,
            -16,
            -28,
            -13,
            -33,
            -8,
            -36,
            -2,
            -38,
            2,
            -38,
            8,
            -36,
            13,
            -33,
            15,
            -28,
            15,
            -27,
            -16,
            -27,
        )
        poly("#a3453b", -15, -28, -12, -33, -7, -35, 0, -37, 7, -35, 12, -33, 14, -28)
        poly("#df6164", -11, -28, -9, -32, -4, -35, 0, -37, 6, -34, 9, -28)
        poly("#ff864b", -5, -28, -3, -34, 0, -37, 2, -34, 4, -28)
        line(CREAM, -13, -32, -11, -33, -8, -34)
        line(GOLD, -4, -34, -2, -35)
        line("#fec367", -14, -28, 14, -28)
        for x in (-13, -7, 0, 7, 13):
            dot(x, -27, "#ffd4a7")
        box(-1, -39, 0, -38, INK)


def shadow():
    oval(-10, -6, 9, -1, (26, 17, 62, 90))
    oval(-7, -5, 6, -2, (12, 14, 37, 120))


def accents(kind):
    if kind == 0:
        stamp(
            10,
            -32,
            [INK, CREAM, "#bae9df"],
            ["11111", "...10", "..10.", ".20..", "22222", ".0000"],
        )
    if kind == 1:
        line(GOLD, -15, -27, -13, -26)
        line(CREAM, -13, -30, -12, -28)
    if kind == 2:
        stamp(
            10, -33, [INK, GOLD, CREAM], ["..2..", ".121.", "12221", ".121.", "..2.."]
        )


def paint(draw, *args):
    global pen
    img = Image.new("RGBA", (32, 40))
    pen = ImageDraw.Draw(img)
    draw(*args)
    return img


def pack_rows(sheet, top, bottom):
    """Trim only transparent scanlines so all actors fit a single 2048² texture."""
    rows = sheet.height // 40
    stride = bottom - top
    packed = Image.new("RGBA", (sheet.width, rows * stride))
    for row in range(rows):
        cell_y = row * 40
        strip = sheet.crop((0, cell_y, sheet.width, cell_y + 40))
        bounds = strip.getbbox()
        if bounds and (bounds[1] < top or bounds[3] > bottom):
            raise ValueError(
                f"Actor row {row} extends beyond packed limits {top}..{bottom}"
            )
        packed.paste(strip.crop((0, top, sheet.width, bottom)), (0, row * stride))
    return packed


def build():
    head, upper, lower = (Image.new("RGBA", (1536, 40 * n)) for n in (21, 44, 20))

    def put(sheet, index, fn, *args):
        sheet.paste(paint(fn, *args), (32 * (index % 48), 40 * (index // 48)))

    for d in range(5):
        for n in range(6):
            put(head, n * 5 + d, face, d, n)
            for state in range(3):
                put(head, 30 + state * 30 + n * 5 + d, eyes, d, n, state)
            for tone in range(6):
                for sway in range(2):
                    for back in range(2):
                        put(
                            head,
                            120 + back * 480 + n * 60 + tone * 10 + sway * 5 + d,
                            hair,
                            d,
                            n,
                            tone,
                            sway,
                            back,
                        )
            put(head, 480 + n * 5 + d, hat, d, n)
            put(head, 510 + n * 5 + d, accessory, d, n)
            put(head, 540 + n * 5 + d, prop, d, n)
            for front in range(2):
                put(upper, 2040 + front * 30 + n * 5 + d, pack, d, n, front)
        for n in range(17):
            for pose in range(24):
                put(upper, n * 120 + pose * 5 + d, body, d, n, pose)
        for n in range(12):
            for pose in range(16):
                put(lower, n * 80 + pose * 5 + d, legs, d, n, pose)
    put(head, 960, shadow)
    for n in range(3):
        put(head, 961 + n, accents, n)
    # Keep these bounds in sync with nh_actor_layer. The head atlas also holds
    # full-height equipment and floor contact shadows, so it is left untrimmed.
    sheets = {
        "head": head,
        "body": pack_rows(upper, 13, 34),
        "legs": pack_rows(lower, 28, 40),
    }
    for label, sheet in sheets.items():
        sheet.save("art/actors_" + label + ".png", optimize=True)


if __name__ == "__main__":
    build()
