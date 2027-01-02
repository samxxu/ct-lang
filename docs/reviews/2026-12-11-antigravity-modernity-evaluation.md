# Antigravity 现代性评估处置（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity 对 Ct v1.7.0 的现代语言设计评估 |
| 结论 | 战略方向大体成立；评分主观；部分实现缺陷被当成语言本质 |
| 性质 | 只读处置；不改代码、不 bump |

## 1 采纳

| 方向 | 处置 | Issue |
| --- | --- | --- |
| TypeId 图替代字符串类型 | 长期架构方向；解决 4 层上限/O(N³)/MAX_TEXT | [LANG-66](../../issues/lang/lang-66-typeid-graph.md) |
| `Box`→`Rc`/`Arc`/`Weak` 命名与语义 | 明确 RC 共享；增加原子/弱引用 | [LANG-67](../../issues/lang/lang-67-rc-naming-arc-weak.md) |
| `loop(n)` 隐式 `i` | **rejected**：刻意语法，节省语法，不是缺陷 | [LANG-68](../../issues/lang/lang-68-loop-implicit-i.md) |
| DX：LSP/fmt/test/tree-sitter | 采用工具链优先 | [LANG-69](../../issues/lang/lang-69-dx-tooling.md) |
| dogfooding | 归 REF-3c/O7，不另立 | [REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) |

## 2 已覆盖/合并

- OOM 静默空句柄 → [SH-155](../../issues/selfhost/sh155-oom-policy.md)；
- C99 `$`/`__attribute__` → [LANG-65](../../issues/lang/lang-65-dollar-identifiers-portability.md)；
- 自编译内存峰值 → 稳健性评估，未精确测量，不立新 bug；
- ABI/包/发布 → 已由 SUPPLY-SEC/GATE-SEC 覆盖。

## 3 不采纳/降级

| 项 | 原因 |
| --- | --- |
| 现在重写 TypeId 图 | 长期方向，不打断 REF-3c/质量门禁 |
| 强制废弃 C 声明符 | 破坏 C interop 核心卖点；可新增语法而非废弃 |
| 引入 Rust borrow checker/Send/Sync | 不符合零 runtime/普通 C 定位 |
| `comptime`/卫生宏/async | 大特性，非近期 |
| 评分当门禁 | 主观；只作方向参考 |
| “编译器需 >3 GiB” | 764 MiB 环境 OOM，实际峰值未测 |

## 4 结论

> 吸收 TypeId、RC 命名、loop 显式化、DX、dogfooding；
> 不因“现代性评分”重写语言或照搬 Rust。
