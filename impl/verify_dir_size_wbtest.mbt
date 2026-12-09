///|
/// 无 Joliet 时没有第二棵树可交叉计数，必须靠“记录跨出声明区”本身发现：
/// 根目录实际需要 2 个扇区，PVD 却只声明 1024 字节。
test "validate detects a record crossing the declared directory end" {
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.volume_id("TRUNCATED2")
  for i = 0; i < 20; i = i + 1 {
    builder.add_file("/f" + i.to_string() + ".txt", Bytes::make(1, b'x'))
  }
  let bytes = builder.build()
  let buf = FixedArray::make(bytes.length(), (0).to_byte())
  for i = 0; i < bytes.length(); i = i + 1 {
    buf[i] = bytes[i]
  }
  let pvd = 16 * 2048
  let declared : Int32 = 1024
  buf[pvd + 166] = (declared & 0xFF).to_byte()
  buf[pvd + 167] = ((declared >> 8) & 0xFF).to_byte()
  buf[pvd + 168] = ((declared >> 16) & 0xFF).to_byte()
  buf[pvd + 169] = ((declared >> 24) & 0xFF).to_byte()
  buf[pvd + 170] = ((declared >> 24) & 0xFF).to_byte()
  buf[pvd + 171] = ((declared >> 16) & 0xFF).to_byte()
  buf[pvd + 172] = ((declared >> 8) & 0xFF).to_byte()
  buf[pvd + 173] = (declared & 0xFF).to_byte()
  let image = IsoImage::open(Bytes::from_array(buf[:]))
  let report = image.validate()
  let mut found = false
  for problem in report.problems {
    if problem.contains("目录声明大小") {
      found = true
    }
  }
  assert_true(found)
}

///|
/// 把 PVD 中根目录声明的 data length 改小，但根目录数据仍保留 2 个扇区：
/// verify 必须发现声明大小不足，不能继续只按声明区读取。
test "validate detects a root directory declared smaller than its records" {
  let builder = IsoBuilder::new()
  builder.volume_id("TRUNCATED")
  for i = 0; i < 20; i = i + 1 {
    builder.add_file("/f" + i.to_string() + ".txt", Bytes::make(1, b'x'))
  }
  let bytes = builder.build()
  let buf = FixedArray::make(bytes.length(), (0).to_byte())
  for i = 0; i < bytes.length(); i = i + 1 {
    buf[i] = bytes[i]
  }
  let pvd = 16 * 2048
  // PVD 的根目录记录固定从偏移 156 开始；size 字段在记录 +10（both-endian）
  let declared : Int32 = 2048
  buf[pvd + 166] = (declared & 0xFF).to_byte()
  buf[pvd + 167] = ((declared >> 8) & 0xFF).to_byte()
  buf[pvd + 168] = ((declared >> 16) & 0xFF).to_byte()
  buf[pvd + 169] = ((declared >> 24) & 0xFF).to_byte()
  buf[pvd + 170] = ((declared >> 24) & 0xFF).to_byte()
  buf[pvd + 171] = ((declared >> 16) & 0xFF).to_byte()
  buf[pvd + 172] = ((declared >> 8) & 0xFF).to_byte()
  buf[pvd + 173] = (declared & 0xFF).to_byte()
  let image = IsoImage::open(Bytes::from_array(buf[:]))
  let report = image.validate()
  let mut found = false
  for problem in report.problems {
    if problem.contains("目录声明大小") ||
      problem.contains("条目数不一致") {
      found = true
    }
  }
  assert_true(found)
}
