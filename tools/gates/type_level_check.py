#!/usr/bin/env python3
"""type_level_check.py - REF-3b type-level OO gate (SH-152 / REF-3b T0).

REF-3 was judged at the *unit* level: `free_fn_check` pins how many untagged
free functions a `.ct` unit may keep.  That is not the type contract.  A
behaviour type may keep every one of its operations as a same-module free
function and still pass; `Arena` (1 method + 6 free instances + `arena_get`)
and `TokenStream` (0 methods + 52 free instances + `token_stream`) were the
proof.

This gate re-derives the actual type-level facts from `selfhost/types.tsv`
(`module<TAB>type<TAB>kind`, kind in `host|session|value`) and the units under
`selfhost/ct-ast/`:

  * a behaviour type must have at least one method (`impl T` / `impl Tr for T`);
  * no same-module free function may take `struct T *` as its first parameter
    (a free instance method);
  * no same-module free function may return `T` / `struct T *` and be named
    like a factory (`*_new`, `*_get`, `*_create`, `*_from`, `*_make`, or the
    type's snake-case name).

Exemptions are explicit, never a global tag:

  * `main.ct` (process entry);
  * every `.m.ct` unit (C shim / ffi);
  * the one generated `<base>.abi.c` (it is C, not a `.ct` unit, so it is
    outside the source API; a `.ct` file never becomes exempt by its name);
  * `(path, function)` rows in `tools/gates/type-level-exceptions.tsv`
    (category ffi|entry|callback|abi|generated|test + a reason).

A `ct-free: pure` / `factory` tag does **not** exempt anything here.  That is
the whole point of the "pure disguise" negative fixture.

The existing debt is pinned by `tools/gates/type-level-baseline.tsv`
(`module<TAB>type<TAB>kind<TAB>free_instance<TAB>free_factory<TAB>methods`).
Counts may only shrink: a new free instance/factory is red, a new empty
behaviour type is red, and `--write-baseline` refuses to raise a count or add
a new debt row.

Modes:
  (default)          ratchet check against the baseline
  --report           print the current per-type facts (no pass/fail)
  --write-baseline   rewrite the baseline (shrink only)
  --selftest         the negative fixtures from REF-3b T0

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import p85_inventory as inv  # noqa: E402

CATEGORIES = ("ffi", "entry", "callback", "abi", "generated", "test")
BEHAVIOUR = ("host", "session", "value")
FACTORY_SUFFIXES = ("_new", "_get", "_create", "_from", "_make")
BASELINE_RE = re.compile(r"^#\s*baseline:\s*([0-9a-f]{7,40})\s*$", re.M)
TYPE_WORDS = frozenset((
    "const", "struct", "union", "enum", "unsigned", "signed", "volatile",
    "static", "inline", "extern", "register", "void", "char", "short", "int",
    "long", "float", "double", "pub",
))
DEFAULT_BASELINE = os.path.join(HERE, "type-level-baseline.tsv")
DEFAULT_EXCEPTIONS = os.path.join(HERE, "type-level-exceptions.tsv")


def read(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def camel_to_snake(name):
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).lower()


def load_types(root):
    """(module, type) -> kind, in declaration order."""
    path = os.path.join(root, "selfhost", "types.tsv")
    try:
        text = read(path)
    except OSError as exc:
        raise SystemExit("type_level_check: cannot read %s: %s" % (path, exc))
    out = {}
    for lineno, line in enumerate(text.splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) != 3:
            raise SystemExit("type_level_check: %s:%d: expected module<TAB>"
                             "type<TAB>kind" % (path, lineno))
        module, name, kind = parts
        if kind not in BEHAVIOUR and kind != "row":
            raise SystemExit("type_level_check: %s:%d: bad kind %r"
                             % (path, lineno, kind))
        key = (module, name)
        if key in out:
            raise SystemExit("type_level_check: %s:%d: duplicate row for %s/%s"
                             % (path, lineno, module, name))
        out[key] = kind
    return out


def split_top(text, sep=","):
    """Split on `sep` at parenthesis/bracket/brace depth 0."""
    out = []
    depth = 0
    cur = ""
    for c in text:
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        if c == sep and depth == 0:
            out.append(cur)
            cur = ""
        else:
            cur += c
    if cur.strip():
        out.append(cur)
    return out


def parse_param(decl):
    """`struct TokenStream *ts` -> {name, type, ptr}; `void` -> None."""
    decl = decl.strip()
    if not decl:
        return None
    decl = re.sub(r"__attribute__\s*\(\(.*?\)\)", "", decl)
    decl = re.sub(r"\[[^\]]*\]\s*$", "", decl).strip()
    ids = re.findall(r"[A-Za-z_][A-Za-z0-9_]*", decl)
    if not ids:
        return None
    if len(ids) >= 2 and ids[-1] not in TYPE_WORDS:
        name, words = ids[-1], ids[:-1]
    else:
        name, words = "", ids
    words = [w for w in words if w not in TYPE_WORDS]
    if not words:
        return None
    return {"name": name, "type": words[-1], "ptr": "*" in decl}


def parse_signature(header):
    """Parse one blanked function header into name/return/first parameter."""
    header = header.strip()
    if not header.endswith(")"):
        return None
    depth = 0
    lp = -1
    for i in range(len(header) - 1, -1, -1):
        c = header[i]
        if c == ")":
            depth += 1
        elif c == "(":
            depth -= 1
            if depth == 0:
                lp = i
                break
    if lp <= 0:
        return None
    pre = header[:lp].strip()
    if pre.endswith(">"):
        d = 0
        j = len(pre) - 1
        while j >= 0:
            if pre[j] == ">":
                d += 1
            elif pre[j] == "<":
                d -= 1
                if d == 0:
                    break
            j -= 1
        if d == 0 and j > 0:
            pre = pre[:j].rstrip()
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", pre)
    if not m:
        return None
    name = m.group(1)
    ret = pre[:m.start()].strip()
    ret = re.sub(r"__attribute__\s*\(\(.*?\)\)", "", ret)
    ret_ids = re.findall(r"[A-Za-z_][A-Za-z0-9_]*", ret)
    ret_words = [w for w in ret_ids if w not in TYPE_WORDS]
    ret_type = ret_words[-1] if ret_words else ""
    params = split_top(header[lp + 1:-1])
    return {
        "name": name,
        "ret": ret,
        "ret_type": ret_type,
        "ret_ptr": "*" in ret,
        "first": parse_param(params[0]) if params else None,
    }


def scan_functions(root):
    """Free functions and methods with their parsed signatures."""
    units = inv.scan(root)
    free = []
    methods = {}
    for unit in units:
        rel = unit["path"]
        src = read(os.path.join(root, rel))
        code = inv.blank(src)
        # Attribute methods by the `impl ... {` line, not by split_header: a
        # multi-line `#define` immediately above the impl would otherwise be
        # swallowed into the header text and the whole block would read 0
        # methods (the ct_ParseTrait / ct_StmtAgg undercount).
        impl_owner = {}
        for m in re.finditer(
                r"(?m)^(?:impl|methods)\s+(?:([A-Za-z_]\w*)\s+for\s+)?([A-Za-z_]\w*)\s*\{",
                code):
            pos = m.end() - 1
            impl_owner[pos] = m.group(2)
        pairs = inv.match_braces(code)
        _, parent = inv.brace_info(code)
        found = 0
        for brace in sorted(pairs):
            header = inv.split_header(code, brace)
            if not header or ("=" in header and "=>" not in header):
                continue
            if not header.rstrip().endswith(")"):
                continue
            if re.match(r"^(if|for|while|switch|match|else|do|return|case)\b",
                        header):
                continue
            lp = None
            d = 0
            for i in range(len(header) - 1, -1, -1):
                c = header[i]
                if c == ")":
                    d += 1
                elif c == "(":
                    d -= 1
                    if d == 0:
                        lp = i
                        break
            if lp is None:
                continue
            head = header[:lp].rstrip()
            if head.endswith(">"):
                d2 = 0
                j = len(head) - 1
                while j >= 0:
                    if head[j] == ">":
                        d2 += 1
                    elif head[j] == "<":
                        d2 -= 1
                        if d2 == 0:
                            break
                    j -= 1
                if d2 == 0 and j > 0:
                    head = head[:j].rstrip()
            m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", head)
            if not m:
                continue
            name = m.group(1)
            if name in inv.CTRL:
                continue
            pre = head[:m.start()].rstrip().rstrip("*").rstrip()
            if not pre or not re.search(r"[A-Za-z0-9_>]$", pre):
                continue
            found += 1
            sig = parse_signature(header)
            if sig is None or sig["name"] != name:
                raise SystemExit("type_level_check: cannot parse %s:%d (%s)"
                                 % (rel, inv.line_of(src, brace), name))
            # Method ownership follows p85_inventory's impl reader.
            par = parent.get(brace)
            owner = impl_owner.get(par) if par is not None else None
            if owner:
                methods[owner] = methods.get(owner, 0) + 1
            else:
                free.append(dict(sig, path=rel, line=inv.line_of(src, brace)))
        if found != len(unit["functions"]):
            raise SystemExit("type_level_check: %s: parsed %d functions, "
                             "inventory says %d"
                             % (rel, found, len(unit["functions"])))
    return free, methods


def module_of(path):
    parts = path.split("/")
    if len(parts) >= 4 and parts[0] == "selfhost" and parts[1] == "ct-ast":
        return parts[2]
    return None


def load_exceptions(path):
    """(path, function) -> category."""
    out = {}
    if not os.path.exists(path):
        return out
    for lineno, line in enumerate(read(path).splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) != 4:
            raise SystemExit("type_level_check: %s:%d: expected path<TAB>"
                             "function<TAB>category<TAB>reason"
                             % (path, lineno))
        rel, fn, cat, reason = parts
        if cat not in CATEGORIES:
            raise SystemExit("type_level_check: %s:%d: bad category %r"
                             % (path, lineno, cat))
        if len(reason.strip()) < 8:
            raise SystemExit("type_level_check: %s:%d: reason too short"
                             % (path, lineno))
        out[(rel, fn)] = cat
    return out


def own_instance(fn, name, declared):
    """Is this free function a constructor of a different declared type?

    `noderef_new(struct Arena *a, ...)` takes the Arena pointer but builds a
    NodeRef; counting it as an Arena instance method would make Arena's debt
    unclearable for the wrong reason.  A same-module free function that names
    another declared type in its return or its `U_*` name is that type's
    factory, not T's instance method."""
    u = fn["ret_type"]
    if not u or u == name or u not in declared:
        return False
    if not fn["ret_ptr"] and fn["name"].endswith("_new"):
        return True
    return fn["name"].startswith(camel_to_snake(u) + "_")


