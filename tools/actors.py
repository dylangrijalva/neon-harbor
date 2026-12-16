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
    p = SKIN[h]
    # Support the head on the neck even in a forward nod. A squared cheek
    # turns into the nose bridge, then the rim of the far ear in rear view.
    if d == 0:
        rows = [
            "....0000000....",
            "..00111111100..",
            ".0122222222210.",
            ".0122333333210.",
            ".0123333333320.",
            ".0123444444320.",
            "012334444443210",
            "023334444443320",
            "012334444443210",
            ".0133444444330.",
            "..023333333320.",
            "...0233333320..",
            "....01121110...",
            ".....000000....",
        ]
        stamp(-8, -33, p, rows)
        stamp(-9, -26, p, ["001", "032", "041", "010", ".00"])
        stamp(6, -26, p, ["100", "230", "140", "010", "00."])
    elif d < 3:
        stamp(
            -8,
            -33,
            p,
            [
                "....00000000....",
                "...01222222200..",
                "..0122233322210.",
                ".01222333333210.",
                ".01223333333320.",
                ".01223344444430.",
                ".01233344444430.",
                ".01233344444430.",
                ".01233344444430.",
                "..0123344444330.",
                "...012333333320.",
                "....0122333320..",
                ".....01111110...",
                "......000000....",
            ],
        )
        ear = -6 if d == 1 else -3
        stamp(ear - 1, -26, p, [".00.", "0431", "0422", "0321", ".11."])
        if d == 2:
            stamp(6, -26, p, ["40.", "440", "350", "30."])
    else:
        stamp(
            -7,
            -31,
            p,
            [
                "....000000....",
                "..0011111100..",
                ".011222222110.",
                "01222222222210",
                "01222222222210",
                "01232222223310",
                "01222222222210",
                ".012222222210.",
                "..0112222210..",
                "...01111110...",
                "....000000....",
            ],
        )
        if d == 3:
            stamp(4, -26, p, [".00.", "0430", "0420", "0210", ".10."])
        return
    q = (0, 2, 5)[d]
    if d < 2:
        dot(-5 + q, -23, p[2])
        dot(-4 + q, -23, p[2])
        dot(3 + q, -23, p[2])
        dot(q, -24, p[5])
    else:
        dot(3, -23, p[2])
    line(p[1], q - 1, -22, q, -22)
    dot(q - 1, -21, p[4])


def eyes(d, h, state):
    if d >= 3:
        return
    for x in ((-4, 3), (-2, 5), (4,))[d]:
        if state == 0:
            # Iris, dry lid, reflected sky pin and the corner of the lash.
            stamp(x, -26, [INK, IRIS[h], CREAM], ["20", "00", "01"])
            if h in (0, 4):
                line(INK, x - 1, -27, x + 1, -27)
            elif h in (1, 3):
                dot(x - 1 if x < 0 else x + 2, -26, INK)
            else:
                dot(x, -27, INK)
            if h == 5:
                dot(x + 1, -27, "#573452")
            if d == 0:
                dot(x - 1 if x < 0 else x + 2, -25, INK)
        elif state == 1:
            line(INK, x - 1, -25, x, -24, x + 1, -24)
            dot(x + 2, -25, "#573452")
        else:
            line(INK, x - 1, -24, x, -26, x + 1, -26, x + 2, -24)
    if state == 2:
        x = (0, 2, 5)[d]
        stamp(x - 2, -22, [INK, PINK, CREAM], ["0220", ".010", ".00."])


