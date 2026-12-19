#!/bin/sh
# REQ-HW-020 P1 / A8 (debug): breakpoints and source mapping must work on the
# generated code, and the mapping must point back at the .ct source.
#
# A8 asks whether debugging is "acceptable": breakpoint, variable watch, source
# mapping. The sharpest of those is the mapping -- if `break main` lands on a
# line of the generated C instead of the .ct the developer wrote, the debugger
# is useless for the language the project is actually written in.
#
# The probe therefore asserts two things, not one:
#   1. GDB attaches and stops at `main`;
#   2. the reported location names the .ct file, not prog.c / generated output.
#
# Runs Renode's GDB server inside a container: the portable Renode build is
# linux/arm64 and cannot execute on a macOS host directly.
#
# What it proves: breakpoints work and source mapping points at .ct.
# P1 adds variable watch over a Ct-level struct (a second -O0 build, since
# -O1 optimizes the fields away).
#
# Usage: sh test/hardware/p1-debug/run.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../../.." && pwd)
board="$root/test/baremetal-renode"
ctast="${1:-}"
armcc=${ARMCC:-arm-none-eabi-gcc}
renode_dir=${RENODE_LINUX_DIR:-$root/.temp/renode-linux}
image=${P1DBG_IMAGE:-docker.io/library/ubuntu:24.04}

