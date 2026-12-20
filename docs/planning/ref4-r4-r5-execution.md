# REF-4 R4-4/R4-5 执行报告

| 项 | 值 |
| --- | --- |
| 编号 | `REF-4` R4-4 / R4-5（不占 phase、不 bump、不打 tag） |
| 日期 | 2026-12-08 |
| 基线 | `c358ef22a`（v1.4.0 收口，含 R4-2/R4-3 样板） |
| 分支 | `issue/ref4b` |
| 性质 | 源文件卫生重构；不改语言语义、C ABI、生成 `.h`/`.c` 分离模型 |
| 提交 | 40 批红/绿（§2）+ 本收口文档提交 |
| 结论 | R4-4 按 unit 完成；R4-5 门禁见 §4；无 ABI/语义变化，版本仍 `1.4.0` |

## 0 结论

| 指标 | 值 |
| --- | ---: |
| 删除声明 | **535**（`dup_pub` 532 + `dup_pub_sigdiff` 3） |
| 保留 `dup_pub` | **254**（承载前向引用/自递归/门面签名，见 §1） |
| 未删到零的 unit | 5（`Stmt` 13、`TypeInfer` 11、`TypeInitRewrite` 5、`ExprClosure` 3、`StmtSwitch` 1） |
| 生成 `.h` 原型 | **4,208** 条（基线 4,208；每文件多重集相同） |
| 生成 `.c` 非注释内容 | 逐字节相同；仅 `/* path:line */` 标记与原型排列 |
| `__attribute__` 行（生成 `.c`） | **2,463**（基线 2,463） |
| ABI 面摘要（排序原型 SHA-256 前 16 位） | `359116f8b6c8ef34`（基线同值） |
| 声明文档 | 27 条中 26 条搬至定义上方；`Stmt` 1 条随保留下来的声明原位保留 |
| 版本 | `1.4.0` 不变（`CTC_VERSION` 未改） |

## 1 关键发现：`dup_pub` 不等于可删

R4-0 的 793 条 `dup_pub`（当前树 786 条，R4-2 已删 `CallTemps` 7 条）按
「同文件、同签名、定义也带 `pub`」分类；R4-4 实际删除 532 条后**必须保留
254 条**。三类承载声明（可重叠）：

| 判据 | 名字数 | 依据 |
| --- | ---: | --- |
| 定义前有调用（前向引用） | 218 | 调用按已见声明解析；删掉后 C 里只剩裸名或错误签名 |
| 定义体内自递归 | 34 | C 发射器在定义体里尚未登记自身，自调用同样需要先声明 |
| 另一 unit 有不同签名的同名门面 | 16 | 本地声明遮蔽 `TypeCheck` 门面；删掉后内部调用改绑到门面签名 |

三者并集 **254**。证据：

```console
# TypeInfer：删掉本文件 11 条声明后
selfhost/ct-ast/semantics/TypeInfer.type.ct:287:21: error: arity mismatch: 'tc_expr_ctype' takes 3 argument(s), 4 given
# TypeCheck.h.ct:59 发布的是 `tc_expr_ctype(int, char *, int)` 门面

# StmtSwitch：删掉 map_fold_num 声明后，发射 C 变成裸名
-        if ((!ct_grammar_map_fold_num(self, nd->a, (&a))))         {
+        if ((!map_fold_num(self, nd->a, (&a))))         {

# 最小夹具：自递归无声明
a) pub int fact(int n) { return n <= 1 ? 1 : n * fact(n - 1); }
   → ... (n * fact((n - 1)))
b) 前置 pub int fact(int n);
   → ... (n * ct_app_fact((n - 1)))
```

`test/ref4/check_pub_elision.py` 把这三条写成闸门；`--apply` 只删不承载的
声明，并把声明上的文档块搬到定义上方。R4-3 的 `static` 规则（前向引用保留）
因此同样适用于 `pub`；`static` forward 本身未在本轮扩大范围。

## 2 批次

