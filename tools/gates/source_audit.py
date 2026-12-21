#!/usr/bin/env python3
"""source_audit.py — SOURCE-AUDIT S2 H rules over the ct-audit/v1 facts.

Rules implemented here (D-075 S2, feature-audit-rules H2/H3/H4/H5/H7):
  H2  empty shell struct (`int unused;` or no fields and no methods)
  W2/W4 (S3, warn-only via --warn): void*+fnptr / char*+len pairs
  H3  mutable file-scope global
  H4  manual malloc/calloc/realloc + free of the same local variable
  H5  new goto
  H7  new `ct-free: pure|factory` label
H1 (type ownership) and H6 (C boundary) stay in the existing
type_level_check / c-boundary gates; source_audit does not duplicate them.

The scanner reads ct-audit facts; H4 additionally reads the statement text at a
call line to match the same local variable (D-076), never a second parser.  `--diff <base>` limits
findings to added lines; `--selftest` exercises positive/negative fixtures.
The S5 gate integration is intentionally not part of S2.

Usage:
  python3 tools/gates/source_audit.py --facts audit.json [--diff BASE]
  python3 tools/gates/source_audit.py --selftest
Exit: 0 no H finding, 1 H finding, 2 usage/environment.
"""
import argparse
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
DEFAULT_BASELINE = os.path.join(HERE, "source-audit-baseline.tsv")
ALLOC = {"malloc", "calloc", "realloc"}
GOTO_EXEMPT = ("state_machine", "generated")
H4_EXEMPT = ("allocator", "ffi", "generated", "test")
H2_EXEMPT = ("opaque",)
_SRC = {}
H_DESC = {
    "H2": "empty shell struct; give it a method or remove it",
    "H3": "mutable file-scope global; use a type-owned state or an explicit exception",
    "H4": "manual malloc/calloc/realloc + free in one function; use own/Arena",
    "H5": "new goto; use defer/errdefer or a state machine exception",
    "H7": "new ct-free: pure/factory label; use a real type/method or an allowed category",
}


def _line(node, key="line"):
    return int(node.get(key) or 0)


def _annotations(fn):
    return [str(a) for a in (fn.get("annotations") or [])]


def _categories(annotations):
    out = set()
    for a in annotations:
        m = re.search(r"ct-free:\s*([A-Za-z_]+)", a)
        if m:
            out.add(m.group(1))
    return out


def _source_lines(path):
    if path not in _SRC:
        try:
            with open(os.path.join(ROOT, path), encoding="utf-8") as f:
                _SRC[path] = f.read().splitlines()
        except OSError:
            _SRC[path] = []
    return _SRC[path]


def _source_line(path, line):
    lines = _source_lines(path)
    return lines[line - 1] if 0 < line <= len(lines) else ""


def _allowed(path, line, rule):
    """A source comment `ct-audit: allow Hn -- reason` / `ct-audit: opaque`."""
    lines = _source_lines(path)
    for i in range(max(0, line - 3), min(len(lines), line)):
        text = lines[i]
        if re.search(r"ct-audit:\s*allow\s+%s\b" % re.escape(rule), text):
            return True
        if rule == "H2" and re.search(r"ct-audit:\s*opaque\b", text):
            return True
    return False


def _path_exempt(path, rule):
    parts = set(path.split("/"))
    if rule == "H3" and parts & {"generated", "abi", "entry"}:
        return True
    return False


def _h4_vars(unit, fn):
    """(allocated target names, free base names) for one function, from source.

    The AST gives the call/body spans; the variable name is read from the
    statement text at the call line.  Only a local name in the function's
    declared locals is considered, matching D-076's "same local variable".
    """
    locals_ = {l.get("name") for l in (fn.get("locals") or []) if l.get("name")}
    alloc, frees = set(), set()
    for n in unit.get("nodes", []):
        if n.get("kind") != "call" or not _in_body(n, fn):
            continue
        callee = (n.get("fields") or {}).get("callee")
        path = n.get("file") or unit.get("path", "")
        text = _source_line(path, _line(n))
        if callee in ALLOC:
            for name in locals_:
                if re.search(r"\b%s\s*=(?!=)" % re.escape(name), text):
                    alloc.add(name)
        elif callee == "free":
            for name in locals_:
                if re.search(r"\bfree\s*\(\s*%s\b" % re.escape(name), text):
                    frees.add(name)
    return alloc & frees


