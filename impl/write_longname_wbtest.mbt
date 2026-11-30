///|
/// 关闭 Rock Ridge 后，长名字不再因 NM 条目撑爆 255 字节记录。
/// 这是 CLI --no-rr 背后的库层行为。
test "rock_ridge off lets long names build by truncating at the ISO layer" {
  let mut long = "x"
  for i = 0; i < 99; i = i + 1 {
    long = long + "x"
  }
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.rock_ridge(false)
  builder.name_level(3)
  builder.add_file("/" + long + ".txt", bytes_of([b'a']))
  // 不应抛 iso9660-record-too-long
  let image = IsoImage::open(builder.build())
  let entries = image.list_dir("/")
  assert_eq(entries.length(), 1)
}

///|
/// 开着 Rock Ridge 时，同一个长名必须显式拒绝（不静默截断原名）。
test "rock_ridge on rejects a name that would overflow the record" {
  let mut long = "x"
  for i = 0; i < 99; i = i + 1 {
    long = long + "x"
  }
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.rock_ridge(true)
  builder.name_level(3)
  builder.add_file("/" + long + ".txt", bytes_of([b'a']))
  let code = try {
    let _ = builder.build()
    "built"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_true(code.has_prefix("iso9660-record-too-long"))
  // 提示必须指向真实可用的开关
  assert_true(code.contains("--no-rr"))
}
