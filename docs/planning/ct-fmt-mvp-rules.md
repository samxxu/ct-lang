# Ct fmt MVP 规则定形

| 项 | 值 |
| --- | --- |
| 状态 | **冻结**（2026-12-31，FMT-MVP） |
| 卡 | [LANG-69 DX 工具链](../../issues/lang/lang-69-dx-tooling.md) |
| 依据 | [D-34](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) / [D-35](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) / [D-76](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) / [D-77](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) |
| 实现 | MVP 层 `tools/ct_fmt.py`；Ct 版 `ct fmt`（MVP + 布局层）`selfhost/ct-ast/cli/Fmt.type.ct`（2026-12-31 已交付） |
| 夹具 | `test/ast/lang69_fmt.sh` |

本文是 Ct formatter 的规则唯一事实源。MVP 层（字节级、零语法认知）已经在
`tools/ct_fmt.py` 实施；缩进 / 断行 / 括号的布局口径在这里冻结，供首次全量锁形与
Ct 语法感知版 formatter 使用。后续若要改口径，必须新立决定（`D-*`）并同步本文与
夹具，不得静默改码。

## 1 总则（两层共同）

1. **幂等**：`fmt(fmt(x))` 与 `fmt(x)` 逐字节相同；任何输入重复格式化都不再变化。
2. **语义不变**：只改空白与换行；token 序列、字面量拼写、注释文字、编译器语义
   一律不动（`goldens` 不变，seed 两轮逐字节）。
3. **两层分工**：
   - **MVP 层**：与 Ct 语法无关的字节规范化，现由 `tools/ct_fmt.py` 提供；
   - **布局层**：需要 Ct lexer/parser 的缩进、断行、括号口径，由 Ct 版 `ct fmt`
     实现（原窗 02-04～08）；
   - Python MVP 层**不实现**布局层，也不重排/重缩进现有源布局。
4. **边界**：字符串 / 字符字面量、注释内的内容原样保留；formatter 不改写
   预处理行（`#include`、`#define`、`#ct-raw` 等）的文本。
5. **优先级**：本文 > 实现；实现与本文不一致按缺陷修复并补夹具。

## 2 MVP 层（`tools/ct_fmt.py`，现已实施）

| # | 规则 | 说明 |
| --- | --- | --- |
| M1 | 行尾统一为 LF | `CRLF` 与裸 `CR` 一律换成 `LF`；不改文件编码、不增删 BOM |
| M2 | 去每行行尾空白 | 仅去掉行尾的 U+0020 空格与 U+0009 制表符；其它 Unicode 空白不动 |
| M3 | EOF 规范化 | 去掉文件末尾全部空行；非空内容以**恰好一个** LF 结尾；空文件或仅含空白/空行的文件规范化为 0 字节 |
| M4 | 内容原样 | 行首缩进、行内空白、注释、字面量、token 拼写、内容行之间的空行数量全部原样保留 |
| M5 | 命令形态 | `python3 tools/ct_fmt.py FILE...` 输出到 stdout（按参数顺序拼接）；`--write` 原地写（未变化不写）；`--check` 不写，任一文件需格式化则退出 1；`--write` 与 `--check` 互斥 |
| M6 | 退出码与原子性 | `0` 成功；`1` `--check` 发现待格式化；`2` 用法或 I/O 错误。所有输入先全部读取校验，I/O 错误不产生任何部分改写，错误信息写 stderr 且不打印 traceback |
| M7 | 幂等 | 对任意字节输入满足总则第 1 条 |
| M8 | 适用范围 | 任意 UTF-8 / 字节源（不解析 Ct）；MVP 层不改缩进/注释/字面量/token |

## 3 布局层（冻结口径，Ct 版 `ct fmt` 实施）

### 3.1 缩进

