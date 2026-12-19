#!/bin/sh
# REQ-HW-020 P1 / A6 (ABI): Ct code and hand-written C must link AND call each
# other across the boundary.
#
# Linking together proves almost nothing -- two objects can coexist in an image
# without ever touching. The real question is whether the emitted C can call
# the C HAL with a compatible calling convention, and this probe checks that at
# the instruction level: `main` (generated from .ct) must contain `bl` edges to
# symbols defined in the hand-written carrier .c files.
#
# The carrier is the same one TEST-22-S uses: board.c / clock.c / dma.c are
# plain C, and the .ct source calls uart_puts / clock_init_168 from them.
#
# What it proves: the cross-language call edge exists, resolves, and survives
# the linker -- i.e. the C ABI the emitter produces is usable from a C HAL.
# What it does NOT prove: RTOS integration, varargs across the boundary, or
# struct-by-value ABI. Those need a richer carrier and belong to the P1 window.
#
# Usage: sh test/hardware/p1-abi/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
renode_linux=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
mode=${P1ABI_MODE:-auto}
ctast="${1:-}"
armcc=${ARMCC:-arm-none-eabi-gcc}
armnm=${ARMNM:-arm-none-eabi-nm}
armobjdump=${ARMOBJDUMP:-arm-none-eabi-objdump}

[ -n "$ctast" ] || { echo "FAIL p1abi: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1abi: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1abi: carrier $board missing" >&2; exit 77; }
for t in "$armcc" "$armnm" "$armobjdump"; do
    command -v "$t" >/dev/null 2>&1 || { echo "skip p1abi: $t not found" >&2; exit 77; }
done

work=${P1ABI_WORK:-$root/.temp/p1-abi}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 1) emit
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        -I "$here" "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1abi: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1abi: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

# 2) cross-compile the two languages into one image
if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -Wall -Wextra \
        -I "$board" -I "$here" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$here/p1_abi_shim.c" \
        "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL p1abi: the mixed C/Ct link failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
if [ -s "$work/cc.log" ]; then
    echo "FAIL p1abi: the mixed link emitted warnings" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
echo "ok   C and Ct objects link into one image with no warnings"

# 3) the call edge must actually exist, at the instruction level
"$armobjdump" -d "$work/fw.elf" >"$work/dis.txt" 2>/dev/null || {
    echo "FAIL p1abi: objdump failed" >&2
    exit 1
}
"$armnm" "$work/fw.elf" >"$work/nm.txt" 2>/dev/null || {
    echo "FAIL p1abi: nm failed" >&2
    exit 1
}

# C-side symbols the .ct source is expected to reach, with the address nm gives.
edges=0
for sym in uart_puts uart_putu clock_init_168 shim_pair_sum shim_pair_make shim_vsum shim_call_ct; do
    addr=$("$armnm" "$work/nm.txt" 2>/dev/null | awk -v s="$sym" '$3==s && $2=="T"{print $1}' | head -1)
    [ -z "$addr" ] && addr=$(awk -v s="$sym" '$3==s{print $1}' "$work/nm.txt" | head -1)
    if [ -z "$addr" ]; then
        echo "FAIL p1abi: C-side symbol '$sym' is missing from the image" >&2
        exit 1
    fi
    if grep -qiE "bl[[:space:]]+[0-9a-f]*[[:space:]]*<$sym>" "$work/dis.txt"; then
        edges=$((edges + 1))
    else
        echo "FAIL p1abi: nothing calls '$sym' -- the object is linked but unused" >&2
        echo "  (a link alone does not prove a working C ABI; the call edge does)" >&2
        exit 1
    fi
done
echo "ok   $edges cross-language call edge(s) present in the disassembly"

# 4) the caller must be the generated code, not the carrier
if ! sed -n '/<main>:/,/^$/p' "$work/dis.txt" | grep -qiE "bl[[:space:]]+[0-9a-f]*[[:space:]]*<uart_puts>"; then
    echo "FAIL p1abi: generated main does not call uart_puts directly" >&2
    exit 1
fi
echo "ok   the generated main calls into the C HAL directly"

# 5) C -> Ct callback: the C shim must reach the pub Ct function by its C symbol
if ! grep -q ' T ct_abi_add$' "$work/nm.txt"; then
    echo "FAIL p1abi: the pub Ct function ct_abi_add is missing from the image" >&2
    exit 1
fi
if ! sed -n '/<shim_call_ct>:/,/^$/p' "$work/dis.txt" | grep -qiE "bl[[:space:]]+[0-9a-f]*[[:space:]]*<ct_abi_add>"; then
    echo "FAIL p1abi: shim_call_ct does not call the Ct function ct_abi_add" >&2
    exit 1
fi
echo "ok   the C shim calls the pub Ct function directly"

# 6) execute the ABI probe and compare the UART transcript with expected.out
mkdir -p "$work/out" "$work/tmp" "$work/home"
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
        command -v podman >/dev/null 2>&1 || { echo "skip p1abi: podman missing"; exit 77; }
        [ -x "$renode_linux/renode" ] || { echo "skip p1abi: $renode_linux/renode missing"; exit 77; }
        timeout 300 podman run --rm --platform "$hostplat" \
            -v "$renode_linux":/renode:ro -v "$root":"$root" -w "$root" \
            -e HOME="$work/home" -e TMPDIR="$work/tmp" \
            "${P1ABI_PODMAN_IMAGE:-docker.io/library/ubuntu:24.04}" \
            /renode/renode --config "$work/renode.config" --disable-gui --plain -P -1 \
            -e 'mach create "stm32f4"' \
            -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
            -e "sysbus LoadELF @$work/fw.elf" \
            -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
            -e 'start' -e 'sleep 6' -e 'quit' >"$work/renode.log" 2>&1
        ;;
    *)
        echo "skip p1abi: no Renode (.temp/renode-linux, or host 'renode')"
        exit 77
        ;;
esac
if [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL p1abi: Renode produced no UART output" >&2
    tail -5 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the ABI probe ran under Renode"

tr -d '\r' <"$work/out/uart.txt" >"$work/uart.txt"
if ! cmp -s "$here/expected.out" "$work/uart.txt"; then
    echo "FAIL p1abi: UART output differs from expected.out" >&2
    diff -u "$here/expected.out" "$work/uart.txt" | head -12 | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   struct/varargs/callback values match expected.out"

echo "p1abi: OK"
exit 0
