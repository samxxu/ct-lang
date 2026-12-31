#!/usr/bin/env python3
"""emit_backptr_check.py - SH-209 DG-11 focused back-pointer check.

The nineteen emit helper hosts kept their back-pointer as `void *e`, casting
at the bind (`(void *)self`) and at every read
(`(struct Emitter *)self->e`). DG-11 types the field as `struct Emitter *e`
(Emitter is already visible through `emit::EmitterCore`) and each impl reads
`self->e` without a cast. Inside a Ct impl method `self` is a value, so the
bind keeps one typed receiver conversion, `(struct Emitter *)self`, and drops
the `(void *)` spelling.

The check is intentionally narrow:
  * each of the nineteen `pub struct Emit*` hosts has an `e` field of type
    `struct Emitter *`;
  * every host's `.e` bind is exactly `(struct Emitter *)self` (the holder
    is `g_*` for the file-scope stores, and `*_session` for the five
    `writers_init()` function-local statics migrated by SH-209 DG-09);
  * no `(struct Emitter *)self->e` read cast remains in the unit.

It does not look at the C-side `(struct Emitter *)ctx` callbacks or the
`g_own_host.ctx = (void *)self` bind outside this slice.

Usage:
    python3 tools/emit_backptr_check.py --check [--root R]
    python3 tools/emit_backptr_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys
import tempfile

TARGET = os.path.join("selfhost", "ct-ast", "emit", "EmitWriters.h.ct")

BACKPTR_STRUCTS = (
    "EmitHoist",
    "EmitCond",
    "EmitInit",
    "EmitExpr",
    "EmitArgTemp",
    "EmitInline",
    "EmitExprKind",
    "EmitCall",
    "EmitCallTail",
    "EmitTry",
    "EmitStmtDecl",
    "EmitFunc",
    "EmitControl",
    "EmitStmtMisc",
    "EmitMatch",
    "EmitRecipe",
    "EmitClosureHost",
    "EmitNode",
    "EmitSupport",
)

BINDINGS = {
    # SH-209 DG-09 stage II (D-119 bundle, DG09-TOZERO tail): all nineteen
    # holders are function-local statics in writers_init(), not file-scope
    # g_* stores; the five names below were the first bundle.
    "EmitHoist": "hoist_session",
    "EmitCond": "cond_session",
    "EmitInit": "init_session",
    "EmitExpr": "expr_session",
    "EmitArgTemp": "argtemp_session",
    "EmitInline": "inl_session",
    "EmitExprKind": "exprkind_session",
    "EmitCall": "call_session",
    "EmitCallTail": "calltail_session",
    "EmitTry": "try_session",
    "EmitStmtDecl": "stmtdecl_session",
    "EmitFunc": "func_session",
    "EmitControl": "control_session",
    "EmitStmtMisc": "misc_session",
    "EmitMatch": "match_session",
    "EmitRecipe": "recipe_session",
    "EmitClosureHost": "closure_session",
    "EmitNode": "node_session",
    "EmitSupport": "support_session",
}

READ_CAST_RE = re.compile(
    r"\(\s*struct\s+Emitter\s*\*\s*\)\s*self\s*->\s*e\b")


def strip_comments(text):
    text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
    return re.sub(r"//[^\n]*", " ", text)


def normalize(text):
    return re.sub(r"\s+", " ", text).strip()


def struct_bodies(text, name):
    return re.findall(
        r"(?ms)^pub struct %s \{(.*?)^\}" % re.escape(name), text)


def fields_of(body):
    return [normalize(f) for f in body.split(";") if normalize(f)]


def is_field_named(field, name):
    return re.search(r"(?:\*|\s)%s$" % re.escape(name), field) is not None


def check(root):
    path = os.path.join(root, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        text = strip_comments(fh.read())
    errors = []
    for name in BACKPTR_STRUCTS:
        bodies = struct_bodies(text, name)
        if len(bodies) != 1:
            errors.append(
                "%s: expected exactly one `pub struct %s`, found %d"
                % (TARGET, name, len(bodies)))
            continue
        e_fields = [f for f in fields_of(bodies[0])
                    if is_field_named(f, "e")]
        if len(e_fields) != 1:
            errors.append(
                "%s: %s has %d `e` field(s), expected exactly one"
                % (TARGET, name, len(e_fields)))
            continue
        if not re.fullmatch(r"struct\s+Emitter\s*\*\s*e", e_fields[0]):
            errors.append(
                "%s: %s.e is `%s`, want `struct Emitter *e`"
                % (TARGET, name, e_fields[0]))
    for name in BACKPTR_STRUCTS:
        var = BINDINGS[name]
        found = re.findall(
            r"(?m)^\s*%s\.e\s*=\s*([^;]+);" % re.escape(var), text)
        if not found:
            errors.append("%s: no `%s.e = ...` bind found" % (TARGET, var))
        for rhs in found:
            if normalize(rhs) != "(struct Emitter *)self":
                errors.append(
                    "%s: `%s.e = %s` is not the typed receiver bind; "
                    "use `%s.e = (struct Emitter *)self`"
                    % (TARGET, var, normalize(rhs), var))
    casts = READ_CAST_RE.findall(text)
    if casts:
        errors.append(
            "%s: %d `(struct Emitter *)self->e` read cast(s) remain; "
            "read `self->e` directly" % (TARGET, len(casts)))
    return errors


def fixture_source(void_struct=None, drop_struct=None,
                   bind_cast=False, stale_cast=False):
    lines = ["pub struct Emitter;", ""]
    for name in BACKPTR_STRUCTS:
        if name == drop_struct:
            continue
        lines.append("pub struct %s {" % name)
        if name == void_struct:
            lines.append("    void *e;")
        else:
            lines.append("    struct Emitter *e;")
        lines.append("}")
    lines.append("impl Emitter {")
    lines.append("    void writers_init()")
    lines.append("    {")
    for name in BACKPTR_STRUCTS:
        var = BINDINGS[name]
        rhs = "(void *)self" if bind_cast else "(struct Emitter *)self"
        lines.append("        %s.e = %s;" % (var, rhs))
    lines.append("    }")
    lines.append("}")
    if stale_cast:
        lines.append("impl EmitHoistOps for EmitHoist {")
        lines.append("    int probe()")
        lines.append("    {")
        lines.append("        struct Emitter *e = (struct Emitter *)self->e;")
        lines.append("        (void)e;")
        lines.append("        return 0;")
        lines.append("    }")
        lines.append("}")
    return "\n".join(lines) + "\n"


def write_fixture(root, source):
    path = os.path.join(root, TARGET)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(source)


def selftest():
    cases = [
        ("typed back-pointers", {}, True),
        ("one void *e field", {"void_struct": "EmitSupport"}, False),
        ("cast back at the bind", {"bind_cast": True}, False),
        ("cast back at the read", {"stale_cast": True}, False),
        ("missing host struct", {"drop_struct": "EmitSupport"}, False),
    ]
    fails = []
    for name, kwargs, want_green in cases:
        with tempfile.TemporaryDirectory() as root:
            write_fixture(root, fixture_source(**kwargs))
            errors = check(root)
            if want_green and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            elif not want_green and not errors:
                fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("emit_backptr: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("emit_backptr: selftest ok (typed, void field, bind cast, "
          "read cast, missing host)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=".")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors = check(args.root)
    if errors:
        for e in errors:
            print("emit_backptr: FAIL: " + e, file=sys.stderr)
        return 1
    print("emit_backptr: OK (%d emit helper hosts typed as `struct Emitter *e`, "
          "binds typed, 0 read casts)" % len(BACKPTR_STRUCTS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