def is_factory(fn, name):
    base = camel_to_snake(name)
    return (fn["name"] == base
            or fn["name"].endswith(FACTORY_SUFFIXES))


def stats(root, exceptions):
    types = load_types(root)
    declared = {t for (_, t) in types}
    free, methods = scan_functions(root)
    facts = {}
    for (module, name), kind in types.items():
        if kind == "row":
            continue
        facts[(module, name)] = {
            "kind": kind, "methods": methods.get(name, 0),
            "instance": [], "factory": [],
        }
    for fn in free:
        module = module_of(fn["path"])
        if module is None or fn["path"].endswith(".m.ct"):
            continue
        if (fn["path"], fn["name"]) in exceptions:
            continue
        first = fn["first"]
        for (tmodule, name), fact in facts.items():
            if tmodule != module:
                continue
            if first and first["type"] == name and first["ptr"] \
                    and not own_instance(fn, name, declared):
                fact["instance"].append(fn)
            if fn["ret_type"] == name and is_factory(fn, name):
                fact["factory"].append(fn)
    # A function may be listed twice for one type (instance + factory); that is
    # two separate debts, which is what the pseudo-code counts.
    return types, facts


def load_baseline(path):
    rows = {}
    sha = None
    if not os.path.exists(path):
        return rows, sha
    text = read(path)
    m = BASELINE_RE.search(text)
    if m:
        sha = m.group(1)
    for lineno, line in enumerate(text.splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) != 6 or not all(p.isdigit() for p in parts[3:]):
            raise SystemExit("type_level_check: %s:%d: expected module<TAB>"
                             "type<TAB>kind<TAB>instance<TAB>factory<TAB>methods"
                             % (path, lineno))
        module, name, kind, inst, fac, meth = parts
        rows[(module, name)] = {
            "kind": kind, "instance": int(inst), "factory": int(fac),
            "methods": int(meth),
        }
    return rows, sha


