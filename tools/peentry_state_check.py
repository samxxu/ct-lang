#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: five PeEntry hook tables are function-scope.

`semantics/ParseEntry.h.ct` kept six (b) file-scope value definitions
`static struct PsOwnHooks g_own;`, `static struct PsLeakHooks g_leak;`,
`static struct PsMemProbe g_probe;`, `static struct PsTyHooks g_ty;`,
`static struct PsTyExtra g_extra;` and `static struct PsSem g_sem;`
(register rows at lines 342-347).  The D-119 bundle deletes the five hook
tables and holds the same process-lifetime instances in function-local
`static` objects inside the existing `PeEntry::bind()` companion
(`own_session` / `leak_session` / `probe_session` / `ty_session` /
`extra_session`), wiring every field to the same C callback and every
`g_sem.<slot>` pointer to the local session address.
`static struct PsSem g_sem;` stays file-scope for a later slice (it is the
aggregate the grammar side binds through `PsSem::bind`); `--class b` drops
79 -> 74 (five rows), the register diffs to 0, `ns_stateful_types` stays 15,
`--class a` stays 0 and no new type/field/method/get()/`char *`/goto is
introduced.

The five host types are plain callback tables (no trait impl): their `env`
cells and function-pointer cells move into the function-local statics without
any vptr initialiser.  The D-119 evidence gates stay: the two-round seed
re-sign (`bootstrap/ct-ast/ParseEntry.c` plus the manifest), `check-seed`, the
DG-09 ratchet and the parser/semantics behaviour fixtures.

The checker pins: no retired name in the code, exactly the one remaining
file-scope data definition (`g_sem`), exactly the unit's two original structs
with unchanged layouts and import list, exactly the five function-local
static stores in `PeEntry::bind()` with all 52 callback wires and the five
`g_sem` pointer wires kept, `PsSem::bind(&g_sem)` retained, no new impl, and
no other mutation of `g_sem`.

Usage:
  python3 tools/peentry_state_check.py --check
  python3 tools/peentry_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "semantics", "ParseEntry.h.ct")
UNIT_TYPES = ["ParseEntry", "PeEntry"]
IMPORTS = ["grammar::ParseSupport", "semantics::Memory",
           "semantics::TraitSlot", "semantics::TypeCheck",
           "semantics::TypeInfer", "semantics::TypeInitRewrite"]
RETIRED = ["g_own", "g_leak", "g_probe", "g_ty", "g_extra"]
KEPT = {"g_sem": "b"}
UNIT_FIELDS = {"ParseEntry": ["int unused"], "PeEntry": []}

