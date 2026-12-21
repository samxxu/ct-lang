#!/bin/sh
# S2: source_audit.py H2/H3/H4/H5/H7 over synthetic ct-audit/v1 facts.
# The selftest covers one positive + negative fixture per H rule; this script
# also checks the CLI finding/exit and diff-only filtering.
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tool="$root/tools/gates/source_audit.py"
work=$(mktemp -d "${TMPDIR:-/tmp}/sourceaudit.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT HUP INT TERM
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL source_audit: $1" >&2; }

if python3 "$tool" --selftest >"$work/self.log" 2>&1; then ok "selftest H2/H3/H4/H5/H7"; else bad "selftest: $(tail -2 "$work/self.log")"; fi

cat >"$work/facts.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"selfhost/ct-ast/demo.h.ct",
 "types":[{"kind":"struct","name":"Empty","line":1,"fields":[{"name":"unused"}],"methods":[]}],
 "globals":[{"name":"g_bad","line":2,"mutable":true}],
 "functions":[{"name":"f","file":"selfhost/ct-ast/demo.h.ct","line":3,
   "annotations":["ct-free: pure -- fixture"],
   "body_span":{"start_line":3,"end_line":10}}],
 "nodes":[{"kind":"call","file":"selfhost/ct-ast/demo.h.ct","line":4,"fields":{"callee":"malloc"}},
           {"kind":"call","file":"selfhost/ct-ast/demo.h.ct","line":5,"fields":{"callee":"free"}},
           {"kind":"goto","file":"selfhost/ct-ast/demo.h.ct","line":6}]}]}
JSON
if python3 "$tool" --facts "$work/facts.json" >"$work/out" 2>"$work/err"; then
    bad "H fixtures were accepted"
elif grep -q 'H2\|H3\|H4\|H5\|H7' "$work/err"; then
    ok "H2/H3/H4/H5/H7 findings"
else
    bad "findings missing: $(cat "$work/err")"
fi

cat >"$work/clean.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"selfhost/ct-ast/demo.h.ct",
 "types":[{"kind":"struct","name":"Ok","line":1,"fields":[{"name":"x"}],"methods":[]}],
 "globals":[],
 "functions":[{"name":"f","file":"selfhost/ct-ast/demo.h.ct","line":3,
   "annotations":["ct-free: state_machine -- parser"],
   "body_span":{"start_line":3,"end_line":10}}],
 "nodes":[{"kind":"goto","file":"selfhost/ct-ast/demo.h.ct","line":6}]}]}
JSON
if python3 "$tool" --facts "$work/clean.json" >"$work/clean.out" 2>"$work/clean.err"; then
    ok "clean fixture"
else
    bad "clean fixture: $(cat "$work/clean.err")"
fi

if python3 "$tool" --facts "$work/facts.json" --diff HEAD >"$work/diff.out" 2>"$work/diff.err"; then
    ok "diff filters unchanged fixture paths"
else
    bad "diff fixture: $(cat "$work/diff.err")"
fi

if python3 "$tool" --facts "$work/clean.json" --report >"$work/report.out" 2>"$work/report.err" \
   && grep -q '^fid.feature.count.units$' "$work/report.out"; then
    ok "feature_usage report table"
else
    bad "feature_usage report: $(cat "$work/report.err")"
fi

if python3 "$tool" --facts "$work/no-such.json" >"$work/missing.out" 2>"$work/missing.err"; then
    bad "missing facts were accepted"
else
    ok "missing facts rejected"
fi

# W2/W4 positive: void* + fnptr, char* + len in the same type/function.
cat >"$work/w24.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"x.ct","types":[
 {"kind":"struct","name":"Bad","line":3,"fields":[
   {"name":"env","type":"void *"},{"name":"cb","type":"int (*)(void *)"},
   {"name":"buf","type":"char *"},{"name":"len","type":"int"}],"methods":[]}],
 "globals":[],"functions":[
  {"name":"f2","file":"x.ct","line":9,"params":[
   {"name":"p","type":"void *"},{"name":"cb","type":"int (*)(void *)"}],
   "annotations":[],"body_span":{"start_line":9,"end_line":9}},
  {"name":"f4","file":"x.ct","line":12,"params":[
   {"name":"s","type":"const char *"},{"name":"n","type":"int"}],
   "annotations":[],"body_span":{"start_line":12,"end_line":12}}],
 "nodes":[]}]}
