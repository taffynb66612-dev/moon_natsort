///|
/// A GitHub step number is positive and unpadded. Match as text, never
/// converting untrusted ZIP member names to machine integers.
fn is_step_number(text : StringView) -> Bool {
  !text.is_empty() &&
  text[0] != '0' &&
  text.iter().all(c => c >= '0' && c <= '9')
}

///|
/// A step log looks like "job/12_Build.txt". Whole-job logs live at the
/// archive root, while system.txt has no numeric prefix. Keep only printable,
/// relative member names suitable for a one-member-per-line index.
fn step_number(path : String) -> StringView? {
  guard path.rev_split_once("/") is Some((job, file)) else { return None }
  guard file.split_once("_") is Some((number, label)) else { return None }
  guard is_step_number(number) && label.length() > 4 && label.has_suffix(".txt") else {
    return None
  }
  if job.split("/").any(part => part.is_empty() || part == "." || part == "..") ||
    path.contains_any(chars=":\\") ||
    path
    .iter()
    .any(c => {
      c < ' ' ||
      (c >= '\u{7F}' && c <= '\u{9F}') ||
      c == '\u{2028}' ||
      c == '\u{2029}'
    }) {
    return None
  }
  Some(number)
}

///|
/// Return the original ZIP member names, grouped by job, then by step.
fn index_steps(names : Array[String], step : String?) -> Array[String] {
  let selected = names.filter(path => {
    guard step_number(path) is Some(number) else { return false }
    match step {
      None => true
      Some(n) => number == n[:]
    }
  })
  @moon_natsort.sorted_paths(selected)
}

///|
/// Supply only the ranges requested by the ZIP central-directory reader.
/// Never inflate, extract or interpret the log payloads.
async fn log_members(path : String) -> Array[String] {
  let file = @fs.open(path, mode=ReadOnly)
  defer file.close()
  let reader = @zip.DirectoryReader(
    file.size().reinterpret_as_uint64(),
    limits=@zip.DirectoryLimits(
      max_entries=100000UL,
      max_directory_bytes=33554432UL,
    ),
  )
  for chunk = b"" {
    match reader.advance(chunk) {
      NeedRead(request) => {
        let offset = request.offset().reinterpret_as_int64()
        continue file.at(offset).read_exactly(request.length())
      }
      Done(directory) => {
        let names = []
        for entry in directory.entries() {
          if !entry.is_directory() {
            names.push(entry.name())
          }
        }
        break names
      }
    }
  }
}

///|
fn usage() -> String {
  "Usage: logindex [--step NUMBER] RUN.zip\nList GitHub Actions step logs by job and step number without extracting files.\n"
}

///|
async fn main {
  let args = @env.args()
  let (path, step) = match args {
    [_, "--help"] | [_, "-h"] => {
      @stdio.stdout.text.write_string(usage())
      return
    }
    [_, path] if path != "--step" => (path, None)
    [_, "--step", n, path] if is_step_number(n) => (path, Some(n))
    _ => {
      @stdio.stderr.text.write_string(usage())
      @env.exit(2)
    }
  }
  let names = log_members(path) catch {
    err => {
      @stdio.stderr.text.write_string(
        "logindex: cannot read ZIP directory: \{err}\n",
      )
      @env.exit(1)
    }
  }
  let result = index_steps(names, step)
  if result.is_empty() {
    @stdio.stderr.text.write_string("logindex: no matching step logs\n")
    @env.exit(1)
  }
  @stdio.stdout.text.write_string(result.join("\n") + "\n")
}
