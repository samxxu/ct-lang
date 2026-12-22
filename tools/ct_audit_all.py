#!/usr/bin/env python3
"""S1: one full-tree audit document, schema ct-audit/v1 (final wrapper).

This is the CLI shell around the compiler path: it finds every `.ct` / `.h.ct`
unit under `selfhost/ct-ast` (not the `.m.ct` mapping units), passes them all to
one `ct build --emit-c --emit-model-all`, and prints the resulting JSON only
after it parses.

D-46 route C: the compiler is the facts layer (units/types/functions/nodes/
calls/globals/locals); this wrapper is the interpretation layer and fills
`features` from `tools/audit_feature_rules.tsv` (rule -> F-ID counts over
those facts).  The wrapper does not parse source and the compiler performs no
judgement; `coverage.missing` loses `features` once the rule table supplies it.

The separate `--emit-model-all` input list is needed because the compiler only
records the units loaded by a build; the 4 orphan `.h.ct` files are therefore
passed as extra roots.  Performance is measured in docs/planning/s1-facts-report.md (cold ~52s,
warm cache ~1.8s); the cold path is still above the D-069 <5s target.

Usage:
    tools/ct_audit_all.py [--json] [--root DIR] [--ct CT]
Exit: 0 on a valid document, 1 otherwise (never prints a half document).
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from audit_feature_rules import apply as apply_features, validate as validate_rules  # noqa: E402
from audit_function_groups import apply as group_functions, check as check_groups  # noqa: E402
from audit_node_links import apply as link_nodes, check as check_node_links  # noqa: E402
from audit_annotations import apply as annotate, check as check_annotations  # noqa: E402
from audit_body_span import apply as body_spans, check as check_body_spans  # noqa: E402
from audit_type_names import apply as type_names, check as check_type_names  # noqa: E402
from audit_decl_spans import apply as decl_spans, check as check_decl_spans  # noqa: E402
from audit_param_spans import apply as param_spans, check as check_param_spans  # noqa: E402
from audit_call_spans import apply as call_spans, check as check_call_spans  # noqa: E402
from audit_type_methods import apply as type_methods, check as check_type_methods  # noqa: E402
from audit_function_static import apply as function_static  # noqa: E402
from audit_function_entry import apply as function_entry  # noqa: E402
from audit_node_spans import apply as node_spans, check as check_node_spans  # noqa: E402
from audit_control_spans import apply as control_spans  # noqa: E402
from audit_assignment_spans import apply as assignment_spans  # noqa: E402
from audit_node_call_spans import apply as node_call_spans  # noqa: E402
from audit_node_subscript_spans import apply as node_subscript_spans  # noqa: E402
from audit_node_cast_spans import apply as node_cast_spans  # noqa: E402
from audit_type_spans import apply as type_spans  # noqa: E402
from audit_node_fields import apply as node_fields  # noqa: E402
from audit_locals_own import apply as locals_own, check as check_locals_own  # noqa: E402


def units(root, repo):
    out = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith(".ct") or name.endswith(".m.ct"):
                continue
            path = os.path.join(dirpath, name)
            out.append(os.path.relpath(path, repo))
    return out


def module_of(path, root):
    """The unit's import name, inferred from its path (ast/NodeRef.type.ct -> ast::NodeRef)."""
    rel = os.path.relpath(path, root)
    base = rel[:-3]
    for suf in (".h", ".type", ".trait", ".m"):
        if base.endswith(suf):
            base = base[:-len(suf)]
            break
    return base.replace(os.sep, "::")


