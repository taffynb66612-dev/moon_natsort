// Build only the public files. No package manager or remote assets required.
import { execFileSync } from 'node:child_process'
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'

process.chdir(fileURLToPath(new URL('../', import.meta.url)))
execFileSync('moon', ['build', 'cmd/web', '--target', 'js', '--release', '--deny-warn'], { stdio: 'inherit' })

const dest = '_build/site/'
mkdirSync(dest, { recursive: true })
for (const file of ['site.css', 'app.mjs', 'sort-worker.mjs', 'rabbit.svg', 'mark.svg']) {
  copyFileSync('web/' + file, dest + file)
}
copyFileSync('_build/js/release/build/cmd/web/web.js', dest + 'engine.mjs')
const version = readFileSync('moon.mod', 'utf8').match(/^version = "([\d.]+)"/m)[1]
const page = readFileSync('web/index.html', 'utf8').replaceAll('{{version}}', version)
const ids = new Set()
for (const [, id] of page.matchAll(/\sid="([^"]+)"/g)) {
  if (ids.has(id)) throw new Error('Duplicate HTML id: ' + id)
  ids.add(id)
}
for (const [, id] of readFileSync('web/app.mjs', 'utf8').matchAll(/\$\('([^']+)'\)/g)) {
  if (!ids.has(id)) throw new Error('Missing HTML id: ' + id)
}
writeFileSync(dest + 'index.html', page)
const samples = {}
for (const id of ['images', 'chapters', 'assets', 'logs', 'versions']) {
  const path = (['images', 'chapters'].includes(id) ? 'web/' : 'examples/') + id + '.txt'
  const text = readFileSync(path, 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, '')
  samples[id] = { path, text }
}
writeFileSync(dest + 'samples.mjs', 'export default ' + JSON.stringify(samples, null, 2) + '\n')
// The audit tool is also a downloadable, network-independent HTML file.
// Use precisely the ESM build used by the existing playground.
function embed(mime, path) {
  return 'data:' + mime + ';base64,' + readFileSync(path).toString('base64')
}
const engine = embed('text/javascript', dest + 'engine.mjs')
const fixtures = {
  frames: readFileSync('examples/frames.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  catalogs: JSON.parse(readFileSync('verification/numbered/catalogs.json', 'utf8')),
}
const fragments = {
  logo: embed('image/svg+xml', 'web/mark.svg'),
  styles: readFileSync('web/sequence.css', 'utf8'),
  fixtures: JSON.stringify(fixtures).replaceAll('<', '\\u003c'),
  worker: readFileSync('web/sequence-worker.mjs', 'utf8').replace("'./engine.mjs'", "'" + engine + "'"),
  application: ['web/sequence-examples.mjs', 'web/sequence.mjs']
    .map(path => readFileSync(path, 'utf8')).join('\n'),
}
for (const value of Object.values(fragments)) {
  if (/<\/(?:script|style)/i.test(value)) throw new Error('Unexpected closing tag in embedded source')
}
const sequence = readFileSync('web/sequence.html', 'utf8')
  .replace(/\{\{(\w+)\}\}/g, (_, key) => {
    if (!Object.hasOwn(fragments, key)) throw new Error('Unknown fragment ' + key)
    return fragments[key]
  })
const sequenceIds = [...sequence.matchAll(/\sid="([^"]+)"/g)].map(match => match[1])
if (sequenceIds.length !== new Set(sequenceIds).size) throw new Error('Duplicate sequence element ID')
for (const [, id] of fragments.application.matchAll(/\$\('([^']+)'\)/g)) {
  if (!sequenceIds.includes(id)) throw new Error('Missing sequence element ' + id)
}
writeFileSync(dest + 'sequence.html', sequence)
console.log('Ready: ' + dest)
