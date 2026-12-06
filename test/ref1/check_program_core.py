#!/usr/bin/env python3
"""check_program_core.py - R6-2c S5: `program` owns the build core.

S5 moves the last non-orchestration rows out of `build/Module`:

  * the two collaborator rows (`arena`, `sym`) move into
    `program/BuildCtx.h.ct`; they are held opaquely because `program` is a
    low layer on the module map (it may import only `source`), so nobody
    there may dereference them.  The cache and the built-in layer stay
    build concerns (`build/Cache.h.ct`, `build/BuiltinLayer.h.ct`);
  * the scratch / path / text adapters become `program/BuildApi.h.ct`;
  * the cycle / layout / `--lib` ABI / drop-visibility bodies and the
    diagnostic constructors need `symbols`/`ast`/`diag`, which `program`
    may not import: they live in `semantics/BuildChecks.h.ct` and
    `semantics/DiagApi.h.ct` (semantics owns those deps and already owns the
    semantic diagnostics);
  * `build/RunOptions.h.ct` changes owner (it becomes
    `program/RunOptions.h.ct`).

After S5 `build/Module.h.ct` names no `ast::`, `source::`, `diag::`,
`symbols::` or `tir::` unit any more; it only orchestrates the entries and
the boundaries. `build/module.toml` stays at 11 deps in this slice -- the
deps==4 cut is S6, and deleting a line without moving the code is the fake
this fixture exists to reject.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
CT = os.path.join(ROOT, "selfhost", "ct-ast")
MODULE = os.path.join(CT, "build", "Module.h.ct")
BUILD_TOML = os.path.join(CT, "build", "module.toml")
PROGRAM_TOML = os.path.join(CT, "program", "module.toml")
SEMANTICS_TOML = os.path.join(CT, "semantics", "module.toml")

PROGRAM_UNITS = {
    "BuildCtx.h.ct": "BuildCtx",
    "BuildApi.h.ct": "BuildApi",
    "RunOptions.h.ct": "RunOptions",
}
SEMANTICS_UNITS = {
    "BuildChecks.h.ct": "BuildChecks",
    "DiagApi.h.ct": "DiagApi",
}
# The moved bodies keep their behaviour under the semantics entry names.
CORE_POINTS = [
    "build_checks_cycle_check",
    "build_checks_lib_scan",
    "build_checks_tag_forward_ptrs",
    "build_checks_check_drop_visibility",
    "build_checks_struct_header_form",
    "build_checks_inst_header_form",
    "build_checks_layout_owner",
    "build_checks_layout_owner_set",
    "build_checks_arena_reset",
]

# Units `build/Module.h.ct` may not name any more: the program/semantics
# slices own these edges now.
FORBIDDEN = [r"\bast::", r"\bsource::", r"\bdiag::", r"\bsymbols::",
             r"\btir::"]
FORBIDDEN_IMPORTS = [r"^\s*import\s+ast::", r"^\s*import\s+source::",
                     r"^\s*import\s+diag::", r"^\s*import\s+symbols::",
                     r"^\s*import\s+tir::"]

# The two rows that leave the facade for the program-owned context.  The
# cache and the built-in layer stay build concerns (module-map §3); build keeps
# owning those units and their typed fields.
MOVED_FIELDS = ["arena", "sym"]


def read(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read()


def count(text, pattern):
    return len(re.findall(pattern, text))


def main():
    fails = []

    for name, main_type in PROGRAM_UNITS.items():
        path = os.path.join(CT, "program", name)
        if not os.path.isfile(path):
            fails.append("program/%s is missing" % name)
            continue
        text = read(path)
        if not re.search(r"\bnamespace\s+program\s*;", text):
            fails.append("program/%s is not in namespace program" % name)
        if not re.search(r"\bpub\s+struct\s+%s\b" % main_type, text):
            fails.append("program/%s has no public struct %s"
                         % (name, main_type))
        if re.search(r"^\s*import\s+build::", text, re.M):
            fails.append("program/%s depends on build (cycle)" % name)

    for name, main_type in SEMANTICS_UNITS.items():
        path = os.path.join(CT, "semantics", name)
        if not os.path.isfile(path):
            fails.append("semantics/%s is missing" % name)
            continue
        text = read(path)
        if not re.search(r"\bnamespace\s+semantics\s*;", text):
            fails.append("semantics/%s is not in namespace semantics" % name)
        if not re.search(r"\bpub\s+struct\s+%s\b" % main_type, text):
            fails.append("semantics/%s has no public struct %s"
                         % (name, main_type))
        if re.search(r"^\s*import\s+build::", text, re.M):
            fails.append("semantics/%s depends on build (cycle)" % name)

    # The program slice may import source only: the layering ratchet pins the
    # low layer, and the symbols/ast/diag dereferences moved to semantics.
    if os.path.isfile(PROGRAM_TOML):
        toml = read(PROGRAM_TOML)
        for name in PROGRAM_UNITS:
            if not re.search(r'"%s"' % re.escape(name), toml):
                fails.append("program/module.toml does not own %s" % name)
        if not re.search(r'^deps\s*=\s*\["source"\]', toml, re.M):
            fails.append("program/module.toml deps are not exactly [source]")
        if re.search(r'"ProgramCore\.h\.ct"', toml):
            fails.append("program/module.toml still owns ProgramCore.h.ct")
    else:
        fails.append("program/module.toml is missing")

    if os.path.isfile(SEMANTICS_TOML):
        toml = read(SEMANTICS_TOML)
        for name in SEMANTICS_UNITS:
            if not re.search(r'"%s"' % re.escape(name), toml):
                fails.append("semantics/module.toml does not own %s" % name)
    else:
        fails.append("semantics/module.toml is missing")

    if os.path.isfile(os.path.join(CT, "build", "RunOptions.h.ct")):
        fails.append("build/RunOptions.h.ct still exists (owner moved to "
                     "program)")
    for name in ("Cache.h.ct", "BuiltinLayer.h.ct"):
        if not os.path.isfile(os.path.join(CT, "build", name)):
            fails.append("build/%s is missing (it is a build concern, not a "
                         "program type)" % name)
    if os.path.isfile(os.path.join(CT, "program", "ProgramCore.h.ct")):
        fails.append("program/ProgramCore.h.ct still exists (bodies belong "
                     "to semantics/BuildChecks.h.ct)")

    if os.path.isfile(BUILD_TOML):
        toml = read(BUILD_TOML)
        if re.search(r'"RunOptions\.h\.ct"', toml):
            fails.append("build/module.toml still owns RunOptions.h.ct")
        for name in ("Cache.h.ct", "BuiltinLayer.h.ct"):
            if not re.search(r'"%s"' % re.escape(name), toml):
                fails.append("build/module.toml does not own %s" % name)
    else:
        fails.append("build/module.toml is missing")

    if os.path.isfile(MODULE):
        module = read(MODULE)
        for pat in FORBIDDEN:
            n = count(module, pat)
            if n:
                fails.append("Module still names %s (%d)" % (pat, n))
        for pat in FORBIDDEN_IMPORTS:
            if re.search(pat, module, re.M):
                fails.append("Module still imports %s" % pat)
        for field in MOVED_FIELDS:
            if re.search(r"^\s*struct\s+\w+\s*\*?\s*%s\s*;" % field,
                         module, re.M):
                fails.append("Module still owns the `%s` field" % field)
        if not re.search(r"^\s*struct\s+BuildCtx\s+ctx\s*;", module, re.M):
            fails.append("Module does not own one BuildCtx")
        if not re.search(r"import\s+program::BuildCtx", module):
            fails.append("Module does not import program::BuildCtx")
        if not re.search(r"import\s+semantics::BuildChecks", module):
            fails.append("Module does not import semantics::BuildChecks")
        if not re.search(r"import\s+semantics::DiagApi", module):
            fails.append("Module does not import semantics::DiagApi")
        if re.search(r'^deps\s*=\s*\[', read(BUILD_TOML), re.M) and \
                not re.search(r'"symbols"', read(BUILD_TOML)):
            fails.append("build/module.toml already dropped deps: the "
                         "remaining build units are S6's work, not S5's")
        # The moved bodies may not stay behind under their old names.
        for body in ("cycle_is_builtin_Box", "cycle_Box_target", "cycle_emit",
                     "module_tag_forward_ptrs"):
            if re.search(r"\b%s\s*\([^;]*\)\s*\n\s*\{" % body, module):
                fails.append("Module still implements %s()" % body)

    core_path = os.path.join(CT, "semantics", "BuildChecks.h.ct")
    if os.path.isfile(core_path):
        core = read(core_path)
        for fn in CORE_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, core):
                fails.append("BuildChecks has no %s()" % fn)
        if not re.search(r"^\s*import\s+symbols::Symbols", core, re.M):
            fails.append("BuildChecks does not import the symbol table it "
                         "reads")

    if fails:
        for f in fails:
            print("check_program_core: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_program_core: program owns the build fields and the "
          "source-only adapters; semantics owns the symbol/AST/diag core; "
          "Module names no ast/source/diag/symbols/tir unit")
    return 0


if __name__ == "__main__":
    sys.exit(main())
