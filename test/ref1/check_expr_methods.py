#!/usr/bin/env python3
"""check_expr_methods.py - R3-1 method fixture: methods move with their family.

Every expression-family trait is implemented by exactly one host after R3-1:
the nine `ct_Expr*` records. This fixture works per slice: `FAMILIES` grows by
one entry in each `test(ref1): R3-1 <family> 方法红` commit, and the matching
implementation commit moves that trait off `Expr`.

For every family in FAMILIES it asserts, tree-wide:

  * `impl <Trait> for Expr` is gone (no method stays on the old host);
  * `impl <Trait> for ct_<Family>` exists;
  * the host's `use` list names the trait and `Expr`'s no longer does;
  * the host has <= 25 methods (W3 cap).

When EXPR_CAP is on (the last slice), `Expr` itself must be <= 25 methods too.

Exit: 0 pass, 1 a failed assertion.
"""

import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "..", "tools"))
import module_check as mc  # noqa: E402

CAP = 25
# One entry per implemented slice. The mapping is family -> (host, traits).
FAMILIES = [
    ("ct_ExprStaticType", ["ExprStaticType"]),
    ("ct_ExprTypeParse", ["ExprTypeParse"]),
    ("ct_ExprInstantiate", ["ExprInstantiate"]),
    ("ct_ExprCallCheck", ["ExprCallCheck", "ExprRecvMut", "ExprBinding"]),
    ("ct_ExprClosure", ["ExprClosure"]),
    ("ct_ExprSubscript", ["ExprSubscript"]),
    ("ct_ExprOptional", ["ExprOptional", "ExprTraitInst"]),
    ("ct_ExprAdtCtor", ["ExprAdt", "ExprNew"]),
    ("ct_ExprTypes", ["ExprTypes", "ExprTry"]),
]
CHECK_EXPR_CAP = True


def impl_targets(units, trait):
    """Types that have `impl <trait> for <type>` anywhere in the tree."""
    out = set()
    for u in units:
        for line in u.code.splitlines():
            m = mc.IMPL_RE.match(line)
            if m and m.group(1) == trait:
                out.add(m.group(2))
    return out


def use_list(units, type_name):
    """The trait list on the struct's closing line (`} use A, B;`).

    module_check.struct_info looks one line past the close, so it does not see
    the same-line list this tree uses; the fixture reads it directly.
    """
    for u in units:
        lines = u.code.splitlines()
        for i, line in enumerate(lines):
            if not line.startswith("pub struct %s {" % type_name):
                continue
            depth = line.count("{") - line.count("}")
            for body in lines[i + 1:]:
                depth += body.count("{") - body.count("}")
                if depth == 0:
                    m = re.match(r"^\}\s+use\s+([^;]+);", body)
                    return [t.strip() for t in m.group(1).split(",")] if m else []
            return None
    return None


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    units = mc.scan_units(root)
    fails = []
    total = 0
    for host, traits in FAMILIES:
        for trait in traits:
            total += 1
            targets = impl_targets(units, trait)
            if "Expr" in targets:
                fails.append("%s is still implemented by Expr" % trait)
            if host not in targets:
                fails.append("%s is not implemented by %s (found: %s)"
                             % (trait, host, ", ".join(sorted(targets)) or "-"))
            host_use = use_list(units, host)
            if host_use is None:
                fails.append("%s is not declared" % host)
            elif trait not in host_use:
                fails.append("%s `use` list does not name %s (%s)"
                             % (host, trait, ", ".join(host_use) or "-"))
            expr_use = use_list(units, "Expr")
            if expr_use and trait in expr_use:
                fails.append("Expr `use` list still names %s" % trait)
        if host_use is not None:
            n = mc.method_count(units, host)
            if n > CAP:
                fails.append("%s has %d methods (cap %d)" % (host, n, CAP))
    if CHECK_EXPR_CAP:
        n = mc.method_count(units, "Expr")
        if n > CAP:
            fails.append("Expr has %d methods (cap %d)" % (n, CAP))
    if fails:
        for f in fails:
            print("check_expr_methods: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("check_expr_methods: ok (%d traits on %d hosts; %s <= %d methods%s)"
          % (total, len(FAMILIES), "each", CAP,
             "; Expr <= %d" % CAP if CHECK_EXPR_CAP else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
