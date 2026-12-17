#!/bin/sh
# REQ-HW-020 P0 (D-27): the emitted C must build into a flashable RP2040 image.
#
# The firmware is ordinary Ct over the Pico SDK headers. `uart.ct` is emitted
# with `ct --emit-c`, then compiled and linked with the *real* ARM toolchain
# (arm-none-eabi-gcc + newlib + the SDK's own startup and linker script). A
# green run proves the compiler's output is accepted by a toolchain it was
# never written against -- not merely that Ct can print to a host terminal.
#
# Toolchain: the Homebrew `arm-none-eabi-gcc` ships *without* newlib, so the
# link fails with `cannot find -lc`. Per AGENTS section 8.3 the verified
# toolchain runs in a Podman container instead. `PICO_NO_PICOTOOL=1` skips the
# optional picotool host utility (it is only needed for `picotool info` and
# `picotool uf2`; this probe converts the ELF itself, see below).
#
# The UF2 is assembled by this script from `p0.bin`, because picotool is the
# one piece of the SDK that is not available in the container image. The
# format is pinned by a structural check (magic numbers, block count, family),
# so a corrupt image fails here rather than on the board.
#
# Modes (P0_MODE):
#   auto (default): podman with a Linux amd64 image -> podman; otherwise skip.
#   podman: require podman.
#   host: use a host arm-none-eabi-gcc (only if it has newlib).
#
# Usage: sh test/hardware/p0/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip (no usable toolchain).
set -u

root=$(cd -- "$(dirname -- "$0")/../../.." && pwd)
here="$root/test/hardware/p0"
ct="${1:-}"
mode="${P0_MODE:-auto}"
image="${P0_IMAGE:-docker.io/wischner/gcc-arm-none-eabi}"
sdk="${PICO_SDK_PATH:-$HOME/pico-sdk}"

[ -n "$ct" ] || { echo "FAIL p0: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ct" ] || { echo "FAIL p0: not executable: $ct" >&2; exit 1; }
[ -d "$sdk" ] || { echo "skip p0: PICO_SDK_PATH not found ($sdk)"; exit 77; }

