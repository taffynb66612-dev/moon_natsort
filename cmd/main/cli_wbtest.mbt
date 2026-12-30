///|
test "parse_args with empty input returns defaults and no files" {
  assert_eq(
    parse_args([]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::default(),
      files: [],
    }),
  )
}

///|
test "parse_args supports -r, --reverse, -i, and --ignore-case" {
  assert_eq(
    parse_args(["-r"]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::new(descending=true),
      files: [],
    }),
  )
  assert_eq(
    parse_args(["--reverse", "--ignore-case"]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::new(ignore_case=true, descending=true),
      files: [],
    }),
  )
  assert_eq(
    parse_args(["-i", "files.txt", "-r"]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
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
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::new(ignore_case=true, descending=true),
      files: ["a.txt"],
    }),
  )
  assert_eq(
    parse_args(["-ir"]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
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
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::new(ignore_case=true),
      files: ["-r", "--help", "a.txt"],
    }),
  )
  assert_eq(
    parse_args(["-", "extra.txt"]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::default(),
      files: ["-", "extra.txt"],
    }),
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
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::new(descending=true),
      files: ["list.txt"],
    }),
  )
  assert_eq(
    parse_env_args([]),
    Run({
      mode: Plain,
      check: false,
      unique: false,
      opts: @moon_natsort.Options::default(),
      files: [],
    }),
  )
}

///|
test "help_text documents flags and usage" {
  let help = help_text()
  assert_true(help.contains("-r, --reverse"))
  assert_true(help.contains("-i, --ignore-case"))
  assert_true(help.contains("-h, --help"))
}

///|
test "format_lines handles empty and non-empty lists" {
  assert_eq(format_lines([]), "")
  assert_eq(format_lines(["a1"]), "a1\n")
  assert_eq(
    format_lines(["file1", "file2", "file10"]),
    "file1\nfile2\nfile10\n",
  )
}

///|
async test "append_reader_lines handles LF, CRLF, and sorts with options" {
  let (r, w) = @io.memory_pipe()
  @async.with_task_group(group => {
    group.spawn_bg(() => {
      defer w.close()
      w.write(b"file10.txt\r\nFile2.txt\nfile1.txt\r\nFILE02.txt")
    })
    let lines : Array[String] = []
    append_reader_lines(@io.Utf8Reader(r), lines)
    @moon_natsort.sort_in_place(
      lines,
      opts=@moon_natsort.Options::new(ignore_case=true, descending=true),
    )
    assert_eq(lines, ["file10.txt", "FILE02.txt", "File2.txt", "file1.txt"])
  })
}

///|
async test "append_reader_lines handles empty stream" {
  let (r, w) = @io.memory_pipe()
  @async.with_task_group(group => {
    group.spawn_bg(() => w.close())
    let lines : Array[String] = []
    append_reader_lines(@io.Utf8Reader(r), lines)
    assert_eq(lines, [])
  })
}

///|
async test "append_reader_lines strips leading UTF-8 BOM from first line" {
  let (r, w) = @io.memory_pipe()
  @async.with_task_group(group => {
    group.spawn_bg(() => {
      defer w.close()
      w.write(b"\xEF\xBB\xBFfile10.txt\nfile2.txt\nfile1.txt\n")
    })
    let lines : Array[String] = []
    append_reader_lines(@io.Utf8Reader(r), lines)
    @moon_natsort.sort_in_place(lines)
    assert_eq(lines, ["file1.txt", "file2.txt", "file10.txt"])
  })
}

///|
test "repeated flags and options after a filename" {
  guard parse_args(["-ir", "a", "-r", "-", "b"]) is Run(cfg) else {
    fail("expected sort")
  }
  assert_true(cfg.opts.ignore_case && cfg.opts.descending)
  assert_eq(cfg.files, ["a", "-", "b"])
}

///|
test "CRLF is one terminator at every chunk boundary, including after CR" {
  let input = "\u{FEFF}ab3\r\r\nab4\n\rab5\r"
  for split in 0..<=input.length() {
    let lines : Array[String] = []
    let stream = LineStream::new()
    stream.feed(input[:split].to_owned(), line => lines.push(line))
    stream.feed("", line => lines.push(line))
    stream.feed(input[split:].to_owned(), line => lines.push(line))
    assert_eq(lines, ["ab3", "", "ab4", "", "ab5"])
    assert_true(stream.pending.is_empty())
  }
}

///|
async test "CR-only, BOM-only and unterminated UTF-8 files keep logical lines" {
  let lines : Array[String] = []
  for bytes in [b"\xEF\xBB\xBF", b"a10\ra2\r", b"\n\xF0\x9F\x98\x80\rx"] {
    let (r, w) = @io.memory_pipe()
    @async.with_task_group(group => {
      group.spawn_bg(() => {
        defer w.close()
        w.write(bytes)
      })
      append_reader_lines(@io.Utf8Reader(r), lines)
    })
  }
  assert_eq(lines, ["a10", "a2", "", "😀", "x"])
}

///|
test "strict check stops immediately on CR, even before the next chunk" {
  let checker = OrderCheck::new(config_for(["-ciu"]))
  let stream = LineStream::new()
  stream.feed("a1\r\na2\r", line => checker.accept(line))
  stream.feed("A2\r", line => checker.accept(line)) catch {
    OrderViolation(at, reason) => {
      assert_eq((at, reason), (3, "duplicate"))
      return
    }
  }
  fail("expected the CR-terminated duplicate to be reported")
}
