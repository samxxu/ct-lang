# 源码审计自动化方案（减少人工）

| 项 | 值 |
| --- | --- |
| 状态 | 方案（2026-12-10），待签收；不改代码 |
| 目标 | 人工只审“告警/豁免”，不再逐 unit 审 |
| 基础 | [源码审计门禁](selfhost-source-audit-gate.md) · [特性覆盖矩阵](../reviews/2026-12-10-source-audit-feature-coverage.md) · [特性审计 register](ct-feature-audit-register.md) · [落地计划](feature-audit-rollout.md) |
| 原则 | 高置信自动红；低置信自动警告；人工只处理歧义 |
| 事实源 | [D-069](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-069.md)：`ct audit --json` 输出事实，规则在外部分析器 |
| JSON 粒度 | [D-070](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-070.md)：schema v1，策展事实 + 选中节点，不输出完整 AST |
| 基线/豁免 | [D-071](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-071.md)：unit+规则；REV 批 90 天 |
| 规则升级 | [D-072](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-072.md)：2 phase + FP<5% |
| 门禁执行 | [D-074](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-074.md)：G1 + 全量 facts + diff |
| 小决策 | [D-076](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-076.md)：CLI/S0/H3-H4/baseline/人工残余 |

## 1 为什么现在人工多

- 现有审计主要是文本/计数，判不了“该不该用 match/trait/own”；
- 特性矩阵里多数项是 ❌，只能靠 phase 人工抽样；
- 没有“规则置信度”和“豁免”机制，所有判断都落到人。

## 2 自动化架构

```text
ct-ast parse/typecheck
        │
        ├─ AST 规则引擎（结构/类型/数据流）
        │     ├─ hard: 新代码明确 C 风格
        │     ├─ warn: 可能是 C 风格等价物
        │     └─ report: 特性使用趋势
        │
        ├─ source_audit.py：diff 范围 + baseline + ratchet
        └─ CI：hard 红；warn 报告；例外需 reason
```

不用正则硬扫源码；规则读 AST/类型信息，减少误报。

## 3 可自动化的规则

### 3.1 高置信（可自动红）

| 规则 | 检测 |
| --- | --- |
| 新自由实例/工厂 | 已有 type-level |
| 空壳对象 | `struct X { int unused; }` |
| 新可变 `g_*` | 全局变量写 |
| 手动 malloc/free | 同指针 pair；`own` 可用 |
| 新 goto 清理 | `goto` 到统一 cleanup |
| C 边界逃逸 | `#include`/`#ct-raw`/`extern`/函数式宏 |
| `pure`/`factory` 新标签 | `ct-free` 类别 |

### 3.2 中置信（先警告）

| 规则 | 检测 | 误报控制 |
| --- | --- | --- |
| ADT tag + switch/if 链 | 读 tag 后多分支 | 只对 ADT；普通 enum 不报 |
| `void*` + 函数指针业务分发 | 同结构体/参数对 | ABI/callback 例外 |
| 手动错误码逐层返回 | 返回码 + 重复 if | 只对 `err:`/Result 风格 |
| `char*` + len 手写 | 参数/字段对 | C 边界例外 |
| 手写下标循环 | `for(i...)` 访问容器 | 只对 Vec/Map/数组 |
| 手写判空链 | 连续 `if (p)` 取字段 | 只对指针字段 |
| 手写可选链 | `p && p->x` | 只对可空指针 |

### 3.3 报告（不红）

- `feature_usage`：按 unit 统计 trait/impl、`::`、match、own/Drop、defer/errdefer/`?`、generic/typeclass、closure、map/shim、`?.`/`$`/`into`/`loop`/`foreach`、String/Str/Vec/Map/Box。
- 用于趋势；不要求每 unit 都用所有特性。

## 4 人工只剩两类

1. **豁免申请**：`ct-audit: allow <rule> -- <reason>`，按 path/function 登记；无理由/占位理由红。
2. **中置信告警**：自动提示“可能该用 X”；作者改或写豁免；REV 只审豁免。

不再按 phase 抽样逐 unit 看；除非 report 显示异常。

## 5 迁移步骤

| 阶段 | 交付 | 验收 |
| --- | --- | --- |
| A0 | 规则清单 + 置信度 | 规则覆盖矩阵 |
| A1 | `ct audit --json`（AST/类型） | 5 个正例/5 个负例 |
| A2 | `source_audit.py --diff` | 新代码硬红；旧债不红 |
| A3 | warn 模式上线 | 误报率采样 |
| A4 | 高置信规则升红 | 连续 2 个 phase 低误报 |

## 6 误报与升级

- 每条规则先 warn 至少一个 phase；
- 统计误报率；>10% 不升红；
- 高置信规则连续 2 phase 误报 <5% 才升 hard；
- 规则变更走门禁变更（带负例）。

## 7 结论

> **把“人工逐 unit 审”换成“AST 规则 + 置信度 + 豁免”。**
>
> 高置信自动红；中置信只警告；人工只处理豁免和歧义。  
> 纯风格/架构判断仍保留少量人工，但不再是主工作量。
