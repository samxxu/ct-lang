#!/usr/bin/env python3
"""free_ladder_seen_check.py - SH-209 DG-11 focused cleanup check (seen cluster).

`ppa_struct_pattern` in `selfhost/ct-ast/grammar/StmtMatch.type.ct` allocates
one field bitmap (`seen`) and used to spell `free(seen); return ...;` at each
exit -- 12 copies in the base tree.  The cleanup slice keeps the allocation but
routes every post-allocation return through one helper:

    pub static int pm_seen_done(int *seen, int rc)
    {
        free(seen);
        return rc;
    }

so there is one `free(seen)` in the unit.  A cleanup `goto` would trip the
source-audit H5 ratchet (new goto), so the helper is the fallback the card
allows instead of the literal String/errdefer shape.

This checker is deliberately narrow.  It verifies source shape only:

  * `ppa_struct_pattern` has no direct `free(seen)` after the allocation;
  * every return after the allocation calls
    `StmtMatchNs::pm_seen_done(seen, ...)`;
  * the helper has exactly one `free(seen)` and one `return rc;`.

It does NOT prove runtime memory safety or that every diagnostic is still
reported by the same expression.  The behaviour fixtures and the normal
compiler gates cover those; this probe keeps the free ladder from growing
back.  The helper is a static method on the existing `StmtMatchNs` namespace,
so it is not a new free function and takes no `ct-free` tag.

Usage:
    python3 tools/free_ladder_seen_check.py --check [--root R]
    python3 tools/free_ladder_seen_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys
import tempfile

TARGET = os.path.join("selfhost", "ct-ast", "grammar", "StmtMatch.type.ct")
FUNCTION = "ppa_struct_pattern"
HELPER = "pm_seen_done"
ALLOC_CALL = "calloc"
RESOURCE = "seen"

FREE_RE = re.compile(r"\bfree\s*\(\s*%s\s*\)\s*;" % re.escape(RESOURCE))
RETURN_RE = re.compile(r"\breturn\b[^;]*;")
CLEAN_RETURN_RE = re.compile(
    r"^\s*return\s+StmtMatchNs::%s\s*\(\s*%s\s*," % (re.escape(HELPER), RESOURCE))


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
    m = sig.search(text)
    if not m:
        return None
    brace = text.find("{", m.end())
    semi = text.find(";", m.end())
    if brace < 0 or (semi >= 0 and semi < brace):
        return None
    depth = 0
    i = brace
    n = len(text)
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

    alloc = body.find(ALLOC_CALL)
    if alloc < 0:
        return ["%s: %s does not allocate the %s scratch (no `%s` call)"
                % (TARGET, FUNCTION, RESOURCE, ALLOC_CALL)]
    semi = body.find(";", alloc)
    if semi < 0:
        return ["%s: the `%s` call has no terminating statement"
                % (TARGET, ALLOC_CALL)]
    tail = body[semi + 1:]

    frees = list(FREE_RE.finditer(tail))
    if frees:
        errors.append(
            "%s: %d direct `free(%s)` call(s) after the allocation; route "
            "every exit through `%s`"
            % (TARGET, len(frees), RESOURCE, HELPER))
    returns = list(RETURN_RE.finditer(tail))
    if not returns:
        errors.append(
            "%s: no `return` after the allocation (the helper must carry the "
            "result out)" % TARGET)
    for ret in returns:
        if not CLEAN_RETURN_RE.match(ret.group(0)):
            errors.append(
                "%s: post-allocation return is `%s`; every return must call "
                "`StmtMatchNs::%s(%s, ...)`"
                % (TARGET, ret.group(0).strip(), HELPER, RESOURCE))
    if not re.search(
            r"return\s+StmtMatchNs::%s\s*\(\s*%s\s*,\s*id\s*\)\s*;"
            % (re.escape(HELPER), RESOURCE), tail):
        errors.append(
            "%s: the success path does not return `%s(%s, id)` through the "
            "cleanup helper" % (TARGET, HELPER, RESOURCE))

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
        "int pm_seen_done(int *seen, int rc)",
        "{",
        "    free(seen);",
        "    return rc;",
        "}",
        "",
    ]
    if kind == "no_helper":
        helper = []
    elif kind == "no_helper_free":
        helper = [
            "int pm_seen_done(int *seen, int rc)",
            "{",
            "    return rc;",
            "}",
            "",
        ]
    elif kind == "two_helper_frees":
        helper = [
            "int pm_seen_done(int *seen, int rc)",
            "{",
            "    free(seen);",
            "    free(seen);",
            "    return rc;",
            "}",
            "",
        ]
    lines = list(helper)
    lines += [
        "int ppa_struct_pattern(void)",
        "{",
        "    int *seen;",
        "    seen = (int *)calloc(1, sizeof(*seen));",
    ]
    if kind == "clean":
        lines += [
            "    if (bad()) return StmtMatchNs::pm_seen_done(seen, fail());",
            "    if (worse()) return StmtMatchNs::pm_seen_done(seen, -1);",
            "    return StmtMatchNs::pm_seen_done(seen, id);",
        ]
    elif kind == "ladder":
        lines += [
            "    if (bad()) { free(seen); return -1; }",
            "    if (worse()) { free(seen); return fail(); }",
            "    free(seen);",
            "    return id;",
        ]
    elif kind == "direct_free":
        lines += [
            "    if (bad()) { free(seen); return -1; }",
            "    return StmtMatchNs::pm_seen_done(seen, id);",
        ]
    elif kind == "bare_return":
        lines += [
            "    if (bad()) return StmtMatchNs::pm_seen_done(seen, -1);",
            "    if (worse()) return -1;",
            "    return StmtMatchNs::pm_seen_done(seen, id);",
        ]
    elif kind in ("no_helper", "no_helper_free", "two_helper_frees"):
        lines += [
            "    if (bad()) return StmtMatchNs::pm_seen_done(seen, -1);",
            "    return StmtMatchNs::pm_seen_done(seen, id);",
        ]
    lines += ["}", ""]
    return "\n".join(lines)


def selftest():
    cases = [
        ("clean single cleanup helper", "clean", True),
        ("repeated free ladder", "ladder", False),
        ("direct free after allocation", "direct_free", False),
        ("bare return after allocation", "bare_return", False),
        ("helper without its free", "no_helper_free", False),
        ("helper with two frees", "two_helper_frees", False),
        ("missing helper", "no_helper", False),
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
            print("free_ladder_seen: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("free_ladder_seen: selftest ok (clean helper, ladder, direct free, bare "
          "return, no free, two frees, missing helper)")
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
            print("free_ladder_seen: FAIL: " + e, file=sys.stderr)
        return 1
    print("free_ladder_seen: OK (ppa_struct_pattern frees %s only through %s; "
          "the helper holds the one free)" % (RESOURCE, HELPER))
    return 0


if __name__ == "__main__":
    sys.exit(main())
