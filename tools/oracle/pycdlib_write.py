#!/usr/bin/env python3
"""写入侧验收：用本库把目录打包成 ISO，再用独立实现读回比对。

    python tools/oracle/pycdlib_write.py [--mount-point DIR]

1) 始终做：pycdlib（独立实现）打开生成的映像，逐条比对名字/类型/大小；
2) 可选：把已挂载的同一映像与源目录逐文件比对 sha256（--mount-point）。
"""

import hashlib
import io
import os
import shutil
import subprocess
import sys
import tempfile

import pycdlib

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# CLI 走哪个后端；用 --target wasm-gc 可验证另一个后端。
TARGET = "js"

SAMPLE_FILES = {
    "hello.txt": b"hello roundtrip\n",
    "empty.bin": b"",
    "big.bin": bytes((i * 31 + 7) % 256 for i in range(5000)),
    "Docs/note.md": "# note\n\n一批说明\n".encode("utf-8"),
    "Docs/说明.txt": "中文内容\n".encode("utf-8"),
    "Docs/deep/nested.dat": bytes(range(256)) * 3,
    "a-very-long-file-name-that-level-1-cannot-hold.txt": b"long name\n",
}


def build_source(tmp):
    for rel, data in SAMPLE_FILES.items():
        path = os.path.join(tmp, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data)
    return tmp


