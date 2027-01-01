///|
/// Coprime stride for the sizes below. Input order is unrelated to
/// either axis and usually starts in the middle of an ID interval.
fn attachment_list(
  tails : Array[String],
  prefix~ : String = "clip",
  low~ : Int32 = 100007,
  height~ : Int32 = 1000,
) -> Array[String] {
  let k = tails.length()
  let n = height * k
  Array::makei(n, i => {
    let slot = (37 * i + 1751) % n
    "\{prefix}\{low + slot / k}\{tails[slot % k]}"
  })
}

///|
fn five_files() -> Array[String] {
  [".xml", ".png", ".json", ".exr", ".txt"]
}

///|
/// Force this strategy directly and also compare the public entry point
/// against an ordinary stable sort, including the rejected cases.
fn check_grid(
  rows : Array[String],
  prefix : String,
  accept : Bool,
  paths~ : Bool = false,
  opts~ : Options = Options::default(),
) -> Unit raise {
  let before = rows.copy()
  let reference = before.copy()
  reference
  .mut_view()
  .stable_sort_by((a, b) => {
    if paths {
      compare_path(a, b, opts~)
    } else {
      compare(a, b, opts~)
    }
  })
  match grid_copy(rows, prefix[:], paths, opts) {
    Some(actual) => {
      assert_true(accept)
      assert_eq(actual, reference)
    }
    None => assert_false(accept)
  }
  if paths {
    assert_eq(sorted_paths(rows, opts~), reference)
  } else {
    assert_eq(sorted(rows, opts~), reference)
  }
  assert_eq(rows, before)
}

///|
test "grid: wrap a numeric interval with either direction and compare all APIs" {
  let rows = attachment_list(five_files())
  let prefix = primary_prefix(rows).unwrap()
  assert_eq(prefix.to_owned(), "clip")
  assert_true(batch_copy(rows, false, false) is None)
  assert_true(exception_copy(rows, false, Options::default()) is None)
  assert_true(grid_copy(rows, prefix, false, Options::default()) is Some(_))
  check_layouts(rows, eligible=false)
  assert_eq(sorted(rows)[:5].to_owned(), [
    "clip100007.exr", "clip100007.json", "clip100007.png", "clip100007.txt", "clip100007.xml",
  ])
}

///|
test "grid: zero, changing unpadded widths and an empty tail at column zero" {
  let rows = attachment_list(
    ["", ".a1", ".a01", ".a10", ".a2"],
    prefix="",
    low=0,
  )
  check_grid(rows, "", true)
  assert_eq(sorted(rows)[:5].to_owned(), ["0", "0.a1", "0.a01", "0.a2", "0.a10"])
}

///|
test "grid: path segments and natural tails under a shared CJK directory" {
  let prefix = "素材🎞/第02场/clip"
  let rows = attachment_list(
    [
      "/字幕2", "\\字幕10", ".v02/a1", ".v2/b10", ".V02/a3", "/v2", "", "🎬",
    ],
    prefix~,
  )
  for paths in [true, false] {
    for descending in [true, false] {
      check_grid(
        rows,
        prefix,
        true,
        paths~,
        opts=Options::new(ignore_case=true, descending~),
      )
    }
  }
  assert_true(sorted_paths(rows) != sorted(rows))
}

///|
test "grid: batch size, column limit and signed arithmetic boundaries" {
  let opts = Options::default()
  let too_few = attachment_list(five_files(), height=819)
  assert_true(grid_copy(too_few, "clip", false, opts) is None)
  let thirty_two = Array::makei(32, i => ".v\{i}")
  let rows = attachment_list(thirty_two, low=999999872, height=128)
  assert_eq(rows.length(), 4096)
  check_grid(rows, "clip", true, opts=Options::new(descending=true))
  assert_eq(sorted(rows)[4095], "clip999999999.v31")
  thirty_two.push(".v32")
  let too_many = attachment_list(thirty_two, height=128)
  assert_true(grid_copy(too_many, "clip", false, opts) is None)
  let short = attachment_list([".1", ".2", ".3", ".4"], height=1024)
  assert_true(grid_copy(short, "clip", false, opts) is None)
  rows.push(rows[0])
  assert_true(grid_copy(rows, "clip", false, opts) is None)
}

///|
test "grid: all fixed padding is safe, a late inconsistent width falls back" {
  let rows = attachment_list(five_files(), prefix="clip00")
  check_grid(rows, "clip", true)
  let last = rows.length() - 1
  rows[last] = "clip" + rows[last][6:].to_owned()
  check_grid(rows, "clip", false)
  check_grid(
    rows,
    "clip",
    false,
    paths=true,
    opts=Options::new(descending=true),
  )
}

