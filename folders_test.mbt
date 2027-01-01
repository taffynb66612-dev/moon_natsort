///|
fn summarized(
  review : @moon_natsort.DeliveryReview,
) -> Array[(String, Int32, Int32, Int32)] {
  review.missing_folders.map(f => {
    (f.path, f.missing_rows, f.distinct_names, f.first_line)
  })
}

///|
test "folders: identical counts still expose the missing episode" {
  let a = ["ep1/c2", "ep1/c10", "ep2/c10", "ep2/c2", "title"]
  let b = ["ep1/c10", "ep1/c2", "ep1/c2", "title", "notes"]
  let review = @moon_natsort.inspect_delivery(a, b)
  assert_eq(summarized(review), [("ep2/", 2, 2, 3)])
  assert_eq(review.report, @moon_natsort.compare_manifests(a, b))
  assert_eq(review.report.matched, 3)
  assert_eq(review.report.missing[0].line, 4)
  assert_eq(a[2], "ep2/c10")
  assert_eq(b[2], "ep1/c2")
}

///|
test "folders: combine disjoint subtrees only at their shortest absent parent" {
  let a = [
    "day9/rushes/a", "day9/sub/b", "day9/sub/b", "day9/sub/c", "day9/txt",
  ]
  let review = @moon_natsort.inspect_delivery(a, ["other"])
  assert_eq(summarized(review), [("day9/", 5, 4, 1)])
  // An unexpected name under day9/titles disproves the parent hint.
  let partial = @moon_natsort.inspect_delivery(a, ["day9/titles/notes"])
  assert_eq(summarized(partial), [("day9/sub/", 3, 2, 2)])
  assert_eq(partial.report.unexpected[0].line, 1)
  assert_eq(partial.report.missing.length(), 5)
}

///|
test "folders: one matched or unlisted row rules out the entire prefix" {
  let a = ["A/1", "A/2", "A/3"]
  for
    received in ["A/1", "A/other", "A/deeper/other", "A/", "A/./other", "A//x"] {
    assert_true(
      @moon_natsort.inspect_delivery(a, [received]).missing_folders.is_empty(),
    )
  }
  assert_eq(summarized(@moon_natsort.inspect_delivery(a, ["A", "AB/1"])), [
    ("A/", 3, 3, 1),
  ])
}

///|
test "folders: copies preserve counts but one distinct name is not a group" {
  let a = ["DIR/X", "dir\\x", "Dir/x"]
  let opts = @moon_natsort.Options::new(ignore_case=true)
  let review = @moon_natsort.inspect_delivery(a, [], path_aware=true, opts~)
  assert_eq(review.report.missing.length(), 3)
  assert_true(review.missing_folders.is_empty())
  a.push("dir/x0")
  let combined = @moon_natsort.inspect_delivery(a, [], path_aware=true, opts~)
  assert_eq(summarized(combined), [("DIR/", 4, 2, 1)])
}

///|
test "folders: reversal changes group order only and preserves first spelling" {
  let a = ["EP10\\c30", "EP2\\c2", "ep10/c1", "ep2/c30", "Ep2/c2"]
  for descending in [false, true] {
    let opts = @moon_natsort.Options::new(ignore_case=true, descending~)
    let got = @moon_natsort.inspect_delivery(a, [], path_aware=true, opts~)
    let want = [("EP2\\", 3, 2, 2), ("EP10\\", 2, 2, 1)]
    assert_eq(summarized(got), if descending { want.rev() } else { want })
    assert_eq(
      got.report,
      @moon_natsort.compare_manifests(a, [], path_aware=true, opts~),
    )
  }
}

///|
test "folders: slash equivalence and ASCII folding are separate switches" {
  let a = ["Dir/a", "Dir/b"]
  let b = ["dir\\foreign"]
  for paths in [false, true] {
    for fold in [false, true] {
      let review = @moon_natsort.inspect_delivery(
        a,
        b,
        path_aware=paths,
        opts=@moon_natsort.Options::new(ignore_case=fold),
      )
      assert_eq(review.missing_folders.is_empty(), paths && fold)
      assert_eq(review.report.missing.length(), 2)
    }
  }
  let windows = ["Dir\\a", "Dir\\b"]
  assert_true(
    @moon_natsort.inspect_delivery(windows, []).missing_folders.is_empty(),
  )
}

