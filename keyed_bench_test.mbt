///|
/// The expected order comes directly from the numeric rank. 7919 is coprime
/// to both sizes, so the permutation contains each record exactly once.
fn bench_key_pair(
  it : @bench.T,
  label : String,
  ordered : Array[String],
  key : (String) -> String,
) -> Unit {
  let n = ordered.length()
  let input = Array::makei(n, i => ordered[(7919 * i + 37) % n])
  // Check both strategies before timing. Rebuild all caches inside each
  // measured invocation, including key extraction and result allocation.
  guard! @moon_natsort.sorted_by_key(input, key) == ordered
  guard! @moon_natsort.sorted_by_cached_key(input, key) == ordered
  it.bench(
    name="\{label} direct",
    fn() { it.keep(@moon_natsort.sorted_by_key(input, key)) },
    count=5,
  )
  it.bench(
    name="\{label} cached",
    fn() { it.keep(@moon_natsort.sorted_by_cached_key(input, key)) },
    count=5,
  )
}

///|
/// Reuse one multi-run prefix to distinguish repeated scanning from the
/// cost of parsing a record. Paths here are ordinary string keys.
fn bench_asset_path(rank : Int32) -> String {
  "archive2026/show17/season2/episode12/camera3/take4/frame\{rank}.png"
}

///|
test "short keys" (it : @bench.T) {
  bench_key_pair(it, "10k short", Array::makei(10_000, i => "f\{i}"), s => s)
}

///|
test "long shared prefixes" (it : @bench.T) {
  let paths = Array::makei(10_000, bench_asset_path)
  bench_key_pair(it, "10k prefix", paths, s => s)
}

///|
test "extract a frame path from TSV column two" (it : @bench.T) {
  for n in [10_000, 100_000] {
    // The record IDs run backwards so sorting the raw line would fail.
    let rows = Array::makei(n, i => "\{n - i}\t\{bench_asset_path(i)}\tok")
    bench_key_pair(it, "\{n} TSV", rows, row => {
      row.split("\t").nth(1).unwrap().to_owned()
    })
  }
}

///|
/// A direct comparison can exit immediately for identical keys. Include
/// that case to expose the allocation cost of preparing unused segments.
test "identical keys" (it : @bench.T) {
  bench_key_pair(it, "10k ties", Array::make(10_000, "same10.png"), s => s)
}
