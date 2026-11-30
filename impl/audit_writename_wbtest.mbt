// 审计发现的写侧缺陷的回归：重复路径、ISO 名去重破坏 8.3。

///|
/// 取第一个 ; 之前的部分（去掉版本号）。
fn bare_name(name : String) -> String {
  match name.find(";") {
    Some(at) => name[:at].to_owned()
    None => name
  }
}

///|
/// 取点号之后的部分（扩展名）。
fn ext_of(bare : String) -> String {
  match bare.rev_find(".") {
    Some(at) => bare[at + 1:].to_owned()
    None => ""
  }
}

///|
/// 取点号之前的部分（主名）。
fn stem_of(bare : String) -> String {
  match bare.rev_find(".") {
    Some(at) => bare[:at].to_owned()
    None => bare
  }
}

///|
test "add_file rejects a duplicate path" {
  let builder = IsoBuilder::new()
  builder.add_file("/same.txt", bytes_of([b'a']))
  let failed = try {
    builder.add_file("/same.txt", bytes_of([b'b']))
    false
  } catch {
    _ => true
  }
  assert_true(failed)
}

///|
test "add_file still accepts distinct paths" {
  let builder = IsoBuilder::new()
  builder.add_file("/a.txt", bytes_of([b'a']))
  builder.add_file("/b.txt", bytes_of([b'b']))
  builder.add_file("/sub/c.txt", bytes_of([b'c']))
  let image = IsoImage::open(builder.build())
  assert_eq(image.read_file("/a.txt")[0], b'a')
  assert_eq(image.read_file("/b.txt")[0], b'b')
  assert_eq(image.read_file("/sub/c.txt")[0], b'c')
}

///|
/// ISO 9660 8.3：主名 ≤ 8、扩展名 ≤ 3。去重后缀必须加在主名里，
/// 加在整个名字尾部会得到 ABC.TXT1 这种扩展名 4 字符的非法名字。
test "iso name dedup keeps the 8.3 extension within three characters" {
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.rock_ridge(true)
  builder.add_file("/abc.txt", bytes_of([b'1']))
  builder.add_file("/ABC.txt", bytes_of([b'2']))
  let image = IsoImage::open(builder.build())
  let entries = image.list_dir("/")
  assert_eq(entries.length(), 2)
  for entry in entries {
    let bare = bare_name(entry.name)
    assert_true(ext_of(bare).length() <= 3)
    assert_true(stem_of(bare).length() <= 8)
  }
  // Rock Ridge 的 NM 保存原名，两个文件各自可寻址、内容不同
  let first = image.read_file("/abc.txt")
  let second = image.read_file("/ABC.txt")
  assert_true(first[0] != second[0])
}

///|
/// ISO 9660 的 ISO 层不保存原名（只有大写 8.3），Rock Ridge 的 NM 才保存。
/// 因此关掉 Rock Ridge 时，两个仅大小写不同的原名无法区分，
/// 第二个文件将无法按原名寻址 —— 这种情形必须显式拒绝，不能静默产出。
test "without rock ridge, names differing only in case are rejected" {
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.rock_ridge(false)
  builder.add_file("/abc.txt", bytes_of([b'1']))
  let failed = try {
    builder.add_file("/ABC.txt", bytes_of([b'2']))
    false
  } catch {
    _ => true
  }
  assert_true(failed)
}

///|
/// 同名 stem 不同扩展名（x.txt 与 x.dat）也要保持 8.3 合法。
test "iso name dedup handles same stem with different extensions" {
  let builder = IsoBuilder::new()
  builder.joliet(false)
  builder.rock_ridge(false)
  builder.add_file("/x.txt", bytes_of([b'1']))
  builder.add_file("/x.dat", bytes_of([b'2']))
  let image = IsoImage::open(builder.build())
  let entries = image.list_dir("/")
  assert_eq(entries.length(), 2)
  for entry in entries {
    let bare = bare_name(entry.name)
    assert_true(ext_of(bare).length() <= 3)
  }
}
