#!/usr/bin/env python3
"""check_diag_session.py - R4-3 fixture: the diagnostic error state is a session.

R4-3 (roadmap §3 W4) turns `Diag`'s error state into an explicit session.
REF-3b T1 then moved the session entries onto the `Diag` object: `Diag::new`
is the static factory, `release` frees one session, and the readers/recorders
are instance methods shared with the default `g_diag` session.  This fixture
pins that shape (the behaviour fixture is `w4_diag_two.ct`):

  * `Diag::new` / `release` exist as `pub` entries, so a second error state
    can be constructed and released;
  * every session operation is an instance method on `Diag`;
  * no `diag_session_*` free function survives;
  * the default session reaches the same methods through `g_diag.<method>(`;
  * `struct Diag` stays opaque (`struct Diag`, no `pub`) and <= 15 fields.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 15
DIAG_PATHS = ["diag/Diag.h.ct"]
ENTRIES = [
    ("new", r"pub\s+static\s+struct\s+Diag\s*\*\s*new\s*\(\s*(?:void\s*)?\)"),
    ("release", r"pub\s+void\s+release\s*\(\s*(?:void\s*)?\)"),
    ("reset", r"pub\s+void\s+reset\s*\(\s*(?:void\s*)?\)"),
    ("sem_error", r"pub\s+int\s+sem_error\s*\("),
    ("sem_count", r"pub\s+int\s+sem_count\s*\(\s*(?:void\s*)?\)"),
    ("warn_count", r"pub\s+int\s+warn_count\s*\(\s*(?:void\s*)?\)"),
]


def struct_fields(unit, name):
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = mc.STRUCT_RE.match(line)
        if not m or m.group(3) != name:
            continue
        depth = line.count("{") - line.count("}")
        out = []
        for body in lines[i + 1:]:
            if depth == 0:
                break
            if depth == 1 and mc.FIELD_RE.match(body):
                decl = body.strip().rstrip(";")
                if "[" in decl:
                    mm = re.match(r".*?([A-Za-z_]\w*)\s*\[", decl)
                else:
                    ids = re.findall(r"[A-Za-z_]\w*", decl)
                    mm = re.search(r"([A-Za-z_]\w*)$", ids[-1]) if ids else None
                if mm:
                    out.append(mm.group(1))
            depth += body.count("{") - body.count("}")
        return out, m.group(1)
    return None, None


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    units = mc.scan_units(root)
    diag = None
    for u in units:
        if u.rel.endswith(DIAG_PATHS[0]):
            diag = u
    fails = []
    if diag is None:
        fails.append("%s is not in the tree" % DIAG_PATHS[0])
    else:
        code = diag.code
        fields, pub = struct_fields(diag, "Diag")
        if fields is None:
            fails.append("struct Diag is not declared")
        else:
            if pub:
                fails.append("struct Diag is `pub struct` (fields exported)")
            if len(fields) > CAP:
                fails.append("struct Diag has %d fields (cap %d)"
                             % (len(fields), CAP))
        for name, pat in ENTRIES:
            if not re.search(pat, code, re.M):
                fails.append("`pub` session entry %s is missing" % name)
        if re.search(r"\bdiag_session_\w+\s*\(", code):
            fails.append("a `diag_session_*` free function survives")
        # The default session uses the same object methods.
        if not re.search(r"\bg_diag\.\w+\s*\(", code):
            fails.append("the `ct_*` wrappers no longer use `g_diag.<method>(`")
        if "} use DiagStore" in code:
            fails.append("`Diag` still implements the implicit `DiagStore` trait")
    if fails:
        for f in fails:
            print("check_diag_session: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_diag_session: ok (Diag opaque, %d object entries, no "
          "diag_session_* free function)" % len(ENTRIES))
    return 0


if __name__ == "__main__":
    sys.exit(main())
