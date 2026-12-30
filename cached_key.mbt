///|
/// Significant digits or an unmodified text slice. Only text has padding -1.
priv struct KeyRun {
  value : StringView
  padding : Int32
}

///|
/// Reusable segments for whole-string natural ordering. The key keeps the
/// source alive through string views. Case and direction are chosen at
/// comparison time, so one key works for all combinations of `Options`.
struct NaturalKey {
  runs : Array[KeyRun]
}

///|
/// Scan the source once, retaining digit lengths without numeric conversion.
pub fn NaturalKey::new(source : String) -> NaturalKey {
  parse_key(source[:])
}

///|
/// A shared-prefix sort can parse a suffix without copying the string.
fn parse_key(s : StringView) -> NaturalKey {
  let runs = []
  let mut start = 0
  while start < s.length() {
    let part = next_chunk(s, start)
    start += part.text.length()
    if part.digits {
      let value = strip_leading_zeros(part.text)
      runs.push({ value, padding: part.text.length() - value.length(), })
    } else {
      runs.push({ value: part.text, padding: -1, })
    }
  }
  { runs, }
}

///|
/// Same sign, equality and deferred padding rules as `compare`.
pub fn NaturalKey::compare(
  self : NaturalKey,
  other : NaturalKey,
  opts~ : Options = Options::default(),
) -> Int32 {
  let a = self.runs
  let b = other.runs
  let mut zero_tie = 0
  let direction = if opts.descending { -1 } else { 1 }
  for i in 0..<a.length().min(b.length()) {
    let x = a[i]
    let y = b[i]
    let order = if x.padding >= 0 && y.padding >= 0 {
      if zero_tie == 0 {
        zero_tie = normalize_order(x.padding.compare(y.padding))
      }
      compare_significant_digits(x.value, y.value)
    } else if x.padding >= 0 {
      compare_digit_and_text(true, y.value)
    } else if y.padding >= 0 {
      compare_digit_and_text(false, x.value)
    } else {
      compare_text_runs(x.value, y.value, opts)
    }
    if order != 0 {
      return direction * order
    }
  }
  let length_order = normalize_order(a.length().compare(b.length()))
  direction * (if length_order == 0 { zero_tie } else { length_order })
}

///|
/// Extract one key per item in input order, then sort stably on parsed runs.
/// Extra storage is proportional to the records, retained keys and their runs.
/// For short strings with cheap accessors, also consider `sorted_by_key`.
pub fn[T] sorted_by_cached_key(
  items : Array[T],
  key : (T) -> String,
  opts~ : Options = Options::default(),
) -> Array[T] {
  let rows = items.map(item => (NaturalKey::new(key(item)), item))
  rows.mut_view().stable_sort_by((x, y) => x.0.compare(y.0, opts~))
  rows.map(row => row.1)
}
