// GameMaker permits trailing commas and can save a repainted layer as runs.
import { readFileSync } from 'node:fs';
export const readResource = (path) => JSON.parse(readFileSync(path, 'utf8').replace(/,(?=\s*[}\]])/g, ''));

export function tileCells(tiles) {
  if (tiles.TileSerialiseData) return tiles.TileSerialiseData;
  const runs = tiles.TileCompressedData;
  const cells = [];
  for (let i = 0; i < runs.length;) {
    const length = runs[i++];
    if (length < 0) cells.push(...Array(-length).fill(runs[i++]));
    else {
      cells.push(...runs.slice(i, i + length));
      i += length;
    }
  }
  return cells;
}
