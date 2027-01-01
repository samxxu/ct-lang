#!/usr/bin/env python3
"""ws-scope — 工作区越界机检门禁（MULTIWS-1 A2 / D-134）。

按改动文件路径验工作区模块权限（数据源 docs/planning/workspace-map.tsv）：
  - selfhost/ct-ast/<module>/... → module 必须属于本工作区，改他域模块 = 越界（红）；
  - lib/core/... → 仅 W7（ABI 敏感独占）；
  - 其余路径 = 共享区（selfhost 顶层 main.ct/ct.pkg、tools/、docs/、test/、issues/、
    bootstrap/ 等）——台账/门禁/夹具是每个任务的收尾义务，不判越界。

用法：
  python3 ws_scope_check.py --selftest
  python3 ws_scope_check.py <repo> --domain W3               # 工作树未提交改动
  python3 ws_scope_check.py <repo> --task TASK_ID            # 域取自任务行 domain
  python3 ws_scope_check.py <repo> --domain W3 --range A..B  # 提交区间
  python3 ws_scope_check.py <repo> --domain W3 --commit SHA  # 单个提交

判定域解析顺序（D-135）：显式 --domain → 显式 --task → 环境 DEV_LOOP_TASK_ID
（查 dev-queue.tsv 任务行第 8 列）→ WS_SCOPE_DOMAIN → DEV_LOOP_DOMAIN（多席
固定域可选，main 不算域）。
"""

import os
import subprocess
import sys

MAP_REL = "docs/planning/workspace-map.tsv"
QUEUE_REL = "docs/planning/dev-queue.tsv"
CTX_PREFIX = "selfhost/ct-ast/"
LIBCORE = "lib/core"


def load_map(root):
    wmap = {}
    with open(os.path.join(root, MAP_REL), encoding="utf-8") as f:
        for ln in f:
            ln = ln.rstrip("\n")
            if not ln.strip() or ln.lstrip().startswith("#"):
                continue
            parts = ln.split("\t")
            if len(parts) < 2:
                continue
            wmap[parts[0].strip()] = set(parts[1].split())
    return wmap


def task_row_domain(root, task_id):
    path = os.path.join(root, QUEUE_REL)
    try:
        with open(path, encoding="utf-8") as f:
            for ln in f:
                ln = ln.rstrip("\n")
                if not ln.strip() or ln.lstrip().startswith("#"):
                    continue
                parts = ln.split("\t")
                if len(parts) >= 8 and parts[0] == task_id:
                    return parts[7].strip() or None
    except OSError:
        return None
    return None


def module_of(path):
    if path.startswith("lib/core/"):
        return LIBCORE
    if path.startswith(CTX_PREFIX):
        rest = path[len(CTX_PREFIX):]
        if "/" in rest:
            return rest.split("/", 1)[0]
    return None  # 共享区


def violations(domain, files, wmap):
    # D-134/D-135: multi = 跨域战役/共享面 席位，不受单一工作区模块限制。
    if domain == "multi":
        return []
    mods = wmap.get(domain)
    if mods is None:
        return ["未知工作区 %s（%s 无此域）" % (domain, MAP_REL)]
    out = []
    for p in files:
        m = module_of(p)
        if m is None:
            continue
        if m not in mods:
            out.append("%s 越界（模块 %s 不属于 %s）" % (p, m, domain))
    return out


def git(root, *args):
    return subprocess.run(["git", "-C", root, *args],
                          capture_output=True, text=True).stdout


def changed_files(root, rng=None, commit=None):
    if commit:
        return [l for l in git(root, "show", "--name-only", "--format=",
                               commit).splitlines() if l]
    if rng:
        return [l for l in git(root, "diff", "--name-only", rng).splitlines()
                if l]
    out = []
    for ln in git(root, "status", "--porcelain").splitlines():
        p = ln[3:].strip() if len(ln) > 3 else ""
        if " -> " in p:
            p = p.split(" -> ", 1)[1]
        p = p.strip('"').strip()
        if p:
            out.append(p)
    return out