///|
test "grid: never collapse distinct spellings that tie after normalization" {
  let rows = attachment_list([".raw", ".Raw", ".y", ".x", ".a"])
  check_grid(rows, "clip", true)
  check_grid(
    rows,
    "clip",
    false,
    opts=Options::new(ignore_case=true, descending=true),
  )
  let paths = attachment_list(["/a", "\\a", ".x", ".y", ".z"])
  check_grid(paths, "clip", true)
  check_grid(paths, "clip", false, paths=true)
}

///|
test "grid: a valid suffix first seen after sampling must not get a guessed rank" {
  let rows = attachment_list(five_files())
  let last = rows.length() - 2
  rows[last] = rows[last] + ".new"
  assert_true(
    attachment_ranks(rows, "clip", true, Options::default()) is Some(_),
  )
  let sampled = attachment_ranks(rows, "clip", true, Options::default()).unwrap()
  let end = primary_number("clip", rows[last]).end
  assert_false(sampled.contains(rows[last][end:]))
  check_grid(rows, "clip", true, paths=true)
  assert_eq(sorted_paths(rows).filter(name => name == rows[last]).length(), 1)
}

///|
test "grid: reject a gap spanning the height and invalid or oversized late fields" {
  let rows = attachment_list(five_files())
  for
    invalid in [
      "clip101007.xml",
      "clip1000000000.png",
      "clip",
      "",
      "clIp100007.exr",
      "clip２.exr",
      "clip100007" + "9".repeat(300),
      "clip100007" + "x".repeat(97),
    ] {
    rows[rows.length() - 2] = invalid
    check_grid(rows, "clip", false)
  }
}

///|
test "grid: a suffix at the UTF-16 length cap is checked in full" {
  let tail = "🎞".repeat(47)
  let rows = attachment_list([tail + "a0", tail + "a1", tail + "b2", ".z", ".q"])
  check_grid(rows, "clip", true)
  let long = attachment_list([tail + "a00", ".x", ".y", ".z", ".q"])
  check_grid(long, "clip", false)
}

///|
test "grid: both duplicate repairs preserve order at both ends and across the cut" {
  let rows = attachment_list(five_files())
  let originals = rows.copy()
  for count in [1, 3, 63, 64, 65] {
    for i in 0..<count {
      rows[rows.length() - 1 - i] = originals[[0, 3, 27, 8, 11][i % 5]]
    }
    for descending in [true, false] {
      check_grid(rows, "clip", true, paths=true, opts=Options::new(descending~))
    }
  }
}

///|
test "grid: one missing ID and repeated first and last cells" {
  let rows = attachment_list(five_files())
  let n = rows.length()
  for i in 0..<n {
    if rows[i].has_prefix("clip100500.") {
      rows[i] = if i % 2 == 0 { "clip100007.exr" } else { "clip101006.xml" }
    }
  }
  check_grid(rows, "clip", true)
  check_grid(rows, "clip", true, opts=Options::new(descending=true))
}

///|
/// Every length-five assignment of records to cells (including all
/// collisions), at every possible cut. Tags keep equal rows distinguishable
/// so a reversed group would fail even if the strings ordinarily matched.
test "grid: exhaustive small rotations and stable hole repair" {
  for code in 0..<3125 {
    let mut cursor = code
    let cells = Array::make(5, "")
    let copies = []
    let groups : Array[Array[String]] = Array::makei(5, _ => [])
    for record in 0..<5 {
      let slot = cursor % 5
      cursor = cursor / 5
      let tag = "record\{record}"
      groups[slot].push(tag)
      if cells[slot].is_empty() {
        cells[slot] = tag
      } else {
        copies.push((slot, tag))
      }
    }
    for cut in 0..<5 {
      let out = cells.copy()
      let expected = []
      for i in 0..<5 {
        for tag in groups[(cut + i) % 5] {
          expected.push(tag)
        }
      }
      finish_grid(out, cut, copies.copy())
      assert_eq(out, expected)
    }
  }
}

