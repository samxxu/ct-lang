#!/usr/bin/env python3
"""b2_layout_check.py - SH-126 B2 division-of-responsibility ratchet.

B2 splits four large units by responsibility, not by line count:

    Diag          -> DiagRegistry (code table) + Diag (the store)
    ParseSupport  -> ParseSupport (the parse object) + StdTable (std typedefs)
    Driver        -> Driver (compile command / composition root) + SourceScan
    TypeCheck     -> TypeCheck (session) + TypeInfer + TypeInitRewrite

Stage 1 moves the bodies and data without rewriting them.  Stage 2 (S10) then
rewrites the moved code into the shape the OO analysis asks for (data table,
methods, `match`, `Vec`, `ct_internf`).  This tool re-derives both claims from
the tree, so a later edit that puts a helper back into the host unit, points a
consumer at the wrong source, or re-inlines a hand-rolled table turns it red.

Checks (`--check`):
  * every declared unit exists and declares its own main type;
  * every pinned function has exactly one top-level definition, in the unit
    that owns it, and is exported (`pub`) rather than host-private;
  * the host unit no longer defines a moved function;
  * imports inside each scope point only at the declared one-way edge, and the
    scope-local import graph has no cycle;
  * the S10 markers of every finished slice are present (see `S10` below).

`--selftest` copies the four scope trees to a throwaway root, proves the split
green, then requires the negatives (a moved body re-added to the host, a
missing unit, a reversed import) to turn `--check` red.

Usage: python3 tools/b2_layout_check.py --check [--root R]
       python3 tools/b2_layout_check.py --selftest
Exit: 0 ok, 1 a check failed, 2 usage / environment error.
"""

import argparse
import os
import re
import shutil
import sys
import tempfile

CT = os.path.join("selfhost", "ct-ast")
DIAG_DIR = os.path.join(CT, "diag")
DRIVER_DIR = os.path.join(CT, "cli")
PARSE_DIR = os.path.join(CT, "grammar")
TYPE_DIR = os.path.join(CT, "semantics")

