#!/bin/sh
#
# sh132_cleanup.sh - SH-132 generated-C emitter cleanup.
#
# Usage: sh test/ast/sh132_cleanup.sh <ct-ast-binary>
#
# One gate per SH-132 scope item, all read from `--emit-c` products of the
# TEST-30 corpus:
#   CQ-3   a `return` edge runs its `defer` bodies once; no unreachable copy
#          is printed after the `return` (examples/42_defer);
#   CQ-4   an explicit `release()` suppresses the automatic release of the same
#          handle (examples/53_match_adt);
#   CQ-7/8 no translation unit carries a duplicate `#include` or a duplicate
#          function prototype;
#   CQ-9   shim attributes keep the canonical `__attribute__((unused))`
#          spelling (no token-spaced copy);
#   CQ-10  aggregate initialisers use `, ` and leave no doubled spaces;
#   CQ-12  generated internal names are single-underscore `_ct_*`, not the
#          implementation-reserved `__ct_*`; no `(struct X *)self` self-cast.
set -u

CT="${1:?usage: sh132_cleanup.sh <ct-ast-binary>}"
[ -x "$CT" ] || { echo "FAIL: not executable: $CT" >&2; exit 1; }
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root" || exit 1
work="$(mktemp -d "${TMPDIR:-/tmp}/ct-sh132.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
export CT_CORE_DIR="$root/lib/core"

