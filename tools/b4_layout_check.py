#!/usr/bin/env python3
"""b4_layout_check.py - SH-126 B4 responsibility ratchet.

B4 splits the remaining parser/backend giants by responsibility. The primary
slice turns `Expr::parse_primary` into a dispatcher over one helper per
leading-token form, and gives the S10 pass a machine-checked shape: diagnostics
are built with `ct_internf` (no fixed `char msg[N]` + `snprintf` truncation).

The module slice turns `Module::build_main` into a dispatcher over one stage
method per responsibility, over one `struct BuildRun` that owns the per-run
rows (`inputs` / `dirty` / `cstate` / `corder` / the composed `cmd`). The
dispatch order is the CLI contract: options -> preparation -> built-in layer ->
inputs -> lib build -> cache -> emit -> finish.

The first split (`parse_postfix`) was SH-127's; this tool only re-derives the
B4 primary slice:

  * `parse_primary` is a method defined exactly once and <= 150 lines;
  * its body calls every `pp_*` form helper exactly once (the dispatch table);
  * every helper is defined exactly once at file scope in `Expr.h.ct`;
  * S10: no `snprintf(` and no fixed `char <msg>[N]` diagnostic buffer inside a
    primary helper; at least the six diagnostics the split moved are built
    through `ct_internf`.

The S10 checks are deliberately structural: a copy of the old fixed-buffer
pattern compiles and can even print the same short text, so only a tree read
catches it.

Usage: python3 tools/b4_layout_check.py --check [--root R]
       python3 tools/b4_layout_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import p85_inventory as inv

CT = os.path.join("selfhost", "ct-ast")
EXPR = os.path.join(CT, "grammar", "Expr.h.ct")
MODULE = os.path.join(CT, "build", "Module.h.ct")
EMIT_EXPR = os.path.join(CT, "emit", "EmitWriters.h.ct")
EMIT_SHELL = os.path.join(CT, "emit", "ShellWriter.type.ct")
EMIT_DECL = os.path.join(CT, "emit", "DeclWriter.type.ct")
EMIT_HOST = os.path.join(CT, "emit", "Emitter.h.ct")
EMIT_HEADER = os.path.join(CT, "emit", "EmitHeader.type.ct")
# SH-126 B4: the ownership state and its narrow entry now live in the
# OwnershipPlanner unit; `EmitExpr` (the emission half) is the one consumer
# that still reads `g_sb`, the shell / decl / host go through the entry.
OWNERSHIP = os.path.join(CT, "semantics", "OwnershipPlanner.type.ct")
SB_ENTRY = ["sb_begin", "sb_clear", "sb_reset"]
# SH-126 B4 O3: `EmitExpr` may not name the ownership state; the block /
# pending / row transitions it used to spell inline go through this entry.
STATE_RX = re.compile(
    r"\b(own_state|g_own_rows|sb_rows_clear|sb_fields_clear|sb_live_len|"
    r"sb_local_len|sb_block_len|sb_field_len|sb_block_push_row|"
    r"sb_live_truncate|sb_local_truncate|sb_field_truncate|sb_block_pop|"
    r"sb_live_at|sb_local_at|sb_block_at|sb_field_at)\b")
SB_BLOCK_ENTRY = [
    "sb_funcbody_take", "sb_branch_hold_take", "sb_mark_n", "sb_mark_ln",
    "sb_block_push_pending", "sb_block_push_kind", "sb_block_leave",
    "sb_block_leave_plain", "sb_loop_pending", "sb_switch_pending",
    "sb_branch_hold_next", "sb_branch_hold", "sb_method_begin",
    "sb_live_count", "sb_own_row", "sb_own_row_set", "sb_adrop_row",
]

# One stage per responsibility of `build`, in the order build_main runs them.
BR_STAGES = [
    "br_options", "br_prepare", "br_load_builtin", "br_load_inputs",
    "br_lib", "br_cache", "br_emit", "br_finish",
]
# The run rows the old body kept as loose locals. `inputs`/`dirty`/`cstate`/
# `corder` are the parallel tables; `cmd`/`cmdcap` are the grown command line.
BR_FIELDS = [
    "inputs", "ninput", "dirty", "cstate", "corder", "cn",
    "cmd", "cmdcap", "root_u", "rc",
]

def stage_defs(fns, name):
    """A stage definition, as the facade method at W6 or the free function
    R6-2 moved it to (`module_br_*`, taking the facade explicitly)."""
    out = list(fns.get(name, []))
    if not out:
        out = list(fns.get("module_" + name, []))
    return out
# S10: three inline blocks the split exposed were byte-identical copies; each
# becomes one implementation (a method where it needs `Module` state, a free
# function where it does not).
BR_S10 = [
    ("br_copy_shim", "method"),
    ("br_ar_objects", "method"),
    ("br_status_code", "method"),
]

# One helper per leading-token form, named in dispatch order. `pp_ident`
# dispatches to the two static-call helpers and the value/qual/call arms.
HELPERS = [
    "pp_generic", "pp_number", "pp_string", "pp_offsetof", "pp_va_arg",
    "pp_dollar", "pp_ident", "pp_paren", "pp_into_self",
]
SUB_HELPERS = [
    "pp_tmpl_static", "pp_struct_static", "pp_qual", "pp_call", "pp_atomic",
    "pp_name_value",
]
ALL = HELPERS + SUB_HELPERS

PRIMARY_CAP = 150
SNPRINTF_RX = re.compile(r"\bsnprintf\s*\(")
BUFFER_RX = re.compile(r"\bchar\s+\w*(?:msg|buf)\w*\s*\[")
INTERNF_RX = re.compile(r"\bct_internf\s*\(")


def find_def(text, name):
    """Line number of the first file-scope definition of `name`, or -1."""
    for i, line in enumerate(text.splitlines()):
        if re.match(r"^\s*(?:pub\s+)?(?:static\s+)?[^;=]*\b%s\s*\("
                    % re.escape(name), line):
            return i
    return -1


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def unit_info(root):
    path = os.path.join(root, EXPR)
    if not os.path.isfile(path):
        return None
    return inv.parse_unit(root, EXPR)


def funcs(info):
    out = {}
    for f in info["functions"]:
        out.setdefault(f["name"], []).append(f)
    return out


def s10_errors(funcs_by_name):
    """The moved diagnostics no longer go through a fixed buffer."""
    errs = []
    internf = 0
    for name in ALL:
        defs = funcs_by_name.get(name, [])
        if len(defs) != 1:
            continue
        body = defs[0]["body"]
        if SNPRINTF_RX.search(body):
            errs.append("S10: %s still builds a diagnostic through `snprintf`; "
                        "use `ct_internf`" % name)
        if BUFFER_RX.search(body):
            errs.append("S10: %s still declares a fixed diagnostic buffer"
                        % name)
        internf += len(INTERNF_RX.findall(body))
    if internf < 6:
        errs.append("S10: only %d `ct_internf` diagnostic site(s) in the "
                    "primary helpers; the split moved six" % internf)
    return errs


def check(root):
    errs = []
    info = unit_info(root)
    if info is None:
        return ["primary: %s is missing" % EXPR] + module_errors(root)
    fns = funcs(info)

    prim = fns.get("parse_primary", [])
    if len(prim) != 1:
        errs.append("primary: parse_primary must have exactly one definition, "
                    "found %d" % len(prim))
    else:
        body = prim[0]["body"]
        lines = body.count("\n") + (0 if body.endswith("\n") else 1)
        # p85's body excludes the signature line; the fn_size cap counts it.
        lines += 1
        if lines > PRIMARY_CAP:
            errs.append("primary: parse_primary is %d lines (cap %d); split the "
                        "form bodies out" % (lines, PRIMARY_CAP))
        for name in HELPERS:
            if not re.search(r"\b%s\s*\(" % name, body):
                errs.append("primary: the dispatcher never calls `%s`" % name)
        # The two static-call forms and the value/qual/call arms live under
        # `pp_ident`; `pp_atomic` is reached from the call arm. Every sub
        # helper must be called from a helper body, not re-inlined.
        helper_text = "\n".join(fns[n][0]["body"] for n in ALL if n in fns)
        for name in SUB_HELPERS:
            if not re.search(r"\b%s\s*\(" % name, helper_text):
                errs.append("primary: no form helper calls `%s`" % name)
    for name in ALL:
        defs = fns.get(name, [])
        if len(defs) != 1:
            errs.append("primary: %s must have exactly one definition, found %d"
                        % (name, len(defs)))
        elif defs[0]["kind"] != "method":
            # REF-3 O5: the form helpers are methods on ct_ExprAtom, not a
            # file-scope namespace; the dispatch check above is unchanged.
            errs.append("primary: %s must be a ct_ExprAtom method, found %s"
                        % (name, defs[0]["kind"]))
    # A helper copied into another unit compiles (static per unit) but splits
    # the responsibility again; every unit under the tree is scanned.
    base = os.path.join(root, CT)
    for dirpath, _dirnames, filenames in os.walk(base):
        for fname in sorted(filenames):
            if not fname.endswith(".h.ct") and not fname.endswith(".ct"):
                continue
            path = os.path.join(dirpath, fname)
            rel = os.path.relpath(path, root)
            if rel == EXPR:
                continue
            text = read(path)
            for name in ALL:
                if re.search(r"(?m)^static\s+[^\n(]*\b%s\s*\(" % name, text):
                    errs.append("primary: %s is also defined in %s"
                                % (name, rel))
    errs.extend(s10_errors(fns))
    errs.extend(module_errors(root))
    errs.extend(emit_errors(root))
    return errs


def module_errors(root):
    errs = []
    path = os.path.join(root, MODULE)
    if not os.path.isfile(path):
        return ["module: %s is missing" % MODULE]
    info = inv.parse_unit(root, MODULE)
    fns = funcs(info)
    prim = fns.get("build_main", [])
    if len(prim) != 1:
        errs.append("module: build_main must have exactly one definition, "
                    "found %d" % len(prim))
    else:
        body = prim[0]["body"]
        lines = body.count("\n") + (0 if body.endswith("\n") else 1) + 1
        if lines > PRIMARY_CAP:
            errs.append("module: build_main is %d lines (cap %d); move the "
                        "stage body into its own br_* method" % (lines, PRIMARY_CAP))
        for name in BR_STAGES:
            if not re.search(r"\b(?:module_)?%s\s*\(" % name, body):
                errs.append("module: build_main never calls `%s`" % name)
    for name in BR_STAGES:
        defs = stage_defs(fns, name)
        if len(defs) != 1:
            errs.append("module: %s must have exactly one definition, "
                        "found %d" % (name, len(defs)))
    for name, kind in BR_S10:
        defs = [f for f in fns.get(name, []) if f["kind"] == kind]
        if not defs:
            # R6-2 moved the stage helpers off the facade: a `module_*` free
            # function is the same single implementation.
            defs = [f for f in fns.get("module_" + name, [])
                    if f["kind"] == "free"]
        if len(defs) != 1:
            errs.append("module: S10 %s must have exactly one implementation, "
                        "found %d" % (name, len(defs)))
    lib = stage_defs(fns, "br_lib")
    if lib:
        body = lib[0]["body"]
        for name, want in (("br_copy_shim", 1), ("br_ar_objects", 2),
                           ("br_status_code", 1)):
            got = len(re.findall(r"\b(?:module_)?%s\s*\(" % name, body))
            if got < want:
                errs.append("module: S10 br_lib must call `%s` %d time(s), "
                            "found %d" % (name, want, got))
        if "128 + (" in body:
            errs.append("module: S10 br_lib still decodes the child status "
                        "inline; use br_status_code()")
        if "sbuf[4096]" in body:
            errs.append("module: S10 br_lib still copies a shim inline; use "
                        "br_copy_shim()")
    emit = stage_defs(fns, "br_emit")
    if emit:
        body = emit[0]["body"]
        if not re.search(r"\b(?:module_)?br_copy_shim\s*\(", body):
            errs.append("module: S10 br_emit still copies a shim inline; use "
                        "br_copy_shim()")
        if "sbuf[4096]" in body:
            errs.append("module: S10 br_emit still declares the shim buffer")
    fin = stage_defs(fns, "br_finish")
    if fin and "128 + (" in fin[0]["body"]:
        errs.append("module: S10 br_finish still decodes the child status "
                    "inline; use br_status_code()")
    text = read(path)
    m = re.search(r"\bstruct\s+BuildRun\s*\{(.*?)\n\};", text, re.S)
    if not m:
        errs.append("module: `struct BuildRun` is missing; the run rows need "
                    "one context object")
    else:
        block = m.group(1)
        for field in BR_FIELDS:
            if not re.search(r"\b%s\b" % field, block):
                errs.append("module: BuildRun must carry the run row `%s`" % field)
    return errs


def fixture(root, snprintf_helper=None, drop=None, duplicate=None):
    """Write a minimal tree whose primary slice is clean, then optionally
    inject one violation; the shape mirrors the real unit (REF-3 O5: the
    form helpers are methods on ct_ExprAtom, not file-scope functions)."""
    path = os.path.join(root, EXPR)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    calls = "\n".join("        if (k == %d) return self->atom->%s();" % (i, n)
                      for i, n in enumerate(HELPERS))
    out = ["pub struct ct_ExprAtom {\n    struct Expr *e;\n} use ExprAtomOps;\n\n",
           "impl ExprOps for Expr {\n",
           "    int parse_primary(void)\n",
           "    {\n",
           "        int k;\n",
           "        k = 0;\n",
           calls + "\n",
           "        return self->sup->fail(\"expected an expression\");\n",
           "    }\n",
           "}\n\n",
           "impl ExprAtomOps for ct_ExprAtom {\n"]
    for i, name in enumerate(ALL):
        if name == drop:
            continue
        if name == snprintf_helper:
            out.append("    int %s()\n    {\n"
                       "        char gmsg[160];\n"
                       "        snprintf(gmsg, sizeof gmsg, \"x %%d\", 1);\n"
                       "        return self->e->sup->fail(gmsg);\n    }\n" % name)
            continue
        body = "        return self->e->sup->fail(\"out of memory\");\n"
        if name == "pp_ident":
            body = ("        if (k == 0) return self->pp_tmpl_static();\n"
                    "        if (k == 1) return self->pp_struct_static();\n"
                    "        if (k == 2) return self->pp_qual();\n"
                    "        if (k == 3) return self->pp_call();\n"
                    "        return self->pp_name_value();\n")
        if name == "pp_call":
            body = "        return self->pp_atomic();\n"
        if i < 6:
            body = ('        return self->e->sup->fail(source::ct_internf('
                    '"message %d", 1));\n' % i)
        out.append("    int %s()\n    {\n%s    }\n" % (name, body))
        if name == duplicate:
            out.append("    int %s()\n    {\n        return 0;\n    }\n" % name)
    out.append("}\n")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("".join(out))


def emit_errors(root):
    """The ownership state lives in OwnershipPlanner; the shell / decl / host
    units go through the `sb_begin` / `sb_clear` / `sb_reset` entry."""
    errs = []
    epath = os.path.join(root, EMIT_EXPR)
    opath = os.path.join(root, OWNERSHIP)
    if not os.path.isfile(epath):
        return ["emit: %s is missing" % EMIT_EXPR]
    if not os.path.isfile(opath):
        return ["emit: %s is missing" % OWNERSHIP]
    etext = read(epath)
    otext = read(opath)
    if re.search(r"(?m)^(?:pub|static)\s+struct\s+StrRetain", etext):
        errs.append("emit: `EmitExpr` still declares the ownership state; it"
                    " lives in OwnershipPlanner.type.ct")
    if not re.search(r"(?m)^struct\s+StrRetain\s*\{", otext):
        errs.append("emit: `struct StrRetain` must be the planner's private"
                    " state")
    if not re.search(r"(?m)^pub struct (?:OwnershipPlanner|ct_OwnPlanner|OwnPlanner)"
                     r"\s*\{[^}]*void\s*\*\s*rows", otext, re.S):
        errs.append("emit: `OwnershipPlanner` must hold the private row"
                    " state (`void *rows`)")
    for arr in ("name[256]", "type[256]", "own[256]", "adrop[256]",
                "blk[256]", "bkind[256]", "fpath[128]", "fowner[128]",
                "fdepth[128]", "fmaybe[128]", "lname[512]", "ltype[512]",
                "lparam[512]", "lstatic[512]", "lblk[256]"):
        if arr in otext:
            errs.append("emit: the fixed StrRetain row `%s` is back; the"
                        " state is `Vec<row>`" % arr)
    if find_def(otext, "own_decide") < 0:
        errs.append("emit: `own_decide` must be the single decision entry in"
                    " OwnershipPlanner.type.ct")
    for arm in ("OWN_NONE", "OWN_RETAIN", "OWN_MOVE", "OWN_RELEASE"):
        if arm + "()" not in otext:
            errs.append("emit: the `OwnDecision` arm `%s()` is missing" % arm)
    ofuncs = funcs(inv.parse_unit(root, OWNERSHIP))
    for name in SB_ENTRY:
        # REF-3c O7.2: the entry is a companion method now; the fixture shape
        # keeps the free spelling, so both kinds count.
        defs = [f for f in ofuncs.get(name, [])
                if f["kind"] in ("free", "method")]
        if len(defs) != 1:
            errs.append("emit: `%s` must have exactly one definition"
                        " in OwnershipPlanner.type.ct, found %d"
                        % (name, len(defs)))
        elif not STATE_RX.search(defs[0]["body"]):
            errs.append("emit: `%s` must be the narrow entry over the"
                        " planner state" % name)
    if re.search(r"\bg_sb\b", etext):
        errs.append("emit: `EmitExpr` still names `g_sb`; it must read /"
                    " write the state through the planner's narrow entry")
    for name in SB_BLOCK_ENTRY:
        # REF-3c O7.2: the entry is a companion method now; the fixture shape
        # keeps the free spelling, so both kinds count.
        defs = [f for f in ofuncs.get(name, [])
                if f["kind"] in ("free", "method")]
        if len(defs) != 1:
            errs.append("emit: `%s` must have exactly one definition"
                        " in OwnershipPlanner.type.ct, found %d"
                        % (name, len(defs)))
        elif not STATE_RX.search(defs[0]["body"]):
            errs.append("emit: `%s` must be the narrow entry over the"
                        " planner state" % name)
    if not re.search(r"\bsb_(?:funcbody_take|block_push_pending|block_leave|"
                     r"loop_pending|branch_hold_next|method_begin|live_count)"
                     r"\s*\(", etext):
        errs.append("emit: `EmitExpr` calls none of the planner's block /"
                    " pending narrow entry")
    if not re.search(r"\bown_decide\s*\(", etext):
        errs.append("emit: `EmitExpr` must consume `own_decide` for its"
                    " ownership disposition")
    for rel in (EMIT_SHELL, EMIT_DECL, EMIT_HOST, EMIT_HEADER):
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            errs.append("emit: %s is missing" % rel)
            continue
        text = read(path)
        if re.search(r"\bg_sb\b", text):
            errs.append("emit: %s still names `g_sb`; call the planner's"
                        " narrow entry" % rel)
        if rel in (EMIT_SHELL, EMIT_DECL, EMIT_HOST):
            for name in SB_ENTRY:
                if re.search(r"\b%s\s*\(" % name, text):
                    break
            else:
                errs.append("emit: %s calls none of the narrow entry" % rel)
    return errs


def module_fixture(root, missing_field=None, missing_stage=None,
                   uncalled=None, long_main=False, s10_missing=None):
    """A minimal Module unit whose build_main dispatches to every br_* stage."""
    path = os.path.join(root, MODULE)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fields = "".join("    int %s;\n" % f for f in BR_FIELDS
                     if f != missing_field)
    calls = "".join(
        "        if (self->%s(&r)) return r.rc;\n" % n
        for n in BR_STAGES if n != uncalled)

    pad = ""
    if long_main:
        pad = "".join("        n = n + 1;\n" for _ in range(PRIMARY_CAP))
    body = ""
    for n in BR_STAGES:
        if n == missing_stage:
            continue
        if n == "br_lib":
            inner = ("        self->br_copy_shim(0, 0);\n"
                     "        self->br_ar_objects(0, 0);\n"
                     "        self->br_ar_objects(0, 0);\n"
                     "        n = br_status_code(0);\n")
        elif n == "br_emit":
            inner = "        self->br_copy_shim(0, 1);\n"
        else:
            inner = ""
        body += ("    int %s(struct BuildRun *r)\n    {\n        int n;\n"
                 "%s        return 0;\n    }\n" % (n, inner))
    extra = ""
    if s10_missing != "br_copy_shim":
        extra += ("    int br_copy_shim(int u, int keep_dead_builtin)\n"
                  "    {\n        char sbuf[4096];\n"
                  "        return 0;\n    }\n")
    if s10_missing != "br_ar_objects":
        extra += ("    int br_ar_objects(char **cmd, int *cap)\n"
                  "    {\n        return 0;\n    }\n")
    free_extra = ""
    if s10_missing != "br_status_code":
        extra += ("    int br_status_code(int st)\n"
                  "    {\n        return st;\n    }\n")
    text = ("struct BuildRun {\n%s};\n\n"
            "pub trait ModuleOps {\n    int build_main(void);\n}\n\n"
            "pub struct Module {\n    int x;\n} use ModuleOps;\n\n"
            "impl ModuleOps for Module {\n"
            "    int build_main(void)\n    {\n"
            "        struct BuildRun r;\n        int n;\n        n = 0;\n"
            "%s%s        return self->br_finish(&r);\n    }\n%s%s}\n%s"
            % (fields, pad, calls, body, extra, free_extra))
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def emit_fixture(root, state_in_expr=False, sb_begin_missing=False,
                 gsb_in_decl=False, entry_missing=False):
    """A minimal emit tree: OwnershipPlanner owns `g_sb` and the narrow entry;
    the shell / decl / host call the entry and never name the state."""
    own = os.path.join(root, OWNERSHIP)
    os.makedirs(os.path.dirname(own), exist_ok=True)
    body = ""
    if not sb_begin_missing:
        body += ("pub int sb_begin(struct Emitter *self, const char *method,"
                 " const char *recv)\n{\n    g_own_rows.method = method;\n"
                 "    g_own_rows.recv = recv;\n    return 1;\n}\n\n")
    body += ("pub void sb_clear(struct Emitter *self)\n{\n"
             "    g_own_rows.method = \"\";\n}\n\n")
    body += ("pub void sb_reset(struct Emitter *self)\n{\n"
             "    g_own_rows.n = 0;\n}\n")
    for name in SB_BLOCK_ENTRY:
        body += ("pub int %s(struct Emitter *self, int a, int b)\n{\n"
                 "    g_own_rows.n = a;\n    (void)b;\n"
                 "    return g_own_rows.n;\n}\n" % name)
    body += ("pub enum OwnDecision {\n    OWN_NONE(),\n"
             "    OWN_RETAIN(),\n    OWN_MOVE(),\n"
             "    OWN_RELEASE(),\n}\n\n"
             "pub int own_decide(struct OwnershipPlanner *op, int node,"
             " int ctx)\n{\n    (void)node;\n    (void)ctx;\n"
             "    op->decision = 0;\n    return op->decision;\n}\n")
    text = ("pub struct OwnershipPlanner {\n    void *rows;\n"
            "    int decision;\n}\n\n"
            "struct StrRetain {\n    const char *method;\n"
            "    const char *recv;\n    int n;\n};\n\n"
            "static struct StrRetain g_own_rows;\n\n%s" % body)
    with open(own, "w", encoding="utf-8") as fh:
        fh.write(text)

    expr = os.path.join(root, EMIT_EXPR)
    os.makedirs(os.path.dirname(expr), exist_ok=True)
    etext = ("import semantics::OwnershipPlanner;\n\n"
             "pub struct EmitWriters {\n    int unused;\n}\n\n"
             "int expr_body(void) { (void)own_decide(0, 0, 1); return sb_funcbody_take(0); }\n")
    if state_in_expr:
        etext += ("\nstatic struct StrRetain g_sb;\n")
    with open(expr, "w", encoding="utf-8") as fh:
        fh.write(etext)

    def write(rel, text):
        path = os.path.join(root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)

    if entry_missing:
        write(EMIT_DECL, "int decl_body(void) { return 0; }\n")
    else:
        decl = "int decl_body(void) { return sb_begin(0, \"m\", \"r\"); }\n"
        if gsb_in_decl:
            decl = "int decl_body(void) { g_sb.method = \"m\"; return 0; }\n"
        write(EMIT_DECL, decl)
    write(EMIT_SHELL, "int shell_body(void) { return sb_clear(0); }\n")
    write(EMIT_HOST, "int host_body(void) { sb_reset(0); return 0; }\n")
    write(EMIT_HEADER, "/* the header writer only prints; no bookkeeping */\n")


def replace_text(rel, old, new):
    def make(root):
        path = os.path.join(root, rel)
        text = read(path)
        assert old in text, old
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text.replace(old, new, 1))
    return make


def selftest():
    fails = []

    def expect(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            fixture(root)
            module_fixture(root)
            emit_fixture(root)
            make(root)
            errs = check(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    expect("a clean primary split is green", lambda r: None, False)
    expect("a re-inlined snprintf diagnostic is red",
           lambda r: shutil.rmtree(os.path.join(r, CT)) or fixture(
               r, snprintf_helper="pp_atomic"), True)
    expect("a dropped form helper is red",
           lambda r: shutil.rmtree(os.path.join(r, CT)) or fixture(
               r, drop="pp_qual"), True)
    expect("a duplicated helper is red",
           lambda r: shutil.rmtree(os.path.join(r, CT)) or fixture(
               r, duplicate="pp_call"), True)

    def module_case(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            fixture(root)
            module_fixture(root)
            make(root)
            errs = module_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    module_case("a clean build_main split is green", lambda r: None, False)
    module_case("a BuildRun without `dirty` is red",
                lambda r: module_fixture(r, missing_field="dirty"), True)
    module_case("a missing br_cache stage is red",
                lambda r: module_fixture(r, missing_stage="br_cache"), True)
    module_case("a stage the dispatcher never calls is red",
                lambda r: module_fixture(r, uncalled="br_emit"), True)
    module_case("a monolithic build_main is red",
                lambda r: module_fixture(r, long_main=True), True)
    module_case("a missing S10 shim copy is red",
                lambda r: module_fixture(r, s10_missing="br_copy_shim"), True)
    module_case("a missing S10 ar object loop is red",
                lambda r: module_fixture(r, s10_missing="br_ar_objects"), True)
    module_case("a missing S10 status decoder is red",
                lambda r: module_fixture(r, s10_missing="br_status_code"), True)

    def emit_case(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            fixture(root)
            module_fixture(root)
            emit_fixture(root)
            make(root)
            errs = emit_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    emit_case("a clean narrow entry is green", lambda r: None, False)
    emit_case("a state left in EmitExpr is red",
              lambda r: emit_fixture(r, state_in_expr=True), True)
    emit_case("a g_sb mention left in EmitExpr is red",
              replace_text(EMIT_EXPR,
                           "return sb_funcbody_take(0);",
                           "return g_own_rows.n;"), True)
    emit_case("a missing narrow block entry is red",
              replace_text(OWNERSHIP,
                           "pub int sb_funcbody_take",
                           "pub int sb_funcbody_gone"), True)
    emit_case("a missing own_decide entry is red",
              replace_text(OWNERSHIP,
                           "pub int own_decide(",
                           "pub int own_decide_gone("), True)
    emit_case("a re-added fixed StrRetain row is red",
              replace_text(OWNERSHIP,
                           "    const char *method;",
                           "    const char *method;\n    int name[256];"),
              True)
    emit_case("a missing sb_begin definition is red",
              lambda r: emit_fixture(r, sb_begin_missing=True), True)
    emit_case("a shell/decl that names g_sb is red",
              lambda r: emit_fixture(r, gsb_in_decl=True), True)
    emit_case("a shell unit that skips the entry is red",
              lambda r: emit_fixture(r, entry_missing=True), True)

    if fails:
        for f in fails:
            print("b4_layout selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("b4_layout: selftest ok (snprintf / dropped / duplicated / "
          "BuildRun / stage / S10 / narrow-entry red, clean split green)")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errs = check(args.root)
    for e in errs:
        print("b4_layout: FAIL: " + e, file=sys.stderr)
    if errs:
        return 1
    print("expr-primary: %d form helper(s) split out; S10 diagnostics on "
          "ct_internf; module: build_main over %d br_* stage(s)"
          % (len(ALL), len(BR_STAGES)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
