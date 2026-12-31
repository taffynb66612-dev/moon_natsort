///|
/// Use the pre-optimization comparator directly so the oracle never takes
/// the path under test. Exercise both public entry points and input aliasing.
fn verify_numbered(input : Array[String]) -> Unit raise {
  let original = input.copy()
  for descending in [false, true] {
    for ignore_case in [false, true] {
      let opts = @moon_natsort.Options::new(ignore_case~, descending~)
      let expected = input.copy()
      expected
      .mut_view()
      .stable_sort_by((a, b) => @moon_natsort.compare(a, b, opts~))
      let fresh = @moon_natsort.sorted(input, opts~)
      assert_eq(fresh, expected)
      fresh[0] = "changed only in copy"
      assert_eq(input, original)
      let in_place = input.copy()
      let reference = in_place
      @moon_natsort.sort_in_place(in_place, opts~)
      assert_eq(reference, expected)
      assert_eq(input, original)
    }
  }
}

///|
test "dense numbered sequences and in-place copies straddle the cutoff" {
  for size in [1, 63, 64, 65, 127, 1024] {
    verify_numbered(
      Array::makei(size, i => {
        "拍摄2/镜头🙂\{999999999 - (i * 41 % size)}.exr"
      }),
    )
    verify_numbered(Array::makei(size, i => "\{(i * 19) % size}"))
  }
}

///|
test "equal values order by width even across sparse byte boundaries" {
  let numbers = [
    "0", "00", "000000000", "1", "01", "000000001", "255", "256", "00000256", "65535",
    "65536", "16777215", "16777216", "999999999",
  ]
  verify_numbered(
    Array::makei(211, i => "D2/img\{numbers[i*11%numbers.length()]}v17.png"),
  )
  verify_numbered(Array::makei(97, i => "p" + "0".repeat(1 + i % 9)))
}

///|
test "an exception near EOF leaves the original array and all its ties intact" {
  for
    odd in [
      "F2.dat", "f12x.dat", "f１２.dat", "f😀.dat", "f3.0.dat", "f1234567890.dat",
      "no number", "", "f01.dAt",
    ] {
    let input = Array::makei(257, i => "f\{i%40}.dat")
    input[255] = odd
    verify_numbered(input)
  }
}

///|
test "arbitrary length and many shared initial digits keep exact ordering" {
  let a = "8".repeat(4096)
  let b = "9".repeat(4095)
  let input = Array::make(66, "clip\{a}0.x")
  input[63] = "clip\{b}1.x"
  input[64] = "clip\{a}1.x"
  input[65] = "clip\{a}00.x"
  verify_numbered(input)
  assert_eq(@moon_natsort.sorted(input)[0], "clip\{b}1.x")
}

///|
test "a single varying number can precede a fixed numeric suffix" {
  let ordered = Array::makei(1024, i => "v1.\{i}.0/第2章.txt")
  let shuffled = Array::makei(1024, i => ordered[(i * 37 + 5) % 1024])
  assert_eq(@moon_natsort.sorted(shuffled), ordered)
  verify_numbered(shuffled)
  verify_numbered(ordered)
  verify_numbered(Array::make(130, "same03"))
}

///|
test "numeric and text differences never collapse into the same key" {
  let inputs = [
    "f19", "f100", "f1", "f01", "f2", "F2", "f2a", "f2A", "f-3", "f🙂", "f٣",
    "f00",
  ]
  for i in 0..<inputs.length() {
    for j in 0..<inputs.length() {
      let rows = Array::makei(64, k => {
        if k % 5 == 0 {
          inputs[j]
        } else {
          inputs[i]
        }
      })
      rows[61] = inputs[(i + j + 7) % inputs.length()]
      verify_numbered(rows)
    }
  }
}

///|
test "component sorting may use a directory number that basename must ignore" {
  let paths = Array::makei(96, i => "素材/ep\{95-i}\\clip2.png")
  let ascending = Array::makei(96, i => "素材/ep\{i}\\clip2.png")
  let reverse = @moon_natsort.Options::new(descending=true)
  assert_eq(@moon_natsort.sorted_paths(paths), ascending)
  assert_eq(@moon_natsort.sorted_paths(paths, basename=true), paths)
  let copy = paths.copy()
  @moon_natsort.sort_paths_in_place(copy, basename=true)
  assert_eq(copy, paths)
  @moon_natsort.sort_paths_in_place(copy)
  assert_eq(copy, ascending)
  @moon_natsort.sort_paths_in_place(copy, opts=reverse)
  assert_eq(copy, paths)
}

///|
test "mixed path components match the full comparator under every option" {
  let parts = [
    "dir02/f2", "Dir2\\F2", "Dir02/f10", "dir2/f02", "dir2/", "dir2//", "", "\\",
    "目录02/🙂1",
  ]
  let paths = Array::makei(290, i => parts[i * 17 % parts.length()])
  for basename in [false, true] {
    for descending in [false, true] {
      for ignore_case in [false, true] {
        let opts = @moon_natsort.Options::new(ignore_case~, descending~)
        let expected = paths.copy()
        expected
        .mut_view()
        .stable_sort_by((a, b) => {
          @moon_natsort.compare_path(a, b, basename~, opts~)
        })
        let got = paths.copy()
        @moon_natsort.sort_paths_in_place(got, basename~, opts~)
        assert_eq(got, expected)
        assert_eq(@moon_natsort.sorted_paths(paths, basename~, opts~), expected)
      }
    }
  }
}

///|
test "stable bucket boundaries include compact and displaced ID ranges" {
  for span in [127, 128, 129, 255, 256, 257, 65535, 65536, 999999999] {
    let rows = Array::makei(64, i => {
      if i % 5 == 1 {
        "n\{span}"
      } else {
        "n\{i%5}"
      }
    })
    verify_numbered(rows)
  }
}