///|
test "folders: directories and names with leading zeros stay distinct" {
  let a = ["ep02/x1", "ep2/x01", "ep2/x1", "ep02/x01", "ep20/x1", "ep20/x2"]
  let review = @moon_natsort.inspect_delivery(
    a,
    ["ep20/foreign"],
    path_aware=true,
  )
  assert_eq(summarized(review), [("ep2/", 2, 2, 2), ("ep02/", 2, 2, 1)])
  let plain = @moon_natsort.inspect_delivery(
    a,
    ["ep20/foreign"],
    opts=@moon_natsort.Options::new(descending=true),
  )
  assert_eq(summarized(plain), [("ep02/", 2, 2, 1), ("ep2/", 2, 2, 2)])
}

///|
test "folders: nested Unicode components, spaces and independent siblings" {
  let root = "🎬/第2场/"
  let a = [
    root + " A/图2",
    root + " a/图2",
    root + " A/图10",
    root + " a/图10",
  ]
  let b = [root + "备注"]
  let got = @moon_natsort.inspect_delivery(a, b, path_aware=true)
  assert_eq(summarized(got), [(root + " A/", 2, 2, 1), (root + " a/", 2, 2, 2)])
  let opts = @moon_natsort.Options::new(ignore_case=true)
  assert_eq(
    summarized(@moon_natsort.inspect_delivery(a, b, path_aware=true, opts~)),
    [(root + " A/", 4, 2, 1)],
  )
}

///|
test "folders: no path resolution or claims about malformed names" {
  let a = ["readme", "notes", ""]
  for
    stem in [
      "/full/", "C:/win/", "d:rel/", "./", "../", "dir/../", "dir//", "a/./", "\\\\server\\share\\",
      "a/../z/",
    ] {
    a.push(stem + "x")
    a.push(stem + "y")
  }
  a.push("d/a/")
  a.push("d/b/")
  a.push("z/.")
  a.push("z/..")
  a.push("z/existing")
  a.push("C:/a")
  a.push("C:/b")
  let one = @moon_natsort.inspect_delivery(["z/x", "z/.", "z/../y", "z//y"], [])
  assert_eq(one.report.missing.length(), 4)
  assert_true(one.missing_folders.is_empty())
  let review = @moon_natsort.inspect_delivery(a, [""], path_aware=true)
  assert_true(review.missing_folders.is_empty())
  assert_eq(review.report.blank_expected_lines, [3])
  assert_eq(review.report.missing.length(), a.length() - 1)
  assert_eq(review.report.blank_actual_lines, [1])
}

///|
test "folders: a dashboard cannot infer a clean delivery from no hints" {
  let empty = @moon_natsort.inspect_delivery([], [])
  assert_true(empty.missing_folders.is_empty())
  assert_false(empty.report.clean)
  let ok = @moon_natsort.inspect_delivery(["d/a", "d/b"], ["d/b", "d/a"])
  assert_true(ok.missing_folders.is_empty())
  assert_true(ok.report.clean)
  assert_true(
    @moon_natsort.inspect_delivery(["d/a"], []).missing_folders.is_empty(),
  )
}

///|
test "folders: a present parent with two missing children shows both groups" {
  let a = ["p/10/1", "p/2/1", "p/2/2", "p/10/2", "p/keep"]
  let got = @moon_natsort.inspect_delivery(a, ["p/keep"], path_aware=true)
  assert_eq(summarized(got), [("p/2/", 2, 2, 2), ("p/10/", 2, 2, 1)])
}

///|
test "folders: 10000 levels use an iterative index and only the final prefix is missing" {
  let path = "d/".repeat(10000)
  let a = [path + "尾/镜头10", path + "尾/镜头2"]
  let got = @moon_natsort.inspect_delivery(a, [path + "keep"], path_aware=true)
  assert_eq(summarized(got), [(path + "尾/", 2, 2, 1)])
}
