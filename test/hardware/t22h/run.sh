#!/bin/sh
# TEST-22 / T22-H: DMA1 Stream6 -> USART2_TX on a real WeAct STM32F401CCU6.
#
# The firmware prints "pre\n", starts DMA1 Stream6 (USART2_TX, channel 4) with
# the 4-byte payload "DMA\n", prints "post\n" after NDTR reaches zero, then
# records TCIF and drives the error path (M0AR at an unmapped address) for
# TEIF. PA2 is captured on the logic analyser; the decoded UART bytes are
# compared byte-for-byte with expected.out.
#
# One-time board evidence (D-51): the old flash content is dumped before the
# first erase. Not wired into any CI/hard-runner.
#
# Usage: sh test/hardware/t22h/run.sh <ct-ast> [--build-only]
#   --build-only   build the firmware only (no board, no LA); for toolchain checks
# Env:
#   T22H_LA_CHANNEL     LA channel wired to PA2 (default D0)
#   T22H_LA_SAMPLERATE  defaults to 2M
#   T22H_LA_MS          capture window in ms (default 5000)
#   T22H_WORK           work dir (default .temp/t22h)
# Exit: 0 green, 1 red, 77 skip (toolchain / programmer / LA unavailable).
set -u

ctast=${1:?usage: run.sh <ct-ast> [--build-only]}
build_only=0
[ "${2:-}" = "--build-only" ] && build_only=1
case "$ctast" in /*) ;; *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;; esac
here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
armcc=${ARMCC:-arm-none-eabi-gcc}
nm=${ARMNM:-arm-none-eabi-nm}
objcopy=${ARMOBJCOPY:-arm-none-eabi-objcopy}
work=${T22H_WORK:-$root/.temp/t22h}
la_channel=${T22H_LA_CHANNEL:-D0}
la_sr=${T22H_LA_SAMPLERATE:-2M}
la_ms=${T22H_LA_MS:-5000}

for t in "$armcc" "$nm" "$objcopy"; do
    command -v "$t" >/dev/null 2>&1 || { echo "skip: $t not found" >&2; exit 77; }
done

rm -rf "$work/c"
mkdir -p "$work/c"
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL t22h: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL t22h: no prog.c in the product" >&2; exit 1; }

if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -Wall -Wextra \
        -I "$here/board" -T "$here/board/link.ld" \
        "$here/board/startup.c" "$here/board/clock.c" "$here/board/dma.c" \
        "$here/board/board.c" "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL t22h: the cross build failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
if [ -s "$work/cc.log" ]; then
    echo "FAIL t22h: the cross build was not warning-free" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
undef=$("$nm" -u "$work/fw.elf" 2>/dev/null)
if [ -n "$undef" ]; then
    echo "FAIL t22h: the image needs symbols the target cannot provide:" >&2
    printf '%s\n' "$undef" | head -5 >&2
    exit 1
fi
"$objcopy" -O binary "$work/fw.elf" "$work/fw.bin" || { echo "FAIL t22h: objcopy" >&2; exit 1; }
size=$(wc -c < "$work/fw.bin" | tr -d ' ')
echo "t22h: firmware built ($size bytes) -> $work/fw.bin"
if [ "$build_only" = 1 ]; then
    echo "t22h: build-only OK"
    exit 0
fi

for t in openocd sigrok-cli; do
    command -v "$t" >/dev/null 2>&1 || { echo "skip: $t not found" >&2; exit 77; }
done

ocd() {
    openocd -f interface/stlink.cfg -f target/stm32f4x.cfg \
        -c "init; reset halt; $1; exit" >"$work/ocd.log" 2>&1
}

# 1. Preserve the old flash content before the first erase (256 KiB).
if [ ! -f "$work/flash-dump.bin" ]; then
    if ! ocd "dump_image $work/flash-dump.bin 0x08000000 0x40000"; then
        echo "FAIL t22h: cannot dump the old firmware" >&2
        tail -3 "$work/ocd.log" >&2
        exit 1
    fi
    echo "t22h: old firmware saved -> $work/flash-dump.bin"
fi

# 2. Flash (erase + program + verify) without running; the run starts on the
#    later explicit reset so the LA capture window always covers the output.
if ! ocd "program $work/fw.bin 0x08000000 verify"; then
    echo "FAIL t22h: flashing failed" >&2
    tail -3 "$work/ocd.log" >&2
    exit 1
fi
sigrok-cli -d fx2lafw --config "samplerate=$la_sr" --time "$la_ms" \
    --output-file "$work/la.sr" >"$work/la.log" 2>&1 &
cap=$!
if ! ocd "reset run"; then
    echo "FAIL t22h: reset failed" >&2
    tail -3 "$work/ocd.log" >&2
    wait "$cap" || true
    exit 1
fi
wait "$cap" || { echo "FAIL t22h: the LA capture failed" >&2; tail -3 "$work/la.log" >&2; exit 1; }

# 3. Decode the UART frame on the wired LA channel and compare byte for byte.
#    Channel binding uses '=' (sigrok pd channel option); the wire carries the
#    MCU's TX, so bind the decoder's tx channel.
sigrok-cli -i "$work/la.sr" -P "uart:tx=$la_channel:baudrate=115200" \
    -A uart=tx-data >"$work/uart.txt" 2>"$work/decode.log" || {
    echo "FAIL t22h: UART decode failed" >&2; tail -3 "$work/decode.log" >&2; exit 1; }
python3 - "$work/uart.txt" "$work/uart.bin" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
out = bytearray()
for line in open(src, encoding="utf-8", errors="replace"):
    line = line.rstrip("\n")
    # sigrok 0.5.2 annotates as "uart-1: XX" (class name omitted with -A);
    # match the trailing hex byte instead of a class prefix.
    m = re.search(r":\s*([0-9a-fA-F]{2})\s*$", line)
    if m:
        out.append(int(m.group(1), 16))
open(dst, "wb").write(bytes(out))
PY
if cmp -s "$work/uart.bin" "$here/expected.out"; then
    echo "ok   t22h: UART bytes from PA2 match expected.out"
    echo "t22h: OK (TCIF/TEIF lines included; see $work/uart.bin)"
    exit 0
fi
echo "FAIL t22h: UART bytes differ from expected.out" >&2
echo "  got : $(od -An -c "$work/uart.bin" | head -3 | tr '\n' ' ')" >&2
echo "  want: $(od -An -c "$here/expected.out" | head -3 | tr '\n' ' ')" >&2
exit 1
