#!/usr/bin/env python3
"""真实发行版 ISO 对拍：不用自己造的映像验证自己。

    python tools/oracle/real_iso.py <alpine.iso> [--target wasm-gc]

映像固定为 Alpine virt 3.20.3（公开发行、可再分发），CI 先下载并用下列
SHA256 校验，再调用本脚本。脚本执行 info / ls / tree / cat / verify /
extract-all，并用 pycdlib 从同一份 ISO 逐文件取内容做 SHA256 比对。
"""

import argparse
import hashlib
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

ISO_URL = "https://dl-cdn.alpinelinux.org/alpine/v3.20/releases/x86_64/alpine-virt-3.20.3-x86_64.iso"
ISO_SHA256 = "81df854fbd7327d293c726b1eeeb82061d3bc8f5a86a6f77eea720f6be372261"
ISO_SIZE = 63963136


def sha256_bytes(data):
    return hashlib.sha256(data).hexdigest()


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def fail(message):
    print("FAILED\t%s" % message)
    sys.exit(1)


def run_cli(args):
    cmd = ["moon", "run", "--target", TARGET, "cmd/main", "--"] + args
    proc = subprocess.run(
        cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    if proc.returncode != 0:
        fail("CLI 退出码 %d（%s）: %s" % (proc.returncode, " ".join(args), proc.stderr.strip()))
    return proc.stdout


def check_info(iso):
    fields = {}
    for line in run_cli(["info", iso]).splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            fields[key] = value
    if fields.get("volume_id") != "alpine-virt 3.20.3 x86_64":
        fail("info volume_id 不符: %r" % fields.get("volume_id"))
    if fields.get("block_size") != "2048" or fields.get("volume_space_size") != "31232":
        fail("info 卷几何不符: %r" % fields)
    if fields.get("bootable") != "true":
        fail("info 未识别 El Torito 启动目录: %r" % fields)
    print("ok   info volume_id=%s bootable=true" % fields["volume_id"])
    return fields


def check_ls(iso):
    names = set()
    for line in run_cli(["ls", iso, "/"]).splitlines():
        if line:
            names.add(line.split("\t")[0])
    if names != {".alpine-release", "apks", "boot", "efi"}:
        fail("ls / 目录项不符: %r" % sorted(names))
    print("ok   ls / 4 项: %s" % ", ".join(sorted(names)))


def check_tree(iso):
    files = 0
    dirs = 0
    paths = set()
    for line in run_cli(["tree", iso]).splitlines():
        if not line:
            continue
        fields = line.split("\t")
        if len(fields) < 2:
            fail("tree 行格式异常: %r" % line)
        path, kind = fields[0], fields[1]
        if path in paths:
            fail("tree 重复路径: %s" % path)
        paths.add(path)
        if kind == "dir":
            dirs += 1
        elif kind == "file":
            files += 1
        else:
            fail("tree 意外类型 %r: %r" % (kind, line))
    if files != 119 or dirs != 8:
        fail("tree 计数不符: files=%d dirs=%d（期望 119/8）" % (files, dirs))
    print("ok   tree files=119 dirs=8")


def check_cat(iso):
    got = run_cli(["cat", iso, "/.alpine-release"])
    # CLI 的 cat 在文件内容后额外补一个换行；这里比对去掉行尾空白后的正文。
    if got.strip() != "alpine-virt-3.20.3 240618":
        fail("cat /.alpine-release 内容不符: %r" % got)
    print("ok   cat /.alpine-release = %r" % got.strip())


def check_verify(iso):
    out = run_cli(["verify", iso])
    if "OK\n" not in out or "PROBLEM" in out:
        fail("verify 未通过:\n%s" % out)
    counts = {}
    for line in out.splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            counts[key] = value
    if counts.get("files") != "119" or counts.get("directories") != "9":
        fail("verify 计数不符: %r" % counts)
    print("ok   verify files=119 directories=9 OK")


def check_extract_all(iso, out_dir):
    stdout = run_cli(["extract-all", iso, out_dir])
    match = re.search(r"extracted (\d+) files", stdout)
    if not match or int(match.group(1)) != 119:
        fail("extract-all 计数不符: %r" % stdout.strip())
    local = []
    for base, _dirs, names in os.walk(out_dir):
        for name in names:
            local.append(os.path.join(base, name))
    if len(local) != 119:
        fail("extract-all 落盘文件数不符: %d" % len(local))
    print("ok   extract-all 119 files, 0 failed")
    return out_dir


def pycdlib_compare(iso_path, extract_dir):
    import pycdlib

    compared = 0
    mismatches = []
    missing = []
    symlinks = 0
    iso = pycdlib.PyCdlib()
    iso.open(iso_path)
    try:

        def walk(path, rel):
            nonlocal compared, symlinks
            for child in iso.list_children(rr_path=path):
                if not hasattr(child, "rock_ridge") or child.rock_ridge is None:
                    continue
                name = child.rock_ridge.name().decode("utf-8")
                if name in (".", ".."):
                    continue
                child_path = (path.rstrip("/") + "/" + name)
                child_rel = (rel.rstrip("/") + "/" + name).lstrip("/")
                if child.is_dir():
                    walk(child_path, child_rel)
                elif child.is_symlink():
                    symlinks += 1
                else:
                    local_path = os.path.join(extract_dir, child_rel)
                    if not os.path.isfile(local_path):
                        missing.append(child_rel)
                        continue
                    buf = io.BytesIO()
                    iso.get_file_from_iso_fp(buf, rr_path=child_path)
                    if sha256_bytes(buf.getvalue()) != sha256_file(local_path):
                        mismatches.append(child_rel)
                    compared += 1

        walk("/", "")
    finally:
        iso.close()
    if missing:
        fail("pycdlib 侧存在、导出侧缺失 %d 个: %s" % (len(missing), missing[:5]))
    if mismatches:
        fail("SHA256 不一致 %d 个: %s" % (len(mismatches), mismatches[:5]))
    if compared != 119:
        fail("逐文件比对数量不符: %d（期望 119）" % compared)
    print("ok   pycdlib 逐文件 SHA256: compared=%d mismatched=0 symlinks_skipped=%d" % (compared, symlinks))


def main():
    global TARGET
    parser = argparse.ArgumentParser()
    parser.add_argument("iso", help="Alpine virt 3.20.3 ISO 路径")
    parser.add_argument("--target", default="wasm-gc")
    parser.add_argument("--keep", action="store_true", help="保留 extract-all 临时目录")
    args = parser.parse_args()
    TARGET = args.target
    if TARGET not in ("wasm", "wasm-gc", "js", "native", "llvm"):
        fail("非法 --target: %s" % TARGET)
    iso_path = os.path.abspath(args.iso)
    if not os.path.isfile(iso_path):
        fail("ISO 不存在: %s" % iso_path)
    size = os.path.getsize(iso_path)
    if size != ISO_SIZE:
        fail("ISO 大小不符: %d（期望 %d）" % (size, ISO_SIZE))
    digest = sha256_file(iso_path)
    if digest != ISO_SHA256:
        fail("ISO SHA256 不符: %s（期望 %s）" % (digest, ISO_SHA256))
    print("target=%s" % TARGET)
    print("ok   ISO SHA256=%s size=%d" % (digest, size))
    print("     source=%s" % ISO_URL)
    print("     note=本地可用镜像 https://mirrors.tuna.tsinghua.edu.cn/alpine/v3.20/releases/x86_64/alpine-virt-3.20.3-x86_64.iso 同哈希")

    check_info(iso_path)
    check_ls(iso_path)
    check_tree(iso_path)
    check_cat(iso_path)
    check_verify(iso_path)

    out_dir = tempfile.mkdtemp(prefix="mooniso-real-iso-")
    try:
        check_extract_all(iso_path, out_dir)
        pycdlib_compare(iso_path, out_dir)
    finally:
        if not args.keep:
            shutil.rmtree(out_dir, ignore_errors=True)
    print("ALL PASS")


if __name__ == "__main__":
    main()
