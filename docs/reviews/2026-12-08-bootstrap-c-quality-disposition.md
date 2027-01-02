# bootstrap C 质量评审：复核与处置（2026-12-08）

| 项 | 值 |
| --- | --- |
| 对象 | [2026-12-05 bootstrap C 质量评审](2026-12-05-bootstrap-c-quality-review.md) |
| 复核基线 | `7a65e7797`（v1.3.7） |
| 席位 | REQ / EDITOR（复核与处置，不改代码） |
| 方法 | 对当前 `selfhost/ct-ast/**/*.ct` 逐条定位；OOM/错误路径按代码路径判断，不伪造运行证据 |
| 结论 | **报告有条件接受；5 个 P1 全部仍存在** |

## 1 P1 逐条复核

| ID | 当前源码 | 结论 | 说明 |
| --- | --- | --- | --- |
| P1-1 `Driver::load_builtin` 漏 `insrc` | `cli/Driver.h.ct:215-444` | **仍存在** | `insrc` 只在正常路径 `:444` 释放；`return -2`（`:260`）与 `return -1`（`:272`、`:371`、`:427`）均未释放 |
| P1-2 `Parser::ensure_rels` 二次 realloc | `grammar/Parser.h.ct:1281-1308` | **仍存在** | 第一次 `realloc` 的 `grown` 在第二次 `realloc` 失败时尚未提交到 `self->tables.rels`；旧指针已被 `realloc` 释放/移动，且 `grown` 泄漏 |
| P1-3 `Symbols` 的 `vals`/`set` 提前返回泄漏 | `symbols/Symbols.type.ct:4505-4575` | **仍存在** | `ct_impl_matches` 的 `!vals || !set` 与后续 `return 0` 均未释放；`ct_method_bind` 同样 |
| P1-4 `hoist_scan` 的 `chain` 在 `ct_internf` 失败时泄漏 | `emit/EmitWriters.h.ct:1035-1073` | **仍存在** | `ensure_hoist_capacity` 失败路径有 `free(chain)`；`ct_internf` 返回空时直接 `return self->fail(...)`，未释放 |
| P1-5 `Pkg::index_refresh` 的 `tmpname` 泄漏 | `pkg/Pkg.h.ct:860-900` | **仍存在** | `fopen` 失败、写入失败、`fflush/fclose` 失败、`rename` 失败与成功路径均无 `free(tmpname)` |

> P1-1/P1-4 只在错误/OOM 路径；P1-3 在普通 impl 匹配失败时也会发生，优先级最高；
> P1-5 频率低，可降为 P2 但仍是真实泄漏。

## 2 P2 处理

本次只复核 P1；P2 不整批升级：

- P2-1 `lit_coerce` null、P2-2 `fread` 短读、P2-3 UAF/null、P2-7 ArrayBound/Malloc/NullArg：**仍为 unconfirmed**，需定向输入；
- P2-4 严格告警、P2-5 大函数、P2-6 reserved identifier、P2-8 `lstat` 特性宏、P2-9 `snprintf` 截断：保留，按 REF-3/独立 issue 处理；
- 不把 94 条告警直接变成 94 个 issue。

## 3 处置（已落库）

**已立 5 条 issue：**

- [SH-138](../../issues/selfhost/sh138-driver-insrc-error-leak.md)：P1-1 Driver `insrc`
- [SH-139](../../issues/selfhost/sh139-parser-ensure-rels-realloc.md)：P1-2 Parser `ensure_rels`
- [SH-140](../../issues/selfhost/sh140-symbols-impl-match-leak.md)：P1-3 Symbols `vals`/`set`
- [SH-141](../../issues/selfhost/sh141-hoist-chain-leak.md)：P1-4 `hoist_scan` `chain`
- [SH-142](../../issues/selfhost/sh142-pkg-tmpname-leak.md)：P1-5 `tmpname`（P2）

**排期：** 不塞进 REF-3；作为独立 [`v1.3.8` 资源路径修复合集](https://github.com/samxxu/ct-governance/blob/main/docs/planning/v138-plan.md)，
先修 P1-3（普通路径泄漏）与 P1-2（悬空指针），再 P1-1/P1-4/P1-5。
每条独立提交、独立回退；不需要语言特性 phase。

## 4 不做

- 不直接改 `bootstrap/**`；
- 不在本次复核中修代码；
- 不把 P2 unconfirmed 写成已确认；
- 不把 5 个 P1 都记成一个无法逐项验收的大 issue。
