#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle (D-119): five Stmt slice singletons are
function-scope.

`grammar/Stmt.h.ct` kept five file-scope (b) singleton stores for the `Stmt`
host's parse-stage slices (D-117 (b), register rows
`selfhost/ct-ast/grammar/Stmt.h.ct:250..254`):

    static struct StmtAgg g_agg;
    static struct StmtOwn g_own;
    static struct StmtBrace g_brace;
    static struct StmtAssign g_assign;
    static struct StmtSpecial g_special;

D-119 allows one bundle of up to 5 migrations when they are in the same file
and same host; these five are all `Stmt`'s slice singletons.  The slice
deletes the five file-scope definitions and holds the same process-lifetime
instances in five function-local `static struct StmtXxx xxx_session;`
declarations inside the existing `ct_stmt_bind(...)` binder, rewiring every
`&g_*` reference in that function to the matching local address.  The retained
`g_stmt` store is still wired exactly as before (`g_stmt.slices.* = &...`).

`--class b` drops 89 -> 84 (5 rows), `ns_stateful_types` stays 15, no new
file-scope data, no new (a) value, no new type/field/method/get() and no
`char *`/goto.  Each of the five structs carries its trait impl (StmtAggOps /
StmtOwnOps / StmtBraceOps / StmtAssignOps + StmtAssignBodyOps / StmtSpecialOps
+ StmtSpecialAttrOps), so the generated C's function-local statics carry the
trait vptr initialisers through the emitter's existing `emit_vptr_stmts`
path, verified by the two-round seed re-sign, `check-seed` and the statement
behaviour fixtures.  `g_pkg` / `g_pat` are not touched.

The checker pins: the five retired names gone from the code, the unit's only
file-scope data are the retained g_stmt, the six original file-scope types,
the five 5-field host layouts, exactly one ct_stmt_bind with exactly the five
function-local statics, the complete 30-link slice graph rewired to those
locals plus the retained g_stmt links, the seven trait declarations and seven
trait impls with their exact method sets (no static, no new get()), and no
inherent impl for the five hosts.

Usage:
  python3 tools/stmtslices_state_check.py --check
  python3 tools/stmtslices_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "Stmt.h.ct")

HOSTS = {
    "StmtAgg": {
        "local": "agg_session",
        "slot": "agg",
        "fields": ["struct Stmt *e", "struct StmtOwn *own",
                   "struct StmtBrace *brace", "struct StmtAssign *assign",
                   "struct StmtSpecial *special"],
        "use": "StmtAggOps",
        "traits": {"StmtAggOps": (3, 3)},
    },
    "StmtOwn": {
        "local": "own_session",
        "slot": "own",
        "fields": ["struct Stmt *e", "struct StmtAgg *agg",
                   "struct StmtBrace *brace", "struct StmtAssign *assign",
                   "struct StmtSpecial *special"],
        "use": "StmtOwnOps",
        "traits": {"StmtOwnOps": (15, 15)},
    },
    "StmtBrace": {
        "local": "brace_session",
        "slot": "brace",
        "fields": ["struct Stmt *e", "struct StmtAgg *agg",
                   "struct StmtOwn *own", "struct StmtAssign *assign",
                   "struct StmtSpecial *special"],
        "use": "StmtBraceOps",
        "traits": {"StmtBraceOps": (4, 4)},
    },
    "StmtAssign": {
        "local": "assign_session",
        "slot": "assign",
        "fields": ["struct Stmt *e", "struct StmtAgg *agg",
                   "struct StmtOwn *own", "struct StmtBrace *brace",
                   "struct StmtSpecial *special"],
        "use": "StmtAssignOps, StmtAssignBodyOps",
        "traits": {"StmtAssignOps": (7, 7),
                   "StmtAssignBodyOps": (1, 1)},
    },
    "StmtSpecial": {
        "local": "special_session",
        "slot": "special",
        "fields": ["struct Stmt *e", "struct StmtAgg *agg",
                   "struct StmtOwn *own", "struct StmtBrace *brace",
                   "struct StmtAssign *assign"],
        "use": "StmtSpecialOps, StmtSpecialAttrOps",
        "traits": {"StmtSpecialOps": (10, 10),
                   "StmtSpecialAttrOps": (3, 3)},
    },
}
HOST_NAMES = ["StmtAgg", "StmtOwn", "StmtBrace", "StmtAssign", "StmtSpecial"]
UNIT_FIELDS = dict((h, HOSTS[h]["fields"]) for h in HOSTS)
UNIT_FIELDS["StmtAggNs"] = []
UNIT_TYPES = sorted(UNIT_FIELDS)
RETIRED = ["g_agg", "g_own", "g_brace", "g_assign", "g_special"]
KEPT = ["g_stmt"]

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
    return [_member_name(h) for h, _ in _top_members(body)
            if not re.search(r"\bstatic\b", h)]


