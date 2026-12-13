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

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)

LOWER = os.path.join("selfhost", "ct-ast", "lir", "Lower.h.ct")
SESSION = os.path.join("selfhost", "ct-ast", "lir",
                       "LowerSession.h.ct")
LMODULE_TYPES = os.path.join("selfhost", "ct-ast", "lir",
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

# SH-126 B4 step 4: the unit split. `Lower` is host + four responsibility
# units layered `Session <- Types <- CleanupPlanner <- Expr <- Stmt <- Lower`,
# so every cross-unit call points one way and the import graph stays acyclic.
LOWER_TYPES = os.path.join("selfhost", "ct-ast", "lir",
                           "LowerTypes.h.ct")

# Functions whose owning unit is `LowerTypes`, split by the export the call
# graph requires: the `pub` ones have a caller outside the unit (the host or a
# later unit), the private ones are only called by the unit's own bodies. The
# lists are the ratchet: a helper that drifts back into `Lower` compiles and
# prints the same program, so only a tree read catches it.
LOWER_TYPES_PUB = [
    "lw_scope_kind", "lw_scope_parent", "lw_abort", "lw_type",
    "lw_low_text", "lw_struct_row", "lw_vptr_items", "lw_vptr_stmts",
    "lw_result_tag", "lw_struct_field_type", "lw_adt_row",
    "lw_type_needs_init", "lw_type_text", "lw_decl_is_template",
    "lw_decl_param_ref", "lw_method_param_ref", "lw_actual_ref",
    "lw_name_is_ref", "lw_is_name_kind", "lw_is_string_value",
    "lw_adt_owns", "lw_own_kind", "lw_assign_brace", "lw_own_prefix",
    "lw_spelling_tag", "lw_spelling_by_value", "lw_text_long",
    "lw_rewrite_struct_init", "lw_spelling_glue", "lw_spelling_container",
    "lw_value_autodrop_local", "lw_struct_has_vptr_array_field",
    "lw_struct_has_owning_field", "lw_raw_has_place_item",
    "lw_raw_adt_place_p", "lw_spelling_is_trait",
    "lw_struct_has_any_owning_field", "lw_spelling_view", "lw_ret_is_fresh",
    "lw_tir_is_place", "lw_owning_struct_place", "lw_internal_name",
    "lw_ret_unsafe_place",
]
LOWER_TYPES_PRIVATE = [
    "lw_struct_needs_init", "lw_spelling_struct_row", "lw_text_place",
    "lw_tir_rhs_place", "lw_container_body",
]
LOWER_TYPES_ALL = LOWER_TYPES_PUB + LOWER_TYPES_PRIVATE

CLEANUP = os.path.join("selfhost", "ct-ast", "lir",
                       "CleanupPlanner.h.ct")
CLEANUP_PUB = [
    "lw_active_for_return", "lw_add_cleanups_to_stmt",
    "lw_add_cleanups_to_block", "lw_tail_cleanups", "lw_jump_cleanups",
    "lw_return_cleanups", "lw_sb_release_stmt", "lw_sb_tail",
    "lw_block_within", "lw_lir_mentions", "lw_func_has_cleanup",
    "lw_push_loop", "lw_loop_id", "lw_push_break", "lw_break_id",
]
CLEANUP_PRIVATE = [
    "lw_chain", "lw_drop_base", "lw_active", "lw_materialise",
    "lw_add_tail_to_block", "lw_lir_returns",
]
CLEANUP_ALL = CLEANUP_PUB + CLEANUP_PRIVATE

LOWER_EXPR = os.path.join("selfhost", "ct-ast", "lir",
                       "LowerExpr.h.ct")
LOWER_EXPR_PUB = [
    "lw_expr", "lw_hoist_scan", "lw_conds_init", "lw_conds_append",
    "lw_conds_take", "lw_conds_free",
]
LOWER_EXPR_PRIVATE = [
    "lw_expr_body", "lw_expr_actual", "lw_expr_kid", "lw_call_name",
    "lw_closure_arg", "lw_hoist_scan_body", "lw_hoist_type",
]
LOWER_EXPR_ALL = LOWER_EXPR_PUB + LOWER_EXPR_PRIVATE

LOWER_STMT = os.path.join("selfhost", "ct-ast", "lir",
                       "LowerStmt.h.ct")
LOWER_STMT_PUB = [
    "lw_match_arm_block", "lw_block_new", "lw_block_finish", "lw_block_stmt",
]
LOWER_STMT_PRIVATE = [
    "lw_match_bind_stmt", "lw_is_match_yield", "lw_emit_hoists",
    "lw_hoist_for", "lw_one_stmt", "lw_fill_block", "lw_stmt_decl",
    "lw_stmt_decls", "lw_stmt_expr", "lw_stmt_ret", "lw_stmt_if",
    "lw_stmt_while", "lw_stmt_for", "lw_stmt_loop", "lw_stmt_foreach",
    "lw_stmt_jump", "lw_stmt_delete", "lw_stmt_switch", "lw_stmt_case",
    "lw_stmt_do", "lw_stmt_match", "lw_stmt_goto", "lw_stmt_label",
]
LOWER_STMT_ALL = LOWER_STMT_PUB + LOWER_STMT_PRIVATE

OWNERSHIP = os.path.join("selfhost", "ct-ast", "semantics",
                         "OwnershipPlanner.h.ct")
OWNERSHIP_PUB = [
    "sb_begin", "sb_clear", "sb_reset", "adt_base_type_text", "adt_own_kind",
    "adt_owns", "base_type_text", "sb_assign", "sb_container_view",
    "sb_decl", "sb_expr_type_text", "sb_field_find", "sb_field_if_merge",
    "sb_field_key", "sb_field_loop_unsafe", "sb_field_mark",
    "sb_field_merge", "sb_field_restore", "sb_field_snap", "sb_field_state",
    "sb_find", "sb_is_place", "sb_is_tparam", "sb_jump_base",
    "sb_jump_release", "sb_lfind", "sb_life_prefix_text",
    "sb_payload_autodrop_type", "sb_container_autodrop_type",
    "sb_value_autodrop_type", "sb_autodrop_clear_name", "sb_own_clear_name",
    "sb_autodrop_mark_expr", "sb_autodrop_arg", "sb_lpush",
    "sb_mark_aggregate", "sb_norm_own_type_text", "sb_norm_text",
    "sb_owning_struct_type", "sb_path_is", "sb_push", "sb_push_params",
    "sb_raw_text", "sb_release_from", "sb_ret_mentions", "sb_ret_move",
    "sb_ret_release", "sb_retain_params", "sb_rhs_fresh", "sb_snap_find",
    "sb_container_glue_body", "sb_struct_assign_check",
    "sb_struct_decl_check", "sb_struct_return_check", "sb_value_type_owns",
    "emit_gsub_type_text",
]
OWNERSHIP_PRIVATE = [
    "sb_scalar_text", "sb_expr_is_zero", "sb_raw_zero_init", "sb_rhs_place",
    "sb_ret_place_unsafe",
]
# units that call the planner's narrow entry or its spelling helpers
OWNERSHIP_IMPORTERS = [
    os.path.join("selfhost", "ct-ast", "emit", "EmitWriters.h.ct"),
    os.path.join("selfhost", "ct-ast", "emit", "ShellWriter.h.ct"),
    os.path.join("selfhost", "ct-ast", "emit", "DeclWriter.h.ct"),
    os.path.join("selfhost", "ct-ast", "emit", "Emitter.h.ct"),
]

# (unit file, main type, exported entries, unit-private helpers)
UNITS = [
    (LOWER_TYPES, "LowerTypes", LOWER_TYPES_PUB, LOWER_TYPES_PRIVATE),
    (CLEANUP, "CleanupPlanner", CLEANUP_PUB, CLEANUP_PRIVATE),
    (LOWER_EXPR, "LowerExpr", LOWER_EXPR_PUB, LOWER_EXPR_PRIVATE),
    (LOWER_STMT, "LowerStmt", LOWER_STMT_PUB, LOWER_STMT_PRIVATE),
]


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def mask(text):
    """Blank comments and string/char literals, preserving offsets.

    A body may carry a brace inside a literal (`t[0] != '{'`), which a naive
    brace counter reads as a block; every structural read goes through this
    view and then returns the same span from the original text.
    """
    out = []
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i))
            i = j
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            j = n if j < 0 else j
            seg = text[i:j + 2]
            out.append("".join("\n" if ch == "\n" else " " for ch in seg))
            i = j + 2
            continue
        if c in "\"'":
            q = c
            out.append(" ")
            i += 1
            while i < n:
                if text[i] == "\\":
                    out.append("  ")
                    i += 2
                    continue
                if text[i] == q:
                    out.append(" ")
                    i += 1
                    break
                out.append("\n" if text[i] == "\n" else " ")
                i += 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def find_function(text, name):
    """Return the body of the first top-level or method `name(...)`."""
    view = mask(text)
    pairs = _match_braces(view)
    depth, parent = _brace_info(view)
    for brace in sorted(pairs):
        d = depth[brace]
        if d != 0:
            if d != 1:
                continue
            par = parent.get(brace)
            if par is None or not re.match(
                    r"impl\s+(?:\w+\s+for\s+)?\w+", _split_header(view, par)):
                continue
        header = _split_header(view, brace)
        if not header or "=" in header:
            continue
        if not header.rstrip().endswith(")"):
            continue
        if re.match(r"^(if|for|while|switch|match|else|do|return|case)\b",
                    header):
            continue
        lp = header.rfind("(")
        m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", header[:lp])
        if not m or m.group(1) != name:
            continue
        return text[brace:pairs[brace] + 1]
    return None


