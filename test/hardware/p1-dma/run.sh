#!/bin/sh
# REQ-HW-020 P1 / A3 smoke: an ISR fires, the main flow sees its effect, and
# the main flow is still alive afterwards.
#
# Runs on the same Renode STM32F4 carrier as TEST-22-S (D-32: 模拟器侧用
# TEST-21/22-S 同款载体承载 ISR/DMA)。 The interrupt source is SysTick, which
# the carrier already wires, so no new platform model is needed.
#
# What it proves: the interrupt path is reachable from Ct code and the handler
# does not wedge the main flow. What it does NOT prove: interrupt latency,
# stack headroom under nesting, DMA interaction -- those are A3/A4 proper and
# land in the 12-22～01-08 P1 window.
#
# Modes (P1DMA_MODE): auto (default) | podman | local | host
# Usage: sh test/hardware/p1-dma/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip (no toolchain or Renode).
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
ctast="${1:-}"
mode="${P1DMA_MODE:-auto}"
armcc=${ARMCC:-arm-none-eabi-gcc}
renode_linux=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
podman_image=${P1DMA_RENODE_IMAGE:-docker.io/antmicro/renode:latest}

[ -n "$ctast" ] || { echo "FAIL p1dma: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1dma: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1dma: carrier $board missing" >&2; exit 77; }
command -v "$armcc" >/dev/null 2>&1 || { echo "skip p1dma: $armcc not found" >&2; exit 77; }


# The work dir must live under $root: the Renode container only mounts $root,
# so a mktemp dir under /tmp would be invisible to it and CreateFileBackend
# would block forever (this cost one hung run).
work=${P1DMA_WORK:-$root/.temp/p1-dma}
rm -rf "$work" 2>/dev/null
mkdir -p "$work" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/c" "$work/out" "$work/tmp" "$work/home"

# 1) emit C for the firmware
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1dma: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1dma: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

# 2) cross-compile against the shared carrier
if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -Wall -Wextra \
        -I "$board" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL p1dma: the cross build failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
if [ -s "$work/cc.log" ]; then
    echo "FAIL p1dma: the cross build emitted warnings" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
echo "ok   the firmware cross-compiles for Cortex-M4"

# 3) run it in Renode
{
    printf '[general]\n'
    printf 'history-path = %s\n' "$work/history"
} >"$work/renode.config"

case "$(uname -m)" in
    arm64|aarch64) hostplat=linux/arm64 ;;
    x86_64|amd64)  hostplat=linux/amd64 ;;
    *)             hostplat=linux/arm64 ;;
esac

pick() {
    if [ "$(uname -s)" = Linux ] && [ -x "$renode_linux/renode" ]; then echo local
    elif [ "$(uname -s)" = Darwin ] && command -v podman >/dev/null 2>&1 \
         && [ -x "$renode_linux/renode" ]; then echo podman
    elif command -v renode >/dev/null 2>&1; then echo host
    else echo none; fi
}
[ "$mode" = auto ] && mode=$(pick)
case "$mode" in
    local)
        HOME="$work/home" TMPDIR="$work/tmp" timeout 120 \
            "$renode_linux/renode" --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        rc=$?
        ;;
    host)
        HOME="$work/home" TMPDIR="$work/tmp" timeout 120 renode \
            --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        rc=$?
        ;;
    podman)
        command -v podman >/dev/null 2>&1 || { echo "skip p1dma: podman missing"; exit 77; }
        [ -x "$renode_linux/renode" ] || { echo "skip p1dma: $renode_linux/renode missing"; exit 77; }
        timeout 300 podman run --rm --platform "$hostplat" \
            -v "$renode_linux":/renode:ro -v "$root":"$root" -w "$root" \
            -e HOME="$work/home" -e TMPDIR="$work/tmp" \
            "${P1DMA_PODMAN_IMAGE:-docker.io/library/ubuntu:24.04}" \
            /renode/renode --config "$work/renode.config" --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        rc=$?
        ;;
    *)
        echo "skip p1dma: no Renode (.temp/renode-linux, or host 'renode')"
        exit 77
        ;;
esac
if [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL p1dma: Renode produced no UART output (rc=$rc)" >&2
    tail -5 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware ran under Renode"

# 4) the transfer must complete and the wait loop must have run
for tag in boot done; do
    grep -q "^dma:$tag$" "$work/out/uart.txt" || {
        echo "FAIL p1dma: missing dma:$tag in the UART output" >&2
        sed 's/^/  /' "$work/out/uart.txt" >&2
        exit 1
    }
done
if grep -q '^dma:timeout$' "$work/out/uart.txt"; then
    echo "FAIL p1dma: dma_tx_busy() never cleared -- the transfer did not finish" >&2
    exit 1
fi
waited=$(sed -n 's/^dma:waited=\([0-9]*\)$/\1/p' "$work/out/uart.txt")
[ -n "$waited" ] || {
    echo "FAIL p1dma: missing dma:waited" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
}
# The payload must have actually gone out on USART2, not just been queued.
# Match the payload as a substring: it is written mid-stream without a
# trailing newline of its own, so an anchored `^ABCD$` never matches.
if ! grep -q 'ABCD' "$work/out/uart.txt"; then
    echo "FAIL p1dma: the payload ABCD never appeared on USART2" >&2
    sed 's/^/  /' "$work/out/uart.txt" >&2
    exit 1
fi
echo "ok   the transfer completed after $waited busy-poll(s); payload ABCD arrived"

echo "p1dma: OK"
exit 0
