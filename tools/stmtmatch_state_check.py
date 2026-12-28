#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the match host is function-scope, `g_pat` is untouched.

`grammar/StmtMatch.type.ct` kept the one `StmtMatchHost` instance in the
file-scope value definition `static struct StmtMatchHost g_stmt_match;`
(D-117 (b), register row `grammar/StmtMatch.type.ct:131 g_stmt_match`).  Stage
II moves the holding slot into a function-local `static struct StmtMatchHost`
inside the existing `StmtMatchNs::host()` -> `get()`-equivalent accessor and
deletes the file-scope definition.  `--class b` drops 129 -> 128 with no new
file-scope data, no new (a) value, no new type/field, and no method added to
`StmtMatchHost` (its type-cap row is untouched).

The slice deliberately leaves the other (b) value in this unit, `g_pat`,
alone: it has a much larger reference surface inside the pattern helpers and
is a separate definition under D-117's definition-counting rule.

The checker pins: no `g_stmt_match` file-scope row, no retired name in the
code, exactly one file-scope `g_pat` (b) row and zero (a) rows, exactly one
`StmtMatchNs::host()` with one function-local `static struct StmtMatchHost`
that it returns the address of, and no static method called through an
instance handle (D-116) introduced by the holder.

Usage:
  python3 tools/stmtmatch_state_check.py --check
  python3 tools/stmtmatch_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "StmtMatch.type.ct")
HOST = "host"

_DG09 = None


def _dg09():
    """The one D-117 (a)/(b) scanner, loaded without changing sys.path."""
    global _DG09
    if _DG09 is None:
        spec = importlib.util.spec_from_file_location(
            "check_dg09_scope", os.path.join(HERE, "check-dg09-scope.py"))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        _DG09 = mod
    return _DG09


def _brace_body(code, open_at):
    depth = 0
    i = open_at
    while i < len(code):
        if code[i] == "{":
            depth += 1
        elif code[i] == "}":
            depth -= 1
            if depth == 0:
                return code[open_at + 1:i]
        i += 1
    return ""


def check_source(src):
    """Return the list of shape failures for one StmtMatch unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    b_rows = [r for r in rows if r["class"] == "b"]
    a_rows = [r for r in rows if r["class"] == "a"]
    if any(r["name"] == "g_stmt_match" for r in b_rows):
        fails.append("g_stmt_match is still a file-scope (b) definition")
    if a_rows:
        fails.append("the unit gained file-scope (a) data: %s"
                     % ", ".join(r["name"] for r in a_rows))
    pats = [r for r in b_rows if r["name"] == "g_pat"]
    if len(pats) != 1:
        fails.append("expected exactly one file-scope g_pat (b) row, found %d"
                     % len(pats))
    if re.search(r"\bg_stmt_match\b", code):
        fails.append("the retired g_stmt_match name is still in the code")

    defs = list(re.finditer(
        r"\bpub\s+static\s+struct\s+StmtMatchHost\s*\*\s*"
        + HOST + r"\s*\(\s*void\s*\)\s*\{", code))
    if not defs:
        defs = list(re.finditer(
            r"\bpub\s+static\s+struct\s+StmtMatchHost\s*\*\s*"
            + HOST + r"\s*\(\s*\)\s*\{", code))
    if len(defs) != 1:
        fails.append("expected exactly one StmtMatchNs::%s() accessor, found %d"
                     % (HOST, len(defs)))
    else:
        body = _brace_body(code, defs[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+StmtMatchHost\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("host() has %d function-local static StmtMatchHost "
                         "stores, expected 1" % len(stores))
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("host() does not return its local static")
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(\s*\)", body):
            fails.append("host() calls a method through an instance handle")
    return fails


POSITIVE = """
static struct PatCtx g_pat;
impl StmtMatchNs {
    pub static struct StmtMatchHost *host()
    {
        static struct StmtMatchHost match_host;
        return &match_host;
    }
}
"""


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace("static struct PatCtx g_pat;",
                          "static struct PatCtx g_pat;\n"
                          "static struct StmtMatchHost g_stmt_match;"),
         False)
    case("legacy_name_left_in_host",
         POSITIVE.replace("return &match_host;", "return &g_stmt_match;"),
         False)
    case("no_local_store",
         POSITIVE.replace("        static struct StmtMatchHost match_host;\n"
                          "        return &match_host;",
                          "        return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct StmtMatchHost match_host;",
                          "static struct StmtMatchHost *match_host;"),
         False)
    case("return_other",
         POSITIVE.replace("return &match_host;", "return 0;"),
         False)
    case("pat_migrated_out_of_slice",
         POSITIVE.replace("static struct PatCtx g_pat;", ""),
         False)
    case("instance_handle_call",
         POSITIVE.replace("return &match_host;",
                          "return &match_host; match_host->foo();"),
         False)

    if failures:
        for f in failures:
            print("stmtmatch_state_check selftest: FAIL: " + f)
        return 1
    print("stmtmatch_state_check selftest: ok (8 cases: positive, file-scope "
          "value, legacy name, no local store, handle store, wrong return, "
          "g_pat moved, instance-handle call)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--check", action="store_true")
    g.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    path = os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        print("stmtmatch_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("stmtmatch_state_check: FAIL: " + f)
        return 1
    print("stmtmatch_state_check: ok (no g_stmt_match file-scope data in %s; "
          "StmtMatchNs::%s() returns the one function-local static "
          "StmtMatchHost; g_pat stays file-scope)" % (TARGET, HOST))
    return 0


if __name__ == "__main__":
    sys.exit(main())
