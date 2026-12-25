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

///|
test "table-driven README 10 comparison examples" {
  let pairs = [
    ("file2.txt", "file10.txt"),
    ("v1.2.10", "v1.10.0"),
    ("a1", "a01"),
    ("a01", "a2"),
    ("a", "a0"),
    ("2", "10"),
    ("v99999999999999999999", "v100000000000000000000"),
    ("10a", "a1"),
    ("第2章", "第10章"),
    ("file2.txt", "file-2.txt"),
  ]
  for pair in pairs {
    let (left, right) = pair
    assert_eq(@moon_natsort.compare(left, right), -1)
    assert_eq(@moon_natsort.compare(right, left), 1)
  }
}

///|
test "table-driven real-world filenames and extensions" {
  let cases : Array[(Array[String], Array[String])] = [
    (
      ["backup_10.tar.gz", "backup_2.tar.gz", "backup_1.tar.gz"],
      ["backup_1.tar.gz", "backup_2.tar.gz", "backup_10.tar.gz"],
    ),
    (
      ["IMG_100.JPG", "IMG_20.JPG", "IMG_003.JPG", "IMG_3.JPG"],
      ["IMG_3.JPG", "IMG_003.JPG", "IMG_20.JPG", "IMG_100.JPG"],
    ),
    (
      ["report-2026-10.pdf", "report-2026-2.pdf", "report-2026-1.pdf"],
      ["report-2026-1.pdf", "report-2026-2.pdf", "report-2026-10.pdf"],
    ),
  ]
  for pair in cases {
    let (input, expected) = pair
    assert_eq(@moon_natsort.sorted(input), expected)
  }
}

///|
test "table-driven semantic versions and prerelease tags" {
  let input = [
    "v10.0.0", "v2.0.0", "v1.0.0-beta.2", "v1.0.0-alpha.10", "v1.0.0-alpha.2", "v1.0.0",
    "v0.10.0", "v0.9.0",
  ]
  assert_eq(@moon_natsort.sorted(input), [
    "v0.9.0", "v0.10.0", "v1.0.0", "v1.0.0-alpha.2", "v1.0.0-alpha.10", "v1.0.0-beta.2",
    "v2.0.0", "v10.0.0",
  ])
}

///|
test "table-driven IPv4 addresses and ports" {
  let addrs = [
    "192.168.1.10", "192.168.1.2", "10.0.1.1:80", "10.0.0.10:80", "10.0.0.2:443",
    "10.0.0.2:80",
  ]
  assert_eq(@moon_natsort.sorted(addrs), [
    "10.0.0.2:80", "10.0.0.2:443", "10.0.0.10:80", "10.0.1.1:80", "192.168.1.2",
    "192.168.1.10",
  ])
}

///|
test "table-driven ISO dates and numbered log filenames" {
  let logs = [
    "log-2026-10-1.txt", "log-2026-2-1.txt", "log-2026-1-10.txt", "log-2026-1-2.txt",
    "log-2026-01-02.txt",
  ]
  assert_eq(@moon_natsort.sorted(logs), [
    "log-2026-1-2.txt", "log-2026-01-02.txt", "log-2026-1-10.txt", "log-2026-2-1.txt",
    "log-2026-10-1.txt",
  ])
}

///|
test "table-driven nested paths with numbered directories" {
  let paths = [
    "dir10/file1.txt", "dir2/file10.txt", "dir2/file2.txt", "dir1/file9.txt", "dir1/file10.txt",
  ]
  assert_eq(@moon_natsort.sorted(paths), [
    "dir1/file9.txt", "dir1/file10.txt", "dir2/file2.txt", "dir2/file10.txt", "dir10/file1.txt",
  ])
}

///|
test "table-driven spreadsheet cell coordinates" {
  let cells = ["B10", "B2", "AA10", "AA2", "A20", "A10", "A2", "A1", "B1"]
  assert_eq(@moon_natsort.sorted(cells), [
    "A1", "A2", "A10", "A20", "AA2", "AA10", "B1", "B2", "B10",
  ])
}

///|
test "table-driven hierarchical section numbers" {
  let sections = ["10.1", "2.1", "1.10.10", "1.10.2", "1.10", "1.2", "1.1"]
  assert_eq(@moon_natsort.sorted(sections), [
    "1.1", "1.2", "1.10", "1.10.2", "1.10.10", "2.1", "10.1",
  ])
}

