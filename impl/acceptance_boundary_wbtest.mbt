// 验收边界用例：空目录、单文件、2048 边界、多 extent 2/3 段、路径表 254/256 字节。
//
// 这些用例只断言具体值，不做“能跑通”式 smoke test。路径表总长恒为偶数：
// 根记录 10 字节，每条子目录记录 8 + len_di + 偶数补齐；因此 255 字节不可达，
// 最近的边界是 254 / 256，两者都必须被接受。

///|
fn build_plain(names : Array[String]) -> Bytes raise IsoError {
  let b = IsoBuilder::new()
  b.joliet(false)
  b.rock_ridge(false)
  for name in names {
    b.add_directory("/" + name)
  }
  b.build()
}

///|
fn pvd_le32(data : Bytes, offset : Int32) -> Int32 raise IsoError {
  let r = ByteReader::new(data)
  r.seek(16 * 2048 + offset)
  r.read_u32_le()
}

///|
test "empty directory lists zero entries and validates clean" {
  let data = build_plain(["EMPTY"])
  let image = IsoImage::open(data)
  let entries = image.list_dir("/EMPTY")
  assert_eq(entries.length(), 0)
  let mut found_dir = false
  for e in image.walk("/") {
    if e.path == "/EMPTY" && e.is_dir {
      found_dir = true
    }
  }
  assert_true(found_dir)
  assert_eq(image.validate().problems.length(), 0)
}

///|
fn patterned_bytes(n : Int32) -> Bytes {
  let arr = FixedArray::make(n, b'\x00')
  for i = 0; i < n; i = i + 1 {
    arr[i] = (i % 251).to_byte()
  }
  Bytes::from_array(arr[:])
}

///|
fn build_one_file(n : Int32) -> Bytes raise IsoError {
  let b = IsoBuilder::new()
  b.joliet(false)
  b.rock_ridge(false)
  b.add_file("/F.BIN", patterned_bytes(n))
  b.build()
}

///|
test "file of exactly 2048 bytes ends on a block boundary without extra bytes" {
  let data = build_one_file(2048)
  let image = IsoImage::open(data)
  let entries = image.list_dir("/")
  assert_eq(entries.length(), 1)
  assert_eq(entries[0].name, "F.BIN")
  assert_eq(entries[0].size, 2048)
  let body = image.read_file("/F.BIN")
  assert_eq(body.length(), 2048)
  assert_eq(body[0], (0).to_byte())
  assert_eq(body[2047], (2047 % 251).to_byte())
}

///|
test "file of 2049 bytes crosses one 2048 boundary and range reads stay exact" {
  let data = build_one_file(2049)
  let image = IsoImage::open(data)
  let entries = image.list_dir("/")
  assert_eq(entries[0].size, 2049)
  assert_eq(image.read_file("/F.BIN").length(), 2049)
  let pair = image.read_range("/F.BIN", 2047, 2)
  assert_eq(pair.length(), 2)
  assert_eq(pair[0], (2047 % 251).to_byte())
  assert_eq(pair[1], (2048 % 251).to_byte())
  assert_eq(image.read_range("/F.BIN", 2048, 1).length(), 1)
}

