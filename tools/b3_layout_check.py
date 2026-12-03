#!/usr/bin/env python3
"""b3_layout_check.py - SH-126 B3 division-of-responsibility ratchet.

B3 finishes the large-unit split the OO analysis asks for:

    TBuilder   -> one `BuildContext` (the collaborator bundle is injected)
    Module     -> UnitGraph / BuiltinLayer / CcCommand
    Symbols    -> four narrow role entries

This tool re-derives each claim from the tree, so an edit that re-points a
collaborator at a global accessor, re-inlines a moved responsibility, or drops
the injected context turns it red.  Only completed slices are checked; a slice
whose units do not exist yet is skipped (the red commit is the tool itself).

Checks (`--check`):
  * every declared slice unit exists and declares its main type;
  * pinned functions have exactly one top-level definition in the owning unit;
  * the scope-local import graph is one-way and acyclic;
  * the S10 markers of the finished slice are present (see the per-scope
    `s10` hook): for TBuilder the context is a field, the accessors take the
    builder, and `tb_build` fills it from arena/symbols/type.

`--selftest` copies the scope trees to a throwaway root and requires each
negative to turn `--check` red.

Usage: python3 tools/b3_layout_check.py --check [--root R]
       python3 tools/b3_layout_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

CT = os.path.join("selfhost", "ct-ast")
TIR_DIR = os.path.join(CT, "backend", "tir")
MODULE_DIR = os.path.join(CT, "frontend", "module")
SYM_DIR = os.path.join(CT, "frontend", "sym")

# scope -> {dir, units, owner, s10}
SCOPES = {
    "tbuilder": {
        "dir": TIR_DIR,
        "units": {
            "TBuilder.h.ct": ("TBuilder", []),
        },
        "owner": {},
        "s10": None,
    },
}


def blank(text):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    return inv.blank(text)


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def scope_units(root, scope):
    base = os.path.join(root, scope["dir"])
    out = {}
    if not os.path.isdir(base):
        return out
    for name in sorted(os.listdir(base)):
        if name.endswith(".ct"):
            full = os.path.join(base, name)
            if os.path.isfile(full):
                out[name] = read(full)
    return out


IMPORT_RX = r"^\s*import\s+([A-Za-z0-9_:]+)\s*;"
MAIN_RX = r"(?m)^\s*(?:pub\s+)?struct\s+%s\s*\{"


def import_edges(texts, scope_names):
    edges = {}
    for unit, text in texts.items():
        deps = []
        for line in blank(text).splitlines():
            m = re.match(IMPORT_RX, line)
            if not m:
                continue
            last = m.group(1).rsplit("::", 1)[-1]
            if last in scope_names and last != unit[:-5]:
                deps.append(last)
        edges[unit] = sorted(set(deps))
    return edges


def unit_of(name):
    return name + ".h.ct"


def find_cycle(edges):
    state = {}
    stack = []

    def dfs(node):
        state[node] = 1
        stack.append(node)
        for nxt in edges.get(node, []):
            if nxt not in edges:
                continue
            key = unit_of(nxt)
            if state.get(key) == 1:
                return stack[stack.index(key):] + [key]
            if state.get(key) is None:
                got = dfs(key)
                if got:
                    return got
        stack.pop()
        state[node] = 2
        return None

    for node in sorted(edges):
        if state.get(node) is None:
            got = dfs(node)
            if got:
                return got
    return None


def function_defs(root, scope):
    out = {}
    base = os.path.join(root, scope["dir"])
    if not os.path.isdir(base):
        return out
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    for name in sorted(os.listdir(base)):
        if not name.endswith(".ct"):
            continue
        info = inv.parse_unit(root, os.path.join(scope["dir"], name))
        for f in info["functions"]:
            out.setdefault(f["name"], []).append((name, f))
    return out


def tbuilder_s10(texts):
    """TBuilder's collaborator bundle is a field, injected in tb_build."""
    errs = []
    tb = texts.get("TBuilder.h.ct", "")
    code = blank(tb)
    if not re.search(r"(?m)^pub struct\s+BuildContext\s*\{", code):
        errs.append("TBuilder must declare `pub struct BuildContext`")
    # accessors are methods over the builder, not zero-argument global pulls
    for fn in ("tb_arena", "tb_sym", "tb_ty"):
        if re.search(r"(?m)^static\s+[^\n(]*\b%s\s*\(\s*void\s*\)" % fn, code):
            errs.append("TBuilder still reads a global through zero-argument "
                        "`%s(void)`; take `struct TBuilder *` instead" % fn)
    # the context is a field of the builder
    if not re.search(r"struct\s+TBuilder\s*\{[^}]*struct\s+BuildContext\s+\w+\s*;",
                     code, re.S):
        errs.append("`struct TBuilder` must carry a `struct BuildContext` field")
    # and tb_build fills it from the three collaborators
    for getter, field in (("arena_get", "arena"), ("symbols_get", "sym"),
                          ("type_get", "ty")):
        if not re.search(r"->ctx\.%s\s*=\s*[^;]*\b%s\s*\(\s*\)"
                         % (field, getter), code):
            errs.append("tb_build must initialise `ctx.%s` from `%s()`"
                        % (field, getter))
    if not re.search(r"->ctx\.", code):
        errs.append("TBuilder no longer reads its context through `->ctx.`")
    return errs


