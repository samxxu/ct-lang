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
SESSION = os.path.join("selfhost", "ct-ast", "backend", "lir",
                       "LowerSession.h.ct")
LMODULE_TYPES = os.path.join("selfhost", "ct-ast", "backend", "lir",
                             "LModuleTypes.h.ct")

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

# These tables grow without a bound.
APPENDERS = ["lw_hoist_add", "lw_hoist_entry", "lw_hoist_into_add",
             "lw_sb_add2"]
# This one mirrors a real emitter limit: the per-frame closure binding table
# (`emit_closure_decl`) is a fixed 64 and owns the diagnostic, so the lowerer
# refuses the function at 64 and the AST body reports it. That refusal is
# loud (fallback), not the silent truncation B4 removes.
MIRRORED = ["lw_closure_register"]

CAP_RX = re.compile(r">=\s*(?:64|256)\b")


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def find_function(text, name):
    """Return the body of the first top-level `name(...)` definition."""
    for m in re.finditer(r"(?m)^(?:static|pub)\s+[^\n(]*\b%s\s*\("
                         % re.escape(name), text):
        brace = text.find("{", m.end())
        semi = text.find(";", m.end())
        if brace < 0:
            return None
        if semi >= 0 and semi < brace:
            continue            # a prototype, not the definition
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
    return None


def struct_body(text, name):
    m = re.search(r"(?m)^(?:pub\s+)?struct\s+%s\s*\{(.*?)^\}" % re.escape(name),
                  text, re.S | re.M)
    return m.group(1) if m else None


def row_errors(root):
    # The row tables live in the session unit once B4's second step lands; the
    # first step kept them in Lower.h.ct under `struct Lower`.
    spath = os.path.join(root, SESSION)
    path = spath if os.path.isfile(spath) else os.path.join(root, LOWER)
    if not os.path.isfile(path):
        return ["lower: %s is missing" % LOWER]
    text = read(path)
    errs = []

    lower = struct_body(text, "LowerSession")
    if lower is None:
        lower = struct_body(text, "Lower")
    if lower is None:
        return ["lower: `struct LowerSession` (or the pre-session `Lower`) is"
                " missing"]
    # Both steps keep the row append helpers in the unit that owns the tables;
    # `lw_materialise` stays in the lowering unit.
    ftext = text
    ltext2 = read(os.path.join(root, LOWER))

    for old in OLD_ARRAYS:
        if re.search(r"\b%s\s*\[" % re.escape(old), lower):
            errs.append("rows: Lower still declares the parallel array `%s[]`;"
                        " use one row record + Vec" % old)
    in_session = os.path.isfile(spath)
    for field, row in ROW_FIELDS.items():
        if in_session:
            table = "ct_%s_table" % {"ct_hoist_ref": "hoist_ref",
                                     "ct_hoist_slot": "hoist_slot",
                                     "ct_into_slot": "into",
                                     "ct_own_local": "own",
                                     "ct_param_own": "param",
                                     "ct_closure_binding": "closure"}[row]
            body = struct_body(text, table)
            rx = r"\bVec\s*<\s*(?:struct\s+)?%s\s*>\s+rows\s*;" % row
            if body is None or not re.search(rx, body, re.S):
                errs.append("rows: `%s` must hold `Vec<struct %s> rows;`"
                            % (table, row))
        else:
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
        body = find_function(ftext, name)
        if body is None:
            errs.append("rows: `%s` is missing" % name)
            continue
        if CAP_RX.search(body):
            errs.append("capacity: `%s` still refuses past a fixed bound; the"
                        " row vector grows" % name)
        if re.search(r"\b(?:h_|sb_|p_|cv_)\w*\s*\[", body):
            errs.append("capacity: `%s` still writes a fixed array" % name)

    for name in MIRRORED:
        body = find_function(ftext, name)
        if body is None:
            errs.append("rows: `%s` is missing" % name)
        elif not CAP_RX.search(body) or "return -1" not in body:
            errs.append("rows: `%s` must keep the emitter's 64-binding"
                        " refusal (loud AST fallback), not drop it" % name)

    mat = find_function(ltext2, "lw_materialise")
    if mat is None:
        errs.append("capacity: `lw_materialise` is missing")
    else:
        sig = ltext2[ltext2.index("lw_materialise"):]
        sig = sig[:sig.index("{")]
        if "Vec<int> *out" not in sig.replace("\n", " "):
            errs.append("capacity: `lw_materialise` must materialise into a"
                        " `Vec<int> *out`")
        if "n >= 64" in mat:
            errs.append("capacity: `lw_materialise` still drops rows past 64")

    if re.search(r"\bint\s+ids\s*\[\s*64\s*\]", ltext2):
        errs.append("capacity: an `ids[64]` cleanup row cap is back")

    return errs


