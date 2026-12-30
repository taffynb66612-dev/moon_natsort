///|
test "cached callback runs once per item in source order, even on ties" {
  let rows = [(1, "B2"), (2, "a1"), (3, "b2"), (4, "A1"), (5, "B2")]
  let calls = []
  let result = @moon_natsort.sorted_by_cached_key(
    rows,
    row => {
      calls.push(row.0)
      row.1
    },
    opts=@moon_natsort.Options::new(ignore_case=true, descending=true),
  )
  assert_eq(calls, [1, 2, 3, 4, 5])
  assert_eq(result.map(r => r.0), [1, 3, 5, 2, 4])
  assert_eq(rows.map(r => r.0), [1, 2, 3, 4, 5])
}

///|
test "zero items need no callbacks, a singleton needs exactly one" {
  let mut count = 0
  fn key(i : Int32) -> String {
    count += 1
    i.to_string()
  }
  assert_eq(@moon_natsort.sorted_by_cached_key([], key), [])
  assert_eq(count, 0)
  assert_eq(@moon_natsort.sorted_by_cached_key([42], key), [42])
  assert_eq(count, 1)
}

///|
test "one immutable key can be compared in all four modes" {
  let a = @moon_natsort.NaturalKey::new("A10")
  let b = @moon_natsort.NaturalKey::new("a2")
  assert_eq(a.compare(b), -1)
  assert_eq(a.compare(b, opts=@moon_natsort.Options::new(descending=true)), 1)
  assert_eq(a.compare(b, opts=@moon_natsort.Options::new(ignore_case=true)), 1)
  assert_eq(
    a.compare(
      b,
      opts=@moon_natsort.Options::new(ignore_case=true, descending=true),
    ),
    -1,
  )
  assert_eq(a.compare(b), -1)
}

///|
test "suffixes outrank padding, then the first zero tie wins" {
  for
    (a, b) in [
      ("p02a", "p2z"),
      ("p02", "p2a"),
      ("p2q003", "p02q3"),
      ("0", "00"),
      ("p002q2", "p02q10"),
    ] {
    let x = @moon_natsort.NaturalKey::new(a)
    let y = @moon_natsort.NaturalKey::new(b)
    assert_eq(x.compare(y), -1)
    assert_eq(y.compare(x), 1)
  }
}

///|
test "very long keys retain exact numeric and padding order" {
  let prefix = "素材😀"
  let nines = prefix + "9".repeat(4096)
  let padded = prefix + "0".repeat(4096) + "9".repeat(4096)
  let bigger = prefix + "1" + "0".repeat(4096)
  assert_eq(
    @moon_natsort.sorted_by_cached_key([bigger, padded, nines], s => s),
    [nines, padded, bigger],
  )
}

///|
test "compiled runs match direct comparison across digit and Unicode boundaries" {
  let pieces = [
    "", " ", "!", "/", "0", "00", "2", "09", "10", ":", "a", "A", "a1", "A01", "中",
    "😀", "２", "\u{E000}",
  ]
  let samples = []
  for i in 0..<pieces.length() {
    samples.push(pieces[i])
    for j in 0..<4 {
      samples.push(
        pieces[i] + pieces[(i * 7 + j * 5) % pieces.length()] + pieces[j + 5],
      )
    }
  }
  let keys = samples.map(s => @moon_natsort.NaturalKey::new(s))
  for ignore_case in [false, true] {
    for descending in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      for i in 0..<keys.length() {
        for j in 0..<keys.length() {
          assert_eq(
            keys[i].compare(keys[j], opts~),
            @moon_natsort.compare(samples[i], samples[j], opts~),
          )
        }
      }
      assert_eq(
        @moon_natsort.sorted_by_cached_key(samples, s => s, opts~),
        @moon_natsort.sorted(samples, opts~),
      )
    }
  }
}

///|
test "10k structured rows extract one field each and match numeric rank" {
  let records = Array::makei(10_000, i => {
    let rank = (7919 * i + 37) % 10_000
    (rank, "\{10_000 - rank}\tclip\{rank}.mp4\tok")
  })
  let mut calls = 0
  let sorted = @moon_natsort.sorted_by_cached_key(records, r => {
    calls += 1
    r.1.split("\t").nth(1).unwrap().to_owned()
  })
  assert_eq(calls, 10_000)
  for i in 0..<records.length() {
    assert_eq(sorted[i].0, i)
    assert_eq(records[i].0, (7919 * i + 37) % 10_000)
  }
}
