#!/usr/bin/env python3
"""type_cap_report.py - REF-3c B1: one honest type-cap authority (D-067 §2).

`module_check.method_count` only recognises one impl spelling (4-space indent,
single-line signature, brace on the next line).  `impl Trait for T`, `use`
prototypes and static methods fall through, so the real method face is
undercounted by 7-42x: ParseSupport 2 vs 84, Expr 11 vs 71, Stmt 15 vs 34,
Emitter 11 vs 44.  A9 could not judge the cap from that number.

This tool re-derives the two facts separately:

  * fields: `module_check.collect_types` (already accurate);
  * methods: `p85_inventory` functions with `kind == "method"`, grouped by
    `owner` (covers inherent impl, `impl Trait for T` and static methods).

The O7.0 baseline `tools/gates/type-cap-baseline.tsv` pins every existing debt
row once:

  * pinned behaviour type: `fields <= pinned.fields` and
    `methods <= pinned.methods` (only-down);
  * pinned `row` type: `methods <= pinned.methods` (fields stay exempt, as in
    `module_check --limits`); a pinned `row` that grew methods is red;
  * a new `(module, type)` not in the baseline: `fields <= 12` and
    `methods <= 12`, and no `row` type may carry methods;
  * a pinned type that changed kind is red (a row must not exempt behaviour
    debt by re-classification, D-048 §5/D-050);
  * a pinned row that disappeared is allowed (shrink direction) and reported.

Modes:
  (default)          report the current debt rows
  --check            baseline only-down check
  --type T ...       headline line per type (repeatable)
  --write-baseline   rewrite the baseline (only-down; refuses new debt)
  --amend --decision <D-n> [--decisions-dir <dir>]
                     apply a signed kind amend; the decisions directory defaults
                     to <root>/docs/decisions and can also be set via
                     CT_DECISIONS_DIR (CT-GOV-2 governance decoupling)
  --selftest         negative fixtures for the four red paths
  --json             machine-readable report

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import module_check as mc  # noqa: E402
import p85_inventory as inv  # noqa: E402

DEFAULT_BASELINE = os.path.join(HERE, "gates", "type-cap-baseline.tsv")
CAP = 12
BASELINE_RE = re.compile(r"^#\s*baseline:\s*([0-9a-f]{7,40})\s*$", re.M)


def _read(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def _write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def module_of(file_rel, modmap):
    """The module a unit file belongs to, longest directory prefix first."""
    for d in sorted(modmap, key=len, reverse=True):
        if file_rel == d or file_rel.startswith(d + os.sep):
            return modmap[d]
    return None


def method_counts(root):
    """owner -> method count, from p85_inventory's `kind == method` rows."""
    counts = Counter()
    owners = {}
    for unit in inv.scan(root):
        for fn in unit["functions"]:
            if fn["kind"] != "method" or not fn.get("owner"):
                continue
            owner = fn["owner"]
            counts[owner] += 1
            owners.setdefault(owner, set()).add(unit["path"])
    return counts, owners


def facts(root):
    """(module, type) -> {kind, fields, methods, file}; loud on ambiguity."""
    kinds = {(r["module"], r["type"]): r["kind"]
             for r in mc.load_types_tsv(root)}
    modmap = {d: cfg.get("module", d)
              for d, cfg in mc.discover_modules(root).items()}
    counts, _owners = method_counts(root)
    out = {}
    by_name = {}
    for t in mc.collect_types(root, mc.load_type_kinds(root)):
        mod = module_of(t["file"], modmap)
        key = (mod, t["type"])
        if key in out:
            raise SystemExit(
                "type_cap_report: duplicate (module,type) %s/%s in %s and %s"
                % (key[0], key[1], out[key]["file"], t["file"]))
        by_name.setdefault(t["type"], []).append(key)
        out[key] = {
            "file": t["file"],
            "kind": kinds.get(key),
            "fields": t["fields"],
            "methods": counts.get(t["type"], 0),
        }
    dup = {name: keys for name, keys in by_name.items() if len(keys) > 1}
    if dup:
        raise SystemExit(
            "type_cap_report: type name(s) declared in more than one module: %s; "
            "the p85 method owner caliber needs a unique name"
            % ", ".join("%s (%s)" % (n, "+".join(k[0] for k in keys))
                        for n, keys in sorted(dup.items())))
    return out


