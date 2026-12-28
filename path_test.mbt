///|
test "path mode orders episodes first and clips within each episode" {
  let items = ["ep10/clip2.mp4", "ep2/clip10.mp4", "ep2/clip2.mp4"]
  let original = items.copy()
  assert_eq(@moon_natsort.sorted_paths(items), [
    "ep2/clip2.mp4", "ep2/clip10.mp4", "ep10/clip2.mp4",
  ])
  assert_eq(items, original)
}

///|
test "directory padding is resolved before the next segment" {
  assert_eq(@moon_natsort.compare_path("ep2/z", "ep02/a"), -1)
  assert_eq(@moon_natsort.compare("ep2/z", "ep02/a"), 1)
  assert_eq(@moon_natsort.compare_path("ep02a/x", "ep2b/x"), -1)
  assert_eq(@moon_natsort.compare_path("ep2/0", "ep2/00"), -1)
}

///|
test "mixed separators compare equally without rewriting output paths" {
  let a = "C:\\shots/ep2\\x10"
  let b = "C:/shots\\ep2/x10"
  let c = "C:/shots/ep2/x3"
  assert_eq(@moon_natsort.compare_path(a, b), 0)
  assert_eq(@moon_natsort.sorted_paths([b, c, a]), [c, b, a])
}

///|
test "empty segments retain their positions including root and trailing slash" {
  assert_eq(@moon_natsort.sorted_paths([]), [])
  assert_eq(
    @moon_natsort.sorted_paths(["a/b", "/", "a/", "a//b", "", "a", "/a"]),
    ["", "/", "/a", "a", "a/", "a//b", "a/b"],
  )
  assert_eq(@moon_natsort.compare_path("a/\\b", "a//b"), 0)
}

///|
test "Chinese directories and supplementary characters preserve digit boundaries" {
  assert_eq(
    @moon_natsort.compare_path(
      "素材/第3集/🎬10", "素材\\第12集/🎬1",
    ),
    -1,
  )
  assert_eq(
    @moon_natsort.compare_path("素材/第3集/🎬9", "素材\\第3集/🎬10"),
    -1,
  )
}

///|
test "basename ignores parents and retains the first spelling on ties" {
  let a = "z/shot2.png"
  let b = "a\\shot2.png"
  let c = "shot10.png"
  assert_eq(@moon_natsort.compare_path(a, b, basename=true), 0)
  assert_eq(@moon_natsort.sorted_paths([a, c, b], basename=true), [a, b, c])
}

///|
test "basename includes empty final components" {
  assert_eq(
    @moon_natsort.sorted_paths(["x", "dir/", "", "dir\\"], basename=true),
    ["dir/", "", "dir\\", "x"],
  )
}

///|
test "descending folds case at every path level without reversing ties" {
  let opts = @moon_natsort.Options::new(ignore_case=true, descending=true)
  let items = ["A/clip2", "a/CLIP10", "a\\CLIP2", "a", "b/clip1"]
  assert_eq(@moon_natsort.sorted_paths(items, opts~), [
    "b/clip1", "a/CLIP10", "A/clip2", "a\\CLIP2", "a",
  ])
  assert_eq(@moon_natsort.sorted_paths(items, basename=true, opts~), [
    "a/CLIP10", "A/clip2", "a\\CLIP2", "b/clip1", "a",
  ])
}

///|
test "path and basename comparisons obey strict weak ordering in every mode" {
  let paths = [
    "", "/", "\\", "a", "A/", "a//2", "a/2", "A\\2", "a/02", "a/10", "a2/z", "a02/a",
    "b\\2", "b/2", "素材/🎬2", "素材/🎬10",
  ]
  for basename in [false, true] {
    for ignore_case in [false, true] {
      for descending in [false, true] {
        let opts = @moon_natsort.Options::new(ignore_case~, descending~)
        let cmp = paths.map(x => {
          paths.map(y => @moon_natsort.compare_path(x, y, basename~, opts~))
        })
        for i in 0..<paths.length() {
          assert_eq(cmp[i][i], 0)
          for j in 0..<paths.length() {
            assert_eq(cmp[i][j], -cmp[j][i])
            for k in 0..<paths.length() {
              if cmp[i][j] < 0 && cmp[j][k] < 0 {
                assert_true(cmp[i][k] < 0)
              }
              if cmp[i][j] == 0 {
                assert_eq(cmp[i][k], cmp[j][k])
              }
            }
          }
        }
      }
    }
  }
}
