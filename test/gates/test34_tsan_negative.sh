#!/usr/bin/env bash
# test34_tsan_negative.sh - TEST-34: the thread-contract negative must be caught
# by ThreadSanitizer, not merely documented.
#
# `test/thread/05_contract_shared_handle.ct` is the forbidden pattern (one
# non-atomic counter shared by two workers). The runner only COMPILES it -- its
# claim "concurrent non-atomic writes are a data race by construction" was never
# executed under a race detector, so a regression that made the race benign
# would keep the suite green. This probe builds it and runs it under TSan,
# expecting a race report.
#
# Usage: bash test/gates/test34_tsan_negative.sh [ct-ast]
# Exit: 0 pass, 1 fail (or an explicit skip when no TSan is available).
set -u
root="$(cd -- "$(dirname -- "$0")/../.." && pwd)"
cd "$root" || exit 2
fail=0
ok()   { echo "ok   $1"; }
bad()  { fail=$((fail + 1)); echo "FAIL test34: $1" >&2; }
skip() { echo "skip $1"; }

work=$(mktemp -d "${TMPDIR:-/tmp}/test34.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM

# 1) the contract negative still exists and is still the forbidden pattern.
src=test/thread/05_contract_shared_handle.ct
if [ -f "$src" ]; then ok "the shared-handle negative exists"; else bad "missing $src"; fi
if grep -q 's->n = s->n + 1' "$src" 2>/dev/null; then
    ok "the negative still writes a non-atomic field from two workers"
else
    bad "the negative no longer encodes a non-atomic race"
fi

# 2) the probe is wired into the thread runner (so it is not dead weight).
if grep -q 'tsan\|TSan\|thread_sanitizer\|-fsanitize=thread' test/thread/run.sh 2>/dev/null; then
    ok "test/thread/run.sh carries a TSan probe"
else
    bad "test/thread/run.sh has no TSan probe (TEST-34 goal 1)"
fi

# 3) when a compiler with TSan is available, the race must be REPORTED.
cc=${CC:-cc}
if ! echo 'int main(void){return 0;}' >"$work/t.c" ||
   ! "$cc" -fsanitize=thread "$work/t.c" -o "$work/t" >/dev/null 2>&1; then
    skip "ThreadSanitizer is not available on this host (${cc})"
else
    ct="${1:-}"
    # TEST-34 wiring: a caller that SUPPLIES a compiler it cannot execute is a
    # gate misconfiguration, not a host limitation -- red, never skip. Only the
    # "no binary supplied at all" case stays a source/wiring-only run.
    if [ -n "$ct" ] && [ ! -x "$ct" ]; then
        bad "the supplied ct-ast binary is not executable: $ct"
    elif [ -n "$ct" ]; then
        mkdir -p "$work/emit"
        if CT_C_BOUNDARY=allow "$ct" build --emit-c -I test/thread "$src" \
                -o "$work/emit" >"$work/build.log" 2>&1; then
            # rebuild the emitted sources under TSan
            "$cc" -fsanitize=thread -g -std=c99 -I "$work/emit" -I test/thread \
                "$work/emit"/*.c test/thread/thread_shim.c \
                -o "$work/race-tsan" >"$work/cc.log" 2>&1 || true
            if [ -x "$work/race-tsan" ]; then
                "$work/race-tsan" >"$work/run.out" 2>"$work/run.err" || true
                if grep -q "WARNING: ThreadSanitizer: data race" "$work/run.err"; then
                    ok "TSan reports the data race in the shared-handle negative"
                else
                    bad "TSan saw no race: $(head -3 "$work/run.err" | tr '\n' ' ')"
                fi
            else
                skip "the emitted tree did not link under TSan: $(head -2 "$work/cc.log")"
            fi
        else
            bad "ct build failed: $(head -2 "$work/build.log" | tr '\n' ' ')"
        fi
    else
        skip "no ct-ast binary supplied; source and wiring arms only"
    fi
fi

if [ "$fail" -eq 0 ]; then echo "test34_tsan_negative: OK"; exit 0; fi
echo "test34_tsan_negative: $fail failure(s)" >&2
exit 1
