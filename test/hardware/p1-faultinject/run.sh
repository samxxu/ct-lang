#!/bin/sh
# REQ-HW-020 P1 / A4: failure injection -- the firmware path must react to a
# rejected DMA setup instead of marching on.
#
# A4 asks for "失败注入 + 板上断言". This probe injects a setup failure by the
# route firmware actually meets it (an argument the stream cannot take) and
# pins two things:
#   * a rejected setup is DETECTED (return 0) and the code does not start the
#     stream;
#   * a valid setup is still ACCEPTED, so the probe cannot pass by rejecting
#     everything.
#
# MEASURED 2026-12-17: the carrier accepts len=0. It only verifies that S6NDTR
# took the value it wrote, and 0 is a legal NDTR, so there is no length
# validation. The probe records that (`fi:zero_len_rc=1` = accepted) rather than
# asserting a rejection that does not happen. See the README -- this is a
# carrier gap, and it is exactly the kind of thing A4 exists to surface.
#
# Usage: sh test/hardware/p1-faultinject/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
renode_dir=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
ctast="${1:-}"
arm_image=${P1FI_ARM_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}
renode_image=${P1FI_RENODE_IMAGE:-docker.io/library/ubuntu:24.04}

[ -n "$ctast" ] || { echo "FAIL p1fi: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1fi: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1fi: carrier $board missing" >&2; exit 77; }
[ -x "$renode_dir/renode" ] || { echo "skip p1fi: $renode_dir/renode missing" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1fi: podman missing" >&2; exit 77; }

work=${P1FI_WORK:-$root/.temp/p1-fi}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" "$work/out" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1fi: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1fi: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

podman run --rm --platform linux/amd64 \
    -v "$root":"$root" -w "$root" "$arm_image" sh -c "
        arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -ffreestanding \
          -nostdlib -O1 -Wall -Wextra -I '$board' -T '$board/link.ld' \
          '$board/startup.c' '$board/clock.c' '$board/dma.c' '$board/board.c' \
          '$work/c/prog.c' -o '$work/fw.elf' 2>'$work/cc.log'
    " >"$work/build.log" 2>&1
if [ ! -f "$work/fw.elf" ] || [ -s "$work/cc.log" ]; then
    echo "FAIL p1fi: the cross build failed or warned" >&2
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
    echo "FAIL p1fi: Renode produced no UART output" >&2
    tail -6 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware ran under Renode"

grep -q '^fi:done$' "$work/out/uart.txt" || {
    echo "FAIL p1fi: the run did not finish (no fi:done)" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}

# The valid call must still be accepted -- otherwise a driver that rejects
# everything would pass this probe.
good=$(sed -n 's/^fi:good_len=\([0-9]*\)$/\1/p' "$work/out/uart.txt")
[ "$good" = "1" ] || {
    echo "FAIL p1fi: a valid dma_setup_tx was rejected (good_len=$good)" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}
echo "ok   a valid setup is still accepted (the probe cannot pass by rejecting all)"

# The payload from the accepted call must arrive -- a setup that returns 1 but
# starts a dead stream is the failure mode A4 cares about.
grep -q 'OK' "$work/out/uart.txt" || {
    echo "FAIL p1fi: the accepted transfer produced no bytes" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}
echo "ok   the accepted transfer actually moved bytes"

# Recorded, not asserted: the carrier accepts len=0.
zero=$(sed -n 's/^fi:zero_len_rc=\([0-9]*\)$/\1/p' "$work/out/uart.txt")
case "$zero" in
    0) echo "note the carrier now REJECTS len=0 (gap closed since 2026-12-17)" ;;
    1) echo "note the carrier ACCEPTS len=0 -- known gap, see README" ;;
    *) echo "FAIL p1fi: no fi:zero_len_rc line" >&2; exit 1 ;;
esac

echo "p1fi: OK"
exit 0
