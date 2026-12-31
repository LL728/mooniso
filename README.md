# mooniso

纯 MoonBit 的 ISO 9660（ECMA-119）光盘映像读写库。读一张光盘、造一张光盘，都不需要 FFI、不需要 root、不需要系统装 7-Zip。

现成路线要么挂 C 库或调 `mount`/`isoinfo`（wasm-gc 下不成立、CI 要提权），要么移植 libcdio 一类 LGPL 实现（许可传染）。本项目按规范自己解析字节，第三方实现只在测试期当判据。

## 目录

- [项目目标](#项目目标) · [安装方式](#安装方式) · [使用方法](#使用方法) · [示例](#示例) · [复现](#复现)
- [快速入口](#快速入口) · [工程记录](#工程记录) · [来源与许可](#来源与许可)

## 构建工具链
- 验收下限 `moonc >= v1.0.0-rc3`；本机实测 `moon 0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`；CI 由 `spec-gate` 版本门禁强制。
- 自证：`moon version --all && moon test --target wasm-gc` → `moon 0.1.20261218 (6ec65ea 2026-12-18)`、`moonc v1.0.0-rc3+59b6157b9 (2026-12-22)`、`Total tests: 168, passed: 168, failed: 0.`。

## 快速入口

- 安装：`moon add LL728/mooniso`，最小读写示例见[安装方式](#安装方式)。
- 命令行：`moon run --target wasm-gc cmd/main -- ...`，十个子命令见[使用方法](#使用方法)。
- 示例与演示见[示例](#示例)；测试判据与复现见[复现](#复现)。
- 逐条验收断言 A01–A40、run 台账与离线证据：[docs/acceptance.md](docs/acceptance.md)。
- 注册表快照口径：[docs/registry-snapshot.md](docs/registry-snapshot.md)。

## 项目目标

纯 MoonBit 实现 ISO 9660 / Joliet / Rock Ridge / El Torito 读写与 UDF 1.02 单分区只读；不依赖 FFI、root 或外部工具，第三方实现只在 CI 中作为独立判据。

| 规范 | 读 | 写 | 独立判据 |
|---|---|---|---|
| ECMA-119（ISO 9660） | 卷描述符链、目录记录、多段文件、路径解析、L/M 路径表 | 名字级别 1/2/3、目录记录、L/M 路径表、块分配 | pycdlib、Linux 内核 isofs（CI 挂载）、Windows CDFS（手工观察） |
| Joliet | 补充卷描述符、UCS-2 名字（含代理对） | 完整目录树 + UCS-2 路径表 | pycdlib、Windows 挂载 |
| IEEE P1282（SUSP / Rock Ridge） | SP / ER / RR / NM / PX / SL / CE | NM / PX / SL / TF，1.09 与 1.12 两版 | pycdlib |
| El Torito | 启动目录、默认启动项、UEFI section header | 启动记录卷描述符 + 启动目录（BIOS/UEFI 双启动，多 section），可选 boot info table | pycdlib、mkisofs 约定 |
| ECMA-167（UDF） | UDF 1.02 单分区只读：Anchor → 描述符序列 → File Set → File Entry / 间接条目 / 分配扩展 → FID；支持 short_ad、long_ad 与 ICB Flags=0x0003 嵌入式数据；64 位长度，经 `ImageSource` 按 2048 B 块读取 | —（只读） | pycdlib 的 UDF 视角；udftools/mkudffs 纯 UDF 1.02 空卷 |

**读写边界**：读取支持 ISO 9660 / Joliet / Rock Ridge / El Torito / UDF 1.02（只读）；写入支持 ISO 9660 level 1/2/3 + Joliet + Rock Ridge 1.09/1.12 + El Torito（BIOS/UEFI 双启动）。UDF 只读，不提供写入；UDF 1.50 / 2.00 不声明完整兼容。

- 大映像：`ImageSource` 用 64 位总长度 + 64 位 `read_at` 按块读取，16 GiB 虚拟映像中读 6 GiB 文件的端到端用例见 [impl/source_bigimage_wbtest.mbt](impl/source_bigimage_wbtest.mbt)；`Bytes` 索引上限约 2 GiB，`read_file` 超限报错，大文件用 `read_range`。
- 明确不支持：UDF 写入、UDF 1.50 / 2.00 完整兼容、元数据 / 虚拟 / Sparable 分区、VAT、多区段写入、zisofs、HFS/HFS+ 混合、FFI 绑定、浏览器 DOM 内运行；`read_file` 的整文件物化上限为 ISO 9660 2 GiB / UDF 2 GiB−1（UDF `read_range` 支持 64 位偏移）。
- 条款级对照见 [docs/conformance.md](docs/conformance.md)；字节级坑位见 [docs/format-notes.md](docs/format-notes.md)。

## 安装方式

- 工具链：`moonc >= v1.0.0-rc3`（本机 `moon 0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`）；Node.js ≥ 22 用于 `--target js`；Python ≥ 3.10 + `pycdlib` 仅 `tools/oracle/*.py` 对拍脚本需要。
- 安装命令：

```bash
moon new mooniso-demo
cd mooniso-demo
moon add LL728/mooniso
moon add moonbitlang/x@0.5.7
moon update
```

`moon.mod` 的 `import` 段应同时包含 `"LL728/mooniso"` 与 `"moonbitlang/x@0.5.7"`；仓库根目录直接运行测试/示例时执行 `moon update` 即可。

```moonbit
// 读一张映像（bytes 由调用方提供，例如 @fs.read_file_to_bytes(path)）
let image = @mooniso.IsoImage::open(bytes)
println(image.volume_id())
for entry in image.walk("/") { println("\{entry.path}\t\{entry.size}") }
let data = image.read_file("/HELLO.TXT")
let head = image.read_range("/BIG.BIN", 0, 4096)

// 造一张映像
let builder = @mooniso.IsoBuilder::new()
builder.add_directory("/Docs")
builder.add_file("/Docs/note.md", @utf8.encode("# note")) // 内容需为 Bytes
builder.add_symlink("/link.txt", "/Docs/note.md")
let image_bytes = builder.build() // -> Bytes
```

`@utf8` 来自 `moonbitlang/core/encoding/utf8`，需在 `moon.pkg` 中 import；可编译等价示例见 [examples/readme_demo](examples/readme_demo)。包结构：`LL728/mooniso` 是对外门面（只转出类型），实现全在 `LL728/mooniso/impl`。

### 注册表快照说明

mooncakes 包页展示的 README 是 0.7.13 时期快照，不代表当前仓库；当前口径以 `README.md`、`docs/acceptance.md`、`.github/workflows/ci.yml` 为准。详见 [docs/registry-snapshot.md](docs/registry-snapshot.md)，注册表导出证据见 [docs/evidence/mooncakes-evidence.txt](docs/evidence/mooncakes-evidence.txt)。

## 使用方法

以下命令在仓库根目录执行（`cmd/main` 是相对路径）；输出为 `moon run --target wasm-gc cmd/main -- ...` 实测，退出码 0 成功 / 1 映像或 I/O 错误（含 `verify` 发现结构问题）/ 2 用法错误。

| 子命令 | 作用 |
|---|---|
| `info <iso>` | 卷信息与启动信息 |
| `ls <iso> [path]` | 列一级目录 |
| `tree <iso> [path]` | 递归列出子树 |
| `cat <iso> <path>` | 输出文件内容（按 UTF-8 解码） |
| `extract <iso> <path> <out>` | 落盘单个文件（父目录须已存在） |
| `extract-all <iso> <dir>` | 整树导出，分别报告跳过的符号链接、不安全路径与写失败数 |
| `verify <iso>` | 结构体检：目录数、文件数、字节数、问题清单 |
| `udf-ls <iso> [path]` | 走 UDF 视角列目录 |
| `udf-cat <iso> <path>` | 走 UDF 视角读文件 |
| `create <out.iso> <dir>` | 从目录生成映像；支持 `--boot` `--efi` `--link` `--level` `--rr` `--no-rr` `--boot-info-table` |

```bash
moon run --target wasm-gc cmd/main -- info tools/corpus/minimal.iso
moon run --target wasm-gc cmd/main -- verify tools/corpus/minimal.iso
moon run --target wasm-gc cmd/main -- create out.iso examples/release_demo/src --boot /boot.bin --efi /efi.img --rr 112 --level 2
```

`tools/corpus/*.iso` 已由 `.moonignore` 从发布包排除（发布包约 0.31 MB，已发布 0.7.14 仍含这些文件）；在发布包内跑前两条命令前，先执行 `python tools/fixtures/build_corpus.py` 按规范重建语料，脚本与 `tools/expected/` 均在包内。

`moon run cmd/main -- --help` 打印全部子命令与参数形态；错误行末尾带规范编号（如 `[E119-TRUNCATED]`、`[PATH-NOT-FOUND]`）。`extract` 不创建父目录，整树导出用 `extract-all`。完整十命令真实输出与 `create` 发布物示例见 [docs/usage-examples.md](docs/usage-examples.md)。

大映像读取走 `@mooniso.ImageSource::new(total, fn(offset, length) { ... })` + `@mooniso.UdfImage::open_with_source(source)`，只取请求区间；接口与边界见 [impl/source.mbt](impl/source.mbt)。

## 示例

```bash
moon run --target js examples/roundtrip          # 造映像 → 读回 → 列树 → 结构体检
moon run --target wasm-gc examples/readme_demo   # README 最小示例的可编译等价版本
```

`docs/demo/` 与 `tools/corpus/*.iso` 已由 `.moonignore` 从发布包排除（已发布 0.7.14 仍含），因此下列演示与运行记录用 GitHub 绝对链接，包内与仓库内均可点开：

- 演示：[正式版视频](https://github.com/LL728/mooniso/blob/master/docs/demo/mooniso-demo-official.mp4)、[终端动画版](https://github.com/LL728/mooniso/blob/master/docs/demo/mooniso-demo.mp4)、[poster](https://github.com/LL728/mooniso/blob/master/docs/demo/poster.png)
- wasm-gc 后端 CLI 运行记录：[wasm-gc-cli.txt](https://github.com/LL728/mooniso/blob/master/docs/demo/wasm-gc-cli.txt)（同内容渲染图 [wasm-gc-cli.png](https://github.com/LL728/mooniso/blob/master/docs/demo/wasm-gc-cli.png)）；Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行。
- `create` 发布物示例（BIOS + UEFI 双启动、真实输出、大小与 SHA256）：[docs/usage-examples.md](docs/usage-examples.md)
- 素材、录制工具与第三方状态：[docs/demo/README.md](https://github.com/LL728/mooniso/blob/master/docs/demo/README.md)

## 复现

五类互不相同的判据，任何一类失败都会让 CI 变红：

1. **单元测试 168 个**：wasm-gc 与 js 双后端各 168/168，负例覆盖截断、魔数破坏、both-endian 不一致、非法记录长度、越界 extent、32 位回绕、目录环、分配覆盖不足、超 4 GiB 长度、数据源越界与短读；另含 `mkudffs` 纯 UDF 1.02 卷暴露的 ICB Flags=0x0003 嵌入目录/文件回归。
2. **与 pycdlib 对拍**：读取侧对 Joliet / Rock Ridge / El Torito / UDF 共 6 个目录逐条比对名字、类型、大小，写入侧把生成的映像交回 pycdlib 读并比对目录树、启动项、UEFI 分节、符号链接目标，双后端各跑一遍。
3. **内核挂载**：CI 用 Linux iso9660 驱动挂载自建映像并按内容逐字节比对，驱动只认规范不认我们的代码。
4. **可复现性**：仓库内测试映像由 `tools/fixtures/build_corpus.py` 按规范构造，CI 每次重建并 `git diff --exit-code`。
5. **真实发行版映像**：CI 下载 Alpine virt 3.20.3（SHA256 `81df854f…`，63,963,136 B，不入库），执行 CLI 全链路并由 pycdlib 逐文件取内容做 SHA256 比对。

三条复现命令：

```bash
moon add LL728/mooniso@0.7.14
moon test --target wasm-gc
python tools/oracle/pycdlib_read.py
```

预期输出：`Using cached LL728/mooniso@0.7.14`、`Total tests: 168, passed: 168, failed: 0.`、`ALL PASS (6 directories)`。完整 A01–A40、run 台账、离线证据清单与判定执行方式见 [docs/acceptance.md](docs/acceptance.md)；工具链版本门禁见 [.github/workflows/ci.yml](.github/workflows/ci.yml)。

## 工程记录

本项目采用直接提交 master + CHANGELOG 记账，不使用 feature 分支与 PR；Issues 与 Pull Requests 为 0 是记录方式的结果，问题单与逐项证据落在 [docs/acceptance.md](docs/acceptance.md) 与 [CHANGELOG.md](CHANGELOG.md)。

- 口径说明：平台提交的申报书为 v1.0 基线（0.7.8 / 101 提交 / 138 单测）；当前验收基线为 0.7.14 / 168 单测（含 2026-12-31 嵌入数据回归）/ 提交数以 `git rev-list --count HEAD` 为准，验收以 12-31 23:59 仓库快照为准，本轮不改申报书（仓库内只读副本见 [docs/proposal.md](docs/proposal.md)）。
- 最近一次全绿 run：[52772544889](https://github.com/LL728/mooniso/actions/runs/52772544889)（2026-12-30，head `5c71cc6`，四作业 success）。文档提交会不断产生新 run，HEAD 的 CI 状态以 Actions 页面最新一次 run 为准，不按文中 run 号判断。
- 提交历史：https://github.com/LL728/mooniso/commits/master
- 可复现交付索引与范围说明：[docs/delivery-index.md](docs/delivery-index.md)、[docs/scope-this-round.md](docs/scope-this-round.md)
- AI 辅助范围与人工复核：[docs/ai-disclosure.md](docs/ai-disclosure.md)；赛事章程：[docs/charter.md](docs/charter.md)、[docs/charter-clauses.md](docs/charter-clauses.md)

## 来源与许可

原创实现，未移植任何第三方源码。规范依据：ECMA-119、ECMA-167 / ISO 13346、El Torito Bootable CD-ROM Format Specification 1.0、IEEE P1282、Joliet Specification 1.0。行为仅对照 pycdlib（LGPL-2.1）与 Linux 内核 isofs；libarchive 与 Windows CDFS 只作手工观察。全部只作测试判据，不随包分发。第三方组件清单见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)，许可为 Apache-2.0，见 [LICENSE](LICENSE)。

## 版本

当前仓库为 `0.7.14` 代码加 2026-12-31 嵌入数据回归（单测 168/168 双后端全绿）；已发布包为 `0.7.14`（2026-12-12 发布，单测 167/167）。完整版本演进与每项修复提交号见 [CHANGELOG.md](CHANGELOG.md)。
