#!/bin/sh
# SH-209 DG-09 stage II: the TypeInitRewriteNs host leaves the file scope.
#
# `semantics/TypeInitRewrite.type.ct` kept its `TypeInitRewriteNs` instance in
# the file-scope value definition
# `static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;` (D-117 (b),
# register row `selfhost/ct-ast/semantics/TypeInitRewrite.type.ct:47
# g_ct_TypeInitRewriteNs`).  The slice deletes that definition and holds the
# same process-lifetime instance in a function-local
# `static struct TypeInitRewriteNs` inside the existing
# `TypeInitRewriteNs::get()` factory.  `--class b` drops 111 -> 110, the
# register diffs to 0 and `ns_stateful_types` drops 16 -> 15 (the namespace no
# longer reaches a file-scope mutable name).
#
# `TypeInitRewriteNs::get()` already is the accessor the unit's own static
# helper `tc_needs_init` calls (`ns = TypeInitRewriteNs::get();
# ns->tc_needs_init_rec(self_, type);`); its name, signature and visibility are
# unchanged and it stays inside the same impl block with `tc_needs_init` (no
# new get()/method is added).  `TypeInitRewriteNs` has ONE trait impl
# (`impl ct_TypeInitRewriteOps for TypeInitRewriteNs`, one instance method
# `tc_needs_init_rec`), so the generated C carries the trait-vptr static
# initialiser for the function-local static through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host`, the stage II host slices and `Cache`/`Memory`, verified by the
# two-round seed re-sign, `check-seed` and the type-init behaviour fixtures.
# No new type, field, method, `char *` or goto is added; no static method
# through an instance handle (D-116); the anchor `TypeInitRewrite` keeps its
# `int unused` field, the six namespace impl blocks keep their seven statics.
# `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/typeinitrewrite_state_check.py): no
#     g_ct_TypeInitRewriteNs, no file-scope data left in the unit, exactly one
#     `TypeInitRewriteNs::get()` returning its single function-local static,
#     the factory block keeping get + tc_needs_init, all seven namespace
#     statics, the one trait instance method and no anchor impl;
#   * the DG-09 gate: (a) 0, (b) 110 against the frozen 130 baseline,
#     ns_stateful_types 15, the register lost only the g_ct row and still
#     diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, get()
#     is a static member, the ct_TypeInitRewriteOps trait member stays an
#     instance method, the namespace helpers stay static and the anchor row
#     keeps its single `unused` declarator;
#   * the behaviour: the type-init rewrite fixtures (long initialiser lists,
#     namespace static aggregates, map brace init, array-in-trait vptr init,
#     ADT kind rewrite and the range-initialiser set) plus the aggregate-call,
#     no-init-array and sh196 capacity-guard probes stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_typeinitrewrite_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209typeinit.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/typeinitrewrite: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/typeinitrewrite_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/typeinitrewrite_state_check.py --check >"$work/check.out" 2>&1; then
    ok "TypeInitRewriteNs has no g_ct file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "TypeInitRewriteNs shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'TypeInitRewriteNs::tc_rewrite_init_text(' selfhost/ct-ast/semantics/ParseEntry.h.ct \
   && grep -Fq 'TypeInitRewriteNs::tc_type_has_array_init(' selfhost/ct-ast/semantics/CheckEntry.type.ct \
   && grep -Fq 'semantics::TypeInitRewriteNs::tc_type_has_array_init(' selfhost/ct-ast/emit/EmitWriters.h.ct \
   && grep -Fq 'semantics::TypeInitRewriteNs::tc_type_has_array_init(' selfhost/ct-ast/emit/DeclWriter.type.ct; then
    ok "the cross-unit TypeInitRewriteNs helper callers are unchanged"
else
    bad "cross-unit callers" "a TypeInitRewriteNs helper call site changed"
fi
if grep -q 'static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs' selfhost/ct-ast/semantics/TypeInitRewrite.type.ct; then
    bad "retired definition" "the file-scope g_ct_TypeInitRewriteNs definition is still in the unit"
