// 目录记录日期的合法性：月份 0/13、日 32 都能被解析出来，
// 但 ls 会渲染成 2026-13-02T03:04:05。来自外部映像，必须查。

///|
fn patch_root_date(built : Bytes, field : Int32, value : Byte) -> Bytes raise {
  // 定位根目录第一条非 . / .. 记录（与 validate 的遍历顺序一致）
  let root_lba = {
    let r = ByteReader::new(built)
    r.seek(16 * 2048 + 158)
    r.read_u32_le()
  }
  let base = root_lba * 2048
  let r = ByteReader::new(built)
  r.seek(base)
  let mut at = base
  let mut target = -1
  while at < base + 2048 {
    let len = built[at].to_uint().reinterpret_as_int()
    if len == 0 {
      break
    }
    let name_len = built[at + 32].to_uint().reinterpret_as_int()
    if name_len > 2 {
      target = at
      break
    }
    at = at + len
  }
  if target < 0 {
    abort("找不到文件记录")
  }
  let arr = FixedArray::make(built.length(), b'\x00')
  for i = 0; i < built.length(); i = i + 1 {
    arr[i] = built[i]
  }
  arr[target + field] = value
  Bytes::from_array(arr[:])
}

///|
fn one_file_bytes() -> Bytes raise {
  let b = IsoBuilder::new()
  b.add_file("/a.txt", bytes_of([b'x']))
  b.build()
}

///|
test "validate rejects month 13" {
  // 记录日期字段从偏移 18 起：年(1) 月(1) 日(1) 时(1) 分(1) 秒(1) 偏移(1)
  let mutated = patch_root_date(one_file_bytes(), 19, (13).to_byte())
  let rep = IsoImage::open(mutated).validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("月份越界") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate rejects day 32" {
  let mutated = patch_root_date(one_file_bytes(), 20, (32).to_byte())
  let rep = IsoImage::open(mutated).validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("日越界") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate accepts boundary dates" {
  // 12 月 31 日 23:59:59 是合法上界，不应误报
  let mut b = patch_root_date(one_file_bytes(), 19, (12).to_byte())
  b = patch_root_date(b, 20, (31).to_byte())
  b = patch_root_date(b, 21, (23).to_byte())
  b = patch_root_date(b, 22, (59).to_byte())
  b = patch_root_date(b, 23, (59).to_byte())
  let rep = IsoImage::open(b).validate()
  assert_eq(rep.problems.length(), 0)
}
