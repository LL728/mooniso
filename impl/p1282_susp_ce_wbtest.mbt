// CE（Rock Ridge 续接区）读逻辑的回归：此前该分支零测试覆盖。
// 目标不是测 pycdlib，而是让 parse_susp 的 CE 分支真的被执行一次。

///|
fn put_u32_both(buf : FixedArray[Byte], offset : Int32, value : Int32) -> Unit {
  buf[offset] = (value & 0xFF).to_byte()
  buf[offset + 1] = ((value >> 8) & 0xFF).to_byte()
  buf[offset + 2] = ((value >> 16) & 0xFF).to_byte()
  buf[offset + 3] = ((value >> 24) & 0xFF).to_byte()
  buf[offset + 4] = ((value >> 24) & 0xFF).to_byte()
  buf[offset + 5] = ((value >> 16) & 0xFF).to_byte()
  buf[offset + 6] = ((value >> 8) & 0xFF).to_byte()
  buf[offset + 7] = (value & 0xFF).to_byte()
}

///|
/// 造一个 2 块的映像：第 0 块放 SUSP（含 CE 指向第 1 块），第 1 块放真正的 NM。
/// parse_susp 必须跟随 CE 读到 NM 里的名字。
fn ce_fixture() -> FixedArray[Byte] {
  let buf = FixedArray::make(2048 * 2, (0).to_byte())
  // 第 0 块偏移 0 起：RR 标记（5 字节）
  buf[0] = b'R'
  buf[1] = b'R'
  buf[2] = (5).to_byte()
  buf[3] = (1).to_byte()
  buf[4] = (1).to_byte()
  // CE 条目：28 字节，紧跟其后。CE 指向 block=1, offset=0, length=NM 条目长度
  buf[5] = b'C'
  buf[6] = b'E'
  buf[7] = (28).to_byte()
  buf[8] = (1).to_byte()
  put_u32_both(buf, 9, 1) // block
  put_u32_both(buf, 17, 0) // offset
  // 续接区里的 NM：名字 "ce-name.txt"（11 字节），NM 条目总长 5 + 11 = 16
  put_u32_both(buf, 25, 16)
  // 第 1 块偏移 0 起放 NM
  let nm = 2048
  buf[nm] = b'N'
  buf[nm + 1] = b'M'
  buf[nm + 2] = (16).to_byte()
  buf[nm + 3] = (1).to_byte()
  buf[nm + 4] = (0).to_byte()
  let name = "ce-name.txt"
  let chars = name.to_array()
  for i = 0; i < chars.length(); i = i + 1 {
    buf[nm + 5 + i] = chars[i].to_int().to_byte()
  }
  buf
}

///|
test "parse_susp follows a CE continuation area to read the name" {
  let buf = ce_fixture()
  let data = Bytes::from_array(buf[:])
  let area = sub_bytes(data, 0, 33)
  let info = parse_rock_ridge(data, 2048, area)
  assert_true(info.present)
  match info.name {
    Some(n) => assert_eq(n, "ce-name.txt")
    None => abort("CE 续接区未被跟随：name 为 None")
  }
}

///|
test "parse_susp ignores a CE pointing outside the image" {
  let buf = ce_fixture()
  // 把 CE 的块号改到映像之外
  put_u32_both(buf, 9, 9999)
  let data = Bytes::from_array(buf[:])
  let area = sub_bytes(data, 0, 33)
  let info = parse_rock_ridge(data, 2048, area)
  // 越界的 CE 必须被忽略（不崩溃），名字保持缺失
  assert_true(info.name is None)
}
