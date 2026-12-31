#!/usr/bin/env python3
"""lirprint_instance_check.py - SH-209 DG-09 fourth slice: the printer owns the range cursor.

`emit/LirPrint.type.ct` kept the range-initialiser's current slot index in a
file-scope mutable global:

    static int g_lir_range_k;   /* the range initialiser's current index */

`LirExprLeaf::expr_10` wrote it once per element (`LE_INIT_RANGE`) and
`LirExprLeaf::expr_9` read it (`LE_RANGEK`), so the printer held state nobody
declared -- exactly what source-audit H3 pins and what the L1 closure note
("DG-09 余量收口口径") lists as real remaining DG-09 work.

The slice (A' shape, D-116): the cursor is `LirPrinter.k`, written and read as
`self->p->k` by the two instance methods that already receive the printer
through `self->p`. No new type, no new struct, no `get()` accessor: the printer
is already a caller-owned stack value (`LirPrinter::init(&pp, w)`), so the
state moves with it. Nothing in `impl` is `static` -- the two entries stay the
trait's instance methods (D-116: no `static` method called through an instance
handle).

The check is deliberately narrow (one file, four facts):
  1. no `g_*` file-scope data declaration is left (a line at column 0 that
     starts with `static` and ends in `;` without a parameter list);
  2. the only mention of the retired name is a comment (no code reads/writes
     `g_lir_range_k`, and no code names it through a prefix either);
  3. `struct LirPrinter` declares an `int` cursor field;
  4. both the writer (`LE_INIT_RANGE`) and the reader (`LE_RANGEK`) reach the
     cursor through `self->p-><field>`.

Usage:
    python3 tools/lirprint_instance_check.py --check [--root R]
    python3 tools/lirprint_instance_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "emit", "LirPrint.type.ct")

RETIRED = "g_lir_range_k"


def strip_comments(text):
    """Blank out comments, keeping line numbers (a `/* */` keeps its newlines)."""
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def data_globals(text):
    """File-scope `g_*` data declarations (column 0, `static`, ends in `;`).

    A function prototype/definition carries a `(` before its `;` or `{`, so it
    is not data; the seed's own shape check (source-audit H3) reads the same
    way.
    """
    found = []
    for line in text.split("\n"):
        if not re.match(r"static\b", line):
            continue
        stmt = line.strip()
        if not stmt.endswith(";"):
            continue
        if "(" in stmt.split("=")[0]:
            continue
        m = re.search(r"\b(g_[A-Za-z0-9_]*)\b", stmt)
        found.append((m.group(1) if m else "?", stmt))
    return found


def printer_fields(text):
    """Declarator lines of `struct LirPrinter { ... }` (the last definition)."""
    m = None
    for m in re.finditer(r"(?m)^(?:pub\s+)?struct\s+LirPrinter\s*\{", text):
        pass
    if m is None:
        return None
    close = text.find("\n}", m.end())
    if close < 0:
        return None
    return [ln.strip() for ln in text[m.end():close].split("\n") if ln.strip()]


def impl_body(text, head):
    """Body text of `impl <head> {` (the first at column 0), or None."""
    m = re.search(r"(?m)^(?:impl|methods)\s+%s\s*\{" % re.escape(head), text)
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


def match_arm(body, kind):
    """Source of one `LExprKind.<kind>() => { ... }` arm, or None.

    Arms are flat (no nested `match`), so the arm ends at the first line that
    closes it at the arm's own indent.
    """
    m = re.search(r"(?m)^(\s*)LExprKind\.%s\(\)\s*=>\s*\{" % re.escape(kind), body)
    if not m:
        return None
    indent = m.group(1)
    end = re.search(r"(?m)^%s\}" % indent, body[m.end():])
    return body[m.start():m.end() + end.start()] if end else body[m.start():]


def check(root):
    path = os.path.join(root, TARGET) if root else os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        text = strip_comments(fh.read())
    errors = []

    # 1. No file-scope `g_*` data global in the unit.
    for name, stmt in data_globals(text):
        errors.append("%s: `%s` is a file-scope data global (`%s`); state "
                      "belongs on struct LirPrinter" % (TARGET, name, stmt))

    # 2. The retired name survives only in comments (checked on the raw text).
    with open(path, encoding="utf-8") as fh:
        raw = fh.read()
    code = strip_comments(raw)
    for i, line in enumerate(code.split("\n"), 1):
        if RETIRED in line:
            errors.append("%s:%d: the retired global `%s` is still used in code"
                          % (TARGET, i, RETIRED))
    names = re.findall(r"\b(\w*%s)\b" % RETIRED, code)
    for n in sorted(set(names)):
        if n != RETIRED:
            errors.append("%s: `%s` keeps the retired global reachable" % (TARGET, n))

    # 3. The printer declares an int cursor.
    fields = printer_fields(code)
    if fields is None:
        errors.append("%s: `struct LirPrinter` has no body" % TARGET)
        return errors
    cursors = [f for f in fields if re.match(r"int\s+\w+\s*;", f)]
    if not cursors:
        errors.append("%s: `struct LirPrinter` has no int cursor field (%s)"
                      % (TARGET, "; ".join(fields)))
        return errors
    # 4. The writer (the range-initialise walk) and the reader (the index
    #    placeholder) both go through `self->p-><cursor>`.
    body = impl_body(code, "LirExprLeafOps for LirExprLeaf")
    if body is None:
        errors.append("%s: `impl LirExprLeafOps for LirExprLeaf` is missing"
                      % TARGET)
        return errors
    for f in cursors:
        name = re.match(r"int\s+(\w+)\s*;", f).group(1)
        reach = r"self->p->%s\b" % re.escape(name)
        arm = match_arm(body, "LE_INIT_RANGE")
        if arm is None:
            errors.append("%s: the range-initialise arm (`LE_INIT_RANGE`) is gone"
                          % TARGET)
        elif not re.search(reach + r"\s*=\s", arm):
            errors.append("%s: `LE_INIT_RANGE` does not write `self->p->%s`"
                          % (TARGET, name))
        arm = match_arm(body, "LE_RANGEK")
        if arm is None:
            errors.append("%s: the range-index arm (`LE_RANGEK`) is gone" % TARGET)
        elif not re.search(r'"\(\(int\)%d\)"[^\n]*' + reach, arm):
            errors.append("%s: `LE_RANGEK` does not print `self->p->%s`"
                          % (TARGET, name))
    if "self->p->" not in code:
        errors.append("%s: the printer is not reached through `self->p`" % TARGET)
    return errors


# ---------------------------------------------------------------------------
# self-test: the positive file and the regressions the slice removes
# ---------------------------------------------------------------------------

POSITIVE = """\
namespace emit;

