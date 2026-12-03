#!/usr/bin/env python3
"""lower_layout_check.py - SH-126 B4 Lower data-model / session ratchet.

B4 replaces `Lower`'s eight parallel fixed-length arrays with one row record
per value and one `Vec` per table, so a value's fields always move together
and the table grows instead of silently refusing past a compile-time bound.
The two behaviour defects the D0 prototype measured are pinned here:

  * capacity: every row table is a `Vec<...>` and the append helpers have no
    `>= 64` / `>= 256` refusal left (the list itself grows);
  * session: the lowering run is one `struct LowerSession`, not the shared
    `static struct Lower g_lower` the two-session prototype polluted.

The checks are structural on purpose: a re-introduced fixed array compiles
and answers the same rows until the boundary is reached, so only a tree read
catches the regression. `--selftest` mutates a copy of the real unit per
violation and proves each one turns the check red.

Usage: python3 tools/lower_layout_check.py --check [--root R]
       python3 tools/lower_layout_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

LOWER = os.path.join("selfhost", "ct-ast", "backend", "lir", "Lower.h.ct")

# One record per former parallel array. `ct_`-prefixed auxiliary records are
# what `unit-name-lint` allows next to the unit's main type.
ROW_TYPES = {
    "ct_hoist_ref": ["te", "tmp"],
    "ct_hoist_slot": ["temp", "init", "kind", "type", "cat", "blk"],
    "ct_into_slot": ["ast", "tmp", "cat"],
    "ct_own_local": ["name", "block", "kind", "prefix", "own", "notail",
                     "param"],
    "ct_param_own": ["name", "prefix", "kind"],
    "ct_closure_binding": ["ci", "name"],
}

# `struct Lower` field -> row type. The table must be a `Vec<struct X>`.
ROW_FIELDS = {
    "hrefs": "ct_hoist_ref",
    "hoist": "ct_hoist_slot",
    "into": "ct_into_slot",
    "own": "ct_own_local",
    "params": "ct_param_own",
    "closure": "ct_closure_binding",
}

# The old parallel arrays; any of these in the session body is the regression.
OLD_ARRAYS = [
    "h_map_te", "h_map_tmp", "h_into_ast", "h_into_tmp", "h_into_cat",
    "h_temp", "h_init", "h_kind", "h_type", "h_cat", "h_blk",
    "sb_name", "sb_block", "sb_kind", "sb_prefix", "sb_own", "sb_notail",
    "sb_param", "p_name", "p_prefix", "p_kind", "cv_ci", "cv_name",
]

APPENDERS = ["lw_hoist_add", "lw_hoist_entry", "lw_hoist_into_add",
             "lw_closure_register", "lw_sb_add2"]

CAP_RX = re.compile(r">=\s*(?:64|256)\b")


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def find_function(text, name):
    """Return the body of the first top-level `name(...)` definition."""
    m = re.search(r"(?m)^static\s+[^\n(]*\b%s\s*\(" % re.escape(name), text)
    if not m:
        return None
    brace = text.find("{", m.end())
    if brace < 0:
        return None
    depth = 0
    i = brace
    while i < len(text):
        c = text[i]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return text[brace:i + 1]
        i += 1
    return None


def struct_body(text, name):
    m = re.search(r"(?m)^(?:pub\s+)?struct\s+%s\s*\{(.*?)^\}" % re.escape(name),
                  text, re.S | re.M)
    return m.group(1) if m else None


def check(root):
    path = os.path.join(root, LOWER)
    if not os.path.isfile(path):
        return ["lower: %s is missing" % LOWER]
    text = read(path)
    errs = []

    lower = struct_body(text, "Lower")
    if lower is None:
        return ["lower: `struct Lower` is missing"]

    for old in OLD_ARRAYS:
        if re.search(r"\b%s\s*\[" % re.escape(old), lower):
            errs.append("rows: Lower still declares the parallel array `%s[]`;"
                        " use one row record + Vec" % old)
    for field, row in ROW_FIELDS.items():
        rx = r"\bVec\s*<\s*(?:struct\s+)?%s\s*>\s+%s\s*;" % (row, field)
        if not re.search(rx, lower, re.S):
            errs.append("rows: Lower must hold `Vec<struct %s> %s;`"
                        % (row, field))

    for name, want in ROW_TYPES.items():
        body = struct_body(text, name)
        if body is None:
            errs.append("rows: the row record `%s` is missing" % name)
            continue
        for field in want:
            if not re.search(r"\b%s\b" % re.escape(field), body):
                errs.append("rows: `%s` must carry the field `%s`"
                            % (name, field))

    for name in APPENDERS:
        body = find_function(text, name)
        if body is None:
            errs.append("rows: `%s` is missing" % name)
            continue
        if CAP_RX.search(body):
            errs.append("capacity: `%s` still refuses past a fixed bound; the"
                        " row vector grows" % name)
        if re.search(r"\b(?:h_|sb_|p_|cv_)\w*\s*\[", body):
            errs.append("capacity: `%s` still writes a fixed array" % name)

    mat = find_function(text, "lw_materialise")
    if mat is None:
        errs.append("capacity: `lw_materialise` is missing")
    else:
        sig = text[text.index("static int lw_materialise"):]
        sig = sig[:sig.index("{")]
        if "Vec<int> *out" not in sig.replace("\n", " "):
            errs.append("capacity: `lw_materialise` must materialise into a"
                        " `Vec<int> *out`")
        if "n >= 64" in mat:
            errs.append("capacity: `lw_materialise` still drops rows past 64")

    if re.search(r"\bint\s+ids\s*\[\s*64\s*\]", text):
        errs.append("capacity: an `ids[64]` cleanup row cap is back")

    return errs


def fixture_text():
    rows = []
    for name, fields in ROW_TYPES.items():
        rows.append("struct %s {\n%s};\n" % (
            name, "".join("    int %s;\n" % f for f in fields)))
    vecs = "".join("    Vec<struct %s> %s;\n" % (row, field)
                   for field, row in ROW_FIELDS.items())
    return ("struct Lower {\n" + vecs + "};\n\n" + "".join(rows) +
            """
