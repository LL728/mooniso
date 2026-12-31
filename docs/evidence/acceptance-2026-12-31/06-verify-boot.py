#!/usr/bin/env python3
"""独立字节级核对 El Torito 多启动 section 与 boot info table。

用法：
    python 06-verify-boot.py <image.iso>

只做三件事，全部按 ECMA-119 / El Torito 1.0 规范直接读字节，不复用被测代码：
  1. PVD(块 16) → 根目录 → 各文件的 extent LBA 与长度（用来和启动目录对账）
  2. Boot Record Volume Descriptor → 启动目录：校验和、0x55AA、section 数量、平台标识、
     section header 的 0x91/0x90 标志、每个入口的加载 LBA 是否等于该文件在目录里的 extent
  3. BIOS 启动映像偏移 8 的 boot info table（56 字节）：bi_pvd / bi_file / bi_length /
     bi_csum，并按 32 位小端字求和验证 boot image（bi_csum 位置按 0 计）总和为 0

退出码：0 = 全部断言通过；1 = 有断言不成立；2 = 用法或结构错误。
"""

import struct
import sys

SECTOR = 2048


def fail(msg):
    print("FAIL  " + msg)
    sys.exit(1)


def le32(b, off):
    return struct.unpack("<I", b[off:off + 4])[0]


def u16(b, off):
    return struct.unpack("<H", b[off:off + 2])[0]


