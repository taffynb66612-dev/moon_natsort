///|
test "path-aware options respect the terminator and both separators" {
  guard parse_args(["--path-aware", "-i", "--", "--basename"]) is Run(cfg) else {
    fail("expected path mode")
  }
  assert_eq(cfg.files, ["--basename"])
  assert_eq(cfg.compare_line("EP2\\img1", "ep2/img1"), 0)
  assert_eq(cfg.compare_line("ep2/img10", "ep02/img1"), -1)
}

///|
test "basename ignores parents and accepts reverse" {
  guard parse_args(["--basename", "-ri"]) is Run(cfg) else {
    fail("expected basename mode")
  }
  assert_eq(cfg.compare_line("ep2/img10", "ep1\\img2"), -1)
  assert_eq(cfg.compare_line("ep2/IMG1", "ep10/img1"), 0)
}

///|
test "reject conflicting path flags in either order" {
  assert_true(parse_args(["--basename", "--path-aware"]) is InvalidArg(_))
  assert_true(parse_args(["--path-aware", "--basename"]) is InvalidArg(_))
}
