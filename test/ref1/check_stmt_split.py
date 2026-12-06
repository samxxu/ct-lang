#!/usr/bin/env python3
"""check_stmt_split.py - R3-3 fixture: `Stmt` is split, not renamed.

The baseline `pub struct Stmt` has 48 field *lines* (59 declarators: five lines
carry two or three each). R3-3 caps every type at 20 fields, so the statement
state moves into six statement-family hosts and `Stmt` keeps the cursor plus
one `ct_StmtSlices` record that points at the six hosts. This fixture pins:

  * `Stmt` and all six hosts exist and none is over the 20-field cap;
  * every one of the original 59 leaf declarators is declared exactly once
    across `Stmt` plus the hosts (a dropped or duplicated field is red);
  * `ct_StmtSlices` exists, is <= 20 fields, and names all six hosts through
    pointer fields.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 20
SLICES = "ct_StmtSlices"
# R6-types (D-050): the core host fields live in three real records.
CORE = ["ct_StmtWire", "ct_StmtJump", "ct_StmtDecl"]
HOSTS = ["ct_StmtUninit", "ct_StmtControl", "ct_StmtSwitch", "ct_StmtLoop",
         "ct_StmtMatch", "ct_StmtDefer"]
# R6-revdep-2: `mem` moved to the grammar-owned `ct_PsSem` entry table, so it
# is no longer a leaf of the Stmt split (nor an "extra" field).
ORIGINAL_FIELDS = [
    "arena", "lex", "stream", "sym", "sup", "ex", "switch_depth", "case_hi",
    "static_decl", "for_init", "decl_attr", "nlabels", "labels", "labelcap",
    "f_string_local", "ngotos", "gotos", "gotocap", "loop_depth", "u_decl",
    "u_dline", "nu", "u_asg", "na", "u_rd", "nr", "u_addr", "nx", "del_names",
    "ndel", "foreach_depth", "break_base", "break_is_switch", "nbreak",
    "cont_base", "ncont", "in_defer", "in_errdefer", "ndefer_blocks",
    "defer_head", "defer_tail", "defer_ids", "defer_block_err",
    "ndefer_next_id", "defer_break_base", "defer_cont_base",
    "match_arm_pending", "in_match_arm", "yield_depth", "yield_expr",
    "yield_line", "yield_col", "yield_count", "yield_type",
    "last_yield_type", "last_yield_expr", "last_yield_line", "last_yield_col",
    "last_yield_count",
]


def field_names(unit, name):
    """Declared field names of one struct, including multi-declarator lines."""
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
            if depth == 1 and re.match(r"^\s{4}[^/{}][^{}]*;\s*$", body):
                for decl in body.strip().rstrip(";").split(";"):
                    decl = decl.strip()
                    if not decl:
                        continue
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
    for t in ["Stmt"] + HOSTS + CORE + [SLICES]:
        f = declared(units, t)
        if f is None:
            fails.append("%s is not declared in the tree" % t)
            continue
        names[t] = f
        if len(f) > CAP:
            fails.append("%s has %d fields (cap %d)" % (t, len(f), CAP))

    if names.get("Stmt") is not None and SLICES in names:
        if "slices" not in names["Stmt"]:
            fails.append("Stmt has no `slices` field after the split")
        for part in ("wire", "jump", "decl"):
            if part not in names["Stmt"]:
                fails.append("Stmt has no `%s` record after R6-types" % part)
        slice_text = None
        for u in units:
            if mc.struct_info(u, SLICES)[0] is not None:
                slice_text = u.code
                break
        if slice_text is None:
            fails.append("%s is not declared in the tree" % SLICES)
        else:
            for host in HOSTS:
                if not re.search(r"\bstruct\s+%s\s*\*" % re.escape(host),
                                 slice_text):
                    fails.append("%s does not point at %s (missing `struct %s *`)"
                                 % (SLICES, host, host))

    have = []
    for t in ["Stmt"] + HOSTS + CORE:
        have.extend([n for n in names.get(t, [])
                     if n not in ("e", "slices", "wire", "jump", "decl")])
    dup = sorted({n for n in have if have.count(n) > 1})
    if dup:
        fails.append("fields declared more than once: %s" % " ".join(dup))
    missing = [n for n in ORIGINAL_FIELDS if n not in have]
    if missing:
        fails.append("%d original Stmt fields are gone: %s"
                     % (len(missing), " ".join(missing)))
    extra = [n for n in have if n not in ORIGINAL_FIELDS]
    if extra:
        fails.append("%d fields were not in the baseline Stmt: %s"
                     % (len(extra), " ".join(extra)))

    if fails:
        for f in fails:
            print("check_stmt_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_stmt_split: ok (Stmt + %d hosts <= %d fields; %d leaf fields "
          "preserved; slices -> %d hosts)"
          % (len(HOSTS), CAP, len(ORIGINAL_FIELDS), len(HOSTS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
