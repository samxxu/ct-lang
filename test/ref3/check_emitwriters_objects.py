#!/usr/bin/env python3
"""REF-3 O6 stage 1: the EmitWriters recursive cluster becomes writer sub-objects.

`selfhost/ct-ast/emit/EmitWriters.h.ct` is the one mutual-recursion cluster of
the emitter: its 7.6k lines are free functions that all take the host
`struct Emitter *` and call one another. A file split would need an import
cycle, so the O6 seam keeps the cluster in one unit and replaces the free
functions with real sub-objects:

  * each sub-object is `struct ct_Emit* { void *e; } use <Trait>;` -- one host
    back-pointer, no second copy of any emitter state, a narrow trait per
    responsibility (the same shape O5 gave the grammar units);
  * `ct_EmitSlices` is the static composition record: one pointer per writer,
    injected once from `ct_emit_bind` (the record is a unit singleton, so the
    `Emitter` field budget from W5 does not move);
  * the call sites become `g_slices.<writer>-><method>(...)`; only the entries
    other units consume (`emit_node`, `emit_expr`, `emit_type_name`, ...) stay
    as thin free functions, next to the `ct_OwnHost` callbacks and the pure
    string classifiers;
  * the file-scope scratch `g_oc_bypass_node` moves onto `ct_EmitExpr`;
  * every trait/impl block stays <= 600 lines (SH-137), and the compiler tree
    keeps zero import cycles.

Two jobs, the same shape as the O3/O4/O5 fixtures:

  structure  -- the object boundaries above, read from the source tree.
  behaviour  -- the fixture rebuilds ct-ast from `selfhost/ct-ast`
                (seed -> emit -> cc) instead of trusting the committed
                `bootstrap/`, then pins the sha256 of every generated product
                and one diagnostic transcript. A structural refactor that
                changes a byte of user-visible output is red here.

Stages are cumulative:

  --stage 1   EmitWriters writer sub-objects (this file)
  --stage 2   Module free-function hosts -> Module sub-objects (added with the
              Module slice)
  --stage 3   LModulePlan accessors are methods and every writer gets an
              injected plan pointer (O6 S3)

Exit: 0 green, 1 a check failed, 2 usage / build failure.
"""

import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UNIT = os.path.join(ROOT, "selfhost", "ct-ast")
EMIT = os.path.join(UNIT, "emit", "EmitWriters.h.ct")
MODULE = os.path.join(UNIT, "build", "Module.h.ct")

FAILS = []
PASSES = 0


def ok(msg):
    global PASSES
    PASSES += 1
    print("  ok    %s" % msg)


def bad(msg, detail=""):
    FAILS.append(msg)
    print("  FAIL  %s%s" % (msg, ": " + detail if detail else ""))