def debt_rows(all_facts):
    """Every row the baseline has to pin (over-cap behaviour or row+methods)."""
    rows = []
    for key, f in all_facts.items():
        fields = f["fields"] or 0
        if f["kind"] == "row":
            if f["methods"] > 0:
                rows.append((key, f, fields))
        elif fields > CAP or f["methods"] > CAP:
            rows.append((key, f, fields))
    return rows


def load_baseline(path):
    rows = {}
    sha = None
    if not os.path.exists(path):
        return rows, sha
    text = _read(path)
    m = BASELINE_RE.search(text)
    if m:
        sha = m.group(1)
    for lineno, line in enumerate(text.splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) != 5 or not parts[3].isdigit() or not parts[4].isdigit():
            raise SystemExit(
                "type_cap_report: %s:%d: expected module<TAB>type<TAB>kind"
                "<TAB>fields<TAB>methods" % (path, lineno))
        module, name, kind, fields, methods = parts
        rows[(module, name)] = {
            "kind": kind, "fields": int(fields), "methods": int(methods),
        }
    return rows, sha


def check(root, baseline_path):
    all_facts = facts(root)
    baseline, sha = load_baseline(baseline_path)
    violations = []
    removed = []
    for key, cur in sorted(all_facts.items()):
        module, name = key
        fields = cur["fields"] or 0
        pin = baseline.get(key)
        if pin is None:
            if cur["kind"] == "row":
                if cur["methods"] > 0:
                    violations.append(
                        "%s/%s: new row type carries %d method(s); a row is "
                        "data, not behaviour (REF-3b §6)"
                        % (module, name, cur["methods"]))
            else:
                if fields > CAP:
                    violations.append(
                        "%s/%s: new type has %d fields > %d"
                        % (module, name, fields, CAP))
                if cur["methods"] > CAP:
                    violations.append(
                        "%s/%s: new type has %d methods > %d; split it or use "
                        "a companion/namespace (D-067 B1-6)"
                        % (module, name, cur["methods"], CAP))
            continue
        if pin["kind"] != cur["kind"]:
            violations.append(
                "%s/%s: kind changed from %s to %s; a pinned type must not "
                "escape the cap by re-classification (D-048 §5/D-050)"
                % (module, name, pin["kind"], cur["kind"]))
            continue
        if cur["kind"] != "row" and fields > pin["fields"]:
            violations.append(
                "%s/%s: fields %d > pinned %d (only-down)"
                % (module, name, fields, pin["fields"]))
        if cur["methods"] > pin["methods"]:
            violations.append(
                "%s/%s: methods %d > pinned %d (only-down)"
                % (module, name, cur["methods"], pin["methods"]))
    for key in sorted(set(baseline) - set(all_facts)):
        removed.append("%s/%s" % key)
    if violations:
        for line in violations:
            print("type_cap_report: FAIL: %s" % line, file=sys.stderr)
        print("type_cap_report: FAIL (%d violation(s), %d pinned type(s))"
              % (len(violations), len(baseline)), file=sys.stderr)
        return 1
    over = [r for r in debt_rows(all_facts) if r[1]["kind"] != "row"]
    rowm = [r for r in debt_rows(all_facts) if r[1]["kind"] == "row"]
    print("type_cap_report: OK (%d pinned type(s), %d over-cap behaviour "
          "type(s), %d row-with-methods type(s), %d removed)"
          % (len(baseline), len(over), len(rowm), len(removed)))
    if removed:
        print("type_cap_report: shrunk: %s" % ", ".join(removed))
    return 0