def selftest():
    wmap = {
        "W1": {"lex", "grammar", "ast"},
        "W2": {"symbols", "semantics"},
        "W3": {"tir", "lir"},
        "W7": {LIBCORE},
    }
    cases = [
        ("W1 越界改 W2 模块须红",
         violations("W1", ["selfhost/ct-ast/symbols/x.ct"], wmap), 1),
        ("W1 本域+共享区须绿",
         violations("W1", ["selfhost/ct-ast/lex/y.ct",
                           "docs/planning/dev-queue.tsv",
                           "tools/check.sh"], wmap), 0),
        ("W7 独占 lib/core 须绿",
         violations("W7", ["lib/core/CharStr.m.ct"], wmap), 0),
        ("非 W7 触 lib/core 须红",
         violations("W3", ["lib/core/a.ct"], wmap), 1),
        ("未知域须红",
         violations("W9", ["docs/x.md"], wmap), 1),
        ("ct-ast 顶层共享区须绿",
         violations("W2", ["selfhost/main.ct", "selfhost/ct-ast/ct.pkg"],
                    wmap), 0),
        ("multi 跨域共享面须绿",
         violations("multi", ["selfhost/ct-ast/symbols/x.ct",
                              "selfhost/ct-ast/tir/y.ct",
                              "tools/check.sh"], wmap), 0),
    ]
    bad = [name for name, got, want in cases
           if (1 if got else 0) != want]
    # task-row domain resolution fixtures
    import tempfile
    task_cases = []
    with tempfile.TemporaryDirectory() as td:
        qdir = os.path.join(td, "docs", "planning")
        os.makedirs(qdir)
        with open(os.path.join(qdir, "dev-queue.tsv"), "w",
                  encoding="utf-8") as f:
            f.write("# header\n")
            f.write("T1\tcard\tkind\t-\t-\t0\tlow\tW3\n")
            f.write("T2\tcard\tkind\t-\t-\t0\tlow\tmulti\n")
        task_cases = [
            ("任务行 domain 解析 W3",
             task_row_domain(td, "T1"), "W3"),
            ("任务行 domain 解析 multi",
             task_row_domain(td, "T2"), "multi"),
            ("未知任务行须空", task_row_domain(td, "NOPE"), None),
        ]
    bad += [name for name, got, want in task_cases if got != want]
    n = len(cases) + len(task_cases)
    if bad:
        print("ws-scope selftest: FAIL: %s" % "; ".join(bad), file=sys.stderr)
        return 1
    print("ws-scope selftest: OK (%d fixtures)" % n)
    return 0


def main(argv):
    if "--selftest" in argv:
        return selftest()
    args = [a for a in argv if a != "--selftest"]
    root = args[0] if args else "."
    domain = rng = commit = task = None
    rest = args[1:] if args else []
    i = 0
    while i < len(rest):
        if rest[i] == "--domain":
            domain = rest[i + 1]; i += 2
        elif rest[i] == "--task":
            task = rest[i + 1]; i += 2
        elif rest[i] == "--range":
            rng = rest[i + 1]; i += 2
        elif rest[i] == "--commit":
            commit = rest[i + 1]; i += 2
        else:
            print("ws-scope: 未知参数 %s" % rest[i], file=sys.stderr)
            return 2
    if not domain:
        task = task or os.environ.get("DEV_LOOP_TASK_ID")
        if task:
            domain = task_row_domain(root, task)
            if not domain:
                print("ws-scope: FAIL: 任务行 %s 未找到 domain（%s）"
                      % (task, QUEUE_REL), file=sys.stderr)
                return 2
    if not domain:
        domain = os.environ.get("WS_SCOPE_DOMAIN")
    if not domain:
        d = os.environ.get("DEV_LOOP_DOMAIN")
        if d and d != "main":
            domain = d
    if not domain:
        print("ws-scope: FAIL: 未给 --domain/--task（或 DEV_LOOP_TASK_ID）",
              file=sys.stderr)
        return 2
    files = changed_files(root, rng, commit)
    vs = violations(domain, files, load_map(root))
    if vs:
        for v in vs:
            print("ws-scope: FAIL: [%s] %s" % (domain, v), file=sys.stderr)
        return 1
    owned = sum(1 for p in files if module_of(p) is not None)
    print("ws-scope: OK (domain %s, %d changed, %d module-owned)"
          % (domain, len(files), owned))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