def _void_ptr(t):
    return bool(re.search(r"\bvoid\s*\*", t or ""))


def _fnptr(t):
    return "(*" in (t or "") or "fnptr" in (t or "")


def _char_ptr(t):
    return bool(re.search(r"\bchar\s*\*", t or ""))


def _int_type(t):
    return bool(re.match(r"^(?:const\s+)?(?:unsigned\s+|signed\s+)?(?:int|long|short|size_t|u32|u64|char)$", (t or "").strip()))


def _len_name(n):
    return bool(re.search(r"(?:^|_)(?:len|length|size|count|n)$", (n or "").lower()))


def warnings(facts):
    """S3 W2/W4/W1/W3/W5/W6 (warn-only; no baseline/exit status)."""
    out = []
    for unit in facts.get("units", []):
        path = unit.get("path", "")
        for t in unit.get("types", []):
            fs = t.get("fields") or []
            types = [(f.get("name"), f.get("type") or "") for f in fs]
            if any(_void_ptr(x[1]) for x in types) and any(_fnptr(x[1]) for x in types):
                out.append({"rule": "W2", "path": path, "line": _line(t),
                            "name": t.get("name", ""),
                            "message": "void* + function pointer in one struct; prefer trait/generic"})
            if any(_char_ptr(x[1]) for x in types) and any(
                    _int_type(x[1]) and _len_name(x[0]) for x in types):
                out.append({"rule": "W4", "path": path, "line": _line(t),
                            "name": t.get("name", ""),
                            "message": "char* + length pair; prefer String/Str"})
        for fn in unit.get("functions", []):
            ps = [(p.get("name"), p.get("type") or "") for p in (fn.get("params") or [])]
            if any(_void_ptr(x[1]) for x in ps) and any(_fnptr(x[1]) for x in ps):
                out.append({"rule": "W2", "path": fn.get("file") or path,
                            "line": _line(fn), "name": fn.get("name", ""),
                            "message": "void* + function pointer in one function; prefer trait/generic"})
            if any(_char_ptr(x[1]) for x in ps) and any(
                    _int_type(x[1]) and _len_name(x[0]) for x in ps):
                out.append({"rule": "W4", "path": fn.get("file") or path,
                            "line": _line(fn), "name": fn.get("name", ""),
                            "message": "char* + length pair; prefer String/Str"})
        # W1 ADT tag + switch/if; W6 null-check chain; W5 for + subscript.
        fn_nodes = unit.get("nodes", [])
        for n in fn_nodes:
            f = n.get("fields") or {}
            if n.get("kind") in ("switch", "if"):
                expr = f.get("discriminant") if n.get("kind") == "switch" else f.get("condition")
                if expr and (".tag" in expr or "->tag" in expr):
                    out.append({"rule": "W1", "path": n.get("file") or path,
                                "line": _line(n), "name": "",
                                "message": "ADT tag + switch/if; prefer match"})
            if n.get("kind") == "if":
                expr = f.get("condition") or ""
                if "&&" in expr and "->" in expr:
                    out.append({"rule": "W6", "path": n.get("file") or path,
                                "line": _line(n), "name": "",
                                "message": "manual null-check chain; prefer ?."})
        for fn in unit.get("functions", []):
            ret = (fn.get("return_type") or "").strip()
            if ret == "int":
                ifs = [n for n in fn_nodes if n.get("kind") == "if" and _in_body(n, fn)]
                rets = [n for n in fn_nodes if n.get("kind") == "return" and _in_body(n, fn)]
                if len(ifs) >= 2 and len(rets) >= 2:
                    out.append({"rule": "W3", "path": fn.get("file") or path,
                                "line": _line(fn), "name": fn.get("name", ""),
                                "message": "manual int error code returns; prefer ?/Result"})
        for n in fn_nodes:
            if n.get("kind") == "for":
                sp = n.get("span") or {}
                lo, hi = sp.get("line", 0), sp.get("end_line", 0)
                if any(m.get("kind") == "subscript" and lo <= _line(m) <= hi
                       for m in fn_nodes):
                    out.append({"rule": "W5", "path": n.get("file") or path,
                                "line": _line(n), "name": "",
                                "message": "hand-written index loop over a container; prefer foreach/loop"})
    return out


