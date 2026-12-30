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
console.log('Ready: ' + dest)
