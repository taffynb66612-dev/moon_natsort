///|
/// Exercise the verified branch and all public entry points against the
/// unoptimized two-item comparison. No library sort function is the oracle.
fn check_columns(items : Array[String]) -> Unit raise {
  let before = items.copy()
  for descending in [false, true] {
    let opts = Options::new(descending~, ignore_case=true)
    for paths in [false, true] {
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
      guard multi_field_copy(items, descending, paths) is Some(fast) else {
        fail("expected all fields to be recognized")
      }
      assert_eq(fast, expected)
      let copy = items.copy()
      if paths {
        assert_eq(sorted_paths(items, opts~), expected)
        sort_paths_in_place(copy, opts~)
      } else {
        assert_eq(sorted(items, opts~), expected)
        sort_in_place(copy, opts~)
      }
      assert_eq(copy, expected)
      assert_eq(items, before)
    }
  }
}

///|
test "fields: digit edges and non-ASCII literals are preserved exactly" {
  let parts = field_literals("13🐇.０02/第4季08").unwrap()
  assert_eq(parts.map(p => p.to_owned()), ["", "🐇.０", "/第", "季", ""])
  assert_true(read_fields(parts, "0🐇.０000000001/第000季7", [], 0))
  for
    name in [
      "", "1🐇.０2/第3季", "1🐇.０2/第3季4 ", "1🐇.０2/第季4", "1🐇.０2/第3季1234567890",
      "1🐇.02/第3季4", "1🐰.０2/第3季4",
    ] {
    assert_false(read_fields(parts, name, [], 0))
  }
}

///|
test "fields: field count, width and row limits protect fallback" {
  for name in ["", "abc", "V9", "a1234567890/2", "1-2-3-4-5-6-7"] {
    assert_true(field_literals(name) is None)
  }
  assert_true(multi_field_copy(Array::make(255, "1/2"), false, true) is None)
  let exact = Array::makei(256, i => "\{255-i}🐇\{i}")
  check_columns(exact)
}

///|
test "fields: path padding ends at a separator, text padding ends at EOF" {
  for sep in ["/", "\\", "//", "\\/part/"] {
    let a = "d02\{sep}x1"
    let b = "d2\{sep}x9"
    let items = Array::makei(256, i => if i % 2 == 0 { a } else { b })
    assert_eq(sorted(items)[0], a)
    assert_eq(sorted_paths(items)[0], b)
    check_columns(items)
  }
}

///|
test "fields: first unequal width wins only after all same-component values" {
  let sample = ["02-1", "2-09", "002-1", "2-1", "02-01", "2-001"]
  let items = Array::makei(300, i => sample[i % 6])
  let asc = sorted(items)
  let expected = ["2-1", "2-001", "02-1", "02-01", "002-1", "2-09"]
  for i in 0..<asc.length() {
    assert_eq(asc[i], expected[i / 50])
  }
  check_columns(items)
}

///|
test "fields: six numbers, adjacent padded ties and constant suffix columns" {
  let items = Array::makei(283, i => {
    let zero = if i % 3 == 0 { "0" } else { "" }
    "镜头\{zero}\{i%3}a\{i%2}/第\{i%7}章\\000/\{zero}\{i%5}.mp4"
  })
  check_columns(items)
}

///|
test "fields: long sparse offsets, fixed and dense columns in one permutation" {
  let items = Array::makei(307, i => {
    let k = i * 101 % 307
    "r\{(k%2)*999999999}/v\{999999999-k}-\{k*3000101}.take09"
  })
  check_columns(items)
}

///|
test "fields: skipped value passes still distinguish all-zero widths" {
  let pairs = ["a000/000", "a0/00", "a00/00", "a00/0", "a0/000"]
  check_columns(Array::makei(260, i => pairs[i % 5]))
}

///|
test "fields: malformed probes and late exceptions never reorder the input" {
  for i in [1, 128, 254, 255] {
    let items = Array::makei(256, k => "ep\{k%2}/file\{255-k}.jpg")
    items[i] = if i == 254 {
      "ep1/file00000000000001.jpg"
    } else {
      "ep1/file.jpg"
    }
    let original = items.copy()
    assert_true(batch_copy(items, false, false) is None)
    assert_eq(items, original)
    let expected = items.copy()
    expected.mut_view().stable_sort_by((a, b) => compare(a, b))
    assert_eq(sorted(items), expected)
  }
}

///|
test "fields: case and slash variations use path equivalence without breaking ties" {
  let keys = ["D8\\F02", "d8/f02", "d8/F02", "d8\\f02"]
  let items = Array::makei(268, i => keys[i % 4])
  assert_true(batch_copy(items, true, true) is None)
  let opts = Options::new(ignore_case=true, descending=true)
  assert_eq(sorted_paths(items, opts~), items)
}

///|
test "fields: equal basenames keep the order of differently numbered parents" {
  let items = Array::makei(270, i => "s\{i%17}/ep\{i%3}/f3")
  let opts = Options::new(descending=true)
  assert_eq(sorted_paths(items, opts~, basename=true), items)
  let copy = items.copy()
  sort_paths_in_place(copy, basename=true)
  assert_eq(copy, items)
}

///|
test "fields: original indices stay stable over sparse and dense scatters" {
  let first : FixedArray[Int32] = [1, 1, 0, 0, 1, 0, 1]
  let second : FixedArray[Int32] = [999999999, 0, 0, 0, 999999999, 999999999, 0]
  for descending in [false, true] {
    let positions = Positions::new(7, descending)
    positions.by_value(second, 0, 999999999)
    positions.by_value(first, 0, 1)
    if descending {
      assert_eq(positions.order, [0, 4, 1, 6, 5, 2, 3])
    } else {
      assert_eq(positions.order, [2, 3, 5, 1, 6, 0, 4])
    }
  }
}
