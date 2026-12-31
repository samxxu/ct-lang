#!/usr/bin/env bash
# lang69_fmt_wiring.sh - LANG-69 LOCK-SHAPE1: the fmt MVP lock must run from a
# real gate chain, and its wiring must be provably failed by a deletion.
#
# The 2026-12-20 fmt lock (`5f93fe3b4`) drifted again within days because no
# chain ran `tools/ct_fmt.py --check` across the tree. The lesson is SH-193's:
# a checker wired to nothing is a checker that reports nothing. This fixture is
# the wiring negative for the new local hard-gate block (13k) and the
# `tools/check.sh fmt-lock` entry.
#
# Usage: bash test/gates/lang69_fmt_wiring.sh [repo-root]
# Exit: 0 pass, 1 fail.
set -u
root="${1:-$(cd -- "$(dirname -- "$0")/../.." && pwd)}"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL lang69w: $1" >&2; }

checkall=selfhost/check-all.sh
needed='tools/check.sh fmt-lock'

wired() { grep -qF "$needed" "$1"; }

# 1) the lock runs from the local hard-gate chain.
if [ ! -f "$checkall" ]; then
    bad "missing $checkall"
    echo "lang69_fmt_wiring: 1 failure(s)" >&2
    exit 1
fi
if wired "$checkall"; then
    ok "check-all.sh invokes the fmt lock"
else
    bad "check-all.sh does not invoke '$needed' (the gate runs nowhere)"
fi

# 2) announced by a numbered banner, so a failure names itself.
if grep -q '13k) fmt lock' "$checkall"; then
    ok "the fmt lock is announced by a numbered 13k banner"
else
    bad "the fmt lock has no numbered 13k banner in check-all.sh"
fi

# 3) a failing lock must actually fail the run (not `|| true`).
if grep -F "$needed" "$checkall" | grep -q '|| true'; then
    bad "the fmt lock call is masked with '|| true' (fail-open)"
else
    ok "the fmt lock call is not masked with '|| true'"
fi

# 4) the run_gate count stays 13 (a proof rides an existing-shaped block).
n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "13" ]; then
    ok "check-all.sh still declares 13 run_gate blocks (no count churn)"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 13)"
fi

# 5) NEGATIVE: delete the wiring from a copy and require the detector to red.
tmp=$(mktemp -d "${TMPDIR:-/tmp}/lang69w.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
grep -vF "$needed" "$checkall" >"$tmp/check-all.sh"
if wired "$tmp/check-all.sh"; then
    bad "detector stayed green on a copy with the wiring removed (fail-open)"
else
    ok "deleting the wiring from a copy turns the detector red"
fi
if [ "$(wc -l <"$tmp/check-all.sh")" -ge 50 ] && wired "$checkall"; then
    ok "the negative copy keeps the file's body (assertion 1 is meaningful)"
else
    bad "the negative copy is degenerate; assertion 1 would not be meaningful"
fi

# 6) tools/check.sh fmt-lock runs the gate selftest, the MVP fixture and the
#    real-tree check; none may be dropped into a vacuous entry.
if grep -q 'fmt_lock_check.py" --selftest' tools/check.sh \
   && grep -q 'test/ast/lang69_fmt.sh' tools/check.sh \
   && grep -q 'fmt_lock_check.py" "$root"' tools/check.sh; then
    ok "tools/check.sh fmt-lock wires selftest + fixture + tree check"
else
    bad "tools/check.sh fmt-lock is missing selftest, fixture or tree check"
fi

# 7) FMT-CT: the Ct `ct fmt` fixture rides check-ast, and deleting the line
#    from a copy must turn the detector red.
checkast=selfhost/check-ast.sh
if grep -qF 'test/ast/lang69_fmt_ct.sh' "$checkast"; then
    ok "check-ast.sh invokes the ct fmt Ct fixture"
else
    bad "check-ast.sh does not invoke test/ast/lang69_fmt_ct.sh"
fi
grep -vF 'test/ast/lang69_fmt_ct.sh' "$checkast" >"$tmp/check-ast.sh"
if grep -qF 'test/ast/lang69_fmt_ct.sh' "$tmp/check-ast.sh"; then
    bad "detector stayed green on a copy with the FMT-CT wiring removed (fail-open)"
else
    ok "deleting the FMT-CT wiring from a copy turns the detector red"
fi
if grep -F 'test/ast/lang69_fmt_ct.sh' "$checkast" | grep -q '|| true'; then
    bad "the FMT-CT fixture call is masked with '|| true' (fail-open)"
else
    ok "the FMT-CT fixture call is not masked with '|| true'"
fi

if [ "$fail" -eq 0 ]; then echo "lang69_fmt_wiring: OK"; exit 0; fi
echo "lang69_fmt_wiring: $fail failure(s)" >&2
exit 1