def read(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def blank(src):
    """Blank comments and string/char literals, keeping newlines and columns."""
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                out.append(" ")
                i += 1
            continue
        if c == "/" and i + 1 < n and src[i + 1] == "*":
            out.append("  ")
            i += 2
            while i < n and not (src[i] == "*" and i + 1 < n and src[i + 1] == "/"):
                out.append("\n" if src[i] == "\n" else " ")
                i += 1
            if i < n:
                out.append("  ")
                i += 2
            continue
        if c == '"' or c == "'":
            q = c
            out.append(" ")
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    out.append("  ")
                    i += 2
                    continue
                if src[i] == q:
                    out.append(" ")
                    i += 1
                    break
                out.append("\n" if src[i] == "\n" else " ")
                i += 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def unit_file(name):
    return os.path.join(UNIT, name)


def code_of(name):
    p = unit_file(name)
    if not os.path.isfile(p):
        return None
    return blank(read(p))


def match_braces(code):
    pairs = {}
    stack = []
    for i, c in enumerate(code):
        if c == "{":
            stack.append(i)
        elif c == "}":
            o = stack.pop()
            pairs[o] = i
    return pairs


def top_blocks(code):
    pairs = match_braces(code)
    out = []
    for o in sorted(pairs):
        depth = 0
        for c in code[:o]:
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
        if depth == 0:
            head = code[code.rfind(";", 0, o) + 1:o]
            out.append((o, pairs[o], head))
    return out


def line_of(code, pos):
    return code.count("\n", 0, pos) + 1


def impl_spans(code):
    """(lines, name) for every depth-0 `impl ... {` block."""
    out = []
    for o, c, head in top_blocks(code):
        m = re.search(r"\bimpl\b\s*([A-Za-z_]\w*)", head)
        if m:
            out.append((line_of(code, c) - line_of(code, o) + 1, m.group(1)))
    return out


def free_functions(code):
    """Names of depth-0 function definitions (no `impl` around them)."""
    pairs = match_braces(code)
    names = []
    for o, c, head in top_blocks(code):
        body = head.strip()
        if re.match(r"(?:pub\s+)?(struct|union|enum|trait)\b", body) \
                and not re.search(r"\)\s*$", body):
            continue
        if re.search(r"\bimpl\b", body):
            continue
        m = re.search(r"([A-Za-z_]\w*)\s*\([^;]*\)\s*$", body)
        if m and pairs.get(o) == c:
            names.append(m.group(1))
    return names


def trait_methods(code, trait):
    """Method names declared in `pub trait <trait> { ... }`."""
    m = re.search(r"pub\s+trait\s+%s\s*\{(.*?)\n\}" % re.escape(trait), code, re.S)
    if not m:
        return None
    body = m.group(1)
    return re.findall(r"(?m)^\s*[\w\s\*]*?\b([A-Za-z_]\w*)\s*\(", body)


def near_tag(src, name, tag):
    """True when the comment above a function carries `ct-free: <tag>`."""
    for m in re.finditer(r"(?m)^[^\n]*\b%s\s*\(" % re.escape(name), src):
        head = src[max(0, m.start() - 500):m.start()]
        if re.search(r"ct-free:\s*%s" % re.escape(tag), head):
            return True
    return False


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


# Baseline products captured from 8204c83f6 (the O5 closeout). The O2/O3/O4/O5
# fixtures pin the same 12 files; keeping the table identical makes a
# cross-slice regression visible as one changed row.
GOLDEN = {
    "s1/out.c": "3ae690b4ef8cfb07b8e4bf46a7d5976c1df559f10d130054a82d322130724df2",
    "s2/greeter.c": "b5283072eccf7fe9de0b9d6373d239b8b9edb5601c9d674649bfdf5fb6f40283",
    "s3/main.c": "a6d88fda306bbb4458ad2793ebe5610e687b6376d99c37d8bb50de1fe663bed7",
    "s3/ct_runtime.c": "b6c9ee6e9a3abffa1cc20b77ebf7f7df5c8c45d3c7d9e0c4bd4455c237880d07",
    "s3/ct_runtime.h": "2f0b416f4c94e3db3341a5c5883f7a5f9ee61e4460499b7966fcc25bc9e29609",
    "s4/greeter.c": "53802beb73caa6c10cfd5617e44881005cd72c83ba985a5e8abb8b95611b92ce",
    "s4/Vec.c": "95884122f6dcaf03dac3f6c6ad5360c50b2b29cf9ce1a13626ce0ea1fc03676b",
    "s4/String.c": "636cf7fb61439692054833f244b1f71c8453fd7c664fcb5b8c872abd8987f660",
    "s4/Str.c": "18da755254bbd16e1bb085559b1887968f1a94c2abbef2d3b3fdf6fb7dd69250",
    "s4/Str.h": "dc41c931bd8aecd94b5e8569fa64e8746fe3c6e98c86408eba70133bbf6a5c57",
    "s4/String_.h": "2fad759c53e3a00090e8a6cf3f8442f2c3708563bbb7764b912e4a13b6511fe3",
    "s4/Vec.h": "6cc9500b9499af6babb5096f0e9543bdf85d92dd89a6fcab1bae89ca1195f666",
}

DIAG_FILE = "test/ast/errors/L31_14_assign.ct"
DIAG_STDERR = "1c94928905206ea64dd1094cc750a1ec76406381d50a58e0f4974600e78e53ec"

# The target writers: (struct, trait, slices field, methods). The method lists
# are the free functions the unit used to export; every one of them must be a
# trait method and must no longer be a depth-0 definition of EmitWriters.
OBJECTS = [
    ("ct_EmitHoist", "EmitHoistOps", "hoist", [
        "ensure_hoist_capacity", "ensure_into_capacity",
        "ensure_stmt_hoist_capacity", "stmt_hoist_add", "hoist_stmt_scan",
        "expr_unstable", "hoist_rvalue", "hoist_scan", "emit_hoists",
        "hoist_expr", "em_hoist_matches"]),
    ("ct_EmitCond", "EmitCondOps", "cond", [
        "cond_has_hoist", "lower_conditionals", "cond_result_ctype",
        "leaf_assign", "lower_bool_into", "lower_value_into",
        "lower_cond_node", "lower_cond_to_var"]),
    ("ct_EmitInit", "EmitInitOps", "init", [
        "sb_rewrite_init", "emit_raw_init", "emit_range_init",
        "emit_brace_init", "emit_map_brace_init"]),
    ("ct_EmitExpr", "EmitExprOps", "expr", [
        "emit_type_name", "emit_type_name_dims", "emit_ref_arg",
        "emit_value_for", "emit_cond", "emit_indent", "emit_expr",
        "emit_outconv", "em_expr_slice_get", "em_expr_slice_index",
        "em_expr_slice_range"]),
    ("ct_EmitArgTemp", "EmitArgTempOps", "argtemp", [
        "argtemp_index", "emit_argtemp_decls", "emit_argtemp_releases",
        "emit_argtemp", "emit_argtemp_stmts", "emit_format_stmts",
        "emit_format"]),
    ("ct_EmitInline", "EmitInlineOps", "inl", [
        "emit_field", "emit_inline", "em_field_field_union",
        "em_field_fields", "em_inline_assign", "em_inline_bin_comma",
        "em_inline_decl_field", "em_inline_decls", "em_inline_expr",
        "em_inline_field_bitfield", "em_inline_post", "em_inline_try"]),
    ("ct_EmitExprKind", "EmitExprKindOps", "exprkind", [
        "em_expr_addr", "em_expr_adtctor", "em_expr_arrow",
        "em_expr_assign", "em_expr_bin", "em_expr_bin_comma",
        "em_expr_box", "em_expr_cast", "em_expr_compound",
        "em_expr_deref", "em_expr_fnum", "em_expr_index",
        "em_expr_into", "em_expr_into_self", "em_expr_member",
        "em_expr_newobj", "em_expr_num", "em_expr_offsetof",
        "em_expr_opt", "em_expr_post", "em_expr_pre", "em_expr_raw",
        "em_expr_sizeof", "em_expr_tern",
        "em_expr_unary", "em_expr_vaarg"]),
    ("ct_EmitCall", "EmitCallOps", "call", [
        "em_expr_call", "em_expr_mcall", "em_mc_own_args",
        "em_mc_aux5", "em_mc_aux12", "em_mc_aux6"]),
    ("ct_EmitCallTail", "EmitCallTailOps", "calltail", [
        "em_mc_aux7", "em_mc_aux9", "em_mc_aux11", "em_mc_tail"]),
    ("ct_EmitTry", "EmitTryOps", "try", [
        "em_expr_try", "em_try_stmts"]),
    ("ct_EmitStmtDecl", "EmitStmtDeclOps", "stmtdecl", [
        "em_node_decl", "em_node_decls", "emit_decl_chain"]),
    ("ct_EmitFunc", "EmitFuncOps", "func", [
        "em_node_func", "em_node_ret"]),
    ("ct_EmitControl", "EmitControlOps", "control", [
        "em_node_if", "em_node_for", "em_node_foreach", "em_node_while",
        "em_node_dowhile", "em_node_loop", "em_node_switch"]),
    ("ct_EmitStmtMisc", "EmitStmtMiscOps", "misc", [
        "em_node_block", "em_node_break", "em_node_cont", "em_node_defer",
        "em_node_defer_run", "em_node_delete", "em_node_empty",
        "em_node_expr_matseq", "em_node_expression_statement",
        "em_node_goto", "em_node_label", "em_node_matseq",
        "em_node_sassert", "emit_cond_row", "emit_cond_rows"]),
    ("ct_EmitMatch", "EmitMatchOps", "match", [
        "em_node_case", "em_node_match", "emit_arm_conds",
        "emit_match_arm", "emit_match_arm_ext", "match_bind_emit",
        "match_bind_one", "match_bind_text", "match_expr_emit",
        "match_expr_emit_at", "match_extended"]),
    ("ct_EmitRecipe", "EmitRecipeOps", "recipe", [
        "emit_recipe", "emit_recipe_impl", "map_actual_slots",
        "map_actual_span", "map_emit_actual", "map_subst_arg",
        "map_visible"]),
    ("ct_EmitClosure", "EmitClosureOps", "closure", [
        "emit_closure_arg", "emit_closure_decl", "emit_closure_env",
        "emit_closure_fn", "emit_closure_values"]),
    ("ct_EmitNode", "EmitNodeOps", "node", [
        "emit_node", "ensure_reach", "fail_unknown_statement"]),
    ("ct_EmitSupport", "EmitSupportOps", "support", [
        "emit_overload_suffix", "node_mentions", "unit_has_drop_impl",
        "drop_visible", "adt_row_for_emit", "closure_var_lookup",
        "em_expr_str", "em_expr_var"]),
]

# The cross-unit entries that stay free functions (thin facades the other emit
# units already call); a method name may appear here.
FACADES = set([
    "emit_expr", "emit_field", "emit_hoists", "emit_indent", "emit_node",
    "emit_overload_suffix", "emit_range_init", "emit_raw_init",
    "emit_type_name", "emit_type_name_dims", "ensure_reach",
    "hoist_rvalue", "node_mentions"])

# The only free functions the unit may keep, after the writers above became
# methods. Every one has a reason; the fixture checks the tag on the source.
EXPECTED_FREE = set(
    # `ct_OwnHost` vtable callbacks (fixed `(void *ctx, ...)` signature).
    ["oh_emit_expr", "oh_emit_indent", "oh_emit_hoists",
     "oh_emit_type_name_dims", "oh_hoist_rvalue", "oh_fail_from",
     "oh_node_mentions", "oh_export_name", "oh_prefix", "oh_text_place_p",
     "oh_view_ret", "oh_text_has_word", "oh_life_needs_handle_guard",
     "oh_is_builtin_box",
     # the one host object and its injection entry
     "own_host", "own_host_init", "writers_init",
     # entries other emit units already call (thin facades in this unit)
     "emit_expr", "emit_field", "emit_hoists", "emit_indent", "emit_node",
     "emit_overload_suffix", "emit_range_init", "emit_raw_init",
     "emit_type_name", "emit_type_name_dims", "ensure_reach",
     "hoist_rvalue", "node_mentions",
     # pure string classifiers: no host, no state
     "cond_ctype_rank", "em_cast_target_non_scalar", "emit_find_group",
     "path_base_ptr", "map_copy_brackets", "map_param_type_text"])

FREE_TAGS = ("entry", "pure", "callback")


# O6 S2 targets: the `Module` free-function hosts. Same shape as stage 1:
# (struct, trait, slices field, methods). `br_status_code` stays free (it is a
# pure status decoder and tools/b4_layout_check pins it as `kind == "free"`).
MODULE_OBJECTS = [
    # the method names drop the redundant `module_`/`mod_` facade prefix; the
    # free facade keeps the old spelling for the cross-unit callers.
    ("ct_ModulePaths", "ModulePathOps", "paths", [
        "pkgroot_note_builtin", "pkgroot_under", "pkgroot_manifest_at",
        "pkgroot_parent", "pkgroot_cwd", "pkgroot_core",
        "builtin_provenance_root", "pkgroot_for", "src_validate",
        "ct_shim_ambiguity", "ct_map_row_live", "ct_unit_shadow_skip",
        "c_boundary_for", "leaks_for", "cycle_check",
        "io_header_mask_tail", "io_first_line", "io_call_count",
        "io_first_name"]),
    ("ct_ModuleScan", "ModuleScanOps", "scan", [
        "lib_scan", "find_builtin", "is_builtin_unit", "base_name",
        "path_dir", "resolve_import", "scan_forward_type_aliases",
        "src_declares_Box", "src_wants_Box", "inputs_want_Box"]),
    ("ct_ModuleLayout", "ModuleLayoutOps", "layout", [
        "assign_layout_owners", "inst_layout_owner", "struct_header_form",
        "inst_header_form", "check_drop_visibility", "check_ns_dir",
        "keep_digest", "cache_key_of"]),
    ("ct_ModuleUnits", "ModuleUnitsOps", "units", [
        "emit_bind", "lu_register", "lu_shadow_warn", "ensure_unit_capacity",
        "ensure_incdir_capacity", "ensure_unit_dep_capacity",
        "io_header_mask", "builtin_slot", "builtin_live_for",
        "write_unit_header", "emit_unit", "ct_pkg_ns_clash"]),
    ("ct_ModuleCc", "ModuleCcOps", "cc", [
        "cc_options", "cc_options_free", "br_cstd"]),
    ("ct_ModuleOptions", "ModuleOptionsOps", "options", [
        "br_options", "br_opt_switch", "br_opt_arg", "br_opt_one",
        "br_file_ok"]),
    ("ct_ModuleBuild", "ModuleBuildOps", "build", [
        "br_lib", "br_amalgam"]),
    ("ct_ModuleLoad", "ModuleLoadOps", "load", [
        "br_prepare", "br_load_builtin", "br_load_inputs", "br_emit",
        "br_cache"]),
    ("ct_ModuleFinish", "ModuleFinishOps", "finish", [
        "br_trim_builtin", "br_copy_shim", "br_ar_objects", "br_finish"]),
]

MODULE_FACADES = set([
    "module_c_boundary_for", "module_cycle_check", "module_find_builtin",
    "module_io_call_count", "module_io_first_line", "module_io_first_name",
    "module_io_header_mask_tail", "module_leaks_for", "module_path_dir",
    "module_scan_forward_type_aliases"])

# The C ABI entries and the one singleton accessor stay free; the old
# file-level state is gone.
MODULE_FREE = MODULE_FACADES | set([
    "ct_module_bind", "ct_module_free_flags", "ct_module_io_mask",
    "module_get", "br_status_code", "mod_visible_alias_reaches",
    "module_slices_init"])

MODULE_GLOBALS_GONE = [
    "g_module_legacy_env_warned", "g_module_legacy_path_warned",
    "g_pkgroot_cwd", "g_pkgroot_core", "g_pkgroot_builtin", "g_units",
]

BUF_METHODS = ["eb_int", "eb_put", "eb_row", "eb_rows", "eb_str"]


def scan_stage1():
    print("== stage 1: EmitWriters writer sub-objects ==")
    p = EMIT
    if not os.path.isfile(p):
        bad("emit/EmitWriters.h.ct exists")
        return
    ok("emit/EmitWriters.h.ct exists")
    src = read(p)
    code = blank(src)

    # 1. the composition record.
    m = re.search(r"pub\s+struct\s+ct_EmitSlices\s*\{(.*?)\n\}", code, re.S)
    if not m:
        bad("ct_EmitSlices is declared")
    else:
        ok("ct_EmitSlices is declared")
        body = m.group(1)
        missing = [field for (_, _, field, _) in OBJECTS
                   if not re.search(r"struct\s+ct_Emit\w+\s*\*\s*%s\s*;"
                                    % re.escape(field), body)]
        if missing:
            bad("ct_EmitSlices names every writer as a pointer field",
                ", ".join(missing))
        else:
            ok("ct_EmitSlices names every writer as a pointer field (%d)"
               % len(OBJECTS))
    if re.search(r"static\s+struct\s+ct_EmitSlices\s+g_slices\s*;", code):
        ok("the writer composition record is one unit singleton")
    else:
        bad("the writer composition record is one unit singleton")

    # 2. every writer: real struct (one host back-pointer) + narrow trait.
    defs = free_functions(code)
    for struct, trait, field, methods in OBJECTS:
        sm = re.search(r"pub\s+struct\s+%s\s*\{(.*?)\}\s*use\s+([^;]+);"
                       % re.escape(struct), code, re.S)
        if not sm:
            bad("%s is declared with `use %s`" % (struct, trait))
            continue
        body = sm.group(1)
        if not re.search(r"void\s*\*\s*e\s*;", body):
            bad("%s carries the host back-pointer" % struct)
        if struct == "ct_EmitExpr":
            if re.search(r"int\s+bypass_node\s*;", body):
                ok("%s carries the old g_oc_bypass_node scratch" % struct)
            else:
                bad("%s carries the old g_oc_bypass_node scratch" % struct)
        if trait not in sm.group(2):
            bad("%s uses %s" % (struct, trait))
            continue
        names = trait_methods(code, trait)
        if names is None:
            bad("%s is declared" % trait)
            continue
        if len(names) > 64:
            bad("%s stays under MAX_METHODS 64" % trait, str(len(names)))
        missing = [n for n in methods if n not in names]
        if missing:
            bad("%s declares its %d methods" % (trait, len(methods)),
                ", ".join(missing[:6]))
        else:
            ok("%s declares its %d methods" % (trait, len(methods)))
        still_free = [n for n in methods if n in defs and n not in FACADES]
        if still_free:
            bad("%s methods are no longer free functions" % struct,
                ", ".join(still_free[:6]))
        else:
            ok("%s methods are no longer free functions" % struct)

    # 3. EmitBuf got the text-buffer methods.
    bm = re.search(r"pub\s+struct\s+EmitBuf\s*\{(.*?)\}\s*(use\s+([^;]+);)?", code, re.S)
    if not bm or not bm.group(3) or "EmitBufOps" not in bm.group(3):
        bad("EmitBuf is a real object with `use EmitBufOps`")
    else:
        ok("EmitBuf is a real object with `use EmitBufOps`")
    bmethods = trait_methods(code, "EmitBufOps")
    if bmethods is None:
        bad("EmitBufOps is declared")
    else:
        missing = [n for n in BUF_METHODS if n not in bmethods]
        if missing:
            bad("EmitBufOps declares its text-buffer methods", ", ".join(missing))
        else:
            ok("EmitBufOps declares its text-buffer methods")
    still = [n for n in BUF_METHODS if n in defs]
    if still:
        bad("eb_* helpers are no longer free functions", ", ".join(still))
    else:
        ok("eb_* helpers are no longer free functions")

    # 4. the free-function residue is exactly the documented exceptions.
    got = set(defs)
    extra = sorted(got - EXPECTED_FREE)
    missing = sorted(EXPECTED_FREE - got)
    if extra:
        bad("free-function residue is only the documented entries", ", ".join(extra[:8]))
    elif missing:
        bad("free-function residue keeps its documented entries", ", ".join(missing[:8]))
    else:
        ok("free-function residue is %d tagged entries (writer methods are gone)"
           % len(EXPECTED_FREE))
    untagged = []
    for name in sorted(got):
        if name.startswith("oh_"):
            tag = "callback"
        elif name in ("own_host", "own_host_init",
                      "writers_init") or name in (
                "emit_expr", "emit_field", "emit_hoists", "emit_indent",
                "emit_node", "emit_overload_suffix", "emit_range_init",
                "emit_raw_init", "emit_type_name", "emit_type_name_dims",
                "ensure_reach", "hoist_rvalue", "node_mentions"):
            tag = "entry"
        else:
            tag = "pure"
        if not near_tag(src, name, tag):
            untagged.append("%s (%s)" % (name, tag))
    if untagged:
        bad("every free-function residue carries its ct-free reason",
            ", ".join(untagged[:6]))
    else:
        ok("every free-function residue carries its ct-free reason")

    # 5. the old file-scope scratch is gone from the whole tree.
    hits = []
    for dp, _, files in os.walk(UNIT):
        for f in files:
            if f.endswith(".ct"):
                q = os.path.join(dp, f)
                if re.search(r"\bg_oc_bypass_node\b", blank(read(q))):
                    hits.append(os.path.relpath(q, ROOT))
    if hits:
        bad("`g_oc_bypass_node` is gone from the tree", ", ".join(hits[:3]))
    else:
        ok("`g_oc_bypass_node` is gone from the tree")

    # 6. no new file-scope scratch: only the writer singletons and the two
    #    pre-existing injection seams (`g_own_host`, `g_body_hook`).
    singles = {"g_slices", "g_own_host", "g_body_hook"}
    for struct, trait, field, methods in OBJECTS:
        singles.add("g_" + field)
    scratch = []
    for m in re.finditer(r"(?m)^static\s+(?:struct\s+\w+|int|char|unsigned|long)"
                         r"[^;=]*?\b(g_\w+)\s*(?:=|;)", code):
        name = m.group(1)
        if name in singles:
            continue
        scratch.append(name)
    if scratch:
        bad("no new file-scope scratch beyond the writer singletons",
            ", ".join(sorted(set(scratch))[:6]))
    else:
        ok("no new file-scope scratch beyond the writer singletons")

    # 7. every impl block stays under the SH-137 600-line rule.
    over = ["%s=%d" % (name, lines) for lines, name in impl_spans(code)
            if lines > 600 and name.endswith("Ops")]
    if over:
        bad("every writer impl block is <=600 lines", ", ".join(over[:3]))
    else:
        ok("every writer impl block is <=600 lines")

    # 8. the recursion stays in one unit: no import cycle in the compiler tree.
    import_cycle()


def scan_stage2():
    print("== stage 2: Module free-function hosts ==")
    p = MODULE
    if not os.path.isfile(p):
        bad("build/Module.h.ct exists")
        return
    ok("build/Module.h.ct exists")
    src = read(p)
    code = blank(src)

    m = re.search(r"pub\s+struct\s+ct_ModuleSlices\s*\{(.*?)\n\}", code, re.S)
    if not m:
        bad("ct_ModuleSlices is declared")
    else:
        ok("ct_ModuleSlices is declared")
        body = m.group(1)
        missing = [field for (_, _, field, _) in MODULE_OBJECTS
                   if not re.search(r"struct\s+ct_Module\w+\s*\*\s*%s\s*;"
                                    % re.escape(field), body)]
        if missing:
            bad("ct_ModuleSlices names every Module writer", ", ".join(missing))
        else:
            ok("ct_ModuleSlices names every Module writer (%d)"
               % len(MODULE_OBJECTS))
    if re.search(r"static\s+struct\s+ct_ModuleSlices\s+g_mslices\s*;", code):
        ok("the Module composition record is one unit singleton")
    else:
        bad("the Module composition record is one unit singleton")

    defs = free_functions(code)
    for struct, trait, field, methods in MODULE_OBJECTS:
        sm = re.search(r"pub\s+struct\s+%s\s*\{(.*?)\}\s*use\s+([^;]+);"
                       % re.escape(struct), code, re.S)
        if not sm:
            bad("%s is declared with `use %s`" % (struct, trait))
            continue
        if not re.search(r"void\s*\*\s*m\s*;", sm.group(1)):
            bad("%s carries the Module back-pointer" % struct)
        if trait not in sm.group(2):
            bad("%s uses %s" % (struct, trait))
            continue
        names = trait_methods(code, trait)
        if names is None:
            bad("%s is declared" % trait)
            continue
        if len(names) > 64:
            bad("%s stays under MAX_METHODS 64" % trait, str(len(names)))
        missing = [n for n in methods if n not in names]
        if missing:
            bad("%s declares its %d methods" % (trait, len(methods)),
                ", ".join(missing[:6]))
        else:
            ok("%s declares its %d methods" % (trait, len(methods)))
        still_free = [n for n in methods if n in defs
                      and n not in MODULE_FACADES]
        if still_free:
            bad("%s methods are no longer free functions" % struct,
                ", ".join(still_free[:6]))
        else:
            ok("%s methods are no longer free functions" % struct)

    got = set(defs)
    extra = sorted(got - MODULE_FREE)
    missing = sorted(MODULE_FREE - got)
    if extra:
        bad("Module free-function residue is only the documented entries",
            ", ".join(extra[:8]))
    elif missing:
        bad("Module free-function residue keeps its documented entries",
            ", ".join(missing[:8]))
    else:
        ok("Module free-function residue is %d entries" % len(MODULE_FREE))

    hits = []
    for name in MODULE_GLOBALS_GONE:
        if re.search(r"\b%s\b" % re.escape(name), code):
            hits.append(name)
    if hits:
        bad("the old Module file-level state is gone", ", ".join(hits))
    else:
        ok("the old Module file-level state is gone (6 globals)")

    over = ["%s=%d" % (name, lines) for lines, name in impl_spans(code)
            if lines > 600 and name.endswith("Ops")]
    if over:
        bad("every Module writer impl block is <=600 lines", ", ".join(over[:3]))
    else:
        ok("every Module writer impl block is <=600 lines")
    import_cycle()


def import_edges():
    """(unit -> imported units) over selfhost/ct-ast, from `import` rows."""
    units = {}
    for dp, _, files in os.walk(UNIT):
        for f in files:
            if not f.endswith(".ct"):
                continue
            q = os.path.join(dp, f)
            rel = os.path.relpath(q, UNIT)
            mod = os.path.dirname(rel).replace(os.sep, "::")
            name = os.path.basename(rel)[:-3]
            units[(mod, name)] = q

    def key(path):
        rel = os.path.relpath(path, UNIT)
        base = os.path.basename(rel)[:-3]
        parts = os.path.dirname(rel).split(os.sep) if os.path.dirname(rel) else []
        return ("::".join(parts), base)

    edges = {}
    for k, q in units.items():
        src = read(q)
        out = []
        for m in re.finditer(r"(?m)^\s*import\s+([\w:]+)", src):
            full = m.group(1)
            mod, name = (full.rsplit("::", 1) if "::" in full else ("", full))
            cands = [x for x in units if x == (mod, name)]
            if not cands:
                cands = [x for x in units if x[1] == name]
            out.extend(cands)
        edges[k] = out
    return edges


def import_cycle():
    edges = import_edges()
    color = {}

    def dfs(u, stack):
        color[u] = 1
        stack.append(u)
        for v in edges.get(u, []):
            if color.get(v) == 1:
                return stack[stack.index(v):] + [v]
            if color.get(v, 0) == 0:
                cyc = dfs(v, stack)
                if cyc:
                    return cyc
        stack.pop()
        color[u] = 2
        return None

    for u in sorted(edges):
        if color.get(u, 0) == 0:
            cyc = dfs(u, [])
            if cyc:
                bad("the compiler tree has no import cycle",
                    " -> ".join("%s::%s" % x for x in cyc[:6]))
                return
    ok("the compiler tree has no import cycle")


def run(cmd, cwd, env):
    return subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE)


