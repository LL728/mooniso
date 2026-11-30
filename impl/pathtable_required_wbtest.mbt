// ECMA-119 9.4：类型 1 卷描述符里 L 路径表是必需字段。
// LBA 为 0 的映像结构不完整，validate 不能静默跳过路径表校验。

///|
test "validate reports a missing L path table" {
  let b = IsoBuilder::new()
  b.add_file("/a.txt", bytes_of([b'a']))
  let built = b.build()
  // PVD 在块 16，L 路径表 LBA 字段在偏移 140（both-endian：LE 4 + BE 4）
  let arr = FixedArray::make(built.length(), b'\x00')
  for i = 0; i < built.length(); i = i + 1 {
    arr[i] = built[i]
  }
  let at = 16 * 2048 + 140
  for i = 0; i < 8; i = i + 1 {
    arr[at + i] = (0).to_byte()
  }
  let rep = IsoImage::open(Bytes::from_array(arr[:])).validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("缺少 L 路径表") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate accepts an image that has a path table" {
  let b = IsoBuilder::new()
  b.add_file("/a.txt", bytes_of([b'a']))
  let rep = IsoImage::open(b.build()).validate()
  assert_eq(rep.problems.length(), 0)
}