[ -n "$ctast" ] || { echo "FAIL p1dbg: usage: run.sh <ct-ast>" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL p1dbg: not executable: $ctast" >&2; exit 1; }
[ -d "$board" ] || { echo "skip p1dbg: carrier $board missing" >&2; exit 77; }
command -v "$armcc" >/dev/null 2>&1 || { echo "skip p1dbg: $armcc not found" >&2; exit 77; }
command -v podman >/dev/null 2>&1 || { echo "skip p1dbg: podman missing" >&2; exit 77; }
[ -x "$renode_dir/renode" ] || { echo "skip p1dbg: $renode_dir/renode missing" >&2; exit 77; }

work=${P1DBG_WORK:-$root/.temp/p1-debug}
rm -rf "$work" 2>/dev/null
mkdir -p "$work/c" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 1) emit + build with debug symbols (-g is what A8 needs; the other probes
# deliberately omit it)
if ! ( cd "$root" && "$ctast" build --freestanding --c-boundary=allow --emit-c \
        "$here/prog.ct" -o "$work/c" ) >"$work/ct.log" 2>&1; then
    echo "FAIL p1dbg: ct build failed" >&2
    sed 's/^/  /' "$work/ct.log" >&2
    exit 1
fi
if ! grep -q '^#line .*prog\.ct' "$work/c/prog.c"; then
    echo "FAIL p1dbg: the emitted C carries no #line back to the .ct source" >&2
    echo "  without it, A8's source mapping cannot work at all" >&2
    exit 1
fi
echo "ok   the emitted C carries #line back to prog.ct"

if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O1 -g -Wall -Wextra \
        -I "$board" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$work/c/prog.c" -o "$work/fw.elf" 2>"$work/cc.log"; then
    echo "FAIL p1dbg: the cross build failed" >&2
    sed 's/^/  /' "$work/cc.log" >&2
    exit 1
fi
echo "ok   the firmware builds with -g"

# 2) Renode GDB server + GDB attach, inside one container
podman run --rm --platform linux/arm64 \
    -v "$root":"$root" \
    -v "$renode_dir":/renode:ro \
    -w "$root" ubuntu:24.04 sh -c "
        apt-get update -qq >/dev/null 2>&1
        apt-get install -y -qq gdb-multiarch >/dev/null 2>&1 || exit 90
        /renode/renode --disable-gui --plain -P -1 \
          -e 'mach create \"stm32f4\"' \
          -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
          -e 'sysbus LoadELF @$work/fw.elf' \
          -e 'machine StartGdbServer 3333' >$work/renode.log 2>&1 &
        sleep 12
        if [ \"\$(grep -c 'GDB server' $work/renode.log)\" -lt 1 ]; then
            echo 'NO_GDB_SERVER'
            exit 91
        fi
        gdb-multiarch -q -batch $work/fw.elf \
          -ex 'set confirm off' \
          -ex 'target remote :3333' \
          -ex 'break main' \
          -ex 'continue' \
          -ex 'info line *\$pc' \
          -ex 'info registers pc' >$work/gdb.log 2>&1
        cat $work/gdb.log
    " >"$work/container.log" 2>&1
rc=$?

if [ "$rc" -eq 90 ]; then
    echo "FAIL p1dbg: gdb-multiarch could not be installed in the container" >&2
    exit 1
fi
if [ "$rc" -eq 91 ]; then
    echo "FAIL p1dbg: Renode did not start its GDB server" >&2
    tail -5 "$work/renode.log" 2>/dev/null | sed 's/^/  /' >&2
    exit 1
fi
if grep -q 'Breakpoint 1 at' "$work/container.log"; then
    echo "ok   GDB attached to Renode's server and resolved the breakpoint"
else
    echo "FAIL p1dbg: GDB did not reach the breakpoint" >&2
    tail -12 "$work/container.log" | sed 's/^/  /' >&2
    exit 1
fi

# 3) the reported source must be the .ct file, not the generated C
if grep -qE 'Line [0-9]+ of "[^"]*prog\.ct"' "$work/container.log"; then
    loc=$(grep -oE 'Line [0-9]+ of "[^"]*prog\.ct"' "$work/container.log" | head -1)
    echo "ok   source mapping points at the .ct source: $loc"
else
    echo "FAIL p1dbg: the mapping does not name prog.ct" >&2
    echo "  a breakpoint reported against the generated C is useless to a Ct" >&2
    echo "  developer; check the #line directives survive the toolchain" >&2
    grep -iE 'Line [0-9]+ of' "$work/container.log" | head -3 | sed 's/^/  /' >&2
    exit 1
fi

# 4) A8 variable watch: at -O1 the struct fields are optimized out, so build
# the same .ct program at -O0 and inspect the Ct-level struct in the debugger.
if ! "$armcc" -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard \
        -ffreestanding -nostdlib -O0 -g -Wall -Wextra \
        -I "$board" -I "$work/c" -T "$board/link.ld" \
        "$board/startup.c" "$board/clock.c" "$board/dma.c" "$board/board.c" \
        "$work/c/prog.c" -o "$work/fw-O0.elf" 2>"$work/cc-O0.log"; then
    echo "FAIL p1dbg: the -O0 debug build failed" >&2
    sed 's/^/  /' "$work/cc-O0.log" >&2
    exit 1
fi
if [ -s "$work/cc-O0.log" ]; then
    echo "FAIL p1dbg: the -O0 debug build emitted warnings" >&2
    sed 's/^/  /' "$work/cc-O0.log" >&2
    exit 1
fi

podman run --rm --platform linux/arm64 \
    -v "$root":"$root" \
    -v "$renode_dir":/renode:ro \
    -w "$root" ubuntu:24.04 sh -c "
        apt-get update -qq >/dev/null 2>&1
        apt-get install -y -qq gdb-multiarch >/dev/null 2>&1 || exit 90
        /renode/renode --disable-gui --plain -P -1 \
          -e 'mach create \"stm32f4\"' \
          -e 'machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl' \
          -e 'sysbus LoadELF @$work/fw-O0.elf' \
          -e 'machine StartGdbServer 3334' >$work/renode-O0.log 2>&1 &
        sleep 12
        timeout 45 gdb-multiarch -q -batch $work/fw-O0.elf \
          -ex 'set confirm off' \
          -ex 'target remote :3334' \
          -ex 'break main' \
          -ex 'continue' \
          -ex 'break uart_putu' \
          -ex 'continue' \
          -ex 'up' \
          -ex 'printf \"var:phase=%d\\n\", m.phase' \
          -ex 'printf \"var:ticks=%d\\n\", m.ticks' >$work/gdb-var.log 2>&1
        cat $work/gdb-var.log
    " >"$work/container-var.log" 2>&1
rc=$?
if [ "$rc" -eq 90 ]; then
    echo "FAIL p1dbg: gdb-multiarch could not be installed for the variable watch" >&2
    exit 1
fi
if ! grep -q '^var:phase=0$' "$work/container-var.log" \
   || ! grep -q '^var:ticks=3$' "$work/container-var.log"; then
    echo "FAIL p1dbg: GDB could not observe the Ct struct fields" >&2
    tail -16 "$work/container-var.log" | sed 's/^/  /' >&2
    exit 1
fi
echo "ok   GDB observed the Ct struct fields (phase=0, ticks=3 at -O0)"

echo "p1dbg: OK"
exit 0
