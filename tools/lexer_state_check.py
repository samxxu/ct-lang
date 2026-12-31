#!/usr/bin/env python3
"""SH-209 DG-09 stage II: the Lexer host is function-scope.

`lex/Lexer.type.ct` kept the one `Lexer` instance in the file-scope value
definition `static struct Lexer g_lexer;` (D-117 (b), register row
`selfhost/ct-ast/lex/Lexer.type.ct:249 g_lexer`).  Stage II deletes that
definition (with the vptr-order comment above it) and holds the same
process-lifetime instance in a function-local `static struct Lexer
lexer_session;` inside the existing `Lexer::get()` accessor, which returns its
address.  `--class b` drops 107 -> 106 with no new file-scope data, no new (a)
value, no new type/field, no new method and no `char *`/goto.

`Lexer` carries an `impl LexOps for Lexer` trait impl (5 instance methods:
tok_is, tok_prefix, tok_copy, tok_cstr, tok_first), so the generated C carries
the trait-vptr static initialiser.  The emitter's `emit_vptr_stmts` path
already initialises the function-local static of `EmitBoundary.c`'s `entry`,
`StmtMatch.c`'s `match_host` and the earlier stage II host slices; this slice
relies on the same path, verified by the two-round seed re-sign, `check-seed`
and the lexer/token behaviour fixtures.

`Lexer::get()` is the accessor `main.ct` and `ParseUnit.h.ct` call; its name,
signature (`pub static struct Lexer *`) and visibility are unchanged and it
stays the only static member of `impl Lexer` (no new get()/method).  The 10
inherent instance members (`view_ok`, `suffix`, `tok_view`, `sync`,
`scan_digit`, `next_impl`, `next`, `init`, `peek`, `patch`) and the 5 LexOps
trait-impl instance methods stay instance methods (D-116: no static method
called through an instance handle).  `struct Lexer` keeps its 4 fields,
`LexView`/`LexCursor`/`LexToken`/`TokView`/`LexerNs` their layouts, and
`LexerNs::num_accumulate` its one static helper.  `g_pkg` / `g_pat` are
untouched.

The checker pins: no `g_lexer` name left in the code, the unit has no
file-scope data definition left at all, exactly one `Lexer::get()` returning
its single function-local static `Lexer`, `impl Lexer` unchanged (get only as
a static; the 10 inherent instance members), the `impl LexOps for Lexer`
trait-impl instance methods intact, `pub trait LexOps`'s 5 prototypes, the
`LexerNs` static helper, and the type layouts unchanged.

Usage:
  python3 tools/lexer_state_check.py --check
  python3 tools/lexer_state_check.py --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TARGET = os.path.join("selfhost", "ct-ast", "lex", "Lexer.type.ct")
HOLDER = "Lexer"
ACCESSOR = "get"
SESSION = "lexer_session"
RETIRED = "g_lexer"
# `impl Lexer`: get() only as a static, the existing 10 instance members.
FACTORY_METHODS = ["get"]
LEXER_INSTANCE = ["view_ok", "suffix", "tok_view", "sync", "scan_digit",
                  "next_impl", "next", "init", "peek", "patch"]
# `impl LexOps for Lexer`: the 5 trait instance methods.
LEXOPS_METHODS = ["tok_is", "tok_prefix", "tok_copy", "tok_cstr", "tok_first"]
# `impl LexerNs`: the one private static helper.
LEXERNS_STATICS = ["num_accumulate"]
TRAIT_METHODS = ["tok_is", "tok_prefix", "tok_copy", "tok_cstr", "tok_first"]
LEXER_FIELDS = ["cursor", "token", "view", "cbuf"]
TOKVIEW_FIELDS = ["ptr", "len"]
LEXVIEW_FIELDS = ["src", "srclen", "pos", "bol", "line", "tokstart", "lstart",
                  "tok", "toknum", "tokline", "tokfloat", "toktrunc", "tokovf",
                  "text_ptr", "text_len", "suffix_ptr", "suffix_len"]
LEXCURSOR_FIELDS = ["src", "pos", "bol", "srclen", "line", "tokstart",
                    "lstart"]
LEXTOKEN_FIELDS = ["tok", "tokstr", "toknum", "toksuffix", "toktrunc",
                   "tokovf", "tokline", "tokfloat"]
UNIT_TYPES = ["LexCursor", "LexToken", "LexView", "Lexer", "LexerNs",
              "TokView"]
CALLERS = {
    "selfhost/ct-ast/main.ct": "lex::Lexer::get()",
    "selfhost/ct-ast/grammar/ParseUnit.h.ct": "lex::Lexer::get()",
}

_DG09 = None


def _dg09():
    """The one D-117 (a)/(b) scanner, loaded without changing sys.path."""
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
    """The body of the single `header { ... }` block, or None."""
    matches = list(re.finditer(header + r"\s*\{", code))
    if len(matches) != 1:
        return None
    return _brace_body(code, matches[0].end() - 1)


def _impl_bodies(code, header):
    """Every body of the `header { ... }` blocks."""
    return [_brace_body(code, m.end() - 1)
            for m in re.finditer(header + r"\s*\{", code)]


def _statics(body):
    names = re.findall(
        r"(?m)^[ \t]*(?:pub\s+)?static\b[^\n]*?\b"
        r"([A-Za-z_][A-Za-z0-9_]*)\s*\(", body)
    return names


# One member definition at impl-body top level: an instance method, whether it
# is written multi-line (`    int name(`) or on one line
# (`pub const char *name(`).  A `static` member never matches.
_MEMBER_RE = (r"(?m)^[ \t]*(?:pub[ \t]+)?"
              r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+|int[ \t]+"
              r"|long[ \t]+|unsigned[ \t]+long[ \t]+)"
              r"(?P<a>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")
_PUB_MEMBER_RE = (r"(?m)^[ \t]*pub[ \t]+"
                  r"(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+"
                  r"|int[ \t]+|long[ \t]+|unsigned[ \t]+long[ \t]+)"
                  r"(?P<b>[A-Za-z_][A-Za-z0-9_]*)[ \t]*\(")


def _methods(body):
    """Member definitions at impl-body top level (multi-line or one-line)."""
    out = []
    for rx, grp in ((_MEMBER_RE, "a"), (_PUB_MEMBER_RE, "b")):
        for m in re.finditer(rx, body):
            if m.group(grp) not in out:
                out.append(m.group(grp))
    return out


def _declarator_name(head):
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*(?:\[[^\]]*\])?$", head)
    return m.group(1) if m else head


def check_source(src):
    """Return the list of shape failures for one Lexer unit source."""
    fails = []
    dg = _dg09()
    code = dg.preprocess(src)

    rows = dg.scan_text(src)
    if rows:
        fails.append("the unit still defines file-scope data: %s"
                     % ", ".join("%s:%s" % (r["name"], r["class"])
                                 for r in rows))
    structs = dg._structs(src)
    if sorted(structs) != UNIT_TYPES:
        fails.append("the unit file-scope types are %s, expected exactly %s"
                     % (sorted(structs), UNIT_TYPES))
    else:
        for name, want in (("Lexer", LEXER_FIELDS),
                           ("TokView", TOKVIEW_FIELDS),
                           ("LexView", LEXVIEW_FIELDS),
                           ("LexCursor", LEXCURSOR_FIELDS),
                           ("LexToken", LEXTOKEN_FIELDS),
                           ("LexerNs", [])):
            got = [_declarator_name(h) for h in structs[name][1]]
            if got != want:
                fails.append("%s fields are %s, expected %s"
                             % (name, got, want))
    if re.search(r"\b" + RETIRED + r"\b", code):
        fails.append("the retired %s name is still in the code" % RETIRED)

    definitions = list(re.finditer(
        r"\bpub\s+static\s+struct\s+" + HOLDER + r"\s*\*\s*"
        + ACCESSOR + r"\s*\(\s*(?:void)?\s*\)\s*\{", code))
    if len(definitions) != 1:
        fails.append("expected exactly one %s::%s() accessor, found %d"
                     % (HOLDER, ACCESSOR, len(definitions)))
    else:
        body = _brace_body(code, definitions[0].end() - 1)
        stores = re.findall(
            r"\bstatic\s+struct\s+" + HOLDER + r"\s+"
            r"([A-Za-z_][A-Za-z0-9_]*)\s*;", body)
        if len(stores) != 1:
            fails.append("%s() has %d function-local static %s stores, "
                         "expected 1" % (ACCESSOR, len(stores), HOLDER))
        elif not re.search(r"\breturn\s*&\s*" + re.escape(stores[0]) + r"\s*;",
                           body):
            fails.append("%s() does not return its local static" % ACCESSOR)
        if re.search(r"->\s*[A-Za-z_][A-Za-z0-9_]*\s*\(", body):
            fails.append("%s() calls a method through an instance handle"
                         % ACCESSOR)
        if re.search(r"[A-Za-z_][A-Za-z0-9_]*\s*->\s*[A-Za-z_]", body):
            fails.append("%s() dereferences an instance handle" % ACCESSOR)

    factory = _impl_body(code, r"\b(?:impl|methods)\s+" + HOLDER + r"\b")
    if factory is None:
        fails.append("expected exactly one impl %s block" % HOLDER)
    else:
        names = _statics(factory)
        if sorted(names) != sorted(FACTORY_METHODS):
            fails.append("impl %s static methods are %s, expected exactly %s"
                         % (HOLDER, names, FACTORY_METHODS))
        inst = _methods(factory)
        if sorted(inst) != sorted(LEXER_INSTANCE):
            fails.append("impl %s instance members are %s, expected exactly %s"
                         % (HOLDER, inst, LEXER_INSTANCE))

    trait_impl = _impl_body(code, r"\b(?:impl|methods)\s+LexOps\s+for\s+" + HOLDER + r"\b")
    if trait_impl is None:
        fails.append("expected impl LexOps for " + HOLDER)
    else:
        found = _methods(trait_impl)
        if sorted(found) != sorted(LEXOPS_METHODS):
            fails.append("impl LexOps for %s instance methods changed: %s"
                         % (HOLDER, found))
        if _statics(trait_impl):
            fails.append("a static method was added to impl LexOps for "
                         + HOLDER)

    ns_body = _impl_body(code, r"\b(?:impl|methods)\s+LexerNs\b")
    if ns_body is None:
        fails.append("expected exactly one impl LexerNs block")
    else:
        names = _statics(ns_body)
        if sorted(names) != sorted(LEXERNS_STATICS):
            fails.append("impl LexerNs static methods are %s, expected exactly "
                         "%s" % (names, LEXERNS_STATICS))
        if _methods(ns_body):
            fails.append("impl LexerNs gained instance members: %s"
                         % _methods(ns_body))

    trait_decl = _impl_body(code, r"\bpub\s+trait\s+LexOps\b")
    if trait_decl is None:
        fails.append("expected pub trait LexOps")
    else:
        protos = re.findall(
            r"(?m)^[ \t]*(?:(?:const[ \t]+)?char[ \t]*\*[ \t]*|void[ \t]+"
            r"|int[ \t]+|long[ \t]+)\s*([A-Za-z_][A-Za-z0-9_]*)\s*\(",
            trait_decl)
        if sorted(set(protos)) != sorted(TRAIT_METHODS):
            fails.append("trait LexOps prototypes are %s, expected exactly %s"
                         % (protos, TRAIT_METHODS))

    return fails


def _positive():
    return """
