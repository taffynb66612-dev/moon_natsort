///|
/// Keep the previous sorted implementation here as an executable baseline.
/// All four strategies include result allocation. No timings gate CI.
fn run(strategy : String, input : Array[String]) -> Array[String] {
  match strategy {
    "previous" => {
      let opts = @nat.Options::default()
      let copy = input.copy()
      copy.mut_view().stable_sort_by((a, b) => @nat.compare(a, b, opts~))
      copy
    }
    "cached" => @nat.sorted_by_cached_key(input, s => s)
    "shared" => @nat.sorted_by_key_with_shared_prefix(input, s => s)
    "adaptive" => @nat.sorted(input)
    _ => abort("unknown strategy")
  }
}

///|
/// Construct the independent numeric order before applying a permutation.
fn corpus(n : Int32, label : String) -> (Array[String], Array[String]) {
  let expected = Array::makei(n, i => {
    let padded = (1000000 + i).to_string()
    match label {
      "short" => "f\{i}"
      "frames" | "ordered" => "shot03/frame_\{padded[1:]}.exr"
      "sintel" | "sintel-ordered" => {
        let frame = (100000001 + i).to_string()
        "sintel/sintel-4k-tiff16/\{frame[1:]}.tif"
      }
      "cosmos" | "cosmos-ordered" =>
        "cosmoslaundromat/Cosmos_Laundromat_1-2k24p-HDR_P3PQ-exr/CosmosLaundromat_2k24p_HDR_P3PQ_\{padded[2:]}.exr"
      "sparse" => "item\{i * 9999}.bin"
      "widths" => if i % 2 == 0 { "img\{i / 2}" } else { "img0\{i / 2}" }
      "deep" =>
        "archive2026/show17/season2/episode12/camera3/take4/frame\{i}.png"
      "mixed" | "mixed-ordered" => "dir\{i/100}/file\{i%100}.txt"
      "timeline" =>
        "片场🐇/s\{i/2000}/e\{i/200%10}/镜头\{i/20%10}/cam\{i/10%2}/f\{i%10}.exr"
      "version" => "v\{i/1000}.\{i/10%100}.\{i%10}"
      "remote" => "rack\{(i/100)*9977777}/id\{(i%100)*9999999}.png"
      // Order by the pair's values first, then the width of each field.
      "padding" => {
        let a = if i % 4 >= 2 { "0" } else { "" }
        let b = if i % 2 == 1 { "0" } else { "" }
        "d\{a}\{i/200}/f\{b}\{i/4%50}"
      }
      "first" => if i == 0 { ".DS_Store" } else { "name\{i}.tif" }
      "center" => if i == n - 1 { "z-readme.md" } else { "file\{i}" }
      "sidecars" | "excess" => {
        let count = if label == "sidecars" { n / 250 } else { n / 25 }
        if i < count {
          ".note\{i}.md"
        } else {
          "dir\{i/100}/file\{i%100}.txt"
        }
      }
      "embedded" => {
        let suffix = if i % 250 == 0 { "png" } else { "exr" }
        "stage\{i/100}/img\{i%100}.\{suffix}"
      }
      "irregular" => if i < n / 2 { "a\{i}/frame1" } else { "d\{i}/raw" }
      "exception" =>
        if i == n - 1 {
          "z-end"
        } else {
          "dir\{i/100}/file\{i%100}.txt"
        }
      "late" => if i == n - 1 { "z-end" } else { "name\{i}" }
      _ => abort("unknown data set")
    }
  })
  // 7919 is coprime to all fixed sizes. Keep the outlier away
  // from the three early probes so this measures the full fallback.
  let input = if label == "ordered" || label.has_suffix("-ordered") {
    expected.copy()
  } else {
    Array::makei(n, i => expected[(i * 7919 + 37) % n])
  }
  if label == "first" {
    input.swap(0, input.search(".DS_Store").unwrap())
  }
  if label == "center" {
    input.swap(n / 2, input.search("z-readme.md").unwrap())
  }
  if label == "late" || label == "exception" {
    let last = input.search("z-end").unwrap()
    input.swap(last, n - 2)
  }
  (input, expected)
}

///|
fn measure(
  label : String,
  input : Array[String],
  expected : Array[String],
  smoke : Bool,
) -> Unit {
  let strategies = ["previous", "cached", "shared", "adaptive"]
  let order = [[0, 1, 3, 2], [1, 2, 0, 3], [2, 3, 1, 0], [3, 0, 2, 1]]
  let before = input.copy()
  let rounds = if smoke { 1 } else { 10 }
  for round in 0..<rounds {
    for slot in order[round % 4] {
      let strategy = strategies[slot]
      let start = @bench.monotonic_clock_start()
      let result = run(strategy, input)
      let millis = @bench.monotonic_clock_end(start) / 1000.0
      guard! result == expected && input == before
      if round >= 2 {
        println("\{label},\{input.length()},\{round-1},\{strategy},\{millis}")
      }
    }
  }
}

///|
fn main {
  let args = @env.args()
  let smoke = args.contains("--smoke")
  if args.search("--dump") is Some(pos) {
    guard! pos + 1 < args.length()
    let label = args[pos + 1]
    guard! label == "cosmos" || label == "sintel"
    let (input, _) = corpus(
      if label == "cosmos" {
        18192
      } else {
        21312
      },
      label,
    )
    println(input.join("\n"))
    return
  }
  if !smoke {
    println("case,rows,trial,strategy,ms")
  }
  if args.search("--go") is Some(pos) {
    guard! pos + 1 < args.length()
    // The driver supplies the public filenames' IDs in Python integer order.
    let expected = args[pos + 1]
      .split(",")
      .map(s => "test/fixedbugs/issue\{s}.go")
      .collect()
    guard! expected.length() == 1326
    let input = expected.copy()
    input.sort_by((a, b) => a.lexical_compare(b))
    measure("go", input, expected, false)
    return
  }
  if args.contains("--exceptions") {
    for
      label in [
        "first", "center", "late", "exception", "sidecars", "embedded", "excess",
        "mixed", "irregular",
      ] {
      let (input, expected) = corpus(if smoke { 1000 } else { 10_000 }, label)
      measure(label, input, expected, smoke)
    }
    if smoke {
      println(
        "Sparse files, over-budget outliers and controls match independent ranks.",
      )
    }
    return
  }
  if args.contains("--fields") {
    for
      label in [
        "mixed", "mixed-ordered", "timeline", "version", "remote", "padding", "irregular",
        "exception",
      ] {
      let (input, expected) = corpus(if smoke { 1000 } else { 10_000 }, label)
      measure(label, input, expected, smoke)
    }
    if smoke {
      println(
        "Multi-field and irregular inputs match independent numeric ranks.",
      )
    }
    return
  }
  if args.contains("--large") {
    for label in ["frames", "deep"] {
      let (input, expected) = corpus(100_000, label)
      measure(label, input, expected, smoke)
    }
    return
  }
  if args.contains("--catalogs") {
    for label in ["cosmos", "cosmos-ordered", "sintel", "sintel-ordered"] {
      let n = if label.has_prefix("cosmos") { 18192 } else { 21312 }
      let (input, expected) = corpus(n, label)
      measure(label, input, expected, smoke)
    }
    return
  }
  for
    label in [
      "short", "frames", "sparse", "widths", "deep", "ordered", "mixed", "late",
    ] {
    let (input, expected) = corpus(if smoke { 1000 } else { 10_000 }, label)
    measure(label, input, expected, smoke)
  }
  if smoke {
    println(
      "All eight distributions match the independently generated results.",
    )
  }
}
