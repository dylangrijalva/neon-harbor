// Enforce readable blocks without ever changing a GML token or comment.
// Run from the project root with npm run format:gml or npm run lint:gml.
import { globSync, readFileSync, writeFileSync } from 'node:fs';
import { formatGml } from '@bscotch/gml-formatter';
import { parse, walk } from '@bscotch/gml-syntax';

function tokens(source) {
  return parse(source)
    .tokens.filter((t) => t.kind !== 'whitespace' && t.kind !== 'newline')
    .map((t) => [t.kind, source.slice(t.start, t.end)]);
}

function splitStatements(source) {
  const { ast, diagnostics } = parse(source);
  if (diagnostics.some((d) => d.severity === 'error')) {
    throw new Error(JSON.stringify(diagnostics.slice(0, 4)));
  }
  const breaks = new Set();
  function newLine(index) {
    if (index > 0 && !/\n[ \t]*$/.test(source.slice(Math.max(0, index - 100), index))) breaks.add(index);
  }
  walk(ast, (node) => {
    if (node.kind === 'Block' && node.body.length) {
      for (const statement of node.body) newLine(statement.start);
      newLine(node.end - 1);
    } else if (node.kind === 'Program') {
      for (const statement of node.body) newLine(statement.start);
    } else if (node.kind === 'SwitchCase') {
      for (const statement of node.consequent || []) newLine(statement.start);
    }
  });
  for (const index of [...breaks].sort((a, b) => b - a)) {
    source = source.slice(0, index) + '\n' + source.slice(index);
  }
  return source;
}

const write = process.argv.includes('--write');
const files = globSync('{objects,scripts}/*/*.gml').filter((f) => !f.startsWith('scripts/scr_city_data/'));
for (const file of files) {
  try {
    const original = readFileSync(file, 'utf8');
    const { text } = formatGml(splitStatements(original), {
      preset: 'standard',
      indentStyle: 'space',
      indentWidth: 4,
      semicolons: 'preserve',
      conditionParens: 'preserve',
    });
    if (text === original) continue;
    if (JSON.stringify(tokens(text)) !== JSON.stringify(tokens(original))) throw new Error('Token mismatch');
    if (write) writeFileSync(file, text);
    else {
      console.error('Needs formatting:', file);
      process.exitCode = 1;
    }
  } catch (e) {
    console.error(file, e.message);
    process.exitCode = 1;
  }
}
console.log('Checked', files.length, 'handwritten GML files');
