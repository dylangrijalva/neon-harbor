// Bake the palette into a 64³ color cube. A single nearest-neighbor lookup per
// pixel is enough on the GPU, even when rain, fog and animation overlap.
import { readFileSync, writeFileSync } from 'node:fs';
import { PNG } from 'pngjs';

export const swatches = readFileSync(new URL('../art/palette.hex', import.meta.url), 'utf8')
  .trim()
  .split(/\s+/);
if (
  swatches.length !== 256 ||
  new Set(swatches).size !== 256 ||
  swatches.some((color) => !/^#[a-f0-9]{6}$/.test(color))
) {
  throw new Error('Expected 256 distinct #rrggbb samples in art/palette.hex');
}
const colors = swatches.map((hex) => Buffer.from(hex.slice(1), 'hex'));

// Keep dark outlines distinct. Luminance and hue matter more than blue error.
export function closest(r, g, b) {
  let best = Infinity;
  let chosen = 0;
  for (let i = 0; i < colors.length; i++) {
    const dr = r - colors[i][0];
    const dg = g - colors[i][1];
    const db = b - colors[i][2];
    const dy = 0.3 * dr + 0.55 * dg + 0.15 * db;
    const cost = dr * dr * 0.64 + dg * dg + db * db * 0.42 + dy * dy * 1.25;
    if (cost < best) {
      best = cost;
      chosen = i;
    }
  }
  return chosen;
}

if (import.meta.main) {
  // Blue indexes one of 8 × 8 tiles. Red and green address a texel within it.
  const lut = new PNG({ width: 512, height: 512 });
  for (let b = 0; b < 64; b++) {
    for (let g = 0; g < 64; g++) {
      for (let r = 0; r < 64; r++) {
        const at = ((Math.floor(b / 8) * 64 + g) * 512 + (b % 8) * 64 + r) * 4;
        const index = closest((r * 255) / 63, (g * 255) / 63, (b * 255) / 63);
        lut.data.set(colors[index], at);
        lut.data[at + 3] = 255;
      }
    }
  }
  writeFileSync(new URL('../art/ink.png', import.meta.url), PNG.sync.write(lut));
}
