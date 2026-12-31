#!/usr/bin/env python3
"""pucfg_state_check.py - SH-209 DG-09 (a)-slice: the ParseUnit session state.

`grammar/ParseUnit.h.ct` kept four file-scope mutable value definitions (D-117
(a) rows 83/94/95/96):

    static int   g_pe_inited;      /* the singleton set has been wired   */
    static int   g_ct_ncname;      /* #c-name table cursor               */
    static char *g_ct_cname_buf;   /* blanked source copy of the scan    */
    static int   g_ct_cname_len;   /* its length                         */

`PuCfg::init` / `PuCfg::set_sym` flip the first one; `ct_cname_scan` fills the
other three and `PuCfg::set_source` / `cname_for` / `cname_count` read them.
They are the parse session's own state, so the slice parks them on `PuCfg`,
the unit's session type -- in the singleton-instance shape of battle
`sh209-dg09-ab` (verdict B): the instance is the function-local `static` inside
`PuCfg::get()`, reached through the existing static-path call `PuCfg::get()`.
No bare value and no holding slot are added at file scope, so the D-117 (b)
row set is unchanged (D-117: a `get()`-local `static` is function scope and
counts as neither (a) nor (b); `ast/StrPool.type.ct` set the precedent).

The `#c-name` cursor becomes the record's own `cname_rows` (row table + used
rows), so no separate index value and no table alias live at file scope.

The five collaborator pointers (`g_pe_arena`/`lex`/`parse`/`sup`/`sym`), the
stream value (`g_pe_stream`) and the row table (`g_ct_cnames`) are D-117 (b)
and are NOT migrated here; `--class b` / `--register` stay green.

No new type, no new method name, no `char *` *declaration* anywhere (the one
retired `char *` became the record field `cname_src`), no `goto`, no `static`
inside an `impl` other than the `get()` instance itself, no member called
through an instance handle (`PuCfg::get()->f()` is the static path, not
`x->f()`, so D-116 does not apply), no `--emit-c` contract change.

The check is deliberately narrow (one file, six facts):
  1. the retired four names are gone from code (comments may keep them);
  2. the unit's file-scope data set is exactly the frozen (b) set -- no new
     value, no new handle, no table alias; `g_pucfg` does not exist;
  3. `struct PuCfg` declares `int pe_inited;`, `int cname_rows;`,
     `char *cname_src;`, `int cname_len;` -- and `struct PuCfg;` is forward
     declared ahead of the `get()` impl that precedes the pre-scan helpers;
  4. `impl PuCfg` holds exactly one method, `get()`, whose body is the
     function-local `static struct PuCfg c;` + `return &c;` pair, and it sits
     above `ct_cname_reset` / `ct_cname_scan` (the frozen seed reads the unit
     in source order, so the instance must be reachable there);
  5. every retired state is reached through `PuCfg::get()-><field>`:
     `set_sym` / `init` (pe_inited), the scan and reset (cname_rows /
     cname_src / cname_len), `set_source` / `cname_for` / `cname_count`;
  6. the scan bounds the cursor by `CT_CNAME_MAX` and the readers walk the
     table up to it.

Usage:
    python3 tools/pucfg_state_check.py --check [--root R]
    python3 tools/pucfg_state_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "ParseUnit.h.ct")

RETIRED = ("g_pe_inited", "g_ct_ncname", "g_ct_cname_buf", "g_ct_cname_len")
GET = "PuCfg::get()"
TABLE = "g_ct_cnames"
# The D-117 (b) definitions of this unit: frozen, only the table may shift.
FROZEN_B = {"g_pe_arena", "g_pe_lex", "g_pe_stream", "g_pe_parse",
            "g_pe_sup", "g_pe_sym", TABLE}
FIELDS = [("int", "pe_inited"), ("int", "cname_rows"),
          ("char *", "cname_src"), ("int", "cname_len")]


def strip_comments(text):
    """Blank out comments, keeping line numbers (a `/* */` keeps its newlines)."""
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def data_globals(text, types=("static", "pub")):
    """File-scope data declarations (column 0, ends in `;`, no `(` before it)."""
    found = []
    for line in text.split("\n"):
        if not re.match(r"(?:%s)\b" % "|".join(types), line):
            continue
        stmt = line.strip()
        if not stmt.endswith(";"):
            continue
        if "(" in stmt.split("=")[0]:
            continue
        decl = stmt.rstrip(";").split("=")[0]
        decl = re.sub(r"\[[^\]]*\]", " ", decl)      # a table's subscripts
        m = re.findall(r"[A-Za-z_][A-Za-z0-9_]*", decl)
        if m:
            found.append((m[-1], stmt))
    return found


def struct_fields(text, name):
    """Declarator lines of `struct <name> { ... }` (the definition, not refs)."""
    m = None
    for m in re.finditer(r"(?m)^(?:pub\s+)?struct\s+%s\s*\{" % re.escape(name),
                         text):
        pass
    if m is None:
        return None
    close = text.find("\n}", m.end())
    if close < 0:
        return None
    return [ln.strip() for ln in text[m.end():close].split("\n") if ln.strip()]


def impl_blocks(text):
    """[(start, head, body_start, body_text)] for every `impl ... { }` block."""
    out = []
    for m in re.finditer(r"(?m)^(?:impl|methods)\s+([^{\n]+?)\s*\{", text):
        open_at = m.end() - 1
        depth = 0
        for i in range(open_at, len(text)):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    out.append((m.start(), m.group(1).strip(), open_at,
                                text[open_at:i + 1]))
                    break
    return out


def impl_heads(text):
    """[(start, head)] for every `impl <head> {` at column 0."""
    return [(start, head) for start, head, _, _ in impl_blocks(text)]


def owning_impl(text, pos):
    """The impl head a position falls under (the last `impl` before it)."""
    owner = None
    for start, head in impl_heads(text):
        if start > pos:
            break
        owner = head
    return owner


def method_def(body, name):
    """(signature match, body text) for the method definition of `name`."""
    m = re.search(r"(?m)^([ \t]*(?:pub[ \t]+)?(?:static[ \t]+)?[\w \t\*]*\b%s\s*"
                  r"\([^()]*\))[ \t]*\n?[ \t]*\{"
                  % re.escape(name), body)
    if not m:
        return None, None
    open_at = m.end() - 1
    depth = 0
    for i in range(open_at, len(body)):
        if body[i] == "{":
            depth += 1
        elif body[i] == "}":
            depth -= 1
            if depth == 0:
                return m, body[open_at:i + 1]
    return m, None


def method_body(code, name):
    """Body of method `name` (any impl), or None."""
    return method_def(code, name)[1]


def function_body(text, name):
    """Body of a file-scope `static <type> <name>(...)` definition, or None."""
    m = re.search(r"(?m)^static\s+[\w \t\*]*\b%s\s*\([^()]*\)[ \t]*\n?[ \t]*\{"
                  % re.escape(name), text)
    if not m:
        return None
    open_at = m.end() - 1
    depth = 0
    for i in range(open_at, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[open_at:i + 1]
    return None


def check(root):
    path = os.path.join(root, TARGET) if root else os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        raw = fh.read()
    code = strip_comments(raw)
    errors = []

    # 1. The retired names survive only in comments.
    for i, line in enumerate(code.split("\n"), 1):
        for name in RETIRED:
            if re.search(r"\b%s\b" % name, line):
                errors.append("%s:%d: the retired global `%s` is still used in "
                              "code" % (TARGET, i, name))

    # 2. The file-scope data set is exactly the frozen (b) set: the singleton
    #    is a `get()`-local static, so nothing new may appear here.
    names = set(n for n, _ in data_globals(code))
    for n, stmt in data_globals(code):
        if n in FROZEN_B:
            continue
        errors.append("%s: `%s` is a file-scope data definition outside the "
                      "D-117 (b) set (`%s`); the PuCfg instance lives in "
                      "`%s`" % (TARGET, n, stmt, GET))
    for n in sorted(FROZEN_B - names):
        errors.append("%s: the (b) definition `%s` disappeared; this slice does "
                      "not migrate (b)" % (TARGET, n))

    # 3. The record's fields, and the forward declaration its store needs.
    fields = struct_fields(code, "PuCfg")
    if fields is None:
        errors.append("%s: `struct PuCfg` has no body" % TARGET)
        return errors
    for typ, name in FIELDS:
        pat = re.escape(typ) + r"\s*" + re.escape(name) + r"\s*;"
        if not [f for f in fields if re.match(pat, f)]:
            errors.append("%s: `struct PuCfg` has no `%s %s;` field (%s)"
                          % (TARGET, typ, name, "; ".join(fields)))
    for f in fields:
        head = f.rsplit(";", 1)[0]
        ids = re.findall(r"[A-Za-z_][A-Za-z0-9_]*", head)
        name = ids[-1] if ids else ""
        if "cname" in name and re.search(r"ncname$|cname_nc?$|_n$|_?idx$", name):
            errors.append("%s: `struct PuCfg` carries a second cursor (`%s`); "
                          "the cursor is `cname_rows`" % (TARGET, f))
    fwd = re.search(r"(?m)^struct\s+PuCfg\s*;", code)
    if fwd is None:
        errors.append("%s: `struct PuCfg;` forward declaration is missing"
                      % TARGET)

    # 4. The singleton instance: one `get()`, function-local, ahead of readers.
    blocks = [(start, head, body) for (start, head, _, body)
              in impl_blocks(code) if head == "PuCfg"]
    if not blocks:
        errors.append("%s: `impl PuCfg` is gone" % TARGET)
    else:
        get_start, _, get_body = blocks[0]
        if fwd is not None and fwd.start() > get_start:
            errors.append("%s: `struct PuCfg;` does not precede `PuCfg::get()`"
                          % TARGET)
        m, body = method_def(get_body, "get")
        if body is None:
            errors.append("%s: `PuCfg::get()` is gone" % TARGET)
        else:
            sig = " ".join(m.group(1).split())
            if not re.fullmatch(r"pub\s+static\s+struct\s+PuCfg\s*\*\s*get\s*"
                                r"\(void\)", sig):
                errors.append("%s: `get()` is not "
                              "`pub static struct PuCfg *get(void)` (`%s`)"
                              % (TARGET, sig))
            if not re.search(r"\bstatic\s+struct\s+PuCfg\s+c\s*;", body) or \
                    not re.search(r"return\s*&\s*c\s*;", body):
                errors.append("%s: `PuCfg::get()` does not hold the instance "
                              "in a function-local `static struct PuCfg c;`"
                              % TARGET)
        # D-116: no method call through an instance handle anywhere in the unit
        for m in re.finditer(r"%s\s*->\s*[A-Za-z_]\w*\s*\(" % re.escape(GET), code):
            errors.append("%s: `%s` is used as a receiver (`%s`); the static "
                          "path reads `%s->field`, never a member call"
                          % (TARGET, GET, m.group(0).strip(), GET))
        # the frozen seed reads the unit in source order: `get()` must be
        # reachable where the pre-scan helpers run
        for helper in ("ct_cname_reset", "ct_cname_scan"):
            hm = re.search(r"(?m)^static\s+[\w \t\*]*\b%s\s*\(" % helper, code)
            if hm and get_start > hm.start():
                errors.append("%s: `impl PuCfg` (with `get()`) comes after "
                              "`%s`; the frozen seed reads the unit in source "
                              "order" % (TARGET, helper))

    # 5./6. Every retired state is reached through the singleton handle.
    scan = function_body(code, "ct_cname_scan")
    if scan is None:
        errors.append("%s: `ct_cname_scan` is gone" % TARGET)
    else:
        for pat, what in (
                (r"%s\s*->\s*cname_rows\s*=\s*0\s*;" % re.escape(GET),
                 "re-point the cursor at row 0 for every scan"),
                (r"if\s*\([^)]*%s\s*->\s*cname_rows\s*<\s*CT_CNAME_MAX[^)]*\)"
                 % re.escape(GET),
                 "bound the cursor by `CT_CNAME_MAX`"),
                (r"%s\[\s*%s\s*->\s*cname_rows\s*\]\.type\s*="
                 % (TABLE, re.escape(GET)), "write the type cell"),
                (r"%s\[\s*%s\s*->\s*cname_rows\s*\]\.cname\s*="
                 % (TABLE, re.escape(GET)), "write the cname cell"),
                (r"%s\s*->\s*cname_rows\+\+\s*;" % re.escape(GET),
                 "advance the cursor after the row is complete"),
                (r"%s\s*->\s*cname_src\s*=" % re.escape(GET),
                 "park the blanked source copy on the record")):
            if not re.search(pat, scan):
                errors.append("%s: `ct_cname_scan` does not %s via `%s`"
                              % (TARGET, what, GET))

    for meth, field in (("init", "pe_inited"), ("set_sym", "pe_inited"),
                        ("set_source", "cname_src"), ("cname_for", "cname_rows"),
                        ("cname_count", "cname_rows")):
        m, body = method_def(code, meth)
        if body is None:
            errors.append("%s: `PuCfg::%s` is gone" % (TARGET, meth))
            continue
        if owning_impl(code, m.start()) != "PuCfg":
            errors.append("%s: `%s` is no longer a `PuCfg` method"
                          % (TARGET, meth))
            continue
        if not re.search(r"%s\s*->\s*%s\b" % (re.escape(GET), field), body):
            errors.append("%s: `PuCfg::%s` does not read `%s->%s`"
                          % (TARGET, meth, GET, field))
    reset = function_body(code, "ct_cname_reset")
    if reset is None:
        errors.append("%s: `ct_cname_reset` is gone" % TARGET)
    else:
        if not re.search(r"free\(\s*%s\s*->\s*cname_src\s*\)"
                         % re.escape(GET), reset):
            errors.append("%s: `ct_cname_reset` does not release "
                          "`%s->cname_src`" % (TARGET, GET))
        if not re.search(r"%s\s*->\s*cname_src\s*=\s*0\s*;" % re.escape(GET),
                         reset):
            errors.append("%s: `ct_cname_reset` does not clear "
                          "`%s->cname_src`" % (TARGET, GET))

    return errors


# ---------------------------------------------------------------------------
# self-test: the positive file and the regressions this slice removes
# ---------------------------------------------------------------------------

POSITIVE = """\
namespace grammar;

