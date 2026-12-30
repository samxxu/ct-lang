#!/bin/sh
# SH-209 DG-09 stage II (D-119 bundle): five EmitWriters slice singletons leave
# the file scope.
#
# `emit/EmitWriters.h.ct` kept `Emitter`-hosted (b) singleton stores at file
# scope (D-117 (b), register rows at lines 518-522):
#
#   static struct EmitHoist   g_hoist;
#   static struct EmitCond    g_cond;
#   static struct EmitInit    g_init;
#   static struct EmitExpr    g_expr;
#   static struct EmitArgTemp g_argtemp;
#
# D-119 allows one bundle of up to 5 same-file same-host migrations.  The slice
# deletes those five definitions and holds the same process-lifetime instances
# in function-local `static struct EmitXxx xxx_session;` objects inside the
# existing `writers_init()` binder, rewiring every `&g_*` reference there to
# the matching local; the retained `g_slices`/`g_inl`...`g_support` wires stay
# file-scope.  `--class b` drops 89 -> 84 (5 rows), `ns_stateful_types` stays
# 15, the register diffs to 0.
#
# `static struct EmitSlices g_slices;` is deliberately NOT migrated: it is the
# shared composition record read through the file-scope name by ~876
# references outside `writers_init()`, with no reusable accessor and no
# Emitter field for it, so localising it would need a new field/method or
# hundreds of call-site changes.  It stays file-scope with its 19-field layout
# pinned; the rationale is recorded in D-117's bundle section.
#
# All five hosts carry trait impls (`EmitHoistOps`, `EmitCondOps`,
# `EmitInitOps`, `EmitExprOps`, `EmitArgTempOps`), so the generated C's
# function-local statics carry the trait vptr initialisers through the existing
# `emit_vptr_stmts` path (same as EmitBoundary.c's `entry`, StmtMatch.c's
# `match_host` and the earlier stage II slices); the two-round seed re-sign,
# `check-seed` and the emit behaviour fixtures gate the change.  No new
# get()/type/field/method and no `char *`/goto; `g_pkg` / `g_pat` are not
# touched.
#
# The probe has four parts:
#   * the static shape (tools/emitslices_state_check.py): the five retired
#     names gone, exactly g_slices plus the 15 retained stores at file scope,
#     the 24 unit types, the five host layouts and the 19-field EmitSlices
#     layout, exactly one writers_init with exactly the five local statics,
#     the full 19-slot slice graph rewired, g_slices reference counts
#     (896 total / 876 outside writers_init), and the five trait
#     declarations/impls with their exact method sets; the checker selftest
#     has a file-scope-return, missing-local and reverted-link negative for
#     each of the five migration points, plus g_slices-local negatives;
#   * the DG-09 gate: (a) 0, (b) 84 against the frozen 130 baseline, types
#     15, the register lost only the five g_* rows (retained line numbers
#     follow) and diffs to 0;
#   * the compiler's own audit facts: only the 17 globals (16 stores plus
#     g_body_hook), 43 audit types, 207 functions (9 static), and
#     writers_init's five static locals;
#   * the behaviour: emit/back-pointer/free-ladder/module fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_emitslices_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209emitslices.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/emitslices: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/emitslices_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/emitslices_state_check.py --check >"$work/check.out" 2>&1; then
    ok "EmitWriters.h.ct has no g_hoist/g_cond/g_init/g_expr/g_argtemp file-scope value and writers_init() holds the five function-local statics"
else
    bad "EmitWriter slice host shape" "$(sed -n '1,14p' "$work/check.out")"
fi
for n in g_hoist g_cond g_init g_expr g_argtemp; do
    if grep -q "static struct Emit[A-Za-z]* $n;" selfhost/ct-ast/emit/EmitWriters.h.ct; then
        bad "retired definition $n" "the file-scope $n definition is still in the unit"
    fi
