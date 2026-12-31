#!/usr/bin/env python3
"""emitbind_instance_check.py - SH-209 DG-09 fifth slice: the slice-use flag is emitter state.

`emit/Emitter.h.ct` kept the parser's slice-use flag in a file-scope mutable
global:

    static int *g_slice_used;   /* PH-64 / P-7.2 */

`EmitBind::bind_flags` copied the pointer it was handed straight into that
global, `EmitCfg::shell_ctx_init` copied it out again into
`WriterContext.slice_used`, and `EmitOps for Emitter` read it once more to
decide whether the `_ct_slice_*` runtime helpers get printed. The value never
belonged to the file: it is one of the option-pointer scalars
`bind_flags`/`bind_tables` already park on the emitter, and it is the only
remaining file-scope mutable in the unit (source-audit H3 has `g_emit` here,
which is the emitter's own storage, plus this one).

The slice (A' shape, D-116): `slice_used` becomes a field of the existing
`struct EmitModes` group -- the group `bind_flags` already writes
(`freestanding` is its sibling and the `alloc_map` half lives in `EmitAlloc`).
Nothing new is introduced: no type, no struct, no `get()` accessor, no
file-scope global, no `static` inside an `impl`. All three ends change:

  * the bind            `g_emit.modes.slice_used = slice_used;`
                        (`bind_flags` stays `pub static`: `main.ct` calls it as
                        `emit::EmitBind::bind_flags(...)`, a static path, exactly
                        like its six sibling binds. D-116's defect is a `static`
                        method called through an *instance handle*; nothing here
                        calls through one, and the sibling `freestanding` /
                        `alloc_map` binds already write `g_emit.<group>.<field>`);
  * the injection       `ctx->slice_used = e->modes.slice_used;`
                        (`WriterContext` keeps its field: it is the seam the
                        child writers read, `ShellWriter` never sees the host);
  * the decision        `if (self->modes.slice_used && *self->modes.slice_used)`

The check is deliberately narrow (two files, five facts):
  1. `emit/Emitter.h.ct` has no file-scope `g_*` data left besides `g_emit`
     itself (the emitter's own storage, which is not DG-09 residue: the state
     the checks below move lives inside it);
  2. the retired name survives only in comments (raw text), and no prefixed
     spelling keeps it reachable in code (stripped text);
  3. `struct EmitModes` (in `emit/EmitterCore.type.ct`) declares
     `int *slice_used;`;
  4. `bind_flags` writes `g_emit.modes.slice_used` and stays `pub static`;
  5. `shell_ctx_init` injects `e->modes.slice_used` into the writer context and
     the `_ct_slice_*` helper decision reads `self->modes.slice_used`.

Usage:
    python3 tools/emitbind_instance_check.py --check [--root R]
    python3 tools/emitbind_instance_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "emit", "Emitter.h.ct")
RECORDS = os.path.join("selfhost", "ct-ast", "emit", "EmitterCore.type.ct")

RETIRED = "g_slice_used"
# The emitter's own storage. source-audit H3 counts it (it is mutable file-scope
# memory), but it is the singleton the binds fill, not hidden state; moving it
# is a different card. Every other `g_*` in the unit is hidden state.
STORAGE = "g_emit"


def strip_comments(text):
    """Blank out comments, keeping line numbers (a `/* */` keeps its newlines)."""
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def data_globals(text):
    """File-scope `g_*` data declarations (column 0, `static`, ends in `;`).

    A function prototype/definition carries a `(` before its `;` or `{`, so it
    is not data; the seed's own shape check (source-audit H3) reads the same
    way.
    """
    found = []
    for line in text.split("\n"):
        if not re.match(r"static\b", line):
            continue
        stmt = line.strip()
        if not stmt.endswith(";"):
            continue
        if "(" in stmt.split("=")[0]:
            continue
        m = re.search(r"\b(g_[A-Za-z0-9_]*)\b", stmt)
        found.append((m.group(1) if m else "?", stmt))
    return found


def struct_fields(text, name):
    """Declarator lines of `pub struct <name> { ... }` (the last definition)."""
    m = None
    for m in re.finditer(r"(?m)^(?:pub\s+)?struct\s+%s\s*\{" % re.escape(name),
                         text):
        pass
    if m is None:
        return None
    close = text.find("\n}", m.end())
    if close < 0:
        return None
    return [ln.strip() for ln in text[m.end():close].split("\n") if ln.strip()]


def impl_body(text, head):
    """Body text of `impl <head> {` (the first at column 0), or None."""
    m = re.search(r"(?m)^(?:impl|methods)\s+%s\s*\{" % re.escape(head), text)
    if not m:
        return None
    depth = 0
    for i in range(m.end() - 1, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[m.end():i]
    return None


def method_body(body, name):
    """Body of `... <name>(` up to its matching brace, or None."""
    m = re.search(r"(?m)^[ \t]*[\w \t\*]*\b%s\s*\(" % re.escape(name), body)
    if not m:
        return None
    open_at = body.find("{", m.end())
    if open_at < 0:
        return None
    depth = 0
    for i in range(open_at, len(body)):
        if body[i] == "{":
            depth += 1
        elif body[i] == "}":
            depth -= 1
            if depth == 0:
                return body[open_at:i + 1]
    return None


def check(root):
    path = os.path.join(root, TARGET) if root else os.path.join(ROOT, TARGET)
    recs = os.path.join(root, RECORDS) if root else os.path.join(ROOT, RECORDS)
    for p, rel in ((path, TARGET), (recs, RECORDS)):
        if not os.path.isfile(p):
            return ["%s is missing" % rel]
    with open(path, encoding="utf-8") as fh:
        raw = fh.read()
    with open(recs, encoding="utf-8") as fh:
        rec_raw = fh.read()
    code = strip_comments(raw)
    rec_code = strip_comments(rec_raw)
    errors = []

    # 1. No file-scope `g_*` data global in the unit.
    for name, stmt in data_globals(code):
        if name == STORAGE:
            continue
        errors.append("%s: `%s` is a file-scope data global (`%s`); the "
                      "slice-use flag belongs to struct EmitModes"
                      % (TARGET, name, stmt))

    # 2. The retired name survives only in comments (raw), never in code.
    for i, line in enumerate(code.split("\n"), 1):
        if RETIRED in line:
            errors.append("%s:%d: the retired global `%s` is still used in code"
                          % (TARGET, i, RETIRED))
    for n in sorted(set(re.findall(r"\b(\w*%s)\b" % RETIRED, code))):
        if n != RETIRED:
            errors.append("%s: `%s` keeps the retired global reachable"
                          % (TARGET, n))

    # 3. The modes record declares the flagged pointer.
    fields = struct_fields(rec_code, "EmitModes")
    if fields is None:
        errors.append("%s: `struct EmitModes` has no body" % RECORDS)
        return errors
    if not [f for f in fields if re.match(r"int\s*\*\s*slice_used\s*;", f)]:
        errors.append("%s: `struct EmitModes` has no `int *slice_used;` field (%s)"
                      % (RECORDS, "; ".join(fields)))

    # 4. bind_flags parks the pointer on the emitter, not on the file.
    binds = method_body(code, "bind_flags")
    if binds is None:
        errors.append("%s: `EmitBind::bind_flags` is gone" % TARGET)
    else:
        if not re.search(r"(?:g_emit\.modes|eg->modes)\.slice_used\s*=\s*slice_used\s*;",
                         binds):
            errors.append("%s: `bind_flags` does not write "
                          "`g_emit.modes.slice_used = slice_used;`" % TARGET)
        head = code[code.find("bind_flags(") - 40:code.find("bind_flags(")]
        if re.search(r"\bpub\s+(?!static)", head):
            errors.append("%s: `bind_flags` lost its `static` (its only caller "
                          "is the static path `EmitBind::bind_flags`)" % TARGET)

    # 5. The injection seam and the helper decision read the instance field.
    ctx = method_body(code, "shell_ctx_init")
    if ctx is None:
        errors.append("%s: `shell_ctx_init` is gone" % TARGET)
    elif not re.search(r"ctx->slice_used\s*=\s*e->modes\.slice_used\s*;", ctx):
        errors.append("%s: `shell_ctx_init` does not inject "
                      "`e->modes.slice_used`" % TARGET)
    if not re.search(r"if\s*\(\s*self->modes\.slice_used\s*&&\s*"
                     r"\*\s*self->modes\.slice_used\s*\)", code):
        errors.append("%s: the `_ct_slice_*` helper decision does not read "
                      "`self->modes.slice_used`" % TARGET)
    return errors


# ---------------------------------------------------------------------------
# self-test: the positive file and the regressions the slice removes
# ---------------------------------------------------------------------------

POSITIVE_CORE = """\
namespace emit;

