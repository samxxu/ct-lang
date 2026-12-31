#!/usr/bin/env python3
"""mem2writes_state_check.py - SH-209 DG-09 (a)-slice: Mem2Writes run tables.

`grammar/Mem2Writes.type.ct` kept the two D-117 (a) value definitions of its
run:

    static Vec<struct ct_mem2_arg>  mem2_args;    /* L71 */
    static Vec<struct ct_mem2_call> mem2_calls;   /* L72 */

The mem2 write-summary pass appends one `ct_mem2_arg` per forwarded argument
and one `ct_mem2_call` per resolved call from `mem2_add_arg` / `mem2_add_call`,
then walks both tables in `mem2_finish_unit`.  All eight accesses sit inside
`impl Mem2WritesNs`; there is no cross-impl split and no bare helper reaching
the tables.

The slice parks the two tables on the existing `Mem2Writes` record (it already
existed as the unit's marker type) and takes the holding slot from the
function-local `static` inside `Mem2Writes::get()` -- the singleton-instance
shape required by D-117 "形态优先" (battle `sh209-dg09-ab`, verdict B):
no file-scope value, no file-scope handle, so `--class b` adds no row and the
(b) register is unchanged.  A `get()`-local `static` is function scope and
counts as neither (a) nor (b) (D-117 L48).

No new type, no new `char *` declaration, no `goto`, no `static` method called
through an instance handle (D-116: every access is the static path
`Mem2Writes::get()->field`), no `--emit-c` contract change.

The check is deliberately narrow (one file, six facts):
  1. the two retired names survive only in comments; no code line keeps them;
  2. the unit has no file-scope data definition at all (no value, no handle,
     no table alias);
  3. `struct Mem2Writes` declares `Vec<struct ct_mem2_arg> *args;` and
     `Vec<struct ct_mem2_call> *calls;` next to its existing `int unused;`,
     and the file declares no other type;
  4. `impl Mem2Writes` holds the single `pub static struct Mem2Writes *get(void)`
     whose body is `static struct Mem2Writes c;` + `return &c;`, and it is
     defined after the record body and before `impl Mem2WritesNs` (the frozen
     seed reads the unit in source order);
  5. the four `args` accesses and four `calls` accesses are exactly
     `Mem2Writes::get()->args` / `Mem2Writes::get()->calls` (len x2, push x1,
     at x1 each), with the bounded append intact;
  6. no member is reached through an instance handle (`->mem2_*(` / `.mem2_*(`).

Usage:
    python3 tools/mem2writes_state_check.py --check [--root R]
    python3 tools/mem2writes_state_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "grammar", "Mem2Writes.type.ct")

RETIRED = ("mem2_args", "mem2_calls")
GET = "Mem2Writes::get()"
TYPES = {"Mem2Writes", "Mem2WritesNs", "ct_mem2_arg", "ct_mem2_call"}
FIELDS = [("Vec<struct ct_mem2_arg>", "args"),
          ("Vec<struct ct_mem2_call>", "calls")]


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
                errors.append("%s:%d: the retired global `%s` is still used in "
                              "code" % (TARGET, i, name))

    # 2. No file-scope data definition at all: the instance is a get()-local
    #    static, so nothing may appear here (neither value nor handle).
    for n, stmt in data_globals(code):
        errors.append("%s: `%s` is a file-scope data definition; the mem2 "
                      "tables live on `%s`'s function-local static (%s)"
                      % (TARGET, stmt, GET, n))

    # 3. The record's fields and the file's type set.
    fields = struct_fields(code, "Mem2Writes")
    if fields is None:
        errors.append("%s: `struct Mem2Writes` has no body" % TARGET)
        return errors
    for typ, name in FIELDS:
        pat = re.escape(typ) + r"\s*\*\s*" + re.escape(name) + r"\s*;"
        if not [f for f in fields if re.match(pat, f)]:
            errors.append("%s: `struct Mem2Writes` has no `%s *%s;` field (%s)"
                          % (TARGET, typ, name, "; ".join(fields)))
    if len(fields) != 3:
        errors.append("%s: `struct Mem2Writes` should hold exactly the three "
                      "fields (int unused + two Vec pointers); found %d: %s"
                      % (TARGET, len(fields), "; ".join(fields)))
    declared = type_bodies(code)
    for extra in sorted(declared - TYPES):
        errors.append("%s: new type `%s` was introduced; this slice adds no "
                      "type" % (TARGET, extra))
    for gone in sorted(TYPES - declared):
        errors.append("%s: the type `%s` disappeared" % (TARGET, gone))

    # 4. The singleton: one get(), function-local, after the record and before
    #    the namespace impl that reads it.
    blocks = [(start, head, body) for (start, head, _, body)
              in impl_blocks(code) if head == "Mem2Writes"]
    if not blocks:
        errors.append("%s: `impl Mem2Writes` is gone" % TARGET)
    else:
        get_start, _, get_body = blocks[0]
        m, body = method_def(get_body, "get")
        if body is None:
            errors.append("%s: `Mem2Writes::get()` is gone" % TARGET)
        else:
            sig = " ".join(m.group(1).split())
            if sig != "pub static struct Mem2Writes *get(void)":
                errors.append("%s: `Mem2Writes::get()` is `%s`, not "
                              "`pub static struct Mem2Writes *get(void)`"
                              % (TARGET, sig))
            local = re.search(r"\bstatic\s+struct\s+Mem2Writes\s+c\s*;", body)
            args = re.search(r"\bstatic\s+Vec<struct\s+ct_mem2_arg>\s+"
                             r"args_tbl\s*;", body)
            calls = re.search(r"\bstatic\s+Vec<struct\s+ct_mem2_call>\s+"
                              r"calls_tbl\s*;", body)
            wires = re.search(r"\bc\.args\s*=\s*&\s*args_tbl\s*;", body) \
                and re.search(r"\bc\.calls\s*=\s*&\s*calls_tbl\s*;", body)
            ret = re.search(r"\breturn\s+&\s*c\s*;", body)
            if local is None or ret is None:
                errors.append("%s: `Mem2Writes::get()` does not hold the "
                              "instance in a function-local `static struct "
                              "Mem2Writes c;` and return `&c`" % TARGET)
            if args is None or calls is None or not wires:
                errors.append("%s: `Mem2Writes::get()` does not hold the two "
                              "tables in function-local `static Vec<...> "
                              "args_tbl/calls_tbl` and point the record at "
                              "them" % TARGET)
            if local is not None:
                # the instance and both tables are the only `static`s in this
                # impl block (no second method, no file-scope write)
                allowed = (
                    r"\bstatic\s+struct\s+Mem2Writes\s+c\s*;",
                    r"\bstatic\s+Vec<struct\s+ct_mem2_arg>\s+args_tbl\s*;",
                    r"\bstatic\s+Vec<struct\s+ct_mem2_call>\s+calls_tbl\s*;",
                )
                other = [ln for ln in body.split("\n")
                         if re.search(r"\bstatic\b", ln)
                         and not any(re.search(a, ln) for a in allowed)]
                if other:
                    errors.append("%s: `impl Mem2Writes` carries another "
                                  "`static`: %s" % (TARGET, other[0].strip()))
        rec = re.search(r"(?m)^(?:pub\s+)?struct\s+Mem2Writes\s*\{", code)
        ns = re.search(r"(?m)^(?:impl|methods)\s+Mem2WritesNs\s*\{", code)
        if rec is not None and rec.start() > get_start:
            errors.append("%s: `impl Mem2Writes` precedes the record body"
                          % TARGET)
        if ns is None:
            errors.append("%s: `impl Mem2WritesNs` is gone" % TARGET)
        elif get_start > ns.start():
            errors.append("%s: `impl Mem2Writes` comes after `impl "
                          "Mem2WritesNs`; get() must be reachable before its "
                          "readers" % TARGET)

    # 5. The eight accesses: each accessing method binds the singleton to a
    #    typed local, then uses the two fields; the bounded appends stay.
    access = {
        "mem2_add_arg": [("args", "len", 1), ("args", "push(a)", 1)],
        "mem2_add_call": [("calls", "len", 1), ("calls", "push(c)", 1)],
        "mem2_finish_unit": [("args", "len", 1), ("args", "at(", 1),
                             ("calls", "len", 1), ("calls", "at(", 1)],
    }
    for fn, uses in access.items():
        _, body = method_def(code, fn)
        if body is None:
            errors.append("%s: `%s` is gone" % (TARGET, fn))
            continue
        binds = re.findall(r"struct\s+Mem2Writes\s*\*\s*([A-Za-z_][A-Za-z0-9_]*)"
                           r"\s*=\s*Mem2Writes::get\(\)\s*;", body)
        if len(binds) != 1:
            errors.append("%s: `%s` does not bind `struct Mem2Writes *local = "
                          "Mem2Writes::get();` exactly once" % (TARGET, fn))
            continue
        var = re.escape(binds[0])
        for field, op, want in uses:
            base = r"%s->%s" % (var, field)
            if op == "len":
                got = len(re.findall(r"%s->len\(\)" % base, body))
                if got != want:
                    errors.append("%s: `%s` should read `%s.len()` %d time(s), "
                                  "found %d" % (TARGET, fn, field, want, got))
            elif op == "push(a)":
                if not re.search(r"%s->push\(a\)\s*==\s*0" % base, body):
                    errors.append("%s: `%s` bounded append `args.push(a) == 0` "
                                  "is gone" % (TARGET, fn))
            elif op == "push(c)":
                if not re.search(r"%s->push\(c\)\s*==\s*0" % base, body):
                    errors.append("%s: `%s` bounded append `calls.push(c) == 0` "
                                  "is gone" % (TARGET, fn))
            else:  # at(
                got = len(re.findall(r"%s->at\(" % base, body))
                if got != want:
                    errors.append("%s: `%s` should walk `%s.at(...)` %d time(s), "
                                  "found %d" % (TARGET, fn, field, want, got))
    for field in ("args", "calls"):
        guard = (r"if\s*\([^\n]*->%s->len\(\)\s*>=\s*CAP_LIMIT\)" % field)
        got = len(re.findall(guard, code))
        if got != 1:
            errors.append("%s: expected one `%s.len() >= CAP_LIMIT` guard, "
                          "found %d" % (TARGET, field, got))

    # 6. D-116: no static member reached through an instance handle.
    for m in re.finditer(r"(?:->|\.)\s*(mem2_[A-Za-z0-9_]*)\s*\(", code):
        errors.append("%s: `%s` is reached through an instance handle; the "
                      "mem2 helpers are static-path members"
                      % (TARGET, m.group(1)))

    return errors


POSITIVE = """\
typedef struct ct_mem2_arg {
    int caller;
    int cparam;
    int callee;
    int argpos;
    int line;
} ct_mem2_arg;

