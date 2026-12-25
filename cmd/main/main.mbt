///|
#cfg(target="js")
let start = 2

///|
#cfg(not(target="js"))
let start = 1

///|
fn main {
  let args = @env.args()
  match parse_args(args[start:]) {
    Help => usage()
    Invalid(flag) => {
      println("Unknown option: " + flag)
      @env.exit(2)
    }
    Sort(opts, paths) => {
      let items = if paths.is_empty() { ["file10", "file2"] } else { paths }
      for item in @moon_natsort.sorted(items, opts~) {
        println(item)
      }
    }
  }
}