#define LE_INIT_RANGE      29
#define LE_RANGEK          32

pub struct LirExprLeaf {
    struct LowerSession *w;
    struct LirPrinter *p;
} use LirExprLeafOps;

pub struct LirPrinter {
    struct LowerSession *w;
    struct LirCond cond;
    int k;
}

impl LirExprLeafOps for LirExprLeaf {
    int expr_9(struct Lexpr *e, int ctx)
    {
    struct LowerSession *w = self->w;

    match ((LExprKind){ .tag = e->kind }) {
        LExprKind.LE_RANGEK() => {
            fprintf(w->cursor.out, "((int)%d)", self->p->k);
            return 0;
        }
        _ => { return -1; }
    }
    return -1;
    }
    int expr_10(struct Lexpr *e, int ctx)
    {
    struct LowerSession *w = self->w;

    match ((LExprKind){ .tag = e->kind }) {
        LExprKind.LE_INIT_RANGE() => {
            {
            int k, start = (int)e->num, cnt = e->op;
            for (k = start; k < start + cnt; k++) {
                if (k != start) fputs(", ", w->cursor.out);
                self->p->k = k;
                if (self->p->ex.kid(e, 0, PW_EXPR) != 0) return -1;
            }
            return 0;
        }
        }
        _ => { return -1; }
    }
    return -1;
    }
}
"""


def selftest():
    cases = [
        ("cursor on the printer", POSITIVE, True),
        ("global back", POSITIVE.replace(
            "pub struct LirExprLeaf {",
            "static int g_lir_range_k;   /* the range initialiser's current index */\n\npub struct LirExprLeaf {"), False),
        ("global still read", POSITIVE.replace(
            '"((int)%d)", self->p->k', '"((int)%d)", g_lir_range_k').replace(
            "    int k;\n}", "    int k;\n}\nstatic int g_lir_range_k;"), False),
        ("prefixed reach", POSITIVE.replace(
            '"((int)%d)", self->p->k', '"((int)%d)", emit_g_lir_range_k').replace(
            "    int k;\n}", "    int k;\n}\nstatic int emit_g_lir_range_k;"), False),
        ("field removed", POSITIVE.replace("    int k;\n}", "}"), False),
        ("writer left on a local", POSITIVE.replace(
            "                self->p->k = k;", "                (void)k;"), False),
        ("reader left on the session", POSITIVE.replace(
            '"((int)%d)", self->p->k', '"((int)%d)", w->cursor.k'), False),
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
            print("lirprint_instance: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("lirprint_instance: selftest ok (cursor on the printer; global, "
          "prefixed reach, missing field, lost writer, lost reader)")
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
            print("lirprint_instance: FAIL: " + e, file=sys.stderr)
        return 1
    print("lirprint_instance: OK (LirPrinter owns the range cursor; no `g_*` "
          "file-scope data; both ends reach `self->p->k`)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
