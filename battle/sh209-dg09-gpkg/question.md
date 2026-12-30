---
id: sh209-dg09-gpkg
head: 0a09fd9b5
trigger: B-5
proposer: REQ
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh209-dg09-gpkg — DG-09 阶段 II 收口：g_pkg 另立 ABI D 迁走，还是接受 b=1 收口？

## 争点

SH-209 DG-09 阶段 II 已完成 76 条 (b) 迁移，`--class b` 130 → **1**。唯一剩下的是
`selfhost/ct-ast/pkg/PkgText.h.ct:101` 的 `pub struct Pkg g_pkg;`——**跨单元、非 static、暴露在头文件**。

- `docs/decisions/D-117.md` 与 `issues/selfhost/sh209-dg09-stage2.md` 明定：g_pkg 跨单元且触 ABI，
  **本卡不动，须另立 ABI 的 D**；`g_pkg` 被 `pkg/PkgLock.type.ct`、`pkg/PkgStore.type.ct` 等多处直接以 `&g_pkg` 使用。
- 现状：`b_mutable_defs=1`、`ns_stateful_types=5`、`--register` rows=1 diff=0；
  DG09-TOZERO 已交付（000a3d96b）；`DG09-CLOSE`（台账收尾 + SH-209 整卡 verified）被 dev-loop 派发后判为
  "待裁决阻塞"（0a09fd9b5）并退出——收口是否合法取决于本争点。

两个方案：

- **A 另立 ABI D 迁 g_pkg**：新开一份 decision（如 `D-129`），规定 g_pkg 的 ABI 影响与迁法
  （例如 `PkgTextNs::pkg()` 之类访问器 / 或把它收进既有宿主 get()-static），再做完迁移把 b 压到 0。
- **B 接受 b=1 收口**：在 D-117/阶段 II 卡把 g_pkg 登记为**明示例外**（跨单元+触 ABI，不迁），
  阶段 II 以 b=1 收口（`valid end state = b==1 with g_pkg exception`），随后 DG09-CLOSE 走台账收尾。

## 背景与触发

- 触发：B-5（dev-loop DG09-CLOSE 派发登记待裁决阻塞，`battle` 是 §7.8 的裁决机制）。
- 当前 HEAD：`0a09fd9b5`。
- 相关 Issue/CR：`issues/selfhost/sh209-dg09-stage2.md`（阶段 II 卡）、`docs/decisions/D-117.md`（DG-09 口径）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 方案与 D-117 既有口径的相容性（"g_pkg 另立 D"） | 文本对照 D-117 + 本 battle verdict |
| J-2 | 方案是否会带来 ABI/导出符号变化（g_pkg 是 pub，在头文件） | 检查生成的 .h / `nm` 或 `--emit-c` 产物 diff |
| J-3 | 方案的完成态是否可机械验证（`--class b` 值 / register diff / check-seed） | `python3 tools/check-dg09-scope.py --class b`、`--register` |
| J-4 | 代价与风险量化（工作量 / 回归面 / 是否阻塞后续队列） | claim/counter 里给出的量化 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
