///|
/// The reference sorts every pair with the public comparator. Exercise
/// both paths into the new code and rejection without changing the input.
fn check_layouts(items : Array[String], eligible~ : Bool = true) -> Unit raise {
  let before = items.copy()
  for paths in [false, true] {
    for descending in [false, true] {
      for ignore_case in [false, true] {
        let opts = Options::new(ignore_case~, descending~)
        let expected = before.copy()
        expected
        .mut_view()
        .stable_sort_by((a, b) => {
          if paths {
            compare_path(a, b, opts~)
          } else {
            compare(a, b, opts~)
          }
        })
        match series_copy(items, paths, opts) {
          Some(result) => {
            assert_true(eligible)
            assert_eq(result, expected)
          }
          None => assert_false(eligible)
        }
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
}

///|
test "series: 511 falls through, 512 alternating rows qualify" {
  let rows = Array::makei(511, i => {
    if i % 2 == 0 {
      "img\{i}.png"
    } else {
      "clip\{511-i}.mp4"
    }
  })
  check_layouts(rows, eligible=false)
  rows.push("clip0.mp4")
  assert_true(batch_copy(rows, false, false) is None)
  assert_true(exception_copy(rows, false, Options::default()) is None)
  check_layouts(rows)
}

///|
test "series: interleaved image and metadata pairs arrive in reverse order" {
  let rows = Array::makei(602, i => {
    let number = 300 - i / 2
    if i % 2 == 0 {
      "帧🐇\{number}.json"
    } else {
      "帧🐇\{number}.exr"
    }
  })
  check_layouts(rows)
  let result = sorted(rows)
  for i in 0..<301 {
    assert_eq(result[i * 2], "帧🐇\{i}.exr")
    assert_eq(result[i * 2 + 1], "帧🐇\{i}.json")
  }
}

///|
test "series: three groups, one singleton between disjoint runs" {
  let rows = Array::makei(541, i => if i % 2 == 0 { "z\{i}" } else { "a\{i}" })
  rows[270] = "p7"
  check_layouts(rows)
  assert_eq(sorted(rows)[270], "p7")
}

///|
test "series: ties across both merge levels keep original case and slashes" {
  let names = ["ep02/f1", "EP02\\F1", "Ep02/f1", "ep02\\f1"]
  let rows = Array::makei(519, i => names[i * 3 % 4])
  check_layouts(rows)
  for descending in [true, false] {
    let opts = Options::new(ignore_case=true, descending~)
    assert_eq(sorted_paths(rows, opts~), rows)
  }
}

///|
test "series: padding across a component boundary precedes the next frame only in path mode" {
  let names = ["集02/f1", "集2/f9", "集02\\f1", "集2\\f9"]
  let rows = Array::makei(512, i => names[i % 4])
  check_layouts(rows)
  assert_eq(sorted_paths(rows)[0], "集2/f9")
  assert_eq(sorted(rows)[0], "集02/f1")
}

///|
test "series: overlapping six-column paths with nine-digit sparse IDs" {
  let rows = Array::makei(539, i => {
    let kind = if i % 2 == 0 { "mov" } else { "srt" }
    let id = if i % 11 == 0 { 999999999 } else { i * 231197 }
    "s\{i%3}/e0\{i%7}a\{i%9}/c\{i%4}_v\{i%2}-\{id}.\{kind}"
  })
  check_layouts(rows)
}

///|
test "series: a fifth layout in the final row must not discard the row" {
  let rows = Array::makei(527, i => {
    let suffix = ["a", "b", "c", "d"][i % 4]
    "frame\{i}.\{suffix}"
  })
  check_layouts(rows)
  rows.push("frame1.e")
  check_layouts(rows)
  for _ in 0..<7 {
    rows.push("frame1.e")
  }
  check_layouts(rows)
  rows.push("frame0.e")
  check_layouts(rows, eligible=false)
  assert_true(adaptive_copy(rows, false, Options::default()) is None)
}

///|
test "series: late unnumbered, very wide and seven-field names stay exact" {
  let rows = Array::makei(541, i => {
    if i % 2 == 0 {
      "d\{i}/file1"
    } else {
      "x\{i}"
    }
  })
  for
    last in [
      "",
      "封面",
      "d１２/file",
      "x0000000001",
      "x" + "9".repeat(4096),
      "a1b2c3d4e5f6g7",
    ] {
    rows[540] = last
    check_layouts(rows)
  }
}

///|
test "series: equal endpoints separated by case variants cannot be concatenated out of order" {
  let rows = Array::makei(512, i => if i % 2 == 0 { "f2" } else { "F2" })
  rows[511] = "F1"
  rows[510] = "f3"
  check_layouts(rows)
}

///|
test "series: basename keeps all parent variants in their original order" {
  let rows = Array::makei(557, i => {
    if i % 2 == 0 {
      "d\{557-i}/a2.png"
    } else {
      "x\{i}\\A2.png"
    }
  })
  check_layouts(rows)
  for descending in [true, false] {
    let opts = Options::new(ignore_case=true, descending~)
    assert_eq(sorted_paths(rows, basename=true, opts~), rows)
    let copy = rows.copy()
    sort_paths_in_place(copy, basename=true, opts~)
    assert_eq(copy, rows)
  }
}

///|
test "series: monotone detection checks every row and excludes reversed stable ties" {
  let rows = Array::makei(516, i => {
    let number = i / 2
    if i % 2 == 0 {
      "f\{number}.exr"
    } else {
      "f\{number}.json"
    }
  })
  let up = Options::new(ignore_case=true)
  let down = Options::new(descending=true, ignore_case=true)
  assert_eq(monotone_copy(rows, false, up), Some(rows))
  let expected = Array::makei(rows.length(), i => rows[rows.length() - 1 - i])
  assert_eq(monotone_copy(rows, false, down), Some(expected))
  rows[515] = "F257.EXR"
  assert_true(monotone_copy(rows, false, down) is None)
  assert_eq(monotone_copy(rows, false, up), Some(rows))
  check_layouts(rows)
  rows[515] = "f1.exr"
  assert_true(monotone_copy(rows, false, up) is None)
  check_layouts(rows)
}

///|
test "series: an unnumbered first row and alternate spellings among four layouts" {
  let rows = Array::makei(573, i => {
    let dir = ["a", "b", "c", "d"][i % 4]
    "\{dir}/f\{i%15}"
  })
  rows[0] = "readme"
  rows[4] = "A\\F3"
  rows[73] = "B/F2"
  rows[268] = "d\\f2"
  rows[572] = ".info"
  check_layouts(rows)
}

///|
test "series: too many interleaved layouts keep all original names on fallback" {
  let rows = Array::makei(577, i => {
    let ext = ["a", "b", "c", "d", "e"][i % 5]
    "img\{i%17}.\{ext}"
  })
  check_layouts(rows, eligible=false)
}

///|
test "series: provisional singletons count toward the exception limit and retain their indices" {
  let names = ["aa", "bb", "cc", "dd", "ee", "ff", "gg", "hh", "ii"]
  let rows = Array::makei(512, i => {
    let ext = ["img", "log", "mp", "wave"][i % 4]
    "\{ext}\{511-i}"
  })
  for i in 0..<8 {
    rows[i] = names[i] + "1"
  }
  guard split_series(rows) is Some((groups, exceptions)) else {
    fail("four repeated layouts fit alongside eight early singletons")
  }
  assert_eq(groups.length(), 4)
  exceptions.sort()
  assert_eq(exceptions, [0, 1, 2, 3, 4, 5, 6, 7])
  check_layouts(rows)
  rows[8] = "ii1"
  assert_true(split_series(rows) is None)
  check_layouts(rows, eligible=false)
}

///|
test "series: same numeric layout ranks unequal suffixes before padding, retaining folded ties" {
  let rows = Array::makei(569, i => {
    let suffix = ["", ".exr", ".EXR", ".json"][i % 4]
    let folder = if i % 5 == 0 { "02" } else { "2" }
    let frame = if i % 3 == 0 { "01" } else { "1" }
    "集\{folder}/f\{frame}\{suffix}"
  })
  guard split_series(rows) is Some((groups, _)) else {
    fail("expected layouts")
  }
  for paths in [true, false] {
    let opts = Options::new(ignore_case=true)
    assert_true(suffix_copy(rows, groups, paths, opts) is Some(_))
  }
  check_layouts(rows)
}

///|
test "series: a path boundary inside the changing suffix prevents suffix ranking" {
  let rows = Array::makei(529, i => {
    if i % 2 == 0 {
      "ep02/clip"
    } else {
      "ep2/raw"
    }
  })
  guard split_series(rows) is Some((groups, _)) else {
    fail("expected layouts")
  }
  let opts = Options::default()
  assert_true(suffix_copy(rows, groups, true, opts) is None)
  assert_true(suffix_copy(rows, groups, false, opts) is Some(_))
  assert_eq(sorted(rows)[0], "ep02/clip")
  assert_eq(sorted_paths(rows)[0], "ep2/raw")
  check_layouts(rows)
}

///|
test "series: column order for suffixes remains exact with a zero-only run" {
  let rows = Array::makei(659, i => {
    let suffix = ["字幕", ".jpg", ".音", "🐇"][i % 4]
    let width = 1 + i % 9
    "素材\{i%3}/v\{i%11}_f" + "0".repeat(width) + suffix
  })
  check_layouts(rows)
}

///|
test "series: ordered suffix keys can differ in padding on the last pair" {
  let rows = Array::makei(512, i => {
    let suffix = if i % 2 == 0 { "exr" } else { "json" }
    "f\{i/2}.\{suffix}"
  })
  check_layouts(rows)
  rows[510] = "f0255.exr"
  rows[511] = "f255.exr"
  check_layouts(rows)
  assert_eq(sorted(rows)[510], "f255.exr")
  rows.rev_in_place()
  check_layouts(rows)
}
