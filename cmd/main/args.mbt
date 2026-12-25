///|
priv enum Command {
  Help
  Sort(@moon_natsort.Options, Array[String])
  Invalid(String)
}

///|
fn parse_args(args : ArrayView[String]) -> Command {
  let mut descending = false
  let mut ignore_case = false
  let mut flags = true
  let paths = []
  for arg in args {
    if !flags || arg == "-" || !arg.has_prefix("-") {
      paths.push(arg)
      continue
    }
    match arg {
      "--" => flags = false
      "--help" | "-h" => return Help
      _ =>
        for flag in arg[1:] {
          match flag {
            'i' => ignore_case = true
            'r' => descending = true
            _ => return Invalid(arg)
          }
        }
    }
  }
  Sort({ descending, ignore_case, }, paths)
}

///|
fn usage() -> Unit {
  println("Usage: natsort [-ri] [--] [FILE ...]")
  println("  -r          descending order")
  println("  -i          ignore ASCII case")
  println("  -h, --help  show help")
  println("  --          end options")
  println("  -           stdin (also the default without files)")
}
