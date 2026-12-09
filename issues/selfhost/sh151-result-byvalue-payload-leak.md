---
id: SH-151
title: "Result<T,E>::ok/err 的 by-value 泛型载荷缺入口 retain/出口 release"
status: verified
area: selfhost
severity: P1
opened: 2026-12-09
confirmed-by: v1.4.1-P4-audit
---

# SH-151 · Result by-value 泛型载荷所有权缺口

## 现象

`Result<Vec<int>, int>::ok(v)` 把局部 `Vec` 按值传入 static 方法，生成物没有入口 retain 副本 / 出口 release，`v` 的容器在 Result 释放后泄漏。

复现（`ct v1.4.1`，macOS）：

```ct
int main(void) {
    Vec<int> v; v.h = 0; v.push(1); v.push(2);
    Result<Vec<int>, int> r = Result<Vec<int>, int>::ok(v);
    return r.is_ok() ? 0 : 1;
}
```

```text
$ leaks --atExit -- ./result_leak2
Process: 2 leaks for 64 total leaked bytes.
STACK OF 1 INSTANCE OF 'ROOT LEAK: <malloc in ct_Vec_int_push>'
```

## 根因

`Result.OK(T v)` / `err(E e)` 的泛型 by-value 形参只生成 C 形参拷贝，没有像普通方法参数那样经 OwnershipPlanner 的 entry retain / exit release 路径。

## 验收

- 上述 repro `leaks` = 0，ASan/UBSan 干净；
- `Result<String,int>`、`Result<Vec<int>,int>`、`Result<ADT,int>` 正例；
- 零值/错误分支/`?` 传播无泄漏；
- 不改变合法程序生成 C 的可见语义；check-all/seed/goldens 绿。

## 窗口

v1.4.2 PATCH（v1.4.1 收口审计发现的真实代码缺陷）。

## 红证（DEV，2026-12-09）

`baseline: 0aff40a2d5c3df5e44deaa7d19c8958da018af9e`（v1.4.1；SH-151 测试提交的父提交）。
完整原始输出见 [test/ast/330_result_byvalue/red.log](../../test/ast/330_result_byvalue/red.log)。

```console
$ sh test/ast/sh151_result_byvalue.sh .temp/build/ct-ast-base
FAIL sh151: shape: Vec ok retains its payload at entry
  no 'ct_Vec_int_retain(&v)' in the ct_Result_Vec__int_int_ok body
...（ok / err x Vec / String / ADT 共 10 条 shape 全红；caller 2 条全红；
    behaviour 差异；leaks 红）
$ leaks --atExit -- .temp/red151/issue
Process: 2 leaks for 64 total leaked bytes.
rc=1
```

基线生成物：`ct_Result_*_ok` / `_err` 的体只有 C 形参拷贝与显式 payload
retain，没有入口 retain / 出口 release；调用方局部 `Vec` 无作用域释放；
临时实参 0 个 `_ct_argtmpN`。

## 处置（DEV，2026-12-09）

`fixed` 主张：`Result<T,E>::ok/err`（以及 `Box<T>::of` 等
`Type<Args>::name(...)` 静态泛型工厂）的 by-value owning 形参按普通方法的
所有权协议走入口 retain / 出口 release；四类载荷的 `ok` / `err`、零值、
错误分支与 `?` 传播都不再泄漏，`set_ok` 的 move 形态不变。

改动（一处机制、三处接线）：

- `semantics/OwnershipPlanner.h.ct`：`sb_push_params` 增加实例替换位。静态
  泛型实例的形参先用 `sb_norm_text`（内部 `emit_gsub_type_text`）把 `T`
  换成实例化类型，再把 String / owning ADT / 容器 / Box / Option / Result
  登记为 owning 行：入口 `retain`、出口 `release`。非静态实例方法仍传 0，
  `set_ok` / `set_err` 的 move 形态不受影响。
- `emit/ShellWriter.h.ct`：静态泛型方法实例按替换后的形参调用
  `sb_push_params(..., 1)`；普通方法 / 自由函数保持 0。