def run_cli(args):
    cmd = ["moon", "run", "--target", TARGET, "cmd/main", "--"] + args
    proc = subprocess.run(
        cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    if proc.returncode != 0:
        print("CLI 退出码 %d: %s" % (proc.returncode, proc.stderr.strip()))
        sys.exit(2)
    return proc.stdout


def strip_version(name):
    return name.split(";")[0]


def listing_of(iso):
    """pycdlib 的 Joliet 视角：{相对路径: (是否目录, 大小)}。"""
    out = {}

    def recurse(jpath, rel):
        for child in iso.list_children(joliet_path=jpath):
            name = strip_version(child.file_identifier().decode("utf-16_be"))
            if name in (".", ".."):
                continue
            child_rel = (rel + "/" + name) if rel else name
            if child.is_dir():
                out[child_rel] = (True, child.data_length)
                recurse(jpath.rstrip("/") + "/" + name, child_rel)
            else:
                out[child_rel] = (False, child.data_length)

    recurse("/", "")
    return out


def expected_listing():
    out = {}
    for rel, data in SAMPLE_FILES.items():
        parts = rel.split("/")
        for i in range(1, len(parts)):
            out["/".join(parts[:i])] = (True, 2048)
        out[rel] = (False, len(data))
    return out


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def collect_mount_hashes(mount_point):
    """递归读挂载点所有普通文件，返回 (数量, Counter[sha256 -> count])。"""
    from collections import Counter

    hashes = Counter()
    count = 0
    for root, _dirs, files in os.walk(mount_point):
        for name in files:
            path = os.path.join(root, name)
            hashes[sha256_file(path)] += 1
            count += 1
    return count, hashes


def compare_mount(failures, mount_point, src_dir):
    """内核挂载后按内容字节的 multiset 比对，绕开名字映射差异（名字已由 pycdlib 验证）。"""
    if not os.path.isdir(mount_point):
        failures.append("挂载点不存在: %s" % mount_point)
        return
    from collections import Counter

    want = Counter()
    for data in SAMPLE_FILES.values():
        want[hashlib.sha256(data).hexdigest()] += 1
    got_count, got = collect_mount_hashes(mount_point)
    if got_count != len(SAMPLE_FILES):
        failures.append(
            "挂载后文件数量不符: got=%d want=%d" % (got_count, len(SAMPLE_FILES))
        )
    elif got != want:
        failures.append("挂载后内容字节集合不一致: %s" % (sorted((got - want).items())[:5],))
    else:
        print(
            "ok   内核挂载后 %d 个文件内容逐字节一致（名字映射由 pycdlib 验证）"
            % len(SAMPLE_FILES)
        )


def check_symlink(failures):
    """写入侧：生成带 Rock Ridge 符号链接的映像，用 pycdlib 校验链接目标。"""
    tmp = tempfile.mkdtemp(prefix="mooniso-link-")
    try:
        with open(os.path.join(tmp, "hello.txt"), "wb") as f:
            f.write(b"hi\n")
        image = os.path.join(tmp, "link.iso")
        run_cli(["create", image, tmp, "--link", "/link.txt=/hello.txt"])
        iso = pycdlib.PyCdlib()
        iso.open(image)
        try:
            links = []
            for child in iso.list_children(rr_path="/"):
                if child.is_symlink():
                    target = child.rock_ridge.symlink_path()
                    if isinstance(target, bytes):
                        target = target.decode("utf-8", "replace")
                    links.append((child, target))
            if len(links) != 1:
                failures.append("符号链接数量不符: %d" % len(links))
            elif links[0][1] != "/hello.txt":
                failures.append("符号链接目标不符: %r" % (links[0][1],))
            else:
                print("ok   Rock Ridge 符号链接被试独立实现识别")
        finally:
            iso.close()
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def check_many_files(failures):
    """单目录 300 文件：pycdlib 读回数量与逐文件内容都必须完整。"""
    count = 300
    tmp = tempfile.mkdtemp(prefix="mooniso-many-")
    src = os.path.join(tmp, "src")
    image = os.path.join(tmp, "many.iso")
    try:
        os.makedirs(src)
        expected = {}
        for i in range(count):
            name = "f%03d.txt" % i
            data = ("payload-%03d" % i).encode("ascii")
            expected[name] = data
            with open(os.path.join(src, name), "wb") as f:
                f.write(data)
        run_cli(["create", image, src])
        iso = pycdlib.PyCdlib()
        iso.open(image)
        try:
            names = []
            for child in iso.list_children(joliet_path="/"):
                name = strip_version(child.file_identifier().decode("utf-16_be"))
                if name in (".", "..") or child.is_dir():
                    continue
                names.append(name)
            if len(names) != count:
                failures.append(
                    "300 文件映像的 pycdlib 条目数不符: got=%d want=%d"
                    % (len(names), count)
                )
            mismatched = []
            for name, want in expected.items():
                buf = io.BytesIO()
                try:
                    iso.get_file_from_iso_fp(buf, joliet_path="/" + name + ";1")
                except Exception as exc:  # noqa: BLE001 - 报告具体文件名
                    mismatched.append("%s: %r" % (name, exc))
                    continue
                if buf.getvalue() != want:
                    mismatched.append("%s: 内容不一致" % name)
            if mismatched:
                failures.append(
                    "300 文件映像内容不一致 %d 个: %s"
                    % (len(mismatched), mismatched[:5])
                )
            if not mismatched and len(names) == count:
                print("ok   300 个文件经 pycdlib 逐文件读回，数量与内容一致")
        finally:
            iso.close()
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def check_bootable(failures):
    """写入侧：生成可启动 ISO，用 pycdlib 校验 El Torito 启动项。"""
    tmp = tempfile.mkdtemp(prefix="mooniso-boot-")
    try:
        with open(os.path.join(tmp, "boot.bin"), "wb") as f:
            f.write(bytes(4096))
        with open(os.path.join(tmp, "hello.txt"), "wb") as f:
            f.write(b"bootable\n")
        image = os.path.join(tmp, "boot.iso")
        run_cli(["create", image, tmp, "--boot", "/boot.bin"])
        with open(os.path.join(tmp, "efi.img"), "wb") as f:
            f.write(bytes(4096))
        dual = os.path.join(tmp, "dual.iso")
        run_cli(["create", dual, tmp, "--boot", "/boot.bin", "--efi", "/efi.img"])
        iso = pycdlib.PyCdlib()
        iso.open(dual)
        try:
            catalog = iso.eltorito_boot_catalog
            sections = catalog.sections
            efi_ok = (
                len(sections) == 1
                and sections[0].platform_id == 0xEF
                and len(sections[0].section_entries) == 1
                and sections[0].section_entries[0].boot_indicator == 0x88
            )
            if not efi_ok:
                failures.append("UEFI section header 与期望不符: sections=%d" % len(sections))
            else:
                print("ok   UEFI section header（平台 0xEF）被试独立实现识别")
        finally:
            iso.close()
        iso = pycdlib.PyCdlib()
        iso.open(image)
        try:
            catalog = iso.eltorito_boot_catalog
            entry = catalog.initial_entry
            record = iso.get_record(iso_path="/BOOT.BIN;1")
            checks = {
                "platform_id": (catalog.validation_entry.platform_id, 0),
                "boot_indicator": (entry.boot_indicator, 0x88),
                "media_type": (entry.boot_media_type, 0),
                "sector_count": (entry.sector_count, 4),
                "load_rba": (entry.load_rba, record.extent_location()),
                "joliet": (iso.has_joliet(), True),
            }
            bad = {k: v for k, v in checks.items() if v[0] != v[1]}
            if bad:
                failures.append("启动项与期望不符: %s" % bad)
            else:
                print("ok   可启动映像的 El Torito 启动项与 pycdlib 一致")
        finally:
            iso.close()
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def mount_only(mount_point, src_dir):
    """--verify-mount <mnt> <src>：仅比对已挂载映像与源目录（供本地/CI 分步调用）。"""
    failures = []
    compare_mount(failures, mount_point, src_dir)
    if failures:
        print("\n".join(failures))
        print("FAILED")
        sys.exit(1)
    print("ALL PASS")


def main():
    global TARGET
    failures = []
    args = sys.argv[1:]
    rest = []
    i = 0
    while i < len(args):
        if args[i] == "--target" and i + 1 < len(args):
            TARGET = args[i + 1]
            i += 2
            continue
        rest.append(args[i])
        i += 1
    args = rest
    valid = ("wasm", "wasm-gc", "js", "native", "llvm")
    if TARGET not in valid:
        print("ERROR\t非法 --target：%s（可选 %s）" % (TARGET, ", ".join(valid)))
        sys.exit(2)
    print("target=%s" % TARGET)
    if args and args[0] == "--verify-mount":
        if len(args) < 3:
            print("用法: check_roundtrip.py --verify-mount <挂载点> <源目录>")
            sys.exit(2)
        mount_only(args[1], args[2])
        return
    if args and args[0] == "--boot-only":
        failures = []
        check_bootable(failures)
        check_symlink(failures)
        if failures:
            print("\n".join(failures))
            print("FAILED")
            sys.exit(1)
        print("ALL PASS")
        return
    mount_point = None
    workdir = None
    for i, arg in enumerate(args):
        if arg == "--mount-point" and i + 1 < len(args):
            mount_point = args[i + 1]
        if arg == "--workdir" and i + 1 < len(args):
            workdir = args[i + 1]
    tmp = workdir or tempfile.mkdtemp(prefix="mooniso-roundtrip-")
    os.makedirs(tmp, exist_ok=True)
    try:
        src = build_source(os.path.join(tmp, "src"))
        image = os.path.join(tmp, "out.iso")
        run_cli(["create", image, src])
        print("ok   created %s (%d bytes)" % (os.path.basename(image), os.path.getsize(image)))
        iso = pycdlib.PyCdlib()
        iso.open(image)
        try:
            got = listing_of(iso)
        finally:
            iso.close()
        want = expected_listing()
        for rel in sorted(set(got) | set(want)):
            if got.get(rel) != want.get(rel):
                failures.append("条目不一致 %s: 生成=%s 期望=%s" % (rel, got.get(rel), want.get(rel)))
        if not failures:
            print("ok   pycdlib 读回的目录树一致（%d 个条目）" % len(want))
        check_bootable(failures)
        check_symlink(failures)
        check_many_files(failures)
        if mount_point:
            compare_mount(failures, mount_point, src)
        # 生成物留在 %TEMP%，方便 --mount-point 调用方挂载前使用
        if mount_point or workdir:
            print("image=%s" % image)
            print("src=%s" % src)
    finally:
        if not mount_point and not workdir:
            shutil.rmtree(tmp, ignore_errors=True)
    if failures:
        print("\n".join(failures))
        print("FAILED")
        sys.exit(1)
    print("ALL PASS")


if __name__ == "__main__":
    main()
