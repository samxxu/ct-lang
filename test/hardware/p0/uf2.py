#!/usr/bin/env python3
"""Pack an RP2040 flash image into UF2, and refuse to emit a malformed one.

`picotool` would do this, but the verified ARM container does not carry it, so
the packing is done here. The format is fixed and small; the checks below make
a silent corruption fail loudly instead of producing an image the bootloader
quietly rejects.

Usage: uf2.py <input.bin> <output.uf2>
Exit:  0 written and verified, 1 malformed input or write failure.
"""
import struct
import sys

MAGIC0 = 0x0A324655
MAGIC1 = 0x9E5D5157
MAGIC_END = 0x0AB16F30
FLAG_FAMILY_ID = 0x00002000
RP2040_FAMILY = 0xE48BFF56
FLASH_BASE = 0x10000000
BLOCK = 256


def main(argv):
    if len(argv) != 3:
        print("usage: uf2.py <input.bin> <output.uf2>")
        return 1
    src, dst = argv[1], argv[2]

    try:
        with open(src, "rb") as f:
            data = f.read()
    except OSError as e:
        print("cannot read %s: %s" % (src, e))
        return 1

    if not data:
        print("input is empty: %s" % src)
        return 1
    if len(data) > 16 * 1024 * 1024:
        # RP2040 has 2 MiB of flash; a larger image means the wrong binary.
        print("input too large for RP2040 flash: %d bytes" % len(data))
        return 1

    nblocks = (len(data) + BLOCK - 1) // BLOCK
    out = bytearray()
    for i in range(nblocks):
        chunk = data[i * BLOCK:(i + 1) * BLOCK]
        chunk += b"\x00" * (BLOCK - len(chunk))
        out += struct.pack(
            "<IIIIIIII",
            MAGIC0,
            MAGIC1,
            FLAG_FAMILY_ID,
            FLASH_BASE + i * BLOCK,
            BLOCK,
            i,
            nblocks,
            RP2040_FAMILY,
        )
        out += chunk
        out += struct.pack("<I", MAGIC_END)

    try:
        with open(dst, "wb") as f:
            f.write(out)
    except OSError as e:
        print("cannot write %s: %s" % (dst, e))
        return 1

    verify = open(dst, "rb").read()
    bad = check(verify, nblocks)
    if bad:
        print("malformed UF2: %s" % bad)
        return 1
    print("uf2: %d block(s), %d bytes" % (nblocks, len(out)))
    return 0


def check(buf, nblocks):
    """Return a description of the first structural problem, or ''."""
    for i in range(nblocks):
        off = i * (32 + BLOCK + 4)
        if len(buf) < off + 32 + BLOCK + 4:
            return "block %d truncated" % i
        m0, m1, flags, addr, size, seq, total, family = struct.unpack(
            "<IIIIIIII", buf[off:off + 32])
        if m0 != MAGIC0 or m1 != MAGIC1:
            return "block %d has a bad header magic" % i
        if (flags & FLAG_FAMILY_ID) == 0:
            return "block %d does not carry a family id" % i
        if family != RP2040_FAMILY:
            return "block %d family %08X is not RP2040" % (i, family)
        if size != BLOCK:
            return "block %d payload size %d" % (i, size)
        if seq != i:
            return "block %d has sequence %d" % (i, seq)
        if total != nblocks:
            return "block %d says %d blocks, expected %d" % (i, total, nblocks)
        if addr != FLASH_BASE + i * BLOCK:
            return "block %d targets %08X, expected %08X" % (
                i, addr, FLASH_BASE + i * BLOCK)
        if struct.unpack("<I", buf[off + 32 + BLOCK:off + 36 + BLOCK])[0] != MAGIC_END:
            return "block %d has a bad tail magic" % i
    if len(buf) != nblocks * (32 + BLOCK + 4):
        return "trailing bytes after the last block"
    return ""


if __name__ == "__main__":
    sys.exit(main(sys.argv))