///|
/// Tag equal keys, keep the oracle as five lists, and force every possible
/// position of the small-table to linked-list transition. Zero capacity
/// models overflow on the first repeat. All five rotations are exercised.
test "grid: all five-record spills preserve stable identities at every cut" {
  let tags = ["A", "B", "C", "D", "E"]
  let mut checks = 0
  for code in 0..<3125 {
    let groups : Array[Array[String]] = Array::makei(5, _ => [])
    let cells = Array::make(5, "")
    let collisions = []
    let mut digits = code
    for row, tag in tags {
      let slot = digits % 5
      digits = digits / 5
      groups[slot].push(tag)
      if cells[slot].is_empty() {
        cells[slot] = tag
      } else {
        collisions.push((row, slot))
      }
    }
    let early = []
    for k, pair in collisions {
      let (at, first) = pair
      let slots = start_spill(5, at, early)
      assert_eq(slots.length(), 5 - at + k)
      for j in k..<collisions.length() {
        let (row, slot) = collisions[j]
        slots[k + (row - at)] = slot
      }
      for cut in 0..<5 {
        let expected = []
        for i in 0..<5 {
          for tag in groups[(i + cut) % 5] {
            expected.push(tag)
          }
        }
        let out = cells.copy()
        finish_grid(out, cut, early, overflow=(tags, slots.copy()))
        assert_eq(out, expected)
        checks += 1
      }
      early.push((first, tags[at]))
    }
  }
  // 5 cuts × (5 rows × 5^5 assignments - 5 cells × (5^5 - 4^5)).
  assert_eq(checks, 25600)
  assert_eq(tags, ["A", "B", "C", "D", "E"])
}

///|
test "grid: links skip untouched rows and stay on their side of the cut" {
  let links : FixedArray[Int32] = [1, -1, 2, 1, 1, 2, -1, 3]
  let heads = link_copies(links, 8, 3)
  assert_eq(heads, [7, -1, -1, -1, -1, -1, 4, 5])
  assert_eq(links, [-1, -1, -1, 0, 3, 2, -1, -1])
}

///|
test "grid: 75 percent duplicates, holes between links, multiple path orders" {
  let tails = [
    "/字幕2", "/字幕10", ".v2", ".v02", "/DE", ".a10", "", "/音轨",
  ]
  let prefix = "素材🎞/第02场/clip"
  let files = attachment_list(tails, prefix~)
  let rows = Array::makei(8000, i => {
    files[if i < 2000 { i } else { i * 997 % 2000 }]
  })
  for paths in [true, false] {
    for descending in [true, false] {
      check_grid(
        rows,
        prefix,
        true,
        paths~,
        opts=Options::new(ignore_case=true, descending~),
      )
    }
  }
  let scattered = files.copy()
  for i in 100..<4000 {
    scattered[2 * i] = files[i % 17]
  }
  check_grid(scattered, prefix, true, paths=true)
}

///|
test "grid: a single hot cell with a long chain among sparse columns" {
  let files = attachment_list(five_files(), low=999999000)
  let rows = Array::makei(5000, i => files[if i < 5 { i } else { 0 }])
  check_grid(rows, "clip", true)
  check_grid(rows, "clip", true, opts=Options::new(descending=true))
}

///|
test "grid: after overflow repair a new tail but reject padded, oversized and distant keys" {
  let files = attachment_list(five_files())
  for i in 64..<3000 {
    files[i] = files[i % 17]
  }
  check_grid(files, "clip", true)
  files[files.length() - 1] = "clip100009.new"
  check_grid(files, "clip", true)
  for
    name in [
      "clip0100007.png",
      "clip100007" + "x".repeat(97),
      "clip101007.txt",
      "",
    ] {
    files[files.length() - 1] = name
    check_grid(files, "clip", false)
  }
}

///|
test "grid: late switch uses only 65 links and restores all tagged rows" {
  let n = 8192
  let source = Array::makei(n, i => "row\{i}")
  let out = source.copy()
  let copies = []
  for j in 0..<64 {
    copies.push((j % 2, source[n - 65 + j]))
    out[n - 65 + j] = ""
  }
  out[n - 1] = ""
  let slots = start_spill(n, n - 1, copies)
  assert_eq(slots.length(), 65)
  slots[64] = 0
  finish_grid(out, 1, copies, overflow=(source, slots))
  let expected = [source[1]]
  for j in 0..<32 {
    expected.push(source[n - 64 + 2 * j])
  }
  for j in 2..<(n - 65) {
    expected.push(source[j])
  }
  expected.push(source[0])
  for j in 0..<33 {
    expected.push(source[n - 65 + 2 * j])
  }
  assert_eq(out, expected)
}

///|
test "grid: a singleton in the sample or anywhere else keeps the same order" {
  let original = attachment_list(five_files())
  for at in [0, 1, 31, 32, 156, 2500, 4836, 4999] {
    let rows = original.copy()
    rows[at] += ".raw"
    let sample = attachment_ranks(rows, "clip", false, Options::default()).unwrap()
    assert_eq(sample.length(), 5)
    check_grid(rows, "clip", true, opts=Options::new(descending=at % 2 == 0))
  }
}