def _match_braces(code):
    open_at = []
    pairs = {}
    for i, c in enumerate(code):
        if c == "{":
            open_at.append(i)
        elif c == "}":
            if open_at:
                pairs[open_at.pop()] = i
    return pairs


def _brace_info(code):
    depth = {}
    parent = {}
    stack = []
    for i, c in enumerate(code):
        if c == "{":
            depth[i] = len(stack)
            parent[i] = stack[-1] if stack else None
            stack.append(i)
        elif c == "}" and stack:
            stack.pop()
    return depth, parent


def _split_header(code, brace):
    j = brace - 1
    while j >= 0 and code[j] not in ";{}":
        j -= 1
    return code[j + 1:brace].strip()


def is_method(text, name):
    """True when `name` is defined inside an `impl` block."""
    view = mask(text)
    pairs = _match_braces(view)
    depth, parent = _brace_info(view)
    for brace in sorted(pairs):
        if depth[brace] != 0:
            continue
        header = _split_header(view, brace)
        if not header or "=" in header or not header.rstrip().endswith(")"):
            continue
        lp = header.rfind("(")
        m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", header[:lp])
        if m and m.group(1) == name:
            return False
    # method: a nested block whose parent header is an impl
    for brace in sorted(pairs):
        if depth[brace] == 0:
            continue
        par = parent.get(brace)
        if par is None:
            continue
        em = re.match(r"impl\s+(?:\w+\s+for\s+)?(\w+)",
                      _split_header(view, par))
        if not em:
            continue
        header = _split_header(view, brace)
        if not header or "=" in header or not header.rstrip().endswith(")"):
            continue
        lp = header.rfind("(")
        m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*$", header[:lp])
        if m and m.group(1) == name:
            return True
    return False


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

    mat_text = ltext2
    mat = find_function(mat_text, "lw_materialise")
    if mat is None:
        # B4 step 4 moves the cleanup planner into its own unit; the capacity
        # claim follows the function.
        cpath = os.path.join(root, CLEANUP)
        if os.path.isfile(cpath):
            mat_text = read(cpath)
            mat = find_function(mat_text, "lw_materialise")
    if mat is None:
        errs.append("capacity: `lw_materialise` is missing")
    else:
        sig = mat_text[mat_text.index("lw_materialise") + len("lw_materialise"):]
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
    if not re.search(r"import\s+lir::LowerSession\s*;", ltext):
        errs.append("session: Lower.h.ct must import `lir::LowerSession`")

    sess = struct_body(stext, "LowerSession")
    if sess is None:
        errs.append("session: `LowerSession` is missing")
    else:
        # R5-2: the fields are grouped into Lower* records; the shape check is
        # over the whole unit (the session still carries every field).
        for field in ("m", "l", "unit", "file", "func", "hard"):
            if not re.search(r"\b%s\b" % field, stext):
                errs.append("session: `LowerSession` must carry `%s`" % field)
        tables = {
            "hrefs": "ct_hoist_ref_table",
            "hoist": "ct_hoist_slot_table",
            "into": "ct_into_table",
            "own": "ct_own_table",
            "params": "ct_param_table",
            "closure": "ct_closure_table",
        }
        tbody = struct_body(stext, "LowerTables") or stext
        for field, table in tables.items():
            if not re.search(r"struct\s+%s\s*\*\s*%s\s*;"
                             % (table, field), tbody):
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
        if body is None and fn == "lw_session_new":
            # O7.3: the factory moved to Lower.h.ct so it can copy the
            # vptr prototype (a unit that imports every trait implementer).
            body = find_function(read(os.path.join(root, LOWER)), fn)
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


