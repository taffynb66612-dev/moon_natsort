// Build only the public files. No package manager or remote assets required.
import { execFileSync } from 'node:child_process'
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { records } from './benchmark-data.mjs'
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
// Bundle the notices that accompany this installation of MoonBit core.
const core = join(process.env.MOON_HOME || join(homedir(), '.moon'), 'lib', 'core')
const notices = [readFileSync('LICENSE', 'utf8'), 'MoonBit core and runtime',
  ...['LICENSE', 'NOTICE'].map(file => readFileSync(join(core, file), 'utf8'))].join('\n\n')
writeFileSync(dest + 'licenses.txt', notices)

function embed(mime, bytes) {
  return 'data:' + mime + ';base64,' + bytes.toString('base64')
}

function standalone(name, fixtures, engine, entry, scripts) {
  const read = path => readFileSync('web/' + path, 'utf8')
  const fragments = {
    logo: embed('image/svg+xml', readFileSync('web/mark.svg')),
    styles: read(name + '.css'),
    fixtures: JSON.stringify(fixtures).replaceAll('<', '\\u003c'),
    licenses: notices.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;'),
    worker: read(name + '-worker.mjs').replace("'" + entry + "'", "'" + embed('text/javascript', engine) + "'"),
    application: scripts.map(read).join('\n'),
  }
  for (const value of Object.values(fragments)) {
    if (/<\/(?:script|style)/i.test(value)) throw new Error('Unexpected closing tag in embedded source')
  }
  const html = read(name + '.html').replace(/\{\{(\w+)\}\}/g, (_, key) => {
    if (!Object.hasOwn(fragments, key)) throw new Error('Unknown fragment ' + key)
    return fragments[key]
  })
  const ids = [...html.matchAll(/\sid="([^"]+)"/g)].map(match => match[1])
  if (ids.length !== new Set(ids).size) throw new Error('Duplicate element ID in ' + name)
  for (const [, id] of fragments.application.matchAll(/\$\('([^']+)'\)/g)) {
    if (!ids.includes(id)) throw new Error('Missing element in ' + name + ' ' + id)
  }
  writeFileSync(dest + name + '.html', html)
}

standalone('sequence', {
  frames: readFileSync('examples/frames.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  catalogs: JSON.parse(readFileSync('verification/numbered/catalogs.json', 'utf8')),
}, readFileSync(dest + 'engine.mjs'), './engine.mjs', ['sequence-examples.mjs', 'sequence.mjs'])

standalone('delivery', {
  expected: readFileSync('examples/expected-delivery.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  actual: readFileSync('examples/received.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  catalogs: JSON.parse(readFileSync('verification/numbered/catalogs.json', 'utf8')),
}, readFileSync(dest + 'engine.mjs'), './engine.mjs',
['sequence-examples.mjs', 'delivery-data.mjs', 'delivery-panes.mjs', 'delivery-messages.mjs', 'delivery.mjs'])

execFileSync('moon', ['build', 'cmd/speed', '--target', 'js', '--release', '--deny-warn'], { stdio: 'inherit' })
const speed = readFileSync('_build/js/release/build/cmd/speed/speed.js')
standalone('benchmark', records(speed), speed, './speed.mjs', ['benchmark-logic.mjs', 'benchmark.mjs'])
console.log('Ready: ' + dest)
