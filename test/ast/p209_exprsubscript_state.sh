#!/bin/sh
# SH-209 DG-09 stage II: the ExprSubscriptHost host leaves the file scope.
#
# `grammar/ExprSubscript.type.ct` kept its `ExprSubscriptHost` instance in the
# file-scope value definition
# `static struct ExprSubscriptHost g_expr_subscript;` (D-117 (b), register row
# `selfhost/ct-ast/grammar/ExprSubscript.type.ct:133 g_expr_subscript`).  The
# slice deletes that definition and holds the same process-lifetime instance in
# a function-local `static struct ExprSubscriptHost` inside the existing
# `ExprSubscriptNs::host()` accessor.  `--class b` drops 116 -> 115 and the
# register diffs to 0.  `ns_stateful_types` drops 19 -> 18: `ExprSubscriptNs`
# is still a zero-field namespace with no file-scope data left to reach.
#
# `ExprSubscriptNs::host()` already is the host accessor (Expr.h.ct:7941 binds
# `g_expr.slices.subscript = ExprSubscriptNs::host();`); its name, signature and
# visibility are unchanged, and the nine D-028 `ci_*` lookup helpers stay
# static members taking the `struct Expr *host` first parameter.  No new get()
# is added.  `ExprSubscriptHost` has ONE trait impl (`impl ExprSubscript for`),
# so the generated C carries the `__grammar_exprsubscript_vptr` trait-vptr
# static initialiser: the function-local static is initialised through the same
# emitter `emit_vptr_stmts` path used by `EmitBoundary.c`'s `entry`,
# `StmtMatch.c`'s `match_host`, and the one/two/three-vptr stage II host
# slices, verified by the two-round seed re-sign and `check-seed`.  No new
# type, field, method, `char *` or goto is added; no static method through an
# instance handle (D-116); the 7 trait-impl instance methods, the 4
# `ExprSubscriptLookupNs` helpers and the `ExprSubscriptHost` seven-declarator
# layout (e, nview, view_vi[64], view_cvi[64], view_bad[64], niter, iter[8])
# are untouched; the `g_pkg`/`g_pat` holding slots are not touched.
#
# The probe has four parts:
#   * the static shape (tools/exprsubscript_state_check.py): no
#     g_expr_subscript, no file-scope data in the unit, exactly one
#     `ExprSubscriptNs::host()` returning its single function-local static,
#     the 10 ExprSubscriptNs / 4 ExprSubscriptLookupNs static members, and the
#     7 trait-impl instance methods;
#   * the DG-09 gate: (a) 0, (b) 114 against the frozen 130 baseline, the
#     register lost only the g_expr_subscript row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, host
#     and the 9 ci_* helpers are static members, ExprSubscriptHost still has
#     its 7 declarators and no new type;
#   * the behaviour: the user-type subscript protocol (read / write / generic /
#     private / error texts), interface-value subscript (read / write /
#     syntax), D-028 key-type judgement, checked-index places, builtin
#     container element judgement and vec/map subscript fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_exprsubscript_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209exprsubscript.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/exprsubscript: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/exprsubscript_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/exprsubscript_state_check.py --check >"$work/check.out" 2>&1; then
    ok "ExprSubscriptHost has no g_expr_subscript file-scope value and host() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "ExprSubscript shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_expr.slices.subscript = ExprSubscriptNs::host();' selfhost/ct-ast/grammar/Expr.h.ct; then
    ok "the cross-unit ExprSubscriptNs::host() caller is unchanged"
else
    bad "cross-unit caller" "Expr.h.ct no longer binds g_expr.slices.subscript through ExprSubscriptNs::host()"
fi
if grep -q 'static struct ExprSubscriptHost g_expr_subscript' selfhost/ct-ast/grammar/ExprSubscript.type.ct; then
    bad "retired definition" "the file-scope g_expr_subscript definition is still in the unit"
else
    ok "the file-scope g_expr_subscript definition is gone"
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprSubscript.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_expr_subscript'; then
    bad "dg09 (b) register shape" "the retired g_expr_subscript row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/ExprSubscript.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "ExprSubscript.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: ExprSubscript.type.ct has no (b) row"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_exprsubscript: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/ExprSubscript.type.ct"]
