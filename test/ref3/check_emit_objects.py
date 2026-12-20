#!/usr/bin/env python3
"""REF-3 O3: emitter writer object-shape characterization and structure gate.

M0 of `docs/planning/ref3-o3-emit-design.md`. Two jobs:

  structure  -- the target object boundaries. Stage 1 clears the two `g_plan`
                locations (the plan becomes an `LModule` field and the emit
                side loses its dead handle). Stage 2 makes `EmitShell` a
                `ShellWriter` object over an injected `WriterContext`. Stage 3
                and 4 are the `DeclWriter`/`EntryWriter` continuations; they
                stay red until those slices land, so a partial O3 cannot claim
                the whole target.

  behaviour  -- characterizations of the compiler *source* under test. The
                fixture rebuilds ct-ast from `selfhost/ct-ast` (seed -> emit ->
                cc) instead of trusting the committed `bootstrap/`, then pins
                the sha256 of every generated product plus one diagnostic
                transcript. A stale seed cannot hide a broken source.

Stages are cumulative, so M1 can be green while M2 is red:

  --stage 1   g_plan gone; plan owned by LModule; dead bind plumbing removed
  --stage 2   + WriterContext/ShellWriter (EmitShell shell removed)
  --stage 3   + DeclWriter (EmitDecl shell removed)
  --stage 4   + EntryWriter (EmitEntry shell removed)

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
    spans = impl_spans(code)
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


def near_tag(src, name, tag):
    """True when the comment immediately above a function carries `tag`."""
    for m in re.finditer(r"(?m)^[^\n]*\b%s\s*\(" % re.escape(name), src):
        head = src[max(0, m.start() - 400):m.start()]
        if re.search(r"ct-free:\s*%s" % re.escape(tag), head):
            return True
    return False


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


# Baseline products captured from c0c968b14 (the O2 closeout). The O2 fixture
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

EMPTY_SHELL = re.compile(r"pub\s+struct\s+%s\s*\{\s*int\s+unused\s*;\s*\}")

GS = {  # unit file -> short name used in messages
    "emit/EmitterCore.type.ct": "EmitterCore",
    "emit/ShellWriter.type.ct": "ShellWriter",
    "emit/EmitShell.h.ct": "EmitShell",
    "emit/DeclWriter.type.ct": "DeclWriter",
    "emit/EntryWriter.h.ct": "EntryWriter",
    "emit/Emitter.h.ct": "Emitter",
    "lir/LModule.type.ct": "LModule",
    "lir/LModuleTypes.type.ct": "LModuleTypes",
    "build/EmitBoundary.type.ct": "EmitBoundary",
}


def scan_stage1():
    print("== stage 1: g_plan ownership ==")
    hits = []
    for dp, _, files in os.walk(UNIT):
        for f in files:
            if not f.endswith(".ct"):
                continue
            p = os.path.join(dp, f)
            if re.search(r"\bg_plan\b", blank(read(p))):
                hits.append(os.path.relpath(p, ROOT))
    if hits:
        bad("no `g_plan` global anywhere in selfhost/ct-ast", ", ".join(hits[:4]))
    else:
        ok("no `g_plan` global anywhere in selfhost/ct-ast")

    types = code_of("lir/LModuleTypes.type.ct") or ""
    m = re.search(r"pub\s+struct\s+LModule\s*\{(.*?)\n\}", types, re.S)
    if m and re.search(r"struct\s+LModulePlan\s+plan\s*;", m.group(1)):
        ok("LModule owns the plan as a field")
    else:
        bad("LModule owns the plan as a field")

    lmod = code_of("lir/LModule.type.ct") or ""
    if re.search(r"static\s+struct\s+LModulePlan\s+\w+\s*;", lmod):
        bad("LModule no longer declares a file-scope plan object")
    else:
        ok("LModule no longer declares a file-scope plan object")
    if "return &g_lir.plan;" in lmod:
        ok("lmod_plan_get returns the LModule field (injection point)")
    else:
        bad("lmod_plan_get returns the LModule field (injection point)")
    if re.search(r"plan\s*=\s*self->plan\s*;", lmod) and \
       re.search(r"self->plan\s*=\s*plan\s*;", lmod):
        ok("lmod_reset preserves the plan across the per-unit reset")
    else:
        bad("lmod_reset preserves the plan across the per-unit reset")

    for name in ("emit/Emitter.h.ct", "emit/EntryWriter.h.ct",
                 "build/EmitBoundary.type.ct"):
        src = code_of(name) or ""
        if "bind_plan" in src:
            bad("%s: dead bind_plan plumbing removed" % name)
        else:
            ok("%s: dead bind_plan plumbing removed" % name)
    mod = code_of("build/Module.h.ct") or ""
    if "bind_plan" in mod:
        bad("Module.h.ct: dead bind_plan call removed")
    else:
        ok("Module.h.ct: dead bind_plan call removed")


def scan_stage2():
    print("== stage 2: WriterContext + ShellWriter ==")
    p = unit_file("emit/EmitShell.h.ct")
    if os.path.isfile(p):
        bad("emit/EmitShell.h.ct is gone (unit renamed after its object)")
    else:
        ok("emit/EmitShell.h.ct is gone (unit renamed after its object)")
    if not os.path.isfile(unit_file("emit/ShellWriter.type.ct")):
        bad("emit/ShellWriter.type.ct exists")
        return
    ok("emit/ShellWriter.type.ct exists")
    src = read(unit_file("emit/ShellWriter.type.ct"))
    code = blank(src)

    if re.search(r"pub\s+struct\s+ShellWriter\s*\{\s*int\s+unused\s*;\s*\}", code):
        bad("ShellWriter is a real object, not an `int unused` shell")
    elif re.search(r"pub\s+struct\s+ShellWriter\s*\{", code):
        ok("ShellWriter is a real object, not an `int unused` shell")
    else:
        bad("ShellWriter is declared")

    m = re.search(r"pub\s+struct\s+ShellWriter\s*\{(.*?)\}\s*use\s+([^;]+);", code, re.S)
    if m:
        uses = [x.strip() for x in m.group(2).split(",")]
        ok("ShellWriter uses %d writer trait(s)" % len(uses))
    else:
        bad("ShellWriter declares its writer traits on the struct")

    core = code_of("emit/EmitterCore.type.ct") or ""
    m = re.search(r"pub\s+struct\s+WriterContext\s*\{(.*?)\n\}", core, re.S)
    if not m:
        bad("WriterContext is declared in EmitterCore")
    else:
        body = m.group(1)
        missing = [f for f in ("host", "plan", "out", "path", "unit", "header")
                   if not re.search(r"\b%s\b" % f, body)]
        if missing:
            bad("WriterContext carries host/plan/out/path/unit/header",
                "missing " + ", ".join(missing))
        else:
            ok("WriterContext carries host/plan/out/path/unit/header")

    if re.search(r"\bimpl\s+EmitShell\s+for\s+Emitter", code) or \
       re.search(r"\bstruct\s+EmitShell\b", core):
        bad("the old EmitShell type/trait is gone")
    else:
        ok("the old EmitShell type/trait is gone")

    emit = code_of("emit/Emitter.h.ct") or ""
    if "import emit::ShellWriter;" in read(unit_file("emit/Emitter.h.ct")) and \
       re.search(r"struct\s+ShellWriter\s+\w+\s*;", emit):
        ok("Emitter constructs a ShellWriter instead of writing the shell itself")
    else:
        bad("Emitter constructs a ShellWriter instead of writing the shell itself")

    names = free_functions(code)
    if not names:
        ok("ShellWriter unit has no free-function residue")
    else:
        allowed = [n for n in names if near_tag(src, n, "ffi") or near_tag(src, n, "pure")]
        if len(allowed) == len(names):
            ok("ShellWriter free-function residue is tagged (%d)" % len(names))
        else:
            bad("ShellWriter free-function residue is tagged",
                ", ".join([n for n in names if n not in allowed][:6]))

    over = ["%s %d" % (n, ln) for ln, n in impl_spans(code) if ln > 600]
    if over:
        bad("every ShellWriter impl block is <=600 lines", ", ".join(over[:3]))
    else:
        ok("every ShellWriter impl block is <=600 lines")


def scan_stage3():
    print("== stage 3: DeclWriter ==")
    if os.path.isfile(unit_file("emit/EmitDecl.h.ct")):
        bad("emit/EmitDecl.h.ct is gone (unit renamed after its object)")
    else:
        ok("emit/EmitDecl.h.ct is gone (unit renamed after its object)")
    if not os.path.isfile(unit_file("emit/DeclWriter.type.ct")):
        bad("emit/DeclWriter.type.ct exists")
        return
    src = read(unit_file("emit/DeclWriter.type.ct"))
    code = blank(src)
    if EMPTY_SHELL.search(code):
        bad("DeclWriter is a real object, not an `int unused` shell")
    else:
        ok("DeclWriter is a real object, not an `int unused` shell")
    names = free_functions(code)
    allowed = [n for n in names if near_tag(src, n, "ffi") or near_tag(src, n, "pure")]
    if len(allowed) == len(names):
        ok("DeclWriter free-function residue is tagged (%d)" % len(names))
    else:
        bad("DeclWriter free-function residue is tagged",
            ", ".join([n for n in names if n not in allowed][:6]))
    over = ["%s %d" % (n, ln) for ln, n in impl_spans(code) if ln > 600]
    if over:
        bad("every DeclWriter impl block is <=600 lines", ", ".join(over[:3]))
    else:
        ok("every DeclWriter impl block is <=600 lines")

    # REF-3 O3 M3: the writer owns its process-lifetime state. The three
    # file-scope globals the unit used to keep must be fields of the object.
    m = re.search(r"pub\s+struct\s+DeclWriter\s*\{(.*?)\n\}", code, re.S)
    if not m:
        bad("DeclWriter is declared as a struct")
    else:
        body = m.group(1)
        missing = [f for f in ("ctx", "life_proto_seen", "nlife_proto",
                               "adt_layout_state", "adt_layout_cap",
                               "inst_layout_state", "inst_layout_cap")
                   if not re.search(r"\b%s\b" % f, body)]
        if missing:
            bad("DeclWriter carries ctx + its dedupe/layout state",
                "missing " + ", ".join(missing))
        else:
            ok("DeclWriter carries ctx + its dedupe/layout state")
    stale = [g for g in ("g_life_proto_seen", "g_nlife_proto",
                         "g_adt_layout_state", "g_inst_layout_state")
             if re.search(r"\b%s\b" % g, code)]
    if stale:
        bad("the DeclWriter state globals are gone",
            ", ".join(stale))
    else:
        ok("the DeclWriter state globals are gone")


def scan_stage4():
    print("== stage 4: EntryWriter ==")
    if os.path.isfile(unit_file("emit/EmitEntry.h.ct")):
        bad("emit/EmitEntry.h.ct is gone (unit renamed after its object)")
    else:
        ok("emit/EmitEntry.h.ct is gone (unit renamed after its object)")
    if not os.path.isfile(unit_file("emit/EntryWriter.h.ct")):
        bad("emit/EntryWriter.h.ct exists")
        return
    src = read(unit_file("emit/EntryWriter.h.ct"))
    code = blank(src)
    if EMPTY_SHELL.search(code):
        bad("EntryWriter is a real object, not an `int unused` shell")
    else:
        ok("EntryWriter is a real object, not an `int unused` shell")
    if "ct_EmitCtx" in code:
        bad("the entry planning context is a field of EntryWriter, not `ct_EmitCtx`")
    else:
        ok("the entry planning context is a field of EntryWriter, not `ct_EmitCtx`")
    names = free_functions(code)
    allowed = [n for n in names if near_tag(src, n, "ffi") or near_tag(src, n, "pure")]
    if len(allowed) == len(names):
        ok("EntryWriter free-function residue is tagged (%d)" % len(names))
    else:
        bad("EntryWriter free-function residue is tagged",
            ", ".join([n for n in names if n not in allowed][:6]))
    over = ["%s %d" % (n, ln) for ln, n in impl_spans(code) if ln > 600]
    if over:
        bad("every EntryWriter impl block is <=600 lines", ", ".join(over[:3]))
    else:
        ok("every EntryWriter impl block is <=600 lines")

    # REF-3 O3 M4: the planning context is a field set on the object, not the
    # file-scope `ct_EmitCtx g_ee` it used to be.
    m = re.search(r"pub\s+struct\s+EntryWriter\s*\{(.*?)\n\}", code, re.S)
    if not m:
        bad("EntryWriter is declared as a struct")
    else:
        body = m.group(1)
        missing = [f for f in ("program", "sym", "arena", "lay_units",
                               "lay_lives", "nlay", "emit_layout", "lib_root",
                               "abi_n", "abi_exports")
                   if not re.search(r"\b%s\b" % f, body)]
        if missing:
            bad("EntryWriter carries the bound planning context",
                "missing " + ", ".join(missing))
        else:
            ok("EntryWriter carries the bound planning context")
    if re.search(r"\bg_ee\b", code):
        bad("the entry planning context global `g_ee` is gone")
    else:
        ok("the entry planning context global `g_ee` is gone")


def structure(stage):
    scan_stage1()
    if stage >= 2:
        scan_stage2()
    if stage >= 3:
        scan_stage3()
    if stage >= 4:
        scan_stage4()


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
    work = tempfile.mkdtemp(prefix="ref3o3.")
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
        print("check_emit_objects: FAIL (%d of %d)" % (len(FAILS), PASSES + len(FAILS)))
        return 1
    print("check_emit_objects: OK (%d checks)" % PASSES)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
