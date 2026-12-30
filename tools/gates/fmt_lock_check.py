#!/usr/bin/env python3
"""LANG-69 (LOCK-SHAPE1): every tracked `.ct` source is in ct fmt MVP shape.

The MVP layer (tools/ct_fmt.py) is a conservative, idempotent normalizer: LF
line endings, no trailing spaces/tabs, and exactly one final LF (or 0 bytes for
an empty/whitespace-only file). The 2026-12-20 lock drifted again because no
chain ran `--check`; this gate is the lock that catches that drift.

Usage:
  fmt_lock_check.py <repo-root>     judge the tree (exit 1 on drift)
  fmt_lock_check.py --selftest      positive/negative fixtures

Exit: 0 canonical, 1 drift, 2 usage / environment error.
"""
import argparse
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from ct_fmt import format_bytes  # noqa: E402

# Walk fallback: scratch / cache / VCS directories are not repository sources.
SKIP_DIRS = {".git", ".temp", ".trae", ".trae-html-share-packages",
             "node_modules", "dist", ".ctcache", ".ctbuild"}


def tracked_ct(root):
    """Return repo-relative `.ct` paths in a stable order."""
    try:
        out = subprocess.run(
            ["git", "ls-files", "-z", "--", "*.ct"],
            cwd=root, capture_output=True, check=True).stdout
        return sorted(p.decode("utf-8", "replace")
                      for p in out.split(b"\0") if p)
    except (OSError, subprocess.CalledProcessError):
        files = []
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
            for name in sorted(filenames):
                if name.endswith(".ct"):
                    files.append(os.path.relpath(
                        os.path.join(dirpath, name), root).replace(os.sep, "/"))
        return sorted(files)


def check(root, quiet=False):
    files = tracked_ct(root)
    if not files:
        print("fmt-lock: no .ct files found under %s" % root, file=sys.stderr)
        return 2
    drift = []
    for rel in files:
        path = os.path.join(root, rel)
        try:
            with open(path, "rb") as fh:
                data = fh.read()
        except OSError as exc:
            print("fmt-lock: %s: %s" % (rel, exc.strerror or exc),
                  file=sys.stderr)
            return 2
        if format_bytes(data) != data:
            drift.append(rel)
    if drift:
        for rel in drift:
            print("fmt-lock: %s: not in fmt MVP shape "
                  "(run: python3 tools/ct_fmt.py --write %s)" % (rel, rel),
                  file=sys.stderr)
        print("fmt-lock: %d/%d .ct files need formatting"
              % (len(drift), len(files)), file=sys.stderr)
        return 1
    if not quiet:
        print("fmt-lock: OK (%d .ct files canonical)" % len(files))
    return 0


def selftest():
    work = tempfile.mkdtemp(prefix="fmtlock.")
    try:
        os.makedirs(os.path.join(work, "src"))
        clean = os.path.join(work, "src", "Clean.ct")
        dirty = os.path.join(work, "src", "Dirty.ct")
        with open(clean, "wb") as fh:
            fh.write(b"struct A {\n    int x;\n}\n")
        with open(dirty, "wb") as fh:
            fh.write(b"struct A {  \r\n    int x;\r\n}\r\n\r\n")

        def run(*extra):
            return subprocess.run(
                [sys.executable, os.path.abspath(__file__), work] + list(extra),
                capture_output=True, text=True)

        bad = 0

        def expect(name, proc, want_rc, needle=None):
            nonlocal bad
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or (needle and needle not in text):
                bad += 1
                print("fmt_lock_check selftest: FAIL: %s (rc=%d, want %d)\n%s"
                      % (name, proc.returncode, want_rc, text))

        expect("dirty file is red", run(), 1, "Dirty.ct")
        with open(dirty, "wb") as fh:
            fh.write(format_bytes(open(dirty, "rb").read()))
        expect("formatted tree is green", run(), 0, "2 .ct files canonical")

        # M3: a non-empty file without its final LF is drift too.
        with open(clean, "wb") as fh:
            fh.write(b"struct A {\n    int x;\n}")
        expect("missing final LF is red", run(), 1, "Clean.ct")
        with open(clean, "wb") as fh:
            fh.write(b"struct A {\n    int x;\n}\n")
        expect("restored tree is green", run(), 0, "OK")

        if bad:
            print("fmt_lock_check selftest: FAIL (%d)" % bad, file=sys.stderr)
            return 1
        print("fmt_lock_check selftest: OK")
        return 0
    finally:
        import shutil
        shutil.rmtree(work, ignore_errors=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root", nargs="?")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.root:
        print(__doc__.split("Usage:")[0].strip(), file=sys.stderr)
        return 2
    return check(os.path.abspath(args.root), quiet=args.quiet)


if __name__ == "__main__":
    sys.exit(main())
