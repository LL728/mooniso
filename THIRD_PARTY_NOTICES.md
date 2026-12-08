# 第三方组件说明

本仓库与 mooncakes 发布包（`LL728/mooniso`）均为 Apache-2.0 许可。当前已发布的 0.7.10
包内只有 `LICENSE`，没有本文（本文为仓库侧新增，下次发布时随包进入）；仓库与发布包均
不包含、不链接、不复制下列组件的源码或二进制，也不随包分发。下列组件只在开发/测试期
作为对照判据。

## pycdlib

- 许可证：LGPL-2.1
- 用途：测试期 oracle。`tools/fixtures/pycdlib_corpus.py`、`tools/fixtures/udf_corpus.py`
  用它生成对拍映像与清单；`tools/oracle/pycdlib_read.py`、`pycdlib_write.py` 用它读回本库
  生成的映像。CI 通过 `python3 -m pip install pycdlib` 临时安装。
- 分发状态：不随包分发；不链接进 MoonBit 产物；不修改其源码。

## Linux kernel isofs

- 许可证：GPL-2.0（Linux 内核整体许可）
- 用途：仅在 GitHub Actions 的 Ubuntu runner 上 `sudo mount -t iso9660` 挂载
  `tools/corpus/minimal.iso` 与写入侧生成物，做第三判据；见 `.github/workflows/ci.yml`
  的「内核挂载 —— 读取侧 / 写入侧」两步。
- 分发状态：不随包分发；不复制内核源码；本机 Windows 无 WSL，未在本地执行。

## libarchive

- 许可证：BSD-2-Clause
- 用途：开发期手工观察（`bsdtar` 读取生成的映像），未纳入自动化对拍，CI 不安装、不调用。
- 分发状态：不随包分发；不链接；不修改其源码。

## Windows CDFS

- 许可证：微软 Windows 内置驱动，专有
- 用途：开发期在 Windows 上手工挂载/浏览映像作观察，未纳入自动化对拍。
- 分发状态：不随包分发；不复制其二进制或源码。

## 说明

以上组件均未出现在发布 zip 的 104 个条目中；发布包只含本仓库源码、文档、示例与
`LICENSE`。若后续引入任何运行时依赖或随包分发的第三方代码，必须在此文件更新许可与
分发状态后再发布。