///|
test "grid: the exact rare lookup limit and the next lookup" {
  let rows = attachment_list(five_files(), height=1024)
  let limit = rows.length() / 64
  assert_eq(limit, 80)
  for i in 0..<limit {
    rows[33 + i] += ".e\{limit - i}"
  }
  check_grid(rows, "clip", true)
  check_grid(rows, "clip", true, opts=Options::new(descending=true))
  rows[33 + limit] += ".raw"
  check_grid(rows, "clip", false)
}

///|
test "grid: unseen case and separator aliases must join the right chain" {
  let tails = ["/a", "/b", "/c", "/d", "/e"]
  let rows = attachment_list(tails)
  for j in 200..<400 {
    rows[j] = "clip100007/b"
  }
  // Alias before, between and after the sampled spelling. Rare tails
  // can also tie each other, but never a row from the regular prefix.
  for j in [42, 199, 201, 231, 271, 317, 401, 4998] {
    rows[j] = if j % 2 == 0 { "clip100007\\B" } else { "clip100007/B" }
  }
  rows[69] = "clip100008\\额外2"
  rows[71] = "clip100008/额外2"
  rows[73] = "clip100008\\额外02"
  rows[111] = "clip100009/b"
  for paths in [false, true] {
    for ignore_case in [true, false] {
      for descending in [true, false] {
        check_grid(
          rows,
          "clip",
          true,
          paths~,
          opts=Options::new(ignore_case~, descending~),
        )
      }
    }
  }
}

///|
test "grid: count aliases toward the cap even if all resolve to a known column" {
  let rows = attachment_list(five_files(), height=1024)
  let folded = Options::new(ignore_case=true)
  for i in 33..<113 {
    rows[i] = "clip100007.PNG"
  }
  check_grid(rows, "clip", true, opts=folded)
  rows[113] = "clip100007.PNG"
  check_grid(rows, "clip", false, opts=folded)
}

///|
test "grid: long and empty suffixes, unseen extensions and duplicates across a cut" {
  let prefix = "素材🎞/片场0003/镜头"
  let rows = attachment_list(five_files(), prefix~)
  for j in 0..<17 {
    rows[120 + j] = rows[13 + j % 2]
  }
  rows[40] = prefix + "100007"
  rows[127] = prefix + "100007/镜头" + "8".repeat(93)
  rows[43] = prefix + "101006.🎬"
  rows[211] = prefix + "100007/镜头" + "9".repeat(91)
  for descending in [false, true] {
    check_grid(rows, prefix, true, paths=true, opts=Options::new(descending~))
  }
  rows[127] += "x"
  check_grid(rows, prefix, false, paths=true)
}

///|
test "grid: binary insertion before, within and beyond the active prefix" {
  let rows = ["f2", "f4", "f4", "f6", "unread"]
  let rank = (a, b) => compare(a, b)
  assert_eq(insertion_end(rows, 0, "x", rank), 0)
  assert_eq(insertion_end(rows, 4, "f1", rank), 0)
  assert_eq(insertion_end(rows, 4, "f3", rank), 1)
  assert_eq(insertion_end(rows, 4, "f4", rank), 3)
  assert_eq(insertion_end(rows, 4, "f10", rank), 4)
  assert_eq(insertion_end(rows, 2, "f10", rank), 2)
  shift_suffix(rows, 1, 4, 1)
  assert_eq(rows, ["f2", "f4", "f4", "f4", "f6"])
}

///|
/// Compare against explicit numeric buckets. Code 5 leaves a hole for
/// a rare value. The other five choices may independently collide.
/// Alternate the small-table budget to cover both expansion paths.
test "grid: every five-row mixture of sampled cells and rare tails" {
  let mut checked = 0
  let extra = [11, 3, 5, 3, 1]
  for assignment in 0..<7776 {
    for cut in 0..<5 {
      let out = Array::make(5, "")
      let source = []
      let early = []
      let rare = []
      let buckets : Array[Array[String]] = Array::makei(12, _ => [])
      let mut spill : FixedArray[Int32] = []
      let mut code = assignment
      for row in 0..<5 {
        let slot = code % 6
        code /= 6
        let value = if slot == 5 {
          extra[row]
        } else {
          ((slot + 5 - cut) % 5 + 1) * 2
        }
        let name = (if row % 2 == 0 { "r" } else { "R" }) + value.to_string()
        buckets[value].push(name)
        source.push(name)
        if slot == 5 {
          rare.push(name)
        } else if out[slot].is_empty() {
          out[slot] = name
        } else if early.length() < cut {
          early.push((slot, name))
        } else {
          if spill.length() == 0 {
            spill = start_spill(5, row, early)
          }
          spill[row - (5 - spill.length())] = slot
        }
      }
      if spill.length() > 0 {
        finish_grid(
          out,
          cut,
          early,
          overflow=(source, spill),
          reserved=rare.length(),
        )
      } else {
        finish_grid(out, cut, early, reserved=rare.length())
      }
      merge_tails(out, rare, false, Options::new(ignore_case=true))
      let expected = []
      for group in buckets {
        for name in group {
          expected.push(name)
        }
      }
      assert_eq(out, expected)
      checked += 1
    }
  }
  assert_eq(checked, 38880)
}