每批两个提交：`test(ref4): R4-4 <unit> 红`（只含
`test/ref4/pub_elision_units.tsv` 一行与闸门脚本）与
`feat(ref4): R4-4 删 <unit> N 条重复 pub 声明`（源文件 + 重新生成的
`bootstrap/`）。40 批共 80 个提交。

| unit | 删 dup_pub | 删 sigdiff | 删声明 | 保留 | 红 | 绿 |
| --- | ---: | ---: | ---: | ---: | --- | --- |
| CcCommand | 1 | 0 | 1 | 0 | `006f02f64` | `a5848f600` |
| ExprTypeText | 1 | 0 | 1 | 0 | `12859264c` | `bd437d775` |
| UnitGraph | 1 | 0 | 1 | 1 | `1de6d24a1` | `fda4cf657` |
| LowerExpr | 1 | 0 | 1 | 5 | `c1aea1b58` | `baf2b3d41` |
| Symbols | 1 | 0 | 1 | 0 | `685804e0e` | `18f25e073` |
| Module | 2 | 0 | 2 | 2 | `cc1c22fce` | `7b29209e2` |
| EmitterMapText | 2 | 0 | 2 | 1 | `0b9d703ff` | `0d59605ee` |
| Expr | 2 | 0 | 2 | 5 | `8137fc962` | `9ccb3566e` |
| StmtScope | 2 | 0 | 2 | 0 | `5c3113963` | `a6f23fb3b` |
| Memory | 2 | 0 | 2 | 2 | `b93a754fa` | `30e2384d0` |
| TypeCheck | 2 | 0 | 2 | 1 | `1cbab0af5` | `a204d617e` |
| Arena | 3 | 0 | 3 | 0 | `e81d73646` | `7dd2aff11` |
| NodeRef | 3 | 0 | 3 | 0 | `64f46b28f` | `5db672a12` |
| LowerStmt | 3 | 0 | 3 | 1 | `98818cf25` | `8ce2a175a` |
| Verifier | 3 | 0 | 3 | 0 | `e4bebe85c` | `09e76ef26` |
| StmtRangeScan | 4 | 0 | 4 | 0 | `78c3f08d3` | `d7b42a0d0` |
| Lexer | 4 | 0 | 4 | 0 | `586ceba04` | `38b77ff14` |
| StrPool | 5 | 0 | 5 | 0 | `4850752f5` | `e4a520ad9` |
| LineIndex | 5 | 0 | 5 | 0 | `60690e062` | `884fe91b6` |
| TBuilder | 2 | 3 | 5 | 0 | `71af282da` | `37adf57a9` |
| Diag | 6 | 0 | 6 | 0 | `3bb6739da` | `29db417fa` |
| SourceFile | 6 | 0 | 6 | 0 | `c6a0bb437` | `54159c0c6` |
| RuntimeAmalgam | 7 | 0 | 7 | 1 | `f5255a88f` | `3bf269d5a` |
| EmitHeader | 10 | 0 | 10 | 0 | `5daa2b39b` | `8966ba1b1` |
| EmitterQuery | 10 | 0 | 10 | 0 | `5ad0b4966` | `1506bb30d` |
| ExprPure | 10 | 0 | 10 | 0 | `886ae94ef` | `c15321615` |
| BuiltinLayer | 12 | 0 | 12 | 0 | `d67fcde94` | `43d32f4a1` |
| CleanupPlanner | 14 | 0 | 14 | 1 | `dae203867` | `57b851600` |
| Lower | 14 | 0 | 14 | 0 | `e1f1878e9` | `20c54cdf3` |
| Parser | 15 | 0 | 15 | 7 | `edaa1b303` | `7dcaab37c` |
| EmitShell | 18 | 0 | 18 | 11 | `984211010` | `924266515` |
| EmitDecl | 20 | 0 | 20 | 19 | `9d2074aa5` | `9968c6c05` |
| LowerSession | 23 | 0 | 23 | 1 | `4029bdebc` | `54a4b029b` |
| EmitWriters | 24 | 0 | 24 | 117 | `a94a020ee` | `eecc6b95b` |
| LowerTypes | 36 | 0 | 36 | 7 | `9ebb8ffaa` | `7f32e8a7c` |
| OwnershipPlanner | 43 | 0 | 43 | 33 | `628fca415` | `10238fff0` |
| TModule | 43 | 0 | 43 | 1 | `64db847f5` | `522bbbfd4` |
| TokenStream | 53 | 0 | 53 | 0 | `2ceacd639` | `ca4202502` |
| LModule | 54 | 0 | 54 | 1 | `011343110` | `32e3c3afa` |
| ParseSupport | 65 | 0 | 65 | 4 | `77eef775a` | `770584736` |
零删除 unit（全部声明承载，只做判据核对、不产生批次）：`Stmt` 13、
`TypeInfer` 11、`TypeInitRewrite` 5、`ExprClosure` 3、`StmtSwitch` 1。

