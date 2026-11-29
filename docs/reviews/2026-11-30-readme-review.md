# README 重新评审（2026-11-30）

| 项 | 值 |
| --- | --- |
| 基线 | `be074d6a`（复核时 HEAD；首次评审基线 `afb9efe0`） |
| 日期 | 2026-11-30 |
| 席位 | REVIEW |
| 对象 | [README.md](../../README.md)（276 行）、[README.en.md](../../README.en.md)（277 行） |
| 范围 | 只评审，不改 README |

## 0. 结论

**这一版已经合格，结构问题基本解决。** 不再是上一版“600 行 showcase 埋住 Quick Start”的形态：

- 276 行，TOC 完整；
- 顶层 `##`，Quick Start 在 L37；
- Showcase 前三个是纯 Ct（trait/String、ADT/match、泛型）；
- C 互操作移到 §7 高级节；
- 英文镜像 277 行，结构同步；
- docs map、生态/工具、兼容性、构建/测试/贡献、许可都在。

复核时发现旧报告的三个 P1 已经在 README 中修复：首屏改成 `"Hello, Ct!".println();`、§3 补了
`core::CharStr`、§8 改成 `std::str::CharStr → core::CharStr` 口径。因此本报告已按当前 README 更新；
**仍未解决的是开篇/口号（§1）与少量 P2。**

| 维度 | 分 | 说明 |
| --- | ---: | --- |
| 结构/导航 | 4.5 | TOC、h2、Quick Start 前移、Showcase/高级节分层都成立 |
| 首屏样例 | 4.5 | 已改为 `"Hello, Ct!".println();`；`String` owning 版本已移到 §4.1 |
| 最新特性同步 | 4.5 | §3 已列 `core::CharStr`，§8 已补 std 0.20→core→std 0.21 链 |
| 语言项目完整性 | 4.0 | requirements/状态/生态/工具/贡献/安全都有；可再补一点平台/安装细节 |
| 双语一致性 | 4.5 | 中英 276/277 行、同结构，check-docs 的 EN 链接通过 |

### 旧结论与当前 README 对账

| 旧报告项 | 当前 README | 结论 |
| --- | --- | --- |
| Hello World 仍用 `String` + `release` | L53 已是 `"Hello, Ct!".println();` | **已解决** |
| §3 字符串行缺 `CharStr` | L69 已列 `core::CharStr` / NUL / 零 import | **已解决** |
| §8 仍是旧改名口径 | L245–246 已写 `std::str::String → std::str::CharStr → core::CharStr` | **已解决** |
| README 260 行 | 当前 276 行（英文 277 行） | **更新** |

## 1. 开篇保持短，把“痛点的细节”放到 §1

你说得对：开篇不该再扩成五段。**开篇只负责“一句话价值主张 + 一句痛点”，细节放 §1「Ct 是什么」。**

当前 L6–12 的问题不是长度，而是内容分配：

- 先讲 `source-to-source`、vtable、`_self`，像编译器实现摘要；
- `--check-level` 是构建配置，不该占语言第一印象；
- “不自称 C 超集”是兼容性边界，应该留给 §8；
- C 的痛点没有出现，读者不知道 Ct 为什么存在。

### 1.1 建议的开篇：battle 的 B + 定义

口号已由 [battle/readme-tagline-1](../../battle/readme-tagline-1/verdict.md) 条件接受为 B；首屏按下面两行落地：

```text
> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。
```

这版只保留：

- B 作为钩子；
- 一句定义：trait/泛型/ADT/String/Result + `.ct` 源文件 + 普通 C + C ABI + 渐进接入；
- **不出现**：`source-to-source`、vtable、`_self`、`--check-level`、C 超集声明。

B 的强制条件见 §1.6；详细 C 痛点仍放 §1，不塞进首屏。英文 README 同步为等长两行。

### 1.2 细节应该放 §1「Ct 是什么」