def write_baseline(root, path):
    all_facts = facts(root)
    rows = debt_rows(all_facts)
    old, _ = load_baseline(path)
    first_pin = not old
    for key, f, fields in sorted(rows):
        prev = old.get(key)
        if prev is None:
            if not first_pin:
                print("type_cap_report: refusing to pin new debt %s/%s "
                      "(kind %s, fields %d, methods %d); split it instead"
                      % (key[0], key[1], f["kind"], fields, f["methods"]),
                      file=sys.stderr)
                return 1
            continue
        if f["kind"] != prev["kind"]:
            print("type_cap_report: refusing to change pinned kind %s/%s "
                  "from %s to %s" % (key[0], key[1], prev["kind"], f["kind"]),
                  file=sys.stderr)
            return 1
        if fields > prev["fields"] and f["kind"] != "row":
            print("type_cap_report: refusing to raise %s/%s fields from %d "
                  "to %d" % (key[0], key[1], prev["fields"], fields),
                  file=sys.stderr)
            return 1
        if f["methods"] > prev["methods"]:
            print("type_cap_report: refusing to raise %s/%s methods from %d "
                  "to %d" % (key[0], key[1], prev["methods"], f["methods"]),
                  file=sys.stderr)
            return 1
    head = ("# REF-3c type cap baseline (D-067 B1-2): one honest real count,\n"
            "# only-down. fields = module_check.collect_types; methods = "
            "p85_inventory kind=method.\n"
            "# module<TAB>type<TAB>kind<TAB>fields<TAB>methods\n"
            "# Regenerate: python3 tools/type_cap_report.py --write-baseline\n")
    try:
        sha = subprocess.run(
            ["git", "-C", root, "rev-parse", "--short", "HEAD"],
            capture_output=True, text=True)
        if sha.returncode == 0:
            head += "# baseline: %s\n" % sha.stdout.strip()
    except OSError:
        pass
    with open(path, "w", encoding="utf-8") as f:
        f.write(head)
        for key, fact, fields in sorted(rows):
            f.write("%s\t%s\t%s\t%d\t%d\n"
                    % (key[0], key[1], fact["kind"], fields, fact["methods"]))
    print("type_cap_report: wrote %s (%d pinned type(s))"
          % (path, len(rows)))
    return 0


def type_lines(root, names, baseline_path):
    """One headline line per requested type (D-067 B1-4 shape)."""
    all_facts = facts(root)
    baseline, _ = load_baseline(baseline_path)
    lines = []
    by_name = {}
    for key, f in all_facts.items():
        by_name.setdefault(key[1], []).append((key, f))
    for name in names:
        matches = by_name.get(name, [])
        if not matches:
            lines.append("%s: not declared in the tree" % name)
            continue
        for key, f in sorted(matches):
            pin = baseline.get(key)
            fields = f["fields"] if f["fields"] is not None else "-"
            if pin is None:
                lines.append("%s fields=%s methods=%d baseline=- delta=new"
                             % (name, fields, f["methods"]))
            else:
                lines.append("%s fields=%s methods=%d baseline=%s delta=%+d"
                             % (name, fields, f["methods"], pin["methods"],
                                f["methods"] - pin["methods"]))
    return lines


def report(root, baseline_path):
    all_facts = facts(root)
    baseline, sha = load_baseline(baseline_path)
    print("type_cap_report: root=%s baseline=%s pinned=%d"
          % (root, sha or "-", len(baseline)))
    rows = debt_rows(all_facts)
    for key, f, fields in sorted(rows, key=lambda r: (-r[1]["methods"], r[0])):
        pin = baseline.get(key)
        pinned = ("%d/%d" % (pin["fields"], pin["methods"])) if pin else "new"
        print("%-12s %-28s %-8s fields=%2d methods=%2d pinned=%s"
              % (key[0], key[1], f["kind"], fields, f["methods"], pinned))
    return 0


