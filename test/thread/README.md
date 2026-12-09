# THREAD-1 T1 · 线程语言探针

> 状态：T1 探针落地（DEV，2026-12-10）。只加测试，不改产品行为。
> 上位：[线程所有权契约](../../docs/threading-contract.md)、[THREAD-1 计划](../../docs/planning/thread-language-support.md)。
> 非目标：语言内 scheduler / mutex / channel / 线程池；`Send` / `Sync`；async；借用检查。

本目录回答一个问题：**包作者用 C shim 实现 pthread 线程时，现有语言层够不够用。**
线程 API、线程句柄、context 生命期都在探针自带的 C shim（`thread_shim.c`）里，
`selfhost/`、`bootstrap/`、`lib/core` 一行不改。

## 1 运行

```sh
# 独立 TMPDIR；不传参数时先按 D-022 用冻结 seed 构建 ct-ast
TMPDIR=$PWD/.temp/tmp-thread1 sh test/thread/run.sh

# 复用已构建的编译器
sh test/thread/run.sh .temp/tmp-thread1/ct-ast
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
| `06_gap_cast_chain.ct` | T3-C1 回归：`((T *)x)->f` 保留 cast 外层括号，编译运行输出 `42` | 红（T3-C1 待修；转正前断言的是 cc 失败） |
| `07_gap_own_param.ct` | 已知缺口 T3-C2：形参位置的 `own` 被原样发射成 C，cc 拒绝 | 预期红（探针断言该失败） |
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

## 4 T3 条件（探针暴露的语言缺口）

T1 的可用路径全部跑通，但探针抓到两个真实缺口。二者都不影响本套探针变绿——运行器
断言的是“当前失败形态”，一旦 T3 修好会主动变红，提醒把预期红改成正常用例。

### T3-C1 · 强制类型转换直接接 `->` 时丢括号

复现：

```sh
TMPDIR=$PWD/.temp/tmp-thread1 sh test/thread/run.sh .temp/tmp-thread1/ct-ast
# FAIL 部分见 06_gap_cast_chain，原始报错：
# error: member reference base type 'void' is not a structure or union
#   (struct Ctx *)(context)->n
```

原因：源码 `((struct Ctx *)context)->n` 发射为 `(struct Ctx *)(context)->n`，转换的
括号没有保留，`->` 绑到了转换结果上。影响线程入口最自然的写法：

```ct
void *worker(void *context) {
    return (void *)(long)(((struct Ctx *)context)->n);  /* 当前 emit 错 */
}
```

绕过：先落命名变量 `struct Ctx *ctx = (struct Ctx *)context;`，再 `ctx->n`
（`02`、`03` 即此写法）。T3 修法建议：对所有 cast 表达式在 postfix（`->`、`[]`、调用）
前保留外层括号；验收条件是 `06` 从“预期 cc 失败”转成正常编译运行。

### T3-C2 · 形参位置的 `own` 没有诊断，原样透传到 C

复现（`07_gap_own_param.ct`）：

```console
$ ct-ast test/thread/07_gap_own_param.ct -o /tmp/07.c   # exit 0
$ cc -std=c11 -c /tmp/07.c
error: unknown type name 'own'
static ... void ct_consume(own struct Job *);
```

语言规范说 `own` 只允许出现在函数体内（`docs/language-spec.md` §4.9），契约说函数形参
当前不是 move 位置（`docs/threading-contract.md` §2.1）。解析器对返回类型位置的 `own`
有 L49-3 硬错，对形参位置却静默放行，生成非法 C。影响：包作者若把 `own T *` 写进
helper/线程入口签名，得到的是 cc 报错而不是语言诊断，且“形参是否转移所有权”没有语义。
T3 修法建议：在形参位置复用 L49-3 文案（`'own' is only allowed inside a function body`）
或补明确的“参数不是 move 位置”诊断；验收条件是 `07` 变成 ct-ast 预期拒绝。

### 非缺口观察

`03_thread_entry.ct` 会让 ct-ast 打一条 `potential leak: 'ctx'` 警告：保守泄漏检查
看不到“指针经实参交给 worker、由 worker 释放”的 transfer-in。这是规范写明的保守策略
（漏放优于错放），运行器只放行这一条已知文案，其余新警告仍红。若 T3 一并处理，
把该豁免删掉即可。

## 5 变动范围

- 新增：`test/thread/`（本 README、`run.sh`、`contract_check.sh`、shim、7 个探针、期望输出）。
- 未改：`selfhost/`、`bootstrap/`、`lib/core`、`examples/`、任何 `tools/check.sh` 或
  `selfhost/check-all.sh` 入口；未新增 `g_` 全局、未引入 import cycle。
- 本套探针**未接入** `check-all.sh`：T1 是语言层证据收集，不是产品门禁。是否升级为常驻
  门禁由 REQ/ARCH 决定；接法是在 `check-all.sh` 增加一条独立 `run_gate`，不新增门禁编号。