## 3 逐批验证

每个绿提交前跑同一个闸门，红提交只改 `test/ref4/**`：

```console
$ python3 test/ref4/check_pub_elision.py
ok   seed: 248 .c/.h compared with c358ef22a
ok   seed: .c byte-identical modulo line markers and prototype order (31 prototype permutation(s)); .abi surface digest 359116f8b6c8ef34
ok   seed: 30 order-only header permutation(s): BuiltinLayer, CleanupPlanner, Diag, ...
ok   docs: 26 declaration doc comment(s) still in the source
ok   <unit>: <N> declaration(s) gone, <K> forward reference(s) kept, <P> prototype(s) still published
ok   inventory: dup_pub 254, dup_pub_sigdiff 0 remain
pub_elision: OK (40 unit(s) elided)
```

- **seed 等价**：`.c` 去掉 `/* path:line */` 与原型排列后逐字节等于基线；
  `.h` 的非原型行顺序相同、原型多重集相同；`.shim.h` 逐字节相同。
- **ABI**：排序原型摘要不变（`.abi.h` 按名字排序，故顺序/哈希不变）。
- **跨 unit 符号**：每个文件的 4,208 条原型多重集不变；定义所在 unit 不变。
- **属性**：目标声明本身 0 条 `__attribute__`；生成 `.c` 的 2,463 行属性不变。
- **文档**：26 块声明注释搬到定义上方（含 TokenStream 的多段相邻注释块）。
- **自举**：每批 `bootstrap/` 重新生成，并做一轮「seed 二进制重发射等于
  自己」的逐字节比对；`check-seed` 在收口时做两轮 + 手改负例。

## 4 收口门禁

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| 13 seed | `bash selfhost/check-seed.sh` | 见 §4.1 |
| check-all 10 | `bash selfhost/check-all.sh` | 见 §4.1 |
| 8 AST | `bash selfhost/check-ast.sh` | 见 check-all gate 8 |
| 11 docs | `python3 test/docs/check-docs.py` | 见 check-all gate 11 |
| 12 goldens | `bash selfhost/check-goldens-ast.sh` | 见 check-all gate 12 |
| 7 pkg | `bash test/pkg/run.sh` | 见 check-all gate 7 |
| 14 security | `bash test/security/run.sh` | 见 check-all gate 14 |
| 15 lib contract | `sh test/ast/lib_contract.sh` | 见 check-all gate 15 |
| sanitizer | `bash selfhost/check-sanitizers.sh` | 见 §4.2 |
| REF-4 探针 | `sh test/ref4/s2_probe.sh <ct>` | 20 项绿 |
| R4-2 探针 | `sh test/ref4/check_calltemps_elision.sh <ct>` | 8 项绿 |
| R4-3 探针 | `python3 test/ref4/check_tbuilder_forwards.py` | 4 项绿 |
| G0/G8 | `bash tools/check.sh g0/g8` | 绿 |

### 4.1 check-seed 与 check-all

