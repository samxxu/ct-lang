#!/usr/bin/env python3
"""SH-231 P1-SCHEMA: `ct lint` rule registry gate (TSV schema v1).

The registry `tools/gates/ct_lint_rules.tsv` is the one definition consumed by
both the Python gates and the Ct `ct lint` subcommand. This gate freezes the
schema and the P1 nine rule IDs:

  1. file exists and has at least the nine P1 rules;
  2. every non-comment row has exactly 8 TAB-separated columns:
     rule_id, severity, category, signal, title, message, fix_hint, autofix;
  3. rule_id matches CT-STYLE-NNN and is unique; the P1 IDs 001..009 exist;
  4. severity in error|warn|info, autofix in yes|no;
  5. category in the frozen P1 category set;
  6. signal is "-" or a comma-separated list of known gate signal names;
  7. title/message/fix_hint are non-empty and carry no TBD/TODO placeholder.

Usage:
  ct_lint_rules_check.py [--root R] [--file PATH]   check the registry
  ct_lint_rules_check.py --selftest                 positive/negative fixtures

Exit: 0 pass, 1 violation, 2 usage/IO.
"""
import argparse
import os
import re
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
REGISTRY = os.path.join("tools", "gates", "ct_lint_rules.tsv")

COLUMNS = ("rule_id", "severity", "category", "signal",
           "title", "message", "fix_hint", "autofix")
SEVERITIES = ("error", "warn", "info")
CATEGORIES = ("libc-direct", "manual-memory", "dispatch-chain",
              "container-shape", "function-shape", "naming",
              "callback-style", "synthetic-cast")
SIGNALS = ("libc_ratchet", "dogfood_adt", "free_fn_check", "check_naming")
AUTOFIX = ("yes", "no")
P1_IDS = tuple("CT-STYLE-%03d" % n for n in range(1, 10))
RULE_RE = re.compile(r"^CT-STYLE-[0-9]{3}$")


def validate_text(text):
    """Return (rows, errors) for the registry text."""
    rows = []
    errors = []
    seen = {}
    for lineno, raw in enumerate(text.splitlines(), 1):
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        parts = raw.split("\t")
        if len(parts) != len(COLUMNS):
            errors.append("line %d: expected %d columns, got %d"
                          % (lineno, len(COLUMNS), len(parts)))
            continue
        row = dict(zip(COLUMNS, parts))
        rid = row["rule_id"]
        if not RULE_RE.match(rid):
            errors.append("line %d: rule_id %r is not CT-STYLE-NNN" % (lineno, rid))
        if rid in seen:
            errors.append("line %d: duplicate rule_id %s (first at line %d)"
                          % (lineno, rid, seen[rid]))
        seen.setdefault(rid, lineno)
        if row["severity"] not in SEVERITIES:
            errors.append("line %d: severity %r is not one of %s"
                          % (lineno, row["severity"], "|".join(SEVERITIES)))
        if row["category"] not in CATEGORIES:
            errors.append("line %d: category %r is not a frozen P1 category"
                          % (lineno, row["category"]))
        sig = row["signal"]
        if sig != "-":
            names = sig.split(",")
            for name in names:
                if name not in SIGNALS:
                    errors.append("line %d: unknown signal %r" % (lineno, name))
        if row["autofix"] not in AUTOFIX:
            errors.append("line %d: autofix %r is not yes|no"
                          % (lineno, row["autofix"]))
        for col in ("title", "message", "fix_hint"):
            val = row[col]
            if not val.strip():
                errors.append("line %d: %s is empty" % (lineno, col))
            elif "TBD" in val or "TODO" in val:
                errors.append("line %d: %s carries a TBD/TODO placeholder"
                              % (lineno, col))
        rows.append(row)
    missing = [rid for rid in P1_IDS if rid not in seen]
    if missing:
        errors.append("missing P1 rule id(s): %s" % ", ".join(missing))
    if len(rows) < len(P1_IDS):
        errors.append("registry has %d rule(s), expected at least %d"
                      % (len(rows), len(P1_IDS)))
    return rows, errors


