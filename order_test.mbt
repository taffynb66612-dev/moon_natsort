///|
test "signed names treat minus as text" {
  assert_eq(@moon_natsort.compare("-2", "-10").compare(0), -1)
}

///|
test "decimal separator starts a new run" {
  assert_eq(@moon_natsort.compare("1.2", "1.10").compare(0), -1)
}

///|
test "extension after number" {
  assert_eq(@moon_natsort.compare("x2.jpg", "x2.png").compare(0), -1)
}

///|
test "spaces are significant" {
  assert_eq(@moon_natsort.compare(" x", "x").compare(0), -1)
}

///|
test "trailing tab after prefix" {
  assert_eq(@moon_natsort.compare("x", "x\t").compare(0), -1)
}

///|
test "null code unit preserved" {
  assert_eq(@moon_natsort.compare("x\u0000a", "x\u0000b").compare(0), -1)
}

///|
test "zero suffix after text" {
  assert_eq(@moon_natsort.compare("a0", "a00").compare(0), -1)
}

///|
test "later component decides version" {
  assert_eq(@moon_natsort.compare("1.02.9", "1.2.10").compare(0), -1)
}

///|
test "no Unicode normalization" {
  assert_eq(@moon_natsort.compare("é", "é").compare(0), -1)
}

///|
test "ASCII case before numeric order" {
  assert_eq(@moon_natsort.compare("Z100", "a1").compare(0), -1)
}

///|
test "text prefix before punctuation run" {
  assert_eq(@moon_natsort.compare("a2", "a-1").compare(0), -1)
}

///|
test "path components" {
  assert_eq(@moon_natsort.compare("d2/f9", "d10/f1").compare(0), -1)
}

///|
test "table of expected natural orders" {
  for
    (input, expected) in [
      (["a10", "a02", "a2"], ["a2", "a02", "a10"]),
      (["00", "0", "1", ""], ["", "0", "00", "1"]),
      (["z", "1", ".z"], [".z", "1", "z"]),
      (["v2b10", "v2b2", "v1"], ["v1", "v2b2", "v2b10"]),
    ] {
    assert_eq(@moon_natsort.sorted(input), expected)
  }
}

///|
test "empty arrays and singletons" {
  assert_eq(@moon_natsort.sorted([]), [])
  assert_eq(@moon_natsort.sorted([""]), [""])
}

///|
test "stable equal keys across a large interleaved array" {
  let rows = Array::makei(256, i => (i, if i % 2 == 0 { "x2" } else { "x10" }))
  let result = @moon_natsort.sorted_by_key(rows, r => r.1)
  for i in 0..<128 {
    assert_eq(result[i].0, i * 2)
    assert_eq(result[i + 128].0, i * 2 + 1)
  }
  assert_eq(rows[1].0, 1)
}

///|
test "order laws across all option combinations" {
  let xs = [
    "", "!", "0", "00", "09", "10", "a", "A", "a1", "A1", "a01", "a01z", "a1b", "a2",
    "a10", "a-1", "中2", "😀", "２",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts : @moon_natsort.Options = { ignore_case, descending, }
      let signs = xs.map(x => {
        xs.map(y => @moon_natsort.compare(x, y, opts~).compare(0))
      })
      for i in 0..<xs.length() {
        assert_eq(signs[i][i], 0)
        for j in 0..<xs.length() {
          assert_eq(signs[i][j], -signs[j][i])
          for k in 0..<xs.length() {
            if signs[i][j] <= 0 && signs[j][k] <= 0 {
              assert_true(signs[i][k] <= 0)
            }
          }
        }
      }
      let sorted = @moon_natsort.sorted(xs, opts~)
      assert_eq(@moon_natsort.sorted(sorted, opts~), sorted)
    }
  }
}