///|
test "grid: early counts and late links preserve the same case and path ties" {
  let original = attachment_list(["/a", "/b", "/c", "/d", "/e"], height=1024)
  let cutoff = original.length() / 4
  // Reach collision 65 exactly before or exactly at the strategy cut.
  for at in [cutoff - 1, cutoff] {
    let rows = original.copy()
    // Keep all sampled columns observable. The replacement already
    // exists before this contiguous block, even at its first position.
    for j in 0..<65 {
      rows[at - 64 + j] = original[1]
    }
    for i in 0..<70 {
      rows[1300 + i] = "clip100007/a"
    }
    rows[1401] = "clip100007\\A"
    rows[1402] = "clip100007/A"
    rows[1403] = "clip100007/B"
    rows[1404] = "clip100007/Z"
    rows[1405] = "clip100007\\z"
    for descending in [true, false] {
      check_grid(
        rows,
        "clip",
        true,
        paths=true,
        opts=Options::new(ignore_case=true, descending~),
      )
    }
  }
}

///|
test "grid: validate every row after an early switch to counting" {
  let rows = attachment_list(five_files())
  for i in 45..<122 {
    rows[i] = rows[i % 5]
  }
  rows[rows.length() - 1] = "clip100008.missing"
  check_grid(rows, "clip", true)
  for
    bad in [
      "",
      "clip101007.xml",
      "clip0100007.xml",
      "clip1.aa",
      "clip100007" + "x".repeat(97),
    ] {
    rows[rows.length() - 1] = bad
    check_grid(rows, "clip", false)
  }
}

///|
/// Each of five rows is assigned to one of five cells or held aside.
/// Check the order of all distinct input IDs independently of the keys.
test "grid: forward placement with every cut, occupancy and omitted row" {
  let input = ["A", "B", "C", "D", "E"]
  let mut verified = 0
  for assignment in 0..<7776 {
    let cells = FixedArray::make(5, -1)
    let counts = FixedArray::make(5, 0)
    let mut code = assignment
    for i in 0..<5 {
      let slot = code % 6
      code /= 6
      if slot < 5 {
        cells[i] = slot
        counts[slot] += 1
      }
    }
    for cut in 0..<5 {
      let out = Array::make(5, "unassigned")
      let expected = []
      for rank in 0..<5 {
        let slot = (rank + cut) % 5
        for i, cell in cells {
          if cell == slot {
            expected.push(input[i])
          }
        }
      }
      while expected.length() < 5 {
        expected.push("unassigned")
      }
      place_cells(out, cut, input, cells, counts.copy())
      assert_eq(out, expected)
      verified += 1
    }
  }
  assert_eq(verified, 38880)
}

///|
/// A permutation at the ID level keeps every block of five contiguous.
/// Replace only rows outside the sampling positions unless noted.
fn delivery_fixture() -> Array[String] {
  let tails = five_files()
  Array::makei(5120, i => {
    let id = 100007 + (37 * (i / 5) + 933) % 1024
    "clip\{id}\{tails[i % 5]}"
  })
}

///|
test "grid: reappearing replacements straddle the cold limit without a restart" {
  let rows = delivery_fixture()
  for i in 33..<115 {
    rows[i] = rows[i][:10].to_owned() + ".raw"
    if i >= 111 {
      check_grid(rows, "clip", true, opts=Options::new(descending=i % 2 == 0))
    }
  }
}

