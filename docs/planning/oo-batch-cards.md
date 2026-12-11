# OO 批次卡（S0 骨架）

> 六张独立卡在 [oo-batches/](oo-batches/)。本文件保留汇总。

> 每卡一个可编译闭环；细节以 `type-spec.tsv` 行为准。

## B1 TModule

- 范围：TModule + 6 个 `ct_Tmod*`；
- 交付：48 方法、6 const view、graph_has_cycle；
- 验收：check-ast 0 failed；141 写穿归零；
- 回滚：TModule/TBuilder/Verifier + 文档单提交。

## B2 CallTemps

- 范围：CallTemps + 109 调用点；
- owner：Parser/ParseUnit session，无 `get()`；
- 验收：grep `ct_CallTempsNs|g_calltemps` = 0；check-ast 0 failed；
- 回滚：单文件/单调用方批次。

## B3 facade 批 1

- 范围：TIR/TGraph、Expr、grammar 前 10 个 facade；
- 验收：每批 `check-ast`；无空 facade；无新 `g_*`；
- 回滚：按 subsystem。

## B4 facade 批 2

- 范围：LIR、semantics、source/build 其余 facade；
- 验收：同 B3；`test/ir/run.sh <ct-ast>`；
- 回滚：按 subsystem。

## B5 accessor/global

- 范围：98 accessor 逐项、140 `g_*` owner；
- 验收：`*_view` const；写穿 0；非 owner `g_*` 0；
- 回滚：按 owner 组。

## B6 命名/门禁

- 范围：`ct_[a-z]` → `ct_[A-Z]` → Pascal；`naming_check`/`oo_check`；
- 验收：源名 `ct_` 0；`c_name` ABI 对照；门禁负例；
- 回滚：命名批次独立。

## 依赖

```text
S0.5 DDR → B1 → B2 → B3/B4 → B5 → B6
```

B6 不得先于 B1/B2 的清场；B5 的 `g_*` owner 表在 B3/B4 期间维护。
