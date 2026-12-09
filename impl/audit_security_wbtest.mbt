// 审计发现的四个缺陷的回归：解压路径穿越、verify 退出码、目录 . / .. 缺失、builder 接受 ..

///|
fn entry_of(path : String) -> WalkEntry {
  WalkEntry::{ path, is_dir: false, is_symlink: false, size: 1, }
}

///|
test "extract path guard accepts ordinary member names" {
  assert_true(entry_of("/a.txt").is_safe_extract_path())
  assert_true(entry_of("/sub/b.txt").is_safe_extract_path())
  assert_true(entry_of("/中文/名字.txt").is_safe_extract_path())
}

///|
test "extract path guard rejects parent and dot segments" {
  assert_false(entry_of("/../evil.txt").is_safe_extract_path())
  assert_false(entry_of("/sub/../../evil.txt").is_safe_extract_path())
  assert_false(entry_of("/./evil.txt").is_safe_extract_path())
}

///|
test "extract path guard rejects windows separators and drive letters" {
  assert_false(entry_of("/..\\..\\evil.txt").is_safe_extract_path())
  assert_false(entry_of("/C:/evil.txt").is_safe_extract_path())
}

///|
test "builder refuses paths containing a parent segment" {
  let builder = IsoBuilder::new()
  builder.add_file("/sub/../../evil.txt", bytes_of([b'p']))
  let code = try {
    let _ = builder.build()
    "built"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_true(code.has_prefix("iso9660-parent-path-segment"))
}

///|
test "builder still accepts ordinary nested paths" {
  let builder = IsoBuilder::new()
  builder.add_directory("/sub")
  builder.add_file("/sub/ok.txt", bytes_of([b'o']))
  let image = IsoImage::open(builder.build())
  assert_eq(image.read_file("/sub/ok.txt")[0], b'o')
}

///|
test "validate reports a directory that lost its dot and dotdot records" {
  // 先造一张正常映像，再把根目录数据首字节（记录长度）改成 255：
  // 解析器会把后续记录吞进 system use 区，目录变成空，但文件其实还在。
  let builder = IsoBuilder::new()
  builder.add_file("/a.txt", bytes_of([b'a']))
  builder.add_file("/b.txt", bytes_of([b'b']))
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
  let report = image.validate()
  let mut found = false
  for problem in report.problems {
    if problem.contains("无法列出目录") || problem.contains(". / ..") {
      found = true
    }
  }
  assert_true(found)
}

///|
test "validate keeps passing on a sound image" {
  let builder = IsoBuilder::new()
  builder.add_directory("/Docs")
  builder.add_file("/Docs/note.md", bytes_of([b'n']))
  let image = IsoImage::open(builder.build())
  let report = image.validate()
  assert_eq(report.problems.length(), 0)
}

///|
/// 目录的 . 记录被改成指向别的块时，validate 必须报错（只查「存在 . / ..」不够）。
test "validate reports a dot record pointing at the wrong extent" {
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.rock_ridge(false)
  builder.add_file("/a.txt", bytes_of([b'a']))
  let bytes = builder.build()
  let buf = FixedArray::make(bytes.length(), (0).to_byte())
  for i = 0; i < bytes.length(); i = i + 1 {
    buf[i] = bytes[i]
  }
  let pvd = 16 * 2048
  let root_extent = buf[pvd + 158].to_uint().reinterpret_as_int() |
    (buf[pvd + 159].to_uint().reinterpret_as_int() << 8) |
    (buf[pvd + 160].to_uint().reinterpret_as_int() << 16) |
    (buf[pvd + 161].to_uint().reinterpret_as_int() << 24)
  // 首条记录是 "."，其 extent 在记录 +2（LE）与 +6（BE）
  let rec = root_extent * 2048
  let wrong = 5
  buf[rec + 2] = (wrong & 0xFF).to_byte()
  buf[rec + 3] = ((wrong >> 8) & 0xFF).to_byte()
  buf[rec + 4] = ((wrong >> 16) & 0xFF).to_byte()
  buf[rec + 5] = ((wrong >> 24) & 0xFF).to_byte()
  buf[rec + 6] = ((wrong >> 24) & 0xFF).to_byte()
  buf[rec + 7] = ((wrong >> 16) & 0xFF).to_byte()
  buf[rec + 8] = ((wrong >> 8) & 0xFF).to_byte()
  buf[rec + 9] = (wrong & 0xFF).to_byte()
  let image = IsoImage::open(Bytes::from_array(buf[:]))
  let report = image.validate()
  let mut found = false
  for problem in report.problems {
    if problem.contains("extent 与自身不符") {
      found = true
    }
  }
  assert_true(found)
}
