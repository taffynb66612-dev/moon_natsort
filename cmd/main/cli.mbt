///|
#derive(Eq, Debug)
enum SortMode {
  Plain
  PathAware
  Basename
}

///|
/// Parsed configuration for a CLI invocation of `natsort`.
#derive(Eq, Debug)
struct CliConfig {
  opts : @moon_natsort.Options
  files : Array[String]
  mode : SortMode
  check : Bool
  unique : Bool
}

///|
/// High-level action derived from command-line arguments.
#derive(Eq, Debug)
enum CliAction {
  ShowHelp
  Run(CliConfig)
  Audit(Array[String], @moon_natsort.SequenceRange?, Bool)
  Against(String, CliConfig, Bool)
  AgainstFolders(String, CliConfig, Bool)
  InvalidArg(String)
}

///|
/// Usage text printed for `-h` / `--help`.
fn help_text() -> String {
  let lines = [
    "moon_natsort - Natural sort for lines with embedded numbers", "", "Usage:",
    "  natsort [OPTIONS] [FILE...]", "  moon run cmd/main -- [OPTIONS] [FILE...]",
    "", "Reads lines from FILE(s), or from standard input when no FILE is given",
    "(or when FILE is '-'). Outputs sorted lines or the requested report.", "", "Options:",
    "  -r, --reverse       Reverse the sort order (descending)", "  -i, --ignore-case   Compare ASCII letters case-insensitively",
    "  -c, --check         Check input only. Report first bad line and exit 1", "  -u, --unique        Keep first equal line. With -c reject equal lines",
    "  --path-aware        Compare each directory and file component", "  --basename          Compare only the final component (stable ties)",
    "  --audit             Report missing and repeated filename numbers as JSON",
    "  --expect FROM..TO   Inclusive decimal range per group (with --audit)", "  --against FILE      Compare actual lines with an expected list as JSON",
    "                      Supports -i, --path-aware and -r (report order)", "  --folders           Add missing directory groups to --against (JSON wrapper)",
    "  --strict            Exit 1 for findings or empty audits / deliveries", "  -h, --help          Show this help message and exit",
    "  --                  Treat all following arguments as file paths", "", "Examples:",
    "  moon run cmd/main -- files.txt", "  moon run cmd/main -- --audit --expect 1..8 examples/frames.txt",
    "  moon run cmd/main -- --against examples/expected-delivery.txt examples/received.txt",
    "  moon run cmd/main -- -r -i a.txt b.txt", "  printf \"file10\\nfile2\\nfile1\\n\" | moon run cmd/main",
  ]
  lines.join("\n")
}

///|
/// Parse command-line arguments (excluding argv[0]).
fn parse_args(args : Array[String]) -> CliAction {
  let mut ignore_case = false
  let mut descending = false
  let mut check = false
  let mut unique = false
  let mut audit = false
  let mut strict = false
  let mut expect_next = false
  let mut against_next = false
  let mut folders = false
  let mut against : String? = None
  let mut expected : @moon_natsort.SequenceRange? = None
  let mut mode = Plain
  let mut after_double_dash = false
  let files : Array[String] = []
  for arg in args {
    if against_next || (!after_double_dash && arg.has_prefix("--against=")) {
      if against is Some(_) {
        return InvalidArg("only one --against list is allowed")
      }
      let path = if against_next { arg } else { arg[10:].to_owned() }
      if path.is_empty() ||
        path == "-" ||
        (against_next && path.has_prefix("-")) {
        return InvalidArg(
          "--against requires a file. Use --against=FILE for a leading dash",
        )
      }
      against = Some(path)
      against_next = false
      continue
    }
    if expect_next || (!after_double_dash && arg.has_prefix("--expect=")) {
      if expected is Some(_) {
        return InvalidArg("only one --expect range is allowed")
      }
      let range = if expect_next { arg } else { arg[9:].to_owned() }
      expected = @moon_natsort.SequenceRange::parse(range)
      if expected is None {
        return InvalidArg("--expect requires an inclusive range such as 1..120")
      }
      expect_next = false
      continue
    }
    if after_double_dash {
      files.push(arg)
      continue
    }
    if arg == "--" {
      after_double_dash = true
      continue
    }
    if arg == "-" {
      files.push(arg)
      continue
    }
    if arg == "-h" || arg == "--help" {
      return ShowHelp
    }
    if arg == "-r" || arg == "--reverse" {
      descending = true
      continue
    }
    if arg == "-i" || arg == "--ignore-case" {
      ignore_case = true
      continue
    }
    if arg == "--audit" {
      audit = true
      continue
    }
    if arg == "--strict" {
      strict = true
      continue
    }
    if arg == "--folders" {
      folders = true
      continue
    }
    if arg == "--against" {
      against_next = true
      continue
    }
    if arg == "--expect" {
      expect_next = true
      continue
    }
    if arg == "--check" {
      check = true
      continue
    }
    if arg == "--unique" {
      unique = true
      continue
    }
    if arg == "--path-aware" || arg == "--basename" {
      let next = if arg == "--basename" { Basename } else { PathAware }
      if mode != Plain && mode != next {
        return InvalidArg("--path-aware and --basename are mutually exclusive")
      }
      mode = next
      continue
    }
    if arg.has_prefix("--") {
      return InvalidArg("unknown option: \{arg}")
    }
    if arg.has_prefix("-") && arg.length() > 1 {
      // Combined short flags such as `-ri` or `-ir`.
      let flags = arg[1:]
      for ch in flags {
        match ch {
          'r' => descending = true
          'i' => ignore_case = true
          'c' => check = true
          'u' => unique = true
          'h' => return ShowHelp
          _ => return InvalidArg("unknown option: -\{ch}")
        }
      }
      continue
    }
    files.push(arg)
  }
  if expect_next {
    return InvalidArg("--expect requires an inclusive range such as 1..120")
  }
  if against_next {
    return InvalidArg("--against requires a file")
  }
  let cfg : CliConfig = {
    mode,
    check,
    unique,
    opts: @moon_natsort.Options::new(ignore_case~, descending~),
    files,
  }
  if against is Some(path) {
    if audit || expected is Some(_) || mode == Basename || check || unique {
      return InvalidArg(
        "--against cannot be combined with --audit, --expect, --basename, --check or --unique",
      )
    }
    if folders {
      return AgainstFolders(path, cfg, strict)
    }
    return Against(path, cfg, strict)
  }
  if folders {
    return InvalidArg("--folders requires --against")
  }
  if audit {
    if check || unique || descending || ignore_case || mode != Plain {
      return InvalidArg(
        "--audit cannot be combined with sorting or check options",
      )
    }
    return Audit(files, expected, strict)
  }
  if expected is Some(_) {
    return InvalidArg("--expect requires --audit")
  }
  if strict {
    return InvalidArg("--strict requires --audit or --against")
  }
  Run(cfg)
}

