#!/usr/bin/env python3
"""intern_state_check.py - SH-209 DG-09 (a)-slice: Intern pool state.

`source/Intern.h.ct` kept the five D-117 (a) value definitions of the unit:

    static int g_ct_dir_ncname;   /* L63, the #c-name table cursor */
    static char **g_iset;         /* L100, the open-addressing slot table */
    static int *g_ilen;           /* L101, per-slot byte count */
    static int g_icap;            /* L102, table capacity */
    static int g_icount;          /* L103, live rows */

The sixth file-scope definition `static struct CtDirCName
g_ct_dir_cnames[CT_DIR_CNAME_MAX];` is D-117 (b) (a `struct X` value
definition): this slice does NOT move it and the (b) register/baseline must not
grow.

The slice parks the five pieces of state on the existing `Intern` record and
takes the holding slot from the function-local `static` inside
`Intern::get()` -- the singleton-instance shape required by D-117 "形态优先"
(battle `sh209-dg09-ab`, verdict B): no file-scope value, no file-scope
handle, so `--class b` adds no row and the (b) register is unchanged.  A
`get()`-local `static` is function scope and counts as neither (a) nor (b)
(D-117 L48).

`InternNs` keeps its static method names/signatures and the 773 call sites
keep the `InternNs::intern/intern_len/join/hash/reset` surface; each body
reaches the state through `Intern::get()` or a typed
`struct Intern *in = Intern::get();` local.  The three free `ct_dir_cname_*`
entries stay free functions and also reach the cursor through `get()`.

No new type, no new `char *` declaration, no `goto`, no `static` method called
through an instance handle (D-116: the accesses are static-path
`Intern::get()->field` / `InternNs::put(...)`), no `--emit-c` product-set
change.

The check is deliberately narrow (one file, six facts):
  1. the five retired names survive only in comments; no code line keeps them;
  2. the only file-scope data definition is the (b) `g_ct_dir_cnames` table;
  3. `struct Intern` holds exactly `int unused`, `int ct_dir_ncname`,
     `char **iset`, `int *ilen`, `int icap`, `int icount`, and the file
     declares no other type;
  4. `impl Intern` holds the single `pub static struct Intern *get(void)`
     whose body is `static struct Intern c;` + `return &c;`, defined after the
     record body and before the first reader (`ct_dir_cname_reset`);
  5. the cursor and pool accesses are `Intern::get()->...` (or through the one
     typed `in` local bound from `get()`); the write paths stay intact;
  6. the `InternNs` static surface (`hash`/`grow`/`put`/`intern`/`intern_len`/
     `join`/`reset`) and the three free `ct_dir_cname_*` entries survive; no
     member is reached through an instance handle.

Usage:
    python3 tools/intern_state_check.py --check [--root R]
    python3 tools/intern_state_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "source", "Intern.h.ct")

RETIRED = ("g_ct_dir_ncname", "g_iset", "g_ilen", "g_icap", "g_icount")
GET = "Intern::get()"
TYPES = {"Intern", "InternNs", "CtDirCName"}
FIELDS = ["int unused;", "int ct_dir_ncname;", "char **iset;",
          "int *ilen;", "int icap;", "int icount;"]
B_TABLE = "static struct CtDirCName g_ct_dir_cnames[CT_DIR_CNAME_MAX];"
PUBLIC_API = {
    "intern": "pub static const char *intern(const char *s)",
    "intern_len": "pub static const char *intern_len(const char *s, int len)",
    "join": "pub static const char *join(const char *a, const char *b)",
    "reset": "pub static void reset(void)",
}
C_FREE = ("ct_dir_cname_reset", "ct_dir_cname_add", "ct_dir_cname_for")
POOL_FUNCS = {
    "grow": ("iset", "ilen", "icap"),
    "put": ("iset", "ilen", "icap", "icount"),
    "reset": ("iset", "ilen", "icap", "icount"),
}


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
        decl = re.sub(r"\[[^\]]*\]", " ", decl)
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
    """[(start, head, body)] for every `impl ... { }` block."""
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
                    out.append((m.start(), m.group(1).strip(),
                                text[open_at:i + 1]))
                    break
    return out


def method_def(body, name):
    """(signature match, body text) for the method definition of `name`."""
    m = re.search(r"(?m)^([ \t]*(?:pub[ \t]+)?(?:static[ \t]+)?[\w \t\*,<>]*\b%s\s*"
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


def type_bodies(text):
    """Every type body declared at column 0 (`struct`/`typedef struct`/union)."""
    names = set()
    for m in re.finditer(r"(?m)^(?:pub\s+)?(?:typedef\s+)?(?:struct|union)\s+"
                         r"([A-Za-z_][A-Za-z0-9_]*)\s*\{", text):
        names.add(m.group(1))
    return names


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
                errors.append("%s:%d: the retired (a) global `%s` is still used "
                              "in code" % (TARGET, i, name))

    # 2. The only file-scope data definition is the (b) #c-name row table.
    globals_ = data_globals(code)
    names = [n for n, _ in globals_]
    for n, stmt in globals_:
        if n != "g_ct_dir_cnames":
            errors.append("%s: `%s` is a file-scope data definition; the intern "
                          "state lives on `%s`'s function-local static"
                          % (TARGET, stmt, GET))
    if names.count("g_ct_dir_cnames") != 1:
        errors.append("%s: the (b) table `g_ct_dir_cnames` must stay the one "
                      "file-scope table definition (found %d)"
                      % (TARGET, names.count("g_ct_dir_cnames")))
    elif B_TABLE not in [stmt for _, stmt in globals_]:
        errors.append("%s: `g_ct_dir_cnames` is not the untouched (b) table "
                      "`%s`" % (TARGET, B_TABLE))

    # 3. The record's fields and the file's type set.
    fields = struct_fields(code, "Intern")
    if fields is None:
        errors.append("%s: `struct Intern` has no body" % TARGET)
        return errors
    if fields != FIELDS:
        errors.append("%s: `struct Intern` fields are %s, not the six expected "
                      "%s" % (TARGET, "; ".join(fields), "; ".join(FIELDS)))
    declared = type_bodies(code)
    for extra in sorted(declared - TYPES):
        errors.append("%s: new type `%s` was introduced; this slice adds no "
                      "type" % (TARGET, extra))
    for gone in sorted(TYPES - declared):
        errors.append("%s: the type `%s` disappeared" % (TARGET, gone))

    # 4. The singleton: one get(), function-local, after the record and before
    #    the first reader.
    blocks = [(start, body) for (start, head, body) in impl_blocks(code)
              if head == "Intern"]
    if not blocks:
        errors.append("%s: `impl Intern` is gone" % TARGET)
    elif len(blocks) > 1:
        errors.append("%s: `impl Intern` appears %d times" % (TARGET,
                                                              len(blocks)))
    else:
        get_start, get_body = blocks[0]
        m, body = method_def(get_body, "get")
        if body is None:
            errors.append("%s: `Intern::get()` is gone" % TARGET)
        else:
            sig = " ".join(m.group(1).split())
            if sig != "pub static struct Intern *get(void)":
                errors.append("%s: `Intern::get()` is `%s`, not "
                              "`pub static struct Intern *get(void)`"
                              % (TARGET, sig))
            local = re.search(r"\bstatic\s+struct\s+Intern\s+c\s*;", body)
            ret = re.search(r"\breturn\s+&\s*c\s*;", body)
            if local is None or ret is None:
                errors.append("%s: `Intern::get()` does not hold the instance in "
                              "a function-local `static struct Intern c;` and "
                              "return `&c`" % TARGET)
            other = [ln for ln in body.split("\n")
                     if re.search(r"\bstatic\b", ln)
                     and not re.search(r"\bstatic\s+struct\s+Intern\s+c\s*;",
                                       ln)]
            if other:
                errors.append("%s: `impl Intern` carries another `static`: %s"
                              % (TARGET, other[0].strip()))
        rec = re.search(r"(?m)^(?:pub\s+)?struct\s+Intern\s*\{", code)
        reader = re.search(r"(?m)^pub\s+void\s+ct_dir_cname_reset\s*\(\s*void\s*\)",
                           code)
        if rec is not None and rec.start() > get_start:
            errors.append("%s: `impl Intern` precedes the record body" % TARGET)
        if reader is None:
            errors.append("%s: `ct_dir_cname_reset` is gone" % TARGET)
        elif get_start > reader.start():
            errors.append("%s: `impl Intern` comes after `ct_dir_cname_reset`; "
                          "get() must be reachable before its readers" % TARGET)

    # 5. Cursor and pool accesses.
    reset_m, reset_body = method_def(code, "ct_dir_cname_reset")
    if reset_body is None:
        errors.append("%s: `ct_dir_cname_reset` body is gone" % TARGET)
    elif not re.search(r"Intern::get\(\)->ct_dir_ncname\s*=\s*0\s*;",
                       reset_body):
        errors.append("%s: `ct_dir_cname_reset` no longer writes "
                      "`Intern::get()->ct_dir_ncname = 0;`" % TARGET)

    for fn in ("ct_dir_cname_add", "ct_dir_cname_for"):
        _, body = method_def(code, fn)
        if body is None:
            errors.append("%s: `%s` is gone" % (TARGET, fn))
            continue
        binds = re.findall(r"struct\s+Intern\s*\*\s*([A-Za-z_][A-Za-z0-9_]*)"
                           r"\s*=\s*Intern::get\(\)\s*;", body)
        if len(binds) != 1:
            errors.append("%s: `%s` does not bind `struct Intern *local = "
                          "Intern::get();` exactly once" % (TARGET, fn))
            continue
        var = re.escape(binds[0])
        if len(re.findall(r"%s->ct_dir_ncname\b" % var, body)) < 1:
            errors.append("%s: `%s` does not keep its cursor reads on `%s->"
                          "ct_dir_ncname`" % (TARGET, fn, binds[0]))
        if "g_ct_dir_cnames" not in body:
            errors.append("%s: `%s` lost the (b) `g_ct_dir_cnames` row table"
                          % (TARGET, fn))
        if fn == "ct_dir_cname_add" and not re.search(
                r"%s->ct_dir_ncname\s*\+\+\s*;" % var, body):
            errors.append("%s: `ct_dir_cname_add` no longer advances "
                          "`->ct_dir_ncname`" % TARGET)

    ns_blocks = [body for (_, head, body) in impl_blocks(code)
                 if head == "InternNs"]
    if not ns_blocks:
        errors.append("%s: `impl InternNs` is gone" % TARGET)
    ns_code = "\n".join(ns_blocks)
    for fn, fields_used in POOL_FUNCS.items():
        _, body = method_def(ns_code, fn)
        if body is None:
            errors.append("%s: `InternNs::%s` is gone" % (TARGET, fn))
            continue
        binds = re.findall(r"struct\s+Intern\s*\*\s*([A-Za-z_][A-Za-z0-9_]*)"
                           r"\s*=\s*Intern::get\(\)\s*;", body)
        if len(binds) != 1:
            errors.append("%s: `InternNs::%s` does not bind `struct Intern "
                          "*local = Intern::get();` exactly once"
                          % (TARGET, fn))
            continue
        var = re.escape(binds[0])
        for field in fields_used:
            if not re.search(r"%s->%s\b" % (var, field), body):
                errors.append("%s: `InternNs::%s` does not read/write `%s->%s`"
                              % (TARGET, fn, binds[0], field))
        for ptr in ("iset", "ilen"):
            if fn in ("grow", "put") and not re.search(
                    r"%s->%s\[" % (var, ptr), body):
                errors.append("%s: `InternNs::%s` does not index `%s->%s[...]`"
                              % (TARGET, fn, binds[0], ptr))
    if ns_blocks:
        m, grow = method_def(ns_code, "grow")
        if grow is not None:
            for want in (r"->iset\s*=\s*nset\s*;", r"->ilen\s*=\s*nlen\s*;",
                         r"->icap\s*=\s*ncap\s*;"):
                if not re.search(want, grow):
                    errors.append("%s: `InternNs::grow` lost the assignment `%s`"
                                  % (TARGET, want))
        m, put = method_def(ns_code, "put")
        if put is not None:
            for want in (r"->iset\[[^\]]*\]\s*=\s*buf\s*;",
                         r"->ilen\[[^\]]*\]\s*=\s*len\s*;",
                         r"->icount\s*\+\+\s*;"):
                if not re.search(want, put):
                    errors.append("%s: `InternNs::put` lost the write `%s`"
                                  % (TARGET, want))
        m, reset = method_def(ns_code, "reset")
        if reset is not None:
            for want in (r"->iset\s*=\s*\(char \*\*\)0\s*;",
                         r"->ilen\s*=\s*\(int \*\)0\s*;",
                         r"->icap\s*=\s*0\s*;", r"->icount\s*=\s*0\s*;"):
                if not re.search(want, reset):
                    errors.append("%s: `InternNs::reset` lost the write `%s`"
                                  % (TARGET, want))

    # 6. The public static surface and the free entries survive.
    for fn, sig in PUBLIC_API.items():
        m, body = method_def(ns_code, fn)
        if body is None:
            errors.append("%s: the public `InternNs::%s` is gone"
                          % (TARGET, fn))
            continue
        got = " ".join(m.group(1).split())
        if got != sig:
            errors.append("%s: `InternNs::%s` signature is `%s`, not `%s`"
                          % (TARGET, fn, got, sig))
    for fn in C_FREE:
        _, body = method_def(code, fn)
        if body is None:
            errors.append("%s: the free entry `%s` is gone" % (TARGET, fn))

    # D-116: no static member reached through an instance handle.
    for m in re.finditer(r"(?:->|\.)\s*(hash|grow|put|intern|intern_len|join|"
                         r"reset)\s*\(", code):
        errors.append("%s: `%s` is reached through an instance handle; the "
                      "pool helpers are static-path members"
                      % (TARGET, m.group(1)))

    return errors


POSITIVE = """\
namespace source;

