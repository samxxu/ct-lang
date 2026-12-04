#!/usr/bin/env python3
"""fn_size.py - the SH-127 giant-function ratchet (FR-01).

The architecture debt this gate guards is a *function* that grows until a
reviewer can no longer hold it in one pass. SH-127 splits `parse_postfix` by
expression form and `Lower::lw_one_stmt` by statement kind, and records the
caps for every piece; SH-126 B4 does the same for `parse_primary` and
`Module::build_main`, so every reviewed giant has a machine-checked number
instead of prose.

Enforced (`--check`):
  * `parse_postfix` in `frontend/parse/Expr.h.ct` <= 400 lines (SH-127
    acceptance);
  * every `pf_*` extraction of that split <= 400 lines -- a "split" that
    leaves a 900-line helper is the same debt under a new name;
  * `lw_one_stmt` in `backend/lir/LowerStmt.h.ct` <= 500 lines (the SH-127 cap
    for the later functions; SH-126 B4 moved the statement walker into its own
    unit) and every `lw_stmt_*` slice <= 500.

  * SH-126 B4: `parse_primary` in `frontend/parse/Expr.h.ct` <= 150 lines and
    every `pp_*` extraction of that split <= 400 lines.
  * SH-126 B4: `Module::build_main` in `frontend/module/Module.h.ct` <= 150
    lines and every `br_*` stage helper <= 400 lines.

The line count is signature line through closing brace inclusive, so the
number matches the SH-127 issue's own measurement (`parse_postfix` "~1658
lines"). Only single-line function declarators are measured; a multi-line
one is skipped, never guessed -- every tracked function has a one-line
signature.

Usage:
    python3 tools/fn_size.py --check [--root R]
    python3 tools/fn_size.py --selftest
Exit: 0 ok, 1 a cap is exceeded or the selftest misbehaves, 2 usage.
"""

import argparse
import json
import os
import re
import sys
import tempfile

TRACKED = {
    ("frontend/parse/Expr.h.ct", "parse_postfix"): 400,
    ("backend/lir/LowerStmt.h.ct", "lw_one_stmt"): 500,
    # SH-126 B3: the Stmt side of the same debt. SH-127 split the Lower
    # statement walker; `parse_stmt` is the parser-side counterpart.
    ("frontend/parse/Stmt.h.ct", "parse_stmt"): 150,
    # SH-126 B4: the primary side of the same debt. SH-127 split the postfix
    # forms; the leading-token dispatcher is its counterpart.
    ("frontend/parse/Expr.h.ct", "parse_primary"): 150,
    # SH-126 B4: the build driver. The split turns the monolithic command
    # body into a run context plus one stage per responsibility; the
    # dispatcher that remains is capped like the parser dispatchers.
    ("frontend/module/Module.h.ct", "build_main"): 150,
}
# (prefix, cap): the parse_postfix pieces keep the 400-line acceptance cap;
# the lw_one_stmt slices get the issue's 500-line cap for the later functions;
# the parse_stmt slices use the same 400-line acceptance cap.
HELPERS = [("pf_", 400), ("lw_stmt_", 500), ("ps_", 400), ("pp_", 400),
           ("br_", 400)]
CT_ROOT = os.path.join("selfhost", "ct-ast")

# A single-line declarator: at column 0 (a free function) or at exactly four
# spaces (a trait-impl method), a return type and a name. The body brace is
# either at the end of the line or alone on the next one (the project's
# style). `impl ... {`, trait prototypes (`...);`) and statement lines inside a
# body (>= 8 spaces) never match.
FUNC = re.compile(
    r"^(?P<indent> {0,4})(?P<ret>[A-Za-z_][A-Za-z0-9_:<>,\* \[\]]*?\s+)"
    r"(?P<name>[A-Za-z_][A-Za-z0-9_]*)\s*\([^;]*\)\s*(?P<brace>\{\s*)?$"
)


def code_view(text):
    """Return one code-only rendering of a whole file (comments and quoted
    text blanked) and the original lines, so a multi-line comment cannot leak
    a brace into the count."""
    raw = text.splitlines(True)
    out = []
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i + 2)
            if j < 0:
                j = n
            out.append(" " * (j - i))
            i = j
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            if j < 0:
                j = n
            else:
                j += 2
            out.append("".join("\n" if ch == "\n" else " "
                               for ch in text[i:j]))
            i = j
            continue
        if c in "\"'":
            q = c
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2
                    continue
                if text[j] == q:
                    j += 1
                    break
                j += 1
            out.append(" " * (j - i))
            i = j
            continue
        out.append(c)
        i += 1
    code = "".join(out).splitlines(True)
    return raw, code