done
ok "the five file-scope slice definitions are gone"
for pair in EmitHoist:hoist_session EmitCond:cond_session EmitInit:init_session EmitExpr:expr_session EmitArgTemp:argtemp_session; do
    ty=${pair%%:*}; sn=${pair##*:}
    if grep -q "static struct $ty $sn;" selfhost/ct-ast/emit/EmitWriters.h.ct; then
        ok "writers_init() holds its function-local static $sn"
    else
        bad "$sn holder" "writers_init() lost its function-local static $sn"
    fi
done
if grep -q '^static struct EmitSlices g_slices;' selfhost/ct-ast/emit/EmitWriters.h.ct; then
    ok "g_slices stays file-scope (896 references, 876 outside writers_init; see D-117)"
else
    bad "g_slices" "g_slices left the file scope (not migrated in this slice)"
fi
if [ "$(grep -ow g_slices selfhost/ct-ast/emit/EmitWriters.h.ct | wc -l | tr -d ' ')" = "896" ]; then
    ok "g_slices reference count is still 896"
else
    bad "g_slices references" "expected 896 references to the retained g_slices record"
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
        *b_mutable_defs=79*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if [ "$(awk -F '\t' '$1=="selfhost/ct-ast/emit/EmitWriters.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ')" = "g_call g_calltail g_closure g_control g_exprkind g_func g_inl g_match g_misc g_node g_own_host g_recipe g_slices g_stmtdecl g_support g_try " ]; then
    ok "dg09 (b) register shape: EmitWriters.h.ct keeps g_slices plus the 15 retained stores"
else
    bad "dg09 (b) register shape" "EmitWriters.h.ct register rows are not the 16 retained names"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=79*scan=79*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_emitslices: OK"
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
u = units["selfhost/ct-ast/emit/EmitWriters.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
want = sorted(["g_slices", "g_inl", "g_exprkind", "g_call", "g_calltail",
               "g_try", "g_stmtdecl", "g_func", "g_control", "g_misc",
               "g_match", "g_recipe", "g_closure", "g_node", "g_support",
               "g_own_host", "g_body_hook"])
assert gnames == want, "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
assert len(types) == 43, "unit type surface changed: %d" % len(types)
raw = u["functions"]
assert len(raw) == 207, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
assert fns["writers_init"]["kind"] == "method", "writers_init kind changed"
locs = [x for x in fns["writers_init"].get("locals", []) if x.get("static")]
want_loc = ["hoist_session", "cond_session", "init_session", "expr_session",
            "argtemp_session"]
assert sorted(x["name"] for x in locs) == sorted(want_loc), \
    "writers_init function-local statics changed: %s" % locs
statics = sorted(f["name"] for f in raw if f["kind"] == "static")
assert len(statics) == 9, "static method set changed: %s" % statics
print("audit facts: EmitWriters.h.ct has 17 globals (16 retained stores + "
      "g_body_hook), 43 audit types, 207 functions (9 static) and "
      "writers_init holds the five static local sessions")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- emitter behaviour -------------------------------------------------------
if bash test/ast/p88_emit.sh "$ct" >"$work/p88emit.out" 2>"$work/p88emit.err"; then
    ok "p88_emit (emit behaviour)"
else
    bad "p88_emit" "$(cat "$work/p88emit.out" "$work/p88emit.err" | tail -8)"
fi
for probe in p209_emit_backptr; do
    if sh "test/ast/$probe.sh" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (emit behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done
for probe in p209_emitbind_instance p209_emitboundary_instance; do
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (emit behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done
if sh test/gates/d2_emit_realloc.sh "$root" >"$work/d2.out" 2>"$work/d2.err"; then
    ok "d2_emit_realloc.sh: $(tail -n 1 "$work/d2.out")"
else
    bad "d2_emit_realloc.sh" "$(cat "$work/d2.out" "$work/d2.err" | head -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_emitslices: OK"
exit "$fail"
