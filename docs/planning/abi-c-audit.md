# ABI-AUDIT · `*.abi.c` / `*.abi.h` 单独审计

| 项 | 值 |
| --- | --- |
| 基线 | `v1.7.0` tag `d667b3d7d` 的生成 C |
| Owner | 见 [D-086](../decisions/D-086.md)：dev-v136 / evidence-p39-2 / review-p42 |
| 状态 | 已定方向（2026-12-10）；待实现 |
| 对象 | `--lib` 生成的 `<base>.abi.c` / `.abi.h` / archive |
| 门禁 | `selfhost/check-all.sh` 第 17 道 `check-abi-quality.sh` |
| 原则 | ABI 契约优先；不混普通 C 质量门禁 |
| 强度 | [D-080](../decisions/D-080.md)：新产物硬零；存量 baseline 只降 |
| 所有权夹具 | [ABI 所有权/错误路径](abi-ownership-fixtures.md) |
| 符号面 | [D-081](../decisions/D-081.md)：每 fixture 精确 allowlist |
| baseline | [D-082](../decisions/D-082.md)：稳定 fingerprint + 独立 symbol allowlist |
| 执行决策 | [D-085](../decisions/D-085.md)：owner/tools 归属 |

## 1 检查项

1. `.abi.h` 只声明，无私有布局/vtable/iface；
2. `.abi.c` wrapper 所有权：retain/release 一次，错误路径无泄漏；
3. `nm` 导出/未定义符号在允许集；
4. C99，GCC + Clang，`-Wall -Wextra -Werror`；
5. C consumer 编译/链接/运行；
6. `ABI pub` 不生成 `.abi.c`；
7. 两实现 B 分派 `ct_StepObj`；
8. 跨单元 bridge；
9. `.abi.h` 顺序/hash 确定性；
10. 负例：scan 拒绝时不写 `.abi.h/.abi.c/archive`。

## 2 行程序

| 阶段 | 日期 | 交付 |
| --- | --- | --- |
| A0 | 2027-01-16 ～ 01-18（归位定稿：[REV 裁决 6](rev-review-window-2026-12.md) 2026-12-15，让开 M2 01-01～12，落 GATE-SEC 窗前 3 天） | 现有 `abi_adapter.sh` / `lib_contract` 覆盖盘点 |
| A1 | 2027-01-26 ～ 01-30（归位定稿：与本线 A3/B3 同窗，tools 并行线；[REV 裁决 6](rev-review-window-2026-12.md) 2026-12-15） | `check-abi-quality.sh` + 符号/布局断言 |
| A2 | 2027-01-19 ～ 01-23 | C consumer/GCC+Clang/负例 |
| A3 | 01-26 ～ 01-30 | 接第 17 道门禁 |

## 3 不做什么

- 不把 ABI 产物当普通 C 审；
- 不手改 `.abi.c`；
- 不放宽 D-055 的导出面；
- 不用 `.abi.c` 掩盖普通 C 的失败。
