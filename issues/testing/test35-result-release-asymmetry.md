# TEST-35 · Result 局部释放不对称夹具（heap payload）

| 项 | 值 |
| --- | --- |
| 模块 | testing / codegen |
| 严重度 | P1（候选，待复现） |
| 状态 | **verified** |
| 窗口 | **F3：12-14～12-15；若确认泄漏 F3a 12-15～17** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-2 |

## 现象

`examples/46_result_try/prog.ct` 生成的 C 只对 `bad` 调
`ct_Result_long_Str_release`，不对 `ok` 调。

但该例的 `Str` payload 是 immortal literal，**不能证明泄漏**。

## 目标

构造 heap payload 夹具：

```ct
Result<long, String> ok = ...; // heap String
Result<long, String> bad = ...;
```

确认：

- `ok` 是否真的不释放；
- 是否泄漏；
- 是否只发生在 `?`/局部 Result。

## 验收

- 红证：leaks/ASan 显示泄漏；
- 或证明只是 literal no-op，不是缺陷；
- 若泄漏，修复 OwnershipPlanner/CleanupPlanner；
- 不改变合法程序行为。

## 关联

- [SH-151](../selfhost/sh151-result-byvalue-payload-leak.md)（Result by-value 工厂载荷，已验证）

## 红证（DEV，2026-12-12）

`baseline: 5a2ce3e55`（v1.7.10 HEAD；红提交 `1a1589f76` 的父提交）。
夹具 `test/ast/331_result_local_release` + 探针
`test/ast/test35_result_local_release.sh`（挂到 `check-ast`）；用基线 seed
现场构建的 `ct-ast` 运行：

```console
$ sh test/ast/test35_result_local_release.sh <baseline-ct>
FAIL test35: shape: scalar ternary argument: ct_bad_ternary release count is 0, expected 1
FAIL test35: shape: scalar binary argument: ct_bad_binary release count is 0, expected 1
FAIL test35: shape: scalar binary argument (ok payload): ct_ok_binary release count is 0, expected 1
FAIL test35: shape: scalar ternary argument (ok payload): ct_ok_ternary release count is 0, expected 1
ok   test35: shape: plain argument control: ct_plain_bad releases its owning Result once
ok   test35: shape: plain local control: ct_plain_ok releases its owning Result once
FAIL test35: behaviour: the live-count trace differs
  after bad ternary live=1
  after bad binary live=2
  after ok binary live=3
  after ok ternary live=4
FAIL test35: leak check: leaks --atExit found a leak
  Process 67292: 4 leaks for 128 total leaked bytes.
ok   test35: sanitizer: ASan/UBSan report nothing
exit=1
```

完整原始输出见 [test/ast/331_result_local_release/red.log](../../test/ast/331_result_local_release/red.log)。

判定：

- **不是 literal no-op**：`examples/46_result_try` 的 `Str` payload 确实是
  immortal literal，`ok` 的 release 即使省略也只丢一次 no-op；但把 payload
  换成堆 `String` 后，`ok` / `bad` 的 release 缺失各泄漏一个 buffer
  （live 1/2/3/4，leaks 4），因此是真实缺陷。
- **触发条件**：owning 局部（`Option` / `Result` / `use Drop` struct，凡
  `adrop=1` 的行）的最后一次使用出现在**标量复合实参**里
  （`cond ? a : b`、`a + b`、标量 cast / unary）。纯实参
  （`printf("...", bad.ok)`、`ok.value.len()`）不受影响，对照组保持释放。
- `?` 的 heap payload 另有一次确认的泄漏，但根因不同（见下方“关联发现”）。

## 处置（DEV，2026-12-12）

`fixed` 主张（本条的“局部释放不对称”部分）：

- 根因：`selfhost/ct-ast/semantics/OwnershipPlanner.h.ct` 的
  `sb_autodrop_arg`。`sb_expr_type_text` 只解析 place（`x`、`x.f`、`*p`、
  `a[i]`），`N_TERN` / `N_BIN` / `N_CAST` / `N_COMPOUND` / `N_CLOSURE` 没有
  stamped type；旧实现把“未知类型”一律当成“可能把 handle 交给被调者”，
  用 `sb_autodrop_mark_expr` 清掉表达式里点名的每个 owning 局部的 AutoDrop
  行。标量结果只读局部，于是 scope release 被误删。
