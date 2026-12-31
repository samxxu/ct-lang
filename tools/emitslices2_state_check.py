#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: five more EmitWriters slice singletons are
function-scope.

`emit/EmitWriters.h.ct` kept fourteen (b) file-scope slice stores for the
`Emitter` host; the dg09aq bundle migrated the first five (`g_hoist`, `g_cond`,
`g_init`, `g_expr`, `g_argtemp`) into `writers_init()` function-local statics.
This D-119 bundle deletes the next five and holds them in the same binder:

  static struct EmitInline   g_inl;      -> inl_session      (g_slices.inl)
  static struct EmitExprKind g_exprkind; -> exprkind_session (g_slices.exprkind)
  static struct EmitCall     g_call;     -> call_session     (g_slices.call)
  static struct EmitCallTail g_calltail; -> calltail_session (g_slices.calltail)
  static struct EmitTry      g_try;      -> try_session      (g_slices.try)

`static struct EmitSlices g_slices;` stays file-scope (the shared composition
record; 896 references) as do the nine remaining slice stores, `g_own_host`
and `g_body_hook`.  `--class b` drops 59 -> 54 (five rows), the register diffs
to 0, `ns_stateful_types` stays 15, and no new type/field/method/get()/
`char *`/goto is introduced.

The five hosts carry trait impls, so their trait-vptr initialisers move into
the function-local statics through the emitter's existing `emit_vptr_stmts`
path.

Usage:
  python3 tools/emitslices2_state_check.py --check
  python3 tools/emitslices2_state_check.py --selftest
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
RETIRED = ["g_inl", "g_exprkind", "g_call", "g_calltail", "g_try"]
KEPT = ["g_slices", "g_stmtdecl", "g_func", "g_control", "g_misc", "g_match",
        "g_recipe", "g_closure", "g_node", "g_support", "g_own_host"]
ALL_SESSIONS = ["hoist_session", "cond_session", "init_session",
                "expr_session", "argtemp_session", "inl_session",
                "exprkind_session", "call_session", "calltail_session",
                "try_session"]

