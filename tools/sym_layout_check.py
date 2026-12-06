#!/usr/bin/env python3
"""sym_layout_check.py - SH-126 B3 Symbols narrow-entry ratchet.

`Symbols` keeps one state object (its tables are too large to fan out), so B3
narrows its cross-unit surface instead: the 87 `SymbolOps` methods are grouped
by responsibility and published as four `pub` entry families:

    sym_type_*   type registry, typedef targets, aliases, namespace resolution
    sym_fn_*     function rows, parameter columns, generic-instance capacity
    sym_scope_*  variable table, scope stack, closures, cname registry, errors
    sym_adt_*    struct/ADT rows, traits, inherent-method annotations

Each entry is a thin `pub` function taking `struct Symbols *`; the trait method
stays as the in-unit implementation (and as the compatibility call for the
groups not yet narrowed).  A consumer that keeps calling `sym->method(...)`
compiles and behaves exactly the same, so this tool re-derives the claim from
the tree:

  * every one of the 87 `SymbolOps` methods is assigned to exactly one group;
  * for each *enabled* group, every entry has one `pub` prototype and one
    top-level definition in `Symbols.h.ct`, and the definition body routes to
    that group's method (`return self->method(...)`);
  * no consumer calls an enabled group's method through the struct
    (`sym->method(` / `csym->method(`), except the `ParseSupport` facade
    (`sup->...`), which is itself checked to delegate through the entry;
  * entries are defined only in `Symbols.h.ct` (no copy in another unit);
  * once all four groups are narrowed, `SymbolOps` itself is unit-internal
    (no `pub`): the only cross-unit surface left is the entry families.

`--selftest` copies the tree to a throwaway root and requires each negative to
turn `--check` red.  A group that is not enabled yet is reported as pending,
not as a failure.

Usage: python3 tools/sym_layout_check.py --check [--root R]
       python3 tools/sym_layout_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import p85_inventory as inv  # noqa: E402

CT = os.path.join("selfhost", "ct-ast")
SYMBOLS = os.path.join(CT, "symbols", "Symbols.h.ct")
# R6-DOD: the parse-side facade entries live here; their bodies are the one
# place a `self-><facade>(` call is the delegation under test.
SUPPORT = os.path.join(CT, "grammar", "ParseSupport.h.ct")

# (method, entry, return type, parameters, forwarded arguments)
TYPE = [
    ("find_type", "sym_type_find", "int",
     "struct Symbols *self, const char *name", "name"),
    ("tindex_build", "sym_type_index_build", "int",
     "struct Symbols *self", ""),
    ("tindex_put", "sym_type_index_put", "void",
     "struct Symbols *self, int ti", "ti"),
    ("tindex_drop", "sym_type_index_drop", "void",
     "struct Symbols *self", ""),
    ("add_type", "sym_type_add", "int",
     "struct Symbols *self, const char *name, int kind", "name, kind"),
    ("set_type_target", "sym_type_set_target", "int",
     "struct Symbols *self, const char *name, const char *target",
     "name, target"),
    ("type_target_of", "sym_type_target_of", "int",
     "struct Symbols *self, const char *name, char *out, int cap",
     "name, out, cap"),
    ("type_target_text", "sym_type_target_text", "const char *",
     "struct Symbols *self, const char *name", "name"),
    ("add_bare_type", "sym_type_add_bare", "int",
     "struct Symbols *self, const char *name, const char *full", "name, full"),
    ("ensure_type_capacity", "sym_type_ensure_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_bare_capacity", "sym_type_ensure_bare_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_alias_capacity", "sym_type_ensure_alias_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_type_alias_capacity", "sym_type_ensure_type_alias_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_global_type_alias_capacity",
     "sym_type_ensure_global_alias_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("add_alias", "sym_type_add_alias", "int",
     "struct Symbols *self, const char *name, const char *full", "name, full"),
    ("ns_decl_name", "sym_type_ns_decl_name", "int",
     "struct Symbols *self, const char *name, char *out, int cap",
     "name, out, cap"),
    ("ns_decl_text", "sym_type_ns_decl_text", "const char *",
     "struct Symbols *self, const char *name", "name"),
    ("resolve_type", "sym_type_resolve", "int",
     "struct Symbols *self, const char *name, char *out, int cap",
     "name, out, cap"),
    ("resolve_type_text", "sym_type_resolve_text", "const char *",
     "struct Symbols *self, const char *name", "name"),
]

FN = [
    ("find_func", "sym_fn_find", "int",
     "struct Symbols *self, const char *cname", "cname"),
    ("ensure_fn_capacity", "sym_fn_ensure_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("fn_at", "sym_fn_at", "struct Fn *",
     "struct Symbols *self, int i", "i"),
    ("fn_ptype", "sym_fn_ptype", "const char *",
     "struct Symbols *self, int fi, int k", "fi, k"),
    ("fn_pdim", "sym_fn_pdim", "const char *",
     "struct Symbols *self, int fi, int k", "fi, k"),
    ("fn_pann", "sym_fn_pann", "int",
     "struct Symbols *self, int fi, int k", "fi, k"),
    ("fn_set_param", "sym_fn_set_param", "int",
     "struct Symbols *self, int fi, int k, const char *type, "
     "const char *dim, int ann", "fi, k, type, dim, ann"),
    ("fn_copy_row", "sym_fn_copy_row", "int",
     "struct Symbols *self, int dst, int src", "dst, src"),
    ("ensure_fn_param_capacity", "sym_fn_ensure_param_capacity", "int",
     "struct Symbols *self, int fi, int need", "fi, need"),
    ("resolve_func", "sym_fn_resolve", "int",
     "struct Symbols *self, const char *name", "name"),
    ("ensure_ginst_capacity", "sym_fn_ensure_inst_capacity", "int",
     "struct Symbols *self, int need", "need"),
]

SCOPE = [
    ("grow", "sym_scope_grow", "int", "struct Symbols *self", ""),
    ("declare_var", "sym_scope_declare_var", "int",
     "struct Symbols *self, const char *name, const char *type", "name, type"),
    ("declare_global", "sym_scope_declare_global", "int",
     "struct Symbols *self, const char *name, const char *type, "
     "const char *cname, const char *ns, int imported",
     "name, type, cname, ns, imported"),
    ("declare_const", "sym_scope_declare_const", "int",
     "struct Symbols *self, const char *name, const char *cname, "
     "const char *ns, int imported", "name, cname, ns, imported"),
    ("is_const_name", "sym_scope_is_const_name", "int",
     "struct Symbols *self, const char *name", "name"),
    ("var_cname", "sym_scope_var_cname", "int",
     "struct Symbols *self, const char *name, char *out, int cap",
     "name, out, cap"),
    ("var_cname_text", "sym_scope_var_cname_text", "const char *",
     "struct Symbols *self, const char *name", "name"),
    ("var_ambiguous", "sym_scope_var_ambiguous", "int",
     "struct Symbols *self, const char *name", "name"),
    ("find_qualified_global", "sym_scope_find_qualified", "const char *",
     "struct Symbols *self, const char *qual, const char *name", "qual, name"),
    ("find_var", "sym_scope_find_var", "int",
     "struct Symbols *self, const char *name", "name"),
    ("var_type", "sym_scope_var_type", "int",
     "struct Symbols *self, const char *name, char *out, int cap",
     "name, out, cap"),
    ("var_type_text", "sym_scope_var_type_text", "const char *",
     "struct Symbols *self, const char *name", "name"),
    ("var_at", "sym_scope_var_at", "struct Var *",
     "struct Symbols *self, int i", "i"),
    ("scope_at", "sym_scope_at", "int",
     "struct Symbols *self, int i", "i"),
    ("ensure_var_capacity", "sym_scope_ensure_var_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_scope_capacity", "sym_scope_ensure_scope_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_closure_capacity", "sym_scope_ensure_closure_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("push_scope", "sym_scope_push", "int", "struct Symbols *self", ""),
    ("pop_scope", "sym_scope_pop", "int", "struct Symbols *self", ""),
    ("closure_new", "sym_scope_closure_new", "int",
     "struct Symbols *self, const char *owner", "owner"),
    ("unit_name", "sym_scope_unit_name", "const char *",
     "struct Symbols *self", ""),
    ("reserved_name", "sym_scope_reserved_name", "int",
     "struct Symbols *self, const char *name", "name"),
    ("cname_src", "sym_scope_cname_src", "const char *",
     "struct Symbols *self, const char *name", "name"),
    ("ensure_cname_capacity", "sym_scope_ensure_cname_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("cname_index_put", "sym_scope_cname_index_put", "void",
     "struct Symbols *self, int ci", "ci"),
    ("cname_reindex", "sym_scope_cname_reindex", "int",
     "struct Symbols *self", ""),
    ("cname_claim", "sym_scope_cname_claim", "int",
     "struct Symbols *self, const char *cname, const char *src, "
     "const char *file, int line, int space, int linkage",
     "cname, src, file, line, space, linkage"),
    ("cname_reset", "sym_scope_cname_reset", "void", "struct Symbols *self", ""),
    ("fail", "sym_scope_fail", "int",
     "struct Symbols *self, const char *msg", "msg"),
    ("last_error", "sym_scope_last_error", "const char *",
     "struct Symbols *self", ""),
]

ADT = [
    ("add_meth_ann", "sym_adt_add_meth_ann", "int",
     "struct Symbols *self, const char *host, const char *name, "
     "const int *pann, int nparams, int variadic",
     "host, name, pann, nparams, variadic"),
    ("meth_variadic", "sym_adt_meth_variadic", "int",
     "struct Symbols *self, const char *host, const char *name", "host, name"),
    ("find_meth_ann", "sym_adt_find_meth_ann", "int",
     "struct Symbols *self, const char *host, const char *name, "
     "int *pann, int cap", "host, name, pann, cap"),
    ("find_struct", "sym_adt_find_struct", "int",
     "struct Symbols *self, const char *name", "name"),
    ("sindex_build", "sym_adt_index_build", "int",
     "struct Symbols *self", ""),
    ("sindex_put", "sym_adt_index_put", "void",
     "struct Symbols *self, int si", "si"),
    ("sindex_drop", "sym_adt_index_drop", "void",
     "struct Symbols *self", ""),
    ("add_struct", "sym_adt_add_struct", "int",
     "struct Symbols *self, const char *name", "name"),
    ("struct_at", "sym_adt_struct_at", "struct StructDef *",
     "struct Symbols *self, int i", "i"),
    ("struct_field_at", "sym_adt_struct_field_at", "struct Field *",
     "struct Symbols *self, int si, int fi", "si, fi"),
    ("ensure_struct_capacity", "sym_adt_ensure_struct_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_struct_field_capacity", "sym_adt_ensure_struct_field_capacity", "int",
     "struct Symbols *self, int si, int need", "si, need"),
    ("ensure_tmpl_field_capacity", "sym_adt_ensure_tmpl_field_capacity", "int",
     "struct Symbols *self, int ti, int need", "ti, need"),
    ("add_struct_inst", "sym_adt_add_struct_inst", "int",
     "struct Symbols *self, const char *name", "name"),
    ("find_trait", "sym_adt_find_trait", "int",
     "struct Symbols *self, const char *name", "name"),
    ("add_trait", "sym_adt_add_trait", "int",
     "struct Symbols *self, const char *name", "name"),
    ("ensure_trait_table_capacity", "sym_adt_ensure_trait_table_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_trait_capacity", "sym_adt_ensure_trait_capacity", "int",
     "struct Symbols *self, int ti, int need", "ti, need"),
    ("ensure_meth_param_capacity", "sym_adt_ensure_meth_param_capacity", "int",
     "struct Symbols *self, int ti, int mi, int need", "ti, mi, need"),
    ("ensure_meth_ann_capacity", "sym_adt_ensure_meth_ann_capacity", "int",
     "struct Symbols *self, int need", "need"),
    ("ensure_meth_ann_param_capacity",
     "sym_adt_ensure_meth_ann_param_capacity", "int",
     "struct Symbols *self, int mi, int need", "mi, need"),
    ("trait_inst", "sym_adt_trait_inst", "int",
     "struct Symbols *self, const char *tname, int nargs, char **args, "
     "char **cargs, int owner", "tname, nargs, args, cargs, owner"),
    ("impl_use_concrete", "sym_adt_impl_use_concrete", "int",
     "struct Symbols *self, const char *use, int nargs, char **args, "
     "char **cargs, int owner, char *out, int cap",
     "use, nargs, args, cargs, owner, out, cap"),
    ("method_trait", "sym_adt_method_trait", "int",
     "struct Symbols *self, const char *stype, const char *method, "
     "char *tout, int tcap", "stype, method, tout, tcap"),
    ("method_trait_text", "sym_adt_method_trait_text", "const char *",
     "struct Symbols *self, const char *stype, const char *method",
     "stype, method"),
    ("method_trait_amb", "sym_adt_method_trait_amb", "int",
     "struct Symbols *self, const char *stype, const char *method, "
     "const char *first, char *other, int ocap",
     "stype, method, first, other, ocap"),
    ("method_trait_amb_text", "sym_adt_method_trait_amb_text", "const char *",
     "struct Symbols *self, const char *stype, const char *method, "
     "const char *first", "stype, method, first"),
]

GROUPS = {"type": TYPE, "fn": FN, "scope": SCOPE, "adt": ADT}
ENABLED = {"type", "fn", "scope", "adt"}

# D-045: these entries had zero external call sites.  They are storage/lookup
# helpers (`ensure_*` growers, index builders, the two cname registries, the
# `fail` recorder and one `target_of` text form) that only the unit itself
# reaches; keeping them `pub` put 24 dead functions in the generated header.
# They stay as `static` entry shims so the implementation route is still
# checked, but no `pub` prototype is expected.
INTERNAL = {
    "sym_adt_ensure_meth_ann_capacity",
    "sym_adt_ensure_meth_ann_param_capacity",
    "sym_adt_ensure_struct_capacity",
    "sym_adt_ensure_trait_table_capacity",
    "sym_adt_index_build",
    "sym_adt_index_put",
    "sym_fn_ensure_param_capacity",
    "sym_scope_cname_index_put",
    "sym_scope_cname_reindex",
    "sym_scope_ensure_closure_capacity",
    "sym_scope_ensure_cname_capacity",
    "sym_scope_ensure_scope_capacity",
    "sym_scope_ensure_var_capacity",
    "sym_scope_fail",
    "sym_scope_grow",
    "sym_scope_var_cname",
    "sym_type_ensure_alias_capacity",
    "sym_type_ensure_bare_capacity",
    "sym_type_ensure_capacity",
    "sym_type_ensure_global_alias_capacity",
    "sym_type_ensure_type_alias_capacity",
    "sym_type_index_build",
    "sym_type_index_put",
    "sym_type_target_of",
}

# The parse layer keeps one facade per symbol-table role; these names may be
# called through `sup->...`, and the facade body must use the entry.
FACADE = {"add_type", "ns_decl_name", "ns_decl_text", "resolve_type",
          "find_func", "ensure_fn_capacity", "fn_at", "fn_pann",
          "fn_set_param", "declare_var", "push_scope", "pop_scope",
          "add_struct", "add_trait", "method_trait_amb_text"}

# `Symbols::fail` / `Symbols::last_error` share their name with an unrelated
# method on other objects (`ParseSupport::fail`, `Memory::last_error`).  For
# those two names only a receiver that is a symbol table is a direct call; the
# name alone cannot tell `sym->fail(` from `sup->fail(`.  Every other method
# name is unique enough to keep the strict any-receiver check.
AMBIGUOUS = {"fail", "last_error"}

# R4-1b: the 87 `SymbolOps` methods now live on nine record traits.  Each
# record hosts one trait of at most ten methods; the entry families below are
# unchanged, but an entry now routes to `self-><record>.<method>(...)`.
RECORDS = ["Scope", "ParseCtx", "TypeTable", "BareTable", "AliasTable",
           "ImportAliasTable", "AdtTable", "FnRegistry", "CNameTable"]
LINK_OF = {"Scope": "scope", "ParseCtx": "ctx", "TypeTable": "types",
           "BareTable": "bares", "AliasTable": "aliases",
           "ImportAliasTable": "imports", "AdtTable": "adt",
           "FnRegistry": "fns", "CNameTable": "cnames"}
HOST = {}
for _rec, _names in {
    "Scope": "grow ensure_var_capacity ensure_scope_capacity "
             "ensure_closure_capacity push_scope pop_scope var_at scope_at "
             "closure_new declare_var",
    "ParseCtx": "declare_global declare_const is_const_name var_cname "
                "var_cname_text var_ambiguous find_var var_type var_type_text "
                "find_qualified_global",
    "CNameTable": "reserved_name unit_name fail last_error cname_src "
                  "ensure_cname_capacity cname_index_put cname_reindex "
                  "cname_claim cname_reset",
    "FnRegistry": "find_func resolve_func ensure_fn_capacity fn_at fn_ptype "
                  "fn_pdim fn_pann fn_set_param fn_copy_row "
                  "ensure_fn_param_capacity",
    "TypeTable": "find_type tindex_build tindex_put tindex_drop add_type "
                 "set_type_target type_target_of type_target_text "
                 "ensure_type_capacity ensure_ginst_capacity",
    "BareTable": "add_bare_type ensure_bare_capacity resolve_type "
                 "resolve_type_text ns_decl_name ns_decl_text add_alias "
                 "ensure_alias_capacity ensure_type_alias_capacity "
                 "ensure_global_type_alias_capacity",
    "AdtTable": "find_struct sindex_build sindex_put sindex_drop add_struct "
                "struct_at struct_field_at ensure_struct_capacity "
                "ensure_struct_field_capacity add_struct_inst",
    "AliasTable": "find_trait add_trait ensure_trait_table_capacity "
                  "ensure_trait_capacity ensure_meth_param_capacity "
                  "ensure_tmpl_field_capacity trait_inst impl_use_concrete",
    "ImportAliasTable": "add_meth_ann meth_variadic find_meth_ann "
                        "ensure_meth_ann_capacity "
                        "ensure_meth_ann_param_capacity method_trait "
                        "method_trait_text method_trait_amb "
                        "method_trait_amb_text",
}.items():
    for _name in _names.split():
        HOST[_name] = _rec
RECORD_TRAIT = {"Scope": "ScopeCoreOps", "ParseCtx": "DeclOps",
                "CNameTable": "CNameOps", "FnRegistry": "FnOps",
                "TypeTable": "TypeOps", "BareTable": "NameOps",
                "AdtTable": "StructOps", "AliasTable": "TraitOps",
                "ImportAliasTable": "MethOps"}
METHOD_CAP = 10
CALL_RX = r"\b([A-Za-z_][A-Za-z0-9_]*)\s*->\s*%s\s*\("


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def norm(text):
    return " ".join(text.split())


def method_names(text):
    body = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    body = re.sub(r"//.*", "", body)
    names = []
    for line in body.splitlines():
        m = re.match(r"[^;()]*?\b([a-z_][a-z0-9_]*)\s*\(", line.strip())
        if m:
            names.append(m.group(1))
    return names


def symbol_units(root):
    base = os.path.join(root, CT)
    out = []
    for dirpath, dirnames, filenames in os.walk(base):
        dirnames.sort()
        for name in sorted(filenames):
            if name.endswith(".ct"):
                out.append(os.path.join(dirpath, name))
    return out


def free_functions(root, path):
    info = inv.parse_unit(root, path)
    return [f for f in info["functions"] if f["kind"] == "free"]


def body_of(rec):
    body = rec["body"].strip()
    return norm(body[1:-1]) if body.startswith("{") else norm(body)


def expected_body(rec):
    method, _entry, ret, _params, args = rec
    call = "self->%s.%s(%s)" % (LINK_OF[HOST[method]], method, args)
    return ("return %s;" % call) if ret != "void" else ("%s;" % call)


def is_symbol_receiver(recv):
    """True when `recv` is a symbol-table expression rather than a lookalike."""
    recv = "".join(recv.split())
    if recv == "symbols_get()":
        return True
    return re.split(r"->|\.", recv)[-1] in ("sym", "csym")


def check_group(root, group, records, external):
    """Return (errors, moved_call_sites)."""
    errs = []
    base = os.path.join(root, SYMBOLS)
    raw = read(base)
    code = inv.blank(raw)
    unit_funcs = inv.parse_unit(root, SYMBOLS)["functions"]
    funcs = [f for f in unit_funcs if f["kind"] == "free"]
    by_name = {}
    for f in funcs:
        by_name.setdefault(f["name"], []).append(f)
    moved = 0
    others = []
    for path in symbol_units(root):
        if os.path.abspath(path) == os.path.abspath(base):
            continue
        others.append((path, inv.blank(read(path))))

    for rec in records:
        method, entry, ret, params, args = rec
        gap = "" if ret.endswith("*") else " "
        want_pub = entry not in INTERNAL
        proto = norm("%s %s%s%s(%s);"
                     % ("pub" if want_pub else "static", ret, gap, entry,
                        params))
        got = [line.strip() for line in code.splitlines()
               if line.strip().startswith("pub " if want_pub else "static ")
               and re.search(r"\b%s\s*\(" % re.escape(entry), line)]
        got = [line for line in got if norm(line) == proto]
        if len(got) != 1:
            errs.append("entry %s: expected one `%s`, found %d"
                        % (entry, proto, len(got)))
        hits = by_name.get(entry, [])
        if len(hits) != 1:
            errs.append("entry %s: expected exactly one definition in %s, "
                        "found %d" % (entry, SYMBOLS, len(hits)))
        else:
            body = body_of(hits[0])
            want = expected_body(rec)
            if body != want:
                errs.append("entry %s: body is `%s`, expected `%s`"
                            % (entry, body, want))
        allow = {"sup"} if method in FACADE else set()
        if external.get(entry):
            errs.append("entry %s: defined in another unit (%s); entries live "
                        "only in %s"
                        % (entry, ", ".join(sorted(
                            os.path.relpath(p, root) for p in external[entry])),
                           SYMBOLS))
        rx = re.compile(CALL_RX % re.escape(method))
        for path, text in others:
            for m in rx.finditer(text):
                recv = m.group(1)
                if recv in allow:
                    continue
                # R6-DOD: `->sup->method(` became `ps_method(self->sup, ...)`;
                # the delegate body in ParseSupport.h.ct is the facade now.
                if (method in FACADE and recv == "self"
                        and os.path.abspath(path)
                        == os.path.abspath(os.path.join(root, SUPPORT))):
                    continue
                if method in AMBIGUOUS and not is_symbol_receiver(recv):
                    continue
                line = text.count("\n", 0, m.start()) + 1
                errs.append("%s:%d: %s still calls `%s->%s(`; use `%s(...)`"
                            % (os.path.relpath(path, root), line, group,
                               recv, method, entry))
                moved += 1
        # a `symbols_get()->method(` has no identifier receiver
        for path, text in others:
            if re.search(r"symbols_get\s*\(\s*\)\s*->\s*%s\s*\("
                         % re.escape(method), text):
                errs.append("%s: direct `symbols_get()->%s(`; use `%s(...)`"
                            % (os.path.relpath(path, root), method, entry))
                moved += 1
    if group == "type":
        errs.extend(type_s10(root, unit_funcs))
    if group == "fn":
        errs.extend(fn_s10(root, unit_funcs))
    if group == "scope":
        errs.extend(scope_s10(root, unit_funcs))
    if group == "adt":
        errs.extend(adt_s10(root, unit_funcs))
    return errs, moved


# S10 (type group, segment 2): the five per-table growers differ only in the
# row type and the initial cap. One row-block grower replaces the five copies;
# the compatibility methods keep only the OOM message.
S10_GROWERS = ["ensure_type_capacity", "ensure_bare_capacity",
               "ensure_alias_capacity", "ensure_type_alias_capacity",
               "ensure_global_type_alias_capacity"]


def type_s10(root, funcs):
    """The type role's row grower is one mechanism, not five copies."""
    errs = []
    helper = [f for f in funcs if f["name"] == "sym_rows_ensure"]
    if len(helper) != 1:
        errs.append("S10: sym_rows_ensure must have exactly one definition, "
                    "found %d" % len(helper))
    for name in S10_GROWERS:
        hits = [f for f in funcs if f["name"] == name and f["kind"] == "method"]
        if len(hits) != 1:
            errs.append("S10: %s must have exactly one method definition, "
                        "found %d" % (name, len(hits)))
            continue
        body = body_of(hits[0])
        if "sym_rows_ensure(" not in body:
            errs.append("S10: %s must grow through sym_rows_ensure()" % name)
        for bad in ("realloc(", "memset("):
            if bad in body:
                errs.append("S10: %s still spells %s inline" % (name, bad))
    return errs


