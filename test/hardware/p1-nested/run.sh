#!/bin/sh
# REQ-HW-020 P1 / A3: harder interrupt coverage than p1-isr's single SysTick.
#
# SysTick (reset priority, high) is left running; WWDG IRQ0 is set to priority
# 0x80 (low) and triggered from main.  The low handler spins until tick_count()
# changes, so it can finish only if the higher-priority SysTick preempts it.
# No nested interrupts would hang and fail on the missing nest:done.
#
# Usage: sh test/hardware/p1-nested/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
renode_linux=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
mode=${P1NEST_MODE:-auto}
ctast="${1:-}"
armcc=${ARMCC:-arm-none-eabi-gcc}

[ -n "$ctast" ] || { echo "FAIL p1nest: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1nest: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1nest: carrier $board missing" >&2; exit 77; }
command -v "$armcc" >/dev/null 2>&1 || { echo "skip p1nest: $armcc not found" >&2; exit 77; }

work=${P1NEST_WORK:-$root/.temp/p1-nested}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" "$work/out" "$work/tmp" "$work/home" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        -I "$here" "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1nest: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1nest: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -Wall -Wextra \
        -I "$board" -I "$here" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$here/nested.c" "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL p1nest: the cross build failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
if [ -s "$work/cc.log" ]; then
    echo "FAIL p1nest: the cross build emitted warnings" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
echo "ok   the firmware cross-compiles for Cortex-M4"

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
            "$renode_linux/renode" --config "$work/renode.config" \
            --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        ;;
    host)
        HOME="$work/home" TMPDIR="$work/tmp" timeout 120 renode \
            --config "$work/renode.config" --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        ;;
    podman)
        command -v podman >/dev/null 2>&1 || { echo "skip p1nest: podman missing"; exit 77; }
        [ -x "$renode_linux/renode" ] || { echo "skip p1nest: $renode_linux/renode missing"; exit 77; }
        timeout 300 podman run --rm --platform "$hostplat" \
            -v "$renode_linux":/renode:ro -v "$root":"$root" -w "$root" \
            -e HOME="$work/home" -e TMPDIR="$work/tmp" \
            "${P1NEST_PODMAN_IMAGE:-docker.io/library/ubuntu:24.04}" \
            /renode/renode --config "$work/renode.config" --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        ;;
    *)
        echo "skip p1nest: no Renode (.temp/renode-linux, or host 'renode')"
        exit 77
        ;;
esac
if [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL p1nest: Renode produced no UART output" >&2
    tail -5 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
tr -d '\r' <"$work/out/uart.txt" >"$work/uart.txt"
echo "ok   the firmware ran under Renode"

if ! grep -q '^nest:done$' "$work/uart.txt"; then
    echo "FAIL p1nest: the low IRQ handler never finished (no nest:done)" >&2
    sed 's/^/  /' "$work/uart.txt" >&2
    exit 1
fi
low=$(sed -n 's/^nest:low=\([0-9]*\)$/\1/p' "$work/uart.txt")
before=$(sed -n 's/^nest:before=\([0-9]*\)$/\1/p' "$work/uart.txt")
after=$(sed -n 's/^nest:after=\([0-9]*\)$/\1/p' "$work/uart.txt")
nested=$(sed -n 's/^nest:nested=\([0-9]*\)$/\1/p' "$work/uart.txt")
[ -n "$low" ] && [ -n "$before" ] && [ -n "$after" ] && [ -n "$nested" ] || {
    echo "FAIL p1nest: missing nest fields" >&2
    sed 's/^/  /' "$work/uart.txt" >&2
    exit 1
}
if [ "$low" -ne 1 ] || [ "$nested" -ne 1 ] || [ "$after" -le "$before" ]; then
    echo "FAIL p1nest: the high-priority SysTick did not preempt the low IRQ" >&2
    echo "  low=$low before=$before after=$after nested=$nested" >&2
    exit 1
fi
echo "ok   SysTick preempted the low-priority IRQ (ticks $before -> $after, low=$low)"

echo "p1nest: OK"
exit 0
