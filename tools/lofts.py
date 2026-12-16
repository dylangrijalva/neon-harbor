"""Draw the 48 second-floor addresses directly from their stories.

Run with python tools/lofts.py. Atlas cells are indexed by door within a district.
Room paintings use unmirrored native coordinates. The renderer mirrors the
complete stage (including the window light masks) at alternating addresses.
"""

import json
from math import sin, cos, pi
from PIL import Image, ImageDraw
from lofts_art import (
    Paint,
    ART,
    ink,
    deep,
    indigo,
    iron,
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

BOUNDS = (
    (32, 433, 196),
    (55, 430, 197),
    (49, 426, 184),
    (63, 422, 194),
    (46, 410, 186),
    (70, 412, 181),
    (57, 413, 174),
    (54, 427, 174),
)
SITES = json.loads((ART.parent / "data/buildings.json").read_text())


class Loft(Paint):
    def __init__(self, address):
        site = SITES[address]
        self.address = address
        self.layout = site["layout"]
        self.left, self.right, self.base = BOUNDS[self.layout]
        super().__init__(address, site["d"])
        self.wood = (oak, copper, plum, oak, pine, pine, bronze, slate)[self.d]
        self.wall = (pine, slate, plum, jade, blue, moss, blue, blue)[self.d]
        self.t = self.accent

    def grain(self, t, x, y, u, v, n, vertical=False):
        # A chisel mark has a shaded cut and a short, lit return. Keep the
        # faces quiet beside the finer book spines and brass hardware.
        if u - x < 4 or v - y < 4:
            return
        for _ in range((u - x) * (v - y) // 106):
            a = self.i(x, u - 3)
            b = self.i(y, v - 3)
            size = self.i(2, 5)
            if vertical:
                self.l(t[n - 1], a, b, a, min(v, b + size))
                self.l(t[n + 1], a + 1, b + 1, a + 1, b + 3)
            else:
                self.l(t[n - 1], a, b, min(u, a + size), b)
                self.l(t[n + 1], a + 1, b + 1, a + 3, b + 1)

    def joinery(self, x, y, u, v, t=None):
        t = t or self.wood
        self.bevel(t, x, y, u, v)
        self.grain(t, x + 2, y + 2, u - 2, v - 2, 3, u - x < v - y)
        if u - x > 10 and v - y > 10:
            self.box(t[1], x + 3, y + 3, u - 3, v - 3)
            self.l(t[4], x + 4, v - 4, u - 4, v - 4, u - 4, y + 4)
            self.l(t[2], x + 4, y + 4, u - 5, y + 4)
        if u - x >= 8 and v - y >= 8:
            for a, b in ((x + 3, y + 3), (u - 3, v - 3)):
                self.nail(a, b)

    def wallwork(self):
        j = self.layout
        t = self.wall
        self.r(t[2], 0, 0, 479, self.base)
        n = self.pick((15, 19, 24, 29, 33))
        # Plaster on wooden lath, pressed wall panels, or glazed brickwork.
        for y in range(0, self.base, 12):
            for x in range(-n if y % 24 else 0, 480, 2 * n):
                self.r(t[self.pick((2, 3, 3, 3))], x, y, x + 2 * n - 2, y + 10)
                self.l(t[4], x + 2, y + 1, x + self.i(6, n), y + 1)
                self.l(t[1], x, y + 11, x + 2 * n - 1, y + 11)
                self.grain(t, x, y + 2, x + n, y + 10, 3)
        if self.address % 3:
            for x in range(0, 480, n):
                self.bevel(t, x, 26, x + n, 151)
                self.box(t[2], x + 3, 31, x + n - 3, 145)
                self.grain(t, x + 3, 36, x + n - 3, 140, 3, True)
                if self.address % 2 == 0:
                    for y in range(43, 142, 19):
                        self.l(
                            t[4],
                            x + n // 2 - 4,
                            y,
                            x + n // 2,
                            y - 5,
                            x + n // 2 + 4,
                            y,
                            x + n // 2,
                            y + 5,
                            x + n // 2 - 4,
                            y,
                        )
        self.joinery(0, self.base - 42, 479, self.base - 3)
        self.joinery(0, self.base - 48, 479, self.base - 39)
        self.joinery(0, self.base - 9, 479, self.base)
        fy = (self.wood, oak, slate, oak, plum, pine, oak, blue)[j]
        pattern = (0, 1, 2, 3, 4, 5, 6, 7)[j]
        shine = (
            (28, 118, 240, 405),
            (90, 154, 326, 435),
            (53, 179, 322, 405),
            (73, 158, 289, 407),
            (88, 154, 284, 425),
            (72, 240, 360, 418),
            (50, 161, 312, 411),
            (68, 244, 378, 437),
        )[j]
        self.floor(self.base - 2, fy, pattern, shine)
        # Corner returns project forward, like the faces on the cabinets.
        for sign in (-1, 1):
            x = 0 if sign == 1 else 479
            end = self.left - 11 if sign == 1 else self.right + 10
            self.p(t[1], x, 0, end, 13, end, self.base, x, self.base + 26)
            for k in range(6):
                a = round(x + (end - x) * k / 6)
                b = round(x + (end - x) * (k + 1) / 6)
                self.r(t[2 + (k % 2)], a, 8, b, self.base + 21 - 4 * k)
                self.l(t[1], a, 8, a, self.base + 21 - 4 * k)
                self.l(t[4], a + sign, 10, a + sign, self.base - 11)
            for h in (0, -13, -57):
                self.l(ink, x, self.base + 24 + h, end, self.base + h, w=6)
                self.l(self.wood[3], x, self.base + 23 + h, end, self.base - 1 + h, w=4)
                self.l(self.wood[5], x, self.base + 21 + h, end, self.base - 3 + h)
            self.joinery(end - 6, 0, end + 6, self.base)
            for h in (32, 130, self.base - 12):
                self.bevel(brass, end - 7, h, end + 7, h + 6)
        for x in range(0, 480, 28):
            self.r(self.wood[2], x, 0, x + 26, 20)
            self.grain(self.wood, x, 0, x + 26, 19, 2)
        self.joinery(-3, 9, 483, 22)
        for x in (24, 456):
            s = 1 if x < 240 else -1
            self.l(ink, x, 67, x + s * 52, 14, w=13)
            self.l(self.wood[3], x, 65, x + s * 52, 13, w=9)
            self.l(self.wood[4], x - 2 * s, 62, x + s * 48, 13, w=2)
        for x in (103, 365):
            self.p(ink, x - 14, 0, x + 7, 0, x + 15, 26, x - 1, 26)
            self.p(self.wood[3], x - 11, 0, x + 5, 0, x + 12, 23, x + 1, 23)
            self.l(self.wood[5], x - 10, 0, x + 2, 21, x + 9, 21)
        self.light(240, -8, 670, 54, 0, 1.12)
        for x in (-6, 486):
            self.light(x, 82, 102, 202, 0, 1.04)

    def window(self, x, y, u, v, n=3, round_top=0, circle=False, moon=None):
        # Restrict each vista to its own opening. Only the window occupies
        # this scratch layer. Its source is the same procedural harbor painter.
        room = self.im
        self.im = Image.new("P", room.size, 8)
        self.draw = ImageDraw.Draw(self.im)
        self.distant(x, y, u, v, self.address, moon)
        # A pair of stepped reflections per pane. The mullions go on top,
        # so a glint cannot cut across the timber or the arched frame.
        for j in range(n):
            a = x + round((u - x) * j / n) + 6
            b = y + (v - y) // 3 + 10 + (self.address + j) % 5
            self.l(211, a, b, a + 7, b - 7, w=2)
            self.l(251, a + 3, b - 4, a + 6, b - 7)
            self.l(224, a + 6, b + 1, a + 9, b - 2)
        for j in range(1, n):
            a = x + round((u - x) * j / n)
            self.l(20, a, y, a, v, w=4)
            self.l(73, a + 1, y, a + 1, v)
        for b in (
            [y + (v - y) // 3, y + (v - y) * 3 // 4]
            if not circle
            else [y + (v - y) // 2]
        ):
            self.l(20, x, b, u, b, w=3)
            self.l(73, x, b + 1, u, b + 1)
        view = self.im
        self.im = room
        self.draw = ImageDraw.Draw(room)
        mask = Image.new("1", room.size)
        pen = ImageDraw.Draw(mask)
        cx = (x + u) // 2
        cy = (y + v) // 2
        t = self.wood
        if circle:
            r = (u - x) // 2
            for delta, col in (
                (12, ink),
                (10, t[3]),
                (9, brass[4]),
                (7, brass[2]),
                (4, brass[5]),
                (3, 20),
            ):
                self.e(col, cx, cy, r + delta)
            for i in range(24):
                self.nail(
                    cx + round((r + 7) * cos(pi * i / 12)),
                    cy + round((r + 7) * sin(pi * i / 12)),
                )
            pen.ellipse((x, y, u, v), 1)
        else:
            for delta, col in ((11, ink), (9, t[2]), (7, t[4]), (5, t[2]), (3, t[1])):
                self.draw.rounded_rectangle(
                    (x - delta, y - delta, u + delta, v + delta),
                    round_top + delta // 2,
                    col,
                )
                self.r(col, x - delta, y + round_top, u + delta, v + delta)
            pen.rounded_rectangle((x, y, u, v), round_top, 1)
            pen.rectangle((x, y + round_top, u, v), 1)
            self.joinery(x - 12, v + 1, u + 12, v + 10)
            self.l(t[5], x - 10, v + 2, u - 13, v + 2)
            for start in range(x - 8, u - 12, 33):
                self.l(243, start, v + 2, start + 4, v + 2)
                self.l(t[2], start + 5, v + 5, start + 12, v + 5)
            if round_top:
                self.arc(
                    154,
                    cx,
                    y + round_top,
                    (u - x) // 2 + 6,
                    round_top + 6,
                    185,
                    355,
                    w=2,
                )
        self.im.paste(view, (0, 0), mask)
        if not circle and round_top:
            for k in (-1, 1):
                self.l(20, cx, y + round_top, cx + k * (u - x) // 4, y + 2, w=2)
            self.l(ink, x, y + round_top, u, y + round_top, w=3)
            self.l(91, x, y + round_top + 1, u, y + round_top + 1)
        self.light(cx, v + 8, (u - x) // 2 + 18, 26, 3, 0.38)

    def bottle(self, x, y, t=None, s=1):
        t = t or self.pick((rose, pine, jade, blue, brass))
        w = self.i(2, 4) * s
        h = self.i(7, 12) * s
        self.r(ink, x - 1, y - h - 5, x + 1, y - h + 1)
        self.r(207, x - 1, y - h - 5, x + 1, y - h - 4)
        self.r(ink, x - w, y - h + 2, x + w, y)
        self.e(ink, x, y - h + 2, w, 3)
        self.r(t[3], x - w + 1, y - h + 1, x + w - 1, y - 1)
        self.l(t[5], x - w + 1, y - 2, x - w + 1, y - h + 2, x - 1, y - h)
        self.r(215, x - w + 1, y - h + 4, x + w - 1, y - 3)
        self.dot(105, x, y - 4)
        self.l(251, x - w + 1, y - h + 1, x - w + 1, y - h + 2)
        self.l(t[5], x, y - 2, x + w - 1, y - 2)

    def stack(self, x, y, w=22, h=4, fabric=False):
        for _ in range(h):
            t = self.pick((blue, red, moss, plum, bronze, paper, rose))
            a = x + self.i(-3, 3)
            self.bevel(t, a, y - 5, a + w, y, 4)
            if fabric:
                self.e(t[2], a + w - 4, y - 3, 5, 3)
                self.e(t[5], a + w - 4, y - 3, 3, 2)
                self.e(t[1], a + w - 4, y - 3, 1)
            else:
                self.r(161, a + 5, y - 3, a + w - 2, y - 2)
                self.l(215, a + 6, y - 3, a + w - 3, y - 3)
            self.l(207, a + 3, y - 4, a + 3, y - 1)
            y -= 5

    def books(self, x, y, u, h=21):
        while x < u - 5:
            t = self.pick((paper, oak, plum, blue, red, pine, brass))
            w = min(self.i(4, 8), u - x)
            z = y - self.i(h - 8, h)
            self.bevel(t, x, z, x + w, y, 4)
            self.l(t[6], x + 1, z + 4, x + w - 1, z + 4)
            self.l(t[5], x + 1, y - 4, x + w - 1, y - 4)
            self.r(t[2], x + 2, z + 6, x + w - 2, z + 8)
            x += w

    def cabinet(self, x, y, u, v, kind="books", t=None):
        t = t or self.wood
        self.r(deep, x + 2, y + 5, u + 5, v + 3)
        self.joinery(x, y, u, v, t)
        self.r(t[0], x + 4, y + 5, u - 4, v - 5)
        self.joinery(x - 3, y - 6, u + 3, y + 4, t)
        for a in (x + 3, u - 4):
            self.bevel(brass, a - 2, y + 1, a + 2, y + 8)
            self.bevel(brass, a - 2, v - 13, a + 2, v - 4)
        self.l(t[5], x + 4, y - 4, u - 4, y - 4)
        yy = v - 9
        while yy > y + 22:
            h = min(yy - y - 6, self.i(23, 31))
            z = yy - h
            self.bevel(t, x, yy, u, yy + 6)
            self.l(t[4], x + 5, yy - 1, u - 5, yy - 1)
            if kind == "rolls":
                for a in range(x + 10, u - 5, 12):
                    k = self.pick((red, bronze, pine, rose, lilac))
                    self.bevel(k, a - 5, z + 3, a + 5, yy - 1, 4)
                    for b in range(z + 6, yy - 1, 6):
                        self.l(k[6], a - 4, b, a, b - 2, a + 3, b)
                        self.dot(k[1], a, b + 1)
            elif kind == "drawers":
                for a in range(x + 4, u - 8, 19):
                    self.drawer(a, z + 2, min(a + 18, u - 2), yy - 1, t)
            elif kind == "bottles":
                for a in range(x + 9, u - 6, 9):
                    self.bottle(a, yy - 1)
            elif kind == "pots":
                for a in range(x + 13, u - 8, 21):
                    self.pot(a, yy - 1, 6, oak, self.pick((rose, bronze, lilac)), 10)
            elif kind == "cloth" or self.i(0, 3) == 0:
                for a in range(x + 8, u - 21, 25):
                    self.stack(a, yy - 1, 20, h // 6, kind == "cloth")
            else:
                self.books(x + 5, yy - 1, u - 4, h - 2)
            yy = z - 3
        # Stow small parcels in the irregular gap beneath the top rail.
        if yy > y + 9:
            for a in range(x + 7, u - 11, 15):
                self.bevel(
                    self.pick((bronze, red, jade)), a, max(y + 6, yy - 13), a + 12, yy
                )
                self.l(215, a + 5, max(y + 7, yy - 12), a + 5, yy - 1)

    def drawer(self, x, y, u, v, t):
        self.bevel(t, x, y, u, v)
        if u - x > 18 and v - y > 10:
            self.box(t[2], x + 3, y + 3, u - 3, v - 3)
            self.l(t[4], x + 4, y + 4, u - 4, y + 4)
            self.grain(t, x + 5, y + 5, u - 4, v - 4, 3)
        m = (x + u) // 2
        yy = (y + v) // 2
        self.r(ink, m - 4, yy - 2, m + 4, yy + 2)
        self.r(154, m - 3, yy - 2, m + 3, yy)
        self.l(247, m - 2, yy - 1, m, yy - 1)
        self.l(93, m + 1, yy, m + 3, yy)
        self.l(t[4], x + 2, v - 3, u - 4, v - 3)

    def table(self, x, y, u, v, t=None, under="drawers"):
        t = t or self.wood
        self.r(deep, x + 4, y + 8, u + 4, v + 2)
        width = u - x
        for a in (x + 7, u - 8):
            self.bevel(t, a - 4, y + 6, a + 5, v)
            self.bevel(brass, a - 5, v - 9, a + 6, v - 4)
        self.r(t[1], x + 12, y + 12, u - 12, v - 6)
        n = max(1, width // 45)
        for j in range(n):
            a = x + 11 + round((width - 22) * j / n)
            b = x + 11 + round((width - 22) * (j + 1) / n)
            if under == "drawers" or j % 2:
                self.drawer(a, y + 12, b, v - 8, t)
                self.nail(a + 4, y + 16)
            elif under == "books":
                self.books(a + 1, v - 6, b - 1, min(v - y - 17, 24))
            elif under == "cloth":
                self.stack(a + 4, v - 7, b - a - 9, 3, True)
            elif under == "grate":
                for xx in range(a + 1, b - 2, 4):
                    self.l(t[3], xx, y + 13, xx, v - 8)
                for yy in range(y + 16, v - 8, 5):
                    self.l(t[4], a, yy, b - 1, yy)
        self.p(
            ink,
            x - 4,
            y + 10,
            x,
            y - 5,
            u,
            y - 5,
            u + 4,
            y + 10,
            u + 4,
            y + 14,
            x - 4,
            y + 14,
        )
        self.p(t[4], x - 3, y + 8, x + 1, y - 4, u - 1, y - 4, u + 3, y + 8)
        self.grain(t, x + 2, y - 3, u - 2, y + 8, 4)
        self.r(t[2], x - 3, y + 10, u + 3, y + 13)
        self.l(t[5], x - 3, y + 9, u + 3, y + 9)
        self.l(t[4], x, y + 11, u - 2, y + 11)
        # Plank joints turn down over the edge of the counter.
        for seam in range(x + 24, u - 8, 46):
            self.l(t[3], seam + 1, y - 3, seam, y + 8)
            self.l(ink, seam, y + 9, seam, y + 13)
            self.l(t[5], seam + 1, y + 10, seam + 1, y + 12)
            self.l(243, seam + 2, y + 9, seam + 6, y + 9)
        self.l(207, x + 3, y + 9, x + 12, y + 9)
        self.l(ink, x + 3, y + 14, u - 3, y + 14)

    def clock(self, x, y, s=15, hour=4):
        for j, c in ((3, ink), (2, 93), (1, 207), (0, 26), (-2, 161), (-3, 232)):
            self.e(c, x, y, s + j)
        for k in range(12):
            a = k * pi / 6
            self.dot(26, x + round(sin(a) * (s - 5)), y - round(cos(a) * (s - 5)))
            if s > 17:
                self.l(
                    43,
                    x + round(sin(a) * (s - 5)),
                    y - round(cos(a) * (s - 5)),
                    x + round(sin(a) * (s - 8)),
                    y - round(cos(a) * (s - 8)),
                    w=2,
                )
        self.arc(154, x, y, s - 4, s - 4, 202, 299)
        self.arc(161, x, y, s - 5, s - 5, 12, 130)
        self.arc(254, x, y, s - 7, s - 7, 219, 262, w=2)
        a = hour * pi / 6
        self.l(
            26,
            x + round(sin(a) * (s - 6)),
            y - round(cos(a) * (s - 6)),
            x,
            y,
            x - 2,
            y - s + 4,
        )
        self.e(79, x, y, 1)

    def frame(self, x, y, w, h, subject="peaks"):
        self.joinery(x, y, x + w, y + h, brass)
        self.r(26, x + 3, y + 3, x + w - 3, y + h - 3)
        self.r(215, x + 4, y + 4, x + w - 4, y + h - 4)
        cx = x + w // 2
        cy = y + h // 2
        if subject in ("peaks", "bridge", "sun", "ship"):
            self.r(91, x + 5, y + 5, x + w - 5, y + h - 6)
            self.e(207, cx + 4, cy - 2, min(5, h // 5))
            self.p(
                39,
                x + 5,
                cy + 1,
                x + w // 4,
                cy - 2,
                cx,
                cy + 3,
                x + w - 5,
                cy,
                x + w - 5,
                y + h - 5,
                x + 5,
                y + h - 5,
            )
            if subject == "bridge":
                for xx in (x + 9, x + w - 10):
                    self.l(20, xx, y + 6, xx, y + h - 6, w=2)
                self.cord(x + 8, y + 7, x + w - 9, y + 7, 7)
                self.l(20, x + 6, cy + 3, x + w - 5, cy + 3, w=2)
            if subject == "ship":
                self.p(232, cx, cy - 7, cx + 6, cy + 1, cx, cy + 1)
                self.l(20, cx - 7, cy + 2, cx + 7, cy + 2, w=2)
        elif subject == "photo":
            self.r(53, x + 5, y + 5, x + w - 5, y + h - 5)
            for a in (-1, 0, 1):
                xx = cx + a * 9
                yy = cy + abs(a) * 2
                self.e(26, xx, yy - 2, 4, 5)
                self.e(208, xx, yy - 1, 3)
                self.r(self.t[5], xx - 3, yy + 2, xx + 3, y + h - 5)
                self.dot(26, xx - 1, yy - 1)
                self.dot(26, xx + 2, yy - 1)
        else:
            self.r(64, x + 5, y + 5, x + w - 5, y + h - 5)
            self.l(136, cx, cy, cx, y + h - 6)
            self.leaf(cx, cy + 3, 1)
            self.flower(cx, cy - 3, self.t, 4)

    def dial(self, x, y, r=6, t=brass):
        self.e(ink, x, y, r + 1)
        self.e(t[4], x, y, r)
        self.e(t[2], x, y, r - 1)
        self.e(t[3], x - 1, y - 1, max(1, r - 3))
        if r > 9:
            self.arc(t[5], x, y, r - 2, r - 2, 194, 330, w=2)
            self.arc(t[1], x, y, r - 4, r - 4, 13, 165)
            self.e(t[2], x, y, r // 2)
            self.e(t[4], x - 1, y - 1, r // 2 - 1)
            self.e(t[5], x - 2, y - 2, r // 3)
            self.e(t[6], x - r // 5, y - r // 5, 2)
            for j in range(20):
                self.dot(
                    t[6],
                    x + round((r - 5) * cos(j * pi / 10)),
                    y + round((r - 5) * sin(j * pi / 10)),
                )
        self.l(t[6], x, y, x + self.i(-r + 2, r - 2), y - r + 2)

    def receiver(self, x, y, w=45, t=None):
        t = t or self.wood
        self.bevel(t, x, y - 26, x + w, y, 4)
        self.r(ink, x + 4, y - 22, x + w - 4, y - 10)
        self.r(73, x + 5, y - 21, x + w - 5, y - 12)
        for xx in range(x + 6, x + w - 5, 3):
            self.l(207, xx, y - 13, xx, y - 15 - xx % 3)
        self.l(162, x + w // 2, y - 21, x + w // 2, y - 12)
        self.l(194, x + 6, y - 20, x + w - 6, y - 20)
        for xx in (x + 7, x + w - 7):
            self.dial(xx, y - 6, 4)
        for xx in range(x + 14, x + w - 13, 3):
            self.l(t[1], xx, y - 7, xx, y - 4)
        self.light(x + w // 2, y - 15, 18, 13, 1, 0.36)

    def plan(self, x, y, w, h, t=paper, river=False):
        self.joinery(x - 3, y - 3, x + w + 3, y + h + 3)
        self.r(t[4], x, y, x + w, y + h)
        self.grain(t, x, y, x + w, y + h, 4)
        for xx in range(x + 10, x + w - 5, 12):
            self.l(t[3], xx, y + 4, xx, y + h - 4)
        for yy in range(y + 8, y + h, 9):
            self.l(t[3], x + 2, yy, x + w - 3, yy)
        cx = x + w // 2
        cy = y + h // 2
        pts = [
            x + 2,
            y + 6,
            cx - 6,
            cy - 8,
            cx + 2,
            cy + 3,
            cx + 18,
            cy + 6,
            x + w - 3,
            y + h - 9,
        ]
        self.l(jade[3] if river else t[2], *pts, w=6 if river else 3)
        self.l(jade[5] if river else t[6], *pts)
        for k in range(12):
            a = self.i(x + 6, x + w - 12)
            b = self.i(y + 6, y + h - 10)
            self.l(t[2], a, b, a + 4, b, a + 4, b + 2)
            self.l(t[1], a, b + 4, a + 6, b + 4)
        self.e(79, cx + 3, cy + 3, 7, 7, True)
        for a in (x + 1, x + w - 1):
            for b in (y + 1, y + h - 1):
                self.nail(a, b)
        self.light(cx, cy, w // 2 + 15, h // 2 + 15, 1, 0.69)

    def quilt(self, x, y, w, h, t):
        self.r(ink, x, y, x + w, y + h)
        for j in range(3):
            for k in range(w // 10):
                a = x + 1 + k * 10
                b = y + 1 + j * (h - 1) // 3
                z = y + (j + 1) * (h - 1) // 3
                c = (t, bronze, red, t, plum, pine)[(k + j + self.d) % 6]
                self.r(c[4], a, b, a + 9, z)
                self.p(c[3], a, b, a + 8, z, a, z)
                self.l(c[5], a + 2, b + 1, a + 7, b + 1)
                self.dot(c[6], a + 5, (b + z) // 2)
        for a in range(x + 2, x + w - 2, 5):
            self.l(t[5], a, y + h - 2, a, y + h + 3)

    def bed(self, x, y, w, bunk):
        # A pillow sits clear of the quilt, with a short rail in front.
        self.r(deep, x + 4, y - 30, x + w + 4, y + 2)
        for a in (x, x + w):
            self.bevel(self.wood, a - 5, y - (118 if bunk else 66), a + 5, y)
            self.e(26, a, y - (117 if bunk else 67), 6)
            self.e(154, a, y - (119 if bunk else 69), 4)
            self.dot(247, a - 1, y - (120 if bunk else 70))
        for k in range(1 + int(bunk)):
            b = y - k * 64
            self.joinery(x + 4, b - 18, x + w - 4, b - 7)
            self.r(26, x + 5, b - 39, x + w - 6, b - 18)
            self.r(208, x + 6, b - 38, x + w - 6, b - 20)
            self.r(161, x + 6, b - 26, x + w - 6, b - 19)
            self.l(232, x + 8, b - 35, x + w - 7, b - 35)
            for a in (x + 20, x + 39):
                self.p(
                    26,
                    a - 15,
                    b - 40,
                    a - 10,
                    b - 52,
                    a + 9,
                    b - 51,
                    a + 12,
                    b - 36,
                    a + 5,
                    b - 31,
                    a - 11,
                    b - 32,
                )
                self.p(
                    161,
                    a - 13,
                    b - 39,
                    a - 10,
                    b - 51,
                    a + 8,
                    b - 50,
                    a + 10,
                    b - 37,
                    a + 4,
                    b - 32,
                    a - 9,
                    b - 33,
                )
                self.p(
                    232,
                    a - 13,
                    b - 39,
                    a - 9,
                    b - 50,
                    a + 6,
                    b - 49,
                    a + 8,
                    b - 37,
                    a - 9,
                    b - 36,
                )
            self.quilt(x + 45, b - 39, (w - 50) // 10 * 10, 24, self.t)
            self.l(208, x + 12, b - 36, x + 19, b - 39, x + 24, b - 38)
            self.l(254, x + 30, b - 46, x + 38, b - 48, x + 46, b - 46)
            self.l(161, x + 33, b - 34, x + 38, b - 38)
            for xx in range(x + 53, x + w - 6, 19):
                self.l(self.t[1], xx, b - 29, xx + 2, b - 25, xx + 2, b - 18)
                self.l(self.t[5], xx + 1, b - 31, xx + 3, b - 25, xx + 3, b - 20)
        if bunk:
            for a in (x + 8, x + 29):
                self.bevel(oak, a - 2, y - 80, a + 2, y)
            for b in range(y - 68, y - 5, 11):
                self.bevel(oak, x + 9, b, x + 28, b + 4)

    def teapot(self, x, y, t=blue):
        self.e(26, x + 8, y - 10, 7, 6, True)
        self.e(t[5], x + 8, y - 10, 6, 5, True)
        self.p(ink, x - 5, y - 4, x - 16, y - 16, x - 11, y - 16, x - 2, y - 9)
        self.p(t[5], x - 7, y - 6, x - 14, y - 15, x - 11, y - 15, x - 5, y - 11)
        self.e(26, x, y - 7, 9, 8)
        self.e(t[5], x, y - 8, 8, 7)
        self.e(t[6], x - 3, y - 9, 4, 5)
        self.arc(t[3], x, y - 8, 8, 7, -30, 134, w=2)
        self.e(t[2], x, y - 15, 7, 2)
        self.l(t[6], x - 5, y - 16, x + 5, y - 16)
        self.e(154, x, y - 18, 2)
        self.flower(x, y - 7, red, 1)

    def flat(self):
        a = self.address
        self.window(186, 48, 303, 139, 3, 0, moon=(269, 74))
        # Family bunk rooms, a ship's galley, and two working households.
        for x, s in ((158, 1), (330, -1)):
            self.joinery(x - 10, 43, x + 10, 146)
            for y in range(49, 139, 13):
                self.bevel(self.wall, x - 7, y, x + 7, y + 10)
                self.l(142, x - 5, y + 2, x + 6, y + 2)
        self.bed(38, 184, 101, a in (2, 15, 20))
        self.table(164, 146, 316, 191, under="books")
        self.bottle(184, 148)
        self.pot(202, 146, 7, bronze, self.t, 18)
        self.table(327, 148, 447, 192, under="grate")
        self.cabinet(397, 63, 449, 143, "bottles" if a in (20, 29) else "books")
        self.lantern(240, 34, 21, 0)
        self.lantern(426, 131, 8, 1, False)
        self.lantern(24, 81, 8, 1)
        if a == 2:
            self.frame(342, 74, 42, 34, "photo")
            for k in range(3):
                x = 331 + k * 17
                self.e(26, x, 143, 9, 5)
                self.e(215, x, 142, 8, 4)
                self.e(79, x, 141, 6, 2)
                self.l(208, x - 2, 140, x + 8, 129)
        elif a == 15:
            self.frame(332, 71, 53, 42, "sun")
            self.clock(359, 47, 14, 18)
            self.teapot(364, 147, red)
        elif a == 20:
            self.frame(342, 61, 41, 39, "ship")
            self.cord(332, 37, 392, 42, 13, 93, 3)
            for x in (346, 365, 380):
                self.r(26, x - 1, 108, x + 1, 124)
                self.e(39, x, 130, 7)
                self.e(105, x, 129, 6)
                self.e(73, x, 129, 5)
        elif a == 29:
            self.teapot(253, 148, jade)
            self.pot(361, 148, 13, copper, lilac, 39)
            self.frame(51, 58, 66, 48, "bridge")
            self.vine(376, 19, 78, moss, lilac)
        elif a == 36:
            self.clock(88, 79, 28, 11)
            self.clock(359, 81, 20, 6)
            self.stack(347, 147, 36, 5)
            self.receiver(262, 146, 41)
        else:
            self.frame(43, 58, 43, 36, "photo")
            self.frame(94, 56, 40, 33, "bridge")
            for x in (350, 376):
                self.e(26, x, 142, 11, 7)
                self.e(116, x, 141, 10, 6)
                self.e(232, x, 139, 10, 4)
                self.e(93, x, 139, 8, 3)
                self.l(207, x + 1, 137, x + 9, 126)
            self.clock(358, 72, 17, 8)
        self.vine(9, 27, 96, moss, self.t)
        self.pot(453, 189, 11, oak, self.t, 23)

    def suite(self):
        a = self.address
        self.window(187, 22, 305, 140, 2, circle=True, moon=(263, 67))
        self.bed(43, 185, 124, False)
        self.cabinet(415, 57, 463, 186, "books")
        self.table(324, 136, 406, 183, under="cloth")
        self.lantern(410, 87, 11, 1)
        self.pot(396, 137, 9, pine, self.t, 27)
        self.lantern(50, 84, 12)
        self.quilt(158, 142, 20, 32, self.t)
        for k in (-1, 1):
            self.vine(246 + k * 70, 0, self.i(53, 90), moss, self.t)
        if a == 7:
            self.quilt(87, 53, 70, 49, red)
            self.cord(80, 47, 166, 47, 4, 93, 3)
            self.stack(334, 134, 28, 6, True)
            self.frame(329, 44, 39, 33, "photo")
        elif a == 17:
            self.frame(83, 43, 45, 44, "photo")
            self.frame(137, 61, 33, 28, "photo")
            self.frame(327, 53, 42, 39, "photo")
            self.e(26, 352, 112, 18, 22)
            self.e(154, 352, 112, 16, 20)
            self.e(91, 352, 112, 13, 17)
            self.l(211, 343, 117, 357, 100, w=2)
            self.bottle(364, 137, rose)
        elif a == 22:
            self.plan(76, 50, 87, 49)
            self.frame(328, 58, 47, 35, "ship")
            self.receiver(334, 136, 43)
            self.dial(117, 118, 14)
        else:
            self.frame(87, 54, 69, 42, "sun")
            self.clock(355, 68, 19, 6)
            self.bevel(slate, 334, 109, 368, 137)
            self.bevel(slate, 342, 104, 357, 110)
            self.e(ink, 352, 123, 10)
            self.e(91, 352, 123, 8)
            self.e(15, 352, 123, 6)
            self.e(194, 349, 120, 2)
            self.pot(22, 180, 12, copper, rose, 41)
        self.pot(455, 188, 12, brass, self.t, 33)

    def stitchery(self):
        a = self.address
        self.window(199, 65, 337, 139, 4, 22, moon=(251, 83))
        self.cabinet(59, 49, 175, 177, "rolls")
        self.table(190, 142, 389, 181, under="cloth")
        self.stack(203, 144, 31, 5, True)
        # Belt-driven treadle machine. Its flywheel clears the window mask.
        self.bevel(oak, 278, 143, 332, 150)
        self.bevel(brass, 310, 126, 321, 144)
        self.bevel(brass, 286, 122, 319, 131)
        self.r(ink, 284, 126, 291, 136)
        self.l(207, 287, 131, 287, 143)
        self.e(ink, 325, 132, 10)
        self.e(154, 325, 132, 8)
        self.e(26, 325, 132, 6)
        self.l(207, 320, 126, 330, 138)
        self.l(207, 319, 137, 331, 127)
        self.e(226, 325, 132, 2)
        self.quilt(242, 145, 30, 26, self.t)
        self.lantern(155, 42, 13)
        self.lantern(398, 40, 11)
        self.vine(38, 21, 88, moss, self.t)
        self.pot(26, 183, 12, pine, self.t, 33)
        self.cord(172, 16, 354, 12, 19, 26, 2)
        if a == 0:
            for x, y, s, t in (
                (201, 40, 14, red),
                (244, 31, 17, bronze),
                (326, 42, 20, rose),
            ):
                self.p(ink, x - s, y, x, y - s, x + s, y, x, y + s + 5)
                self.p(t[4], x - s + 2, y, x, y - s + 2, x + s - 2, y, x, y + s + 3)
                self.p(
                    t[6],
                    x - s + 2,
                    y,
                    x,
                    y - s + 2,
                    x,
                    y,
                    x + s - 2,
                    y,
                    x,
                    y + s + 3,
                    x,
                    y,
                )
                self.l(26, x - s, y, x + s, y)
                self.l(26, x, y - s, x, y + s + 6)
                self.cord(x, y + s + 5, x - 17, y + s + 20, 8, 116, 2)
            self.e(247, 326, 40, 8)
            self.e(80, 330, 38, 7)
            self.cabinet(396, 78, 451, 179, "cloth")
            self.pot(365, 143, 7, pine, rose, 14)
        elif a == 16:
            self.cabinet(394, 66, 451, 179, "rolls")
            for i in range(7):
                x = 190 + 24 * i
                t = (plum, rose, red, pine, bronze, blue, lilac)[i]
                self.quilt(x, 31, 10, 21, t)
            self.e(rose[3], 364, 115, 18, 15)
            for x in (356, 370):
                self.e(rose[5], x, 101, 6, 12)
                self.e(rose[6], x, 101, 3, 7)
                self.e(232, x, 115, 4)
                self.e(ink, x, 115, 2)
            self.bevel(rose, 354, 126, 375, 142)
        elif a == 25:
            self.cabinet(396, 71, 449, 179, "bottles")
            for x in (208, 241, 264, 304):
                self.l(154, x, 32, x, 42)
                self.p(rose[4], x - 5, 43, x, 39, x + 5, 43, x + 7, 54, x - 9, 54)
                self.l(232, x - 6, 50, x + 6, 50)
            for k in range(6):
                x = self.i(345, 379)
                y = self.i(111, 134)
                self.l(232, x, y, x, 144, w=3)
                self.e(lilac[2], x, y, 10, 6)
                self.e(lilac[5], x, y - 2, 9, 4)
                self.e(251, x - 2, y - 4, 2)
                self.light(x, y, 17, tone=3, power=0.5)
        elif a == 31:
            self.plan(373, 66, 61, 55)
            for i in range(8):
                x = 383 + i % 4 * 13
                y = 81 + i // 4 * 21
                self.leaf(x, y, 1, (leaf, moss, jade, pine)[i % 4], 4, 9)
            for x in range(196, 339, 23):
                self.vine(x, 24, self.i(16, 37), moss, rose)
            for x in range(347, 387, 10):
                self.bottle(x, 144)
            self.pot(432, 177, 13, copper, lilac, 34)
        else:
            self.frame(372, 69, 59, 45, "photo")
            for x in range(200, 334, 32):
                self.p(
                    blue[1],
                    x - 12,
                    38,
                    x - 5,
                    33,
                    x + 5,
                    33,
                    x + 12,
                    38,
                    x + 10,
                    45,
                    x + 7,
                    44,
                    x + 7,
                    58,
                    x - 7,
                    58,
                    x - 7,
                    44,
                    x - 10,
                    45,
                )
                self.r(blue[4], x - 6, 36, x + 6, 56)
                self.l(194, x - 6, 39, x, 43, x + 6, 39)
            self.stack(350, 142, 27, 4, True)
            self.cabinet(407, 128, 453, 181, "drawers")

    def dispatch(self):
        a = self.address
        self.window(68, 14, 417, 114, 10, 34, moon=(237, 43))
        # Iron colonnade with vented spandrels. Signal lamps on the left
        # and the animated switchboard use fixed positions in nh_upper.
        for x in (63, 181, 300, 420):
            self.bevel(slate, x - 6, 0, x + 6, 119)
            self.l(105, x - 3, 6, x - 3, 114, w=2)
            for y in (9, 41, 104):
                self.bevel(brass, x - 9, y, x + 9, y + 8)
        for x in (122, 240, 360):
            self.arc(ink, x, 50, 56, 49, 180, 360, w=6)
            self.arc(105, x, 50, 56, 49, 180, 360, w=2)
            self.l(ink, x - 54, 48, x + 54, 48, w=3)
            for u in (-32, 0, 32):
                self.l(20, x, 48, x + u, 10, w=2)
        self.table(53, 151, 432, 191, under="grate")
        self.cabinet(432, 88, 473, 196, "drawers")
        self.lantern(455, 78, 10, 1)
        for x in (154, 326):
            self.lantern(x, 30, 10, 1)
        self.bevel(brass, 105, 115, 207, 151)
        self.bevel(self.wall, 109, 119, 203, 148, 2)
        for j in range(5):
            x = 122 + j * 17
            self.l(93, x, 123, x, 145)
            self.r(26, x - 4, 128, x + 4, 135)
            for y in (123, 141):
                self.nail(x, y, 194)
        for y in (125, 137, 144):
            self.l(207, 117, y, 196, y)
        self.bevel(brass, 38, 44, 46, 186)
        self.bevel(oak, 23, 39, 61, 115)
        for y, c, d in ((56, 122, 218), (78, 135, 247), (100, 103, 162)):
            self.e(26, 42, y, 11)
            self.e(93, 42, y, 9)
            self.e(ink, 42, y, 8)
            self.e(c, 42, y, 6)
            self.e(d, 41, y - 1, 4)
            self.e(254, 39, y - 3, 1)
            self.light(42, y, 23, tone=3 if y == 56 else 2, power=0.8)
        self.stack(220, 153, 31, 3)
        if a in (4, 13, 38):
            x = 281 if a != 13 else 267
            self.clock(x, 126, 22, (10 if a == 4 else 5 if a == 38 else 11))
            if a == 4:
                for k in range(8):
                    u = 192 + k * 14
                    y = 22 + round(sin(k * 0.49) * 10)
                    self.p((154, 156, 194)[k % 3], u, y, u + 11, y + 2, u + 5, y + 16)
            if a == 13:
                self.r(26, 292, 131, 324, 151)
                self.r(232, 293, 132, 323, 150)
                self.l(109, 294, 134, 308, 144, 322, 134)
                self.e(79, 309, 144, 3)
            if a == 38:
                self.receiver(313, 152, 57)
                self.frame(425, 37, 35, 31, "bridge")
        elif a == 9:
            self.bevel(slate, 252, 112, 375, 154)
            for x in (272, 312, 349):
                self.clock(x, 132, 14, self.i(3, 9))
            self.l(103, 310, 113, 316, 119, w=2)
            for x in (215, 227, 382, 397):
                self.bevel(copper, x, 102, x + 8, 151)
                self.bevel(brass, x - 1, 114, x + 9, 122)
        elif a in (21, 44):
            self.plan(269, 111, 65, 40, blue, True)
            self.e(207, 361, 119, 6, 6, True)
            self.l(207, 361, 125, 361, 147, w=3)
            self.l(207, 349, 129, 373, 129, w=3)
            self.arc(207, 361, 131, 17, 16, 20, 160, w=3)
            self.stack(388, 153, 27, 6)
        elif a == 26:
            self.receiver(264, 152, 70)
            self.cord(314, 130, 367, 103, 14, 26, 2)
            self.bevel(brass, 347, 103, 375, 151)
            for y in range(107, 135, 4):
                self.l(26, 352, y, 371, y)
            self.dial(361, 143)
        else:
            for i in range(3):
                self.pot(279 + 49 * i, 154, 10, bronze, self.t, 24 + 8 * i)
            self.vine(408, 20, 72, moss, rose)
        self.bottle(79, 152)
        for x in (91, 398):
            self.dial(x, 143, 8)
            self.l(ink, x, 140, x + 6, 124, w=3)
            self.e(116, x + 6, 124, 4)

    def workshop(self):
        a = self.address
        self.window(132, 42, 368, 107, 5)
        self.cabinet(397, 49, 463, 177, "drawers" if a in (10, 40) else "books")
        self.table(45, 135, 398, 179, under="grate")
        self.joinery(27, 51, 107, 132)
        self.r(26, 31, 56, 103, 126)
        for y in range(60, 123, 6):
            for x in range(36, 104, 6):
                self.dot(93, x, y)
        for x in (43, 59, 75, 91):
            h = self.i(17, 30)
            self.e(144, x, 70, 5)
            self.e(26, x, 67, 3)
            self.l(144, x, 74, x, 74 + h, w=3)
            self.l(176, x - 1, 74, x - 1, 74 + h)
            self.r(79, x - 2, 74 + h, x + 2, 86 + h)
            self.l(156, x - 1, 76 + h, x - 1, 84 + h)
        for x in (113, 244, 375):
            self.lantern(x, 34, 7, 2)
        # A small oscilloscope with a live waveform at x 359, y 114.
        self.bevel(slate, 336, 96, 386, 136)
        self.bevel(jade, 341, 100, 377, 126, 2)
        for x in range(344, 376, 5):
            self.l(77, x, 103, x, 123)
        for y in range(104, 124, 5):
            self.l(77, 344, y, 374, y)
        for x in (345, 356, 367, 378):
            self.dial(x, 131, 3)
        self.light(359, 114, 29, tone=3, power=0.8)
        self.cord(330, 121, 343, 134, 12, ink, 2)
        self.receiver(125, 134, 46, oak)
        self.stack(289, 134, 34, 3)
        if a == 5:
            self.receiver(187, 135, 76, pine)
            self.l(26, 199, 109, 172, 68, w=2)
            self.l(144, 199, 108, 172, 68)
            self.l(26, 250, 110, 275, 65, w=2)
            self.l(144, 250, 108, 275, 65)
            self.dial(225, 100, 14)
            self.frame(421, 24, 32, 24, "ship")
        elif a == 6:
            for x in (184, 196, 208, 220):
                self.bevel(brass, x, 89, x + 11, 137)
                for y in range(92, 132, 4):
                    self.l(26, x + 1, y, x + 10, y - 1, w=2)
                    self.l(184, x + 1, y + 1, x + 10, y)
            self.dial(259, 110, 23)
            for j in range(20):
                self.dot(
                    247,
                    259 + round(cos(j * pi / 10) * 20),
                    110 + round(sin(j * pi / 10) * 20),
                )
        elif a == 10:
            self.bevel(self.wood, 181, 112, 241, 133)
            for i in range(7):
                x = 186 + 8 * i
                self.l(105, x, 92, x, 117, w=3)
                self.r(91, x - 3, 89, x + 3, 94)
                self.l(215, x - 3, 89, x + 2, 89)
                for y in range(98, 116, 4):
                    self.l(176, x - 2, y, x + 2, y - 1)
            self.receiver(248, 135, 36, copper)
        elif a == 19:
            self.clock(232, 103, 26, 7)
            self.arc(90, 232, 103, 21, 21, 0, 180, w=7)
            for j in range(4):
                self.cord(265, 85 + j * 3, 298, 117, 17, 93)
            self.bottle(192, 134, blue, 2)
        elif a == 28:
            for x in (193, 223, 253):
                self.bevel(brass, x, 86, x + 15, 136)
                self.bevel(copper, x - 2, 100, x + 17, 111)
                self.e(26, x + 7, 102, 13)
                self.e(116, x + 7, 102, 12)
                self.e(26, x + 7, 102, 9)
                for j in range(5):
                    self.l(
                        116,
                        x + 7,
                        102,
                        x + 7 + round(10 * cos(j * 1.257)),
                        102 + round(10 * sin(j * 1.257)),
                        w=2,
                    )
                self.e(207, x + 7, 102, 3)
        elif a == 40:
            self.receiver(187, 136, 72, blue)
            self.cabinet(410, 46, 466, 173, "bottles")
            for x in (273, 285, 297, 310):
                self.bottle(x, 121)
            self.cord(266, 120, 321, 79, 24, 26, 3)
        else:
            self.joinery(183, 110, 272, 136)
            for x in range(192, 271, 14):
                u = x + self.i(-17, 17)
                v = self.i(57, 87)
                self.l(ink, x, 119, u, v, w=4)
                self.l(144, x, 118, u, v, w=2)
                self.e(207, u, v, 2)
                for j in range(3):
                    self.l(176, u - 6, v + 5 * j, u + 6, v + 5 * j)
        self.vine(467, 17, 95, moss, self.t)
        for x in range(34, 72, 8):
            self.cord(x, 20, x + 50, 12, 29 + x % 8, 93, 2)

    def conservatory(self):
        a = self.address
        self.window(118, -15, 362, 146, 7, 0, moon=(298, 78))
        for x in (122, 178, 302, 358):
            self.arc(ink, x, 69, 61, 56, 182, 358, w=5)
            self.arc(105, x, 69, 61, 56, 182, 358, w=2)
        for y in (19, 68):
            self.l(ink, 114, y, 365, y, w=4)
            self.l(105, 114, y, 365, y)
        self.e(26, 240, 39, 24)
        self.e(154, 240, 39, 22)
        self.e(44, 240, 39, 20)
        for j in range(8):
            x = 240 + round(cos(pi * j / 4) * 13)
            y = 39 + round(sin(pi * j / 4) * 13)
            self.e(self.t[1], x, y, 6)
            self.e(self.t[5], x, y, 5)
            self.e(207, x, y, 3)
        self.e(247, 240, 39, 6)
        self.light(240, 39, 42)
        self.table(99, 145, 382, 177, pine, "grate")
        for x in (14, 29, 54, 80, 102, 379, 399, 418, 444, 458, 469):
            self.vine(
                x,
                0,
                self.i(46, 105),
                self.pick((moss, leaf, pine)),
                self.pick((self.t, lilac, rose)),
            )
        for x in (22, 390):
            self.table(x, 135, x + 67, 179, pine)
            for k in range(3):
                self.pot(
                    x + 11 + 21 * k,
                    135,
                    self.i(7, 11),
                    self.pick((brass, pine, red)),
                    self.pick((rose, lilac, self.t)),
                    self.i(24, 46),
                )
        for x in (83, 397):
            self.lantern(x, 72, 8, 1)
        for x in range(125, 361, 17):
            if abs(x - 240) > 52:
                self.pot(x, 145, 6, pine, self.t, 13)
        if a == 1:
            self.pot(231, 145, 15, copper, None, 41)
            for x, y in ((223, 98), (241, 106), (232, 118), (246, 91)):
                self.e(66, x, y, 5)
                self.e(145, x, y - 1, 4)
                self.e(226, x - 1, y - 2, 2)
                self.leaf(x, y - 4, 1)
            self.l(43, 248, 107, 257, 125)
            self.r(232, 252, 120, 263, 127)
            self.l(93, 254, 124, 260, 124)
        elif a == 12:
            for i in range(3):
                self.pot(204 + i * 32, 145, 12, rose, lilac, 25 + i * 8)
            self.frame(144, 82, 41, 32, "flower")
        elif a == 27:
            self.pot(245, 146, 17, pine, None, 26)
            self.l(26, 212, 145, 212, 76, 244, 76, 244, 87, w=5)
            self.l(154, 211, 145, 211, 75, 244, 75)
            self.lantern(244, 90, 12, 2, False)
            self.spray(263, 144, 22, 23, moss, rose)
        elif a == 30:
            self.pot(243, 147, 16, oak, None, 48)
            self.stack(186, 146, 33, 5)
            self.books(267, 145, 306, 25)
            self.l(93, 254, 117, 260, 132)
            self.r(232, 254, 118, 267, 125)
            for x in range(257, 265, 3):
                self.l(43, x, 120, x, 123)
        elif a == 32:
            self.bevel(brass, 193, 104, 287, 146)
            self.r(26, 198, 109, 282, 140)
            for i in range(8):
                x = 204 + i * 10
                self.r(161, x - 4, 120, x + 4, 139)
                self.r(self.pick((90, 135, 116, 80, 77)), x - 3, 120, x + 3, 125)
                self.leaf(x - 2, 132, 1, leaf)
                self.nail(x, 115)
        else:
            for x in (203, 240, 277):
                self.bevel(oak, x - 15, 95, x + 15, 144)
                for y in range(101, 138, 6):
                    self.l(26, x - 12, y, x + 12, y)
                self.pot(x, 146, 8, brass, rose, 23)
                self.l(26, x, 95, x, 81, w=2)
                self.p(self.t[5], x, 82, x + 21, 84, x, 89)
        self.pot(16, 189, 14, pine, self.t, 23)
        self.pot(455, 186, 15, copper, rose, 28)

    def speaker(self, x, y):
        self.bevel(self.wood, x, y - 47, x + 33, y)
        for v, r in ((y - 35, 7), (y - 15, 12)):
            self.e(ink, x + 16, v, r + 1)
            self.e(73, x + 16, v, r)
            self.e(20, x + 16, v, r - 2)
            self.e(93, x + 16, v, r - 4)
            self.e(26, x + 16, v, r - 5)
            self.dot(207, x + 15, v - 1)

    def studio(self):
        a = self.address
        self.window(179, 25, 308, 100, 4, 15, moon=(216, 43))
        self.cabinet(413, 48, 467, 169, "books")
        self.cabinet(22, 52, 74, 168, "drawers")
        self.table(77, 123, 404, 168, under="books")
        self.speaker(80, 124)
        self.speaker(368, 124)
        self.bevel(brass, 320, 36, 386, 80)
        self.bevel(jade, 324, 40, 382, 75, 2)
        for x in range(328, 382, 5):
            self.l(77, x, 45, x, 70)
        for y in range(45, 72, 5):
            self.l(77, 328, y, 378, y)
        self.light(355, 60, 51, tone=3, power=0.54)
        for x in (112, 397):
            self.lantern(x, 32, 9, 1)
        self.bevel(self.wood, 123, 99, 287, 132)
        for x in range(128, 281, 5):
            self.r(26, x, 109, x + 5, 125)
            self.r(232, x, 110, x + 3, 123)
            if x % 35 not in (3, 18):
                self.r(ink, x + 2, 109, x + 4, 117)
        self.receiver(298, 125, 60)
        self.frame(110, 51, 45, 35, "bridge" if a == 14 else "photo")
        for k in range(4):
            x = 176 + k * 21
            self.l(154, x, 104, x + 11, 104)
        if a == 3:
            for x in (170, 210, 250):
                self.e(26, x, 98, 16)
                self.e(154, x, 97, 14)
                self.e(26, x, 97, 11)
                for k in range(3):
                    self.e(
                        207,
                        x + round(7 * cos(k * 2.1)),
                        97 + round(7 * sin(k * 2.1)),
                        4,
                    )
                self.e(144, x, 97, 2)
            self.l(26, 170, 82, 250, 82)
        elif a == 14:
            self.bevel(plum, 175, 74, 258, 110)
            self.r(15, 180, 79, 253, 103)
            for i in range(16):
                x = 181 + i * 4
                self.r((194, 157, 218)[i % 3], x, 101 - self.i(2, 19), x + 2, 101)
            self.frame(385, 48, 32, 24, "photo")
        elif a == 33:
            self.pot(163, 106, 11, brass, lilac, 27)
            self.pot(287, 118, 14, pine, rose, 29)
            self.vine(154, 7, 47, moss, lilac)
            self.vine(322, 4, 74, leaf, rose)
        elif a == 37:
            for x in (145, 264):
                self.arc(26, x, 92, 15, 18, 160, 380, w=6)
                self.arc(154, x, 92, 15, 18, 160, 380, w=2)
                for k in (-1, 1):
                    self.bevel(blue, x + k * 14 - 4, 89, x + k * 14 + 4, 102)
            self.cord(141, 101, 255, 96, 8, 26, 2)
            self.e(15, 208, 89, 24, 10)
            self.e(101, 208, 88, 23, 8)
            self.p(101, 226, 91, 234, 89, 242, 77, 233, 79, 227, 86)
            self.e(251, 194, 86, 2)
        else:
            self.plan(112, 53, 52, 39, blue, True)
            self.clock(297, 87, 16, 7)
            self.cord(122, 23, 382, 13, 18, 39, 2)
        self.l(ink, 291, 123, 291, 79, 266, 70, w=5)
        self.l(144, 290, 123, 290, 79, 267, 71)
        self.e(26, 264, 70, 9, 5)
        self.e(105, 263, 69, 8, 4)
        for x in range(256, 264, 3):
            self.l(20, x, 66, x, 72)
        self.cord(294, 124, 342, 124, 14, 26, 2)

    def survey(self):
        a = self.address
        self.window(196, 31, 404, 120, 6, 22, moon=(301, 65))
        self.cabinet(21, 44, 74, 166, "books")
        self.cabinet(417, 39, 465, 168, "bottles" if a == 24 else "books")
        self.table(83, 126, 406, 170, under="grate")
        self.plan(92, 44, 87, 63, blue if a == 8 else paper, a in (18, 24, 47))
        self.stack(105, 126, 29, 4)
        self.books(154, 127, 186, 23)
        self.lantern(243, 34, 8, 1)
        self.lantern(375, 34, 8, 1)
        # Brass telescope aimed above the quay. Its silhouette also defines
        # the opaque part of the outside-light mask in the room shader.
        for v in (-1, 1):
            self.l(ink, 344, 100, 344 + v * 13, 132, w=6)
            self.l(154, 344, 100, 344 + v * 13, 132, w=3)
        self.l(26, 309, 108, 373, 85, w=14)
        self.l(135, 309, 107, 373, 84, w=11)
        self.l(207, 309, 103, 373, 80, w=3)
        self.l(66, 309, 111, 373, 88, w=3)
        for x in (310, 322, 359, 370):
            y = round(107 - (x - 309) * 0.35)
            self.l(26, x - 3, y - 7, x + 2, y + 7, w=5)
            self.l(184, x - 3, y - 7, x + 2, y + 7, w=2)
        self.dial(344, 103, 7)
        if a == 8:
            for x, y in ((111, 61), (146, 67), (130, 89)):
                self.flower(x, y, blue, 5)
                self.l(194, x, y + 3, x + 4, y + 15)
            for x in (201, 217, 239):
                self.flower(x, 123, brass, 4)
        elif a == 11:
            self.clock(137, 76, 23, 10)
            for k in range(5):
                self.l(116, 76, 63 + k * 7, 98 - k, 63 + k * 7, w=2)
            self.bevel(brass, 201, 70, 214, 129)
            for y in range(76, 125, 5):
                self.l(26, 204, y, 209 + y % 3, y)
        elif a == 18:
            self.bevel(red, 205, 115, 261, 132)
            self.r(232, 207, 117, 259, 130)
            self.l(93, 233, 117, 233, 130)
            for y in range(118, 129, 4):
                for x in (214, 241):
                    self.l(109, x, y, x + 13, y)
            self.bottle(297, 127, pine)
        elif a == 23:
            self.frame(98, 53, 76, 44, "bridge")
            self.l(26, 203, 123, 203, 69, 242, 69, 239, 72, 195, 72, w=4)
            self.l(184, 203, 122, 203, 69, 242, 69)
            self.l(26, 208, 70, 215, 58, 239, 69)
            self.l(26, 214, 72, 214, 95)
            self.joinery(205, 95, 222, 114)
        elif a == 24:
            for x in (195, 211, 298, 312):
                self.bottle(x, 127, blue, 2)
            self.vine(175, 17, 78, moss, lilac)
        elif a == 35:
            self.frame(101, 54, 69, 40, "bridge")
            for x in (166, 202, 391):
                self.pot(x, 128, 11, bronze, rose, 24)
            self.vine(414, 20, 89, leaf, rose)
        else:
            self.cord(185, 24, 315, 20, 16, 26, 2)
            for x in (197, 226, 265, 293):
                self.p(red[4], x, 37, x + 19, 40, x + 19, 44, x, 46)
                self.r(232, x + 4, 38, x + 7, 44)
            self.clock(136, 77, 19, 9)
            self.receiver(283, 129, 36)
        self.lantern(400, 110, 8, 1, False)

    def braid(self, x, y, u, v, sag, t):
        self.cord(x, y, u, v, sag, 26, 3)
        self.cord(x, y - 1, u, v - 1, sag, t[5], 1)
        for j in range(1, 10):
            q = j / 10
            a = round(x + q * (u - x))
            b = round(y + q * (v - y) + 4 * q * (1 - q) * sag)
            self.l(t[2], a, b, a + 2, b + 5)
            self.e(t[5], a + 2, b + 5, 1)
            if j % 3 == 0:
                self.e(26, a + 2, b + 10, 3, 4)
                self.e(t[4], a + 2, b + 10, 2, 3)
                self.dot(t[6], a + 1, b + 9)

    def clutter(self):
        # Lived-in details within the unwalkable returns. Keep all floor
        # clutter inside the margins even when the room is mirrored.
        j = self.layout
        a = self.address
        t = self.t
        for side in (-1, 1):
            x = 12 if side == -1 else 467
            if (a + side * 3) % 4 in (0, 1):
                self.vine(x, 8, self.i(59, 109), moss, self.pick((rose, lilac, bronze)))
            else:
                for k in range(2):
                    xx = x + side * (k * 7 - 3)
                    self.bevel(bronze, xx - 2, 34, xx + 2, self.base - 9)
                    for y in (47, 102, self.base - 26):
                        self.bevel(slate, xx - 4, y, xx + 4, y + 5)
                        self.dot(207, xx - 1, y + 1)
            if j in (2, 6, 7):
                self.pot(x, self.base + 7, 8, self.wood, t, 24)
            elif j in (0, 3):
                self.spray(x, self.base, 11, 31, moss, t)
        if j == 0:
            # Hooks, small household utensils and hand-spun kitchen garlands.
            for x in (281, 294, 310):
                self.bottle(x, 146)
            if a in (2, 15, 20):
                self.braid(45, 37, 137, 35, 8, brass)
                for x in (64, 105, 128):
                    self.nail(x, 99)
            if a in (29, 36, 39):
                self.braid(38, 37, 137, 33, 8, t)
            self.l(self.wood[1], 334, 33, 431, 33, w=3)
            self.l(154, 334, 32, 431, 32)
            for x in (389, 409, 428):
                self.l(26, x, 32, x, 41)
                self.vine(x, 39, 18, self.pick((moss, leaf)), t)
            self.light(385, 134, 88, 63, 1, 0.62)
            self.light(54, 105, 55, 69, 1, 0.5)
        elif j == 1:
            # Route diagram, punched stops and two lever banks.
            for i in range(4):
                x = 114 + 21 * i
                self.l(194, x, 126, x + 11, 126, x + 14, 123, x + 19, 123)
                self.l(207, x, 140, x + 5, 140, x + 8, 143, x + 18, 143)
                self.dot(254, x + 6, 126)
                self.nail(x + 9, 146)
            for i in range(3):
                self.r(26, 55 + i * 6, 132, 59 + i * 6, 150)
                self.r(brass[5], 56 + i * 6, 135 + i * 2, 58 + i * 6, 138 + i * 2)
            self.light(132, 142, 67, 39, 1, 0.53)
            self.braid(32, 24, 113, 14, 7, brass)
            if a in (4, 34, 44):
                self.vine(419, 20, 50, moss, t)
            else:
                self.braid(346, 17, 442, 28, 7, t)
        elif j == 2:
            for x in (113, 237, 371):
                self.l(26, x - 9, 25, x + 9, 25, w=2)
                self.l(184, x - 5, 24, x + 5, 24)
            for x in (102, 111, 120):
                self.bottle(x, 135, brass)
            for x in (283, 307, 317):
                self.e(26, x, 133, 4, 2)
                self.l(176, x - 2, 132, x + 1, 132)
            self.cord(296, 133, 310, 107, 19, 26, 2)
            self.nail(296, 133)
            if a in (6, 28, 46):
                self.braid(281, 17, 367, 19, 8, copper)
            self.light(199, 126, 90, 29, 1, 0.69)
        elif j == 3:
            self.braid(17, 24, 163, 26, 12, t)
            self.braid(323, 24, 461, 26, 12, bronze)
            for x in (323, 378):
                self.bottle(x, 138, rose)
            for x in (181, 311):
                for y in range(40, 99, 6):
                    xx = x + self.i(-5, 5)
                    self.leaf(
                        xx, y, self.pick((-1, 1)), self.pick((leaf, moss)), self.i(3, 5)
                    )
                    if y % 12 == 4:
                        self.flower(xx + 2, y - 3, self.t)
            self.pot(26, 186, 10, self.wood, rose, 18)
            self.light(85, 135, 67, 47, 1, 0.63)
            self.light(388, 128, 71, 45, 1, 0.6)
        elif j == 4:
            for x in (353, 375):
                if a in (0, 41):
                    self.bottle(x, 147, red)
            self.braid(70, 28, 145, 23, 7, t)
            self.vine(450, 14, 47, moss, t)
            for x in (248, 260, 272):
                self.e(26, x, 141, 4, 2)
                self.bevel(self.pick((bronze, rose, jade)), x - 3, 128, x + 3, 139)
                self.r(93, x - 4, 128, x + 4, 130)
                self.l(207, x - 4, 128, x + 4, 128)
            self.light(302, 139, 58, 28, 1, 0.82)
        elif j == 5:
            for x in (44, 63, 92, 370, 421, 446):
                self.spray(
                    x,
                    124,
                    13,
                    39,
                    self.pick((leaf, moss)),
                    self.pick((bronze, t, rose, lilac)),
                )
            for x in (34, 96, 378, 436):
                self.vine(x, 131, self.i(23, 42), moss, t)
            self.light(237, 138, 83, 52, 3, 0.64)
        elif j == 6:
            self.braid(60, 28, 145, 19, 13, brass)
            for x in (90, 398):
                self.l(26, x, 83, x, 97, w=2)
                self.nail(x, 84)
            self.bevel(slate, 319, 83, 353, 98)
            for x in range(322, 350, 5):
                self.l(20, x, 85, x, 94, w=3)
                self.l(194, x - 1, self.i(86, 90), x + 1, 91)
            self.light(178, 117, 89, 34, 1, 0.55)
        else:
            self.braid(38, 20, 145, 22, 7, brass)
            self.light(142, 78, 57, 48, 1, 0.59)
            for x in (80, 91):
                self.bevel(paper, x - 4, 94, x + 4, 127, 4)
                self.e(26, x, 94, 4, 2)
                self.e(208, x, 94, 3, 1)
                self.r(79, x - 4, 111, x + 4, 114)
            self.bottle(376, 128, bronze)
            self.light(350, 112, 43, 34, 1, 0.65)

    def paint(self):
        self.wallwork()
        (
            self.flat,
            self.dispatch,
            self.workshop,
            self.suite,
            self.stitchery,
            self.conservatory,
            self.studio,
            self.survey,
        )[self.layout]()
        self.clutter()
        # Tie the floor to the footprint of the built-ins. Shade under the
        # bottom rail and keep the brightest streaks on the open walking area.
        y = self.base
        self.light(240, y - 1, 500, 17, 0, 1.05)
        for x in (23, 459):
            self.light(x, y - 7, 59, 52, 0, 0.94)
        return self.finish()


def build():
    assert len(SITES) == 48
    for d in range(8):
        sheet = Image.new("RGB", (1440, 540))
        for door in range(6):
            i = 6 * d + door
            assert (d, door) == (SITES[i]["d"], SITES[i]["door"])
            cell = Loft(i).paint()
            sheet.paste(cell, (door % 3 * 480, door // 3 * 270))
        sheet.save(ART / f"loft{d}.png")


if __name__ == "__main__":
    build()
