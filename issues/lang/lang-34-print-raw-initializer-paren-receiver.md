# LANG-34 · 复合初值里的括号字符接收者绕过 D035-3b 并发射非法 C

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（parser 的 `tmpl_raw_receiver` / `tmpl_raw_scan`） |
| 定性 | 缺陷（LANG-32 REV F13；F10 raw 初值扫描的残余覆盖，不是 F1/F7 修复引入的回归） |
| 严重度 | **Low（P3）**——只在复合初值里再套冗余分组括号时触发，不阻断 v1.2.0 tag |
| 锚点 | `a0a56661`（2026-11-29） |
| 依据 | [2026-11-29-lang32-rev2.md](../../docs/reviews/2026-11-29-lang32-rev2.md) §2 F13（REV 独立复核）；[D-035](../../docs/decisions/D-035.md) D2.7（模板调用必须是完整表达式语句，值位置报 D035-3b） |
| 状态 | open |
| 负责人 | REQ（排期）；DEV（修）；REVIEW（复核） |
| 处置证据 | REV 已独立复现：`ct compile` / `ct check` 均 rc 0 且写产物，`cc` 报非法 C；处置选项见 §4，本轮未修（不阻断 LANG-32 `verified`） |

## 1 现象

复合初值（`{ … }`）里的模板调用本应按 D035-3b 报「值位置」硬错（F10 已修四例）。但接收者多套一层
分组括号时，`tmpl_raw_scan` 的文本扫描认不出 `"…")` 后接 `.println(` 的形状，两个模式都放行并写出非法 C：

```console
$ cat f10_paren.ct
int main(void) { int n = 1; int a[2] = { ("x {n}").println(), 2 }; return a[1]; }
$ ./.temp/ct-ast compile f10_paren.ct -o f10_paren.c   # rc 0，产物写入
$ ./.temp/ct-ast check f10_paren.ct                    # rc 0
$ grep -n 'a\[2\]' f10_paren.c
771:    int a[2] = { ("x {n}").println(), 2 };
$ cc -Wall -Wextra -std=c99 f10_paren.c
f10_paren.c:771:25: error: member reference base type 'char[6]' is not a structure or union
```

`(("x {n}")).println()`、`{ .x = ("x {n}").println() }`、`{ ("x {nme}").println() }` 同样 rc 0 / 产物非法。

## 2 期望

`compile` 与 `check` 都 rc 1，恰一条 D035-3b
`a template print is a statement and does not produce a value`，列指向复合初值内的字面量 `"`，不写产物、不到 `cc`。

## 3 落点与影响面

- [Parser.h.ct](../../selfhost/ct-ast/frontend/parse/Parser.h.ct):1595 的 `tmpl_raw_receiver`
  只跳过空白/注释再找 `.`，没有像 F1 的驱动扫描那样剥离**分组**括号
  （对照 [Driver.h.ct](../../selfhost/ct-ast/tool/driver/Driver.h.ct):198-205 的分类规则：
  分组 `(` 与调用 `(` / 逗号组不剥离）；
- `tmpl_raw_scan`（同文件 `:1608`）因此漏掉 `"…")` 后接 `.print(` / `.println(` 的文本形状。
- 影响面：D035-3b 的值位置判据在「raw 初值 + 冗余分组括号」这一变体上未覆盖；F10 的四个判据形态不受影响，
  S1–S4 的出口判据不受影响。属既有 raw 初值缝隙（普通方法调用放进 `{…}` 本来也不展开）的变体。

## 4 处置选项（不动 D-035 的技术裁定）

1. **推荐**：`tmpl_raw_receiver` 复用 F1 的分组剥离规则（改动局部，可加进 `lang32_t` 的 F10 负例），
   修完按 6.6 T-7 补红证；
2. 或由 ARCH 在 [D-035](../../docs/decisions/D-035.md) errata 明确排除「复合初值内括号接收者」形态
   （需 ARCH 定，不由编辑/DEV 代改 ADR）；
3. 若 tag 前不修，需在发布说明或 errata 登记排除范围；本 issue 保持 `open` 供 REQ 排期。

## 5 关联

- [LANG-32 §9/§10](lang-32-variadic-methods-and-print-template.md)（F10 四例已关闭；F13 为残余）
- [2026-11-29-lang32-rev2.md](../../docs/reviews/2026-11-29-lang32-rev2.md) §2 F13、§6 未覆盖声明第 9 条
- [D-035](../../docs/decisions/D-035.md) D2.7、§11 errata