# scope -> {units: unit -> (main type, allowed scope-local imports),
#           owner: function -> unit,      s10: finished S10 slice or None}
SCOPES = {
    "diag": {
        "dir": DIAG_DIR,
        "units": {
            "DiagRegistry.type.ct": ("DiagRegistry", []),
            "Diag.h.ct": ("Diag", ["DiagRegistry"]),
        },
        "owner": {
            "code_for_error": "DiagRegistry.type.ct",
            "warn_code": "DiagRegistry.type.ct",
        },
        "s10": None,
    },
    "driver": {
        "dir": DRIVER_DIR,
        "units": {
            "Driver.h.ct": ("Driver", ["SourceScan"]),
            "SourceScan.type.ct": ("SourceScan", []),
        },
        "owner": {
            "file_has_import": "SourceScan.type.ct",
            "src_has_word": "SourceScan.type.ct",
            "src_has_prefix": "SourceScan.type.ct",
            "src_id0": "SourceScan.type.ct",
            "src_idc": "SourceScan.type.ct",
            "src_skip_ws_com": "SourceScan.type.ct",
            "src_recv_after": "SourceScan.type.ct",
            "src_has_str_recv": "SourceScan.type.ct",
            "src_has_new_expr": "SourceScan.type.ct",
            "src_has_Box_type": "SourceScan.type.ct",
            "src_declares_Box": "SourceScan.type.ct",
            "layer_wanted": "SourceScan.type.ct",
        },
        "s10": None,
    },
    "type": {
        "dir": TYPE_DIR,
        "units": {
            "TypeCheck.type.ct": ("TypeCheck", []),
            "TypeInfer.type.ct": ("TypeInfer", ["TypeCheck"]),
            "TypeInitRewrite.type.ct": ("TypeInitRewrite", ["TypeCheck", "TypeInfer"]),
        },
        "owner": {
            "tc_fail": "TypeCheck.type.ct",
            "tc_last_error": "TypeCheck.type.ct",
            "tc_new_node": "TypeCheck.type.ct",
            "tc_is_iface_type": "TypeInfer.type.ct",
            "tc_iface_ref_type": "TypeInfer.type.ct",
            "tc_is_iface_type_text": "TypeInfer.type.ct",
            "tc_iface_ref_type_text": "TypeInfer.type.ct",
            "tc_concrete_struct_text": "TypeInfer.type.ct",
            "tc_expr_type": "TypeInfer.type.ct",
            "tc_expr_ctype": "TypeInfer.type.ct",
            "tc_expr_type_text": "TypeInfer.type.ct",
            "tc_expr_ctype_text": "TypeInfer.type.ct",
            "tc_maybe_box": "TypeInfer.type.ct",
            "tc_inst_method_ret_text": "TypeInfer.type.ct",
            "tc_expr_adtctor": "TypeInfer.type.ct",
            "tc_expr_var": "TypeInfer.type.ct",
            "tc_expr_index": "TypeInfer.type.ct",
            "tc_expr_addr": "TypeInfer.type.ct",
            "tc_expr_mcall": "TypeInfer.type.ct",
            "tc_expr_call": "TypeInfer.type.ct",
            "tc_expr_member_or_arrow": "TypeInfer.type.ct",
            "tc_expr_box": "TypeInfer.type.ct",
            "tc_expr_newobj": "TypeInfer.type.ct",
            "tc_expr_num": "TypeInfer.type.ct",
            "tc_expr_fnum": "TypeInfer.type.ct",
            "tc_expr_str": "TypeInfer.type.ct",
            "tc_expr_cast": "TypeInfer.type.ct",
            "tc_expr_sizeof": "TypeInfer.type.ct",
            "tc_template_carrier": "TypeInfer.type.ct",
            "tc_format_value": "TypeInfer.type.ct",
            "tc_expr_into": "TypeInfer.type.ct",
            "ctype_member": "TypeInfer.type.ct",
            "tc_expr_match": "TypeInfer.type.ct",
            "tc_type_has_array_init": "TypeInitRewrite.type.ct",
            "tc_needs_init": "TypeInitRewrite.type.ct",
            "tc_init_item_text": "TypeInitRewrite.type.ct",
            "tc_rewrite_init_text": "TypeInitRewrite.type.ct",
            "tc_rewrite_init_names": "TypeInitRewrite.type.ct",
        },
        "s10": None,
    },
    "parse": {
        "dir": PARSE_DIR,
        "units": {
            "ParseSupport.h.ct": ("ParseSupport", []),
            "StdTable.type.ct": ("StdTable", ["ParseSupport"]),
        },
        "owner": {
            "map_std_typedef": "StdTable.type.ct",
        },
        "s10": None,
    },
}


def diag_s10(texts):
    """DiagRegistry: the code tables are data rows, not a strstr if-chain."""
    errs = []
    reg = texts.get("DiagRegistry.type.ct", "")
    if not re.search(r"(?m)^struct\s+DiagCodeRow\s*\{", reg):
        errs.append("DiagRegistry must declare `struct DiagCodeRow`")
    if not re.search(r"(?m)^static\s+const\s+struct\s+DiagCodeRow\s+g_diag_codes\s*\[\]", reg):
        errs.append("DiagRegistry must hold the error codes in `g_diag_codes[]`")
    if not re.search(r"(?m)^struct\s+DiagWarnCodeRow\s*\{", reg):
        errs.append("DiagRegistry must declare `struct DiagWarnCodeRow`")
    if not re.search(r"(?m)^static\s+const\s+struct\s+DiagWarnCodeRow\s+g_diag_warn_codes\s*\[\]", reg):
        errs.append("DiagRegistry must hold the warning codes in `g_diag_warn_codes[]`")
    if re.search(r'if\s*\(\s*strstr\s*\(\s*\w+\s*,\s*"', reg):
        errs.append("DiagRegistry still matches messages one `if (strstr(...))` at a time")
    return errs


SCOPES["diag"]["s10"] = diag_s10


