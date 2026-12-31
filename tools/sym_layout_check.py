#!/usr/bin/env python3
"""sym_layout_check.py - D-054 W11 Symbols session-facade ratchet.

D-054 replaced SH-126 B3's "one `pub` entry per SymbolOps method" with nine
session facades plus the host constructor:

    symbols_new(void)            the host (10th slot; W10)
    sym_scope(sym)  -> Scope          ScopeCoreOps
    sym_ctx(sym)    -> ParseCtx       DeclOps
    sym_types(sym)  -> TypeTable      TypeOps
    sym_bares(sym)  -> BareTable      NameOps
    sym_aliases(sym)-> AliasExport    TypeAliasOps (+ `->table` TraitOps)
    sym_imports(sym)-> ImportAliasTable  MethOps
    sym_adt(sym)    -> AdtTable       StructOps (+ the two ADT queries)
    sym_fns(sym)    -> FnRegistry     FnOps
    sym_cnames(sym) -> CNameTable     CNameOps

A consumer takes a handle and calls the trait method on it:
`struct Scope *s = symbols::sym_scope(sym); s->var_at(i)`.  The W11 migration
retires the 74 role entries (`sym_*`/two `ct_*`) and the nine `sym_*_of`
accessors batch by batch; this tool judges the migration from the tree:

  * a batch is pending while all of its role entries are still published,
    complete when none is, and **torn** (red) when only some are;
  * a completed batch's entries and accessors must have zero call sites;
  * every `pub` free function in the symbols unit must be one of the ten
    facades or a still-pending role entry -- a new `sym_*` entry is red;
  * all ten facades must be declared with the right shape;
  * a consumer may not read a `struct Symbols` field through a host pointer
    (`sym->types`, `sym->registries`, ...);
  * once every batch is complete, the six zero-call record methods must not
    be `pub` (B6).

`--selftest` copies the tree to a throwaway root and requires each negative to
turn `--check` red.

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

CT = os.path.join("selfhost", "ct-ast")
SYMBOLS = os.path.join(CT, "symbols", "Symbols.type.ct")

# --- the frozen W11 batch table (D-054 §4) ---------------------------------
BATCHES = [
    ("B1", ["sym_type_find", "sym_type_index_drop", "sym_type_add",
            "sym_type_set_target", "sym_type_target_text",
            "sym_type_add_bare", "sym_type_add_alias", "sym_type_ns_decl_name",
            "sym_type_ns_decl_text", "sym_type_resolve",
            "sym_type_resolve_text"],
     ["sym_types_of", "sym_bares_of"]),
    ("B2", ["sym_fn_find", "sym_fn_ensure_capacity", "sym_fn_at",
            "sym_fn_ptype", "sym_fn_pdim", "sym_fn_pann", "sym_fn_set_param",
            "sym_fn_copy_row", "sym_fn_resolve",
            "sym_fn_ensure_inst_capacity"],
     ["sym_fns_of"]),
    ("B3", ["sym_scope_declare_var", "sym_scope_declare_global",
            "sym_scope_declare_const", "sym_scope_is_const_name",
            "sym_scope_var_cname_text", "sym_scope_var_ambiguous",
            "sym_scope_find_qualified", "sym_scope_find_var",
            "sym_scope_var_type", "sym_scope_var_type_text",
            "sym_scope_var_at", "sym_scope_at", "sym_scope_push",
            "sym_scope_pop", "sym_scope_closure_new", "sym_scope_unit_name",
            "sym_scope_reserved_name", "sym_scope_cname_src",
            "sym_scope_cname_claim", "sym_scope_cname_reset",
            "sym_scope_last_error"],
     ["sym_scope_of", "sym_ctx_of", "sym_cnames_of"]),
    ("B4", ["sym_alias_find", "sym_alias_begin", "sym_alias_finish",
            "sym_alias_abort", "sym_alias_add_forward",
            "sym_alias_add_visible", "sym_alias_find_global",
            "sym_alias_expand_text", "sym_alias_resolve_exported"],
     ["sym_aliases_of"]),
    ("B5", ["sym_adt_add_meth_ann", "sym_adt_meth_variadic",
            "sym_adt_find_meth_ann", "sym_adt_find_struct",
            "sym_adt_index_drop", "sym_adt_add_struct", "sym_adt_struct_at",
            "sym_adt_struct_field_at",
            "sym_adt_ensure_struct_field_capacity",
            "sym_adt_ensure_tmpl_field_capacity", "sym_adt_add_struct_inst",
            "sym_adt_find_trait", "sym_adt_add_trait",
            "sym_adt_ensure_trait_capacity",
            "sym_adt_ensure_meth_param_capacity", "sym_adt_trait_inst",
            "sym_adt_impl_use_concrete", "sym_adt_method_trait",
            "sym_adt_method_trait_text", "sym_adt_method_trait_amb",
            "sym_adt_method_trait_amb_text", "ct_struct_mixed_vis",
            "ct_adt_from_type"],
     ["sym_adt_of", "sym_imports_of"]),
]

FACADES = {
    "symbols_new": "struct Symbols *",
    "sym_scope": "struct Scope *",
    "sym_ctx": "struct ParseCtx *",
    "sym_types": "struct TypeTable *",
    "sym_bares": "struct BareTable *",
    "sym_aliases": "struct AliasExport *",
    "sym_imports": "struct ImportAliasTable *",
    "sym_adt": "struct AdtTable *",
    "sym_fns": "struct FnRegistry *",
    "sym_cnames": "struct CNameTable *",
}

FACADE_BATCH = {"sym_scope": "B3", "sym_ctx": "B3", "sym_types": "B1",
                "sym_bares": "B1", "sym_aliases": "B4", "sym_imports": "B5",
                "sym_adt": "B5", "sym_fns": "B2", "sym_cnames": "B3"}
OLD_ACCESSOR = {"sym_scope": "sym_scope_of", "sym_ctx": "sym_ctx_of",
                "sym_types": "sym_types_of", "sym_bares": "sym_bares_of",
                "sym_aliases": "sym_aliases_of", "sym_imports": "sym_imports_of",
                "sym_adt": "sym_adt_of", "sym_fns": "sym_fns_of",
                "sym_cnames": "sym_cnames_of"}

RECORD_METHODS = ["type_at", "ann_at", "has_params", "set_param", "field_at"]

# A `pub` free-function prototype at column 0: `<ret> <name>(<args>);`
# A `pub` free-function declaration at column 0: either a prototype (`;`) or
# a one-line definition (`{`), which is how the nine accessors are published.
FREE_PROTO_RE = re.compile(
    r"^pub\s+([A-Za-z_][A-Za-z0-9_ *]*?)\b([A-Za-z_]\w*)\s*\(([^;{}]*)\)\s*(?:;|\{)",
    re.M)
# `pub` methods inside an impl block (indented).
IMPL_PUB_RE = re.compile(r"^\s+pub\s+[^;{}]*?\b([A-Za-z_]\w*)\s*\([^;{}]*\)\s*$", re.M)
CALL_RE = re.compile(r"symbols::([A-Za-z_]\w*)\s*\(")
HOST_FIELD_RE = re.compile(
    r"\b(?:sym|csym|host|sp)\s*->\s*(scope|ctx|types|bares|aliases|imports|"
    r"adt|fns|cnames|registries)\b(?!\s*\()")


def read(root, rel):
    with open(os.path.join(root, rel), encoding="utf-8") as fh:
        return fh.read()


def units(root):
    base = os.path.join(root, CT)
    out = []
    for dirpath, _dirs, files in os.walk(base):
        for name in files:
            if name.endswith(".ct"):
                out.append(os.path.join(dirpath, name))
    return out


def proto_map(text):
    return {m.group(2): (m.group(1).strip(), m.group(3)) for m in FREE_PROTO_RE.finditer(text)}


# REF-3c O7.6: a facade may be the methodized form (`s->scope()`,
# `Symbols::new()`) instead of a free prototype.
IMPL_METHOD_RE = re.compile(
    r"(?m)^\s+pub\s+(?:static\s+)?[^;{}]*?\b([A-Za-z_]\w*)\s*\([^;{}]*\)\s*(?:\{|$)")


def method_map(text):
    return set(IMPL_METHOD_RE.findall(text))


MASK_RE = re.compile(
    r"""/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'""", re.S)