HOSTS = {
    "PsOwnHooks": {
        "local": "own_session",
        "slot": "own",
        "wires": [
            ("env", "mem"), ("own_reserve", "sem_own_reserve"),
            ("mark_owned", "sem_mark_owned"), ("own_decl", "sem_own_decl"),
            ("set_own_decl", "sem_set_own_decl"), ("own_kind", "sem_own_kind"),
            ("set_own_kind", "sem_set_own_kind"), ("own_var", "sem_own_var"),
            ("set_own_var", "sem_set_own_var"), ("own_base", "sem_own_base"),
            ("set_own_base", "sem_set_own_base"), ("nowner", "sem_nowner"),
        ],
    },
    "PsLeakHooks": {
        "local": "leak_session",
        "slot": "leak",
        "wires": [
            ("env", "mem"), ("leak_active", "sem_leak_active"),
            ("set_leak_active", "sem_set_leak_active"),
            ("leak_frame", "sem_leak_frame"),
            ("set_leak_frame", "sem_set_leak_frame"),
            ("set_leak_impl", "sem_set_leak_impl"),
            ("ret_owned", "sem_ret_owned"),
            ("set_ret_owned", "sem_set_ret_owned"),
            ("leak_decl", "sem_leak_decl"), ("leak_scope", "sem_leak_scope"),
            ("leak_assign", "sem_leak_assign"),
        ],
    },
    "PsMemProbe": {
        "local": "probe_session",
        "slot": "probe",
        "wires": [
            ("env", "mem"),
            ("in_builtin_layer", "sem_in_builtin_layer"),
            ("in_layer_file", "sem_in_layer_file"), ("fail", "sem_fail"),
            ("last_error", "sem_last_error"),
            ("expr_mentions", "sem_expr_mentions"),
            ("expr_returns", "sem_expr_returns"),
            ("leak_return", "sem_leak_return"),
            ("leak_delete", "sem_leak_delete"),
            ("set_nowner", "sem_set_nowner"),
        ],
    },
    "PsTyHooks": {
        "local": "ty_session",
        "slot": "ty",
        "wires": [
            ("env", "ty"), ("expr_type_text", "sem_expr_type_text"),
            ("expr_type", "sem_expr_type"), ("expr_ctype", "sem_expr_ctype"),
            ("expr_ctype_text", "sem_expr_ctype_text"),
            ("is_iface_type", "sem_is_iface_type"),
            ("is_iface_type_text", "sem_is_iface_type_text"),
            ("iface_ref_type", "sem_iface_ref_type"),
            ("iface_ref_type_text", "sem_iface_ref_type_text"),
        ],
    },
    "PsTyExtra": {
        "local": "extra_session",
        "slot": "extra",
        "wires": [
            ("env", "ty"), ("maybe_box", "sem_maybe_box"),
            ("last_error", "sem_tc_last_error"),
            ("inst_method_ret_text", "sem_inst_method_ret_text"),
            ("rewrite_init_text", "sem_rewrite_init_text"),
            ("clear_error", "sem_clear_error"),
            ("overload_count", "sem_overload_count"),
            ("overload_pos", "sem_overload_pos"),
            ("overload_key_text", "sem_overload_key_text"),
            ("trait_slot_suffix", "sem_trait_slot_suffix"),
        ],
    },
}
HOST_ORDER = ["PsOwnHooks", "PsLeakHooks", "PsMemProbe", "PsTyHooks",
              "PsTyExtra"]
WIRE_COUNT = sum(len(HOSTS[h]["wires"]) for h in HOST_ORDER)

_DG09 = None


def _dg09():
    global _DG09
    if _DG09 is None:
        spec = importlib.util.spec_from_file_location(
            "check_dg09_scope", os.path.join(HERE, "check-dg09-scope.py"))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        _DG09 = mod
    return _DG09


def _brace_body(code, open_at):
    depth = 0
    i = open_at
    while i < len(code):
        if code[i] == "{":
            depth += 1
        elif code[i] == "}":
            depth -= 1
            if depth == 0:
                return code[open_at + 1:i]
        i += 1
    return ""


