# mooniso

纯 MoonBit 的 ISO 9660（ECMA-119）光盘映像读写库。读一张光盘、造一张光盘，都不需要 FFI、不需要 root、不需要系统装 7-Zip。

现成的路线只有两条：挂 C 库或调 `mount`/`isoinfo`——wasm-gc 下不成立、CI 里要提权；或者移植 libcdio 一类 LGPL 实现——许可传染。本条路线是自己按规范解析字节，第三方实现只在测试期当判据。

## 快速入口

- 安装：`moon add LL728/mooniso`，最小读写示例见 [安装与最小示例](#安装与最小示例)。
- 命令行：`moon run --target wasm-gc cmd/main -- ...`，十个子命令与真实输出见 [命令行](#命令行)。
- 测试：`moon test --target wasm-gc`、`moon test --target js`（双后端 167/167），复现步骤见 [这份实现凭什么可信](#这份实现凭什么可信)。
- 逐条验收断言、证据与提交号：[docs/acceptance.md](docs/acceptance.md)。

## 覆盖范围

| 规范 | 读 | 写 | 独立判据 |
|---|---|---|---|
| ECMA-119（ISO 9660） | 卷描述符链、目录记录、多段文件、路径解析、文件读取、L/M 路径表 | 名字级别 1/2/3、目录记录、L/M 路径表、块分配 | pycdlib、Linux 内核 isofs（CI 挂载）、Windows CDFS（手工观察） |
| Joliet | 补充卷描述符、UCS-2 名字（含代理对） | 完整目录树 + UCS-2 路径表 | pycdlib、Windows 挂载 |
| IEEE P1282（SUSP / Rock Ridge） | SP / ER / RR / NM / PX / SL / CE | NM / PX / SL / TF，1.09 与 1.12 两版 | pycdlib |
| El Torito | 启动目录、默认启动项、UEFI section header | 启动记录卷描述符 + 启动目录（BIOS 与 UEFI 双启动；支持多启动 section），可选 boot info table（`--boot-info-table`，供 syslinux/isolinux） | pycdlib、mkisofs 约定 |
| ECMA-167（UDF） | **UDF 1.02 单分区只读完整读取**：Anchor → 描述符序列 → File Set → File Entry / 间接条目 / 分配扩展 → FID；64 位文件长度；映像经 `ImageSource` 按 2048 字节块读取，**不必整张进内存** | —（只读） | pycdlib 的 UDF 视角 |

条款级的「实现文件 / 判别用例 / 判据」三列对照见 [docs/conformance.md](docs/conformance.md)。

**读写边界**：读支持 ISO 9660 / Joliet / Rock Ridge / El Torito / UDF 1.02（只读）；
写支持 ISO 9660 level 1/2/3 + Joliet + Rock Ridge 1.09/1.12 + El Torito（BIOS/UEFI 双启动）。
UDF 只读，不提供写入；UDF 1.50 / 2.00 不声明完整兼容，边界见下文「边界」与 [docs/conformance.md](docs/conformance.md)。

## 安装与最小示例

工具链与运行时（本机 2026-12-29 实测；CI 见 `.github/workflows/ci.yml`）：

- MoonBit CLI：本机 `moon 0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`；CI 安装
  latest 通道工具链（≥ 验收下限 `1.0.0-rc3`，spec-gate 版本门禁步骤解析 moonc 版本并校验）。
- Node.js ≥ 22（`--target js` 的测试与 CLI 需要；CI 用 Node 24）。
- Python ≥ 3.10 + `pycdlib`（仅 `tools/oracle/*.py` 对拍脚本需要）。

新建工程并安装：

```bash
moon new mooniso-demo
cd mooniso-demo
moon add LL728/mooniso
moon add moonbitlang/x@0.5.7
moon update
```

`moon.mod` 的 `import` 段应同时包含 `"LL728/mooniso"` 与 `"moonbitlang/x@0.5.7"`；
`moon add LL728/mooniso` 会带入后者，显式写出是为了锁定版本。仓库内直接运行测试/示例时，
在仓库根目录执行 `moon update` 即可（依赖已在 `moon.mod` 中）。

```moonbit
// 读一张映像（bytes 由调用方提供，例如 @fs.read_file_to_bytes(path)）
let image = @mooniso.IsoImage::open(bytes)
println(image.volume_id())                 // 卷标
for entry in image.walk("/") {             // 递归列树
  println("\{entry.path}\t\{entry.size}")
}
let data = image.read_file("/HELLO.TXT")   // 取内容（多段、跨扇区、越界拒绝）

// 区间读取：只取大文件的一段，避免整块拷贝
let head = image.read_range("/BIG.BIN", 0, 4096)

// 造一张映像
let builder = @mooniso.IsoBuilder::new()
builder.add_directory("/Docs")
builder.add_file("/Docs/note.md", @utf8.encode("# note"))  // 内容需为 Bytes
builder.add_symlink("/link.txt", "/Docs/note.md")
let image_bytes = builder.build()           // -> Bytes
```

（`@utf8` 来自 `moonbitlang/core/encoding/utf8`，需在 `moon.pkg` 中 import；上例的可编译等价版本见 `examples/readme_demo`。）

仓库内可直接跑的示例（造映像 → 读回 → 列树 → 结构体检）：

```bash
moon run examples/roundtrip
```

包结构：`LL728/mooniso` 是对外门面（只转出类型），实现全在 `LL728/mooniso/impl`——
字节序、卷描述符、目录记录、SUSP、El Torito、UDF、写入器各一块。底层解析函数留在实现包里，不作为接口承诺。

## 大映像：数据源与 64 位寻址

`Bytes` 的索引是 32 位，单块内存上限约 2 GiB；而 UDF 1.02 的映像与其中的文件都允许 64 位长度。
若解析器要求先 `open(data : Bytes)` 把整张映像装进内存，6 GiB 的映像就永远进不了解析器——
只把输出改成区间读取，绕不过这个输入上限。

因此解析器只通过 `ImageSource` 取数据：64 位总长度 + 64 位 `read_at(offset, length)` 回调，
内部按 2048 字节逻辑块读取 anchor、卷描述符序列、File Set、ICB 与分配描述符，越界与短读一律 `Truncated`。
数据从哪来由宿主决定：文件句柄 + seek、`Blob.slice`、HTTP Range、或内存切片都行。

```moonbit
// 6 GiB 映像：宿主按块现取，整张映像不进内存
let source = @mooniso.ImageSource::new(file_len, fn(offset, length) {
  read_from_disk(offset, length)          // 返回恰好 length 字节，短读会被判 Truncated
})
let udf = @mooniso.UdfImage::open_with_source(source)

// 输出侧同样是 64 位：只取请求区间，不整块拷贝
udf.file_size("/BIG.BIN")                 // 6442450944（6 GiB，Int64）
udf.read_range("/BIG.BIN", 1073741824L, 64) // 1 GiB 偏移处取 64 字节

// 整张映像已在内存里时保持原用法（内部仍走同一套 64 位 read_at）
let image = @mooniso.IsoImage::open(bytes)
```

仓库内有一条对应的端到端用例（`impl/source_bigimage_wbtest.mbt`）：16 GiB 虚拟映像里读 6 GiB 文件，
`file_size` 返回 `6442450944`、1 GiB 偏移处取 64 字节，并断言宿主累计只被读 41,046 字节——
解析一张 16 GiB 映像的内存占用与 16 KiB 映像相同。

## 命令行

以下命令针对本仓库源码，需在仓库根目录执行（`cmd/main` 是相对路径）。十个子命令都有真实可跑示例；
输出为 2026-12-12 本机 `moon run --target wasm-gc cmd/main -- ...` 实测，退出码均为 0
（`extract` 的父目录必须已存在，否则退出码 1，见下）。

| 子命令 | 作用 |
|---|---|
| `info <iso>` | 卷信息与启动信息（卷标、块大小、根目录、Joliet 级别、RR、启动项） |
| `ls <iso> [path]` | 列一级目录 |
| `tree <iso> [path]` | 递归列出子树 |
| `cat <iso> <path>` | 输出文件内容（按 UTF-8 解码） |
| `extract <iso> <path> <out>` | 落盘单个文件（二进制安全；父目录须已存在） |
| `extract-all <iso> <dir>` | 整树导出；跳过符号链接、不安全路径与写失败的成员，并分别报数 |
| `verify <iso>` | 结构体检：目录数、文件数、字节数、问题清单 |
| `udf-ls <iso> [path]` | 走 UDF 视角列目录 |
| `udf-cat <iso> <path>` | 走 UDF 视角读文件 |
| `create <out.iso> <dir>` | 从目录生成映像；`--boot` `--efi` `--link` `--level` `--rr` `--no-rr` `--boot-info-table` 可选 |

```bash
# info
$ moon run --target wasm-gc cmd/main -- info tools/corpus/minimal.iso
volume_id=MOONISO_TEST
block_size=2048
volume_space_size=24
root_extent=20
root_size=2048

# ls
$ moon run --target wasm-gc cmd/main -- ls tools/corpus/minimal.iso /
HELLO.TXT	file	17	2026-01-02T03:04:05
SUB	dir	2048	2026-01-02T03:04:05

# tree
$ moon run --target wasm-gc cmd/main -- tree tools/corpus/minimal.iso /
/HELLO.TXT	file	17
/SUB	dir	2048
/SUB/INNER.TXT	file	11

# cat
$ moon run --target wasm-gc cmd/main -- cat tools/corpus/minimal.iso /HELLO.TXT
Hello, ISO 9660!

# extract（父目录须已存在；本例写到仓库根目录）
$ moon run --target wasm-gc cmd/main -- extract tools/corpus/minimal.iso /HELLO.TXT hello.txt
extracted /HELLO.TXT -> hello.txt (17 bytes)

# extract-all（目录不存在时会创建）
$ moon run --target wasm-gc cmd/main -- extract-all tools/corpus/minimal.iso out/all
extracted 2 files to out/all (skipped 0 symlinks, 0 unsafe paths, 0 failed)

# verify
$ moon run --target wasm-gc cmd/main -- verify tools/corpus/minimal.iso
directories=2
files=2
symlinks=0
bytes=28
joliet=false
rock_ridge=false
OK

# udf-ls
$ moon run --target wasm-gc cmd/main -- udf-ls tools/corpus/udf.iso /
Docs	dir	140
hello.txt	file	10

# udf-cat
$ moon run --target wasm-gc cmd/main -- udf-cat tools/corpus/udf.iso /hello.txt
hello udf

# create：BIOS + UEFI 双启动，RR 1.12，level 2；随后 info/verify
$ moon run --target wasm-gc cmd/main -- create out.iso examples/release_demo/src --boot /boot.bin --efi /efi.img --rr 112 --level 2
boot image: /boot.bin
efi image: /efi.img
created out.iso from examples/release_demo/src
$ moon run --target wasm-gc cmd/main -- info out.iso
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
$ moon run --target wasm-gc cmd/main -- verify out.iso
directories=2
files=6
symlinks=0
bytes=8556
joliet=true
rock_ridge=true
OK
```

退出码：`0` 成功，`1` 映像或 I/O 错误（**含 `verify` 发现结构问题**），`2` 用法错误。
`moon run cmd/main -- --help` 打印全部子命令与参数形态（由命令表生成，不会与实现脱钩）；
错误行末尾带规范编号，便于脚本判别，例如 `[E119-TRUNCATED]`、`[PATH-NOT-FOUND]`。
`extract` 不会替调用方创建父目录（上例的 `hello.txt` 写在已存在的仓库根目录）；需要整树导出时用
`extract-all`，它会创建目标目录并分别报告跳过的符号链接、不安全路径与写失败数。

## 这份实现凭什么可信

五类互不相同的判据，任何一类失败都会让 CI 变红：

1. **单元测试 167 个**（0.7.14 发布包内 167），wasm-gc 与 js 双后端各 167/167。负例覆盖截断、魔数破坏、both-endian 不一致、非法记录长度、越界 extent、32 位回绕、目录环、分配覆盖不足、超 4 GiB 长度、数据源越界与短读，确保"读坏了会报错"而不是"读出错数据"。
2. **与 pycdlib 对拍**：读取侧对 Joliet / Rock Ridge / El Torito / UDF 共 6 个目录逐条比对名字、类型、大小；写入侧把生成的映像交回 pycdlib 读，比对目录树、启动项、UEFI 分节、符号链接目标。同一批对拍在 wasm-gc 与 js 两个后端各跑一遍（`--target` 可切换），避免只测一个后端、另一个后端漂移无人发现。
3. **内核挂载**：CI 里用 Linux iso9660 驱动挂载我们自己生成的映像，按内容逐字节比对——驱动不认识我们的代码，只认识规范。
4. **可复现性**：仓库内测试映像由 `tools/fixtures/build_corpus.py` 按规范构造，CI 每次重建并 `git diff --exit-code`，期望输出与代码行为不允许脱钩。
5. **真实发行版映像**：CI 下载 Alpine virt 3.20.3（SHA256 `81df854f…`，63,963,136 B，不入库），执行 `info` / `ls` / `tree` / `cat` / `verify` / `extract-all`，再由 pycdlib 逐文件取内容做 SHA256 比对；这是唯一不靠自造数据的判据。

```bash
moon test --target wasm-gc                       # 单元测试
moon test --target js

python tools/fixtures/build_corpus.py            # 自建映像（确定性字节）
python tools/fixtures/pycdlib_corpus.py          # pycdlib 侧映像与基准清单
python tools/fixtures/udf_corpus.py
python tools/oracle/cli_expectations.py          # CLI 输出与期望逐行一致（--target wasm-gc 可换后端）
python tools/oracle/pycdlib_read.py              # 读取侧对拍
python tools/oracle/pycdlib_write.py             # 写入侧对拍
python tools/oracle/udf_bounds.py                # UDF 版本边界：元数据/虚拟/Sparable 分区必须被拒绝（--target 同上）
```

### 三行复现（2026-12-12 本机实测）

```bash
# ① 任意空工程：安装当前已发布版本 0.7.14。
#    0.7.14 于 2026-12-12 发布；0.7.9 含 2026-12-04 的 UDF 空洞修复 c19cb17；
#    0.7.7 及更早的发布包早于该提交。
moon add LL728/mooniso@0.7.14
# 本机实际输出：
# Registry index updated successfully
# Symbols updated successfully
# Using cached moonbitlang/x@0.5.7
# Using cached LL728/mooniso@0.7.14

# ② 仓库根目录：单测（--target js 本机同为 167/167）
moon test --target wasm-gc
# Total tests: 167, passed: 167, failed: 0.

# ③ 仓库根目录：读侧与 pycdlib 基准清单对拍（只读 tools/expected，不要求本机装 pycdlib）
python tools/oracle/pycdlib_read.py
# target=js
# ALL PASS (6 directories)
```

本机为 Windows + `moonc v1.0.0-rc3+59b6157b9`；CI 安装 latest 通道工具链（≥ 验收下限
`1.0.0-rc3`，spec-gate 版本门禁步骤解析 moonc 版本并校验）。当前发布点 `0.7.14` / `63739ae`；发布点之后 master 只追加文档、验收记录与
测试工具，`impl/`、`cmd/`、`facade.mbt` 与 tag 逐字节一致（`git diff --stat 'v0.7.14^{}' HEAD
-- impl/ cmd/ facade.mbt` 为空）。整改提交 `be44bc4` 的
[run 48992196408](https://github.com/LL728/mooniso/actions/runs/48992196408)
四个作业全部 success，`单元测试 / wasm-gc` 与 `单元测试 / js` 各有
`Total tests: 167, passed: 167, failed: 0.`；该提交之后每个文档提交各自触发新 run，历史列表见
仓库 Actions 页。0.7.8 发布提交 d8f7dd9 的
[run 47512595450](https://github.com/LL728/mooniso/actions/runs/47512595450) 三个作业全部 success，
两个测试作业各为 `138/138`（历史值）。

**拿不到 GitHub 时看离线证据**（均由仓库脚本导出，内容为当次原始输出）：

- CI：[docs/ci-evidence-51739621348.txt](docs/ci-evidence-51739621348.txt)（head `7edd551`，2026-12-25 历史绿色 run 快照（离线证据），最新 HEAD 的 CI 状态以 GitHub Actions 页为准，四作业 success、两测试作业各
  `Total tests: 167, passed: 167, failed: 0.`、内核挂载 23/24/25 全 success；该提交只改文档与证据脚本，`git diff 649e799 HEAD -- impl cmd examples facade.mbt` 为空）、
  [docs/ci-evidence-51724474835.txt](docs/ci-evidence-51724474835.txt)（head `c45a074`）、
  [docs/ci-evidence-49516990487.txt](docs/ci-evidence-49516990487.txt)（head `021f5b4`，2026-12-15 绿色 run）、[docs/ci-evidence-49466276592.txt](docs/ci-evidence-49466276592.txt)（head `856cc77`，上一轮）、[docs/ci-evidence-49323272864.txt](docs/ci-evidence-49323272864.txt)（head `9ddf65c`）、[docs/ci-evidence-49322099070.txt](docs/ci-evidence-49322099070.txt)（head `6b1cf08`）、
  [docs/ci-evidence-48995331362.txt](docs/ci-evidence-48995331362.txt)（head `707659b`）、
  [docs/ci-evidence-48992196408.txt](docs/ci-evidence-48992196408.txt)（head `be44bc4`）、
  [docs/ci-evidence-48988351997.txt](docs/ci-evidence-48988351997.txt)（head `9a6506a`）、
  [docs/ci-evidence-48981071890.txt](docs/ci-evidence-48981071890.txt)、
  [docs/ci-evidence-48978468788.txt](docs/ci-evidence-48978468788.txt)；每份含四作业步骤结论 + 关键日志行；重跑：
  `python tools/oracle/export_ci_evidence.py --run <runid>`。
- mooncakes：包页面 `https://mooncakes.io/docs/LL728/mooniso`（200，title 为 `LL728/mooniso - mooncakes.io`；
  注意 `https://mooncakes.io/LL728/mooniso` 是 SPA 的 "Page not found" 壳页，不可当证据）。
  [docs/evidence/mooncakes-evidence.txt](docs/evidence/mooncakes-evidence.txt) 记录页面可达性、
  注册表 `created_at`/`checksum`、本地 zip SHA256 与 checksum 相等、`same=117 mismatched=0`；
  重跑：`python tools/oracle/export_registry_evidence.py --version 0.7.14`。
- 匿名可访问性与工程记录：[docs/evidence/github-public-evidence-2026-12-25.txt](docs/evidence/github-public-evidence-2026-12-25.txt)
  （2026-12-25 无凭据请求 GitHub API 的原始结果：`private=false`、最新提交 `c45a074`、
  提交分页末页 161、Issues 0、PRs 0、最近 5 次 run 与 tag 列表；`docs/evidence/github-public-evidence.txt`
  是 2026-12-17 的历史快照）；重跑：`python tools/oracle/anonymous_access_probe.py`。
- 申报书定稿：[docs/proposal.md](docs/proposal.md)（仓库内脱敏副本；仓库外提交版保留参赛者
  身份字段，两者差异仅在身份与口径字段，SHA256 与逐行核对记录在验收文档 §16.2）。
  申报书与 `docs/proposal.md` 中的提交数（161 / 159）均为 2026-12-25 前后的数据快照，
  当前提交数以 `git rev-list --count HEAD` 为准。

逐条断言的证据与提交号见 [docs/acceptance.md](docs/acceptance.md)（A01–A40 台账）。mooncakes 包内的
`docs/acceptance.md` 是 0.7.13 发布时的快照（历史快照，保留原值）；后续新增断言只在 GitHub 仓库更新，对照时以仓库版本为准。
AI 辅助范围与人工复核见 [docs/ai-disclosure.md](docs/ai-disclosure.md)。
赛事章程原文（2026-12-15 匿名取全文）落盘为 [docs/charter.md](docs/charter.md)；条款逐字原文索引见 [docs/charter-clauses.md](docs/charter-clauses.md)。
申报书定稿（仓库内副本）见 [docs/proposal.md](docs/proposal.md)。

## 演示

![demo](docs/demo/poster.png)

- 正式版（1080p，中文配音 + 字幕，真实命令输出，2026-12-14 重渲）：[docs/demo/mooniso-demo-official.mp4](docs/demo/mooniso-demo-official.mp4)
- 终端动画版（1600×900，无音轨，2026-12-15 按运行时 167 单测重渲）：[docs/demo/mooniso-demo.mp4](docs/demo/mooniso-demo.mp4)
- wasm-gc 后端运行记录（`ls` 列目录 + `cat` 取文件，moonrun 执行 `main.wasm`）：
  [docs/demo/wasm-gc-cli.txt](docs/demo/wasm-gc-cli.txt)（同内容渲染图 [wasm-gc-cli.png](docs/demo/wasm-gc-cli.png)）
  浏览器 DOM 内运行不在当前实现范围：`main.wasm` 的导入段 27 项中 25 项来自
  `__moonbit_fs_unstable`（`begin_create_string`、`get_file_content`、`read_file_to_bytes_new` 等），
  是 moonrun 的私有文件系统宿主 ABI、不是 WASI；浏览器运行需先实现这套带 GC 对象协议的宿主函数。
  口径：Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行；浏览器运行需先实现 moonrun 的私有文件系统宿主 ABI。
- `create` 发布物示例（BIOS + UEFI 双启动，真实命令、输出、映像大小与 SHA256）：
  [docs/usage-examples.md](docs/usage-examples.md)

```bash
python tools/demo/terminal_cast.py     # 终端动画版
pwsh -File tools/demo/narrate.ps1      # 旁白（System.Speech→wav，需 Windows）
python tools/demo/official.py          # 正式版
python tools/demo/wasm_evidence.py     # wasm-gc 运行记录（txt + png）
```

旁白 wav 与中间产物不入库：`narrate.ps1` 按 `manifest.json` 重录后即可重建正式版，仓库只保留成品视频。
素材来源、录制工具、系统字体/语音的第三方状态与授权见 [docs/demo/README.md](docs/demo/README.md)。

## 边界

**明确不支持（不是沉默）**：

- **UDF 1.50 / 2.00 完整兼容**：不声明。解析器不按 NSR 版本字符串放行，而按结构拒绝；
  扩展文件条目（tag 266）报 `UnsupportedLayout("udf-extended-file-entry")`。
- **UDF 写入、UDF 2.50 / 2.60、元数据 / 虚拟 / Sparable 分区、VAT、多区段写入**：不支持；
  检测到分区映射即报 `UnsupportedLayout`，退出码 1。
- **单个文件 > 4 GiB（UDF）**：`read_range` 支持 64 位偏移分段读取；`read_file` 整文件
  物化上限是 2 GiB−1，超出抛 `PayloadTooLarge`。
- **单个文件 > 2 GiB（ISO 9660）**：`read_file` 返回 `Truncated`，请改用 `read_range`。
- **稀疏文件**：不支持创建稀疏文件；读取 UDF 空洞 extent 时按零填充，不承诺保留宿主稀疏布局。
- **zisofs、HFS / HFS+ 混合、FFI 绑定、浏览器 DOM 内运行**：不在范围。

| 不做 | 依据 |
|---|---|
| UDF 写入 | 写入侧产出 ISO 9660 / Joliet / Rock Ridge；UDF 只提供读取 |
| UDF 2.50 / 2.60 | 这两个版本的文件条目经**元数据分区**寻址（OSTA UDF 2.50 §2.3.10）：去掉该层无法定位 file entry，因此不声明兼容。检测到元数据分区映射即返回 `UnsupportedLayout("udf-metadata-partition")`，退出码 1 |
| UDF 的 VAT（虚拟分区）、Sparable 分区、扩展文件条目（tag 266） | 多区段写入、可重写介质备用块、UDF 2.00+ 的更长文件条目头；三者都会改变寻址，检测到即返回 `UnsupportedLayout`，不按普通分区猜读 |
| 单个文件 > 4 GiB（UDF） | 支持：`file_size` 返回 `Int64`，`read_range(offset: Int64, length)` 按 64 位偏移只取请求区间；`read_file` 的整文件物化上限是 2 GiB−1（`Bytes` 32 位索引），超出抛 `PayloadTooLarge`，请改用 `read_range` |
| 单个文件 > 2 GiB（ISO 9660） | ECMA-119 目录记录的 data length 是 32 位 both-endian，`Bytes` 也是 32 位索引：单文件物化上限约 2 GiB，超出返回 `Truncated`（`read_range` 仍可分区间读取） |
| 启动 section 数量 | 启动目录固定一扇区：默认启动项 32 字节 + 每附加段 64 字节，上限 32 段，超出返回 `UnsupportedLayout("el-torito-too-many-sections")` |
| 同一路径重复 `add_file`、无 Rock Ridge 时仅大小写不同的原名（写入） | 重复路径会产出两条同名记录、读取只取其一；ISO 层不保存原名，仅大小写不同的原名在无 NM 条目时无法按原名寻址。两者均显式拒绝（`iso9660-duplicate-path` / `iso9660-name-collision`），不静默产出歧义映像 |
| 多段文件写入、CL/PL 深层目录重定位（写入） | ECMA-119 9.1.6、P1282 §4.1.8/§4.1.9。ECMA-119 9.4 规定目录层级上限 8：超过时 `build()` 直接报 `UnsupportedLayout("iso9660-directory-depth")`，不产出表面可读、实则不合规的映像；确需深层路径时用 `allow_deep_paths(true)` 显式放行 |
| 提取时还原符号链接 | 纯 MoonBit 无 FFI 时宿主无创建符号链接的 API（`moonbitlang/x/fs` 未提供）；`extract-all` 报告被跳过的链接数量，需要链接语义时挂载后用系统工具复制 |
| zisofs、HFS / HFS+ 混合、FFI 绑定 | 不在 ISO 9660 本体与本项目声明的范围 |

逐条条款见 [docs/conformance.md](docs/conformance.md)；按规范写仍会写错的字节级坑位见 [docs/format-notes.md](docs/format-notes.md)。

## 工程记录

本项目采用**直接提交 master + CHANGELOG 记账**的记录方式，不使用 feature 分支与 PR：

- 提交历史：https://github.com/LL728/mooniso/commits/master（提交数以 `git rev-list --count HEAD` 实时为准）。
- 更新记录：[CHANGELOG.md](CHANGELOG.md)，每个 0.7.x 修复条目都标了提交号，可与提交历史逐条对上。
- 验收问题单与逐项证据：`docs/acceptance.md`（A01–A39 断言台账）、`docs/delivery-index.md`（可复现交付索引）、`docs/scope-this-round.md`（未拆分提交的说明）。
- 因此仓库的 Issues 与 Pull Requests 计数为 0 是**记录方式的结果，不是没有记录**：每条验收要求的答复落在
  CHANGELOG 条目 + 对应提交 + 验收台账条目上。若评审需要看"问题单"形态的记录，
  `docs/acceptance.md` 的条目就是问题单（现象、断言、证据提交号、复跑命令四栏齐全）。
- 提交质量的两个可复算指标（`python tools/oracle/commit_stats.py`）：空提交 0、仅格式化提交 0
  （27 个日期上有提交，单日最多 27 个，集中在三个发布里程碑，说明见 `docs/scope-this-round.md`）。

## 来源与许可

原创实现，未移植任何第三方源码。规范依据：ECMA-119、ECMA-167 / ISO 13346、El Torito Bootable CD-ROM Format Specification 1.0、IEEE P1282、Joliet Specification 1.0。行为仅对照 pycdlib（LGPL-2.1，自动化对拍）、Linux 内核 isofs（CI 挂载比对）；libarchive 与 Windows CDFS 只作手工观察、未纳入自动化对拍。全部只作测试判据，不随包分发。

第三方组件清单与许可：见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 版本

完整版本演进（0.3.1 → 0.7.14，含 0.7.x 每项修复的提交号）见 [CHANGELOG.md](CHANGELOG.md)。

仓库为 `0.7.14`（2026-12-12 发布；mooncakes 当前为 0.7.14）。
0.7.14 是当前发布点（提交 `63739ae`；master 在发布点后只追加文档、验收记录与测试工具，
不改 `impl/`、`cmd/`、`facade.mbt`），
包内同时含 `LICENSE` 与 `THIRD_PARTY_NOTICES.md`；单测 167/167 双后端全绿。0.7.14 之前的
缺陷修复与测试增量见 [CHANGELOG.md](CHANGELOG.md)，本 README 不再重复过期数字。
源码规模（2026-12-25 用 `tools/oracle/code_stats.py --ref HEAD --ref v0.7.8` 复算，**非空行**）：
库 5,119 行（`impl` 非测试 4,433 + `cmd/main` 665 + 根 `facade.mbt` 21），测试 3,269 行
（37 个 `impl/*wbtest.mbt`），不含 `examples`。含空行的总行数为库 5,322 行、测试 3,483 行；
0.7.8 的两种口径分别是 5,086 / 4,887（库）与 2,912 / 2,733（测试），引用时必须写明口径。

0.7.10 为 2026-12-07 发布的文档版本：包内 README 的安装行从 `@0.7.8` 改为 `@0.7.10`；
单测数 136→138 已在 0.7.9 完成。0.7.9 与 0.7.10 的代码均与
0.7.8 相同。0.7.8 含 UDF 版本范围收敛、门面/实现分层，以及 5 项
健壮性修复（32 位偏移回绕、按声明长度分配、目录环、写入侧缓冲区、超长记录）；相对 0.7.7
另含 c19cb17 的 UDF AD 类型 1 空洞修复（区间偏移错误与静默短读），单测增至 138。
0.3.1 相对 0.3.0 只改文档与演示资源：演示视频按 57 个单测重录、旁白 wav 不再入库（发布包因此从 3.13 MB 降到 1.41 MB）、README 单测数同步；接口无变化。
0.3.2 相对 0.3.1 只同步文档文本（包体积差改为实测 3.13 MB 到 1.41 MB、UDF 版本声明的「结构集」口径），代码零改动。
0.7.3 相对 0.7.2：修安全与工具契约 —— `extract-all` 现在拒绝含 `..`、`.`、反斜杠或盘符的成员路径（此前可把文件写到目标目录之外，zip-slip 类问题），跳过的路径单独计数并在输出里区分；`build()` 拒绝含 `..` 的路径段（不再产出不合规映像）；`verify` 发现结构问题时退出码改为 `1`（此前恒为 `0`，脚本无法据此判定）；`validate` 增加目录结构完整性检查：前两条记录必须是 . / ..，且二者的 extent 必须分别指向本目录与父目录（可捕获目录记录长度被篡改导致的静默空目录、以及前导记录被搬移）。`tools/oracle/cli_expectations.py` 新增退出码用例（健全映像 0 / 损坏映像 1），把该契约锁进 CI。解压容错：单个成员写失败（文件名含宿主非法字符）只跳过它并计入 `failed`，不再让整棵导出作废；不安全路径判定补充全角点 U+FF0E / U+FF0F 与 NUL 字节。写侧补输入校验：`add_file` 拒绝重复路径（`iso9660-duplicate-path`）；ISO 8.3 名去重时后缀加在主名而非整个名字尾部（不再产出 `ABC.TXT1` 这类扩展名超长的非法名字）；未开 Rock Ridge 时拒绝仅大小写不同的原名（`iso9660-name-collision`），因为 ISO 层不保存原名、那样产出的文件永远无法按原名寻址。测试补上 Rock Ridge CE 续接区的读路径（此前该分支零覆盖，用变异测试确认用例真的执行到它）。CLI `create` 新增 `--no-rr`：此前错误提示建议「不加 --rr」，但 `--rr` 只接受 109/112、没有关闭 Rock Ridge 的开关，照提示操作仍会失败；现在可以真的关掉。`--rr` 收到非法值时改为报用法错误（exit 2），不再静默忽略。单测 119。
0.7.2 相对 0.7.1：修四个正确性缺陷 —— 同目录仅大小写不同的文件曾互相串读（现按名字精确寻址，仅在无精确命中时才忽略大小写回退）；8 层目录曾被自身 `validate` 误报「路径表目录层级越界」（现与 builder 口径统一）；超长名与超深目录的报错改为带文件名/路径、实测字节数与可执行处置建议，错误码前缀不变；CLI `tree` 之前把 Rock Ridge 符号链接显示为 file，现显示 link。单测 93。
0.7.1 相对 0.7.0：仅测试与文档 —— 补 `RecordDate::to_iso_string` 与 `IsoImage::has_rock_ridge` 两条公开接口用例（单测 85→88）；`docs/conformance.md` 与 README 明确 libarchive / Windows CDFS 只作手工观察、未纳入自动化对拍；新增 `docs/acceptance.md` 断言台账（20 条，含证据与提交）。代码零改动。
0.7.0 相对 0.6.1：新增分块数据源 `ImageSource`（64 位 `total` + 64 位 `read_at`）与 `UdfImage::open_with_source`——UDF 解析不再要求整张映像进内存，anchor / VDS / FSD / ICB / 分配描述符各按 2048 字节块读取；`UdfImage::open(Bytes)` 保留为 `ImageSource::from_bytes` 薄包装。新增 16 GiB 虚拟映像内 6 GiB 文件的端到端用例（`file_size` 返 6,442,450,944，1 GiB 偏移取 64 字节，宿主累计只读 41,046 字节）。单测 85。
0.6.1 相对 0.6.0：仅文档修正 —— README 最小示例改为可编译形态（`add_file` 传 `Bytes`、插值改用转义写法、补 `@utf8` import 说明），新增 `examples/readme_demo` 可运行等价示例；单测数同步为 80（含 15 条负例），0.6.0 发布日期更正为 2026-11-20。代码零改动。
0.6.0 相对 0.5.1：UDF 读取补齐到完整 1.02 —— 64 位文件长度（不再排除 >4 GiB）、间接条目（259）、终止条目（260）、分配扩展描述符（258，修正 extent type 3 的语义）、逻辑块大小守卫；新增 `UdfImage::file_size` 返回 `Int64` 与 `read_range(offset: Int64, length)` 分块读取大文件，`read_file` 整文件物化超 2 GiB−1 时抛 `PayloadTooLarge`；`udf-cat` 支持可选 `[offset] [length]`；修分配描述符延续无环检测导致的栈溢出与覆盖不足时静默补 0。
0.5.1 相对 0.5.0：区间读取（`read_range`）的越界判断改为全程 64 位比较，堵住 `offset + 超大 length` 的 32 位回绕；启动目录里出现非 0x90/0x91 的未知 section 头时显式报错，不再静默截断启动项；`validate` 同时解析并逐条比对 L / M 两份路径表，不一致即报出（此前 M 表只在 L 表缺失时才被读）。
0.5.0 相对 0.4.0：UDF 单文件 >4 GiB 改为显式 `UnsupportedLayout`；读侧解析 L/M 路径表并在 `validate` 交叉校验；读侧验证 El Torito 校验项与 section 头校验和；写侧支持多启动 section（`IsoBuilder::add_boot_section`；当时把"最后一个 section"写成 `0x90`，`c68a4c5` 已按规范改为 `0x90` 续接 / `0x91` 收尾）与启动目录跨扇区解析；boot info table 改用启动映像真实字节长度；启动 section 超过 32 段显式拒绝；根目录 extent 守卫改全程 64 位。
0.4.0 相对 0.3.3 新增两项功能：`IsoImage::read_range`（区间读取，length=0 读到结尾）与 `IsoBuilder::boot_info_table` / CLI `--boot-info-table`（给 BIOS 启动映像写 syslinux/isolinux 引导参数表）；并修 create 参数解析在无值 flag 排末尾时被跳过的缺陷。
0.3.3 相对 0.3.2 只清理本机路径：演示脚本的 ffmpeg/字体路径改为环境变量与 PATH 回退，旁白 manifest 只存文件名；代码零改动。

Apache-2.0，见 [LICENSE](LICENSE)。
