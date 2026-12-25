# battle/d2-charstr-ratchet 反对席（ARCH）— `char *` 不得为 D2 涨价；用 `void *`

## 立场摘要

`char *` 棘轮是 SH-227 的验收前提（Ct 源码面不写裸 `char *`）。为 D2 收敛涨 1 个也破坏「只降不升」
的可机械执行性。P2 用 `void *` 承载：`void *` 在 libc-ratchet 里本来就是登记制，D2 的既定代价
（如 `Symbols` 的 15→29）已经走这条路。

## E1 — 命令与原始输出

```console
$ python3 tools/gates/charstr_ratchet_check.py . | tail -2
charstr-ratchet: OK (140 units, Mode 3; char *=6886, whitelist lib/core/CharStr.m.ct=24)
$ grep AmalgamWriter tools/gates/charstr-ratchet-baseline.tsv
selfhost/ct-ast/build/AmalgamWriter.h.ct	285
$ grep Symbols tools/gates/libc-ratchet-baseline.tsv | head -1
selfhost/ct-ast/symbols/Symbols.type.ct	75	4	1	0	0	0	1	16	29
```

## E2 — 锚点

- `tools/gates/charstr_ratchet_check.py:1`（SH-227 的只降不升实现）。
- `tools/gates/libc-ratchet-baseline.tsv:1`（`void *` 的登记格式）。
- **不利于己方**：`void *` 方案要在一个 `.type.ct` 之外的 `.h.ct` 单元里新增 4 个 `void *`，
  同样要手工 pin，只是换了一个棘轮。

## E3 — 可证伪预测

1. 若采 P2：`AmalgamWriter` 的 `char *` 保持 285、`void *` 0 → 4，`realloc` 10 → 7，libc-ratchet
   需一行手工 pin（与 `Symbols` 同形）。
2. 若采 P1：`char *` 285 → 286，`charstr` 棘轮的「只降不升」从此有例外，后续每个 D2 单元都会引用它。

## E4 — 代价量化

- P1：1 次例外，但开了先例；后续 `.h.ct` 单元逐个申请。
- P2：每个单元 4 个 `void *` 登记，但 `char *` 全局单调下降的语义不被破坏。

## E5 — 对主张席最强论点的 steelman 回应

主张席说「`void *` 同样在棘轮里，凭什么是它承载」。回应：两者都在棘轮里，但**目标不同**——
`char *` 的目标是归零（SH-227 验收），`void *` 的目标是「不新增技术债」。把 D2 的代价放进
后者，才不破坏前者的验收可执行性。

## 失效条件

- P2 成立需：`void *` 的 4 个增量能在 libc-ratchet 里按既有格式登记且 `check-all` 转绿。
- P1 成立需：EDITOR 明确把 `char *` 的「只降不升」降级为「可用单次例外」。
