///|
/// Read lines from stdin and/or one or more files according to `files`.
/// When `files` is empty, reads from `@stdio.stdin`; a `"-"` entry also
/// reads from `@stdio.stdin`.
async fn collect_input_lines(
  files : Array[String],
  checker? : OrderCheck,
) -> Array[String] {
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
/// A failed read must never appear as a valid empty report.
async fn report_input(files : Array[String], label : String) -> Array[String] {
  collect_input_lines(files) catch {
    err => {
      @stdio.stderr.text.write_string(
        "natsort: failed to read \{label}: \{err}\n",
      )
      @env.exit(2)
    }
  }
}

///|
async fn write_report(json : Json, fail_check : Bool) -> Unit {
  @stdio.stdout.text.write_string(json.stringify() + "\n")
  if fail_check {
    @env.exit(1)
  }
}

///|
/// CLI entry point for `moon_natsort`.
/// Sorting, streaming checks and both reports share the line decoder.
/// Read standard input (default or `-`) or one or more list files.
async fn main {
  let action = parse_env_args(@env.args())
  match action {
    ShowHelp => @stdio.stdout.text.write_string("\{help_text()}\n")
    InvalidArg(msg) => {
      @stdio.stderr.text.write_string(
        "natsort: \{msg}\nTry '--help' for usage information.\n",
      )
      @env.exit(2)
    }
    Audit(files, expected, strict) => {
      let lines = report_input(files, "input")
      let report = @moon_natsort.inspect_sequences(lines, expected?)
      write_report(@json.to_json(report), strict && !report.clean)
    }
    Against(path, cfg, strict) | AgainstFolders(path, cfg, strict) => {
      let expected = report_input([path], "expected list")
      let actual = report_input(cfg.files, "input")
      let path_aware = cfg.mode == PathAware
      if action is AgainstFolders(_, _, _) {
        let review = @moon_natsort.inspect_delivery(
          expected,
          actual,
          path_aware~,
          opts=cfg.opts,
        )
        write_report(@json.to_json(review), strict && !review.report.clean)
      } else {
        let report = @moon_natsort.compare_manifests(
          expected,
          actual,
          path_aware~,
          opts=cfg.opts,
        )
        write_report(@json.to_json(report), strict && !report.clean)
      }
    }
    Run(cfg) => {
      let checker = if cfg.check { Some(OrderCheck::new(cfg)) } else { None }
      let lines = collect_input_lines(cfg.files, checker?) catch {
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
