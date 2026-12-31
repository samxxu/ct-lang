#!/usr/bin/env python3
"""abi-quality-check.py - ABI artifact assertions (ABI-AUDIT A1-A3, D-080/081/082).

Validates one built --lib fixture output directory:
  * .abi.h is declarations only, no private layout/vtable/iface;
  * .abi.h declarations exactly match the fixture's ABI surface in the
    exact symbol allowlist (D-081);
  * .abi.c wrappers preserve ownership (no hidden malloc/free/retain/release),
    ct_StepObj_from_* allocates wrapper only, returns 0 on failure, never
    retains/frees the receiver; ct_StepObj_free guards NULL and frees only the
    wrapper;
  * archive defined symbols exactly match allowlist public + bridge sets;
  * bridge definitions carry hidden visibility and never leak into .abi.h;
  * .abi.o undefined symbols are registered bridge or allowed-undefined rows;
  * exceptions file rows are not expired.

Usage:
  python3 tools/gates/abi-quality-check.py --fixture NAME --outdir DIR \
      --allowlist FILE --baseline FILE --exceptions FILE [--expect-no-source]
      [--nm nm]
"""
import argparse
import datetime
import os
import re
import subprocess
import sys


def mask_code(text):
    out = []
    i = 0
    n = len(text)
    state = "code"
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state == "code":
            if c == "/" and nxt == "/":
                state = "line"
                out.append(" ")
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "block"
                out.append("  ")
                i += 2
                continue
            if c == '"':
                state = "str"
                out.append(" ")
                i += 1
                continue
            if c == "'":
                state = "chr"
                out.append(" ")
                i += 1
                continue
            out.append(c)
            i += 1
        elif state == "line":
            if c == "\n":
                state = "code"
                out.append("\n")
            else:
                out.append(" ")
            i += 1
        elif state == "block":
            if c == "*" and nxt == "/":
                state = "code"
                out.append("  ")
                i += 2
            else:
                out.append("\n" if c == "\n" else " ")
                i += 1
        elif state in ("str", "chr"):
            quote = '"' if state == "str" else "'"
            if c == "\\" and i + 1 < n:
                out.append(" ")
                i += 2
                continue
            if c == quote:
                state = "code"
            out.append("\n" if c == "\n" else " ")
            i += 1
    return "".join(out)


def load_allowlist(path):
    rows = {}
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 3:
                continue
            fixture, kind, symbol = parts[0], parts[1], parts[2]
            rows.setdefault(fixture, {}).setdefault(kind, set()).add(symbol)
    return rows


def load_exceptions(path, today):
    issues = []
    if not os.path.exists(path):
        return issues
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 6:
                issues.append("malformed exception row: %s" % line.strip())
                continue
            expiry = parts[5]
            try:
                d = datetime.datetime.strptime(expiry, "%Y-%m-%d").date()
            except ValueError:
                issues.append("bad expiry date %r" % expiry)
                continue
            if d < today:
                issues.append("expired exception %s %s (expiry %s)"
                              % (parts[0], parts[1], expiry))
    return issues


def nm_symbols(nm, archive):
    p = subprocess.run([nm, "-g", "--defined-only", archive],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                       universal_newlines=True)
    if p.returncode != 0:
        raise RuntimeError((p.stderr or "").strip())
    syms = set()
    for line in p.stdout.splitlines():
        parts = line.split()
        if len(parts) >= 3 and parts[1] in ("T", "D", "B", "R", "S"):
            s = parts[2]
            if s.startswith("_"):
                s = s[1:]
            syms.add(s)
    return syms


def nm_undefined(nm, obj):
    p = subprocess.run([nm, "-u", obj], stdout=subprocess.PIPE,
                       stderr=subprocess.PIPE, universal_newlines=True)
    if p.returncode != 0:
        raise RuntimeError((p.stderr or "").strip())
    syms = set()
    for line in p.stdout.splitlines():
        parts = line.split()
        if parts:
            s = parts[-1]
            if s.startswith("_"):
                s = s[1:]
            syms.add(s)
    return syms


