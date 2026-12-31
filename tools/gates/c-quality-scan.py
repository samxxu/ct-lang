#!/usr/bin/env python3
"""c-quality-scan.py - BOOT-C-QUALITY static scan + CQ-1 soft metrics.

D-077/D-078/D-084: ordinary generated C (bootstrap/ct-ast/**.c|.h, excluding
*.abi.* and *.shim.*) is scanned for:

  * forbidden APIs (D-085) - hard, increase over baseline fails;
  * strict compiler warnings (D-078) - hard baseline keyed file + compiler
    family + rule, only-down;
  * CQ-1 readability metrics (D-084) - report + ratchet, never fails here
    unless --strict-cq is passed (B3 integration: soft).

Baseline format (tools/gates/c-quality-baseline.tsv):

    file<TAB>metric<TAB>value

Metrics:
  forbid:<api>                forbidden API occurrence count
  warn:<family>:<rule>        strict-warning count (-W... tag)
  cq:fn_gt_500                functions longer than 500 lines
  cq:fn_gt_200                functions longer than 200 lines
  cq:branch_gt_100            functions with more than 100 branches
  cq:col120_lines             lines longer than 120 columns
  cq:preamble_lines           lines before the first .c function definition

Usage:
  python3 tools/gates/c-quality-scan.py --root . --baseline FILE \
      [--cc cc] [--report DIR] [--strict-cq]
  python3 tools/gates/c-quality-scan.py --root . --baseline FILE \
      --merge-baseline --family clang [--cc cc]
  python3 tools/gates/c-quality-scan.py --root . --baseline FILE \
      --update-baseline [--cc cc]

--update-baseline only lowers/removes existing rows (D-084 only-down); new rows
or cross-family refreshes use --merge-baseline explicitly and are reviewed.
"""
import argparse
import os
import re
import subprocess
import sys

FORBIDDEN = [
    ("gets", r"\bgets\s*\("),
    ("sprintf", r"\b(?:v?sprintf)\s*\("),
    ("strcpy", r"\bstrcpy\s*\("),
    ("strcat", r"\bstrcat\s*\("),
    ("scanf", r"\b(?:f?scanf|sscanf)\s*\("),
    ("system", r"\b(?:system|popen)\s*\("),
    ("tmpnam", r"\b(?:tmpnam|mktemp)\s*\("),
]


def strip_comments(text):
    # Preserve line count and string literals; remove C comments only.
    out = []
    i = 0
    n = len(text)
    state = "code"
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state == "code":
            if c == "/" and nxt == "/":
                state = "line"
                out.append(" ")
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "block"
                out.append("  ")
                i += 2
                continue
            if c == '"':
                state = "str"
            elif c == "'":
                state = "chr"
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
            else:
                out.append("\n" if c == "\n" else " ")
                i += 1
        elif state in ("str", "chr"):
            quote = '"' if state == "str" else "'"
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 2
                continue
            if c == quote:
                state = "code"
            i += 1
    return "".join(out)


def code_mask(text):
    """Return code with comments and string/char literals blanked."""
    out = []
    i = 0
    n = len(text)
    state = "code"
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state == "code":
            if c == "/" and nxt == "/":
                state = "line"
                out.append(" ")
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "block"
                out.append("  ")
                i += 2
                continue
            if c == '"':
                state = "str"
                out.append(" ")
                i += 1
                continue
            if c == "'":
                state = "chr"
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
            else:
                out.append("\n" if c == "\n" else " ")
                i += 1
        elif state in ("str", "chr"):
            quote = '"' if state == "str" else "'"
            if c == "\\" and i + 1 < n:
                out.append(" ")
                i += 2
                continue
            if c == quote:
                state = "code"
            out.append("\n" if c == "\n" else " ")
            i += 1
    return "".join(out)