def session_errors(root):
    """The lowering run is one `LowerSession` owned by its LModule."""
    lpath = os.path.join(root, LOWER)
    spath = os.path.join(root, SESSION)
    mpath = os.path.join(root, LMODULE_TYPES)
    errs = []
    if not os.path.isfile(spath):
        return ["session: %s is missing" % SESSION]
    ltext = read(lpath)
    stext = read(spath)

    if re.search(r"\bg_lower\b", ltext):
        errs.append("session: `g_lower` is still the shared lowering"
                    " singleton; one `LowerSession` per run")
    if re.search(r"(?m)^(?:static\s+)?struct\s+Lower\s*\{", ltext):
        errs.append("session: `struct Lower` must move to LowerSession.h.ct")
    if not re.search(r"import\s+backend::lir::LowerSession\s*;", ltext):
        errs.append("session: Lower.h.ct must import `backend::lir::LowerSession`")

    sess = struct_body(stext, "LowerSession")
    if sess is None:
        errs.append("session: `LowerSession` is missing")
    else:
        for field in ("m", "l", "unit", "file", "func", "hard"):
            if not re.search(r"\b%s\b" % field, sess):
                errs.append("session: `LowerSession` must carry `%s`" % field)
        tables = {
            "hrefs": "ct_hoist_ref_table",
            "hoist": "ct_hoist_slot_table",
            "into": "ct_into_table",
            "own": "ct_own_table",
            "params": "ct_param_table",
            "closure": "ct_closure_table",
        }
        for field, table in tables.items():
            if not re.search(r"struct\s+%s\s*\*\s*%s\s*;"
                             % (table, field), sess):
                errs.append("session: `%s` must be a `struct %s *` private"
                            " row table, not a shared/embedded vector"
                            % (field, table))
        if "Vec<" in sess:
            errs.append("session: `LowerSession` embeds a Vec; the tables stay"
                        " behind private pointers so two sessions own their rows")

    for name in ROW_TYPES:
        if not re.search(r"(?m)^pub struct %s\s*\{" % name, stext):
            errs.append("session: the row record `%s` must be a pub record in"
                        " LowerSession.h.ct" % name)

    for fn, want in (("lw_session_new", "calloc"), ("lw_session_free", "free")):
        body = find_function(stext, fn)
        if body is None:
            errs.append("session: `%s` is missing from LowerSession.h.ct" % fn)
        elif want not in body:
            errs.append("session: `%s` must %s the session" % (fn, want))

    if not os.path.isfile(mpath):
        errs.append("session: %s is missing" % LMODULE_TYPES)
    else:
        lm = struct_body(read(mpath), "LModule")
        if lm is None or not re.search(r"\bvoid\s*\*\s*lower\s*;", lm):
            errs.append("session: `struct LModule` must own its `void *lower;`"
                        " session pointer")
        if "l->lower" not in ltext:
            errs.append("session: the build/seam must take the session from"
                        " `l->lower`, not a file-scope object")
    return errs


def check(root):
    return row_errors(root) + session_errors(root)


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

    if (w->closure.len() >= 64) return -1;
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


