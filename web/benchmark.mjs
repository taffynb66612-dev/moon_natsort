const labels = {
  views: ['切换实验', 'Experiment'], strategies: ['四种策略 · 本机运行', 'Run four strategies'],
  processes: ['Native · 五轮实测', 'Native · Five studies'],
  nativeLead: ['同一份清单，三套环境。切换参照版本，找出哪些场景更快，哪些变慢了。', 'Explore paired runs on three machines. See where each change saved time and where it took longer.'],
  nativeTitle: ['Native 实测', 'Native trials'],
  scenario: ['清单', 'Dataset'], size: ['清单行数', 'List size'], revision: ['选择历史实现', 'Recorded revision'],
  samples: ['① 直接定位', '① Direct'], spill: ['② 副本链', '② Linked'], recovery: ['③ 合并与计数', '③ Merge & count'],
  repair: ['④ 局部重排', '④ Local repair'], index: ['⑤ 后缀索引', '⑤ Tail index'],
  directTitle: ['独立复测 · Windows 11 同机三版对照', 'Separate three-build trial on Windows 11'],
  directMethod: [
    '这组实验固定使用 0.6.0、第四轮和第五轮，独立于上方的参照选择。三版轮换顺序，各跑 12 次。条形表示耗时中位数，共用一个刻度，越短越快。',
    'This experiment always uses 0.6.0 and studies 4 and 5, independently of the reference above. Each build ran 12 times in rotating order. Bars share one scale and show median sort time. Shorter is faster.',
  ],
  directSource: ['查看七份清单和内存记录 ↗', 'All seven datasets and peak memory ↗'],
  directDownload: ['下载三版 CSV', 'Export three-build CSV'],
  baseline: ['参照版本', 'Reference release'],
  oneBaseline: ['前三轮只测了 0.5.0。第四和第五轮可切换版本。', 'Studies 1–3 used 0.5.0 only. Studies 4 and 5 offer both releases.'],
  showSlower: ['只看有变慢的清单', 'Show slowdowns'],
  showAllLists: ['显示全部清单', 'Show all datasets'],
  slowerLists: ['有变慢情况的清单', 'Datasets with slower results'],
  notRecorded: ['这一轮没有测量这份清单。其他轮次的数字不会填入这里。', 'This dataset was not recorded in the selected study.'],
  latest: ['查看第五轮', 'Show study 5'], bars: ['用时中位数 · 每组独立刻度 · 越短越快', 'Median time · separate scales · shorter is faster'],
  exportTrials: ['下载 36 条记录', 'Download 36 trials'],
  howToRead: ['用时比怎么看？', 'What does the ratio mean?'],
  reading: [
    '同一台机器上，用参照版本的耗时中位数除以所选实现的耗时中位数。2× 表示用时减半，0.8× 表示多用 25%。+ 表示这对中所选实现更快，− 表示更慢。两版对照独立计时，不能用跨轮比值推算加速。',
    'Divide the reference median by the selected median on the same machine. At 2× it takes half the time. At 0.8× it takes 25% longer. Each pair shows a win (+) or loss (−). Each comparison is timed separately. Ratios cannot be chained across studies.',
  ],
  scope: ['计入了哪些开销？', 'What is measured?'],
  measure: [
    '合成文件名，在独立进程内只计库排序与结果分配。峰值为六个进程截至排序结束时的内存高水位中位数，含输入和运行时。无法由此推算完整命令行或你设备上的耗时。',
    'Synthetic names. Time covers only library sorting and result allocation in a fresh process. Median peak memory includes input and runtime up to the end of sorting. CLI and local browser costs differ.',
  ],
  explore: ['点击行名可查看详细记录。低于 1× 代表本次中位耗时更长，细微差异可能来自计时波动。', 'Choose a row to inspect it. Values below 1× mean a longer median time. Small differences may be noise.'],
  raw: ['查看 18 对进程的顺序、耗时与峰值', 'Inspect all 18 pairs, run order, times and peaks'],
  provenance: ['查看环境、源码和复现方法', 'Machines, source and reproduction'],
  process: [
    '每对依次启动两个新进程，轮换先手。停表后按整数名次逐行核对输出和原输入。Ubuntu、Windows Server 来自 GitHub Actions，Windows 11 由作者在本机采集。六对只描述这批实验的波动。',
    'Each pair uses two fresh processes, alternating which starts first. Integer ranks check every output and input row after timing. GitHub Actions hosted Ubuntu and Windows Server. Windows 11 ran locally. Six pairs describe only these experiments.',
  ],
  csvLink: ['三套环境的原始记录 ↗', 'Original records for all machines ↗'],
  ciLink: ['两套托管环境的运行记录 ↗', 'Hosted run for two machines ↗'],
  testCode: ['查看当时的采集程序 ↗', 'View the exact runner ↗'],
  terminalReplay: ['在仓库根目录分别复算五轮成对测量和一次三版同机实验。', 'Recompute the five paired studies and the separate three-build trial offline from the repository root.'],
  measuredBy: ['环境', 'Machine'], prior: ['先运行', 'First'], selected: ['所选实现', 'Selected'], timeRatio: ['用时比', 'Ratio'],
  peak: ['峰值', 'Peak'], allLists: ['全部已测清单', 'All sampled datasets'],
  faster: ['用时更短', 'Faster'], slower: ['用时更长', 'Slower'], equal: ['用时相等', 'Tied'],
  title: ['排序性能对照', 'Sort benchmark'],
  lead: ['同一份清单，四种排序方法。在你的设备上计时，逐行核对结果。', 'Four strategies, one list. Time each sort and verify every row on your device.'],
  sort: ['自然排序', 'Sort lab'], audit: ['帧序列检查', 'Frame check'], offline: ['下载离线版', 'Save offline'],
  saved: ['离线版', 'Offline'], choose: ['选择清单', 'Dataset'], results: ['排序对照', 'Sort comparison'],
  median: ['用时中位数', 'Median time'], run: ['在本机运行', 'Run locally'], stop: ['停止运行', 'Stop'],
  rerun: ['重新运行', 'Run again'], ordered: ['保持原序', 'Keep in order'],
  units: ['毫秒 · 越短越快', 'ms · shorter is faster'], source: ['查看另一组测量', 'Select measurement'],
  previous: ['旧默认', 'Previous'], cached: ['缓存键', 'Cached keys'],
  shared: ['共享前缀', 'Shared prefix'], adaptive: ['自适应排序', 'Adaptive'],
  vsOld: ['自适应用时', 'Adaptive time'], vsBest: ['相对此前最快方法', 'vs best prior method'],
  names: ['输入清单', 'Input list'], csv: ['原始 CSV', 'Raw CSV'], why: ['如何读这些数字', 'Reading the results'],
  replay: ['在终端复现', 'Run from a terminal'], copy: ['复制命令', 'Copy command'],
  terminal: ['在仓库根目录运行。浏览器使用 JS 后端，终端结果会随运行环境变化。', 'Run from a checkout. The browser uses the JS backend. Terminal times can differ.'],
  detail: ['查看 8 轮计时和执行顺序', 'Inspect the eight trials and execution order'],
  method: ['计时方法、输入来源和适用范围', 'Protocol, inputs and limits'],
  licenses: ['开源许可与声明', 'Licenses and notices'], feedback: ['反馈问题 ↗', 'Report an issue ↗'],
  sourceCode: ['数据和源码 ↗', 'Data and code ↗'], history: ['全部历史记录 ↗', 'All measurements ↗'],
  protocol: [
    '每种方法预热 2 次，再轮换顺序测 8 次。计时含排序和结果分配。每次停表后，逐行核对输出并确认输入未变。数据生成、校验、窗口渲染和命令行读写均不计时。中位数取中间两次用时的平均值。',
    'Two warm-ups per method precede eight timed trials in rotating order. Timing includes sorting and result allocation. Every result and the original input are checked after the timer stops. Generation, verification, rendering and CLI I/O are excluded. The median averages the two middle observations.',
  ],
  safety: [
    '本机使用 MoonBit 编译的 JavaScript，在独立工作线程运行。关闭其他繁忙页面并保持前台，避免计时受干扰。输入与结果留在本机。历史数据来自 Windows x64，i7-14650HX，2026-12-31。浏览器和历史数据分别计算，不能跨组相除。',
    'A worker runs the JavaScript compiled from MoonBit. Keep the page visible and limit background activity. Inputs and results stay on your device. Historical samples were recorded on Windows x64, i7-14650HX, on 2026-12-31. Ratios never mix separate runs.',
  ],
  definition: [
    '旧默认复现 ee36216 的稳定比较排序。缓存键预先切分每条输入，共享前缀跳过整批相同的前缀，自适应排序验证编号结构并在不适用时回退。Cosmos 和 Sintel 来自 Xiph 的公开文件名目录，其余为可复现的合成样本。',
    'Previous replays stable comparison sort from ee36216. Cached keys parse each name once. Shared prefix skips common text. Adaptive checks the numeric layout and can fall back. Cosmos and Sintel use public Xiph filenames. Other inputs are reproducible synthetic lists.',
  ],
  mixed: ['多段编号', 'Folders'], exception: ['混入一行', 'One outlier'],
  irregular: ['混合命名', 'Mixed names'], excess: ['例外超限', 'Many outliers'],
  cosmos: ['Cosmos', 'Cosmos'], sintel: ['Sintel', 'Sintel'],
  mixedTitle: ['目录和文件同时编号', 'Numbered folders and files'],
  exceptionTitle: ['倒数第二行混入一个例外', 'One exception near the end'],
  irregularTitle: ['两套命名规则混在一起', 'Two naming schemes'],
  excessTitle: ['400 个例外文件', '400 sidecar files'],
  cosmosTitle: ['Cosmos Laundromat · EXR', 'Cosmos Laundromat · EXR'],
  sintelTitle: ['Sintel · TIFF', 'Sintel · TIFF'],
  mixedText: ['100 个目录，每个目录 100 个文件，按固定顺序打乱。', '100 folders of 100 files, shuffled by a fixed permutation.'],
  exceptionText: ['把 z-end 放到第 9,999 行，检验晚发现的例外。', 'Place z-end on row 9,999 to test a late mismatch.'],
  irregularText: ['一半是 a…/frame1，另一半是 d…/raw，交错排列。', 'Half a…/frame1 and half d…/raw in a deterministic mix.'],
  excessText: ['把 400 个说明文件混入素材清单，超过 64 个例外上限。', '400 extra notes exceed the 64-row exception budget.'],
  shuffled: ['按固定置换打乱公开目录里的文件名，不读取媒体内容。', 'A fixed permutation of public filenames. No media is loaded.'],
  intact: ['按编号原序输入，观察已排好时的开销。', 'Use the original numeric order to measure an already sorted list.'],
  mixedWhy: ['先比较目录编号，再比较文件编号。规则一致时，自适应方法可以直接排数值列。', 'Compare the directory number, then the file number. A regular layout allows direct sorting by numeric columns.'],
  exceptionWhy: ['规整的行先排序，少数例外通过完整比较和二分定位插回，原始行号负责平局。', 'Regular rows are sorted first. Full comparisons locate the exceptions by binary search. Original positions break ties.'],
  historicMix: ['这次历史测量中，混排触发了逐项比较。点「在本机运行」可测试现在的分组归并算法。', 'This recorded run fell back to full comparisons. Run locally to try the current grouped merge.'],
  currentMix: ['这份清单有两种编号格式。分别排序后按原规则合并，同序行保留输入顺序。', 'These two layouts are sorted separately, then merged using the original comparison and input positions.'],
  framesWhy: ['这些路径只有一个帧号变化。共同文字越长，反复比较时需要扫描的内容越多。', 'Only the frame number varies. Long common text makes repeated comparisons particularly costly.'],
  hint: ['点击「在本机运行」测量当前浏览器。', 'Select Run locally to time this browser.'],
  live: ['本机 · JS', 'This device · JS'], recorded: ['历史', 'History'],
  measured: ['本机结果', 'Local results'], historic: ['历史样本', 'Recorded sample'],
  checking: ['正在核对输入与参考答案…', 'Checking input and reference digests…'],
  warming: ['预热中', 'Warm-up'], timing: ['正在计时', 'Measuring'],
  measuring: ['浏览器正在运行，请保持页面在前台。', 'Keep the page in the foreground.'],
  verify: ['每次排序后核对全部行', 'Checking every row after each sort'],
  running: ['本机测量中', 'Measuring here'],
  verified: ['40 次排序全部核对通过 · 32 次计入统计', '40 sorts verified · 32 timed samples'],
  past: ['历史数据 · 每种方法 8 次计时', 'Recorded data · 8 timings per method'],
  cancelled: ['已停止，本轮数据已丢弃', 'Stopped. Partial results discarded.'],
  error: ['运行或校验失败，已放弃本轮。请用新版浏览器重试。', 'Run or verification failed. Results discarded. Try a current browser.'],
  fastest: ['本组最快', 'Fastest in this set'], speed: ['自适应排序相对旧默认的速度', 'Adaptive speed vs previous default'],
  low: ['低于计时精度', 'Below timer resolution'], trial: ['轮次', 'Trial'],
  sequence: ['执行顺序', 'Order'], copied: ['已复制复现命令', 'Command copied'], manual: ['请选中命令复制', 'Select the command to copy it'],
  lower: ['倍率小于 1 表示自适应排序更慢。', 'Below 1× means adaptive took longer.'],
  same: ['用时接近，细微差异可能来自计时波动。', 'Times are close. Small differences may be noise.'],
}

