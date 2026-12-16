// Original street tiles. Square stones project to 13 × 9. Joint runs align
// across all three blocks. Wetness exposes the reflected shop beneath the tiles.
import { writeFileSync } from 'node:fs';
import { PNG } from 'pngjs';
import { swatches } from './palette.mjs';
const atlas = new PNG({ width: 480, height: 8 * 146 });
const colors = new Map(swatches.map((s) => [s.slice(1), parseInt(s.slice(1), 16)]));
const ramps = [
  '3f2f53 5e4b4d 776066 7d746b a68075', // market terracotta
  '2b2549 435058 615e4f 7d746b 91725d', // foundry plates
  '2d4463 4f5a70 5c6880 65777b 8ea4bc', // porcelain
  '3f2f53 50413c 5e4b4d 776066 91725d', // quay boards
  '1d3738 2d4463 335e6e 435058 3a6f73', // damp basalt
  '2f4b35 436253 50705b 6c765b 909e7b', // mossy flagstones
  '2b2549 4f5a70 5c6880 65777b 928690', // station blue slate
  '3f2f53 4f5a70 65777b 7c817a 9a9ea1', // high line
];
for (let d = 0; d < 8; d++) {
  const [deep, shade, base, light, rim] = ramps[d].split(' ');
  function rect(x, y, w, h, c, a = 255) {
    const rgb = colors.get(c);
    if (rgb === undefined) throw Error(c);
    for (let v = Math.max(0, y); v < Math.min(146, y + h); v++)
      for (let u = Math.max(0, x); u < Math.min(480, x + w); u++)
        atlas.data.writeUInt32BE(rgb * 256 + a, 4 * ((d * 146 + v) * 480 + u));
  }
  const wood = d === 3,
    iron = d === 1 || d === 7;
  for (let row = 0; row < 14; row++) {
    const y = 23 + row * 9,
      width = wood ? 80 : iron ? 48 : d === 2 ? 13 : 26;
    for (let x = -(row % 2) * Math.floor(width / 2); x < 480; x += width) {
      const n = Math.abs((x + 387) * 193 + row * 421 + d * 457) % 109;
      rect(x, y, width, 9, n % 6 === 0 ? light : n % 5 === 0 ? shade : base, 215);
      rect(x, y, width, 1, shade, 201);
      rect(x, y, 1, 9, shade, 178);
      rect(x + 1, y + 1, 3 + (n % 7), 1, light, 210);
      if (wood) {
        rect(x + 2, y + 3, 31 + (n % 46), 1, shade, 157);
        rect(x + (n % 20), y + 7, 19 + (n % 13), 1, light, 184);
        rect(x + 4, y + 5, 1, 1, deep);
      } else if (iron) {
        for (const u of [x + 2, x + width - 3]) {
          rect(u, y + 3, 2, 2, shade);
          rect(u, y + 3, 1, 1, rim);
        }
      } else if (n % 15 === 0) {
        rect(x + 4, y + 4, 3, 1, shade);
        rect(x + 6, y + 5, 2, 1, shade);
        rect(x + 7, y + 6, 1, 3, shade);
        rect(x + 8, y + 6, 1, 1, light);
      }
      if (n % 4 === 0) rect(x + 2 + (n % 7), y + 6, 2, 1, light, 194);
    }
  }
  // Raised pavement, curb stones, two clipped brass drain covers.
  for (let x = 0; x < 480; x += 24) {
    rect(x, 16, 24, 7, shade);
    rect(x + 1, 16, 23, 3, light);
    rect(x + 1, 16, 18, 1, rim);
    rect(x, 22, 24, 2, deep);
    rect(x, 24, 24, 2, shade, 173);
    if (x % 120 === 0) rect(x + 6, 19, 5, 1, base);
  }
  for (const x of [29, 428]) {
    rect(x, 26, 23, 8, shade);
    rect(x + 1, 26, 21, 7, deep);
    for (let i = 0; i < 7; i++) rect(x + 2 + 3 * i, 27, 1, 5, base);
    rect(x, 34, 23, 1, light);
  }
  // Recessed sill shadows stop on either side of a brass threshold.
  for (const x of [120, 360]) {
    for (let j = 0; j < 6; j++) {
      rect(x - 120, j, 98, 1, deep, 190 - j * 29);
      rect(x + 22, j, 98, 1, deep, 190 - j * 29);
    }
    rect(x - 21, 0, 42, 6, deep, 194);
    rect(x - 20, 0, 40, 4, base);
    rect(x - 19, 3, 38, 1, 'c4a672');
    rect(x - 14, 1, 28, 1, shade);
    for (let j = 0; j < 3; j++) rect(x - 2 + j, 8 - j, 5 - 2 * j, 1, 'e0b566');
  }
  if (d === 5 || d === 0)
    for (let i = 0; i < 21; i++) {
      const x = (i * 113 + 9) % 480,
        y = 25 + ((i * 47) % 89);
      rect(x, y, 4, 2, shade);
      rect(x + 1, y - 1, 3, 2, d === 5 ? '798d58' : 'bb6b50');
      rect(x + 3, y - 2, 2, 1, d === 5 ? 'a4b870' : 'e0b566');
    }
}
writeFileSync(new URL('../art/paving.png', import.meta.url), PNG.sync.write(atlas));
