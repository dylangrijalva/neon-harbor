"""Native-grid drawing tools shared by the upstairs rooms and terrace paintings.

Color numbers follow the one-based line numbers in palette.hex. The drawing
surface is always a new opaque 480 x 270 pixel grid. No image inputs are used.
"""

from pathlib import Path
from math import sin, cos, pi, sqrt
from random import Random

from PIL import Image, ImageDraw
import numpy as np

ART = Path(__file__).resolve().parents[1] / "art"
PIGMENTS = [
    tuple(bytes.fromhex(s.strip()[1:]))
    for s in (ART / "palette.hex").read_text().splitlines()
]
assert len(PIGMENTS) == 256
RGB = np.array([PIGMENTS[-1]] + PIGMENTS[:-1], dtype=np.uint8)
# The same plum contour as the residents. Reserve deeper violet for cavities.
ink, deep, indigo, iron = 20, 8, 20, 31
# Ramps go from the darkest contour to the highlight on a beveled edge.
oak = (26, 43, 70, 93, 127, 184, 208)
bronze = (26, 46, 66, 104, 154, 207, 247)
blue = (8, 15, 39, 64, 101, 146, 194)
slate = (8, 20, 39, 73, 91, 144, 176)
pine = (4, 23, 44, 65, 82, 143, 199)
jade = (15, 23, 44, 77, 90, 122, 199)
red = (13, 25, 36, 79, 116, 156, 227)
rose = (11, 25, 41, 80, 130, 157, 212)
plum = (8, 20, 31, 74, 86, 132, 195)
moss = (9, 23, 37, 65, 98, 136, 188)
leaf = (5, 23, 37, 81, 107, 153, 188)
paper = (20, 43, 75, 109, 161, 215, 254)
brass = (13, 30, 66, 104, 135, 207, 247)
copper = (26, 36, 70, 116, 124, 184, 227)
lilac = (8, 28, 40, 85, 132, 195, 237)
DISTRICT = [red, copper, rose, blue, jade, moss, bronze, lilac]


# Directional color ramps for local illumination, deliberately quantized. A
# lookup table prevents independently drifting shades in the different rooms.
def _ramps():
    table = []
    colors = RGB.astype(np.float32)
    for drift in (
        (-48, -35, -19),
        (47, 23, 3),
        (75, 37, 6),
        (17, 42, 45),
        (56, 22, 38),
    ):
        ramp = [np.arange(256)]
        for j in range(1, 9):
            target = colors + np.array(drift) * (j / 8)
            if drift[0] < 0:
                target = np.maximum(target, [11, 10, 32])
            dist = np.sum(
                ((target[:, None, :] - colors[None, :, :]) * [1, 1.15, 0.85]) ** 2,
                axis=2,
            )
            ramp.append(dist.argmin(axis=1))
        table.append(np.stack(ramp))
    return np.array(table, dtype=np.uint8)


RAMPS = _ramps()


