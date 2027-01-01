///|
/// Coprime stride for the sizes below. Input order is unrelated to
/// either axis and usually starts in the middle of an ID interval.
fn attachment_list(
  tails : Array[String],
  prefix~ : String = "clip",
  low~ : Int32 = 100007,
  height~ : Int32 = 1000,
) -> Array[String] {
  let k = tails.length()
  let n = height * k
  Array::makei(n, i => {
    let slot = (37 * i + 1751) % n
    "\{prefix}\{low + slot / k}\{tails[slot % k]}"
  })
}

///|
fn five_files() -> Array[String] {
  [".xml", ".png", ".json", ".exr", ".txt"]
}

///|
/// Force this strategy directly and also compare the public entry point
/// against an ordinary stable sort, including the rejected cases.
fn check_grid(
  rows : Array[String],
  prefix : String,
  accept : Bool,
  paths~ : Bool = false,
  opts~ : Options = Options::default(),
) -> Unit raise {
  let before = rows.copy()
  let reference = before.copy()
  reference
  .mut_view()
  .stable_sort_by((a, b) => {
    if paths {
      compare_path(a, b, opts~)
    } else {
      compare(a, b, opts~)
    }
  })
  match grid_copy(rows, prefix[:], paths, opts) {
    Some(actual) => {
      assert_true(accept)
      assert_eq(actual, reference)
    }
    None => assert_false(accept)
  }
  if paths {
    assert_eq(sorted_paths(rows, opts~), reference)
  } else {
    assert_eq(sorted(rows, opts~), reference)
  }
  assert_eq(rows, before)
}

///|
test "grid: wrap a numeric interval with either direction and compare all APIs" {
  let rows = attachment_list(five_files())
  let prefix = primary_prefix(rows).unwrap()
  assert_eq(prefix.to_owned(), "clip")
  assert_true(batch_copy(rows, false, false) is None)
  assert_true(exception_copy(rows, false, Options::default()) is None)
  assert_true(grid_copy(rows, prefix, false, Options::default()) is Some(_))
  check_layouts(rows, eligible=false)
  assert_eq(sorted(rows)[:5].to_owned(), [
    "clip100007.exr", "clip100007.json", "clip100007.png", "clip100007.txt", "clip100007.xml",
  ])
}

///|
test "grid: zero, changing unpadded widths and an empty tail at column zero" {
  let rows = attachment_list(
    ["", ".a1", ".a01", ".a10", ".a2"],
    prefix="",
    low=0,
  )
  check_grid(rows, "", true)
  assert_eq(sorted(rows)[:5].to_owned(), ["0", "0.a1", "0.a01", "0.a2", "0.a10"])
}

///|
test "grid: path segments and natural tails under a shared CJK directory" {
  let prefix = "素材🎞/第02场/clip"
  let rows = attachment_list(
    [
      "/字幕2", "\\字幕10", ".v02/a1", ".v2/b10", ".V02/a3", "/v2", "", "🎬",
    ],
    prefix~,
  )
  for paths in [true, false] {
    for descending in [true, false] {
      check_grid(
        rows,
        prefix,
        true,
        paths~,
        opts=Options::new(ignore_case=true, descending~),
      )
    }
  }
  assert_true(sorted_paths(rows) != sorted(rows))
}

///|
test "grid: batch size, column limit and signed arithmetic boundaries" {
  let opts = Options::default()
  let too_few = attachment_list(five_files(), height=819)
  assert_true(grid_copy(too_few, "clip", false, opts) is None)
  let thirty_two = Array::makei(32, i => ".v\{i}")
  let rows = attachment_list(thirty_two, low=999999872, height=128)
  assert_eq(rows.length(), 4096)
  check_grid(rows, "clip", true, opts=Options::new(descending=true))
  assert_eq(sorted(rows)[4095], "clip999999999.v31")
  thirty_two.push(".v32")
  let too_many = attachment_list(thirty_two, height=128)
  assert_true(grid_copy(too_many, "clip", false, opts) is None)
  let short = attachment_list([".1", ".2", ".3", ".4"], height=1024)
  assert_true(grid_copy(short, "clip", false, opts) is None)
  rows.push(rows[0])
  assert_true(grid_copy(rows, "clip", false, opts) is None)
}

