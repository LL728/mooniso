// El Torito 值域校验：media_type 只有 0..4，platform_id 只有 0/1/2/0xEF。
// 外部映像可以填任意字节，解析成功不代表驱动能认。

///|
fn mutate_boot_catalog(
  built : Bytes,
  offset : Int32,
  value : Byte,
) -> Bytes raise {
  let cat_lba = match find_boot_catalog_lba(built) {
    Some(lba) => lba
    None => abort("没有启动记录")
  }
  let arr = FixedArray::make(built.length(), b'\x00')
  for i = 0; i < built.length(); i = i + 1 {
    arr[i] = built[i]
  }
  arr[cat_lba * 2048 + offset] = value
  Bytes::from_array(arr[:])
}

///|
fn boot_image_bytes() -> Bytes raise {
  let b = IsoBuilder::new()
  b.add_file("/boot.bin", bytes_of([b'b']))
  b.boot_image("/boot.bin", 4, 0)
  b.build()
}

///|
test "validate rejects an out of range media_type" {
  // 默认启动项 media_type 在目录偏移 32+1
  let mutated = mutate_boot_catalog(boot_image_bytes(), 33, (5).to_byte())
  let rep = IsoImage::open(mutated).validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("media_type") && p.contains("0..4") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate accepts the legal media_type values" {
  // 0 = no emulation（本项目写侧的取值），不应报错
  let rep = IsoImage::open(boot_image_bytes()).validate()
  assert_eq(rep.problems.length(), 0)
}