pub struct Intern {
    int unused;
    int ct_dir_ncname;
    char **iset;
    int *ilen;
    int icap;
    int icount;
}

pub struct InternNs {
}

impl Intern {
    pub static struct Intern *get(void)
    {
        static struct Intern c;
        return &c;
    }
}

pub const char *ct_internf(const char *fmt, ...);

#define CT_DIR_CNAME_MAX 512
struct CtDirCName {
    const char *type;
    const char *cname;
};
static struct CtDirCName g_ct_dir_cnames[CT_DIR_CNAME_MAX];

pub void ct_dir_cname_reset(void)
{
    Intern::get()->ct_dir_ncname = 0;
}

pub int ct_dir_cname_add(const char *type, const char *cname)
{
    int i;
    struct Intern *in = Intern::get();
    if (!type || !cname || in->ct_dir_ncname >= CT_DIR_CNAME_MAX) return -1;
    for (i = 0; i < in->ct_dir_ncname; i++) {
        if (strcmp(g_ct_dir_cnames[i].type, type) != 0) continue;
        if (strcmp(g_ct_dir_cnames[i].cname, cname) == 0) return 0;
        return -2;
    }
    g_ct_dir_cnames[in->ct_dir_ncname].type = type;
    g_ct_dir_cnames[in->ct_dir_ncname].cname = cname;
    in->ct_dir_ncname++;
    return 0;
}

