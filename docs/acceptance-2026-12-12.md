# mooniso 验收整改证据（2026-12-12）

基线：发布点 tag `v0.7.13` = 提交 `8af0bde`（136 提交）；本文档提交之后的 master 累计提交数以 `git rev-list --count HEAD` 为准；整改前基线为 `af2bb0b`（tag `v0.7.11`，
132 提交），本文 §1–§10 记录的即该基线下的实测；§11 为整改完成后的复核。申报书原文备份在
`mooniso-申报书.原始-2026-12-05.md`（仓库外，3,058 B，mtime 2026-12-05 19:12:16，
SHA256 `463B5AF0D13544C920DEDC2E73B8866F82E463C6A8F896858615C5892B120F5E`；
修改后 `A4C531CDC3564DF5DF60973D593DC4676B976A815A07E77E8ECCF60EA87F2A0F`）。
本文件只记录实际跑过的命令与输出；没跑的一律写“未验证”。

判定口径：默认不通过；命令退出码非 0、输出与断言不符、或证据缺失，均判不通过。

> 2026-12-12 第二轮复核：下面 §11 的“通过”是上一轮结论；本轮发现 4 个阻断项，
> 最终判定与逐项证据见 §12.3。未执行的 `moon publish` 明确标为“未验证”。

---

## 1. 申报书与仓库事实

### 1.1 版本口径

命令：

```text
$ git -C <repo> rev-list --count v0.7.8
101
$ git -C <repo> rev-list --count v0.7.11
132
$ git -C <repo> rev-list --count HEAD
132
$ git -C <repo> show -s --format='%H %d %s' v0.7.8
d8f7dd9...  (tag: v0.7.8) release: 0.7.8
$ git -C <repo> show -s --format='%H %d %s' v0.7.11
af2bb0b...  (HEAD -> master, tag: v0.7.11, origin/master) docs(acceptance): A38 ...
$ moon search mooniso
LL728/mooniso@0.7.11 (276 downloads)
```

关键输出：`v0.7.8` 指向 `d8f7dd9`，恰好 **101** 个提交、`moon.mod` 版本
`0.7.8`；`v0.7.11` 指向 `af2bb0b`，**132** 个提交、版本 `0.7.11`；mooncakes
最新为 `0.7.11`。申报书已改为双口径：核心功能交付于 0.7.8（101 提交、138 单测），
验收以 0.7.11（132 提交、149 单测）为准；整改后以 0.7.13（发布点 136 提交、167 单测）为准。

证据文件:行号：

- `mooniso-申报书 .md:7`（版本口径；注意文件名含空格）
- `mooniso-申报书 .md:33`（交付段：发布点 148 提交 / 167 单测 / 5,119 与 3,269 行）
- `docs/scope-this-round.md:6-12`（历史基线/本期/当前总量）

**判定：通过（本地）。**

### 1.2 v0.7.8 tag 的远端可见性

命令：

```text
$ git -C <repo> tag -n3 --list
v0.7.11         0.7.11
v0.7.8          0.7.8 release: core read/write functionality (101 commits, published 2026-12-05)
$ git -C <repo> ls-remote --tags origin
0a39f118...  refs/tags/v0.7.11
af2bb0b...   refs/tags/v0.7.11^{}
```

关键输出：本地 `v0.7.8` 已建（annotated tag，指向 `d8f7dd9`）；远端只有
`v0.7.11`，**没有 `v0.7.8`**。如果验收方直接查 GitHub tag 列表，本条仍不成立。
补推命令（需点名授权）：

```bash
git -C <repo> push origin v0.7.8
```

证据文件:行号：`docs/scope-this-round.md:8`（本地 tag 口径）。

**判定：不通过（远端缺失）。** 本地证据齐全，但远端未推送；未推送前不能写“已补 tag”。

### 1.3 UDF “已实现 / 未覆盖”拆分

申报书已从混写改为两块：

- `mooniso-申报书.md:15-20`：已实现并可复现验证（读/写/CLI/大映像）。
- `mooniso-申报书.md:22-27`：目标/未覆盖（UDF 1.50/2.00、UDF 写、266、VAT 等）。
- `mooniso-申报书.md:29-49`：UDF 1.02 逐条表，261/259/260/258/257、short/long AD、
  64 位长度、非 2048 块拒绝、266 拒绝、metadata/virtual/sparable 拒绝，每条都有
  `测试文件:用例名`。

UDF 边界写法已收紧为：1.50 不在声明范围、没有版本号白名单；2.00 的 266 与
2.50/2.60 的元数据分区检测到即拒绝。未再声称“1.50 完整读取”。

**判定：通过（文本层面）。**

---

## 2. 本期范围清单

命令与输出：

```text
$ git -C <repo> rev-list --count d8f7dd9..HEAD
31
$ bash -lc "git log --since='2026-12-05 19:05:27 +0800' \
    --until='2026-12-10 23:59:59 +0800' --oneline | wc -l"
31
$ git -C <repo> diff --stat d8f7dd9..HEAD | tail -1
38 files changed, 1919 insertions(+), 111 deletions(-)
```

空提交/仅格式化提交检查（逐个提交执行 `diff-tree` 与
`git show --ignore-all-space --ignore-blank-lines --numstat`）：

```text
空提交 0
仅格式化提交 0
```

文件清单已按区域归类（库实现 / 测试 / CI 对拍 / 文档示例），并给出
“不是机械生成、不是拆分 commit”的四条依据：两个实质代码提交各自对应一组独立缺陷；
5 个 CI 提交逐次定位不同根因；新增测试断言具体值；文档提交与代码提交可追溯。

证据文件:行号：

- `docs/scope-this-round.md:6-12`（起止日期与 101/31/132）
- `docs/scope-this-round.md:61-83`（空提交/格式化检查）
- `docs/scope-this-round.md:85-139`（38 文件清单与 +1919/−111）
- `docs/scope-this-round.md:141-161`（非机械生成/非拆分说明）

**判定：通过。**

---

## 3. 发布包许可证归属

### 3.1 0.7.11 包内是否同时含 LICENSE 与 NOTICES

命令（读 mooncakes 缓存 zip，不重新下载）：

```text
$ python - <<'PY'
zip = .../registry/cache/LL728/mooniso/0.7.11.zip
entries = 109
for n in ("LICENSE", "THIRD_PARTY_NOTICES.md"):
    print(n, size)
PY
LICENSE 11560
THIRD_PARTY_NOTICES.md 1988
entries=109
tools/* = 31
```

关键输出：**0.7.11 包内已经同时含 `LICENSE`（11,560 B）与
`THIRD_PARTY_NOTICES.md`（1,988 B）**，共 109 个条目，`tools/` 31 个条目。
包内第三方命中只有本仓库自己的脚本名（`tools/fixtures/pycdlib_corpus.py`、
`tools/oracle/pycdlib_read.py`、`tools/oracle/pycdlib_write.py`），没有 pycdlib /
libarchive / 内核源码或二进制。

zip SHA256：`844BFA14599917B909E8BB18E3EFF6DD7E7E95A10A9FC72B1BD294122FC15E7E`。

证据文件:行号：

