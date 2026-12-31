///|
/// Only named, bounded corpora can be requested by the benchmark worker.
#export_name("prepare")
pub fn prepare(label : String) -> @trials.Batch {
  let n = match label {
    "cosmos" | "cosmos-ordered" => 18192
    "sintel" | "sintel-ordered" => 21312
    "mixed" | "exception" | "irregular" | "excess" => 10000
    _ => abort("unknown data set")
  }
  let (input, expected) = @trials.corpus(n, label)
  @trials.Batch::new(input, expected)
}

///|
#export_name("lines")
pub fn lines(batch : @trials.Batch, reference : Bool) -> String {
  batch.lines(reference~)
}

///|
#export_name("methodAt")
pub fn method_at(step : Int32) -> String {
  guard! step >= 0 && step < 40
  @trials.method_at(step / 4, step % 4)
}

///|
#export_name("timeMs")
pub fn time_ms(batch : @trials.Batch, step : Int32) -> Double {
  batch.time_ms(method_at(step))
}
