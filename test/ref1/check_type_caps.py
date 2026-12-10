#!/usr/bin/env python3
"""check_type_caps.py - REF-3c B1: real type caps, only-down (D-067 §2).

The old fixture read `module_check.method_count`, which recognises one impl
spelling only and undercounts the real method face by 7-42x (ParseSupport
2 vs 84, Expr 11 vs 71, Stmt 15 vs 34, Emitter 11 vs 44).  A9 therefore could
not judge "is this type over the cap" at all.

D-067 B1-1 moves the count to one authority, `tools/type_cap_report.py`:
fields come from `module_check.collect_types` (already accurate), methods from
`p85_inventory`'s `kind == "method"` grouped by `owner` (covers inherent impl,
`impl Trait for T` and static methods, independent of indentation/wrapping).
The eight legacy pinned types are the report's headline rows; the judgement
is baseline-wide and only-down, pinned by
`tools/gates/type-cap-baseline.tsv`.

Usage: python3 test/ref1/check_type_caps.py [Type ...]
Exit: 0 every type is within the baseline, 1 a violation.
"""

import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))

import type_cap_report as tcr  # noqa: E402

# The eight types D-050 pinned one at a time.  Kept as the headline rows so a
# regression names the type the REF-1 report tracks; the pass/fail rule is the
# baseline, not this list.
PINNED = [
    "TokenStream",
    "Lexer",
    "Emitter",
    "Memory",
    "Expr",
    "Stmt",
    "Parser",
    "ParseSupport",
]


def main(argv):
    rc = tcr.check(ROOT, tcr.DEFAULT_BASELINE)
    if rc != 0:
        print("check_type_caps: FAIL (type cap baseline violated; see above)",
              file=sys.stderr)
        return 1
    names = argv or PINNED
    for line in tcr.type_lines(ROOT, names, tcr.DEFAULT_BASELINE):
        print(line)
    print("check_type_caps: ok (%d behaviour type(s) within pinned real caps; "
          "only-down)" % len(names))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
