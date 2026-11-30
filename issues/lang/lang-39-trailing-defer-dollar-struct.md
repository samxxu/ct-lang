# LANG-39 · 尾随声明 `defer` 块内 `$` 别名在 struct 类型上失败（tir verifier + unknown receiver type）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（尾随声明 `$` 别名展开：前端解析/Lower → TIR verify） |
| 定性 | 缺陷（spec §4.58 承诺 `$` 是声明名的只读别名、与写名字等价；该形态在 struct 类型上硬错） |
| 严重度 | **Medium**（变量名形态与标量类型 `$` 均可用，但 spec §4.58 承诺的等价形态之一硬错） |
| 版本 | 实测于安装版 `ct v1.2.0`（seed） |
| 锚点 | 2026-11-30，HEAD `fd5da962`；REQ 实测探针 `/tmp/rme/t3.ct` |
| 依据 | [language-spec §4.58](../../docs/language-spec.md#458-errdefererr-错误出口与尾随声明phase-40仅-ct-ast)：「`$` 是 `name` 的只读别名，块内可直接写名字」；`examples/43_errdefer/prog.ct:7`（int 形态 `$` 正常） |
| 状态 | open |
| 进度 | REQ 已立案（复现与对照实测齐），待 DEV |
| 负责人 | DEV（修复）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定「1.2 之前要把它给解决」；批次 **B-A**（LANG-39..44 六卡之首；LANG-37/38 已闭已钉，本卡批内自足） |
| 关联 | [REQ-STRVIEW](../../docs/planning/requirements-pool.md)（同为所有者 2026-11-30 的 `String` 易用性反馈，独立条目，互不依赖） |

## 1 问题

尾随声明 `Type name = expr defer { … };`：当声明类型是 **struct**（如 `String`）时，块内用
`$` 别名访问声明编译失败——tir verifier 报 invariant failure，方法解析报 unknown receiver
type；块内直接写变量名正常；`int` 等标量类型用 `$` 正常。spec §4.58 规定两种形态等价，
故 `$` 形态在 struct 类型下失败是缺陷。

### 1.1 最小复现（REQ 2026-11-30 实测，安装版 `ct v1.2.0`，`/tmp/rme/t3.ct`）

```ct
int main(void)
{
    String msg = "Hello, Ct!" defer { $.release(); };
    msg.println();
    return 0;
}
```

```console
$ ct build t3.ct -o t3
t3.ct:3:0: error: call has no resolved target [E-IR-103]
tir: verifier: 1 TIR invariant failure(s) in this unit
t3.ct:3:1: error: cannot resolve the method trait (unknown receiver type)
rc=1
```

### 1.2 对照一：同一声明，块内改用变量名（正常，`/tmp/rme/t6.ct`）

```ct
int main(void)
{
    String msg = "Hello, Ct!" defer { printf("bye %d\n", (int)msg.len); };
    msg.println();
    return 0;
}
```

```console
$ ct build t6.ct -o t6 && ./t6
Hello, Ct!
bye 10
```

### 1.3 对照二：int 类型 + `$`（正常，仓内既有夹具 `examples/43_errdefer/prog.ct:7`）

```ct
int y = 2 defer { printf("d%d\n", $); };
```

该 example 编译、运行均正常——`$` 别名在标量类型上工作。

### 1.4 定性

spec §4.58 明确「`$` 是 `name` 的只读别名，块内可直接写名字」——两种形态应等价。
变量名形态（§1.2）与标量 `$` 形态（§1.3）都可用、唯独 struct `$` 形态硬错（§1.1），
说明 struct 类型的别名展开路径断裂；报错面在 TIR 验证与方法解析，根因在上游展开。
README 已改用 `defer { msg.release(); }` 块形态绕开（README.md §4.1）。

### 1.5 根因（ARCH 调查 2026-11-30，代码证据）

- `$` 在尾随块内先建为 `N_VAR text="$"`（`selfhost/ct-ast/frontend/parse/Expr.h.ct:4771-4774`），
  块解析**结束后**才由 `trailing_alias` 改写为声明名（`StmtDefer.h.ct:166-192`）；
- 但块内解析 `$.release()` 时就要查接收者类型（`Expr.h.ct:3599` `expr_type_text` 路径）——此时 `$` 未注册，
  返回 -1，N_MCALL 的 trait 名留空（`Expr.h.ct:3579`）；改写只动 N_VAR，**不重解析** N_MCALL；
- int 之所以正常：`$` 仅作 printf 实参，无需 parse 期接收者类型，TIR 按名字兜住
  （`TBuilder.h.ct:1150-1159`）；struct 方法调用必须 parse 期记 trait
  （`Expr.h.ct:3586` 注释），空 trait 名到发射端报 unknown receiver（`EmitExpr.h.ct:2238-2239`），
  verifier 报 V3 `call has no resolved target [E-IR-103]`（`Verifier.h.ct:208-219`）；
- **引入时间**：PH-40 R5 首版即此设计（红测 `984245f2` + 实现 `b0b02fbc`，2026-11-13，v0.40.0），
  属**实现疏漏**（改写时机晚于 trait 解析），非重构回归；
- **未暴露原因**：全部既有 `$` 夹具均为 int 值用法（p40_trailing、examples/43），
  仓内无任何 `$.` 方法调用用例——夹具盲区。本卡修复时 F1 夹具必须补上（J1 即防复发回归）。

**修复面（DEV 二选一）**：① parse 尾随块前把 `$` 注册为带声明类型的临时别名变量
（`StmtDefer.h.ct:196-251`）；② `trailing_alias` 改写后对块内空 trait 的 N_MCALL 重跑
`Expr.h.ct:3590-3599` 解析（改动更局部）。

## 2 要求

- **F1**：尾随声明块内 `$` 在 struct 类型（至少 `String`；`Vec` / `Map` 等内置 struct 类型
  同批覆盖）上展开为声明变量的只读别名，生成 C 通过 tir verifier；
- **F2**：标量形态（`int` / `long` / `bool` / `char *`）的 `$` 行为逐字节不变，
  `examples/43_errdefer` 夹具零回归；
- **F3**：负例不动——对 `$` 赋值仍报 L40-10、块内声明与 `$` 同名仍报
  `a trailing block cannot shadow the '$' name`、尾随块注册时机不变。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | §1.1 最小复现转绿：`ct build` rc=0，运行输出 `Hello, Ct!`，`$.release()` 在出口正常执行 |
| J2 | `$` 形态与变量名形态**逐字节等价**：同一程序两种写法的生成 C 与运行输出一致 |
| J3 | 全门禁：`check-all`、`check-ast`（含 `examples/43_errdefer`）、`check-seed` 两轮、goldens、`check-docs`、`g1` / `g6` / `g8` |

## 4 顺序（v1.2 窗口，批次 B-A）

1. DEV 红证：把 §1.1 收进夹具（如 `test/ast/lang39_trailing_dollar_struct.sh`），
   先红后绿（AGENTS 6.6 T-7，红证带 `baseline: <sha>` 与原始输出）；
2. DEV 修复：`$` 别名展开覆盖 struct 类型（修复面见 §1.5，二选一）；
3. REV 复核：J1–J3 逐条对照，独立复跑 §1.1–§1.3 三个探针。

> **同批硬约束**：本卡与 LANG-37/38 必须落在同一棵最终树上再重钉 pin、再出 dist。

> 本卡立案时未改任何源码 / 测试 / README；§1.1–§1.3 输出均为安装版 `ct v1.2.0` 实测原文。
