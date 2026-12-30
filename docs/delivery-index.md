# 交付索引（可复现）

本索引汇总 mooniso 验收所需的最终 commit、CI run、发布页、演示材料与复跑命令。
数据采集时间：2026-12-25（本地实跑 + 匿名 API 实测）。未实测的项标注“待验证”，不写成已完成。
状态标记：**[已核验]** = 本轮本机或匿名实测并留有可复跑命令；**[待用户]** = 需要参赛者本人操作的外部凭证。

## 1. 基线事实（已核验）

| 项 | 值 | 核验方式 |
| --- | --- | --- |
| 仓库 | https://github.com/LL728/mooniso （public，匿名 200） | 匿名 `GET /repos/LL728/mooniso`（`docs/evidence/github-public-evidence-2026-12-25.txt`） |
| HEAD | 以 `git rev-parse HEAD` 为准；本轮采集时的 HEAD 为 `757eba2`，其后的补录提交只改 `docs/`（基线表不随文档补录逐次改动） | `git rev-parse HEAD`；`docs/evidence/github-public-evidence-2026-12-25.txt` |
| 远端 / CI 基线 | 历史基线 run（截至 2026-12-25；当前 HEAD 以 Actions 页为准）：https://github.com/LL728/mooniso/actions/runs/51740684216 四作业全绿；上一轮 51739621348（head `7edd551`，含内核挂载三条）、51724474835（head `c45a074`）、51723517365（head `43fa723`）、49516990487（head `021f5b4`） | run 记录 + 匿名 API `/actions/runs` |
| 代码最后改动 | `649e799`（2026-12-12，`fix(parse): SUSP 越界条目与非法日期改为显式报错`）；其后 `git diff 649e799 HEAD -- impl cmd examples facade.mbt` 为空 | `git diff --name-status` |
| 基线 tag | `v0.7.14` = `63739aef2cd7665fdd0a76d3f63475da40c8fded` | `git rev-parse 'v0.7.14^{}'`；匿名 API `/tags` |
| tag 锚点提交数 | 148 | `git rev-list --count 'v0.7.14^{}'` |
| HEAD 提交数 | 统计快照 **161**（2026-12-25 14:2x；空提交 0、仅格式化提交 0，27 个日期上有提交）；其后的补录提交均为纯文档改动，三项指标口径不变，实时总数以 `git rev-list --count HEAD` 为准 | `git rev-list --count HEAD`；`python tools/oracle/commit_stats.py` |
| 单元测试 | wasm-gc 167/167、js 167/167 | 本地 `moon clean` 后复跑（`docs/evidence/local-gate-2026-12-25.txt`）+ CI run 51724474835 |
| 源码规模（非空行） | 库 5,119 行（`impl` 非测试 4,433 + `cmd/main` 665 + `facade.mbt` 21）；测试 3,269 行；37 个 `impl/*wbtest.mbt` | `python tools/oracle/code_stats.py --ref HEAD --ref v0.7.8` |
| 源码规模（含空行总行） | 库 5,322 行（4,609 + 691 + 22）；测试 3,483 行 | 同上工具的另一列 |
| 发布版本 | `LL728/mooniso@0.7.14`，Apache-2.0，`build_status=success` | 注册表 API 实测 |
| 发布时间 | 2026-12-12T14:53:01.411910+00:00（UTC），即北京时间 2026-12-12 22:53 | 注册表 `metadata.created_at` |
| 包一致性 | 117 条目，`same=117 mismatched=0 extra_in_zip=0`，checksum `d7f700b9…466dd9`；本地 zip 1,712,183 B / SHA256 `D7F700B9…466DD9` | 干净 clone 内跑 `tools/oracle/package_manifest.py`（见 §5.1） |
| 演示映像 | `docs/demo/release-demo.iso` 75,776 B，SHA256 `163810DFD40B4EA5D4C70C2A6E6988C2656ABA4709701EE38E6E268C879EA57B`，`verify` 为 `bytes=8548` | 2026-12-25 用当前实现重生成（见 `docs/usage-examples.md`） |

## 2. 公开链接

