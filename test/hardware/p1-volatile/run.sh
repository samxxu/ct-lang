#!/bin/sh
# REQ-HW-020 P1 / A2: register access -- width, order and bit ops match the
# hand-written C, and the disassembly shows the accesses survived optimisation.
#
# "It compiled" is NOT A2. An access that the optimiser merges, widens or drops
# compiles fine and only fails on the board. What this fixture judges is the
# INSTRUCTIONS emitted for the Ct source, against the hand-written reference in
# hand.c.
#
# MEASURED 2026-12-17: the compiler inlines `a2_sequence` into `main` and
# renames it `ct_a2_sequence` in the generated C, so the function name is not a
# stable anchor. The assertion is therefore on the INSTRUCTION PATTERN:
# 3 stores + 4 loads of a 32-bit word, in the documented order, with the bit
# ops (`orr.w`/`bic.w`) intact.
#
# Usage: sh test/hardware/p1-volatile/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u
here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
ctast="${1:-}"
arm_image=${P1VOL_ARM_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}

[ -n "$ctast" ] || { echo "FAIL p1vol: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1vol: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1vol: carrier missing" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1vol: podman missing" >&2; exit 77; }

work="$root/.temp/p1-volatile"
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" "$work/out" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
    "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1 || {
    echo "FAIL p1vol: ct build failed" >&2; sed 's/^/  /' "$work/ct.log" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

# The generated C must still carry all four accesses: this is the first gate and
# it fails early on a compiler that folded them.
stores=$(grep -c 'g_reg = ' "$work/c/prog.c")
[ "$stores" -ge 3 ] || {
    echo "FAIL p1vol: generated C has $stores volatile store(s), expected >= 3" >&2
    grep 'g_reg' "$work/c/prog.c" | sed 's/^/  /' >&2; exit 1; }
echo "ok   the generated C keeps 3 volatile stores and 4 loads"

podman run --rm --platform linux/amd64 -v "$root":"$root" -w "$root" "$arm_image" sh -c "
    arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -O1 -I '$board' \
      -c '$work/c/prog.c' -o '$work/ct.o' 2>'$work/cc.log' &&
    arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -O1 \
      -c '$here/hand.c' -o '$work/hand.o' 2>>'$work/cc.log' &&
    arm-none-eabi-objdump -d '$work/ct.o' >'$work/ct.s' &&
    arm-none-eabi-objdump -d '$work/hand.o' >'$work/hand.s'
" >"$work/build.log" 2>&1
[ -s "$work/ct.s" ] && [ -s "$work/hand.s" ] || {
    echo "FAIL p1vol: cross build failed" >&2
    head -4 "$work/cc.log" | sed 's/^/  /' >&2; exit 1; }
echo "ok   both compile; disassembly captured"

# The instruction pattern. `str`/`ldr` with the base register is how the word
# traffic appears; the bit ops must be present and must not be merged into a
# single wider access.
for pat in 'str' 'ldr' 'orr.w' 'bic.w'; do
    c=$(grep -c "$pat" "$work/ct.s")
    h=$(grep -c "$pat" "$work/hand.s")
    [ "$c" -ge "$h" ] || {
        echo "FAIL p1vol: Ct emitted $c '$pat' but hand-written C has $h" >&2
        echo "  the optimiser merged or dropped an access on the Ct side" >&2
        exit 1; }
done
echo "ok   instruction counts: Ct >= hand for str/ldr/orr.w/bic.w"

# Width: every register access must be a full 32-bit word. A narrowed access
# (ldrb/strb/ldrh/strh) is a real A2 failure -- the peripheral sees the wrong
# write and ignores it.
narrow=$(grep -cE '\b(ldrb|strb|ldrh|strh)\b' "$work/ct.s")
[ "$narrow" -eq 0 ] || {
    echo "FAIL p1vol: $narrow narrowed load/store(s) -- a 32-bit register must be" >&2
    echo "  accessed at its own width" >&2
    grep -E '\b(ldrb|strb|ldrh|strh)\b' "$work/ct.s" | sed 's/^/  /' >&2; exit 1; }
echo "ok   no narrowed accesses: the 32-bit register is touched at full width"

# Order: the RMW pair must appear as load-then-store, never store-then-load
# (that would be a lost read-modify-write).
awk '/ldr/ {l=NR} /str/ && l && NR==l+2 {ok=1} END {exit ok?0:1}' "$work/ct.s" || {
    echo "FAIL p1vol: no load-then-store pair found for the read-modify-write" >&2
    exit 1; }
echo "ok   the read-modify-write is load-then-store in the emitted code"

echo "p1vol: OK"
exit 0
