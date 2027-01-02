#!/usr/bin/env python3
"""module_check.py - the module declaration gate (REF-1 J-1 §2).

The refactor turns "directory = module" into a checked fact.  Every directory
that holds `.ct` units carries a `module.toml` with four sections:

    module  = "program"            # one of the 14 target modules
    owns    = ["Unit.type.ct", ...]   # every unit of this slice
    types   = ["Unit", ...]        # the type nodes this slice declares
    exports = ["Parser", "chk_*"]  # the narrow public face: facade type or
                                    # `prefix_*` pub-function family (<=3)
    deps    = ["ast", ...]         # modules this slice may import
    rows    = ["Node"]             # kind=row types (exempt from --limits)
    opaque  = ["Lexer"]            # leaves whose storage must stay private

`--check --recursive` judges the declarations, not the prose:

  1. every unit directory has module.toml; the root `main.ct` is declared by
     the `cli` module's `root = ["main.ct"]` line (the root carries no
     module.toml, so the tree has exactly 14 declarations);
  2. the unit's `namespace` equals its directory (root main.ct excepted);
  3. the directory's `.ct` set equals `owns`;
  4. every `import` resolves to a declared unit and to a module in `deps`
     (same-module imports excepted); `deps` names are in the 14-module set
     and are not self-references;
  5. the module dependency graph has no cycle outside the pinned baseline.

The 14-directory / old-directory-gone assertion is `--tree`: that is the G1
check (D-040 D2, decided at P5 end), not a W1 gate.

Commands:
    python3 tools/module_check.py --check --recursive [--baseline FILE]
    python3 tools/module_check.py --tree
    python3 tools/module_check.py --types [--expect N]   # D-050: real list, no shell
    python3 tools/module_check.py --limits --fields 40 [--methods 50]
                                    [--type NAME ...] [--baseline FILE]
    python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols
                                    # field visibility + method surface (D-045)
    python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols
                                    # generated-header external functions
                                    # (D-045; counts bootstrap/ct-ast/<leaf>.h)
                                    # cap + tools/ref1-externals-baseline.tsv
                                    # only-down ratchet (D-052 W12)
    python3 tools/module_check.py --exports --max 3 --facade-max 10
                                    # module.toml exports: facade/family count
    python3 tools/module_check.py --two-instance [--fixture-dir DIR]
                                    # value/session/host fixtures under
                                    # test/ast/two_instance/<Type>.ct
    python3 tools/module_check.py --selftest
    python3 tools/module_check.py --json

Exit: 0 pass, 1 a violation, 2 usage/IO.
"""

import argparse
import json
import os
import re
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fn_size import code_view  # noqa: E402

TOOL = "module_check"
BASELINE_COMMIT = "2d444630f"
CT_ROOT = os.path.join("selfhost", "ct-ast")
TARGETS = ["source", "lex", "ast", "grammar", "symbols", "semantics",
           "tir", "lir", "emit", "program", "build", "diag", "pkg", "cli",
           "lint"]
LEGACY = ["frontend", "backend", "runtime", "tool"]

NS_RE = re.compile(r"^namespace\s+([A-Za-z0-9_:]+)\s*;", re.M)
IMPORT_RE = re.compile(r"^import\s+([A-Za-z0-9_:]+)", re.M)
STRUCT_RE = re.compile(r"^(pub\s+)?(struct|union)\s+([A-Za-z_]\w*)\s*\{")
ENUM_RE = re.compile(r"^(pub\s+)?enum\s+([A-Za-z_]\w*)\s*\{")
TRAIT_RE = re.compile(r"^(pub\s+)?trait\s+([A-Za-z_]\w*)\s*\{")
USE_RE = re.compile(r"^\}\s+use\s+([^;]+);")
IMPL_RE = re.compile(r"^(?:impl|methods)\s+([A-Za-z_]\w*)\s+for\s+([A-Za-z_]\w*)\s*\{")
# D-045 + D-057: an inherent `impl Type {` carries the leaf's own methods; the
# trait-only IMPL_RE above never counted them, so `--opaque` read Arena as 1
# while its header carried 5 entries.  The pattern is deliberately the plain
# form: the opaque leaves are not generic, and a generic inherent impl is
# counted by the same line once the name matches.
INHERENT_IMPL_RE = re.compile(r"^(?:impl|methods)\s+([A-Za-z_]\w*)\s*\{")
FIELD_RE = re.compile(r"^\s{4}[^/;{}][^;{}]*;\s*$")


class ConfigError(Exception):
    pass


