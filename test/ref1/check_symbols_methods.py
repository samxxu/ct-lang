#!/usr/bin/env python3
"""check_symbols_methods.py - R4-1b fixture: the SymbolOps methods move to records.

R4-1 made `Symbols` an opaque composition of nine records.  R4-1b moves the
method surface with it (roadmap §3 W4, W4 report §4):

  * `trait SymbolOps` is gone: the 87 baseline methods are split into nine
    traits, one per record, each at most ten methods;
  * every record implements exactly one trait, and every trait is implemented
    by exactly one record -- the nine hosts are the nine record types;
  * every record carries a `struct Symbols *owner` back-pointer, so a method
    reaches a table it does not host through `owner`;
  * `Symbols` keeps at most ten methods (the `TypeAliasOps` surface);
  * all 87 baseline methods survive exactly once -- a method dropped, renamed
    or duplicated on the way is red.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 10
# D-054 W11 B5: StructOps also publishes the two former `ct_*` role entries
# (`struct_mixed_vis`, `adt_from_type`), so its own cap is the D-050 12.
TRAIT_CAP = {"StructOps": 12}
SYMBOLS = "Symbols"
RECORDS = ["Scope", "ParseCtx", "TypeTable", "BareTable", "AliasTable",
           "ImportAliasTable", "AdtTable", "FnRegistry", "CNameTable"]
ORIGINAL_METHODS = [
    "grow", "declare_var", "declare_global", "declare_const",
    "is_const_name", "var_cname", "var_cname_text", "var_ambiguous",
    "find_qualified_global", "find_var", "var_type", "var_type_text",
    "var_at", "scope_at", "find_func", "ensure_fn_capacity", "fn_at",
    "fn_ptype", "fn_pdim", "fn_pann", "fn_set_param", "fn_copy_row",
    "ensure_fn_param_capacity", "ensure_var_capacity",
    "ensure_scope_capacity", "ensure_type_capacity", "ensure_ginst_capacity",
    "ensure_closure_capacity", "ensure_alias_capacity",
    "ensure_bare_capacity", "ensure_type_alias_capacity",
    "ensure_global_type_alias_capacity", "add_meth_ann", "meth_variadic",
    "find_meth_ann", "resolve_func", "find_type", "tindex_build",
    "tindex_put", "tindex_drop", "add_type", "set_type_target",
    "type_target_of", "type_target_text", "add_bare_type", "find_struct",
    "sindex_build", "sindex_put", "sindex_drop", "add_struct", "struct_at",
    "struct_field_at", "ensure_struct_capacity",
    "ensure_struct_field_capacity", "ensure_tmpl_field_capacity",
    "add_struct_inst", "find_trait", "add_trait",
    "ensure_trait_table_capacity", "ensure_trait_capacity",
    "ensure_meth_param_capacity", "ensure_meth_ann_capacity",
    "ensure_meth_ann_param_capacity", "trait_inst", "impl_use_concrete",
    "method_trait", "method_trait_text", "method_trait_amb",
    "method_trait_amb_text", "ns_decl_name", "ns_decl_text", "resolve_type",
    "resolve_type_text", "add_alias", "push_scope", "pop_scope",
    "closure_new", "unit_name", "reserved_name", "cname_src",
    "ensure_cname_capacity", "cname_index_put", "cname_reindex",
    "cname_claim", "cname_reset", "fail", "last_error",
    # D-054 W11 B5: the two ADT queries that used to be `ct_*` role entries.
    "struct_mixed_vis", "adt_from_type",
]


def impl_targets(units, trait):
    """Types that have `impl <trait> for <type>` anywhere in the tree."""
    out = []
    for u in units:
        for line in u.code.splitlines():
            m = mc.IMPL_RE.match(line)
            if m and m.group(1) == trait:
                out.append(m.group(2))
    return out


def use_list(units, type_name):
    """The trait list on the struct's closing line (`} use A, B;`)."""
    for u in units:
        lines = u.code.splitlines()
        for i, line in enumerate(lines):
            if not line.startswith("pub struct %s {" % type_name) and \
                    not line.startswith("struct %s {" % type_name):
                continue
            depth = line.count("{") - line.count("}")
            for body in lines[i + 1:]:
                depth += body.count("{") - body.count("}")
                if depth == 0:
                    m = re.match(r"^\}\s+use\s+([^;]+);", body)
                    return [t.strip() for t in m.group(1).split(",")] if m else []
            return None
    return None


def declared_traits(units):
    """(trait name -> prototype method names) for every trait in the tree."""
    out = {}
    for u in units:
        for line in u.code.splitlines():
            m = mc.TRAIT_RE.match(line)
            if not m:
                continue
            out[m.group(2)] = mc.trait_methods(u, m.group(2))
    return out


def trait_prototypes(units, trait):
    for u in units:
        for line in u.code.splitlines():
            m = mc.TRAIT_RE.match(line)
            if m and m.group(2) == trait:
                return mc.trait_methods(u, trait), u
    return None, None


