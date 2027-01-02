#!/usr/bin/env python3
"""check_ref2_w12.py - REF-2 W12: D-052 exception removal + full DoD closeout.

W11 took the generated `Symbols` header from 90 to the ten session facades.
W12 closes the wave:

  1. `tools/ref1-externals-baseline.tsv` pins Lexer 6 / Arena 5 / Symbols 10;
     `module_check --externals` enforces the cap *and* the only-down baseline
     (a rise is red, and a stale row below the actual count is red too);
  2. the D-052 registered exception is gone: `--externals` returns 0 with the
     exact 6/5/10 counts;
  3. `--two-instance` reports 30 behaviour types and at least the six real
     `symbols_new` fixtures (Symbols + four registries + AliasExport);
  4. `--opaque` 6/1/0, `--types`, `--tree`, `--check --recursive` (14 modules,
     0 cycles), `--limits 12/12`, `direct_read --expect 0`, `--exports` and
     `sym_layout --check` are green;
  5. `fn_size --all --max 250` is green (the W12 split of `parse_record_def`);
  6. the release doc/version set says 1.3.4 and REF-2 complete, tag pending.

`--selftest` exercises the baseline parser in memory (missing row, lowered row,
stale row) and does not touch the tree.

Usage: python3 test/ref1/check_ref2_w12.py [--selftest]
Exit: 0 pass, 1 fail, 2 usage/IO.
"""

import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASELINE = "tools/ref1-externals-baseline.tsv"
MAIN = "selfhost/ct-ast/main.ct"
# CT-GOV-2: decisions are governance material; resolve via env + pointer table.
DECISIONS_DIR = os.environ.get("CT_DECISIONS_DIR") or os.path.join(
    ROOT, "docs", "decisions")
GOV_MAP = os.path.join(ROOT, "docs", "governance-map.tsv")
FIXTURES = "test/ast/two_instance"
TARGET = {"Lexer": 6, "Arena": 5, "Symbols": 10}
REAL_REQUIRED = {"Symbols", "TmplReg", "InstReg", "ImplReg", "AdtReg", "AliasExport"}


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
        return fh.read()