def unit_errors(root):
    """SH-126 B4 step 4: `Lower`'s responsibility units and their imports."""
    host_path = os.path.join(root, LOWER)
    host = read(host_path)
    errs = []
    for rel, main, exports, privates in UNITS:
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            # The first unit is the floor: without it nothing else is testable.
            if rel == LOWER_TYPES:
                errs.append("units: %s is missing" % rel)
            else:
                errs.append("units: %s is missing" % rel)
            continue
        ut = read(path)
        if not re.search(r"(?m)^pub struct %s\s*\{" % main, ut):
            errs.append("units: %s must declare its main type `pub struct %s`"
                        % (rel, main))
        for fn in exports + privates:
            if find_function(ut, fn) is None:
                errs.append("units: `%s` must be defined in %s" % (fn, rel))
                continue
            if not is_method(ut, fn):
                errs.append("units: `%s` must be a method on the unit's "
                            "type or a `ct_` companion (O7.3)" % fn)
            if find_function(host, fn) is not None:
                errs.append("units: the host still defines `%s`" % fn)
        if not re.search(r"import\s+lir::%s\s*;" % main, host):
            errs.append("units: Lower.h.ct must import `lir::%s`"
                        % main)
    return errs


def seam_errors(root):
    """SH-126 B4: the lowering units' recursion seam lives on the session.

    `CleanupPlanner` / `LowerExpr` sit below the statement walker, so the two
    recursion edges (a cleanup's defer/delete body, a match expression's arm
    block) go through `LowerSession` callbacks the host installs. A direct
    call would close an import cycle; deleting the indirection compiles only
    if the cycle is re-introduced, so the shape is read from the tree.
    """
    host = read(os.path.join(root, LOWER))
    spath = os.path.join(root, SESSION)
    if not os.path.isfile(spath):
        return ["seam: %s is missing" % SESSION]
    stext = read(spath)
    sess = struct_body(stext, "LowerSession")
    errs = []
    if sess is None:
        return ["seam: `LowerSession` is missing"]
    for field in ("cb_expr", "cb_block_stmt", "cb_match_arm"):
        if not re.search(r"\b%s\b" % field, stext):
            errs.append("seam: LowerSession must carry the `%s` callback"
                        % field)
    mat = find_function(host, "lw_materialise")
    if mat is None:
        cpath = os.path.join(root, CLEANUP)
        if os.path.isfile(cpath):
            mat = find_function(read(cpath), "lw_materialise")
    if mat is None:
        errs.append("seam: `lw_materialise` is missing")
    else:
        for field in ("cb_expr", "cb_block_stmt"):
            if ("(*w->hooks.%s)" % field not in mat
                    and "(*w->%s)" % field not in mat
                    and "(*self->hooks.%s)" % field not in mat):
                errs.append("seam: `lw_materialise` must reach the %s edge"
                            " through `(*w->%s)`" % (field, field))
    epath = os.path.join(root, LOWER_EXPR)
    etext = read(epath) if os.path.isfile(epath) else host
    if ("(*w->hooks.cb_match_arm)" not in etext
            and "(*w->cb_match_arm)" not in etext
            and "(*self->hooks.cb_match_arm)" not in etext):
        errs.append("seam: `lw_expr_body` must reach the match-arm block"
                    " through `(*w->cb_match_arm)`")
    if "lw_match_arm_block(" in etext.replace(
            "(*w->hooks.cb_match_arm)", "").replace(
            "(*self->hooks.cb_match_arm)", ""):
        errs.append("seam: `lw_expr_body` still calls `lw_match_arm_block`"
                    " directly")
    for field in ("cb_expr", "cb_block_stmt", "cb_match_arm"):
        if "w->hooks.%s = " % field not in host and "w->%s = " % field not in host:
            errs.append("seam: the host must install `%s` after"
                        " `lw_session_new`" % field)
    return errs