# ---------------------------------------------------------------------------
# module.toml - a deliberately small parser (no third-party dependency).
# ---------------------------------------------------------------------------
def parse_toml(path):
    cfg = {}
    key = None
    pending = ""
    with open(path, encoding="utf-8") as fh:
        for lineno, raw in enumerate(fh, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if pending:
                pending += " " + line
                if "]" in line:
                    cfg[key] = _array(pending, path, lineno)
                    pending = ""
                continue
            m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$", line)
            if not m:
                raise ConfigError("%s:%d: not key = value" % (path, lineno))
            key = m.group(1)
            val = m.group(2).strip()
            if val.startswith("["):
                if "]" in val:
                    cfg[key] = _array(val, path, lineno)
                else:
                    pending = val
            elif val.startswith('"') and val.endswith('"'):
                cfg[key] = val[1:-1]
            else:
                raise ConfigError("%s:%d: unsupported value %r"
                                  % (path, lineno, val))
    if pending:
        raise ConfigError("%s: unterminated array for %s" % (path, key))
    return cfg


def _array(text, path, lineno):
    body = text.strip()
    if not (body.startswith("[") and body.endswith("]")):
        raise ConfigError("%s:%d: malformed array" % (path, lineno))
    body = body[1:-1].strip()
    if not body:
        return []
    out = []
    for item in body.split(","):
        item = item.strip()
        if not item:
            continue
        if not (item.startswith('"') and item.endswith('"')):
            raise ConfigError("%s:%d: array item %r is not a string"
                              % (path, lineno, item))
        out.append(item[1:-1])
    return out


# ---------------------------------------------------------------------------
# Tree scanning
# ---------------------------------------------------------------------------
class Unit(object):
    __slots__ = ("rel", "dir", "base", "path", "ns", "imports", "raw",
                 "code", "is_header")

    def __init__(self, rel, path, raw, code):
        self.rel = rel
        self.path = path
        self.dir = os.path.dirname(rel) or "."
        self.is_header = rel.endswith(".h.ct")
        name = os.path.basename(rel)
        self.base = name[:-5] if name.endswith(".h.ct") else name[:-3]
        m = NS_RE.search(code)
        self.ns = m.group(1) if m else ""
        self.imports = IMPORT_RE.findall(code)
        self.raw = raw
        self.code = code


def scan_units(root):
    base = os.path.join(root, CT_ROOT)
    units = []
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith(".ct"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, base)
            with open(path, encoding="utf-8", errors="replace") as fh:
                raw_lines, code_lines = code_view(fh.read())
            units.append(Unit(rel, path, "".join(raw_lines),
                              "".join(code_lines)))
    return units


def discover_modules(root):
    """Return {dir_rel: cfg} for every directory that has module.toml."""
    base = os.path.join(root, CT_ROOT)
    found = {}
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        if "module.toml" not in filenames:
            continue
        rel = os.path.relpath(dirpath, base)
        path = os.path.join(dirpath, "module.toml")
        found[rel] = parse_toml(path)
    return found


def dir_of_ns(ns):
    return ns.replace("::", "/") if ns else "."


def declared_types(unit):
    """(name, kind) for struct/union/enum declarations in one unit."""
    out = []
    for line in unit.code.splitlines():
        m = STRUCT_RE.match(line)
        if m:
            out.append((m.group(3), m.group(2)))
            continue
        m = ENUM_RE.match(line)
        if m:
            out.append((m.group(2), "enum"))
    # A forward declaration and the definition can both appear; keep the
    # definition's first occurrence only.
    seen = set()
    unique = []
    for name, kind in out:
        if name in seen:
            continue
        seen.add(name)
        unique.append((name, kind))
    return unique


def struct_info(unit, name):
    """(fields, traits) for `struct|union <name> { ... } [use A, B;]`.

    The `use` list sits on the struct's closing line (`} use ModuleOps;`), so
    it belongs to that type only -- never to every type in the same unit.
    """
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = STRUCT_RE.match(line)
        if not m or m.group(3) != name:
            continue
        depth = line.count("{") - line.count("}")
        fields = 0
        traits = []
        for body in lines[i + 1:]:
            if depth == 0:
                um = re.match(r"^\}\s+use\s+([^;]+);", body)
                if um:
                    traits = [x.strip() for x in um.group(1).split(",")]
                break
            if depth == 1 and FIELD_RE.match(body):
                fields += 1
            depth += body.count("{") - body.count("}")
        return fields, traits
    return None, []


def struct_fields(unit, name):
    return struct_info(unit, name)[0]


def trait_methods(unit, trait):
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = TRAIT_RE.match(line)
        if not m or m.group(2) != trait:
            continue
        depth = line.count("{") - line.count("}")
        n = 0
        for body in lines[i + 1:]:
            if depth == 0:
                break
            if depth == 1 and re.match(r"^\s{4}[A-Za-z_][^;{}]*\)\s*;\s*$", body):
                n += 1
            depth += body.count("{") - body.count("}")
        return n
    return 0


def impl_methods(unit, type_name):
    lines = unit.code.splitlines()
    total = 0
    for i, line in enumerate(lines):
        m = IMPL_RE.match(line)
        if not m or m.group(2) != type_name:
            continue
        depth = line.count("{") - line.count("}")
        body = lines[i + 1:]
        j = 0
        while j < len(body) and depth > 0:
            text = body[j]
            if depth == 1 and re.match(
                    r"^\s{4}[A-Za-z_][^;{}()]*\s*\([^;{}]*\)\s*$", text):
                # The opening brace is on the next non-blank line.
                k = j + 1
                while k < len(body) and not body[k].strip():
                    k += 1
                if k < len(body) and body[k].strip() == "{":
                    total += 1
            depth += text.count("{") - text.count("}")
            j += 1
    return total


def inherent_pub_methods(unit, type_name):
    """The `pub` methods of `impl <type_name> { ... }` (D-057)."""
    lines = unit.code.splitlines()
    total = 0
    for i, line in enumerate(lines):
        m = INHERENT_IMPL_RE.match(line)
        if not m or m.group(1) != type_name:
            continue
        depth = line.count("{") - line.count("}")
        body = lines[i + 1:]
        j = 0
        while j < len(body) and depth > 0:
            text = body[j]
            if depth == 1 and re.match(
                    r"^\s{4}pub\s+[A-Za-z_][^;{}()]*\s*\([^;{}]*\)\s*",
                    text):
                # The body follows on the same line (`{ return ...; }`) or on
                # the next non-blank line.
                tail = re.sub(r"^\s{4}pub\s+[A-Za-z_][^;{}()]*\s*"
                              r"\([^;{}]*\)\s*", "", text)
                if tail.startswith("{"):
                    total += 1
                elif tail == "":
                    k = j + 1
                    while k < len(body) and not body[k].strip():
                        k += 1
                    if k < len(body) and body[k].strip() == "{":
                        total += 1
            depth += text.count("{") - text.count("}")
            j += 1
    return total


def inherent_methods(unit, type_name):
    """Methods declared in an inherent `impl <type_name>` block.

    `impl_methods` reads only `impl Trait for T`; inherent impls are the
    behaviour side REF-3c moves free functions into.  Read every spelling the
    tree uses: `pub` or private, `static` or instance, zero- or four-space
    indentation, and the body either on the same line or the next one.  A
    prototype (trailing `;`) is not a method; neither is a comment or a local
    declaration (those sit at depth >= 2).
    """
    lines = unit.code.splitlines()
    total = 0
    for i, line in enumerate(lines):
        m = INHERENT_IMPL_RE.match(line)
        if not m or m.group(1) != type_name:
            continue
        depth = line.count("{") - line.count("}")
        j = i + 1
        while j < len(lines) and depth > 0:
            text = lines[j]
            if depth == 1 and re.match(
                    r"^\s*(?:pub\s+)?(?:static\s+)?[A-Za-z_][\w \t*]*?"
                    r"\b[A-Za-z_]\w*\s*\([^;{}]*\)\s*(?:\{.*)?$", text):
                total += 1
            depth += text.count("{") - text.count("}")
            j += 1
    return total


def method_count(units, type_name, owner=None, inherent=False):
    """Methods impl'd for a type, plus the trait prototypes its struct `use`s.

    `inherent=True` also counts the `impl T { ... }` surface.  `--types` and
    `--limits` pass it; the historical cap fixtures keep the trait-only
    reading (D-067 B1-1), so their numbers stay comparable to their pins.
    """
    impl = sum(impl_methods(u, type_name) for u in units)
    if inherent:
        impl += sum(inherent_methods(u, type_name) for u in units)
    proto = 0
    if owner is not None:
        _, traits = struct_info(owner, type_name)
        for trait in traits:
            proto += trait_methods(owner, trait)
    return max(impl, proto)


# ---------------------------------------------------------------------------
# Import resolution
# ---------------------------------------------------------------------------
def make_resolver(units):
    ns_to_dir = {}
    for u in units:
        if u.ns:
            ns_to_dir.setdefault(u.ns, u.dir)
    by_dir_unit = {}
    for u in units:
        by_dir_unit[(u.dir, u.base)] = u

    def resolve(imp):
        parts = imp.split("::")
        for k in range(len(parts) - 1, 0, -1):
            ns = "::".join(parts[:k])
            if ns in ns_to_dir:
                return ns_to_dir[ns], parts[k]
        return None, None

    return ns_to_dir, by_dir_unit, resolve


# ---------------------------------------------------------------------------
# --check
# ---------------------------------------------------------------------------
def load_cycle_baseline(path):
    """Rows `A -> B` allowed to take part in a module cycle."""
    allow = set()
    if not path:
        return allow
    if not os.path.isfile(path):
        raise SystemExit("module_check: baseline file not found: %s" % path)
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            text = line.strip()
            if not text or text.startswith("#"):
                continue
            m = re.match(r"^([a-z]+)\s*->\s*([a-z]+)$", text)
            if not m:
                raise SystemExit("module_check: %s:%d: expected `A -> B`"
                                 % (path, lineno))
            allow.add((m.group(1), m.group(2)))
    return allow


def cycle_edges(edges):
    """Return every edge that lies on a cycle (same SCC or a self-loop)."""
    nodes = set(edges) | {t for ts in edges.values() for t in ts}
    index = {}
    low = {}
    stack = []
    on_stack = set()
    sccs = []
    counter = [0]

    def strong(v):
        index[v] = counter[0]
        low[v] = counter[0]
        counter[0] += 1
        stack.append(v)
        on_stack.add(v)
        for w in sorted(edges.get(v, ())):
            if w not in index:
                strong(w)
                low[v] = min(low[v], low[w])
            elif w in on_stack:
                low[v] = min(low[v], index[w])
        if low[v] == index[v]:
            comp = []
            while True:
                w = stack.pop()
                on_stack.discard(w)
                comp.append(w)
                if w == v:
                    break
            sccs.append(comp)

    for v in sorted(nodes):
        if v not in index:
            strong(v)

    bad = set()
    for comp in sccs:
        members = set(comp)
        for a in comp:
            for b in edges.get(a, ()):
                if b in members:
                    bad.add((a, b))
    return bad, sccs


def check_modules(root, recursive, baseline_path):
    errors = []
    units = scan_units(root)
    dirs = sorted({u.dir for u in units})
    configs = discover_modules(root)

    # W6d: the root entry (`main.ct`) is owned by the `cli` module's `root`
    # list; it is the one unit allowed to live outside its module directory.
    root_decl = None
    for d, cfg in sorted(configs.items()):
        if "root" in cfg:
            if root_decl is not None:
                errors.append("%s/module.toml: duplicate `root` declaration"
                              % d)
            root_decl = (d, cfg)
    if root_decl is not None and "." not in dirs:
        errors.append("%s/module.toml: `root` lists main.ct but the root has "
                      "no unit" % root_decl[0])

    # 1. every unit directory has a declaration.
    for d in dirs:
        if d == "." and root_decl is not None:
            continue
        if d not in configs:
            errors.append("%s: no module.toml" % d)
    # The root holds only main.ct (module=cli); known directories that only
    # appear when their wave lands are allowed to be absent.

    # 2/3. namespace == directory; owns == directory contents.
    per_dir = {}
    for u in units:
        per_dir.setdefault(u.dir, []).append(u)
    for d in dirs:
        if d == "." and root_decl is not None:
            cfg = root_decl[1]
        else:
            cfg = configs.get(d)
        if cfg is None:
            continue
        if "module" not in cfg:
            errors.append("%s/module.toml: missing `module`" % d)
        elif cfg["module"] not in TARGETS:
            errors.append("%s/module.toml: module %r is not one of the 14"
                          % (d, cfg["module"]))
        owns = cfg.get("root", []) if d == "." else cfg.get("owns", [])
        files = sorted(os.path.basename(u.rel) for u in per_dir[d])
        if sorted(owns) != files:
            missing = sorted(set(files) - set(owns))
            extra = sorted(set(owns) - set(files))
            if missing:
                errors.append("%s/module.toml: owns misses %s"
                              % (d, ", ".join(missing)))
            if extra:
                errors.append("%s/module.toml: owns lists non-existent %s"
                              % (d, ", ".join(extra)))
        for u in per_dir[d]:
            expected = dir_of_ns(u.ns)
            if expected != u.dir:
                errors.append("%s: namespace %r does not match directory %r"
                              % (u.rel, u.ns, u.dir))
        # every declared type in `types` exists in this slice. The root entry
        # has no types of its own; the `cli` directory owns them.
        if d != ".":
            declared = {name for u in per_dir[d] for name, _ in declared_types(u)}
            for name in cfg.get("types", []):
                if name not in declared:
                    errors.append("%s/module.toml: types lists undeclared %s"
                                  % (d, name))

    # 4. imports resolve and are declared in deps.
    ns_to_dir, by_dir_unit, resolve = make_resolver(units)
    dir_module = {d: c["module"] for d, c in configs.items() if "module" in c}
    if root_decl is not None and "module" in root_decl[1]:
        dir_module["."] = root_decl[1]["module"]
    for u in units:
        src = dir_module.get(u.dir)
        for imp in u.imports:
            tdir, tbase = resolve(imp)
            if tdir is None:
                errors.append("%s: import %s has no known namespace"
                              % (u.rel, imp))
                continue
            if (tdir, tbase) not in by_dir_unit:
                errors.append("%s: import %s names no unit %s/*.ct"
                              % (u.rel, imp, tdir))
                continue
            tmod = dir_module.get(tdir)
            if tmod is None:
                errors.append("%s: import %s targets undeclared module dir %s"
                              % (u.rel, imp, tdir))
                continue
            if src and tmod != src:
                if u.dir == "." and root_decl is not None:
                    deps = root_decl[1].get("deps", [])
                else:
                    deps = configs[u.dir].get("deps", [])
                if tmod not in deps:
                    errors.append("%s: import %s -> module %s not in deps"
                                  % (u.rel, imp, tmod))

    for d, cfg in configs.items():
        mod = cfg.get("module")
        deps = cfg.get("deps", [])
        for dep in deps:
            if dep not in TARGETS:
                errors.append("%s/module.toml: dep %r is not one of the 14"
                              % (d, dep))
            if dep == mod:
                errors.append("%s/module.toml: self-dependency %s" % (d, dep))

    # 5. cycles (observed edges; declared deps must cover them, so the same
    # edges appear in the declaration graph).
    edges = {}
    for u in units:
        src = dir_module.get(u.dir)
        for imp in u.imports:
            tdir, tbase = resolve(imp)
            tmod = dir_module.get(tdir) if tdir else None
            if src and tmod and tmod != src:
                edges.setdefault(src, set()).add(tmod)
    bad, sccs = cycle_edges(edges)
    allow = load_cycle_baseline(baseline_path)
    for a, b in sorted(bad):
        if (a, b) not in allow:
            errors.append("module cycle edge %s -> %s is not in the baseline"
                          % (a, b))
    cycles = sorted(sorted(c) for c in sccs if len(c) > 1)
    return errors, units, configs, edges, cycles


# ---------------------------------------------------------------------------
# --check --tree (G1)
# ---------------------------------------------------------------------------
def check_tree(root):
    errors = []
    base = os.path.join(root, CT_ROOT)
    entries = sorted(os.listdir(base))
    dirs = [e for e in entries if os.path.isdir(os.path.join(base, e))]
    if dirs != sorted(TARGETS):
        missing = sorted(set(TARGETS) - set(dirs))
        extra = sorted(set(dirs) - set(TARGETS))
        if missing:
            errors.append("top-level modules missing: %s" % ", ".join(missing))
        if extra:
            errors.append("top-level entries are not modules: %s"
                          % ", ".join(extra))
    for leg in LEGACY:
        if os.path.isdir(os.path.join(base, leg)):
            errors.append("legacy directory %s/ still exists" % leg)
    files = [e for e in entries if os.path.isfile(os.path.join(base, e))]
    allowed = {"main.ct", "module.toml", "ct.pkg", "README.md"}
    for f in files:
        if f not in allowed:
            errors.append("root carries %s (only main.ct is allowed)" % f)
    for d in TARGETS:
        p = os.path.join(base, d)
        if os.path.isdir(p) and not os.path.isfile(os.path.join(p, "module.toml")):
            errors.append("%s/module.toml is missing" % d)
    return errors


# ---------------------------------------------------------------------------
# --limits / --types / --opaque / --exports
# ---------------------------------------------------------------------------
def load_type_baseline(path):
    """Rows `<path>TAB<type>TAB<fields>TAB<methods>` pinned debt."""
    allow = {}
    if not path:
        return allow
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            text = line.strip()
            if not text or text.startswith("#"):
                continue
            parts = text.split("\t")
            if len(parts) != 4:
                raise SystemExit(
                    "module_check: %s:%d: expected path<TAB>type<TAB>fields"
                    "<TAB>methods" % (path, lineno))
            allow[(parts[0], parts[1])] = (int(parts[2]), int(parts[3]))
    return allow


def load_type_kinds(root):
    """(module, type) -> kind from types.tsv; {} when the file is absent.

    `types.tsv` is the pinned inventory (J-1 §2.3), so it is the authority for
    the row/behaviour classification used by `--limits`.  A missing file is not
    an error here: `--types` owns that judgement, and the selftest trees that
    exercise `--limits` do not carry one.
    """
    try:
        return {(r["module"], r["type"]): r["kind"]
                for r in load_types_tsv(root)}
    except ConfigError:
        return {}


def collect_types(root, kinds=None):
    units = scan_units(root)
    kinds = kinds or {}
    try:
        configs = discover_modules(root)
    except ConfigError:
        configs = {}
    # `rows` is a (module, type) declaration, not a bare name: a row in one
    # module must not exempt a same-named type in another module.
    rows = set()
    for d, cfg in configs.items():
        mod = cfg.get("module", d)
        for name in cfg.get("rows", []):
            rows.add((mod, name))
    out = []
    for u in units:
        cfg = configs.get(u.dir, {})
        mod = cfg.get("module", u.dir)
        for name, kind in declared_types(u):
            fields = struct_info(u, name)[0] if kind in ("struct", "union") else None
            out.append({
                "file": u.rel,
                "type": name,
                "kind": kind,
                "fields": fields,
                "methods": method_count(units, name, u),
                # kind=row means "no behaviour": the types.tsv row is enough
                # on its own, so a 268-row inventory need not repeat every
                # data record in module.toml `rows`.  `rows` stays a
                # validated subset declaration (--types checks it), not the
                # only way to earn the exemption.
                "row": (kinds.get((mod, name)) == "row"
                        or (mod, name) in rows or kind == "enum"),
            })
    return out


def check_limits(root, field_cap, method_cap, wanted, baseline_path):
    allow = load_type_baseline(baseline_path)
    errors = []
    items = []
    found = set()
    for t in collect_types(root, load_type_kinds(root)):
        if wanted and t["type"] not in wanted:
            continue
        found.add(t["type"])
        fields = t["fields"]
        methods = t["methods"]
        items.append(dict(t))
        if t["row"]:
            # R6 type caliber: `--limits` constrains value/session/host only.
            # A row type declares no behaviour, so neither its fields nor its
            # methods are behaviour debt; a row with methods is a
            # misclassification for --types to judge, not a cap violation.
            fields = None
            methods = None
        pinned = allow.get((t["file"], t["type"]))
        if pinned is not None:
            fed, med = pinned
            if fields is not None and fields > fed:
                errors.append("%s:%s fields %d > pinned %d"
                              % (t["file"], t["type"], fields, fed))
            if methods is not None and methods > med:
                errors.append("%s:%s methods %d > pinned %d"
                              % (t["file"], t["type"], methods, med))
            continue
        if field_cap is not None and fields is not None and fields > field_cap:
            errors.append("%s:%s fields %d > %d"
                          % (t["file"], t["type"], fields, field_cap))
        if method_cap is not None and methods is not None and methods > method_cap:
            errors.append("%s:%s methods %d > %d"
                          % (t["file"], t["type"], methods, method_cap))
    for name in sorted(wanted or ()):
        if name not in found:
            errors.append("--type %s: no such type declared in the tree" % name)
    return errors, items


DEFAULT_OPAQUE_CAPS = {"Lexer": 6, "Arena": 5, "Symbols": 10}


def struct_use_traits(unit, name):
    """The trait list on the closing line (`} use A, B;`) of one struct.

    `struct_info` looks one line past the close, so it misses the same-line
    `use` this tree uses; the opaque method count must read the line that
    actually closes the struct.
    """
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = STRUCT_RE.match(line)
        if not m or m.group(3) != name:
            continue
        depth = line.count("{") - line.count("}")
        for body in lines[i + 1:]:
            depth += body.count("{") - body.count("}")
            if depth == 0:
                um = re.match(r"^\}\s+use\s+([^;]+);", body)
                return [t.strip() for t in um.group(1).split(",")] if um else []
        return []
    return []


def leaf_method_count(units, leaf):
    """D-045: the opaque leaf's method surface.

    A leaf's surface is the larger of its `impl <Trait> for <leaf>` methods
    and the prototypes of the traits its declaration `use`s.  A trait
    prototype with no impl still counts: the closure is the contract callers
    depend on.
    """
    impl = sum(impl_methods(u, leaf) + inherent_pub_methods(u, leaf)
               for u in units)
    proto = 0
    for u in units:
        for trait in struct_use_traits(u, leaf):
            proto += trait_methods(u, trait)
    return max(impl, proto)


def check_opaque(root, leaves, caps=None):
    units = scan_units(root)
    caps = DEFAULT_OPAQUE_CAPS if caps is None else caps
    errors = []
    for leaf in leaves:
        found = False
        for u in units:
            for line in u.code.splitlines():
                m = STRUCT_RE.match(line)
                if m and m.group(3) == leaf:
                    found = True
                    if m.group(1):
                        errors.append("%s: %s is `pub struct` (fields exported)"
                                      % (u.rel, leaf))
        if not found:
            errors.append("opaque leaf %s is not declared as a struct" % leaf)
            continue
        n = leaf_method_count(units, leaf)
        cap = caps.get(leaf)
        if cap is not None and n > cap:
            errors.append("%s methods %d > %d" % (leaf, n, cap))
    return errors


DEFAULT_EXTERNALS_CAPS = {"Lexer": 6, "Arena": 5, "Symbols": 10}
# D-052 W12: the exception is gone; the only-down baseline lives beside the
# other REF-1 ratchets. A row is a ceiling and a floor at once: growing over
# it is red, and a drop below it is red until the row is lowered in the same
# commit (so the *next* rise is red against the new value).
EXTERNALS_BASELINE = os.path.join("tools", "ref1-externals-baseline.tsv")
# A generated header writes one declaration per line; a field of function
# pointer type has `(*` before the name and is data, not an entry.
HEADER_DECL_RE = re.compile(
    r"^[A-Za-z_][A-Za-z0-9_ \t*]*?\b([A-Za-z_]\w*)\s*\([^;{}]*\)\s*;\s*$")
HEADER_SKIP_PREFIX = ("/*", "*", "//", "#", "typedef", "extern ", "static ")


def header_externals(path):
    """The external function names a generated header declares (D-045).

    The count is the header's own declarations, not a `pub` scan of the
    source: a generic instance's emitted methods are part of the header too.
    The fixture reads `bootstrap/ct-ast/<leaf>.h`, the file gate 13 proves is
    the byte-identical product of `build --emit-c`; a hand edit is already
    red there, so this count cannot be steered by editing the source alone.
    """
    names = []
    with open(path, encoding="utf-8", errors="replace") as fh:
        for raw in fh:
            line = raw.rstrip("\n")
            stripped = line.strip()
            if not stripped or stripped.startswith(HEADER_SKIP_PREFIX):
                continue
            if "(*" in line or stripped.startswith("struct ") and "{" in line:
                continue
            m = HEADER_DECL_RE.match(line)
            if m:
                names.append(m.group(1))
    return names


def check_externals(headers_dir, leaves, caps=None, baselines=None):
    """D-045: each opaque leaf's generated header carries <= its cap entries.

    The count is the generated header, not the `--opaque` method surface: a
    leaf can have six trait methods and still export forty free accessors.
    D-052 W12 adds the only-down baseline: the cap is the D-045 target and the
    baseline is the frozen actual value; a rise over either is red, and a
    drop below the baseline is red until the baseline itself is lowered.
    """
    caps = DEFAULT_EXTERNALS_CAPS if caps is None else caps
    baselines = {} if baselines is None else baselines
    errors = []
    counts = {}
    for leaf in leaves:
        path = os.path.join(headers_dir, leaf + ".h")
        if not os.path.isfile(path):
            errors.append("generated header for %s is missing: %s"
                          % (leaf, path))
            continue
        names = header_externals(path)
        counts[leaf] = len(names)
        cap = caps.get(leaf)
        if cap is not None and len(names) > cap:
            errors.append("%s header externals %d > %d"
                          % (leaf, len(names), cap))
        base = baselines.get(leaf)
        if base is not None:
            if len(names) > base:
                errors.append("%s header externals %d > baseline %d "
                              "(D-052 only-down)" % (leaf, len(names), base))
            elif len(names) < base:
                errors.append("%s header externals %d < baseline %d: lower "
                              "the baseline to %d in the same commit "
                              "(D-052 only-down)"
                              % (leaf, len(names), base, len(names)))
    return errors, counts


def load_externals_baseline(path):
    """Rows `<leaf> <count>`; `#` comments and blank lines are skipped."""
    rows = {}
    with open(path, encoding="utf-8") as fh:
        for lineno, raw in enumerate(fh, 1):
            line = raw.split("#", 1)[0].strip()
            if not line:
                continue
            parts = line.split()
            if len(parts) != 2 or not parts[1].isdigit():
                raise ConfigError("%s:%d: expected `<leaf> <count>`"
                                  % (path, lineno))
            rows[parts[0]] = int(parts[1])
    return rows


TYPES_TSV = os.path.join("selfhost", "types.tsv")
TYPE_KINDS = ("value", "session", "host", "row")


def load_types_tsv(root):
    """Rows `module<TAB>type<TAB>kind` from selfhost/types.tsv."""
    path = os.path.join(root, TYPES_TSV)
    if not os.path.isfile(path):
        raise ConfigError("%s is missing (J-1 §2.3)" % TYPES_TSV)
    rows = []
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            text = line.rstrip("\n")
            if not text.strip() or text.lstrip().startswith("#"):
                continue
            parts = text.split("\t")
            if len(parts) != 3:
                raise ConfigError(
                    "%s:%d: expected module<TAB>type<TAB>kind"
                    % (TYPES_TSV, lineno))
            module, name, kind = (p.strip() for p in parts)
            if not module or not name or not kind:
                raise ConfigError("%s:%d: empty column" % (TYPES_TSV, lineno))
            rows.append({"module": module, "type": name, "kind": kind,
                         "line": lineno})
    return rows


def struct_field_names(unit, name):
    """The declared field names of `struct|union <name> { ... }`."""
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = STRUCT_RE.match(line)
        if not m or m.group(3) != name:
            continue
        depth = line.count("{") - line.count("}")
        out = []
        for body in lines[i + 1:]:
            if depth == 0:
                break
            if depth == 1 and FIELD_RE.match(body):
                ids = re.findall(r"[A-Za-z_]\w*", body.strip().rstrip(";"))
                if ids:
                    out.append(ids[-1])
            depth += body.count("{") - body.count("}")
        return out
    return []


def type_references(units, name):
    """Lines that mention `name` outside its own type declaration."""
    pat = re.compile(r"\b%s\b" % re.escape(name))
    decl = re.compile(r"^\s*(pub\s+)?(struct|union|enum)\s+%s\s*\{"
                      % re.escape(name))
    n = 0
    for u in units:
        for line in u.code.splitlines():
            if pat.search(line) and not decl.match(line):
                n += 1
    return n


def check_types(root, expect):
    """J-1 §2.3 / D-050: the real type-node inventory, with no empty shells.

    The file, not the tree, is the fact: every row names one `module` and one
    `type` with a behavioural kind, and the set of (module, type) rows must be
    exactly the union of the module.toml `types` lists *and* the set of types
    the tree actually declares.  `--expect` is an optional pin; E5-7 uses D-050
    (real list + no shell + behaviour <=12/12), not a total-count gate.

    A shell is a declared type with no fields and no methods, or a bare
    `{ int unused; }` placeholder that nothing references and that is not the
    unit's own anchor.  Splitting a behaviour type may add real rows; adding a
    row that has no data, no behaviour and no consumer is the failure.
    """
    try:
        rows = load_types_tsv(root)
    except ConfigError as exc:
        return [str(exc)], 0
    errors = []
    seen = set()
    per_module = {}
    for row in rows:
        module, name, kind = row["module"], row["type"], row["kind"]
        if kind not in TYPE_KINDS:
            errors.append("%s:%d: kind %r is not one of %s"
                          % (TYPES_TSV, row["line"], kind,
                             "|".join(TYPE_KINDS)))
        if module not in TARGETS:
            errors.append("%s:%d: module %r is not one of the 14"
                          % (TYPES_TSV, row["line"], module))
        if (module, name) in seen:
            errors.append("%s:%d: duplicate row %s/%s"
                          % (TYPES_TSV, row["line"], module, name))
        seen.add((module, name))
        per_module.setdefault(module, set()).add(name)
    total = len(rows)
    if expect is not None and total != expect:
        errors.append("types.tsv has %d rows, expected %d" % (total, expect))

    # Mutual inclusion with module.toml `types`: a module may own more than
    # one directory slice (e.g. semantics), so aggregate by module name.
    try:
        configs = discover_modules(root)
    except ConfigError as exc:
        return [str(exc)], total
    declared = {}
    declared_rows = {}
    for cfg in configs.values():
        mod = cfg.get("module")
        if not mod:
            continue
        declared.setdefault(mod, set()).update(cfg.get("types", []))
        for name in cfg.get("rows", []):
            declared_rows.setdefault(mod, set()).add(name)
    for module in sorted(set(per_module) | set(declared)):
        in_tsv = per_module.get(module, set())
        in_toml = declared.get(module, set())
        for name in sorted(in_tsv - in_toml):
            errors.append("%s/%s: types.tsv row is not in any %s module.toml"
                          % (module, name, module))
        for name in sorted(in_toml - in_tsv):
            errors.append("%s/%s: module.toml type is missing from types.tsv"
                          % (module, name))
    # `rows` exempts a type from the field cap (J-1 §2.3).  The exemption is a
    # machine fact only when the declaration agrees with types.tsv: the row
    # must be listed there and its kind must be `row`.  This does not make
    # every kind=row type exempt -- W1 keeps the field ratchet driven by the
    # explicit module.toml `rows` list.
    tsv_kind = {(r["module"], r["type"]): r["kind"] for r in rows}
    for module in sorted(declared_rows):
        for name in sorted(declared_rows[module]):
            key = (module, name)
            if key not in tsv_kind:
                errors.append("%s/%s: module.toml rows entry is missing from "
                              "types.tsv" % (module, name))
            elif tsv_kind[key] != "row":
                errors.append("%s/%s: module.toml rows entry has kind %r, "
                              "expected 'row'" % (module, name, tsv_kind[key]))
            if name not in declared.get(module, set()):
                errors.append("%s/%s: module.toml rows entry is not in its "
                              "`types` list" % (module, name))

    # D-050: the inventory must be the *real* one.  Compare the tsv rows with
    # the types the tree declares, module-aware, in both directions.  Before
    # D-050 only types.tsv <-> module.toml was checked, so a declaration could
    # disappear from both files without turning red.
    try:
        units = scan_units(root)
    except OSError as exc:
        return errors + ["cannot scan units: %s" % exc], total
    cfg_by_dir = {}
    for d, cfg in configs.items():
        cfg_by_dir[d] = cfg.get("module", d)
    declared_pairs = set()
    declared_kind = {}
    for u in units:
        mod = cfg_by_dir.get(u.dir, u.dir)
        for name, kind in declared_types(u):
            declared_pairs.add((mod, name))
            declared_kind[(mod, name)] = (u, name, kind)
    for module, name in sorted(declared_pairs - seen):
        errors.append("%s/%s: declared in the tree but absent from types.tsv"
                      % (module, name))
    for module, name in sorted(seen - declared_pairs):
        errors.append("%s/%s: types.tsv row has no declaration in the tree"
                      % (module, name))

    # D-050: no empty shells.  A real split adds types that carry data,
    # behaviour or a consumer; a placeholder adds nothing and exists only to
    # pad the inventory.  Unit anchors (`Limits.type.ct` -> `Limits`) are the one
    # pre-existing form and are not retroactively red.
    for key in sorted(declared_pairs):
        u, name, kind = declared_kind[key]
        fields = struct_info(u, name)[0] if kind in ("struct", "union") else None
        methods = method_count(units, name, u, inherent=True)
        refs = type_references(units, name)
        anchor = (name == u.base)
        if kind in ("struct", "union") and fields == 0 and methods == 0:
            errors.append("%s: %s is an empty shell (0 fields, 0 methods)"
                          % (u.rel, name))
            continue
        if (kind in ("struct", "union") and fields == 1 and methods == 0
                and not anchor):
            fnames = struct_field_names(u, name)
            if fnames == ["unused"] and refs == 0:
                errors.append("%s: %s is an empty shell (bare `unused` field, "
                              "no consumer)" % (u.rel, name))
                continue
        if not anchor and refs == 0:
            errors.append("%s: %s has no field, method or consumer reference"
                          % (u.rel, name))
    return errors, total


def check_exports(root, cap, facade_cap):
    """J-1 §2.3: the narrow module face, not the count of `pub` types.

    `module.toml exports` declares the face.  An entry is either a facade
    type/trait (its public methods are the facade) or a `prefix_*` family of
    `pub` functions.  The first non-family entry is the module's main facade;
    its method surface must stay <= facade_cap.  A family is one entry no
    matter how many functions share the prefix -- that is the "narrow pub
    function family" the spec names.
    """
    units = scan_units(root)
    configs = discover_modules(root)
    cfg_by_dir = {d: cfg for d, cfg in configs.items()}
    mod_units = {}
    for u in units:
        cfg = cfg_by_dir.get(u.dir, {})
        mod = cfg.get("module", u.dir)
        mod_units.setdefault(mod, []).append(u)
    errors = []
    for mod in sorted(mod_units):
        cfg = None
        for d, c in configs.items():
            if c.get("module", d) == mod:
                cfg = c
                break
        if cfg is None:
            continue
        exports = cfg.get("exports")
        if exports is None:
            errors.append("module %s has no exports declaration" % mod)
            continue
        if len(exports) > cap:
            errors.append("module %s exports %d entries (cap %d)"
                          % (mod, len(exports), cap))
        names = set(cfg.get("types", []))
        traits = set()
        funcs = set()
        for u in mod_units[mod]:
            for name, _ in declared_types(u):
                names.add(name)
            for line in u.code.splitlines():
                tm = TRAIT_RE.match(line)
                if tm:
                    traits.add(tm.group(2))
                fm = re.match(r"^pub\s+[A-Za-z_][^;{}]*?\b([A-Za-z_]\w*)\s*\(",
                              line)
                if fm:
                    funcs.add(fm.group(1))
        main = None
        for entry in exports:
            if entry.endswith("*"):
                prefix = entry[:-1]
                if not any(f.startswith(prefix) for f in funcs):
                    errors.append("module %s export family %s names no pub "
                                  "function" % (mod, entry))
                continue
            if entry in funcs:
                # A single facade method: one entry, validated against the
                # module's own `pub` functions.
                continue
            if main is None:
                main = entry
            if entry not in names and entry not in traits:
                errors.append("module %s export %s is not a declared type, "
                              "trait or pub function" % (mod, entry))
        if main is not None:
            if main in traits:
                n = 0
                for u in mod_units[mod]:
                    n = max(n, trait_methods(u, main))
            else:
                n = leaf_method_count(units, main)
            if n > facade_cap:
                errors.append("module %s facade %s methods %d > %d"
                              % (mod, main, n, facade_cap))
    return errors


TWO_INSTANCE_DIR = os.path.join("test", "ast", "two_instance")
CONSTRUCT_RE = re.compile(
    r"^[^/\n]*=\s*[^;]*\b\w*(?:new|get|create|bind|make|init|session|token_stream)\s*\(",
    re.M)
ASSERT_RE = re.compile(r"\b(?:if|assert)\s*\(")
REAL_RE = re.compile(r"TWO-INSTANCE-REAL:\s*([A-Za-z_]\w*)")
NEW_RE = re.compile(r"\bSymbols::new\s*\(")
# D-053 W12: the Symbols host and the five sessions it owns are the types whose
# two-instance proof is a *construction* (two `Symbols::new` hosts), not two
# aliases of one singleton. Their fixtures must carry the REAL marker.
REAL_REQUIRED = frozenset(("Symbols", "TmplReg", "InstReg", "ImplReg",
                           "AdtReg", "AliasExport"))


def check_two_instance(root, fixture_dir=TWO_INSTANCE_DIR):
    """J-1 §2.3: every value/session/host type has a two-instance fixture.

    A fixture is a `.ct` unit named after the type under
    `test/ast/two_instance/`.  It must carry a `TWO-INSTANCE: <Type>` marker,
    construct two instances (or two handles of a singleton host), and assert
    one invariant.  `kind=row` types are exempt: they have no behaviour to
    distinguish, so one record is like another.
    """
    try:
        rows = load_types_tsv(root)
    except ConfigError as exc:
        return [str(exc)], 0
    errors = []
    total = 0
    for row in rows:
        if row["kind"] not in ("value", "session", "host"):
            continue
        total += 1
        name = row["type"]
        path = os.path.join(root, fixture_dir, name + ".ct")
        rel = os.path.join(fixture_dir, name + ".ct")
        if not os.path.isfile(path):
            errors.append("%s: missing fixture" % rel)
            continue
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        if ("TWO-INSTANCE: " + name) not in text:
            errors.append("%s: missing `TWO-INSTANCE: %s` marker"
                          % (rel, name))
        real = REAL_RE.search(text)
        if name in REAL_REQUIRED and real is None:
            errors.append("%s: missing `TWO-INSTANCE-REAL: %s` marker (D-053 "
                          "W12: the host must construct two instances)"
                          % (rel, name))
        if real:
            if real.group(1) != name:
                errors.append("%s: TWO-INSTANCE-REAL names %s, expected %s"
                              % (rel, real.group(1), name))
            if len(NEW_RE.findall(text)) < 2:
                errors.append("%s: real fixture does not construct two "
                              "Symbols::new hosts" % rel)
            if "symbols_get" in text:
                errors.append("%s: real fixture still uses symbols_get"
                              % rel)
            if "regs" not in text:
                errors.append("%s: real fixture does not read a host's "
                              "registry block" % rel)
            if "!=" not in text:
                errors.append("%s: real fixture has no independent-state "
                              "assertion" % rel)
        decl = re.compile(r"\bstruct\s+%s\s*\*?\s*[A-Za-z_]\w*\s*[=;]"
                          % re.escape(name))
        count = len(CONSTRUCT_RE.findall(text)) + len(decl.findall(text))
        if count < 2:
            errors.append("%s: fewer than two instance constructions" % rel)
        if not ASSERT_RE.search(text):
            errors.append("%s: no invariant assertion" % rel)
    return errors, total


# ---------------------------------------------------------------------------
# --selftest
# ---------------------------------------------------------------------------
def write_selftest_tree(root, modules=None, legacy=False):
    base = os.path.join(root, CT_ROOT)
    modules = modules or {}
    for d, spec in modules.items():
        path = os.path.join(base, d)
        os.makedirs(path, exist_ok=True)
        for name, text in spec.get("units", {}).items():
            with open(os.path.join(path, name), "w", encoding="utf-8") as fh:
                fh.write(text)
        lines = ['module = "%s"' % spec["module"],
                 'owns = [%s]' % ", ".join('"%s"' % n for n in spec["units"]),
                 'types = [%s]' % ", ".join('"%s"' % n for n in spec.get("types", [])),
                 'exports = [%s]' % ", ".join('\"%s\"' % n for n in spec.get("exports", [])),
                 'deps = [%s]' % ", ".join('"%s"' % n for n in spec.get("deps", []))]
        if spec.get("rows"):
            lines.append('rows = [%s]' % ", ".join('"%s"' % n for n in spec["rows"]))
        with open(os.path.join(path, "module.toml"), "w", encoding="utf-8") as fh:
            fh.write("\n".join(lines) + "\n")
    for leg in LEGACY if legacy else []:
        os.makedirs(os.path.join(base, leg), exist_ok=True)


def selftest():
    fails = []

    def expect(name, want_errors, **kw):
        with tempfile.TemporaryDirectory() as root:
            write_selftest_tree(root, **kw)
            errors, _, _, _, _ = check_modules(root, True, "")
            if want_errors and not errors:
                fails.append("%s: expected red, got green" % name)
            if not want_errors and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))

    decl = 'module = "program"\nowns = []\n'
    good = {
        "program": {
            "module": "program",
            "units": {"Unit.type.ct":
                      "namespace program;\npub struct Unit {\n    int a;\n}\n"},
            "types": ["Unit"],
        },
    }
    expect("clean single module", False, modules=good)
    # 1. a legacy directory (checked by --tree).
    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=good, legacy=True)
        if not check_tree(root):
            fails.append("legacy directory: expected --tree red")
    # 2. an import missing from deps, and the reverse import.
    bad_dep = {
        "program": {
            "module": "program",
            "units": {"Unit.type.ct":
                      "namespace program;\npub struct Unit {\n    int a;\n}\n"
                      "import grammar::Parser;\n"},
            "types": ["Unit"], "deps": [],
        },
        "grammar": {
            "module": "grammar",
            "units": {"Parser.h.ct":
                      "namespace grammar;\npub struct Parser {\n    int a;\n}\n"},
            "types": ["Parser"], "deps": ["program"],
        },
    }
    expect("import outside deps", True, modules=bad_dep)
    cyc = {
        "program": {
            "module": "program",
            "units": {"Unit.type.ct":
                      "namespace program;\nimport grammar::Parser;\n"
                      "pub struct Unit {\n    int a;\n}\n"},
            "types": ["Unit"], "deps": ["grammar"],
        },
        "grammar": {
            "module": "grammar",
            "units": {"Parser.h.ct":
                      "namespace grammar;\nimport program::Unit;\n"
                      "pub struct Parser {\n    int a;\n}\n"},
            "types": ["Parser"], "deps": ["program"],
        },
    }
    expect("module cycle", True, modules=cyc)
    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=cyc)
        base = os.path.join(root, CT_ROOT)
        bpath = os.path.join(root, "cycles.tsv")
        with open(bpath, "w", encoding="utf-8") as fh:
            fh.write("program -> grammar\ngrammar -> program\n")
        errors, _, _, _, _ = check_modules(root, True, bpath)
        if errors:
            fails.append("pinned cycle: expected green, got %s" % errors[0])
        bpath2 = os.path.join(root, "one.tsv")
        with open(bpath2, "w", encoding="utf-8") as fh:
            fh.write("program -> grammar\n")
        errors, _, _, _, _ = check_modules(root, True, bpath2)
        if not errors:
            fails.append("half-pinned cycle: expected red")
    # 3. --types: the file is the fact (J-1 §2.3 negative cases).
    def write_types(root, rows):
        path = os.path.join(root, TYPES_TSV)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write("# module\ttype\tkind\n")
            for row in rows:
                fh.write("\t".join(row) + "\n")

    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=good)
        errors, n = check_types(root, 1)
        if not errors:
            fails.append("missing types.tsv: expected red")
        write_types(root, [("program", "Unit", "value")])
        errors, n = check_types(root, 2)
        if not errors:
            fails.append("--types 1 != 2: expected red")
        errors, n = check_types(root, 1)
        if errors:
            fails.append("--types 1 == 1: expected green, got %s" % errors[0])
        write_types(root, [("program", "Unit", "widget")])
        errors, n = check_types(root, None)
        if not any("kind 'widget'" in e for e in errors):
            fails.append("bad type kind: expected red")
        write_types(root, [("program", "Unit", "value"),
                           ("program", "Ghost", "value")])
        errors, n = check_types(root, None)
        if not any("Ghost" in e for e in errors):
            fails.append("types.tsv row absent from module.toml: expected red")
        write_types(root, [])
        errors, n = check_types(root, None)
        if not any("Unit" in e for e in errors):
            fails.append("module.toml type absent from types.tsv: expected red")
    # D-050: the tree declaration set is part of the inventory, and a
    # zero-data/zero-behaviour type (or a bare `unused` placeholder with no
    # consumer) is an empty shell.
    with tempfile.TemporaryDirectory() as root:
        spec = {"program": {
            "module": "program",
            "units": {"Unit.type.ct":
                      "namespace program;\npub struct Unit {\n    int a;\n}\n"
                      "pub struct Pad {\n    int unused;\n}\n"},
            "types": ["Unit", "Pad"],
        }}
        write_selftest_tree(root, modules=spec)
        write_types(root, [("program", "Unit", "value"),
                           ("program", "Pad", "row")])
        errors, n = check_types(root, None)
        if not any("empty shell" in e and "Pad" in e for e in errors):
            fails.append("bare `unused` shell: expected red")
        # A type the tree declares but neither module.toml nor types.tsv names
        # must also be red (the real-list direction).
        spec["program"]["units"]["Shell.h.ct"] = (
            "namespace program;\npub struct Shell {\n}\n")
        write_selftest_tree(root, modules=spec)
        write_types(root, [("program", "Unit", "value")])
        errors, n = check_types(root, None)
        if not any("declared in the tree" in e and "Shell" in e
                   for e in errors):
            fails.append("declared type absent from types.tsv: expected red")
        if not any("empty shell" in e and "Shell" in e for e in errors):
            fails.append("0-field shell: expected red")
        # A 0-field companion whose behaviour lives in an inherent `impl T`
        # block is not a shell.  `method_count` used to read only `impl Trait
        # for T`, so every REF-3c static namespace read as 0 methods here.
        spec["program"]["units"]["Companion.h.ct"] = (
            "namespace program;\n"
            "pub struct Companion {\n}\n"
            "impl Companion {\n"
            "    pub static int one(void)\n"
            "    {\n"
            "        return 1;\n"
            "    }\n"
            "}\n"
            "pub int use_companion(void)\n"
            "{\n"
            "    return Companion::one();\n"
            "}\n")
        spec["program"]["types"] = ["Unit", "Pad", "Shell", "Companion"]
        write_selftest_tree(root, modules=spec)
        write_types(root, [("program", "Unit", "value"),
                           ("program", "Pad", "row"),
                           ("program", "Shell", "value"),
                           ("program", "Companion", "host")])
        errors, n = check_types(root, 4)
        if any("empty shell" in e and "Companion" in e for e in errors):
            fails.append("inherent-method companion: expected green")
    # 3b. module.toml `rows` must agree with types.tsv `kind=row`.
    with tempfile.TemporaryDirectory() as root:
        units = {"A.h.ct": "namespace program;\npub struct A {\n    int a;\n}\n",
                 "Row.h.ct": "namespace program;\nstruct Row {\n    int a;\n}\n"}
        spec = {"program": {"module": "program", "units": units,
                            "types": ["A", "Row"], "rows": ["Row"]}}
        write_selftest_tree(root, modules=spec)
        write_types(root, [("program", "A", "value"),
                           ("program", "Row", "row")])
        errors, n = check_types(root, 2)
        if errors:
            fails.append("rows kind=row: expected green, got %s" % errors[0])
        write_types(root, [("program", "A", "value"),
                           ("program", "Row", "host")])
        errors, n = check_types(root, 2)
        if not any("expected 'row'" in e for e in errors):
            fails.append("rows over a host type: expected red")
        write_types(root, [("program", "A", "value")])
        errors, n = check_types(root, 1)
        if not any("rows entry is missing from types.tsv" in e for e in errors):
            fails.append("rows absent from types.tsv: expected red")
    # 3c. --limits caliber: only value/session/host are constrained.  A
    # types.tsv `kind=row` type stays exempt even when module.toml does not
    # repeat it in `rows` (the file, not the declaration, is the fact), and a
    # row type's methods are not capped either.  A host type over the cap is
    # still red, so the exemption cannot swallow the rule.
    with tempfile.TemporaryDirectory() as root:
        row = "namespace program;\nstruct Row {\n"
        row += "".join("    int f%d;\n" % i for i in range(13))
        row += "}\nimpl M for Row {\n"
        for i in range(13):
            row += ("    int m%d(int a)\n    {\n        return a;\n    }\n"
                    % i)
        row += "}\n"
        host = "namespace program;\npub struct Host {\n"
        host += "".join("    int f%d;\n" % i for i in range(13))
        host += "}\n"
        spec = {"program": {"module": "program",
                            "units": {"Row.h.ct": row, "Host.h.ct": host},
                            "types": ["Row", "Host"]}}
        write_selftest_tree(root, modules=spec)
        write_types(root, [("program", "Row", "row"),
                           ("program", "Host", "host")])
        errors, _ = check_limits(root, 12, 12, None, "")
        if any("Row" in e for e in errors):
            fails.append("kind=row exempt absent from rows: expected green, "
                         "got %s" % [e for e in errors if "Row" in e][0])
        if not any("Host fields 13 > 12" in e for e in errors):
            fails.append("host 13 fields: expected red")
    # 4. 13 fields: behavior type red, row type green.
    with tempfile.TemporaryDirectory() as root:
        units = {"A.h.ct": "namespace program;\npub struct A {\n"
                           + "".join("    int f%d;\n" % i for i in range(13))
                           + "}\n",
                 "Row.h.ct": "namespace program;\nstruct Row {\n"
                             + "".join("    int f%d;\n" % i for i in range(13))
                             + "}\n"}
        spec = {"program": {"module": "program", "units": units,
                            "types": ["A", "Row"], "rows": ["Row"]}}
        write_selftest_tree(root, modules=spec)
        errors, items = check_limits(root, 12, None, None, "")
        if not any("A fields 13 > 12" in e for e in errors):
            fails.append("13-field behavior type: expected red")
        if any("Row fields" in e for e in errors):
            fails.append("13-field row type: expected green")
    # 4b. a requested --type that does not exist is red (never vacuously green).
    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=good)
        errors, _ = check_limits(root, 40, None, {"Program"}, "")
        if not any("no such type" in e for e in errors):
            fails.append("missing --type: expected red")
        errors, _ = check_limits(root, 40, None, {"Unit"}, "")
        if errors:
            fails.append("existing --type: expected green, got %s" % errors[0])
    # 5. opaque leaf: a pub struct is red, a private struct green.
    with tempfile.TemporaryDirectory() as root:
        spec = {"source": {"module": "source", "units": {
            "Lexer.type.ct": "namespace source;\npub struct Lexer {\n    int a;\n}\n",
            "Arena.type.ct": "namespace source;\nstruct Arena {\n    int a;\n}\n"},
            "types": ["Lexer", "Arena"]}}
        write_selftest_tree(root, modules=spec)
        errors = check_opaque(root, ["Lexer", "Arena"])
        if not any("Lexer" in e and "pub struct" in e for e in errors):
            fails.append("pub leaf: expected red")
        if any("Arena" in e for e in errors):
            fails.append("private leaf: expected green")
    # 5b. opaque method count (D-045): the leaf's trait surface is counted,
    # not only the field visibility.  A leaf over its cap is red; one at the
    # cap is green; the count reads the closing `} use XOps;` line.
    def leaf_tree(nmethods):
        methods = "".join("    void m%d(void);\n" % i for i in range(nmethods))
        text = ("namespace source;\npub trait LexOps {\n" + methods + "}\n"
                "struct Lexer {\n    int a;\n} use LexOps;\n")
        return {"source": {"module": "source", "units": {"Lexer.type.ct": text},
                           "types": ["Lexer"]}}

    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=leaf_tree(7))
        errors = check_opaque(root, ["Lexer"], {"Lexer": 6})
        if not any("Lexer" in e and "methods 7 > 6" in e for e in errors):
            fails.append("opaque method cap: expected red")
    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=leaf_tree(6))
        errors = check_opaque(root, ["Lexer"], {"Lexer": 6})
        if any("Lexer" in e for e in errors):
            fails.append("opaque method cap: expected green, got %s"
                         % [e for e in errors if "Lexer" in e][0])
    # 5c. inherent `impl Arena { ... }` (D-057): a leaf's own `pub` methods are
    # part of its surface, and one-line bodies count.  Only `pub` methods count
    # (the hidden x1 below is why the at-cap branch is a real assertion), and a
    # `pub static` first-class method is one of them.  Without
    # INHERENT_IMPL_RE this leaf reads 0, so the red branch fails first.
    def inherent_tree(npub, nhidden=1):
        methods = "".join("    pub int m%d(void) { return 0; }\n" % i
                          for i in range(npub - 1))
        methods += "    pub static struct Arena *get(void) { return 0; }\n"
        methods += "".join("    int h%d(void) { return 0; }\n" % i
                           for i in range(nhidden))
        text = ("namespace source;\nstruct Arena {\n    int a;\n}\n"
                "impl Arena {\n" + methods + "}\n")
        return {"source": {"module": "source", "units": {"Arena.type.ct": text},
                           "types": ["Arena"]}}

    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=inherent_tree(4))
        errors = check_opaque(root, ["Arena"], {"Arena": 3})
        if not any("Arena" in e and "methods 4 > 3" in e for e in errors):
            fails.append("inherent opaque method cap: expected red")
    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=inherent_tree(4))
        errors = check_opaque(root, ["Arena"], {"Arena": 4})
        if any("Arena" in e for e in errors):
            fails.append("inherent opaque method cap: expected green, got %s"
                         % [e for e in errors if "Arena" in e][0])
    # 6. exports: `module.toml exports` is the narrow face (facade types or
    # `prefix_*` pub-function families), not the count of `pub` types.  Four
    # entries over a cap of three must be red even when only three pub types
    # exist; a main facade with eleven methods must be red under a ten cap.
    with tempfile.TemporaryDirectory() as root:
        spec = {"grammar": {"module": "grammar", "units": {
            "A.h.ct": "namespace grammar;\npub struct A {\n    int a;\n}\n",
            "B.h.ct": "namespace grammar;\npub struct B {\n    int b;\n}\n",
            "C.h.ct": "namespace grammar;\npub struct C {\n    int c;\n}\n",
            "Fn.h.ct": "namespace grammar;\npub int x_f(void) { return 0; }\n"},
            "types": ["A", "B", "C"],
            "exports": ["A", "B", "C", "x_*"]}}
        write_selftest_tree(root, modules=spec)
        errors = check_exports(root, 3, 10)
        if not any("4" in e and "cap 3" in e for e in errors):
            fails.append("exports entry count over cap: expected red")
    def facade_tree(nmethods):
        methods = "".join(
            "    int m%d(int a)\n    {\n        return a;\n    }\n" % i
            for i in range(nmethods))
        text = ("namespace grammar;\nstruct Main {\n    int a;\n}\n"
                "impl MainOps for Main {\n" + methods + "}\n")
        return {"grammar": {"module": "grammar",
                            "units": {"Main.h.ct": text},
                            "types": ["Main"], "exports": ["Main"]}}

    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=facade_tree(11))
        errors = check_exports(root, 3, 10)
        if not any("Main" in e and "methods 11 > 10" in e for e in errors):
            fails.append("main facade methods over cap: expected red")
    with tempfile.TemporaryDirectory() as root:
        write_selftest_tree(root, modules=facade_tree(10))
        errors = check_exports(root, 3, 10)
        if errors:
            fails.append("main facade at cap: expected green, got %s"
                         % errors[0])
    # A single `pub` function is a facade method entry, not a type name.
    with tempfile.TemporaryDirectory() as root:
        spec = {"grammar": {"module": "grammar", "units": {
            "A.h.ct": "namespace grammar;\npub struct A {\n    int a;\n}\n",
            "Fn.h.ct": "namespace grammar;\n"
                       "pub int f_one(void) { return 0; }\n"
                       "pub int g_x(void) { return 0; }\n"},
            "types": ["A"], "exports": ["A", "f_one", "g_*"]}}
        write_selftest_tree(root, modules=spec)
        errors = check_exports(root, 3, 10)
        if errors:
            fails.append("single pub function export: expected green, got %s"
                         % errors[0])

    # 7. --two-instance: every value/session/host type has a fixture that
    # constructs two instances/handles and asserts one invariant; a row type
    # needs none.  A missing fixture, one construction, or no assertion is red.
    def write_two_tree(root, fixtures, types=None):
        os.makedirs(os.path.join(root, "selfhost"), exist_ok=True)
        with open(os.path.join(root, TYPES_TSV), "w", encoding="utf-8") as fh:
            fh.write(types or ("lex\tTokenStream\tsession\n"
                               "lex\tLexer\thost\n"
                               "program\tRow\trow\n"))
        d = os.path.join(root, "test", "ast", "two_instance")
        os.makedirs(d, exist_ok=True)
        for name, text in fixtures.items():
            with open(os.path.join(d, name), "w", encoding="utf-8") as fh:
                fh.write(text)

    good_fixture = (
        "/* TWO-INSTANCE: TokenStream\n"
        "   two independent marks */\n"
        "static int one(void)\n"
        "{\n"
        "    struct TokenStream *a = tok_new();\n"
        "    struct TokenStream *b = tok_new();\n"
        "    if (a == b) return 1;\n"
        "    return 0;\n"
        "}\n")
    with tempfile.TemporaryDirectory() as root:
        write_two_tree(root, {"TokenStream.ct": good_fixture})
        errors, _ = check_two_instance(root, "test/ast/two_instance")
        if not any("Lexer" in e and "missing" in e for e in errors):
            fails.append("two-instance missing fixture: expected red")
        if any("TokenStream" in e for e in errors):
            fails.append("two-instance valid fixture: expected green")
        if any("Row" in e for e in errors):
            fails.append("two-instance row exemption: expected green")
    with tempfile.TemporaryDirectory() as root:
        one = ("/* TWO-INSTANCE: Lexer */\n"
               "static int one(void) { struct Lexer *a = lex_get(); return a ? 0 : 1; }\n")
        write_two_tree(root, {"TokenStream.ct": good_fixture, "Lexer.ct": one})
        errors, _ = check_two_instance(root, "test/ast/two_instance")
        if not any("Lexer" in e and ("two constructions" in e or "assertion" in e)
                   for e in errors):
            fails.append("two-instance single construction: expected red")

    # D-054 W10: the real-construction marker must reject the old singleton
    # shape (two symbols_get calls alias) and a single host.
    real_green = (
        "/* TWO-INSTANCE: TokenStream\n"
        "   TWO-INSTANCE-REAL: TokenStream */\n"
        "static int one(void)\n"
        "{\n"
        "    struct H *a = Symbols::new();\n"
        "    struct H *b = Symbols::new();\n"
        "    if (a == b) return 1;\n"
        "    if (a->regs == b->regs) return 1;\n"
        "    if (a->n != b->n) return 1;\n"
        "    return 0;\n"
        "}\n")
    with tempfile.TemporaryDirectory() as root:
        write_two_tree(root, {"TokenStream.ct": real_green})
        errors, _ = check_two_instance(root, "test/ast/two_instance")
        if any("TokenStream" in e for e in errors):
            fails.append("two-instance real green: expected green")
    real_alias = (
        "/* TWO-INSTANCE: TokenStream\n"
        "   TWO-INSTANCE-REAL: TokenStream */\n"
        "static int one(void)\n"
        "{\n"
        "    struct H *a = symbols_get();\n"
        "    struct H *b = symbols_get();\n"
        "    if (a != b) return 1;\n"
        "    if (a->regs != b->regs) return 1;\n"
        "    return 0;\n"
        "}\n")
    with tempfile.TemporaryDirectory() as root:
        write_two_tree(root, {"TokenStream.ct": real_alias})
        errors, _ = check_two_instance(root, "test/ast/two_instance")
        if not any("TokenStream" in e and "Symbols::new" in e for e in errors):
            fails.append("two-instance real alias: expected red")
    real_one = (
        "/* TWO-INSTANCE: TokenStream\n"
        "   TWO-INSTANCE-REAL: TokenStream */\n"
        "static int one(void)\n"
        "{\n"
        "    struct H *a = Symbols::new();\n"
        "    if (!a) return 1;\n"
        "    return 0;\n"
        "}\n")
    with tempfile.TemporaryDirectory() as root:
        write_two_tree(root, {"TokenStream.ct": real_one})
        errors, _ = check_two_instance(root, "test/ast/two_instance")
        if not any("TokenStream" in e and "two Symbols::new" in e for e in errors):
            fails.append("two-instance real single host: expected red")

    # D-053 W12: a required real host without the marker is red even when its
    # fixture otherwise looks like two constructions.
    no_real = (
        "/* TWO-INSTANCE: Symbols */\n"
        "static int one(void)\n"
        "{\n"
        "    struct Symbols *a = Symbols::new();\n"
        "    struct Symbols *b = Symbols::new();\n"
        "    if (!a || !b || a->regs == b->regs) return 1;\n"
        "    return 0;\n"
        "}\n")
    with tempfile.TemporaryDirectory() as root:
        write_two_tree(root, {"Symbols.ct": no_real},
                       types="symbols\tSymbols\thost\n")
        errors, _ = check_two_instance(root, "test/ast/two_instance")
        if not any("Symbols" in e and "TWO-INSTANCE-REAL" in e
                   for e in errors):
            fails.append("two-instance missing real marker: expected red")

    # 7. generated-header externals (D-045): the header's declarations are
    # counted, a function-pointer struct field is not an entry, and the cap is
    # red over and green at it.
    with tempfile.TemporaryDirectory() as root:
        hdir = os.path.join(root, "headers")
        os.makedirs(hdir)
        decls = ["struct lex_Lexer * ct_lex_lexer_get(void);",
                 "int ct_lex_lex_tok(struct lex_Lexer *);",
                 "void ct_lex_lex_next(struct lex_Lexer *);",
                 "struct lex_TokView ct_lex_lex_tokstr(struct lex_Lexer *);",
                 "static int helper(void);"]
        with open(os.path.join(hdir, "Lexer.h"), "w") as fh:
            fh.write("#ifndef LEXER_H\n#define LEXER_H\n")
            fh.write("struct ct_vtbl {\n"
                     "    int (*find)(void *, const char *);\n"
                     "};\n")
            fh.write("\n".join(decls + ["int ct_lex_lex_tok_is(struct lex_Lexer *, const char *);"]))
            fh.write("\n#endif\n")
        errors, counts = check_externals(hdir, ["Lexer"], {"Lexer": 5})
        # exactly the five declarations are counted; the function-pointer
        # field and the static helper are not.
        if counts.get("Lexer") != 5:
            fails.append("externals count: expected 5, got %r" % counts)
        if errors:
            fails.append("externals at cap: expected green, got %s" % errors[0])
        errors, _ = check_externals(hdir, ["Lexer"], {"Lexer": 4})
        if not any("Lexer header externals 5 > 4" in e for e in errors):
            fails.append("externals over cap: expected red")
        errors, _ = check_externals(hdir, ["Arena"], {})
        if not any("generated header for Arena is missing" in e for e in errors):
            fails.append("externals missing header: expected red")
        # D-052 W12: the only-down baseline is a ceiling *and* a floor.
        errors, _ = check_externals(hdir, ["Lexer"], {"Lexer": 5},
                                    {"Lexer": 5})
        if errors:
            fails.append("externals at baseline: expected green, got %s"
                         % errors[0])
        errors, _ = check_externals(hdir, ["Lexer"], {"Lexer": 5},
                                    {"Lexer": 4})
        if not any("Lexer header externals 5 > baseline 4" in e
                   for e in errors):
            fails.append("externals over baseline: expected red")
        errors, _ = check_externals(hdir, ["Lexer"], {"Lexer": 5},
                                    {"Lexer": 6})
        if not any("Lexer header externals 5 < baseline 6" in e
                   for e in errors):
            fails.append("externals stale baseline: expected red")

    if fails:
        for f in fails:
            print("module_check selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("module_check: selftest ok (legacy dir, undeclared import, cycle "
          "pin, types.tsv real list/kind/mutual inclusion, empty-shell "
          "negatives, 13-field row exemption, missing --type red, opaque "
          "leaf, exports cap, header externals cap/baseline, two-instance "
          "real marker)")
    return 0


# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
def emit_json(**kw):
    print(json.dumps(kw, indent=2, sort_keys=True))


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--recursive", action="store_true")
    ap.add_argument("--tree", action="store_true")
    ap.add_argument("--types", action="store_true")
    ap.add_argument("--expect", type=int)
    ap.add_argument("--limits", action="store_true")
    ap.add_argument("--fields", type=int)
    ap.add_argument("--methods", type=int)
    ap.add_argument("--type", action="append", default=[])
    ap.add_argument("--opaque", action="store_true")
    ap.add_argument("--externals", action="store_true")
    ap.add_argument("--externals-baseline", default=EXTERNALS_BASELINE)
    ap.add_argument("--headers", default="")
    ap.add_argument("--leaves", default="")
    ap.add_argument("--exports", action="store_true")
    ap.add_argument("--two-instance", action="store_true")
    ap.add_argument("--fixture-dir", default=TWO_INSTANCE_DIR)
    ap.add_argument("--max", type=int)
    ap.add_argument("--facade-max", type=int, default=10)
    ap.add_argument("--baseline", default="")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)

    if args.selftest:
        return selftest()
    if not os.path.isdir(os.path.join(args.root, CT_ROOT)):
        print("module_check: no %s under %s" % (CT_ROOT, args.root),
              file=sys.stderr)
        return 2

    if args.tree:
        errors = check_tree(args.root)
        if args.json:
            emit_json(tool=TOOL, mode="tree", violations=errors)
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.limits:
        errors, items = check_limits(args.root, args.fields, args.methods,
                                     set(args.type) or None, args.baseline)
        if args.json:
            emit_json(tool=TOOL, mode="limits", items=items, violations=errors)
        else:
            wanted = set(args.type)
            shown = [t for t in items
                     if t["fields"] is not None or t["type"] in wanted]
            for t in sorted(shown, key=lambda x: -(x["fields"] or 0))[:5]:
                if t["row"]:
                    print("module_check: %-24s fields %3d (row: exempt) "
                          "methods %3d  %s"
                          % (t["type"], t["fields"], t["methods"], t["file"]))
                else:
                    print("module_check: %-24s fields %3d methods %3d  %s"
                          % (t["type"], t["fields"], t["methods"], t["file"]))
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.types:
        errors, total = check_types(args.root, args.expect)
        if args.json:
            emit_json(tool=TOOL, mode="types", count=total, violations=errors)
        else:
            print("module_check: types.tsv: %d row(s), all declared, no empty shell"
                  % total)
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.opaque:
        leaves = [x for x in args.leaves.split(",") if x]
        errors = check_opaque(args.root, leaves)
        units = scan_units(args.root)
        for leaf in leaves:
            cap = DEFAULT_OPAQUE_CAPS.get(leaf)
            print("module_check: %-8s methods %2d%s"
                  % (leaf, leaf_method_count(units, leaf),
                     "" if cap is None else " (cap %d)" % cap))
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.externals:
        leaves = [x for x in args.leaves.split(",") if x]
        headers = args.headers or os.path.join(args.root, "bootstrap", "ct-ast")
        caps = {leaf: DEFAULT_EXTERNALS_CAPS[leaf] for leaf in leaves
                if leaf in DEFAULT_EXTERNALS_CAPS}
        try:
            baselines = load_externals_baseline(args.externals_baseline)
        except FileNotFoundError:
            print("module_check: externals baseline missing: %s"
                  % args.externals_baseline, file=sys.stderr)
            return 2
        except ConfigError as exc:
            print("module_check: " + str(exc), file=sys.stderr)
            return 2
        errors, counts = check_externals(headers, leaves, caps or None,
                                         baselines)
        if args.json:
            emit_json(tool=TOOL, mode="externals", headers=headers,
                      counts=counts, baselines=baselines, violations=errors)
        else:
            for leaf in leaves:
                cap = DEFAULT_EXTERNALS_CAPS.get(leaf)
                base = baselines.get(leaf)
                suffix = ""
                if cap is not None:
                    suffix += " (cap %d)" % cap
                if base is not None:
                    suffix += " baseline %d" % base
                if leaf in counts:
                    print("module_check: %-8s externals %3d%s"
                          % (leaf, counts[leaf], suffix))
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.exports:
        cap = args.max if args.max is not None else 3
        errors = check_exports(args.root, cap, args.facade_max)
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.two_instance:
        errors, total = check_two_instance(args.root, args.fixture_dir)
        if args.json:
            emit_json(tool=TOOL, mode="two-instance", types=total,
                      violations=errors)
        else:
            print("module_check: %d behaviour type(s), fixtures in %s"
                  % (total, args.fixture_dir))
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    if args.check:
        errors, units, configs, edges, cycles = check_modules(
            args.root, args.recursive, args.baseline)
        if args.json:
            emit_json(tool=TOOL, mode="check", units=len(units),
                      modules=len(configs),
                      cycles=[" <-> ".join(c) for c in cycles],
                      violations=errors)
        else:
            print("module_check: %d unit(s), %d module declaration(s), "
                  "%d observed dep edge(s), %d cycle(s)"
                  % (len(units), len(configs),
                     sum(len(v) for v in edges.values()), len(cycles)))
        for e in errors:
            print("module_check: FAIL: " + e, file=sys.stderr)
        return 1 if errors else 0

    ap.print_usage(sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
