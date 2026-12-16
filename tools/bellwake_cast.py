"""Festival costumes for Bellwake Bay. Run from the repository root with Pillow.

Cells are 32 × 40 with the soles at (16, 36). Columns follow data/bellwake.json.
The rows are a resting pose, a leftward spell cast and a stagger. The eye line
is the pivot for each individually drawn headpiece.
"""

from pathlib import Path
from typing import NamedTuple

from PIL import Image, ImageColor, ImageDraw

import actors

SIZE = (32, 40)
IDLE, CAST, STAGGER = range(3)

# Dark fold to bright rim. These are direct swatches from the city palette.
INDIGO = "38275d 47366c 6352a2 968efd ccceff"
LILAC = "542062 633c73 905fa1 cd81bf ffc1f8"
PERSIMMON = "6a2631 a3453b e1682f fca055 ffe98d"
BRASS = "573452 784c25 c28952 fec367 fefb9a"
MINT = "1d3738 235755 308089 86e3b6 bae9df"
MOSS = "1d3738 2f6a54 4e7b38 8bcf7a dae4b0"
NAVY = "17254c 2d4463 3c5a8e 5188cb 98d4f6"
POPPY = "630b31 822c45 df6164 f67d8c f0b5c9"
ICE = "2d4463 0968a2 2b83c3 55d6eb ceffff"
JET = "0c0e25 2b2549 4f4770 5f8697 a2c1d5"
LINEN = "694f6a 916f80 c0baaa e6e9de fffadc"
FIRE = "630b31 a32731 fb4e23 fca055 fefb9a"


class Costume(NamedTuple):
    name: str
    skin: int
    iris: int
    coat: str
    hair: str
    lining: str


COSTUMES = (
    Costume("Vesper", 3, 4, INDIGO, JET, LILAC),
    Costume("Oona", 2, 2, PERSIMMON, POPPY, MOSS),
    Costume("Kiln", 4, 0, BRASS, LINEN, MINT),
    Costume("Purl", 0, 2, MINT, LILAC, POPPY),
    Costume("Crick", 1, 2, MOSS, BRASS, PERSIMMON),
    Costume("Flax", 3, 3, LINEN, JET, PERSIMMON),
    Costume("Morrow", 0, 1, NAVY, LINEN, INDIGO),
    Costume("Dot", 4, 3, POPPY, JET, MINT),
    Costume("Glaze", 1, 1, ICE, PERSIMMON, BRASS),
    Costume("Rook", 5, 0, JET, LINEN, POPPY),
    Costume("Solace", 4, 3, BRASS, LINEN, PERSIMMON),
    Costume("Nacre", 2, 2, MINT, JET, LINEN),
    Costume("Bramble", 3, 2, MOSS, MOSS, BRASS),
    Costume("Fig", 5, 4, LILAC, INDIGO, MOSS),
    Costume("Auric", 2, 3, BRASS, JET, NAVY),
    Costume("Thaw", 3, 1, ICE, LINEN, INDIGO),
    Costume("Cinder", 4, 5, FIRE, FIRE, BRASS),
)


class Ink:
    """Stamp connected color runs at integer coordinates around a movable pivot."""

    def __init__(self, costume):
        self.image = Image.new("RGBA", SIZE)
        self.pen = ImageDraw.Draw(self.image)
        self.x, self.y = 16, 14
        # I ink, K deepest shadow, g/G gold, w cream, f glass, r coral.
        self.colors = dict(
            I=actors.INK,
            K="#0c0e25",
            g=actors.GOLD,
            G="#ffe98d",
            w=actors.CREAM,
            y="#b9624f",
            f="#a3fdff",
            r="#ff6a59",
            p="#f89ba5",
        )
        for symbols, ramp in (
            ("abcde", costume.coat),
            ("12345", costume.hair),
            ("ijklm", costume.lining),
        ):
            self.colors.update(
                zip(symbols, ("#" + c for c in ramp.split()), strict=True)
            )
        self.colors.update(zip("uvz", actors.SKIN[costume.skin][2:5], strict=True))

    def stamp(self, x, y, *lines):
        """Top-left offset from the pivot. Dots leave previous layers intact."""
        for row, pixels in enumerate(lines):
            for col, mark in enumerate(pixels):
                if mark != ".":
                    self.pen.point(
                        (self.x + x + col, self.y + y + row), self.colors[mark]
                    )

    def line(self, mark, *points):
        self.pen.line([(self.x + x, self.y + y) for x, y in points], self.colors[mark])

    def oval(self, mark, x, y, rx, ry):
        x, y = x + self.x, y + self.y
        self.pen.ellipse(
            (x - rx, y - ry, x + rx, y + ry), self.colors[mark], outline=actors.INK
        )

    def star(self, x, y, glow):
        self.stamp(
            x - 1,
            y - 2,
            "." + glow + ".",
            "." + glow + ".",
            glow + "w" + glow,
            "." + glow + ".",
        )


