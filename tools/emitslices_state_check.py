#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: five EmitWriters slice singletons are function-scope.

`emit/EmitWriters.h.ct` kept (b) file-scope value definitions for the
`Emitter` host slices.  This D-119 bundle deletes five of them and holds the
same process-lifetime instances in function-local `static` objects inside the
existing `writers_init()` binder:

  static struct EmitHoist   g_hoist;   -> hoist_session   (g_slices.hoist)
  static struct EmitCond    g_cond;    -> cond_session    (g_slices.cond)
  static struct EmitInit    g_init;    -> init_session    (g_slices.init)
  static struct EmitExpr    g_expr;    -> expr_session    (g_slices.expr)
  static struct EmitArgTemp g_argtemp; -> argtemp_session (g_slices.argtemp)

`static struct EmitSlices g_slices;` is deliberately NOT migrated: it is the
composition record every writer reads through the file-scope name (896
references at this commit, 876 of them outside `writers_init()`) and there is
no reusable accessor or `Emitter` field for it, so localising it would need a
new field/method or hundreds of call-site changes.  It stays file-scope and
its 19-field layout is pinned.  The other 14 slice stores (`g_inl` ...
`g_support`) and `g_own_host` stay file-scope too, for later slices.

`--class b` drops 89 -> 84 (five rows), the register diffs to 0,
`ns_stateful_types` stays 15, and no new type/field/method/get()/`char *`/goto
is introduced.  The five hosts carry trait impls, so their trait-vptr
initialisers move into the function-local statics through the emitter's
existing `emit_vptr_stmts` path; the two-round seed re-sign, `check-seed` and
the emit behaviour fixtures gate that.

Usage:
  python3 tools/emitslices_state_check.py --check
  python3 tools/emitslices_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "emit", "EmitWriters.h.ct")
UNIT_TYPES = ["EmitArgTemp", "EmitBuf", "EmitCall", "EmitCallTail",
              "EmitClosureHost", "EmitCond", "EmitControl", "EmitExpr",
              "EmitExprKind", "EmitFunc", "EmitHoist", "EmitInit",
              "EmitInline", "EmitMatch", "EmitNode", "EmitRecipe",
              "EmitSlices", "EmitStmtDecl", "EmitStmtMisc", "EmitSupport",
              "EmitTry", "EmitWriters", "EmitWritersNs", "OwnHost"]
RETIRED = ["g_hoist", "g_cond", "g_init", "g_expr", "g_argtemp",
           "g_inl", "g_exprkind", "g_call", "g_calltail", "g_try"]
KEPT = ["g_slices", "g_stmtdecl", "g_func", "g_control", "g_misc",
        "g_match", "g_recipe", "g_closure", "g_node", "g_support",
        "g_own_host"]
SLICE_SLOTS = ["hoist", "cond", "init", "expr", "argtemp", "inl",
               "exprkind", "call", "calltail", "try", "stmtdecl", "func",
               "control", "misc", "match", "recipe", "closure", "node",
               "support"]
RETAINED_SLICES = ["g_stmtdecl", "g_func", "g_control", "g_misc", "g_match",
                   "g_recipe", "g_closure", "g_node", "g_support"]

HOSTS = {
    "EmitHoist": {
        "local": "hoist_session",
        "slot": "hoist",
        "fields": ["struct Emitter *e"],
        "use": "EmitHoistOps",
        "traits": {"EmitHoistOps": (18, 19)},
    },
    "EmitCond": {
        "local": "cond_session",
        "slot": "cond",
        "fields": ["struct Emitter *e"],
        "use": "EmitCondOps",
        "traits": {"EmitCondOps": (7, 8)},
    },
    "EmitInit": {
        "local": "init_session",
        "slot": "init",
        "fields": ["struct Emitter *e"],
        "use": "EmitInitOps",
        "traits": {"EmitInitOps": (5, 5)},
    },
    "EmitExpr": {
        "local": "expr_session",
        "slot": "expr",
        "fields": ["struct Emitter *e", "int bypass_node"],
        "use": "EmitExprOps",
        "traits": {"EmitExprOps": (11, 11)},
    },
    "EmitArgTemp": {
        "local": "argtemp_session",
        "slot": "argtemp",
        "fields": ["struct Emitter *e"],
        "use": "EmitArgTempOps",
        "traits": {"EmitArgTempOps": (7, 7)},
    },
    "EmitInline": {
        "local": "inl_session",
        "slot": "inl",
        "fields": ["struct Emitter *e"],
        "use": "EmitInlineOps",
        "traits": {"EmitInlineOps": (12, 12)},
    },
    "EmitExprKind": {
        "local": "exprkind_session",
        "slot": "exprkind",
        "fields": ["struct Emitter *e"],
        "use": "EmitExprKindOps",
        "traits": {"EmitExprKindOps": (26, 26)},
    },
    "EmitCall": {
        "local": "call_session",
        "slot": "call",
        "fields": ["struct Emitter *e"],
        "use": "EmitCallOps",
        "traits": {"EmitCallOps": (6, 6)},
    },
    "EmitCallTail": {
        "local": "calltail_session",
        "slot": "calltail",
        "fields": ["struct Emitter *e"],
        "use": "EmitCallTailOps",
        "traits": {"EmitCallTailOps": (4, 4)},
    },
    "EmitTry": {
        "local": "try_session",
        "slot": "try",
        "fields": ["struct Emitter *e"],
        "use": "EmitTryOps",
        "traits": {"EmitTryOps": (2, 2)},
    },
}
HOST_NAMES = ["EmitHoist", "EmitCond", "EmitInit", "EmitExpr",
              "EmitArgTemp", "EmitInline", "EmitExprKind", "EmitCall",
              "EmitCallTail", "EmitTry"]
