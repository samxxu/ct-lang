# Antigravity 评估处置（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity 对 Ct v1.7.0 的评估 |
| 结论 | 技术判断大体成立；事实层有 outdated 项；吸收 4 个方向，不吸收 4 个方向 |
| 性质 | 只读处置；不改代码、不 bump |

## 1 吸收

| 方向 | 处置 | Issue |
| --- | --- | --- |
| 生命周期/悬垂诊断 | 加强 `Str`/slice/interface 逃逸诊断；不做 borrow checker | [LANG-62](../../issues/lang/lang-62-lifetime-diagnostics.md) |
| 破坏性变更政策 | 后续 breaking change 必须有弃用窗/迁移 | [LANG-63](../../issues/lang/lang-63-breaking-change-policy.md) |
| 生成 C 调试映射 | 提高 `#line` 覆盖率；不要求保留全部注释 | [LANG-64](../../issues/lang/lang-64-generated-c-line-mapping.md) |
| TSan/线程负例 | 扩展 TSan 夹具与线程契约负例 | [TEST-34](../../issues/testing/test34-tsan-thread-negative.md) |

## 2 已在做

- CQ-1 → BOOT-C-QUALITY B3；
- bootstrap C 质量 → D-077–D-085；
- ABI 分审 → D-080–D-082；
- SOURCE-AUDIT D-068–D-076；
- REF-3c O7.0–O7.11。

## 3 不吸收

- borrow checker；
- Send/Sync/async；
- C 超集/宏直通；
- 为兼容而放宽 strict C boundary；
- 立即上 Windows/LSP/formatter；
- 全量保留源码注释作为硬要求。

## 4 结论

> 吸收“缺口分类”，不吸收“向 Rust/C 超集靠拢”的隐含方向。
>
> 四条改进均为 backlog，不插队 REF-3c/质量门禁。
