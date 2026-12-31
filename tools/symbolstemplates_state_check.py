#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: five Symbols template singletons are
function-scope.

`symbols/Symbols.type.ct` kept five (b) file-scope value definitions that
`Symbols::new()` copies into the freshly calloc'd host:

  static struct TmplReg g_tmpl_reg_template;  -> tmpl_reg_template_session
  static struct InstReg g_inst_reg_template;  -> inst_reg_template_session
  static struct ImplReg g_impl_reg_template;  -> impl_reg_template_session
  static struct AdtReg  g_adt_reg_template;   -> adt_reg_template_session

This D-119 bundle deletes the five definitions and holds the same
process-lifetime instances in function-local `static` objects inside the
existing `Symbols::new()` binder, so `*p = symbols_template_session;` and the
four `p->registries.<slot> = <session>;` copies keep their value semantics.
The three remaining `(b)` definitions of the unit (`g_msig_template`,
`g_structdef_template`, `g_structtmpl_template`, referenced from several
methods) stay file-scope for later slices.  `--class b` drops 65 -> 60 (five
rows), the register diffs to 0, `ns_stateful_types` stays 15, and no new
type/field/method/get()/`char *`/goto is introduced.

The four registries carry trait impls (`TmplOps`/`InstOps`/`ImplOps`/
`AdtOps`), so their trait-vptr initialisers move into the function-local
statics through the emitter's existing `emit_vptr_stmts` path; the two-round
seed re-sign, `check-seed` and the symbol-table fixtures gate that.

Usage:
  python3 tools/symbolstemplates_state_check.py --check
  python3 tools/symbolstemplates_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "symbols", "Symbols.type.ct")
RETIRED = ["g_tmpl_reg_template", "g_inst_reg_template",
           "g_impl_reg_template", "g_adt_reg_template"]
KEPT = ["g_msig_template", "g_structdef_template", "g_structtmpl_template",
        "g_symbols_template"]

HOSTS = {
    "TmplReg": {
        "local": "tmpl_reg_template_session",
        "slot": "tmpl",
        "fields": ["struct Symbols *owner", "struct StructTmpl *rows",
                   "int  nrows", "int  cap"],
        "use": "TmplOps",
        "traits": {"TmplOps": (4, 4)},
    },
    "InstReg": {
        "local": "inst_reg_template_session",
        "slot": "inst",
        "fields": ["struct Symbols *owner", "struct StructInst *rows",
                   "int  nrows", "int  cap"],
        "use": "InstOps",
        "traits": {"InstOps": (5, 5)},
    },
    "ImplReg": {
        "local": "impl_reg_template_session",
        "slot": "impl",
        "fields": ["struct Symbols *owner", "struct StructImpl *rows",
                   "int  nrows", "int  cap"],
        "use": "ImplOps",
        "traits": {"ImplOps": (7, 7)},
    },
    "AdtReg": {
        "local": "adt_reg_template_session",
        "slot": "adt",
        "fields": ["struct Symbols *owner", "struct Adt *rows",
                   "int  nrows", "int  cap"],
        "use": "AdtOps",
        "traits": {"AdtOps": (13, 13)},
    },
}
HOST_NAMES = ["TmplReg", "InstReg", "ImplReg", "AdtReg"]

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


