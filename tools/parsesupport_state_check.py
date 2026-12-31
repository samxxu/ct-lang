#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the ParseSupport host is function-scope.

`grammar/ParseSupport.h.ct` kept the one `ParseSupport` instance in the
file-scope value definition `static struct ParseSupport g_support;`
(D-117 (b), register row `selfhost/ct-ast/grammar/ParseSupport.h.ct:234
g_support`).  Stage II deletes that definition and holds the same
process-lifetime instance in a function-local `static struct ParseSupport
parse_support_session;` inside the existing `ParseSupport::get()` accessor.
`--class b` drops 105 -> 104 with no new file-scope data, no new (a) value,
no new type/field, no new method and no `char *`/goto.

`ParseSupport` is the parser's large support host: struct PsWire wire,
struct PsDiag diag, struct PsFlags flags (3 fields) and 82 instance methods
(77 inherent ps_* plus the 5 SupportOps trait methods).  Its trait impl
`impl SupportOps for ParseSupport` carries the trait vptr initialiser, so the
generated C's function-local static is initialised through the emitter's
existing `emit_vptr_stmts` path, like `EmitBoundary.c`'s `entry`,
`StmtMatch.c`'s `match_host` and the earlier stage II host slices; this slice
relies on the same path, verified by the two-round seed re-sign, `check-seed`
and the parser behaviour fixtures.

`ParseSupport::get()` is the accessor `Parser.h.ct:7101` and
`ParseUnit.h.ct:268` call; its name, signature and visibility are unchanged
and no new get()/method/type/field is added.  The unit keeps its scope-out
file-scope data `g_sem` (PsSem cluster) and `g_unit_path` untouched.

The checker pins: no `g_support` name left in the code, the unit still has
exactly its 3 file-scope data definitions `g_sem`/`g_support`-gone/`g_unit_path`,
exactly one `ParseSupport::get()` returning its single function-local static
`ParseSupport` (`parse_support_session`), `impl ParseSupport` with get() as
its only static member and 77 inherent ps_* instance members, `impl SupportOps
for ParseSupport` with the 5 trait instance methods and no static, the
SupportOps trait declarations, the 3-field host layout and its `use
SupportOps;`, and the pinned file-scope type set (no new type).

Usage:
  python3 tools/parsesupport_state_check.py --check
  python3 tools/parsesupport_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ParseSupport.h.ct")
HOLDER = "ParseSupport"
ACCESSOR = "get"
SESSION = "parse_support_session"
RETIRED = "g_support"
INHERENT_INSTANCE = 77
TRAIT_METHODS = ["note_slice", "opaque_value_type", "ps_str_escape_class",
                 "ps_str_escape_class_at", "ps_iface_src_local"]
HOST_FIELDS = ["wire", "diag", "flags"]
EXPECTED_TYPES = {
    "ParseSupport", "PsDiag", "PsFlags", "PsLeakHooks", "PsLeakNs",
    "PsMemProbe", "PsOwnHooks", "PsOwnNs", "PsProbeNs", "PsSem", "PsTyExtra",
    "PsTyHooks", "PsTyNs", "PsUtilNs", "PsWire",
}
# Scope-out file-scope data this slice must NOT touch.
KEPT_GLOBALS = {"g_sem": "b", "g_unit_path": "a"}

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


def _impl_bodies(code, header):
    return [_brace_body(code, m.end() - 1)
            for m in re.finditer(header + r"\s*\{", code)]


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


def _statics(body):
    return [m for m in _top_members(body)
            if re.match(r"^pub\s+static\b", m)
            or re.match(r"^static\b", m)]