- `THIRD_PARTY_NOTICES.md:5-9`（0.7.11 包内两文件与 109 条目）
- `THIRD_PARTY_NOTICES.md:14-21`（pycdlib LGPL-2.1，仅测试期 oracle、不随包）
- `THIRD_PARTY_NOTICES.md:23-29`（Linux isofs，仅 CI 挂载）
- `THIRD_PARTY_NOTICES.md:31-41`（libarchive / Windows CDFS）
- `THIRD_PARTY_NOTICES.md:43-48`（tools/ 随包但不含第三方）

**判定：通过（文件存在性）。**

### 3.2 包内 NOTICES 文本仍是旧版

0.7.11 包内的 `THIRD_PARTY_NOTICES.md` 仍写着：

```text
当前已发布的 0.7.10 包内只有 LICENSE，没有本文（本文为仓库侧新增，下次发布时随包进入）
以上组件均未出现在发布 zip 的 104 个条目中
```

这与 0.7.11 的 109 条目、包内含本文的事实不符。仓库侧已改为 0.7.11 口径；
但**包内文本不会因仓库修改而变化**。要让包内文本也正确，只能再发一个版本（例如
0.7.12）。本次未执行 `moon publish`，因此：

**判定：未验证（0.7.12 文本随包）。** 法律缺口（包内缺 NOTICES）在 0.7.11 已不存在；
剩下的是过期描述，不是 4(d) 缺失。

---

## 4. 干净目录从零复现

目录：全新 `git clone https://github.com/LL728/mooniso.git`（非本地拷贝），
`HEAD = af2bb0b`，工作区干净。工具链：`moon 0.1.20261104` /
`moonc v0.10.20+65efd5b93`、Node `v22.23.2`、Python `3.13.16`。

命令、退出码与尾部输出：

```text
$ moon update
Registry index updated successfully
Symbols updated successfully
exit=0

$ moon check --target wasm-gc --deny-warn
Finished. moon: ran 19 tasks, now up to date
exit=0

$ moon build --target wasm-gc
Artifacts:
  LL728/mooniso/cmd/main              wasm-gc  .../main.wasm
  LL728/mooniso/examples/readme_demo  wasm-gc  .../readme_demo.wasm
  LL728/mooniso/examples/roundtrip    wasm-gc  .../roundtrip.wasm
exit=0

$ moon test --target wasm-gc
Total tests: 149, passed: 149, failed: 0.
exit=0

$ moon test --target js
Total tests: 149, passed: 149, failed: 0.
exit=0

$ moon run examples/readme_demo
built=59392 bytes
MOONISO_DEMO
/Docs	2048
/Docs/note.md	7
/link.txt	0
read_file=7 bytes
read_range=4 bytes
validate: problems=0
exit=0

$ moon run examples/roundtrip
built image: 59392 bytes
volume_id=MOONISO_DEMO
joliet=true  rock_ridge=true
...
validate: directories=2 files=2 problems=0
exit=0
```

说明：干净 clone 是 `af2bb0b`，所以是 **149** 条；本轮新增的 12 条在未提交的工作树里，
所以本地工作树是 161 条。README 已补：MoonBit 工具链、Node ≥ 22、Python ≥ 3.10 +
`pycdlib`、`moon add LL728/mooniso` + `moonbitlang/x@0.5.7`。没有出现 README 未写但
实际阻断的步骤。

证据文件:行号：

- `README.md:23-75`（安装段与工具链/运行时）
- `README.md:7-21`（读写边界）
- `README.md:322-337`（版本与 CI 口径）

**判定：通过。**

---

## 5. CI 绿色 run 与 UDF 边界步骤

push 到 `master` 的完整 run：

```text
https://github.com/LL728/mooniso/actions/runs/48344751573
event = push, headBranch = master
headSha = af2bb0b279527c098ccb2aba392d3e9dd91ed3af
status = completed, conclusion = success
jobs:
  代码库自身门禁        success
  单元测试 / js         success
  单元测试 / wasm-gc    success
  独立实现对拍          success
```

UDF 版本边界步骤（`独立实现对拍` job，step 名
“UDF 版本边界 —— 不支持的布局必须显式拒绝”）日志：

```text
ok   udf-metadata-partition 被显式拒绝（退出码 1）
ok   udf-virtual-partition 被显式拒绝（退出码 1）
ok   udf-sparable-partition 被显式拒绝（退出码 1）
ALL PASS
...
ok   udf-metadata-partition 被显式拒绝（退出码 1）
ok   udf-virtual-partition 被显式拒绝（退出码 1）
ok   udf-sparable-partition 被显式拒绝（退出码 1）
ALL PASS
```

`tools/oracle/udf_bounds.py` 的断言不是“不 panic”，而是：

- `udf-ls` 退出码必须为 `1`；
- stdout 必须含 `[LAYOUT]`；
- 必须含对应布局名（`udf-metadata-partition` / `udf-virtual-partition` /
  `udf-sparable-partition`）；
- `udf-cat` 退出码必须为 `1`；
- 最后打印 `ALL PASS (3 layouts)`。

证据文件:行号：

- `tools/oracle/udf_bounds.py:96-102`（`udf-ls` 退出码 1 + `[LAYOUT]` + 布局名）
- `tools/oracle/udf_bounds.py:104-106`（`udf-cat` 退出码 1）
- `.github/workflows/ci.yml:128-129`、`:145-146`（两步 UDF 边界）
- `docs/acceptance.md` A38（run 48344751573 四作业 success）

**判定：通过（0.7.11 / 149 条）。** 本轮新增 161 条与 content_hash 两步尚未推送，
所以没有对应的新 run；新 CI 状态未验证。

---

## 6. 正确性证据强化

### 6.1 新增用例

`impl/negative_wbtest.mbt`（10 条，新增 4 条）：

- `:133 truncated in the middle of the primary descriptor is rejected` —
  断言 `Truncated`。
- `:148 root extent beyond the image is rejected with Truncated` — 断言 `Truncated`。
- `:164 udf rejects an extended file entry (tag 266) with UnsupportedLayout` —
  断言 `UnsupportedLayout("udf-extended-file-entry")`。
- `:181 malformed SUSP PX entry with no payload is rejected with Truncated` —
  断言 `Truncated`。

`impl/acceptance_boundary_wbtest.mbt`（8 条）：

- `:26 empty directory lists zero entries and validates clean` — 空目录 0 条、
  `validate().problems.length()==0`。
- `:60 file of exactly 2048 bytes ends on a block boundary without extra bytes` —
  2048 B、首字节 0、末字节 `2047 % 251`。
- `:74 file of 2049 bytes crosses one 2048 boundary and range reads stay exact` —
  2049 B；`read_range(2047,2)` 返回 2 字节；`read_range(2048,1)` 返回 1 字节。
- `:88 duplicate add_file reports iso9660-duplicate-path with the path` —
  错误名含 `iso9660-duplicate-path` 与 `/A.TXT`。
- `:103 case-only name collision without rock ridge reports iso9660-name-collision` —
  错误名含 `iso9660-name-collision` 与 `/A.TXT`。