§1 现在只有 2 行 + 2 个 bullet，信息量偏少；把“C 的税”放在这里最合适。建议 §1 改成：

```text
## 1. Ct 是什么

Ct 是一个 source-to-source 编译器，目标不是取代 C，而是把 C 缺少的现代抽象补上：
用 trait / impl / use 描述行为，用 String / Str、切片、ref / out、Box、ADT / match 写日常代码，
再把这些展开成可读的普通 C。

### 1.1 传统 C 的税

| 在 C 里要手写 | 具体成本 | Ct 的对应 |
| --- | --- | --- |
| 接口 / 多态 | struct Vtbl + 函数指针 + void *self + 强转；每加一个实现都要改 vtable 和包装 | trait / impl / use，vtable 自动生成 |
| 字符串 / 数组 | NUL + strlen / strdup / free；T *a, int n 成对传；切片手算指针 | String / Str / T[]，.len 与借用视图 |
| 所有权 / 清理 | malloc/free 顺序、每个错误出口重复 release、goto cleanup | own / Drop / defer / errdefer，清理边生成 |
| 错误 / ADT | 返回码 + out 参数 + goto；tag + union + switch + default，缺穷尽检查 | Result/?/errdefer；ADT + 穷尽 match |
| 泛型 / 容器 | 宏、void*、每种类型重写；realloc / capacity / 元素释放自己维护 | 泛型单态化；Vec / Map / Option / Result |

C 的极简、可预测与 ABI 是优点；问题在于项目变大后，这些手写样板从一次性成本变成持续维护成本。
Ct 不试图消除 C 的边界，只是把日常抽象、字符串、所有权和错误路径的样板收进语言。

### 1.2 取舍

- **不是 C 超集**：C 核心透传，但函数式宏、strict C 边界下的直接 `#include` 等不承诺。
- **不是内存安全语言**：它减少样板和约定负担，不替代审查 / ASan / 测试。
- **保留 C ABI**：生成物是普通 C，可链接现有 C 库，也能从一个文件渐进接入。
```

当前 README 是 276 行，§1 现有约 9 行；这版 §1 约 30 行，替换后约 297 行，仍低于 300。
如果不想接近上限，可压缩 §3 的能力表（§1 已承担“为什么”，§3 可只留一行能力索引）。

### 1.3 位置映射

| 内容 | 放哪 |
| --- | --- |
| B 口号 + 一句定义 | 开篇 L5–L8，两段 |
| 五类手写成本的细节 | §1.1 表格（不是首屏） |
| Ct 的能力清单 | §1.2 短列表；§3 保留索引 |
| 不是 C 超集 / 不是内存安全 | §1.2 或 §8，不要占开篇 |
| `ct build --check-level` | §2 快速开始 / §9 命令段 |
| C 互操作细节 | §7 高级节 |

### 1.4 结论

**开篇保持现在的“大小”，只换内容：B 口号 + 一句定义；C 的痛点与例子放 §1。**
**详细解析不放在 title 下面。** 这样既不打散首屏节奏，也不会让 README 为了讲清楚而变成长文。

### 1.5 Battle 结果：B 条件接受，不再把 A 排第一

口号问题已经过独立 battle，结论是：

- [battle/readme-tagline-1/verdict.md](../../battle/readme-tagline-1/verdict.md)
- `verdict: modified` — **B `A modern way to write C.` 条件接受**；
- A `Modern C, still C.` 因 J-1 不成立（“Modern C”新标准歧义 + “still C”超集暗示）；
- C `Modern abstractions, plain C.` 因 J-3 不成立（自带压缩定义，抢了定义句的活）；
- D 无口号，因 J-3 不成立（首屏重新变回实现摘要）。

B 的胜点不是“更燃”，而是：

- 它把 `modern` 放在 **way** 上，不评价 C 本身；
- C 在宾语位：是“多一种写法”，不是“另一个 C / 更好的 C”；
- 它把定义的位置让给下一句，符合“口号 + 一句定义”的首屏分工。

### 1.6 落地条件：CB-1…CB-5

B 必须与定义句成对使用，否则不成立：

1. **CB-1**：口号与定义句相邻，不能拆开；
2. **CB-2**：定义句同时写 `.ct` 源文件与“普通 C”；
3. **CB-3**：禁止把 B 单独用在 About、包描述、单行幻灯片等没有定义句的地方；
4. **CB-4**：不能删除 `README.md:242` 的“不超集”与 `ct-compat` 说明；
5. **CB-5**：中英两份 README 同改；中文侧保留英文品牌句，不单独直译。

**落地文案：**

```text
> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。
```

回退顺序：C `Modern abstractions, plain C.` → A `Modern C, still C.`（仅成对、禁单行）→ D。

## 2. 已解决：Hello World 已使用 core `CharStr`

当前首屏（`README.md:53`）已经是：

```ct
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

