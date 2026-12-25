# 演示素材来源与授权

本目录保存 mooniso 的演示视频、封面、wasm-gc 运行记录与发布物示例。所有画面均来自
本仓库真实命令输出；没有使用第三方录屏素材、音乐、图标或 stock footage。

## 1. 录制日期与工具

- **当前入库版本**：2026-12-15 全量重渲（历史：初版 2026-11-07，2026-12-07 重录，2026-12-12 重录旁白，2026-12-14 重渲正式版）。
  - `mooniso-demo-official.mp4`：2026-12-14 重渲（提交 `6b1cf08`），画面与字幕的单测数均取自运行时
    `TESTS = _test_count()`（跑 `moon test --target wasm-gc` 取 `Total tests: N`，不写死）；
    1920×1080 / 30 fps / h264 + aac 单声道 / 时长 62.37s / 1,225,707 B。
    首版（`053773c`）只改了旁白与字幕，画面正文与结尾页仍是写死的 138，已由 `6b1cf08` 重渲修正。
  - `mooniso-demo.mp4`：2026-12-15 重渲（提交见 §5 `git log` 输出，与本文件同一提交）
    1600×900 / 30 fps / 时长 42.10s / 415,371 B；结尾页单测数由 `terminal_cast.py:37`
    的 `TESTS = _test_count()` 运行时取数，重渲后抽帧确认为 **167**（见 §2.1 与 §5）。
    上一版为 `2ee2133`（2026-12-07，画面写死 138），已作废并覆盖。
  - `poster.png`：随 `terminal_cast.py` 重渲同步生成（第一幕画面），内容未变（git 无差异）。
- **录制工具**：
  - `tools/demo/terminal_cast.py`：执行真实 CLI 命令，把捕获到的 stdout 渲染成
    1600×900 终端动画，再由 `ffmpeg` 编码为 MP4；不是录屏。
  - `tools/demo/official.py`：1920×1080 正式版，读取 `narration/manifest.json`，
    合成终端画面、字幕与旁白，再调用 `ffmpeg` 封装音轨。
  - `tools/demo/wasm_evidence.py`：运行 wasm-gc 产物，生成
    `wasm-gc-cli.txt` 与 `wasm-gc-cli.png`。
  - `tools/demo/narrate.ps1`：生成旁白 wav 与 `narration/manifest.json`。
- **本次重录用到的 ffmpeg**：本机 PATH 中没有 ffmpeg，改用 Python 包
  `imageio-ffmpeg` 附带的二进制 `ffmpeg-win-x86_64-v9.0.2.exe`，通过 `MOONISO_FFMPEG`
  环境变量传给 `official.py`（脚本 `_resolve_ffmpeg()` 优先读该变量）。命令：

```powershell
$env:MOONISO_FFMPEG = "<...>\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v9.0.2.exe"
pwsh -NoProfile -File tools/demo/narrate.ps1
python tools/demo/official.py
# wrote docs/demo/mooniso-demo-official.mp4 (1.16 MB)
```

## 2. 旁白怎么生成

`tools/demo/narrate.ps1` 使用 Windows `System.Speech.Synthesis.SpeechSynthesizer`
（不是 `System.Text`），选择系统语音 `Microsoft Huihui Desktop`，`Rate = -1`，逐句
输出 22050 Hz / 16 bit / 单声道 wav，并按 44,100 字节/秒计算时长写入
`narration/manifest.json`。wav 与中间帧不入库，仓库只保留成品视频与 manifest；
重录命令见上。

manifest 当前有 8 句旁白；第 8 句（index 7）为“一百六十七个测试，双后端全绿，读取侧与
写入侧都经过独立实现对拍。”，与本次重录时的实测值一致：

```text
$ moon test --target wasm-gc   → Total tests: 167, passed: 167, failed: 0.
$ moon test --target js        → Total tests: 167, passed: 167, failed: 0.
$ (Get-Content docs/demo/narration/manifest.json -Raw | ConvertFrom-Json)[7]
index=7  text=一百六十七个测试，双后端全绿，读取侧与写入侧都经过独立实现对拍。  duration=9.118
```

旁白从 0.7.8 时代的 138 更新到 167 的这次改动，落在 `tools/demo/narrate.ps1:17`（第 8 句
文本）与 `docs/demo/narration/manifest.json`（重生成）。

### 2.1 终端动画版（`mooniso-demo.mp4`）的单测数

该视频没有音轨，数字只出现在结尾"验证方式"页。取数方式是运行时调用 `moon test`，不写死；
重渲后按帧抽取复核：

