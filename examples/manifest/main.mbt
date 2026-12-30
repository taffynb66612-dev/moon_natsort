///|
/// A headerless UTF-8 manifest has an ID, a path and optional metadata.
/// Keep each original row with its path. Do not split or rebuild the
/// remaining columns during sorting.
async fn main {
  let records = []
  while @stdio.stdin.text.read_line() is Some(line) {
    let number = records.length() + 1
    guard line.split_once("\t") is Some((id, rest)) && !id.is_empty() else {
      @stdio.stderr.text.write_string(
        "manifest: line \{number}: expected ID and path\n",
      )
      @env.exit(2)
    }
    let path = match rest.split_once("\t") {
      Some((value, _)) => value
      None => rest
    }
    guard !path.is_empty() else {
      @stdio.stderr.text.write_string("manifest: line \{number}: empty path\n")
      @env.exit(2)
    }
    records.push((line, path))
  }
  let ordered = @natsort.sorted_by_key_with_shared_prefix(records, r => {
    r.1.to_owned()
  })
  for record in ordered {
    @stdio.stdout.text.write_string(record.0)
    @stdio.stdout.text.write_string("\n")
  }
}
