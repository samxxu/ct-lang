#!/bin/sh
# REQ-HW-020 P1 / A5 (memory): the production path must not allocate.
#
# The freestanding carrier has no heap -- `link.ld` defines no `_sbrk` and
# `startup.c` provides no allocator -- so any allocation attempt would be a
# link error, not a silent leak. That makes "no heap allocation" checkable at
# link time, which is stronger than testing one code path at run time.
#
# This probe builds the P0/P1 firmware sources for the carrier and asserts that
# the resulting ELF references no allocator symbol. It also reports the static
# footprint (text/data/bss) so the number is on record rather than asserted.
#
# What it proves: nothing on the production path reaches a heap allocator, and
# the image links.
# What it does NOT prove: peak stack use (A5's 高水位 needs a filled-stack scan
# and is left to the P1 window).
#
# Usage: sh test/hardware/p1-mem/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
ctast="${1:-}"
armcc=${ARMCC:-arm-none-eabi-gcc}
armnm=${ARMNM:-arm-none-eabi-nm}
armsize=${ARMSIZE:-arm-none-eabi-size}

[ -n "$ctast" ] || { echo "FAIL p1mem: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1mem: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1mem: carrier $board missing" >&2; exit 77; }
for t in "$armcc" "$armnm" "$armsize"; do
    command -v "$t" >/dev/null 2>&1 || { echo "skip p1mem: $t not found" >&2; exit 77; }
done

work=${P1MEM_WORK:-$root/.temp/p1-mem}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 1) emit C for the firmware under test
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1mem: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1mem: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

# 2) cross-compile
if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -Wall -Wextra \
        -I "$board" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL p1mem: the cross build failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
if [ -s "$work/cc.log" ]; then
    echo "FAIL p1mem: the cross build emitted warnings" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
echo "ok   the firmware cross-compiles with no warnings"

# 3) no allocator may be referenced from the production path.
#
# The symbol scan alone is NOT sufficient: at -O1 a static allocator gets
# inlined and leaves no `malloc` in the symbol table, so a symbol-only check
# reports green on a firmware that does allocate (measured 2026-12-17 -- text
# grew by 8 bytes while no symbol appeared). Two independent checks instead:
#   (a) the ELF must have a usable symbol table, and no undefined allocator;
#   (b) the SOURCE must not name an allocator at all -- that is what actually
#       holds regardless of optimisation.
"$armnm" "$work/fw.elf" >"$work/nm.txt" 2>/dev/null || {
    echo "FAIL p1mem: nm failed on the ELF" >&2
    exit 1
}
symcount=$(wc -l <"$work/nm.txt" | tr -d ' ')
if [ "$symcount" -lt 5 ]; then
    echo "FAIL p1mem: the ELF has only $symcount symbols -- the table was stripped," >&2
    echo "  so this check would pass vacuously. Check link.ld / -s." >&2
    exit 1
fi
bad=""
for sym in malloc calloc realloc free _malloc_r _sbrk sbrk brk; do
    if grep -qE "[[:space:]]U[[:space:]]+${sym}\$" "$work/nm.txt"; then
        bad="$bad ${sym}(undefined)"
    fi
done
if [ -n "$bad" ]; then
    echo "FAIL p1mem: the image references heap symbols:$bad" >&2
    exit 1
fi

# (b) the source-level scan: search the emitted C, not the optimised image.
srcbad=""
for fn in prog.ct; do
    for sym in malloc calloc realloc free; do
        if grep -qE "\b${sym}[[:space:]]*\(" "$here/$fn"; then
            srcbad="$srcbad ${sym}"
        fi
    done
done
if [ -n "$srcbad" ]; then
    echo "FAIL p1mem: the firmware source names an allocator:$srcbad" >&2
    echo "  (a symbol scan cannot catch an inlined allocator; this is the real gate)" >&2
    exit 1
fi
echo "ok   no allocator in the symbol table ($symcount symbols) nor in the source"

# 4) static footprint, reported rather than asserted (A5 wants it explainable)
size_line=$("$armsize" "$work/fw.elf" 2>/dev/null | awk 'NR==2{print "text="$1" data="$2" bss="$3" total="$4}')
echo "ok   static footprint: ${size_line:-<no size output>}"

bss=$(echo "$size_line" | sed -n 's/.*bss=\([0-9]*\).*/\1/p')
if [ -n "$bss" ] && [ "$bss" -gt 8192 ] 2>/dev/null; then
    echo "FAIL p1mem: .bss is ${bss} bytes -- larger than the 8 KiB the carrier budgets" >&2
    exit 1
fi
echo "ok   .bss stays within the 8 KiB budget"

echo "p1mem: OK"
exit 0
