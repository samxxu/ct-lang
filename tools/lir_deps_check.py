#!/usr/bin/env python3
"""lir_deps_check.py - SH-209 DG-10 focused dependency check.

`lir` reaches the parser's call-rewrite rows by importing `grammar::Parser`
and calling `grammar::ct_parser_calltemps()`, but its `module.toml` does not
declare `grammar`. DG-10 removes that edge: the rows travel through the lower
config/entry instead. This check is the focused ratchet for that decision:

  * a `lir` unit may not import `grammar`;
  * `grammar` may not be declared in `lir/module.toml` `deps`;
  * every imported module must be declared in `deps`;
  * every declared dep must actually be imported (an exact declaration).

Usage:
    python3 tools/lir_deps_check.py --check [--root R]
    python3 tools/lir_deps_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys
import tempfile

CT_AST = os.path.join("selfhost", "ct-ast")
MODULE = "lir"
FORBIDDEN = {"grammar"}
IMPORT_RE = re.compile(r"^import\s+([A-Za-z0-9_:]+)", re.M)


def parse_deps(path):
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    m = re.search(r"^deps\s*=\s*\[(.*?)\]", text, re.M | re.S)
    if not m:
        return None
    return re.findall(r'"([^"]*)"', m.group(1))


def scan_imports(module_dir):
    imports = set()
    for name in sorted(os.listdir(module_dir)):
        if not name.endswith(".ct"):
            continue
        with open(os.path.join(module_dir, name), encoding="utf-8") as fh:
            text = fh.read()
        for imp in IMPORT_RE.findall(text):
            target = imp.split("::", 1)[0]
            if target and target != MODULE:
                imports.add(target)
    return imports


def check(root):
    module_dir = os.path.join(root, CT_AST, MODULE)
    toml_path = os.path.join(module_dir, "module.toml")
    errors = []
    if not os.path.isdir(module_dir) or not os.path.isfile(toml_path):
        return ["%s/module.toml is missing" % MODULE], set(), set()
    deps_list = parse_deps(toml_path)
    if deps_list is None:
        return ["%s/module.toml has no deps array" % MODULE], set(), set()
    deps = set(deps_list)
    imports = scan_imports(module_dir)
    for target in sorted(FORBIDDEN):
        if target in imports:
            errors.append("%s imports %s; DG-10 removed that edge" % (MODULE, target))
        if target in deps:
            errors.append("%s/module.toml declares %s; DG-10 removed that edge"
                          % (MODULE, target))
    for target in sorted(imports - deps):
        if target not in FORBIDDEN:
            errors.append("%s imports %s but module.toml deps does not declare it"
                          % (MODULE, target))
    for target in sorted(deps - imports):
        if target not in FORBIDDEN:
            errors.append("%s/module.toml declares %s but no %s unit imports it"
                          % (MODULE, target, MODULE))
    return errors, deps, imports


def write_fixture(root, deps, source):
    module_dir = os.path.join(root, CT_AST, MODULE)
    os.makedirs(module_dir, exist_ok=True)
    with open(os.path.join(module_dir, "module.toml"), "w", encoding="utf-8") as fh:
        fh.write('module = "%s"\ndeps = [%s]\n'
                 % (MODULE, ", ".join('"%s"' % d for d in deps)))
    with open(os.path.join(module_dir, "Fixture.h.ct"), "w", encoding="utf-8") as fh:
        fh.write("namespace %s;\n%s" % (MODULE, source))


def selftest():
    cases = [
        ("declared import", ["ast"], "import ast::CallTemps;\n", True),
        ("undeclared import", [], "import ast::CallTemps;\n", False),
        ("forbidden grammar import", ["grammar"],
         "import grammar::Parser;\n", False),
        ("declared but unused dep", ["ast", "tir"],
         "import ast::CallTemps;\n", False),
        ("same-module import needs no dep", [], "import lir::LModule;\n", True),
    ]
    fails = []
    for name, deps, source, want_green in cases:
        with tempfile.TemporaryDirectory() as root:
            write_fixture(root, deps, source)
            errors, _deps, _imports = check(root)
            if want_green and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            elif not want_green and not errors:
                fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("lir_deps: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("lir_deps: selftest ok (declared/undeclared/forbidden/unused/"
          "same-module)")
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
    errors, deps, imports = check(args.root)
    print("lir_deps: %s: %d declared dep(s), %d imported module(s)"
          % (MODULE, len(deps), len(imports)))
    for e in errors:
        print("lir_deps: FAIL: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
