///|
/// Measure whole-line keys, not file access or field extraction. Include
/// the input index so equality of the outputs also checks stable ties.
fn sort_sample(
  rows : Array[(Int32, String)],
  strategy : Int32,
) -> Array[(Int32, String)] {
  match strategy {
    0 => @nat.sorted_by_key(rows, row => row.1)
    1 => @nat.sorted_by_cached_key(rows, row => row.1)
    _ => @nat.sorted_by_key_with_shared_prefix(rows, row => row.1)
  }
}

///|
async fn main {
  let args = @env.args()
  let raw = args.length() == 2 && args[1] == "--raw"
  if args.length() > 1 && !raw {
    @stdio.stderr.text.write_string("usage: profile [--raw] < names.txt\n")
    @env.exit(2)
  }
  let rows = []
  while @stdio.stdin.text.read_line() is Some(line) {
    let name = if rows.is_empty() && line.has_prefix("\u{FEFF}") {
      line[1:].to_owned()
    } else {
      line
    }
    rows.push((rows.length(), name))
  }
  if rows.length() < 2 {
    @stdio.stderr.text.write_string("profile: provide at least two lines\n")
    @env.exit(2)
  }
  let reference = sort_sample(rows, 0)
  let times : Array[Array[Double]] = [[], [], []]
  // Three warm-ups, then each of the six permutations twice.
  let orders = [
    [0, 1, 2],
    [1, 2, 0],
    [2, 0, 1],
    [0, 2, 1],
    [2, 1, 0],
    [1, 0, 2],
  ]
  for i in 0..<15 {
    for strategy in orders[i % 6] {
      let start = @bench.monotonic_clock_start()
      let output = sort_sample(rows, strategy)
      let elapsed = @bench.monotonic_clock_end(start) / 1000.0
      if output != reference {
        @stdio.stderr.text.write_string("profile: inconsistent order\n")
        @env.exit(1)
      }
      if i >= 3 {
        times[strategy].push(elapsed)
      }
    }
  }
  // No names, hashes or paths in the report, including on mismatches.
  println("rows,direct_ms,cached_ms,shared_ms")
  if raw {
    for i in 0..<times[0].length() {
      println("\{rows.length()},\{times[0][i]},\{times[1][i]},\{times[2][i]}")
    }
  } else {
    let medians = times.map(samples => {
      samples.sort()
      let mid = samples.length() / 2
      (samples[mid - 1] + samples[mid]) / 2.0
    })
    println("\{rows.length()},\{medians[0]},\{medians[1]},\{medians[2]}")
  }
}
