#!/bin/sh
# Self-test for uf2.py: the packer once wrote 292-byte blocks (32+256+4) and the
# checker shared the same constant, so it verified its own malformed output. A
# bootloader rejects such a file, so this pins the geometry independently of the
# module's own constants.
#
# Usage: sh test/hardware/p0/uf2_selftest.sh
# Exit: 0 pass, 1 fail.
set -u
here=$(cd -- "$(dirname -- "$0")" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/uf2st.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL uf2st: $1" >&2; }

# A payload that is not a multiple of 476, so the last block must be padded.
pad=1000
head -c "$pad" /dev/zero >"$work/in.bin"

if ! python3 "$here/uf2.py" "$work/in.bin" "$work/out.uf2" >"$work/log" 2>&1; then
    bad "uf2.py failed: $(cat "$work/log")"
    echo "uf2_selftest: $fail failure(s)" >&2
    exit 1
fi

size=$(wc -c <"$work/out.uf2" | tr -d ' ')
nblocks=$(( (pad + 475) / 476 ))

# 1) every block is exactly 512 bytes (the spec, not the module's constant).
if [ $((size % 512)) -eq 0 ]; then
    ok "the file is a whole number of 512-byte blocks"
else
    bad "file size $size is not a multiple of 512 (blocks are 292 bytes again?)"
fi
if [ "$size" -eq $((nblocks * 512)) ]; then
    ok "$pad payload bytes pack into $nblocks blocks of 512 ($size bytes)"
else
    bad "expected $((nblocks * 512)) bytes, got $size"
fi

# 2) the header's payload size field is 476 and the sequence/count line up.
if python3 - "$work/out.uf2" <<'PY'
import struct, sys
d = open(sys.argv[1], "rb").read()
n = len(d) // 512
for i in range(n):
    o = i * 512
    m0, m1, fl, addr, size, seq, tot, fam = struct.unpack("<IIIIIIII", d[o:o+32])
    tail = struct.unpack("<I", d[o+508:o+512])[0]
    assert m0 == 0x0A324655 and m1 == 0x9E5D5157, "header magic %d" % i
    assert tail == 0x0AB16F30, "tail magic %d" % i
    assert size == 476, "payload size %d at block %d" % (size, i)
    assert seq == i and tot == n, "seq/count at block %d" % i
    assert fam == 0xE48BFF56, "family at block %d" % i
    assert addr == 0x10000000 + i * 476, "addr at block %d" % i
PY
then
    ok "all $nblocks blocks have 476-byte payloads and correct sequence/address"
else
    bad "block geometry is wrong"
fi

# 3) NEGATIVE: a 292-byte-block file (the old bug) must be rejected by check().
python3 - "$work/bad.uf2" <<'PY'
import struct, sys
data = b"\x00" * 500
out = bytearray()
for i in range(2):
    chunk = data[i*256:(i+1)*256].ljust(256, b"\x00")
    out += struct.pack("<IIIIIIII", 0x0A324655, 0x9E5D5157, 0x00002000,
                       0x10000000 + i*256, 256, i, 2, 0xE48BFF56)
    out += chunk + struct.pack("<I", 0x0AB16F30)
open(sys.argv[1], "wb").write(out)
PY
if python3 - "$here/uf2.py" "$work/bad.uf2" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("u", sys.argv[1])
u = importlib.util.module_from_spec(spec); spec.loader.exec_module(u)
buf = open(sys.argv[2], "rb").read()
err = u.check(buf, len(buf) // u.BLOCK_TOTAL)
sys.exit(0 if err else 1)
PY
then
    ok "a 292-byte-block file is rejected"
else
    bad "a 292-byte-block file was accepted (the old bug is back)"
fi

if [ "$fail" -eq 0 ]; then echo "uf2_selftest: OK"; exit 0; fi
echo "uf2_selftest: $fail failure(s)" >&2
exit 1
