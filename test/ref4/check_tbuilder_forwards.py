#!/usr/bin/env python3
"""REF-4 R4-3: TBuilder static forwards follow the call graph.

The sample keeps a `static` forward declaration only when the function is
called before its definition (a forward reference or a mutual recursion).
It inspects `selfhost/ct-ast/tir/TBuilder.type.ct` and checks the four static
forwards it carries:

  tb_type_of   definition first; no call before it  -> the forward is redundant
  tb_expr      called from tb_expr_children before its definition -> keep
  tb_stmt      called from tb_expr_children before its definition -> keep
  tb_block     called from tb_stmt before its definition          -> keep

The test is source-level (there is no public behaviour to observe for a
removed forward); the compiler build and the generated-C equivalence are the
behavioural gates run after it.

Usage: python3 test/ref4/check_tbuilder_forwards.py [repo-root]
Exit:  0 the forward set is minimal, 1 otherwise.
"""

import os
import re
import sys

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else
                       os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SRC = os.path.join(ROOT, "selfhost", "ct-ast", "tir", "TBuilder.type.ct")
WANT = ["tb_type_of", "tb_expr", "tb_stmt", "tb_block"]
KEEP = {"tb_expr", "tb_stmt", "tb_block"}


def strip_comments_and_strings(text):
    out = []
    i = 0
    state = None
    while i < len(text):
        c = text[i]
        nxt = text[i + 1] if i + 1 < len(text) else ""
        if state is None:
            if c == "/" and nxt == "/":
                out.append("  ")
                i += 2
                state = "line"
                continue
            if c == "/" and nxt == "*":
                out.append("  ")
                i += 2
                state = "block"
                continue
            if c in "\"'":
                state = c
                out.append(" ")
                i += 1
                continue
            out.append(c)
            i += 1
        elif state == "line":
            out.append("\n" if c == "\n" else " ")
            if c == "\n":
                state = None
            i += 1
        elif state == "block":
            if c == "*" and nxt == "/":
                out.append("  ")
                i += 2
                state = None
            else:
                out.append("\n" if c == "\n" else " ")
                i += 1
        else:
            if c == "\\" and nxt:
                out.append("  ")
                i += 2
                continue
            if c == state:
                out.append(" ")
                i += 1
                state = None
            else:
                out.append("\n" if c == "\n" else " ")
                i += 1
    return "".join(out)


def main():
    if not os.path.isfile(SRC):
        print("FAIL tbuilder: missing %s" % SRC, file=sys.stderr)
        return 1
    text = open(SRC, encoding="utf-8").read()
    clean = strip_comments_and_strings(text)
    lines = clean.split("\n")
    raw = text.split("\n")

    def line_of(off):
        return clean.count("\n", 0, off) + 1

    # Top-level static forward declarations: `static ... name(...);`
    fwd = {}
    for idx, line in enumerate(lines, 1):
        s = line.strip()
        if not s.startswith("static ") or not s.endswith(");"):
            continue
        m = re.match(r"static\s+.*?\b([A-Za-z_][A-Za-z_0-9]*)\s*\(", s)
        if m:
            fwd[m.group(1)] = idx

    # A definition is a line whose stripped text starts with `static` and has
    # no trailing `;`, and the next non-blank line is `{` (the file's style).
    defs = {}
    for idx, line in enumerate(lines):
        s = line.strip()
        if not s.startswith("static ") or s.endswith(";") or "(" not in s:
            continue
        m = re.match(r"static\s+.*?\b([A-Za-z_][A-Za-z_0-9]*)\s*\(", s)
        if not m:
            continue
        j = idx + 1
        while j < len(lines) and not lines[j].strip():
            j += 1
        if j < len(lines) and lines[j].strip() == "{":
            defs[m.group(1)] = idx + 1

    fail = 0
    for name in WANT:
        d = defs.get(name)
        if d is None:
            print("FAIL tbuilder: no definition for %s" % name, file=sys.stderr)
            fail += 1
            continue
        has_fwd = name in fwd
        # First call outside the forward line and outside the definition body.
        first_call = None
        for idx, line in enumerate(lines, 1):
            if idx == fwd.get(name) or idx == d:
                continue
            if re.search(r"\b" + re.escape(name) + r"\s*\(", line):
                first_call = idx
                break
        needs_fwd = first_call is not None and first_call < d
        if name in KEEP:
            if not has_fwd:
                print("FAIL tbuilder: %s is called at line %d before its definition at %d, but its forward is gone"
                      % (name, first_call or -1, d), file=sys.stderr)
                fail += 1
            else:
                print("ok   tbuilder: %s keeps its forward (first call %d < definition %d)"
                      % (name, first_call or -1, d))
        else:
            if has_fwd and not needs_fwd:
                print("FAIL tbuilder: %s declares a redundant forward at line %d (definition %d, first call %d)"
                      % (name, fwd[name], d, first_call or -1), file=sys.stderr)
                fail += 1
            elif has_fwd:
                print("ok   tbuilder: %s forward is needed (first call %d < definition %d)"
                      % (name, first_call or -1, d))
            else:
                print("ok   tbuilder: %s has no forward and no earlier call" % name)

    if fail:
        print("tbuilder: FAIL (%d)" % fail, file=sys.stderr)
        return 1
    print("tbuilder: OK (4 static forwards follow the call graph)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