def words32_sum(data):
    total = 0
    for i in range(0, len(data) - 3, 4):
        total = (total + struct.unpack("<I", data[i:i + 4])[0]) & 0xFFFFFFFF
    return total


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    raw = open(sys.argv[1], "rb").read()
    blocks = len(raw) // SECTOR
    print("image = %s" % sys.argv[1])
    print("bytes = %d  sectors = %d" % (len(raw), blocks))

    def sector(n):
        return raw[n * SECTOR:(n + 1) * SECTOR]

    # 1) PVD
    pvd = sector(16)
    if pvd[1:6] != b"CD001":
        fail("块 16 不是 CD001 卷描述符")
    if pvd[0] != 1:
        fail("块 16 类型字段是 %d，不是主卷描述符(1)" % pvd[0])
    root = pvd[156:156 + 34]
    root_lba = le32(root, 2)
    root_len = le32(root, 10)
    print("PVD ok：volume_id=%r  volume_space=%d  root_lba=%d root_len=%d" % (
        pvd[40:40 + 32].decode("latin1").rstrip(), le32(pvd, 80), root_lba, root_len))

    # 根目录条目
    files = {}
    for i in range(root_len // SECTOR):
        d = raw[root_lba * SECTOR + i * SECTOR:root_lba * SECTOR + (i + 1) * SECTOR]
        off = 0
        while off < SECTOR:
            rec_len = d[off]
            if rec_len == 0:
                break
            name_len = d[off + 32]
            name = d[off + 33:off + 33 + name_len].decode("latin1")
            if name not in ("\x00", "\x01"):
                files[name.split(";")[0]] = (le32(d, off + 2), le32(d, off + 10))
            off += rec_len
    print("根目录条目：%s" % ", ".join("%s@LBA%d(%dB, 扇区数 %d)" % (
        k, v[0], v[1], (v[1] + SECTOR - 1) // SECTOR) for k, v in sorted(files.items())))

    # 2) Boot Record Volume Descriptor
    brvd = None
    for i in range(16, min(blocks, 64)):
        vd = sector(i)
        if vd[1:6] == b"CD001" and vd[0] == 0 and b"EL TORITO" in vd[7:39]:
            brvd = (i, vd)
            break
    if brvd is None:
        fail("没有 El Torito 启动记录卷描述符")
    cat_lba = le32(brvd[1], 0x47)
    print("BRVD 在块 %d，启动目录 LBA = %d" % (brvd[0], cat_lba))

    cat = raw[cat_lba * SECTOR:(cat_lba + 1) * SECTOR]
    # 校验和：16 个 16 位小端字之和为 0
    cks = sum(struct.unpack("<16H", cat[0:32])) & 0xFFFF
    print("validation entry：header_id=%d platform=0x%02X checksum16=%d(%s) 0x55AA=%s" % (
        cat[0], cat[1], cks, "ok" if cks == 0 else "BAD", cat[30:32].hex()))
    if cat[0] != 1 or cks != 0 or cat[30:32] != b"\x55\xaa":
        fail("validation entry 不合法")

    # 默认入口（BIOS）
    def entry(off):
        return dict(boot=cat[off], media=cat[off + 1], seg=u16(cat, off + 2),
                    sys=cat[off + 4], count=u16(cat, off + 6), lba=le32(cat, off + 8))

    default = entry(32)
    print("默认入口：boot_indicator=0x%02X media=0x%02X load_seg=0x%04X system=0x%02X "
          "sector_count=%d load_lba=%d" % (default["boot"], default["media"], default["seg"],
                                           default["sys"], default["count"], default["lba"]))
    if default["boot"] != 0x88:
        fail("默认入口 boot indicator 不是 0x88")

    # section headers
    off = 64
    sections = []
    while off + 32 <= SECTOR:
        hdr = cat[off]
        if hdr not in (0x90, 0x91):
            break
        platform = cat[off + 1]
        count = u16(cat, off + 2)
        ent = entry(off + 32)
        sections.append(dict(flag=hdr, platform=platform, count=count, ent=ent, off=off))
        off += 32 + 32 * count
    print("section 数量 = %d" % len(sections))
    for i, s in enumerate(sections, 1):
        print("  section %d：flag=0x%02X platform=0x%02X catalog_entries=%d "
              "boot_indicator=0x%02X load_lba=%d sector_count=%d" % (
                  i, s["flag"], s["platform"], s["count"], s["ent"]["boot"], s["ent"]["lba"],
                  s["ent"]["count"]))
    if not sections:
        fail("没有 section header")
    # 规范约定：0x90 = 后面还有 section header；0x91 = 这是最后一个 section header。
    # 与本仓库写入实现、以及 pycdlib 的解析校验（中间 section 必须是 0x90）一致。
    for i, s in enumerate(sections):
        want = 0x91 if i == len(sections) - 1 else 0x90
        if s["flag"] != want:
            fail("section %d 的 header id 是 0x%02X，应为 0x%02X" % (i + 1, s["flag"], want))
        if s["count"] != 1:
            fail("section %d 的 catalog entry 数不是 1" % (i + 1))

    # 平台标识：默认 BIOS 0x00，两个 UEFI 0xEF；总 section（含默认）= 3
    plats = [default["boot"] and cat[1]] + [s["platform"] for s in sections]
    print("默认平台 = 0x%02X；section 平台序列 = %s" % (
        cat[1], ["0x%02X" % p for p in plats[1:]]))
    if len(sections) != 2:
        fail("期望 2 个 section header（合计 3 个启动入口），实际 %d" % len(sections))
    if [s["platform"] for s in sections] != [0xEF, 0xEF]:
        fail("section 平台标识不是两个 0xEF")
    if cat[1] != 0x00:
        fail("默认入口平台标识不是 0x00(BIOS)")

    # 目录 extens 与启动目录对账
    names = ["BOOT.BIN", "EFI1.IMG", "EFI2.IMG"]
    for n in names:
        if n not in files:
            fail("根目录里找不到 %s" % n)
    pairs = [(names[0], default)] + [(names[i + 1], sections[i]["ent"]) for i in range(len(sections))]
    for name, e in pairs:
        lba, length = files[name]
        if e["lba"] != lba:
            fail("%s 的加载 LBA(%d) 与目录记录 extent(%d) 不一致" % (name, e["lba"], lba))
        want_sectors = (length + SECTOR - 1) // SECTOR
        if e["count"] < want_sectors:
            fail("%s 的 sector_count(%d) 小于文件实际扇区数(%d)" % (name, e["count"], want_sectors))
        print("  %s：目录 extent LBA=%d 长度=%dB；启动目录 load_lba=%d 一致，sector_count=%d ≥ %d" % (
            name, lba, length, e["lba"], e["count"], want_sectors))

    # 3) boot info table：只看 BIOS 启动映像
    lba, length = files["BOOT.BIN"]
    boot = raw[lba * SECTOR:lba * SECTOR + length]
    bi_pvd, bi_file, bi_len, bi_csum = struct.unpack("<4I", boot[8:24])
    print("boot info table（偏移 8，56 字节）：bi_pvd=%d bi_file=%d bi_length=%d bi_csum=0x%08X" % (
        bi_pvd, bi_file, bi_len, bi_csum))
    if bi_pvd != 16:
        fail("bi_pvd 不是 16")
    if bi_file != lba:
        fail("bi_file(%d) 不等于启动映像真实 LBA(%d)" % (bi_file, lba))
    if bi_len != length:
        fail("bi_length(%d) 不等于启动映像真实长度(%d)" % (bi_len, length))
    # 32 位小端字求和必须为 0（bi_csum 自身参与求和，这正是它取值 2^32-sum 的原因）
    s32 = words32_sum(boot)
    s16 = sum(struct.unpack("<%dH" % (len(boot) // 2), boot)) & 0xFFFF
    print("校验：32 位小端字求和(bi_csum 参与) = 0x%08X (%s)；16 位字求和 = 0x%04X" % (
        s32, "ok" if s32 == 0 else "BAD", s16))
    if s32 != 0:
        fail("boot info table 的 32 位字求和不为 0")
    print("ALL PASS：3 个启动入口（1 BIOS + 2 UEFI section）、校验和、boot info table 均与独立解析一致")
    return 0


if __name__ == "__main__":
    sys.exit(main())
