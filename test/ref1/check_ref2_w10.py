#!/usr/bin/env python3
"""check_ref2_w10.py - REF-2 W10 acceptance fixture (D-054).

W10 moves the 22 process-level registries into the `Symbols` host
(`Registries` + four <=10-method records), adds the real `symbols_new`
constructor, retires `symbols_get`, and upgrades `--two-instance` to demand
real construction and non-aliasing state.

What it asserts:

  1. the source has `symbols_new` and the unit-local `sym_host_free`, no `symbols_get`, no
     file-level `g_tmpls` / `g_insts` / `g_impls` / `g_adts`, and `Symbols`
     owns a `Registries` field;
  2. the four records exist with a `use` trait and each trait has <=10
     methods; `types.tsv` carries the four `session` rows;
  3. the five real two-instance fixtures carry the marker, call
     `symbols_new` twice, read `regs`, and assert independent state;
  4. `module_check --two-instance` is green at 29 behaviour types;
  5. `module_check --externals` still reports the frozen seed's 112
     (`rc=1`, D-052 exception) -- W10 does not regenerate `bootstrap/`;
     the emitted source header is not counted here, only the seed gate;
  6. `sym_layout_check --check` stays green and `CTC_VERSION` stays 1.3.3.

`--selftest` mutates the source text in memory and requires the negatives to
turn red; it does not touch the tree.

Usage: python3 test/ref1/check_ref2_w10.py [--selftest]
Exit: 0 pass, 1 fail, 2 usage.
"""

import argparse
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SYMBOLS = "selfhost/ct-ast/symbols/Symbols.h.ct"
TYPES = "selfhost/types.tsv"
MAIN = "selfhost/ct-ast/main.ct"
FIXTURES = "test/ast/two_instance"
RECORDS = ("TmplReg", "InstReg", "ImplReg", "AdtReg")
BEHAVIOUR = 29


def read(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as fh:
        return fh.read()


def run(args):
    return subprocess.run(args, cwd=ROOT, text=True, capture_output=True)


def check_source_text(text):
    failures = []

    def need(needle, label=None):
        if needle not in text:
            failures.append("source missing %s" % (label or needle))

    need("pub struct Symbols *symbols_new(void)", "symbols_new declaration")
    need("void sym_host_free(struct Symbols *self)", "internal host free declaration")
    need("struct Registries registries;", "Symbols.registries field")
    need("pub struct Registries {", "Registries record")
    for name in RECORDS:
        need("pub struct %s {" % name, "%s record" % name)
        need("} use %sOps;" % name[:-3] if name != "InstReg" else "} use InstOps;",
             "%s trait use" % name)
    if "struct Symbols *symbols_get(void)" in text:
        failures.append("symbols_get definition still present")
    if re.search(r"\bsymbols_get\s*\(", text):
        failures.append("symbols_get call still present")
    for g in ("g_tmpls", "g_insts", "g_impls", "g_adts"):
        if re.search(r"\b%s\b" % g, text):
            failures.append("file-level registry %s still present" % g)
    if "struct Symbols g_symbols;" in text:
        failures.append("old g_symbols singleton still present")
    # The registry entries are methods, not pub free functions.
    for name in ("ct_tmpls", "ct_insts", "ct_impls", "ct_adts",
                 "ct_tmpl_find", "ct_inst_find", "ct_impl_find",
                 "ct_adt_find", "ct_method_bind"):
        if re.search(r"^pub\s+[^\n]*\b%s\s*\(" % name, text, re.M):
            failures.append("registry entry %s is still a pub free function" % name)
    # Each new trait has <=10 methods (count lines ending in `;` inside it).
    for name in RECORDS:
        trait = name[:-3] + "Ops" if name != "InstReg" else "InstOps"
        m = re.search(r"trait %s \{(.*?)\n\}" % trait, text, re.S)
        if not m:
            failures.append("trait %s missing" % trait)
            continue
        methods = re.findall(r"^\s{4}[A-Za-z_][^\n;]*;\s*$", m.group(1), re.M)
        if len(methods) > 10:
            failures.append("trait %s has %d methods > 10" % (trait, len(methods)))
    return failures


def check_inventory():
    failures = []
    rows = []
    for line in read(TYPES).splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) == 3:
            rows.append(parts)
    total = sum(1 for _, _, kind in rows if kind in ("value", "session", "host"))
    if total != BEHAVIOUR:
        failures.append("types.tsv behaviour rows %d, want %d" % (total, BEHAVIOUR))
    for name in RECORDS:
        if ["symbols", name, "session"] not in rows:
            failures.append("types.tsv missing symbols/%s session" % name)
    if ["symbols", "Registries", "row"] not in rows:
        failures.append("types.tsv missing symbols/Registries row")
    return failures