def boots(pen, pose):
    # Front leg plants to cast. The other heel kicks back when hit.
    pen.x, pen.y = 16, 35
    for side, x, dy in (
        (-1, (-3, -6, -5)[pose], (0, 0, -3)[pose]),
        (1, (3, 4, 3)[pose], 0),
    ):
        knee = x + (1 if pose == CAST else 0)
        pen.oval("a", knee, dy - 5, 2, 4)
        pen.line("c", (knee, dy - 7), (knee, dy - 4))
        rows = ("IIIII.", "IgyyI.", "IabcaI", "IbcgdI", "IIIIII")
        if side < 0:
            rows = [line[::-1] for line in rows]
        pen.stamp(x - 2 - (side < 0), dy - 4, *rows)


def mantle(pen, name, grand):
    """Backs of the coats fan out behind both sleeves."""
    if name == "Vesper":
        for sign in (-1, 1):
            wing = (
                "....IIII",
                "..IIkdII",
                ".IjldciI",
                "IjllcciI",
                "IigebbiI",
                "IjyciiaI",
                ".IjaiiI.",
                "..IcdI..",
                "..IcaI..",
                ".IjdbI..",
                ".IieiI..",
                "..IbiI..",
                "...II...",
                "...I....",
            )
            pen.stamp(
                4 if sign == 1 else -12, 2, *(s if sign == 1 else s[::-1] for s in wing)
            )
    elif grand:
        pen.oval("a", 0, 11, 11, 8)
        pen.oval("b", 0, 10, 10, 8)
        for sign in (-1, 1):
            pen.line("d", (sign * 7, 7), (sign * 9, 11), (sign * 8, 15), (sign * 5, 17))
            pen.line("g", (sign * 8, 13), (sign * 7, 15), (sign * 4, 16))
            pen.stamp(sign * 7 - 2, 3, ".III.", "IgGgI", "IycyI", ".IgI.")
    elif name in ("Oona", "Flax", "Rook", "Morrow"):
        pen.stamp(
            4,
            6,
            "II.....III",
            "IkkIIIImmI",
            "IjklllkjI.",
            "IIjjkkkiI.",
            "..IIiiijjI",
            "....IIIIII",
        )
        pen.line("l", (6, 9), (9, 12), (11, 12))


def coat(pen, name, rank):
    pen.stamp(
        -6,
        5,
        "...IIIIIII...",
        ".IIggiiiigII.",
        "IcdjmwwmljdcI",
        "IddbkwwlkbccI",
        "IcbcagwgaabaI",
        ".IcbaigjabII.",
        ".IdcagwgbcaI.",
        ".IcaIIIIIIaI.",
        ".IIyggGgyyII.",
        ".IbcajkibcbI.",
        "IcdcIgliacbaI",
        "IggaIIIIaggcI",
        ".III....IIII.",
    )
    if rank:
        # Two rows of brass clasps and a colored sash mark the three fleets.
        pen.line("i", (-4, 8), (2, 14))
        pen.line("l", (-3, 8), (2, 13))
        for side in (-1, 1):
            for y in (9, 11):
                pen.stamp(3 * side, y, "g")
            pen.stamp(6 * side - 2, 6, ".III.", "IGwgI", "IyygI", ".I.I.")
        if rank == 2:
            pen.stamp(-2, 6, "gGGGg", "ygwgy", ".yky.", "..g..")
    elif name == "Kiln":
        pen.stamp(
            -4,
            7,
            "IkIIIIIjI",
            "IkkkkkkjI",
            "IljIIijkI",
            "IjIcwgjjI",
            "IjjIayijI",
            "IikkkkijI",
            "IIyyyyyII",
        )
    elif name == "Purl":
        pen.stamp(
            -4,
            8,
            "clcIkmkIe",
            "leliklkIc",
            "clcIikice",
            "IIIIIiIII",
            "kmkidcdIl",
            "ikiIcdcIe",
        )
    elif name in ("Oona", "Crick", "Flax"):
        pen.stamp(
            -5,
            6,
            "IkllmmmmlkI",
            ".IjklllkjI.",
            "..IIjklkI..",
            "....IllkI..",
            "....IkjI...",
            "....IyGI...",
        )
    elif name == "Morrow":
        pen.star(1, 10, "G")
    elif name == "Dot":
        pen.stamp(
            -4,
            10,
            ".IIIIIII.",
            "IgGGGGGgI",
            "IyryrrryI",
            "IccGcgccI",
            "IbGccgGbI",
            "IyyyyyyyI",
            ".IIIIIII.",
        )
    elif name == "Glaze":
        pen.stamp(
            -4, 10, "IjjkkkkjI", "IjjlldejI", "IkkggggjI", "IjyIjjIjI", "IijjiiijI"
        )
    elif name == "Rook":
        pen.stamp(
            -4, 7, "wwwaaaaII", "wwwIaIwwI", "aIgIwwwII", "aaaIwwwII", "aaaIwwwaI"
        )


