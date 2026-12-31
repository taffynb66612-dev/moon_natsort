///|
fn manifest_pairs(
  rows : Array[@moon_natsort.ManifestRow],
) -> Array[(Int32, String)] {
  rows.map(row => (row.line, row.name))
}

///|
test "delivery: order is irrelevant, expected duplicates and unnumbered files count" {
  let expected = ["镜头10.mov", "README", "镜头2.mov", "镜头2.mov"]
  let actual = expected.rev()
  let report = @moon_natsort.compare_manifests(expected, actual)
  assert_true(report.clean)
  assert_eq(report.matched, 4)
  assert_eq(report.expected_rows, 4)
  assert_eq(report.actual_rows, 4)
  assert_eq(expected, ["镜头10.mov", "README", "镜头2.mov", "镜头2.mov"])
  assert_eq(actual, ["镜头2.mov", "镜头2.mov", "README", "镜头10.mov"])
}

///|
test "delivery: an entire unseen directory and subtitles can be missing" {
  let report = @moon_natsort.compare_manifests(
    ["ep2/clip10", "ep1/clip1", "ep2/clip2", "片头.srt"],
    ["ep1/clip1"],
    path_aware=true,
  )
  assert_false(report.clean)
  assert_eq(manifest_pairs(report.missing), [
    (3, "ep2/clip2"),
    (1, "ep2/clip10"),
    (4, "片头.srt"),
  ])
}

///|
test "delivery: equal row counts can hide one omission, a surplus and an unrelated name" {
  let report = @moon_natsort.compare_manifests(["f2", "f2", "f10", "name"], [
    "f2", "name", "foreign", "name",
  ])
  assert_eq(report.matched, 2)
  assert_eq(manifest_pairs(report.missing), [(2, "f2"), (3, "f10")])
  assert_eq(manifest_pairs(report.extra_copies), [(4, "name")])
  assert_eq(manifest_pairs(report.unexpected), [(3, "foreign")])
  assert_false(report.clean)
}

///|
test "delivery: a never-requested name remains unexpected on every occurrence" {
  let report = @moon_natsort.compare_manifests(["expected"], [
    "new10", "new2", "new2", "expected",
  ])
  assert_eq(report.matched, 1)
  assert_true(report.extra_copies.is_empty())
  assert_eq(manifest_pairs(report.unexpected), [
    (2, "new2"),
    (3, "new2"),
    (1, "new10"),
  ])
}

///|
test "delivery: consume the earliest folded occurrences on each side" {
  let opts = @moon_natsort.Options::new(ignore_case=true, descending=true)
  let report = @moon_natsort.compare_manifests(
    ["A2", "B1", "a2", "a2", "A2"],
    ["a2", "b1", "A2", "B1", "b1"],
    opts~,
  )
  assert_eq(manifest_pairs(report.missing), [(4, "a2"), (5, "A2")])
  assert_eq(manifest_pairs(report.extra_copies), [(4, "B1"), (5, "b1")])
  assert_true(report.descending && report.ignore_case && !report.path_aware)
}

///|
test "delivery: the slash and ASCII fold switches are independent" {
  let a = ["片场/A2.PNG"]
  let b = ["片场\\a2.png"]
  let opts = @moon_natsort.Options::new(ignore_case=true)
  assert_false(@moon_natsort.compare_manifests(a, b).clean)
  assert_false(@moon_natsort.compare_manifests(a, b, opts~).clean)
  assert_false(@moon_natsort.compare_manifests(a, b, path_aware=true).clean)
  assert_true(
    @moon_natsort.compare_manifests(a, b, path_aware=true, opts~).clean,
  )
}

///|
test "delivery: directories, dot segments, repeated separators and padding are significant" {
  let expected = ["a/x", "p/y", "p/z", "p/f1", "p/end/"]
  let actual = ["b/x", "p/./y", "p//z", "p/f01", "p/end"]
  let report = @moon_natsort.compare_manifests(
    expected,
    actual,
    path_aware=true,
  )
  assert_eq(report.matched, 0)
  assert_eq(report.missing.length(), 5)
  assert_eq(report.unexpected.length(), 5)
}

