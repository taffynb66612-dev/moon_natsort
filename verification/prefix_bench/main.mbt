///|
/// Extract the same column in each strategy. Reverse row IDs prevent
/// accidental whole-record sorts from passing the order check.
fn field(row : String) -> String {
  row.split("\t").nth(1).unwrap().to_owned()
}

///|
fn run(strategy : String, input : Array[String]) -> Array[String] {
  match strategy {
    "direct" => @nat.sorted_by_key(input, field)
    "raw" => {
      let pairs = input.map(row => (field(row), row))
      pairs.mut_view().stable_sort_by((a, b) => @nat.compare(a.0, b.0))
      pairs.map(pair => pair.1)
    }
    "cached" => @nat.sorted_by_cached_key(input, field)
    "shared" => @nat.sorted_by_key_with_shared_prefix(input, field)
    _ => abort("unknown strategy")
  }
}

///|
/// The primary group starts with 'a' and the rest with 'z', so ordering by
/// numeric rank is an independent oracle for any split, including 0 and n.
fn corpus(n : Int32, label : String) -> (Array[String], Array[String]) {
  let shared = match label {
    "one-outlier" => n - 1
    "99pct" => 99 * n / 100
    "90pct" => 9 * n / 10
    "50pct" => n / 2
    _ => n
  }
  let ordered = Array::makei(n, i => {
    let key = match label {
      "short" => "f\{i}"
      "ties" => "same10.png"
      "mixed" => {
        let band = ["A", "M", "R", "Z"][i / (n / 4)]
        "\{band}/show\{i/100}/episode\{i/10}/cam\{i%10}.png"
      }
      _ =>
        if i < shared {
          "archive2026/show17/season2/episode12/camera3/take4/frame\{i}.png"
        } else {
          "z\{i}.png"
        }
    }
    "\{n-i}\t\{key}\tok"
  })
  // 7919 is coprime to all three data sizes.
  let input = Array::makei(n, i => ordered[(7919 * i + 37) % n])
  (input, if label == "ties" { input } else { ordered })
}

///|
fn main {
  let args = @env.args()
  let strategies = ["direct", "raw", "cached", "shared"]
  for strategy in strategies {
    if args.contains("--memory-\{strategy}") {
      let (input, expected) = corpus(100_000, "common")
      guard! run(strategy, input) == expected
      println("OK \{strategy} \{input.length()}")
      return
    }
  }
  let smoke = args.contains("--smoke")
  let n = if smoke { 1000 } else { 10_000 }
  let rounds = if smoke { 1 } else { 10 }
  // Balance execution positions. Each strategy follows every other one
  // exactly twice in the eight measured rounds.
  let order = [[0, 1, 3, 2], [1, 2, 0, 3], [2, 3, 1, 0], [3, 0, 2, 1]]
  if !smoke {
    println("case,rows,trial,strategy,ms")
  }
  for
    label in [
      "common", "one-outlier", "99pct", "90pct", "50pct", "mixed", "short", "ties",
    ] {
    let (input, expected) = corpus(n, label)
    for round in 0..<rounds {
      for index in order[round % 4] {
        let strategy = strategies[index]
        let start = @bench.monotonic_clock_start()
        let result = run(strategy, input)
        let elapsed = @bench.monotonic_clock_end(start) / 1000.0
        guard! result == expected
        if round >= 2 {
          println("\{label},\{n},\{round-1},\{strategy},\{elapsed}")
        }
      }
    }
  }
  if smoke {
    println("Verified all eight distributions with four strategies.")
  }
}