def gesture(pen, pose, rank):
    """Loose sleeves, a planted cast and a two-handed recoil."""
    if pose == IDLE:
        left, right = (-7, 13), (7, 13)
    elif pose == CAST:
        left, right = (-10, 5), (8, 11)
    else:
        left, right = (-9, 7), (9, 5)
    for s, (x, y) in ((-1, left), (1, right)):
        ax, ay = 6 * s, 8
        for offset in range(-2, 3):
            pen.line("I", (ax + offset, ay - 1), (x + offset, y))
        for offset, color in enumerate("dcb", -1):
            pen.line(color, (ax + offset, ay), (x + offset, y))
        if rank:
            pen.stamp(ax - 2, 6, ".III.", "IGwgI", "IygyI", ".g.g.")
        pen.stamp(x - 2, y - 2, "IgygI", "IacaI", "IzvvI", "IvuI.", ".II..")


def head(pen, look, pose):
    """Shared city faces retain their original 2 × 3 eyes and ear highlights."""
    pen.oval("2", 0, -3, 9, 7)
    skin = actors.paint(actors.face, 0, look.skin)
    gaze = actors.paint(actors.eyes, 0, look.iris, 1 if pose == STAGGER else 0)
    for part in (skin, gaze):
        pen.image.alpha_composite(part, (pen.x - 16, pen.y - 14))
    pen.stamp(
        -8,
        -8,
        "...IIIII111III...",
        ".II23344433221II.",
        "I234544444333221I",
        "I244333344432221I",
        "I234332123321321I",
        "I23221.I221I.132I",
        "I321I...11...I23I",
        "I21I.....I....I2I",
        "I2I...........I2I",
        "I1I...........I1I",
        ".I.............I.",
    )
    # Single-pixel reflections on the brass earrings.
    pen.stamp(-9, 2, "gI", "Gy", ".I")
    pen.stamp(7, 2, "Ig", "yG", "I.")


