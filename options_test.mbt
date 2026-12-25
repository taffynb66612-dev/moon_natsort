///|
let reverse : @moon_natsort.Options = { ignore_case: false, descending: true, }

///|
let folded : @moon_natsort.Options = { ignore_case: true, descending: true, }

///|
test "ascending remains the default" {
  assert_false(@moon_natsort.Options::default().descending)
  assert_eq(@moon_natsort.sorted(["b", "A", "B"]), ["A", "B", "b"])
}

///|
test "descending reverses padding and prefixes" {
  assert_eq(
    @moon_natsort.sorted(["x1", "x01", "", "x1b", "x10"], opts=reverse),
    ["x10", "x1b", "x01", "x1", ""],
  )
}

///|
test "descending respects case by default" {
  assert_true(@moon_natsort.compare("Z2", "a1", opts=reverse) > 0)
  assert_true(@moon_natsort.compare("Z2", "a1", opts=folded) < 0)
}

///|
test "descending folded ties keep input order" {
  let xs = ["A2", "a10", "a2", "A10"]
  @moon_natsort.sort_in_place(xs, opts=folded)
  assert_eq(xs, ["a10", "A10", "A2", "a2"])
}

///|
test "case folding does not erase padding" {
  assert_true(@moon_natsort.compare("B01", "b1", opts=folded) < 0)
  assert_eq(@moon_natsort.compare("B01", "b01", opts=folded), 0)
}

///|
test "case folding leaves accented letters distinct" {
  assert_true(@moon_natsort.compare("É", "é", opts=folded) != 0)
}

///|
test "key sorting forwards both options" {
  let rows = [(1, "v2"), (2, "V10"), (3, "V2")]
  assert_eq(@moon_natsort.sorted_by_key(rows, r => r.1, opts=folded), [
    rows[1],
    rows[0],
    rows[2],
  ])
}
