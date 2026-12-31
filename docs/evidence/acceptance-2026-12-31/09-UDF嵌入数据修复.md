# 外部 UDF 1.02 空卷嵌入式数据修复结论（2026-12-31 补充）

> 本文是 `05-UDF外部样本.md` 的后续更新：05 记录的是修复前的失败现象与当时未定论的推测，本文记录根因确认、修复与修复后复测。**未修改申报书或 README 中原有历史数字口径；仅按实际新增回归把当前单测数从 167 更新为 168。**

## 1. 根因（已确认）

`mkudffs` 生成的 16 MiB 纯 UDF 1.02 单分区空卷（SHA256 `5559f279ae1b225c589a2e7fccab3d1bf12f33f503173ad39af90bbe1cdc17b3`）根目录 File Entry：

```text
tag id=261  FileType=4  ICB Flags=0x0003  InformationLength=40  l_ad=40
```

ECMA-167 4/14.6.8 规定 `ICB Flags` 低 3 位是分配描述符类型：`000` short_ad、`001` long_ad、`010` extended_ad、`011` 数据直接嵌在分配描述符区（参考实现定义也见 VirtualBox UDF 头文件 `UDF_ICB_FLAGS_AD_TYPE_EMBEDDED = 0x0003`）。该卷的 40 字节不是两个 long_ad，而是直接嵌入的目录 FID 数据。

修复前 `impl/e167_udf.mbt` 只做了 `(flags & 1) != 0` 判断，把 `0x0003` 误当 long_ad 解析，从 FID 字节读出越界 extent，最终在读取数据时抛出 `E119-TRUNCATED`。因此 05 文中“bit1 表示扩展分配描述符放在独立块”的推测不成立，真正原因是未处理嵌入式分配描述符类型。

## 2. 修复内容

- `impl/e167_udf.mbt`：`UdfNode` 增加 `embedded : Bytes?`；`read_entry` 按 `flags & 0x7` 分类分配描述符类型，`0` 为 short_ad、`1` 为 long_ad、`3` 为嵌入式数据（从 `176 + l_ea` 取 `InformationLength` 字节并校验不超过 `l_ad`），`2` expanded/ext_ad 明确报 `UnsupportedLayout("udf-extended-ad")`；`node_data` 与 `read_range` 直接处理嵌入式字节，不再伪造 extent。
- `impl/e167_udf_wbtest.mbt`：新增 `udf reads embedded directory and embedded file data`，同时覆盖嵌入式根目录 FID、嵌入式文件整读和区间读取。
- 既有 short_ad、long_ad、分配扩展延续（tag 258）路径与解析错误检查保持原行为。

## 3. 修复后验证（原始输出见同目录日志）

| 验证项 | 结果 |
|---|---|
| `moon fmt --check` / `moon check --target wasm-gc --deny-warn` / `moon build --target wasm-gc` | 均 exit 0 |
| `moon test --target wasm-gc` / `--target js` | 各 `Total tests: 168, passed: 168, failed: 0.`，exit 0 |
| 新增用例 `-f '*embedded directory*'` 双后端 | 各 1/1 通过，exit 0 |
| `udf-ls D:\Temp\mooniso-udf\udf102.img /`（wasm-gc 与 js） | 均 exit 0，空根目录正常列出（不再报 `E119-TRUNCATED`） |
| `udf-cat D:\Temp\mooniso-udf\udf102.img /hello.txt`（wasm-gc 与 js） | 均报 `[PATH-NOT-FOUND]`、exit 1；这是空卷里没有该文件，不是截断 |
| `tools/oracle/test_inventory.py --target wasm-gc` | `declared_total=168`、`ALL PASS: 168/168 cases across 36 files` |
| `pycdlib_read` / `content_hash` / `pycdlib_write` / `udf_bounds`（wasm-gc 与 js） | 全部 exit 0，结果 `ALL PASS`、`mismatches=0` |
| `examples/roundtrip`（js）与 `examples/readme_demo`（wasm-gc） | 均 exit 0，输出与修复前一致 |

日志：`09-udf-fix-verify.txt`（样本校验、双后端全测、空卷操作）、`09-embed-fix-rerun.txt`（清单对账与八个 oracle 脚本）。

## 4. 仍须如实保留的边界

- 该外部样本是**空卷**，修复后仍没有带文件的纯 UDF 1.02 外部样本用于目录内容与文件内容的第三方逐字节对拍，因此“带文件内容对拍”仍为**待验证**，不能说成已完成。
- 纯 UDF 卷的 `verify` 仍会报缺 `CD001`，这是 ISO 9660 侧检查的预期行为，不作为失败。
- 未做真机/虚拟机实际引导，也未用第三方写入器（mkisofs 类）生成对照映像；这些不在已确认通过的范围内。
- 已发布 `0.7.14` 包内仍是修复前代码与 167 条测试；当前仓库是同一 `0.7.14` 代码加本次嵌入数据修复与 168 条测试，未改申报书。
