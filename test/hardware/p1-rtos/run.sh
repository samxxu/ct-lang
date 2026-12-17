#!/bin/sh
# REQ-HW-020 P1 (RTOS candidate): Ct main hands control to FreeRTOS, two tasks
# exchange work through a queue, and the byte output is exactly right.
#
# D-32 asks for "ISR + DMA 通道 + RTOS 候选经 Renode STM32 模型承载". The carrier
# already ships a FreeRTOS probe (`test/baremetal-renode/freertos/`), but its
# runner refuses to start off Linux ("skip: needs Linux Renode (CI)"). On macOS
# that means the RTOS candidate is never exercised locally. This wrapper runs
# the SAME fixture through containers so both platforms get the evidence.
#
# What it proves: Ct can hand the CPU to a real RTOS kernel, the kernel's tasks
# and queue run, and the output is byte-exact.
# What it does NOT prove: preemption latency, priority inversion, stack
# headroom per task -- those are A3/A4/A7 material.
#
# Usage: sh test/hardware/p1-rtos/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode/freertos"
kernel=${FREERTOS_KERNEL:-$root/.temp/FreeRTOS-Kernel}
renode_dir=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
ctast="${1:-}"
arm_image=${P1_RTOS_ARM_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}
renode_image=${P1_RTOS_RENODE_IMAGE:-docker.io/library/ubuntu:24.04}

[ -n "$ctast" ] || { echo "FAIL p1rtos: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1rtos: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1rtos: fixture $board missing" >&2; exit 77; }
[ -d "$kernel" ] || { echo "skip p1rtos: FreeRTOS kernel missing at $kernel" >&2; exit 77; }
[ -x "$renode_dir/renode" ] || { echo "skip p1rtos: $renode_dir/renode missing" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1rtos: podman missing" >&2; exit 77; }

work=${P1RTOS_WORK:-$root/.temp/p1-rtos}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" "$work/out" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 1) emit
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$board/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1rtos: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
[ -f "$work/c/prog.c" ] || { echo "FAIL p1rtos: no prog.c produced" >&2; exit 1; }
echo "ok   ct build --freestanding emitted prog.c"

cat >"$work/build.sh" <<'EOS'
#!/bin/sh
set -u
R="$1"; H="$R/test/baremetal-renode/freertos"; K="$2"; W="$3"
CC=arm-none-eabi-gcc
CF="-mcpu=cortex-m4 -mthumb -mfloat-abi=soft -ffreestanding -O1 -w"
IN="-I $H -I $K/include -I $K/portable/GCC/ARM_CM3"
for f in tasks queue list; do
    $CC $CF $IN -c "$K/$f.c" -o "$W/$f.o" || exit 1
done
$CC $CF $IN -c "$K/portable/GCC/ARM_CM3/port.c" -o "$W/port.o" || exit 1
$CC $CF $IN -c "$K/portable/MemMang/heap_4.c" -o "$W/heap.o" || exit 1
$CC -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -ffreestanding -nostdlib -O1 \
    -Wall -Wextra $IN -T "$H/link.ld" \
    "$H/startup.c" "$H/board.c" "$H/rtos.c" "$H/libc_min.c" "$W/c/prog.c" \
    "$W/tasks.o" "$W/queue.o" "$W/list.o" "$W/port.o" "$W/heap.o" \
    -o "$W/fw.elf" 2>"$W/cc.log" || exit 1
[ -s "$W/cc.log" ] && exit 1
exit 0
EOS
chmod +x "$work/build.sh"

# 2) kernel + firmware must be built where newlib exists (the host toolchain
# has none, so this is the ARM container)
podman run --rm --platform linux/amd64 \
    -v "$root":"$root" -w "$root" "$arm_image" \
    sh "$work/build.sh" "$root" "$kernel" "$work" >"$work/build.log" 2>&1
brc=$?
if [ "$brc" -ne 0 ]; then
    echo "FAIL p1rtos: the FreeRTOS link failed" >&2
    sed 's/^/  /' "$work/cc.log" 2>/dev/null | head -8 >&2
    head -6 "$work/build.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   FreeRTOS + firmware link with no warnings"

# 3) run under Renode (arm64 image: the portable Renode build is aarch64)
podman run --rm --platform linux/arm64 \
    -v "$root":"$root" -v "$renode_dir":/renode:ro -w "$root" "$renode_image" \
    sh -c "HOME='$work/out' timeout 120 /renode/renode --disable-gui --plain -P -1 \
        -e 'mach create \"stm32f4\"' \
        -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
        -e 'sysbus LoadELF @$work/fw.elf' \
        -e 'sysbus.usart2 CreateFileBackend @$work/out/uart.txt' \
        -e 'start' -e 'sleep 8' -e 'quit'" >"$work/renode.log" 2>&1
if [ ! -s "$work/out/uart.txt" ]; then
    echo "FAIL p1rtos: Renode produced no UART output" >&2
    tail -6 "$work/renode.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   the firmware ran under Renode"

# 4) byte-exact output
if cmp -s "$board/prog.expected.out" "$work/out/uart.txt"; then
    echo "ok   UART output matches prog.expected.out byte for byte"
else
    echo "FAIL p1rtos: UART output differs from prog.expected.out" >&2
    diff "$board/prog.expected.out" "$work/out/uart.txt" | head -8 | sed 's/^/  /' >&2
    od -c "$work/out/uart.txt" 2>/dev/null | head -4 | sed 's/^/  /' >&2
    exit 1
fi

echo "p1rtos: OK"
exit 0
