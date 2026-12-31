///|
/// Sparse sidecars should not force a comparison sort of every frame.
/// Probe three pairs spread through the list. Only a matching majority
/// justifies a full scan. A poor sample can only miss an optimization.
fn common_layout(items : Array[String]) -> Array[StringView]? {
  let n = items.length()
  let step = n / 8
  let probes = [
    0,
    step,
    step * 2,
    step * 3,
    n / 2,
    n - 1 - step * 3,
    n - 1 - step * 2,
    n - 1 - step,
    n - 1,
  ]
  for i in 0..<3 {
    let first = items[probes[i * 3 + 1]]
    let other = items[probes[i * 3 + 2]]
    // A long, fixed path may itself contain more than six numbers.
    let layout = match field_literals(first, minimum=1) {
      Some(parts) => parts
      None => {
        guard number_slot(first, other) is Some(slot) else { continue }
        [slot.prefix, slot.suffix]
      }
    }
    let mut matched = 0
    for index in probes {
      if read_fields(layout, items[index], [], 0) {
        matched += 1
      }
    }
    if matched >= 6 {
      return Some(layout)
    }
  }
  None
}

///|
/// Merge in O(n + k log n) index operations, using the full comparator
/// only at binary search pivots. A case variant or alternate separator may
/// be equal to a regular row. Resolve such ties by original index, even
/// when descending. Never reverse a group or infer order from spelling.
fn insert_exceptions(
  items : Array[String],
  regular : Array[Int32],
  order : FixedArray[Int32],
  exceptions : Array[Int32],
  paths : Bool,
  opts : Options,
) -> Array[String] {
  let rank = (left, right) => {
    let a = items[left]
    let b = items[right]
    let by_name = if paths {
      compare_path(a, b, opts~)
    } else {
      compare(a, b, opts~)
    }
    if by_name == 0 {
      left.compare(right)
    } else {
      by_name
    }
  }
  exceptions.sort_by(rank)
  let output = Array(capacity=items.length())
  let mut next = 0
  for index in exceptions {
    let mut low = next
    let mut high = order.length()
    while low < high {
      let mid = low + (high - low) / 2
      if rank(regular[order[mid]], index) < 0 {
        low = mid + 1
      } else {
        high = mid
      }
    }
    while next < low {
      output.push(items[regular[order[next]]])
      next += 1
    }
    output.push(items[index])
  }
  while next < order.length() {
    output.push(items[regular[order[next]]])
    next += 1
  }
  output
}

///|
/// Classify exactly, then build columns only for complete matches.
/// An incompatible layout, excessive exceptions or any validation failure
/// returns control to the stable general comparator without mutating input.
fn exception_copy(
  items : Array[String],
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  let n = items.length()
  guard n >= 512 && common_layout(items) is Some(parts) else { return None }
  let budget = (n / 64).min(64)
  let regular = []
  let exceptions = []
  for i in 0..<n {
    if read_fields(parts, items[i], [], 0) {
      regular.push(i)
    } else {
      guard exceptions.length() < budget else { return None }
      exceptions.push(i)
    }
  }
  guard !exceptions.is_empty() else { return None }
  guard column_order(
      regular.length(),
      parts,
      i => items[regular[i]],
      opts.descending,
      paths,
    )
    is Some(order) else {
    return None
  }
  Some(insert_exceptions(items, regular, order, exceptions, paths, opts))
}

///|
fn adaptive_copy(
  items : Array[String],
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  match batch_copy(items, opts.descending, paths) {
    Some(ordered) => Some(ordered)
    None => exception_copy(items, paths, opts)
  }
}
