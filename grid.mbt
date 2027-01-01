///|
const MaxAttachmentUnits : Int32 = 96

///|
/// A single UTF-16 unit often distinguishes all file types after a
/// shared dot. This projection only selects a candidate. Always verify
/// the whole spelling, including the length, before accepting the rank.
priv struct TailIndex {
  offset : Int32
  slots : FixedArray[Int32]
  keys : FixedArray[StringView]
}

///|
fn tail_index(ranks : Map[StringView, Int32]) -> TailIndex? {
  let keys : FixedArray[StringView] = FixedArray::make(ranks.length(), "")
  let mut width = MaxAttachmentUnits
  for tail, column in ranks {
    keys[column] = tail
    width = width.min(tail.length())
  }
  guard width > 0 else { return None }
  // A collision in the low seven bits disqualifies this offset. A
  // dictionary with no usable position keeps the ordinary map lookup.
  let slots = FixedArray::make(128, -1)
  for offset in 0..<width {
    let mut collision = false
    for column, tail in keys {
      let bucket = tail[offset].to_int() & 127
      if slots[bucket] != -1 {
        collision = true
        break
      }
      slots[bucket] = column
    }
    if !collision {
      return Some({ offset, slots, keys, })
    }
    for tail in keys {
      slots[tail[offset].to_int() & 127] = -1
    }
  }
  None
}