namespace lex;

pub struct LexerNs {
}

pub struct TokView {
    const char *ptr;
    int len;
}

pub struct LexView {
    const char *src;
    int srclen;
    int pos;
    int bol;
    int line;
    int tokstart;
    int lstart;
    int tok;
    long toknum;
    int tokline;
    int tokfloat;
    int toktrunc;
    int tokovf;
    const char *text_ptr;
    int text_len;
    const char *suffix_ptr;
    int suffix_len;
}

struct LexCursor {
    const char *src;
    int pos;
    int bol;
    int srclen;
    int line;
    int tokstart;
    int lstart;
}

struct LexToken {
    int tok;
    TokView tokstr;
    long toknum;
    TokView toksuffix;
    int toktrunc;
    int tokovf;
    int tokline;
    int tokfloat;
}

struct Lexer {
    struct LexCursor cursor;
    struct LexToken token;
    struct LexView view;
    Vec<char> cbuf;
}

struct LexerNs;
pub trait LexOps {
    int tok_is(const char *s);
    int tok_prefix(const char *s);
    int tok_copy(char *out, int cap);
    const char *tok_cstr(void);
    int tok_first(void);
}

impl LexerNs {
static long num_accumulate(long v, int base, int d, int *ovf)
{
    return v;
}
}

