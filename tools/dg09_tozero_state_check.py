#!/usr/bin/env python3
"""SH-209 DG-09 stage II tail: all remaining (b) singleton stores are
function-local statics (D-117 / D-119), leaving only the out-of-scope `g_pkg`.

This stage closes the migratable (b) set to one entry: `pkg/PkgText.h.ct`'s
`pub struct Pkg g_pkg;` is cross-unit and touches the ABI surface, so D-117
leaves it for a separate decision card.

Usage: dg09_tozero_state_check.py --check | --selftest
Exit: 0 pass, 1 violation, 2 usage/environment error.
"""
import argparse
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

RETIRED = {
    "selfhost/ct-ast/build/Module.h.ct": ["g_mslices", "g_module"],
    "selfhost/ct-ast/cli/Driver.h.ct": ["g_driver"],
    "selfhost/ct-ast/diag/Diag.h.ct": ["g_diag"],
    "selfhost/ct-ast/emit/EmitWriters.h.ct": [
        "g_slices", "g_stmtdecl", "g_func", "g_control", "g_misc", "g_match",
        "g_recipe", "g_closure", "g_node", "g_support", "g_own_host"],
    "selfhost/ct-ast/emit/Emitter.h.ct": ["g_emit"],
    "selfhost/ct-ast/emit/Init.type.ct": ["g_init"],
    "selfhost/ct-ast/grammar/Expr.h.ct": ["g_chain", "g_expr"],
    "selfhost/ct-ast/grammar/MapBuild.h.ct": ["g_mapbuild"],
    "selfhost/ct-ast/grammar/ParseSupport.h.ct": ["g_sem"],
    "selfhost/ct-ast/grammar/ParseUnit.h.ct": [
        "g_pe_arena", "g_pe_lex", "g_pe_stream", "g_pe_parse", "g_pe_sup",
        "g_pe_sym", "g_ct_cnames"],
    "selfhost/ct-ast/grammar/Parser.h.ct": ["g_parse", "g_parse_decl"],
    "selfhost/ct-ast/grammar/Stmt.h.ct": ["g_stmt"],
    "selfhost/ct-ast/grammar/StmtMatch.type.ct": ["g_pat"],
    "selfhost/ct-ast/grammar/TypeChk.type.ct": ["g_chk"],
    "selfhost/ct-ast/lir/CleanupPlanner.type.ct": ["g_lw_cleanup_ops"],
    "selfhost/ct-ast/lir/LModule.type.ct": ["g_lir"],
    "selfhost/ct-ast/lir/LirExpect.type.ct": ["g_lver2_view"],
    "selfhost/ct-ast/lir/Lower.h.ct": [
        "g_lwhost1_state", "g_lwhost2_view", "g_lw_proto"],
    "selfhost/ct-ast/lir/LowerExpr.type.ct": ["g_lw_step"],
    "selfhost/ct-ast/lir/LowerStmt.type.ct": ["g_lw_stmt_step"],
    "selfhost/ct-ast/lir/LowerTypes.type.ct": ["g_lw_types_step"],
    "selfhost/ct-ast/semantics/CheckEntry.type.ct": ["g_ce_ty", "g_ce_mem"],
    "selfhost/ct-ast/semantics/ParseEntry.h.ct": ["g_sem"],
    "selfhost/ct-ast/semantics/TraitSlot.type.ct": ["g_trait_slot_sym"],
    "selfhost/ct-ast/source/Intern.h.ct": ["g_ct_dir_cnames"],
    "selfhost/ct-ast/symbols/Symbols.type.ct": [
        "g_msig_template", "g_structdef_template", "g_structtmpl_template",
        "g_symbols_template"],
    "selfhost/ct-ast/tir/TBuilder.type.ct": ["g_tb"],
    "selfhost/ct-ast/tir/Verifier.type.ct": ["g_verifier"],
}

