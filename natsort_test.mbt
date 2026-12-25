///|
test "plain text falls back to dictionary order" {
  assert_true(@moon_natsort.compare("apple", "banana") < 0)
  assert_true(@moon_natsort.compare("banana", "apple") > 0)
  assert_eq(@moon_natsort.compare("apple", "apple"), 0)
}

///|
test "embedded numbers compare by value, not by character" {
  // Dictionary order would put "file10" before "file2".
  assert_true(@moon_natsort.compare("file2", "file10") < 0)
  assert_true(@moon_natsort.compare("file10", "file2") > 0)
  assert_true(@moon_natsort.compare("img9.png", "img10.png") < 0)
}

///|
test "numbers longer than 64 bits are compared exactly" {
  assert_true(
    @moon_natsort.compare("v99999999999999999999", "v100000000000000000000") < 0,
  )
}

///|
test "leading zeros only break ties" {
  assert_eq(@moon_natsort.compare("a1", "a1"), 0)
  assert_true(@moon_natsort.compare("a1", "a01") < 0)
  assert_true(@moon_natsort.compare("a01", "a001") < 0)
  // A leading zero never changes the numeric value.
  assert_true(@moon_natsort.compare("a01", "a2") < 0)
}

///|
test "case-insensitive option" {
  let ci : @moon_natsort.Options = {
    ..@moon_natsort.Options::default(),
    ignore_case: true,
  }
  assert_true(@moon_natsort.compare("File2", "file10", opts=ci) < 0)
  assert_eq(@moon_natsort.compare("ABC", "abc", opts=ci), 0)
  // Without the option, upper case and lower case stay different.
  assert_true(@moon_natsort.compare("ABC", "abc") != 0)
}

///|
test "sorted returns a new array in natural order" {
  let input = ["file10.txt", "file2.txt", "file1.txt", "file02.txt"]
  let out = @moon_natsort.sorted(input)
  assert_eq(out, ["file1.txt", "file2.txt", "file02.txt", "file10.txt"])
  // The input is left untouched.
  assert_eq(input, ["file10.txt", "file2.txt", "file1.txt", "file02.txt"])
}

///|
test "version-like names" {
  let out = @moon_natsort.sorted(["v1.10.0", "v1.2.0", "v1.2.10", "v1.2.3"])
  assert_eq(out, ["v1.2.0", "v1.2.3", "v1.2.10", "v1.10.0"])
}

///|
test "empty strings" {
  assert_eq(@moon_natsort.compare("", ""), 0)
  assert_true(@moon_natsort.compare("", "a") < 0)
}

///|
test "sort_in_place sorts the given array" {
  let items = ["chapter10", "chapter2", "chapter1"]
  @moon_natsort.sort_in_place(items)
  assert_eq(items, ["chapter1", "chapter2", "chapter10"])
}

///|
test "sorted_by_key sorts records by a string field" {
  let rows = [(3, "track10"), (1, "track2"), (2, "track1")]
  let out = @moon_natsort.sorted_by_key(rows, row => row.1)
  assert_eq(out, [(2, "track1"), (1, "track2"), (3, "track10")])
}

///|
test "comparison is antisymmetric on a sample set" {
  let xs = ["", "a", "a1", "a01", "a2", "a10", "b", "1", "01", "10", "file2b"]
  for x in xs {
    for y in xs {
      let cxy = @moon_natsort.compare(x, y)
      let cyx = @moon_natsort.compare(y, x)
      assert_true(cxy.compare(0) == cyx.compare(0) * -1)
    }
  }
}
