# SH-193 · g1 残留收口：free_fn/type_level 双门禁 5+1 违规清零或合法 pin

| 项 | 值 |
| --- | --- |
| 模块 | grammar / tir / OO 迁移 |
| 严重度 | **P1**（硬门禁 SH-137/SH-152 在 HEAD 为红；S3 批次"done+REV PASS"与 g1 红矛盾） |
| 状态 | **open** |
| 窗口 | **D-1 收口后立即**（S4 批次尾随批清；[D-095](../../docs/decisions/D-095.md)） |
| 锚点 | `17deab1cd`（v1.7.11 线），2026-12-13 |
| 来源 | 独立狗粮化分析报告核查 + 本地官方口径复跑 |

## 现象

官方口径（带基线）实跑 HEAD 双红，基线 TSV 无这些函数的 pin：

- `free_fn_check: FAIL (5)`：`grammar/ExprAdtCtor.h.ct:64 get`、
  `grammar/ExprTypes.h.ct:302 ck_type_text_impl`、`grammar/Parser.h.ct:496 ct_parser_calltemps`、
  `tir/TGraph.h.ct:120 tg_reserve`、`:144 tg_dfs`；
- `type_level_check: FAIL (1)`：`grammar/ct_ExprTypes` 同模块自由实例（`ExprTypes.h.ct:302`）。

任务板 S3-02/03/04 行检查清单未含 g1；违规文件与 S4 在途 dirty 文件不相交，属已完成批次的未清违规。

## 修复方向

- 逐函数判定：方法化 / 打 `ct-free: <category> -- <reason>` 标签；**不得为清红而宽基线**；
- S4-01 落地的 LIR facade 若引入新违规，随本卡一并清。

## 验收

- `python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv` 绿；
- `python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv` 绿；
- `check-ast` 0 failed；seed 两轮逐字节；g1 从此纳入批次卡验收清单（[D-095](../../docs/decisions/D-095.md) §2.3）。
