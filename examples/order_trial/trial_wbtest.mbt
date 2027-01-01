///|
test "selection follows the same photo and its label, not a screen position" {
  let names = [
    "cam1-10.jpg", "cam1-11.jpg", "cam10-1.jpg", "cam10-2.jpg", "cam2-10.jpg", "cam2-11.jpg",
  ]
  let labels = ["a", "b", "c", "d", "e", "f"]
  let selected = 4
  let order = row_order(names)
  assert_eq(order, [0, 1, 4, 5, 2, 3])
  assert_eq(order[2], selected)
  assert_eq(labels[order[2]], "e")
  assert_eq(names[selected], "cam2-10.jpg")
}

///|
test "different page numbers at and above the Int32 ceiling remain ordered" {
  let names = [
    "p2.jpg", "p10.jpg", "p2147483650.jpg", "p2147483649.jpg", "p2147483648.jpg",
    "p2147483647.jpg",
  ]
  assert_eq(row_order(names), [0, 1, 5, 4, 3, 2])
  assert_eq(row_order(names, descending=true), [2, 3, 4, 5, 1, 0])
}

///|
test "pagination cuts the full sorted result, never the incoming page" {
  let names = [
    "set1-img10.png", "set10-img1.png", "set10-img2.png", "set11-img1.png", "set2-img10.png",
    "set2-img11.png",
  ]
  let ordered = row_order(names)
  let first = ordered[:2].map(id => names[id])
  assert_eq(first, ["set1-img10.png", "set2-img10.png"])
  assert_eq(ordered[2:4].to_owned(), [5, 1])
  assert_eq(ordered[4:].to_owned(), [2, 3])
  assert_eq(row_order(names[:2].to_owned()), [0, 1])
}

///|
test "identical filenames keep distinct IDs in either direction" {
  let names = ["x10", "x2", "x10", "x2", "x2", "x10"]
  assert_eq(row_order(names), [1, 3, 4, 0, 2, 5])
  assert_eq(row_order(names, descending=true), [0, 2, 5, 1, 3, 4])
}

///|
test "leading zeros break ties only after later chunks" {
  assert_eq(row_order(["p2-b10.jpg", "p02-b1.jpg", "p2-b1.jpg"]), [2, 1, 0])
}

///|
test "empty lists and blank rows remain distinguishable" {
  assert_eq(row_order([]), [])
  assert_eq(row_order([""]), [0])
  assert_eq(row_order(["第10集", "", "第2集", ""]), [1, 3, 2, 0])
}

///|
test "a 5000-row list with repeated names preserves every record exactly once" {
  let ids = Array::makei(5000, i => i)
  let names = ids.map(i => "clip" + (i * 37 % 100).to_string())
  let order = row_order(names)
  // 73 is the inverse of 37 modulo 100. Each group has 50 members.
  assert_eq(order, ids.map(i => i / 50 * 73 % 100 + i % 50 * 100))
}