typedef struct ct_mem2_call {
    int caller;
    int callee;
    int line;
} ct_mem2_call;

pub struct Mem2Writes {
    int unused;
    Vec<struct ct_mem2_arg> *args;
    Vec<struct ct_mem2_call> *calls;
}

impl Mem2Writes {
    pub static struct Mem2Writes *get(void)
    {
        static struct Mem2Writes c;
        static Vec<struct ct_mem2_arg> args_tbl;
        static Vec<struct ct_mem2_call> calls_tbl;
        c.args = &args_tbl;
        c.calls = &calls_tbl;
        return &c;
    }
}

pub struct Mem2WritesNs {
}

impl Mem2WritesNs {
    pub static int mem2_add_arg(int caller, int cparam, int callee, int argpos, int line)
    {
        struct ct_mem2_arg a;
        struct Mem2Writes *m2 = Mem2Writes::get();

        if (m2->args->len() >= CAP_LIMIT) return -1;
        a.caller = caller;
        a.cparam = cparam;
        a.callee = callee;
        a.argpos = argpos;
        a.line = line;
        if (m2->args->push(a) == 0) return -1;
        return 0;
    }

    pub static int mem2_add_call(int caller, int callee, int line)
    {
        struct ct_mem2_call c;
        struct Mem2Writes *m2 = Mem2Writes::get();

        if (m2->calls->len() >= CAP_LIMIT) return -1;
        c.caller = caller;
        c.callee = callee;
        c.line = line;
        if (m2->calls->push(c) == 0) return -1;
        return 0;
    }