def check_fixtures():
    failures = []
    for name in ("Symbols",) + RECORDS:
        path = os.path.join(ROOT, FIXTURES, name + ".ct")
        if not os.path.isfile(path):
            failures.append("%s/%s.ct missing" % (FIXTURES, name))
            continue
        text = open(path, encoding="utf-8").read()
        if ("TWO-INSTANCE: " + name) not in text:
            failures.append("%s.ct missing marker" % name)
        if ("TWO-INSTANCE-REAL: " + name) not in text:
            failures.append("%s.ct missing real marker" % name)
        if len(re.findall(r"\bsymbols_new\s*\(", text)) < 2:
            failures.append("%s.ct does not construct two hosts" % name)
        if "symbols_get" in text:
            failures.append("%s.ct still uses symbols_get" % name)
        if "regs" not in text:
            failures.append("%s.ct does not read the registry block" % name)
        if "!=" not in text:
            failures.append("%s.ct has no independent-state assertion" % name)
    return failures


def check_version():
    failures = []
    text = read(MAIN)
    m = re.search(r'#define\s+CTC_VERSION\s+"([^"]+)"', text)
    if not m:
        failures.append("CTC_VERSION not found")
    elif m.group(1) != "1.3.3":
        failures.append("CTC_VERSION is %s, want 1.3.3" % m.group(1))
    return failures


def check_commands():
    failures = []
    r = run([sys.executable, "tools/module_check.py", "--two-instance"])
    out = r.stdout + r.stderr
    if r.returncode != 0:
        failures.append("--two-instance rc=%d: %s" % (r.returncode, out.strip()))
    if "%d behaviour type(s)" % BEHAVIOUR not in out:
        failures.append("--two-instance does not report %d" % BEHAVIOUR)

    r = run([sys.executable, "tools/module_check.py", "--externals",
             "--leaves", "Lexer,Arena,Symbols"])
    out = r.stdout + r.stderr
    if "Symbols  externals 112 (cap 10)" not in out:
        failures.append("--externals: seed Symbols 112 line missing")
    if r.returncode != 1:
        failures.append("--externals rc=%d, want 1 (D-052 exception)" % r.returncode)

    r = run([sys.executable, "tools/sym_layout_check.py", "--check"])
    if r.returncode != 0:
        failures.append("sym_layout --check rc=%d" % r.returncode)
    return failures


def check_forbidden():
    failures = []
    for path in (SYMBOLS, MAIN, TYPES):
        text = read(path)
        for token in ("1.5.0", "v1-PH-5"):
            if token in text:
                failures.append("%s carries forbidden token %s" % (path, token))
    return failures


def collect():
    failures = []
    failures += check_source_text(read(SYMBOLS))
    failures += check_inventory()
    failures += check_fixtures()
    failures += check_version()
    failures += check_commands()
    failures += check_forbidden()
    return failures


def selftest():
    base = read(SYMBOLS)
    cases = [
        ("symbols_get resurrected", base.replace("pub struct Symbols *symbols_new(void);",
                                                  "pub struct Symbols *symbols_get(void);"), True),
        ("global registry back", base.replace("static void sym_free_char_rows",
                                              "static struct StructTmpl *g_tmpls;\nstatic void sym_free_char_rows"), True),
        ("Registries field dropped", base.replace("struct Registries registries;", ""), True),
        ("clean tree", base, False),
    ]
    fails = 0
    for label, text, want_red in cases:
        got = bool(check_source_text(text))
        if got != want_red:
            print("check_ref2_w10 selftest: %s -> %s (want %s)"
                  % (label, "red" if got else "green",
                     "red" if want_red else "green"), file=sys.stderr)
            fails += 1
    if fails:
        print("check_ref2_w10 selftest: %d/%d negative(s) wrong" % (fails, len(cases)),
              file=sys.stderr)
        return 1
    print("check_ref2_w10 selftest: %d/%d negative(s) red" % (len(cases) - 1, len(cases) - 1))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    failures = collect()
    if failures:
        for f in failures:
            print("check_ref2_w10: FAIL: " + f, file=sys.stderr)
        return 1
    print("check_ref2_w10: OK (W10 registries + real symbols_new + 29 fixtures)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