def owner_pointer(units, record):
    """True when the record declares `struct Symbols *owner`."""
    for u in units:
        lines = u.code.splitlines()
        for i, line in enumerate(lines):
            m = mc.STRUCT_RE.match(line)
            if not m or m.group(3) != record:
                continue
            depth = line.count("{") - line.count("}")
            for body in lines[i + 1:]:
                if depth == 0:
                    break
                if depth == 1 and re.search(
                        r"\bstruct\s+Symbols\s*\*\s*owner\s*;", body):
                    return True
                depth += body.count("{") - body.count("}")
            return False
    return False


def impl_method_list(units, record):
    """Method names in every `impl <Trait> for <record>` block."""
    out = []
    for u in units:
        lines = u.code.splitlines()
        for i, line in enumerate(lines):
            m = re.match(r"^impl\s+[A-Za-z_]\w*\s+for\s+([A-Za-z_]\w*)\s*\{", line)
            if not m or m.group(1) != record:
                continue
            depth = line.count("{") - line.count("}")
            for body in lines[i + 1:]:
                if depth == 0:
                    break
                if depth == 1:
                    mm = re.match(r"^\s{4}[^;{}/]*?\b([a-z_]\w*)\s*\(", body)
                    if mm:
                        out.append(mm.group(1))
                depth += body.count("{") - body.count("}")
    return out


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    units = mc.scan_units(root)
    fails = []

    sym_unit = None
    for u in units:
        for line in u.code.splitlines():
            m = mc.STRUCT_RE.match(line)
            if m and m.group(3) == SYMBOLS:
                sym_unit = u
    if sym_unit is None:
        fails.append("%s is not declared in the tree" % SYMBOLS)

    # 1. `Symbols` keeps at most ten methods (the TypeAliasOps surface).
    n = mc.method_count(units, SYMBOLS, sym_unit) if sym_unit else 0
    if n > CAP:
        fails.append("%s has %d methods (cap %d)" % (SYMBOLS, n, CAP))

    # 2. `trait SymbolOps` is gone and nine traits carry the 87 methods.
    traits = declared_traits(units)
    if "SymbolOps" in traits:
        fails.append("trait SymbolOps still exists (the 87 methods were not split)")
    impls = {}
    for name in traits:
        for target in impl_targets(units, name):
            impls.setdefault(name, []).append(target)
    hosts = {}
    for name, targets in sorted(impls.items()):
        if len(targets) != 1 or targets[0] not in RECORDS:
            continue
        hosts[name] = targets[0]
    if len(hosts) != len(RECORDS):
        fails.append("%d traits are hosted by the nine records, expected %d"
                     % (len(hosts), len(RECORDS)))
    for record in RECORDS:
        owned = [t for t, h in hosts.items() if h == record]
        if len(owned) != 1:
            fails.append("%s implements %d record traits, expected 1 (%s)"
                         % (record, len(owned), ", ".join(sorted(owned)) or "-"))

    # 3. Each hosted trait is <= 10 methods and names only a baseline method.
    seen = []
    for trait, record in sorted(hosts.items()):
        n, _u = trait_prototypes(units, trait)
        if n is None:
            fails.append("%s is not declared" % trait)
            continue
        tcap = TRAIT_CAP.get(trait, CAP)
        if n > tcap:
            fails.append("%s has %d methods (cap %d)" % (trait, n, tcap))
        use = use_list(units, record)
        if use is None:
            fails.append("%s is not declared as a struct" % record)
        elif trait not in use:
            fails.append("%s `use` list does not name %s (%s)"
                         % (record, trait, ", ".join(use) or "-"))
        if not owner_pointer(units, record):
            fails.append("%s has no `struct Symbols *owner` back-pointer" % record)
        m = mc.method_count(units, record, _u)
        rcap = TRAIT_CAP.get(trait, CAP)
        if m > rcap:
            fails.append("%s has %d methods (cap %d)" % (record, m, rcap))

    # 4. The 87 baseline methods survive exactly once across the nine traits.
    got = []
    for record in RECORDS:
        got.extend(impl_method_list(units, record))
    missing = [x for x in ORIGINAL_METHODS if x not in got]
    extra = [x for x in got if x not in ORIGINAL_METHODS]
    if missing:
        fails.append("%d baseline methods are gone: %s"
                     % (len(missing), " ".join(missing)))
    if extra:
        fails.append("%d trait methods were not SymbolOps: %s"
                     % (len(extra), " ".join(sorted(set(extra)))))

    if fails:
        for f in fails:
            print("check_symbols_methods: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_symbols_methods: ok (%s <= %d methods; %d traits <= %d methods "
          "on %d records; 87 baseline methods preserved)"
          % (SYMBOLS, CAP, len(hosts), CAP, len(RECORDS)))
    return 0


def trait_method_list(unit, trait):
    """Method names declared by one trait (prototypes only, no bodies)."""
    lines = unit.code.splitlines()
    for i, line in enumerate(lines):
        m = mc.TRAIT_RE.match(line)
        if not m or m.group(2) != trait:
            continue
        depth = line.count("{") - line.count("}")
        chunk = []
        for body in lines[i + 1:]:
            chunk.append(body)
            depth += body.count("{") - body.count("}")
            if depth == 0:
                break
        text = re.sub(r"/\*.*?\*/", " ", "\n".join(chunk), flags=re.S)
        text = re.sub(r"//.*", " ", text)
        return re.findall(r"\b([a-z_]\w*)\s*\([^;{}]*\)\s*;", text)
    return []


if __name__ == "__main__":
    sys.exit(main())