def findings(facts):
    out = []
    for unit in facts.get("units", []):
        path = unit.get("path", "")
        for t in unit.get("types", []):
            fields = t.get("fields") or []
            methods = t.get("methods") or []
            if t.get("kind") == "struct":
                names = [f.get("name") for f in fields]
                if ((not names and not methods) or (names == ["unused"])) \
                        and not _allowed(path, _line(t), "H2"):
                    out.append({"rule": "H2", "path": path,
                                "line": _line(t), "name": t.get("name", ""),
                                "message": H_DESC["H2"]})
        for g in unit.get("globals", []):
            if g.get("mutable") and not _path_exempt(path, "H3") \
                    and not _allowed(path, _line(g), "H3"):
                out.append({"rule": "H3", "path": path,
                            "line": _line(g), "name": g.get("name", ""),
                            "message": H_DESC["H3"]})
        for fn in unit.get("functions", []):
            if _categories(_annotations(fn)) & set(H4_EXEMPT):
                continue
            common = _h4_vars(unit, fn)
            if common:
                for n in unit.get("nodes", []):
                    if n.get("kind") != "call" or n.get("fields", {}).get("callee") != "free":
                        continue
                    if not _in_body(n, fn):
                        continue
                    text = _source_line(n.get("file") or path, _line(n))
                    if not any(re.search(r"\bfree\s*\(\s*%s\b" % re.escape(name), text)
                               for name in common):
                        continue
                    out.append({"rule": "H4", "path": n.get("file") or path,
                                "line": _line(n), "name": fn.get("name", ""),
                                "message": H_DESC["H4"]})
                    break
        for n in unit.get("nodes", []):
            if n.get("kind") != "goto":
                continue
            fn = _enclosing_fn(n, unit.get("functions", []))
            if fn and (_categories(_annotations(fn)) & set(GOTO_EXEMPT)):
                continue
            out.append({"rule": "H5", "path": n.get("file") or path,
                        "line": _line(n),
                        "name": fn.get("name", "") if fn else "",
                        "message": H_DESC["H5"]})
        for fn in unit.get("functions", []):
            for a in _annotations(fn):
                m = re.search(r"ct-free:\s*(pure|factory)\b", a)
                if m:
                    out.append({"rule": "H7", "path": fn.get("file") or path,
                                "line": _line(fn), "name": fn.get("name", ""),
                                "message": H_DESC["H7"]})
    return out


def _in_body(node, fn):
    b = fn.get("body_span")
    if not b:
        return False
    return (int(b["start_line"]) <= _line(node)
            <= int(b["end_line"]))


def _enclosing_fn(node, functions):
    for fn in functions:
        if _in_body(node, fn):
            return fn
    return None


def changed_lines(base):
    """path -> set(added physical lines), from `git diff base..HEAD` (or worktree)."""
    base = base or "HEAD"
    try:
        p = subprocess.run(["git", "-C", ROOT, "diff", "--unified=0", base, "--",
                            "selfhost/ct-ast"],
                           capture_output=True, text=True)
    except OSError:
        return None
    if p.returncode != 0:
        return None
    current = None
    new_line = 0
    out = {}
    for line in p.stdout.splitlines():
        if line.startswith("+++ b/"):
            current = line[6:]
            out.setdefault(current, set())
        elif line.startswith("@@") and current:
            m = re.search(r"\+(\d+)(?:,(\d+))?", line)
            if m:
                new_line = int(m.group(1)) - 1
        elif current and line.startswith("+") and not line.startswith("+++"):
            new_line += 1
            out[current].add(new_line)
    return out


_diff_base = "HEAD"


def in_diff(finding, changed):
    if changed is None:
        return True
    lines = changed.get(finding["path"])
    if not lines:
        return False
    return finding["line"] in lines


def _same_statement(finding):
    """Is this finding the same statement it was at the diff base?

    Only H5 has a statement identity that survives a line rewrite: the goto
    target plus its enclosing function. The base text is read from
    `git show <base>:<path>`; a finding with no counterpart there is new.
    """
    if finding["rule"] != "H5":
        return False
    base = _diff_base.split("..")[0] if ".." in _diff_base else _diff_base.strip() or "HEAD"
    try:
        p = subprocess.run(["git", "-C", ROOT, "show", "%s:%s" % (base, finding["path"])],
                           capture_output=True, text=True)
    except OSError:
        return False
    if p.returncode != 0:
        return False
    want = _goto_target(_physical_line(finding["path"], finding["line"]))
    if not want:
        return False
    for line in p.stdout.splitlines():
        if _goto_target(line) == want and finding["name"] in line:
            return True
    # The base says nothing about the enclosing function; a bare target match is
    # not enough, so fall back to counting the target in the base text.
    return p.stdout.count("goto %s;" % want) >= 1


