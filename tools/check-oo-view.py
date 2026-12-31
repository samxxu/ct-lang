#!/usr/bin/env python3
"""check-oo-view.py - OO S0-04: the TModule const-view / writer gate.

The gate answers one question with counts, never with prose:

    const_views       six `*_view` accessors return `const struct Tir* *`
    mutable_views     zero `*_view` accessors return a mutable record
    legacy_accessors  zero `tmod_*` record accessors / `impl ct_Tmod*` facades
    view_writes       zero assignments through a `*_view` result
    host_writes       zero direct record writes outside `impl TModule`
    view_method_calls zero method calls on a const view result

The first four counts are the A+ acceptance facts of
battle/oo-refactor-1/verdict.md §6.  Before S1 the expected numbers are
0/0/6/141/84; after S1 they are 6/0/0/0/0 (plus view_method_calls=0).

Design rules that keep the gate honest:

  * writes are counted by the *left-hand side* tail, not by "the line mentions
    a view".  That is what makes `for (i = view()->n; ...; i++)` a read while
    `view()->items[i].f = 1` is a write; the prototype reproduced the verdict's
    141 exactly.
  * host writes are typed: `impl TModule { self->pools. }` is allowed, a
    `struct TModule *m` parameter writing `m->pools.` outside the owner impl is
    not, and `self->owner->adt.` in Symbols (owner is `struct Symbols *`) is
    not a TModule write.
  * `--report` is read-only evidence; `--check` is the ratchet.  Neither
    writes a file.  `--selftest` builds throw-away trees under a temp dir.

Usage:
    python3 tools/check-oo-view.py --report
    python3 tools/check-oo-view.py --check
    python3 tools/check-oo-view.py --check --expect const_views=6,mutable_views=0
    python3 tools/check-oo-view.py --selftest
    python3 tools/check-oo-view.py --json

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""

import argparse
import json
import os
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path.cwd()
VIEWS = ("stats", "files", "pools", "body", "adt", "graph")
VIEW_STRUCT = {
    "stats": "TirStats",
    "files": "TirFiles",
    "pools": "TirPools",
    "body": "TirBody",
    "adt": "TirAdt",
    "graph": "TGraph",
}
DEFAULT_EXPECT = {
    "const_views": 6,
    "mutable_views": 0,
    "legacy_accessors": 0,
    "view_writes": 0,
    "host_writes": 0,
    "view_method_calls": 0,
}
METRICS = tuple(DEFAULT_EXPECT)

VIEW_NAMES = "|".join(VIEWS)
RECORDS = "|".join(VIEWS)
LEGACY_NAMES = "|".join(VIEWS)

# A view call with no arguments after S1, or one simple receiver before it
# (`m->pools_view()`, `ct_X::tmod_pools(m)`).
VIEW_CALL_RE = re.compile(
    r"(?:(?:[A-Za-z_]\w*)\s*(?:->|\.)\s*)?"
    r"(?:(?:" + VIEW_NAMES + r")_view|tmod_(?:" + LEGACY_NAMES
    + r"))\s*\([^()]*(?:\([^()]*\)[^()]*)*\)"
)
# Legacy calls: tmod_pools(m) etc.
LEGACY_CALL_RE = re.compile(
    r"(?:tmod_(?:" + VIEW_NAMES + r"))\s*\([^()]*(?:\([^()]*\)[^()]*)*\)"
)
# Suffix chain allowed after the call before an assignment operator.
SUFFIX = r"(?:\s*(?:->|\.)\s*[A-Za-z_]\w*|\s*\[[^\]]*\])*"
VIEW_LHS_RE = re.compile(r"(?:" + VIEW_CALL_RE.pattern + r"|" + LEGACY_CALL_RE.pattern
                         + r")" + SUFFIX + r"\s*$")
HOST_LHS_RE = re.compile(
    r"\b([A-Za-z_]\w*)\s*->\s*(?:" + RECORDS + r")"
    r"(?:\s*(?:->|\.)\s*[A-Za-z_]\w*|\s*\[[^\]]*\])*\s*$"
)
GET_LHS_RE = re.compile(
    r"(?:[A-Za-z_]\w*::)*TModule::get\s*\(\s*\)\s*->\s*(?:" + RECORDS + r")"
    r"(?:\s*(?:->|\.)\s*[A-Za-z_]\w*|\s*\[[^\]]*\])*\s*$"
)
GTIR_LHS_RE = re.compile(
    r"\bg_tir\s*\.\s*(?:" + RECORDS + r")"
    r"(?:\s*(?:->|\.)\s*[A-Za-z_]\w*|\s*\[[^\]]*\])*\s*$"
)
OP_RE = re.compile(
    r"(?<![=!<>])(?:\+\+|--|(?:<<|>>|\+|-|\*|/|%|&|\||\^)?=(?!=))"
)
VIEW_CALL_TAIL_RE = re.compile(
    r"(?:" + VIEW_NAMES + r")_view\s*\([^()]*(?:\([^()]*\)[^()]*)*\)"
    r"\s*->\s*[A-Za-z_]\w*\s*\("
)
DECL_RE = re.compile(
    r"^[ \t]*pub[ \t]+(?:(static)[ \t]+)?(const[ \t]+)?struct[ \t]+([A-Za-z_]\w*)"
    r"[ \t]*(?:(const)[ \t]*)?\*[ \t]*([A-Za-z_]\w*)_view[ \t]*\(",
    re.M,
)
LEGACY_DECL_RE = re.compile(
    r"^[ \t]*pub[ \t]+(?:static[ \t]+)?[^;\n{]*\b(tmod_(?:" + VIEW_NAMES + r"))\s*\(",
    re.M,
)
LEGACY_IMPL_RE = re.compile(r"^[ \t]*(?:impl|methods)[ \t]+(ct_Tmod\w*)", re.M)


def clean(text):
    """Replace comments and string bodies with spaces, keeping newlines."""
    out = []
    i, n = 0, len(text)
    state = "code"
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state == "code":
            if c == "/" and nxt == "/":
                state = "line"
                out.append("  ")
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "block"
                out.append("  ")
                i += 2
                continue
            if c == '"':
                state = "string"
                out.append(" ")
                i += 1
                continue
            if c == "'":
                state = "char"
                out.append(" ")
                i += 1
                continue
            out.append(c)
            i += 1
        elif state == "line":
            if c == "\n":
                state = "code"
                out.append("\n")
            else:
                out.append(" ")
            i += 1
        elif state == "block":
            if c == "*" and nxt == "/":
                state = "code"
                out.append("  ")
                i += 2
                continue
            out.append("\n" if c == "\n" else " ")
            i += 1
        else:  # string or char literal
            if c == "\\":
                out.append("  ")
                i += 2
                continue
            if (state == "string" and c == '"') or (state == "char" and c == "'"):
                state = "code"
                out.append(" ")
                i += 1
                continue
            out.append("\n" if c == "\n" else " ")
            i += 1
    return "".join(out)


def logical_lines(text):
    """Yield (first_line, joined_logical_line) with bracket-balanced joins."""
    lines = clean(text).split("\n")
    buf, depth, start = [], 0, 1
    for i, line in enumerate(lines, 1):
        if not buf:
            start = i
        buf.append(line)
        depth += (line.count("(") + line.count("[")) - (
            line.count(")") + line.count("]")
        )
        if depth <= 0:
            yield start, " ".join(buf)
            buf, depth = [], 0
    if buf:
        yield start, " ".join(buf)


def impl_ranges(text):
    """Return [(name, start_line, end_line)] for `impl Name { ... }` blocks."""
    s = clean(text)
    ranges = []
    for m in re.finditer(r"^[ \t]*(?:impl|methods)[ \t]+([A-Za-z_]\w*)", s, re.M):
        brace = s.find("{", m.end())
        if brace < 0:
            continue
        depth = 0
        end = -1
        for i in range(brace, len(s)):
            if s[i] == "{":
                depth += 1
            elif s[i] == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        if end < 0:
            continue
        start_line = s.count("\n", 0, m.start()) + 1
        end_line = s.count("\n", 0, end) + 1
        ranges.append((m.group(1), start_line, end_line))
    return ranges


def inside(ranges, line, name_wanted=None):
    for name, a, b in ranges:
        if a <= line <= b and (name_wanted is None or name == name_wanted):
            return True
    return False


def source_files(root):
    files = []
    for pat in ("selfhost/ct-ast/**/*.ct", "lib/core/**/*.ct"):
        files.extend(sorted(root.glob(pat)))
    return files


def measure(root):
    root = Path(root)
    data = {k: 0 for k in METRICS}
    details = {
        "missing_views": [],
        "duplicate_views": [],
        "wrong_view_types": [],
        "unexpected_views": [],
        "mutable_views": [],
        "view_writes": [],
        "host_writes": [],
        "view_method_calls": [],
        "legacy_impls": 0,
    }
    tmod = root / "selfhost" / "ct-ast" / "tir" / "TModule.type.ct"
    if not tmod.is_file():
        raise FileNotFoundError(str(tmod))
    text = tmod.read_text(errors="replace")
    cleaned = clean(text)

    seen = {v: 0 for v in VIEWS}
    const_seen = {v: 0 for v in VIEWS}
    for m in DECL_RE.finditer(cleaned):
        is_const = bool(m.group(2) or m.group(4))
        struct, base = m.group(3), m.group(5)
        if base not in VIEW_STRUCT:
            details["unexpected_views"].append(
                "%s:%d: %s_view returns %s" % (tmod, cleaned.count("\n", 0, m.start()) + 1,
                                               base, struct))
            continue
        seen[base] += 1
        if not is_const:
            data["mutable_views"] += 1
            details["mutable_views"].append(
                "%s:%d: mutable view %s_view returns struct %s *"
                % (tmod, cleaned.count("\n", 0, m.start()) + 1, base, struct))
            continue
        const_seen[base] += 1
        data["const_views"] += 1
        if struct != VIEW_STRUCT[base]:
            details["wrong_view_types"].append(
                "%s:%d: %s_view returns const struct %s *, want %s"
                % (tmod, cleaned.count("\n", 0, m.start()) + 1, base, struct,
                   VIEW_STRUCT[base]))
    for v in VIEWS:
        if const_seen[v] == 0:
            details["missing_views"].append(v + "_view")
        if seen[v] > 1:
            details["duplicate_views"].append(v + "_view")

    data["legacy_accessors"] = len(LEGACY_DECL_RE.findall(cleaned))
    details["legacy_impls"] = len(LEGACY_IMPL_RE.findall(cleaned))

    for path in source_files(root):
        try:
            src = path.read_text(errors="replace")
        except OSError:
            continue
        cleaned_src = clean(src)
        ranges = impl_ranges(src)
        tmodule_vars = set(re.findall(r"struct\s+TModule\s*\*\s*([A-Za-z_]\w*)",
                                      cleaned_src))
        tmodule_vars.update(re.findall(
            r"\b([A-Za-z_]\w*)\s*=\s*(?:[A-Za-z_]\w*::)*TModule::get\s*\(\s*\)",
            cleaned_src))
        for line_no, line in logical_lines(src):
            in_owner = inside(ranges, line_no, "TModule")
            for om in OP_RE.finditer(line):
                op = om.group(0)
                lhs = line[:om.start()]
                if op in ("++", "--"):
                    is_post = bool(VIEW_LHS_RE.search(lhs))
                    is_pre = bool(re.match(
                        r"\s*(?:" + VIEW_CALL_RE.pattern + r"|"
                        + LEGACY_CALL_RE.pattern + r")",
                        line[om.end():]))
                    if is_post or is_pre:
                        data["view_writes"] += 1
                        details["view_writes"].append(
                            "%s:%d: view write (%s)" % (path, line_no, op))
                    else:
                        hm = HOST_LHS_RE.search(lhs)
                        if hm and hm.group(1) in tmodule_vars and not in_owner:
                            data["host_writes"] += 1
                            details["host_writes"].append(
                                "%s:%d: host write via %s (%s)"
                                % (path, line_no, hm.group(1), op))
                        elif (GET_LHS_RE.search(lhs) or GTIR_LHS_RE.search(lhs)) \
                                and not in_owner:
                            data["host_writes"] += 1
                            details["host_writes"].append(
                                "%s:%d: host write via get()/g_tir (%s)"
                                % (path, line_no, op))
                    continue
                if VIEW_LHS_RE.search(lhs):
                    data["view_writes"] += 1
                    details["view_writes"].append(
                        "%s:%d: view write (%s)" % (path, line_no, op))
                hm = HOST_LHS_RE.search(lhs)
                if hm and hm.group(1) in tmodule_vars:
                    if not in_owner:
                        data["host_writes"] += 1
                        details["host_writes"].append(
                            "%s:%d: host write via %s (%s)"
                            % (path, line_no, hm.group(1), op))
                if GET_LHS_RE.search(lhs) or GTIR_LHS_RE.search(lhs):
                    if not in_owner:
                        data["host_writes"] += 1
                        details["host_writes"].append(
                            "%s:%d: host write via get()/g_tir (%s)"
                            % (path, line_no, op))
            if VIEW_CALL_TAIL_RE.search(line) and not inside(ranges, line_no, "TModule"):
                data["view_method_calls"] += 1
                details["view_method_calls"].append(
                    "%s:%d: method call on view result" % (path, line_no))

    return data, details


def summary(data):
    return " ".join("%s=%d" % (k, data[k]) for k in METRICS)


def show(details, verbose):
    lines = []
    for key in ("missing_views", "duplicate_views", "wrong_view_types",
                "unexpected_views", "mutable_views", "view_writes",
                "host_writes", "view_method_calls"):
        items = details[key]
        for item in items if verbose else items[:10]:
            lines.append("  %s: %s" % (key, item))
    if not verbose and any(len(details[k]) > 10 for k in details
                           if isinstance(details[k], list)):
        lines.append("  (use --verbose for every hit)")
    return lines


def parse_expect(raw):
    expect = dict(DEFAULT_EXPECT)
    if not raw:
        return expect
    for part in raw.split(","):
        if not part.strip():
            continue
        if "=" not in part:
            raise ValueError("bad --expect item %r" % part)
        key, val = part.split("=", 1)
        key = key.strip()
        if key not in expect:
            raise ValueError("unknown --expect key %r" % key)
        expect[key] = int(val)
    return expect


def run(root, expect, verbose):
    data, details = measure(root)
    bad = {k: (data[k], expect[k]) for k in METRICS if data[k] != expect[k]}
    return data, details, bad


def report(a):
    data, details = measure(Path(a.root))
    if a.json:
        print(json.dumps({"metrics": data, "details": details}, indent=2,
                         sort_keys=True))
        return 0
    print("oo-view: " + summary(data))
    for line in show(details, a.verbose):
        print(line)
    return 0


def check(a):
    try:
        expect = parse_expect(a.expect)
    except ValueError as e:
        print("oo-view: %s" % e, file=sys.stderr)
        return 2
    data, details, bad = run(Path(a.root), expect, a.verbose)
    if a.json:
        print(json.dumps({"metrics": data, "expect": expect, "bad": bad,
                          "details": details}, indent=2, sort_keys=True))
    if bad:
        print("oo-view: FAIL " + summary(data))
        for key, (got, want) in bad.items():
            print("  %s: got %d, want %d" % (key, got, want))
        for line in show(details, a.verbose):
            print(line)
        return 1
    print("oo-view: OK " + summary(data))
    return 0


BASE_TMODULE = """\
pub struct TirStats { int x; }
pub struct TirFiles { int x; }
pub struct TirPools { int x; }
pub struct TirBody { int x; }
pub struct TirAdt { int x; }
pub struct TGraph { int x; }
impl TModule {
    pub const struct TirStats *stats_view(void) { return &self->stats; }
    pub const struct TirFiles *files_view(void) { return &self->files; }
    pub const struct TirPools *pools_view(void) { return &self->pools; }
    pub const struct TirBody *body_view(void) { return &self->body; }
    pub const struct TirAdt *adt_view(void) { return &self->adt; }
    pub const struct TGraph *graph_view(void) { return &self->graph; }
}
"""

CLEAN_BUILDER = """\
pub int read_one(struct TModule *m)
{
    return m->pools_view()->nunits;
}
"""


def write_tree(root, tmodule, builder):
    tir = root / "selfhost" / "ct-ast" / "tir"
    tir.mkdir(parents=True, exist_ok=True)
    (tir / "TModule.type.ct").write_text(tmodule)
    (tir / "TBuilder.type.ct").write_text(builder)


def selftest():
    work = Path(tempfile.mkdtemp(prefix="oo-view."))
    cases = []

    def case(name, tmodule, builder, expected):
        root = work / name
        write_tree(root, tmodule, builder)
        data, details = measure(root)
        ok = data == expected
        cases.append((name, ok, data, expected))
        return ok

    case("clean", BASE_TMODULE, CLEAN_BUILDER, {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 0,
        "view_writes": 0, "host_writes": 0, "view_method_calls": 0})
    case("mutable-view", BASE_TMODULE.replace(
        "pub const struct TirStats *stats_view", "pub struct TirStats *stats_view"),
        CLEAN_BUILDER, {
        "const_views": 5, "mutable_views": 1, "legacy_accessors": 0,
        "view_writes": 0, "host_writes": 0, "view_method_calls": 0})
    case("view-write", BASE_TMODULE,
         "void f(struct TModule *m) { m->pools_view()->exprs[0].type = 0; }", {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 0,
        "view_writes": 1, "host_writes": 0, "view_method_calls": 0})
    case("view-ored", BASE_TMODULE,
         "void f(struct TModule *m) { m->pools_view()->stmts[0].flags |= 1; }", {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 0,
        "view_writes": 1, "host_writes": 0, "view_method_calls": 0})
    case("host-write",
         BASE_TMODULE,
         "void f(struct TModule *m) { TModule::get()->pools.nunits = 1; }", {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 0,
        "view_writes": 0, "host_writes": 1, "view_method_calls": 0})
    case("view-method", BASE_TMODULE,
         "void f(struct TModule *m) { m->graph_view()->has_cycle(1); }", {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 0,
        "view_writes": 0, "host_writes": 0, "view_method_calls": 1})
    case("legacy", BASE_TMODULE + """