def selftest():
    work = tempfile.mkdtemp(prefix="typecap.")
    try:
        ct = os.path.join(work, "selfhost", "ct-ast")
        demo = os.path.join(ct, "demo")
        os.makedirs(demo)
        types = os.path.join(work, "selfhost", "types.tsv")
        base = os.path.join(work, "type-cap-baseline.tsv")
        with open(os.path.join(ct, "main.ct"), "w", encoding="utf-8") as f:
            f.write("int main(void)\n{\n    return 0;\n}\n")
        with open(os.path.join(demo, "module.toml"), "w", encoding="utf-8") as f:
            f.write('module = "demo"\n'
                    'types = ["Pinned", "Rowy", "Fresh", "Row2"]\n')

        def types_tsv(kind_pinned="host"):
            with open(types, "w", encoding="utf-8") as f:
                f.write("demo\tPinned\t%s\ndemo\tRowy\trow\ndemo\tFresh\thost\n"
                        "demo\tRow2\trow\n" % kind_pinned)

        def unit(name, text):
            with open(os.path.join(demo, name), "w", encoding="utf-8") as f:
                f.write(text)

        def methods(n):
            return "".join(
                "    pub static int m%d(void) { return %d; }\n" % (i, i)
                for i in range(1, n + 1))

        def write_tree(fresh_n=2, pinned_n=2, rowy_n=1, row2=False):
            types_tsv()
            unit("Pinned.h.ct",
                 "namespace demo;\n\npub struct Pinned {\n    int a;\n"
                 "    int b;\n}\n\nimpl Pinned {\n%s}\n" % methods(pinned_n))
            unit("Rowy.h.ct",
                 "namespace demo;\n\npub struct Rowy {\n    int n;\n}\n\n"
                 "impl Rowy {\n%s}\n" % methods(rowy_n))
            unit("Fresh.h.ct",
                 "namespace demo;\n\npub struct Fresh {\n    int v;\n}\n\n"
                 "impl Fresh {\n%s}\n" % methods(fresh_n))
            if row2:
                unit("Row2.h.ct",
                     "namespace demo;\n\npub struct Row2 {\n    int n;\n}\n\n"
                     "impl Row2 {\n%s}\n" % methods(1))

        def write_base(text):
            with open(base, "w", encoding="utf-8") as f:
                f.write("# baseline: 0000000\n" + text)

        def run(*extra):
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), "--root", work,
                 "--baseline", base] + list(extra),
                capture_output=True, text=True)

        def expect(name, proc, want_rc, needle=None):
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or (needle and needle not in text):
                print("type_cap_report selftest: FAIL: %s (rc=%d, want %d, "
                      "needle %r)\n%s"
                      % (name, proc.returncode, want_rc, needle, text))
                return 1
            return 0

        bad = 0
        # positive: pinned 2/2 and 1 row method, new Fresh at 12 stays green
        write_base("demo\tPinned\thost\t2\t2\ndemo\tRowy\trow\t1\t1\n")
        write_tree(fresh_n=12, pinned_n=2, rowy_n=1)
        bad += expect("pinned at baseline + new type at 12", run("--check"), 0)
        # 1. new behaviour type over the cap
        write_tree(fresh_n=13)
        bad += expect("new type 13 methods", run("--check"), 1,
                      "new type has 13 methods > 12")
        # 2. pinned type grows
        write_tree(pinned_n=3)
        bad += expect("pinned type grows", run("--check"), 1,
                      "methods 3 > pinned 2")
        # 3. new row type carries methods
        write_tree(row2=True)
        bad += expect("new row carries methods", run("--check"), 1,
                      "new row type carries 1 method")
        # 4. pinned row grows methods
        write_tree(rowy_n=2)
        bad += expect("pinned row grows", run("--check"), 1,
                      "methods 2 > pinned 1")
        # 5. pinned kind re-classified as row
        write_tree()
        types_tsv(kind_pinned="row")
        bad += expect("pinned kind changed", run("--check"), 1,
                      "kind changed from host to row")
        # 6. --write-baseline refuses new debt
        write_tree(fresh_n=13)
        bad += expect("write-baseline refuses new debt",
                      run("--write-baseline"), 1, "refusing to pin new debt")
        # SH-215: --amend transforms a pre-state (A1/A2/A3)
        decdir = os.path.join(work, "docs", "decisions")
        os.makedirs(decdir)
        with open(os.path.join(decdir, "D-901.md"), "w", encoding="utf-8") as f:
            f.write("- module: demo\n- type: Pinned\n- kind_before: host\n"
                    "- kind_after: row\n- signer: selftest\n")
        with open(os.path.join(decdir, "D-902.md"), "w", encoding="utf-8") as f:
            f.write("- module: demo\n- type: Pinned\n- kind_before: session\n"
                    "- kind_after: row\n- signer: selftest\n")
        write_tree()
        write_base("demo\tPinned\thost\t2\t2\ndemo\tRowy\trow\t1\t1\n")
        bad += expect("amend transforms the pre-state",
                      run("--amend", "--decision", "D-901"), 0, "amended")
        with open(types, encoding="utf-8") as f:
            ttext = f.read()
        with open(base, encoding="utf-8") as f:
            btext = f.read()
        if "demo\tPinned\trow" not in ttext or "\tPinned\trow\t" not in btext:
            print("type_cap_report selftest: FAIL: amend did not write both kind cells")
            bad += 1
        bad += expect("second amend refuses",
                      run("--amend", "--decision", "D-901"), 2,
                      "already reads row")
        write_tree()
        write_base("demo\tPinned\thost\t2\t2\ndemo\tRowy\trow\t1\t1\n")
        bad += expect("amend refuses a mismatched decision",
                      run("--amend", "--decision", "D-902"), 2,
                      "decision says session -> row")
        if bad:
            return 1
        print("type_cap_report selftest: ok (9 negative/positive cases)")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