const $ = id => document.getElementById(id)
const { data, methods, engine, archives, direct } = JSON.parse($('fixtures').textContent)
const params = new URLSearchParams(location.search)
const offline = location.protocol === 'file:'
const backends = { native: 'Native', js: 'JS', wasm: 'Wasm', 'wasm-gc': 'Wasm-GC' }
const localRuns = new Map()
let lang = params.get('lang') === 'en' ? 1 : 0
let sample = Object.hasOwn(data, params.get('sample')) ? data[params.get('sample')] : data.mixed
let source = 'native', active = null, status = '', toastId
const t = id => labels[id][lang]
const text = (id, value) => { $(id).textContent = value }
const choose = (cn, en) => lang ? en : cn
const current = () => source === 'local' ? localRuns.get(sample.label) : sample.samples[source]
const rows = n => n.toLocaleString('en-US') + choose(' 行', ' rows')
const format = ms => ms == null ? '—' : ms === 0 ? '≈0' : ms < .001 ? '<0.001' : ms.toFixed(3)
const ratio = (base, time) => base > 0 && time > 0 ? (base / time).toFixed(2) + '×' : '—'
const option = (value, label) => new Option(label, value, false, source === value)
const node = (tag, value) => {
  const el = document.createElement(tag)
  if (value != null) el.textContent = value
  return el
}
function toast(id) {
  clearTimeout(toastId)
  text('toast', t(id))
  toastId = setTimeout(() => text('toast', ''), 2700)
}