def check_source(src):
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    got = {r["name"]: r["class"] for r in rows}
    if RETIRED in got:
        fails.append("the retired %s definition is still at file scope" % RETIRED)
    for name, klass in KEPT_GLOBALS.items():
        if got.get(name) != klass:
            fails.append("scope-out file-scope data %s changed: %r"
                         % (name, got.get(name)))
    extra = set(got) - set(KEPT_GLOBALS) - {RETIRED}
    if extra:
        fails.append("the unit gained file-scope data: %s" % sorted(extra))
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    structs = dg._structs(src)
    if set(structs) != EXPECTED_TYPES:
        fails.append("the unit's file-scope type set changed: added=%s "
                     "removed=%s" % (sorted(set(structs) - EXPECTED_TYPES),
                                     sorted(EXPECTED_TYPES - set(structs))))

    # `struct ParseSupport { ... } use SupportOps;` layout.
    m = re.search(r"pub\s+struct\s+ParseSupport\s*\{(.*?)\}\s*use\s+SupportOps;",
                  code, re.S)
    if not m:
        fails.append("the ParseSupport struct / use SupportOps; shape is gone")
    else:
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
        if fields != HOST_FIELDS:
            fails.append("ParseSupport fields changed: %s" % fields)

    # The SupportOps trait declarations.
    tm = re.search(r"pub\s+trait\s+SupportOps\s*\{(.*?)\}", code, re.S)
    if not tm:
        fails.append("the SupportOps trait declaration is gone")
    else:
        decl = set(re.findall(r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", tm.group(1)))
        if decl != set(TRAIT_METHODS):
            fails.append("SupportOps trait declarations changed: %s"
                         % sorted(decl))

    accessors = list(re.finditer(
        r"\bpub\s+static\s+struct\s+ParseSupport\s*\*\s*" + ACCESSOR
        + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(accessors) != 1:
        fails.append("expected exactly one ParseSupport::get() accessor, found %d"
                     % len(accessors))
    else:
        body = _brace_body(code, accessors[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+ParseSupport\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("get() has %d function-local static ParseSupport "
                         "stores, expected 1" % len(stores))
        else:
            if stores[0] != SESSION:
                fails.append("get() function-local static is named %s, "
                             "expected %s" % (stores[0], SESSION))
            if not re.search(r"\breturn\s*&\s*" + re.escape(stores[0])
                             + r"\s*;", body):
                fails.append("get() does not return its local static")
        if re.search(r"(?:->|\.)\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("get() calls a method through an instance handle")

    factory_blocks = _impl_bodies(code, r"\b(?:impl|methods)\s+ParseSupport\b")
    if len(factory_blocks) != 1:
        fails.append("expected exactly one impl ParseSupport block, found %d"
                     % len(factory_blocks))
    else:
        members = _top_members(factory_blocks[0])
        statics = [m for m in members if re.search(r"\bstatic\b", m)]
        inst = [m for m in members if not re.search(r"\bstatic\b", m)]
        names = [_member_name(m) for m in statics]
        if names != [ACCESSOR]:
            fails.append("impl ParseSupport static members are %s, expected "
                         "exactly [%s]" % (names, ACCESSOR))
        if len(inst) != INHERENT_INSTANCE:
            fails.append("impl ParseSupport has %d inherent instance members, "
                         "expected %d" % (len(inst), INHERENT_INSTANCE))
        bad = [_member_name(m) for m in inst
               if not (_member_name(m) or "").startswith("ps_")]
        if bad:
            fails.append("impl ParseSupport gained non-ps_ instance members: %s"
                         % bad)

    trait_blocks = _impl_bodies(code, r"\b(?:impl|methods)\s+SupportOps\s+for\s+ParseSupport\b")
    if len(trait_blocks) != 1:
        fails.append("expected exactly one impl SupportOps for ParseSupport "
                     "block, found %d" % len(trait_blocks))
    else:
        members = _top_members(trait_blocks[0])
        if any(re.search(r"\bstatic\b", m) for m in members):
            fails.append("impl SupportOps for ParseSupport gained a static "
                         "member")
        names = [_member_name(m) for m in members]
        if names != TRAIT_METHODS:
            fails.append("impl SupportOps for ParseSupport methods are %s, "
                         "expected %s" % (names, TRAIT_METHODS))
    return fails


# --- selftest fixtures -----------------------------------------------------
POSITIVE_TYPES = "\n".join(
    "pub struct %s {\n}" % n if n != "ParseSupport" else
    "pub struct ParseSupport {\n    struct PsWire wire;\n    struct PsDiag diag;\n"
    "    struct PsFlags flags;\n} use SupportOps;" for n in sorted(EXPECTED_TYPES))

POSITIVE = (
    "namespace grammar;\n"
    "pub trait SupportOps {\n"
    "    void note_slice(void);\n"
    "    int opaque_value_type(const char *type, int depth, const char **name);\n"
    "    int ps_str_escape_class( int e);\n"
    "    int ps_str_escape_class_at( int e, int depth);\n"
    "    int ps_iface_src_local( int e, int *vi);\n"
    "}\n"
    + POSITIVE_TYPES + "\n"
    "static struct PsSem *g_sem;\n"
    "static const char *g_unit_path = \"\";\n"
    "impl ParseSupport {\n"
    + "".join("pub int ps_m%d(){\n    return self->flags.map_sig;\n}\n" % i
              for i in range(INHERENT_INSTANCE))
    + "pub static struct ParseSupport *get(){\n"
    "    static struct ParseSupport parse_support_session;\n"
    "    return &parse_support_session;\n"
    "}\n"
    "}\n"
    "impl SupportOps for ParseSupport {\n"
    "    void note_slice(void) { }\n"
    "    int opaque_value_type(const char *type, int depth, const char **name) { return 0; }\n"
    "    int ps_str_escape_class( int e) { return 0; }\n"
    "    int ps_str_escape_class_at( int e, int depth) { return 0; }\n"
    "    int ps_iface_src_local( int e, int *vi) { return 0; }\n"
    "}\n")


def selftest():
    failures = []

    def case(name, src, want_ok):
        fails = check_source(src)
        if want_ok and fails:
            failures.append("%s: expected pass, got %s" % (name, fails))
        if not want_ok and not fails:
            failures.append("%s: expected failure, got pass" % name)

    case("positive", POSITIVE, True)
    case("retired_definition", POSITIVE.replace(
        "static struct PsSem *g_sem;",
        "static struct PsSem *g_sem;\nstatic struct ParseSupport g_support;"),
        False)
    case("retired_code", POSITIVE.replace(
        "return &parse_support_session;", "return &g_support;"), False)
    case("retired_in_comment_ok", POSITIVE.replace(
        "impl ParseSupport {",
        "/* was g_support */\nimpl ParseSupport {"), True)
    case("no_local_store", POSITIVE.replace(
        "    static struct ParseSupport parse_support_session;\n", ""), False)
    case("handle_store", POSITIVE.replace(
        "static struct ParseSupport parse_support_session;",
        "static struct ParseSupport *parse_support_session;"), False)
    case("two_local_stores", POSITIVE.replace(
        "    static struct ParseSupport parse_support_session;\n",
        "    static struct ParseSupport parse_support_session;\n"
        "    static struct ParseSupport other;\n"), False)
    case("wrong_session_name", POSITIVE.replace(
        "parse_support_session", "support_session"), False)
    case("wrong_return", POSITIVE.replace(
        "return &parse_support_session;", "return 0;"), False)
    case("instance_handle_call", POSITIVE.replace(
        "return &parse_support_session;",
        "parse_support_session.ps_m0();\n    return &parse_support_session;"),
        False)
    case("extra_static_method", POSITIVE.replace(
        "pub int ps_m0(){", "pub static int extra(){\n    return 0;\n}\n"
        "pub int ps_m0(){", 1), False)
    case("inherent_method_removed", POSITIVE.replace(
        "pub int ps_m0(){\n    return self->flags.map_sig;\n}\n", "", 1), False)
    case("inherent_method_added", POSITIVE.replace(
        "pub static struct ParseSupport *get(){",
        "pub int extra(){ return 0; }\npub static struct ParseSupport *get(){"),
        False)
    case("trait_method_removed", POSITIVE.replace(
        "    int ps_iface_src_local( int e, int *vi) { return 0; }\n", ""), False)
    case("trait_static_added", POSITIVE.replace(
        "    void note_slice(void) { }",
        "    static void note_slice(void) { }"), False)
    case("trait_impl_gone", POSITIVE.replace(
        "impl SupportOps for ParseSupport {", "impl OtherOps for ParseSupport {"),
        False)
    case("supportops_decl_removed", POSITIVE.replace(
        "    int ps_iface_src_local( int e, int *vi);\n", ""), False)
    case("host_field_added", POSITIVE.replace(
        "    struct PsFlags flags;\n", "    struct PsFlags flags;\n    int extra;\n"),
        False)
    case("host_field_dropped", POSITIVE.replace(
        "    struct PsFlags flags;\n", ""), False)
    case("host_use_dropped", POSITIVE.replace(
        "} use SupportOps;", "}"), False)
    case("new_unit_type", POSITIVE.replace(
        "impl ParseSupport {", "pub struct ExtraKind {\n}\n\nimpl ParseSupport {", 1),
        False)
    case("new_file_scope_data", POSITIVE.replace(
        "impl SupportOps for ParseSupport {",
        "static int g_extra_count;\nimpl SupportOps for ParseSupport {"), False)
    case("g_sem_removed", POSITIVE.replace(
        "static struct PsSem *g_sem;\n", ""), False)
    case("get_with_void", POSITIVE.replace(
        "pub static struct ParseSupport *get(){",
        "pub static struct ParseSupport *get(void){"), True)

    if failures:
        for f in failures:
            print("parsesupport_state_check selftest: FAIL: " + f)
        return 1
    print("parsesupport_state_check selftest: ok (24 cases: positive, retired "
          "definition, retired code, retired name in comment ok, no local "
          "store, handle store, two local stores, wrong session name, wrong "
          "return, instance-handle call, extra static method, inherent method "
          "removed/added, trait method removed/static added, trait impl gone, "
          "SupportOps decl removed, host field added/dropped, host use "
          "dropped, new unit type, new file-scope data, g_sem removed, "
          "get() with void)")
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
        print("parsesupport_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src)
    if fails:
        for f in fails:
            print("parsesupport_state_check: FAIL: " + f)
        return 1
    print("parsesupport_state_check: ok (no g_support in %s; get() returns the "
          "one function-local static ParseSupport and stays the only impl "
          "ParseSupport static; 77 inherent ps_* instance methods, the 5 "
          "SupportOps trait instance methods, the 3-field host layout and "
          "the g_sem/g_unit_path scope-out data are unchanged)" % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
