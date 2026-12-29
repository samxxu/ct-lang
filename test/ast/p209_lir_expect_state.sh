#!/bin/sh
# SH-209 DG-09 stage II: the LverNs1 session leaves the file scope.
#
# `lir/LirExpect.type.ct` kept its `LverNs1` instance in the file-scope value
# definition `static struct LverNs1 g_lver1_state;` (D-117 (b), register row
# `selfhost/ct-ast/lir/LirExpect.type.ct:40 g_lver1_state`).  The slice
# deletes that definition and holds the same process-lifetime instance in a
# function-local `static struct LverNs1` inside the existing
# `LverNs1::get()` accessor.  The same unit's `g_lver2_view` owner view is out
# of this slice and stays file-scope.  `--class b` drops 126 -> 125 and the
# register diffs to 0.
#
# `LverNs1::get()` already is the session accessor (Lower.h.ct calls it); its
# name/signature/visibility is unchanged.  No new `get()`, type, field, `char *`
# or goto is added; no static method through an instance handle (D-116); the
# LverNs1 type-cap row (host/2/13) is untouched.
#
# The probe has four parts:
#   * the static shape (tools/lir_expect_state_check.py): no g_lver1_state,
#     exactly one `LverNs1::get()` returning its single function-local static,
#     two LverNs1 fields, and g_lver2_view as the only remaining (b) row;
#   * the DG-09 gate: (a) 0, (b) 125 against the frozen 130 baseline, the
#     register lost only the g_lver1_state row and still diffs to 0;
#   * the compiler's own audit facts: g_lver2_view is the only file-scope
#     global and get() is a static member of LverNs1;
#   * the behaviour: a LIR verifier positive and a CT_LIR_FAULT negative
#     fixture stay green (the verifier reads its state through LverNs1::get()).
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_lir_expect_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209lirexpect.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/lir_expect: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/lir_expect_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/lir_expect_state_check.py --check >"$work/check.out" 2>&1; then
    ok "LverNs1 has no g_lver1_state file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "LverNs1 shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'LverNs1::get()' selfhost/ct-ast/lir/Lower.h.ct \
        && grep -Fq 'g_lver2_view.owner = LverNs1::get();' selfhost/ct-ast/lir/LirExpect.type.ct; then
    ok "the cross-unit LverNs1::get() caller and the LverNs2 view are unchanged"
else
    bad "cross-unit callers" "Lower.h.ct or the LverNs2 owner view no longer uses LverNs1::get()"
fi

# --- the DG-09 gate itself ---------------------------------------------------
python3 tools/check-dg09-scope.py --class a >"$work/dg09a.out" 2>&1
if grep -q 'VIOLATION' "$work/dg09a.out"; then
    bad "dg09 (a) scan" "$(grep -m2 'VIOLATION' "$work/dg09a.out")"
elif awk -F '=' '/a_mutable_defs=/{split($2,a," "); print a[1]}' "$work/dg09a.out" | grep -qx 0; then
    ok "dg09 (a) scan: $(head -1 "$work/dg09a.out")"
else
    bad "dg09 (a) numbers" "$(head -2 "$work/dg09a.out" | tr '\n' ' ')"
fi
if python3 tools/check-dg09-scope.py --class b >"$work/dg09b.out" 2>&1; then
    first=$(head -1 "$work/dg09b.out")
    case $first in
        *b_mutable_defs=105*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/lir/LirExpect.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_lver1_state'; then
    bad "dg09 (b) register shape" "the retired g_lver1_state row is still registered"
elif ! awk -F '\t' '$1=="selfhost/ct-ast/lir/LirExpect.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_lver2_view'; then
    bad "dg09 (b) register shape" "the out-of-scope g_lver2_view row disappeared"
else
    ok "dg09 (b) register shape: LirExpect.type.ct keeps only g_lver2_view"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=105*scan=105*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_lir_expect: OK"
        exit "$fail"
    fi
    ct=$work/ct-ast
fi
case $ct in /*) ;; *) ct=$(pwd)/$ct ;; esac

# --- the compiler's own audit facts for the unit -----------------------------
if python3 tools/ct_audit_all.py --ct "$ct" --no-cache >"$work/facts.json" 2>"$work/facts.err"; then
    python3 - "$work/facts.json" >"$work/facts.out" 2>&1 <<'PY_END'
import json
import sys
d = json.load(open(sys.argv[1]))
unit = [u for u in d["units"]
        if u["path"] == "selfhost/ct-ast/lir/LirExpect.type.ct"]
assert len(unit) == 1, "LirExpect.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == ["g_lver2_view"], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "LverNs1::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
tys = {t["name"]: t for t in u["types"]}
lv = [t for name, t in tys.items() if name.endswith("LverNs1")]
assert len(lv) == 1, "expected one LverNs1 type, got %s" % sorted(tys)
assert len(lv[0]["fields"]) == 2, "LverNs1 field count changed: %s" % lv[0]["fields"]
print("audit facts: g_lver2_view is the only file-scope global, get is a static member, "
      "the 2 LverNs1 fields remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the LIR verifier behaviour fixtures -------------------------------------
if "$ct" test/ir/lir/c1_return_defer.ct -o "$work/lir-ok.c" --ir=on \
        >"$work/lir-ok.out" 2>"$work/lir-ok.err" && [ -f "$work/lir-ok.c" ]; then
    ok "LIR verifier positive fixture c1_return_defer compiles"
else
    bad "LIR verifier positive fixture" "$(cat "$work/lir-ok.out" "$work/lir-ok.err" | head -8)"
fi
rm -f "$work/lir-neg.c"
if CT_LIR_FAULT=ir-v7-errdefer-normal "$ct" test/ir/lir/c1_return_defer.ct \
        -o "$work/lir-neg.c" --ir=on >"$work/lir-neg.out" 2>"$work/lir-neg.err"; then
    bad "LIR verifier negative fixture" "ir-v7-errdefer-normal was accepted"
elif ! grep -q 'E-IR-107' "$work/lir-neg.err"; then
    bad "LIR verifier negative fixture" "ir-v7-errdefer-normal did not report E-IR-107"
elif [ -f "$work/lir-neg.c" ]; then
    bad "LIR verifier negative fixture" "the rejected fixture left a .c behind"
else
    ok "LIR verifier negative fixture reports E-IR-107 and leaves no .c"
fi

[ "$fail" -eq 0 ] && echo "p209_lir_expect: OK"
exit "$fail"
