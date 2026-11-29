# DOC-110 · README 与 spec 的 LANG-33/D-036 事实同步

| 项 | 值 |
| --- | --- |
| 模块 | docs（README 中英、language-spec 中英） |
| 定性 | 文档缺陷（最新事实未同步；首屏样例不代表当前最短路径） |
| 严重度 | **P1**（README 随 tag 发布，读者第一眼看到的是过期口径） |
| 依据 | [REV 评审 2026-11-30](../reviews/2026-11-30-readme-review.md)；LANG-33 / `D-036` 已 `verified` |
| 状态 | open |
| 负责人 | DEV（改写）；REV（复核） |
| 交付窗口 | **v1.2.0（tag 前）** |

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
