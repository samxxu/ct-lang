#!/usr/bin/env python3
"""check_check_entry.py - R6-2c S2: the check entry, not a rename.

S2 moves the build's semantics-session edge out of `build/Module`:

  * `semantics/CheckEntry.h.ct` owns the TypeCheck / Memory session and the
    pure-data queries Module used to make (`tc_*`, `mem_*`, `type_key_text`).
    Its public surface takes and returns only `Program`, the opts/checkpoint
    records, strings and ints -- no session pointer may leak back to build;
  * `build/CheckBoundary.h.ct` is the narrow face Module calls, so
    `build/Module.h.ct` names no `semantics::` type any more and keeps neither
    a `TypeCheck` nor a `Memory` pointer (the two fields S1 left behind);
  * the per-run ledger reset (nowner / leak flags + Diag reset) runs inside
    the entry and returns a checkpoint (`units` / levels / path / diag counts)
    as data.

Ratchet: S1 pinned Module's `symbols::` tail (226 at delivery); S2 pins its
semantics tail at zero -- 19 `semantics::` references, 3 `TypeCheck` and 3
`Memory` names at the S2 baseline.  A staged reduction may pass
`--semantics-ceiling N` while N > 0; the default is the S2 target (0), so the
fixture only goes down from here.

Usage: python3 test/ref1/check_check_entry.py [--semantics-ceiling N]
Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ENTRY = os.path.join(ROOT, "selfhost", "ct-ast", "semantics", "CheckEntry.h.ct")
BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "build", "CheckBoundary.h.ct")
MODULE = os.path.join(ROOT, "selfhost", "ct-ast", "build", "Module.h.ct")
MODULE_BOUNDARY = os.path.join(ROOT, "selfhost", "ct-ast", "build",
                               "ModuleBoundary.h.ct")

# The S2 target.  `--semantics-ceiling N` lets a staged slice pin above zero,
# but the fixture must never accept more references than the tree has today.
TARGET_SEMANTICS_CEILING = 0

# Session types the entry owns.  Naming one in a public prototype would let
# the container type (and therefore the dependency) travel back into build.
SESSION_TYPES = ["TypeCheck", "Memory", "TypeInfer", "TypeInitRewrite",
                 "Lexer", "Parser", "Arena", "Symbols"]

# The entry points Module used to reach directly; the boundary must carry
# them now.
ENTRY_POINTS = [
    "ct_check_entry_bind",
    "ct_check_entry_reset",
    "ct_check_entry_set_path",
    "ct_check_entry_in_builtin_layer",
    "ct_check_entry_set_in_builtin_layer",
    "ct_check_entry_iface_type_text",
    "ct_check_entry_type_has_array_init",
    "ct_check_entry_type_key_text",
]
BOUNDARY_POINTS = [
    "check_boundary_bind",
    "check_boundary_reset",
    "check_boundary_set_path",
    "check_boundary_in_builtin_layer",
    "check_boundary_set_in_builtin_layer",
    "check_boundary_iface_type_text",
    "check_boundary_type_has_array_init",
    "check_boundary_type_key_text",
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
    ceiling = TARGET_SEMANTICS_CEILING
    if argv:
        if len(argv) == 2 and argv[0] == "--semantics-ceiling":
            try:
                ceiling = int(argv[1])
            except ValueError:
                print("check_check_entry: --semantics-ceiling needs an int",
                      file=sys.stderr)
                return 2
        else:
            print("usage: check_check_entry.py [--semantics-ceiling N]",
                  file=sys.stderr)
            return 2

    fails = []
    for path, label in ((ENTRY, "semantics/CheckEntry.h.ct"),
                        (BOUNDARY, "build/CheckBoundary.h.ct"),
                        (MODULE, "build/Module.h.ct")):
        if not os.path.isfile(path):
            fails.append("%s is missing" % label)

    if os.path.isfile(ENTRY):
        entry = read(ENTRY)
        if not re.search(r"\bpub\s+struct\s+CheckEntry\b", entry):
            fails.append("CheckEntry has no public struct CheckEntry")
        for rec in ("ct_CheckOpts", "ct_CheckPoint"):
            if not re.search(r"\bstruct\s+%s\s*\{" % rec, entry):
                fails.append("CheckEntry has no %s record" % rec)
        for fn in ENTRY_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, entry):
                fails.append("CheckEntry has no %s()" % fn)
        # The entry hosts the five units the card names; an import that is
        # only a comment does not count.
        for imp in ("import semantics::TypeCheck",
                    "import semantics::Memory",
                    "import semantics::TypeInfer",
                    "import semantics::TypeInitRewrite",
                    "import diag::Diag",
                    "import program::Program"):
            if imp not in entry:
                fails.append("CheckEntry is missing `%s`" % imp)
        # Reset is the Program/opts input that returns checkpoint data.
        if not re.search(r"ct_check_entry_reset\s*\(\s*const\s+struct\s+ct_CheckOpts\s*\*",
                         entry):
            fails.append("ct_check_entry_reset() has no `const struct ct_CheckOpts *` input")
        if not re.search(r"ct_check_entry_reset\s*\([^;]*struct\s+ct_CheckPoint\s*\*",
                         entry):
            fails.append("ct_check_entry_reset() has no `struct ct_CheckPoint *` output")
        # Pure data at the boundary: no collaborator type in a public signature.
        for line in public_lines(entry):
            for t in SESSION_TYPES:
                if re.search(r"\bstruct\s+%s\b" % t, line):
                    fails.append("CheckEntry public surface leaks %s: %s"
                                 % (t, line.strip()))
        # The entry owns the session and must not depend on build.
        if re.search(r"\bimport\s+build::|\bstruct\s+Module\b", entry):
            fails.append("CheckEntry depends on build (must be a leaf entry)")

    if os.path.isfile(BOUNDARY):
        boundary = read(BOUNDARY)
        for fn in BOUNDARY_POINTS:
            if not re.search(r"\b%s\s*\(" % fn, boundary):
                fails.append("CheckBoundary has no %s()" % fn)
        if "import semantics::CheckEntry" not in boundary:
            fails.append("CheckBoundary does not import semantics::CheckEntry")
        # The face Module sees must stay pure data too.
        for line in public_lines(boundary):
            for t in SESSION_TYPES:
                if re.search(r"\bstruct\s+%s\b" % t, line):
                    fails.append("CheckBoundary public surface leaks %s: %s"
                                 % (t, line.strip()))

    if os.path.isfile(MODULE):
        module = read(MODULE)
        # S5 moved the build core into semantics/BuildChecks + DiagApi, so
        # Module legitimately names those two entry types now. What may not
        # come back is the S2 session edge: TypeCheck / Memory / the
        # ct_check_entry_* session calls.
        n = count(module, r"\bsemantics::(?:TypeCheck|Memory|TypeInfer|"
                          r"TypeInitRewrite|ct_check_entry_)")
        if n > ceiling:
            fails.append("Module has %d semantics session references "
                         "(ceiling %d); the S2 reduction regressed"
                         % (n, ceiling))
        for t in ("TypeCheck", "Memory", "TypeInitRewrite"):
            m = count(module, r"\b%s\b" % t)
            if m:
                fails.append("Module still names %s (%d)" % (t, m))
        if re.search(r"^\s*import\s+semantics::(?:CheckEntry|Memory|"
                      r"TypeCheck|TypeInfer|TypeInitRewrite)\b", module, re.M):
            fails.append("Module still imports a semantics session unit")
        if "check_boundary_" not in module:
            fails.append("Module does not call the check boundary (dead entry?)")
        if not re.search(r"check_boundary_bind\s*\(", module):
            fails.append("Module does not bind the check entry")
        if re.search(r"g_module\.(?:ty|mem)\s*=", module) \
                or re.search(r"\bm->(?:ty|mem)\b", module) \
                or re.search(r"\bself->(?:ty|mem)\b", module):
            fails.append("Module still stores/reaches the TypeCheck or Memory session")
        for call in ("tc_is_iface_type_text", "tc_type_has_array_init",
                     "type_key_text", "mem_set_path", "mem_in_builtin_layer",
                     "mem_set_in_builtin_layer", "mem_set_nowner"):
            if re.search(r"\b%s\s*\(" % call, module):
                fails.append("Module still calls %s() directly" % call)

    if os.path.isfile(MODULE_BOUNDARY):
        mb = read(MODULE_BOUNDARY)
        if re.search(r"\bsemantics::", mb):
            fails.append("build/ModuleBoundary.h.ct still names semantics::")

    if fails:
        for f in fails:
            print("check_check_entry: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_check_entry: the check entry owns the semantics session; "
          "Module has no semantics/TypeCheck/Memory edge")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