DECISION_RE = None


def load_decision(root, ident, decisions_dir=None):
    """Parse a signed kind-amend decision (D-100 shape).

    Required front-matter keys: module, type, kind_before, kind_after, signer.
    Returns (fields, path) or (None, reason).
    The decisions directory is <root>/docs/decisions unless overridden (flag
    --decisions-dir or CT_DECISIONS_DIR) so governance material can live
    outside the language repo (CT-GOV-2).
    """
    import re
    if not decisions_dir:
        decisions_dir = os.path.join(root, "docs", "decisions")
    path = os.path.join(decisions_dir, "%s.md" % ident)
    if not os.path.isfile(path):
        return None, "decision %s not found at %s" % (ident, path)
    text = _read(path)
    out = {}
    for key in ("module", "type", "kind_before", "kind_after", "signer"):
        m = re.search(r"^-\s*%s:\s*(.+?)\s*$" % key, text, re.M)
        if not m:
            return None, "decision %s has no `%s:` line" % (ident, key)
        val = m.group(1).strip()
        if key == "signer":
            # the signer may wrap onto a continuation line; keep the first line
            if not val or val.startswith("待") or val.startswith("<"):
                return None, "decision %s has an empty or placeholder signer" % ident
        if not val:
            return None, "decision %s has an empty `%s:`" % (ident, key)
        out[key] = val
    return out, path


