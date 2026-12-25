///|
test "empty before all zeros" {
  assert_eq(@moon_natsort.compare("", "000").compare(0), -1)
}

///|
test "empty before emoji" {
  assert_eq(@moon_natsort.compare("", "😀").compare(0), -1)
}

///|
test "equal numeric runs" {
  assert_eq(@moon_natsort.compare("007", "007").compare(0), 0)
}

///|
test "pure numbers by magnitude" {
  assert_eq(@moon_natsort.compare("99", "100").compare(0), -1)
}

///|
test "zero before padded zero" {
  assert_eq(@moon_natsort.compare("0", "0000").compare(0), -1)
}

///|
test "all zero before one" {
  assert_eq(@moon_natsort.compare("000", "1").compare(0), -1)
}

///|
test "leading number before letter" {
  assert_eq(@moon_natsort.compare("9z", "a1").compare(0), -1)
}

///|
test "punctuation before numeric prefix" {
  assert_eq(@moon_natsort.compare("!z", "1").compare(0), -1)
}

///|
test "suffix overrides padding" {
  assert_eq(@moon_natsort.compare("a01b", "a1z").compare(0), -1)
}

///|
test "shorter sequence overrides padding" {
  assert_eq(@moon_natsort.compare("a01", "a1b").compare(0), -1)
}

///|
test "first padding difference wins" {
  assert_eq(@moon_natsort.compare("a1b002", "a01b2").compare(0), -1)
}

///|
test "Chinese chapter" {
  assert_eq(@moon_natsort.compare("第3章", "第12章").compare(0), -1)
}

///|
test "supplementary character around digits" {
  assert_eq(@moon_natsort.compare("😀9🐱", "😀10🐱").compare(0), -1)
}

///|
test "fullwidth digits are text" {
  assert_eq(@moon_natsort.compare("第１０", "第２").compare(0), -1)
}

///|
test "Arabic Indic digits are text" {
  assert_eq(@moon_natsort.compare("١٠", "٢").compare(0), -1)
}

///|
test "mixed scripts" {
  assert_eq(@moon_natsort.compare("图2a10", "图2a11").compare(0), -1)
}

///|
test "thousands of significant digits" {
  let buf = StringBuilder()
  for _ in 0..<4096 {
    buf.write_char('9')
  }
  let n = buf.to_string()
  assert_true(@moon_natsort.compare(n, "1" + n) < 0)
  assert_true(@moon_natsort.compare(n + "1", n + "2") < 0)
  assert_true(@moon_natsort.compare(n, "00" + n) < 0)
}
