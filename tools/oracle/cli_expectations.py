#!/usr/bin/env python3
"""端到端验收：用 CLI 读取仓库内的测试映像，与期望输出逐行/逐字节比对。

    python tools/oracle/cli_expectations.py

加 --mount-point-minimal <dir> 与 --mount-point-files <dir> 时，会把这些
"已挂载的同一映像"的目录内容与 CLI 输出对照 —— 内核实现与本库读同一份字节，
结果必须一致（文件名按本库规则去掉 ;版本号）。
"""

import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# CLI 走哪个后端。默认 js；用 --target wasm-gc 可以验证另一个后端，
# 避免只在单一后端上对拍、另一个后端的行为漂移无人发现。
TARGET = "js"
EXPECTED = os.path.join(ROOT, "tools", "expected")

CASES = [
    ("info-minimal", ["info", "tools/corpus/minimal.iso"], "info.txt"),
    ("ls-root", ["ls", "tools/corpus/minimal.iso"], "ls_root.txt"),
    ("ls-sub", ["ls", "tools/corpus/minimal.iso", "/SUB"], "ls_sub.txt"),
    ("info-files", ["info", "tools/corpus/files.iso"], "info_files.txt"),
    ("ls-files", ["ls", "tools/corpus/files.iso"], "ls_files.txt"),
    ("tree-minimal", ["tree", "tools/corpus/minimal.iso"], "tree_minimal.txt"),
    ("verify-minimal", ["verify", "tools/corpus/minimal.iso"], "verify_minimal.txt"),
]

MOUNT_CASES = {
    "minimal": {"entries": {"HELLO.TXT", "SUB"}, "sub_entries": {"INNER.TXT"}},
    "files": {"entries": {"BIG.BIN", "TEXT.TXT", "EMPTY.TXT"}, "sub_entries": set()},
}


