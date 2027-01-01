///|
/// A relative directory prefix present only on the expected side.
/// `path` includes its final separator in the spelling of `first_line`.
/// At least two distinct names must be missing under this prefix.
#derive(Eq, Debug, ToJson)
pub struct MissingFolder {
  path : String
  missing_rows : Int32
  distinct_names : Int32
  first_line : Int32
}

///|
/// An unchanged row-level report together with a disjoint directory summary.
#derive(Eq, Debug, ToJson)
pub struct DeliveryReview {
  report : ManifestReport
  missing_folders : Array[MissingFolder]
}

///|
/// Work with literal relative file names only. Invalid or ambiguous inputs
/// remain in the underlying manifest report. Never resolve "." or "..".
fn groupable_file(key : String) -> Bool {
  let n = key.length()
  if n == 0 || is_separator(key[0]) {
    return false
  }
  if n >= 2 &&
    key[1] == ':' &&
    ((key[0] >= 'A' && key[0] <= 'Z') || (key[0] >= 'a' && key[0] <= 'z')) {
    return false
  }
  let mut start = 0
  for i in 0..<n {
    if key[i] == '/' {
      let part = key[start:i]
      if part.is_empty() || part == "." || part == ".." {
        return false
      }
      start = i + 1
    }
  }
  let file = key[start:n]
  !file.is_empty() && file != "." && file != ".."
}

///|
/// Code-unit count only. Slice at a separator, never at an arbitrary LCP.
fn folder_lcp(a : String, b : String) -> Int32 {
  let n = a.length().min(b.length())
  for i in 0..<n {
    if a[i] != b[i] {
      return i
    }
  }
  n
}

///|
/// For each sorted missing name, compute the longest prefix covered by
/// any received row. Only the neighbours of each insertion point need
/// direct updates. Propagate the evidence to either side, capped by the
/// prefix shared across that edge. One entry per row, even for deep paths.
fn folder_coverage(
  rows : Array[(String, Int32)],
  adjacent : FixedArray[Int32],
  actual : Array[String],
  paths : Bool,
  fold : Bool,
) -> FixedArray[Int32] {
  let n = rows.length()
  let cover = FixedArray::make(n, 0)
  for name in actual {
    let key = manifest_key(name, paths, fold)
    match rows.binary_search_by(row => row.0.lexical_compare(key)) {
      Ok(i) => cover[i] = key.length()
      Err(i) => {
        if i > 0 {
          cover[i - 1] = cover[i - 1].max(folder_lcp(key, rows[i - 1].0))
        }
        if i < n {
          cover[i] = cover[i].max(folder_lcp(key, rows[i].0))
        }
      }
    }
  }
  for i in 1..<n {
    cover[i] = cover[i].max(cover[i - 1].min(adjacent[i]))
  }
  for i = n - 1; i > 0; i = i - 1 {
    cover[i - 1] = cover[i - 1].max(cover[i].min(adjacent[i]))
  }
  cover
}

///|
fn missing_directories(
  missing : Array[ManifestRow],
  expected : Array[String],
  actual : Array[String],
  paths : Bool,
  opts : Options,
) -> Array[MissingFolder] {
  guard missing.length() >= 2 else { return [] }
  let rows : Array[(String, Int32)] = []
  for row in missing {
    let key = manifest_key(row.name, paths, opts.ignore_case)
    if groupable_file(key) {
      rows.push((key, row.line))
    }
  }
  let n = rows.length()
  guard n >= 2 else { return [] }
  // String::compare is length-first. Only lexical order makes every
  // literal prefix an interval, regardless of path length and padding.
  rows.sort_by((a, b) => a.0.lexical_compare(b.0))
  let adjacent = FixedArray::make(n, 0)
  for i in 1..<n {
    adjacent[i] = folder_lcp(rows[i - 1].0, rows[i].0)
  }
  let cover = folder_coverage(rows, adjacent, actual, paths, opts.ignore_case)
  let folders : Array[MissingFolder] = []
  let mut i = 0
  while i < n {
    let (key, line) = rows[i]
    // The first slash outside the covered prefix ends the shortest
    // absent directory. Every key in this interval has the same one.
    let mut cut = cover[i]
    while cut < key.length() && key[cut] != '/' {
      cut += 1
    }
    if cut == key.length() {
      i += 1
      continue
    }
    let mut first = line
    let mut distinct = 1
    let mut end = i + 1
    while end < n && adjacent[end] > cut {
      first = first.min(rows[end].1)
      if rows[end - 1].0 != rows[end].0 {
        distinct += 1
      }
      end += 1
    }
    if distinct >= 2 {
      folders.push({
        path: expected[first - 1][:cut + 1].to_owned(),
        missing_rows: end - i,
        distinct_names: distinct,
        first_line: first,
      })
    }
    i = end
  }
  folders.sort_by((a, b) => {
    if paths {
      compare_path(a.path, b.path, opts~)
    } else {
      compare(a.path, b.path, opts~)
    }
  })
  folders
}

///|
/// Compare two inventories and group absent relative paths by the shortest
/// directory prefix with no received row below it. Slash separates levels.
/// With `path_aware=true` backslash does too. Never access the filesystem.
/// Groups are hints about the given lists. They do not prove deletion.
/// The report is exactly the result of `compare_manifests`.
pub fn inspect_delivery(
  expected : Array[String],
  actual : Array[String],
  path_aware~ : Bool = false,
  opts~ : Options = Options::default(),
) -> DeliveryReview {
  let report = compare_manifests(expected, actual, path_aware~, opts~)
  let missing_folders = missing_directories(
    report.missing,
    expected,
    actual,
    path_aware,
    opts,
  )
  { report, missing_folders, }
}
