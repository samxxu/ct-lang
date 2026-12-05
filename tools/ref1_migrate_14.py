#!/usr/bin/env python3
"""ref1_migrate_14.py - one-time REF-1 W6 physical 14-module migration.

Moves every `.ct` unit out of the stage directories (frontend/ backend/
runtime/ tool/) into the 14 module directories, rewrites every namespace and
qualified reference, merges the 19 `module.toml` declarations into 14, moves
`types.tsv` out of the compiler root, and updates the path tables of the
tools/tests that name source files.

The script is deterministic and asserts before writing; `git reset --hard`
plus `git checkout -- .` is the rollback (see docs/planning/ref1-w6d-rollback.md).
It is kept in the tree because PN-6 style migrations must be reproducible from
a script, not hand edits.
"""

import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CT = os.path.join(ROOT, "selfhost", "ct-ast")

# old directory -> target module
DIRS = {
    "frontend/parse": "grammar",
    "frontend/lex": "lex",
    "frontend/sym": "symbols",
    "frontend/type": "semantics",
    "backend/tir": "tir",
    "backend/verify": "tir",
    "backend/lir": "lir",
    "backend/emit": "emit",
    "runtime/arena": "ast",
    "runtime/text": "source",
    "tool/sh": "source",
    "tool/cache": "build",
    "tool/diag": "diag",
    "tool/pkg": "pkg",
    "tool/driver": "cli",
    # already at a target module directory
    "program": "program",
    "build": "build",
    "semantics": "semantics",
}
TARGETS = ["source", "lex", "ast", "grammar", "symbols", "semantics",
           "tir", "lir", "emit", "program", "build", "diag", "pkg", "cli"]
LEGACY = ["frontend", "backend", "runtime", "tool"]

# namespace prefix -> new prefix (ordered longest first by use of plain str)
NS = {
    "grammar::": "grammar::",
    "lex::": "lex::",
    "symbols::": "symbols::",
    "semantics::": "semantics::",
    "program::": "program::",
    "tir::": "tir::",
    "tir::": "tir::",
    "lir::": "lir::",
    "emit::": "emit::",
    "ast::": "ast::",
    "source::": "source::",
    "source::": "source::",
    "build::": "build::",
    "diag::": "diag::",
    "cli::": "cli::",
    "pkg::": "pkg::",
}

# relative path in tests/tools -> new relative path (same order)
PATHS = [
    ("frontend/parse", "grammar"),
    ("frontend/lex", "lex"),
    ("frontend/sym", "symbols"),
    ("frontend/type", "semantics"),
    ("backend/tir", "tir"),
    ("backend/verify", "tir"),
    ("backend/lir", "lir"),
    ("backend/emit", "emit"),
    ("runtime/arena", "ast"),
    ("runtime/text", "source"),
    ("tool/sh", "source"),
    ("tool/cache", "build"),
    ("tool/diag", "diag"),
    ("tool/pkg", "pkg"),
    ("tool/driver", "cli"),
]
# fully qualified generated C spellings
MANGLED = [
    ("frontend_parse_", "grammar_"),
    ("frontend_lex_", "lex_"),
    ("frontend_sym_", "symbols_"),
    ("frontend_type_", "semantics_"),
    ("backend_tir_", "tir_"),
    ("backend_verify_", "tir_"),
    ("backend_lir_", "lir_"),
    ("backend_emit_", "emit_"),
    ("runtime_arena_", "ast_"),
    ("runtime_text_", "source_"),
    ("tool_sh_", "source_"),
    ("tool_cache_", "build_"),
    ("tool_diag_", "diag_"),
    ("tool_pkg_", "pkg_"),
    ("tool_driver_", "cli_"),
]


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def write(path, text):
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def run(*args):
    subprocess.run(args, cwd=ROOT, check=True)


NS_TOKENS = [(k.rstrip(":"), v.rstrip(":")) for k, v in NS.items()]


def rewrite_ns(text):
    for old, new in NS_TOKENS:
        text = re.sub(r"(?<![A-Za-z0-9_])" + re.escape(old) + r"(?![A-Za-z0-9_])",
                      new, text)
    return text


def rewrite_paths(text):
    for old, new in PATHS:
        text = text.replace("selfhost/ct-ast/" + old, "selfhost/ct-ast/" + new)
        text = text.replace(old + "/", new + "/")
        text = text.replace(old + "\t", new + "\t")
        text = text.replace(old + "\n", new + "\n")
    for old, new in MANGLED:
        text = text.replace(old, new)
    return text


def parse_toml(path):
    """small module.toml reader (same syntax as tools/module_check.py)."""
    cfg = {}
    key = None
    pending = ""
    for raw in read(path).splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if pending:
            pending += " " + line
            if "]" in line:
                cfg[key] = arr(pending)
                pending = ""
            continue
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$", line)
        if not m:
            raise SystemExit("%s: bad line %r" % (path, raw))
        key = m.group(1)
        val = m.group(2).strip()
        if val.startswith("["):
            if "]" in val:
                cfg[key] = arr(val)
            else:
                pending = val
        elif val.startswith('"') and val.endswith('"'):
            cfg[key] = val[1:-1]
    if pending:
        raise SystemExit("%s: unterminated array" % path)
    return cfg


def arr(text):
    body = text.strip()[1:-1].strip()
    if not body:
        return []
    return [x.strip()[1:-1] for x in body.split(",") if x.strip()]


def uniq(seq):
    seen = set()
    out = []
    for x in seq:
        if x not in seen:
            seen.add(x)
            out.append(x)
    return out


