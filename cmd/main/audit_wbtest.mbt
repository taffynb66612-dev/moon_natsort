///|
test "audit accepts stdin and multiple files in the supplied order" {
  assert_eq(parse_args(["--audit"]), Audit([], None, false))
  assert_eq(
    parse_args(["left.txt", "--audit", "-", "right.txt", "--strict"]),
    Audit(["left.txt", "-", "right.txt"], None, true),
  )
}

///|
test "audit supports both forms of an inclusive expected range" {
  let target = @moon_natsort.SequenceRange::parse("1..90")
  assert_eq(
    parse_args(["--expect", "001..090", "list", "--audit", "--strict"]),
    Audit(["list"], target, true),
  )
  assert_eq(
    parse_env_args(["natsort", "--audit", "--expect=1..90"]),
    Audit([], target, false),
  )
}

///|
test "audit rejects an empty, malformed, repeated or reversed range" {
  for
    bad in [
      ["--expect"],
      ["--expect="],
      ["--expect", "1...9"],
      ["--expect=3..1"],
      ["--expect", "0..2", "--expect=0..3"],
      ["--expect", "1..3", "--expect", "1..3"],
      ["--expect", "--strict"],
      ["--expect", "--", "5..7"],
    ] {
    assert_true(parse_args(["--audit"] + bad) is InvalidArg(_))
  }
}

///|
test "audit cannot silently discard an existing sort option" {
  for
    flag in [
      "-r", "--ignore-case", "-uc", "--check", "--unique", "--basename", "--path-aware",
    ] {
    assert_true(parse_args(["--audit", flag]) is InvalidArg(_))
    assert_true(parse_args([flag, "--audit"]) is InvalidArg(_))
  }
  assert_true(parse_args(["--strict"]) is InvalidArg(_))
  assert_true(parse_args(["--expect=0..9"]) is InvalidArg(_))
}

///|
test "names matching audit flags remain ordinary files after a double dash" {
  let files = ["--expect=1..8", "--audit", "--strict", "--expect", "2..3"]
  assert_eq(parse_args(["--audit", "--"] + files), Audit(files, None, false))
  guard parse_args(["--"] + files) is Run(cfg) else { fail("expected sort") }
  assert_eq(cfg.files, files)
}

///|
test "audit help is available before opening any input" {
  assert_eq(parse_args(["--audit", "--help", "missing"]), ShowHelp)
  assert_true(help_text().contains("--expect"))
  assert_true(help_text().contains("--strict"))
  assert_true(help_text().contains("--audit"))
}

///|
async test "audit row numbers include blank lines and span separate reads" {
  let names = []
  for
    content in [
      b"\xEF\xBB\xBFshot2.exr\r\nshot4.exr\r", b"\xEF\xBB\xBF\nshot02.exr\nnote.txt",
    ] {
    let (r, w) = @io.memory_pipe()
    @async.with_task_group(group => {
      group.spawn_bg(() => {
        defer w.close()
        w.write(content)
      })
      append_reader_lines(@io.Utf8Reader(r), names)
    })
  }
  let report = @moon_natsort.inspect_sequences(names)
  assert_eq(report.skipped_lines, [3, 5])
  assert_eq(report.groups[0].duplicates[0].lines, [1, 4])
  assert_eq(report.groups[0].missing[0].first, "3")
}

///|
test "audit accepts arbitrary-width identifiers without floating-point rounding" {
  let large = "1" + "0".repeat(64)
  let next = "1" + "0".repeat(63) + "1"
  guard parse_args(["--audit", "--expect=\{large}..\{next}"])
    is Audit(_, Some(range), _) else {
    fail("wide range missing")
  }
  let report = @moon_natsort.inspect_sequences(
    ["x\{next}", "x\{large}"],
    expected=range,
  )
  assert_true(report.clean)
  assert_eq(report.groups[0].last, next)
}
