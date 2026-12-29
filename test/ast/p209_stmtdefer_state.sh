#!/bin/sh
# SH-209 DG-09 stage II: the StmtDefer session leaves the file scope.
#
# `grammar/StmtDefer.type.ct` kept its `StmtDefer` instance in the file-scope
# value definition `static struct StmtDefer g_stmt_defer;` (D-117 (b), register
# row `selfhost/ct-ast/grammar/StmtDefer.type.ct:111 g_stmt_defer`).  The slice
# deletes that definition and holds the same process-lifetime instance in a
# function-local `static struct StmtDefer` inside the existing
# `StmtDeferNs::host()` accessor.  `--class b` drops 125 -> 124, the register
# diffs to 0, and `ns_stateful_types` drops 24 -> 23 because `StmtDeferNs` no
# longer reaches a file-scope mutable name.
#
# `StmtDeferNs::host()` already is the host accessor (Stmt.h.ct calls it); its
# name/signature/visibility is unchanged.  `StmtDefer` has a trait impl and the
# generated C carries a trait-vptr static initialiser: the function-local
# static is initialised through the same emitter `emit_vptr_stmts` path used by
# `EmitBoundary.c`'s `entry` and `StmtMatch.c`'s `match_host`, verified by the
# two-round seed re-sign and `check-seed`.  No new get(), type, field, `char *`
# or goto is added; no static method through an instance handle (D-116); the
# StmtDefer type-cap row (row/11/13) is untouched.
#
# The probe has four parts:
#   * the static shape (tools/stmtdefer_state_check.py): no g_stmt_defer, no
#     file-scope data in the unit, exactly one `StmtDeferNs::host()` returning
#     its single function-local static, the facade still zero-field with only
#     host(), the 13 StmtDeferOps instance methods, and Stmt::autodrop_append;
#   * the DG-09 gate: (a) 0, (b) 124 against the frozen 130 baseline, the
#     register lost only the g_stmt_defer row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no file-scope global, host
#     is a static member, StmtDefer still has its 11 fields and no new type;
#   * the behaviour: the defer/errdefer diagnostic probe and the defer/own
#     order probe stay green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_stmtdefer_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209stmtdefer.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/stmtdefer: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/stmtdefer_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/stmtdefer_state_check.py --check >"$work/check.out" 2>&1; then
    ok "StmtDefer has no g_stmt_defer file-scope value and host() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "StmtDefer shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'g_stmt.slices.defer = StmtDeferNs::host();' selfhost/ct-ast/grammar/Stmt.h.ct; then
    ok "the cross-unit StmtDeferNs::host() caller is unchanged"
else
    bad "cross-unit caller" "Stmt.h.ct no longer binds g_stmt.slices.defer through StmtDeferNs::host()"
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
        *b_mutable_defs=103*baseline=130*ns_stateful_types=15*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/StmtDefer.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_stmt_defer'; then
    bad "dg09 (b) register shape" "the retired g_stmt_defer row is still registered"
elif [ -n "$(awk -F '\t' '$1=="selfhost/ct-ast/grammar/StmtDefer.type.ct"' tools/gates/dg09-b-register.tsv)" ]; then
    bad "dg09 (b) register shape" "StmtDefer.type.ct still has a file-scope (b) row"
else
    ok "dg09 (b) register shape: StmtDefer.type.ct has no (b) row"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=103*scan=103*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_stmtdefer: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/StmtDefer.type.ct"]
assert len(unit) == 1, "StmtDefer.type.ct not in the facts"
u = unit[0]
gnames = [g["name"] for g in u["globals"]]
assert gnames == [], "file-scope globals changed: %s" % gnames
fns = {f["name"]: f for f in u["functions"]}
assert "host" in fns, "StmtDeferNs::host() is gone"
assert fns["host"]["kind"] == "static", fns["host"]
assert "autodrop_append" in fns, "Stmt::autodrop_append is gone"
want = ["defer_ahead", "err_ahead", "errdefer_ahead", "errdefer_own_refs",
        "trailing_alias", "parse_trailing_defer", "defer_active_depth",
        "defer_mark_block", "defer_add", "defer_run_node", "defer_prepend",
        "try_attach", "defer_flush_block"]
missing = [n for n in want if n not in fns]
assert not missing, "StmtDeferOps methods missing: %s" % missing
tys = {t["name"]: t for t in u["types"]}
assert sorted(tys) == ["grammar_StmtDeferNs"], "unit types changed: %s" % sorted(tys)
assert len(tys["grammar_StmtDeferNs"]["fields"]) == 0, \
    "StmtDeferNs gained fields: %s" % tys["grammar_StmtDeferNs"]["fields"]
core = [x for x in d["units"]
        if x["path"] == "selfhost/ct-ast/grammar/StmtCore.type.ct"]
assert len(core) == 1, "StmtCore.type.ct not in the facts"
defs = [t for t in core[0]["types"] if t["name"].endswith("StmtDefer")]
assert len(defs) == 1, "expected one StmtDefer type, got %s" % [t["name"] for t in defs]
assert len(defs[0]["fields"]) == 11, \
    "StmtDefer field count changed: %s" % defs[0]["fields"]
print("audit facts: StmtDefer.type.ct has no file-scope global, host is a static "
      "member, the 13 StmtDeferOps methods and 11 StmtDefer fields remain")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the defer/errdefer behaviour fixtures -----------------------------------
if bash test/ast/p38_probe.sh "$ct" >"$work/p38.out" 2>"$work/p38.err"; then
    ok "defer diagnostics and the first defer program stay green"
else
    bad "defer diagnostics fixture" "$(cat "$work/p38.out" "$work/p38.err" | tail -8)"
fi
if bash test/ast/p40_order_own.sh "$ct" >"$work/p40.out" 2>"$work/p40.err"; then
    ok "defer/errdefer/own order and own-conflict fixture stay green"
else
    bad "defer/own order fixture" "$(cat "$work/p40.out" "$work/p40.err" | tail -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_stmtdefer: OK"
exit "$fail"
