// Movable street scenery. Atlas coordinates are local to the cell. Feet and
// wheel rims meet y=72. Six versions of each suspended span occupy the tail.
import { pen } from './mosaic.mjs';
const p = pen(1536, 1024, 86228),
  { place, box, panel, print, wire, oval, line, dot, pick, rand, fillPath: poly } = p;
const ink = 19,
  shadow = 7,
  bolt = 189,
  sun = 246;
const trim = [
  [25, 48, 78, 115, 181, 225],
  [25, 60, 69, 92, 134, 206],
  [27, 39, 57, 85, 156, 228],
  [19, 38, 63, 76, 116, 198],
  [14, 38, 44, 63, 89, 217],
  [22, 36, 64, 97, 135, 212],
  [19, 38, 43, 76, 121, 198],
  [30, 52, 72, 116, 175, 236],
];
function cell(n) {
  place((n % 16) * 96, Math.floor(n / 16) * 80, 96, 80);
}
function foot(x, y, w, b) {
  panel(x - 2, y + 1, w + 5, 4, b[0], b[1], b[3], b[0]);
  panel(x, y - 5, w + 1, 7, b[0], b[2], b[4], b[1]);
  box(x + 2, y - 4, 1, 5, b[3]);
}
function bench(d, b) {
  cell(d);
  const wood = d === 0 || d === 3 || d === 5,
    steel = d === 1 || d === 4;
  const plank = wood ? trim[1] : b;
  for (let x of [24, 67]) {
    foot(x, 69, 5, b);
    panel(x, 47, 6, 20, ink, b[2], b[4], b[0]);
    for (let j = 0; j <= 3; j++) line(x + j + 1, 61, x + j - 2, 70, j === 1 ? b[4] : b[1]);
  }
  for (let j = 0; j < 3; j++) {
    let t = 47 + 4 * j;
    panel(21, t, 55, 5, ink, plank[2], plank[4], plank[1]);
    for (let x of [23, 72]) dot(x, t + 2, bolt);
  }
  panel(18, 58, 61, 9, ink, plank[1], plank[3]);
  for (let j = 0; j < 3; j++) {
    box(20, 58 + j * 2, 57, 1, j === 0 ? plank[3] : plank[4]);
    box(20, 59 + j * 2, 57, 1, plank[2]);
  }
  for (let x of [19, 73]) {
    panel(x, 56, 5, 10, b[0], b[2], b[4]);
    panel(x - 1, 54, 7, 4, b[0], b[2], b[4]);
    dot(x + 2, 55, sun);
  }
  if (steel) for (let j = 0; j < 8; j++) line(29 + j * 5, 47, 31 + j * 5, 49, 206);
  if (d === 2 || d === 7) {
    box(25, 50, 45, 2, 211);
    box(26, 50, 5, 1, 244);
  }
  if (d === 6 || d === 3) {
    panel(24, 52, 13, 7, ink, 189, 232);
    box(26, 54, 9, 1, 60);
    box(27, 56, 3, 1, 60);
  }
  if (wood) {
    for (let j = 0; j < 9; j++) box(58 + rand(13), 46 + rand(12), 3, 1, pick([97, 136, 81]));
  }
}
function bulb(x, y, b, d) {
  let wide = d === 0 || d === 5,
    core = d === 4 || d === 7 ? 245 : d === 2 ? 244 : 246;
  if (wide) {
    oval(x, y, 9, 11, b[0]);
    oval(x, y - 1, 8, 9, 115);
    oval(x - 1, y - 1, 6, 9, 181);
    oval(x - 2, y - 2, 4, 7, 225);
    for (let j = -2; j <= 2; j++) wire(x - 7, y + 3 * j, x + 7, y + 3 * j, 2, 115);
    box(x - 2, y - 5, 2, 8, core);
  } else {
    panel(x - 6, y - 8, 13, 17, b[0], b[3], b[4], b[1]);
    box(x - 4, y - 6, 9, 12, d === 4 || d === 7 ? 193 : d === 2 ? 156 : 206);
    box(x - 3, y - 5, 6, 10, core);
    box(x + 1, y - 7, 1, 14, b[2]);
    box(x - 5, y + 2, 11, 1, b[2]);
    box(x - 8, y - 9, 17, 3, b[0]);
  }
  panel(x - 5, y + 7, 11, 5, b[0], b[2], b[4], b[1]);
  for (let i = 0; i < 5; i++) box(x - 8 + i, y - 8 - i, 17 - i * 2, 1, [b[0], b[1], b[3], b[4], b[0]][i]);
  box(x - 1, y - 15, 3, 3, b[0]);
  dot(x - 1, y - 15, bolt);
}
function pole(d, b) {
  cell(8 + d);
  panel(45, 19, 7, 50, b[0], b[1], b[3]);
  box(47, 25, 1, 36, b[4]);
  foot(43, 68, 10, b);
  for (let j of [31, 57, 62]) panel(43, j, 11, 5, b[0], b[2], b[4], b[1]);
  if (d === 6 || d === 3 || d === 1) {
    line(48, 43, 63, 29, b[0]);
    panel(46, 27, 21, 4, b[0], b[2], b[4]);
    panel(55, 33, 16, 18, ink, b[2], b[4], b[1]);
    print(63, 38, '' + (d + 1), 232);
  }
  if (d === 2 || d === 7) {
    panel(39, 22, 19, 13, b[0], b[2], 211);
    box(40, 30, 17, 2, 211);
  }
  bulb(48, 19, b, d);
}
function railing(d, b, varied) {
  cell(16 + d + varied * 8);
  const rope = d === 0 || d === 3 || d === 5;
  const y = rope ? 51 : 54;
  for (let i = 0; i < 96; i += 32) {
    if (rope) {
      for (let k = 0; k < 2; k++) {
        let t = y + 4 + k * 8;
        wire(i + 1, t, i + 33, t, 6, b[0]);
        wire(i + 1, t + 1, i + 33, t + 1, 6, 92);
        wire(i + 1, t + 2, i + 33, t + 2, 6, b[0]);
      }
    } else {
      for (let j = 0; j < 2; j++) {
        line(i + 3, y + 3 + j, i + 31, y + 17 + j, b[0]);
        line(i + 4, y + 16 + j, i + 30, y + 3 + j, b[0]);
      }
      if (d === 4 || d === 1) {
        panel(i, y + 8, 32, 11, b[0], b[1], b[3]);
        for (let k = 0; k < 4; k++) line(i + 7 * k + 1, y + 16, i + 7 * k + 6, y + 10, 92);
      }
    }
  }
  for (let x = 0; x <= 64; x += 32) {
    panel(x, y - 1, 6, 76 - y, shadow, b[1], b[3], b[0]);
    panel(x - 1, y - 1, 8, 5, shadow, b[2], b[4], b[1]);
    box(x + 1, y + 1, 2, 1, bolt);
    if (d === 5) {
      box(x + 2, y - 5, 2, 6, 36);
      dot(x + 3, y - 5, 187);
    }
  }
  if (!rope) {
    for (let y1 of [y + 3, y + 16]) {
      box(0, y1, 96, 4, b[0]);
      box(0, y1 + 1, 96, 1, b[3]);
      box(0, y1 + 2, 96, 1, b[1]);
    }
  }
  if (varied) {
    panel(15, y + 2, 19, 13, ink, b[1], b[4]);
    box(19, y + 5, 11, 2, 189);
    box(19, y + 9, 7, 1, 160);
    if (d === 3) {
      oval(68, 64, 10, 10, ink);
      oval(68, 64, 9, 9, 181);
      oval(68, 64, 5, 5, 19);
      for (let j of [-1, 1]) box(68 + j * 7 - 1, 62, 3, 5, 209);
    }
  }
}
function thicket(d, b, f) {
  cell(32 + d * 4 + f);
  if (d === 1 || d === 4) {
    for (let x of [27, 67]) {
      panel(x, 49, 8, 27, ink, b[2], b[3], b[1]);
      panel(x - 6, 46, 20, 10, b[0], b[2], b[4], b[1]);
    }
    for (let y of [47, 59]) panel(26, y, 49, 12, ink, b[2], b[3], b[1]);
    oval(48, 54, 14, 14, shadow);
    oval(48, 54, 13, 13, b[3]);
    oval(48, 54, 11, 11, b[0]);
    for (let j = 0; j < 6; j++) {
      let a = (j * Math.PI) / 3 + (f * Math.PI) / 12;
      for (let l = 0; l < 4; l++) {
        let u = 48 + Math.cos(a) * 10,
          v = 54 + Math.sin(a) * 10;
        line(48, 54, u + l - 2, v, l ? b[3] : b[4]);
      }
    }
    oval(48, 54, 3, 3, ink);
    oval(47, 53, 2, 2, b[4]);
    return;
  }
  // Bending reeds and hanging clusters. Keep the stem roots stationary.
  const colors = d === 5 || d === 0 ? [22, 36, 64, 81, 97, 135, 187] : [19, 38, 43, 63, 76, 95, 121];
  const sway = [0, 2, 1, -1][f];
  for (let i = 0; i < 32; i++) {
    let x = 11 + ((i * 57) % 74),
      y = 72 - ((i * 19) % 32),
      s = ((i * 71) % 19) - 9,
      u = x + s + sway;
    line(x, 79, u, y, colors[0]);
    line(x + 1, 79, u, y + 1, colors[2]);
    for (let j = 0; j < 4; j++) {
      let t = y + j * 3,
        v = u + Math.round((x - u) * j * 0.17),
        z = (i + j) % 2 === 0 ? 1 : -1;
      line(v, t, v + 6 * z, t - 3, colors[0]);
      line(v, t - 1, v + 5 * z, t - 4, colors[2 + (i % 3)]);
      line(v, t - 2, v + 4 * z, t - 4, colors[3 + (i % 3)]);
    }
    if (i % 6 === 0) {
      oval(u, y - 1, 3, 2, d === 3 ? 116 : d === 0 ? 156 : 183);
      dot(u - 2, y - 2, 232);
    }
  }
}
function cat(n) {
  cell(64 + n);
  const warm = n > 3,
    b = warm ? [25, 69, 134, 183, 242] : [19, 30, 38, 72, 175],
    f = n % 4,
    y = 62 + (f % 2);
  for (let j = 0; j < 3; j++)
    for (let i = 0; i < 3; i++) wire(32, y - 5 - f + j, 42, y + 1 + j, 4, i === 0 ? b[0] : b[2]);
  for (let i = 0; i < 2; i++) {
    let x = 42 + 11 * i,
      r = [-2, -1, 2, 1][(i * 2 + f) % 4];
    line(x, y, x - r, 71, b[0]);
    line(x, y, x + r, 71, b[1]);
    box(x + r - 1, 70, 4, 2, 209);
  }
  oval(48, y + 1, 10, 6, b[0]);
  oval(48, y, 9, 5, b[2]);
  oval(49, y + 3, 6, 2, b[4]);
  for (let i = 0; i < 3; i++) box(42 + i * 4, y - 4, 2, 3, b[1]);
  for (let x of [52, 59]) {
    poly(
      [
        [x - 1, y - 3],
        [x, y - 12],
        [x + 5, y - 6],
      ],
      b[0],
    );
    line(x + 1, y - 9, x + 3, y - 6, b[3]);
  }
  oval(57, y - 4, 7, 6, b[0]);
  oval(57, y - 4, 6, 5, b[2]);
  oval(59, y - 2, 4, 3, b[4]);
  box(55, y - 6, 2, 3, b[0]);
  box(60, y - 6, 2, 3, b[0]);
  dot(55, y - 6, 253);
  dot(60, y - 6, 253);
  dot(59, y - 3, 40);
  box(51, y + 1, 10, 2, warm ? 63 : 115);
  dot(57, y + 2, 225);
}
function bird(n) {
  cell(72 + n);
  const gull = n > 3,
    y = 65 + Math.min(n % 4, 2),
    w = gull ? 209 : 104;
  for (let x of [46, 50]) line(x, 66, x + ((n % 2) - 1), 71, 69);
  oval(47, 66, 7, 4, ink);
  oval(47, 65, 6, 4, w);
  line(38, 62, 47, 66, 38);
  line(39, 61, 48, 65, 63);
  oval(53, y - 4, 4, 4, 19);
  oval(53, y - 4, 3, 3, w);
  dot(54, y - 5, 19);
  box(56, y - 4, 4, 2, 183);
  if (n < 4) box(50, y - 2, 4, 2, 64);
  cell(80 + n);
  let elevation = [-8, -5, -2, 3, 7, 5, 1, -6][n];
  oval(48, 56, 7, 3, 19);
  oval(49, 55, 6, 2, 175);
  box(55, 54, 4, 1, 189);
  for (let s of [-1, 1]) {
    let a = 48 + s * 11,
      t = 55 + elevation;
    for (let j = 0; j < 4; j++) {
      line(48, 54 + j, a, t + j, j === 0 ? 231 : 72);
      line(a, t + j, a + s * 6, t + j + 2, j === 0 ? 175 : 38);
    }
  }
}
function cab(d, b) {
  cell(88 + d);
  const service = d === 1 || d === 4;
  for (let x of [24, 69]) {
    oval(x, 65, 9, 8, shadow);
    oval(x, 65, 7, 7, 19);
    oval(x, 65, 5, 5, 72);
    oval(x, 65, 3, 3, 30);
    dot(x - 1, 63, 175);
  }
  panel(7, 39, 78, 24, ink, b[2], b[4], b[0]);
  panel(10, 27, 55, 24, ink, b[1], b[3]);
  poly(
    [
      [64, 28],
      [77, 46],
      [63, 46],
    ],
    ink,
  );
  poly(
    [
      [64, 32],
      [73, 45],
      [64, 45],
    ],
    116,
  );
  for (let x of [14, 31, 48]) {
    panel(x, 31, 15, 14, ink, 63, 116, 38);
    if (x === 48) {
      oval(x + 8, 37, 4, 4, 40);
      oval(x + 9, 43, 5, 3, 19);
    }
    for (let j = 0; j < 3; j++) line(x + 1 + j, 38, x + 7 + j, 32, 145);
    box(x, 47, 14, 2, b[4]);
    box(x + 9, 52, 4, 2, 19);
  }
  panel(9, 25, 57, 6, ink, b[3], b[5], b[1]);
  panel(65, 45, 22, 13, ink, b[2], b[4], b[1]);
  for (let x of [12, 30, 47, 64]) box(x, 47, 1, 12, 19);
  if (service) {
    panel(7, 27, 39, 31, 25, 92, 160, 60);
    for (let j = 0; j < 4; j++) line(10 + j, 55, 39 + j, 30, 69);
    for (let j = 0; j < 4; j++) line(10 + j, 30, 39 + j, 55, 69);
    print(26, 39, '09', 209);
  } else {
    panel(26, 19, 22, 9, ink, 189, 232);
    print(37, 20, 'CAB', 40);
  }
  box(8, 59, 77, 2, b[4]);
  panel(79, 49, 9, 8, ink, 206, 246, 134);
  box(81, 51, 5, 4, sun);
  panel(4, 52, 7, 7, 19, 115, 181);
  panel(76, 59, 14, 6, 19, 72, 175, 38);
}
function marker(d, b, l) {
  cell(96 + d + 8 * l);
  let x = 48,
    y = 68;
  oval(x, y, 12, 6, b[0]);
  oval(x, y - 1, 10, 5, l ? 246 : b[4]);
  oval(x, y - 1, 9, 4, 30);
  for (let j = 0; j < 4; j++) {
    let a = (j * Math.PI) / 2;
    line(
      x + Math.cos(a) * 6,
      y - 1 + Math.sin(a) * 3,
      x + Math.cos(a + Math.PI / 2) * 6,
      y - 1 + Math.sin(a + Math.PI / 2) * 3,
      l ? 253 : 189,
    );
  }
  dot(x, y - 1, 246);
  if (l) {
    box(x + 5, y - 10, 1, 7, 246);
    box(x + 3, y - 7, 5, 1, 246);
  }
}
function span(d, b, f) {
  place(240 * f, 640 + d * 48, 240, 48);
  const drift = [0, 1, 3, 2, 0, -1][f],
    drop = [32, 29, 36, 26, 34, 32, 29, 34][d];
  for (let j = 0; j < 2; j++) wire(0, j * 5, 240, j * 5, drop, b[j]);
  for (let i = 0; i < 7; i++) {
    const a = 30 + i * 30,
      v = Math.round((a / 240) * (1 - a / 240) * 4 * drop),
      s = drift + Math.round(Math.sin(i + f) * 1.2);
    box(a, v, 2, 6, b[0]);
    dot(a, v + 2, b[4]);
    if (d === 4 || d === 1 || d === 6) {
      panel(a - 2, v + 4, 6, 6, 19, b[2], b[4], b[1]);
      dot(a, v + 7, 206);
      continue;
    }
    if ((d === 0 || d === 2) && i % 2 === 0) {
      line(a, v, a + s, v + 4, 19);
      oval(a + s, v + 8, 5, 6, 19);
      oval(a + s, v + 8, 4, 5, b[3]);
      box(a + s - 2, v + 6, 3, 5, 225);
      box(a + s - 2, v + 12, 5, 2, 25);
    } else {
      poly(
        [
          [a - 5, v + 4],
          [a + 6, v + 5],
          [a + s, v + 13],
        ],
        i % 2 ? 115 : b[3],
      );
      line(a - 4, v + 5, a + 3, v + 5, 209);
    }
  }
}
for (let d = 0; d < 8; d++) {
  const b = trim[d];
  bench(d, b);
  pole(d, b);
  cat(d);
  bird(d);
  cab(d, b);
  for (let h = 0; h < 2; h++) {
    railing(d, b, h);
    marker(d, b, h);
  }
  for (let f = 0; f < 4; f++) thicket(d, b, f);
  for (let f = 0; f < 6; f++) span(d, b, f);
}
p.save('art/props.png');
// Each loop uses its own stepped silhouette. The center of a cell, (12,16),
// is the attachment point. Weather motion and world placement stay in GML.
function atmosphere() {
  const atlas = pen(192, 288, 16203),
    { place, box, oval, line, wire, dot, panel } = atlas;
  for (let f = 0; f < 8; f++) {
    const step = [0, 1, 2, 1, 0, -1, -2, -1][f];
    place(24 * f, 0, 24, 32);
    // Coin with milled edge, hole and enamel index mark.
    const w = [6, 5, 3, 1, 1, 3, 5, 6][f];
    oval(13, 17, w + 1, 8, 19);
    oval(12, 16, w + 1, 8, 19);
    oval(13, 17, w, 7, 92);
    oval(12, 16, w, 7, 206);
    oval(12, 16, w - 1, 6, 134);
    oval(12, 15, w - 2, 5, 225);
    if (w > 3) {
      box(10, 14, 5, 5, 69);
      box(11, 15, 3, 3, 25);
      box(11, 19, 3, 1, 246);
    }
    line(12 - w, 16, 12 - w + 1, 13, 246);
    dot(12, 10, 253);
    if (f === 0 || f === 7) {
      box(15, 10, 5, 1, 253);
      box(17, 8, 1, 5, 253);
    }
    place(24 * f, 32, 24, 32);
    // Ribbed paper festival lantern.
    oval(12, 15, 6, 8, 25);
    oval(12, 15, 5, 7, f % 3 === 0 ? 134 : 115);
    oval(11, 14, 4, 6, f % 3 === 0 ? 225 : 181);
    oval(10, 13, 2, 4, 246);
    for (let j = -1; j <= 1; j++) wire(7, 14 + j * 3, 17, 14 + j * 3, 1, 115);
    panel(8, 6, 9, 4, 25, 69, 183);
    panel(8, 20, 9, 4, 25, 69, 183);
    line(12, 24, 12 + step, 29, 115);
    box(11 + step, 28, 3, 2, 206);
    place(24 * f, 64, 24, 32);
    // Falling leaves flip to show a shaded reverse.
    const y = 14 + step,
      h = [2, 1, 0, -1, -2, -1, 0, 1][f];
    line(8, y, 15, y + h, 74);
    line(9, y - 1, 14, y + h - 1, f > 3 ? 135 : 189);
    line(10, y - 2, 13, y + h - 2, f > 3 ? 187 : 225);
    dot(15, y + h, 160);
    place(24 * f, 96, 24, 32);
    // Rain in two depths with a broken tail, and separate expanding splash.
    const v = 3 + (f % 4);
    line(12, 16 - v, 11 - Math.floor(f / 4), 16, 175);
    box(11 - Math.floor(f / 4), 16, 1, 2, 239);
    if (f % 2) dot(13, 13 - v, 198);
    place(24 * f, 128, 24, 32);
    wire(12 - f, 16, 12 + f, 16, 1 + Math.round(f * 0.23), 175);
    if (f > 1) {
      box(11 - f, 15, 3, 1, 239);
      box(11 + f, 15, 3, 1, 239);
      dot(13 + f, 14, 116);
    }
    if (f < 5) {
      dot(12 - f, 15 - f, 245);
      dot(13 + f, 16 - f, 239);
    }
    place(24 * f, 160, 24, 32);
    // The vapor column breaks up before it disperses.
    const r = 1 + Math.floor(f * 0.5);
    oval(12, 16, r, r, 209);
    oval(11, 15, r - 1, r - 1, 247);
    oval(13 + step, 14, r - 1, r, 231);
    if (f > 3) {
      oval(11, 18, r - 2, r - 2, -1);
      dot(13 - f, 13, 209);
      dot(13 + f, 16, 231);
    }
    place(24 * f, 192, 24, 32);
    if (f < 3) {
      box(11, 16, 3, 1, 206);
      box(12, 15, 1, 3, 225);
    }
    dot(12, 16, f === 0 ? 253 : 246);
    if (f < 2) dot(10, 14, 189);

    // Snow in three depths. The last four cells turn a six-point crystal
    // edge-on. A blue lower edge keeps it legible against a bright sky.
    place(24 * f, 224, 24, 32);
    const ice = 236,
      pearl = 255,
      blue = 210,
      cyan = 239;
    if (f < 2) {
      dot(12, 16, f ? pearl : cyan);
      if (f) dot(13, 16, blue);
    } else if (f < 4) {
      box(11, 16, 3, 1, cyan);
      dot(12, 17, ice);
      dot(12, 16, pearl);
      dot(f === 2 ? 12 : 13, 15, pearl);
    } else {
      const tilt = [0, 1, 0, -1][f - 4];
      for (const side of [-1, 1]) {
        line(12, 16, 12 + side * tilt, 16 + 2 * side, side > 0 ? ice : pearl);
        if (f !== 6) {
          line(12, 16, 12 + 2 * side, 16 + side * tilt - 1, cyan);
          line(12, 16, 12 + 2 * side, 16 + side * tilt + 1, blue);
        }
      }
      box(11, 16, 3, 1, ice);
      dot(12, 16, pearl);
    }

    // Individual banks of snow, from thin windblown dust to a deep drift.
    // The attachment point lies on the ledge, just above the shadow.
    place(24 * f, 256, 24, 32);
    const ridge = [
      '01100100010',
      '1000111110010',
      '1122110001101',
      '011122210011111',
      '1122223312111000111',
      '1112222212223332111',
      '011222333322122211101',
      '1122233444322212332211',
    ][f];
    for (let col = 0; col < ridge.length; col++) {
      const height = Number(ridge[col]);
      if (!height) continue;
      const x = col + 12 - Math.floor(ridge.length / 2);
      dot(x, 17, blue);
      box(x, 17 - height, 1, height, ice);
      dot(x, 17 - height, (col + f) % 5 ? pearl : cyan);
    }
  }
  atlas.save('art/weather.png');
}
atmosphere();
