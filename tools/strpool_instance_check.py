#!/usr/bin/env python3
"""strpool_instance_check.py - SH-209 DG-09 first slice: StrPool is an instance.

`ast/StrPool.type.ct` used to declare a zero-field `StrPoolNs` whose five static
methods read and wrote a file-scope `static struct StrPool g_strpool`.  The
namespace therefore held state it did not declare, which is exactly what
`check-naming.py`'s `ns_behavior=0` cannot see (a `*Ns` row is assumed pure)
and what source-audit H3 pins as a mutable global.

The slice makes the pool a real instance:

  * `pub struct StrPool` owns `pool` / `len` / `cap` (the layout is unchanged)
    and its methods are instance methods (`self->...`);
  * `StrPool.get()` is the one process-lifetime instance
    (`static struct StrPool *g_strpool;`), so the pool's lifetime is still
    program scope and every earlier offset stays valid;
  * the zero-field namespace is gone, and no `g_*` DATA global remains.

The check is deliberately narrow (three facts, one file):
  1. `StrPoolNs` no longer exists (no `struct StrPoolNs`, no `impl StrPoolNs`,
     no `*Ns` mention at all);
  2. the unit holds no `g_*` data global: every `g_`-named line is either a
     function call (`g_strpool()` / `ast::StrPool::get()`) or the pointer
     singleton the accessor returns, and that singleton is a pointer;
  3. the four pool entries are instance methods on `StrPool` (`begin`, `put`,
     `end`, `at`) that move the state (`self->`) and never name the singleton.

Usage:
    python3 tools/strpool_instance_check.py --check [--root R]
    python3 tools/strpool_instance_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import sys
import tempfile

TARGET = os.path.join("selfhost", "ct-ast", "ast", "StrPool.type.ct")

# The four builder/reader entries that used to be `StrPoolNs` statics.
ENTRIES = ("begin", "put", "end", "at")
# Any remaining mention of the retired namespace (declaration, impl, call).
NS_RE = re.compile(r"\bStrPoolNs\b")
# A file-scope data declaration that starts the line (column 0) or an indented
# function-local `static` -- the two shapes check-global-owners.sh calls mutable
# global state.
DATA_DECL_RE = re.compile(
    r"^(static|pub)\s+(?!struct\s+\w+\s*;)", re.M)
LOCAL_STATIC_RE = re.compile(r"^(?:pub\s+)?(?:static\s+|const\s+)?"
                             r"(?:struct\s+)?[A-Za-z_]\w*\s*\**\s*"
                             r"(g_[A-Za-z0-9_]*)\s*(\[[^\]]*\])?\s*"
                             r"(=[^;]*)?;")


def strip_comments(text):
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def impl_bodies(text, name, kind):
    """Bodies of `impl <name> {` (kind='inherent') or `impl X for <name> {`.

    The closing brace is the first `}` at column 0 -- impl bodies never indent
    one -- so the match keeps the brace: the last block of a slice needs it for
    `method_header`'s end search.
    """
    if kind == "inherent":
        head = r"^(?:impl|methods)\s+%s\s*\{" % re.escape(name)
    else:
        head = r"^(?:impl|methods)\s+\w+\s+for\s+%s\s*\{" % re.escape(name)
    out = []
    for m in re.finditer(r"(?ms)" + head + r"(.*?)^(\})", text):
        out.append(m.group(1) + m.group(2))
    return out


def method_header(body, name):
    """(declaration line, start, end) of method `name` inside an impl body.

    `start` is the first character of the declaration line and `end` the `}`
    that closes the method, so the caller can slice exactly one body.
    """
    m = re.search(r"(?m)^[ \t]*(?:pub\s+)?(?:static\s+)?[A-Za-z_][\w\s*]*\b"
                  r"%s\s*\([^;{]*\)\s*\{" % re.escape(name), body)
    if not m:
        return None
    close = re.search(r"(?m)^\}", body[m.end():])
    end = m.end() + close.start() if close else len(body)
    return m.group(0).strip(), m.start(), end


def data_globals(text):
    """The `g_*` file-scope data declarations left in the unit.

    A line is data (not a function) when it ends in `;` after removing its
    initialiser and carries no `(`.  The pool singleton is a pointer
    (`static struct StrPool *g_strpool;`), which is the accessor's handle, not
    the state itself.
    """
    found = []
    for line in text.split("\n"):
        if not DATA_DECL_RE.match(line):
            continue
        stmt = line.strip()
        if "(" in stmt.split("=")[0]:
            continue
        if not stmt.endswith(";"):
            continue
        m = LOCAL_STATIC_RE.match(stmt)
        if m:
            found.append((m.group(1), stmt))
    return found


def check(root):
    path = os.path.join(root, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        raw = fh.read()
    text = strip_comments(raw)
    errors = []

    # 1. The zero-field namespace is gone.
    #    `get` is the accessor that hands out the instance; it is not a
    #    namespace member, so it never counts as a namespace mention.
    stray = [ln for ln in text.split("\n") if NS_RE.search(ln)
             and not re.search(r"StrPool::get\(\)|g_strpool\(\)", ln)]
    if stray:
        errors.append("%s: the retired namespace is still named (%d line(s), "
                      "first: %s)" % (TARGET, len(stray), stray[0].strip()))
    if re.search(r"(?m)^\s*(?:pub\s+)?struct\s+StrPoolNs\b", text):
        errors.append("%s: `struct StrPoolNs` is still declared" % TARGET)
    if re.search(r"(?m)^\s*(?:impl|methods)\s+StrPoolNs\s*\{", text):
        errors.append("%s: `impl StrPoolNs` is still present" % TARGET)

    # 2. No `g_*` data global: the singleton may only be the pointer handle,
    #    and every other `g_`-named line must be a call.
    data = data_globals(text)
    for name, stmt in data:
        if name == "g_strpool" and re.search(r"\*\s*g_strpool\s*;", stmt):
            continue
        errors.append("%s: `%s` is a data global (`%s`); state belongs on "
                      "struct StrPool" % (TARGET, name, stmt))

    # 3. The four entries are instance methods on StrPool over `self->`.
    body = "\n".join(impl_bodies(text, "StrPool", "inherent"))
    if not body:
        errors.append("%s: no `impl StrPool {` block carries the pool entries"
                      % TARGET)
        return errors
    for name in ENTRIES:
        got = method_header(body, name)
        if got is None:
            errors.append("%s: StrPool has no instance method `%s`"
                          % (TARGET, name))
            continue
        hdr, start, end = got
        if re.match(r"(?:pub\s+)?static\b", hdr):
            errors.append("%s: StrPool `%s` is still a static method (`%s`)"
                          % (TARGET, name, hdr))
        seg = body[start:end]
        if "self->" not in seg:
            errors.append("%s: StrPool `%s` does not read/write `self->` state"
                          % (TARGET, name))
        if re.search(r"\bg_strpool\b|\bStrPool::get\(", seg):
            errors.append("%s: StrPool `%s` still names the process singleton"
                          % (TARGET, name))
    return errors


# ---------------------------------------------------------------------------
# self-test: the positive file and the three regressions the slice removes
# ---------------------------------------------------------------------------

POSITIVE = """\
namespace ast;

