#!/usr/bin/env python3
"""feature_audit_check.py - the mechanical gap check behind the feature audit.

D-073 section 6 / D-076 section 6: the audit ledger is only a ledger if the four
tables agree and every H/W feature has a negative fixture.  This tool reads the
existing documents (it never invents one) and reports the gaps:

  * every spec section 4.x is in docs/planning/spec-feature-map.tsv;
  * every F-ID in that map is in the register (docs/planning/ct-feature-audit-register.md);
  * the register F-IDs and test/planning/feature-audit-coverage.tsv are the same set;
  * every capability in docs/capabilities.tsv has a F-ID in
    docs/planning/capability-fid-map.tsv, and that F-ID is in the register;
  * every covered feature has a positive fixture; H/W features also need a negative;
  * N/A features need a reason (the coverage `note`);
  * R features name a `report:` item in the register audit column;
  * fixture/negative paths that are named actually exist;
  * `--strict` makes any gap a failure.

Usage:
    feature_audit_check.py [--root DIR] [--strict]
    feature_audit_check.py --selftest
Exit: 0 ok / report-only, 1 strict gaps or selftest failure, 2 usage error.
"""
import argparse
import os
import re
import shutil
import sys
import tempfile

SPEC = "docs/language-spec.md"
SPECMAP = "docs/planning/spec-feature-map.tsv"
REGISTER = "docs/planning/ct-feature-audit-register.md"
COVERAGE = "test/planning/feature-audit-coverage.tsv"
CAPS = "docs/capabilities.tsv"
CAPMAP = "docs/planning/capability-fid-map.tsv"

STATUSES = {"candidate", "missing", "n/a", "retired"}


def read_tsv(path):
    rows = []
    if not os.path.isfile(path):
        return rows
    for line in open(path, encoding="utf-8"):
        if not line.strip() or line.startswith("#"):
            continue
        rows.append([c.strip() for c in line.rstrip("\n").split("\t")])
    return rows


def drop_header(rows, first):
    return [r for r in rows if r and r[0] != first]


def parse_register(path):
    """F-ID -> (level, audit_item); handles the 5-col and 4-col tables."""
    out = {}
    if not os.path.isfile(path):
        return out
    for line in open(path, encoding="utf-8"):
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if not cells or not re.fullmatch(r"F-\d+", cells[0]):
            continue
        level = cells[-1]
        audit = cells[-1] if len(cells) < 5 else cells[-2]
        out[cells[0]] = (level, audit)
    return out


def parse_spec_sections(path):
    out = []
    if not os.path.isfile(path):
        return out
    for line in open(path, encoding="utf-8"):
        m = re.match(r"^#{2,4}\s+(4\.\d+(?:\.\d+)?)\s", line)
        if m:
            out.append(m.group(1))
    return out


def evaluate(root):
    """Return a list of gap strings (empty means clean)."""
    gaps = []
    spec_path = os.path.join(root, SPEC)
    specmap = drop_header(read_tsv(os.path.join(root, SPECMAP)), "section")
    reg = parse_register(os.path.join(root, REGISTER))
    cov_rows = drop_header(read_tsv(os.path.join(root, COVERAGE)), "fid")
    caps = drop_header(read_tsv(os.path.join(root, CAPS)), "id")
    capmap_rows = drop_header(read_tsv(os.path.join(root, CAPMAP)), "capability")

    # -- spec sections <-> spec-feature-map ------------------------------------
    spec_sections = parse_spec_sections(spec_path)
    if not spec_sections:
        gaps.append("%s: no section 4.x headings found" % SPEC)
    maps = {}
    for r in specmap:
        if len(r) < 3 or not r[2]:
            gaps.append("spec-feature-map: row without a F-ID: %r" % (r,))
            continue
        if r[0] in maps:
            gaps.append("spec-feature-map: duplicate section %s" % r[0])
        maps[r[0]] = r[2]
    for s in spec_sections:
        if s not in maps:
            gaps.append("spec section %s is not in spec-feature-map.tsv" % s)
    for s in maps:
        if s not in spec_sections:
            gaps.append("spec-feature-map section %s is not in language-spec §4" % s)

    # -- map -> register -> coverage ------------------------------------------
    for s, fid in maps.items():
        if fid not in reg:
            gaps.append("spec-feature-map %s -> %s is not in the register" % (s, fid))

    reg_fids = set(reg)
    cov = {}
    for r in cov_rows:
        if len(r) < 5:
            gaps.append("coverage: short row %r" % (r,))
            continue
        if r[0] in cov:
            gaps.append("coverage: duplicate F-ID %s" % r[0])
        cov[r[0]] = r
    for fid in reg_fids:
        if fid not in cov:
            gaps.append("register F-ID %s has no coverage row" % fid)
    for fid in cov:
        if fid not in reg_fids:
            gaps.append("coverage F-ID %s is not in the register" % fid)

    # -- capabilities -> F-ID map ---------------------------------------------
    cap_ids = [r[0] for r in caps if r]
    capmap = {}
    for r in capmap_rows:
        if len(r) < 2:
            gaps.append("capability-fid-map: short row %r" % (r,))
            continue
        capmap[r[0]] = r[1]
    for cid in cap_ids:
        if cid not in capmap:
            gaps.append("capability '%s' has no F-ID in capability-fid-map.tsv" % cid)
    for cid in capmap:
        if cid not in cap_ids:
            gaps.append("capability-fid-map names '%s', not in capabilities.tsv" % cid)
        if capmap[cid] not in reg_fids:
            gaps.append("capability '%s' -> %s is not in the register" % (cid, capmap[cid]))

    # -- coverage requirements -------------------------------------------------
    def is_path(v):
        return bool(v) and v not in ("—", "-") and "（" not in v

    for fid, row in cov.items():
        fixture, negative, status, note = row[2], row[3], row[4], row[5] if len(row) > 5 else ""
        level, audit = reg.get(fid, ("", ""))
        if status not in STATUSES:
            gaps.append("%s: unknown coverage status %r" % (fid, status))
        if not is_path(fixture):
            gaps.append("%s: no positive fixture" % fid)
        elif not os.path.exists(os.path.join(root, fixture)):
            gaps.append("%s: fixture path does not exist: %s" % (fid, fixture))
        if ("H" in level or "W" in level) and not is_path(negative):
            gaps.append("%s (%s): no negative fixture" % (fid, level))
        if is_path(negative) and not os.path.exists(os.path.join(root, negative)):
            gaps.append("%s: negative path does not exist: %s" % (fid, negative))
        if "N/A" in level and not note.strip():
            gaps.append("%s: N/A feature has no reason (note)" % fid)
        if "R" in level and "report:" not in audit:
            gaps.append("%s (%s): R feature has no report: item" % (fid, level))
        if status == "retired" and not note.strip():
            gaps.append("%s: retired feature has no reason (note)" % fid)

    return gaps


