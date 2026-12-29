#!/bin/sh
# SH-209 DG-09 stage II: the TModule host leaves the file scope.
#
# `tir/TModule.type.ct` kept its `TModule` instance in the file-scope value
# definition `static struct TModule g_tir;` (D-117 (b), register row
# `selfhost/ct-ast/tir/TModule.type.ct:252 g_tir`).  The slice deletes that
# definition and holds the same process-lifetime instance in a function-local
# `static struct TModule t_module_session;` inside the existing
# `TModule::get()` accessor.  `--class b` drops 103 -> 102 and the register
# diffs to 0.  `ns_stateful_types` stays 15.
#
# `TModule::get()` already is the cross-unit accessor (`TBuilder.type.ct:2441`,
# `LirExpect.type.ct:152`, `Lower.h.ct:930`, `Lower.h.ct:1035`); its name,
# signature and visibility are unchanged, and get() stays one of the 5 static
# members of `impl TModule` (the other four are the pure static helpers).  No
# new get()/type/field/method/`char *`/goto is added and no static method is
# called through an instance handle (D-116).  TModule has no trait impl in
# this unit, so no vptr initialiser enters the function-local static; the two
# round seed re-sign, `check-seed` and the TIR/IR behaviour fixtures still gate
# the change.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/tmodule_state_check.py): no g_tir, the unit has
#     no file-scope data or type definitions left, exactly one
#     `TModule::get(void)` returning its single function-local static, the 5
#     static + 89 instance impl members (six const views + graph_has_cycle),
#     the 6-field layout in TModuleTypes.type.ct and no trait impl;
#   * the DG-09 gate: (a) 0, (b) 102 against the frozen 130 baseline, the
#     register lost only the g_tir row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no globals and no types,
#     get() stays static with the static local t_module_session, and the
#     static member set is unchanged;
#   * the behaviour: the emitter corpus (p88_emit), the LIR verifier
#     (p209_lir_expect_state) and the lir dependency gate stay green; the
#     full `test/ir/run.sh` suite is run separately in the slice evidence.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_tmodule_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209tmodule.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/tmodule: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/tmodule_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/tmodule_state_check.py --check >"$work/check.out" 2>&1; then
    ok "TModule has no g_tir file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "TModule shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'm = TModule::get();' selfhost/ct-ast/tir/TBuilder.type.ct \
    && grep -Fq 'm = tir::TModule::get();' selfhost/ct-ast/lir/LirExpect.type.ct \
    && [ "$(grep -c 'w->cursor.m = tir::TModule::get();' selfhost/ct-ast/lir/Lower.h.ct)" -eq 2 ]; then
    ok "the four cross-unit TModule::get() call sites are unchanged"
else
    bad "cross-unit caller" "a TModule::get() call site in TBuilder/LirExpect/Lower changed"
fi
if grep -q 'static struct TModule g_tir' selfhost/ct-ast/tir/TModule.type.ct; then
    bad "retired definition" "the file-scope g_tir definition is still in the unit"
else
    ok "the file-scope g_tir definition is gone"
fi
if grep -q 'static struct TModule t_module_session;' selfhost/ct-ast/tir/TModule.type.ct; then
    ok "TModule::get() holds its function-local static t_module_session"
else
    bad "t_module_session holder" "TModule::get() lost its function-local static"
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
if awk -F '\t' '$1=="selfhost/ct-ast/tir/TModule.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_tir'; then
    bad "dg09 (b) register shape" "the retired g_tir row is still registered"
elif awk -F '\t' '$1=="selfhost/ct-ast/tir/TModule.type.ct"' tools/gates/dg09-b-register.tsv | grep -q .; then
    bad "dg09 (b) register shape" "TModule.type.ct still registers a file-scope value"
else
    ok "dg09 (b) register shape: TModule.type.ct registers no file-scope value"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_tmodule: OK"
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
u = units["selfhost/ct-ast/tir/TModule.type.ct"]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
assert u["types"] == [], "unit type surface changed: %s" % [t["name"] for t in u["types"]]
fns = {f["name"]: f for f in u["functions"]}
assert len(fns) == 94, "unit function count changed: %d" % len(fns)
assert "get" in fns and fns["get"]["kind"] == "static", \
    "get() is not static: %s" % fns.get("get")
locs = [x for x in fns["get"].get("locals", [])
        if x["name"] == "t_module_session"]
assert len(locs) == 1 and locs[0]["static"], \
    "get() lost its function-local static t_module_session: %s" % fns["get"].get("locals")
statics = sorted(n for n, f in fns.items() if f["kind"] == "static")
assert statics == ["get", "tir_free_param", "tir_reserve", "tir_type_kind",
                   "tmod_spelling_free"], "static method set changed: %s" % statics
for n in ("stats_view", "files_view", "pools_view", "body_view", "adt_view",
          "graph_view", "graph_has_cycle"):
    assert n in fns, "%s() is gone" % n
    assert fns[n]["kind"] != "static", "%s became static" % n
print("audit facts: TModule.type.ct has no file-scope globals and no types, "
      "get() stays static with the static local t_module_session, the 5-member "
      "static set is unchanged and the six const views + graph_has_cycle stay "
      "instance methods")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- TIR/IR behaviour: emitter corpus, LIR verifier, lir deps ----------------
if bash test/ast/p88_emit.sh "$ct" >"$work/p88.out" 2>"$work/p88.err"; then
    ok "p88_emit (emitter corpus byte-identical)"
else
    bad "p88_emit" "$(cat "$work/p88.out" "$work/p88.err" | tail -8)"
fi
if sh test/ast/p209_lir_expect_state.sh "$ct" >"$work/lirexpect.out" 2>"$work/lirexpect.err"; then
    ok "p209_lir_expect_state (LIR verifier positive and CT_LIR_FAULT negative)"
else
    bad "p209_lir_expect_state" "$(cat "$work/lirexpect.out" "$work/lirexpect.err" | tail -8)"
fi
if sh test/ast/p209_lir_deps.sh >"$work/lirdeps.out" 2>"$work/lirdeps.err"; then
    ok "p209_lir_deps (lir dependency declaration)"
else
    bad "p209_lir_deps" "$(cat "$work/lirdeps.out" "$work/lirdeps.err" | tail -8)"
fi
[ "$fail" -eq 0 ] && echo "p209_tmodule: OK"
exit "$fail"