def parse_functions(code):
    """Return [(name, body)] for C function definitions in masked code."""
    funcs = []
    pat = re.compile(r"\b(ct_[A-Za-z0-9_]+)\s*\([^;{}]*\)\s*\{")
    pos = 0
    while True:
        m = pat.search(code, pos)
        if not m:
            break
        i = m.end() - 1
        d = 0
        j = i
        while j < len(code):
            if code[j] == "{":
                d += 1
            elif code[j] == "}":
                d -= 1
                if d == 0:
                    break
            j += 1
        funcs.append((m.group(1), code[i:j + 1]))
        pos = j + 1
    return funcs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--fixture", required=True)
    ap.add_argument("--outdir", required=True)
    ap.add_argument("--allowlist", required=True)
    ap.add_argument("--baseline", required=True)
    ap.add_argument("--exceptions", required=True)
    ap.add_argument("--expect-no-source", action="store_true")
    ap.add_argument("--nm", default=os.environ.get("NM", "nm"))
    args = ap.parse_args()

    fails = []
    oks = []
    outdir = os.path.abspath(args.outdir)
    fixture = args.fixture

    allow = load_allowlist(args.allowlist)
    if fixture not in allow:
        print("FAIL abi-quality[%s]: fixture absent from allowlist" % fixture)
        return 1
    public = allow[fixture].get("public", set())
    bridge = allow[fixture].get("bridge", set())
    header_allow = allow[fixture].get("header", set())
    allowed_undef = allow[fixture].get("allowed-undefined", set())
    all_public = set()
    for f, kinds in allow.items():
        all_public |= kinds.get("public", set())
    common_layer = set()
    fixtures = list(allow.keys())
    if fixtures:
        common_layer = set(allow[fixtures[0]].get("public", set()))
        for f in fixtures[1:]:
            common_layer &= allow[f].get("public", set())

    header = os.path.join(outdir, "x.abi.h")
    source = os.path.join(outdir, "x.abi.c")
    archive = os.path.join(outdir, "libx.a")
    obj = os.path.join(outdir, "x.abi.o")

    if not os.path.isfile(header):
        fails.append(".abi.h missing")
    else:
        htext = open(header, "r", encoding="utf-8").read()
        hcode = mask_code(htext)
        if "{" in hcode:
            fails.append(".abi.h carries definitions/braces (declarations only)")
        if re.search(r"_vtbl|_iface|__vptr|_vtable", htext):
            fails.append(".abi.h leaks vtable/iface spelling")
        if "ct_abi_bridge_" in htext:
            fails.append(".abi.h declares a bridge symbol")
        hfuncs = set(re.findall(r"\b(ct_[A-Za-z0-9_]+)\s*\(", hcode))
        expected = header_allow
        if hfuncs != expected:
            missing = sorted(expected - hfuncs)
            extra = sorted(hfuncs - expected)
            fails.append(".abi.h declaration set != allowlist header surface"
                         " (missing=%s extra=%s)" % (missing[:6], extra[:6]))
        else:
            oks.append(".abi.h declarations match exact allowlist")

    if args.expect_no_source:
        if os.path.exists(source):
            fails.append(".abi.c generated for ABI-pub-only fixture (must not)")
        else:
            oks.append("no .abi.c for ABI-pub-only fixture")
    else:
        if not os.path.isfile(source):
            fails.append(".abi.c missing")
        else:
            stext = open(source, "r", encoding="utf-8").read()
            scode = mask_code(stext)
            if re.search(r"_vtbl|_iface|__vptr|_vtable", stext):
                fails.append(".abi.c leaks vtable/iface spelling")
            funcs = parse_functions(scode)
            fnames = {n for n, b in funcs}
            if os.path.isfile(header):
                extra_defs = sorted(fnames - hfuncs)
                if extra_defs:
                    fails.append(".abi.c defines symbols not in .abi.h: %s"
                                 % extra_defs[:6])
                else:
                    oks.append(".abi.c wrappers are declared in .abi.h")
            # ownership / error-path checks
            alloc_re = re.compile(r"\b(malloc|calloc|realloc|free|retain|release)\s*\(")
            release_re = re.compile(r"\b(free|realloc|retain|release)\s*\(")
            before = len(fails)
            for name, body in funcs:
                if name.startswith("ct_StepObj_from_"):
                    if not re.search(r"\b(malloc|calloc)\s*\(", body):
                        fails.append("%s does not allocate the wrapper" % name)
                    if not re.search(r"if\s*\(\s*!\s*\w+\s*\)\s*return\s+0\s*;", body):
                        fails.append("%s missing failure return 0" % name)
                    if release_re.search(body):
                        fails.append("%s has hidden ownership call" % name)
                    if re.search(r"\bretain\b|\brelease\b", body):
                        fails.append("%s retains/releases receiver" % name)
                elif name == "ct_StepObj_free":
                    if not re.search(r"if\s*\(\s*!\s*self\s*\)\s*return\s*;", body):
                        fails.append("%s missing NULL guard" % name)
                    if not re.search(r"\bfree\s*\(\s*self\s*\)\s*;", body):
                        fails.append("%s does not free the wrapper" % name)
                    if re.search(r"\bct_[A-Za-z0-9_]+_free\s*\(", body):
                        fails.append("%s frees the underlying object" % name)
                elif name.startswith("ct_StepObj_"):
                    if alloc_re.search(body):
                        fails.append("%s performs allocation/ownership work" % name)
                else:
                    # plain wrapper: only forwards to the bridge
                    if alloc_re.search(body):
                        fails.append("%s has hidden malloc/free/retain/release" % name)
                    if not re.search(r"\bct_abi_bridge_[A-Za-z0-9_]+\s*\(", body):
                        fails.append("%s does not forward to a bridge" % name)
            if len(fails) == before:
                oks.append(".abi.c wrapper ownership/error paths clean")
            if re.search(r"struct\s+ct_StepObj\s*\{", stext) and fixture == "b":
                oks.append("ct_StepObj layout private to .abi.c")
            for s in sorted(bridge):
                if re.search(r"struct\s+ct_StepObj\s*\{", stext) and \
                   s.startswith("ct_abi_bridge_"):
                    pass

    # Bridge hidden visibility in the implementation unit(s).
    if bridge:
        impl_text = []
        for name in os.listdir(outdir):
            if name.endswith(".c") and not name.endswith(".abi.c"):
                impl_text.append(open(os.path.join(outdir, name),
                                      "r", encoding="utf-8").read())
        blob = "\n".join(impl_text)
        for s in sorted(bridge):
            found = False
            for line in blob.splitlines():
                if s in line and "visibility" in line and "hidden" in line:
                    found = True
                    break
            if not found:
                fails.append("bridge %s not hidden in implementation unit" % s)
        if not any("bridge" in f and "hidden" in f for f in fails):
            oks.append("bridges hidden in implementation unit")

    # Archive symbol surface exact match.
    if not os.path.isfile(archive):
        fails.append("archive libx.a missing")
    else:
        try:
            syms = nm_symbols(args.nm, archive)
            want = set(public) | set(bridge)
            if syms != want:
                extra = sorted(syms - want)
                missing = sorted(want - syms)
                fails.append("archive symbols != allowlist (extra=%s missing=%s)"
                             % (extra[:6], missing[:6]))
            else:
                oks.append("archive defined symbols exactly match allowlist")
        except RuntimeError as e:
            fails.append("nm archive failed: %s" % e)

    # Undefined symbols of .abi.o.
    if os.path.isfile(obj):
        try:
            undef = nm_undefined(args.nm, obj)
            badu = sorted(undef - set(bridge) - set(allowed_undef))
            if badu:
                fails.append(".abi.o undefined symbols not allowed: %s" % badu[:6])
            else:
                oks.append(".abi.o undefined symbols allowlisted")
        except RuntimeError as e:
            fails.append("nm .abi.o failed: %s" % e)

    baseline = args.baseline
    if not os.path.exists(baseline):
        fails.append("abi-quality-baseline.tsv missing")
    elif not os.path.exists(args.exceptions):
        fails.append("abi-exceptions.tsv missing")
    else:
        for e in load_exceptions(args.exceptions, datetime.date.today()):
            fails.append(e)

    for o in oks:
        print("ok   %s: %s" % (fixture, o))
    for f in fails:
        print("FAIL abi-quality[%s]: %s" % (fixture, f))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