JSON
if python3 "$tool" --facts "$work/w24.json" --warn >"$work/w24.out" 2>"$work/w24.err" \
   && grep -q 'W2/Bad' "$work/w24.err" && grep -q 'W2/f2' "$work/w24.err" \
   && grep -q 'W4/Bad' "$work/w24.err" && grep -q 'W4/f4' "$work/w24.err"; then
    ok "W2/W4 warnings"
else
    bad "W2/W4 warnings: $(cat "$work/w24.err")"
fi

# W2/W4 negative: a lone void* or char* with no pair stays silent.
cat >"$work/w24clean.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"x.ct","types":[
 {"kind":"struct","name":"Ok","line":3,"fields":[
   {"name":"env","type":"void *"},{"name":"buf","type":"char *"}],"methods":[]}],
 "globals":[],"functions":[
  {"name":"f","file":"x.ct","line":9,"params":[{"name":"s","type":"const char *"}],
   "annotations":[],"body_span":{"start_line":9,"end_line":9}}],
 "nodes":[]}]}
JSON
if python3 "$tool" --facts "$work/w24clean.json" --warn >"$work/w24clean.out" 2>"$work/w24clean.err"; then
    ok "W2/W4 negative: lone void*/char* silent"
else
    bad "W2/W4 negative: $(cat "$work/w24clean.err")"
fi

# W1/W3/W5/W6 positive/negative synthetic facts.
cat >"$work/w1356.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"x.ct","types":[],"globals":[],
 "functions":[{"name":"f","file":"x.ct","line":3,"return_type":"int","params":[],
   "annotations":[],"body_span":{"start_line":3,"end_line":20}}],
 "nodes":[
  {"kind":"switch","file":"x.ct","line":4,"span":{"line":4,"end_line":4},"fields":{"discriminant":"x.tag"}},
  {"kind":"if","file":"x.ct","line":5,"span":{"line":5,"end_line":5},"fields":{"condition":"p && p->x"}},
  {"kind":"if","file":"x.ct","line":6,"span":{"line":6,"end_line":6},"fields":{"condition":"y"}},
  {"kind":"return","file":"x.ct","line":7},
  {"kind":"return","file":"x.ct","line":8},
  {"kind":"for","file":"x.ct","line":9,"span":{"line":9,"end_line":12},"fields":{"header":"i = 0; i < n; i++"}},
  {"kind":"subscript","file":"x.ct","line":10}
 ]}]}
JSON
if python3 "$tool" --facts "$work/w1356.json" --warn >"$work/w1356.out" 2>"$work/w1356.err" \
   && grep -q 'W1/' "$work/w1356.err" && grep -q 'W3/' "$work/w1356.err" \
   && grep -q 'W5/' "$work/w1356.err" && grep -q 'W6/' "$work/w1356.err"; then
    ok "W1/W3/W5/W6 warnings"
else
    bad "W1/W3/W5/W6 warnings: $(cat "$work/w1356.err")"
fi

cat >"$work/w1356clean.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"x.ct","types":[],"globals":[],
 "functions":[{"name":"f","file":"x.ct","line":3,"return_type":"void","params":[],
   "annotations":[],"body_span":{"start_line":3,"end_line":20}}],
 "nodes":[
  {"kind":"switch","file":"x.ct","line":4,"span":{"line":4,"end_line":4},"fields":{"discriminant":"plain"}},
  {"kind":"if","file":"x.ct","line":5,"span":{"line":5,"end_line":5},"fields":{"condition":"ok"}},
  {"kind":"return","file":"x.ct","line":7},
  {"kind":"for","file":"x.ct","line":9,"span":{"line":9,"end_line":12}},
  {"kind":"subscript","file":"x.ct","line":20}
 ]}]}
JSON
if python3 "$tool" --facts "$work/w1356clean.json" --warn >"$work/w1356clean.out" 2>"$work/w1356clean.err"; then
    ok "W1/W3/W5/W6 negative: clean patterns silent"
else
    bad "W1/W3/W5/W6 negative: $(cat "$work/w1356clean.err")"
fi

# H4 negative: same function, different variables (row_set pattern) must be silent.
cat >"$work/h4diff.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"test/audit/source_audit/h4_fixture.h.ct",
 "types":[],"globals":[],
 "functions":[{"name":"negative","file":"test/audit/source_audit/h4_fixture.h.ct","line":7,
   "locals":[{"name":"p"}],"annotations":[],
   "body_span":{"start_line":6,"end_line":10}}],
 "nodes":[{"kind":"call","file":"test/audit/source_audit/h4_fixture.h.ct","line":7,"fields":{"callee":"malloc"}},
          {"kind":"call","file":"test/audit/source_audit/h4_fixture.h.ct","line":9,"fields":{"callee":"free"}}]}]}
