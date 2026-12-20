# battle/lang73-segment1-free-functions 反对席（REQ）

## 立场

段 1 已批准为 13 个改名且 .h.ct 归零；DEV 应方法化/搬走 Driver/Diag 的 4 个函数后仍迁 13 个，避免缩段和留下 .h.ct 债；Q1 的“callback/ffi 留 .h.ct”可以作为后续状态，不应阻断段 1 目标。

## E1 命令与原始输出

```console
$ grep -n '13 个' docs/planning/lang73-segment1-readiness.md
5: 段 1 的 13 个单元全部可以机械改名
```

```console
$ grep -n 'ct-free: callback\|ct-free: ffi' selfhost/ct-ast/cli/Driver.h.ct selfhost/ct-ast/diag/Diag.h.ct | head
selfhost/ct-ast/cli/Driver.h.ct:129:/* ct-free: callback ...
selfhost/ct-ast/cli/Driver.h.ct:1579:/* ct-free: ffi ...
selfhost/ct-ast/cli/Driver.h.ct:1593:/* ct-free: ffi ...
selfhost/ct-ast/diag/Diag.h.ct:146:/* ct-free: callback ...
```

## E2 锚点

- `docs/planning/lang73-segment1-readiness.md:5`：13/13 可机械改名；**不利于己方**：未考虑 `.type.ct` 禁顶层函数。
- `issues/lang/lang-73-file-type-family.md:167` Q1：callback/ffi 定义留 `.h.ct`，旧 `.h.ct` 归零 wording 待重写；**不利于己方**：与段 1 13 个目标冲突。
- `selfhost/ct-ast/build/Module.h.ct` 等：`.type.ct` 硬错路径。

## E3 可证伪预测

若只迁 11、Driver/Diag 留 `.h.ct`，段 1 的“无 .h.ct 残留”判据不能成立；若方法化 4 函数改调用点，可能扩大范围但能得到 13 个 `.type.ct`。

## E4 代价量化

- B 留下 2 个 `.h.ct`/4 个函数，段 1 名义目标不达；
- A 要移动/改 4 个函数、改 main 调用与 hook，可能引入新回归；
- C 拆文件需新增单元与文档，仍需保留 .h.ct 函数。

## E5 对主张席最强论点的 steelman 回应

主张席指 Q1 签收优先；反对席接受 Q1，但认为段 1 可按 Q1 修订为“迁类型、函数留 .h.ct”，需正式重写段 1 清单与验收而非默缩段。