def _statics(body):
    return [_member_name(h) for h, _ in _top_members(body)
            if re.search(r"\bstatic\b", h)]


def _expected_wiring():
    """Complete expected binding statements for the five hosts."""
    out = []
    locals_ = dict((h, HOSTS[h]["local"]) for h in HOST_NAMES)
    targets = {"Stmt": "g_stmt"}
    targets.update(locals_)
    for h in HOST_NAMES:
        out.append("g_stmt.slices.%s = &%s" % (HOSTS[h]["slot"], locals_[h]))
    for h in HOST_NAMES:
        outer = locals_[h]
        for m in re.finditer(r"struct\s+(\w+)\s*\*\s*(\w+)",
                             " ; ".join(HOSTS[h]["fields"])):
            out.append("%s.%s = &%s" % (outer, m.group(2),
                                        targets[m.group(1)]))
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
            fails.append("struct %s lost its use %s;" % (h, info["use"]))

    bind_m = re.search(
        r"(?m)^void\s+ct_stmt_bind\s*\([^)]*\)\s*\{", code)
    if not bind_m:
        fails.append("ct_stmt_bind() definition is missing")
    else:
        body = _brace_body(code, bind_m.end() - 1)
        found = re.findall(r"\bstatic\s+struct\s+(Stmt[A-Za-z]*)\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want = sorted((h, HOSTS[h]["local"]) for h in HOST_NAMES)
        if sorted(found) != want:
            fails.append("ct_stmt_bind() function-local statics are %s, "
                         "expected %s" % (sorted(found), want))
        for h in HOST_NAMES:
            if re.search(r"\bstatic\s+struct\s+" + h
                         + r"\s*\*\s*[A-Za-z_][A-Za-z0-9_]*\s*;", body):
                fails.append("ct_stmt_bind() holds %s through a pointer store"
                             % h)
        for stmt in _expected_wiring():
            if not _has_stmt(body, stmt + ";"):
                fails.append("ct_stmt_bind() no longer wires `%s;`" % stmt)

    for h in HOST_NAMES:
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
            b = _impl_body(code, r"\b(?:impl|methods)\s+" + trait + r"\s*for\s+" + h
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
    parts = ["namespace grammar;"]
    for h in UNIT_TYPES:
        parts.append("pub struct %s;" % h)
    for h in UNIT_TYPES:
        if h == "StmtAggNs":
            parts.append("pub struct StmtAggNs {\n}")
            continue
        body = "\n".join("    %s;" % f for f in UNIT_FIELDS[h]) \
            if UNIT_FIELDS[h] else ""
        parts.append("pub struct %s {\n%s\n} use %s;"
                     % (h, body, HOSTS[h]["use"]))
    for h in HOSTS:
        for trait, (protos, _) in HOSTS[h]["traits"].items():
            if not any(("pub trait %s {" % trait) in p for p in parts):
                parts.append(_synthetic_trait(trait, protos))
            parts.append(_synthetic_impl(trait, h,
                                         HOSTS[h]["traits"][trait][1]))
    parts.append("static struct Stmt g_stmt;")
    lines = ["void ct_stmt_bind(void *arena, void *lex, void *sym, void *sup, void *ex)"]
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
            "static struct Stmt g_stmt;",
            "static struct %s %s;\nstatic struct Stmt g_stmt;" % (h, old), 1)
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

    # each migration point's slice wire must point at its own local
    for h in HOST_NAMES:
        info = HOSTS[h]
        src = POSITIVE.replace(
            "g_stmt.slices.%s = &%s;" % (info["slot"], info["local"]),
            "g_stmt.slices.%s = &g_stmt;" % info["slot"])
        case("reverted_slice_" + h, src, False)

    case("retired_name_comment_ok",
         POSITIVE.replace("namespace grammar;",
                          "namespace grammar;\n/* retired g_agg etc */", 1),
         True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace grammar;",
                          "namespace grammar;\nstatic int g_extra;\n", 1),
         False)
    case("missing_g_stmt",
         POSITIVE.replace("static struct Stmt g_stmt;\n", "", 1),
         False)
    case("extra_local_static",
         POSITIVE.replace("void ct_stmt_bind(void *arena, void *lex, void *sym, void *sup, void *ex)\n{",
                          "void ct_stmt_bind(void *arena, void *lex, void *sym, void *sup, void *ex)\n{\n"
                          "    static struct StmtAgg other;", 1),
         False)
    case("new_unit_type",
         POSITIVE.replace("pub struct StmtAggNs {\n}",
                          "pub struct ExtraType {\n}\n\n"
                          "pub struct StmtAggNs {\n}", 1),
         False)
    case("field_added",
         POSITIVE.replace("pub struct StmtAgg {\n",
                          "pub struct StmtAgg {\n    int extra;\n", 1),
         False)
    case("field_removed",
         POSITIVE.replace(
             "    struct StmtSpecial *special;\n} use StmtAggOps;",
             "} use StmtAggOps;", 1),
         False)
    case("use_clause_changed",
         POSITIVE.replace("} use StmtBraceOps;",
                          "} use StmtOwnOps;", 1),
         False)
    case("trait_method_lost",
         POSITIVE.replace(
             "    int m0(int a)\n    {\n        return a;\n    }\n"
             "    int m1(int a)\n    {\n        return a;\n    }\n"
             "    int m2(int a)\n    {\n        return a;\n    }\n",
             "    int m0(int a)\n    {\n        return a;\n    }\n"
             "    int m1(int a)\n    {\n        return a;\n    }\n", 1),
         False)
    case("trait_method_added",
         POSITIVE.replace("impl StmtBraceOps for StmtBrace {\n",
                          "impl StmtBraceOps for StmtBrace {\n"
                          "    int extra(int a)\n    {\n"
                          "        return a;\n    }\n", 1),
         False)
    case("trait_static_added",
         POSITIVE.replace("impl StmtSpecialOps for StmtSpecial {\n",
                          "impl StmtSpecialOps for StmtSpecial {\n"
                          "    static int helper(void)\n    {\n"
                          "        return 0;\n    }\n", 1),
         False)
    case("trait_prototype_removed",
         POSITIVE.replace(
             "pub trait StmtAggOps {\n    void m0(void);\n",
             "pub trait StmtAggOps {\n", 1),
         False)
    case("trait_impl_removed",
         POSITIVE.replace("impl StmtBraceOps for StmtBrace {",
                          "impl OtherOps for StmtBrace {"), False)
    case("inherent_get_added",
         POSITIVE.replace("impl StmtAggOps for StmtAgg {",
                          "impl StmtAgg {\n"
                          "    pub static struct StmtAgg *get(void)\n"
                          "    {\n        return 0;\n    }\n"
                          "}\nimpl StmtAggOps for StmtAgg {", 1),
         False)
    case("wrong_slice_target",
         POSITIVE.replace("g_stmt.slices.agg = &agg_session;",
                          "g_stmt.slices.agg = &own_session;"), False)
    case("wrong_field_target",
         POSITIVE.replace("agg_session.own = &own_session;",
                          "agg_session.own = &agg_session;"), False)
    case("missing_e_link",
         POSITIVE.replace("brace_session.e = &g_stmt;", ""), False)
    case("missing_bind",
         POSITIVE.replace(
             "void ct_stmt_bind(void *arena, void *lex, void *sym, void *sup, void *ex)",
             "void other(void *arena, void *lex, void *sym, void *sup, void *ex)"),
         False)

    if failures:
        for f in failures:
            print("stmtslices_state_check selftest: FAIL: " + f)
        return 1
    print("stmtslices_state_check selftest: ok (positive + one file-scope "
          "migration negative per each of the 5 hosts + one missing-local, "
          "one handle-store and one reverted-slice negative per host + "
          "comment/extra-data/extra-local/type/field/use/trait-method/static/"
          "prototype/impl/inherent-get/binding negatives)")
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
        print("stmtslices_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("stmtslices_state_check: FAIL: " + f)
        return 1
    print("stmtslices_state_check: ok (no g_agg/g_own/g_brace/g_assign/"
          "g_special in %s; exactly g_stmt stays file-scope; the five hosts "
          "are function-local statics in ct_stmt_bind with every wire kept; "
          "trait impl surfaces unchanged)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
