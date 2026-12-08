---
id: SH-141
title: "hoist_scan 的 chain 在 ct_internf 失败时泄漏"
status: verified
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: REVIEW-bootstrap-c-2026-12-05
window: "v1.3.8 资源路径修复合集"
---

# SH-141 · `hoist_scan` 的 `chain` 泄漏

## 来源

[2026-12-05 bootstrap C 质量评审](../../docs/reviews/2026-12-05-bootstrap-c-quality-review.md)
P1-4；[2026-12-08 复核](../../docs/reviews/2026-12-08-bootstrap-c-quality-disposition.md)。

## 现状

`selfhost/ct-ast/emit/EmitWriters.h.ct:1035-1073`：

- `chain` 由 `realloc` 增长；
- `ensure_hoist_capacity` 失败路径有 `free(chain)`；
- 但 `ct_internf` 返回空时直接 `return self->fail("out of memory")`，
  没有 `free(chain)`。

## 影响

只在 OOM 路径触发；生成器应保持错误路径干净，避免掩盖真实内存问题。

## 修复要求

- `ct_internf` 失败前释放 `chain`；
- 退出路径与现有 `ensure_hoist_capacity` 失败路径一致；
- 不改变正常 hoist 输出。

## 验收

- OOM/注入路径无 `chain` 泄漏；
- 既有 goldens/逐字节输出不变；
- 不直接改 `bootstrap/**`。

## 红证（DEV，2026-12-08）

`baseline: 5b81e0a0d`（SH-138 修复后、SH-141 修复前）。

`ct_internf` 失败是 OOM 路径，没有可移植注入；探针
`test/ast/sh141_hoist_chain_oom.sh` 静态断言 `ct_internf` 空返回分支
必须在返回前 `free(chain)`：

```console
$ sh test/ast/sh141_hoist_chain_oom.sh
FAIL sh141: hoist_scan leaks chain when ct_internf fails
  - the ct_internf null check is not a block; no cleanup is possible before the return
rc=1
```

## 处置（DEV，2026-12-08）

`fixed` 主张：`hoist_scan` 的 `ct_internf("_ct_tmp%d")` 空返回分支在返回
前 `free(chain)`，与 `ensure_hoist_capacity` 失败、成功路径一致。正常
hoist 输出与临时名编号不变。

改动：`selfhost/ct-ast/emit/EmitWriters.h.ct`；重生成
`bootstrap/ct-ast/EmitWriters.c` 与 `bootstrap/MANIFEST.sha256`。

绿证：

```console
$ sh test/ast/sh141_hoist_chain_oom.sh
ok   sh141: hoist_scan frees chain on the ct_internf failure path
rc=0
$ bash selfhost/check-goldens-ast.sh .temp/build/ct-ast-sh141-wrap
check-goldens-ast: 33/33
check-emit-goldens: 4/4
$ bash selfhost/check-seed.sh
check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

同一探针用修前源码（`SH141_SRC` 指向 `5b81e0a0d` 的 `EmitWriters.h.ct`）
仍红，红/绿对应同一断言。
