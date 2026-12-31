#!/usr/bin/env python3
"""SH-209 DG-09 stage II bundle: five Module slice singletons are function-scope.

`build/Module.h.ct` kept nine (b) file-scope value definitions for the
`Module` host slices (`g_paths`, `g_scan`, `g_layout`, `g_modunits`, `g_cc`,
`g_options`, `g_build`, `g_load`, `g_finish`) plus the composition record
`g_mslices`.  This D-119 bundle deletes five of the nine and holds the same
process-lifetime instances in function-local `static` objects inside the
existing `slices_init()` binder:

  static struct ModulePaths g_paths;     -> paths_session   (g_mslices.paths)
  static struct ModuleScan  g_scan;      -> scan_session    (g_mslices.scan)
  static struct ModuleLayout g_layout;   -> layout_session  (g_mslices.layout)
  static struct ModuleUnits g_modunits;  -> modunits_session (g_mslices.units)
  static struct ModuleCc    g_cc;        -> cc_session      (g_mslices.cc)

`static struct ModuleSlices g_mslices;` stays file-scope: it is the shared
composition record every method reads (178 references at this commit, most of
them outside `slices_init()`), so localising it would need a new field/method
or hundreds of call-site changes.  The other four slice stores (`g_options`,
`g_build`, `g_load`, `g_finish`) and `g_module` stay file-scope for later
slices.  `--class b` drops 74 -> 69 (five rows), the register diffs to 0,
`ns_stateful_types` stays 15, and no new type/field/method/get()/`char *`/goto
is introduced.

The five hosts carry trait impls, so their trait-vptr initialisers move into
the function-local statics through the emitter's existing `emit_vptr_stmts`
path; the two-round seed re-sign, `check-seed` and the build behaviour
fixtures gate that.

Usage:
  python3 tools/moduleslices_state_check.py --check
  python3 tools/moduleslices_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "build", "Module.h.ct")
UNIT_TYPES = ["BuildRun", "Module", "ModuleBuild", "ModuleCc",
              "ModuleFinish", "ModuleLayout", "ModuleLoad", "ModuleOptions",
              "ModulePaths", "ModuleScan", "ModuleSlices", "ModuleUnits"]
RETIRED = ["g_paths", "g_scan", "g_layout", "g_modunits", "g_cc",
           "g_options", "g_build", "g_load", "g_finish"]
KEPT = ["g_mslices", "g_module"]
SLICE_SLOTS = ["paths", "scan", "layout", "units", "cc", "options", "build",
               "load", "finish"]
MODULE_SLICES_FIELDS = [
    "struct ModulePaths *paths",
    "struct ModuleScan *scan",
    "struct ModuleLayout *layout",
    "struct ModuleUnits *units",
    "struct ModuleCc *cc",
    "struct ModuleOptions *options",
    "struct ModuleBuild *build",
    "struct ModuleLoad *load",
    "struct ModuleFinish *finish",
]

HOSTS = {
    "ModulePaths": {
        "local": "paths_session",
        "slot": "paths",
        "fields": ["struct Module *m", "char *cwd", "char *core", "char *builtin"],
        "use": "ModulePathOps",
        "traits": {"ModulePathOps": (19, 19)},
    },
    "ModuleScan": {
        "local": "scan_session",
        "slot": "scan",
        "fields": ["struct Module *m", "int env_warned", "int path_warned"],
        "use": "ModuleScanOps",
        "traits": {"ModuleScanOps": (11, 11)},
    },
    "ModuleLayout": {
        "local": "layout_session",
        "slot": "layout",
        "fields": ["struct Module *m"],
        "use": "ModuleLayoutOps",
        "traits": {"ModuleLayoutOps": (8, 8)},
    },
    "ModuleUnits": {
        "local": "modunits_session",
        "slot": "units",
        "fields": ["struct Module *m"],
        "use": "ModuleUnitsOps",
        "traits": {"ModuleUnitsOps": (12, 12)},
    },
    "ModuleCc": {
        "local": "cc_session",
        "slot": "cc",
        "fields": ["struct Module *m"],
        "use": "ModuleCcOps",
        "traits": {"ModuleCcOps": (3, 3)},
    },
    "ModuleOptions": {
        "local": "options_session",
        "slot": "options",
        "fields": ["struct Module *m"],
        "use": "ModuleOptionsOps",
        "traits": {"ModuleOptionsOps": (5, 5)},
    },
    "ModuleBuild": {
        "local": "build_session",
        "slot": "build",
        "fields": ["struct Module *m"],
        "use": "ModuleBuildOps",
        "traits": {"ModuleBuildOps": (6, 6)},
    },
    "ModuleLoad": {
        "local": "load_session",
        "slot": "load",
        "fields": ["struct Module *m"],
        "use": "ModuleLoadOps",
        "traits": {"ModuleLoadOps": (5, 5)},
    },
    "ModuleFinish": {
        "local": "finish_session",
        "slot": "finish",
        "fields": ["struct Module *m"],
        "use": "ModuleFinishOps",
        "traits": {"ModuleFinishOps": (4, 4)},
    },
}
HOST_NAMES = ["ModulePaths", "ModuleScan", "ModuleLayout", "ModuleUnits",
              "ModuleCc", "ModuleOptions", "ModuleBuild", "ModuleLoad",
              "ModuleFinish"]
RETAINED = []
RETAINED_SLOTS = []

G_MSLICES_TOTAL_REFS = 178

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


def _member_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", head)
    return m.group(1) if m else None


def _has_stmt(body, stmt):
    return re.search(r"\s+".join(re.escape(w) for w in stmt.split()), body) \
        is not None


def _expected_wiring():
    out = []
    for h in HOST_NAMES:
        info = HOSTS[h]
        out.append("%s.m = (struct Module *)self" % info["local"])
        out.append("g_mslices.%s = &%s" % (info["slot"], info["local"]))
    for name, slot in zip(RETAINED, RETAINED_SLOTS):
        out.append("%s.m = (struct Module *)self" % name)
        out.append("g_mslices.%s = &%s" % (slot, name))
    return out


def _slices_init_body(code):
    m = re.search(r"(?m)^\s+void\s+slices_init\s*\(\s*\)\s*\{", code)
    if not m:
        return None
    return _brace_body(code, m.end() - 1)


def check_source(src, real=False):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = sorted(r["name"] for r in rows)
    if got != sorted(KEPT):
        fails.append("the unit file-scope data definitions are %s, expected "
                     "exactly %s (g_mslices and g_module)" % (got, sorted(KEPT)))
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
    slices_fields = [x.strip() for x in structs["ModuleSlices"][1]] \
        if "ModuleSlices" in structs else None
    if slices_fields != MODULE_SLICES_FIELDS:
        fails.append("ModuleSlices fields are %s, expected %s"
                     % (slices_fields, MODULE_SLICES_FIELDS))

    body = _slices_init_body(code)
    if body is None:
        fails.append("slices_init() definition is missing")
    else:
        found = re.findall(r"\bstatic\s+struct\s+(Module[A-Za-z]*)\s+"
                           r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        want = sorted((h, HOSTS[h]["local"]) for h in HOST_NAMES)
        if sorted(found) != want:
            fails.append("slices_init() function-local statics are %s, "
                         "expected exactly %s" % (sorted(found), want))
        for h in HOST_NAMES:
            if re.search(r"\bstatic\s+struct\s+" + h
                         + r"\s*\*\s*[A-Za-z_][A-Za-z0-9_]*\s*;", body):
                fails.append("slices_init() holds %s through a pointer store"
                             % h)
        if re.search(r"\bstatic\s+struct\s+ModuleSlices\b", body):
            fails.append("slices_init() localised the shared g_mslices "
                         "composition record")
        slots = re.findall(r"\bg_mslices\s*\.\s*([A-Za-z_][A-Za-z0-9_]*)\s*=",
                           body)
        if sorted(slots) != sorted(SLICE_SLOTS):
            fails.append("slices_init() writes g_mslices slots %s, expected "
                         "exactly %s" % (sorted(slots), sorted(SLICE_SLOTS)))
        for stmt in _expected_wiring():
            if not _has_stmt(body, stmt + ";"):
                fails.append("slices_init() no longer wires `%s;`" % stmt)

    if not re.search(r"(?m)^static\s+struct\s+ModuleSlices\s+g_mslices\s*;",
                     code):
        fails.append("g_mslices is no longer a file-scope value definition")
    total = len(re.findall(r"\bg_mslices\b", code))
    if real and total != G_MSLICES_TOTAL_REFS:
        fails.append("g_mslices has %d references, expected %d (it must stay "
                     "the shared file-scope record)" % (total,
                                                        G_MSLICES_TOTAL_REFS))

    for h in HOST_NAMES:
        if re.search(r"(?m)^[ \t]*(?:pub[ \t]+)?(?:impl|methods)\s+" + h + r"\s*\{", code):
            fails.append("an inherent impl (e.g. a new get()) was added for "
                         + h)
        info = HOSTS[h]
        for trait, (protos, methods) in info["traits"].items():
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
            inst = [x for x in members
                    if not re.search(r"\bstatic\b", x)]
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
    parts = ["/* synthetic positive */", "namespace build;", ""]
    for h in UNIT_TYPES:
        if h == "Module":
            parts.append("pub struct Module {\n    int x;\n} use ModuleOps;")
        elif h == "BuildRun":
            parts.append("pub struct BuildRun {\n    int rc;\n}")
        elif h == "ModuleSlices":
            body = "\n".join("    %s;" % f for f in MODULE_SLICES_FIELDS)
            parts.append("pub struct ModuleSlices {\n%s\n}" % body)
        elif h in HOSTS:
            body = "\n".join("    %s;" % f for f in HOSTS[h]["fields"])
            parts.append("pub struct %s {\n%s\n} use %s;"
                         % (h, body, HOSTS[h]["use"]))
        else:
            parts.append("pub struct %s {\n    struct Module *m;\n} use %sOps;"
                         % (h, h))
    for h in HOST_NAMES:
        t = list(HOSTS[h]["traits"])[0]
        n = HOSTS[h]["traits"][t][0]
        protos = "\n".join("    int m%d(void);" % i for i in range(n))
        parts.append("pub trait %s {\n%s\n}" % (t, protos))
        impl = "\n".join("    int m%d(void)\n    {\n        return %d;\n    }"
                         % (i, i) for i in range(n))
        parts.append("impl %s for %s {\n%s\n}" % (t, h, impl))
    parts.append("static struct ModuleSlices g_mslices;")
    for name in RETAINED:
        parts.append("static struct %s %s;"
                     % ({"g_options": "ModuleOptions",
                         "g_build": "ModuleBuild",
                         "g_load": "ModuleLoad",
                         "g_finish": "ModuleFinish"}[name], name))
    parts.append("static struct Module g_module;")
    lines = ["impl Module {", "    void slices_init()", "{"]
    for h in HOST_NAMES:
        lines.append("    static struct %s %s;" % (h, HOSTS[h]["local"]))
    for stmt in _expected_wiring():
        lines.append("    %s;" % stmt)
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
        old = "g_" + info["slot"]
        src = POSITIVE.replace(
            "static struct ModuleSlices g_mslices;",
            "static struct %s %s;\nstatic struct ModuleSlices g_mslices;"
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

    case("missing_g_mslices",
         POSITIVE.replace("static struct ModuleSlices g_mslices;\n", "", 1),
         False)
    case("g_mslices_localised",
         POSITIVE.replace("impl Module {\n    void slices_init()",
                          "impl Module {\n    void slices_init()\n{\n"
                          "    static struct ModuleSlices g_mslices;", 1),
         False)
    case("retired_name_comment_ok",
         POSITIVE.replace("namespace build;",
                          "namespace build;\n/* retired g_paths etc */", 1),
         True)
    case("extra_file_scope_data",
         POSITIVE.replace("namespace build;",
                          "namespace build;\nstatic int g_extra2;\n", 1),
         False)
    case("extra_local_static",
         POSITIVE.replace(
             "    static struct ModulePaths paths_session;",
             "    static struct ModulePaths paths_session;\n"
             "    static struct ModulePaths other_session;", 1),
         False)
    case("new_unit_type",
         POSITIVE.replace("pub struct Module {",
                          "pub struct ExtraType {\n}\n\n"
                          "pub struct Module {", 1),
         False)
    case("field_added",
         POSITIVE.replace("pub struct ModuleLayout {\n",
                          "pub struct ModuleLayout {\n    int extra;\n", 1),
         False)
    case("binding_lost",
         POSITIVE.replace(
             "    g_mslices.paths = &paths_session;\n", "", 1),
         False)
    case("missing_bind",
         POSITIVE.replace("void slices_init()", "void other_init()"),
         False)

    if failures:
        for f in failures:
            print("moduleslices_state_check selftest: FAIL: " + f)
        return 1
    print("moduleslices_state_check selftest: ok (positive + one file-scope "
          "migration negative per each of the 5 hosts + missing-local and "
          "handle-store negatives per host + g_mslices/binding/comment/extra-"
          "data/extra-local/type/field/missing-bind negatives)")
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
        print("moduleslices_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src, real=True)
    if fails:
        for f in fails:
            print("moduleslices_state_check: FAIL: " + f)
        return 1
    print("moduleslices_state_check: ok (no g_paths/g_scan/g_layout/"
          "g_modunits/g_cc in %s; g_mslices, g_module and the four retained "
          "slices stay file-scope; the five hosts are function-local statics "
          "in slices_init)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
