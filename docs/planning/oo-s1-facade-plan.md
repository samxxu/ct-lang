# S1-02 facade 删除计划（2026-12-12）

> 前提：S1-01 已交 6 const view + `graph_has_cycle`（`5eac6e567`）。
> 目标：删 6 个 `ct_Tmod*` facade，方法收回 `impl TModule`，724 个调用点迁 `host->method`。

## 1 现状

```text
ct_TmodTypes  138 调用
ct_TmodLinks  486 调用
ct_TmodStore   18 调用
ct_TmodBody    85 调用
ct_TmodInsts    9 调用
ct_TmodAdt     13 调用
合计          724
```

`check-oo-view`：`legacy_accessors=6 view_writes=141`（S1-02 前预期）。

## 2 每批固定步骤

1. 选一个 facade，列出其 `pub static` 方法；
2. 方法移入 `impl TModule`，首参 `struct TModule *m` 改为隐式 `self`；
3. 名字去掉 `tmod_` / `ct_Tmod` 前缀，按 type-spec 的 instance 名（`adt_view_add_*`、`body_*` 等）；
4. 调用点 `ct_TmodX::old(m, ...)` → `m->new(...)`；
5. 删除 `impl ct_TmodX`；
6. `check-oo-view` legacy 减一，`check-ast` 0 failed；
7. 独立提交，可单独 revert。

## 3 批次顺序（小到大）

| 批 | facade | 方法/调用 | 备注 |
| --- | --- | ---: | --- |
| B1 | `ct_TmodAdt` | 13 | 先做样板，验证 rename/调用点规则 |
| B2 | `ct_TmodInsts` | 9 | 与 Adt 相邻 |
| B3 | `ct_TmodStore` | 18 | 路径/文件表 |
| B4 | `ct_TmodBody` | 85 | 体池 |
| B5 | `ct_TmodTypes` | 138 | 类型池 |
| B6 | `ct_TmodLinks` | 486 | 最大，最后 |

顺序理由：先小批验证规则，再大批机械迁移；每批后 `check-ast` 必须绿，失败即停。

## 4 验收

```sh
python3 tools/check-oo-view.py --report
# legacy_accessors 6 -> 0；view_writes 141 -> 0（写穿在 S1-03）
bash selfhost/check-ast.sh    # 0 failed
git revert <batch>            # 其余 facade 不受影响
```

## 5 风险

- `tmod_*` 名字被 `LEGACY_DECL_RE` 统计；迁入 `impl TModule` 后必须改名，否则 legacy 仍非 0。
- `TModule::get()->m->...` 调用点需保持 `m` 非空；S1-03 前不删除 `g_tir`。
- 每批只动该 facade 的方法与调用点，不混入 141 写穿（S1-03 单独做）。
