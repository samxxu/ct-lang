#!/usr/bin/env python3
"""check_o711_units.py - REF-3c O7.11 tagged-only `pure` closeout (shapes).

O7.11 closes the 26 remaining `pure` exceptions in the three tagged-only
units.  None of them may become an instance method (their types are already
over the 12-method cap), so they move to explicit static-only namespaces:

  * `AmalgamWriter`: 16 -> `ct_AmalgamWriterTextNs` / `ct_AmalgamWriterScanNs`;
  * `Module`: `br_status_code`/`import_file_exists_cs` -> `ct_ModuleNs`, while
    `mod_visible_alias_reaches` is passed as a Ct function pointer and stays a
    free `callback`;
  * `EmitWriters`: 7 -> `ct_EmitWritersNs`.

When all three land: `pure` == 0, legacy == 0, and the baseline has no data
rows at all (only its comment header).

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

LANDED = ["AmalgamWriter", "Module", "EmitWriters"]

UNIT_PATH = {
    "AmalgamWriter": "build/AmalgamWriter.h.ct",
    "Module": "build/Module.h.ct",
    "EmitWriters": "emit/EmitWriters.h.ct",
}

UNITS = {
    "AmalgamWriter": {
        "amal_space": ("amal_space", "ct_AmalgamWriterTextNs", True),
        "amal_ident_start": ("amal_ident_start", "ct_AmalgamWriterTextNs", True),
        "amal_ident": ("amal_ident", "ct_AmalgamWriterTextNs", True),
        "amal_dup": ("amal_dup", "ct_AmalgamWriterTextNs", True),
        "norm_eq": ("norm_eq", "ct_AmalgamWriterTextNs", True),
        "strip_attr": ("strip_attr", "ct_AmalgamWriterTextNs", True),
        "is_keyword": ("is_keyword", "ct_AmalgamWriterTextNs", True),
        "item_name": ("item_name", "ct_AmalgamWriterTextNs", True),
        "text_is_forward": ("text_is_forward", "ct_AmalgamWriterTextNs", True),
        "text_is_type": ("text_is_type", "ct_AmalgamWriterTextNs", True),
        "text_is_def": ("text_is_def", "ct_AmalgamWriterTextNs", True),
        "seek_nl": ("seek_nl", "ct_AmalgamWriterScanNs", True),
        "next_item": ("next_item", "ct_AmalgamWriterScanNs", True),
        "item_copy": ("item_copy", "ct_AmalgamWriterScanNs", True),
        "tr_is_ident_start": ("tr_is_ident_start", "ct_AmalgamWriterScanNs", True),
        "tr_is_ident": ("tr_is_ident", "ct_AmalgamWriterScanNs", True),
    },
    "Module": {
        "br_status_code": ("br_status_code", "ct_ModuleNs", True),
        "import_file_exists_cs": ("import_file_exists_cs", "ct_ModuleNs", True),
    },
    "EmitWriters": {
        "cond_ctype_rank": ("cond_ctype_rank", "ct_EmitWritersNs", True),
        "em_cast_target_non_scalar": ("em_cast_target_non_scalar", "ct_EmitWritersNs", True),
        "emit_find_group": ("emit_find_group", "ct_EmitWritersNs", True),
        "path_base_ptr": ("path_base_ptr", "ct_EmitWritersNs", True),
        "em_cast_operand_primary": ("em_cast_operand_primary", "ct_EmitWritersNs", True),
        "em_cast_write": ("em_cast_write", "ct_EmitWritersNs", True),
        "em_postfix_base": ("em_postfix_base", "ct_EmitWritersNs", True),
    },
}

ALLOWED_FREE = {unit: {} for unit in UNIT_PATH}
ALLOWED_FREE["AmalgamWriter"] = {
    "ct_amalgam_merge_header_to": "ffi",
    "ct_amalgam_header": "ffi",
    "ct_amalgam_merge_source_to": "ffi",
    "ct_amalgam_source": "ffi",
    "ct_amalgam_single": "ffi",
    "ct_amalgam_free": "ffi",
    "ct_amalgam_trim_runtime": "ffi",
    "ct_amalgam_trim_units": "ffi",
    "ct_amalgam_trim_vtables": "ffi",
    "ct_amalgam_trim_single": "ffi",
    "ct_amalgam_trim_compile": "ffi",
    "ct_amalgam_trim_user": "ffi",
    "ct_amalgam_strip_tags": "ffi",
}
ALLOWED_FREE["Module"] = {
    "ct_module_free_flags": "entry",
    "ct_module_io_mask": "entry",
    "ct_module_bind": "entry",
    "mod_visible_alias_reaches": "callback",
}
ALLOWED_FREE["EmitWriters"] = {
    "oh_emit_expr": "callback",
    "oh_emit_indent": "callback",
    "oh_emit_hoists": "callback",
    "oh_emit_type_name_dims": "callback",
    "oh_hoist_rvalue": "callback",
    "oh_fail_from": "callback",
    "oh_node_mentions": "callback",
    "oh_export_name": "callback",
    "oh_prefix": "callback",
    "oh_text_place_p": "callback",
    "oh_view_ret": "callback",
    "oh_text_has_word": "callback",
    "oh_life_needs_handle_guard": "callback",
    "oh_is_builtin_box": "callback",
    "own_host": "entry",
}

PREEXISTING = {unit: set() for unit in UNIT_PATH}
PREEXISTING["AmalgamWriter"] = {"AmalgamWriter", "ct_AmalgamTrim",
                                 "ct_amal_buf", "ct_amal_list", "ct_tr_names"}
PREEXISTING["Module"] = {"Module", "ct_ModuleBuild", "ct_ModuleCc",
                         "ct_ModuleFinish", "ct_ModuleLayout", "ct_ModuleLoad",
                         "ct_ModuleOptions", "ct_ModulePaths", "ct_ModuleScan",
                         "ct_ModuleUnits"}
PREEXISTING["EmitWriters"] = {"EmitBuf", "Emitter", "ct_EmitArgTemp",
                              "ct_EmitCall", "ct_EmitCallTail", "ct_EmitClosure",
                              "ct_EmitCond", "ct_EmitControl", "ct_EmitExpr",
                              "ct_EmitExprKind", "ct_EmitFunc", "ct_EmitHoist",
                              "ct_EmitInit", "ct_EmitInline", "ct_EmitMatch",
                              "ct_EmitNode", "ct_EmitRecipe", "ct_EmitStmtDecl",
                              "ct_EmitStmtMisc", "ct_EmitSupport", "ct_EmitTry"}

ALL = ["AmalgamWriter", "Module", "EmitWriters"]


def header_of(src, fn):
    lines = src.splitlines()
    return " ".join(lines[fn["hdr_line"] - 1:fn["line"] - 1]).strip()


def main():
    errors = []
    scanned = {u["path"]: u for u in inv.scan(ROOT)}
    tsv = open(os.path.join(ROOT, "selfhost", "types.tsv"),
               encoding="utf-8").read()
    baseline_path = os.path.join(ROOT, "tools", "gates", "ct-free-baseline.tsv")
    baseline = open(baseline_path, encoding="utf-8").read()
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
            cats = [x[0] for x in labels]
            if "pure" in cats:
                errors.append("%s:%d: '%s' still carries a pure tag"
                              % (rel, f["line"], f["name"]))
                continue
            want_label = allowed_free.get(f["name"])
            if want_label is None or cats != [want_label]:
                errors.append("%s:%d: '%s' is still an untagged free function"
                              % (rel, f["line"], f["name"]))
        want = UNITS.get(unit, {})
        owners = {v[1] for v in want.values() if v is not None}
        pre = PREEXISTING.get(unit, set())
        for old, spec in sorted(want.items()):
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
        for owner in sorted({v[1] for v in want.values() if v is not None}):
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
        legacy = 0
        pure = 0
        for rel, u in scanned.items():
            lines = open(os.path.join(ROOT, rel),
                         encoding="utf-8").read().splitlines()
            for f in u["functions"]:
                if f["kind"] != "free":
                    continue
                cats = [x[0] for x in labels_for(lines,
                                                 max(0, f["hdr_line"] - 1))]
                if not cats:
                    legacy += 1
                if "pure" in cats:
                    pure += 1
        if legacy != 0:
            errors.append("legacy free functions is %d, expected 0" % legacy)
        if pure != 0:
            errors.append("pure free functions is %d, expected 0" % pure)
        data = [l for l in baseline.splitlines()
                if l.strip() and not l.lstrip().startswith("#")]
        if data:
            errors.append("ct-free-baseline still has %d data row(s)" % len(data))
    for e in errors:
        print("check_o711_units: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o711_units: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o711_units: ok (%d landed unit(s); O7.11 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