static struct Arena *g_pe_arena;
static struct Lexer *g_pe_lex;
static struct TokenStream g_pe_stream;
static struct Parser *g_pe_parse;
static struct ParseSupport *g_pe_sup;
static struct Symbols *g_pe_sym;

struct PuCfg;

impl PuCfg {
    pub static struct PuCfg *get(void)
    {
        static struct PuCfg c;
        return &c;
    }
}

#define CT_CNAME_MAX 512
struct UnitCNameRow {
    const char *type;
    const char *cname;
};
static struct UnitCNameRow g_ct_cnames[CT_CNAME_MAX];

static void ct_cname_reset(void)
{
    PuCfg::get()->cname_rows = 0;
    if (PuCfg::get()->cname_src) {
        free(PuCfg::get()->cname_src);
        PuCfg::get()->cname_src = 0;
    }
    PuCfg::get()->cname_len = 0;
}

static int ct_cname_scan(const char *src, int len)
{
    char *buf;
    if (!src || len <= 0) return 0;
    buf = (char *)malloc((size_t)len + 1);
    PuCfg::get()->cname_rows = 0;
    if (1 && PuCfg::get()->cname_rows < CT_CNAME_MAX) {
        g_ct_cnames[PuCfg::get()->cname_rows].type = 0;
        g_ct_cnames[PuCfg::get()->cname_rows].cname = 0;
        PuCfg::get()->cname_rows++;
    }
    PuCfg::get()->cname_src = buf;
    PuCfg::get()->cname_len = len;
    return 0;
}

