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
  let ci = @moon_natsort.Options::new(ignore_case=true)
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

///|
test "empty string sorts before every non-empty string" {
  let samples = [" ", "!", "-", "0", "00", "a", "A", "第1章", "🚀"]
  for s in samples {
    assert_eq(@moon_natsort.compare("", s), -1)
    assert_eq(@moon_natsort.compare(s, ""), 1)
  }
}

///|
test "pure numeric strings compare by exact numeric value" {
  let input = ["100", "20", "3", "0", "1", "2", "10"]
  assert_eq(@moon_natsort.sorted(input), ["0", "1", "2", "3", "10", "20", "100"])
}

///|
test "all-zero strings order by leading zero count" {
  let input = ["0000", "00", "0", "000", "1", "01"]
  assert_eq(@moon_natsort.sorted(input), ["0", "00", "000", "0000", "1", "01"])
  assert_eq(@moon_natsort.compare("0", "00"), -1)
  assert_eq(@moon_natsort.compare("000", "1"), -1)
}

///|
test "leading zeros across multiple numeric segments break ties left-to-right" {
  let input = ["a01b02", "a01b2", "a1b02", "a1b2"]
  assert_eq(@moon_natsort.sorted(input), ["a1b2", "a1b02", "a01b2", "a01b02"])
}

///|
test "fewer chunks wins before leading-zero tie-breaker" {
  let input = ["a01a", "a1a", "a01", "a1"]
  assert_eq(@moon_natsort.sorted(input), ["a1", "a01", "a1a", "a01a"])
  assert_eq(@moon_natsort.compare("v1.00", "v1.0.0"), -1)
}

///|
test "digit-start vs symbol-start and letter-start ordering" {
  let input = [
    "第1章", "a1", "_1", "A1", "10a", "2b", "0", ".1", "-1", "!1", " 1",
  ]
  assert_eq(@moon_natsort.sorted(input), [
    " 1", "!1", "-1", ".1", "0", "2b", "10a", "A1", "_1", "a1", "第1章",
  ])
}

///|
test "chunk prefix ordering for hyphen and underscore separators" {
  let files = ["file_2.txt", "file-2.txt", "file2.txt", "file10.txt"]
  assert_eq(@moon_natsort.sorted(files), [
    "file2.txt", "file10.txt", "file-2.txt", "file_2.txt",
  ])
  assert_eq(@moon_natsort.sorted(["aa", "a!", "a0", "a"]), [
    "a", "a0", "a!", "aa",
  ])
}

///|
test "extremely long numbers beyond 128 bits and heavy leading zeros" {
  let huge_a = "id_12345678901234567890123456789012345678901234567890"
  let huge_b = "id_12345678901234567890123456789012345678901234567891"
  let huge_c = "id_100000000000000000000000000000000000000000000000000"
  assert_eq(@moon_natsort.compare(huge_a, huge_b), -1)
  assert_eq(@moon_natsort.compare(huge_b, huge_c), -1)
  assert_eq(
    @moon_natsort.compare("n0000000000000000000000000000000000000009", "n10"),
    -1,
  )
}

///|
test "chinese and CJK text mixed with embedded ASCII numbers" {
  let chapters = ["第100章", "第10章", "第02章", "第2章", "第1章"]
  assert_eq(@moon_natsort.sorted(chapters), [
    "第1章", "第2章", "第02章", "第10章", "第100章",
  ])
  assert_eq(
    @moon_natsort.sorted(["画像10.png", "画像2.png", "画像1.png"]),
    ["画像1.png", "画像2.png", "画像10.png"],
  )
  assert_eq(@moon_natsort.sorted(["파일10", "파일2", "파일1"]), [
    "파일1", "파일2", "파일10",
  ])
}

///|
test "non-BMP emoji and surrogate pairs remain intact during splitting" {
  let items = ["🚀10", "🚀2", "图10🚀", "图2🚀", "图1🚀"]
  assert_eq(@moon_natsort.sorted(items), [
    "图1🚀", "图2🚀", "图10🚀", "🚀2", "🚀10",
  ])
}

///|
test "non-ASCII fullwidth digits are treated as text runs" {
  // Fullwidth '１' (U+FF11) < '２' (U+FF12), so "第１０章" < "第２章" lexically.
  assert_eq(@moon_natsort.compare("第１０章", "第２章"), -1)
  // ASCII digits still compare numerically alongside fullwidth characters.
  assert_eq(@moon_natsort.compare("全角2号", "全角10号"), -1)
}

///|
test "negative signs and dots act as literal delimiters" {
  assert_eq(@moon_natsort.sorted(["-10", "-2", "-1", "0", "1", "2", "10"]), [
    "-1", "-2", "-10", "0", "1", "2", "10",
  ])
  assert_eq(@moon_natsort.sorted(["1.10", "1.2", "1.02", "1.1"]), [
    "1.1", "1.2", "1.02", "1.10",
  ])
}

