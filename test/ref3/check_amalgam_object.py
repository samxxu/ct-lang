#!/usr/bin/env python3
"""REF-3 O2: AmalgamWriter object-shape characterization and structure gate.

M0 of the O2 plan (`docs/planning/ref3-o2-amalgam-design.md`). Two jobs:

  structure  -- the target object boundaries: `AmalgamWriter` owns the merge
                state (4 output sections, 3 write-once tables, userrefs),
                `ct_amal_buf`/`ct_amal_list` are collaborator objects,
                `ct_AmalgamTrim`/`ct_tr_names` own the SH-133 trim pass, the
                empty `RuntimeAmalgam { int unused; }` shell is gone (unit renamed), and the
                13 `pub ct_amalgam_*` C ABI signatures are unchanged.  The
                free-function residue must be exactly the 13 `ffi` adapters
                plus the tagged `pure` text helpers (free_fn_check is not
                landed; this fixture is the structural stand-in).

  behaviour  -- four byte-level characterizations of the compiler *source*
                under test.  The fixture rebuilds ct-ast from
                `selfhost/ct-ast` (seed -> emit -> cc) instead of trusting the
                committed `bootstrap/`, so a stale seed cannot hide a broken
                source.  Each case pins the sha256 of every generated product:

                  S1  `ct --emit-c` single product (merge_single + trim_compile)
                  S2  `ct build --emit-c=single` (AmalgamWriter.single +
                      trim_single + strip_tags)
                  S3  `ct build --emit-c=multi` (header/source merge +
                      trim_units/trim_vtables/trim_user/trim_runtime)
                  S4  default `ct build` per-unit product (trim_user +
                      strip_tags and the SH-135 builtin trim)

Structure checks are cumulative stages, so M1 can be green while M2 is red:

  --stage 1   merge side objectified (AmalgamWriter/buf/list), trim still free
  --stage 2   trim side objectified (ct_AmalgamTrim/ct_tr_names), free list closed

The default is stage 2.  `--behaviour-only` runs just the four cases.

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
UNIT = os.path.join(ROOT, "selfhost", "ct-ast", "build", "AmalgamWriter.h.ct")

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
    """Blank comments and string/char literals, keeping newlines and columns."""
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                out.append(" ")
                i += 1
        elif c == "/" and i + 1 < n and src[i + 1] == "*":
            out.append("  ")
            i += 2
            while i < n and not (src[i] == "*" and i + 1 < n and src[i + 1] == "/"):
                out.append("\n" if src[i] == "\n" else " ")
                i += 1
            if i < n:
                out.append("  ")
                i += 2
        elif c in "\"'":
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
        else:
            out.append(c)
            i += 1
    return "".join(out)


def matching_brace(code, pos):
    depth = 0
    i = pos
    while i < len(code):
        if code[i] == "{":
            depth += 1
        elif code[i] == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def spans(src):
    """(kind, owner, name, start_line, end_line, body_start, body_end, header_at)."""
    code = blank(src)
    funcs = []
    for m in re.finditer(r"^[ \t]*impl[ \t]+(\w+)[ \t]+for[ \t]+(\w+)[ \t]*\{", code, re.M):
        owner = m.group(2)
        body_start = m.end() - 1
        body_end = matching_brace(code, body_start)
        if body_end < 0:
            continue
        inner = code[body_start + 1:body_end]
        for fm in re.finditer(
                r"^[ \t]*(?:static[ \t]+)?(?:int|void|char[ \t]*\*[ \t]*|struct[ \t]+\w+[ \t]*\*[ \t]*)[ \t]*(\w+)[ \t]*\([^;{]*\)\s*\{",
                inner, re.M):
            pre = inner[: fm.start()]
            if pre.count("{") - pre.count("}") != 0:
                continue
            ob = body_start + 1 + fm.start() + fm.group(0).rfind("{")
            cb = matching_brace(code, ob)
            funcs.append(("method", owner, fm.group(1),
                          code.count("\n", 0, ob) + 1,
                          code.count("\n", 0, cb) + 1,
                          ob, cb, body_start + 1 + fm.start()))
    for m in re.finditer(
            r"^[ \t]*(?:pub[ \t]+)?(?:static[ \t]+)?(?:int|void|char[ \t]*\*[ \t]*|struct[ \t]+\w+[ \t]*\*[ \t]*)[ \t]*(\w+)[ \t]*\([^;{]*\)\s*\{",
            code, re.M):
        pre = code[: m.start()]
        if pre.count("{") - pre.count("}") != 0:
            continue
        ob = m.end() - 1
        cb = matching_brace(code, ob)
        funcs.append(("free", None, m.group(1),
                      code.count("\n", 0, ob) + 1,
                      code.count("\n", 0, cb) + 1,
                      ob, cb, m.start()))
    return funcs, code


def struct_body(src, name):
    code = blank(src)
    m = re.search(r"^[ \t]*(?:pub[ \t]+)?struct[ \t]+" + re.escape(name) + r"[ \t]*\{",
                  code, re.M)
    if not m:
        return None
    ob = m.end() - 1
    cb = matching_brace(code, ob)
    if cb < 0:
        return None
    return src[ob + 1:cb], code[ob + 1:cb]


def fields(src, name):
    body, body_code = struct_body(src, name) or (None, None)
    if body is None:
        return None
    out = []
    for line in body_code.splitlines():
        line = line.strip()
        if not line or line.startswith("/*") or line.startswith("*"):
            continue
        m = re.match(r"^(?:(?:pub|const|struct)[ \t]+)*[\w:]+(?:\s*<.*>)?\s*\*{0,2}\s*(\w+)\s*;$",
                     line)
        if m:
            out.append(m.group(1))
    return out


def has_impl(src, trait, owner):
    return re.search(r"^[ \t]*impl[ \t]+" + re.escape(trait) + r"[ \t]+for[ \t]+"
                     + re.escape(owner) + r"[ \t]*\{", src, re.M) is not None


def methods_of(funcs, owner):
    return {f[2]: f for f in funcs if f[0] == "method" and f[1] == owner}


def tag_before(src, header_at):
    """The `ct-free:` tag on the line immediately before `header_at`, if any."""
    before = src.rfind("\n", 0, header_at)
    if before < 0:
        return ""
    prev_start = src.rfind("\n", 0, before)
    line = src[prev_start + 1:before].strip()
    m = re.search(r"ct-free:\s*(\w+)", line)
    if m:
        return m.group(1)
    # the tag may also sit at the end of the declaration line itself
    line = src[header_at:src.find("\n", header_at)].strip()
    m = re.search(r"ct-free:\s*(\w+)", line)
    return m.group(1) if m else ""


# Baseline C ABI: every `pub` entry of the unit at a27df26cf. The fixture
# compares the whitespace-normalised parameter lists, so a refactor may move
# the body but not the exported signature.
ABI = [
    "pub void ct_amalgam_free(struct ct_amal_merge *m)",
    "pub int ct_amalgam_merge_header_to(struct ct_amal_buf *out, const char *banner, char **files, int nfiles, char **dropnames, int ndrop, int guard)",
    "pub int ct_amalgam_header(const char *outpath, const char *banner, char **files, int nfiles, char **dropnames, int ndrop)",
    "pub int ct_amalgam_merge_source_to(struct ct_amal_merge *m, int runtime, char **files, int nfiles, char **dropnames, int ndrop, int keep_line)",
    "pub int ct_amalgam_source(const char *outpath, const char *banner, char **files, int nfiles, char **dropnames, int ndrop)",
    "pub int ct_amalgam_single(const char *outpath, const char *banner, char **headers, int nheaders, char **sources, int nsources, char **runtime_headers, int nrheaders, char **runtime_sources, int nrsources, char **dropnames, int ndrop)",
    "pub int ct_amalgam_trim_runtime(const char *path, char **roots, int nroots, const char *root_text, int root_len)",
    "pub int ct_amalgam_trim_units(char **files, int nfiles, int *groups, char **roots, int nroots)",
    "pub int ct_amalgam_trim_vtables(const char *path, char **roots, int nroots)",
    "pub int ct_amalgam_trim_single(const char *path)",
    "pub int ct_amalgam_trim_compile(const char *path)",
    "pub int ct_amalgam_trim_user(const char *path)",
    "pub int ct_amalgam_strip_tags(const char *path)",
]
ABI_NAMES = [re.search(r"ct_amalgam_\w+", a).group(0) for a in ABI]

# The pure helpers that stay free: byte scanners with no state. Anything not
# in this list and not a `pub ct_amalgam_*` ffi adapter is a violation.
PURE = [
    "amal_space", "amal_ident_start", "amal_ident", "amal_dup", "norm_eq",
    "text_is_forward", "text_is_type", "text_is_def", "seek_nl", "next_item",
    "item_copy", "item_name", "strip_attr", "is_keyword",
    "tr_is_ident_start", "tr_is_ident",
]

# Functions whose *bodies* must leave the unit (they are stateful merge or trim
# internals, not pure scanners). Kept as a negative list so a half-done
# refactor cannot look green by deleting the helpers' callers.
MERGE_GONE = [
    "ab_need", "ab_put", "ab_cat", "ab_line", "ab_free", "al_add", "al_free",
    "read_all", "write_all", "item_seen", "decl_seen", "pp_seen",
    "text_seen_norm", "list_has_tag", "put_types", "uses_by_value", "merge_pp",
    "merge_single_header", "contains", "drop_name", "include_name",
    "pp_marker", "pp_guard",
]
TRIM_GONE = [
    "tr_names_free", "tr_names_add", "tr_names_has", "tr_names_has_len",
    "tr_names_add_idents", "tr_names_add_vtable_idents", "tr_names_add_calls",
    "tr_word_in", "tr_items_free", "tr_parse", "tr_static_fn_form",
    "tr_static_fn_proto", "tr_items_have_def", "tr_vtable_bounds",
    "tr_vtable_entry", "tr_vtable_values", "tr_vtable_pruned",
    "tr_vtable_rewrite", "tr_trim_core", "tr_trim_file_rt", "tr_strip_tags",
]


def signature_of(src, name):
    """Whitespace-normalised declaration at the first definition of `name`."""
    code = blank(src)
    for m in re.finditer(r"^pub[ \t]+(?:int|void)[ \t]+" + re.escape(name) + r"[ \t]*\(",
                         code, re.M):
        p = code.index("(", m.start())
        depth = 0
        j = p
        while j < len(code):
            if code[j] == "(":
                depth += 1
            elif code[j] == ")":
                depth -= 1
                if depth == 0:
                    break
            j += 1
        return " ".join(src[m.start():j + 1].split())
    return ""


def structure(stage):
    print("== structure (stage %d) ==" % stage)
    src = read(UNIT)
    funcs, code = spans(src)

    frees = [f for f in funcs if f[0] == "free"]
    ffree = {f[2]: f for f in frees}
    print("  info  free function(s): %d (baseline 73)" % len(frees))

    # -- shared: the shell is gone and the exported ABI is unchanged ---------
    rb = struct_body(src, "RuntimeAmalgam")
    if rb is not None and re.search(r"\bint[ \t]+unused[ \t]*;", rb[0]):
        bad("no `RuntimeAmalgam { int unused; }` shell remains")
    else:
        ok("the empty RuntimeAmalgam shell is gone")
    sigfail = []
    for want in ABI:
        name = re.search(r"ct_amalgam_\w+", want).group(0)
        got = signature_of(src, name)
        if got != want:
            sigfail.append("%s: %r" % (name, got))
    if sigfail:
        bad("13 ct_amalgam_* C ABI signatures are byte-identical", "; ".join(sigfail[:3]))
    else:
        ok("13 ct_amalgam_* C ABI signatures are byte-identical")

    if stage >= 1:
        if re.search(r"^[ \t]*pub[ \t]+struct[ \t]+AmalgamWriter[ \t]*\{", src, re.M):
            ok("AmalgamWriter record exists")
        else:
            bad("AmalgamWriter record exists")
        merge = fields(src, "ct_amal_merge") or []
        for needed in ("head", "user", "prelude", "rt", "defs", "decls", "pp",
                       "userrefs", "nuserrefs"):
            if needed not in merge:
                bad("ct_amal_merge owns `%s`" % needed)
                break
        else:
            ok("ct_amal_merge owns head/user/prelude/rt, defs/decls/pp, userrefs")
        wf = fields(src, "AmalgamWriter") or []
        want_f = ["head", "user", "prelude", "rt", "defs", "decls", "pp",
                  "userrefs", "nuserrefs"]
        miss_f = [f for f in want_f if f not in wf]
        if miss_f:
            bad("AmalgamWriter owns the merge state pieces",
                "missing " + ", ".join(miss_f))
        else:
            ok("AmalgamWriter owns the merge state pieces")
        writer = methods_of(funcs, "AmalgamWriter")
        want = ["init", "dispose", "adopt", "merge_header_to",
                "header", "merge_source_to", "source", "single", "merge_pp",
                "put_types", "uses_by_value", "merge_single_header",
                "contains", "drop_name", "include_name", "pp_marker", "pp_guard"]
        missing = [w for w in want if w not in writer]
        if missing:
            bad("AmalgamWriter merge methods", "missing " + ", ".join(missing))
        else:
            ok("AmalgamWriter owns the merge methods (%d)" % len(want))
        if has_impl(src, "AmalgamWriterOps", "AmalgamWriter"):
            ok("AmalgamWriter methods are an impl")
        else:
            bad("AmalgamWriter methods are an impl")
        for got, needed in (("AmalgamBufOps", "ct_amal_buf"),
                            ("AmalgamListOps", "ct_amal_list")):
            if has_impl(src, got, needed):
                ok("%s is an object impl (%s)" % (needed, got))
            else:
                bad("%s is an object impl (%s)" % (needed, got))
        buf = methods_of(funcs, "ct_amal_buf")
        for needed in ("init", "put", "cat", "line", "reserve", "load", "save",
                       "dispose", "same"):
            if needed not in buf:
                bad("ct_amal_buf method `%s` exists" % needed)
                break
        else:
            ok("ct_amal_buf has its sink/file methods")
        lst = methods_of(funcs, "ct_amal_list")
        for needed in ("add", "dispose", "has_name", "decl_seen", "has_text",
                       "has_tag"):
            if needed not in lst:
                bad("ct_amal_list method `%s` exists" % needed)
                break
        else:
            ok("ct_amal_list has its dedupe methods")
        left = [n for n in MERGE_GONE if n in ffree]
        if left:
            bad("merge helpers are gone from the free surface", ", ".join(left))
        else:
            ok("merge helpers are gone from the free surface")
        thin = []
        for name in ("ct_amalgam_merge_header_to", "ct_amalgam_header",
                     "ct_amalgam_merge_source_to", "ct_amalgam_source",
                     "ct_amalgam_single", "ct_amalgam_free"):
            f = ffree.get(name)
            if not f:
                thin.append(name + " (missing)")
                continue
            if f[4] - f[3] + 1 > 25:
                thin.append("%s (%d lines)" % (name, f[4] - f[3] + 1))
        if thin:
            bad("merge ffi adapters are thin (<= 25 lines)", ", ".join(thin))
        else:
            ok("merge ffi adapters are thin (<= 25 lines)")

    if stage >= 2:
        if re.search(r"^[ \t]*pub[ \t]+struct[ \t]+ct_AmalgamTrim[ \t]*\{", src, re.M):
            ok("ct_AmalgamTrim record exists")
        else:
            bad("ct_AmalgamTrim record exists")
        trimmer = methods_of(funcs, "ct_AmalgamTrim")
        want = ["run", "trim_file", "trim_units", "trim_vtables", "trim_single",
                "trim_compile", "trim_user", "strip_tags", "parse",
                "items_free", "static_fn_form", "vtable_bounds",
                "vtable_rewrite"]
        missing = [w for w in want if w not in trimmer]
        if missing:
            bad("ct_AmalgamTrim trim methods", "missing " + ", ".join(missing))
        else:
            ok("ct_AmalgamTrim owns the trim methods (%d)" % len(want))
        if has_impl(src, "AmalgamTrimOps", "ct_AmalgamTrim"):
            ok("ct_AmalgamTrim methods are an impl")
        else:
            bad("ct_AmalgamTrim methods are an impl")
        if has_impl(src, "TrNamesOps", "ct_tr_names"):
            ok("ct_tr_names is a name-set object")
        else:
            bad("ct_tr_names is a name-set object")
        names = methods_of(funcs, "ct_tr_names")
        for needed in ("add", "has", "has_len", "dispose"):
            if needed not in names:
                bad("ct_tr_names method `%s` exists" % needed)
                break
        else:
            ok("ct_tr_names has its set methods")
        left = [n for n in TRIM_GONE if n in ffree]
        if left:
            bad("trim helpers are gone from the free surface", ", ".join(left))
        else:
            ok("trim helpers are gone from the free surface")
        # the free surface is exactly the 13 ffi adapters + the pure scanners
        stray = []
        for f in frees:
            n = f[2]
            if n in ABI_NAMES:
                continue
            if n in PURE:
                if tag_before(src, f[7]) != "pure":
                    stray.append("%s (untagged pure)" % n)
                continue
            stray.append(n)
        if stray:
            bad("free surface is 13 ffi + tagged pure helpers", ", ".join(stray[:6]))
        else:
            ok("free surface is 13 ffi + %d tagged pure helpers" % len(PURE))
        if len(frees) > 13 + len(PURE):
            bad("free function count <= %d" % (13 + len(PURE)),
                "%d" % len(frees))
        else:
            ok("free function count is %d (baseline 73 -> %d)"
               % (len(frees), 13 + len(PURE)))
        thin = []
        for name in ABI_NAMES:
            f = ffree.get(name)
            if not f:
                thin.append(name + " (missing)")
                continue
            if f[4] - f[3] + 1 > 25:
                thin.append("%s (%d lines)" % (name, f[4] - f[3] + 1))
            body = src[f[5]:f[6]]
            if "." not in body and "->" not in body:
                thin.append("%s (no object call)" % name)
        if thin:
            bad("every ct_amalgam_* adapter is thin and calls the object",
                ", ".join(thin))
        else:
            ok("every ct_amalgam_* adapter is thin and calls the object")

    over = [f[2] for f in funcs if f[4] - f[3] + 1 > 300]
    if over:
        bad("no function body over 300 lines", ", ".join(over))
    else:
        ok("no function body over 300 lines")
    return funcs


# ---------------------------------------------------------------------------
# behaviour: rebuild ct-ast from the source tree, then pin product bytes
# ---------------------------------------------------------------------------

CASES = {
    "S1 single --emit-c": ["--emit-c", "-o", None,
                           "examples/01_greeter/greeter.ct"],
    "S2 build --emit-c=single": ["build", "--emit-c=single",
                                 "examples/01_greeter/greeter.ct"],
    "S3 build --emit-c=multi": ["build", "--emit-c=multi",
                                "examples/14_scalar_host/src/main.ct"],
    "S4 default build": ["build", "examples/01_greeter/greeter.ct"],
}

# path -> sha256 of the product at baseline a27df26cf. S1/S2 write one merged
# `.c`; S3 keeps the user unit plus the merged runtime; S4 keeps the per-unit
# user + builtin products (the SH-135 keep set).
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
    """seed -> emit current source -> cc. Returns the binary or None."""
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
    ap.add_argument("--stage", type=int, choices=(1, 2), default=2)
    ap.add_argument("--behaviour-only", action="store_true")
    ap.add_argument("--structure-only", action="store_true")
    a = ap.parse_args(argv)

    if not a.behaviour_only:
        structure(a.stage)
    work = tempfile.mkdtemp(prefix="ref3o2.")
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
        print("check_amalgam_object: FAIL (%d of %d)" % (len(FAILS), PASSES + len(FAILS)))
        return 1
    print("check_amalgam_object: OK (%d checks)" % PASSES)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