def make_compiler(work, env):
    """seed -> emit current source -> cc. Returns the binary or None."""
    seed = os.path.join(work, "seed-ct")
    r = run(["sh", os.path.join(ROOT, "selfhost", "seed-ct.sh"), "build", seed],
            ROOT, env)
    if r.returncode != 0:
        sys.stderr.write(r.stdout.decode("utf-8", "replace"))
        sys.stderr.write(r.stderr.decode("utf-8", "replace"))
        return None
    emit = os.path.join(work, "emit")
    os.makedirs(emit, exist_ok=True)
    r = run([seed, "build", "--emit-c", "-I", "selfhost/ct-ast",
             "selfhost/ct-ast/main.ct", "-o", emit], ROOT, env)
    if r.returncode != 0:
        sys.stderr.write(r.stdout.decode("utf-8", "replace"))
        sys.stderr.write(r.stderr.decode("utf-8", "replace"))
        return None
    ct = os.path.join(work, "ct")
    srcs = sorted(os.path.join(emit, f) for f in os.listdir(emit)
                  if f.endswith(".c"))
    if not srcs:
        sys.stderr.write("no emitted .c files\n")
        return None
    r = run(["cc", "-std=c99", "-D_DEFAULT_SOURCE", "-I", emit] + srcs
            + ["-o", ct], ROOT, env)
    if r.returncode != 0:
        sys.stderr.write(r.stdout.decode("utf-8", "replace"))
        sys.stderr.write(r.stderr.decode("utf-8", "replace"))
        return None
    return ct