def check(root, path, quiet=False):
    if not os.path.isabs(path):
        path = os.path.join(root, path)
    if not os.path.isfile(path):
        if not quiet:
            print("ct-lint-rules: FAIL: %s is missing" % path, file=sys.stderr)
        return 1
    with open(path, encoding="utf-8") as fh:
        rows, errors = validate_text(fh.read())
    if errors:
        for err in errors:
            print("ct-lint-rules: FAIL: %s" % err, file=sys.stderr)
        print("ct-lint-rules: FAIL (%d issue(s))" % len(errors), file=sys.stderr)
        return 1
    ids = sorted(r["rule_id"] for r in rows)
    print("ct-lint-rules: OK (%d rules, schema v1, %s..%s)"
          % (len(rows), ids[0], ids[-1]))
    return 0


GOOD = """# fixture
CT-STYLE-001\terror\tlibc-direct\tlibc_ratchet\tt1\tm1\tf1\tno
CT-STYLE-002\terror\tlibc-direct\tlibc_ratchet\tt2\tm2\tf2\tno
CT-STYLE-003\terror\tmanual-memory\tlibc_ratchet\tt3\tm3\tf3\tno
CT-STYLE-004\twarn\tdispatch-chain\tdogfood_adt\tt4\tm4\tf4\tno
CT-STYLE-005\twarn\tcontainer-shape\tlibc_ratchet\tt5\tm5\tf5\tno
CT-STYLE-006\twarn\tfunction-shape\tfree_fn_check\tt6\tm6\tf6\tno
CT-STYLE-007\twarn\tnaming\tcheck_naming\tt7\tm7\tf7\tno
CT-STYLE-008\tinfo\tcallback-style\t-\tt8\tm8\tf8\tno
CT-STYLE-009\twarn\tsynthetic-cast\tdogfood_adt\tt9\tm9\tf9\tno
"""


def selftest():
    cases = []
    _rows, errs = validate_text(GOOD)
    cases.append(("positive fixture", errs, 0))
    bad_cases = {
        "missing column": GOOD.replace("\tf9\tno", "\tno"),
        "duplicate id": GOOD.replace("CT-STYLE-002", "CT-STYLE-001"),
        "bad severity": GOOD.replace("\terror\tlibc-direct", "\tfatal\tlibc-direct", 1),
        "bad category": GOOD.replace("\tlibc-direct\t", "\tunknown-cat\t", 1),
        "bad autofix": GOOD.replace("\tf1\tno", "\tf1\tmaybe"),
        "empty fix_hint": GOOD.replace("\tm1\tf1\t", "\tm1\t\t"),
        "placeholder message": GOOD.replace("\tm1\t", "\tTODO m1\t"),
        "bad rule id": GOOD.replace("CT-STYLE-003", "STYLE-003"),
        "unknown signal": GOOD.replace("libc_ratchet", "no_such_signal", 1),
    }
    for name, text in bad_cases.items():
        _rows, errs = validate_text(text)
        cases.append((name, errs, 1))
    missing = "\n".join(GOOD.splitlines()[:-1]) + "\n"
    _rows, errs = validate_text(missing)
    cases.append(("missing P1 id", errs, 1))
    failed = 0
    for name, errs, want_red in cases:
        got_red = 1 if errs else 0
        if got_red != want_red:
            print("ct-lint-rules selftest: FAIL: %s (expected %s, got %s)"
                  % (name, "red" if want_red else "green",
                     "red" if got_red else "green"), file=sys.stderr)
            failed += 1
    # The check CLI must also fail closed on a missing file.
    with tempfile.TemporaryDirectory() as td:
        rc = check(td, "no-such-file.tsv", quiet=True)
        if rc == 0:
            print("ct-lint-rules selftest: FAIL: missing file was green",
                  file=sys.stderr)
            failed += 1
    if failed:
        print("ct-lint-rules selftest: FAIL (%d failure(s))" % failed,
              file=sys.stderr)
        return 1
    print("ct-lint-rules selftest: ok (%d cases)" % (len(cases) + 1))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=ROOT)
    ap.add_argument("--file", default=REGISTRY)
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    return check(args.root, args.file)


if __name__ == "__main__":
    sys.exit(main())
