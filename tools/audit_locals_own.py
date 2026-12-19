#!/usr/bin/env python3
"""S1b: mark `locals[].own` from the declaration's source keyword."""
import os
import re
import sys

MARK = re.compile(r"^\s*own\s+")


def _strip_comments(s):
    s = re.sub(r"/\*.*?\*/", "", s)
    s = re.sub(r"//.*$", "", s)
    return s


def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        for local in unit.get("locals", []):
            ln = local.get("line") or 0
            own = False
            if 1 <= ln <= len(lines):
                own = bool(MARK.search(_strip_comments(lines[ln - 1])))
            local["own"] = own
    return data


def check(data):
    errs = []
    for unit in data.get("units", []):
        for local in unit.get("locals", []):
            if not isinstance(local.get("own"), bool):
                errs.append("%s: local %r has no own bool"
                            % (unit.get("path"), local.get("name")))
        for fn in unit.get("functions", []):
            for local in fn.get("locals", []):
                if not isinstance(local.get("own"), bool):
                    errs.append("%s: function %r local %r has no own bool"
                                % (unit.get("path"), fn.get("name"),
                                   local.get("name")))
    return errs


if __name__ == "__main__":
    print("audit_locals_own: use apply()/check() from ct_audit_all.py")
    sys.exit(0)
