///|
/// BIOS + UEFI 双启动的附加项 platform_id=0xEF 是合法值，不得误报。
test "validate accepts a UEFI additional boot entry" {
  let b = IsoBuilder::new()
  b.add_file("/boot.bin", bytes_of([b'b']))
  b.add_file("/efi.bin", bytes_of([b'e']))
  b.boot_image("/boot.bin", 4, 0)
  b.boot_image_efi("/efi.bin", 4)
  let rep = IsoImage::open(b.build()).validate()
  assert_eq(rep.problems.length(), 0)
}
