#!/bin/sh
# SH-209 DG-09 stage II: the ExprStaticTypeHost host leaves the file scope.
#
# `grammar/ExprStaticType.type.ct` kept its `ExprStaticTypeHost` instance in
# the file-scope value definition
# `static struct ExprStaticTypeHost g_expr_static_type;` (D-117 (b), register
# row `selfhost/ct-ast/grammar/ExprStaticType.type.ct:444 g_expr_static_type`).
# The slice deletes that definition and holds the same process-lifetime
# instance in a function-local `static struct ExprStaticTypeHost` inside the
# existing `ExprStaticTypeNs::host()` accessor.  `--class b` drops
# 117 -> 116 and the register diffs to 0.  `ns_stateful_types` drops 20 -> 19:
# `ExprStaticTypeNs` is still a zero-field namespace with no file-scope data
# left to reach.
#
# `ExprStaticTypeNs::host()` already is the host accessor (Expr.h.ct:7931 binds
# `g_expr.slices.static_type = ExprStaticTypeNs::host();`); its name, signature
# and visibility are unchanged, and the two pure string helpers
# (`fnptr_sig_parts`, `fnptr_param_count`) stay static members.  No new get()
# is added.  `ExprStaticTypeHost` has THREE trait impls (`impl ExprStaticType
# for`, `impl ExprStaticTypeCtypeOps for`, `impl ExprStaticTypeFnptrOps for`),
# so the generated C carries three trait-vptr static initialisers: the
# function-local static is initialised through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host`, and the two-vptr `ExprCallCheck` / `ExprInstantiateHost`
# slices, verified by the two-round seed re-sign and `check-seed`.  No new
# type, field, method, `char *` or goto is added; no static method through an
# instance handle (D-116); the 17 trait-impl instance methods and the
# `ExprStaticTypeHost` two-field layout are untouched; the `g_pkg`/`g_pat`
# holding slots are not touched.
#
# The probe has four parts:
#   * the static shape (tools/exprstatictype_state_check.py): no
#     g_expr_static_type, no file-scope data in the unit, exactly one
#     `ExprStaticTypeNs::host()` returning its single function-local static,
#     the 3 ExprStaticTypeNs static members, and the 17 trait-impl instance
#     methods;
#   * the DG-09 gate: (a) 0, (b) 115 against the frozen 130 baseline, the
#     register lost only the g_expr_static_type row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, host
#     and the 2 pure helpers are static members, ExprStaticTypeHost still has
#     its 2 fields and no new type;
#   * the behaviour: function-pointer spelling, container/subscript and
#     `offsetof` fixtures plus the static-type / container / layout probes stay
#     green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprstatictype_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprstatic.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprstatictype: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprstatictype_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprstatictype_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprStaticTypeHost has no g_expr_static_type file-scope value and host() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprStaticType shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.static_type = ExprStaticTypeNs::host();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprStaticTypeNs::host() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.static_type through ExprStaticTypeNs::host()"
fi
if grep -q 'static struct ExprStaticTypeHost g_expr_static_type' selfhost/ct-ast/grammar/ExprStaticType.type.ct; then
    bad "retired definition" "the file-scope g_expr_static_type definition is still in the unit"
else
    ok "the file-scope g_expr_static_type definition is gone"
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
        *b_mutable_defs=115*baseline=130*ns_stateful_types=18*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprStaticType.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_static_type'; then
    bad "dg09 (b) register shape" "the retired g_expr_static_type row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprStaticType.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprStaticType.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprStaticType.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=115*scan=115*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exprstatictype: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ExprStaticType.type.ct"]
assert len(unit) == 1, "ExprStaticType.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
for name in ("host", "fnptr_sig_parts", "fnptr_param_count"):
    assert name in fns, "ExprStaticTypeNs::%s() is gone" % name
    assert fns[name]["kind"] == "static", fns[name]
expr = ["expr_generic_token", "ctype_adtctor", "ctype_var", "ctype_try",
        "ctype_index", "ctype_deref", "ctype_addr", "ctype_member_or_arrow",
        "ctype_call", "ctype_opt", "ctype_mcall", "ctype_slice_index",
        "ctype_slice_get", "ctype_slice_range"]
not_member = [n for n in expr if n not in fns or fns[n]["kind"] == "static"]
assert not not_member, "impl Expr members are gone or static: %s" % not_member
want = ["parse_array_dims", "tok_is_type_name", "next_is_type_name",
        "offsetof_ahead", "fnptr_field", "const_ok",
        "ctype_expand_text", "ctype_expand", "fnptr_ret_text", "fnptr_ret",
        "peel_ptr_text", "peel_ptr", "static_ctype_text", "static_ctype",
        "container_init_check", "container_global_init_check",
        "container_subscript_kind", "container_write_check",
        "container_addr_check", "brace_arg_ok", "expr_fnptr_sig",
        "fnptr_sig_check"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprStaticTypeHost methods missing: %s" % missing
static = [n for n in want + expr if fns[n]["kind"] == "static"]
assert not static, "a trait or Expr member became static: %s" % static
tys = {t["name"]: t for t in u["types"]}
ns = [n for n in tys if n.endswith("ExprStaticTypeNs")]
assert len(tys) == 1 and len(ns) == 1, \
    "unit types changed: %s" % sorted(tys)
assert len(tys[ns[0]]["fields"]) == 0, \
    "ExprStaticTypeNs gained fields: %s" % tys[ns[0]]["fields"]
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprStaticTypeHost")]
assert len(defs) == 1, "expected one ExprStaticTypeHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 2, \
    "ExprStaticTypeHost field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprStaticType.type.ct has no file-scope global, host and "
      "the 2 pure string helpers are static members, the 17 "
      "ExprStaticType/ExprStaticTypeCtypeOps/ExprStaticTypeFnptrOps methods "
      "and the 14 impl Expr members,"
      "one zero-field ExprStaticTypeNs and one ExprStaticTypeHost two-field "
      "layout remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- static-type / type-expression behaviour fixtures ------------------------
for fixture in 21_fnptr 27_fnptr_forms 25_fnptr_libfn 47_vararg_fnptr \
               196_container_element 198_container_iface 295_container_cascade \
               326_return_local_container 170_vec_subscript_fnptr \
               171_vec_subscript_fnptr_member 176_vec_subscript_fnptr_field; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "static-type fixture $fixture runs to its pinned output"
    else
        bad "static-type fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
if sh test/ast/p77_lang7_static_type.sh "$ct" >"$work/p77.out" 2>"$work/p77.err"; then
    ok "p77_lang7_static_type (Type.name diagnostic, static-type receivers)"
else
    bad "p77_lang7_static_type" "$(cat "$work/p77.out" "$work/p77.err" | tail -8)"
fi
if sh test/ast/p69_containers.sh "$ct" >"$work/p69.out" 2>"$work/p69.err"; then
    ok "p69_containers (container element / subscript judgement)"
else
    bad "p69_containers" "$(cat "$work/p69.out" "$work/p69.err" | tail -8)"
fi
if sh test/ast/p84_layout.sh "$ct" >"$work/p84.out" 2>"$work/p84.err"; then
    ok "p84_layout (offsetof / static C type spellings)"
else
    bad "p84_layout" "$(cat "$work/p84.out" "$work/p84.err" | tail -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_exprstatictype: OK"
exit "$fail"
