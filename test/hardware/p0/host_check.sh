#!/bin/sh
# Host-side check for the P0 firmware logic (D-28 follow-up, 2026-12-17).
#
# Renode has no RP2040 model (no board .repl, no USB controller), so the D-28
# plan of replaying the firmware in an emulator cannot work as written. This is
# the substitute: the state machine lives in `p0_logic.h.ct` with no hardware in
# it, and this probe compiles it for the host with `ct build` and compares the
# output with `host_check_expected.out`.
#
# What it proves: the state machine, the labels, the tick accounting, and the
# whole compiler path that lowers them. What it does NOT prove: the USB CDC
# transport -- only the board can show that, and `run.sh` still does it once.
#
# Usage: sh test/hardware/p0/host_check.sh <ct-ast>
# Exit: 0 green, 1 red, 77 skip.
set -u
here=$(cd -- "$(dirname -- "$0")" && pwd)
ct="${1:-}"
[ -n "$ct" ] || { echo "FAIL p0host: usage: host_check.sh <ct-ast>" >&2; exit 1; }
[ -x "$ct" ] || { echo "FAIL p0host: not executable: $ct" >&2; exit 1; }

work=$(mktemp -d "${TMPDIR:-/tmp}/p0host.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

cp "$here/p0_logic.h.ct" "$here/host_check.ct" "$work/" || exit 1
rm -rf "$work/.ctbuild" "$work/bin"

if ! ( cd "$work" && TMPDIR="$work" "$ct" build -I . host_check.ct -o "$work/bin" ) \
        >"$work/build.log" 2>&1; then
    echo "FAIL p0host: ct build failed: $(tail -3 "$work/build.log" | tr '\n' ' ')" >&2
    exit 1
fi
echo "ok   the logic unit compiles for the host with ct build"

if [ ! -x "$work/bin" ]; then
    echo "FAIL p0host: no binary produced" >&2
    exit 1
fi

"$work/bin" >"$work/out.txt" 2>&1
rc=$?
echo "ok   the host binary ran (exit $rc)"

if [ "$rc" -ne 0 ]; then
    echo "FAIL p0host: the firmware logic itself reports failure (ticks != 3)" >&2
    sed 's/^/  /' "$work/out.txt" >&2
    exit 1
fi

if cmp -s "$here/host_check_expected.out" "$work/out.txt"; then
    echo "ok   the host output matches host_check_expected.out"
else
    echo "FAIL p0host: the host output differs from host_check_expected.out" >&2
    diff "$here/host_check_expected.out" "$work/out.txt" | head -10 >&2 || true
    exit 1
fi

echo "p0host: OK"
exit 0
