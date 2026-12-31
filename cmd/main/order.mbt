///|
priv suberror OrderViolation {
  OrderViolation(Int32, String)
}

///|
/// Keep one previous line across all files. Line numbering starts at 1.
priv struct OrderCheck {
  cfg : CliConfig
  mut number : Int32
  mut previous : String?
}

///|
fn OrderCheck::new(cfg : CliConfig) -> OrderCheck {
  { cfg, number: 0, previous: None, }
}

///|
fn OrderCheck::accept(
  self : OrderCheck,
  line : String,
) -> Unit raise OrderViolation {
  self.number += 1
  if self.previous is Some(prev) {
    let order = self.cfg.compare_line(prev, line)
    if order > 0 {
      raise OrderViolation(self.number, "out of order")
    }
    if order == 0 && self.cfg.unique {
      raise OrderViolation(self.number, "duplicate")
    }
  }
  self.previous = Some(line)
}

///|
/// Stable sorting puts the earliest original spelling first within each
/// equivalence class. Compact in place without constructing a second list.
fn CliConfig::sort_lines(self : CliConfig, lines : Array[String]) -> Unit {
  if self.mode == Plain {
    @moon_natsort.sort_in_place(lines, opts=self.opts)
  } else {
    @moon_natsort.sort_paths_in_place(
      lines,
      basename=self.mode == Basename,
      opts=self.opts,
    )
  }
  if !self.unique || lines.is_empty() {
    return
  }
  let mut kept = 1
  for i in 1..<lines.length() {
    if self.compare_line(lines[kept - 1], lines[i]) != 0 {
      lines[kept] = lines[i]
      kept += 1
    }
  }
  lines.truncate(kept)
}
