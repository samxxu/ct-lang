# SH-202 · `Pkg` 写盘 `fflush` 失败短路 `fclose`（FILE\* 泄漏）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/pkg/Pkg.h.ct` |
| 严重度 | P2（资源泄漏，CWE-775；ENOSPC 场景） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 8326a4c4e（红证）、58371c11a（修复，独立 PATCH v1.8.1，注入后 open_fds 4→3）；REV 复核窗签收挂账。
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-06（`gcc -c -O1 -fanalyzer` file-leak） |

## 现象

Pkg.h.ct:915：`if (fflush(f) != 0 || fclose(f) != 0)` —— `||` 短路，
`fflush` 失败（如磁盘满）时 `fclose(f)` 被跳过，`FILE*` 句柄泄漏。

## 修复方向

- 无条件求值：`int fl = fflush(f); int cl = fclose(f); if (fl != 0 || cl != 0) {...}`。

## 验收

- 注入 fflush 失败负例 → fd 关闭（ASan 无 file-leak）；SEC 回归全绿；独立 PATCH。

## 开工准备：红证（2026-12-16，D-28 提前窗）

按 D-28 提前执行。**红证在本地容器内取得**（AGENTS §8.3「特定工具链版本一律本地起
Podman 容器完成」；本机 `gcc` 实为 Apple clang，无 `-fanalyzer`）。

```console
$ podman run --rm -v "$PWD/bootstrap/ct-ast:/s:ro" -w /s gcc:13 \
    sh -c 'gcc -O1 -fanalyzer -c Pkg.c -o /dev/null'
selfhost/ct-ast/pkg/Pkg.h.ct:1287:9: warning: leak of FILE 'f' [CWE-775] [-Wanalyzer-file-leak]
selfhost/ct-ast/pkg/Pkg.h.ct:1287:9: warning: leak of 'f' [CWE-401] [-Wanalyzer-malloc-leak]
```

两条告警同行，即卡内描述的单点：`fflush(f) != 0 || fclose(f) != 0` 的短路使
`fflush` 失败时 `fclose` 被跳过。对应生成的 C 在 `bootstrap/ct-ast/Pkg.c:1299`。

**修复方向已试证**（在 `bootstrap/` 的副本上改生成 C，不动工作树）：

```c
{ int _fl = fflush(f); int _cl = fclose(f); if ((_fl != 0) || (_cl != 0)) { … } }
```

容器内复跑 `-fanalyzer`：`-Wanalyzer-file-leak` / `-Wanalyzer-malloc-leak` 命中数
**2 → 0**。

**待办**（本段只做红证，未改源码）：

1. 源码侧改 `selfhost/ct-ast/pkg/Pkg.h.ct` 的同构写法（无条件求值）；
2. 夹具：注入 `fflush` 失败 → `fclose` 仍被调用（可用 `fopencookie` 或
   `--wrap` 桩，macOS 上 ASan 无 leak 检测，故按项目既有口径——编译期分析 +
   生成程序 `leaks`——取证，见 `selfhost/check-sanitizers.sh:17-19`）；
3. 独立 PATCH `1.8.1`（V-3：一次 fix 一处缺陷、只 +1 一次）。

## 处置（DEV，2026-12-16，`v1.8.1`）

**红证** `8326a4c4e`（baseline `f7c22f3e0`）：夹具 5 条 FAIL，rc=1；容器内 fd 数注入后 4 vs 基线 3。

**修复**：`pir_write_index` 改为无条件求值——`int fl = fflush(f); int cl = fclose(f);`
再判 `if (fl != 0 || cl != 0)`。失败路径仍 `remove(tmpname)` + `return 2`，成功路径行为不变。

**绿证**：

```console
$ bash test/pkg/sh202_fflush_close.sh
ok   the short-circuit flush/close form is gone
ok   fflush and fclose are both evaluated unconditionally
ok   the failure test uses the saved results
ok   the failure path still removes the temp file / returns 2
ok   exactly one flush/close site was rewritten
sh202_fflush_close: OK
```

容器内复测（修复后）：注入失败 → `open_fds_at_exit=3`（基线 3），**泄漏消除**。

    # 修复前: 注入 4 / 基线 3  <- 泄漏
    # 修复后: 注入 3 / 基线 3  <- 已关闭

`check-seed` 两轮逐字节；门禁 g0/g1/g4/g6/g8/g9 全绿。

**版本**：`1.8.0` → `1.8.1`（V-3：一次 fix 一处缺陷，PATCH +1）。
