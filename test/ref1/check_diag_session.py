#!/usr/bin/env python3
"""check_diag_session.py - R4-3 fixture: the diagnostic error state is a session.

R4-3 (roadmap §3 W4) turns `Diag`'s error state into an explicit session.  This
fixture pins the shape the behaviour fixture (`w4_diag_two.ct`) relies on:

  * `diag_session_new` / `diag_session_free` exist as `pub` entries, so a
    second error state can be constructed and released;
  * every session entry takes the session handle as its first parameter
    (`struct Diag *`), so reads and writes name their state instead of
    reaching a file-scope singleton;
  * the default session is reached only through the `ct_*` wrappers, which
    pass `&g_diag` explicitly -- no `g_diag.<method>(` method call survives;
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
DIAG_PATHS = ["tool/diag/Diag.h.ct"]
ENTRIES = [
    ("diag_session_new", "struct Diag *diag_session_new(void)"),
    ("diag_session_free", "void diag_session_free(struct Diag *"),
    ("diag_session_reset", "void diag_session_reset(struct Diag *"),
    ("diag_session_sem_error",
     "int diag_session_sem_error(struct Diag *"),
    ("diag_session_nsem", "int diag_session_nsem(struct Diag *"),
    ("diag_session_nwarn", "int diag_session_nwarn(struct Diag *"),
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
        for name, proto in ENTRIES:
            if not re.search(r"^pub\s+.*\b%s\b" % re.escape(name), code, re.M):
                fails.append("`pub` entry %s is missing" % name)
            if proto.split("(")[0].strip().split()[-1] not in code:
                pass
        # `pub` prototypes must name the session pointer as the first argument
        for name, _ in ENTRIES:
            m = re.search(r"^pub\s+[^;]*\b%s\s*\(([^)]*)\)" % re.escape(name),
                          code, re.M)
            if m is None:
                fails.append("%s has no `pub` prototype" % name)
                continue
            first = m.group(1).split(",")[0].strip()
            if name == "diag_session_new":
                continue
            if first != "struct Diag *d" and not first.startswith("struct Diag *"):
                fails.append("%s does not take `struct Diag *` first (%r)"
                             % (name, first))
        # the default session stays a caller argument, never implicit state
        if re.search(r"\bg_diag\.\w+\s*\(", code):
            fails.append("a `g_diag.<method>(` call still reaches the singleton")
        if "} use DiagStore" in code:
            fails.append("`Diag` still implements the implicit `DiagStore` trait")
    if fails:
        for f in fails:
            print("check_diag_session: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_diag_session: ok (Diag opaque, %d entries take the session; "
          "no implicit singleton method call)" % len(ENTRIES))
    return 0


if __name__ == "__main__":
    sys.exit(main())
