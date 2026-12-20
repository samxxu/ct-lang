#!/usr/bin/env python3
"""REF-3 O1: PkgInstall object-shape characterization and structure gate.

M0 of the O1 plan.  Two jobs:

  structure  -- the target object boundaries from
                docs/planning/ref3-o0-b-pkginstall-design.md: ct_GitFetcher
                (fetch steps <= 120 lines), ct_InstallPlanner, PkgInstall as
                the Installer (no `int unused` shell, no
                `pkgo_*(struct Pkg *self, ...)` free functions), and Pkg
                reduced to the text arena plus the two start-up identity
                strings.
  behaviour  -- six byte-level characterizations that must stay identical
                before and after every M step: local directory source, git
                source, seen/dedup on a dependency cycle, the depth bound, a
                failed get leaving ct.lock byte-identical, and the three
                report modes (default / -q / --json).

Structure checks are cumulative stages, so one step can be green while a
later step is still red:

  --stage 1   ct_GitFetcher exists and its fetch is split into six steps
  --stage 2   ct_InstallPlanner exists and pkg_index_lookup takes the path
  --stage 3   PkgInstall is the Installer; no pkgo_*(struct Pkg *self, ...)
  --stage 4   Pkg holds only owned/prog/version

The default is stage 4.  `--behaviour-only` runs just the six cases.

Exit: 0 green, 1 a check failed, 2 usage / build failure.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UNIT = os.path.join(ROOT, "selfhost", "ct-ast", "pkg", "PkgInstall.type.ct")
TEXT = os.path.join(ROOT, "selfhost", "ct-ast", "pkg", "PkgText.h.ct")
META = os.path.join(ROOT, "selfhost", "ct-ast", "pkg", "PkgMeta.type.ct")
PKG = os.path.join(ROOT, "selfhost", "ct-ast", "pkg", "Pkg.h.ct")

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
    """(kind, owner, trait, name, start_line, body_start, body_end, end_line)."""
    code = blank(src)
    funcs = []
    for m in re.finditer(r"^[ \t]*impl[ \t]+(\w+)[ \t]+for[ \t]+(\w+)[ \t]*\{", code, re.M):
        trait, owner = m.group(1), m.group(2)
        body_start = m.end() - 1
        body_end = matching_brace(code, body_start)
        if body_end < 0:
            continue
        inner_start = body_start + 1
        inner = code[inner_start:body_end]
        # Methods are the first-brace-deep function headers inside the impl.
        for fm in re.finditer(r"^[ \t]*(?:static[ \t]+)?(?:int|void|char[ \t]*\*|struct[ \t]+\w+[ \t]*\*)[ \t]+(\w+)[ \t]*\([^;{]*\)\s*\{", inner, re.M):
            # depth inside the impl body at this match
            pre = inner[: fm.start()]
            if pre.count("{") - pre.count("}") != 0:
                continue
            ob = inner_start + fm.start() + fm.group(0).rfind("{")
            cb = matching_brace(code, ob)
            start_line = code.count("\n", 0, ob) + 1
            end_line = code.count("\n", 0, cb) + 1
            funcs.append(("method", owner, trait, fm.group(1), start_line, ob, cb, end_line, inner_start + fm.start(), ob))
    for m in re.finditer(r"^[ \t]*(?:pub[ \t]+)?(?:static[ \t]+)?(?:int|void|char[ \t]*\*|struct[ \t]+\w+[ \t]*\*)[ \t]+(\w+)[ \t]*\([^;{]*\)\s*\{", code, re.M):
        pre = code[: m.start()]
        if pre.count("{") - pre.count("}") != 0:
            continue
        ob = m.end() - 1
        cb = matching_brace(code, ob)
        start_line = code.count("\n", 0, ob) + 1
        end_line = code.count("\n", 0, cb) + 1
        funcs.append(("free", None, None, m.group(1), start_line, ob, cb, end_line, m.start(), ob))
    return funcs, code


def struct_body(src, name):
    code = blank(src)
    m = re.search(r"^[ \t]*(?:pub[ \t]+)?struct[ \t]+" + re.escape(name) + r"[ \t]*\{", code, re.M)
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
        m = re.match(r"^(?:(?:pub|const|struct)[ \t]+)*[\w:]+(?:\s*<.*>)?\s*\*?\s*(\w+)\s*;$", line)
        if m:
            out.append(m.group(1))
    return out


def structure(stage):
    print("== structure (stage %d) ==" % stage)
    src = read(UNIT)
    funcs, code = spans(src)

    free = [f for f in funcs if f[0] == "free"]
    methods = [f for f in funcs if f[0] == "method"]
    fetchers = [f for f in methods if f[1] == "ct_GitFetcher"]
    planners = [f for f in methods if f[1] == "ct_InstallPlanner"]
    installers = [f for f in methods if f[1] == "PkgInstall"]

    # The baseline facts the O1 plan starts from; printed for the red evidence.
    fetch = [f for f in free if f[3] == "pkgo_fetch_git"]
    if fetch:
        n = fetch[0][7] - fetch[0][4] + 1
        print("  info  baseline: %d free function(s); pkgo_fetch_git = %d lines"
              % (len(free), n))
    print("  info  Pkg fields: %s" % (", ".join(fields(read(TEXT), "Pkg") or [])))

    if stage >= 1:
        if not re.search(r"^[ \t]*(?:pub[ \t]+)?struct[ \t]+ct_GitFetcher[ \t]*\{", src, re.M):
            bad("M2 ct_GitFetcher record exists")
        else:
            ok("M2 ct_GitFetcher record exists")
        names = {f[3]: f for f in fetchers}
        want = ["fetch", "ensure_cache", "sync", "pick_tag", "checkout", "resolve_commit"]
        missing = [w for w in want if w not in names]
        if missing:
            bad("M2 ct_GitFetcher has the six fetch steps", "missing " + ", ".join(missing))
        else:
            ok("M2 ct_GitFetcher has the six fetch steps")
        if "fetch" in names:
            body = src[names["fetch"][5]:names["fetch"][6]]
            n = names["fetch"][7] - names["fetch"][4] + 1
            if n <= 120:
                ok("M2 fetch body is <= 120 lines (%d)" % n)
            else:
                bad("M2 fetch body is <= 120 lines", "%d lines" % n)
            if "pkg_store_commit" in body or "lock_append" in body:
                bad("M2 fetch does not write the store or the lock")
            else:
                ok("M2 fetch does not write the store or the lock")
        too_long = [f[3] for f in fetchers if f[7] - f[4] + 1 > 120]
        if too_long:
            bad("M2 every fetch step is <= 120 lines", ", ".join(too_long))
        else:
            ok("M2 every fetch step is <= 120 lines")

    if stage >= 2:
        if not re.search(r"^[ \t]*(?:pub[ \t]+)?struct[ \t]+ct_InstallPlanner[ \t]*\{", src, re.M):
            bad("M3 ct_InstallPlanner record exists")
        else:
            ok("M3 ct_InstallPlanner record exists")
        names = {f[3] for f in planners}
        want = ["classify", "split", "resolve", "seen_add", "depth_ok", "range_ok"]
        missing = [w for w in want if w not in names]
        if missing:
            bad("M3 ct_InstallPlanner methods", "missing " + ", ".join(missing))
        else:
            ok("M3 ct_InstallPlanner methods")
        msrc = read(META)
        if re.search(r"pub int pkg_index_lookup\(\s*const char \*index", msrc):
            ok("M3 pkg_index_lookup takes the index path explicitly")
        else:
            bad("M3 pkg_index_lookup takes the index path explicitly")

    if stage >= 3:
        pbody, _ = struct_body(src, "PkgInstall") or (None, None)
        if pbody is not None and not re.search(r"\bint[ \t]+unused[ \t]*;", pbody):
            ok("M4 PkgInstall has no `int unused` shell")
        else:
            bad("M4 PkgInstall has no `int unused` shell")
        if re.search(r"^[ \t]*impl[ \t]+PkgInstallOps[ \t]+for[ \t]+PkgInstall[ \t]*\{", src, re.M):
            ok("M4 PkgInstall methods are an impl")
        else:
            bad("M4 PkgInstall methods are an impl")
        if free:
            bad("M4 no free functions in PkgInstall.type.ct (10 -> 0)", ", ".join(f[3] for f in free))
        else:
            ok("M4 no free functions in PkgInstall.type.ct (10 -> 0)")
        names = {f[3] for f in installers}
        for needed in ("get", "install", "migrate", "get_spec", "get_git", "get_one",
                       "remember_dep", "get_main", "install_main"):
            if needed not in names:
                bad("M4 Installer method `%s` exists" % needed)
                break
        else:
            ok("M4 ten former free functions are methods")
        host = read(PKG)
        if re.search(r"struct[ \t]+PkgInstall[ \t]+inst", host) or "struct PkgInstall " in host:
            ok("M4 ct_pkg_* constructs the Installer")
        else:
            bad("M4 ct_pkg_* constructs the Installer")

    if stage >= 4:
        fl = fields(read(TEXT), "Pkg") or []
        leftovers = [f for f in fl if f not in ("owned", "prog", "version")]
        if not leftovers:
            ok("M5 Pkg holds only owned/prog/version")
        else:
            bad("M5 Pkg holds only owned/prog/version", ", ".join(leftovers))
        pbody, _ = struct_body(src, "PkgInstall") or (None, None)
        if pbody is not None and "struct ct_LockBuffer" in pbody and "struct ct_RecBuffer" in pbody:
            ok("M5 Installer owns lock/report records")
        else:
            bad("M5 Installer owns lock/report records")


# ---------------------------------------------------------------------------
# behaviour characterizations
# ---------------------------------------------------------------------------

def run(cmd, cwd, env, stdin=None):
    return subprocess.run(cmd, cwd=cwd, env=env, stdin=stdin,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE)


def build_ct(work, env):
    out = os.path.join(work, "ct-ast")
    r = run(["sh", os.path.join(ROOT, "selfhost", "seed-ct.sh"), "build", out],
            ROOT, env)
    if r.returncode != 0:
        sys.stderr.write(r.stdout.decode("utf-8", "replace"))
        sys.stderr.write(r.stderr.decode("utf-8", "replace"))
        return None
    return out


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def behavior(work, env):
    print("== behaviour ==")
    ct = build_ct(work, env)
    if ct is None:
        bad("ct-ast builds from the frozen seed")
        return
    ok("ct-ast builds from the frozen seed")

    home = os.path.join(work, "home")
    cthome = os.path.join(work, "cthome")
    os.makedirs(home, exist_ok=True)
    os.makedirs(cthome, exist_ok=True)
    env = dict(env, HOME=home, CT_HOME=cthome, GIT_TERMINAL_PROMPT="0",
               GIT_CONFIG_NOSYSTEM="1", GIT_ALLOW_PROTOCOL="file",
               GIT_AUTHOR_NAME="ref3", GIT_AUTHOR_EMAIL="ref3@test.invalid",
               GIT_COMMITTER_NAME="ref3", GIT_COMMITTER_EMAIL="ref3@test.invalid")

    # -- S1: local directory source, recursive dependency, lock order ------
    s1 = os.path.join(work, "s1")
    write(os.path.join(s1, "proj", "ct.pkg"),
          "name = demo\nversion = 0.1.0\ndep = ../pkgs/util@^0.2.0\n")
    write(os.path.join(s1, "pkgs", "util", "ct.pkg"),
          "name = util\npublisher = ct\nversion = 0.2.0\nns-root = .\ndep = ../extra@^0.1.0\n")
    write(os.path.join(s1, "pkgs", "util", "util.h.ct"), "pub int twice(int x);\n")
    write(os.path.join(s1, "pkgs", "extra", "ct.pkg"),
          "name = extra\npublisher = ct\nversion = 0.1.0\nns-root = .\n")
    write(os.path.join(s1, "pkgs", "extra", "extra.c"), "int extra_value(void) { return 7; }\n")
    r = run([ct, "get", "../pkgs/util"], os.path.join(s1, "proj"), env)
    lock = open(os.path.join(s1, "proj", "ct.lock"), "rb").read() if os.path.exists(os.path.join(s1, "proj", "ct.lock")) else b""
    rows = lock.decode("utf-8", "replace").splitlines()
    good = (r.returncode == 0 and rows[:1] == ["# ct-lock 2"]
            and len(rows) == 3
            and rows[1].startswith("ct/extra 0.1.0 dir ")
            and rows[2].startswith("ct/util 0.2.0 dir ")
            and os.path.exists(os.path.join(cthome, "pkg", "ct", "util", "0.2.0", "ct.pkg"))
            and os.path.exists(os.path.join(cthome, "pkg", "ct", "extra", "0.1.0", "ct.pkg"))
            and b"requested  ../pkgs/util" in r.stdout
            and b"2 package(s): 2 installed, 0 reused" in r.stdout)
    if good:
        ok("S1 directory source: recursive rows, store, default report")
    else:
        bad("S1 directory source", "rc=%d out=%r err=%r lock=%r"
            % (r.returncode, r.stdout[-300:], r.stderr[-300:], rows))

    # -- S2: git source -----------------------------------------------------
    s2 = os.path.join(work, "s2")
    reg = os.path.join(s2, "reg")
    repo = os.path.join(reg, "gutil")
    write(os.path.join(repo, "ct.pkg"),
          "name = gutil\npublisher = ct\nversion = 0.1.0\nns-root = .\n")
    write(os.path.join(repo, "gutil.c"), "int gutil_value(void) { return 3; }\n")
    genv = dict(env, GIT_CONFIG_COUNT="1",
                GIT_CONFIG_KEY_0="url.file://%s/.insteadOf" % reg,
                GIT_CONFIG_VALUE_0="https://example.invalid/")
    r0 = subprocess.run("git init -q && git add -A && git commit -qm one && git tag v0.1.0",
                        cwd=repo, env=genv, shell=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    write(os.path.join(s2, "proj", "ct.pkg"), "name = demo\nversion = 0.1.0\n")
    r = run([ct, "get", "https://example.invalid/gutil@^0.1.0"], os.path.join(s2, "proj"), genv)
    lpath = os.path.join(s2, "proj", "ct.lock")
    lock = open(lpath, "r", encoding="utf-8").read() if os.path.exists(lpath) else ""
    good = (r0.returncode == 0 and r.returncode == 0
            and re.search(r"^ct/gutil 0\.1\.0 git https://example\.invalid/gutil [0-9a-f]{40} \. sha256v2:[0-9a-f]{64}$", lock, re.M)
            and os.path.exists(os.path.join(cthome, "pkg", "ct", "gutil", "0.1.0", "ct.pkg"))
            and b"resolved   ct/gutil 0.1.0" in r.stdout)
    if good:
        ok("S2 git source: tag/commit/digest lock row and store")
    else:
        bad("S2 git source", "rc=%d err=%r lock=%r" % (r.returncode, r.stderr[-300:], lock))

    # -- S3: seen/dedup on a dependency cycle A -> B -> A -------------------
    s3 = os.path.join(work, "s3")
    write(os.path.join(s3, "a", "ct.pkg"),
          "name = a\npublisher = ct\nversion = 0.1.0\nns-root = .\ndep = ../b@^0.1.0\n")
    write(os.path.join(s3, "a", "a.c"), "int a_value(void) { return 1; }\n")
    write(os.path.join(s3, "b", "ct.pkg"),
          "name = b\npublisher = ct\nversion = 0.1.0\nns-root = .\ndep = ../a@^0.1.0\n")
    write(os.path.join(s3, "b", "b.c"), "int b_value(void) { return 2; }\n")
    write(os.path.join(s3, "proj", "ct.pkg"), "name = demo\nversion = 0.1.0\n")
    r = run([ct, "get", "../a"], os.path.join(s3, "proj"), env)
    lpath = os.path.join(s3, "proj", "ct.lock")
    lock = open(lpath, "r", encoding="utf-8").read() if os.path.exists(lpath) else ""
    names = [ln.split()[0] for ln in lock.splitlines() if ln and not ln.startswith("#")]
    good = (r.returncode == 0 and names.count("ct/b") == 1 and names.count("ct/a") == 1
            and b"2 package(s)" in r.stdout)
    if good:
        ok("S3 seen: a dependency cycle stops after two rows")
    else:
        bad("S3 seen", "rc=%d names=%r err=%r" % (r.returncode, names, r.stderr[-300:]))

    # -- S4: depth bound before the store ----------------------------------
    s4 = os.path.join(work, "s4")
    for i in range(10):
        dep = "dep = ../p%d@^0.1.0\n" % (i + 1) if i < 9 else ""
        write(os.path.join(s4, "p%d" % i, "ct.pkg"),
              "name = p%d\npublisher = ct\nversion = 0.1.0\nns-root = .\n%s" % (i, dep))
        write(os.path.join(s4, "p%d" % i, "p%d.c" % i), "int p%d_value(void) { return 1; }\n" % i)
    write(os.path.join(s4, "proj", "ct.pkg"), "name = demo\nversion = 0.1.0\n")
    r = run([ct, "get", "../p0"], os.path.join(s4, "proj"), env)
    store_p9 = os.path.join(cthome, "pkg", "ct", "p9")
    good = (r.returncode != 0
            and b"dependency chain is too deep at " in r.stderr
            and b"p9'" in r.stderr
            and not os.path.exists(store_p9)
            and not os.path.exists(os.path.join(s4, "proj", "ct.lock")))
    if good:
        ok("S4 depth bound: hard error before fetch/store")
    else:
        bad("S4 depth bound", "rc=%d err=%r store=%r"
            % (r.returncode, r.stderr[-300:], os.path.exists(store_p9)))

    # -- S5: a refused get leaves ct.lock byte-identical -------------------
    s5 = os.path.join(work, "s5")
    shutil.copytree(os.path.join(s1, "proj"), os.path.join(s5, "proj"))
    shutil.copytree(os.path.join(s1, "pkgs"), os.path.join(s5, "pkgs"))
    lock_before = open(os.path.join(s5, "proj", "ct.lock"), "rb").read()
    write(os.path.join(s5, "pkgs", "bad", "ct.pkg"),
          "name = bad\npublisher = ct\nversion = 0.1.0\nns-root = .\nrequires = ct >= 99.0.0\n")
    write(os.path.join(s5, "pkgs", "bad", "bad.c"), "int bad_value(void) { return 0; }\n")
    r = run([ct, "get", "../pkgs/bad"], os.path.join(s5, "proj"), env)
    lock_after = open(os.path.join(s5, "proj", "ct.lock"), "rb").read()
    good = (r.returncode != 0 and b"requires 'ct >= 99.0.0'" in r.stderr
            and lock_after == lock_before
            and not os.path.exists(os.path.join(cthome, "pkg", "ct", "bad")))
    if good:
        ok("S5 failed get: ct.lock byte-identical, nothing stored")
    else:
        bad("S5 failed get", "rc=%d changed=%r err=%r"
            % (r.returncode, lock_after != lock_before, r.stderr[-300:]))

    # -- S6: the three report modes ---------------------------------------
    s6 = os.path.join(work, "s6")
    write(os.path.join(s6, "proj", "ct.pkg"), "name = demo\nversion = 0.1.0\n")
    r1 = run([ct, "get", "https://example.invalid/gutil@^0.1.0"], os.path.join(s6, "proj"), genv)
    r2 = run([ct, "get", "-q", "https://example.invalid/gutil@^0.1.0"], os.path.join(s6, "proj"), genv)
    r3 = run([ct, "get", "--json", "https://example.invalid/gutil@^0.1.0"], os.path.join(s6, "proj"), genv)
    good = (r1.returncode == 0 and b"resolved   ct/gutil 0.1.0" in r1.stdout
            and b"source   https://example.invalid/gutil@0.1.0" in r1.stdout
            and b"action   reused" in r1.stdout
            and r2.stdout.strip() == b"ct/gutil 0.1.0 https://example.invalid/gutil@0.1.0"
            and r3.returncode == 0 and b'"requested":"https://example.invalid/gutil@^0.1.0"' in r3.stdout
            and b'"version":"0.1.0"' in r3.stdout and b'"action":"reused"' in r3.stdout)
    if good:
        ok("S6 default / -q / --json report bytes")
    else:
        bad("S6 report modes", "default=%r quiet=%r json=%r"
            % (r1.stdout[-200:], r2.stdout[-200:], r3.stdout[-300:]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stage", type=int, default=4, choices=(1, 2, 3, 4))
    ap.add_argument("--behaviour-only", action="store_true")
    args = ap.parse_args()

    work = tempfile.mkdtemp(prefix="ct-ref3-o1.")
    env = dict(os.environ)
    try:
        if not args.behaviour_only:
            structure(args.stage)
        behavior(work, env)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    total = PASSES + len(FAILS)
    if FAILS:
        print("check_install_object: FAIL (%d of %d)" % (len(FAILS), total))
        return 1
    print("check_install_object: OK (%d checks)" % total)
    return 0


if __name__ == "__main__":
    sys.exit(main())
