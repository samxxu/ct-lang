#!/usr/bin/env python3
"""pkg_layout_check.py - SH-126 B1 Pkg layout ratchet.

The package manager used to keep all 45 helpers in one namespace trait
(`trait PkgOps` + `impl PkgOps for Pkg`) because the emitter cannot spread one
struct's impl over several units. B1 removes the trait, moves the shared text
pool/state into the zero-dependency `PkgText` base, then peels the components
off in dependency order (`PkgMeta <- PkgStore <- PkgLock/PkgGit <- PkgInstall
<- Pkg` facade).

Checks (`--check`):

  * `trait PkgOps` / `impl PkgOps` / `use PkgOps` are gone from `pkg`;
  * every former method that still has a function body exists as a
    `pkgo_<name>` free function (one definition), and no body still calls
    `self-><method>(`; `seen_ensure` left this set in S10-1 (Vec::push);
  * each `EXPECT` unit exists, declares `pub struct <unit>`, owns exactly its
    listed functions and record types (`pub struct`), and imports only units
    its layer may depend on;
  * `PkgText` imports no `pkg` unit (zero-dependency base);
  * the single `pub struct Pkg g_pkg;` lives in `PkgText`; no other unit
    defines it;
  * the `pkg` import graph has no cycle.

`--selftest` builds a throwaway tree and requires seven negatives to turn
`--check` red while the clean split stays green.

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

PKG_DIR = os.path.join("selfhost", "ct-ast", "pkg")
HOST_UNIT = "Pkg.h.ct"

METHODS = [
    "append_words", "lock_reserve", "owned_alloc", "owned_grow", "owned_free",
    "text_grow", "text_begin", "text_cat", "text_quote", "text_dupn",
    "text_dup", "row", "text_fgets", "scrub", "git_diag",
    "recs_ensure", "read_manifest", "version_parse", "version_cmp",
    "range_match", "copy_file", "copy_tree", "dir_digest", "ensure_dir",
    "split_spec", "is_git_ref", "git_url", "git_name", "git_avail",
    "sh_quote", "sh_quote_flags", "git_run", "read_line_of", "git_pick_tag",
    "dep_name",
]

TEXT_FUNCS = [
    "pkg_text_printf", "pkg_text_setf", "pkg_pathf",
    "pkgo_append_words", "pkgo_owned_alloc", "pkgo_owned_grow",
    "pkgo_owned_free", "pkgo_text_grow", "pkgo_text_begin", "pkgo_text_cat",
    "pkgo_text_quote", "pkgo_text_dupn", "pkgo_text_dup", "pkgo_row",
    "pkgo_text_fgets",
]
META_FUNCS = [
    "pkg_read_meta", "pkg_read_identity", "pkg_identity_msg",
    "pkg_version_component_ok", "pkg_check_requires", "pkg_deps_ensure",
    "pkg_deps_free", "pkg_url_msg", "pkg_url_validate", "index_row_parse",
    "index_row_check", "index_legacy_msg", "pkg_index_lookup", "sha_hex_ok",
    "pkgo_read_manifest", "pkgo_version_parse", "pkgo_version_cmp",
    "pkgo_range_match", "pkgo_split_spec", "pkgo_is_git_ref", "pkgo_git_url",
    "pkgo_git_name", "pkgo_dep_name",
]
STORE_FUNCS = [
    "sha256_init", "sha256_block", "sha256_update", "sha256_final",
    "sha256_hex", "sha256_file", "sha_join", "sha_copy", "sha_paths_add",
    "sha_paths_free", "sha_collect", "sha_sort", "pkgo_copy_file",
    "pkgo_copy_tree", "pkgo_dir_digest", "pkgo_ensure_dir", "pkg_store_root",
    "pkg_store_dir", "pkg_store_pkgdir", "pkg_mkdirs", "pkg_identity_check",
    "pkg_store_commit",
]
LOCK_FUNCS = [
    "pkgo_lock_reserve", "pkg_lockrows_ensure", "pkg_lockparsed_ensure",
    "pkg_ptrrows_ensure", "pkgo_recs_ensure",
    "pkg_verify_lock", "pkg_lock_keep", "pkg_update", "pkg_update_v2",
    "pkg_verify", "pkg_verify_strict", "manifest_strict_default",
]
GIT_FUNCS = [
    "pkgo_git_diag", "pkgo_scrub", "pkgo_git_avail", "pkgo_sh_quote",
    "pkgo_sh_quote_flags", "pkgo_git_run", "pkgo_read_line_of",
    "pkgo_git_pick_tag",
]
# REF-3 O1: the ten installer free functions are methods of PkgInstall now;
# no `pkgo_<installer>` free function may come back.
INSTALL_METHODS = [
    "fetch_git", "get_git", "get_spec", "get_one", "remember_dep", "get",
    "install", "get_main", "install_main", "migrate",
]
INSTALL_FUNCS = []
FACADE_FUNCS = [
    "pkg_index_verify", "pkg_index_refresh", "ct_pkg_lock_roots",
    "ct_pkg_get", "ct_pkg_install", "ct_pkg_update", "ct_pkg_verify",
    "ct_pkg_migrate", "ct_index_verify", "ct_index_refresh",
]

# unit -> (own functions, own record types, allowed pkg imports)
EXPECT = {
    "PkgText.h.ct": (TEXT_FUNCS, ["PkgText", "Pkg", "PkgRec",
                                  "LockBuffer", "RecBuffer"], []),
    "PkgMeta.type.ct": (META_FUNCS, ["PkgMeta", "DepList", "IndexRow"],
                     ["PkgText", "PkgIndex"]),
    "PkgStore.type.ct": (STORE_FUNCS, ["PkgStore", "Sha256", "ShaPaths"],
                      ["PkgText", "PkgMeta"]),
    "PkgLock.type.ct": (LOCK_FUNCS, ["PkgLock", "LockRow", "LockParsedRow"],
                     ["PkgText", "PkgMeta", "PkgStore"]),
    "PkgGit.type.ct": (GIT_FUNCS, ["PkgGit"],
                    ["PkgText", "PkgMeta", "PkgStore"]),
    "PkgInstall.type.ct": (INSTALL_FUNCS,
                        ["PkgInstall", "PkgCache", "Fetched",
                         "GitFetcher", "InstallPlanner"],
                        ["PkgText", "PkgMeta", "PkgStore", "PkgLock", "PkgMigrateOps",
                         "PkgGit", "PkgIndex"]),
}

TRAIT_DECL = re.compile(r"(?m)^\s*trait\s+PkgOps\b")
IMPL_DECL = re.compile(r"(?m)^\s*impl\s+PkgOps\b")
USE_DECL = re.compile(r"\buse\s+PkgOps\s*;")
IMPORT_RX = re.compile(r"^\s*import\s+pkg::([A-Za-z0-9_]+)\s*;", re.M)


def unit_stem(name):
    for suffix in (".type.ct", ".trait.ct", ".h.ct", ".m.ct"):
        if name.endswith(suffix):
            return name[:-len(suffix)]
    return name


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


def find_cycle(edges):
    state = {}
    stack = []

    def dfs(node):
        state[node] = 1
        stack.append(node)
        for nxt in edges.get(node, []):
            if nxt not in edges:
                continue
            if state.get(nxt) == 1:
                return stack[stack.index(nxt):] + [nxt]
            if state.get(nxt) is None:
                got = dfs(nxt)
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


def inv_blank(text):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    return inv.blank(text)


def check(root):
    texts = unit_texts(root)
    errs = []
    if not texts:
        return ["%s: no .ct units found" % PKG_DIR]
    edges = {name: sorted(set(IMPORT_RX.findall(text))) for name, text in texts.items()}
    joined = "\n".join(texts.values())

    for rx, what in ((TRAIT_DECL, "trait PkgOps"),
                     (IMPL_DECL, "impl PkgOps"),
                     (USE_DECL, "use PkgOps")):
        if rx.search(joined):
            errs.append("%s is still declared in %s" % (what, PKG_DIR))

    units = functions_by_unit(root)
    seen, where, methods = {}, {}, {}
    for unit, info in units.items():
        for f in info["functions"]:
            if f.get("kind") == "method":
                key = (f.get("owner"), f["name"])
                methods[key] = methods.get(key, 0) + 1
            # REF-3c: a former free helper may now be a static method on an
            # explicit namespace; placement/count checks count both forms.
            seen[f["name"]] = seen.get(f["name"], 0) + 1
            where.setdefault(f["name"], []).append(unit)
    for name in METHODS:
        n = seen.get("pkgo_" + name, 0)
        if n != 1:
            errs.append("method %s: expected exactly one pkgo_%s definition, found %d"
                        % (name, name, n))
    for name in METHODS:
        if re.search(r"\b(?:self->|g_pkg\.)%s\s*\(" % re.escape(name), joined):
            errs.append("a body still calls the removed method %s via self/g_pkg" % name)
    # REF-3 O1: the installer's ten former free functions are methods of
    # PkgInstall; a free `pkgo_<name>` or a `g_pkg.<name>` call is red.
    for name in INSTALL_METHODS:
        if methods.get(("PkgInstall", name), 0) != 1:
            errs.append("installer method %s: expected exactly one PkgInstall method, found %d"
                        % (name, methods.get(("PkgInstall", name), 0)))
        if seen.get("pkgo_" + name, 0) != 0:
            errs.append("installer method %s: a free pkgo_%s definition came back" % (name, name))
        if re.search(r"\bg_pkg\.%s\s*\(" % re.escape(name), joined):
            errs.append("a body calls the installer method %s through g_pkg" % name)
    if not re.search(r"(?m)^impl\s+PkgInstallOps\s+for\s+PkgInstall\s*\{", texts.get("PkgInstall.type.ct", "")):
        errs.append("PkgInstall.type.ct has no `impl PkgInstallOps for PkgInstall`")

    # --- component placement ---
    for unit, (funcs, types, allowed) in EXPECT.items():
        if unit not in texts:
            errs.append("%s is missing: the component split needs this unit" % unit)
            continue
        text = texts[unit]
        if not re.search(r"(?m)^pub\s+struct\s+%s\s*\{" % re.escape(unit_stem(unit)), text):
            errs.append("%s declares no `pub struct %s`" % (unit, unit_stem(unit)))
        for t in types:
            if not re.search(r"(?m)^pub\s+struct\s+%s\s*\{" % re.escape(t), text):
                errs.append("%s: `pub struct %s` is missing" % (unit, t))
            for other, ot in texts.items():
                if other == unit:
                    continue
                if re.search(r"(?m)^\s*(?:pub\s+)?struct\s+%s\s*\{" % re.escape(t), ot):
                    errs.append("%s also defines struct %s (only %s may)" % (other, t, unit))
        for f in funcs:
            got = where.get(f, [])
            if got != [unit]:
                errs.append("%s: expected a single definition in %s, found %s"
                            % (f, unit, got or "none"))
        for dep in edges.get(unit, []):
            if dep not in allowed:
                errs.append("%s imports pkg::%s; allowed: %s"
                            % (unit, dep, ", ".join(allowed) or "none"))

    # g_pkg: one shared instance, in the base unit
    gpkg = [u for u, t in texts.items()
            if re.search(r"(?m)^\s*(?:pub\s+)?struct\s+Pkg\s+g_pkg\s*;", t)]
    if gpkg != ["PkgText.h.ct"]:
        errs.append("g_pkg must be defined once in PkgText.h.ct, found %s" % (gpkg or "none"))
    if re.search(r"(?m)^\s*static\s+struct\s+Pkg\s+g_pkg\s*;", joined):
        errs.append("a static g_pkg still shadows the shared instance")

    if HOST_UNIT not in texts:
        errs.append("%s is missing" % HOST_UNIT)
    else:
        for unit in EXPECT:
            if unit in texts and unit_stem(unit) not in edges.get(HOST_UNIT, []):
                errs.append("%s does not import pkg::%s" % (HOST_UNIT, unit_stem(unit)))

    # --- S10 (first slice): `seen` is a Vec, not a pointer/capacity triple;
    # REF-3 O1 M3 moved it from PkgText to InstallPlanner. ---
    itext = texts.get("PkgInstall.type.ct", "")
    if not re.search(r"struct\s+InstallPlanner\s*\{(?:[^}]*\n)*?\s*Vec<(?:const )?char\s*\*>\s+seen\s*;", itext, re.S):
        errs.append("S10: InstallPlanner must declare `Vec<char *> seen;`")
    ptext = texts.get("PkgText.h.ct", "")
    pcode = inv_blank(ptext)
    if re.search(r"(?m)^\s*Vec<(?:const )?char\s*\*>\s+seen\s*;", pcode):
        errs.append("S10: PkgText still declares `seen`; it belongs to the planner")
    for bad in (r"char\s*\*\*\s*seen\s*;", r"\bseencap\b", r"\bnseen\b"):
        if re.search(r"(?m)^\s*%s" % bad, pcode) or re.search(bad, pcode):
            errs.append("S10: PkgText still has a hand-written `seen` field (%s)" % bad)
    for unit in ("PkgLock.type.ct", "PkgInstall.type.ct", "PkgText.h.ct"):
        code = inv_blank(texts.get(unit, ""))
        for bad in (r"\bnseen\b", r"\bseencap\b"):
            if re.search(bad, code):
                errs.append("S10: %s still uses %s" % (unit, bad))
        if re.search(r"\.seen\s*\[", code):
            errs.append("S10: %s still indexes `seen[...]` instead of .get()" % unit)
    if "pkgo_seen_ensure" in seen:
        errs.append("S10: pkgo_seen_ensure must be replaced by Vec::push")

    cyc = find_cycle(edges)
    if cyc:
        errs.append("pkg import cycle: %s" % " -> ".join(cyc))
    return errs


def make_tree(root):
    base = os.path.join(root, PKG_DIR)
    os.makedirs(base)
    owned = set()
    for unit, (funcs, _types, _allowed) in EXPECT.items():
        owned.update(funcs)
    rest = ["pkgo_" + m for m in METHODS if "pkgo_" + m not in owned]
    host = ["namespace pkg;"]
    for unit in EXPECT:
        host.append("import pkg::%s;" % unit_stem(unit))
    host.append("import pkg::PkgIndex;")
    host += ["static int %s(struct Pkg *self);" % f for f in rest]
    host += ["static int %s(struct Pkg *self) { return 0; }" % f for f in rest]
    open(os.path.join(base, HOST_UNIT), "w", encoding="utf-8").write("\n".join(host) + "\n")

    for unit, (funcs, types, allowed) in EXPECT.items():
        if unit == "PkgInstall.type.ct":
            out = ["namespace pkg;"]
            out += ["import pkg::%s;" % d for d in allowed]
            out += ["import pkg::PkgIndex;"]
            out += ["pub struct PkgCache { int x; }",
                    "pub struct Fetched { int x; }",
                    "pub struct GitFetcher { int x; }",
                    "pub struct InstallPlanner {\n    Vec<char *> seen;\n    int x;\n}",
                    "pub trait PkgInstallOps {"]
            out += ["    int %s(void);" % m for m in INSTALL_METHODS]
            out += ["}",
                    "pub struct PkgInstall { int unused; } use PkgInstallOps;",
                    "impl PkgInstallOps for PkgInstall {"]
            out += ["    int %s(void) { return 0; }" % m for m in INSTALL_METHODS]
            out += ["}"]
            open(os.path.join(base, unit), "w", encoding="utf-8").write("\n".join(out) + "\n")
            continue
        out = ["namespace pkg;"]
        out += ["import pkg::%s;" % d for d in allowed]
        out.append("pub struct %s { int unused; }" % unit_stem(unit))
        for t in types:
            if t != unit_stem(unit):
                out.append("pub struct %s { int x; }" % t)
        if unit == "PkgText.h.ct":
            out.append("pub struct Pkg g_pkg;")
        out += ["pub int %s(struct Pkg *self);" % f for f in funcs]
        out += ["int %s(struct Pkg *self) { return 0; }" % f for f in funcs]
        open(os.path.join(base, unit), "w", encoding="utf-8").write("\n".join(out) + "\n")
    return base


def selftest():
    tmp = tempfile.mkdtemp(prefix="pkg-layout-")
    try:
        root = os.path.join(tmp, "tree")
        base = make_tree(root)
        if check(root):
            print("selftest: clean split failed: %s" % check(root)[0])
            return 1

        files = {name: open(os.path.join(base, name), encoding="utf-8").read()
                 for name in list(EXPECT) + [HOST_UNIT]}

        def write(name, text):
            open(os.path.join(base, name), "w", encoding="utf-8").write(text)

        def restore():
            for name, content in files.items():
                write(name, content)

        cases = [
            ("a trait declaration",
             lambda: write(HOST_UNIT, files[HOST_UNIT] +
                           "trait PkgOps { int f(); }\n")),
            ("a leftover self->method call",
             lambda: write(HOST_UNIT, files[HOST_UNIT] +
                           "static int probe(struct Pkg *self) { return self->lock_reserve(); }\n")),
            ("a dropped method",
             lambda: write("PkgInstall.type.ct", files["PkgInstall.type.ct"].replace(
                 "    int get_git(void) { return 0; }\n", ""))),
            ("a missing component unit",
             lambda: os.unlink(os.path.join(base, "PkgMeta.type.ct"))),
            ("a duplicated text body",
             lambda: write(HOST_UNIT, files[HOST_UNIT] +
                           "int pkg_pathf(struct Pkg *self) { return 0; }\n")),
            ("a pkg import cycle",
             lambda: write("PkgText.h.ct", "import pkg::PkgMeta;\n" +
                           files["PkgText.h.ct"])),
            ("a hand-written seen triple",
             lambda: write("PkgInstall.type.ct",
                           files["PkgInstall.type.ct"].replace(
                               "Vec<char *> seen;",
                               "char **seen; int seencap; int nseen;"))),
            ("a static g_pkg shadow",
             lambda: write(HOST_UNIT, files[HOST_UNIT] +
                           "static struct Pkg g_pkg;\n")),
            ("a reinstated installer free function",
             lambda: write("PkgInstall.type.ct", files["PkgInstall.type.ct"] +
                           "int pkgo_get_git(struct Pkg *self) { return 0; }\n")),
        ]
        for label, mutate in cases:
            restore()
            mutate()
            if not check(root):
                print("selftest: %s was accepted" % label)
                return 1
        restore()
        if check(root):
            print("selftest: restored tree still red: %s" % check(root)[0])
            return 1
        print("selftest: 9 negatives red, clean split green")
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
    print("pkg_layout: OK (%d components; PkgOps removed; %d pkgo_* definitions)"
          % (len(EXPECT), len(METHODS)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
