# DOC-110 · README 与 spec 的 LANG-33/D-036 事实同步

| 项 | 值 |
| --- | --- |
| 模块 | docs（README 中英、language-spec 中英） |
| 定性 | 文档缺陷（最新事实未同步；首屏样例不代表当前最短路径） |
| 严重度 | **P1**（README 随 tag 发布，读者第一眼看到的是过期口径） |
| 依据 | [REV 评审 2026-11-30](../reviews/2026-11-30-readme-review.md)；LANG-33 / `D-036` 已 `verified` |
| 状态 | verified |
| 负责人 | DEV（改写）；REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）** |
| 处置证据 | 实现 `1b875b6a`（`docs(DOC-110): README/spec 同步 LANG-33 与 core::CharStr 事实`，4 文件 +50/−15：README 中英首屏改 `char *` 零 import、`String` + `release()` 移 §4.1、§3 补 `core::CharStr` 与 `{ptr,len}`、§7 对照表补 `char *` 行、§8 兼容链补 `std 0.20`/`std 0.21`、spec 中英改名表补 `core::CharStr`）；T2b 修复 `6c8fac1a`（`docs(DOC-110): 补 Str/String 按 len 保留内嵌 NUL 与打印截断语义`，README 中英各 2 行：存储/字节 API 按 `len` 保留内嵌 `\0`，`print()`/`println()` 三族在首个 `\0` 截断）；复核报告 [2026-11-30-doc-110-rev.md](../../docs/reviews/2026-11-30-doc-110-rev.md)（REV，非作者，判 `verified`，T2b 首轮未过由 `6c8fac1a` 修复后复审通过，未过项 0）；门禁末行 `check-docs` / `g1` / `g6`（原文见文末 EDITOR 签收段）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |

## 1 问题（REQ 已独立核对行号）

| # | 位置 | 现状 | 应为 |
| --- | --- | --- | --- |
| T1 | `README.md:48-52`、`README.en.md:53-57` | 首屏 Hello World 用 `String` + `release()` | `char *` 上的 `"Hello, Ct!".println();`（零 import），`String` 版移到 §4.1 讲所有权 |
| T2 | `README.md:71`、`README.en.md` 对应行、`README.md:195` 对照表 | §3 字符串行只有 `String` / `Str` | 补 `core::CharStr`（`char *` 宿主映射、零 import），并写明 **NUL 终止 vs 按 `len` 全字节** 两族语义 |
| T3 | `README.md:229`、`README.en.md` 对应行 | §8 只写 `std::str::String → std::str::CharStr`、`lib/std → lib/core` | 补全链：`std::str::String → std::str::CharStr（std 0.20）→ core::CharStr（v1.2 起零 import）`，并写明 **std 0.21 删除包内 CharStr** |
| T4 | `docs/language-spec.md:291`、`docs/language-spec.en.md:328` | 改名表只到 `std::str::CharStr` | 同源补一行 `core::CharStr`（v1.2 起，零 import；std 0.21 删除包内副本） |

**口径确认**（不要写错）：
- `std::str::String → std::str::CharStr` 是 **D-025** 的真实历史（std 0.20.0），不是笔误，保留；
- `CharStr` 迁入 core 是 **D-036**（v1.2），零 import；std 侧同名 trait 在迁移窗口内被 core 遮蔽并 warn，std 0.21 删除；
- 首屏**不要**写 `import std::str::CharStr;`，也**不要**写 `ct get ct/std`（内置层不需要）。

## 2 做法

1. 首屏改为：

