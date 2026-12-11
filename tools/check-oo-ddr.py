#!/usr/bin/env python3
"""check-oo-ddr.py - OO S0.5-03: DDR coverage / signature gate.

Contract (docs/design/oo-ddr-schema.md, S0-03):

  * 555 TSV rows = 517 live + 38 excluded (34 kind_after=deleted + 4
    action=drop-phantom-row);
  * every live row has `ddr` = a readable path and `ddr_signed` with at least
    `ARCH YYYY-MM-DD` (`REV` optional);
  * every DDR has the 17 Playbook §4 fields, non-empty;
  * row/DTO may share a page; each row joins to `## <Type>` (or `类型：<Type>`
    when the page has no headings);
  * owner != '-' and c_name != '-' for live rows (S0.5-01);
  * excluded rows carry `-`/`-`, never a DDR.

The checker is read-only and is not wired into `check-all` in S0.5.  It prints
counts plus TSV-line/type details; `--selftest` builds throw-away trees.

Usage:
    python3 tools/check-oo-ddr.py --report
    python3 tools/check-oo-ddr.py --check
    python3 tools/check-oo-ddr.py --check --expect-covered 517 --expect-excluded 38
    python3 tools/check-oo-ddr.py --selftest
    python3 tools/check-oo-ddr.py --json

Exit: 0 pass, 1 violation, 2 usage / schema not ready.
"""

import argparse
import csv
import datetime
import json
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path.cwd()
SPEC = "docs/design/oo-type-spec.tsv"
EXPECT_COVERED = 517
EXPECT_EXCLUDED = 38
EXPECT_DELETED = 34
EXPECT_PHANTOM = 4

FIELDS = (
    "类型", "文件", "分类", "责任", "不变量", "状态归属", "生命周期",
    "依赖及注入", "对外接口", "变化点", "模式", "为什么是它",
    "为什么不是更简单写法", "为什么不是别的模式", "结构后果",
    "测试策略", "C 名映射",
)
CLASSES = ("object", "session", "value", "row", "adapter", "namespace", "other")
CLASS_MAP = {
    "host": "object",
    "session": "session",
    "row": "row",
    "dto_no_instance": "row",
    "value": "value",
    "type_with_static": "namespace",
    "other": "other",
}
PLACEHOLDERS = ("TBD", "TODO", "待补", "-", "")
SIGN_RE = re.compile(r"^\s*(ARCH|REV|EDITOR)\s+(\d{4}-\d{2}-\d{2})\s*$")
KEY_RE = re.compile(r"^\s*([^：:]{1,40})[：:]\s*(.*)$")
HEAD_RE = re.compile(r"^##\s+(.+?)\s*$", re.M)


def load_spec(path):
    with open(path, newline="", encoding="utf-8", errors="replace") as f:
        reader = csv.DictReader(f, delimiter="\t")
        if not reader.fieldnames:
            raise ValueError("empty spec")
        if "ddr" not in reader.fieldnames or "ddr_signed" not in reader.fieldnames:
            raise ValueError("spec has no ddr/ddr_signed columns (S0-03 schema)")
        need = ("type", "kind_after", "target", "c_name", "action", "owner",
                "ddr", "ddr_signed")
        missing = [c for c in need if c not in reader.fieldnames]
        if missing:
            raise ValueError("spec missing columns: " + ", ".join(missing))
        rows = []
        for line_no, row in enumerate(reader, 2):
            row["_line"] = line_no
            rows.append(row)
    return rows


def live(row):
    return (row.get("kind_after") != "deleted"
            and row.get("action") != "drop-phantom-row")


def excluded_kind(row):
    if row.get("kind_after") == "deleted":
        return "deleted"
    if row.get("action") == "drop-phantom-row":
        return "phantom"
    return ""


def valid_signature(raw):
    roles = []
    for part in (raw or "").split(";"):
        if not part.strip():
            continue
        m = SIGN_RE.match(part)
        if not m:
            return None
        try:
            datetime.date.fromisoformat(m.group(2))
        except ValueError:
            return None
        roles.append(m.group(1))
    return roles or None


def section_for(text, type_name):
    heads = [(m.start(), m.end(), m.group(1).strip().strip("`"))
             for m in HEAD_RE.finditer(text)]
    if not heads:
        return text
    for idx, (start, end, name) in enumerate(heads):
        if name == type_name:
            return text[end:heads[idx + 1][0] if idx + 1 < len(heads) else len(text)]
    return None