def amend(root, ident, baseline_path, decisions_dir=None):
    """The only sanctioned path for a pinned kind change (D-100 / SH-180).

    Refuses unless: a --decision id resolves to docs/decisions/<id>.md, that
    file names module/type/kind_before/kind_after with a non-empty signer, and
    the (module, type) pair plus the kind pair match the working tree exactly.
    Changes the kind cell in BOTH the baseline and selfhost/types.tsv; never
    touches fields or methods (those keep their only-down path).
    """
    if not ident or not ident.startswith("D-"):
        print("type_cap_report: --amend needs --decision <D-n>", file=sys.stderr)
        return 2
    dec, info = load_decision(root, ident, decisions_dir)
    if dec is None:
        print("type_cap_report: %s" % info, file=sys.stderr)
        return 2
    baseline, _ = load_baseline(baseline_path)
    all_facts = facts(root)
    key = (dec["module"], dec["type"])
    cur = all_facts.get(key)
    if cur is None:
        print("type_cap_report: decision names %s/%s, which the inventory "
              "does not have" % key, file=sys.stderr)
        return 2
    pin = baseline.get(key)
    if pin is None:
        print("type_cap_report: %s/%s is not pinned; add it with "
              "--write-baseline instead" % key, file=sys.stderr)
        return 2
    # SH-215: an amend is an atomic transition. The pre-state is baseline and
    # inventory BOTH at kind_before; the post-state is both at kind_after. The
    # first version compared the inventory with kind_after, so it refused the
    # very pre-state it was written to transform.
    if pin["kind"] == dec["kind_after"] and cur["kind"] == dec["kind_after"]:
        print("type_cap_report: %s/%s already reads %s; nothing to amend"
              % (key[0], key[1], dec["kind_after"]), file=sys.stderr)
        return 2
    if pin["kind"] != dec["kind_before"] or cur["kind"] != dec["kind_before"]:
        print("type_cap_report: decision says %s -> %s but the tree says "
              "baseline %s / inventory %s (both must be %s before the amend)"
              % (dec["kind_before"], dec["kind_after"], pin["kind"], cur["kind"],
                 dec["kind_before"]), file=sys.stderr)
        return 2
    # rewrite the kind cell in both files
    targets = [
        (baseline_path, lambda parts: len(parts) == 5 and parts[0] == key[0] and parts[1] == key[1],
         lambda parts: parts.__setitem__(2, dec["kind_after"])),
    ]
    changed = 0
    for path, match, apply_fn in targets:
        lines = _read(path).splitlines(True)
        for i, line in enumerate(lines):
            if line.startswith("#") or not line.strip():
                continue
            parts = line.rstrip("\n").split("\t")
            if match(parts):
                before = parts[2]
                apply_fn(parts)
                lines[i] = "\t".join(parts) + "\n"
                changed += 1
                print("amended %s: %s/%s kind %s -> %s (%s)"
                      % (os.path.basename(path), key[0], key[1], before,
                         dec["kind_after"], ident))
        if changed:
            _write(path, "".join(lines))
    # selfhost/types.tsv carries the same label
    tsv = os.path.join(root, "selfhost", "types.tsv")
    if os.path.isfile(tsv):
        lines = _read(tsv).splitlines(True)
        for i, line in enumerate(lines):
            if line.startswith("#") or not line.strip():
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 3 and parts[0] == key[0] and parts[1] == key[1]:
                if parts[2] != dec["kind_after"]:
                    print("amended types.tsv: %s/%s kind %s -> %s (%s)"
                          % (key[0], key[1], parts[2], dec["kind_after"], ident))
                    parts[2] = dec["kind_after"]
                    lines[i] = "\t".join(parts) + "\n"
                break
        _write(tsv, "".join(lines))
    if not changed:
        print("type_cap_report: nothing amended for %s/%s" % key, file=sys.stderr)
        return 2
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=ROOT)
    ap.add_argument("--baseline", default=DEFAULT_BASELINE)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--type", action="append", default=[], dest="types")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--amend", action="store_true")
    ap.add_argument("--decision", default="")
    ap.add_argument("--decisions-dir", default="")
    a = ap.parse_args(argv)
    if a.amend:
        decisions_dir = (a.decisions_dir or os.environ.get("CT_DECISIONS_DIR")
                         or os.path.join(a.root, "docs", "decisions"))
        return amend(a.root, a.decision, a.baseline, decisions_dir)
    if a.selftest:
        return selftest()
    if not os.path.isdir(os.path.join(a.root, "selfhost", "ct-ast")):
        print("type_cap_report: no selfhost/ct-ast under %s" % a.root,
              file=sys.stderr)
        return 2
    if a.write_baseline:
        return write_baseline(a.root, a.baseline)
    if a.types:
        all_facts = facts(a.root)
        baseline, _ = load_baseline(a.baseline)
        lines = type_lines(a.root, a.types, a.baseline)
        for line in lines:
            print(line)
        by_name = {k[1] for k in all_facts}
        return 0 if all(n in by_name for n in a.types) else 1
    if a.json:
        all_facts = facts(a.root)
        baseline, sha = load_baseline(a.baseline)
        out = {
            "root": a.root,
            "baseline": sha,
            "types": [
                {"module": k[0], "type": k[1], "kind": f["kind"],
                 "fields": f["fields"], "methods": f["methods"],
                 "pinned": baseline.get(k)}
                for k, f in sorted(all_facts.items())
            ],
        }
        print(json.dumps(out, indent=2, sort_keys=True))
        return 0
    if a.check:
        return check(a.root, a.baseline)
    return report(a.root, a.baseline)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