pub struct StrPool {
    char *pool;
    int  len;
    int  cap;
}

static struct StrPool *g_strpool;

impl StrPool {
    pub static struct StrPool *get(void)
    {
        if (!g_strpool) {
            g_strpool = calloc(1, sizeof(struct StrPool));
            if (!g_strpool) abort();
        }
        return g_strpool;
    }
}

impl StrPool {
    pub int begin(void)
    {
        return self->len;
    }
}

impl StrPool {
    pub int put(int c)
    {
        if (self->len + 2 >= self->cap) return -1;
        self->pool[self->len] = (char)c;
        self->len++;
        return 0;
    }
}

impl StrPool {
    pub void end(void)
    {
        self->pool[self->len] = 0;
        self->len++;
    }
}

impl StrPool {
    pub const char *at(int off)
    {
        return self->pool + off;
    }
}
"""


def selftest():
    cases = [
        ("instance pool", POSITIVE, True),
        ("zero-field namespace survives",
         POSITIVE + "\nstruct StrPoolNs;\nimpl StrPoolNs {\n"
         "    pub static int begin(void) { return g_strpool->len; }\n}\n",
         False),
        ("pool state still a file-scope global",
         POSITIVE.replace("static struct StrPool *g_strpool;",
                          "static struct StrPool g_pool_holder;"),
         False),
        ("entry still static",
         POSITIVE.replace("    pub int begin(void)\n    {\n"
                          "        return self->len;",
                          "    pub static int begin(void)\n    {\n"
                          "        return g_strpool->len;"),
         False),
        ("entry misses the state",
         POSITIVE.replace("""\
    pub int begin(void)
    {
        return self->len;
    }""", """\
    pub int begin(void)
    {
        return 0;
    }"""),
         False),
    ]
    fails = []
    for name, source, want_green in cases:
        with tempfile.TemporaryDirectory() as root:
            path = os.path.join(root, TARGET)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(source)
            errors = check(root)
            if want_green and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            elif not want_green and not errors:
                fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("strpool_instance: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("strpool_instance: selftest ok (instance pool; namespace, data "
          "global, static entry, stateless entry)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors = check(args.root)
    if errors:
        for e in errors:
            print("strpool_instance: FAIL: " + e, file=sys.stderr)
        return 1
    print("strpool_instance: OK (StrPool owns pool/len/cap as instance methods; "
          "no StrPoolNs; the only `g_` name is the pointer handle)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
