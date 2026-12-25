///|
#cfg(any(target="native", target="wasm"))
async fn main {
  match parse_args(@env.args()[1:]) {
    Help => usage()
    Invalid(flag) => {
      @stdio.stderr.text.write_string("natsort: unknown option " + flag + "\n")
      @env.exit(2)
    }
    Sort(opts, paths) => {
      if paths.is_empty() {
        paths.push("-")
      }
      let lines = []
      for path in paths {
        let batch = try {
          if path == "-" {
            @stdio.stdin.text.read_lines()
          } else {
            @fs.read_lines(path)
          }
        } catch {
          err => {
            @stdio.stderr.text.write_string("natsort: \{path}: \{err}\n")
            @env.exit(1)
          }
        }
        lines.append(batch)
      }
      @moon_natsort.sort_in_place(lines, opts~)
      for line in lines {
        @stdio.stdout.text.write_string(line + "\n")
      }
    }
  }
}

///|
#cfg(target="js")
let start = 2

///|
#cfg(target="wasm-gc")
let start = 1

///|
/// These hosts lack core filesystem support. Keep help available.
#cfg(any(target="js", target="wasm-gc"))
fn main {
  match parse_args(@env.args()[start:]) {
    Help => usage()
    Invalid(flag) => {
      println("natsort: unknown option " + flag)
      @env.exit(2)
    }
    Sort(_opts, _paths) => {
      println("natsort: use --target native or --target wasm for line input")
      @env.exit(2)
    }
  }
}
