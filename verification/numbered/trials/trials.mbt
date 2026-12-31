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
