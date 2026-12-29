#!/bin/sh
# SH-209 DG-09 stage II: the TypeInferHost host leaves the file scope.
#
# `semantics/TypeInfer.type.ct` kept its `TypeInferHost` instance in the
# file-scope value definition `static struct TypeInferHost g_ti;` (D-117 (b),
# register row `selfhost/ct-ast/semantics/TypeInfer.type.ct:107 g_ti`).  The
# slice deletes that definition and holds the same process-lifetime instance
# in a function-local `static struct TypeInferHost type_infer_session;` inside
# the existing `TypeInferHost::of()` factory.  `of(tc)` still assigns the new
# `tc` to that same object's `.ty` on every call, as g_ti did, and returns its
# address; `--class b` drops 101 -> 100 and the register diffs to 0.
# `ns_stateful_types` stays 15.
#
# `of(struct TypeCheck *tc)` already is the one accessor (all 8
# `TypeInferQuery` entry points call `TypeInferHost::of(h)`); its name,
# signature and visibility are unchanged.  No new get()/type/field/method/
# `char *`/goto is added and no static method is called through an instance
# handle (D-116).  `TypeInferHost` carries `use TypeInferRec` and one trait
# impl with the 8 inference methods, so the trait-vptr initialiser moves into
# the function-local static through the existing `emit_vptr_stmts` path (same
# as EmitBoundary.c's `entry`, StmtMatch.c's `match_host` and the earlier
# stage II host slices); the two-round seed re-sign, `check-seed` and the type
# inference behaviour fixtures gate the change.  `g_pkg` / `g_pat` are not
# touched.
#
# The probe has four parts:
#   * the static shape (tools/typeinfer_state_check.py): no g_ti, the unit
#     has no file-scope data and exactly its 7 original structs, exactly one
#     `TypeInferHost::of(tc)` returning its single function-local static
#     `type_infer_session` and updating `.ty = tc` on every call, the 8
#     TypeInferRec prototypes/methods, `impl TypeInferHost` with only of and
#     the 8-entry TypeInferQuery static surface all binding `of(h)`;
#   * the DG-09 gate: (a) 0, (b) 100 against the frozen 130 baseline, the
#     register lost only the g_ti row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no globals and exactly the
#     8 audit types, 42 functions, of() stays static with the static local
#     type_infer_session, and no get() appears;
#   * the behaviour: the expression-type table (p68_exprtypes), the type
#     matching/ref-out rules (p78_types), the default type judgement path
#     (p122_types_default), slice checks (p79_basic), array dimensions
#     (p68_typebuf) and static type-call diagnostics (p77_lang7_static_type)
#     stay green; the host arity/static argtype module fixtures stay in the
#     full check-ast module section.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_typeinfer_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209typeinfer.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/typeinfer: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/typeinfer_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/typeinfer_state_check.py --check >"$work/check.out" 2>&1; then
    ok "TypeInferHost has no g_ti file-scope value and of() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "TypeInferHost shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -q 'static struct TypeInferHost g_ti' selfhost/ct-ast/semantics/TypeInfer.type.ct; then
    bad "retired definition" "the file-scope g_ti definition is still in the unit"
else
    ok "the file-scope g_ti definition is gone"
fi
if grep -q 'static struct TypeInferHost type_infer_session;' selfhost/ct-ast/semantics/TypeInfer.type.ct; then
    ok "TypeInferHost::of() holds its function-local static type_infer_session"
else
    bad "type_infer_session holder" "TypeInferHost::of() lost its function-local static"
fi
if [ "$(grep -c 'TypeInferHost::of(h)' selfhost/ct-ast/semantics/TypeInfer.type.ct)" -eq 8 ] \
    && [ "$(grep -c 'TypeInferHost::of' selfhost/ct-ast/semantics/TypeInfer.type.ct)" -eq 8 ]; then
    ok "of() stays the only accessor for all 8 TypeInferQuery entry points"
else
    bad "of() call surface" "TypeInferQuery no longer has exactly 8 TypeInferHost::of(h) binds"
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
        *b_mutable_defs=100*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/semantics/TypeInfer.type.ct"' tools/gates/dg09-b-register.tsv | grep -q .; then
    bad "dg09 (b) register shape" "TypeInfer.type.ct still registers a file-scope value"
else
    ok "dg09 (b) register shape: TypeInfer.type.ct registers no file-scope value"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=100*scan=100*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_typeinfer: OK"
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
units = {u["path"]: u for u in d["units"]}
u = units["selfhost/ct-ast/semantics/TypeInfer.type.ct"]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
expect_types = ["semantics_TypeInfer", "semantics_TypeInferBox",
                "semantics_TypeInferHost", "semantics_TypeInferIface",
                "semantics_TypeInferNode", "semantics_TypeInferNodeExtra",
                "semantics_TypeInferQuery", "semantics_TypeInferRec"]
assert types == expect_types, "unit type surface changed: %s" % types
raw = u["functions"]
assert len(raw) == 42, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert "get" not in fns, "a new get() appeared"
assert "of" in fns and fns["of"]["kind"] == "static", \
    "of() is not static: %s" % fns.get("of")
locs = [x for x in fns["of"].get("locals", [])
        if x["name"] == "type_infer_session"]
assert len(locs) == 1 and locs[0]["static"], \
    "of() lost its function-local static type_infer_session: %s" % fns["of"].get("locals")
trait_methods = ["ctype_member", "tc_expr_addr", "tc_expr_ctype",
                 "tc_expr_deref", "tc_expr_index", "tc_expr_member_or_arrow",
                 "tc_expr_type", "tc_expr_type_text"]
nonstatics = sorted(f["name"] for f in raw if f["kind"] != "static")
assert nonstatics == trait_methods, \
    "TypeInferRec instance method set changed: %s" % nonstatics
statics = sorted(f["name"] for f in raw if f["kind"] == "static")
expect_statics = ["ctype_member", "of", "tc_concrete_struct_text",
                  "tc_expr_addr", "tc_expr_adtctor", "tc_expr_box",
                  "tc_expr_call", "tc_expr_cast", "tc_expr_ctype",
                  "tc_expr_ctype_text", "tc_expr_deref", "tc_expr_fnum",
                  "tc_expr_index", "tc_expr_into", "tc_expr_match",
                  "tc_expr_mcall", "tc_expr_member_or_arrow", "tc_expr_newobj",
                  "tc_expr_num", "tc_expr_sizeof", "tc_expr_str",
                  "tc_expr_type", "tc_expr_type_text", "tc_expr_var",
                  "tc_format_value", "tc_iface_ref_type",
                  "tc_iface_ref_type_text", "tc_inst_method_ret_text",
                  "tc_is_iface_type", "tc_is_iface_type_text", "tc_maybe_box",
                  "tc_mb_addr_ok", "tc_mb_iface_array_ok",
                  "tc_template_carrier"]
assert statics == expect_statics, "static method set changed: %s" % statics
print("audit facts: TypeInfer.type.ct has no file-scope globals, the 8 "
      "audit types and 42 functions are unchanged, of() stays static with "
      "the static local type_infer_session and no get() was added")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- type inference behaviour ------------------------------------------------
for probe in p68_exprtypes p78_types p122_types_default p79_basic p68_typebuf \
             p77_lang7_static_type; do
    if [ ! -f "test/ast/$probe.sh" ]; then
        bad "$probe" "fixture script is missing"
        continue
    fi
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (type inference behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_typeinfer: OK"
exit "$fail"
