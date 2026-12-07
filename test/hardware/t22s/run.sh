#!/bin/sh
# TEST-22 / T22-S: DMA1 Stream6 -> USART2_TX on Renode's STM32F4 model.
#
# The Ct firmware prints "pre\n", programs the DMA descriptor, starts the
# stream and prints "post\n" only after NDTR reaches zero. `dma.c` deliberately
# leaves EN clear in dma_setup_tx (the PH-67 register contract); dma_start_tx is
# the only place that sets it, so the "DMA\n" in the UART file can only come
# from the stream itself. The probe compares the file byte for byte with
# expected.out; a missing DIR bit makes the stream read USART2_DR instead of
# writing it and the comparison goes red.
#
# This is software simulation, not board evidence: Renode does not model CHSEL,
# the real USART2 peer, TCIF or the DMA error paths. Those stay T22-H/HW-1.
#
# Modes (RENODE_MODE):
#   auto (default): Linux with .temp/renode-linux/renode -> local; on macOS a
#     podman container with that Linux build -> podman; otherwise a host
#     `renode`, else skip.
#   local: run .temp/renode-linux/renode directly (what CI uses).
#   podman: run the Linux build in a container (writes stay in this worktree).
#   host: run a host `renode`; the caller must leave its user directory
#     writable (inside the agent sandbox that is not the case, so it skips).
#
# Usage: sh test/hardware/t22s/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip (toolchain or Renode unavailable).
set -u

ctast=${1:?usage: run.sh <ct-ast>}
here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
armcc=${ARMCC:-arm-none-eabi-gcc}
nm=${ARMNM:-arm-none-eabi-nm}
mode=${RENODE_MODE:-auto}
work=${T22S_WORK:-$root/.temp/t22s}
renode_linux=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
podman_image=${RENODE_PODMAN_IMAGE:-docker.io/library/ubuntu:24.04}

if ! command -v "$armcc" >/dev/null 2>&1 || ! command -v "$nm" >/dev/null 2>&1; then
    echo "skip: arm-none-eabi-gcc/arm-none-eabi-nm not found" >&2
    exit 77
fi

if [ "$mode" = auto ]; then
    if [ "$(uname -s)" = Linux ] && [ -x "$renode_linux/renode" ]; then
        mode=local
    elif [ "$(uname -s)" = Darwin ] && command -v podman >/dev/null 2>&1 \
         && [ -x "$renode_linux/renode" ]; then
        mode=podman
    elif command -v renode >/dev/null 2>&1; then
        mode=host
    else
        echo "skip: no Renode (.temp/renode-linux, podman, or host 'renode')" >&2
        exit 77
    fi
fi

case "$mode" in
    local|podman)
        if [ ! -x "$renode_linux/renode" ]; then
            echo "skip: $renode_linux/renode missing (see test/hardware/t22s/README.md)" >&2
            exit 77
        fi
        ;;
    host)
        if ! command -v renode >/dev/null 2>&1; then
            echo "skip: 'renode' not found" >&2
            exit 77
        fi
        ;;
    *)
        echo "skip: unknown RENODE_MODE=$mode" >&2
        exit 77
        ;;
esac

rm -rf "$work"
mkdir -p "$work/c" "$work/out" "$work/home" "$work/tmp"

# The fixture talks to the board through C headers (the same C boundary as
# test/baremetal-renode/*); the explicit allow also makes a raw, unwrapped
# ct-ast usable here.
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL t22s: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL t22s: no prog.c in the product" >&2; exit 1; }

if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -Wall -Wextra \
        -I "$board" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL t22s: the cross build failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
if [ -s "$work/cc.log" ]; then
    echo "FAIL t22s: the cross build was not warning-free" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
undef=$("$nm" -u "$work/fw.elf" 2>/dev/null)
if [ -n "$undef" ]; then
    echo "FAIL t22s: the image needs symbols the target cannot provide:" >&2
    printf '%s\n' "$undef" | head -5 >&2
    exit 1
fi

# Keep Renode's history/configuration inside the work directory so a host run
# does not need to write the user's Application Support tree.
{
    printf '[general]\n'
    printf 'history-path = %s\n' "$work/history"
} >"$work/renode.config"

run_renode() {
    if command -v timeout >/dev/null 2>&1; then
        timeout 300 "$@"
    else
        "$@"
    fi
}

if [ "$mode" = podman ]; then
    case "$(uname -m)" in
        arm64|aarch64) platform=linux/arm64 ;;
        x86_64|amd64)  platform=linux/amd64 ;;
        *)             platform=linux/arm64 ;;
    esac
    run_renode podman run --rm --platform "$platform" \
        -v "$renode_linux":/renode:ro \
        -v "$root":"$root" \
        -w "$root" \
        -e HOME="$work/home" \
        -e TMPDIR="$work/tmp" \
        "$podman_image" \
        /renode/renode --config "$work/renode.config" --disable-gui --plain -P -1 \
        -e 'mach create "stm32f4"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e "sysbus LoadELF @$work/fw.elf" \
        -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
        -e 'start' -e 'sleep 8' -e 'quit' \
        >"$work/renode.log" 2>&1
    rc=$?
elif [ "$mode" = local ]; then
    HOME="$work/home" TMPDIR="$work/tmp" \
    run_renode "$renode_linux/renode" --config "$work/renode.config" \
        --disable-gui --plain -P -1 \
        -e 'mach create "stm32f4"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e "sysbus LoadELF @$work/fw.elf" \
        -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
        -e 'start' -e 'sleep 8' -e 'quit' \
        >"$work/renode.log" 2>&1
    rc=$?
else
    HOME="$work/home" TMPDIR="$work/tmp" \
    run_renode renode --config "$work/renode.config" \
        --disable-gui --plain -P -1 \
        -e 'mach create "stm32f4"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e "sysbus LoadELF @$work/fw.elf" \
        -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
        -e 'start' -e 'sleep 8' -e 'quit' \
        >"$work/renode.log" 2>&1
    rc=$?
fi

# Renode's quit may not terminate promptly on slow hosts; the UART file is the
# judged artefact, so a timeout with output is not automatically a failure.
if [ "$rc" -eq 124 ] && [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL t22s: Renode produced no output within the 8s window" >&2
    sed 's/^/  /' "$work/renode.log" | tail -8 >&2
    exit 1
fi
if [ ! -s "$work/out/uart.txt" ] && grep -qE 'config\.lock|cache_lock|UnauthorizedAccess|Code Signature|denied' "$work/renode.log" 2>/dev/null; then
    echo "skip: Renode cannot use its user directory/JIT (agent sandbox; use RENODE_MODE=podman)" >&2
    exit 77
fi

if cmp -s "$here/expected.out" "$work/out/uart.txt"; then
    echo "OK t22s (DMA1 Stream6 -> USART2, $(wc -c <"$work/out/uart.txt" | tr -d ' ') bytes)"
    exit 0
fi

echo "FAIL t22s: the USART2 bytes differ from expected.out (mode=$mode)" >&2
diff -u "$here/expected.out" "$work/out/uart.txt" >"$work/diff" 2>&1 || true
head -20 "$work/diff" >&2
echo "--- uart bytes ---" >&2
od -c "$work/out/uart.txt" 2>/dev/null | head -10 >&2
echo "--- renode tail ---" >&2
tail -8 "$work/renode.log" >&2
exit 1