impl ct_TmodLinks {
    pub static struct TirPools *tmod_pools(struct TModule *m) { return &m->pools; }
}
""", CLEAN_BUILDER, {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 1,
        "view_writes": 0, "host_writes": 0, "view_method_calls": 0})
    case("const-only", BASE_TMODULE,
         "void f(struct TModule *m) { m->pools_view()->exprs[0].type = 0; }", {
        "const_views": 6, "mutable_views": 0, "legacy_accessors": 0,
        "view_writes": 1, "host_writes": 0, "view_method_calls": 0})

    shutil.rmtree(work, ignore_errors=True)
    bad = [c for c in cases if not c[1]]
    for name, ok, data, expected in cases:
        print("  %-12s %s %s" % (name, "ok" if ok else "FAIL", summary(data)))
        if not ok:
            print("               want " + " ".join(
                "%s=%d" % (k, expected[k]) for k in METRICS))
    if bad:
        print("check-oo-view selftest: FAIL (%d/%d cases)" % (len(bad), len(cases)))
        return 1
    print("check-oo-view selftest: ok (%d cases)" % len(cases))
    return 0


def main(argv):
    ap = argparse.ArgumentParser(
        description="TModule const-view / writer gate (OO S0-04)")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--expect", default="")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--verbose", action="store_true")
    a = ap.parse_args(argv)

    if a.selftest:
        return selftest()
    root = Path(a.root)
    if not (root / "selfhost" / "ct-ast").is_dir():
        print("oo-view: no selfhost/ct-ast under %s" % root, file=sys.stderr)
        return 2
    try:
        if a.check:
            return check(a)
        if a.report or a.json:
            return report(a)
    except (OSError, ValueError) as e:
        print("oo-view: %s" % e, file=sys.stderr)
        return 2
    ap.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
