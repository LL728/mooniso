# create 使用示例：从目录生成 BIOS + UEFI 双启动映像

本文记录源目录 `examples/release_demo/src` → 映像 `docs/demo/release-demo.iso` 的真实运行。
输入字节与仓库内文件一致（LF），环境为 Windows + `moonc v0.10.20+65efd5b93`，CLI 走 js 后端；
CI 的 `moonc v1.0.0-rc1+3c0520448` 上同一命令由 `tools/oracle/pycdlib_write.py` 覆盖。

> 版本说明：2026-12-07 的初版产物由 `create` 生成时，El Torito 末尾 section header 写的是
> `0x90`（当时的实现如此）；`c68a4c5`（2026-12-08）按规范改成「最后一个 section 用 `0x91`」，
> 因此入库映像已于 2026-12-25 用当前实现重新生成。除第 36 扇区（启动目录）的 5 个字节外，
> 新旧产物的布局、目录树与 `verify` 计数完全相同，差异原因见 `docs/demo/README.md` §2.2。

## 源目录

```
examples/release_demo/src
├── README.txt                  206 B
├── Release-Notes-2026.txt       73 B（ISO level 2 的 31 字符长名）
├── empty.bin                     0 B
├── boot.bin                  4,096 B（BIOS 启动映像占位）
├── efi.img                   4,096 B（UEFI 启动映像占位）
└── Docs/note.txt                77 B
```

## 生成

```bash
moon run --target js cmd/main -- create docs/demo/release-demo.iso examples/release_demo/src \
  --boot /boot.bin --efi /efi.img --rr 112 --level 2
```

```
boot image: /boot.bin
efi image: /efi.img
created docs/demo/release-demo.iso from examples/release_demo/src
exit=0
```

产物 `docs/demo/release-demo.iso`：**75,776 字节**（37 个 2048 B 扇区），
SHA256 `163810DFD40B4EA5D4C70C2A6E6988C2656ABA4709701EE38E6E268C879EA57B`。
同一输入连续生成两次逐字节一致；`.gitattributes` 对 `examples/release_demo/src/**` 声明
`-text`，避免 Windows 检出把换行转成 CRLF 后文件长度变化（206→212 B）导致映像分叉。

## 读回验证

### info：双启动项

```bash
moon run --target js cmd/main -- info docs/demo/release-demo.iso
```

```
volume_id=MOONISO
block_size=2048
volume_space_size=37
root_extent=24
root_size=2048
bootable=true
boot_platform=0
boot_media=0
boot_sectors=4
boot_load_lba=28
boot_entry_1=platform=239,sectors=4,load_lba=31
exit=0
```

`boot_platform=0` 是 BIOS 默认项；`boot_entry_1=platform=239` 是 UEFI 附加项（0xEF = 239）。
两项各 4 个扇区，分别从 LBA 28 与 LBA 31 加载。

### verify：结构与计数

```bash
moon run --target js cmd/main -- verify docs/demo/release-demo.iso
```

```
directories=2
files=6
symlinks=0
bytes=8548
joliet=true
rock_ridge=true
OK
exit=0
```

`bytes=8548` 等于 6 个文件内容之和：206 + 73 + 0 + 4096 + 4096 + 77。

### ls / tree：目录内容

```bash
moon run --target js cmd/main -- ls docs/demo/release-demo.iso /
```

```
Docs	dir	2048	2026-01-02T03:04:05
efi.img	file	4096	2026-01-02T03:04:05
boot.bin	file	4096	2026-01-02T03:04:05
empty.bin	file	0	2026-01-02T03:04:05
README.txt	file	206	2026-01-02T03:04:05
Release-Notes-2026.txt	file	73	2026-01-02T03:04:05
exit=0
```

```bash
moon run --target js cmd/main -- tree docs/demo/release-demo.iso /
```

```
/Docs	dir	2048
/Docs/note.txt	file	77
/efi.img	file	4096
/boot.bin	file	4096
/empty.bin	file	0
/README.txt	file	206
/Release-Notes-2026.txt	file	73
exit=0
```

## 边界：udf-ls 对纯 ISO 写入产物

```bash
moon run --target js cmd/main -- udf-ls docs/demo/release-demo.iso /
```

```
ERROR	bad volume descriptor (0)	[E119-DESCRIPTOR]
exit=1
```

`create` 只写 ISO 9660 / Joliet / Rock Ridge，不写 UDF（见 README「边界」表）；`udf-ls` 对没有
UDF 结构的映像返回 exit 1。错误文本是当前实现的卷描述符扫描结果（`[E119-DESCRIPTOR]`），
不是专门的「UDF 缺失」提示；这里原样贴出，避免读成所有子命令都成功。退出码契约（0 成功 /
1 映像错误 / 2 用法错误）在 CI 的 `tools/oracle/cli_expectations.py` 里逐条锁定。
