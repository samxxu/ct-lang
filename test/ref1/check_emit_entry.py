#!/usr/bin/env python3
"""check_emit_entry.py - R6-2c S3/S4: the emit/lower entries, not renames.

S3 moves the build's shell / map / model planning and the C-product emission
edge out of `build/Module`:

  * `emit/EmitEntry.h.ct` owns the plan context and builds the shell / map /
    model rows from `Program` + the symbol table; the `ct_emit_*` primitives
    stay in the emitter units. Its public surface is pure data (int / const
    char * / Program) -- no emit session pointer may leak back to build;
  * `build/EmitBoundary.h.ct` is the narrow face Module calls, so
    `build/Module.h.ct` names no `emit::` type or function any more, keeps no
    `Emitter` name and imports no emit unit;
  * the planning bodies (`ct_shell_plan_add_program`, `ct_map_plan_build`,
    `ct_model_plan_build`, `ct_spell_plan_add_abi`, the layer predicates and
    `ct_inst_layout_owner_rec`) live in the entry now.

S4 completes the same inversion for the lowerer: `lir/LowerEntry.h.ct` owns
the `Lower`/LModule plan session and `build/LowerBoundary.h.ct` is Module's
only face, so `Module` names no `lir::` unit either.

Ratchet: the default ceilings are the S4 delivery (emit 0, lir 0, symbols
84 -- the 226 baseline references that belonged to shell/map/model planning
moved into the entry). The remaining `symbols::` rows are build's cache /
cycle / layout surface owned by S5. A staged slice may pass `--emit-ceiling
N` / `--lir-ceiling N` / `--symbols-ceiling N`, but the fixture must never
accept more references than the tree has today.

Usage: python3 test/ref1/check_emit_entry.py
       python3 test/ref1/check_emit_entry.py --emit-ceiling N \
           --lir-ceiling N --symbols-ceiling N
Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ENTRY = os.path.join(ROOT, "selfhost", "ct-ast", "emit", "EmitEntry.h.ct")
BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "build", "EmitBoundary.h.ct")
MODULE = os.path.join(ROOT, "selfhost", "ct-ast", "build", "Module.h.ct")
LOWER_ENTRY = os.path.join(ROOT, "selfhost", "ct-ast", "lir", "LowerEntry.h.ct")
LOWER_BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "build",
                              "LowerBoundary.h.ct")

# The S4 delivery targets.  S3 pinned lir at 20; S4 lowers it to 0.
EMIT_CEILING = 0
LIR_CEILING = 0
SYMBOLS_CEILING = 84

ENTRY_POINTS = [
    "ct_emit_entry_bind",
    "ct_emit_entry_plan_reset",
    "ct_emit_entry_plan_program",
    "ct_emit_entry_plan_abi",
    "ct_emit_entry_plan_map",
    "ct_emit_entry_plan_model",
    "ct_emit_entry_unit_needs_layer",
    "ct_emit_entry_unit_dead_builtin",
    "ct_emit_entry_inst_layout_owner",
    "ct_emit_entry_program",
    "ct_emit_entry_header",
    "ct_emit_entry_map",
    "ct_emit_entry_model",
    "ct_emit_entry_unit",
    "ct_emit_entry_unit_header",
    "ct_emit_entry_last_error",
    "ct_emit_entry_error_line",
    "ct_emit_entry_error_col",
    "ct_emit_entry_set_path",
    "ct_emit_entry_bind_units",
    "ct_emit_entry_bind_io_mask",
    "ct_emit_entry_clear_builtins",
    "ct_emit_entry_add_builtin",
    "ct_emit_entry_no_write",
    "ct_emit_entry_ntmp",
    "ct_emit_entry_set_user_trim",
    "ct_emit_entry_bind_plan",
    "ct_emit_entry_set_lir_body_hook",
]
BOUNDARY_POINTS = [
    "emit_boundary_bind",
    "emit_boundary_plan_reset",
    "emit_boundary_plan_program",
    "emit_boundary_plan_abi",
    "emit_boundary_plan_map",
    "emit_boundary_plan_model",
    "emit_boundary_unit_needs_layer",
    "emit_boundary_unit_dead_builtin",
    "emit_boundary_inst_layout_owner",
    "emit_boundary_bind_plan",
    "emit_boundary_program",
    "emit_boundary_header",
    "emit_boundary_map",
    "emit_boundary_model",
    "emit_boundary_unit",
    "emit_boundary_unit_header",
    "emit_boundary_last_error",
    "emit_boundary_error_line",
    "emit_boundary_error_col",
    "emit_boundary_set_path",
    "emit_boundary_bind_units",
    "emit_boundary_bind_io_mask",
    "emit_boundary_clear_builtins",
    "emit_boundary_add_builtin",
    "emit_boundary_no_write",
    "emit_boundary_ntmp",
    "emit_boundary_set_user_trim",
    "emit_boundary_set_lir_body_hook",
]
LOWER_ENTRY_POINTS = [
    "ct_lower_entry_on",
    "ct_lower_entry_emit_on",
    "ct_lower_entry_set_switch",
    "ct_lower_entry_default_build",
    "ct_lower_entry_disable_bodies",
    "ct_lower_entry_build_unit",
    "ct_lower_entry_report_printed",
    "ct_lower_entry_plan_reset",
    "ct_lower_entry_plan_set_live",
    "ct_lower_entry_plan_set_builtin_headers",
    "ct_lower_entry_plan_set_abi",
]
LOWER_BOUNDARY_POINTS = [
    "lower_boundary_on",
    "lower_boundary_emit_on",
    "lower_boundary_set_switch",
    "lower_boundary_default_build",
    "lower_boundary_disable_bodies",
    "lower_boundary_build_unit",
    "lower_boundary_report_printed",
    "lower_boundary_plan_reset",
    "lower_boundary_plan_set_live",
    "lower_boundary_plan_set_builtin_headers",
    "lower_boundary_plan_set_abi",
]
# The planning bodies that must no longer be defined in Module.
MOVED_BODIES = [
    "ct_shell_inc",
    "ct_shell_plan_add_program",
    "ct_shell_plan_add_includes",
    "ct_map_plan_add",
    "ct_map_plan_build",
    "ct_model_plan_build",
    "ct_spell_plan_add_abi",
    "ct_spell_plan_add_mappro",
    "ct_unit_needs_layer",
    "ct_unit_dead_builtin",
    "ct_inst_layout_owner_rec",
]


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


def main(argv):
    emit_ceiling = EMIT_CEILING
    lir_ceiling = LIR_CEILING
    symbols_ceiling = SYMBOLS_CEILING
    i = 0
    while i < len(argv):
        opt = argv[i]
        if opt in ("--emit-ceiling", "--lir-ceiling", "--symbols-ceiling"):
            if i + 1 >= len(argv):
                print("check_emit_entry: %s needs an int" % opt, file=sys.stderr)
                return 2
            try:
                val = int(argv[i + 1])
            except ValueError:
                print("check_emit_entry: %s needs an int" % opt, file=sys.stderr)
                return 2
            if opt == "--emit-ceiling":
                emit_ceiling = val
            elif opt == "--lir-ceiling":
                lir_ceiling = val
            else:
                symbols_ceiling = val
            i += 2
            continue
        print("usage: check_emit_entry.py [--emit-ceiling N] "
              "[--lir-ceiling N] [--symbols-ceiling N]", file=sys.stderr)
        return 2

    fails = []
    for path, label in ((ENTRY, "emit/EmitEntry.h.ct"),
                        (BOUNDARY, "build/EmitBoundary.h.ct"),
                        (LOWER_ENTRY, "lir/LowerEntry.h.ct"),
                        (LOWER_BOUNDARY, "build/LowerBoundary.h.ct"),
                        (MODULE, "build/Module.h.ct")):
        if not os.path.isfile(path):
            fails.append("%s is missing" % label)

    if os.path.isfile(ENTRY):
        entry = read(ENTRY)
        if not re.search(r"\bpub\s+struct\s+EmitEntry\b", entry):
            fails.append("EmitEntry has no public struct EmitEntry")
        if not re.search(r"\bstruct\s+ct_EmitCtx\s*\{", entry):
            fails.append("EmitEntry has no ct_EmitCtx plan context")
        for fn in ENTRY_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, entry):
                fails.append("EmitEntry has no %s()" % fn)
        for imp in ("import program::Program",
                    "import symbols::Symbols",
                    "import ast::Arena",
                    "import lir::LModule",
                    "import grammar::ParseUnit",
                    "import semantics::CheckEntry"):
            if imp not in entry:
                fails.append("EmitEntry is missing `%s`" % imp)
        # The entry owns the plan and may not depend on build.
        if re.search(r"\bimport\s+build::|\bstruct\s+Module\b", entry):
            fails.append("EmitEntry depends on build (must be a leaf entry)")
        # Pure data at the boundary: no build/module type in a public signature.
        for line in public_lines(entry):
            if re.search(r"\bstruct\s+Module\b|\bstruct\s+Emitter\b", line):
                fails.append("EmitEntry public surface leaks a session: %s"
                             % line.strip())

    if os.path.isfile(BOUNDARY):
        boundary = read(BOUNDARY)
        if not re.search(r"\bpub\s+struct\s+EmitBoundary\b", boundary):
            fails.append("EmitBoundary has no public struct EmitBoundary")
        for fn in BOUNDARY_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, boundary):
                fails.append("EmitBoundary has no %s()" % fn)
        if "import emit::EmitEntry" not in boundary:
            fails.append("EmitBoundary does not import emit::EmitEntry")
        if re.search(r"\bimport\s+build::Module\b|\bstruct\s+Module\b", boundary):
            fails.append("EmitBoundary may not take a `Module` (pure-data edge)")

    if os.path.isfile(LOWER_ENTRY):
        lower = read(LOWER_ENTRY)
        if not re.search(r"\bpub\s+struct\s+LowerEntry\b", lower):
            fails.append("LowerEntry has no public struct LowerEntry")
        for fn in LOWER_ENTRY_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, lower):
                fails.append("LowerEntry has no %s()" % fn)
        for imp in ("import lir::Lower", "import lir::LModule"):
            if imp not in lower:
                fails.append("LowerEntry is missing `%s`" % imp)
        if re.search(r"\bimport\s+build::|\bstruct\s+Module\b", lower):
            fails.append("LowerEntry depends on build (must be a leaf entry)")

    if os.path.isfile(LOWER_BOUNDARY):
        lb = read(LOWER_BOUNDARY)
        if not re.search(r"\bpub\s+struct\s+LowerBoundary\b", lb):
            fails.append("LowerBoundary has no public struct LowerBoundary")
        for fn in LOWER_BOUNDARY_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, lb):
                fails.append("LowerBoundary has no %s()" % fn)
        if "import lir::LowerEntry" not in lb:
            fails.append("LowerBoundary does not import lir::LowerEntry")
        if re.search(r"\bimport\s+build::Module\b|\bstruct\s+Module\b", lb):
            fails.append("LowerBoundary may not take a `Module` (pure-data edge)")

    if os.path.isfile(MODULE):
        module = read(MODULE)
        n_emit = count(module, r"\bemit::")
        if n_emit > emit_ceiling:
            fails.append("Module has %d emit:: references (ceiling %d); "
                         "the S3 emit edge regressed" % (n_emit, emit_ceiling))
        if re.search(r"^\s*import\s+emit::", module, re.M):
            fails.append("Module still imports an emit:: unit")
        if re.search(r"\bEmitter\b", module):
            fails.append("Module still names Emitter (the entry owns it)")
        n_lir = count(module, r"\blir::")
        if n_lir > lir_ceiling:
            fails.append("Module has %d lir:: references (ceiling %d); "
                         "the S4 lower edge regressed" % (n_lir, lir_ceiling))
        if re.search(r"^\s*import\s+lir::", module, re.M):
            fails.append("Module still imports a lir:: unit")
        if "lower_boundary_" not in module:
            fails.append("Module does not call the lower boundary (dead entry?)")
        for fn in ("ct_lir_on", "ct_lir_emit_on", "ct_lir_build_unit",
                   "lmod_plan_shell_reset", "lmod_spell_reset"):
            if re.search(r"\b%s\s*\(" % fn, module):
                fails.append("Module still calls %s() directly" % fn)
        n_sym = count(module, r"\bsymbols::")
        if n_sym > symbols_ceiling:
            fails.append("Module has %d symbols:: references (ceiling %d); "
                         "the shell/map/model move regressed"
                         % (n_sym, symbols_ceiling))
        for name in MOVED_BODIES:
            if re.search(r"\b%s\s*\([^;]*\)\s*\n\s*\{" % name, module):
                fails.append("Module still implements %s()" % name)
        if "emit_boundary_" not in module:
            fails.append("Module does not call the emit boundary (dead entry?)")
        if not re.search(r"emit_boundary_bind\s*\(", module):
            fails.append("Module does not bind the emit entry")
        if not re.search(r"emit_boundary_plan_program\s*\(", module):
            fails.append("Module does not call the plan entry")

    if fails:
        for f in fails:
            print("check_emit_entry: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_emit_entry: the emit entry owns shell/map/model and the lower "
          "entry owns the lir session; Module has neither edge; its symbols:: "
          "tail is pinned")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