def own_s10_errors(root):
    """SH-126 B4 OwnershipPlanner S10: the vocabularies are C data blocks."""
    opath = os.path.join(root, OWNERSHIP)
    if not os.path.isfile(opath):
        return []
    ot = read(opath)
    errs = []
    if "g_scalar_types[]" not in ot:
        errs.append("s10: the scalar-type rows are missing"
                    " (`g_scalar_types[]`)")
    body = find_function(ot, "sb_scalar_text")
    if body is not None:
        if "g_scalar_types[i]" not in body:
            errs.append("s10: `sb_scalar_text` must query the scalar rows")
        if re.search(r"\bn\s*==\s*\d", body):
            errs.append("s10: `sb_scalar_text` still spells the type"
                        " comparisons out")
    if "g_life_prefixes[]" not in ot:
        errs.append("s10: the lifecycle-prefix rows are missing"
                    " (`g_life_prefixes[]`)")
    if find_function(ot, "sb_life_prefix_base") is None:
        errs.append("s10: `sb_life_prefix_base` is missing")
    body = find_function(ot, "sb_life_prefix_text")
    if body is not None and '"Vec_"' in body:
        errs.append("s10: `sb_life_prefix_text` still spells the prefix"
                    " chain out")
    # O3 / S10: the `StrRetain` parallel arrays are row records in `Vec`s,
    # not fixed arrays cut at 256 / 128 / 512.
    old_arrays = [
        "name[256]", "type[256]", "own[256]", "adrop[256]", "blk[256]",
        "bkind[256]", "fpath[128]", "fowner[128]", "fdepth[128]",
        "fmaybe[128]", "lname[512]", "ltype[512]", "lparam[512]",
        "lstatic[512]", "lblk[256]",
    ]
    for arr in old_arrays:
        if arr in ot:
            errs.append("s10: the fixed row array `%s` is back; the state is"
                        " `Vec<row>` now" % arr)
    for row in ("sb_live_row", "sb_block_row", "sb_field_row",
                "sb_local_row"):
        if "Vec<struct %s>" % row not in ot:
            errs.append("s10: the `%s` rows must be a `Vec<struct %s>`"
                        % (row, row))
    if not re.search(r"(?m)^pub struct (?:OwnershipPlanner|ct_OwnPlanner|OwnPlanner)\s*\{[^}]*void\s*\*\s*rows", ot, re.S):
        errs.append("s10: `OwnershipPlanner` must hold the private rows"
                    " (`void *rows`)")
    body = find_function(ot, "own_decide")
    if body is None:
        errs.append("s10: `own_decide` is missing")
    elif "OWN_CTX_RETURN" not in body or "ret_move" not in body:
        errs.append("s10: `own_decide` must decide the disposition and"
                    " publish the move row")
    for arm in ("OWN_NONE", "OWN_RETAIN", "OWN_MOVE", "OWN_RELEASE"):
        if arm + "()" not in ot:
            errs.append("s10: the `OwnDecision` arm `%s()` is missing" % arm)
    return errs


def own_errors(root):
    """SH-126 B4: the emitter's ownership planner is its own unit.

    `EmitExpr` held the `StrRetain`/`g_sb` state and the retain / release /
    move decisions inline. They are the planner now: one state, one decision
    surface, no call back into the printing units. A re-inlined `sb_*` rule or
    a state left in `EmitExpr` compiles and prints the same C, so the shape is
    read from the tree.
    """
    opath = os.path.join(root, OWNERSHIP)
    if not os.path.isfile(opath):
        return ["own: %s is missing" % OWNERSHIP]
    ot = read(opath)
    host = read(os.path.join(root, "selfhost", "ct-ast", "emit",
                             "EmitWriters.h.ct"))
    errs = []
    if not re.search(r"(?m)^pub struct (?:OwnershipPlanner|ct_OwnPlanner|OwnPlanner)\s*\{",
                     ot):
        errs.append("own: OwnershipPlanner.h.ct must declare its main type")
    if not re.search(r"(?m)^struct StrRetain\s*\{", ot):
        errs.append("own: the ownership state (`struct StrRetain`) must"
                    " live in the planner unit")
    if re.search(r"(?m)^pub struct StrRetain", ot):
        errs.append("own: `StrRetain` is the planner's private state, not"
                    " an exported type")
    if re.search(r"\bg_sb\b", ot):
        errs.append("own: `g_sb` must be gone; the planner owns the state")
    if re.search(r"\bg_sb\b", host):
        errs.append("own: `EmitExpr` must not name `g_sb`")
    if re.search(r"(?m)^(?:pub|static) struct StrRetain", host):
        errs.append("own: `EmitExpr` still declares the ownership state")
    if find_function(ot, "own_decide") is None:
        errs.append("own: `own_decide` must be the single decision entry")
    for fn in OWNERSHIP_PUB + OWNERSHIP_PRIVATE:
        if find_function(ot, fn) is None:
            errs.append("own: `%s` must be defined in OwnershipPlanner.h.ct"
                        % fn)
            continue
        # REF-3c O7.2: the entry is a `pub static` method (or a member of the
        # recursive `OwnRec` trait).  The fixture shape keeps plain free
        # definitions, so both spellings are accepted here; the placement
        # rule is the "defined in this unit" check above.
        if not re.search(r"(?m)^\s*(?:(?:pub|static)\s+)+[^\n]*\b%s\s*\("
                         % re.escape(fn), ot) \
           and not re.search(r"(?m)^\s+(?:int|const char \s*\*)\s+"
                             r"[^\n]*\b%s\s*\(" % re.escape(fn), ot):
            errs.append("own: `%s` must be defined in OwnershipPlanner.h.ct"
                        % fn)
        if find_function(host, fn) is not None:
            errs.append("own: `EmitExpr` still defines `%s`" % fn)
    for rel in OWNERSHIP_IMPORTERS:
        path = os.path.join(root, rel)
        if not os.path.isfile(path):
            continue
        if not re.search(r"import\s+semantics::OwnershipPlanner\s*;",
                         read(path)):
            errs.append("own: %s must import `semantics::OwnershipPlanner`"
                        % rel)
    return errs


