///|
/// Reference order is defined by four already ordered prefixes and by
/// integer rank within a family. It does not use the comparator under test.
fn filename_at(rank : Int32) -> String {
  let n = rank % 2500 + 1
  match rank / 2500 {
    0 => "clip\{n}.mp4"
    1 => "img\{n}.png"
    2 => "part_\{n}.log"
    _ => "第\{n}章.txt"
  }
}

///|
/// 7919 and 10000 are coprime, so the walk visits each rank exactly once.
fn mixed_names() -> Array[String] {
  Array::makei(10_000, i => filename_at((7919 * i + 37) % 10_000))
}

///|
test "10,000 mixed filenames match every reference rank without mutating input" {
  let input = mixed_names()
  let original = input.copy()
  let result = @moon_natsort.sorted(input)
  assert_eq(result.length(), 10_000)
  for i in 0..<result.length() {
    assert_eq(result[i], filename_at(i))
  }
  assert_eq(input, original)
}

///|
/// Measure the public sorted-copy API, including its copy but excluding
/// input generation. Every iteration starts with the same shuffled input.
test "sorted 10,000 mixed filenames" (it : @bench.T) {
  let input = mixed_names()
  it.bench(fn() { it.keep(@moon_natsort.sorted(input)) })
}
