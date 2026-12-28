#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the EmitBoundary bound writer is function-scope.

`build/EmitBoundary.type.ct` held the one bound `EntryWriter` in the
file-scope value definition `static struct EntryWriter g_entry;` (D-117 (b),
registration row `build/EmitBoundary.type.ct:40 g_entry`).  Stage II moves
the holding slot into a function-local `static struct EntryWriter` and no
longer defines any file-scope data in the unit, so `--class b` drops by one
(130 -> 129) without adding an (a) value or a new file-scope holder.

Why not `EntryWriter::get()`: `EntryWriter` is a pinned `value` type in
`tools/gates/type-cap-baseline.tsv` at 69 methods and the cap is only-down.
Adding `get()` to the record would be method 70 and fail the gate, and raising
that baseline is not allowed.  The equivalent function-scope holder allowed
by the slice is a private helper in the boundary unit itself:

    static struct EntryWriter *entry_writer(void)
    {
        static struct EntryWriter entry;
        return &entry;
    }

Every one of the 27 boundary forwarders binds `struct EntryWriter *e =
emit_boundary_entry();` and calls the same instance method it called through
`g_entry.` before.  No new type, no new `char *`, no goto, no static method
called through an instance handle (D-116), and no change to the boundary
function names/signatures.

The checker pins the shape; the slice probe runs the DG-09 gates and the
emit/entry behaviour fixtures.

Usage:
  python3 tools/emitboundary_state_check.py --check
  python3 tools/emitboundary_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "build", "EmitBoundary.type.ct")
HOLDER = "entry_writer"
FORWARDS = 27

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


def check_source(src, forwards=FORWARDS):
    """Return the list of shape failures for one boundary unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    if re.search(r"\bg_entry\b", code):
        fails.append("the retired g_entry name is still in the code")

    defs = list(re.finditer(
        r"\bstatic\s+struct\s+EntryWriter\s*\*\s*"
        r"([A-Za-z_][A-Za-z0-9_]*)\s*\(\s*void\s*\)\s*\{", code))
    if len(defs) != 1:
        fails.append("expected exactly one private EntryWriter holder helper, "
                     "found %d" % len(defs))
    else:
        name = defs[0].group(1)
        if name != HOLDER:
            fails.append("the holder helper is %s, not %s" % (name, HOLDER))
        body = _brace_body(code, defs[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+EntryWriter\s+([A-Za-z_][A-Za-z0-9_]*)\s*;",
            body)
        if len(stores) != 1:
            fails.append("the holder helper has %d function-local static "
                         "EntryWriter stores, expected 1" % len(stores))
        elif not re.search(r"\breturn\s*&\s*%s\s*;" % re.escape(stores[0]),
                           body):
            fails.append("the holder helper does not return its local static")
        if re.search(r"\bg_entry\b", body):
            fails.append("the holder helper still names g_entry")

    binds = re.findall(
        r"\bstruct\s+EntryWriter\s*\*\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*"
        r"(?:[A-Za-z_][A-Za-z0-9_]*\s*::\s*)?" + HOLDER
        + r"\s*\(\s*\)\s*;", code)
    if len(binds) != forwards:
        fails.append("expected %d forwarders to bind through %s(), found %d"
                     % (forwards, HOLDER, len(binds)))
    return fails


POSITIVE = """
pub struct EntryWriter { int x; }
impl BoundaryRun {
    static struct EntryWriter *entry_writer(void)
    {
        static struct EntryWriter entry;
        return &entry;
    }

    pub static int program(int p)
    {
        struct EntryWriter *e = BoundaryRun::entry_writer();
        return e->program(p);
    }
}
"""


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src, forwards=1)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace("static struct EntryWriter entry;\n    return &entry;",
                          "return &entry;")
                 + "\nstatic struct EntryWriter g_entry;\n", False)
    case("file_scope_handle",
         POSITIVE + "\nstatic struct EntryWriter *g_entry;\n", False)
    case("no_helper",
         POSITIVE.replace(
             "    static struct EntryWriter *entry_writer(void)\n"
             "    {\n        static struct EntryWriter entry;\n"
             "        return &entry;\n    }\n",
             ""),
         False)
    case("helper_file_scope_store",
         POSITIVE.replace("static struct EntryWriter entry;",
                          "static struct EntryWriter *entry;"),
         False)
    case("legacy_call",
         POSITIVE.replace("struct EntryWriter *e = BoundaryRun::entry_writer();\n"
                          "        return e->program(p);",
                          "return g_entry.program(p);"),
         False)
    case("no_direct_bind",
         POSITIVE.replace("struct EntryWriter *e = BoundaryRun::entry_writer();",
                          "struct EntryWriter *e = 0;"),
         False)

    if failures:
        for f in failures:
            print("emitboundary_state_check selftest: FAIL: " + f)
        return 1
    print("emitboundary_state_check selftest: ok (7 cases: positive, "
          "file-scope value, file-scope handle, no helper, file-scope store, "
          "legacy g_entry call, unbound forwarder)")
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
        print("emitboundary_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("emitboundary_state_check: FAIL: " + f)
        return 1
    print("emitboundary_state_check: ok (no file-scope data in %s; %d "
          "forwarders bind the one function-local static EntryWriter through "
          "EmitBoundaryRun::%s())" % (TARGET, FORWARDS, HOLDER))
    return 0


if __name__ == "__main__":
    sys.exit(main())