HOSTS = {
    "EmitInline": {"local": "inl_session", "slot": "inl",
                   "traits": {"EmitInlineOps": (12, 12)}},
    "EmitExprKind": {"local": "exprkind_session", "slot": "exprkind",
                     "traits": {"EmitExprKindOps": (26, 26)}},
    "EmitCall": {"local": "call_session", "slot": "call",
                 "traits": {"EmitCallOps": (6, 6)}},
    "EmitCallTail": {"local": "calltail_session", "slot": "calltail",
                     "traits": {"EmitCallTailOps": (4, 4)}},
    "EmitTry": {"local": "try_session", "slot": "try",
                "traits": {"EmitTryOps": (2, 2)}},
}
HOST_NAMES = ["EmitInline", "EmitExprKind", "EmitCall", "EmitCallTail",
              "EmitTry"]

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
                     "exactly %s" % (got, sorted(KEPT)))
    for name in RETIRED:
        if re.search(r"\b" + name + r"\b", code):
            fails.append("the retired %s name is still in the code" % name)

    body = _writers_init_body(code)
    if body is None:
        fails.append("writers_init() definition is missing")
    else:
        found = re.findall(r"\bstatic\s+struct\s+[A-Za-z_][A-Za-z0-9_]*\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if sorted(found) != sorted(ALL_SESSIONS):
            fails.append("writers_init() function-local statics are %s, "
                         "expected exactly %s"
                         % (sorted(found), sorted(ALL_SESSIONS)))
        for h in HOST_NAMES:
            info = HOSTS[h]
            local = info["local"]
            if not re.search(r"\b" + local + r"\s*\.\s*e\s*=\s*"
                             r"\(\s*struct Emitter\s*\*\s*\)\s*self\s*;", body):
                fails.append("writers_init() does not set %s.e = (struct "
                             "Emitter *)self" % local)
            if not re.search(r"\bg_slices\s*\.\s*" + info["slot"]
                             + r"\s*=\s*&\s*" + local + r"\s*;", body):
                fails.append("writers_init() does not point g_slices.%s at "
                             "&%s" % (info["slot"], local))

    if not re.search(r"(?m)^static\s+struct\s+EmitSlices\s+g_slices\s*;", code):
        fails.append("g_slices is no longer a file-scope value definition")

    for h in HOST_NAMES:
        if re.search(r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\s+" + h + r"\s*\{", code):
            fails.append("an inherent impl (e.g. a new get()) was added for "
                         + h)
        for trait, (protos, methods) in HOSTS[h]["traits"].items():
            m = re.search(r"\bpub\s+trait\s+" + trait + r"\b", code)
            if not m:
                fails.append("trait %s declaration is missing" % trait)
                continue
            open_at = code.find("{", m.end())
            tbody = _brace_body(code, open_at)
            pc = len([x for x in tbody.split(";") if x.strip()])
            if pc != protos:
                fails.append("trait %s has %d prototypes, expected %d"
                             % (trait, pc, protos))
            im = re.search(r"\b(?:impl|methods)\s+" + trait + r"\s+for\s+" + h + r"\s*\{",
                           code)
            if not im:
                fails.append("impl %s for %s is missing" % (trait, h))
                continue
            ibody = _brace_body(code, im.end() - 1)
            members = _top_members(ibody)
            inst = [x for x in members if not re.search(r"\bstatic\b", x)]
            if len(inst) != methods:
                fails.append("impl %s for %s has %d instance methods, "
                             "expected %d" % (trait, h, len(inst), methods))
    return fails


def _positive():
    parts = ["/* synthetic positive */", "namespace emit;", ""]
    for h in HOST_NAMES:
        parts.append("pub struct %s {\n    struct Emitter *e;\n} use %s;"
                     % (h, list(HOSTS[h]["traits"])[0]))
    for h in HOST_NAMES:
        t = list(HOSTS[h]["traits"])[0]
        n = HOSTS[h]["traits"][t][0]
        protos = "\n".join("    int m%d(void);" % i for i in range(n))
        parts.append("pub trait %s {\n%s\n}" % (t, protos))
        impl = "\n".join("    int m%d(void)\n    {\n        return %d;\n    }"
                         % (i, i) for i in range(n))
        parts.append("impl %s for %s {\n%s\n}" % (t, h, impl))
    parts.append("static struct EmitSlices g_slices;")
    for name in KEPT[1:]:
        parts.append("static struct X %s;" % name)
    lines = ["pub void writers_init(void *self)", "{"]
    for s in ALL_SESSIONS:
        lines.append("    static struct EmitX %s;" % s)
    for h in HOST_NAMES:
        info = HOSTS[h]
        lines.append("    %s.e = (struct Emitter *)self;" % info["local"])
        lines.append("    g_slices.%s = &%s;" % (info["slot"], info["local"]))
    lines.append("}")
    parts.append("\n".join(lines))
    return "\n".join(parts) + "\n"


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    case("positive", POSITIVE, True)

    for h in HOST_NAMES:
        info = HOSTS[h]
        old = "g_" + info["slot"]
        src = POSITIVE.replace(
            "static struct EmitSlices g_slices;",
            "static struct %s %s;\nstatic struct EmitSlices g_slices;"
            % (h, old), 1)
        src = src.replace("    static struct EmitX %s;\n" % info["local"], "")
        src = src.replace(info["local"], old)
        case("migration_" + h, src, False)

    for h in HOST_NAMES:
        info = HOSTS[h]
        src = POSITIVE.replace("    static struct EmitX %s;\n"
                               % info["local"], "")
        case("no_local_" + h, src, False)

    for h in HOST_NAMES:
        info = HOSTS[h]
        src = POSITIVE.replace(
            "    static struct EmitX %s;\n" % info["local"],
            "    static struct EmitX *%s;\n" % info["local"])
        case("handle_store_" + h, src, False)

    for h in HOST_NAMES:
        info = HOSTS[h]
        src = POSITIVE.replace("    g_slices.%s = &%s;\n"
                               % (info["slot"], info["local"]), "")
        case("g_slices_lost_" + h, src, False)

    for h in HOST_NAMES:
        info = HOSTS[h]
        src = POSITIVE.replace("    %s.e = (struct Emitter *)self;\n"
                               % info["local"], "")
        case("e_wire_lost_" + h, src, False)

    case("comment_old_name_ok",
         POSITIVE.replace("namespace emit;",
                          "namespace emit;\n/* retired g_inl */", 1), True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace emit;",
                          "namespace emit;\nstatic int g_extra2;\n", 1), False)
    case("missing_g_slices",
         POSITIVE.replace("static struct EmitSlices g_slices;\n", "", 1),
         False)
    case("missing_writers_init",
         POSITIVE.replace("pub void writers_init(void *self)",
                          "pub void other(void *self)"), False)

    if failures:
        for f in failures:
            print("emitslices2_state_check selftest: FAIL: " + f)
        return 1
    print("emitslices2_state_check selftest: ok (positive + one file-scope "
          "migration negative per each of the 5 hosts + missing-local and "
          "handle-store negatives per host + per-host g_slices/e-wire "
          "negatives + comment/extra-data/missing-g_slices/missing-bind "
          "negatives)")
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
        print("emitslices2_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("emitslices2_state_check: FAIL: " + f)
        return 1
    print("emitslices2_state_check: ok (no g_inl/g_exprkind/g_call/g_calltail/"
          "g_try in %s; ten slice hosts are writers_init() function-local "
          "statics; g_slices and the retained stores stay file-scope)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
