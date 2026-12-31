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

///|
test "caption example: a replacement and an extra copy survive a 10k-row round trip" {
  let rows = document_lines(caption_example())
  assert_eq(rows.length(), 10_000)
  let original = sort_lines(rows.join("\n"), 0, false, false, false, false)
  let names = document_lines(original)
  assert_eq(names[0], "shot0.ar.srt")
  assert_eq(names[59], "shot2.zh.srt")
  assert_eq(names[200], "shot10.ar.srt")
  assert_eq(names[9999], "shot499.zh.srt")
  // Replace a single language track with another spelling of an existing
  // one. Sorting and folding must keep the spelling of the first occurrence.
  let first = rows.search("shot2.zh.srt").unwrap()
  let other = rows.search("shot10.ar.srt").unwrap()
  rows[first] = "shot10.AR.srt"
  let clean = sort_lines(rows.join("\n"), 1, true, false, true, false)
  let actual = document_lines(clean)
  assert_eq(actual.length(), 9999)
  assert_eq(
    actual[199],
    if first < other {
      "shot10.AR.srt"
    } else {
      "shot10.ar.srt"
    },
  )
  let report = @moon_natsort.compare_manifests(
    names,
    actual,
    opts=@moon_natsort.Options::new(ignore_case=true),
  )
  assert_eq(report.matched, 9999)
  assert_eq(report.missing.length(), 1)
  assert_eq(report.missing[0].line, 60)
  assert_eq(report.missing[0].name, "shot2.zh.srt")
}
