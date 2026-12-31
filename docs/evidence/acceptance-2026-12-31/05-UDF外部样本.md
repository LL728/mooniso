# 真实 / 外部 UDF 1.02 样本验证（2026-12-31，时间盒 60 分钟）

> **后续更新（2026-12-31 23:xx）**：根因已确认并修复。`ICB Flags=0x0003` 的低 3 位表示“数据直接嵌入分配描述符区”（不是 long_ad，也不是扩展分配描述符），原实现只判断 `flags & 1` 导致空卷报 `E119-TRUNCATED`。修复后同一 16 MiB 卷在 wasm-gc/js 下 `udf-ls /` 均 exit 0；`udf-cat` 缺文件报 `PATH-NOT-FOUND`。带文件外部样本的内容对拍仍未完成。**以下第 1–7 节为修复前首轮记录，保留原样作为发现问题的时间线；最终结论以 `09-UDF嵌入数据修复.md` 为准。**

## 一句话结论

**未取得可用于内容对拍的外部样本，已如实记为「待验证」（unverified）。** 同时发现一个必须记录的事实：用 udftools 2.3 的 `mkudffs` 生成的外部 UDF 1.02 单分区映像，`udf-ls` / `udf-cat` 在 wasm-gc 与 js 两个后端都报 `E119-TRUNCATED`（exit=1）。本轮**未改实现、未放宽任何断言、未把它写成通过**。

## 1. 想做什么

找一份**不由本仓库生成、可独立校验**的 UDF 1.02 单分区只读映像，在 `wasm-gc` 与 `js` 下跑 `udf-ls`、`udf-cat`、`verify` 与按区间读取，再把目录、内容、SHA256 与 `pycdlib` 或 7-Zip 的读法对比。

## 2. 实际走到哪一步

| 尝试 | 结果 |
|---|---|
| Windows 本机 7-Zip / mkisofs / genisoimage / oscdimg / isoinfo / udfclient | 均未安装 |
| `wsl` | 未安装任何发行版 |
| 云主机（Linux 容器）挂载填充样本 | 容器内**无 `/dev/loop`**（`losetup: cannot find an unused loop device`），`mount -o loop` 报 `Operation not permitted` |
| `mkudffs`（udftools 2.3-2，取自 deb.debian.org，解包后直接运行以绕开 `libreadline8t64` 依赖） | **成功**造出纯 UDF 1.02 空卷（见 §3） |
| 往该卷里填文件 | `wrudf` 报 `No UDF VRS` + `Partition with overwritable accesstype is not supported`；无 loop 设备也无法 `mount` 后拷贝 |
| 改用 genisoimage 造 UDF 样本 | Debian bookworm 版 `genisoimage 1.1.11-5` 需 `GLIBC_2.38`，容器为 2.35，无法运行；`archive.ubuntu.com` 返回 503 |
| `pycdlib` 打开该纯 UDF 映像 | 打不开（pycdlib 要求至少一个 ISO 9660 PVD） |

原始日志：`05-udf-sample-vm-log.txt`（云主机侧，含 sudo/loop/mount 失败、`dpkg-deb -I`、`wrudf` 报错、`udfinfo` 全量输出、`sha256sum`、VRS 三标识、genisoimage 的 glibc 报错）。

## 3. 拿到的样本（空卷，无法对拍内容）

```
生成命令（udftools 2.3 / mkudffs 2.3）：
  mkudffs --media-type=hd --blocksize=2048 --udfrev=0x0102 --lvid=MOONISO_EXTERNAL udf102.img 8192

映像：16,777,216 字节（8192 块 × 2048）
SHA256：5559f279ae1b225c589a2e7fccab3d1bf12f33f503173ad39af90bbe1cdc17b3
```

独立于本仓库的元数据判据（`udfinfo`，与 `mkudffs` 同属 udftools，但**不依赖**本仓库实现）：

```
label=MOONISO_EXTERNAL  udfrev=1.02  udfwriterev=1.02  integrity=closed
blocksize=2048  blocks=8192  usedblocks=3  freeblocks=7669
numfiles=0  numdirs=1  accesstype=overwritable
start=16, blocks=3, type=VRS
start=96, blocks=16, type=MVDS
start=256, blocks=1, type=ANCHOR
start=257, blocks=7672, type=PSPACE
start=7935/8191, blocks=1, type=ANCHOR
VRS 标识：BEA01 NSR02 TEA01
```

是**单分区**（只有 PSPACE，无元数据 / 虚拟 / Sparable 分区）、**UDF 1.02**、**只读用于验证**，形态符合目标；但 `numfiles=0` 表示卷是空的，**没有任何文件内容可做 SHA256 对拍**，`pycdlib` 又因缺少 PVD 无法作为第二判据。因此「与 pycdlib / 7-Zip 对比目录、内容、SHA256」这一项目标**客观未完成**，不是通过。

