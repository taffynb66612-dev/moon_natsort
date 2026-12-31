///|
fn span(text : String) -> @moon_natsort.SequenceRange {
  @moon_natsort.SequenceRange::parse(text).unwrap()
}

///|
test "inclusive range parsing is exact and normalizes leading zeros" {
  let target = span("000..00009")
  assert_eq(target.first, "0")
  assert_eq(target.last, "9")
  assert_eq(span("01..001"), span("1..1"))
  assert_eq(span("09..10").last, "10")
  let huge = "9".repeat(4096)
  assert_eq(span("0\{huge}..\{huge}").first, huge)
}

///|
test "invalid targets are rejected before reading a list" {
  for
    bad in [
      "", "1", "..", "1..", "..8", "-1..2", "2..1", "2..01", "1...2", "0..1..2",
      "1..2 ", "1 ..2", " 1..2", "1..+2", "１..２", "١..٢", "2..3\n", "10..9",
      "1.5..2", "0..0x10", "1e2..3e2",
    ] {
    assert_true(@moon_natsort.SequenceRange::parse(bad) is None)
  }
}

///|
test "empty input and unnamed files do not pass strict delivery checks" {
  let empty = @moon_natsort.inspect_sequences([], expected=span("0..1"))
  assert_false(empty.clean)
  assert_eq(empty.groups.length(), 0)
  assert_eq(empty.rows, 0)
  let no_numbers = @moon_natsort.inspect_sequences([
    "", "dir3/", "README", "v2\\note.txt", "movie.mp4",
  ])
  assert_false(no_numbers.clean)
  assert_eq(no_numbers.groups.length(), 0)
  assert_eq(no_numbers.skipped_lines, [1, 2, 3, 4, 5])
}

///|
test "clean runs ignore order, preserve input, and allow a single observed number" {
  let names = ["f10.png", "f8.png", "f009.png", "b000.exr"]
  let saved = names.copy()
  let report = @moon_natsort.inspect_sequences(names)
  assert_eq(names, saved)
  assert_true(report.clean && report.expected is None)
  assert_eq(report.groups.map(group => group.prefix), ["f", "b"])
  assert_eq(report.groups[0].first, "8")
  assert_eq(report.groups[0].last, "10")
  assert_eq(report.groups[1].first, "0")
  assert_eq(report.groups[1].last, "0")
}

///|
test "extensions containing digits do not create a spurious group" {
  let report = @moon_natsort.inspect_sequences([
    "ep7/clip002.mp4", "ep7/clip04.mp4", "ep7/clip.mp4", "ep7/clip03.MP4", "sound.mp3",
    "dir1/abc.x264", ".frame15", "shot2.008", "shot2.10",
  ])
  assert_eq(report.skipped_lines, [3, 5, 6])
  assert_eq(report.groups.length(), 4)
  assert_eq(report.groups[0].prefix, "ep7/clip")
  assert_eq(report.groups[0].suffix, ".mp4")
  assert_eq(report.groups[0].missing, [span("3..3")])
  assert_eq(report.groups[1].suffix, ".MP4")
  assert_eq(report.groups[2].first, "15")
  assert_eq(report.groups[3].missing, [span("9..9")])
}

///|
test "rightmost number is chosen and trailing text is part of the identity" {
  let names = [
    "render2_v09_L.exr", "render2_v11_L.exr", "render2_v10_R.exr", "render3_v10_L.exr",
  ]
  let groups = @moon_natsort.inspect_sequences(names).groups
  assert_eq(groups.map(g => g.prefix), ["render2_v", "render2_v", "render3_v"])
  assert_eq(groups.map(g => g.suffix), ["_L.exr", "_R.exr", "_L.exr"])
  assert_eq(groups[0].missing, [span("10..10")])
}

///|
test "exact path grouping distinguishes case, separator spelling and field boundaries" {
  let report = @moon_natsort.inspect_sequences([
    "A/ab1c", "A/a1bc", "A\\ab1c", "a/ab1c", "A/ab03c",
  ])
  assert_eq(report.groups.length(), 4)
  assert_eq(report.groups[0].missing, [span("2..2")])
  assert_eq(report.groups[0].entries, 2)
  assert_eq(report.groups[1].suffix, "bc")
  assert_eq(report.groups[2].prefix, "A\\ab")
  assert_eq(report.groups[3].prefix, "a/ab")
}

///|
test "only ASCII digits start a sequence and astral names survive slicing" {
  let report = @moon_natsort.inspect_sequences([
    "第2季/🐇第００章", "第2季/🐇第3章", "文件١٢", "第2季/🐇第1章",
    "🙂1.😀",
  ])
  assert_eq(report.skipped_lines, [1, 3])
  assert_eq(report.groups[0].prefix, "第2季/🐇第")
  assert_eq(report.groups[0].suffix, "章")
  assert_eq(report.groups[0].missing, [span("2..2")])
  assert_eq(report.groups[1].suffix, ".😀")
}