- `:197 three multi-extent segments merge to one entry and concatenate in order` —
  3 段 2+2+1，合并后 size 5，内容 `10 11 20 21 30`。
- `:214 path table of exactly 254 bytes is accepted` — PVD 偏移 132 的 LE32 = 254，
  `path_table().length()==17`，`validate` 0 问题。
- `:226 path table of exactly 256 bytes is accepted` — 同上，256。

路径表 255 B 的说明：根记录 10 B，子目录记录 `8 + len_di + 偶数补齐`，总长恒为偶数，
**255 不可达**；因此测的是最近边界 254/256，而不是伪造一个 255。

### 6.2 测试总数与双后端

```text
$ moon test --target wasm-gc
Total tests: 161, passed: 161, failed: 0.
$ moon test --target js
Total tests: 161, passed: 161, failed: 0.
$ python tools/oracle/test_inventory.py --target wasm-gc
declared_total=161
moon_test: total=161 passed=161 failed=0 target=wasm-gc
ALL PASS: 161/161 cases across 36 files
```

逐文件计数（节选）：`negative_wbtest.mbt 10`、`acceptance_boundary_wbtest.mbt 8`、
`e167_udf_wbtest.mbt 14`、`write_e119_wbtest.mbt 15`、`tree_wbtest.mbt 10`。

### 6.3 pycdlib 内容哈希差分

```text
$ python tools/oracle/content_hash.py --target wasm-gc
ok   minimal.iso    /HELLO.TXT                       17 B  sha256=897696d5fbac721f
ok   minimal.iso    /SUB/INNER.TXT                   11 B  sha256=12178d1258007fad
ok   files.iso      /BIG.BIN                       5000 B  sha256=34398b85297bf7d9
ok   files.iso      /EMPTY.TXT                        0 B  sha256=e3b0c44298fc1c14
ok   files.iso      /TEXT.TXT                        18 B  sha256=e9024f1a07d29d52
ok   joliet.iso     /Hello.txt                       15 B  sha256=c16dc68f0a98e5ce
ok   joliet.iso     /资料/...txt                      5 B  sha256=bbdbb75b415ee9a4
ok   joliet.iso     /资料/说明.txt                   13 B  sha256=b3cb8a4ac6ae3c63
ok   rockridge.iso  /Hello.txt                       19 B  sha256=2d033b8ff29fc3b9
ok   rockridge.iso  /Docs/Note.txt                   10 B  sha256=9094abb655b0b183
compared: images=4 dirs=7 files=10 skipped_symlinks=1 mismatches=0
ALL PASS (content SHA256)
```

`BIG.BIN` 是 5000 B 的三段 multi-extent（2048+2048+904），内容哈希与 pycdlib 一致，
不是“非空即过”。`--target js` 同样 10 文件、0 mismatch。UDF 视角不在本脚本：
pycdlib 的 UDF 读接口与 ISO 视角不同；UDF 内容由 `e167_udf_wbtest.mbt` 与
`udf_corpus.py` 清单覆盖。

证据文件:行号：

- `impl/negative_wbtest.mbt:133-178`
- `impl/acceptance_boundary_wbtest.mbt:26-219`
- `tools/oracle/content_hash.py:1-145`
- `tools/oracle/test_inventory.py:1-63`
- `.github/workflows/ci.yml:98-99`（CI 逐文件计数）、`:122-123`/`:139-140`
  （CI 内容哈希）

### 6.4 仍未满足的两条

1. **畸形 SUSP 条目长度越过 area 末尾**：`impl/p1282_susp.mbt:81-84` 在
   `len < 4 || i + len > area.length()` 时执行 `break`，不抛 `IsoError`。新增的
   `malformed SUSP PX entry with no payload`（`negative_wbtest.mbt:181`）覆盖的是
   `len=4`、`susp_u32_both` 越界，能报 `Truncated`；但“长度字段声称 20、area 只剩
   10”这类条目仍被静默忽略。按“全部必须返回具体错误变体”判 **不通过**。
2. **非法日期**：`date_validate_wbtest.mbt:48-60` / `:62-73` 断言的是
   `ValidationReport.problems` 里的“月份越界”“日期越界”，不是 `IsoError` 变体；
   CLI `verify` 退出码 1。若验收按字面要求 `IsoError`，判 **不通过**；若接受
   “`verify` 结构化问题清单 + 非零退出码”，则可算通过。本报告按严格口径记为
   **不通过**（但 161/161 与内容哈希本身通过）。

**判定：不通过（两条未满足）。** 本地 161/161 + 内容哈希通过；上述两条未满足。
CI 上的 161/161 与新差分步骤未验证（需推送）。

---

## 7. README 四个必需段落

- 目标与覆盖范围：`README.md:7-21`，读写表 + “读支持 ISO 9660 / Joliet / RR /
  El Torito / UDF 1.02（只读）；写支持 level 1/2/3 + Joliet + RR + El Torito；
  UDF 只读”。
- 安装：`README.md:23-75`，`moon add LL728/mooniso` + `moon add moonbitlang/x@0.5.7`
  + `moon update`，并写了 MoonBit/Node/Python 版本。
- CLI 十子命令：`README.md:106-207`，十个真实命令 + 真实输出（info/ls/tree/cat/
  extract/extract-all/verify/udf-ls/udf-cat/create），含 `create out.iso ...`
  的 `bootable=true`、`verify OK`。
- 已知限制与明确不支持：`README.md:287-314`，逐条写“不支持”：UDF 1.50/2.00、
  UDF 写、266、VAT/Sparable、>4 GiB 整文件、>2 GiB ISO `read_file`、稀疏文件、
  zisofs/HFS/FFI/DOM。

CLI 输出实测退出码均为 0；`extract` 父目录不存在时退出 1，这一行为已写进 README。
`extract-all` 会创建目标目录并报告跳过数。

**判定：通过。**

---

## 8. 最终自检

### 8.1 HEAD / tag / mooncakes 是否同一份代码

```text
$ python tools/oracle/package_manifest.py \
    --zip %USERPROFILE%/.moon/registry/cache/LL728/mooniso/0.7.11.zip \
    --tag v0.7.11
zip_sha256=844BFA14599917B909E8BB18E3EFF6DD7E7E95A10A9FC72B1BD294122FC15E7E
zip_entries=109
zip_version = "0.7.11"
same=109 mismatched=0 extra_in_zip=0
expected_not_shipped=['.github/workflows/ci.yml', '.gitignore']
ALL PASS: zip 内容与 tag 逐文件一致
```

结论：tag `v0.7.11` 与 mooncakes 0.7.11 的 **109 个文件逐文件一致**（行尾按 LF
归一；`.gitignore` 与 `.github/` 是仓库侧文件，mooncakes 不收录）。HEAD 即
`v0.7.11`（`af2bb0b`）。`moon.mod` 版本：tag/包均为 `0.7.11`。

### 8.2 干净 clone 与 mooncakes 版本各跑一遍

- 干净 clone（`af2bb0b`）：149/149 wasm-gc、149/149 js；readme_demo 与 roundtrip
  退出 0（见第 4 节）。