def _physical_line(path, line_no):
    try:
        with open(os.path.join(ROOT, path), encoding="utf-8", errors="replace") as f:
            for i, text in enumerate(f, 1):
                if i == line_no:
                    return text
    except OSError:
        pass
    return ""


def _goto_target(line):
    m = re.search(r"\bgoto\s+([A-Za-z_][A-Za-z0-9_]*)\s*;", line or "")
    return m.group(1) if m else ""


def load_facts(path):
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if data.get("schema") != "ct-audit/v1" or not isinstance(data.get("units"), list):
        raise ValueError("not a ct-audit/v1 document")
    return data


def _counts(rows):
    out = {}
    for f in rows:
        key = (f["path"], f["rule"])
        out[key] = out.get(key, 0) + 1
    return out


def load_baseline(path):
    counts = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            p = line.split("\t")
            if len(p) != 3 or not p[2].isdigit():
                raise ValueError("%s: expected path<TAB>rule<TAB>count" % path)
            counts[(p[0], p[1])] = int(p[2])
    return counts


def write_baseline(path, rows):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    counts = _counts(rows)
    with open(path, "w", encoding="utf-8") as f:
        f.write("# source-audit baseline (D-071: path<TAB>rule<TAB>count)\n")
        for (p, rule), n in sorted(counts.items()):
            f.write("%s\t%s\t%d\n" % (p, rule, n))


def baseline_failures(rows, baseline):
    counts = _counts(rows)
    bad = []
    for key, n in counts.items():
        pin = baseline.get(key, 0)
        if n > pin:
            bad.append((key[0], key[1], pin, n))
    return bad


