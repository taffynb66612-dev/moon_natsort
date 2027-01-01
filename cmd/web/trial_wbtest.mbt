///|
test "trial IDs count empty rows and preserve source identities across newlines" {
  assert_eq(trial_rows("\u{FEFF}a10\r\na2\ra2\n\n", false), "[3,1,2,0]")
  assert_eq(trial_rows("a10\na2\na2\n\n", true), "[0,1,2,3]")
  assert_eq(trial_rows("", true), "[]")
}