def scan(path):
    """Yield (name, start, end) for every measured function in one .ct file."""
    with open(path, encoding="utf-8", errors="replace") as fh:
        raw, code_lines = code_view(fh.read())
    funcs = []
    depth = 0
    cur = None
    pending = None
    for idx, text in enumerate(raw):
        lineno = idx + 1
        text = text.rstrip("\n")
        code = code_lines[idx].rstrip("\n") if idx < len(code_lines) else ""
        if cur is None and pending is None:
            m = FUNC.match(text)
            if m:
                if m.group("brace"):
                    cur = [m.group("name"), lineno, depth]
                else:
                    pending = [m.group("name"), lineno, depth]
        elif cur is None and pending is not None:
            if re.match(r"^\s*\{\s*$", code):
                cur = pending
                pending = None
            else:
                pending = None
                m = FUNC.match(text)
                if m:
                    if m.group("brace"):
                        cur = [m.group("name"), lineno, depth]
                    else:
                        pending = [m.group("name"), lineno, depth]
        if cur is not None:
            depth += code.count("{") - code.count("}")
            if depth == cur[2]:
                funcs.append((cur[0], cur[1], lineno))
                cur = None
        else:
            depth += code.count("{") - code.count("}")
            if depth < 0:
                depth = 0
    return funcs


def measure(root):
    """name -> (path, start, end, lines) over the ct-ast tree."""
    found = {}
    base = os.path.join(root, CT_ROOT)
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith(".ct"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, base)
            for fn, start, end in scan(path):
                found[(rel, fn)] = (start, end, end - start + 1)
    return found


def judge(root):
    """Return (errors, lines) for one tree."""
    errors = []
    report = []
    found = measure(root)
    for (rel, fn), cap in sorted(TRACKED.items()):
        rec = found.get((rel, fn))
        if rec is None:
            errors.append("tracked function %s in %s was not found" % (fn, rel))
            continue
        start, end, lines = rec
        if lines > cap:
            errors.append("%s in %s is %d lines (cap %d), at line %d"
                          % (fn, rel, lines, cap, start))
        else:
            report.append("%s %d/%d lines" % (fn, lines, cap))
    # Every split helper is capped too.
    for prefix, cap in HELPERS:
        helpers = 0
        for (rel, fn), (start, end, lines) in sorted(found.items()):
            if not fn.startswith(prefix):
                continue
            helpers += 1
            if lines > cap:
                errors.append("helper %s in %s is %d lines (cap %d), at line %d"
                              % (fn, rel, lines, cap, start))
        report.append("%d %s* helpers, all within %d lines"
                      % (helpers, prefix, cap))
    return errors, report


