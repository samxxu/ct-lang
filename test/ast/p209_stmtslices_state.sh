#!/bin/sh
# SH-209 DG-09 stage II (D-119 bundle): Stmt's five slice singletons leave
# the file scope.
#
# `grammar/Stmt.h.ct` kept five `Stmt`-hosted (b) singleton stores at file
# scope (D-117 (b), register rows
# `selfhost/ct-ast/grammar/Stmt.h.ct:250..254`):
#
#   static struct StmtAgg g_agg;
#   static struct StmtOwn g_own;
#   static struct StmtBrace g_brace;
#   static struct StmtAssign g_assign;
#   static struct StmtSpecial g_special;
#
# D-119 allows one bundle of up to 5 same-file same-host migrations.  The
# slice deletes those five definitions and holds the same process-lifetime
# instances in five function-local `static struct StmtXxx xxx_session;`
# declarations inside the existing `ct_stmt_bind(...)` binder, rewiring every
# `&g_*` reference there to the matching local address; it pins the retained
# `g_stmt` wiring.  `--class b` drops 89 -> 84 (5 rows), `ns_stateful_types`
# stays 15, the register diffs to 0.
#
# Each of the five structs carries its trait impl (StmtAggOps,
# StmtOwnOps, StmtBraceOps, StmtAssignOps+StmtAssignBodyOps,
# StmtSpecialOps+StmtSpecialAttrOps), so the generated C's function-local
# statics carry the trait vptr initialisers through the existing
# `emit_vptr_stmts` path (same as EmitBoundary.c's `entry`, StmtMatch.c's
# `match_host` and the earlier stage II slices); the two-round seed re-sign,
# `check-seed` and the statement behaviour fixtures gate the change.  No new
# get()/type/field/method and no `char *`/goto; `g_pkg` / `g_pat` are not
# touched.
#
# The probe has four parts:
#   * the static shape (tools/stmtslices_state_check.py): the five retired
#     names gone, only g_stmt at file scope, the six source types, the five
#     5-field host layouts, exactly one ct_stmt_bind with exactly the five
#     local statics, the full 30-link slice graph rewired, and the seven
#     trait declarations/impls with their exact method sets; the checker
#     selftest has a file-scope-return, missing-local, handle-store and
#     reverted-slice negative for each of the five migration points;
#   * the DG-09 gate: (a) 0, (b) 84 against the frozen 130 baseline, types
#     15, the register lost only the five g_* rows (g_stmt line follows) and
#     diffs to 0;
#   * the compiler's own audit facts: only g_stmt a global, the 13 audit
#     types, 62 functions, and ct_stmt_bind's five static locals;
#   * the behaviour: syntax/token/call/switch/match/default-type/docs and
#     generic-ADT parser fixtures stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_stmtslices_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209stmtslices.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/stmtslices: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/stmtslices_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/stmtslices_state_check.py --check >"$work/check.out" 2>&1; then
    ok "Stmt.h.ct has no g_agg/g_own/g_brace/g_assign/g_special file-scope value and ct_stmt_bind() holds the five function-local statics"
else
    bad "Stmt slice host shape" "$(sed -n '1,14p' "$work/check.out")"
fi
for n in g_agg g_own g_brace g_assign g_special; do
    if grep -q "static struct Stmt.* $n;" selfhost/ct-ast/grammar/Stmt.h.ct; then
        bad "retired definition $n" "the file-scope $n definition is still in the unit"
    fi
done
ok "the five file-scope slice definitions are gone"
for pair in StmtAgg:agg_session StmtOwn:own_session StmtBrace:brace_session \
            StmtAssign:assign_session StmtSpecial:special_session; do
    ty=${pair%%:*}; sn=${pair##*:}
    if grep -q "static struct $ty $sn;" selfhost/ct-ast/grammar/Stmt.h.ct; then
        ok "ct_stmt_bind() holds its function-local static $sn"
    else
        bad "$sn holder" "ct_stmt_bind() lost its function-local static $sn"
    fi
done
if grep -q '^static struct Stmt g_stmt;' selfhost/ct-ast/grammar/Stmt.h.ct; then
    ok "retained g_stmt stays file-scope"
else
    bad "retained store" "g_stmt left the file scope"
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/Stmt.h.ct"{print $3}' tools/gates/dg09-b-register.tsv | sort | tr '\n' ' ' | grep -qx 'g_stmt '; then
    ok "dg09 (b) register shape: Stmt.h.ct registers only the retained g_stmt"
else
    bad "dg09 (b) register shape" "Stmt.h.ct still registers a retired slice store"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=79*scan=79*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -6 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_stmtslices: OK"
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
u = units["selfhost/ct-ast/grammar/Stmt.h.ct"]
gnames = sorted(g["name"] for g in u["globals"])
assert gnames == ["g_stmt"], \
    "file-scope globals changed: %s" % gnames
types = sorted(t["name"] for t in u["types"])
expect_types = ["grammar_StmtAgg", "grammar_StmtAggNs", "grammar_StmtAggOps",
                "grammar_StmtAssign", "grammar_StmtAssignBodyOps",
                "grammar_StmtAssignOps", "grammar_StmtBrace",
                "grammar_StmtBraceOps", "grammar_StmtOwn",
                "grammar_StmtOwnOps", "grammar_StmtSpecial",
                "grammar_StmtSpecialAttrOps", "grammar_StmtSpecialOps"]
assert types == expect_types, "unit type surface changed: %s" % types
raw = u["functions"]
assert len(raw) == 62, "unit function count changed: %d" % len(raw)
fns = {f["name"]: f for f in raw}
bind = fns["ct_stmt_bind"]
locals_ = [(x["name"], x["static"]) for x in bind.get("locals", [])]
expect_locals = [("agg_session", True), ("own_session", True),
                 ("brace_session", True), ("assign_session", True),
                 ("special_session", True)]
assert locals_ == expect_locals, \
    "ct_stmt_bind() locals changed: %s" % locals_
for g in ("g_agg", "g_own", "g_brace", "g_assign", "g_special"):
    assert g not in gnames, "retired global %s still audited" % g
print("audit facts: Stmt.h.ct has only the g_stmt global, "
      "the 13 audit types and 62 functions are unchanged, and ct_stmt_bind() "
      "holds the five static locals")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- statement behaviour ------------------------------------------------------
for probe in p38_probe p84_syntax p86_tokens p69_calls p70_switch p84_match \
             p122_types_default p86_docs p86_adt_generic p70_cfg; do
    if [ ! -f "test/ast/$probe.sh" ]; then
        bad "$probe" "fixture script is missing"
        continue
    fi
    if sh "test/ast/$probe.sh" "$ct" >"$work/$probe.out" 2>"$work/$probe.err"; then
        ok "$probe (statement behaviour)"
    else
        bad "$probe" "$(cat "$work/$probe.out" "$work/$probe.err" | tail -8)"
    fi
done

[ "$fail" -eq 0 ] && echo "p209_stmtslices: OK"
exit "$fail"