def parse_fields(section):
    """Map the 17 keys to their values, allowing a value on following lines."""
    lines = section.splitlines()
    keys = []
    for i, line in enumerate(lines):
        m = KEY_RE.match(line)
        if m:
            key = m.group(1).strip().strip("`")
            if key in FIELDS:
                keys.append((i, key, m.group(2).strip()))
    values = {}
    for idx, (i, key, inline) in enumerate(keys):
        if key in values:
            continue
        end = keys[idx + 1][0] if idx + 1 < len(keys) else len(lines)
        chunks = [inline] if inline else []
        for j in range(i + 1, end):
            line = lines[j].strip()
            if line and not HEAD_RE.match(line):
                chunks.append(line)
        values[key] = " ".join(chunks).strip()
    return values


def check_ddr(path, type_name, c_name, kind_after):
    """Return (ok_dict, problems)."""
    problems = []
    text = path.read_text(errors="replace")
    section = section_for(text, type_name)
    if section is None:
        return {"section": False, "fields": 0, "class": False,
                "c_name": False}, ["no ## %s section" % type_name]
    values = parse_fields(section)
    section_type = values.get("类型", "").strip().strip("`")
    if section_type != type_name:
        problems.append("section type %r does not name %s"
                        % (section_type, type_name))
    missing = [k for k in FIELDS if k not in values]
    empty = [k for k in FIELDS
             if k in values and values[k].strip() in PLACEHOLDERS]
    if missing or empty:
        problems.append("fields missing=%s empty=%s"
                        % (",".join(missing) or "-", ",".join(empty) or "-"))
    cls = values.get("分类", "").strip()
    if cls not in CLASSES:
        problems.append("分类 %r not in %s" % (cls, "/".join(CLASSES)))
    elif CLASS_MAP.get(kind_after, "other") != cls:
        problems.append("分类 %r != %r (kind=%s)"
                        % (cls, CLASS_MAP.get(kind_after, "other"), kind_after))
    cmap = values.get("C 名映射", "")
    if c_name and c_name not in ("", "-") and c_name not in cmap:
        problems.append("C 名映射 does not name %s" % c_name)
    return {"section": True, "fields": len(FIELDS) - len(missing) - len(empty),
            "class": cls in CLASSES, "c_name": bool(c_name and c_name in cmap)}, problems


def measure(root, spec, expect):
    rows = load_spec(spec)
    root = Path(root)
    m = {
        "covered": 0, "excluded": 0, "deleted": 0, "phantom": 0,
        "signed": 0, "missing_ddr": 0, "missing_file": 0,
        "missing_signed": 0, "bad_section": 0, "bad_class": 0,
        "bad_cname": 0, "owner_dash": 0, "c_name_dash": 0,
        "excluded_with_ddr": 0,
    }
    details = []
    for row in rows:
        line = row["_line"]
        type_name = (row.get("type") or "").strip()
        if not live(row):
            m["excluded"] += 1
            kind = excluded_kind(row)
            m[kind] += 1
            ddr = (row.get("ddr") or "").strip()
            signed = (row.get("ddr_signed") or "").strip()
            if ddr != "-" or signed != "-":
                m["excluded_with_ddr"] += 1
                details.append(("excluded_with_ddr", line, type_name,
                                "ddr=%r signed=%r" % (ddr, signed)))
            continue
        owner = (row.get("owner") or "").strip()
        c_name = (row.get("c_name") or "").strip()
        if owner in ("", "-"):
            m["owner_dash"] += 1
            details.append(("owner_dash", line, type_name, ""))
        if c_name in ("", "-"):
            m["c_name_dash"] += 1
            details.append(("c_name_dash", line, type_name, ""))
        ddr = (row.get("ddr") or "").strip()
        if ddr in ("", "-"):
            m["missing_ddr"] += 1
            details.append(("missing_ddr", line, type_name, ""))
            continue
        path = root / ddr
        if not path.is_file():
            m["missing_file"] += 1
            details.append(("missing_file", line, type_name, ddr))
            continue
        m["covered"] += 1
        roles = valid_signature((row.get("ddr_signed") or "").strip())
        if roles is None or "ARCH" not in roles:
            m["missing_signed"] += 1
            details.append(("missing_signed", line, type_name,
                            row.get("ddr_signed") or ""))
        else:
            m["signed"] += 1
        _, problems = check_ddr(path, type_name, c_name,
                                (row.get("kind_after") or "").strip())
        for p in problems:
            if p.startswith("no ##"):
                m["bad_section"] += 1
            elif p.startswith("fields"):
                m["bad_section"] += 1
            elif p.startswith("分类"):
                m["bad_class"] += 1
            elif p.startswith("C 名"):
                m["bad_cname"] += 1
            else:
                m["bad_section"] += 1
            details.append(("ddr", line, type_name, p))

    bad = {}
    for key, got, want in (
        ("covered", m["covered"], expect["covered"]),
        ("excluded", m["excluded"], expect["excluded"]),
        ("deleted", m["deleted"], expect["deleted"]),
        ("phantom", m["phantom"], expect["phantom"]),
    ):
        if got != want:
            bad[key] = (got, want)
    for key in ("missing_ddr", "missing_file", "missing_signed", "bad_section",
                "bad_class", "bad_cname", "owner_dash", "c_name_dash",
                "excluded_with_ddr"):
        if m[key]:
            bad[key] = (m[key], 0)
    return m, details, bad