| # | 规则 |
| --- | --- |
| I1 | 每个块层级缩进 **4 个空格**；缩进不使用制表符（字面量或注释正文内的制表符除外） |
| I2 | 顶层声明从第 0 列开始；块的闭合 `}` 与该块起始行的缩进对齐 |
| I3 | 控制 / 类型 / trait / impl / namespace / methods 块的块体在起始行基础上 +4；`case`/`default` 标签与 `switch` 块体内语句同级，标签下属语句再 +4；`match` 臂头在 `match` 块体内 +4，块体形臂的内部再 +4 |
| I4 | 多行续行（未闭合的 `(`/`[`/`{` 或行尾运算符）相对语句首行 +4；每多一层未闭合括号再 +4 |
| I5 | 语句标签 `name:` 与其所属块同级缩进，不额外缩进 |

### 3.2 断行

| # | 规则 |
| --- | --- |
| L1 | 文件末尾恰有一个 LF；无行尾空白；连续空行最多保留 1 行；文件开头不留空行 |
| L2 | 一条语句一行；不做基于行长的自动折行或合并（**不重排**已有表达式断行） |
| L3 | 函数 / 方法定义的左花括号 `{` 独占一行，与该声明的缩进对齐（Allman） |
| L4 | 控制块（`if`/`else`/`for`/`while`/`do`/`switch`/`match`）与类型 / trait / impl / namespace / methods 声明的左花括号 `{` 留在头部行尾，前置一个空格；`else` / `else if` 接在上一右花括号同行：`} else {`；`do` 与结尾写作 `} while (cond);` |
| L5 | `switch` 的 `case`/`default` 各占一行；`match` 每条臂各占一行，块体臂以 `}` 结束（其后不加逗号），表达式臂以 `,` 结束 |
| L6 | 不给单语句控制体自动增删花括号（1.x MVP 不做结构改写） |

### 3.3 括号

| # | 规则 |
| --- | --- |
| B1 | 同一行的块左花括号前恰有一个空格（`if (x) {`、`struct A {`、`impl X {`）；空块写作 `{}` |
| B2 | 圆括号 / 方括号内侧不贴空格：`f(a, b)`、`a[i]`；逗号、分号前不空格，逗号后一个空格（`for (i = 0; i < n; i++)`） |
| B3 | 花括号初始化器：单行写作 `{ a, b }`（内侧一个空格，空初始化器 `{}`）；多行时每元素一行、缩进 +4，闭合 `}` 对齐起始行 |
| B4 | 类型实参 / 泛型尖括号 `<...>` 内侧不贴空格（`Vec<T>`、`Map<K, V>`） |
| B5 | 不在字符串、字符字面量、注释内部套用 B1～B4 |

### 3.4 非目标（1.x MVP 冻结不做）

- 不按行长折行/合并表达式，不调整行内对齐空格或运算符间距；
- 不重排声明/字段/参数顺序，不改注释文字，不改宏与预处理文本；
- 不增删 token、花括号或分号，不做任何语义改写；
- 行内空格与跨行对齐的精细化留待 2.0 及以后的新决定。

## 4 落地与验证

- **现在**：MVP 层可用（`tools/ct_fmt.py --write/--check`）；`test/ast/lang69_fmt.sh`
  固定 M1～M7 与本文要件。
- **首次全量锁形**（`LOCK-SHAPE1`，原 01-28～02-03）：✅ 2026-12-31 已完成——MVP 层
  全量固化 + seed 两轮逐字节 + `lang73-census.tsv` 重 pin；棘轮挂 `tools/check.sh
  fmt-lock` / `check-all` 13k / 接线负例 `test/gates/lang69_fmt_wiring.sh`。
- **Ct 版 `ct fmt`**（原窗 02-04～08，D-77）：✅ 2026-12-31 已完成——复用
  `lex::Lexer` 实施 §2 + §3，入口 `ct fmt [--write|--check] FILE...`；夹具
  `test/ast/lang69_fmt_ct.sh`（布局/幂等/模式/语义不变）接 `check-ast`；
  seed 两轮逐字节。随后 LANG-74 迁移用 `ct fmt` 自归一化。
- **终锁窗**（03-19～03-30）：复核 methods / unsafe 新语法面覆盖并最终锁形。
