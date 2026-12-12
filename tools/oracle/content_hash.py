#!/usr/bin/env python3
"""逐目录、逐文件名、逐长度、逐内容 SHA256 的 pycdlib 差分。

与 `pycdlib_read.py` 的区别：后者只比 (名字, 类型, 大小) 清单；本脚本对每个普通文件
再取 CLI `cat` 的原始字节，与 pycdlib 读出的字节做 SHA256 比对，避免“非空即通过”。

    python tools/oracle/content_hash.py --target wasm-gc

覆盖：
  minimal.iso    ISO 9660 基础树
  files.iso      三段 multi-extent（BIG.BIN 5000B = 2048+2048+904）
  joliet.iso     Joliet UCS-2 名字
  rockridge.iso  Rock Ridge 名字与符号链接（符号链接跳过，不计入文件数）

UDF 视角不在此脚本：pycdlib 对 UDF 1.02 的读取接口与 ISO 视角不同，UDF 内容由
`impl/e167_udf_wbtest.mbt` 与 `tools/oracle/udf_corpus.py` 的清单覆盖；本脚本对
`udf.iso` 的 ISO 9660 桥接视图也不重复，因为 `pycdlib_read.py` 已比对其 UDF 清单。
"""

import hashlib
import io
import os
import subprocess
import sys
import tempfile

import pycdlib

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TARGET = "wasm-gc"

# (映像, pycdlib 命名空间, CLI 子命令)
CASES = [
    ("minimal.iso", None, "cat"),
    ("files.iso", None, "cat"),
    ("joliet.iso", "joliet", "cat"),
    ("rockridge.iso", "rr", "cat"),
]


def run_cli_bytes(args):
    cmd = ["moon", "run", "--target", TARGET, "cmd/main", "--"] + args
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True)
    if proc.returncode != 0:
        raise RuntimeError(
            "CLI 退出码 %d: %s" % (proc.returncode, proc.stderr.decode("utf-8", "replace").strip())
        )
    return proc.stdout


def cli_extract(image, path, out_path):
    """cat 按 UTF-8 解码且补换行，不能用于二进制；extract 才是二进制安全的。"""
    run_cli_bytes(["extract", image, path, out_path])
    with open(out_path, "rb") as f:
        return f.read()


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def path_key(mode):
    if mode == "joliet":
        return "joliet_path"
    if mode == "rr":
        return "rr_path"
    return "iso_path"


def join_path(dirpath, name):
    if dirpath in ("", "/"):
        return "/" + name
    return dirpath.rstrip("/") + "/" + name


def check_image(image, mode, command):
    iso_path = os.path.join(ROOT, "tools", "corpus", image)
    iso = pycdlib.PyCdlib()
    iso.open(iso_path)
    key = path_key(mode)
    dirs = 0
    files = 0
    skipped_links = 0
    failures = []
    try:
        walk_kwargs = {key: "/"} if mode else {"iso_path": "/"}
        with tempfile.TemporaryDirectory() as td:
            out_path = os.path.join(td, "out.bin")
            for dirpath, _dirnames, filenames in iso.walk(**walk_kwargs):
                dirs += 1
                for name in sorted(filenames):
                    py_path = join_path(dirpath, name)
                    cli_path = py_path
                    if mode is None and ";" in py_path:
                        # pycdlib 的 ISO 视角保留 ";1" 版本后缀，CLI 的 extract 用去掉后缀的名字。
                        cli_path = py_path.rsplit(";", 1)[0]
                    kwargs = {key: py_path}
                    try:
                        record = iso.get_record(**kwargs)
                        if record.is_symlink():
                            skipped_links += 1
                            continue
                        out = io.BytesIO()
                        iso.get_file_from_iso_fp(out, **kwargs)
                        want = out.getvalue()
                    except Exception as exc:  # noqa: BLE001 - 差分工具有意把异常记为失败
                        failures.append("%s %s pycdlib 读取失败: %s" % (image, py_path, exc))
                        continue
                    got = cli_extract("tools/corpus/" + image, cli_path, out_path)
                    files += 1
                    if len(got) != len(want):
                        failures.append(
                            "%s %s 长度不一致: cli=%d pycdlib=%d"
                            % (image, cli_path, len(got), len(want))
                        )
                        continue
                    if sha256(got) != sha256(want):
                        failures.append(
                            "%s %s SHA256 不一致: cli=%s pycdlib=%s"
                            % (image, cli_path, sha256(got)[:16], sha256(want)[:16])
                        )
                        continue
                    print(
                        "ok   %-14s %-28s %6d B  sha256=%s"
                        % (image, cli_path, len(got), sha256(got)[:16])
                    )
    finally:
        iso.close()
    return dirs, files, skipped_links, failures


def main():
    global TARGET
    argv = sys.argv[1:]
    if "--target" in argv:
        i = argv.index("--target")
        if i + 1 >= len(argv):
            print("ERROR\t--target 缺少参数")
            sys.exit(2)
        TARGET = argv[i + 1]
    print("target=%s" % TARGET)
    total_dirs = 0
    total_files = 0
    total_links = 0
    failures = []
    for image, mode, command in CASES:
        if not os.path.isfile(os.path.join(ROOT, "tools", "corpus", image)):
            failures.append("缺少映像 tools/corpus/%s" % image)
            continue
        dirs, files, links, bad = check_image(image, mode, command)
        total_dirs += dirs
        total_files += files
        total_links += links
        failures.extend(bad)
    print(
        "compared: images=%d dirs=%d files=%d skipped_symlinks=%d mismatches=%d"
        % (len(CASES), total_dirs, total_files, total_links, len(failures))
    )
    if failures:
        for f in failures:
            print("FAIL " + f)
        print("FAILED")
        sys.exit(1)
    print("ALL PASS (content SHA256)")


if __name__ == "__main__":
    main()
