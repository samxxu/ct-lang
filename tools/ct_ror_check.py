#!/usr/bin/env python3
"""ct_ror_check.py - SH-192: the Pkg SHA-256 rotate is a static inline helper.

The old `Pkg.shim.h` spelled the rotate as a function-like macro: it evaluated
its argument twice and shifted by 32 when n == 0 (undefined behaviour).  The
helper now lives in `selfhost/ct-ast/pkg/PkgStore.type.ct` as the private
`static inline` method `PkgShaNsRec::ror32`, and the ten call sites use it.  A C
function definition in a shim would trip free_fn_check's shim rule, which is
why the helper is a Ct method instead of a shim declaration.

Modes:
  --check [--root R]          source shape: no macro, one helper, ten calls
  --extract <gen.c> <out.inc> pull the emitted static inline helper out of the
                              generated C and write a C include defining
                              ROR_FN to its emitted name
  --selftest                  fixtures for the source check and the extractor

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys
import tempfile

UNIT = os.path.join("selfhost", "ct-ast", "pkg", "PkgStore.type.ct")
SHIM = os.path.join("selfhost", "ct-ast", "pkg", "Pkg.shim.h")
ROR_CALLS = 10

HELPER_RE = re.compile(
    r"(?m)^[ \t]*static[ \t]+inline[ \t]+unsigned[ \t]+int[ \t]+ror32"
    r"[ \t]*\([ \t]*unsigned[ \t]+int[ \t]+x[ \t]*,[ \t]*"
    r"unsigned[ \t]+int[ \t]+n[ \t]*\)[ \t]*\n?[ \t]*\{")
CALL_RE = re.compile(r"\bPkgShaNsRec::ror32[ \t]*\(")

# A definition, not a prototype: the header ends at `{`.  The name must end in
# `ror32` (the generated method is prefixed, e.g. ct_pkg_PkgShaNs_ror32).
GEN_HELPER_RE = re.compile(
    r"(?m)^[ \t]*static\b[^\n;{}]*?\binline\b[^\n;{}]*?"
    r"(?<![A-Za-z0-9_])([A-Za-z_][A-Za-z0-9_]*ror32)[ \t]*"
    r"\([^\n;{}]*\)[ \t]*\{")


def check_texts(unit_text, shim_text):
    errors = []
    if "CT_ROR" in shim_text:
        errors.append("Pkg.shim.h still mentions CT_ROR")
    if "CT_ROR" in unit_text:
        errors.append("PkgStore.type.ct still mentions CT_ROR")
    helpers = HELPER_RE.findall(unit_text)
    if len(helpers) != 1:
        errors.append(
            "PkgStore.type.ct has %d `static inline unsigned int ror32("
            "unsigned int x, unsigned int n)` helper definition(s), want 1"
            % len(helpers))
    calls = len(CALL_RE.findall(unit_text))
    if calls != ROR_CALLS:
        errors.append(
            "PkgStore.type.ct has %d `PkgShaNsRec::ror32(...)` call site(s), want %d"
            % (calls, ROR_CALLS))
    return errors


def check(root):
    try:
        with open(os.path.join(root, UNIT), encoding="utf-8") as f:
            unit_text = f.read()
        with open(os.path.join(root, SHIM), encoding="utf-8") as f:
            shim_text = f.read()
    except OSError as exc:
        return [str(exc)]
    return check_texts(unit_text, shim_text)


def extract_function(text, start, brace):
    """Return the source from `start` through the matching `}` of `brace`."""
    depth = 0
    i = brace
    while i < len(text):
        c = text[i]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1
    return None


def extract_helper(generated_text):
    """(name, function text) for the one emitted static inline ror32 helper."""
    found = []
    for m in GEN_HELPER_RE.finditer(generated_text):
        brace = m.end() - 1
        body = extract_function(generated_text, m.start(), brace)
        if body is None:
            continue
        found.append((m.group(1), body.rstrip() + "\n"))
    if len(found) != 1:
        return None, len(found)
    return found[0], 1


def extract(generated_path, out_path):
    try:
        with open(generated_path, encoding="utf-8") as f:
            text = f.read()
    except OSError as exc:
        print("ct_ror_check: cannot read %s: %s" % (generated_path, exc),
              file=sys.stderr)
        return 1
    got, count = extract_helper(text)
    if got is None:
        print("ct_ror_check: %s holds %d emitted static inline ror32 helper(s),"
              " want exactly 1" % (generated_path, count), file=sys.stderr)
        return 1
    name, body = got
    with open(out_path, "w", encoding="utf-8") as f:
        f.write("#define ROR_FN %s\n" % name)
        f.write(body)
    print(name)
    return 0


def selftest():
    fails = []

    helper = (
        "    static inline unsigned int ror32(unsigned int x, unsigned int n)\n"
        "{\n"
        "    n &= 31u;\n"
        "    return n == 0u ? x : (x >> n) | (x << (32u - n));\n"
        "}\n")
    calls = "".join("    s0 = PkgShaNsRec::ror32(w[i - 15], %d);\n" % n
                    for n in range(1, ROR_CALLS + 1))
    good_unit = ("/* fixture */\nnamespace pkg;\nimpl PkgShaNs {\n"
                 + helper + "pub static void f(void)\n{\n" + calls + "}\n}\n")
    good_shim = "/* no C-only declaration remains */\n"

    cases = [
        ("clean", good_unit, good_shim, True),
        ("macro still defined",
         good_unit, "#define CT_ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))\n", False),
        ("old call site", good_unit.replace("PkgShaNsRec::ror32(w[i - 15], 1)",
                                            "CT_ROR(w[i - 15], 1)"),
         good_shim, False),
        ("nine calls", good_unit.replace(
            "    s0 = PkgShaNsRec::ror32(w[i - 15], 10);\n", ""), good_shim, False),
        ("no helper", good_unit.replace(helper, ""), good_shim, False),
        ("not inline", good_unit.replace(
            "static inline unsigned int ror32",
            "static unsigned int ror32"), good_shim, False),
    ]
    for name, unit, shim, want_green in cases:
        errs = check_texts(unit, shim)
        if want_green and errs:
            fails.append("%s: expected green, got %s" % (name, errs[0]))
        elif not want_green and not errs:
            fails.append("%s: expected red, got green" % name)

    generated = (
        "/* generated fixture */\n"
        "static __attribute__((unused)) inline unsigned int "
        "ct_pkg_PkgShaNs_ror32(unsigned int x, unsigned int n) {\n"
        "    n &= 31U;\n"
        "    if (n == 0U) {\n"
        "        return x;\n"
        "    }\n"
        "    return ((x >> n) | (x << (32U - n)));\n"
        "}\n"
        "int other(void) { return 0; }\n")
    got, count = extract_helper(generated)
    if got is None or count != 1:
        fails.append("extract: expected one helper, got %r/%d" % (got, count))
    else:
        name, body = got
        if name != "ct_pkg_PkgShaNs_ror32":
            fails.append("extract: name is %r" % name)
        if "if (n == 0U) {" not in body or not body.rstrip().endswith("}"):
            fails.append("extract: helper body was truncated")
        if "int other" in body:
            fails.append("extract: helper body swallowed the next function")
    for name, text in (
            ("missing helper", "int other(void) {\n    return 0;\n}\n"),
            ("non-inline helper",
             "static unsigned int ct_pkg_PkgShaNs_ror32(unsigned int x, "
             "unsigned int n) {\n    return x;\n}\n")):
        got, count = extract_helper(text)
        if got is not None:
            fails.append("extract: %s was accepted" % name)

    if fails:
        for failure in fails:
            print("ct_ror_check selftest: FAIL: " + failure, file=sys.stderr)
        return 1
    print("ct_ror_check selftest: ok (6 source fixtures, 3 extract fixtures)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--extract", nargs=2, metavar=("GENERATED_C", "OUT_INC"))
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if args.extract:
        return extract(args.extract[0], args.extract[1])
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors = check(args.root)
    if errors:
        for error in errors:
            print("ct_ror_check: FAIL: " + error, file=sys.stderr)
        return 1
    print("ct_ror_check: OK (no CT_ROR macro, one static inline helper, "
          "%d call sites)" % ROR_CALLS)
    return 0


if __name__ == "__main__":
    sys.exit(main())
