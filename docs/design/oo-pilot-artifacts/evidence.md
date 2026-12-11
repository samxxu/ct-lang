# OO 试点证据摘要（2026-12-11）

## 已确认

### ExprCallCheck 完整编译

- 临时完整仓：`/tmp/ct-oo-build`
- 改动：`exprcallcheck.patch`
- 变更统计：`diff.stat`
- 命令：`bash selfhost/check-ast.sh`
- 结果：

```text
== summary: 1887 passed, 0 failed, 7 skipped ==
```

- 唯一基线变化：生成 C 体积 `188974`（原文档 `189090`），已在临时副本更新 `docs/history/p88_metrics.md`。
- 完整日志：`/tmp/oo-pilot/build3.log`

### 结构检查

```sh
python3 docs/design/oo-pilot-artifacts/check_oo.py
```

```text
PASS CallTemps
PASS ExprCallCheck
NEG-PASS CallTemps-bad expected failure
NEG-PASS ExprCallCheck-bad expected failure
```

### 命名扫描

```sh
python3 docs/design/oo-pilot-artifacts/check_names.py
```

原型扫描：`357` 个源类型命名违规。  
这是 baseline，不是“已清零”；尚未接入 `check-all`。

## 未确认 / 未完成

- `CallTemps` 只有结构试点，未做 parser-owned 所有权改造，109 个消费端未改；
- `LowerSession` 只有 DDR，无代码改动；
- 命名门禁未接 CI；
- 试点代码未进入仓内源码，只有 `docs/design/oo-pilot-artifacts/` 副本；
- 没有 Git 提交。
