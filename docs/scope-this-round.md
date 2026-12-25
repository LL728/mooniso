# 本期范围（0.7.8 → 0.7.13）

本文件回答一个问题：申报书里的“0.7.13 发布点 136 个提交”中，哪些是 0.7.8 之前的历史，
哪些是本期实质新增。所有数字均可由下方命令复算；统计日期为 2026-12-12。

> 本文件分析的是 0.7.8 → 0.7.13 区间；0.7.14（2026-12-12）仅改 `moon.mod` 版本与 CHANGELOG，让完整 `THIRD_PARTY_NOTICES.md` 随包发布，不新增实现代码，区间数字不变。

## 口径

- **历史基线（0.7.8）**：tag `v0.7.8` → 提交 `d8f7dd9`，`git rev-list --count v0.7.8` = **101**，
  时间 2026-11-07 至 2026-12-05。0.7.8 是核心读写功能交付点，已发布到 mooncakes。
- **本期（0.7.8 → 0.7.13）**：`d8f7dd9..v0.7.13`，发布点 tag `v0.7.13` = 提交 `8af0bde`，
  时间 2026-12-07 22:45:51 +0800 至 2026-12-12 20:26:37 +0800，共 **35** 个提交。
- **发布点总量**：`git rev-list --count v0.7.13^{}` = **136**（101 + 35）。
  master 的累计提交数以 `git rev-list --count HEAD` 为准；截至 2026-12-12 采集时为
  `24f28ae` / **140**，其后的文档与验收记录提交会使该数继续增加，但不改实现代码。

## 命令与输出

```text
$ git -C <repo> rev-list --count v0.7.13^{}
136

$ git -C <repo> rev-list --count d8f7dd9..v0.7.13
35

$ git -C <repo> log --since='2026-12-07 22:45:51 +0800' \
    --until='2026-12-12 20:26:37 +0800' --oneline | Measure-Object -Line
35

$ git -C <repo> log --reverse --format='%h %ad %s' --date=short d8f7dd9..v0.7.13
882b1d1 2026-12-07 docs(readme): 三行复现块（0.7.8 / 138 测试 / 6 目录对拍）与 24 条断言台账链接
493b329 2026-12-07 docs(demo): 补 wasm-gc 后端运行记录（ls 列目录 + cat 取文件，附 main.wasm 大小与 SHA256）
d531081 2026-12-07 docs: 新增 CHANGELOG（0.3.1→0.7.8，0.7.x 修复逐条附提交号）
8019e67 2026-12-07 demo: 旁白与画面测试数同步 138，修复 wav 时长估算导致的音画不同步
4267d64 2026-12-07 docs: create 发布物示例（BIOS+UEFI 双启动，75,776 字节，附 info/verify/ls/udf-ls 真实输出）
794258a 2026-12-07 docs(acceptance): 台账同步 0.7.8（138/138、run 47845629334 日志行、0.7.8 包哈希一致、wasm/create 证据）
54ee007 2026-12-07 docs: 明确 CI run 对应 0.7.8 发布提交；udf-ls 错误文本按实现原样说明
4ea5482 2026-12-07 release: 0.7.9 —— 同步 mooncakes 包内 README 单测数 136→138，代码与 0.7.8 相同
7e78cf9 2026-12-07 docs(acceptance): A20 更新为 0.7.9 发布核验（checksum / 全新工程 / 包内 README 138）
2ee2133 2026-12-07 docs(demo): 终端动画版视频单测数 57→138，重渲 mooniso-demo.mp4（42.10s）
64a69be 2026-12-07 docs(readme): 复现块安装版本改为 0.7.9，避免评审落到包内 README 仍写 136 的旧包
f3ad1ec 2026-12-07 release: 0.7.10 —— 包内 README 安装行 0.7.8→0.7.10，补 wasm DOM 运行边界说明
96dfeeb 2026-12-07 docs(format-notes): 记录 moon fmt 不接受 --target 的本机与 CI 差异
187cb90 2026-12-07 docs(acceptance): A20 更新为 0.7.10 发布核验（checksum / 包内 README 两行 / Versions 22）
996b81f 2026-12-08 docs(acceptance): A25 补 0.7.10 发布包终态复核（impl 44 文件哈希 / README 两行 / 包内台账为快照）
bacfc91 2026-12-08 docs(format-notes): 记录 git push 解析异常的三步诊断与单次绕过、gh 完整路径调用
eff01c1 2026-12-08 docs(acceptance): 补 A26-A29（四场景最小路径、HEAD dispatch、moon search 复跑、过期数字口径）
055c80a 2026-12-08 docs(acceptance): A30 记录推送后 CI run 48038253356 四作业全绿
c68a4c5 2026-12-08 fix(acceptance): 第1项 --level 非法值改用法错误；第2项 Alpine 真实 ISO 对拍与 El Torito section 头修正；第3项 THIRD_PARTY_NOTICES；第4项 UDF 1.02 自述；第5项 Web 口径
a437d1f 2026-12-09 docs(acceptance): A26 的 S1 改为当前 139 并保留历史 138；format-notes 记录旧写侧 El Torito 0x90/0x91 兼容性
e500fb5 2026-12-09 docs(acceptance): A36 记录 a437d1f 推送后 CI 四作业全绿与真实 ISO 步骤首次 runner 实测
7552646 2026-12-09 fix: 目录占位 extent 与 verify/读取边界（A37，0.7.11 准备）
122c686 2026-12-09 docs: 记录 A37 证据提交号与 A29 口径
b24f388 2026-12-09 docs: A29 标注复测日期与提交
e718164 2026-12-09 docs: 修 README 安装行指向已发布 0.7.10；删 acceptance 中矛盾的 5,077 行数
a22cec5 2026-12-09 ci: 修内核挂载 300 文件步骤的源目录权限（sudo mkdir 后非 sudo 写入 Permission denied）
1be6819 2026-12-09 ci: 内核挂载 300 文件步骤按 ISO 层大写原名比对（map=off 不做小写转换）
f2cdcc4 2026-12-09 ci: 300 文件挂载步骤改用 -iname 查找，不假定内核对 ISO 名的转换规则
184957d 2026-12-09 ci: 修 300 文件挂载步骤的文件名构造（printf %s 把 000 当八进制得 f0，改 %03d）
2c31b25 2026-12-10 ci: 300 文件挂载步骤按前缀匹配文件名（挂载名带 ISO 版本号后缀 F000.TXT;1）
af2bb0b 2026-12-10 docs(acceptance): A38 记录 2c31b25 推送后 CI 四作业全绿与 300 文件内核挂载首次通过
649e799 2026-12-12 fix(parse): SUSP 越界条目与非法日期改为显式报错，补齐边界与负向用例
6c23059 2026-12-12 docs(changelog): 记录解析器收紧（SUSP 截断、BadDate）与其行为变更
c334928 2026-12-12 release: 0.7.12 修正 THIRD_PARTY_NOTICES 过期描述并随包发布
8af0bde 2026-12-12 release: 0.7.13 去除归属文本里写死的包内条目数
```

