#!/usr/bin/env python3
"""比对 mooncakes 发布 zip 与 git tag 的逐文件内容。

    python tools/oracle/package_manifest.py \
        --zip %USERPROFILE%/.moon/registry/cache/LL728/mooniso/0.7.11.zip \
        --tag v0.7.11

行尾按 LF 归一（本机 core.autocrlf=true 会把 git archive 变成 CRLF）；
`.gitignore` 与 `.github/` 是仓库侧文件，mooncakes 包不收录，单独列为预期缺失。
"""

import argparse
import hashlib
import os
import subprocess
import sys
import zipfile

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NOT_SHIPPED = {".gitignore"}
NOT_SHIPPED_PREFIX = (".github/",)
HOME = os.path.expanduser("~")


def portable(path):
    """证据里只写便携路径：替换本机 home 为 ~，避免把盘符与用户名写进仓库。"""
    return path.replace(HOME, "~")


def norm(data):
    return data.replace(b"\r\n", b"\n")


def git_blob(tag, rel):
    proc = subprocess.run(
        ["git", "-C", ROOT, "show", "%s:%s" % (tag, rel)],
        capture_output=True,
    )
    if proc.returncode != 0:
        return None
    return proc.stdout


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--zip", required=True)
    ap.add_argument("--tag", required=True)
    args = ap.parse_args()
    if not os.path.isfile(args.zip):
        print("ERROR\tzip 不存在: %s" % args.zip)
        return 2
    same = 0
    mismatched = []
    extra = []
    with zipfile.ZipFile(args.zip) as z:
        names = [n for n in z.namelist() if not n.endswith("/")]
        print("zip=%s" % portable(args.zip))
        print("tag=%s" % args.tag)
        print("zip_sha256=%s" % hashlib.sha256(open(args.zip, "rb").read()).hexdigest().upper())
        print("zip_entries=%d" % len(names))
        for name in names:
            want = git_blob(args.tag, name)
            got = norm(z.read(name))
            if want is None:
                extra.append(name)
                continue
            if hashlib.sha256(got).digest() == hashlib.sha256(norm(want)).digest():
                same += 1
            else:
                mismatched.append(name)
        if "moon.mod" in names:
            for line in z.read("moon.mod").decode("utf-8").splitlines():
                if line.strip().startswith("version"):
                    print("zip_%s" % line.strip())
                    break
    tag_files = subprocess.run(
        ["git", "-C", ROOT, "ls-tree", "-r", "--name-only", args.tag],
        capture_output=True,
        text=True,
        encoding="utf-8",
    ).stdout.splitlines()
    expected_missing = [
        p for p in tag_files
        if p in NOT_SHIPPED or p.startswith(NOT_SHIPPED_PREFIX)
    ]
    missing = [
        p for p in tag_files
        if p not in names and p not in NOT_SHIPPED and not p.startswith(NOT_SHIPPED_PREFIX)
    ]
    print("same=%d mismatched=%d extra_in_zip=%d" % (same, len(mismatched), len(extra)))
    print("expected_not_shipped=%s" % expected_missing)
    if mismatched:
        print("MISMATCH " + ", ".join(mismatched))
    if extra:
        print("EXTRA " + ", ".join(extra))
    if missing:
        print("MISSING " + ", ".join(missing))
    if mismatched or extra or missing:
        print("FAILED")
        return 1
    print("ALL PASS: zip 内容与 tag 逐文件一致")
    return 0


if __name__ == "__main__":
    sys.exit(main())