# --------------------------------------------------------------------------
# selftest: a clean fixture passes, and each injected gap is refused.  The
# fixtures are built in a temp directory; they never touch the working tree.
# --------------------------------------------------------------------------
def _write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w", encoding="utf-8").write(text)


def _selftest_fixture(root):
    _write(os.path.join(root, SPEC), "## 4.1 A\n### 4.2 B\n")
    _write(os.path.join(root, SPECMAP),
           "section\ttitle\tfid\tkind\tnote\n"
           "4.1\tA\tF-01\tadopt\t\n"
           "4.2\tB\tF-02\tadopt\t\n")
    _write(os.path.join(root, REGISTER),
           "| ID | feature | spec | audit | level |\n| --- | --- | --- | --- | --- |\n"
           "| F-01 | a | 4.1 | report:x | R |\n"
           "| F-02 | b | 4.2 | w rule | W |\n")
    _write(os.path.join(root, COVERAGE),
           "# test fixture\nfid\tfeature\tfixture\tnegative\tstatus\tnote\n"
           "F-01\ta\tfx/a.ct\t—\tcandidate\t\n"
           "F-02\tb\tfx/b.ct\tfx/neg.ct\tcandidate\t\n")
    _write(os.path.join(root, CAPS),
           "id\tname\tspec\tstatus\tfirst\tcards\nc1\tcap\t4.1\timplemented\t—\t—\n")
    _write(os.path.join(root, CAPMAP), "capability\tfid\nc1\tF-01\n")
    _write(os.path.join(root, "fx/a.ct"), "int a;\n")
    _write(os.path.join(root, "fx/b.ct"), "int b;\n")
    _write(os.path.join(root, "fx/neg.ct"), "int neg;\n")


def selftest():
    cases = []

    def fresh():
        d = tempfile.mkdtemp(prefix="feataudit.")
        _selftest_fixture(d)
        return d

    def case(name, mutate, expect_error=True):
        d = fresh()
        try:
            mutate(d)
            gaps = evaluate(d)
            if expect_error:
                ok = bool(gaps)
            else:
                ok = not gaps
            cases.append((name, ok, gaps))
        finally:
            shutil.rmtree(d, ignore_errors=True)

    case("clean fixture passes", lambda d: None, expect_error=False)
    case("a spec section missing from the map",
         lambda d: _write(os.path.join(d, SPEC), "## 4.1 A\n### 4.2 B\n### 4.3 C\n"))
    case("a map F-ID missing from the register",
         lambda d: _write(os.path.join(d, SPECMAP),
                          "section\ttitle\tfid\tkind\tnote\n4.1\tA\tF-99\tadopt\t\n4.2\tB\tF-02\tadopt\t\n"))
    case("a register F-ID missing from coverage",
         lambda d: _write(os.path.join(d, COVERAGE),
                          "fid\tfeature\tfixture\tnegative\tstatus\tnote\nF-01\ta\tfx/a.ct\t—\tcandidate\t\n"))
    case("a capability without a F-ID",
         lambda d: _write(os.path.join(d, CAPMAP), "capability\tfid\n"))
    case("an H/W feature without a negative fixture",
         lambda d: _write(os.path.join(d, COVERAGE),
                          "fid\tfeature\tfixture\tnegative\tstatus\tnote\nF-01\ta\tfx/a.ct\t—\tcandidate\t\n"
                          "F-02\tb\tfx/b.ct\t—\tcandidate\t\n"))
    case("a missing fixture path",
         lambda d: os.remove(os.path.join(d, "fx/a.ct")))
    case("an R feature without a report item",
         lambda d: _write(os.path.join(d, REGISTER),
                          "| ID | feature | spec | audit | level |\n| --- | --- | --- | --- | --- |\n"
                          "| F-01 | a | 4.1 | no report | R |\n"
                          "| F-02 | b | 4.2 | w rule | W |\n"))
    bad = [c for c in cases if not c[1]]
    for name, ok, gaps in cases:
        print("%s %s" % ("ok  " if ok else "FAIL", name))
    print("feature_audit_check selftest: %d passed, %d failed" % (len(cases) - len(bad), len(bad)))
    return 1 if bad else 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=".")
    ap.add_argument("--strict", action="store_true",
                    help="exit 1 when any gap is found (default: report only)")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    gaps = evaluate(os.path.abspath(args.root))
    for g in gaps:
        print("FAIL feature-audit: %s" % g)
    if gaps:
        print("feature_audit_check: %d gap(s)" % len(gaps))
        return 1 if args.strict else 0
    print("feature_audit_check: OK (spec sections, F-IDs, capabilities and coverage consistent)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
