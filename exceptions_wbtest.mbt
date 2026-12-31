///|
/// The baseline deliberately bypasses every batch optimization.
fn check_exceptions(items : Array[String], paths : Bool) -> Unit raise {
  let original = items.copy()
  for ignore_case in [true, false] {
    for descending in [false, true] {
      let opts = Options::new(ignore_case~, descending~)
      let expected = items.copy()
      expected
      .mut_view()
      .stable_sort_by((a, b) => {
        if paths {
          compare_path(a, b, opts~)
        } else {
          compare(a, b, opts~)
        }
      })
      guard exception_copy(items, paths, opts) is Some(actual) else {
        fail("expected sparse exception handling")
      }
      assert_eq(actual, expected)
      let copy = items.copy()
      if paths {
        sort_paths_in_place(copy, opts~)
        assert_eq(sorted_paths(items, opts~), expected)
      } else {
        sort_in_place(copy, opts~)
        assert_eq(sorted(items, opts~), expected)
      }
      assert_eq(copy, expected)
      assert_eq(items, original)
    }
  }
}

///|
test "exception: a sidecar at the start, middle and end cannot be discarded" {
  let rows = Array::makei(512, i => "file\{511-i}.exr")
  rows[0] = ".DS_Store"
  rows[256] = "frm00.json"
  rows[511] = "z.txt"
  check_exceptions(rows, false)
  let result = sorted(rows)
  assert_eq(result[0], ".DS_Store")
  assert_eq(result[510], "frm00.json")
  assert_eq(result[511], "z.txt")
}

///|
test "exception: the old penultimate outlier with two variable fields" {
  let rows = Array::makei(513, i => "dir\{i%15}/file\{i/15}.txt")
  rows[511] = "z-end"
  assert_true(batch_copy(rows, false, false) is None)
  check_exceptions(rows, false)
}

///|
test "exception: all original positions survive case-folded descending ties" {
  let rows = Array::make(521, "clip2")
  rows[0] = "CLIP2"
  rows[127] = "Clip2"
  rows[270] = "clIp2"
  rows[520] = "cliP2"
  check_exceptions(rows, false)
  for descending in [true, false] {
    assert_eq(
      sorted(rows, opts=Options::new(ignore_case=true, descending~)),
      rows,
    )
  }
}

///|
test "exception: alternate slashes and padding are compared at path boundaries" {
  let rows = Array::makei(523, i => {
    if i % 2 == 0 {
      "ep02/f1"
    } else {
      "ep2/f9"
    }
  })
  rows[3] = "ep2\\f9"
  rows[4] = "ep02\\f1"
  rows[101] = "EP2/F9"
  rows[310] = "ep2\\f000"
  check_exceptions(rows, true)
  check_exceptions(rows, false)
}

///|
test "exception: a very long digit run is merged with exact comparison" {
  let rows = Array::makei(512, i => "帧🐇\{i}.exr")
  rows[17] = "帧🐇" + "9".repeat(4096) + ".exr"
  rows[18] = "帧🐇" + "0".repeat(4096) + "3.exr"
  rows[19] = "帧🐇１２.exr"
  rows[20] = ""
  check_exceptions(rows, false)
}

///|
test "exception: a varying frame number follows a complex fixed prefix" {
  let rows = Array::makei(512, i => "s1/t2/c3/e4/m5/u6/a7/f\{i}.exr")
  rows[17] = "notes"
  check_exceptions(rows, true)
}

///|
test "exception: bounded minority and threshold guards leave all rows intact" {
  let opts = Options::default()
  let small = Array::make(511, "img3")
  small[1] = "notes"
  assert_true(exception_copy(small, false, opts) is None)
  let batch = Array::makei(512, i => "image\{i}")
  assert_true(exception_copy(batch, false, opts) is None)
  for i in 2..<10 {
    batch[i] = "other\{i}"
  }
  assert_true(exception_copy(batch, false, opts) is Some(_))
  batch[10] = "README"
  let original = batch.copy()
  assert_true(exception_copy(batch, false, opts) is None)
  assert_eq(batch, original)
  let expected = batch.copy()
  expected.mut_view().stable_sort_by((a, b) => compare(a, b))
  assert_eq(sorted(batch), expected)
}

///|
test "exception: hard cap holds even for more than 64 times 64 records" {
  let items = Array::makei(8192, i => "asset\{i}")
  let opts = Options::default()
  for i in 1..<65 {
    items[i] = "note"
  }
  assert_true(exception_copy(items, true, opts) is Some(_))
  items[65] = "note"
  assert_true(exception_copy(items, true, opts) is None)
}

///|
test "exception: a poor layout sample only loses the optimization" {
  let rows = Array::makei(512, i => "file\{511-i}.png")
  for i in [0, 64, 128, 192, 256, 319, 383, 447] {
    rows[i] = "readme"
  }
  assert_true(common_layout(rows) is None)
  let expected = rows.copy()
  expected.mut_view().stable_sort_by((a, b) => compare(a, b))
  assert_eq(sorted(rows), expected)
}

///|
test "exception: heterogeneous text without digits uses general stable order" {
  let rows = Array::makei(512, i => if i % 2 == 0 { "APPLE" } else { "apple" })
  let opts = Options::new(descending=true, ignore_case=true)
  assert_true(adaptive_copy(rows, false, opts) is None)
  assert_eq(sorted(rows, opts~), rows)
}
