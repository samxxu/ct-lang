#!/usr/bin/env python3
"""check_grammar_types.py - R4-4 fixture: call shape / type spelling land in
three `grammar` records.

R3-2 split `Parser` into parse-phase records, but the two remaining pieces of
grammar knowledge were still host fields:

  * `ct_ExprTypeParse` carried the type-spelling state (function-pointer
    declarator name/dims, functor depth, `atomic`/trait flags, the qualified
    path scratch, generic bound, bare tag, `sizeof` no-pointer flag);
  * `ct_ExprCallCheck` carried the call-site state (the io call table, the
    call line/column, the argument position frames);
  * `Expr` carried the precedence-chain recursion depth as a bare `int`.

R4-4 (roadmap §3 W4) gives each a real grammar type -- `TypeSpelling`,
`CallSite`, `PrecedenceChain` -- in the existing `grammar` module
(`frontend/parse`), so the state is a record with an entry instead of a host
field.  Module ownership must not change: the module stays `grammar` and the
three units live in `frontend/parse`.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import module_check as mc  # noqa: E402

TYPE_FIELDS = [
    "fnptr_name", "fnptr_dims", "fnptr_state", "functor_depth", "saw_atomic",
    "saw_trait", "decl_prefix", "inst_canon", "qseg", "qsegcap", "type_depth",
    "in_generic_bound", "last_bare_tag", "type_no_ptr",
]
CALL_FIELDS = [
    "io_names", "io_owner", "io_known", "io_line", "nio", "call_line",
    "call_col", "arg_line", "arg_col", "argcap", "narg_pos", "arg_base",
    "fnval_ok",
]
PREC_FIELDS = ["depth", "max"]
NEW_TYPES = ["TypeSpelling", "CallSite", "PrecedenceChain"]
NEW_UNITS = ["TypeSpelling.h.ct", "CallSite.h.ct", "PrecedenceChain.h.ct"]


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
        return out
    return []


def find_struct(units, name):
    for u in units:
        for line in u.code.splitlines():
            m = mc.STRUCT_RE.match(line)
            if m and m.group(3) == name:
                return u, struct_fields(u, name)
    return None, None


def embeds(unit, owner, record, field):
    """`struct <record> <field>;` inside struct <owner>."""
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = mc.STRUCT_RE.match(line)
        if not m or m.group(3) != owner:
            continue
        depth = line.count("{") - line.count("}")
        for body in lines[i + 1:]:
            if depth == 0:
                break
            if depth == 1:
                if re.match(r"\s*struct\s+%s\s+%s\s*;" % (re.escape(record),
                                                          re.escape(field)), body):
                    return True
            depth += body.count("{") - body.count("}")
        return False
    return False


def has_entry(units, name, rec):
    pat = re.compile(r"^pub\s+struct\s+%s\s+\*\s*%s\s*\(" % (re.escape(rec),
                                                              re.escape(name)),
                     re.M)
    return any(pat.search(u.code) for u in units)


def field_reads(units, host, fields):
    """Reads of a host's old fields: `<expr>.host->field` remains a direct read."""
    names = "|".join(re.escape(f) for f in fields)
    pat = re.compile(r"\.%s\s*->\s*(%s)\b(?![.\w])"
                     % (re.escape(host), names))
    hits = []
    for u in units:
        for m in pat.finditer(u.code):
            hits.append("%s: .%s->%s" % (u.rel, host, m.group(1)))
    return hits