pub struct PuCfg {
    int   pe_inited;
    int   cname_rows;
    char *cname_src;
    int   cname_len;
}

pub struct PuImports {
}

impl PuCfg {
    pub static void set_sym(void *symp)
{
    g_pe_sym = (struct Symbols *)symp;
    PuCfg::get()->pe_inited = 0;
}
}

impl PuCfg {
    pub static void init(void)
{
    if (PuCfg::get()->pe_inited) return;
    g_pe_arena = ast::Arena::get();
    PuCfg::get()->pe_inited = 1;
}
}

impl PuCfg {
    pub static int set_source(const char *src, int len)
{
    PuCfg::init();
    if (ct_cname_scan(src, len) != 0) return -1;
    g_pe_stream.set_src(PuCfg::get()->cname_src ? PuCfg::get()->cname_src : src);
    return 0;
}

    pub static const char *cname_for(const char *type)
{
    int i;
    for (i = 0; i < PuCfg::get()->cname_rows; i++)
        if (strcmp(g_ct_cnames[i].type, type) == 0) return g_ct_cnames[i].cname;
    return (const char *)0;
}

    pub static int cname_count(void)
{
    return PuCfg::get()->cname_rows;
}
}
"""


def run(root):
    """(rc, stdout, stderr) for one --check against `root`."""
    p = subprocess.run([sys.executable, os.path.abspath(__file__), "--check",
                        "--root", root], capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def selftest():
    work = tempfile.mkdtemp(prefix="pucfg.")
    bad = 0

    def write(body):
        d = os.path.join(work, "selfhost", "ct-ast", "grammar")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "ParseUnit.h.ct"), "w", encoding="utf-8") as fh:
            fh.write(body)

    def expect(label, body, want, needle):
        nonlocal bad
        write(body)
        rc, out, err = run(work)
        text = out + err
        if rc != want or needle not in text:
            print("pucfg_state_check selftest: FAIL: %s (rc=%d, want %d with "
                  "%r)\n%s" % (label, rc, want, needle, text[:500]),
                  file=sys.stderr)
            bad += 1

    expect("positive file", POSITIVE, 0, "pucfg_state: OK")
    expect("a retired global is back",
           POSITIVE.replace("struct PuCfg;\n",
                            "struct PuCfg;\nstatic int g_pe_inited;\n"),
           1, "is a file-scope data definition outside")
    expect("the file-scope holding slot is back",
           POSITIVE.replace("struct PuCfg;\n",
                            "static struct PuCfg g_pucfg;\n"),
           1, "is a file-scope data definition outside")
    expect("the retired name is still referenced",
           POSITIVE.replace("if (PuCfg::get()->pe_inited) return;",
                            "if (PuCfg::get()->g_pe_inited) return;"),
           1, "is still used in code")
    expect("a table alias is back",
           POSITIVE.replace("static struct UnitCNameRow g_ct_cnames[CT_CNAME_MAX];",
                            "static struct UnitCNameRow g_ct_cnames[CT_CNAME_MAX];\n"
                            "static struct UnitCNameRow *g_ct_cname_tail = g_ct_cnames;"),
           1, "is a file-scope data definition outside")
    expect("the record lost the init flag",
           POSITIVE.replace("    int   pe_inited;\n", ""),
           1, "has no `int pe_inited;` field")
    expect("the record lost the row count",
           POSITIVE.replace("    int   cname_rows;\n", ""),
           1, "has no `int cname_rows;` field")
    expect("the record kept a second cursor",
           POSITIVE.replace("    int   pe_inited;",
                            "    int   pe_inited;\n    int   ct_ncname;"),
           1, "carries a second cursor")
    expect("the forward declaration is gone",
           POSITIVE.replace("struct PuCfg;\n", "", 1),
           1, "`struct PuCfg;` forward declaration is missing")
    expect("the singleton moved out of get()",
           POSITIVE.replace("        static struct PuCfg c;\n        return &c;",
                            "        return (struct PuCfg *)0;"),
           1, "does not hold the instance in a function-local")
    expect("the singleton is a file-scope handle again",
           POSITIVE.replace("        static struct PuCfg c;\n        return &c;",
                            "        return &g_pucfg;"),
           1, "does not hold the instance in a function-local")
    expect("get() lost its static",
           POSITIVE.replace("pub static struct PuCfg *get(void)",
                            "pub struct PuCfg *get(void)"),
           1, "is not `pub static struct PuCfg *get(void)`")
    expect("the impl came after the pre-scan readers",
           POSITIVE.replace("""struct PuCfg;

