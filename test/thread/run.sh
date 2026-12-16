#!/bin/sh
# THREAD-1 / T1 · thread-language probe suite.
#
# Scope: language-layer evidence only.  The thread API, handle and context
# lifecycle live in a probe C shim (thread_shim.c); no compiler, lib/core or
# product runtime unit is built, changed or linked.
#
#   01_own_move        own factory-return move, one owner, one Drop
#   02_atomic_all      atomic int/long/bool/void *, seq_cst ct_atomic_*
#   03_thread_entry    C fn-pointer + void *context entry, own handoff
#   04_no_send_sync    Send/Sync stay ordinary identifiers
#   05_contract_*      compile-only + TSan: shared handle is a contract, not a
#                      check -- and the forbidden pattern provably races
#   06_gap_cast_chain  (T*)x->f keeps the cast parentheses (T3-C1)
#   07_gap_own_param   negative: `own` in a parameter position is rejected
#   contract_check.sh  documentation-contract assertions
#
# Usage: sh test/thread/run.sh [ct-ast]
#
# Without an argument the frozen seed is built (D-022) into a private temp
# directory.  The probes are C-interop by design (stdlib + the pthread shim),
# so this runner — and only this runner — sets CT_C_BOUNDARY=allow.
set -u

root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
suit=test/thread
CC=${CC:-cc}
ct=${1:-}
work=$(mktemp -d "${TMPDIR:-/tmp}/ct-thread.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

pass=0
fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  FAIL  %s: %s\n' "$1" "$2"; }

echo "cc: $CC"

if [ -z "$ct" ]; then
    ct="$work/ct-ast"
    echo "== build ct-ast from the frozen seed =="
    if ! CC="$CC" CFLAGS="-Wall -Wextra -std=c99" \
            sh selfhost/seed-ct.sh build "$ct" >"$work/seed.log" 2>&1; then
        echo "FAIL ct-ast: $(tail -1 "$work/seed.log")" >&2
        exit 1
    fi
fi
case "$ct" in
    /*) ;;
    *) ct="$root/$ct" ;;
esac
if [ ! -x "$ct" ]; then
    echo "FAIL: ct-ast is not executable: $ct" >&2
    exit 1
fi

export CT_C_BOUNDARY=allow

# emit <name>: ct-ast -> $work/<name>.c, empty stderr expected.
emit() {
    name=$1
    if ! "$ct" "$suit/$name.ct" -o "$work/$name.c" 2>"$work/$name.ct.err"; then
        bad "$name" "ct-ast: $(head -1 "$work/$name.ct.err")"
        return 1
    fi
    return 0
}

# run_probe <name>: emit, compile warning-free, run, byte-compare output.
run_probe() {
    name=$1
    emit "$name" || return
    if [ -s "$work/$name.ct.err" ]; then
        case "$name" in
            03_thread_entry)
                # The conservative leak lint cannot see the context handed to
                # the worker; the worker frees it. Keep that one line visible
                # but do not let any other diagnostic through unnoticed.
                if grep -v "potential leak: 'ctx'" "$work/$name.ct.err" | grep -q .; then
                    bad "$name" "ct-ast warning: $(head -1 "$work/$name.ct.err")"
                    return
                fi
                ;;
            *)
                bad "$name" "ct-ast warning: $(head -1 "$work/$name.ct.err")"
                return
                ;;
        esac
    fi
    if ! "$CC" -std=c11 -Wall -Wextra -pthread -I "$suit" \
            "$work/$name.c" "$suit/thread_shim.c" -o "$work/$name.bin" \
            2>"$work/$name.cc"; then
        bad "$name" "generated C did not build: $(head -1 "$work/$name.cc")"
        return
    fi
    if [ -s "$work/$name.cc" ]; then
        bad "$name" "generated C built with warnings: $(head -1 "$work/$name.cc")"
        return
    fi
    if ! "$work/$name.bin" >"$work/$name.out" 2>&1; then
        bad "$name" "the probe exited non-zero: $(head -1 "$work/$name.out")"
        return
    fi
    if ! diff -u "$suit/$name.expected.out" "$work/$name.out" >"$work/$name.diff"; then
        bad "$name" "output drifted"
        sed 's/^/  /' "$work/$name.diff" | head -12
        return
    fi
    ok "$name"
}

# compile_only <name>: accepted by ct-ast and cc, never executed.
compile_only() {
    name=$1
    emit "$name" || return
    if [ -s "$work/$name.ct.err" ]; then
        bad "$name" "ct-ast warning: $(head -1 "$work/$name.ct.err")"
        return
    fi
    if ! "$CC" -std=c11 -Wall -Wextra -I "$suit" -c \
            "$work/$name.c" -o "$work/$name.o" 2>"$work/$name.cc"; then
        bad "$name" "generated C did not compile: $(head -1 "$work/$name.cc")"
        return
    fi
    if [ -s "$work/$name.cc" ]; then
        bad "$name" "generated C built with warnings: $(head -1 "$work/$name.cc")"
        return
    fi
    ok "$name (compile-only; forbidden shared-handle pattern is never run)"
}

# reject_probe <name> <needle> <pos>: ct-ast must reject the fixture with
# <needle> at <pos>, write no product, and report exactly one diagnostic.
reject_probe() {
    name=$1
    needle=$2
    pos=$3
    rm -f "$work/$name.c"
    if "$ct" "$suit/$name.ct" -o "$work/$name.c" 2>"$work/$name.ct.err"; then
        bad "$name" "ct-ast accepted the fixture (expected: $needle)"
        return
    fi
    if ! grep -Fq -- "$needle" "$work/$name.ct.err"; then
        bad "$name" "expected '$needle', got: $(head -1 "$work/$name.ct.err")"
        return
    fi
    if ! grep -Fq "$suit/$name.ct:$pos: error:" "$work/$name.ct.err"; then
        bad "$name" "expected the diagnostic at $pos: $(head -1 "$work/$name.ct.err")"
        return
    fi
    if [ "$(grep -c 'error:' "$work/$name.ct.err")" -ne 1 ]; then
        bad "$name" "expected exactly one diagnostic: $(cat "$work/$name.ct.err")"
        return
    fi
    if [ -e "$work/$name.c" ]; then
        bad "$name" "a rejected fixture still wrote a product"
        return
    fi
    ok "$name (rejected: $needle)"
}

echo
echo "== behavioural probes =="
run_probe 01_own_move
run_probe 02_atomic_all
run_probe 03_thread_entry
run_probe 04_no_send_sync
run_probe 06_gap_cast_chain

echo
echo "== atomic emission: four types, seq_cst only =="
c="$work/02_atomic_all.c"
missing=
for t in '_Atomic(int)' '_Atomic(long)' '_Atomic(_Bool)' '_Atomic(void *)'; do
    grep -Fq -- "$t" "$c" || missing="$missing $t"
done
if [ -z "$missing" ]; then
    ok "emitted types: int / long / bool / void *"
else
    bad "02_atomic_all" "missing emitted type(s):$missing"
fi
# Every memory-order token emitted by the builtins must be seq_cst.  (The
# CAS helper wraps its two order arguments onto the next line, so a per-line
# grep would miss them; tokenising the whole unit is the honest check.)
orders=$(grep -o '__ATOMIC_[A-Z_]*' "$c" | sort -u)
if [ -z "$orders" ]; then
    bad "02_atomic_all" "no __ATOMIC_* token was emitted"
elif [ "$orders" = "__ATOMIC_SEQ_CST" ]; then
    ok "every __ATOMIC_* token is __ATOMIC_SEQ_CST"
else
    bad "02_atomic_all" "non-seq_cst memory order emitted: $(printf '%s' "$orders" | tr '\n' ' ')"
fi
if grep -Eq '__ATOMIC_(RELAXED|CONSUME|ACQUIRE|RELEASE|ACQ_REL)' "$c"; then
    bad "02_atomic_all" "a weaker/acquire-release memory order was emitted"
else
    ok "no memory order weaker than seq_cst is emitted"
fi

echo
echo "== contract-only probes =="
compile_only 05_contract_shared_handle

# TEST-34: `compile_only` claims the pattern "is a data race by construction"
# without ever executing it. Run it under ThreadSanitizer and require the report;
# a regression that made the race benign would otherwise keep this suite green.
# TSan is optional at the host level: an unavailable sanitizer is an explicit
# skip, never a silent pass.
echo
echo "== TSan race negative (TEST-34) =="
printf 'int main(void){return 0;}\n' >"$work/tsan-probe.c"
if "$CC" -fsanitize=thread "$work/tsan-probe.c" -o "$work/tsan-probe" >/dev/null 2>&1; then
    ok "ThreadSanitizer is available"
else
    printf '  skip  ThreadSanitizer is not available on this host (%s)\n' "$CC"
fi
if [ -x "$work/tsan-probe" ]; then
    mkdir -p "$work/tsan"
    if CT_C_BOUNDARY=allow "$ct" build --emit-c -I "$suit" \
            "$suit/05_contract_shared_handle.ct" -o "$work/tsan" \
            >"$work/tsan-build.log" 2>&1; then
        if "$CC" -fsanitize=thread -g -std=c99 -I "$work/tsan" -I "$suit" \
                "$work/tsan"/*.c "$suit/thread_shim.c" \
                -o "$work/tsan-race" >"$work/tsan-cc.log" 2>&1; then
            "$work/tsan-race" >"$work/tsan.out" 2>"$work/tsan.err" || true
            if grep -q "WARNING: ThreadSanitizer: data race" "$work/tsan.err"; then
                ok "the shared-handle negative races under TSan (TEST-34)"
            else
                bad "tsan-race" "TSan reported no data race: $(head -3 "$work/tsan.err" | tr '\n' ' ')"
            fi
        else
            bad "tsan-race" "did not link under TSan: $(head -2 "$work/tsan-cc.log" | tr '\n' ' ')"
        fi
    else
        bad "tsan-race" "ct build failed: $(head -2 "$work/tsan-build.log" | tr '\n' ' ')"
    fi
fi
reject_probe 07_gap_own_param "'own' is only allowed inside a function body" 25:14

echo
echo "== documentation contract =="
if sh "$suit/contract_check.sh"; then
    ok "contract check"
else
    bad "contract check" "documentation/compiler assertions failed"
fi

echo
echo "thread probes: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