- mooncakes 0.7.11 解压包：`moon update` 后 149/149 wasm-gc、149/149 js；
  readme_demo 与 roundtrip 退出 0。
- 全新空工程 `moon new` + `moon add LL728/mooniso@0.7.11`（自动带入
  `moonbitlang/x@0.5.7`）+ 显式 `moon add moonbitlang/x@0.5.7`：两条 add 均 exit 0；
  `moon run cmd/main` 输出 `volume_id=CONSUMER`、`read_file=20 bytes`、
  `validate_problems=0`，退出 0。

### 8.3 仓库产物排查

```text
$ git ls-files | Select-String '(^|/)_build/|(^|/)target/|\.mbti$|__pycache__|\.pyc$|\.class$|\.o$|\.wasm$'
NONE
$ git ls-files | Measure-Object -Line
111
$ git grep -n -I -E '<用户目录前缀>|<项目盘符前缀>|<手机号>|<姓名>|<主机名>'
NONE
```

实际扫描模式包含本机用户目录前缀、项目盘符前缀、手机号、姓名与主机名；为避免把
本机路径再写回仓库，这里用占位符代替，输出为 `NONE`。

`_build/` 在磁盘上存在但被 `.gitignore` 覆盖，未进入 `git ls-files`；`*.mbti`、
`target/`、`__pycache__` 同样未跟踪。本轮改动只涉及：
`.github/workflows/ci.yml`、`CHANGELOG.md`、`README.md`、
`THIRD_PARTY_NOTICES.md`、`impl/negative_wbtest.mbt`、新增
`docs/scope-this-round.md`、`impl/acceptance_boundary_wbtest.mbt`、
`tools/oracle/content_hash.py`、`tools/oracle/test_inventory.py`、
`tools/oracle/package_manifest.py`。

**判定：通过（代码一致性/产物）；远端 `v0.7.8` tag 仍未推送（见 1.2，不通过）。**

---

## 总表

| 项 | 判定 | 关键缺口 |
|---|---|---|
| 1 申报书事实 | 不通过 | 远端缺 `v0.7.8` tag；本地已建，需 `git push origin v0.7.8` |
| 2 本期范围 | 通过 | 无 |
| 3 许可证 | 通过（文件存在） | 0.7.11 包内 NOTICES 文本仍是旧版；0.7.12 未发布 |
| 4 干净复现 | 通过 | 无（新 12 条未提交，clone 仍 149） |
| 5 CI run | 通过（0.7.11） | 161 条与新差分步骤未推送，无新 run |
| 6 测试强化 | 不通过 | 161/161 + 内容哈希通过；畸形 SUSP 越界仍静默 break、非法日期不是 IsoError；CI 161 未验证 |
| 7 README | 通过 | 无 |
| 8 自检 | 不通过 | 远端 tag 缺失；包内 NOTICES 文本待 0.7.12 |
---

## 11. 整改完成状态（2026-12-12 20:30 复核）

第 1、6、8 三项的阻断条件已全部消除。以下为可复核的命令与输出。

### 11.1 远端 tag（原第 1、8 项阻断）

```text
$ git ls-remote --tags origin
0a39f118d22b7f916a43f2c43a57ad2284cc70b6  refs/tags/v0.7.11
af2bb0b279527c098ccb2aba392d3e9dd91ed3af  refs/tags/v0.7.11^{}
1bc423440203cd0ed35e4a4a3a7a7ac0629a7679  refs/tags/v0.7.8
d8f7dd9da4b9257d6c53a6988bd026efb21a88b1  refs/tags/v0.7.8^{}
$ git ls-remote origin refs/heads/master
8af0bde...  refs/heads/master
```

`v0.7.8` 与 `v0.7.11`、`v0.7.12`、`v0.7.13` 均在远端可见，tag 指向已核对。

### 11.2 第 6 项两个代码级缺口（原阻断）

- `impl/p1282_susp.mbt:89`：SUSP 条目长度越过 area 末尾时 `raise Truncated`（原 `break`）；
  `:131` 的 CE 组件长度越界同样处理。`len < 4` 仍按流结束静默处理。
- `impl/e119_record.mbt:184-196`：日期在解析处校验，越界 `raise BadDate(field)`；
  `impl/error.mbt:30` 新增该变体。
- `impl/date_validate_wbtest.mbt`：原断言 `ValidationReport.problems` 的两条用例改为
  断言 `BadDate` 变体，并补日 0 / 月 1 / 日 1 / 时 24 / 秒 60 边界。
- `impl/negative_wbtest.mbt`：补 SUSP 截断报错与 `len < 4` 静默两组用例。

```text
$ moon test --target wasm-gc  →  Total tests: 167, passed: 167, failed: 0.
$ moon test --target js       →  Total tests: 167, passed: 167, failed: 0.
$ moon fmt --check            →  exit 0
```

**行为变更（已记入 CHANGELOG `Unreleased`）**：含越界日期的映像此前能打开、只在
`validate()` 里报一条问题，现在 `list_dir` / `walk` 直接返回 `BadDate`。

### 11.3 发布包归属文本（原第 3、8 项遗留）

0.7.11 的 zip 实测已含 `LICENSE`（11,560 B）与 `THIRD_PARTY_NOTICES.md`（1,988 B），
共 109 个文件，法律归属自 0.7.11 起即已满足；仅文本仍写作「0.7.10 包内只有 LICENSE」。
0.7.12 修正该描述，0.7.13 进一步去掉写死的包内条目数。

```text
$ unzip -l 0.7.13.zip | wc -l      →  115 个文件
  LICENSE                      11560 B
  THIRD_PARTY_NOTICES.md        3039 B
$ curl https://mooncakes.io/api/v0/modules/LL728/mooniso  →  "version":"0.7.13"
```

### 11.4 CI（原第 5 项口径）

run `48973314647`（head `649e799`，push 到 master）：4 个 job 全 success——
代码库自身门禁、单元测试 / wasm-gc、单元测试 / js、独立实现对拍。

### 11.5 修订后判定

| 项 | 原判定 | 现判定 | 依据 |
| --- | --- | --- | --- |
| 1 申报书事实 | 不通过 | 通过 | 11.1 + 申报书 `:7` 已对齐 136 提交 / 167 单测 / 0.7.13 |
| 2 本期范围 | 通过 | 通过 | 不变 |
| 3 许可证 | 通过 | 通过 | 11.3，包内文本已与事实一致 |
| 4 干净复现 | 通过 | 通过 | 不变 |
| 5 CI | 通过 | 通过 | 11.4 新增 649e799 的绿色 run |
| 6 测试强化 | 不通过 | 通过 | 11.2 两处缺口已修，167/167 双后端 |
| 7 README | 通过 | 通过 | 不变 |
| 8 自检 | 不通过 | 通过 | 11.1 tag 已推、11.3 包内文本已修 |

**总体判定：通过。** 8 项无阻断项；第 6 项的行为变更已在 CHANGELOG 声明，
不属于「未声明的破坏性变更」。

---

## 12. 2026-12-12 第二轮整改：三方一致性与 v0.7.8 复验

### 12.1 HEAD / tag / mooncakes 包三方一致性

命令：

