///|
/// Exhaust every subset on each side. The direct oracle enumerates
/// literal prefixes, without a binary search or propagation step.
test "folders: all 65536 pairs of short lists give exact prefix coverage" {
  let names = ["", "a", "a/", "a/b", "a/b/t", "a/c", "aa", "b/long"]
  for left in 0..<256 {
    let rows = []
    for i, name in names {
      if (left & (1 << i)) != 0 {
        rows.push((name, i + 1))
      }
    }
    let adjacent = FixedArray::make(rows.length(), 0)
    for i in 1..<rows.length() {
      adjacent[i] = folder_lcp(rows[i - 1].0, rows[i].0)
    }
    for right in 0..<256 {
      let received = []
      for i, name in names {
        if (right & (1 << i)) != 0 {
          received.push(name)
        }
      }
      let cover = folder_coverage(rows, adjacent, received, false, false)
      for i, row in rows {
        let key = row.0
        let mut best = 0
        for other in received {
          for j = best + 1; j <= key.length() && j <= other.length(); j = j + 1 {
            if key[:j] != other[:j] {
              break
            }
            best = j
          }
        }
        assert_eq(cover[i], best)
      }
    }
  }
}

///|
test "folders: an exact hit with duplicates covers the entire run" {
  let rows = [
    ("a", 1),
    ("a/b", 2),
    ("a/b", 3),
    ("a/b", 4),
    ("a/b/c", 5),
    ("ab", 6),
  ]
  let adjacent : FixedArray[Int32] = [0, 1, 3, 3, 3, 1]
  let got = folder_coverage(rows, adjacent, ["A\\b"], true, true)
  for i, want in [1, 3, 3, 3, 3, 1] {
    assert_eq(got[i], want)
  }
}
