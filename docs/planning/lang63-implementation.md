# LANG-63 最小机制实现契（DEV 执行版）

> 状态：ready-for-dev；LANG-63 保持 open，直到实现并通过验收。  
> 目标：让 `--deny-deprecated` 真正可执行，不靠 grep 假装。

## 1 适用范围

只改：

- `selfhost/ct-ast/diag/Diag.h.ct`
- `selfhost/ct-ast/diag/DiagRegistry.type.ct`
- `selfhost/ct-ast/cli/Driver.h.ct`
- 新增 `test/ast/lang63_deny_deprecated.sh`

不改：

- C ABI；
- `ct check` 的 severity 规则；
- 普通 warning 行为；
- `T a[]` 的既有 warning 文案（只在 deny 时改 severity/前缀）。

## 2 CLI

`ct build` / `ct compile` 接受：

```text
--deny-deprecated
```

- 默认关闭；
- 关闭：`T a[]` 仍 `warning`，退出 0；
- 打开：同一 finding 变 `error`，退出 1；
- `ct check --deny-deprecated`：拒绝，打印
  `ctc: --deny-deprecated is only valid with 'ct build' or 'ct compile'`，退出 1。

`--help` 的 build/compile 行加该选项。

## 3 Diag 改动

### 3.1 字段

`struct Diag` 增加：

```ct
int deny_deprecated;
```

不要加 `deprecated_errs` 到持久字段；在 `emit` 内用局部计数。

### 3.2 识别 deprecated

当前 `T a[]` 走 `record_slice_warn`（kind 9），消息含 `"deprecated"`。  
不要只改 `record_deprecated`；`deprecated_warn` 目前不是 `T a[]` 的路径。

在 `emit` 的 print loop 内、`int wk = w->kind;` 后：

```ct
int dep_err = 0;
if (self->deny_deprecated && w->msg && strstr(w->msg, "deprecated")) {
    wk = 17;
    dep_err = 1;
}
```

`emit` 内累计 `dep_errs`；返回：

```ct
if (dep_errs > 0) return dep_errs;
if (leak_errs > 0) return leak_errs;
return self->strict == 2 ? self->sig_errs : 0;
```

### 3.3 打印

新增 `wk == 17` 分支：

```ct
fprintf(tf, " error: deprecated: %s%s\n", w->msg, csuf);
```

普通模式仍走 kind 9 的 warning 分支，不能改原有 `warning:` 文本。

### 3.4 API

`impl Diag` 加：

```ct
void set_deny_deprecated(int on)
{
    (void)self;
    self->deny_deprecated = on ? 1 : 0;
}
```

`impl ct_DiagCfg` 加：

```ct
pub static void deny_deprecated(int on)
{
    g_diag.set_deny_deprecated(on);
}
```

## 4 Registry

`DiagRegistry.h.ct` 的 `g_diag_warn_codes[]` 加：

```ct
{ 17, "W-DEPRECATED" },
```

不要伪造 `E-DEPRECATED`；severity 由 `error:` 决定，code 保持稳定。

## 5 Driver

### 5.1 build

在 `build` 的 `bargv` 循环中、`--check-level` 分支前：

```ct
if (strcmp(argv[ai], "--deny-deprecated") == 0) {
    diag::ct_DiagCfg::deny_deprecated(1);
    continue;
}
```

### 5.2 compile

在 `parse_head` 的选项循环中，`--types` 分支后：

```ct
if (strcmp(argv[i], "--deny-deprecated") == 0) {
    diag::ct_DiagCfg::deny_deprecated(1);
    continue;
}
```

### 5.3 check 拒绝

在 `precheck` 中加：

```ct
if (strcmp(argv[i], "--deny-deprecated") == 0
    && argc > 1 && strcmp(argv[1], "check") == 0) {
    fprintf(stderr,
      "ctc: --deny-deprecated is only valid with 'ct build' or 'ct compile'\n");
    return 1;
}
```

## 6 测试

新增 `test/ast/lang63_deny_deprecated.sh <ct-ast>`，至少 6 条：

