///|
/// CLI entry point for `moon_natsort`.
/// Argument parsing (`-r`, `-i`, `--help`) is wired here; stdin/file line I/O
/// is added in the next step.
fn main {
  match parse_env_args(@env.args()) {
    ShowHelp => println(help_text())
    InvalidArg(msg) => {
      println("error: \{msg}")
      println("Try '--help' for usage information.")
      @env.exit(2)
    }
    Run(cfg) => {
      let items = if cfg.files.is_empty() {
        ["file10.txt", "file2.txt", "file1.txt", "img12.png", "img3.png"]
      } else {
        cfg.files
      }
      for line in @moon_natsort.sorted(items, opts=cfg.opts) {
        println(line)
      }
    }
  }
}
