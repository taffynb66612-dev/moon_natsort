///|
fn row(
  label : String,
  rank : Int32,
  n : Int32,
  tails : Array[String],
) -> String {
  // Replace a missing record by its immediate successor, keeping the
  // reference nondecreasing. Rank 37 is always the final input row.
  let duplicate = match label {
    "collision" => rank == 37
    "over-budget" => rank >= 37 && rank <= 165 && rank % 2 == 1
    _ => false
  }
  // Groups of four retain the final rank. The five possible extensions
  // all survive because the group length and vocabulary size are coprime.
  let i = if label == "many-copies" {
    rank / 4 * 4 + 3
  } else if duplicate {
    rank + 1
  } else {
    rank
  }
  let width = tails.length()
  let group = i / width
  // 1034 is the very first input rank (xml), n/2+37 occurs just
  // before the midpoint, and 37 is last. Replace xml by zip or png by
  // raw so adjacent ranks stay sorted without consulting the library.
  let suffix = match label {
    "first-tail" if rank == 1034 => "zip"
    "middle-tail" if rank == n / 2 + 37 => "raw"
    "late-tail" if rank == 37 => "raw"
    "rare-tails" if rank % 100 == 2 => "raw"
    "mixed-tails" if rank % 50 == 2 => "raw"
    _ => tails[i % width]
  }
  match label {
    "captions" => "shot\{group}.\{suffix}.srt"
    "nested" => "片库/season8/episode/seq\{100007 + group}/frame47.\{suffix}"
    "sparse" => "clip\{group * (999999999 / n)}.\{suffix}"
    "two-fields" => "set\{i / 1000}/bin\{i % 1000}.dat"
    _ => "clip\{group}.\{suffix}"
  }
}

///|
/// The stride is coprime to every size; products fit within Int32.
fn permutation(i : Int32, n : Int32) -> Int32 {
  (i * 997 + 1034) % n
}

///|
async fn barrier(label : String) -> Unit {
  @stdio.stdout.text.write_string(label + "\n")
  guard! @stdio.stdin.text.read_line() is Some("next")
}

///|
async fn main {
  let args = @env.args()
  guard args.length() == 3 else {
    println("Run python verification/scale/run.py --smoke")
    return
  }
  let label = args[1]
  match label {
    "captions"
    | "nested"
    | "sparse"
    | "two-fields"
    | "diverse"
    | "collision"
    | "over-budget"
    | "many-copies"
    | "late-tail"
    | "first-tail"
    | "middle-tail"
    | "rare-tails"
    | "mixed-tails" => ()
    _ => abort("invalid workload")
  }
  let n = match args[2] {
    "10000" => 10000
    "100000" => 100000
    "1000000" => 1000000
    _ => abort("invalid size")
  }
  let tails = if label == "captions" {
    [
      "ar", "de", "en", "es", "fi", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl",
      "pt", "ru", "sv", "th", "tr", "vi", "zh",
    ]
  } else {
    ["exr", "json", "png", "txt", "xml"]
  }
  let items = Array::makei(n, i => row(label, permutation(i, n), n, tails))
  barrier("prepared")
  let start = @bench.monotonic_clock_start()
  let result = if label == "nested" || label == "two-fields" {
    @nat.sorted_paths(items)
  } else {
    @nat.sorted(items)
  }
  let elapsed = @bench.monotonic_clock_end(start) / 1000.0
  barrier("sorted \{elapsed}")
  guard! items.length() == n && result.length() == n
  for i in 0..<n {
    guard! result[i] == row(label, i, n, tails)
    guard! items[i] == row(label, permutation(i, n), n, tails)
  }
  @stdio.stdout.text.write_string("verified \{label} \{n}\n")
}
