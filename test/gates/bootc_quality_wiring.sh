#!/usr/bin/env bash
# bootc_quality_wiring.sh - BOOT-C-QUALITY B3 / ABI-AUDIT A3 negative fixtures.
#
# Proves the two new gates are wired into check-all.sh (not masked, count
# current) and that their checkers actually turn red on injected defects:
#   * c-quality-scan.py rejects a forbidden API (strcpy) and gates CQ-1 soft
#     metrics only under --strict-cq;
#   * abi-quality-check.py rejects a header with private layout / declaration
#     mismatches.
#
# Usage: bash test/gates/bootc_quality_wiring.sh [repo-root]
set -u
root="${1:-$(cd -- "$(dirname -- "$0")/../.." && pwd)}"
cd "$root" || exit 2
fail=0
ok()  { echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL bootcw: $1" >&2; }

checkall=selfhost/check-all.sh
for gate in selfhost/check-c-quality.sh selfhost/check-abi-quality.sh; do
    if grep -qF "bash $gate" "$checkall"; then
        ok "check-all.sh invokes $gate"
    else
        bad "check-all.sh does not invoke $gate"
    fi
    if grep -F "bash $gate" "$checkall" | grep -q '|| true'; then
        bad "$gate call is masked with '|| true' (fail-open)"
    else
        ok "$gate call is not masked with '|| true'"
    fi
done

n_run_gate=$(grep -cE '^\s*run_gate\s+"' "$checkall")
if [ "$n_run_gate" = "13" ]; then
    ok "check-all.sh declares 13 run_gate blocks"
else
    bad "check-all.sh declares $n_run_gate run_gate blocks (docs say 13)"
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/bootcw.XXXXXX")
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

# Wiring deletion negative (real detector function, both gates).
wired() { grep -qF "bash $2" "$1"; }
for gate in selfhost/check-c-quality.sh selfhost/check-abi-quality.sh; do
    if wired "$checkall" "$gate"; then
        ok "detector sees $gate in the real check-all.sh"
    else
        bad "detector does not see $gate in the real check-all.sh"
    fi
    grep -vF "bash $gate" "$checkall" >"$tmp/check-all.sh"
    if wired "$tmp/check-all.sh" "$gate"; then
        bad "detector stayed green with $gate deleted from a copy (fail-open)"
    elif [ "$(wc -l < "$tmp/check-all.sh")" -ge 50 ]; then
        ok "deleting $gate from a copy turns the detector red"
    else
        bad "negative copy is degenerate for $gate"
    fi
done

# c-quality negative: forbidden API must fail.
mkdir -p "$tmp/cq/bad/bootstrap/ct-ast"
printf '# c-quality-baseline v1\n# file<TAB>metric<TAB>value\n' >"$tmp/cq/bad-base.tsv"
printf 'void f(char *d, const char *s) { strcpy(d, s); }\n' \
    >"$tmp/cq/bad/bootstrap/ct-ast/bad.c"
if python3 tools/gates/c-quality-scan.py --root "$tmp/cq/bad" \
        --baseline "$tmp/cq/bad-base.tsv" --cc "${CC:-cc}" \
        >"$tmp/cq-bad.out" 2>&1; then
    bad "c-quality-scan accepted an injected forbidden strcpy"
elif grep -q 'forbid:strcpy' "$tmp/cq-bad.out"; then
    ok "c-quality-scan rejects injected strcpy"
else
    bad "c-quality-scan red without naming forbid:strcpy"
fi

# CQ-1 soft negative: >500-line function is report-only by default, strict red.
mkdir -p "$tmp/cq/soft/bootstrap/ct-ast"
{
    printf 'int big(void);\nint big(void) {\n    int x = 0;\n'
    i=0
    while [ "$i" -lt 505 ]; do
        printf '    x++;\n'
        i=$((i + 1))
    done
    printf '    return x;\n}\n'
} >"$tmp/cq/soft/bootstrap/ct-ast/big.c"
if python3 tools/gates/c-quality-scan.py --root "$tmp/cq/soft" \
        --baseline "$tmp/cq/bad-base.tsv" --cc "${CC:-cc}" \
        >"$tmp/cq-soft.out" 2>&1; then
    ok "CQ-1 >500-line function is non-blocking by default (D-084)"
else
    bad "CQ-1 soft metric blocked the gate"
fi
if python3 tools/gates/c-quality-scan.py --root "$tmp/cq/soft" \
        --baseline "$tmp/cq/bad-base.tsv" --cc "${CC:-cc}" --strict-cq \
        >"$tmp/cq-strict.out" 2>&1; then
    bad "CQ-1 --strict-cq stayed green on a >500-line function"
else
    ok "CQ-1 ratchet turns red under --strict-cq"
fi

# ABI negative: private layout in .abi.h must fail.
mkdir -p "$tmp/abi-out"
cat >"$tmp/abi-allow.tsv" <<'EOF'
# fixture<TAB>kind<TAB>symbol
t	header	ct_Bad
t	public	ct_Bad
EOF
cat >"$tmp/abi-out/x.abi.h" <<'EOF'
struct S { int n; };
void ct_Bad(void);
EOF
printf '# baseline\n' >"$tmp/abi-base.tsv"
printf '# exceptions\n' >"$tmp/abi-exc.tsv"
if python3 tools/gates/abi-quality-check.py --fixture t --outdir "$tmp/abi-out" \
        --allowlist "$tmp/abi-allow.tsv" --baseline "$tmp/abi-base.tsv" \
        --exceptions "$tmp/abi-exc.tsv" --expect-no-source \
        >"$tmp/abi-bad.out" 2>&1; then
    bad "abi-quality-check accepted private layout in .abi.h"
elif grep -q 'declarations only' "$tmp/abi-bad.out"; then
    ok "abi-quality-check rejects private layout in .abi.h"
else
    bad "abi-quality-check red without the declarations-only reason"
fi

# ABI negative: undeclared/extra header symbol must fail.
cat >"$tmp/abi-out/x.abi.h" <<'EOF'
void ct_Other(void);
EOF
if python3 tools/gates/abi-quality-check.py --fixture t --outdir "$tmp/abi-out" \
        --allowlist "$tmp/abi-allow.tsv" --baseline "$tmp/abi-base.tsv" \
        --exceptions "$tmp/abi-exc.tsv" --expect-no-source \
        >"$tmp/abi-bad2.out" 2>&1; then
    bad "abi-quality-check accepted an allowlist mismatch"
elif grep -q 'declaration set != allowlist' "$tmp/abi-bad2.out"; then
    ok "abi-quality-check rejects a header allowlist mismatch"
else
    bad "abi-quality-check red without the allowlist reason"
fi

if [ "$fail" -eq 0 ]; then echo "bootc_quality_wiring: OK"; exit 0; fi
echo "bootc_quality_wiring: $fail failure(s)" >&2
exit 1