    pub static int mem2_finish_unit(int e, int c)
    {
        struct Mem2Writes *m2 = Mem2Writes::get();
        (void)grammar::Mem2WritesNs::mem2_param_node(0, 0, 0);
        for (e = 0; e < m2->args->len(); e++) {
            struct ct_mem2_arg *ae = m2->args->at(e);
            (void)ae;
        }
        for (c = 0; c < m2->calls->len(); c++) {
            struct ct_mem2_call *cc = m2->calls->at(c);
            (void)cc;
        }
        return 0;
    }
}
"""


def selftest():
    work = tempfile.mkdtemp(prefix="mem2state.")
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
            print("mem2writes_state_check selftest: FAIL: %s (rc=%d, want %d "
                  "with %r)" % (name, rc, want_rc, needle))
            for e in errs[:3]:
                print("    " + e)
            bad = 1
            return
        if want_rc and needle and not any(needle in e for e in errs):
            print("mem2writes_state_check selftest: FAIL: %s (no violation "
                  "carries %r)" % (name, needle))
            for e in errs[:3]:
                print("    " + e)
            bad = 1

    expect("positive file", POSITIVE, 0, "mem2writes_state: OK")
    expect("a retired global is back",
           POSITIVE.replace("pub struct Mem2Writes {",
                            "static Vec<struct ct_mem2_arg> mem2_args;\n"
                            "pub struct Mem2Writes {", 1),
           1, "retired global `mem2_args`")
    expect("a file-scope holder is back",
           POSITIVE.replace("pub struct Mem2Writes {",
                            "static struct Mem2Writes g_m2;\n"
                            "pub struct Mem2Writes {", 1),
           1, "file-scope data definition")
    expect("a field was removed",
           POSITIVE.replace("    Vec<struct ct_mem2_arg> *args;\n", "", 1),
           1, "no `Vec<struct ct_mem2_arg> *args;` field")
    expect("a field was renamed",
           POSITIVE.replace("    int unused;\n", "    int unused;\n    int n;\n", 1),
           1, "exactly the three fields")
    expect("a new type was introduced",
           POSITIVE.replace("pub struct Mem2WritesNs {",
                            "pub struct Extra { int x; }\n\npub struct Mem2WritesNs {", 1),
           1, "new type `Extra`")
    expect("the singleton is not function-local",
           POSITIVE.replace("        static struct Mem2Writes c;\n", ""),
           1, "does not hold the instance in a function-local")
    expect("the singleton is a file-scope handle",
           POSITIVE.replace("        return &c;", "        return &g_m2;"),
           1, "does not hold the instance in a function-local")
    expect("a table is not function-local",
           POSITIVE.replace("        static Vec<struct ct_mem2_arg> args_tbl;\n", ""),
           1, "does not hold the two tables in function-local")
    expect("the record is not pointed at its tables",
           POSITIVE.replace("        c.args = &args_tbl;\n", ""),
           1, "does not hold the two tables in function-local")
    expect("get() lost its static",
           POSITIVE.replace("pub static struct Mem2Writes *get(void)",
                            "pub struct Mem2Writes *get(void)"),
           1, "is `pub struct Mem2Writes *get(void)`")
    expect("get() is gone",
           POSITIVE.replace("""impl Mem2Writes {
    pub static struct Mem2Writes *get(void)
    {
        static struct Mem2Writes c;
        static Vec<struct ct_mem2_arg> args_tbl;
        static Vec<struct ct_mem2_call> calls_tbl;
        c.args = &args_tbl;
        c.calls = &calls_tbl;
        return &c;
    }
}
""", "", 1),
           1, "`impl Mem2Writes` is gone")
    expect("the impl came after its readers",
           POSITIVE.replace("""impl Mem2Writes {
    pub static struct Mem2Writes *get(void)
    {
        static struct Mem2Writes c;
        static Vec<struct ct_mem2_arg> args_tbl;
        static Vec<struct ct_mem2_call> calls_tbl;
        c.args = &args_tbl;
        c.calls = &calls_tbl;
        return &c;
    }
}