///|
/// Generate the expected sequence directly from the integer rank. Both
/// frequencies use the same permutation as the process-level experiment.
test "grid: one and two percent raw replacements match every independent rank" {
  let n = 10000
  let tails = [".exr", ".json", ".png", ".txt", ".xml"]
  for period in [100, 50] {
    let names = Array::makei(n, rank => {
      let tail = if rank % period == 2 { ".raw" } else { tails[rank % 5] }
      "clip\{rank / 5}\{tail}"
    })
    let input = Array::makei(n, i => names[(997 * i + 1034) % n])
    assert_eq(grid_copy(input, "clip", false, Options::default()), Some(names))
    assert_eq(sorted(input), names)
    let reversed = Array::makei(n, i => names[n - 1 - i])
    assert_eq(sorted(input, opts=Options::new(descending=true)), reversed)
  }
}

///|
test "grid: whole rows of new tails retain slash and case ties in either direction" {
  let rows = delivery_fixture()
  let replacements = ["/X2", "\\x2", "/x02", "", "/图像10"]
  for i in 35..<160 {
    rows[i] = rows[i][:10].to_owned() + replacements[i % 5]
  }
  for paths in [false, true] {
    for ignore_case in [false, true] {
      for descending in [false, true] {
        check_grid(
          rows,
          "clip",
          true,
          paths~,
          opts=Options::new(ignore_case~, descending~),
        )
      }
    }
  }
}

///|
test "grid: known aliases still take their column among recurring replacements" {
  let rows = delivery_fixture()
  for i in 35..<160 {
    rows[i] = rows[i][:10].to_owned() +
      (if i % 5 == 0 { ".PNG" } else { ".raw" })
  }
  check_grid(rows, "clip", true, opts=Options::new(ignore_case=true))
  // Introduce a regular collision in the last row, after local repair
  // would otherwise be eligible. The global fallback must preserve ties.
  rows[5119] = rows[5116][:10].to_owned() + ".PNG"
  check_grid(rows, "clip", false, opts=Options::new(ignore_case=true))
}

///|
test "grid: uncached tails still pay for every lookup after the cache fills" {
  let rows = delivery_fixture()
  for i in 35..<160 {
    let index = if i < 85 { i % 5 } else { 5 }
    rows[i] = rows[i][:10].to_owned() + ".new\{index}"
  }
  // Five first sightings, then 75 occurrences of the sixth spelling.
  check_grid(rows, "clip", true)
  rows[161] = rows[161][:10].to_owned() + ".new5"
  check_grid(rows, "clip", false)
}

///|
test "grid: excess in another ID restores the small merge or rejects a large one" {
  for count in [14, 80, 81, 117] {
    let rows = delivery_fixture()
    for i in 0..<count {
      let pos = 35 + i
      rows[pos] = rows[pos][:10].to_owned() + ".raw"
    }
    // The final unmatched tail belongs to the first changed ID. Several
    // rows have already filled before it discovers that no vacancy remains.
    rows[34 + count] = rows[35]
    for descending in [false, true] {
      check_grid(rows, "clip", count <= 80, opts=Options::new(descending~))
    }
  }
}

///|
test "grid: after many cache hits keep validating every primary field and tail" {
  let rows = delivery_fixture()
  let suffix = "/图" + "x".repeat(94)
  for i in 35..<160 {
    rows[i] = rows[i][:10].to_owned() + suffix
  }
  check_grid(rows, "clip", true, paths=true)
  for
    bad in [
      "", "clip1", "clip0100007", "clip101031", "clip1000000000", "other100007",
    ] {
    rows[5119] = bad + suffix
    check_grid(rows, "clip", false, paths=true)
  }
  rows[5119] = rows[5115][:10].to_owned() + suffix + "x"
  check_grid(rows, "clip", false, paths=true)
}

///|
test "grid: rolling back a full block changes no cell even across a wrap" {
  let cells = ["", "s0.10", "", "", "", "s1.6", "s2.2", "", "s2.6"]
  let original = cells.copy()
  let withheld = ["s0.3", "s2.9", "s0.5", "s1.1", "s2.3"]
  assert_false(
    fill_attachment_rows(cells, withheld, "s", 3, false, Options::default()),
  )
  assert_eq(cells, original)
}

///|
/// For each of five columns either keep an even-ranked sampled value or
/// supply one of three odd ranks. Alternate case to expose reordered ties.
/// Read independent integer buckets in rank order, never using compare.
test "grid: all five-slot vacancy patterns and replacement ties in both directions" {
  let mut verified = 0
  for descending in [false, true] {
    let opts = Options::new(ignore_case=true, descending~)
    for code in 0..<1024 {
      let mut state = code
      let out = Array::make(5, "")
      let extras = []
      let groups : Array[Array[String]] = Array::makei(12, _ => [])
      for col in 0..<5 {
        let choice = state % 4
        state /= 4
        let existing = if descending { 10 - 2 * col } else { 2 + 2 * col }
        let value = [existing, 1, 5, 11][choice]
        let name = "s0" +
          (if col % 2 == 0 { "a" } else { "A" }) +
          value.to_string()
        groups[if descending { 11 - value } else { value }].push(name)
        if choice == 0 {
          out[col] = name
        } else {
          extras.push(name)
        }
      }
      let expected = []
      for group in groups {
        for name in group {
          expected.push(name)
        }
      }
      assert_true(fill_attachment_rows(out, extras, "s", 5, false, opts))
      assert_eq(out, expected)
      verified += 1
    }
  }
  assert_eq(verified, 2048)
}

