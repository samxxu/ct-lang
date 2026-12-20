#!/usr/bin/env python3
"""check_emit_entry.py - R6-2c S3/S4: the emit/lower entries, not renames.

S3 moves the build's shell / map / model planning and the C-product emission
edge out of `build/Module`:

  * `emit/EmitEntry.h.ct` owns the plan context and builds the shell / map /
    model rows from `Program` + the symbol table; the `ct_emit_*` primitives
    stay in the emitter units. Its public surface is pure data (int / const
    char * / Program) -- no emit session pointer may leak back to build;
  * `build/EmitBoundary.type.ct` is the narrow face Module calls, so
    `build/Module.h.ct` names no `emit::` type or function any more, keeps no
    `Emitter` name and imports no emit unit;
  * the planning bodies (`ct_shell_plan_add_program`, `ct_map_plan_build`,
    `ct_model_plan_build`, `ct_spell_plan_add_abi`, the layer predicates and
    `ct_inst_layout_owner_rec`) live in the entry now.

S4 completes the same inversion for the lowerer: `lir/LowerEntry.type.ct` owns
the `Lower`/LModule plan session and `build/LowerBoundary.type.ct` is Module's
only face, so `Module` names no `lir::` unit either.

Ratchet: the default ceilings are the S5 delivery (emit 0, lir 0, symbols
0). S3 moved the shell/map/model planning into the entry; S5 moved the
remaining cache / cycle / layout rows into `program`. A staged slice may pass
`--emit-ceiling N` / `--lir-ceiling N` / `--symbols-ceiling N`, but the
fixture must never accept more references than the tree has today.

Usage: python3 test/ref1/check_emit_entry.py
       python3 test/ref1/check_emit_entry.py --emit-ceiling N \
           --lir-ceiling N --symbols-ceiling N
Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ENTRY = os.path.join(ROOT, "selfhost", "ct-ast", "emit", "EntryWriter.h.ct")
BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "build", "EmitBoundary.type.ct")
MODULE = os.path.join(ROOT, "selfhost", "ct-ast", "build", "Module.h.ct")
LOWER_ENTRY = os.path.join(ROOT, "selfhost", "ct-ast", "lir", "LowerEntry.type.ct")
LOWER_BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "build",
                              "LowerBoundary.type.ct")

# The S4 delivery targets.  S3 pinned lir at 20; S4 lowers it to 0.
EMIT_CEILING = 0
LIR_CEILING = 0
SYMBOLS_CEILING = 0

# REF-3 O3 M4: the entry is an object. These are its method names; the C-product
# signatures are unchanged and `build/EmitBoundary` owns the bound writer.
ENTRY_POINTS = [
    "bind",
    "plan_reset",
    "plan_program",
    "plan_abi",
    "plan_map",
    "plan_model",
    "unit_needs_layer",
    "unit_dead_builtin",
    "inst_layout_owner",
    "program",
    "header",
    "map",
    "model",
    "unit",
    "unit_header",
    "last_error",
    "error_line",
    "error_col",
    "set_path",
    "bind_units",
    "bind_io_mask",
    "clear_builtins",
    "add_builtin",
    "no_write",
    "ntmp",
    "set_user_trim",
    "set_lir_body_hook",
]
# REF-3c O7.5 B4: the 28 boundary forwarders (27 old fixture names plus
# `emit_boundary_abi_source`) split into three static-only companions.  The
# fixture pins the companion method names and the Module call surface; the old
# `emit_boundary_*` free names must be gone.
BOUNDARY_CFG_POINTS = [
    "bind",
    "bind_units",
    "bind_io_mask",
    "set_path",
    "clear_builtins",
    "add_builtin",
    "no_write",
    "ntmp",
    "set_user_trim",
    "set_lir_body_hook",
]
BOUNDARY_PLAN_POINTS = [
    "plan_reset",
    "plan_program",
    "plan_abi",
    "plan_map",
    "plan_model",
    "unit_needs_layer",
    "unit_dead_builtin",
    "inst_layout_owner",
    "abi_source",
]
BOUNDARY_RUN_POINTS = [
    "program",
    "header",
    "map",
    "model",
    "unit",
    "unit_header",
    "last_error",
    "error_line",
    "error_col",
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
    for path, label in ((ENTRY, "emit/EntryWriter.h.ct"),
                        (BOUNDARY, "build/EmitBoundary.type.ct"),
                        (LOWER_ENTRY, "lir/LowerEntry.type.ct"),
                        (LOWER_BOUNDARY, "build/LowerBoundary.type.ct"),
                        (MODULE, "build/Module.h.ct")):
        if not os.path.isfile(path):
            fails.append("%s is missing" % label)

    if os.path.isfile(ENTRY):
        entry = read(ENTRY)
        if not re.search(r"\bpub\s+struct\s+EntryWriter\b", entry):
            fails.append("EntryWriter has no public struct EntryWriter")
        if re.search(r"\bct_EmitCtx\b", re.sub(r"/\*.*?\*/", "", entry, flags=re.S)):
            fails.append("EntryWriter still has a ct_EmitCtx plan context")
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
                fails.append("EntryWriter is missing `%s`" % imp)
        # The entry owns the plan and may not depend on build.
        if re.search(r"\bimport\s+build::|\bstruct\s+Module\b", entry):
            fails.append("EntryWriter depends on build (must be a leaf entry)")
        # Pure data at the boundary: no build/module type in a public signature.
        for line in public_lines(entry):
            if re.search(r"\bstruct\s+Module\b|\bstruct\s+Emitter\b", line):
                fails.append("EntryWriter public surface leaks a session: %s"
                             % line.strip())

    if os.path.isfile(BOUNDARY):
        boundary = read(BOUNDARY)
        if not re.search(r"\bpub\s+struct\s+EmitBoundary\b", boundary):
            fails.append("EmitBoundary has no public struct EmitBoundary")
        if re.search(r"\bemit_boundary_\w+\s*\(", boundary):
            fails.append("EmitBoundary still defines an emit_boundary_* free "
                         "function")
        for host, points in (("ct_EmitBoundaryCfg", BOUNDARY_CFG_POINTS),
                             ("ct_EmitBoundaryPlan", BOUNDARY_PLAN_POINTS),
                             ("ct_EmitBoundaryRun", BOUNDARY_RUN_POINTS)):
            if not re.search(r"\bimpl\s+%s\b" % host, boundary):
                fails.append("EmitBoundary has no %s companion" % host)
            for fn in points:
                if not re.search(r"\b%s::%s\s*\(" % (host, fn), boundary) \
                        and not re.search(r"\b%s\s*\(" % fn, boundary):
                    fails.append("%s has no %s()" % (host, fn))
        if "import emit::EntryWriter" not in boundary:
            fails.append("EmitBoundary does not import emit::EntryWriter")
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
        if "ct_EmitBoundary" not in module:
            fails.append("Module does not call the emit boundary (dead entry?)")
        if not re.search(r"ct_EmitBoundaryCfg::bind\s*\(", module):
            fails.append("Module does not bind the emit entry")
        if not re.search(r"ct_EmitBoundaryPlan::plan_program\s*\(", module):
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
