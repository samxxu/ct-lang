#!/usr/bin/env python3
"""REF-3 O5: Expr/Parser/Stmt sub-object characterization and structure gate.

Two jobs, the same shape as `check_tbuilder_objects.py`:

  structure  -- the three grammar units stop being free-function hosts.  Each
                unit keeps one small facade and hands its helper families to
                real sub-objects: an explicit host pointer, the sibling
                collaborators it actually calls, and a narrow trait per
                responsibility.  The `g_*` scratch arrays those helpers kept
                move onto the object that owns them.

  behaviour  -- the fixture rebuilds ct-ast from `selfhost/ct-ast`
                (seed -> emit -> cc) and pins the same 12 generated products,
                one diagnostic transcript and one run output the O3/O4
                fixtures use.  A structural refactor that changes a byte of
                user-visible output is red here.

Stages are cumulative and can be reverted one at a time:

  --stage 1   Expr  (ct_ExprTemplate/Convert/Scan/Atom/Postfix/Chain)
  --stage 2   + Parser (ct_ParseTrait/Generic/Enum/Impl/Body)
  --stage 3   + Stmt  (ct_StmtAgg/Own/Brace/Assign/Special)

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
GRAMMAR = os.path.join(UNIT, "grammar")
EXPR = os.path.join(GRAMMAR, "Expr.h.ct")
EXPR_CORE = os.path.join(GRAMMAR, "ExprCore.type.ct")
PARSER = os.path.join(GRAMMAR, "Parser.h.ct")
STMT = os.path.join(GRAMMAR, "Stmt.h.ct")
STMT_CORE = os.path.join(GRAMMAR, "StmtCore.type.ct")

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


def match_braces(code):
    pairs = {}
    stack = []
    for i, c in enumerate(code):
        if c == "{":
            stack.append(i)
        elif c == "}":
            if not stack:
                continue
            pairs[stack.pop()] = i
    return pairs


def depth_at(code):
    depths = [0] * len(code)
    d = 0
    for i, c in enumerate(code):
        depths[i] = d
        if c == "{":
            d += 1
        elif c == "}":
            d -= 1
    return depths


def top_blocks(code):
    pairs = match_braces(code)
    depths = depth_at(code)
    out = []
    for o in sorted(pairs):
        if depths[o] != 0:
            continue
        head = code[code.rfind(";", 0, o) + 1:o]
        out.append((o, pairs[o], head))
    return out


def line_of(code, pos):
    return code.count("\n", 0, pos) + 1


def free_functions(code):
    """Names of depth-0 function definitions (no `impl`, no type defs)."""
    pairs = match_braces(code)
    names = []
    for o, c, head in top_blocks(code):
        if re.match(r"\s*impl\b", head):
            continue
        if re.match(r"\s*(?:pub\s+)?(?:struct|union|enum|trait)\b", head) and "(" not in head:
            continue
        if "(" not in head or not re.search(r"\)\s*$", head):
            continue
        m = re.search(r"([A-Za-z_]\w*)\s*\([^;]*\)\s*$", head)
        if m and pairs.get(o) == c:
            names.append(m.group(1))
    return names


def impl_spans(code):
    out = []
    for o, c, head in top_blocks(code):
        m = re.search(r"\bimpl\b\s*([A-Za-z_]\w*)", head)
        if m:
            out.append((line_of(code, c) - line_of(code, o) + 1, m.group(1)))
    return out


def struct_body(code, name):
    m = re.search(r"pub\s+struct\s+%s\s*\{(.*?)\n\}\s*(use\s+[^;]+;)?"
                  % re.escape(name), code, re.S)
    if not m:
        m = re.search(r"(?<!pub )struct\s+%s\s*\{(.*?)\n\}" % re.escape(name),
                      code, re.S)
        return (m.group(1), "") if m else (None, "")
    return m.group(1), (m.group(2) or "")


def has_field(body, name):
    return re.search(r"\b%s\b" % re.escape(name), body) is not None


def has_method(code, name):
    return re.search(r"(?m)^\s*[A-Za-z_][^\n;{}]*\b%s\s*\([^;]*\)\s*$"
                     % re.escape(name), code) is not None


def trait_methods(code, trait):
    m = re.search(r"pub\s+trait\s+%s\s*\{(.*?)\n\}" % re.escape(trait), code, re.S)
    if not m:
        return set()
    return set(re.findall(r"([A-Za-z_]\w*)\s*\([^;]*\)\s*;", m.group(1)))


def check_object(code, path, spec):
    name = spec["name"]
    body, uses = struct_body(code, name)
    if body is None:
        bad("%s.%s is declared" % (os.path.basename(path), name))
        return
    ok("%s is a real object" % name)
    missing = [f for f in spec.get("fields", ("e",)) if not has_field(body, f)]
    if missing:
        bad("%s carries its host/collaborators" % name, "missing " + ", ".join(missing))
    else:
        ok("%s carries its host/collaborators" % name)
    for trait in spec.get("traits", ()):
        if trait not in uses and not re.search(r"\bimpl\s+%s\b" % re.escape(trait), code):
            bad("%s owns its method table through %s" % (name, trait))
            break
    else:
        if spec.get("traits"):
            ok("%s owns its method table through %s"
               % (name, ", ".join(spec["traits"])))
    methods = set()
    for trait in spec.get("traits", ()):
        methods |= trait_methods(code, trait)
    missing = [m for m in spec.get("methods", ()) if m not in methods]
    if missing:
        bad("%s implements its methods" % name, "missing " + ", ".join(missing))
    else:
        ok("%s implements its methods" % name)


def check_slice(path, objects, forbidden, allowed_free, max_impl=600, skip_impl=()):
    src = read(path)
    code = blank(src)
    base = os.path.basename(path)
    for spec in objects:
        check_object(code, path, spec)
    names = set(free_functions(code))
    still = sorted(n for n in forbidden if n in names)
    if still:
        bad("the converted free functions are gone", ", ".join(still[:8]))
    else:
        ok("the %d converted free functions are gone" % len(forbidden))
    residue = sorted(n for n in names if n not in allowed_free)
    if residue:
        bad("%s only keeps entry/pure free functions" % base,
            ", ".join(residue[:8]))
    else:
        ok("%s keeps %d allowed entry/pure free functions"
           % (base, len(names)))
    over = ["%s %d" % (n, ln) for ln, n in impl_spans(code)
            if ln > max_impl and n not in skip_impl]
    if over:
        bad("every %s sub-object impl block is <=%d lines" % (base, max_impl),
            ", ".join(over[:3]))
    else:
        ok("every %s sub-object impl block is <=%d lines" % (base, max_impl))


def check_facade_split(code, path, host, traits, wide=None, max_impl=600,
                       use_code=None):
    """REF-3 O5b: a former facade is split into narrow trait impls.

    The wide trait either disappears (`wide`) or survives as one narrow group
    (`ParseOps` / `ParseDeclOps` keep their fixture-pinned names). Every
    declared trait must have an `impl <trait> for <host>` block, no block for
    the host may exceed `max_impl`, and the host's `use` list must name them.
    """
    base = os.path.basename(path)
    if wide and re.search(r"(?m)^impl\s+%s\s+for\s+%s\s*\{"
                          % (re.escape(wide), re.escape(host)), code):
        bad("%s no longer has a wide %s impl" % (base, wide))
    else:
        if wide:
            ok("%s no longer has a wide %s impl" % (base, wide))
    spans = []
    pairs = match_braces(code)
    for m in re.finditer(r"(?m)^impl\s+(\w+)\s+for\s+%s\s*\{"
                         % re.escape(host), code):
        close = pairs.get(m.end() - 1)
        if close is None:
            continue
        spans.append((line_of(code, close) - line_of(code, m.start()) + 1,
                      m.group(1)))
    by_trait = {t: n for n, t in spans}
    missing = [t for t in traits if t not in by_trait]
    if missing:
        bad("%s splits %s into narrow traits" % (base, host),
            "missing impl for " + ", ".join(missing))
    else:
        ok("%s splits %s into %d narrow traits" % (base, host, len(traits)))
    over = ["%s %d" % (t, n) for n, t in spans if n > max_impl]
    if over:
        bad("%s narrow impl blocks are <=%d lines" % (base, max_impl),
            ", ".join(over[:4]))
    else:
        ok("%s narrow impl blocks are <=%d lines (%s)"
           % (base, max_impl,
              ", ".join("%s %d" % (t, n) for n, t in spans)))
    body, uses = struct_body(use_code if use_code is not None else code, host)
    if body is None:
        bad("%s declares %s" % (base, host))
        return
    unnamed = [t for t in traits if (t + ",") not in uses and
               (t + ";") not in uses and (" " + t + ",") not in uses]
    if unnamed:
        bad("%s `use` list names every narrow trait" % host,
            "missing " + ", ".join(unnamed))
    else:
        ok("%s `use` list names every narrow trait" % host)


def stage1():
    print("== stage 1: Expr sub-objects ==")
    code = blank(read(EXPR))
    core = blank(read(EXPR_CORE))
    body, _ = struct_body(core, "ct_ExprSlices")
    if body is None:
        bad("ct_ExprSlices is declared")
    else:
        missing = [f for f in ("tmpl", "conv", "scan", "atom", "postfix", "chain")
                   if not has_field(body, f)]
        if missing:
            bad("ct_ExprSlices composes the six expression sub-objects",
                "missing " + ", ".join(missing))
        else:
            ok("ct_ExprSlices composes the six expression sub-objects")
    objects = [
        {"name": "ct_ExprTemplate", "traits": ["ExprTemplateOps"],
         "methods": ["tmpl_is_carrier", "tmpl_bad", "tmpl_flat_text",
                     "tmpl_emit_placeholder", "tmpl_expand_fmt_finish"]},
        {"name": "ct_ExprConvert", "traits": ["ExprConvertOps", "ExprConvertArgOps"],
         "methods": ["bind_conv_explicit", "argtemp_record",
                     "bind_outconv_rewrite", "strview_rewrite"]},
        {"name": "ct_ExprScan", "traits": ["ExprScanOps"],
         "fields": ["e", "vararg_warned", "nvararg_warned", "tmpl", "conv",
                    "atom", "postfix", "chain"],
         "methods": ["view_source", "view_mark", "view_use", "iter_hit",
                     "record_io_call", "vararg_warn", "cast_target_verdict"]},
        {"name": "ct_ExprAtom", "traits": ["ExprAtomOps", "ExprAtomNameOps",
                                           "ExprAtomPathOps", "ExprAtomQualOps"],
         "methods": ["pp_number", "pp_string", "pp_call", "pp_ident"]},
        {"name": "ct_ExprPostfix", "traits": ["ExprPostfixOps", "ExprCallOps",
                                              "ExprMemberOps", "ExprPostfixTailOps"],
         "methods": ["pf_subscript", "pf_member", "pf_call_inherent",
                     "pf_callptr", "pf_member_field"]},
        {"name": "ct_ExprChain", "traits": ["ExprChainOps"],
         "methods": ["expr_parse_bxor", "expr_parse_bitor", "expr_parse_mul"]},
    ]
    forbidden = ["tmpl_is_carrier", "tmpl_bad", "tmpl_flat_text", "tmpl_append",
                 "tmpl_emit_placeholder", "bind_conv_explicit", "argtemp_fresh",
                 "strview_rewrite", "ensure_arg_capacity", "view_source",
                 "record_io_call", "vararg_warn", "pp_generic", "pp_call",
                 "pp_ident", "pf_dollar", "pf_member", "pf_call_inherent",
                 "pf_callptr", "expr_parse_bxor", "expr_parse_bitor"]
    allowed = {
        # cross-unit entry points (C ABI surface the other grammar units call)
        "expr_get", "ct_expr_bind", "expr_borrow_root", "expr_view_bind",
        "expr_iter_push", "expr_iter_pop",
        # `ct-free: pure`: string classification only, no parser state
        "tmpl_path_dot", "tmpl_type_key", "strview_type_is",
        "cast_qualifier_word", "cast_word_is", "cast_scalar_word",
        "cast_trim_lead", "cast_trim_tail", "cast_scalar_spelling",
        "cast_std_opaque",
    }
    check_slice(EXPR, objects, forbidden, allowed)
    check_facade_split(code, EXPR, "Expr",
                       ["ExprTemplateExpandOps", "ExprParseOps", "ExprIntoOps",
                        "ExprPostfixParseOps", "ExprQualArgsOps"], wide="ExprOps",
                       use_code=core)
    src = read(EXPR)
    if re.search(r"\bg_vararg_warned\b|\bg_nvararg_warned\b", src):
        bad("the vararg-warning scratch is no longer a file-scope global")
    else:
        ok("the vararg-warning scratch is no longer a file-scope global")


def stage2():
    print("== stage 2: Parser sub-objects ==")
    code = blank(read(PARSER))
    body, _ = struct_body(code, "ct_ParseSlices")
    if body is None:
        bad("ct_ParseSlices is declared")
    else:
        missing = [f for f in ("tr", "gen", "en", "imp", "body")
                   if not has_field(body, f)]
        if missing:
            bad("ct_ParseSlices composes the five parser sub-objects",
                "missing " + ", ".join(missing))
        else:
            ok("ct_ParseSlices composes the five parser sub-objects")
    pbody, _ = struct_body(code, "Parser")
    if pbody is None or not has_field(pbody, "slices"):
        bad("Parser carries the ct_ParseSlices")
    else:
        ok("Parser carries the ct_ParseSlices")
    objects = [
        {"name": "ct_ParseTrait", "fields": ["p"],
         "traits": ["ParseTraitOps"],
         "methods": ["trait_sig_text", "trait_method_dup", "parse_trait_body",
                     "trait_index_marker"]},
        {"name": "ct_ParseGeneric", "fields": ["p"],
         "traits": ["ParseGenericOps"],
         "methods": ["check_generic_bounds", "check_struct_bounds",
                     "check_trait_bounds", "tmpl_raw_scan",
                     "check_tmpl_value_positions"]},
        {"name": "ct_ParseEnum", "fields": ["p"],
         "traits": ["ParseEnumOps"],
         "methods": ["ped_early_tmpl", "ped_tparams", "ped_adt_variants",
                     "ped_enum_consts"]},
        {"name": "ct_ParseImpl", "fields": ["p"],
         "traits": ["ParseImplOps", "ParseFuncOps"],
         "methods": ["pim_sig_check", "pim_inherent", "pfun_proto",
                     "pii_new_impl"]},
        {"name": "ct_ParseBody", "fields": ["p"],
         "traits": ["ParseBodyOps", "ParseFieldOps"],
         "methods": ["parser_out_scan", "parser_register_field",
                     "parser_parse_field_def", "parser_parse_use_list"]},
    ]
    forbidden = ["trait_sig_text", "trait_method_dup", "parse_trait_body",
                 "check_generic_bounds",
                 "check_struct_bounds", "check_trait_bounds", "tmpl_raw_scan",
                 "check_tmpl_value_positions", "ped_tparams", "ped_adt_variants",
                 "ped_enum_consts", "pim_sig_check", "pim_inherent",
                 "pfun_proto", "pii_new_impl", "parser_out_scan",
                 "parser_register_field", "parser_parse_field_def",
                 "parser_parse_use_list"]
    allowed = {
        "ct_parse_bind", "parse_get", "ct_parse_set_path", "ct_parse_program",
        "ct_parse_skip_import", "ct_parse_fail", "ct_parse_fail_at",
        "ct_parse_fail_at_col", "ct_parse_fail_driver", "ct_parse_report",
        "ct_parse_set_json", "ct_parse_lex_next", "ct_parse_last_error",
        "ct_parse_clear_error", "ct_parse_io_call_count", "ct_parse_io_call_name",
        "ct_parse_io_call_unit", "ct_parse_io_call_known", "ct_parse_io_call_line",
        "parser_st_hook", "struct_name_text", "trait_default_edges",
        "tmpl_raw_receiver", "pp_is",
    }
    check_slice(PARSER, objects, forbidden, allowed)
    check_facade_split(code, PARSER, "Parser",
                       ["ParseOps", "ParseParamsOps", "ParseRecordDeclOps",
                        "ParseTypedefOps", "ParseImplDeclOps",
                        "ParseImplInstOps"])
    check_facade_split(code, PARSER, "ct_ParseDecl",
                       ["ParseDeclAheadOps", "ParseDeclOps", "ParseDeclDropOps"])


def stage3():
    print("== stage 3: Stmt sub-objects ==")
    objects = [
        {"name": "ct_StmtAgg", "fields": ["e"],
         "traits": ["StmtAggOps"],
         "methods": ["agg_lookahead_has_method", "agg_struct_index",
                     "parse_struct_agg_init"]},
        {"name": "ct_StmtOwn", "fields": ["e"],
         "traits": ["StmtOwnOps"],
         "methods": ["retire_before_return", "check_closure_assign",
                     "check_borrow_delete", "borrow_escape"]},
        {"name": "ct_StmtBrace", "fields": ["e"],
         "traits": ["StmtBraceOps"],
         "methods": ["parse_vec_brace_init", "parse_map_brace_init"]},
        {"name": "ct_StmtAssign", "fields": ["e"],
         "traits": ["StmtAssignOps"],
         "methods": ["pdn_bind_local", "pdn_brace_init", "pes_compound"]},
        {"name": "ct_StmtSpecial", "fields": ["e"],
         "traits": ["StmtSpecialOps", "StmtSpecialAttrOps"],
         "methods": ["stmt_ps_return", "stmt_ps_defer", "stmt_ps_break",
                     "stmt_ps_alignas"]},
    ]
    forbidden = ["agg_lookahead_has_method", "parse_struct_agg_init",
                 "retire_before_return", "check_closure_assign",
                 "check_borrow_delete", "borrow_escape", "parse_vec_brace_init",
                 "parse_map_brace_init", "pdn_bind_local", "pdn_brace_init",
                 "pes_compound", "stmt_ps_return", "stmt_ps_defer",
                 "stmt_ps_break", "stmt_ps_alignas"]
    allowed = {"ct_stmt_bind", "stmt_get", "agg_span_end"}
    check_slice(STMT, objects, forbidden, allowed)
    check_facade_split(blank(read(STMT)), STMT, "Stmt",
                       ["StmtOps", "StmtFormOps", "StmtDeclNodeOps"],
                       use_code=blank(read(STMT_CORE)))


IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_:]+)\s*;", re.M)


def scan_cycles():
    print("== import graph (REF-3 B4: no cycle) ==")
    files = {}
    for base in (UNIT, os.path.join(ROOT, "lib", "core")):
        for dirpath, _dirs, names in os.walk(base):
            for name in names:
                if name.endswith(".ct"):
                    stem = name[:-5]
                    if stem.endswith(".h") or stem.endswith(".m"):
                        stem = stem[:-2]
                    files.setdefault(stem, []).append(os.path.join(dirpath, name))
    edges = {}
    for stem, paths in files.items():
        deps = []
        for p in paths:
            for m in IMPORT_RE.finditer(read(p)):
                dep = m.group(1).rsplit("::", 1)[-1]
                if dep in files and dep != stem:
                    deps.append(dep)
        edges[stem] = sorted(set(deps))
    state = {}
    stack = []
    cycles = []

    def dfs(node):
        state[node] = 1
        stack.append(node)
        for nxt in edges.get(node, []):
            if state.get(nxt) == 1:
                cycles.append(stack[stack.index(nxt):] + [nxt])
                return True
            if state.get(nxt) is None and dfs(nxt):
                return True
        stack.pop()
        state[node] = 2
        return False

    for node in sorted(edges):
        if state.get(node) is None:
            if dfs(node):
                break
    if cycles:
        bad("the compiler import graph is acyclic", " -> ".join(cycles[0]))
    else:
        ok("the compiler import graph is acyclic (%d units, %d edges)"
           % (len(edges), sum(len(v) for v in edges.values())))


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


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def run(cmd, cwd, env):
    return subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE)


def make_compiler(work, env):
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


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", type=int, choices=(1, 2, 3), default=3)
    ap.add_argument("--behaviour-only", action="store_true")
    ap.add_argument("--structure-only", action="store_true")
    a = ap.parse_args(argv)
    if not a.behaviour_only:
        stage1()
        if a.stage >= 2:
            stage2()
        if a.stage >= 3:
            stage3()
        scan_cycles()
    work = tempfile.mkdtemp(prefix="ref3o5.")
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
        print("check_grammar_objects: FAIL (%d of %d)"
              % (len(FAILS), PASSES + len(FAILS)))
        return 1
    print("check_grammar_objects: OK (%d checks)" % PASSES)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