def hair(d, style, tone, sway, back):
    p = HAIR[tone]
    r = (0, 1, 2, 1, 0)[d]
    if back:
        if style == 1:
            for sign in (-1, 1):
                x = sign * 7 - r
                for i in range(4):
                    xx = x + sign * ((i + 1) % 2 + sway * (i >= 2))
                    stamp(
                        xx - 2,
                        -27 + 3 * i,
                        p,
                        [".000.", "03210", "02430", ".0310", "..10."],
                    )
                stamp(
                    xx - 2,
                    -15,
                    [INK, GOLD, PINK, p[2]],
                    ["02220", ".110.", ".030.", "..0.."],
                )
        if style == 3:
            x = -6 - 2 * r
            oval(x - 4, -38, x + 5, -28, INK)
            oval(x - 3, -37, x + 4, -30, p[2])
            line(p[4], x - 3, -34, x, -37, x + 2, -36)
            line(p[5], x - 2, -35, x, -36)
            # Taper to a kicked-out end one frame behind the stride.
            u = x - 4 + sway
            poly(
                INK,
                x - 3,
                -34,
                x + 2,
                -32,
                x,
                -22,
                u + 2,
                -17,
                u - 1,
                -16,
                u,
                -23,
                u - 1,
                -29,
            )
            line(p[2], x - 2, -33, u + 1, -29, u + 1, -21, u, -18, w=2)
            line(p[4], x - 3, -32, u + 1, -29, u + 1, -25)
            line(p[3], u + 2, -23, u + 1, -20, u, -19)
        if style == 4:
            poly(
                INK,
                -9,
                -30,
                -3,
                -35,
                5,
                -34,
                9,
                -29,
                9,
                -22,
                10,
                -18,
                4,
                -16,
                -7,
                -16,
                -11,
                -19,
                -9,
                -23,
            )
            poly(
                p[2],
                -8,
                -29,
                -4,
                -32,
                5,
                -32,
                8,
                -27,
                8,
                -21,
                9,
                -19,
                4,
                -17,
                -6,
                -17,
                -9,
                -19,
                -8,
                -22,
            )
            line(p[1], -8, -20, -5, -18, 4, -18, 8, -20)
            for x in (-7, -5, 4, 7):
                line(p[3], x, -23, x + sway, -19)
        if style == 5:
            for x, y, n in (
                (-7, -26, 4),
                (6, -27, 4),
                (-5, -22, 4),
                (3, -21, 4),
                (-1, -21, 4),
            ):
                oval(x - n, y - n, x + n, y + n, INK)
                oval(x - n + 1, y - n + 1, x + n - 1, y + n - 1, p[2])
                dot(x - 2, y, p[4])
        return
    if d >= 3:
        # Nape and stepped locks around the ears.
        stamp(
            -8,
            -31,
            p,
            [
                "...0000000000...",
                ".0123333333320..",
                "012333333333210.",
                "012333333333320.",
                "012233333333210.",
                "012223333322210.",
                "012232332223210.",
                ".01222221222210.",
                ".0112212122110..",
                "..01012111210...",
                "...0.01.0100....",
                "......0..0......",
            ],
        )
    else:
        edge = -8 if d == 0 else -7
        line(p[1], edge, -28, edge, -24, edge + 1, -23)
        if d == 0:
            line(p[1], 6, -28, 6, -24, 5, -23)
    stamp(
        -9,
        -35,
        p,
        [
            "......000000......",
            "....0023333200....",
            "...023333332320...",
            "..03444333333320..",
            ".0233333333323320.",
            ".0122233333333320.",
            "012222233232222210",
            "012211222122111110",
            ".011..111.11...0..",
        ],
    )
    if style == 0:
        # Loose salt-swept quiff with a separate, moving top lock.
        stamp(
            -9 + r,
            -37 - sway,
            p,
            [
                ".......00..00....",
                "..00..0330030....",
                "..03302333330.00.",
                ".023333333333330.",
                "0234443333333320.",
                "02455443323333320",
                "02333333333343220",
                "01222333323223210",
                ".012232222122210.",
                ".012211220.1210..",
                "..010..10...10...",
            ],
        )
        if d < 3:
            line(p[2], -7 + r, -29, -7 + r, -25, -6 + r, -24)
            line(p[3], -6 + r, -30, -6 + r, -27)
    elif style == 1:
        stamp(
            -8,
            -35,
            p,
            [
                ".....000000.....",
                "...0034433200...",
                "..034333233320..",
                ".03455332343320.",
                ".03333332333430.",
                "0122333222333210",
                "0122221222122210",
                ".01210.010.0120.",
            ],
        )
        if d <= 2:
            stamp(-8 + r, -30, [INK, GOLD, PINK, CREAM], [".20.2", "22322", ".211."])
            line(p[2], -7, -28, -7, -25)
    elif style == 2:
        stamp(
            -7 + r,
            -37 - sway,
            p,
            [
                "......00...0..",
                "...0003300030.",
                "..03333333330.",
                ".0234343333320",
                "02455333334330",
                "02333323333320",
                ".0122333332210",
                "..01122222110.",
                "....011100....",
            ],
        )
        for x in range(-7, -2 + r, 2):
            line(p[1], x, -29, x, -27)
            dot(x, -28, p[3])
        if d <= 2:
            line(p[2], -7, -28, -6, -26)
    elif style == 3:
        stamp(
            -8,
            -35,
            p,
            [
                ".....000000.....",
                "...0033333300...",
                "..034444333320..",
                ".03455334433320.",
                ".03334333333320.",
                "0122333332233210",
                "0122332122112210",
                "011211..11..010.",
            ],
        )
        line(PINK, -8, -32, -6, -34, -3, -35, w=2)
        line(GOLD, -8, -32, -5, -34)
        if d < 3:
            line(p[2], -7 + r, -29, -5 + r, -27, -5 + r, -25)
    elif style == 4:
        stamp(
            -9,
            -35,
            p,
            [
                ".....0000000.....",
                "...00333333300...",
                "..0344433333320..",
                ".023333333333320.",
                ".034554444434330.",
                "02333333333333320",
                "01232232223223210",
                "01221221112232110",
                "0111.11.1.11.11.0",
            ],
        )
        for x in (-8, 7):
            if x == 7 and d in (1, 2, 3):
                continue
            line(INK, x, -28, x, -23, x - sway, -20, w=3)
            line(p[3], x, -28, x, -23, x - sway, -21)
            dot(x, -26, p[4])
    else:
        for x, y in (
            (-8, -29),
            (-6, -32),
            (-3, -34),
            (1, -34 - sway),
            (5, -33),
            (7, -30),
            (-4, -30),
            (0, -31),
            (4, -30),
        ):
            stamp(
                x - 3,
                y - 3,
                p,
                [
                    "..000..",
                    ".03430.",
                    "0344330",
                    "0233330",
                    "0123320",
                    ".01220.",
                    "..010..",
                ],
            )
    if d in (1, 2, 3):
        x = -7 if d == 1 else -5
        line(INK, -8, -28, -8, -23, x, -22)
        line(p[2], -7, -29, -7, -24, x, -23)
        line(p[3], -6, -28, x + 1, -27)
    if d == 2:
        # Bring the near ear back through the sideburn.
        dot(-3, -24, p[1])
    if d == 4:
        line(p[3], -5, -25, -4, -24, -2, -24)
        line(p[1], 1, -24, 3, -24, 5, -25)