///|
test "grid: all fixed padding is safe, a late inconsistent width falls back" {
  let rows = attachment_list(five_files(), prefix="clip00")
  check_grid(rows, "clip", true)
  let last = rows.length() - 1
  rows[last] = "clip" + rows[last][6:].to_owned()
  check_grid(rows, "clip", false)
  check_grid(
    rows,
    "clip",
    false,
    paths=true,
    opts=Options::new(descending=true),
  )
}

///|
test "grid: never collapse distinct spellings that tie after normalization" {
  let rows = attachment_list([".raw", ".Raw", ".y", ".x", ".a"])
  check_grid(rows, "clip", true)
  check_grid(
    rows,
    "clip",
    false,
    opts=Options::new(ignore_case=true, descending=true),
  )
  let paths = attachment_list(["/a", "\\a", ".x", ".y", ".z"])
  check_grid(paths, "clip", true)
  check_grid(paths, "clip", false, paths=true)
}

///|
test "grid: a valid suffix first seen after sampling must not get a guessed rank" {
  let rows = attachment_list(five_files())
  let last = rows.length() - 2
  rows[last] = rows[last] + ".new"
  assert_true(
    attachment_ranks(rows, "clip", true, Options::default()) is Some(_),
  )
  check_grid(rows, "clip", false, paths=true)
}

///|
test "grid: reject a gap spanning the height and invalid or oversized late fields" {
  let rows = attachment_list(five_files())
  for
    invalid in [
      "clip101007.xml",
      "clip1000000000.png",
      "clip",
      "",
      "clIp100007.exr",
      "clip２.exr",
      "clip100007" + "9".repeat(300),
      "clip100007" + "x".repeat(97),
    ] {
    rows[rows.length() - 2] = invalid
    check_grid(rows, "clip", false)
  }
}

///|
test "grid: a suffix at the UTF-16 length cap is checked in full" {
  let tail = "🎞".repeat(47)
  let rows = attachment_list([tail + "a0", tail + "a1", tail + "b2", ".z", ".q"])
  check_grid(rows, "clip", true)
  let long = attachment_list([tail + "a00", ".x", ".y", ".z", ".q"])
  check_grid(long, "clip", false)
}

///|
test "grid: bounded duplicate repairs preserve order at both ends and across the cut" {
  let rows = attachment_list(five_files())
  let originals = rows.copy()
  for count in [1, 3, 63, 64, 65] {
    for i in 0..<count {
      rows[rows.length() - 1 - i] = originals[[0, 3, 27, 8, 11][i % 5]]
    }
    for descending in [true, false] {
      check_grid(
        rows,
        "clip",
        count <= 64,
        paths=true,
        opts=Options::new(descending~),
      )
    }
  }
}

///|
test "grid: one missing ID and repeated first and last cells" {
  let rows = attachment_list(five_files())
  let n = rows.length()
  for i in 0..<n {
    if rows[i].has_prefix("clip100500.") {
      rows[i] = if i % 2 == 0 { "clip100007.exr" } else { "clip101006.xml" }
    }
  }
  check_grid(rows, "clip", true)
  check_grid(rows, "clip", true, opts=Options::new(descending=true))
}

///|
/// Every length-five assignment of records to cells (including all
/// collisions), at every possible cut. Tags keep equal rows distinguishable
/// so a reversed group would fail even if the strings ordinarily matched.
test "grid: exhaustive small rotations and stable hole repair" {
  for code in 0..<3125 {
    let mut cursor = code
    let cells = Array::make(5, "")
    let copies = []
    let groups : Array[Array[String]] = Array::makei(5, _ => [])
    for record in 0..<5 {
      let slot = cursor % 5
      cursor = cursor / 5
      let tag = "record\{record}"
      groups[slot].push(tag)
      if cells[slot].is_empty() {
        cells[slot] = tag
      } else {
        copies.push((slot, tag))
      }
    }
    for cut in 0..<5 {
      let out = cells.copy()
      let expected = []
      for i in 0..<5 {
        for tag in groups[(cut + i) % 5] {
          expected.push(tag)
        }
      }
      finish_grid(out, cut, copies.copy())
      assert_eq(out, expected)
    }
  }
}