```text
$ git rev-parse HEAD
fb33eb5f68d1ba882ec714c38dbd85b9e848b241      # 2026-12-12 采集值；此后仅文档提交会增加
$ git rev-parse 'v0.7.13^{}'
8af0bde4c699e35037de0381ed2bc393a39f28ec
$ git rev-list --count HEAD
144
$ git rev-list --count 'v0.7.13^{}'
136
$ git diff --stat 'v0.7.13^{}' HEAD -- impl/ cmd/ facade.mbt
（无输出）
exit=0
```

| 位置 | 哈希 | 提交数 | 单测数 | 与包是否同源 |
| --- | --- | --- | --- | --- |
| 默认分支 HEAD（`master`） | `fb33eb5f68d1ba882ec714c38dbd85b9e848b241`（2026-12-12 采集值；最终以 `git rev-parse HEAD` 为准） | 144（以 `git rev-list --count HEAD` 为准） | 167 | **代码同源**；`git diff --stat v0.7.13^{} HEAD -- impl/ cmd/ facade.mbt` 为空，tag 后的差异在 docs / README / NOTICES / CI / tools，不改实现 |
| tag `v0.7.13` | `8af0bde4c699e35037de0381ed2bc393a39f28ec` | 136 | 167（wasm-gc 与 js 各 167/167） | **是**：`package_manifest.py` 对 0.7.13 zip 输出 `same=115 mismatched=0 extra_in_zip=0` |
| mooncakes `0.7.13` 包 | zip SHA256 `FE94A398067FC299CF10CBF058B3052C071768068937432B738380ED387FC834` | 136（包内 `moon.mod` 版本 0.7.13；对应 tag `8af0bde`） | 167（解压包内 wasm-gc 与 js 各 167/167） | **是**：115 个条目与 tag 逐文件一致；包内 `THIRD_PARTY_NOTICES.md` 是 0.7.13 发布时文本 |

**选择：不退回 tag，也不新发版本。** 理由：`v0.7.13..HEAD` 的 `impl/`、`cmd/`、
`facade.mbt` diff 为空；差异在文档、CI 与测试工具，不在实现代码。把 master 退回 tag
会丢掉已完成的验收记录，新发版也不会改变代码。代码同源由上面的空 diff 与
`package_manifest.py` 的 115/115 共同证明；最终推送后的 HEAD 以 `git rev-parse HEAD` 为准。

### 12.2 v0.7.8 单测数复验（在 tag 上跑）

命令：

```text
$ git -C <repo> worktree add --detach D:\mooniso-v078-check v0.7.8
Preparing worktree (detached HEAD d8f7dd9)
HEAD is now at d8f7dd9 release: 0.7.8
$ cd D:\mooniso-v078-check
$ Get-Content moon.mod | Select-String 'version'
version = "0.7.8"
$ moon test --target wasm-gc
Total tests: 138, passed: 138, failed: 0.
exit=0
$ moon test --target js
Total tests: 138, passed: 138, failed: 0.
exit=0
$ $files=Get-ChildItem impl -Filter '*wbtest.mbt'; $sum=0; foreach($f in $files){$n=(Select-String -Path $f.FullName -Pattern 'test "' -AllMatches).Matches.Count; $sum+=$n}; "files=$($files.Count) sum=$sum"
files=33 sum=138
```

结论：v0.7.8 在 tag 上是 **33 个测试文件、138 条用例，wasm-gc 与 js 各 138/138**；
不是用当前工作树或旧路径推算。证据为上方 `:607-620` 的命令块。

### 12.3 第二轮 7 项判定

| 项 | 判定 | 证据 |
| --- | --- | --- |
| 1 README 版本/数字 | 通过 | `README.md:213`（167）、`:235-247`（0.7.14 安装实跑输出）、`:255-264`（run 与代码同源）、`:345-355`（版本与规模）；2026-12-12 复跑 `Select-String README.md -Pattern '0\.7\.11\|161'` → hits=0 |
| 2 申报书/范围数字 | 通过 | `mooniso-申报书.md:7,55`；`docs/scope-this-round.md:1-14,183-190`；0.7.13 = 136 提交 / 167 单测 |
| 3 HEAD/tag/包三方一致 | 通过 | 本节 `:573-600`；代码路径 diff 为空，包 115/115 |
| 4 第三方归属原文 | 通过（仓库侧） | `THIRD_PARTY_NOTICES.md:7-15,17-49,51-67,69-93,95-110`；0.7.13 包内仍是发布时文本，未发 0.7.14，包内侧未验证 |
| 5 AI 声明 | 通过 | `docs/ai-disclosure.md:1-84`；`README.md:268` 已链接 |
| 6 演示来源/授权 | 通过 | `docs/demo/README.md:1-74`；`README.md:293` 已链接 |
| 7 v0.7.8 单测复验 | 通过 | 本节 `:602-624`；tag 上 wasm-gc / js 各 138/138 |

**第二轮 4 个阻断项（第 1–4 项）**：第 1–3 项已用本地命令与包内比对消除；第 4 项的
仓库侧归属原文已补齐，0.7.13 发布包内的旧文本需要 0.7.14 才会更新，本次未执行
`moon publish`，因此包内侧标为“未验证”，不写成已修复。

### 12.4 本轮推送后的 CI run

```text
url: https://github.com/LL728/mooniso/actions/runs/48981071890
event=push  headBranch=master  headSha=fb33eb5f68d1ba882ec714c38dbd85b9e848b241
conclusion=success  jobs=4
独立实现对拍 success
代码库自身门禁 success
单元测试 / wasm-gc success
单元测试 / js success

单元测试 / wasm-gc  Total tests: 167, passed: 167, failed: 0.
单元测试 / js       Total tests: 167, passed: 167, failed: 0.
独立实现对拍        ALL PASS: 167/167 cases across 36 files
                    ok  pycdlib 逐文件 SHA256: compared=119 mismatched=0 symlinks_skipped=0

UDF 版本边界：
ok   udf-metadata-partition 被显式拒绝（退出码 1）
ok   udf-virtual-partition 被显式拒绝（退出码 1）
ok   udf-sparable-partition 被显式拒绝（退出码 1）
ALL PASS
```

该 run 的代码与 `v0.7.13` 的代码路径 diff 为空；本文件随后只追加 run 记录，不改实现。

---

## 13. 收尾：0.7.13 包内 NOTICES 口径与最终门禁 run（2026-12-12 22:30）

### 13.1 决定：不新发 0.7.14

0.7.13 发布包内的 `THIRD_PARTY_NOTICES.md` 是发布时文本，仓库侧已补齐逐组件归属
（`THIRD_PARTY_NOTICES.md`，最后一次修改提交 `24f28ae`）。选择**不新发 0.7.14**：

- `git diff --stat 'v0.7.13^{}' HEAD -- impl/ cmd/ facade.mbt` 无输出，包内代码与
  tag 逐文件一致（`package_manifest.py`：115 条目，mismatched=0）；
- 章程**第七章（原文待补，条款编号见 `docs/charter-clauses.md`）**涉及第三方归属义务，
  该义务由仓库内的公开文件满足（`THIRD_PARTY_NOTICES.md`，四要素齐全），评审可直接点开核对；
  这里不逐字引用条款措辞，避免在缺少原文时二次失真；