- 仓库主页：https://github.com/LL728/mooniso
- 提交时间线：https://github.com/LL728/mooniso/commits/master
- Issues（当前 0，记录方式说明见 README「工程记录」）：https://github.com/LL728/mooniso/issues
- Pull Requests（当前 0，同上）：https://github.com/LL728/mooniso/pulls
- CI run（四作业全绿，最新）：https://github.com/LL728/mooniso/actions/runs/51740684216 （head `757eba2`）
- CI run（上一轮，含内核挂载三条）：https://github.com/LL728/mooniso/actions/runs/51739621348 （head `7edd551`）；再上 https://github.com/LL728/mooniso/actions/runs/51724474835 （head `c45a074`）、https://github.com/LL728/mooniso/actions/runs/51723517365 、https://github.com/LL728/mooniso/actions/runs/49516990487
- 注册表包页：https://mooncakes.io/LL728/mooniso （SPA 壳页，可能显示 “Page not found”）
- 包文档页（可用）：https://mooncakes.io/docs/LL728/mooniso
- 注册表 API：https://mooncakes.io/api/v0/modules/LL728/mooniso
- 演示视频（官方版）：`docs/demo/mooniso-demo-official.mp4`（1,225,707 B）
- 演示视频（终端动画版）：`docs/demo/mooniso-demo.mp4`（415,371 B）

## 3. CI 三阶段核验（run 51740684216，head `757eba2`，2026-12-25）

| 阶段 | 作业 | 结论 |
| --- | --- | --- |
| 检查（`moon fmt --check` / `moon check --deny-warn`） | `代码库自身门禁` | success（步骤 6/7/8：格式 → 静态检查 → wasm-gc 构建） |
| 构建（wasm-gc 构建产物） | `代码库自身门禁` 步骤 8 | success |
| 测试（wasm-gc / js 双后端） | `单元测试 / wasm-gc`、`单元测试 / js` | success，各 `Total tests: 167, passed: 167, failed: 0.` |
| 独立实现对拍（pycdlib + 内核挂载） | `独立实现对拍` | success（含步骤 23/24/25 内核挂载三条） |

离线转录：`docs/ci-evidence-51739621348.txt`（133 行：run 元信息、四作业逐步结论、
14 处 `ALL PASS`、两处 `Total tests: 167, passed: 167, failed: 0.`、
`compared=119 mismatched=0`、UDF 三种分区映射被显式拒绝、内核挂载 23/24/25 全 success）。
最新 run 51740684216（head `757eba2`，仅 `docs/format-notes.md` 一处文档改动）四作业同样 success，
结论可用匿名 API 复核：`GET /repos/LL728/mooniso/actions/runs/51740684216`。
说明一个容易误读的现象：`fdf3696` 的 run 51740568697 状态是 **cancelled**，原因是
`.github/workflows/ci.yml:9-11` 设了 `concurrency … cancel-in-progress: true`，同一分支连续推送会
取消上一次尚未跑完的 run，**不是失败**；被取消的提交与 `7edd551` 内容差异只在文档。

生成命令：`python tools/oracle/export_ci_evidence.py --run 51739621348`（最新一轮同参数换 run 号）。

关于“run 对应的是文档提交”：run 51739621348 的 head `7edd551` 与 run 51724474835 的 head
`c45a074` 都只改 `docs/`、`tools/oracle/`、`.gitattributes` 与演示映像，
`git diff 649e799 HEAD -- impl cmd examples facade.mbt` 为空，因此这些 run 检验的仍是
`649e799`（2026-12-12）之后的同一份实现代码；测试数 167 与本地复跑一致。

## 4. 本地干净环境复跑（2026-12-25）

记录文件：`docs/evidence/local-gate-2026-12-25.txt`（`moon clean` 后依次跑四项）。

| 命令 | 退出码 | 耗时 | 结果 |
| --- | --- | --- | --- |
| `moon fmt --check` | 0 | 1.78 s | 通过 |
| `moon check --target wasm-gc --deny-warn` | 0 | 0.85 s | 通过 |
| `moon test --target wasm-gc` | 0 | 2.60 s | Total 167, passed 167, failed 0 |
| `moon test --target js` | 0 | 3.61 s | Total 167, passed 167, failed 0 |

失败点：无。工具链 `moon 0.1.20261104 (940aa18 2026-11-04)`；本机 `moonc v0.10.20+65efd5b93`。

**本机 oracle 对拍（2026-12-25 新补）**：本机已 `pip install pycdlib`（1.23.0），四条对拍脚本
在 js 与 wasm-gc 两个后端各跑一轮，全部 exit 0，原始输出见
`docs/evidence/local-oracle-2026-12-25.txt`（8 处 `ALL PASS`、16 条 `exit=0` 记录）：