impl PuCfg {
    pub static struct PuCfg *get(void)
    {
        static struct PuCfg c;
        return &c;
    }
}

""", "").replace("pub struct PuCfg {\n    int   pe_inited;",
                 """impl PuCfg {
    pub static struct PuCfg *get(void)
    {
        static struct PuCfg c;
        return &c;
    }
}

pub struct PuCfg {
    int   pe_inited;"""),
           1, "comes after `ct_cname_reset`")
    expect("the append is unbounded",
           POSITIVE.replace("if (1 && PuCfg::get()->cname_rows < CT_CNAME_MAX) {",
                            "if (1) {"),
           1, "does not bound the cursor by `CT_CNAME_MAX`")
    expect("the scan does not re-point the cursor",
           POSITIVE.replace("    PuCfg::get()->cname_rows = 0;\n    if (1",
                            "    if (1"),
           1, "does not re-point the cursor at row 0")
    expect("the scan stopped parking the blanked copy",
           POSITIVE.replace("    PuCfg::get()->cname_src = buf;\n", ""),
           1, "does not park the blanked source copy")
    expect("cname_count stopped answering the cursor",
           POSITIVE.replace("return PuCfg::get()->cname_rows;", "return 0;"),
           1, "does not read `PuCfg::get()->cname_rows`")
    expect("init stopped reading the record",
           POSITIVE.replace("    if (PuCfg::get()->pe_inited) return;\n",
                            "")
                  .replace("    PuCfg::get()->pe_inited = 1;\n", ""),
           1, "does not read `PuCfg::get()->pe_inited`")
    expect("a (b) definition was migrated",
           POSITIVE.replace("static struct Lexer *g_pe_lex;\n", ""),
           1, "the (b) definition `g_pe_lex` disappeared")
    expect("cname_for no longer walks the cursor",
           POSITIVE.replace("for (i = 0; i < PuCfg::get()->cname_rows; i++)",
                            "for (i = 0; i < 8; i++)"),
           1, "does not read `PuCfg::get()->cname_rows`")
    shutil.rmtree(work, ignore_errors=True)
    if bad:
        return 1
    print("pucfg_state_check selftest: ok (20 cases: positive + 19 regressions)")
    return 0


def main(argv):
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=None)
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    if not a.check:
        ap.print_usage()
        return 2
    errors = check(a.root)
    if errors:
        print("pucfg_state: FAIL (%d violation(s) in %s)"
              % (len(errors), TARGET))
        for e in errors:
            print("  " + e)
        return 1
    print("pucfg_state: OK (the ParseUnit session state is on the PuCfg "
          "singleton from PuCfg::get(); no file-scope holding slot, the (b) "
          "pointers are untouched)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
