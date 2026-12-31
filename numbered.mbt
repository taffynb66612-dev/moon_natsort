///|
/// The only variable part must be one *entire* run of ASCII digits.
/// A mismatch inside "frame19"/"frame100" must include the leading 1.
/// Returning views keeps even long, non-ASCII folder names intact.
priv struct NumberSlot {
  prefix : StringView
  suffix : StringView
}

///|
fn number_slot(a : String, b : String) -> NumberSlot? {
  let limit = a.length().min(b.length())
  let mut start = 0
  while start < limit && a[start] == b[start] {
    start += 1
  }
  while start > 0 && is_ascii_digit_unit(a[start - 1]) {
    start -= 1
  }
  guard start < limit &&
    is_ascii_digit_unit(a[start]) &&
    is_ascii_digit_unit(b[start]) else {
    return None
  }
  let mut end = start + 1
  while end < a.length() && is_ascii_digit_unit(a[end]) {
    end += 1
  }
  Some({ prefix: a[:start], suffix: a[end:], })
}

///|
/// A sentinel is safe because values are nonnegative. Nine digits always
/// fit in Int32. Reject longer runs *before* arithmetic and use the exact
/// comparator for the entire batch, including leading zeroes.
fn NumberSlot::read(self : NumberSlot, name : String) -> Int32 {
  let start = self.prefix.length()
  let end = name.length() - self.suffix.length()
  guard end > start &&
    end - start <= 9 &&
    name.has_prefix(self.prefix) &&
    name.has_suffix(self.suffix) else {
    return -1
  }
  let mut value = 0
  for i in start..<end {
    let unit = name[i]
    guard is_ascii_digit_unit(unit) else { return -1 }
    value = value * 10 + (unit.to_int() - 48)
  }
  value
}

///|
/// Next writable slot for a stable left-to-right scatter. Reverse the
/// bucket order, never the records within an equal-key bucket.
fn bucket_starts(counts : FixedArray[Int32], descending : Bool) -> Unit {
  let mut start = 0
  for i in 0..<counts.length() {
    let k = if descending { counts.length() - 1 - i } else { i }
    let n = counts[k]
    counts[k] = start
    start += n
  }
}

///|
/// Stable sorts of integer columns share two index buffers. Items stay
/// untouched until we have validated every row and ordered every column.
priv struct Positions {
  mut order : FixedArray[Int32]
  mut spare : FixedArray[Int32]
  descending : Bool
}

///|
fn Positions::new(n : Int32, descending : Bool) -> Positions {
  {
    order: FixedArray::makei(n, i => i),
    spare: FixedArray::make(n, 0),
    descending,
  }
}

///|
/// For a short interval use one bucket per value. Otherwise each byte
/// pass takes 256 buckets, starting at the least significant byte.
/// All keys are nonnegative and bounded by 999,999,999.
fn Positions::by_value(
  self : Positions,
  values : FixedArray[Int32],
  low : Int32,
  high : Int32,
) -> Unit {
  let span = high - low
  if span == 0 {
    return
  }
  let dense = span / 2 < values.length() && span < 65536
  let counts = FixedArray::make(if dense { span + 1 } else { 256 }, 0)
  let mask = if dense { -1 } else { 255 }
  let mut shift = 0
  let mut rest = span
  while rest > 0 {
    if shift != 0 {
      counts.fill(0)
    }
    for value in values {
      counts[((value - low) >> shift) & mask] += 1
    }
    bucket_starts(counts, self.descending)
    for i in self.order {
      let key = ((values[i] - low) >> shift) & mask
      self.spare[counts[key]] = i
      counts[key] += 1
    }
    let tmp = self.order
    self.order = self.spare
    self.spare = tmp
    if dense {
      break
    }
    shift += 8
    rest = rest >> 8
  }
}

///|
/// Sparse numbers use at most four byte passes. When widths vary, first
/// scatter on width, the least important field. Equal values have the same
/// number of significant digits, so width is exactly the padding tiebreak.
fn radix_positions(
  names : Array[String],
  values : FixedArray[Int32],
  maximum : Int32,
  width_base : Int32,
  compare_width : Bool,
  descending : Bool,
) -> FixedArray[Int32] {
  let n = names.length()
  let positions = Positions::new(n, descending)
  if compare_width {
    let widths = FixedArray::make(10, 0)
    for name in names {
      widths[name.length() - width_base] += 1
    }
    bucket_starts(widths, descending)
    for i in 0..<n {
      let w = names[i].length() - width_base
      positions.order[widths[w]] = i
      widths[w] += 1
    }
  }
  positions.by_value(values, 0, maximum)
  positions.order
}

///|
/// Speculation never modifies the caller's array. A rare exception at
/// the last row must be just as safe as one at the first row.
fn numbered_copy(names : Array[String], descending : Bool) -> Array[String]? {
  let n = names.length()
  guard n >= 64 else { return None }
  let first = names[0]
  let mut second = 1
  while second < n && names[second] == first {
    second += 1
  }
  if second == n {
    return Some(names.copy())
  }
  guard number_slot(first, names[second]) is Some(slot) else { return None }
  // Reject common mixed-folder cases before allocating per-row storage.
  guard slot.read(names[second]) >= 0 &&
    slot.read(names[n / 2]) >= 0 &&
    slot.read(names[n - 1]) >= 0 else {
    return None
  }
  let values = FixedArray::make(n, 0)
  let mut low = 999999999
  let mut high = 0
  let mut padded = false
  let mut same_width = true
  let mut ordered = true
  let base = slot.prefix.length() + slot.suffix.length()
  for i in 0..<n {
    let name = names[i]
    let value = slot.read(name)
    guard value >= 0 else { return None }
    if ordered && i > 0 {
      let before = values[i - 1]
      let order = if before == value {
        names[i - 1].length().compare(name.length())
      } else {
        before.compare(value)
      }
      if (if descending { order < 0 } else { order > 0 }) {
        ordered = false
      }
    }
    values[i] = value
    low = low.min(value)
    high = high.max(value)
    if name.length() != first.length() {
      same_width = false
    }
    if name.length() - base > 1 && name[slot.prefix.length()] == '0' {
      padded = true
    }
  }
  if ordered {
    return Some(names.copy())
  }
  // A dense interval needs at most two buckets per input, regardless
  // of the first frame number. No allocation is sized by an arbitrary ID.
  let span = high - low
  if (same_width || !padded) && span / 2 < n {
    let counts = FixedArray::make(span + 1, 0)
    for value in values {
      counts[value - low] += 1
    }
    bucket_starts(counts, descending)
    let out = Array::make(n, first)
    for i in 0..<n {
      let key = values[i] - low
      out[counts[key]] = names[i]
      counts[key] += 1
    }
    return Some(out)
  }
  let order = radix_positions(
    names,
    values,
    high,
    base,
    padded && !same_width,
    descending,
  )
  Some(Array::makei(n, i => names[order[i]]))
}
