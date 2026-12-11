#!/bin/sh
# CI-20 negative fixture (AGENTS 8.3): the main Linux and macOS jobs must run
# every governance gate by name and print one exit code per gate; a missing
# script or dependency must fail the job, never skip. This is the local stand-in
# for `act`: it runs the same runner the workflow calls against injected defects
# and requires a red verdict.
#
#   * both jobs call `tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9` and the preflight;
#   * a missing gate script fails preflight (no skip);
#   * an unmarked free function turns G1 red;
#   * a fake AWS key turns G7 red through the same runner;
#   * the clean tree's G1 is green.
#
# Usage: sh test/gates/ci20_gate_coverage_test.sh
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd -- "$here/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/ci20gate.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM

fail=0
ok()  { printf 'ok   %s\n' "$1"; }
bad() { echo "FAIL ci20/gate-coverage: $1" >&2; [ $# -gt 1 ] && printf '  %s\n' "$2" >&2; fail=1; }

wf="$root/.github/workflows/ci.yml"
pre="$root/tools/ci-preflight.sh"
run="$root/tools/ci-gates.sh"

if [ ! -f "$wf" ]; then
    echo "FAIL ci20/gate-coverage: $wf missing" >&2
    exit 1
fi

# 1. the two main jobs call the explicit seven-gate runner and the preflight.
job_has() { # <job-name> <literal>
    awk -v job="$1:" -v pat="$2" '
        /^  [A-Za-z0-9_-]+:[[:space:]]*$/ { in_job = ($1 == job); next }
        in_job && index($0, pat) { found = 1 }
        END { exit(found ? 0 : 1) }
    ' "$wf"
}
gates_line='bash tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9'
for job in ubuntu-gcc macos-clang; do
    if job_has "$job" "$gates_line"; then
        ok "$job runs all seven governance gates"
    else
        bad "$job does not run '$gates_line'"
    fi
    if job_has "$job" 'bash tools/ci-preflight.sh'; then
        ok "$job runs the Python >= 3.7 preflight"
    else
        bad "$job does not run tools/ci-preflight.sh"
    fi
done
if grep -q 'continue-on-error' "$wf"; then
    bad "ci.yml contains continue-on-error; a gate must never fail open"
else
    ok "ci.yml has no continue-on-error"
fi

if [ ! -f "$pre" ] || [ ! -f "$run" ]; then
    bad "tools/ci-preflight.sh or tools/ci-gates.sh missing"
    echo "FAIL ci20/gate-coverage" >&2
    exit 1
fi

# 2. a missing gate script is a hard preflight failure, not a skip.
copy="$work/missing"
mkdir -p "$copy"
if ! git -C "$root" archive HEAD | tar -x -C "$copy"; then
    bad "cannot archive HEAD"
    exit 1
fi
rm -f "$copy/tools/gates/secret_scan.py"
if bash "$copy/tools/ci-preflight.sh" >"$work/pre.out" 2>&1; then
    bad "preflight passed with tools/gates/secret_scan.py removed"
elif grep -q 'missing tools/gates/secret_scan.py' "$work/pre.out"; then
    ok "a missing gate script fails preflight"
else
    bad "preflight failed without naming the missing script" "$(tail -n 3 "$work/pre.out")"
fi

# 3. an unmarked free function must turn G1 red.
copy="$work/freefn"
mkdir -p "$copy"
if ! git -C "$root" archive HEAD | tar -x -C "$copy"; then
    bad "cannot archive HEAD"
    exit 1
fi
cat >"$copy/selfhost/ct-ast/Ci20Probe.h.ct" <<'EOF'
/* CI-20 negative probe: an untagged free function must turn G1 red. */
int ci20_unmarked_probe(int x)
{
    return x + 1;
}
EOF
if bash "$copy/tools/check.sh" g1 >"$work/g1.out" 2>&1; then
    bad "G1 stayed green with an unmarked free function"
elif grep -q 'free function' "$work/g1.out"; then
    ok "an unmarked free function turns G1 red"
else
    bad "G1 failed without the free-function diagnostic" "$(tail -n 3 "$work/g1.out")"
fi

# 4. a fake secret must turn G7 red through the same runner the workflow calls.
copy="$work/secret"
mkdir -p "$copy"
if ! git -C "$root" archive HEAD | tar -x -C "$copy"; then
    bad "cannot archive HEAD"
    exit 1
fi
printf 'aws = "AKIA%s"\n' 'IOSFODNN7EXAMPLE' >"$copy/ci20-secret.txt"
if bash "$copy/tools/ci-gates.sh" g7 >"$work/g7.out" 2>&1; then
    bad "the gate runner stayed green with a secret in the tree"
elif grep -q 'aws-access-key' "$work/g7.out" && grep -q 'gate g7: exit 1' "$work/g7.out"; then
    ok "a secret turns G7 red and the runner prints its exit code"
else
    bad "secret injection did not produce the expected G7 red" "$(tail -n 5 "$work/g7.out")"
fi

# 5. the clean tree is still green (the normal path CI claims).
if bash "$root/tools/check.sh" g1 >"$work/clean.out" 2>&1; then
    ok "clean tree G1 is green"
else
    bad "clean tree G1 is red" "$(tail -n 3 "$work/clean.out")"
fi

if [ "$fail" -ne 0 ]; then
    echo "FAIL ci20/gate-coverage" >&2
    exit 1
fi
echo "OK ci20/gate-coverage (YAML coverage + missing-script + free-function + secret negatives)"
