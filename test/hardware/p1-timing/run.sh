#!/bin/sh
# REQ-HW-020 P1 / A7 (timing): SysTick periods for a fixed workload.
#
# A7 wants cycle counts on the critical path. Renode's STM32F4 model has no
# instruction counter, but it drives SysTick, so the unit here is "SysTick
# periods". That is enough to compare two implementations and to catch a change
# that makes the workload pathologically slower; it is NOT a nanosecond figure
# and must not be quoted as one.
#
# MEASURED 2026-12-17: a 3-iteration workload completes inside one tick
# (before=after=0), i.e. below the resolution. The workload here is therefore
# 200,000 iterations -- long enough to land on the scale (1108 ticks). A probe
# that reported 0 would be measuring nothing, so 0 is rejected below.
#
# Usage: sh test/hardware/p1-timing/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
renode_dir=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
ctast="${1:-}"
arm_image=${P1TM_ARM_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}
renode_image=${P1TM_RENODE_IMAGE:-docker.io/library/ubuntu:24.04}

[ -n "$ctast" ] || { echo "FAIL p1tm: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1tm: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1tm: carrier $board missing" >&2; exit 77; }
[ -x "$renode_dir/renode" ] || { echo "skip p1tm: $renode_dir/renode missing" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1tm: podman missing" >&2; exit 77; }

work=${P1TM_WORK:-$root/.temp/p1-timing}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" "$work/out" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1tm: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1tm: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

podman run --rm --platform linux/amd64 \
    -v "$root":"$root" -w "$root" "$arm_image" sh -c "
        arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -ffreestanding \
          -nostdlib -O1 -Wall -Wextra -I '$board' -T '$board/link.ld' \
          '$board/startup.c' '$board/clock.c' '$board/dma.c' '$board/board.c' \
          '$work/c/prog.c' -o '$work/fw.elf' 2>'$work/cc.log'
    " >"$work/build.log" 2>&1
if [ ! -f "$work/fw.elf" ] || [ -s "$work/cc.log" ]; then
    echo "FAIL p1tm: the cross build failed or warned" >&2
    head -6 "$work/cc.log" 2>/dev/null | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware cross-compiles with no warnings"

podman run --rm --platform linux/arm64 \
    -v "$root":"$root" -v "$renode_dir":/renode:ro -w "$root" "$renode_image" \
    sh -c "HOME='$work/out' timeout 180 /renode/renode --disable-gui --plain -P -1 \
        -e 'mach create \"stm32f4\"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e 'sysbus LoadELF @$work/fw.elf' \
        -e 'sysbus.usart2 CreateFileBackend @$work/out/uart.txt' \
        -e 'start' -e 'sleep 10' -e 'quit'" >"$work/renode.log" 2>&1
if [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL p1tm: Renode produced no UART output" >&2
    tail -6 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware ran under Renode"

grep -q '^tm:done$' "$work/out/uart.txt" || {
    echo "FAIL p1tm: the run did not finish (no tm:done)" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}
before=$(sed -n 's/^tm:before=\([0-9]*\)$/\1/p' "$work/out/uart.txt")
after=$(sed -n 's/^tm:after=\([0-9]*\)$/\1/p' "$work/out/uart.txt")
[ -n "$before" ] && [ -n "$after" ] || {
    echo "FAIL p1tm: missing tm:before / tm:after" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}
delta=$(( after - before ))

# 0 means the workload ran inside one tick -- the instrument is below its
# resolution and the measurement says nothing. Reject it rather than record a
# meaningless zero (that is exactly the mistake the first version of this probe
# made; see the README).
if [ "$delta" -le 0 ]; then
    echo "FAIL p1tm: 0 SysTick periods elapsed -- the workload is below the" >&2
    echo "  instrument's resolution, so this run measures nothing. Lengthen it." >&2
    exit 1
fi
echo "ok   workload measured at ${delta} SysTick period(s)"

# A sanity upper bound: if a change makes this loop take an absurd number of
# periods, something pathological happened. 200,000 iterations landed on 1108
# periods when first measured; 10,000 gives ~9x headroom.
if [ "$delta" -gt 10000 ]; then
    echo "FAIL p1tm: ${delta} periods is far above the recorded baseline (1108)" >&2
    echo "  this is not a small regression; investigate before accepting" >&2
    exit 1
fi
echo "ok   the count is within the recorded envelope (baseline 1108, limit 10000)"

echo "p1tm: OK"
exit 0
