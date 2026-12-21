---
id: sh161-abi-surface
head: 7904c1bd3
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh161-abi-surface — `nm` 面与导出面是否必须相等

## 争点

SH-161 卡要求「archive 只导出 `.abi.h` 声明的符号」「拒绝私有类型出现在导出签名」。但已签收契约给出相反结论：

- `docs/package-guide.md:254`：「归档里还会出现 `Str_*`、vtable 等**内部符号**；`nm -g` 面 ⊋ 导出面，**只有 `.abi.h` 的声明是 ABI**。不要把 `nm` 输出当公开契约。」
- `docs/decisions/D-038.md:37`（ABI 不变条款）：「`--lib` 的 `nm` 白名单不变」；
- `docs/decisions/D-038.md:46`（§2.5）：「`ct build --lib` + `.abi.h` … **全量**：所有已加载单元、所有 `pub`、所有实例/vtable；只发不删」；
- `test/modules/p39_lib/lib.h.ct` 的 `struct Point` 为私有类型且经 `point_x(struct Point *)` 导出，r3/r4/r5 依赖该形态。

选项：
- **A（按卡改）**：archive 只含 `.abi.h` 声明符号；私有类型一律拒绝导出；
- **B（按契约保留）**：`.abi.h` 是唯一 ABI 面，`nm` 超集合法；私有类型以 opaque 指针导出合法；
- **C（折中）**：保留 B 的 ABI 口径，但补强 `.abi.h` 自包含性（前向声明、`<stddef.h>`/`<stdint.h>`）与私有布局泄漏检查。

## 判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 与已签收契约/D-038 一致 | 文档比对 |
| J-2 | 不无故打断 p39 基线与既有消费者 | 复跑 p39 |
| J-3 | 真实风险（私有布局泄漏、头不自包含）仍被拦住 | 负例 |
| J-4 | 可在单任务内收口 | 提交范围 |
| J-5 | 有明确、可机械验证的 ABI 定义 | 夹具 |

- 证据按 E1–E5；最多 3 轮。
