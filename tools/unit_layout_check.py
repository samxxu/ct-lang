#!/usr/bin/env python3
"""unit_layout_check.py - the SH-126 B0 declaration-placement ratchet.

B0 moves the TIR / LIR object-model type declarations out of their behaviour
units into `TModuleTypes.h.ct` / `LModuleTypes.h.ct` without touching a single
function body. A later "cleanup" that re-inlines a struct or points a consumer
back at the host unit would compile and change no output, so no behavioural
gate would notice; this tool re-derives the placement claim from the tree.

Enforced (`--check`):
  * every model type has exactly one top-level `struct` definition in
    `selfhost/ct-ast`, and it lives in the types unit;
  * neither behaviour unit (`TModule.h.ct` / `LModule.h.ct`) defines a model
    type or imports one from itself;
  * no consumer imports a model type from the behaviour unit -- the types unit
    is the only source.

The kind vocabularies (`TK_*` / `LS_*` ...) are not checked: a `#define` cannot
cross a unit (the generated header carries types, not macros), so they stay in
the behaviour unit by language rule, not by preference.

Usage:
    python3 tools/unit_layout_check.py --check [--root R]
    python3 tools/unit_layout_check.py --selftest
Exit: 0 ok, 1 a placement claim failed, 2 usage.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

TIR = "backend/tir"
LIR = "backend/lir"
TIR_HOST = TIR + "/TModule.h.ct"
TIR_TYPES = TIR + "/TModuleTypes.h.ct"
LIR_HOST = LIR + "/LModule.h.ct"
LIR_TYPES = LIR + "/LModuleTypes.h.ct"

TIR_MODEL = [
    "ct_tspan", "ct_tunit", "ct_tdecl", "ct_ttype", "ct_texpr", "ct_tstmt",
    "ct_tscope", "ct_tvar", "ct_tcleanup", "ct_tfieldinfo", "ct_tstruct",
    "ct_tadtfield", "ct_tadvariant", "ct_tadt", "ct_tinst", "ct_tmember",
    "ct_troot", "ct_tmark", "TModule",
]
LIR_MODEL = [
    "ct_lspan", "ct_ltype", "ct_lexpr", "ct_lstmt", "ct_lblock", "ct_ltemp",
    "ct_lrawc", "ct_lparam", "ct_lfunc", "ct_lcleanup", "ct_lscope", "LModule",
    "LMapRow", "LSpellRow", "LModulePlan",
]

# (scope, host unit, types unit, model names)
SCOPES = [
    ("tir", TIR_HOST, TIR_TYPES, TIR_MODEL),
    ("lir", LIR_HOST, LIR_TYPES, LIR_MODEL),
]

STRUCT = re.compile(r"^(?:pub\s+)?struct\s+([A-Za-z_]\w*)\s*\{")
IMPORT = re.compile(
    r"^import\s+(backend::(?:tir::TModule|lir::LModule))::([A-Za-z_]\w*)"
    r"(?:\s+as\s+\w+)?\s*;\s*$")


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def judge(root):
    """Return (errors, report) for the tree rooted at `root`."""
    ct_root = os.path.join(root, "selfhost", "ct-ast")
    errors = []
    report = []
    files = []
    for base, _dirs, names in os.walk(ct_root):
        for n in names:
            if n.endswith(".ct"):
                files.append(os.path.relpath(os.path.join(base, n), ct_root))
    files.sort()

    defs = {}
    for rel in files:
        for line in read(os.path.join(ct_root, rel)).splitlines():
            m = STRUCT.match(line)
            if m:
                defs.setdefault(m.group(1), []).append(rel)

    for scope, host, types_unit, names in SCOPES:
        if not os.path.isfile(os.path.join(ct_root, types_unit)):
            errors.append("%s: the declaration unit %s is missing"
                          % (scope, types_unit))
        for name in names:
            where = defs.get(name, [])
            if not where:
                errors.append("%s: struct %s has no top-level definition"
                              % (scope, name))
            elif len(where) > 1:
                errors.append("%s: struct %s is defined %d times (%s)"
                              % (scope, name, len(where), ", ".join(where)))
            elif where[0] != types_unit:
                errors.append("%s: struct %s is defined in %s, expected %s"
                              % (scope, name, where[0], types_unit))
        report.append("%s: %d model types in %s" % (scope, len(names), types_unit))

    for rel in files:
        for line in read(os.path.join(ct_root, rel)).splitlines():
            m = IMPORT.match(line)
            if not m:
                continue
            unit, name = m.group(1), m.group(2)
            scope = "tir" if "tir::" in unit else "lir"
            names = TIR_MODEL if scope == "tir" else LIR_MODEL
            expected = TIR_TYPES if scope == "tir" else LIR_TYPES
            if name in names:
                errors.append("%s: imports %s::%s from the behaviour unit; "
                              "use %s" % (rel, unit, name, expected))

    # A consumer must not re-spell the import through the host unit either:
    # `import backend::tir::TModule::ct_tunit as ct_tunit;` is the exact
    # pattern the split removed, and the loop above already catches it.
    return errors, report


def selftest():
    fails = []

    def make(root, kinds="green"):
        ct = os.path.join(root, "selfhost", "ct-ast")
        for rel in (TIR, LIR, "backend/emit"):
            os.makedirs(os.path.join(ct, rel), exist_ok=True)
        for scope, host, types_unit, names in SCOPES:
            body = ["/* fixture */", "", "namespace backend::%s;" % scope, ""]
            for name in names:
                body.append("pub struct %s {" % name)
                body.append("    int x;")
                body.append("}")
                body.append("")
            # one host-owned private row must stay put and must not be flagged
            body.append("struct %s_privaterow {" % scope)
            body.append("    int y;")
            body.append("}")
            open(os.path.join(ct, types_unit), "w", encoding="utf-8").write(
                "\n".join(body) + "\n")
            imports = ["/* behaviour unit */", ""]
            for name in names:
                imports.append("import backend::%s::%s as %s;"
                               % (types_unit.split("/")[-1][:-5], name, name))
            open(os.path.join(ct, host), "w", encoding="utf-8").write(
                "\n".join(imports) + "\n")
        open(os.path.join(ct, "backend/emit/User.h.ct"), "w",
             encoding="utf-8").write(
            "import backend::tir::TModuleTypes::ct_tunit as ct_tunit;\n"
            "import backend::lir::LModuleTypes::LModulePlan as LModulePlan;\n")
        if kinds == "host_def":
            p = os.path.join(ct, TIR_HOST)
            open(p, "a", encoding="utf-8").write(
                "\npub struct ct_tunit {\n    int z;\n}\n")
        elif kinds == "host_import":
            p = os.path.join(ct, "backend/emit/User.h.ct")
            open(p, "a", encoding="utf-8").write(
                "import backend::tir::TModule::ct_tdecl as ct_tdecl;\n")
        elif kinds == "dup":
            p = os.path.join(ct, TIR + "/Other.h.ct")
            open(p, "w", encoding="utf-8").write(
                "pub struct ct_tunit {\n    int z;\n}\n")
        elif kinds == "missing":
            os.remove(os.path.join(ct, TIR_TYPES))
        return ct

    for kind, want_red, label in [
        ("green", False, "a split tree is green"),
        ("host_def", True, "a model struct re-inlined in the host is red"),
        ("host_import", True, "a consumer importing from the host is red"),
        ("dup", True, "a duplicated model struct is red"),
        ("missing", True, "a missing declaration unit is red"),
    ]:
        root = tempfile.mkdtemp(prefix="unitlayout.")
        try:
            make(root, kind)
            errors, _ = judge(root)
            if want_red and not errors:
                fails.append("%s: expected a failure, got green" % label)
            if not want_red and errors:
                fails.append("%s: expected green, got %s" % (label, errors[0]))
        finally:
            shutil.rmtree(root, ignore_errors=True)

    if fails:
        for f in fails:
            print("unit_layout selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("unit_layout: selftest ok (split green; host definition, host "
          "import, duplicate and missing unit red)")
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors, report = judge(args.root)
    for line in report:
        print("unit_layout: " + line)
    for e in errors:
        print("unit_layout: FAIL: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
