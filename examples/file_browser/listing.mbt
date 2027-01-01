///|
/// Preserve the original row, including metadata not used for sorting.
priv struct Item {
  id : Int32
  name : String
  folder : Bool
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
      compare_names(b.name, a.name, order, folder=a.folder)
    } else {
      compare_names(a.name, b.name, order, folder=a.folder)
    }
  })
  result
}
