///|
/// Match both kinds of separator independently of the host OS.
fn is_separator(unit : UInt16) -> Bool {
  unit == '/' || unit == '\\'
}

///|
fn basename_view(path : String) -> StringView {
  let mut i = path.length()
  while i > 0 && !is_separator(path[i - 1]) {
    i -= 1
  }
  path[i:]
}

///|
fn segment_end(path : String, start : Int32) -> Int32 {
  let mut i = start
  while i < path.length() && !is_separator(path[i]) {
    i += 1
  }
  i
}

///|
/// Each component is an independent natural key, including its padding.
/// An empty final segment after a separator still participates.
fn path_asc(a : String, b : String, opts : Options) -> Int32 {
  for i = 0, j = 0 {
    let x = segment_end(a, i)
    let y = segment_end(b, j)
    let order = compare_asc(a[i:x], b[j:y], opts)
    if order != 0 {
      return order
    }
    if x == a.length() {
      return if y == b.length() { 0 } else { -1 }
    }
    if y == b.length() {
      return 1
    }
    continue x + 1, y + 1
  }
}

///|
/// Compare paths by natural component order, or just the final component
/// with basename=true. Slashes and backslashes are equivalent. Empty
/// components are significant. No filesystem access or dot resolution.
pub fn compare_path(
  a : String,
  b : String,
  basename~ : Bool = false,
  opts~ : Options = Options::default(),
) -> Int32 {
  let result = if basename {
    compare_asc(basename_view(a), basename_view(b), opts)
  } else {
    path_asc(a, b, opts)
  }
  if opts.descending {
    -result
  } else {
    result
  }
}

///|
/// Return a stable sorted copy of paths, retaining original spellings.
/// With basename=true, equal file names keep their original input order.
pub fn sorted_paths(
  items : Array[String],
  basename~ : Bool = false,
  opts~ : Options = Options::default(),
) -> Array[String] {
  // Identical text on both sides of one entire digit run fixes every
  // separator and every other component. Basename mode may ignore the
  // only varying component, so it must keep its own comparator.
  if !basename && numbered_copy(items, opts.descending) is Some(fast) {
    return fast
  }
  let result = items.copy()
  result
  .mut_view()
  .stable_sort_by((a, b) => compare_path(a, b, basename~, opts~))
  result
}

///|
/// Sort paths stably in place with the same component and tie rules as
/// `sorted_paths`. Temporary sorting storage is linear in the row count.
pub fn sort_paths_in_place(
  items : Array[String],
  basename~ : Bool = false,
  opts~ : Options = Options::default(),
) -> Unit {
  if !basename && numbered_copy(items, opts.descending) is Some(fast) {
    fast.blit_to(items)
    return
  }
  items
  .mut_view()
  .stable_sort_by((a, b) => compare_path(a, b, basename~, opts~))
}
