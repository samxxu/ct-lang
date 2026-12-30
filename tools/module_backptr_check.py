#!/usr/bin/env python3
"""module_backptr_check.py - SH-209 DG-11 focused back-pointer check.

The nine Module helper hosts kept their back-pointer as `void *m`, casting at
the bind (`(void *)self`) and at every read (`(struct Module *)self->m`).
DG-11 types the field as `struct Module *m` and each impl reads `self->m`
without a cast. Inside a Ct impl method `self` is a value, so the bind keeps
one typed receiver conversion, `(struct Module *)self`, and drops the
`(void *)` spelling.

The check is intentionally narrow:
  * each of the nine `pub struct Module*` hosts has an `m` field of type
    `struct Module *`;
  * every `g_*.m` bind is exactly `(struct Module *)self`;
  * no `(struct Module *)self->m` read cast remains in the unit.

Usage:
    python3 tools/module_backptr_check.py --check [--root R]
    python3 tools/module_backptr_check.py --selftest

Exit: 0 pass, 1 violation.
"""

import argparse
import os
import re
import sys
import tempfile

TARGET = os.path.join("selfhost", "ct-ast", "build", "Module.h.ct")

BACKPTR_STRUCTS = (
    "ModulePaths",
    "ModuleScan",
    "ModuleLayout",
    "ModuleUnits",
    "ModuleCc",
    "ModuleOptions",
    "ModuleBuild",
    "ModuleLoad",
    "ModuleFinish",
)

BINDINGS = {
    "ModulePaths": "paths_session",
    "ModuleScan": "scan_session",
    "ModuleLayout": "layout_session",
    "ModuleUnits": "modunits_session",
    "ModuleCc": "cc_session",
    "ModuleOptions": "options_session",
    "ModuleBuild": "build_session",
    "ModuleLoad": "load_session",
    "ModuleFinish": "finish_session",
}

READ_CAST_RE = re.compile(
    r"\(\s*struct\s+Module\s*\*\s*\)\s*self\s*->\s*m\b")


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
        m_fields = [f for f in fields_of(bodies[0])
                    if is_field_named(f, "m")]
        if len(m_fields) != 1:
            errors.append(
                "%s: %s has %d `m` field(s), expected exactly one"
                % (TARGET, name, len(m_fields)))
            continue
        if not re.fullmatch(r"struct\s+Module\s*\*\s*m", m_fields[0]):
            errors.append(
                "%s: %s.m is `%s`, want `struct Module *m`"
                % (TARGET, name, m_fields[0]))
    for name in BACKPTR_STRUCTS:
        var = BINDINGS[name]
        found = re.findall(
            r"(?m)^\s*%s\.m\s*=\s*([^;]+);" % re.escape(var), text)
        if not found:
            errors.append("%s: no `%s.m = ...` bind found" % (TARGET, var))
        for rhs in found:
            if normalize(rhs) != "(struct Module *)self":
                errors.append(
                    "%s: `%s.m = %s` is not the typed receiver bind; "
                    "use `%s.m = (struct Module *)self`"
                    % (TARGET, var, normalize(rhs), var))
    casts = READ_CAST_RE.findall(text)
    if casts:
        errors.append(
            "%s: %d `(struct Module *)self->m` read cast(s) remain; "
            "read `self->m` directly" % (TARGET, len(casts)))
    return errors


def fixture_source(void_struct=None, drop_struct=None,
                   bind_cast=False, stale_cast=False):
    lines = ["pub struct Module;", ""]
    for name in BACKPTR_STRUCTS:
        if name == drop_struct:
            continue
        lines.append("pub struct %s {" % name)
        mtype = "void *m" if name == void_struct else "struct Module *m"
        lines.append("    %s;" % mtype)
        lines.append("}")
    lines.append("impl Module {")
    lines.append("    void slices_init()")
    lines.append("    {")
    for name in BACKPTR_STRUCTS:
        var = BINDINGS[name]
        rhs = "(void *)self" if bind_cast else "(struct Module *)self"
        lines.append("        %s.m = %s;" % (var, rhs))
    lines.append("    }")
    lines.append("}")
    if stale_cast:
        lines.append("impl ModulePathOps for ModulePaths {")
        lines.append("    int probe()")
        lines.append("    {")
        lines.append("        struct Module *m = (struct Module *)self->m;")
        lines.append("        (void)m;")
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
        ("one void *m field", {"void_struct": "ModuleLoad"}, False),
        ("cast back at the bind", {"bind_cast": True}, False),
        ("cast back at the read", {"stale_cast": True}, False),
        ("missing host struct", {"drop_struct": "ModuleCc"}, False),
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
            print("module_backptr: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("module_backptr: selftest ok (typed, void field, bind cast, "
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
            print("module_backptr: FAIL: " + e, file=sys.stderr)
        return 1
    print("module_backptr: OK (%d helper hosts typed as `struct Module *m`, "
          "binds typed, 0 read casts)" % len(BACKPTR_STRUCTS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
