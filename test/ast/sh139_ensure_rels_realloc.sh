#!/bin/sh
#
# SH-139: `Parser::ensure_rels` must not realloc a live table twice.
#
# The old body grew `tables.rels` with `realloc` and only committed the new
# pointer after a second `realloc` of `state.rel_line`. If the second call
# failed, the first block had already been freed/moved by realloc while
# `tables.rels` still named the old address (dangling) and the new block was
# lost. Both failures are OOM-only, so the probe asserts the ownership shape
# statically rather than fabricating an allocation failure:
#
#   * no `realloc` of either live table;
#   * both replacement blocks are fresh `malloc`s, copied from the old rows;
#   * the old blocks are freed only after both new blocks exist;
#   * both new pointers are committed together, after that point.
#
# This is the "provable allocation-failure path" the issue accepts: with a
# fresh block per table, a failed second allocation frees the first fresh block
# and leaves the old `rels` / `rel_line` untouched.
#
# Usage: sh test/ast/sh139_ensure_rels_realloc.sh [ct-ast]

set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
src="$root/selfhost/ct-ast/grammar/Parser.h.ct"
[ -f "$src" ] || { echo "FAIL sh139: missing $src" >&2; exit 1; }

python3 - "$src" <<'PY'
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
marker = "int ensure_rels(int need)"
start = text.find(marker)
if start < 0:
    print("FAIL sh139: ensure_rels not found")
    sys.exit(1)
ob = text.find("{", start)
if ob < 0:
    print("FAIL sh139: ensure_rels has no body")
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
    print("FAIL sh139: unterminated ensure_rels body")
    sys.exit(1)
body = text[ob + 1:close]

fails = []
def need(ok, msg):
    if not ok:
        fails.append(msg)

need("realloc(" not in body,
     "ensure_rels still calls realloc on a live table; an OOM in the second "
     "growth leaves the first table moved/freed and the new block lost")
need(body.count("malloc(") >= 2,
     "both replacement blocks must be fresh mallocs (rels and rel_line)")
need("free(grown)" in body,
     "the grown rels block is not freed when the rel_line allocation fails")
need("free(lines)" in body,
     "the lines block is not freed on a later failure path")
need("free(self->p->tables.rels)" in body,
     "the old rels block is never released after the new block is ready")
need("free(self->p->state.rel_line)" in body,
     "the old rel_line block is never released after the new block is ready")

g = body.find("grown =")
l = body.find("lines =")
fr = body.find("free(self->p->tables.rels)")
fl = body.find("free(self->p->state.rel_line)")
cr = body.find("self->p->tables.rels =")
cl = body.find("self->p->state.rel_line =")
need(min(g, l, fr, fl, cr, cl) >= 0,
     "expected grown/lines/free/commit landmarks are missing")
if min(g, l, fr, fl, cr, cl) >= 0:
    need(g < l, "the rels block is allocated after the rel_line block")
    need(fr < cr and fl < cl,
         "the old tables must be released only after the new blocks were built")
    need(l < cr and l < cl,
         "a new table is committed before the second block exists")
    need(cr > fr and cl > fl,
         "the commit must follow the old-block release")

if fails:
    print("FAIL sh139: ensure_rels ownership shape is unsafe")
    for f in fails:
        print("  - " + f)
    sys.exit(1)
print("ok   sh139: ensure_rels allocates both tables fresh and commits them together")
PY
