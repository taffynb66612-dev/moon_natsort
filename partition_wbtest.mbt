///|
/// Check that the numbered partition, not a prior fixed-layout strategy,
/// handles these inputs. The existing test helper also exercises both
/// public in-place sorts, paths, case folding, reversal and immutability.
fn check_partition(items : Array[String]) -> Unit raise {
  let opts = Options::default()
  assert_true(batch_copy(items, false, false) is None)
  assert_true(exception_copy(items, false, opts) is None)
  assert_true(partition_copy(items, false, opts) is Some(_))
  check_layouts(items, eligible=false)
}

///|
fn varied_tails(n : Int32) -> Array[String] {
  let endings = [".exr", ".json", ".png", ".txt", ".xml"]
  Array::makei(n, i => "clip\{i * 73 % 211}\{endings[i % 5]}")
}

///|
test "partition: minimum length and five interleaved sidecars" {
  let opts = Options::default()
  assert_true(partition_copy(varied_tails(1023), false, opts) is None)
  let rows = varied_tails(1024)
  check_partition(rows)
  assert_eq(sorted(rows)[:5].to_owned(), [
    "clip0.exr", "clip0.json", "clip0.png", "clip0.txt", "clip0.xml",
  ])
}

///|
test "partition: varying number starts in column zero, including zero and empty tails" {
  let endings = ["", "/", ".", "文", "X", "x", "/f02", "\\f2"]
  let rows = Array::makei(1057, i => "\{i % 37}\{endings[i % 8]}")
  check_partition(rows)
  assert_eq(sorted(rows)[0], "0")
}

///|
test "partition: back up from a shared digit in 19, 100 and 1000" {
  let rows = varied_tails(1037)
  for i in 0..<rows.length() {
    rows[i] = "场🎞/s02/f1" + rows[i][4:].to_owned()
  }
  rows[0] = "场🎞/s02/f19.d"
  rows[1] = "场🎞/s02/f100.d"
  assert_eq(primary_prefix(rows).unwrap().to_owned(), "场🎞/s02/f")
  check_partition(rows)
}

///|
test "partition: the first pair may disagree only in the tail" {
  let rows = varied_tails(1028)
  rows[1] = "clip0.xmp"
  assert_true(number_slot(rows[0], rows[1]) is None)
  check_partition(rows)
}

///|
test "partition: sparse primary values and unrestricted numbers in the tail" {
  let rows = Array::makei(1031, i => {
    let tag = ["a", "b", "c", "d", "e", "f", "g"][i % 7]
    "take\{i * 900019}/\{tag}\{i}"
  })
  rows[2] = "take999999999/x" + "9".repeat(4096)
  rows[3] = "take999999999/x" + "1".repeat(4097)
  check_partition(rows)
  assert_eq(sorted(rows)[1030], rows[3])
}

///|
test "partition: a later component cannot decide a path padding tie" {
  let rows = varied_tails(1061)
  rows[0] = "clip02/f1"
  rows[1] = "clip2/f9"
  // Keep the rest of the names above 2.
  for i in 2..<rows.length() {
    rows[i] = "clip5" + rows[i][4:].to_owned()
  }
  check_partition(rows)
  assert_eq(sorted(rows)[0], rows[0])
  assert_eq(sorted_paths(rows)[0], rows[1])
}

///|
test "partition: a zero-only primary run defers to text, then to earlier padding" {
  let rows = varied_tails(1061)
  rows[0] = "clip00.a1"
  rows[1] = "clip0.a01"
  rows[2] = "clip000000000.a0"
  check_partition(rows)
  assert_eq(sorted(rows)[:3].to_owned(), [rows[2], rows[1], rows[0]])
}

///|
test "partition: equal names across slashes and ASCII case retain source order" {
  let rows = varied_tails(1033)
  let group = ["clip999/Cam2", "clip999\\CAM2", "clip999/cam2"]
  rows[101] = group[0]
  rows[800] = group[1]
  rows[1031] = group[2]
  check_partition(rows)
  let opts = Options::new(ignore_case=true, descending=true)
  assert_eq(sorted_paths(rows, opts~)[:3].to_owned(), group)
}

///|
test "partition: reject a late invalid prefix or number without writing" {
  let opts = Options::default()
  for
    name in [
      "",
      "clip",
      "clIp0.exr",
      "clip２.doc",
      "clip0000000000",
      "clip" + "9".repeat(4096),
    ] {
    let rows = varied_tails(1031)
    rows[1029] = name
    let before = rows.copy()
    assert_true(partition_copy(rows, false, opts) is None)
    assert_eq(rows, before)
    let expected = before.copy()
    expected.mut_view().stable_sort_by((a, b) => compare(a, b))
    sort_in_place(rows)
    assert_eq(rows, expected)
  }
}

///|
test "partition: a sample can choose a later numeric column, validation must reject it" {
  let rows = varied_tails(1024)
  for i in [0, 1, 256, 512, 1023] {
    rows[i] = "clip77/take\{i}.exr"
  }
  assert_eq(primary_prefix(rows).unwrap().to_owned(), "clip77/take")
  assert_true(partition_copy(rows, true, Options::default()) is None)
  check_layouts(rows, eligible=false)
}

///|
test "partition: all equal primary values or unrelated names use general comparison" {
  let opts = Options::default()
  let flat = Array::makei(1024, i => if i % 2 == 0 { "s7" } else { "s7.x" })
  assert_true(partition_copy(flat, false, opts) is None)
  let other = Array::makei(1024, i => if i % 2 == 0 { "AA" } else { "ZZ" })
  assert_true(partition_copy(other, false, opts) is None)
}

///|
test "partition: when only the directory varies, basename keeps the input order" {
  let rows = varied_tails(1063).map(s => s + "/still009.png")
  check_partition(rows)
  for descending in [false, true] {
    let opts = Options::new(descending~)
    assert_eq(sorted_paths(rows, basename=true, opts~), rows)
  }
}
