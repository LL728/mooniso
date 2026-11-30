///|
test "PROBE malformed boot catalog handling" {
  let b = IsoBuilder::new()
  b.add_file("/boot.bin", bytes_of([b'b']))
  b.boot_image("/boot.bin", 4, 0)
  let img = IsoImage::open(b.build())
  let info = img.boot_info()
  match info {
    Some(i) =>
      println(
        "原始: platform=" +
        i.platform_id.to_string() +
        " sectors=" +
        i.sector_count.to_string(),
      )
    None => println("原始: None")
  }
}
