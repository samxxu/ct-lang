#!/bin/sh
# SH-195: the D3/D4 per-slice fixtures read the main dogfood table through
# `dogfood_metrics.py --print-main`. SH-230 added a second (ADT) table to
# `--print`; the SH-195 fixtures used to assume `--print` had only the main
# table, so they silently read ADT rows as main-table rows. Run every D2/D3/D4
# fixture (and the SH-230 A1 output contract) so a future output change cannot
# break the SH-195 evidence again.
#
# Usage: sh test/gates/sh195_metrics_consumers.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
root=${1:-$here}
cd "$root" || exit 1
work=$(mktemp -d "${TMPDIR:-/tmp}/sh195m.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
fail=0
nfail=0
n=0
for f in test/gates/d2_*.sh test/gates/d3_*.sh test/gates/d4_*.sh test/gates/sh230_adt_signals.sh; do
    [ -f "$f" ] || continue
    n=$((n + 1))
    if sh "$f" "$root" >"$work/out" 2>&1; then
        :
    else
        echo "FAIL sh195_metrics_consumers: $f" >&2
        tail -4 "$work/out" >&2
        nfail=$((nfail + 1))
        fail=1
    fi
done
if [ "$n" -lt 45 ]; then
    echo "FAIL sh195_metrics_consumers: only $n fixtures found (expected 45)" >&2
    exit 1
fi
if [ "$fail" -eq 0 ]; then
    echo "sh195_metrics_consumers: OK ($n fixtures)"
    exit 0
fi
echo "sh195_metrics_consumers: $nfail failure(s) in $n fixtures" >&2
exit 1