MUST_HAVE = {
    "selfhost/ct-ast/build/Module.h.ct": [
        "static struct Module module_session;",
        "static struct ModuleSlices mslices_session;",
    ],
    "selfhost/ct-ast/cli/Driver.h.ct": [
        "static struct Driver d;", "driver_session()"],
    "selfhost/ct-ast/diag/Diag.h.ct": [
        "static struct Diag diag_session;", "DiagStats::get()"],
    "selfhost/ct-ast/emit/EmitWriters.h.ct": [
        "struct EmitSlices slices;",
        "static struct EmitWritersNs writers_ns_session;",
        "static struct OwnHost own_host_session;",
        "static struct EmitStmtDecl stmtdecl_session;",
        "static struct EmitSupport support_session;",
    ],
    "selfhost/ct-ast/emit/Emitter.h.ct": [
        "static struct Emitter emitter_session;", "EmitBind::get()"],
    "selfhost/ct-ast/emit/Init.type.ct": [
        "static struct Init init_session;", "Init::get()"],
    "selfhost/ct-ast/grammar/Expr.h.ct": [
        "static struct Expr expr_session;",
        "static struct ExprChain chain_session;", "Expr::get()"],
    "selfhost/ct-ast/grammar/MapBuild.h.ct": [
        "static struct MapBuild mapbuild_session;", "MapBuild::get()"],
    "selfhost/ct-ast/grammar/ParseSupport.h.ct": [
        "static struct PsSem *s;", "PsSem::get()"],
    "selfhost/ct-ast/grammar/ParseUnit.h.ct": [
        "struct Arena *pe_arena;", "struct TokenStream pe_stream;",
        "pub struct UnitCNameRow", "struct UnitCNameRow ct_cnames[512];"],
    "selfhost/ct-ast/grammar/Parser.h.ct": [
        "static struct Parser parser_session;",
        "static struct ParseDecl parse_decl_session;"],
    "selfhost/ct-ast/grammar/Stmt.h.ct": [
        "static struct Stmt stmt_session;"],
    "selfhost/ct-ast/grammar/StmtMatch.type.ct": [
        "struct PatCtx pat;", "static struct StmtMatchNs stmt_match_ns_session;"],
    "selfhost/ct-ast/grammar/TypeChk.type.ct": [
        "struct ChkHost *chk;", "static struct TypeChkNs type_chk_ns_session;"],
    "selfhost/ct-ast/lir/CleanupPlanner.type.ct": [
        "static struct LwCleanupOps ops_session;"],
    "selfhost/ct-ast/lir/LModule.type.ct": [
        "static struct LModule lmodule_session;"],
    "selfhost/ct-ast/lir/LirExpect.type.ct": [
        "static struct LverNs2 lver2_session;"],
    "selfhost/ct-ast/lir/Lower.h.ct": [
        "static struct LwHostNs1 lwhost1_session;",
        "static struct LwHostNs2 lwhost2_session;",
        "static struct LowerSession lw_proto_session;"],
    "selfhost/ct-ast/lir/LowerExpr.type.ct": [
        "static struct LwStep lw_step_session;"],
    "selfhost/ct-ast/lir/LowerStmt.type.ct": [
        "static struct LwStmtStep lw_stmt_step_session;"],
    "selfhost/ct-ast/lir/LowerTypes.type.ct": [
        "static struct LwTypesStep lw_types_step_session;"],
    "selfhost/ct-ast/semantics/CheckEntry.type.ct": [
        "TypeCheck::type_get()", "Memory::get()"],
    "selfhost/ct-ast/semantics/ParseEntry.h.ct": [
        "static struct PsSem sem_session;"],
    "selfhost/ct-ast/semantics/TraitSlot.type.ct": [
        "static struct TraitSlot trait_slot_session;"],
    "selfhost/ct-ast/source/Intern.h.ct": [
        "pub struct CtDirCName", "struct CtDirCName ct_dir_cnames[512];"],
    "selfhost/ct-ast/symbols/Symbols.type.ct": [
        "static struct MethodSig msig_template_session;",
        "static struct StructDef structdef_template_session;",
        "static struct StructTmpl structtmpl_template_session;",
        "static struct Symbols symbols_template_session;"],
    "selfhost/ct-ast/tir/TBuilder.type.ct": [
        "static struct TBuilder tb_session;"],
    "selfhost/ct-ast/tir/Verifier.type.ct": [
        "TModule::get()->verifier_quiet", "verifier_errors"],
}

_DG09 = None
def _dg09():
    global _DG09
    if _DG09 is None:
        spec = importlib.util.spec_from_file_location(
            "check_dg09_scope", os.path.join(HERE, "check-dg09-scope.py"))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        _DG09 = mod
    return _DG09


def check_file(path, src, dg=None):
    fails = []
    if dg is None:
        dg = _dg09()
    code = dg.preprocess(src)
    for name in RETIRED.get(path, []):
        if re.search(r"\b" + re.escape(name) + r"\b", code):
            fails.append("%s: retired %s is still in the code" % (path, name))
    for snippet in MUST_HAVE.get(path, []):
        if snippet not in src:
            fails.append("%s: missing holder %r" % (path, snippet))
    if path == "selfhost/ct-ast/pkg/PkgText.h.ct" and "pub struct Pkg g_pkg;" not in src:
        fails.append("pkg/PkgText.h.ct: out-of-scope g_pkg definition is missing")
    return fails


def check_texts(texts):
    fails = []
    dg = _dg09()
    for path in RETIRED:
        src = texts.get(path)
        if src is None:
            fails.append("missing target: " + path)
            continue
        fails.extend(check_file(path, src, dg))
    pkg = texts.get("selfhost/ct-ast/pkg/PkgText.h.ct", "")
    fails.extend(check_file("selfhost/ct-ast/pkg/PkgText.h.ct", pkg, dg))
    return fails


def load_tree():
    texts = {}
    for path in list(RETIRED) + ["selfhost/ct-ast/pkg/PkgText.h.ct"]:
        texts[path] = open(os.path.join(ROOT, path), encoding="utf-8").read()
    return texts


def selftest():
    texts = load_tree()
    bad = check_texts(texts)
    if bad:
        print("dg09_tozero selftest: positive failed:", bad[:3])
        return 1
    dg = _dg09()
    for path, names in RETIRED.items():
        for name in names:
            mutated = "static struct ProbeRetired %s;\n" % name + texts[path]
            if not check_file(path, mutated, dg):
                print("dg09_tozero selftest: negative passed unexpectedly:",
                      path + ":" + name)
                return 1
    pkgpath = "selfhost/ct-ast/pkg/PkgText.h.ct"
    mutated = texts[pkgpath].replace("pub struct Pkg g_pkg;", "")
    if not check_file(pkgpath, mutated, dg):
        print("dg09_tozero selftest: negative passed unexpectedly: g_pkg removed")
        return 1
    print("dg09_tozero selftest: ok (positive + one retired-name negative per %d migration point + g_pkg negative)"
          % sum(len(v) for v in RETIRED.values()))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        return selftest()
    if not a.check:
        ap.print_help()
        return 2
    fails = check_texts(load_tree())
    if fails:
        for f in fails:
            print("dg09_tozero_state_check: FAIL: " + f)
        return 1
    print("dg09_tozero_state_check: ok (no retired (b) file-scope store remains; only g_pkg stays out of scope)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
