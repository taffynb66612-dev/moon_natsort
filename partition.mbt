///|
/// Look for a complete digit run immediately after identical text. Only
/// the proposed cut is sampled. Validate the prefix and the entire run
/// independently on every row, including rows outside the sample.
fn primary_prefix(items : Array[String]) -> StringView? {
  let first = items[0]
  let n = items.length()
  let mut cut = first.length()
  for i in [1, n / 4, n / 2, n - 1] {
    if number_slot(first, items[i]) is Some(slot) {
      cut = cut.min(slot.prefix.length())
    }
  }
  if cut < first.length() {
    Some(first[:cut])
  } else {
    None
  }
}

///|
/// Keep both fields in a value. Validating a row and revisiting a counted
/// prefix should not create a separate heap tuple for every parsed name.
#valtype
priv struct PrimaryNumber {
  value : Int32
  end : Int32
}

///|
/// Return the primary value and end offset. Everything after it is unrestricted.
/// Reject a tenth digit before multiplying. A negative value means no match.
fn primary_number(prefix : StringView, name : String) -> PrimaryNumber {
  let start = prefix.length()
  guard start < name.length() &&
    is_ascii_digit_unit(name[start]) &&
    name.has_prefix(prefix) else {
    return { value: -1, end: 0, }
  }
  for pos = start, value = 0; pos < name.length() &&
     is_ascii_digit_unit(name[pos]); {
    if pos - start >= 9 {
      break { value: -1, end: 0, }
    }
    continue pos + 1, value * 10 + (name[pos].to_int() - 48)
  } nobreak {
    { value, end: pos, }
  }
}

///|
/// The caller has removed only identical, complete runs. Keep the exact
/// component boundaries and leading-zero rule used by the public API.
fn sort_tail_block(
  result : Array[String],
  left : Int32,
  right : Int32,
  offset : Int32,
  paths : Bool,
  opts : Options,
) -> Unit {
  result
  .mut_view(start=left, end=right)
  .stable_sort_by((a, b) => {
    let cmp = if paths {
      path_asc(a, b, opts, start=offset)
    } else {
      compare_asc(a[offset:], b[offset:], opts)
    }
    if opts.descending {
      -cmp
    } else {
      cmp
    }
  })
}

///|
/// Even with arbitrarily many distinct tails, the first varying number
/// decides every comparison across buckets. Earlier path components and
/// runs are identical. Within a bucket, remove only whole, identical runs
/// before resuming the usual text or path comparison.
fn partition_copy(
  items : Array[String],
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  let n = items.length()
  guard n >= 1024 && primary_prefix(items) is Some(prefix) else { return None }
  if grid_copy(items, prefix, paths, opts) is Some(grid) {
    return Some(grid)
  }
  let values = FixedArray::make(n, 0)
  let mut low = 999999999
  let mut high = 0
  let ends = FixedArray::make(n, 0)
  for i, name in items {
    let { value, end, } = primary_number(prefix, name)
    guard value >= 0 else { return None }
    ends[i] = end
    values[i] = value
    low = low.min(value)
    high = high.max(value)
  }
  guard low < high else { return None }
  let positions = Positions::new(n, opts.descending)
  positions.by_value(values, low, high)
  let order = positions.order
  let result = Array::makei(n, i => items[order[i]])
  let mut left = 0
  while left < n {
    let value = values[order[left]]
    let mut cut = ends[order[left]]
    let mut right = left + 1
    while right < n && values[order[right]] == value {
      // Equal values of equal width have identical digits. A width
      // difference anywhere in the bucket means that its leading-zero
      // tie must still be resolved by the complete comparison.
      if ends[order[right]] != cut {
        cut = prefix.length()
      }
      right += 1
    }
    if right > left + 1 {
      sort_tail_block(result, left, right, cut, paths, opts)
    }
    left = right
  }
  Some(result)
}
