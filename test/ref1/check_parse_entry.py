#!/usr/bin/env python3
"""check_parse_entry.py - R6-2c S1: the parse entry, not a rename.

S1 moves the per-unit parse orchestration out of `build/Module` into
`grammar/ParseUnit.type.ct`:

  * the entry owns the Lexer / Parser / ParseSupport / Symbols / Arena
    session; its public surface is pure data (`Program` rows + plain values),
    so no collaborator pointer leaks back to build;
  * `build/Module.h.ct` names neither `lex::` nor `grammar::` any more: the
    reset, import scan, forward-alias scan, dep re-export, parse and the
    parse-time diagnostic flush all call the entry through the build-side
    `parse_boundary_*` adapters;
  * the S1 slice stops at the parse edge. `symbols::` reads that belong to
    shell/map/model planning stay in Module until S3/S5 move them; this
    fixture pins their count so the S1 reduction cannot regress.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "gates"))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import free_fn_check  # noqa: E402
import module_check  # noqa: E402

ENTRY = os.path.join(ROOT, "selfhost", "ct-ast", "grammar", "ParseUnit.type.ct")
BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "semantics", "ParseBoundary.h.ct")
MODULE = os.path.join(ROOT, "selfhost", "ct-ast", "build", "Module.h.ct")

# S1 removes the parse half; the emit-planning half is S3/S5 debt. Current
# baseline is 306 `symbols::` references; the pin leaves generous headroom
# while still failing if the removed parse references come back.
SYMBOLS_CEILING = 0

# S1's parse work, by entry point. Module may call the boundary adapter, but
# the implementation must not live here any more.
MOVED_BODIES = [
    "module_scan_imports",
    "module_register_visible_type_aliases",
    "mod_lu_dep_exports",
    "mod_lu_parse",
]
# Primitives that only the entry may name now.
FORBIDDEN_IN_MODULE = [
    r"\blex::",
    r"\bgrammar::",
    r"\blex_set_src\b",
    r"\blex_set_pos\b",
    r"\blex_tok\b",
    r"\bct_parse_program\b",
    r"\bct_parse_report\b",
    r"\bct_parse_lex_next\b",
    r"\bct_parse_skip_import\b",
    r"\bsym_alias_add_forward\b",
]

# The entry owns these; naming them in a public prototype would let the
# container type (and therefore the dependency) travel back into build.
SESSION_TYPES = ["Lexer", "Parser", "ParseSupport", "Symbols", "Arena"]


def read(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read()


def public_lines(text):
    """Every declaration introduced by `pub`, including the split
    `pub`-on-its-own-line form the generated units use."""
    lines = text.splitlines()
    out = []
    for i, line in enumerate(lines):
        stripped = line.strip()
        if stripped == "pub":
            j = i + 1
            while j < len(lines) and not lines[j].strip():
                j += 1
            if j < len(lines):
                out.append(lines[j])
        elif stripped.startswith("pub "):
            out.append(line)
    return out


def count(text, pattern):
    return len(re.findall(pattern, text))


def main():
    fails = []
    for path, label in ((ENTRY, "grammar/ParseUnit.type.ct"),
                        (BOUNDARY, "semantics/ParseBoundary.h.ct"),
                        (MODULE, "build/Module.h.ct")):
        if not os.path.isfile(path):
            fails.append("%s is missing" % label)

    # REF-3c O7.1 (D-067 B2): the parser support primitives are static
    # companion methods now, not free functions.  `ParseSupport` itself keeps
    # its 84 methods; each companion stays under the 12-method cap.
    support_rel = "selfhost/ct-ast/grammar/ParseSupport.h.ct"
    free, _ = free_fn_check.scan_tree(ROOT)
    legacy = [f for f in free
              if f["path"] == support_rel and not f["labels"]]
    if legacy:
        fails.append("grammar/ParseSupport.h.ct still has %d untagged free "
                     "function(s): %s" %
                     (len(legacy), " ".join(f["name"] for f in legacy[:6])))
    units = module_check.scan_units(ROOT)
    # `ParseSupport` itself is unchanged: the 49 free functions moved to the
    # companions, none was added to the host (D-067 B2).
    companions = {"ct_PsSem": 10, "ct_PsOwnNs": 12, "ct_PsLeakNs": 9,
                  "ct_PsProbeNs": 6, "ct_PsTyNs": 8, "ct_PsUtilNs": 4}
    for host, want in companions.items():
        n = sum(module_check.inherent_methods(u, host) for u in units)
        if n != want:
            fails.append("%s has %d methods (expected %d)" % (host, n, want))
        if n > 12:
            fails.append("%s has %d methods (cap 12)" % (host, n))

    # Same shape for the build-side parse boundary: 40 forwarders become
    # static methods on five companions, each <= 12.
    boundary_rel = "selfhost/ct-ast/semantics/ParseBoundary.h.ct"
    boundary_legacy = [f for f in free
                       if f["path"] == boundary_rel and not f["labels"]]
    if boundary_legacy:
        fails.append("semantics/ParseBoundary.h.ct still has %d untagged "
                     "free function(s): %s" %
                     (len(boundary_legacy),
                      " ".join(f["name"] for f in boundary_legacy[:6])))
    bnd = {"ct_BndCfg": 12, "ct_BndUnit": 8, "ct_BndScan": 4,
           "ct_BndImports": 7, "ct_BndTables": 9}
    for host, want in bnd.items():
        n = sum(module_check.inherent_methods(u, host) for u in units)
        if n != want:
            fails.append("%s has %d methods (expected %d)" % (host, n, want))
        if n > 12:
            fails.append("%s has %d methods (cap 12)" % (host, n))

    # The per-unit parse session's 41 free entries become static methods on
    # five companions; the module-private `g_pe_*` session stays in the unit.
    entry_rel = "selfhost/ct-ast/grammar/ParseUnit.type.ct"
    entry_legacy = [f for f in free
                    if f["path"] == entry_rel and not f["labels"]]
    if entry_legacy:
        fails.append("grammar/ParseUnit.type.ct still has %d untagged free "
                     "function(s): %s" %
                     (len(entry_legacy),
                      " ".join(f["name"] for f in entry_legacy[:6])))
    pu = {"ct_PuCfg": 9, "ct_PuImports": 7, "ct_PuUnit": 11,
          "ct_PuFail": 5, "ct_PuTables": 9}
    for host, want in pu.items():
        n = sum(module_check.inherent_methods(u, host) for u in units)
        if n != want:
            fails.append("%s has %d methods (expected %d)" % (host, n, want))
        if n > 12:
            fails.append("%s has %d methods (cap 12)" % (host, n))

    # The semantics-side hook table: the 47 C callbacks plus the bind entry
    # become static methods; they are still the C function pointers the
    # `ct_PsSem` tables store.
    pe_rel = "selfhost/ct-ast/semantics/ParseEntry.h.ct"
    pe_legacy = [f for f in free
                 if f["path"] == pe_rel and not f["labels"]]
    if pe_legacy:
        fails.append("semantics/ParseEntry.h.ct still has %d untagged free "
                     "function(s): %s" %
                     (len(pe_legacy),
                      " ".join(f["name"] for f in pe_legacy[:6])))
    # Ct has no method-value form (`Type::method` without a call is not a
    # function pointer), so the 47 hook adapters keep their free-function
    # definition and are `ct-free: callback`; only the bind entry is a method.
    pe = {"ct_PeEntry": 1}
    for host, want in pe.items():
        n = sum(module_check.inherent_methods(u, host) for u in units)
        if n != want:
            fails.append("%s has %d methods (expected %d)" % (host, n, want))
        if n > 12:
            fails.append("%s has %d methods (cap 12)" % (host, n))
    callbacks = [f for f in free
                 if f["path"] == pe_rel and f["labels"]]
    if len(callbacks) != 47:
        fails.append("ParseEntry has %d tagged callbacks (expected 47)"
                     % len(callbacks))
    bad = [f["name"] for f in callbacks
           if f["labels"][0][0] != "callback"]
    if bad:
        fails.append("ParseEntry callback tag is not `callback`: %s"
                     % " ".join(bad[:4]))

    if os.path.isfile(ENTRY):
        entry = read(ENTRY)
        if not re.search(r"\bpub\b[^\n]*\bparse_unit\s*\(", entry):
            fails.append("ParseUnit has no public parse_unit()")
        if "struct ct_ParseUnitOpts" not in entry:
            fails.append("ParseUnit has no ct_ParseUnitOpts input record")
        if not re.search(r"parse_unit\s*\([^;]*struct Program\s*\*", entry):
            fails.append("parse_unit() has no pure-data `struct Program *` output")
        # The entry must hold the session itself rather than receiving it.
        for t in ["Lexer", "Symbols", "Arena"]:
            if not re.search(r"\bstruct\s+%s\b" % t, entry):
                fails.append("ParseUnit does not declare its own %s session" % t)
        for imp in ["import lex::Lexer", "import symbols::Symbols",
                    "import ast::Arena"]:
            if imp not in entry:
                fails.append("ParseUnit is missing `%s`" % imp)
        # Pure data at the boundary: no collaborator type in a public signature.
        for line in public_lines(entry):
            for t in SESSION_TYPES:
                if re.search(r"\bstruct\s+%s\b" % t, line):
                    fails.append("ParseUnit public surface leaks %s: %s"
                                 % (t, line.strip()))
        if re.search(r"\bimport\s+build::|\bstruct\s+Module\b", entry):
            fails.append("ParseUnit depends on build (must be a leaf entry)")

    if os.path.isfile(MODULE):
        module = read(MODULE)
        for pat in FORBIDDEN_IN_MODULE:
            n = count(module, pat)
            if n:
                fails.append("Module still names %s (%d)" % (pat, n))
        for name in MOVED_BODIES:
            if re.search(r"\b%s\s*\([^;]*\)\s*\n\s*\{" % name, module):
                fails.append("Module still implements %s()" % name)
        if "ct_Bnd" not in module:
            fails.append("Module does not call the parse boundary (dead entry?)")
        nsym = count(module, r"\bsymbols::")
        if nsym > SYMBOLS_CEILING:
            fails.append("Module has %d symbols:: references (ceiling %d); "
                         "the S1 parse reduction regressed"
                         % (nsym, SYMBOLS_CEILING))

    if os.path.isfile(BOUNDARY):
        boundary = read(BOUNDARY)
        for host in ["ct_BndCfg", "ct_BndUnit", "ct_BndScan",
                     "ct_BndImports", "ct_BndTables"]:
            if not re.search(r"^impl %s \{" % host, boundary, re.M):
                fails.append("ParseBoundary has no impl %s" % host)
        for method in ["report", "scan_imports", "begin_unit", "parse_unit"]:
            if not re.search(r"\b%s\s*\(" % method, boundary):
                fails.append("ParseBoundary has no %s() method" % method)

    if fails:
        for f in fails:
            print("check_parse_entry: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_parse_entry: parse entry owns the session; Module has no "
          "lex/grammar edge; symbols:: pin holds")
    return 0


if __name__ == "__main__":
    sys.exit(main())