def s10_errors(root):
    """SH-126 B4 LowerTypes S10: one data row per owning-spelling rule."""
    path = os.path.join(root, LOWER_TYPES)
    if not os.path.isfile(path):
        return []
    ut = read(path)
    errs = []
    # every C spelling the owning decision classifies is one row, not a chain
    # of `strstr` probes repeated in two predicates.
    if "g_lw_container_prefixes[]" not in ut:
        errs.append("s10: the container-prefix rows are missing"
                    " (`g_lw_container_prefixes[]`)")
    else:
        for pre in ("Vec_", "Map_", "Box_", "Option_", "Result_"):
            if '"%s"' % pre not in ut:
                errs.append("s10: the container row `%s` is missing" % pre)
    body = find_function(ut, "lw_spelling_container")
    if body is None:
        errs.append("s10: `lw_spelling_container` is missing")
    elif "lw_container_prefix(" not in body:
        errs.append("s10: `lw_spelling_container` must query the rows"
                    " (`lw_container_prefix`)")
    body = find_function(ut, "lw_adt_owns")
    if body is None:
        errs.append("s10: `lw_adt_owns` is missing")
    elif "lw_container_prefix(" not in body:
        errs.append("s10: `lw_adt_owns` still spells the prefix chain out")
    # the two owning-type spellings share one row block
    if "g_lw_own_types[]" not in ut:
        errs.append("s10: the owning-type rows are missing"
                    " (`g_lw_own_types[]`)")
    body = find_function(ut, "lw_is_string_value")
    if body is None:
        errs.append("s10: `lw_is_string_value` is missing")
    elif "lw_own_type_index(" not in body:
        errs.append("s10: `lw_is_string_value` must query the owning-type"
                    " rows (`lw_own_type_index`)")
    body = find_function(ut, "lw_own_prefix")
    if body is None:
        errs.append("s10: `lw_own_prefix` is missing")
    elif "g_lw_own_types[" not in body:
        errs.append("s10: `lw_own_prefix` must read the owning-type rows")
    # CleanupPlanner S10: the scope chain is a `Vec<int>`, not a fixed
    # `int chain[LX_MAX_CHAIN]` that aborts at the bound.
    cpath = os.path.join(root, CLEANUP)
    if os.path.isfile(cpath):
        ct = read(cpath)
        if "LX_MAX_CHAIN" in ct:
            errs.append("s10: CleanupPlanner must not keep the"
                        " `LX_MAX_CHAIN` row bound")
        body = find_function(ct, "lw_chain")
        if body is None:
            errs.append("s10: `lw_chain` is missing")
        elif "Vec<int> *out" not in ct[ct.index("lw_chain"):ct.index("lw_chain") + 240]:
            errs.append("s10: `lw_chain` must fill a `Vec<int> *out`")
        mat = find_function(ct, "lw_materialise")
        if mat is None:
            errs.append("s10: `lw_materialise` is missing")
        elif "Vec<int> *chain" not in ct[
                ct.index("lw_materialise"):ct.index("lw_materialise") + 260]:
            errs.append("s10: `lw_materialise` must take a `Vec<int> *chain`")
        if "chain.release()" not in ct:
            errs.append("s10: the chain vectors must be released by their"
                        " owners (`chain.release()`)")
    # LowerExpr S10: the match-condition text is one value object, not three
    # loose locals + a caller-owned grow-retry helper.
    host = read(os.path.join(root, LOWER))
    epath = os.path.join(root, LOWER_EXPR)
    if os.path.isfile(epath):
        et = read(epath)
        if not re.search(r"(?m)^pub struct ct_cond_text\s*\{", et):
            errs.append("s10: `pub struct ct_cond_text` is missing")
        for fn in ("lw_conds_init", "lw_conds_append", "lw_conds_take",
                   "lw_conds_free"):
            if find_function(et, fn) is None:
                errs.append("s10: `%s` is missing" % fn)
        if "lw_conds_put" in et or "lw_conds_put" in host:
            errs.append("s10: `lw_conds_put` must be replaced by the"
                        " `ct_cond_text` object")
        if "lw_conds_take(" not in et:
            errs.append("s10: `lw_expr_body` must take the condition text"
                        " through `lw_conds_take`")
        body = find_function(host, "lw_stmt_match")
        if body is None:
            spath = os.path.join(root, LOWER_STMT)
            if os.path.isfile(spath):
                body = find_function(read(spath), "lw_stmt_match")
        if body is not None and "lw_conds_take(" not in body:
            errs.append("s10: `lw_stmt_match` must take the condition text"
                        " through `lw_conds_take`")
    # LowerStmt S10: the generated vptr name/type spellings are interned
    # strings, not fixed buffers filled by `snprintf`.
    spath = os.path.join(root, LOWER_STMT)
    if os.path.isfile(spath):
        st = read(spath)
        for bad in ("snprintf(base", "snprintf(recv"):
            if bad in st:
                errs.append("s10: LowerStmt still builds a name into a fixed"
                            " buffer (`%s`)" % bad)
        if 'ct_internf("(*%s)"' not in st:
            errs.append("s10: the receiver spelling must be"
                        " `ct_internf(\"(*%s)\", ...)`")
        if 'ct_internf(\n                        "%s[_ct_i]"' not in st:
            errs.append("s10: the loop receiver spelling must be"
                        " `ct_internf(\"%s[_ct_i]\", ...)`")
        if "source::InternNs::intern_len(tag, bl)" not in st:
            errs.append("s10: the vptr base tag must be"
                        " `source::InternNs::intern_len(tag, bl)`")
    return errs


