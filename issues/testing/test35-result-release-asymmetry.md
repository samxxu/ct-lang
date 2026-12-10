# TEST-35 · Result 局部释放不对称夹具（heap payload）

| 项 | 值 |
| --- | --- |
| 模块 | testing / codegen |
| 严重度 | P1（候选，待复现） |
| 状态 | **open** |
| 窗口 | **F3：12-14～12-15；若确认泄漏 F3a 12-15～17** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-2 |

## 现象

`examples/46_result_try/prog.ct` 生成的 C 只对 `bad` 调
`ct_Result_long_Str_release`，不对 `ok` 调。

但该例的 `Str` payload 是 immortal literal，**不能证明泄漏**。

## 目标

构造 heap payload 夹具：

```ct
Result<long, String> ok = ...; // heap String
Result<long, String> bad = ...;
```

确认：

- `ok` 是否真的不释放；
- 是否泄漏；
- 是否只发生在 `?`/局部 Result。

## 验收

- 红证：leaks/ASan 显示泄漏；
- 或证明只是 literal no-op，不是缺陷；
- 若泄漏，修复 OwnershipPlanner/CleanupPlanner；
- 不改变合法程序行为。

## 关联

- [SH-151](../selfhost/sh151-result-byvalue-payload-leak.md)（Result by-value 工厂载荷，已验证）