impl LexOps for Lexer {
    int tok_is(const char *s)
    {
        return 0;
    }
    int tok_prefix(const char *s)
    {
        return 0;
    }
    int tok_copy(char *out, int cap)
    {
        return 0;
    }
    const char *tok_cstr(void)
    {
        return 0;
    }
    int tok_first(void)
    {
        return 0;
    }
}

impl Lexer {
    pub int view_ok()
{
    return 0;
}
    pub void suffix(int start, int len)
{
}
    pub void tok_view(int start, int len)
{
}
    pub void sync()
{
}
    pub void scan_digit(int c)
{
}
    pub void next_impl()
{
}
    pub void next()
{
}
    pub void init(const char *src, int len)
{
}
    pub int peek()
{
    return 0;
}
    pub void patch(const struct LexView *in)
{
}
    pub static struct Lexer * get()
{
    static struct Lexer lexer_session;
    return &lexer_session;
}
}
"""


POSITIVE = _positive()


def selftest():
    failures = []

    def case(name, src, want_ok):
        got = check_source(src)
        if bool(got) == want_ok:
            failures.append("%s: %r" % (name, got))

    STORE = ("    static struct Lexer lexer_session;\n"
             "    return &lexer_session;")
    case("positive", POSITIVE, True)
    case("file_scope_value",
         POSITIVE.replace(STORE, "    return &g_lexer;")
         .replace("impl Lexer {",
                  "static struct Lexer g_lexer;\n\n"
                  "impl Lexer {", 1),
         False)
    case("legacy_name_in_body",
         POSITIVE.replace("return &lexer_session;", "return &g_lexer;"),
         False)
    case("legacy_name_in_comment_ok",
         POSITIVE.replace("impl Lexer {",
                          "/* retired g_lexer: */\n"
                          "impl Lexer {", 1),
         True)
    case("no_local_store",
         POSITIVE.replace(STORE, "    return 0;"),
         False)
    case("handle_store",
         POSITIVE.replace("static struct Lexer lexer_session;",
                          "static struct Lexer *lexer_session;"),
         False)
    case("two_local_stores",
         POSITIVE.replace(
             "    return &lexer_session;",
             "    static struct Lexer other;\n"
             "    return &lexer_session;"),
         False)
    case("return_other",
         POSITIVE.replace("return &lexer_session;", "return 0;"),
         False)
    case("wrong_accessor",
         POSITIVE.replace("pub static struct Lexer * get()",
                          "pub static struct Lexer * lexer_get()"),
         False)
    case("instance_handle_call",
         POSITIVE.replace("    return &lexer_session;",
                          "    lexer_session->sync();\n"
                          "    return &lexer_session;"),
         False)
    case("extra_factory_method",
         POSITIVE.replace("impl Lexer {\n",
                          "impl Lexer {\n"
                          "    pub static struct Lexer *make()\n"
                          "    {\n"
                          "        static struct Lexer other;\n"
                          "        return &other;\n    }\n", 1),
         False)
    case("factory_instance_member_removed",
         POSITIVE.replace("    pub int peek()\n{\n    return 0;\n}\n", ""),
         False)
    case("factory_instance_method_added",
         POSITIVE.replace("impl Lexer {\n",
                          "impl Lexer {\n"
                          "    pub int extra()\n{\n    return 0;\n}\n", 1),
         False)
    case("trait_impl_gone",
         POSITIVE.replace("impl LexOps for Lexer {\n", ""),
         False)
    case("trait_method_lost",
         POSITIVE.replace(
             "    int tok_first(void)\n    {\n        return 0;\n    }\n", ""),
         False)
    case("trait_static_method_added",
         POSITIVE.replace("impl LexOps for Lexer {\n",
                          "impl LexOps for Lexer {\n"
                          "    static int helper(void)\n"
                          "    {\n        return 0;\n    }\n"),
         False)
    case("lexer_field_added",
         POSITIVE.replace("    Vec<char> cbuf;\n",
                          "    Vec<char> cbuf;\n    int extra;\n"), False)
    case("lexer_field_dropped",
         POSITIVE.replace("    Vec<char> cbuf;\n", ""), False)
    case("lexview_field_added",
         POSITIVE.replace("    int suffix_len;\n}",
                          "    int suffix_len;\n    int extra;\n}"),
         False)
    case("lexerns_static_removed",
         POSITIVE.replace(
             "static long num_accumulate(long v, int base, int d, int *ovf)\n"
             "{\n    return v;\n}\n", ""),
         False)
    case("lexerns_instance_member",
         POSITIVE.replace("impl LexerNs {\n",
                          "impl LexerNs {\n"
                          "    int extra()\n    {\n        return 0;\n    }\n",
                          1),
         False)
    case("second_file_scope_value",
         POSITIVE.replace("pub struct LexerNs {",
                          "static int g_extra_count;\n"
                          "pub struct LexerNs {", 1),
         False)
    case("extra_unit_type",
         POSITIVE.replace("pub struct LexerNs {",
                          "pub struct ExtraKind {\n}\n"
                          "pub struct LexerNs {", 1),
         False)
    case("get_with_void",
         POSITIVE.replace("pub static struct Lexer * get()",
                          "pub static struct Lexer * get(void)"),
         True)
    case("trait_method_lost_from_decl",
         POSITIVE.replace("    int tok_first(void);\n", ""),
         False)

    if failures:
        for f in failures:
            print("lexer_state_check selftest: FAIL: " + f)
        return 1
    print("lexer_state_check selftest: ok (24 cases: source positive, "
          "file-scope value, legacy name in code, legacy name in comment ok, "
          "no local store, handle store, two local stores, wrong return, wrong "
          "accessor, instance-handle call, extra factory method, factory "
          "instance member removed/added, trait impl gone, trait method lost, "
          "trait static method added, Lexer field added/dropped, LexView field "
          "added, LexerNs helper removed, LexerNs instance member, second "
          "file-scope value, extra type, get() with void, trait prototype "
          "lost)")
    return 0


def _callers():
    fails = []
    for rel, needle in CALLERS.items():
        path = os.path.join(ROOT, rel)
        if not os.path.isfile(path):
            fails.append("missing caller %s" % rel)
            continue
        text = open(path, encoding="utf-8").read()
        if needle not in text:
            fails.append("%s no longer calls %s" % (rel, needle))
    return fails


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
        print("lexer_state_check: no %s" % path, file=sys.stderr)
        return 2
    src = open(path, encoding="utf-8").read()
    fails = check_source(src) + _callers()
    if fails:
        for f in fails:
            print("lexer_state_check: FAIL: " + f)
        return 1
    print("lexer_state_check: ok (no g_lexer in %s; the unit has no file-scope "
          "data left; Lexer::get() returns the one function-local static "
          "Lexer and main.ct/ParseUnit.h.ct still call it; Lexer keeps its 4 "
          "fields, the 10 inherent instance methods and static get(); the 5 "
          "LexOps trait methods stay instance; the LexerNs helper stays)"
          % TARGET)
    return 0


if __name__ == "__main__":
    sys.exit(main())
