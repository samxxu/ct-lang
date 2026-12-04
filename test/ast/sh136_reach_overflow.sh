#!/usr/bin/env bash
#
# sh136_reach_overflow.sh - SH-136: the module planner must follow the grown
# unit table and must not use fixed 64-row tables.
#
# Two regressions, one planner function (`ct_spell_plan_add_mappro`):
#
#   A. a build with more than MAX_UNITS units. The baseline stored the import
#      closure as `int reach[MAX_UNITS]` (64) while the unit table grows on
#      demand (S1a-0 C1), so a 70-unit program wrote six ints past the array.
#      A plain build happens to survive the stack clobber; only an ASan/UBSan
#      compiler reports it. This harness therefore expects a sanitized ct-ast
#      -- `selfhost/check-sanitizers.sh` hands it the one it just built.
#
#   B. the map-prologue dedupe table. The baseline used `char seen[64][256]`:
#      after 64 distinct lines it stopped remembering new ones (a repeat of a
#      line past #64 was printed again), and it stored long lines truncated
#      (a repeat of the first long line was not recognized). Duplicate
#      `#include` / `#define` text is not a memory error, but the fixed rows
#      are a silent capacity limit, not a language rule. B uses only two
#      units, so it stays red on the baseline even without ASan.
#
# Usage: bash test/ast/sh136_reach_overflow.sh <sanitized ct-ast>
# Exit: 0 all assertions pass, 1 otherwise, 2 usage.
set -u

if [ $# -ne 1 ]; then
    echo "usage: sh136_reach_overflow.sh <sanitized ct-ast>" >&2
    exit 2
fi
ctast=$1
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/sh136.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

# Keep the caller's sanitizer options when they exist; the defaults make a
# standalone run abort on the first UBSan report instead of continuing.
ASAN_OPTIONS=${ASAN_OPTIONS:-detect_leaks=0}
UBSAN_OPTIONS=${UBSAN_OPTIONS:-halt_on_error=1:print_stacktrace=1}
export ASAN_OPTIONS UBSAN_OPTIONS

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh136: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '     %s\n' "$2" >&2; }

has_sanitizer_report() { # <log>
    grep -Eq 'AddressSanitizer|UndefinedBehaviorSanitizer|runtime error:' "$1"
}
report_head() { # <log>
    grep -E 'runtime error:|AddressSanitizer|UndefinedBehaviorSanitizer|error:' "$1" \
        | head -n 3 | tr '\n' ' '
}

# ---------------------------------------------------------------------------
# A. 70 units: the unit table is past MAX_UNITS (64)
# ---------------------------------------------------------------------------
nunits=70
fix="$work/fix"
out="$work/out"
mkdir -p "$fix" "$out" || exit 1

# main imports u0..u69. Imported units must be `.h.ct` (only a header unit is
# importable), and the namespace must match the directory-relative path.
: >"$fix/main.ct" || exit 1
for i in $(seq 0 $((nunits - 1))); do
    mkdir -p "$fix/u$i" || exit 1
    printf 'namespace u%d;\n\npub int f%d(void) { return %d; }\n' \
        "$i" "$i" "$i" >"$fix/u$i/u$i.h.ct" || exit 1
    printf 'import u%d::u%d;\n' "$i" "$i" >>"$fix/main.ct" || exit 1
done
printf '\nint main(void) { printf("sh136 ok\\n"); return 0; }\n' \
    >>"$fix/main.ct" || exit 1

"$ctast" build --emit-c "$fix/main.ct" -o "$out" >"$work/emit.log" 2>&1
st=$?
if [ "$st" -ne 0 ]; then
    bad "A: the $nunits-unit build failed (exit $st)" "$(report_head "$work/emit.log")"
elif has_sanitizer_report "$work/emit.log"; then
    bad "A: ct-ast emitted a sanitizer report" "$(report_head "$work/emit.log")"
else
    ok "A: $nunits-unit build: exit 0, no sanitizer report"
fi

# `--emit-c` (multi) writes one `.c` per user unit plus `ct_runtime.c`; the
# built-in layer is folded into the runtime. Count the user TUs so a silently
# dropped/not-loaded unit cannot pass the gate.
nuser=$(find "$out" -maxdepth 1 -type f -name '*.c' ! -name 'ct_runtime.c' | wc -l | tr -d ' ')
if [ "$nuser" -ge "$nunits" ]; then
    ok "A: unit table grew past MAX_UNITS ($nuser user .c files, need >= $nunits)"
