# mooniso 项目申报书

> 版本：v1.1（2026-12-15 定稿，替代 2026-12-05 的 v1.0）　数据采集：2026-12-15，命令见文末
> 2026-12-25 数据复核：仅更新 CI run 链接与行数口径说明，结论与场景口径不变（实现代码自 2026-12-12 `649e799` 起未改动）
> 仓库内副本：`docs/proposal.md`（SHA256 记录在 `docs/acceptance-2026-12-12.md` §16.2）

## 基本信息

**项目名称**：mooniso・纯 MoonBit 的 ISO 9660 光盘映像读写库　**参赛者**：LL728（GitHub 账号；姓名与联系方式按赛事平台表单提交，仓库副本不含个人身份信息）
**仓库**：https://github.com/LL728/mooniso（累计提交以 `git rev-list --count HEAD` 为准，不写固定总数，避免随文档提交过期）　**已发布**：`LL728/mooniso@0.7.14`，Apache-2.0，tag `v0.7.14` = `63739ae`
**方向**：MoonBit 光盘映像 / 文件系统基础库　**类型**：原创（依 ECMA-119、ECMA-167、El Torito 从零实现）　**通用性**：零 C 依赖、无 FFI（仅 moonbitlang/x）；wasm-gc / js 双后端实测
**申报类别**：**新项目**（仓库首次提交 2026-11-06，此前无同类发布）；**不申报**"季度优秀社区项目评选"。若赛事方对该评选另有独立报名通道，以赛事方口径为准。
**简介**：纯 MoonBit 实现 ISO 9660 映像读写，无 C 库、不需 root 即可读写光盘。

## 生态位、场景与核心功能

iso 映像是软件分发的载体，但 MoonBit 读光盘只能走 FFI：wasm-gc 不成立、CI 要 root。11-20 复跑：索引与 `moon search iso9660`、`udf` 均无同类。本项目补齐：读覆盖卷描述符链、目录树、多段文件、Joliet、Rock Ridge、El Torito、UDF 1.02；写产出 level 1/2/3 + Joliet + RR 1.09/1.12 映像与 BIOS+UEFI 双启动。

场景：① CI 自检；② **wasm-gc 目标下的库/CLI 调用（moonrun 执行 `main.wasm`），不含浏览器 DOM 内运行**；③ 发布物制作；④ 归档查验按需取单文件或字节。

**口径边界（与 README.md:302-305 逐字一致，原文照抄）**：

> 浏览器 DOM 内运行不在当前实现范围：`main.wasm` 的导入段 27 项中 25 项来自
> `__moonbit_fs_unstable`（`begin_create_string`、`get_file_content`、`read_file_to_bytes_new` 等），
> 是 moonrun 的私有文件系统宿主 ABI、不是 WASI；浏览器运行需先实现这套带 GC 对象协议的宿主函数。
> 口径：Web 场景指 wasm-gc 目标下的库/CLI 调用，不含浏览器 DOM 内运行；浏览器运行需先实现 moonrun 的私有文件系统宿主 ABI。

即：**浏览器内运行需先实现 moonrun 私有文件系统宿主 ABI，不在本期范围。**

**核心功能（已交付，验收以 0.7.14 为准）**：读：卷描述符到文件内容全路径（both-endian、多段合并、越界拒绝、L/M 路径表交叉校验）；写：目录树→映像全流程（启动目录、多启动 section、boot info table）；CLI 十子命令。

**标准符合目标（UDF 1.02）**：完整读取 UDF 1.02 单分区只读映像（ECMA-167 第 2 版）：Anchor、卷描述符序列、File Set、File Entry（261）、间接条目（259）、终止条目（260）、分配扩展（258）、FID（257）、short/long AD、64 位文件长度。元数据/虚拟/Sparable 分区与扩展文件条目（266）属 2.00+/2.50+，检测到即拒绝。

**大映像输入与 64 位寻址**：输入侧 `ImageSource`（64 位 `total` + `read_at`）按块取 anchor/VDS/FSD/ICB，整张映像不入内存；输出侧 `file_size` 返 `Int64`、`read_range` 只取区间、`read_file` 超 2 GiB−1 抛 `PayloadTooLarge`。案例：16 GiB 映像内 6 GiB 文件，`file_size`=6,442,450,944，1 GiB 偏移取 64 字节，宿主只读 41,046 字节（`host_bytes=41046`）。**不做**：zisofs、FFI、HFS、UDF 写入与 2.50+。