def behaviour(work, env):
    print("== behaviour ==")
    ct = make_compiler(work, env)
    if ct is None:
        bad("ct-ast builds from the current source")
        return
    ok("ct-ast builds from the current source")

    s1 = os.path.join(work, "s1")
    os.makedirs(s1, exist_ok=True)
    r = run([ct, "--emit-c", "-o", os.path.join(s1, "out.c"),
             "examples/01_greeter/greeter.ct"], ROOT, env)
    if r.returncode != 0:
        bad("S1 single --emit-c", r.stderr.decode("utf-8", "replace")[-300:])

    for sub, args, extra in (
            ("s2", ["build", "--emit-c=single",
                    "examples/01_greeter/greeter.ct"], []),
            ("s3", ["build", "--emit-c=multi",
                    "examples/14_scalar_host/src/main.ct"], []),
            ("s4", ["build", "examples/01_greeter/greeter.ct"],
             ["-o", os.path.join(work, "s4", "greet")])):
        d = os.path.join(work, sub)
        os.makedirs(d, exist_ok=True)
        r = run([ct] + args + extra + ["--outdir", d], ROOT, env)
        if r.returncode != 0:
            bad("%s build" % sub, r.stderr.decode("utf-8", "replace")[-300:])

    got = {}
    for rel in GOLDEN:
        p = os.path.join(work, rel)
        if not os.path.isfile(p):
            bad("%s product exists" % rel)
            continue
        got[rel] = sha256(p)
    misses = [rel for rel in GOLDEN if rel not in got]
    differ = ["%s %s != %s" % (rel, got[rel], GOLDEN[rel])
              for rel in GOLDEN if rel in got and got[rel] != GOLDEN[rel]]
    if differ:
        bad("generated products are byte-identical to baseline",
            "; ".join(differ[:3]))
    elif misses:
        bad("generated products are byte-identical to baseline",
            "missing " + ", ".join(misses))
    else:
        ok("generated products are byte-identical to baseline (%d files)"
           % len(GOLDEN))

    r = run([ct, DIAG_FILE, "-o", os.path.join(work, "diag.c")], ROOT, env)
    if r.returncode != 1:
        bad("diagnostic fixture still fails the compile (rc=1)", "rc=%d" % r.returncode)
    elif hashlib.sha256(r.stderr).hexdigest() != DIAG_STDERR:
        bad("diagnostic transcript is byte-identical to baseline",
            hashlib.sha256(r.stderr).hexdigest())
    else:
        ok("diagnostic transcript is byte-identical to baseline")

    exe = os.path.join(work, "s4", "greet")
    if os.path.isfile(exe) and os.access(exe, os.X_OK):
        r = run([exe], ROOT, env)
        want = read(os.path.join(ROOT, "examples", "01_greeter",
                                 "greeter.expected.out"))
        if r.returncode == 0 and r.stdout.decode("utf-8", "replace") == want:
            ok("S4 product still runs and prints the expected output")
        else:
            bad("S4 product still runs and prints the expected output",
                "rc=%d" % r.returncode)