- 修复（实现 `9d9d7665c`）：新增
  `sb_expr_scalar_leaf` / `sb_expr_scalar_value`，只在能证明结果为标量时
  跳过 handoff 标记：数字/标量 unary/标量 cast（parser 只允许标量/指针
  cast target）、非逗号二元（C 不产生 struct 值）、三元的一臂可判标量
  （C 要求两臂同型）、逗号取右值；call / method / compound / closure 等
  未解析形状保持原保守规则（leak 优先于 UAF/double free）。
- 同步发射 C 的 pin：`test/goldens/ast/38_error_try.c` 的 `ok` 多一行
  `ct_Result_long_Str_release(&ok);`；`test/probes/p85_corpus_sha.tsv`
  重钉 38/45/46 三行；`docs/history/p88_metrics.md` 发射 C
  190050 → 190098（+48）。
- 不改合法程序行为：只把“结果被证明为标量”的复合实参从 handoff 判定中
  排除；表达式仍会先发出嵌套调用，嵌套调用自己的 handoff 判定不变。

绿证（`CTC_VERSION 1.7.11`，seed 重钉后）：

```console
$ sh test/ast/test35_result_local_release.sh <ct-ast>
ok   test35: shape: scalar ternary argument: ct_bad_ternary releases its owning Result once
ok   test35: shape: scalar binary argument: ct_bad_binary releases its owning Result once
ok   test35: shape: scalar binary argument (ok payload): ct_ok_binary releases its owning Result once
ok   test35: shape: scalar ternary argument (ok payload): ct_ok_ternary releases its owning Result once
ok   test35: shape: plain argument control: ct_plain_bad releases its owning Result once
ok   test35: shape: plain local control: ct_plain_ok releases its owning Result once
ok   test35: behaviour: the live-count trace is 0 after every helper
ok   test35: leak check: leaks --atExit reports 0 leaked bytes
ok   test35: sanitizer: ASan/UBSan report nothing
OK test35 (Result local auto-release with a scalar compound argument, zero live, ASan)
```

门禁（v1.7.11 收口工作树）：`check-all: OK (10 hard gates green)`
（`check-ast` 1892/0/7、goldens 33/33、emit 4/4）、`check-seed` 两轮逐字节、
pkg、security 13/0、sanitizer、`g0/g1/g2/g4/g5/g6/g7/g8/g9`；详见交付报告。

### 关联发现（本版未修，建议 REQ 立案）

`?` 对 owning payload 的错误传播仍有一次 over-retain，与上面的 planner
缺口**不同源**：`emit/EmitWriters.h.ct` 的 `?` 错误边把 `qt.err` 浅拷贝到
`_ct_eN`、把 `qt` 清零，再调 `Result::err(_ct_eN)`；工厂的入口 retain /
出口 release 相抵，result 的 elem retain 另加一，但 `_ct_eN` 自己的那次
引用从未释放。值上下文（`long v = inner()?;`）还缺 host Drop。

`CTC_VERSION 1.7.11` repro（修复后的编译器仍复现）：

```ct
Result<long, String> inner(void) { return Result<long, String>::err("boom".to_string()); }
Result<long, String> g(void) { long v = inner()?; return Result<long, String>::ok(v); }
int main(void)
{
    Result<long, String> r = g();
    printf("g ok=%d refs=%d live=%d\n", r.ok, r.err.refs(), ct_str_live_count());
    r.release();
    printf("g after release live=%d\n", ct_str_live_count());
    return 0;
}
```

```text
$ ct try_leak.ct -o try_leak.c && cc try_leak.c -o try_leak && ./try_leak
g ok=0 refs=2 live=1
g after release live=1
```

字段宿主形态 `h.slot?`（`Holder { Result<long,String> slot } use Drop`）在
值上下文同样 live=1（错误边不发出 host Drop）。本版按“一缺陷一次 fix”
不扩大 PATCH；建议单独立项，修复点为 try 错误边区分“移动的局部/调用临时”
与“字段宿主别名”：前者在结果物化后释放 `_ct_eN`，后者交给 host Drop；
值上下文补 host Drop。与 SH-156 的 `?` 错误边（`char *` payload）不冲突。
