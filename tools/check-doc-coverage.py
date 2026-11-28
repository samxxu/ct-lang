#!/usr/bin/env python3
"""DOC-103: warn-level read-only check of docs/planning/v12-doc-coverage.md.

The table is the source; this tool never edits it and always exits 0 (the
owner chose B: warn, not a hard gate). It prints rows whose conclusion is
`缺`, and rows marked `有` that lack a spec section or an example.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOC = ROOT / "docs/planning/v12-doc-coverage.md"


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def main():
    if not DOC.exists():
        print("doc-coverage: WARN missing %s" % DOC.relative_to(ROOT))
        return 0
    warnings = []
    rows = 0
    for lineno, line in enumerate(DOC.read_text(encoding="utf-8").splitlines(), 1):
        if not line.lstrip().startswith("|"):
            continue
        c = cells(line)
        if len(c) != 8 or c[0] in ("#",) or set(c[0]) <= set("-: "):
            continue
        if not c[0].isdigit():
            continue
        rows += 1
        feature, spec, example, verdict = c[1], c[2], c[4], c[7]
        if verdict.startswith("缺"):
            warnings.append("L%d %s: 结论为缺" % (lineno, feature))
        elif verdict.startswith("有"):
            if "§" not in spec:
                warnings.append("L%d %s: 有但 spec § 为空" % (lineno, feature))
            if example in ("", "—", "-"):
                warnings.append("L%d %s: 有但无 example" % (lineno, feature))
    for w in warnings:
        print("doc-coverage: WARN " + w)
    print("doc-coverage: %d row(s), %d warning(s)" % (rows, len(warnings)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
