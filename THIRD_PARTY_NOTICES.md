# 第三方组件说明与归属

mooniso 本体与 mooncakes 发布包（`LL728/mooniso`）均为 Apache-2.0 许可。本文是
Apache-2.0 第 4(d) 项要求的 NOTICE 等价文件：它记录测试期使用的第三方组件、各自
的许可证与版权行，并说明这些组件为什么没有进入仓库或发布包。

> **版本说明**：本文件是 0.7.13 发布后补充的逐组件归属版本。0.7.13 发布包（mooncakes
> `LL728/mooniso@0.7.13`）内为早期简版，包内代码与该 tag 逐文件一致，差异仅限随包文档，
> 已由 `tools/oracle/package_manifest.py` 核对（115 条目，mismatched=0）。核对结论见
> `docs/acceptance-2026-12-12.md` 的三方一致性表。

**NOTICE 等价声明行**

```text
mooniso
Copyright 2026 LL728
Licensed under the Apache License, Version 2.0.
This product includes software developed by third parties only as test-time oracles;
no third-party source code or binary is redistributed. See THIRD_PARTY_NOTICES.md.
```

## 分发状态总结

- 仓库与发布包均不包含、不链接、不复制下列组件的源码或二进制，也不随包分发。
- 下列组件只在开发/测试期作为对照判据；发布 zip 内只有本仓库自己的脚本、映像、
  期望输出与文档。
- 0.7.13 发布包实测 115 个条目；第三方名称命中 3 个，全部是本仓库自己的脚本名，
  不存在 `pycdlib/`、`libarchive/`、Linux 内核源码目录或 CDFS 二进制。

可复核命令：

```text
$ python tools/oracle/package_manifest.py \
    --zip %USERPROFILE%/.moon/registry/cache/LL728/mooniso/0.7.13.zip \
    --tag v0.7.13
zip_entries=115
zip_version = "0.7.13"
same=115 mismatched=0 extra_in_zip=0
expected_not_shipped=['.github/workflows/ci.yml', '.gitignore']
ALL PASS: zip 内容与 tag 逐文件一致
```

```text
$ python -c "import zipfile; z=zipfile.ZipFile('.../0.7.13.zip'); n=z.namelist(); \
  print('zip_entries=%d' % len(n)); \
  print('\n'.join(x for x in n if any(k in x.lower() for k in \
  ('pycdlib','libarchive','linux','kernel','cdfs')))); \
  print('pycdlib_package_entries=%d' % len([x for x in n if x.startswith('pycdlib/')]))"
zip_entries=115
tools/fixtures/pycdlib_corpus.py
tools/oracle/pycdlib_read.py
tools/oracle/pycdlib_write.py
pycdlib_package_entries=0
```

## pycdlib

- **项目名**：pycdlib（Pure Python ISO manipulation library）
- **官方链接**：https://github.com/clalancette/pycdlib
- **SPDX**：`LGPL-2.1-only`
- **完整许可证名**：GNU Lesser General Public License, version 2.1 only
- **版权行**：`Copyright (C) 2015-2022 Chris Lalancette <clalancette@gmail.com>`
  （取自 `pycdlib/pycdlib.py` 源文件头；上游 `COPYING` 为 LGPL-2.1 全文）
- **用途**：测试期 oracle。`tools/fixtures/pycdlib_corpus.py`、`tools/fixtures/udf_corpus.py`
  用它生成对拍映像与清单；`tools/oracle/pycdlib_read.py`、`pycdlib_write.py` 用它读回本库
  生成的映像。CI 通过 `python3 -m pip install pycdlib` 临时安装到 runner 的
  Python site-packages，不写入仓库、不写入发布 zip。
- **调用方式**：仅在 Python 解释器内 `import pycdlib`，由测试脚本以普通 Python 进程运行；
  没有把 pycdlib 编译、链接或打包进 MoonBit 产物，也没有复制其源码到本仓库。
- **LGPL 结论**：因为未链接、未复制、未随包分发 pycdlib，本仓库不触发 LGPL-2.1 的
  源码提供义务；CI 安装的 pycdlib 由 runner 的包管理器独立获取，许可证与源码由上游提供。
- **分发状态**：不随包分发；不链接进 MoonBit 产物；不修改其源码。

## Linux kernel isofs

- **项目名**：Linux kernel isofs（Linux 内核 ISO 9660 文件系统驱动）
- **官方链接**：https://github.com/torvalds/linux
- **SPDX**：`GPL-2.0-only WITH Linux-syscall-note`
- **完整许可证名**：GNU General Public License version 2 only，附 Linux syscall note
  （内核整体许可；各源文件头为准）
- **版权行**：`Copyright (C) Linus Torvalds and Linux kernel contributors`
  （内核 `COPYING` 未列单一版权行，贡献者版权见各源文件头）
- **用途**：仅在 GitHub Actions 的 Ubuntu runner 上 `sudo mount -t iso9660` 挂载
  `tools/corpus/minimal.iso` 与写入侧生成物，做第三判据；见 `.github/workflows/ci.yml`
  的「内核挂载 —— 读取侧 / 写入侧 / 单目录 300 文件」三步。
- **分发状态**：不随包分发；不复制内核源码或二进制；本机 Windows 无 WSL，未在本地执行。

## libarchive

- **项目名**：libarchive（`bsdtar` 所在的项目）
- **官方链接**：https://github.com/libarchive/libarchive
- **SPDX**：`BSD-2-Clause`
- **完整许可证名**：BSD 2-Clause "Simplified" License
- **版权行**：`The libarchive distribution as a whole is Copyright by Tim Kientzle`；
  源文件通用版权行为 `Copyright (c) 2003-2018 <author(s)>`（见上游 `COPYING`）
- **用途**：开发期手工观察（`bsdtar` 读取生成的映像），未纳入自动化对拍，CI 不安装、
  不调用。
- **分发状态**：不随包分发；不链接；不修改其源码。

## Windows CDFS

- **项目名**：Windows CDFS（Microsoft Windows 内置 ISO 9660 文件系统驱动）
- **官方链接**：https://learn.microsoft.com/en-us/archive/technet-wiki/5375.windows-file-systems
- **SPDX**：`LicenseRef-Microsoft-Proprietary`（专有许可，无 OSI SPDX 标识）
- **完整许可证名**：Microsoft Windows 专有许可/EULA；不是开源许可证
- **版权行**：`Copyright (c) Microsoft Corporation. All rights reserved.`
- **用途**：开发期在 Windows 上手工挂载/浏览映像作观察，未纳入自动化对拍。
- **分发状态**：不随包分发；不复制其二进制或源码。

## 发布包内容与 `tools/` 目录

0.7.13 的 115 个条目包括 `tools/`：`fixtures/`（构造自建映像的 Python 脚本）、
`oracle/`（对拍与真实 ISO 校验脚本）、`corpus/`（本仓库按规范构造的小型 ISO）、
`expected/`（对拍期望输出）、`demo/`（演示脚本）。这些文件全部为本仓库原创或由本仓库
脚本生成；`pycdlib` 只由 `tools/oracle/*.py` 在运行时 `import`，发布 zip 不含该包。
`tools/` 随包分发，但其许可证是仓库自身的 Apache-2.0，不是上述第三方许可证。

若后续引入任何运行时依赖或随包分发的第三方代码，必须在此文件更新许可、版权行与
分发状态后再发布。