def describe(items, limit=4):
    out = []
    for fn in items[:limit]:
        out.append("%s:%d:%s" % (fn["path"], fn["line"], fn["name"]))
    if len(items) > limit:
        out.append("... (+%d)" % (len(items) - limit))
    return ", ".join(out)


def check(root, baseline_path, exceptions_path):
    types, facts = stats(root, load_exceptions(exceptions_path))
    baseline, _ = load_baseline(baseline_path)
    violations = []
    for fn in inv.shim_function_defs(root):
        violations.append("%s:%d: shim function '%s' is outside the unit scan"
                          % (fn["path"], fn["line"], fn["name"]))
    for key in sorted(baseline):
        if key not in types:
            violations.append("baseline row for unknown type %s/%s" % key)
        elif types[key] == "row":
            violations.append("baseline row for data row %s/%s" % key)
    for (module, name), fact in sorted(facts.items()):
        pin = baseline.get((module, name))
        pin_i = pin["instance"] if pin else 0
        pin_f = pin["factory"] if pin else 0
        pin_m = pin["methods"] if pin else None
        if len(fact["instance"]) > pin_i:
            violations.append(
                "%s/%s: %d same-module free instance function(s), baseline "
                "%d; make them methods (%s)"
                % (module, name, len(fact["instance"]), pin_i,
                   describe(fact["instance"])))
        if len(fact["factory"]) > pin_f:
            violations.append(
                "%s/%s: %d free factory function(s), baseline %d; use a "
                "static method (%s)"
                % (module, name, len(fact["factory"]), pin_f,
                   describe(fact["factory"])))
        if fact["methods"] == 0 and pin_m != 0:
            violations.append(
                "%s/%s: behaviour type has no methods" % (module, name))
    if violations:
        for line in violations:
            print(line, file=sys.stderr)
        print("type_level_check: FAIL (%d violation(s), %d behaviour "
              "type(s))" % (len(violations), len(facts)), file=sys.stderr)
        return 1
    debt = sum(1 for f in facts.values()
               if f["instance"] or f["factory"] or f["methods"] == 0)
    print("type_level_check: OK (%d behaviour type(s), %d pinned type(s), "
          "0 new free instance/factory)" % (len(facts), debt))
    return 0


