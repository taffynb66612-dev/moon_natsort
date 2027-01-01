///|
/// Preserve the original row, including metadata not used for sorting.
struct Item {
  id : Int32
  name : String
  folder : Bool
}

///|
enum NameOrder {
  Alphabetical
  Natural
}

///|
/// A file browser may want a deterministic display order even when
/// ASCII case folding makes two different names compare equal.
fn compare_names(left : String, right : String, order : NameOrder) -> Int32 {
  let primary = match order {
    Alphabetical => left.compare_ignore_ascii_case(right)
    Natural =>
      @nat.compare(left, right, opts=@nat.Options::new(ignore_case=true))
  }
  if primary == 0 {
    left.lexical_compare(right)
  } else {
    primary
  }
}

///|
/// Reverse names within each group. Reversing the entire array would also
/// move folders to the bottom and reverse the input order of exact ties.
fn display(
  entries : Array[Item],
  order : NameOrder,
  descending~ : Bool = false,
) -> Array[Item] {
  let result = entries.copy()
  result
  .mut_view()
  .stable_sort_by((a, b) => {
    if a.folder != b.folder {
      if a.folder {
        -1
      } else {
        1
      }
    } else if descending {
      compare_names(b.name, a.name, order)
    } else {
      compare_names(a.name, b.name, order)
    }
  })
  result
}

///|
fn sample() -> Array[Item] {
  [
    { id: 1, name: "clip10.mp4", folder: false, },
    { id: 2, name: "ep10", folder: true, },
    { id: 3, name: "clip2.mp4", folder: false, },
    { id: 4, name: "ep2", folder: true, },
    { id: 5, name: "clip1.mp4", folder: false, },
  ]
}

///|
fn print_list(label : String, rows : Array[Item]) -> Unit {
  // Keep the selected row marked when a sort changes its position.
  let names = rows.map(row => {
    let mark = if row.id == 3 { "*" } else { "" }
    mark + row.name + (if row.folder { "/" } else { "" })
  })
  println(label + names.join("  "))
}

///|
fn main {
  let entries = sample()
  print_list("A-Z       ", display(entries, Alphabetical))
  print_list("Natural   ", display(entries, Natural))
  print_list("Reverse   ", display(entries, Natural, descending=true))
}
