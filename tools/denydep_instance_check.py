#!/usr/bin/env python3
"""denydep_instance_check.py - SH-209 DG-09 (a)-slice: deny_deprecated is Diag state.

`diag/Diag.h.ct` kept the LANG-63 run policy in a file-scope mutable global:

    static int g_deny_deprecated;   /* LANG-63: `ct build` / `ct compile --deny-deprecated` */

`ct build --deny-deprecated` / `ct compile --deny-deprecated` turn it on through
`DiagCfg::deny_deprecated(int)`; `emit_json` and `emit` read it four times to
reclassify a deprecation record (kind 9 -> 17) as an error. It is the one (a)
value-shape definition left in the unit -- the same family as the `strict` /
`leaks_error` / `codes` run policies already on `struct Diag`.

The slice (A' shape, D-116): it becomes a `struct Diag` field, so the reader is
the session that already produced the record and the writer is the default
session `g_diag`. Nothing new is introduced: no type, no struct, no `get()`
accessor, no `char *`, no `goto`, no `static` inside an `impl`, no new
file-scope global, no new method. The four reads become `self->deny_deprecated`
and the one write becomes `g_diag.deny_deprecated = on ? 1 : 0;`.

The check is deliberately narrow (one file, five facts):
  1. the unit holds no file-scope data global except `g_diag` itself (the
     default session the state now lives in);
  2. the retired name survives only in comments (raw text); no code line and
     no prefixed spelling (`diag_g_deny_deprecated`, ...) keeps it reachable;
  3. `struct Diag` declares `int deny_deprecated;`;
  4. `Diag::emit` and `Diag::emit_json` decide the kind-17 reclassification
     from `self->deny_deprecated` (the reader is the session);
  5. `DiagCfg::deny_deprecated` writes `g_diag.deny_deprecated` and stays
     `pub static` (its only callers are the static path
     `diag::DiagCfg::deny_deprecated(1)` in `cli/Driver.h.ct`).

Usage:
    python3 tools/denydep_instance_check.py --check [--root R]
    python3 tools/denydep_instance_check.py --selftest

Exit: 0 pass, 1 violation, 2 usage.
"""

import argparse
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join("selfhost", "ct-ast", "diag", "Diag.h.ct")

RETIRED = "g_deny_deprecated"
FIELD = "deny_deprecated"
# The default session: the store every `ct_Diag*` wrapper and the driver use.
STORAGE = "g_diag"


def strip_comments(text):
    """Blank out comments, keeping line numbers (a `/* */` keeps its newlines)."""
    text = re.sub(r"/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)),
                  text, flags=re.S)
    return re.sub(r"//[^\n]*", "", text)


def data_globals(text):
    """File-scope `static` data declarations (column 0, ends in `;`)."""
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
    """Declarator lines of `struct <name> { ... }` (the definition, not the refs)."""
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


def impl_heads(text):
    """[(start, head)] for every `impl <head> {` at column 0."""
    return [(m.start(), m.group(1).strip())
            for m in re.finditer(r"(?m)^(?:impl|methods)\s+([^{\n]+?)\s*\{", text)]


def owning_impl(text, pos):
    """The impl head a position falls under (the last `impl` before it)."""
    owner = None
    for start, head in impl_heads(text):
        if start > pos:
            break
        owner = head
    return owner


# A method *definition*: `[pub] [static] <type> <name>(<params>)` on its own
# indented line, with nothing but the parameter list before the `)`. A call
# site (`x = name(a);`) never matches -- it has an `=` and a trailing `;`.


def method_def(body, name):
    """(match over the signature line, body text) for `name`'s definition."""
    m = re.search(r"(?m)^([ \t]*(?:pub[ \t]+)?(?:static[ \t]+)?[\w \t\*]*\b%s\s*"
                  r"\([^()]*\))[ \t]*\n?[ \t]*\{"
                  % re.escape(name), body)
    if not m:
        return None, None
    open_at = m.end() - 1
    depth = 0
    for i in range(open_at, len(body)):
        if body[i] == "{":
            depth += 1
        elif body[i] == "}":
            depth -= 1
            if depth == 0:
                return m, body[open_at:i + 1]
    return m, None


