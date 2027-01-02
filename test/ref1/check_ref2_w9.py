#!/usr/bin/env python3
"""check_ref2_w9.py - REF-2 W9 acceptance fixture (D-054).

W9 is a documentation wave: D-054 freezes the table-handle/session design that
replaces SH-126 B3's per-method `pub` entries, the 112 baseline, the 10
facades and the rollback boundary.  This fixture re-derives the baseline from
the tree (it never edits it) and checks the ADR/plan fields a later W10/W11
must not silently change.

What it asserts:

  1. `docs/decisions/D-054.md` exists, is accepted, carries the 2026-12-07
     date/signoff and the user's B decision (V1.3.4 / REF-2);
  2. section 3.2 lists exactly 10 facades: `symbols_new` plus the nine
     `sym_<table>` session constructors; the nine retired `sym_*_of` accessors
     and `symbols_get` are named as the pre-W9 faces;
  3. the ADR carries the frozen numbers 112 / 25 / 112 composition / 74 / 22 /
     6 / 10 / 1,565 / 2,014 and the `sym_layout_check` / `--externals` /
     `--two-instance` criteria;
  4. the plan and roadmap say W9 is done and W10-W12 are not started;
  5. the live numbers after W11: --externals Lexer 6 / Arena 5 / Symbols 10
     (rc=0, the D-045 target), --two-instance 30 (rc=0), --opaque 6/1/0
     (rc=0), sym_layout --check rc=0;
  6. the generated header publishes exactly the ten W11 facades;
  7. the W12 closeout moved the version to 1.3.4 and no forbidden release token appears.

`--selftest` mutates the ADR/plan text in memory and requires four negatives
to turn red; it does not touch the tree.

Usage: python3 test/ref1/check_ref2_w9.py [--selftest]
Exit: 0 all checks pass, 1 any check fails, 2 usage error.
"""

import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# CT-GOV-2: decisions are governance material; resolve via env + pointer table.
DECISIONS_DIR = os.environ.get("CT_DECISIONS_DIR") or os.path.join(
    ROOT, "docs", "decisions")
ADR_NAME = "D-054.md"
ADR = "docs/decisions/D-054.md"
GOV_MAP = os.path.join(ROOT, "docs", "governance-map.tsv")
PLAN = "docs/planning/ref2-v134-plan.md"
ROADMAP = "docs/roadmap.md"
MAIN = "selfhost/ct-ast/main.ct"
BASELINE_SHA = "ec7033829"

FACADES = [
    "symbols_new",
    "sym_scope",
    "sym_ctx",
    "sym_types",
    "sym_bares",
    "sym_aliases",
    "sym_imports",
    "sym_adt",
    "sym_fns",
    "sym_cnames",
]
OLD_FACES = [
    "symbols_get",
    "sym_scope_of",
    "sym_ctx_of",
    "sym_types_of",
    "sym_bares_of",
    "sym_aliases_of",
    "sym_imports_of",
    "sym_adt_of",
    "sym_fns_of",
    "sym_cnames_of",
]
FORBIDDEN = ("1.5.0", "v1-PH-5", "重构完成", "Symbols 已到 10")
# D-052 folded these two into the 74 role entries; the other 22 of the 24
# `ct_*` names are the global registries.
ROLE_CT = ("ct_symbols_ct_struct_mixed_vis", "ct_symbols_ct_adt_from_type")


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


def check_adr_text(text):
    """Pure ADR field check; also used by --selftest on mutated text."""
    failures = []

    def need(needle, label=None):
        if needle not in text:
            failures.append("ADR missing %s" % (label or repr(needle)))

    need("# D-054", "title")
    need("- 日期：2026-12-07", "date")
    need("**accepted", "accepted status")
    need("2026-12-07 选择 B", "user B decision")
    need("V1.3.4", "V1.3.4 target")
    need("签收：", "signoff line")
    for token in ("112", "25", "74", "22", "1,565", "2,014", "2,560"):
        need(token, "frozen number %s" % token)
    need("Symbols  externals 112 (cap 10)", "raw --externals evidence")
    need("25 behaviour type(s)", "raw --two-instance evidence")
    for token in ("sym_layout_check", "--externals", "--two-instance"):
        need(token, "criterion %s" % token)
    for token in OLD_FACES:
        need("`%s`" % token, "retired face %s" % token)
    for token in FORBIDDEN:
        if token in text:
            failures.append("ADR carries forbidden claim/token %r" % token)

    # Section 3.2 is the single facade table: exactly 10 rows, 1..10, no dupes.
    if "### 3.2" not in text or "### 3.3" not in text:
        failures.append("ADR section 3.2/3.3 missing")
        return failures
    section = text.split("### 3.2", 1)[1].split("### 3.3", 1)[0]
    rows = re.findall(
        r"^\|\s*(\d+)\s*\|\s*`([a-zA-Z_]\w*)\(([^`]*)\)`", section, re.M)
    got = [name for _, name, _ in rows]
    if got != FACADES:
        failures.append("facade table is %r, want %r" % (got, FACADES))
    if len(set(got)) != len(got):
        failures.append("facade table repeats a name")
    return failures