///|
/// Keep the same comparison for every operation on a line.
fn CliConfig::compare_line(self : CliConfig, a : String, b : String) -> Int32 {
  match self.mode {
    Plain => @moon_natsort.compare(a, b, opts=self.opts)
    PathAware | Basename =>
      @moon_natsort.compare_path(
        a,
        b,
        basename=self.mode == Basename,
        opts=self.opts,
      )
  }
}

///|
/// Drop `argv[0]` from `@env.args()` and parse the remaining CLI arguments.
fn parse_env_args(raw_args : Array[String]) -> CliAction {
  if raw_args.length() <= 1 {
    parse_args([])
  } else {
    let rest : Array[String] = []
    for i in 1..<raw_args.length() {
      rest.push(raw_args[i])
    }
    parse_args(rest)
  }
}

///|
/// Format sorted lines for output, appending a trailing newline when non-empty.
fn format_lines(lines : Array[String]) -> String {
  if lines.is_empty() {
    ""
  } else {
    let joined = lines.join("\n")
    "\{joined}\n"
  }
}

///|
/// Strip an optional UTF-8 BOM (`\u{FEFF}`) from the beginning of a line
/// (common on Windows PowerShell pipes and UTF-8 BOM text files).
fn strip_bom(line : String) -> String {
  if line.length() > 0 && line[0] == '\u{FEFF}' {
    line[1:].to_owned()
  } else {
    line
  }
}

///|
/// CR ends a line immediately. Only a following LF is absorbed, including
/// when the reader delivers that LF in the next chunk.
priv struct LineStream {
  pending : StringBuilder
  mut after_cr : Bool
  mut first : Bool
}

///|
fn LineStream::new() -> LineStream {
  { pending: StringBuilder(), after_cr: false, first: true, }
}

///|
fn LineStream::feed(
  self : LineStream,
  chunk : String,
  emit : (String) -> Unit raise OrderViolation,
) -> Unit raise OrderViolation {
  if chunk.is_empty() {
    return
  }
  let s = if self.first { strip_bom(chunk) } else { chunk }
  self.first = false
  let mut start = 0
  for i in 0..<s.length() {
    let c = s[i]
    let skip = self.after_cr && c == '\n'
    self.after_cr = c == '\r'
    if skip {
      start = i + 1
    } else if c == '\n' || c == '\r' {
      if self.pending.is_empty() {
        emit(s[start:i].to_owned())
      } else {
        self.pending.write_view(s[start:i])
        emit(self.pending.to_string())
        self.pending.reset()
      }
      start = i + 1
    }
  }
  if start < s.length() {
    self.pending.write_view(s[start:])
  }
}

///|
/// One decoder per input keeps CR/LF pairs and the BOM local to that file.
/// The checker survives across files and can fail before the next read.
async fn[R : @io.TextReader] append_reader_lines(
  reader : R,
  out : Array[String],
  checker? : OrderCheck,
) -> Unit {
  let stream = LineStream::new()
  fn emit(line : String) -> Unit raise OrderViolation {
    match checker {
      Some(state) => state.accept(line)
      None => out.push(line)
    }
  }
  while reader.read() is Some(chunk) {
    stream.feed(chunk, emit)
  }
  if !stream.pending.is_empty() {
    emit(stream.pending.to_string())
  }
}