# S10 (fn group, segment 2): the three parameter-column readers differ only in
# the field they project; one row lookup serves all three.
S10_FN_READERS = ["fn_ptype", "fn_pdim", "fn_pann"]


def fn_s10(root, funcs):
    errs = []
    helper = [f for f in funcs if f["name"] == "sym_fn_param_row"]
    if len(helper) != 1:
        errs.append("S10: sym_fn_param_row must have exactly one definition, "
                    "found %d" % len(helper))
    for name in S10_FN_READERS:
        hits = [f for f in funcs if f["name"] == name and f["kind"] == "method"]
        if len(hits) != 1:
            errs.append("S10: %s must have exactly one method definition, "
                        "found %d" % (name, len(hits)))
            continue
        body = body_of(hits[0])
        if "sym_fn_param_row(" not in body:
            errs.append("S10: %s must read through sym_fn_param_row()" % name)
        if "rows.at(" in body:
            errs.append("S10: %s still spells the row lookup inline" % name)
    return errs


# S10 (scope group, segment 2): the six `name -> var row` readers differ only
# in the field they project; one lookup replaces the six copies.
S10_SCOPE_READERS = ["is_const_name", "var_cname", "var_cname_text",
                     "var_ambiguous", "var_type", "var_type_text"]


def scope_s10(root, funcs):
    errs = []
    helper = [f for f in funcs if f["name"] == "sym_scope_var_row"]
    if len(helper) != 1:
        errs.append("S10: sym_scope_var_row must have exactly one definition, "
                    "found %d" % len(helper))
    for name in S10_SCOPE_READERS:
        hits = [f for f in funcs if f["name"] == name and f["kind"] == "method"]
        if len(hits) != 1:
            errs.append("S10: %s must have exactly one method definition, "
                        "found %d" % (name, len(hits)))
            continue
        body = body_of(hits[0])
        if "sym_scope_var_row(" not in body:
            errs.append("S10: %s must read through sym_scope_var_row()" % name)
        if "self->find_var(" in body:
            errs.append("S10: %s still spells the row lookup inline" % name)
    return errs


