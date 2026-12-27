---
id: sh192-attributes
head: 9930c2ab5
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh192-attributes — 生成 C 的 `__attribute__((unused))` 是否宏化/支持非 GNU 编译器

## 争点

SH-192 卡指出生成 C 含大量 `__attribute__((unused))`（卡面旧计 824 行），非 GNU 编译器不识别；卡面方向是「attribute 宏化」（包 `#ifdef __GNUC__` 宏）。需要决定是否投入非 GNU 兼容、如何宏化，或依据当前平台范围登记/关闭。

- 方案 A：引入 `CT_UNUSED`（或等价）宏，按 `__GNUC__`/`__clang__` 守卫，替换发射器输出、shim/source 与 seed；回归全部生成物/goldens/ABI。
- 方案 B：保持原始 `__attribute__((unused))`，按当前支持的 GCC/Clang cc 平台登记为 out-of-scope / P3 余项，不投入非 GNU。
- 方案 C：只对特定可移植边界的 shim/手写 C 加守卫，不改全部发射产物。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`9930c2ab5`。
- 相关 Issue/CR：[SH-192](../../issues/selfhost/sh192-codegen-hygiene-backlog.md)、
  [requirements-pool](../../docs/planning/requirements-pool.md)（平台范围）、[SH-189](../../issues/selfhost/sh189-c99-conformance-emit.md)。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前 `__attribute__((unused))` 的真实数量/位置（source/seed/shim/发射点）可复现 | 静态扫描当前 HEAD 与生成树，区分发射字符串与手写源码 |
| J-2 | 当前平台/编译器契约是否要求非 GNU 支持；GCC/Clang 之外是否在范围 | 引 requirements-pool、README/CI 平台声明与构建路径 |
| J-3 | A/B/C 的可行性、产物自包含/宏定义位置、ABI/runtime/产物集影响与成本 | 检查生成文件头/公共头、--emit-c 产物集、goldens/seed/门禁；比较方案 |
| J-4 | 需要什么测试/门禁证明非 GNU 或确认 out-of-scope；owner/窗口及是否需新决策 | 设计可验证的严格编译/宏化探针；对照 D-064/requirements 与 SH-192 窗口 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
