#!/usr/bin/env python3
"""SH-227: Ct-source `char *` spelling ratchet (Mode 3).

USER 2026-12-22 (D-66): the Ct source face keeps no `char *` spelling --
signatures, fields and locals use `Str` first, `CharStr` next, `String` for
owned storage; C API call sites pass `CharStr` directly. LANG-75 splits the
core string mapping into two legal binding declarations in
`lib/core/CharStr.m.ct`: `map trait CharStr for type const char *` (read-only)
and `map trait MutableCharStr for type char *` (the three `mut` writers).

Removing the ~6,800 sites is migration work (SH-195 D domains + the spelling
pass); this gate only stops the number from going UP while that work happens.

Mode 3 counting (D-095 / SH-208): comments and string/char literals are
stripped first, then `\\bchar\\s*\\*` is counted in `selfhost/ct-ast/**/*.ct`
and `lib/core/**/*.ct`. `lib/core/CharStr.m.ct` is the whitelist unit (the two map
declarations themselves) and is reported but not ratcheted.

Usage:
  charstr_ratchet_check.py <repo-root>                  ratchet check against the pin
  charstr_ratchet_check.py <repo-root> --report         print the per-file table
  charstr_ratchet_check.py <repo-root> --write-baseline rewrite the pin (shrink only)
  charstr_ratchet_check.py <root> --selftest            the negative fixtures

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from dogfood_metrics import strip_comments_and_literals  # noqa: E402

ROOTS = ["selfhost/ct-ast", "lib/core"]
WHITELIST = "lib/core/CharStr.m.ct"
BASELINE = os.path.join("tools", "gates", "charstr-ratchet-baseline.tsv")
RX = re.compile(r"\bchar\s*\*")


def count_text(text):
    return len(RX.findall(strip_comments_and_literals(text)))


def scan(root):
    """rel-path -> count, for every `.ct` under the two source roots."""
    rows = {}
    for base_rel in ROOTS:
        base = os.path.join(root, base_rel)
        if not os.path.isdir(base):
            continue
        for dirpath, _dirs, files in os.walk(base):
            for fname in sorted(files):
                if not fname.endswith(".ct"):
                    continue
                path = os.path.join(dirpath, fname)
                rel = os.path.relpath(path, root).replace(os.sep, "/")
                with open(path, encoding="utf-8", errors="replace") as fh:
                    rows[rel] = count_text(fh.read())
    return rows


def load_baseline(root):
    path = os.path.join(root, BASELINE)
    rows = {}
    if not os.path.isfile(path):
        return rows
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) >= 2 and parts[1].strip().isdigit():
                rows[parts[0]] = int(parts[1])
    return rows


def write_baseline(root, rows):
    path = os.path.join(root, BASELINE)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    lines = [
        "# SH-227 char * spelling ratchet (Mode 3: comments + literals stripped).",
        "# One row per .ct unit under selfhost/ct-ast and lib/core, except the",
        "# whitelist unit " + WHITELIST + " (the two LANG-75 binding declarations:",
        "# `map trait CharStr for type const char *` and `map trait MutableCharStr for type char *`).",
        "# path<TAB>count",
        "# Only shrinks: a unit above its pin, or a new unit carrying char *, is refused.",
        "# Regenerate: python3 tools/gates/charstr_ratchet_check.py <root> --write-baseline",
    ]
    for rel in sorted(rows):
        lines.append(rel + "\t" + str(rows[rel]))
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    return path


def totals(rows):
    return sum(rows.values())


def check(root, report=False, quiet=False):
    rows = scan(root)
    pin = load_baseline(root)
    errs = []
    for rel in sorted(rows):
        if rel == WHITELIST:
            continue
        cur = rows[rel]
        want = pin.get(rel)
        if want is None:
            if cur > 0:
                errs.append("%s: new unit carries char * ×%d; baseline has no row "
                            "(do not add one to land new debt)" % (rel, cur))
            continue
        if cur > want:
            errs.append("%s: char * %d > pinned %d (only-down)" % (rel, cur, want))
    for rel in sorted(set(pin) - set(rows)):
        errs.append("%s: pinned but no longer in the tree; drop the row with "
                    "--write-baseline" % rel)
    if report:
        for rel in sorted(rows):
            print("%s\t%d%s" % (rel, rows[rel], "\t# whitelist" if rel == WHITELIST else ""))
        print("# total\t%d (whitelist %d)" % (totals(rows), rows.get(WHITELIST, 0)))
    if errs:
        for e in errs[:20]:
            print("charstr-ratchet: %s" % e, file=sys.stderr)
        if len(errs) > 20:
            print("charstr-ratchet: ... %d more" % (len(errs) - 20), file=sys.stderr)
        return 1
    if not quiet:
        print("charstr-ratchet: OK (%d units, Mode 3; char *=%d, whitelist %s=%d)"
              % (len(rows), totals(rows), WHITELIST, rows.get(WHITELIST, 0)))
    return 0


def write(root):
    """Re-pin the tree, refusing any unit that would go UP."""
    rows = scan(root)
    pin = load_baseline(root)
    raised = []
    for rel, cur in rows.items():
        if rel == WHITELIST:
            continue
        want = pin.get(rel)
        if want is None:
            continue
        if cur > want:
            raised.append("%s: char * %d > pinned %d" % (rel, cur, want))
    if raised:
        for r in raised[:10]:
            print("charstr-ratchet: refusing to raise %s" % r, file=sys.stderr)
        return 1
    rows = {rel: n for rel, n in rows.items() if rel != WHITELIST}
    path = write_baseline(root, rows)
    print("charstr-ratchet: wrote %s (%d units)" % (path, len(rows)))
    return 0


def selftest():
    work = tempfile.mkdtemp(prefix="charstrratchet.")
    try:
        ct = os.path.join(work, "selfhost", "ct-ast")
        demo = os.path.join(ct, "demo")
        os.makedirs(demo)
        os.makedirs(os.path.join(work, "lib", "core"))
        with open(os.path.join(ct, "main.ct"), "w", encoding="utf-8") as f:
            f.write("int main(void)\n{\n    return 0;\n}\n")
        whitelist = os.path.join(work, "lib", "core", "CharStr.m.ct")
        with open(whitelist, "w", encoding="utf-8") as f:
            f.write("/* the two binding declarations */\n"
                    "map trait CharStr for type const char * {\n    int len();\n}\n"
                    "map trait MutableCharStr for type char * {\n    int fill(int c, int n, int cap) mut;\n}\n")
        unit = os.path.join(demo, "Demo.h.ct")

        def write_unit(body):
            with open(unit, "w", encoding="utf-8") as f:
                f.write(body)

        def run(*extra):
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), work] + list(extra),
                capture_output=True, text=True)

        bad = 0

        def expect(name, proc, want_rc, needle=None):
            nonlocal bad
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or (needle and needle not in text):
                print("charstr_ratchet selftest: FAIL: %s (rc=%d, want %d)\n%s"
                      % (name, proc.returncode, want_rc, text))
                bad += 1

        # Mode 3: comments and literals never count; `char*` and `char *` do.
        write_unit('// char *a;\n/* char *b; */\n'
                   'const char *s = "char *c";\n'
                   'int real(char *p) { return 0; }\n'
                   'int tight(char*q) { return 0; }\n')
        n = count_text(open(unit, encoding="utf-8").read())
        if n != 3:
            print("charstr_ratchet selftest: FAIL: Mode 3 miscount %d (want 3)" % n)
            bad += 1

        expect("baseline write", run("--write-baseline"), 0, "wrote")
        expect("green at baseline", run(), 0, "OK")
        expect("report names the whitelist", run("--report"), 0, "whitelist")

        # only-down: a pinned unit above its pin is red.
        write_unit('int real(char *a, char *b, char *c, char *d) { return 0; }\n')
        expect("raise refused", run(), 1, "only-down")
        expect("write refuses to raise", run("--write-baseline"), 1, "refusing")

        # a brand-new unit carrying char * is new debt, not a baseline row.
        write_unit('int real(char *p) { return 0; }\n')
        expect("back to baseline", run(), 0, "OK")
        os.makedirs(os.path.join(ct, "new"), exist_ok=True)
        newunit = os.path.join(ct, "new", "New.h.ct")
        with open(newunit, "w", encoding="utf-8") as f:
            f.write("int fresh(char *p) { return 0; }\n")
        expect("new unit with char * is red", run(), 1, "baseline has no row")
        os.remove(newunit)
        expect("green after removing the new unit", run(), 0, "OK")

        # the whitelist unit (the map declaration) is exempt from the ratchet.
        with open(whitelist, "a", encoding="utf-8") as f:
            f.write("int extra(char *p);\n")
        expect("whitelist unit is exempt", run(), 0, "OK")

        if bad:
            print("charstr_ratchet_check selftest: FAIL (%d)" % bad, file=sys.stderr)
            return 1
        print("charstr_ratchet_check selftest: OK")
        return 0
    finally:
        import shutil
        shutil.rmtree(work, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root", nargs="?")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.root:
        print(__doc__.split("Usage:")[0].strip(), file=sys.stderr)
        return 2
    root = os.path.abspath(args.root)
    if args.write_baseline:
        return write(root)
    return check(root, report=args.report, quiet=args.quiet)


if __name__ == "__main__":
    sys.exit(main())