def tide_choir(pen, name):
    draw = pen.stamp
    if name == "Vesper":
        # Indigo moth wings with painted eye spots and two curled antennae.
        draw(
            -11,
            -12,
            "IIIII..II.....II..IIIII",
            "ImlkiI..gI...Ig..IiklmI",
            "IlegkkI..g...g..IkkgelI",
            "IkyedikIIagIgaIIkideykI",
            ".IjidkkcbgGggbcckkdijI.",
            "..IiibccdywygdcbbiiiI..",
            "..IcdcbaaglggaabcccdI..",
            ".IgGgggggIIIgggggggGgI.",
            "..IIaaaII...IIaaaaaII..",
        )
        draw(-9, -2, "I3I", "I4I", "I32I", ".I21I", "..I1I", "..II.")
        draw(6, -2, ".I2I", ".I3I", ".I21", "I21I", "I1I.", ".II.")
    elif name == "Oona":
        for x in (-9, 9):
            pen.oval("2", x, -1, 3, 5)
            draw(
                x - 2,
                -4,
                ".444.",
                "45332",
                "34321",
                ".322.",
                "..21.",
                "..2..",
                "..g..",
                ".gGg.",
                "IIyII",
                "..G..",
            )
        # Cupped citrus blossom holding a single green leaf.
        draw(
            -6,
            -11,
            ".....III.III.",
            "..IIIclIIlmlI",
            ".IedcdeellkI.",
            "IedGcGdcgII..",
            "IddgwdcdccI..",
            "IcddGcdbbaI..",
            ".IccgccaII...",
            "..IIIII......",
        )
        draw(-3, 7, ".IIIII.", ".IgcgI.", "IgGgcgI", "IyyyyyI", "...G...")
    elif name == "Kiln":
        # A riveted boiler cap, exhaust pipes and a bushy silver moustache.
        draw(
            -10,
            -12,
            "....IIIII......III...",
            "....IeyyI.....IgdyI..",
            "....IbdbIIIIIIIbcbI..",
            "..IIcdcbddddddccbbII.",
            ".IcddegggdydddccccbaI",
            ".IdddgIrIgccccbcbbaaI",
            ".IcgdgIIIgdcggggggbaI",
            "Iggggcgggccccccccccgg",
            "IIaaabbbbbbbbaaaaaaII",
        )
        draw(
            -6,
            3,
            "..II11.11II..",
            ".15433234541.",
            "I4511III1154I",
            "11.1222221.11",
            "....I111I....",
        )
    elif name == "Purl":
        # Padded patchwork bonnet and dangling coils of wool.
        for side in (-1, 1):
            for y in (1, 4, 7):
                x = side * (8 if y != 4 else 9)
                pen.oval("3", x, y, 2, 2)
                draw(x - 1, y - 1, "54", "42")
            draw(side * 8 - 1, 8, "gGg", ".4.", ".1.")
        draw(
            -10,
            -11,
            ".....IIIIIIIIIII.....",
            "...IIdedcklkdedcII...",
            "..IedcdedklkdedcdkI..",
            ".IedcccdcklkdcdcllkI.",
            "IcccdeccceeedccccdcaI",
            "IggdgdedgdedgdggdgggI",
            "IbaabaaaabbabbbbaaaaI",
            ".IIIIIIIIIIIIIIIIIII.",
        )
        draw(5, -8, ".II.I.", "ImkImlI", "IlrrliI", ".IgyI.", "..IrI.")
    elif name == "Crick":
        # Rain hood with frog eyes perched high above its wearer's brows.
        pen.oval("c", 0, -7, 10, 4)
        for x in (-6, 6):
            draw(
                x - 3,
                -12,
                ".IIIII.",
                "IcdcdbI",
                "IdwKwdb",
                "IdwKKwI",
                "IcwwwcI",
                "IbcgcbI",
            )
            draw(
                x + (-4 if x < 0 else 1),
                -5,
                "IcdI",
                "IbdI",
                "IbccI",
                "IabcI",
                "IaabI",
                ".IacI",
                "..IaI",
            )
        draw(
            -10,
            -7,
            ".cdddddcccccdddcccca.",
            "IcceeeedddddddddddcaI",
            "IdeeeedeeedddddeeeadI",
            "IbabbcccccbbbbbbabaaI",
            ".IIIIIIIIIIIIIIIIII..",
        )
    elif name == "Flax":
        draw(
            -10,
            -13,
            "......IIIIIIIII......",
            "....IIccccddddcII....",
            "...IedcccdddcbbbII...",
            "..IddeeeddcbbbbcddI..",
            ".IccddeddbbccdeddcbaI",
            ".IdddcccccdeeddccbaaI",
            "IggccddeeeddcccbbaagI",
            "IkllkkgggggccccccjjkI",
            "IggggccccccccgggggggI",
            ".IIIbbcccbbbbbbbIIII.",
            "....IIIIIIIIIIII.....",
        )
        draw(-7, -10, ".I..I.", "IlelmI", "IggylI", ".IgI.", "..G..")
        draw(-6, 3, "...1111111...", "..122211221..", ".12I11111I21.", ".11......11..")
    elif name == "Morrow":
        # Crescent chartmaker's beret with a brass star chart.
        draw(
            -10,
            -12,
            "...IIIII.............",
            "..IgGII.IIIII........",
            ".IgGI.IIcdddcIII.....",
            "IgGIIdddcdcbbbcbII...",
            "IyGIcccbbbcdbdbcbII..",
            ".IygGggIbcbbbcbbabbI.",
            "..IIIIIbcbggcbbcbaaI.",
            ".IggggggggggggggggggI",
            ".IaaabbbbbbbbbbbbaaaI",
            "..IIIIIIIIIIIIIIIIII.",
        )
        pen.star(4, -9, "G")
        # Fine gold spectacles
        for x in (-4, 3):
            draw(x - 2, -2, ".III.", "I...I", "g...g", "y...y", ".ggg.")
        draw(-1, 0, "gg")
    elif name == "Dot":
        for x in (-8, 8):
            pen.oval("2", x, -7, 5, 5)
            draw(
                x - 3,
                -11,
                "..333..",
                ".343222",
                "3432222",
                "3322221",
                "3322211",
                "2222111",
                ".21111.",
            )
        draw(
            -10,
            -8,
            "...IIIIIIIIIIIIIII...",
            ".IIcccccccccbcbcbcII.",
            "IccwwcccwwcccwwcccbbI",
            "IcdwwddcwwcccwwcccbbI",
            "IcddccccccccccccccbaI",
            ".IbbbbbbbbbbbbbbbbII.",
            "..IIIIIIIIIIIIIIII...",
        )
        draw(5, -9, ".II.I.", "ImlImlI", "IklglkI", ".IgjgI.", ".IlIlI.")
    elif name == "Glaze":
        # Forged copper goggles with a blue furnace reflection in each lens.
        draw(
            -8,
            -12,
            "..II....I...II...",
            ".I34I.II4I.I41I..",
            ".I355I344II442II.",
            "I433334333332341I",
            "I334433332222221I",
            "I332222211111111I",
        )
        draw(
            -10,
            -7,
            "IjkjjjjjjkkkjjjjjjjjI",
            "IkllkkjkklljkjjkkjkkI",
            "IijjiiiiijjiiiiijiiiI",
        )
        for x in (-5, 5):
            draw(
                x - 4,
                -9,
                "..IIIII..",
                ".IggGggyI.",
                "IgIfffIgy",
                "IgIdedIky",
                "IgIedcIky",
                "IygIIIgyI",
                ".IggggyI.",
                "..IIIII..",
            )
        draw(
            -5,
            3,
            ".IIIIIIIII.",
            "IbaacdbabaI",
            "I1IackkaI1I",
            ".IabjjjbaI.",
            "..IIIIIII..",
        )
    elif name == "Rook":
        draw(
            -11,
            -12,
            ".I.........II.........I",
            ".IwI......IkwI.......I1I",
            ".IwwI....IkkkwI.....I1I",
            "..IwwIIIIIIkkIIIIII121I",
            "...IwwwaaaIkwIwwww221I.",
            "...IwwwaaaIkkIwwww221I.",
            "..IaaaawwwwIIaaaaawwwwI",
            "..IaaaawwwwIIaaaaawwwwI",
            "..IgggggggggggggggggggI",
            "...IIIIIIIIIIIIIIIIIII.",
        )
        draw(2, -1, "IIIII", "I...II", "I...III", ".I..II.", "..III..")
        draw(-10, -4, ".II.", "IwwI", "IwgI", "IgiI", ".II.")


