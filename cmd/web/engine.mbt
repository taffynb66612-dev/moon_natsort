///|
/// Lexical order is a whole-line baseline, independent of the natural path mode.
fn line_order(
  a : String,
  b : String,
  mode : Int32,
  opts : @moon_natsort.Options,
  lexical : Bool,
) -> Int32 {
  if lexical {
    let order = if opts.ignore_case {
      a[:].compare_ignore_ascii_case(b[:])
    } else {
      a[:].lexical_compare(b[:])
    }
    let sign = if order < 0 { -1 } else if order > 0 { 1 } else { 0 }
    return if opts.descending { -sign } else { sign }
  }
  match mode {
    1 => @moon_natsort.compare_path(a, b, opts~)
    2 => @moon_natsort.compare_path(a, b, basename=true, opts~)
    _ => @moon_natsort.compare(a, b, opts~)
  }
}

///|
/// Compare two original lines. Modes 0, 1 and 2 select text, path and basename.
#export_name("compareLines")
pub fn compare_lines(
  a : String,
  b : String,
  mode : Int32,
  ignore_case : Bool,
  descending : Bool,
  lexical : Bool,
) -> Int32 {
  let opts = @moon_natsort.Options::new(ignore_case~, descending~)
  line_order(a, b, mode, opts, lexical)
}

///|
/// The caller normalizes newlines and removes one optional line terminator.
/// Preserve all remaining empty lines and the spelling of each first match.
#export_name("sortLines")
pub fn sort_lines(
  text : String,
  mode : Int32,
  ignore_case : Bool,
  descending : Bool,
  unique : Bool,
  lexical : Bool,
) -> String {
  let opts = @moon_natsort.Options::new(ignore_case~, descending~)
  let lines = text.split("\n").map(line => line.to_owned()).collect()
  let compare = (a, b) => line_order(a, b, mode, opts, lexical)
  if lexical {
    lines.mut_view().stable_sort_by(compare)
  } else if mode == 1 || mode == 2 {
    @moon_natsort.sort_paths_in_place(lines, basename=mode == 2, opts~)
  } else {
    @moon_natsort.sort_in_place(lines, opts~)
  }
  if unique && !lines.is_empty() {
    let mut kept = 1
    for i in 1..<lines.length() {
      if compare(lines[kept - 1], lines[i]) != 0 {
        lines[kept] = lines[i]
        kept += 1
      }
    }
    lines.truncate(kept)
  }
  lines.join("\n")
}

///|
/// A browser list is one UTF-8 document. Keep blank lines, strip just its
/// first BOM and consume CRLF as one terminator, as the CLI does.
fn document_lines(text : String) -> Array[String] {
  let rows = []
  let mut start = if text.has_prefix("\u{FEFF}") { 1 } else { 0 }
  let mut i = start
  while i < text.length() {
    if text[i] == '\r' || text[i] == '\n' {
      rows.push(text[start:i].to_owned())
      if text[i] == '\r' && i + 1 < text.length() && text[i + 1] == '\n' {
        i += 1
      }
      start = i + 1
    }
    i += 1
  }
  if start < text.length() {
    rows.push(text[start:].to_owned())
  }
  rows
}

///|
/// Use the same report and serialization as cmd/main. An empty interval
/// requests observed bounds. A malformed explicit interval yields JSON null.
#export_name("auditLines")
pub fn audit_lines(text : String, interval : String) -> String {
  let expected = if interval.is_empty() {
    None
  } else {
    guard @moon_natsort.SequenceRange::parse(interval) is Some(valid) else {
      return "null"
    }
    Some(valid)
  }
  let report = @moon_natsort.inspect_sequences(document_lines(text), expected?)
  @json.to_json(report).stringify()
}

///|
/// Two distinct text documents. Reuse the CLI report schema and preserve
/// the line numbering of each side, including any empty rows.
#export_name("compareManifests")
pub fn compare_manifests(
  expected : String,
  actual : String,
  paths : Bool,
  ignore_case : Bool,
  descending : Bool,
) -> String {
  let report = @moon_natsort.compare_manifests(
    document_lines(expected),
    document_lines(actual),
    path_aware=paths,
    opts=@moon_natsort.Options::new(ignore_case~, descending~),
  )
  @json.to_json(report).stringify()
}

///|
/// Generate the benchmark fixture on demand, without shipping 10,000
/// literal filenames or fetching data when the user is offline.
#export_name("captionExample")
pub fn caption_example() -> String {
  let (rows, _) = @trials.corpus(10_000, "captions")
  rows.join("\n")
}

///|
/// Opt-in wrapper for folder hints. Keep compareManifests stable for existing clients.
#export_name("inspectDelivery")
pub fn inspect_delivery(
  expected : String,
  actual : String,
  paths : Bool,
  ignore_case : Bool,
  descending : Bool,
) -> String {
  let review = @moon_natsort.inspect_delivery(
    document_lines(expected),
    document_lines(actual),
    path_aware=paths,
    opts=@moon_natsort.Options::new(ignore_case~, descending~),
  )
  @json.to_json(review).stringify()
}

///|
/// Display row IDs without putting names into the response. Input is one
/// document with the same newline handling as the other browser tools.
#export_name("trialRows")
pub fn trial_rows(text : String, descending : Bool) -> String {
  let order = @order_trial.row_order(document_lines(text), descending~)
  @json.to_json(order).stringify()
}
