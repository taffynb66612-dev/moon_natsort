///|
/// Demo entry point. The full CLI (stdin, files, flags) is planned in
/// COMMIT_PLAN.md; for now this prints a natural-sorted sample list.
fn main {
  let files = ["file10.txt", "file2.txt", "file1.txt", "img12.png", "img3.png"]
  for f in @moon_natsort.sorted(files) {
    println(f)
  }
}