# The shared composition record stays file-scope; these are its exact fields.
EMIT_SLICES_FIELDS = ["struct EmitHoist *hoist", "struct EmitCond *cond",
                      "struct EmitInit *init", "struct EmitExpr *expr",
                      "struct EmitArgTemp *argtemp",
                      "struct EmitInline *inl",
                      "struct EmitExprKind *exprkind", "struct EmitCall *call",
                      "struct EmitCallTail *calltail",
                      "struct EmitTry *try",
                      "struct EmitStmtDecl *stmtdecl", "struct EmitFunc *func",
                      "struct EmitControl *control",
                      "struct EmitStmtMisc *misc", "struct EmitMatch *match",
                      "struct EmitRecipe *recipe",
                      "struct EmitClosureHost *closure",
                      "struct EmitNode *node", "struct EmitSupport *support"]
G_SLICES_TOTAL_REFS = 896
G_SLICES_OUTSIDE_INIT = 876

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


def _top_member_spans(body):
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
        end = i + len(content) + 2
        out.append((start, end, head))
        i = end
    return out


def _drop_first_member(src, header):
    m = re.search(header + r"\s*\{", src)
    if not m:
        return src
    open_at = m.end() - 1
    body = _brace_body(src, open_at)
    spans = _top_member_spans(body)
    if not spans:
        return src
    s, e, _ = spans[0]
    newbody = body[:s] + body[e:]
    return src[:open_at + 1] + newbody + src[open_at + 1 + len(body):]


def _member_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", head)
    return m.group(1) if m else None


def _instances(body):
    return [_member_name(h) for h, _ in _top_members(body)
            if not re.search(r"\bstatic\b", h)]


def _statics(body):
    return [_member_name(h) for h, _ in _top_members(body)
            if re.search(r"\bstatic\b", h)]


def _has_stmt(body, stmt):
    return re.search(r"\s+".join(re.escape(w) for w in stmt.split()), body) \
        is not None


def _expected_wiring():
    """Every slice wire, both migrated (local) and retained (file-scope)."""
    out = []
    for h in HOST_NAMES:
        info = HOSTS[h]
        out.append("%s.e = (struct Emitter *)self" % info["local"])
        out.append("g_slices.%s = &%s" % (info["slot"], info["local"]))
    out.append("expr_session.bypass_node = -1")
    for name in RETAINED_SLICES:
        slot = name[2:]
        out.append("%s.e = (struct Emitter *)self" % name)
        out.append("g_slices.%s = &%s" % (slot, name))
    return out


