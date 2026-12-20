#!/usr/bin/env python3
"""REF-3 O4: TBuilder object-shape characterization and structure gate.

M0 of the O4 slice (`docs/planning/ref3-oo-unitization.md` §2.1).  Two jobs:

  structure  -- the target object boundaries: `ct_TbState` owns the walk state
                and its scope-stack/query operations; `ct_TypeBuilder`,
                `ct_ExprBuilder`, `ct_StmtBuilder` and `ct_BlockBuilder` are
                the injected sub-builders (each a narrow trait method table);
                `TBuilder` is the root object that carries the context, the
                state and the four sub-builders.  The `tb_*` free-function
                family is gone: the only free functions left are the five
                `ct_tir_*` C ABI entries.

  behaviour  -- characterizations of the compiler *source* under test.  The
                fixture rebuilds ct-ast from `selfhost/ct-ast` (seed -> emit
                -> cc) instead of trusting the committed `bootstrap/`, then
                pins the sha256 of every generated product plus one diagnostic
                transcript.  A stale seed cannot hide a broken source.

Stages are cumulative, so O4 can land in slices:

  --stage 1   ct_TbState: state fields + scope-stack/query methods
  --stage 2   + ct_TypeBuilder (type inference / trait rows)
  --stage 3   + ct_ExprBuilder (expressions and their targets)
  --stage 4   + ct_StmtBuilder / ct_BlockBuilder; `tb_*` free functions 0

A fifth check runs at every stage: the compiler tree's import graph has no
cycle (REF-3 B4: the sub-builders must not introduce one, so the mutually
recursive cluster stays in one unit behind object references).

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
UNIT = os.path.join(ROOT, "selfhost", "ct-ast")
TBFILE = os.path.join(UNIT, "tir", "TBuilder.type.ct")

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
            continue
        if c == "/" and i + 1 < n and src[i + 1] == "*":
            out.append("  ")
            i += 2
            while i < n and not (src[i] == "*" and i + 1 < n and src[i + 1] == "/"):
                out.append("\n" if src[i] == "\n" else " ")
                i += 1
            if i < n:
                out.append("  ")
                i += 2
            continue
        if c == '"' or c == "'":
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
            continue
        out.append(c)
        i += 1
    return "".join(out)


def unit_file(name):
    return os.path.join(UNIT, name)


def code_of(name):
    p = unit_file(name)
    if not os.path.isfile(p):
        return None
    return blank(read(p))


def match_braces(code):
    pairs = {}
    stack = []
    for i, c in enumerate(code):
        if c == "{":
            stack.append(i)
        elif c == "}":
            if not stack:
                continue
            pairs[stack.pop()] = i
    return pairs


def top_blocks(code):
    """(open, close, head text) for depth-0 braces."""
    pairs = match_braces(code)
    out = []
    for o in sorted(pairs):
        depth = 0
        for c in code[:o]:
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
        if depth == 0:
            head = code[code.rfind(";", 0, o) + 1:o]
            out.append((o, pairs[o], head))
    return out


def line_of(code, pos):
    return code.count("\n", 0, pos) + 1


def impl_spans(code):
    """(lines, name) for every depth-0 `impl ... {` block."""
    out = []
    for o, c, head in top_blocks(code):
        m = re.search(r"\bimpl\b\s*([A-Za-z_]\w*)", head)
        if m:
            out.append((line_of(code, c) - line_of(code, o) + 1, m.group(1)))
    return out


def free_functions(code):
    """Names of depth-0 function definitions (no `impl` around them)."""
    pairs = match_braces(code)
    names = []
    for o, c, head in top_blocks(code):
        if re.search(r"\b(struct|union|enum|trait)\b", head):
            continue
        if re.search(r"\bimpl\b", head):
            continue
        m = re.search(r"([A-Za-z_]\w*)\s*\([^;]*\)\s*$", head)
        if m and pairs.get(o) == c:
            names.append(m.group(1))
    return names


def method_names(code):
    """Names of methods inside depth-0 `impl` blocks."""
    pairs = match_braces(code)
    out = set()
    for o, c, head in top_blocks(code):
        if not re.search(r"\bimpl\b", head):
            continue
        body = code[o + 1:c]
        for x, y, mhead in top_blocks(body):
            m = re.search(r"([A-Za-z_]\w*)\s*\([^;]*\)\s*$", mhead)
            if m and pairs.get(o + 1 + x) == o + 1 + y:
                out.add(m.group(1))
    return out


def struct_body(code, name):
    m = re.search(r"pub\s+struct\s+%s\s*\{(.*?)\n\}\s*(use\s+[^;]+;)?"
                  % re.escape(name), code, re.S)
    if not m:
        return None, ""
    return m.group(1), (m.group(2) or "")


def has_field(body, name):
    return re.search(r"\b%s\b" % re.escape(name), body) is not None


def has_method(code, name):
    return re.search(r"(?m)^\s*[A-Za-z_][^\n;{}]*\b%s\s*\([^;]*\)\s*$"
                     % re.escape(name), code) is not None


def struct_uses_trait(code, name, trait):
    body, uses = struct_body(code, name)
    if body is None:
        return False
    return re.search(r"\b%s\b" % re.escape(trait), uses) is not None


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


# Baseline products captured at 62c7df836 (the O3 closeout).  The O3 fixture
# pins the same 12 files; keeping the table identical makes a cross-slice
# regression visible as one changed row.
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

# `ct test/ast/errors/L31_14_assign.ct` (source-relative spelling, stderr only).
DIAG_FILE = "test/ast/errors/L31_14_assign.ct"
DIAG_STDERR = "1c94928905206ea64dd1094cc750a1ec76406381d50a58e0f4974600e78e53ec"

# The C ABI entry points are the only free functions O4 leaves behind.
ABI_ENTRIES = {
    "ct_tir_shadow_on",
    "ct_tir_build_program",
    "ct_tir_shadow_program",
    "ct_tir_build_unit",
    "ct_tir_shadow_unit",
}


def scan_stage1(code):
    print("== stage 1: ct_TbState (walk state + scope stack) ==")
    body, uses = struct_body(code, "ct_TbState")
    if body is None:
        bad("ct_TbState is declared")
        return
    ok("ct_TbState is declared")
    missing = [f for f in ("ctx", "m", "unit", "file", "scope", "func_decl",
                           "self_type", "in_template", "ret_type", "mod_unit",
                           "stack", "nstack", "stackcap", "failed")
               if not has_field(body, f)]
    if missing:
        bad("ct_TbState carries the walk state", "missing " + ", ".join(missing))
    else:
        ok("ct_TbState carries the walk state")
    if "TbStateOps" not in uses:
        bad("ct_TbState owns its operations through TbStateOps")
    else:
        ok("ct_TbState owns its operations through TbStateOps")
    missing = [m for m in ("push_scope", "pop_scope", "find_var", "line",
                           "col", "find_decl", "find_unit", "reserve")
               if not has_method(code, m)]
    if missing:
        bad("TbStateOps implements the scope/query operations",
            "missing " + ", ".join(missing))
    else:
        ok("TbStateOps implements the scope/query operations")
    for fn in ("tb_push_scope", "tb_pop_scope", "tb_find_var", "tb_line",
               "tb_col", "tb_find_decl", "tb_find_unit", "tb_reserve"):
        if re.search(r"\b%s\s*\(" % fn, code):
            bad("`%s` is no longer a free function" % fn)
            break
    else:
        ok("the state helpers are no longer free functions")
    tb_body, _ = struct_body(code, "TBuilder")
    if tb_body is None:
        bad("TBuilder is declared")
    elif has_field(tb_body, "st"):
        ok("TBuilder carries the ct_TbState by value")
    else:
        bad("TBuilder carries the ct_TbState by value")


def scan_stage2(code):
    print("== stage 2: ct_TypeBuilder (inference + trait rows) ==")
    body, uses = struct_body(code, "ct_TypeBuilder")
    if body is None:
        bad("ct_TypeBuilder is declared")
        return
    ok("ct_TypeBuilder is declared")
    missing = [f for f in ("st",) if not has_field(body, f)]
    if missing:
        bad("ct_TypeBuilder is injected with the shared state",
            "missing " + ", ".join(missing))
    else:
        ok("ct_TypeBuilder is injected with the shared state")
    if not re.search(r"\bTypeBuilderOps\b", uses):
        bad("ct_TypeBuilder owns its method table through TypeBuilderOps")
    else:
        ok("ct_TypeBuilder owns its method table through TypeBuilderOps")
    missing = [m for m in ("type_of", "own_of", "member_type", "call_ret",
                           "trait_canon", "trait_ret", "vclass", "expr_kind",
                           "ensure_trait") if not has_method(code, m)]
    if missing:
        bad("ct_TypeBuilder implements the inference/trait-row methods",
            "missing " + ", ".join(missing))
    else:
        ok("ct_TypeBuilder implements the inference/trait-row methods")
    for fn in ("tb_type_of", "tb_own_of", "tb_member_type", "tb_call_ret",
               "tb_trait_canon", "tb_trait_ret", "tb_vclass",
               "tb_expr_kind", "tb_ensure_trait", "tb_trait"):
        if re.search(r"\b%s\s*\(" % fn, code):
            bad("`%s` is no longer a free function" % fn)
            break
    else:
        ok("the type helpers are no longer free functions")
    tb_body, _ = struct_body(code, "TBuilder")
    if tb_body is None or not has_field(tb_body, "types"):
        bad("TBuilder carries the ct_TypeBuilder")
    else:
        ok("TBuilder carries the ct_TypeBuilder")


def scan_stage3(code):
    print("== stage 3: ct_ExprBuilder (expressions + targets) ==")
    body, uses = struct_body(code, "ct_ExprBuilder")
    if body is None:
        bad("ct_ExprBuilder is declared")
        return
    ok("ct_ExprBuilder is declared")
    missing = [f for f in ("st", "types", "stmts") if not has_field(body, f)]
    if missing:
        bad("ct_ExprBuilder is injected with state + collaborators",
            "missing " + ", ".join(missing))
    else:
        ok("ct_ExprBuilder is injected with state + collaborators")
    if not re.search(r"\bExprBuilderOps\b", uses):
        bad("ct_ExprBuilder owns its method table through ExprBuilderOps")
    else:
        ok("ct_ExprBuilder owns its method table through ExprBuilderOps")
    missing = [m for m in ("expr", "expr_children", "expr_kid", "target",
                           "target_call", "target_mcall", "target_var",
                           "set_target") if not has_method(code, m)]
    if missing:
        bad("ct_ExprBuilder implements the expression/target methods",
            "missing " + ", ".join(missing))
    else:
        ok("ct_ExprBuilder implements the expression/target methods")
    for fn in ("tb_expr", "tb_expr_children", "tb_expr_kid", "tb_target",
               "tb_target_call", "tb_target_mcall", "tb_target_var",
               "tb_set_target"):
        if re.search(r"\b%s\s*\(" % fn, code):
            bad("`%s` is no longer a free function" % fn)
            break
    else:
        ok("the expression helpers are no longer free functions")
    tb_body, _ = struct_body(code, "TBuilder")
    if tb_body is None or not has_field(tb_body, "exprs"):
        bad("TBuilder carries the ct_ExprBuilder")
    else:
        ok("TBuilder carries the ct_ExprBuilder")


def scan_stage4(code):
    print("== stage 4: ct_StmtBuilder / ct_BlockBuilder; tb_* family 0 ==")
    for name, fields, trait in (
            ("ct_StmtBuilder", ("st", "types", "exprs", "blocks"),
             "StmtBuilderOps"),
            ("ct_BlockBuilder", ("st", "stmts"), "BlockBuilderOps")):
        body, uses = struct_body(code, name)
        if body is None:
            bad("%s is declared" % name)
            continue
        missing = [f for f in fields if not has_field(body, f)]
        if missing:
            bad("%s is injected with state + collaborators" % name,
                "missing " + ", ".join(missing))
        else:
            ok("%s is injected with state + collaborators" % name)
        if not re.search(r"\b%s\b" % trait, uses):
            bad("%s owns its method table through %s" % (name, trait))
        else:
            ok("%s owns its method table through %s" % (name, trait))
    missing = [m for m in ("stmt", "stmt_decl", "stmt_decls", "stmt_defer",
                           "stmt_if", "stmt_for", "stmt_loop",
                           "stmt_match_arm", "declare", "attr_delete",
                           "block") if not has_method(code, m)]
    if missing:
        bad("the statement/block builders implement their methods",
            "missing " + ", ".join(missing))
    else:
        ok("the statement/block builders implement their methods")

    tb_body, uses = struct_body(code, "TBuilder")
    if tb_body is None:
        bad("TBuilder is declared")
        return
    missing = [f for f in ("ctx", "st", "types", "exprs", "stmts", "blocks")
               if not has_field(tb_body, f)]
    if missing:
        bad("TBuilder carries the context, the state and the four sub-builders",
            "missing " + ", ".join(missing))
    else:
        ok("TBuilder carries the context, the state and the four sub-builders")
    if not re.search(r"\bTBuilderOps\b", uses):
        bad("TBuilder owns its build/declaration methods through a trait")
    else:
        ok("TBuilder owns its build/declaration methods through a trait")

    names = free_functions(code)
    residue = [n for n in names if n not in ABI_ENTRIES]
    if residue:
        bad("the only free functions left are the C ABI entries",
            ", ".join(residue[:6]))
    else:
        ok("the only free functions left are the %d C ABI entries"
           % len(ABI_ENTRIES))
    if re.search(r"\btb_[a-z_]+\s*\(", code):
        bad("no `tb_*` free-function call/definition remains")
    else:
        ok("no `tb_*` free-function call/definition remains")
    if re.search(r"\bmemset\s*\([^;]*\b(?:g_tb|tb|root)\b", code) or \
       re.search(r"\bmemset\s*\([^;]*sizeof\s*\(\s*struct\s+TBuilder", code):
        bad("the builder object is reset field-by-field, never memset")
    else:
        ok("the builder object is reset field-by-field, never memset")
    if re.search(r"(?m)^static\s+struct\s+TBuilder\s+\w+\s*;", code):
        ok("the build root has exactly one static TBuilder instance")
    else:
        bad("the build root has exactly one static TBuilder instance")

    over = ["%s %d" % (n, ln) for ln, n in impl_spans(code) if ln > 600]
    if over:
        bad("every TBuilder impl block is <=600 lines", ", ".join(over[:3]))
    else:
        ok("every TBuilder impl block is <=600 lines")


IMPORT_RE = re.compile(r"^\s*import\s+([A-Za-z0-9_:]+)\s*;", re.M)


def scan_cycles():
    print("== import graph (REF-3 B4: no cycle) ==")
    files = {}
    for base in (UNIT, os.path.join(ROOT, "lib", "core")):
        for dirpath, _dirs, names in os.walk(base):
            for name in names:
                if name.endswith(".ct"):
                    stem = name[:-5]
                    if stem.endswith(".h"):
                        stem = stem[:-2]
                    elif stem.endswith(".m"):
                        stem = stem[:-2]
                    files.setdefault(stem, []).append(
                        os.path.join(dirpath, name))
    edges = {}
    for stem, paths in files.items():
        deps = []
        for p in paths:
            for m in IMPORT_RE.finditer(read(p)):
                dep = m.group(1).rsplit("::", 1)[-1]
                if dep in files and dep != stem:
                    deps.append(dep)
        edges[stem] = sorted(set(deps))

    state = {}
    stack = []
    cycles = []

    def dfs(node):
        state[node] = 1
        stack.append(node)
        for nxt in edges.get(node, []):
            if state.get(nxt) == 1:
                cycles.append(stack[stack.index(nxt):] + [nxt])
                return True
            if state.get(nxt) is None and dfs(nxt):
                return True
        stack.pop()
        state[node] = 2
        return False

    for node in sorted(edges):
        if state.get(node) is None:
            if dfs(node):
                break
    if cycles:
        bad("the compiler import graph is acyclic", " -> ".join(cycles[0]))
    else:
        ok("the compiler import graph is acyclic (%d units, %d edges)"
           % (len(edges), sum(len(v) for v in edges.values())))


def structure(stage):
    src = read(TBFILE)
    code = blank(src)
    if not re.search(r"(?m)^pub\s+struct\s+TBuilder\s*\{", code):
        bad("tir/TBuilder.type.ct declares pub struct TBuilder")
        return
    scan_stage1(code)
    if stage >= 2:
        scan_stage2(code)
    if stage >= 3:
        scan_stage3(code)
    if stage >= 4:
        scan_stage4(code)
    scan_cycles()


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

    r = run([ct, DIAG_FILE, "-o", os.path.join(work, "diag.c")], ROOT, env)
    if r.returncode != 1:
        bad("diagnostic fixture still fails the compile (rc=1)", "rc=%d" % r.returncode)
    elif hashlib.sha256(r.stderr).hexdigest() != DIAG_STDERR:
        bad("diagnostic transcript is byte-identical to baseline",
            hashlib.sha256(r.stderr).hexdigest())
    else:
        ok("diagnostic transcript is byte-identical to baseline")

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
    ap.add_argument("--stage", type=int, choices=(1, 2, 3, 4), default=4)
    ap.add_argument("--behaviour-only", action="store_true")
    ap.add_argument("--structure-only", action="store_true")
    a = ap.parse_args(argv)

    if not a.behaviour_only:
        structure(a.stage)
    work = tempfile.mkdtemp(prefix="ref3o4.")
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
        print("check_tbuilder_objects: FAIL (%d of %d)"
              % (len(FAILS), PASSES + len(FAILS)))
        return 1
    print("check_tbuilder_objects: OK (%d checks)" % PASSES)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