def check_plan_text(text):
    failures = []
    if "D-054" not in text:
        failures.append("plan does not reference D-054")
    if "W9 完成" not in text and "W9–W12 完成" not in text:
        failures.append("plan status does not say W9 完成 / W9–W12 完成")
    if "W10" not in text:
        failures.append("plan status does not mention W10")
    if "1,565" not in text:
        failures.append("plan does not carry the 1,565 role-call baseline")
    m = re.search(r"^\|\s*W9\s*\|(.*)$", text, re.M)
    if not m:
        failures.append("plan has no W9 task row")
    else:
        row = m.group(1)
        for token in ("完成", "D-054", "112"):
            if token not in row:
                failures.append("W9 task row missing %r" % token)
    for token in ("1.5.0", "v1-PH-5"):
        if token in text:
            failures.append("plan carries forbidden token %r" % token)
    return failures


def check_roadmap_text(text):
    failures = []
    if "D-054" not in text:
        failures.append("roadmap does not link D-054")
    if "W9 完成" not in text and "W9–W12" not in text:
        failures.append("roadmap does not say W9 完成 / W9–W12")
    return failures


def check_version():
    failures = []
    text = read(MAIN)
    m = re.search(r'#define\s+CTC_VERSION\s+"([^"]+)"', text)
    if not m:
        failures.append("CTC_VERSION not found in %s" % MAIN)
    elif m.group(1) != "1.3.4":
        failures.append("CTC_VERSION is %s, want 1.3.4 (W12 closeout)"
                        % m.group(1))
    return failures


def check_baseline():
    """Re-run the four frozen commands; the numbers are the W9 evidence."""
    failures = []
    ev = {}

    r = run([sys.executable, "tools/module_check.py", "--externals",
             "--leaves", "Lexer,Arena,Symbols"])
    ev["externals_rc"] = r.returncode
    out = r.stdout + r.stderr
    for name, count in (("Lexer", 6), ("Arena", 5), ("Symbols", 10)):
        pat = re.compile(r"%s\s+externals\s+%d\b" % (name, count))
        if not pat.search(out):
            failures.append("--externals: %s %d not in output" % (name, count))
    if r.returncode != 0:
        failures.append("--externals rc is %d, want 0 (D-045 target)"
                        % r.returncode)
    if "Symbols  externals  10 (cap 10)" not in out:
        failures.append("--externals: Symbols 10 (cap 10) line missing")

    r = run([sys.executable, "tools/module_check.py", "--two-instance"])
    ev["two_instance_rc"] = r.returncode
    if r.returncode != 0 or "30 behaviour type(s)" not in r.stdout:
        failures.append("--two-instance not green at 30: rc=%d out=%r"
                        % (r.returncode, r.stdout.strip()))

    r = run([sys.executable, "tools/module_check.py", "--opaque",
             "--leaves", "Lexer,Arena,Symbols"])
    ev["opaque_rc"] = r.returncode
    out = r.stdout + r.stderr
    for name, count in (("Lexer", 6), ("Arena", 1), ("Symbols", 0)):
        if not re.search(r"%s\s+methods\s+%d\b" % (name, count), out):
            failures.append("--opaque: %s %d not in output" % (name, count))
    if r.returncode != 0:
        failures.append("--opaque rc is %d, want 0" % r.returncode)

    r = run([sys.executable, "tools/sym_layout_check.py", "--check"])
    ev["sym_layout_rc"] = r.returncode
    if r.returncode != 0 or "10 facade(s)" not in r.stdout:
        failures.append("sym_layout --check not green: rc=%d out=%r"
                        % (r.returncode, r.stdout.strip()))

    r = run(["git", "merge-base", "--is-ancestor", BASELINE_SHA, "HEAD"])
    ev["baseline_ancestor_rc"] = r.returncode
    if r.returncode != 0:
        failures.append("baseline %s is not an ancestor of HEAD" % BASELINE_SHA)
    return failures, ev