def list_sources(root):
    base = os.path.join(root, "bootstrap", "ct-ast")
    c_files = []
    h_files = []
    if not os.path.isdir(base):
        return c_files, h_files
    for name in sorted(os.listdir(base)):
        if ".abi." in name or ".shim." in name:
            continue
        path = os.path.join(base, name)
        if not os.path.isfile(path):
            continue
        if name.endswith(".c"):
            c_files.append(path)
        elif name.endswith(".h"):
            h_files.append(path)
    return c_files, h_files


def func_metrics(text):
    """Find top-level C function definitions: (lines, branches)."""
    code = code_mask(text)
    lines = text.splitlines()
    n = len(code)
    i = 0
    decl_start = 0
    funcs = []
    while i < n:
        c = code[i]
        if c == ";":
            decl_start = i + 1
            i += 1
            continue
        if c == "{":
            sig = code[decl_start:i]
            s = " ".join(sig.split())
            is_func = ("(" in s and ")" in s and "=" not in s
                       and not re.match(r"^(typedef|struct|union|enum)\b", s)
                       and not re.match(r"^(if|for|while|switch|do|else)\b", s))
            j = i
            d = 0
            while j < n:
                if code[j] == "{":
                    d += 1
                elif code[j] == "}":
                    d -= 1
                    if d == 0:
                        break
                j += 1
            if is_func:
                body = code[i:j + 1]
                start_line = code.count("\n", 0, decl_start) + 1
                while start_line < len(lines) + 1 and not lines[start_line - 1].strip():
                    start_line += 1
                end_line = code.count("\n", 0, min(j + 1, n)) + 1
                branches = len(re.findall(r"\b(if|for|while|case)\b", body))
                funcs.append((start_line, end_line, branches))
            i = j + 1
            decl_start = i
            continue
        i += 1
    return funcs


def static_metrics(root):
    c_files, h_files = list_sources(root)
    metrics = {}

    def put(path, metric, value):
        if value:
            rel = os.path.relpath(path, root)
            metrics[(rel, metric)] = value

    for path in c_files + h_files:
        with open(path, "r", encoding="utf-8", errors="replace") as f:
            text = f.read()
        code = strip_comments(text)
        for name, pat in FORBIDDEN:
            n = len(re.findall(pat, code))
            put(path, "forbid:" + name, n)
        lines = text.splitlines()
        put(path, "cq:col120_lines", sum(1 for l in lines if len(l) > 120))

    for path in c_files:
        with open(path, "r", encoding="utf-8", errors="replace") as f:
            text = f.read()
        funcs = func_metrics(text)
        fn500 = sum(1 for s, e, b in funcs if e - s + 1 > 500)
        fn200 = sum(1 for s, e, b in funcs if e - s + 1 > 200)
        br100 = sum(1 for s, e, b in funcs if b > 100)
        put(path, "cq:fn_gt_500", fn500)
        put(path, "cq:fn_gt_200", fn200)
        put(path, "cq:branch_gt_100", br100)
        # Preamble: lines before first function definition.
        lines = text.splitlines()
        first = min((s for s, e, b in funcs), default=len(lines) + 1)
        put(path, "cq:preamble_lines", first - 1)
    return metrics, c_files, h_files


def compiler_family(cc):
    try:
        p = subprocess.run([cc, "--version"], stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, universal_newlines=True)
        out = p.stdout or ""
    except OSError:
        return "unknown"
    if "clang" in out.lower():
        return "clang"
    if "gcc" in out.lower() or "free software foundation" in out.lower():
        return "gcc"
    return "unknown"


STRICT_FLAGS = [
    "-std=c99", "-D_DEFAULT_SOURCE", "-I", "bootstrap/ct-ast",
    "-Wall", "-Wextra", "-Wconversion", "-Wcast-qual", "-Wformat=2",
    "-Wshadow", "-Wstrict-prototypes", "-Wmissing-prototypes", "-Wundef",
    "-fsyntax-only",
]