///|
test "text runs of different lengths use lexicographic order, not shortlex" {
  // "file" (len 4) must come before "img" (len 3), and "aardvark" before "b".
  assert_eq(@moon_natsort.compare("aardvark", "b"), -1)
  assert_eq(
    @moon_natsort.sorted([
      "img12.png", "file10.txt", "img3.png", "file2.txt", "file1.txt",
    ]),
    ["file1.txt", "file2.txt", "file10.txt", "img3.png", "img12.png"],
  )
}

///|
test "Options::default and Options::new produce expected defaults" {
  assert_eq(@moon_natsort.Options::default(), @moon_natsort.Options::new())
  assert_eq(@moon_natsort.Options::default().ignore_case, false)
  assert_eq(@moon_natsort.Options::default().descending, false)
  let both = @moon_natsort.Options::new(ignore_case=true, descending=true)
  assert_eq(both, { ignore_case: true, descending: true, })
}

///|
test "descending compare reverses strict order while preserving ties" {
  let desc = @moon_natsort.Options::new(descending=true)
  assert_eq(@moon_natsort.compare("file2", "file10", opts=desc), 1)
  assert_eq(@moon_natsort.compare("file10", "file2", opts=desc), -1)
  assert_eq(@moon_natsort.compare("a1", "a01", opts=desc), 1)
  assert_eq(@moon_natsort.compare("", "a", opts=desc), 1)
  assert_eq(@moon_natsort.compare("same10", "same10", opts=desc), 0)
}

///|
test "sorted with descending option orders high-to-low without mutating input" {
  let desc = @moon_natsort.Options::new(descending=true)
  let input = ["file2.txt", "file10.txt", "file1.txt", "file02.txt"]
  assert_eq(@moon_natsort.sorted(input, opts=desc), [
    "file10.txt", "file02.txt", "file2.txt", "file1.txt",
  ])
  assert_eq(input, ["file2.txt", "file10.txt", "file1.txt", "file02.txt"])
}

///|
test "sort_in_place and sorted_by_key respect descending option" {
  let desc = @moon_natsort.Options::new(descending=true)
  let versions = ["v1.2.0", "v1.10.0", "v1.2.10", "v1.2.3"]
  @moon_natsort.sort_in_place(versions, opts=desc)
  assert_eq(versions, ["v1.10.0", "v1.2.10", "v1.2.3", "v1.2.0"])
  let rows = [(1, "ep2"), (2, "ep10"), (3, "ep1")]
  assert_eq(@moon_natsort.sorted_by_key(rows, r => r.1, opts=desc), [
    (2, "ep10"),
    (1, "ep2"),
    (3, "ep1"),
  ])
}

///|
test "ignore_case folds ASCII letters across mixed numbers" {
  let ci = @moon_natsort.Options::new(ignore_case=true)
  let input = ["file10", "File2", "FILE1", "b1", "A2"]
  assert_eq(@moon_natsort.sorted(input, opts=ci), [
    "A2", "b1", "FILE1", "File2", "file10",
  ])
  // Leading-zero tie-breaker still works when text differs only by ASCII case.
  assert_eq(@moon_natsort.compare("file1", "File01", opts=ci), -1)
}

///|
test "descending combined with ignore_case" {
  let opts = @moon_natsort.Options::new(ignore_case=true, descending=true)
  let input = ["alpha2", "ALPHA10", "beta1", "Beta20", "alpha1"]
  assert_eq(@moon_natsort.sorted(input, opts~), [
    "Beta20", "beta1", "ALPHA10", "alpha2", "alpha1",
  ])
}

///|
test "descending sort preserves stability for case-insensitive ties" {
  let opts = @moon_natsort.Options::new(ignore_case=true, descending=true)
  // "file2" and "File2" compare equal (0), so their relative order must stay.
  assert_eq(
    @moon_natsort.sorted(["file2", "FILE10", "File2", "file1"], opts~),
    ["FILE10", "file2", "File2", "file1"],
  )
  assert_eq(
    @moon_natsort.sorted(["File2", "FILE10", "file2", "file1"], opts~),
    ["FILE10", "File2", "file2", "file1"],
  )
}

///|
test "descending compare is exact negation of ascending compare" {
  let samples = ["", "File1", "file1", "file01", "file2", "FILE10", "a", "10"]
  for ignore_case in [false, true] {
    let asc = @moon_natsort.Options::new(ignore_case~, descending=false)
    let desc = @moon_natsort.Options::new(ignore_case~, descending=true)
    for x in samples {
      for y in samples {
        assert_eq(
          @moon_natsort.compare(x, y, opts=desc),
          -@moon_natsort.compare(x, y, opts=asc),
        )
      }
    }
  }
}
