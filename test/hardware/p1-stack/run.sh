#!/bin/sh
# REQ-HW-020 P1 / A3 + A5: measure the stack high-water mark.
#
# A3 wants "stack not exceeded", A5 wants "usage explainable". Neither follows
# from "it ran" -- an overflowing stack can still produce the right bytes.
#
# The probe paints the unused stack with a pattern, runs the workload, and
# scans for the deepest painted word still intact. The number is the actual
# depth used.
#
# Judged:
#   0 < used < 75% of the region   -- a real measurement inside a real budget
# What it does NOT prove: worst-case depth under nesting or interrupts; the
# workload here is shallower than a full firmware. A3's formal criterion in the
# P1 window should reuse this mechanism with the real workload.
#
# Usage: sh test/hardware/p1-stack/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
renode_dir=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
ctast="${1:-}"
arm_image=${P1_STACK_ARM_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}
renode_image=${P1_STACK_RENODE_IMAGE:-docker.io/library/ubuntu:24.04}

[ -n "$ctast" ] || { echo "FAIL p1stk: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1stk: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1stk: carrier $board missing" >&2; exit 77; }
[ -x "$renode_dir/renode" ] || { echo "skip p1stk: $renode_dir/renode missing" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1stk: podman missing" >&2; exit 77; }

work=${P1STK_WORK:-$root/.temp/p1-stack}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" "$work/out" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1stk: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1stk: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

podman run --rm --platform linux/amd64 \
    -v "$root":"$root" -w "$root" "$arm_image" sh -c "
        arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -ffreestanding \
          -nostdlib -O1 -Wall -Wextra -I '$board' -I '$here' -T '$board/link.ld' \
          '$board/startup.c' '$board/clock.c' '$board/dma.c' '$board/board.c' \
          '$here/stackshim.c' \
          '$work/c/prog.c' -o '$work/fw.elf' 2>'$work/cc.log'
    " >"$work/build.log" 2>&1
if [ ! -f "$work/fw.elf" ] || [ -s "$work/cc.log" ]; then
    echo "FAIL p1stk: the cross build failed or warned" >&2
    head -6 "$work/cc.log" 2>/dev/null | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware cross-compiles with no warnings"

podman run --rm --platform linux/arm64 \
    -v "$root":"$root" -v "$renode_dir":/renode:ro -w "$root" "$renode_image" \
    sh -c "HOME='$work/out' timeout 120 /renode/renode --disable-gui --plain -P -1 \
        -e 'mach create \"stm32f4\"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e 'sysbus LoadELF @$work/fw.elf' \
        -e 'sysbus.usart2 CreateFileBackend @$work/out/uart.txt' \
        -e 'start' -e 'sleep 6' -e 'quit'" >"$work/renode.log" 2>&1
if [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL p1stk: Renode produced no UART output" >&2
    tail -6 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware ran under Renode"

if ! grep -q '^stk:done$' "$work/out/uart.txt"; then
    echo "FAIL p1stk: the run did not finish (no stk:done)" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
fi
used=$(sed -n 's/^stk:used=\([0-9]*\)$/\1/p' "$work/out/uart.txt")
[ -n "$used" ] || {
    echo "FAIL p1stk: missing stk:used" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}
echo "ok   high-water mark recorded: ${used} bytes"

# 0 is not a measurement -- it means the scan found nothing, i.e. the paint did
# not happen or the scan is broken. Treat it as red, not as "uses no stack".
if [ "$used" -le 0 ]; then
    echo "FAIL p1stk: reported 0 bytes of stack -- the paint/scan did not work" >&2
    exit 1
fi
# 128 KiB SRAM; leave 75% headroom so a runaway recursion is caught.
if [ "$used" -ge 98304 ]; then
    echo "FAIL p1stk: ${used} bytes is 75%+ of the 128 KiB region" >&2
    exit 1
fi
echo "ok   the high-water mark is inside the budget (< 75% of 128 KiB)"

echo "p1stk: OK"
exit 0