const showNative = setupNative(archives, params, direct)
const chips = Object.keys(data).filter(id => !id.endsWith('-ordered')).map(id => {
  const el = node('button')
  el.dataset.sample = id
  el.onclick = () => select(id)
  $('choices').append(el)
  return el
})

const tracks = methods.map(id => {
  const line = node('div'), title = node('span'), bar = node('div'), fill = node('i'), value = node('span')
  line.className = 'track'
  line.dataset.method = id
  bar.className = 'bar'
  bar.setAttribute('aria-hidden', 'true')
  value.className = 'value'
  bar.append(fill)
  line.append(title, bar, value)
  $('tracks').append(line)
  return { title, fill, value }
})

function table(times) {
  const el = node('table')
  const head = el.createTHead().insertRow()
  for (const caption of [t('trial'), ...methods.map(t), t('sequence')]) head.append(node('th', caption))
  const body = el.createTBody()
  for (let round = 0; round < 8; round++) {
    const row = body.insertRow()
    const sequence = orderAt(round + 2).map(index => t(methods[index])).join(' → ')
    for (const val of [round + 1, ...times.map(t => format(t[round])), sequence]) row.insertCell().textContent = val
  }
  $('timings').replaceChildren(el)
}

function draw(times, measuring) {
  const medians = times.map(median)
  const max = Math.max(0, ...medians)
  tracks.forEach(({ title, fill, value }, i) => {
    title.textContent = t(methods[i])
    const ms = medians[i]
    value.textContent = format(ms)
    value.title = ms === 0 ? t('low') : ms == null ? '' : ms + ' ms'
    fill.style.width = (max ? 100 * ms / max : 0) + '%'
  })
  if (measuring) {
    text('winner', Math.round(100 * active.next / 40) + '%')
    text('winnerLabel', t('verify'))
    text('vsOld', '—')
    text('vsBest', '—')
    text('insight', t('measuring'))
    return
  }
  const [old, , , adaptive] = medians
  const fastest = Math.min(...medians)
  const name = t(methods[medians.indexOf(fastest)])
  const vsOld = ratio(old, adaptive)
  text('winner', vsOld)
  text('winnerLabel', vsOld === '—' ? t('low') : t('speed'))
  text('vsOld', format(adaptive) + ' ms')
  text('vsBest', ratio(Math.min(...medians.slice(0, 3)), adaptive))
  let extra = source === 'local' ? '' : t('hint')
  if (adaptive > old) extra = t('lower')
  else if (adaptive && old / adaptive < 1.05) extra = t('same')
  text('insight', t('fastest') + ' · ' + name + ' ' + format(fastest) + ' ms' + (extra ? ' · ' + extra : ''))
  table(times)
}

