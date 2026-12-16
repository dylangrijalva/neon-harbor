// Compile oversampled original paintings into 1:1 scenery. The native sheets
// are the editable game masters. Run this only when importing new paintings:
// node tools/scenery.mjs <incoming directory> <output directory>
import { PNG } from 'pngjs';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, resolve } from 'node:path';

const [, , input, output] = process.argv;
if (!input || !output || resolve(input) === resolve(output))
  throw new Error('Supply separate source and destination directories');
mkdirSync(output, { recursive: true });
const cube = PNG.sync.read(readFileSync(new URL('../art/ink.png', import.meta.url)));
const cell = (v) => Math.max(0, Math.min(63, Math.round((v * 63) / 255)));
const sill = [
  333, 332, 334, 334, 329, 330, 329, 329, 332, 332, 332, 332, 334, 334, 324, 328, 333, 333, 333, 333, 332,
  332, 332,
];

// Measured doorway centers in each painting, with the standalone hub last.
// Keep the 80-pixel door bays at their authored width. Allocate the remaining
// frontage to the intervening shop windows before sampling to the game grid.
const doors = [
  [102, 358],
  [98, 357],
  [110, 350],
  [100, 350],
  [91, 385],
  [97, 398],
  [96, 386],
  [98, 386],
  [90, 360],
  [88, 392],
  [89, 361],
  [87, 390],
  [104, 347],
  [106, 356],
  [134, 380],
  [118, 355],
  [104, 392],
  [103, 376],
  [105, 389],
  [104, 385],
  [97, 378],
  [140, 376],
  [74, 360],
  [126, 364],
];
const bay = [0, 80, 160, 320, 400, 480];
function frontage(index) {
  const [a, b] = doors[index];
  const marks = [0, a - 40, a + 40, b - 40, b + 40, 480];
  return Array.from({ length: 481 }, (_, x) => {
    const i = bay.findIndex((end) => end > x);
    return i < 0
      ? 480
      : marks[i - 1] + ((marks[i] - marks[i - 1]) * (x - bay[i - 1])) / (bay[i] - bay[i - 1]);
  });
}

// Integrate the area of each destination pixel once. A clipped local mean
// unifies small speckles while preserving dark outlines and warm lamps.
function paint(src, out, x0, y0, w, h, left, top, width, height, ground = false, columns = null) {
  const field = new Float32Array(width * height * 3);
  const step = w / width,
    dy = h / height;
  for (let y = 0; y < height; ++y)
    for (let x = 0; x < width; ++x) {
      const dx = columns ? (columns[x + 1] - columns[x]) * step : step;
      const u = x0 + (columns ? columns[x] : x) * step,
        v = y0 + y * dy,
        p = (y * width + x) * 3;
      for (let j = Math.floor(v); j < Math.ceil(v + dy); ++j) {
        const wy = Math.min(v + dy, j + 1) - Math.max(j, v);
        for (let i = Math.floor(u); i < Math.ceil(u + dx); ++i) {
          const area = (wy * (Math.min(u + dx, i + 1) - Math.max(i, u))) / (dx * dy);
          if (area < 1e-8) continue;
          const q = (j * src.width + i) * 4;
          for (let c = 0; c < 3; ++c) field[p + c] += src.data[q + c] * area;
        }
      }
    }
  const limit = ground ? 52 : 38;
  const radius = ground ? 2 : 1;
  for (let y = 0; y < height; ++y)
    for (let x = 0; x < width; ++x) {
      const p = (y * width + x) * 3;
      const rgb = [0, 0, 0];
      let total = 0;
      for (let j = Math.max(0, y - radius); j <= Math.min(height - 1, y + radius); ++j) {
        for (let i = Math.max(0, x - radius); i <= Math.min(width - 1, x + radius); ++i) {
          const q = (j * width + i) * 3;
          const dl =
            0.3 * (field[p] - field[q]) +
            0.55 * (field[p + 1] - field[q + 1]) +
            0.15 * (field[p + 2] - field[q + 2]);
          const weight = 1 / (1 + (dl / limit) ** 2);
          total += weight;
          for (let c = 0; c < 3; ++c) rgb[c] += weight * field[q + c];
        }
      }
      for (let c = 0; c < 3; ++c) rgb[c] = 0.24 * field[p + c] + (0.76 * rgb[c]) / total;
      const l = 0.3 * rgb[0] + 0.55 * rgb[1] + 0.15 * rgb[2];
      const sat = ground ? 0.7 : 0.86;
      const mid = ground ? l * 0.69 + 26 : l * 0.89 + 12;
      const r = cell(mid + (rgb[0] - l) * sat),
        g = cell(mid + (rgb[1] - l) * sat),
        b = cell(mid + (rgb[2] - l) * sat);
      const index = (((b >> 3) * 64 + g) * 512 + (b % 8) * 64 + r) * 4;
      const dest = ((top + y) * out.width + left + x) * 4;
      out.data.writeUInt32LE(cube.data.readUInt32LE(index), dest);
    }
}
for (let sheet = -1; sheet < 13; ++sheet) {
  const name = sheet < 0 ? 'block61.png' : 'sheet' + String.fromCharCode(97 + sheet) + '.png';
  const src = PNG.sync.read(readFileSync(join(input, name)));
  const across = sheet < 0 ? 1 : 2,
    height = sheet < 6 ? 320 : 270;
  if (src.width < 1600 || src.height < 900) throw new Error(name + ' requires an oversampled painting');
  const w = Math.floor(src.width / across),
    h = Math.floor(src.height / across);
  const out = new PNG({ width: 480 * across, height: height * across });
  for (let i = 0; i < across * across; i++) {
    const x = i % 2,
      y = i >> 1,
      u = x * w + 2,
      v = y * h + 2;
    if (sheet >= 6) {
      paint(src, out, u, v, w - 4, h - 4, x * 480, y * 270, 480, 270);
    } else if (sheet === 5 && i === 3) {
      // The fourth panel is the passing train, seen only through station windows.
      paint(src, out, 838, 558, 832, 228, 480, 320, 282, 37);
    } else {
      const wall = sheet < 0 ? 557 : sill[sheet * 4 + i] - 2;
      const columns = frontage(sheet < 0 ? 23 : sheet * 4 + i);
      paint(src, out, u, v, w - 4, wall, x * 480, y * 320, 480, 174, false, columns);
      paint(src, out, u, v + wall, w - 4, h - 4 - wall, x * 480, y * 320 + 174, 480, 146, true, columns);
    }
  }
  writeFileSync(join(output, name), PNG.sync.write(out));
}
