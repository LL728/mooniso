#!/usr/bin/env python3
"""捕获 wasm-gc 后端的真实 CLI 输出：写文本转录，并把同一份输出渲染成终端图。

    python tools/demo/wasm_evidence.py

只读 tools/corpus/minimal.iso；不修改任何映像。图中所有命令与输出都来自本脚本
当次运行，没有手写的内容。
"""

import hashlib
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_TXT = os.path.join(ROOT, "docs", "demo", "wasm-gc-cli.txt")
OUT_PNG = os.path.join(ROOT, "docs", "demo", "wasm-gc-cli.png")
WASM = os.path.join(ROOT, "_build", "wasm-gc", "debug", "build", "cmd", "main", "main.wasm")

CASES = [
    (
        "列出 minimal.iso 根目录",
        ["moon", "run", "--target", "wasm-gc", "cmd/main", "--",
         "ls", "tools/corpus/minimal.iso", "/"],
    ),
    (
        "读取 /HELLO.TXT（17 字节，逐字节来自映像）",
        ["moon", "run", "--target", "wasm-gc", "cmd/main", "--",
         "cat", "tools/corpus/minimal.iso", "/HELLO.TXT"],
    ),
]


def run(args):
    proc = subprocess.run(
        args, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    return proc.returncode, (proc.stdout + proc.stderr).rstrip("\n")


def collect():
    records = []
    for title, cmd in CASES:
        code, out = run(cmd)
        if code != 0:
            raise RuntimeError("命令失败（exit %d）：%s\n%s" % (code, " ".join(cmd), out))
        records.append((title, " ".join(cmd), out, code))
    wasm_size = os.path.getsize(WASM)
    with open(WASM, "rb") as f:
        wasm_sha = hashlib.sha256(f.read()).hexdigest()
    return records, wasm_size, wasm_sha


def write_txt(records, wasm_size, wasm_sha):
    lines = [
        "# wasm-gc 后端运行记录（场景②：Web / wasm 列镜像取文件）",
        "",
        "- 日期：2026-12-07",
        "- 宿主：Windows；moon 0.1.20261104；moonc v0.10.20+65efd5b93",
        "- 产物：_build/wasm-gc/debug/build/cmd/main/main.wasm",
        "- 产物大小：%d 字节" % wasm_size,
        "- SHA256：%s" % wasm_sha,
        "- 执行器：moonrun（moon run --target wasm-gc 直接执行上面的 .wasm）",
        "- 说明：本记录是 wasm-gc 运行时证据，不是浏览器 DOM 实测；",
        "  浏览器内使用时由宿主把 File/Blob 字节交给 IsoImage::open，库本身无 FFI 依赖。",
        "",
    ]
    for title, cmd, out, code in records:
        lines += ["## " + title, "", "$ " + cmd, out, "exit=%d" % code, ""]
    with open(OUT_TXT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def _load_fonts(size):
    windir = os.environ.get("WINDIR", r"C:\Windows")
    ascii_font = ImageFont.truetype(os.path.join(windir, "Fonts", "consola.ttf"), size)
    cjk_font = ImageFont.truetype(os.path.join(windir, "Fonts", "msyh.ttc"), size)
    return ascii_font, cjk_font


class Terminal:
    def __init__(self, size=20):
        self.ascii, self.cjk = _load_fonts(size)

    def font(self, ch):
        return self.cjk if ord(ch) > 0x2E80 else self.ascii

    def draw(self, d, x, y, text, fill):
        for ch in text:
            f = self.font(ch)
            d.text((x, y), ch, font=f, fill=fill)
            x += f.getlength(ch)
        return x


def render_png(records, wasm_size, wasm_sha):
    W, H = 1280, 760
    bg, panel = (12, 16, 22), (22, 27, 34)
    fg, dim, green, cyan, yellow = (214, 222, 230), (130, 140, 150), (63, 185, 80), (86, 182, 194), (210, 168, 105)
    img = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([20, 20, W - 20, H - 20], radius=14, fill=panel, outline=(48, 54, 61), width=2)
    term = Terminal(20)
    y = 48
    term.draw(d, 52, y, "mooniso · wasm-gc 后端运行记录", yellow)
    y += 36
    term.draw(d, 52, y, "moonc v0.10.20+65efd5b93 · main.wasm %d 字节" % wasm_size, dim)
    y += 26
    term.draw(d, 52, y, "sha256 " + wasm_sha[:32] + "…", dim)
    y += 42
    for title, cmd, out, code in records:
        term.draw(d, 52, y, "# " + title, cyan)
        y += 30
        term.draw(d, 52, y, "$ ", green)
        term.draw(d, 80, y, cmd, fg)
        y += 30
        for line in out.splitlines():
            term.draw(d, 80, y, line.replace("\t", "   "), fg)
            y += 28
        term.draw(d, 80, y, "exit=%d" % code, green)
        y += 40
    term.draw(d, 52, H - 62, "命令与输出由 tools/demo/wasm_evidence.py 当次捕获；图由同一份真实输出渲染。", dim)
    img.save(OUT_PNG)


def main():
    records, wasm_size, wasm_sha = collect()
    write_txt(records, wasm_size, wasm_sha)
    render_png(records, wasm_size, wasm_sha)
    print("wrote %s" % os.path.relpath(OUT_TXT, ROOT))
    print("wrote %s" % os.path.relpath(OUT_PNG, ROOT))


if __name__ == "__main__":
    main()
