#!/usr/bin/env python3
"""pkg_layout_check.py - SH-126 B1 Pkg layout ratchet.

The package manager used to keep all 45 helpers in one namespace trait
(`trait PkgOps` + `impl PkgOps for Pkg`) because the emitter cannot spread one
struct's impl over several units (`Pkg.h.ct` header comment).  The split into
`PkgText` / `PkgMeta` / `PkgStore` / `PkgLock` / `PkgGit` / `PkgInstall` needs
free functions, so B1 removes the trait first and moves the bodies afterwards.

Checks (`--check`):

  * `trait PkgOps` / `impl PkgOps` / `use PkgOps` are gone from `tool/pkg`;
  * every one of the 45 former methods still exists as a `pkgo_<name>` free
    function (same name, one definition, not a macro), so the de-trait is a
    rename, not a deletion;
  * no body still calls `self-><method>(` or `g_pkg.<method>(`;
  * `PkgText.h.ct` is the zero-dependency base: it imports no `tool::pkg`
    unit, declares `pub struct Pkg` (the state every other component takes)
    and `pub struct PkgText`, and owns the 15 text/pool functions;
  * `Pkg.h.ct` imports `PkgText` and no longer defines the moved bodies;
  * the `tool/pkg` import graph has no cycle.

`--selftest` builds a throwaway tree and requires each violation to turn
`--check` red while a clean split stays green.

Usage: python3 tools/pkg_layout_check.py --check [--root R]
       python3 tools/pkg_layout_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

PKG_DIR = os.path.join("selfhost", "ct-ast", "tool", "pkg")
TEXT_UNIT = "PkgText.h.ct"
HOST_UNIT = "Pkg.h.ct"

# The 45 methods `trait PkgOps` declared, in source order.
METHODS = [
    "append_words", "lock_reserve", "owned_alloc", "owned_grow", "owned_free",
    "text_grow", "text_begin", "text_cat", "text_quote", "text_dupn",
    "text_dup", "row", "text_fgets", "scrub", "git_diag", "seen_ensure",
    "recs_ensure", "read_manifest", "version_parse", "version_cmp",
    "range_match", "copy_file", "copy_tree", "dir_digest", "ensure_dir",
    "split_spec", "is_git_ref", "git_url", "git_name", "git_avail",
    "sh_quote", "sh_quote_flags", "git_run", "read_line_of", "git_pick_tag",
    "fetch_git", "get_git", "get_spec", "get_one", "remember_dep",
    "dep_name", "get", "install", "get_main", "install_main",
]

# PkgText owns the text builders and the owned pool; everything else is a
# later component (or still in the host unit while B1 is in flight).
TEXT_FUNCS = [
    "pkg_text_printf", "pkg_text_setf", "pkg_pathf",
    "pkgo_append_words", "pkgo_owned_alloc", "pkgo_owned_grow",
    "pkgo_owned_free", "pkgo_text_grow", "pkgo_text_begin", "pkgo_text_cat",
    "pkgo_text_quote", "pkgo_text_dupn", "pkgo_text_dup", "pkgo_row",
    "pkgo_text_fgets",
]

TRAIT_DECL = re.compile(r"(?m)^\s*trait\s+PkgOps\b")
IMPL_DECL = re.compile(r"(?m)^\s*impl\s+PkgOps\b")
USE_DECL = re.compile(r"\buse\s+PkgOps\s*;")
IMPORT_RX = re.compile(r"^\s*import\s+tool::pkg::([A-Za-z0-9_]+)\s*;", re.M)


def unit_texts(root):
    base = os.path.join(root, PKG_DIR)
    out = {}
    if not os.path.isdir(base):
        return out
    for name in sorted(os.listdir(base)):
        if name.endswith(".ct"):
            out[name] = open(os.path.join(base, name), encoding="utf-8").read()
    return out


def functions_by_unit(root):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    base = os.path.join(root, PKG_DIR)
    out = {}
    for name in sorted(os.listdir(base)):
        if not name.endswith(".ct"):
            continue
        out[name] = inv.parse_unit(root, os.path.join(PKG_DIR, name))
    return out


def pkg_imports(texts):
    edges = {}
    for name, text in texts.items():
        edges[name] = sorted(set(IMPORT_RX.findall(text)))
    return edges


def find_cycle(edges):
    state = {}
    stack = []

    def dfs(node):
        state[node] = 1
        stack.append(node)
        for nxt in edges.get(node, []):
            unit = nxt + ".h.ct"
            if unit not in edges:
                continue
            if state.get(unit) == 1:
                return stack[stack.index(unit):] + [unit]
            if state.get(unit) is None:
                got = dfs(unit)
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


def check(root):
    texts = unit_texts(root)
    errs = []
    if not texts:
        return ["%s: no .ct units found" % PKG_DIR]
    joined = "\n".join(texts.values())
    for rx, what in ((TRAIT_DECL, "trait PkgOps"),
                     (IMPL_DECL, "impl PkgOps"),
                     (USE_DECL, "use PkgOps")):
        if rx.search(joined):
            errs.append("%s is still declared in %s" % (what, PKG_DIR))

    units = functions_by_unit(root)
    seen = {}
    where = {}
    for unit, info in units.items():
        for f in info["functions"]:
            seen[f["name"]] = seen.get(f["name"], 0) + 1
            where.setdefault(f["name"], []).append(unit)
    for name in METHODS:
        n = seen.get("pkgo_" + name, 0)
        if n != 1:
            errs.append("method %s: expected exactly one pkgo_%s definition, found %d"
                        % (name, name, n))
    for name in METHODS:
        rx = re.compile(r"\b(?:self->|g_pkg\.)%s\s*\(" % re.escape(name))
        if rx.search(joined):
            errs.append("a body still calls the removed method %s via self/g_pkg" % name)

    # --- component placement (stage 1 slice 2: PkgText) ---
    if TEXT_UNIT not in texts:
        errs.append("%s is missing: the component split needs its base unit" % TEXT_UNIT)
    else:
        edges = pkg_imports(texts)
        if edges.get(TEXT_UNIT):
            errs.append("%s must not import a tool::pkg unit (zero-dependency base)"
                        % TEXT_UNIT)
        if not re.search(r"(?m)^pub\s+struct\s+PkgText\b", texts[TEXT_UNIT]):
            errs.append("%s declares no `pub struct PkgText`" % TEXT_UNIT)
        if not re.search(r"(?m)^pub\s+struct\s+Pkg\b", texts[TEXT_UNIT]):
            errs.append("%s must define `pub struct Pkg` exactly once" % TEXT_UNIT)
        for name in TEXT_FUNCS:
            got = where.get(name, [])
            if got != [TEXT_UNIT]:
                errs.append("%s: expected a single definition in %s, found %s"
                            % (name, TEXT_UNIT, got or "none"))
    for unit, text in texts.items():
        if unit == TEXT_UNIT:
            continue
        if re.search(r"(?m)^pub\s+struct\s+Pkg\b", text):
            errs.append("%s defines a second `struct Pkg` (only %s may)"
                        % (unit, TEXT_UNIT))
    if HOST_UNIT not in texts:
        errs.append("%s is missing" % HOST_UNIT)
    elif TEXT_UNIT in texts and "PkgText" not in pkg_imports(texts).get(HOST_UNIT, []):
        errs.append("%s does not import tool::pkg::PkgText" % HOST_UNIT)

    cyc = find_cycle(pkg_imports(texts))
    if cyc:
        errs.append("tool/pkg import cycle: %s" % " -> ".join(cyc))
    return errs


def make_tree(root):
    base = os.path.join(root, PKG_DIR)
    os.makedirs(base)
    rest = [m for m in METHODS if "pkgo_" + m not in TEXT_FUNCS]
    host = (
        "namespace tool::pkg;\n"
        "import tool::pkg::PkgText;\n"
        + "".join("static int pkgo_%s(struct Pkg *self);\n" % m for m in rest)
        + "".join("static int pkgo_%s(struct Pkg *self) { return 0; }\n" % m
                  for m in rest)
    )
    text = (
        "namespace tool::pkg;\n"
        "pub struct PkgText { int unused; }\n"
        "pub struct Pkg { int x; }\n"
        + "".join("pub int %s(struct Pkg *self);\n" % f for f in TEXT_FUNCS)
        + "".join("int %s(struct Pkg *self) { return 0; }\n" % f for f in TEXT_FUNCS)
    )
    open(os.path.join(base, HOST_UNIT), "w", encoding="utf-8").write(host)
    open(os.path.join(base, TEXT_UNIT), "w", encoding="utf-8").write(text)
    return base


def selftest():
    tmp = tempfile.mkdtemp(prefix="pkg-layout-")
    try:
        root = os.path.join(tmp, "tree")
        base = make_tree(root)
        if check(root):
            print("selftest: clean split failed: %s" % check(root)[0])
            return 1

        def write(name, text):
            open(os.path.join(base, name), "w", encoding="utf-8").write(text)

        host = open(os.path.join(base, HOST_UNIT), encoding="utf-8").read()
        text = open(os.path.join(base, TEXT_UNIT), encoding="utf-8").read()

        # 1: the namespace trait is back
        write(HOST_UNIT, host.replace("namespace tool::pkg;",
                                      "namespace tool::pkg;\ntrait PkgOps { int f(); }"))
        if not check(root):
            print("selftest: a trait declaration was accepted")
            return 1
        write(HOST_UNIT, host)
        # 2: the trait is gone but one body still dispatches through it
        write(HOST_UNIT, host.replace("{ return 0; }", "{ return self->append_words(); }", 1))
        if not check(root):
            print("selftest: a leftover self->method call was accepted")
            return 1
        write(HOST_UNIT, host)
        # 3: a moved method silently dropped
        write(HOST_UNIT, host.replace("static int pkgo_lock_reserve(struct Pkg *self) { return 0; }\n", ""))
        if not check(root):
            print("selftest: a dropped method was accepted")
            return 1
        write(HOST_UNIT, host)
        # 4: the base unit deleted
        os.unlink(os.path.join(base, TEXT_UNIT))
        if not check(root):
            print("selftest: a missing PkgText unit was accepted")
            return 1
        write(TEXT_UNIT, text)
        # 5: a text body left in the host as well (duplicate definition)
        write(HOST_UNIT, host + "int pkg_pathf(struct Pkg *self) { return 0; }\n")
        if not check(root):
            print("selftest: a duplicated text body was accepted")
            return 1
        write(HOST_UNIT, host)
        # 6: the zero-dependency base imports the host (cycle)
        write(TEXT_UNIT, "import tool::pkg::Pkg;\n" + text)
        if not check(root):
            print("selftest: a tool/pkg import cycle was accepted")
            return 1
        write(TEXT_UNIT, text)
        if check(root):
            print("selftest: restored tree still red: %s" % check(root)[0])
            return 1
        print("selftest: 6 negatives red, clean split green")
        return 0
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=os.path.dirname(os.path.dirname(
        os.path.abspath(__file__))))
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_help(sys.stderr)
        return 2
    errs = check(args.root)
    if errs:
        for e in errs:
            print("pkg_layout: FAIL %s" % e)
        return 1
    print("pkg_layout: OK (PkgOps removed; 45 pkgo_*; PkgText base has 15 text bodies)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