def roots_for(root, repo):
    """main.ct plus the units no file imports (the 4 orphan .h.ct need these roots).

    Passing every unit as a root would parse imported units twice (duplicate
    declarations); passing only unimported roots lets the loader pull the rest
    through their imports, so the unit table still gets all units exactly once.
    """
    import re
    files = units(root, repo)
    names = {module_of(os.path.join(repo, u), os.path.join(repo, "selfhost", "ct-ast"))
             for u in files}
    imported = set()
    pat = re.compile(r"^\s*import\s+([A-Za-z_][A-Za-z0-9_:]*)", re.M)
    for u in files:
        for m in pat.findall(open(os.path.join(repo, u), encoding="utf-8").read()):
            imported.add(m)
    roots = [u for u in files if module_of(os.path.join(repo, u), os.path.join(repo, "selfhost", "ct-ast")) not in imported]
    main = os.path.join("selfhost", "ct-ast", "main.ct")
    if main in files and main not in roots:
        roots.insert(0, main)
    return roots


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true",
                    help="accepted for the ct audit --json spelling; output is always JSON")
    ap.add_argument("--root", default=os.path.join(ROOT, "selfhost", "ct-ast"))
    ap.add_argument("--ct", default=os.environ.get("CT_AST", "ct-ast"))
    ap.add_argument("--no-cache", action="store_true",
                    help="ignore the raw compiler audit document cache")
    args = ap.parse_args()

    srcdir = os.path.abspath(args.root)
    if not units(srcdir, ROOT):
        sys.stderr.write("ct audit: no .ct/.h.ct units under %s\n" % srcdir)
        return 1
    us = roots_for(srcdir, ROOT)
    cache_file = None
    raw = None
    if not args.no_cache:
        h = hashlib.sha256()
        h.update(b"ct-audit-raw-v1\0")
        h.update(os.path.relpath(srcdir, ROOT).encode() + b"\0")
        for u in us:
            h.update(u.encode() + b"\0")
            with open(os.path.join(ROOT, u), "rb") as f:
                h.update(f.read())
            h.update(b"\0")
        ctpath = shutil.which(args.ct) or args.ct
        if os.path.isfile(ctpath):
            with open(ctpath, "rb") as f:
                h.update(f.read())
        else:
            h.update(ctpath.encode())
        cdir = os.environ.get("CT_AUDIT_CACHE_DIR") or os.path.join(ROOT, ".temp", "ctaudit-cache")
        try:
            os.makedirs(cdir, exist_ok=True)
            cache_file = os.path.join(cdir, h.hexdigest() + ".json")
            if os.path.isfile(cache_file):
                raw = json.load(open(cache_file, encoding="utf-8"))
        except (OSError, ValueError):
            raw = None

    # 770dc0f68 fixed this fallback in source_audit_gate.py but not here: with
    # TMPDIR unset (ubuntu runner) it created the work dir inside the repo, and
    # the c-boundary wrapper refuses a temp root inside the repository.
    work = tempfile.mkdtemp(prefix="ctauditall.")
    try:
        outdir = os.path.join(work, "out")
        os.makedirs(outdir, exist_ok=True)
        doc = os.path.join(work, "audit.json")
        env = dict(os.environ)
        env.setdefault("CT_CORE_DIR", os.path.join(ROOT, "lib", "core"))
        env.setdefault("TMPDIR", work)
        inc = os.path.relpath(srcdir, ROOT)
        cmd = [args.ct, "build", "--emit-c", "-o", outdir, "--emit-model-all", doc,
               "-I", inc] + us
        if raw is None:
            p = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
            if p.returncode != 0 or not os.path.isfile(doc):
                sys.stderr.write("ct audit: the compiler did not produce a document (rc=%d)\n"
                                 % p.returncode)
                sys.stderr.write((p.stderr or p.stdout)[-2000:])
                return 1
            try:
                raw = json.load(open(doc, encoding="utf-8"))
            except (OSError, ValueError) as e:
                sys.stderr.write("ct audit: invalid JSON: %s\n" % e)
                return 1
            if cache_file:
                try:
                    tmpc = cache_file + ".tmp"
                    with open(tmpc, "w", encoding="utf-8") as f:
                        json.dump(raw, f)
                    os.replace(tmpc, cache_file)
                except OSError:
                    pass
        data = raw
        if data.get("schema") != "ct-audit/v1" or not isinstance(data.get("units"), list):
            sys.stderr.write("ct audit: unexpected document shape\n")
            return 1
        errs = validate_rules()
        if errs:
            for e in errs:
                sys.stderr.write("ct audit: feature rule table: %s\n" % e)
            return 1
        data = call_spans(data, ROOT)
        data = locals_own(data, ROOT)
        data = apply_features(data)
        # S1 facts final: the compiler's raw --emit-model-all document stays a
        # draft for the S0/S1a probe, but the S1 entry fills the audit-layer
        # fields and publishes the final schema v1 marker.
        data["schema_version"] = 1
        data["draft"] = False
        data = function_static(data, ROOT)
        data = group_functions(data)
        data = link_nodes(data)
        data = node_spans(data, ROOT)
        data = control_spans(data, ROOT)
        data = assignment_spans(data, ROOT)
        data = node_call_spans(data, ROOT)
        data = node_subscript_spans(data, ROOT)
        data = node_cast_spans(data, ROOT)
        data = annotate(data, ROOT)
        data = function_entry(data)
        data = body_spans(data, ROOT)
        data = type_spans(data, ROOT)
        data = type_names(data)
        data = decl_spans(data, ROOT)
        data = node_fields(data, ROOT)
        data = param_spans(data, ROOT)
        data = type_methods(data)
        errs = (check_groups(data) + check_node_links(data)
                + check_annotations(data) + check_body_spans(data)
                + check_type_names(data) + check_decl_spans(data)
                + check_param_spans(data) + check_call_spans(data)
                + check_type_methods(data) + check_node_spans(data)
                + check_locals_own(data))
        if errs:
            for e in errs:
                sys.stderr.write("ct audit: function grouping: %s\n" % e)
            return 1
        json.dump(data, sys.stdout, indent=2)
        sys.stdout.write("\n")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