///|
fn tail_rank(
  ranks : Map[StringView, Int32],
  shortcut : TailIndex?,
  tail : StringView,
) -> Int32? {
  guard shortcut is Some(index) else { return ranks.get(tail) }
  guard tail.length() > index.offset else { return None }
  let column = index.slots[tail[index.offset].to_int() & 127]
  guard column >= 0 && index.keys[column] == tail else { return None }
  Some(column)
}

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
  for i in 0..<63 {
    // Consecutive rows catch interleaved attachments. Spaced probes
    // also work for exports batched by attachment type.
    // Start the spaced probes at one stride so row zero counts once.
    let row = if i < 32 { i } else { (i - 31) * (items.length() / 32) }
    let name = items[row]
    let { value: id, end, } = primary_number(prefix, name)
    guard id >= 0 && name.length() - end <= MaxAttachmentUnits else {
      return None
    }
    low = low.min(id)
    high = high.max(id)
    let tail = name[end:]
    if ranks.get(tail) is Some(count) {
      ranks[tail] = count + 1
    } else {
      guard names.length() < 32 else { return None }
      ranks[tail] = 1
      names.push(tail.to_owned())
    }
  }
  let n = items.length()
  let fits = (k : Int32) => k >= 5 && n % k == 0 && high - low < n / k
  // If the complete sample cannot fit, drop the least frequent
  // spellings together. Never pick a winner among equally supported
  // tails. This only proposes a width: the scatter validates every ID.
  let selected = if fits(names.length()) {
    names
  } else {
    let frequency = FixedArray::make(64, 0)
    for _, count in ranks {
      frequency[count] += 1
    }
    let mut width = names.length()
    let mut support = 1
    while !fits(width) {
      guard width >= 5 && support < frequency.length() else { return None }
      width -= frequency[support]
      support += 1
    }
    let kept = names.filter(tail => ranks[tail[:]] >= support)
    ranks.clear()
    kept
  }
  let rank = (left, right) => {
    if paths {
      compare_path(left, right, opts~)
    } else {
      compare(left, right, opts~)
    }
  }
  selected.sort_by(rank)
  for i, tail in selected {
    // Distinct spellings may tie after case folding or slash normalization.
    // A unique raw spelling is insufficient to justify reordering ties.
    guard i == 0 || rank(selected[i - 1], tail) != 0 else { return None }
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
/// Each extra copy or unsampled tail leaves one hole. Compact the ordered
/// cells to the left, recording the new positions of duplicate groups.
/// Then insert from the right so unread cells can never be overwritten.
fn restore_copies(
  out : Array[String],
  cut : Int32,
  copies : Array[(Int32, String)],
  limit : Int32,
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
  let mut end = limit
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
  limit : Int32,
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
  let mut end = limit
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
/// Missing spellings may still equal a sampled extension. Use the same
/// equality as sorting, so even earlier aliases retain their input order.
/// The call site caps misses. At most 32 bounded tails are compared here.
fn alias_column(
  tail : StringView,
  ranks : Map[StringView, Int32],
  paths : Bool,
  opts : Options,
) -> Int32? {
  guard paths || opts.ignore_case else { return None }
  if paths {
    let name = tail.to_owned()
    for key, column in ranks {
      if path_asc(name, key.to_owned(), opts) == 0 {
        return Some(column)
      }
    }
  } else {
    for key, column in ranks {
      if compare_asc(tail, key, opts) == 0 {
        return Some(column)
      }
    }
  }
  None
}

///|
/// Locate the end of the prefix that can stay before the next insertion.
/// The unread part is sorted and the high endpoint is exclusive.
fn insertion_end(
  out : Array[String],
  limit : Int32,
  value : String,
  rank : (String, String) -> Int32,
) -> Int32 {
  for low = 0, high = limit; low < high; {
    let mid = low + (high - low) / 2
    if rank(out[mid], value) <= 0 {
      continue mid + 1, high
    } else {
      continue low, mid
    }
  } nobreak {
    low
  }
}

///|
/// Only cells strictly to the right are overwritten, even on overlap.
fn shift_suffix(
  out : Array[String],
  start : Int32,
  stop : Int32,
  gap : Int32,
) -> Unit {
  for step = 0; step < stop - start; step = step + 1 {
    let i = stop - 1 - step
    out[i + gap] = out[i]
  }
}

///|
/// Sorted regular rows occupy the prefix. No rare value ties a regular
/// one, and stable sorting retains ties within the rare group. Each
/// regular row moves at most once, even if many new tails interleave.
fn merge_tails(
  out : Array[String],
  rare : Array[String],
  paths : Bool,
  opts : Options,
) -> Unit {
  let rank = (left, right) => {
    if paths {
      compare_path(left, right, opts~)
    } else {
      compare(left, right, opts~)
    }
  }
  rare.mut_view().stable_sort_by(rank)
  let mut stop = out.length() - rare.length()
  for j = rare.length() - 1; j >= 0; j = j - 1 {
    let start = insertion_end(out, stop, rare[j], rank)
    shift_suffix(out, start, stop, j + 1)
    out[start + j] = rare[j]
    stop = start
  }
}

///|
/// Revisit only a short, fully validated prefix. There have been no
/// raw lookup misses, so every index here has an exact column. Replaying
/// from input preserves the original slot for every individual row.
fn seed_cells(
  items : Array[String],
  prefix : StringView,
  ranks : Map[StringView, Int32],
  descending : Bool,
  stop : Int32,
  cells : FixedArray[Int32],
  counts : FixedArray[Int32],
) -> Unit {
  let columns = ranks.length()
  let rows = items.length() / columns
  for i in 0..<stop {
    let { value: id, end, } = primary_number(prefix, items[i])
    let column = ranks[items[i][end:]]
    let cell = grid_row(id, rows, descending) * columns + column
    cells[i] = cell
    counts[cell] += 1
  }
}

///|
/// Replace widths by starting positions in a half-open range. Process
/// the two sides of the rotation consecutively, without rotating names.
fn cell_starts(
  counts : FixedArray[Int32],
  first : Int32,
  limit : Int32,
  base : Int32,
) -> Int32 {
  for cell = first, next = base; cell < limit; {
    let width = counts[cell]
    counts[cell] = next
    continue cell + 1, next + width
  } nobreak {
    next
  }
}

///|
/// Each bucket owns a disjoint interval. Claim the next free position
/// while walking the input forward, including aliases and duplicates.
fn next_position(cursors : FixedArray[Int32], cell : Int32) -> Int32 {
  let index = cursors[cell]
  cursors[cell] = index + 1
  index
}

///|
fn place_cells(
  out : Array[String],
  cut : Int32,
  source : Array[String],
  cells : FixedArray[Int32],
  counts : FixedArray[Int32],
) -> Unit {
  let boundary = cell_starts(counts, cut, out.length(), 0)
  let _ = cell_starts(counts, 0, cut, boundary)
  for i, cell in cells {
    if cell >= 0 {
      out[next_position(counts, cell)] = source[i]
    }
  }
}

///|
/// The stop position belongs to the next ID. Never search past it.
fn first_vacancy(out : Array[String], start : Int32, stop : Int32) -> Int32 {
  for slot = start; slot < stop; slot = slot + 1 {
    if out[slot].is_empty() {
      break slot
    }
  } nobreak {
    stop
  }
}

///|
/// Only an originally empty slot can appear in the placement log.
fn rollback_tails(
  out : Array[String],
  placed : FixedArray[Int32],
  count : Int32,
) -> Unit {
  for j = 0; j < count; j = j + 1 {
    out[placed[j]] = ""
  }
}

///|
/// Each withheld name belongs to exactly one ID. Fill the first vacancy
/// in that block, keeping even slash/case ties in source order. No withheld
/// tail can tie a sampled column. Do not reorder a block until all names
/// fit: a later overflow must leave the sparse merge's input unchanged.
fn fill_attachment_rows(
  out : Array[String],
  rare : Array[String],
  prefix : StringView,
  columns : Int32,
  paths : Bool,
  opts : Options,
) -> Bool {
  let rows = out.length() / columns
  let placed = FixedArray::make(rare.length(), 0)
  let ready = []
  for i, name in rare {
    let { value: id, end, } = primary_number(prefix, name)
    let base = grid_row(id, rows, opts.descending) * columns
    let stop = base + columns
    let slot = first_vacancy(out, base, stop)
    if slot == stop {
      rollback_tails(out, placed, i)
      return false
    }
    placed[i] = slot
    out[slot] = name
    if first_vacancy(out, slot + 1, stop) == stop {
      ready.push((base, end))
    }
  }
  // Without regular duplicates there were exactly rare.length() holes.
  // Every touched block is now full and appears in ready exactly once.
  for (base, offset) in ready {
    sort_tail_block(out, base, base + columns, offset, paths, opts)
  }
  true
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
  let shortcut = tail_index(ranks)
  let copies = []
  let rare = []
  let extras : Map[StringView, Bool] = Map([])
  let limit = n / 64
  let mut misses = 0
  let mut recurring = false
  let budget = exception_limit(n)
  let mut spill : FixedArray[Int32] = []
  let mut counts : FixedArray[Int32] = []
  let mut low = 999999999
  let mut high = 0
  let mut fixed = true
  let mut padded = false
  let start = prefix.length()
  let initial_end = primary_number(prefix, items[0]).end
  for row, name in items {
    let { value: id, end, } = primary_number(prefix, name)
    guard id >= 0 && name.length() - end <= MaxAttachmentUnits else {
      return None
    }
    low = low.min(id)
    high = high.max(id)
    guard high - low < rows else { return None }
    // Either fixed widths or all unpadded: equal IDs then have identical
    // spelling. Other cases keep the comparator's per-component zero rules.
    fixed = fixed && end == initial_end
    padded = padded || (end - start > 1 && name[start] == '0')
    guard fixed || !padded else { return None }
    let column = match tail_rank(ranks, shortcut, name[end:]) {
      Some(column) => column
      None => {
        // Cache only proven non-aliases, up to the sampled width. Alias
        // probes and uncached spellings still consume the original budget.
        let tail = name[end:]
        if extras.contains(tail) {
          recurring = true
          rare.push(name)
          continue
        }
        guard misses < limit else { return None }
        misses += 1
        guard alias_column(tail, ranks, paths, opts) is Some(equivalent) else {
          if extras.length() < columns {
            extras[tail] = true
          }
          rare.push(name)
          continue
        }
        equivalent
      }
    }
    let index = grid_row(id, rows, opts.descending) * columns + column
    if counts.length() != 0 {
      counts[index] += 1
      spill[row] = index
    } else if out[index].is_empty() {
      out[index] = name
    } else if copies.length() < budget {
      // Within a span shorter than rows, equal residues imply equal IDs.
      // Width validation and alias resolution imply equal comparison keys.
      copies.push((index, name))
    } else if row < n / 4 && misses == 0 {
      // An early overflow leaves at least three quarters of the work
      // ahead. Bound the re-read and use sequential source access.
      // A later switch keeps the smaller, offset-based chain.
      spill = FixedArray::make(n, -1)
      counts = FixedArray::make(n, 0)
      seed_cells(items, prefix, ranks, opts.descending, row, spill, counts)
      counts[index] += 1
      spill[row] = index
    } else {
      if spill.length() == 0 {
        spill = start_spill(n, row, copies)
      }
      spill[row - (n - spill.length())] = index
    }
  }
  // Start at the extreme ID for this direction. The count scan visits
  // both blocks in order. The other strategies rotate the slots first.
  let first = if opts.descending { high } else { low }
  let cut = grid_row(first, rows, opts.descending) * columns
  if recurring &&
    copies.is_empty() &&
    fill_attachment_rows(out, rare, prefix, columns, paths, opts) {
    finish_grid(out, cut, copies)
    return Some(out)
  }
  // An uneven delivery cannot always be repaired one ID at a time.
  // Bound the global merge independently of the spelling cache.
  guard rare.length() <= limit else { return None }
  if counts.length() != 0 {
    place_cells(out, cut, items, spill, counts)
  } else if spill.length() == 0 {
    finish_grid(out, cut, copies, reserved=rare.length())
  } else {
    finish_grid(
      out,
      cut,
      copies,
      overflow=(items, spill),
      reserved=rare.length(),
    )
  }
  if !rare.is_empty() {
    merge_tails(out, rare, paths, opts)
  }
  Some(out)
}

///|
fn finish_grid(
  out : Array[String],
  cut : Int32,
  copies : Array[(Int32, String)],
  overflow? : (Array[String], FixedArray[Int32]),
  reserved~ : Int32 = 0,
) -> Unit {
  let n = out.length()
  if cut != 0 {
    grid_reverse(out, 0, cut)
    grid_reverse(out, cut, n)
    grid_reverse(out, 0, n)
  }
  if overflow is Some((source, spill)) {
    restore_spill(out, cut, copies, source, spill, n - reserved)
  } else if !copies.is_empty() || reserved > 0 {
    restore_copies(out, cut, copies, n - reserved)
  }
}