def admiral(pen, name):
    # The three flag officers wear a common peaked cap with their own
    # crest, visor trim and collar. The middle lantern glows at every rank.
    draw = pen.stamp
    if name == "Solace":
        draw(
            -7,
            -13,
            "..I....I....I..",
            "..Ig..IGI..gI..",
            ".IgGIggGggIGgI.",
            "IggGwwwwwwwGggI",
            ".IggGGGGGGGggI.",
        )
        draw(
            -7,
            3,
            "....II...II....",
            "..I4541.1544I..",
            ".I44111111144I.",
            ".I51.12221.I5I.",
            "..I.I233321.I..",
            ".....13331.....",
            "......111......",
        )
    elif name == "Nacre":
        for side in (-1, 1):
            x = side * 8
            draw(
                x - 2,
                -2,
                ".I21I",
                "I343I",
                "I321I",
                ".I21I",
                "I244I",
                "I321I",
                ".I21I",
                "I343I",
                "I431I",
                ".I1I.",
                ".gwg.",
                "..g..",
            )
        draw(
            -6,
            -12,
            "..I.II.II.I..",
            ".IefedfdfeeI.",
            "IddefdfdfeedI",
            ".IcdedfdedcI.",
            "..IccdeeeccI.",
        )
    else:
        for s in (-1, 1):
            x = s * 8
            draw(
                x - 4,
                -12,
                "..II.I...",
                ".IdeIgI..",
                "IedcIyI..",
                ".IcgjIgI.",
                "..IeyydcI",
                ".IjgyIcI.",
                "..IccIgI.",
            )
        draw(
            -7,
            3,
            "1.12.......21.1",
            "12331.....13321",
            "I3432211122334I",
            ".I32333433323I.",
            ".I21333333312I.",
            "..I.I221221.I..",
            ".....I1I1I.....",
        )
    draw(
        -10,
        -9,
        "...IIIIIIIIIIIIIII...",
        "..IdedeeedccddddddI..",
        ".IdddwwwwwwwwwddccbI.",
        "IccdgdddgGggdggggccbI",
        ".IccayyygygyyyyyaccI.",
        "..IaaabbbbbbbbaaaaI..",
        "..IgggggggggggggggI..",
        "...IIIIIIIIIIIIIII...",
    )
    draw(-2, -9, ".III.", "IgGgI", "IgwyI", "IygyI", ".III.")