function refresh() {
  const busy = !!active, local = source === 'local'
  const measuring = busy && !active.download
  const label = sample.label, id = label.split('-')[0]
  const original = label.endsWith('-ordered')
  const catalog = ['cosmos', 'sintel'].includes(id)
  document.documentElement.lang = lang ? 'en' : 'zh-CN'
  document.title = t('title') + ' · moon_natsort'
  document.querySelectorAll('[data-t]').forEach(el => { el.textContent = t(el.dataset.t) })
  document.querySelectorAll('[data-tip]').forEach(el => {
    el.title = t(el.dataset.tip)
    el.setAttribute('aria-label', el.title)
  })
  text('language', lang ? '中文' : 'EN')
  showToolkitLink(lang)
  $('sortLink').href = toolLink('', lang)
  $('auditLink').href = toolLink('sequence.html', lang)
  $('offline').hidden = offline
  $('local').hidden = !offline
  $('orderedLabel').hidden = !catalog
  $('ordered').checked = original
  $('ordered').disabled = busy
  for (const el of chips) {
    el.setAttribute('aria-pressed', String(el.dataset.sample === id))
    el.textContent = t(el.dataset.sample)
    el.disabled = busy
  }
  text('heading', t(id + 'Title'))
  text('rows', rows(sample.n))
  text('description', t(catalog ? (original ? 'intact' : 'shuffled') : id + 'Text'))
  const action = busy ? 'stop' : localRuns.has(label) ? 'rerun' : 'run'
  $('run').querySelector('span').textContent = t(action)
  $('run').querySelector('use').setAttribute('href', busy ? '#stop' : '#play')
  $('run').toggleAttribute('data-active', busy)
  for (const button of [$('names'), $('source'), $('csv')]) button.disabled = busy
  $('detail').hidden = measuring
  $('progress').parentNode.hidden = !measuring
  $('source').replaceChildren(...Object.entries(backends).map(([value, name]) =>
    option(value, t('recorded') + ' · ' + name)))
  if (localRuns.has(label) || measuring) $('source').prepend(option('local', t('live')))
  $('source').value = measuring ? 'local' : source
  text('sourceLabel', local || measuring ? 'JS · ' + engine.slice(0, 8) : '2026-12-31 · ' + sample.commit)
  text('kind', measuring ? t('running') : local ? t('measured') + ' · JS' : t('historic') + ' · ' + backends[source])
  text('context', t(catalog ? 'framesWhy' : id === 'mixed' || id === 'exception' ? id + 'Why' : local || measuring ? 'currentMix' : 'historicMix'))
  const cli = sample.samples.cli?.map(median)
  $('cli').hidden = !cli
  if (cli) text('cli', choose('历史 Native 完整命令行，含启动和读写', 'Recorded Native CLI with startup and I/O') +
    ' · ' + cli[0].toFixed(2) + ' → ' + cli[1].toFixed(2) + ' ms (' + ratio(...cli) + ')')
  const backend = local || measuring ? 'js' : source
  const flag = catalog ? '--catalogs' : '--exceptions'
  // Keep long flags intact even when the command wraps on a phone.
  $('command').replaceChildren('moon run verification/numbered ', node('span', '--target ' + backend),
    ' ', node('span', '--release'), ' ', node('span', '-- ' + flag))
  text('example', choose('首行', 'First') + ' · ' + sample.first + '\n' + choose('末行', 'Last') + ' · ' + sample.last)
  text('hash', 'SHA-256 · input (UTF-8 / LF)\n' + sample.input + '\nSHA-256 · output (UTF-8 / LF)\n' + sample.output)
  const state = busy ? 'running' : status || (local ? 'verified' : 'history')
  $('statusBox').dataset.state = state
  text('status', t(busy ? 'checking' : status || (local ? 'verified' : 'past')))
  if (measuring) updateRun()
  else draw(current(), false)
  const query = showNative(busy) || { sample: label }
  if (!offline) {
    const url = new URL(location.href)
    if (lang) query.lang = 'en'
    url.search = new URLSearchParams(query)
    history.replaceState(null, '', url)
  }
}

