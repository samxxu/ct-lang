#!/bin/sh
# SH-209 DG-09 stage II: the match host leaves the file scope.
#
# `grammar/StmtMatch.type.ct` kept its one `StmtMatchHost` instance in the
# file-scope value definition `static struct StmtMatchHost g_stmt_match;`
# (D-117 (b), register row `grammar/StmtMatch.type.ct:131 g_stmt_match`).
# The slice deletes that definition and holds the same process-lifetime
# instance in a function-local `static struct StmtMatchHost` inside the
# existing `StmtMatchNs::host()` accessor.  The other (b) definition in the
# unit (`g_pat`) is out of this slice and stays at file scope.  `--class b`
# drops 129 -> 128, `--class a` stays 0, and the register diffs to 0.
#
# Why not `StmtMatchHost::get()`: the record already crosses the unit through
# `StmtMatchNs::host()`, whose name/signature/visibility is unchanged; adding
# a `get()` would put a new method on a public record with a type-cap row and
# touch the public method face, which the slice does not need.  No new type,
# no new field, no new `char *`, no goto, no static method through an instance
# handle (D-116).
#
# The probe has four parts:
#   * the static shape (tools/stmtmatch_state_check.py): no g_stmt_match
#     definition or name, exactly one g_pat (b) row, zero (a) rows, and one
#     `StmtMatchNs::host()` that returns its single function-local static;
#   * the DG-09 gate: (a) 0, (b) 128 against the frozen 130 baseline, the
#     register lost only the g_stmt_match row and still diffs to 0;
#   * the compiler's own audit facts: the unit has no g_stmt_match global,
#     keeps g_pat, and host() is a static member;
#   * the behaviour: the match statement and match expression fixtures stay
#     green.
#
# `check-ast.sh` runs it after the compiler it just built (DG-09 stage II).
#
# Usage: sh test/ast/p209_stmtmatch_state.sh [ct-ast]
#        (without the argument the probe builds ct-ast from the frozen seed)
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/p209stmtmatch.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
cd "$root" || exit 1
CT_CORE_DIR="$root/lib/core"
CT_C_BOUNDARY=allow
export CT_CORE_DIR CT_C_BOUNDARY
fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL p209/stmtmatch: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

if python3 tools/stmtmatch_state_check.py --selftest >"$work/selftest.out" 2>&1; then
    ok "checker selftest ($(tail -n 1 "$work/selftest.out"))"
else
    bad "checker selftest" "$(sed -n '1,8p' "$work/selftest.out")"
fi
if python3 tools/stmtmatch_state_check.py --check >"$work/check.out" 2>&1; then
    ok "StmtMatch has no file-scope host and host() returns a function-local static ($(tail -n 1 "$work/check.out"))"
else
    bad "StmtMatch shape" "$(sed -n '1,12p' "$work/check.out")"
fi
if grep -Fq 'StmtMatchNs::host()' selfhost/ct-ast/grammar/Stmt.h.ct; then
    ok "the cross-unit StmtMatchNs::host() caller is unchanged"
else
    bad "cross-unit caller" "Stmt.h.ct no longer calls StmtMatchNs::host()"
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
        *b_mutable_defs=128*baseline=130*ns_stateful_types=24*\ baseline=26*) ok "dg09 (b) ratchet: $first" ;;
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
if awk -F '\t' '$1=="selfhost/ct-ast/grammar/StmtMatch.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_stmt_match'; then
    bad "dg09 (b) register shape" "the retired g_stmt_match row is still registered"
elif awk -F '\t' '$1=="selfhost/ct-ast/grammar/StmtMatch.type.ct"{print $3}' tools/gates/dg09-b-register.tsv | grep -qx 'g_pat'; then
    ok "dg09 (b) register shape: g_stmt_match gone, out-of-slice g_pat still registered"
else
    bad "dg09 (b) register shape" "g_pat disappeared from the register"
fi
if python3 tools/check-dg09-scope.py --register >"$work/dg09r.out" 2>&1; then
    first=$(head -1 "$work/dg09r.out")
    case $first in
        *rows=128*scan=128*diff=0*) ok "dg09 (b) register: $first" ;;
        *) bad "dg09 (b) register numbers" "$first" ;;
    esac
else
    bad "dg09 (b) register" "$(head -4 "$work/dg09r.out" | tr '\n' ' ')"
fi

ct=${1:-}
if [ -z "$ct" ]; then
    if ! sh selfhost/seed-ct.sh build "$work/ct-ast" >"$work/seed.out" 2>&1; then
        bad "building ct-ast from the frozen seed" "$(sed -n '1,4p' "$work/seed.out")"
        echo; [ "$fail" -eq 0 ] && echo "p209_stmtmatch: OK"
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
        if u["path"] == "selfhost/ct-ast/grammar/StmtMatch.type.ct"]
assert len(unit) == 1, "StmtMatch.type.ct not in the facts"
u = unit[0]
names = sorted(g["name"] for g in u["globals"])
assert "g_stmt_match" not in names, "g_stmt_match is still a file-scope global"
assert "g_pat" in names, "out-of-slice g_pat is missing: %s" % names
fns = {f["name"]: f for f in u["functions"]}
assert "host" in fns, "StmtMatchNs::host() is gone"
assert fns["host"]["kind"] == "static", fns["host"]
print("audit facts: no g_stmt_match global, g_pat stays, host() is a static "
      "member")
PY_END
    if [ $? -eq 0 ]; then
        ok "$(cat "$work/facts.out")"
    else
        bad "audit facts" "$(sed -n '1,6p' "$work/facts.out")"
    fi
else
    bad "audit facts" "$(sed -n '1,4p' "$work/facts.err")"
fi

# --- the match behaviour fixtures --------------------------------------------
if bash test/ast/p84_match.sh "$ct" >"$work/p84.out" 2>"$work/p84.err"; then
    ok "p84_match.sh: $(tail -n 1 "$work/p84.out")"
else
    bad "p84_match.sh" "$(cat "$work/p84.out" "$work/p84.err" | head -8)"
fi
if bash test/ast/l29b5_match_expr.sh "$ct" >"$work/l29b5.out" 2>"$work/l29b5.err"; then
    ok "l29b5_match_expr.sh: $(tail -n 1 "$work/l29b5.out")"
else
    bad "l29b5_match_expr.sh" "$(cat "$work/l29b5.out" "$work/l29b5.err" | head -8)"
fi

[ "$fail" -eq 0 ] && echo "p209_stmtmatch: OK"
exit "$fail"
