# 验收断言台账

每条断言对应申报书或 README 的一句声明，附可复现证据。
新增能力时追加一行；验收时直接引用本表，不再临时翻代码。

| 编号 | 断言 | 证据（测试名 / 命令 / 文件） | 日期 | 提交 |
|---|---|---|---|---|
| A01 | 卷描述符链解析（ECMA-119 8.1） | `impl/e119_volume.mbt` `scan_volume_descriptors`；`tests: walk lists the whole tree depth first` | 2026-11-23 | d39cedf |
| A02 | 目录记录解析（9.1） | `impl/e119_record.mbt` `parse_directory_record`；`tests: parses a file record / too short record is rejected` | 2026-11-23 | d39cedf |
| A03 | both-endian 字段一致性 | `impl/e119_byteorder.mbt`；`tests: read_u32 both-endian rejects mismatched halves / inconsistent both-endian volume size is rejected` | 2026-11-23 | d39cedf |
| A04 | 多段文件合并读取 | `impl/tree.mbt`；`tests: read_file concatenates extents in order / list_dir merges multi-extent records into one entry` | 2026-11-23 | d39cedf |
| A05 | Joliet UCS-2 名字（含代理对） | `impl/joliet.mbt`；`tests: decode_ucs2_be joins surrogate pairs / joliet directory record decodes UCS-2 name` | 2026-11-23 | d39cedf |
| A06 | Rock Ridge SUSP（NM/PX/SL/TF，1.09 与 1.12） | `impl/p1282_susp.mbt`；`tests: SL entry builds an absolute symlink target / rr version 112 emits a 44-byte PX with serial number` | 2026-11-23 | d39cedf |
| A07 | El Torito 启动目录与 UEFI section | `impl/eltorito.mbt`；`tests: boot catalog yields platform, media and load address / builder can add a UEFI section entry` | 2026-11-23 | d39cedf |
| A08 | boot info table 覆盖整幅映像 | `tests: boot info table uses the real boot image length and covers the whole image` | 2026-11-23 | d39cedf |
| A09 | UDF 1.02 完整读取（261/259/260/258/257/AD） | `impl/e167_udf.mbt`；`tests: udf follows an indirect entry / udf follows an allocation extent continuation / udf treats a terminal entry as an empty file` | 2026-11-23 | d39cedf |
| A10 | 64 位信息长度（文件 > 4 GiB） | `read_length64 -> Int64`；`tests: udf reports a file over 4 GiB with full 64 bit length` | 2026-11-23 | d39cedf |
| A11 | 大映像数据源（映像本身 > 2 GiB） | `impl/source.mbt` `ImageSource`；`tests: udf reads a 6 GiB file inside a 16 GiB image without loading the image`（`host_bytes=41046`） | 2026-11-23 | d39cedf |
| A12 | 2.50+ 结构显式拒绝 | `tests: image that declares a metadata partition is rejected explicitly`；`python tools/oracle/udf_bounds.py` ALL PASS | 2026-11-23 | d39cedf |
| A13 | 目录环不会无限递归 | `tests: directory that points back at its ancestor is stopped, not recursed forever` | 2026-11-23 | d39cedf |
| A14 | 32 位溢出拒绝而非回绕 | `tests: block number that would overflow 32 bit is rejected, not wrapped / read_range rejects a length that would overflow 32 bit` | 2026-11-23 | d39cedf |
| A15 | CLI 十子命令与退出码 0/1/2 | `cmd/main/main.mbt`；`python tools/oracle/cli_expectations.py` ALL PASS | 2026-11-23 | d39cedf |
| A16 | 与 pycdlib 读取侧对拍 6 目录 | `python tools/oracle/pycdlib_read.py` → `ALL PASS (6 directories)` | 2026-11-23 | d39cedf |
| A17 | 与 pycdlib 写入侧对拍 | `python tools/oracle/pycdlib_write.py` → `ALL PASS` | 2026-11-23 | d39cedf |
| A18 | 内核挂载比对（CI） | `.github/workflows/ci.yml:144-156` 两个 `sudo mount` 步骤；run [47845629334](https://github.com/LL728/mooniso/actions/runs/47845629334) 的「内核挂载 —— 读取侧 / 写入侧」均 success，日志行见下节。本机无 WSL/Docker，未本地复现 | 2026-12-07 | 882b1d1 |
| A19 | 双后端测试 | 本机 2026-12-07：`moon test --target wasm-gc` / `--target js` 各 138/138；CI run [47845629334](https://github.com/LL728/mooniso/actions/runs/47845629334) 两作业日志均为 `Total tests: 138, passed: 138, failed: 0.` | 2026-12-07 | 882b1d1 |
| A20 | 已发布 mooncakes 0.7.10 | `moon view LL728/mooniso` → `LL728/mooniso@0.7.10` / `Latest: 0.7.10` / `Versions: 22` / `Published: 2026-12-07T15:42:20Z`；registry index checksum `d5e9bd2b…1a92a4` 与本地 zip SHA256 一致；全新工程 `moon add LL728/mooniso@0.7.10` 成功，包内 README 同时含「单元测试 138 个」与「moon add LL728/mooniso@0.7.10」，`impl/*.mbt` 44 个文件与仓库 `96dfeeb` 逐文件 SHA256 一致（0.7.9 / 0.7.10 只改文档，代码与 0.7.8 相同） | 2026-12-07 | 96dfeeb |

| A21 | 工具链下限 `moonc >= 1.0.0-rc1`（验收第 1 条） | run [47512595450](https://github.com/LL728/mooniso/actions/runs/47512595450) 与 [47845629334](https://github.com/LL728/mooniso/actions/runs/47845629334) 的三个作业各打印 `moonc v1.0.0-rc1+3c0520448 (2026-11-26)`；本机为 `v0.10.20+65efd5b93`，限制见下节 | 2026-12-07 | 882b1d1 |
| A22 | README 示例在全新工程可逐字复现 | 2026-12-07 临时工程 `moon add LL728/mooniso@0.7.8`，按 README 示例读 `minimal.iso` 并 build：`volume_id=MOONISO_TEST` / `/HELLO.TXT 17` / `/SUB 2048` / `/SUB/INNER.TXT 11` / `read_file=17 bytes` / `built=59392 bytes`。0.7.10 包内 `impl` 44 文件与 0.7.8 逐文件 SHA256 一致（A20），示例代码未变；0.7.9 / 0.7.10 未重跑本示例 | 2026-12-07 | 882b1d1 |
| A23 | 大映像输入上限已突破（`Bytes` 32 位限制；0.7.1 时点证据） | 全新工程用 `ImageSource::new(6442450944L, ...)` + `open_with_source` 打开空源 → 正确抛 `Truncated`；真实语料 → `block=2048 / size=10 / head=3`。0.7.8 包内 `impl/source.mbt` 与仓库 `d8f7dd9` 哈希一致 | 2026-11-27 | be3c73c |
| A24 | 双后端覆盖：单测 + 对拍 + wasm-gc CLI | `tools/oracle/*.py --target wasm-gc` 在 CI 执行；本机两后端均 `ALL PASS`；wasm-gc 运行记录见 `docs/demo/wasm-gc-cli.txt`（`ls` 2 项、`cat` 17 字节；main.wasm 216,577 B / SHA256 `ac3888f4…`） | 2026-12-07 | 493b329 |
| A25 | 0.7.10 发布包终态复核（台账与包内快照的差异说明） | `moon view LL728/mooniso` → `Latest: 0.7.10` / `Versions: 22` / `Published: 2026-12-07T15:42:20Z`；`_build/publish/LL728-mooniso-0.7.10.zip` 内 `impl/*.mbt` 44 个文件与仓库 `187cb90` 工作树逐文件 SHA256 全部相同（diff 为空）；包内 README 同时含「单元测试 138 个」与 `moon add LL728/mooniso@0.7.10`。0.7.10 包内 `docs/acceptance.md` 是发布瞬间快照，其 A20 仍写 0.7.9；A20 与 A25 只在本仓库更新，最新台账以仓库为准 | 2026-12-08 | `git log --grep "A25"` |

## 2026-12-07 复核（0.7.8 / d8f7dd9）

CI run [47845629334](https://github.com/LL728/mooniso/actions/runs/47845629334) 三个作业 success，日志原文摘录：

```
单元测试 / wasm-gc  moonc v1.0.0-rc1+3c0520448 (2026-11-26)
单元测试 / wasm-gc  Total tests: 138, passed: 138, failed: 0.
单元测试 / js       moonc v1.0.0-rc1+3c0520448 (2026-11-26)
单元测试 / js       Total tests: 138, passed: 138, failed: 0.
独立实现对拍        moonc v1.0.0-rc1+3c0520448 (2026-11-26)
独立实现对拍        ALL PASS (6 directories)
独立实现对拍        ALL PASS (6 directories)
独立实现对拍        sudo mount -o loop,ro,map=off -t iso9660 tools/corpus/minimal.iso /mnt/mooniso
独立实现对拍        ALL PASS
独立实现对拍        sudo mount -o loop,ro,map=off /tmp/mooniso-rt/out.iso /mnt/mooniso-rt
```

0.7.8 发布包一致性（本机实测）：

- 临时工程 `moon add LL728/mooniso@0.7.8` → 依赖写为 `LL728/mooniso@0.7.8`，输出 `Using cached LL728/mooniso@0.7.8`。
- 包内 `impl/*.mbt` 44 个文件与仓库 `d8f7dd9` 逐文件 SHA256 一致；`README.md` 哈希也一致。
  0.7.7 包不含 `c19cb17` 的 `is_hole` 处理，复现请用 0.7.8。

wasm-gc 运行（`docs/demo/wasm-gc-cli.txt`）：

- `moon run --target wasm-gc cmd/main -- ls tools/corpus/minimal.iso /` → `HELLO.TXT file 17` / `SUB dir 2048`，exit 0。
- `moon run --target wasm-gc cmd/main -- cat tools/corpus/minimal.iso /HELLO.TXT` → `Hello, ISO 9660!`，exit 0。
- `main.wasm` 216,577 字节，SHA256 `ac3888f45f63bbc24c413ab75e1bf5e3aa40cadd4f8fa08388a5156523ba9601`。

create 发布物（`docs/usage-examples.md`）：

- `moon run --target js cmd/main -- create docs/demo/release-demo.iso examples/release_demo/src --boot /boot.bin --efi /efi.img --rr 112 --level 2`
  → exit 0，75,776 字节。
- `info` → `boot_platform=0` 与 `boot_entry_1=platform=239,sectors=4`；`verify` → `directories=2 files=6 bytes=8548 rock_ridge=true OK`。

## 本机工具链说明（验收第 1 条）

本机为 Windows，`moonc` 停在 `v0.10.20+65efd5b93`，无法本地点定安装 1.0.0-rc1，原因均已实测：

- `cli.moonbitlang.com` 只发布 `latest`（`binaries/1.0.0-rc1/...`、`1.0.0-rc.1`、`v1.0.0-rc1` 全部 403）；
- `latest` 的 Windows 包同样 403（该分发只打包 Linux / macOS）；
- `install.sh` 的 `uname -ms` 分支只有 `Darwin` 与 `Linux`，无 Windows；
- `moon upgrade` 需要交互终端（`Error: IO error: not a terminal`）；
- WSL 未安装发行版（`wsl.exe -e echo hello` → exit 1，提示 `wsl --install`）。

因此 rc1 证据以 CI（Ubuntu）为准：`.github/workflows/ci.yml` 三个作业在安装后各跑一次
`moon version --all`（`be3c73c` 加入），日志可独立核对。本机仍可完成 `moon fmt --check`、
`moon check --deny-warn`、`moon test`（138/138 双后端）与四个对拍脚本，全部通过。
