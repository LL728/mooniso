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
`moon check --target wasm-gc --deny-warn`、`moon test --target wasm-gc` / `--target js`（149/149 双后端）
与四个对拍脚本，全部通过。

## 2026-12-08 新增断言（A26–A30）

| 编号 | 断言 | 证据（命令 / 输出） | 日期 | 提交 |
|---|---|---|---|---|
| A26 | 四个使用场景各有一条评审可自跑的最小路径 | 见下节 S1–S4b。S1 当时 `Total tests: 139, passed: 139, failed: 0.`（A26 落账时 138；加入 `eltorito_sections_wbtest` 后为 139；当前 149 见 A37a）；S2 直接 moonrun `main.wasm` 得 `Hello.txt file 15`、`joliet fixture`；S3 产物 75,776 B、`boot_platform=0`；S4 `llo`；S4b `declared_total=17179869184`、`Truncated`。浏览器 DOM 不在覆盖范围，见 S2 边界说明 | 2026-12-08 | bacfc91 |
| A27 | 本轮开始时 HEAD 的 workflow_dispatch 四作业全绿 | run [48034870024](https://github.com/LL728/mooniso/actions/runs/48034870024)：代码库自身门禁、单元测试 / js、单元测试 / wasm-gc、独立实现对拍 均 success；两处 `Total tests: 138, passed: 138, failed: 0.`；内核挂载读写各一次 `ALL PASS`；pycdlib `ALL PASS (6 directories)` 两次 | 2026-12-08 | bacfc91 |
| A28 | `moon search iso9660` / `udf` 当日复跑 | 两条命令均 `1 module found`，唯一命中 `LL728/mooniso@0.7.10 (256 downloads)`；无其他模块。原文「11-20 复跑」的时点由此刷新 | 2026-12-08 | bacfc91 |
| A29 | 过期数字口径（提交数、0.7.8、行数） | 本轮开始时 `git rev-list --count d8f7dd9`=101、`HEAD`=117（bacfc91），空提交 0；台账提交后 118。`moon view --versions` 列出 0.7.8，registry `yanked:false`，0.7.8 与 0.7.10 包内 51 个代码/包声明文件 SHA256 全同；5,086=4,380+684+22（不含 examples），含 examples 81 行为 5,167；0.7.11 复测（2026-12-09，`wc -l` 口径）：库 5,286=4,573+691+22，测试 3,103（36 个 `impl/*wbtest.mbt`），不含 examples。旧值→新值原因：新增 3 个回归测试文件 169 行、`tree.mbt`/`write_e119.mbt` 增加边界检查与注释、`moon fmt` 换行差异；旧测试文件数 33，新 36 | 2026-12-08 / 2026-12-09 | bacfc91 / 7552646 |
| A30 | 推送后 HEAD 的 CI 四作业全绿（`eff01c1`） | run [48038253356](https://github.com/LL728/mooniso/actions/runs/48038253356)：代码库自身门禁、单元测试 / js、单元测试 / wasm-gc、独立实现对拍 均 success；两处 `Total tests: 138, passed: 138, failed: 0.`；`moonc v1.0.0-rc2+ca74ebe6d`（≥ 验收下限 rc1）；读取侧 CLI、pycdlib 读写、UDF 边界及 wasm-gc 复跑均 `ALL PASS`，`ALL PASS (6 directories)` 两次；内核挂载读写两段 `ALL PASS`；本地同一提交 fmt/check/build/test 双后端 + 四对拍 exit 0 后推送 | 2026-12-08 | eff01c1 |

## 2026-12-08 新增断言（A31–A35）

| 编号 | 断言 | 证据（命令 / 输出） | 日期 | 提交 |
|---|---|---|---|---|
| A31 | `--level` 非法值 0/9/abc 与缺参均为用法错误（exit 2），不生成映像 | `moon run --target wasm-gc cmd/main -- create <out> examples/release_demo/src --level 0` → `ERROR\t--level 只接受 1、2 或 3\t[USAGE]`，exit 2，`exists=False`；9/abc/缺参同；`cli_expectations.py` 新增四条后 js 与 wasm-gc 均 `ALL PASS` | 2026-12-08 | 本轮 |
| A32 | 真实发行版 Alpine virt 3.20.3 全流程可读，119 文件与 pycdlib 逐文件 SHA256 全同 | 官方 URL/SHA256/63,963,136 B；`info` exit 0、`ls` 4 项、`tree` 119 文件 8 目录、`cat` 正文、`verify` `OK`、`extract-all` 119；`real_iso.py` → `compared=119 mismatched=0`、`ALL PASS`。El Torito UEFI section header 曾暴露读侧过度校验，已修 parser 并按规范补回归测试 | 2026-12-08 | 本轮 |
| A33 | 仓库根有第三方组件与许可清单，README 可定位；申报包当前仍只有 LICENSE | `THIRD_PARTY_NOTICES.md` 四节（pycdlib LGPL-2.1 / Linux isofs GPL-2.0 / libarchive BSD-2-Clause / Windows CDFS 专有）；`README.md:204` 链接；`moon.mod` 的 `license` 字段未改 | 2026-12-08 | 本轮 |
| A34 | `udf.iso` 自述改为产物真实版本 UDF 1.02/NSR02 | `NSR02` 3 次、`NSR03` 0 次；pycdlib 仅接受 `udf="2.60"` 入参但源码固定 `udf_nsr.new(2)`；docstring、build 注释、`tools/corpus/README.md` 已改 | 2026-12-08 | 本轮 |
| A35 | Web 场景口径在 README 演示节与 S2 完全一致，不声称浏览器 DOM 可用 | `README.md:170` 与本文 S2 边界段同一句：wasm-gc 库/CLI，不含浏览器 DOM；浏览器需先实现 moonrun 私有 FS 宿主 ABI；无 DOM 截图 | 2026-12-08 | 本轮 |

### A31 `--level` 契约修复

修改点 `cmd/main/main.mbt:470-482`：`--level` 缺参先报用法错误并 `return 2`；解析失败或越界走同一分支，不再 `_ => ()` 静默吞掉。修复后实测：

```text
$ moon run --target wasm-gc cmd/main -- create %TEMP%\level-acceptance\level-0.iso examples/release_demo/src --level 0
ERROR	--level 只接受 1、2 或 3	[USAGE]
exit=2 exists=False
# --level 9 / abc / 缺参：同一行 ERROR，exit=2，exists=False
# --level 1 / 2 / 3：exit=0，正常生成映像
```

`tools/oracle/cli_expectations.py` 的 `check_level_validation()` 锁四条用例；两条后端均通过：

```text
ok   --level 0 被拒绝（退出码 2）
ok   --level 9 被拒绝（退出码 2）
ok   --level abc 被拒绝（退出码 2）
ok   --level 缺参被拒绝（退出码 2）
ALL PASS
```

### A32 真实发行版 ISO 与 El Torito 真实缺陷

来源与固定校验值：

```text
URL    https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-virt-3.20.3-x86_64.iso
SHA256 81df854fbd7327d293c726b1eeeb82061d3bc8f5a86a6f77eea720f6be372261
SIZE   63,963,136 bytes
```

映像不进 git（tracked 文件从 106 增至 108，只多 `THIRD_PARTY_NOTICES.md` 与 `tools/oracle/real_iso.py` 两个文本文件；最大 tracked 文件不变，ISO 二进制不入库）；CI 在「真实发行版 ISO」步骤下载并用 `sha256sum -c` 校验后执行 `python3 tools/oracle/real_iso.py "$ISO" --target wasm-gc`。本机用清华镜像下载，哈希与官方一致。实测输出：

```text
target=wasm-gc
ok   ISO SHA256=81df854fbd7327d293c726b1eeeb82061d3bc8f5a86a6f77eea720f6be372261 size=63963136
ok   info volume_id=alpine-virt 3.20.3 x86_64 bootable=true
ok   ls / 4 项: .alpine-release, apks, boot, efi
ok   tree files=119 dirs=8
ok   cat /.alpine-release = 'alpine-virt-3.20.3 240618'
ok   verify files=119 directories=9 OK
ok   extract-all 119 files, 0 failed
ok   pycdlib 逐文件 SHA256: compared=119 mismatched=0 symlinks_skipped=0
ALL PASS
```

初次读取时 `info` 在打印卷几何后报 `ERROR bad volume descriptor (61330) [E119_DESCRIPTOR]`，`verify` 报 `PROBLEM El Torito 启动目录校验失败`。定位为 `impl/eltorito.mbt` 把 Section Header 当成 32 字节 Validation Entry，强制 16 个小端字之和为 0；Alpine 的 UEFI section header 为 `91 ef 01 00` + 28 个零字节，按 El Torito 1.0 §2.3/EDK2 `ELTORITO_CATALOG::Section`，Section Header 的 4..31 是 28 字节 ID 字符串，本来就没有 checksum/55 AA 字段。已删掉该过度校验，并修正写侧同族问题（0x90=后面还有 header、0x91=最后一个；不向 ID 区写 55 AA/checksum），新增 `impl/eltorito_sections_wbtest.mbt` 回归用例。没有为通过断言放宽 pycdlib 逐文件哈希比对。

### A33 第三方组件清单

新建 `THIRD_PARTY_NOTICES.md`，逐条记录 pycdlib（LGPL-2.1，测试期 oracle，不随包分发、不链接、不改源码）、Linux kernel isofs（GPL-2.0，仅 CI 挂载）、libarchive（BSD-2-Clause，仅手工观察）、Windows CDFS（专有，仅手工观察）。`README.md` 的「来源与许可」段末已加：

```text
第三方组件清单与许可：见 [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)。
```

`moon.mod` 的 `license` 字段保持 `Apache-2.0` 未动；当前已发布 0.7.10 包内仍只有 `LICENSE`，本文为仓库侧新增、下次发布随包进入。

### A34 UDF 自述修正

pycdlib 实测：`PyCdlib().new(udf="1.02"/"2.00"/"2.01")` 全部抛 `PyCdlibInvalidInput: UDF value must be empty (no UDF), or 2.60`；`udf="2.60"` 虽被接受，但 `pycdlib/pycdlib.py:4331` 固定 `self.udf_nsr.new(2)`，产物写 NSR02。`tools/corpus/udf.iso` 字节扫描：

```text
size=565248
NSR02=3  NSR03=0  BEA01=1  TEA01=1
```

`tools/fixtures/udf_corpus.py` 的 docstring 与 `build()` 注释、`tools/corpus/README.md` 的 `udf.iso` 行均已改为「ISO 9660 + UDF 1.02 双格式（pycdlib 只接受 `udf="2.60"` 入参，实际写 NSR02）」。没有新增 2.60 负例：`tools/oracle/udf_bounds.py` 的 metadata/virtual/sparable 三例已覆盖 2.50+ 不支持布局的拒绝路径，现有正向样本不需要 NSR03。

### A35 Web 场景口径

`README.md` 演示节（第 170 行）与本文 S2 边界段使用同一句原文：

```text
口径：Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行；浏览器运行需先实现 moonrun 的私有文件系统宿主 ABI。
```

未写「浏览器可用」，未新增或伪造 DOM 截图。

### 本轮收尾门禁

```text
$ moon fmt --check
Finished. moon: no work to do   # 冷启动会显示 ran N tasks；exit=0

$ moon check --target wasm-gc --deny-warn
Finished. moon: no work to do   # 冷启动会显示 ran N tasks；exit=0

$ moon build --target wasm-gc
Finished. moon: no work to do
Artifacts: LL728/mooniso/cmd/main wasm-gc ...\main.wasm
exit=0

$ moon test --target wasm-gc
Total tests: 139, passed: 139, failed: 0.  exit=0

$ moon test --target js
Total tests: 139, passed: 139, failed: 0.  exit=0

$ python tools/oracle/cli_expectations.py [--target wasm-gc]
ALL PASS  exit=0（两后端）

$ python tools/oracle/pycdlib_read.py [--target wasm-gc]
ALL PASS (6 directories)  exit=0（两后端）

$ python tools/oracle/pycdlib_write.py [--target wasm-gc]
ALL PASS  exit=0（两后端）

$ python tools/oracle/udf_bounds.py [--target wasm-gc]
ALL PASS  exit=0（两后端）
```

真实 ISO 对拍另见 A32（`real_iso.py` 的 `ALL PASS`）；上述命令与输出均为本轮工作树实测。

## 2026-12-10 推送后 CI 复核（A38）

| 编号 | 断言 | 证据（命令 / 输出） | 日期 | 提交 |
|---|---|---|---|---|
| A38 | 推送 `2c31b25` 后 CI 四作业全绿；新增「单目录 300 文件内核挂载」步骤首次 success | run [48343723292](https://github.com/LL728/mooniso/actions/runs/48343723292)，headSha `2c31b25`；`代码库自身门禁` / `单元测试 / wasm-gc` / `单元测试 / js` / `独立实现对拍` 全部 success；两测试作业各 `Total tests: 149, passed: 149, failed: 0.`；`moonc v1.0.0-rc2+ca74ebe6d`（≥ 验收下限 rc1）；真实发行版 ISO 步骤 success；内核挂载读写两段 `ALL PASS`；300 文件步骤 16:05:05Z 通过（`find … -eq 300` + 逐文件 `cmp`） | 2026-12-10 | 2c31b25 |

该步骤在合入前连续失败四次，每次均为 CI 脚本自身问题、非库缺陷；四次根因与修复：

```text
48337779243  sudo mkdir 建出的源目录归 root → 非 sudo printf Permission denied
48339047032  假定挂载名为小写 f000.txt（map=off 不做转换）
48339975470  改假定为大写 F000.TXT，仍不存在
48341083648  printf 'f%s' "000" 把 000 当八进制得 f0，不是 f000
48342508797  ls 实测挂载名为 F000.TXT;1（保留 ISO 版本号后缀），精确匹配失败
             → 最终改为 find -iname "$N.txt*" 前缀匹配，不假定大小写与后缀
```

每次失败时 `create` 均成功、`find | wc -l` 均为 300，说明写侧行为正常，问题只在比对脚本。

## 2026-12-09 推送后 CI 复核（A36）

| 编号 | 断言 | 证据（命令 / 输出） | 日期 | 提交 |
|---|---|---|---|---|
| A36 | 推送 `a437d1f` 后 CI 四作业全绿；新增真实发行版 ISO 步骤首次在 GitHub runner 上实跑 success | run [48227946883](https://github.com/LL728/mooniso/actions/runs/48227946883)，headSha `a437d1f68726465461441103084ebceee96bd1b7`，04:22:09Z–04:27:14Z；`代码库自身门禁` / `单元测试 / wasm-gc` / `单元测试 / js` / `独立实现对拍` 全部 success；真实 ISO 步骤 04:22:38Z–04:27:09Z success；`sha256sum -c` → `OK`，下载 61.00M（318 MB/s）；`real_iso.py` → `ALL PASS`（info、ls 4 项、tree 119/8、cat、verify 119/9、extract-all 119、pycdlib `compared=119 mismatched=0`）；两测试作业各 `Total tests: 139, passed: 139, failed: 0.`；四个对拍脚本双后端及内核挂载两段均 `ALL PASS` | 2026-12-09 | a437d1f |

```text
$ gh run view 48227946883 --repo LL728/mooniso --json status,conclusion,jobs
status=completed  conclusion=success
代码库自身门禁        success
单元测试 / wasm-gc    success  139/139
单元测试 / js         success  139/139
独立实现对拍          success

# 真实 ISO 步骤（第 18 步）日志摘录
/tmp/alpine-virt-3.20.3-x86_64.iso: OK
ok   ISO SHA256=81df854fbd7327d293c726b1eeeb82061d3bc8f5a86a6f77eea720f6be372261 size=63963136
ok   info volume_id=alpine-virt 3.20.3 x86_64 bootable=true
ok   ls / 4 项: .alpine-release, apks, boot, efi
ok   tree files=119 dirs=8
ok   cat /.alpine-release = 'alpine-virt-3.20.3 240618'
ok   verify files=119 directories=9 OK
ok   extract-all 119 files, 0 failed
ok   pycdlib 逐文件 SHA256: compared=119 mismatched=0 symlinks_skipped=0
ALL PASS
```

这是新增「真实发行版 ISO」步骤第一次在 GitHub runner 上执行；`dl-cdn.alpinelinux.org` 在 runner 上可达，下载耗时约 0.2 秒（318 MB/s），脚本部分约 4 分 31 秒。未删除或弱化该步骤。

## 2026-12-09 阻断缺陷修复（A37）

| 编号 | 断言 | 证据（命令 / 输出） | 日期 | 提交 |
|---|---|---|---|---|
| A37a | 写侧单目录多文件不丢条目（Rock Ridge 开/关） | `root keeps 20/50/300 files with Rock Ridge`、`root keeps 20/50/300 files without Rock Ridge`、`subdirectory keeps 25 files with Rock Ridge` 共 7 条用例覆盖根目录与子目录、RR 开/关；`moon test --target wasm-gc` → `Total tests: 149, passed: 149, failed: 0`；CLI 300 文件 `create` 后 `ls` 300 行、`verify` → `files=300` / `OK` / exit 0；修复前 20 文件默认 RR 的旧映像 `ls` 仅 16、`verify` 报 `files=16` | 2026-12-09 | 7552646 |
| A37b | `verify` 检出目录声明尺寸不足 / 尾部非零 | 旧 20 文件映像 `verify` → `PROBLEM 主卷与 Joliet 卷的根目录条目数不一致（16 vs 20）`，exit 1；修复后的 20 文件映像 `verify` → `files=20` / `OK`，exit 0；`validate detects a record crossing the declared directory end`（无 Joliet，PVD 声明 1024）也报 `目录声明大小` | 2026-12-09 | 7552646 |
| A37c | 读取侧损坏目录记录长度不再静默返回空 | `ls <len255.iso> /` → `ERROR bad volume descriptor (255) [E119-DESCRIPTOR]`，exit 1；`list_dir rejects a directory record length beyond the sector` 用例断言 `BadDescriptor`；`cli_expectations.py` 新增 `ls` 损坏目录记录退出码 1 断言 | 2026-12-09 | 7552646 |
| A37d | 外部实现能看到 300 文件目录的全部内容 | `pycdlib_write.py` 新增 300 文件用例：`external_count=300`、`mismatched=0`；js 与 wasm-gc 两后端均 `ALL PASS`；脚本每次生成映像后由 pycdlib 逐文件读取并与源字节比对 | 2026-12-09 | 7552646 |
| A37e | CI 内核第三判据覆盖单目录 300 文件、默认 Rock Ridge | `.github/workflows/ci.yml` 新增「内核挂载 —— 单目录 300 文件（Rock Ridge 开启）」：生成 300 文件 → `create` → Linux `mount -t iso9660` → `find` 计数 300 → 逐文件 `cmp`；本机无 Linux 内核挂载条件，待 CI 实跑 | 2026-12-09 | 7552646 |

0.7.11 发版材料已准备（`moon.mod`、CHANGELOG、README 安装行），但 `moon publish` 未执行；发布包与 fresh 工程 `moon add LL728/mooniso@0.7.11` 验证尚未进行，等待发布授权。

### S1–S4 四场景最小路径

S1 CI 自检（本机，Windows，无需 root）：

```text
$ moon test --target wasm-gc
host_bytes=41046
Total tests: 139, passed: 139, failed: 0.
```

同日四个对拍脚本 exit 0：

```text
python tools/oracle/cli_expectations.py  -> ALL PASS
python tools/oracle/pycdlib_read.py      -> ALL PASS (6 directories)
python tools/oracle/pycdlib_write.py     -> ALL PASS
python tools/oracle/udf_bounds.py        -> ALL PASS
```

S2 wasm-gc 目标下的库/CLI 调用：列镜像取文件（先 `moon build --target wasm-gc`，再直接用 moonrun 跑 `main.wasm`；不含浏览器 DOM 内运行）：

```text
$ moonrun _build/wasm-gc/debug/build/cmd/main/main.wasm -- ls tools/corpus/joliet.iso
Hello.txt	file	15	2026-11-07T00:56:51
资料	dir	2048	2026-11-07T00:56:51

$ moonrun _build/wasm-gc/debug/build/cmd/main/main.wasm -- cat tools/corpus/joliet.iso /hello.txt
joliet fixture
```

边界：`main.wasm` 的导入段 27 项中 25 项来自 `__moonbit_fs_unstable`（2026-12-08 用脚本解析导入段实测：`imports_total=27`、`fs_unstable=25`），是 moonrun 的私有文件系统宿主 ABI，不是 WASI。浏览器 DOM 内运行需先实现这套带 GC 对象协议的宿主函数，本台账不把 wasm-gc CLI 当成浏览器证据，也不提供 DOM 截图。口径：Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行；浏览器运行需先实现 moonrun 的私有文件系统宿主 ABI。

S3 发布物制作（BIOS + UEFI 双启动 + boot info table）：

```text
$ moon run --target wasm-gc cmd/main -- create <out.iso> examples/release_demo/src --boot boot.bin --efi efi.img --boot-info-table
boot info table: on
boot image: boot.bin
efi image: efi.img
created <out.iso> from examples/release_demo/src

# 产物 75,776 字节
$ moon run --target wasm-gc cmd/main -- info <out.iso>
boot_platform=0
boot_entry_1=platform=239,sectors=4,load_lba=31
```

S4 归档按需取字节（UDF 视角，offset=2、length=3）：

```text
$ moon run --target wasm-gc cmd/main -- udf-cat tools/corpus/udf.iso /hello.txt 2 3
llo
```

S4b 16 GiB 映像 / 6 GiB 文件（`ImageSource` 空源，无后备文件、不分配 16 GiB）：

```text
$ moon new probe && cd probe && moon add LL728/mooniso@0.7.10
# cmd/main/moon.pkg：import { "LL728/mooniso" } + pkgtype(kind: "executable")
$ moon run cmd/main
```

`cmd/main/main.mbt`（19 行，满足「≤20 行」）：

```moonbit
fn main {
  let total = 17179869184L
  let source = @mooniso.ImageSource::new(total, fn(offset, length) {
    Bytes::make(length, (offset & 0xFFL).to_int().to_byte())
  })
  println("declared_total=\{source.length()}")
  try {
    let chunk = source.read_at(6442450944L, 16)
    println("read_at_6GiB: len=\{chunk.length()} first=\{chunk[0]}")
  } catch {
    _ => println("read_at_6GiB: ERROR")
  }
  try {
    let _ = source.read_at(total, 1)
    println("past_end: no error")
  } catch {
    _ => println("past_end: Truncated")
  }
}
```

当日输出：

```text
declared_total=17179869184
read_at_6GiB: len=16 first=b'\x00'
past_end: Truncated
```

端到端的 UDF 解析路径另有单测：`moon test --target wasm-gc -f "*16 GiB*"` → `host_bytes=41046`、`Total tests: 1, passed: 1, failed: 0.`，即 16 GiB 虚拟映像里读 6 GiB 文件，宿主累计只读 41,046 字节。

### HEAD bacfc91 的 workflow_dispatch（run 48034870024）

作业结论：

```text
代码库自身门禁        success
单元测试 / js         success
单元测试 / wasm-gc    success
独立实现对拍          success
```

日志原文摘录：

```text
单元测试 / js       Total tests: 138, passed: 138, failed: 0.
单元测试 / wasm-gc  Total tests: 138, passed: 138, failed: 0.
独立实现对拍        ALL PASS (6 directories)
独立实现对拍        ALL PASS (6 directories)
独立实现对拍        内核挂载 —— 读取侧  ALL PASS
独立实现对拍        内核挂载 —— 写入侧（生成物挂载后按内容逐字节比对）  ALL PASS
```

该次 CI 的 `moonc` 为 `v1.0.0-rc2+ca74ebe6d (2026-12-04)`，本机为 `v0.10.20+65efd5b93 (2026-11-05)`。A21 记录的是下限 `>= 1.0.0-rc1`，rc2 满足下限；rc1 的具体版本号已随时间前进。

### moon search 当日复跑（2026-12-08）

```text
$ moon search iso9660
1 module found

LL728/mooniso@0.7.10 (256 downloads)

$ moon search udf
1 module found

LL728/mooniso@0.7.10 (256 downloads)
```

申报书第 12 行「`moon search iso9660`、`udf` 均无同类」在当日仍成立：两条查询都没有非 mooniso 的模块；mooniso 自身因 0.7.10 已发布而出现在结果里。

### 过期数字口径

- 提交数：`git rev-list --count d8f7dd9` = 101（0.7.8 发布提交，2026-12-05）；本轮开始时 `git rev-list --count HEAD` = 117（bacfc91），加入本条台账提交后为 118。`git diff --name-only d8f7dd9 HEAD -- impl cmd facade.mbt` 输出为空，`git diff-tree --root` 逐提交检查空提交数为 0——多出的提交只改文档、示例、demo 工具与 `moon.mod` 版本号，不改库代码。
- 0.7.8：`moon view LL728/mooniso --versions` 依次列出 `0.7.10 / 0.7.9 / 0.7.8 / 0.7.7 …`；本地 registry index 中 0.7.8 的 `yanked` 为 `false`。`registry/cache/LL728/mooniso/0.7.8.zip` 与 `0.7.10.zip` 内 51 个代码/包声明文件（`impl/*.mbt` 44、`cmd/main/*`、`facade.mbt`、各 `moon.pkg`）逐文件 SHA256 全部相同，差集为 0。
- 行数：`impl` 非测试 11 文件 4,380 行 + `cmd/main/main.mbt` 684 行 + 根 `facade.mbt` 22 行 = 5,086 行；测试 33 个 `impl/*wbtest.mbt` 共 2,912 行。`examples/` 两个示例另计 81 行（35 + 46），并入后为 5,167 行。
- 0.7.11 复测（2026-12-09，同一 `wc -l` 口径，不含 examples）：库 5,286 行 = `impl` 非测试 4,573 + `cmd/main` 691 + 根 `facade.mbt` 22；测试 3,103 行 = 36 个 `impl/*wbtest.mbt`。旧值 5,086 / 2,912 是更早提交的口径，在当前 HEAD 上已不能直接复现；相对旧值增加库代码 200 行、测试 191 行，来自本轮 3 个测试文件 169 行、`tree.mbt` / `write_e119.mbt` 的边界检查与注释，以及 `moon fmt` 换行差异。测试文件数 33 → 36。

## A39 本轮验收整改（2026-12-12）

- 版本口径：`v0.7.8` = `d8f7dd9`（101 提交、138 单测）；`v0.7.11` = `af2bb0b`
  （132 提交、149 单测）。本地 annotated tag `v0.7.8` 已建；远端仍只有 `v0.7.11`，
  补推需 `git push origin v0.7.8`。
- 本期范围：`d8f7dd9..HEAD` 31 提交、38 文件、+1919/−111；空提交 0、仅格式化 0。
  详见 `docs/scope-this-round.md`。
- 发布包：0.7.11 zip 109 条目，含 `LICENSE`（11,560 B）与
  `THIRD_PARTY_NOTICES.md`（1,988 B），`tools/` 31 条目；zip 与 tag 逐文件一致
  （`package_manifest.py`，109/109，0 mismatch）。包内 NOTICES 文本仍是 0.7.10
  口径，仓库已改，0.7.12 未发布。
- 新增 12 条用例：`acceptance_boundary_wbtest.mbt` 8 条 +
  `negative_wbtest.mbt` 新增 4 条；本地 wasm-gc / js 各 161/161。
- 新增内容哈希差分 `content_hash.py`：4 映像、7 目录、10 文件、0 mismatch；
  `BIG.BIN` 5000 B 三段内容哈希与 pycdlib 一致。
- 干净 clone（af2bb0b）149/149 双后端 + 两个示例退出 0；mooncakes 0.7.11 解压包
  同样 149/149 + 示例退出 0；空工程 `moon add` 后示例退出 0。
- README 已补安装/CLI 十命令真实输出/明确不支持清单。
- 完整命令与输出见 `docs/acceptance-2026-12-12.md`。

## A40 工具链验收下限收紧至 1.0.0-rc3（2026-12-29）

- 改动：README 与 ci.yml 三处把工具链下限由 `1.0.0-rc1/rc2` 统一为 `1.0.0-rc3`；
  spec-gate 新增「工具链版本门禁」步骤：先 `moon version --all` 留证，再由 python3 解析
  moonc 版本，低于 `1.0.0-rc3` 则 `exit 1`；后端矩阵与对拍作业保留 `moon version --all`
  留证步骤。
- 本地：工具链升级至 latest（`moon 0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`）；
  `moon fmt --check`、`moon check --target wasm-gc --deny-warn`、`moon build --target wasm-gc`、
  `moon test --target wasm-gc`、`moon test --target js` 均 exit 0，双后端
  `Total tests: 167, passed: 167, failed: 0.`；`moon run --target js examples/roundtrip`、
  `moon run --target wasm-gc examples/readme_demo` 退出 0。
- CI：run [52533768243](https://github.com/LL728/mooniso/actions/runs/52533768243)，
  head `1737ce0`，四作业（代码库自身门禁 / 单元测试 wasm-gc / 单元测试 js / 独立实现对拍）
  全部 success；spec-gate 日志 `moonc v1.0.0-rc3+59b6157b9 (2026-12-22)`，门禁结论
  `moonc 1.0.0-rc3 验收下限 1.0.0-rc3 -> 满足`；两测试作业各
  `Total tests: 167, passed: 167, failed: 0.`。
- 范围：仅 README.md / ci.yml / docs 改动；`moon.mod` 版本仍 `0.7.14`，`impl/`、`cmd/`、
  `facade.mbt` 与 tag v0.7.14 逐字节一致；mooncakes 未重新发布，`moon view LL728/mooniso`
  仍 `Latest: 0.7.14`。

### 判定执行方式

- 验收以 push 触发的 GitHub Actions run 为准，四作业必须全部 `success`：`代码库自身门禁`、`单元测试 / wasm-gc`、`单元测试 / js`、`独立实现对拍`；工具链下限由 `spec-gate` 的「工具链版本门禁（moonc >= 1.0.0-rc3，留证并校验）」步骤强制。
- run [52729601759](https://github.com/LL728/mooniso/actions/runs/52729601759)（head `18cb49de`，2026-12-30）四作业结论：`代码库自身门禁` success、`单元测试 / wasm-gc` success、`单元测试 / js` success、`独立实现对拍` success。
- 两测试作业原始日志行：`Total tests: 167, passed: 167, failed: 0.`（离线导出 `docs/archive/ci-evidence-52729601759.txt` 第 90、107 行；复核 `gh run view 52729601759`）。

## 验收判据台账、run ID 与离线证据索引（2026-12-30 自 README 迁入）

### 发布点与 run 台账

- 当前发布点 `0.7.14` / `63739ae`；发布点之后 master 只追加文档、验收记录与测试工具，`impl/`、`cmd/`、`facade.mbt` 与 tag 逐字节一致（`git diff --stat 'v0.7.14^{}' HEAD -- impl/ cmd/ facade.mbt` 为空）。
- 整改提交 `be44bc4` 的 [run 48992196408](https://github.com/LL728/mooniso/actions/runs/48992196408) 四个作业全部 success，`单元测试 / wasm-gc` 与 `单元测试 / js` 各有 `Total tests: 167, passed: 167, failed: 0.`；该提交之后每个文档提交各自触发新 run，历史列表见仓库 Actions 页。
- run [52729601759](https://github.com/LL728/mooniso/actions/runs/52729601759)（head `18cb49de`，2026-12-30）四作业 success，两测试作业各 `Total tests: 167, passed: 167, failed: 0.`（见 A40 判定执行方式与离线证据）。
- 0.7.8 发布提交 `d8f7dd9` 的 [run 47512595450](https://github.com/LL728/mooniso/actions/runs/47512595450) 三个作业全部 success，两个测试作业各为 `138/138`（历史值）。

### 离线证据

**拿不到 GitHub 时看离线证据**（均由仓库脚本导出，内容为当次原始输出）：

- CI：[docs/ci-evidence-51739621348.txt](ci-evidence-51739621348.txt)（head `7edd551`，2026-12-25 历史绿色 run 快照（离线证据），最新 HEAD 的 CI 状态以 GitHub Actions 页为准，四作业 success、两测试作业各 `Total tests: 167, passed: 167, failed: 0.`、内核挂载 23/24/25 全 success；该提交只改文档与证据脚本，`git diff 649e799 HEAD -- impl cmd examples facade.mbt` 为空）、
  [docs/archive/ci-evidence-52729601759.txt](archive/ci-evidence-52729601759.txt)（head `18cb49de`，2026-12-30 本轮导出，四作业 success，第 90/107 行两处 `167/167`）、
  [docs/archive/ci-evidence-51724474835.txt](archive/ci-evidence-51724474835.txt)（head `c45a074`）、
  [docs/archive/ci-evidence-49516990487.txt](archive/ci-evidence-49516990487.txt)（head `021f5b4`，2026-12-15 绿色 run）、
  [docs/archive/ci-evidence-49466276592.txt](archive/ci-evidence-49466276592.txt)（head `856cc77`，上一轮）、
  [docs/archive/ci-evidence-49323272864.txt](archive/ci-evidence-49323272864.txt)（head `9ddf65c`）、
  [docs/archive/ci-evidence-49322099070.txt](archive/ci-evidence-49322099070.txt)（head `6b1cf08`）、
  [docs/archive/ci-evidence-48995331362.txt](archive/ci-evidence-48995331362.txt)（head `707659b`）、
  [docs/archive/ci-evidence-48992196408.txt](archive/ci-evidence-48992196408.txt)（head `be44bc4`）、
  [docs/archive/ci-evidence-48988351997.txt](archive/ci-evidence-48988351997.txt)（head `9a6506a`）、
  [docs/archive/ci-evidence-48981071890.txt](archive/ci-evidence-48981071890.txt)、
  [docs/archive/ci-evidence-48978468788.txt](archive/ci-evidence-48978468788.txt)；每份含四作业步骤结论 + 关键日志行；重跑：`python tools/oracle/export_ci_evidence.py --run <runid>`。
- mooncakes：包页面 `https://mooncakes.io/docs/LL728/mooniso`（200，title 为 `LL728/mooniso - mooncakes.io`；注意 `https://mooncakes.io/LL728/mooniso` 是 SPA 的 "Page not found" 壳页，不可当证据）。[docs/evidence/mooncakes-evidence.txt](evidence/mooncakes-evidence.txt) 记录页面可达性、注册表 `created_at`/`checksum`、本地 zip SHA256 与 checksum 相等、`same=117 mismatched=0`（2026-12-30 重导出）；重跑：`python tools/oracle/export_registry_evidence.py --version 0.7.14`。包页 README 为 0.7.13 时期快照，口径见 [docs/registry-snapshot.md](registry-snapshot.md)。
- 匿名可访问性与工程记录：[docs/evidence/github-public-evidence-2026-12-25.txt](evidence/github-public-evidence-2026-12-25.txt)（2026-12-25 无凭据请求 GitHub API 的原始结果：`private=false`、最新提交 `c45a074`、提交分页末页 161、Issues 0、PRs 0、最近 5 次 run 与 tag 列表；[docs/evidence/github-public-evidence.txt](evidence/github-public-evidence.txt) 是 2026-12-17 的历史快照）；重跑：`python tools/oracle/anonymous_access_probe.py`。
- 申报书定稿：[docs/proposal.md](proposal.md)（仓库内脱敏副本；仓库外提交版保留参赛者身份字段，两者差异仅在身份与口径字段，SHA256 与逐行核对记录在验收文档 §16.2）。申报书与 `docs/proposal.md` 中的提交数（161 / 159）均为 2026-12-25 前后的数据快照，当前提交数以 `git rev-list --count HEAD` 为准。
