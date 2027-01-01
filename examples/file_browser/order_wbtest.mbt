///|
fn ids(items : Array[Item]) -> Array[Int32] {
  items.map(item => item.id)
}

///|
test "name order is opt-in and does not mutate the source" {
  let items = sample()
  assert_eq(ids(display(items, Alphabetical)), [2, 4, 5, 1, 3])
  assert_eq(ids(display(items, Natural)), [4, 2, 5, 3, 1])
  assert_eq(ids(items), [1, 2, 3, 4, 5])
}

///|
test "reverse changes names but not the folder partition" {
  assert_eq(ids(display(sample(), Natural, descending=true)), [2, 4, 1, 3, 5])
}

///|
test "identical names retain selection identity in both directions" {
  let items : Array[Item] = [
    { id: 3, name: "cut2", folder: false, },
    { id: 9, name: "cut2", folder: true, },
    { id: 1, name: "cut2", folder: false, },
  ]
  for descending in [true, false] {
    assert_eq(ids(display(items, Natural, descending~)), [9, 3, 1])
  }
}

///|
test "a case tie has a deterministic secondary order" {
  let items : Array[Item] = [
    { id: 1, name: "a2", folder: false, },
    { id: 2, name: "A10", folder: false, },
    { id: 3, name: "A2", folder: false, },
  ]
  assert_eq(ids(display(items, Natural)), [3, 1, 2])
  assert_eq(ids(display(items, Natural, descending=true)), [2, 1, 3])
}

///|
test "padding breaks a tie only after comparing the remaining fields" {
  assert_true(compare_names("镜头2", "镜头02", Natural) < 0)
  assert_true(compare_names("镜头02-2", "镜头2-10", Natural) < 0)
}

///|
test "long decimal suffixes need no machine integer" {
  assert_true(
    compare_names(
      "cut9999999999999999999999999",
      "cut10000000000000000000000000",
      Natural,
    ) <
    0,
  )
  assert_eq(ids(display([], Natural)), [])
}