def method_body(body, name):
    """Body of `name`'s definition, or None."""
    return method_def(body, name)[1]


def check(root):
    path = os.path.join(root, TARGET) if root else os.path.join(ROOT, TARGET)
    if not os.path.isfile(path):
        return ["%s is missing" % TARGET]
    with open(path, encoding="utf-8") as fh:
        raw = fh.read()
    code = strip_comments(raw)
    errors = []

    # 1. No file-scope data global besides the default session.
    for name, stmt in data_globals(code):
        if name == STORAGE:
            continue
        errors.append("%s: `%s` is a file-scope data global (`%s`); DG-09 "
                      "(a) keeps no mutable value outside the session"
                      % (TARGET, name, stmt))

    # 2. The retired name survives only in comments, never in code.
    for i, line in enumerate(code.split("\n"), 1):
        if RETIRED in line:
            errors.append("%s:%d: the retired global `%s` is still used in code"
                          % (TARGET, i, RETIRED))
    for n in sorted(set(re.findall(r"\b(\w*%s)\b" % RETIRED, code))):
        if n != RETIRED:
            errors.append("%s: `%s` keeps the retired global reachable"
                          % (TARGET, n))

    # 3. The session declares the policy field.
    fields = struct_fields(code, "Diag")
    if fields is None:
        errors.append("%s: `struct Diag` has no body" % TARGET)
        return errors
    if not [f for f in fields if re.match(r"int\s+%s\s*;" % FIELD, f)]:
        errors.append("%s: `struct Diag` has no `int %s;` field (%s)"
                      % (TARGET, FIELD, "; ".join(fields)))

    # 4. Both readers decide the kind-17 reclassification from the session.
    if not [h for _, h in impl_heads(code) if h == "Diag"]:
        errors.append("%s: `impl Diag` is gone" % TARGET)
    for meth in ("emit_json", "emit"):
        m, body = method_def(code, meth)
        if body is None:
            errors.append("%s: `Diag::%s` is gone" % (TARGET, meth))
            continue
        if owning_impl(code, m.start()) != "Diag":
            errors.append("%s: `%s` is no longer a `Diag` method"
                          % (TARGET, meth))
        if not re.search(r"self->%s\s*&&\s*w->msg" % FIELD, body):
            errors.append("%s: `%s` does not gate the kind-17 reclassification "
                          "on `self->%s`" % (TARGET, meth, FIELD))

    # 5. The writer parks the policy on the default session, not on the file.
    if not [h for _, h in impl_heads(code) if h == "DiagCfg"]:
        errors.append("%s: `impl DiagCfg` is gone" % TARGET)
    setter_def, setter = method_def(code, "deny_deprecated")
    if setter is None:
        errors.append("%s: `DiagCfg::deny_deprecated` is gone" % TARGET)
    else:
        if not re.search(r"(?:g_diag\.|dgs->)%s\s*=\s*on\s*\?\s*1\s*:\s*0\s*;" % FIELD,
                         setter):
            errors.append("%s: `deny_deprecated` does not write "
                          "`g_diag.%s = on ? 1 : 0;`" % (TARGET, FIELD))
        if owning_impl(code, setter_def.start()) != "DiagCfg":
            errors.append("%s: `deny_deprecated` is no longer a `DiagCfg` method"
                          % TARGET)
        elif not re.fullmatch(r"pub\s+static\s+[\w ]*void",
                             setter_def.group(1).strip()[:-len("deny_deprecated(int on)")].strip()):
            errors.append("%s: `deny_deprecated` lost its `pub static` (its only "
                          "callers are the static path "
                          "`diag::DiagCfg::deny_deprecated(1)`)" % TARGET)
    return errors


# ---------------------------------------------------------------------------
# self-test: the positive file and the regressions this slice removes
# ---------------------------------------------------------------------------

