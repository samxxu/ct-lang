---
id: SH-222
title: "emit-model 的三处缺陷：stdout 混流、字段可见性恒 unknown、跨单元类型归属错文件"
status: verified
area: selfhost
severity: P2
opened: 2026-12-17
confirmed-by: DEV（S0 spike，battle s0-audit-json-schema）
---

# SH-222 · `--emit-model` 的三处缺陷

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / `program` + `emit` 的 model 导出 |
| 严重度 | **P2**（S0/S1 的 SOURCE-AUDIT 依赖模型；缺陷会让 facts 错误或不可解析） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 fcd3ec454（②字段可见性）、4fc51c7a8（①stdout 混流、③跨单元归属）；REV 复核窗签收挂账。
| 窗口 | S0（12-22～23）开工前或其中处理 |
| 锚点 | `e79adf840` |
| 来源 | battle `s0-audit-json-schema` §12/§13/§15 |

## 现象

### 1. `--emit-model -` 输出不是合法 JSON（P1）

```console
$ ct build --emit-model - -I selfhost/ct-ast selfhost/ct-ast/main.ct
{
  "schema": "ct.model",
  ...
}
'cc' -std=c99 -I '.ctbuild' '.ctbuild/Vec.c' ...
```

模型与构建命令（`'cc' ...`）**都打到 stdout**，`json.load` 报
`Extra data: line 10 column 1`。

**写文件时正常**（`--emit-model <file>` → 合法 JSON，实测 `json.load` 通过）——
所以缺陷只在 `-` 通道。

### 2. 字段可见性恒为 `unknown`（P1，S1 的硬阻塞）

```ct
pub struct Widget { pub int shown; int hidden; }
```

```console
$ ct build --emit-model w.json probe.ct
fields: [{'name':'shown','visibility':'unknown'}, {'name':'hidden','visibility':'unknown'}]
```

`pub` 与私有都报 `unknown`——**模型没有采集字段可见性**。
F-44 正是「字段级可见性」，**模型答不了它**。S0 因此改为「模型 + 扫源码」。

### 3. 跨单元类型的来源位置归属到入口文件（P2）

构建 `main.ct`（import `lib/s.h.ct`）时，模型里出现 `lib_Conn`，
它的 `loc.file` 是 **`main.ct`**、`line` 是 main.ct 里 `int main` 那一行——
**实际声明在 `lib/s.h.ct:2`**。行号有时对（取自节点）、文件名错（取自当前单元）。

`loc.file` 错了会让审计把事实归到错误的文件——比没有位置更糟。

## 影响

| 事实 | S0/S1 能不能从模型拿 |
| --- | --- |
| struct / enum / function 名 | ✅ |
| 函数 visibility | 有字段，语义未核 |
| **字段可见性** | ❌ 恒 unknown |
| 跨单元类型的来源文件 | ❌ 错归属 |
| stdout 直接管道解析 | ❌ 混流 |

## 修法（未实施）

1. stdout 混流：`--emit-model -` 时不再往 stdout 打构建命令（或把命令改到 stderr）；
2. 字段可见性：导出 `is_pub`（`symbols/Field.type.ct` 已有该字段，注释「PH-73: only
   `pub` fields enter the public header」）；
3. 跨单元归属：model 节点的 `file` 应取自该节点所属单元的路径，而非当前 emit 的单元。

## 临时绕行（已实现在 `tools/ct_audit.py`）

- 用 `--emit-model <file>`（避开 stdout 混流）；
- 字段可见性由 `tools/field_visibility.py` 扫源码补齐；
- 跨单元归属：join 时按 struct 名 + 字段名匹配，不依赖 `loc.file`。

## 验收

1. `ct build --emit-model - <unit> | python3 -c 'import json,sys;json.load(sys.stdin)'` 通过；
2. `pub` 字段的 `visibility` 是 `pub`，私有的是 `private`（造一个混合 struct 验）；
3. 导入的 struct 的 `loc.file` 是它自己的文件；
4. 现有 S0 回归 `test/audit/ct_audit.sh` 仍绿（模型修好后它应能不再依赖扫描器）。

## 处置（DEV，2026-12-17）——第②条已修

**已修**：字段可见性现在由模型自己给出，不再恒为 `unknown`。

**改动**（两处，均非侵入）：

1. `emit/EntryWriter.h.ct:2068`——建 `LMP_MSTRUCT_FIELD` 行时把
   `struct_field_at(si,i)->is_pub` 写成 `t3` 槽的 `"pub"` / `"private"`；
2. `emit/EmitHeader.h.ct:542`——发 `visibility` 时读 `c->t3`（空时仍回落到 `unknown`）。

**验证**：

```ct
pub struct Widget { pub int shown; int hidden; }
```

```console
$ ct build --emit-model vis.json m.ct demo/p.h.ct
[('demo_Widget', [('shown','pub'), ('hidden','private')])]
```

**回归**：`test/model/run.sh` 里那条 `visibility == "unknown"` 的断言改为
`"private"`（夹具 `box.ct` 的字段全为私有）——它原本**把这个缺陷写成了契约**，
不改正就会被当成预期行为；`test/model` 12/12、`p74_model` OK、
`test/audit/ct_audit.sh` 3/3、`check-seed` 两轮逐字节。

**后果**：`tools/ct_audit.py` 不再必须依赖扫描器拿可见性；
`field_visibility.py` 仍保留（用于核对、且 S1 的 §**现状**可见性也要它）。

**未修**（本项目仍 open）：① `--emit-model -` 与 cc 命令混流；③ 跨单元类型的
`loc.file` 归到入口文件。

## 处置续（DEV，2026-12-17）——第①③条也修了

**① `--emit-model -` 混流**：在 `build/Module.h.ct` 的 5 处 cc 命令回显
（`printf("%s\n", cmd)` / `r->cmd`）前加了条件——当 `model_path == "-"` 时改打
`stderr`。

```console
$ ct build --emit-model - -I selfhost/ct-ast selfhost/ct-ast/main.ct | python3 -c 'import json,sys; print(list(json.load(sys.stdin)))'
['schema', 'schema_version', 'compiler', 'file', 'structs', 'enums', 'functions']
```

（`stderr` 仍会有 cc 行与 C 编译错误，标准输出是干净 JSON。）

**③ 跨单元类型归属错文件**：`Module::write_model` 在写之前按 `prog` 找到所属单元，
`EmitBoundaryCfg::set_path(units[wu].path)` 把 `env.path` 指到它——之前 `env.path`
停在「最后 emit 的单元」。

```console
$ # m.ct 导入 demo/p.h.ct，模型单元是 demo/p.h.ct
$ ct build --emit-model vis.json m.ct demo/p.h.ct
file: .temp/b/demo/p.h.ct
demo_Widget | struct.file: .temp/b/demo/p.h.ct
   shown pub .temp/b/demo/p.h.ct 3
   hidden private .temp/b/demo/p.h.ct 4
```

**三条都修完**；回归：`test/model` 12/12、`p74_model` OK、`test/audit/ct_audit.sh` 3/3、
`check-seed` 两轮逐字节、g0/g1/g6/g8 全绿；种子已重签。
**`tools/ct_audit.py` 现在可以只用模型**（扫描器降为核对工具，仍保留）。
