# SH-205 · EmitWriters `pann` 错误路径泄漏

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/emit/EmitWriters.h.ct` |
| 严重度 | P2（堆泄漏，仅错误路径） |
| 状态 | open |
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-09（`gcc -fanalyzer` malloc-leak 人工甄别） |

## 现象

EmitWriters.h.ct:5387-5455：`pann = calloc(nargs, sizeof(*pann))` 后，
参数循环内多处 `return -1` 早退未 `free(pann)`。

## 修复方向

- 所有早退路径统一跳 cleanup label 或补 `free(pann)`。

## 验收

- ASan 下错误路径注入 0 leak；seed 两轮逐字节；`check-all` 绿；独立 PATCH。

## 开工准备：取证口径说明（2026-12-16，D-28 提前窗）

按 D-28 在本窗预查，**尚未开工**（未改源码）。本段只登记取证方法与其边界。

在容器内跑 `gcc -O1 -fanalyzer`（本机 `gcc` 实为 Apple clang，无 `-fanalyzer`，
按 AGENTS §8.3 用 Podman）：

```console
$ podman run --rm -v "$PWD/bootstrap/ct-ast:/s:ro" -w /s gcc:13 \
    sh -c 'gcc -O1 -fanalyzer -c EmitWriters.c -o /dev/null'
… leak of 'grown' [CWE-401] [-Wanalyzer-malloc-leak]        × 4
… dereference of NULL 'pann' [CWE-476] [-Wanalyzer-null-dereference] × 2
… use of uninitialized value 'rtag' [CWE-457]                × 2
```

**本条所述「`pann` 早退未 free」的泄漏告警，analyzer 未直接报出**；它报的是同一
`pann` 的 **null-dereference**（5770/5847）与 `grown` 泄漏、`rtag` 未初始化。

**行号不可直接引用**：analyzer 输出形如 `EmitWriters.h.ct:754`，但那来自种子 C 的
`#line` 映射；当前源码因 S6 去前缀等改动已偏移——`grown` 实际在 `:1467`，
源码 `:754` 是注释。**取证时必须按内容（符号名 + 上下文）定位，不能按行号**。

**据此本条的开工顺序调整为**：

1. 先用内容定位 `pann` 的每个 `return -1` 早退点（卡说 5387-5455，需按源码复核）；
2. 判明 `pann` 的两条 null-deref 是否与早退泄漏同源（同一函数、同一路径）；
3. 若不同源，null-deref 另立条目，**不并入本条的 fix**（V-3 一次 fix 一处缺陷）。

`rtag` 已有 [SH-186](sh186-emitwriters-rtag-uninit.md)（open），不重复。

**已按内容复核（2026-12-16）**：`pann` 的早退点确在 `:5412`（`if (g_slices.expr->emit_ref_arg(c2) != 0) return -1;`）
与 `:5414`（`return -1;`），二者都在 `:5401` 的 `calloc` 之后、跳过 `:5419` 的
`free(pann)`——卡内描述属实。两条 null-deref（5770/5847）另在其它函数，**与本条泄漏不同源**。
