#!/usr/bin/env bash
# SH-231 P1-SCHEMA: `ct lint` rule registry schema + Ct reader fixture.
#
# Usage: bash test/ast/sh231_lint_schema.sh <ct-ast-binary>
# Exit: 0 pass, 1 fail.
set -u
ct=${1:?usage: sh231_lint_schema.sh <ct-ast-binary>}
case "$ct" in /*) ;; *) ct="$(pwd)/$ct" ;; esac
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$root" || exit 1
tmp=$(mktemp -d "${TMPDIR:-/tmp}/sh231schema.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
pass=0
fail=0
ok()  { pass=$((pass + 1)); printf 'ok   %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL sh231schema: %s%s\n' "$1" "${2:+: $2}" >&2; }

# 1) Python gate selftest + real-tree check.
if python3 tools/gates/ct_lint_rules_check.py --selftest >"$tmp/py.st" 2>&1; then
    ok "registry validator selftest"
else
    bad "registry validator selftest" "$(tail -2 "$tmp/py.st" | tr '\n' ' ')"
fi
if python3 tools/gates/ct_lint_rules_check.py --root "$root" >"$tmp/py.out" 2>&1; then
    ok "registry validator check"
else
    bad "registry validator check" "$(tail -2 "$tmp/py.out" | tr '\n' ' ')"
fi

# 2) `ct lint --rules` reads the same TSV and prints the frozen columns.
if "$ct" lint --rules >"$tmp/ct.out" 2>"$tmp/ct.err"; then
    ok "ct lint --rules exits 0"
else
    bad "ct lint --rules exits 0" "$(head -2 "$tmp/ct.err" | tr '\n' ' ')"
fi
awk -F'\t' '!/^#/ && NF { print $1 "\t" $2 "\t" $8 }' tools/gates/ct_lint_rules.tsv >"$tmp/want"
grep '^CT-STYLE-' "$tmp/ct.out" >"$tmp/got" || true
if cmp -s "$tmp/want" "$tmp/got"; then
    ok "ct lint --rules matches registry (9 rules, 3 columns)"
else
    bad "ct lint --rules matches registry" \
        "$(diff -u "$tmp/want" "$tmp/got" | head -5 | tr '\n' ' ')"
fi
if grep -qx 'lint: 9 rules (schema v1)' "$tmp/ct.out"; then
    ok "ct lint --rules summary line"
else
    bad "ct lint --rules summary line"
fi

# 3) --registry PATH reads a custom valid file; malformed rows are red.
printf 'CT-STYLE-001\terror\tlibc-direct\tlibc_ratchet\tt\tm\tf\tno\n' >"$tmp/one.tsv"
if "$ct" lint --rules --registry "$tmp/one.tsv" >"$tmp/one.out" 2>"$tmp/one.err" \
   && grep -qx 'lint: 1 rules (schema v1)' "$tmp/one.out"; then
    ok "--registry reads a custom registry"
else
    bad "--registry reads a custom registry" "$(head -2 "$tmp/one.err" | tr '\n' ' ')"
fi
printf 'CT-STYLE-001\terror\tlibc-direct\n' >"$tmp/bad.tsv"
"$ct" lint --rules --registry "$tmp/bad.tsv" >"$tmp/bad.out" 2>"$tmp/bad.err"
rc=$?
if [ "$rc" -eq 1 ]; then
    ok "malformed registry row exits 1"
else
    bad "malformed registry row exits 1" "rc=$rc"
fi
"$ct" lint --rules --registry "$tmp/no-such.tsv" >/dev/null 2>&1
rc=$?
if [ "$rc" -eq 2 ]; then
    ok "missing registry file exits 2"
else
    bad "missing registry file exits 2" "rc=$rc"
fi

# 4) CLI skeleton branches.
if "$ct" lint --help >"$tmp/help.out" 2>&1 && grep -q '^usage: ct lint' "$tmp/help.out"; then
    ok "ct lint --help"
else
    bad "ct lint --help"
fi
"$ct" lint >/dev/null 2>&1
rc=$?
if [ "$rc" -eq 2 ]; then ok "ct lint without args exits 2"; else bad "ct lint without args exits 2" "rc=$rc"; fi
"$ct" lint --bogus >/dev/null 2>&1
rc=$?
if [ "$rc" -eq 2 ]; then ok "ct lint unknown option exits 2"; else bad "ct lint unknown option exits 2" "rc=$rc"; fi

# 5) workspace-map extension: W6 owns pkg cli lint.
if grep -qE '^W6[[:space:]]+pkg cli lint$' docs/planning/workspace-map.tsv; then
    ok "workspace-map W6 includes lint"
else
    bad "workspace-map W6 includes lint"
fi

echo "sh231_lint_schema: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
