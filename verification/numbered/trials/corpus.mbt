///|
/// Construct the independent numeric order before applying a permutation.
pub fn corpus(n : Int32, label : String) -> (Array[String], Array[String]) {
  let expected = Array::makei(n, i => {
    let padded = (1000000 + i).to_string()
    match label {
      "short" => "f\{i}"
      "frames" | "ordered" => "shot03/frame_\{padded[1:]}.exr"
      "sintel" | "sintel-ordered" => {
        let frame = (100000001 + i).to_string()
        "sintel/sintel-4k-tiff16/\{frame[1:]}.tif"
      }
      "cosmos" | "cosmos-ordered" =>
        "cosmoslaundromat/Cosmos_Laundromat_1-2k24p-HDR_P3PQ-exr/CosmosLaundromat_2k24p_HDR_P3PQ_\{padded[2:]}.exr"
      "sparse" => "item\{i * 9999}.bin"
      "widths" => if i % 2 == 0 { "img\{i / 2}" } else { "img0\{i / 2}" }
      "deep" =>
        "archive2026/show17/season2/episode12/camera3/take4/frame\{i}.png"
      "mixed" | "mixed-ordered" => "dir\{i/100}/file\{i%100}.txt"
      "timeline" =>
        "片场🐇/s\{i/2000}/e\{i/200%10}/镜头\{i/20%10}/cam\{i/10%2}/f\{i%10}.exr"
      "version" => "v\{i/1000}.\{i/10%100}.\{i%10}"
      "remote" => "rack\{(i/100)*9977777}/id\{(i%100)*9999999}.png"
      // Order by the pair's values first, then the width of each field.
      "padding" => {
        let a = if i % 4 >= 2 { "0" } else { "" }
        let b = if i % 2 == 1 { "0" } else { "" }
        "d\{a}\{i/200}/f\{b}\{i/4%50}"
      }
      "first" => if i == 0 { ".DS_Store" } else { "name\{i}.tif" }
      "center" => if i == n - 1 { "z-readme.md" } else { "file\{i}" }
      "sidecars" | "excess" => {
        let count = if label == "sidecars" { n / 250 } else { n / 25 }
        if i < count {
          ".note\{i}.md"
        } else {
          "dir\{i/100}/file\{i%100}.txt"
        }
      }
      "embedded" => {
        let suffix = if i % 250 == 0 { "png" } else { "exr" }
        "stage\{i/100}/img\{i%100}.\{suffix}"
      }
      "pairs" | "pairs-ordered" => {
        let ext = if i % 2 == 0 { "exr" } else { "json" }
        "clip\{i/2}.\{ext}"
      }
      "captions" => {
        let languages = [
          "ar", "de", "en", "es", "fi", "fr", "hi", "id", "it", "ja", "ko", "nl",
          "pl", "pt", "ru", "sv", "th", "tr", "vi", "zh",
        ]
        "shot\{i / 20}.\{languages[i % 20]}.srt"
      }
      "distinct" | "directory" | "two-ids" | "foreign" | "late-text" => {
        let suffix = ["exr", "json", "png", "txt", "xml"][i % 5]
        match label {
          "directory" =>
            "客户/剪辑2026/season9/episode11/exports/seq73/shot\{i/5}/f17.\{suffix}"
          "two-ids" => "clip\{i / (n/2)}/frame\{i / 5}.\{suffix}"
          "foreign" => {
            let head = ["alpha", "beta", "delta", "gamma", "theta"][i / (n / 5)]
            "\{head}\{i}.\{suffix}"
          }
          "late-text" =>
            if i == n - 1 {
              "z-last"
            } else {
              "clip\{i/5}.\{suffix}"
            }
          _ => "asset\{i*99999}-rev\{i%17}.\{suffix}"
        }
      }
      "diverse" | "diverse-ordered" | "diverse-near" | "diverse-padded" => {
        let ext = match i % 5 {
          0 => "exr"
          1 => "json"
          2 => "png"
          3 => "txt"
          _ => "xml"
        }
        if label == "diverse-padded" {
          let sequence = (1000000 + i / 5).to_string()
          "clip\{sequence[1:]}.\{ext}"
        } else {
          "clip\{i/5}.\{ext}"
        }
      }
      "quartet" | "fifth" => {
        let ext = match i % 4 {
          0 => "exr"
          1 => "json"
          2 => "png"
          _ => "txt"
        }
        if label == "fifth" && i == n - 1 {
          "z0"
        } else {
          "clip\{i/4}.\{ext}"
        }
      }
      "irregular" => if i < n / 2 { "a\{i}/frame1" } else { "d\{i}/raw" }
      "exception" =>
        if i == n - 1 {
          "z-end"
        } else {
          "dir\{i/100}/file\{i%100}.txt"
        }
      "late" => if i == n - 1 { "z-end" } else { "name\{i}" }
      _ => abort("unknown data set")
    }
  })
  // 7919 is coprime to all fixed sizes. Keep the outlier away
  // from the three early probes so this measures the late-exception path.
  let input = if label == "ordered" ||
    label == "diverse-near" ||
    label.has_suffix("-ordered") {
    expected.copy()
  } else {
    Array::makei(n, i => expected[(i * 7919 + 37) % n])
  }
  if label == "first" {
    input.swap(0, input.search(".DS_Store").unwrap())
  }
  if label == "center" {
    input.swap(n / 2, input.search("z-readme.md").unwrap())
  }
  if label == "late" || label == "exception" {
    let last = input.search("z-end").unwrap()
    input.swap(last, n - 2)
  }
  if label == "late-text" {
    input.swap(input.search("z-last").unwrap(), n - 2)
  }
  if label == "diverse-near" {
    input.swap(n - 6, n - 5)
  }
  if label == "fifth" {
    input.swap(input.search("z0").unwrap(), n - 2)
  }
  (input, expected)
}
