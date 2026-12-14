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
- S4-01 落地的 LIR facade 若引入新违规，随本卡一并清；
- **根因修复（结构性堵死假绿，USER 2026-12-13 指令）**：`selfhost/check-all.sh` 硬门链
  目前只调 `check.sh g0` / `g8`（L43-50），g1 不在其中——S2/S3 批次因此在
  "`check-all` 10 门绿"的假绿下提交。修复 = 硬链接入 `bash tools/check.sh g1`
  （紧随 g0 之后），此后任何会话跑 check-all 都强制过 g1；
- 批次卡验收清单必须含 g1 双门禁（[D-095](../../docs/decisions/D-095.md) §2.4）。

## 验收

- `python3 tools/gates/free_fn_check.py --root . --baseline tools/gates/ct-free-baseline.tsv` 绿；
- `python3 tools/gates/type_level_check.py --root . --baseline tools/gates/type-level-baseline.tsv` 绿；
- **负例（治标检验）**：人为在 `.h.ct` 加一条自由函数 / 在 trait 签名引一个 host 类型 →
  `check-all` 必须红（证明 g1 已在硬链内），随后撤销恢复；
- `check-ast` 0 failed；seed 两轮逐字节；
- g1 从此纳入批次卡验收清单（[D-095](../../docs/decisions/D-095.md) §2.4）。

## 处置（DEV，2026-12-14）

- 11+1 清零构成：**10 条 `ct-free:` 标签**（entry 先例=Module.h.ct:351「thin facade」，
  理由分别引 S5.5-02 设计、owners.tsv PuCfg 归属登记、SH-182 递归限制）+
  **`ck_type_text_impl` 方法化**（type_level 的「make them methods」；依赖 SH-182 P1
  `d50ccf354` 的 N_METHOD 前登记，lab 实证 5 个 `self->` 递归点 + 委托点改写）。
- 根因修复：`selfhost/check-all.sh` 硬门链在 g0 之后插入 `bash tools/check.sh g1`；
  `ci.yml` 治理段追加 `test/gates/sh193_g1_negative.sh`（组1 接线扫描、组2 注入
  未标签自由函数必红、组3 打标对照必绿——三组实测通过）。
- 附带清理（check-all 全量跑出的 28 批漏网）：`test/pkg/sh175_paths.ct` 5 处
  `ct_PkgShaNs::` → `PkgShaNs::`；stale goldens 重生成（34_loops/38_error_try/
  sh130 multi·single，diff 审=纯改名+定义重排）；p88 pin 188531→188533（方法化 +2）。
- 证据：g1 双门 `free_fn OK(129 tagged)/type_level OK`；p88 helpers 2/0、metrics 9/0；
  gate12 33/33+4/4；check-all ⟨待最终链值⟩；seed 两轮逐字节。
- 基线纪律：`ct-free-baseline.tsv`/`type-level-baseline.tsv` 保持 0 行，未用
  `--write-baseline` 掩盖。