pub const char *ct_dir_cname_for(const char *type)
{
    int i;
    struct Intern *in = Intern::get();
    if (!type) return (const char *)0;
    for (i = 0; i < in->ct_dir_ncname; i++)
        if (strcmp(g_ct_dir_cnames[i].type, type) == 0)
            return g_ct_dir_cnames[i].cname;
    return (const char *)0;
}

impl InternNs {
    static unsigned long hash(const char *s, int len)
    {
        unsigned long h = 2166136261UL;
        int i;
        for (i = 0; i < len; i++) {
            h = (h ^ (unsigned long)(unsigned char)s[i]) & 0xffffffffUL;
            h = (h * 16777619UL) & 0xffffffffUL;
        }
        return h;
    }
}

impl InternNs {
    static Result<int, int> grow(void)
{
    int ncap, i;
    char **nset = 0;
    int *nlen = 0;
    struct Intern *in = Intern::get();
    ncap = in->icap > 0 ? in->icap * 2 : 64;
    nset = (char **)calloc((size_t)ncap, sizeof(*nset));
    nlen = (int *)calloc((size_t)ncap, sizeof(*nlen));
    if (!nset || !nlen) return err: (Result<int, int>){ 0, 0, -1 };
    for (i = 0; i < in->icap; i++) {
        unsigned long h;
        int idx;
        if (!in->iset[i]) continue;
        h = InternNs::hash(in->iset[i], in->ilen[i]);
        idx = (int)(h & (unsigned long)(ncap - 1));
        while (nset[idx]) idx = (idx + 1) & (ncap - 1);
        nset[idx] = in->iset[i];
        nlen[idx] = in->ilen[i];
    }
    free(in->iset);
    free(in->ilen);
    in->iset = nset;
    in->ilen = nlen;
    in->icap = ncap;
    return (Result<int, int>){ 1, ncap, 0 };
}