def session_fixture_files():
    rows = "".join(
        "pub struct %s {\n%s};\n" % (
            name, "".join("    int %s;\n" % f for f in fields))
        for name, fields in ROW_TYPES.items())
    tables = "".join(
        "struct ct_%s_table {\n    Vec<struct %s> rows;\n};\n"
        % (t, r) for t, r in (("hoist_ref", "ct_hoist_ref"),
                              ("hoist_slot", "ct_hoist_slot"),
                              ("into", "ct_into_slot"),
                              ("own", "ct_own_local"),
                              ("param", "ct_param_own"),
                              ("closure", "ct_closure_binding")))
    fields = ("    struct TModule *m;\n    struct LModule *l;\n"
              "    int unit;\n    int file;\n    int func;\n    int hard;\n"
              "    struct ct_hoist_ref_table *hrefs;\n"
              "    struct ct_hoist_slot_table *hoist;\n"
              "    struct ct_into_table *into;\n"
              "    struct ct_own_table *own;\n"
              "    struct ct_param_table *params;\n"
              "    struct ct_closure_table *closure;\n")
    session = ("pub struct LowerSession {\n" + fields + "};\n\n" + rows +
               "\n" + tables + """
pub struct LowerSession *lw_session_new(void)
{
    struct LowerSession *w = calloc(1, sizeof(struct LowerSession));
    return w;
}

pub void lw_session_free(struct LowerSession *w)
{
    free(w);
}
""")
    lower = """import backend::lir::LowerSession;

struct LowerConfig {
    int mode;
}

pub int ct_lir_build_program(int prog)
{
    struct LModule *l = lmod_get();
    struct LowerSession *w = (struct LowerSession *)l->lower;
    return w == 0;
}

pub int ct_lir_build_unit(void *up)
{
    struct LModule *l = lmod_get();
    struct LowerSession *w = (struct LowerSession *)l->lower;
    return w == 0;
}

pub int ct_lir_try_body(void)
{
    struct LModule *l = lmod_get();
    struct LowerSession *w = (struct LowerSession *)l->lower;
    return w == 0;
}

pub void ct_lir_free(void)
{
    struct LModule *l = lmod_get();
    l->lower = 0;
}
"""
    lmodule = "pub struct LModule {\n    void *lower;\n}\n"
    return {LOWER: lower, SESSION: session, LMODULE_TYPES: lmodule}


def selftest():
    base_text = fixture_text()
    sess = session_fixture_files()
    fails = []

    def write_tree(root, files):
        for rel, text in files.items():
            path = os.path.join(root, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)

    def expect_rows(name, mutate, want_errors):
        with tempfile.TemporaryDirectory() as root:
            path = os.path.join(root, LOWER)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            text = mutate(base_text) if mutate else base_text
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
            errs = row_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def expect_session(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, sess)
            if make:
                make(root)
            errs = session_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def restore(old, new):
        def mutate(text):
            assert old in text, old
            return text.replace(old, new, 1)
        return mutate

    def mutate_file(rel, old, new):
        def make(root):
            path = os.path.join(root, rel)
            text = read(path).replace(old, new, 1)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
        return make

    expect_rows("a clean row model is green", None, False)
    expect_rows("a re-added h_temp[64] is red",
                restore("    Vec<struct ct_hoist_slot> hoist;",
                        "    int h_temp[64];"), True)
    expect_rows("a missing row record is red",
                restore("struct ct_own_local {",
                        "struct ct_own_local_removed {"), True)
    expect_rows("a re-added fixed-bound refusal is red",
                restore("    if (w->hoist.push(r) == 0) return -1;",
                        "    if (w->hoist.len() >= 64) return -1;\n"
                        "    if (w->hoist.push(r) == 0) return -1;"), True)
    expect_rows("a re-added ids[64] cleanup row is red",
                restore("    Vec<int> ids;", "    int ids[64];"), True)
    expect_rows("a dropped closure-binding mirror is red",
                restore("    if (w->closure.len() >= 64) return -1;\n",
                        ""), True)

    expect_session("a clean session split is green", None, False)
    expect_session("a re-added g_lower singleton is red",
                   mutate_file(LOWER, "struct LowerConfig {",
                               "static struct Lower g_lower;\n\n"
                               "struct LowerConfig {"), True)
    expect_session("a session without the LModule owner is red",
                   mutate_file(LMODULE_TYPES, "    void *lower;", ""), True)
    expect_session("a Vec embedded in LowerSession is red",
                   mutate_file(SESSION, "    int hard;",
                               "    int hard;\n    Vec<int> rows;"), True)
    expect_session("a missing LowerSession import is red",
                   mutate_file(LOWER,
                               "import backend::lir::LowerSession;\n", ""),
                   True)

    if fails:
        for f in fails:
            print("FAIL: %s" % f, file=sys.stderr)
        print("lower_layout_check: FAIL (%d selftest case(s))" % len(fails),
              file=sys.stderr)
        return 1
    print("lower_layout_check: selftest OK (5 row + 4 session negatives red,"
          " clean copies green)")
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