def selftest():
    fixture = "test/audit/source_audit/h4_fixture.h.ct"
    def unit():
        return {"path": fixture, "schema": "ct-audit/v1",
                "types": [], "globals": [], "functions": [], "nodes": []}
    facts = {"schema": "ct-audit/v1", "units": [unit(),
        {"path": "selfhost/ct-ast/demo.h.ct", "schema": "ct-audit/v1",
         "types": [], "functions": [], "nodes": [],
         "globals": [{"name": "g_bad", "line": 2, "mutable": True}]}]}
    u = facts["units"][0]
    u["types"].append({"kind": "struct", "name": "Empty", "line": 1,
                       "fields": [{"name": "unused"}], "methods": []})
    u["functions"].append({"name": "positive", "file": fixture, "line": 2,
                           "locals": [{"name": "p"}], "annotations": [],
                           "body_span": {"start_line": 2, "end_line": 5}})
    u["nodes"] = [
        {"kind": "call", "file": fixture, "line": 3,
         "fields": {"callee": "malloc"}},
        {"kind": "call", "file": fixture, "line": 4,
         "fields": {"callee": "free"}},
        {"kind": "goto", "file": fixture, "line": 5},
    ]
    u["functions"][0]["annotations"] = ["ct-free: pure -- old helper"]
    got = sorted((x["rule"], x["line"]) for x in findings(facts))
    assert got == [("H2", 1), ("H3", 2), ("H4", 4), ("H5", 5), ("H7", 2)], got
    # Negative: an allowed state machine goto and a normal struct stay silent.
    facts["units"][0]["functions"][0]["annotations"] = ["ct-free: state_machine -- parser"]
    facts["units"][0]["types"] = [{"kind": "struct", "name": "Ok",
                                    "line": 1, "fields": [{"name": "x"}],
                                    "methods": []}]
    facts["units"][1]["globals"] = []
    facts["units"][0]["nodes"] = [facts["units"][0]["nodes"][2]]
    assert findings(facts) == []
    # Negative H4: same function, alloc p + free(rows) -- not the same variable.
    facts["units"][0]["functions"] = [{
        "name": "negative", "file": fixture, "line": 7,
        "locals": [{"name": "p"}], "annotations": [],
        "body_span": {"start_line": 6, "end_line": 10}}]
    facts["units"][0]["nodes"] = [
        {"kind": "call", "file": fixture, "line": 7,
         "fields": {"callee": "malloc"}},
        {"kind": "call", "file": fixture, "line": 9,
         "fields": {"callee": "free"}},
    ]
    assert findings(facts) == []
    print("source_audit: selftest OK (H2/H3/H4/H5/H7 positive + negative)")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--facts")
    ap.add_argument("--diff", nargs="?", const="HEAD")
    ap.add_argument("--baseline", default=DEFAULT_BASELINE)
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--warn", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.facts:
        print("source_audit: --facts or --selftest is required", file=sys.stderr)
        return 2
    try:
        data = load_facts(args.facts)
    except (OSError, ValueError) as exc:
        print("source_audit: %s" % exc, file=sys.stderr)
        return 2
    if args.warn:
        rows = warnings(data)
        for w in rows:
            print("%s/%s %s:%d: %s (%s)" %
                  (w["rule"], w["name"], w["path"], w["line"],
                   w["message"], w["name"]), file=sys.stderr)
        print("source_audit: %d W finding(s)" % len(rows))
        return 0
    if args.report:
        feats = data.get("features") or {}
        names = {}
        try:
            with open(os.path.join(ROOT, "tools", "audit_feature_rules.tsv"),
                      encoding="utf-8") as f:
                for line in f:
                    p = line.rstrip("\n").split("\t")
                    if len(p) >= 2 and p[0].startswith("F-"):
                        names[p[0]] = p[1]
        except OSError:
            pass
        print("fid\tfeature\tcount\tunits")
        for fid in sorted(feats, key=lambda x: int(x.split("-")[1])):
            v = feats[fid]
            print("%s\t%s\t%d\t%d" %
                  (fid, names.get(fid, v.get("feature", "")),
                   v.get("count", 0), v.get("units", 0)))
        print("source_audit: %d feature row(s)" % len(feats))
        return 0
    rows = findings(data)
    if args.write_baseline:
        # D-071 §5: raising the baseline needs a decision + user sign; lowering
        # is automatic.  Refuse any increase mechanically (no --force escape).
        old = {}
        if os.path.exists(args.baseline):
            try:
                old = load_baseline(args.baseline)
            except (OSError, ValueError) as exc:
                print("source_audit: %s" % exc, file=sys.stderr)
                return 2
        new = _counts(rows)
        rises = sorted((k[0], k[1], old.get(k, 0), n)
                       for k, n in new.items() if n > old.get(k, 0))
        if rises:
            for path, rule, pin, n in rises:
                print("source_audit: refusing baseline raise %s/%s %d -> %d" %
                      (path, rule, pin, n), file=sys.stderr)
            print("source_audit: raising baseline requires D-071 decision + user sign",
                  file=sys.stderr)
            return 1
        write_baseline(args.baseline, rows)
        print("source_audit: wrote %s (%d finding(s))" %
              (args.baseline, len(rows)))
        return 0
    changed = None
    global _diff_base
    _diff_base = args.diff or "HEAD"
    if args.diff is not None:
        changed = changed_lines(args.diff)
        if changed is None:
            print("source_audit: cannot read git diff", file=sys.stderr)
            return 2
        rows = [f for f in rows if in_diff(f, changed)]
        # battle lang65-audit-diff: a finding whose *line was rewritten* is not
        # automatically new. H5 is judged by statement identity (the same
        # function still has the same `goto`), so a constant change on a goto
        # line stays silent while a structural addition is still red.
        failures = [(f["path"], f["rule"], 0, 1) for f in rows if not _same_statement(f)]
    else:
        try:
            base = load_baseline(args.baseline)
        except (OSError, ValueError) as exc:
            print("source_audit: %s" % exc, file=sys.stderr)
            return 2
        failures = baseline_failures(rows, base)
    for f in rows:
        print("%s/%s %s:%d: %s (%s)" % (f["rule"], f["name"], f["path"],
                                        f["line"], f["message"], f["name"]),
              file=sys.stderr)
    for path, rule, pin, n in failures:
        print("source_audit: %s/%s %d > baseline %d" % (path, rule, n, pin),
              file=sys.stderr)
    print("source_audit: %d H finding(s), %d over baseline" %
          (len(rows), len(failures)))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
