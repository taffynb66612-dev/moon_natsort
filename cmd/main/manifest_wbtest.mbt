///|
test "against: one reference plus stdin or a sequence of actual lists" {
  guard parse_args(["--against", "应交.txt"]) is Against(path, cfg, strict) else {
    fail("missing action")
  }
  assert_eq(path, "应交.txt")
  assert_true(cfg.files.is_empty())
  assert_false(strict)
  assert_eq(cfg.mode, Plain)
  guard parse_env_args([
      "natsort", "a", "--against=list.txt", "-", "b", "--strict",
    ])
    is Against(path, cfg, strict) else {
    fail("expected strict report")
  }
  assert_eq(path, "list.txt")
  assert_eq(cfg.files, ["a", "-", "b"])
  assert_true(strict)
}

///|
test "against: both equivalence options and descending reports are explicit" {
  guard parse_args(["-ri", "--strict", "--path-aware", "--against", "a", "b"])
    is Against(_, cfg, true) else {
    fail("flags")
  }
  assert_true(cfg.opts.ignore_case && cfg.opts.descending)
  assert_eq(cfg.mode, PathAware)
  assert_false(cfg.unique || cfg.check)
}

///|
test "against: do not accidentally consume an option or shared stdin as a reference" {
  for
    bad in [
      ["--against"],
      ["--against", ""],
      ["--against="],
      ["--against=-"],
      ["--against", "-"],
      ["--against", "--strict"],
      ["--against", "--"],
      ["--against", "-i"],
      ["--against", "--against=f"],
    ] {
    assert_true(parse_args(bad) is InvalidArg(_))
  }
}

///|
test "against: duplicate references and incompatible modes never win by argument order" {
  for
    flag in [
      "--audit", "--expect=1..9", "-c", "-u", "-icu", "--unique", "--check", "--basename",
      "--against=other",
    ] {
    assert_true(parse_args(["--against", "try", flag]) is InvalidArg(_))
    assert_true(parse_args([flag, "--against", "try"]) is InvalidArg(_))
  }
  assert_true(parse_args(["--against", "1", "--against", "2"]) is InvalidArg(_))
}

///|
test "against: explicit equals and double dash support literal option-like filenames" {
  guard parse_args(["--against=--strict", "--", "--audit", "--against=b", "-c"])
    is Against(path, cfg, false) else {
    fail("literal flags")
  }
  assert_eq(path, "--strict")
  assert_eq(cfg.files, ["--audit", "--against=b", "-c"])
  guard parse_args(["--", "--against", "--against=a"]) is Run(normal) else {
    fail("expected ordinary sort")
  }
  assert_eq(normal.files, ["--against", "--against=a"])
}

///|
test "against: help before IO includes a runnable example" {
  assert_eq(parse_args(["--against", "missing.txt", "--help"]), ShowHelp)
  assert_true(help_text().contains("--against FILE"))
  assert_true(
    help_text().contains(
      "--against examples/expected-delivery.txt examples/received.txt",
    ),
  )
}