def write_fixture(root, name, body_lines, rel="frontend/parse/Expr.h.ct"):
    path = os.path.join(root, CT_ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    body = "".join("    n = n + 1;\n" for _ in range(body_lines - 2))
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("static int %s(void)\n{\n%s}\n" % (name, body))
        if rel.endswith("LowerStmt.h.ct") and name != "lw_one_stmt":
            fh.write("\nstatic int lw_one_stmt(struct Lower *w, int tsid)\n"
                     "{\n    return 0;\n}\n")
        if rel.endswith("Expr.h.ct"):
            # Every fixture carries the other tracked function of this file, so
            # the check measures the fixture it was built for instead of
            # reporting a missing tracked function.
            if name != "parse_postfix":
                fh.write("\nstatic int parse_postfix(void)\n"
                         "{\n    return 0;\n}\n")
            if name != "parse_primary":
                fh.write("\nstatic int parse_primary(void)\n"
                         "{\n    return 0;\n}\n")


def write_expr_stub(root):
    path = os.path.join(root, CT_ROOT, "frontend", "parse", "Expr.h.ct")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("static int parse_postfix(void)\n{\n    return 0;\n}\n")
        fh.write("\nstatic int parse_primary(void)\n{\n    return 0;\n}\n")


def write_stmt_helper_fixture(root, name, body_lines):
    """A helper in Stmt.h.ct beside the tracked `parse_stmt` stub."""
    write_fixture(root, name, body_lines, "frontend/parse/Stmt.h.ct")
    path = os.path.join(root, CT_ROOT, "frontend", "parse", "Stmt.h.ct")
    with open(path, "a", encoding="utf-8") as fh:
        fh.write("\nstatic int parse_stmt(void)\n{\n    return 0;\n}\n")


def write_stmt_stub(root):
    """Every selftest tree carries the Stmt tracked function too."""
    path = os.path.join(root, CT_ROOT, "frontend", "parse", "Stmt.h.ct")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("static int parse_stmt(void)\n{\n    return 0;\n}\n")


def write_module_stub(root):
    path = os.path.join(root, CT_ROOT, "frontend", "module", "Module.h.ct")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("static int build_main(void)\n{\n    return 0;\n}\n")


def write_module_fixture(root, name, body_lines):
    path = os.path.join(root, CT_ROOT, "frontend", "module", "Module.h.ct")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    body = "".join("    n = n + 1;\n" for _ in range(body_lines - 2))
    text = "static int %s(void)\n{\n%s}\n" % (name, body)
    if name != "build_main":
        text += "\nstatic int build_main(void)\n{\n    return 0;\n}\n"
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def write_lw_stub(root):
    """Every selftest tree carries the second tracked function, so the check
    measures the fixture it was built for instead of reporting it missing."""
    path = os.path.join(root, CT_ROOT, "backend", "lir", "LowerStmt.h.ct")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("static int lw_one_stmt(struct Lower *w, int tsid)\n"
                 "{\n    return 0;\n}\n")


def selftest():
    fails = []

    def expect(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_expr_stub(root)
            write_lw_stub(root)
            write_stmt_stub(root)
            write_module_stub(root)
            make(root)
            errors, _ = judge(root)
            if want_errors and not errors:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))

    expect("a 420-line parse_postfix is red",
           lambda r: write_fixture(r, "parse_postfix", 420), True)
    expect("a 399-line parse_postfix is green",
           lambda r: write_fixture(r, "parse_postfix", 399), False)
    expect("a 401-line pf_helper is red",
           lambda r: write_fixture(r, "pf_giant", 401), True)
    expect("a 151-line parse_primary is red",
           lambda r: write_fixture(r, "parse_primary", 151), True)
    expect("a 149-line parse_primary is green",
           lambda r: write_fixture(r, "parse_primary", 149), False)
    expect("a 401-line pp helper is red",
           lambda r: write_fixture(r, "pp_giant", 401), True)
    expect("a 399-line pp helper is green",
           lambda r: write_fixture(r, "pp_ok", 399), False)
    expect("a 501-line lw_stmt helper is red",
           lambda r: write_fixture(r, "lw_stmt_giant", 501,
                                   "backend/lir/LowerStmt.h.ct"), True)
    expect("a 450-line lw_stmt helper is green",
           lambda r: write_fixture(r, "lw_stmt_ok", 450,
                                   "backend/lir/LowerStmt.h.ct"), False)
    expect("a 151-line parse_stmt is red",
           lambda r: write_fixture(r, "parse_stmt", 151,
                                   "frontend/parse/Stmt.h.ct"), True)
    expect("a 149-line parse_stmt is green",
           lambda r: write_fixture(r, "parse_stmt", 149,
                                   "frontend/parse/Stmt.h.ct"), False)
    expect("a 400-line ps helper is red",
           lambda r: write_stmt_helper_fixture(r, "ps_giant", 400), True)
    expect("a 399-line ps helper is green",
           lambda r: write_stmt_helper_fixture(r, "ps_ok", 399), False)
    expect("a 151-line build_main is red",
           lambda r: write_module_fixture(r, "build_main", 151), True)
    expect("a 149-line build_main is green",
           lambda r: write_module_fixture(r, "build_main", 149), False)
    expect("a 401-line br_ helper is red",
           lambda r: write_module_fixture(r, "br_giant", 401), True)
    expect("a 399-line br_ helper is green",
           lambda r: write_module_fixture(r, "br_ok", 399), False)

    with tempfile.TemporaryDirectory() as root:
        write_lw_stub(root)
        write_stmt_stub(root)
        write_module_stub(root)
        write_fixture(root, "parse_postfix", 399)
        path = os.path.join(root, CT_ROOT, "frontend", "parse", "Expr.h.ct")
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nstatic int pf_ok(void)\n{\n    return 1;\n}\n")
        errors, _ = judge(root)
        if errors:
            fails.append("a split tree with parse_postfix + pf_ok was red: %s"
                         % errors[0])

    # REF-1 J-1 §4.5: --all boundary, comment braces, multi-line declarator
    # and the baseline ratchet.
    rel = "frontend/parse/Big.h.ct"

    def all_case(name, lines, want_red, cap=250, baseline=None,
                 want_measured=None, want_lines=None):
        with tempfile.TemporaryDirectory() as root:
            path = os.path.join(root, CT_ROOT, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write("".join(lines))
            items, errors, _ = all_judge(root, cap, None, baseline or {})
            if want_red and not errors:
                fails.append("%s: expected red, got green" % name)
            if not want_red and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            if want_measured is not None:
                got = [i for i in items if i["name"] == want_measured]
                if not got:
                    fails.append("%s: %s was not measured" % (name,
                                                               want_measured))
                else:
                    expected = (want_lines if want_lines is not None
                                else sum(s.count("\n") for s in lines))
                    if got[0]["lines"] != expected:
                        fails.append("%s: measured %d, expected %d"
                                     % (name, got[0]["lines"], expected))

    def fn(name, body_lines):
        out = ["static int %s(void)\n{\n" % name]
        out += ["    n = n + 1;\n" for _ in range(body_lines - 3)]
        out += ["}\n"]
        return out

    all_case("251-line function is red", fn("big", 251), True)
    all_case("250-line function is green", fn("ok", 250), False,
             want_measured="ok")
    all_case("300-line function with a brace-comment is green at 250",
             ["/* } { } */\n"] + fn("okc", 249), False,
             want_measured="okc", want_lines=249)
    all_case("multi-line declarator is unmeasured",
             ["static int\n", "multi(int x)\n", "{\n", "    return 0;\n", "}\n"],
             False)
    all_case("baseline pins a 260-line function",
             fn("pinned", 260), False,
             baseline={(rel, "pinned"): 260}, want_measured="pinned")
    all_case("baseline does not excuse growth past the pin",
             fn("pinned", 261), True,
             baseline={(rel, "pinned"): 260})
    all_case("baseline does not excuse a new giant",
             fn("newgiant", 260), True, baseline={(rel, "pinned"): 260})

    if fails:
        for f in fails:
            print("fn_size selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("fn_size: selftest ok (oversized parse_postfix/parse_primary/"
          "parse_stmt/build_main/helper red, split tree green; --all "
          "251/250 boundary, comment braces, multi-line declarator, "
          "baseline ratchet)")
    return 0


# ---------------------------------------------------------------------------
# REF-1 J-1 §4: --all (whole tree) and --prefix (new/changed functions).
# ---------------------------------------------------------------------------
BASELINE_COMMIT = "2d444630f"


def load_baseline(path):
    """Read `<rel>\t<name>\t<lines>` rows. Returns {(rel, name): lines}."""
    allow = {}
    if not path:
        return allow
    with open(path, encoding="utf-8") as fh:
        for lineno, line in enumerate(fh, 1):
            text = line.strip()
            if not text or text.startswith("#"):
                continue
            parts = text.split("\t")
            if len(parts) != 3:
                raise SystemExit("fn_size: %s:%d: expected path<TAB>name<TAB>lines"
                                 % (path, lineno))
            rel, name, lines = parts
            allow[(rel, name)] = int(lines)
    return allow


def all_judge(root, cap, prefixes=None, baseline=None):
    """Return (items, violations, baselined) for --all / --prefix.

    `prefixes` limits the functions checked (None = every function).  A
    baseline row pins an existing over-cap function to its *current* size: it
    is allowed only while the function does not grow past the pinned line
    count, so the ratchet cannot be used to excuse a new giant.
    """
    baseline = baseline or {}
    items = []
    violations = []
    baselined = []
    for (rel, name), (start, end, lines) in sorted(measure(root).items()):
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        items.append({"file": rel, "name": name, "start": start,
                      "lines": lines})
        if lines <= cap:
            continue
        pinned = baseline.get((rel, name))
        if pinned is not None and lines <= pinned:
            baselined.append({"file": rel, "name": name, "start": start,
                              "lines": lines, "pinned": pinned})
            continue
        violations.append(
            "%s in %s is %d lines (cap %d), at line %d"
            % (name, rel, lines, cap, start))
    return items, violations, baselined


def check_all(root, cap, prefixes, baseline_path, as_json):
    baseline = load_baseline(baseline_path)
    items, violations, baselined = all_judge(root, cap, prefixes, baseline)
    if as_json:
        print(json.dumps({
            "tool": "fn_size",
            "baseline": BASELINE_COMMIT,
            "max": cap,
            "prefixes": prefixes or [],
            "items": items,
            "baselined": baselined,
            "violations": violations,
        }, indent=2, sort_keys=True))
    else:
        print("fn_size: %d function(s) measured, cap %d, baseline %s"
              % (len(items), cap, BASELINE_COMMIT))
        for b in baselined:
            print("fn_size: baselined %s in %s %d/%d lines (cap %d)"
                  % (b["name"], b["file"], b["lines"], b["pinned"], cap))
    for v in violations:
        print("fn_size: FAIL: " + v, file=sys.stderr)
    return 1 if violations else 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    ap.add_argument("--all", action="store_true",
                    help="measure every function in the tree")
    ap.add_argument("--prefix", default="",
                    help="comma-separated function-name prefixes")
    ap.add_argument("--max", type=int)
    ap.add_argument("--baseline", default="",
                    help="pin existing over-cap functions (<rel>TAB<name>TAB<lines>)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if args.all or args.prefix:
        if args.max is None:
            ap.print_usage(sys.stderr)
            return 2
        prefixes = [p for p in args.prefix.split(",") if p]
        return check_all(args.root, args.max, prefixes or None,
                         args.baseline, args.json)
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors, report = judge(args.root)
    for line in report:
        print("fn_size: " + line)
    for e in errors:
        print("fn_size: FAIL: " + e, file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
