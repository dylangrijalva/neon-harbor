// Eight continuous 1,440 pixel neighborhoods. Foundations begin at y=174.
// Each plan specifies a footprint, roof material, eave, sign and frontage.
// Indices refer to art/palette.hex. Rows run from contact shade to sun.
import { readFileSync } from 'node:fs';
import { pen, mix } from './mosaic.mjs';
const sites = JSON.parse(readFileSync('data/buildings.json'));
const ink = 19,
  mid = 30,
  plum = 7,
  recess = 3,
  glint = 253;
const tile = {
  slate: [19, 30, 38, 63, 72, 100],
  brass: [40, 60, 92, 126, 189, 232],
  cedar: [25, 40, 69, 92, 112, 160],
  jade: [22, 43, 64, 76, 121, 163],
  rose: [35, 48, 78, 115, 155, 207],
  zinc: [38, 49, 72, 104, 143, 196],
  pine: [22, 36, 68, 81, 135, 187],
  indigo: [19, 39, 52, 70, 96, 175],
  clay: [35, 69, 78, 123, 169, 207],
  ivory: [60, 74, 108, 160, 209, 231],
  lilac: [27, 39, 57, 84, 131, 194],
  ice: [38, 44, 63, 100, 116, 198],
};
const { slate, brass, cedar, jade, rose, zinc, pine, indigo, clay, ivory, lilac, ice } = tile;
// For each bay: distance from door to left/right boundary, eave height,
// roof, wall, street sign, distinctive architectural feature.
const plans = JSON.parse(readFileSync('data/frontages.json')).map((row) =>
  row.map(([l, r, e, top, wall, sign, kind]) => [l, r, e, tile[top], tile[wall], sign, kind]),
);
const paint = [
  [48, 78, 115, 181, 225, 246],
  [45, 69, 92, 134, 203, 233],
  [39, 84, 111, 156, 211, 244],
  [38, 63, 100, 145, 198, 239],
  [22, 43, 76, 89, 163, 217],
  [36, 68, 97, 152, 187, 240],
  [38, 63, 76, 121, 198, 239],
  [70, 96, 116, 175, 210, 247],
];
const foliage = [
  [22, 36, 64, 81, 119, 159, 212],
  [19, 38, 43, 68, 95, 119, 172],
  [27, 38, 63, 76, 95, 121, 198],
  [19, 38, 43, 68, 95, 119, 172],
  [19, 38, 43, 64, 76, 121, 217],
  [22, 36, 64, 81, 119, 159, 229],
  [19, 38, 43, 64, 81, 119, 187],
  [19, 38, 63, 76, 95, 163, 221],
];
const verge = pen(1440, 768, 30013);
function district(d, near = false) {
  if (near) verge.place(0, d * 96, 1440, 96);
  const p = near ? verge : pen(1440, 320, 4909 + d * 719),
    { dot, box, panel, print, pick, rand, wire, oval, line, get, fillPath: poly } = p;
  const accent = paint[d],
    leaf = foliage[d];
  // A short break in a bright lip reads as chipped paint even at 1:1.
  // Keep the bright side on the upper left, as on the handheld props.
  function rim(x, y, width, color, catchlight) {
    if (width < 3) return;
    const start = Math.max(2, Math.floor(width * 0.36));
    box(x, y, start, 1, color);
    box(x, y, Math.min(3, start), 1, catchlight);
    if (width >= 10) box(x + start + 2, y, Math.floor(width * 0.24), 1, color);
    if (width >= 17) box(x + width - 5, y, 3, 1, color);
  }
  function stain(x, y, w, h, n, pa) {
    for (let i = 0; i < n; i++) {
      const a = x + rand(w),
        b = y + rand(h),
        r = 1 + rand(5),
        z = pick(pa);
      const cap = rand(3) < 2 ? 1 + rand(3) : 0;
      const nick = !rand(3);
      if (r < 3 || !cap) continue;
      box(a, b, r, 1, z);
      box(a + 1, b - 1, Math.min(r - 1, cap + 1), 1, z);
      if (nick) box(a + 1, b + 1, 2, 1, pa[0]);
    }
  }
  function shade(x, y, w, h, c = 19, f = 0.27) {
    for (let j = 0; j < h; j++)
      for (let i = 0; i < w; i++) {
        let a = get(x + i, y + j);
        if (a >= 0) dot(x + i, y + j, mix(a, c, f));
      }
  }
  function rosette(x, y, r, c, bg) {
    oval(x, y, r, r, bg);
    for (let i = 0; i < 8; i++) {
      const a = (i * Math.PI) / 4;
      oval(
        x + Math.cos(a) * r * 0.58,
        y + Math.sin(a) * r * 0.58,
        Math.round(r * 0.31),
        Math.round(r * 0.31),
        c,
      );
    }
    oval(x, y, Math.ceil(r * 0.24), Math.ceil(r * 0.24), bg);
    dot(x, y, 246);
  }
  function lockup(x, y, w, h, b, lit = true) {
    panel(x, y, w, h, plum, b[2], b[4], b[1]);
    panel(x + 3, y + 3, w - 6, h - 6, recess, b[1], plum, b[3]);
    if (lit) {
      // Tint the glass, then cut a pair of slanting sky reflections across
      // the whole window. The glazing bars interrupt both reflections.
      const [shadow, glass, pool, sky, spark] =
        b === brass ? [40, 92, 153, 206, 246] : [38, 44, 100, 163, 239];
      const panes = h - 10;
      for (let j = 0; j < panes; j++) {
        const band = j < 3 ? shadow : j < panes * 0.56 ? glass : pool;
        box(x + 5, y + 5 + j, w - 10, 1, band);
        const lead = Math.floor(w * 0.64) - Math.floor(j * 1.4);
        for (const offset of [0, 8]) {
          const start = Math.max(5, lead + offset);
          const end = Math.min(w - 5, lead + offset + (offset ? 2 : 5));
          if (end > start) box(x + start, y + 5 + j, end - start, 1, j < 3 ? glass : sky);
        }
      }
      rim(x + 5, y + h - 7, w - 10, sky, spark);
    }
    for (let i = 0; i < Math.floor(w / 11); i++) {
      let t = x + 5 + rand(w - 12);
      box(t, y + h - 7 - rand(6), 2 + rand(3), 3 + rand(4), b[1]);
    }
    for (let i = 10; i < w - 6; i += 9) {
      box(x + i, y + 3, 2, h - 7, plum);
      box(x + i + 1, y + 4, 1, h - 8, b[1]);
      box(x + i + 1, y + 6, 1, 3, b[3]);
    }
    for (let j = 9; j < h - 4; j += 11) {
      box(x + 3, y + j, w - 6, 1, plum);
      box(x + 4, y + j + 1, w - 8, 1, b[2]);
    }
    box(x - 2, y + h - 2, w + 4, 4, plum);
    box(x - 1, y + h - 2, w + 2, 2, b[2]);
    rim(x - 1, y + h - 2, w + 2, b[4], b[5]);
  }
  function conduit(x, y, h, b = ice, w = 6) {
    box(x - 1, y, w + 2, h, ink);
    box(x, y, w, h, b[1]);
    box(x + 1, y, w - 3, h, b[3]);
    box(x + 1, y, 1, h, b[4]);
    for (let j = 6; j < h - 4; j += 25 + rand(23)) {
      panel(x - 2, y + j, w + 4, 5, b[0], b[2], b[4], b[1]);
      dot(x + 1, y + j + 1, 231);
      box(x + 1, y + j + 5, w - 2, 2, b[1]);
    }
  }
  function crown(x, y, rx, ry, pa = leaf) {
    // Lay down a scalloped silhouette, then draw groups of curved leaves over it.
    const lobes = [];
    for (let i = 0; i < 15; i++) {
      let a = i * 2.4,
        r = Math.sqrt(i / 14),
        u = x + Math.round(Math.sin(a) * r * rx * 0.81),
        v = y + Math.round(Math.cos(a) * r * ry * 0.8);
      const rw = Math.max(3, Math.round(rx * (0.25 + rand(20) * 0.01))),
        rh = Math.max(3, Math.round(ry * (0.22 + rand(20) * 0.01)));
      lobes.push([u, v, rw, rh]);
      oval(u, v + 2, rw + 1, rh + 1, near ? pa[0] : plum);
    }
    for (const [u, v, rw, rh] of lobes.sort((a, b) => b[1] - a[1])) {
      const light = Math.min(4, Math.max(1, Math.round(2.4 - (v - y) / ry - ((u - x) / rx) * 0.9)));
      if (!near) oval(u, v + 1, rw + 1, rh, pa[Math.max(0, light - 2)]);
      oval(u, v, rw, rh, pa[light]);
      oval(u - 1, v - 2, rw - 1, rh - 1, pa[light + 1]);
      if (!near && rw > 4) {
        const tip = pa[light + 2];
        box(u - 3, v - rh - 1, 4, 1, tip);
        box(u - 5, v - rh, 4, 1, tip);
        box(u + 2, v - rh + 1, 2, 1, tip);
      }
      for (let j = 0; j < rw * rh * 0.34; j++) {
        let a = rand(rw * 2 + 1) - rw,
          t = rand(rh * 2 + 1) - rh;
        if ((a * a) / (rw * rw) + (t * t) / (rh * rh) > 1.1) continue;
        const b = pa[Math.min(6, Math.max(0, light + (t < 0 ? 1 : 0) + rand(4) - 2))],
          s = rand(2) ? 1 : -1;
        const span = 2 + rand(2),
          tip = !rand(3);
        if (near) {
          box(u + a, v + t, span, 1, b);
          box(u + a + s, v + t - 1, 2, 1, b);
          if (tip) dot(u + a + s * 2, v + t - 2, pa[light + 2]);
        } else if (j % 4 === 0) {
          // Paired stepped leaves tuck their shadows into the next bough.
          const lx = u + a - 1,
            ly = v + t;
          const face = t <= 0 ? pa[light + 1] : b;
          box(lx, ly + 1, span + 2, 1, pa[Math.max(0, light - 1)]);
          box(lx, ly, span + 1, 1, face);
          box(lx + s, ly - 1, span, 1, face);
          if (tip || (t < 0 && a < 0)) {
            box(lx + s, ly - 2, 3, 1, pa[light + 2]);
            box(lx - 2, ly - 1, 2, 1, pa[light + 2]);
          }
        }
      }
    }
  }
  function tree(x, y, r) {
    oval(x + 4, y, r * 0.7, 5, 30);
    oval(x + 2, y - 1, r * 0.44, 4, plum);
    for (let j = 0; j < 7; j++) {
      const a = x - 6 + j * 2;
      line(x, y - r * 0.9, a, y, 25);
      line(x - 2, y - r, a - 1, y - 1, j % 2 ? 60 : 42);
      line(a, y - 2, a + (j - 3) * 3, y + rand(3), 25);
    }
    for (let j = -1; j < 2; j++) line(x, y - 17, x + j * r * 0.72, y - r * 1.17, 25);
    box(x - 6, y - 26, 3, 23, 69);
    box(x - 6, y - 18, 1, 11, 126);
    box(x + 3, y - 22, 3, 21, plum);
    line(x - 5, y - 5, x - 10, y, 92);
    crown(x + 7, y - r * 1.34, r, r * 0.8);
    crown(x - 9, y - r * 1.61, r * 0.77, r * 0.68);
    if (d == 0 || d == 5) crown(x - 12, y - r * 1.38, r * 0.6, r * 0.42, [40, 73, 85, 129, 156, 211, 228]);
  }
  function planter(x, y, b = cedar) {
    oval(x + 2, y + 1, 11, 3, plum);
    panel(x - 7, y - 12, 15, 13, plum, b[2], b[4], b[1]);
    box(x - 5, y - 7, 8, 5, b[3]);
    box(x - 4, y - 6, 2, 3, b[4]);
    panel(x - 9, y - 12, 19, 5, plum, b[2], b[4], b[1]);
    rim(x - 8, y - 10, 17, b[4], b[5]);
    crown(x, y - 16, 10, 6);
    for (let j = 0; j < 6; j++) {
      let u = x + rand(15) - 7,
        v = y - 16 - rand(6);
      box(u, v, 3, 2, pick([211, 226, 181, 229]));
      dot(u + 1, v - 1, 246);
    }
  }
  function lamp(x, y, shape = 0) {
    line(x, y - 10, x, y, 19);
    if (shape) {
      oval(x, y + 5, 7, 9, ink);
      oval(x, y + 5, 6, 8, 78);
      oval(x - 1, y + 4, 4, 7, 181);
      for (let i = -1; i <= 2; i++) box(x - 5, y + 4 * i + 1, 11, 1, 115);
      box(x - 1, y, 2, 10, 225);
      box(x - 2, y + 2, 2, 5, 246);
      box(x + 4, y + 3, 1, 5, 155);
    } else {
      panel(x - 5, y - 1, 11, 14, ink, 183, 206, 92);
      box(x - 3, y + 1, 5, 9, 246);
      box(x + 1, y + 1, 1, 10, 153);
      box(x - 7, y - 2, 15, 2, ink);
      box(x - 4, y - 4, 9, 2, 92);
    }
    box(x - 4, y + 12, 9, 3, plum);
    box(x - 3, y + 12, 5, 1, 153);
    box(x - 3, y - 4, 7, 2, plum);
    box(x - 2, y - 4, 3, 1, 189);
    dot(x - 2, y + 1, glint);
    line(x, y + 15, x, y + 18, 126);
  }
  function cable(x, y, u, v, s, flags = false) {
    wire(x, y, u, v, s, ink);
    wire(x, y + 3, u, v + 3, s, 52);
    if (flags)
      for (let k = 12; k < u - x - 6; k += 20 + rand(15)) {
        const t = k / (u - x),
          b = Math.round(y + (v - y) * t + 4 * t * (1 - t) * s + 3);
        poly(
          [
            [x + k, b],
            [x + k + 9, b],
            [x + k + 5, b + 11],
          ],
          pick([183, 115, 78, 104, 100, 174]),
        );
        dot(x + k + 2, b, 246);
      }
  }
  function pump(x, y, w, h, b = slate) {
    panel(x, y, w, h, plum, b[2], b[4], b[0]);
    rim(x + 1, y + 1, w - 2, b[4], b[5]);
    box(x + 4, y + 4, w - 8, h - 8, plum);
    for (let i = 0; i < w - 9; i += 4) {
      box(x + i + 4, y + 5, 2, h - 9, b[3]);
      box(x + i + 4, y + 5, 1, 3, b[4]);
    }
    box(x + 2, y + h - 3, w - 4, 1, b[3]);
    dot(x + 2, y + 2, 210);
    dot(x + w - 3, y + h - 3, b[4]);
  }
  function tank(x, y, b = brass, r = 18) {
    for (let u of [x - r + 4, x + r - 5]) conduit(u, y, 37, slate, 5);
    oval(x, y + 25, r + 1, 7, ink);
    box(x - r - 1, y, r * 2 + 3, 25, ink);
    for (let j = r; j > 0; j--) {
      const c = b[j > r * 0.9 ? 1 : j > r * 0.68 ? 2 : 3];
      box(x - j, y, 2 * j + 1, 25, c);
      oval(x, y + 25, j, Math.max(1, Math.round((6 * j) / r)), c);
    }
    box(x - r + 6, y, 3, 25, b[4]);
    box(x - r + 5, y + 10, 2, 8, b[5]);
    box(x - r + 5, y + 20, 2, 2, b[5]);
    for (let a of [y + 6, y + 23]) {
      wire(x - r, a, x + r, a, 5, ink);
      wire(x - r, a - 1, x + r, a - 1, 5, b[4]);
    }
    oval(x, y, r + 1, 7, ink);
    oval(x, y, r, 6, b[4]);
    oval(x, y, r - 3, 5, b[2]);
    box(x - r + 3, y - 3, 4, 1, b[5]);
    box(x - r + 6, y - 4, 4, 1, b[5]);
    oval(x, y, 6, 3, ink);
    oval(x, y - 1, 5, 2, b[4]);
  }
  function masonry(x, y, w, h, b) {
    box(x, y, w, h, b[3]);
    for (let j = 2; j < h - 4; j += 7) {
      let k = rand(12);
      while (k < w - 19) {
        let a = 9 + rand(7);
        if (!rand(4)) {
          const face = pick([b[2], b[4], b[2]]);
          box(x + k, y + j, a, 6, b[1]);
          box(x + k, y + j, a - 1, 5, face);
          box(x + k + 1, y + j + 5, a - 4, 1, b[0]);
          rim(x + k, y + j, a - 2, b[4], b[5]);
          box(x + k + a - 3, y + j + 3, 2, 2, b[2]);
        }
        k += a + 1;
      }
    }
    stain(x + 1, y + 1, w - 8, h - 3, Math.floor((w * h) / 165), [b[2], b[4], b[3]]);
  }
  // Distant decks and service lanes are visible between buildings. The
  // foreground streets and the service lanes never change collision space.
  function beyond() {
    box(0, 0, 1440, 320, 104);
    const sky = [175, 95, 96, 145, 38, 172, 116, 210][d];
    box(0, 0, 1440, 158, sky);
    if (d != 4) {
      for (let i = 0; i < 210; i++) {
        const x = rand(1440),
          y = rand(104);
        const b = d == 7 ? 231 : mix(sky, 231, 0.32);
        oval(x, y, 10 + rand(41), 4 + rand(7), b);
        box(x - rand(20), y + 3, 43, 3, b);
      }
      for (let j = 0; j < 2; j++)
        for (let i = 0; i < 58; i++) {
          const x = rand(1440),
            w = 21 + rand(66),
            y = rand(66) + j * 30,
            c = mix(sky, 38, 0.28 + j * 0.25);
          box(x, y, w, 90, c);
          box(x + 2, y - 3, w * 0.47, 5, c);
          box(x + 5, y - 12, 2, 14, c);
          // Distant silhouettes use the same stepped cuts with shorter
          // value jumps, keeping the roofline behind the shop signs.
          const side = mix(c, 38, 0.26),
            sun = mix(c, 231, 0.36);
          box(x + w - 5, y, 5, 84, side);
          box(x + 2, y - 3, w * 0.34, 1, sun);
          box(x, y, 2, 15, sun);
          box(x + 5, y - 12, 2, 2, j ? 209 : sun);
          for (let s = 7; s < w - 4; s += 7)
            for (let t = 6; t < 65; t += 8) {
              const lit = !rand(5);
              if (lit || t % 24 !== 6) {
                box(x + s, y + t, 3, 5, side);
                box(x + s, y + t + 1, 3, 3, lit ? mix(c, 206, 0.58) : mix(c, sky, 0.42));
              }
            }
        }
    }
    for (let j = 0; j < 6; j++) {
      const x = 240 * j,
        kind = plans[d][j][6];
      if (d === 3 || d === 7) {
        const water = d === 3;
        box(x, 82, 240, 92, water ? 63 : 145);
        for (let i = 0; i < 120; i++) {
          let a = x + rand(229),
            y = 84 + rand(84);
          box(
            a,
            y,
            2 + rand(12),
            1 + rand(2),
            pick(water ? [76, 116, 38, 100, 89, 175] : [175, 210, 184, 198]),
          );
        }
        if (water) {
          for (let a = 10; a < 222; a += 95) {
            box(x + a, 80, 4, 68, 60);
            poly(
              [
                [x + a + 4, 87],
                [x + a + 39, 119],
                [x + a + 4, 119],
              ],
              209,
            );
            poly(
              [
                [x + a - 13, 121],
                [x + a + 46, 121],
                [x + a + 34, 129],
                [x + a - 4, 129],
              ],
              40,
            );
          }
        } else
          for (let a = 0; a < 236; a += 46) {
            line(x + a, 31, x + a + 44, 77, 63);
            line(x + a, 76, x + a + 46, 32, 63);
            box(x + a, 29, 5, 79, 63);
          }
        for (let i = 0; i < 7; i++) {
          box(x + 34 * i, 132, 4, 38, 38);
          box(x + 34 * i, 133, 1, 37, 116);
        }
        for (let y of [135, 149, 156]) {
          box(x, y, 240, 3, 38);
          box(x, y, 240, 1, 143);
        }
      } else if (d === 1 || d === 4) {
        for (let i = 0; i < 13; i++) {
          let u = x + rand(236),
            h = rand(85),
            c = pick([38, 49, 52, 30]);
          box(u, h, 32, 174 - h, c);
          box(u - 3, h, 38, 6, 72);
          box(u + 5, h + 6, 4, 134 - h, 72);
        }
        for (let y = 27; y < 150; y += 24) {
          box(x, y, 240, 14, ink);
          box(x, y + 1, 240, 8, 63);
          box(x, y + 3, 240, 2, 104);
        }
        for (let a = 0; a < 240; a += 42) {
          conduit(x + a, 0, 174, d === 1 ? zinc : ice, 12);
          if (a % 3 === 0) pump(x + a - 8, 97, 29, 22);
        }
      } else {
        for (let a = 0; a < 240; a += 28) crown(x + a, 90 + rand(44), 30, 45);
        box(x, 133, 240, 45, 49);
        for (let i = 0; i < 9; i++) {
          box(x, 134 + 5 * i, 240, 2, 72);
          box(x, 133 + 5 * i, 240, 1, 104);
        }
      }
      if ([5, 2, 1, 4, 0, 5, 3, 0][d] & (1 << Math.floor(j / 2)) && j % 2 === 1) {
        const start = x - 25 + ((d + j * 4) % 9) - 5;

        for (let t = 0; t < 16; t++) {
          let y = 91 + t * 5;
          box(start, y, 50, 6, ink);
          box(start + 1, y, 48, 3, 90);
          box(start + 2, y, 43, 1, 143);
          box(start + 33, y, 16, 4, 49);
        }
        for (let a of [start - 5, start + 50]) {
          panel(a, 78, 6, 96, ink, 72, 104, 38);
          lamp(a + 3, 68);
        }
      }
      if (d == 4) {
        for (let i = 0; i < 40; i++) {
          let u = x + rand(240),
            h = rand(78);
          poly(
            [
              [u - 12, 0],
              [u + 8, 0],
              [u, h],
            ],
            pick([19, 30, 38, 52]),
          );
          if (h > 45) dot(u, h, 198);
        }
      }
      cable(x - 16, 25, x + 243, 8, 23, d === 0);
      if (d === 4 || d === 1) wire(x, 10, x + 240, 9, 33, 126);
      if (kind === 'hotel' || kind === 'books') for (let i = 0; i < 4; i++) crown(x + 39 * i, 34, 29, 31);
    }
  }
  function road() {
    const paths = [
      [74, 108, 136, 154, 173],
      [49, 72, 90, 104, 118],
      [38, 49, 72, 90, 104],
      [42, 60, 91, 112, 140],
      [38, 49, 63, 76, 100],
      [68, 81, 119, 136, 173],
      [49, 72, 104, 118, 154],
      [63, 100, 104, 143, 175],
    ];
    const b = paths[d],
      wood = d == 3,
      iron = d == 1 || d == 4;
    box(0, 172, 1440, 148, b[2]);
    for (let j = 0; j < 17; j++) {
      const y = 174 + 9 * j;
      for (let x = -rand(30); x < 1440;) {
        const w = wood ? 55 + rand(51) : iron ? 38 + rand(4) * 13 : d == 2 || d == 0 ? 13 : 26;
        let m = rand(24),
          c = m < 3 ? b[1] : m == 5 ? b[3] : b[2];
        if (d === 0 && j % 4 == 0) c = pick([118, 136, 154]);
        if (d === 2 && Math.floor((x + 10) / 13) % 2 === j % 2) c = 90;
        box(x, y, w, 9, c);
        // Recess only two sides of each paver. The uninterrupted centers
        // leave calm space around feet, pickups and the local player shadow.
        const joint = mix(c, b[0], wood ? 0.73 : 0.55),
          shine = rand(w * 0.57) + 1;
        box(x, y, w, 1, joint);
        box(x, y, 1, 9, joint);
        if (shine > 2) {
          box(x + 2, y + 1, shine, 1, mix(c, b[4], 0.7));
          box(x + 1, y + 2, 1, 2, b[3]);
        }
        if (m < 3 || m === 16) {
          box(x, y, 3, 2, b[0]);
          box(x + 2, y + 2, 3, 1, b[4]);
          dot(x + 1, y + 2, joint);
        }
        if (wood) {
          for (let i = 0; i < 6; i++) {
            const a = x + 1 + rand(w - 23),
              v = y + rand(6) + 2;
            const span = rand(19) + 2,
              grain = pick([112, 91]);
            if (span > 7) {
              box(a, v, span - 4, 1, grain);
              box(a + span - 4, v - 1, 4, 1, grain);
            }
          }
          for (const nail of [x + 2, x + w - 4]) {
            box(nail, y + 4, 2, 2, 42);
            dot(nail, y + 4, 160);
          }
        }
        if (iron)
          for (let a of [x + 3, x + w - 3]) {
            box(a, y + 3, 2, 3, b[0]);
            dot(a, y + 3, b[4]);
          }
        if (!rand(14)) {
          line(x + 4, y, x + 9, y + 4, b[0]);
          line(x + 9, y + 4, x + 7, y + 8, b[0]);
          box(x + 6, y + 4, 2, 1, b[3]);
          box(x + 9, y + 6, 2, 1, b[3]);
        }
        x += w;
      }
    }
    // Small islands of exposed aggregate. Keep chips together and give
    // their lit edges a common direction, even where two repairs overlap.
    for (let i = 0; i < 175; i++) {
      let x = rand(1440),
        y = 175 + rand(123),
        r = 9 + rand(41),
        c = pick([b[1], b[3], b[2], b[2]]);
      for (let j = 0; j < 27; j++) {
        const a = x + rand(r),
          v = y + rand(11),
          width = rand(5) + 1,
          depth = 1 + rand(2),
          raised = !rand(5);
        if (width < 4 || depth < 2 || (wood && !raised)) continue;
        box(a, v, width, 2, c);
        box(a + 1, v - 1, width - 2, 1, c);
        if (raised) {
          box(a, v + 2, width - 1, 1, b[1]);
          box(a + 1, v - 1, 2, 1, b[4]);
        }
      }
    }
    for (let j = 0; j < 6; j++) {
      let x = 240 * j;
      box(x, 187, 240, 9, ink);
      for (let k = 0; k < 240; k += 20) {
        const a = x + k + 1,
          worn = ((x + k) / 20 + d) % 5;
        box(a, 188, 19, 7, b[0]);
        box(a, 188, 19, 4, b[3]);
        box(a + 1, 192, 17, 1, b[1]);
        box(a + 1, 193, 11, 1, b[2]);
        rim(a, 188, 19, b[4], wood ? 206 : 209);
        if (worn === 1 || worn === 3) {
          box(a + 13, 188, 5, 1, b[1]);
          box(a + 15, 189, 3, 1, b[1]);
          box(a + 14, 190, 2, 1, b[4]);
        }
        if (iron && k % 40 === 0)
          for (let l = 1; l < 18; l += 5) line(x + k + l, 188, x + k + l - 3, 192, 189);
      }
      let u = x + 10 + rand(49);
      if (j % 2 === 0 || d === 1) {
        panel(u, 196, 28, 9, 19, 38, 143, 49);
        for (let i = 0; i < 8; i++) {
          box(u + 2 + i * 3, 198, 2, 5, plum);
          box(u + 4 + i * 3, 198, 1, 4, 104);
        }
        rim(u + 1, 197, 26, 175, 209);
      }
      if (j % 3 === 1 || d === 4) {
        const a = x + 72 + rand(86),
          v = 246 + rand(36);
        oval(a, v, 14, 8, 19);
        oval(a, v - 1, 12, 7, 104);
        oval(a, v, 11, 6, 38);
        oval(a, v, 9, 5, 72);
        for (let k = -6; k <= 6; k += 3) line(a + k - 2, v + 3, a + k + 2, v - 3, 19);
        box(a - 5, v - 7, 5, 1, 175);
        box(a - 8, v - 6, 3, 1, 143);
        for (const side of [-1, 1]) box(a + 11 * side - 1, v - 1, 2, 2, 143);
      }
      if (j === 0 || j === 5 || d === 1) {
        const a = x + 65;
        for (let i = 0; i < 7; i++) box(a + 12 * i, 281, 7, 2, 189);
      }
      if (d === 5 || d === 0 || d === 7) {
        for (let i = 0; i < 96; i++) {
          const a = x + rand(240),
            v = (i < 40 ? 191 : 283) + rand(32);
          if (d === 5) {
            const sprout = pick([81, 97, 119, 136, 159]);
            if (i % 3 === 0) {
              box(a - 1, v + 1, 5, 1, 68);
              box(a, v, 3, 1, sprout);
              box(a - 1, v - 1, 2, 1, sprout);
              box(a + 2, v - 2, 2, 2, 152);
              box(a + 3, v - 3, 2, 1, 187);
            }
          }
          if (i % 6 == 0) {
            box(a, v, 2, 1, pick([156, 169, 183]));
            dot(a + 2, v - 1, pick([211, 189]));
          }
        }
      }
    }
    // Shadow under eaves. Irregular masonry interrupts its front edge.
    for (let x = 0; x < 1440; x += 3) {
      let h = 4 + rand(3) + Math.round(4 * Math.cos(x * 0.08));
      shade(x, 174, 3, h, 19, 0.43);
    }
    if (d == 3 || d == 4 || d == 5) {
      box(0, 298, 1440, 22, 38);
      for (let i = 0; i < 740; i++) {
        const x = rand(1440),
          y = 298 + rand(22),
          width = 4 + rand(14);
        const water = pick([63, 76, 89, 44, 22, 100]);
        if (i % 2) continue;
        box(x, y, width, 1, water);
        box(x + 3, y + 1, width - 3, 1, water);
        if (i % 14 === 0) {
          box(x, y, 4, 1, 163);
          box(x + 6, y, 2, 1, 116);
        }
      }
      box(0, 298, 1440, 2, plum);
      for (let x = 0; x < 1440; x += 23) rim(x, 297, 22, b[3], b[4]);
    }
  }
  function roof(x, e, w, b, type) {
    const glass = type === 'glass',
      pitched =
        type === 'shrine' || type === 'books' || type === 'bowl' || type === 'bay' || type === 'market';
    const t = e - (pitched ? 52 : 40),
      depth = pitched ? 8 : 4;
    box(x + 1, e - 3, w + 8, 10, plum);
    box(x + 3, e, w + 3, 3, b[1]);
    for (let y = t; y <= e; y++) {
      const k = Math.floor(((e - y) * depth) / (e - t));
      box(x + k - 3, y, w - 2 * k + 6, 1, plum);
      box(x + k - 2, y, w - 2 * k + 4, 1, b[2]);
    }
    if (pitched) {
      for (let j = t + 2; j < e - 3; j += 7) {
        let u = Math.floor(((e - j) * depth) / (e - t));
        for (let i = x + u; i <= x + w - u - 9; i += 10) {
          const z = rand(8) ? b[3] : b[4];
          box(i, j + 1, 9, 5, z);
          box(i + 1, j, 7, 1, b[4]);
          box(i, j + 4, 9, 2, b[1]);
          box(i + 1, j + 5, 7, 2, b[0]);
          box(i, j + 1, 2, 3, b[4]);
          box(i + 8, j + 1, 1, 4, b[1]);
          if ((i + j) % 4 < 2) box(i + 1, j, 3, 1, b[5]);
          if (!rand(10)) {
            box(i + 4, j + 2, 3, 2, b[2]);
            box(i + 5, j + 4, 2, 1, b[4]);
          }
        }
      }
    } else {
      for (let i = 8; i < w - 11; i += glass ? 17 : 22) {
        line(x + i, t + 3, x + i - 4, e - 7, plum);
        line(x + i + 1, t + 3, x + i - 3, e - 7, b[4]);
        if (glass) {
          line(x + i + 5, t + 5, x + i + 14, t + 20, 198);
          line(x + i + 6, t + 5, x + i + 15, t + 20, 198);
        }
      }
      for (let j = t + 4; j < e - 7; j += 11) {
        box(x + 6, j, w - 12, 1, b[1]);
        box(x + 6, j + 1, w - 12, 1, b[3]);
      }
      stain(x + 10, t + 7, w - 30, 23, 25, [b[1], b[3]]);
    }
    for (let j of [t - 2, e - 5]) {
      const h = j == e - 5 ? 0 : depth;
      panel(x + h - 4, j, w + 8 - 2 * h, 7, plum, b[3], b[4], b[1]);
      rim(x + h - 3, j + 1, w + 6 - 2 * h, b[4], b[5]);
      box(x + h - 1, j + 2, w - 2 * h, 1, b[2]);
      for (let k = 7; k < w - 2 * h; k += 18) {
        box(x + h + k, j + 1, 4, 5, b[0]);
        box(x + h + k + 1, j + 1, 2, 4, b[2]);
        box(x + h + k, j + 1, 3, 1, b[5]);
      }
    }
    for (let a of [x, x + w - 6]) {
      panel(a - 3, e - 8, 12, 11, ink, b[2], b[4], b[1]);
      oval(a + 2, e - 3, 3, 3, b[0]);
      dot(a + 1, e - 4, b[4]);
    }
  }
  function trim(x, y, w, h, b) {
    const sill = y + h;
    for (let x1 of [x, x + w - 9]) {
      panel(x1, y, 9, h, plum, b[2], b[4], b[1]);
      box(x1 + 2, y + 4, 2, h - 23, b[3]);
      box(x1 + 1, y + 7, 1, 8, b[5]);
      for (let j = 0; j < 3; j++) panel(x1 - 2, sill - 7 - 5 * j, 13, 6, ink, b[2], b[4], b[1]);
    }
  }
  function sign(x, y, text, b, sz = 1) {
    const w = text.length * 6 * sz + 18,
      h = 7 * sz + 10,
      left = x - w / 2;
    // Projecting enamel letters and a stepped brass mounting flange.
    box(left - 1, y, w + 5, h + 5, recess);
    panel(left - 3, y - 3, w + 6, h + 6, plum, b[2], b[4], b[0]);
    panel(left, y, w, h, plum, b[0], b[3], b[1]);
    box(left + 3, y + 3, w - 6, h - 6, b[1]);
    rim(left - 2, y - 2, w + 4, b[4], glint);
    rim(left + 2, y + 1, w - 4, b[4], b[5]);
    for (const u of [left + 4, left + w - 6]) {
      for (const v of [y + 4, y + h - 7]) {
        box(u - 1, v, 4, 3, plum);
        box(u, v, 2, 2, b[4]);
        dot(u, v, glint);
      }
    }
    print(x + 1, y + 5, text, plum, sz);
    print(x, y + 6, text, plum, sz);
    print(x, y + 4, text, b[5], sz);
  }
  function awning(x, y, w, b, striped = false) {
    for (let j = 0; j < 16; j++) {
      const dx = Math.floor((16 - j) / 3);
      box(x + dx - 1, y + j, w - dx * 2 + 2, 1, ink);
      box(x + dx, y + j, w - dx * 2, 1, j < 4 ? b[4] : b[3]);
      for (let i = 6; i < w - 13; i += 12) {
        let k = j < 6 ? i + 1 : i;
        box(x + k, y + j, striped ? 6 : 1, 1, striped ? ivory[4] : b[2]);
        dot(x + k - 1, y + j, b[4]);
      }
    }
    box(x - 1, y + 16, w + 2, 6, plum);
    for (let i = 0; i < w - 8; i += 12) {
      box(x + i, y + 16, 11, 4, b[2]);
      box(x + i + 1, y + 19, 9, 2, b[1]);
      box(x + i, y + 16, 11, 1, b[4]);
      if (striped) box(x + i + 1, y + 16, 5, 4, 189);
      rim(x + i, y + 16, 10, b[4], striped ? 231 : b[5]);
    }
  }
  // Shop windows are shallow rooms. Shelves and merchandise sit behind the
  // glazing, with projecting sills and cabinets on the near side.
  function goods(x, y, w, kind, seed) {
    const books = kind === 'books',
      fruit = kind === 'market',
      pale = kind === 'glass';
    panel(x - 2, y - 4, w + 4, 9, 25, 69, 160, 40);
    for (let i = 4; i < w - 1; i += 8) box(x + i, y - 2, 1, 5, 40);
    if (fruit) {
      for (let j = 2; j >= 0; j--)
        for (let i = 4 + j * 2; i < w - 2 - j * 2; i += 6) {
          const a = x + i,
            t = y - 5 - 3 * j,
            z = [clay, brass, rose, jade][(Math.floor(i / 11) + seed) % 4];
          oval(a, t, 4, 3, 25);
          oval(a, t, 3, 2, z[4]);
          dot(a - 1, t - 1, 232);
          line(a, t - 2, a + 2, t - 4, 81);
        }
    } else if (books) {
      for (let i = 1; i < w - 5;) {
        const h = 5 + rand(9),
          a = pick([clay, brass, rose, jade, slate]),
          k = 2 + rand(4);
        box(x + i, y - 4 - h, k, h, a[1]);
        box(x + i, y - 4 - h, k - 1, h - 1, a[3]);
        box(x + i, y - 3 - h, k - 1, 1, 209);
        i += k;
      }
    } else
      for (let i = 4; i < w - 3; i += 8) {
        const v = rand(4),
          b = pick([rose, jade, brass, lilac]),
          a = x + i,
          t = y - 8 - v;
        panel(a - 3, t, 7, 5 + v, 25, b[2], b[5]);
        box(a - 1, t - 2, 3, 3, b[3]);
        box(a - 2, t + 3, 5, 2, 209);
        if (pale) crown(a, t - 4, 6, 6);
      }
  }
  function fan(x, y, r, b, phase = 0) {
    oval(x, y, r + 2, r + 2, ink);
    oval(x, y, r + 1, r + 1, b[4]);
    oval(x, y, r, r, b[2]);
    oval(x, y, r - 2, r - 2, b[0]);
    for (let k = 0; k < 5; k++) {
      let a = k * Math.PI * 0.4 + phase,
        pts = [
          [0, 0],
          [0.7, 0.09],
          [0.7, 0.41],
          [0.3, 0.33],
        ].map(([u, v]) => [
          Math.round(x + r * (u * Math.cos(a) - v * Math.sin(a))),
          Math.round(y + r * (u * Math.sin(a) + v * Math.cos(a))),
        ]);
      poly(pts, b[3]);
      line(x, y, ...pts[1], b[4]);
    }
    oval(x, y, 3, 3, b[1]);
    oval(x - 1, y - 1, 2, 2, b[4]);
  }
  function flank(a, w, e, k, b, right, i) {
    const x = a + Math.floor(w / 2),
      t = e + 13,
      h = 150 - t,
      lit = (i + d) % 3 !== +right,
      light = lit ? brass : ice;
    if (['stack', 'forge', 'lift'].includes(k)) {
      panel(a, t, w, 159 - t, ink, b[2], b[4], b[0]);
      for (let j = 0; j < 4; j++) box(a + 4, t + j * 8, w - 8, 4, b[1]);
      if (right) {
        for (let j = 0; j < 3; j++) conduit(a + 8 + j * 11, t - 9, 168 - t, [ice, brass, slate][j], 6);
      } else fan(x, t + 17, 15, ice, i);
      pump(a + 3, 145, w - 6, 18, zinc);
      if (k === 'forge' && !right) {
        oval(x, 150, 12, 12, 25);
        oval(x, 151, 9, 10, 78);
        oval(x, 154, 8, 7, 181);
        oval(x, 156, 6, 5, 246);
        for (let j = -9; j < 12; j += 5) box(x + j, 144, 2, 19, 25);
      }
    } else if (k === 'wash') {
      panel(a, t, w, 164 - t, 19, 104, 175, 38);
      for (let j = -1; j <= 1; j += 2) {
        let s = x + j * Math.min(12, Math.floor(w * 0.25)),
          r = Math.min(10, Math.floor(w * 0.24));
        oval(s, 146, r + 1, r + 1, 19);
        oval(s, 146, r, r, 210);
        oval(s, 146, r - 2, r - 2, 63);
        oval(s, 147, r - 4, r - 4, 89);
        line(s - 4, 144, s, 141, 239);
        box(s - 4, 128, 9, 3, 19);
        dot(s - 3, 129, 224);
      }
      box(a - 2, 118, w + 4, 5, 38);
      print(x + (right ? 4 : -3), 110, right ? '24H' : 'DRY', 231);
    } else if (k === 'shrine') {
      for (let j = a; j < a + w - 3; j += 6) {
        box(j, t, 4, 162 - t, 25);
        box(j + 1, t, 1, 161 - t, b[4]);
      }
      panel(x - 10, t + 3, 21, 39, 25, 78, 155, 48);
      rosette(x, t + 15, 8, 225, 48);
      print(x, t + 29, right ? 'II' : 'I', 246);
    } else if (k === 'arcade') {
      for (let j = 0; j < 2; j++) {
        let u = a + Math.floor((w * j) / 2),
          v = Math.floor(w / 2) - 1;
        panel(u, 115, v, 48, 19, right ? 57 : 44, 129, 27);
        panel(u + 2, 119, v - 4, 20, 19, 38, 30, 111);
        for (let l = 3; l < 13; l += 3) box(u + 4, 120 + l, v - 10 - rand(4), 1, pick([193, 211, 206]));
        panel(u - 1, 140, v + 2, 7, 19, 111, 156);
        dot(u + 4, 142, 244);
        dot(u + 7, 142, 246);
        box(u + 3, 149, v - 6, 10, 27);
        box(u + 5, 151, 5, 2, 156);
      }
    } else if (k === 'arch' || k === 'clock') {
      oval(x, 123, Math.floor(w * 0.47), 20, b[0]);
      oval(x, 123, Math.floor(w * 0.47) - 3, 17, light[4]);
      lockup(a, 120, w, 30, light, true);
      panel(a + 4, 152, w - 8, 11, ink, b[1], b[3]);
      print(x, 154, right ? 'OUT' : 'IN', b[5]);
      for (let j = -1; j < 2; j++) box(x + j * 6, 107 + Math.abs(j) * 3, 2, 13, b[0]);
    } else {
      let base = k === 'bay' ? 157 : 151;
      lockup(a, t, w, base - t, light, true);
      if (k === 'market' || k === 'glass' || k === 'books' || k === 'bowl' || k === 'terrace') {
        goods(a, 151, w, k, i);
        if (k === 'books' || k === 'glass') goods(a + 1, 132, w - 2, k, i);
        if (k === 'market') goods(a + 4, 166, w - 8, k, i + 1);
      } else if (k === 'bay') {
        panel(a - 2, t - 3, w + 4, 7, ink, b[2], b[4], b[1]);
        for (let j = 3; j < w - 7; j += 8) crown(a + j, 155, 6, 4);
      } else if (k === 'hotel') {
        for (let j = 0; j < 2; j++) {
          let z = right ? rose : pine;
          panel(a + 3 + j * (w - 15), t + 1, 9, 149 - t, ink, z[3], z[4], z[2]);
          box(a + 4 + j * (w - 15), t + 21, 8, 3, 189);
        }
      }
    }
  }
  function threshold(x, k, b, site) {
    const wide = k === 'clock' || k === 'arch' || k === 'lift',
      w = wide ? 27 : 19;
    for (let i = 0; i < 3; i++) {
      let u = x - w - i * 4,
        y = 169 + i * 4,
        h = 2 * (w + i * 4) + 1;
      box(u, y, h, 5, 30);
      box(u + 1, y, h - 2, 3, i ? 104 : 72);
      box(u + 1, y, h - 2, 1, i ? 175 : 143);
      for (let j = 8; j < h; j += 16) box(u + j, y, 1, 3, 72);
    }
    if (wide) {
      oval(x, 126, w + 6, 29, ink);
      oval(x, 126, w + 3, 26, b[3]);
      oval(x, 126, w, 24, 19);
      for (let j = -2; j <= 2; j++) {
        let a = (j * Math.PI) / 6;
        line(
          x + Math.sin(a) * w,
          126 - Math.cos(a) * 23,
          x + Math.sin(a) * (w + 5),
          126 - Math.cos(a) * 29,
          40,
        );
      }
      box(x - w, 124, 2 * w + 1, 45, 19);
      for (let j = -2; j <= 2; j++) {
        let t = short(j);
        box(x + j * 8 - 2, t, 5, 126 - t, d === 4 ? 193 : 225);
      }
      function short(j) {
        return 107 + Math.abs(j) * 4;
      }
    } else panel(x - w - 2, 118, 2 * w + 5, 53, 19, 25, b[2], 19);
    trim(x - w - 4, 123, 2 * w + 9, 48, b);
    panel(x - w + 4, 124, 2 * w - 7, 45, ink, 19, 40);
    if (site.kind === 'hidden') {
      for (let t = 0; t < 5; t++) {
        let h = 2 * t + 3;
        box(x - 11, 167 - 4 * t, 23, 2, 38);
        box(x - 10, 167 - 4 * t, h, 1, 72);
      }
    } else if (k === 'market' || k === 'books' || k === 'glass' || k === 'bowl' || k === 'terrace') {
      // A recessed open interior flanked by stacked shutters.
      for (let t = 0; t < 6; t++) {
        let a = x - w + 6 + t * 4;
        box(a, 145, 3, 18, k === 'glass' ? 43 : 60);
        box(a, 147 + rand(6), 3, 6, pick([92, 134, 126]));
        box(a, 164, 4, 4, t % 2 ? 92 : 69);
      }
      for (let u of [x - w + 5, x + w - 10]) {
        panel(u, 126, 6, 43, 19, b[3], b[4], b[1]);
        for (let j = 0; j < 9; j++) box(u + 1, 129 + j * 4, 4, 1, b[1]);
      }
    } else if (['forge', 'stack', 'lift', 'wash'].includes(k)) {
      for (let j = 0; j < 9; j++) {
        const u = x - w + 5,
          y = 126 + 4 * j;
        box(u, y, w * 2 - 9, 3, j >= 6 ? 49 : 72);
        box(u, y, w * 2 - 9, 1, 104);
      }
      for (let j = 0; j < 4; j++) line(x - 9 + 5 * j, 160, x - 6 + 5 * j, 157, 225);
      box(x - 4, 152, 8, 3, 19);
      box(x - 3, 152, 6, 1, 189);
    } else {
      for (let j of [-1, 1]) {
        let u = x + (j < 0 ? 5 - w : 2),
          a = w - 6;
        panel(u, 129, a, 39, 19, b[1], b[3], b[0]);
        panel(u + 1, 131, a - 2, 19, 19, d === 4 ? 63 : 134, 40);
        for (let l = 0; l < 4; l++) line(u + 3, 142 + l, u + a - 4, 136 + l, d === 4 ? 116 : 206);
        box(u + 2, 139, a - 4, 1, 25);
        box(u + 2, 153, a - 4, 11, b[0]);
        box(u + 3, 154, a - 6, 8, b[2]);
        box(x + j * 4 - 1, 149, 3, 4, 189);
        dot(x + j * 4 - 1, 149, 246);
      }
    }
    if (k === 'bowl' || k === 'shrine' || k === 'terrace') {
      box(x - 22, 124, 45, 2, ink);
      for (let j = -1; j <= 1; j++) {
        panel(x + j * 10 - 4, 125, 10, 14 + rand(4), 25, b[2], b[4]);
        rosette(x + j * 10, 131, 3, 231, b[1]);
      }
    }
  }
  function crest(x, y, k, b, i) {
    if (k === 'clock' || k === 'arch') {
      let r = k === 'clock' ? 18 : 12;
      for (let j = 0; j < 6; j++)
        box(x - r - 3 - j, y + 13 + j * 2, r * 2 + 7 + j * 2, 3, j % 2 ? b[2] : b[0]);
      oval(x, y, r + 4, r + 4, 19);
      oval(x, y, r + 3, r + 3, 153);
      oval(x, y, r + 1, r + 1, 60);
      oval(x, y, r, r, 40);
      oval(x, y, r - 2, r - 2, 232);
      oval(x, y - 1, r - 4, r - 5, 246);
      for (let j = 0; j < 12; j++) {
        let a = (j * Math.PI) / 6;
        box(x + (r - 5) * Math.cos(a), y + (r - 5) * Math.sin(a), 1, 2, 40);
      }
      if (k !== 'clock') {
        line(x, y, x + 4, y - 4, 30);
        line(x, y, x - 4, y - 2, 30);
      }
    } else if (k === 'bowl') {
      oval(x, y, 21, 11, 19);
      oval(x, y, 19, 10, 209);
      box(x - 9, y + 9, 19, 4, 19);
      box(x - 6, y + 9, 13, 2, 231);
      oval(x, y - 4, 21, 7, 40);
      oval(x, y - 4, 19, 5, 134);
      for (let j = 0; j < 7; j++) wire(x - 14 + j * 4, y - 5, x - 7 + j * 4, y - 5, 3, 246);
      for (let j = 0; j < 2; j++) line(x + 5 + j * 5, y - 5, x + 19 + j * 7, y - 23, 189);
    } else if (k === 'arcade') {
      for (let j = 0; j < 12; j++) {
        let a = (j * Math.PI) / 6;
        line(x, y, x + Math.cos(a) * 30, y + Math.sin(a) * 21, 156);
      }
      for (let j = 0; j < 5; j++) {
        let a = (j * 2 * Math.PI) / 5;
        poly(
          [
            [x - 6, y + 4],
            [x + 6, y + 7],
            [x + 20 * Math.sin(a), y - 20 * Math.cos(a)],
          ].map((v) => v.map(Math.round)),
          246,
        );
      }
      oval(x, y, 7, 7, 225);
      oval(x, y, 4, 4, 246);
    } else {
      const r = k === 'shrine' ? 18 : 12;
      oval(x, y, r + 3, r + 3, b[0]);
      oval(x, y, r + 2, r + 2, b[4]);
      rosette(x, y, r, b[5], b[1]);
      if (k === 'shrine') {
        for (let a of [-1, 1]) {
          for (let j = 0; j < 4; j++) line(x + a * (r + j), y, x + a * (r + 13 + j), y - 16, 153);
          lamp(x + a * 25, y + 8, 1);
        }
      }
    }
  }
  function frontage(i) {
    const [l, r, e, b, m, text, k] = plans[d][i],
      site = sites[6 * d + i],
      a = i * 240 + 120,
      x = a - l,
      w = l + r,
      h = 174 - e;
    const masonryRamp = k === 'clock' || k === 'glass' ? jade : k === 'shrine' ? rose : m;
    const broad = ['arch', 'clock', 'lift'].includes(k),
      gap = broad ? 36 : 27,
      plants = [0, 5, 7].includes(d);
    // Back corner, foundation, pilasters and recessed bays.
    shade(x - 4, 167, w + 17, 12, 19, 0.46);
    box(x + 1, e - 7, w + 5, h + 7, plum);
    masonry(x + 3, e, w - 6, h - 2, m);
    for (let j = 0; j < 9; j++)
      box(x + w - 1 + j, e - 23 + j * 2, 1, h + 23 - j * 2, j % 4 === 1 ? m[2] : m[1]);
    trim(x + 2, e, w - 5, h, masonryRamp);
    shade(x, e, w, 15, 19, 0.42);
    box(x + 9, e + 7, w - 19, 6, m[1]);
    box(x + 9, e + 7, w - 19, 2, m[4]);
    box(x + 8, 165, w - 17, 9, plum);
    box(x + 9, 165, w - 19, 6, m[1]);
    box(x + 10, 165, w - 21, 1, m[4]);
    for (let u = x + 11; u < x + w - 29; u += 19) {
      box(u, 166, 17, 3, m[2]);
      box(u, 166, 3, 3, m[3]);
      box(u + 16, 165, 2, 6, m[0]);
      rim(u, 165, 15, m[4], m[5]);
      if ((u + i) % 3 === 0) box(u + 9, 165, 4, 2, m[2]);
    }
    for (let s = 0; s < 2; s++) {
      const width = (s ? r : l) - gap - 16,
        u = s ? a + gap : x + 16;
      flank(u, width, e, k, m, s, i);
    }
    threshold(a, k, masonryRamp, site);
    roof(x, e, w, b, k);
    if (k === 'stack' || k === 'lift' || k === 'forge') {
      for (let j = 0; j < 2; j++) {
        let u = x + 25 + j * 21,
          t = e - 90 + j * 13;
        conduit(u, t, 76 - j * 9, j ? clay : zinc, 14);
        panel(u - 4, t, 22, 9, ink, 72, 143, 38);
        for (let h = t + 13; h < e - 20; h += 15) {
          box(u, h, 14, 6, 69);
          box(u + 1, h, 6, 6, 123);
        }
      }
      tank(a + r - 30, e - 57, brass, 17);
      pump(a - 17, e - 31, 51, 21);
    } else if (k === 'terrace' || k === 'glass') {
      for (let j = x + 7; j < x + w - 9; j += 15) {
        if (k === 'terrace') crown(j, e - 21 - rand(14), 15, 12);
        else {
          box(j, e - 39, 2, 36, 163);
          crown(j, e - 15 - rand(6), 8, 8);
        }
      }
      for (let j = x + 1; j < x + w; j += 13) box(j, e - 21, 3, 17, 40);
      for (let j of [e - 20, e - 12]) panel(x, j, w, 4, ink, 92, 160);
    } else if (k === 'bay' || k === 'wash' || k === 'hotel') {
      let t = e - 45,
        u = x + w - 52;
      panel(u - 2, t - 3, 39, 34, ink, b[3], b[5], b[1]);
      fan(u + 16, t + 14, 13, b, i);
      line(x + 20, t + 18, x + 20, t - 35, 19);
      for (let j = 0; j < 4; j++) line(x + 9 + j * 2, t - 28 + j * 6, x + 35 - j * 2, t - 28 + j * 6, 19);
      cable(x + 20, t - 8, u + 5, t, 13, k === 'wash');
      pump(x + 15, t + 8, 27, 17, zinc);
    } else if (k === 'clock' || k === 'arch') {
      const wide = k === 'clock';
      for (let j of [-1, 1]) {
        const u = a + j * (wide ? 71 : 49);
        lockup(u - 18, e - 34, 36, 28, ice);
        if (wide) conduit(u - 2, e - 61, 26, brass);
      }
    } else {
      let u = a - l + 13;
      pump(u, e - 36, 30, 20, b);
      conduit(u + 25, e - 56, 29, ice);
      for (let j = 0; j < 3; j++) box(u + 24, e - 61 + 3 * j, 11, 2, 19);
      if (plants || k === 'market')
        for (let h = 0; h < 3; h++) crown(a + r - 17 - 9 * h, e - 13 - rand(25), 14, 10);
    }
    if (k === 'bay' || k === 'hotel' || k === 'wash' || k === 'lift') {
      const z = k === 'hotel' ? 2 : 1;
      sign(a, e + 4, text, accent, z);
      if (k === 'hotel' || k === 'bay') {
        panel(x + 7, e - 17, 21, 76, 19, b[1], b[4], b[0]);
        for (let j = 0; j < 5; j++)
          print(x + 17, e - 10 + j * 12, (k === 'hotel' ? 'HOTEL' : 'ROOMS')[j], 225);
      }
    } else {
      crest(a, k === 'clock' ? 64 : Math.min(e - 16, k === 'bowl' ? 70 : 72), k, b, i);
      let size = k === 'arcade' || k === 'market' || k === 'books' || k === 'stack' || k === 'bowl' ? 2 : 1;
      let t = Math.min(
        k === 'clock' ? 86 : e + 3,
        (['terrace', 'market', 'bowl', 'books'].includes(k) ? 109 : 117) - 7 * size - 11,
      );
      sign(a, t, text, k === 'arcade' ? lilac : accent, size);
      if (k === 'arcade') {
        for (let j = 0; j < 17; j++) {
          let u = a - 48 + j * 6;
          oval(u, t + 25, 2, 2, 19);
          oval(u, t + 25, 1, 1, j % 2 ? 211 : 246);
        }
      }
    }
    if (['terrace', 'market', 'bowl', 'books'].includes(k)) {
      for (let side = 0; side < 2; side++) {
        let wide = (side ? r : l) - 26,
          u = side ? a + 22 : x + 4;
        awning(u, 109 + (i % 2) * 4, wide, k === 'bowl' ? rose : b, k === 'market' || k === 'terrace');
      }
    }
    if (i % 2 === 0 || d === 1 || d === 4) conduit(x + w - 6, e + 1, 171 - e, zinc);
    if (k === 'lift' || k === 'arch' || k === 'clock') {
      for (let j of [-1, 1]) {
        let s = a + j * 31;
        panel(s - 5, 143, 11, 16, ink, 72, 143, 38);
        box(s - 3, 146, 7, 4, 22);
        box(s - 3, 153, 6, 2, 19);
      }
    }
    if (k !== 'wash' && k !== 'hotel')
      for (let j of [-1, 1]) lamp(a + j * (broad ? 32 : 22), 120, b === rose || d === 0 || d === 5);
    if (k === 'market' || k === 'forge' || k === 'stack') {
      const u = x + 5;
      for (let j = 0; j < 3; j++) {
        let v = u + (j % 2) * 19,
          t = 157 - (j > 1 ? 14 : 0);
        panel(v, t, 20, 17, 25, 92, 160, 60);
        box(v + 3, t + 4, 14, 9, 69);
        line(v + 2, t + 2, v + 15, t + 14, 160);
        line(v + 16, t + 2, v + 3, t + 14, 160);
        dot(v + 2, t + 3, 231);
      }
    } else if (plants || k === 'bay' || k === 'glass') {
      planter(x + 14, 175, b);
      planter(a + r - 19, 174, b);
    } else {
      let u = x + w - 19;
      panel(u - 8, 145, 17, 29, ink, 78, 155, 48);
      box(u - 6, 148, 13, 13, 19);
      for (let j = 0; j < 3; j++)
        for (let l = 0; l < 3; l++) box(u - 5 + j * 4, 149 + l * 4, 3, 3, pick([206, 217, 126, 211]));
      box(u - 5, 165, 11, 5, 19);
      dot(u, 163, 246);
    }
    // Different ephemera on each bulletin board.
    if (k !== 'market' && k !== 'hotel' && k !== 'bay') {
      const u = x + 11;
      panel(u, 137, 14, 23, 25, 60, 92);
      for (let j = 0; j < 4; j++) {
        let v = u + 1 + rand(7),
          t = 139 + rand(12);
        box(v, t, 6, 8, pick([160, 189, 209, 211]));
        box(v + 1, t + 1, 3, 3, pick([69, 78, 63]));
        box(v + 1, t + 5, 4, 1, 60);
      }
    }
  }
  // A continuous strip of foreground scenery sits on the near side of the
  // tracks. The upper fringe can occlude a passer-by, with a local fade in GML.
  function foreground() {
    const green = d === 5 || d === 0,
      harbor = d === 3,
      industrial = d === 1 || d === 4;
    const pa = green ? [7, 19, 38, 43, 64, 81, 135] : [7, 14, 19, 38, 63, 76, 116];
    const girder = industrial ? slate : ice;
    if (!industrial) {
      for (let i = 0; i < 24; i++) {
        const u = i * 61 + rand(25),
          r = 13 + rand(19);
        if ((d === 7 && i % 5) || (harbor && i % 2)) continue;
        crown(u, 105 + rand(9), r + 9, r, pa);
      }
    }
    // Tall plants are grouped along the shore. Leave open gaps at the stairs.
    for (let x of [
      [15, 405, 479, 626, 915, 1360],
      [124, 702, 1300],
      [15, 368, 861, 1103, 1390],
      [68, 474, 929, 1242],
      [104, 647, 1215],
      [0, 107, 421, 520, 639, 843, 984, 1096, 1415],
      [3, 432, 785, 942, 1157, 1400],
      [72, 390, 798, 1264],
    ][d]) {
      if (!industrial) {
        const r = green ? 40 : 31;
        crown(x + 21, 93 + rand(8), r, r - 8, pa);
        crown(x - 9, 85 + rand(16), r + 9, r, pa);
        crown(x + 13, 89, 21, 19, [7, 19, 30, 38, 43, 63, 76]);
        if (green)
          for (let i = 0; i < 31; i++) {
            let u = x + rand(48) - 29,
              t = 69 + rand(23);
            box(u, t, 2, 1, 115);
            dot(u + 1, t - 1, pick([129, 156, 189]));
          }
      } else {
        for (let h = 0; h < 3; h++) {
          let v = 58 + rand(34),
            u = x + h * 28;
          conduit(u, v, 96 - v, girder, 16);
          oval(u + 8, v, 12, 6, 7);
          oval(u + 8, v - 1, 11, 5, 63);
          oval(u + 8, v - 1, 8, 4, 19);
          for (let j = 0; j < 2; j++) box(u - 2, v + 10 + 6 * j, 20, 2, 69);
        }
      }
    }
    if (industrial || harbor || d === 7)
      for (let j = 0; j < 6; j++) {
        let u = 55 + 240 * j + rand(54),
          t = 44 + rand(28);
        if (j % 2 !== 1 && d === 7) continue;
        wire(u - 125, 88, u + 4, t + 6, 19, 7);
        wire(u - 125, 89, u + 4, t + 7, 19, 19);
        if (harbor) {
          conduit(u, t, 96 - t, cedar, 11);
          for (let k = 0; k < 5; k++) wire(u - 3, t + k * 3, u + 15, t + 3 * k, 2, k % 2 ? 126 : 60);
          oval(u + 6, t, 8, 4, 25);
          oval(u + 6, t - 1, 7, 3, 112);
          oval(u + 6, t - 1, 4, 2, 60);
          oval(u + 13, t + 19, 11, 11, 19);
          oval(u + 13, t + 19, 10, 10, 115);
          oval(u + 13, t + 19, 6, 6, 19);
          for (let a of [-1, 1]) {
            box(u + 11, t + 17 + a * 8, 5, 4, 209);
            box(u + 11 + a * 8, t + 17, 4, 4, 209);
          }
        } else {
          for (let r of [u, u + 19]) {
            conduit(r, t, 96 - t, girder, 4);
            box(r + 1, t, 1, 96 - t, 38);
          }
          for (let v = t; v < 96; v += 17) {
            for (let k = 0; k < 3; k++) {
              line(u, v + k, u + 18, v + 15 + k, k === 0 ? 63 : 19);
              line(u + 20, v + k, u + 3, v + 15 + k, k === 0 ? 63 : 19);
            }
          }
          panel(u - 4, t - 1, 31, 10, 7, 38, 72, 19);
          for (let k = 0; k < 4; k++)
            for (let l = 0; l < 3; l++)
              line(u + k * 7 + l, t + 6, u + k * 7 + l + 3, t + 1, industrial ? 126 : 143);
        }
      }
  }
  if (near) {
    foreground();
    return;
  }
  // Bits of public works and trade signs that give each address a silhouette
  // beyond the facade. Keep each occupation visible without reading the text.
  function landmark(i) {
    const [l, r, e, b, m, text, k] = plans[d][i],
      a = i * 240 + 120,
      x = a - l,
      u = a + r;
    if (k === 'shrine' || k === 'books') {
      // Upturned hip roof with gold ridges.
      for (let j = -l - 9; j <= r + 9; j++) {
        let h = e - (k === 'books' ? 21 : 14) - Math.round(Math.pow(Math.abs(j) / (j < 0 ? l : r), 5) * 12);
        box(a + j, h, 1, 9, 25);
        box(a + j, h + 1, 1, 3, 92);
        dot(a + j, h + 1, 206);
        dot(a + j, h + 6, b[3]);
        if (j % 8 === 0) box(a + j, h + 6, 3, 5, 69);
      }
      for (let z of [x - 7, u + 7]) {
        oval(z, e - 20, 4, 5, 25);
        oval(z, e - 21, 3, 4, 126);
        dot(z - 1, e - 23, 246);
        lamp(z, e - 5, 1);
      }
    }
    if (k === 'glass' || k === 'terrace' || (i === 5 && d === 0)) {
      // Raised lattice walk, overgrown in the botanical district.
      for (let z of [x + 6, u - 12]) {
        for (let h = 0; h < 6; h++) {
          const t = e + 9 + 7 * h,
            dx = (h % 2) * 3;
          line(z, t, z + dx - 1, t + 9, 36);
          for (let j = 0; j < 3; j++) {
            const v = z + dx + rand(7) - 4,
              w = t + rand(6);
            box(v, w, 3, 3, 43);
            box(v - 1, w, 3, 2, pick([64, 97, 119, 135]));
            dot(v - 1, w, 172);
            if (d === 5 && i === 3) box(v, w + 2, 2, 3, pick([111, 131, 194]));
          }
        }
      }
    }
    if (k === 'clock' || (k === 'arch' && (d === 7 || d === 3))) {
      // Trussed portico and platform canopy with alternating enamel boards.
      for (let z of [-1, 1]) {
        let v = a + z * 44;
        for (let j = 0; j < 6; j++) {
          let y = e - 6 - j * 4;
          line(a + z * 15, y, a + z * (48 + j * 4), y, b[j % 2 ? 1 : 3]);
        }
        for (let j = 0; j < 3; j++) line(a + z * 23, 67 + j, a + z * 68, e + j, j ? b[1] : b[5]);
        for (let j = 0; j < 5; j++)
          box(a + z * (27 + 8 * j), 68 + Math.floor(((e - 67) * j) / 5), 2, 14 - j * 3, b[1]);
        const bar = z < 0 ? x + 5 : u - 14;
        panel(bar - 3, e - 3, 15, 79, 19, 72, 143, 38);
        panel(bar - 7, e + 11, 23, 9, 19, 63, 175, 38);
        box(bar, e + 22, 2, 43, 116);
        for (let j = 0; j < 3; j++) box(bar - 2, e + 68 + j * 3, 14, 1, 126);
      }
    }
    if ((k === 'market' && d === 3) || (d === 3 && i === 1)) {
      // Striped tin fish, mounted on the weather vane.
      let v = i === 0 ? a + 53 : x + 64,
        t = e - 22;
      box(v - 1, t, 4, 24, 25);
      poly(
        [
          [v - 15, t],
          [v - 30, t - 11],
          [v - 26, t + 9],
        ],
        19,
      );
      poly(
        [
          [v - 15, t],
          [v - 28, t - 8],
          [v - 25, t + 6],
        ],
        145,
      );
      poly(
        [
          [v - 8, t - 6],
          [v, t - 15],
          [v + 7, t - 6],
        ],
        19,
      );
      oval(v, t, 20, 9, 19);
      oval(v, t, 18, 7, 63);
      oval(v + 1, t + 1, 15, 6, 145);
      oval(v + 3, t + 4, 12, 2, 231);
      oval(v + 10, t - 1, 3, 3, 19);
      dot(v + 9, t - 2, 246);
      for (let j = 0; j < 4; j++) line(v - 12 + j * 5, t - 6, v - 8 + j * 5, t, 38);
    }
    if (k === 'arcade' || (d === 2 && k === 'hotel')) {
      for (let z of [x + 3, u - 6]) {
        panel(z - 3, e + 2, 11, 65, 19, 39, 85, 27);
        box(z, e + 4, 2, 58, 156);
        for (let h = 0; h < 5; h++) {
          box(z - 2, e + 7 + 11 * h, 8, 4, 85);
          box(z - 1, e + 8 + 11 * h, 7, 1, 244);
        }
      }
    }
    if (k === 'lift' || k === 'stack') {
      const v = k === 'lift' ? a : x + 51;
      for (let z of [v - 12, v + 12]) {
        conduit(z - 2, e - 68, 57, zinc, 5);
        for (let j = 0; j < 4; j++) line(z, e - 11 - j * 14, z + (z < v ? 24 : -24), e - 25 - j * 14, 38);
      }
      for (let z of [v - 11, v + 11]) fan(z, e - 19, 10, slate);
      for (let j = 0; j < 15; j++) {
        const z = v - 20 + 3 * j;
        box(z, 157, 3, 5, j % 2 ? 19 : 126);
        dot(z, 157, 189);
      }
    }
    if (k === 'wash') {
      for (let z of [x + 12, u - 16]) {
        let t = e - 11;
        for (let j = 0; j <= 2; j++) {
          oval(z + j * 6, t - j * 7, 5, 5, 19);
          oval(z + j * 6, t - j * 7, 4, 4, 100);
          oval(z + j * 6 - 1, t - j * 7 - 1, 2, 2, 193);
          dot(z + j * 6 - 1, t - j * 7 - 2, 239);
        }
      }
    }
    if (d === 4) {
      // Condensation and clusters of bioluminescent fungi along the stone sill.
      const v = i % 2 === 0 ? x + 6 : u - 8;
      for (let j = 0; j < 7; j++) {
        let z = v + rand(28) - 14,
          y = 169 + rand(7),
          h = 4 + rand(12);
        box(z, y - h, 2, h, 76);
        oval(z + 1, y - h, 5, 3, 22);
        oval(z + 1, y - h - 1, 4, 2, 89);
        box(z - 1, y - h - 3, 4, 1, 193);
        dot(z - 1, y - h - 2, 239);
      }
    }
    if (d === 7 && i !== 2) {
      // A brass aerial or weather pennant on every high ridge.
      let z = i % 2 === 1 ? x + 12 : u - 14;
      line(z, e - 76, z, e, 25);
      line(z + 1, e - 76, z + 1, e, 92);
      const y = e - 46;
      poly(
        [
          [z, y],
          [z + 23, y + 4],
          [z, y + 10],
        ],
        115,
      );
      box(z + 2, y + 2, 4, 6, 209);
      for (let j = 0; j < 2; j++) wire(z, e - 34, z + 32, e - 9, 7 + j * 4, 30);
    }
  }
  function streetwork() {
    // Foot traffic wears away different sections of each inlaid band.
    for (let i = 0; i < 6; i++) {
      const x = 120 + i * 240;
      if ((d === 0 || d === 2 || d === 5 || d === 6) && (i + d) % 3 !== 2) {
        const a = x + [-50, 44, 11, -70, 27, -19][i],
          t = 230 + ((d * 23 + i * 17) % 38),
          c = [160, 104, 118, 112, 76, 119, 143, 154][d];
        const base = get(a, t),
          face = mix(base, c, 0.64),
          seam = mix(base, 19, 0.42),
          polish = mix(base, 206, 0.52);
        for (let j = 0; j < 8; j++) {
          let rad = (j * Math.PI) / 4,
            z = a + Math.round(21 * Math.cos(rad)),
            y = t + Math.round(14 * Math.sin(rad));
          for (let k = -6; k <= 6; k++) {
            let v = Math.round((6 - Math.abs(k)) * 1.33);
            for (let f = -v; f <= v; f++) {
              const chipped = !rand(11);
              const edge = Math.abs(f) === v;
              if (chipped && edge) continue;
              if (edge) dot(z + f, y + k, k < 0 && f < 0 ? polish : seam);
              else dot(z + f, y + k, k > 1 && f > 0 ? base : face);
            }
          }
        }
        for (let z = -12; z <= 12; z++)
          for (let y = -8; y <= 8; y++) {
            let l = Math.abs(z) * 2 + 3 * Math.abs(y);
            if (l >= 21 && l <= 24) dot(a + z, t + y, polish);
            if (l >= 25 && l <= 27) dot(a + z, t + y, seam);
          }
      }
      if (d === 5 || (d === 0 && i % 2 === 0)) {
        for (let j = 0; j < 34; j++) {
          const a = x - 130 + rand(32),
            t = 176 + rand(47),
            c = d === 5 ? 97 : 81;
          for (let k = 0; k < 4; k++) {
            let u = a + rand(12) - 4,
              v = t + rand(5);
            const blade = rand(5);
            if (blade < 3) continue;
            box(u - 1, v, 6, 2, 68);
            box(u, v - 1, 4, 2, c);
            box(u + 2, v - blade, 2, blade, 119);
            box(u + 3, v - blade, 2, 1, 172);
            box(u - 1, v - 2, 2, 1, 159);
          }
        }
      }
      if (d === 1 || d === 6 || d === 2) {
        // Flush rails and hatch seams. Do not register these as collision edges.
        for (let v of [277, 294]) {
          box(x - 120, v, 240, 3, 38);
          box(x - 120, v, 240, 1, d === 1 ? 90 : 104);
          for (let t = x - 120; t < x + 117; t += 9) box(t, v, rand(8) + 1, 1, 143);
          for (let t = x - 112; t < x + 117; t += 32) {
            box(t, v + 1, 5, 2, 49);
            box(t + 1, v + 1, 2, 1, 104);
          }
        }
      }
      if (d === 7 || d === 3) {
        let y = 262 + (i % 2) * 8,
          z = x - 42;
        for (let j = -1; j <= 1; j += 2) {
          for (let k = 0; k < 5; k++) line(z + 7 * k, y, z - 12 + 7 * k, y + j * 8, 112);
        }
      }
    }
  }
  beyond();
  road();
  streetwork();
  // Cast the shadows of projecting roofs, trees and the near railing in one
  // direction. Their clipped ends preserve a bright walking lane in the center.
  for (let i = 0; i < 6; i++) {
    const [l, r, e] = plans[d][i],
      x = 120 + 240 * i;
    for (let y = 0; y < 40; y++) {
      const v = 174 + y;
      if (y < 22 + ((i * 7 + d * 3) % 14)) shade(x - l + Math.floor(y * 0.86), v, l + r, 1, 19, 0.25);
      if (i % 2 === 0 && [0, 2, 5, 6].includes(d)) {
        const m = Math.round(Math.sqrt(1 - ((y - 20) / 20) ** 2) * 38);
        shade(x - 95 - m + rand(4), v, m * 2, 1, 19, 0.26);
      }
    }
  }
  for (let x = 0; x < 1440; x += 6) {
    let h = 16 + rand(4);
    shade(x, 320 - h, 6, h, 19, 0.36);
  }
  for (let i = 0; i < 6; i++) {
    frontage(i);
    landmark(i);
  }
  for (let j = 0; j <= 6; j++) {
    const u = 240 * j,
      x = u + (j % 2 ? 3 : -7);
    if ((j % 2 === 0 || (d === 5 && j === 3)) && [0, 2, 5, 6].includes(d)) tree(x, 178, 32 + rand(19));
    else if (d === 3 || d === 1 || d === 4) {
      conduit(x - 4, 83, 94, d === 3 ? cedar : zinc, 9);
      lamp(x, 77);
      if (j % 2 === 0) {
        if (j === 2 || j === 6) tank(x + 7, 138, d === 4 ? jade : d === 1 ? clay : ice, 15);
        else if (d === 3) {
          for (let k = 0; k < 4; k++) {
            oval(x, 164 - k * 7, 17 - k, 5, 25);
            oval(x, 164 - k * 7, 15 - k, 4, 92);
            oval(x, 164 - k * 7, 11 - k, 2, 40);
          }
        } else pump(x - 17, 134, 33, 38, d === 1 ? brass : ice);
      }
    } else if (d === 7) {
      line(x, 43, x, 179, 19);
      conduit(x - 3, 84, 95, ice);
      wire(x - 19, 100, x + 25, 95, 17, 40);
      poly(
        [
          [x, 68],
          [x + 19, 76],
          [x, 87],
        ],
        155,
      );
    } else if (j > 0 && j < 6) planter(x - 20, 174);
    if (j === 6) break;
    if (j % 2 === 1 && d === 0 && j === 3) {
      tree(x, 179, 47);
      lamp(x + 16, 142, 1);
    }
    if (j % 2 === 1 && d === 2 && j !== 1) {
      lamp(x, 109);
      lamp(x + 18, 139, 1);
      cable(x - 38, 70, x + 27, 67, 24, true);
    }
    let z = plans[d][j][2],
      h = j % 2 ? 43 : 35;
    cable(x - 18, h, u + 68, z - 33, 19, d === 0 || d === 2);
    cable(u + 175, z - 28, u + 248, 47, 13, d === 7 || d === 3);
    if (iCanopy(j)) {
      for (let t = 0; t < 3; t++) crown(u + 17 + t * 13, 82 + rand(27), 15, 14);
    }
  }
  function iCanopy(j) {
    return d === 5 || (d === 0 && j === 3) || (d === 2 && j === 1);
  }
  p.save('art/quay' + d + '.png', true);
}
for (let d = 0; d < 8; d++) {
  district(d);
  district(d, true);
}
verge.save('art/verge.png');
// Platform crossing. Warm lights and distinct silhouettes in all three cars.
function train() {
  const p = pen(282, 37, 94),
    { box, oval, line, panel, pick, print, dot } = p;
  for (let i = 0; i < 3; i++) {
    const x = i * 94;
    box(x + 4, 0, 86, 3, 49);
    box(x + 2, 2, 90, 5, 143);
    box(x + 2, 3, 90, 1, 210);
    box(x + 7, 1, 38, 1, 175);
    for (let j = 0; j < 2; j++) {
      const a = x + 19 + 54 * j;
      oval(a, 33, 6, 5, 19);
      oval(a, 33, 3, 3, 49);
      dot(a, 32, 175);
    }
    box(x + 1, 6, 92, 27, 19);
    box(x, 29, 94, 3, 30);
    box(x + 2, 6, 90, 23, 115);
    box(x + 2, 6, 90, 2, 206);
    box(x + 2, 20, 90, 8, 209);
    box(x + 2, 23, 90, 3, 155);
    box(x + 2, 28, 90, 1, 60);
    for (let j = 0; j < 5; j++) {
      const t = x + 5 + 17 * j,
        door = j === 1 || j === 4;
      if (door) panel(t - 1, 7, 17, 22, 30, 92, 160, 69);
      panel(t, 8, 14, 12, 19, 206, 60, 112);
      box(t + 2, 11, 10, 6, 246);
      if (!door) {
        oval(t + 6, 14, 3, 3, pick([49, 69, 25]));
        oval(t + 7, 18, 5, 2, 38);
      } else box(t + 6, 8, 2, 21, 30);
      line(t + 1, 13, t + 6, 9, 231);
      box(t + 2, 9, 10, 1, 160);
    }
    print(x + 47, 21, '0' + (i + 1), 40);
  }
  for (let x of [1, 277]) {
    box(x, 23, 4, 4, 225);
    box(x, 23, 3, 3, 253);
  }
  p.save('art/train.png');
}
train();
