// 路径表的完整性：L 必需、size 必须非零、M 缺失时无法交叉校验。
// 三者任一缺失都会让 validate 的路径表检查整段跳过，不能静默放过。

///|
fn patch_pvd(built : Bytes, offset : Int32, zero : Int32) -> Bytes {
  let arr = FixedArray::make(built.length(), b'\x00')
  for i = 0; i < built.length(); i = i + 1 {
    arr[i] = built[i]
  }
  for i = 0; i < zero; i = i + 1 {
    arr[16 * 2048 + offset + i] = (0).to_byte()
  }
  Bytes::from_array(arr[:])
}

///|
fn one_file_image() -> Bytes raise {
  let b = IsoBuilder::new()
  b.add_file("/a.txt", bytes_of([b'a']))
  b.build()
}

///|
test "validate rejects a zero path table size" {
  // PVD 偏移 132 是路径表大小（both-endian 8 字节）
  let mutated = patch_pvd(one_file_image(), 132, 8)
  let rep = IsoImage::open(mutated).validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("路径表大小为 0") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate reports a missing M path table" {
  // PVD 偏移 148 是 M 路径表 LBA（大端 4 字节）
  let mutated = patch_pvd(one_file_image(), 148, 4)
  let rep = IsoImage::open(mutated).validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("缺少 M 路径表") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate accepts a complete path table pair" {
  let rep = IsoImage::open(one_file_image()).validate()
  assert_eq(rep.problems.length(), 0)
}
