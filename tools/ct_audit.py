#!/usr/bin/env python3
"""S0: `ct audit --json <unit>` -- an audit of one unit, in one JSON document.

What it does, in the order the battle `s0-audit-json-schema` settled:

  1. ask the compiler for the unit's model (`--emit-model`, already there);
  2. ask `tools/field_visibility.py` for the unit's field visibility
     (the model reports every field as `unknown`);
  3. join them by (struct, field) and print one JSON document.

The model is produced for the **last input given to `ct build`**
(`Module.h.ct`: `want = r->inputs[r->ninput - 1]`), so the unit is passed
after the repository entry `main.ct`. The build is run with `--emit-c -o <dir>`
so the C compile step (which fails on a two-input build) is skipped.

Usage:
    tools/ct_audit.py --unit selfhost/ct-ast/symbols/Field.type.ct
    tools/ct_audit.py --unit <unit> --ct <ct-ast> --root <root> --keep
Exit: 0 when a JSON document is produced; 1 when the unit could not be
modelled (never prints a half document).
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from field_visibility import scan  # noqa: E402


def feature_index():
    """Map a phase tag (number) -> F id, from the human-maintained coverage table.

    The only mechanical link measured so far: a fixture is named after the phase
    that added the feature (`p73_export.sh`), and the code comment carries the
    same phase tag (`PH-73`). Coverage is 16% (battle `s0-audit-json-schema` §8).
    """
    import re
    idx = {}
    cov = os.path.join(ROOT, "test", "planning", "feature-audit-coverage.tsv")
    if not os.path.isfile(cov):
        return idx
    for line in open(cov, encoding="utf-8"):
        if line.startswith("#") or line.startswith("fid\t"):
            continue
        p = line.rstrip("\n").split("\t")
        if len(p) < 5:
            continue
        for tag in re.findall(r"(?:^|/)(?:p|lang)(\d+)", p[2], re.I):
            idx.setdefault(str(int(tag)), {"fid": p[0], "feature": p[1]})
    return idx


def features_of(unit, idx):
    """F ids whose phase tag appears in the unit's own comments."""
    import re
    s = open(unit, encoding="utf-8").read()
    tags = {str(int(t)) for t in re.findall(r"\b(?:PH-|LANG-)(\d+)", s)}
    out = []
    for t in sorted(tags, key=int):
        if t in idx:
            out.append({"fid": idx[t]["fid"], "feature": idx[t]["feature"],
                        "via": "PH-" + t})
    return out


def run_model(ct, unit, srcdir, work):
    model_path = os.path.join(work, "model.json")
    outdir = os.path.join(work, "out")
    os.makedirs(outdir, exist_ok=True)
    entry = os.path.join(srcdir, "main.ct")
    env = dict(os.environ)
    env.setdefault("CT_CORE_DIR", os.path.join(ROOT, "lib", "core"))
    env.setdefault("TMPDIR", work)
    cmd = [ct, "build", "--emit-c", "-o", outdir,
           "--emit-model", model_path, "-I", srcdir, entry, unit]
    p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
    if not os.path.isfile(model_path):
        sys.stderr.write("ct audit: no model produced (rc=%d)\n" % p.returncode)
        sys.stderr.write((p.stderr or p.stdout)[-2000:])
        return None
    return json.load(open(model_path, encoding="utf-8"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--unit", required=True,
                    help="a .ct unit, repo-relative (e.g. selfhost/ct-ast/symbols/Field.type.ct)")
    ap.add_argument("--ct", default=os.environ.get("CT_AST", "ct-ast"))
    ap.add_argument("--root", default=os.path.join(ROOT, "selfhost", "ct-ast"))
    ap.add_argument("--json", action="store_true", help="accepted for the S0 spelling; output is always JSON")
    ap.add_argument("--keep", action="store_true", help="keep the work directory")
    args = ap.parse_args()

    unit = os.path.abspath(args.unit)
    srcdir = os.path.abspath(args.root)
    # Same TMPDIR-unset fallback as ct_audit_all.py: the system temp dir is
    # always outside the repo, which the c-boundary wrapper requires.
    work = tempfile.mkdtemp(prefix="ctaudit.")
    try:
        model = run_model(args.ct, unit, srcdir, work)
        if model is None:
            return 1
        # Source-side visibility for the same unit.
        rows = scan(unit)
        structs = []
        for s in rows:
            mname = None
            for m in model.get("structs", []):
                if m["name"] == s["struct"] or m["name"].endswith("_" + s["struct"]):
                    mname = m["name"]
                    break
            structs.append({
                "struct": s["struct"],
                "model_name": mname,
                "fields": [{
                    "name": f["name"],
                    "type": f["type"],
                    "public": f["public"],
                    "visibility": "pub" if f["public"] else "private",
                } for f in s["fields"]],
            })
        out = {
            "schema": "ct.audit",
            "schema_version": 0,
            "unit": os.path.relpath(unit, ROOT),
            "compiler": model.get("compiler"),
            "structs": structs,
            "enums": model.get("enums", []),
            "functions": model.get("functions", []),
            "features": features_of(unit, feature_index()),
        }
        json.dump(out, sys.stdout, indent=2)
        sys.stdout.write("\n")
        return 0
    finally:
        if not args.keep:
            import shutil
            shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
