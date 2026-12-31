// Shared by the standalone page and its build-time tests.
export function example(fixtures, name, defects) {
  if (name === 'frames') {
    const all = Array.from({ length: 8 }, (_, i) => 'shot02/frame' + String(i + 1).padStart(4, '0') + '.exr')
    return { text: defects ? fixtures.frames : all.join('\n'), first: '1', last: '8' }
  }
  const data = fixtures.catalogs.find(item => item.name === name)
  const paths = Array.from({ length: data.count }, (_, i) =>
    data.directory + data.stem + String(data.first + i).padStart(data.width, '0') + data.extension)
  if (defects) {
    paths.splice(82, 3)
    paths.shift()
    paths.pop()
    paths.push(paths[2], 'README.txt')
  }
  return { text: paths.join('\n'), first: String(data.first), last: String(data.first + data.count - 1) }
}
