///|
/// Skip only complete runs with a remainder in both keys. "clip2" and
/// "clip19" diverge exactly at a boundary. In "f19" and "f100", trimming
/// "f1" would instead compare 9 against 00. A transition next to an
/// ASCII digit cannot split a surrogate pair.
fn complete_prefix(a : String, b : String) -> StringView {
  let limit = a.length().min(b.length())
  let mut end = 0
  while end < limit && a[end] == b[end] {
    end += 1
  }
  if end > 0 && end < limit {
    let before = is_ascii_digit_unit(a[end - 1])
    if is_ascii_digit_unit(a[end]) != before &&
      is_ascii_digit_unit(b[end]) != before {
      return a[:end]
    }
  }
  // Earlier positions are identical on both sides, so one check suffices.
  for i = end - 1; i > 0; i = i - 1 {
    if is_ascii_digit_unit(a[i - 1]) != is_ascii_digit_unit(a[i]) {
      return a[:i]
    }
  }
  a[:0]
}

///|
/// Four of five samples may share a prefix even if one is an outlier.
/// Equal prefixes are contiguous in lexical order, so testing the two
/// windows' endpoints suffices. The sample never decides a comparison.
fn prefix_candidate(keys : Array[String]) -> StringView {
  let last = keys.length() - 1
  let sample = [
    keys[0],
    keys[last / 4],
    keys[last / 2],
    keys[last - last / 4],
    keys[last],
  ]
  sample.sort_by((a, b) => a.lexical_compare(b))
  let left = complete_prefix(sample[0], sample[3])
  let right = complete_prefix(sample[1], sample[4])
  if left.length() >= right.length() {
    left
  } else {
    right
  }
}

///|
/// A raw match is insufficient: the last run must end at the cut on
/// *each* row. For example, x19a and x190b both start with x19.
/// Reject weak candidates to limit repeated full-key comparisons in
/// poorly clustered inputs. This threshold only affects performance.
fn prefix_members(keys : Array[String], prefix : StringView) -> Array[Bool]? {
  let cut = prefix.length()
  if cut == 0 {
    return None
  }
  let prior = is_ascii_digit_unit(prefix[cut - 1])
  let mut remaining = keys.length() / 5
  let members = []
  for k in keys {
    let matches = k.length() > cut &&
      is_ascii_digit_unit(k[cut]) != prior &&
      k.has_prefix(prefix)
    if !matches {
      if remaining == 0 {
        return None
      }
      remaining -= 1
    }
    members.push(matches)
  }
  Some(members)
}

///|
/// Stable natural sort on whole-string keys with a long common prefix.
/// Extracts exactly one key per item in input order. The prefix is optional
/// and detected automatically. Order is identical to `sorted_by_cached_key`.
/// For short or unrelated keys, prefer `sorted_by_key` or `sorted_by_cached_key`.
/// For path-component semantics use `sorted_paths` instead.
pub fn[T] sorted_by_key_with_shared_prefix(
  items : Array[T],
  key : (T) -> String,
  opts~ : Options = Options::default(),
) -> Array[T] {
  if items.length() < 5 {
    return sorted_by_cached_key(items, key, opts~)
  }
  let keys = items.map(key)
  if keys.all(k => k == keys[0]) {
    return items.copy()
  }
  let prefix = prefix_candidate(keys)
  guard prefix_members(keys, prefix) is Some(members) else {
    let full = Array::makei(keys.length(), i => {
      (NaturalKey::new(keys[i]), items[i])
    })
    full.mut_view().stable_sort_by((a, b) => a.0.compare(b.0, opts~))
    return full.map(pair => pair.1)
  }
  let rows = Array::makei(keys.length(), i => {
    let start = if members[i] { prefix.length() } else { 0 }
    (parse_key(keys[i][start:]), i)
  })
  // Two members omit identical runs with identical padding. Two outsiders
  // have complete keys. A mixed pair must compare the original strings:
  // even a non-member can tie under ASCII case folding.
  rows
  .mut_view()
  .stable_sort_by((a, b) => {
    if members[a.1] == members[b.1] {
      a.0.compare(b.0, opts~)
    } else {
      compare(keys[a.1], keys[b.1], opts~)
    }
  })
  rows.map(row => items[row.1])
}
