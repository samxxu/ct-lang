# S5.5-02 `#c-name` emitter 映射：battle 裁定（A）

- 日期：2026-12-13
- 触发：S5.5-02 两次 emitter 局部补丁失败（定义改名、前置/引用未改）
- 裁定：**方案 A（类型表级 c_name）**；否决 B（parse-time 主名替换，需改冻结
  `oo-naming-abi.md` §2.1）
- 约束：source name 保持语义身份；`#c-name` 只做 print-time C spelling；S6 在
  S5.5 收口前不动

## 执行清单（3 轮）

1. 范围冻结：仅非泛型 `struct`；`#c-name` 用于泛型模板/typedef 别名 → 硬错；
   union/ADT/enum 延后；S5.5-02 以单 unit 验收。
2. 数据模型：`StructDef` 增加一个 `const char *cname`（`name` 之后），
   `add_struct` 置 0；不新增 TypeRow 字段/方法（SH-182）。
3. Parser：`ParseSupport` 增加 0 字段 `ct_PsCnameNs`（Parser 不能 import
   ParseUnit），预扫描/查找走它；`parse_record_def` 在 forward-decl 分支前写
   `sd->cname`。
4. 单一映射缝：`ct_EmitName::struct_tag` + `type_spelling`：整 token 匹配，
   保留 `*`/数组/`(*)`/qualifiers，绕过 `#ct-raw`，未命中返回原指针。
5. 接线：定义（DeclWriter 603/608）、前置（EmitHeader 438）、引用
   （EmitWriters 2943-2969）、offsetof/临时、方法接收者（DeclWriter
   458/1407/1740/1532）；export_join 前缀冻结。
6. LIR 同改（LirPrint 1607/1935/2268 + EmitHeader write_param/write_sig）。
7. 先红后绿：扩展 `test/ast/s55_cname.ct`（含方法接收者），`s55_cname.sh`
   grep `struct ct_s55_foo {`、`struct ct_s55_foo f;`、`struct ct_s55_foo *self`、
   零 `struct S55Foo`；无指令回归 + 泛型负例；接入 `selfhost/check-ast.sh`。
8. 绿后 gen-seed + check-seed 两轮逐字节；p88/MANIFEST 按实测重钉；
   check-ast/check-warnings。
9. 已知缺口（S5.5-03 处理）：跨 unit consumer 无 StructDef 行时仍打印源名
   （lib::S55Foo）；符号前缀暂不 follow c_name。
10. S5.5-03：ABI baseline 冻结；S6 仍 blocked 至 S5.5 收口。

## 风险

- 冻结规范：B 需改 §2.1，A 不需要；
- seed 失效：StructDef 加字段必须重钉；
- 40 分钟/次门禁：单一映射缝降低失败点；
- 泛型：模板上 `#c-name` 必须硬错，实例行保持源名身份；
- 测试接入：`s55_cname.sh` 当前无人调用，必须挂 `check-ast`；
- ABI：S5.5-02 不改符号前缀，follow c_name 留 S5.5-03/S6。

## 验收

```sh
bash test/ast/s55_cname.sh <ct-ast>
bash selfhost/gen-seed.sh && bash selfhost/check-seed.sh
bash selfhost/check-ast.sh && bash selfhost/check-warnings.sh
```