POSITIVE = """\
namespace diag;

/* LANG-63: `ct build` / `ct compile --deny-deprecated` sets this run policy.
   It lives on the session, next to `strict` / `leaks_error`. */

struct Diag {
    Vec<Warn> warns;
    int  nwarns;
    int  strict;
    int  leaks_error;
    int  deny_deprecated;
}

static struct Diag g_diag;

impl Diag {
    void emit_json(FILE *jf)
    {
        int wk = w->kind;
        if (self->deny_deprecated && w->msg
            && strstr(w->msg, "deprecated"))
            wk = 17;
    }

    int emit(int json, int to_stderr)
    {
        if (self->deny_deprecated) {
            dep_errs++;
        }
        if (self->deny_deprecated && w->msg
            && strstr(w->msg, "deprecated"))
            wk = 17;
        return 0;
    }
}

pub struct DiagCfg {
}

impl DiagCfg {
    pub static void deny_deprecated(int on)
    {
        g_diag.deny_deprecated = on ? 1 : 0;
    }
}
"""


def run(root):
    """(rc, stdout, stderr) for one --check against `root`."""
    import subprocess
    p = subprocess.run([sys.executable, os.path.abspath(__file__), "--check",
                        "--root", root],
                       capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def selftest():
    work = tempfile.mkdtemp(prefix="denydep.")
    bad = 0

    def write(body):
        d = os.path.join(work, "selfhost", "ct-ast", "diag")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "Diag.h.ct"), "w", encoding="utf-8") as fh:
            fh.write(body)

    def expect(label, body, want, needle):
        nonlocal bad
        write(body)
        rc, out, err = run(work)
        text = out + err
        if rc != want or needle not in text:
            print("denydep_instance_check selftest: FAIL: %s (rc=%d, want %d "
                  "with %r)\n%s" % (label, rc, want, needle, text[:400]),
                  file=sys.stderr)
            bad += 1

    expect("positive file", POSITIVE, 0, "denydep_instance: OK")
    expect("the global is back",
           POSITIVE.replace("int  deny_deprecated;\n}", "}")
                  .replace("static struct Diag g_diag;",
                           "static struct Diag g_diag;\nstatic int g_deny_deprecated;"),
           1, "is a file-scope data global")
    expect("a prefixed spelling keeps it reachable",
           POSITIVE.replace("g_diag.deny_deprecated = on",
                            "g_diag.diag_g_deny_deprecated = on")
                  .replace("int  deny_deprecated;", "int  diag_g_deny_deprecated;")
                  .replace("self->deny_deprecated", "self->diag_g_deny_deprecated")
                  .replace("g_diag.deny_deprecated", "g_diag.diag_g_deny_deprecated"),
           1, "keeps the retired global reachable")
    expect("the field is missing",
           POSITIVE.replace("    int  deny_deprecated;\n", "")
                  .replace("self->deny_deprecated", "g_diag.deny_deprecated"),
           1, "has no `int deny_deprecated;` field")
    expect("emit_json reads the session no more",
           POSITIVE.replace("if (self->deny_deprecated && w->msg\n            "
                            "&& strstr(w->msg, \"deprecated\"))",
                            "if (w->msg && strstr(w->msg, \"deprecated\"))"),
           1, "`emit_json` does not gate")
    expect("emit reads the session no more",
           POSITIVE.replace("if (self->deny_deprecated && w->msg\n            "
                            "&& strstr(w->msg, \"deprecated\"))\n            wk = 17;\n        return 0;",
                            "return 0;"),
           1, "`emit` does not gate")
    expect("the setter writes a file global again",
           POSITIVE.replace("g_diag.deny_deprecated = on", "g_deny_deprecated = on"),
           1, "does not write `g_diag.deny_deprecated")
    expect("the setter lost its static",
           POSITIVE.replace("pub static void deny_deprecated(int on)",
                            "pub void deny_deprecated(int on)"),
           1, "lost its `pub static`")
    if bad:
        import shutil
        shutil.rmtree(work, ignore_errors=True)
        return 1
    print("denydep_instance_check selftest: ok (8 cases: positive + 7 "
          "regressions)")
    import shutil
    shutil.rmtree(work, ignore_errors=True)
    return 0


def main(argv):
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--root", default=None)
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()
    if not a.check:
        ap.print_usage()
        return 2
    errors = check(a.root)
    if errors:
        print("denydep_instance: FAIL (%d violation(s) in %s)"
              % (len(errors), TARGET))
        for e in errors:
            print("  " + e)
        return 1
    print("denydep_instance: OK (deny_deprecated is a struct Diag field; "
          "no file-scope value in the unit)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