///|
test "delivery: do not normalize Unicode, fold non-ASCII, or trim whitespace" {
  let expected = ["É", "e\u{301}", "x２", " space", "🐇", " "]
  let actual = ["é", "é", "x2", "space", "🐇", " "]
  let report = @moon_natsort.compare_manifests(
    expected,
    actual,
    opts=@moon_natsort.Options::new(ignore_case=true),
  )
  assert_eq(report.matched, 2)
  assert_eq(report.missing.length(), 4)
  assert_eq(report.unexpected.length(), 4)
  assert_true(report.blank_expected_lines.is_empty())
}

///|
test "delivery: blank lines never match and positions include them" {
  let report = @moon_natsort.compare_manifests(["", "a", "", "b", ""], [
    "a", "", "", "c",
  ])
  assert_eq(report.blank_expected_lines, [1, 3, 5])
  assert_eq(report.blank_actual_lines, [2, 3])
  assert_eq(manifest_pairs(report.missing), [(4, "b")])
  assert_eq(manifest_pairs(report.unexpected), [(4, "c")])
  assert_eq(report.matched, 1)
  assert_false(@moon_natsort.compare_manifests(["a", ""], ["a", ""]).clean)
}

///|
test "delivery: an empty reference or a missing delivery cannot pass" {
  for pair in [([], []), ([""], [""]), (["file"], []), ([], ["file"])] {
    let (expected, actual) = pair
    let report = @moon_natsort.compare_manifests(expected, actual)
    assert_false(report.clean)
    assert_eq(report.matched, 0)
    assert_eq(
      report.expected_rows,
      report.blank_expected_lines.length() + report.missing.length(),
    )
    assert_eq(
      report.actual_rows,
      report.blank_actual_lines.length() + report.unexpected.length(),
    )
  }
}

///|
test "delivery: reverse changes finding order, including component padding" {
  let paths = ["d02/f1", "d2/f9", "d10/f1"]
  let plain = @moon_natsort.compare_manifests(paths, [])
  let by_path = @moon_natsort.compare_manifests(paths, [], path_aware=true)
  let reverse = @moon_natsort.compare_manifests(
    paths,
    [],
    path_aware=true,
    opts=@moon_natsort.Options::new(descending=true),
  )
  assert_eq(plain.missing[0].line, 1)
  assert_eq(by_path.missing[0].line, 2)
  assert_eq(reverse.missing, by_path.missing.rev())
}

///|
test "delivery: long numeric IDs retain all significant digits and zeros" {
  let a = "f" + "9".repeat(4096)
  let b = "f1" + "0".repeat(4096)
  let padded = "f0" + "9".repeat(4096)
  let report = @moon_natsort.compare_manifests([b, padded, a, b], [b])
  assert_eq(manifest_pairs(report.missing), [(3, a), (2, padded), (4, b)])
}

///|
test "delivery: matching is exactly comparator equality for each option combination" {
  let names = [
    "f", "F", "f02", "F2", "F02", "d/f", "d\\f", "D/F", "d//f", "d/./f", "A\\\\x",
    "a//x", "É", "é", "e\u{301}", "２", "🐇", "ä", "A", "a", "a:", "A:", "\\",
    "/", "a0", "a00", "a0B", "A0b", "a00b",
  ]
  for path_aware in [false, true] {
    for ignore_case in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~)
      for a in names {
        for b in names {
          let order = if path_aware {
            @moon_natsort.compare_path(a, b, opts~)
          } else {
            @moon_natsort.compare(a, b, opts~)
          }
          let report = @moon_natsort.compare_manifests(
            [a],
            [b],
            path_aware~,
            opts~,
          )
          assert_eq(report.clean, order == 0)
        }
      }
    }
  }
}

///|
test "delivery: ten thousand shuffled names with a missing group and a surplus copy" {
  let expected = Array::makei(10000, i => "d\{i/100}/f\{i%100}.exr")
  let actual = Array::makei(10000, i => expected[(7919 * i + 37) % 10000]).filter(name => {
      !name.has_prefix("d42/")
    },
  )
  actual.push("d1/f7.exr")
  actual.push("readme")
  let report = @moon_natsort.compare_manifests(expected, actual)
  assert_eq(report.matched, 9900)
  assert_eq(report.missing.length(), 100)
  for i in 0..<100 {
    assert_eq(report.missing[i].name, expected[4200 + i])
    assert_eq(report.missing[i].line, 4201 + i)
  }
  assert_eq(manifest_pairs(report.extra_copies), [(9901, "d1/f7.exr")])
  assert_eq(manifest_pairs(report.unexpected), [(9902, "readme")])
}
