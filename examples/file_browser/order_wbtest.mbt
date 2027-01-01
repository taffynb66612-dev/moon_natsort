///|
fn ids(items : Array[Item]) -> Array[Int32] {
  items.map(item => item.id)
}

///|
test "name order is opt-in and does not mutate the source" {
  let items = sample()
  assert_eq(ids(display(items, Alphabetical)), [2, 4, 5, 1, 3])
  assert_eq(ids(display(items, Natural)), [4, 2, 5, 3, 1])
  assert_eq(ids(items), [1, 2, 3, 4, 5])
}

///|
test "reverse changes names but not the folder partition" {
  assert_eq(ids(display(sample(), Natural, descending=true)), [2, 4, 1, 3, 5])
}

///|
test "identical names retain selection identity in both directions" {
  let items : Array[Item] = [
    { id: 3, name: "cut2", folder: false, },
    { id: 9, name: "cut2", folder: true, },
    { id: 1, name: "cut2", folder: false, },
  ]
  for descending in [true, false] {
    assert_eq(ids(display(items, Natural, descending~)), [9, 3, 1])
  }
}

///|
test "a case tie has a deterministic secondary order" {
  let items : Array[Item] = [
    { id: 1, name: "a2", folder: false, },
    { id: 2, name: "A10", folder: false, },
    { id: 3, name: "A2", folder: false, },
  ]
  assert_eq(ids(display(items, Natural)), [3, 1, 2])
  assert_eq(ids(display(items, Natural, descending=true)), [2, 1, 3])
}

///|
test "padding breaks a tie only after comparing the remaining fields" {
  assert_true(compare_names("镜头2", "镜头02", Natural) < 0)
  assert_true(compare_names("镜头02-2", "镜头2-10", Natural) < 0)
}

///|
test "long decimal suffixes need no machine integer" {
  assert_true(
    compare_names(
      "cut9999999999999999999999999",
      "cut10000000000000000000000000",
      Natural,
    ) <
    0,
  )
  assert_eq(ids(display([], Natural)), [])
}

///|
test "compare the full name or explicitly prefer the stem" {
  let files = stems()
  assert_eq(ids(display(files, Natural)), [2, 1, 3])
  assert_eq(ids(display(files, StemFirst)), [3, 2, 1])
  assert_eq(ids(display(files, StemFirst, descending=true)), [1, 2, 3])
  assert_eq(ids(files), [1, 2, 3])
}

///|
test "dotfiles, empty extensions and the final dot" {
  for name in ["", ".", "..", ".gitignore", "clip10", "clip2.", "a.b."] {
    assert_eq(filename_parts(name), (name, ""))
  }
  assert_eq(filename_parts(".env.test"), (".env", "test"))
  assert_eq(filename_parts("clip.tar.gz"), ("clip.tar", "gz"))
  assert_eq(filename_parts("🎬2.中文"), ("🎬2", "中文"))
}

///|
test "stem first still compares extension numbers before exact spelling" {
  assert_true(compare_names("part", "part.json", StemFirst) < 0)
  assert_true(compare_names("take2.v2", "Take2.v10", StemFirst) < 0)
  assert_true(compare_names("take2.V2", "TAKE2.v2", StemFirst) > 0)
  assert_true(compare_names("take2.z", "take02.a", StemFirst) < 0)
  assert_true(
    compare_names(
      "帧2." + "9".repeat(300),
      "帧2.1" + "0".repeat(300),
      StemFirst,
    ) <
    0,
  )
}

///|
test "dotted folders use the full name and stay ahead of files" {
  let items : Array[Item] = [
    { id: 1, name: "part.rs", folder: false, },
    { id: 2, name: "part.rs", folder: true, },
    { id: 3, name: "part2.rs", folder: false, },
    { id: 4, name: "part2.rs", folder: true, },
    { id: 5, name: "part.rs", folder: false, },
  ]
  assert_eq(ids(display(items, StemFirst)), [4, 2, 1, 5, 3])
  assert_eq(ids(display(items, StemFirst, descending=true)), [2, 4, 3, 1, 5])
}

///|
test "a mixed list follows one strict order even at dot boundaries" {
  let names = [
    "part2.zip", "part", "part2", ".part", "part.txt", "Part", "part.tar.gz", "part02",
    "Part2.tar", "part02.rs", "part10.rs", "part.", "", ".", "..", ".part.rs",
  ]
  for a in names {
    assert_eq(compare_names(a, a, StemFirst), 0)
    for b in names {
      let ab = compare_names(a, b, StemFirst)
      let ba = compare_names(b, a, StemFirst)
      assert_eq(ab < 0, ba > 0)
      assert_eq(ab == 0, a == b)
      for c in names {
        if ab < 0 && compare_names(b, c, StemFirst) < 0 {
          assert_true(compare_names(a, c, StemFirst) < 0)
        }
      }
    }
  }
}
