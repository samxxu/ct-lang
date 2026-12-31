#!/usr/bin/env python3
"""abiplan_instance_check.py - SH-209 DG-09 third slice: AbiPlan is an instance.

`program/AbiPlan.type.ct` held the `--lib` ABI plan rows in two file-scope
globals behind a zero-field `AbiPlanNs`:

    static struct AbiMethod *g_abi_rows;   /* calloc'd table */
    static int g_abi_n;                    /* row count */

A namespace that holds state it does not declare is invisible to
`check-naming.py`'s `ns_behavior=0`, and the globals are what source-audit H3
pins.

The slice (same A' shape as the first two):

  * `pub struct AbiPlan` owns `rows` / `n` and one `impl AbiPlan` block
    carries the five entries as INSTANCE methods over `self->`;
  * `AbiPlan::get()` is the only static: it hands out the one run-scoped
    instance, so no file-scope data global remains;
  * `AbiPlanNs` is gone and the call sites reach the plan through
    `AbiPlan::get()->...`.

Usage:
    python3 tools/abiplan_instance_check.py --check [--root R]
    python3 tools/abiplan_instance_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "program", "AbiPlan.type.ct")

METHODS = ("abi_plan_reset", "abi_plan_add", "abi_plan_param",
           "abi_plan_count", "abi_plan_at", "abi_plan_free")


def strip_comments(text):
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def block(text, name):
    """Body of the single `impl <name> {` block, or None."""
    m = re.search(r"(?m)^(?:impl|methods)\s+%s\s*\{" % re.escape(name), text)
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


def check(root):
    path = os.path.join(root, TARGET) if root else os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        text = strip_comments(fh.read())
    errors = []

    # 1. The retired namespace.
    if re.search(r"\bAbiPlanNs\b", text):
        errors.append("%s: the retired `AbiPlanNs` is still named" % TARGET)

    # 2. No file-scope data global: the plan is the instance's fields.
    for g in ("g_abi_rows", "g_abi_n"):
        if re.search(r"(?m)^static\b[^\n]*\b%s\b\s*[;=\[]" % g, text):
            errors.append("%s: `%s` is still a file-scope global" % (TARGET, g))

    # 3. One `impl AbiPlan`, whose entries are instance methods over `self->`.
    if len(re.findall(r"(?m)^(?:impl|methods)\s+AbiPlan\s*\{", text)) != 1:
        errors.append("%s: expected exactly one `impl AbiPlan {`" % TARGET)
        return errors
    body = block(text, "AbiPlan")
    if body is None:
        errors.append("%s: the `impl AbiPlan {` body cannot be read" % TARGET)
        return errors
    for name in METHODS:
        if re.search(r"(?m)^\s*(?:pub\s+)?static\b[^\n]*\b%s\s*\(" % re.escape(name), body):
            errors.append("%s: `%s` is declared `static` (D-116: instance "
                          "methods only)" % (TARGET, name))
        elif not re.search(r"(?m)^\s*(?:pub\s+)?[A-Za-z_][\w \t*]*\b%s\s*\("
                           % re.escape(name), body):
            errors.append("%s: `impl AbiPlan` has no instance method `%s`"
                          % (TARGET, name))

    # 4. `get()` is the accessor.
    if not re.search(r"(?m)^\s*pub\s+static\s+struct\s+AbiPlan\s*\*\s*get\s*\(\s*void\s*\)",
                     body):
        errors.append("%s: `AbiPlan::get()` is missing or is not a static "
                      "accessor" % TARGET)

    # 5. The state is on the record, written through `self->`.
    for field in ("rows", "n"):
        if not re.search(r"(?m)^\s*(?:struct\s+AbiMethod\s*\*|int)\s*%s\s*;" % field,
                         text):
            errors.append("%s: the record has no `%s` field" % (TARGET, field))
    if "self->rows" not in body or "self->n" not in body:
        errors.append("%s: the plan state is not read/written through `self->`"
                      % TARGET)
    return errors


POSITIVE = """\
namespace program;

#define ABI_MAX_METHODS 256
#define ABI_MAX_PARAMS  16

pub struct AbiMethod {
    const char *type;
    int unit;
}

/* The run-scoped ABI plan: rows + count on the instance, `get()` the handle. */
pub struct AbiPlan {
    struct AbiMethod *rows;
    int n;
}

struct AbiPlan;
impl AbiPlan {
    pub static struct AbiPlan * get(void)
    {
        static struct AbiPlan plan;
        return &plan;
    }

    pub void abi_plan_reset(void)
    {
        if (!self->rows) {
            self->rows = (struct AbiMethod *)calloc(ABI_MAX_METHODS,
                                                    sizeof(struct AbiMethod));
            if (!self->rows) return;
        }
        self->n = 0;
    }

    pub int abi_plan_add(const char *type, int unit)
    {
        struct AbiMethod *r;

        if (!self->rows || self->n >= ABI_MAX_METHODS) return -1;
        r = &self->rows[self->n];
        memset(r, 0, sizeof(*r));
        r->type = type;
        r->unit = unit;
        return self->n++;
    }

    pub int abi_plan_param(int row, int k, const char *type)
    {
        struct AbiMethod *r;

        if (!self->rows || row < 0 || row >= self->n) return -1;
        if (k < 0 || k >= ABI_MAX_PARAMS) return -1;
        r = &self->rows[row];
        r->type = type;
        return 0;
    }

    pub int abi_plan_count(void)
    {
        return self->n;
    }

    pub struct AbiMethod *abi_plan_at(int i)
    {
        if (!self->rows || i < 0 || i >= self->n) return (struct AbiMethod *)0;
        return &self->rows[i];
    }

    pub void abi_plan_free(void)
    {
        free(self->rows);
        self->rows = 0;
        self->n = 0;
    }
}
"""


def selftest():
    cases = [
        ("instance plan (A' shape)", POSITIVE, True),
        ("namespace survives", POSITIVE.replace(
            "namespace program;", "namespace program;\n\npub struct AbiPlanNs {\n}\n"), False),
        ("rows back on the file scope", POSITIVE.replace(
            "pub struct AbiPlan {", "static struct AbiMethod *g_abi_rows;\n\npub struct AbiPlan {"), False),
        ("count back on the file scope", POSITIVE.replace(
            "struct AbiPlan;\nimpl AbiPlan {", "static int g_abi_n;\nstruct AbiPlan;\nimpl AbiPlan {"), False),
        ("entry still static", POSITIVE.replace(
            "    pub int abi_plan_count(void)", "    pub static int abi_plan_count(void)"), False),
        ("entry missing", POSITIVE.replace(
            "    pub int abi_plan_count(void)\n    {\n        return self->n;\n    }\n", ""), False),
        ("get() missing", POSITIVE.replace(
            "    pub static struct AbiPlan * get(void)\n    {\n        static struct AbiPlan plan;\n        return &plan;\n    }\n", ""), False),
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
            print("abiplan_instance: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("abiplan_instance: selftest ok (instance plan; namespace, rows/count "
          "globals, static entry, missing entry, missing get())")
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
            print("abiplan_instance: FAIL: " + e, file=sys.stderr)
        return 1
    print("abiplan_instance: OK (AbiPlan owns rows/n as an instance; no AbiPlanNs; "
          "get() the only static)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
