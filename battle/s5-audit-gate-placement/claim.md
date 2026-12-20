# battle/s5-audit-gate-placement 主张席（DEV）

## 立场

采 A：source-audit 作为 `g1-source-audit` 逻辑挂 G1，但实际执行点放在 `selfhost/check-all.sh` 的 gate 8 之后（复用刚构建的 `CT_AST_KEEP` 生成 `ct-audit/v1` facts）；`tools/check.sh g1` 在 `CT_AST`/`CT_AUDIT_FACTS` 可用时也执行同一检查。不重复构建编译器，不新增门禁编号。

## E1 命令与原始输出

```console
$ grep -n 'check.sh g1\|run_gate "8\|CT_AST_KEEP=' selfhost/check-all.sh | head
49:( cd "$root0" && bash tools/check.sh g1 >/dev/null )
113:export CT_AST_KEEP="$tmpcc/ct-ast"
134:run_gate "8) AST compiler" bash selfhost/check-ast.sh
```

```console
$ grep -n 'g1\|source_audit' tools/check.sh | head
69:g1() {
75:  python3 "$root/tools/gates/free_fn_check.py" ...
```

## E2 锚点

- `selfhost/check-all.sh:49`：G1 在编译器构建前执行；**不利于己方**：D-074 要求规则挂 G1。
- `selfhost/check-all.sh:134`：gate 8 构建出 `CT_AST_KEEP`；此后才能生成全量 facts。
- `docs/decisions/D-074.md:27`：source_audit.py --diff；`:45`：source_audit.py 规则在外部读 JSON。

## E3 可证伪预测

若 A 成立，check-all 在 gate 8 后用 `CT_AST_KEEP` 生成 facts 并运行 source_audit，H 非 0 会阻断；不需要在 G1 前重新编译编译器；若 G1 缺事实，应明确失败/跳过说明而不静默绿。

## E4 代价量化

- G1 若自己构建编译器，会增加一次 ~48s 构建且与 gate8 重复；
- 在 gate8 后复用，只增加 facts 生成/审计时间（冷路径仍约 53s，缓存命中约 1.8s），但 H 结论可在同一 check-all 收口；
- 需要文档/门禁输出明确把该步骤标为 g1-source-audit。

## E5 对反对席最强论点的 steelman 回应

反对席强调 D-074 的 G1 归属。本席接受“归属 G1”的治理意图，但把执行点放在唯一持有编译器的 gate8 后，并让 G1 入口在编译器可用时调用同一检查；这是实现时序调整，不是取消 G1 阻断。
