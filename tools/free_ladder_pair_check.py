#!/usr/bin/env python3
"""free_ladder_pair_check.py - SH-209 DG-11 focused cleanup check.

`PkgStoreNsRec::pkgo_copy_tree_rec` in
`selfhost/ct-ast/pkg/PkgStore.type.ct` allocates the per-entry source and
destination paths (`s` and `t`, through `PkgShaNs::sha_join`) and used to
repeat `free(s); free(t);` at every break path -- 12 free calls in the base
tree, with no direct malloc/calloc/realloc in the function.  This slice routes
the pair through one helper:

    pub static int pkgo_copy_tree_done(char *s, char *t, int rc)
    {
        free(s);
        free(t);
        return rc;
    }

and callers keep the surrounding loop / break / closedir flow:

    rc = PkgStoreNsRec::pkgo_copy_tree_done(s, t, -1);
    break;

The helper is a local static method on the existing `PkgStoreNsRec` object, not
a new free function, and adds no goto (source-audit H5).

This checker is deliberately narrow and verifies source shape only:

  * `pkgo_copy_tree_rec` contains no direct `free(...)`;
  * it still has at least the 6 `pkgo_copy_tree_done(s, t, ...)` call sites
    (one per former pair-free path);
  * the helper has exactly one `free(s)`, one `free(t)` and one `return rc;`,
    with both frees before the return.

It does NOT prove runtime memory safety or that every diagnostic is unchanged.
The behaviour fixtures and the normal compiler gates cover those.

Usage:
    python3 tools/free_ladder_pair_check.py --check [--root R]
    python3 tools/free_ladder_pair_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys

TARGET = os.path.join("selfhost", "ct-ast", "pkg", "PkgStore.type.ct")
FUNCTION = "pkgo_copy_tree_rec"
HELPER = "pkgo_copy_tree_done"
EXPECTED_HELPER_CALLS = 6

ANY_FREE_RE = re.compile(r"\bfree\s*\(")
FREE_S_RE = re.compile(r"\bfree\s*\(\s*s\s*\)\s*;")
FREE_T_RE = re.compile(r"\bfree\s*\(\s*t\s*\)\s*;")
HELPER_CALL_RE = re.compile(
    r"\bPkgStoreNsRec::%s\s*\(\s*s\s*,\s*t\s*," % re.escape(HELPER))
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

    frees = list(ANY_FREE_RE.finditer(body))
    if frees:
        errors.append(
            "%s: %d direct `free(...)` call(s); route the s/t pair through "
            "`%s`" % (TARGET, len(frees), HELPER))
    calls = list(HELPER_CALL_RE.finditer(body))
    if len(calls) < EXPECTED_HELPER_CALLS:
        errors.append(
            "%s: %d `PkgStoreNsRec::%s(s, t, ...)` call(s); expected at "
            "least %d (one per former pair-free path)"
            % (TARGET, len(calls), HELPER, EXPECTED_HELPER_CALLS))

    if helper is not None:
        helper = strip_comments(helper)
        h_free_s = list(FREE_S_RE.finditer(helper))
        h_free_t = list(FREE_T_RE.finditer(helper))
        h_frees = list(ANY_FREE_RE.finditer(helper))
        h_returns = list(RETURN_RE.finditer(helper))
        if len(h_free_s) != 1 or len(h_free_t) != 1 or len(h_frees) != 2:
            errors.append(
                "%s: cleanup helper `%s` has %d `free(s)` and %d `free(t)` "
                "(of %d free call(s)); expected exactly one of each"
                % (TARGET, HELPER, len(h_free_s), len(h_free_t),
                   len(h_frees)))
        if len(h_returns) != 1:
            errors.append(
                "%s: cleanup helper `%s` has %d `return` statement(s); "
                "expected exactly one" % (TARGET, HELPER, len(h_returns)))
        elif not re.fullmatch(r"\s*return\s+rc\s*;\s*", h_returns[0].group(0)):
            errors.append(
                "%s: cleanup helper `%s` returns `%s`, expected `return rc;`"
                % (TARGET, HELPER, h_returns[0].group(0).strip()))
        if h_frees and h_returns:
            if any(f.start() > h_returns[0].start() for f in h_frees):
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
        "int pkgo_copy_tree_done(char *s, char *t, int rc)",
        "{",
        "    free(s);",
        "    free(t);",
        "    return rc;",
        "}",
        "",
    ]
    if kind == "missing_helper":
        helper = []
    elif kind == "helper_no_s_free":
        helper = [
            "int pkgo_copy_tree_done(char *s, char *t, int rc)",
            "{",
            "    free(t);",
            "    return rc;",
            "}",
            "",
        ]
    elif kind == "helper_no_t_free":
        helper = [
            "int pkgo_copy_tree_done(char *s, char *t, int rc)",
            "{",
            "    free(s);",
            "    return rc;",
            "}",
            "",
        ]
    elif kind == "helper_two_frees":
        helper = [
            "int pkgo_copy_tree_done(char *s, char *t, int rc)",
            "{",
            "    free(s);",
            "    free(s);",
            "    free(t);",
            "    return rc;",
            "}",
            "",
        ]
    elif kind == "helper_bad_return":
        helper = [
            "int pkgo_copy_tree_done(char *s, char *t, int rc)",
            "{",
            "    free(s);",
            "    free(t);",
            "    return 0;",
            "}",
            "",
        ]
    lines = list(helper)
    lines += [
        "int pkgo_copy_tree_rec(void)",
        "{",
        "    int rc = 0;",
        "    char *s = 0;",
        "    char *t = 0;",
    ]
    calls = 5 if kind == "dropped_call" else EXPECTED_HELPER_CALLS
    if kind == "ladder":
        for _ in range(8):
            lines.append("    free(s);")
            lines.append("    free(t);")
    else:
        for _ in range(calls):
            lines.append(
                "    rc = PkgStoreNsRec::pkgo_copy_tree_done(s, t, rc);")
        if kind == "direct_free":
            lines.append("    free(s);")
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
        ("helper without its s free", "helper_no_s_free", False),
        ("helper without its t free", "helper_no_t_free", False),
        ("helper with two s frees", "helper_two_frees", False),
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
            print("free_ladder_pair: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("free_ladder_pair: selftest ok (clean helper, ladder, direct free, "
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
            print("free_ladder_pair: FAIL: " + e, file=sys.stderr)
        return 1
    print("free_ladder_pair: OK (pkgo_copy_tree_rec has no direct free(); "
          "%d %s(s, t, ...) calls; helper holds the one s/t pair)"
          % (EXPECTED_HELPER_CALLS, HELPER))
    return 0


if __name__ == "__main__":
    sys.exit(main())
