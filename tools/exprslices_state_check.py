#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: five Expr slice singletons are function-scope.

`grammar/Expr.h.ct` kept five (b) file-scope value definitions
`static struct ExprTemplate g_tmpl;`, `static struct ExprConvert g_conv;`,
`static struct ExprScan g_scan;`, `static struct ExprAtom g_atom;` and
`static struct ExprPostfix g_postfix;` (register rows at lines 346-350).  The
D-119 bundle deletes those five definitions and holds the same process-lifetime
instances in function-local `static` objects inside the existing
`ct_expr_bind()` binder (one per host, `tmpl_session` / `conv_session` /
`scan_session` / `atom_session` / `postfix_session`).  The binder still wires
every slice to `g_expr`, to each other and to the untouched file-scope
`g_chain`; `static struct ExprChain g_chain;` and `static struct Expr g_expr;`
stay file-scope for later slices.  `--class b` drops 99 -> 94 (five rows), the
register diffs to 0, `ns_stateful_types` stays 15, and no new type/field/
method/get()/`char *`/goto is introduced.

All five hosts carry trait impls, so their trait-vptr initialisers move into
the function-local statics through the emitter's existing `emit_vptr_stmts`
path (same as EmitBoundary.c's `entry`, StmtMatch.c's `match_host` and the
earlier stage II host slices); the two-round seed re-sign, `check-seed` and the
expression behaviour fixtures gate that.

The checker pins: no retired name in the code, exactly the two remaining
file-scope data definitions (`g_chain`, `g_expr`), exactly the unit's seven
original structs with unchanged layouts and `use` clauses, exactly the five
function-local static stores in `ct_expr_bind` and their complete wiring to
`g_expr`/`g_chain`/each other, no new/get() inherent impl for the five hosts,
and each trait declaration's prototype count and trait-impl instance-method
count (with no static added to a trait impl).

Usage:
  python3 tools/exprslices_state_check.py --check
  python3 tools/exprslices_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "Expr.h.ct")
UNIT_TYPES = ["ExprAtom", "ExprChain", "ExprConvert", "ExprNs", "ExprPostfix",
              "ExprScan", "ExprTemplate"]
RETIRED = ["g_tmpl", "g_conv", "g_scan", "g_atom", "g_postfix"]
KEPT = ["g_chain", "g_expr"]

HOSTS = {
    "ExprTemplate": {
        "local": "tmpl_session",
        "slot": "tmpl",
        "fields": ["struct Expr *e", "struct ExprConvert *conv",
                   "struct ExprScan *scan", "struct ExprAtom *atom",
                   "struct ExprPostfix *postfix", "struct ExprChain *chain"],
        "use": "ExprTemplateOps",
        "traits": {"ExprTemplateOps": (15, 16)},
    },
    "ExprConvert": {
        "local": "conv_session",
        "slot": "conv",
        "fields": ["struct Expr *e", "struct ExprTemplate *tmpl",
                   "struct ExprScan *scan", "struct ExprAtom *atom",
                   "struct ExprPostfix *postfix", "struct ExprChain *chain"],
        "use": "ExprConvertOps, ExprConvertArgOps",
        "traits": {"ExprConvertOps": (12, 13),
                   "ExprConvertArgOps": (1, 1)},
    },
    "ExprScan": {
        "local": "scan_session",
        "slot": "scan",
        "fields": ["struct Expr *e", "const char *vararg_warned[64]",
                   "int nvararg_warned", "struct ExprTemplate *tmpl",
                   "struct ExprConvert *conv", "struct ExprAtom *atom",
                   "struct ExprPostfix *postfix", "struct ExprChain *chain"],
        "use": "ExprScanOps",
        "traits": {"ExprScanOps": (17, 17)},
    },
    "ExprAtom": {
        "local": "atom_session",
        "slot": "atom",
        "fields": ["struct Expr *e", "struct ExprTemplate *tmpl",
                   "struct ExprConvert *conv", "struct ExprScan *scan",
                   "struct ExprPostfix *postfix", "struct ExprChain *chain"],
        "use": "ExprAtomOps, ExprAtomNameOps, ExprAtomPathOps, ExprAtomQualOps",
        "traits": {"ExprAtomOps": (8, 8), "ExprAtomNameOps": (7, 7),
                   "ExprAtomPathOps": (4, 4), "ExprAtomQualOps": (1, 1)},
    },
    "ExprPostfix": {
        "local": "postfix_session",
        "slot": "postfix",
        "fields": ["struct Expr *e", "struct ExprTemplate *tmpl",
                   "struct ExprConvert *conv", "struct ExprScan *scan",
                   "struct ExprAtom *atom", "struct ExprChain *chain"],
        "use": "ExprPostfixOps, ExprCallOps, ExprMemberOps, ExprPostfixTailOps",
        "traits": {"ExprPostfixOps": (6, 6), "ExprCallOps": (3, 3),
                   "ExprMemberOps": (4, 4), "ExprPostfixTailOps": (2, 2)},
    },
    "ExprChain": {
        "local": None,
        "slot": "chain",
        "fields": ["struct Expr *e", "struct ExprTemplate *tmpl",
                   "struct ExprConvert *conv", "struct ExprScan *scan",
                   "struct ExprAtom *atom", "struct ExprPostfix *postfix"],
        "use": "ExprChainOps",
        "traits": {"ExprChainOps": (7, 7)},
    },
}
HOST_NAMES = ["ExprTemplate", "ExprConvert", "ExprScan", "ExprAtom",
              "ExprPostfix"]
