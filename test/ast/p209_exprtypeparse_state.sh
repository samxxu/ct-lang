#!/bin/sh
# SH-209 DG-09 stage II: the ExprTypeParseHost host leaves the file scope.
#
# `grammar/ExprTypeParse.type.ct` kept its `ExprTypeParseHost` instance in the
# file-scope value definition
# `static struct ExprTypeParseHost g_expr_type_parse;` (D-117 (b), register row
# `selfhost/ct-ast/grammar/ExprTypeParse.type.ct:139 g_expr_type_parse`).  The
# slice deletes that definition and holds the same process-lifetime instance in
# a function-local `static struct ExprTypeParseHost` inside the existing
# `ExprTypeParseNs::host()` accessor.  `--class b` drops 115 -> 114 and the
# register diffs to 0.  `ns_stateful_types` drops 18 -> 17: `ExprTypeParseNs`
# is still a zero-field namespace with no file-scope data left to reach.
#
# `ExprTypeParseNs::host()` already is the host accessor (Expr.h.ct:7933 binds
# `g_expr.slices.type_parse = ExprTypeParseNs::host();`); its name, signature
# and visibility are unchanged, and the two stateless spelling helpers
# (`inst_spell`, `type_only_qualifiers`) stay static members taking their
# inputs as arguments.  No new get() is added.  `ExprTypeParseHost` has ONE
# trait impl (`impl ExprTypeParse for`), so the generated C carries the
# `__grammar_exprtypeparse_vptr` trait-vptr static initialiser: the
# function-local static is initialised through the same emitter
# `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`, `StmtMatch.c`'s
# `match_host`, and the one/two/three-vptr stage II host slices, verified by
# the two-round seed re-sign and `check-seed`.  No new type, field, method,
# `char *` or goto is added; no static method through an instance handle
# (D-116); the 7 trait-impl instance methods, the 12 `impl Expr` readers of the
# same unit and the `ExprTypeParseHost` two-declarator layout (e, spelling,
# defined in ExprCore.type.ct) are untouched.
#
# The unit keeps exactly one file-scope data definition that is NOT this
# slice's: the mutable `static const char *g_expr_inst_override = 0;` (REF-3
# O5b / R4-4, the shared `My::Type` redirect owned by `Expr` per
# shared-state.tsv).  The probe pins that it is still exactly one definition.
#
# The probe has four parts:
#   * the static shape (tools/exprtypeparse_state_check.py): no
#     g_expr_type_parse, the only remaining file-scope data is the kept
#     g_expr_inst_override, exactly one `ExprTypeParseNs::host()` returning its
#     single function-local static, the 3 ExprTypeParseNs static members, the
#     7 trait-impl instance methods and the 12 `impl Expr` readers;
#   * the DG-09 gate: (a) 0, (b) 114 against the frozen 130 baseline, the
#     register lost only the g_expr_type_parse row and still diffs to 0;
#   * the compiler's own audit facts: the unit's only file-scope global is
#     g_expr_inst_override, host and the two spelling helpers are static
#     members, ExprTypeParseHost still has its 2 declarators and no new type;
#   * the behaviour: functor signature sugar, fnptr forms, generic type
#     positions/bounds/order, builtin type spellings and ref/out type matching
#     stay green, and the type-parse diagnostics keep their texts.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprtypeparse_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprtypeparse.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprtypeparse: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprtypeparse_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprtypeparse_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprTypeParseHost has no g_expr_type_parse file-scope value and host() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprTypeParse shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.type_parse = ExprTypeParseNs::host();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprTypeParseNs::host() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.type_parse through ExprTypeParseNs::host()"
fi
if grep -q 'static struct ExprTypeParseHost g_expr_type_parse' selfhost/ct-ast/grammar/ExprTypeParse.type.ct; then
    bad "retired definition" "the file-scope g_expr_type_parse definition is still in the unit"
else
    ok "the file-scope g_expr_type_parse definition is gone"
fi
# The out-of-scope shared redirect must stay exactly one definition.
n_keep=$(grep -c '^static const char \*g_expr_inst_override = 0;$' \
         selfhost/ct-ast/grammar/ExprTypeParse.type.ct)
if [ "$n_keep" = 1 ]; then
    ok "the out-of-scope g_expr_inst_override redirect keeps its one definition"
else
    bad "kept global" "g_expr_inst_override definitions: $n_keep (expected 1)"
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
        *b_mutable_defs=108*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprTypeParse.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_type_parse'; then
    bad "dg09 (b) register shape" "the retired g_expr_type_parse row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprTypeParse.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprTypeParse.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprTypeParse.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=108*scan=108*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_exprtypeparse: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ExprTypeParse.type.ct"]
assert len(unit) == 1, "ExprTypeParse.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == ["g_expr_inst_override"], \
    "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
ns_surface = ["host", "inst_spell", "type_only_qualifiers"]
for name in ns_surface:
    assert name in fns, "ExprTypeParseNs::%s() is gone" % name
    assert fns[name]["kind"] == "static", fns[name]
want = ["functor_type_ahead", "is_type_word", "type_append", "parse_type",
        "parse_type_text", "parse_inst_type", "parse_inst_type_text"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprTypeParseHost methods missing: %s" % missing
static = [n for n in want if fns[n]["kind"] == "static"]
assert not static, "an ExprTypeParse trait member became static: %s" % static
expr_surface = ["type_resolve_name", "type_resolve_token", "functor_ahead",
                "functor_arrow_on_line", "functor_params", "functor_parse",
                "tp_atomic", "tp_type_word", "tp_fnptr", "tp_align",
                "tp_qualified", "tp_ident_bare"]
for name in expr_surface:
    assert name in fns, "impl Expr::%s() is gone" % name
    assert fns[name]["kind"] == "method", fns[name]
tys = {t["name"]: t for t in u["types"]}
ns = [n for n in tys if n.endswith("ExprTypeParseNs")]
assert len(tys) == 1 and len(ns) == 1, "unit types changed: %s" % sorted(tys)
assert len(tys[ns[0]]["fields"]) == 0, \
    "ExprTypeParseNs gained fields: %s" % tys[ns[0]]["fields"]
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprTypeParseHost")]
assert len(defs) == 1, "expected one ExprTypeParseHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 2, \
    "ExprTypeParseHost field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprTypeParse.type.ct's only file-scope global is "
      "g_expr_inst_override, host and the 2 spelling helpers are static "
      "members, the 7 ExprTypeParse trait methods stay instance methods, the "
      "12 impl Expr readers stay methods, one zero-field ExprTypeParseNs "
      "remains and ExprTypeParseHost keeps its 2 declarators")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- type-parse behaviour: functor sugar, fnptr forms, generics, diagnostics --
for fixture in 21_fnptr 25_fnptr_libfn 27_fnptr_forms 39_builtin_types \
               47_vararg_fnptr 123_generic_identity 124_generic_struct \
               125_generic_type_positions 126_generic_struct_tag \
               127_generic_name_retry 128_generic_type_operands \
               136_generic_bound 137_generic_bound_ptr \
               294_generic_order 304_generic_arity_three 318_mem2_fnptr; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "type-parse fixture $fixture runs to its pinned output"
    else
        bad "type-parse fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
for probe in p3_functor p78_types p122_types_default p68_typebuf \
             p114_generic_order p77_lang7_static_type; do
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (functor sugar / ref-out type match / builtin type defaults / type buffer / generic order / static type)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_exprtypeparse: OK"
exit "$fail"
