#!/bin/sh
#
# lib_contract.sh - TEST-32: the `--lib` contract surface is full and must not
# follow the caller's or the library's internal call graph.
#
# D-038 §2.5: `ct build --lib` + `.abi.h` is the ABI contract. Every loaded
# layer unit, every `pub`, every instance and vtable is part of it; pruning is
# only for self-consumption products (`--emit-c`, the default executable).
# SH-133 must never trim this surface, so this gate locks it before SH-133
# lands and keeps it locked afterwards.
#
# The three fixtures under test/ast/lib_contract/ share one exported signature
# and differ only in their private bodies:
#
#   a  builds/prints/releases an owning `String`
#   b  only borrows a `Str` view (a different internal call graph, same ABI)
#   c  exports a struct whose field names `Vec<String>` (a type-only edge)
#
# a and b must have the same archive symbol set and the same `.abi.h`; c's
# archive must carry the Vec/String/Str families. The layer `.c`/`.h`/`.o` set
# and the symbol-family counts are pinned by the G6 rows in
# test/codegen-baseline.tsv.
#
# Usage: sh test/ast/lib_contract.sh <ct-ast>
# Exit: 0 all assertions pass, 1 otherwise.
set -u

ctast=${1:?usage: lib_contract.sh <ct-ast>}
case "$ctast" in
    /*) ;;
    *) ctast=$(cd "$(dirname "$ctast")" && pwd)/$(basename "$ctast") ;;
esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${CT_SHORT_TMP:-${TMPDIR:-/tmp}}/libcontract.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

export CT_CORE_DIR="$root/lib/core"
export CT_C_BOUNDARY=allow
cc=${CC:-cc}
nm=${NM:-nm}
fixtures="$root/test/ast/lib_contract"
baseline="${LIB_CONTRACT_BASELINE:-$root/test/codegen-baseline.tsv}"

fail=0
pass=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL lib-contract: %s\n' "$1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=$((fail + 1)); }

build() { # <case> <outdir>
    case_name=$1
    out=$2
    mkdir -p "$out" || return 1
    ( cd "$fixtures/$case_name" && "$ctast" build --lib -I . lib/x.h.ct \
        --outdir "$out" ) >"$work/$case_name.log" 2>&1
}

# The archive's global defined symbols, leading platform underscore removed.
nm_set() { # <archive> <outfile>
    "$nm" -g --defined-only "$1" 2>"$work/nm.err" \
        | awk 'NF >= 3 && $2 ~ /^[TDBR]$/ { print $3 }' \
        | sed 's/^_//' | LC_ALL=C sort -u >"$2"
}

family_count() { # <nm-set> <family>
    grep -c "^$2" "$1" 2>/dev/null || true
}

baseline_count() { # <family>
    [ -f "$baseline" ] || { echo ""; return; }
    awk -F'\t' -v fam="$1" '$1 == "G6" && $2 == fam { print $8; found = 1 }
        END { if (!found) print "" }' "$baseline"
}

echo "== build three contract fixtures =="
for c in a b c; do
    if build "$c" "$work/$c" >/dev/null 2>&1; then
        ok "build $c"
    else
        bad "build $c" "$(tail -n 3 "$work/$c.log" | tr '\n' ' ')"
    fi
done
[ -f "$work/a/libx.a" ] || { echo "lib-contract: FAIL (fixture a produced no archive)" >&2; exit 1; }

echo "== A1: loaded layer units are all present and archived =="
layers="Vec Option Result Str String U16Str U16String"
for u in $layers; do
    missing=""
    [ -f "$work/a/$u.c" ] || missing="$missing $u.c"
    [ -f "$work/a/$u.o" ] || missing="$missing $u.o"
    case "$u" in
        String) [ -f "$work/a/String_.h" ] || missing="$missing String_.h" ;;
        *)      [ -f "$work/a/$u.h" ] || missing="$missing $u.h" ;;
    esac
    if [ -z "$missing" ]; then
        ok "layer unit $u: .c/.o/header present"
    else
        bad "layer unit $u present" "missing$missing"
    fi
done
"ar" t "$work/a/libx.a" 2>"$work/ar.err" | grep '\.o$' | LC_ALL=C sort >"$work/ar.list"
want_objs=""
for u in $layers; do want_objs="$want_objs$u.o
"; done
want_objs="${want_objs}x.o"
if printf '%s\n' "$want_objs" | LC_ALL=C sort >"$work/ar.want" \
   && cmp -s "$work/ar.want" "$work/ar.list"; then
    ok "archive lists the 7 layer objects + the library object"
else
    bad "archive lists the 7 layer objects + the library object" \
        "$(diff "$work/ar.want" "$work/ar.list" | head -n 6 | tr '\n' ' ')"
fi

echo "== A2: symbol-family counts match the G6 baseline =="
nm_set "$work/a/libx.a" "$work/a.nm"
for fam in ct_Vec_ ct_Option_ ct_Result_ ct_Str_ ct_String_ ct_U16Str_ ct_U16String_; do
    want=$(baseline_count "$fam")
    got=$(family_count "$work/a.nm" "$fam")
    if [ -z "$want" ]; then
        bad "G6 baseline row for $fam" "no row in test/codegen-baseline.tsv"
    elif [ "$got" -eq "$want" ]; then
        ok "symbol family $fam = $got (baseline)"
    else
        bad "symbol family $fam = $got (baseline $want)"
    fi
done

echo "== A3: a and b differ inside, but not in the contract =="
if [ -f "$work/b/libx.a" ]; then
    nm_set "$work/b/libx.a" "$work/b.nm"
    if cmp -s "$work/a.nm" "$work/b.nm"; then
        ok "a and b have the same archive symbol set"
    else
        bad "a and b have the same archive symbol set" \
            "$(diff "$work/a.nm" "$work/b.nm" | head -n 8 | tr '\n' ' ')"
    fi
    if cmp -s "$work/a/x.abi.h" "$work/b/x.abi.h"; then
        ok "a and b have the same .abi.h"
    else
        bad "a and b have the same .abi.h" "$(diff "$work/a/x.abi.h" "$work/b/x.abi.h" | head -n 6 | tr '\n' ' ')"
    fi
    # The two private bodies are genuinely different, so the equality above is
    # a contract statement, not a copy of the same fixture.
    if grep -q 'ct_String_release' "$work/a/x.c" \
       && ! grep -q 'ct_String_release' "$work/b/x.c"; then
        ok "a and b really have different private call graphs"
    else
        bad "a and b really have different private call graphs"
    fi
fi

echo "== A4: a type-only Vec<String> edge enters the contract =="
if [ -f "$work/c/libx.a" ]; then
    nm_set "$work/c/libx.a" "$work/c.nm"
    for fam in ct_Vec_ ct_String_ ct_Str_; do
        n=$(family_count "$work/c.nm" "$fam")
        if [ "$n" -gt 0 ]; then
            ok "c archive carries $fam ($n)"
        else
            bad "c archive carries $fam" "0 symbols"
        fi
    done
else
    bad "c archive" "missing"
fi

echo "== A5: .abi.h stays declarations-only; LANG-51 layout gate =="
abi="$work/a/x.abi.h"
if [ -f "$abi" ] && ! grep -q '{' "$abi"; then
    ok ".abi.h carries no layout body"
else
    bad ".abi.h carries no layout body"
fi
if sh "$root/test/ast/lang51_export_layout.sh" "$ctast" >"$work/lang51.log" 2>&1; then
    ok "lang51 export-layout gate green"
else
    bad "lang51 export-layout gate" "$(tail -n 3 "$work/lang51.log" | tr '\n' ' ')"
fi

echo "== A6: repeated build is identical; no consumer input =="
if build a "$work/a2" >/dev/null 2>&1; then
    nm_set "$work/a2/libx.a" "$work/a2.nm"
    if cmp -s "$work/a.nm" "$work/a2.nm" \
       && cmp -s "$work/a/x.abi.h" "$work/a2/x.abi.h"; then
        ok "two builds have the same symbol set and .abi.h"
    else
        bad "two builds have the same symbol set and .abi.h"
    fi
else
    bad "repeat build a"
fi

echo
if [ "$fail" -eq 0 ]; then
    printf 'lib-contract: OK (%d checks)\n' "$pass"
    exit 0
fi
printf 'lib-contract: FAIL (%d passed, %d failed)\n' "$pass" "$fail"
exit 1
