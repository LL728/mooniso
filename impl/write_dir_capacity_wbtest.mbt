///|
/// 单目录条目多、开启 Rock Ridge 时，目录记录会变长；占位 extent 必须按
/// 最终记录长度分配，否则后续条目会写到相邻 Joliet 目录区并被覆盖。
fn capacity_result(
  count : Int32,
  rock_ridge : Bool,
  subdir : Bool,
) -> (Array[DirectoryRecord], ValidationReport) raise IsoError {
  let builder = IsoBuilder::new()
  builder.volume_id("CAPACITY")
  builder.rock_ridge(rock_ridge)
  let dir = if subdir { "/SUB" } else { "/" }
  if subdir {
    builder.add_directory(dir)
  }
  for i = 0; i < count; i = i + 1 {
    let name = "f" + i.to_string() + ".txt"
    let path = if subdir { dir + "/" + name } else { "/" + name }
    builder.add_file(path, Bytes::make(1, b'x'))
  }
  let image = IsoImage::open(builder.build())
  (image.list_dir(dir), image.validate())
}

///|
fn assert_capacity(
  result : (Array[DirectoryRecord], ValidationReport),
  count : Int32,
) -> Unit raise Error {
  let (entries, report) = result
  assert_eq(entries.length(), count)
  assert_eq(report.files, count)
  assert_eq(report.problems.length(), 0)
}

///|
test "root keeps 20 files with Rock Ridge" {
  assert_capacity(capacity_result(20, true, false), 20)
}

///|
test "root keeps 50 files with Rock Ridge" {
  assert_capacity(capacity_result(50, true, false), 50)
}

///|
test "root keeps 300 files with Rock Ridge" {
  assert_capacity(capacity_result(300, true, false), 300)
}

///|
test "root keeps 20 files without Rock Ridge" {
  assert_capacity(capacity_result(20, false, false), 20)
}

///|
test "root keeps 50 files without Rock Ridge" {
  assert_capacity(capacity_result(50, false, false), 50)
}

///|
test "root keeps 300 files without Rock Ridge" {
  assert_capacity(capacity_result(300, false, false), 300)
}

///|
test "subdirectory keeps 25 files with Rock Ridge" {
  assert_capacity(capacity_result(25, true, true), 25)
}