def _new_body(code):
    m = re.search(r"\bpub\s+static\s+struct\s+Symbols\s*\*\s*new\s*"
                  r"\(\s*\)\s*\{", code)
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

    structs = dg._structs(src)
    for h in HOST_NAMES:
        if h not in structs:
            fails.append("struct %s is missing" % h)
            continue
        fields = [x.strip() for x in structs[h][1]]
        if fields != HOSTS[h]["fields"]:
            fails.append("%s fields are %s, expected %s"
                         % (h, fields, HOSTS[h]["fields"]))
        if HOSTS[h]["use"] is not None:
            if not re.search(r"pub\s+struct\s+" + h
                             + r"\s*\{[^}]*\}\s*use\s+" + HOSTS[h]["use"]
                             + r"\s*;", code):
                fails.append("struct %s lost its use %s;"
                             % (h, HOSTS[h]["use"]))

    body = _new_body(code)
    if body is None:
        fails.append("Symbols::new() definition is missing")
    else:
        found = re.findall(r"\bstatic\s+struct\s+[A-Za-z_][A-Za-z0-9_]*\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want = sorted(HOSTS[h]["local"] for h in HOST_NAMES)
        if sorted(found) != want:
            fails.append("Symbols::new() function-local statics are %s, "
                         "expected exactly %s" % (sorted(found), want))
        for h in HOST_NAMES:
            local = HOSTS[h]["local"]
            if re.search(r"\bstatic\s+struct\s+" + h + r"\s*\*?\s*"
                         + local + r"\s*;", body) and "*" in re.search(
                             r"\bstatic\s+struct\s+" + h + r"\s*(\*?)\s*"
                             + local + r"\s*;", body).group(1):
                fails.append("Symbols::new() holds %s through a pointer store"
                             % h)
        if not re.search(r"\*\s*p\s*=\s*g_symbols_template\s*;", body):
            fails.append("Symbols::new() no longer copies g_symbols_template")
        for h in HOST_NAMES:
            slot = HOSTS[h]["slot"]
            if slot is None:
                continue
            local = HOSTS[h]["local"]
            if not re.search(r"p\s*->\s*registries\s*\.\s*" + slot
                             + r"\s*=\s*" + local + r"\s*;", body):
                fails.append("Symbols::new() no longer copies %s into "
                             "registries.%s" % (local, slot))

    for h in HOST_NAMES:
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
            for x in members:
                if re.search(r"\bstatic\b", x):
                    fails.append("impl %s for %s gained a static method"
                                 % (trait, h))
                    break
    return fails


def _positive():
    parts = ["/* synthetic positive */", "namespace symbols;", ""]
    for h in HOST_NAMES:
        body = "\n".join("    %s;" % f for f in HOSTS[h]["fields"])
        if HOSTS[h]["use"] is None:
            parts.append("pub struct %s {\n%s\n}" % (h, body))
        else:
            parts.append("pub struct %s {\n%s\n} use %s;"
                         % (h, body, HOSTS[h]["use"]))
    for h in HOST_NAMES:
        for trait, (protos, methods) in HOSTS[h]["traits"].items():
            protos_s = "\n".join("    int m%d(void);" % i for i in range(protos))
            parts.append("pub trait %s {\n%s\n}" % (trait, protos_s))
            impl = "\n".join("    int m%d(void)\n    {\n        return %d;\n    }"
                             % (i, i) for i in range(methods))
            parts.append("impl %s for %s {\n%s\n}" % (trait, h, impl))
    parts.append("pub struct Symbols {\n    int x;\n}")
    parts.append("static struct MethodSig g_msig_template;")
    parts.append("static struct StructDef g_structdef_template;")
    parts.append("static struct StructTmpl g_structtmpl_template;")
    parts.append("static struct Symbols g_symbols_template;")
    lines = ["impl Symbols {", "    pub static struct Symbols *new()", "{"]
    for h in HOST_NAMES:
        lines.append("    static struct %s %s;" % (h, HOSTS[h]["local"]))
    lines.append("    struct Symbols *p = (struct Symbols *)calloc(1, sizeof(*p));")
    lines.append("    *p = g_symbols_template;")
    for h in HOST_NAMES:
        slot = HOSTS[h]["slot"]
        if slot is None:
            continue
        lines.append("    p->registries.%s = %s;"
                     % (slot, HOSTS[h]["local"]))
    lines.append("    return p;")
    lines.append("}")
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
        old = "g_" + (info["slot"] + "_reg_template"
                      if info["slot"] else "symbols_template")
        src = POSITIVE.replace(
            "static struct MethodSig g_msig_template;",
            "static struct %s %s;\nstatic struct MethodSig g_msig_template;"
            % (h, old), 1)
        src = src.replace("    static struct %s %s;\n"
                          % (h, info["local"]), "")
        src = src.replace(info["local"], old)
        case("migration_" + h, src, False)

    for h in HOST_NAMES:
        src = POSITIVE.replace("    static struct %s %s;\n"
                               % (h, HOSTS[h]["local"]), "")
        case("no_local_" + h, src, False)

    for h in HOST_NAMES:
        src = POSITIVE.replace(
            "    static struct %s %s;\n" % (h, HOSTS[h]["local"]),
            "    static struct %s *%s;\n" % (h, HOSTS[h]["local"]))
        case("handle_store_" + h, src, False)

    for h in HOST_NAMES:
        slot = HOSTS[h]["slot"]
        if slot is None:
            continue
        src = POSITIVE.replace("    p->registries.%s = %s;\n"
                               % (slot, HOSTS[h]["local"]), "")
        case("copy_lost_" + h, src, False)

    case("symbols_copy_lost",
         POSITIVE.replace("    *p = g_symbols_template;\n", ""),
         False)
    case("retired_name_comment_ok",
         POSITIVE.replace("namespace symbols;",
                          "namespace symbols;\n/* retired g_tmpl_reg_template */", 1),
         True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace symbols;",
                          "namespace symbols;\nstatic int g_extra2;\n", 1),
         False)
    case("field_added",
         POSITIVE.replace("pub struct TmplReg {\n",
                          "pub struct TmplReg {\n    int extra;\n", 1),
         False)
    case("missing_bind",
         POSITIVE.replace("pub static struct Symbols *new()",
                          "pub static struct Symbols *other()"),
         False)

    if failures:
        for f in failures:
            print("symbolstemplates_state_check selftest: FAIL: " + f)
        return 1
    print("symbolstemplates_state_check selftest: ok (positive + one "
          "file-scope migration negative per each of the 5 hosts + "
          "missing-local and handle-store negatives per host + per-host "
          "copy negatives + symbols-copy/comment/extra-data/field/missing-bind "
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
        print("symbolstemplates_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("symbolstemplates_state_check: FAIL: " + f)
        return 1
    print("symbolstemplates_state_check: ok (no g_symbols_template/"
          "g_tmpl_reg_template/g_inst_reg_template/g_impl_reg_template/"
          "g_adt_reg_template in %s; the five template structs are "
          "Symbols::new() function-local statics; the three remaining "
          "(b) definitions stay file-scope)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