///|
test "duplicate add_file reports iso9660-duplicate-path with the path" {
  let b = IsoBuilder::new()
  b.add_file("/A.TXT", bytes_of([b'a']))
  let reason = try {
    b.add_file("/A.TXT", bytes_of([b'b']))
    "no-error"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_true(reason.contains("iso9660-duplicate-path"))
  assert_true(reason.contains("/A.TXT"))
}

///|
test "case-only name collision without rock ridge reports iso9660-name-collision" {
  let b = IsoBuilder::new()
  b.rock_ridge(false)
  b.joliet(false)
  b.add_file("/a.txt", bytes_of([b'a']))
  let reason = try {
    b.add_file("/A.TXT", bytes_of([b'b']))
    "no-error"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_true(reason.contains("iso9660-name-collision"))
  assert_true(reason.contains("/A.TXT"))
}

///|
fn eight_char_names() -> Array[String] {
  [
    "AAAAAAAA", "BBBBBBBB", "CCCCCCCC", "DDDDDDDD", "EEEEEEEE", "FFFFFFFF", "GGGGGGGG",
    "HHHHHHHH", "IIIIIIII", "JJJJJJJJ", "KKKKKKKK", "LLLLLLLL", "MMMMMMMM", "NNNNNNNN",
  ]
}

///|
fn put_root_pathtable(data : FixedArray[Byte], block : Int32) -> Unit {
  data[block * 2048 + 0] = b'\x01'
  data[block * 2048 + 1] = b'\x00'
  data[block * 2048 + 2] = b'\x01'
  data[block * 2048 + 3] = b'\x00'
  data[block * 2048 + 4] = b'\x00'
  data[block * 2048 + 5] = b'\x00'
  data[block * 2048 + 6] = b'\x01'
  data[block * 2048 + 7] = b'\x00'
  data[block * 2048 + 8] = b'\x00'
}

///|
/// 3 段多 extent：SEG.BIN 的记录尺寸 2 + 2 + 1，内容按 extent 顺序拼接。
fn three_segment_image() -> IsoImage {
  let data = FixedArray::make(7 * 2048, b'\x00')
  let records : Array[Byte] = []
  for rec in make_record_flags([b'\x00'], true, 1, 2048, 0) {
    records.push(rec)
  }
  for rec in make_record_flags([b'\x01'], true, 1, 2048, 0) {
    records.push(rec)
  }
  let name = [b'S', b'E', b'G', b'.', b'B', b'I', b'N', b';', b'1']
  for rec in make_record_flags(name, false, 2, 2, 0x80) {
    records.push(rec)
  }
  for rec in make_record_flags(name, false, 3, 2, 0x80) {
    records.push(rec)
  }
  for rec in make_record_flags(name, false, 4, 1, 0) {
    records.push(rec)
  }
  for i = 0; i < records.length(); i = i + 1 {
    data[2048 + i] = records[i]
  }
  data[2 * 2048 + 0] = b'\x10'
  data[2 * 2048 + 1] = b'\x11'
  data[3 * 2048 + 0] = b'\x20'
  data[3 * 2048 + 1] = b'\x21'
  data[4 * 2048 + 0] = b'\x30'
  // L 路径表（小端）+ M 路径表（大端）：各一条根目录记录，共 10 字节。
  put_root_pathtable(data, 5)
  put_root_pathtable(data, 6)
  IsoImage::{
    data: Bytes::from_array(data[:]),
    volume_id: "SEG3",
    block_size: 2048,
    volume_space_size: 7,
    root: DirectoryRecord::{
      extent: 1,
      size: 2048,
      flags: 2,
      name: "",
      date: date_fixture(),
      system_use: Bytes::make(0, b'\x00'),
      posix_mode: None,
      symlink_target: None,
    },
    joliet_root: None,
    joliet_level: 0,
    rock_ridge: false,
    path_table_l_lba: 5,
    path_table_m_lba: 6,
    path_table_size: 10,
  }
}

///|
test "three multi-extent segments merge to one entry and concatenate in order" {
  let image = three_segment_image()
  let entries = image.list_dir("/")
  assert_eq(entries.length(), 1)
  assert_eq(entries[0].name, "SEG.BIN")
  assert_eq(entries[0].size, 5)
  assert_eq(entries[0].is_multi_extent(), false)
  let body = image.read_file("/seg.bin")
  assert_eq(body.length(), 5)
  assert_eq(body[0], b'\x10')
  assert_eq(body[1], b'\x11')
  assert_eq(body[2], b'\x20')
  assert_eq(body[3], b'\x21')
  assert_eq(body[4], b'\x30')
}

///|
test "path table of exactly 254 bytes is accepted" {
  let names = eight_char_names()
  names.push("O")
  names.push("P")
  let data = build_plain(names)
  assert_eq(pvd_le32(data, 132), 254)
  let image = IsoImage::open(data)
  assert_eq(image.path_table().length(), 17)
  assert_eq(image.validate().problems.length(), 0)
}

///|
test "path table of exactly 256 bytes is accepted" {
  let names = eight_char_names()
  names.push("O")
  names.push("PPP")
  let data = build_plain(names)
  assert_eq(pvd_le32(data, 132), 256)
  let image = IsoImage::open(data)
  assert_eq(image.path_table().length(), 17)
  assert_eq(image.validate().problems.length(), 0)
}