work=$(mktemp -d "${TMPDIR:-/tmp}/ct-p0.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# P0_OUT: where to keep the flashable image. The work dir is removed on exit,
# so a caller that wants to drag the .uf2 onto a mounted RPI-RP2 volume needs a
# copy that outlives this script.
out="${P0_OUT:-}"

# 0) the firmware logic on the host first -- it is the cheap check, and it runs
# on every change. See host_check.sh for why Renode is not the answer here.
if ! sh "$here/host_check.sh" "$ct" >"$work/host.log" 2>&1; then
    echo "FAIL p0: host-side logic check failed:" >&2
    sed 's/^/  /' "$work/host.log" >&2
    exit 1
fi
echo "ok   the firmware logic passes on the host (see host_check.sh)"

# 1) the compiler must emit C for the firmware (no host include in the way).
# Emitted from inside test/hardware/p0 so the banner records the same relative
# path the committed uart.generated.c carries; an absolute path would make the
# REQ-HW-021 comparison fail on a path-only difference.
# The firmware imports `p0_logic.h.ct`, so it needs multi-file mode. Both the
# board image and the host check therefore exercise ONE implementation of the
# state machine -- previously the firmware kept a second copy, which could
# drift silently.
mkdir -p "$work/emit/"
if ! ( cd "$root" && TMPDIR="$work" "$ct" build --c-boundary=allow --emit-c \
        -I test/hardware/p0 test/hardware/p0/uart.ct -o "$work/emit/" ) \
        >"$work/emit.log" 2>&1; then
    echo "FAIL p0: ct build --emit-c failed: $(head -3 "$work/emit.log" | tr '\n' ' ')" >&2
    exit 1
fi
cp "$work/emit/uart.c" "$work/uart.c"
cp "$work/emit/p0_logic.c" "$work/p0_logic.c"
cp "$work/emit/p0_logic.h" "$work/p0_logic.h"
cp "$work/emit/ct_runtime.c" "$work/ct_runtime.c"
cp "$work/emit/ct_runtime.h" "$work/ct_runtime.h"
if ! grep -q 'pico/stdlib.h' "$work/uart.c"; then
    echo "FAIL p0: emitted C does not include the SDK header" >&2
    exit 1
fi
echo "ok   ct build --emit-c produced C for the Pico SDK (firmware + logic unit)"

# REQ-HW-021: the emitted C is a versioned artefact. It is committed so the
# firmware can be rebuilt without a Ct toolchain, and so a compiler upgrade
# shows up as a reviewable diff instead of a silent change. A mismatch means
# either the .ct changed without re-emitting, or the compiler changed -- both
# need a human look before the image ships.
# Provenance (REQ-HW-021 验收项「`ct -v`/sha 记录；生成 C 与二进制可追溯」):
# the committed PROVENANCE records which compiler produced the artefacts and
# what they hashed to, so a binary can be traced back to a compiler build. This
# runs BEFORE the per-unit comparison so a stale manifest is reported on its own
# terms rather than as a generic C mismatch.
prov="$here/PROVENANCE"
if [ ! -f "$prov" ]; then
    echo "FAIL p0: PROVENANCE missing (REQ-HW-021)" >&2
    exit 1
fi
gen_version=$("$ct" -v 2>&1 | sed -n 's/^ct v\([0-9.]*\).*/\1/p')
rec_version=$(sed -n 's/^ct_version=//p' "$prov")
if [ "$gen_version" != "$rec_version" ]; then
    echo "FAIL p0: PROVENANCE says ct $rec_version, this compiler is $gen_version" >&2
    echo "  re-emit the units, refresh PROVENANCE, and commit both (REQ-HW-021)" >&2
    exit 1
fi
for base in uart p0_logic; do
    rec_sum=$(sed -n "s/^${base}_sha256=//p" "$prov")
    got_sum=$( ( cd "$here" && shasum -a 256 "$base.generated.c" ) | cut -d' ' -f1)
    if [ "$rec_sum" != "$got_sum" ]; then
        echo "FAIL p0: PROVENANCE $base sha256 does not match $base.generated.c" >&2
        exit 1
    fi
done
echo "ok   PROVENANCE records ct $gen_version and both artefact hashes (REQ-HW-021)"

# Both units are committed artefacts: the firmware entry point and the logic it
# imports. Compare each against what this compiler just produced.
for pair in "uart:uart.c" "p0_logic:p0_logic.c"; do
    base=${pair%%:*}
    gen="$here/$base.generated.c"
    if [ ! -f "$gen" ]; then
        echo "FAIL p0: $base.generated.c is not committed (REQ-HW-021)" >&2
        echo "  emit both units: ct build --c-boundary=allow --emit-c -I test/hardware/p0 test/hardware/p0/uart.ct -o <dir>/" >&2
        exit 1
    fi
    if cmp -s "$gen" "$work/$base.c"; then
        echo "ok   $base.generated.c matches this compiler's output (REQ-HW-021)"
    else
        echo "FAIL p0: $base.generated.c differs from the current compiler output" >&2
        echo "  review the diff, then re-emit and commit it (REQ-HW-021: upgrades must diff)" >&2
        diff "$gen" "$work/$base.c" | head -12 >&2 || true
        exit 1
    fi
done

cp "$here/uart.ct" "$here/expected.out" "$work/" 2>/dev/null
cat >"$work/CMakeLists.txt" <<'EOC'
cmake_minimum_required(VERSION 3.13)
include($ENV{PICO_SDK_PATH}/external/pico_sdk_import.cmake)
project(p0 C CXX ASM)
set(CMAKE_C_STANDARD 11)
pico_sdk_init()
add_executable(p0 uart.c p0_logic.c ct_runtime.c)
target_link_libraries(p0 pico_stdlib)
pico_enable_stdio_uart(p0 1)
# D-29: the board step captures /dev/cu.usbmodem*, which only exists when the
# USB CDC interface is built in. Without this the firmware enumerates as a
# plain UART device and one of the D-28 <=3 flashes is wasted.
pico_enable_stdio_usb(p0 1)
EOC

build_arm() { # runs inside the toolchain; $1 = work dir
    rm -rf "$1/build"
    cmake -S "$1" -B "$1/build" -DPICO_BOARD=pico -DPICO_NO_PICOTOOL=1 \
        >"$1/cmake.log" 2>&1 || return 1
    cmake --build "$1/build" -j2 >"$1/build.log" 2>&1 || return 1
    arm-none-eabi-objcopy -O binary "$1/build/p0.elf" "$1/p0.bin" || return 1
    return 0
}

case "$mode" in
    host)
        if ! arm-none-eabi-gcc -print-file-name=libc.a 2>/dev/null | grep -q '/libc.a'; then
            echo "skip p0: host arm-none-eabi-gcc has no newlib"
            exit 77
        fi
        PICO_SDK_PATH="$sdk" build_arm "$work" || {
            echo "FAIL p0: build failed: $(tail -3 "$work/build.log" 2>/dev/null | tr '\n' ' ')" >&2
            exit 1
        }
        ;;
    podman|auto)
        if ! command -v podman >/dev/null 2>&1; then
            [ "$mode" = auto ] && { echo "skip p0: podman unavailable"; exit 77; }
            echo "FAIL p0: podman required but missing" >&2
            exit 1
        fi
        if ! podman image exists "$image" >/dev/null 2>&1; then
            [ "$mode" = auto ] && { echo "skip p0: image $image not present"; exit 77; }
            echo "FAIL p0: image $image not present (podman pull --platform linux/amd64 $image)" >&2
            exit 1
        fi
        podman run --rm --platform linux/amd64 \
            -v "$work:/w" -v "$sdk:/pico-sdk:ro" -w /w \
            -e PICO_SDK_PATH=/pico-sdk "$image" \
            sh -c 'rm -rf build && cmake -S . -B build -DPICO_BOARD=pico -DPICO_NO_PICOTOOL=1 >cmake.log 2>&1 && cmake --build build -j2 >build.log 2>&1 && arm-none-eabi-objcopy -O binary build/p0.elf p0.bin' \
            >"$work/podman.log" 2>&1 || {
            echo "FAIL p0: container build failed: $(tail -3 "$work/build.log" 2>/dev/null | tr '\n' ' ')" >&2
            exit 1
        }
        ;;
    *) echo "FAIL p0: unknown P0_MODE=$mode" >&2; exit 1 ;;
