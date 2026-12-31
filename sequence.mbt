///|
/// Inclusive, nonnegative decimal endpoints. No fixed-width conversion,
/// including when a sequence starts with 0 or crosses a power of ten.
#derive(Eq, Debug, ToJson)
pub struct SequenceRange {
  first : String
  last : String
}

///|
/// Parse an inclusive range such as "0001..0120". Reject whitespace,
/// signs, non-ASCII digits, empty endpoints and decreasing intervals.
pub fn SequenceRange::parse(text : String) -> SequenceRange? {
  guard text.split_once("..") is Some((left, right)) else { return None }
  guard !left.is_empty() &&
    !right.is_empty() &&
    left.all(c => c >= '0' && c <= '9') &&
    right.all(c => c >= '0' && c <= '9') else {
    return None
  }
  let first = strip_leading_zeros(left)
  let last = strip_leading_zeros(right)
  guard compare_significant_digits(first, last) <= 0 else { return None }
  Some({ first: first.to_owned(), last: last.to_owned(), })
}

///|
/// The same number can have several spellings, e.g. 7, 07 and 0007.
/// Every occurrence has a one-based position in the original input.
#derive(Eq, Debug, ToJson)
pub struct RepeatedNumber {
  number : String
  lines : Array[Int32]
}

///|
/// One group keeps the exact text before and after a filename number.
/// The first and last numbers are observed values, even with a target range.
#derive(Eq, Debug, ToJson)
pub struct SequenceGroup {
  prefix : String
  suffix : String
  entries : Int32
  distinct : Int32
  first : String
  last : String
  missing : Array[SequenceRange]
  duplicates : Array[RepeatedNumber]
  outside_lines : Array[Int32]
}

///|
/// Groups are in first appearance order. A clean report has a nonempty
/// sequence, no skipped lines, gaps, duplicate numbers or out-of-range lines.
#derive(Eq, Debug, ToJson)
pub struct SequenceReport {
  clean : Bool
  rows : Int32
  expected : SequenceRange?
  groups : Array[SequenceGroup]
  skipped_lines : Array[Int32]
}

///|
/// Find the stem before a final extension of the form [A-Za-z][A-Za-z0-9]*.
/// This excludes the 4 in "take02.mp4" but keeps "take.002" numbered.
/// A leading dot alone does not introduce an extension.
fn stem_end(name : StringView) -> Int32 {
  if name.rev_find_code_unit('.') is Some(dot) &&
    dot > 0 &&
    dot + 1 < name.length() {
    let ext = name[dot + 1:]
    if ext[0].to_char() is Some(first) &&
      first.is_ascii_alphabetic() &&
      ext.all(c => c.is_ascii_alphabetic() || (c >= '0' && c <= '9')) {
      return dot
    }
  }
  name.length()
}

///|
/// Only inspect the last path component. Grouping keeps the exact directory,
/// letter case, separators, Unicode spelling, and any trailing text.
fn sequence_parts(path : String) -> (String, String, String)? {
  let name = basename_view(path)
  let mut end = stem_end(name)
  while end > 0 && !is_ascii_digit_unit(name[end - 1]) {
    end -= 1
  }
  guard end > 0 else { return None }
  let mut start = end - 1
  while start > 0 && is_ascii_digit_unit(name[start - 1]) {
    start -= 1
  }
  let prefix = path[:path.length() - name.length() + start].to_owned()
  let number = strip_leading_zeros(name[start:end]).to_owned()
  Some((prefix, number, name[end:].to_owned()))
}

///|
/// Move one step on a nonempty canonical decimal. The predecessor is
/// requested only for a number strictly above the next required value.
fn neighbor(number : String, forward : Bool) -> String {
  guard! forward || number != "0"
  let carry : UInt16 = if forward { '9' } else { '0' }
  let mut end = number.length()
  while end > 0 && number[end - 1] == carry {
    end -= 1
  }
  if end == 0 {
    return "1" + String::make(number.length(), '0')
  }
  let digit = number[end - 1].to_int() - 48 + (if forward { 1 } else { -1 })
  let tail = String::make(
    number.length() - end,
    if forward {
      '0'
    } else {
      '9'
    },
  )
  if end == 1 && digit == 0 && !tail.is_empty() {
    return tail
  }
  "\{number[:end-1]}\{digit}\{tail}"
}

///|
priv struct SequenceIndex {
  prefix : String
  suffix : String
  mut count : Int32
  by_number : Map[String, Array[Int32]]
}

///|
/// Walk distinct numbers, not the distance between them. A gap with
/// trillions of missing values costs one pair of decimal endpoints.
fn SequenceIndex::summarize(
  self : SequenceIndex,
  expected : SequenceRange?,
) -> SequenceGroup {
  let ids = sorted(self.by_number.keys().collect())
  let first = ids[0]
  let last = ids[ids.length() - 1]
  let target = expected.unwrap_or(SequenceRange::{ first, last, })
  let missing = []
  let duplicates = []
  let outside_lines = []
  let mut next = target.first
  for number in ids {
    let lines = self.by_number[number]
    if lines.length() > 1 {
      duplicates.push(RepeatedNumber::{ number, lines, })
    }
    if compare_significant_digits(number[:], target.first[:]) < 0 ||
      compare_significant_digits(number[:], target.last[:]) > 0 {
      outside_lines.append(lines)
      continue
    }
    if number != next {
      missing.push(SequenceRange::{
        first: next,
        last: neighbor(number, false),
      })
    }
    next = neighbor(number, true)
  }
  if compare_significant_digits(next[:], target.last[:]) <= 0 {
    missing.push(SequenceRange::{ first: next, last: target.last, })
  }
  outside_lines.sort()
  {
    prefix: self.prefix,
    suffix: self.suffix,
    entries: self.count,
    distinct: ids.length(),
    first,
    last,
    missing,
    duplicates,
    outside_lines,
  }
}

///|
/// Audit the rightmost ASCII number in each filename stem. Ignore numbers
/// in directories and a final alphanumeric extension starting with a letter.
/// Zero padding is insignificant here, even though it breaks sorting ties.
/// Without an expected range, only gaps between observed values are knowable.
/// The optional range applies separately to every observed group.
/// This function reads no files and does not change the input.
pub fn inspect_sequences(
  names : Array[String],
  expected? : SequenceRange,
) -> SequenceReport {
  let groups : Map[(String, String), SequenceIndex] = Map([])
  let order : Array[SequenceIndex] = []
  let skipped_lines = []
  for i, path in names {
    guard sequence_parts(path) is Some((prefix, number, suffix)) else {
      skipped_lines.push(i + 1)
      continue
    }
    let index = groups.get_or_init((prefix, suffix), () => {
      let entry = SequenceIndex::{
        prefix,
        suffix,
        count: 0,
        by_number: Map([]),
      }
      order.push(entry)
      entry
    })
    index.count += 1
    index.by_number.get_or_init(number, () => []).push(i + 1)
  }
  let summaries = order.map(index => index.summarize(expected))
  let clean = !summaries.is_empty() &&
    skipped_lines.is_empty() &&
    summaries.all(group => {
      group.missing.is_empty() &&
      group.duplicates.is_empty() &&
      group.outside_lines.is_empty()
    })
  { clean, rows: names.length(), expected, groups: summaries, skipped_lines, }
}
