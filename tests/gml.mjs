// Run the small, JavaScript-compatible subset used by these logic tests.
// Rendering and GameMaker-specific APIs still run in the native gallery.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { Script } from 'node:vm';

export function source(name, functions) {
  const path = `../scripts/scr_${name}/scr_${name}.gml`;
  const gml = readFileSync(new URL(path, import.meta.url), 'utf8');
  const code = !functions
    ? gml
    : functions
        .map((fn) => {
          const match = gml.match(new RegExp(`^function nh_${fn}\\([^]*?^}`, 'm'));
          assert.ok(match, `Missing nh_${fn} in ${path}`);
          return match[0];
        })
        .join('\n');
  return new Script(
    code
      .replace(/(\([^()]+\)|\w+) div (\w+)/g, 'Math.trunc($1/$2)')
      .replace(/\bmod\b/g, '%')
      .replace(/#([\da-f]{6})/gi, '0x$1'),
    { filename: path },
  );
}
