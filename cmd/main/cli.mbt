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
  InvalidArg(String)
}

///|
/// Usage text printed for `-h` / `--help`.
fn help_text() -> String {
  let lines = [
    "moon_natsort - Natural sort for lines with embedded numbers", "", "Usage:",
    "  moon run cmd/main -- [OPTIONS] [FILE...]", "", "Reads lines from FILE(s), or from standard input when no FILE is given",
    "(or when FILE is '-'), and writes them in natural sort order.", "", "Options:",
    "  -r, --reverse       Reverse the sort order (descending)", "  -i, --ignore-case   Compare ASCII letters case-insensitively",
    "  -c, --check         Check input only. Report first bad line and exit 1", "  -u, --unique        Keep first equal line. With -c reject equal lines",
    "  --path-aware        Compare each directory and file component", "  --basename          Compare only the final component (stable ties)",
    "  -h, --help          Show this help message and exit", "  --                  Treat all following arguments as file paths",
    "", "Examples:", "  moon run cmd/main -- files.txt", "  moon run cmd/main -- -r -i a.txt b.txt",
    "  printf \"file10\\nfile2\\nfile1\\n\" | moon run cmd/main",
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
  let mut mode = Plain
  let mut after_double_dash = false
  let files : Array[String] = []
  for arg in args {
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
  Run({
    mode,
    check,
    unique,
    opts: @moon_natsort.Options::new(ignore_case~, descending~),
    files,
  })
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
/// Read all lines from any async `TextReader` and append them into `out`,
/// stripping an optional leading UTF-8 BOM on the first line of the stream.
async fn[R : @io.TextReader] append_reader_lines(
  reader : R,
  out : Array[String],
  checker? : OrderCheck,
) -> Unit {
  let mut first = true
  while reader.read_line() is Some(raw) {
    let line = if first { strip_bom(raw) } else { raw }
    first = false
    match checker {
      Some(state) => state.accept(line)
      None => out.push(line)
    }
  }
}
