#!/usr/bin/env python3
"""SH-209 DG-09 stage II (D-119 bundle): five Parser slice singletons are
function-scope.

`grammar/Parser.h.ct` kept five file-scope (b) singleton stores for the
`Parser` host's parse-stage slices (D-117 (b), register rows
`selfhost/ct-ast/grammar/Parser.h.ct:249..253`):

    static struct ParseTrait g_tr;
    static struct ParseGeneric g_gen;
    static struct ParseEnum g_en;
    static struct ParseImpl g_imp;
    static struct ParseBody g_body;

D-119 allows one bundle of up to 5 migrations when they are in the same file
and same host; these five are all `Parser`'s slice singletons.  The slice
deletes the five file-scope definitions and holds the same process-lifetime
instances in five function-local `static struct ParseXxx xxx_session;`
declarations inside the existing `ct_parse_bind(...)` binder, rewiring every
`&g_*` reference in that function to the matching local address.  The
retained `g_parse` and `g_parse_decl` stores are still wired exactly as
before (`g_parse.decl = &g_parse_decl; g_parse_decl.p = &g_parse;`).

`--class b` drops 99 -> 94 (5 rows), `ns_stateful_types` stays 15, no new
file-scope data, no new (a) value, no new type/field/method/get() and no
`char *`/goto.  Each of the five structs carries one trait impl
(`ParseTraitOps` / `ParseGenericOps` / `ParseEnumOps` / `ParseImplOps` +
`ParseFuncOps` / `ParseBodyOps` + `ParseFieldOps`), so the generated C's
function-local statics carry the trait vptr initialisers through the
emitter's existing `emit_vptr_stmts` path, verified by the two-round seed
re-sign, `check-seed` and the parser behaviour fixtures.  `g_pkg` / `g_pat`
are not touched.

The checker pins: the five retired names gone from the code, the unit's only
file-scope data are the retained g_parse / g_parse_decl, the 13 original
file-scope types, the five 5-field host layouts, exactly one ct_parse_bind
with exactly the five function-local statics, the complete 30-link slice
graph rewired to those locals plus the two retained links, the seven trait
declarations and seven trait impls with their exact method sets (no static,
no new get()), and no inherent impl for the five hosts.

Usage:
  python3 tools/parserslices_state_check.py --check
  python3 tools/parserslices_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "Parser.h.ct")

HOSTS = {
    "ParseTrait": ("tr", "tr_session",
                   [("p", "Parser"), ("gen", "ParseGeneric"),
                    ("en", "ParseEnum"), ("imp", "ParseImpl"),
                    ("body", "ParseBody")]),
    "ParseGeneric": ("gen", "gen_session",
                     [("p", "Parser"), ("tr", "ParseTrait"),
                      ("en", "ParseEnum"), ("imp", "ParseImpl"),
                      ("body", "ParseBody")]),
    "ParseEnum": ("en", "en_session",
                  [("p", "Parser"), ("tr", "ParseTrait"),
                   ("gen", "ParseGeneric"), ("imp", "ParseImpl"),
                   ("body", "ParseBody")]),
    "ParseImpl": ("imp", "imp_session",
                  [("p", "Parser"), ("tr", "ParseTrait"),
                   ("gen", "ParseGeneric"), ("en", "ParseEnum"),
                   ("body", "ParseBody")]),
    "ParseBody": ("body", "body_session",
                  [("p", "Parser"), ("tr", "ParseTrait"),
                   ("gen", "ParseGeneric"), ("en", "ParseEnum"),
                   ("imp", "ParseImpl")]),
}
USE = {
    "ParseTrait": "ParseTraitOps",
    "ParseGeneric": "ParseGenericOps",
    "ParseEnum": "ParseEnumOps",
    "ParseImpl": "ParseImplOps, ParseFuncOps",
    "ParseBody": "ParseBodyOps, ParseFieldOps",
}
RETIRED = ["g_tr", "g_gen", "g_en", "g_imp", "g_body"]
EXPECTED_TYPES = {
    "CallTemps", "ParseBody", "ParseDecl", "ParseEnum", "ParseGeneric",
    "ParseImpl", "ParseSlices", "ParseState", "ParseTables", "ParseTrait",
    "Parser", "ParserScratch", "ParserWire",
}
KEPT_GLOBALS = {"g_parse": "b", "g_parse_decl": "b"}
TRAITS = {
    "ParseTraitOps": ["trait_sig_text", "trait_method_params_match",
                      "trait_method_dup", "trait_index_marker",
                      "parse_trait_body", "ptr_method"],
    "ParseGenericOps": ["impl_declares", "check_generic_bounds",
                        "check_struct_bounds", "check_trait_bounds",
                        "tmpl_raw_scan", "check_tmpl_value_positions",
                        "parse_trait_inst_args", "enum_adt_ahead"],
    "ParseEnumOps": ["ped_early_tmpl", "ped_tparams", "ped_payload",
                     "ped_adt_variants", "ped_adt_template", "ped_enum_consts"],
    "ParseImplOps": ["pim_sig_check", "pim_abi_marker_ahead",
                     "pim_method_node", "pim_missing_check", "pim_drop_scan",
                     "pim_inherent", "pim_dup_check", "ptr_tparams",
                     "pfun_tparams", "pfun_proto"],
    "ParseFuncOps": ["pfun_global_var", "pii_type_args", "pii_use_clause",
                     "pii_tparams", "pii_self_type", "pii_new_impl"],
    "ParseBodyOps": ["borrow_struct_of", "check_borrow_param",
                     "raw_text_node", "parser_record_use_clause",
                     "parser_out_index", "parser_out_report",
                     "parser_out_scan", "parser_out_scan_chain",
                     "parser_out_check_body", "parser_record_body_ahead",
                     "parser_register_field", "parser_ensure_pend_fields",
                     "parser_parse_anon_member"],
    "ParseFieldOps": ["parser_parse_field_def", "parser_parse_use_list"],
}
IMPLS = [
    ("ParseTraitOps", "ParseTrait"),
    ("ParseGenericOps", "ParseGeneric"),
    ("ParseEnumOps", "ParseEnum"),
    ("ParseImplOps", "ParseImpl"),
    ("ParseFuncOps", "ParseImpl"),
    ("ParseBodyOps", "ParseBody"),
    ("ParseFieldOps", "ParseBody"),
]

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


def _top_members(body):
    """Top-level member heads (method definitions) inside an impl body."""
    i, n, out = 0, len(body), []
    while i < n:
        while i < n and body[i].isspace():
            i += 1
        if i >= n:
            break
        start = i
        while i < n and body[i] != "{":
            i += 1
        if i >= n:
            break
        out.append(body[start:i].strip())
        depth = 0
        while i < n:
            if body[i] == "{":
                depth += 1
            elif body[i] == "}":
                depth -= 1
                if depth == 0:
                    i += 1
                    break
            i += 1
    return out


def _member_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", head)
    return m.group(1) if m else None


def _host_fields(code, name):
    m = re.search(r"pub\s+struct\s+" + name + r"\s*\{(.*?)\}\s*use\s+([^;]+);",
                  code, re.S)
    if not m:
        return None, None
    fields = []
    for line in m.group(1).splitlines():
        line = line.strip()
        if not line or ";" not in line:
            continue
        stmt = line.split(";")[0].strip()
        stmt = re.sub(r"\[[^\]]*\]\s*$", "", stmt)
        mm = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", stmt)
        if mm:
            fields.append(mm.group(1))
    return fields, m.group(2).strip()


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = {r["name"]: r["class"] for r in rows}
    for name in RETIRED:
        if name in got:
            fails.append("the retired %s definition is still at file scope" % name)
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)
    for name, klass in KEPT_GLOBALS.items():
        if got.get(name) != klass:
            fails.append("retained file-scope data %s changed: %r"
                         % (name, got.get(name)))
    extra = set(got) - set(KEPT_GLOBALS) - set(RETIRED)
    if extra:
        fails.append("the unit gained file-scope data: %s" % sorted(extra))

    structs = dg._structs(src)
    if set(structs) != EXPECTED_TYPES:
        fails.append("the unit's file-scope type set changed: added=%s "
                     "removed=%s" % (sorted(set(structs) - EXPECTED_TYPES),
                                     sorted(EXPECTED_TYPES - set(structs))))

    for name in sorted(HOSTS):
        want = [f for f, _ in HOSTS[name][2]]
        fields, use = _host_fields(code, name)
        if fields != want:
            fails.append("%s fields changed: %s" % (name, fields))
        if use != USE[name]:
            fails.append("%s use clause changed: %r" % (name, use))

    bind = list(re.finditer(
        r"\bvoid\s+ct_parse_bind\s*\(\s*void\s*\*arena\s*,\s*void\s*\*lex\s*,"
        r"\s*void\s*\*sym\s*,\s*void\s*\*build_mode\s*,"
        r"\s*void\s*\*check_mode\s*\)\s*\{", code))
    if len(bind) != 1:
        fails.append("expected exactly one ct_parse_bind() implementation, "
                     "found %d" % len(bind))
    else:
        body = _brace_body(code, bind[0].end() - 1)
        local_decls = re.findall(
            r"\bstatic\s+struct\s+([A-Za-z_][A-Za-z0-9_]*)\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want_locals = [(h, HOSTS[h][1]) for h in sorted(HOSTS)]
        if sorted(local_decls) != sorted(want_locals):
            fails.append("ct_parse_bind() function-local statics are %s, "
                         "expected exactly %s" % (local_decls, want_locals))
        for host in sorted(HOSTS):
            slice_name, session = HOSTS[host][0], HOSTS[host][1]
            if not re.search(r"\bg_parse\s*\.\s*slices\s*\.\s*" + slice_name
                             + r"\s*=\s*&\s*" + session + r"\s*;", body):
                fails.append("ct_parse_bind() does not bind g_parse.slices.%s "
                             "to &%s" % (slice_name, session))
            for field, target in HOSTS[host][2]:
                rhs = "g_parse" if target == "Parser" else HOSTS[target][1]
                pat = (r"\b" + session + r"\s*\.\s*" + field + r"\s*=\s*&\s*"
                       + rhs + r"\s*;")
                if not re.search(pat, body):
                    fails.append("ct_parse_bind() does not wire %s.%s to &%s"
                                 % (session, field, rhs))
        if not re.search(r"\bg_parse\s*\.\s*decl\s*=\s*&\s*g_parse_decl\s*;",
                         body):
            fails.append("ct_parse_bind() no longer wires g_parse.decl to "
                         "&g_parse_decl")
        if not re.search(r"\bg_parse_decl\s*\.\s*p\s*=\s*&\s*g_parse\s*;", body):
            fails.append("ct_parse_bind() no longer wires g_parse_decl.p to "
                         "&g_parse")

    for trait, methods in sorted(TRAITS.items()):
        tm = re.search(r"\bpub\s+trait\s+" + trait + r"\s*\{(.*?)\}", code, re.S)
        if not tm:
            fails.append("the %s trait declaration is gone" % trait)
        else:
            decl = re.findall(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", tm.group(1))
            if decl != methods:
                fails.append("%s trait declarations changed: %s"
                             % (trait, decl))

    for trait, host in IMPLS:
        blocks = [m for m in re.finditer(
            r"\b(?:impl|methods)\s+" + trait + r"\s+for\s+" + host + r"\s*\{", code)]
        if len(blocks) != 1:
            fails.append("expected exactly one impl %s for %s block, found %d"
                         % (trait, host, len(blocks)))
            continue
        body = _brace_body(code, blocks[0].end() - 1)
        members = _top_members(body)
        if any(re.search(r"\bstatic\b", m) for m in members):
            fails.append("impl %s for %s gained a static member" % (trait, host))
        names = [_member_name(m) for m in members]
        if names != TRAITS[trait]:
            fails.append("impl %s for %s methods changed: %s"
                         % (trait, host, names))

    for host in sorted(HOSTS):
        if re.search(r"\b(?:impl|methods)\s+" + host + r"\s*\{", code):
            fails.append("the %s hosts gained an inherent impl" % host)

    return fails


# --- selftest fixtures -----------------------------------------------------
def _fixture():
    parts = ["namespace grammar;\n"]
    for trait, methods in sorted(TRAITS.items()):
        parts.append("pub trait %s {\n" % trait)
        for name in methods:
            parts.append("    int %s(void);\n" % name)
        parts.append("}\n")
    for name in sorted(EXPECTED_TYPES):
        if name in HOSTS:
            continue
        parts.append("pub struct %s {\n}\n" % name)
    for name in sorted(HOSTS):
        parts.append("pub struct %s {\n" % name)
        for field, target in HOSTS[name][2]:
            parts.append("    struct %s *%s;\n" % (target, field))
        parts.append("} use %s;\n" % USE[name])
    parts.append("static struct Parser g_parse;\n")
    parts.append("static struct ParseDecl g_parse_decl;\n")
    for trait, host in IMPLS:
        parts.append("impl %s for %s {\n" % (trait, host))
        for name in TRAITS[trait]:
            parts.append("    int %s(void) { return 0; }\n" % name)
        parts.append("}\n")
    parts.append(
        "void ct_parse_bind(void *arena, void *lex, void *sym, "
        "void *build_mode, void *check_mode)\n{\n")
    for name in sorted(HOSTS):
        parts.append("    static struct %s %s;\n" % (name, HOSTS[name][1]))
    for name in sorted(HOSTS):
        slice_name, session = HOSTS[name][0], HOSTS[name][1]
        parts.append("    g_parse.slices.%s = &%s;\n" % (slice_name, session))
        for field, target in HOSTS[name][2]:
            rhs = "g_parse" if target == "Parser" else HOSTS[target][1]
            parts.append("    %s.%s = &%s;\n" % (session, field, rhs))
    parts.append("    g_parse.decl = &g_parse_decl;\n")
    parts.append("    g_parse_decl.p = &g_parse;\n")
    parts.append("}\n")
    return "".join(parts)


POSITIVE = _fixture()


def selftest():
    failures = []

    def case(name, src, want_ok):
        fails = check_source(src)
        if want_ok and fails:
            failures.append("%s: expected pass, got %s" % (name, fails))
        if not want_ok and not fails:
            failures.append("%s: expected failure, got pass" % name)

    case("positive", POSITIVE, True)
    # Each of the five migration points: a file-scope definition, a missing
    # function-local store, and a reverted cross link must each be red.
    for name in sorted(HOSTS):
        session = HOSTS[name][1]
        defn = "static struct %s g_%s;\n" % (name, HOSTS[name][0])
        case("retired_definition_" + name, POSITIVE.replace(
            "static struct Parser g_parse;\n",
            "static struct Parser g_parse;\n" + defn), False)
        case("missing_local_" + name, POSITIVE.replace(
            "    static struct %s %s;\n" % (name, session), ""), False)
        old = "g_" + HOSTS[name][0]
        case("reverted_link_" + name, POSITIVE.replace(
            "    g_parse.slices.%s = &%s;\n" % (HOSTS[name][0], session),
            "    g_parse.slices.%s = &%s;\n" % (HOSTS[name][0], old)), False)
    case("retired_in_comment_ok", POSITIVE.replace(
        "impl ParseTraitOps for ParseTrait {",
        "/* was g_tr/g_gen/g_en/g_imp/g_body */\n"
        "impl ParseTraitOps for ParseTrait {"), True)
    case("handle_local_store", POSITIVE.replace(
        "    static struct ParseTrait tr_session;\n",
        "    static struct ParseTrait *tr_session;\n"), False)
    case("extra_local_store", POSITIVE.replace(
        "    static struct ParseTrait tr_session;\n",
        "    static struct ParseTrait tr_session;\n"
        "    static struct ParseTrait other;\n"), False)
    case("local_store_outside_bind", POSITIVE.replace(
        "static struct Parser g_parse;\n",
        "static struct Parser g_parse;\nstatic struct ParseTrait tr_session;\n"),
        False)
    case("g_parse_removed", POSITIVE.replace(
        "static struct Parser g_parse;\n", ""), False)
    case("g_parse_decl_removed", POSITIVE.replace(
        "static struct ParseDecl g_parse_decl;\n", ""), False)
    case("g_parse_decl_link_broken", POSITIVE.replace(
        "    g_parse.decl = &g_parse_decl;\n", ""), False)
    case("slice_bind_missing", POSITIVE.replace(
        "    g_parse.slices.tr = &tr_session;\n", ""), False)
    case("slice_field_dropped", POSITIVE.replace(
        "    struct ParseBody *body;\n", "", 1), False)
    case("slice_field_added", POSITIVE.replace(
        "    struct ParseBody *body;\n",
        "    struct ParseBody *body;\n    int extra;\n", 1), False)
    case("new_unit_type", POSITIVE.replace(
        "static struct Parser g_parse;\n",
        "pub struct ExtraKind {\n}\nstatic struct Parser g_parse;\n"), False)
    case("new_file_scope_data", POSITIVE.replace(
        "static struct Parser g_parse;\n",
        "static int g_extra_count;\nstatic struct Parser g_parse;\n"), False)
    case("trait_method_removed", POSITIVE.replace(
        "    int trait_sig_text(void) { return 0; }\n", ""), False)
    case("trait_method_added", POSITIVE.replace(
        "    int trait_sig_text(void) { return 0; }\n",
        "    int get(void) { return 0; }\n"
        "    int trait_sig_text(void) { return 0; }\n"), False)
    case("trait_static_added", POSITIVE.replace(
        "    int trait_sig_text(void) { return 0; }\n",
        "    static int trait_sig_text(void) { return 0; }\n"), False)
    case("trait_impl_gone", POSITIVE.replace(
        "impl ParseTraitOps for ParseTrait {",
        "impl OtherOps for ParseTrait {"), False)
    case("trait_decl_removed", POSITIVE.replace(
        "    int trait_sig_text(void);\n", ""), False)
    case("inherent_impl_added", POSITIVE.replace(
        "impl ParseTraitOps for ParseTrait {",
        "impl ParseTrait {\n    int extra(void) { return 0; }\n}\n"
        "impl ParseTraitOps for ParseTrait {"), False)

    if failures:
        for f in failures:
            print("SELFTEST FAIL: " + f)
        return 1
    print("parserslices_state_check selftest: %d cases ok" % (1 + 5 * 3 + 18))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        return selftest()
    if not a.check:
        ap.print_help()
        return 2
    path = os.path.join(ROOT, TARGET)
    try:
        src = open(path, encoding="utf-8").read()
    except OSError as e:
        print("parserslices_state_check: %s" % e)
        return 2
    fails = check_source(src)
    if fails:
        for f in fails:
            print("VIOLATION: " + f)
        return 1
    print("parserslices_state_check: Parser.h.ct has no g_tr/g_gen/g_en/"
          "g_imp/g_body file-scope value and ct_parse_bind() holds the five "
          "function-local statics")
    return 0


if __name__ == "__main__":
    sys.exit(main())
