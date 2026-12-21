#!/usr/bin/env bash
# SH-221: high bytes must not make the line checksum negative.
set -u
root=$(cd -- "$(dirname -- "$0")/../../.." && pwd)
CT=${1:-$root/ct}
work=$(mktemp -d "${TMPDIR:-/tmp}/sh221.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
circ=$root/test/hardware/p1-logic
mkdir -p "$work/out"
if ! ( cd "$root" && CT_CORE_DIR="$root/lib/core" "$CT" build --emit-c -I "$circ" \
        "$circ/sh221_highbyte.ct" -o "$work/out" ) >"$work/hb.log" 2>&1; then
    echo "FAIL sh221: the fixture does not compile" >&2
    sed -n '1,3p' "$work/hb.log" >&2
    exit 1
fi
if ! cc -std=c99 -I "$work/out" "$work/out"/*.c -o "$work/hb" >"$work/cc.log" 2>&1; then
    echo "FAIL sh221: the generated C does not build" >&2
    sed -n '1,3p' "$work/cc.log" >&2
    exit 1
fi
out=$("$work/hb")
# 0xFF + 0xFF = 510 via unsigned widening; 510 % 10 = 0 => 'L2:0'.
if [ "$out" = "R L2:0" ]; then
    echo "ok   high bytes sum without going negative ($out)"
    exit 0
fi
echo "FAIL sh221: expected 'R L2:0', got '$out'" >&2
exit 1