    static Result<char *, int> put(const char *s, int len)
{
    unsigned long h;
    int idx, cap;
    char *buf;
    struct Intern *in = Intern::get();
    if (!s || len < 0 || len > TEXT_LIMIT) return err: (Result<char *, int>){ 0, 0, -1 };
    h = InternNs::hash(s, len);
    if (in->icap > 0) {
        idx = (int)(h & (unsigned long)(in->icap - 1));
        while (in->iset[idx]) {
            if (in->ilen[idx] == len && memcmp(in->iset[idx], s, (size_t)len) == 0) {
                buf = in->iset[idx];
                return (Result<char *, int>){ 1, buf, 0 };
            }
            idx = (idx + 1) & (in->icap - 1);
        }
    }
    if (in->icap == 0 || (in->icount + 1) * 10 > in->icap * 7) {
        cap = 0;
    } else {
        cap = in->icap;
    }
    idx = (int)(h & (unsigned long)(cap - 1));
    while (in->iset[idx]) idx = (idx + 1) & (cap - 1);
    buf = (char *)malloc((size_t)len + 1);
    if (!buf) return err: (Result<char *, int>){ 0, 0, -1 };
    in->iset[idx] = buf;
    in->ilen[idx] = len;
    in->icount++;
    return (Result<char *, int>){ 1, buf, 0 };
}
}

