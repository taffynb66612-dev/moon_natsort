///|
/// The general comparator is the specification. Optimize only when the
/// literal runs, including separators, are byte-for-byte identical. The
/// case-insensitive option then makes no difference.
fn batch_copy(
  items : Array[String],
  descending : Bool,
  paths : Bool,
) -> Array[String]? {
  match numbered_copy(items, descending) {
    Some(result) => Some(result)
    None => multi_field_copy(items, descending, paths)
  }
}

///|
/// Each digit run has a literal on its left, plus a final suffix. The
/// first and last literal may be empty. A small fixed field budget keeps
/// work and additional storage linear even for adversarial input.
fn field_literals(first : String, minimum~ : Int32 = 2) -> Array[StringView]? {
  let parts = []
  let mut start = 0
  let mut pos = 0
  while pos < first.length() {
    if !is_ascii_digit_unit(first[pos]) {
      pos += 1
      continue
    }
    guard parts.length() < 6 else { return None }
    parts.push(first[start:pos])
    let digit = pos
    while pos < first.length() && is_ascii_digit_unit(first[pos]) {
      guard pos - digit < 9 else { return None }
      pos += 1
    }
    start = pos
  }
  guard parts.length() >= minimum else { return None }
  parts.push(first[start:])
  Some(parts)
}

///|
priv struct NumberColumn {
  values : FixedArray[Int32]
  widths : FixedArray[Int32]
  mut low : Int32
  mut high : Int32
  mut padded : Bool
  mut same_width : Bool
}

///|
/// Pass no columns for the inexpensive early probes. Probe success never
/// substitutes for checking the entire batch before doing a scatter.
fn read_fields(
  parts : Array[StringView],
  name : String,
  columns : Array[NumberColumn],
  row : Int32,
) -> Bool {
  let mut pos = 0
  for j in 0..<(parts.length() - 1) {
    let literal = parts[j]
    guard name[pos:].has_prefix(literal) else { return false }
    pos += literal.length()
    let start = pos
    let mut value = 0
    while pos < name.length() && is_ascii_digit_unit(name[pos]) {
      guard pos - start < 9 else { return false }
      value = value * 10 + (name[pos].to_int() - 48)
      pos += 1
    }
    guard pos != start else { return false }
    if !columns.is_empty() {
      let col = columns[j]
      let width = pos - start
      col.values[row] = value
      col.widths[row] = width
      col.low = col.low.min(value)
      col.high = col.high.max(value)
      if width != col.widths[0] {
        col.same_width = false
      }
      if width > 1 && name[start] == '0' {
        col.padded = true
      }
    }
  }
  name[pos:] == parts[parts.length() - 1]
}

///|
fn has_boundary(literal : StringView) -> Bool {
  for i in 0..<literal.length() {
    if is_separator(literal[i]) {
      return true
    }
  }
  false
}

///|
/// With identical literals, each component's key is the tuple
/// (all numeric values, all widths). Equal numeric values have equal
/// significant lengths, so comparing widths breaks exactly the zero ties.
/// Use stable passes from the least significant field to the first. In
/// whole-string mode ALL fields form one component, even across slashes.
fn multi_field_copy(
  items : Array[String],
  descending : Bool,
  paths : Bool,
) -> Array[String]? {
  let n = items.length()
  guard n >= 256 && field_literals(items[0]) is Some(parts) else { return None }
  for i in [1, n / 2, n - 1] {
    guard read_fields(parts, items[i], [], 0) else { return None }
  }
  guard column_order(n, parts, i => items[i], descending, paths) is Some(order) else {
    return None
  }
  Some(Array::makei(n, i => items[order[i]]))
}

///|
/// The permutation is local to the validated rows. Sparse exceptions keep
/// a separate mapping from these positions back to original indices.
fn column_order(
  n : Int32,
  parts : Array[StringView],
  name_at : (Int32) -> String,
  descending : Bool,
  paths : Bool,
) -> FixedArray[Int32]? {
  let columns = make_columns(n, parts.length() - 1)
  for i in 0..<n {
    guard read_fields(parts, name_at(i), columns, i) else { return None }
  }
  Some(order_columns(n, parts, columns, descending, paths))
}

///|
fn make_columns(n : Int32, count : Int32) -> Array[NumberColumn] {
  Array::makei(count, _ => {
    values: FixedArray::make(n, 0),
    widths: FixedArray::make(n, 0),
    low: 999999999,
    high: 0,
    padded: false,
    same_width: true,
  })
}

///|
/// Suffix ranks, when present, are the last text run of the last
/// component. They break value ties before any deferred zero padding.
fn order_columns(
  n : Int32,
  parts : Array[StringView],
  columns : Array[NumberColumn],
  descending : Bool,
  paths : Bool,
  suffixes? : (FixedArray[Int32], Int32),
) -> FixedArray[Int32] {
  let positions = Positions::new(n, descending)
  let mut end = columns.length()
  while end > 0 {
    let mut start = end - 1
    while start > 0 && !(paths && has_boundary(parts[start])) {
      start -= 1
    }
    for j = end - 1; j >= start; j = j - 1 {
      let col = columns[j]
      if col.padded && !col.same_width {
        positions.by_value(col.widths, 1, 9)
      }
    }
    if end == columns.length() && suffixes is Some((values, high)) {
      positions.by_value(values, 0, high)
    }
    for j = end - 1; j >= start; j = j - 1 {
      let col = columns[j]
      positions.by_value(col.values, col.low, col.high)
    }
    end = start
  }
  positions.order
}
