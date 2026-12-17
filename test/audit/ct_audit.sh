#!/bin/sh
# S0 regression: tools/ct_audit.py against real units.
#
#   - Field.type.ct: 7 fields (the pointer fields included), all private,
#     F-44 linked via the PH-73 tag in its comments;
#   - Parser.h.ct: produces a document with structs and functions;
#   - a unit that does not exist: rc=1 and EMPTY stdout (no half document).
#
# Usage: sh test/audit/ct_audit.sh <ct-ast>
set -u
root=$(cd -- "$(dirname -- "$0")/../.." && pwd)
ct="${1:-}"
[ -x "$ct" ] || { echo "usage: ct_audit.sh <ct-ast>" >&2; exit 1; }
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $1"; }
bad() { fail=$((fail+1)); echo "FAIL ct_audit: $1" >&2; }

out=$("$root"/tools/ct_audit.py --unit selfhost/ct-ast/symbols/Field.type.ct --ct "$ct" 2>/dev/null)
if printf '%s' "$out" | python3 -c '
import json,sys
d=json.load(sys.stdin)
s=d["structs"][0]
assert s["struct"]=="Field", s["struct"]
assert len(s["fields"])==7, len(s["fields"])
assert all(not f["public"] for f in s["fields"])
fids=[f["fid"] for f in d.get("features",[])]
assert "F-44" in fids, fids
'; then ok "Field.type.ct: 7 fields, private, F-44 linked"; else bad "Field.type.ct audit"; fi

if "$root"/tools/ct_audit.py --unit selfhost/ct-ast/grammar/Parser.h.ct --ct "$ct" 2>/dev/null \
   | python3 -c '
import json,sys
d=json.load(sys.stdin)
assert len(d["structs"])>0 and len(d["functions"])>0
'; then ok "Parser.h.ct: a document with structs and functions"; else bad "Parser.h.ct audit"; fi

if "$root"/tools/ct_audit.py --unit selfhost/ct-ast/does-not-exist.ct --ct "$ct" >/tmp/ctaudit.bad 2>/dev/null; then
    bad "a missing unit was accepted"
elif [ -s /tmp/ctaudit.bad ]; then
    bad "a missing unit produced bytes on stdout"
else
    ok "a missing unit: rc=1, empty stdout"
fi
rm -f /tmp/ctaudit.bad

echo "ct_audit: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