```console
$ bash selfhost/check-seed.sh
ok   no harness builds ct-ast from the L2 chain (seed-ct.sh is the only path)
ok   manifest: 123 .c + 125 .h, every digest matches
ok   cc builds the seed warning-free (123 .c + 125 .h)
ok   the seed binary runs (ct v1.4.0)
ok   round 1: the seed rebuilds ct-ast byte-identically
ok   round 2: the rebuild is a fixpoint (both rounds byte-identical)
ok   negative: a hand-edited seed copy is rejected
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ TMPDIR=.temp/rt bash selfhost/check-all.sh
1) L0 suite: 4 passed, 0 failed
7) package manager: 168 passed, 0 failed
8) AST compiler: 1860 passed, 0 failed, 7 skipped
9) generated C warning-free: 748 ok, 0 failed
10) semantic entry: check-semantics: OK (24 assertions)
11) docs: check-docs: OK (6034 links, v1.4.0, 10 hard gates)
12) goldens: check-goldens-ast: 33/33; check-emit-goldens: 4/4
13) seed: check-seed: OK (123 .c + 125 .h, two rounds, hand-edit negative red)
14) security probes: 10 PASS, 0 EXPECTED-FAIL
15) lib contract: lib-contract: OK (27 checks)
check-all: OK (10 hard gates green)
```

### 4.2 sanitizer

```console
$ TMPDIR=.temp/rt bash selfhost/check-sanitizers.sh
check-sanitizers: OK (712 checks, no sanitizer report)
```

## 5 回退

- 每批的绿提交只改一个 unit 的源文件与 `bootstrap/` 中对应 `.c`/`.h` +
  `MANIFEST.sha256`，不碰其他 unit；红提交只含 `test/ref4/**`。
- 回退最后一批：`git revert <green>` 即可（`test/ref4/pub_elision_units.tsv`
  不含该行）。
- 回退中间某批：`git revert <green>` 恢复源文件后必须再跑
  `bash selfhost/gen-seed.sh` 重建 seed（`bootstrap/` 是全局生成物）；随后
  `python3 test/ref4/check_pub_elision.py` 会因 ledger 仍列该 unit 而红，
  这是预期的「回退未同步测试」状态，应把 ledger 行一并回退。
- 五类承载声明（§1）在回退后仍是可编译的最小状态。

## 6 没做/边界

1. **254 条 `dup_pub` 未删**：218 条承载定义前调用、34 条自递归、16 条遮蔽
   跨 unit 门面签名（可重叠）。这是 R4-4 的「按调用图保留」，不是遗漏。
2. **`.h` 文本顺序**：30 个 unit 的 `.h` 原型顺序变为定义顺序（声明顺序与
   定义顺序不同），R4-1 §4.3 已预授权；原型多重集、`.c` 非注释内容、
   `.abi.h`/ABI 摘要不变。若要求 `.h` 逐字节同序，必须重排定义，超出 R4-4
   的「不整批重写」边界。
3. **未扩大 `static` 范围**：R4-4 只处理 `pub`；其余 unit 的 `static`
   forward 沿用 R4-3 的调用图规则，未在本次批量清理。
4. **三个不在 seed 闭包的 unit**（`NodeRef`、`LineIndex`、`SourceFile`）也按
   ledger 清理了 18 条声明；它们不参与自举，验证靠源码解析与 inventory。
5. **文档维护**：`docs/design/p86_metrics.md` 的 Lexer 当前行数
   （643 → 638）与 `docs/reviews/2026-12-01-security-review.md` 的
   `StrPool.h.ct:1-65` 锚点随源删除同步更新；其余历史数字不动。

## 7 复现

```console
$ python3 test/ref4/check_pub_elision.py
pub_elision: OK (40 unit(s) elided)
$ sh selfhost/seed-ct.sh build .temp/build/ct-ast-final
$ TMPDIR=.temp/rt sh test/ref4/s2_probe.sh .temp/build/ct-ast-final
s2_probe: OK (20 checks)
$ TMPDIR=.temp/rt sh test/ref4/check_calltemps_elision.sh .temp/build/ct-ast-final
calltemps: OK (8 checks)
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ TMPDIR=.temp/rt bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```
