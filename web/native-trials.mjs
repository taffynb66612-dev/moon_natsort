// The runner alternates the first process in each pair. Serialize the
// original values in that order, even when the candidate ran first.
function nativeTrials(archive, scenario, size) {
  if (!['0.5.0', '0.6.0'].includes(archive.baseline)) throw new Error('Unknown reference release')
  if (!archive.cases.includes(scenario)) return []
  return archive.machines.map(machine => {
    const samples = machine.data[scenario]?.[size]
    if (samples?.length !== 12) throw new Error('Expected six pairs for ' + machine.id)
    const pairs = []
    for (let i = 0; i < samples.length; i += 2) {
      const first = samples[i], second = samples[i + 1], swapped = i % 4 === 2
      for (const row of [first, second]) {
        const [ms, start, peak] = row.map(Number)
        if (row.length !== 3 || !Number.isFinite(ms) || ms <= 0 ||
          !Number.isSafeInteger(start) || !Number.isSafeInteger(peak) || start <= 0 || start > peak) {
          throw new Error('Invalid Native trial for ' + machine.id)
        }
      }
      const [base, candidate] = swapped ? [second, first] : [first, second]
      pairs.push({ base, candidate, swapped, ratio: base[0] / candidate[0] })
    }
    const stats = key => ({
      ms: median(pairs.map(p => Number(p[key][0]))),
      mib: median(pairs.map(p => Number(p[key][2]))) / 2 ** 20,
    })
    const base = stats('base'), candidate = stats('candidate')
    const wins = pairs.filter(p => p.ratio > 1).length
    return { machine, pairs, base, candidate, wins, ratio: base.ms / candidate.ms }
  })
}

function nativeCsv(archive, scenario, size) {
  const groups = nativeTrials(archive, scenario, size)
  if (!groups.length) throw new Error('No data for this revision')
  const lines = ['series,commit,hosted_run,environment,case,rows,pair,position,version,sort_ms,prepared_bytes,peak_bytes']
  for (const { machine, pairs } of groups) {
    const hosted = machine.id.startsWith('github-') ? archive.run : ''
    pairs.forEach(({ base, candidate, swapped }, i) => {
      const steps = [[archive.baseline, ...base], ['checkout', ...candidate]]
      if (swapped) steps.reverse()
      steps.forEach((trial, j) => {
        lines.push([archive.id, archive.head, hosted, machine.id,
          scenario, size, i + 1, j + 1, ...trial].join(','))
      })
    })
  }
  return lines.join('\n') + '\n'
}

// A summary counts dataset/machine combinations, not individual pairs.
// Classify before rounding so a printed 1.00 cannot hide a slower median.
function nativeMatrix(archive, size) {
  const entries = archive.cases.map(key => {
    const groups = nativeTrials(archive, key, size)
    const slower = groups.filter(g => g.ratio < 1).length
    return { key, groups, slower }
  })
  return {
    entries,
    slower: entries.reduce((sum, row) => sum + row.slower, 0),
    total: entries.length * archive.machines.length,
  }
}

// This rotation ran on a single machine and always used 0.6.0, even
// when the viewer above it shows the separate 0.5.0 comparison.
function directTrials(direct, archive, scenario, size) {
  if (archive.head !== direct.head || size !== 1000000 || !direct.cases.includes(scenario)) return null
  const [header, ...all] = direct.csv.trimEnd().split('\n')
  const lines = all.filter(row => row.startsWith(scenario + ','))
  const versions = direct.versions
  if (lines.length !== 36 || new Set(versions).size !== 3 || versions.length !== 3) {
    throw new Error('Incomplete three-build capture')
  }
  const times = versions.map(() => [])
  lines.forEach((raw, index) => {
    const cols = raw.split(',')
    const [, rows, round, position, version, elapsed, start, peak] = cols
    const block = Math.floor(index / 9)
    const offset = (Math.floor(index / 3) + index) % 3
    const build = block % 2 ? 2 - offset : offset
    if (cols.length !== 8 || Number(rows) !== size || Number(round) !== Math.floor(index / 3) + 1 ||
      Number(position) !== index % 3 + 1 || version !== versions[build] ||
      !Number.isFinite(+elapsed) || +elapsed <= 0 || !Number.isSafeInteger(+start) ||
      !Number.isSafeInteger(+peak) || +start <= 0 || +start > +peak) {
      throw new Error('Invalid three-build observation')
    }
    times[build].push(Number(elapsed))
  })
  const wins = times.slice(0, 2).map(earlier => earlier.filter((ms, i) => ms > times[2][i]).length)
  return { ms: times.map(median), wins, csv: [header, ...lines].join('\n') + '\n' }
}

function nativeSelection(archives, params) {
  const requested = params.get('native')
  const latest = archives.at(-1)
  const valid = latest.cases.includes(requested)
  return {
    open: valid,
    scenario: valid ? requested : 'many-copies',
    archive: archives.find(x => x.id === params.get('revision')) ?? latest,
    size: params.get('rows') === '100000' ? 100000 : 1000000,
  }
}
