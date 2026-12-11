#!/usr/bin/env python3
"""check_o79_units.py - REF-3c O7.9 pkg closeout (shapes).

O7.9 closes the seven `pkg` units.  The shape follows the batch rules:

  * every pkg record is a `row`, so helpers land on explicit static-only
    namespaces (`ct_<Unit>Ns`) split to stay <=12 methods;
  * `ct_pkg_*` stay free `ffi` (the historical C ABI command surface) and the
    two `ct_index_*` command entries stay free `entry`; nothing else stays
    free;
  * self-recursive helpers (`sha_collect`, `pkgo_copy_tree`) get a trait
    declaration as the forward prototype (B8), with a static public wrapper so
    call sites and the ABI stay unchanged.

`LANDED` grows one unit per red/green pair.  When the last unit lands the
batch exit (190 -> 87) is checked too.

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

LANDED = ["PkgIndex", "PkgGit", "PkgLock", "PkgText", "Pkg", "PkgStore", "PkgMeta"]

UNIT_PATH = {
    "PkgIndex": "pkg/PkgIndex.h.ct",
    "PkgGit": "pkg/PkgGit.h.ct",
    "PkgLock": "pkg/PkgLock.h.ct",
    "PkgText": "pkg/PkgText.h.ct",
    "Pkg": "pkg/Pkg.h.ct",
    "PkgStore": "pkg/PkgStore.h.ct",
    "PkgMeta": "pkg/PkgMeta.h.ct",
}

UNITS = {
    "PkgIndex": {
        "index_err_add": ("index_err_add", "ct_IndexModelNs", True),
        "index_json_str": ("index_json_str", "ct_IndexModelNs", True),
        "index_json_err_list": ("index_json_err_list", "ct_IndexModelNs", True),
        "index_io_fail": ("index_io_fail", "ct_IndexModelNs", True),
        "index_name_ok": ("index_name_ok", "ct_IndexModelNs", True),
        "index_version_ok": ("index_version_ok", "ct_IndexModelNs", True),
    },
    "PkgGit": {
        "pkgo_git_diag": ("pkgo_git_diag", "ct_PkgGitNs", True),
        "pkgo_scrub": ("pkgo_scrub", "ct_PkgGitNs", True),
        "pkgo_git_avail": ("pkgo_git_avail", "ct_PkgGitNs", True),
        "pkgo_sh_quote": ("pkgo_sh_quote", "ct_PkgGitNs", True),
        "pkgo_sh_quote_flags": ("pkgo_sh_quote_flags", "ct_PkgGitNs", True),
        "pkgo_git_run": ("pkgo_git_run", "ct_PkgGitNs", True),
        "pkgo_read_line_of": ("pkgo_read_line_of", "ct_PkgGitNs", True),
        "pkgo_git_pick_tag": ("pkgo_git_pick_tag", "ct_PkgGitNs", True),
    },
    "PkgLock": {
        "pkgo_lock_reserve": ("pkgo_lock_reserve", "ct_PkgLockNs", True),
        "pkg_lockrows_ensure": ("pkg_lockrows_ensure", "ct_PkgLockNs", True),
        "pkg_lockparsed_ensure": ("pkg_lockparsed_ensure", "ct_PkgLockNs", True),
        "pkg_ptrrows_ensure": ("pkg_ptrrows_ensure", "ct_PkgLockNs", True),
        "pkgo_recs_ensure": ("pkgo_recs_ensure", "ct_PkgLockNs", True),
        "pkg_verify_lock": ("pkg_verify_lock", "ct_PkgLockNs", True),
        "pkg_lock_keep": ("pkg_lock_keep", "ct_PkgLockNs", True),
        "pkg_update": ("pkg_update", "ct_PkgLockNs", True),
        "pkg_update_v2": ("pkg_update_v2", "ct_PkgLockNs", True),
        "pkg_verify": ("pkg_verify", "ct_PkgLockNs", True),
        "pkg_verify_strict": ("pkg_verify_strict", "ct_PkgLockNs", True),
        "manifest_strict_default": ("manifest_strict_default", "ct_PkgLockNs", True),
    },
    "PkgText": {
        "pkg_text_printf": ("pkg_text_printf", "ct_PkgTextNs", True),
        "pkg_text_setf": ("pkg_text_setf", "ct_PkgTextNs", True),
        "pkg_pathf": ("pkg_pathf", "ct_PkgTextNs", True),
        "pkgo_append_words": ("pkgo_append_words", "ct_PkgTextNs", True),
        "pkgo_owned_alloc": ("pkgo_owned_alloc", "ct_PkgTextNs", True),
        "pkgo_owned_grow": ("pkgo_owned_grow", "ct_PkgTextNs", True),
        "pkgo_owned_free": ("pkgo_owned_free", "ct_PkgTextNs", True),
        "pkgo_text_grow": ("pkgo_text_grow", "ct_PkgTextNs", True),
        "pkgo_text_begin": ("pkgo_text_begin", "ct_PkgTextBufNs", True),
        "pkgo_text_cat": ("pkgo_text_cat", "ct_PkgTextBufNs", True),
        "pkgo_text_quote": ("pkgo_text_quote", "ct_PkgTextBufNs", True),
        "pkgo_text_dupn": ("pkgo_text_dupn", "ct_PkgTextBufNs", True),
        "pkgo_text_dup": ("pkgo_text_dup", "ct_PkgTextBufNs", True),
        "pkgo_row": ("pkgo_row", "ct_PkgTextBufNs", True),
        "pkgo_text_fgets": ("pkgo_text_fgets", "ct_PkgTextBufNs", True),
    },
    "Pkg": {
        "pkg_index_verify": ("pkg_index_verify", "ct_PkgCommandNs", True),
        "pir_parse_args": ("pir_parse_args", "ct_PkgCommandNs", True),
        "pir_load_rows": ("pir_load_rows", "ct_PkgCommandNs", True),
        "pir_print_errors": ("pir_print_errors", "ct_PkgCommandNs", True),
        "pir_sort_rows": ("pir_sort_rows", "ct_PkgCommandNs", True),
        "pir_format_rows": ("pir_format_rows", "ct_PkgCommandNs", True),
        "pir_check_index": ("pir_check_index", "ct_PkgCommandNs", True),
        "pir_write_index": ("pir_write_index", "ct_PkgCommandNs", True),
        "pkg_index_refresh": ("pkg_index_refresh", "ct_PkgCommandNs", True),
        "ct_pkg_lock_roots": ("ct_pkg_lock_roots", "ct_PkgCommandNs", True),
    },
    "PkgStore": {
        "sha256_init": ("sha256_init", "ct_PkgShaNs", True),
        "sha256_block": ("sha256_block", "ct_PkgShaNs", True),
        "sha256_update": ("sha256_update", "ct_PkgShaNs", True),
        "sha256_final": ("sha256_final", "ct_PkgShaNs", True),
        "sha256_hex": ("sha256_hex", "ct_PkgShaNs", True),
        "sha256_file": ("sha256_file", "ct_PkgShaNs", True),
        "sha_join": ("sha_join", "ct_PkgShaNs", True),
        "sha_copy": ("sha_copy", "ct_PkgShaNs", True),
        "sha_paths_add": ("sha_paths_add", "ct_PkgShaNs", True),
        "sha_paths_free": ("sha_paths_free", "ct_PkgShaNs", True),
        "sha_collect": ("sha_collect", "ct_PkgShaNs", True),
        "sha_sort": ("sha_sort", "ct_PkgStoreNs", True),
        "pkgo_copy_file": ("pkgo_copy_file", "ct_PkgStoreNs", True),
        "pkgo_copy_tree": ("pkgo_copy_tree", "ct_PkgStoreNs", True),
        "pkgo_dir_digest": ("pkgo_dir_digest", "ct_PkgStoreNs", True),
        "pkgo_ensure_dir": ("pkgo_ensure_dir", "ct_PkgStoreNs", True),
        "pkg_store_root": ("pkg_store_root", "ct_PkgStoreNs", True),
        "pkg_store_dir": ("pkg_store_dir", "ct_PkgStoreNs", True),
        "pkg_store_pkgdir": ("pkg_store_pkgdir", "ct_PkgStoreNs", True),
        "pkg_mkdirs": ("pkg_mkdirs", "ct_PkgStoreNs", True),
        "pkg_identity_check": ("pkg_identity_check", "ct_PkgStoreNs", True),
        "pkg_store_commit": ("pkg_store_commit", "ct_PkgStoreNs", True),
    },
    "PkgMeta": {
        "pkg_read_meta": ("pkg_read_meta", "ct_PkgMetaNs", True),
        "pkg_read_identity": ("pkg_read_identity", "ct_PkgMetaNs", True),
        "pkg_identity_msg": ("pkg_identity_msg", "ct_PkgMetaNs", True),
        "pkg_version_component_ok": ("pkg_version_component_ok", "ct_PkgMetaNs", True),
        "pkg_check_requires": ("pkg_check_requires", "ct_PkgMetaNs", True),
        "pkg_deps_ensure": ("pkg_deps_ensure", "ct_PkgMetaNs", True),
        "pkg_deps_free": ("pkg_deps_free", "ct_PkgMetaNs", True),
        "pkg_url_msg": ("pkg_url_msg", "ct_PkgMetaNs", True),
        "pkg_url_validate": ("pkg_url_validate", "ct_PkgMetaNs", True),
        "index_row_parse": ("index_row_parse", "ct_PkgMetaNs", True),
        "index_row_check": ("index_row_check", "ct_PkgMetaNs", True),
        "index_legacy_msg": ("index_legacy_msg", "ct_PkgMetaNs", True),
        "pkg_index_lookup": ("pkg_index_lookup", "ct_PkgMetaIndexNs", True),
        "sha_hex_ok": ("sha_hex_ok", "ct_PkgMetaIndexNs", True),
        "pkgo_read_manifest": ("pkgo_read_manifest", "ct_PkgMetaIndexNs", True),
        "pkgo_version_parse": ("pkgo_version_parse", "ct_PkgMetaIndexNs", True),
        "pkgo_version_cmp": ("pkgo_version_cmp", "ct_PkgMetaIndexNs", True),
        "pkgo_range_match": ("pkgo_range_match", "ct_PkgMetaIndexNs", True),
        "pkgo_split_spec": ("pkgo_split_spec", "ct_PkgMetaIndexNs", True),
        "pkgo_is_git_ref": ("pkgo_is_git_ref", "ct_PkgMetaIndexNs", True),
        "pkgo_git_url": ("pkgo_git_url", "ct_PkgMetaIndexNs", True),
        "pkgo_git_name": ("pkgo_git_name", "ct_PkgMetaIndexNs", True),
        "pkgo_dep_name": ("pkgo_dep_name", "ct_PkgMetaIndexNs", True),
    },
}

ALLOWED_FREE = {unit: {} for unit in UNIT_PATH}
ALLOWED_FREE["Pkg"] = {
    "ct_pkg_get": "ffi",
    "ct_pkg_install": "ffi",
    "ct_pkg_update": "ffi",
    "ct_pkg_verify": "ffi",
    "ct_pkg_migrate": "ffi",
    "ct_index_verify": "entry",
    "ct_index_refresh": "entry",
}

PREEXISTING = {unit: set() for unit in UNIT_PATH}
PREEXISTING["PkgStore"] = {"ct_PkgShaNsRec", "ct_PkgStoreNsRec"}

ALL = ["PkgIndex", "PkgGit", "PkgLock", "PkgText", "Pkg", "PkgStore", "PkgMeta"]

TARGET_LEGACY = 87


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
        if "ct-free:" in src and not ALLOWED_FREE.get(unit):
            errors.append("%s: a ct-free tag is still present" % rel)
        want = UNITS.get(unit, {})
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
        if legacy != TARGET_LEGACY:
            errors.append("legacy free functions is %d, expected the O7.9 "
                          "exit %d" % (legacy, TARGET_LEGACY))
    for e in errors:
        print("check_o79_units: FAIL: %s" % e, file=sys.stderr)
    if errors:
        print("check_o79_units: FAIL (%d problem(s))" % len(errors))
        return 1
    print("check_o79_units: ok (%d landed unit(s); O7.9 shape)" % len(LANDED))
    return 0


if __name__ == "__main__":
    sys.exit(main())