## 空提交与仅格式化提交

在 `d8f7dd9..v0.7.13` 上逐个提交执行：

```text
# 空提交：diff-tree 没有文件
$ git log --format='%H' d8f7dd9..v0.7.13 | ForEach-Object {
    $n = (git diff-tree --no-commit-id --name-only -r $_ | Measure-Object).Count
    if ($n -eq 0) { "EMPTY $_" }
  }
# 输出为空 → 空提交 0

# 仅格式化：忽略空白后的 numstat 增删行数之和为 0
$ git log --format='%H' d8f7dd9..v0.7.13 | ForEach-Object {
    $num = git show --ignore-all-space --ignore-blank-lines --numstat --format='' $_
    $sum = 0; foreach ($l in $num) { if ($l -match '^(\d+)\s+(\d+)') { $sum += [int]$matches[1] + [int]$matches[2] } }
    if ($sum -eq 0) { "WS_ONLY $_" }
  }
# 输出为空 → 仅格式化提交 0
```

结论：**35 个提交中，空提交 0，仅格式化提交 0**。所有提交都有实际文件改动。
其中 0.7.12 / 0.7.13 两个 release 提交只改版本号与归属文本，属于发布元数据，不是功能拆分。

## 区间内文件清单

```text
$ git diff --stat d8f7dd9..v0.7.13 | Select-Object -Last 1
49 files changed, 3924 insertions(+), 503 deletions(-)

$ git diff --name-status d8f7dd9..v0.7.13
M  .github/workflows/ci.yml
A  CHANGELOG.md
M  README.md
A  THIRD_PARTY_NOTICES.md
M  cmd/main/main.mbt
A  docs/acceptance-2026-12-12.md
M  docs/acceptance.md
M  docs/demo/mooniso-demo-official.mp4
M  docs/demo/mooniso-demo.mp4
M  docs/demo/narration/manifest.json
A  docs/demo/release-demo.iso
A  docs/demo/wasm-gc-cli.png
A  docs/demo/wasm-gc-cli.txt
M  docs/format-notes.md
A  docs/scope-this-round.md
A  docs/usage-examples.md
A  examples/release_demo/src/Docs/note.txt
A  examples/release_demo/src/README.txt
A  examples/release_demo/src/Release-Notes-2026.txt
A  examples/release_demo/src/boot.bin
A  examples/release_demo/src/efi.img
A  examples/release_demo/src/empty.bin
A  impl/acceptance_boundary_wbtest.mbt
M  impl/audit_security_wbtest.mbt
M  impl/date_validate_wbtest.mbt
A  impl/dir_record_bound_wbtest.mbt
M  impl/e119_record.mbt
M  impl/eltorito.mbt
M  impl/eltorito_sections_wbtest.mbt
M  impl/error.mbt
M  impl/negative_wbtest.mbt
M  impl/p1282_susp.mbt
M  impl/tree.mbt
A  impl/verify_dir_size_wbtest.mbt
A  impl/write_dir_capacity_wbtest.mbt
M  impl/write_e119.mbt
M  moon.mod
M  tools/corpus/README.md
M  tools/demo/narrate.ps1
M  tools/demo/official.py
M  tools/demo/terminal_cast.py
A  tools/demo/wasm_evidence.py
M  tools/fixtures/udf_corpus.py
M  tools/oracle/cli_expectations.py
A  tools/oracle/content_hash.py
A  tools/oracle/package_manifest.py
M  tools/oracle/pycdlib_write.py
A  tools/oracle/real_iso.py
A  tools/oracle/test_inventory.py
```

