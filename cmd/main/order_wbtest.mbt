///|
fn config_for(args : Array[String]) -> CliConfig raise {
  guard parse_args(args) is Run(cfg) else { fail("expected valid arguments") }
  cfg
}

///|
fn violation(
  flags : Array[String],
  lines : Array[String],
) -> (Int32, String)? raise {
  let state = OrderCheck::new(config_for(flags))
  for line in lines {
    state.accept(line) catch {
      OrderViolation(at, reason) => return Some((at, reason))
    }
  }
  None
}

///|
test "check and unique accept short, long and clustered flags" {
  let cfg = config_for(["--check", "--unique", "--ignore-case", "-r"])
  assert_true(
    cfg.check && cfg.unique && cfg.opts.ignore_case && cfg.opts.descending,
  )
  assert_eq(config_for(["-ciur", "-u"]), cfg)
  assert_true(help_text().contains("-c, --check"))
  assert_true(help_text().contains("-u, --unique"))
}

///|
test "after -- check and unique names are files" {
  let cfg = config_for(["--", "-c", "--unique"])
  assert_eq(cfg.files, ["-c", "--unique"])
  assert_false(cfg.check || cfg.unique)
}

///|
test "check reports the first inversion using one-based positions" {
  assert_eq(
    violation(["-c"], ["x2", "x10", "x9", "x1"]),
    Some((3, "out of order")),
  )
}

///|
test "check handles empty input, blank lines and ties" {
  assert_eq(violation(["-c"], []), None)
  assert_eq(violation(["-c"], [""]), None)
  assert_eq(violation(["-c"], ["", "", "a", "a"]), None)
  assert_eq(violation(["-cu"], ["", ""]), Some((2, "duplicate")))
}

///|
test "check applies descending and ignore-case" {
  assert_eq(violation(["-cri"], ["a10", "A2", "a2"]), None)
  assert_eq(violation(["-cri"], ["a2", "A10"]), Some((2, "out of order")))
}

///|
test "strict check rejects folded ties but accepts distinct padding" {
  assert_eq(violation(["-ciu"], ["x2", "X02"]), None)
  assert_eq(violation(["-ciu"], ["x2", "X2", "x1"]), Some((2, "duplicate")))
}

///|
test "strict path check recognizes mixed separators" {
  assert_eq(
    violation(["-cu", "--path-aware"], ["ep2/a", "ep2\\a"]),
    Some((2, "duplicate")),
  )
  assert_eq(violation(["-c", "--path-aware"], ["ep2/z", "ep02/a"]), None)
}

///|
test "unique keeps first spelling and handles non-adjacent duplicates" {
  let lines = ["x10", "X2", "", "x2", "x02", "", "X10"]
  config_for(["-iur"]).sort_lines(lines)
  assert_eq(lines, ["x10", "x02", "X2", ""])
}

///|
test "basename unique keeps first path for equal names" {
  let lines = ["z/b2", "x/b10", "a\\b2"]
  config_for(["--basename", "-u"]).sort_lines(lines)
  assert_eq(lines, ["z/b2", "x/b10"])
}

///|
test "unique handles empty and singleton lists" {
  let cfg = config_for(["-u"])
  let lines = []
  cfg.sort_lines(lines)
  assert_eq(lines, [])
  lines.push("only")
  cfg.sort_lines(lines)
  assert_eq(lines, ["only"])
}

///|
test "normal sort still retains all equal records" {
  let lines = ["X", "x", "X"]
  config_for(["-i"]).sort_lines(lines)
  assert_eq(lines, ["X", "x", "X"])
}
