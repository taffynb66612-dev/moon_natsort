///|
fn measure(
  label : String,
  input : Array[String],
  expected : Array[String],
  smoke : Bool,
) -> Unit {
  let batch = @trials.Batch::new(input, expected)
  let rounds = if smoke { 1 } else { 10 }
  for round in 0..<rounds {
    for slot in 0..<4 {
      let strategy = @trials.method_at(round, slot)
      let millis = batch.time_ms(strategy)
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
    let n = match label {
      "cosmos" => 18192
      "sintel" => 21312
      "captions" => 10_000
      _ => abort("unknown dataset")
    }
    let (input, _) = @trials.corpus(n, label)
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
      let (input, expected) = @trials.corpus(
        if smoke {
          1000
        } else {
          10_000
        },
        label,
      )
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
      let (input, expected) = @trials.corpus(
        if smoke {
          1000
        } else {
          10_000
        },
        label,
      )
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
      let (input, expected) = @trials.corpus(100_000, label)
      measure(label, input, expected, smoke)
    }
    return
  }
  if args.contains("--catalogs") {
    for label in ["cosmos", "cosmos-ordered", "sintel", "sintel-ordered"] {
      let n = if label.has_prefix("cosmos") { 18192 } else { 21312 }
      let (input, expected) = @trials.corpus(n, label)
      measure(label, input, expected, smoke)
    }
    return
  }
  for
    label in [
      "short", "frames", "sparse", "widths", "deep", "ordered", "mixed", "late",
    ] {
    let (input, expected) = @trials.corpus(
      if smoke {
        1000
      } else {
        10_000
      },
      label,
    )
    measure(label, input, expected, smoke)
  }
  if smoke {
    println(
      "All eight distributions match the independently generated results.",
    )
  }
}
