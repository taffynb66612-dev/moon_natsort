///|
test "parse_args with empty input returns defaults and no files" {
  assert_eq(
    parse_args([]),
    Run({ opts: @moon_natsort.Options::default(), files: [], }),
  )
}

///|
test "parse_args supports -r, --reverse, -i, and --ignore-case" {
  assert_eq(
    parse_args(["-r"]),
    Run({ opts: @moon_natsort.Options::new(descending=true), files: [], }),
  )
  assert_eq(
    parse_args(["--reverse", "--ignore-case"]),
    Run({
      opts: @moon_natsort.Options::new(ignore_case=true, descending=true),
      files: [],
    }),
  )
  assert_eq(
    parse_args(["-i", "files.txt", "-r"]),
    Run({
      opts: @moon_natsort.Options::new(ignore_case=true, descending=true),
      files: ["files.txt"],
    }),
  )
}

///|
test "parse_args supports combined short flags" {
  assert_eq(
    parse_args(["-ri", "a.txt"]),
    Run({
      opts: @moon_natsort.Options::new(ignore_case=true, descending=true),
      files: ["a.txt"],
    }),
  )
  assert_eq(
    parse_args(["-ir"]),
    Run({
      opts: @moon_natsort.Options::new(ignore_case=true, descending=true),
      files: [],
    }),
  )
  assert_eq(parse_args(["-rh"]), ShowHelp)
}

///|
test "parse_args handles -h and --help" {
  assert_eq(parse_args(["-h"]), ShowHelp)
  assert_eq(parse_args(["--help"]), ShowHelp)
  assert_eq(parse_args(["-r", "--help", "a.txt"]), ShowHelp)
}

///|
test "parse_args handles -- separator and - stdin marker" {
  assert_eq(
    parse_args(["-i", "--", "-r", "--help", "a.txt"]),
    Run({
      opts: @moon_natsort.Options::new(ignore_case=true),
      files: ["-r", "--help", "a.txt"],
    }),
  )
  assert_eq(
    parse_args(["-", "extra.txt"]),
    Run({ opts: @moon_natsort.Options::default(), files: ["-", "extra.txt"], }),
  )
}

///|
test "parse_args rejects unknown short and long flags" {
  assert_eq(parse_args(["-z"]), InvalidArg("unknown option: -z"))
  assert_eq(parse_args(["-rx"]), InvalidArg("unknown option: -x"))
  assert_eq(parse_args(["--unknown"]), InvalidArg("unknown option: --unknown"))
}

///|
test "parse_env_args skips argv[0]" {
  assert_eq(
    parse_env_args(["natsort", "-r", "list.txt"]),
    Run({
      opts: @moon_natsort.Options::new(descending=true),
      files: ["list.txt"],
    }),
  )
  assert_eq(
    parse_env_args([]),
    Run({ opts: @moon_natsort.Options::default(), files: [], }),
  )
}

///|
test "help_text documents flags and usage" {
  let help = help_text()
  assert_true(help.contains("-r, --reverse"))
  assert_true(help.contains("-i, --ignore-case"))
  assert_true(help.contains("-h, --help"))
}
