#!/usr/bin/env python3
"""free_fn_check.py - SH-137 free-function threshold (REF-3 O0-b §6).

`selfhost/ct-ast` keeps a small, enumerated set of free functions.  A new one
must be either a method on its object or a tagged exception:

    /* ct-free: ffi -- only converts argv and calls Installer.get once */
    pub int ct_pkg_get(int argc, char **argv, ...);

Categories: pure | factory | ffi | entry | test.  The tag must sit on the
function's line or in the contiguous comment block directly above it, carry a
reason of at least 8 characters, and must not be used on an impl method.

The existing tree is pinned by `tools/gates/ct-free-baseline.tsv`
(`path<TAB>count`): a unit may keep its recorded number of *untagged* free
functions; one more is red.  A tagged exception is always accepted.  The
baseline may only shrink (`--write-baseline` refuses to raise a count).

Modes:
  (default)          ratchet check against the baseline
  --ratchet          same, but only for paths changed since the baseline sha
  --write-baseline   rewrite the baseline (shrink only)
  --selftest         the five negative fixtures from the design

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
import p85_inventory as inv  # noqa: E402

CATEGORIES = ("pure", "factory", "ffi", "entry", "test", "callback")
DEFAULT_BASELINE = os.path.join(HERE, "ct-free-baseline.tsv")
LABEL_RE = re.compile(r"ct-free:\s*([A-Za-z_]+)\s*(?:--\s*(.*))?")
BASELINE_RE = re.compile(r"^#\s*baseline:\s*([0-9a-f]{7,40})\s*$", re.M)


def read(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def labels_for(lines, header_idx):
    """Every `ct-free:` tag on the header line or the comment block above it."""
    found = []
    for m in LABEL_RE.finditer(lines[header_idx] if header_idx < len(lines) else ""):
        found.append((m.group(1), (m.group(2) or "").strip()))
    j = header_idx - 1
    while j >= 0:
        text = lines[j]
        if text.strip() == "":
            j -= 1
            continue
        if not text.lstrip().startswith(("/*", "*", "//")):
            break
        # Only a line whose comment content *starts* with `ct-free:` is a tag;
        # a section header that merely mentions `(ct-free: pure)` is prose.
        body = text.strip()
        body = re.sub(r"^/\*+!?\s*", "", body)
        body = re.sub(r"\s*\*/$", "", body)
        body = re.sub(r"^\*+\s*", "", body)
        if body.startswith("ct-free:"):
            for m in LABEL_RE.finditer(body):
                found.append((m.group(1), (m.group(2) or "").strip()))
        j -= 1
    return found


def label_error(label):
    cat, reason = label
    if cat not in CATEGORIES:
        return "ct-free category %r is not one of %s" % (cat, "|".join(CATEGORIES))
    if "TBD" in reason or "<" in reason or ">" in reason:
        return "ct-free reason is a placeholder"
    if len(reason) < 8:
        return "ct-free reason is missing or shorter than 8 characters"
    return None


def scan_tree(root):
    """(free function records, method label violations)."""
    free = []
    method_labels = []
    for unit in inv.scan(root):
        src = read(os.path.join(root, unit["path"]))
        lines = src.splitlines()
        for fn in unit["functions"]:
            idx = max(0, fn["hdr_line"] - 1)
            labels = labels_for(lines, idx)
            if fn["kind"] == "method":
                if labels:
                    method_labels.append((unit["path"], fn["line"], fn["name"]))
                continue
            free.append({"path": unit["path"], "line": fn["line"],
                         "name": fn["name"], "labels": labels})
    return free, method_labels


def load_baseline(path):
    counts = {}
    baseline_sha = None
    try:
        text = read(path)
    except OSError as exc:
        raise SystemExit("free_fn_check: cannot read baseline %s: %s" % (path, exc))
    m = BASELINE_RE.search(text)
    if m:
        baseline_sha = m.group(1)
    for lineno, line in enumerate(text.splitlines(), 1):
        text_line = line.strip()
        if not text_line or text_line.startswith("#"):
            continue
        parts = text_line.split("\t")
        if len(parts) != 2 or not parts[1].isdigit():
            raise SystemExit("free_fn_check: %s:%d: expected path<TAB>count" % (path, lineno))
        counts[parts[0]] = int(parts[1])
    return counts, baseline_sha


def changed_paths(root, sha):
    try:
        out = subprocess.run(
            ["git", "-C", root, "diff", "--name-only", "%s..HEAD" % sha],
            capture_output=True, text=True)
    except OSError:
        return None
    if out.returncode != 0:
        return None
    return set(out.stdout.split())


def check(root, baseline_path, ratchet):
    counts, sha = load_baseline(baseline_path)
    free, method_labels = scan_tree(root)
    violations = []
    for fn in inv.shim_function_defs(root):
        violations.append("%s:%d: shim function '%s' is outside the unit scan"
                          % (fn["path"], fn["line"], fn["name"]))
    for path, line, name in method_labels:
        violations.append("%s:%d: ct-free tag on method '%s'; methods need no exception"
                          % (path, line, name))
    only = None
    if ratchet:
        if not sha:
            raise SystemExit("free_fn_check: --ratchet needs a `# baseline: <sha>` header")
        only = changed_paths(root, sha)
        if only is None:
            raise SystemExit("free_fn_check: --ratchet cannot read git diff (exit 2)")
    per_unit = {}
    for fn in free:
        per_unit.setdefault(fn["path"], []).append(fn)
    for path in sorted(per_unit):
        if only is not None and path not in only:
            continue
        pin = counts.get(path, 0)
        untagged = []
        for fn in per_unit[path]:
            if not fn["labels"]:
                untagged.append(fn)
                continue
            if len(fn["labels"]) > 1:
                violations.append("%s:%d: '%s' has more than one ct-free tag"
                                  % (path, fn["line"], fn["name"]))
                continue
            err = label_error(fn["labels"][0])
            if err:
                violations.append("%s:%d: '%s': %s"
                                  % (path, fn["line"], fn["name"], err))
        if len(untagged) > pin:
            for fn in untagged[pin:]:
                violations.append(
                    "%s:%d: free function '%s'; add `ct-free: <category> -- <reason>` "
                    "or make it a method" % (path, fn["line"], fn["name"]))
        if len(untagged) < pin and only is None:
            pass  # a shrink is welcome; --write-baseline records it
    legacy = sum(1 for fn in free if not fn["labels"])
    if violations:
        for line in violations:
            print(line, file=sys.stderr)
        print("free_fn_check: FAIL (%d violation(s), %d legacy free function(s))"
              % (len(violations), legacy), file=sys.stderr)
        return 1
    print("free_fn_check: OK (%d unit(s), %d legacy free function(s), "
          "%d tagged exception(s))"
          % (len(per_unit), legacy, len(free) - legacy))
    return 0


def write_baseline(root, path):
    shims = inv.shim_function_defs(root)
    if shims:
        print("free_fn_check: refusing baseline: shim function %s:%d:%s"
              % (shims[0]["path"], shims[0]["line"], shims[0]["name"]),
              file=sys.stderr)
        return 1
    free, _ = scan_tree(root)
    old, _ = ({}, None)
    if os.path.exists(path):
        old, _ = load_baseline(path)
    counts = {}
    for fn in free:
        if fn["labels"]:
            continue
        counts[fn["path"]] = counts.get(fn["path"], 0) + 1
    for p, n in sorted(counts.items()):
        prev = old.get(p, 0)
        if n > prev:
            print("free_fn_check: refusing to raise %s from %d to %d; tag the new "
                  "function or make it a method" % (p, prev, n), file=sys.stderr)
            return 1
    head = ("# SH-137 free-function ratchet (REF-3 O0-b section 6).\n"
            "# One row per unit with untagged free functions: path<TAB>count.\n"
            "# Regenerate: python3 tools/gates/free_fn_check.py --write-baseline\n")
    try:
        sha = subprocess.run(["git", "-C", root, "rev-parse", "--short", "HEAD"],
                             capture_output=True, text=True)
        if sha.returncode == 0:
            head += "# baseline: %s\n" % sha.stdout.strip()
    except OSError:
        pass
    with open(path, "w", encoding="utf-8") as f:
        f.write(head)
        for p, n in sorted(counts.items()):
            f.write("%s\t%d\n" % (p, n))
    print("free_fn_check: wrote %s (%d unit(s), %d legacy function(s))"
          % (path, len(counts), sum(counts.values())))
    return 0


def selftest():
    work = tempfile.mkdtemp(prefix="freefn.")
    try:
        unitdir = os.path.join(work, "selfhost", "ct-ast", "demo")
        os.makedirs(unitdir)
        with open(os.path.join(work, "selfhost", "ct-ast", "main.ct"),
                  "w", encoding="utf-8") as f:
            f.write("/* ct-free: entry -- selftest process entry */\n"
                    "int main(void)\n{\n    return 0;\n}\n")

        def write_unit(name, text):
            with open(os.path.join(unitdir, name), "w", encoding="utf-8") as f:
                f.write(text)

        def run():
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), "--root", work,
                 "--baseline", os.path.join(work, "base.tsv")],
                capture_output=True, text=True)

        def run_write():
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), "--root", work,
                 "--baseline", os.path.join(work, "base.tsv"),
                 "--write-baseline"],
                capture_output=True, text=True)

        def base(count):
            with open(os.path.join(work, "base.tsv"), "w", encoding="utf-8") as f:
                f.write("# baseline: 0000000\n")
                if count is not None:
                    f.write("selfhost/ct-ast/demo/Demo.h.ct\t%d\n" % count)

        cases = []
        # 1. one new untagged free function
        write_unit("Demo.h.ct", "pub struct Demo {\n    int n;\n};\n\nint helper(int x)\n{\n    return x;\n}\n")
        base(0)
        cases.append(("untagged free function", run(), "ct-free"))
        # 2. invalid category
        write_unit("Demo.h.ct", "/* ct-free: helper -- this is not an allowed category */\nint helper(int x)\n{\n    return x;\n}\n")
        cases.append(("invalid category", run(), "category"))
        # 3. placeholder reason
        write_unit("Demo.h.ct", "/* ct-free: pure -- TBD */\nint helper(int x)\n{\n    return x;\n}\n")
        cases.append(("placeholder reason", run(), "placeholder"))
        # 4. count above the baseline
        write_unit("Demo.h.ct", "int a(int x)\n{\n    return x;\n}\nint b(int x)\n{\n    return x;\n}\n")
        base(1)
        cases.append(("baseline +1", run(), "add `ct-free"))
        # 5. tag on an impl method
        write_unit("Demo.h.ct",
                   "pub struct Demo {\n    int n;\n} use DemoOps;\n\n"
                   "impl DemoOps for Demo {\n"
                   "    /* ct-free: entry -- methods do not take the tag */\n"
                   "    int run(void)\n    {\n        return self->n;\n    }\n}\n")
        base(0)
        cases.append(("tag on a method", run(), "methods need no exception"))
        # positive: a well-tagged function and a pinned legacy function
        write_unit("Demo.h.ct",
                   "/* ct-free: pure -- returns its argument unchanged */\n"
                   "int helper(int x)\n{\n    return x;\n}\n\n"
                   "int legacy(int x)\n{\n    return x;\n}\n")
        base(1)
        cases.append(("tagged exception + pinned legacy", run(), None))
        # SH-159: an empty baseline and a renamed/new unit may not grow debt.
        write_unit("Demo.h.ct", "int legacy(int x)\n{\n    return x;\n}\n")
        base(None)
        cases.append(("write-baseline empty baseline", run_write(), "refusing to raise"))
        os.unlink(os.path.join(unitdir, "Demo.h.ct"))
        write_unit("Renamed.h.ct", "int legacy(int x)\n{\n    return x;\n}\n")
        base(1)
        cases.append(("write-baseline renamed unit", run_write(), "refusing to raise"))
        # a real shrink still writes
        os.unlink(os.path.join(unitdir, "Renamed.h.ct"))
        write_unit("Demo.h.ct", "int legacy(int x)\n{\n    return x;\n}\n")
        base(2)
        cases.append(("write-baseline shrink", run_write(), None))
        # SH-160: generic functions and shim definitions are scanned too.
        write_unit("Demo.h.ct", "pub int generic<T>(T x)\n{\n    return 0;\n}\n")
        base(None)
        cases.append(("generic free function", run(), "generic"))
        with open(os.path.join(unitdir, "Shim.shim.h"), "w", encoding="utf-8") as f:
            f.write("static int shim_fn(void) { return 0; }\n")
        cases.append(("shim function definition", run(), "shim function"))
        os.unlink(os.path.join(unitdir, "Shim.shim.h"))
        bad = 0
        for name, proc, needle in cases:
            text = (proc.stdout + proc.stderr)
            if needle is None:
                if proc.returncode != 0:
                    print("free_fn_check selftest: FAIL: %s was red: %s"
                          % (name, text.strip().splitlines()[-1:]))
                    bad += 1
                continue
            if proc.returncode == 0 or needle not in text:
                print("free_fn_check selftest: FAIL: %s (rc=%d, want %r)"
                      % (name, proc.returncode, needle))
                bad += 1
        if bad:
            return 1
        print("free_fn_check selftest: ok (9 negative(s) red, 2 positive green)")
        return 0
    finally:
        import shutil
        shutil.rmtree(work, ignore_errors=True)


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--root", default=ROOT)
    ap.add_argument("--baseline", default=DEFAULT_BASELINE)
    ap.add_argument("--ratchet", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    if not os.path.isdir(os.path.join(a.root, "selfhost", "ct-ast")):
        print("free_fn_check: no selfhost/ct-ast under %s" % a.root, file=sys.stderr)
        return 2
    if a.write_baseline:
        return write_baseline(a.root, a.baseline)
    return check(a.root, a.baseline, a.ratchet)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
