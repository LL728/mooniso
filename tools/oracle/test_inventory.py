#!/usr/bin/env python3
"""打印每个测试文件的用例数，并与 moon test 的汇总对账。

目的：让 CI 日志能看出 161 条用例分布在哪些文件、是否全部被 moon test 执行。
MoonBit 的 `moon test` 只打印总数，本脚本额外解析 `impl/*wbtest.mbt` 的
`test "..."` 声明，逐文件计数；总数必须与 `Total tests` 相等，否则退出 1。

    python tools/oracle/test_inventory.py --target wasm-gc
"""

import os
import re
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TEST_RE = re.compile(r'^\s*test\s+"([^"]+)"', re.MULTILINE)


def main():
    target = "wasm-gc"
    argv = sys.argv[1:]
    if "--target" in argv:
        i = argv.index("--target")
        if i + 1 >= len(argv):
            print("ERROR\t--target 缺少参数")
            sys.exit(2)
        target = argv[i + 1]
    impl = os.path.join(ROOT, "impl")
    total = 0
    rows = []
    for name in sorted(os.listdir(impl)):
        if not name.endswith("wbtest.mbt"):
            continue
        path = os.path.join(impl, name)
        with open(path, encoding="utf-8") as f:
            cases = TEST_RE.findall(f.read())
        if cases:
            rows.append((name, len(cases)))
            total += len(cases)
    for name, count in rows:
        print("%-44s %3d cases" % ("impl/" + name, count))
    print("declared_total=%d" % total)
    proc = subprocess.run(
        ["moon", "test", "--target", target],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    out = proc.stdout + proc.stderr
    m = re.search(r"Total tests: (\d+), passed: (\d+), failed: (\d+)\.", out)
    if proc.returncode != 0 or not m:
        print(out)
        print("FAILED: moon test 未给出 Total tests")
        sys.exit(1)
    ran, passed, failed = (int(x) for x in m.groups())
    print("moon_test: total=%d passed=%d failed=%d target=%s" % (ran, passed, failed, target))
    if ran != total:
        print("FAILED: 声明 %d 条，moon test 只跑了 %d 条" % (total, ran))
        sys.exit(1)
    if failed != 0 or passed != ran:
        print("FAILED: 有失败用例")
        sys.exit(1)
    print("ALL PASS: %d/%d cases across %d files" % (passed, ran, len(rows)))


if __name__ == "__main__":
    main()
