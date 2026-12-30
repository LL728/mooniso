# 注册表快照说明

mooncakes 包页（https://mooncakes.io/docs/LL728/mooniso）展示的 README 是 **0.7.13 发布时期抓取的快照**，不代表当前仓库，也不代表当前验收基线（0.7.14 / 167 单测）或本轮验收材料。包页只证明包可被注册表检索；包内 README 与 `docs/` 不会随仓库后续提交自动刷新。

当前仓库口径以以下文件为准：

- `README.md`：当前入口、构建工具链、安装方式、使用方法、示例与复现判据。
- `docs/acceptance.md`：A01–A40 验收断言、run 台账、离线证据索引与 A40 判定执行方式。
- `.github/workflows/ci.yml`（简称 `ci.yml`）：四作业 CI 门禁与 `spec-gate` 工具链版本门禁。

证据：`docs/evidence/mooncakes-evidence.txt`（2026-12-30 用 `python tools/oracle/export_registry_evidence.py --version 0.7.14` 重导出；注册表 `latest_version = 0.7.14`，本地 zip SHA256 与注册表 checksum 一致，包内 117 个条目与 tag `v0.7.14` 逐文件一致：`same=117 mismatched=0`）。

包内链接口径：`docs/demo/` 与 `tools/corpus/*.iso` 已被 `.moonignore` 排除（仅对后续发版生效），因此 README 中指向演示与运行记录的五处链接改用 GitHub 绝对 URL，包内点开即达；语料 ISO 改为用包内 `python tools/fixtures/build_corpus.py` 重建。
