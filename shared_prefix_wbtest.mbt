///|
test "a sampled outlier does not disable a verified majority" {
  for odd in 0..<5 {
    let keys = Array::makei(5, i => "album7/camera12/clip\{i}")
    keys[odd] = if odd % 2 == 0 { "z2" } else { "a1" }
    let prefix = prefix_candidate(keys)
    assert_eq(prefix.to_owned(), "album7/camera12/clip")
    assert_eq(
      prefix_members(keys, prefix),
      Some(Array::makei(5, i => i != odd)),
    )
  }
}

///|
test "matching bytes still require a complete run on every row" {
  let keys = ["x19a", "x19b", "x190b", "x19c", "x19d"]
  assert_eq(prefix_members(keys, "x19"), Some([true, true, false, true, true]))
  assert_eq(complete_prefix("f19", "f100").to_owned(), "f")
  assert_eq(complete_prefix("😃", "😅").to_owned(), "")
}

///|
test "a misleading five-item sample falls back to full keys" {
  let keys = Array::makei(17, i => {
    if i % 4 == 0 {
      "s03/a\{i}"
    } else {
      "z\{i}"
    }
  })
  let prefix = prefix_candidate(keys)
  assert_eq(prefix.to_owned(), "s03/a")
  assert_eq(prefix_members(keys, prefix), None)
  assert_eq(sorted_by_key_with_shared_prefix(keys, k => k), sorted(keys))
}

///|
test "use the first difference only when both runs just ended" {
  for
    (a, b, expected) in [
      ("clip19", "clip2", "clip"),
      ("clip19", "clip100", "clip"),
      ("clip1", "clip10", "clip"),
      ("clip19a", "clip19b", "clip19"),
      ("clip19a", "clip190", "clip"),
      ("clip2", "clips1", ""),
      ("clip", "clip2", ""),
      ("目录😀1", "目录😀2", "目录😀"),
      ("目录😀1", "目录😃2", ""),
    ] {
    assert_eq(complete_prefix(a, b).to_owned(), expected)
    assert_eq(complete_prefix(b, a).to_owned(), expected)
  }
}

///|
test "sampled public regression filenames reuse their whole text run" {
  let stem = "test/fixedbugs/issue"
  let keys = [10047, 22904, 4370, 6513, 9862].map(n => "\{stem}\{n}.go")
  let prefix = prefix_candidate(keys)
  assert_eq(prefix.to_owned(), stem)
  assert_eq(prefix_members(keys, prefix), Some(Array::make(5, true)))
  keys[2] = "test/fixedbugs/issues4370.go"
  assert_eq(prefix_members(keys, prefix), Some([true, true, false, true, true]))
}
