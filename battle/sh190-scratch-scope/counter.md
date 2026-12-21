# 反对席（ARCH）

采 **A**：scratch 池的 mark/reset 会把生命周期问题从“内存”变成“悬垂指针”，风险更高。逐点改栈/精确分配虽然面广，但每处都可局部验证。

## E1

```console
$ bash test/ast/sh190_emit_rss.sh <ct>
  self-host emit peak RSS: 1753 MB
FAIL sh190: ... exceeds 512 MB
```

## E2

- `selfhost/ct-ast/build/AmalgamWriter.h.ct:1254`/`1255`。
- `selfhost/ct-ast/source/Sh.h.ct` 的 `keep`。
- **不利于己方**：A 已有一次“单点改动只降 130 MB”的实测，说明面广且收益不确定。

## E3

若采 A，需要逐处验证并可能仍达不到 512 MB。

## E4

A 的验证成本是 40 处 × 单点测量；B 是 3 处 × 全量测量。

## E5

主张席的“单点无效”成立；但 A 无悬垂风险，可分批交付。