def main():
    if subprocess.run(["git", "status", "--porcelain"], cwd=ROOT,
                      capture_output=True, text=True).stdout.strip():
        raise SystemExit("ref1_migrate_14: worktree is not clean")

    # 1. old declarations, merged per target module.
    old_cfg = {}
    for d in DIRS:
        p = os.path.join(CT, d, "module.toml")
        if not os.path.isfile(p):
            raise SystemExit("missing %s" % p)
        old_cfg[d] = parse_toml(p)
    merged = {t: {"types": [], "exports": [], "deps": [], "rows": []}
              for t in TARGETS}
    root_cfg_path = os.path.join(CT, "module.toml")
    if os.path.isfile(root_cfg_path):
        root_cfg = parse_toml(root_cfg_path)
        for k in ("types", "exports", "deps", "rows"):
            merged["cli"][k].extend(root_cfg.get(k, []))
    for d, cfg in old_cfg.items():
        t = DIRS[d]
        for k in ("types", "exports", "deps", "rows"):
            merged[t][k].extend(cfg.get(k, []))

    # 2. move the units (git mv keeps the rename in history).
    moved = []
    for d in DIRS:
        src_dir = os.path.join(CT, d)
        t = DIRS[d]
        if not os.path.isdir(src_dir) or d == t:
            continue
        os.makedirs(os.path.join(CT, t), exist_ok=True)
        for name in sorted(os.listdir(src_dir)):
            if not (name.endswith(".ct") or name.endswith(".shim.h")):
                continue
            src = os.path.join(src_dir, name)
            dst = os.path.join(CT, t, name)
            if os.path.exists(dst):
                raise SystemExit("collision: %s -> %s" % (src, dst))
            run("git", "mv", os.path.relpath(src, ROOT), os.path.relpath(dst, ROOT))
            moved.append((os.path.relpath(src, ROOT), os.path.relpath(dst, ROOT)))

    # 3. rewrite every namespace / qualified reference in the moved units and
    #    in the untouched units (an import or call may live outside a moved
    #    directory; only targets change, so a full pass is safe).
    for dirpath, dirnames, filenames in os.walk(CT):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith(".ct"):
                continue
            p = os.path.join(dirpath, name)
            text = read(p)
            new = rewrite_ns(text)
            if new != text:
                write(p, new)

    # 4. write the 14 merged declarations. `cli` also owns the root entry.
    for t in TARGETS:
        own = []
        d = os.path.join(CT, t)
        for name in sorted(os.listdir(d)):
            if name.endswith(".ct"):
                own.append(name)
        cfg = merged[t]
        lines = ['# REF-1 W6d: one module directory, one declaration (D-040 D2).',
                 'module = "%s"' % t,
                 'owns = [%s]' % ", ".join('"%s"' % x for x in own)]
        if t == "cli":
            lines.append('root = ["main.ct"]')
        lines.append('types = [%s]' % ", ".join('"%s"' % x for x in uniq(cfg["types"])))
        lines.append('exports = [%s]' % ", ".join('"%s"' % x for x in uniq(cfg["exports"])))
        deps = [x for x in uniq(cfg["deps"]) if x != t]
        lines.append('deps = [%s]' % ", ".join('"%s"' % x for x in deps))
        if cfg["rows"]:
            lines.append('rows = [%s]' % ", ".join('"%s"' % x for x in uniq(cfg["rows"])))
        write(os.path.join(d, "module.toml"), "\n".join(lines) + "\n")

    # remove the old declaration files and the now-empty stage directories
    for d in DIRS:
        if d == DIRS[d]:
            continue
        p = os.path.join(CT, d, "module.toml")
        if os.path.isfile(p):
            run("git", "rm", "-q", os.path.relpath(p, ROOT))
    root_toml = os.path.join(CT, "module.toml")
    if os.path.isfile(root_toml):
        run("git", "rm", "-q", os.path.relpath(root_toml, ROOT))
    for leg in LEGACY:
        p = os.path.join(CT, leg)
        if os.path.isdir(p):
            for dirpath, dirnames, filenames in os.walk(p, topdown=False):
                if not os.listdir(dirpath):
                    os.rmdir(dirpath)

    # 5. types.tsv leaves the compiler root (module_check --tree).
    old_tsv = os.path.join(CT, "types.tsv")
    new_tsv = os.path.join(ROOT, "selfhost", "types.tsv")
    if os.path.isfile(old_tsv):
        if os.path.exists(new_tsv):
            raise SystemExit("selfhost/types.tsv already exists")
        run("git", "mv", os.path.relpath(old_tsv, ROOT), os.path.relpath(new_tsv, ROOT))

    # 6. tool / test path tables, mangled names, and doc link destinations.
    skip = {".git", ".temp", "bootstrap", "battle", "node_modules"}
    for base, dirs, names in os.walk(ROOT):
        dirs[:] = sorted(d for d in dirs if d not in skip)
        for name in sorted(names):
            if not (name.endswith(".sh") or name.endswith(".py")
                    or name.endswith(".tsv") or name.endswith(".json")
                    or name.endswith(".txt") or name.endswith(".md")):
                continue
            p = os.path.join(base, name)
            rel = os.path.relpath(p, ROOT)
            if rel == os.path.join("tools", "ref1_migrate_14.py"):
                continue
            text = read(p)
            if name.endswith(".md"):
                # only rewrite link destinations, never prose
                new = re.sub(r"\]\(([^)]+)\)",
                             lambda m: "](" + rewrite_paths(m.group(1)) + ")",
                             text)
                new = new.replace("selfhost/ct-ast/types.tsv", "selfhost/types.tsv")
            else:
                new = rewrite_paths(text)
            if new != text:
                write(p, new)

    # 7. module_check learns the root entry (`root` key) instead of a root
    #    module.toml, so the tree has exactly 14 declarations.
    print("migrated %d units" % len(moved))
    return 0


if __name__ == "__main__":
    sys.exit(main())