///|
test "table-driven whitespace and bracketed numbers" {
  let items = [
    "item [10]", "item [2]", "item (10)", "item (2)", "item 10", "item 2",
  ]
  assert_eq(@moon_natsort.sorted(items), [
    "item 2", "item 10", "item (2)", "item (10)", "item [2]", "item [10]",
  ])
}

///|
test "empty and single-element arrays sort cleanly" {
  let empty : Array[String] = []
  assert_eq(@moon_natsort.sorted(empty), [])
  @moon_natsort.sort_in_place(empty)
  assert_eq(empty, [])
  let empty_rows : Array[(Int32, String)] = []
  assert_eq(@moon_natsort.sorted_by_key(empty_rows, r => r.1), [])
  let single = ["only42"]
  assert_eq(@moon_natsort.sorted(single), ["only42"])
  @moon_natsort.sort_in_place(single)
  assert_eq(single, ["only42"])
}

///|
test "all-identical elements remain unchanged" {
  let items = ["dup10", "dup10", "dup10", "dup10"]
  assert_eq(@moon_natsort.sorted(items), ["dup10", "dup10", "dup10", "dup10"])
  let copy = items.copy()
  @moon_natsort.sort_in_place(
    copy,
    opts=@moon_natsort.Options::new(descending=true),
  )
  assert_eq(copy, ["dup10", "dup10", "dup10", "dup10"])
}

///|
test "already sorted and reverse-sorted arrays of 20 numbered items" {
  let asc_expected : Array[String] = []
  let desc_expected : Array[String] = []
  for i in 1..<=20 {
    asc_expected.push("item\{i}")
    desc_expected.push("item\{21 - i}")
  }
  assert_eq(@moon_natsort.sorted(asc_expected), asc_expected)
  assert_eq(@moon_natsort.sorted(desc_expected), asc_expected)
  let desc_opts = @moon_natsort.Options::new(descending=true)
  assert_eq(@moon_natsort.sorted(asc_expected, opts=desc_opts), desc_expected)
  assert_eq(@moon_natsort.sorted(desc_expected, opts=desc_opts), desc_expected)
}

///|
test "stability of sorted_by_key on equal keys in ascending order" {
  let rows = [
    (1, "item2"),
    (2, "item10"),
    (3, "item2"),
    (4, "item1"),
    (5, "item2"),
    (6, "item10"),
  ]
  assert_eq(@moon_natsort.sorted_by_key(rows, r => r.1), [
    (4, "item1"),
    (1, "item2"),
    (3, "item2"),
    (5, "item2"),
    (2, "item10"),
    (6, "item10"),
  ])
}

///|
test "stability of sorted_by_key on equal keys in descending order" {
  let rows = [
    (1, "item2"),
    (2, "item10"),
    (3, "item2"),
    (4, "item1"),
    (5, "item2"),
    (6, "item10"),
  ]
  let desc = @moon_natsort.Options::new(descending=true)
  assert_eq(@moon_natsort.sorted_by_key(rows, r => r.1, opts=desc), [
    (2, "item10"),
    (6, "item10"),
    (1, "item2"),
    (3, "item2"),
    (5, "item2"),
    (4, "item1"),
  ])
}

///|
test "stability of sorted_by_key on case-insensitive ties" {
  let rows = [(1, "App2"), (2, "app10"), (3, "app2"), (4, "APP2"), (5, "APP10")]
  let ci_asc = @moon_natsort.Options::new(ignore_case=true, descending=false)
  let ci_desc = @moon_natsort.Options::new(ignore_case=true, descending=true)
  assert_eq(@moon_natsort.sorted_by_key(rows, r => r.1, opts=ci_asc), [
    (1, "App2"),
    (3, "app2"),
    (4, "APP2"),
    (2, "app10"),
    (5, "APP10"),
  ])
  assert_eq(@moon_natsort.sorted_by_key(rows, r => r.1, opts=ci_desc), [
    (2, "app10"),
    (5, "APP10"),
    (1, "App2"),
    (3, "app2"),
    (4, "APP2"),
  ])
}

