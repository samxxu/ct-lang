#!/usr/bin/env python3
"""SH-219 / SH-220: trait-name / type-name intersection gate (D-105).

The naming rule from SH-220 is `trait 名 ∩ 类型名 = ∅`.  D-105 (battle
`sh219-trait-names`, verdict B) freezes one narrow, time-limited exception:
four single-implementation traits that are declared inline in their host's
`.type.ct` and have no same-named `<Name>.trait.ct` may share an identifier
with a same-named type:

    EmitInvariant, ExprBinding, ExprTraitInst, ExprTry

This gate enforces the rule and the exception:

  * any other trait / type name intersection is a violation;
  * every whitelisted pair must still exist, have exactly one trait impl, have
    its trait declaration in a `.type.ct` unit, and have no
    `<Name>.trait.ct` file.  A whitelist entry that no longer meets this is
    red (stale whitelist), so a later D-37 fold cannot silently keep it;
  * opening a `.trait.ct` for a whitelisted name is a violation.

The whitelist is deliberately embedded here (frozen by D-105).  Adding a
fifth pair requires a new decision, not an edit to this file.

Usage:
  trait_name_check.py <repo-root>                 check the tree
  trait_name_check.py <repo-root> --report        show every intersection
  trait_name_check.py <repo-root> --write-baseline  shrink the Ops pin only
  trait_name_check.py --selftest                  the negative fixtures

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

ROOTS = ("selfhost/ct-ast", "lib/core")
# D-105 freezes these four pairs.  Do not add a fifth without a new battle.
WHITELIST = ("EmitInvariant", "ExprBinding", "ExprTraitInst", "ExprTry")
# D-107 (battle sh220-ops-naming, B): the 160 Ops-suffixed trait names at HEAD
# 4f165b931 are frozen per name.  New names are red; a baseline name that
# disappears stays red until --write-baseline shrinks the pin in the same batch.
OPS_BASELINE = os.path.join("tools", "gates", "ops-trait-baseline.tsv")

RE_TRAIT = re.compile(
    r"(?m)^[ \t]*(?:pub[ \t]+)?trait[ \t]+([A-Za-z_]\w*)")
RE_TYPE = re.compile(
    r"(?m)^(?:pub[ \t]+)?(?:typedef[ \t]+)?(?:struct|enum|union)[ \t]+"
    r"([A-Za-z_]\w*)")
RE_ALIAS = re.compile(r"(?m)^(?:pub[ \t]+)?type[ \t]+([A-Za-z_]\w*)")
RE_IMPL = re.compile(
    r"(?m)^[ \t]*(?:impl|methods)[ \t]+([A-Za-z_]\w*)[ \t]+for[ \t]+")


def source_files(root):
    files = []
    for base in ROOTS:
        start = os.path.join(root, base)
        if not os.path.isdir(start):
            continue
        for dirpath, dirs, names in os.walk(start):
            dirs.sort()
            for name in sorted(names):
                if name.endswith(".ct"):
                    files.append(os.path.join(dirpath, name))
    return files


def scan(root):
    """Return (traits, types, impls) keyed by name, values are relative files.

    Comments and literals are stripped first so a prose mention cannot create
    a name.  `typedef struct X` registers the tag X (not the word `typedef`).
    """
    traits = {}
    types = {}
    impls = {}
    for path in source_files(root):
        rel = os.path.relpath(path, root).replace(os.sep, "/")
        with open(path, encoding="utf-8", errors="replace") as fh:
            body = strip_comments_and_literals(fh.read())
        for m in RE_TRAIT.finditer(body):
            traits.setdefault(m.group(1), []).append(rel)
        for rx in (RE_TYPE, RE_ALIAS):
            for m in rx.finditer(body):
                types.setdefault(m.group(1), []).append(rel)
        for m in RE_IMPL.finditer(body):
            impls[m.group(1)] = impls.get(m.group(1), 0) + 1
    return traits, types, impls


def ops_names(traits):
    return sorted(n for n in traits if n.endswith("Ops"))


def load_ops_baseline(root):
    path = os.path.join(root, OPS_BASELINE)
    names = set()
    if not os.path.isfile(path):
        return None
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            line = line.strip()
            if line and not line.startswith("#"):
                names.add(line)
    return names


def write_ops_baseline(root, names):
    path = os.path.join(root, OPS_BASELINE)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("# SH-220 Ops-trait baseline (D-107, battle sh220-ops-naming, B).\n")
        fh.write("# One trait name per line, sorted; shrink-only ratchet.\n")
        fh.write("# New Ops names are red; stale rows are red until --write-baseline.\n")
        for name in sorted(names):
            fh.write(name + "\n")
    return path


def check(root, report=False):
    traits, types, impls = scan(root)
    files = [os.path.basename(p) for p in source_files(root)]
    intersection = sorted(set(traits) & set(types))
    errs = []

    cur_ops = set(ops_names(traits))
    pin_ops = load_ops_baseline(root)
    if pin_ops is None:
        errs.append("missing Ops-trait baseline %s (fail-closed; create it with"
                    " --write-baseline)" % OPS_BASELINE)
    else:
        for name in sorted(cur_ops - pin_ops):
            errs.append("new Ops suffix trait `%s` is not in %s (SH-220 freezes"
                        " Ops names; rename after D-37 fold instead)"
                        % (name, OPS_BASELINE))
        for name in sorted(pin_ops - cur_ops):
            errs.append("stale Ops baseline entry `%s` is no longer in the tree;"
                        " drop it with --write-baseline" % name)

    for name in intersection:
        if name not in WHITELIST:
            errs.append(
                "trait and type share the name `%s` (trait: %s; type: %s) "
                "(SH-220 rule; only D-105's four pairs are whitelisted)"
                % (name, ", ".join(traits[name]), ", ".join(types[name])))

    for name in WHITELIST:
        tf = traits.get(name, [])
        tyf = types.get(name, [])
        if not tf or not tyf:
            errs.append("stale whitelist entry `%s`: not a trait/type pair "
                        "(trait: %s; type: %s)"
                        % (name, ", ".join(tf) or "-", ", ".join(tyf) or "-"))
            continue
        for rel in tf:
            if not rel.endswith(".type.ct"):
                errs.append("whitelisted trait `%s` is declared in `%s`, not "
                            "in a .type.ct unit (D-105 condition)"
                            % (name, rel))
        if impls.get(name, 0) != 1:
            errs.append("whitelisted trait `%s` has %d impl(s), want 1 "
                        "(D-105 condition)" % (name, impls.get(name, 0)))
        if (name + ".trait.ct") in files:
            errs.append("whitelisted name `%s` has a `%s.trait.ct` file "
                        "(D-105 condition)" % (name, name))

    if report:
        print("Ops-suffix traits: %d (baseline %s)"
              % (len(cur_ops),
                 "missing" if pin_ops is None else str(len(pin_ops))))
        print("trait/type intersections: %s"
              % (", ".join("%s%s" % (n, " (D-105 whitelist)"
                                     if n in WHITELIST else "")
                           for n in intersection) or "-"))
        for name in WHITELIST:
            print("  %-16s trait=%s type=%s impls=%d"
                  % (name, ", ".join(traits.get(name, [])) or "-",
                     ", ".join(types.get(name, [])) or "-",
                     impls.get(name, 0)))

    if errs:
        for e in errs:
            print("trait-name: FAIL: %s" % e, file=sys.stderr)
        print("trait-name: FAIL (%d finding(s))" % len(errs), file=sys.stderr)
        return 1
    print("trait-name: OK (trait/type intersection = %s; %d whitelisted "
          "D-105 pair(s); Ops traits = %d, baseline = %s)"
          % (", ".join(intersection) or "empty", len(WHITELIST),
             len(cur_ops), "missing" if pin_ops is None else len(pin_ops)))
    return 0


def write_fixture(root, extra=None):
    """The four D-105 pairs, each a single impl in a .type.ct unit."""
    pairs = {
        "emit/EmitInvariant": ("EmitInvariant", "Emitter"),
        "emit/ExprBinding": ("ExprBinding", "ExprCallCheck"),
        "grammar/ExprTraitInst": ("ExprTraitInst", "ExprOptionalHost"),
        "grammar/ExprTry": ("ExprTry", "ExprTypesHost"),
    }
    for rel, (name, host) in pairs.items():
        path = os.path.join(root, "selfhost", "ct-ast", rel + ".type.ct")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write("pub trait %s {\n    int go(void);\n}\n"
                     "pub struct %s {\n    int n;\n}\n"
                     "impl %s for %s {\n    int go(void) { return 0; }\n}\n"
                     % (name, name, name, host))
    base = os.path.join(root, OPS_BASELINE)
    os.makedirs(os.path.dirname(base), exist_ok=True)
    with open(base, "w", encoding="utf-8") as fh:
        fh.write("# fixture baseline\n")
    for rel, text in (extra or {}).items():
        path = os.path.join(root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)


def selftest():
    bad = 0

    def run(name, extra, want_rc, needle):
        nonlocal bad
        work = tempfile.mkdtemp(prefix="traitname.")
        try:
            write_fixture(work, extra)
            proc = subprocess.run(
                [sys.executable, os.path.abspath(__file__), work],
                capture_output=True, text=True)
            text = proc.stdout + proc.stderr
            if proc.returncode != want_rc or needle not in text:
                print("trait_name_check selftest: FAIL: %s (rc=%d, want %d)"
                      "\n%s" % (name, proc.returncode, want_rc, text))
                bad += 1
            else:
                print("trait_name_check selftest: ok   %s" % name)
        finally:
            shutil.rmtree(work, ignore_errors=True)

    run("clean whitelisted pairs", {}, 0, "trait-name: OK")
    run("fifth intersection is red",
        {"selfhost/ct-ast/x.type.ct":
         "pub trait Foo {\n    int go(void);\n}\n"
         "pub struct Foo {\n    int n;\n}\n"},
        1, "trait and type share the name `Foo`")
    run("stale whitelist entry is red",
        {"selfhost/ct-ast/grammar/ExprTry.type.ct":
         "pub struct ExprTry {\n    int n;\n}\n"},
        1, "stale whitelist entry `ExprTry`")
    run("whitelisted trait outside .type.ct is red",
        {"selfhost/ct-ast/grammar/ExprTry.h.ct":
         "pub trait ExprTry {\n    int go(void);\n}\n"},
        1, "not in a .type.ct unit")
    run("second impl is red",
        {"selfhost/ct-ast/grammar/ExprTry.type.ct":
         "pub trait ExprTry {\n    int go(void);\n}\n"
         "pub struct ExprTry {\n    int n;\n}\n"
         "impl ExprTry for HostA {\n    int go(void) { return 0; }\n}\n"
         "impl ExprTry for HostB {\n    int go(void) { return 0; }\n}\n"},
        1, "has 2 impl(s), want 1")
    run("a .trait.ct for a whitelisted name is red",
        {"selfhost/ct-ast/grammar/ExprTry.trait.ct":
         "pub trait ExprTry {\n    int go(void);\n}\n"},
        1, "has a `ExprTry.trait.ct` file")
    run("a new Ops suffix trait is red",
        {"selfhost/ct-ast/x.h.ct":
         "pub trait NewThingOps {\n    int go(void);\n}\n"},
        1, "new Ops suffix trait `NewThingOps`")
    run("a stale Ops baseline entry is red",
        {OPS_BASELINE: "OldThingOps\n"},
        1, "stale Ops baseline entry `OldThingOps`")

    if bad:
        print("trait_name_check: FAIL (%d selftest case(s))" % bad,
              file=sys.stderr)
        return 1
    print("trait_name_check: selftest OK (8 negative/positive fixtures)")
    return 0


def write_baseline(root):
    traits, _, _ = scan(root)
    current = set(ops_names(traits))
    old = load_ops_baseline(root)
    if old is not None:
        added = current - old
        if added:
            print("trait-name: refusing to pin new Ops names: %s"
                  % ", ".join(sorted(added)), file=sys.stderr)
            return 1
    path = write_ops_baseline(root, current)
    print("trait-name: wrote %s (%d Ops names; shrink-only)"
          % (OPS_BASELINE, len(current)))
    return 0


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("root", nargs="?", default=".")
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if args.write_baseline:
        return write_baseline(args.root)
    return check(args.root, args.report)


if __name__ == "__main__":
    sys.exit(main())