def emperor(pen, name):
    draw = pen.stamp
    if name == "Fig":
        # A cluster of dark plums and a pale, leaf-shaped nape.
        for s in (-1, 1):
            for y in (-5, -2, 1, 4):
                x = s * (10 if y in (-2, 1) else 8)
                pen.oval("2", x, y, 3, 3)
                draw(x - 2, y - 2, ".44.", "4322", "3221", "2211")
        draw(
            -10,
            -13,
            "....III....II........",
            "...IlmlI..IIkIIIII...",
            "..IklmmlI.IklmmllkI..",
            "..IIklmlgImlkkkIII...",
            "....IIIggyjIII.......",
            ".IgIIIIIgGgIIIIIgI...",
            ".IygdggIgGgIggdgyI...",
            ".IygdegggGgggedgyI...",
            "..IyggccdeccgggyI....",
            "...IIyyyyyyyyyII.....",
        )
        draw(-2, -7, ".III.", "IgkgI", "IgmgI", ".IgI.", "..I..")
    elif name == "Auric":
        for x in (-9, 9):
            draw(
                x - 3,
                -7,
                "..III..",
                ".IgGgI.",
                "IgggyyI",
                "IybccyI",
                "IygddyI",
                "IygdcyI",
                ".IyyyI.",
                "..IgI..",
                "..IyI..",
                "...g...",
            )
        draw(
            -8,
            -13,
            "...IIIIIIIIIII...",
            "..IgddeggggyycI..",
            "..IcdlddajjjjcI..",
            "..IcdlddajjjjcI..",
            ".IgggggggggggyyI.",
            ".IabbbbbbbbaaaaI.",
            "IggdggggggggggggI",
            "IyyyyyyyyyyyyyyyI",
        )
        draw(
            -4,
            -11,
            "..IIIII..",
            ".IgggggI.",
            "IgwwIwwgI",
            "IgGwIgwgI",
            "IgGwIIwgI",
            "IgGwwwGgI",
            ".IgggggI.",
            "..IIIII..",
        )
        draw(
            -7,
            3,
            "I....II.II....I",
            "IgIIgdg.gdgIIgI",
            "IggggycIcyggggI",
            ".IyIIyygyyIIyI.",
            ".....IIgII.....",
        )
    elif name == "Thaw":
        for s in (-1, 1):
            draw(
                8 * s - 3,
                -7,
                ".I4I..",
                "I554I.",
                "I344I.",
                "I244I.",
                "I344I.",
                "I4321I",
                "I4321I",
                "I3221I",
                ".I432I",
                ".I431I",
                ".I331I",
                "..I21I",
                "..I11I",
                "...II.",
                "...I..",
            )
        draw(
            -11,
            -13,
            "...........I...........",
            ".....I....IeI....I.....",
            ".I..IeI...IedI..IeI..I.",
            ".IeIIfdI.IefcI.IefIIeI.",
            ".IedIecIIdfdcIIdecIddI.",
            "..IedeedcedcceedcddcI..",
            "..IcccddeeedeedddcbaI..",
            "...IcbbbbdedbbbbbacI...",
            "...IggggggIggggggggI...",
            "....IIIIII.IIIIIIII....",
        )
        pen.star(0, -6, "f")
        draw(
            -5,
            3,
            ".2........2",
            ".I4..222.I4",
            ".I34333334I",
            "..I354443I.",
            "...I3432I..",
            "....I31I...",
            ".....I.....",
        )
    elif name == "Cinder":
        for s in (-1, 1):
            x = s * 9
            draw(
                x - 3,
                -9,
                "..I....",
                "..IcI..",
                ".IcdI..",
                ".IddI..",
                "IcdcII.",
                "IcecdcI",
                "IcdedcI",
                ".IcddI.",
                ".IbccI.",
                "..IbI..",
            )
        draw(
            -10,
            -13,
            "......I.....I........",
            ".....IcI...IdI...I...",
            "..I..IdcI.IedI..IcI..",
            "..IcIIedcIddcI.IcdI..",
            "..IdcddedcdecIIdedI..",
            ".IceddeeddddccedddcI.",
            ".IcdccddcddccdddccbI.",
            "..IggggggddgggggggI..",
            "..IbbbbIgGgIbbbbbbI..",
            "...IgggggygggggggI...",
            "....IIIIIIIIIIIII....",
        )
        draw(
            -7,
            3,
            "I...11..11....I",
            "I2323322333223I",
            ".I34433333443I.",
            "..I343444343I..",
            "...I2224322I...",
            "....I11c11I....",
            ".......I.......",
        )