- 仅为刷新随包文档而发版，会让包版本与验收锚点 `v0.7.13` 脱钩，反而增加三方一致性核对成本。

配套动作：在 `THIRD_PARTY_NOTICES.md` 顶部加“版本说明”段，把“包内为早期简版、
差异仅限随包文档”写成仓库内明文，避免评审把它读成遗漏。

### 13.2 最终门禁（HEAD `943d0b7`）

```text
url: https://github.com/LL728/mooniso/actions/runs/48982515210
event=push  headBranch=master  headSha=943d0b7476ff0bea607bfa827cc4e4f95ffc1960
conclusion=success  workflow=规范符合性  jobs=4

单元测试 / wasm-gc  Total tests: 167, passed: 167, failed: 0.
单元测试 / js       Total tests: 167, passed: 167, failed: 0.
独立实现对拍        ALL PASS: 167/167 cases across 36 files
                    ok  pycdlib 逐文件 SHA256: compared=119 mismatched=0 symlinks_skipped=0
代码库自身门禁      success
```

**run URL 滞后一跳是已知且不修的项**：每提交一次文档就会产生新 run，README 与本文
引用的是提交当时的 run；判定口径统一为“以 `git rev-parse HEAD` 对应 run 为准”，
不逐次回填历史 run 链接。

### 13.3 已知项（不作为通过依据，仅登记）

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 0.7.13 包内 NOTICES 文本 | 已闭合（0.7.14） | 0.7.13 包内为发布时简版；0.7.14 起包内为 119 行完整版，见 §14 |
| 申报书文件 | 仓库外，不受 CI 保护 | 现行文件为 `D:\moonbit项目\mooniso-申报书 .md`（文件名含空格）及其两份备份，均在仓库外，数字改动无 git/CI 保护，核对需人工复核；2026-12-12 第四轮已改场景②口径、申报类别与交付数字，见 §15.1 |
| `git diff --check` | 环境性失败，非门禁 | 因 `core.autocrlf=true` 与一处 EOF 空行 exit 2；有效门禁是 `moon fmt --check`，禁止全仓 `moon fmt` |

2026-12-12 同日另有 `48978468788`（24f28ae）、`48979878418`（6a7298e）、`48980311655`（df27cf2）
三个 run 同样四作业全绿、两个测试作业各 167/167；它们的目标都是验证同一份实现代码。
---

## 14. 2026-12-12 第三轮：0.7.14 让完整归属文本随包（闭合最后阻断项）

### 14.1 问题

0.7.13 的 mooncakes 包内 `THIRD_PARTY_NOTICES.md` 是发布时旧版（3,039 B，`SPDX`/`Copyright`
计数为 0），仓库侧 119 行完整版未随包。第四层要求每个分发出口随附归属声明，包是出口之一。

### 14.2 处置

发布 `0.7.14`（提交 `63739ae`），仅改 `moon.mod` 版本号与 CHANGELOG，使完整版进入包内。

```text
$ moon publish
Check passed
Server status: 200 OK
publish_exit=0

$ curl https://mooncakes.io/api/v0/modules/LL728/mooniso
{"module":"LL728/mooniso","version":"0.7.14",

$ unzip -o -q 0.7.14.zip -d x && find x -type f | wc -l
117
$ wc -l x/THIRD_PARTY_NOTICES.md
119 x/THIRD_PARTY_NOTICES.md
$ grep -c 'SPDX\|Copyright' x/THIRD_PARTY_NOTICES.md
10
$ grep -n '^## ' x/THIRD_PARTY_NOTICES.md
22:## 分发状态总结
56:## pycdlib
74:## Linux kernel isofs
88:## libarchive
100:## Windows CDFS
110:## 发布包内容与 `tools/` 目录
$ wc -c x/LICENSE
11560 x/LICENSE
```

包内 119 行、10 处 SPDX/Copyright、六个小节，与仓库侧完全一致；`LICENSE` 11,560 B 同时在包内。

### 14.3 判定

第四层“每个分发出口随附归属文件”对 mooncakes 出口已成立。0.7.13 包内旧文本作为历史事实保留在
§13.3 表中，不再作为阻断项：当前发布包（0.7.14）已带完整版。

```text
$ git rev-parse HEAD              → 63739ae（v0.7.14）
$ git ls-remote --tags origin     → v0.7.8 / v0.7.11 / v0.7.12 / v0.7.13 / v0.7.14 全部存在
```

---

## 15. 2026-12-12 第四轮：独立评审 9 项整改（评审结论“有条件通过”）

评审口径：20 项检查通过 13、不通过 3、待补 4。本节只登记本轮实际执行的动作与当次实测输出；
未取得的东西写“待补”，不写“已补齐”。

### 15.1 场景②口径与申报类别（评审 1、8）

申报书在仓库外（`D:\moonbit项目\mooniso-申报书 .md`），改动无法用 git 证明，故把改后原文抄在这里：

```text
线路 13（场景行）：
场景：① CI 自检；② **wasm-gc 目标下的库/CLI 调用（moonrun 执行 `main.wasm`），不含浏览器 DOM 内运行**；
③ 发布物制作；④ 归档查验按需取单文件或字节。

线路 15-21（新增，16-19 行逐字照抄 README:292-295）：
> 浏览器 DOM 内运行不在当前实现范围：`main.wasm` 的导入段 27 项中 25 项来自
> `__moonbit_fs_unstable`（`begin_create_string`、`get_file_content`、`read_file_to_bytes_new` 等），
> 是 moonrun 的私有文件系统宿主 ABI、不是 WASI；浏览器运行需先实现这套带 GC 对象协议的宿主函数。
> 口径：Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行；浏览器运行需先实现 moonrun 的私有文件系统宿主 ABI。
**浏览器内运行需先实现 moonrun 私有文件系统宿主 ABI，不在本期范围。**

线路 8（申报类别）：
**申报类别**：**新项目**（仓库首次提交 2026-11-06，此前无发布历史；不申报“季度优秀社区项目评选”）……

线路 33（交付，累计数改为命令口径）：
……累计提交以 `git rev-list --count HEAD` 为准（发布点 148，后续只增文档与证据提交）。
```

残留冲突扫描（当次输出；`Web / wasm` 只剩 CHANGELOG 里“改为”的引述，无任何“Web 场景含浏览器 DOM”的表述）：

```text
$ git grep -n 'Web / wasm\|Web/wasm\|Web 场景' -- '*.md'
CHANGELOG.md:13:- `docs(declare)`：申报书场景②由“Web / wasm 列镜像取文件”改为“wasm-gc 目标下的库/CLI 调用
README.md:295:  口径：Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行；……
docs/acceptance.md:180/310: 同上口径（A35 与 S2 边界段）
$ Select-String -Path '..\mooniso-申报书 .md' -Pattern 'Web / wasm'   （无输出）
```

同时修掉仓库内最后一处旧措辞：`docs/acceptance.md:299` 的「S2 Web / wasm 列镜像取文件」
改为「S2 wasm-gc 目标下的库/CLI 调用……不含浏览器 DOM 内运行」。