```ct
// shape: Hello World；完整样例（trait + String + 工厂）见 §4
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

   - 原 `String` + `release()` 版本**移到 §4.1**，作为「拥有型字符串」的对照；
   - 改完给一次实跑证据（`ct build` + 运行输出）。

2. §3 字符串能力行改为（示意，保持 `<!-- cap:strings -->` 标记不动）：

```text
| 字符串 | `String` 拥有（引用计数，字面量 immortal）、`Str` 借用视图（零拷贝）、`core::CharStr` 是 `char *` 的宿主映射（NUL 终止、零 import）；`print()` / `println()` 三者共用一套实现，支持变参透传 |
```

3. §8 兼容段按 T3 改写；对照表（§3 的 C 互操作列）补一行 `char *` + `core::CharStr` 的零 import 用法。

4. spec 改名表（T4）补 `core::CharStr` 行，注明生效版本与 std 0.21 删除窗口。

5. **中英同步**：`README.en.md`、`language-spec.en.md` 逐处对应，同一提交。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | `grep -c 'core::CharStr' README.md README.en.md docs/language-spec.md docs/language-spec.en.md` 均 ≥ 1 |
| J2 | 首屏块实跑：`ct build` 后输出 `Hello, Ct!`（报告贴命令与输出） |
| J3 | §8 行同时含 `std 0.20`、`core::CharStr`、`std 0.21` 三个要素 |
| J4 | 中英镜像对应处逐句一致；`check-docs` 的英文镜像断言通过 |
| J5 | `python3 test/docs/check-docs.py` + `--selftest` OK；README 行数仍 ≤ 300（G4 上限） |

## 4 可选（P2，不阻塞）

- §1 的「ADT/match 见 §4.73；ADT 见 §18；kind 判别见 §6」压成一句；
- §3 capability 表格长行拆分（可读性）。

## 5 关联

- 评审：[2026-11-30-readme-review](../reviews/2026-11-30-readme-review.md)；
- 决策：`D-025`（`std::str::String → CharStr`）、`D-036`（CharStr 入 core）；
- 收口表：C18 / 队列 Q-25（v1.2.0 tag 前）。

## 6 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-110-rev.md](../../docs/reviews/2026-11-30-doc-110-rev.md) §5：T1、T2a/T2b/T2c、T3、T4、J1–J5 全部通过，无新阻断问题；T2b 首轮（`1b875b6a`）未过，由 `6c8fac1a` 修复后第二轮复审转通过（报告 §3）。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§5 的正文判据、不改源码/版本/`tag 前置`。

| 项 | 落点 |
| --- | --- |
| 实现 | `1b875b6a`：`docs(DOC-110): README/spec 同步 LANG-33 与 core::CharStr 事实`（README.md、README.en.md、docs/language-spec.md、docs/language-spec.en.md，+50/−15）。首屏改 `"Hello, Ct!".println()`（零 import）；`String` + `release()` 移 §4.1；§3 补 `core::CharStr`；§7 补 `char *` 零 import 行；§8 补 `std 0.20` → `core::CharStr`（v1.2 起）→ `std 0.21` 删除包内副本；spec 中英改名表补 `core::CharStr` 行 |
| T2b 修复 | `6c8fac1a`：`docs(DOC-110): 补 Str/String 按 len 保留内嵌 NUL 与打印截断语义`（README.md、README.en.md 各 2 行；父提交 `027d222d`，`1b875b6a` 为其祖先）。§3 写明 `{ptr,len}` 契约与按 `len` 保留内嵌 `\0`，`print()` / `println()` 三族在首个 `\0` 截断；§7 行同步 |
| 复核报告 | [2026-11-30-doc-110-rev.md](../../docs/reviews/2026-11-30-doc-110-rev.md)（REV，非作者）：§1 T1–T4/J1–J5 逐条对照、§2 证据（实跑、门禁、行数 276/277）、§3 T2b 首轮未过与 `6c8fac1a` 复审、§6 未覆盖声明 |
| 边界 | 两个提交都不碰编译器、`lib/core`、版本落点与 tag；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，本段不替代独立复核 |

### 6.1 T2b 语义登记（两族，勿混写）

| 族 | 存储 / 字节 API | 打印（`print` / `println` 三族） | 出处 |
| --- | --- | --- | --- |
| `Str` / `String` | `{ptr,len}` 契约；存储与字节 API **按 `len` 保留内嵌 `\0`**，`len` 是权威长度，不以结尾 NUL 计 | 共用一套变参透传，按 C 格式串**在首个 `\0` 截断** | README §3/§7；spec §4.70 / §4.81；LANG-35 |
| `core::CharStr`（`char *` 宿主映射） | **NUL 终止**；`len()` 按 NUL 计字节（`"a\0b"` 得 1）；零 import，只承诺 `ct build` / `ct check` | 同一套变参透传，首个 `\0` 截断 | `D-036`；spec §4.81 |

**关键边界**：正确写法是「存储按 `len` 全字节」与「打印在首个 `\0` 截断」分开，**不是**「`Str` / `String` 打印写全字节」。REV §3.2 的实测：`char *c = "a\0b"` 的 `len` 为 `1`，`String s = "a\0b"` 的 `len` 为 `3`；而打印侧 `print` / `println` 只输出 `a`。`core::CharStr` 仍是 NUL 终止族，不因本次同步改成按 `len`。

### 6.2 门禁末行（签收实跑）

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4142 relative links in 504 files, 2121 fragment(s) in 891 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 638 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (337 issues; open=1 verified=319 rejected=13 deferred=2 superseded=2)
```

### 6.3 未覆盖（引用 REV §6，不重跑）

- 未跑 `selfhost/check-all.sh` 的 8 道硬门禁，也未跑 `check-ast` / goldens / seed / warnings；本轮属文档只读复核 + 状态签收，J5 只要求 `check-docs` + `--selftest`。
- 未从 `6c8fac1a` 重建编译器；REV 用已安装的 `ct v1.2.0` payload 实跑首屏与 §4.1 两段（`Hello, Ct!`）。可确认的是 `1b875b6a` / `6c8fac1a` 的 diff 不触及编译器与 `lib/core`。
- 未验证 std 0.21.0 跨仓删除 `std::str::CharStr` 的真实发布状态；按 `D-036` / LANG-33 文本对照（跨仓项，不在本仓可执行范围）。
- 中英一致性由 REV 人工逐句对照 + `check-docs` 的结构/链接断言；`check-docs` 不判语义。
- 未改 issue 以外的文件、未改源码/版本；未 push/tag。
