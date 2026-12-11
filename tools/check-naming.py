#!/usr/bin/env python3
"""check-naming.py - OO S0-04: the Ct source-name / c_name gate.

Rules (D-087 §2 + oo-naming-abi.md + S0-04 confirmation):

  N1  ct_lower   `^pub (struct|enum|typedef|union) ct_[a-z]`      only-down
  N2  ct_upper   `^pub (struct|enum|typedef|union) ct_[A-Z]`      only-down
  N3  non_ct_snake  a non-`ct_` lowercase source type            only-down
  N4  target_non_pascal  a live TSV target not `^[A-Z][A-Za-z0-9]*$`   == 0
  N5  target_ct  a live TSV target with a `ct_` prefix            == 0
  N6  ns_behavior  a `*Ns` target whose action is not a pure namespace == 0
  N7  directive_bad / directive_duplicate  `#c-name` syntax       == 0
  N8  directive_orphan / directive_mismatch  `#c-name` vs TSV      == 0

N1-N3 (and the informational ct_unique count) are a ratchet pinned by
tools/gates/naming-baseline.tsv; --write-baseline refuses to pin new debt.
N4-N8 are absolute zero.  `--check` therefore fails on this tree today:
the four `sb_*_row` targets are still snake_case, which is exactly the
S0.5-01 data fix.

The gate never edits a source file and never wires itself into CI; it prints
counts and `file:line`/TSV-line details.  `--selftest` builds throw-away
trees under a temp dir.

Usage:
    python3 tools/check-naming.py --report
    python3 tools/check-naming.py --check
    python3 tools/check-naming.py --write-baseline
    python3 tools/check-naming.py --selftest
    python3 tools/check-naming.py --json

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""

import argparse
import csv
import json
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path.cwd()
SPEC = "docs/design/oo-type-spec.tsv"
BASELINE = "tools/gates/naming-baseline.tsv"
RATCHET = ("ct_lower", "ct_upper", "non_ct_snake", "ct_unique")
ABSOLUTE = ("target_non_pascal", "target_ct", "ns_behavior",
            "directive_bad", "directive_duplicate", "directive_orphan",
            "directive_mismatch")
METRICS = RATCHET + ABSOLUTE + ("c_name_directives",)

TYPE_DECL_RE = re.compile(
    r"^[ \t]*(?:pub[ \t]+)?(struct|enum|typedef|union)[ \t]+([A-Za-z_]\w*)"
    r"(?=\s*[{;])",
    re.M,
)
PUB_CT_RE = re.compile(
    r"^pub[ \t]+(struct|enum|typedef|union)[ \t]+(ct_[A-Za-z0-9_]*)",
    re.M,
)
PUB_LOWER_RE = re.compile(
    r"^pub[ \t]+(struct|enum|typedef|union)[ \t]+([a-z][A-Za-z0-9_]*)",
    re.M,
)
DIRECTIVE_RE = re.compile(r"^[ \t]*#c-name[ \t]+(\S+)[ \t]*$", re.M)
C_IDENT_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
PASCAL_RE = re.compile(r"^[A-Z][A-Za-z0-9]*$")
PURE_ACTIONS = ("pure-namespace", "keep-static-shared")
PLACEHOLDERS = ("TBD", "TODO", "待补", "-")


def clean(text):
    """Replace comments and string/char bodies with spaces, keeping newlines."""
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


def source_files(root):
    files = []
    for pat in ("selfhost/ct-ast/**/*.ct", "lib/core/**/*.ct"):
        files.extend(sorted(Path(root).glob(pat)))
    return files


def source_counts(root):
    counts = {"ct_lower": 0, "ct_upper": 0, "non_ct_snake": 0}
    names = set()
    details = []
    for path in source_files(root):
        try:
            text = clean(path.read_text(errors="replace"))
        except OSError:
            continue
        for m in PUB_CT_RE.finditer(text):
            name = m.group(2)
            names.add(name)
            key = "ct_lower" if name[3].islower() else "ct_upper"
            counts[key] += 1
            details.append((key, str(path), text.count("\n", 0, m.start()) + 1,
                            name))
        for m in PUB_LOWER_RE.finditer(text):
            name = m.group(2)
            if name.startswith("ct_"):
                continue
            counts["non_ct_snake"] += 1
            details.append(("non_ct_snake", str(path),
                            text.count("\n", 0, m.start()) + 1, name))
    counts["ct_unique"] = len(names)
    return counts, details


def load_spec(path):
    rows = []
    with open(path, newline="", encoding="utf-8", errors="replace") as f:
        reader = csv.DictReader(f, delimiter="\t")
        if not reader.fieldnames:
            raise ValueError("empty spec")
        need = ("type", "kind_after", "target", "c_name", "action", "owner",
                "naming", "ddr", "ddr_signed")
        missing = [c for c in need if c not in reader.fieldnames]
        if missing:
            raise ValueError("spec missing columns: " + ", ".join(missing))
        for line_no, row in enumerate(reader, 2):
            row["_line"] = line_no
            rows.append(row)
    return rows


def live(row):
    return (row.get("kind_after") != "deleted"
            and row.get("action") != "drop-phantom-row")


def spec_rules(rows):
    counts = {"target_non_pascal": 0, "target_ct": 0, "ns_behavior": 0}
    details = []
    for row in rows:
        if not live(row):
            continue
        target = (row.get("target") or "").strip()
        if target in ("", "none", "-"):
            continue
        if not PASCAL_RE.match(target):
            counts["target_non_pascal"] += 1
            details.append(("target_non_pascal", row["_line"], row.get("type"),
                            target))
        if target.startswith("ct_"):
            counts["target_ct"] += 1
            details.append(("target_ct", row["_line"], row.get("type"), target))
        if target.endswith("Ns") and (row.get("action") or "") not in PURE_ACTIONS:
            counts["ns_behavior"] += 1
            details.append(("ns_behavior", row["_line"], row.get("type"),
                            target))
    return counts, details


def directive_rules(root, rows):
    counts = {"c_name_directives": 0, "directive_bad": 0,
              "directive_duplicate": 0, "directive_orphan": 0,
              "directive_mismatch": 0}
    details = []
    by_type = {}
    by_target = {}
    for row in rows:
        if not live(row):
            continue
        by_type.setdefault((row.get("type") or "").strip(), row)
        by_target.setdefault((row.get("target") or "").strip(), row)
    seen = {}
    for path in source_files(root):
        try:
            text = clean(path.read_text(errors="replace"))
        except OSError:
            continue
        lines = text.split("\n")
        for m in DIRECTIVE_RE.finditer(text):
            line_no = text.count("\n", 0, m.start()) + 1
            value = m.group(1)
            counts["c_name_directives"] += 1
            if not C_IDENT_RE.match(value):
                counts["directive_bad"] += 1
                details.append(("directive_bad", str(path), line_no,
                                "bad identifier %r" % value))
                continue
            # The directive must sit immediately before a type declaration.
            j = line_no  # 0-based index of the next line
            while j < len(lines) and not lines[j].strip():
                j += 1
            decl = TYPE_DECL_RE.match(lines[j]) if j < len(lines) else None
            if not decl:
                counts["directive_bad"] += 1
                details.append(("directive_bad", str(path), line_no,
                                "not before a type declaration"))
                continue
            type_name = decl.group(2)
            if type_name in seen:
                counts["directive_duplicate"] += 1
                details.append(("directive_duplicate", str(path), line_no,
                                type_name))
                continue
            seen[type_name] = value
            row = by_type.get(type_name) or by_target.get(type_name)
            if row is None:
                counts["directive_orphan"] += 1
                details.append(("directive_orphan", str(path), line_no,
                                type_name))
                continue
            c_name = (row.get("c_name") or "").strip()
            if c_name in ("", "-") or c_name != value:
                counts["directive_mismatch"] += 1
                details.append(("directive_mismatch", str(path), line_no,
                                "%s: directive %r != c_name %r"
                                % (type_name, value, c_name)))
    return counts, details


def measure(root, spec):
    src_counts, src_details = source_counts(root)
    rows = load_spec(spec)
    spec_counts, spec_details = spec_rules(rows)
    dir_counts, dir_details = directive_rules(root, rows)
    metrics = {}
    metrics.update(src_counts)
    metrics.update(spec_counts)
    metrics.update(dir_counts)
    for key in METRICS:
        metrics.setdefault(key, 0)
    return metrics, src_details + spec_details + dir_details


def load_baseline(path):
    vals = {}
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split()
            if len(parts) < 2:
                continue
            try:
                vals[parts[0]] = int(parts[1])
            except ValueError:
                continue
    return vals


def summary(metrics):
    return " ".join("%s=%d" % (k, metrics[k]) for k in METRICS)


def show(details, verbose):
    out = []
    for item in details if verbose else details[:20]:
        out.append("  %s: %s" % (item[0], ":".join(str(x) for x in item[1:])))
    if not verbose and len(details) > 20:
        out.append("  (use --verbose for every hit)")
    return out


def report(a, root):
    spec = Path(a.spec) if a.spec else root / SPEC
    metrics, details = measure(root, spec)
    if a.json:
        print(json.dumps({"metrics": metrics, "details": details}, indent=2,
                         sort_keys=True))
        return 0
    print("naming: " + summary(metrics))
    for line in show(details, a.verbose):
        print(line)
    return 0


def check(a, root):
    spec = Path(a.spec) if a.spec else root / SPEC
    base_path = Path(a.baseline) if a.baseline else root / BASELINE
    if not base_path.is_file():
        print("naming: baseline not found: %s" % base_path, file=sys.stderr)
        return 2
    metrics, details = measure(root, spec)
    baseline = load_baseline(base_path)
    bad = {}
    for key in RATCHET:
        pinned = baseline.get(key)
        if pinned is None:
            bad[key] = (metrics[key], "missing")
        elif metrics[key] > pinned:
            bad[key] = (metrics[key], pinned)
    for key in ABSOLUTE:
        if metrics[key] != 0:
            bad[key] = (metrics[key], 0)
    if a.json:
        print(json.dumps({"metrics": metrics, "baseline": baseline, "bad": bad,
                          "details": details}, indent=2, sort_keys=True))
    if bad:
        print("naming: FAIL " + summary(metrics))
        for key, (got, want) in bad.items():
            print("  %s: got %s, want %s" % (key, got, want))
        for line in show(details, a.verbose):
            print(line)
        return 1
    print("naming: OK " + summary(metrics))
    return 0


def write_baseline(a, root):
    spec = Path(a.spec) if a.spec else root / SPEC
    base_path = Path(a.baseline) if a.baseline else root / BASELINE
    metrics, _ = measure(root, spec)
    old = load_baseline(base_path) if base_path.is_file() else {}
    for key in RATCHET:
        if key in old and metrics[key] > old[key]:
            print("naming: refusing to pin new debt: %s %d > %d"
                  % (key, metrics[key], old[key]), file=sys.stderr)
            return 1
    base_path.parent.mkdir(parents=True, exist_ok=True)
    with open(base_path, "w", encoding="utf-8") as f:
        f.write("# naming-baseline v1 (S0-04; only-down ratchet)\n")
        f.write("# ct_lower/ct_upper/non_ct_snake/ct_unique only decrease.\n")
        for key in RATCHET:
            f.write("%s\t%d\n" % (key, metrics[key]))
    abs_bad = [k for k in ABSOLUTE if metrics[k]]
    print("naming: wrote %s (%s)"
          % (base_path, " ".join("%s=%d" % (k, metrics[k]) for k in RATCHET)))
    if abs_bad:
        print("naming: warning: absolute rules still red: "
              + " ".join("%s=%d" % (k, metrics[k]) for k in abs_bad))
    return 0


def write_fixture(root, source, spec_rows):
    (root / "selfhost" / "ct-ast").mkdir(parents=True, exist_ok=True)
    (root / "selfhost" / "ct-ast" / "x.h.ct").write_text(source)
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
        for row in spec_rows:
            w.writerow(row)
    base = root / BASELINE
    base.parent.mkdir(parents=True, exist_ok=True)
    base.write_text("# fixture baseline\n"
                    "ct_lower\t0\nct_upper\t0\nnon_ct_snake\t0\nct_unique\t0\n")
    return spec, base


def spec_row(type_, target, c_name="ct_Foo", action="keep-instance",
             kind_after="host", owner="Foo"):
    return [type_, "host", kind_after, "selfhost/ct-ast/x.h.ct", target,
            c_name, action, owner, "none", "-", "-", "-", "none", "none", "0",
            "-", "-", "ok", "-", "-", "-"]


def selftest():
    work = Path(tempfile.mkdtemp(prefix="oo-naming."))
    cases = []

    def run_case(name, source, rows, want_bad, want_metrics=None):
        root = work / name
        spec, base = write_fixture(root, source, rows)
        metrics, details = measure(root, spec)
        bad = {}
        pinned = load_baseline(base)
        for key in RATCHET:
            if metrics[key] > pinned.get(key, 0):
                bad[key] = metrics[key]
        for key in ABSOLUTE:
            if metrics[key]:
                bad[key] = metrics[key]
        ok = set(bad) == set(want_bad)
        if want_metrics:
            ok = ok and all(metrics[k] == v for k, v in want_metrics.items())
        cases.append((name, ok, metrics, sorted(bad), sorted(want_bad)))
        return ok

    clean_src = "pub struct Foo { int x; }\n"
    clean_rows = [spec_row("Foo", "Foo")]
    run_case("clean", clean_src, clean_rows, [])

    run_case("ct-lower",
             clean_src + "pub struct ct_foo { int x; }\n",
             clean_rows, ["ct_lower", "ct_unique"],
             {"ct_lower": 1, "ct_unique": 1})
    run_case("non-ct-snake",
             clean_src + "pub struct foo_bar { int x; }\n",
             clean_rows, ["non_ct_snake"], {"non_ct_snake": 1})
    run_case("target-ct", clean_src,
             [spec_row("Foo", "ct_Foo")],
             ["target_ct", "target_non_pascal"])
    run_case("target-snake", clean_src,
             [spec_row("Foo", "foo_bar")], ["target_non_pascal"])
    run_case("ns-behavior", clean_src,
             [spec_row("Foo", "FooNs", action="host-instance")],
             ["ns_behavior"])
    run_case("directive-dup",
             "#c-name ct_Foo\npub struct Foo { int x; }\n"
             "#c-name ct_Bar\npub struct Foo { int x; }\n",
             clean_rows, ["directive_duplicate"])
    run_case("directive-mismatch",
             "#c-name ct_Other\npub struct Foo { int x; }\n",
             clean_rows, ["directive_mismatch"])

    # --write-baseline must refuse to pin new debt.
    root = work / "baseline-grow"
    spec, base = write_fixture(root, clean_src + "pub struct ct_Foo { int x; }\n",
                               clean_rows)

    class A:
        pass

    a = A()
    a.spec = str(spec)
    a.baseline = str(base)
    rc = write_baseline(a, root)

    shutil.rmtree(work, ignore_errors=True)
    bad_cases = [c for c in cases if not c[1]]
    for name, ok, metrics, got, want in cases:
        print("  %-18s %s %s" % (name, "ok" if ok else "FAIL", summary(metrics)))
        if not ok:
            print("                    got bad=%s want bad=%s" % (got, want))
    print("  %-18s %s rc=%d (want 1)"
          % ("baseline-grow", "ok" if rc == 1 else "FAIL", rc))
    if bad_cases or rc != 1:
        print("check-naming selftest: FAIL (%d/%d cases)"
              % (len(bad_cases) + (0 if rc == 1 else 1), len(cases) + 1))
        return 1
    print("check-naming selftest: ok (%d cases)" % (len(cases) + 1))
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description="Ct source-name / c_name gate (OO S0-04)")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--spec", default="")
    ap.add_argument("--baseline", default="")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--verbose", action="store_true")
    a = ap.parse_args(argv)

    if a.selftest:
        return selftest()
    root = Path(a.root)
    if not (root / "selfhost" / "ct-ast").is_dir():
        print("naming: no selfhost/ct-ast under %s" % root, file=sys.stderr)
        return 2
    try:
        if a.write_baseline:
            return write_baseline(a, root)
        if a.check:
            return check(a, root)
        if a.report or a.json:
            return report(a, root)
    except (OSError, ValueError) as e:
        print("naming: %s" % e, file=sys.stderr)
        return 2
    ap.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
