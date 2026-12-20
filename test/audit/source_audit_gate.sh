#!/bin/sh
# S5: g1-source-audit wrapper negatives (D-071/D-074, G8 gate negative).
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
gate="$root/tools/gates/source_audit_gate.py"
tool="$root/tools/gates/source_audit.py"
work=$(mktemp -d "${TMPDIR:-/tmp}/sourceauditgate.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL source_audit_gate: $1" >&2; }

cat >"$work/facts.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"selfhost/ct-ast/demo.h.ct",
 "types":[],"globals":[],
 "functions":[{"name":"f","file":"selfhost/ct-ast/demo.h.ct","line":3,
   "annotations":["ct-free: pure -- fixture"],
   "body_span":{"start_line":3,"end_line":6}}],
 "nodes":[]}]}
JSON
printf 'selfhost/ct-ast/demo.h.ct\tH7\t0\n' >"$work/base.tsv"
if python3 "$gate" --facts "$work/facts.json" --baseline "$work/base.tsv" >"$work/h.out" 2>"$work/h.err"; then
    bad "H over baseline accepted"
elif grep -q '1 H finding(s), 1 over baseline' "$work/h.out" && grep -q 'demo.h.ct/H7' "$work/h.err"; then
    ok "H over baseline is red"
else
    bad "H over baseline output: $(cat "$work/h.out" "$work/h.err")"
fi

if python3 "$gate" --ct "$work/no-such-compiler" --baseline "$work/base.tsv" >"$work/c.out" 2>"$work/c.err"; then
    bad "missing compiler accepted"
elif grep -q 'compiler not executable' "$work/c.err"; then
    ok "missing compiler is explicit rc=2"
else
    bad "missing compiler output: $(cat "$work/c.err")"
fi

if python3 "$gate" --facts "$work/no-such-facts.json" --baseline "$work/base.tsv" >"$work/f.out" 2>"$work/f.err"; then
    bad "missing facts accepted"
else
    ok "missing facts is rejected"
fi

cp "$work/base.tsv" "$work/base.before"
if python3 "$tool" --facts "$work/facts.json" --baseline "$work/base.tsv" --write-baseline >"$work/w.out" 2>"$work/w.err"; then
    bad "baseline raise accepted"
elif grep -q 'refusing baseline raise' "$work/w.err" && cmp -s "$work/base.tsv" "$work/base.before"; then
    ok "baseline raise refused, file unchanged"
else
    bad "baseline raise output: $(cat "$work/w.out" "$work/w.err")"
fi

echo "source_audit_gate: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
