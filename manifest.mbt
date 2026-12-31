///|
/// A nonempty name with the original spelling and a one-based position
/// in its own input. Actual lines from multiple lists are numbered together.
#derive(Eq, Debug, ToJson)
pub struct ManifestRow {
  line : Int32
  name : String
}

///|
/// Each nonempty row participates in exactly one match or one finding.
/// Blank lines are reported separately, never silently counted as files.
/// A clean delivery requires a nonempty list with no findings on either side.
#derive(Eq, Debug, ToJson)
pub struct ManifestReport {
  clean : Bool
  expected_rows : Int32
  actual_rows : Int32
  matched : Int32
  missing : Array[ManifestRow]
  extra_copies : Array[ManifestRow]
  unexpected : Array[ManifestRow]
  blank_expected_lines : Array[Int32]
  blank_actual_lines : Array[Int32]
  path_aware : Bool
  ignore_case : Bool
  descending : Bool
}

///|
/// Natural equality preserves every digit, including all leading zeros.
/// Only ASCII case and separator spelling can collapse distinct strings.
/// No Unicode normalization, dot resolution, trimming or basename matching.
fn manifest_key(name : String, paths : Bool, fold : Bool) -> String {
  if !fold {
    if paths && name.contains_char('\\') {
      return name.replace_all(old="\\", new="/")
    }
    return name
  }
  let key = StringBuilder()
  for c in name {
    key.write_char(
      if paths && c == '\\' {
        '/'
      } else {
        c.to_ascii_lowercase()
      },
    )
  }
  key.to_string()
}

///|
/// Reconcile two lists of filenames as multisets, without opening files.
/// Pair the first occurrences first, preserving the original line numbers
/// and spellings of any leftovers. An unmatched actual row is an extra
/// copy if the expected list contained the name, otherwise it is unexpected.
/// By default names match exactly. With path_aware=true the two separators
/// are equivalent. opts.ignore_case folds ASCII letters. opts.descending
/// changes the order of findings only, never which copy pairs first.
/// Empty lines are invalid. Whitespace in other lines remains significant.
pub fn compare_manifests(
  expected : Array[String],
  actual : Array[String],
  path_aware~ : Bool = false,
  opts~ : Options = Options::default(),
) -> ManifestReport {
  let remaining : Map[String, Int32] = Map([])
  let blank_expected_lines = []
  let blank_actual_lines = []
  let missing : Array[ManifestRow] = []
  let extra_copies : Array[ManifestRow] = []
  let unexpected : Array[ManifestRow] = []
  let key = name => manifest_key(name, path_aware, opts.ignore_case)
  for i, name in expected {
    if name.is_empty() {
      blank_expected_lines.push(i + 1)
    } else {
      let k = key(name)
      remaining[k] = remaining.get_or_default(k, 0) + 1
    }
  }
  let mut matched = 0
  for i, name in actual {
    if name.is_empty() {
      blank_actual_lines.push(i + 1)
      continue
    }
    let k = key(name)
    match remaining.get(k) {
      None => unexpected.push({ line: i + 1, name, })
      Some(0) => extra_copies.push({ line: i + 1, name, })
      Some(count) => {
        remaining[k] = count - 1
        matched += 1
      }
    }
  }
  // Consume each deficit from the end to keep the earliest matches.
  // A complete delivery skips this pass and all per-key position lists.
  let absent = expected.length() - blank_expected_lines.length() - matched
  for i = expected.length() - 1; i >= 0 && missing.length() < absent; i = i - 1 {
    let name = expected[i]
    if name.is_empty() {
      continue
    }
    let k = key(name)
    let count = remaining.get_or_default(k, 0)
    if count > 0 {
      missing.push({ line: i + 1, name, })
      remaining[k] = count - 1
    }
  }
  // Only sort findings. Their original positions also resolve ties from
  // case folding or alternate separators, even in descending reports.
  let order = (a : ManifestRow, b : ManifestRow) => {
    let result = if path_aware {
      compare_path(a.name, b.name, opts~)
    } else {
      compare(a.name, b.name, opts~)
    }
    if result == 0 {
      a.line.compare(b.line)
    } else {
      result
    }
  }
  missing.sort_by(order)
  extra_copies.sort_by(order)
  unexpected.sort_by(order)
  let clean = matched > 0 &&
    expected.length() == matched &&
    actual.length() == matched
  {
    clean,
    expected_rows: expected.length(),
    actual_rows: actual.length(),
    matched,
    missing,
    extra_copies,
    unexpected,
    blank_expected_lines,
    blank_actual_lines,
    path_aware,
    ignore_case: opts.ignore_case,
    descending: opts.descending,
  }
}
