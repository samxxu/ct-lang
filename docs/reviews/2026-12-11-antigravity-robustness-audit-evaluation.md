# Antigravity 稳健性审计评估（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity Prompt 3：崩溃、内存安全、资源耗尽 |
| 结论 | 无争议项立案；栈溢出/资源问题按 DoS 分级，不全部当内存破坏 |
| 性质 | 只读评估；不改代码、不 bump |

## 1 立案

| ID | 发现 | 级别 | Issue |
| --- | --- | --- | --- |
| R-1 | `parse_pat_arg` 的 `snprintf(cap-n)` 下溢，堆越界写 | **P1** | [SH-168](../../issues/selfhost/sh168-parse-pat-arg-heap-oob.md) |
| R-2 | `Driver::run` 漏判 `compile_unit == -1`，带 `prog=-1`/`out=NULL` 进 emit | **P1** | [SH-169](../../issues/selfhost/sh169-driver-negative-rc.md) |
| R-3 | 默认 TIR 路径在 `EmitInvariant` 前递归，unary/cast/binary 链栈溢出 | **P1（DoS）** | [SH-170](../../issues/selfhost/sh170-tir-recursion-depth.md) |
| R-4 | TypeInfer 链式输入 O(N³)/64KB 每层，<1KB 可超时 | **P1（DoS）** | [SH-171](../../issues/selfhost/sh171-typeinfer-chain-dos.md) |
| R-5 | 指针星链 O(N²) 内存，20KB → 354MB | **P2（DoS）** | [SH-172](../../issues/selfhost/sh172-pointer-star-memory.md) |
| R-6 | `leak_decl` 每声明线性扫描，O(N²) | **P2** | [SH-173](../../issues/selfhost/sh173-leak-decl-quadratic.md) |
| R-7 | 目录/非普通文件 `fseek/ftell` 未检查 | **P2** | [SH-174](../../issues/selfhost/sh174-nonregular-file-read.md) |

## 2 降级/限定

- ROB-03–05 是 **DoS**，不是代码执行/内存破坏；
- ROB-02 的 65K 路径受 OS `PATH_MAX` 限制，正常文件系统难触发，但错误路径本身真实；
- ROB-06 是 Low/P2；
- ASan/UBSan 不可用，栈 OOB/UB 未覆盖；
- 1,500 次 fuzz 无 crash 不代表覆盖充分；
- 未执行生成 C 的运行时行为。

## 3 负结果

报告确认以下路径有干净诊断：

- 括号/三元/调用嵌套上限；
- alias/import 循环；
- 超长 identifier；
- 非法 UTF-8/NUL；
- JSON 转义；
- match/or-pattern 大输入；
- CLI 非法 flag。

这些不立案。

## 4 结论

> ROB-01/02 是真实 P1；ROB-03–05 与 RES-02 是 DoS；
> 先修内存破坏/错误路径，再做资源上限。
