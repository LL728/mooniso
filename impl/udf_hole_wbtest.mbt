// UDF 读取的正确性回归：AD 类型 1（已分配未记录=空洞）与短 extent。
// 这两类都会导致「读出的字节少于声明长度却报成功」或「后续区间偏移前移」。

///|
/// 把文件 FE 改写成两段：前 4 字节是空洞（AD 类型 1），后 4 字节是块 340 的 ABCD。
/// 信息长度 8 必须由「空洞 4 + 数据 4」共同覆盖。
fn hole_fixture() -> FixedArray[Byte] {
  let buf = udf_fixture()
  let fe = 330 * 2048
  put_le32(buf, fe + 56, 8)
  put_le32(buf, fe + 60, 0)
  put_le32(buf, fe + 168, 0) // l_ea
  put_le32(buf, fe + 172, 16) // l_ad = 两个短 AD
  // AD0：kind=1（空洞），长度 4，位置无关
  put_le32(buf, fe + 176, 4)
  buf[fe + 176 + 3] = (0x40).to_byte()
  put_le32(buf, fe + 180, 0)
  // AD1：kind=0，长度 4，位置块 340
  put_le32(buf, fe + 184, 4)
  put_le32(buf, fe + 188, 340)
  buf
}

///|
test "hole extent keeps data offset and zero fills" {
  let image = UdfImage::open(Bytes::from_array(hole_fixture()[:]))
  assert_eq(image.file_size("/F.BIN"), 8L)
  let data = image.read_file("/F.BIN")
  // 修复前：空洞段被丢掉，返回 4 字节且在旧代码里静默成功
  assert_eq(data.length(), 8)
  assert_eq(data[0], b'\x00')
  assert_eq(data[3], b'\x00')
  // 数据段必须仍在逻辑偏移 4..8，而不是被前移
  assert_eq(data[4], b'A')
  assert_eq(data[7], b'D')
  // 区间读取：偏移 4 起应拿到 ABCD
  let tail = image.read_range("/F.BIN", 4L, 4)
  assert_eq(tail.length(), 4)
  assert_eq(tail[0], b'A')
  assert_eq(tail[3], b'D')
  // 偏移 2 横跨空洞与数据边界：2 字节空洞 + 2 字节数据
  let mid = image.read_range("/F.BIN", 2L, 4)
  assert_eq(mid.length(), 4)
  assert_eq(mid[0], b'\x00')
  assert_eq(mid[1], b'\x00')
  assert_eq(mid[2], b'A')
  assert_eq(mid[3], b'B')
}

///|
/// 声明的信息长度大于分配描述符覆盖范围：必须显式失败，不能返回截短数据。
test "declared size larger than extents fails instead of short read" {
  let buf = udf_fixture()
  put_le32(buf, 330 * 2048 + 56, 12) // 声明 12 字节，实际只有 8
  put_le32(buf, 330 * 2048 + 60, 0)
  let image = UdfImage::open(Bytes::from_array(buf[:]))
  let truncated = try {
    let _ = image.read_file("/F.BIN")
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(truncated)
}