class Paint:
    def __init__(self, seed, d):
        self.im = Image.new("P", (480, 270), 8)
        self.im.putpalette(RGB.ravel().tolist())
        self.draw = ImageDraw.Draw(self.im)
        self.rand = Random(seed * 4409 + 7907)
        self.i = self.rand.randint
        self.pick = self.rand.choice
        self.d = d
        self.seed = seed
        self.accent = DISTRICT[d]
        self.lights = []

    def r(self, c, x, y, u, v):
        self.draw.rectangle((min(x, u), min(y, v), max(x, u), max(y, v)), c)

    def l(self, c, *xy, w=1):
        self.draw.line(xy, c, width=w)

    def p(self, c, *xy):
        self.draw.polygon(xy, c)

    def dot(self, c, x, y):
        self.draw.point((x, y), c)

    def e(self, c, x, y, a, b=None, edge=False):
        if b is None:
            b = a
        self.draw.ellipse((x - a, y - b, x + a, y + b), None if edge else c, c)

    def box(self, c, x, y, u, v):
        self.draw.rectangle((x, y, u, v), None, c)

    def arc(self, c, x, y, a, b, start, end, w=1):
        self.draw.arc((x - a, y - b, x + a, y + b), start, end, c, width=w)

    def star(self, x, y, c=255, s=2):
        self.l(c, x - s, y, x + s, y)
        self.l(c, x, y - s, x, y + s)

    def light(self, x, y, rx, ry=None, tone=2, power=1):
        self.lights.append((x, y, rx, ry or rx, tone, power))

    def cast_shadow(self, shade, *corners):
        """Lay a cool, hard shadow over the existing material and its joints."""
        mask = Image.new("1", self.im.size)
        ImageDraw.Draw(mask).polygon(corners, 1)
        self.im.paste(self.im.point(RAMPS[0, shade].tolist()), (0, 0), mask)

    def finish(self):
        im = np.asarray(self.im).copy()
        # Local lights use three flat bands. Protect contour ink and points of
        # reflected light even when the lamp and window masks overlap.
        protected = (im <= 26) | (im >= 226)
        for x, y, rx, ry, tone, power in self.lights:
            x0, x1 = max(0, x - rx), min(480, x + rx + 1)
            y0, y1 = max(0, y - ry), min(270, y + ry + 1)
            if x1 <= x0 or y1 <= y0:
                continue
            plane = im[y0:y1, x0:x1]
            dy, dx = np.ogrid[y0:y1, x0:x1]
            radius = np.hypot((dx - x) / rx, (dy - y) / ry)
            bands = np.clip(np.rint((1 - radius) * power * 3), 0, 3)
            k = (bands * 2).astype(np.uint8)
            k[protected[y0:y1, x0:x1]] = 0
            plane[:] = RAMPS[tone, k, plane]
        return Image.fromarray(RGB[im])

    def bevel(self, t, x, y, u, v, n=3):
        self.r(ink, x, y, u, v)
        self.r(t[n], x + 1, y + 1, u - 1, v - 1)
        self.l(t[n + 1], x + 1, v - 2, x + 1, y + 1, u - 2, y + 1)
        self.l(t[n - 2], x + 2, v - 1, u - 1, v - 1, u - 1, y + 2)
        if u - x >= 7 and v - y >= 4:
            # Catch light at the bevel's shoulder, away from the dark lip.
            self.l(t[min(6, n + 2)], x + 1, y + 2, x + 1, y + 1, x + 4, y + 1)

    def nail(self, x, y, c=207):
        self.r(ink, x - 1, y - 1, x + 1, y + 1)
        self.dot(c, x, y - 1)
        self.dot(93, x, y)

    def cord(self, x, y, u, v, sag, c=ink, w=1):
        # Parabolic slack between two points.
        points = []
        for j in range(0, 33):
            k = j / 32
            points.extend(
                [round(x + k * (u - x)), round(y + k * (v - y) + 4 * k * (1 - k) * sag)]
            )
        self.l(c, *points, w=w)

    def cable(self, x, y, u, v, sag, b=18):
        self.cord(x, y, u, v, sag, deep, 2)
        for j in range(1, abs(u - x) // b):
            k = j * b / abs(u - x)
            xx = round(x + k * (u - x))
            yy = round(y + k * (v - y) + 4 * k * (1 - k) * sag)
            self.r(26, xx - 1, yy, xx + 1, yy + 4)
            self.e(135, xx, yy + 5, 2, 3)
            self.e(247, xx, yy + 5, 1, 2)
            self.dot(255, xx, yy + 4)
            self.l(226, xx - 1, yy + 6, xx, yy + 7)

    def lantern(self, x, y, s=8, kind=0, hanging=True):
        # Ribbed paper globe, brass carriage light, or a caged tube.
        if hanging:
            self.r(ink, x - 1, 0, x + 1, y - s)
            self.l(93, x, 0, x, y - s)
            for j in range(y - s - 8, 1, -7):
                self.r(26, x - 2, j, x + 2, j + 2)
                self.l(154, x - 1, j, x + 1, j)
        if kind == 0:
            h = s + round(s * 0.27)
            self.e(ink, x, y, s + 1, h + 1)
            self.e(103, x, y, s, h)
            self.e(182, x, y, s - 1, h - 1)
            self.e(226, x, y, s - 2, h - 1)
            for v in range(-h + 3, h - 1, 4):
                w = round(s * sqrt(1 - (v / h) ** 2))
                self.l(204, x - w + 1, y + v, x + w - 1, y + v)
            self.e(247, x - 1, y, s // 2, s - 2)
            self.e(254, x - 2, y, max(1, s // 4), max(2, s // 2))
            for k in (-1, 1):
                self.arc(
                    134,
                    x + k * 2,
                    y,
                    max(2, s - 3),
                    h,
                    110 if k < 0 else -70,
                    250 if k < 0 else 70,
                )
            self.bevel(brass, x - s // 2, y - h - 3, x + s // 2, y - h + 1)
            self.bevel(brass, x - s // 2, y + h - 1, x + s // 2, y + h + 3)
            self.l(103, x, y + h + 3, x, y + h + 10, w=2)
            self.l(207, x - 1, y + h + 3, x - 1, y + h + 8)
        else:
            h = round(s * 1.35)
            self.p(
                ink,
                x - s - 2,
                y - h + 3,
                x - 2,
                y - h - 5,
                x + 2,
                y - h - 5,
                x + s + 2,
                y - h + 3,
                x + s - 1,
                y + h,
                x - s + 1,
                y + h,
            )
            self.p(93, x - s, y - h + 3, x, y - h - 4, x + s, y - h + 3)
            self.l(207, x - s + 2, y - h + 1, x - 1, y - h - 4, x + 1, y - h - 2)
            self.r(135, x - s + 2, y - h + 4, x + s - 2, y + h - 3)
            self.r(226, x - s + 3, y - h + 5, x + s - 3, y + h - 4)
            self.e(255, x, y + 1, 2, max(2, h - 6))
            self.r(70, x - s - 1, y - h + 1, x + s + 1, y - h + 3)
            self.l(207, x - s, y - h + 1, x + 1, y - h + 1)
            self.r(26, x - s, y + h - 3, x + s, y + h)
            self.l(154, x - s + 1, y + h - 2, x + s - 1, y + h - 2)
            for k in (-1, 1):
                self.l(93, x + k * (s - 3), y - h + 3, x + k * (s - 4), y + h - 3)
            if kind == 2:
                for v in range(-h + 6, h - 2, 5):
                    self.l(93, x - s + 1, y + v, x + s - 1, y + v)
        self.light(x, y, round(s * 2.7), power=0.95)

    def leaf(self, x, y, dir, t=moss, n=4, size=5):
        # Folded leaves grouped in sprays, with a two-pixel tip.
        w = size * dir
        self.p(
            t[n - 2],
            x,
            y + 1,
            x + round(w * 0.48),
            y - 2,
            x + w,
            y - 2,
            x + w - dir,
            y + 1,
            x + round(w * 0.53),
            y + 3,
            x + dir,
            y + 3,
        )
        self.p(
            t[n],
            x,
            y + 1,
            x + dir,
            y - 1,
            x + w,
            y - 3,
            x + w - dir,
            y - 1,
            x + dir * 2,
            y + 1,
        )
        self.l(ink, x + w, y - 2, x + w - dir, y + 1, x + dir * 2, y + 3)
        self.l(t[n + 1], x + w - dir * 3, y - 2, x + w - dir, y - 3)

    def flower(self, x, y, p=rose, k=2):
        self.e(ink, x, y, k + 2, k + 2)
        self.e(p[1], x, y, k + 1, k + 1)
        for u, v in ((-1, 0), (0, -1), (1, 0), (0, 1)):
            self.e(p[4 if v == 1 else 5], x + u * k, y + v * k, k - 1)
        self.dot(p[6], x - 1, y - 1)
        self.dot(247, x, y)

    def vine(self, x, y, h, t=moss, flowers=None):
        a = x
        for v in range(y, y + h, 4):
            b = a + self.i(-2, 2)
            self.l(t[1], a, v, b, v + 5, w=2)
            self.l(t[3], a, v, b, v + 5)
            for dir in (-1, 1):
                if self.i(0, 5):
                    self.leaf(b, v + self.i(-1, 2), dir, t, self.i(3, 5), self.i(4, 8))
            if flowers and self.i(0, 4) == 0:
                self.flower(b + self.i(-4, 4), v, flowers)
            a = b

    def spray(self, x, y, w, h, t=moss, flowers=None):
        for j in range(max(6, w * h // 42)):
            xx = x + self.i(-w, w)
            yy = y - round((1 - ((xx - x) / (w + 1)) ** 2) * self.i(h // 3, h))
            self.l(t[1], x, y, xx, yy + 1)
            self.l(t[3], x + 1, y, xx + 1, yy + 1)
            for k in range(2):
                self.leaf(
                    xx, yy + 4 * k, (-1) ** (k + j), t, self.i(3, 5), self.i(4, 8)
                )
            if flowers and j % 2 == 0:
                self.flower(xx, yy - 1, flowers)

    def pot(self, x, y, s=8, t=copper, flowers=None, h=24):
        self.e(deep, x + 2, y, s + 2, 3)
        self.p(ink, x - s, y - s - 2, x + s, y - s - 2, x + s - 2, y, x - s + 2, y)
        for j, c in enumerate([t[2], t[3], t[4]]):
            self.p(
                c,
                x - s + 1 + j,
                y - s - 1,
                x + s - 1 - j * 3,
                y - s - 1,
                x + s - 3 - j * 3,
                y - 1,
                x - s + 3 + j,
                y - 1,
            )
        self.e(t[1], x, y - s - 1, s + 1, 3)
        self.e(t[5], x, y - s - 2, s + 1, 2)
        self.e(26, x, y - s - 2, s - 1, 1)
        self.l(t[6], x - s + 1, y - s - 1, x - s + 4, y - s)
        self.l(t[5], x - s + 2, y - s + 2, x - s + 3, y - 3)
        self.spray(x, y - s - 3, s, h, moss, flowers)

    def clouds(self, x, y, w, c, lit):
        self.l(c, x - w, y + 2, x + w + 2, y + 2)
        for j in range(-w + 5, w, 6):
            n = max(
                2, round((1 - abs(j) / (w + 1)) * min(20, w / 2) * self.i(3, 10) / 10)
            )
            self.e(c, x + j, y - n // 2, self.i(5, 12), n // 2 + 1)
            self.l(lit, x + j - 2, y + 1, x + j + self.i(0, 7), y + 1)
        self.l(lit, x - w - 6, y + 4, x - w + round(w * 0.6), y + 4)

    def distant(self, x0, y0, x1, y1, scene=0, moon=None, outdoor=False):
        # Draw a view through glass or from the terrace. Individual rooms use
        # a different skyline, rail line, cloud cover and reflected islands.
        d = self.d
        horizon = y1 - (27 if outdoor else min(25, (y1 - y0) // 4))
        sky = [
            (97, 185, 224, 237, 243),
            (132, 193, 170, 208, 243),
            (85, 132, 195, 229, 238),
            (71, 97, 185, 224, 240),
            (20, 39, 64, 77, 90),
            (101, 146, 194, 222, 241),
            (97, 185, 193, 229, 243),
            (85, 132, 195, 229, 238),
        ][d]
        for j in range(5):
            yy = y0 + (horizon - y0) * j // 5
            self.r(sky[j], x0, yy, x1, y1)
            if j:
                for x in range(x0, x1, 7):
                    self.l(
                        self.pick(sky[j - 1 : j + 1]),
                        x,
                        yy + self.i(-1, 1),
                        x + self.i(4, 14),
                        yy,
                    )
        for j in range(max(2, (x1 - x0) // 41)):
            self.clouds(
                self.i(x0, x1),
                self.i(y0 + 7, horizon - 4),
                self.i(12, 41),
                sky[3],
                sky[4],
            )
        if moon:
            x, y = moon
            self.e(sky[3], x, y, 13)
            self.e(254, x, y, 10)
            self.l(sky[4], x - 16, y + 5, x + 11, y + 5)
            self.l(sky[3], x + 5, y + 7, x + 22, y + 7)
        # The back range breaks the regular skyline into deep and shallow cuts.
        for layer in range(2):
            a, b = [(91, 117), (39, 64)][layer]
            if d in (2, 7):
                a, b = [(74, 132), (40, 53)][layer]
            if d in (4, 5):
                a, b = [(69, 96), (23, 44)][layer]
            if d == 4:
                a, b = [(39, 64), (15, 23)][layer]
            ground = horizon - 6 + layer * 7
            x = x0 - 4
            while x <= x1:
                w = self.i(7, 28)
                y = ground - self.i(4, 24 if layer == 0 else 18)
                if self.i(0, 5) == 0:
                    y -= self.i(5, 24)
                self.r(a, x, y, x + w, ground)
                self.r(b, x + 2, y + 1, x + w // 2, ground)
                self.r(a, x + w // 3, y - self.i(3, 7), x + w - 4, y)
                if d in (0, 5):
                    self.p(
                        a,
                        x - 4,
                        y + 3,
                        x + 2,
                        y - 1,
                        x + w // 2,
                        y - 6,
                        x + w - 2,
                        y - 1,
                        x + w + 4,
                        y + 3,
                    )
                    self.l(b, x - 4, y + 2, x + w // 2, y - 6, x + w + 4, y + 2)
                if d == 5:
                    for ux in range(0, w, 5):
                        self.e(b, x + ux, y + 1, self.i(4, 9), self.i(5, 11))
                if self.i(0, 3) == 1:
                    self.l(a, x + w // 2, y, x + w // 2, y - 12)
                    self.dot(227, x + w // 2, y - 13)
                for uy in range(y + 3, ground - 1, 5):
                    for ux in range(x + 2, x + w - 1, 4):
                        if self.i(0, 4) == 0:
                            self.l(self.pick((207, 176, 224, 243)), ux, uy, ux + 1, uy)
                x += w + 2
        self.r(64 if d != 4 else 23, x0, horizon + 2, x1, y1)
        for j in range(max(8, (x1 - x0) // 2)):
            x = self.i(x0, x1)
            y = self.i(horizon + 2, y1)
            self.l(
                self.pick((77, 101, 39, 91, 117, 146, 164)), x, y, x + self.i(3, 16), y
            )
        if not outdoor:
            yy = horizon - 3
            if (scene + d) % 3 == 0:
                for x in range(x0 + 10, x1 + 20, 43):
                    self.l(39, x, yy, x, yy + 15, w=4)
                    self.l(64, x - 1, yy + 1, x - 1, yy + 13)
                    self.arc(39, x + 21, yy + 13, 20, 12, 180, 360, w=2)
                self.r(39, x0, yy - 2, x1, yy + 1)
                self.l(143, x0, yy - 2, x1, yy - 2)
                for x in range(x0 + scene % 10, x1 - 20, 31):
                    self.r(20, x, yy - 11, x + 29, yy - 3)
                    self.l(105, x + 1, yy - 11, x + 27, yy - 11)
                    for j in range(4):
                        self.r(
                            self.pick((207, 194, 224)),
                            x + 3 + j * 6,
                            yy - 9,
                            x + 6 + j * 6,
                            yy - 7,
                        )
            elif (scene + d) % 3 == 1:
                for x in range(x0 + 10, x1 - 12, 45):
                    y = self.i(horizon + 4, y1 - 1)
                    self.p(20, x - 11, y - 3, x + 11, y - 3, x + 7, y + 1, x - 6, y + 1)
                    self.l(39, x, y - 4, x, y - 18)
                    self.p(232, x + 1, y - 5, x + 1, y - 17, x + 9, y - 5)
                    self.dot(207, x - 5, y - 4)
            else:
                for x in range(x0 + 6, x1, 53):
                    self.l(39, x, horizon + 2, x, horizon - 29, w=2)
                    self.l(39, x - 9, horizon - 23, x + 9, horizon - 23)
                    self.cord(x, horizon - 27, x + 53, horizon - 27, 11, 39)
        for j in range((x1 - x0) // 68):
            x = self.i(x0 + 8, x1 - 10)
            y = self.i(y0 + 6, horizon - 14)
            self.l(39, x - 4, y - 2, x - 1, y - 1, x, y + 1, x + 2, y - 1, x + 4, y - 1)

    def floor(self, y, t, pattern, lights, exterior=False):
        # Brick, glazed square, inset metal, Dutch bond, rotated ceramic,
        # floral encaustic, parquet and long cut flagstone are drawn to a
        # half-depth floor grid. Reflections break at the grout.
        h = [9, 14, 16, 10, 12, 14, 10, 12][pattern]
        w = [58, 28, 42, 34, 24, 28, 42, 47][pattern]
        self.r(t[1], 0, y, 479, 269)
        for j, v in enumerate(range(y, 272, h)):
            u = (
                -self.i(0, w)
                if pattern in (0, 7)
                else -(j % 2) * w // 2 if pattern in (2, 3, 6) else 0
            )
            while u < 480:
                width = self.i(36, 79) if pattern == 0 else w
                n = self.pick((2, 3, 3, 3, 3, 3, 3, 3, 4))
                a = u + 1
                b = u + width - 1
                self.r(t[n], a, v + 1, b, v + h - 1)
                self.l(t[2], a, v + h - 1, a, v + 2)
                self.l(t[n + 1], a + 1, v + 1, a + width // 3, v + 1)
                if pattern == 2:
                    self.box(t[2], a + 2, v + 3, b - 2, v + h - 3)
                    for xx in (a + 1, b - 2):
                        self.dot(t[n + 1], xx, v + 2)
                        self.dot(t[1], xx, v + h - 2)
                if pattern in (1, 5):
                    self.box(t[n - 1], a + 1, v + 2, b - 1, v + h - 2)
                    self.l(t[n + 1], a, v + 1, a + 5, v + 1, a + 1, v + 3, a, v + 1)
                    if pattern == 5:
                        x = u + 13
                        yy = v + 7
                        for k in (-1, 1):
                            self.p(
                                t[n - 1],
                                x,
                                yy,
                                x + 5 * k,
                                yy - 3,
                                x + 11 * k,
                                yy,
                                x + 5 * k,
                                yy + 3,
                            )
                            self.e(t[n + 1], x + 5 * k, yy, 2, 1)
                        self.e(142, x, yy, 2, 2)
                        self.dot(207, x, yy)
                if pattern == 6:
                    for xx in (a + 12, b - 11):
                        self.l(t[2], xx, v + 1, xx, v + h)
                # Short paired chips in the walking surface leave the ceramic
                # rosettes intact and keep grout distinct from material wear.
                if pattern != 5 and self.i(0, 2):
                    x = self.i(a + 3, b - 8)
                    yy = self.i(v + 3, v + h - 3)
                    size = self.i(2, 5)
                    self.l(t[n - 1], x, yy, x + size, yy)
                    self.l(t[n + 1], x + 2, yy + 1, x + 4, yy + 1)
                if pattern == 0 and self.i(0, 3) == 0:
                    x = self.i(a + 7, b - 12)
                    yy = v + 5
                    self.e(t[2], x, yy, 5, 1, True)
                    self.l(t[2], x + 4, yy, x + 10, yy)
                u += width
        if pattern == 4:
            for yy in range(y, 275, 12):
                for x in range(0, 490, 24):
                    self.l(
                        t[2], x - 12, yy, x, yy + 6, x + 12, yy, x, yy - 6, x - 12, yy
                    )
                    self.l(t[4], x - 11, yy + 1, x, yy + 7, x + 11, yy + 1)
                    self.e(93, x, yy, 2, 1)
        for x in lights:
            # Reflections shorten down the floor and skip horizontal grout.
            # The light source itself sits above the boards.
            for v in range(y + 5, min(y + 79, 270), 5):
                if (v - y) % h < 2 or self.i(0, 3) == 0:
                    continue
                span = self.i(5, 12) if v - y < 38 else self.i(2, 5)
                a = x + self.i(-6, 6) - span // 2
                self.l(t[4], a, v, a + span, v)
                if span >= 6:
                    self.l(207, a + 2, v, a + 5, v)
                    self.l(t[5], a - 3, v + 1, a + 1, v + 1)
        # The projected silhouettes start under the skirting or balustrade.
        # Parallel facets follow the room's corner returns and the rail posts.
        edge = y + 19 if exterior else y
        self.cast_shadow(4, 0, edge, 479, edge, 479, edge + 5, 0, edge + 5)
        if exterior:
            for a in (15, 65, 115, 165, 315, 365, 415, 465):
                self.cast_shadow(
                    3,
                    a - 5,
                    edge + 6,
                    a + 5,
                    edge + 6,
                    a + 14,
                    edge + 13,
                    a + 4,
                    edge + 13,
                )
        else:
            self.cast_shadow(4, 0, y, 66, y, 33, y + 26, 33, 270, 0, 270)
            self.cast_shadow(4, 479, y, 409, y, 444, y + 26, 444, 270, 479, 270)