| # | 用例 | 期望 |
| --- | --- | --- |
| 1 | 旧 `T a[]` 参数，默认 build | warning，rc=0 |
| 2 | 同一 fixture，`--deny-deprecated` | `error: deprecated:`，rc=1 |
| 3 | 新 `T[]` / `T a[N]` | 无 deprecated，rc=0 |
| 4 | `ct check --deny-deprecated` | 拒绝，rc=1 |
| 5 | `--deny-deprecated` + 无 deprecated | rc=0 |
| 6 | 普通 warning（非 deprecated） | 不升级，rc=0 |

命令必须贴原始输出与退出码。

## 7 完成定义

- 定向 6 条全过；
- `bash selfhost/check-ast.sh` 0 failed（或仅既有无关红，需单独列出）；
- `check-docs` 绿；
- EDITOR 复签 `breaking-change-policy.md`；
- LANG-63 issue 由 REV 关闭。

## 8 禁止

- 不允许只改文案、不 return 非零；
- 不允许用 `grep` 代替编译器 severity；
- 不允许把 `ct check` 的 warning 全局升 error；
- 不允许改 C ABI；
- 不允许把 LANG-63 先标 closed 再实现。

## 9 已接受的实现偏离（ARCH 2026-12-12）

DEV 实现使用：

```ct
static int g_deny_deprecated;
```

而不是给 `struct Diag` 增字段/方法。

ARCH 裁定：接受。

理由：

- 这是**进程级 CLI 策略**，不是 `Diag` 的 per-unit 诊断状态；
- 加到 `Diag` 会使 `diag/Diag` 从 11 字段/31 方法变为 12/32，新增 type-cap 债；
- 行为完全一致；
- 不给它 `get()`，只由 `ct_DiagCfg::deny_deprecated(int)` 写；
- 不复制、不跨对象共享。

边界：

- 只允许 `deny_deprecated` 这一个策略全局；
- 不允许以后把普通诊断状态塞进 `g_*`；
- 若未来需要 per-session 策略，走 `DiagPolicy` 对象，不扩此例外。

## 10 REV 打回（2026-12-12）

REV `review-p42` 判定 **reopened**，不按现证据关闭。

### 10.1 必须修

1. `p88/metrics` 的 emitted C pin：
   - 文件：`docs/history/p88_metrics.md`
   - `emitted_after: 190098` → `190192`
   - 归因：LANG-63 后 190164（+66）；§10 CLI/help 修复后 190192（+28）；均来自源码。
   - 验收：`p88metrics` 0 failed（实测 190192）。

2. 测试未进真门禁：
   - `test/ast/lang63_deny_deprecated.sh` 未被 `selfhost/check-ast.sh` 调用；
   - 不能直接接：check-ast 的 `$work/ct-ast` 来自冻结 seed，seed 无 `--deny-deprecated`；
   - 二选一：
     A. 接“源码构建产物”，在 seed 更新前单独跑；
     B. 更新 seed 后再接 `check-ast`；
   - 未接 G5 前不得关闭。

### 10.2 同批修

- `ct build --help` 缺 `--deny-deprecated`；
- `ct --deny-deprecated check old.ct` 的拒绝文案不对；
- `ct get --deny-deprecated` 落入 unknown option，而 precheck 有死分支；
- 测试头注释 `W-LANG-002` 过期，实际 `W-DEPRECATED`；
- 政策 §7 若要求默认 warning 也有 `deprecated:` 前缀，则当前只满足 deny-only；需 EDITOR 明确 policy 是 deny-only 还是全量。

### 10.3 修复结果（DEV 2026-12-12）

- `0fa46fbc4` CLI/help；
- `97a85be6c` 接源码构建产物门禁；
- `94f7a1c8f` p88 pin 190192；
- `check-ast: 1894 passed, 0 failed, 6 skipped`；
- `p88metrics: 9 passed, 0 failed`；
- 状态：待 REV 复核，未签。

### 10.4 关闭顺序

```text
DEV 修 p88 pin + help/precheck/comment
→ 接门禁或明确 seed 更新方案
→ 定向 12 条 + p88 metrics 绿
→ REV 复核
→ EDITOR 复签 policy
→ LANG-63 closed
```

未完成前 LANG-63 保持 **reopened/open**，不进入 LANG-70 的关闭流程。