def mask_code(text):
    """Blank comments and string/char literals, keeping offsets."""
    out = list(text)
    for m in MASK_RE.finditer(text):
        for k in range(m.start(), m.end()):
            if out[k] != "\n":
                out[k] = " "
    return "".join(out)


def consumer_calls(root):
    calls = {}
    for path in units(root):
        if os.path.abspath(path) == os.path.abspath(os.path.join(root, SYMBOLS)):
            continue
        rel = os.path.relpath(path, root)
        for m in CALL_RE.finditer(mask_code(open(path, encoding="utf-8").read())):
            calls.setdefault(m.group(1), []).append(rel)
    return calls


def check(root):
    errors = []
    text = read(root, SYMBOLS)
    protos = proto_map(text)
    methods = method_map(text)
    calls = consumer_calls(root)

    # Batch state: all entries present = pending; none = complete; else torn.
    pending = []
    complete = []
    for name, entries, accessors in BATCHES:
        present = [e for e in entries if e in protos]
        if 0 < len(present) < len(entries):
            errors.append("%s is torn: %d/%d entries still published (%s)"
                          % (name, len(present), len(entries),
                             ", ".join(present[:3])))
        elif len(present) == len(entries):
            pending.append(name)
        else:
            complete.append(name)
        if len(present) == 0:
            for e in entries:
                if e in calls:
                    errors.append("%s: retired entry %s still called from %s"
                                  % (name, e, ", ".join(sorted(set(calls[e])))))
            for a in accessors:
                if a in calls:
                    errors.append("%s: retired accessor %s still called from %s"
                                  % (name, a, ", ".join(sorted(set(calls[a])))))
                if a in protos:
                    errors.append("%s: retired accessor %s still declared" % (name, a))

    known_retired = set()
    for name, entries, _accessors in BATCHES:
        if name in complete:
            known_retired.update(entries)
            known_retired.update(OLD_ACCESSOR[f] for f in FACADES
                                 if FACADE_BATCH.get(f) == name)

    # Every pub free function is a facade or a still-pending role entry.
    known_entries = set()
    for name, entries, _accessors in BATCHES:
        if name in pending:
            known_entries.update(entries)
            known_entries.update(OLD_ACCESSOR[f] for f in FACADES
                                 if FACADE_BATCH.get(f) == name)
    for fn, (ret, args) in sorted(protos.items()):
        if fn in FACADES:
            continue
        if fn in known_entries:
            continue
        errors.append("pub free function %s is neither a facade nor a "
                      "pending W11 entry" % fn)

    # A consumer may only call a function this unit publishes.
    for name, where in sorted(calls.items()):
        if name in FACADES or name in known_entries:
            continue
        if name in known_retired:
            errors.append("retired entry %s is still called from %s"
                          % (name, ", ".join(sorted(set(where)))))
        elif name.startswith("sym_") and name not in protos:
            errors.append("consumer calls undeclared session entry %s from %s"
                          % (name, ", ".join(sorted(set(where)))))

    # A facade is expected once its batch is complete; until then the old
    # accessor is the published surface.
    for fn, ret in sorted(FACADES.items()):
        batch = FACADE_BATCH.get(fn)
        if batch is not None and batch in pending:
            old = OLD_ACCESSOR[fn]
            if old not in protos:
                errors.append("%s is pending but %s is missing" % (batch, old))
            continue
        if fn not in protos:
            meth = "new" if fn == "symbols_new" else fn[len("sym_"):]
            if meth in methods:
                continue
            errors.append("facade %s is missing" % fn)
            continue
        got_ret, got_args = protos[fn]
        if not got_ret.replace(" ", "").endswith(ret.replace(" ", "")):
            errors.append("facade %s returns %r, expected %r"
                          % (fn, got_ret, ret))
        if fn == "symbols_new":
            if got_args.strip() not in ("void", ""):
                errors.append("symbols_new must take no arguments")
        elif got_args.strip() != "struct Symbols *self":
            errors.append("facade %s must take `struct Symbols *self`" % fn)

    # Consumers must not read a host field.
    for path in units(root):
        if os.path.abspath(path) == os.path.abspath(os.path.join(root, SYMBOLS)):
            continue
        rel = os.path.relpath(path, root)
        for m in HOST_FIELD_RE.finditer(
                mask_code(open(path, encoding="utf-8").read())):
            errors.append("%s: host field read `%s` (consumers go through a "
                          "session method)" % (rel, m.group(0)))

    # B6: the six zero-call record methods lose `pub` in the last batch.  So
    # long as any is still `pub`, B6 is pending (the closeout check in
    # check_ref2_w11 --require-all demands zero).
    b6_pending = False
    for m in IMPL_PUB_RE.finditer(text):
        if m.group(1) in RECORD_METHODS:
            b6_pending = True
    if b6_pending:
        pending.append("B6")

    return errors, pending, complete