///|
/// A cache hit cannot turn an occupied regular column into a vacancy.
/// Exercise both the early counting switch and the late copy chain.
test "grid: recurring tails never bypass the merge bound after copy overflow" {
  for start in [35, 1350, 3005] {
    let rows = delivery_fixture()
    for i in start..<(start + 65) {
      rows[i] = rows[0]
    }
    for i in 1601..<1681 {
      rows[i] = rows[i][:10].to_owned() + ".raw"
    }
    check_grid(rows, "clip", true)
    rows[1681] = rows[1681][:10].to_owned() + ".raw"
    check_grid(rows, "clip", false)
  }
}

///|
/// The same two-percent substitution can hit zero, one, two or three
/// distinct probe rows depending on its offset in the export.
test "grid: all ten phases of the same two-percent recurrence use local repair" {
  let n = 5000
  let tails = [".exr", ".json", ".png", ".txt", ".xml"]
  for phase in 0..<10 {
    let expected = Array::makei(n, rank => {
      let suffix = if rank % 50 == 5 * phase + 2 {
        ".raw"
      } else {
        tails[rank % 5]
      }
      "clip\{rank / 5}\{suffix}"
    })
    let input = Array::makei(n, i => expected[(997 * i + 1034) % n])
    let sample = attachment_ranks(input, "clip", false, Options::default())
    assert_true(sample is Some(_), msg="phase \{phase}")
    assert_eq(sample.unwrap().length(), 5)
    assert_eq(
      grid_copy(input, "clip", false, Options::default()),
      Some(expected),
    )
  }
}

///|
test "grid: equally sampled outliers cannot be split to invent a width" {
  let rows = delivery_fixture()
  // Six sampled spellings do not divide 5120. Two .new and two .txt
  // tie for least support. Removing both leaves just four columns.
  for i in [4, 9] {
    rows[i] = rows[i][:10].to_owned() + ".new"
  }
  for i in [14, 19] {
    rows[i] = rows[i][:10].to_owned() + ".exr"
  }
  assert_true(attachment_ranks(rows, "clip", false, Options::default()) is None)
  check_grid(rows, "clip", false)
}

///|
test "primary number: UTF-16 boundaries, padding, and exactly nine digits" {
  let prefix = "项目🎬/片段"
  for
    (digits, expected) in [
      ("0", 0),
      ("000000000", 0),
      ("000000017", 17),
      ("12345678", 12345678),
      ("999999999", 999999999),
    ] {
    for suffix in ["", "１２3", "💡.exr", "/shot9"] {
      let text = prefix + digits + suffix
      let parsed = primary_number(prefix[:], text)
      assert_eq(parsed.value, expected)
      assert_eq(parsed.end, prefix.length() + digits.length())
      assert_eq(text[parsed.end:].to_owned(), suffix)
    }
  }
}

///|
test "primary number: fail before an invalid digit offset or overflow" {
  let prefix = "目录/镜头"
  for
    name in [
      "",
      prefix,
      prefix + "１2",
      prefix + "🎬7",
      "目录/镜子123",
      prefix + "0000000000",
      prefix + "9999999990.mov",
      prefix + "8".repeat(5000),
    ] {
    let parsed = primary_number(prefix[:], name)
    assert_eq(parsed.value, -1)
    assert_eq(parsed.end, 0)
  }
}

///|
test "grid: uneven duplicate counts keep the first spelling across normalized paths" {
  let n = 10000
  let kinds = ["exr", "json", "png", "txt", "xml"]
  let aliases = ["EXR", "JSON", "PNG", "TXT", "XML"]
  let rows = Array::makei(n, i => {
    let j = (65537 * i + 3103) % n
    let lane = match j % 16 {
      0 => 0
      1 | 2 => 1
      3 | 4 | 5 | 6 | 7 => 2
      _ => 3
    }
    let slot = (4 * (j / 16) + lane) * 4 + 3
    let id = 999998000 + slot / 5
    let k = slot % 5
    let tail = if i > n / 4 && i % 79 == 4 {
      "\\" + aliases[k]
    } else {
      "/" + kinds[k]
    }
    "交付🎬/片段\{id}\{tail}"
  })
  for descending in [false, true] {
    check_grid(
      rows,
      "交付🎬/片段",
      true,
      paths=true,
      opts=Options::new(ignore_case=true, descending~),
    )
  }
}

