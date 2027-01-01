///|
/// Return source row IDs in display order. An ID is the original index in
/// this immutable snapshot. Two rows may have exactly the same filename.
pub fn row_order(
  names : Array[String],
  descending~ : Bool = false,
) -> Array[Int32] {
  let ids = Array::makei(names.length(), i => i)
  @nat.sorted_by_key(ids, id => names[id], opts=@nat.Options::new(descending~))
}