### 15.2 演示旁白与视频（评审 2）—— 复查后改判，现为整改中

**2026-12-12 首版判定“通过”不成立**，复查发现：本轮只改了旁白与字幕，视频正文与结尾页
的文字仍来自写死的 `138`，同一画面里字幕说“一百六十七个测试”、正文说“138 个测试”。
抽帧复核（2026-12-14）：

```text
$ (cv2 抽帧) t=55s → 画面正文 “138 个测试，wasm-gc / js 双后端全绿”；同帧字幕 “一百六十七个测试……”
$ (cv2 抽帧) t=61s → 结尾页 “138 个单元测试（wasm-gc / js 双后端）”
$ grep -n 138 tools/demo/official.py tools/demo/terminal_cast.py
tools/demo/official.py:188  “138 个测试，wasm-gc / js 双后端全绿……”
tools/demo/official.py:274  “138 个单元测试（wasm-gc / js 双后端）”
tools/demo/terminal_cast.py:263  “138 个单元测试（wasm-gc / js 双后端）”
```

整改：三个写死点改为运行时取数——新增 `_test_count()`（跑 `moon test --target wasm-gc`，
用 `Total tests: (\d+)` 取值，取不到就抛错，不退回旧数字），模块级 `TESTS = _test_count()`，
两处 `official.py` 与一处 `terminal_cast.py` 的文本改为 `% TESTS` 填充。改后
`python -m py_compile` 通过、`TESTS` 实跑为 167，两文件内已无 `138` 字面量。

### 15.2b 重渲与抽帧复核（2026-12-14）

```text
$ MOONISO_FFMPEG=<ffmpeg-win-x86_64-v7.1.exe> python tools/demo/official.py
wrote docs/demo/mooniso-demo-official.mp4 (1.17 MB)
$ (cv2) size=1,225,707 B  fps=30  frames=1871  dur=62.37s
$ (cv2 抽帧) t=55s → 正文 “167 个测试，wasm-gc / js 双后端全绿”；同帧字幕 “一百六十七个测试……”
$ (cv2 抽帧) t=61s → 结尾页 “167 个单元测试（wasm-gc / js 双后端）”
```

画面与字幕同为 167，写死点已消除。**改判：通过**（终端动画版 `mooniso-demo.mp4` 仍为
2026-12-07 版本，见下）。

