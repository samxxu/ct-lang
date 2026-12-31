#!/usr/bin/env python3
"""scratch_instance_check.py - SH-209 DG-09 second slice: Scratch is an instance.

`source/Sh.h.ct` used to hold `static Vec<char *> g_scratch` -- the run-scoped
path pool -- behind a zero-field `ScratchNs` whose statics read and wrote it.
A namespace that holds state it does not declare is invisible to
`check-naming.py`'s `ns_behavior=0`, and the global is what source-audit H3
pins.

The A' shape (D-116):

  * `pub struct Scratch` owns the pool as its field;
  * `impl Scratch` is ONE block whose entries are INSTANCE methods
    (`self->...`), including the private `die` / `keep` helpers -- a `static`
    method reached through `x->m()` is the ctc shape whose prototype loses the
    receiver (D-116);
  * `Scratch::get()` is the only static: it hands out the one process-lifetime
    instance, so no file-scope data global remains;
  * `ScratchNs` is gone and every call site reaches the pool through
    `Scratch::get()->...`.

Usage:
    python3 tools/scratch_instance_check.py --check [--root R]
    python3 tools/scratch_instance_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "source", "Sh.h.ct")

# The entries that must be instance methods on `Scratch`.
INSTANCE = ("die", "keep", "scratch_dup", "scratch_alloc", "scratch_free_all",
            "product_open", "comment_text", "c_string", "find_sub",
            "stable_path", "comment_string")


def strip_comments(text):
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, count=1, flags=re.S)
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def scratch_block(text):
    """The body of the single `impl Scratch {` block, or None."""
    m = re.search(r"(?m)^(?:impl|methods)\s+Scratch\s*\{", text)
    if not m:
        return None
    depth = 0
    for i in range(m.end() - 1, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[m.end():i]
    return None


def declared(text, name, flag=""):
    """Does a method header for `name` exist with the given prefix flag?"""
    pat = r"(?m)^\s*(?:pub\s+)?%s[A-Za-z_][\w \t*]*\b%s\s*\(" % (flag, re.escape(name))
    return re.search(pat, text) is not None


def check(root):
    path = os.path.join(root, TARGET) if root else os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        text = strip_comments(fh.read())
    errors = []

    # 1. The retired namespace.
    if re.search(r"\bScratchNs\b", text):
        errors.append("%s: the retired `ScratchNs` is still named" % TARGET)

    # 2. No file-scope data global: the only file-scope state is the handle
    #    `get()` hands out (a function-local static, not a global).
    if re.search(r"(?m)^static\s+Vec<char\s*\*>\s+\w+\s*;", text):
        errors.append("%s: the pool is still a file-scope global" % TARGET)

    # 3. One `impl Scratch` block, and only `get()` is static in it.
    blocks = re.findall(r"(?m)^(?:impl|methods)\s+Scratch\s*\{", text)
    if len(blocks) != 1:
        errors.append("%s: expected exactly one `impl Scratch {`, found %d"
                      % (TARGET, len(blocks)))
        return errors
    body = scratch_block(text)
    if body is None:
        errors.append("%s: the `impl Scratch {` body cannot be read" % TARGET)
        return errors

    # 4. The entries are instance methods (no `static`), over `self->`.
    for name in INSTANCE:
        if re.search(r"(?m)^\s*(?:pub\s+)?static\b[^\n]*\b%s\s*\(" % re.escape(name), body):
            errors.append("%s: `%s` is declared `static` (D-116: a static "
                          "method reached through `x->m()` loses its receiver)"
                          % (TARGET, name))
        elif not declared(body, name, "(?:pub\\s+)?"):
            errors.append("%s: `impl Scratch` has no instance method `%s`"
                          % (TARGET, name))

    # 5. `get()` is the accessor, and it stays static.
    if not re.search(r"(?m)^\s*pub\s+static\s+struct\s+Scratch\s*\*\s*get\s*\(\s*void\s*\)",
                     body):
        errors.append("%s: `Scratch::get()` is missing or is no longer a static "
                      "accessor" % TARGET)

    # 6. The pool is the instance field, reached through `self->g_scratch`.
    if not re.search(r"Vec<char\s*\*>\s+g_scratch\s*;", text):
        errors.append("%s: the pool is not the field `g_scratch`" % TARGET)
    if "self->g_scratch" not in body:
        errors.append("%s: the pool is not read/written through `self->g_scratch`"
                      % TARGET)
    return errors


POSITIVE = """\
namespace source;

pub struct Scratch {
    Vec<char *> g_scratch;
}

struct Scratch;
impl Scratch {
    pub static struct Scratch * get(void)
    {
        static struct Scratch pool;
        return &pool;
    }

    void die(const char *what)
    {
        exit(1);
    }

    void keep(char *p)
    {
        if (self->g_scratch.push(p) == 0) self->die("out of memory");
    }

    pub char *scratch_dup(const char *s)
    {
        self->keep(p);
        return p;
    }

    pub char *scratch_alloc(int size)
    {
        self->keep(p);
        return p;
    }

    pub void scratch_free_all(void)
    {
        int n = self->g_scratch.len();
        if (n > 0) self->g_scratch.release();
    }

    pub FILE *product_open(const char *path, const char *mode)
    {
        return 0;
    }

    pub void comment_text(const char *s, char *out, size_t cap)
    {
    }

    pub const char *c_string(const char *s)
    {
        return s;
    }

    const char *find_sub(const char *hay, const char *needle)
    {
        return 0;
    }

    pub const char *stable_path(const char *path)
    {
        return self->find_sub(path, "/lib/core/");
    }

    pub const char *comment_string(const char *s)
    {
        return self->c_string(s);
    }
}
"""


def selftest():
    cases = [
        ("instance pool (A' shape)", POSITIVE, True),
        ("namespace survives", POSITIVE.replace(
            "namespace source;", "namespace source;\n\npub struct ScratchNs {\n}\n"), False),
        ("pool back on the file scope", POSITIVE.replace(
            "pub struct Scratch {", "static Vec<char *> g_scratch;\n\npub struct Scratch {"), False),
        ("private helper still static", POSITIVE.replace(
            "    void keep(char *p)", "    static void keep(char *p)"), False),
        ("entry still static", POSITIVE.replace(
            "    pub char *scratch_alloc(int size)", "    pub static char *scratch_alloc(int size)"),
         False),
        ("two impl blocks", POSITIVE.replace(
            "    pub void scratch_free_all(void)", "}\n\nimpl Scratch {\n    pub void scratch_free_all(void)"),
         False),
        ("get() missing", POSITIVE.replace(
            "    pub static struct Scratch * get(void)\n    {\n        static struct Scratch pool;\n        return &pool;\n    }\n", ""),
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
            print("scratch_instance: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("scratch_instance: selftest ok (A' instance pool; namespace, global, "
          "static helper, static entry, split blocks, missing get())")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default="")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors = check(args.root)
    if errors:
        for e in errors:
            print("scratch_instance: FAIL: " + e, file=sys.stderr)
        return 1
    print("scratch_instance: OK (Scratch owns the pool as an instance field; "
          "one impl block, instance methods, get() the only static)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
