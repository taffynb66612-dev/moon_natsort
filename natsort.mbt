///|
/// Options that control how two strings are compared in natural order.
#derive(Eq, Debug)
pub(all) struct Options {
  /// Compare ASCII letters without regard to case (`A` == `a`).
  ignore_case : Bool
  /// Reverse the order without reversing ties.
  descending : Bool
}

///|
/// Default options: ascending, case-sensitive comparison.
pub fn Options::default() -> Options {
  { ignore_case: false, descending: false, }
}

///|
/// One piece of a split string: either a run of ASCII digits or a run of
/// non-digit characters.
priv struct Chunk {
  digits : Bool
  text : StringView
}

///|
/// Scan a single nonempty run. Boundaries can only occur next to ASCII
/// digits, so neither end can fall inside a UTF-16 surrogate pair.
fn next_chunk(s : String, start : Int32) -> Chunk {
  let digits = s[start] >= '0' && s[start] <= '9'
  let mut end = start + 1
  while end < s.length() && (s[end] >= '0' && s[end] <= '9') == digits {
    end += 1
  }
  { digits, text: s[start:end], }
}

///|
/// Drop leading ASCII zeros, keeping at least one digit (`"007"` -> `"7"`).
fn strip_leading_zeros(s : StringView) -> StringView {
  let mut i = 0
  while i + 1 < s.length() && s[i] == '0' {
    i += 1
  }
  s[i:]
}

///|
/// Compare two digit runs by numeric value, without converting to integers,
/// so arbitrarily long numbers are handled exactly.
/// Returns `(numeric_order, leading_zero_order)`; the second value is only
/// used as a final tie-breaker.
fn compare_digit_runs(a : StringView, b : StringView) -> (Int32, Int32) {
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
fn compare_text_runs(a : StringView, b : StringView, opts : Options) -> Int32 {
  if opts.ignore_case {
    a.compare_ignore_ascii_case(b)
  } else {
    a.lexical_compare(b)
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
  // Swap operands so all decisions (including padding) reverse together.
  if opts.descending {
    compare_forward(b, a, opts)
  } else {
    compare_forward(a, b, opts)
  }
}

///|
fn compare_forward(a : String, b : String, opts : Options) -> Int32 {
  let mut i = 0
  let mut j = 0
  let mut zero_tie = 0
  while i < a.length() && j < b.length() {
    let x = next_chunk(a, i)
    let y = next_chunk(b, j)
    i += x.text.length()
    j += y.text.length()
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
  // Padding is less significant than any remaining suffix.
  if i < a.length() {
    return 1
  }
  if j < b.length() {
    return -1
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
  out.mut_view().stable_sort_by((x, y) => compare(x, y, opts~))
  out
}

///|
/// Sort `items` in place in natural order (stable).
pub fn sort_in_place(
  items : Array[String],
  opts~ : Options = Options::default(),
) -> Unit {
  items.mut_view().stable_sort_by((x, y) => compare(x, y, opts~))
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
  out.mut_view().stable_sort_by((x, y) => compare(key(x), key(y), opts~))
  out
}
