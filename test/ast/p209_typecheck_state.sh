#!/bin/sh
# SH-209 DG-09 stage II: the TypeCheck session leaves the file scope.
#
# `semantics/TypeCheck.type.ct` kept its one `TypeCheck` instance in the
# file-scope value definition `static struct TypeCheck g_type;` (D-117 (b),
# register row `semantics/TypeCheck.type.ct:95 g_type`).  The slice deletes
# that definition and holds the same process-lifetime instance in a
# function-local `static struct TypeCheck` inside the existing
# `TypeCheck::type_get()` accessor.  The unit had no other file-scope data,
# so it now scans to zero (a) and zero (b) rows.  `--class b` drops
# 128 -> 127 and the register diffs to 0.
#
# `type_get()` already is the one session accessor (main.ct and
# TBuilder.type.ct call it); its name/signature/visibility is unchanged.  No
# new `TypeCheck::get()` is added, no new type/field, no new `char *`, no
# goto, no static method through an instance handle (D-116).
#
# The probe has four parts:
#   * the static shape (tools/typecheck_state_check.py): no file-scope (a) or
#     (b) data, no g_type name, exactly one `TypeCheck::type_get()` that
#     returns its single function-local static, no new get(), no
#     instance-handle call;
#   * the DG-09 gate: (a) 0, (b) 127 against the frozen 130 baseline, the
#     register lost only the g_type row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no globals and type_get()
#     is a static member;
#   * the behaviour: the type-default and ref/out type fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_typecheck_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209typecheck.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/typecheck: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/typecheck_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/typecheck_state_check.py --check >"$work/check.out" 2>&1; then
    ok "TypeCheck has no file-scope data and type_get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "TypeCheck shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'TypeCheck::type_get()' selfhost/ct-ast/main.ct \
        && grep -Fq 'TypeCheck::type_get()' selfhost/ct-ast/tir/TBuilder.type.ct; then
    ok "the cross-unit TypeCheck::type_get() callers are unchanged"
else
    bad "cross-unit callers" "main.ct or TBuilder.type.ct no longer calls TypeCheck::type_get()"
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
        *b_mutable_defs=120*baseline=130*ns_stateful_types=20*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/semantics/TypeCheck.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_type'; then
    bad "dg09 (b) register shape" "the retired g_type row is still registered"
else
    ok "dg09 (b) register shape: TypeCheck.type.ct has no row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=120*scan=120*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_typecheck: OK"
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
        if u["path"] == "selfhost/ct-ast/semantics/TypeCheck.type.ct"]
assert len(unit) == 1, "TypeCheck.type.ct not in the facts"
u = unit[0]
assert u["globals"] == [], "file-scope globals remain: %s" % u["globals"]
fns = {f["name"]: f for f in u["functions"]}
assert "type_get" in fns, "TypeCheck::type_get() is gone"
assert fns["type_get"]["kind"] == "static", fns["type_get"]
tys = {t["name"]: t for t in u["types"]}
tc = [t for name, t in tys.items() if name.endswith("TypeCheck")]
assert len(tc) == 1, "expected one TypeCheck type, got %s" % sorted(tys)
assert len(tc[0]["fields"]) == 7, "TypeCheck field count changed: %s" % tc[0]["fields"]
print("audit facts: no file-scope globals, type_get is a static member, "
      "the 7 TypeCheck fields remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the type-pass behaviour fixtures ----------------------------------------
if bash test/ast/p122_types_default.sh "$ct" >"$work/p122.out" 2>"$work/p122.err"; then
    ok "p122_types_default.sh: $(tail -n 1 "$work/p122.out")"
else
    bad "p122_types_default.sh" "$(cat "$work/p122.out" "$work/p122.err" | head -8)"
fi
if sh test/ast/p78_types.sh "$ct" >"$work/p78.out" 2>"$work/p78.err"; then
    ok "p78_types.sh: $(tail -n 1 "$work/p78.out")"
else
    bad "p78_types.sh" "$(cat "$work/p78.out" "$work/p78.err" | head -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_typecheck: OK"
exit "$fail"
