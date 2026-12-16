// Drawing tools for the 1:1 city grids. The pen works exclusively with
// swatch indices. No bitmap source, transformed geometry or antialiasing.
import { PNG } from 'pngjs';
import { writeFileSync } from 'node:fs';
import { swatches, closest } from './palette.mjs';
const colors = swatches.map((hex) => Buffer.from(hex.slice(1), 'hex'));
const faces = [
  '0e11111f111111',
  '1e11111e11111e',
  '0f10101010100f',
  '1e11111111111e',
  '1f10101e10101f',
  '1f10101e101010',
  '0f10101711110f',
  '1111111f111111',
  '0e04040404040e',
  '0702020212120c',
  '11121418141211',
  '1010101010101f',
  '111b1515111111',
  '11191513111111',
  '0e11111111110e',
  '1e11111e101010',
  '0e11111115120d',
  '1e11111e141211',
  '0f10100e01011e',
  '1f040404040404',
  '1111111111110e',
  '11111111110a04',
  '1111111515150a',
  '11110a040a1111',
  '11110a04040404',
  '1f01020408101f',
  '0e11131519110e',
  '040c040404040e',
  '0e11010204081f',
  '1e01010601011e',
  '02060a121f0202',
  '1f101e0101011e',
  '0e10101e11110e',
  '1f010204040404',
  '0e11110e11110e',
  '0e11110f01010e',
  '0000001f000000',
  '00000000000606',
].map((s) => Buffer.from(s, 'hex'));
const mixCache = new Map();
export function mix(a, b, t) {
  const f = Math.round(t * 24),
    id = f * 65536 + a * 256 + b;
  if (!mixCache.has(id))
    mixCache.set(id, closest(...colors[a].map((v, i) => Math.round(v + ((colors[b][i] - v) * f) / 24))));
  return mixCache.get(id);
}
export function pen(w, h, seed = 1) {
  const data = new Int16Array(w * h).fill(-1);
  let X = 0,
    Y = 0,
    clip = [0, 0, w, h];
  const place = (x = 0, y = 0, dw = w, dh = h) => {
    X = x;
    Y = y;
    clip = [0, 0, dw, dh];
  };
  const rand = (n) => {
    seed = (Math.imul(seed, 1664525) + 1013904223) | 0;
    return Math.floor(((seed >>> 0) * n) / 4294967296);
  };
  const pick = (items) => items[rand(items.length)];
  function dot(x, y, c) {
    x = Math.round(x);
    y = Math.round(y);
    if (
      x < clip[0] ||
      x >= clip[2] ||
      y < clip[1] ||
      y >= clip[3] ||
      x + X < 0 ||
      x + X >= w ||
      y + Y < 0 ||
      y + Y >= h
    )
      return;
    if (!Number.isInteger(c) || c > 255 || c < -1) throw Error('Bad ink at ' + x + ',' + y + ' ' + c);
    data[(y + Y) * w + x + X] = c;
  }
  const get = (x, y) => data[(Math.round(y) + Y) * w + Math.round(x) + X];
  function box(x, y, a, b, c) {
    let x0 = Math.max(0, Math.round(x)),
      x1 = Math.min(clip[2], Math.round(x + a)),
      y0 = Math.max(0, Math.round(y)),
      y1 = Math.min(clip[3], Math.round(y + b));
    if (x0 >= x1 || y0 >= y1) return;
    if (!Number.isInteger(c) || c > 255 || c < -1) throw Error('Bad ink at ' + x + ',' + y + ' ' + c);
    for (let j = y0; j < y1; j++) data.fill(c, (Y + j) * w + X + x0, (Y + j) * w + X + x1);
  }
  function line(x, y, u, v, c) {
    const n = Math.ceil(Math.max(Math.abs(x - u), Math.abs(y - v))) || 1;
    for (let k = 0; k <= n; k++) dot(x + ((u - x) * k) / n, y + ((v - y) * k) / n, c);
  }
  function oval(x, y, a, b, c) {
    if (a < 0 || b < 0) return;
    for (let j = -Math.floor(b); j <= b; j++) {
      const dx = Math.round(a * Math.sqrt(1 - (j * j) / (b * b || 1)));
      box(x - dx, y + j, dx * 2 + 1, 1, c);
    }
  }
  function wire(x, y, u, v, s, c) {
    for (let k = 0; k <= Math.abs(u - x); k++) {
      const r = k / Math.abs(u - x);
      dot(x + (u - x) * r, y + (v - y) * r + 4 * r * (1 - r) * s, c);
    }
  }
  function panel(x, y, a, b, border, fill, top, side) {
    box(x, y, a, b, border);
    box(x + 1, y + 1, a - 2, b - 2, fill);
    if (top != null) {
      box(x + 1, y + 1, a - 2, 1, top);
      box(x + 1, y + 1, 1, b - 2, top);
    }
    if (side != null) {
      box(x + a - 2, y + 2, 1, b - 3, side);
      box(x + 2, y + b - 2, a - 3, 1, side);
    }
  }
  function print(x, y, s, c, scale = 1) {
    const a = s.toUpperCase().split(''),
      skip = (z) => (z == ' ' ? 4 : 6);
    let start = x - Math.floor(((a.reduce((n, z) => n + skip(z), 0) - 1) * scale) / 2);
    for (const ch of a) {
      const bits = faces['ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-.'.indexOf(ch)];
      if (bits)
        for (let j = 0; j < 7; j++)
          for (let k = 0; k < 5; k++)
            if (bits[j] & (16 >> k)) box(start + k * scale, y + j * scale, scale, scale, c);
      start += skip(ch) * scale;
    }
  }
  function fillPath(pts, c) {
    const ys = pts.map((t) => t[1]);
    for (let y = Math.min(...ys); y <= Math.max(...ys); y++) {
      const edges = [];
      for (let i = 0; i < pts.length; i++) {
        const [x1, y1] = pts[i],
          [x2, y2] = pts[(i + 1) % pts.length];
        if ((y1 <= y && y2 > y) || (y2 <= y && y1 > y))
          edges.push(Math.round(x1 + ((x2 - x1) * (y - y1)) / (y2 - y1)));
      }
      edges.sort((a, b) => a - b);
      for (let i = 0; i + 1 < edges.length; i += 2) box(edges[i], y, edges[i + 1] - edges[i] + 1, 1, c);
    }
  }
  function save(file, opaque = false) {
    const png = new PNG({ width: w, height: h });
    for (let i = 0; i < data.length; i++) {
      if (data[i] < 0) {
        if (opaque) throw Error(file + ' open at ' + (i % w) + ',' + Math.floor(i / w));
        continue;
      }
      png.data.set(colors[data[i]], i * 4);
      png.data[4 * i + 3] = 255;
    }
    writeFileSync(file, PNG.sync.write(png));
  }
  return { dot, box, panel, print, pick, rand, wire, oval, line, get, fillPath, place, save };
}