""", "") + """impl Mem2Writes {
    pub static struct Mem2Writes *get(void)
    {
        static struct Mem2Writes c;
        static Vec<struct ct_mem2_arg> args_tbl;
        static Vec<struct ct_mem2_call> calls_tbl;
        c.args = &args_tbl;
        c.calls = &calls_tbl;
        return &c;
    }
}
""",
           1, "comes after `impl Mem2WritesNs`")
    expect("an access uses the retired name",
           POSITIVE.replace("m2->args->push(a)", "mem2_args.push(a)"),
           1, "retired global `mem2_args`")
    expect("an access bypasses get()",
           POSITIVE.replace("struct Mem2Writes *m2 = Mem2Writes::get();",
                            "struct Mem2Writes *m2 = &g_m2;", 1),
           1, "does not bind `struct Mem2Writes *local = Mem2Writes::get();`")
    expect("the CAP_LIMIT guard is gone",
           POSITIVE.replace("if (m2->args->len() >= CAP_LIMIT) return -1;",
                            "if (m2->args->len() > 0) return -1;"),
           1, "expected one `args.len() >= CAP_LIMIT` guard")
    expect("the push is unbounded",
           POSITIVE.replace("if (m2->args->push(a) == 0) return -1;",
                            "if (m2->args->push(a)) return -1;"),
           1, "bounded append `args.push(a) == 0` is gone")
    expect("a static helper is reached through an instance handle",
           POSITIVE.replace("(void)grammar::Mem2WritesNs::mem2_param_node(0, 0, 0);",
                            "(void)ar->mem2_param_node(0, 0, 0);"),
           1, "instance handle")
    shutil.rmtree(work, ignore_errors=True)
    if bad:
        return 1
    print("mem2writes_state_check selftest: ok (18 cases: positive + 17 regressions)")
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
        print("mem2writes_state: FAIL (%d violation(s) in %s)"
              % (len(errors), TARGET))
        for e in errors:
            print("  " + e)
        return 1
    print("mem2writes_state: OK (the mem2 run tables are on the Mem2Writes "
          "singleton from Mem2Writes::get(); no file-scope holder)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