| 脚本 | 覆盖 | 结果 |
| --- | --- | --- |
| `python tools/oracle/pycdlib_read.py --target js/wasm-gc` | 读取 6 个目录与 pycdlib 逐条比对 + El Torito 启动目录 | `ALL PASS (6 directories)` |
| `python tools/oracle/content_hash.py --target js/wasm-gc` | 10 个文件逐文件 SHA256（images=4 dirs=7 files=10） | `compared: … mismatches=0` / `ALL PASS (content SHA256)` |
| `python tools/oracle/pycdlib_write.py --target js/wasm-gc` | 写侧产物被 pycdlib 读回：8 层目录、9 条目、UEFI 0xEF、El Torito、RR 符号链接、300 文件逐字节 | `ALL PASS` |
| `python tools/oracle/udf_bounds.py --target js/wasm-gc` | UDF 版本边界：metadata/virtual/sparable 三种分区映射必须显式拒绝（退出码 1） | `ALL PASS` |

本机无 WSL（`wsl --list --verbose` 返回未安装），因此**内核 `mount -o loop` 只在本机之外执行**，
证据是 CI run 51739621348「独立实现对拍」作业的步骤 23/24/25（均为 success；
上一轮 run 51724474835 的三条同样 success）。

## 5. 核心功能证据：源码位置 + 复现命令 + 本轮实测输出

| 功能 | 源码位置 | 复现命令（wasm-gc） | 本轮实测输出 |
| --- | --- | --- | --- |
| 卷描述符链 | `impl/e119_volume.mbt:35` `scan_volume_descriptors` | `moon run --target wasm-gc cmd/main -- info tools/corpus/minimal.iso` | `block_size=2048 volume_space_size=24 root_extent=20 root_size=2048`（先前此表把 release-demo 的 `root_extent=24` 误套到 minimal.iso 上，2026-12-25 实跑更正为 20） |
| 目录树 | `impl/tree.mbt:82`（root extent 读取）、`tree` 子命令 | `… tree tools/corpus/minimal.iso /` | `/HELLO.TXT 17 B`；`/SUB`；`/SUB/INNER.TXT 11 B` |
| 多段文件（extent 合并） | `impl/tree.mbt:233` `extent_offset`；测试 `tree_wbtest.mbt:106` | 见 16 GiB 案例（`host_bytes=41046`，`file_size=6,442,450,944`） | 大映像只按块取区间，整映像不入内存 |
| Joliet | `impl/e119_volume.mbt:121` `find_joliet_descriptor`；`impl/e119_record.mbt`、`impl/tree.mbt` | `… verify tools/corpus/minimal.iso` | `joliet=true rock_ridge=true OK` |
| Rock Ridge | `impl/p1282_susp.mbt:1`（NM/ER/CL/PL/TF 解析） | `… verify tools/corpus/minimal.iso` | `rock_ridge=true OK` |
| El Torito | `impl/eltorito.mbt:1`；`cmd/main/main.mbt:110` `print_boot` | `… info out/acceptance/demo.iso`（见 §6 场景③） | `bootable=true boot_platform=0 boot_sectors=4`；`boot_entry_1=platform=239,…` |
| UDF 1.02（只读） | `impl/e167_udf.mbt:163` `UdfImage::read_file` | `… udf-ls tools/corpus/udf.iso /`；`… udf-cat tools/corpus/udf.iso /hello.txt` | `Docs dir 140`；`hello.txt file 10`；`hello udf` |
| 64 位大映像 | `impl/source.mbt:13` `ImageSource`（`total: Int64`、`read_at`） | 大映像案例见申报书；`read_range` 按 Int64 偏移取区间 | 超 2 GiB−1 整文件物化抛 `PayloadTooLarge` |
| CLI 十子命令 | `cmd/main/main.mbt:15` `subcommands()`：`info/ls/tree/cat/extract/extract-all/verify/udf-ls/udf-cat/create` | `… --help` 或逐个上表命令 | 十子命令均在命令表内，最小参数见 `main.mbt:79` |

### 5.1 发布包与 tag 的独立复验（2026-12-25）

先前只记录“注册表 checksum 与本地 zip 相等”，本轮改成**在干净 clone 里对着 tag 跑清单比对**，
避免用工作区的未提交状态自证：

