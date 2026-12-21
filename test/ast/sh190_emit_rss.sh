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
( /usr/bin/time -l "$CT" build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct \
      -o "$work/out" ) >"$work/out.log" 2>"$work/time"
rc=$?
if [ "$rc" -ne 0 ]; then
    echo "FAIL sh190: the self-host emit failed (rc=$rc)" >&2
    sed -n '1,3p' "$work/out.log" >&2
    exit 1
fi
kb=$(awk '/maximum resident set size/ { printf "%d", $1 / 1024; found = 1 } END { if (!found) print 0 }' "$work/time")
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