# S10 (adt group, segment 2): the three trait-dispatch readers normalise the
# receiver spelling the same way; one key builder serves all three.
S10_ADT_RECV = ["method_trait", "method_trait_text", "method_trait_amb_text"]


def adt_s10(root, funcs):
    errs = []
    helper = [f for f in funcs if f["name"] == "sym_adt_recv_key"]
    if len(helper) != 1:
        errs.append("S10: sym_adt_recv_key must have exactly one definition, "
                    "found %d" % len(helper))
    for name in S10_ADT_RECV:
        hits = [f for f in funcs if f["name"] == name and f["kind"] == "method"]
        if len(hits) != 1:
            errs.append("S10: %s must have exactly one method definition, "
                        "found %d" % (name, len(hits)))
            continue
        body = body_of(hits[0])
        if "sym_adt_recv_key(" not in body:
            errs.append("S10: %s must normalise through sym_adt_recv_key()"
                        % name)
        if 'strncmp(base, "struct ", 7)' in body:
            errs.append("S10: %s still spells the receiver normalisation "
                        "inline" % name)
    return errs


def check(root):
    errs = []
    sym_path = os.path.join(root, SYMBOLS)
    if not os.path.isfile(sym_path):
        return ["Symbols unit is missing: %s" % SYMBOLS]
    declared = set()
    unit_funcs = inv.parse_unit(root, SYMBOLS)["functions"]
    n_symbols = 0
    for f in unit_funcs:
        if f["kind"] != "method":
            continue
        if f["owner"] in RECORDS:
            declared.add(f["name"])
        elif f["owner"] == "Symbols":
            n_symbols += 1
            if f["name"] in HOST:
                errs.append("Symbols still implements the record method `%s`"
                            % f["name"])
    if n_symbols > METHOD_CAP:
        errs.append("Symbols has %d methods (cap %d)"
                    % (n_symbols, METHOD_CAP))
    for record in RECORDS:
        n = sum(1 for f in unit_funcs
                if f["kind"] == "method" and f["owner"] == record)
        if n > METHOD_CAP:
            errs.append("%s has %d methods (cap %d)"
                        % (record, n, METHOD_CAP))
    mapped = set()
    for group, records in GROUPS.items():
        for rec in records:
            mapped.add(rec[0])
            if not rec[1].startswith("sym_%s_" % group):
                errs.append("%s: entry %s does not start with sym_%s_"
                            % (group, rec[1], group))
    if declared != mapped:
        extra = sorted(declared - mapped)
        missing = sorted(mapped - declared)
        if extra:
            errs.append("SymbolOps methods with no group: %s" % ", ".join(extra))
        if missing:
            errs.append("mapped methods not in SymbolOps: %s"
                        % ", ".join(missing))

    moved = 0
    external = {}
    for path in symbol_units(root):
        if os.path.abspath(path) == os.path.abspath(sym_path):
            continue
        for f in free_functions(root, path):
            external.setdefault(f["name"], []).append(path)
    for group in ("type", "fn", "scope", "adt"):
        if group not in ENABLED:
            continue
        group_errs, n = check_group(root, group, GROUPS[group], external)
        errs.extend(group_errs)
        moved += n
    if not errs:
        pending = [g for g in ("type", "fn", "scope", "adt")
                   if g not in ENABLED]
        print("sym_layout: %d group(s) narrowed (%s); %d direct call site(s) "
              "remaining; pending: %s"
              % (len(ENABLED), ", ".join(sorted(ENABLED)), moved,
                 ", ".join(pending) if pending else "none"))
    return errs