JSON
if python3 "$tool" --facts "$work/h4diff.json" >"$work/h4diff.out" 2>"$work/h4diff.err"; then
    ok "H4 negative: alloc p + free other variable is silent"
else
    bad "H4 false positive: $(cat "$work/h4diff.err")"
fi

# H4 exception category ffi must be silent.
cat >"$work/h4ffi.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"test/audit/source_audit/h4_fixture.h.ct",
 "types":[],"globals":[],
 "functions":[{"name":"positive","file":"test/audit/source_audit/h4_fixture.h.ct","line":2,
   "locals":[{"name":"p"}],"annotations":["ct-free: ffi -- shim"],
   "body_span":{"start_line":2,"end_line":5}}],
 "nodes":[{"kind":"call","file":"test/audit/source_audit/h4_fixture.h.ct","line":3,"fields":{"callee":"malloc"}},
          {"kind":"call","file":"test/audit/source_audit/h4_fixture.h.ct","line":4,"fields":{"callee":"free"}}]}]}
JSON
if python3 "$tool" --facts "$work/h4ffi.json" >"$work/h4ffi.out" 2>"$work/h4ffi.err"; then
    ok "H4 negative: ffi exception is silent"
else
    bad "H4 exception: $(cat "$work/h4ffi.err")"
fi

# H2 opaque and H3 allow annotations are silent.
cat >"$work/allow.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"test/audit/source_audit/allow_fixture.h.ct",
 "types":[{"kind":"struct","name":"Opaque","line":2,"fields":[{"name":"unused"}],"methods":[]}],
 "globals":[{"name":"g_ok","line":4,"mutable":true}],
 "functions":[],"nodes":[]}]}
JSON
if python3 "$tool" --facts "$work/allow.json" >"$work/allow.out" 2>"$work/allow.err"; then
    ok "H2/H3 negative: opaque/allow annotations are silent"
else
    bad "H2/H3 exception: $(cat "$work/allow.err")"
fi

# H5 category parsing: 'state_machine' in the reason must not exempt a pure label.
cat >"$work/h5cat.json" <<'JSON'
{"schema":"ct-audit/v1","units":[{"path":"test/audit/source_audit/h4_fixture.h.ct",
 "types":[],"globals":[],
 "functions":[{"name":"pure_fn","file":"test/audit/source_audit/h4_fixture.h.ct","line":2,
   "annotations":["ct-free: pure -- mentions state_machine in reason"],
   "body_span":{"start_line":2,"end_line":5}}],
 "nodes":[{"kind":"goto","file":"test/audit/source_audit/h4_fixture.h.ct","line":5}]}]}
JSON
if python3 "$tool" --facts "$work/h5cat.json" >"$work/h5cat.out" 2>"$work/h5cat.err"; then
    bad "H5 reason-only category was accepted"
else
    grep -q 'H5/' "$work/h5cat.err" && ok "H5 negative: reason text does not exempt" || bad "H5 category parse"
fi

# battle lang65-audit-diff: the diff view must not report a goto that merely
# sits on a rewritten line. A real new goto in changed code stays red.
# battle lang65-audit-diff: a `goto` that already exists at the diff base must
# not become "new" just because its line was rewritten. The finding below points
# at a real `goto fail;` in the tree; the unit is synthetic on purpose.
real=selfhost/ct-ast/grammar/ExprSubscript.type.ct
line=$(grep -n 'goto fail;' "$real" | head -n 1 | cut -d: -f1)
fn=$(awk -v L="$line" 'NR<=L && /^[A-Za-z_].*\(/ {name=$0} END {print name}' "$real" | sed 's/[ (),].*//')
printf '{"schema":"ct-audit/v1","units":[{"path":"%s","types":[],"globals":[],' \
       '"functions":[{"name":"%s","file":"%s","line":1,"annotations":[],' \
       '"body_span":{"start_line":1,"end_line":9999}}],' \
       '"nodes":[{"kind":"goto","file":"%s","line":%s}]}]}' \
       "$real" "$fn" "$real" "$real" "$line" >"$work/h5diff.json"
if python3 "$tool" --facts "$work/h5diff.json" --diff HEAD >"$work/h5diff.out" 2>"$work/h5diff.err"; then
    ok "H5 diff: an existing goto on a rewritten line is not new"
elif grep -q 'H5/' "$work/h5diff.err"; then
    bad "H5 diff: rewritten line reported as a new goto" "$(head -n 1 "$work/h5diff.err")"
else
    ok "H5 diff: an existing goto on a rewritten line is not new"
fi

echo "source_audit: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
