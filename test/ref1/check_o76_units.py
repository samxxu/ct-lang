#!/usr/bin/env python3
"""check_o76_units.py - REF-3c O7.6 diag/symbols/source closeout (shapes).

O7.6 closes the ten diagnostic, symbol-table and source-position units.  The
shape follows the batch rulings:

  * `Symbols` is methodized per D-045/D-064: the nine table accessors become
    `Symbols` instance methods (`s->scope()`), `symbols_new` becomes
    `Symbols::new`, the 14 row helpers are inlined and the 6 static helpers
    move into the private `ct_SymRows`; the 1,058 chained call sites keep the
    `sym_*(s)->...` shape (they are only re-spelled at the accessor).
  * `Diag` must not grow its 31-method face; its `Pos` entries land on two
    <=12 static namespaces, the counter/config entries on a third, and the
    `FILE *` location sink stays a free `callback`.
  * the `source` helpers land on static namespaces; the variadic C entries
    stay free `ffi` (a method would emit the D035-W1 warning at every call
    site and change the compiler's own diagnostics).
  * `DiagRegistry` and `SymbolsTypeText` are row units, so their helpers land
    on static namespaces too.

`LANDED` names the units already converted; every landed unit must have no
untagged free function, each old free function must be gone, and each new
owner must carry the expected method/static.  When the last unit lands the
global baseline is checked too (608 -> 474).

Exit: 0 green, 1 a shape mismatch.
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "gates"))
import p85_inventory as inv  # noqa: E402
from free_fn_check import labels_for  # noqa: E402

LANDED = ["Pos", "Span", "LineIndex", "SourceFile", "Intern", "Sh", "DiagRegistry", "Diag", "SymbolsTypeText", "Symbols"]

UNIT_PATH = {
    "Pos": "source/Pos.h.ct",
    "Span": "source/Span.h.ct",
    "LineIndex": "source/LineIndex.h.ct",
    "SourceFile": "source/SourceFile.h.ct",
    "Intern": "source/Intern.h.ct",
    "Sh": "source/Sh.h.ct",
    "DiagRegistry": "diag/DiagRegistry.h.ct",
    "SymbolsTypeText": "symbols/SymbolsTypeText.h.ct",
    "Diag": "diag/Diag.h.ct",
    "Symbols": "symbols/Symbols.h.ct",
}

# unit -> {old free function: (new method, owner, static) | None}
# None means the helper is inlined away and must not survive as a function.
UNITS = {
    "Pos": {
        "pos_new": ("new", "ct_PosNs", True),
        "pos_eq": ("eq", "ct_PosNs", True),
    },
    "Span": {
        "span_new": ("new", "ct_SpanNs", True),
        "span_eq": ("eq", "ct_SpanNs", True),
        "span_cols": ("cols", "ct_SpanNs", True),
    },
    "LineIndex": {
        "line_index_init": ("init", "ct_LineIndexNs", True),
        "line_index_free": ("dispose", "ct_LineIndexNs", True),
        "line_index_push": ("push", "ct_LineIndexNs", True),
        "line_index_build": ("build", "ct_LineIndexNs", True),
        "line_index_pos": ("pos", "ct_LineIndexNs", True),
        "line_index_offset": ("offset", "ct_LineIndexNs", True),
    },
    "SourceFile": {
        "source_file_new": ("new", "ct_SourceFileNs", True),
        "source_file_free": ("release", "ct_SourceFileNs", True),
        "source_file_pos": ("pos", "ct_SourceFileNs", True),
        "source_file_offset": ("offset", "ct_SourceFileNs", True),
        "source_file_span": ("span", "ct_SourceFileNs", True),
        "source_file_slice": ("slice", "ct_SourceFileNs", True),
    },
    "Intern": {
        "ct_intern_hash": ("hash", "ct_InternNs", True),
        "ct_intern": ("intern", "ct_InternNs", True),
        "ct_intern_len": ("intern_len", "ct_InternNs", True),
        "ct_intern_join": ("join", "ct_InternNs", True),
        "ct_internf": None,
        "ct_intern_reset": ("reset", "ct_InternNs", True),
    },
    "Sh": {
        "ct_text_need": ("need", "ct_TextNs", True),
        "ct_text_init": ("init", "ct_TextNs", True),
        "ct_text_reset": ("reset", "ct_TextNs", True),
        "ct_text_cat": ("cat", "ct_TextNs", True),
        "ct_text_printf": None,
        "ct_text_fmt": None,
        "ct_text_dup": ("copy", "ct_TextNs", True),
        "ct_scratch_die": ("die", "ct_ScratchNs", True),
        "ct_scratch_keep": ("keep", "ct_ScratchNs", True),
        "ct_scratch_fmt": None,
        "ct_scratch_dup": ("scratch_dup", "ct_ScratchNs", True),
        "ct_scratch_alloc": ("scratch_alloc", "ct_ScratchNs", True),
        "ct_scratch_free_all": ("scratch_free_all", "ct_ScratchNs", True),
        "ct_text_quote": ("quote", "ct_TextNs", True),
        "ct_text_free": ("release", "ct_TextNs", True),
        "ct_sh_quote": ("sh_quote", "ct_TextNs", True),
        "ct_product_open": ("product_open", "ct_ScratchNs", True),
        "ct_comment_text": ("comment_text", "ct_ScratchNs", True),
        "strstr_c": ("find_sub", "ct_ScratchNs", True),
        "ct_stable_path": ("stable_path", "ct_ScratchNs", True),
    },
    "DiagRegistry": {
        "ct_diag_code_for_error": ("code_for_error", "ct_DiagCodeNs", True),
        "ct_diag_warn_code": ("warn_code", "ct_DiagCodeNs", True),
    },
    "SymbolsTypeText": {
        "adt_strip_type": ("adt_strip", "ct_TypeTextNs", True),
        "adt_strip_type_text": ("adt_strip_text", "ct_TypeTextNs", True),
        "ct_generic_subst": ("generic_subst", "ct_TypeTextNs", True),
        "ct_rows_reserve": ("rows_reserve", "ct_TypeInstNs", True),
        "ct_text_rows_reserve": ("text_rows_reserve", "ct_TypeInstNs", True),
        "ct_inst_arg_count": ("inst_arg_count", "ct_TypeInstNs", True),
        "inst_enc_one_text": ("enc_one_text", "ct_TypeInstNs", True),
        "ct_inst_encode_text": ("inst_encode_text", "ct_TypeInstNs", True),
        "ct_inst_encode": ("inst_encode", "ct_TypeInstNs", True),
        "ct_inst_split": ("inst_split", "ct_TypeInstNs", True),
        "ct_is_container_type": ("is_container", "ct_TypeTextNs", True),
        "ct_is_string_value_type": ("is_string_value", "ct_TypeTextNs", True),
        "ct_type_canon": ("type_canon", "ct_TypeTextNs", True),
        "ct_type_canon_text": ("type_canon_text", "ct_TypeTextNs", True),
        "ct_generic_subst_text": ("generic_subst_text", "ct_TypeTextNs", True),
        "ct_row_set": ("row_set", "ct_TypeInstNs", True),
        "generic_tag_prefix": ("tag_prefix", "ct_TypeTextNs", True),
        "generic_word_char": ("word_char", "ct_TypeTextNs", True),
        "impl_arg_canon_text": ("impl_arg_canon", "ct_TypeTextNs", True),
        "impl_pat_split": ("impl_pat_split", "ct_TypeInstNs", True),
        "inst_enc_one": ("enc_one", "ct_TypeInstNs", True),
        "meth_host_key": ("meth_host_key", "ct_TypeTextNs", True),
        "type_key_text_low": ("type_key_low", "ct_TypeInstNs", True),
    },
    "Diag": {
        "ct_sem_error": ("sem_error", "ct_DiagBanner", True),
        "ct_sem_note": ("sem_note", "ct_DiagBanner", True),
        "ct_type_fail": ("type_fail", "ct_DiagBanner", True),
        "ct_sig_warn": ("sig_warn", "ct_DiagBanner", True),
        "ct_arity_warn": ("arity_warn", "ct_DiagBanner", True),
        "ct_type_warn": ("type_warn", "ct_DiagBanner", True),
        "ct_amb_warn": ("amb_warn", "ct_DiagBanner", True),
        "ct_recv_warn": ("recv_warn", "ct_DiagBanner", True),
        "ct_loop_warn": ("loop_warn", "ct_DiagBanner", True),
        "ct_slice_warn": ("slice_warn", "ct_DiagWarn", True),
        "ct_name_warn": ("name_warn", "ct_DiagWarn", True),
        "ct_str_warn": ("str_warn", "ct_DiagWarn", True),
        "ct_iface_warn": ("iface_warn", "ct_DiagWarn", True),
        "ct_deprecated_warn": ("deprecated_warn", "ct_DiagWarn", True),
        "ct_std_shadow_warn": ("std_shadow_warn", "ct_DiagWarn", True),
        "ct_cycle_warn": ("cycle_warn", "ct_DiagWarn", True),
        "ct_cycle_limit_warn": ("cycle_limit_warn", "ct_DiagWarn", True),
        "ct_type_class_warn": ("type_class_warn", "ct_DiagWarn", True),
        "ct_leak_warn": ("leak_warn", "ct_DiagWarn", True),
        "ct_borrow_warn": ("borrow_warn", "ct_DiagWarn", True),
        "ct_diag_emit": ("emit_all", "ct_DiagCfg", True),
        "ct_diag_set_strict": ("strict", "ct_DiagCfg", True),
        "ct_diag_set_types_level": ("types_level", "ct_DiagCfg", True),
        "ct_diag_set_types_class": ("types_class", "ct_DiagCfg", True),
        "ct_diag_set_codes": ("codes", "ct_DiagCfg", True),
        "ct_diag_set_leaks_error": ("leaks_error", "ct_DiagCfg", True),
        "ct_diag_leaks_failed": ("leaks_failed", "ct_DiagCfg", True),
        "ct_type_class_assign": ("class_assign", "ct_DiagCfg", True),
        "ct_type_class_return": ("class_return", "ct_DiagCfg", True),
        "ct_type_class_container": ("class_container", "ct_DiagCfg", True),
        "ct_diag_reset": ("reset_all", "ct_DiagCfg", True),
        "ct_diag_nsem": ("nsem", "ct_DiagStats", True),
        "ct_diag_nwarn": ("nwarn", "ct_DiagStats", True),
        "diag_intern": ("intern", "ct_DiagStats", True),
        "diag_dup": ("dup", "ct_DiagStats", True),
        "diag_loc": None,
    },
    "Symbols": {
        "type_index_hash": ("type_index_hash", "ct_SymRows", True),
        "fnparam_rows_at": None,
        "fnparam_rows_push": None,
        "fn_rows_at": None,
        "fn_rows_push": None,
        "var_rows_at": None,
        "var_rows_push": None,
        "scope_rows_at": None,
        "scope_rows_push": None,
        "methparam_rows_at": None,
        "methparam_rows_push": None,
        "field_rows_at": None,
        "field_rows_push": None,
        "struct_rows_at": None,
        "struct_rows_push": None,
        "symbols_new": ("new", "Symbols", True),
        "sym_scope": ("scope", "Symbols", False),
        "sym_ctx": ("ctx", "Symbols", False),
        "sym_types": ("types", "Symbols", False),
        "sym_bares": ("bares", "Symbols", False),
        "sym_aliases": ("aliases", "Symbols", False),
        "sym_imports": ("imports", "Symbols", False),
        "sym_adt": ("adt", "Symbols", False),
        "sym_fns": ("fns", "Symbols", False),
        "sym_cnames": ("cnames", "Symbols", False),
        "sym_rows_ensure": ("rows_ensure", "ct_SymRows", True),
        "sym_free_char_rows": ("free_char_rows", "ct_SymRows", True),
        "sym_free_pset": ("free_pset", "ct_SymRows", True),
        "sym_free_fieldset": ("free_fieldset", "ct_SymRows", True),
        "impl_tparam": ("impl_tparam", "ct_SymRows", True),
    },
}

# Free functions that legitimately stay free: a variadic C entry (a method
# would emit D035-W1 at every call site and change the compiler's own
# diagnostics) or a FILE * sink kept out of the Diag method face.
ALLOWED_FREE = {
    "Intern": {"ct_internf": "ffi"},
    "Sh": {"ct_text_printf": "ffi", "ct_text_fmt": "ffi",
           "ct_scratch_fmt": "ffi"},
    "Diag": {"diag_loc": "callback"},
}

# Owners that predate the batch and are allowed to keep their methods.
PREEXISTING = {
    "Diag": {"Diag"},
    "Symbols": {
        "AdtReg", "AdtTable", "AliasExport", "AliasTable", "BareTable",
        "CNameTable", "FnRegistry", "ImplReg", "ImportAliasTable", "InstReg",
        "MethodSig", "ParseCtx", "Scope", "StructDef", "StructTmpl",
        "Symbols", "TmplReg", "TypeTable",
    },
}

ALL = ["Pos", "Span", "LineIndex", "SourceFile", "Intern", "Sh",
       "DiagRegistry", "SymbolsTypeText", "Diag", "Symbols"]


def header_of(src, fn):
    lines = src.splitlines()
    return " ".join(lines[fn["hdr_line"] - 1:fn["line"] - 1]).strip()


def main():
    errors = []
    scanned = {u["path"]: u for u in inv.scan(ROOT)}
    tsv = open(os.path.join(ROOT, "selfhost", "types.tsv"),
               encoding="utf-8").read()
    baseline = open(os.path.join(ROOT, "tools", "gates",
                                 "ct-free-baseline.tsv"),
                    encoding="utf-8").read()
    for unit in LANDED:
        rel = "selfhost/ct-ast/" + UNIT_PATH[unit]
        u = scanned.get(rel)
        if u is None:
            errors.append("%s: unit is missing" % rel)
            continue
        src = open(os.path.join(ROOT, rel), encoding="utf-8").read()
        fns = u["functions"]
        allowed_free = ALLOWED_FREE.get(unit, {})
        for f in fns:
            if f["kind"] != "free":
                continue
            labels = labels_for(src.splitlines(),
                                max(0, f["hdr_line"] - 1))
            want_label = allowed_free.get(f["name"])
            if want_label is None or not labels or labels[0][0] != want_label:
                errors.append("%s:%d: '%s' is still an untagged free function"
                              % (rel, f["line"], f["name"]))
        if "ct-free:" in src and unit not in ALLOWED_FREE:
            errors.append("%s: a ct-free tag is still present" % rel)
        want = UNITS[unit]
        owners = {v[1] for v in want.values() if v is not None and v[1] is not None}
        pre = PREEXISTING.get(unit, set())
        if (rel + "\t") in baseline:
            errors.append("%s: ct-free-baseline still pins the unit" % rel)
        for old, spec in sorted(want.items()):
            if any(f["kind"] == "free" and f["name"] == old for f in fns):
                if old not in allowed_free:
                    errors.append("%s: old free function '%s' survives"
                                  % (rel, old))
            if (spec is None or spec[0] != old) and old not in allowed_free:
                if any(f["name"] == old for f in fns):
                    errors.append("%s: old name '%s' still exists" % (rel, old))
            if spec is None:
                continue
            method, owner, is_static = spec
            cand = [f for f in fns
                    if f["name"] == method and f["kind"] == "method"
                    and (f.get("owner") or "") == owner]
            if not cand:
                errors.append("%s: method '%s' on %r (from '%s') is missing"
                              % (rel, method, owner, old))
                continue
            f = cand[0]
            static_seen = bool(re.search(r"\bstatic\b", header_of(src, f)))
            if static_seen != is_static:
                errors.append("%s: '%s' static is %r, expected %r"
                              % (rel, method, static_seen, is_static))
        for f in fns:
            if f["kind"] != "method":
                continue
            owner = f.get("owner") or ""
            if owner in pre or owner in owners:
                continue
            errors.append("%s:%d: '%s' has an unexpected owner %r"
                          % (rel, f["line"], f["name"], owner))
        counts = {}
        for f in fns:
            if f["kind"] == "method" and (f.get("owner") or "").startswith("ct_"):
                counts[f["owner"]] = counts.get(f["owner"], 0) + 1
        for owner in sorted({v[1] for v in want.values()
                             if v is not None and v[1] is not None
                             and v[1].startswith("ct_")}):
            n = counts.get(owner, 0)
            if n > 12:
                errors.append("%s: companion %s has %d methods (>12)"
                              % (rel, owner, n))
            if n == 0:
                errors.append("%s: companion %s carries no method"
                              % (rel, owner))
            if ("\t%s\t" % owner) not in tsv:
                errors.append("%s: companion %s is not declared in types.tsv"
                              % (UNIT_PATH[unit], owner))
    if sorted(LANDED) == sorted(ALL):
        free = 0
        tagged = 0
        for rel, u in scanned.items():
            lines = open(os.path.join(ROOT, rel),
                         encoding="utf-8").read().splitlines()
            for f in u["functions"]:
                if f["kind"] != "free":
                    continue
                free += 1
                if labels_for(lines, max(0, f["hdr_line"] - 1)):
                    tagged += 1
        legacy = free - tagged
        if legacy > 474:
            errors.append("legacy free functions is %d, above the O7.6 "
                          "exit 474" % legacy)
    for e in errors:
        print("check_o76_units: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o76_units: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o76_units: ok (%d landed unit(s); O7.6 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
