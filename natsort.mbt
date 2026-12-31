///|
/// Options that control how two strings are compared in natural order.
#derive(Eq, Debug)
pub(all) struct Options {
  /// Compare ASCII letters without regard to case (`A` == `a`).
  ignore_case : Bool
  /// Reverse the comparison order (`file10` before `file2`), while keeping
  /// equal items in their original relative order during sorting.
  descending : Bool
}

///|
/// Default options: case-sensitive, ascending natural order.
pub fn Options::default() -> Options {
  { ignore_case: false, descending: false, }
}

///|
/// Build `Options` with optional named overrides, defaulting to
/// case-sensitive ascending order.
pub fn Options::new(
  ignore_case~ : Bool = false,
  descending~ : Bool = false,
) -> Options {
  { ignore_case, descending, }
}

///|
/// One piece of a split string: either a run of ASCII digits (`'0'..'9'`) or a
/// run of non-digit characters, stored as a zero-copy slice of the input.
priv struct Chunk {
  digits : Bool
  text : StringView
}

///|
/// Return whether a UTF-16 code unit represents an ASCII digit (`'0'..'9'`).
/// UTF-16 surrogate code units (`0xD800..0xDFFF`) and non-ASCII digits (e.g.
/// fullwidth `'０'..'９'`) never fall in `0x0030..0x0039`, so chunk boundaries
/// always stay on valid Unicode scalar boundaries.
fn is_ascii_digit_unit(u : UInt16) -> Bool {
  u >= '0' && u <= '9'
}

///|
/// Normalize an arbitrary comparison result into `-1`, `0`, or `1`.
fn normalize_order(cmp : Int32) -> Int32 {
  if cmp < 0 {
    -1
  } else if cmp > 0 {
    1
  } else {
    0
  }
}

///|
/// Scan a single nonempty run. Boundaries can only occur next to ASCII
/// digits, so neither end can fall inside a UTF-16 surrogate pair.
fn next_chunk(s : StringView, start : Int32) -> Chunk {
  let digits = is_ascii_digit_unit(s[start])
  let mut end = start + 1
  while end < s.length() && is_ascii_digit_unit(s[end]) == digits {
    end += 1
  }
  { digits, text: s[start:end], }
}

///|
/// Drop leading ASCII zeros, keeping at least one digit (`"007"` -> `"7"`,
/// `"000"` -> `"0"`).
fn strip_leading_zeros(s : StringView) -> StringView {
  let len = s.length()
  if len == 0 {
    return s
  }
  let mut i = 0
  while i + 1 < len && s[i] == '0' {
    i += 1
  }
  s[i:]
}

///|
/// Both comparison paths receive at least one digit per numeric run.
fn compare_significant_digits(a : StringView, b : StringView) -> Int32 {
  let by_length = a.length().compare(b.length())
  normalize_order(if by_length != 0 { by_length } else { a.lexical_compare(b) })
}

///|
/// Compare two digit runs by numeric value without converting to fixed-width
/// integers, so arbitrarily long numbers are handled exactly.
/// Returns `(numeric_order, leading_zero_order)`; the second value is only
/// used as a final tie-breaker.
fn compare_digit_runs(a : StringView, b : StringView) -> (Int32, Int32) {
  let sa = strip_leading_zeros(a)
  let sb = strip_leading_zeros(b)
  // Fewer leading zeros sorts first: "0" < "00", "1" < "01" < "001".
  let zeros = (a.length() - sa.length()).compare(b.length() - sb.length())
  (compare_significant_digits(sa, sb), normalize_order(zeros))
}

///|
/// Compare two non-digit runs in true lexicographic (code-unit) order.
/// Uses `lexical_compare` rather than `StringView::compare` (which is shortlex
/// and compares lengths before characters).
fn compare_text_runs(a : StringView, b : StringView, opts : Options) -> Int32 {
  let raw = if opts.ignore_case {
    a.compare_ignore_ascii_case(b)
  } else {
    a.lexical_compare(b)
  }
  normalize_order(raw)
}

///|
/// Compare a digit run against a non-digit run.
/// ASCII digits occupy code units `0x30..0x39`, so every non-digit text run
/// begins strictly below `'0'` (symbols like `' '`, `'!'`, `'-'`, `'.'`) or
/// strictly above `'9'` (ASCII letters, `'_'`, CJK/Unicode, emoji).
fn compare_digit_and_text(digit_first : Bool, text : StringView) -> Int32 {
  if text.length() == 0 {
    return if digit_first { 1 } else { -1 }
  }
  let text_before_digits = text[0] < '0'
  if digit_first {
    if text_before_digits {
      1
    } else {
      -1
    }
  } else if text_before_digits {
    -1
  } else {
    1
  }
}

///|
/// Compare `a` and `b` in ascending natural sort order.
fn compare_asc(a : StringView, b : StringView, opts : Options) -> Int32 {
  if a == b {
    return 0
  }
  if a.is_empty() {
    return -1
  }
  if b.is_empty() {
    return 1
  }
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
    } else if x.digits != y.digits {
      return if x.digits {
        compare_digit_and_text(true, y.text)
      } else {
        compare_digit_and_text(false, x.text)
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
/// Compare `a` and `b` in natural sort order.
///
/// Returns `-1` if `a` comes first, `0` if both strings are equal under
/// `opts`, and `1` if `b` comes first. When `opts.descending` is `true`,
/// non-zero results are negated while `0` remains `0` so sorting stays stable.
///
/// Rules:
/// 1. Split each string into alternating runs of ASCII digits and non-digits.
/// 2. Compare runs pairwise: digit runs by numeric value, text runs as text,
///    and digit-vs-text runs by ASCII digit band (`< '0'` < digits < `> '9'`).
/// 3. If all shared runs are equal, the string with fewer runs comes first.
/// 4. If still equal, digit runs with fewer leading zeros come first;
///    otherwise the two strings compare equal (stable sorting keeps their
///    input order).
pub fn compare(
  a : String,
  b : String,
  opts~ : Options = Options::default(),
) -> Int32 {
  let ord = compare_asc(a[:], b[:], opts)
  if opts.descending {
    -ord
  } else {
    ord
  }
}

///|
/// Return a new array containing the items of `items`, sorted in natural
/// order. The sort is stable and `items` is not modified.
pub fn sorted(
  items : Array[String],
  opts~ : Options = Options::default(),
) -> Array[String] {
  if batch_copy(items, opts.descending, false) is Some(fast) {
    return fast
  }
  let out = items.copy()
  out.mut_view().stable_sort_by((x, y) => compare(x, y, opts~))
  out
}

///|
/// Sort `items` in place in natural order (stable). May use linear
/// temporary storage for a verified batch of numbered strings.
pub fn sort_in_place(
  items : Array[String],
  opts~ : Options = Options::default(),
) -> Unit {
  if batch_copy(items, opts.descending, false) is Some(fast) {
    fast.blit_to(items)
    return
  }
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
