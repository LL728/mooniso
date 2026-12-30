# 字段级坑位记录

这里记的是"按规范读完仍然会写错"的地方——不是概念解释，是**具体字节、具体偏移、具体后果**。
每条都附本仓库的判别方式：改回去，哪条测试或哪个对拍会变红。

| # | 现象 | 根因（字节级） | 出处 | 改回去会怎样 |
|---|---|---|---|---|
| 1 | 一张正常光盘被报 `BadBothEndian`，而且后续字段全部错位 | 主卷描述符第 7 字节是**保留字节**，字段从偏移 8 才开始；忘了跳过会把 32 字节系统标识错读成 31 字节 | ECMA-119 8.4 | `write_e119_wbtest` 的 builder 回读首条失败 |
| 2 | 启动目录指针读成天文数字，El Torito 整段不可用 | 启动记录卷描述符里的启动目录位置在**偏移 71**，且是**单端小端**（其余字段多为 both-endian，这里不是） | El Torito 2.1 | `boot catalog yields platform, media and load address` 失败 |
| 3 | 校验项读出来总差 2 字节 | 校验项格式是 `0x01 + 平台 + 2 字节保留 + 24 字节标识 + 校验和 + 0x55AA`，那 2 字节保留容易被漏 | El Torito 2.3 | `boot catalog rejects a broken validation header` 不触发 |
| 4 | 校验和算出来总是不对，独立实现拒绝打开 | 校验和要让校验项 16 个小端 16 位字之和为 0，**必须把固定的 `0x55AA` 也计入**；先算后写就会漏掉它们 | El Torito 2.3 | pycdlib 报 "Validation entry checksum not correct" |
| 5 | 一张明明写对的映像，pycdlib 报"启动记录必须在 17 号块" | 描述符顺序是 PVD(16) → 启动记录(**17**) → 补充卷 → 结束符；启动记录放到 SVD 之后即不合约定 | El Torito 2.1 + 实现约定 | `pycdlib_write.py` 的启动项比对失败 |
| 6 | Rock Ridge 明明只用了 1.09，独立实现却报"版本冲突（1.09 vs 1.12）" | `PX` 条目长度决定版本推断：36 字节 = 1.09（4 个 both-endian 字段），44 字节 = 1.12（多 8 字节序列号）。两者混在一张盘上即冲突 | IEEE P1282 4.1.5 | `rr version 112 emits a 44-byte PX with serial number` 失败 |
| 7 | 独立实现不认这张盘是 Rock Ridge | `ER` 条目体是 `LEN_ID / LEN_DES / LEN_SRC / EXT_VER` 四个字节，然后依次跟标识、描述、来源；顺序写错就解析不出来 | IEEE P1282 4.1.2 | pycdlib 的 `rr_path` 退化成 ISO 名字 |
| 8 | 中文文件名变成一串问号或乱码 | `NM` 的名字按 UTF-8 存；按 ASCII 逐字节截断会把多字节字符切断 | IEEE P1282 4.1.4 | `builder keeps long and unicode names through joliet` 失败 |
| 9 | Windows 能列出根目录，但点不进任何子目录 | Joliet 的**路径表**名字也必须是 UCS-2；只把目录记录写成 UCS-2 不够 | Joliet 4 | Windows 挂载后子目录访问失败 |
| 10 | 目录记录长度算出来是奇数，解析器读越界 | 文件标识符后面要补 1 字节空字节把记录长度凑成偶数，且记录长度字段本身要最后回填 | ECMA-119 9.1.12 | `parses a file record` 失败 |
| 11 | UDF 描述符几乎全部被判无效 | tag 的校验和是"除第 4 字节外 16 字节之和 mod 256"，第 4 字节本身是校验和字段 | ECMA-167 3/7.2 | `tag checksum accepts a well formed descriptor` 失败 |
| 12 | UDF 大文件读到中途长度对不上 | 信息长度在 File Entry **偏移 56**、是 64 位；按 32 位读会截断 | ECMA-167 4/14.9 | 本实现对 >4 GiB 报错而非截断 |
| 13 | 大文件只读出第一段 | 目录记录标志位 **7**（0x80）表示多段，同名的后续记录要继续拼接 | ECMA-119 9.1.6 | `list_dir merges multi-extent records into one entry` 失败 |

