#!/usr/bin/env python3
"""check_expr_split.py - R3-1 fixture: `Expr` is split, not renamed.

The baseline `pub struct Expr` (c490b9760) has 70 fields and 103 methods.  R3-1
caps every type at 20 fields / 25 methods, so the fields move into nine
expression-family hosts and `Expr` keeps only its core cursor/table fields plus
one `ct_ExprSlices` record that points at the nine hosts.  This fixture pins
what "split" means:

  * `Expr` and all nine hosts exist and none is over the 20-field cap;
  * every one of the original 70 leaf fields is declared exactly once across
    `Expr` plus the hosts -- a field dropped or duplicated on the way is red;
  * `ct_ExprSlices` exists, is <= 20 fields, and names all nine hosts through
    pointer fields, so `Expr` really composes the split instead of hiding it.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 20
SLICES = "ct_ExprSlices"
HOSTS = ["ct_ExprStaticType", "ct_ExprTypeParse", "ct_ExprInstantiate",
         "ct_ExprCallCheck", "ct_ExprClosure", "ct_ExprSubscript",
         "ct_ExprOptional", "ct_ExprAdtCtor", "ct_ExprTypes"]
# R4-4: the type-spelling / call-site / precedence state moved from the two
# hosts into three grammar records; the leaves are still one-per-tree.
RECORDS = ["TypeSpelling", "CallSite", "PrecedenceChain"]
# R6-types (D-050): the core host fields live in three real records.
CORE = ["ct_ExprWire", "ct_ExprTables", "ct_ExprModes"]
ORIGINAL_FIELDS = [
    "arena", "lex", "stream", "sym", "sup", "cur_func", "calls", "ncalls", "callcap",
    "io_names", "io_owner", "io_known", "io_line", "nio", "fnptr_name",
    "call_line", "call_col", "fnptr_dims", "fnptr_state", "functor_depth",
    "depth", "saw_atomic", "saw_trait", "decl_prefix", "fnval_ok", "in_generic",
    "in_generic_tparam", "in_generic_ntparam", "inst_canon", "qseg", "qsegcap",
    "type_depth", "cur_unit", "build_mode", "types_mode", "check_mode",
    "static_init", "chk_line", "chk_col", "chk_arg", "arg_line", "arg_col",
    "argcap", "narg_pos", "arg_base", "in_generic_bound", "last_bare_tag",
    "type_no_ptr", "assign_ok", "dollar_ok", "range_ctx", "into_ok",
    "mat_state", "into_node", "postfix_seed", "st_hook", "cl_stack",
    "cl_pstart", "ncl_stack", "maps", "nmaps", "nview", "view_vi", "view_cvi",
    "view_bad", "niter", "iter", "try_ban", "ntry_cleanup",
    "try_cleanup_node", "try_cleanup_head",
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


def field_names_for(units, name):
    for u in units:
        f = field_names(u, name)
        if f:
            return f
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
    for t in ["Expr"] + HOSTS + RECORDS + CORE + [SLICES]:
        f = declared(units, t)
        if f is None:
            fails.append("%s is not declared in the tree" % t)
            continue
        names[t] = f
        if len(f) > CAP:
            fails.append("%s has %d fields (cap %d)" % (t, len(f), CAP))

    if names.get("Expr") is not None and SLICES in names:
        if "slices" not in names["Expr"]:
            fails.append("Expr has no `slices` field after the split")
        for part in ("wire", "tables", "modes"):
            if part not in names["Expr"]:
                fails.append("Expr has no `%s` record after R6-types" % part)
        # The slice record points at every host; a host left out has no home.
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

    # Every original leaf field survives exactly once, in Expr or one host.
    # `e` (the host back-pointer) and `slices` (the composition record) are the
    # links the split adds; they are not leaves of the baseline.
    # R3-4 second slice: the three judgement-position fields became one value
    # object (`semantics::ct_ChkPos`) held as `pos` on `ct_ExprStaticType`, and
    # the object owns `line` / `col` / `arg`. The three leaves are therefore
    # accounted for in the semantics slice, not in `Expr` or a host.
    moved = {"chk_line", "chk_col", "chk_arg"}
    pos_ok = ("pos" in names.get("ct_ExprStaticType", [])
              and set(field_names_for(units, "ct_ChkPos")) >= {"line", "col", "arg"})
    have = []
    for t in ["Expr"] + HOSTS + RECORDS + CORE:
        # `max` is the precedence-chain cap, a new field of the record, not a
        # baseline leaf.
        have.extend([n for n in names.get(t, [])
                     if n not in ("e", "slices", "max", "prec", "spelling", "site",
                          "wire", "tables", "modes")])
    if pos_ok:
        have = [n for n in have if n != "pos"]
        expected = [n for n in ORIGINAL_FIELDS if n not in moved]
    else:
        expected = ORIGINAL_FIELDS
    dup = sorted({n for n in have if have.count(n) > 1})
    if dup:
        fails.append("fields declared more than once: %s" % " ".join(dup))
    missing = [n for n in expected if n not in have]
    if missing:
        fails.append("%d original Expr fields are gone: %s"
                     % (len(missing), " ".join(missing)))
    extra = [n for n in have if n not in expected and n != "max"]
    if extra:
        fails.append("%d fields were not in the baseline Expr: %s"
                     % (len(extra), " ".join(extra)))
    if not pos_ok and "pos" in have:
        fails.append("ct_ExprStaticType.pos is not backed by semantics::ct_ChkPos")

    if fails:
        for f in fails:
            print("check_expr_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_expr_split: ok (Expr + %d hosts <= %d fields; %d leaf fields "
          "preserved; slices -> %d hosts)"
          % (len(HOSTS), CAP, len(ORIGINAL_FIELDS), len(HOSTS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
