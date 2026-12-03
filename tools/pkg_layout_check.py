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
  * no body still calls `self-><method>(` or `g_pkg.<method>(`.

`--selftest` builds a throwaway tree with a trait and requires `--check` to
fail there, then a clean tree and requires it to pass.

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

TRAIT_DECL = re.compile(r"(?m)^\s*trait\s+PkgOps\b")
IMPL_DECL = re.compile(r"(?m)^\s*impl\s+PkgOps\b")
USE_DECL = re.compile(r"\buse\s+PkgOps\s*;")


def unit_texts(root):
    base = os.path.join(root, PKG_DIR)
    out = {}
    if not os.path.isdir(base):
        return out
    for name in sorted(os.listdir(base)):
        if name.endswith(".ct"):
            out[name] = open(os.path.join(base, name), encoding="utf-8").read()
    return out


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

    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    seen = {}
    base = os.path.join(root, PKG_DIR)
    for name in sorted(os.listdir(base)):
        if not name.endswith(".ct"):
            continue
        unit = inv.parse_unit(root, os.path.join(PKG_DIR, name))
        for f in unit["functions"]:
            seen[f["name"]] = seen.get(f["name"], 0) + 1
    for name in METHODS:
        n = seen.get("pkgo_" + name, 0)
        if n != 1:
            errs.append("method %s: expected exactly one pkgo_%s definition, found %d"
                        % (name, name, n))
    # a leftover method call is the trap this ratchet exists for: the trait was
    # removed but a body still dispatches through `self->`.
    for name in METHODS:
        rx = re.compile(r"\b(?:self->|g_pkg\.)%s\s*\(" % re.escape(name))
        if rx.search(joined):
            errs.append("a body still calls the removed method %s via self/g_pkg" % name)
    return errs


def selftest():
    tmp = tempfile.mkdtemp(prefix="pkg-layout-")
    try:
        root = os.path.join(tmp, "tree")
        base = os.path.join(root, PKG_DIR)
        os.makedirs(base)
        clean = (
            "namespace tool::pkg;\n"
            "struct Pkg { int x; };\n"
            + "".join("static int pkgo_%s(struct Pkg *self);\n" % m for m in METHODS)
            + "".join("static int pkgo_%s(struct Pkg *self) { return 0; }\n" % m
                      for m in METHODS)
        )
        with open(os.path.join(base, "Pkg.h.ct"), "w", encoding="utf-8") as fh:
            fh.write(clean)
        bad = check(root)
        if bad:
            print("selftest: clean tree failed: %s" % bad[0])
            return 1
        # negative 1: the trait declaration is back
        p = os.path.join(base, "Pkg.h.ct")
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(clean.replace("namespace tool::pkg;",
                                   "namespace tool::pkg;\ntrait PkgOps { int f(); }"))
        if not check(root):
            print("selftest: a trait declaration was accepted")
            return 1
        # negative 2: the trait is gone but one body still dispatches through it
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(clean.replace("{ return 0; }", "{ return self->append_words(); }", 1))
        if not check(root):
            print("selftest: a leftover self->method call was accepted")
            return 1
        # negative 3: a method silently dropped
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(clean.replace("static int pkgo_append_words(struct Pkg *self) { return 0; }\n",
                                   ""))
        if not check(root):
            print("selftest: a dropped method was accepted")
            return 1
        print("selftest: 3 negatives red, clean tree green")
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
    print("pkg_layout: OK (PkgOps removed; 45 pkgo_* free functions in place)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