def _imports(src):
    code = _dg09().preprocess(src)
    return sorted(set(re.findall(r"(?m)^\s*import\s+([^;]+);", code)))


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = {r["name"]: r["class"] for r in rows}
    for name in RETIRED:
        if name in got:
            fails.append("the retired %s definition is still at file scope"
                         % name)
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)
    for name, klass in KEPT.items():
        if got.get(name) != klass:
            fails.append("retained file-scope data %s changed: %r"
                         % (name, got.get(name)))
    extra = set(got) - set(KEPT) - set(RETIRED)
    if extra:
        fails.append("the unit gained file-scope data: %s" % sorted(extra))

    structs = dg._structs(src)
    if set(structs) != set(UNIT_TYPES):
        fails.append("the unit's file-scope type set changed: added=%s "
                     "removed=%s"
                     % (sorted(set(structs) - set(UNIT_TYPES)),
                        sorted(set(UNIT_TYPES) - set(structs))))
    for name in UNIT_TYPES:
        if name in structs:
            fields = list(structs[name][1])
            if fields != UNIT_FIELDS[name]:
                fails.append("%s fields changed: %s" % (name, fields))

    if _imports(src) != sorted(IMPORTS):
        fails.append("the unit's import list changed: %s" % _imports(src))

    impls = dg.impl_bodies(src)
    heads = [h for h, _ in impls]
    if heads != ["PeEntry"]:
        fails.append("the unit's impl surface changed: %s" % heads)

    bind = list(re.finditer(
        r"\bvoid\s+bind\s*\(\s*void\s*\*mem\s*,\s*void\s*\*ty\s*\)\s*\{",
        code))
    if len(bind) != 1:
        fails.append("expected exactly one PeEntry::bind() implementation, "
                     "found %d" % len(bind))
        return fails

    body = _brace_body(code, bind[0].end() - 1)
    local_decls = re.findall(
        r"\bstatic\s+struct\s+([A-Za-z_][A-Za-z0-9_]*)\s+"
        r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
    want_locals = [(h, HOSTS[h]["local"]) for h in HOST_ORDER]
    if sorted(local_decls) != sorted(want_locals):
        fails.append("PeEntry::bind() function-local statics are %s, "
                     "expected exactly %s" % (local_decls, want_locals))

    for host in HOST_ORDER:
        info = HOSTS[host]
        session = info["local"]
        for field, rhs in info["wires"]:
            if not re.search(r"\b" + session + r"\s*\.\s*" + field
                             + r"\s*=\s*" + rhs + r"\s*;", body):
                fails.append("PeEntry::bind() does not wire %s.%s = %s"
                             % (session, field, rhs))
        if not re.search(r"\bg_sem\s*\.\s*" + info["slot"]
                         + r"\s*=\s*&\s*" + session + r"\s*;", body):
            fails.append("PeEntry::bind() does not point g_sem.%s at "
                         "&%s" % (info["slot"], session))

    if not re.search(r"\bPsSem::bind\s*\(\s*&\s*g_sem\s*\)\s*;", body):
        fails.append("PeEntry::bind() lost PsSem::bind(&g_sem)")

    assign_count = len(re.findall(r"[^=!<>]=[^=]", body))
    if assign_count != WIRE_COUNT + len(HOST_ORDER):
        fails.append("PeEntry::bind() has %d assignments, expected %d "
                     "(52 callback wires + 5 g_sem pointer wires)"
                     % (assign_count, WIRE_COUNT + len(HOST_ORDER)))

    sem_fields = sorted(v for v in re.findall(
        r"\bg_sem\s*\.\s*([a-z_]+)", body))
    want_fields = sorted(HOSTS[h]["slot"] for h in HOST_ORDER)
    if sem_fields != want_fields:
        fails.append("PeEntry::bind() touches g_sem fields %s, expected "
                     "exactly %s" % (sem_fields, want_fields))

    return fails


def _positive():
    parts = ["/* synthetic positive */", "#include <stdio.h>", "",
             "namespace semantics;"]
    parts.append("\n".join("import %s;" % i for i in IMPORTS))
    parts.append("")
    parts.append("pub struct ParseEntry {\n    int unused;\n}")
    parts.append("")
    parts.append("pub struct PeEntry {\n}")
    parts.append("")
    parts.append("static struct PsSem g_sem;")
    parts.append("")
    body = ["impl PeEntry {",
            "    pub static void bind(void *mem, void *ty)",
            "{"]
    for h in HOST_ORDER:
        body.append("    static struct %s %s;" % (h, HOSTS[h]["local"]))
    for h in HOST_ORDER:
        for field, rhs in HOSTS[h]["wires"]:
            body.append("    %s.%s = %s;"
                        % (HOSTS[h]["local"], field, rhs))
    for h in HOST_ORDER:
        body.append("    g_sem.%s = &%s;"
                    % (HOSTS[h]["slot"], HOSTS[h]["local"]))
    body.append("    PsSem::bind(&g_sem);")
    body.append("}")
    body.append("}")
    parts.append("\n".join(body))
    return "\n".join(parts) + "\n"


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)

    # one negative per migration point: the exact pre-migration shape of that
    # host (file-scope value plus the old g_* name in the binder).
    for h in HOST_ORDER:
        info = HOSTS[h]
        old = "g_" + info["slot"]
        src = POSITIVE.replace(
            "static struct PsSem g_sem;",
            "static struct %s %s;\nstatic struct PsSem g_sem;"
            % (h, old), 1)
        src = src.replace("    static struct %s %s;\n"
                          % (h, info["local"]), "")
        src = src.replace(info["local"], old)
        case("migration_" + h, src, False)

    # the local store of each migration point is required (drop it, keep uses)
    for h in HOST_ORDER:
        src = POSITIVE.replace("    static struct %s %s;\n"
                               % (h, HOSTS[h]["local"]), "")
        case("no_local_" + h, src, False)

    # each migration point must not keep a pointer/handle store
    for h in HOST_ORDER:
        src = POSITIVE.replace(
            "    static struct %s %s;\n" % (h, HOSTS[h]["local"]),
            "    static struct %s *%s;\n" % (h, HOSTS[h]["local"]))
        case("handle_store_" + h, src, False)

    # every callback wire is required (one per host, first field)
    for h in HOST_ORDER:
        info = HOSTS[h]
        field, rhs = info["wires"][0]
        src = POSITIVE.replace("    %s.%s = %s;\n"
                               % (info["local"], field, rhs), "")
        case("wire_lost_" + h, src, False)

    # the g_sem pointer wire of each host is required
    for h in HOST_ORDER:
        info = HOSTS[h]
        src = POSITIVE.replace("    g_sem.%s = &%s;\n"
                               % (info["slot"], info["local"]), "")
        case("g_sem_lost_" + h, src, False)

    # a g_sem pointer must target the matching local session
    src = POSITIVE.replace("    g_sem.own = &own_session;",
                           "    g_sem.own = &leak_session;", 1)
    case("g_sem_wrong_target", src, False)

    case("retired_name_comment_ok",
         POSITIVE.replace("namespace semantics;",
                          "namespace semantics;\n/* retired g_own etc */", 1),
         True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace semantics;",
                          "namespace semantics;\nstatic int g_extra2;\n", 1),
         False)
    case("missing_g_sem",
         POSITIVE.replace("static struct PsSem g_sem;\n", "", 1),
         False)
    case("binding_lost",
         POSITIVE.replace("PsSem::bind(&g_sem);\n", "", 1),
         False)
    case("extra_local_static",
         POSITIVE.replace(
             "    static struct PsOwnHooks own_session;",
             "    static struct PsOwnHooks own_session;\n"
             "    static struct PsOwnHooks other_session;", 1),
         False)
    case("new_unit_type",
         POSITIVE.replace("pub struct PeEntry {",
                          "pub struct ExtraType {\n}\n\n"
                          "pub struct PeEntry {", 1),
         False)
    case("field_added",
         POSITIVE.replace("pub struct PeEntry {\n}",
                          "pub struct PeEntry {\n    int extra;\n}", 1),
         False)
    case("field_removed",
         POSITIVE.replace("pub struct ParseEntry {\n    int unused;\n}",
                          "pub struct ParseEntry {\n}", 1),
         False)
    case("import_changed",
         POSITIVE.replace("import semantics::Memory;",
                          "import semantics::Other;", 1),
         False)
    case("new_impl",
         POSITIVE.replace("impl PeEntry {",
                          "impl PsSem {\n    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n}\n"
                          "impl PeEntry {", 1),
         False)
    case("g_sem_extra_field",
         POSITIVE.replace("    PsSem::bind(&g_sem);",
                          "    g_sem.other = 0;\n    PsSem::bind(&g_sem);",
                          1),
         False)
    case("missing_bind",
         POSITIVE.replace("void bind(void *mem, void *ty)",
                          "void other(void *mem, void *ty)"),
         False)

    failures = [f for f in failures if f is not None]
    if failures:
        for f in failures:
            print("peentry_state_check selftest: FAIL: " + f)
        return 1
    print("peentry_state_check selftest: ok (positive + one file-scope "
          "migration negative per each of the 5 hosts + one missing-local and "
          "one handle-store negative per host + per-host wire/g_sem-wire "
          "negatives + comment/extra-data/missing-g_sem/binding/extra-local/"
          "type/field/import/impl/g_sem-field/missing-bind negatives)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--check", action="store_true")
    g.add_argument("--selftest", action="store_true")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    path = os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        print("peentry_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("peentry_state_check: FAIL: " + f)
        return 1
    print("peentry_state_check: ok (no g_own/g_leak/g_probe/g_ty/g_extra in "
          "%s; exactly g_sem stays file-scope; the five hook tables are "
          "function-local statics in PeEntry::bind() with every wire kept)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
