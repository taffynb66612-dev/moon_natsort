///|
test "delivery documents have independent BOMs, newlines and original line numbers" {
  let a = "\u{FEFF}x1\rx2\n\nx10\r"
  let b = "\u{FEFF}x10\r\nx1\r\nx1\nnew"
  let report = @moon_natsort.compare_manifests(["x1", "x2", "", "x10"], [
    "x10", "x1", "x1", "new",
  ])
  assert_eq(
    @json.parse(compare_manifests(a, b, false, false, false)),
    @json.to_json(report),
  )
}

///|
test "delivery switches reach the same API as the native CLI" {
  let a = ["a/1", "D/F2", "x10", "x2", "d/f2"]
  let b = ["A\\1", "D/f2", "unused", "d/f02"]
  for paths in [false, true] {
    for ignore_case in [false, true] {
      for descending in [false, true] {
        let opts = @moon_natsort.Options::new(ignore_case~, descending~)
        let report = @moon_natsort.compare_manifests(
          a,
          b,
          path_aware=paths,
          opts~,
        )
        let json = compare_manifests(
          a.join("\n"),
          b.join("\r\n"),
          paths,
          ignore_case,
          descending,
        )
        assert_eq(@json.parse(json), @json.to_json(report))
      }
    }
  }
}

///|
test "two empty delivery editors never produce a successful receipt" {
  let report = @moon_natsort.compare_manifests([], [])
  assert_false(report.clean)
  assert_eq(
    @json.parse(compare_manifests("\u{FEFF}", "", false, false, false)),
    @json.to_json(report),
  )
}

///|
test "web: folder review wraps the original report and preserves the earliest spelling" {
  let ref_text = "\u{FEFF}ep1/a\r\nep2\\x10\rep2/x2\n"
  let input = "EP1/a\n"
  let ordinary = @json.parse(
    compare_manifests(ref_text, input, true, true, false),
  )
  let expected : Json = {
    "report": ordinary,
    "missing_folders": [
      {
        "path": "ep2\\",
        "missing_rows": 2,
        "distinct_names": 2,
        "first_line": 2,
      },
    ],
  }
  assert_eq(
    @json.parse(inspect_delivery(ref_text, input, true, true, false)),
    expected,
  )
}
