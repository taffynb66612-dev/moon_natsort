// Build only the public files. No package manager or remote assets required.
import { createHash } from 'node:crypto'
import { gunzipSync } from 'node:zlib'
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
const rustDir = 'verification/rust_ui/'
const rustNames = readFileSync(rustDir + 'paths.txt.gz')
const rustSource = JSON.parse(readFileSync(rustDir + 'source.json', 'utf8'))
const plainNames = gunzipSync(rustNames, { maxOutputLength: 2 * 1024 * 1024 })
if (plainNames.length !== rustSource.bytes ||
    createHash('sha256').update(plainNames).digest('hex') !== rustSource.sha256) {
  throw new Error('Invalid Rust path fixture')
}
const rustNotices = [
  'Filename sample only, rust-lang/rust tests/ui, MIT',
  'https://github.com/rust-lang/rust/tree/' + rustSource.revision + '/tests/ui',
  ...['LICENSE-MIT', 'COPYRIGHT'].map(file => readFileSync(rustDir + file, 'utf8')),
].join('\n\n')
const deliveryNotices = notices + '\n\n' + rustNotices
writeFileSync(dest + 'licenses.txt', deliveryNotices)

function embed(mime, bytes) {
  return 'data:' + mime + ';base64,' + bytes.toString('base64')
}

function standalone(name, fixtures, engine, entry, scripts) {
  const read = path => readFileSync('web/' + path, 'utf8')
  const fragments = {
    logo: embed('image/svg+xml', readFileSync('web/mark.svg')),
    styles: read(name + '.css'),
    fixtures: JSON.stringify(fixtures).replaceAll('<', '\\u003c'),
    licenses: (name === 'delivery' ? deliveryNotices : notices).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;'),
    worker: read(name + '-worker.mjs').replace("'" + entry + "'", "'" + embed('text/javascript', engine) + "'"),
    application: ['tool-links.mjs', ...scripts].map(read).join('\n'),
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

execFileSync(process.platform === 'win32' ? 'python' : 'python3',
  ['-B', 'scripts/package-trial.py'], { stdio: 'inherit' })
standalone('trial', {
  cases: JSON.parse(readFileSync('web/trial-cases.json', 'utf8')),
  kit: readFileSync(dest + 'moon_natsort-trial.zip').toString('base64'),
}, readFileSync(dest + 'engine.mjs'), './engine.mjs', ['trial-copy.mjs', 'trial-logic.mjs', 'trial.mjs'])

standalone('sequence', {
  frames: readFileSync('examples/frames.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  catalogs: JSON.parse(readFileSync('verification/numbered/catalogs.json', 'utf8')),
}, readFileSync(dest + 'engine.mjs'), './engine.mjs', ['sequence-examples.mjs', 'sequence.mjs'])

standalone('delivery', {
  rust: rustNames.toString('base64'),
  expected: readFileSync('examples/expected-delivery.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  actual: readFileSync('examples/received.txt', 'utf8').replaceAll('\r\n', '\n').replace(/\n$/, ''),
  catalogs: JSON.parse(readFileSync('verification/numbered/catalogs.json', 'utf8')),
}, readFileSync(dest + 'engine.mjs'), './engine.mjs',
  ['sequence-examples.mjs', 'delivery-data.mjs', 'delivery-panes.mjs', 'delivery-messages.mjs', 'delivery.mjs'])

execFileSync('moon', ['build', 'cmd/speed', '--target', 'js', '--release', '--deny-warn'], { stdio: 'inherit' })
const speed = readFileSync('_build/js/release/build/cmd/speed/speed.js')
function checkedCapture(script) {
  return JSON.parse(execFileSync(process.platform === 'win32' ? 'python' : 'python3',
    ['-B', 'verification/scale/' + script, '--web'], { encoding: 'utf8' }))
}
const archives = checkedCapture('recorded.py')
const direct = checkedCapture('three_way.py')
standalone('benchmark', { ...records(speed), archives, direct }, speed, './speed.mjs',
  ['benchmark-logic.mjs', 'native-trials.mjs', 'native-view.mjs', 'benchmark.mjs'])

// Freeze the same lab into one file. Leave the site entry point and its
// separately cacheable modules intact. Keep markup substitutions checked.
function replaceOnce(text, marker, value) {
  if (text.split(marker).length !== 2) throw new Error('Sort lab template changed: ' + marker)
  return text.replace(marker, () => value)
}

function offlineLab() {
  const read = name => readFileSync(dest + name, 'utf8')
  const app = read('app.mjs')
  const styles = read('site.css')
  if (/<\/(?:script|style)/i.test(app + styles)) throw new Error('Unexpected closing tag in lab')
  const runtime = JSON.stringify({
    engine: embed('text/javascript', readFileSync(dest + 'engine.mjs')),
    task: read('sort-worker.mjs'),
    samples,
  }).replaceAll('<', '\\u003c')
  const policy = "default-src 'none'; img-src data:; script-src 'unsafe-inline' data: blob:; " +
    "worker-src blob:; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'; connect-src 'none'"
  let html = replaceOnce(page, '<head>', '<head>\n  <meta http-equiv="Content-Security-Policy" content="' + policy + '">')
  html = replaceOnce(html, '<link rel="stylesheet" href="./site.css">', '<style>' + styles + '</style>')
  html = replaceOnce(html, '<script type="module" src="./app.mjs"></script>',
    '<script type="application/json" id="offlineLab">' + runtime + '</script>\n' +
    '  <script type="module">\n' + app + '\n</script>')
  for (const file of ['mark.svg', 'rabbit.svg']) {
    html = html.replaceAll('./' + file, embed('image/svg+xml', readFileSync(dest + file)))
  }
  html = replaceOnce(html, 'class="brand" href="./"', 'class="brand" href="./index.html"')
  const promo = html.match(/<aside id="toolkit">[\s\S]*?<\/aside>/)?.[0]
  if (!promo) throw new Error('Missing download link')
  html = replaceOnce(html, promo, '')
  writeFileSync('_build/offline-lab.html', html)
}

offlineLab()
execFileSync(process.platform === 'win32' ? 'python' : 'python3',
  ['-B', 'scripts/package-offline.py'], { stdio: 'inherit' })
console.log('Ready: ' + dest)
