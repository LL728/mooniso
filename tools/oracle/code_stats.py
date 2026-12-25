#!/usr/bin/env python3
"""按 git 引用统计代码规模，口径写死在输出里，避免数字漂移。

    python tools/oracle/code_stats.py --ref HEAD --ref v0.7.8

口径：
  - 库非测试 = `impl/*.mbt` 中文件名不以 `wbtest` 结尾的文件
  - 库合计   = 库非测试 + `cmd/main/*.mbt` + 根 `facade.mbt`
  - 测试     = `impl/*wbtest.mbt`
  - 每类同时给「总行」与「非空行」（去首尾空白后为空的行不算）
  - 单测条数 = 测试文件中 `test "` 开头的声明数
所有文件内容取自 `git show <ref>:<path>`，与工作区是否脏无关。
"""

import argparse
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")


def git(*args):
    proc = subprocess.run(["git"] + list(args), capture_output=True, text=True, encoding="utf-8")
    if proc.returncode != 0:
        raise SystemExit("git 失败：%s\n%s" % (" ".join(args), proc.stderr[-400:]))
    return proc.stdout


def files_at(ref):
    out = git("ls-tree", "-r", "--name-only", ref)
    return [p for p in out.splitlines() if p.endswith(".mbt")]


def stats(ref, paths):
    total = 0
    nonblank = 0
    tests = 0
    for p in paths:
        text = git("show", "%s:%s" % (ref, p))
        lines = text.splitlines()
        total += len(lines)
        nonblank += sum(1 for ln in lines if ln.strip())
        if p.endswith("wbtest.mbt"):
            tests += sum(1 for ln in lines if ln.strip().startswith('test "'))
    return total, nonblank, tests, len(paths)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", action="append", required=True)
    args = ap.parse_args()

    print("ref\tgroup\tfiles\tlines\tnonblank\ttests")
    for ref in args.ref:
        paths = files_at(ref)
        groups = {
            "impl_non_test": [p for p in paths if p.startswith("impl/") and "wbtest" not in p],
            "impl_test": [p for p in paths if p.startswith("impl/") and p.endswith("wbtest.mbt")],
            "cmd_main": [p for p in paths if p.startswith("cmd/main/")],
            "facade": [p for p in paths if p == "facade.mbt"],
        }
        for name, group in groups.items():
            total, nonblank, tests, n = stats(ref, group)
            print("%s\t%s\t%d\t%d\t%d\t%d" % (ref, name, n, total, nonblank, tests))
        lib = groups["impl_non_test"] + groups["cmd_main"] + groups["facade"]
        total, nonblank, _, n = stats(ref, lib)
        print("%s\tlibrary_total\t%d\t%d\t%d\t-" % (ref, n, total, nonblank))
    return 0


if __name__ == "__main__":
    sys.exit(main())
