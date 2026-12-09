---
id: SH-145
title: "use Drop 宿主的 ADT 字段不级联（P-4 R3）"
status: verified
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.1"
---

# SH-145 · R3：`use Drop` 宿主的 ADT 字段漏 release

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §3.5。

## 现状

`struct Tree { J root; } use Drop` 生成的 `ct_Tree_Drop_drop` 为空体，
`root` 未 release；1 leak / 32 B。

## 修复要求

- `use Drop` 宿主的 owning ADT 字段生成 `ct_J_release(&_self->root)`；
- 带零值守卫；
- 覆盖嵌套 ADT、`Option`/`Result`、容器内 ADT 字段；
- 不改变已有 String/Box/Vec/Map 字段级联。

## 验收

- `delete t` 后 `leaks` 为 0；
- `p_lang27_cascade` 字段形状断言全绿；
- 负例：无 `use Drop` 不生成胶水；显式 `impl Drop` 不重复生成。

## 红证（DEV，2026-12-09）

`baseline: 55fa860a2`（SH-147 修复后、SH-145 修复前）。探针
`test/ast/sh145_adt_field_drop.sh` + 夹具
`test/ast/328_use_drop_adt_field`；基线由 seed 重建 `ct-ast`：

```console
$ sh test/ast/sh145_adt_field_drop.sh <baseline>/ct
FAIL sh145: direct ADT field releases through the ADT glue
  no 'ct_J_release(&_self->root);' in the glue
FAIL sh145: Option<J> instance glue releases its ADT payload
  no 'ct_J_release(&_self->value);' in the glue
FAIL sh145: program output differs
  -after tree live=0        +after tree live=1
  -after zero tree live=0   +after zero tree live=1
  -after grove live=0       +after grove live=2
  -after option live=0      +after option live=3
FAIL sh145: leaks --atExit found a leak
  Process: 2 leaks for 64 total leaked bytes.
  ROOT LEAK: <malloc in ct_str_alloc>
ok   sh145: nested use-Drop host recurses
ok   sh145: container of ADT keeps the LANG-27 element release
ok   sh145: negative: explicit impl Drop owns its body
ok   sh145: negative: no use Drop -> no glue
rc=1
```

`ct_Tree_Drop_drop` / `ct_Option_J_Drop_drop` 的体只有
`(void)_self;`：ADT 既不是内置容器、也不是 `uses_drop` struct，
字段分类把两者都跳过。

## 处置（DEV，2026-12-09）

`fixed` 主张：`use Drop` 宿主的字段分类增加第四类 —— **owning 用户
ADT（`enum`）by-value 字段**。它既不是内置容器（LANG-27），也不是
`uses_drop` struct（字段类型本身是 enum，不是 struct 行），而是有
自己的 `<ADT>_release` 对；胶水按该对写
`ct_<ADT>_release(&_self->f);`。分类仍是一处：容器优先、`uses_drop`
struct 次之、ADT 再次、都不匹配才留给显式 impl / 作者。

零值安全：零值 ADT（tag 0 / 零载荷）由 `_release` 的 tag 分派吸收，
容器字段由各自 `h == 0` 守卫吸收，与 `Option` / `Result` 的
“未使用载荷必须可安全 drop”契约一致；夹具的 `zero tree` 段验证
`delete` 不 abort。显式 `impl Drop` 仍在字段胶水之前整段跳过；
无 `use Drop` 的 struct 不生成任何胶水。

改动：`selfhost/ct-ast/emit/DeclWriter.h.ct`、`docs/language-spec.md`
（§4.56 字段胶水）；重生成 `bootstrap/ct-ast/DeclWriter.c/.h` 与
`bootstrap/MANIFEST.sha256`。

绿证：

```console
$ sh test/ast/sh145_adt_field_drop.sh .temp/build/ct-ast-v141
ok   sh145: direct ADT field releases through the ADT glue
ok   sh145: nested use-Drop host recurses
ok   sh145: Option<J> instance glue releases its ADT payload
ok   sh145: container of ADT keeps the LANG-27 element release
ok   sh145: negative: explicit impl Drop owns its body
ok   sh145: negative: no use Drop -> no glue
ok   sh145: behaviour: every delete ends at 0 live buffers (zero host included)
ok   sh145: leak check: leaks --atExit reports 0 leaked bytes
rc=0
$ sh test/ast/p_lang27_cascade.sh .temp/build/ct-ast-v141
OK p_lang27/cascade (glue shape, negative shapes, runtime, ASan/UBSan, leak check)
$ sh test/ast/p80_retain.sh .temp/build/ct-ast-v141
rc=0
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

夹具冒烟 324/324；`check-goldens-ast.sh` 33/33；语料发射哈希不变
（p85 manifest 无 diff）。

补充覆盖（2026-12-09，同一机制）：`Result<J,J>` 实例的字段胶水对
`value` 与 `err` **两个** ADT 载荷都写 `ct_J_release(...)`；`ok()` /
`err()` 工厂会零值化未用的另一侧，故两侧 release 都安全。夹具用
直接字段构造（`slot.ok = 1; slot.value = ...`）覆盖该形状。附带
观察到 `Result<T,E>::ok` 本身对 generic by-value 形参缺少入口
retain / 出口 release（一份引用泄漏，与本 issue 的字段级联无关，属
既有泛型实例参数问题），不在本 issue 范围内修，已在交付报告登记。