else
    bad "A: only $nuser user .c files were emitted (need >= $nunits)" \
        "the build did not load the whole 70-unit closure"
fi
if [ -f "$out/u69.c" ]; then
    ok "A: the last unit (u69) produced its .c"
else
    bad "A: u69.c is missing" "the 70th unit was not emitted"
fi

# ---------------------------------------------------------------------------
# B. one mapping unit with >64 prologue lines and a long repeated line
# ---------------------------------------------------------------------------
seen_fix="$work/seen"
seen_out="$work/seen-out"
mkdir -p "$seen_fix" "$seen_out" || exit 1
printf 'import m;\n\nint main(void) { return 0; }\n' >"$seen_fix/main.ct" || exit 1
# 260 'a's make the distinguishing tail sit past byte 255 of the line.
pad=$(printf '%*s' 260 '' | tr ' ' a)
{
    printf '#define SH136_PAD %s TAIL_ONE\n' "$pad"
    printf '#define SH136_PAD %s TAIL_ONE\n' "$pad"   # repeat of a long line
    printf '#define SH136_PAD %s TAIL_TWO\n' "$pad"   # distinct, only tail differs
    i=0
    while [ "$i" -lt 70 ]; do
        printf '#define SH136_M%d %d\n' "$i" "$i"
        i=$((i + 1))
    done
    printf '#define SH136_M69 69\n'                    # repeat past line #64
    printf '#include <stdint.h>\n'
    printf '#include <stdint.h>\n'                     # duplicate include
} >"$seen_fix/m.m.ct" || exit 1

"$ctast" build --emit-c "$seen_fix/main.ct" -o "$seen_out" >"$work/seen.log" 2>&1
st=$?
if [ "$st" -ne 0 ]; then
    bad "B: the map-prologue fixture failed to build (exit $st)" "$(report_head "$work/seen.log")"
elif has_sanitizer_report "$work/seen.log"; then
    bad "B: ct-ast emitted a sanitizer report" "$(report_head "$work/seen.log")"
else
    ok "B: map-prologue fixture: exit 0, no sanitizer report"
fi

seen_c="$seen_out/main.c"
count_in_seen_c() { # <extended-regex>
    c=$(grep -cE -- "$1" "$seen_c" 2>/dev/null)
    [ -n "$c" ] || c=0
    printf '%s' "$c"
}
if [ -f "$seen_c" ]; then
    got=$(count_in_seen_c 'TAIL_ONE$')
    if [ "$got" -eq 1 ]; then
        ok "B: a repeated long line is emitted once (seen remembers the full line)"
    else
        bad "B: the repeated long line appears $got times, want 1" \
            "the dedupe row truncated the remembered line"
    fi
    got=$(count_in_seen_c 'TAIL_TWO$')
    if [ "$got" -eq 1 ]; then
        ok "B: the long sibling line with a shared 255-byte prefix survives"
    else
        bad "B: TAIL_TWO appears $got times, want 1"
    fi
    got=$(count_in_seen_c '^#define SH136_M69 69$')
    if [ "$got" -eq 1 ]; then
        ok "B: a line past the 64th distinct entry is still deduped"
    else
        bad "B: SH136_M69 is emitted $got times, want 1" \
            "the dedupe table stopped remembering after 64 rows"
    fi
    got=$(count_in_seen_c '^#define SH136_M')
    if [ "$got" -eq 70 ]; then
        ok "B: all 70 distinct macros are emitted once"
    else
        bad "B: $got SH136_M macro lines, want 70"
    fi
    got=$(count_in_seen_c '^#include <stdint.h>$')
    if [ "$got" -eq 1 ]; then
        ok "B: a duplicate include is emitted once"
    else
        bad "B: the duplicate include appears $got times, want 1"
    fi
else
    bad "B: $seen_c was not written" "the map prologue fixture produced no product"
fi

if [ "$fail" -eq 0 ]; then
    printf 'sh136-reach-overflow: OK (%d checks)\n' "$pass"
else
    printf 'sh136-reach-overflow: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
fi
[ "$fail" -eq 0 ]