def write_baseline(root, path, exceptions_path):
    _, facts = stats(root, load_exceptions(exceptions_path))
    old, sha = load_baseline(path)
    rows = {}
    for (module, name), fact in facts.items():
        inst = len(fact["instance"])
        fac = len(fact["factory"])
        meth = fact["methods"]
        if not inst and not fac and meth > 0:
            continue
        rows[(module, name)] = {
            "kind": fact["kind"], "instance": inst, "factory": fac,
            "methods": meth,
        }
    first_pin = not os.path.exists(path)
    for key, row in sorted(rows.items()):
        prev = old.get(key)
        if prev is None and not first_pin:
            if row["methods"] == 0:
                print("type_level_check: refusing to pin new empty behaviour "
                      "type %s/%s" % key, file=sys.stderr)
                return 1
            if row["instance"] or row["factory"]:
                print("type_level_check: refusing to pin new debt %s/%s "
                      "(instance %d, factory %d)"
                      % (key + (row["instance"], row["factory"])),
                      file=sys.stderr)
                return 1
        elif prev is not None:
            if row["instance"] > prev["instance"] \
                    or row["factory"] > prev["factory"]:
                print("type_level_check: refusing to raise %s/%s from "
                      "instance %d/factory %d to instance %d/factory %d"
                      % (key + (prev["instance"], prev["factory"],
                                row["instance"], row["factory"])),
                      file=sys.stderr)
                return 1
    head = ("# REF-3b type-level ratchet (SH-152 / REF-3b T0).\n"
            "# One row per pinned behaviour type: module<TAB>type<TAB>kind"
            "<TAB>free_instance<TAB>free_factory<TAB>methods.\n"
            "# Only shrinks: a new free instance/factory or a new empty "
            "behaviour type is red.\n"
            "# Regenerate: python3 tools/gates/type_level_check.py "
            "--write-baseline\n")
    if sha:
        head += "# baseline: %s\n" % sha
    with open(path, "w", encoding="utf-8") as f:
        f.write(head)
        for (module, name), row in sorted(rows.items()):
            f.write("%s\t%s\t%s\t%d\t%d\t%d\n"
                    % (module, name, row["kind"], row["instance"],
                       row["factory"], row["methods"]))
    print("type_level_check: wrote %s (%d pinned type(s))"
          % (path, len(rows)))
    return 0