def hat(d, h):
    q = (0, 2, 4, 2, 0)[d]
    if h == 1:
        p = CLOTH[2]
        stamp(
            -9,
            -38,
            p,
            [
                "......00000.......",
                "....003333300.....",
                "..0034443333300...",
                ".023553433333320..",
                ".023344333323320..",
                "01223333333322210.",
                "01222333222222110.",
                "01111111111111110.",
            ],
        )
        if d < 3:
            poly(
                INK,
                -8 + q,
                -31,
                7 + q,
                -31,
                8 + q,
                -29,
                5 + q,
                -28,
                -5 + q,
                -28,
                -8 + q,
                -29,
            )
            line(p[3], -6 + q, -30, 6 + q, -30, 7 + q, -29)
            line(p[4], -6 + q, -29, q, -29)
            stamp(
                q - 2,
                -35,
                [INK, CREAM, GOLD, p[2]],
                [".111.", "12221", ".121.", "..3.."],
            )
        else:
            line(INK, -2, -32, 2, -32, w=2)
    elif h == 2:
        p = CLOTH[1]
        oval(-9, -38, 8, -29, INK)
        oval(-8, -37, 7, -30, p[3])
        line(p[4], -6, -34, -4, -36, -1, -36)
        stamp(
            -10,
            -33,
            p,
            [
                ".00000000000000000.",
                "0233433433433433320",
                "0122322322322322210",
                ".01111111111111110.",
            ],
        )
        stamp(-5 + q, -33, [INK, CREAM, PINK], [".110", "1221", "1110"])
        line(p[1], -6, -36, -7, -33)
        dot(-4, -36, p[5])
    elif h == 3:
        poly(
            INK,
            -15,
            -30,
            -4,
            -37,
            -1,
            -38,
            2,
            -38,
            13,
            -31,
            14,
            -29,
            10,
            -28,
            -10,
            -28,
            -15,
            -29,
        )
        poly("#b9624f", -13, -30, -1, -37, 1, -37, 12, -30, 9, -29, -9, -29)
        poly("#db995f", -11, -30, -1, -37, 0, -37, 6, -30)
        for x in range(-10, 12, 4):
            line(GOLD, x, -30, x // 2, -33, 0, -36)
        line(CREAM, -12, -30, -5, -30)
        line("#822c45", -7, -33, 6, -33)
        dot(-2, -36, CREAM)
    elif h == 4:
        stamp(
            -9,
            -38,
            [INK, "#a76821", GOLD, CREAM, "#df6164"],
            [
                "........00........",
                "..0....0330....0..",
                ".030..032230..030.",
                ".0230032332300320.",
                ".0123323443233210.",
                "..01222433422210..",
                "...011222222110...",
                "....0011111100....",
            ],
        )
        dot(-5, -33, CREAM)
        dot(4, -33, CREAM)
    elif h == 5:
        stamp(
            -10,
            -38,
            [INK, "#573452", "#a3453b", "#db795e", GOLD, CREAM],
            [
                "......00000000......",
                "...00023333332000...",
                "..0234443333333220..",
                ".023443332222222220.",
                ".012222222222222110.",
                "..0111111111111110..",
                "...04444444444440...",
                "...01111111111110...",
            ],
        )
        if d <= 2:
            stamp(
                q - 2,
                -36,
                [INK, GOLD, CREAM, "#b9624f"],
                [".110.", "12210", "11310", ".110."],
            )
            line(INK, -6 + q, -30, 6 + q, -30, 8 + q, -29, w=2)
            line("#694f6a", -4 + q, -30, 4 + q, -30)


def accessory(d, h):
    x = (0, 2, 5, 2, 0)[d]
    if h == 1 and d < 3:
        for a in ((-4, 3), (-2, 5), (4,))[d]:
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
            line("#5f8697", a - 1, -23, a + 1, -23)
            dot(a - 1, -26, CREAM)
            dot(a + 2, -25, "#bae9df")
        if d == 2:
            line(INK, -2, -26, 2, -26)
        else:
            line(INK, x, -25, x + 1, -25)
    if h == 2:
        line(INK, -9, -26, -9, -31, -5, -35, 4, -35, 8, -31, 8, -26, w=2)
        line("#517b8b", -8, -31, -5, -34, 2, -34)
        for q in ((-8, 7), (-6, 8), (-3,), (-5, 8), (-8, 7))[d]:
            stamp(
                q - 2,
                -28,
                [INK, "#2d4463", "#517b8b", "#bae9df", GOLD],
                [".000.", "02110", "03220", "03420", "02210", "01110", ".000."],
            )
    if h == 3 and d <= 2:
        stamp(
            x - 4,
            -23,
            [INK, "#3f2f53", "#5f8697", "#a7d7b1"],
            ["12222221", "01233310", ".011110."],
        )
    if h == 4:
        for q in ((-7, 6), (-5,), (-1,), (-4,), (-7, 6))[d]:
            stamp(q - 1, -24, [INK, GOLD, CREAM, PINK], [".2.", ".1.", "131", ".30"])
    if h == 5:
        q = (-6, -5, -2, -4, -7)[d]
        stamp(
            q - 3,
            -33,
            [INK, "#5535a2", "#a89eda", CREAM, "#f89ba5"],
            ["..22..", "242142", ".2332.", "123321", ".21.2.", "..1..."],
        )


def legs(d, costume, pose):
    pants = costume < 6
    p = PANTS[costume] if pants else CLOTH[(5, 2, 1, 0, 4, 10)[costume - 6]]
    reach = (0, 1, 2, 1, -1, -2, -1, 2, 3, 2, -2, -3, -2, 0, 0, 0)[pose]
    turn = (0, 1, 2, 1, 0)[d]
    # Opposite phases for near and far leg, with an early knee lift and a
    # later heel kick. Keep the planted sole exactly on the contact row.
    for sign in (1, -1):
        far = turn and sign == 1
        a = sign * reach
        hip = sign * (3 - turn)
        x = hip + turn * a
        y = -1
        knee = hip + round(turn * a * 0.64)
        ky = -7
        if pose in (1, 4, 7, 10) and a > 0:
            knee += 1 if turn else 0
            ky = -8
            y -= 1 + int(pose >= 7)
        if pose in (3, 6, 9, 12) and a < 0:
            y -= 2 + int(pose >= 7)
            knee += turn
        if pose in (2, 5, 8, 11) and (a < 0 if d < 2 else a > 0) and turn != 2:
            y -= min(3, abs(a))
        if pose in (13, 14):
            knee = hip + turn * 2 + sign
            ky = -8 if pose == 13 else -6
            x = hip + turn * 2 + sign
            y = -2 if pose == 13 else -1
        if pose == 15:
            x = hip + 2 * sign
            knee = hip + sign
            ky = -6
        if pants:
            line(INK, hip, -10, knee, ky, x, y - 3, w=5)
            line(p[1 if far else 2], hip, -10, knee, ky, x, y - 3, w=3)
            line(p[2 if far else 3], hip - 1, -10, knee - 1, ky, x - 1, y - 3)
            line(p[3 if far else 4], hip - 1, -10, knee - 1, ky - 1)
            if costume == 0:
                line(p[1], knee - 1, ky + 1, knee + 1, ky + 1)
                dot(knee - 1, ky, p[4])
            elif costume == 1:
                box(knee - 1, ky - 1, knee + 1, ky + 1, p[1])
                line(p[3], knee - 1, ky - 1, knee + 1, ky - 1)
                dot(knee - 1, ky, p[5])
            elif costume == 2:
                line(p[4], hip - 1, -10, knee - 1, ky)
                dot(knee, ky + 1, p[1])
            elif costume == 3:
                line(p[1], knee - 2, ky + 1, knee + 2, ky + 1)
                line(p[4], knee - 1, ky, knee + 1, ky)
            elif costume == 4:
                line(p[2], knee - 1, ky, knee + 1, ky)
                line(p[4], knee - 1, ky + 1, knee + 1, ky + 1)
            else:
                dot(knee, ky, p[5])
                line(p[3], knee - 1, ky + 1, knee + 1, ky + 1)
        else:
            toe = x + (1 if turn and d <= 3 else 0)
            height = (5, 3, 4, 5, 3, 4)[costume - 6]
            box(x - 2, y - height, x + 2, y - 1, INK)
            box(x - 1, y - height + 1, x + 1, y - 1, p[2])
            line(p[3], x - 1, y - height + 1, x + 1, y - height + 1)
            left = min(x, toe) - 2
            right = max(x, toe) + 2
            box(left, y - 2, right, y, INK)
            box(left + 1, y - 2, right - 1, y - 1, p[2 if far else 3])
            line(p[3 if far else 5], toe - 1, y - 2, toe + 1, y - 2)
            if costume in (7, 8, 10):
                line(CREAM, left + 1, y - 1, right - 1, y - 1)
            if costume in (6, 9, 11):
                dot(x - 1, y - height + 1, GOLD)
            if costume == 8:
                dot(toe + 1, y - 2, p[1])
            if costume == 10:
                dot(toe - 1, y - 2, "#df6164")


def pack(d, h, front):
    if not h:
        return
    p = CLOTH[(0, 9, 1, 2, 5, 10)[h]]
    if d < 2 and front:
        for sign in (-1, 1):
            x = sign * 4 + d
            line(INK, x, -19, x, -15, x - sign, -13, w=2)
            line(p[3], x, -18, x, -15, x - sign, -14)
            dot(x, -15, GOLD)
        return
    if front != (d >= 2):
        return
    x = (0, -3, -6, -2, 0)[d]
    w = 3 if d == 2 else 5
    # Distinct opening, straps and pockets on each bag.
    y = -20 + (h in (2, 4))
    box(x - w, y + 1, x + w, -10, INK)
    box(x - w + 1, y, x + w - 1, -9, INK)
    box(x - w + 1, y + 1, x + w - 1, -10, p[2])
    box(x - w + 1, y + 1, x + w - 1, y + 3, p[3])
    line(p[4], x - w + 1, y + 1, x + 1, y + 1)
    line(p[1], x - w + 1, y + 4, x + w - 1, y + 4)
    if h == 1:
        box(x - w + 2, -14, x + w - 2, -11, p[1])
        line(p[4], x - w + 2, -14, x + w - 2, -14)
        dot(x, -15, GOLD)
        dot(x + 1, -15, CREAM)
    if h == 2:
        line(CREAM, x, -15, x, -11)
        line(CREAM, x - 2, -13, x + 2, -13)
        dot(x, -13, GOLD)
    if h == 3:
        box(x - w - 1, y - 1, x + w + 1, y + 2, INK)
        box(x - w, y, x + w, y + 1, GOLD)
        for u in (x - 2, x + 2):
            line(p[1], u, y, u, -11)
            dot(u, -13, CREAM)
    if h == 4:
        line("#55d6eb", x - w + 1, -12, x + w - 1, -12)
        dot(x, -16, CREAM)
        line(p[4], x - w + 1, -14, x - w + 1, -11)
    if h == 5:
        stamp(
            x - 2,
            -16,
            [INK, GOLD, "#f89ba5", CREAM],
            [".2.2.", "22322", ".212.", "..2.."],
        )


def torso(d, c):
    p = CLOTH[c]
    q = (0, 1, 2, 1, 0)[d]
    w = 5 - int(d == 2) + (c in (5, 6, 9))
    long = c in (4, 6, 8, 10)
    bottom = -8 if long else -10
    # Shoulders fall away from the collar. Jacket hems flare over the hips
    # while knitted pullovers tuck under their ribbed waistband.
    poly(
        INK,
        2 - w,
        -21,
        w - 2,
        -21,
        w,
        -18,
        w - 1,
        -14,
        w,
        bottom,
        1 - w,
        bottom,
        1 - w,
        -14,
        -w,
        -18,
    )
    poly(
        p[2],
        2 - w,
        -20,
        w - 2,
        -20,
        w - 1,
        -18,
        w - 2,
        -14,
        w - 1,
        bottom - 1,
        2 - w,
        bottom - 1,
        2 - w,
        -15,
        1 - w,
        -18,
    )
    poly(p[3], 2 - w, -19, q + 2, -19, q + 1, -15, q + 2, bottom - 2, 2 - w, bottom - 2)
    line(p[4], 2 - w, -18, 2 - w, -15, 3 - w, -14)
    line(p[1], 2 - w, bottom - 1, w - 1, bottom - 1)
    if long:
        line(p[4], 2 - w, -10, q, -10)
        line(p[1], q, -11, q, -9)
    if d < 3:
        if c == 0:
            stamp(
                q - 2,
                -18,
                [INK, CREAM, GOLD, PINK],
                [".111.", "11211", ".123.", "..1.."],
            )
            line(p[4], -3, -12, 1, -12)
        if c == 1:
            for y in (-17, -14, -12):
                line(CREAM, 2 - w, y, w - 2, y)
                dot(w - 2, y, p[4])
            dot(q, -17, p[3])
        if c == 2:
            line(p[1], q + 1, -18, q + 1, -12)
            line(p[4], q - 3, -17, q - 2, -15, q, -16)
            line(GOLD, q - 1, -18, q, -18)
            dot(q + 1, -13, GOLD)
        if c == 3:
            line(CREAM, q - 3, -19, q, -16, q + 2, -19, w=2)
            line(PINK, q, -16, q, -13)
            dot(q - 1, -15, GOLD)
        if c == 4:
            line(p[1], q, -19, q, -11)
            line(p[5], q - 2, -18, q, -16)
            for y in (-15, -12):
                dot(q, y, GOLD)
        if c == 5:
            line(p[1], q - 3, -14, q + 2, -14, q + 2, -12, q - 3, -12)
            line(p[4], q - 2, -14, q + 1, -14)
            for x in (q - 2, q + 1):
                line(CREAM, x, -18, x, -16)
        if c == 6:
            line(p[1], q, -19, q, -11)
            for x in (q - 3, q + 2):
                line(p[4], x - 1, -15, x + 1, -15)
                dot(x, -14, p[1])
            dot(q, -17, CREAM)
        if c == 7:
            line(CREAM, q + 2, -19, q - 3, -13, w=2)
            box(1 - w, -13, w - 1, -12, "#573452")
            dot(q, -13, GOLD)
            dot(q + 1, -13, CREAM)
        if c == 8:
            line(p[1], q - 3, -19, q + 1, -17, q + 1, -10)
            line(p[4], q - 2, -18, q, -16, q, -10)
            for y in (-15, -12):
                dot(q + 1, y, GOLD)
        if c == 9:
            box(q - 3, -17, q - 1, -15, p[1])
            dot(q - 2, -16, GOLD)
            line(p[1], q + 1, -19, q + 1, -11)
            line(p[4], q + 2, -17, q + 2, -14)
        if c == 10:
            for x in (q - 3, q + 2):
                line(GOLD, x, -19, x, -14)
            box(q - 2, -15, q + 1, -13, p[1])
            line(p[4], q - 2, -15, q + 1, -15)
            dot(q, -14, p[5])
    elif c in (5, 6, 8):
        line(p[1], -4, -18, -2, -15, 2, -15, 4, -18, w=2)
        line(p[4], -3, -18, -1, -16, 1, -16, 3, -18)
    elif c in (0, 2, 9):
        line(p[4], -2, -17, 1, -17)
        dot(0, -16, p[5])
        dot(1, -15, p[4])
    elif c == 7:
        box(1 - w, -13, w - 1, -12, "#573452")
    elif c == 1:
        for y in (-17, -14, -12):
            line(p[4], 2 - w, y, w - 2, y)
    else:
        line(p[2], 0, -17, 0, -11)
        dot(-1, -15, p[4])
    line(p[1], -4, -20, 0, -18, 4, -20, w=2)
    line(p[4], -3, -19, 0, -18, 2, -19)
    dot(-2, -19, p[5])


def joint(d, pose, near):
    s = -1 if near else 1
    side = (0, 1, 2, 1, 0)[d]
    stride = (0, 1, 2, -1, -2, 2, 3, -2, -3)[pose] if pose < 9 else 0
    shoulder = s * (5 - side * 2)
    x = s * (6 - side * 2) - s * side * stride
    y = -11 - abs(stride)
    if pose == 9:
        x, y = s * 3 + side, -11
    if pose in (10, 11) and near:
        x, y = (-13, -23) if pose == 10 else (-11, -25)
    if pose in (12, 13):
        x, y = s * 11, -23 if (s == 1) == (pose == 12) else -14
    if pose == 14:
        x, y = s * 3 + side, -16 if near else -15
    if pose == 15:
        x, y = s * 2 + side, -14
    if pose == 16:
        x, y = s * 4 + side * 3, -16
    if pose == 17:
        x, y = s * 3 + side * 2, -9
    if pose == 18:
        x, y = side * 2 + (-2 if near else 3), -19 if near else -14
    if pose == 19:
        x, y = s * (5 - side), -16 if near else -11
    if pose == 20:
        x, y = s * 11, -24
    if pose == 21 and near:
        x, y = 12, -18
    if pose == 22:
        x, y = s * 11, -19
    if pose == 23 and near:
        x, y = 13, -23
    elbow = (x + shoulder) // 2 + s
    bend = (y - 18) // 2 + 1
    if pose in (5, 6, 7, 8, 18):
        bend = -13
        elbow -= 1 if stride * s > 0 else 0
    if pose in (10, 11, 12, 13, 20) and y <= -20:
        elbow, bend = s * 9, -19
    if pose == 21 and near:
        elbow, bend = 5, -17
    if pose == 23 and near:
        elbow, bend = 6, -18
    return shoulder, elbow, bend, x, y


def arms(d, c, pose, near):
    hands = c >= 11
    p = SKIN[c - 11] if hands else CLOTH[c]
    far = not near and d in (1, 2, 3)
    sx, ex, ey, x, y = joint(d, pose, near)
    if hands:
        if far and x < 5 and y < -10:
            return
        if d >= 3 and pose in (9, 14, 15, 16, 18):
            return
        if near and pose == 21:
            stamp(x - 2, y - 2, p, [".000..", "043330", "03200.", ".10..."])
        elif (pose in (10, 11, 23) and near) or pose == 20:
            stamp(x - 2, y - 2, p, [".0.0.", "04330", "04320", "03210", ".010."])
        elif pose == 22:
            stamp(x - 2, y - 1, p, [".4440", "03330", ".010."])
        else:
            stamp(
                x - 2,
                y - 2,
                p,
                (
                    [".00.", "0430", "0320", ".210", "..0."]
                    if not far
                    else [".00.", "0320", "0210", ".110", "..0."]
                ),
            )
    else:
        # Separate rounded shoulder and elbow shapes keep rolled cuffs
        # readable against the coat when the arm sweeps across the torso.
        level = 1 if far else 2
        line(INK, sx, -18, ex, ey, x, y, w=5)
        oval(sx - 2, -20, sx + 2, -16, INK)
        oval(ex - 2, ey - 2, ex + 2, ey + 2, INK)
        line(p[level], sx, -18, ex, ey, x, y, w=3)
        oval(sx - 1, -19, sx + 1, -17, p[level + 1])
        line(p[level + 1], sx - 1, -18, ex - 1, ey, x - 1, y)
        line(p[level + 2], sx - 1, -19, sx, -19)
        dot(ex - 1, ey, p[level + 2])
        if c in (1, 3, 5, 6, 9):
            xx = (x + ex) // 2
            yy = (y + ey) // 2
            if abs(x - ex) > abs(y - ey):
                line(CREAM, xx, yy - 1, xx, yy + 1)
            else:
                line(CREAM, xx - 1, yy, xx + 1, yy)
        if c in (2, 7, 8):
            dot(sx, -18, GOLD)


def body(d, c, pose):
    arms(d, c, pose, False)
    if c < 11:
        torso(d, c)
    arms(d, c, pose, True)


def prop(d, h):
    q = (0, 2, 4, 2, 0)[d]
    if h == 0:
        stamp(
            q - 5,
            -23,
            [INK, "#335e6e", "#55d6eb", "#a3fdff", CREAM],
            [".000.", "01320", "03320", "03220", "02210", "01410", ".000."],
        )
    if h == 1:
        stamp(
            q - 5,
            -23,
            [INK, "#a3453b", "#fb4e23", CREAM, GOLD],
            [".000.", "03330", "01210", "02420", "02210", "01310", ".000."],
        )
    if h == 2:
        stamp(
            q - 7,
            -23,
            [INK, "#a76821", GOLD, CREAM, PINK],
            [
                "...000...",
                "..02320..",
                ".0322320.",
                "022222220",
                "014441110",
                ".0111110.",
                "..00000..",
            ],
        )
    if h == 3:
        stamp(
            q - 5,
            -15,
            [INK, "#a76821", "#e1682f", CREAM, GOLD],
            [
                ".00000000.",
                "0444434440",
                "0222232220",
                "0333333330",
                "0122132110",
                "0111131110",
                ".00000000.",
            ],
        )
    if h == 4:
        x = -5 + q // 2
        line(INK, x, -32, x, -14, x + 2, -13, x + 3, -14, w=2)
        line("#b08795", x, -31, x, -15)
        dot(x + 2, -14, GOLD)
    if h == 5:
        poly(
            INK,
            -16,
            -29,
            -12,
            -34,
            -6,
            -37,
            -1,
            -38,
            2,
            -38,
            8,
            -36,
            13,
            -32,
            15,
            -29,
            15,
            -27,
            10,
            -28,
            6,
            -27,
            0,
            -28,
            -6,
            -27,
            -11,
            -28,
            -16,
            -27,
        )
        poly("#822c45", -15, -29, -10, -34, 0, -37, 7, -36, 12, -32, 14, -29)
        poly("#df6164", -12, -29, -8, -34, 0, -37, 7, -35, 10, -29)
        poly("#ff864b", -5, -29, -4, -34, 0, -37, 4, -33, 5, -29)
        for x in (-12, -5, 5, 12):
            line("#a3453b", x, -29, round(x * 0.54), -34, 0, -37)
        line(CREAM, -12, -32, -8, -34, -6, -34)
        line(GOLD, -15, -29, -10, -30, -5, -29, 0, -30, 5, -29, 10, -30, 14, -29)
        for x in (-14, -6, 6, 14):
            dot(x, -28, "#ffd4a7")
        box(-1, -39, 0, -38, INK)
        dot(-1, -38, GOLD)


def shadow():
    oval(-10, -6, 9, -1, (26, 17, 62, 79))
    oval(-8, -5, 7, -2, (12, 14, 37, 119))
    oval(-5, -4, 5, -2, (12, 14, 37, 145))


def accents(kind):
    if kind == 0:
        stamp(
            9,
            -32,
            [INK, CREAM, "#bae9df"],
            ["11111.", "..010.", "..10..", ".20...", "22222.", ".0000."],
        )
    if kind == 1:
        line(GOLD, -15, -27, -13, -26)
        line(CREAM, -14, -30, -12, -28)
        dot(-12, -32, GOLD)
    if kind == 2:
        stamp(
            10, -33, [INK, GOLD, CREAM], ["..2..", "..1..", "12221", ".121.", "..2.."]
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
