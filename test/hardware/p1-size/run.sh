#!/bin/sh
# REQ-HW-020 P1 / A7 (footprint): what the same program costs in Ct vs hand C.
#
# A7's judge is "代码体积与手写 C 对比". Comparing whole ELFs would measure the
# carrier, not the compiler, so both programs are compiled to standalone .o
# files with identical flags and only THEIR sizes are compared.
#
# The two sources are meant to be the same program:
#   prog.ct     -- the Ct spelling
#   prog_hand.c -- the same thing by hand
# If they drift apart the comparison stops meaning anything, so the script
# checks that both reference the same carrier functions.
#
# What it proves: the emitted code's size relative to hand-written C, on record.
# What it does NOT prove: cycle counts, ISR latency (A7's other half, needs a
# cycle-accurate model or hardware).
#
# Usage: sh test/hardware/p1-size/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip. Red means the Ct object is more than twice the
#       hand-written one -- a regression signal, not a tuning target.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
ctast="${1:-}"
armcc=${ARMCC:-arm-none-eabi-gcc}
armsize=${ARMSIZE:-arm-none-eabi-size}
armnm=${ARMNM:-arm-none-eabi-nm}

[ -n "$ctast" ] || { echo "FAIL p1size: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1size: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1size: carrier $board missing" >&2; exit 77; }
for t in "$armcc" "$armsize" "$armnm"; do
    command -v "$t" >/dev/null 2>&1 || { echo "skip p1size: $t not found" >&2; exit 77; }
done

work=${P1SIZE_WORK:-$root/.temp/p1-size}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 1) emit the Ct program
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1size: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1size: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

common="-mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard"
cflags="-ffreestanding -nostdlib -Os -Wall -Wextra -I $board"

# 2) compile each to a standalone object (carrier not included)
if ! "$armcc" $common $cflags -c "$work/c/prog.c" -o "$work/ct.o" 2>"$work/ct_cc.log"; then
    echo "FAIL p1size: the Ct object failed to compile" >&2
    sed 's/^/  /' "$work/ct_cc.log" >&2
    exit 1
fi
if ! "$armcc" $common $cflags -c "$here/prog_hand.c" -o "$work/hand.o" 2>"$work/hand_cc.log"; then
    echo "FAIL p1size: the hand-written object failed to compile" >&2
    sed 's/^/  /' "$work/hand_cc.log" >&2
    exit 1
fi
echo "ok   both programs compile to standalone objects"

# 3) the two must reference the same carrier surface, or the comparison is void
"$armnm" "$work/ct.o" >"$work/ct_syms.txt" 2>/dev/null || true
"$armnm" "$work/hand.o" >"$work/hand_syms.txt" 2>/dev/null || true
for sym in uart_puts uart_putu clock_init_168; do
    grep -q "\b${sym}\$" "$work/ct_syms.txt" || {
        echo "FAIL p1size: the Ct object does not reference $sym" >&2
        echo "  the two sources have drifted; the comparison is meaningless" >&2
        exit 1
    }
    grep -q "\b${sym}\$" "$work/hand_syms.txt" || {
        echo "FAIL p1size: the hand-written object does not reference $sym" >&2
        exit 1
    }
done
echo "ok   both objects reference the same carrier functions"

# 4) report and compare
ct_text=$("$armsize" "$work/ct.o" | awk 'NR==2{print $1}')
hand_text=$("$armsize" "$work/hand.o" | awk 'NR==2{print $1}')
[ -n "$ct_text" ] && [ -n "$hand_text" ] || {
    echo "FAIL p1size: could not read object sizes" >&2
    exit 1
}
echo "ok   size on record: Ct=${ct_text}B hand=${hand_text}B"

if [ "$hand_text" -gt 0 ]; then
    # integer ratio, rounded to two decimals via shell arithmetic
    ratio_hundredths=$(( ct_text * 100 / hand_text ))
    echo "ok   ratio: ${ratio_hundredths}/100 of hand-written C"
    if [ "$ratio_hundredths" -gt 200 ]; then
        echo "FAIL p1size: the Ct object is more than 2x the hand-written one" >&2
        echo "  Ct=${ct_text}B hand=${hand_text}B -- investigate before accepting" >&2
        exit 1
    fi
fi

echo "p1size: OK"
exit 0