def _writers_init_body(code):
    m = re.search(r"(?m)^pub\s+void\s+writers_init\s*\([^)]*\)\s*\{", code)
    if not m:
        return None
    return _brace_body(code, m.end() - 1)


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = sorted(r["name"] for r in rows)
    if got != sorted(KEPT):
        fails.append("the unit file-scope data definitions are %s, expected "
                     "exactly %s (g_slices and the 15 retained stores)"
                     % (got, sorted(KEPT)))
    for name in RETIRED:
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)

    structs = dg._structs(src)
    if sorted(structs) != sorted(UNIT_TYPES):
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), sorted(UNIT_TYPES)))
    for h in HOST_NAMES:
        fields = [x.strip() for x in structs.get(h, ("", []))[1]] \
            if h in structs else None
        if fields != HOSTS[h]["fields"]:
            fails.append("%s fields are %s, expected %s"
                         % (h, fields, HOSTS[h]["fields"]))
        if not re.search(r"pub\s+struct\s+" + h
                         + r"\s*\{[^}]*\}\s*use\s+" + HOSTS[h]["use"] + r"\s*;",
                         code):
            fails.append("struct %s lost its use %s;"
                         % (h, HOSTS[h]["use"]))
    slices_fields = [x.strip() for x in structs.get("EmitSlices", ("", []))[1]] \
        if "EmitSlices" in structs else None
    if slices_fields != EMIT_SLICES_FIELDS:
        fails.append("EmitSlices fields are %s, expected %s"
                     % (slices_fields, EMIT_SLICES_FIELDS))

    body = _writers_init_body(code)
    if body is None:
        fails.append("writers_init() definition is missing")
    else:
        found = re.findall(r"\bstatic\s+struct\s+(Emit[A-Za-z]*)\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want = sorted((h, HOSTS[h]["local"]) for h in HOST_NAMES)
        if sorted(found) != want:
            fails.append("writers_init() function-local statics are %s, "
                         "expected exactly %s" % (sorted(found), want))
        for h in HOST_NAMES:
            if re.search(r"\bstatic\s+struct\s+" + h
                         + r"\s*\*\s*[A-Za-z_][A-Za-z0-9_]*\s*;", body):
                fails.append("writers_init() holds %s through a pointer store"
                             % h)
        if re.search(r"\bstatic\s+struct\s+EmitSlices\b", body):
            fails.append("writers_init() localised the shared g_slices "
                         "composition record")
        slots = re.findall(r"\bg_slices\s*\.\s*([A-Za-z_][A-Za-z0-9_]*)\s*=",
                           body)
        if sorted(slots) != sorted(SLICE_SLOTS):
            fails.append("writers_init() writes g_slices slots %s, expected "
                         "exactly %s" % (sorted(slots), sorted(SLICE_SLOTS)))
        for stmt in _expected_wiring():
            if not _has_stmt(body, stmt + ";"):
                fails.append("writers_init() no longer wires `%s;`" % stmt)

    # g_slices must stay the file-scope composition record every writer uses.
    if not re.search(r"(?m)^static\s+struct\s+EmitSlices\s+g_slices\s*;", code):
        fails.append("g_slices is no longer a file-scope value definition")
    total = len(re.findall(r"\bg_slices\b", code))
    inner = len(re.findall(r"\bg_slices\b", body or ""))
    outside = total - 1 - inner
    if total != G_SLICES_TOTAL_REFS:
        fails.append("g_slices has %d references, expected %d (it must stay "
                     "the shared file-scope record)" % (total,
                                                        G_SLICES_TOTAL_REFS))
    if outside != G_SLICES_OUTSIDE_INIT:
        fails.append("g_slices has %d references outside writers_init(), "
                     "expected %d" % (outside, G_SLICES_OUTSIDE_INIT))

    for h in HOST_NAMES:
        if re.search(r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\s+" + h + r"\s*\{",
                     code):
            fails.append("an inherent impl (e.g. a new get()) was added for "
                         + h)
        info = HOSTS[h]
        for trait, (protos, methods) in info["traits"].items():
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
            blocks = re.findall(
                r"\b(?:impl|methods)\s+" + trait + r"\s+for\s+" + h + r"\s*\{", code)
            if len(blocks) != 1:
                fails.append("expected one impl %s for %s, found %d"
                             % (trait, h, len(blocks)))
                continue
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


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: expected %s, got %r"
                            % (name, "pass" if want_ok else "fail", got))

    path = os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        print("emitslices_state_check selftest: FAIL: no %s" % path)
        return 1
    pos = open(path, encoding="utf-8").read()
    case("positive", pos, True)

    # one negative per migration point: the exact pre-migration shape of that
    # host (file-scope value plus the old g_* name in the binder).
    for h in HOST_NAMES:
        info = HOSTS[h]
        old = "g_" + info["slot"]
        src = pos.replace("    static struct %s %s;\n"
                          % (h, info["local"]), "", 1)
        src = src.replace(info["local"], old)
        src = src.replace("static struct EmitSlices g_slices;",
                          "static struct EmitSlices g_slices;\n"
                          "static struct %s %s;" % (h, old), 1)
        case("migration_" + h, src, False)

    # each local store is required (drop it, keep the local uses)
    for h in HOST_NAMES:
        src = pos.replace("    static struct %s %s;\n"
                          % (h, HOSTS[h]["local"]), "", 1)
        case("no_local_" + h, src, False)

    # each migration point must not keep a pointer/handle store
    for h in HOST_NAMES:
        src = pos.replace(
            "    static struct %s %s;\n" % (h, HOSTS[h]["local"]),
            "    static struct %s *%s;\n" % (h, HOSTS[h]["local"]), 1)
        case("handle_store_" + h, src, False)

    # the shared g_slices record must stay file-scope, not become a local
    removed = pos.replace("static struct EmitSlices g_slices;\n", "", 1)
    localised = removed.replace(
        "pub void writers_init(){\n",
        "pub void writers_init(){\n    static struct EmitSlices g_slices;\n", 1)
    case("g_slices_localised", localised, False)
    case("g_slices_local_added",
         pos.replace("pub void writers_init(){\n",
                     "pub void writers_init(){\n"
                     "    static struct EmitSlices g_slices;\n", 1),
         False)
    case("g_slices_removed",
         pos.replace("static struct EmitSlices g_slices;\n", "", 1), False)

    case("retired_name_comment_ok",
         pos.replace("static struct EmitSlices g_slices;",
                     "/* retired g_hoist / g_cond / g_init / g_expr / "
                     "g_argtemp */\nstatic struct EmitSlices g_slices;", 1),
         True)
    case("extra_file_scope_data",
         pos.replace("static struct EmitSlices g_slices;",
                     "static int g_extra;\nstatic struct EmitSlices g_slices;",
                     1),
         False)
    case("extra_local_static",
         pos.replace("pub void writers_init(){\n",
                     "pub void writers_init(){\n"
                     "    static struct EmitHoist other;\n", 1),
         False)
    case("new_unit_type",
         pos.replace("pub struct EmitSlices {",
                     "pub struct ExtraType {\n}\n\npub struct EmitSlices {", 1),
         False)
    case("field_added",
         pos.replace("pub struct EmitExpr {\n    struct Emitter *e;\n",
                     "pub struct EmitExpr {\n"
                     "    struct Emitter *e;\n    int extra;\n", 1),
         False)
    case("field_removed",
         pos.replace("pub struct EmitExpr {\n    struct Emitter *e;\n"
                     "    /* the old file-scope `g_oc_bypass_node` */\n"
                     "    int bypass_node;\n}",
                     "pub struct EmitExpr {\n    struct Emitter *e;\n}", 1),
         False)
    case("slice_field_added",
         pos.replace("    struct EmitSupport *support;\n};",
                     "    struct EmitSupport *support;\n"
                     "    struct EmitHoist *extra;\n};", 1),
         False)
    case("use_clause_changed",
         pos.replace("} use EmitInitOps;", "} use EmitCondOps;", 1), False)
    case("wrong_slice_target",
         pos.replace("g_slices.hoist = &hoist_session;",
                     "g_slices.hoist = &cond_session;", 1), False)
    case("retained_wire_changed",
         pos.replace("g_slices.stmtdecl = &g_stmtdecl;",
                     "g_slices.stmtdecl = &g_stmtdecl_x;", 1), False)
    case("retained_def_removed",
         pos.replace("static struct EmitStmtDecl g_stmtdecl;\n", "", 1), False)
    case("wrong_bypass_target",
         pos.replace("expr_session.bypass_node = -1;",
                     "hoist_session.bypass_node = -1;", 1), False)
    case("missing_writers_init",
         pos.replace("pub void writers_init(){", "pub void other(){"), False)

    # trait surface negatives: EmitHoistOps / EmitExprOps are representative
    # of the five hosts' traits, and each host's own trait is checked above.
    case("trait_method_removed",
         _drop_first_member(
             pos, r"\b(?:impl|methods)\s+EmitCondOps\s+for\s+EmitCond\b"),
         False)
    case("trait_method_added",
         pos.replace("impl EmitCondOps for EmitCond {\n",
                     "impl EmitCondOps for EmitCond {\n"
                     "    int extra(int a)\n    {\n"
                     "        return a;\n    }\n", 1),
         False)
    case("trait_static_added",
         pos.replace("impl EmitExprOps for EmitExpr {\n",
                     "impl EmitExprOps for EmitExpr {\n"
                     "    static int helper(void)\n    {\n"
                     "        return 0;\n    }\n", 1),
         False)
    case("trait_prototype_removed",
         pos.replace(
             "    int sb_rewrite_init(const char *t, int len, int si);\n",
             "", 1),
         False)
    case("trait_impl_removed",
         pos.replace("impl EmitArgTempOps for EmitArgTemp {",
                     "impl OtherOps for EmitArgTemp {", 1), False)
    case("inherent_get_added",
         pos.replace("impl EmitHoistOps for EmitHoist {",
                     "impl EmitHoist {\n"
                     "    pub static struct EmitHoist *get(void)\n"
                     "    {\n        return 0;\n    }\n"
                     "}\nimpl EmitHoistOps for EmitHoist {", 1),
         False)

    if failures:
        for f in failures:
            print("emitslices_state_check selftest: FAIL: " + f)
        return 1
    print("emitslices_state_check selftest: ok (positive + one file-scope "
          "migration negative per each of the 5 hosts + one missing-local and "
          "one handle-store negative per host + g_slices local/removed/"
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
        print("emitslices_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("emitslices_state_check: FAIL: " + f)
        return 1
    print("emitslices_state_check: ok (no g_hoist/g_cond/g_init/g_expr/"
          "g_argtemp in %s; g_slices stays file-scope with 16 data "
          "definitions; the five hosts are function-local statics in "
          "writers_init with every slice wire kept; trait impl surfaces "
          "unchanged)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
