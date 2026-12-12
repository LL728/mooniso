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
test "month 13 fails with BadDate at parse" {
  // 记录日期字段从偏移 18 起：年(1) 月(1) 日(1) 时(1) 分(1) 秒(1) 偏移(1)
  // 越界日期属于结构损坏，必须在解析处返回具体错误变体，而不是只在 validate() 里记一条问题。
  let mutated = patch_root_date(one_file_bytes(), 19, (13).to_byte())
  let caught = try {
    let _ = IsoImage::open(mutated).list_dir("/")
    "no-error"
  } catch {
    BadDate(field) => field
    _ => "other-error"
  }
  assert_eq(caught, "month")
}

///|
test "day 32 fails with BadDate at parse" {
  let mutated = patch_root_date(one_file_bytes(), 20, (32).to_byte())
  let caught = try {
    let _ = IsoImage::open(mutated).list_dir("/")
    "no-error"
  } catch {
    BadDate(field) => field
    _ => "other-error"
  }
  assert_eq(caught, "day")
}

///|
test "day 0 fails with BadDate at parse" {
  // 下边界：日 0 在日历上不存在，同样必须报错
  let mutated = patch_root_date(one_file_bytes(), 20, (0).to_byte())
  let caught = try {
    let _ = IsoImage::open(mutated).list_dir("/")
    "no-error"
  } catch {
    BadDate(field) => field
    _ => "other-error"
  }
  assert_eq(caught, "day")
}

///|
test "month 1 and day 1 are accepted (lower boundary)" {
  let a = patch_root_date(one_file_bytes(), 19, (1).to_byte())
  let b = patch_root_date(a, 20, (1).to_byte())
  assert_eq(IsoImage::open(b).validate().problems.length(), 0)
}

///|
test "hour 24 fails with BadDate at parse" {
  let mutated = patch_root_date(one_file_bytes(), 21, (24).to_byte())
  let caught = try {
    let _ = IsoImage::open(mutated).list_dir("/")
    "no-error"
  } catch {
    BadDate(field) => field
    _ => "other-error"
  }
  assert_eq(caught, "hour")
}

///|
test "second 60 fails with BadDate at parse" {
  let mutated = patch_root_date(one_file_bytes(), 23, (60).to_byte())
  let caught = try {
    let _ = IsoImage::open(mutated).list_dir("/")
    "no-error"
  } catch {
    BadDate(field) => field
    _ => "other-error"
  }
  assert_eq(caught, "second")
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