def check_header():
    """After W11 the generated header publishes exactly the ten facades."""
    failures = []
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import module_check as mc  # noqa: E402

    names = mc.header_externals(
        os.path.join(ROOT, "bootstrap", "ct-ast", "Symbols.h"))
    want = ["ct_symbols_sym_scope", "ct_symbols_sym_ctx",
            "ct_symbols_sym_types", "ct_symbols_sym_bares",
            "ct_symbols_sym_aliases", "ct_symbols_sym_imports",
            "ct_symbols_sym_adt", "ct_symbols_sym_fns",
            "ct_symbols_sym_cnames", "ct_symbols_symbols_new"]
    if sorted(names) != sorted(want):
        failures.append("header externals are %r, want the ten facades"
                        % names)
    role = [n for n in names if n.startswith("ct_symbols_sym_")
            and not n.endswith("_of")]
    accessor = [n for n in names if n.startswith("ct_symbols_sym_")
                and n.endswith("_of")]
    ct = [n for n in names if n.startswith("ct_symbols_ct_")]
    record = [n for n in names if n.startswith(
        ("ct_symbols_MethodSig", "ct_symbols_StructDef",
         "ct_symbols_StructTmpl"))]
    singleton = [n for n in names if n == "ct_symbols_symbols_get"]
    if (len(role), len(accessor), len(ct), len(record), len(singleton)) != (
            9, 0, 0, 0, 0):
        failures.append("header still publishes retired faces: %r"
                        % (len(role), len(accessor), len(ct), len(record),
                           len(singleton)))
    return failures


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()

    adr = read_decision(ADR_NAME)
    plan = read(PLAN)
    roadmap = read(ROADMAP)

    if args.selftest:
        cases = []
        if adr is not None:
            mutated = adr.replace(
                "| 9 | `sym_fns(sym)` | `FnRegistry`（`FnOps`） | 10 | `sym_fns_of` |\n", "")
            cases.append(("drop one facade row", bool(check_adr_text(mutated))))
            cases.append(("drop 112 baseline",
                          bool(check_adr_text(adr.replace(
                              "Symbols  externals 112 (cap 10)",
                              "Symbols  externals 113 (cap 10)")))))
            cases.append(("inject 1.5.0",
                          bool(check_adr_text(adr + "\n1.5.0\n"))))
        else:
            print("check_ref2_w9 selftest: ADR skipped (decision migrated)")
        cases.append(("plan without D-054",
                      bool(check_plan_text(plan.replace("D-054", "D-0xx")))))
        bad = [name for name, ok in cases if not ok]
        for name, ok in cases:
            print("check_ref2_w9 selftest: %s -> %s"
                  % (name, "red" if ok else "MISSED"))
        print("check_ref2_w9 selftest: %d/%d negative(s) red"
              % (len(cases) - len(bad), len(cases)))
        return 1 if bad else 0

    failures = []
    if adr is None:
        if not governance_mapped(ADR):
            failures.append("%s missing" % ADR)
    else:
        failures += check_adr_text(adr)
    failures += check_plan_text(plan)
    failures += check_roadmap_text(roadmap)
    failures += check_version()
    failures += check_header()
    base_failures, ev = check_baseline()
    failures += base_failures

    for line in (
        ("ADR: D-054 accepted, 10 facades, 112/74/22/6/10 frozen"
         if adr is not None else
         "ADR: skipped (D-054 migrated to ct-governance via governance-map)"),
        "plan/roadmap: W9–W12 完成, REF-2 收口",
        "version: 1.3.4 (W12 closeout)",
        "baseline: externals rc=%s 6/5/10; two-instance rc=%s 30; "
        "opaque rc=%s 6/1/0; sym_layout rc=%s; baseline ancestor rc=%s"
        % (ev.get("externals_rc"), ev.get("two_instance_rc"),
           ev.get("opaque_rc"), ev.get("sym_layout_rc"),
           ev.get("baseline_ancestor_rc")),
        "header: 10 = 9 session facade + symbols_new",
    ):
        print("check_ref2_w9: " + line)
    for failure in failures:
        print("check_ref2_w9: FAIL: " + failure, file=sys.stderr)
    if failures:
        return 1
    print("check_ref2_w9: OK (W9 ADR + baseline)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