esac

if [ ! -s "$work/p0.bin" ]; then
    echo "FAIL p0: no firmware binary produced" >&2
    exit 1
fi

# D-29: the board step captures /dev/cu.usbmodem*, so the image must actually
# contain the USB CDC driver. `pico_enable_stdio_usb` alone does not put it
# there (it needs TinyUSB, and the firmware must call stdio_init_all), so this
# greps the linked ELF rather than trusting the CMake flag.
if ! podman run --rm --platform linux/amd64 -v "$work:/w:ro" -w /w "$image" \
        arm-none-eabi-nm /w/build/p0.elf >"$work/nm.txt" 2>/dev/null; then
    if [ "$mode" = host ]; then
        arm-none-eabi-nm "$work/build/p0.elf" >"$work/nm.txt" 2>/dev/null || true
    fi
fi
if grep -q ' T stdio_usb_init$' "$work/nm.txt" 2>/dev/null; then
    echo "ok   the image carries the USB CDC driver (stdio_usb_init linked)"
else
    echo "FAIL p0: no stdio_usb_init in the ELF -- /dev/cu.usbmodem* would not appear" >&2
    echo "  build the firmware with stdio_init_all() and pico_enable_stdio_usb(p0 1)" >&2
    echo "  and make sure the pico-sdk lib/tinyusb submodule is initialised" >&2
    exit 1
