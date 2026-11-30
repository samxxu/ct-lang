# LANG-37 · 模板字面量：静默假成功 + 无非 stdout 出口

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（模板展开与消歧）+ `lib/core`（`Str` / `String` / `Str.shim.h` 出口） |
| 定性 | 缺陷（静默不处理占位 = 假成功）+ 能力缺口（不能产值、不能定向输出） |
| 严重度 | **High**（旗舰能力在旗舰代码里用不了；静默假成功无诊断） |
| 锚点 | 2026-11-30，HEAD `d93b1c21`；所有者裁定“这个明显是 Template 的实现的 bug 呀，不能拖到 1.3，1.2 就要完成它” |
| 依据 | spec §4.82（[language-spec](../../docs/language-spec.md)）模板消歧表与 D-035 §2；[dogfooding 分析](../../docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §4.2；REQ 实测探针（§1.3） |
| 状态 | open |
| 负责人 | ARCH（出口语义与 ABI）→ DEV（实现）→ REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-30 裁定。落地代价：`lib/core` 改动 → `p85`/`p88` 重钉、seed 两轮、goldens 25/25、**D1 dist 重出**（`95f7acfb…` 作废） |
| 关联 | [LANG-32](lang-32-variadic-methods-and-print-template.md)（模板字面量 T + 方法变参 V，`verified`）、[LANG-35](lang-35-unified-variadic-print.md)（`print`/`println` 统一内核，`verified`）、[REQ-FMT-1](../../docs/planning/requirements-pool.md)；`D-035` 扩展条件 |

## 1 问题

### 1.1 能力缺口：模板只有一个出口

spec §4.82 的触发位置是**字面量接收者**上的 `.print` / `.println`，展开目标是
`ct_str_emit_raw(...)` → 内核 `ct_str_emit` → `vfprintf(stdout, …)`。因此：

- **不能产值**：模板调用是语句，`String s = "n={n}";` 不会展开（D035-3b 的收窄）；
- **不能定向**：没有任何接受 `FILE *` 的出口。

后果：selfhost 发射器（`selfhost/ct-ast/backend/emit/`）写生成 C 用的是
`fprintf(out, …)` / `fputs(…, out)` / `fputc(…, out)`，**去注释实测 1,421 处**
（`fputs` 843、`fprintf` 519、`fputc` 59），目的地是调用方传入的 `FILE *out`，
模板一处都替换不了。selfhost 与 examples 的 `.ct` 源码中模板字面量使用数为 **0**。

### 1.2 静默假成功：编得过、不处理

`"…{…}"` 出现在**非** `print` / `println` 方法上时，spec §4.82 消歧表规定“花括号按普通字符”。
配合字面量接收者的 `Str` 兜底（R2），结果是**用户以为在做模板、实际拿到原始花括号且无任何诊断**。

### 1.3 实测（REQ 2026-11-30，安装版 `ct v1.2.0`）

```ct
int main(void) {
    int n = 3;
    String s = "n={n}".to_string();
    s.println();          /* 输出:n={n}  —— 未展开,静默 */
    s.release();
    return 0;
}
```

```console
$ ct build t1.ct -o t1 && ./t1
n={n}
$ grep -n 'to_string' .ctbuild/t1.c
struct String s = Str_to_string(&((struct Str){ (char *)"n={n}", (int)(sizeof("n={n}") - 1) }));
```

定向出口同样不存在：

```console
$ ct build t3.ct -o t3        # "n={n}".print_to(stdout);
t3.ct:4:5: error: no method 'print_to' on a string literal:
  not a 'Str' method and no visible 'char *' binding; bind the literal to 'char *' or 'Str' first
```

对照：`"n={n}".println()` 正常输出 `n=3`。

### 1.4 为什么算缺陷而不是“既定收窄”

收窄本身（只支持名字与字段路径、不做完整 `{expr}`）是 D-035 §2 的有意决定，本卡**不推翻**。
但“**能编译通过却静默不处理**”不是收窄，是**假承诺**：语法看起来是模板，语义是普通字符串，
且无诊断。用户（含 ct-json 等下游）会按模板理解并写出错误程序。这一半按缺陷处理。

## 2 要求

### S1 出口（ARCH 定形，三选一）

| 方案 | 形态 | 优点 | 代价 |
| --- | --- | --- | --- |
| a 值语义 | `"…{x}…".to_string()` 真正展开 → `String` | 可拼接、可传参、可测试 | 每次分配 + 释放；发射器高频写不划算 |
| b 流定向 | `"…{x}…".fprint(out)` / `.fprintln(out)` | **零分配**，展开结构与现状同构（段落写改为 `fputs`/`fprintf(out,"%.*s",…)`） | 拿不到中间值 |
| c 两者 | b 为内核，a 以 `String` 为 sink 建在 b 上 | 一套展开逻辑两个出口 | 实现面最大 |

硬约束（任一方案都必须满足）：

- 只**新增**出口；`.print` / `.println` 的既有语义、`ct_str_emit*` 内核、D035-1…6 标签全部不变；
- `%` / `%s` / `%n` 永不作格式串（沿用 LANG-35 的 `"%.*s"` 常量格式口径）；
- 非 `print` / `println` / 新出口方法上的模板语法**不再静默**：要么按模板展开，要么硬错（新标签），
  不允许“编过但不处理”；
- 语料侧不改变既有程序的生成 C（goldens 25/25 逐字节），除非该程序正落在被修复的假成功路径上
  （此类必须在卡内逐例列出）。

### S2 静默路径处置（与 S1 同批）

- 对 `"…{…}".<非出口方法>` 给出确定行为（展开或硬错），诊断文案可执行、位置指向字面量 `"`；
- 新增标签沿用 D035 本地标签族（不新增 `E-` registry 码），码表 `codes.md` / `codes.en.md` 同批；
- spec §4.82 消歧表、`tutorial` §22 与中英镜像同批更新。

### S3 测试

- 正例：新出口在 `Vec`/`Map`/嵌套字段路径/`int`/`long`/`bool`/`char *`/`Str`/`String` 全类型白名单上
  逐字节正确；
- 负例：`{}`、未闭合、`{1+}`、`\{` 等既有 D035-4 在新出口上同样触发；
- 假成功回归：`"n={n}".to_string()` 与 `"n={n}".<其它方法>` 必须有确定结果（展开或报错），
  不允许“输出原始花括号且 `rc=0`”；
- 发射器侧冒烟（非本卡强制，但建议）：用新出口改写 `emit/*` 的 3–5 个 `fprintf` 点，验证生成 C 可读。

## 3 不做

- 不做完整 `{expr}`（调用、运算符、下标）——仍是 D-035 §2 的收窄，扩展另行立卡；
- 不改 `print` / `println` 的零参语义与 LANG-35 的变参内核；
- 不在同一提交内做发射器大规模改写（狗粮化归 [SH-126](../selfhost/sh126-selfhost-large-unit-split-backlog.md) S10）；
- 不改所有权口径（`D-013` / `D-015`）。

## 4 判据

| # | 判据 |
| --- | --- |
| J1 | S1 选定的出口在 `ct build` / `ct compile` / `CT_LIR=0` 三入口行为一致 |
| J2 | 全类型白名单（`Str` / `String` / `char *` / `int` / `long` / `bool`）逐字节正确；`{{` / `}}` 仍为字面花括号 |
| J3 | `%` / `%n` / 内嵌 `\0` 行为与 LANG-35 一致（不作格式串、首 `\0` 截断） |
| J4 | 假成功路径清零：`"n={n}".to_string()` 与 `"n={n}".<其它方法>` 均有确定行为（展开或 `E-LANG-001` 类硬错） |
| J5 | 既有模板程序（`test/ast/lang32_t.sh` / `lang32_v.sh` / `lang33_charstr.sh` / `lang35_print.sh`）全绿且输出不变 |
| J6 | 文档：spec §4.82（中英）、`tutorial` §22（中英）、`codes.md` / `codes.en.md`、`glossary` 同批 |
| J7 | 门禁：`check-all` 8 门、`check-ast` 0 failed + fixpoint、`check-seed` 两轮逐字节、goldens 25/25、`check-warnings` 0、`check-docs` + `--selftest`、`g1`/`g6`/`g8` |
| J8 | `p85` / `p88` 语料与 `emitted_after` live pin 同批重钉；`bootstrap/` 与 `MANIFEST.sha256` 同批；**D1 重出 dist 并复跑 podman 冒烟** |

## 5 顺序（v1.2.0 tag 前）

ARCH 定 S1 形态与 ABI（a / b / c）→ DEV 红证（假成功用例先红）→ 实现 → S3 夹具 →
全门禁 + pin 重钉 + seed 两轮 → **D1 重出 dist** → 所有者手工 tag（D3）。

> 本卡落地后，`s10-closeout` 的 C21 转 ✅、D1 重开后再次 ✅，D3 才具备条件。
