# SH-156 · 普通局部 struct 的 owning 字段不释放（即使 `use Drop`）

| 项 | 值 |
| --- | --- |
| 模块 | semantics / emit / ownership |
| 严重度 | P1 |
| 状态 | **verified** |
| 窗口 | **F1：12-11～12-13；目标 v1.7.1** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Claude/Antigravity 源码审计](../reviews/2026-12-11-antigravity-source-audit-evaluation.md) |

## 现象

```ct
struct Person {
    String name;
} use Drop;

int main() {
    String n = <heap String>;
    Person p = {0};
    p.name = n;
    return 0;
}
```

`v1.7.0` 生成 C：

```c
void ct_Person_Drop_drop(void *self) {
    struct Person *_self = self;
    (void)_self;                 /* 没有释放 name */
}

int main(void) {
    struct Person p = {0};
    { String _ct_sold0 = p.name;
      p.name = ct_String_retain(&n);
      ct_String_release(&_ct_sold0); }
    ct_String_release(&n);       /* p.name 仍持有 +1 */
    return 0;                    /* 没有 ct_Person_Drop_drop(&p) */
}
```

## 影响

- 普通局部 struct 的 owning 字段泄漏；
- 即使写 `use Drop` 也不释放；
- 字段赋值已 retain，局部释放后 refs 不归零；
- 泄漏检查器没有警告；
- 所有“struct 持有 String/Vec/owning ADT”的局部都可能中招。

## 根因方向

1. `Drop` body 未生成字段 release；
2. 局部变量的 auto-drop 未登记/未发射；
3. `use Drop` 只生成空壳，未接入 cleanup 计划。

## 验收

- 上述 heap String 夹具 `leaks`/ASan 为 0；
- `use Drop` 的 struct 在 scope exit 调用 `ct_<Type>_Drop_drop`；
- Drop body 释放每个 owning 字段；
- 嵌套 struct/Vec/Map/Result 字段正例；
- 错误路径/return/提前退出不 double-free；
- 不改变 C ABI/布局；
- 红证 + 修复后 goldens/seed/check-all 绿。

## 关联

- 与 [TEST-35](../testing/test35-result-release-asymmetry.md) 同属 cleanup 计划缺口，但本条是 **struct 字段 drop**，优先级更高。

## 红证（DEV，2026-12-11）

`baseline: b13e62f73`（v1.7.0 HEAD；红提交 `909d8f5d6` 的父提交）。
探针 `test/ast/sh156_struct_value_drop.sh` + 夹具
`test/ast/329_struct_value_drop`；用基线 seed 重建的 `ct-ast` 运行：

```console
$ sh test/ast/sh156_struct_value_drop.sh <baseline>/ct
ok   sh156: Person's String field is released by the glue
ok   sh156: Holder's Vec field is released by the glue
ok   sh156: Holder's nested use-Drop field is cascaded
ok   sh156: Holder's Result field is cascaded
FAIL sh156: scope exit: no ct_Person_Drop_drop(&p) after the local's block
FAIL sh156: scope exit: no ct_Holder_Drop_drop(&h) after the local's block
FAIL sh156: program output differs (live counter not 0 on an exit path)
  person after=1
  result after=1
  holder after=4
  holder early rc=1 live=7
  holder normal rc=0 live=10
  made after=11
  error ok=0 err=boom live=12
  loop n=2 live=15
exit=1
```

说明：字段胶体本身在 v1.7.0 已由 SH-145 生成（`ct_Person_Drop_drop` /
`ct_Holder_Drop_drop` 非空）；缺口是普通局部从未登记为 owning 局部，
出口/返回/错误边不调用胶体。`leaks(1)` 对仍被死栈槽指向的缓冲区会假阴性，
因此红证以 `ct_str_live_count()` 为确定性证据，不把“leak 检查器没报”当修好。

## 处置（DEV，2026-12-11）

`fixed` 主张，实现提交 `148599b9e`（基于红提交 `909d8f5d6`）：

- AST 所有权规划器把 by-value `use Drop` 用户 struct 登记为 owning 局部；
  作用域出口、提前 `return`、`break` / `continue`、`case` / `match` 出口发
  `ct_<S>_Drop_drop(&local)`（栈存储，不 `free`）；字段按声明顺序由既有
  Drop 胶体级联 `String` / `Vec` / 嵌套 `use Drop` struct / `Result`。
- `String` / `U16String` / `Vec` / `Map` / `Box` / `Option` / `Result` 的既有
  `release` 协议优先，不重复释放。
- `?` 错误边先物化返回的 `Result`（错误载荷已 retain）再发 host Drop；
  操作数是宿主字段这一浅拷贝形态时保守保留宿主（泄漏优先于 UAF /
  double free），并在该形态跳过重复的载荷 release。
- LIR 句柄表没有 `<S>_Drop_drop(&x)` 形状，`use Drop` 值局部整函数回落
  AST writer（与 LANG-43/44 同一机制）；不改 C ABI / 布局 / 用户语法。
- 测试：`test/ast/329_struct_value_drop` 覆盖 `Person{String}`、
  `Holder{String,Vec,Inner,Result}`、提前 return、`?` 错误边、
  `break`/`continue`、按值返回的 move、`?` 字段浅拷贝负例；12 项断言，
  `ct_str_live_count()` 逐项 0，ASan clean。

绿证（`CTC_VERSION 1.7.1`，seed 重钉后）：

```console
$ sh test/ast/sh156_struct_value_drop.sh <ct-ast>
ok   sh156: Person's String field is released by the glue
...
ok   sh156: behaviour: live count is 0 after scope, early return, ? error and loop jumps
ok   sh156: ASan: clean (no double free / UAF)
OK sh156 (field glue, local auto-drop, move, zero live, ASan)
```

门禁：`check-all` 10、seed 两轮逐字节、goldens 33/33、pkg、security、
`check-sanitizers`、`check-docs`、`g0/g1/g2/g4/g5/g6/g8/g9` 见交付报告
（`v1.7.1` 提交）。未 push、未打 tag。