impl InternNs {
    pub static const char *intern(const char *s)
    {
        Result<char *, int> r;
        r = InternNs::put(s, (int)strlen(s));
        return r.value;
    }

    pub static const char *intern_len(const char *s, int len)
    {
        Result<char *, int> r;
        r = InternNs::put(s, len);
        return r.value;
    }

    pub static const char *join(const char *a, const char *b)
    {
        return InternNs::intern_len(a, (int)strlen(a));
    }
}

const char *ct_internf(const char *fmt, ...)
{
    const char *v;
    v = InternNs::intern_len(fmt, 0);
    return v;
}

impl InternNs {
    pub static void reset(void)
    {
        int i;
        struct Intern *in = Intern::get();
        if (in->iset) {
            for (i = 0; i < in->icap; i++) free(in->iset[i]);
        }
        free(in->iset);
        free(in->ilen);
        in->iset = (char **)0;
        in->ilen = (int *)0;
        in->icap = 0;
        in->icount = 0;
    }
}
"""


def selftest():
    work = tempfile.mkdtemp(prefix="internstate.")
    target = os.path.join(work, TARGET)
    os.makedirs(os.path.dirname(target))
    bad = 0

    def expect(name, src, want_rc, needle=None):
        nonlocal bad
        with open(target, "w", encoding="utf-8") as fh:
            fh.write(src)
        errs = check(work)
        rc = 1 if errs else 0
        if rc != want_rc:
            print("intern_state_check selftest: FAIL: %s (rc=%d, want %d "
                  "with %r)" % (name, rc, want_rc, needle))
            for e in errs[:3]:
                print("    " + e)
            bad = 1
            return
        if want_rc and needle and not any(needle in e for e in errs):
            print("intern_state_check selftest: FAIL: %s (no violation "
                  "carries %r)" % (name, needle))
            for e in errs[:3]:
                print("    " + e)
            bad = 1

    expect("positive file", POSITIVE, 0)
    expect("a retired pool global is back",
           POSITIVE.replace("impl Intern {\n",
                            "static char **g_iset;\nimpl Intern {\n", 1),
           1, "retired (a) global `g_iset`")
    expect("a retired cursor global is back",
           POSITIVE.replace("impl Intern {\n",
                            "static int g_ct_dir_ncname;\nimpl Intern {\n", 1),
           1, "retired (a) global `g_ct_dir_ncname`")
    expect("a file-scope holder is back",
           POSITIVE.replace("impl Intern {\n",
                            "static struct Intern g_intern;\nimpl Intern {\n", 1),
           1, "file-scope data definition")
    expect("the (b) table is moved off file scope",
           POSITIVE.replace(
               "static struct CtDirCName g_ct_dir_cnames[CT_DIR_CNAME_MAX];\n",
               "", 1),
           1, "must stay the one file-scope table definition")
    expect("the (b) table is changed in place",
           POSITIVE.replace(
               "static struct CtDirCName g_ct_dir_cnames[CT_DIR_CNAME_MAX];",
               "static struct CtDirCName g_ct_dir_cnames[128];", 1),
           1, "untouched (b) table")
    expect("a field was removed",
           POSITIVE.replace("    int icount;\n", "", 1),
           1, "not the six expected")
    expect("a field was renamed",
           POSITIVE.replace("    int icount;\n", "    int n;\n", 1),
           1, "not the six expected")
    expect("a field holds the raw table instead",
           POSITIVE.replace("    char **iset;\n",
                            "    char **iset;\n    struct CtDirCName *cnames;\n",
                            1),
           1, "not the six expected")
    expect("a new type was introduced",
           POSITIVE.replace("pub struct InternNs {",
                            "pub struct Extra { int x; }\n\npub struct InternNs {",
                            1),
           1, "new type `Extra`")
    expect("the singleton is not function-local",
           POSITIVE.replace("        static struct Intern c;\n", ""),
           1, "does not hold the instance in a function-local")
    expect("the singleton is a file-scope handle",
           POSITIVE.replace("        return &c;", "        return &g_intern;"),
           1, "does not hold the instance in a function-local")
    expect("get() lost its static",
           POSITIVE.replace("pub static struct Intern *get(void)",
                            "pub struct Intern *get(void)"),
           1, "is `pub struct Intern *get(void)`")
    expect("get() is gone",
           POSITIVE.replace("""impl Intern {
    pub static struct Intern *get(void)
    {
        static struct Intern c;
        return &c;
    }
}
""", "", 1),
           1, "`impl Intern` is gone")
    expect("the impl came after its readers",
           POSITIVE.replace("""impl Intern {
    pub static struct Intern *get(void)
    {
        static struct Intern c;
        return &c;
    }
}

