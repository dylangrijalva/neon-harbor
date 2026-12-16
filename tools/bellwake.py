"""Bellwake Bay • the festival ship Moondial, moored just outside Old Harbor.

The three gathering lanes sit at y = 83, 145 and 202. All the fighters,
the player and the boarding prompt belong to the room, never the tiles.
"""

from math import cos, pi, sin

from lofts_art import ART, Paint, blue, brass, copper, deep, ink, jade, oak, red


class Moondial(Paint):
    def __init__(self):
        super().__init__(840, 3)

    def harbor(self):
        # The sun touches the rim of a distant island behind the mizzen.
        for y, color in [(0, 132), (5, 159), (11, 170), (18, 208), (23, 227)]:
            self.r(color, 0, y, 479, 30)
        self.e(226, 307, 16, 15)
        self.e(243, 307, 16, 12)
        self.e(254, 307, 16, 10)
        for x, y, width in [(82, 3, 56), (124, 16, 31), (245, 6, 49), (315, 17, 61)]:
            self.r(192, x, y, x + width, y + 2)
            self.l(243, x - 6, y + 2, x + width + 12, y + 2)
            for start, size in [(3, 5), (10, 9), (18, 6)]:
                self.e(192, x + start, y, size, size // 2)
            self.l(208, x + 7, y + 4, x + width - 3, y + 4)
        # The lit sides of the towers face the water.
        for start, end in [(0, 176), (192, 222), (342, 480)]:
            for x in range(start, end, 6):
                y = self.i(15, 24)
                self.r(74, x, y, x + 5, 28)
                self.l(118, x + 5, y, x + 5, 26)
                if self.i(0, 2) == 0:
                    self.l(74, x + 3, y - 4, x + 3, y)
                if self.i(0, 3) == 0:
                    self.l(227, x + 1, y + 1, x + 2, y + 1)
        self.p(53, 0, 27, 0, 14, 131, 23, 149, 19, 180, 27)
        self.p(91, 298, 28, 336, 22, 360, 23, 395, 13, 479, 27)
        self.r(101, 0, 27, 479, 269)
        self.r(55, 0, 35, 479, 269)
        self.r(64, 0, 45, 479, 269)
        for _ in range(255):
            x = self.i(0, 479)
            y = self.i(28, 57)
            width = self.i(3, 18)
            if abs(x - 304) < self.i(6, 19):
                color = self.pick([243, 227, 170, 226])
            else:
                color = self.pick([77, 146, 101, 164, 45])
            self.l(color, x, y, x + width, y)
        for x, y in [(179, 9), (190, 6), (271, 15), (282, 10)]:
            self.l(40, x - 3, y - 1, x, y + 1, x + 2, y - 1, x + 4, y - 1)
        for x, y in [(124, 39), (198, 34), (334, 41)]:
            self.p(20, x - 12, y, x + 10, y, x + 6, y + 3, x - 8, y + 3)
            self.l(208, x - 9, y + 1, x + 5, y + 1)
            self.l(40, x, y - 23, x, y)
            self.p(210, x - 1, y - 20, x - 9, y - 2, x - 1, y - 3)
            self.p(243, x + 2, y - 16, x + 8, y - 3, x + 2, y - 3)
            self.l(116, x + 1, y - 22, x + 8, y - 21, x + 1, y - 20)

    def rigging(self, side):
        # A pair of cutaway lateen sails frames the view beyond the rail.
        def x(u):
            return u if side == 1 else 479 - u

        def panel(c, *points):
            self.p(c, *(x(k) if i % 2 == 0 else k for i, k in enumerate(points)))

        panel(ink, 14, -2, 142, -2, 108, 15, 70, 27, 31, 41, 14, 47)
        panel(210, 19, -2, 136, -2, 100, 13, 69, 23, 18, 44)
        panel(243, 28, -2, 115, -2, 77, 13, 49, 21, 30, 31)
        panel(254, 48, -2, 108, -2, 72, 10, 52, 16)
        panel(116, 25, -2, 41, -2, 27, 25, 23, 38)
        panel(80, 48, 21, 94, 8, 123, -1, 100, 12, 63, 24, 35, 36)
        panel(156, 55, 20, 87, 11, 63, 22, 47, 27)
        for u, v in [(29, 0), (61, 0), (90, 0)]:
            self.l(161, x(u + 12), v, x(u), {29: 35, 61: 24, 90: 14}[u])
        for u in (33, 87, 139):
            self.cord(x(u), -4, x(15), 51, 7, ink, 2)
            self.cord(x(u), -4, x(15), 50, 7, 184)

        # Pennants hang clear of the sailors' heads and the central bell.
        self.cord(x(19), -9, 240, 1, 27, ink, 2)
        self.cord(x(19), -10, 240, 0, 27, 207)
        for i in range(12):
            t = (i + 1) / 13
            u, v = x(round(19 + 221 * t)), round(-9 + 10 * t + 108 * t * (1 - t))
            fabric = [red, brass, jade, blue][(i + side) % 4]
            h = self.i(8, 12)
            self.p(ink, u - 6, v, u + 6, v, u - 2, v + h + 1)
            self.p(fabric[4], u - 4, v, u + 4, v, u - 2, v + h - 1)
            self.p(fabric[5], u - 4, v, u, v, u - 2, v + h - 2)
            self.l(243, u - 4, v + 2, u + 3, v + 2)

    def bell(self):
        # The same four-point star is hammered into the bell and the compass.
        x = 240
        self.r(ink, x - 5, -1, x + 5, 20)
        self.r(93, x - 3, -1, x + 3, 18)
        self.e(ink, x, 23, 22)
        self.e(104, x, 23, 20)
        self.e(226, x, 22, 19)
        self.e(20, x, 23, 18)
        self.e(24, x, 23, 16)
        self.e(44, x, 24, 14)
        for i in range(12):
            angle = i * pi / 6
            self.e(208, x + round(cos(angle) * 20), 23 + round(sin(angle) * 20), 1)
        self.e(ink, x, 35, 4)
        self.e(164, x, 35, 3)
        self.e(246, x - 1, 35, 1)
        self.bevel(brass, 236, 7, 244, 16)
        self.e(ink, x, 21, 10)
        self.e(164, x, 21, 9)
        self.p(ink, 230, 21, 250, 21, 251, 27, 255, 33, 225, 33, 229, 27)
        self.p(164, 231, 20, 249, 20, 250, 27, 253, 32, 227, 32, 230, 27)
        self.p(135, 244, 13, 249, 19, 250, 28, 252, 30, 245, 30)
        self.p(226, 234, 15, 241, 13, 237, 17, 235, 26, 230, 28)
        self.r(104, 229, 28, 251, 29)
        self.l(247, 229, 30, 251, 30)
        self.l(254, 231, 31, 238, 31)
        self.p(
            93, 240, 17, 242, 21, 245, 22, 242, 23, 240, 27, 238, 23, 235, 22, 238, 21
        )
        self.star(x, 22, 254)
        self.arc(254, x, 23, 19, 19, 194, 266)
        self.star(226, 9, 254)
        self.light(x - 2, 19, 26, 26, tone=2, power=0.72)

    def deck(self):
        self.r(26, 0, 60, 479, 269)
        # Stagger scarf joints. Thin growth rings follow the grain of each
        # board. Leave the middle of most boards quiet for character feet.
        for row, y in enumerate(range(61, 270, 9)):
            x = -self.i(1, 54)
            while x < 480:
                w = self.pick((48, 56, 66, 82))
                color = self.pick([93, 93, 93, 93, 93, 70, 113])
                if row < 2:
                    color = 70
                self.r(color, x, y, x + w - 2, y + 7)
                self.l(127 if color == 93 else 93, x + 1, y, x + w - 3, y)
                self.l(70, x + 1, y + 7, x + w - 2, y + 7)
                self.l(43, x + w - 2, y + 1, x + w - 2, y + 7)
                tx = x + self.i(4, w - 27)
                ty = y + self.i(2, 5)
                self.l(70, tx, ty, tx + 8, ty, tx + 12, ty + 1, tx + 19, ty + 1)
                if self.i(0, 3) == 0:
                    self.l(127, tx + 10, ty, tx + 16, ty)
                    self.l(43, tx + 10, ty + 1, tx + 13, ty + 1)
                if row > 1:
                    self.l(43, x + 2, y + 3, x + 3, y + 3)
                    self.l(127, x + 2, y + 4, x + 3, y + 4)
                x += w

    def compass(self):
        # Project a circular brass-and-verdigris wind rose onto the deck.
        # The paint is thin enough to reveal every plank joint below it.
        cx, cy = 240, 153
        wood = self.im.copy()

        def point(i, radius):
            angle = i * pi / 4
            return cx + round(radius * cos(angle)), cy + round(
                radius * 0.54 * sin(angle)
            )

        def star(i, tip, width, reach, a, b):
            outer = point(i, tip)
            center = point(i, reach)
            left, right = point(i + width, reach + 10), point(i - width, reach + 10)
            self.p(a, *outer, *left, *center)
            self.p(b, *outer, *right, *center)
            self.l(43, *left, *outer, *right)

        for radius, color in [
            (127, 43),
            (125, 154),
            (122, 43),
            (120, 44),
            (111, 43),
            (109, 141),
            (106, 43),
            (104, 70),
        ]:
            self.e(color, cx, cy, radius, round(radius * 0.54))
        for i in range(64):
            self.l(
                161 if i % 4 == 0 else 77, *point(i / 8, 113), *point(i / 8, 119), w=2
            )
        for i in range(8):
            self.l(93, *point(i, 102), *point(i + 2, 102))
            self.l(43, *point(i + 0.5, 102), *point(i + 2.5, 102))
            if i % 2:
                star(i, 92, 0.47, 26, 113, 93)
            self.e(43, *point(i, 116), 8, 5)
            self.e(154, *point(i, 116), 6, 4)
            self.e(70, *point(i, 116), 4, 2)
        self.e(43, cx, cy, 60, 33, True)
        self.e(127, cx, cy, 57, 31, True)
        for i in range(0, 8, 2):
            star(i, 116, 0.62, 13, 116 if i == 6 else 77, 154)
        self.e(43, cx, cy, 25, 14)
        self.e(141, cx, cy, 22, 12)
        self.e(44, cx, cy, 19, 10)
        self.e(77, cx, cy, 15, 8)

        # Scuffs reveal timber along plank joints and on the walk to the bow.
        for y in range(87, 226, 9):
            self.im.paste(wood.crop((104, y, 376, y + 1)), (104, y))
        for _ in range(55):
            x, y = self.i(121, 354), self.i(91, 215)
            self.im.paste(wood.crop((x, y, x + self.i(2, 9), y + 1)), (x, y))

    def bulwarks(self):
        for x in range(16, 478, 32):
            self.bevel(oak, x - 4, 44, x + 4, 64)
            self.r(104, x - 4, 47, x + 4, 48)
            self.r(207, x - 3, 47, x, 47)
        self.bevel(jade, 0, 52, 479, 64)
        self.bevel(oak, 0, 47, 479, 53)
        self.l(184, 4, 48, 474, 48)
        self.l(141, 4, 60, 474, 60)
        for x in range(16, 478, 32):
            self.bevel(brass, x - 4, 45, x + 4, 53)
            self.nail(x, 49)
            self.l(ink, x + 1, 55, x + 4, 65)
            self.r(23, x + 10, 55, x + 21, 58)
            self.l(77, x + 11, 58, x + 20, 58)
        for x in (13, 466):
            self.bevel(oak, x - 6, -3, x + 6, 68)
            self.bevel(brass, x - 9, 40, x + 9, 48)
            self.bevel(brass, x - 10, 55, x + 10, 65)
            for y in range(4, 40, 4):
                self.l(43, x - 6, y, x + 6, y - 1, w=3)
                self.l(161, x - 5, y - 1, x + 3, y - 2)
            self.bevel(jade, x - 9, 66, x + 9, 244)
            self.bevel(oak, x - 5, 69, x + 5, 244)
            for y in (70, 114, 170, 220):
                self.bevel(brass, x - 8, y, x + 8, y + 12)
                self.nail(x + 4, y + 5)
                self.nail(x - 4, y + 5)
            for y in (89, 145, 201):
                self.bevel(blue, x - 10, y - 4, x + 10, y + 12)
                self.lantern(x, y - 4, s=7, kind=1, hanging=False)
                self.light(x, y - 4, 27, 21, tone=1, power=0.74)
        # A pair of broad painted trim lines follows the length of the keel.
        for x in (83, 396):
            self.l(43, x - 2, 65, x - 2, 245)
            self.r(70, x - 1, 65, x + 3, 244)
            self.l(43, x + 4, 65, x + 4, 245)
            self.l(127, x, 65, x, 243)
            for y in range(79, 245, 45):
                self.bevel(brass, x - 3, y - 2, x + 5, y + 3)
                self.l(43, x, y, x + 2, y)
        # Cast shadows from the far side of the stays. Keep them attached to
        # the same deck landmarks when the clock or weather changes.
        self.cast_shadow(3, 23, 65, 458, 65, 453, 69, 24, 69)
        self.cast_shadow(4, 23, 68, 83, 68, 21, 165)
        self.cast_shadow(3, 23, 202, 23, 193, 124, 66, 132, 66)
        self.cast_shadow(3, 457, 68, 407, 68, 456, 133)
        self.cast_shadow(3, 456, 162, 456, 156, 381, 66, 375, 66)
        self.cast_shadow(4, 0, 203, 93, 249, 0, 250)
        self.cast_shadow(4, 480, 199, 395, 247, 480, 248)

    def capstan(self, x):
        # A broad iron base exactly covers the two solid tiles at this corner.
        y = 232
        self.e(43, x - 3, y + 4, 22, 7)
        self.bevel(blue, x - 16, 225, x + 15, 239)
        for dx in (-12, 11):
            self.nail(x + dx, 235)
        self.e(ink, x, y - 1, 15, 6)
        self.e(44, x, y - 3, 14, 5)
        self.e(77, x, y - 4, 14, 5, True)
        self.r(ink, x - 10, 213, x + 10, 230)
        for v in (229, 226, 223, 220):
            self.e(26, x, v, 12, 4)
            self.e(93, x, v - 1, 11, 4)
            self.arc(161, x, v - 2, 11, 4, 30, 162)
            self.arc(207, x, v - 2, 11, 4, 102, 142)
        self.bevel(copper, x - 12, 212, x + 12, 219)
        self.e(ink, x, 212, 14, 6)
        self.e(104, x, 212, 13, 5)
        self.e(184, x, 211, 13, 5)
        self.e(43, x, 211, 10, 4)
        self.e(66, x, 211, 9, 3)
        self.e(ink, x, 210, 5, 3)
        self.e(226, x, 209, 4, 2)
        self.l(254, x - 2, 208, x + 1, 208)

    def gangplank(self):
        self.r(deep, 0, 245, 479, 269)
        self.r(64, 0, 251, 479, 269)
        for x in range(0, 470, 12):
            y = self.i(254, 268)
            self.l(77, x, y, x + self.i(4, 21), y)
        for x in (0, 264):
            self.bevel(jade, x, 245, x + 215, 262)
            self.l(122, x + 3, 248, x + 212, 248)
            for u in range(x + 8, x + 214, 17):
                self.l(23, u, 251, u + 5, 259, u + 10, 251)
            self.bevel(oak, x, 238, x + 215, 247)
            for u in range(x + 12, x + 214, 48):
                self.bevel(brass, u - 4, 238, u + 4, 247)
                self.nail(u, 242)
        self.r(ink, 207, 244, 273, 269)
        for y in (245, 253, 261, 269):
            self.r(93, 210, y, 270, y + 6)
            self.l(154, 210, y, 270, y)
            self.l(70, 210, y + 6, 270, y + 6)
            self.l(113, 233, y + 2, 243, y + 2)
            for x in (218, 261):
                self.nail(x, y + 3)
        for x in (207, 273):
            self.bevel(oak, x - 3, 244, x + 3, 272)
            self.bevel(brass, x - 6, 231, x + 6, 247)
            self.bevel(jade, x - 5, 226, x + 5, 241)
            self.lantern(x, 225, s=6, kind=1, hanging=False)
            self.light(x, 225, 25, 24, tone=2, power=0.7)
        # Gold chevrons lead back down to the ferry at the bottom of the frame.
        for y in (235, 240):
            self.l(43, 234, y, 240, y + 3, 246, y, w=3)
            self.l(207, 234, y - 1, 240, y + 2, 246, y - 1, w=2)

    def lifebelt(self, x):
        """A canvas float lashed to the outside of the bulwark."""
        for offset in (-1, 1):
            a, b = x + offset * 10, x + offset * 54
            self.cord(a, 248, b, 242, 11, ink, 3)
            self.cord(a, 247, b, 241, 11, 184)
            self.r(ink, b - 2, 239, b + 2, 245)
            self.r(127, b - 1, 239, b + 1, 244)
            self.l(207, b - 1, 239, b - 1, 243)
        self.arc(ink, x, 250, 15, 14, 0, 360, 8)
        self.arc(79, x, 250, 14, 13, 0, 360, 6)
        self.arc(134, x, 249, 14, 12, 0, 360, 5)
        for a in (30, 120, 210, 300):
            self.arc(176, x, 250, 14, 13, a, a + 30, 6)
            self.arc(248, x, 249, 14, 12, a, a + 30, 5)
        self.arc(243, x, 249, 14, 12, 191, 286)
        self.arc(207, x, 249, 11, 9, 43, 154)

    def paint(self):
        self.harbor()
        self.rigging(-1)
        self.rigging(1)
        self.bell()
        self.deck()
        self.compass()
        self.bulwarks()
        self.gangplank()
        self.capstan(48)
        self.capstan(432)
        self.lifebelt(120)
        self.lifebelt(360)
        return self.finish()


if __name__ == "__main__":
    Moondial().paint().save(ART / "bellwake.png")
