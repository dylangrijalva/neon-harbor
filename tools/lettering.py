"""Platform lettering. Each hex digit is one scanline of a 1–4 px letter.

Five-pixel letters use integer tuples. The bearing and 12 px cells match the
Unicode fallback in the importer. The extra rows hold accents and descenders.
"""

from unicodedata import normalize

FACE = {
    "A": "699f999",
    "B": "e99e99e",
    "C": "7888887",
    "D": "e99999e",
    "E": "f88e88f",
    "F": "f88e888",
    "G": "788b997",
    "H": "999f999",
    "I": "7222227",
    "J": "7111152",
    "K": "99aca99",
    "L": "888888f",
    "M": (17, 27, 21, 21, 17, 17, 17),
    "N": "9ddbb99",
    "O": "6999996",
    "P": "e99e888",
    "Q": "69999a5",
    "R": "e99ea99",
    "S": "788611e",
    "T": (31, 4, 4, 4, 4, 4, 4),
    "U": "9999996",
    "V": (17, 17, 17, 10, 10, 4, 4),
    "W": (17, 17, 17, 21, 21, 21, 10),
    "X": (17, 17, 10, 4, 10, 17, 17),
    "Y": (17, 17, 10, 4, 4, 4, 4),
    "Z": "f11248f",
    "a": "0031757",
    "b": "4465556",
    "c": "0034443",
    "d": "1135553",
    "e": "0025743",
    "f": "324e444",
    "g": "0035553116",
    "h": "4465555",
    "i": "1011111",
    "j": "1011111112",
    "k": "4455655",
    "l": "2222221",
    "m": (0, 0, 26, 21, 21, 21, 21),
    "n": "0065555",
    "o": "0025552",
    "p": "006555644",
    "q": "003555311",
    "r": "0056444",
    "s": "0034216",
    "t": "2272221",
    "u": "0055553",
    "v": "0055552",
    "w": (0, 0, 17, 17, 21, 21, 10),
    "x": "0055255",
    "y": "005555316",
    "z": "0071247",
    "0": "699bd96",
    "1": "2622227",
    "2": "691248f",
    "3": "e11611e",
    "4": "11359f1",
    "5": "f88e11e",
    "6": "688e996",
    "7": "f112244",
    "8": "6996996",
    "9": "6997116",
    "!": "1111101",
    '"': "555",
    "#": (10, 31, 10, 10, 31, 10, 0),
    "$": "27a671e4",
    "%": (24, 25, 2, 4, 8, 19, 3),
    "&": "69a49a5",
    "'": "11",
    "(": "1222221",
    ")": "2111112",
    "*": "0052725",
    "+": "0002720",
    ",": "00000112",
    "-": "0007000",
    ".": "0000001",
    "/": "1122244",
    ":": "0010010",
    ";": "00100112",
    "<": "0012421",
    "=": "00f0f00",
    ">": "0042124",
    "?": "6912404",
    "@": (14, 17, 23, 21, 23, 16, 14),
    "[": "3222223",
    "\\": "4422211",
    "]": "3111113",
    "^": "2500000",
    "_": "000000f",
    "`": "2100000",
    "{": "3224223",
    "|": "1111111",
    "}": "6221226",
    "~": "005a000",
    "¿": "2024152",
    "¡": "1011111",
    "·": "0001000",
    "…": (0, 0, 0, 0, 0, 0, 21),
    "°": "2520000",
    "–": "000f000",
    "’": "1120000",
    "‘": "2110000",
}
ACCENTS = {
    "\u0300": (2, 1),
    "\u0301": (1, 2),
    "\u0302": (2, 5),
    "\u0303": (5, 10),
    "\u0308": (5, 0),
    "\u030a": (2, 5),
    "\u0304": (7, 0),
    "\u030c": (5, 2),
    "\u0307": (2, 0),
    "\u0306": (5, 2),
}


def draw_lettering(glyphs, points, widths):
    """Write original station type into fresh cells, preserving the fallback."""
    for index, code in enumerate(points):
        letter = chr(code)
        if letter not in FACE:
            form = normalize("NFD", letter)
            if len(form) != 2 or form[0] not in FACE or form[1] not in ACCENTS:
                continue
            letter, accent = form
        else:
            accent = None
        pattern = FACE[letter]
        rows = (
            [int(row, 16) for row in pattern]
            if isinstance(pattern, str)
            else list(pattern)
        )
        width = max(rows).bit_length()
        if accent:
            if letter == "i":
                rows = [0, 0, 2, 2, 2, 2, 2]
            if rows[:2] == [0, 0]:
                rows = rows[2:]
            rows = [*ACCENTS[accent], *rows]
            width = max(rows).bit_length()
        x, y = index % 16 * 12, index // 16 * 12
        glyphs.paste((0, 0, 0, 0), (x, y, x + 12, y + 12))
        start = 0 if accent else 1
        for j, bits in enumerate(rows):
            for i in range(width):
                if bits & (1 << (width - i - 1)):
                    glyphs.putpixel((x + 1 + i, y + start + j), (249, 255, 253, 255))
        widths[index] = width + 1
