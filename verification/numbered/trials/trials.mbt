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
pub fn corpus(n : Int32, label : String) -> (Array[String], Array[String]) {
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
  // from the three early probes so this measures the late-exception path.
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
/// One prepared input is shared by all methods in the same run. The
/// before-image, independent expected order and checks stay off the timer.
struct Batch {
  input : Array[String]
  expected : Array[String]
  before : Array[String]
}

///|
pub fn Batch::new(input : Array[String], expected : Array[String]) -> Batch {
  { input, expected, before: input.copy(), }
}

///|
/// Export an input or reference order on request, outside the measured loop.
pub fn Batch::lines(self : Batch, reference~ : Bool = false) -> String {
  (if reference { self.expected } else { self.input }).join("\n")
}

///|
/// Williams design for four methods. Each method runs once at every
/// position and follows every other method once within four rounds.
pub fn method_at(round : Int32, position : Int32) -> String {
  let offset = match position {
    0 => 0
    1 => 1
    2 => 3
    3 => 2
    _ => abort("unknown position")
  }
  match (round + offset) % 4 {
    0 => "previous"
    1 => "cached"
    2 => "shared"
    _ => "adaptive"
  }
}

///|
/// A bad result or a mutated input invalidates the entire measurement.
/// A zero duration is possible on a coarse clock and remains zero.
pub fn Batch::time_ms(self : Batch, strategy : String) -> Double {
  let start = @bench.monotonic_clock_start()
  let result = run(strategy, self.input)
  let millis = @bench.monotonic_clock_end(start) / 1000.0
  guard! result == self.expected && self.input == self.before
  millis
}
