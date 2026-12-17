"""导出 mooncakes 侧的发布证据：包页面、注册表元数据、本地 zip 与 tag 的逐文件一致性。

mooncakes 的包页是前端渲染，抓 HTML 只能证明“路由存在（200）”，不能证明版本号；
所以这里同时抓注册表 API（JSON，含 version / created_at / checksum / build_status），
并把本地缓存 zip 的 SHA256 与注册表 checksum 对齐，再用 package_manifest.py 逐文件比 tag。

用法：
    python tools/oracle/export_registry_evidence.py --version 0.7.14
"""

import argparse
import hashlib
import json
import os
import subprocess
import sys
import urllib.request

MODULE = "LL728/mooniso"
UA = {"User-Agent": "Mozilla/5.0 (compatible; mooniso-evidence/1.0)"}
OUT = os.path.join("docs", "evidence", "mooncakes-evidence.txt")


def status_of(url):
    req = urllib.request.Request(url, headers=UA)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, len(r.read())
    except Exception as e:  # 网络/权限问题也要留痕
        return "ERR", str(e)[:120]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--version", required=True)
    args = ap.parse_args()
    ver = args.version

    req = urllib.request.Request("https://mooncakes.io/api/v0/modules/%s" % MODULE, headers=UA)
    with urllib.request.urlopen(req, timeout=30) as r:
        meta = json.loads(r.read().decode("utf-8"))

    zip_path = os.path.join(
        os.path.expanduser("~"), ".moon", "registry", "cache", "LL728", "mooniso", ver + ".zip"
    )
    lines = ["mooncakes 发布证据（离线可读）", ""]
    lines.append("== 1. 页面可达性（未登录 GET）==")
    for url in ("https://mooncakes.io/%s" % MODULE,
                "https://mooncakes.io/docs/%s" % MODULE,
                "https://mooncakes.io/api/v0/modules/%s" % MODULE):
        st, extra = status_of(url)
        lines.append("GET %-46s -> status=%s %s" % (url, st, ("bytes=%d" % extra) if st == 200 else extra))
    lines.append("")

    lines.append("== 2. 注册表元数据（API 原样字段）==")
    for key in ("module", "latest_version", "build_status"):
        lines.append("%s = %s" % (key, meta.get(key)))
    md = meta.get("metadata", {})
    for key in ("version", "license", "created_at", "checksum", "preferred-target", "repository"):
        lines.append("metadata.%s = %s" % (key, md.get(key)))
    lines.append("versions 全部 = %s" % ", ".join(v["version"] for v in meta.get("versions", [])))
    lines.append("")

    home = os.path.expanduser("~")

    def display(path):
        # 证据落盘只记便携路径，不写本机盘符绝对路径或用户名
        return path.replace(home, "~")

    lines.append("== 3. 本地 zip 与注册表 checksum ==")
    lines.append("zip = %s" % display(zip_path))
    lines.append("zip_exists = %s" % os.path.isfile(zip_path))
    if os.path.isfile(zip_path):
        h = hashlib.sha256(open(zip_path, "rb").read()).hexdigest()
        lines.append("zip_sha256 = %s" % h)
        lines.append("registry_checksum = %s" % md.get("checksum"))
        lines.append("match = %s" % (h.lower() == str(md.get("checksum")).lower()))
    lines.append("")

    lines.append("== 4. 包内容与 tag 逐文件一致（package_manifest.py 原样输出）==")
    proc = subprocess.run(
        [sys.executable, os.path.join("tools", "oracle", "package_manifest.py"),
         "--zip", zip_path, "--tag", "v" + ver],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    manifest_out = (proc.stdout.strip() or proc.stderr.strip()).replace(home, "~")
    lines.append(manifest_out)
    lines.append("package_manifest_exit = %d" % proc.returncode)

    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote %s" % OUT)
    print("\n".join(lines))


if __name__ == "__main__":
    sys.exit(main())