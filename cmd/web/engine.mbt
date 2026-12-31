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
