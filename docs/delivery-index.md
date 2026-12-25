# 交付索引（可复现）

本索引汇总 mooniso 验收所需的最终 commit、CI run、发布页、演示材料与复跑命令。
所有数字均来自 2026-12-17 本地实跑或匿名 API 实测；未实测的项标注“待验证”，不写成已完成。

## 1. 基线事实（已核验）

| 项 | 值 | 核验方式 |
| --- | --- | --- |
| 仓库 | https://github.com/LL728/mooniso （public，匿名 200） | 匿名 `GET /repos/LL728/mooniso` |
| 本地新提交 | 2026-12-17 文档闭环提交 `1d26f4c`（已推送；GitHub API 回执 commit `43fa7231da8f0928bdc67f91634bdbac7450ee23`，树与本地 `HEAD^{tree}` `fcb7065` 逐字节一致）；作者/提交者均为 LL728 <LL728@users.noreply.github.com> | `git log -1 --format='%H %an <%ae>'`；`gh api repos/LL728/mooniso/commits/master` |
| 远端 / CI 基线 | `43fa723`（新 CI run https://github.com/LL728/mooniso/actions/runs/51723517365 四作业全绿）；上一绿色 run 49516990487 的 head 为 `021f5b4` | CI run 记录 |
| 基线 tag | `v0.7.14` = `63739aef2cd7665fdd0a76d3f63475da40c8fded` | `git rev-parse 'v0.7.14^{}'` |
| tag 锚点提交数 | 148 | `git rev-list --count 'v0.7.14^{}'` |
| HEAD 提交数 | 160 | `git rev-list --count HEAD`（2026-12-17 实测 160；远端 master 同数） |
| 单元测试 | wasm-gc 167/167、js 167/167 | 本地复跑 + CI run https://github.com/LL728/mooniso/actions/runs/51723517365（49516990487 亦全绿） |
| 源码规模（非空行） | 库 5,119 行（`impl` 非测试 4,433 + `cmd/main` 665 + `facade.mbt` 21）；测试 3,269 行；37 个 `impl/*wbtest.mbt` | 2026-12-17 实测 |
| 发布版本 | `LL728/mooniso@0.7.14`，Apache-2.0，`build_status=success` | 注册表 API 实测 |
| 发布时间 | 2026-12-12T14:53:01.411910+00:00（UTC），即北京时间 2026-12-12 22:53 | 注册表 `metadata.created_at` |
| 包一致性 | 117 条目，`same=117 mismatched=0 extra_in_zip=0`，checksum `d7f700b9…466dd9` | `tools/oracle/package_manifest.py` |

## 2. 公开链接

- 仓库主页：https://github.com/LL728/mooniso
- 提交时间线：https://github.com/LL728/mooniso/commits/master
- Issues（当前 0）：https://github.com/LL728/mooniso/issues
- Pull Requests（当前 0）：https://github.com/LL728/mooniso/pulls
- CI run（四作业全绿，最新）：https://github.com/LL728/mooniso/actions/runs/51723517365
- CI run（上一绿色）：https://github.com/LL728/mooniso/actions/runs/49516990487
- 注册表包页：https://mooncakes.io/LL728/mooniso
- 包文档页：https://mooncakes.io/docs/LL728/mooniso
- 注册表 API：https://mooncakes.io/api/v0/modules/LL728/mooniso
- 演示视频（官方版）：`docs/demo/mooniso-demo-official.mp4`（1,225,707 B）
- 演示视频（终端动画版）：`docs/demo/mooniso-demo.mp4`（415,371 B）

## 3. CI 三阶段核验（run 51723517365；run 49516990487 为上一绿色基线）

| 阶段 | 作业 | 结论 |
| --- | --- | --- |
| 检查（fmt / check --deny-warn） | `code-gates` | success |
| 构建（wasm-gc 构建产物） | `build-wasm-gc` | success |
| 测试（wasm-gc / js 双后端） | `test-wasm-gc`、`test-js` | success，各 167/167 |
| 独立实现对拍（pycdlib） | `oracle-pycdlib` | success |

离线转录：`docs/ci-evidence-49516990487.txt`（含作业步骤结论与关键日志行）。

最新 run 51723517365 的四作业实测（2026-12-25 查询）：`代码库自身门禁` success、`单元测试 / wasm-gc` success、`单元测试 / js` success、`独立实现对拍` success。

## 4. 本地干净环境复跑（2026-12-17）

记录文件：`docs/evidence/local-gate-2026-12-17.txt`。

| 命令 | 退出码 | 耗时 | 结果 |
| --- | --- | --- | --- |
| `moon fmt --check` | 0 | 1.511 s | 通过 |
| `moon check --target wasm-gc --deny-warn` | 0 | 0.735 s | 通过 |
| `moon test --target wasm-gc` | 0 | 2.512 s | Total 167, passed 167, failed 0 |
| `moon test --target js` | 0 | 3.014 s | Total 167, passed 167, failed 0 |

失败点：无。说明：本机未安装 `pycdlib`，四条 oracle 对拍脚本本轮未在本地重跑，以 CI
run 49516990487 与 run 51723517365 的 `独立实现对拍`（oracle-pycdlib）作业均为 success；工具链 `moon 0.1.20261104`。

