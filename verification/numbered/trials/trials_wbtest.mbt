///|
test "trial order balances every position and every ordered pair" {
  let methods = ["previous", "cached", "shared", "adaptive"]
  for i in 0..<4 {
    let row = []
    let column = []
    for j in 0..<4 {
      row.push(method_at(i + 2, j))
      column.push(method_at(j + 2, i))
      assert_eq(method_at(i + 2, j), method_at(i + 6, j))
    }
    for strategy in methods {
      assert_true(row.contains(strategy))
      assert_true(column.contains(strategy))
    }
  }
  for a in methods {
    for b in methods {
      let mut count = 0
      for round in 2..<6 {
        for slot in 0..<3 {
          if method_at(round, slot) == a && method_at(round, slot + 1) == b {
            count += 1
          }
        }
      }
      assert_eq(count, if a == b { 0 } else { 1 })
    }
  }
}

///|
test "a trial keeps its input separate from its independent reference" {
  let (input, expected) = corpus(1000, "exception")
  assert_eq(input[998], "z-end")
  assert_eq(expected[999], "z-end")
  assert_eq(expected[100], "dir1/file0.txt")
  let batch = Batch::new(input, expected)
  let before = batch.lines()
  for i in 0..<4 {
    // Correctness is checked by the trial. Do not impose any time threshold.
    ignore(batch.time_ms(method_at(0, i)))
  }
  assert_eq(batch.lines(), before)
  assert_eq(batch.lines(reference=true), expected.join("\n"))
}

///|
test "fixed public frame ranges use their own padding and starting numbers" {
  let (a, b) = corpus(18192, "cosmos-ordered")
  assert_eq(a, b)
  assert_true(a[0].has_suffix("_00000.exr"))
  assert_true(a[18191].has_suffix("_18191.exr"))
  let (c, d) = corpus(21312, "sintel")
  assert_true(c[0].has_suffix("/00000038.tif"))
  assert_true(d[0].has_suffix("/00000001.tif"))
  assert_true(d[21311].has_suffix("/00021312.tif"))
}