- `grammar/Expr.h.ct`：`Type<Args>::name(...)` 调用接入与实例方法相同的
  owning 实参重写（`bind_outconv_rewrite` 新增 `inst_cont` 位）；纯表达式
  实参物化为 `_ct_argtmpN`，返回临时类型解析成实例 C tag，`?` / `return`
  路径保持同一套行。新判定复用 `anns[]` 的 bit 8，不新增 C 风格数组
  （`dogfood_metrics --check` 通过）。
- `emit/EmitWriters.h.ct`：静态泛型调用的 owning 实参不再按“转手”清掉
  调用方的 auto-drop 行；`return Type<Args>::factory(local)` 不再被“调用
  可能存储”的保守规则误判为转手。
- `docs/language-spec.md` §4.11.2 / LANG-44 同步该协议。
- `bootstrap/ct-ast` + `bootstrap/MANIFEST.sha256` 按新编译器再生。

绿证：

```console
$ sh test/ast/sh151_result_byvalue.sh .temp/build/ct-ast-v142
ok   sh151: shape: Vec ok retains its payload at entry
ok   sh151: shape: Vec ok releases its payload at exit
ok   sh151: shape: String ok retains its payload at entry
ok   sh151: shape: String ok releases its payload at exit
ok   sh151: shape: ADT ok retains its payload at entry
ok   sh151: shape: ADT ok releases its payload at exit
ok   sh151: shape: ADT err retains its payload at entry
ok   sh151: shape: ADT err releases its payload at exit
ok   sh151: shape: Vec err retains its payload at entry
ok   sh151: shape: Vec err releases its payload at exit
ok   sh151: caller: a local Vec actual keeps its scope release
ok   sh151: caller: fresh owning actuals get an _ct_argtmp and are released (9 decls / 3 releases)
ok   sh151: move: set_ok keeps the move shape (no entry retain / exit release)
ok   sh151: behaviour: the reference-count trace matches
ok   sh151: leak check: leaks --atExit reports 0 leaked bytes
ok   sh151: sanitizer: ASan/UBSan report nothing
OK sh151 (Result by-value payload ownership, four payloads, leak / sanitizer)

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh .temp/build/ct-ast-v142
check-goldens-ast: 33/33

$ bash test/ast/p88_metrics.sh .temp/build/ct-ast-v142
p88metrics: 9 passed, 0 failed

$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (717 checks, no sanitizer report)

$ bash selfhost/check-all.sh        # CT_C_BOUNDARY=allow
check-all: OK (10 hard gates green)
```

`Result<Vec<int>,int>` / `Result<int,Vec<int>>` / `Result<String,int>` /
`Result<int,String>` / `Result<J,J>` 的 `ok` 与 `err` 覆盖率计数在
`test/ast/330_result_byvalue/prog.expected.out` 逐行钉住；临时实参
（`"x".to_string()`、`J.JStr(...)`）走 `_ct_argtmpN` 并在调用后释放；
`set_ok` 负例断言它仍是 move（无入口 retain / 出口 release）。

## 未完成 / 边界

- **`Vec` 载荷的 `?` 绑定**（`Vec<T> got = r?;`）仍走 LANG-44“裸句柄拷贝
  不登记 owning”的保守路径：`?` 的 payload 临时 `_ct_vN` 没有 planner 行，
  `got` 因 `N_VAR` 初始化被当作别名，二者都不释放，基线同样漏一份引用。
  这不是 SH-151 引入的（`ok/err` 修复后 carrier 本身有正确引用），本轮
  未改 LANG-44 的别名保守策略；需要另立 issue。`?` 的绿证用 String / ADT
  载荷（`chain_str` / `chain_adt`）覆盖，`Result<Vec,int>` 的 `ok/err`
  直接正例覆盖。
- 版本未动（仍 `1.4.1`，按本轮“不改版本、不 tag”）；`v1.4.2` 的 PATCH
  与 tag 由发布动作处理。
- 生成 C 的可见语义未变；静态泛型工厂的 owning 实参新增
  retain/release 与 `_ct_argtmpN`，`p88_metrics` 发射 C pin
  164978 -> 165065（+87）已在度量文档登记。
