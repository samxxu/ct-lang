# THREAD-1 T1/T3 · 线程语言探针

> 状态：T1 探针与 T3 两个缺口修复落地（DEV，2026-12-10）。
> 上位：[线程所有权契约](../../docs/threading-contract.md)、[THREAD-1 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/thread-language-support.md)。
> 非目标：语言内 scheduler / mutex / channel / 线程池；`Send` / `Sync`；async；借用检查。

本目录回答一个问题：**包作者用 C shim 实现 pthread 线程时，现有语言层够不够用。**
线程 API、线程句柄、context 生命期都在探针自带的 C shim（`thread_shim.c`）里。
T1 只加测试；T3 修了探针暴露的两个语言缺口（`selfhost/ct-ast` 的发射器与解析器），
不引入线程运行时，也不改 C ABI。

## 1 运行

```sh
# 独立 TMPDIR；不传参数时先按 D-022 用冻结 seed 构建 ct-ast
TMPDIR=$PWD/.temp/tmp-thread sh test/thread/run.sh

# 复用已构建的编译器
sh test/thread/run.sh .temp/tmp-thread/ct-ast
```

成功输出末行：`thread probes: 11 passed, 0 failed`。

运行器只在自身作用域内 `export CT_C_BOUNDARY=allow`：探针本来就要 `#include <stdlib.h>`
和 pthread shim，这是 C 互操作测试，不是产品默认边界。它链接 `-pthread` 并编译
`thread_shim.c`；**不构建、不改动任何产品运行时**。

可选强化（依赖本机工具，不进门禁；2026-12-10 在 macOS/clang 实跑）：

- TSan：`02`、`03` 加 `-fsanitize=thread` 运行 0 报告；
- ASan：`01`、`03` 加 `-fsanitize=address` 无 double-free / use-after-free；
- macOS `leaks -atExit`：`01`、`02`、`03` 均 clean。

## 2 探针矩阵

| 探针 | 断言 | 结果 |
| --- | --- | --- |
| `01_own_move.ct` | 工厂内 `own` 局部 `return` 是 move（工厂不 Drop），调用方以工厂初始化式接管，`delete` 恰好一次 | 绿 |
| `02_atomic_all.ct` | `atomic int/long/bool/void *` 四种类型；4 线程各 CAS 累加 1000 次无丢失；`void *` 发布后可见 | 绿 |
| `03_thread_entry.ct` | C 函数指针 `void *worker(void *context)` 作为线程入口；`own` 句柄交接后主线程置 0 不再访问；context 由 worker `transfer-in` 释放 | 绿 |
| `04_no_send_sync.ct` | `Send` / `Sync` 仍是普通标识符，不是关键字 | 绿 |
| `05_contract_shared_handle.ct` | 共享句柄的禁止形态**仍能编译**：编译器没有 `Send`/`Sync` 强制。只编译，永不运行 | 绿（compile-only） |
| `06_gap_cast_chain.ct` | T3-C1 回归：`((T *)x)->f` 保留 cast 外层括号，编译运行输出 `42` | 绿（T3-C1 已修） |
| `07_gap_own_param.ct` | T3-C2 负例：形参位置的 `own` 由 ct-ast 固定诊断拒绝，不落 C | 绿（T3-C2 已修；负例） |
| `contract_check.sh` | 契约文档条款仍在；编译器源码零 `Send`/`Sync` 概念；shim 入口 ABI 形状 | 绿 |

`02` 还做生成物断言：`_Atomic(int)` / `_Atomic(long)` / `_Atomic(_Bool)` /
`_Atomic(void *)` 四种拼写都出现；所有 `__ATOMIC_*` 记忆序 token 只能是
`__ATOMIC_SEQ_CST`，出现更弱序即红。

## 3 “句柄不可跨线程共享”只是文档契约

契约（[`docs/threading-contract.md`](../../docs/threading-contract.md) §2.2、§5）规定：
同一 `String`/`Vec`/`Map`/`Box` 句柄不得被两个线程同时持有；跨线程只能 move 或深拷贝；
不新增 `Send`/`Sync`，不做借用检查。T1 用三条独立证据把“契约而非机制”钉住：

