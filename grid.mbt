///|
/// In a complete delivery each numbered shot has exactly one file per
/// attachment. Sample only to propose the vocabulary. The scatter checks
/// every key and bounds the ID span before returning any result.
fn attachment_ranks(
  items : Array[String],
  prefix : StringView,
  paths : Bool,
  opts : Options,
) -> Map[StringView, Int32]? {
  let names : Array[String] = []
  let ranks : Map[StringView, Int32] = Map([])
  let mut low = 999999999
  let mut high = 0
  for i in 0..<64 {
    // Consecutive rows catch interleaved attachments. Spaced probes
    // also work for exports batched by attachment type.
    let row = if i < 32 { i } else { (i - 32) * (items.length() / 32) }
    let name = items[row]
    let (id, end) = primary_number(prefix, name)
    guard id >= 0 && name.length() - end <= 96 else { return None }
    low = low.min(id)
    high = high.max(id)
    let tail = name[end:]
    if !ranks.contains(tail) {
      guard names.length() < 32 else { return None }
      ranks[tail] = 0
      names.push(tail.to_owned())
    }
  }
  let k = names.length()
  guard k >= 5 && items.length() % k == 0 && high - low < items.length() / k else {
    return None
  }
  let rank = (left, right) => {
    if paths {
      compare_path(left, right, opts~)
    } else {
      compare(left, right, opts~)
    }
  }
  names.sort_by(rank)
  for i, tail in names {
    // Distinct spellings may tie after case folding or slash normalization.
    // A unique raw spelling is insufficient to justify reordering ties.
    guard i == 0 || rank(names[i - 1], tail) != 0 else { return None }
    ranks[tail[:]] = i
  }
  Some(ranks)
}

///|
/// For any consecutive interval of height IDs, remainders visit every row
/// exactly once. The smallest ID may occur anywhere in the input.
fn grid_row(id : Int32, height : Int32, descending : Bool) -> Int32 {
  let row = id % height
  if descending {
    height - 1 - row
  } else {
    row
  }
}

///|
fn grid_reverse(items : Array[String], start : Int32, end : Int32) -> Unit {
  for i = start, j = end - 1; i < j; i = i + 1, j = j - 1 {
    items.swap(i, j)
  }
}

///|
/// The extra copies still refer to the pre-rotation slots. In the second
/// branch pos < cut keeps the sum strictly below total, even for Int32.
fn rotated_slot(total : Int32, cut : Int32, pos : Int32) -> Int32 {
  if pos >= cut {
    pos - cut
  } else {
    total - cut + pos
  }
}

///|
/// There is exactly one empty cell per extra copy. Compact the ordered
/// cells to the left, recording the new positions of duplicate groups.
/// Then insert from the right so unread cells can never be overwritten.
fn restore_copies(
  out : Array[String],
  cut : Int32,
  copies : Array[(Int32, String)],
) -> Unit {
  let n = out.length()
  for i, pair in copies {
    copies[i] = (rotated_slot(n, cut, pair.0), pair.1)
  }
  copies.mut_view().stable_sort_by((a, b) => a.0.compare(b.0))
  let mut next = 0
  let mut used = 0
  for i in 0..<n {
    if out[i].is_empty() {
      continue
    }
    while next < copies.length() && copies[next].0 == i {
      copies[next] = (used, copies[next].1)
      next += 1
    }
    if used != i {
      out[used] = out[i]
    }
    used += 1
  }
  let mut end = n
  for i = copies.length() - 1; i >= 0; i = i - 1 {
    let (base, name) = copies[i]
    while used > base + 1 {
      used -= 1
      end -= 1
      out[end] = out[used]
    }
    end -= 1
    out[end] = name
  }
}

///|
/// At the first overflow the first k nodes describe the small table.
/// Later node j describes source[offset + j]. A first occurrence leaves
/// a -1, keeping that map direct even when collisions are far apart.
fn start_spill(
  n : Int32,
  at : Int32,
  copies : Array[(Int32, String)],
) -> FixedArray[Int32] {
  let offset = at - copies.length()
  let slots = FixedArray::make(n - offset, -1)
  for i, pair in copies {
    slots[i] = pair.0
  }
  slots
}

