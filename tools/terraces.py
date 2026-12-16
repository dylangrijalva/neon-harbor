"""Paint the public overlooks on new native grids, one per district."""

from math import sin, cos, pi
from PIL import Image
from lofts_art import (
    Paint,
    ART,
    ink,
    deep,
    oak,
    bronze,
    blue,
    slate,
    pine,
    jade,
    red,
    rose,
    plum,
    moss,
    leaf,
    paper,
    brass,
    copper,
    lilac,
)


class Deck(Paint):
    def __init__(self, d):
        super().__init__(d + 597, d)
        self.t = (oak, copper, lilac, oak, pine, moss, brass, blue)[d]
        self.stone = (plum, slate, blue, oak, jade, pine, oak, slate)[d]

    def truss(self, x, y, u, v, t, step=12):
        if u - x > v - y:
            for a in range(x, u - step + 1, step):
                self.l(t[1], a, y, a + step, v, a + step, y, a, v, w=3)
                self.l(t[4], a, y, a + step, v, a + step, y, a, v)
            for b in (y, v):
                self.r(t[1], x, b - 2, u, b + 2)
                self.l(t[5], x, b - 1, u, b - 1)
                for a in range(x + 4, u, step):
                    self.dot(t[2], a, b)
        else:
            for b in range(y, v - step + 1, step):
                self.l(t[1], x, b, u, b + step, x, b + step, u, b, w=3)
                self.l(t[4], x, b, u, b + step, x, b + step, u, b)
            for a in (x, u):
                self.r(t[1], a - 2, y, a + 2, v)
                self.l(t[4], a - 1, y, a - 1, v)
                for b in range(y + 4, v, step):
                    self.dot(t[5], a, b)

    def pole(self, x, y, h, t=None, s=8, lit=True):
        t = t or self.t
        self.bevel(t, x - s, y - h, x + s, y)
        self.bevel(t, x - s - 2, y - 6, x + s + 2, y)
        self.bevel(t, x - s - 2, y - h, x + s + 2, y - h + 6)
        self.l(t[5], x - s + 2, y - h + 8, x - s + 2, y - 8)
        self.l(t[1], x - s + 1, y - h + 7, x + s - 1, y - h + 7)
        self.l(t[6], x - s + 2, y - h + 8, x - s + 2, y - h + 10)
        self.nail(x, y - h + 4)
        if lit:
            self.lantern(x, y - h - 8, max(6, s - 1), 1, False)

    def balustrade(self, x, y, u, t, depth=26):
        self.r(t[1], x, y - 4, u, y)
        self.l(t[4], x, y - 4, u, y - 4)
        for a in range(x, u - 6, 10):
            self.r(ink, a + 1, y - depth, a + 5, y - 5)
            self.r(t[2], a + 2, y - depth, a + 4, y - 6)
            self.l(t[4], a + 2, y - depth, a + 2, y - 6)
            self.e(ink, a + 3, y - depth + 7, 4, 3)
            self.e(t[2], a + 3, y - depth + 7, 3, 2)
            self.e(t[4], a + 2, y - depth + 7, 2, 2)
            self.l(t[5], a + 1, y - depth + 6, a + 2, y - depth + 6)
            self.r(t[3], a, y - 8, a + 6, y - 6)
        self.bevel(t, x, y - depth - 2, u, y - depth + 3)
        for start in range(x + 4, u - 8, 30):
            self.l(t[5], start, y - depth - 1, start + 7, y - depth - 1)
            self.l(t[6], start, y - depth - 1, start + 2, y - depth - 1)

    def steps(self):
        d = self.d
        t = self.stone
        top = [91, 89, 89, 94, 102, 106, 101, 97][d]
        foot = [151, 149, 148, 150, 154, 156, 153, 149][d]
        self.p(t[0], 177, foot + 3, 198, top - 2, 282, top - 2, 303, foot + 3)
        for j in range(11):
            k = j / 10
            y = round(top + (foot - top) * k)
            w = round(30 + 14 * k)
            self.r(t[1], 240 - w - 1, y - 1, 240 + w + 1, y + 4)
            self.r(t[3], 240 - w, y, 240 + w, y + 2)
            self.l(t[4], 240 - w + 1, y, 240 + w - 1, y)
            # The stair noses pick up the two lamps beside the handrails.
            # Offset stone joints from one tread to the next.
            self.l(t[2], 241 - w, y + 2, 239 + w, y + 2)
            for edge in (240 - w + 3, 240 + w - 9):
                self.l(t[5], edge, y, edge + 5, y)
            x = 240 + (10 if j % 2 else -12)
            self.l(t[1], x, y, x, y + 2)
            self.l(t[4], x + 1, y + 1, x + 3, y + 1)
            self.l(154, 238, y + 1, 242, y + 1)
        for s in (-1, 1):
            self.p(
                t[1],
                240 + 31 * s,
                top - 2,
                240 + 46 * s,
                foot + 4,
                240 + 61 * s,
                foot + 4,
                240 + 42 * s,
                top - 2,
            )
            self.l(t[3], 240 + 36 * s, top - 3, 240 + 54 * s, foot + 3, w=8)
            self.l(t[5], 240 + 33 * s, top - 3, 240 + 49 * s, foot + 3, w=2)
            self.pole(240 + 38 * s, top + 8, 18, self.t, 6, d not in (0, 4))
            self.pole(240 + 55 * s, foot + 3, 27, self.t, 8, True)
            self.l(ink, 240 + 39 * s, top - 6, 240 + 54 * s, foot - 20, w=5)
            self.l(self.t[4], 240 + 39 * s, top - 7, 240 + 54 * s, foot - 21, w=3)
            self.l(self.t[5], 240 + 39 * s, top - 8, 240 + 54 * s, foot - 22)
        self.light(240, foot + 4, 90, 8, 0, 0.8)

    def mosaic(self):
        # Eight inset tiles read as sockets around the live central relay.
        d = self.d
        t = self.t
        r = 60 if d != 6 else 84
        if d in (1, 3):
            for x in (164, 316):
                self.bevel(t, x - 4, 155, x + 4, 269)
                for y in range(164, 270, 22):
                    self.nail(x, y)
        if d == 5:
            for j in range(16):
                u = round(61 * cos(pi * j / 8))
                v = round(25 * sin(pi * j / 8))
                self.e(23, 240 + u, 204 + v, 10, 4)
                self.e(65, 240 + u, 203 + v, 9, 4)
                self.l(82, 240 + u - 4, 203 + v, 240 + u + 5, 202 + v)
        elif d in (2, 4, 6, 7):
            for k, c in ((4, t[1]), (2, t[4]), (-1, t[1]), (-6, t[3]), (-8, t[2])):
                self.e(c, 240, 203, r + k, (r + k) // 3, True)
        else:
            for k, c in ((5, t[1]), (2, t[5]), (0, t[1]), (-8, t[4])):
                a = r + k
                self.l(
                    c,
                    240 - a,
                    203,
                    240,
                    203 - a // 2,
                    240 + a,
                    203,
                    240,
                    203 + a // 2,
                    240 - a,
                    203,
                )
        for j in range(8):
            th = pi * j / 4
            u = round(35 * cos(th))
            v = round(12 * sin(th))
            self.l(
                t[1],
                240 + u,
                203 + v,
                240 + round(1.46 * u),
                203 + round(1.46 * v),
                w=3,
            )
            self.l(t[5], 240 + u, 203 + v, 240 + round(1.46 * u), 203 + round(1.46 * v))
            self.e(t[1], 240 + u, 203 + v, 5, 3)
            self.e(t[5], 240 + u, 203 + v, 3, 2)
            self.e(t[2], 240 + u, 203 + v, 2, 1)
        self.e(t[1], 240, 203, 26, 10)
        self.e(t[4], 240, 203, 25, 9, True)

    def pagoda(self, x, y, levels, t):
        for j in range(levels):
            w = 32 - j * 5
            v = y - 20 * j
            self.bevel(t, x - w + 6, v - 14, x + w - 6, v)
            for a in range(x - w + 9, x + w - 10, 7):
                self.r(t[1], a, v - 10, a + 5, v - 3)
                self.r(self.pick((207, 208, 154)), a + 1, v - 9, a + 3, v - 5)
            self.p(
                ink,
                x - w - 6,
                v - 19,
                x - w + 3,
                v - 15,
                x - w + 11,
                v - 16,
                x,
                v - 27,
                x + w - 11,
                v - 16,
                x + w + 3,
                v - 15,
                x + w + 6,
                v - 19,
                x + w + 1,
                v - 10,
                x - w - 1,
                v - 10,
            )
            self.p(
                t[3],
                x - w - 1,
                v - 15,
                x - w + 9,
                v - 14,
                x,
                v - 25,
                x + w - 9,
                v - 14,
                x + w + 1,
                v - 15,
                x + w - 1,
                v - 12,
                x - w + 1,
                v - 12,
            )
            self.l(
                t[5],
                x - w - 3,
                v - 15,
                x - w + 7,
                v - 15,
                x,
                v - 25,
                x + w - 7,
                v - 15,
                x + w + 3,
                v - 15,
            )
            for a in range(-w + 6, w - 3, 6):
                self.l(t[2], x + a, v - 13, x + round(a * 0.67), v - 17)
            self.l(154, x - w, v - 11, x + w, v - 11)
        self.l(43, x, v - 24, x, v - 34, w=2)
        self.e(207, x, v - 30, 2)

    def stall(self, x, y, t, kind):
        self.r(20, x - 3, y - 50, x + 71, y + 2)
        for a in (x, x + 67):
            self.bevel(oak, a - 2, y - 55, a + 3, y)
        self.r(70, x + 4, y - 42, x + 64, y - 17)
        for a in range(8):
            u = x + 8 + a * 7
            if kind == 0:
                self.l(26, u, y - 43, u, y - 34)
                self.e(103, u, y - 31, 3, 5)
                self.e(204, u - 1, y - 32, 2, 4)
            elif kind == 1:
                self.r(26, u - 2, y - 38, u + 2, y - 22)
                for v in (y - 35, y - 29, y - 23):
                    self.e(self.pick((184, 156, 188)), u, v, 3)
            else:
                self.r(26, u - 3, y - 42, u + 3, y - 31)
                self.r(207, u - 2, y - 41, u + 2, y - 33)
                self.l(93, u, y - 40, u, y - 35)
        self.bevel(oak, x, y - 18, x + 69, y)
        for a in range(3):
            u = x + 4 + a * 21
            self.bevel(bronze, u, y - 15, u + 18, y - 3)
            self.l(93, u + 3, y - 5, u + 15, y - 13, w=2)
            for k in range(4):
                xx = u + 2 + k * 5
                yy = y - 22 + self.i(-2, 0)
                self.e(ink, xx, yy, 4)
                self.e((135, 116, 153, 207)[kind], xx, yy, 3)
                self.l(247, xx - 2, yy - 1, xx - 1, yy - 2)
                self.l(65, xx, yy - 3, xx + 2, yy - 4)
        self.l(207, x, y - 17, x + 68, y - 17)
        self.p(
            26,
            x - 8,
            y - 43,
            x + 4,
            y - 61,
            x + 61,
            y - 61,
            x + 78,
            y - 43,
            x + 78,
            y - 36,
            x - 8,
            y - 36,
        )
        for k in range(7):
            a = x - 7 + k * 12
            col = t[4] if k % 2 == 0 else t[3]
            self.p(
                col,
                a,
                y - 43,
                x + 5 + 8 * k,
                y - 60,
                x + 13 + 8 * k,
                y - 60,
                a + 11,
                y - 43,
            )
            self.l(t[5], a, y - 43, x + 5 + 8 * k, y - 59)
            self.e(ink, a + 5, y - 41, 6, 6)
            self.e(col, a + 5, y - 42, 5, 5)
            self.l(t[2], a + 2, y - 39, a + 7, y - 39)
            self.l(207, a + 2, y - 41, a + 4, y - 41)
        self.l(207, x - 7, y - 43, x + 76, y - 43)
        self.light(x + 34, y - 29, 51, 29, 2, 0.76)

    def market(self):
        for x, j in ((61, 3), (147, 4), (241, 3), (334, 4), (423, 3)):
            self.pagoda(x, 113, j, red if j == 3 else oak)
        for x in (4, 78, 152, 328, 402, 476):
            self.spray(x, 104, 31, 37, moss, rose)
        for x in (12, 115, 370, 462):
            self.pole(x, 126, 83, oak, 5, False)
        self.cord(110, 72, 370, 72, 24, 26, 3)
        self.arc(26, 240, 99, 59, 35, 180, 360, w=7)
        self.arc(135, 240, 99, 59, 35, 180, 360, w=4)
        self.arc(247, 240, 99, 54, 31, 180, 360, w=1)
        for x, y, s in ((0, 19, 39), (238, 27, 29)):
            self.cord(x, y, x + 242, y - 7, s, 26, 3)
            for a in range(10):
                k = (a + 0.5) / 10
                self.lantern(
                    round(x + 242 * k),
                    round(y - 7 * k + 4 * k * (1 - k) * s) + 11,
                    6 + a % 3,
                    0,
                    False,
                )
        for x, k in ((6, 0), (95, 1), (310, 2), (400, 0)):
            self.stall(x, 150, self.pick((red, bronze, rose)), k)
        for x in (87, 180, 299, 390):
            self.lantern(x, 101, 8, 1, False)
        for x in (7, 23, 44, 439, 453, 466):
            self.vine(x, 0, self.i(38, 70), moss, lilac)

    def gear(self, x, y, r, t):
        n = 14
        self.e(t[1], x, y, r, r, True)
        for j in range(n):
            a = pi * j * 2 / n
            ux = round(r * cos(a))
            uy = round(r * sin(a))
            self.l(
                t[0], x + ux, y + uy, x + round(ux * 1.18), y + round(uy * 1.18), w=8
            )
            self.l(
                t[4], x + ux, y + uy, x + round(ux * 1.15), y + round(uy * 1.15), w=6
            )
            if j % 2 == 0:
                self.l(t[0], x, y, x + ux, y + uy, w=9)
                self.l(t[3], x, y, x + ux, y + uy, w=6)
                self.l(t[5], x, y - 1, x + ux, y + uy - 1)
        for k in range(8):
            self.e(t[(1, 5, 4, 3, 3, 3, 2, 1)[k]], x, y, r - k, r - k, True)
        self.e(t[0], x, y, r // 3 + 2)
        self.e(t[4], x, y, r // 3)
        self.e(t[1], x, y, r // 4)
        self.e(t[3], x - 1, y - 1, r // 5)
        self.dot(207, x - 1, y - 1)

    def pipe(self, x, y, u, v, t):
        self.l(t[0], x, y, u, v, w=14)
        self.l(t[3], x, y, u, v, w=11)
        self.l(t[4], x - 2, y - 2, u - 2, v - 2, w=4)
        self.l(t[5], x - 3, y - 3, u - 3, v - 3)
        if y == v:
            for a in range(x + 4, u, 29):
                self.bevel(t, a - 3, y - 8, a + 3, y + 8)
        else:
            for b in range(y + 4, v, 27):
                self.bevel(t, x - 8, b - 3, x + 8, b + 3)

    def crane(self, x, y, h, t):
        self.truss(x - 8, y - h, x + 8, y, t)
        self.truss(x - 62, y - h, x + 28, y - h + 10, t)
        self.l(t[2], x - 59, y - h, x, y - h - 19, x + 28, y - h, w=2)
        self.l(t[1], x - 42, y - h + 9, x - 42, y - h + 54, w=2)
        self.arc(t[1], x - 46, y - h + 54, 5, 6, 0, 275, w=3)
        self.bevel(t, x - 16, y - h + 9, x + 6, y - h + 26)
        self.r(207, x - 13, y - h + 12, x + 2, y - h + 18)
        self.l(t[1], x - 6, y - h + 12, x - 6, y - h + 21, w=2)

    def works(self):
        for x in (21, 74, 160, 304, 420, 466):
            h = self.i(31, 85)
            self.bevel(slate, x - 8, h, x + 8, 130)
            self.bevel(copper, x - 10, h - 3, x + 10, h + 3)
            for y in range(h + 8, 122, 9):
                self.l(20, x - 6, y, x + 6, y)
            self.clouds(x + 12, h - 10, 23, 91, 117)
        self.crane(370, 127, 102, bronze)
        self.truss(-4, 49, 198, 68, slate, 18)
        self.truss(32, 60, 49, 141, slate)
        self.truss(167, 61, 184, 141, slate)
        self.pipe(12, 61, 12, 141, copper)
        self.gear(74, 102, 39, bronze)
        self.gear(139, 112, 22, copper)
        self.pipe(-6, 132, 183, 132, slate)
        for x in (337, 423):
            self.bevel(slate, x - 29, 81, x + 29, 144)
            self.arc(26, x, 84, 29, 26, 180, 360, w=9)
            self.arc(copper[4], x, 84, 29, 26, 180, 360, w=6)
            self.bevel(copper, x - 22, 85, x + 22, 139)
            self.r(26, x - 16, 94, x + 16, 134)
            for dx in range(-13, 14, 6):
                self.r(134, x + dx - 2, 99, x + dx + 2, 132)
                self.r(226, x + dx - 1, self.i(104, 119), x + dx + 1, 132)
            self.light(x, 119, 44, power=1.35)
        self.pipe(378, 24, 378, 138, copper)
        self.pipe(316, 68, 478, 68, bronze)
        for x in (0, 301):
            self.balustrade(x, 152, x + 178, bronze, 15)
            for a in range(x + 6, x + 168, 18):
                self.l(26, a, 155, a + 8, 150, w=5)
                self.l(207, a + 5, 155, a + 13, 150, w=5)
        for x in (27, 160, 321, 449):
            self.pole(x, 151, 19, brass, 6)

    def tower(self, x, y, w, t):
        self.r(t[0], x, y, x + w, 129)
        self.r(t[1], x + 1, y + 2, x + w - 2, 128)
        self.r(t[2], x + 2, y + 3, x + w - 10, 128)
        self.r(t[3], x + w // 4, y - 9, x + w // 2, y)
        self.l(t[2], x + w // 3, y - 16, x + w // 3, y)
        self.dot(157, x + w // 3, y - 17)
        for b in range(y + 5, 128, 6):
            for a in range(x + 3, x + w - 5, 6):
                self.r(self.pick((t[1], t[3], t[4], t[5], 207)), a, b, a + 2, b + 2)
        self.l(t[5], x + 1, y + 1, x + w - 2, y + 1)

    def neon(self):
        for x in range(4, 477, 39):
            self.tower(
                x, self.i(22, 63), self.i(24, 41), self.pick((blue, lilac, plum))
            )
        self.cord(-12, 32, 490, 23, 70, 20, 9)
        self.cord(-12, 31, 490, 22, 70, 101, 4)
        self.cord(-12, 28, 490, 19, 70, 194, 2)
        for x in (52, 413):
            self.truss(x - 6, 68, x + 6, 144, slate)
        for x in (83, 352):
            self.bevel(plum, x - 33, 36, x + 37, 99)
            self.r(15, x - 29, 40, x + 33, 95)
            self.box(189, x - 27, 42, x + 31, 93)
            # Two neon aquarium signs face away from the walk home.
            self.e(157, x - 3, 68, 17, 11, True)
            self.e(189, x - 3, 68, 16, 10, True)
            self.p(194, x + 12, 68, x + 24, 56, x + 22, 77)
            self.arc(194, x - 8, 68, 5, 9, -80, 80, w=2)
            self.e(251, x - 14, 66, 2)
            for j in range(3):
                self.e(194, x - 17 + j * 6, 53 - j * 3, 2, 2, True)
            self.light(x, 68, 60, 57, 4, 1.14)
        for x in (0, 306):
            self.bevel(blue, x, 127, x + 175, 148)
            for j in range(10):
                self.spray(
                    x + 9 + 17 * j,
                    129,
                    11,
                    24,
                    self.pick((pine, moss, jade)),
                    self.pick((rose, lilac)),
                )
            self.l(194, x, 144, x + 174, 144)
            self.l(157, x, 139, x + 174, 139)
            for u in (x + 12, x + 161):
                self.pole(u, 151, 20, lilac)
        for x, s in ((15, 1), (464, -1)):
            self.l(26, x, 128, x + 12 * s, 65, x + 55 * s, 26, w=11)
            self.l(70, x + 2, 121, x + 15 * s, 63, x + 60 * s, 22, w=4)
            for y in range(24, 65, 12):
                self.spray(x + (75 - y) * s, y, 25, 22, moss, rose)

    def schooner(self, x, y, s):
        self.p(ink, x - s, y - 8, x + s, y - 8, x + s - 8, y, x - s + 5, y)
        self.l(93, x - s + 2, y - 7, x + s - 2, y - 7)
        self.l(154, x - s + 4, y - 5, x + s - 4, y - 5)
        for a, h in ((x - s // 3, s), (x + s // 4, s + 10)):
            self.l(26, a, y - 7, a, y - h - 9, w=2)
            self.p(161, a + 1, y - h - 8, a + s // 3, y - 11, a + 1, y - 11)
            self.p(232, a + 2, y - h - 5, a + s // 3 - 2, y - 15, a + 2, y - 15)
            self.l(93, a, y - h, a + s // 3, y - 11)
            self.p(116, a, y - h - 10, a + 10, y - h - 8, a, y - h - 6)
        self.e(207, x - s // 2, y - 9, 2)
        self.dot(254, x - s // 2, y - 10)

    def harbor(self):
        # Water lanes under the piers, fishing fleet, striped harbor light.
        self.r(64, 0, 79, 479, 160)
        # Wave crests and troughs are a single shape. Group them around
        # the reflected column below the sun, leaving calm water between.
        for j in range(125):
            x = self.i(-8, 476)
            y = self.i(80, 154)
            self.l(39, x, y + 1, x + self.i(5, 11), y + 1)
            self.l(self.pick((101, 146, 194)), x + 3, y, x + 7, y)
        for y in range(79, 141, 4):
            x = self.i(356, 372)
            self.l(146, x - 4, y + 1, x + 13, y + 1)
            self.l(211, x, y, x + self.i(4, 10), y)
            self.l(254, x + 1, y, x + 3, y)
        self.crane(116, 81, 51, slate)
        self.schooner(150, 110, 31)
        self.schooner(389, 109, 43)
        self.schooner(37, 109, 41)
        self.p(26, 284, 94, 292, 24, 311, 24, 320, 94)
        for j in range(6):
            w = 10 + j
            y = 29 + 10 * j
            self.r(232 if j % 2 == 0 else 116, 301 - w, y, 301 + w, y + 10)
            self.r(161 if j % 2 == 0 else 79, 301 + w - 6, y, 301 + w, y + 10)
            self.l(26, 301 - w, y, 301 - w, y + 9)
            self.r(39, 300, y + 2, 303, y + 5)
        self.lantern(301, 24, 10, 1, False)
        self.bevel(slate, 284, 34, 318, 40)
        self.bevel(slate, 279, 87, 325, 94)
        for x in (0, 300):
            self.r(26, x, 138, x + 180, 152)
            for a in range(x, x + 171, 21):
                self.bevel(oak, a, 138, a + 20, 150)
            for a in range(x + 10, x + 170, 50):
                self.pole(a, 152, 32, oak, 6, False)
                self.cord(a, 122, a + 50, 122, 15, 26, 4)
                self.cord(a, 121, a + 50, 121, 15, 127, 2)
            for a in (x + 43, x + 142):
                self.e(26, a, 131, 15, 15, True)
                for j in range(5):
                    self.e(116, a, 131, 14 - j, 14 - j, True)
                for k in range(4):
                    self.arc(232, a, 131, 14, 14, 90 * k - 15, 90 * k + 15, w=5)
        for x in (10, 458):
            for k in range(3):
                u = x - 9 + k * 8
                y = 138 - k * 9
                self.bevel(oak, u - 16, y - 12, u + 16, y)
                for a in range(u - 14, u + 12, 5):
                    self.l(93, a, y - 11, a + 5, y - 1)
        self.cable(0, 5, 172, 17, 18)
        self.cable(326, 12, 487, 5, 15)

    def mushroom(self, x, y, r, t):
        self.l(23, x, y, x + 2, y - r, w=9)
        self.l(143, x - 1, y - 2, x, y - r, w=5)
        self.p(
            t[0],
            x - r,
            y - r,
            x - r // 2,
            y - r - r // 2,
            x,
            y - r - r * 2 // 3,
            x + r // 2,
            y - r - r // 2,
            x + r,
            y - r,
            x + r - 3,
            y - r + 4,
            x - r + 2,
            y - r + 4,
        )
        self.e(t[3], x, y - r - 2, r - 2, r // 2)
        self.e(t[5], x - 1, y - r - 4, r - 4, r // 2 - 2)
        self.e(t[6], x, y - r + 2, r - 2, 4)
        for a in range(-r + 4, r - 3, 5):
            self.l(t[4], x + a, y - r + 1, x + a // 2, y - r + 5)
        for j in range(7):
            u = self.i(-r + 6, r - 6)
            self.e(240, x + u, y - r - self.i(4, r // 2), self.i(1, 2))
        self.light(x, y - r + 4, r + 26, r + 20, 3, 0.85)

    def falls(self, x, y, w, h):
        self.r(39, x, y, x + w, y + h)
        for j in range(1, w - 2, 5):
            a = x + j
            self.r(77, a, y, min(a + 3, x + w - 1), y + h)
            self.r(self.pick((122, 146, 194)), a, y, a + 1, y + h)
            b = y + self.i(3, h - 6)
            self.l(240, a, b, a, b + 4)
            self.l(194, a + 2, b + 1, a + 2, b + 3)
        for a in range(x, x + w + 1, 5):
            self.e(194, a, y + h, 6, self.i(2, 4))
            self.e(240, a, y + h - 1, 4, 2)

    def underground(self):
        self.r(15, 0, 0, 479, 153)
        for i in range(46):
            x = self.i(0, 479)
            w = self.i(3, 35)
            h = self.i(15, 93)
            self.p(self.pick((8, 20, 39, 28)), x - w, 0, x + w, 0, x, h, x - 4, h + 12)
        for x in range(0, 480, 45):
            self.bevel(blue, x, 79, x + 44, 137)
            self.e(15, x + 21, 92, 19, 23)
            self.r(15, x + 2, 93, x + 39, 135)
            self.arc(73, x + 21, 92, 19, 23, 180, 360, w=3)
        self.falls(136, 45, 30, 89)
        self.falls(333, 65, 47, 76)
        self.truss(34, 44, 218, 58, slate)
        self.truss(281, 47, 445, 62, slate)
        for x in (35, 80, 183, 299, 389, 427):
            self.pipe(x, 25, x, 128, copper)
            self.vine(x - 8, 0, self.i(33, 83), pine, lilac)
        self.gear(87, 86, 32, bronze)
        self.falls(224, 41, 33, 74)
        for x in range(0, 480, 17):
            if 175 < x < 299:
                continue
            self.spray(x, 145, 19, 22, pine, lilac)
        for x in (0, 299):
            self.balustrade(x, 154, x + 181, slate, 19)
        for x, r in (
            (12, 28),
            (48, 18),
            (127, 17),
            (153, 33),
            (322, 16),
            (367, 24),
            (426, 45),
            (466, 21),
        ):
            self.mushroom(x, self.i(116, 140), r, self.pick((lilac, jade, blue)))
        for j in range(75):
            x = self.i(0, 479)
            y = self.i(17, 132)
            self.dot(218, x, y)
            if j % 6 == 0:
                self.star(x, y, 194)
        for x in (17, 166, 311, 459):
            self.pole(x, 153, 19, brass, 6)

    def garden(self):
        for x in (22, 77, 154, 323, 383, 457):
            self.spray(x, 83, 45, 46, leaf, rose)
            self.spray(x, 92, 42, 29, moss, lilac)
            self.r(37, x - 6, 73, x + 8, 139)
        self.arc(23, 240, 111, 74, 61, 180, 360, w=14)
        self.arc(143, 240, 111, 74, 61, 180, 360, w=8)
        self.arc(82, 240, 111, 74, 61, 180, 360, w=6)
        self.falls(216, 63, 47, 56)
        for x in (68, 407):
            self.e(23, x, 80, 58, 12)
            for u in range(x - 49, x + 55, 25):
                self.bevel(paper, u - 3, 70, u + 3, 142)
                self.bevel(paper, u - 5, 78, u + 5, 85)
                self.bevel(paper, u - 5, 131, u + 5, 139)
            self.p(26, x - 65, 76, x - 30, 45, x, 29, x + 30, 45, x + 65, 76)
            self.p(65, x - 60, 74, x - 26, 46, x, 34, x + 26, 46, x + 60, 74)
            for u in range(x - 52, x + 53, 13):
                self.l(143, x, 34, u, 75, w=2)
                self.l(23, x, 36, u - 2, 75)
            self.e(207, x, 33, 5)
            self.bevel(paper, x - 63, 72, x + 63, 79)
            self.balustrade(x - 50, 136, x + 50, paper, 19)
            self.lantern(x, 99, 8, 1, False)
            for u in (x - 52, x - 39, x + 41, x + 50):
                self.vine(u, 72, self.i(22, 48), leaf, lilac)
        for x in (0, 300):
            self.bevel(pine, x, 132, x + 180, 153)
            self.l(143, x, 134, x + 179, 134)
            for a in range(x, x + 177, 16):
                self.spray(a, 135, 10, 17, moss, self.pick((rose, lilac, bronze)))
                if self.i(0, 2) == 1:
                    self.vine(a, 135, 14, pine)
        for x in (6, 32, 130, 155, 181, 294, 312, 356, 462):
            self.vine(x, 0, self.i(22, 69), moss, lilac)
        for x in (10, 171, 306, 469):
            self.pole(x, 152, 15, pine, 6)

    def train(self, x, y, s):
        for j in range(5, -1, -1):
            u = x + s * j * 20
            v = y - 7 * j
            self.p(ink, u, v - 61, u + s * 22, v - 69, u + s * 22, v - 4, u, v)
            self.p(44, u, v - 58, u + s * 22, v - 66, u + s * 22, v - 8, u, v - 2)
            for q in (12, 43):
                self.l(154, u, v - q, u + s * 22, v - q - 7, w=2)
            self.bevel(
                brass,
                min(u + s * 4, u + s * 16),
                v - 49,
                max(u + s * 4, u + s * 16),
                v - 24,
            )
            self.r(207, u + s * 6, v - 46, u + s * 14, v - 30)
            self.l(26, u + s * 10, v - 46, u + s * 10, v - 28, w=2)
        self.e(ink, x, y - 52, 38, 30)
        self.e(77, x, y - 52, 35, 27)
        self.r(26, x - 38, y - 52, x + 38, y)
        self.r(44, x - 35, y - 53, x + 35, y - 2)
        self.e(26, x, y - 70, 10)
        self.e(207, x, y - 70, 7)
        self.e(254, x, y - 71, 4)
        self.light(x, y - 70, 26)
        for k in (-1, 1):
            u = x + k * 17
            self.bevel(bronze, u - 14, y - 55, u + 14, y - 26)
            self.r(39, u - 10, y - 51, u + 10, y - 30)
            self.p(91, u - 9, y - 31, u + 4, y - 51, u + 9, y - 51, u - 5, y - 31)
            self.l(211, u - 4, y - 37, u + 2, y - 46)
            self.l(224, u, y - 36, u + 3, y - 40)
            self.l(207, u - 10, y - 51, u + 10, y - 51)
            self.e(26, u, y - 14, 8)
            self.e(226, u, y - 15, 5)
            self.e(255, u, y - 16, 3)
            self.light(u, y - 16, 21)
        self.l(184, x - 35, y - 24, x + 35, y - 24, w=3)

    def station(self):
        for y in (7, 24, 45, 63):
            self.truss(0, y, 479, y + 10, slate, 20)
        for r in (89, 145, 209, 262):
            self.arc(20, 240, 132, r, round(r * 0.69), 180, 360, w=13)
            self.arc(73, 240, 132, r, round(r * 0.69), 180, 360, w=8)
            self.arc(154, 240, 132, r, round(r * 0.69), 180, 360, w=2)
        for x in (13, 76, 145, 335, 405, 466):
            self.truss(x - 6, 0, x + 6, 141, slate)
        self.bevel(copper, 190, 0, 290, 117)
        self.bevel(brass, 198, 7, 282, 102)
        self.e(26, 240, 32, 30)
        self.e(154, 240, 32, 27)
        self.e(26, 240, 32, 24)
        self.e(215, 240, 32, 22)
        for j in range(12):
            a = pi * j / 6
            self.l(
                26,
                240 + round(17 * cos(a)),
                32 + round(17 * sin(a)),
                240 + round(21 * cos(a)),
                32 + round(21 * sin(a)),
                w=2,
            )
        self.l(26, 226, 18, 240, 32, 250, 25, w=3)
        self.e(79, 240, 32, 3)
        self.bevel(brass, 193, 61, 287, 96)
        self.r(20, 197, 65, 283, 92)
        for y in range(67, 91, 5):
            for x in range(200, 282, 6):
                self.r(self.pick((93, 154, 207)), x, y, x + self.i(1, 4), y + 2)
        self.light(240, 38, 73, 76, 1, 0.65)
        self.train(57, 139, 1)
        self.train(423, 139, -1)
        for x in (0, 300):
            self.balustrade(x, 151, x + 179, brass, 22)
        for x in (20, 143, 335, 460):
            self.pole(x, 151, 31, brass)
        for x in (160, 317):
            self.lantern(x, 53, 9, 1)

    def balloon(self, x, y, r, t):
        self.e(ink, x, y, r + 2, r + 4)
        self.e(t[3], x, y, r, r + 3)
        self.e(t[5], x - 2, y - 1, r - 4, r + 1)
        self.e(t[3], x + 2, y, r // 2, r + 2)
        self.e(t[5], x, y, r // 4, r + 2)
        self.arc(t[6], x, y, r - 2, r + 1, 182, 266, w=2)
        self.arc(t[2], x, y, r - 1, r + 2, 12, 82, w=2)
        self.arc(t[4], x, y, r // 2, r + 1, 112, 227)
        self.l(t[6], x - 3, y - r + 3, x - 1, y - r + 6)
        self.l(243, x - r + 5, y - 4, x - r + 6, y - 7)
        for k in (-1, 1):
            self.l(26, x + k * r // 2, y + r, x + 4 * k, y + r + 11)
        self.bevel(bronze, x - 6, y + r + 9, x + 6, y + r + 17)

    def sky(self):
        self.balloon(74, 64, 27, red)
        self.balloon(358, 33, 14, rose)
        for x in (13, 456):
            self.truss(x - 10, 3, x + 10, 148, bronze)
            for y in (49, 81):
                self.truss(x - 27, y, x + 27, y + 6, bronze)
        self.cord(-50, 12, 530, 14, 38, 20, 3)
        self.cord(-50, 19, 530, 21, 33, 93, 2)
        for x in (142, 330):
            self.l(26, x, 48, x, 67, w=3)
            self.bevel(copper, x - 20, 63, x + 20, 90)
            self.bevel(rose, x - 23, 60, x + 23, 67)
            for a in range(x - 16, x + 14, 12):
                self.r(15, a, 68, a + 9, 81)
                self.r(194, a + 1, 69, a + 8, 79)
                self.l(240, a + 2, 77, a + 7, 71)
            self.l(207, x - 18, 84, x + 18, 84)
        self.truss(222, -3, 258, 111, slate, 17)
        self.bevel(brass, 217, 73, 263, 106)
        self.r(20, 221, 77, 259, 101)
        for x in range(224, 257, 7):
            self.l(226, x, 80, x, 100, w=3)
        self.light(240, 91, 37, power=1.2)
        for x in (0, 301):
            self.balustrade(x, 150, x + 179, slate, 23)
            for a in range(x + 13, x + 176, 46):
                self.pole(a, 150, 21, blue, 6, False)
                self.bevel(brass, a - 9, 132, a + 9, 141)
                self.r(226, a - 6, 134, a + 6, 137)
                self.light(a, 135, 18)
        for x in (36, 115, 383, 444):
            self.clouds(x, 116, 39, 195, 237)

    def paint(self):
        d = self.d
        self.distant(
            0,
            -3,
            479,
            135,
            d,
            (
                (153, 42),
                (280, 41),
                (129, 39),
                (370, 45),
                None,
                (282, 43),
                (292, 37),
                (408, 66),
            )[d],
            True,
        )
        self.floor(
            135,
            self.stone,
            (4, 2, 1, 0, 7, 3, 5, 2)[d],
            (26, 91, 186, 294, 385, 451),
            True,
        )
        (
            self.market,
            self.works,
            self.neon,
            self.harbor,
            self.underground,
            self.garden,
            self.station,
            self.sky,
        )[d]()
        self.steps()
        self.mosaic()
        # Signs of use on the deck edges, outside the routes to the stairs.
        for side in (-1, 1):
            x = 16 if side < 0 else 463
            if d == 0:
                self.vine(x, 0, 45, moss, rose)
                for j in range(5):
                    self.l(
                        93,
                        x - side * j * 14,
                        226,
                        x - side * (j * 14 + 7),
                        230,
                        x - side * (j * 14 + 14),
                        226,
                    )
                    self.l(
                        154,
                        x - side * j * 14,
                        229,
                        x - side * (j * 14 + 7),
                        233,
                        x - side * (j * 14 + 14),
                        229,
                    )
                self.light(x, 141, 81, 60, 2, 0.68)
            elif d == 1:
                self.pipe(x, 83, x, 137, bronze)
                for k in range(9):
                    u = x - 6 * side - k * 13 * side
                    self.l(20, u, 247, u + 7, 243, w=4)
                    self.l(135, u + 6, 247, u + 13, 243, w=4)
            elif d == 2:
                for k in range(11):
                    u = x - side * (15 + k * 13)
                    self.r(15, u - 5, 132, u + 5, 137)
                    self.l(194, u - 3, 133, u + 3, 133)
                    self.dot(157, u + 2, 136)
                for k in range(10):
                    u = x - side * self.i(0, 105)
                    y = self.i(160, 256)
                    self.l(130, u, y, u + 2, y)
                    self.dot(212, u + 2, y - 1)
            elif d == 3:
                for k in range(3):
                    u = x - side * (38 + k * 43)
                    self.l(93, u - 5, 117, u + 5, 117)
                    self.l(207, u - 3, 116, u + 3, 116)
                    self.light(u, 117, 19, 25, 1, 0.73)
            elif d == 4:
                for u in range(x - 20, x + 27, 9):
                    self.vine(u, 0, self.i(21, 69), pine, lilac)
                for u in range(x - 95, x + 109, 18):
                    self.vine(u, 130, self.i(10, 24), pine)
            elif d == 6:
                for u in range(x - 160, x + 168, 23):
                    self.nail(u, 135)
                    self.nail(u, 148)
                self.light(x, 119, 95, 73, 1, 0.83)
            elif d == 7:
                for k in range(3):
                    self.l(
                        20,
                        x - 3,
                        196 + k * 18,
                        x - 11,
                        200 + k * 18,
                        x - 3,
                        204 + k * 18,
                    )
                    self.l(
                        176,
                        x - 2,
                        196 + k * 18,
                        x - 10,
                        200 + k * 18,
                        x - 2,
                        204 + k * 18,
                    )
        if d in (0, 2, 5):
            for x in (4, 12, 35, 57, 132, 344, 365, 441, 461, 467):
                self.spray(x, 12, 16, 9, moss, self.accent)
        for x in (184, 295):
            self.light(x, 125, 41, 46, 1, 0.7)
        if d == 5:
            for j in range(90):
                x = self.i(-4, 486)
                y = self.i(154, 280)
                if 48 < x < 432 and y < 251:
                    continue
                self.e(37, x, y, 10, 3)
                self.leaf(x, y, self.pick((-1, 1)), moss, 4)
                if j % 3 == 0:
                    self.flower(x, y - 2, self.pick((rose, lilac)))
        return self.finish()


def build():
    for n, letter in enumerate("jk"):
        sheet = Image.new("RGB", (960, 540))
        for k in range(4):
            cell = Deck(n * 4 + k).paint()
            sheet.paste(cell, ((k % 2) * 480, (k // 2) * 270))
        sheet.save(ART / f"sheet{letter}.png")


if __name__ == "__main__":
    build()