pass=0
fail=0
ok()  { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s%s\n' "$1" "${2:+: $2}"; fail=$((fail + 1)); }

corpora="
greeter|examples/01_greeter/greeter.ct
market|examples/02_market/market.ct
receivers|examples/03_receivers/receivers.ct
generic_min|examples/16_generic_min/generic_min.ct
generic_bound|examples/21_generic_bound/generic_bound.ct
generic_stack|examples/23_generic_stack/generic_stack.ct
wordcount|examples/25_wordcount/wordcount.ct
generic_trait|examples/39_generic_trait/generic_trait.ct
defer|examples/42_defer/prog.ct
atomic|examples/44_atomic_counter/prog.ct
error_return|examples/45_error_return_contract/prog.ct
slice|examples/51_slice/prog.ct
match_adt|examples/53_match_adt/prog.ct
functor|examples/66_functor/prog.ct
trait_default|examples/73_trait_default/trait_default.ct
"

emit="$work/emit"
mkdir -p "$emit"
for spec in $corpora; do
    slug="${spec%%|*}"
    src="${spec#*|}"
    if ! "$CT" --c-boundary=allow --emit-c "$src" -o "$emit/$slug.c" >"$work/$slug.emit" 2>&1; then
        bad "emit $slug" "$(tail -n 1 "$work/$slug.emit")"
    fi
done

# ------------------------------------------------------------------ CQ-3
if [ -f "$emit/defer.c" ]; then
    awk '/^static .*ct_load\(void\) \{/{f=1} f{print} f&&/^\}/{exit}' \
        "$emit/defer.c" >"$work/defer-load.c"
    nflush=$(grep -c 'printf("flush db' "$work/defer-load.c" || true)
    nclose=$(grep -c 'printf("close db' "$work/defer-load.c" || true)
    if [ "$nflush" -eq 1 ] && [ "$nclose" -eq 1 ]; then
        ok "CQ-3 defer bodies run once on the return edge"
    else
        bad "CQ-3 defer bodies on the return edge" \
            "flush=$nflush close=$nclose (expected 1 each)"
    fi
    retline=$(grep -n 'return ' "$work/defer-load.c" | tail -n 1 | cut -d: -f1)
    lastcleanup=$(grep -n 'printf("flush db\|printf("close db' "$work/defer-load.c" |
                 tail -n 1 | cut -d: -f1)
    if [ -n "$retline" ] && [ -n "$lastcleanup" ] && [ "$lastcleanup" -lt "$retline" ]; then
        ok "CQ-3 no cleanup block after the return"
    else
        bad "CQ-3 no cleanup block after the return" \
            "return line ${retline:-none}, last cleanup line ${lastcleanup:-none}"
    fi
else
    bad "CQ-3 defer sample did not emit"
fi

# ------------------------------------------------------------------ CQ-4
if [ -f "$emit/match_adt.c" ]; then
    nrel=$(grep -c 'ct_String_release(&body);' "$emit/match_adt.c" || true)
    if [ "$nrel" -eq 1 ]; then
        ok "CQ-4 explicit release suppresses the automatic release"
    else
        bad "CQ-4 explicit release suppresses the automatic release" \
            "$nrel release(s) of body (expected 1)"
    fi
else
    bad "CQ-4 match_adt sample did not emit"
fi

# ------------------------------------------------------------- CQ-7/8
dup_inc=0
dup_proto=0
checked=0
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit/$slug.c"
    [ -f "$f" ] || continue
    checked=$((checked + 1))
    inc_total=$(grep -c '^#include' "$f" || true)
    inc_uniq=$(grep '^#include' "$f" | sort -u | wc -l | tr -d ' ')
    dup_inc=$((dup_inc + inc_total - inc_uniq))
    proto_total=$(grep -cE '^[A-Za-z_][^=;]*\);[[:space:]]*$' "$f" || true)
    proto_uniq=$(grep -E '^[A-Za-z_][^=;]*\);[[:space:]]*$' "$f" | sort -u | wc -l | tr -d ' ')
    dup_proto=$((dup_proto + proto_total - proto_uniq))
done
if [ "$checked" -eq 15 ] && [ "$dup_inc" -eq 0 ]; then
    ok "CQ-8 no duplicate #include in any TU"
else
    bad "CQ-8 no duplicate #include in any TU" \
        "$dup_inc duplicate(s) over $checked corpus"
fi
if [ "$checked" -eq 15 ] && [ "$dup_proto" -eq 0 ]; then
    ok "CQ-7 no duplicate prototype in any TU"
else
    bad "CQ-7 no duplicate prototype in any TU" \
        "$dup_proto duplicate(s) over $checked corpus"
fi

# ----------------------------------------------------------- CQ-9/10
bad_attr=0
bad_space=0
dollar=0
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit/$slug.c"
    [ -f "$f" ] || continue
    n=$(grep -c '__attribute__ ( ' "$f" || true)
    bad_attr=$((bad_attr + n))
    n=$(grep -c ',  \|  ,' "$f" || true)
    bad_space=$((bad_space + n))
    n=$(grep -o '\$' "$f" | wc -l | tr -d ' ')
    dollar=$((dollar + n))
done
if [ "$bad_attr" -eq 0 ]; then
    ok "CQ-9 attributes keep the canonical __attribute__((...)) spelling"
else
    bad "CQ-9 attributes keep the canonical __attribute__((...)) spelling" \
        "$bad_attr token-spaced attribute group(s)"
fi
if [ "$bad_space" -eq 0 ]; then
    ok "CQ-10 aggregate initialisers have no doubled spaces"
else
    bad "CQ-10 aggregate initialisers have no doubled spaces" \
        "$bad_space doubled-space line(s)"
fi
if [ "$dollar" -eq 0 ]; then
    ok "CQ-9 no '\$' identifier in any TU"
else
    bad "CQ-9 no '\$' identifier in any TU" "$dollar occurrence(s)"
fi

# -------------------------------------------------------------- CQ-12
reserved=0
selfcast=0
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit/$slug.c"
    [ -f "$f" ] || continue
    n=$(grep -o '__ct_[A-Za-z0-9_]*' "$f" | wc -l | tr -d ' ')
    reserved=$((reserved + n))
    n=$(grep -cE '\([A-Za-z_][A-Za-z0-9_ ]*\*\)self;' "$f" || true)
    selfcast=$((selfcast + n))
done
if [ "$reserved" -eq 0 ]; then
    ok "CQ-12 generated internals use the single-underscore _ct_* spelling"
else
    bad "CQ-12 generated internals use the single-underscore _ct_* spelling" \
        "$reserved __ct_* occurrence(s)"
fi
if [ "$selfcast" -eq 0 ]; then
    ok "CQ-12 no (struct X *)self self-cast"
else
    bad "CQ-12 no (struct X *)self self-cast" "$selfcast cast(s)"
fi

# ------------------------------------------------------------------ P3
ident=0
paren=0
maxwide=0
for spec in $corpora; do
    slug="${spec%%|*}"
    f="$emit/$slug.c"
    [ -f "$f" ] || continue
    n=$(grep -c 'ct_str_append_lit' "$f" || true)
    ident=$((ident + n))
    n=$(grep -o '_retain(&(' "$f" | wc -l | tr -d ' ')
    paren=$((paren + n))
    n=$(awk 'length > m { m = length } END { print m + 0 }' "$f")
    [ "$n" -gt "$maxwide" ] && maxwide=$n
done
if [ "$ident" -eq 0 ]; then
    ok "P3 no identity ct_str_append_lit macro/call"
else
    bad "P3 no identity ct_str_append_lit macro/call" "$ident occurrence(s)"
fi
if [ "$paren" -eq 0 ]; then
    ok "P3 retain takes a plain place (no '&(...)')"
else
    bad "P3 retain takes a plain place (no '&(...)')" "$paren occurrence(s)"
fi
if [ "$maxwide" -le 170 ]; then
    ok "P3 longest generated line <= 170 columns ($maxwide)"
else
    bad "P3 longest generated line <= 170 columns" "$maxwide columns"
fi
# Header guards need the CT_ prefix; compile mode emits none, so build the
# multi shape once.
mkdir -p "$work/multi"
if "$CT" build --c-boundary=allow --emit-c examples/01_greeter/greeter.ct \
        -o "$work/multi" >"$work/multi.log" 2>&1; then
    mkdir -p "$work/multi2"
    "$CT" build --c-boundary=allow --emit-c \
        examples/tour/12_multiunit/pub_globals/main.ct -o "$work/multi2" \
        >"$work/multi2.log" 2>&1 || true
    badguard=0
    for h in "$work"/multi/*.h "$work"/multi2/*.h; do
        [ -f "$h" ] || continue
        g=$(sed -n 's/^#ifndef \(.*\)$/\1/p' "$h" | head -n 1)
        case "$g" in CT_*) ;; *) badguard=$((badguard + 1));; esac
    done
    if [ "$badguard" -eq 0 ]; then
        ok "P3 every header guard carries the CT_ prefix"
    else
        bad "P3 every header guard carries the CT_ prefix" "$badguard guard(s)"
    fi
else
    bad "P3 multi --emit-c build" "$(tail -n 1 "$work/multi.log")"
fi

printf '\nsh132-cleanup: %d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