UNIT_FIELDS = dict((h, HOSTS[h]["fields"]) for h in HOSTS)
UNIT_FIELDS["ExprNs"] = []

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


def _impl_body(code, header):
    m = re.search(header + r"\s*\{", code)
    return _brace_body(code, m.end() - 1) if m else None


def _top_members(body):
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
        head = body[start:i].strip()
        content = _brace_body(body, i)
        out.append((head, content))
        i += len(content) + 2
    return out


def _member_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", head)
    return m.group(1) if m else None


def _instances(body):
    return [ _member_name(h) for h, _ in _top_members(body)
             if not re.search(r"\bstatic\b", h)]


def _statics(body):
    return [ _member_name(h) for h, _ in _top_members(body)
             if re.search(r"\bstatic\b", h)]


def _expected_wiring():
    """Complete expected binding statements for the five hosts + g_chain."""
    out = []
    locals_ = dict((h, HOSTS[h]["local"]) for h in HOST_NAMES)
    targets = {"Expr": "g_expr", "ExprChain": "g_chain"}
    targets.update(locals_)
    for h in HOST_NAMES:
        slot = HOSTS[h]["slot"]
        out.append("g_expr.slices.%s = &%s" % (slot, locals_[h]))
    for h in HOST_NAMES:
        outer = locals_[h]
        for m in re.finditer(r"struct\s+(Expr[A-Za-z]*)\s*\*\s*(\w+)",
                             " ; ".join(HOSTS[h]["fields"])):
            out.append("%s.%s = &%s" % (outer, m.group(2),
                                        targets[m.group(1)]))
    out.append("g_expr.slices.chain = &g_chain")
    out.append("g_chain.e = &g_expr")
    for m in re.finditer(r"struct\s+(Expr[A-Za-z]*)\s*\*\s*(\w+)",
                         " ; ".join(HOSTS["ExprChain"]["fields"])):
        if m.group(1) == "Expr":
            target = "g_expr"
        else:
            target = locals_[m.group(1)]
        out.append("g_chain.%s = &%s" % (m.group(2), target))
    return out