def flourish(pen, rank):
    """The last fraction of the sweep passes in front of the loose sleeve."""
    pen.stamp(
        -11,
        6,
        ".IIIIIIII...",
        "IzzvIgccIII.",
        "IzvvIgcbbcbI",
        "IuvuIgaabccI",
        ".IIIIIaaIII.",
    )
    # The Choir leaves a wave in the air. Officers trace a lantern in the
    # spray and the monarchs split the wave into two horns of flame or ice.
    pen.stamp(
        -14,
        -1,
        "....c..",
        "...d...",
        "...e...",
        "..ec...",
        ".dec...",
        ".ed....",
        ".ec....",
        ".ew....",
        "..d....",
        "..ed...",
        "...ed..",
        "....ecd",
        ".....dd",
        ".......",
        "..d..c.",
    )
    pen.star(-12, 6, "m")
    if rank == 1:
        pen.stamp(-13, -5, "..g..", ".ggg.", "gGgGg", "ggegG", ".yGy.", "..g..")
        pen.star(-8, 13, "G")
    if rank == 2:
        pen.stamp(
            -14,
            -6,
            ".d....",
            "..ed..",
            "..dec.",
            ".cdc..",
            ".ed...",
            ".ec...",
            ".d...d",
        )
        pen.stamp(
            -14,
            10,
            "..e....",
            "...d...",
            ".c..ed.",
            ".de..de",
            "..de..d",
            "...dd..",
            ".....c.",
        )
        pen.star(-12, -1, "e")


def frame(look, index, pose):
    pen = Ink(look)
    rank = int(index >= 10) + int(index >= 13)
    boots(pen, pose)
    pen.x, pen.y = ((16, 14), (15, 15), (17, 15))[pose]
    mantle(pen, look.name, rank)
    coat(pen, look.name, rank)
    gesture(pen, pose, rank)
    pen.x, pen.y = ((16, 14), (14, 15), (17, 15))[pose]
    head(pen, look, pose)
    (tide_choir, admiral, emperor)[rank](pen, look.name)
    if pose == CAST:
        flourish(pen, rank)
    elif pose == STAGGER:
        pen.star(-14, -7, "G")
        pen.star(-10, -11, "w")
        pen.stamp(-15, 0, "d.", ".e")
        pen.stamp(
            -7, 7, "..IIIIIII", ".IdcgyvzI", "IccbgvvI.", "IabaIII..", ".III....."
        )
    return pen.image


def build():
    sheet = Image.new("RGBA", (SIZE[0] * len(COSTUMES), SIZE[1] * 3))
    for index, look in enumerate(COSTUMES):
        for pose in (IDLE, CAST, STAGGER):
            image = frame(look, index, pose)
            left, top, right, bottom = image.getbbox()
            assert left > 0 and right < SIZE[0] and top > 0 and bottom == 36, (
                look.name,
                pose,
            )
            sheet.paste(image, (index * SIZE[0], pose * SIZE[1]))
    colors = {ImageColor.getrgb(c) for c in Path("art/palette.hex").read_text().split()}
    for _, (r, g, b, a) in sheet.getcolors(65536):
        assert not a or (a == 255 and (r, g, b) in colors), (r, g, b, a)
    sheet.save("art/bellwake_cast.png")


if __name__ == "__main__":
    build()
