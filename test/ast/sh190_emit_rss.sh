#!/usr/bin/env bash
# SH-190: the self-host emit must stay within a bounded peak RSS.
# Measurement: one `--emit-c` of the compiler itself, peak resident set.
set -u
CT=${1:?usage: sh190_emit_rss.sh <ct-ast>}
case "$CT" in /*) ;; *) CT=$(cd -- "$(dirname -- "$0")/../.." && pwd)/$CT ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh190.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
mkdir -p "$work/out"
# SH-190 judges the COMPILER's peak, not its children: `ct build` forks cc/ar,
# and `/usr/bin/time -l` reports the largest of the whole tree (a linker easily
# outgrows the emitter). Emitting through the single-file path keeps the process
# count at one, so the number means what the card says it means.
( /usr/bin/time -l "$CT" build --emit-c -I selfhost/ct-ast \
      selfhost/ct-ast/main.ct -o "$work/out" ) >"$work/out.log" 2>"$work/time"
rc=$?
if [ "$rc" -ne 0 ]; then
    echo "FAIL sh190: the self-host emit failed (rc=$rc)" >&2
    sed -n '1,3p' "$work/out.log" >&2
    exit 1
fi
if [ ! -f "$work/out/main.c" ] && [ -z "$(ls -A "$work/out" 2>/dev/null)" ]; then
    echo "FAIL sh190: the emit produced no product" >&2
    exit 1
fi
kb=$(awk '/maximum resident set size/ { v = $1 } END { printf "%d", v / 1024 }' "$work/time")
if [ "$kb" -le 0 ]; then
    echo "FAIL sh190: no RSS was measured" >&2
    sed -n '1,5p' "$work/time" >&2
    exit 1
fi
mb=$(( kb / 1024 ))
printf '  self-host emit peak RSS: %d MB\n' "$mb"
# The emit used to keep every 4 KiB/64 KiB scratch block until exit; a bounded
# build needs well under 1 GiB.
if [ "$mb" -le 512 ]; then
    echo "ok   self-host emit peak RSS within 512 MB"
    exit 0
fi
echo "FAIL sh190: self-host emit peak RSS ${mb} MB exceeds 512 MB" >&2
exit 1
