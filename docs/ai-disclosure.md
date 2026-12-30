# AI 生成内容声明

本文件说明 mooniso 在开发过程中哪些部分使用了 AI 辅助、如何验证，以及 AI 产出是否
经过人工复核。它不替代测试与 CI 证据；判断代码是否正确，以可复跑的命令和断言为准。

## 1. 使用范围

**代码（`impl/`、`cmd/`、`facade.mbt`）**：AI 参与了部分接口草稿、边界条件排查、
错误信息与注释的起草。所有进入仓库的实现都由维护者按 ECMA-119 / ECMA-167 / El Torito /
IEEE P1282 逐段核对，并通过单元测试、pycdlib 对拍与 CI 内核挂载验证；没有把 AI 生成的
代码当作规范依据。

**测试（`impl/*wbtest.mbt`）**：AI 参与了边界与负向用例的草稿，包括
`impl/acceptance_boundary_wbtest.mbt`、`impl/negative_wbtest.mbt`、
`impl/date_validate_wbtest.mbt`。断言的具体值（LBA、长度、错误变体、目录条目数）由维护者
对照实现与规范选定；AI 不负责判断“跑通即正确”。

**文档（`README.md`、`docs/`、`CHANGELOG.md`、本文件）**：AI 参与起草、整理和措辞；
命令、提交号、tag、CI run、文件行号由维护者在本地重跑后抄入。文档中的数字如与命令输出
冲突，以命令输出为准。

**演示素材（`docs/demo/`）**：旁白文本与渲染脚本有 AI 辅助；画面来自真实 CLI 输出，
不是 AI 生成的假终端。旁白由 `tools/demo/narrate.ps1` 调用 Windows `System.Speech`
合成，具体来源与授权见 `docs/demo/README.md`。

## 2. 如何验证

```text
$ moon test --target wasm-gc
Total tests: 167, passed: 167, failed: 0.
$ moon test --target js
Total tests: 167, passed: 167, failed: 0.
```

对拍与包内容：

```text
$ python tools/oracle/content_hash.py
ALL PASS (content SHA256)
$ python tools/oracle/package_manifest.py \
    --zip %USERPROFILE%/.moon/registry/cache/LL728/mooniso/0.7.14.zip \
    --tag v0.7.14
zip_sha256=D7F700B9C86E0491D2D993011CD048C2CE561F01E8FE868DF5A397B766466DD9
zip_entries=117
same=117 mismatched=0 extra_in_zip=0
ALL PASS: zip 内容与 tag 逐文件一致
```

（0.7.13 时的同一条命令为 `zip_entries=115 same=115 mismatched=0`，属历史值，不再作为当前口径。）

CI：本次整改提交 `be44bc4` 的绿色 run 为
https://github.com/LL728/mooniso/actions/runs/48992196408
（`event=push`、`headBranch=master`，代码库自身门禁 / 单元测试 wasm-gc / 单元测试 js /
独立实现对拍四个 job 全部 success；两个测试 job 各 `Total tests: 167, passed: 167`）。
拿不到 GitHub 时看离线导出 `docs/archive/ci-evidence-48992196408.txt`（同一 run 的作业步骤结论与
关键日志行，由 `tools/oracle/export_ci_evidence.py` 生成）。另三份历史 run 的导出为
`docs/archive/ci-evidence-48988351997.txt`（head `9a6506a`）、`docs/archive/ci-evidence-48981071890.txt`（head
`fb33eb5`）与 `docs/archive/ci-evidence-48978468788.txt`（head `24f28ae`），结论一致。

## 3. 是否含来源不明的第三方代码

**无。** 发布包 117 个条目中没有 `pycdlib/`、`libarchive/`、Linux 内核源码目录或 CDFS
二进制；第三方名称只出现在本仓库自己的脚本名里：

```text
$ python -c "import zipfile; z=zipfile.ZipFile('.../0.7.14.zip'); n=z.namelist(); \
  print('zip_entries=%d' % len(n)); \
  print('\n'.join(x for x in n if any(k in x.lower() for k in \
  ('pycdlib','libarchive','linux','kernel','cdfs')))); \
  print('pycdlib_package_entries=%d' % len([x for x in n if x.startswith('pycdlib/')]))"
zip_entries=117
tools/fixtures/pycdlib_corpus.py
tools/oracle/pycdlib_read.py
tools/oracle/pycdlib_write.py
pycdlib_package_entries=0
```

`tools/oracle/*.py` 只在测试期通过 Python 解释器 `import pycdlib`，不复制、不链接、
不随包分发；详细归属见 `THIRD_PARTY_NOTICES.md`。仓库没有 vendored 第三方源码目录。

## 4. 人工复核

- 所有 AI 辅助改动在提交前由维护者阅读 diff，并在本地重跑测试、格式检查与对拍脚本。
- 文档中的版本号、提交数、单测数、tag 哈希、CI URL 均按命令输出回填；未跑的项目写
  “未验证”，不写“已完成”。
- 发布包与 tag 的一致性由 `tools/oracle/package_manifest.py` 逐文件比对；不是靠 AI
  声明“同源”。
- 若后续发现 AI 产出与规范冲突，以规范、测试和可复现实验为准，并在 `CHANGELOG.md`
  记录行为变更。