旧报告的 P1 已关闭；`String` + `release()` 已移到 §4.1“拥有型字符串”小节，用来解释 owning。
不要再写 `import std::str::CharStr;`：`CharStr` 已在内置层 core，std 0.20 的单元只是迁移窗口。

## 3. 已解决：§8 已改为 `core::CharStr` 口径

当前 §8（`README.md:245–246`）已经写：

```text
std::str::String → std::str::CharStr（std 0.20）→ core::CharStr（v1.2 起零 import）；
std 0.21 删除包内 CharStr，迁移期 core 遮蔽并 warn。
```

旧报告的 P1 已关闭。`README.md:242` 的“不超集”仍在，CB-4 不受影响。

## 4. 已解决：§3 已列 `core::CharStr`

当前 §3（`README.md:69`）的字符串行已经包含：

```text
String 拥有 / Str 借用 / core::CharStr 是 char * 的宿主映射（NUL 终止、零 import）；
Str / String 以 {ptr,len} 为契约；print()/println() 三族按 C 格式串在首个 \0 截断
```

旧报告的 P1 已关闭。**注意当前语义已经和旧报告不同**：三族 `print`/`println` 都按 C 格式串在首个
`\0` 截断，不要再写成“`Str` 按 len 写全字节”的旧口径。

## 5. P2：其他小项

- README 当前 276 行（英文 277），略高于建议的 180–240，但低于 G4 的 300 行上限；可接受。
- 几处表格行很长（§3 的 capability 行），不影响正确性，但可读性一般。
- §9 已覆盖 8 道门禁、`check-docs`、`check-warnings`、feature matrix、seed；很好。
- §1 的“ADT/match 见 §4.73；ADT 见 §18；kind 判别见 §6”略重复，可压缩成一句。
- 英文 README 与中文结构一致；首屏口号/§1 改写时需同步 `README.en.md`。

## 6. 保留的优点

1. **结构正确**：TOC、Quick Start 前移、Showcase 与 C 互操作分层。
2. **样例纯 Ct 优先**：§4.1/4.2/4.3 不再先教 `char *`/shim/C 边界。
3. **生态可见**：§6 明确 `ct-pkg`/`std`/`ct-vscode`/dist，不再把 std 藏起来。
4. **贡献/安全入口**：§9 有 issue、邮件、门禁命令。
5. **双语镜像**：276/277 行对齐，check-docs 的 EN 结构校验通过。

## 7. 结论与建议顺序

1. 首屏口号按 battle 结果：B `A modern way to write C.` + 定义句，满足 CB-1…CB-5；
2. 首屏定义句与 §1 的痛点展开按 §1.1–§1.3 改写；
3. 同步英文 README；
4. 其他项（Hello World、§3、§8）已经在当前 README 中修复，无需重复改；
5. 276/277 行可接受；若要压缩，再拆 §3 的长表格行。

**总体：README 结构评审通过；旧报告的三个 P1 已关闭，当前只剩开篇/口号与少量 P2。**