def run_cli(args, expect_failure=False):
    cmd = ["moon", "run", "--target", TARGET, "cmd/main", "--"] + args
    proc = subprocess.run(
        cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    if proc.returncode != 0 and not expect_failure:
        print("CLI 退出码 %d: %s" % (proc.returncode, proc.stderr.strip()))
        sys.exit(2)
    return proc.stdout


def cli_names(args):
    return {line.split("\t")[0] for line in run_cli(args).splitlines() if line}


def strip_version(name):
    """去掉 ISO 9660 的 ;版本号：内核挂载(map=off)保留原始名字，本库对外给出的是去版本号的名字。"""
    return name.split(";")[0]


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def load_manifest():
    with open(os.path.join(EXPECTED, "files_manifest.json"), encoding="utf-8") as f:
        return json.load(f)


def check_outputs(failures):
    for name, args, expected_file in CASES:
        got = run_cli(args)
        with open(os.path.join(EXPECTED, expected_file), encoding="utf-8") as f:
            want = f.read()
        if got != want:
            failures.append("%s 输出不一致:\n--- got ---\n%s--- want ---\n%s" % (name, got, want))
        else:
            print("ok   %s" % name)


def check_extract(failures):
    manifest = load_manifest()
    tmp = tempfile.mkdtemp(prefix="mooniso-extract-")
    try:
        for name, want in sorted(manifest.items()):
            out = os.path.join(tmp, name)
            run_cli(["extract", "tools/corpus/files.iso", "/" + name, out])
            got_size = os.path.getsize(out)
            got_hash = sha256_file(out)
            if got_size != want["size"] or got_hash != want["sha256"]:
                failures.append(
                    "%s 内容不一致: size %d/%d sha256 %s/%s"
                    % (name, got_size, want["size"], got_hash, want["sha256"])
                )
            else:
                print("ok   extract %s (%d bytes)" % (name, want["size"]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def check_error_paths(failures):
    # 失败路径现在返回非零退出码（CLI 约定），期望失败的命令要显式声明
    got = run_cli(["ls", "tools/corpus/minimal.iso", "/nope"], expect_failure=True)
    if not got.startswith("ERROR\tno such path"):
        failures.append("缺失路径应报错，实际输出: %r" % got)
    else:
        print("ok   ls-missing-path")
    got = run_cli(
        ["extract", "tools/corpus/minimal.iso", "/SUB", os.devnull],
        expect_failure=True,
    )
    if not got.startswith("ERROR\tis a directory"):
        failures.append("读取目录应报错，实际输出: %r" % got)
    else:
        print("ok   extract-directory-rejected")


def check_level_validation(failures):
    """--level 的契约是 1/2/3；非法值与缺参都必须是用法错误（退出码 2）。

    README 与申报书写明「2 = 用法错误」，同族的 --rr 也已按此返回；
    此前 --level 0/9/abc 与缺参被静默吞掉并生成映像。
    """
    tmp = tempfile.mkdtemp(prefix="mooniso-level-")
    try:
        rootfs = os.path.join(tmp, "rootfs")
        os.makedirs(rootfs)
        with open(os.path.join(rootfs, "hello.txt"), "wb") as f:
            f.write(b"hello\n")
        for bad in ("0", "9", "abc"):
            out = os.path.join(tmp, "bad-%s.iso" % bad)
            proc = subprocess.run(
                ["moon", "run", "--target", TARGET, "cmd/main", "--",
                 "create", out, rootfs, "--level", bad],
                cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
            )
            if proc.returncode != 2 or not proc.stdout.startswith("ERROR\t--level"):
                failures.append(
                    "--level %s 应返回 2 且报用法错误，实际 %d / %r"
                    % (bad, proc.returncode, proc.stdout.strip()[:80])
                )
            elif os.path.exists(out):
                failures.append("--level %s 拒绝后不应生成映像" % bad)
            else:
                print("ok   --level %s 被拒绝（退出码 2）" % bad)

        out = os.path.join(tmp, "missing.iso")
        proc = subprocess.run(
            ["moon", "run", "--target", TARGET, "cmd/main", "--",
             "create", out, rootfs, "--level"],
            cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        if proc.returncode != 2 or not proc.stdout.startswith("ERROR\t--level"):
            failures.append(
                "--level 缺参应返回 2 且报用法错误，实际 %d / %r"
                % (proc.returncode, proc.stdout.strip()[:80])
            )
        else:
            print("ok   --level 缺参被拒绝（退出码 2）")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def check_boot_info_table(failures):
    """--boot-info-table 后，启动映像偏移 8 起应是 56 字节引导参数，且校验和为 0。"""
    import struct
    tmp = tempfile.mkdtemp(prefix="mooniso-bit-")
    try:
        rootfs = os.path.join(tmp, "rootfs")
        os.makedirs(rootfs)
        boot = bytearray(2048)
        boot[0:4] = bytes([1, 2, 3, 4])
        with open(os.path.join(rootfs, "boot.bin"), "wb") as f:
            f.write(boot)
        out = os.path.join(tmp, "out.iso")
        run_cli(["create", out, rootfs, "--boot", "/boot.bin", "--boot-info-table"])
        data = open(out, "rb").read()
        catalog = struct.unpack("<I", data[17 * 2048 + 71:17 * 2048 + 75])[0]
        boot_lba = struct.unpack("<I", data[catalog * 2048 + 40:catalog * 2048 + 44])[0]
        off = boot_lba * 2048
        bi_pvd = struct.unpack("<I", data[off + 8:off + 12])[0]
        bi_file = struct.unpack("<I", data[off + 12:off + 16])[0]
        bi_length = struct.unpack("<I", data[off + 16:off + 20])[0]
        s = 0
        for i in range(0, 2048, 4):
            s = (s + struct.unpack("<I", data[off + i:off + i + 4])[0]) & 0xFFFFFFFF
        ok = bi_pvd == 16 and bi_file == boot_lba and bi_length == 2048 and s == 0
        if not ok:
            failures.append(
                "boot info table 不符: pvd=%d file=%d len=%d sum=%d" % (bi_pvd, bi_file, bi_length, s)
            )
        else:
            print("ok   boot-info-table")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def listdir_set(path, failures, normalize=False):
    try:
        names = set(os.listdir(path))
        if normalize:
            names = {strip_version(n) for n in names}
        return names
    except OSError as exc:
        failures.append("无法列出 %s: %s" % (path, exc))
        return None


def check_mount(failures, mounts):
    manifest = load_manifest()
    for key, mount_point in mounts.items():
        if not mount_point:
            continue
        if not os.path.isdir(mount_point):
            failures.append("挂载点不存在: %s" % mount_point)
            continue
        want = MOUNT_CASES[key]
        image = "tools/corpus/%s.iso" % key
        root = listdir_set(mount_point, failures, normalize=True)
        cli_root = cli_names(["ls", image])
        if root is None:
            continue
        if root != want["entries"]:
            failures.append("%s 挂载结果与预期不符: %s" % (key, sorted(root)))
        elif cli_root != root:
            failures.append("%s 根目录不一致: mount=%s cli=%s" % (key, sorted(root), sorted(cli_root)))
        if want["sub_entries"]:
            sub = listdir_set(os.path.join(mount_point, "SUB"), failures, normalize=True)
            cli_sub = cli_names(["ls", image, "/SUB"])
            if sub is not None and (sub != want["sub_entries"] or cli_sub != sub):
                failures.append("%s SUB 目录不一致: mount=%s cli=%s" % (key, sorted(sub), sorted(cli_sub)))
        if key == "files":
            for name, info in sorted(manifest.items()):
                mounted = os.path.join(mount_point, name)
                if sha256_file(mounted) != info["sha256"]:
                    failures.append("%s 挂载内容与生成器不一致" % name)
                else:
                    print("ok   mount %s bytes match (%s)" % (name, mount_point))
        print("ok   mount-vs-cli %s (%s)" % (key, mount_point))


def check_exit_codes(failures):
    """退出码契约：verify 发现结构问题必须返回 1，健全映像返回 0。

    此前 verify 恒返回 0，脚本与 CI 无法据此判定体检失败。
    """
    good = subprocess.run(
        ["moon", "run", "--target", TARGET, "cmd/main", "--", "verify", "tools/corpus/minimal.iso"],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    if good.returncode != 0:
        failures.append("verify 对健全映像应返回 0，实际 %d" % good.returncode)

    # 把根目录首条记录的长度字节改成 255：目录记录会被静默吞掉，verify 必须报错
    with open(os.path.join(ROOT, "tools", "corpus", "minimal.iso"), "rb") as f:
        data = bytearray(f.read())
    pvd = 16 * 2048
    root_extent = int.from_bytes(data[pvd + 158:pvd + 162], "little")
    data[root_extent * 2048] = 255
    tmpdir = tempfile.mkdtemp(prefix="mooniso-exit-")
    try:
        broken = os.path.join(tmpdir, "broken.iso")
        with open(broken, "wb") as f:
            f.write(data)
        bad = subprocess.run(
            ["moon", "run", "--target", TARGET, "cmd/main", "--", "verify", broken],
            cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        if bad.returncode != 1:
            failures.append("verify 对损坏映像应返回 1，实际 %d" % bad.returncode)
        else:
            print("ok   verify exit code (sound=0, broken=1)")
        bad_ls = subprocess.run(
            ["moon", "run", "--target", TARGET, "cmd/main", "--", "ls", broken, "/"],
            cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        if bad_ls.returncode != 1:
            failures.append(
                "ls 对损坏目录记录应返回 1，实际 %d" % bad_ls.returncode
            )
        else:
            print("ok   ls 对损坏目录记录返回 1（不再静默空列表）")
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


def check_extract_tolerance(failures):
    """解压容错：一个坏文件名不能让整棵导出作废。

    构造超长文件名（各宿主 NAME_MAX 都是 255，必然落盘失败），
    extract-all 应当只跳过它，其余成员照常导出。
    """
    with open(os.path.join(ROOT, "tools", "corpus", "minimal.iso"), "rb") as f:
        data = bytearray(f.read())
    pvd = 16 * 2048
    root_extent = int.from_bytes(data[pvd + 158:pvd + 162], "little")
    root_size = int.from_bytes(data[pvd + 166:pvd + 170], "little")
    at = root_extent * 2048
    end = at + root_size
    patched = False
    while at < end:
        length = data[at]
        if length == 0:
            at = (at // 2048 + 1) * 2048
            continue
        if length < 34:
            break
        name_len = data[at + 32]
        if name_len > 2 and not patched:
            # d-string：首字节压缩标识 8（Latin-1），其余是名字字节
            body = name_len - 1
            data[at + 33] = 0x08
            for k in range(body):
                data[at + 34 + k] = 0x41
            patched = True
        at += length
    if not patched:
        failures.append("未能构造超长文件名的测试映像")
        return
    tmpdir = tempfile.mkdtemp(prefix="mooniso-tolerate-")
    try:
        broken = os.path.join(tmpdir, "broken.iso")
        with open(broken, "wb") as f:
            f.write(data)
        out_dir = os.path.join(tmpdir, "out")
        os.makedirs(out_dir)
        proc = subprocess.run(
            ["moon", "run", "--target", TARGET, "cmd/main", "--", "extract-all", broken, out_dir],
            cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        written = 0
        for _root, _dirs, files in os.walk(out_dir):
            written += len(files)
        if written == 0:
            failures.append("extract-all 遇到坏文件名后整棵中止（落盘 0 个文件）")
        elif "failed" not in proc.stdout:
            failures.append("extract-all 未汇报 failed 计数: %s" % proc.stdout.strip()[:80])
        else:
            print("ok   extract-all 跳过坏文件名后仍导出其余成员（%d 个）" % written)
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)
def main():
    # 先解析参数再跑检查：--target 必须在任何 run_cli 之前生效，
    # 否则所有对拍都会落回默认后端，换了后端却毫无察觉。
    global TARGET
    argv = sys.argv[1:]
    rest = []
    i = 0
    while i < len(argv):
        if argv[i] == "--target" and i + 1 < len(argv):
            TARGET = argv[i + 1]
            i += 2
            continue
        rest.append(argv[i])
        i += 1
    argv = rest
    valid = ("wasm", "wasm-gc", "js", "native", "llvm")
    if TARGET not in valid:
        print("ERROR\t非法 --target：%s（可选 %s）" % (TARGET, ", ".join(valid)))
        sys.exit(2)
    print("target=%s" % TARGET)
    failures = []
    check_outputs(failures)
    check_extract(failures)
    check_error_paths(failures)
    check_level_validation(failures)
    check_boot_info_table(failures)
    check_exit_codes(failures)
    check_extract_tolerance(failures)
    mounts = {"minimal": None, "files": None}
    for i, arg in enumerate(argv):
        if arg == "--mount-point-minimal" and i + 1 < len(argv):
            mounts["minimal"] = argv[i + 1]
        if arg == "--mount-point-files" and i + 1 < len(argv):
            mounts["files"] = argv[i + 1]
    check_mount(failures, mounts)
    if failures:
        print("\n".join(failures))
        print("FAILED")
        sys.exit(1)
    print("ALL PASS")


if __name__ == "__main__":
    main()
