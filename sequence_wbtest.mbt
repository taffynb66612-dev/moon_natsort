///|
test "decimal neighbors agree with independent integer arithmetic" {
  for i in 0..<=10000 {
    let s = i.to_string()
    assert_eq(neighbor(s, true), (i + 1).to_string())
    if i > 0 {
      assert_eq(neighbor(s, false), (i - 1).to_string())
    }
  }
}

///|
test "split at digit boundaries inside the final component only" {
  for
    (name, expected) in [
      ("foo12.03.EXR", ("foo12.", "3", ".EXR")),
      ("tmp3/🐇.000.tif", ("tmp3/🐇.", "0", ".tif")),
      ("C:\\take7\\f0003_L.mp4", ("C:\\take7\\f", "3", "_L.mp4")),
      ("v2/foo1.02", ("v2/foo1.", "2", "")),
      ("f09.tar.gz", ("f", "9", ".tar.gz")),
      (".cache002", (".cache", "2", "")),
      ("ep8/1.", ("ep8/", "1", ".")),
    ] {
    assert_eq(sequence_parts(name), Some(expected))
  }
  for no_id in ["shot3/note.txt", "shot3/clip.mp4", "foo/12/", "dir0\\", "😀"] {
    assert_true(sequence_parts(no_id) is None)
  }
}
