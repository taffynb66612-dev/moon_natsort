///|
test "no flags" {
  guard parse_args([]) is Sort(opts, paths) else { fail("expected sort") }
  assert_true(opts == @moon_natsort.Options::default())
  assert_true(paths.is_empty())
}

///|
test "combined and repeated options" {
  guard parse_args(["-ir", "-r", "a", "-", "b"]) is Sort(opts, paths) else {
    fail("expected sort")
  }
  assert_true(opts.ignore_case && opts.descending)
  assert_eq(paths, ["a", "-", "b"])
}

///|
test "separate flags around files" {
  guard parse_args(["-i", "a", "-r"]) is Sort(opts, _) else {
    fail("expected sort")
  }
  assert_true(opts.ignore_case && opts.descending)
}

///|
test "end of flags" {
  guard parse_args(["--", "-i", "--help"]) is Sort(opts, paths) else {
    fail("expected sort")
  }
  assert_false(opts.ignore_case)
  assert_eq(paths, ["-i", "--help"])
}

///|
test "help aliases" {
  assert_true(parse_args(["--help"]) is Help)
  assert_true(parse_args(["-h"]) is Help)
}

///|
test "reject unknown flags" {
  assert_true(parse_args(["-rx"]) is Invalid("-rx"))
  assert_true(parse_args(["--bad"]) is Invalid("--bad"))
}
