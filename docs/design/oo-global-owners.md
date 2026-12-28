# S5-02 `g_*` owner 表（only-down）

- 日期：2026-12-13
- 范围：`selfhost/ct-ast` 文件级 `g_*` 静态
- 表：[oo-global-owners.tsv](oo-global-owners.tsv)
- 口径：每个 `g_*` 行有唯一 owner；owner 取自 type-spec 的 host/session/
  type_with_static 行；5 个新增/未收录项按 S5-02 手工归属（`g_lir_range_k`
  →`ct_LirPrinter`、`g_lver1_state`→`ct_LverNs1`、
  `g_lver2_view`→`ct_LverNs2`、`g_lwhost1_state`→`ct_LwHostNs1`、
  `g_lwhost2_view`→`ct_LwHostNs2`）。
- 计数：**147 个唯一 `g_*`（155 处定义）**；SH-209 DG-09 片逐片删行（首/二/三/四/五片已删 `g_strpool`/`g_scratch`/`g_abi_rows`+`g_abi_n`/`g_lir_range_k`/`g_slice_used`，本片删 `g_deny_deprecated`——`Diag.h.ct` 自 S5-02 起的唯一手工归属项）；冻结卡的“140”为旧值；宽口径（含 `*g_` 与大写段）实测 147，S5.5 REV 修正了 S5-02 的窄扫漏项
  的旧值，本表按 only-down 记录当前值，不再补到 140。
- 复核：`bash test/check-global-owners.sh`（行数=唯一 g_* 数、owner 非空且唯一）。
- 命名口径：owner 列用**当前 source 名**；type-spec 的 owner 列是目标名（如
  `g_agg`→`ct_StmtAgg`/目标 `StmtAgg`、`g_lir_range_k`→`ct_LirPrinter`/目标
  `LirPrinter`）。S7 目标对齐时同步这两行，避免非 owner 门禁误判。
