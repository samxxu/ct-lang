#!/usr/bin/env python3
"""S5: g1-source-audit gate — full facts + H ratchet for the check-all/G1 path.

The compiler is required to produce ct-audit/v1 facts; this wrapper does not
re-implement a parser.  It reuses `tools/ct_audit_all.py` (which caches raw
compiler facts) and `tools/gates/source_audit.py` (H/W rules + baseline).
G1 runs before the compiler in the governance job, so the hard gate is invoked
from check-all/check-ast after the compiler is built; `tools/check.sh g1` can
also call this wrapper with CT_AST/CT_AUDIT_FACTS when available.

Exit: 0 H over baseline 0; 1 H finding; 2 usage/environment.
"""
import argparse
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))


def default_diff_base():
    """D-071 §2: new/modified lines are judged even when the total is flat."""
    env = os.environ.get("CT_AUDIT_DIFF")
    if env:
        return env
    try:
        p = subprocess.run(["git", "-C", ROOT, "merge-base", "HEAD", "origin/main"],
                           capture_output=True, text=True)
        if p.returncode == 0 and p.stdout.strip():
            return p.stdout.strip()
    except OSError:
        pass
    return ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ct", default=os.environ.get("CT_AST") or os.environ.get("CT") or "ct")
    ap.add_argument("--facts", default=os.environ.get("CT_AUDIT_FACTS", ""))
    ap.add_argument("--diff", default="")
    ap.add_argument("--baseline", default=os.path.join(HERE, "source-audit-baseline.tsv"))
    args = ap.parse_args()
    work = tempfile.mkdtemp(prefix="sourceauditgate.")
    try:
        facts = args.facts
        if not facts:
            if not (os.path.isfile(args.ct) and os.access(args.ct, os.X_OK)):
                print("source_audit_gate: compiler not executable: %s" % args.ct,
                      file=sys.stderr)
                return 2
            facts = os.path.join(work, "facts.json")
            env = dict(os.environ)
            env.setdefault("CT_AUDIT_CACHE_DIR", os.path.join(ROOT, ".temp", "ctaudit-cache"))
            # SH-209 DG-09: no cache. The raw-document cache is keyed on the
            # unit list and bytes, not on the read state of every file the
            # emitter opens, so a tree edited after an earlier run could be
            # judged on a stale document (the one-shot StrPool edit was).
            p = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "ct_audit_all.py"),
                                "--no-cache", "--json", "--ct", args.ct], cwd=ROOT, env=env,
                               stdout=open(facts, "w", encoding="utf-8"), stderr=subprocess.PIPE,
                               text=True)
            if p.returncode != 0:
                sys.stderr.write(p.stderr[-2000:])
                print("source_audit_gate: facts generation failed", file=sys.stderr)
                return 2
        base = args.diff or default_diff_base()
        # Full-tree ratchet.
        cmd = [sys.executable, os.path.join(HERE, "source_audit.py"), "--facts", facts,
               "--baseline", args.baseline]
        p = subprocess.run(cmd, cwd=ROOT)
        if p.returncode != 0:
            return p.returncode
        # Diff ratchet: new/modified lines are red even when the total is flat.
        if base:
            p = subprocess.run([sys.executable, os.path.join(HERE, "source_audit.py"),
                                "--facts", facts, "--diff", base], cwd=ROOT)
            if p.returncode != 0:
                return p.returncode
        # W is report-only; do not make it a gate failure.
        subprocess.run([sys.executable, os.path.join(HERE, "source_audit.py"),
                        "--facts", facts, "--warn"], cwd=ROOT)
        return 0
    finally:
        import shutil
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
