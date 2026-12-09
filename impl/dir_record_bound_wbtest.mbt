///|
/// 目录记录长度被改成 255（把后续记录吞进本条记录）时，读取必须报结构损坏，
/// 不能静默返回空列表。
test "list_dir rejects a directory record length beyond the sector" {
  let builder = IsoBuilder::new()
  builder.add_file("/a.txt", bytes_of([b'a']))
  let bytes = builder.build()
  let buf = FixedArray::make(bytes.length(), (0).to_byte())
  for i = 0; i < bytes.length(); i = i + 1 {
    buf[i] = bytes[i]
  }
  // 根目录 extent 在 PVD 偏移 156 + 2（both-endian 的 LE 半）
  let pvd = 16 * 2048
  let root_extent = buf[pvd + 158].to_uint().reinterpret_as_int() |
    (buf[pvd + 159].to_uint().reinterpret_as_int() << 8) |
    (buf[pvd + 160].to_uint().reinterpret_as_int() << 16) |
    (buf[pvd + 161].to_uint().reinterpret_as_int() << 24)
  buf[root_extent * 2048] = (255).to_byte()
  let image = IsoImage::open(Bytes::from_array(buf[:]))
  let failed = try {
    let _ = image.list_dir("/")
    false
  } catch {
    BadDescriptor(_) => true
    _ => false
  }
  assert_true(failed)
}
