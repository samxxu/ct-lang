# battle/s5-audit-gate-placement 反对席（REQ）

## 立场

D-074 明确要求 source-audit 挂 G1；把执行点移到 check-all/gate8 后会让 governance job 的 G1 看不到 H 门禁。若要满足 D-074，G1 必须能自行拿到 facts/编译器，或将 D-074 改写为新的执行时序。

## E1 命令与原始输出

```console
$ grep -n 'g1-source-audit\|source_audit.py' docs/decisions/D-074.md
27:5. source_audit.py --diff
45:- source_audit.py:
```

```console
$ grep -n 'check.sh g1' .github/workflows/ci.yml
37: governance gates G1 G2 G4 G5 G6 G7 G9 + OO subsection
```

## E2 锚点

- `docs/decisions/D-074.md:27`：G1 需要 source_audit.py --diff；**不利于己方**：D-074 的“G1”归属不能由 check-all 取代其治理含义。
- `selfhost/check-all.sh:49`：G1 先于 gate8；`selfhost/check-all.sh:134`：gate8 才构建编译器。
- `tools/ct_audit_all.py`：facts 需要编译器/model，不能凭空产生。

## E3 可证伪预测

若坚持 G1 执行而无编译器/facts，CI governance 会被 false-red 或静默绿；若把执行点搬到 check-all，则 governance job 的 G1 报告不再覆盖 source audit。

## E4 代价量化

- 方案 B（G1 内构建/获取编译器）：成本约 48s 重复构建或需增加编译器安装/缓存；
- 方案 A（check-all gate8 后）：治理 job 的 G1 覆盖减少，需要明确记录；
- 方案 C（缓存 facts）：需要 CI 缓存与失效机制，否则会有陈旧 facts。

## E5 对主张席最强论点的 steelman 回应

主张席指出现有时序下 G1 无编译器，这是硬事实；反对席接受这一点，但认为应明确改 D-074 或补 G1 的 facts 获取路径，而不是只把执行点挪走。