按区域归类：

| 区域 | 文件 | 性质 |
|---|---|---|
| 库实现 | `impl/tree.mbt`、`impl/write_e119.mbt`、`impl/eltorito.mbt`、`impl/p1282_susp.mbt`、`impl/e119_record.mbt`、`impl/error.mbt`、`cmd/main/main.mbt` | 目录容量/占位 extent、verify 交叉校验、读取边界、El Torito section 头、SUSP 截断、非法日期、`--level` 用法错误 |
| 测试 | `impl/acceptance_boundary_wbtest.mbt`、`impl/negative_wbtest.mbt`、`impl/date_validate_wbtest.mbt`、`impl/dir_record_bound_wbtest.mbt`、`impl/write_dir_capacity_wbtest.mbt`、`impl/verify_dir_size_wbtest.mbt`、`impl/eltorito_sections_wbtest.mbt` | 边界、负向、日期、目录容量、声明尺寸、section 头；每条断言具体值或具体错误变体 |
| CI/对拍 | `.github/workflows/ci.yml`、`tools/oracle/real_iso.py`、`tools/oracle/content_hash.py`、`tools/oracle/test_inventory.py`、`tools/oracle/package_manifest.py`、`tools/oracle/pycdlib_write.py`、`tools/oracle/cli_expectations.py`、`tools/fixtures/udf_corpus.py` | 真实 Alpine ISO、300 文件内核挂载、内容 SHA256、用例对账、包/tag 逐文件比对、退出码与 UDF 边界 |
| 文档/示例 | `README.md`、`CHANGELOG.md`、`THIRD_PARTY_NOTICES.md`、`docs/*`、`examples/release_demo/*` | 验收台账、发布说明、第三方清单、演示产物 |

## 为什么不是机械生成 / 不是拆分 commit

1. **三个实质代码提交各自对应独立缺陷，不是把一个改动拆成多个提交**：
   - `c68a4c5`（11 文件）：`--level` 非法值改用法错误、Alpine 真实 ISO 对拍、El Torito
     section 头过度校验修复、`THIRD_PARTY_NOTICES.md`、UDF 1.02 自述、Web 口径，共 5 个
     验收项；每个子项有独立测试/脚本改动（`cli_expectations.py` 新增 4 条退出码用例、
     `real_iso.py` 新增 234 行、`eltorito_sections_wbtest.mbt` 新增 section 头用例）。
   - `7552646`（13 文件）：目录占位 extent 过小导致 Rock Ridge 单目录丢文件、`verify` 目录
     声明尺寸/尾部填充/ISO-Joliet 根条目数交叉校验、读取侧损坏目录记录长度报
     `BadDescriptor`；对应 7 条新用例（`write_dir_capacity_wbtest.mbt` 的 20/50/300 文件
     开/关 RR、子目录 25 文件；`verify_dir_size_wbtest.mbt` 的声明尺寸/尾部非零）。
   - `649e799`（6 文件）：SUSP 条目长度越过 area 末尾改 `raise Truncated`，非法日期改
     `raise BadDate`；`negative_wbtest.mbt` 与 `date_validate_wbtest.mbt` 同步补断言。
