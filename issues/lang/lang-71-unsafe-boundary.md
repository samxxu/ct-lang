# LANG-71 · 显式 `unsafe` 边界

| 项 | 值 |
| --- | --- |
| 模块 | language / C boundary |
| 严重度 | P1 |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | M3 实施：02-20～03-16（D-77 顺延；实施卡 [LANG-77](lang-77-m3-unsafe-boundary-impl.md)） |
| 来源 | [MEM-OWN](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) |

## 目标

把以下操作收进显式 `unsafe`（调用边界，LANG-70 D6）：

- C/FFI 来源的裸指针解引用（含 `void *`；Ct 自有 `T *` 解引用仍 safe）；
- C 函数调用（shim / `.m.ct` / `extern`）；
- `#ct-raw`；
- 手工内存操作；
- FFI 回调 context。

## 方案草案

- [LANG-71 unsafe 边界方案](https://github.com/samxxu/ct-governance/blob/main/docs/design/lang71-unsafe-boundary-plan.md)
- 语法/范围/迁移/负例已定；USER 已确认 8 项；REV 终审 verified（`0c2efc14d`）；EDITOR 2026-12-12 签收；
- 不因“有方案”自动关闭。

## 验收

> 口径：按 LANG-70 D1–D8（USER 2026-12-12 确认），见 [memory-model](../../docs/memory-model.md) §8。

- safe 代码不能调用 shim/`.m.ct`/`extern` C 函数、不能手工 `malloc/free`、不能解引用 `void *`；
- Ct 自有 `T *` 解引用仍 safe（不要求 `unsafe`）；
- `unsafe` 块/函数可搜索/审计（`grep -n unsafe`）；
- 不要求全量 Rust 生命周期；
- 与 `.m.ct`/`.shim` 边界一致；负例/迁移窗（1 MINOR warning，下个 MAJOR 硬错）。

## 签收（2026-12-12）

- USER 8 项（D1–D8）2026-12-12 已确认。
- REV 终审 **verified**：commit `0c2efc14d`。
- EDITOR `judge-p39-2` 2026-12-12 **accepted**：方案整体；memory-model §8.3 补丁，生效范围 `55c7f0818..0c2efc14d`（§8.3、§11 unsafe 行、§12 判据 7、§14）。
- 非阻断：A71-6 `grep -c` 零命中 rc=1（按输出 `0` 判）；`0L`/`0x0` 同为空指针常量（A71-4 暂只测 `0`）；`E-PARSE-024` 仅预分配候选，最终码位在 M3 开卡时取下一个空闲 parse 码。
