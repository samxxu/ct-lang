#!/usr/bin/env python3
"""free_ladder_template_check.py - SH-209 DG-11 focused cleanup check.

`Expr::template_expand` in `selfhost/ct-ast/grammar/Expr.h.ct` takes the flat
template spelling (`flat`, allocated by `tmpl_flat_text`) and used to spell
`free(flat);` at each error exit plus the final release -- 5 copies in the base
tree, with no direct malloc/calloc/realloc in the function.  This slice routes
every site through the canonical owning-text cleanup helper:

    source::TextNs::release(&flat, &flatcap);

The helper already owns the one `free` (and clears both the pointer and cap),
so no second cleanup method or wrapper is introduced.  The function keeps its
existing success/error flow and its seg/name/path releases; no goto is added
(source-audit H5), and the source spelling introduces no new `char *`
declaration.

This checker is deliberately narrow and verifies source shape only:

  * `template_expand` contains no direct `free(...)`;
  * it has at least the 5 `source::TextNs::release(&flat, &flatcap);` sites
    (one per former free site).

It does NOT re-check the shared `TextNs::release` body (a general helper used
by many units) and does not prove runtime memory safety; the behaviour fixtures
and normal compiler gates cover those.

Usage:
    python3 tools/free_ladder_template_check.py --check [--root R]
    python3 tools/free_ladder_template_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys

TARGET = os.path.join("selfhost", "ct-ast", "grammar", "Expr.h.ct")
FUNCTION = "template_expand"
RESOURCE = "flat"
EXPECTED_HELPER_CALLS = 5

ANY_FREE_RE = re.compile(r"\bfree\s*\(")
HELPER_CALL_RE = re.compile(
    r"\bsource::TextNs::release\s*\(\s*&\s*flat\s*,\s*&\s*flatcap\s*\)\s*;")


def strip_comments(text):
    """Remove block and line comments (string literals are left alone)."""
    out = []
    i = 0
    n = len(text)
    state = None
    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state == "line":
            if ch == "\n":
                state = None
                out.append(ch)
            i += 1
            continue
        if state == "block":
            if ch == "*" and nxt == "/":
                state = None
                i += 2
                continue
            if ch == "\n":
                out.append(ch)
            i += 1
            continue
        if state == "string":
            out.append(ch)
            if ch == "\\" and nxt:
                out.append(nxt)
                i += 2
                continue
            if ch == '"':
                state = None
            i += 1
            continue
        if state == "char":
            out.append(ch)
            if ch == "\\" and nxt:
                out.append(nxt)
                i += 2
                continue
            if ch == "'":
                state = None
            i += 1
            continue
        if ch == "/" and nxt == "/":
            state = "line"
            i += 2
            continue
        if ch == "/" and nxt == "*":
            state = "block"
            i += 2
            continue
        if ch == '"':
            state = "string"
        elif ch == "'":
            state = "char"
        out.append(ch)
        i += 1
    return "".join(out)


def extract_function(text, name):
    """Return the whole `int <name>(...)` definition, braces included."""
    sig = re.compile(r"\bint\s+%s\s*\(" % re.escape(name))
    n = len(text)
    for m in sig.finditer(text):
        brace = text.find("{", m.end())
        semi = text.find(";", m.end())
        if brace < 0 or (semi >= 0 and semi < brace):
            continue
        depth = 0
        i = brace
        state = None
        while i < n:
            ch = text[i]
            nxt = text[i + 1] if i + 1 < n else ""
            if state == "line":
                if ch == "\n":
                    state = None
            elif state == "block":
                if ch == "*" and nxt == "/":
                    state = None
                    i += 1
            elif state == "string":
                if ch == "\\":
                    i += 1
                elif ch == '"':
                    state = None
            elif state == "char":
                if ch == "\\":
                    i += 1
                elif ch == "'":
                    state = None
            else:
                if ch == "/" and nxt == "/":
                    state = "line"
                    i += 1
                elif ch == "/" and nxt == "*":
                    state = "block"
                    i += 1
                elif ch == '"':
                    state = "string"
                elif ch == "'":
                    state = "char"
                elif ch == "{":
                    depth += 1
                elif ch == "}":
                    depth -= 1
                    if depth == 0:
                        return text[m.start():i + 1]
            i += 1
    return None


def check_source(text):
    errors = []
    body = extract_function(text, FUNCTION)
    if body is None:
        return ["%s: no `int %s(...)` definition found" % (TARGET, FUNCTION)]
    body = strip_comments(body)

    frees = list(ANY_FREE_RE.finditer(body))
    if frees:
        errors.append(
            "%s: %d direct `free(...)` call(s); route the owning text through "
            "`source::TextNs::release(&%s, &flatcap)`"
            % (TARGET, len(frees), RESOURCE))
    calls = list(HELPER_CALL_RE.finditer(body))
    if len(calls) < EXPECTED_HELPER_CALLS:
        errors.append(
            "%s: %d `source::TextNs::release(&%s, &flatcap)` call(s); expected at "
            "least %d (one per former free site)"
            % (TARGET, len(calls), RESOURCE, EXPECTED_HELPER_CALLS))
    return errors


def check(root):
    path = os.path.join(root, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        return check_source(fh.read())


def fixture_source(kind):
    lines = [
        "int template_expand(void)",
        "{",
        "    char *flat = 0;",
        "    int flatcap = 0;",
    ]
    calls = EXPECTED_HELPER_CALLS - 1 if kind == "dropped_call" else EXPECTED_HELPER_CALLS
    if kind == "ladder":
        for _ in range(EXPECTED_HELPER_CALLS):
            lines.append("    free(flat);")
    else:
        for _ in range(calls):
            lines.append("    source::TextNs::release(&flat, &flatcap);")
        if kind == "direct_free":
            lines.append("    free(flat);")
    lines += [
        "    return 0;",
        "}",
        "",
    ]
    return "\n".join(lines)


def selftest():
    cases = [
        ("clean canonical release helper", "clean", True),
        ("repeated free ladder", "ladder", False),
        ("direct free after cleanup", "direct_free", False),
        ("one release call dropped", "dropped_call", False),
    ]
    fails = []
    for name, kind, want_green in cases:
        errors = check_source(fixture_source(kind))
        if want_green and errors:
            fails.append("%s: expected green, got %s" % (name, errors[0]))
        elif not want_green and not errors:
            fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("free_ladder_template: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("free_ladder_template: selftest ok (canonical helper, ladder, "
          "direct free, dropped call)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors = check(args.root)
    if errors:
        for e in errors:
            print("free_ladder_template: FAIL: " + e, file=sys.stderr)
        return 1
    print("free_ladder_template: OK (template_expand has no direct "
          "free(); %d source::TextNs::release(&%s, &flatcap) calls)"
          % (EXPECTED_HELPER_CALLS, RESOURCE))
    return 0


if __name__ == "__main__":
    sys.exit(main())