function select(id) {
  if (active || !Object.hasOwn(data, id)) return
  sample = data[id]
  source = localRuns.has(id) ? 'local' : source === 'local' ? 'native' : source
  status = ''
  refresh()
}

function updateRun() {
  const { next, times } = active
  $('progress').value = next
  const phase = next < 8 ? t('warming') : t('timing')
  const count = next < 8 ? next + ' / 8' : (next - 8) + ' / 32'
  text('status', next ? phase + ' · ' + count : t('checking'))
  draw(times, true)
}

function save(filename, content, type) {
  const a = node('a')
  const url = URL.createObjectURL(new Blob([content], { type }))
  a.href = url
  a.download = filename
  document.body.append(a)
  a.click()
  a.remove()
  setTimeout(() => URL.revokeObjectURL(url), 2500)
}

function finish(message = '') {
  if (active) {
    active.worker.terminate()
    URL.revokeObjectURL(active.url)
    active = null
  }
  status = message
  refresh()
}

function start(download) {
  if (active) return
  let url
  try {
    url = URL.createObjectURL(new Blob([$('worker').textContent], { type: 'text/javascript' }))
    const worker = new Worker(url)
    const run = { worker, url, download, next: 0, times: methods.map(() => []) }
    active = run
    refresh()
    const fail = () => { if (run === active) finish('error') }
    worker.onerror = fail
    worker.onmessageerror = fail
    worker.onmessage = ({ data: msg }) => {
      if (active !== run) return
      try {
        if (msg.type === 'ready' && !download) return
        if (msg.type === 'input' && download) {
          save('natsort-' + sample.label + '.txt', msg.input, 'text/plain;charset=utf-8')
          finish()
        } else if (msg.type === 'pass' && !download) {
          record(run, msg, methods)
          updateRun()
        } else if (msg.type === 'done' && !download && complete(run)) {
          localRuns.set(sample.label, run.times)
          source = 'local'
          finish()
        } else fail()
      } catch { fail() }
    }
    const { label, input, output } = sample
    worker.postMessage({ sample: { label, input, output }, download })
  } catch {
    if (url) URL.revokeObjectURL(url)
    finish('error')
  }
}

$('language').onclick = () => { lang = 1 - lang; refresh() }
$('ordered').onchange = () => select(sample.label.split('-')[0] + ($('ordered').checked ? '-ordered' : ''))
$('source').onchange = () => { source = $('source').value; status = ''; refresh() }
$('run').onclick = () => active ? finish('cancelled') : start(false)
$('names').onclick = () => start(true)
$('csv').onclick = () => {
  const csv = exportCsv(sample, source, engine, current(), methods)
  save('natsort-' + sample.label + '-' + source + '.csv', csv, 'text/csv;charset=utf-8')
}
$('copyCommand').onclick = async () => {
  try {
    await navigator.clipboard.writeText($('command').textContent)
    toast('copied')
  } catch {
    const range = document.createRange()
    range.selectNodeContents($('command'))
    const selection = getSelection()
    selection.removeAllRanges()
    selection.addRange(range)
    toast('manual')
  }
}
addEventListener('pagehide', () => { if (active) finish('cancelled') })
refresh()