assert len(unit) == 1, "ExprSubscript.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
ns_surface = ["host", "ci_param_count", "ci_subst_type", "ci_param_type",
              "ci_is_private", "ci_collect", "ci_signature_text",
              "ci_candidates_text", "ci_emit_failure", "ci_probe"]
for name in ns_surface:
    assert name in fns, "ExprSubscriptNs::%s() is gone" % name
    assert fns[name]["kind"] == "static", fns[name]
lookup = ["ckf_builtin_base", "ckf_is_adt", "ckf_receiver_ok",
          "ckf_candidates_text"]
for name in lookup:
    assert name in fns, "ExprSubscriptLookupNs::%s() is gone" % name
    assert fns[name]["kind"] == "static", fns[name]
want = ["custom_index_label_text", "custom_index_label",
        "custom_index_method", "iface_index_method",
        "custom_index_write_form", "custom_index_suffix", "const_key_fold"]
missing = [n for n in want if n not in fns]
assert not missing, "ExprSubscriptHost methods missing: %s" % missing
static = [n for n in want if fns[n]["kind"] == "static"]
assert not static, "an ExprSubscript trait member became static: %s" % static
tys = {t["name"]: t for t in u["types"]}
ns = [n for n in tys if n.endswith("ExprSubscriptNs")]
lk = [n for n in tys if n.endswith("ExprSubscriptLookupNs")]
assert len(tys) == 2 and len(ns) == 1 and len(lk) == 1, \
    "unit types changed: %s" % sorted(tys)
assert len(tys[ns[0]]["fields"]) == 0, \
    "ExprSubscriptNs gained fields: %s" % tys[ns[0]]["fields"]
assert len(tys[lk[0]]["fields"]) == 0, \
    "ExprSubscriptLookupNs gained fields: %s" % tys[lk[0]]["fields"]
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/ExprCore.type.ct"]
assert len(core) == 1, "ExprCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("ExprSubscriptHost")]
assert len(defs) == 1, "expected one ExprSubscriptHost type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 7, \
    "ExprSubscriptHost field count changed: %s" % defs[0]["fields"]
print("audit facts: ExprSubscript.type.ct has no file-scope global, host and "
      "the 9 ci_* / 4 ckf_* helpers are static members, the 7 ExprSubscript "
      "trait instance methods stay instance methods, one zero-field "
      "ExprSubscriptNs and one zero-field ExprSubscriptLookupNs remain and "
      "ExprSubscriptHost keeps its 7 declarators")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- user-type subscript protocol: read / write / generic / private / texts --
for fixture in 24x_custom_index_read p52_read p52_write p52_generic \
               p52_str_only p52_c_passthrough index_borrow_assign \
               index_borrow_write index_overload_both; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "subscript fixture $fixture runs to its pinned output"
    else
        bad "subscript fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
for fixture in 165_vec_subscript 166_map_subscript 167_vec_subscript_deref \
               168_vec_subscript_member 169_vec_subscript_call \
               172_vec_subscript_index_ptr 174_vec_subscript_index_field \
               177_vec_subscript_mcall \
               178_vec_subscript_global_ptr 179_map_subscript_deref \
               200_map_container_value 201_foreach_container_view \
               263_index_chain3; do
    if "$ct" --emit-c "test/ast/$fixture/prog.ct" -o "$work/$fixture.c" >"$work/$fixture.out" 2>&1 \
       && cc -std=c99 -o "$work/$fixture" "$work/$fixture.c" >"$work/$fixture.cc" 2>&1 \
       && "$work/$fixture" >"$work/$fixture.run" 2>&1 \
       && cmp -s "$work/$fixture.run" "test/ast/$fixture/prog.expected.out"; then
        ok "vec/map subscript fixture $fixture runs to its pinned output"
    else
        bad "vec/map subscript fixture $fixture" "$(sed -n '1,8p' "$work/$fixture.out" "$work/$fixture.cc" "$work/$fixture.run" 2>/dev/null)"
    fi
done
# p52_index is not in this list: its INDEX_LIR / index_borrow_assign case fails
# on the pre-slice baseline too (it builds the fixture from a scratch cwd, where
# the fixture's own `struct Buf` collides), so it is not this slice's evidence.
for probe in p52_subscript p72_subscript p79_index i2_index \
             i2_index_syntax i2_index_write p69_containers; do
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (subscript protocol / key type / place / interface index)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_exprsubscript: OK"
exit "$fail"