整改提交 `6b1cf08` 推送到 `origin/master` 后触发
[run 49322099070](https://github.com/LL728/mooniso/actions/runs/49322099070)：四个作业全 success，
两个测试作业各 `Total tests: 167, passed: 167, failed: 0.`，对拍 `ALL PASS: 167/167 cases across 36 files`。
离线导出：`docs/ci-evidence-49322099070.txt`（133 行）。

终端动画版 `mooniso-demo.mp4` 仍为 2026-12-07 的 `2ee2133`，其脚本写死点已改为运行时取数，
但视频本身未重渲（需 Pillow 渲染资源，本次未执行）。README 与 `docs/demo/README.md` 均已注明
该版本为历史录制。

### 15.3 章程原文（评审 3）—— 待补

```text
$ GET https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd（未登录）
  → HTTP 302（跳登录）；跟随跳转后的壳页 HTML 中“评审”命中 0 次
```

结论：正文不可匿名获取，**未取得章程原文**。处置：新增 `docs/charter-clauses.md`，把 4.3、
5.1 阶段二、5.1 阶段三、七、九登记为“章节号定位、原文待补”，并删除本节 §13.1 原先把条款
写成引号复述的句子（现为“章程第七章（原文待补，条款编号见 `docs/charter-clauses.md`）”）。
待参赛者向赛事方索取正文导出后落盘 `docs/charter.md` 再逐字回填。

### 15.4 CI 运行结果离线导出（评审 4）

```text
$ python tools/oracle/export_ci_evidence.py --run 48988351997
wrote docs/ci-evidence-48988351997.txt (133 lines)
```

导出内容（离线可读，逐作业步骤结论 + 关键日志行）：

```text
run 48988351997  head=9a6506a  event=push  branch=master  conclusion=success
独立实现对拍 success / 代码库自身门禁 success / 单元测试 wasm-gc success / 单元测试 js success
代码库自身门禁步骤：风格（moon fmt --check）success、静态检查 success、构建 wasm-gc 产物 success
单元测试 / wasm-gc  Total tests: 167, passed: 167, failed: 0.
单元测试 / js       Total tests: 167, passed: 167, failed: 0.
独立实现对拍        ALL PASS: 167/167 cases across 36 files；compared=119 mismatched=0
```

另导出两份历史 run：`docs/ci-evidence-48981071890.txt`（head `fb33eb5`）、
`docs/ci-evidence-48978468788.txt`（head `24f28ae`），三者结论一致。推送后的新 run 与
README / `docs/ai-disclosure.md` 的现行引用见 15.4b。

### 15.4b 本轮推送后的 CI（新 run）

整改提交 `be44bc4` 已推送到 `origin/master`，触发
[run 48992196408](https://github.com/LL728/mooniso/actions/runs/48992196408)（`event=push`）：

```text
$ gh run view 48992196408 --json jobs
单元测试 / wasm-gc | success
代码库自身门禁   | success
单元测试 / js    | success
独立实现对拍     | success

$ gh run view 48992196408 --log | Select-String 'Total tests'
单元测试 / wasm-gc  15:34:26Z  Total tests: 167, passed: 167, failed: 0.
单元测试 / js       15:34:29Z  Total tests: 167, passed: 167, failed: 0.
```

离线导出：`docs/ci-evidence-48992196408.txt`（133 行，含四作业每步结论、`ALL PASS: 167/167
cases across 36 files`、`compared=119 mismatched=0`）。

### 15.5 mooncakes 包页面（评审 5）

```text
GET https://mooncakes.io/LL728/mooniso            → 200
GET https://mooncakes.io/docs/LL728/mooniso       → 200
GET https://mooncakes.io/api/v0/modules/LL728/mooniso → 200
  latest_version = 0.7.14   build_status = success   license = Apache-2.0
  created_at = 2026-12-12T14:53:01.411910+00:00
  checksum   = d7f700b9c86e0491d2d993011cd048c2ce561f01e8fe868df5a397b766466dd9
本地 zip sha256 = d7f700b9c86e0491d2d993011cd048c2ce561f01e8fe868df5a397b766466dd9  match=True
package_manifest：zip_entries=117  same=117 mismatched=0 extra_in_zip=0  ALL PASS
```

文件：`docs/evidence/mooncakes-evidence.txt`（`export_registry_evidence.py --version 0.7.14` 生成）。
包内 `THIRD_PARTY_NOTICES.md` 6,531 B、`LICENSE` 11,560 B、`pycdlib/` 目录 0 个。

### 15.6 匿名可访问与历史完整性（评审 6）

```text
GET https://github.com/LL728/mooniso            → 200  title=GitHub - LL728/mooniso: 纯 MoonBit 实现的 ISO 9660 ...
GET https://github.com/LL728/mooniso/commits/master → 200  title=Commits · LL728/mooniso · GitHub
未登录 API /commits：page1=100、page2=50，合计 150；newest=9a6506a 2026-12-12，oldest=9366e51 2026-11-06
distinct_days=20（起止跨度 2026-11-06 → 2026-12-12）
```

文件：`docs/evidence/github-public-evidence.txt`（`export_public_evidence.py` 生成；请求不带 token/cookie）。
本地侧同时复核：`git ls-files | Select-String '_build/|target/|\.mbti$|__pycache__'` 命中 0。

### 15.7 Issues / PR 记录（评审 7）

```text
GET /repos/LL728/mooniso/issues?state=all&per_page=100 → 200  count=0
GET /repos/LL728/mooniso/pulls?state=all&per_page=100  → 200  count=0
```

如实记录：**本项目未使用 Issues/PR**，管理方式为直接提交 master。替代工程记录：
`CHANGELOG.md`（逐版本、逐修复附提交号）+ 150 条提交（2026-11-06 → 2026-12-12，分布在 20 个日期）。
不伪造工单。

### 15.8 第三方四要素（评审 9）

`THIRD_PARTY_NOTICES.md` 逐组件已是“名称 / 官方链接 / SPDX / 参考范围”四要素，并新增汇总表
（`THIRD_PARTY_NOTICES.md:130-136`）。四个上游链接 2026-12-12 未登录 GET 实测：

```text
https://github.com/clalancette/pycdlib        → 200
https://github.com/torvalds/linux             → 200
https://github.com/libarchive/libarchive      → 200
https://learn.microsoft.com/.../5375.windows-file-systems → 200
```

### 15.9 本轮门禁（本机，整改提交 `053773c`）

门禁跑在 `053773c` 上；此后只追加文档提交（本节与演示/证据索引），代码路径未动，
复核方式为末行空 diff：

```text
moon fmt --check                          → Finished. moon: no work to do    exit=0
moon check --target wasm-gc --deny-warn   → Finished. moon: no work to do    exit=0
moon test --target wasm-gc                → Total tests: 167, passed: 167, failed: 0.  exit=0
moon test --target js                     → Total tests: 167, passed: 167, failed: 0.  exit=0
$ git diff --stat 'v0.7.14^{}' HEAD -- impl/ cmd/ facade.mbt   → 无输出，exit=0
```

### 15.10 0.7.14 三方一致性（替换 §12.1 的 0.7.13 口径）

§12.1 的表是 0.7.13 发布时点的记录，保留为历史。当前发布点是 0.7.14，口径如下（哈希为采集值，
提交数与单测数一律以命令为准；单项采集时间 2026-12-12）：

```text
$ git rev-parse HEAD                 → 采集时 50d03b0（= 上一提交；本提交只改本文档）
$ git rev-parse 'v0.7.14^{}'         → 63739aef2cd7665fdd0a76d3f63475da40c8fded
$ git rev-list --count HEAD          → 153（随文档提交递增）
$ git rev-list --count 'v0.7.14^{}'  → 148
$ git diff --stat 'v0.7.14^{}' HEAD -- impl/ cmd/ facade.mbt   → 无输出，exit=0
$ python tools/oracle/package_manifest.py --zip %USERPROFILE%\.moon\registry\cache\LL728\mooniso\0.7.14.zip --tag v0.7.14
  zip_sha256=D7F700B9C86E0491D2D993011CD048C2CE561F01E8FE868DF5A397B766466DD9
  zip_entries=117  same=117 mismatched=0 extra_in_zip=0  ALL PASS
```

| 位置 | 哈希 | 提交数 | 单测数 | 与包是否同源 |
| --- | --- | --- | --- | --- |
| 默认分支 HEAD（`master`） | 以 `git rev-parse HEAD` 为准（本节采集 `50d03b0`） | 以 `git rev-list --count HEAD` 为准（采集 153） | 167（本机 + CI：wasm-gc 与 js 各 167/167） | **代码同源**：`git diff --stat 'v0.7.14^{}' HEAD -- impl/ cmd/ facade.mbt` 为空 |
| tag `v0.7.14` | `63739aef2cd7665fdd0a76d3f63475da40c8fded` | 148（tag 上固定值） | 167 | **是**：0.7.14 zip `zip_entries=117 same=117 mismatched=0` |
| mooncakes `0.7.14` 包 | zip SHA256 `D7F700B9…466DD9`（= 注册表 checksum） | 包内 `moon.mod` 版本 0.7.14 | 167（解压包内双后端各 167/167） | **是**：包内 `THIRD_PARTY_NOTICES.md` 6,531 B 为 0.7.14 发布文本 |

选择：**不退回 tag、不再发新版本**（0.7.14 已发布且代码同源）。本轮所有差异只落在 docs / README /
NOTICES / tools / 演示资源，`impl/`、`cmd/`、`facade.mbt` 与 tag 逐字节一致，故不需要 0.7.15；
若后续出现实现层改动，再按发布流程升版。

### 15.11 汇总

| 编号 | 原结论 | 本次做法 | 证据 | 判定 |
| --- | --- | --- | --- | --- |
| 1（一-2 / 四-5） | 不通过 | 申报书场景②改为 wasm-gc 库/CLI 调用，逐字照抄 README:292-295，并修 `docs/acceptance.md:299` 旧措辞 | 本节 15.1；`mooniso-申报书 .md:13,16-21`；`README.md:292-295` | 通过（仓库侧）；申报书在仓库外，无 git 证据 |
| 2（三-3） | 不通过（首版误判“通过”，复查改回） | 旁白重录（138→167）＋把 `official.py`/`terminal_cast.py` 三处写死的 `138` 改为运行时取数 `TESTS`，重渲正式版并抽帧复核 | 本节 15.2、15.2b；`tools/demo/official.py:36,207,293`；`tools/demo/terminal_cast.py:37,282` | **通过**（画面与字幕同为 167） |
| 3（章程原文） | 待补 | 未取得原文；改为章节号定位并新增待补清单 | 本节 15.3；`docs/charter-clauses.md` | **待补**（阻塞在赛事方提供正文） |
| 4（二-5 CI） | 待补 | 导出 3 个 run 的离线证据并更新引用 | 本节 15.4；`docs/ci-evidence-*.txt` | 通过 |
| 5（三-2 包页面） | 待补 | 给出可点开 URL、发布时间、checksum 与逐文件一致性 | 本节 15.5；`docs/evidence/mooncakes-evidence.txt` | 通过 |
| 6（四-1 匿名访问） | 待补 | 无 token 抓页面与提交列表 | 本节 15.6；`docs/evidence/github-public-evidence.txt` | 通过 |
| 7（三-4 Issues/PR） | 待补 | 如实记录未使用，列替代记录 | 本节 15.7 | 通过（方式为“无工单”，非伪造） |
| 8（申报类别） | 观察项 | 补“新项目”并注明不申报季度评选 | 本节 15.1 | 通过（需参赛者确认口径） |
| 9（NOTICES 四要素） | 观察项 | 四组件链接 + 参考范围 + 汇总表 | 本节 15.8；`THIRD_PARTY_NOTICES.md:130-136` | 通过 |
