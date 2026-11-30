// 审计发现的两个缺陷的回归：解压遇到单个坏文件应继续、不应整棵中止；
// 以及全角点等 Unicode 目录点也应视为不安全。

///|
fn probe_entry(path : String) -> WalkEntry {
  WalkEntry::{ path, is_dir: false, is_symlink: false, size: 1, }
}

///|
test "safe extract path rejects unicode fullwidth dot segments" {
  // U+FF0E 是全角点，NFD 归一化后可能变成 .，与 .. 同义，必须拒绝
  assert_false(probe_entry("/a/\u{FF0E}\u{FF0E}/b.txt").is_safe_extract_path())
  assert_false(probe_entry("/a/\u{FF0E}/b.txt").is_safe_extract_path())
  // U+FF0F 全角斜杠同理
  assert_false(probe_entry("/a/\u{FF0F}\u{FF0F}/b.txt").is_safe_extract_path())
}

///|
test "safe extract path rejects NUL bytes" {
  assert_false(probe_entry("/a\u{0}b.txt").is_safe_extract_path())
}

///|
test "safe extract path still accepts ordinary names" {
  assert_true(probe_entry("/a.txt").is_safe_extract_path())
  assert_true(probe_entry("/a/b/c.txt").is_safe_extract_path())
  assert_true(probe_entry("/中文/名字.txt").is_safe_extract_path())
  // 普通点不是路径段
  assert_true(probe_entry("/a/b..c.txt").is_safe_extract_path())
}
