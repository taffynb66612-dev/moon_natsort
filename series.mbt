///|
/// A list can contain several ordered series, e.g. both clipN.exr and
/// clipN.json. Keep the positions in each series in original input order.
priv struct NumberedSeries {
  layout : Array[StringView]
  rows : Array[Int32]
}

///|
/// These are owned, nonempty runs of original positions. Sorted endpoints
/// prove when the runs cannot overlap. An equal spelling is not sufficient
/// evidence for that shortcut: compare the original positions as well.
fn merge_series(
  a : Array[Int32],
  b : Array[Int32],
  rank : (Int32, Int32) -> Int32,
) -> Array[Int32] {
  if rank(a[a.length() - 1], b[0]) < 0 {
    a.append(b[:])
    return a
  }
  let out = Array(capacity=a.length() + b.length())
  let mut left = 0
  let mut right = 0
  while left < a.length() && right < b.length() {
    if rank(a[left], b[right]) < 0 {
      out.push(a[left])
      left += 1
    } else {
      out.push(b[right])
      right += 1
    }
  }
  out.append(a[left:])
  out.append(b[right:])
  out
}

///|
/// Already ordered runs need no merging. Reverse only a strictly
/// decreasing run: equal names would have their stable order reversed.
/// A random list normally fails on one of the first few comparisons.
fn monotone_copy(
  items : Array[String],
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  let n = items.length()
  guard n >= 2 else { return None }
  let reverse = row_order(items, paths, opts, 0, 1) > 0
  for i in 2..<n {
    guard (row_order(items, paths, opts, i - 1, i) > 0) == reverse else {
      return None
    }
  }
  Some(
    if reverse {
      Array::makei(n, i => items[n - 1 - i])
    } else {
      items.copy()
    },
  )
}

///|
/// Bound classification to four layouts, each subject to the same six-field,
/// nine-digit limits as the homogeneous case. A few unsupported rows can
/// be inserted after merging. Give recurring layouts priority over early
/// singletons. An unlucky choice may miss the optimization, never a row.
fn split_series(
  items : Array[String],
) -> (Array[NumberedSeries], Array[Int32])? {
  let slots = 4
  let groups : Array[NumberedSeries] = []
  let exceptions = []
  let mut confirmed = 0
  let budget = exception_limit(items.length())
  let probe = []
  for i, name in items {
    let mut found = false
    let limit = if confirmed == slots { slots } else { groups.length() }
    for j in 0..<limit {
      let group = groups[j]
      if read_fields(group.layout, name, probe, 0) {
        group.rows.push(i)
        if group.rows.length() == 2 {
          // The first confirmed groups have at least two rows apiece.
          // All remaining candidates have just one, never more than
          // four slots plus the bounded number of possible exceptions.
          groups.swap(j, confirmed)
          confirmed += 1
        }
        found = true
        break
      }
    }
    if !found {
      if confirmed < slots && field_literals(name, minimum=1) is Some(layout) {
        groups.push({ layout, rows: [i], })
      } else {
        exceptions.push(i)
      }
      guard exceptions.length() <= budget &&
        groups.length() + exceptions.length() <= slots + budget else {
        return None
      }
    }
  }
  guard groups.length() > 1 else { return None }
  // Any candidate outside the slots was never promoted.
  if groups.length() > slots {
    for k in slots..<groups.length() {
      exceptions.push(groups[k].rows[0])
    }
    groups.truncate(slots)
  }
  Some((groups, exceptions))
}

///|
/// When only the text after the final number varies, ranking at most
/// four suffixes is enough. Use the same rank for case-folded ties.
/// No cross-run comparisons are required, even for interleaved sidecars.
fn suffix_copy(
  items : Array[String],
  groups : Array[NumberedSeries],
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  let parts = groups[0].layout
  let last = parts.length() - 1
  for group in groups {
    let layout = group.layout
    guard layout.length() == parts.length() else { return None }
    for j in 0..<last {
      guard layout[j] == parts[j] else { return None }
    }
    // A separator can move a zero tie ahead of the remaining text.
    guard !paths || !has_boundary(layout[last]) else { return None }
  }
  let n = items.length()
  let columns = make_columns(n, last)
  let ranks = FixedArray::make(n, 0)
  for group in groups {
    let mut rank = 0
    for other in groups {
      if compare_text_runs(other.layout[last], group.layout[last], opts) < 0 {
        rank += 1
      }
    }
    for i in group.rows {
      guard read_fields(group.layout, items[i], columns, i) else { return None }
      ranks[i] = rank
    }
  }
  // For a single field the complete key has just three small integers.
  // An ordered list needs neither an index permutation nor a merge.
  if last == 1 && ordered_suffixes(columns[0], ranks, opts.descending) {
    return Some(items.copy())
  }
  let order = order_columns(
    n,
    parts,
    columns,
    opts.descending,
    paths,
    suffixes=(ranks, groups.length() - 1),
  )
  Some(Array::makei(n, i => items[order[i]]))
}

///|
fn ordered_suffixes(
  col : NumberColumn,
  ranks : FixedArray[Int32],
  descending : Bool,
) -> Bool {
  for i in 1..<ranks.length() {
    let by_number = col.values[i - 1].compare(col.values[i])
    let order = if by_number != 0 {
      by_number
    } else if ranks[i - 1] != ranks[i] {
      ranks[i - 1].compare(ranks[i])
    } else {
      col.widths[i - 1].compare(col.widths[i])
    }
    if (if descending { order < 0 } else { order > 0 }) {
      return false
    }
  }
  true
}

///|
fn series_copy(
  items : Array[String],
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  guard items.length() >= 512 else { return None }
  guard split_series(items) is Some((groups, exceptions)) else { return None }
  if exceptions.is_empty() &&
    suffix_copy(items, groups, paths, opts) is Some(result) {
    return Some(result)
  }
  if monotone_copy(items, paths, opts) is Some(result) {
    return Some(result)
  }
  let rank = (a, b) => row_order(items, paths, opts, a, b)
  let mut runs = []
  for group in groups {
    let rows = group.rows
    guard column_order(
        rows.length(),
        group.layout,
        i => items[rows[i]],
        opts.descending,
        paths,
      )
      is Some(order) else {
      return None
    }
    runs.push(Array::makei(rows.length(), i => rows[order[i]]))
  }
  // Order at most four runs by their first row. In each of at most two
  // merge levels every index participates in at most one linear merge.
  runs.sort_by((a, b) => rank(a[0], b[0]))
  while runs.length() > 1 {
    let next = []
    for i = 0; i < runs.length(); i = i + 2 {
      next.push(
        if i + 1 == runs.length() {
          runs[i]
        } else {
          merge_series(runs[i], runs[i + 1], rank)
        },
      )
    }
    runs = next
  }
  let merged = runs[0]
  if exceptions.is_empty() {
    Some(merged.map(i => items[i]))
  } else {
    Some(insert_exceptions(items, i => merged[i], exceptions, paths, opts))
  }
}
