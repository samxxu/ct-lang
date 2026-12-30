#!/bin/sh
# SH-209 DG-09 stage II tail (DG09-TOZERO): every migratable (b) singleton
# store is a function-local static; only the ABI-touching g_pkg stays at file
# scope (separate decision card, D-117).
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209tozero.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/tozero: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/dg09_tozero_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/dg09_tozero_state_check.py --check >"$work/check.out" 2>&1; then
    ok "all tail (b) stores are function-local static; only g_pkg stays at file scope"
else
    bad "tail state shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1 && \
   grep -q 'a_mutable_defs=0.*target 0' "$work/dg09a.out"; then
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out")"
else
    bad "dg09 (a) scan" "$(head -3 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=1*baseline=130*ns_stateful_types=5*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
        *) bad "dg09 (b) numbers" "$first" ;;
    esac
else
    bad "dg09 (b) ratchet" "$(head -4 "$work/dg09b.out" | tr '\n' ' ')"
fi
if awk -F '\t' '$1=="b_mutable_defs"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 130 \
    && awk -F '\t' '$1=="ns_stateful_types"{print $2}' tools/gates/dg09-scope-baseline.tsv | grep -qx 26; then
    ok "dg09 baseline still b=130 / types=26 (frozen snapshot, no raise)"
else
    bad "dg09 baseline" "the frozen b/types baseline moved"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=1*scan=1*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi
ct=${1:-}
if [ -n "$ct" ]; then
    case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac
    if "$ct" examples/01_greeter/greeter.ct -o "$work/g.c" >"$work/g.out" 2>&1 && \
       cc -std=c99 "$work/g.c" -o "$work/g" >/dev/null 2>&1 && \
       "$work/g" | grep -q "Hello, I'm Tom, age 36"; then
        ok "behaviour smoke: greeter compiles and runs"
    else
        bad "behaviour smoke greeter" "$(sed -n '1,4p' "$work/g.out")"
    fi
fi
echo
[ "$fail" -eq 0 ] && echo "p209_tozero: OK"
exit "$fail"