///|
test "order law: reflexivity across all option combinations" {
  let corpus = [
    "", " ", "-", "0", "00", "1", "01", "2", "10", "a", "A", "a0", "a1", "a01", "a1a",
    "a01a", "a!", "file2", "File2", "file-2", "第2章", "第10章", "🚀2", "99999999999999999999999999",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      for x in corpus {
        assert_eq(@moon_natsort.compare(x, x, opts~), 0)
      }
    }
  }
}

///|
test "order law: antisymmetry across adversarial corpus and all options" {
  let corpus = [
    "", " ", "!", "-", ".", "0", "00", "000", "1", "01", "2", "10", "10a", "2b",
    "A", "A1", "_", "_1", "a", "a0", "a1", "a01", "a1a", "a01a", "a!", "file2", "File2",
    "file-2", "第2章", "第10章", "🚀2", "🚀10",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      for x in corpus {
        for y in corpus {
          assert_eq(
            @moon_natsort.compare(x, y, opts~),
            -@moon_natsort.compare(y, x, opts~),
          )
        }
      }
    }
  }
}

///|
test "order law: strict weak ordering transitivity across all options" {
  let corpus = [
    "", "!", "-", "0", "00", "1", "01", "2", "10", "10a", "A", "A1", "_", "a", "a0",
    "a1", "a01", "a1a", "a01a", "a!", "file2", "File2", "第2章", "🚀2",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      for x in corpus {
        for y in corpus {
          let cxy = @moon_natsort.compare(x, y, opts~)
          for z in corpus {
            let cyz = @moon_natsort.compare(y, z, opts~)
            let cxz = @moon_natsort.compare(x, z, opts~)
            if cxy < 0 && cyz < 0 {
              assert_eq(cxz, -1)
            }
            if cxy == 0 && cyz == 0 {
              assert_eq(cxz, 0)
            }
            if cxy == 0 {
              assert_eq(cxz, cyz)
            }
          }
        }
      }
    }
  }
}

///|
test "sorted output is non-decreasing under compare for all options" {
  let corpus = [
    "file10.txt", "File2.txt", "file1.txt", "file02.txt", "file-2.txt", "", "0",
    "00", "10", "2", "第10章", "第2章", "🚀10", "🚀2", "A1", "a1",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      let out = @moon_natsort.sorted(corpus, opts~)
      assert_eq(out.length(), corpus.length())
      for i in 0..<(out.length() - 1) {
        assert_true(@moon_natsort.compare(out[i], out[i + 1], opts~) <= 0)
      }
    }
  }
}

///|
test "idempotence: sorting twice matches sorting once" {
  let input = [
    "z10", "Z2", "a01", "a1", "a10", "a2", "", "10", "2", "第10章", "第2章",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      let once = @moon_natsort.sorted(input, opts~)
      let twice = @moon_natsort.sorted(once, opts~)
      assert_eq(twice, once)
    }
  }
}

///|
test "permutation invariance on strictly distinct items" {
  let base = [
    "", "-", "0", "00", "1", "01", "2", "10", "a1", "a01", "a2", "a10", "file2.txt",
    "file-2.txt", "第2章", "第10章",
  ]
  let rev = base.copy()
  rev.rev_in_place()
  let rotated : Array[String] = []
  for i in 0..<base.length() {
    rotated.push(base[(i + 5) % base.length()])
  }
  for descending in [false, true] {
    let opts = @moon_natsort.Options::new(descending~)
    let s1 = @moon_natsort.sorted(base, opts~)
    let s2 = @moon_natsort.sorted(rev, opts~)
    let s3 = @moon_natsort.sorted(rotated, opts~)
    assert_eq(s1, s2)
    assert_eq(s2, s3)
  }
}

///|
test "non-ASCII letters remain case-sensitive under ASCII ignore_case" {
  let ci = @moon_natsort.Options::new(ignore_case=true)
  // U+00C4 ('Ä') < U+00E4 ('ä') are not folded by ASCII ignore_case.
  assert_eq(@moon_natsort.compare("Ä2", "ä2", opts=ci), -1)
  // ASCII prefix still folds while CJK/accented suffix stays exact.
  assert_eq(@moon_natsort.compare("Café2", "café10", opts=ci), -1)
  assert_eq(@moon_natsort.compare("PART2章", "part10章", opts=ci), -1)
}
