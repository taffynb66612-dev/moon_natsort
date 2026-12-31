// Run against the actual ESM artifact copied into the Pages site.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const entry = process.argv[2] ?? '_build/site/engine.mjs';
const engine = pathToFileURL(entry);
const { sortLines, compareLines } = await import(engine.href);
const { default: samples } = await import(new URL('samples.mjs', engine).href);
const plain = 0, path = 1, basename = 2;

// The CLI fixtures end with a line terminator. Do not trim data or blank rows.
function fixture(name) {
  return readFileSync(new URL(`../examples/${name}.txt`, import.meta.url), 'utf8')
    .replaceAll('\r\n', '\n').replace(/\n$/, '');
}

for (const [input, output, mode, ignoreCase, unique] of [
  ['assets', 'path', path, false, false],
  ['assets', 'basename', basename, false, false],
  ['versions', 'versions', plain, false, false],
  ['logs', 'logs', plain, true, true],
]) {
  assert.equal(samples[input].path, `examples/${input}.txt`);
  assert.equal(samples[input].text, fixture(input));
  const actual = sortLines(samples[input].text, mode, ignoreCase, false, unique, false);
  assert.equal(actual, fixture(`expected/${output}`), output);
}

assert.equal(sortLines(samples.images.text, plain, false, false, false, false),
  ['1', '2', '02', '3', '10', '11', '20', '100'].map(n => `photo_${n}.jpg`).join('\n'));
assert.equal(sortLines(samples.chapters.text, plain, false, false, false, false),
  ['1', '2', '02', '3', '10', '11', '12', '20'].map(n => `第${n}章`).join('\n'));

// Natural numeric comparison, UTF-16 lexical baseline, and exact large numbers.
assert.equal(compareLines('file2', 'file10', plain, false, false, false), -1);
assert.equal(compareLines('file2', 'file10', plain, false, false, true), 1);
assert.equal(compareLines('a9', 'a09', plain, false, true, false), 1);
assert.equal(compareLines('file' + '9'.repeat(4096), 'file1' + '0'.repeat(4096),
  plain, false, false, false), -1);
assert.equal(sortLines('第10章\n第2章\n第02章', plain, false, false, false, false),
  '第2章\n第02章\n第10章');
assert.equal(sortLines('😀\n\uE000\nA2\na10', plain, true, false, false, true),
  'a10\nA2\n😀\n\uE000');

// Direction must never reverse ties. Unique keeps the original first spelling.
const paths = 'z/X2\na\\x2\nb/x10\nc/x02';
assert.equal(sortLines(paths, basename, true, true, false, false),
  'b/x10\nc/x02\nz/X2\na\\x2');
assert.equal(sortLines(paths, basename, true, true, true, false), 'b/x10\nc/x02\nz/X2');
assert.equal(sortLines(paths, basename, true, true, true, true),
  'z/X2\nc/x02\nb/x10\na\\x2');
assert.equal(compareLines('ep2/X2', 'EP2\\x2', path, true, false, false), 0);
assert.equal(compareLines('ep2/X2', 'EP2\\x2', path, true, false, true), -1);
assert.equal(compareLines('a/', 'b/', basename, false, false, false), 0);
assert.equal(sortLines('a2\nA2\na10', plain, true, false, true, true), 'a10\na2');

// These strings are data, including the leading, internal and trailing blanks.
assert.equal(sortLines('', plain, false, false, false, false), '');
assert.equal(sortLines('\na2\n\n <b> \na10\n', plain, false, false, false, false),
  '\n\n\n <b> \na2\na10');
assert.equal(sortLines('\nA\na\n', plain, true, true, true, false), 'A\n');

// Numeric order is independent of the implementation and the folder ID
// disappears entirely when sorting by basename.
const ids = Array.from({ length: 1024 }, (_, i) => i);
const frames = ids.map(i => `show17/shot02/帧${i}.exr`);
const permuted = ids.map(i => frames[(i * 37 + 7) % ids.length]);
for (const mode of [plain, path]) {
  assert.equal(sortLines(permuted.join('\n'), mode, false, false, false, false),
    frames.join('\n'));
  assert.equal(sortLines([...permuted, ...permuted].join('\n'), mode, true, true, true, false),
    frames.slice().reverse().join('\n'));
}
const dirs = ids.map(i => `episode${1024-i}/f2.exr`);
assert.equal(sortLines(dirs.join('\n'), basename, false, false, false, false), dirs.join('\n'));
assert.equal(sortLines(dirs.join('\n'), basename, false, false, true, false), dirs[0]);
console.log('Browser engine passed presets, CLI fixtures, numbered batches and edge cases.');