///|
/// Reuse each recorded slot for its predecessor in the same cell. The
/// previous head always has a smaller node number, so chains terminate.
fn link_copies(
  slots : FixedArray[Int32],
  n : Int32,
  cut : Int32,
) -> FixedArray[Int32] {
  let heads = FixedArray::make(n, -1)
  for node = 0; node < slots.length(); node = node + 1 {
    let slot = slots[node]
    if slot >= 0 {
      let cell = rotated_slot(n, cut, slot)
      slots[node] = heads[cell]
      heads[cell] = node
    }
  }
  heads
}

///|
/// Move each head alongside the first occurrence when closing the holes.
/// Read each chain newest first and write right to left. The two reversals
/// preserve input order even for distinct references with equal contents.
fn restore_spill(
  out : Array[String],
  cut : Int32,
  copies : Array[(Int32, String)],
  source : Array[String],
  links : FixedArray[Int32],
) -> Unit {
  let n = out.length()
  let offset = n - links.length()
  let heads = link_copies(links, n, cut)
  let mut used = 0
  for i in 0..<n {
    if !out[i].is_empty() {
      if used != i {
        out[used] = out[i]
        heads[used] = heads[i]
      }
      used += 1
    }
  }
  let mut end = n
  for i = used - 1; i >= 0 && end > i + 1; i = i - 1 {
    let mut node = heads[i]
    while node >= 0 {
      end -= 1
      out[end] = if node < copies.length() {
        copies[node].1
      } else {
        source[offset + node]
      }
      node = links[node]
    }
    // end - (i + 1) is the count of copies in still earlier groups.
    end -= 1
    out[end] = out[i]
  }
}

///|
/// The output never aliases the caller. On any rejected row the existing
/// partition strategy can restart from the untouched input.
fn grid_copy(
  items : Array[String],
  prefix : StringView,
  paths : Bool,
  opts : Options,
) -> Array[String]? {
  let n = items.length()
  guard n >= 4096 && attachment_ranks(items, prefix, paths, opts) is Some(ranks) else {
    return None
  }
  let columns = ranks.length()
  let rows = n / columns
  // Every accepted name contains an ASCII digit. The empty sentinel
  // cannot be a legitimate file, so no occupancy bitmap is needed.
  let out = Array::make(n, "")
  let copies = []
  let budget = exception_limit(n)
  let mut spill : FixedArray[Int32] = []
  let mut low = 999999999
  let mut high = 0
  let mut fixed = true
  let mut padded = false
  let start = prefix.length()
  let (_, initial_end) = primary_number(prefix, items[0])
  for row, name in items {
    let (id, end) = primary_number(prefix, name)
    guard id >= 0 && name.length() - end <= 96 else { return None }
    low = low.min(id)
    high = high.max(id)
    guard high - low < rows else { return None }
    // Either fixed widths or all unpadded: equal IDs then have identical
    // spelling. Other cases keep the comparator's per-component zero rules.
    fixed = fixed && end == initial_end
    padded = padded || (end - start > 1 && name[start] == '0')
    guard fixed || !padded else { return None }
    guard ranks.get(name[end:]) is Some(column) else { return None }
    let index = grid_row(id, rows, opts.descending) * columns + column
    if out[index].is_empty() {
      out[index] = name
    } else if copies.length() < budget {
      // Within a span shorter than rows, equal residues imply equal IDs.
      // Same column and validated widths then imply identical spelling.
      copies.push((index, name))
    } else {
      if spill.length() == 0 {
        spill = start_spill(n, row, copies)
      }
      spill[row - (n - spill.length())] = index
    }
  }
  // Unwrap the occupied cells in cyclic order starting at the first
  // ID for this direction. Three reversals exchange the two intact blocks.
  let first = if opts.descending { high } else { low }
  let cut = grid_row(first, rows, opts.descending) * columns
  if spill.length() == 0 {
    finish_grid(out, cut, copies)
  } else {
    finish_grid(out, cut, copies, overflow=(items, spill))
  }
  Some(out)
}

///|
fn finish_grid(
  out : Array[String],
  cut : Int32,
  copies : Array[(Int32, String)],
  overflow? : (Array[String], FixedArray[Int32]),
) -> Unit {
  let n = out.length()
  if cut != 0 {
    grid_reverse(out, 0, cut)
    grid_reverse(out, cut, n)
    grid_reverse(out, 0, n)
  }
  if overflow is Some((source, spill)) {
    restore_spill(out, cut, copies, source, spill)
  } else if !copies.is_empty() {
    restore_copies(out, cut, copies)
  }
}
