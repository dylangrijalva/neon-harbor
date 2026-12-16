// Draw the individual shop roofs, including the top planes of vents and tanks.
// Edges run parallel on each axis. The eaves are measured against each sign.
// Rows are districts, columns are their six street addresses.
import { PNG } from 'pngjs';
import { writeFileSync } from 'node:fs';
import { swatches } from './palette.mjs';

const out = new PNG({ width: 1440, height: 8 * 128 });
const ink = new Map(swatches.map((c) => [c.slice(1), parseInt(c.slice(1), 16)]));
const roofs = [
  [
    [0, 0],
    [174, 68],
    [0, 0],
    [144, 57],
    [138, 66],
    [122, 93],
  ],
  [
    [158, 70],
    [136, 95],
    [162, 61],
    [96, 76],
    [172, 67],
    [120, 80],
  ],
  [
    [174, 63],
    [173, 72],
    [176, 76],
    [140, 54],
    [183, 58],
    [142, 60],
  ],
  [
    [152, 66],
    [172, 70],
    [174, 64],
    [0, 0],
    [138, 55],
    [130, 62],
  ],
  [
    [0, 0],
    [179, 60],
    [0, 0],
    [157, 46],
    [137, 71],
    [128, 84],
  ],
  [
    [177, 66],
    [114, 76],
    [0, 0],
    [159, 63],
    [128, 58],
    [0, 0],
  ],
  [
    [126, 69],
    [0, 0],
    [0, 0],
    [0, 0],
    [186, 61],
    [157, 42],
  ],
  [
    [152, 65],
    [189, 71],
    [0, 0],
    [172, 89],
    [156, 65],
    [0, 0],
  ],
];
const paints = [
  '2b2549 2d4463 335e6e 3a6f73 739891', // glazed teal
  '3f2b36 5e4b4d 774a45 b9624f c28952', // fired clay
  '1a113e 2d4463 4f5a70 5c6880 8ea4bc', // slate
  '2b2549 435058 65777b 7c817a a9b69c', // zinc
  '1d3738 2f4b35 436253 5d7869 909e7b', // moss
  '2b2549 3f2f53 4f4770 694f6a b08795', // plum
];
const schemes = [
  [1, 0, 0, 4, 0, 2],
  [1, 3, 1, 2, 3, 1],
  [0, 2, 5, 0, 3, 4],
  [1, 2, 0, 2, 4, 1],
  [4, 0, 0, 5, 3, 5],
  [4, 0, 4, 1, 0, 4],
  [2, 5, 0, 1, 4, 1],
  [0, 2, 3, 4, 3, 2],
];
for (let d = 0; d < 8; ++d)
  for (let k = 0; k < 6; k++) {
    const [w, y] = roofs[d][k];
    if (!w) continue; // Retain the painted clock tower, glass vaults and open arches.
    const type = schemes[d][k],
      tin = type === 3 || d === 1;
    const [dark, low, mid, high, sun] = paints[type].split(' ');
    const x = 120 - (w >> 1),
      end = x + w,
      h = 27 + 6 * ((k + 2 * d) % 3),
      top = y - h;
    function r(u, v, a, b, c, alpha = 255) {
      if (!ink.has(c)) throw Error(c);
      for (let j = Math.max(0, v); j < Math.min(v + b, 128); j++)
        for (let i = Math.max(0, u); i < Math.min(u + a, 240); i++)
          out.data.writeUInt32BE(ink.get(c) * 256 + alpha, 4 * ((d * 128 + j) * 1440 + k * 240 + i));
    }
    // Cast shadow under the fascia, then the folded edge and roof field.
    r(x + 4, y + 1, w - 8, 10, '1a113e', 72);
    r(x + 4, y + 1, w - 8, 4, '0c0e25', 107);
    r(x - 1, top, w + 2, h + 4, dark);
    r(x, top + 1, w, h - 1, low);
    if (tin) {
      for (let u = x + 2; u < end - 5; u += 8) {
        r(u, top + 1, 5, h - 2, mid);
        r(u, top + 1, 1, h - 3, high);
        r(u + 6, top + 1, 1, h - 2, dark);
        r(u + 1, y - 3, 1, 1, sun);
        if ((u - x) % 32 === 2) r(u + 2, y - 9, 2, 7, '866240');
      }
    } else {
      for (let j = top + 1; j < y - 4; j += 6)
        for (let u = x + 1; u < end - 7; u += 9) {
          const n = (u * 31 + j * 11 + d * 47 + k * 59) % 79;
          r(u, j, 8, 6, low);
          r(u + 1, j, 7, 4, n < 10 ? low : mid);
          r(u + 1, j + 3, 5, 1, n < 45 ? high : mid);
          r(u + 1, j + 5, 7, 1, dark);
          r(u + 7, j, 2, 4, high);
          r(u + 8, j + 1, 1, 2, n < 31 ? sun : high);
          if (n < 4) {
            r(u + 3, j + 2, 2, 1, low);
            r(u + 4, j + 3, 1, 2, low);
          }
        }
    }
    r(x - 2, top, w + 4, 3, dark);
    r(x - 1, top, w + 2, 1, sun);
    r(x, top + 1, w, 1, high);
    r(x - 2, y - 1, w + 4, 4, dark);
    r(x - 1, y - 1, w + 2, 1, high);
    for (let u = x + 4; u < end - 2; u += 17) {
      r(u, y, 4, 5, dark);
      r(u, y, 3, 2, '866240');
      r(u, y, 1, 1, 'e0b566');
    }
    for (let u of [x, end - 3]) {
      r(u - 1, top, 5, h, dark);
      r(u, top, 3, h, high);
      r(u, top, 1, h - 1, sun);
      r(u - 2, y - 3, 7, 6, dark);
      r(u - 1, y - 2, 5, 4, mid);
      r(u, y - 2, 3, 1, sun);
      r(u + 1, y, 1, 1, 'e0b566');
    }
    // Exhaust housing, horizontal slats, broad cool contact shadow.
    const vent = x + (k % 2 ? 16 : w - 45),
      v = y - 19;
    if (tin || (d + k) % 3 === 1) {
      r(vent - 6, v - 3, 35, 17, '1a113e', 126);
      r(vent, v - 8, 28, 19, dark);
      r(vent + 1, v - 7, 26, 8, '65777b');
      r(vent + 2, v - 7, 23, 1, 'c0baaa');
      r(vent + 1, v, 26, 10, '435058');
      r(vent + 1, v, 26, 1, '9a9ea1');
      for (let j = 2; j <= 7; j += 2) r(vent + 3, v + j, 16, 1, '1a113e');
      r(vent + 21, v + 3, 4, 4, dark);
      r(vent + 22, v + 4, 2, 1, 'f98765');
      r(vent + 19, v - 14, 5, 10, dark);
      r(vent + 20, v - 12, 2, 7, '7d746b');
      r(vent + 18, v - 15, 7, 3, dark);
      r(vent + 19, v - 15, 5, 1, 'c0baaa');
    }
    if (d === 5 || d === 0 || type === 4) {
      for (let i = 0; i < 32; i++) {
        const a = x + ((i * 17 + k * 31) % w),
          b = top + ((i * 11 + k * 3) % 10);
        r(a - 2, b + 2, 6, 3, '1d3738');
        r(a, b, 5, 4, '436253');
        r(a + 2, b, 4, 2, '798d58');
        if (i % 5 === 0) {
          r(a, b, 1, 13, '2f4b35');
          r(a - 1, b + 11, 3, 3, '50705b');
          r(a + 1, b + 10, 2, 2, 'a4b870');
        }
      }
    }
  }
writeFileSync(new URL('../art/roofs.png', import.meta.url), PNG.sync.write(out));
