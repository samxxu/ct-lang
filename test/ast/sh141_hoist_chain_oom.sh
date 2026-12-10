#!/bin/sh
#
# SH-141: `hoist_scan` must release its `chain` when `ct_internf` fails.
#
# `chain` is the method-call chain the hoister materialises into temporaries.
# It is freed on the `ensure_hoist_capacity` failure and on the final success
# path, but the `ct_internf("_ct_tmp%d")` OOM branch returned
# `self->fail("out of memory")` with `chain` still allocated. The failure is
# OOM-only, so the probe checks the ownership shape statically: the null check
# after `ct_internf` must free `chain` before returning.
#
# Usage: sh test/ast/sh141_hoist_chain_oom.sh [ct-ast]

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
src="${SH141_SRC:-$root/selfhost/ct-ast/emit/EmitWriters.h.ct}"
[ -f "$src" ] || { echo "FAIL sh141: missing $src" >&2; exit 1; }

python3 - "$src" <<'PY'
import re
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
m = re.search(r"int hoist_scan_seen\([^;]*\)\s*\{", text)
if not m:
    m = re.search(r"int hoist_scan\([^;]*\)\s*\{", text)
if not m:
    print("FAIL sh141: hoist_scan definition not found")
    sys.exit(1)
start = m.start()
ob = text.find("{", start)
if ob < 0:
    print("FAIL sh141: hoist_scan has no body")
    sys.exit(1)

# Brace matching that ignores //, /* */, "..." and '...'.
i, depth, close = ob, 0, -1
while i < len(text):
    c = text[i]
    if text.startswith("//", i):
        j = text.find("\n", i)
        i = len(text) if j < 0 else j + 1
        continue
    if text.startswith("/*", i):
        j = text.find("*/", i + 2)
        i = len(text) if j < 0 else j + 2
        continue
    if c == '"' or c == "'":
        q = c
        i += 1
        while i < len(text):
            if text[i] == "\\":
                i += 2
                continue
            if text[i] == q:
                i += 1
                break
            i += 1
        continue
    if c == "{":
        depth += 1
    elif c == "}":
        depth -= 1
        if depth == 0:
            close = i
            break
    i += 1
if close < 0:
    print("FAIL sh141: unterminated hoist_scan body")
    sys.exit(1)
body = text[ob + 1:close]

fails = []
pos = body.find('ct_internf("_ct_tmp%d"')
if pos < 0:
    fails.append("ct_internf allocation not found in hoist_scan")
else:
    seg = body[pos:pos + 800]
    m = re.search(r"if \(!\([^\n]*\)\.text3\)\s*\{([^}]*)\}", seg)
    if not m:
        fails.append("the ct_internf null check is not a block; no cleanup is possible before the return")
    elif "free(chain)" not in m.group(1):
        fails.append("the ct_internf OOM branch returns without free(chain)")

# The two existing owners of `chain` must stay: capacity growth and success.
if body.count("free(chain)") < 3:
    fails.append("expected free(chain) on the internf failure, capacity failure and success paths")

if fails:
    print("FAIL sh141: hoist_scan leaks chain when ct_internf fails")
    for f in fails:
        print("  - " + f)
    sys.exit(1)
print("ok   sh141: hoist_scan frees chain on the ct_internf failure path")
PY