```text
$ $env:MOONISO_FFMPEG="<...>\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v9.0.2.exe"
$ python tools/demo/terminal_cast.py
wrote ...\docs\demo\poster.png
wrote ...\docs\demo\mooniso-demo.mp4 (0.40 MB)
scenes: 10

$ ffmpeg -sseof -1.5 -i docs/demo/mooniso-demo.mp4 -frames:v 1 out/after-ending.png
（读图：结尾页第 1 行为 "167 个单元测试（wasm-gc / js 双后端）"）

$ ffmpeg -ss 36.6 -i docs/demo/mooniso-demo.mp4 -frames:v 1 out/after-mount-end.png
（读图：挂载幕输出 G:/Docs、G:/hello.txt、G:/Docs/说明.txt 等真实目录结果）
```

重渲前的同一帧为 "138 个单元测试"，两帧对照已写入 `docs/acceptance-2026-12-12.md` §16.3。

### 2.2 演示对应的 commit，以及"重建 ISO 不逐字节相同"的真因

**演示对应哪个代码**：最后一次改动实现代码的提交是 `649e799`（2026-12-12，
`fix(parse): SUSP 越界条目与非法日期改为显式报错`）。两个视频的重渲提交
`6b1cf08`（12-14）、`856cc77`（12-15）只动 `docs/` 与 `tools/demo/`，没有改 `impl` / `cmd`：

```text
$ git diff --name-status 649e799 HEAD -- impl cmd examples facade.mbt
（空）
```

所以录屏画面里的 `create` / `info` / `ls` / `cat` / `extract` / `udf-ls` / 挂载输出，
反映的就是当前 HEAD 的实现行为，不是早期版本留下的画面。

**时间戳不是变量**。写侧把 ISO 记录时间固定写 `2026-01-02 03:04:05 UTC`（见
`impl/write_e119.mbt:411-418` 的注释与 `seven_digit_date` 调用），不读系统时钟：

```text
$ moon run --target js cmd/main -- create %TEMP%\a.iso examples/release_demo/src --boot /boot.bin --efi /efi.img --rr 112 --level 2
$ moon run --target js cmd/main -- create %TEMP%\b.iso examples/release_demo/src --boot /boot.bin --efi /efi.img --rr 112 --level 2
a.iso 75,776 B  SHA256 163810DFD40B4EA5D4C70C2A6E6988C2656ABA4709701EE38E6E268C879EA57B
b.iso 75,776 B  SHA256 163810DFD40B4EA5D4C70C2A6E6988C2656ABA4709701EE38E6E268C879EA57B
```

**真正会让映像分叉的是输入字节，不是时间**。`examples/release_demo/src` 里的文本文件
在 Windows 上按 `core.autocrlf=true` 检出会变成 CRLF，长度发生变化
（`README.txt` 206→212 B、`Release-Notes-2026.txt` 73→74 B、`Docs/note.txt` 77→78 B），
`create` 原样把工作区字节写进映像，于是 `verify` 的 `bytes` 从 8548 变成 8556，
首个差异落在偏移 49,750（目录记录的文件大小字段）。仓库已加 `.gitattributes`
对 `examples/release_demo/src/**` 声明 `-text`，禁止换行转换，检出即为 LF：

```text
$ python -c "import pathlib;[print(p, len(pathlib.Path(p).read_bytes())) for p in ('examples/release_demo/src/README.txt','examples/release_demo/src/Release-Notes-2026.txt','examples/release_demo/src/Docs/note.txt')]"
examples/release_demo/src/README.txt 206
examples/release_demo/src/Release-Notes-2026.txt 73
examples/release_demo/src/Docs/note.txt 77
```

**入库产物为什么与旧版本差 5 个字节（不是时间戳）**。2026-12-07 生成入库 ISO 时的实现
（`4267d64`）把 El Torito 末尾 section header 写成 `0x90`，并在 section ID 区残留
`B9 AA 55 AA`；`c68a4c5`（2026-12-08）按规范改为"最后一个 section 用 `0x91`、不带校验项"。
两者差 5 个字节，全部落在第 36 扇区（偏移 73,792 与 73,820–73,823）：

```text
$ cmp -l <旧入库件> <当前重建件>     # 旧件 SHA256 A4849E57…D090DC
73793 220 221      # 0x90 → 0x91（section header id）
73821 271 000      # 旧件残留 B9 AA 55 AA
73822 252 000
73823 125 000
73824 252 000
```

布局、目录树、`verify` 计数（`directories=2 files=6 bytes=8548`）与新旧件完全一致，
只是启动目录这 5 个字节被修正。入库件已于 2026-12-25 用当前实现重新生成，
新 SHA256 为 `163810DFD40B4EA5D4C70C2A6E6988C2656ABA4709701EE38E6E268C879EA57B`
（见 `docs/usage-examples.md`）。

