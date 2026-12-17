# S1a 全量事实导出（draft）— 实现记录

- 日期：2026-12-18
- 状态：**S1a 草稿已实现**；S1 未完成（S1a 完成后仍需 S1b 的 D-070 剩余字段）
- 裁定：`battle/s1-facts-scope`（v1 验收对象不缩）、`battle/s1a-early-start`
  （12-18 起可提前开工，REV/REQ 的 P1 一插队就让位）
- 入口：`ct build --emit-c --emit-model-all <file> -o <dir> -I selfhost/ct-ast --ns-root selfhost/ct-ast <all units>`（S1a 先用编译器侧路径，不新增第二 parser）

## 输出（draft）

顶层：

```json
{"schema":"ct-audit/v1","schema_version":0,"draft":true,
 "compiler":"ct v1.8.2",
 "coverage":{"missing":["globals","nodes","imports","locals","calls","features"]},
 "units":[]}
```

`units[]` 覆盖构建中加载的、路径在 `selfhost/ct-ast/**` 且非 `.m.ct` 的单元；
每单元含 `path` / `kind`（`ct`|`hct`）/ `namespace` / `types` / `functions`：

- `types`：struct / union / enum（字段名、类型、可见性、`loc.file/line/col`）；
- `functions`：`name` / `cname` / `visibility` / `returns` / `file` / `line` /
  `params[].type`。

## 全量跑法的实测（2026-12-18，`.temp/k2/ct`）

- 单传 `main.ct`：**127** 个已加载单元（不包含 4 个未被 main 导入的 `.h.ct`）；
- 把全部 131 个 `.ct`/`.h.ct` 作为输入 + `--emit-c`：**131/131 单元**，
  **527 types、182 functions**；4 个孤立单元（NodeRef、Limits、SourceFile、
  LineIndex）也在内；
- 全量耗时：**47.8s**（`real 0m47.800s`）——**远未达到 D-069 的 <5s**；
  这是 S1a 的性能基线，S1 报告必须如实记录并给优化项；
- 失败面：不存在的输入 → 非零退出，且**不写入 audit 文档**（`ct_audit_all.sh`
  的第二个用例）。

## 已知缺口（S1b / 后续 minor）

- `globals` / `nodes` / `imports` / `locals` / `calls` / `features`：S1b 补；
- `types` 目前只有 struct / union / enum；ADT / trait / interface、`methods[]`、
  `variants[]` 尚未导出；
- `functions` 目前只有自由函数；没有 `qualified` / `kind` / 参数名 / `body_span` /
  `calls` / `locals` / `has_goto` / `returns` / `annotations`；
- 函数按单元的 `fn_start..fn_end` 区间取；
- 4 个孤立单元需要把“全部源文件”作为输入，尚无 `ct audit --json --root` 包装；
- 性能：47.8s vs D-069 的 <5s。

## 回归

- `sh test/audit/ct_audit.sh <ct>`：3/3（普通 `--emit-model` 行为不变）；
- `sh test/audit/ct_audit_all.sh <ct>`：2/2（draft schema + 缺输入不写半截）；
- `check-seed`：128 .c + 130 .h，两轮逐字节；
- AST goldens 33/33、emit goldens 4/4、codegen quality OK。

## 验证（2026-12-18，实现提交 `64f6fd103`）

- `selfhost/check-all.sh` → **check-all: OK (15 hard gates green)**；
- `selfhost/check-seed.sh` → OK（128 .c + 130 .h，两轮逐字节）；
- `tools/check.sh g0/g1/g6/g8`、`check-docs`、`type_cap_report --check`、
  `libc_ratchet_check` 全绿。
