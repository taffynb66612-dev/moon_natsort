///|
/// Options that control how two strings are compared in natural order.
#derive(Eq, Debug)
pub(all) struct Options {
  /// Compare ASCII letters without regard to case (`A` == `a`).
  ignore_case : Bool
}

///|
/// Default options: case-sensitive comparison.
pub fn Options::default() -> Options {
  { ignore_case: false, }
}

///|
/// One piece of a split string: either a run of ASCII digits or a run of
/// non-digit characters.
priv struct Chunk {
  digits : Bool
  text : String
}

///|
fn split_chunks(s : String) -> Array[Chunk] {
  let chunks : Array[Chunk] = []
  let buf = StringBuilder()
  let mut in_digits = false
  let mut started = false
  for c in s {
    let d = c.is_ascii_digit()
    if started && d != in_digits {
      chunks.push({ digits: in_digits, text: buf.to_string(), })
      buf.reset()
    }
    in_digits = d
    started = true
    buf.write_char(c)
  }
  if started {
    chunks.push({ digits: in_digits, text: buf.to_string(), })
  }
  chunks
}

///|
/// Drop leading ASCII zeros, keeping at least one digit (`"007"` -> `"7"`).
fn strip_leading_zeros(s : String) -> String {
  let mut i = 0
  while i + 1 < s.length() && s[i] == '0' {
    i += 1
  }
  s[i:].to_owned()
}

///|
/// Compare two digit runs by numeric value, without converting to integers,
/// so arbitrarily long numbers are handled exactly.
/// Returns `(numeric_order, leading_zero_order)`; the second value is only
/// used as a final tie-breaker.
fn compare_digit_runs(a : String, b : String) -> (Int32, Int32) {
  let sa = strip_leading_zeros(a)
  let sb = strip_leading_zeros(b)
  let by_length = sa.length().compare(sb.length())
  let numeric = if by_length != 0 { by_length } else { sa.compare(sb) }
  // Fewer leading zeros sorts first: "1" < "01" < "001".
  let zeros = (a.length() - sa.length()).compare(b.length() - sb.length())
  (numeric, zeros)
}

///|
/// Compare two non-digit runs as text.
fn compare_text_runs(a : String, b : String, opts : Options) -> Int32 {
  if opts.ignore_case {
    a.compare_ignore_ascii_case(b)
  } else {
    a.compare(b)
  }
}

///|
/// Compare `a` and `b` in natural sort order.
///
/// Returns a negative number if `a` comes first, zero if both strings are
/// equal under `opts`, and a positive number if `b` comes first.
///
/// Rules:
/// 1. Split each string into alternating runs of ASCII digits and non-digits.
/// 2. Compare runs pairwise: digit runs by numeric value, text runs as text.
/// 3. If all runs are equal, the string with fewer runs comes first.
/// 4. If still equal, digit runs with fewer leading zeros come first;
///    otherwise the two strings compare equal (stable sorting keeps their
///    input order).
pub fn compare(
  a : String,
  b : String,
  opts~ : Options = Options::default(),
) -> Int32 {
  let ca = split_chunks(a)
  let cb = split_chunks(b)
  let n = if ca.length() < cb.length() { ca.length() } else { cb.length() }
  let mut zero_tie = 0
  for i in 0..<n {
    let x = ca[i]
    let y = cb[i]
    if x.digits && y.digits {
      let (numeric, zeros) = compare_digit_runs(x.text, y.text)
      if numeric != 0 {
        return numeric
      }
      if zero_tie == 0 {
        zero_tie = zeros
      }
    } else {
      let c = compare_text_runs(x.text, y.text, opts)
      if c != 0 {
        return c
      }
    }
  }
  let by_count = ca.length().compare(cb.length())
  if by_count != 0 {
    return by_count
  }
  zero_tie
}

///|
/// Return a new array containing the items of `items`, sorted in natural
/// order. The sort is stable and `items` is not modified.
pub fn sorted(
  items : Array[String],
  opts~ : Options = Options::default(),
) -> Array[String] {
  let out = items.copy()
  out.sort_by((x, y) => compare(x, y, opts~))
  out
}

///|
/// Sort `items` in place in natural order (stable).
pub fn sort_in_place(
  items : Array[String],
  opts~ : Options = Options::default(),
) -> Unit {
  items.sort_by((x, y) => compare(x, y, opts~))
}

///|
/// Return a new array with the items of `items` sorted by the key produced
/// by `key`, in natural order (stable).
pub fn[T] sorted_by_key(
  items : Array[T],
  key : (T) -> String,
  opts~ : Options = Options::default(),
) -> Array[T] {
  let out = items.copy()
  out.sort_by((x, y) => compare(key(x), key(y), opts~))
  out
}