def governance_mapped(rel):
    if not os.path.isfile(GOV_MAP):
        return False
    rel = rel.replace(os.sep, "/")
    with open(GOV_MAP, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            key = line.split("\t")[0].strip().rstrip("/")
            if rel == key or rel.startswith(key + "/"):
                return True
    return False


def read_decision(name):
    path = os.path.join(DECISIONS_DIR, name)
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def run(args):
    return subprocess.run(args, cwd=ROOT, text=True, capture_output=True)


def parse_baseline(text):
    rows = {}
    for lineno, raw in enumerate(text.splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        if len(parts) != 2 or not parts[1].isdigit():
            raise ValueError("line %d: expected `<leaf> <count>`" % lineno)
        rows[parts[0]] = int(parts[1])
    return rows


def check_baseline_text(text):
    failures = []
    try:
        rows = parse_baseline(text)
    except ValueError as exc:
        return ["externals baseline: %s" % exc]
    if rows != TARGET:
        failures.append("externals baseline is %r, want %r" % (rows, TARGET))
    return failures


def check_tool_ratchet():
    """The three D-054 §6 negatives: over cap, over baseline, stale baseline."""
    failures = []
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import module_check as mc  # noqa: E402

    headers = os.path.join(ROOT, "bootstrap", "ct-ast")
    errors, counts = mc.check_externals(headers, ["Lexer", "Arena", "Symbols"],
                                        dict(TARGET), dict(TARGET))
    if errors:
        failures.append("externals at cap+baseline: %s" % errors[0])
    if counts != TARGET:
        failures.append("externals counts are %r, want %r" % (counts, TARGET))
    errors, _ = mc.check_externals(headers, ["Symbols"], {"Symbols": 9},
                                   {"Symbols": 9})
    if not any("Symbols header externals 10 > 9" in e for e in errors):
        failures.append("externals over cap: expected red")
    errors, _ = mc.check_externals(headers, ["Symbols"], {"Symbols": 10},
                                   {"Symbols": 9})
    if not any("Symbols header externals 10 > baseline 9" in e for e in errors):
        failures.append("externals over baseline: expected red")
    errors, _ = mc.check_externals(headers, ["Symbols"], {"Symbols": 10},
                                   {"Symbols": 11})
    if not any("Symbols header externals 10 < baseline 11" in e for e in errors):
        failures.append("externals stale baseline: expected red")
    return failures


def check_real_fixtures():
    failures = []
    real = []
    for name in sorted(os.listdir(os.path.join(ROOT, FIXTURES))):
        if not name.endswith(".ct"):
            continue
        text = open(os.path.join(ROOT, FIXTURES, name), encoding="utf-8").read()
        if "TWO-INSTANCE-REAL:" in text:
            real.append(name[:-3])
    if len(real) < len(REAL_REQUIRED):
        failures.append("only %d real two-instance fixtures: %s"
                        % (len(real), ", ".join(real) or "-"))
    missing = sorted(REAL_REQUIRED - set(real))
    if missing:
        failures.append("missing real fixtures: %s" % ", ".join(missing))
    return failures


def check_commands():
    failures = []
    py = sys.executable

    def one(label, args, needles, forbid_fail=True):
        r = run(args)
        out = r.stdout + r.stderr
        if r.returncode != 0:
            failures.append("%s rc=%d: %s" % (label, r.returncode,
                                              out.strip().splitlines()[:1]))
        for needle in needles:
            if not re.search(needle, out):
                failures.append("%s: missing %r" % (label, needle))
        if forbid_fail and "FAIL" in out:
            failures.append("%s: reports FAIL" % label)

    one("externals", [py, "tools/module_check.py", "--externals",
                      "--leaves", "Lexer,Arena,Symbols"],
        [r"Lexer\s+externals\s+6\b", r"Arena\s+externals\s+5\b",
         r"Symbols\s+externals\s+10\b"])
    one("two-instance", [py, "tools/module_check.py", "--two-instance"],
        [r"30 behaviour type\(s\)"])
    one("opaque", [py, "tools/module_check.py", "--opaque",
                   "--leaves", "Lexer,Arena,Symbols"],
        [r"Lexer\s+methods\s+6\b", r"Arena\s+methods\s+1\b",
         r"Symbols\s+methods\s+0\b"])
    one("types", [py, "tools/module_check.py", "--types"],
        [r"types\.tsv: \d+ row\(s\), all declared, no empty shell"])
    one("tree", [py, "tools/module_check.py", "--tree"], [])
    one("modules", [py, "tools/module_check.py", "--check", "--recursive"],
        [r"14 module declaration\(s\)", r", 0 cycle\(s\)"])
    one("limits", [py, "tools/module_check.py", "--limits",
                   "--fields", "12", "--methods", "12"], [])
    one("exports", [py, "tools/module_check.py", "--exports", "--max", "3"], [])
    one("direct-read", [py, "tools/direct_read_check.py", "--check",
                        "--expect", "0"], [r"total 0"])
    one("fn-size", [py, "tools/fn_size.py", "--all", "--max", "250"],
        [r"cap 250"])
    one("revdep", [py, "test/ref1/check_revdep.py", "--expect", "0",
                   "--no-whitelist"], [])
    one("sym-layout", [py, "tools/sym_layout_check.py", "--check"], [])
    return failures


def check_version():
    failures = []
    m = re.search(r'#define\s+CTC_VERSION\s+"([^"]+)"', read(MAIN))
    if not m:
        failures.append("CTC_VERSION not found")
    elif m.group(1) != "1.3.4":
        failures.append("CTC_VERSION is %s, want 1.3.4" % m.group(1))
    docs = [
        ("CHANGELOG.md", ["## v1.3.4"]),
        ("docs/roadmap.md", ["1.3.4", "REF-2", "发布待 tag"]),
        ("docs/planning/ref2-v134-plan.md",
         ["W12 完成", "REF-2 完成", "1.3.4"]),
    ]
    for rel, needles in docs:
        text = read(rel)
        for needle in needles:
            if needle not in text:
                failures.append("%s: missing %r" % (rel, needle))
    dec = read_decision("D-052.md")
    if dec is None:
        if not governance_mapped("docs/decisions/D-052.md"):
            failures.append("docs/decisions/D-052.md: missing")
    else:
        for needle in ("W12", "例外移除", "10"):
            if needle not in dec:
                failures.append("docs/decisions/D-052.md: missing %r" % needle)
    for token in ("1.5.0", "v1-PH-5"):
        if token in read("docs/planning/ref2-v134-plan.md"):
            failures.append("plan carries forbidden token %r" % token)
    return failures


def selftest():
    good = open(os.path.join(ROOT, BASELINE), encoding="utf-8").read()
    cases = [
        ("clean", good, False),
        ("missing Symbols", good.replace("Symbols\t10\n", ""), True),
        ("lowered Symbols", good.replace("Symbols\t10", "Symbols\t9"), True),
        ("stale Symbols", good.replace("Symbols\t10", "Symbols\t11"), True),
        ("bad row", good + "oops\n", True),
    ]
    bad = 0
    for label, text, want_red in cases:
        got = bool(check_baseline_text(text))
        if got != want_red:
            print("check_ref2_w12 selftest: %s -> %s (want %s)"
                  % (label, "red" if got else "green",
                     "red" if want_red else "green"), file=sys.stderr)
            bad += 1
    if bad:
        return 1
    print("check_ref2_w12 selftest: OK (%d negatives red)" % (len(cases) - 1))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--dod-only", action="store_true",
                    help="skip the release-doc/version assertions (T-7 green "
                         "half before the release commit)")
    args = ap.parse_args()
    if args.selftest:
        return selftest()

    failures = []
    failures += check_baseline_text(open(os.path.join(ROOT, BASELINE),
                                          encoding="utf-8").read())
    failures += check_tool_ratchet()
    failures += check_real_fixtures()
    failures += check_commands()
    if not args.dod_only:
        failures += check_version()
    for failure in failures:
        print("check_ref2_w12: FAIL: " + failure, file=sys.stderr)
    if failures:
        return 1
    print("check_ref2_w12: OK (W12: externals 6/5/10 baseline 10, "
          "two-instance 30/6 real, full DoD, v1.3.4)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
