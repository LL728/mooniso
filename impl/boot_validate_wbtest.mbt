// El Torito 启动项的语义校验：解析成功不代表内容可用。
// 启动目录来自外部映像，LBA 可以指到映像外、扇区数可以是 0。

///|
test "validate accepts a sound boot catalog" {
  let b = IsoBuilder::new()
  b.add_file("/boot.bin", bytes_of([b'b']))
  b.boot_image("/boot.bin", 4, 0)
  let img = IsoImage::open(b.build())
  let rep = img.validate()
  assert_eq(rep.problems.length(), 0)
}

///|
test "validate reports a boot entry whose load_lba is outside the image" {
  // 造一个最小映像，然后手工把启动项的 load_lba 改成越界值
  let b = IsoBuilder::new()
  b.add_file("/boot.bin", bytes_of([b'b']))
  b.boot_image("/boot.bin", 4, 0)
  let built = b.build()
  // 找到启动目录：解析卷描述符链里的类型 0 记录
  let probe = IsoImage::open(built)
  let cat_lba = match find_boot_catalog_lba(built) {
    Some(lba) => lba
    None => abort("没有启动记录")
  }
  let _ = probe
  // 默认启动项在目录偏移 32，load_lba 在其后第 8 字节
  let arr = FixedArray::make(built.length(), b'\x00')
  for i = 0; i < built.length(); i = i + 1 {
    arr[i] = built[i]
  }
  let base = cat_lba * 2048 + 32 + 8
  arr[base] = (0xFF).to_byte()
  arr[base + 1] = (0xFF).to_byte()
  arr[base + 2] = (0xFF).to_byte()
  arr[base + 3] = (0xFF).to_byte()
  let mutated = Bytes::from_array(arr[:])
  let img = IsoImage::open(mutated)
  let rep = img.validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("load_lba") && p.contains("超出映像范围") {
      hit = true
    }
  }
  assert_true(hit)
}

///|
test "validate reports a boot entry with zero sectors" {
  let b = IsoBuilder::new()
  b.add_file("/boot.bin", bytes_of([b'b']))
  b.boot_image("/boot.bin", 4, 0)
  let built = b.build()
  let cat_lba = match find_boot_catalog_lba(built) {
    Some(lba) => lba
    None => abort("没有启动记录")
  }
  let arr = FixedArray::make(built.length(), b'\x00')
  for i = 0; i < built.length(); i = i + 1 {
    arr[i] = built[i]
  }
  // 默认启动项 sector_count 在偏移 32+6
  let base = cat_lba * 2048 + 32 + 6
  arr[base] = (0).to_byte()
  arr[base + 1] = (0).to_byte()
  let img = IsoImage::open(Bytes::from_array(arr[:]))
  let rep = img.validate()
  let mut hit = false
  for p in rep.problems {
    if p.contains("扇区数") {
      hit = true
    }
  }
  assert_true(hit)
}