## 实现路径与交付

**路径**：① FFI 挂 7-Zip/libarchive；② 移植 libcdio/pycdlib；③ 依规范原创、第三方只作 oracle——选 ③。已修规范级坑：PVD 偏移 7 须跳过；El Torito 校验和计入 0x55AA；RR PX 1.09 下 36 字节；Joliet 路径表须 UCS-2 名字。

**交付（当前基线 0.7.14）**：

- 发布点 `v0.7.14`（提交 `63739ae`）为 **148 提交 / 167 单测**（`moon test --target wasm-gc` 与 `--target js` 各 `Total tests: 167, passed: 167, failed: 0.`）。
- 源码规模（2026-12-25 用 `tools/oracle/code_stats.py` 实测，**口径为非空行**）：库 **5,119 行**（`impl` 非测试 4,433 + `cmd/main` 665 + 根 `facade.mbt` 21），测试 **3,269 行**，分布于 **37** 个 `impl/*wbtest.mbt`。
  同一工具给出**含空行总行数**：库 5,322 行（impl 非测试 4,609 + `cmd/main` 691 + `facade.mbt` 22）、测试 3,483 行。两种口径都能复算，引用时必须写明是哪一种；v1.0 申报书里的「库 5,086 行 / 测试 2,912 行」是 **0.7.8 的含空行总行数**（对应非空行 4,887 / 2,733），不是错数，只是基准版本与口径都不同。
- 发布状态：`LL728/mooniso@0.7.14` 已发布，注册表 `build_status=success`；包内 117 条目与 tag `v0.7.14` 逐文件一致（`zip_entries=117 same=117 mismatched=0 extra_in_zip=0`）。
- 对拍：读侧对拍 pycdlib 6 目录 + 逐文件内容 SHA256（`compared=119 mismatched=0`），写侧 pycdlib 读回，内核挂载在 CI；附 1080p 演示视频与示例。本地四条 oracle 脚本已于 2026-12-25 在 js / wasm-gc 双后端实跑通过（`docs/evidence/local-oracle-2026-12-25.txt`）。
- CI：四作业（代码库自身门禁 / 单元测试 wasm-gc / 单元测试 js / 独立实现对拍）全绿的 run 见 `https://github.com/LL728/mooniso/actions/runs/51739621348`（head `7edd551`，2026-12-25，含内核挂载三条）；自 `649e799` 起只动文档、示例与演示，`git diff 649e799 HEAD -- impl cmd examples facade.mbt` 为空。上一绿色 run 为 51724474835（head `c45a074`）与 49516990487（head `021f5b4`）。离线转录见 `docs/ci-evidence-51739621348.txt`。
- 原创实现；规范依据 ECMA-119/167、El Torito、IEEE P1282；pycdlib 自动对拍，libarchive/CDFS 手工观察、内核 CI 挂载，只作 oracle、不随包分发（见 `THIRD_PARTY_NOTICES.md`）。
- **历史里程碑**：0.7.8（101 提交、138 单测）是核心功能首次完整交付点，仅作历史锚点，不是当前基线。

**数据来源命令（2026-12-15 实跑）**：

```text
git rev-parse 'v0.7.14^{}'                    → 63739aef2cd7665fdd0a76d3f63475da40c8fded
git rev-list --count 'v0.7.14^{}'             → 148
git rev-list --count HEAD                     → 以现场输出为准（2026-12-17 实测 159；基线 v0.7.14 锚点为 148）
moon test --target wasm-gc                    → Total tests: 167, passed: 167, failed: 0.
moon test --target js                         → Total tests: 167, passed: 167, failed: 0.
python tools/oracle/package_manifest.py --zip %USERPROFILE%\.moon\registry\cache\LL728\mooniso\0.7.14.zip --tag v0.7.14
                                              → zip_entries=117 same=117 mismatched=0 extra_in_zip=0 ALL PASS
python tools/oracle/code_stats.py --ref HEAD --ref v0.7.8
                                              → HEAD 库 5,322 总行 / 5,119 非空行；v0.7.8 库 5,086 总行 / 4,887 非空行
```
