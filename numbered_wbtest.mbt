///|
test "probe identifies an entire digit run and rejects overlapping text" {
  guard number_slot("🐰clip19.v2", "🐰clip100.v2") is Some(slot) else {
    fail("expected a slot")
  }
  assert_eq(slot.prefix.to_owned(), "🐰clip")
  assert_eq(slot.suffix.to_owned(), ".v2")
  assert_eq(slot.read("🐰clip000001234.v2"), 1234)
  assert_eq(slot.read("🐰clip999999999.v2"), 999999999)
  for
    wrong in [
      "🐰clip.v2", "🐰clip1234567890.v2", "🐰clip１２.v2", "🐰clip1.v3",
      "🐰Clip1.v2", "🐰cli", "",
    ] {
    assert_eq(slot.read(wrong), -1)
  }
  assert_true(number_slot("😀1", "😃1") is None)
}

///|
test "verified dense and sparse batches take the optimized branch" {
  for step in [1, 2, 3, 257, 999983] {
    let input = Array::makei(128, i => "a\{(i * 53 % 128) * step}")
    guard numbered_copy(input, false) is Some(sorted) else {
      fail("not recognized")
    }
    assert_eq(sorted, Array::makei(128, i => "a\{i * step}"))
    input[126] = "a2?"
    assert_true(numbered_copy(input, false) is None)
  }
  assert_true(numbered_copy(Array::make(63, "img2"), true) is None)
}

///|
test "radix positions retain equal original records in both directions" {
  let keys = ["00", "1", "01", "00", "01", "1", "0", "000", "0", "1"]
  let values = FixedArray::makei(keys.length(), i => {
    if keys[i].has_suffix("1") {
      1
    } else {
      0
    }
  })
  let asc = radix_positions(keys, values, 1, 0, true, false)
  let desc = radix_positions(keys, values, 1, 0, true, true)
  assert_eq(asc, [6, 8, 0, 3, 7, 1, 5, 9, 2, 4])
  assert_eq(desc, [2, 4, 1, 5, 9, 7, 0, 3, 6, 8])
}
