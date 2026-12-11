# 逐类型重构主契约（2026-12-11）

> 唯一主表：[type-spec.tsv](oo-type-spec.tsv)。  
> 555 行：**551 个真实类型 + 4 个扫描幽灵**（`drop-phantom-row`）。没有行外类型。

## 1 列定义

| 列 | 含义 |
| --- | --- |
| `type` | 当前源类型名 |
| `kind_before` | 当前 kind |
| `kind_after` | 目标 kind |
| `file` | 定义/所在文件 |
| `target` | 目标**源**类型名；PascalCase，不得以 `ct_` 开头 |
| `c_name` | 生成 C 的 ABI 名；与源名解耦 |
| `action` | 唯一动作 |
| `owner` | 状态 owner |
| `fields` | 精确字段声明 |
| `globals` | 精确全局声明 |
| `static_methods` | 保留 static 的方法 |
| `instance_methods` | 必须成为实例的方法 |
| `get_storage` | 单例/生命周期/存储；C 名见 `c_name` |
| `delete` | 删除项 |
| `callsites` | 调用点 |
| `acceptance` | 可测试验收 |
| `review_note` | 纠错/例外说明 |
| `naming` | `ok` / `rename` / `drop` |
| `pattern` | `host-facade` / `view` / `-` |
| `ddr` | DDR 路径；排除行为 `-` |
| `ddr_signed` | `ARCH YYYY-MM-DD`；排除行为 `-` |

## 2 动作

- `host-instance`：host 吸收 facade，补实例方法；
- `merge-host-facade`：删除 facade，方法并入 host；
- `singleton-instance`：真正的进程/会话单例；
- `pure-namespace`：无状态 helper，保留 static；
- `keep-row` / `reclassify-row`：数据记录，不对象化；
- `keep-instance` / `keep-factory`：保持；
- `drop-phantom-row`：扫描幽灵，不迁移。

## 3 随机抽查示例：TModule

表行：

- `TModule`：`host-instance`；
- `ct_TmodTypes` / `ct_TmodLinks` / `ct_TmodStore` / `ct_TmodBody` / `ct_TmodInsts` / `ct_TmodAdt`：`merge-host-facade`。

`TModule`：

```text
source: TModule
c_name: TModule
fields: pools/body/adt/files/graph/stats
get: static struct TModule *get() -> &g_tir
instance: 43 methods
static pure: tir_reserve, tir_free_param, tir_type_kind, tmod_spelling_free
accessors: stats_view/files_view/pools_view/body_view/adt_view/graph_view
delete: 6 ct_Tmod* facades
callsites: 729 ct_Tmod refs + 4 TModule::get calls
```

`ct_TmodTypes`：

```text
4 pure static: tir_reserve, tir_free_param, tir_type_kind, tmod_spelling_free
5 instance: tir_type_intern, tmod_type, tmod_type_void, tmod_cspell, tmod_has_free_param
delete: ct_TmodTypes
```

## 3.1 target 规则

- `target` 是源类型名，不能是 `ct_*`；
- C 名由 emitter 生成，只出现在 `get_storage`、`acceptance` 的 C 侧说明；
- 现有表已将 273 个 `ct_*` target 改为 PascalCase；
- 示例：`ct_CheckOpts` → target `CheckOpts`，C 名仍是 `ct_CheckOpts`。

## 4 校验

```sh
awk -F'\t' 'NF!=18{print NR,NF}' docs/design/oo-type-spec.tsv
cut -f1 docs/design/oo-type-spec.tsv | sort | uniq -d
```

- 18 列；
- 555 个唯一类型；
- 无 `TBD`；
- 每个 facade 行有 host；
- 每个 host 行有 merged methods。

## 5 与试点的关系

- `ExprCallCheck`：已按本表完整编译；
- `TModule`：A+ 已定（6 个 const view、141 写穿归零、`graph_has_cycle`、48 方法）；迁移未 green；
- `CallTemps`：本表是 object，parser-owned 所有权未完成；
- 其余 facade：本表已定，未编译。

本表是重构派工的唯一入口；`files.md`、`type-actions.tsv` 只作索引。