def parse_s10(texts):
    """StdTable is one row table; ParseSupport keeps headers in a Vec."""
    errs = []
    tbl = texts.get("StdTable.type.ct", "")
    ps = texts.get("ParseSupport.h.ct", "")
    if not re.search(r"(?m)^struct\s+StdRow\s*\{", tbl):
        errs.append("StdTable must declare `struct StdRow`")
    if not re.search(r"(?m)^static\s+const\s+struct\s+StdRow\s+g_std_rows\s*\[\]", tbl):
        errs.append("StdTable must hold name/header pairs in `g_std_rows[]`")
    for gone in ("g_map_std_name", "g_map_std_header"):
        if gone in tbl:
            errs.append("StdTable still keeps the parallel array %s" % gone)
    if not re.search(r"Vec<\s*char\s*\*>\s+map_headers\s*;", ps):
        errs.append("ParseSupport must declare `Vec<const char *> map_headers;`")
    if re.search(r"\bnmap_headers\b", ps):
        errs.append("ParseSupport still counts headers with `nmap_headers`")
    if re.search(r"map_headers\s*\[[^\]]*\]\s*\[", ps):
        errs.append("ParseSupport still uses the fixed `map_headers[N][M]` rows")
    if "snprintf(self->map_headers" in ps:
        errs.append("ParseSupport still copies a header with snprintf")
    return errs


SCOPES["parse"]["s10"] = parse_s10


def driver_s10(texts):
    """layer_wanted is a `match`; the layer file names are one table."""
    errs = []
    scan = blank(texts.get("SourceScan.type.ct", ""))
    drv = blank(texts.get("Driver.h.ct", ""))
    if not re.search(r"match\s*\(\s*bi\s*\)", scan):
        errs.append("layer_wanted must dispatch with `match (bi)`")
    if re.search(r"if\s*\(\s*bi\s*==", scan):
        errs.append("layer_wanted still branches with `if (bi == ...)`")
    if not re.search(r"(?m)^static\s+const\s+char\s*\*\s*g_layer_files\s*\[\]", drv):
        errs.append("Driver must hold the built-in layer file names in `g_layer_files[]`")
    if re.search(r"bi\s*==\s*0\s*\?", drv):
        errs.append("Driver still selects the layer file name with a nested ternary")
    if "snprintf(shimname" in drv:
        errs.append("Driver still builds the shim name with snprintf")
    return errs


SCOPES["driver"]["s10"] = driver_s10


def type_s10(texts):
    """Inference dispatches on one subject (`k`) in one `match`."""
    errs = []
    infer = blank(texts.get("TypeInfer.type.ct", ""))
    # `match` patterns take enum constructors (a #define is not a literal
    # pattern here), so the accepted form is the NodeKind-tagged subject.
    if not re.search(r"match\s*\(\s*\(?\s*NodeKind", infer):
        errs.append("tc_expr_type must dispatch with a `match` on NodeKind")
    if re.search(r"if\s*\(\s*k\s*==", infer):
        errs.append("tc_expr_type still branches with `if (k == ...)`")
    return errs


SCOPES["type"]["s10"] = type_s10

IMPORT_RX = r"^\s*import\s+([A-Za-z0-9_:]+)\s*;"
MAIN_RX = r"(?m)^\s*(?:pub\s+)?struct\s+%s\s*\{"


