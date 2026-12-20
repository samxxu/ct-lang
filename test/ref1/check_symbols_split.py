#!/usr/bin/env python3
"""check_symbols_split.py - R4-1 fixture: `Symbols` is split into tables.

The W3 baseline `pub struct Symbols` has 60 fields and 89 methods.  R4-1
(roadmap §2.3 / §3) splits it into a `Scope` plus one record per table
(types, bare types, aliases, import aliases, ADT/traits, functions, C names)
and a parse-context record, so that:

  * `Symbols` itself is opaque (`struct Symbols`, no `pub`) with <= 15 fields;
  * every split record is <= 15 fields;
  * all 60 baseline leaf fields survive exactly once across the split -- a
    field dropped or duplicated on the way is red;
  * no unit outside `symbols` reads a `Symbols` field through `sym->`
    (the fields are private now; consumers ask through the `sym_*_of` entries).

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 15
SYMBOLS = "Symbols"
TABLES = ["Scope", "ParseCtx", "TypeTable", "BareTable", "AliasTable",
          "ImportAliasTable", "AdtTable", "FnRegistry", "CNameTable"]
# The composition links `Symbols` keeps after the split: link field -> record.
LINKS = {"scope": "Scope", "ctx": "ParseCtx", "types": "TypeTable",
         "bares": "BareTable", "aliases": "AliasTable",
         "imports": "ImportAliasTable", "adt": "AdtTable",
         "fns": "FnRegistry", "cnames": "CNameTable",
         # D-054 W10: the four build-wide registries are host-owned, so the
         # composition gains one link to the Registries block.
         "registries": "Registries",
         # D-054 W11 B4: the alias-export session (TypeAliasOps host).
         "alias_export": "AliasExport"}
# D-054 W10 records: their own rows/nrows/cap fields are not part of the R4-1
# 60-field preservation set; each one carries the standard owner back-pointer.
W10_RECORDS = ["TmplReg", "InstReg", "ImplReg", "AdtReg"]

ORIGINAL_FIELDS = [
    "ftab", "nfunc", "atomic_used", "nfunc_base", "ginsts", "nginsts",
    "ginstcap", "vtab", "nvar", "sstack", "nscope", "types", "ntype",
    "tindex", "tindexcap", "typecap", "builtin_tmpl_hi", "traits", "ntraits",
    "traitscap", "stab", "nstructs", "nstruct_inst", "sindex", "sindexcap",
    "closures", "nclosure", "closurecap", "meth", "methcap", "nmeth",
    "bares", "ntb", "tbcap", "ns", "ns_src", "cur_unit", "cur_unit_is_hdr",
    "cnames", "ncname", "cnamecap", "cindex", "cindexcap", "path", "aliases",
    "nalias", "aliascap", "taliases", "ntalias", "taliascap", "tachain",
    "ntachain", "gtaliases", "ngtalias", "gtaliascap", "alias_decl",
    "self_mode", "ret_type", "trait_default", "errmsg",
]


def struct_fields(unit, name):
    """Declared field names of one struct, using module_check's own scanner."""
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
        fields = struct_fields(u, name)
        if fields or any(mc.STRUCT_RE.match(line) and
                         mc.STRUCT_RE.match(line).group(3) == name
                         for line in u.code.splitlines()):
            return u, fields
    return None, None


def is_pub(unit, name):
    for line in unit.code.splitlines():
        m = mc.STRUCT_RE.match(line)
        if m and m.group(3) == name:
            return bool(m.group(1))
    return False


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    units = mc.scan_units(root)
    fails = []

    sym_unit, sym_fields = find_struct(units, SYMBOLS)
    if sym_unit is None:
        fails.append("%s is not declared in the tree" % SYMBOLS)
    else:
        if is_pub(sym_unit, SYMBOLS):
            fails.append("%s is still `pub struct` (fields exported)" % SYMBOLS)
        if len(sym_fields) > CAP:
            fails.append("%s has %d fields (cap %d)"
                         % (SYMBOLS, len(sym_fields), CAP))
        # The split is a composition, not a rename: every link must point at
        # its record, or `Symbols` is still carrying the fields itself.
        for link, tname in LINKS.items():
            if link not in sym_fields:
                fails.append("%s has no `%s` link to %s"
                             % (SYMBOLS, link, tname))
                continue
            pat = re.compile(r"\bstruct\s+%s\s+%s\b"
                             % (re.escape(tname), re.escape(link)))
            if not pat.search(sym_unit.code):
                fails.append("%s.%s is not a `struct %s`"
                             % (SYMBOLS, link, tname))
        extra_links = [n for n in sym_fields if n not in LINKS]
        if extra_links:
            fails.append("%s keeps non-link fields: %s"
                         % (SYMBOLS, " ".join(extra_links)))

    have = []
    for name in TABLES:
        unit, fields = find_struct(units, name)
        if unit is None:
            fails.append("%s is not declared in the tree" % name)
            continue
        if len(fields) > CAP:
            fails.append("%s has %d fields (cap %d)"
                         % (name, len(fields), CAP))
        have.extend(fields)

    # R4-1b: each record gains one `struct Symbols *owner` back-pointer.  It
    # is not a baseline leaf field, so it is checked as one per record rather
    # than as part of the 60-field preservation set.
    n_owner = have.count("owner")
    for name in W10_RECORDS:
        unit, fields = find_struct(units, name)
        if unit is None:
            fails.append("%s is not declared in the tree" % name)
            continue
        for f in ("owner", "rows", "nrows", "cap"):
            if f not in fields:
                fails.append("%s is missing `%s`" % (name, f))
        n_owner += fields.count("owner")
    if n_owner != len(TABLES) + len(W10_RECORDS):
        fails.append("%d `owner` back-pointers, expected %d"
                     % (n_owner, len(TABLES) + len(W10_RECORDS)))
    dup = sorted({n for n in have if have.count(n) > 1 and n != "owner"})
    if dup:
        fails.append("fields declared more than once: %s" % " ".join(dup))
    missing = [n for n in ORIGINAL_FIELDS if n not in have]
    if missing:
        fails.append("%d original Symbols fields are gone: %s"
                     % (len(missing), " ".join(missing)))
    extra = [n for n in have if n not in ORIGINAL_FIELDS and n not in ("owner", "regs")]
    if extra:
        fails.append("%d fields were not in the baseline Symbols: %s"
                     % (len(extra), " ".join(extra)))

    # Cross-unit consumers must not reach a private field any more.
    sym_re = re.compile(r"(?:\b[A-Za-z_]\w*(?:->\w+)*)?sym->([A-Za-z_]\w*)")
    field_set = set(ORIGINAL_FIELDS)
    direct = []
    for u in units:
        if u.dir == "symbols" or u.rel.endswith(
                os.path.join("symbols", "Symbols.type.ct")):
            continue
        for m in sym_re.finditer(u.code):
            # REF-3c O7.6: `sym->scope()` is the methodized accessor, not a
            # field read; only a bare `sym-><field>` is a direct access.
            if u.code[m.end():].lstrip().startswith("("):
                continue
            if m.group(1) in field_set:
                direct.append("%s: sym->%s" % (u.rel, m.group(1)))
    if direct:
        fails.append("%d cross-unit Symbols field reads remain (e.g. %s)"
                     % (len(direct), direct[0]))

    if fails:
        for f in fails:
            print("check_symbols_split: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_symbols_split: ok (Symbols opaque, %d fields; %d tables <= %d "
          "fields; %d leaf fields preserved; 0 cross-unit field reads)"
          % (len(sym_fields), len(TABLES), CAP, len(ORIGINAL_FIELDS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