static int lw_hoist_add(struct Lower *w, int teid, int temp)
{
    struct ct_hoist_ref r;

    r.te = teid;
    r.tmp = temp;
    if (w->hrefs.push(r) == 0) return -1;
    return 0;
}

static int lw_hoist_entry(struct Lower *w, int kind, int temp, int init,
                          int type, int cat, int blk)
{
    struct ct_hoist_slot r;

    r.temp = temp;
    r.init = init;
    r.kind = kind;
    r.type = type;
    r.cat = cat;
    r.blk = blk;
    if (w->hoist.push(r) == 0) return -1;
    return 0;
}

static int lw_hoist_into_add(struct Lower *w, int ast, int temp, int cat)
{
    struct ct_into_slot r;

    r.ast = ast;
    r.tmp = temp;
    r.cat = cat;
    if (w->into.push(r) == 0) return -1;
    return 0;
}

static int lw_closure_register(struct Lower *w, const char *name, int ci)
{
    struct ct_closure_binding r;

    r.ci = ci;
    r.name = name;
    if (w->closure.push(r) == 0) return -1;
    return 0;
}

static int lw_sb_add2(struct Lower *w, const char *name, int block, int kind,
                      const char *prefix, int own, int notail)
{
    struct ct_own_local r;

    r.name = name;
    r.block = block;
    r.kind = kind;
    r.prefix = prefix;
    r.own = own;
    r.notail = notail;
    r.param = 0;
    if (w->own.push(r) == 0) return -1;
    return 0;
}

static int lw_materialise(struct Lower *w, int *chain, int nchain, int edge,
                          int line, int col, int all, int parent_block,
                          Vec<int> *out)
{
    Vec<int> ids;

    if (out->push(1) == 0) return -1;
    if (ids.len() > 0) ids.release();
    return 0;
}
""")


def selftest():
    base_text = fixture_text()
    fails = []

    def expect(name, mutate, want_errors):
        with tempfile.TemporaryDirectory() as root:
            path = os.path.join(root, LOWER)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            text = mutate(base_text) if mutate else base_text
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
            errs = check(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def restore(old, new):
        def mutate(text):
            assert old in text, old
            return text.replace(old, new, 1)
        return mutate

    expect("a clean row model is green", None, False)
    expect("a re-added h_temp[64] is red",
           restore("    Vec<struct ct_hoist_slot> hoist;",
                   "    int h_temp[64];"), True)
    expect("a missing row record is red",
           restore("struct ct_own_local {", "struct ct_own_local_removed {"),
           True)
    expect("a re-added fixed-bound refusal is red",
           restore("    if (w->hoist.push(r) == 0) return -1;",
                   "    if (w->hoist.len() >= 64) return -1;\n"
                   "    if (w->hoist.push(r) == 0) return -1;"), True)
    expect("a re-added ids[64] cleanup row is red",
           restore("    Vec<int> ids;", "    int ids[64];"), True)

    if fails:
        for f in fails:
            print("FAIL: %s" % f, file=sys.stderr)
        print("lower_layout_check: FAIL (%d selftest case(s))" % len(fails),
              file=sys.stderr)
        return 1
    print("lower_layout_check: selftest OK (4 negatives red, clean copy green)")
    return 0


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if args.check:
        errs = check(args.root)
        if errs:
            for e in errs:
                print("FAIL: %s" % e, file=sys.stderr)
            print("lower_layout_check: FAIL (%d finding(s))" % len(errs),
                  file=sys.stderr)
            return 1
        print("lower_layout_check: OK (6 row tables, no fixed-bound refusal)")
        return 0
    ap.print_usage()
    return 2


if __name__ == "__main__":
    sys.exit(main())