""", "") + """impl Intern {
    pub static struct Intern *get(void)
    {
        static struct Intern c;
        return &c;
    }
}
""",
           1, "comes after `ct_dir_cname_reset`")
    expect("the reset entry bypasses get()",
           POSITIVE.replace("    Intern::get()->ct_dir_ncname = 0;",
                            "    g_ct_dir_ncname = 0;"),
           1, "retired (a) global `g_ct_dir_ncname`")
    expect("an add access uses the retired cursor",
           POSITIVE.replace("    in->ct_dir_ncname++;\n",
                            "    g_ct_dir_ncname++;\n", 1),
           1, "retired (a) global `g_ct_dir_ncname`")
    expect("an add access bypasses get()",
           POSITIVE.replace("    struct Intern *in = Intern::get();\n",
                            "    struct Intern *in = &g_intern;\n", 1),
           1, "does not bind `struct Intern *local = Intern::get();`")
    expect("grow is not bound to get()",
           POSITIVE.replace("    int *nlen = 0;\n    struct Intern *in = Intern::get();\n",
                            "    int *nlen = 0;\n", 1),
           1, "does not bind `struct Intern *local = Intern::get();`")
    expect("grow loses its capacity assignment",
           POSITIVE.replace("    in->icap = ncap;\n", "", 1),
           1, "lost the assignment")
    expect("put loses its count bump",
           POSITIVE.replace("    in->icount++;\n", "", 1),
           1, "lost the write")
    expect("reset loses its capacity write",
           POSITIVE.replace("        in->icap = 0;\n", "", 1),
           1, "lost the write")
    expect("a public static is renamed",
           POSITIVE.replace("pub static const char *intern(const char *s)",
                            "pub static const char *intern2(const char *s)"),
           1, "the public `InternNs::intern` is gone")
    expect("a public static changed signature",
           POSITIVE.replace("pub static const char *intern_len(const char *s, int len)",
                            "pub static const char *intern_len(char *s, int len)"),
           1, "signature is")
    expect("a static helper is reached through an instance handle",
           POSITIVE.replace("    Intern::get()->ct_dir_ncname = 0;",
                            "    in->reset();\n    Intern::get()->ct_dir_ncname = 0;"),
           1, "instance handle")
    expect("the free entry is gone",
           POSITIVE.replace("pub const char *ct_dir_cname_for(const char *type)",
                            "pub const char *ct_dir_cname_lookup(const char *type)"),
           1, "free entry `ct_dir_cname_for` is gone")
    shutil.rmtree(work, ignore_errors=True)
    if bad:
        return 1
    print("intern_state_check selftest: ok (24 cases: positive + 23 regressions)")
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
        print("intern_state: FAIL (%d violation(s) in %s)"
              % (len(errors), TARGET))
        for e in errors:
            print("  " + e)
        return 1
    print("intern_state: OK (the intern pool state is on the Intern singleton "
          "from Intern::get(); only the (b) #c-name table stays file-scope)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