def report(root, exceptions_path):
    types, facts = stats(root, load_exceptions(exceptions_path))
    for (module, name), fact in sorted(facts.items()):
        if fact["instance"] or fact["factory"] or fact["methods"] == 0:
            print("%-12s %-24s %-8s methods=%2d instance=%3d factory=%d"
                  % (module, name, fact["kind"], fact["methods"],
                     len(fact["instance"]), len(fact["factory"])))
            for fn in fact["instance"]:
                print("    I %-34s %s:%d" % (fn["name"], fn["path"],
                                             fn["line"]))
            for fn in fact["factory"]:
                print("    F %-34s %s:%d" % (fn["name"], fn["path"],
                                             fn["line"]))
    return 0


def selftest():
    work = tempfile.mkdtemp(prefix="typelevel.")
    try:
        ct = os.path.join(work, "selfhost", "ct-ast")
        demo = os.path.join(ct, "demo")
        os.makedirs(demo)
        with open(os.path.join(work, "selfhost", "types.tsv"), "w",
                  encoding="utf-8") as f:
            f.write("demo\tFake\thost\ndemo\tOther\trow\n")
        with open(os.path.join(ct, "main.ct"), "w", encoding="utf-8") as f:
            f.write("int main(void)\n{\n    return 0;\n}\n")
        base = os.path.join(work, "base.tsv")
        exc = os.path.join(work, "exc.tsv")
        with open(exc, "w", encoding="utf-8") as f:
            f.write("# no exceptions\n")

        def unit(name, text):
            with open(os.path.join(demo, name), "w", encoding="utf-8") as f:
                f.write(text)

        def baseline(rows, header="# baseline: 978197834\n"):
            with open(base, "w", encoding="utf-8") as f:
                f.write(header)
                for row in rows:
                    f.write("\t".join(str(c) for c in row) + "\n")

        def run(*extra):
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), "--root", work,
                 "--baseline", base, "--exceptions", exc] + list(extra),
                capture_output=True, text=True)

        def expect(name, proc, want_rc, needle=None):
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or (needle and needle not in text):
                print("type_level_check selftest: FAIL: %s (rc=%d, want %d, "
                      "needle %r)\n%s"
                      % (name, proc.returncode, want_rc, needle, text))
                return 1
            return 0

        class_ok = (
            "struct Fake {\n    int n;\n};\n\n"
            "impl Fake {\n"
            "    int get(void) { return self->n; }\n"
            "}\n")
        bad = 0
        cases = []

        # 0. the clean shape: a method, no free instance/factory.
        unit("Fake.h.ct", class_ok)
        baseline([])
        cases.append(("clean method type", run(), 0, None))

        # 0b. a multi-line `#define` right above the impl must not hide its
        #     methods (the split_header-until-;{} bug).
        unit("Fake.h.ct",
             "#define FAKE_MACRO \\\n    do { } while (0)\n\n"
             + class_ok.replace("impl Fake {", "impl Fake {\n    int extra(void) { return 2; }"))
        cases.append(("impl after a multi-line #define", run(), 0, None))
        unit("Fake.h.ct", class_ok)

        # 1. free instance: the first negative from REF-3b section 2.
        unit("Fake.h.ct", class_ok
             + "\npub int fake_touch(struct Fake *self) { return self->n; }\n")
        cases.append(("free instance", run(), 1, "free instance"))

        # 2. free factory: `struct Fake *fake_new(void)`.
        unit("Fake.h.ct", class_ok
             + "\npub struct Fake *fake_new(void) { return 0; }\n")
        cases.append(("free factory", run(), 1, "free factory"))

        # 2b. SH-160: a generic free instance is still an instance.
        unit("Fake.h.ct", class_ok
             + "\npub int fake_touch<T>(struct Fake *self, T x) { return self->n; }\n")
        cases.append(("generic free instance", run(), 1, "free instance"))

        # 3. pure disguise: the same free instance with a `ct-free: pure` tag.
        unit("Fake.h.ct", class_ok
             + "\n/* ct-free: pure -- still a same-module free instance */\n"
             + "pub int fake_touch(struct Fake *self) { return self->n; }\n")
        cases.append(("pure disguise", run(), 1, "free instance"))

        # 4. ABI exemption: the one generated `<base>.abi.c` is not a Ct
        #    unit, so it is outside the source API.  A `.ct` unit does not
        #    become exempt by carrying `abi` in its filename.
        unit("Fake.h.ct", class_ok)
        unit("Fake.abi.c", "int fake_touch(struct Fake *self) { return 0; }\n")
        cases.append(("generated ABI file", run(), 0, None))
        os.unlink(os.path.join(demo, "Fake.abi.c"))
        unit("Fake.abi.h.ct", class_ok
             + "\npub int fake_touch(struct Fake *self) { return self->n; }\n")
        cases.append(("a .ct unit named abi is not exempt", run(), 1,
                      "free instance"))
        os.unlink(os.path.join(demo, "Fake.abi.h.ct"))

        # 5. `.m.ct` ffi: a C shim's free functions are host mappings.
        unit("Fake.h.ct", class_ok)
        unit("Shim.m.ct", "struct Fake;"
             "\npub int fake_touch(struct Fake *self) { return 0; }\n")
        cases.append((".m.ct ffi", run(), 0, None))
        os.unlink(os.path.join(demo, "Shim.m.ct"))

        # 6. a new empty behaviour type is red; a pinned one is frozen debt.
        unit("Fake.h.ct", "struct Fake {\n    int n;\n};\n")
        cases.append(("new empty behaviour type", run(), 1, "no methods"))
        baseline([("demo", "Fake", "host", 0, 0, 0)])
        cases.append(("pinned empty behaviour type", run(), 0, None))

        # 7. shrink-only: counts may fall, never rise; a shrink is recorded.
        unit("Fake.h.ct", class_ok
             + "\npub int fake_touch(struct Fake *self) { return self->n; }\n")
        baseline([("demo", "Fake", "host", 1, 0, 1)])
        cases.append(("pinned debt allowed", run(), 0, None))
        unit("Fake.h.ct", class_ok
             + "\npub int fake_a(struct Fake *self) { return self->n; }\n"
             + "pub int fake_b(struct Fake *self) { return self->n; }\n")
        cases.append(("baseline +1", run(), 1, "baseline 1"))
        write = subprocess.run(
            [sys.executable, os.path.abspath(__file__), "--root", work,
             "--baseline", base, "--exceptions", exc, "--write-baseline"],
            capture_output=True, text=True)
        cases.append(("refuse to raise baseline", write, 1, "refusing to raise"))

        # SH-159: an existing but empty baseline must not act as a first pin.
        unit("Fake.h.ct", class_ok
             + "\npub int fake_touch(struct Fake *self) { return self->n; }\n")
        baseline([])
        write = subprocess.run(
            [sys.executable, os.path.abspath(__file__), "--root", work,
             "--baseline", base, "--exceptions", exc, "--write-baseline"],
            capture_output=True, text=True)
        cases.append(("refuse new debt on empty baseline", write, 1,
                      "refusing to pin new debt"))

        # 8. a clean type with the debt gone may be dropped from the baseline.
        unit("Fake.h.ct", class_ok)
        baseline([("demo", "Fake", "host", 1, 0, 1)])
        cases.append(("shrunk baseline", run(), 0, None))

        for name, proc, want_rc, needle in cases:
            bad += expect(name, proc, want_rc, needle)
        if bad:
            return 1
        print("type_level_check selftest: ok (%d fixture(s): 7 negative(s) "
              "red, 6 exemption/green(s), shrink-only ratchet)" % len(cases))
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=ROOT)
    ap.add_argument("--baseline", default=DEFAULT_BASELINE)
    ap.add_argument("--exceptions", default=DEFAULT_EXCEPTIONS)
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    if not os.path.isdir(os.path.join(a.root, "selfhost", "ct-ast")):
        print("type_level_check: no selfhost/ct-ast under %s" % a.root,
              file=sys.stderr)
        return 2
    if a.write_baseline:
        return write_baseline(a.root, a.baseline, a.exceptions)
    if a.report:
        return report(a.root, a.exceptions)
    return check(a.root, a.baseline, a.exceptions)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