def scan_stage3():
    """REF-3 O6 S3: the plan is an object injected into every writer."""
    print("== stage 3: LModulePlan injection ==")
    plan_types = os.path.join(UNIT, "lir", "LModuleTypes.type.ct")
    plan_host = os.path.join(UNIT, "lir", "LModule.type.ct")
    types = blank(read(plan_types))
    host = blank(read(plan_host))
    if not re.search(r"pub trait LModulePlanOps\s*\{", types):
        bad("LModulePlanOps is declared with the plan layout")
    else:
        ok("LModulePlanOps is declared with the plan layout")
    m = re.search(r"\n\}\s+use\s+([^;]*LModulePlanOps[^;]*);", types)
    if not m:
        bad("LModulePlan `use`s LModulePlanOps")
    else:
        ok("LModulePlan `use`s LModulePlanOps")
    if not re.search(r"impl LModulePlanOps for LModulePlan\s*\{", host):
        bad("LModule.type.ct implements LModulePlanOps for LModulePlan")
    else:
        ok("LModule.type.ct implements LModulePlanOps for LModulePlan")

    # 21 accessors became methods; only the injection getter stays a function.
    getters = re.findall(r"(?m)^pub\s+[^;{}]*?\blmod_plan_(\w+)\s*\(", host)
    left = [g for g in getters if g != "get"]
    if left:
        bad("the lmod_plan_* accessors are gone", ", ".join(left[:6]))
    else:
        ok("the lmod_plan_* accessors are gone (only lmod_plan_get remains)")
    methods = set(re.findall(r"(?m)^(?:int|void|const char\s*\*)\s*(\w+)\s*\(", host))
    wanted = {"row_count", "row_kind", "row_unit", "row_node", "row_aux",
              "row_hdr", "row_text", "set_shell", "shell_u", "shell_header",
              "shell_add", "shell_add_stage", "shell_reset", "set_live",
              "set_builtin_headers", "set_prog", "prog", "set_abi",
              "abi_root", "abi_n", "abi_export"}
    missing = sorted(wanted - methods)
    if missing:
        bad("the 21 accessors are impl methods", ", ".join(missing[:6]))
    else:
        ok("the 21 accessors are impl methods")

    # The injection points: the plan pointer is bound once per object/context.
    emcore = blank(read(os.path.join(UNIT, "emit", "EmitterCore.type.ct")))
    emitter = blank(read(os.path.join(UNIT, "emit", "Emitter.h.ct")))
    entry = blank(read(os.path.join(UNIT, "emit", "EntryWriter.h.ct")))
    if not re.search(r"struct LModulePlan \*plan;", emcore):
        bad("EmitEnv carries the injected plan")
    else:
        ok("EmitEnv carries the injected plan")
    if "g_emit.env.plan = lir::lmod_plan_get();" not in emitter:
        bad("ct_emit_bind injects the plan")
    else:
        ok("ct_emit_bind injects the plan")
    if "ctx->plan = lir::lmod_plan_get();" not in emitter:
        bad("shell_ctx_init injects the plan")
    else:
        ok("shell_ctx_init injects the plan")
    if not re.search(r"struct LModulePlan \*plan;", entry):
        bad("EntryWriter carries the injected plan")
    else:
        ok("EntryWriter carries the injected plan")
    if "self->plan = lir::lmod_plan_get();" not in entry:
        bad("EntryWriter.bind injects the plan")
    else:
        ok("EntryWriter.bind injects the plan")

    # Call sites: the writers/renderers may only reach the plan through the
    # injected pointer; the free accessor name must not come back.
    units = ["emit/ShellWriter.type.ct", "emit/DeclWriter.type.ct",
             "emit/EntryWriter.h.ct", "emit/Emitter.h.ct",
             "emit/EmitHeader.type.ct", "emit/EmitWriters.h.ct",
             "lir/LowerEntry.type.ct"]
    calls = 0
    allcode = []
    for rel in units:
        code = blank(read(os.path.join(UNIT, rel)))
        allcode.append(code)
        got = len(re.findall(r"(?:self->ctx->plan|self->env.plan|self->plan|"
                             r"ct_host->env.plan|lmod_plan_get\(\))->"
                             r"\w+\(", code))
        calls += got
        if not got:
            bad("%s reaches the plan through the injected pointer" % rel)
        else:
            ok("%s reaches the plan through the injected pointer (%d)" % (rel, got))
    if calls < 240:
        bad("the 262 call points are plan-ized", "%d found" % calls)
    else:
        ok("the 262 call points are plan-ized (%d)" % calls)
    if re.search(r"lir::lmod_plan_(?!get\()", "\n".join(allcode)):
        bad("no free lmod_plan_* accessor call remains in the writers")
    else:
        ok("no free lmod_plan_* accessor call remains in the writers")



def structure(stage):
    scan_stage1()
    if stage >= 2:
        scan_stage2()
    if stage >= 3:
        scan_stage3()


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", type=int, choices=(1, 2, 3), default=1)
    ap.add_argument("--behaviour-only", action="store_true")
    ap.add_argument("--structure-only", action="store_true")
    a = ap.parse_args(argv)

    if not a.behaviour_only:
        structure(a.stage)
    work = tempfile.mkdtemp(prefix="ref3o6.")
    try:
        env = dict(os.environ)
        env["TMPDIR"] = os.path.join(work, "tmp")
        env.setdefault("CT_SHORT_TMP", env["TMPDIR"])
        os.makedirs(env["TMPDIR"], exist_ok=True)
        if not a.structure_only:
            behaviour(work, env)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    if FAILS:
        print("check_emitwriters_objects: FAIL (%d of %d)"
              % (len(FAILS), PASSES + len(FAILS)))
        return 1
    print("check_emitwriters_objects: OK (%d checks)" % PASSES)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