///|
test "padding variants collide for auditing but remain distinct for sorting" {
  let names = ["f002", "f01", "f2", "f1", "f0002", "f01"]
  let report = @moon_natsort.inspect_sequences(names)
  let group = report.groups[0]
  assert_false(report.clean)
  assert_eq(group.entries, 6)
  assert_eq(group.distinct, 2)
  assert_eq(group.missing.length(), 0)
  assert_eq(group.duplicates.map(d => d.number), ["1", "2"])
  assert_eq(group.duplicates.map(d => d.lines), [[2, 4, 6], [1, 3, 5]])
  assert_eq(@moon_natsort.sorted(names), [
    "f1", "f01", "f01", "f2", "f002", "f0002",
  ])
}

///|
test "gaps are inclusive and never cross a present number" {
  let g = @moon_natsort.inspect_sequences([
      "1001", "9", "99", "0", "2", "101", "11",
    ]).groups[0]
  assert_eq(g.prefix, "")
  assert_eq(g.suffix, "")
  assert_eq(g.missing, [
    span("1..1"),
    span("3..8"),
    span("10..10"),
    span("12..98"),
    span("100..100"),
    span("102..1000"),
  ])
}

///|
test "arbitrary precision carry, borrow and huge holes never expand into arrays" {
  let nines = "9".repeat(4096)
  let power = "1" + "0".repeat(4096)
  let group = @moon_natsort.inspect_sequences(["img0", "img\{power}"]).groups[0]
  assert_eq(group.missing, [span("1..\{nines}")])
  let close = @moon_natsort.inspect_sequences(["img\{power}", "img0\{nines}"])
  assert_true(close.clean)
  let top = "1" + "0".repeat(4095) + "1"
  let back = @moon_natsort.inspect_sequences(["img\{nines}", "img\{top}"])
  assert_eq(back.groups[0].missing, [span("\{power}..\{power}")])
}

///|
test "required bounds detect missing start and end in every group" {
  let names = ["L2", "R1", "L4", "R2", "R3", "R4", "R5"]
  let report = @moon_natsort.inspect_sequences(names, expected=span("01..05"))
  assert_false(report.clean)
  assert_eq(report.expected, Some(span("1..5")))
  assert_eq(report.groups[0].missing, [span("1..1"), span("3..3"), span("5..5")])
  assert_eq(report.groups[1].missing, [])
  assert_eq(report.groups[0].first, "2")
  assert_eq(report.groups[0].last, "4")
}

///|
test "entirely outside target leaves one gap and retains input order for outside lines" {
  let names = ["a100", "a01", "readme", "a0", "a0100", "a8"]
  let report = @moon_natsort.inspect_sequences(names, expected=span("10..20"))
  let g = report.groups[0]
  assert_eq(g.missing, [span("10..20")])
  assert_eq(g.outside_lines, [1, 2, 4, 5, 6])
  assert_eq(g.duplicates[0].lines, [1, 5])
  assert_eq(report.skipped_lines, [3])
  assert_false(report.clean)
}

///|
test "strict status catches each anomaly even when every required number is present" {
  let target = span("0..0")
  for bad in [["0", "file"], ["0", "00"], ["1", "0"], ["2"], ["-"]] {
    assert_false(@moon_natsort.inspect_sequences(bad, expected=target).clean)
  }
  assert_true(@moon_natsort.inspect_sequences(["000"], expected=target).clean)
}

///|
test "ten thousand permuted frame numbers retain exact source positions" {
  let paths = Array::makei(10000, i => "素材/ep2/镜头\{(i*7919)%10000}.tif")
  assert_true(
    @moon_natsort.inspect_sequences(paths, expected=span("0..9999")).clean,
  )
  paths[9999] = paths[1]
  let group = @moon_natsort.inspect_sequences(paths).groups[0]
  assert_eq(group.missing, [span("2081..2081")])
  assert_eq(group.duplicates[0].lines, [2, 10000])
  assert_eq(group.duplicates[0].number, "7919")
  assert_eq(group.distinct, 9999)
}

///|
test "all small subsets agree with an independent enumeration of missing numbers" {
  let target = span("1..6")
  for mask in 1..<256 {
    let names = []
    for id in 0..<8 {
      if (mask & (1 << id)) != 0 {
        names.push("f\{id}.png")
      }
    }
    let report = @moon_natsort.inspect_sequences(names, expected=target)
    let group = report.groups[0]
    let absent = []
    let outside = []
    for id in 1..<=6 {
      if !names.contains("f\{id}.png") {
        absent.push(id.to_string())
      }
    }
    for i, key in names {
      if key == "f0.png" || key == "f7.png" {
        outside.push(i + 1)
      }
    }
    let covered = []
    for gap in group.missing {
      for id in 1..<=6 {
        let s = id.to_string()
        if s >= gap.first && s <= gap.last {
          covered.push(s)
        }
      }
    }
    assert_eq(covered, absent)
    assert_eq(group.outside_lines, outside)
    assert_eq(report.clean, mask == 126)
  }
}