def check(root):
    return (row_errors(root) + session_errors(root) + unit_errors(root)
            + seam_errors(root) + s10_errors(root) + own_errors(root)
            + own_s10_errors(root))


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
              "    struct ct_closure_table *closure;\n"
              "    int (*cb_expr)(struct LowerSession *, int);\n"
              "    int (*cb_block_stmt)(struct LowerSession *, int, int, int);\n"
              "    int (*cb_match_arm)(struct LowerSession *, int, int, int,"
              " int, int, int);\n")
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
    lower = """import lir::LowerSession;
import lir::LowerTypes;
import lir::CleanupPlanner;
import lir::LowerExpr;
import lir::LowerStmt;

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
    w->cb_expr = lw_cb_expr;
    w->cb_block_stmt = lw_cb_block_stmt;
    w->cb_match_arm = lw_cb_match_arm;
    l->lower = 0;
}

"""
    lmodule = "pub struct LModule {\n    void *lower;\n}\n"
    special = {
        "lw_spelling_container":
            "pub int lw_spelling_container(const char *sp)\n{\n"
            "    return lw_container_prefix(sp);\n}\n",
        "lw_adt_owns":
            "pub int lw_adt_owns(struct LowerSession *w, const char *tag,"
            " int depth)\n{\n    (void)w;\n    (void)depth;\n"
            "    return lw_container_prefix(tag);\n}\n",
        "lw_is_string_value":
            "pub int lw_is_string_value(const char *sp)\n{\n"
            "    return lw_own_type_index(sp, 0);\n}\n",
        "lw_own_prefix":
            "pub const char *lw_own_prefix(struct LowerSession *w,"
            " const char *sp, int kind)\n{\n    (void)w;\n    (void)sp;\n"
            "    return g_lw_own_types[kind > 0 ? 0 : 0].prefix;\n}\n",
    }
    stubs = []
    for fn in LOWER_TYPES_ALL:
        if fn in special:
            stubs.append(special[fn])
            continue
        kind = "pub" if fn in LOWER_TYPES_PUB else "static"
        stubs.append("%s int %s(struct LowerSession *w)\n{\n    (void)w;\n"
                     "    return 0;\n}\n" % (kind, fn))
    tables = (
        "struct ct_lw_container_prefix {\n    const char *prefix;\n}\n\n"
        "static const struct ct_lw_container_prefix"
        " g_lw_container_prefixes[] = {\n"
        "    { \"Vec_\" },\n    { \"Map_\" },\n    { \"Box_\" },\n"
        "    { \"Option_\" },\n    { \"Result_\" },\n    { 0 }\n}\n\n"
        "struct ct_lw_own_type {\n    const char *type;\n"
        "    const char *prefix;\n}\n\n"
        "static const struct ct_lw_own_type g_lw_own_types[] = {\n"
        "    { \"String\", \"String\" },\n"
        "    { \"U16String\", \"U16String\" },\n    { 0, 0 }\n}\n\n"
        "static int lw_container_prefix(const char *sp)\n{\n    int i;\n\n"
        "    if (!sp) return 0;\n"
        "    for (i = 0; g_lw_container_prefixes[i].prefix; i++)\n"
        "        if (strstr(sp, g_lw_container_prefixes[i].prefix))"
        " return 1;\n    return 0;\n}\n\n"
        "static int lw_own_type_index(const char *b, int n)\n{\n"
        "    int i;\n\n"
        "    for (i = 0; g_lw_own_types[i].type; i++) {\n"
        "        int len = (int)strlen(g_lw_own_types[i].type);\n"
        "        if (n == len && strncmp(b, g_lw_own_types[i].type,"
        " (size_t)n) == 0) return i + 1;\n    }\n    return 0;\n}\n")
    unit = ("pub struct LowerTypes {\n    int unused;\n}\n\n" + tables + "\n"
            + "\n".join(stubs))
    cstubs = []
    for fn in CLEANUP_ALL:
        if fn == "lw_materialise":
            cstubs.append(
                "static int lw_materialise(struct LowerSession *w,"
                " Vec<int> *chain,\n                          int edge,"
                " int line, int col, int all,\n"
                "                          int parent_block,"
                " Vec<int> *out)\n{\n    (void)chain; (void)edge;"
                " (void)line;\n    (void)col; (void)all; (void)parent_block;\n"
                "    (void)(*w->cb_expr)(w, 0);\n"
                "    (void)(*w->cb_block_stmt)(w, 0, 0, 0);\n"
                "    if (chain.len() > 0) chain.release();\n"
                "    (void)out;\n    return 0;\n}\n")
            continue
        if fn == "lw_chain":
            cstubs.append(
                "static int lw_chain(struct LowerSession *w, int scope,"
                " int stop_scope,\n                    int stop_kind,"
                " Vec<int> *out)\n{\n    (void)w; (void)scope;"
                " (void)stop_scope; (void)stop_kind;\n"
                "    if (out->push(scope) == 0) return -1;\n"
                "    return 0;\n}\n")
            continue
        kind = "pub" if fn in CLEANUP_PUB else "static"
        cstubs.append("%s int %s(struct LowerSession *w)\n{\n    (void)w;\n"
                      "    return 0;\n}\n" % (kind, fn))
    cleanup = ("pub struct CleanupPlanner {\n    int unused;\n}\n\n"
               + "\n".join(cstubs))
    estubs = []
    for fn in LOWER_EXPR_ALL:
        if fn == "lw_expr_body":
            estubs.append(
                "static int lw_expr_body(struct LowerSession *w, int teid)\n"
                "{\n    (void)teid;\n"
                "    (void)lw_conds_take(0);\n"
                "    return (*w->cb_match_arm)(w, 0, 0, 1, 0, 0, 0);\n}\n")
            continue
        if fn == "lw_conds_init":
            estubs.append("pub void lw_conds_init(struct ct_cond_text *c)\n"
                          "{\n    (void)c;\n}\n")
            continue
        if fn == "lw_conds_append":
            estubs.append("pub int lw_conds_append(struct ct_cond_text *c,"
                          " const char *s)\n{\n    (void)c; (void)s;\n"
                          "    return 0;\n}\n")
            continue
        if fn == "lw_conds_take":
            estubs.append("pub const char *lw_conds_take(struct ct_cond_text"
                          " *c)\n{\n    (void)c;\n    return \"\";\n}\n")
            continue
        if fn == "lw_conds_free":
            estubs.append("pub void lw_conds_free(struct ct_cond_text *c)\n"
                          "{\n    (void)c;\n}\n")
            continue
        kind = "pub" if fn in LOWER_EXPR_PUB else "static"
        estubs.append("%s int %s(struct LowerSession *w)\n{\n    (void)w;\n"
                      "    return 0;\n}\n" % (kind, fn))
    cond = ("pub struct ct_cond_text {\n    char *buf;\n    int len;\n"
            "    int cap;\n}\n\n")
    expr = ("pub struct LowerExpr {\n    int unused;\n}\n\n" + cond
            + "\n".join(estubs))
    sstubs = []
    for fn in LOWER_STMT_ALL:
        if fn == "lw_stmt_decl":
            sstubs.append(
                "static int lw_stmt_decl(struct LowerSession *w, int tsid)\n"
                "{\n    const char *base, *recv;\n    int bl = 0;\n"
                "    (void)w; (void)tsid;\n"
                "    base = source::InternNs::intern_len(tag, bl);\n"
                "    recv = ct_internf(\"(*%s)\", \"x\");\n"
                "    (void)ct_internf(\n                        "
                "\"%s[_ct_i]\", \"x\");\n"
                "    (void)base; (void)recv;\n    return 0;\n}\n")
            continue
        if fn == "lw_stmt_match":
            sstubs.append(
                "static int lw_stmt_match(struct LowerSession *w, int tsid)\n"
                "{\n    struct ct_cond_text cacc;\n    (void)w; (void)tsid;\n"
                "    (void)lw_conds_take(&cacc);\n    return 0;\n}\n")
            continue
        kind = "pub" if fn in LOWER_STMT_PUB else "static"
        sstubs.append("%s int %s(struct LowerSession *w)\n{\n    (void)w;\n"
                      "    return 0;\n}\n" % (kind, fn))
    stmt = ("pub struct LowerStmt {\n    int unused;\n}\n\n"
            + "\n".join(sstubs))
    return {LOWER: lower, SESSION: session, LMODULE_TYPES: lmodule,
            LOWER_TYPES: unit, CLEANUP: cleanup, LOWER_EXPR: expr,
            LOWER_STMT: stmt}