def warn_metrics(root, cc, c_files, family):
    metrics = {}
    for path in c_files:
        rel = os.path.relpath(path, root)
        cmd = [cc] + STRICT_FLAGS + [rel]
        p = subprocess.run(cmd, cwd=root, stdout=subprocess.PIPE,
                           stderr=subprocess.PIPE, universal_newlines=True)
        text = (p.stderr or "") + (p.stdout or "")
        counts = {}
        for line in text.splitlines():
            if "warning:" not in line:
                continue
            m = re.search(r"\[-W([A-Za-z0-9_-]+)\]", line)
            rule = "W" + m.group(1) if m else "Wunknown"
            counts[rule] = counts.get(rule, 0) + 1
        for rule, v in counts.items():
            metrics[(rel, "warn:%s:%s" % (family, rule))] = v
    return metrics


def load_baseline(path):
    rows = {}
    comments = []
    if not os.path.exists(path):
        return rows, comments
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            if line.startswith("#"):
                comments.append(line.rstrip("\n"))
                continue
            line = line.rstrip("\n")
            if not line:
                continue
            parts = line.split("\t")
            if len(parts) < 3:
                continue
            try:
                rows[(parts[0], parts[1])] = int(parts[2])
            except ValueError:
                continue
    return rows, comments


def write_baseline(path, rows, comments):
    with open(path, "w", encoding="utf-8") as f:
        if comments:
            for c in comments:
                f.write(c + "\n")
        else:
            f.write("# c-quality-baseline v1 (D-078/D-084; only-down)\n")
            f.write("# file<TAB>metric<TAB>value\n")
        for (fpath, metric) in sorted(rows):
            f.write("%s\t%s\t%d\n" % (fpath, metric, rows[(fpath, metric)]))


def is_hard_metric(metric):
    return metric.startswith("forbid:") or metric.startswith("warn:")