## 5. 核心功能证据：源码位置 + 复现命令 + 本轮实测输出

| 功能 | 源码位置 | 复现命令（wasm-gc） | 本轮实测输出 |
| --- | --- | --- | --- |
| 卷描述符链 | `impl/e119_volume.mbt:35` `scan_volume_descriptors` | `moon run --target wasm-gc cmd/main -- info tools/corpus/minimal.iso` | `block_size=2048 volume_space_size=24 root_extent=24` |
| 目录树 | `impl/tree.mbt:82`（root extent 读取）、`tree` 子命令 | `… tree tools/corpus/minimal.iso /` | `/HELLO.TXT 17 B`；`/SUB`；`/SUB/INNER.TXT 11 B` |
| 多段文件（extent 合并） | `impl/tree.mbt:233` `extent_offset`；测试 `tree_wbtest.mbt:106` | 见 16 GiB 案例（`host_bytes=41046`，`file_size=6,442,450,944`） | 大映像只按块取区间，整映像不入内存 |
| Joliet | `impl/e119_volume.mbt:121` `find_joliet_descriptor`；`impl/e119_record.mbt`、`impl/tree.mbt` | `… verify tools/corpus/minimal.iso` | `joliet=true rock_ridge=true OK` |
| Rock Ridge | `impl/p1282_susp.mbt:1`（NM/ER/CL/PL/TF 解析） | `… verify tools/corpus/minimal.iso` | `rock_ridge=true OK` |
| El Torito | `impl/eltorito.mbt:1`；`cmd/main/main.mbt:110` `print_boot` | `… info out/acceptance/demo.iso`（见 §6 场景③） | `bootable=true boot_platform=0 boot_sectors=4`；`boot_entry_1=platform=239,…` |
| UDF 1.02（只读） | `impl/e167_udf.mbt:163` `UdfImage::read_file` | `… udf-ls tools/corpus/udf.iso /`；`… udf-cat tools/corpus/udf.iso /hello.txt` | `Docs dir 140`；`hello.txt file 10`；`hello udf` |
| 64 位大映像 | `impl/source.mbt:13` `ImageSource`（`total: Int64`、`read_at`） | 大映像案例见申报书；`read_range` 按 Int64 偏移取区间 | 超 2 GiB−1 整文件物化抛 `PayloadTooLarge` |
| CLI 十子命令 | `cmd/main/main.mbt:15` `subcommands()`：`info/ls/tree/cat/extract/extract-all/verify/udf-ls/udf-cat/create` | `… --help` 或逐个上表命令 | 十子命令均在命令表内，最小参数见 `main.mbt:79` |

## 6. 场景复跑记录（覆盖申报书 4 个场景）

### 场景① CI 自检

见 §3、§4：CI 四作业全绿；本地门禁四项全绿。

### 场景② wasm-gc 目标下的库 / CLI 调用（不含浏览器 DOM）

```text
$ moon run --target wasm-gc cmd/main -- ls tools/corpus/minimal.iso /
HELLO.TXT  17 B
SUB/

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
exit=0（0.303 s）

$ moon run --target wasm-gc cmd/main -- verify out/acceptance/demo.iso
directories=2  files=6  symlinks=0  bytes=8556
joliet=true  rock_ridge=true
OK
```

产物 75,776 B；`info` 显示 BIOS（platform 0）+ UEFI（platform 239）双启动入口。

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
| 报名表提交回执（编号 / 截图） | 仓库内无该凭证 | 参赛者本人从赛事平台导出 |
| 赛事群加入记录 + 群昵称改为 GitHub ID 截图 | 匿名无法核验群内状态 | 参赛者本人在群内截图 |
| 章程逐字复核 | 飞书 wiki 匿名直连 302 登录；`docs/charter.md` 为 2026-12-15 桥接转录，逐字准确性待登录态复核 | 参赛者登录态打开原文逐条核对 |
| 仓库外申报书 v1.0 旧稿 | 仍写 0.7.8 / 101 提交 / 138 单测，含身份字段；提交平台前需按 `docs/proposal.md` v1.1 口径同步 | 参赛者本人处理，身份字段只进提交渠道、不进公开仓库 |
| 历史提交作者邮箱 | 早期提交作者邮箱为带个人拼音名的地址（已在远端历史中）；本地新提交已用 `LL728@users.noreply.github.com` | 若要清洗历史需授权重写历史并 force push，属高风险操作，未执行 |
| 本机 pycdlib 对拍 | 本机未装 `pycdlib`，本地未重跑 oracle；以 CI 为准 | 如需本地复现，先 `pip install pycdlib` |

## 10. 复核命令一览

```text
git rev-parse HEAD
git rev-list --count HEAD
git rev-parse 'v0.7.14^{}'
moon fmt --check
moon check --target wasm-gc --deny-warn
moon test --target wasm-gc
moon test --target js
python tools/oracle/package_manifest.py --zip ~/.moon/registry/cache/LL728/mooniso/0.7.14.zip --tag v0.7.14
```