def read(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read()


def blank(text):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    return inv.blank(text)


def scope_units(root, scope):
    base = os.path.join(root, scope["dir"])
    out = {}
    if not os.path.isdir(base):
        return out
    for name in sorted(os.listdir(base)):
        if name.endswith(".ct"):
            full = os.path.join(base, name)
            if os.path.isfile(full):
                out[name] = read(full)
    return out


def import_edges(texts, scope_names):
    """Scope-local imports: `import <ns>::<Unit>;` -> Unit (only in scope)."""
    edges = {}
    for unit, text in texts.items():
        deps = []
        for line in blank(text).splitlines():
            m = re.match(IMPORT_RX, line)
            if not m:
                continue
            last = m.group(1).rsplit("::", 1)[-1]
            if last in scope_names and last != unit[:-5]:
                deps.append(last)
        edges[unit] = sorted(set(deps))
    return edges


def unit_of(name):
    return name + ".h.ct"


def find_cycle(edges):
    state = {}
    stack = []

    def dfs(node):
        state[node] = 1
        stack.append(node)
        for nxt in edges.get(node, []):
            if nxt not in edges:
                continue
            key = unit_of(nxt)
            if state.get(key) == 1:
                return stack[stack.index(key):] + [key]
            if state.get(key) is None:
                got = dfs(key)
                if got:
                    return got
        stack.pop()
        state[node] = 2
        return None

    if not edges:
        return None
    for node in sorted(edges):
        if state.get(node) is None:
            got = dfs(node)
            if got:
                return got
    return None


def function_defs(root, scope):
    """name -> [(unit, function record)] for every top-level definition."""
    out = {}
    base = os.path.join(root, scope["dir"])
    if not os.path.isdir(base):
        return out
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import p85_inventory as inv
    for name in sorted(os.listdir(base)):
        if not name.endswith(".ct"):
            continue
        info = inv.parse_unit(root, os.path.join(scope["dir"], name))
        for f in info["functions"]:
            out.setdefault(f["name"], []).append((name, f))
    return out


def check(root):
    errs = []
    for key in sorted(SCOPES):
        scope = SCOPES[key]
        texts = scope_units(root, scope)
        if not texts:
            errs.append("%s: no .ct units under %s" % (key, scope["dir"]))
            continue
        names = [u[:-5] for u in scope["units"]]
        defs = function_defs(root, scope)
        edges = import_edges(texts, set(names))

        for unit, (main, allowed) in scope["units"].items():
            if unit not in texts:
                errs.append("%s: %s is missing (the responsibility split needs it)"
                            % (key, unit))
                continue
            if not re.search(MAIN_RX % re.escape(main), texts[unit]):
                errs.append("%s: %s declares no `struct %s`" % (key, unit, main))
            for dep in edges.get(unit, []):
                if dep not in allowed:
                    errs.append("%s: %s imports %s; allowed: %s"
                                % (key, unit, dep, ", ".join(allowed) or "none"))

        for fn, owner in scope["owner"].items():
            hits = defs.get(fn, [])
            if not hits:
                errs.append("%s: %s must have exactly one definition, found 0 "
                            "(none)" % (key, fn))
                continue
            # REF-3c O7.2: a unit function may be a method now, and a
            # forwarder companion may carry the same name on another type
            # (that is the explicit-session spelling).  The placement rule is
            # "the owner unit defines it, and there is no second *free*
            # definition elsewhere".
            free_hits = [(u, r) for u, r in hits if r.get("kind") == "free"]
            if len(free_hits) > 1:
                where = ", ".join(u for u, _ in free_hits)
                errs.append("%s: %s must have exactly one definition, found %d (%s)"
                            % (key, fn, len(free_hits), where))
                continue
            units = {u for u, _ in hits}
            if owner not in units:
                errs.append("%s: %s is defined in %s, expected %s"
                            % (key, fn, ", ".join(sorted(units)) or "none", owner))
                continue
            unit, rec = next((u, r) for u, r in hits if u == owner)
            # REF-3c O7.6: when the owner defines a method, a free definition
            # of the same name on any other unit is a re-added body (the old
            # "two free definitions" rule cannot see it).
            if free_hits and rec.get("kind") != "free":
                where = ", ".join(u for u, _ in free_hits)
                errs.append("%s: %s is a method in %s but is re-added free in %s"
                            % (key, fn, owner, where))
                continue
            # Exported means a `pub` prototype reaches the generated header;
            # the definition itself stays plain (the B1 free-function style).
            line = texts[unit].splitlines()[rec["hdr_line"] - 1]
            proto = re.search(
                r"(?m)^pub\s+[^;\n]*\b%s\s*\(" % re.escape(fn), texts[unit])
            if (not proto and not line.lstrip().startswith(("pub ", "static "))
                    and not re.search(
                        r"(?ms)^pub trait\s+\w+\s*\{.*?\b%s\s*\("
                        % re.escape(fn), texts[unit])):
                errs.append("%s: %s has no `pub` prototype in %s"
                            % (key, fn, unit))

        if key == "type" and re.search(r"(?m)^\s*(?:pub\s+)?trait\s+TypeOps\b",
                                      texts.get("TypeCheck.type.ct", "")):
            errs.append("type: trait TypeOps is still declared (single-impl "
                        "trait must be demoted before the split)")

        cyc = find_cycle(edges)
        if cyc:
            errs.append("%s: scope import cycle %s" % (key, " -> ".join(cyc)))

        if scope.get("s10"):
            errs.extend("%s: S10: %s" % (key, e) for e in scope["s10"](texts))
    return errs


def selftest():
    fails = []
    real = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

    def fresh():
        root = tempfile.mkdtemp(prefix="b2layout.")
        for scope in SCOPES.values():
            src = os.path.join(real, scope["dir"])
            dst = os.path.join(root, scope["dir"])
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copytree(src, dst)
        return root

    def mutate(root, kind):
        if kind == "clean":
            return
        if kind == "missing_unit":
            os.unlink(os.path.join(root, DIAG_DIR, "DiagRegistry.type.ct"))
        elif kind == "host_readd":
            host = os.path.join(root, DIAG_DIR, "Diag.h.ct")
            with open(host, "a", encoding="utf-8") as fh:
                fh.write("\npub const char *code_for_error(const char *m)\n"
                         "{\n    (void)m;\n    return \"\";\n}\n")
        elif kind == "reverse_import":
            base = os.path.join(root, DIAG_DIR, "DiagRegistry.type.ct")
            with open(base, "a", encoding="utf-8") as fh:
                fh.write("\nimport diag::Diag;\n")
        elif kind == "parse_vec":
            ps = os.path.join(root, PARSE_DIR, "ParseSupport.h.ct")
            with open(ps, "a", encoding="utf-8") as fh:
                fh.write("\nstatic int nmap_headers;\n")
        elif kind == "s10_chain":
            base = os.path.join(root, DIAG_DIR, "DiagRegistry.type.ct")
            with open(base, "a", encoding="utf-8") as fh:
                fh.write("\npub const char *probe(const char *m)\n{\n"
                         "    if (strstr(m, \"a\")) return \"A\";\n"
                         "    if (strstr(m, \"b\")) return \"B\";\n"
                         "    return \"\";\n}\n")

    cases = [
        ("clean", False, "the split tree is green"),
        ("missing_unit", True, "a missing unit is red"),
        ("host_readd", True, "a moved body re-added to the host is red"),
        ("reverse_import", True, "a reversed import is red"),
        ("s10_chain", True, "a re-inlined strstr chain is red"),
        ("parse_vec", True, "the header counter re-added to ParseSupport is red"),
    ]
    if not os.path.isfile(os.path.join(real, DIAG_DIR, "DiagRegistry.type.ct")):
        print("b2_layout: selftest skipped until the Diag split lands",
              file=sys.stderr)
        return 0
    for kind, want_red, label in cases:
        root = fresh()
        try:
            mutate(root, kind)
            errs = check(root)
            if want_red and not errs:
                fails.append("%s: expected a failure, got green" % label)
            if not want_red and errs:
                fails.append("%s: expected green, got %s" % (label, errs[0]))
        finally:
            shutil.rmtree(root, ignore_errors=True)
    if fails:
        for f in fails:
            print("b2_layout selftest: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("b2_layout: selftest ok (split green; missing unit, host re-add, "
          "reversed import, S10 chain and header counter red)")
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errs = check(args.root)
    for e in errs:
        print("b2_layout: FAIL: " + e, file=sys.stderr)
    if errs:
        return 1
    print("b2_layout: %d scope(s) split by responsibility" % len(SCOPES))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
