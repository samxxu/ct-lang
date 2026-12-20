# 复核台账（2026-12-20，D-60 配套；同日 USER 终裁简化）

> **机制（USER 终裁）**：复核由 **DEV 派 subagent** 执行（协议模板 [checker-protocol.md](checker-protocol.md)），
> **不设独立 session、不建扫描机制**。Checker 结论即收口闸：绿 → 收口提交；红 → 当场修复重查。
> 风险注记：Checker 与 DEV 同宿主，独立性靠上下文隔离 + 协议模板入仓（DEV 不可自由措辞）缓解；
> 如需强化审计可再启用独立评审 session，届时另行裁定。

## 复核结果记录

| 卡 | Checker 结论 | 收口 commit | 备注 |
| --- | --- | --- | --- |

> 制度前遗留待复核项（原 REV 签收指派，随机制简化并入常规复核流）：
> [SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md)、TEST-34（D-23③）。