def main():
    root = os.path.join(HERE, "..", "..")
    units = mc.scan_units(root)
    fails = []

    # 1. The three records exist, one main type per unit, in the grammar dir.
    for name, want in (("TypeSpelling", TYPE_FIELDS),
                       ("CallSite", CALL_FIELDS),
                       ("PrecedenceChain", PREC_FIELDS)):
        unit, fields = find_struct(units, name)
        if unit is None:
            fails.append("%s is not declared in the tree" % name)
            continue
        if unit.dir.replace(os.sep, "/") != "frontend/parse":
            fails.append("%s is owned by %s, not the grammar dir (frontend/parse)"
                         % (name, unit.dir))
        if sorted(fields) != sorted(want):
            fails.append("%s fields %s != baseline %s"
                         % (name, " ".join(fields), " ".join(want)))
        if os.path.basename(unit.rel) != name + ".h.ct":
            fails.append("%s is not the main type of %s" % (name, unit.rel))

    # 2. Module ownership did not move: the same module.toml still says
    #    `module = "grammar"` and owns / types the three units.
    toml = os.path.join(root, "selfhost", "ct-ast", "frontend", "parse",
                        "module.toml")
    if not os.path.isfile(toml):
        fails.append("frontend/parse/module.toml is missing")
    else:
        with open(toml, encoding="utf-8") as fh:
            text = fh.read()
        if not re.search(r'^module\s*=\s*"grammar"', text, re.M):
            fails.append("frontend/parse/module.toml is no longer module grammar")
        owns = re.search(r"^owns\s*=\s*\[(.*?)\]", text, re.M | re.S)
        types = re.search(r"^types\s*=\s*\[(.*?)\]", text, re.M | re.S)
        own_set = re.findall(r'"([^"]+)"', owns.group(1)) if owns else []
        type_set = re.findall(r'"([^"]+)"', types.group(1)) if types else []
        for unit in NEW_UNITS:
            if unit not in own_set:
                fails.append("module.toml does not own %s" % unit)
        for name in NEW_TYPES:
            if name not in type_set:
                fails.append("module.toml does not declare type %s" % name)

    # 3. The hosts embed the records; their old field lists are gone, and the
    #    entry functions exist.
    tp_unit, tp_fields = find_struct(units, "ct_ExprTypeParse")
    cc_unit, cc_fields = find_struct(units, "ct_ExprCallCheck")
    ex_unit, ex_fields = find_struct(units, "Expr")
    if tp_unit is None or cc_unit is None or ex_unit is None:
        fails.append("a grammar host (ct_ExprTypeParse/ct_ExprCallCheck/Expr) is gone")
    else:
        if sorted(tp_fields) != ["e", "spelling"] and \
                sorted(tp_fields) != ["e", "spelling", "type_spelling"]:
            fails.append("ct_ExprTypeParse fields %s != [e, spelling]"
                         % " ".join(tp_fields))
        if not embeds(tp_unit, "ct_ExprTypeParse", "TypeSpelling", "spelling"):
            fails.append("ct_ExprTypeParse does not embed `struct TypeSpelling spelling`")
        if sorted(cc_fields) != ["e", "site"] and \
                sorted(cc_fields) != ["e", "site", "call_site"]:
            fails.append("ct_ExprCallCheck fields %s != [e, site]" % " ".join(cc_fields))
        if not embeds(cc_unit, "ct_ExprCallCheck", "CallSite", "site"):
            fails.append("ct_ExprCallCheck does not embed `struct CallSite site`")
        if "prec" not in ex_fields:
            fails.append("Expr does not embed `struct PrecedenceChain prec`")
        elif not embeds(ex_unit, "Expr", "PrecedenceChain", "prec"):
            fails.append("Expr.prec is not a `struct PrecedenceChain`")
        if "depth" in ex_fields:
            fails.append("Expr still carries the bare `int depth`")

        for name, rec in (("expr_type_spelling", "TypeSpelling"),
                          ("expr_call_site", "CallSite"),
                          ("expr_prec", "PrecedenceChain")):
            if not has_entry(units, name, rec):
                fails.append("%s entry is missing" % name)

    # 4. No consumer reads the old host fields directly any more.
    hits = field_reads(units, "type_parse", TYPE_FIELDS)
    if hits:
        fails.append("%d direct type_parse field reads remain (e.g. %s)"
                     % (len(hits), hits[0]))
    hits = field_reads(units, "call_check", CALL_FIELDS)
    if hits:
        fails.append("%d direct call_check field reads remain (e.g. %s)"
                     % (len(hits), hits[0]))
    depth = []
    for u in units:
        if "/parse/" not in u.rel.replace(os.sep, "/"):
            continue
        for m in re.finditer(r"self\s*->\s*depth\b(?![.\w])", u.code):
            line = u.code.splitlines()[u.code.count("\n", 0, m.start())]
            if re.match(r"\s*int\s+depth\s*;", line):
                continue
            depth.append("%s: self->depth" % u.rel)
    if depth:
        fails.append("%d bare precedence-depth reads remain (e.g. %s)"
                     % (len(depth), depth[0]))

    if fails:
        for f in fails:
            print("check_grammar_types: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_grammar_types: ok (TypeSpelling %d, CallSite %d, "
          "PrecedenceChain %d in grammar; 3 hosts embed; 0 direct reads)"
          % (len(TYPE_FIELDS), len(CALL_FIELDS), len(PREC_FIELDS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
