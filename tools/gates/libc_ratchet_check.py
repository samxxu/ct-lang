#!/usr/bin/env python3
"""SH-194: method-body libc direct-call ratchet (Mode 3).

Ct method bodies still call libc directly (`strcmp`, `strlen`, `snprintf`,
`malloc`, `free`, ...). Removing them all is D2/D3 work; this gate only stops
the number from going UP while that work happens.

Mode 3 counting (D-095 / SH-208): comments and string/char literals are
stripped first, then `\\b<sym>\\s*\\(` is counted. The verbatim `grep -F` caliber
had 206 false positives (90 `*_free(` method names counted as `free(`, 16
`vsnprintf(` counted as `snprintf`, 68 comment/string hits), so it is not used
as the pin.

Exemptions:
  * every `.m.ct` unit (the FFI/C shim layer -- that is where direct libc calls
    are the point);
  * nothing else: a `ct-free: ffi` tag does not exempt a function here, because
    the ratchet counts source text, not call sites.

Usage:
  libc_ratchet_check.py <repo-root>                  ratchet check against the pin
  libc_ratchet_check.py <repo-root> --report         print the per-file table
  libc_ratchet_check.py <repo-root> --write-baseline rewrite the pin (shrink only)
  libc_ratchet_check.py <repo-root> --selftest       the negative fixtures

Exit: 0 pass, 1 violation, 2 usage / environment error.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from dogfood_metrics import strip_comments_and_literals  # noqa: E402

CT = os.path.join("selfhost", "ct-ast")
BASELINE = os.path.join("tools", "gates", "libc-ratchet-baseline.tsv")

# The pinned symbol set. `void *` is a type spelling, not a call, so it uses its
# own pattern; `free(` is pinned with the paren because the bare word collides
# with `_ct_free`-style names (the 90 false positives of the old caliber).
CALLS = ["strcmp", "strlen", "memcpy", "memcmp", "snprintf", "malloc", "realloc"]
SPECIAL = [("free", r"\bfree\s*\("), ("void *", r"\bvoid\s*\*")]
SYMS = CALLS + [s for s, _ in SPECIAL]


def patterns():
    out = [(s, re.compile(r"\b%s\s*\(" % re.escape(s))) for s in CALLS]
    out += [(name, re.compile(rx)) for name, rx in SPECIAL]
    return out


def count_text(text):
    body = strip_comments_and_literals(text)
    return {name: len(rx.findall(body)) for name, rx in patterns()}


def scan(root):
    """rel-path -> {sym: count}; `.m.ct` units are exempt."""
    rows = {}
    base = os.path.join(root, CT)
    for dirpath, _dirs, files in os.walk(base):
        for fname in sorted(files):
            if not fname.endswith(".ct") or fname.endswith(".m.ct"):
                continue
            path = os.path.join(dirpath, fname)
            rel = os.path.relpath(path, root).replace(os.sep, "/")
            with open(path, encoding="utf-8") as fh:
                rows[rel] = count_text(fh.read())
    return rows


def totals(rows):
    out = {s: 0 for s in SYMS}
    for row in rows.values():
        for s in SYMS:
            out[s] += row[s]
    return out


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
            if len(parts) < 2:
                continue
            rel, rest = parts[0], parts[1:]
            rows[rel] = {s: int(v) for s, v in zip(SYMS, rest) if v.strip().isdigit()}
    return rows


def write_baseline(root, rows, blocked=None):
    path = os.path.join(root, BASELINE)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    blocked = blocked or set()
    lines = [
        "# SH-194 libc direct-call ratchet (Mode 3: comments + literals stripped).",
        "# One row per selfhost/ct-ast/**.ct unit (`.m.ct` exempt):",
        "# path<TAB>" + "<TAB>".join(SYMS),
        "# Only shrinks: raising any cell is refused.",
        "# Regenerate: python3 tools/gates/libc_ratchet_check.py <root> --write-baseline",
    ]
    for rel in sorted(rows):
        vals = [rows[rel].get(s, 0) for s in SYMS]
        lines.append(rel + "\t" + "\t".join(str(v) for v in vals))
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    return path


def check(root, report=False, quiet=False):
    rows = scan(root)
    pin = load_baseline(root)
    errs = []
    for rel in sorted(rows):
        cur = rows[rel]
        want = pin.get(rel)
        if want is None:
            # a new unit is allowed to carry no libc calls; anything above zero
            # is new debt and must be split or pinned by an explicit decision.
            over = {s: cur[s] for s in SYMS if cur[s] > 0}
            if over:
                errs.append("%s: new unit carries libc calls %s; baseline has no "
                            "row (do not add one to land new debt)"
                            % (rel, ", ".join("%s=%d" % (s, n) for s, n in over.items())))
            continue
        for s in SYMS:
            if cur[s] > want.get(s, 0):
                errs.append("%s: %s %d > pinned %d (only-down)"
                            % (rel, s, cur[s], want.get(s, 0)))
    for rel in sorted(set(pin) - set(rows)):
        errs.append("%s: pinned but no longer in the tree; drop the row with "
                    "--write-baseline" % rel)
    if report:
        for rel in sorted(rows):
            print(rel + "\t" + "\t".join(str(rows[rel][s]) for s in SYMS))
        print("# total\t" + "\t".join(str(v) for v in totals(rows).values()))
    if errs:
        for e in errs[:20]:
            print("libc-ratchet: %s" % e, file=sys.stderr)
        if len(errs) > 20:
            print("libc-ratchet: ... %d more" % (len(errs) - 20), file=sys.stderr)
        return 1
    if not quiet:
        t = totals(rows)
        print("libc-ratchet: OK (%d units, Mode 3; %s)"
              % (len(rows), " ".join("%s=%d" % (s, t[s]) for s in SYMS)))
    return 0


def write(root):
    """Re-pin the tree, refusing any cell that would go UP.

    A unit with no row yet is pinned at its current count: that is the "pin the
    tree as it stands" case (one-time onboarding, or a unit split that moved
    code around). `check()` is the arm that blocks new debt, so `--write-baseline`
    staying usable for onboarding does not open a hole -- a *second* raise still
    has a row to compare against and is refused.
    """
    rows = scan(root)
    pin = load_baseline(root)
    raised = []
    for rel, cur in rows.items():
        want = pin.get(rel)
        if want is None:
            continue
        for s in SYMS:
            if cur[s] > want.get(s, 0):
                raised.append("%s: %s %d > pinned %d" % (rel, s, cur[s], want.get(s, 0)))
    if raised:
        for r in raised[:10]:
            print("libc-ratchet: refusing to raise %s" % r, file=sys.stderr)
        return 1
    path = write_baseline(root, rows)
    print("libc-ratchet: wrote %s (%d units)" % (path, len(rows)))
    return 0


def selftest():
    work = tempfile.mkdtemp(prefix="libcratchet.")
    try:
        ct = os.path.join(work, CT)
        demo = os.path.join(ct, "demo")
        os.makedirs(demo)
        with open(os.path.join(ct, "main.ct"), "w", encoding="utf-8") as f:
            f.write("int main(void)\n{\n    return 0;\n}\n")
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
                print("libc_ratchet selftest: FAIL: %s (rc=%d, want %d)\n%s"
                      % (name, proc.returncode, want_rc, text))
                bad += 1

        # Mode 3: comments and literals never count.
        write_unit('// strcmp(a,b)\n/* malloc(1); */\n'
                   'const char *s = "free(p) snprintf(x)";\n'
                   'int real(void) { return strcmp("a", "b"); }\n')
        rows = count_text(open(unit, encoding="utf-8").read())
        if rows["strcmp"] != 1 or rows["free"] != 0 or rows["snprintf"] != 0:
            print("libc_ratchet selftest: FAIL: Mode 3 miscount %s" % rows)
            bad += 1
        expect("baseline write", run("--write-baseline"), 0, "wrote")
        expect("green at baseline", run(), 0, "OK")
        write_unit('int real(void) { return strcmp("a", "b"); }\n'
                   'int real2(void) { return strcmp("c", "d"); }\n')
        expect("rising count red", run(), 1, "strcmp 2 > pinned 1")
        expect("write refuses to raise", run("--write-baseline"), 1,
               "refusing to raise")
        # `.m.ct` is exempt.
        with open(os.path.join(demo, "Shim.m.ct"), "w", encoding="utf-8") as f:
            f.write('int shim(void) { return strcmp("a", "b"); }\n')
        expect("`.m.ct` exempt", run(), 1, "strcmp 2 > pinned 1")
        # a shrinking tree re-pins cleanly (only-down), and is green after.
        write_unit('int real(void) { return strcmp("a", "b"); }\n')
        expect("write pins a smaller count", run("--write-baseline"), 0, "wrote")
        expect("green against the re-pin", run(), 0, "OK")
        if bad:
            return 1
        print("libc_ratchet selftest: ok (6 cases)")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("root", nargs="?", default=None)
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    root = a.root or ROOT
    if not os.path.isdir(os.path.join(root, CT)):
        print("libc_ratchet_check: no %s under %s" % (CT, root), file=sys.stderr)
        return 2
    if a.write_baseline:
        return write(root)
    return check(root, report=a.report, quiet=a.quiet)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