### 2.3 两处"真实挂载"证据的共同定位

- **Windows 原生挂载**（终端动画版第 8 幕，`mooniso-demo.mp4` 的 `32.77s–37.10s`，
  挂载结果行出现在 `36.6s` 之后）：

```text
$ ffmpeg -ss 36.6 -i docs/demo/mooniso-demo.mp4 -frames:v 1 out\mount.png
（画面：$ Mount-DiskImage out.iso → dir /s /b，输出 G:/Docs、G:/big.bin、G:/hello.txt、G:/Docs/说明.txt …）
```

  本轮按 `tools/demo/terminal_cast.py` 的同一脚本重跑一次采集（2026-12-25），挂载输出
  与画面一致（9 行）：

```text
G:/Docs
G:/big.bin
G:/boot.bin
G:/empty.bin
G:/hello.txt
G:/Docs/deep
G:/Docs/说明.txt
G:/Docs/note.md
G:/Docs/deep/payload.dat
```

- **CI 内核挂载**（Linux 内核 `mount -o loop`，不是第三方 ISO 库）：
  run [`51739621348`](https://github.com/LL728/mooniso/actions/runs/51739621348) 的
  「独立实现对拍」作业步骤 **23 内核挂载 —— 读取侧**、**24 内核挂载 —— 写入侧**、
  **25 内核挂载 —— 单目录 300 文件（Rock Ridge 开启）** 均为 `success`，
  离线转录见 `docs/ci-evidence-51739621348.txt`（head `7edd551`，2026-12-25）。


## 3. 画面里的第三方素材

| 素材 | 来源 | 许可证/分发状态 |
|---|---|---|
| `Consolas` 字体 | Windows 系统字体 `%WINDIR%\Fonts\consola.ttf` | Microsoft 专有字体；仓库不复制字体文件，视频中仅为渲染后的字形 |
| `Microsoft YaHei` 字体 | Windows 系统字体 `%WINDIR%\Fonts\msyh.ttc` | Microsoft 专有字体；仓库不复制字体文件，视频中仅为渲染后的字形 |
| `Microsoft Huihui Desktop` 语音 | Windows `System.Speech` 系统语音 | Microsoft 专有语音；仓库不复制语音模型，仅成品视频含合成音频 |
| `ffmpeg` / Pillow | 本机构建工具，不进入视频画面 | 工具本身不随仓库分发；仓库不复制其源码或二进制 |
| 音乐 / 图标 / 图片 / 录屏 | 无 | 未使用 |

除上述系统字体与系统语音外，画面、字幕、终端布局、封面均来自本仓库脚本与真实命令
输出；没有第三方图片、图标、音乐或录像片段。

## 4. 授权

- `tools/demo/*.py`、`tools/demo/narrate.ps1`、`docs/demo/*.mp4`、`poster.png`、
  `release-demo.iso`、`wasm-gc-cli.*` 与本仓库其他原创文件一样，按 **Apache-2.0**
  提供（见根目录 `LICENSE`）。
- 上述 Windows 系统字体与系统语音不适用 Apache-2.0；它们由 Microsoft 的 Windows
  许可约束。仓库只保留渲染后的视频/图片，不单独分发字体或语音模型。再分发视频前，
  使用方应自行确认其 Windows 字体/语音许可是否覆盖相应使用场景。
- `release-demo.iso` 由 mooniso 从 `examples/release_demo/src` 生成，内容为仓库原创的
  示例文本与 4 KiB 启动占位文件；不含第三方启动镜像或发行版内容。
- `wasm-gc-cli.png` / `wasm-gc-cli.txt` 是 `tools/demo/wasm_evidence.py` 的真实运行
  记录，按 Apache-2.0 提供。

## 5. 复核命令

```text
$ git log -1 --format='%h %ad %s' --date=short -- docs/demo/mooniso-demo-official.mp4
6b1cf08 2026-12-14 fix(demo): 画面测试数改为运行时取数并重渲；补 run 48995331362 证据

$ git log -1 --format='%h %ad %s' --date=short -- docs/demo/mooniso-demo.mp4
856cc77 2026-12-15 docs: 申报书入库 docs/proposal.md、终端动画版重渲 167、证据重采与四层 20 项验收表

$ Get-Content docs/demo/narration/manifest.json | ConvertFrom-Json | Measure-Object
Count: 8

$ (Get-Content docs/demo/narration/manifest.json -Raw | ConvertFrom-Json)[7].text
一百六十七个测试，双后端全绿，读取侧与写入侧都经过独立实现对拍。
```