```text
$ git clone https://github.com/LL728/mooniso.git %TEMP%\mooniso-clean-pkg
$ cd %TEMP%\mooniso-clean-pkg
$ git rev-parse --short HEAD 'v0.7.14^{}'        → c45a074（clone 时的 HEAD）/ 63739ae（tag）
$ python tools/oracle/package_manifest.py \
    --zip ~/.moon/registry/cache/LL728/mooniso/0.7.14.zip --tag v0.7.14
zip=~\.moon\registry\cache\LL728\mooniso\0.7.14.zip
tag=v0.7.14
zip_sha256=D7F700B9C86E0491D2D993011CD048C2CE561F01E8FE868DF5A397B766466DD9
zip_entries=117
zip_version = "0.7.14"
same=117 mismatched=0 extra_in_zip=0
expected_not_shipped=['.github/workflows/ci.yml', '.gitignore']
ALL PASS: zip 内容与 tag 逐文件一致（exit 0）
```

原始输出已落盘：`docs/evidence/package-verify-2026-12-25.txt`。

本地 zip 1,712,183 B，SHA256 `D7F700B9C86E0491D2D993011CD048C2CE561F01E8FE868DF5A397B766466DD9`，
与注册表 `checksum d7f700b9…466dd9` 一致。`package_manifest.py` 本轮只加了一处
`portable()` 把 zip 路径里的家目录折叠成 `~`，比对逻辑未变，避免把本机路径写进证据。

## 6. 场景复跑记录（覆盖申报书 4 个场景）

### 场景① CI 自检

见 §3、§4：CI 四作业全绿；本地门禁四项全绿。

### 场景② wasm-gc 目标下的库 / CLI 调用（不含浏览器 DOM）

```text
$ moon run --target wasm-gc cmd/main -- ls tools/corpus/minimal.iso /
HELLO.TXT	file	17	2026-01-02T03:04:05
SUB	dir	2048	2026-01-02T03:04:05

$ moon run --target wasm-gc cmd/main -- cat tools/corpus/minimal.iso /HELLO.TXT
Hello, ISO 9660!
```

口径：Web 场景指 wasm-gc 目标下的库 / CLI 调用；浏览器 DOM 内运行不在本期范围
（README “边界” 与申报书口径一致）。

### 场景③ 发布物制作（可启动映像）

```text
$ moon run --target wasm-gc cmd/main -- create out/acceptance/demo.iso \
    examples/release_demo/src --boot /boot.bin --efi /efi.img --rr 112 --level 2
boot image: /boot.bin
efi image: /efi.img
created out/acceptance/demo.iso from examples/release_demo/src
exit=0（1.020 s，2026-12-25 实测）

$ moon run --target wasm-gc cmd/main -- verify out/acceptance/demo.iso
directories=2  files=6  symlinks=0  bytes=8548
joliet=true  rock_ridge=true
OK
```

产物 75,776 B，SHA256 `163810DFD40B4EA5D4C70C2A6E6988C2656ABA4709701EE38E6E268C879EA57B`，与入库的
`docs/demo/release-demo.iso` 逐字节一致；`info` 显示 BIOS（platform 0）+ UEFI（platform 239）双启动入口。

> 口径修正：本场景 2026-12-17 版写的是 `bytes=8556`，原因是当时工作区文本被 `core.autocrlf`
> 转成 CRLF（`README.txt` 206→212 B）。仓库已加 `.gitattributes`（`examples/release_demo/src/** -text`），
> 检出即为 LF，正确值是 **8548**（= 206 + 73 + 0 + 4096 + 4096 + 77）。

### 场景④ 归档查验、按需取单文件或字节

```text
$ moon run --target wasm-gc cmd/main -- extract tools/corpus/minimal.iso /HELLO.TXT out/acceptance/extract/hello.txt
extracted /HELLO.TXT -> out/acceptance/extract/hello.txt (17 bytes)

$ moon run --target wasm-gc cmd/main -- extract-all tools/corpus/minimal.iso out/acceptance/extract/all
extracted 2 files to out/acceptance/extract/all (skipped 0 symlinks, 0 unsafe paths, 0 failed)

$ moon run --target wasm-gc cmd/main -- udf-cat tools/corpus/udf.iso /hello.txt 2 3
llo
```

## 7. 工程边界（明确不做 / 未完成）

- **UDF 写入**：不做；UDF 仅提供读取。
- **UDF 2.50 / 2.60、元数据 / 虚拟 / Sparable 分区、VAT、多区段写入**：不支持，检测到即
  `UnsupportedLayout`。
