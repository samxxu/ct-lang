# OO 试点记录（2026-12-11）

> 试点代码和证据在 [oo-pilot-artifacts/](oo-pilot-artifacts/)。仓内源码未改。

## 1 范围

| 试点 | 分类 | 模式 | 结果 |
| --- | --- | --- | --- |
| `CallTemps` | object/table | Session + ownership | 结构试点 |
| `ExprCallCheck` | host object | Host object + facade merge | 完整编译通过 |
| `LowerSession` | session | Session + Factory | 只做 DDR |

## 2 CallTemps DDR

```text
类型：CallTemps
文件：selfhost/ct-ast/ast/CallTemps.type.ct
分类：object（parser-owned table）
责任：保存 out/arg 临时行，提供追加/读取/重置
不变量：noutconv <= 32; nargtemp <= 512; 行数组只由本对象写
状态归属：CallTemps 自己
生命周期：parser/unit 持有；随 unit 结束
依赖：无全局；parser 传入/持有实例
对外接口：nargtemp/set/outconv_at/argtemp_at/reset
变化点：无（先不做 Strategy）
模式：Session + ownership；不引入 Singleton
为什么不是更简单写法：行数组跨多个 parser 阶段共享，必须是对象
结构后果：删除 ct_CallTempsNs 和 g_calltemps
测试：两个 CallTemps 实例互不影响；越界返回空
C 名：CallTemps 由 emitter 映射为 C 记录
```

改造结果：

```text
7 instance methods
0 ct_CallTempsNs
0 g_calltemps
1 impl CallTemps
```

局限：

- 没有 parser-owned 字段；
- 109 个消费端未改；
- 未做完整编译。

## 3 ExprCallCheck DDR

```text
类型：ExprCallCheck
文件：selfhost/ct-ast/grammar/ExprCallCheck.type.ct
分类：host object
责任：对调用参数/arity/receiver 做诊断判定
不变量：e/site 在 host 生命周期内有效；诊断只通过 host 状态
状态归属：ExprCallCheck
生命周期：由 g_expr_call_check 单例持有
依赖：Expr/Diag/Symbols，通过 e 和 self
对外接口：get + 7 个判定方法
变化点：判定策略可能变（未来 Strategy），本试点不引入
模式：Host object；facade merge
为什么不是更简单写法：7 个方法都依赖 host->e，不能留空 namespace
结构后果：删除 ct_ExprCallCheckNs，host() → get()
测试：get 返回同一 host；7 个方法无 host 参数；19 调用点
C 名：ct_ExprCallCheck 由 emitter 生成；源名不带 ct_
```

改造：

- `ct_ExprCallCheck` → `ExprCallCheck`；
- `ct_ExprCallCheckNs::host()` → `ExprCallCheck::get()`；
- 7 个 host 参数方法 → 实例方法；
- 19 个调用点 → `host->method(...)`；
- 删除 facade；
- `module.toml` 删除 facade 类型。

结果：

```text
get() = 1
7 instance methods
0 ct_ExprCallCheckNs
0 host parameter
```

## 4 LowerSession DDR

```text
类型：LowerSession
文件：selfhost/ct-ast/lir/CleanupPlanner.type.ct 等 6 个文件
分类：session
责任：承载 lowering 的 cursor/tables/hooks/cleanup 状态
不变量：一个 session 的表互不共享；lw_session_free 释放
状态归属：LowerSession
生命周期：ct_LwSessionFactory::lw_session_new() 创建；free 释放
依赖：Symbols 和表由 factory/session 持有
对外接口：154 个实例方法 + 6 个表工厂
变化点：cleanup/table 策略可替换
模式：Session + Factory；暂不引入 Strategy
为什么不是更简单写法：跨阶段状态必须由 session 承载
结构后果：不引入新单例；g_lw_proto 只作模板
测试：两个 session 状态隔离；free 后不再使用
C 名：LowerSession 由 emitter 映射
```

结论：不改代码。它已经是实例 session，重写 154 方法风险高。

## 5 完整编译证据

临时完整仓：`/tmp/ct-oo-build`

```text
ct_ExprCallCheck → ExprCallCheck
删除 ct_ExprCallCheckNs
7 个 host 参数方法 → 实例方法
19 个调用点 → host->method(...)
module.toml 删除 facade 类型
```

差异：

```text
6 files changed, 77 insertions(+), 81 deletions(-)
```

验证：

```text
bash selfhost/check-ast.sh
== summary: 1887 passed, 0 failed, 7 skipped ==
```

唯一一次失败是生成 C 体积基线：

```text
emitted C 188974 vs doc 189090
```

这是删除 facade 后的预期体积变化；已在临时副本更新
`docs/history/p88_metrics.md` 的 `emitted_after=188974`，重跑：

```text
p88metrics: 9 passed, 0 failed
```

完整日志：`/tmp/oo-pilot/build3.log`。

## 6 结构自检

```sh
python3 docs/design/oo-pilot-artifacts/check_oo.py
```

```text
PASS CallTemps
PASS ExprCallCheck
NEG-PASS CallTemps-bad expected failure
NEG-PASS ExprCallCheck-bad expected failure
rc=0
```

负例：

- `fixtures/CallTemps.bad.ct`：保留 `ct_CallTempsNs`/`g_calltemps`；
- `fixtures/ExprCallCheck.bad.ct`：保留 facade/host 参数。

## 7 命名门禁原型

`check_names.py` 只读扫描：

```text
357 个源类型命名违规
```

包括 `ct_` 前缀和非 PascalCase。  
这个 baseline 尚未接入 `check-all`；只证明能发现，不证明已清零。

## 8 未完成项

- `CallTemps` 的 parser-owned 所有权改造；
- 109 个 `CallTemps` 消费端；
- `check_oo.py` / `check_names.py` 接入 `selfhost/check-all.sh`；
- 命名存量清理；
- 未提交源码。

## 9 结论

试点证明：

1. `ExprCallCheck` 的 facade 合并能通过完整 `check-ast`；
2. `CallTemps` 可以是纯对象，但 parser-owned 改造牵动 109 调用点，不能靠单文件替换；
3. `LowerSession` 不该为了 OO 重写——它已经是 session。