## 已修复的兼容性问题：El Torito Section Header 的 0x90/0x91 写反

0.7.x 及更早版本的写侧把 Section Header 的语义写反了：旧写侧把最后一个 header 写成
`0x90`、把中间 header 写成 `0x91`（`last=0x90, middle=0x91`）；规范与 pycdlib 的语义相反：
`0x90` 表示后面还有 header，`0x91` 表示最后一个 header（El Torito 1.0 §2.3）。

当前读侧已按规范修正：遇到 `0x91` 即停止。因此，旧写侧产出的、包含 **3 段及以上启动项**
的映像，会被当前读侧在第一个 `0x91` 处截断，只取到默认项及其后第一段，后续段被静默丢弃，
退出码仍为 0。旧写侧产出的 2 段映像不受影响：唯一附加段的 header 是 `0x90`，读侧解析完该段后
在启动目录的零填充处正常结束。

影响范围：

- CLI 的启动入口只有 `--boot` 与 `--efi`，合计最多 2 段；仓库内全部产物
  （`tools/corpus/boot.iso`、`docs/demo/release-demo.iso`）均为 2 段，读侧行为不受影响。
- 只有通过库 API `IsoBuilder::add_boot_section` 调用 **两次及以上**（默认项 + 2 个附加项，
  共 3 段及以上）并保存的旧映像会受影响。
- 不要为此改读取逻辑去兼容错误格式；旧映像需要按规范重新生成，或在读取前修正 Section Header
  的 `0x90`/`0x91` 值。当前写侧自 `c68a4c5` 起已改为 `0x90`=中间、`0x91`=最后，并且不再向
  28 字节 ID 区写校验和/`55 AA`。

写新代码时的自检顺序：先确认字段偏移与字节序（1、2、11），再确认长度与对齐（3、10），
最后确认版本与编码（6、8、9）。这三类错误的表现几乎一样——"独立实现不认"，但改的地方完全不同。

## 本地工具链差异

- `moon fmt --check --target wasm-gc` 在本机 `moon 0.1.20261104` 上报
  `error: unexpected argument '--target' found`，exit 2；`fmt` 子命令不接受 `--target`。
  CI 用 `moon fmt --check`（`.github/workflows/ci.yml:39`），本地照此执行；`--target` 只用于
  `check` / `build` / `test`。
- `gh` 不在 PATH 时需用完整安装路径调用（仓库不记录具体安装路径，避免把本机信息写进公开仓库）；
  本机为 `gh version 2.101.0 (2026-09-15)`。`gh` 命令找不到不等于不可用。
- **推送凭据与提交身份是两件事**：提交作者由仓库级 `user.name` / `user.email` 决定（本项目为
  `LL728 <LL728@users.noreply.github.com>`），推送用的是全局
  `credential.https://github.com.helper = gh auth git-credential` 所指向的 **gh 活跃账号**。
  本机 `gh auth status` 同时登录多个 GitHub 账号，活跃账号对 `LL728/mooniso` 没有写权限时，
  `git push` 会报 `remote: Permission to LL728/mooniso.git denied to <活跃账号>` 并以 HTTP 403 失败；
  处理方式是 `gh auth switch --user LL728` 后重推，推完切回原账号（本轮 2026-12-25 即这样处理）。
- 查 CI 结论：`gh run list --repo LL728/mooniso --limit 3`（`gh` 不在 PATH 时用完整路径）。
- **`cancelled` 不等于失败**：`.github/workflows/ci.yml:9-11` 设了
  `concurrency: … cancel-in-progress: true`，同一分支上连续推送时，GitHub 会取消上一次尚未完成的
  run，状态显示为 `cancelled`。判读顺序应为：看该提交**之后**是否还有提交，若有则被取消属预期；
  找不到任何一个绿色 run 才算有问题（2026-12-25 推送两轮的 run 51740568697 即属此类）。

## git push 连不上 GitHub（解析到非官方地址）

2026-12-07 本机实测：`git push` 两次都报
`fatal: unable to access 'https://github.com/LL728/mooniso.git/': Failed to connect to github.com:443`。
原因是当时 `github.com` 解析到非 GitHub 官方接入段的地址，不是证书问题、也不是「网络全断」。

