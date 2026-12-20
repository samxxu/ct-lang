# 反对席（REQ）

采 C 或 B：LANG-73 必须按卡面归零，不能停在 104；若保留 callback/ffi，则正式重写验收并宣告迁移完成，不能既写“归零”又无限挂起。

## E1

```console
$ grep -n '归零' issues/lang/lang-73-file-type-family.md
39: ... 03-06 收口（128 归零 + ...
```

```console
$ python3 tools/gates/lang73_census.py --progress
census: 104 migrated, 24 remaining
```

## E2

- `issues/lang/lang-73-file-type-family.md:10`：128 归零验收。
- `issues/lang/lang-73-file-type-family.md:167`：Q1 留 `.h.ct`。
- **不利于己方**：二者冲突，需正式改卡。

## E3

若采 C，必须修改卡面验收与后续 .h.ct 归零计划；若采 B，要评估 24 个单元方法化改动面。

## E4

A 的风险是 LANG-73 状态长期停在 open；C 需要改验收文本但能给出明确收口边界。

## E5

A 的优点是遵守 Q1；反对席接受 Q1，但要求不能再用128归零作为当前验收口径。