def _has_stmt(body, stmt):
    return re.search(r"\s+".join(re.escape(w) for w in stmt.split()), body) \
        is not None


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = sorted(r["name"] for r in rows)
    if got != sorted(KEPT):
        fails.append("the unit file-scope data definitions are %s, expected "
                     "exactly %s" % (got, sorted(KEPT)))
    for name in RETIRED:
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)

    structs = dg._structs(src)
    if sorted(structs) != UNIT_TYPES:
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), UNIT_TYPES))
    else:
        for name in UNIT_TYPES:
            fields = [h.strip() for h in structs[name][1]]
            if fields != UNIT_FIELDS[name]:
                fails.append("%s fields are %s, expected %s"
                             % (name, fields, UNIT_FIELDS[name]))
    for h, info in HOSTS.items():
        if not re.search(r"pub\s+struct\s+" + h
                         + r"\s*\{[^}]*\}\s*use\s+" + info["use"] + r"\s*;",
                         code):
            fails.append("struct %s lost its use %s;"
                         % (h, info["use"]))

    bind_m = re.search(
        r"(?m)^void\s+ct_expr_bind\s*\([^)]*\)\s*\{", code)
    if not bind_m:
        fails.append("ct_expr_bind() definition is missing")
    else:
        body = _brace_body(code, bind_m.end() - 1)
        found = re.findall(r"\bstatic\s+struct\s+(Expr[A-Za-z]*)\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want = sorted((h, HOSTS[h]["local"]) for h in HOST_NAMES)
        if sorted(found) != want:
            fails.append("ct_expr_bind() function-local statics are %s, "
                         "expected %s" % (sorted(found), want))
        for h in HOST_NAMES:
            if re.search(r"\bstatic\s+struct\s+" + h
                         + r"\s*\*\s*[A-Za-z_][A-Za-z0-9_]*\s*;", body):
                fails.append("ct_expr_bind() holds %s through a pointer store"
                             % h)
        for stmt in _expected_wiring():
            if not _has_stmt(body, stmt + ";"):
                fails.append("ct_expr_bind() no longer wires `%s;`" % stmt)

    for h in HOST_NAMES + ["ExprChain"]:
        if re.search(r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\s+" + h + r"\s*\{",
                     code):
            fails.append("an inherent impl (e.g. a new get()) was added for "
                         + h)
        for trait, (protos, methods) in HOSTS[h]["traits"].items():
            decl = _impl_body(code, r"\bpub\s+trait\s+" + trait + r"\b")
            if decl is None:
                fails.append("trait %s declaration is missing" % trait)
            else:
                found = re.findall(
                    r"(?m)^[ \t]*(?:int|void|long)\s+"
                    r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", decl)
                if len(found) != protos:
                    fails.append("trait %s has %d prototypes, expected %d"
                                 % (trait, len(found), protos))
            count = len(re.findall(
                r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\b[^\n{]*\bfor\s+" + h
                + r"\b", code))
            blocks = re.findall(
                r"\b(?:impl|methods)\s+" + trait + r"\s+for\s+" + h + r"\s*\{", code)
            if len(blocks) != 1:
                fails.append("expected one impl %s for %s, found %d"
                             % (trait, h, len(blocks)))
                continue
            if count < 1:
                fails.append("trait impl count for %s dropped" % h)
            b = _impl_body(code, r"\b(?:impl|methods)\s+" + trait + r"\s+for\s+" + h
                           + r"\b")
            inst = _instances(b)
            if len(inst) != methods:
                fails.append("impl %s for %s has %d instance methods, "
                             "expected %d" % (trait, h, len(inst), methods))
            if _statics(b):
                fails.append("a static method was added to impl %s for %s"
                             % (trait, h))
    return fails


# --- selftest fixtures -----------------------------------------------------
def _synthetic_trait(name, count):
    lines = ["pub trait %s {" % name]
    lines += ["    void m%d(void);" % i for i in range(count)]
    lines.append("}")
    return "\n".join(lines) + "\n"


def _synthetic_impl(trait, host, count):
    lines = ["impl %s for %s {" % (trait, host)]
    for i in range(count):
        lines += ["    int m%d(int a)" % i,
                  "    {",
                  "        return a;",
                  "    }"]
    lines.append("}")
    return "\n".join(lines) + "\n"


def _positive():
    parts = ["namespace grammar;", "pub struct Expr;",
             "static struct ExprChain g_chain;",
             "static struct Expr g_expr;"]
    for h in UNIT_TYPES:
        if h == "ExprNs":
            parts.append("pub struct ExprNs {\n}")
            continue
        body = "\n".join("    %s;" % f for f in UNIT_FIELDS[h]) \
            if UNIT_FIELDS[h] else ""
        parts.append("pub struct %s {\n%s\n} use %s;"
                     % (h, body, HOSTS[h]["use"]))
    for h in HOSTS:
        for trait, (protos, _) in HOSTS[h]["traits"].items():
            if h == "ExprChain" or h in HOST_NAMES:
                if not any(("pub trait %s {" % trait) in p for p in parts):
                    parts.append(_synthetic_trait(trait, protos))
                parts.append(_synthetic_impl(trait, h,
                                             HOSTS[h]["traits"][trait][1]))
    lines = ["void ct_expr_bind(void *arena)"]
    lines.append("{")
    for h in HOST_NAMES:
        lines.append("    static struct %s %s;"
                     % (h, HOSTS[h]["local"]))
    for stmt in _expected_wiring():
        lines.append("    %s;" % stmt)
    lines.append("}")
    parts.append("\n".join(lines) + "\n")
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
    for h in HOST_NAMES:
        info = HOSTS[h]
        old = "g_" + info["slot"]
        src = POSITIVE.replace(
            "static struct Expr g_expr;",
            "static struct %s %s;\nstatic struct Expr g_expr;" % (h, old), 1)
        src = src.replace("    static struct %s %s;\n"
                          % (h, info["local"]), "")
        src = src.replace(info["local"], old)
        case("migration_" + h, src, False)

    # the local store of each migration point is required (drop it, keep uses)
    for h in HOST_NAMES:
        src = POSITIVE.replace("    static struct %s %s;\n"
                               % (h, HOSTS[h]["local"]), "")
        case("no_local_" + h, src, False)

    # each migration point must not keep a pointer/handle store
    for h in HOST_NAMES:
        src = POSITIVE.replace(
            "    static struct %s %s;\n" % (h, HOSTS[h]["local"]),
            "    static struct %s *%s;\n" % (h, HOSTS[h]["local"]))
        case("handle_store_" + h, src, False)

    case("retired_name_comment_ok",
         POSITIVE.replace("namespace grammar;",
                          "namespace grammar;\n/* retired g_tmpl etc */", 1),
         True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace grammar;",
                          "namespace grammar;\nstatic int g_extra;\n", 1),
         False)
    case("missing_g_chain",
         POSITIVE.replace("static struct ExprChain g_chain;\n", "", 1),
         False)
    case("extra_local_static",
         POSITIVE.replace("void ct_expr_bind(void *arena)\n{",
                          "void ct_expr_bind(void *arena)\n{\n"
                          "    static struct ExprTemplate other;", 1),
         False)
    case("new_unit_type",
         POSITIVE.replace("pub struct ExprNs {",
                          "pub struct ExtraType {\n}\n\n"
                          "pub struct ExprNs {", 1),
         False)
    case("field_added",
         POSITIVE.replace("pub struct ExprAtom {\n",
                          "pub struct ExprAtom {\n    int extra;\n", 1),
         False)
    case("field_removed",
         POSITIVE.replace(
             "    struct ExprChain *chain;\n} use ExprAtomOps,",
             "} use ExprAtomOps,", 1),
         False)
    case("use_clause_changed",
         POSITIVE.replace("} use ExprPostfixOps,",
                          "} use ExprChainOps,", 1),
         False)
    case("trait_method_lost",
         POSITIVE.replace(
             "    int m0(int a)\n    {\n        return a;\n    }\n"
             "    int m1(int a)\n    {\n        return a;\n    }\n",
             "    int m0(int a)\n    {\n        return a;\n    }\n", 1),
         False)
    case("trait_method_added",
         POSITIVE.replace("impl ExprChainOps for ExprChain {\n",
                          "impl ExprChainOps for ExprChain {\n"
                          "    int extra(int a)\n    {\n"
                          "        return a;\n    }\n", 1),
         False)
    case("trait_static_added",
         POSITIVE.replace("impl ExprChainOps for ExprChain {\n",
                          "impl ExprChainOps for ExprChain {\n"
                          "    static int helper(void)\n    {\n"
                          "        return 0;\n    }\n", 1),
         False)
    case("trait_prototype_removed",
         POSITIVE.replace(
             "pub trait ExprTemplateOps {\n    void m0(void);\n",
             "pub trait ExprTemplateOps {\n", 1),
         False)
    case("trait_impl_removed",
         POSITIVE.replace("impl ExprAtomOps for ExprAtom {",
                          "impl OtherOps for ExprAtom {"), False)
    case("inherent_get_added",
         POSITIVE.replace("impl ExprTemplateOps for ExprTemplate {",
                          "impl ExprTemplate {\n"
                          "    pub static struct ExprTemplate *get(void)\n"
                          "    {\n        return 0;\n    }\n"
                          "}\nimpl ExprTemplateOps for ExprTemplate {", 1),
         False)
    case("wrong_slice_target",
         POSITIVE.replace("g_expr.slices.tmpl = &tmpl_session;",
                          "g_expr.slices.tmpl = &conv_session;"), False)
    case("wrong_field_target",
         POSITIVE.replace("tmpl_session.conv = &conv_session;",
                          "tmpl_session.conv = &scan_session;"), False)
    case("missing_chain_slice",
         POSITIVE.replace("g_expr.slices.chain = &g_chain;", ""), False)
    case("chain_wired_to_local",
         POSITIVE.replace("g_chain.tmpl = &tmpl_session;",
                          "g_chain.tmpl = &g_chain;"), False)
    case("missing_bind",
         POSITIVE.replace("void ct_expr_bind(void *arena)", "void other(void *arena)"),
         False)

    if failures:
        for f in failures:
            print("exprslices_state_check selftest: FAIL: " + f)
        return 1
    print("exprslices_state_check selftest: ok (positive + one file-scope "
          "migration negative per each of the 5 hosts + one missing-local and "
          "one handle-store negative per host + comment/extra-data/extra-"
          "local/type/field/use/trait-method/static/prototype/impl/inherent-"
          "get/binding negatives)")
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
        print("exprslices_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("exprslices_state_check: FAIL: " + f)
        return 1
    print("exprslices_state_check: ok (no g_tmpl/g_conv/g_scan/g_atom/"
          "g_postfix in %s; exactly g_chain/g_expr stay file-scope; the five "
          "hosts are function-local statics in ct_expr_bind with every wire "
          "kept; trait impl surfaces unchanged)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
