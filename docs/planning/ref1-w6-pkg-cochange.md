# REF-1 R6-3 `pkg` 证据化增量（不新增子模块）

| 项 | 值 |
| --- | --- |
| 席位 | DEV 采集；ARCH/EDITOR 按证据裁定 |
| 性质 | **证据 + 结论**；本轮不新增 `pkg` 子模块、不改 `pkg` 代码 |
| 基线 | `2e7a5ace7`（W6 开工前） |
| 依据 | [REF-1 路线 §3 W6](../planning/selfhost-refactor-roadmap.md)（R6-3：co-change <0.4 才增） |
| 口径 | 最近 300 个触及 `selfhost/ct-ast/tool/pkg/` 的提交；`co-change` = 该文件与至少一个其它 `pkg` 文件同提交的次数 ÷ 该文件出现次数 |

## 0 一页结论

- 本轮**不新增** `pkg` 子模块：没有新增 `.ct` 文件，`tool/pkg` 仍是 9 个文件
  （1 个 `module.toml` + 7 个 `.h.ct` + 1 个 `.shim.h`）。
- 最近 300 个提交里 75 个触及 `pkg` 的提交；只有 **`Pkg.h.ct`** 的
  co-change 低于 0.4（**0.09**，69 次出现、6 次与其它 `pkg` 文件同提交）。
  其余 7 个实现文件全部为 **1.00**：它们每次改动都与同批其它文件一起发生。
- 因此「新增子模块」的唯一候选是 `Pkg.h.ct`，但它的规模问题主要是
  `pkg_index_refresh`（450 行，W6 函数债），**不是** co-change 边界：
  co-change 低只说明它被独立修改，不能据此把 450 行函数切成模块。
  按“不新增子模块”的任务边界，本轮只登记证据，不做拆分。
- 结论的可复核命令与原始输出见 §1；任何后续 `pkg` 子模块提案必须先重跑本表。

## 1 度量命令与原始输出

```console
$ git log -300 --pretty=format:'C %h' --name-only -- selfhost/ct-ast/tool/pkg > .temp/pkg-log.txt
$ python3 - <<'PY'
from collections import Counter
cur = None
commits = []
for line in open(".temp/pkg-log.txt"):
    line = line.rstrip("\n")
    if line.startswith("C "):
        if cur:
            commits.append(cur)
        cur = {"files": set()}
    elif line.startswith("selfhost/ct-ast/tool/pkg/") and cur:
        cur["files"].add(line)
if cur:
    commits.append(cur)
commits = [c for c in commits if c["files"]]
cnt, co = Counter(), Counter()
for c in commits:
    for f in c["files"]:
        cnt[f] += 1
        if len(c["files"]) > 1:
            co[f] += 1
print("commits touching pkg:", len(commits))
for f in sorted(cnt):
    print(f.split("/")[-1], "commits", cnt[f], "co", co[f],
          "ratio", round(co[f] / cnt[f], 2))
PY
commits touching pkg: 75
Pkg.h.ct commits 69 co 6 ratio 0.09
Pkg.shim.h commits 3 co 3 ratio 1.0
PkgGit.h.ct commits 1 co 1 ratio 1.0
PkgIndex.h.ct commits 3 co 3 ratio 1.0
PkgIndex.shim.h commits 2 co 2 ratio 1.0
PkgInstall.h.ct commits 2 co 2 ratio 1.0
PkgLock.h.ct commits 2 co 2 ratio 1.0
PkgMeta.h.ct commits 1 co 1 ratio 1.0
PkgStore.h.ct commits 1 co 1 ratio 1.0
PkgText.h.ct commits 3 co 3 ratio 1.0
module.toml commits 1 co 0 ratio 0.0
pkg.ct commits 3 co 0 ratio 0.0
pkg.h.ct commits 1 co 0 ratio 0.0
```

> `pkg.ct` / `pkg.h.ct` 是历史路径（早于 W1 的 `program/` 抽取与 SH-119 的
> 单元化），出现在计数里只为完整；它们不是当前 `tool/pkg` 的文件。
> `module.toml` 的 0.0 是“只改声明”的独立提交，不参与模块边界判定。

## 2 判定

| 候选 | co-change | < 0.4？ | 是否新增子模块 | 理由 |
| --- | ---: | --- | --- | --- |
| `Pkg.h.ct` | 0.09 | 是 | **否** | 低 co-change 只满足“可独立修改”，不满足“有独立职责边界”；450 行的 `pkg_index_refresh` 属函数债，拆它应走函数拆分，不是新建模块 |
| `PkgInstall.h.ct` / `PkgLock.h.ct` / `PkgText.h.ct` / `PkgIndex.h.ct` | 1.00 | 否 | 否 | 与同批文件同改，切开会产生跨模块调用 |
| `PkgGit.h.ct` / `PkgMeta.h.ct` / `PkgStore.h.ct` | 1.00 | 否 | 否 | 仅 1 次历史改动，样本不足；且已按职责独立成文件 |
| `Pkg.shim.h` / `PkgIndex.shim.h` | 1.00 | 否 | 否 | shim 与所属单元同改，不能独立 |

## 3 本轮不做

- 不新增 `pkg` 子模块、不改 `module.toml` 的 `types`/`exports`/`deps`。
- 不为“证据化增量”造空壳文件或转发层（路线 §8）。
- 不把 `pkg_index_refresh` 的 450 行记成 R6-3 的交付；它是 R6-4 DoD 里
  `fn_size --all --max 250` 的存量红项，归 R6-4 的函数债报告。
