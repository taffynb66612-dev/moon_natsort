///|
test "shared-prefix projection runs once in input order, including fallback" {
  for
    input in [
      [],
      ["solo"],
      ["a", "z", "b", "c"],
      ["A2", "M7", "Z4", "1", "F2"],
      ["x12f2", "x12f10", "x12f1", "x12f2", "other"],
      Array::make(8, "same42"),
    ] {
    let ids = Array::makei(input.length(), i => i)
    let before = ids.copy()
    let calls = []
    let got = @moon_natsort.sorted_by_key_with_shared_prefix(ids, i => {
      calls.push(i)
      input[i]
    })
    assert_eq(calls, before)
    assert_eq(got, @moon_natsort.sorted_by_key(before, i => input[i]))
    got.push(99)
    assert_eq(ids, before)
  }
}

///|
test "trimming f1 would invert f19 and f100" {
  let files = ["f100", "f19", "f11", "f101", "f15"]
  assert_eq(@moon_natsort.sorted_by_key_with_shared_prefix(files, s => s), [
    "f11", "f15", "f19", "f100", "f101",
  ])
}

///|
test "shared keys preserve suffix priority, zero ties and exact key endings" {
  let files = ["p02/s002", "p02/s2b", "p02/s2a", "p02/s02", "p02/", "p02/s2"]
  assert_eq(@moon_natsort.sorted_by_key_with_shared_prefix(files, s => s), [
    "p02/", "p02/s2", "p02/s02", "p02/s002", "p02/s2a", "p02/s2b",
  ])
}

///|
test "case-folded mixed pairs keep input order even when reversed" {
  let input = ["x19B", "X19a", "x19a", "x19A", "x19c"]
  let opts = @moon_natsort.Options::new(ignore_case=true, descending=true)
  assert_eq(
    @moon_natsort.sorted_by_key_with_shared_prefix(input, s => s, opts~),
    ["x19c", "x19B", "X19a", "x19a", "x19A"],
  )
}

///|
test "shorter keys and runs longer than the proposed prefix stay intact" {
  // A sample dominated by x19aN suggests x19a, but too few rows match.
  let input = [
    "x19a2", "x19z", "x19a1", "x190b", "x19a3", "x19d", "x19e", "x19", "x19f", "x19a4",
  ]
  let expected = [
    "x19", "x19a1", "x19a2", "x19a3", "x19a4", "x19d", "x19e", "x19f", "x19z", "x190b",
  ]
  assert_eq(
    @moon_natsort.sorted_by_key_with_shared_prefix(input, s => s),
    expected,
  )
  // Put x19d into the sample. Now exactly eight rows can skip x19.
  // Cutting x190b would make "0b" sort before the letters.
  input[2] = "x19d"
  input[5] = "x19a1"
  assert_eq(
    @moon_natsort.sorted_by_key_with_shared_prefix(input, s => s),
    expected,
  )
}

///|
test "supplementary characters and thousands of digits survive the cut" {
  let head = "目录" + "9".repeat(4096) + "资源2"
  let input = ["😁2", "😀02", "😀10", "😀2", "😀1"].map(s => head + s)
  assert_eq(
    @moon_natsort.sorted_by_key_with_shared_prefix(input, s => s),
    ["😀1", "😀2", "😀02", "😀10", "😁2"].map(s => head + s),
  )
}

///|
test "whole-key sorting never normalizes slash direction or resolves paths" {
  let input = ["r5\\file1", "r5/file10", "r5/file2", "r5/file1", "r5/file02"]
  assert_eq(@moon_natsort.sorted_by_key_with_shared_prefix(input, s => s), [
    "r5/file1", "r5/file2", "r5/file02", "r5/file10", "r5\\file1",
  ])
}

///|
test "prefix sorting matches direct sorting across 51840 small inputs" {
  let parts = [
    "", "F", "f19", "f100", "a", "A", "001", "1", "a2", "a02", "😀", "😃", "全角３",
    "/", "\\", "9", "00", "-",
  ]
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      for
        prefix in [
          "a1/", "A02a", "x12p3", "s001q34t0", "片2😀", "😀9a", "x000", "",
        ] {
        for x in parts {
          for y in parts {
            let keys = [
              prefix + x,
              prefix + y,
              prefix + "3",
              prefix + "11",
              prefix + x,
            ]
            for odd in 0..<5 {
              let rows = Array::makei(5, i => {
                (i, if i == odd { y } else { keys[i] })
              })
              assert_eq(
                @moon_natsort.sorted_by_key_with_shared_prefix(
                  rows,
                  r => r.1,
                  opts~,
                ),
                @moon_natsort.sorted_by_key(rows, r => r.1, opts~),
              )
            }
          }
        }
      }
    }
  }
}

///|
test "10k independently ranked rows retain order with outliers" {
  for shared in [0, 5000, 8000, 9000, 9900, 9999, 10_000] {
    let rows = Array::makei(10_000, i => {
      let rank = (i * 7919 + 37) % 10_000
      let name = if rank < shared {
        "a17/b27/c12/d3/f\{rank}.png"
      } else {
        "z\{rank}.png"
      }
      (rank, name)
    })
    let result = @moon_natsort.sorted_by_key_with_shared_prefix(rows, r => r.1)
    assert_eq(result.length(), 10_000)
    for i in 0..<10_000 {
      assert_eq(result[i].0, i)
      assert_eq(rows[i].0, (i * 7919 + 37) % 10_000)
    }
  }
}
