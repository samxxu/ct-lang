# battle/lang73-segment1-free-functions 主张席（DEV）

## 立场

采 B：Driver/Diag 保持 `.h.ct`（含 Q1 已签收的 callback/ffi 顶层函数），段 1 只迁其余 11 个无顶层函数的单元；修订段 1 清单/计数与 readiness。不要为了段 1 改名擅自方法化/去掉 Q1 标签。

## E1 命令与原始输出

```console
$ grep -n 'drv_lir_body\|ct_driver_bind\|ct_driver_run' selfhost/ct-ast/cli/Driver.h.ct | head
130:static int drv_lir_body(...
1491:  emit::ct_emit_set_body_hook(drv_lir_body);
1578:pub void ct_driver_bind(...);
1580:void ct_driver_bind(...)
1592:pub int ct_driver_run(...);
1594:int ct_driver_run(...)
```

```console
$ grep -n 'diag_loc' selfhost/ct-ast/diag/Diag.h.ct | head
147:static void diag_loc(FILE *f, const struct Warn *w, int strict)
860: diag_loc(tf, w, self->strict);
```

## E2 锚点

- `issues/lang/lang-73-file-type-family.md:167` Q1 签收：111 条 callback/ffi 定义留在 `.h.ct`（行为 host）；**不利于己方**：段 1 就绪文档写 13/13 可机械改名，需修订。
- `docs/planning/lang73-segment1-readiness.md:5` §0: “13 个单元全部可机械改名”；§2 迁移工具拒绝同 base 冲突。
- `tools/p85_inventory.py` 已支持 `.type.ct` 扫描但段 1 未改名。

## E3 可证伪预测

若采 B，11 个无顶层函数单元 `.h.ct`→`.type.ct` 可过 check-seed/g1；Driver/Diag 继续 `.h.ct`，check-seed 不再因 `.type.ct cannot define a function` 失败。

## E4 代价量化

- A 要方法化 4 个带标签函数并改调用点，扩大 SH-209/SH-195 面积；Q1 已签收其留 `.h.ct`。
- B 只需修订段 1 清单（13→11）与 census 目标；Driver/Diag 留到 M1/B6/后续窗口。
- C 拆新 `.h.ct` 文件增加文件与命名成本，且不改变 callback/ffi 定义仍留 `.h.ct` 的事实。

## E5 对反对席最强论点的 steelman 回应

反对席会说段 1 已公开承诺 13 个机械改名且 .h.ct 归零。该承诺与 Q1 签收后的语义冲突；Q1 明说旧验收的 .h.ct 归零句待迁移设计重写。按更晚、已签收的 Q1 修订，段 1 不应为改名吞掉 callback/ffi 例外。
