# 文档样例命名评审：非 `snake_case` 的方法/函数

| 项 | 值 |
| --- | --- |
| 基线 | `66cc9f26` |
| 日期 | 2026-11-29 |
| 席位 | REVIEW |
| 范围 | 活跃文档中的可执行/展示样例（README、tutorial、guide、idioms、patterns、memory-guide、glossary、language-spec、design、examples） |
| 判据 | [language-spec §5.1](../language-spec.md#51-源码命名约定语言--标准库--ct-pkg稳定契约)：函数/方法必须 `snake_case`，任何标识符位置不使用小驼峰 |

## 0. 结论

**存在，而且不只是“风格不统一”：`tutorial` 的 std 示例仍在教 pre-0.20 的旧 API，很多名字在 std 0.20.0 已经不存在。**

按严重度：

| 级别 | 位置 | 问题 |
| --- | --- | --- |
| **P0** | [`docs/tutorial.md`](../tutorial.md)（及 `.en` 镜像） | `checkEqInt` / `readFile` / `codepointCount` / `toLower` / `toUpper` / `toInt`；旧 API 与现行 std 0.20.0 不一致 |
| **P1** | [`docs/glossary.md`](../glossary.md) | `a.toInt()` 示例 |
| **P1** | [`docs/language-spec.md`](../language-spec.md)（及 `.en`） | `toUpper` 的 `mut` 示例；`someIface` 变量名 |
| **P2** | [`docs/design/primitive-methods.md`](../design/primitive-methods.md) | 设计表仍用 `toInt` / `startsWith` / `toUpper` / `toLower` 等旧名 |
| **P2** | [`examples/wave1-demo/src/main.ct`](../../examples/wave1-demo/src/main.ct) | `hal::Clock.nowMs()`（CI-only 样例） |
| 不判违规 | §5.1 的命名表、历史 `docs/history/**`、`battle/**`、`docs/phases/**` | 反例清单/历史证据，保留原样；不是可复制样例 |

## 1. 文档总表（逐份核对）

| 文档 | 结论 | 说明 |
| --- | --- | --- |
| [README](../../README.md) | 未发现 | 当前代码块没有小驼峰函数/方法 |
| [tutorial](../tutorial.md) / [tutorial.en](../tutorial.en.md) | **P0** | 旧 std 示例：`checkEqInt` / `readFile` / `codepointCount` / `toLower` / `toUpper` / `toInt` |
| [guide-for-c-programmers](../guide-for-c-programmers.md) | 未发现 | C 侧示例是 C 名称，Ct 侧为 snake |
| [idioms](../idioms.md) | 未发现 | 值优先；C 段只作边界对照 |
| [patterns](../patterns.md) | 未发现 | 纯 Ct 代码，snake |
| [memory-guide](../memory-guide.md) | 未发现 | `own` / `Drop` 示例用 snake 名称 |
| [glossary](../glossary.md) | **P1** | `a.toInt()` |
| [language-spec](../language-spec.md) / [language-spec.en](../language-spec.en.md) | **P1** | `toUpper`、`someIface`（§5.1 的反例表除外） |
| [design/primitive-methods](../design/primitive-methods.md) | **P2** | 设计表仍用 `toInt` / `startsWith` / `toUpper` / `toLower` |
| [docs/snippets](../snippets/README) | 未发现 | 当前 snippet 没有小驼峰函数/方法 |
| [examples](../README.md) | **P2（CI-only）** | `examples/wave1-demo` 的 `hal::Clock.nowMs()` |

历史目录（`docs/history/**`、`battle/**`、`docs/phases/**`）保留旧名，是历史证据，不纳入本报告。

## 2. P0：tutorial 的 std 示例

### 2.1 具体位置

[`docs/tutorial.md`](../tutorial.md)：

| 行 | 代码 | 现行 std 0.20.0 的名字 |
| --- | --- | --- |
| L588 | `a.toInt()`（`CStr` 映射示例） | `to_int` |
| L911–912 | `tp->checkEqInt(...)` | `tp->check_eq_int(...)` |
| L944 | `tp->checkEqInt(...)` | `tp->check_eq_int(...)` |
| L952 | `path.readFile(buf, 64)` | `path.read(buf, 64)` |
| L955 | `s.codepointCount()` | `s.count_codepoints()` |
| L961–962 | `"abc".toLower()` | `lowercase(out, cap)`；不是 `toLower` |
| L964–965 | `Utf8Ops.codepointCount()` | `Utf8Ops.count_codepoints()` |

英文镜像 [`docs/tutorial.en.md`](../tutorial.en.md) 同样有：

```text
checkEqInt, readFile, codepointCount, toLower, toUpper
```

### 2.2 为什么是 P0，不只是命名

`std 0.20.0` 的实际 API 已经是 snake_case：

- `std::test::Test`：`check_true` / `check_eq_int` / `check_eq_str`；
- `std::fs::FsOps`：`read` / `write`，不是 `readFile`；
- `std::utf8::Utf8Ops`：`count_codepoints`，不是 `codepointCount`；
- `std::str::CharStr`：`to_int` / `find_char` / `starts_with` / `lowercase` / `uppercase`，没有 `toInt` / `toLower` / `toUpper`。

所以这些 tutorial 代码不只是“命名不合规”，而是**照抄会编译失败**。§5.1 还明确写了：

> 小驼峰存量名（如 `findChar`、`startsWith`、`readFile`、`codepointCount`）不进入保留名：
> 它们只适用下文的「存量按包节奏清理」，不豁免大小写规则。

tutorial 却把它们当作现行 API 教学，这是文档与包 API 的双重漂移。

### 2.3 建议改写

```ct
tp->check_eq_int("ct".len(), 2, "len");
tp->check_eq_int("a".concat("b", buf, 32), 0, "concat");

path.read(buf, 64);
int cps = s.count_codepoints();

// 大写：当前 CharStr 是写缓冲区的形态，不是原地 toUpper
buf.uppercase(16);
```

`fs` / `utf8` 的完整签名以 `std 0.20.0` 包内 `README.md` 为准；不要凭旧教程猜参数。

## 3. P1：glossary 的 `a.toInt()`

[`docs/glossary.md`](../glossary.md) L63：

```text
... `a.toInt()` → `atoi((a))`
```

`toInt` 是 pre-0.20 的旧名；当前 `CharStr` 的名字是 `to_int`。这是术语页里的展示样例，读者会直接复制。

**建议**：改为 `a.to_int()`；如果这里只是历史上的 `CStr` 映射示例，应换成一个仍存在的 snake 方法，
或标注“旧名，仅历史说明”。

## 4. P1：language-spec 的示例

### 4.1 `toUpper` 的 `mut` 示例

[`docs/language-spec.md`](../language-spec.md) L841/L845：

```ct
int toUpper() mut;
...
char buf[8]; buf.toUpper()
```

`toUpper` 不是现行方法名，也违反 §5.1。这里是在讲 `mut` 修饰符，不必使用真实 std 方法；应改成
snake 名称（如 `int write_bar() mut;` / `buf.write_bar()`），或改成 `uppercase` 的现行签名。
英文镜像 [`docs/language-spec.en.md`](../language-spec.en.md) 同步修改。

### 4.2 `someIface` 变量

[`docs/language-spec.md`](../language-spec.md) L4393：

```ct
s.x = &someIface;
```

`someIface` 是小驼峰变量名，违反 §5.1 的变量/字段规则。应改为 `some_iface`。
这不是函数名，但同一命名契约，且是规范正文示例，建议一起修。

## 5. P2：design / examples 的旧名

### 5.1 `docs/design/primitive-methods.md`

该设计表仍写：

```text
toInt, startsWith, toUpper, toLower, equals, contains, indexOf
```

如果它是**已实施的设计记录**，应标注“历史设计，API 已改为 snake”；如果仍作为现行设计参考，
必须全部改成 §5.1 的名字。当前与 `std 0.20.0` 的 `to_int` / `starts_with` / `lowercase` /
`uppercase` 不一致。

### 5.2 `examples/wave1-demo`

[`examples/wave1-demo/src/main.ct`](../../examples/wave1-demo/src/main.ct)：

```ct
t1 = hal::Clock.nowMs();
```

`nowMs` 是外部 `hal` 包的旧 API；这个样例只在 CI 跑，不在 README/tutorial 中。仍建议：
- 若 `hal` 已提供 `now_ms`，更新样例并重生成 corpus pin；
- 若尚未提供，在样例头注明“外部包旧名，待包 API 迁移”，并把它从“推荐写法”中排除。

## 6. 不判违规的项

以下不是本轮缺陷：

- §5.1 的命名表里故意列出的 `readFile` / `ReadFile` / `parseJSON` 等反例；
- `docs/history/**`、`battle/**`、`docs/phases/**` 的历史记录（只要它们是历史证据，不改写）；
- C 互操作中的 libc 名（`printf` / `puts` / `strlen` 等）以及真正的外部 C API；
- 类型名（`CharStr` / `Utf8Ops` / `HTTPEntry` 这类 PascalCase）；
- 专有名词与外部工具名（`macOS` / `nRF52840` / `lowSpeedTime` 等）。

## 7. 建议的修复顺序

1. **tutorial 的 std 示例**（P0）：先按 std 0.20.0 的实际 API 改写；英文镜像同批；
2. **glossary**（P1）：`toInt` → `to_int`；
3. **language-spec 的 `toUpper` / `someIface`**（P1）：改成 snake 示例；
4. **design/primitive-methods**（P2）：标历史或改 API 表；
5. **examples/wave1-demo**（P2）：迁移 `nowMs` 或标注外部旧名；
6. 可选：在 `check-docs` 加一个“文档代码块中的小驼峰标识符”检查，允许 C/专有名词 allowlist；
   这能防止下一样例再漂移。

## 8. 一句话结论

**文档里的非 snake_case 不是零星风格问题，而是 std API 迁移未同步到 tutorial。**  
先把 tutorial 的旧 std 示例改成 0.20.0 的实际 snake_case API，再看 glossary / spec 示例；否则读者复制就会编译失败。
