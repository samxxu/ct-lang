# battle/d2-charstr-ratchet 主张席（DEV）— 允许为 D2 收敛一次性上调 `char *` 基线

## 立场摘要

D2 的收益是「散点 `realloc` 收敛为单点」，代价必然是一个指针形参。把 `char *` 棘轮守到毫厘不让，
结果是**任何 `.h.ct` 单元都做不了 D2 收敛**（因为调用点转型一定是 `char *`/`char **`）。主张 P1：
按单元、按理由、按一次上调，此后仍然只降不升。

## E1 — 命令与原始输出

```console
$ python3 tools/gates/charstr_ratchet_check.py . --report | grep AmalgamWriter
selfhost/ct-ast/build/AmalgamWriter.h.ct	286	# 现状（已回滚的 slice ⑫ 曾把它推到 286）
$ sh test/gates/d2_build_realloc.sh     # slice ⑫ 分支实测
d2_build_realloc: OK (build realloc=7)
$ python3 tools/gates/charstr_ratchet_check.py .    # 同一分支
charstr-ratchet: selfhost/ct-ast/build/AmalgamWriter.h.ct: char * 286 > pinned 285 (only-down)
```

## E2 — 锚点

- `tools/gates/charstr-ratchet-baseline.tsv:1`（SH-227：`AmalgamWriter.h.ct` 285）。
- `tools/gates/charstr_ratchet_check.py:1`（只降不升的实现）。
- `tools/gates/libc-ratchet-baseline.tsv:1`（已有手工 pin 先例：`Symbols.type.ct` 的 `void *` 15→29）。
- **不利于己方**：`char *` 是**最该消失的拼写**（SH-227 的初衷），为 D2 让路等于削弱安全面目标。

## E3 — 可证伪预测

1. 若采 P1：`AmalgamWriter` 的 `char *` 285 → 286（+1），build 域 `realloc` 10 → 7；
   seed/p88 如常，`check-all` 13h 转绿（基线已按理由更新）。
2. 若采 P2：`char *` 不动，`void *` 记录 0 → 4，`realloc` 同样 10 → 7。

## E4 — 代价量化

- P1：每个受益单元 +1 `char *`，本次只涉及 1 个单元。
- P2：每个受益单元 +4 `void *`（grower 本身 + 三个调用点转型），且 `void *` 同样在棘轮里。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强的一击是「`char *` 是你自己定的归零目标，为什么要让它涨」。回应：grower 的形参是
**基址**，它既可以是 `char *` 也可以是 `void *`；两者都要在某个棘轮里登记。选择哪个取决于
「哪个棘轮更该承载 D2 的代价」——主张席认为应当由 `void *` 承载，如果反方坚持这一点，那就
等于采纳 P2；此时 P1 不必执行，但**必须**允许 `void *` 登记（现状本就在登记）。
