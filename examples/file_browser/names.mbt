///|
priv enum NameOrder {
  Alphabetical
  Natural
  StemFirst
}

///|
/// Use only the final dot with a nonempty string on both sides.
/// No directory separators reach this example's basename comparison.
fn filename_parts(name : String) -> (String, String) {
  guard name.rev_find(".") is Some(dot) && dot > 0 && dot + 1 < name.length() else {
    return (name, "")
  }
  (name[:dot].to_owned(), name[dot + 1:].to_owned())
}

///|
/// For files, compare the pair (stem, extension) before exact spelling.
/// Splitting each key independently keeps the policy transitive even
/// when one or both files have no extension.
fn compare_names(
  left : String,
  right : String,
  order : NameOrder,
  folder~ : Bool = false,
) -> Int32 {
  let opts = @nat.Options::new(ignore_case=true)
  let primary = match order {
    Alphabetical => left.compare_ignore_ascii_case(right)
    Natural => @nat.compare(left, right, opts~)
    StemFirst =>
      if folder {
        @nat.compare(left, right, opts~)
      } else {
        let (a, ext_a) = filename_parts(left)
        let (b, ext_b) = filename_parts(right)
        let by_stem = @nat.compare(a, b, opts~)
        if by_stem != 0 {
          by_stem
        } else {
          @nat.compare(ext_a, ext_b, opts~)
        }
      }
  }
  if primary == 0 {
    left.lexical_compare(right)
  } else {
    primary
  }
}
