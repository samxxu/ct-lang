#!/usr/bin/env python3
"""check_parser_methods.py - R3-2 method fixture: declaration ops leave Parser.

`Parser` implements two traits in the baseline: `ParseOps` (26 protos) and
`ParseDeclOps` (8 protos), for 33 impl methods measured. W3 caps a type at 25
methods, so the declaration stage (plus the two `drop` body walkers) moves to
the `ct_ParseDecl` host and `ParseOps` drops to 24 protos. This fixture pins:

  * `ParseDeclOps` is implemented by `ct_ParseDecl`, never by `Parser`;
  * the host `use` list names `ParseDeclOps` and `Parser` no longer does;
  * `Parser` composes the host (`decl`);
  * both `Parser` and the host are <= 25 methods.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 25
HOST = "ct_ParseDecl"


def impl_targets(units, trait):
    out = set()
    for u in units:
        for line in u.code.splitlines():
            m = mc.IMPL_RE.match(line)
            if m and m.group(1) == trait:
                out.add(m.group(2))
    return out


def use_list(units, type_name):
    for u in units:
        lines = u.code.splitlines()
        for i, line in enumerate(lines):
            if not line.startswith("pub struct %s {" % type_name):
                continue
            depth = line.count("{") - line.count("}")
            for body in lines[i + 1:]:
                depth += body.count("{") - body.count("}")
                if depth == 0:
                    m = re.match(r"^\}\s+use\s+([^;]+);", body)
                    return [t.strip() for t in m.group(1).split(",")] if m else []
            return None
    return None


def field_names(units, type_name):
    for u in units:
        f = []
        lines = u.code.splitlines()
        for i, line in enumerate(lines):
            if not line.startswith("pub struct %s {" % type_name):
                continue
            depth = line.count("{") - line.count("}")
            for body in lines[i + 1:]:
                if depth == 0:
                    break
                if depth == 1 and mc.FIELD_RE.match(body):
                    ids = re.findall(r"[A-Za-z_]\w*", body.strip().rstrip(";"))
                    if ids:
                        f.append(ids[-1])
                depth += body.count("{") - body.count("}")
            return f
    return None


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    units = mc.scan_units(root)
    fails = []

    targets = impl_targets(units, "ParseDeclOps")
    if "Parser" in targets:
        fails.append("ParseDeclOps is still implemented by Parser")
    if HOST not in targets:
        fails.append("%s does not implement ParseDeclOps (found: %s)"
                     % (HOST, ", ".join(sorted(targets)) or "-"))
    host_use = use_list(units, HOST)
    if host_use is None:
        fails.append("%s is not declared" % HOST)
    elif "ParseDeclOps" not in host_use:
        fails.append("%s `use` list does not name ParseDeclOps" % HOST)
    parser_use = use_list(units, "Parser")
    if parser_use and "ParseDeclOps" in parser_use:
        fails.append("Parser `use` list still names ParseDeclOps")
    fields = field_names(units, "Parser")
    if fields is not None and "decl" not in fields:
        fails.append("Parser has no `decl` host after the split")

    n = mc.method_count(units, "Parser")
    if n > CAP:
        fails.append("Parser has %d methods (cap %d)" % (n, CAP))
    n = mc.method_count(units, HOST)
    if n > CAP:
        fails.append("%s has %d methods (cap %d)" % (HOST, n, CAP))

    if fails:
        for f in fails:
            print("check_parser_methods: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_parser_methods: ok (ParseDeclOps -> %s; Parser <= %d methods)"
          % (HOST, CAP))
    return 0


if __name__ == "__main__":
    sys.exit(main())
