# 多启动 section 与 boot info table 的独立字节核对（2026-12-31）

## 目的与时间盒

目的：用**不复用被测代码**的字节解析，核对 El Torito 启动目录里「BIOS + UEFI 多 section」与 boot info table 是否符合规范，避免只靠自家单测自证。时间盒 20–30 分钟，只有发现真实缺陷才改实现。

## 怎么造这张映像

用仓库自己的 `IsoBuilder` 造一张 3 个启动入口的映像（临时诊断程序，跑完即删，不进仓库）：

```
builder.add_file("/boot.bin", 2048 B)  /efi1.img (4096 B)  /efi2.img (6144 B)
builder.boot_image("/boot.bin", 4, 0x00)          // BIOS 默认入口，平台 0x00
builder.add_boot_section("/efi1.img", 4, 0xEF)    // UEFI section 1
builder.add_boot_section("/efi2.img", 6, 0xEF)    // UEFI section 2
builder.boot_info_table(true)                     // 给 BIOS 启动映像打 boot info table
```

产物：`06-three-section.iso`（69,632 字节，34 个 2048 字节扇区），SHA256 `9c31a55fe94006b51c625af22550755666d677c1069aee2ad183aee260f2f0a8`。

## 独立解析脚本

`06-verify-boot.py` 按 ECMA-119 与 El Torito 1.0 直读字节，做四组断言：

1. PVD（块 16）→ 根目录 → `BOOT.BIN / EFI1.IMG / EFI2.IMG` 的 extent LBA 与长度；
2. Boot Record Volume Descriptor → 启动目录：校验项 16 个 16 位字之和为 0、`0x55AA`、header id=1；
3. section header：数量、平台标识、`0x90/0x91` 顺序、每个入口的加载 LBA 是否等于该文件在目录记录里的 extent LBA、`sector_count` 是否 ≥ 文件实际扇区数；
4. `BOOT.BIN` 偏移 8 的 56 字节 boot info table：`bi_pvd / bi_file / bi_length / bi_csum`，并对整幅启动映像做 32 位小端字求和验证总和为 0。

## 实测输出（原文见 `06-boot-check.txt`）

```
PVD ok：volume_id='MOONISO_BOOT3'  volume_space=34  root_lba=24 root_len=2048
根目录条目：BOOT.BIN@LBA26(2048B, 扇区数 1), EFI1.IMG@LBA27(4096B, 扇区数 2), EFI2.IMG@LBA29(6144B, 扇区数 3), README.TXT@LBA32(32B, 扇区数 1)
BRVD 在块 17，启动目录 LBA = 33
validation entry：header_id=1 platform=0x00 checksum16=0(ok) 0x55AA=55aa
默认入口：boot_indicator=0x88 media=0x00 load_seg=0x0000 system=0x00 sector_count=4 load_lba=26
section 数量 = 2
  section 1：flag=0x90 platform=0xEF catalog_entries=1 boot_indicator=0x88 load_lba=27 sector_count=4
  section 2：flag=0x91 platform=0xEF catalog_entries=1 boot_indicator=0x88 load_lba=29 sector_count=6
默认平台 = 0x00；section 平台序列 = ['0xEF', '0xEF']
  BOOT.BIN：目录 extent LBA=26 长度=2048B；启动目录 load_lba=26 一致，sector_count=4 ≥ 1
  EFI1.IMG：目录 extent LBA=27 长度=4096B；启动目录 load_lba=27 一致，sector_count=4 ≥ 2
  EFI2.IMG：目录 extent LBA=29 长度=6144B；启动目录 load_lba=29 一致，sector_count=6 ≥ 3
boot info table（偏移 8，56 字节）：bi_pvd=16 bi_file=26 bi_length=2048 bi_csum=0xFFFFF7D6
校验：32 位小端字求和(bi_csum 参与) = 0x00000000 (ok)；16 位字求和 = 0xFFFF
ALL PASS：3 个启动入口（1 BIOS + 2 UEFI section）、校验和、boot info table 均与独立解析一致
exit=0
```

## 交叉判据：pycdlib 读同一张映像

```
has_eltorito True
section platform=0xEF header=0x90 entries=1
section platform=0xEF header=0x91 entries=1
```

## 结论与两条口径备注

- 3 个启动入口（1 个 BIOS 默认入口 + 2 个 UEFI section），平台标识 0x00 / 0xEF / 0xEF；校验项校验和为 0 且 `0x55AA` 在；每个 section 的加载 LBA 与目录记录 extent 完全一致；boot info table 的 `bi_pvd=16`、`bi_file` 等于启动映像真实 LBA、`bi_length` 等于真实字节数、32 位字求和为 0。**未发现缺陷，因此没有改实现，也没有新增回归测试。**
- 口径 1（section header 标志）：El Torito 约定是 `0x90` = 后面还有 section header、`0x91` = 最后一个 section header。本仓库写入实现与 pycdlib 的解析校验（中间 section 必须是 0x90）一致；最初我的核对脚本把两者写反，脚本内已改正，实现未动。
- 口径 2（校验和宽度）：boot info table 的校验和按 **32 位小端字**求和为 0（isolinux 的读法），不是 16 位；本图 2048 字节全零内容下 16 位字求和恰为 `0xFFFF`，这是该数据的巧合，不代表 16 位口径成立。脚本同时打印两个值，判定按 32 位。
- 局限：核对的是「本仓库写出、独立脚本读」这条链，独立的只有解析方；没有在真机/虚拟机里实际引导这张映像，也没有用 mkisofs 之类第三方写入器生成对照映像。真实引导与第三方写入器对照仍属未做。