else
    ok "the file-scope g_ct_TypeInitRewriteNs definition is gone"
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
        *b_mutable_defs=109*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/semantics/TypeInitRewrite.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_ct_TypeInitRewriteNs'; then
    bad "dg09 (b) register shape" "the retired g_ct_TypeInitRewriteNs row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/semantics/TypeInitRewrite.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "TypeInitRewrite.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: TypeInitRewrite.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=109*scan=109*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_typeinitrewrite: OK"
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
        if u["path"] == "selfhost/ct-ast/semantics/TypeInitRewrite.type.ct"]
assert len(unit) == 1, "TypeInitRewrite.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals appeared: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "get" in fns, "TypeInitRewriteNs::get() is gone"
assert fns["get"]["kind"] == "static", fns["get"]
want_static = ["tc_needs_init", "tc_type_has_array_init", "tc_init_item_text",
               "tc_rewrite_init_names", "init_text_reserve",
               "tc_rewrite_init_text"]
missing = [n for n in want_static if n not in fns]
assert not missing, "namespace helpers missing: %s" % missing
notstatic = [n for n in want_static if fns[n]["kind"] != "static"]
assert not notstatic, "a namespace helper stopped being static: %s" % notstatic
assert "tc_needs_init_rec" in fns, "the ct_TypeInitRewriteOps member is gone"
assert fns["tc_needs_init_rec"]["kind"] != "static", \
    "a ct_TypeInitRewriteOps trait member became static"
tys = {t["name"]: t for t in u["types"]}
ns = [n for n in tys if n.endswith("TypeInitRewriteNs")]
assert len(ns) == 1, "unit TypeInitRewriteNs rows changed: %s" % sorted(tys)
assert tys[ns[0]]["fields"] == [], \
    "TypeInitRewriteNs fields changed: %s" % tys[ns[0]]["fields"]
anchor = [n for n in tys if n.endswith("TypeInitRewrite")
          and not n.endswith("TypeInitRewriteNs")]
assert len(anchor) == 1, "unit TypeInitRewrite rows changed: %s" % sorted(tys)
assert [f["name"] for f in tys[anchor[0]]["fields"]] == ["unused"], \
    "TypeInitRewrite layout changed: %s" % tys[anchor[0]]["fields"]
iface = [n for n in tys if n.endswith("ct_TypeInitRewriteOps")]
assert len(iface) == 1, "the ct_TypeInitRewriteOps trait row is gone: %s" % sorted(tys)
print("audit facts: TypeInitRewrite.type.ct has no file-scope global, get() is "
      "a static member, the ct_TypeInitRewriteOps trait method stays instance, "
      "the six namespace impl blocks keep their seven static members, "
      "TypeInitRewriteNs has zero fields and the TypeInitRewrite anchor keeps "
      "its single unused declarator")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- type-init rewrite behaviour ---------------------------------------------
# Single-file fixtures go through `--emit-c`; each runs to its pinned output.
for fixture in 46_long_init 68_ns_static_init 180_map_brace_init \
               287_trait_array_vptr_init 288_trait_array_noinit \
               291_adt_kind_rewrite 109_range_init_basic \
               110_range_init_static_const 111_range_init_local_static \
               112_range_init_reads_outer 113_range_init_negative_bounds \
               114_range_init_single 115_range_init_explicit_dim \
               117_range_init_multi_declarator; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "type-init fixture $fixture runs to its pinned output"
    else
        bad "type-init fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
behaviour_probe() { # <probe> <what it covers>
    if sh "test/ast/$1.sh" "$ct" >"$work/$1.out" 2>"$work/$1.err"; then
        ok "$1 ($2)"
    else
        bad "$1" "$(cat "$work/$1.out" "$work/$1.err" | tail -8)"
    fi
}
behaviour_probe lang45_agginit_call "aggregate-call rewrite matrix"
behaviour_probe p64_no_init_array "no-init array handling"
if sh test/ast/sh196_typeinit_guards.sh >"$work/sh196.out" 2>"$work/sh196.err"; then
    ok "sh196_typeinit_guards (cname/fn_cn capacity guards)"
else
    bad "sh196_typeinit_guards" "$(cat "$work/sh196.out" "$work/sh196.err" | tail -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_typeinitrewrite: OK"
exit "$fail"
