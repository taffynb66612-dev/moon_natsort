///|
test "order job and step numbers independently across decimal boundaries" {
  let files = [
    "test10/2_Check.txt", "test2/10_Report.txt", "test2/1_Set up.txt", "test10/1_Set up.txt",
    "test2/2_Check.txt",
  ]
  assert_eq(index_steps(files, None), [
    "test2/1_Set up.txt", "test2/2_Check.txt", "test2/10_Report.txt", "test10/1_Set up.txt",
    "test10/2_Check.txt",
  ])
  assert_eq(files[0], "test10/2_Check.txt")
}

///|
test "omit the whole-job summaries and non-step entries" {
  let files = [
    "0_Build.txt", "1_Test.txt", "Build/system.txt", "Build/", "Build/step1.txt",
    "Build/1_.txt", "Build/0_setup.txt", "Build/2_Check.log", "Build/2_Check.txt",
  ]
  assert_eq(index_steps(files, None), ["Build/2_Check.txt"])
}

///|
test "exact step filter preserves Unicode and original names across jobs" {
  let files = [
    "检查/1_执行.txt", "检查/10_归档.txt", "Linux/100_Archive.txt", "Linux/10_Archive.txt",
    "build/10_Original name_2.txt",
  ]
  assert_eq(index_steps(files, Some("10")), [
    "Linux/10_Archive.txt", "build/10_Original name_2.txt", "检查/10_归档.txt",
  ])
  assert_eq(index_steps(files, Some("3")), [])
}

///|
test "each displayed ZIP member occupies exactly one safe relative line" {
  let files = [
    "../test/1_Report.txt", "/test/1_Report.txt", "job/./1_Report.txt", "job//1_x.txt",
    "job/2_File\nname.txt", "job\\other/3_abc.txt", "job/4_\u{1b}alert.txt", "job/5_\u{2028}.txt",
    "C:/job/1_Run.txt", "job/ok/6_OK.txt",
  ]
  assert_eq(index_steps(files, None), ["job/ok/6_OK.txt"])
}

///|
test "step number is canonical decimal text with no machine integer limit" {
  for invalid in ["", "0", "02", "2.3", "+4", "-1", " 2", "３", "٣"] {
    assert_false(is_step_number(invalid))
  }
  assert_true(is_step_number("999999999999999999999999999999999"))
}
