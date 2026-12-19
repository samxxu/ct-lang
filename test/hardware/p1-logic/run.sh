#!/bin/sh
# REQ-HW-020 P1 / A9 (first half): the same logic unit must produce the same
# transcript on the host mock and on the target board.
#
# A9 asks that "host mock and target-board tests both pass". The two halves are
# only comparable if they run the SAME unit -- so the machine lives in
# `p1_logic/proto.h.ct` with no registers, no UART and no clock, and both
# drivers import it. `host_check.ct` prints with printf; `board.ct` prints
# through the carrier's UART. The outputs must be byte-identical.
#
# A9's second half ("generated C vs hand-written C differences are explainable")
# is a written record, not this script -- see the README.
#
# Usage: sh test/hardware/p1-logic/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u
here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
renode_dir=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
ctast="${1:-}"
arm_image=${P1LOG_ARM_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}
renode_image=${P1LOG_RENODE_IMAGE:-docker.io/library/ubuntu:24.04}

[ -n "$ctast" ] || { echo "FAIL p1log: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1log: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1log: carrier missing" >&2; exit 77; }
[ -x "$renode_dir/renode" ] || { echo "skip p1log: renode missing" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1log: podman missing" >&2; exit 77; }

work="$root/.temp/p1-logic"
rm -rf "$work" 2>/dev/null
mkdir -p "$work/host" "$work/bt" "$work/out" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# --- host half ---
( cd "$root" && "$ctast" build --emit-c -I "$here" "$here/host_check.ct" \
    -o "$work/host" ) >"$work/host.log" 2>&1 || {
    echo "FAIL p1log: host build failed" >&2; sed 's/^/  /' "$work/host.log" >&2; exit 1; }
"${CC:-cc}" -std=c99 -I "$work/host" "$work/host"/*.c -o "$work/host.bin" 2>"$work/host.cc" || {
    echo "FAIL p1log: host link failed" >&2; head -3 "$work/host.cc" | sed 's/^/  /' >&2; exit 1; }
"$work/host.bin" >"$work/host.txt" 2>&1 || {
    echo "FAIL p1log: the host check exited non-zero" >&2; exit 1; }
echo "ok   the logic unit runs on the host"

# A10 dynamic check: the same generated C under ASan/UBSan.  The static audit
# is a record; this is the executable half that can catch an out-of-bounds or
# signed-overflow regression.
if ! "${CC:-cc}" -std=c99 -g -fsanitize=address,undefined \
        -fno-omit-frame-pointer -I "$work/host" "$work/host"/*.c \
        -o "$work/host.san" 2>"$work/host.san.cc"; then
    echo "FAIL p1log: sanitizer host build failed" >&2
    head -3 "$work/host.san.cc" | sed 's/^/  /' >&2
    exit 1
fi
if ! "$work/host.san" >"$work/host.san.txt" 2>"$work/host.san.err"; then
    echo "FAIL p1log: the sanitized host check exited non-zero" >&2
    head -12 "$work/host.san.err" | sed 's/^/  /' >&2
    exit 1
fi
if [ -s "$work/host.san.err" ]; then
    echo "FAIL p1log: sanitizers reported output on stderr" >&2
    head -12 "$work/host.san.err" | sed 's/^/  /' >&2
    exit 1
fi
if ! cmp -s "$work/host.txt" "$work/host.san.txt"; then
    echo "FAIL p1log: sanitized and normal host transcripts differ" >&2
    diff -u "$work/host.txt" "$work/host.san.txt" | head -12 | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the generated C is clean under ASan/UBSan"

# --- target half ---
( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
    -I "$here" "$here/board.ct" -o "$work/bt" ) >"$work/bt.log" 2>&1 || {
    echo "FAIL p1log: board build failed" >&2; sed 's/^/  /' "$work/bt.log" >&2; exit 1; }
podman run --rm --platform linux/amd64 -v "$root":"$root" -w "$root" "$arm_image" sh -c "
    arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -ffreestanding \
      -nostdlib -O1 -I '$board' -T '$board/link.ld' \
      '$board/startup.c' '$board/clock.c' '$board/dma.c' '$board/board.c' \
      '$work/bt'/*.c -o '$work/fw.elf' 2>'$work/bt.cc'
" >"$work/bld.log" 2>&1
[ -f "$work/fw.elf" ] || {
    echo "FAIL p1log: cross build failed" >&2
    head -3 "$work/bt.cc" | sed 's/^/  /' >&2; exit 1; }
echo "ok   the same unit compiles for the board"

podman run --rm --platform linux/arm64 \
    -v "$root":"$root" -v "$renode_dir":/renode:ro -w "$root" "$renode_image" \
    sh -c "HOME='$work/out' timeout 120 /renode/renode --disable-gui --plain -P -1 \
        -e 'mach create \"stm32f4\"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e 'sysbus LoadELF @$work/fw.elf' \
        -e 'sysbus.usart2 CreateFileBackend @$work/out/uart.txt' \
        -e 'start' -e 'sleep 6' -e 'quit'" >"$work/renode.log" 2>&1
[ -s "$work/out/uart.txt" ] || {
    echo "FAIL p1log: the board produced no output" >&2
    tail -4 "$work/renode.log" | sed 's/^/  /' >&2; exit 1; }
echo "ok   the same unit runs on the board"

# The carrier's UART emits CRLF; normalise so the comparison is about content,
# not about which transport was used. Measured 2026-12-17 on the Discovery model.
tr -d '\r' <"$work/out/uart.txt" >"$work/board.txt"

if ! cmp -s "$work/host.txt" "$work/board.txt"; then
    echo "FAIL p1log: host and board transcripts differ" >&2
    diff -u "$work/host.txt" "$work/board.txt" | head -12 | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   host and board transcripts are byte-identical"

# A transcript that never produced a line would also compare equal on both
# sides -- reject that, so the comparison cannot pass vacuously.
grep -q '^R L3:4$' "$work/host.txt" || {
    echo "FAIL p1log: the expected response L3:4 is missing -- the transcript is not" >&2
    echo "  exercising the machine, so an equal-vs-equal comparison proves nothing" >&2
    exit 1; }
echo "ok   the transcript exercises the machine (L3:4 present)"

echo "p1log: OK"
exit 0