def report(root, outdir, static, warnings, soft_issues, hard_issues, baseline_rows):
    md = []
    js = []
    md.append("# CQ-1 quality report")
    md.append("")
    md.append("- root: `%s`" % root)
    md.append("- files scanned: %d" % len(static))
    md.append("- hard issues: %d" % len(hard_issues))
    md.append("- soft ratchet warnings: %d" % len(soft_issues))
    md.append("")
    md.append("## CQ-1 metrics")
    md.append("")
    md.append("| metric | value |")
    md.append("| --- | ---: |")
    totals = {
        "fn>500": 0, "fn>200": 0, "branch>100": 0,
        "col120": 0, "preamble": 0,
    }
    for (rel, metric), val in static.items():
        if metric == "cq:fn_gt_500":
            totals["fn>500"] += val
        elif metric == "cq:fn_gt_200":
            totals["fn>200"] += val
        elif metric == "cq:branch_gt_100":
            totals["branch>100"] += val
        elif metric == "cq:col120_lines":
            totals["col120"] += val
        elif metric == "cq:preamble_lines":
            totals["preamble"] += val
    md.append("| functions > 500 lines | %d |" % totals["fn>500"])
    md.append("| functions > 200 lines | %d |" % totals["fn>200"])
    md.append("| functions > 100 branches | %d |" % totals["branch>100"])
    md.append("| lines > 120 columns | %d |" % totals["col120"])
    md.append("| preamble lines | %d |" % totals["preamble"])
    md.append("")
    if soft_issues:
        md.append("## soft ratchet warnings")
        md.append("")
        for rel, metric, cur, base in soft_issues[:50]:
            md.append("- `%s` %s: %d > baseline %d" % (rel, metric, cur, base))
        md.append("")
    if hard_issues:
        md.append("## hard baseline failures")
        md.append("")
        for rel, metric, cur, base in hard_issues[:50]:
            md.append("- `%s` %s: %d > baseline %d" % (rel, metric, cur, base))
        md.append("")
    try:
        os.makedirs(outdir, exist_ok=True)
        with open(os.path.join(outdir, "quality-report.md"), "w", encoding="utf-8") as f:
            f.write("\n".join(md) + "\n")
        import json
        data = {
            "files": len(static),
            "hard": [
                {"file": r, "metric": m, "value": c, "baseline": b}
                for r, m, c, b in hard_issues
            ],
            "soft": [
                {"file": r, "metric": m, "value": c, "baseline": b}
                for r, m, c, b in soft_issues
            ],
            "metrics": {"fn_gt_500": totals["fn>500"],
                        "fn_gt_200": totals["fn>200"],
                        "branch_gt_100": totals["branch>100"],
                        "col120_lines": totals["col120"],
                        "preamble_lines": totals["preamble"]},
        }
        with open(os.path.join(outdir, "quality-report.json"), "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2, sort_keys=True)
            f.write("\n")
    except OSError:
        pass
    return "\n".join(md)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--baseline", required=True)
    ap.add_argument("--cc", default=os.environ.get("CC", "cc"))
    ap.add_argument("--family", default="")
    ap.add_argument("--report", default="")
    ap.add_argument("--strict-cq", action="store_true")
    ap.add_argument("--init-baseline", action="store_true")
    ap.add_argument("--merge-baseline", action="store_true")
    ap.add_argument("--update-baseline", action="store_true")
    args = ap.parse_args()

    root = os.path.abspath(args.root)
    static, c_files, h_files = static_metrics(root)
    family = args.family or compiler_family(args.cc)
    warnings = warn_metrics(root, args.cc, c_files, family)

    cur = {}
    cur.update(static)
    cur.update(warnings)

    if args.init_baseline or args.merge_baseline:
        old, comments = load_baseline(args.baseline)
        new = {}
        if args.merge_baseline:
            for key, val in old.items():
                metric = key[1]
                if metric.startswith("warn:") and not metric.startswith(
                        "warn:%s:" % family):
                    new[key] = val
                    continue
                # drop static/this family rows - refreshed below
        for key, val in cur.items():
            new[key] = val
        write_baseline(args.baseline, new, comments)
        print("c-quality-scan: wrote %d baseline rows (%s)" % (len(new), family))
        return 0

    rows, comments = load_baseline(args.baseline)
    hard_issues = []
    soft_issues = []
    # only consider static + this compiler family warnings
    for (rel, metric), val in sorted(cur.items()):
        base = rows.get((rel, metric), 0)
        if val > base:
            if is_hard_metric(metric):
                hard_issues.append((rel, metric, val, base))
            else:
                soft_issues.append((rel, metric, val, base))

    if args.update_baseline:
        if hard_issues:
            print("c-quality-scan: refusing to update baseline with hard increases")
            return 1
        new = dict(rows)
        for key in list(new):
            if key[1].startswith("warn:") and not key[1].startswith(
                    "warn:%s:" % family):
                continue
            if key not in cur:
                del new[key]
            elif cur[key] <= new[key]:
                new[key] = cur[key]
        write_baseline(args.baseline, new, comments)
        print("c-quality-scan: updated baseline %d rows" % len(new))
        return 0

    if args.report:
        print(report(root, args.report, static, warnings, soft_issues,
                     hard_issues, rows))
    else:
        print("c-quality-scan: files=%d hard_issues=%d cq_soft_warnings=%d (%s)"
              % (len(c_files) + len(h_files), len(hard_issues),
                 len(soft_issues), family))
        for rel, metric, val, base in hard_issues[:15]:
            print("  FAIL %s %s: %d > baseline %d" % (rel, metric, val, base))
        for rel, metric, val, base in soft_issues[:10]:
            print("  warn %s %s: %d > baseline %d" % (rel, metric, val, base))
        if len(soft_issues) > 10:
            print("  ... %d more CQ soft warnings" % (len(soft_issues) - 10))

    if hard_issues:
        return 1
    if args.strict_cq and soft_issues:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