- **zisofs**：不做。
- **HFS / HFS+ 混合**：不做。
- **FFI 绑定**：无 C 依赖、无 FFI；仅 `moonbitlang/x` 运行时依赖。
- **ISO 9660:1999 / 2.50+**：不读。
- **CD-ROM XA Mode 2 Form 1/2**：不支持。
- **浏览器 DOM 内运行**：需先实现 moonrun 私有文件系统宿主 ABI，不在本期范围。
- **符号链接落盘还原**：`extract-all` 跳过符号链接并计数；纯 MoonBit 无宿主建链 API。
- 逐条依据与错误变体见 `README.md` “边界”、`docs/conformance.md`。
- **README 四要素**（2026-12-25 核对）：目标 = 首段（纯 MoonBit、无 FFI、不需 root）；安装 =
  「安装与最小示例」的工具链与运行时要求；使用 = 「命令行」十个子命令与参数；示例 =
  最小示例 + `examples/readme_demo`、`examples/roundtrip` + `docs/usage-examples.md` + 演示视频。
  两个示例本轮双后端实跑：`examples/readme_demo` 输出 `built=59392 bytes … validate: problems=0`，
  `examples/roundtrip` 输出 `volume_id=MOONISO_DEMO / validate: directories=2 files=2 problems=0`。

## 8. 第三方依赖与生成物来源

- 运行时依赖：仅 `moonbitlang/x`（mooncakes 开源包，许可证见 `moon.mod` 包内声明）。
- 测试期 oracle：`pycdlib`（LGPL-2.1）仅被 `tools/oracle/*.py` 在测试期 import，不复制、
  不链接、不随包分发；`linux/isofs` 仅 CI 挂载比对；`libarchive` / Windows CDFS 仅手工观察。
- 归属清单：`THIRD_PARTY_NOTICES.md`；AI 使用边界：`docs/ai-disclosure.md`。
- 演示生成物：`release-demo.iso` 由 `examples/release_demo/src` 原创示例文本与 4 KiB
  启动占位文件生成；视频/图片来自真实 CLI 输出，非 AI 生成假终端（`docs/demo/README.md`）。

## 9. 未闭合 / 待用户事项（不能由 AI 代填）

| 项 | 现状 | 需要谁补 |
| --- | --- | --- |
| 报名表提交回执（编号 / 截图） | **待用户**：仓库内无该凭证，赛事平台提交后才产生 | 参赛者本人从赛事平台导出 |
| 赛事群加入记录 + 群昵称改为 GitHub ID 截图 | **待用户**：匿名无法核验群内状态 | 参赛者本人在群内截图 |
| 章程逐字复核 | **待用户**：`docs/charter.md` 为 2026-12-15 桥接转录（已入库并附 `docs/charter-clauses.md` 条款索引），逐字准确性需登录态对着官方原文复核；本索引不凭记忆引用条款 | 参赛者登录态打开原文逐条核对 |
| 历史提交作者邮箱 | **待用户**：早期提交的作者邮箱含个人拼音名，已在远端历史中；本轮新提交一律 `LL728 <LL728@users.noreply.github.com>` | 如需清洗历史需重写 + force push（高风险，未执行） |
| GitHub 推送凭据的账号归属 | **待用户**：本机 `gh` 登录的是另一个账号，本轮推送改用仓库级 HTTPS 凭据，提交作者/提交者均为 LL728；若后续要用 `gh` 建 Issue/PR，会以该账号名义出现 | 参赛者确认用哪个账号对外操作 |

本轮已从"待验证"转为"已核验"的项（不再挂在待办里）：本机 pycdlib 对拍（§4）、
发布包与 tag 一致性复验（§5.1）、仓库匿名可访问（§1 与 `docs/evidence/github-public-evidence-2026-12-25.txt`）、
最新 CI run 与"文档提交不改实现"的核对（§3）。

## 10. 复核命令一览

```text
git rev-parse HEAD
git rev-list --count HEAD
git rev-parse 'v0.7.14^{}'
git diff --name-status 649e799 HEAD -- impl cmd examples facade.mbt
moon fmt --check
moon check --target wasm-gc --deny-warn
moon test --target wasm-gc
moon test --target js
python tools/oracle/code_stats.py --ref HEAD --ref v0.7.8
python tools/oracle/commit_stats.py
python tools/oracle/package_manifest.py --zip ~/.moon/registry/cache/LL728/mooniso/0.7.14.zip --tag v0.7.14
python tools/oracle/pycdlib_read.py --target js
python tools/oracle/pycdlib_read.py --target wasm-gc
python tools/oracle/content_hash.py --target js
python tools/oracle/pycdlib_write.py --target js
python tools/oracle/udf_bounds.py --target js
python tools/oracle/export_ci_evidence.py --run 51724474835
python tools/oracle/anonymous_access_probe.py
python tools/oracle/export_registry_evidence.py --version 0.7.14
```