def summary(m):
    keys = ("covered", "excluded", "deleted", "phantom", "signed",
            "missing_ddr", "missing_file", "missing_signed", "bad_section",
            "bad_class", "bad_cname", "owner_dash", "c_name_dash",
            "excluded_with_ddr")
    return " ".join("%s=%d" % (k, m[k]) for k in keys)


def show(details, verbose):
    out = []
    for item in details if verbose else details[:20]:
        out.append("  %s: %s" % (item[0], ":".join(str(x) for x in item[1:])))
    if not verbose and len(details) > 20:
        out.append("  (use --verbose for every hit)")
    return out


def report(a, root):
    spec = Path(a.spec) if a.spec else root / SPEC
    expect = {"covered": a.expect_covered, "excluded": a.expect_excluded,
              "deleted": a.expect_deleted, "phantom": a.expect_phantom}
    m, details, _ = measure(root, spec, expect)
    if a.json:
        print(json.dumps({"metrics": m, "details": details}, indent=2,
                         sort_keys=True))
        return 0
    print("oo-ddr: " + summary(m))
    for line in show(details, a.verbose):
        print(line)
    return 0


def check(a, root):
    spec = Path(a.spec) if a.spec else root / SPEC
    expect = {"covered": a.expect_covered, "excluded": a.expect_excluded,
              "deleted": a.expect_deleted, "phantom": a.expect_phantom}
    m, details, bad = measure(root, spec, expect)
    if a.json:
        print(json.dumps({"metrics": m, "expect": expect, "bad": bad,
                          "details": details}, indent=2, sort_keys=True))
    if bad:
        print("oo-ddr: FAIL " + summary(m))
        for key, (got, want) in bad.items():
            print("  %s: got %s, want %s" % (key, got, want))
        for line in show(details, a.verbose):
            print(line)
        return 1
    print("oo-ddr: OK " + summary(m))
    return 0


DDR_BODY = """\
类型：{type}
文件：selfhost/ct-ast/x.h.ct
分类：{cls}
责任：owns one thing
不变量：x stays one
状态归属：{type}
生命周期：created once
依赖及注入：none
对外接口：one method
变化点：none
模式：value
为什么是它：simplest
为什么不是更简单写法：needs the field
为什么不是别的模式：no variation
结构后果：one field
测试策略：python3 tools/check-oo-ddr.py --check
C 名映射：{cname}
"""


def spec_row(type_, kind, action, ddr, signed, owner=None, c_name=None):
    return [type_, kind, kind, "selfhost/ct-ast/x.h.ct", type_,
            c_name if c_name is not None else "ct_" + type_, action,
            owner if owner is not None else type_, "none", "-", "-", "-",
            "none", "none", "0", "-", "-", "ok", "-", ddr, signed]


def write_fixture(root, rows):
    spec = root / SPEC
    spec.parent.mkdir(parents=True, exist_ok=True)
    header = ["type", "kind_before", "kind_after", "file", "target", "c_name",
              "action", "owner", "fields", "globals", "static_methods",
              "instance_methods", "get_storage", "delete", "callsites",
              "acceptance", "review_note", "naming", "pattern", "ddr",
              "ddr_signed"]
    with open(spec, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, delimiter="\t")
        w.writerow(header)
        for row in rows:
            w.writerow(row)
    return spec


def write_ddr(root, type_name, cls, cname, drop_field=None):
    path = root / "docs" / "design" / "ddr" / (type_name + ".md")
    path.parent.mkdir(parents=True, exist_ok=True)
    body = DDR_BODY.format(type=type_name, cls=cls, cname=cname)
    if drop_field:
        body = "\n".join(line for line in body.splitlines()
                         if not line.startswith(drop_field + "："))
    path.write_text(body)
    return "docs/design/ddr/%s.md" % type_name


