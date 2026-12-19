#!/bin/sh
# Run every hardware probe that can execute here, and say plainly what each one
# proves and which ones cannot run.
#
# The individual probes are deliberately small and single-purpose; this is the
# one command to run before a P1 session, and the one a reviewer can point at.
# It does NOT replace them -- each still owns its own red/green evidence.
#
# Skips are not failures: a probe whose toolchain is absent reports 77 and the
# summary says so. Failures are always failures.
#
# Usage: sh test/hardware/run-all.sh <ct-ast> [probe ...]
# Exit: 0 all runnable probes green, 1 any red, 77 nothing could run.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
ctast="${1:-}"
shift 2>/dev/null || true

[ -n "$ctast" ] || { echo "usage: run-all.sh <ct-ast> [probe ...]" >&2; exit 1; }
[ -x "$ctast" ] || { echo "FAIL: not executable: $ctast" >&2; exit 1; }

# probe:what it proves
ALL="p0 p1-isr p1-nested p1-dma p1-mem p1-abi p1-size p1-debug p1-rtos p1-stack p1-faultinject p1-timing p1-volatile p1-logic"

if [ "$#" -gt 0 ]; then
    probes="$*"
else
    probes=$ALL
fi

ran=0
passed=0
failed=0
skipped=0
failed_names=""
skipped_names=""

for p in $probes; do
    runner="$here/$p/run.sh"
    if [ ! -f "$runner" ]; then
        echo "FAIL: no runner at $runner" >&2
        failed=$((failed + 1))
        failed_names="$failed_names $p(missing)"
        continue
    fi
    printf '%-10s ' "$p"
    out=$(sh "$runner" "$ctast" 2>&1)
    rc=$?
    case "$rc" in
        0)
            passed=$((passed + 1))
            ran=$((ran + 1))
            echo "PASS"
            ;;
        77)
            skipped=$((skipped + 1))
            skipped_names="$skipped_names $p"
            reason=$(printf '%s\n' "$out" | grep -i '^skip' | head -1)
            echo "SKIP  ${reason:-<no reason given>}"
            ;;
        *)
            failed=$((failed + 1))
            ran=$((ran + 1))
            failed_names="$failed_names $p"
            echo "FAIL  (rc=$rc)"
            printf '%s\n' "$out" | grep -iE 'FAIL|error' | head -3 | sed 's/^/    /'
            ;;
    esac
done

echo
echo "hardware probes: $passed passed, $failed failed, $skipped skipped"
[ -n "$failed_names" ] && echo "  failed:$failed_names"
[ -n "$skipped_names" ] && echo "  skipped:$skipped_names  (toolchain absent -- not a failure, but no evidence either)"

if [ "$failed" -gt 0 ]; then
    echo "run-all: FAIL"
    exit 1
fi
if [ "$ran" -eq 0 ]; then
    echo "run-all: nothing ran (all skipped)"
    exit 77
fi
echo "run-all: OK"
exit 0