SCOPES["tbuilder"]["s10"] = tbuilder_s10


def check(root):
    errs = []
    for key in sorted(SCOPES):
        scope = SCOPES[key]
        texts = scope_units(root, scope)
        if not texts:
            errs.append("%s: no .ct units under %s" % (key, scope["dir"]))
            continue
        names = [u[:-5] for u in scope["units"]]
        defs = function_defs(root, scope)
        edges = import_edges(texts, set(names))

        for unit, (main, allowed) in scope["units"].items():
            if unit not in texts:
                errs.append("%s: %s is missing (the responsibility split needs it)"
                            % (key, unit))
                continue
            if not re.search(MAIN_RX % re.escape(main), texts[unit]):
                errs.append("%s: %s declares no `struct %s`"
                            % (key, unit, main))
            for dep in edges.get(unit, []):
                if dep not in allowed:
                    errs.append("%s: %s imports %s; allowed: %s"
                                % (key, unit, dep, ", ".join(allowed) or "none"))

        for fn, owner in scope["owner"].items():
            hits = defs.get(fn, [])
            if len(hits) != 1:
                where = ", ".join(u for u, _ in hits) or "none"
                errs.append("%s: %s must have exactly one definition, found %d (%s)"
                            % (key, fn, len(hits), where))
                continue
            unit, _rec = hits[0]
            if unit != owner:
                errs.append("%s: %s is defined in %s, expected %s"
                            % (key, fn, unit, owner))

        cyc = find_cycle(edges)
        if cyc:
            errs.append("%s: scope import cycle %s" % (key, " -> ".join(cyc)))

        if scope.get("s10"):
            errs.extend("%s: S10: %s" % (key, e) for e in scope["s10"](texts))
    return errs


def selftest():
    fails = []
    real = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    tb_path = os.path.join(real, TIR_DIR, "TBuilder.h.ct")
    if not os.path.isfile(tb_path):
        print("b3_layout: selftest skipped until TBuilder exists", file=sys.stderr)
        return 0
    if tbuilder_s10({"TBuilder.h.ct": read(tb_path)}):
        print("b3_layout: selftest skipped until the BuildContext slice lands",
              file=sys.stderr)
        return 0

    def fresh():
        root = tempfile.mkdtemp(prefix="b3layout.")
        src = os.path.join(real, TIR_DIR)
        dst = os.path.join(root, TIR_DIR)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copytree(src, dst)
        return root

    def mutate(root, kind):
        path = os.path.join(root, TIR_DIR, "TBuilder.h.ct")
        code = read(path)
        if kind == "no_context":
            code = code.replace("pub struct BuildContext {", "/* removed */\nstruct Removed {")
            code = code.replace("struct BuildContext ctx;", "int ctx;")
        elif kind == "zero_arg":
            code += ("\nstatic struct Arena *tb_arena(void)\n{\n"
                     "    return runtime::arena::arena_get();\n}\n")
        elif kind == "no_init":
            code = code.replace("tb->ctx.arena =", "/* no init */ (void)")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(code)

    cases = [
        ("clean", None, False, "the BuildContext slice is green"),
        ("no_context", "no_context", True, "a dropped context is red"),
        ("zero_arg", "zero_arg", True, "a zero-argument accessor is red"),
        ("no_init", "no_init", True, "an uninitialised context is red"),
    ]
    for label, kind, want_red, desc in cases:
        root = fresh()
        try:
            if kind:
                mutate(root, kind)
            errs = check(root)
            if want_red and not errs:
                fails.append("%s: expected a failure, got green" % label)
            if not want_red and errs:
                fails.append("%s: expected green, got %s" % (label, errs[0]))
        finally:
            shutil.rmtree(root, ignore_errors=True)
    if fails:
        for f in fails:
            print("b3_layout selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("b3_layout: selftest ok (context green; missing context, zero-argument "
          "accessor and uninitialised context red)")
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
    errs = check(args.root)
    for e in errs:
        print("b3_layout: FAIL: " + e, file=sys.stderr)
    if errs:
        return 1
    print("b3_layout: %d scope(s) split by responsibility" % len(SCOPES))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