///|
fn tail_dictionary(keys : Array[String]) -> Map[StringView, Int32] {
  let ranks : Map[StringView, Int32] = Map([])
  for column, key in keys {
    ranks[key[:]] = column
  }
  ranks
}

///|
test "tail index: exact matches only, even when a bucket and length collide" {
  let ranks = tail_dictionary(five_files())
  let shortcut = tail_index(ranks)
  assert_eq(shortcut.unwrap().offset, 1)
  for i, text in five_files() {
    assert_eq(tail_rank(ranks, shortcut, text[:]), Some(i))
  }
  // U+0170 and 'p' have the same low seven bits. A hit on the
  // discriminating unit alone would silently treat all of these as PNG.
  for
    other in [
      "", ".", ".p", ".png1", "xpNg", "xpng", ".pngx", ".Űng", ".p🐇", ".PNG",
    ] {
    assert_eq(tail_rank(ranks, shortcut, other[:]), None)
  }
}

///|
test "tail index: recover from every earlier collision and use the last allowed unit" {
  let prefix = "x".repeat(95)
  let labels = ["a", "b", "c", "d", "e"]
  let names = labels.map(x => prefix + x)
  let ranks = tail_dictionary(names)
  let shortcut = tail_index(ranks)
  assert_eq(shortcut.unwrap().offset, 95)
  for i, name in names {
    assert_eq(tail_rank(ranks, shortcut, name[:]), Some(i))
  }
  assert_eq(tail_rank(ranks, shortcut, prefix[:]), None)
  assert_eq(tail_rank(ranks, shortcut, (prefix + "z")[:]), None)
}

///|
test "tail index: non-projectable dictionaries keep exact map lookup" {
  for
    names in [
      ["", ".x", ".z", ".c", ".d"],
      [".aa", ".ab", ".ba", ".bb", ".cc"],
      [".png", ".Űng", ".txt", ".exr", ".xml"],
    ] {
    let ranks = tail_dictionary(names)
    let shortcut = tail_index(ranks)
    assert_true(shortcut is None)
    for i, name in names {
      assert_eq(tail_rank(ranks, shortcut, name[:]), Some(i))
    }
    assert_eq(tail_rank(ranks, shortcut, ".other"), None)
    check_grid(attachment_list(names), "clip", true)
  }
}

///|
test "tail index: supplementary characters, path ties, and alias fallback" {
  let names = ["/🐇", "/🐈", "/🐉", "/🐊", "/🐋"]
  let ranks = tail_dictionary(names)
  let shortcut = tail_index(ranks)
  assert_eq(shortcut.unwrap().offset, 2)
  for column, name in names {
    assert_eq(tail_rank(ranks, shortcut, name[:]), Some(column))
  }
  assert_eq(tail_rank(ranks, shortcut, "\\🐉"), None)
  let rows = attachment_list(names)
  for i in 180..<241 {
    rows[i] = if i % 2 == 0 { "clip100007\\🐉" } else { "clip100007/🐉" }
  }
  for descending in [true, false] {
    check_grid(rows, "clip", true, paths=true, opts=Options::new(descending~))
  }
}

///|
/// Cover every projected slot with a full 32-column dictionary. The
/// other two Unicode ranges share the same low bits but no spelling.
test "tail index: all 128 buckets agree with the map under displaced UTF-16 units" {
  let mut checked = 0
  for batch in 0..<4 {
    let names = Array::makei(32, i => {
      let unit = (0x4E00 + batch * 32 + i).to_char().unwrap()
      "字幕.\{unit}.srt"
    })
    let ranks = tail_dictionary(names)
    let shortcut = tail_index(ranks)
    assert_eq(shortcut.unwrap().offset, 3)
    for base in [0x4E00, 0x4E80, 0x4F00] {
      for slot in 0..<128 {
        let unit = (base + slot).to_char().unwrap()
        let tail = "字幕.\{unit}.srt"
        let expected = if base == 0x4E00 && slot / 32 == batch {
          Some(slot % 32)
        } else {
          None
        }
        assert_eq(ranks.get(tail[:]), expected)
        assert_eq(tail_rank(ranks, shortcut, tail[:]), expected)
        checked += 1
      }
    }
  }
  assert_eq(checked, 1536)
}
