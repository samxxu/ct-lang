#!/bin/sh
# SH-209 DG-09 stage II: the TirEntry host leaves the file scope.
#
# `tir/TBuilder.type.ct` kept its `TirEntry` instance in the file-scope value
# definition `static struct TirEntry g_tirentry;` (D-117 (b), register row
# `selfhost/ct-ast/tir/TBuilder.type.ct:3040 g_tirentry`).  The slice deletes
# that definition and holds the same process-lifetime instance in a
# function-local `static struct TirEntry tirentry_session;` inside the existing
# `TirEntry::get()` accessor, which sets `.tb = &g_tb` and returns its address.
# `--class b` drops 101 -> 100 and the register diffs to 0.
# `ns_stateful_types` stays 15.
#
# `TirEntry::get()` already is the cross-unit accessor (`Lower.h.ct:950/1048`,
# `LowerEntry.type.ct:167`, `Driver.h.ct:1445`); its name, signature and
# visibility are unchanged.  The companion file-scope `g_tb` (the next slice's
# target), the 6-field / 14-method TBuilder host and its two trait impls stay
# untouched.  No new get()/type/field/method/`char *`/goto is added and no
# static method is called through an instance handle (D-116).  TirEntry has no
# trait impl in this unit, so no vptr initialiser enters the function-local
# static; the two round seed re-sign, `check-seed` and the TIR/IR behaviour
# fixtures still gate the change.  `g_pkg` / `g_pat` are not touched.
#
# The probe has four parts:
#   * the static shape (tools/tirentry_state_check.py): no g_tirentry, the
#     only file-scope data is the kept g_tb, the eight struct layouts stay,
#     exactly one `TirEntry::get()` setting its single function-local static
#     and returning it, the 2 static + 4 instance impl TirEntry members, and
#     the 6 + 8 TBuilder trait methods;
#   * the DG-09 gate: (a) 0, (b) 100 against the frozen 130 baseline, the
#     register lost only the g_tirentry row and still diffs to 0;
#   * the compiler's own audit facts: the unit has only the g_tb global,
#     get() stays static with the static local tirentry_session, and the
#     static member set is unchanged;
#   * the behaviour: the emitter corpus (p88_emit), the LIR verifier
#     (p209_lir_expect_state) and the TIR/LIR probe (test/ir/run.sh with
#     CT_IR_SELFHOST=0) stay green; the full self-host `test/ir/run.sh` suite
#     is run separately in the slice evidence.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_tirentry_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209tirentry.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/tirentry: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/tirentry_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/tirentry_state_check.py --check >"$work/check.out" 2>&1; then
    ok "TirEntry has no g_tirentry file-scope value and get() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "TirEntry shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if [ "$(grep -c 'tir::TirEntry::get()' selfhost/ct-ast/lir/Lower.h.ct)" -eq 2 ] \
    && [ "$(grep -c 'tir::TirEntry::get()' selfhost/ct-ast/lir/LowerEntry.type.ct)" -eq 1 ] \
    && [ "$(grep -c 'tir::TirEntry::get()' selfhost/ct-ast/cli/Driver.h.ct)" -eq 1 ]; then
    ok "the four cross-unit TirEntry::get() call sites are unchanged"
else
    bad "cross-unit caller" "a TirEntry::get() call site in Lower/LowerEntry/Driver changed"
fi
if grep -q 'static struct TirEntry g_tirentry' selfhost/ct-ast/tir/TBuilder.type.ct; then
    bad "retired definition" "the file-scope g_tirentry definition is still in the unit"
else
    ok "the file-scope g_tirentry definition is gone"
fi
if grep -q 'static struct TirEntry tirentry_session;' selfhost/ct-ast/tir/TBuilder.type.ct \
    && grep -q 'tirentry_session.tb = &g_tb;' selfhost/ct-ast/tir/TBuilder.type.ct; then
    ok "TirEntry::get() holds its function-local static tirentry_session and seeds .tb"
else
    bad "tirentry_session holder" "TirEntry::get() lost its function-local static or .tb seed"
fi
if grep -q 'static struct TBuilder g_tb;' selfhost/ct-ast/tir/TBuilder.type.ct; then
    ok "the companion file-scope g_tb is still present (next slice's target)"
else
    bad "g_tb kept" "the out-of-scope g_tb definition was removed"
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
if awk -F '\t' '$1=="selfhost/ct-ast/tir/TBuilder.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_tirentry'; then
    bad "dg09 (b) register shape" "the retired g_tirentry row is still registered"
elif awk -F '\t' '$1=="selfhost/ct-ast/tir/TBuilder.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_tb'; then
    ok "dg09 (b) register shape: TBuilder.type.ct registers only the kept g_tb"
else
    bad "dg09 (b) register shape" "TBuilder.type.ct no longer registers the kept g_tb"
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
        echo; [ "$fail" -eq 0 ] && echo "p209_tirentry: OK"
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
u = units["selfhost/ct-ast/tir/TBuilder.type.ct"]
gnames = [g["name"] for g in u["globals"]]
assert gnames == ["g_tb"], "file-scope globals changed: %s" % gnames
structs = sorted(t["name"] for t in u["types"] if t.get("kind") == "struct")
assert structs == ["tir_BlockBuilder", "tir_BuildContext", "tir_ExprBuilder",
                   "tir_StmtBuilder", "tir_TBuilder", "tir_TbState",
                   "tir_TirEntry", "tir_TypeBuilder"], \
    "unit struct set changed: %s" % structs
fns = {f["name"]: f for f in u["functions"]}
assert len(fns) == 64, "unit function count changed: %d" % len(fns)
assert "get" in fns and fns["get"]["kind"] == "static", \
    "get() is not static: %s" % fns.get("get")
locs = [x for x in fns["get"].get("locals", [])
        if x["name"] == "tirentry_session"]
assert len(locs) == 1 and locs[0]["static"], \
    "get() lost its function-local static tirentry_session: %s" % fns["get"].get("locals")
statics = sorted(n for n, f in fns.items() if f["kind"] == "static")
assert statics == ["ct_tir_shadow_on", "get"], \
    "static method set changed: %s" % statics
for n in ("ct_tir_build_program", "ct_tir_shadow_program",
          "ct_tir_build_unit", "ct_tir_shadow_unit"):
    assert n in fns, "%s() is gone" % n
    assert fns[n]["kind"] != "static", "%s became static" % n
print("audit facts: TBuilder.type.ct has only the g_tb global, get() stays "
      "static with the static local tirentry_session, and the 2-static set "
      "plus the four instance entries are unchanged")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- TIR/IR behaviour: emitter corpus, LIR verifier, TIR/LIR probe -----------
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
if CT_IR_SELFHOST=0 bash test/ir/run.sh "$ct" >"$work/ir.out" 2>"$work/ir.err"; then
    ok "test/ir/run.sh (TIR/LIR corpus, verifier negatives and emitter equivalence)"
else
    bad "test/ir/run.sh" "$(cat "$work/ir.out" "$work/ir.err" | tail -8)"
fi
[ "$fail" -eq 0 ] && echo "p209_tirentry: OK"
exit "$fail"
