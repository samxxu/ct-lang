---
id: s5-audit-gate-placement
head: e1c2675d6
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s5-audit-gate-placement — S5 的 source-audit 门禁放在哪里

## 争点

D-074 要求 `source_audit.py` 挂到 G1（`tools/check.sh g1`），但 G1 在 CI governance job 中**先于编译器构建**运行，当前没有可用的 `ct`；而全量 `ct-audit/v1` facts 需要编译器。DEV 提议：把 source-audit 作为 `selfhost/check-all.sh` gate 8 之后的硬检查（用刚构建的 `CT_AST_KEEP` 生成 facts），同时让 `tools/check.sh g1` 在 `CT_AST`/`CT_AUDIT_FACTS` 可用时执行同一检查；REQ 需要决定这是否算 S5 的 G1 集成，还是必须让 G1 自己构建/获取编译器。

## 背景与触发

- 触发：B-5（用户要求遇阻塞即 battle；S5 G1 集成存在构建时序与事实来源冲突）。
- 当前 HEAD：`e1c2675d6`。
- 相关：D-074（g1-source-audit）、D-075 S5、`tools/check.sh`、`selfhost/check-all.sh`、`tools/ct_audit_all.py`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | H 规则在 CI/本地 check-all 都能阻断；W 只报告；不新增门禁编号 | 检查输出/命令 |
| J-2 | 不重复构建编译器；G1/source-audit 复用已构建 `CT_AST_KEEP` 或提供的事实 | 时序和命令证据 |
| J-3 | 全量 facts 的生成/缓存/失败面清晰；缺编译器或缺 facts 不得静默绿 | 负例/报告 |
| J-4 | 与 D-069/D-074（规则在 source_audit、读 JSON、G1 归属）兼容，或明确裁定偏离 | 报告/battle verdict |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
