#!/usr/bin/env python3
"""Pack an RP2040 flash image into UF2, and refuse to emit a malformed one.

`picotool` would do this, but the verified ARM container does not carry it, so
the packing is done here.

**Geometry (fixed by the UF2 spec, not a choice)**: every block is exactly
512 bytes -- 32 bytes of header, 476 bytes of payload, 4 bytes of tail magic.
An earlier version of this file used 32+256+4 and produced a 292-byte block,
which no bootloader accepts; the checker below shared the same wrong constant,
so it verified its own bad output. The constants now come from one place and
the block size is asserted.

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

BLOCK_TOTAL = 512          # UF2 fixed block size
HEADER = 32
TAIL = 4
PAYLOAD = BLOCK_TOTAL - HEADER - TAIL          # 476

assert PAYLOAD == 476, "UF2 payload must be 476 bytes"


def pack(data):
    """Return the UF2 byte string for `data`."""
    nblocks = (len(data) + PAYLOAD - 1) // PAYLOAD
    out = bytearray()
    for i in range(nblocks):
        chunk = data[i * PAYLOAD:(i + 1) * PAYLOAD]
        chunk += b"\x00" * (PAYLOAD - len(chunk))
        out += struct.pack(
            "<IIIIIIII",
            MAGIC0,
            MAGIC1,
            FLAG_FAMILY_ID,
            FLASH_BASE + i * PAYLOAD,
            PAYLOAD,
            i,
            nblocks,
            RP2040_FAMILY,
        )
        out += chunk
        out += struct.pack("<I", MAGIC_END)
    return bytes(out), nblocks


def check(buf, nblocks):
    """Return a description of the first structural problem, or ''."""
    if len(buf) != nblocks * BLOCK_TOTAL:
        return "size %d is not %d x %d" % (len(buf), nblocks, BLOCK_TOTAL)
    for i in range(nblocks):
        off = i * BLOCK_TOTAL
        m0, m1, flags, addr, size, seq, total, family = struct.unpack(
            "<IIIIIIII", buf[off:off + HEADER])
        if m0 != MAGIC0 or m1 != MAGIC1:
            return "block %d has a bad header magic" % i
        if (flags & FLAG_FAMILY_ID) == 0:
            return "block %d does not carry a family id" % i
        if family != RP2040_FAMILY:
            return "block %d family %08X is not RP2040" % (i, family)
        if size != PAYLOAD:
            return "block %d payload size %d (expected %d)" % (i, size, PAYLOAD)
        if seq != i:
            return "block %d has sequence %d" % (i, seq)
        if total != nblocks:
            return "block %d says %d blocks, expected %d" % (i, total, nblocks)
        if addr != FLASH_BASE + i * PAYLOAD:
            return "block %d targets %08X, expected %08X" % (
                i, addr, FLASH_BASE + i * PAYLOAD)
        if struct.unpack("<I", buf[off + HEADER + PAYLOAD:off + BLOCK_TOTAL])[0] != MAGIC_END:
            return "block %d has a bad tail magic" % i
    return ""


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
        print("input too large for RP2040 flash: %d bytes" % len(data))
        return 1

    buf, nblocks = pack(data)
    bad = check(buf, nblocks)
    if bad:
        print("malformed UF2 (pre-write): %s" % bad)
        return 1

    try:
        with open(dst, "wb") as f:
            f.write(buf)
    except OSError as e:
        print("cannot write %s: %s" % (dst, e))
        return 1

    # Read it back: the file on disk must be what check() just approved.
    with open(dst, "rb") as f:
        back = f.read()
    bad = check(back, nblocks)
    if bad:
        print("malformed UF2 (post-write): %s" % bad)
        return 1

    print("uf2: %d block(s) x %d bytes, %d payload bytes, %d file bytes"
          % (nblocks, BLOCK_TOTAL, len(data), len(back)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