1. `05_contract_shared_handle.ct` 把同一非原子 context 交给两个线程，**编译必须通过**；
   语言没有静态共享检查，禁止只靠文档与评审。
2. `04_no_send_sync.ct` 证明两个名字没有被语言占用；`Send`/`Sync` 一旦变成关键字即红。
3. `contract_check.sh` 在 `selfhost/ct-ast` 与 `bootstrap/ct-ast` 扫描 `Send`/`Sync`
   单词，必须 0 命中；同时逐条核对契约文档里的 move / 深拷贝 / 禁止 `retain()` 共享 /
   `int worker(void *context)` ABI / seq_cst 声明。

这三条都是**负向证据**：证明“没有这层机制”，不是证明“有线程安全”。

## 4 T3 缺口修复（已落地）

T1 的可用路径全部跑通，但探针抓到两个真实缺口。T3 只修这两个语言缺口，不引入线程
运行时、不加 `Send`/`Sync`/借用检查。两个探针都已转正：`06` 是正常编译运行用例，
`07` 是 ct-ast 预期拒绝的负例。

### T3-C1 · cast 直接接 postfix 时保留外层括号（已修）

源码：

```ct
void *worker(void *context) {
    return (void *)(long)(((struct Ctx *)context)->n);
}
```

修复前发射 `(struct Ctx *)(context)->n`：cast 的括号没有保留，`->` 绑定到 cast 内部的
`(context)`，`cc` 报 `member reference base type 'void' is not a structure or union`。
修复后发射 `((struct Ctx *)context)->n`，`06_gap_cast_chain.ct` 编译运行输出 `42`。

实现落在两条发射路径：默认 LIR 打印（`emit/LirPrint.type.ct`）与 emitter 回退
（`emit/EmitWriters.h.ct`）。`->`、`.`、`[]` 和调用表达式的基座若是 cast，先补一层
外层括号；cast 操作数是 primary 时不再重复加括号，所以文本保持源码形态。

### T3-C2 · 形参位置的 `own` 固定拒绝（已修）

语言规范说 `own` 只允许出现在函数体内（[`docs/language-spec.md` §4.9](../../docs/language-spec.md)），
契约说函数形参不是 move 位置（[`docs/threading-contract.md` §2.1](../../docs/threading-contract.md)）。
修复前解析器只拒绝返回类型位置的 `own`，形参位置原样透传，`cc` 才报
`unknown type name 'own'`。

修复后 `ct-ast` 在解析形参时直接报 L49-3 文案，不落 C：

```console
$ ct-ast test/thread/07_gap_own_param.ct -o /tmp/07.c
test/thread/07_gap_own_param.ct:25:14: error: 'own' is only allowed inside a function body
$ echo $?
1
```

`07_gap_own_param.ct` 因此成为负例：运行器断言恰好一条诊断、位置 `25:14`、
退出非零且没有产物。

### 非缺口观察

`03_thread_entry.ct` 会让 ct-ast 打一条 `potential leak: 'ctx'` 警告：保守泄漏检查
看不到“指针经实参交给 worker、由 worker 释放”的 transfer-in。这是规范写明的保守策略
（漏放优于错放），运行器只放行这一条已知文案，其余新警告仍红。若 T3 一并处理，
把该豁免删掉即可。

## 5 变动范围

- 新增：`test/thread/`（本 README、`run.sh`、`contract_check.sh`、shim、7 个探针、期望输出）。
- T3 改动：`selfhost/ct-ast/emit/LirPrint.type.ct`、`selfhost/ct-ast/emit/EmitWriters.h.ct`、
  `selfhost/ct-ast/grammar/Parser.h.ct`，以及随之再生的 `bootstrap/`（D-022 冻结种子）。
- 未改：`lib/core`、`examples/`、任何 `tools/check.sh` 或 `selfhost/check-all.sh` 入口、
  诊断码表、C ABI、版本号；未新增 `g_` 全局、未引入 import cycle。
- 本套探针**未接入** `check-all.sh`：T1 是语言层证据收集，不是产品门禁。是否升级为常驻
  门禁由 REQ/ARCH 决定；接法是在 `check-all.sh` 增加一条独立 `run_gate`，不新增门禁编号。
