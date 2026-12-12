// 负例测试：把一张好映像改坏，确认错误被明确识别（而不是静默读出错数据）。

///|
/// 生成一张最小好映像。
fn good_image() -> Bytes raise IsoError {
  let builder = IsoBuilder::new()
  builder.volume_id("NEGATIVE")
  builder.add_file("/hello.txt", bytes_of([b'h', b'i']))
  builder.add_directory("/Docs")
  builder.add_file("/Docs/note.txt", bytes_of([b'n']))
  builder.build()
}

///|
fn mutate(data : Bytes, offset : Int32, value : Byte) -> Bytes {
  let out = FixedArray::make(data.length(), b'\x00')
  for i = 0; i < data.length(); i = i + 1 {
    out[i] = data[i]
  }
  out[offset] = value
  Bytes::from_array(out[:])
}

///|
test "truncated image is rejected" {
  let full = good_image()
  let cut = sub_bytes(full, 0, 16 * 2048)
  let failed = try {
    let _ = IsoImage::open(cut)
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "wrong signature is rejected" {
  let full = good_image()
  // PVD 的 "CD001" 魔数在扇区 16 的偏移 1..5
  let broken = mutate(full, 16 * 2048 + 1, b'X')
  let failed = try {
    let _ = IsoImage::open(broken)
    false
  } catch {
    BadSignature => true
    _ => false
  }
  assert_true(failed)
}

///|
test "inconsistent both-endian volume size is rejected" {
  let full = good_image()
  // 卷空间大小的 both-endian 字段：偏移 80 起 8 字节，改大端那半
  let broken = mutate(full, 16 * 2048 + 84, b'\x7F')
  let failed = try {
    let _ = IsoImage::open(broken)
    false
  } catch {
    BadBothEndian => true
    _ => false
  }
  assert_true(failed)
}

///|
test "directory record with impossible length is rejected" {
  let full = good_image()
  let image = IsoImage::open(full)
  // 根目录数据块的第一个字节就是 "." 记录的长度；改成 5 触发非法长度
  let broken = mutate(full, image.root().extent * 2048, b'\x05')
  let failed = try {
    let _ = IsoImage::open(broken).list_dir("/")
    false
  } catch {
    BadDirectoryRecord(_) => true
    _ => false
  }
  assert_true(failed)
}

///|
test "reading past a truncated image is rejected" {
  let full = good_image()
  let image = IsoImage::open(full)
  let entry = image.find_record("/hello.txt")
  // 把映像截断到文件内容所在扇区之前，读取时必须报 Truncated
  let cut = sub_bytes(full, 0, entry.extent * 2048)
  let failed = try {
    let _ = IsoImage::open(cut).read_file("/hello.txt")
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
fn patch_bytes(data : Bytes, offset : Int32, values : Array[Int32]) -> Bytes {
  let out = FixedArray::make(data.length(), (0).to_byte())
  for i = 0; i < data.length(); i = i + 1 {
    out[i] = data[i]
  }
  for i = 0; i < values.length(); i = i + 1 {
    out[offset + i] = values[i].to_byte()
  }
  Bytes::from_array(out[:])
}

///|
/// 根目录 extent 在 32 位乘法下会回绕：回绕后仍可能落在映像内，
/// 从而绕过「声明容量必须落在实际数据范围内」这道守卫。
test "root extent that overflows 32 bit block math is rejected" {
  let full = good_image()
  // PVD 偏移 156 是根目录记录；extent 是 both-endian 32 位，位于记录偏移 2..10
  let at = 16 * 2048 + 156 + 2
  // 0x7FFFFFFF：小端 FF FF FF 7F，大端 7F FF FF FF
  let broken = patch_bytes(full, at, [255, 255, 255, 127, 127, 255, 255, 255])
  let failed = try {
    let _ = IsoImage::open(broken)
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "truncated in the middle of the primary descriptor is rejected" {
  let full = good_image()
  // PVD 从第 16 块开始；只保留 100 字节，字段读到一半就应当报 Truncated。
  let cut = sub_bytes(full, 0, 16 * 2048 + 100)
  let failed = try {
    let _ = IsoImage::open(cut)
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "root extent beyond the image is rejected with Truncated" {
  let full = good_image()
  // 根目录 extent 改成 4096 块（映像只有 24 块）；打开或列目录都必须报 Truncated。
  let broken = patch_bytes(full, 16 * 2048 + 156 + 2, [0, 16, 0, 0, 0, 0, 16, 0])
  let failed = try {
    let image = IsoImage::open(broken)
    let _ = image.list_dir("/")
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "udf rejects an extended file entry (tag 266) with UnsupportedLayout" {
  let buf = udf_fixture()
  // 把文件 F.BIN 的 ICB 从 File Entry(261) 改成 Extended File Entry(266)，
  // 并重算 tag 校验和；解析器必须报具体布局名，而不是继续按 261 读。
  put_tag(buf, 330 * 2048, 266)
  let reason = try {
    let image = UdfImage::open(Bytes::from_array(buf[:]))
    let _ = image.file_size("/F.BIN")
    "opened"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_eq(reason, "udf-extended-file-entry")
}

///|
test "SUSP entry whose length runs past the area is rejected with Truncated" {
  // 条目声称 length=20，但 area 只剩 10 字节：这是截断，必须报错。
  // 之前的实现会 break（静默丢弃剩余条目），调用方会以为 RR 名不存在。
  let buf : Array[Byte] = []
  buf.push(b'R')
  buf.push(b'R')
  buf.push((20).to_byte())
  buf.push((1).to_byte())
  for _ in 0..<6 {
    buf.push(b'\x00')
  }
  let area = bytes_of(buf)
  assert_eq(area.length(), 10)
  let failed = try {
    let _ = parse_rock_ridge(Bytes::make(0, b'\x00'), 2048, area)
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}

///|
test "SUSP entry length 0 and length 3 still end the stream quietly" {
  // len 不足 4 是填充/流结束的常规标记，不能升级成错误
  let area1 = bytes_of([b'R', b'R', b'\x00', b'\x01'])
  let info1 = parse_rock_ridge(Bytes::make(0, b'\x00'), 2048, area1)
  assert_true(info1.name is None)
  let area2 = bytes_of([b'R', b'R', b'\x03', b'\x01'])
  let info2 = parse_rock_ridge(Bytes::make(0, b'\x00'), 2048, area2)
  assert_true(info2.name is None)
}

///|
test "malformed SUSP PX entry with no payload is rejected with Truncated" {
  // PX 的 length=4 表示没有 8 字节 both-endian mode；解析必须报 Truncated。
  let area = bytes_of([b'P', b'X', b'\x04', b'\x01'])
  let failed = try {
    let _ = parse_rock_ridge(Bytes::make(0, b'\x00'), 2048, area)
    false
  } catch {
    Truncated => true
    _ => false
  }
  assert_true(failed)
}