## 4. 本仓库读取这个样本的实测输出

映像经上传复核 SHA256 一致（`5559f279…17b3`，16,777,216 B）后在 Windows 本机跑，原文见 `05-udf-reader-run.txt`：

```
$ moon run --target wasm-gc cmd/main -- udf-ls udf102.img /
ERROR	truncated image	[E119-TRUNCATED]
exit=1
$ moon run --target js cmd/main -- udf-ls udf102.img /
ERROR	truncated image	[E119-TRUNCATED]
exit=1
$ moon run --target wasm-gc|js cmd/main -- udf-cat udf102.img /hello.txt
ERROR	truncated image	[E119-TRUNCATED]
exit=1
$ moon run --target wasm-gc|js cmd/main -- verify udf102.img
ERROR	not an ISO 9660 image (missing CD001)	[E119-SIGNATURE]
exit=1
$ 对照组：moon run --target wasm-gc cmd/main -- udf-ls tools/corpus/udf.iso /
Docs	dir	140
hello.txt	file	10
exit=0
```

`verify` 报缺 `CD001` 是**预期行为**（纯 UDF 卷没有 ISO 9660 PVD，`verify` 是 ISO 9660 侧的体检），不计为缺陷；`udf-ls` / `udf-cat` 的 `E119-TRUNCATED` 才是需要解释的失败。

## 5. 已定位到的现象（未定论，本轮未修）

用独立 Python 字节探针直读该映像：

```
根目录 ICB 位于块 259：tag id=261、FileType=4（Directory）、ICB Flags=0x0003
l_ea=0、l_ad=40（分配描述符区 40 字节）、InformationLength=40
```

本仓库按 ICB Flags 的 bit0=1 视作 long_ad（16 字节步长）解析这 40 字节分配描述符区，尾部剩 8 字节不足一个描述符，于是判定截断并报 `E119-TRUNCATED`。

**推测（未验证）**：`mkudffs` 在这个目录 ICB 上同时置了 bit0 与 bit1（bit1 语义是「扩展分配描述符放在单独块里」），此时 `l_ad` 描述的并非纯 long_ad 序列；本仓库没有按 ECMA-167 3/9.1 处理该组合，导致步长不匹配。**这只是推测**，没有在时间盒内读到规范原文逐条确认，也没有构造最小失败用例做二分验证。

## 6. 对验收口径的影响（必须承认的部分）

- `README.md` 第 26/34/36 行声明的读取范围包含「UDF 1.02 单分区只读」，第三方判据是「pycdlib 的 UDF 视角」。本轮的样本说明：**(a) 现有 UDF 判据只有 ISO+UDF 混合映像（`tools/corpus/udf.iso`），没有纯 UDF 卷；(b) 对 udftools 生成的纯 UDF 1.02 卷，真实读取是失败的。** 这是声明与实测之间的差距，写在证据里而不是掩盖。
- 本轮不改实现的原因：修改 UDF File Entry 的分配描述符解析属于功能改动，需要先有规范依据、最小失败用例与双后端回归，60 分钟时间盒内做不完；临近快照做半成品改动风险高于收益。
- 后续（验收后）建议动作：①以 `mkudffs` 这个 16 MiB 映像为固定最小失败用例（重建命令与 SHA256 已在 §3）；②按 ECMA-167 3/9.1 核对 ICB Flags bit0/bit1 的组合语义与 `l_ad` 步长；③补一条「纯 UDF 1.02 卷（无 PVD）」的端到端用例，读失败与读成功都要有断言；④若最终确认不支持纯 UDF 卷，应把 README 的措辞从「UDF 1.02 单分区只读」收窄到「ISO 9660 + UDF 混合映像的 UDF 视角」——**此项属于声明变更，须由本人决定并在验收后连同申报书一起处理，本轮不动。**

## 7. 证据清单

| 文件 | 内容 |
|---|---|
| `05-udf-sample-vm-log.txt` | 云主机侧原始日志：loop/mount 失败、udftools 2.3-2 元数据、`wrudf` 报错、`udfinfo` 全量、`sha256sum`、VRS 标识、genisoimage glibc 报错 |
| `05-udf-reader-run.txt` | Windows 侧原始输出：映像 SHA256/大小、`udf-ls`/`udf-cat`/`verify` 双后端结果与退出码、混合映像对照组 |
| 本文 | 结论、根因推测、对声明口径的影响、后续动作 |

映像本体（16 MiB）不入库；按 §3 的命令 + SHA256 可原地重建并逐字节校验。
