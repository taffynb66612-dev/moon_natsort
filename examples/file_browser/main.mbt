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
fn stems() -> Array[Item] {
  [
    { id: 1, name: "deep10.rs", folder: false, },
    { id: 2, name: "deep2.rs", folder: false, },
    { id: 3, name: "deep.rs", folder: false, },
  ]
}

///|
fn main {
  let entries = sample()
  print_list("A-Z       ", display(entries, Alphabetical))
  print_list("Natural   ", display(entries, Natural))
  print_list("Reverse   ", display(entries, Natural, descending=true))
  let files = stems()
  print_list("Whole     ", display(files, Natural))
  print_list("Stem      ", display(files, StemFirst))
}
