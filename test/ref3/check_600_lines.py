#!/usr/bin/env python3
"""REF-3 SH-137: no single trait / impl block over 600 lines.

The owner's 2026-12-07 threshold: a trait or impl block above 600 lines is a
strong signal that the object boundary is too coarse. The review disposition
is one of (a) split into objects, (b) split into narrow traits on the same
object, (c) record a `no-split` reason for a pure table / generated block.

This fixture is the mechanical half: it prints the over-600 table and fails
while any row is present. A row can only disappear by splitting; `no-split`
exceptions are recorded in `docs/planning/ref3-sh137-600-table.tsv` and must
also be listed in `NO_SPLIT` below (a pure table must not hide a real object).

Exit: 0 no block over the limit, 1 a block is over, 2 usage.
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UNIT = os.path.join(ROOT, "selfhost", "ct-ast")
LIMIT = 600
# path (relative to selfhost/ct-ast) -> block name -> `no-split` reason.
NO_SPLIT = {}


def blocks(path):
    with open(path, "r", encoding="utf-8") as f:
        lines = f.read().splitlines()
    out = []
    for i, line in enumerate(lines):
        m = re.match(r"(impl|pub trait|trait)\s+(\w+)", line)
        if not m or not line.rstrip().endswith("{"):
            continue
        for j in range(i + 1, len(lines)):
            if lines[j] == "}":
                out.append((j - i + 1, m.group(2), i + 1))
                break
    return out


def main():
    over = []
    for dirpath, _dirs, names in os.walk(UNIT):
        for name in sorted(names):
            if not name.endswith(".ct"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, UNIT)
            for n, block, line in blocks(path):
                if n <= LIMIT:
                    continue
                reason = NO_SPLIT.get(rel, {}).get(block)
                if reason:
                    print("  no-split %-42s %-28s %4d  %s"
                          % (rel, block, n, reason))
                    continue
                over.append((n, rel, block, line))
    over.sort(reverse=True)
    for n, rel, block, line in over:
        print("  FAIL  %-42s %-28s %4d lines  (%s:%d)"
              % (rel, block, n, rel, line))
    if over:
        print("check_600_lines: FAIL (%d block(s) over %d lines)"
              % (len(over), LIMIT))
        return 1
    print("check_600_lines: OK (every trait/impl block <= %d lines)" % LIMIT)
    return 0


if __name__ == "__main__":
    sys.exit(main())
