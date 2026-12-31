// Keep offsets into the original text for jump-to-line. A final delimiter
// ends a row, while a second delimiter adds an empty row, just like the CLI.
export function indexList(text) {
  if (text.length > byteLimit || new TextEncoder().encode(text).length > byteLimit) return null
  const starts = []
  for (let i = text.startsWith('\uFEFF') ? 1 : 0; i < text.length;) {
    if (starts.length >= rowLimit) return null
    starts.push(i)
    const end = text.indexOf('\n', i)
    if (end === -1) break
    i = end + 1
  }
  return starts
}

export const rowLimit = 50000
export const byteLimit = 6 * 1024 * 1024

export function folderList(files) {
  if (!files.length || files.length > rowLimit) return null
  const rows = []
  let length = 0
  for (const file of files) {
    const path = file.webkitRelativePath
    const root = path?.indexOf('/')
    if (!root || root < 0 || /[\r\n]/.test(path) || root + 1 === path.length) return null
    const row = path.slice(root + 1)
    length += row.length + Number(rows.length > 0)
    if (length > byteLimit) return null
    rows.push(row)
  }
  // No media data is accessed. Sorting gives a reproducible order even if
  // two browsers enumerate a directory differently.
  const text = rows.sort().join('\n')
  return text.startsWith('\uFEFF') || !indexList(text) ? null : text
}

export function deliverySample(fixtures, name, makeExample) {
  if (name === 'catalogs') {
    const cosmos = makeExample(fixtures, 'cosmos', false).text
    const sintel = makeExample(fixtures, 'sintel', false).text
    return { expected: cosmos + '\n' + sintel, actual: sintel }
  }
  if (name === 'paths') {
    return {
      expected: 'Day2/Shot1.exr\nDay2/Shot2.exr\nDay10/Shot1.exr\n片头/Title.srt',
      actual: 'day10\\shot1.exr\nDay2\\Shot1.exr\n片头/title.srt\nDay2/Shot2.exr',
    }
  }
  return { expected: fixtures.expected, actual: fixtures.actual }
}

// Preserve the engine's ordering within each category. A blank line has
// no filename, but still belongs to one side and has a real line number.
export function findingsFor(report) {
  const categories = { missing: [], extra_copies: [], unexpected: [], blank: [] }
  const markers = { expected: new Map(), actual: new Map() }
  function push(kind, side, line, name) {
    categories[kind].push({ kind, side, line, name })
    markers[side].set(line, kind)
  }
  for (const kind of ['missing', 'extra_copies', 'unexpected']) {
    const side = kind === 'missing' ? 'expected' : 'actual'
    for (const row of report[kind]) push(kind, side, row.line, row.name)
  }
  for (const side of ['expected', 'actual']) {
    for (const line of report['blank_' + side + '_lines']) push('blank', side, line, '')
  }
  return { markers, filters: { all: Object.values(categories).flat(), ...categories } }
}
