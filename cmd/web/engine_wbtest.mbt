///|
test "browser audit preserves empty lines, BOM boundaries and CRLF" {
  assert_eq(document_lines(""), [])
  assert_eq(document_lines("\u{FEFF}"), [])
  assert_eq(document_lines("\n"), [""])
  assert_eq(document_lines("\r\r\n\n"), ["", "", ""])
  assert_eq(document_lines("\u{FEFF}1\r2\r\n\n\u{FEFF}3"), [
    "1", "2", "", "\u{FEFF}3",
  ])
  assert_eq(document_lines("a\r\nb\n"), ["a", "b"])
}

///|
test "browser audit reports the exact same data as the public API" {
  let rows = ["shot2/1.mp4", "shot2/4.mp4", "shot2/01.mp4", "", "notes"]
  let expected = @moon_natsort.SequenceRange::parse("0..3").unwrap()
  let report = @moon_natsort.inspect_sequences(rows, expected~)
  assert_eq(
    @json.parse(audit_lines(rows.join("\r\n"), "00..03")),
    @json.to_json(report),
  )
  assert_eq(
    @json.parse(audit_lines(rows.join("\r"), "")),
    @json.to_json(@moon_natsort.inspect_sequences(rows)),
  )
}

///|
test "invalid target never silently becomes an observed range" {
  for invalid in ["2..1", "０..１", "..8", "3..", " 1..7"] {
    assert_eq(audit_lines("x1\nx2", invalid), "null")
  }
}

///|
test "browser lexical comparison respects Unicode and direction" {
  assert_eq(compare_lines("😀", "\u{E000}", 0, false, false, true), -1)
  assert_eq(compare_lines("A", "a", 0, true, true, true), 0)
  assert_eq(compare_lines("b", "A", 0, true, true, true), -1)
  assert_eq(compare_lines("f2", "f10", 1, false, false, true), 1)
  assert_eq(compare_lines("f2", "f10", 0, false, false, false), -1)
}

///|
test "browser path and basename sorting preserve the first equal line" {
  let list = "ep10/a2\nep2/A2\nep2/A10\nep2/A2"
  assert_eq(sort_lines(list, 2, true, true, true, false), "ep2/A10\nep10/a2")
  assert_eq(
    sort_lines(list, 1, true, false, true, false),
    "ep2/A2\nep2/A10\nep10/a2",
  )
  assert_eq(sort_lines("f2\nf10", 0, false, false, false, true), "f10\nf2")
  assert_eq(sort_lines("f10\nf2", 0, false, false, false, false), "f2\nf10")
  assert_eq(sort_lines("", 0, false, false, true, false), "")
}
