# 第三方组件说明

本仓库与 mooncakes 发布包（`LL728/mooniso`）均为 Apache-2.0 许可。

- **0.7.12 及以后**：zip 内同时含 `LICENSE`（11,560 B）与本文；`tools/` 目录随包，
  内容为本仓库的测试/演示脚本、自建映像与期望输出，不含下列任何第三方源码或二进制。
  包内条目数随版本增长，不在此写死；核验用 `unzip -l`。
- **0.7.11 发布包**（2026-12-09）：zip 内同样同时含 `LICENSE` 与本文（实测 109 个条目，
  `LICENSE` 11,560 B，本文 1,988 B），但本文当时仍写作「0.7.10 包内只有 LICENSE」，
  该描述过期。0.7.12 已修正文字，法律归属自 0.7.11 起即已满足。
- **0.7.10 及更早的包**：zip 内只有 `LICENSE`，没有本文；这是 0.7.10 的许可归属缺口，
  0.7.11 起已随包进入。

仓库与发布包均不包含、不链接、不复制下列组件的源码或二进制，也不随包分发。
下列组件只在开发/测试期作为对照判据。

## pycdlib

- 许可证：LGPL-2.1
- 用途：测试期 oracle。`tools/fixtures/pycdlib_corpus.py`、`tools/fixtures/udf_corpus.py`
  用它生成对拍映像与清单；`tools/oracle/pycdlib_read.py`、`pycdlib_write.py` 用它读回本库
  生成的映像。CI 通过 `python3 -m pip install pycdlib` 临时安装到 runner 的
  Python site-packages，不写入仓库、不写入发布 zip。
- 分发状态：不随包分发；不链接进 MoonBit 产物；不修改其源码。

## Linux kernel isofs

- 许可证：GPL-2.0（Linux 内核整体许可）
- 用途：仅在 GitHub Actions 的 Ubuntu runner 上 `sudo mount -t iso9660` 挂载
  `tools/corpus/minimal.iso` 与写入侧生成物，做第三判据；见 `.github/workflows/ci.yml`
  的「内核挂载 —— 读取侧 / 写入侧 / 单目录 300 文件」三步。
- 分发状态：不随包分发；不复制内核源码；本机 Windows 无 WSL，未在本地执行。

## libarchive

- 许可证：BSD-2-Clause
- 用途：开发期手工观察（`bsdtar` 读取生成的映像），未纳入自动化对拍，CI 不安装、不调用。
- 分发状态：不随包分发；不链接；不修改其源码。

## Windows CDFS

- 许可证：微软 Windows 内置驱动，专有
- 用途：开发期在 Windows 上手工挂载/浏览映像作观察，未纳入自动化对拍。
- 分发状态：不随包分发；不复制其二进制或源码。

## 发布包内容与 `tools/` 目录

0.7.11 的 109 个条目包括 `tools/`：`fixtures/`（构造自建映像的 Python 脚本）、
`oracle/`（对拍与真实 ISO 校验脚本）、`corpus/`（本仓库按规范构造的小型 ISO）、
`expected/`（对拍期望输出）、`demo/`（演示脚本）。这些文件全部为本仓库原创或由本仓库
脚本生成；`pycdlib` 只由 `tools/oracle/*.py` 在运行时 `import`，发布 zip 不含该包。

若后续引入任何运行时依赖或随包分发的第三方代码，必须在此文件更新许可与分发状态后
再发布。
