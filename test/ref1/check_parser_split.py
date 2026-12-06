#!/usr/bin/env python3
"""check_parser_split.py - R3-2 fixture: `Parser` is split, not renamed.

The baseline `pub struct Parser` has 43 fields. R3-2 caps every type at 20
fields, so the translation-unit / mode state moves into two records embedded
in `Parser` (one row per phase: tables and unit state). This fixture pins what
"split" means:

  * `Parser`, `ct_ParseTables` and `ct_ParseState` exist and none is over the
    20-field cap;
  * every one of the original 43 leaf fields is declared exactly once across
    `Parser` plus the two records -- a field dropped or duplicated is red;
  * `Parser` composes both records (`tables`, `state`), so the split is not a
    second copy hidden beside the old fields.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 20
PARTS = ["ct_ParseTables", "ct_ParseState", "ct_ParserWire",
         "ct_ParserScratch"]
# R6-revdep-2: `mem` is not a leaf of the split any more. The parser reaches
# the memory session through the grammar-owned `ct_PsSem` entry table
# (`ParseSupport.wire.sem`), so the field is listed neither here nor as an
# "extra": the split fixture must not re-introduce a direct session pointer.
ORIGINAL_FIELDS = [
    "arena", "lex", "stream", "sym", "build_mode", "check_mode", "types_mode",
    "rels", "nrels", "relcap", "calls", "ncalls", "callcap", "maps", "nmaps",
    "mapcap", "cur_unit", "ns_decl", "cur_func", "unit_is_map", "c_strict",
    "c_base", "unit_is_hdr", "seen_decl", "rel_line", "cur_record", "field_pub",
    "field_col", "nparams", "out_names", "nout", "variadic", "recv_declared",
    "pending_attr", "pend_fields", "npend", "pendcap", "sup", "ex", "st",
    "scan_only", "decl_pub", "slice_used",
]


def field_names(unit, name):
    """The declared field names of one struct (same FIELD_RE as module_check)."""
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
        return out
    return []


def declared(units, name):
    for u in units:
        f = field_names(u, name)
        if f or mc.struct_info(u, name)[0] is not None:
            return f
    return None


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    units = mc.scan_units(root)
    fails = []

    names = {}
    for t in ["Parser"] + PARTS:
        f = declared(units, t)
        if f is None:
            fails.append("%s is not declared in the tree" % t)
            continue
        names[t] = f
        if len(f) > CAP:
            fails.append("%s has %d fields (cap %d)" % (t, len(f), CAP))

    if names.get("Parser") is not None:
        for part in ("tables", "state", "wire", "scratch"):
            if part not in names["Parser"]:
                fails.append("Parser has no `%s` record after the split" % part)

    # Every original leaf field survives exactly once, in Parser or one part.
    # `tables`, `state` and `decl` are the links the split adds; they are not
    # leaves of the baseline.
    have = []
    for t in ["Parser"] + PARTS:
        have.extend([n for n in names.get(t, [])
                     if n not in ("tables", "state", "decl", "wire", "scratch")])
    dup = sorted({n for n in have if have.count(n) > 1})
    if dup:
        fails.append("fields declared more than once: %s" % " ".join(dup))
    missing = [n for n in ORIGINAL_FIELDS if n not in have]
    if missing:
        fails.append("%d original Parser fields are gone: %s"
                     % (len(missing), " ".join(missing)))
    extra = [n for n in have if n not in ORIGINAL_FIELDS]
    if extra:
        fails.append("%d fields were not in the baseline Parser: %s"
                     % (len(extra), " ".join(extra)))

    if fails:
        for f in fails:
            print("check_parser_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_parser_split: ok (Parser + %d records <= %d fields; %d leaf "
          "fields preserved)" % (len(PARTS), CAP, len(ORIGINAL_FIELDS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