def emit_fixture_files():
    stubs = []
    for fn in OWNERSHIP_PUB + OWNERSHIP_PRIVATE:
        if fn == "sb_life_prefix_text":
            stubs.append(
                "pub const char *sb_life_prefix_text(struct Emitter *self,"
                " const char *type)\n{\n    (void)self;\n"
                "    if (sb_life_prefix_base(self, type)) return type;\n"
                "    return 0;\n}\n")
            continue
        if fn == "sb_scalar_text":
            continue
        kind = "pub" if fn in OWNERSHIP_PUB else "static"
        stubs.append("%s int %s(struct Emitter *self)\n{\n    (void)self;\n"
                     "    return 0;\n}\n" % (kind, fn))
    state = ("pub struct OwnershipPlanner {\n    void *rows;\n    int"
             " decision;\n    int ret_move;\n}\n\n"
             "struct StrRetain {\n"
             "    Vec<struct sb_live_row> live;\n"
             "    Vec<struct sb_block_row> blocks;\n"
             "    Vec<struct sb_field_row> fields;\n"
             "    Vec<struct sb_local_row> locals;\n}\n\n"
             "struct sb_live_row { int own; };\n"
             "struct sb_block_row { int blk; };\n"
             "struct sb_field_row { int owner; };\n"
             "struct sb_local_row { int param; };\n\n"
             "static struct StrRetain g_own_rows;\n\n"
             "typedef int Vec;\n\n")
    tables = ("static const char *g_scalar_types[] = { \"int\", 0 };\n\n"
              "static int sb_scalar_text(const char *t)\n{\n    int i;\n"
              "    for (i = 0; g_scalar_types[i]; i++)\n"
              "        if (strcmp(g_scalar_types[i], t) == 0) return 1;\n"
              "    return 0;\n}\n\n"
              "static const char *g_life_prefixes[] = { \"Vec_\", 0 };\n\n"
              "static int sb_life_prefix_base(const char *b)\n{\n"
              "    int i;\n"
              "    for (i = 0; g_life_prefixes[i]; i++)\n"
              "        if (strncmp(b, g_life_prefixes[i], 4) == 0) return 1;\n"
              "    return 0;\n}\n\n")
    decision = ("pub enum OwnDecision {\n    OWN_NONE(),\n"
                "    OWN_RETAIN(),\n    OWN_MOVE(),\n"
                "    OWN_RELEASE(),\n}\n\n"
                "#define OWN_CTX_RETURN 1\n\n"
                "pub int own_decide(struct OwnershipPlanner *op, int node,"
                " int ctx)\n{\n    (void)node;\n"
                "    if (ctx != OWN_CTX_RETURN) return 0;\n"
                "    op->decision = 0;\n    op->ret_move = -1;\n"
                "    return op->decision;\n}\n\n"
                "pub int own_move_index(struct OwnershipPlanner *op)\n"
                "{\n    return op->ret_move;\n}\n")
    own = (state + decision + tables + "\n".join(stubs))
    emit_expr = ("import semantics::OwnershipPlanner;\n\n"
                 "pub struct EmitWriters {\n    int unused;\n}\n\n"
                 "pub int em_node_if(struct Emitter *self)\n{\n"
                 "    (void)self;\n    return sb_begin(self, \"\", \"\");\n}\n")
    importer = "import semantics::OwnershipPlanner;\n"
    return {"selfhost/ct-ast/semantics/OwnershipPlanner.h.ct": own,
            "selfhost/ct-ast/emit/EmitWriters.h.ct": emit_expr,
            "selfhost/ct-ast/emit/ShellWriter.h.ct": importer,
            "selfhost/ct-ast/emit/EmitDecl.h.ct": importer,
            "selfhost/ct-ast/emit/Emitter.h.ct": importer}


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

    real_units = (LOWER, SESSION, LMODULE_TYPES, LOWER_TYPES, CLEANUP,
                  LOWER_EXPR, LOWER_STMT)

    def copy_real_units(root):
        for rel in real_units:
            dst = os.path.join(root, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(os.path.join(REPO, rel), dst)

    def expect_unit(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            copy_real_units(root)
            if make:
                make(root)
            errs = unit_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def append_file(rel, text):
        def make(root):
            path = os.path.join(root, rel)
            with open(path, "a", encoding="utf-8") as fh:
                fh.write(text)
        return make

    def drop_file(rel):
        def make(root):
            os.remove(os.path.join(root, rel))
        return make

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
                               "import lir::LowerSession;\n", ""),
                   True)

    expect_unit("a clean unit split is green", None, False)
    expect_unit("a missing responsibility unit is red",
                drop_file(LOWER_TYPES), True)
    expect_unit("a helper left in the host is red",
                append_file(LOWER, "\nimpl LowerSession {\n"
                                   "    pub int lw_type(int t)\n{\n"
                                   "    return 0;\n}\n}\n"), True)
    expect_unit("a removed outside entry is red",
                mutate_file(LOWER_TYPES, "pub int lw_type(",
                            "pub int lw_type_gone("), True)

    expect_unit("a missing unit import is red",
                mutate_file(LOWER, "import lir::LowerTypes;\n", ""),
                True)

    def expect_s10(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, sess)
            if make:
                make(root)
            errs = s10_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def expect_seam(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, sess)
            if make:
                make(root)
            errs = seam_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    def expect_own(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, emit_fixture_files())
            if make:
                make(root)
            errs = own_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    expect_own("a clean ownership planner is green", None, False)
    expect_own("a missing planner unit is red",
               drop_file("selfhost/ct-ast/semantics/OwnershipPlanner.h.ct"),
               True)
    expect_own("a state left in EmitExpr is red",
               mutate_file("selfhost/ct-ast/emit/EmitWriters.h.ct",
                           "pub struct EmitWriters {",
                           "pub struct StrRetain { int n; };\n"
                           "pub struct EmitExpr {"), True)
    expect_own("an uninstalled planner import is red",
               mutate_file("selfhost/ct-ast/emit/ShellWriter.h.ct",
                           "import semantics::OwnershipPlanner;\n", ""),
               True)

    def expect_own_s10(name, make, want_errors):
        with tempfile.TemporaryDirectory() as root:
            write_tree(root, emit_fixture_files())
            if make:
                make(root)
            errs = own_s10_errors(root)
            if want_errors and not errs:
                fails.append("%s: expected a failure, got green" % name)
            if not want_errors and errs:
                fails.append("%s: expected green, got %s" % (name, errs[0]))

    expect_own_s10("a clean planner S10 is green", None, False)
    expect_own_s10("a dropped scalar row block is red",
                   mutate_file("selfhost/ct-ast/semantics/"
                               "OwnershipPlanner.h.ct",
                               "g_scalar_types[]", "x"), True)
    expect_own_s10("a re-inlined lifecycle prefix is red",
                   mutate_file("selfhost/ct-ast/semantics/"
                               "OwnershipPlanner.h.ct",
                               "if (sb_life_prefix_base(self, type))",
                               "if (strncmp(type, \"Vec_\", 4) == 0)"), True)
    expect_own_s10("a re-added fixed StrRetain array is red",
                   mutate_file("selfhost/ct-ast/semantics/"
                               "OwnershipPlanner.h.ct",
                               "Vec<struct sb_live_row> live;",
                               "const char *name[256];"), True)
    expect_own_s10("a missing own_decide is red",
                   mutate_file("selfhost/ct-ast/semantics/"
                               "OwnershipPlanner.h.ct",
                               "pub int own_decide(", "pub int own_gone("),
                   True)

    expect_seam("a clean recursion seam is green", None, False)
    expect_seam("a session without the expr hook is red",
                mutate_file(SESSION, "    int (*cb_expr)(struct LowerSession *,"
                            " int);\n", ""), True)
    expect_seam("a direct match-arm call is red",
                mutate_file(LOWER_EXPR, "(*w->cb_match_arm)(w, 0, 0, 1, 0, 0, 0)",
                            "lw_match_arm_block(w, 0, 0, 1, 0, 0, 0)"), True)
    expect_seam("an uninstalled seam is red",
                mutate_file(LOWER, "    w->cb_expr = lw_cb_expr;\n", ""), True)

    expect_s10("a clean S10 row split is green", None, False)
    expect_s10("a dropped container row block is red",
               mutate_file(LOWER_TYPES, "g_lw_container_prefixes[]", "x"), True)
    expect_s10("a re-inlined prefix chain is red",
               mutate_file(LOWER_TYPES, "return lw_container_prefix(sp);",
                           "return strstr(sp, \"Vec_\") != 0;"), True)
    expect_s10("a dropped owning-type row block is red",
               mutate_file(LOWER_TYPES, "g_lw_own_types[]", "x"), True)
    expect_s10("a re-added cleanup chain bound is red",
               mutate_file(CLEANUP, "Vec<int> *out",
                           "int *out, int LX_MAX_CHAIN"), True)
    expect_s10("a non-vector materialise is red",
               mutate_file(CLEANUP, "Vec<int> *chain",
                           "int *chain, int nchain"), True)
    expect_s10("a dropped condition object is red",
               mutate_file(LOWER_EXPR, "pub struct ct_cond_text {", "x {"),
               True)
    expect_s10("a re-added fixed-buffer base is red",
               mutate_file(LOWER_STMT, "source::InternNs::intern_len(tag, bl)",
                           "snprintf(base, 512, \"%s\", tag)"), True)
    expect_s10("a re-added fixed-buffer receiver is red",
               mutate_file(LOWER_STMT, 'ct_internf("(*%s)"',
                           "snprintf(recv, 1024, (*%s)"), True)
    expect_s10("a re-added conds_put helper is red",
               mutate_file(LOWER_EXPR, "pub void lw_conds_init",
                           "pub int lw_conds_put(char **b, int *l);\n"
                           "pub void lw_conds_init"), True)

    if fails:
        for f in fails:
            print("FAIL: %s" % f, file=sys.stderr)
        print("lower_layout_check: FAIL (%d selftest case(s))" % len(fails),
              file=sys.stderr)
        return 1
    print("lower_layout_check: selftest OK (5 row + 4 session + 4 unit"
          " + 3 own + 4 own S10 + 3 seam + 9 lower S10 negatives red,"
          " 7 clean copies green)")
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
        print("lower_layout_check: OK (6 row tables, LowerTypes unit,"
              " no fixed-bound refusal)")
        return 0
    ap.print_usage()
    return 2


if __name__ == "__main__":
    sys.exit(main())
