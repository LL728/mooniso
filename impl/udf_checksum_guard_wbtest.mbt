// 审计发现：UDF 描述符的 tag 校验和此前只在 anchor 处检查，其余五处只看 id。
// 这些用例保证「读坏了会报错」，而不是把损坏映像当正常数据读出来。

///|
fn corrupt_tag_checksum(buf : FixedArray[Byte], block : Int32) -> Unit {
  // tag 的第 4 字节是校验和：加 1 使其不再匹配
  let at = block * 2048 + 4
  buf[at] = ((buf[at].to_uint().reinterpret_as_int() + 1) & 0xFF).to_byte()
}

///|
test "udf rejects a file set descriptor with a broken tag checksum" {
  let buf = udf_fixture()
  corrupt_tag_checksum(buf, 310)
  let failed = try {
    let _ = UdfImage::open(Bytes::from_array(buf[:]))
    false
  } catch {
    BadDescriptor(_) => true
    _ => false
  }
  assert_true(failed)
}

///|
test "udf rejects a file entry with a broken tag checksum" {
  let buf = udf_fixture()
  corrupt_tag_checksum(buf, 330)
  let failed = try {
    let image = UdfImage::open(Bytes::from_array(buf[:]))
    let _ = image.file_size("/F.BIN")
    false
  } catch {
    BadDescriptor(_) => true
    _ => false
  }
  assert_true(failed)
}

///|
test "udf rejects a directory FID with a broken tag checksum" {
  let buf = udf_fixture()
  corrupt_tag_checksum(buf, 321)
  let failed = try {
    let image = UdfImage::open(Bytes::from_array(buf[:]))
    let _ = image.list_dir("/")
    false
  } catch {
    BadDescriptor(_) => true
    _ => false
  }
  assert_true(failed)
}

///|
test "udf rejects a FID whose file identifier length runs past the directory data" {
  let buf = udf_fixture()
  // 目录数据本身只有 40 字节，而 l_fi = 255 必然越过它
  put_le32(buf, 320 * 2048 + 176, 40)
  put_le64(buf, 320 * 2048 + 56, 40L)
  buf[321 * 2048 + 19] = (255).to_byte()
  let failed = try {
    let image = UdfImage::open(Bytes::from_array(buf[:]))
    let _ = image.list_dir("/")
    false
  } catch {
    BadDescriptor(_) | Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "udf rejects a FID whose implementation use length runs past the record" {
  let buf = udf_fixture()
  // l_iu = 0xFFFF，记录长度字段只有 2 字节，必然越界
  put_le16(buf, 321 * 2048 + 36, 0xFFFF)
  let failed = try {
    let image = UdfImage::open(Bytes::from_array(buf[:]))
    let _ = image.list_dir("/")
    false
  } catch {
    BadDescriptor(_) | Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "udf still reads a sound image after the checksum guards" {
  let image = UdfImage::open(Bytes::from_array(udf_fixture()[:]))
  assert_eq(image.file_size("/F.BIN"), 8L)
  assert_eq(image.list_dir("/").length(), 1)
}