fi
size=$(wc -c <"$work/p0.bin" | tr -d ' ')
echo "ok   the emitted C links with the ARM toolchain (p0.bin, ${size} bytes)"

# 2) Pack the UF2 with picotool, not by hand. A hand-rolled packer shipped
# twice with the wrong geometry (292-byte blocks, then 476-byte payloads); the
# bootrom rejects anything but 256-byte payloads *silently*, so two MSC drags
# never reached flash (D-30). picotool's own output is the reference.
if ! command -v picotool >/dev/null 2>&1; then
    echo "FAIL p0: picotool not found (brew install picotool); it packs the UF2" >&2
    exit 1
fi
if ! picotool uf2 convert "$work/p0.bin" "$work/p0.uf2" --family rp2040 \
        >"$work/uf2.log" 2>&1; then
    echo "FAIL p0: picotool uf2 convert failed: $(tail -2 "$work/uf2.log" | tr '\n' ' ')" >&2
    exit 1
fi

# 3) assert picotool's geometry independently of picotool itself: every block
# 512 bytes with a 256-byte payload (D-30).
if ! python3 - "$work/p0.uf2" <<'PY'
import struct, sys
d = open(sys.argv[1], "rb").read()
assert len(d) % 512 == 0, "not 512-aligned: %d bytes" % len(d)
n = len(d) // 512
for i in range(n):
    o = i * 512
    m0, m1, fl, addr, size, seq, tot, fam = struct.unpack("<IIIIIIII", d[o:o+32])
    tail = struct.unpack("<I", d[o+508:o+512])[0]
    assert m0 == 0x0A324655 and m1 == 0x9E5D5157, "header magic block %d" % i
    assert tail == 0x0AB16F30, "tail magic block %d" % i
    assert size == 256, "payload size %d at block %d (UF2 requires 256)" % (size, i)
    assert seq == i and tot == n, "seq/count at block %d" % i
    assert fam == 0xE48BFF56, "family at block %d" % i
    assert addr == 0x10000000 + i * 256, "addr at block %d" % i
PY
then
    echo "FAIL p0: the UF2 geometry is not the 512/256 the bootrom expects (D-30)" >&2
    exit 1
fi
echo "ok   picotool packed a 512-byte-block / 256-byte-payload RP2040 UF2"

# P0_OUT: keep a copy that outlives the work dir.
if [ -n "$out" ]; then
    cp "$work/p0.bin" "$work/p0.uf2" "$out" || {
        echo "FAIL p0: cannot write P0_OUT=$out" >&2
        exit 1
    }
    echo "ok   kept p0.bin / p0.uf2 in $out"
fi

if [ ! -f "$here/expected.out" ]; then
    echo "FAIL p0: expected.out missing" >&2
    exit 1
fi
echo "ok   expected UART bytes pinned ($(wc -l <"$here/expected.out" | tr -d ' ') lines)"
echo "p0: OK"

# 3) board evidence, when present: the bytes captured from the board must equal
# expected.out exactly. The file is written once by the USER (BOOTSEL + serial
# capture, D-28 <=3 flashes), so its absence is a skip, not a failure -- the
# toolchain arm above is what this probe can prove on its own.
if [ ! -f "$here/uart.raw" ]; then
    echo "skip p0: no board evidence yet (test/hardware/p0/uart.raw)"
    echo "  board step (once, USER): hold BOOTSEL, drag ${out:+$out/}p0.uf2, then"
    echo "  capture /dev/cu.usbmodem* to test/hardware/p0/uart.raw"
    exit 0
fi
if cmp -s "$here/expected.out" "$here/uart.raw"; then
    echo "ok   board UART bytes match expected.out"
    echo "p0: board verified"
    exit 0
fi
echo "FAIL p0: board UART bytes differ from expected.out" >&2
diff "$here/expected.out" "$here/uart.raw" | head -8 >&2 || true
echo "  od -c of the board capture:" >&2
od -c "$here/uart.raw" 2>/dev/null | head -10 >&2
exit 1
