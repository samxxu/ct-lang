#!/usr/bin/env python3
"""direct_read_check.py - the four-class direct-read ratchet (REF-1 J-1 §3).

The refactor's representation boundary is measured, not asserted: a consumer
that reaches through `self->lex->`, `->arena->nodes[`, `->sup->` or `->sym->`
is still coupled to the host object's storage.  The J-1 baseline (release tree
`2d444630f`) is 8,746 hit *lines* after comments and string literals are
blanked; the ratchet may only go down.

Judged:
  * lines, not occurrences (a line with two `->sym->` counts once), matching
    the plan §5 thresholds;
  * only `selfhost/ct-ast/**/*.ct` is scanned (generated C, bootstrap, tests
    and examples are not representation consumers);
  * a pattern inside a block comment or a string does not count.

Commands:
    python3 tools/direct_read_check.py --check --max 8746
    python3 tools/direct_read_check.py --check --expect 0     # terminal state
    python3 tools/direct_read_check.py --json                 # report only
    python3 tools/direct_read_check.py --selftest

Exit: 0 pass, 1 a pattern is over its cap, 2 usage/IO.
"""

import argparse
import json
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fn_size import code_view  # noqa: E402 - one code-view definition

TOOL = "direct_read_check"
BASELINE_COMMIT = "2d444630f"
CT_ROOT = os.path.join("selfhost", "ct-ast")
# (pattern, baseline lines) - J-1 §3.1, release tree 2d444630f.
PATTERNS = [
    ("self->lex->", 1975),
    ("->arena->nodes[", 3876),
    ("->sup->", 2261),
    ("->sym->", 634),
]
BASELINE_LINES = sum(n for _, n in PATTERNS)  # 8,746


def iter_units(root):
    base = os.path.join(root, CT_ROOT)
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        for name in sorted(filenames):
            if name.endswith(".ct"):
                yield os.path.join(dirpath, name)


def count_tree(root, patterns=None):
    """Return {pattern: {"lines", "occurrences", "files"}} for one tree."""
    patterns = patterns if patterns is not None else [p for p, _ in PATTERNS]
    items = {}
    for pat in patterns:
        items[pat] = {"lines": 0, "occurrences": 0, "files": 0}
    for path in iter_units(root):
        with open(path, encoding="utf-8", errors="replace") as fh:
            _, code = code_view(fh.read())
        per_file = {}
        for line in code:
            for pat in patterns:
                n = line.count(pat)
                if n:
                    items[pat]["lines"] += 1
                    items[pat]["occurrences"] += n
                    per_file[pat] = True
        for pat in per_file:
            items[pat]["files"] += 1
    return items


def judge(root, max_lines, per_pattern, expect_zero):
    items = count_tree(root)
    total = sum(v["lines"] for v in items.values())
    violations = []
    if expect_zero:
        for pat in sorted(items):
            if items[pat]["lines"]:
                violations.append("%s: %d > 0 (terminal expectation)"
                                  % (pat, items[pat]["lines"]))
        if total:
            violations.append("total %d > 0 (terminal expectation)" % total)
    elif max_lines is not None:
        if total > max_lines:
            violations.append("total %d > %d" % (total, max_lines))
    else:
        for pat in sorted(items):
            cap = per_pattern[pat] if pat in per_pattern else None
            if cap is not None and items[pat]["lines"] > cap:
                violations.append("%s: %d > %d" % (pat, items[pat]["lines"], cap))
    return total, items, violations


def emit_json(total, items, violations):
    doc = {
        "tool": TOOL,
        "baseline": {
            "commit": BASELINE_COMMIT,
            "metric": "lines",
            "total": BASELINE_LINES,
            "patterns": {p: n for p, n in PATTERNS},
        },
        "items": {
            "total_lines": total,
            "patterns": {
                p: {k: items[p][k] for k in ("lines", "occurrences", "files")}
                for p in sorted(items)
            },
        },
        "violations": violations,
    }
    print(json.dumps(doc, indent=2, sort_keys=True))


