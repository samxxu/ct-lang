#!/usr/bin/env python3
"""free_ladder_text_check.py - SH-209 DG-11 focused cleanup check.

`AmalgamWriter::merge_source_to` in
`selfhost/ct-ast/build/AmalgamWriter.h.ct` allocates one per-item C text
(`text`, through `AmalgamWriterScanNs::item_copy`) and used to spell
`free(text);` at every continue / goto-done exit -- 20 copies in the base
tree, with no direct malloc/calloc/realloc in the function.  This slice routes
every one of those sites through one helper:

    pub static int item_done(char *text, int rc)
    {
        free(text);
        return rc;
    }

and callers keep the surrounding `goto done` / `continue` flow:

    rc = AmalgamWriterScanNs::item_done(text, rc);
    goto done;                     /* or continue / fall through */

The helper is a local static method on the existing `AmalgamWriterScanNs`
namespace, not a new free function, and adds no goto (source-audit H5).  A
cleanup `goto`/label is not the shape here because the function already owns
the `src.dispose()` outer cleanup.

This checker is deliberately narrow and verifies source shape only:

  * `merge_source_to` contains no direct `free(text)`;
  * it still has at least the 20 `item_done(text, ...)` call sites (one per
    former free site);
  * the helper has exactly one `free(text)` and one `return rc;`, with the
    free before the return.

It does NOT prove runtime memory safety or that every diagnostic is unchanged.
The behaviour fixtures and the normal compiler gates cover those.

Usage:
    python3 tools/free_ladder_text_check.py --check [--root R]
    python3 tools/free_ladder_text_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys
import tempfile

TARGET = os.path.join("selfhost", "ct-ast", "build", "AmalgamWriter.h.ct")
FUNCTION = "merge_source_to"
HELPER = "item_done"
RESOURCE = "text"
EXPECTED_HELPER_CALLS = 20

FREE_RE = re.compile(r"\bfree\s*\(\s*%s\s*\)\s*;" % re.escape(RESOURCE))
HELPER_CALL_RE = re.compile(
    r"\bAmalgamWriterScanNs::%s\s*\(\s*%s\s*,"
    % (re.escape(HELPER), RESOURCE))
RETURN_RE = re.compile(r"\breturn\b[^;]*;")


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
    helper = extract_function(text, HELPER)
    if helper is None:
        errors.append(
            "%s: no `int %s(...)` cleanup helper found" % (TARGET, HELPER))
    body = strip_comments(body)

    frees = list(FREE_RE.finditer(body))
    if frees:
        errors.append(
            "%s: %d direct `free(%s)` call(s); route every site through "
            "`%s`" % (TARGET, len(frees), RESOURCE, HELPER))
    calls = list(HELPER_CALL_RE.finditer(body))
    if len(calls) < EXPECTED_HELPER_CALLS:
        errors.append(
            "%s: %d `AmalgamWriterScanNs::%s(%s, ...)` call(s); expected at "
            "least %d (one per former free site)"
            % (TARGET, len(calls), HELPER, RESOURCE, EXPECTED_HELPER_CALLS))

    if helper is not None:
        helper = strip_comments(helper)
        h_frees = list(FREE_RE.finditer(helper))
        h_returns = list(RETURN_RE.finditer(helper))
        if len(h_frees) != 1:
            errors.append(
                "%s: cleanup helper `%s` has %d `free(%s)` call(s); expected "
                "exactly one" % (TARGET, HELPER, len(h_frees), RESOURCE))
        if len(h_returns) != 1:
            errors.append(
                "%s: cleanup helper `%s` has %d `return` statement(s); "
                "expected exactly one" % (TARGET, HELPER, len(h_returns)))
        elif not re.fullmatch(r"\s*return\s+rc\s*;\s*", h_returns[0].group(0)):
            errors.append(
                "%s: cleanup helper `%s` returns `%s`, expected `return rc;`"
                % (TARGET, HELPER, h_returns[0].group(0).strip()))
        if len(h_frees) == 1 and len(h_returns) == 1 \
                and h_frees[0].start() > h_returns[0].start():
            errors.append(
                "%s: cleanup helper `%s` frees after its return"
                % (TARGET, HELPER))
    return errors


def check(root):
    path = os.path.join(root, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        return check_source(fh.read())


def fixture_source(kind):
    helper = [
        "int item_done(char *text, int rc)",
        "{",
        "    free(text);",
        "    return rc;",
        "}",
        "",
    ]
    if kind == "missing_helper":
        helper = []
    elif kind == "helper_no_free":
        helper = [
            "int item_done(char *text, int rc)",
            "{",
            "    return rc;",
            "}",
            "",
        ]
    elif kind == "helper_two_frees":
        helper = [
            "int item_done(char *text, int rc)",
            "{",
            "    free(text);",
            "    free(text);",
            "    return rc;",
            "}",
            "",
        ]
    elif kind == "helper_bad_return":
        helper = [
            "int item_done(char *text, int rc)",
            "{",
            "    free(text);",
            "    return 0;",
            "}",
            "",
        ]
    lines = list(helper)
    lines += [
        "int merge_source_to(void)",
        "{",
        "    int rc = -1;",
        "    char *text = 0;",
    ]
    calls = 19 if kind == "dropped_call" else EXPECTED_HELPER_CALLS
    for _ in range(calls):
        if kind == "ladder":
            lines.append("    free(text);")
        else:
            lines.append("    rc = AmalgamWriterScanNs::item_done(text, rc);")
    if kind == "direct_free":
        lines.append("    free(text);")
    lines += [
        "    return rc;",
        "}",
        "",
    ]
    return "\n".join(lines)


def selftest():
    cases = [
        ("clean single cleanup helper", "clean", True),
        ("repeated free ladder", "ladder", False),
        ("direct free after cleanup", "direct_free", False),
        ("one helper call dropped", "dropped_call", False),
        ("missing helper", "missing_helper", False),
        ("helper without its free", "helper_no_free", False),
        ("helper with two frees", "helper_two_frees", False),
        ("helper returns the wrong code", "helper_bad_return", False),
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
            print("free_ladder_text: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("free_ladder_text: selftest ok (clean helper, ladder, direct free, "
          "dropped call, helper gaps)")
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
            print("free_ladder_text: FAIL: " + e, file=sys.stderr)
        return 1
    print("free_ladder_text: OK (merge_source_to has no direct free(%s); "
          "%d %s(%s, ...) calls; helper holds the one free)"
          % (RESOURCE, EXPECTED_HELPER_CALLS, HELPER, RESOURCE))
    return 0


if __name__ == "__main__":
    sys.exit(main())
