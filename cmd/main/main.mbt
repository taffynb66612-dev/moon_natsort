///|
/// Read lines from stdin and/or one or more files according to `cfg.files`.
/// When `cfg.files` is empty, reads from `@stdio.stdin`; a `"-"` entry also
/// reads from `@stdio.stdin`.
async fn collect_input_lines(cfg : CliConfig) -> Array[String] {
  let files = cfg.files
  let checker = if cfg.check { Some(OrderCheck::new(cfg)) } else { None }
  let all_lines : Array[String] = []
  if files.is_empty() {
    append_reader_lines(@stdio.stdin.text, all_lines, checker?)
    return all_lines
  }
  let mut stdin_consumed = false
  for path in files {
    if path == "-" {
      if !stdin_consumed {
        stdin_consumed = true
        append_reader_lines(@stdio.stdin.text, all_lines, checker?)
      }
    } else {
      let file = @fs.open(path, mode=ReadOnly)
      defer file.close()
      append_reader_lines(file.text, all_lines, checker?)
    }
  }
  all_lines
}

///|
/// CLI entry point for `moon_natsort`.
/// Supports `-r`/`--reverse`, `-i`/`--ignore-case`, `-h`/`--help`, reading
/// from standard input (default or `-`) or one or more file paths.
async fn main {
  match parse_env_args(@env.args()) {
    ShowHelp => @stdio.stdout.text.write_string("\{help_text()}\n")
    InvalidArg(msg) => {
      @stdio.stderr.text.write_string(
        "natsort: \{msg}\nTry '--help' for usage information.\n",
      )
      @env.exit(2)
    }
    Run(cfg) => {
      let lines = collect_input_lines(cfg) catch {
        OrderViolation(number, reason) => {
          @stdio.stderr.text.write_string(
            "natsort: line \{number}: \{reason}\n",
          )
          @env.exit(1)
        }
        err => {
          @stdio.stderr.text.write_string(
            "natsort: failed to read input: \{err}\n",
          )
          @env.exit(1)
        }
      }
      if cfg.check {
        return
      }
      cfg.sort_lines(lines)
      let output = format_lines(lines)
      if !output.is_empty() {
        @stdio.stdout.text.write_string(output)
      }
    }
  }
}
