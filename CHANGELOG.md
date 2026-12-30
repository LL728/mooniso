# 更新日志

版本倒序。日期取 release 提交的 `git log` 日期（Asia/Shanghai），提交号为短哈希，可用
`git show <hash>` 复核。「代码改动」指 `impl/` 或 `cmd/` 下的库与 CLI 行为变化；只改文档、
测试、演示资源的版本标为「无（库 / CLI）」。

## 未发布 — 2026-12-25 验收缺口逐项补齐（无实现代码改动）

代码改动：无。`git diff --name-status 649e799 HEAD -- impl cmd examples facade.mbt` 为空
（最后一次实现改动是 2026-12-12 的 `649e799`），本轮只动文档、证据脚本与演示产物。

- `docs(ci)`：最新绿色 run 回填为 [51739621348](https://github.com/LL728/mooniso/actions/runs/51739621348)
  （head `7edd551`，四作业 success，含内核挂载三条），导出 `docs/ci-evidence-51739621348.txt`
  （133 行：14 处 `ALL PASS`、两处 `Total tests: 167, passed: 167, failed: 0.`、
  `compared=119 mismatched=0`、UDF 三种分区映射被显式拒绝、步骤 23/24/25 内核挂载 success）；
  上一轮为 [51724474835](https://github.com/LL728/mooniso/actions/runs/51724474835)（head `c45a074`），
  离线转录 `docs/archive/ci-evidence-51724474835.txt`。两次 run 的 head 都只改文档与证据脚本。
- `docs(oracle)`：本机安装 pycdlib 1.23.0 后，四条对拍脚本在 js / wasm-gc 双后端各跑一轮全部
  通过，原始输出落盘 `docs/evidence/local-oracle-2026-12-25.txt`（8 个 `ALL PASS`、16 个 `exit=0`）。
- `tools(oracle)`：新增 `code_stats.py`（按 git ref 统计总行 / 非空行 / 测试声明数）、
  `commit_stats.py`（按日期分布、空提交、仅格式化提交）、`anonymous_access_probe.py`
  （无凭据请求 GitHub API 并落盘证据）；`package_manifest.py` 新增 `portable()`，zip 路径
  折叠为 `~`，不再把家目录写进证据。
- `docs(numbers)`：统一行数口径——库 5,322 总行 / 5,119 非空行、测试 3,483 / 3,269；
  更正 `delivery-index` 里 `minimal.iso` 的 `root_extent` 24 → **20**；场景③的
  `verify bytes` 8556 → **8548**（真因是 `core.autocrlf` 把示例文本转成 CRLF，不是时间戳）。
- `build(demo)`：新增 `.gitattributes`，对 `examples/release_demo/src/**` 声明 `-text`，
  让示例输入跨平台保持 LF；用当前实现重生成 `docs/demo/release-demo.iso`
  （SHA256 `163810DF…EA57B`）。旧入库件与当前实现的差异只有 5 个字节，全部在第 36 扇区
  （El Torito section header `0x90`→`0x91` + 残留 `B9 AA 55 AA`），根因是 `c68a4c5` 的规范修正，
  与时间戳无关；原因与复现命令见 `docs/demo/README.md` §2.2。
- `docs(demo)`：补 §2.2 / §2.3——演示对应 `649e799` 之后的实现、两次重建 SHA256 相同、
  Windows 原生挂载在 `mooniso-demo.mp4` 的 `32.77s–37.10s`、CI 内核挂载对应 run 51724474835
  的步骤 23/24/25。
- `docs(scope)`：`docs/scope-this-round.md` 新增全历史提交分布（11-07 27 / 11-30 26 / 12-12 22，
  27 个日期上有提交），并由 `commit_stats.py` 实测**空提交 0、仅格式化提交 0**。
- `docs(readme)`：新增「工程记录」一节，说明记录方式为「直接提交 master + CHANGELOG 记账」，
  Issues / PR 为 0 是记录方式的结果；更新 CI 证据指针与源码规模口径。
- `docs(index)`：`docs/delivery-index.md` 按本轮实测重写基线表、CI 表、本地门禁、本机 oracle、
  发布包复验（§5.1）与未闭合事项状态。

## 未发布 — 2026-12-17 验收缺口复核与证据闭环（无代码改动）

代码改动：无（`impl/`、`cmd/`、`facade.mbt` 与 tag `v0.7.14` 逐字节一致）。

- `docs(proposal)`：按最终发布版本 0.7.14 口径复核提交数 / 单测数 / 行数 / 场景数；HEAD 提交
  口径更新为 159（基线 tag 锚点 148）。仓库副本 `docs/proposal.md` SHA256
  `EB7BE03C0FCB5C57D663407523651ABECB77959F689F35975700C2CDF473C774`（6,187 B，已脱敏）。
- `docs(evidence)`：注册表证据重采，本地 zip 与 tag v0.7.14 逐文件一致（117 条目，
  `same=117 mismatched=0`）；证据内路径改为便携写法，不写本机盘符绝对路径与用户名。新增
  本地干净门禁记录 `docs/evidence/local-gate-2026-12-17.txt`（fmt / check / 双后端测试全绿）。
- `docs(charter)`：`docs/charter-clauses.md` 由“章节号定位、原文待补”改为逐字原文索引
  （条款 + `charter.md` 行号）；新增 `docs/official-site-snapshot.md` 落盘官网必读信息快照。
- `docs(acceptance)`：§16.2 申报书哈希 / 差异行数按实测回填；§13.3 去掉本机绝对路径；
  仓库副本脱敏核验改为通用模式。
- `docs(index)`：新增 `docs/delivery-index.md`，集中 commit、CI run、发布页、演示链接、
  功能证据表、场景复跑记录与未闭合事项。
- `docs(ai-disclosure)`：发布包条目数口径 115 → 117（0.7.14）。
- 门禁：`moon fmt --check`、`moon check --target wasm-gc --deny-warn`、`moon test`
  wasm-gc / js 双后端全绿（167/167）；详见 `docs/delivery-index.md` §4。

## 未发布 — 2026-12-15 推送与 CI 闭环（run 49466276592，无代码改动）

代码改动：无（`impl/`、`cmd/`、`facade.mbt` 与 tag `v0.7.14` 逐字节一致）。

- `ci(run)`：整改提交 `856cc77` 推送成功（此前多轮 `github.com:443` 超时/重置，`api.github.com`
  正常，属网络可达性问题；详见 `docs/acceptance-2026-12-12.md` §16.11）。该提交的
  [run 49466276592](https://github.com/LL728/mooniso/actions/runs/49466276592) 四作业 success，
  导出 `docs/archive/ci-evidence-49466276592.txt`（133 行，两处 `Total tests: 167, passed: 167, failed: 0.`）。
- `docs(proposal)`：两份申报书同步把 CI run 引用改为 `49466276592`（head `856cc77`）、累计提交
  口径实测改为 158，哈希更新为仓库副本 `61B58847…EDDF404` / 仓库外提交版 `48B8B4D0…7AA0FA`。
- `docs(demo)`：`docs/demo/README.md:112` 的提交号占位符 `<TREENEW>` 回填为 `856cc77`。
- `docs(acceptance)`：§16.2 / §16.4 / §16.6 按新 run 更新，新增 §16.11（推送与 CI 闭环）；
  验收表 1-3 / 2-2 / 2-5 / 4-3 改为指向新 run 与离线证据文件。

## 未发布 — 2026-12-15 收尾（申报书入库、终端版重渲、证据重采，无代码改动）

代码改动：无（`impl/`、`cmd/`、`facade.mbt` 与 tag `v0.7.14` 逐字节一致）。逐条证据见
`docs/acceptance-2026-12-12.md` §16。

- `docs(proposal)`：仓库外 `mooniso-申报书 .md` 与 2026-12-05 原始备份逐字节相同（上一轮改动未落盘），
  本次重写为 v1.1（0.7.14 / 167 单测 / 以 `git rev-list --count HEAD` 为提交口径 / 场景②与
  README 逐字一致 / 申报类别=新项目），并把定稿入库为 `docs/proposal.md`（仓库副本脱敏，
  SHA256 `61B58847…EDDF404`；仓库外提交版 `48B8B4D0…7AA0FA`）（评审 1、8）。
- `demo(terminal)`：`docs/demo/mooniso-demo.mp4` 按运行时 `TESTS`（167）重渲，
  1600×900 / 42.10s / 415,371 B；抽帧确认结尾页由 138 改为 167（评审 2）。
- `docs(evidence)`：重采匿名访问证据（157 提交、最早 `9366e51` 2026-11-06、21 个日期；该快照随后在
  推送成功后被 158 提交的快照替代）；
  补导出 [run 49323272864](https://github.com/LL728/mooniso/actions/runs/49323272864) 的
  `docs/archive/ci-evidence-49323272864.txt`（head `9ddf65c`，四作业 success）（评审 4、6）。
- `docs(mooncakes)`：更正包页面链接——`mooncakes.io/LL728/mooniso` 是 SPA 404 壳页，可点开的是
  `mooncakes.io/docs/LL728/mooniso`；注册表 `created_at` 与 checksum 与本地 zip 一致（评审 5）。
- `docs(charter)`：章程正文 2026-12-15 第三次复测仍 302 跳登录，维持“章节号定位、原文待补”，
  不做 4.3 第 4 项档位判断（评审 3，唯一阻断）。
- `docs(acceptance)`：新增 §16，含四层 20 项验收表（五列）、分层小计与整体结论（有条件通过）、
  口径差异登记与按阻断优先级排序的待补清单。

## 未发布 — 2026-12-12 验收整改（文档、演示与证据，无代码改动）

代码改动：无（库 / CLI 与 `v0.7.14` 逐字节一致）。

对应独立评审的 9 项（编号沿用评审清单），闭合情况见 `docs/acceptance-2026-12-12.md` §15：

- `docs(declare)`：申报书场景②由“Web / wasm 列镜像取文件”改为“wasm-gc 目标下的库/CLI 调用
  （moonrun 执行 `main.wasm`），不含浏览器 DOM 内运行”，并补“浏览器内运行需先实现 moonrun
  私有文件系统宿主 ABI，不在本期范围”；同时补“申报类别：新项目”与 0.7.14 的交付数字
  （评审 1、8）。申报书在仓库外，改动不受 git 记录，证据为仓库内 `docs/acceptance-2026-12-12.md` §15.1。
- `demo(narration)`：第 8 句旁白 138 → 167，按 `tools/demo/narrate.ps1` 重录旁白（评审 2）。
- `fix(demo)`：首版重渲只换了旁白与字幕，`tools/demo/official.py:188,274` 与
  `tools/demo/terminal_cast.py:263` 的画面文字仍是写死的 `138`，同一画面里字幕写 167、正文写 138。
  三处改为运行时取数 `TESTS = _test_count()`（跑 `moon test --target wasm-gc` 取
  `Total tests: N`，取不到即抛错，不退回旧值），并重渲
  `docs/demo/mooniso-demo-official.mp4`（1920×1080、62.37s、1,225,707 B）；抽帧复核 t=55s 正文与
  t=61s 结尾页均为 167（评审 2 复查）。整改提交 `6b1cf08` 的
  [run 49322099070](https://github.com/LL728/mooniso/actions/runs/49322099070) 四个作业全 success，
  导出为 `docs/archive/ci-evidence-49322099070.txt`。
- `docs(charter)`：新增 `docs/charter-clauses.md`，把 4.3、5.1 阶段二/阶段三、七、九改为
  “章节号定位、原文待补”，删除 §13.1 里对章程条款的逐字复述（评审 3）。
- `tools(oracle)`：新增 `export_ci_evidence.py`、`export_public_evidence.py`、
  `export_registry_evidence.py`，把 CI run、匿名可访问性/Issues/PR、mooncakes 包元数据导出为
  离线可读文本 `docs/ci-evidence-*.txt`、`docs/archive/ci-evidence-*.txt` 与 `docs/evidence/*.txt`（评审 4、5、6、7）。推送后
  `be44bc4` 的 [run 48992196408](https://github.com/LL728/mooniso/actions/runs/48992196408)
  四作业全 success，导出为 `docs/archive/ci-evidence-48992196408.txt`。
- `docs(notices)`：四个第三方组件补齐“名称 + 上游链接 + SPDX + 参考范围”四要素表，并把包内
  条目数从 115（0.7.13）更新为 117（0.7.14）（评审 9）。
- `chore(gitignore)`：把 `out/`（`tools/demo/official.py` 的工作目录）加入忽略，避免演示渲染
  产物混入仓库。

## 0.7.14 — 2026-12-12

代码改动：无（库 / CLI）；仅归属文本随包进入。

- `docs(notices)`：0.7.13 的 zip 内含的是发布时的旧版 `THIRD_PARTY_NOTICES.md`（3,039 B，
  无逐组件归属原文），仓库侧 119 行完整版未随包。本版把完整版（逐组件 SPDX、上游链接、
  版权行、分发状态与两条复核命令）打进发布包，闭合 Apache-2.0 §4(d) 与验收第四层要求。
## 0.7.13 — 2026-12-12

代码改动：无（库 / CLI）；仅归属文本。

- `docs(notices)`：0.7.12 的文本把包内条目数写死为 109，但该版本 zip 实际为 115 个文件
  （新增 6 个测试/文档/脚本）。本版去掉写死的条目数，改为「随版本增长，`unzip -l` 核验」，
  从根上消除这类过期数字。
## 0.7.12 — 2026-12-12

代码改动：无（库 / CLI）；文档与版本号变更。

- `docs(notices)`：`THIRD_PARTY_NOTICES.md` 头部原先写作「0.7.10 包内只有 LICENSE，
  下次发布时随包进入」，但 0.7.11 的 zip 实测已含 `LICENSE`（11,560 B）与本文
  （1,988 B），共 109 个条目。该描述过期，本版改为按版本分段陈述，并明确「法律归属
  自 0.7.11 起即已满足」。
- `chore(version)`：0.7.11 → 0.7.12，使修订后的归属文本进入发布包。
## Unreleased — 2026-12-12

代码改动：有（解析器收紧，属行为变更）。

- `fix(p1282_susp)`：SUSP 条目声明的长度越过 area 末尾、以及 CE 组件长度越过条目末尾，
  由原先的 `break`（静默丢弃剩余条目）改为 `raise Truncated`。`len < 4` 仍按填充/流
  结束标记静默处理，不升级为错误。
- `fix(e119_record)`：目录记录日期在解析处校验 ECMA-119 9.1.5 边界（月 1..12、日 1..31、
  时 0..23、分/秒 0..59），越界抛新增的 `IsoError::BadDate(field)`，`field` 为出错的
  字段名。**行为变更**：含越界日期的映像此前能打开、只在 `validate()` 里报一条问题，
  现在 `list_dir` / `walk` 直接失败。
- `fix(validate)`：`validate()` 对 `BadDate` 单独记账为「日期字段越界(field)」，不再被
  「无法列出目录」等笼统文案吞掉；签名不变，仍不抛错。
- `test`：`date_validate_wbtest` 改为断言 `BadDate` 变体，补日 0 / 月 1 / 日 1 / 时 24 /
  秒 60 边界；`negative_wbtest` 补 SUSP 截断报错与 `len < 4` 静默两组用例。
  wasm-gc 与 js 各 167/167。

## 0.7.11 — 2026-12-09（版本提交见 `git log --grep "release: 0.7.11"`）

代码改动：有。修复单目录条目较多时静默丢文件，并补齐 verify / 读取侧的边界检查：

- `fix(write_e119)`：目录占位 extent 改用最终 `self.rock_ridge` 配置生成，并在写盘前断言
  `data.length()` 不超过已分配的 `ceil_sectors(size)` 区域；Joliet 两遍生成同样做容量断言。
  此前 Rock Ridge 记录比占位长，后续条目会覆盖相邻 Joliet 目录，PVD 仍声明旧 `root_size`。
- `fix(validate)`：逐目录检查记录是否跨扇区、实际记录所需是否超过目录声明的 data length，
  并检查声明区尾部是否全零；主卷与 Joliet 卷根目录条目数不一致也报 PROBLEM。旧版 20 文件
  默认 Rock Ridge 映像由 `verify` 报 `files=16` + 条目数不一致，退出码 1。
- `fix(tree)`：读取目录记录时拒绝长度 `< 34`、跨出本扇区或使 SUSP 区无法完整消费的记录，
  返回 `BadDescriptor`；`ls` 对损坏目录记录不再静默输出空列表。
- `test`：新增单目录 20/50/300 文件、Rock Ridge 开/关、子目录 25 文件回归用例，以及损坏
  目录记录长度负例；单测 139 → 149。`pycdlib_write.py` 增加 300 文件逐文件内容对拍。
- 发布包尚未上传 mooncakes；`moon publish` 需发布授权后执行。

## 0.7.10 — 2026-12-07（版本提交见 `git log --grep "release: 0.7.10"`）

代码改动：无（库 / CLI）。只改发布包文档：

- 0.7.9 包内 README 的安装行仍写 `moon add LL728/mooniso@0.7.8`，与包的版本 0.7.9 不一致。
  0.7.10 把 `moon.mod` 升到 0.7.10，README 版本段与安装行同步为 0.7.10。
- 包内 `impl/*.mbt` 与 0.7.8 / 0.7.9 相同（44 个文件，SHA256 未变）。

## 0.7.9 — 2026-12-07（版本提交见 `git log --grep "release: 0.7.9"`）

代码改动：无（库 / CLI）。只同步发布包文档：

- 0.7.8 发布包内 README 停在「单元测试 136 个」（0.7.8 发布提交只改了版本段，未同步 138）。
  0.7.9 把 `moon.mod` 升到 0.7.9，让 mooncakes 包内 README 与仓库一致。
- 包内 `impl/*.mbt` 与 0.7.8 相同（44 个文件，SHA256 未变）。

## 0.7.8 — 2026-12-05（`d8f7dd9`）

代码改动：有。发布包与仓库 HEAD 对齐：mooncakes 上的 0.7.7 早于 UDF 修复提交 `c19cb17`，
包内不含 `is_hole` 处理，从 0.7.7 复现仍会撞到旧缺陷。

- `c19cb17` fix(udf)：识别 AD 类型 1（allocated but not recorded，ECMA-167 4/14.14.1）。
  `UdfExtent` 增加 `is_hole`；空洞段的逻辑长度参与文件偏移推进，但不向宿主读字节、输出保持 0。
  `read_file` 校验实际产出长度等于声明信息长度，不足即 `Truncated`——修复「合法 UDF 文件被截短读取却报成功、后续 extent 区间整体前移」。
  新增 `impl/udf_hole_wbtest.mbt` 2 条回归用例，单测 136 → 138。
- `d8f7dd9` release：`moon.mod` 与 README 版本段升到 0.7.8；双后端 138/138。

## 0.7.7 — 2026-11-30（`99da8b7`）

代码改动：无（库 / CLI）。修正 0.7.6 发布包与仓库不一致的问题。

- `7ef50a8` chore：删除遗留的无断言探针测试文件（只打印、无断言，会误导源码结构）。
- `7972514` docs：删除探针后单测数 137 → 136，README 与申报书同步。
- `b8fd681` demo：`narration/manifest.json` 的 `wav` 字段只写文件名，去掉本机绝对路径。
- `99da8b7` release：`moon.mod` 0.7.7；发布包与仓库一致。

## 0.7.6 — 无仓库提交

代码改动：无仓库记录。mooncakes 曾发布 0.7.6，但仓库没有与之对应的 release 提交。
据 `99da8b7` 的提交说明，0.7.6 包内仍含无断言探针与 137 的单测计数，与仓库内容不一致。
**0.7.6 不作为可复现基线；复现请用 0.7.8。**

## 0.7.5 — 2026-11-30（`83ec972`）

代码改动：无（库 / CLI）。只重录演示资源。

- `0c99672` demo：重录正式演示视频，消除本机用户目录绝对路径泄露；旁白测试数同步为 137。
- `83ec972` release：`moon.mod` 0.7.5。

## 0.7.4 — 2026-11-30（`e3465b6`）

代码改动：有。一次发布 17 个提交，集中在 `verify` / `validate` / UDF 体检：

- `203239f` fix(validate)：`. / ..` 两条前导记录的 extent 必须分别指向本目录与父目录；`verify` 退出码契约锁进 CI（坏映像 exit 1、好映像 exit 0）。
- `72134d4` fix(extract)：解压容错——单个成员写失败（文件名含宿主非法字符）只跳过并计入 `failed`，不再中止整棵导出；不安全路径判定补全角点 U+FF0E / U+FF0F 与 NUL 字节。
- `48f5d0a` fix(ci)：上述用例改用超长文件名，避免依赖宿主对 NUL 的处理差异。
- `155dba5` fix(write)：`add_file` 拒绝重复路径（`iso9660-duplicate-path`）；ISO 8.3 名去重把后缀加在主名而不是整个名字尾部；未开 Rock Ridge 时拒绝仅大小写不同的原名（`iso9660-name-collision`）。
- `4768d1c` test(rock-ridge)：补上 CE 续接区读路径的回归测试（此前该分支零覆盖）。
- `b0d1d30` fix(cli)：新增 `--no-rr`；`--rr` 非法值改报用法错误（exit 2），不再静默忽略。
- `68480aa` / `7fc6383` / `2683fc9` test(oracle)：四个对拍脚本都支持 `--target`，CI 双后端各跑一遍。
- `c98ef39` fix(validate)：El Torito 启动项补语义校验，并修掉默认项的重复报告。
- `d88f0b8` fix(validate)：El Torito 补 `media_type` / `platform_id` 值域校验。
- `e78f28b` fix(validate)：目录记录日期补合法性校验。
- `bb27c3e` fix(validate)：修掉附加启动项检查被错误嵌套的问题，补其值域校验。
- `9b6b3a1` fix(validate)：L 路径表 LBA 为 0 时显式报错，不再静默跳过校验。
- `8b39faf` fix(validate)：路径表大小为 0 与 M 表缺失时也显式报错。
- `60f04f9` fix(verify)：`verify` 补 UDF 侧体检，混合映像的 UDF 损坏不再报 OK。
- `d6b94e3` fix(udf)：Anchor 支持 N-256 / N-1 备份位置，不再只认块 256。
- `e3465b6` release：`moon.mod` 0.7.4。

## 0.7.3 — 2026-11-30（`180f2da`）

代码改动：有。安全审计与 UDF tag 校验：

- `07373ee` fix(udf)：五处描述符补齐 tag 校验和，FID 字段加越界校验。
- `180f2da` fix(security)：`extract-all` 阻断路径穿越（拒绝含 `..`、`.`、反斜杠或盘符的成员路径，zip-slip 类问题；不安全路径单独计数）；`verify` 发现结构问题时退出码改为 `1`（此前恒为 `0`）；`validate` 检查目录前两条记录必须是 `. / ..`（可捕获记录长度被篡改导致的静默空目录）；`build()` 拒绝含 `..` 的路径段。新增 `impl/audit_security_wbtest.mbt` 7 条用例，单测 93 → 106。
- `180f2da` 同时是 0.7.3 的版本提交（`moon.mod` 0.7.3）。

## 0.7.2 — 2026-11-29（`294bf4b`）

代码改动：有。修四个正确性缺陷：

- `c045473` fix：同目录仅大小写不同的文件曾互相串读（改为按名字精确寻址，无精确命中才忽略大小写回退）；8 层目录被自身 `validate` 误报「路径表目录层级越界」（与 builder 口径统一）；超长名定位误差；CLI `tree` 把 Rock Ridge 符号链接显示为 `file`（改显示 `link`）。
- `4156d4b` fix(write)：超长名与超深目录的报错带上文件名 / 路径、实测字节数与可执行处置建议。
- `294bf4b` release：单测 93。

## 0.7.1 — 2026-11-26（`9a5e8d4`）

代码改动：无（库 / CLI）。仅测试与文档：

- 补 `RecordDate::to_iso_string` 与 `IsoImage::has_rock_ridge` 两条公开接口用例（单测 85 → 88）。
- `docs/conformance.md` 与 README 明确 libarchive / Windows CDFS 只作手工观察、未纳入自动化对拍。
- 新增 `docs/acceptance.md` 断言台账（20 条，含证据与提交）。
- `9a5e8d4` release：`moon.mod` 0.7.1。

## 0.7.0 — 2026-11-23（`d39cedf`）

代码改动：有。新增分块数据源：

- `1cdd121` feat(udf)：`ImageSource`（64 位 `total` + 64 位 `read_at`）与 `UdfImage::open_with_source`。UDF 解析不再要求整张映像进内存，anchor / VDS / FSD / ICB / 分配描述符各按 2048 字节块读取；`UdfImage::open(Bytes)` 保留为 `ImageSource::from_bytes` 薄包装。
- 新增 16 GiB 虚拟映像内 6 GiB 文件的端到端用例：`file_size` 返 6,442,450,944，1 GiB 偏移取 64 字节，宿主累计只读 41,046 字节（`impl/source_bigimage_wbtest.mbt`）。
- `d39cedf` release：单测 85。

## 0.6.1 — 2026-11-20（`d921764`）

代码改动：无（库 / CLI）。仅文档修正：

- `148b4f8` docs：README 最小示例改为可编译形态（`add_file` 传 `Bytes`、插值改用转义写法、补 `@utf8` import 说明），新增 `examples/readme_demo` 可运行等价示例；单测数同步为 80（含 15 条负例）；0.6.0 发布日期更正为 2026-11-20。
- `d921764` release：`moon.mod` 0.6.1。

## 0.6.0 — 2026-11-20（`3a1c714`）

代码改动：有。UDF 读取补齐到完整 1.02：

- `b5e4898` feat(udf)：64 位文件长度（不再排除 >4 GiB）、间接条目（tag 259）、分配扩展描述符（tag 258，修正 extent type 3 的语义）、逻辑块大小守卫；`file_size` 返回 `Int64`、`read_range(offset: Int64, length)` 分块读取大文件；`read_file` 整文件物化超 2 GiB−1 抛 `PayloadTooLarge`；`udf-cat` 支持可选 `[offset] [length]`。
- `e95eb7f` fix(udf)：分配描述符延续的环检测（此前无限递归导致栈溢出）；覆盖不足时不再静默补 0。
- `3a1c714` release：`moon.mod` 0.6.0。

## 0.5.1 — 2026-11-18（`488127b`）

代码改动：有：

- `bffc484` fix：`read_range` 越界判断改全程 64 位比较，堵住 `offset + 超大 length` 的 32 位回绕；启动目录出现非 `0x90` / `0x91` 的未知 section 头时显式报错；`validate` 同时解析并逐条比对 L / M 两份路径表（此前 M 表只在 L 表缺失时才被读）。
- `488127b` release：`moon.mod` 0.5.1。

## 0.5.0 — 2026-11-18（`6f8ddb7`）

代码改动：有：

- `355e1e9` fix(udf)：单文件 > 4 GiB 改为显式 `UnsupportedLayout`，不再返回 -1。
- `eb8dcf5` feat：读侧解析 L / M 路径表并在 `validate` 交叉校验；读侧验证 El Torito 校验项与 section 头校验和；写侧支持多启动 section（`add_boot_section`，`0x91` 续接 / `0x90` 收尾）与启动目录跨扇区解析。
- `6b6476a` fix(eltorito)：boot info table 改用启动映像真实字节长度，校验和覆盖整幅映像。
- `c3e35c3` fix：启动 section 超过 32 段显式拒绝；根目录 extent 守卫改全程 64 位。
- `6f8ddb7` release：`moon.mod` 0.5.0。

## 0.4.0 — 2026-11-14（`652505c`）

代码改动：有。新增两项功能：

- `IsoImage::read_range` 区间读取（`length=0` 读到结尾）。
- `IsoBuilder::boot_info_table` 与 CLI `--boot-info-table`：给 BIOS 启动映像写 syslinux / isolinux 引导参数表。
- 修 `create` 参数解析在无值 flag 排末尾时被跳过的缺陷。
- `652505c` release：`moon.mod` 0.4.0。

## 0.3.3 — 2026-11-12（`5580ab2`）

代码改动：无（库 / CLI）。清理本机路径：演示脚本的 ffmpeg / 字体路径改为环境变量与 PATH 回退，
旁白 manifest 只存文件名。

## 0.3.2 — 2026-11-12（`9763ea2`）

代码改动：无。只同步文档文本：包体积差改为实测 3.13 MB → 1.41 MB，UDF 版本声明的「结构集」口径。

## 0.3.1 — 2026-11-12（`a1fb811`）

代码改动：无。相对 0.3.0 只改文档与演示资源：演示视频按 57 个单测重录；旁白 wav 不再入库
（发布包 3.13 MB → 1.41 MB）；README 单测数同步。接口无变化。
