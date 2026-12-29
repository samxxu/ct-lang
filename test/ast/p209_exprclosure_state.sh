#!/bin/sh
# SH-209 DG-09 stage II: the ExprClosure host leaves the file scope.
#
# `grammar/ExprClosure.type.ct` kept its `ExprClosureHost` instance in the
# file-scope value definition `static struct ExprClosureHost g_expr_closure;`
# (D-117 (b), register row
# `selfhost/ct-ast/grammar/ExprClosure.type.ct:345 g_expr_closure`).  The slice
# deletes that definition and holds the same process-lifetime instance in a
# function-local `static struct ExprClosureHost` inside the existing
# `ExprClosureHost::get()` accessor.  `--class b` drops 121 -> 120 and the
# register diffs to 0.  `ns_stateful_types` stays 20: `ExprClosureHost` is not
# a zero-field `*Ns` type, and no namespace impl in the unit reached the
# retired global.
#
# `ExprClosureHost::get()` already is the host accessor (Expr.h.ct binds
# `g_expr.slices.closure = ExprClosureHost::get();`); its name/signature/
# visibility is unchanged.  `ExprClosureHost` has a trait impl and the
# generated C carries a trait-vptr static initialiser: the function-local
# static is initialised through the same emitter `emit_vptr_stmts` path used
# by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s `match_host`, and the stage II
# host slices, verified by the two-round seed re-sign and `check-seed`.  No
# new get(), type, field, method, `char *` or goto is added; no static method
# through an instance handle (D-116); the ExprClosureHost type-cap row
# (host/9/12) and the 11 ExprClosure instance methods are untouched.
#
# The probe has four parts:
#   * the static shape (tools/exprclosure_state_check.py): no g_expr_closure,
#     no file-scope data or type in the unit, exactly one
#     `ExprClosureHost::get()` returning its single function-local static, and
#     the 11 ExprClosure instance methods;
#   * the DG-09 gate: (a) 0, (b) 120 against the frozen 130 baseline, the
#     register lost only the g_expr_closure row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get
#     is a static member, ExprClosureHost still has its 9 fields and no new
#     type;
#   * the behaviour: closure fixtures and the closure pair-form/negative
#     probes stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprclosure_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprclosure.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprclosure: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprclosure_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprclosure_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprClosureHost has no g_expr_closure file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprClosure shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.closure = ExprClosureHost::get();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprClosureHost::get() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.closure through ExprClosureHost::get()"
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
        *b_mutable_defs=112*baseline=130*ns_stateful_types=16*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprClosure.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_closure'; then
    bad "dg09 (b) register shape" "the retired g_expr_closure row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprClosure.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprClosure.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprClosure.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=112*scan=112*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exprclosure: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ExprClosure.type.ct"]
assert len(unit) == 1, "ExprClosure.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "ExprClosureHost::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
want = ["type_is_fnptr", "type_is_void_ptr", "formal_is_env_fn",
        "arg_is_closure", "closure_arg_count", "closure_arg_check",
        "map_closure_check", "decl_type_compat", "closure_bind",
        "closure_arg_bind", "parse_closure"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprClosure methods missing: %s" % missing
tys = {t["name"]: t for t in u["types"]}
assert sorted(tys) == [], "unit types changed: %s" % sorted(tys)
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprClosureHost")]
assert len(defs) == 1, "expected one ExprClosureHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 9, \
    "ExprClosureHost field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprClosure.type.ct has no file-scope global, get is a static "
      "member, the 11 ExprClosure methods and 9 ExprClosureHost fields remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the closure behaviour fixtures -----------------------------------------
for fixture in 70_closure_basic 72_closure_escape_return 84_closure_capture_rules 86_closure_impl_method 87_closure_ns_fn 145_generic_closure; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "closure fixture $fixture runs to its pinned output"
    else
        bad "closure fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
if sh test/ast/p75_closure.sh "$ct" >"$work/p75.out" 2>"$work/p75.err"; then
    ok "closure pair-form method argument stays green"
else
    bad "closure p75 fixture" "$(cat "$work/p75.out" "$work/p75.err" | tail -8)"
fi
if sh test/ast/p75_closure_neg.sh "$ct" >"$work/p75n.out" 2>"$work/p75n.err"; then
    ok "closure negative probes stay green"
else
    bad "closure p75 negative fixture" "$(cat "$work/p75n.out" "$work/p75n.err" | tail -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_exprclosure: OK"
exit "$fail"