诊断三步（都在失败现场跑，别先猜）：

1. `nslookup github.com` —— 2026-12-07 解析到 `20.6.7.17`（换 `223.5.5.5` 查是 `57.155.223.240`），
   都不是官方段（`140.82.x` / `20.205.x`）。同一时刻 `Test-NetConnection github.com -Port 443`
   返回 `False`，而 `140.82.121.4`、`api.github.com`、`ssh.github.com` 的 443 均为 `True`。
2. `curl.exe -I --max-time 20 https://140.82.121.4` —— exit 60，
   `schannel: SNI or certificate check failed: SEC_E_WRONG_PRINCIPAL`。这是用 IP 直连时证书名
   不匹配的**预期结果**，恰说明链路可达；退出码 28（超时）才是链路问题。
3. `git -c http.curloptResolve=github.com:443:140.82.121.4 ls-remote origin` —— 能列出
   `refs/heads/master` 即证明只是解析问题。

单次绕过（只影响这一条命令，不落盘）：

```bash
git -c http.curloptResolve=github.com:443:140.82.121.4 push origin master
```

三条禁令：不改 hosts；不关 `http.sslVerify`（证书是好的，问题在解析）；不把 IP 写进
`.git/config`——IP 会变，写死之后下次故障更难排查。

该故障是间歇性的，不是永久封禁：2026-12-08 复测时 `20.6.7.17:443` 与 `57.155.223.240:443`
都变成可达、`curl -I https://github.com` 也 exit 0。所以一次 push 失败不要归因为「网络全断」
而放弃，先按上面三步判断，能 `ls-remote` 就继续用单次绕过推送。

## 发版过滤：.moonignore 只对后续发版生效

仓库新增 `.moonignore` 排除 `docs/demo/`、`tools/corpus/*.iso`、`docs/ci-evidence-*.txt`。
**已发布 0.7.14 仍含这些文件，此设置只对后续发版生效**；本轮不修改 `moon.mod` 版本号、
不重新发布 mooncakes，因此 0.7.14 包内容保持不变。历史 CI 证据已归档到 `docs/archive/`，
`docs/` 根只保留仍被只读申报书引用的 `docs/ci-evidence-51739621348.txt`。

**排除带来的引用问题与处理（2026-12-30）**：`moon package --list` 实测排除生效（`docs/demo/`、
`tools/corpus/*.iso`、根 `docs/ci-evidence-*.txt` 命中 0，打包体积 0.31 MB，含本轮新增的 133 行证据导出文件）。但这会让 README 里
指向被排除资源的 5 处相对链接与 2 条 `tools/corpus/*.iso` 命令在包内失效。处理：README「示例」
段的演示与运行记录改为 GitHub 绝对 URL（包内可点开）；「使用方法」段在命令块后注明语料已排除、
可用包内 `python tools/fixtures/build_corpus.py` 重建。其余 docs 的内文引用保留相对路径——它们描述
仓库内操作，不承担包页入口职责；包页入口只认 README。

实测（2026-12-30，解压 `_build/publish/LL728-mooniso-0.7.14.zip`，0.31 MB）：包内无 `docs/demo/`、
`tools/corpus/` 下无 `.iso`；在解压目录执行 `python tools/fixtures/build_corpus.py` 重建出
`minimal.iso`（49,152 B）与 `files.iso`（53,248 B），随后
`moon run --target wasm-gc cmd/main -- info tools/corpus/minimal.iso` 输出
`volume_id=MOONISO_TEST / block_size=2048 / volume_space_size=24 / root_extent=20 / root_size=2048`，
即包内自足、README 的新说明可照做。

**行尾（2026-12-30）**：`docs/acceptance.md` 的 blob 一直是 CRLF，与其余 17 个 md（blob 为 LF）不一致，
导致该文件任何新增行都会被 `git diff --check` 判成尾随空白。本轮把它统一为 LF；该提交里
`docs/acceptance.md` 的整文件变化仅行尾，语义改动为 +4/-2 行（`git diff --cached --ignore-cr-at-eol` 可复核）。