2. **CI 的 5 个连续提交是逐次定位不同根因，不是凑数**：`a22cec5` 修 `sudo mkdir` 造成的
   root 所有权、`1be6819` 修 `map=off` 下大小写假设、`f2cdcc4` 改 `-iname`、`184957d`
   修 `printf '%s' 000` 的八进制解析、`2c31b25` 修挂载名带 `;1` 后缀；每次只改
   `.github/workflows/ci.yml` 一个文件，失败/成功 run 号见 `docs/acceptance.md` A38。
3. **测试是手写断言而非生成模板**：新增用例都断言具体值（如
   `root keeps 300 files with Rock Ridge` 断言根目录条目数 300、逐文件内容；`verify` 用例
   断言问题文本包含“目录声明大小”），不是“跑通即过”的 smoke test。
4. **文档提交与代码提交分离但可追溯**：`7552646` 后紧跟 `122c686`/`b24f388` 记录 A37
   证据与 A29 口径；`2c31b25` 后紧跟 `af2bb0b` 记录 A38 的绿色 run；`649e799` 后紧跟
   `6c23059` 记录解析器收紧。这种拆分让“代码行为”与“验收证据”各自可 diff，不是把同一
   改动重复提交。

## 复算入口

```bash
git rev-list --count v0.7.13^{}            # 136
git rev-list --count d8f7dd9..v0.7.13      # 35
git diff --stat d8f7dd9..v0.7.13 | tail -1 # 49 files changed, 3924 insertions(+), 503 deletions(-)
git rev-list --count HEAD                  # 以当前 HEAD 为准（2026-12-12 采集为 24f28ae / 140）
```

## 全历史提交分布（截至 2026-12-25，HEAD `c45a074`，161 提交）

前面的分析只看 0.7.8 → 0.7.13 区间。为了让"提交是否被拆得过碎"这件事在全历史上也能核验，
这里按日期统计全部 161 个提交（`python tools/oracle/commit_stats.py`，原始输出见
`docs/evidence/commit-distribution-2026-12-25.txt`）：

| 日期 | 提交数 | 当天在做什么 |
|---|---|---|
| 2026-11-07 | 27 | 0.1.0 → 0.3.1 从零实现：卷描述符、目录树、Joliet、Rock Ridge、El Torito、CLI 与 CI 首次落地 |
| 2026-11-30 | 26 | 0.7.6 → 0.7.8：UDF 1.02 读取、64 位大映像、多段文件合并、写侧目录树，0.7.8 发布 |
| 2026-12-12 | 22 | 0.7.11 → 0.7.14 收尾与发布，以及 A37/A38 验收整改（解析器收紧、CI 300 文件挂载） |
| 2026-12-07 | 14 | 0.7.9/0.7.10 发布元数据修正与 demonstrate 产物生成 |
| 2026-11-12 | 11 | 0.3.x → 0.5.0：写侧骨架与 `create` 子命令 |
| 2026-12-09 | 10 | 目录占位 extent 与 verify 边界修复（0.7.11） |

其余 21 天共 62 个提交，是零散的单点修复与文档同步；27 个不同日期上有提交，
**没有集中在某个瞬间灌入上百个提交**。（表格是 2026-12-25 14:2x 的 161 提交快照；
其后的验收补录提交均为纯文档改动，三项指标口径不变，实时总数以 `git rev-list --count HEAD` 为准。）

三项"是否拆分/凑数"的核验（同一脚本）：

```text
$ python tools/oracle/commit_stats.py
commits_total=161
empty_commits=0                          # 树与父提交完全相同的提交：0 个
commits_touching_mbt=54
format_only_commits=0                    # 忽略空白差异后无实质变化的 .mbt 提交：0 个
docs_only_commits=48                     # 只改 docs/ 或 README/CHANGELOG 的提交：48 个
```

口径说明：`empty_commits` 用 `git diff-tree --root` 取每个提交的文件清单（`--root` 让
首个提交也列文件，避免把根提交误判为空）；`format_only_commits` 用
`git diff -w` 比较每个改过 `.mbt` 的提交，忽略空白后无差异才算"仅格式化"。
上述 27 / 26 / 22 的高峰对应的是三个发布里程碑（0.3.1 首次功能闭合、0.7.8 核心功能
交付、0.7.14 发布 + 验收整改），不是把一次改动拆成多个提交：每个提交都有独立文件改动，
里程碑日的提交里既有实现修复，也有与之配对的测试与验收记录（见上文"为什么不是机械生成"）。
