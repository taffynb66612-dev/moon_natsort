// Pure helpers shared with Node tests and included verbatim in the standalone page.
function median(values) {
  if (!values.length) return null
  const sorted = values.slice().sort((a, b) => a - b)
  const middle = Math.floor(sorted.length / 2)
  return (sorted[middle] + sorted[Math.floor((sorted.length - 1) / 2)]) / 2
}

function orderAt(round) {
  return [0, 1, 3, 2].map(i => (round + i) % 4)
}

function record(state, pass, methods) {
  const { step, method, ms } = pass
  const index = orderAt(Math.floor(step / 4))[step % 4]
  if (step !== state.next || step >= 40 || methods[index] !== method || !Number.isFinite(ms) || ms < 0) {
    throw new Error('Invalid or out-of-order measurement')
  }
  if (step >= 8) state.times[index].push(ms)
  state.next++
}

function complete(state) {
  return state.next === 40 && state.times.length === 4 && state.times.every(t => t.length === 8)
}

function exportCsv(sample, source, engine, times, methods) {
  const local = source === 'local'
  const header = 'source,build,target,case,rows,trial,position,strategy,ms,input_sha256'
  const rows = [header]
  for (let trial = 0; trial < 8; trial++) {
    orderAt(trial + 2).forEach((index, position) => {
      rows.push([local ? 'browser' : 'recorded', local ? engine : sample.commit,
        local ? 'js' : source, sample.label, sample.n, trial + 1, position + 1,
        methods[index], times[index][trial], sample.input].join(','))
    })
  }
  return rows.join('\r\n') + '\r\n'
}
