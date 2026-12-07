# v1.3.8 · bootstrap C 资源路径修复合集

| 项 | 值 |
| --- | --- |
| 版本 | `1.3.8`（PATCH） |
| 状态 | **已排期（2026-12-08 ～ 12-10）；单写者队列第 1 位** |
| 性质 | 资源/错误路径修复；不改语言语义、不改 C ABI |
| 来源 | [bootstrap C 质量评审](../../docs/reviews/2026-12-05-bootstrap-c-quality-review.md) · [复核处置](../../docs/reviews/2026-12-08-bootstrap-c-quality-disposition.md) |
| 范围 | SH-138 / SH-139 / SH-140 / SH-141 / SH-142 |

## 1 顺序

先普通路径、再 OOM/错误路径：

1. **SH-140** Symbols `vals`/`set`：普通 impl 匹配失败即可触发，优先级最高；
2. **SH-139** Parser `ensure_rels`：悬空指针风险；
3. **SH-138** Driver `insrc`：错误出口泄漏；
4. **SH-141** `hoist_scan` `chain`：OOM 路径泄漏；
5. **SH-142** `tmpname`：P2，最后收。

每条独立提交、独立回退；不合并成一个“资源清理”大提交。

## 2 约束

- 只改 `selfhost/ct-ast/**`，不直接改 `bootstrap/**`；
- 修复后按发布流程重生成 seed；
- 不改用户语法、诊断文本、C ABI；
- 不塞 REF-3 / 其他功能；
- 不 bump 到 1.4.0。

## 3 完成判据

- 5 条 issue 各有红/绿或等价证据；
- ASan/LSan 相关路径无新增报告；
- `check-all`、seed 两轮、goldens、pkg 回归绿；
- 版本落点一致，tag `v1.3.8` 指向收口提交。

## 4 不做什么

- 不把 P2 unconfirmed 一起升级；
- 不把 94 条严格告警整批修；
- 不做 REF-3 对象化；
- 不为资源路径单开 phase。