def write_fixture(root, lines):
    path = os.path.join(root, CT_ROOT, "frontend", "parse", "Expr.h.ct")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("namespace frontend::parse;\n")
        fh.write("\n".join(lines))
        fh.write("\n")


def selftest():
    """Cover the J-1 §3.4 negative table."""
    fails = []

    def case(name, lines, want_red, argv):
        with tempfile.TemporaryDirectory() as root:
            write_fixture(root, lines)
            ns = argparse.Namespace(root=root)
            cap = None
            expect_zero = False
            per = {}
            if "--max" in argv:
                cap = int(argv[argv.index("--max") + 1])
            if "--expect" in argv:
                expect_zero = True
            del ns
            _, _, violations = judge(root, cap, per, expect_zero)
            if want_red and not violations:
                fails.append("%s: expected red, got green" % name)
            if not want_red and violations:
                fails.append("%s: expected green, got %s" % (name, violations[0]))

    # 1. one line above the cap is red.
    case("over cap", ["x = self->lex->a;"] * 3, True, ["--max", "2"])
    # 2. a comment-only hit is not counted.
    case("comment ignored", ["/* ->sup-> ->sup-> */", "x = 1;"], False,
         ["--max", "0"])
    # 3. two occurrences on one line count once.
    case("two per line", ["x = a->sym->b + c->sym->d;"], False, ["--max", "1"])
    # 4. --expect 0 on a clean sample is green.
    case("expect zero clean", ["x = 1;"], False, ["--expect", "0"])
    # 5. --expect 0 with a hit is red.
    case("expect zero dirty", ["x = a->sup->b;"], True, ["--expect", "0"])

    # 6. --max and --expect together are a usage error (rc=2).
    with tempfile.TemporaryDirectory() as root:
        write_fixture(root, ["x = 1;"])
        rc = main(["--check", "--max", "1", "--expect", "0", "--root", root])
        if rc != 2:
            fails.append("--max + --expect: expected rc=2, got %d" % rc)

    if fails:
        for f in fails:
            print("direct_read_check selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("direct_read_check: selftest ok (over-cap red, comment ignored, "
          "line metric, --expect 0 both ways, --max/--expect rc=2)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--max", type=int)
    ap.add_argument("--expect", type=int)
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)

    if args.selftest:
        return selftest()
    if args.max is not None and args.expect is not None:
        print("direct_read_check: --max and --expect are mutually exclusive",
              file=sys.stderr)
        return 2
    if args.expect is not None and args.expect != 0:
        print("direct_read_check: --expect only accepts 0", file=sys.stderr)
        return 2
    if not os.path.isdir(os.path.join(args.root, CT_ROOT)):
        print("direct_read_check: no %s under %s" % (CT_ROOT, args.root),
              file=sys.stderr)
        return 2
    if not args.check and not args.json:
        ap.print_usage(sys.stderr)
        return 2

    total, items, violations = judge(
        args.root, args.max, {p: n for p, n in PATTERNS},
        args.expect is not None)

    if args.json:
        emit_json(total, items, violations)
    if args.check:
        for pat in sorted(items):
            print("direct_read_check: %-20s lines %5d  occurrences %5d  files %3d"
                  % (pat, items[pat]["lines"], items[pat]["occurrences"],
                     items[pat]["files"]))
        if args.max is not None:
            print("direct_read_check: total %d/%d (cap %d, baseline %d)"
                  % (total, args.max, args.max, BASELINE_LINES))
        elif args.expect is not None:
            print("direct_read_check: total %d (terminal expectation 0)"
                  % total)
        else:
            print("direct_read_check: total %d (baseline %d, report only)"
                  % (total, BASELINE_LINES))

    for v in violations:
        print("direct_read_check: FAIL: %s" % v, file=sys.stderr)
    if args.check:
        return 1 if violations else 0
    # Report-only --json still signals violations? No: J-1 says --check
    # without a cap only reports (rc=0).
    return 0


if __name__ == "__main__":
    sys.exit(main())