def selftest():
    work = Path(tempfile.mkdtemp(prefix="oo-ddr."))
    results = []

    def build(name, mutate=None):
        root = work / name
        a_ddr = write_ddr(root, "A", "object", "ct_A")
        b_ddr = write_ddr(root, "B", "row", "ct_B")
        rows = [
            spec_row("A", "host", "keep-instance", a_ddr, "ARCH 2026-12-21"),
            spec_row("B", "row", "keep-row", b_ddr, "ARCH 2026-12-21; REV 2026-12-22"),
            spec_row("C", "deleted", "keep-instance", "-", "-", owner="-", c_name="-"),
            spec_row("D", "host", "drop-phantom-row", "-", "-", owner="-", c_name="-"),
        ]
        if mutate:
            mutate(root, rows)
        spec = write_fixture(root, rows)
        return root, spec

    def run(name, mutate, want_bad, expect_covered=2):
        root, spec = build(name, mutate)
        expect = {"covered": expect_covered, "excluded": 2, "deleted": 1,
                  "phantom": 1}
        m, details, bad = measure(root, spec, expect)
        ok = set(bad) == set(want_bad)
        results.append((name, ok, m, sorted(bad), sorted(want_bad)))
        return ok

    run("clean", None, [])

    def shared_page(root, rows):
        path = root / "docs" / "design" / "ddr" / "Shared.md"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            "## A\n" + DDR_BODY.format(type="A", cls="object", cname="ct_A")
            + "\n## B\n"
            + DDR_BODY.format(type="B", cls="row", cname="ct_B"))
        rows[0][19] = rows[1][19] = "docs/design/ddr/Shared.md"

    run("shared-page", shared_page, [])
    run("missing-ddr", lambda r, rows: rows[0].__setitem__(19, ""),
        ["missing_ddr"], expect_covered=1)
    run("missing-file", lambda r, rows: rows[0].__setitem__(
        19, "docs/design/ddr/nope.md"), ["missing_file"], expect_covered=1)
    run("missing-signed", lambda r, rows: rows[0].__setitem__(20, ""),
        ["missing_signed"])
    run("bad-section", lambda r, rows: write_ddr(
        r, "A", "object", "ct_A", drop_field="测试策略"), ["bad_section"])
    run("bad-class", lambda r, rows: write_ddr(r, "A", "row", "ct_A"),
        ["bad_class"])
    run("excluded-with-ddr", lambda r, rows: rows[2].__setitem__(19, "x.md"),
        ["excluded_with_ddr"])
    run("owner-dash", lambda r, rows: rows[0].__setitem__(7, "-"),
        ["owner_dash"])
    run("c-name-dash", lambda r, rows: rows[0].__setitem__(5, "-"),
        ["c_name_dash"])

    shutil.rmtree(work, ignore_errors=True)
    bad_cases = [r for r in results if not r[1]]
    for name, ok, m, got, want in results:
        print("  %-18s %s %s" % (name, "ok" if ok else "FAIL", summary(m)))
        if not ok:
            print("                    got bad=%s want bad=%s" % (got, want))
    if bad_cases:
        print("check-oo-ddr selftest: FAIL (%d/%d cases)"
              % (len(bad_cases), len(results)))
        return 1
    print("check-oo-ddr selftest: ok (%d cases)" % len(results))
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description="DDR coverage / signature gate (OO S0.5-03)")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--spec", default="")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--expect-covered", type=int, default=EXPECT_COVERED)
    ap.add_argument("--expect-excluded", type=int, default=EXPECT_EXCLUDED)
    ap.add_argument("--expect-deleted", type=int, default=EXPECT_DELETED)
    ap.add_argument("--expect-phantom", type=int, default=EXPECT_PHANTOM)
    a = ap.parse_args(argv)

    if a.selftest:
        return selftest()
    root = Path(a.root)
    if not (root / "selfhost" / "ct-ast").is_dir():
        print("oo-ddr: no selfhost/ct-ast under %s" % root, file=sys.stderr)
        return 2
    try:
        if a.check:
            return check(a, root)
        if a.report or a.json:
            return report(a, root)
    except (OSError, ValueError) as e:
        print("oo-ddr: %s" % e, file=sys.stderr)
        return 2
    ap.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