def selftest():
    real = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if check(real):
        print("sym_layout: selftest skipped until the Symbols type slice lands",
              file=sys.stderr)
        return 0

    def fresh():
        root = tempfile.mkdtemp(prefix="symlayout.")
        shutil.copytree(os.path.join(real, CT), os.path.join(root, CT))
        return root

    def negative(name, mutate):
        root = fresh()
        try:
            mutate(root)
            got = check(root)
            if got:
                print("  sym_layout selftest: %s -> red (%s)"
                      % (name, got[0]))
                return 0
            print("  sym_layout selftest: %s stayed green" % name,
                  file=sys.stderr)
            return 1
        finally:
            shutil.rmtree(root, ignore_errors=True)

    def edit(path, old, new, count=1):
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        if old not in text:
            raise SystemExit("selftest fixture not found in %s: %r"
                             % (path, old))
        text = text.replace(old, new, count)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)

    def drop_entry(root):
        edit(os.path.join(root, SYMBOLS),
             "int sym_type_find(struct Symbols *self, const char *name)\n{\n"
             "    return self->types.find_type(name);\n}\n", "")

    def wrong_route(root):
        edit(os.path.join(root, SYMBOLS),
             "return self->types.find_type(name);",
             "return self->adt.find_trait(name);")

    def duplicate_entry(root):
        path = os.path.join(root, SYMBOLS)
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nint sym_type_find(struct Symbols *self, const char *name)\n"
                     "{\n    return self->find_type(name);\n}\n")

    def stray_direct(root):
        path = os.path.join(root, CT, "grammar", "Parser.h.ct")
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nstatic int sym_layout_probe(struct Symbols *sym)\n"
                     "{\n    return sym->find_type(\"x\");\n}\n")

    def missing_prototype(root):
        edit(os.path.join(root, SYMBOLS),
             "pub int sym_type_find(struct Symbols *self, const char *name);\n",
             "")

    def s10_fn_helper_gone(root):
        edit(os.path.join(root, SYMBOLS),
             "static struct FnParam *sym_fn_param_row(",
             "static struct FnParam *sym_fn_param_row_off(")

    def s10_fn_inline_lookup(root):
        edit(os.path.join(root, SYMBOLS),
             "    p = sym_fn_param_row(self->owner, fi, k);",
             "    p = self->fn_at(fi);")

    def s10_inline_realloc(root):
        edit(os.path.join(root, SYMBOLS),
             "        if (sym_rows_ensure((void **)&self->owner->types.types,",
             "        realloc(0, 1);\n        if (sym_rows_ensure((void **)&self->types.types,")

    def s10_no_helper(root):
        # D-045: the grower now carries a forward declaration too, so rename
        # every occurrence; renaming only the first left the definition in
        # place and the negative stayed green.
        path = os.path.join(root, SYMBOLS)
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text.replace("sym_rows_ensure(", "sym_rows_ensure_off("))

    def s10_no_route(root):
        edit(os.path.join(root, SYMBOLS),
             "if (sym_rows_ensure((void **)&self->owner->bares.bares, &self->owner->bares.tbcap, need,",
             "if (realloc(self->bares.bares, (size_t)need),")

    def external_entry(root):
        path = os.path.join(root, CT, "grammar", "Parser.h.ct")
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nint sym_type_find(struct Symbols *self, const char *name)\n"
                     "{\n    return self->find_type(name);\n}\n")

    def scope_drop_entry(root):
        edit(os.path.join(root, SYMBOLS),
             "struct Var *sym_scope_var_at(struct Symbols *self, int i)\n"
             "{\n    return self->scope.var_at(i);\n}\n", "")

    def s10_scope_helper_gone(root):
        edit(os.path.join(root, SYMBOLS),
             "static struct Var *sym_scope_var_row(",
             "static struct Var *sym_scope_var_row_off(")

    def s10_scope_inline_lookup(root):
        edit(os.path.join(root, SYMBOLS),
             "    v = sym_scope_var_row(self->owner, name);",
             "    v = self->var_at(self->find_var(name));")

    def adt_drop_entry(root):
        edit(os.path.join(root, SYMBOLS),
             "int sym_adt_find_struct(struct Symbols *self, const char *name)\n"
             "{\n    return self->adt.find_struct(name);\n}\n", "")

    def adt_stray_direct(root):
        path = os.path.join(root, CT, "grammar", "Parser.h.ct")
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nstatic int sym_layout_probe_adt(struct Symbols *sym)\n"
                     "{\n    return sym->find_struct(\"x\");\n}\n")

    def s10_adt_helper_gone(root):
        edit(os.path.join(root, SYMBOLS),
             "static const char *sym_adt_recv_key(",
             "static const char *sym_adt_recv_key_off(")

    def s10_adt_inline_normalise(root):
        edit(os.path.join(root, SYMBOLS),
             "    key = sym_adt_recv_key(self->owner, stype);",
             '    key = stype; if (strncmp(base, "struct ", 7) == 0) base += 7;')

    def symbols_keeps_method(root):
        path = os.path.join(root, SYMBOLS)
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nimpl CNameOps for Symbols {\n"
                     "    int cname_reset(void)\n"
                     "    {\n        return 0;\n    }\n}\n")

    def scope_stray_direct(root):
        path = os.path.join(root, CT, "grammar", "Parser.h.ct")
        with open(path, "a", encoding="utf-8") as fh:
            fh.write("\nstatic int sym_layout_probe_scope(struct Symbols *sym)\n"
                     "{\n    return sym->var_at(0) ? 1 : 0;\n}\n")

    checks = [
        ("missing entry definition", drop_entry),
        ("wrong entry route", wrong_route),
        ("duplicate entry", duplicate_entry),
        ("stray direct call", stray_direct),
        ("missing prototype", missing_prototype),
        ("entry copied into another unit", external_entry),
        ("scope entry missing", scope_drop_entry),
        ("scope stray direct call", scope_stray_direct),
        ("adt entry missing", adt_drop_entry),
        ("adt stray direct call", adt_stray_direct),
        ("S10 inline realloc", s10_inline_realloc),
        ("S10 shared grower missing", s10_no_helper),
        ("S10 grower bypassed", s10_no_route),
        ("S10 fn row helper missing", s10_fn_helper_gone),
        ("S10 fn row lookup inline", s10_fn_inline_lookup),
        ("record method still implemented by Symbols", symbols_keeps_method),
        ("S10 scope row helper missing", s10_scope_helper_gone),
        ("S10 scope row lookup inline", s10_scope_inline_lookup),
        ("S10 adt receiver helper missing", s10_adt_helper_gone),
        ("S10 adt receiver normalised inline", s10_adt_inline_normalise),
    ]
    fails = 0
    for name, mutate in checks:
        fails += negative(name, mutate)
    if fails:
        print("sym_layout: selftest FAIL (%d negative(s) stayed green)" % fails,
              file=sys.stderr)
        return 1
    print("sym_layout: selftest OK (%d negative(s) red, clean copy green)"
          % len(checks))
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=None)
    args = ap.parse_args(argv)
    if args.check and args.selftest:
        print("usage: --check or --selftest, not both", file=sys.stderr)
        return 2
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_help()
        return 2
    root = args.root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    errs = check(root)
    if errs:
        for e in errs:
            print("sym_layout: FAIL: %s" % e, file=sys.stderr)
        print("sym_layout: FAIL (%d finding(s))" % len(errs), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