def selftest():
    """Each negative must turn --check red on a copy of the tree."""
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    fails = []
    count = [0]
    work = tempfile.mkdtemp(prefix="symlayout.")
    try:
        def fresh():
            shutil.rmtree(work)
            shutil.copytree(root, work, ignore=shutil.ignore_patterns(
                ".git", ".temp", "bootstrap", "a.out", ".ctcache", "*.o"))
            return work

        def mutate(rel, old, new):
            path = os.path.join(work, rel)
            text = open(path, encoding="utf-8").read()
            if old not in text:
                raise RuntimeError("selftest anchor missing in %s: %r"
                                   % (rel, old[:60]))
            open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))

        # 1. an eleventh facade / new free function
        fresh()
        mutate(SYMBOLS, "methods Symbols {\n",
               "pub int sym_bogus(struct Symbols *self);\n"
               "methods Symbols {\n")
        count[0] += 1
        if not check(work)[0]:
            fails.append("extra pub free function did not turn red")
        # 2. a consumer call to an undeclared entry
        fresh()
        mut = "selfhost/ct-ast/cli/Driver.h.ct"
        d = open(os.path.join(work, mut), encoding="utf-8").read()
        open(os.path.join(work, mut), "w", encoding="utf-8").write(
            d.replace("int main(", "int sym_bogus_call(struct Symbols *s)"
                      " { return symbols::sym_bogus(s); }\nint main(", 1)
            if "int main(" in d else
            "int sym_bogus_call(struct Symbols *s)"
            " { return symbols::sym_bogus(s); }\n" + d)
        count[0] += 1
        if not check(work)[0]:
            fails.append("call to an unknown entry did not turn red")
        # 3. a missing facade: rename the host constructor everywhere
        fresh()
        path = os.path.join(work, SYMBOLS)
        text = open(path, encoding="utf-8").read()
        open(path, "w", encoding="utf-8").write(
            text.replace("pub struct Scope *scope()",
                         "pub struct Scope *scope_gone()"))
        count[0] += 1
        if not check(work)[0]:
            fails.append("missing facade did not turn red")
        # 4. a consumer reading a host field
        fresh()
        append = ("\nstatic int sym_host_field_probe(struct Symbols *sym)"
                  "\n{\n    return sym->types.ntype;\n}\n")
        open(os.path.join(work, "selfhost/ct-ast/cli/Driver.h.ct"),
             "a", encoding="utf-8").write(append)
        count[0] += 1
        if not check(work)[0]:
            fails.append("host field read did not turn red")
        # 5. a torn batch: rename one pending batch's first prototype.
        text0 = read(work, SYMBOLS)
        protos0 = proto_map(text0)
        for name, entries, _acc in BATCHES:
            if not all(e in protos0 for e in entries):
                continue
            fresh()
            target = entries[0]
            path = os.path.join(work, SYMBOLS)
            text = open(path, encoding="utf-8").read()
            text = re.sub(r"^pub\s+([A-Za-z_][A-Za-z0-9_ *]*?)\b"
                          + re.escape(target) + r"\s*\(",
                          lambda m: m.group(0).replace(target, target + "_x", 1),
                          text, count=1, flags=re.M)
            open(path, "w", encoding="utf-8").write(text)
            count[0] += 1
            if not check(work)[0]:
                fails.append("torn %s did not turn red" % name)
            break
        # 6/7. a completed batch's entry/accessor re-published.  Skip while no
        # batch is complete (the first red commit runs before B1 lands).
        text0 = read(work, SYMBOLS)
        protos0 = proto_map(text0)
        retired_batch = None
        for name, entries, accessors in BATCHES:
            if not any(e in protos0 for e in entries):
                retired_batch = (name, entries, accessors)
                break
        if retired_batch is not None:
            name, entries, accessors = retired_batch
            fresh()
            mutate(SYMBOLS, "methods Symbols {\n",
                   "pub int %s(struct Symbols *self, const char *name);\n"
                   "methods Symbols {\n" % entries[0])
            count[0] += 1
            if not check(work)[0]:
                fails.append("re-published %s entry did not turn red" % name)
            fresh()
            mutate(SYMBOLS, "methods Symbols {\n",
                   "pub struct TypeTable *%s(struct Symbols *self);\n"
                   "methods Symbols {\n" % accessors[0])
            count[0] += 1
            if not check(work)[0]:
                fails.append("re-declared %s accessor did not turn red" % name)
    except RuntimeError as exc:
        fails.append(str(exc))
    finally:
        shutil.rmtree(work, ignore_errors=True)
    if fails:
        for f in fails:
            print("sym_layout selftest: FAIL: " + f, file=sys.stderr)
        return 1
    print("sym_layout selftest: OK (%d negatives red)" % count[0])
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    root = os.path.abspath(args.root)
    if not os.path.isfile(os.path.join(root, SYMBOLS)):
        print("sym_layout: no %s under %s" % (SYMBOLS, root), file=sys.stderr)
        return 2
    errors, pending, complete = check(root)
    for e in errors:
        print("sym_layout: FAIL: " + e, file=sys.stderr)
    if errors:
        return 1
    print("sym_layout: %d facade(s); complete: %s; pending: %s"
          % (len(FACADES), ",".join(complete) or "-", ",".join(pending) or "-"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