pub struct EmitModes {
    int io_mask;
    int no_write;
    int *build_mode;
    int *line_mode;
    int *line_force;
    int *emit_layout;
    int *runtime_checks;
    int *freestanding;
    int *slice_used;    /* PH-64 / P-7.2: the parser's slice-use flag */
}
"""

POSITIVE_EMITTER = """\
namespace emit;

pub struct EmitBind {
}

/* the facade owns the binding and injects it into the writer context. */

static struct Emitter g_emit;

impl EmitCfg {
    pub static void shell_ctx_init(struct WriterContext *ctx, borrow struct Emitter *e,
                           int unit, int header)
    {
    ctx->host = e;
    ctx->plan = lir::LModule::plan();
    ctx->slice_used = e->modes.slice_used;
}
}

impl EmitOps for Emitter {
    pub int header(void)
    {
    struct ShellWriter sw;

    sw.init(&sw, 0);
    if (self->modes.slice_used && *self->modes.slice_used) sw.emit_slice_helpers();
    return 0;
}
}

impl EmitBind {
    pub static void bind_flags(int *freestanding, char *alloc_map, int *slice_used)
    {
    g_emit.modes.freestanding = freestanding;
    g_emit.alloc.alloc_map = alloc_map;
    g_emit.modes.slice_used = slice_used;
}
}
"""


def selftest():
    cases = [
        ("flag on EmitModes", POSITIVE_EMITTER, POSITIVE_CORE, True),
        ("global restored", POSITIVE_EMITTER.replace(
            "static struct Emitter g_emit;",
            "static struct Emitter g_emit;\nstatic int *g_slice_used;"), POSITIVE_CORE, False),
        ("global still written", POSITIVE_EMITTER.replace(
            "g_emit.modes.slice_used = slice_used;",
            "g_slice_used = slice_used;\n    static int *g_slice_used;"), POSITIVE_CORE, False),
        ("prefixed reach", POSITIVE_EMITTER.replace(
            "g_emit.modes.slice_used = slice_used;",
            "emit_g_slice_used = slice_used;"), POSITIVE_CORE, False),
        ("field removed", POSITIVE_EMITTER, POSITIVE_CORE.replace(
            "    int *slice_used;    /* PH-64 / P-7.2: the parser's slice-use flag */\n",
            ""), False),
        ("bind left on a local", POSITIVE_EMITTER.replace(
            "    g_emit.modes.slice_used = slice_used;\n", "    (void)slice_used;\n"),
            POSITIVE_CORE, False),
        ("injection lost", POSITIVE_EMITTER.replace(
            "ctx->slice_used = e->modes.slice_used;",
            "ctx->slice_used = 0;"), POSITIVE_CORE, False),
        ("decision lost", POSITIVE_EMITTER.replace(
            "if (self->modes.slice_used && *self->modes.slice_used)",
            "if (0)"), POSITIVE_CORE, False),
    ]
    fails = []
    for name, emitter, core, want_green in cases:
        with tempfile.TemporaryDirectory() as root:
            for rel, text in ((TARGET, emitter), (RECORDS, core)):
                p = os.path.join(root, rel)
                os.makedirs(os.path.dirname(p), exist_ok=True)
                with open(p, "w", encoding="utf-8") as fh:
                    fh.write(text)
            errors = check(root)
            if want_green and errors:
                fails.append("%s: expected green, got %s" % (name, errors[0]))
            elif not want_green and not errors:
                fails.append("%s: expected red, got green" % name)
    if fails:
        for f in fails:
            print("emitbind_instance: FAIL: %s" % f, file=sys.stderr)
        return 1
    print("emitbind_instance: selftest ok (flag on EmitModes; global, prefixed "
          "reach, missing field, lost bind, lost injection, lost decision)")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default="")
    args = ap.parse_args(argv)
    if args.selftest:
        return selftest()
    if not args.check:
        ap.print_usage(sys.stderr)
        return 2
    errors = check(args.root)
    if errors:
        for e in errors:
            print("emitbind_instance: FAIL: " + e, file=sys.stderr)
        return 1
    print("emitbind_instance: OK (the slice-use flag is `EmitModes.slice_used`; "
          "no `g_*` file-scope data besides `g_emit`; bind, injection and "
          "decision all reach `modes.slice_used`)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
