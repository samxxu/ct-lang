# 主张席（DEV）

采 A：迁移不宣称收口；24 个 callback/ffi `.h.ct` 按 Q1 保留，LANG-73 收口挂起，交接 M1/B6。

## E1

```console
$ python3 tools/gates/lang73_census.py --progress
census: 104 migrated, 24 remaining
```

```console
$ git show --stat 94e648ba7 | head
feat(lang73): 段3迁移60个无顶层函数单元到 .type.ct
```

## E2

- `issues/lang/lang-73-file-type-family.md:167`：callback/ffi 定义留 `.h.ct`。
- `docs/planning/lang73-segment3-readiness.md:4`：剩余 14 个（段3）含顶层函数。
- `docs/planning/lang73-segment2-readiness.md:64`：剩余 8 个（段2）。
- **不利于己方**：LANG-73 卡面目标仍写 128 归零。

## E3

若采 A，census 应稳定在 24；M1/B6 接手后再归零。

## E4

A 不扩大范围；B 要方法化111条且可能改入口；C 需要重写卡面验收但状态边界更清晰。

## E5

C 的优点是状态明确，但会把尚未完成的函数迁移写成收口；A 的代价是 LANG-73 长期停在部分完成，需在卡面明示。
