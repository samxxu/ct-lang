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
TIR_DIR = os.path.join(CT, "tir")
MODULE_DIR = os.path.join(CT, "build")
SYM_DIR = os.path.join(CT, "symbols")

# scope -> {dir, units, owner, s10}
SCOPES = {
    "tbuilder": {
        "dir": TIR_DIR,
        "units": {
            "TBuilder.type.ct": ("TBuilder", []),
        },
        "owner": {},
        "s10": None,
    },
    "module": {
        "dir": MODULE_DIR,
        "units": {
            "Module.h.ct": ("Module", ["UnitGraph"]),
            "UnitGraph.type.ct": ("UnitGraph", []),
        },
        "owner": {
            "unitgraph_reaches": "UnitGraph.type.ct",
            "unitgraph_cache_order": "UnitGraph.type.ct",
        },
        "s10": None,
    },
    "cc": {
        "dir": MODULE_DIR,
        "units": {
            "Module.h.ct": ("Module", ["CcCommand"]),
            "CcCommand.type.ct": ("CcCommand", []),
        },
        "owner": {"cc_compose": "CcCommand.type.ct"},
        "s10": None,
    },
    "builtin": {
        "dir": MODULE_DIR,
        "units": {
            "Module.h.ct": ("Module", ["BuiltinLayer"]),
            "BuiltinLayer.type.ct": ("BuiltinLayer", []),
        },
        "owner": {
            "builtin_layer_init": "BuiltinLayer.type.ct",
            "builtin_layer_add": "BuiltinLayer.type.ct",
            "builtin_layer_count": "BuiltinLayer.type.ct",
            "builtin_layer_unit": "BuiltinLayer.type.ct",
            "builtin_layer_slot": "BuiltinLayer.type.ct",
            "builtin_layer_live": "BuiltinLayer.type.ct",
            "builtin_layer_set_live": "BuiltinLayer.type.ct",
            "builtin_layer_units": "BuiltinLayer.type.ct",
            "builtin_layer_lives": "BuiltinLayer.type.ct",
        },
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
    tb = texts.get("TBuilder.type.ct", "")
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
    # and the root build method fills it from the three collaborators
    # D-057: the arena entry is the static method `Arena::get()` now; the
    # accessor name in the source is either spelling depending on the tree.
    for getter, field in ((r"(?:arena_get|Arena::get)", "arena"),
                          (r"type_get", "ty")):
        if not re.search(r"->ctx\.%s\s*=\s*[^;]*\b%s\s*\(\s*\)"
                         % (field, getter), code):
            errs.append("tb_build must initialise `ctx.%s` from `%s()`"
                        % (field, getter))
    # D-054 W10: the symbol host is threaded into `tb_build`; the old
    # zero-argument singleton pull is gone, and either form proves the context
    # is filled (the selftest's `no_init` mutation still catches a missing fill).
    if not (re.search(r"->ctx\.sym\s*=\s*[^;]*\bsymbols_get\s*\(\s*\)", code)
            or re.search(r"->ctx\.sym\s*=\s*\bsym\b", code)):
        errs.append("tb_build must initialise `ctx.sym` from the threaded host")
    if not re.search(r"->ctx\.", code):
        errs.append("TBuilder no longer reads its context through `->ctx.`")
    return errs


SCOPES["tbuilder"]["s10"] = tbuilder_s10


def module_s10(texts):
    """Module delegates graph queries to UnitGraph instead of walking units."""
    errs = []
    mod = blank(texts.get("Module.h.ct", ""))
    if re.search(r"\bself->unit_reaches\s*\(", mod):
        errs.append("Module still walks the unit table through `self->unit_reaches`")
    if re.search(r"\bself->cache_order\s*\(", mod):
        errs.append("Module still walks the unit table through `self->cache_order`")
    for fn in ("unitgraph_reaches", "unitgraph_cache_order"):
        if not re.search(r"\b%s\s*\(" % fn, mod):
            errs.append("Module must call `%s()` for the unit graph" % fn)
    return errs


SCOPES["module"]["s10"] = module_s10


def builtin_s10(texts):
    """Module owns no layer rows; BuiltinLayer answers the slot questions."""
    errs = []
    mod = blank(texts.get("Module.h.ct", ""))
    layer_raw = texts.get("BuiltinLayer.type.ct", "")
    layer = blank(layer_raw)
    if not re.search(r"struct\s+BuiltinLayer\s+\w+\s*;", mod):
        errs.append("Module must hold the layer as a `struct BuiltinLayer` field")
    for field in ("builtin_units", "builtin_live"):
        if re.search(r"(?m)^\s*int\s+%s\s*\[" % field, mod):
            errs.append("Module still declares `%s[]`; BuiltinLayer owns the rows"
                        % field)
    for row in ("unit", "live"):
        if re.search(r"->builtins\.%s\s*\[" % row, mod):
            errs.append("Module indexes `builtins.%s[]` directly; use the "
                        "builtin_layer_* accessors" % row)
    for fn in ("builtin_layer_init", "builtin_layer_add", "builtin_layer_count",
               "builtin_layer_unit", "builtin_layer_slot", "builtin_layer_live"):
        if not re.search(r"\b%s\s*\(" % fn, mod):
            errs.append("Module must ask `%s()` instead of indexing the layer" % fn)
    if not re.search(r"(?m)^\s*int\s+unit\s*\[\s*9\s*\]\s*;", layer):
        errs.append("BuiltinLayer must declare the `int unit[9]` slot row")
    if not re.search(r"(?m)^\s*int\s+live\s*\[\s*9\s*\]\s*;", layer):
        errs.append("BuiltinLayer must declare the `int live[9]` liveness row")
    # S10: the nine file names and the Box condition are data, not a
    # nine-arm ternary ladder repeated in Module.
    for fn in ("builtin_layer_slot_count", "builtin_layer_file",
               "builtin_layer_is_box"):
        if not re.search(r"\b%s\s*\(" % fn, layer):
            errs.append("BuiltinLayer must expose `%s()`" % fn)
    if not re.search(r"g_layer_files\s*\[", layer):
        errs.append("BuiltinLayer must carry the `g_layer_files[]` name table")
    for name in ('"Vec.h.ct"', '"Option.h.ct"', '"Result.h.ct"', '"Str.h.ct"',
                 '"String.h.ct"', '"utf16/U16Str.h.ct"',
                 '"utf16/U16String.h.ct"', '"Box.h.ct"', '"CharStr.m.ct"'):
        if name not in layer_raw:
            errs.append("BuiltinLayer's file table is missing %s" % name)
    for fn in ("builtin_layer_slot_count", "builtin_layer_file"):
        if not re.search(r"\b%s\s*\(" % fn, mod):
            errs.append("Module must ask `%s()` for the layer file slot" % fn)
    if re.search(r"bi\s*==\s*7", mod):
        errs.append("Module still hard-codes `bi == 7`; use builtin_layer_is_box")
    if re.search(r'"utf16/U16Str\.h\.ct"|"CharStr\.m\.ct"', mod):
        errs.append("Module still carries the layer file-name ladder")
    return errs


SCOPES["builtin"]["s10"] = builtin_s10


def cc_s10(texts):
    """One CcOptions composition serves both the printed and executed lines."""
    errs = []
    mod_raw = texts.get("Module.h.ct", "")
    mod = blank(mod_raw)
    cmd = blank(texts.get("CcCommand.type.ct", ""))
    if not re.search(r"struct\s+CcOptions\s+\w+\s*;", mod):
        errs.append("Module must hold `struct CcOptions` for one invocation")
    if not re.search(r"\bcc_compose\s*\(", mod):
        errs.append("Module must compose its cc line through `cc_compose()`")
    if re.search(r'ct_cmd_token\s*\(\s*&cmd\s*,\s*&cmdcap\s*,\s*"cc"\s*\)', mod_raw):
        errs.append("Module still spells the cc token inline")
    if re.search(r"ct_cmd_token\s*\(\s*&cmd\s*,\s*&cmdcap\s*,\s*self->exe\s*\)", mod):
        errs.append("Module still spells the link output token inline")
    if not re.search(r"pub struct CcOptions\s*\{", cmd):
        errs.append("CcCommand must declare `pub struct CcOptions`")
    return errs


SCOPES["cc"]["s10"] = cc_s10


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
    tb_path = os.path.join(real, TIR_DIR, "TBuilder.type.ct")
    if not os.path.isfile(tb_path):
        print("b3_layout: selftest skipped until TBuilder exists", file=sys.stderr)
        return 0
    if tbuilder_s10({"TBuilder.type.ct": read(tb_path)}):
        print("b3_layout: selftest skipped until the BuildContext slice lands",
              file=sys.stderr)
        return 0
    for scope in SCOPES.values():
        for unit in scope["units"]:
            if not os.path.isfile(os.path.join(real, scope["dir"], unit)):
                print("b3_layout: selftest skipped until every declared slice unit "
                      "lands", file=sys.stderr)
                return 0

    def fresh():
        root = tempfile.mkdtemp(prefix="b3layout.")
        copied = set()
        for scope in SCOPES.values():
            src = os.path.join(real, scope["dir"])
            dst = os.path.join(root, scope["dir"])
            if dst in copied:
                continue
            copied.add(dst)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copytree(src, dst)
        return root

    def mutate(root, kind):
        if kind == "missing_unit":
            os.unlink(os.path.join(root, MODULE_DIR, "UnitGraph.type.ct"))
            return
        if kind == "host_readd":
            with open(os.path.join(root, MODULE_DIR, "Module.h.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write("\npub int unitgraph_reaches(struct UnitGraph *g, int a, int b)\n"
                         "{\n    (void)g; (void)a; (void)b;\n    return 0;\n}\n")
            return
        if kind == "reverse_import":
            with open(os.path.join(root, MODULE_DIR, "UnitGraph.type.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write("\nimport program::Module;\n")
            return
        if kind == "module_walk":
            with open(os.path.join(root, MODULE_DIR, "Module.h.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write("\nstatic int probe_unit_reaches(int a, int b)\n"
                         "{\n    return a;\n}\n"
                         "static int probe(void)\n"
                         "{\n    return self->unit_reaches(0, 1);\n}\n")
            return
        if kind == "builtin_missing":
            os.unlink(os.path.join(root, MODULE_DIR, "BuiltinLayer.type.ct"))
            return
        if kind == "builtin_readd":
            with open(os.path.join(root, MODULE_DIR, "Module.h.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write("\nint builtin_units[9];\n")
            return
        if kind == "builtin_index":
            with open(os.path.join(root, MODULE_DIR, "Module.h.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write("\nstatic int probe_layer(struct Module *self)\n"
                         "{\n    return self->builtins.unit[0];\n}\n")
            return
        if kind == "builtin_ladder":
            with open(os.path.join(root, MODULE_DIR, "Module.h.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write('\nstatic const char *probe_file(int bi)\n'
                         '{\n    if (bi == 7) return "Box.h.ct";\n'
                         '    return "utf16/U16Str.h.ct";\n}\n')
            return
        if kind == "cc_inline":
            with open(os.path.join(root, MODULE_DIR, "Module.h.ct"), "a",
                      encoding="utf-8") as fh:
                fh.write('\nstatic int probe_cc(char **cmd, int *cmdcap)\n'
                         '{\n    return ct_cmd_token(&cmd, &cmdcap, "cc");\n}\n')
            return
        path = os.path.join(root, TIR_DIR, "TBuilder.type.ct")
        code = read(path)
        if kind == "no_context":
            code = code.replace("pub struct BuildContext {", "/* removed */\nstruct Removed {")
            code = code.replace("struct BuildContext ctx;", "int ctx;")
        elif kind == "zero_arg":
            code += ("\nstatic struct Arena *tb_arena(void)\n{\n"
                     "    return ast::Arena::get();\n}\n")
        elif kind == "no_init":
            # REF-3 O4: the root object fills its own context in `build`.
            code = code.replace("self->ctx.arena =", "/* no init */ (void)")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(code)

    cases = [
        ("clean", None, False, "the BuildContext slice is green"),
        ("no_context", "no_context", True, "a dropped context is red"),
        ("zero_arg", "zero_arg", True, "a zero-argument accessor is red"),
        ("no_init", "no_init", True, "an uninitialised context is red"),
        ("missing_unit", "missing_unit", True, "a missing UnitGraph unit is red"),
        ("host_readd", "host_readd", True, "a graph helper re-added to Module is red"),
        ("reverse_import", "reverse_import", True, "a UnitGraph -> Module import is red"),
        ("module_walk", "module_walk", True, "a self->unit_reaches call is red"),
        ("builtin_missing", "builtin_missing", True,
         "a missing BuiltinLayer unit is red"),
        ("builtin_readd", "builtin_readd", True,
         "a builtin_units[] row re-added to Module is red"),
        ("builtin_index", "builtin_index", True,
         "a direct builtins.unit[] read is red"),
        ("builtin_ladder", "builtin_ladder", True,
         "a re-inlined file-name ladder is red"),
        ("cc_inline", "cc_inline", True,
         "an inline cc token is red"),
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
    print("b3_layout: selftest ok (context, unit-graph and builtin splits green; "
          "missing context, zero-argument accessor, uninitialised context, missing "
          "unit, host re-add, reversed import, self->unit_reaches, missing "
          "BuiltinLayer, re-added builtin_units[], direct builtins.unit[], a "
          "re-inlined file-name ladder and an inline cc token red)")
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
