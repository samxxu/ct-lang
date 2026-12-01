# 生成 C 质量评审报告（2026-12-02）

| 项 | 值 |
| --- | --- |
| 基线 | `db7190a0`（v1.2.0） |
| 日期 | 2026-12-02 |
| 席位 | REV（只读评审；未改代码） |
| 对象 | `ct` 发射的 C 代码：默认 `ct build` 多 TU 与单文件 `--emit-c` 两种模式 |
| 语料 | 15 个代表性样例（greeter、market、泛型、错误处理、defer、切片、ADT、固有 impl、函子、trait 默认方法、atomic、String 所有权），合计约 1.1 万行生成 C |
| 工具 | macOS + Apple clang 21.0.0；`-std=c99/c11`；`nm`、`clang-format 21.0.0` |
| 结论 | **默认 build 模式基本可读（3/5）；单文件 `--emit-c` 不可读（2/5）**。功能正确、可编译，但“编排”和“脚手架泄漏”让手写 C 的人第一眼就皱眉。建议先上 4 道自动门禁，再按 P1 清单改造发射器 |

> 说明：本报告只做评审与门禁设计，不含修复代码。所有生成物与命令在 `/tmp` 隔离目录完成，仓库文件未改动。

---

## 1. 直白结论

用一个手写 C 的人的标准看：

- **默认 `ct build` 的产物**：`greeter.c` 只有 84 行，含 `#line` 指回 `.ct`，运行时在独立的 `Str.c` / `String.c` / `Vec.c`，结构像人分层写的。**可以读**，但 `__ct_sret7` 裸块、重复声明、`.age = age  ,` 的空格会让人觉得“机器生成”。
- **单文件 `--emit-c` 的产物**：同一个 greeter 变成 1,381 行，其中约 1,350 行是内嵌运行时前奏，`main` 在第 1,371 行，业务代码只占 3%。**读不下去**——不是风格差，是“用户代码被埋了”。

真正的差距集中在四件事：**运行时是否下沉**、**sret/defer 脚手架是否泄漏**、**重复与空格是否归一**、**符号与 const 是否干净**。

---

## 2. 两种发射模式必须先分开

| 维度 | 默认 `ct build` | 单文件 `--emit-c` |
| --- | --- | --- |
| 产物结构 | 每单元一个 `.c` + 头文件；greeter 主 TU 84 行 | 单一 `.c`，运行时合并进来，greeter 1,381 行 |
| 用户代码位置 | 文件主体 | 约 1,371 行处（前 3% 之外） |
| 回溯源文件 | 有 `#line 1 "<path>.ct"` | 仅个别样例有，其余无 |
| 重复 `#include` | 少量（每 TU 各自需要） | 明显：`<stdlib.h>` ×4、`<string.h>` ×3 |
| 固定前奏占比 | 0（已拆到 `Str.c` 等） | 约 85% |
| 适用场景 | 日常构建、调试 | 分发单文件、C 侧嵌入阅读 |

**结论**：可读性门禁不能只测一种模式。单文件模式需要“前奏预算”与“用户代码前置/可定位”两条硬约束；默认模式则要防“符号泄漏”和“脚手架”。

---

## 3. 可读性评分

| 维度 | 分（1–5） | 依据（实测） |
| --- | --- | --- |
| 文件头与整体结构 | **2** | 单文件模式前 200 行仅 5–6 行用户代码；`struct Person` 夹在运行时类型之间；默认模式 84 行结构尚可 |
| 命名 | **3** | `Person_Greeter_greet`、`Stack_int_push` 可读；`sort__ct1`、`Slot_get$structStr` 不可读 |
| 缩进与排版 | **3** | 4 空格、K&R、无 tab/尾空格、无 CRLF；但函数体内列 0 裸块每文件 9–25 处，最长行 295 列 |
| 类型书写 | **3** | 统一 `struct X`、无 typedef；`T * name` 118 次 vs `T *name` 100 次 |
| 注释 | **1** | 每文件仅 2–4 行头注释；shim 原文的 32 行说明被丢弃；单文件模式无 `.ct:NN` 回溯 |
| 冗余与重复 | **2** | 7 个 String 样例各抄约 1,350 行运行时；同一原型声明 4 次；重复 include |
| 惯用写法 | **2** | GNU 语句表达式、sret 脚手架、双 release、cast-qual 13 条 |

---

## 4. 具体发现

### 4.1 P1

| ID | 位置（生成 C） | 证据 | 影响 | 改进 |
| --- | --- | --- | --- | --- |
| CQ-1 | 单文件模式全部 String 样例（如 `01_greeter.c:6-1360`） | 固定运行时约 1,350 行；前 200 行中用户仅 6 行 | 用户找不到业务代码，第一印象即“生成物” | 单文件模式把运行时移到文件尾，或提供 `--emit-c=user-only` + link 运行时 |
| CQ-2 | `01_greeter.c:60-84`、`45`/`46` 多处 | `{ struct Person __ct_sret7 = p; ... return __ct_sret7; }` 顶格裸块；`main` 末尾 `return __ct_sret8;` | 结构像损坏的 C；sret 是编译器内部细节 | 用具名局部变量 + 普通 `return` 替代 sret 块 |
| CQ-3 | `42_defer.c:13-29` | `return` 之后又复制一遍 flush/close，23–28 不可达 | 像复制粘贴错误，死代码 | 返回路径只发一次 defer |
| CQ-4 | `53_match_adt.c:1354-1355` | `String_release(&body);` 连写两行 | 像 double free | 显式 release 后抑制自动 drop |
| CQ-5 | `46_result_try.c:1663` | `long v = ({ ... });`，内部语句列 0 | GNU 扩展，`-pedantic-errors` 直接失败 | 展开为临时变量 |
| CQ-6 | 全语料 `nm -g` | hello world 导出 **57** 个全局 `T` 符号（`_Str_*`、`_String_*` 等） | 两个 Ct 产物无法直接同链；C 宿主嵌入时污染命名空间 | 非 `pub` 符号一律 `static`，保留符号统一 `ct_` 前缀 |

### 4.2 P2

| ID | 位置 | 证据 | 改进 |
| --- | --- | --- | --- |
| CQ-7 | `40_str_ownership.c:64,75,79,503` | `String_retain` 原型声明 4 次 | 每 TU 去重 |
| CQ-8 | `01_greeter.c:21-23` | `<stdlib.h>` ×4、`<string.h>` ×3 | include 去重 |
| CQ-9 | `01_greeter.c:81-125`、`59:656` | `__attribute__ ( ( unused ) )` 315 处（正常写法 155 处）；`$` 出现在标识符 | shim 原文照搬；`$` 改 `_` |
| CQ-10 | `01_greeter.c:1364`、`73:59` | `.v = 7 ,`、`.age = age  ,` 空白不统一 | 统一 `, ` 与 `.f = v` |
| CQ-11 | `40:1674`、`21:65` | `cast-qual` 13 条、`discards-qualifiers` 3 条，根因 `struct Str { char *ptr; }` | 改 `const char *` |
| CQ-12 | `01:225` 等 | `self` 0/45 带 `const`；`_self = (struct X *)self` 400 次自转换；`__ct_*` 249 处保留标识符 | 只读 `self` 用 `const`；内部名改单下划线 |
| CQ-13 | `01:1-2`、`51:48` | 仅 2 行头注释；无 `.ct:NN`（默认 build 有 `#line`，单文件模式常丢） | 每函数加 `#line` 或 `/* file.ct:NN */` |
| CQ-14 | `40:1684`、`45:1486` | 错误策略四套并存（abort/exit/返回 0/Result）；`(*p)=…` 先于 `if(p)` | 统一策略；先判空 |
| CQ-15 | 单文件模式 banner | 写死 `CT_CORE_DIR` 绝对路径；同机两次逐字节一致，跨机不可复现 | 路径相对化并纳入确定性门禁 |

### 4.3 P3

- 最长行 295 列（`67:109`）、217 列（`02:1505`）；>120 列占 0.37%。
- 头文件 guard 用 `STR_H` / `VEC_H`，无 `CT_` 前缀。
- 恒等宏 `#define ct_str_append_lit(dst, s, n) ct_str_append(dst, s, n)`。
- 前置声明冗余（`static struct Person person(...)` 在定义前再声明一次）。
- `String_retain(&(name))` 多余括号。

---

## 5. 警告面实测

对 15 个单文件样本（全部可独立编译）跑两档：

| 类别 | T1（`-Wall -Wextra -Wpedantic`，c99） | T2（T1 + shadow/conversion/sign-conversion/missing-prototypes/strict-prototypes/cast-qual/write-strings） |
| --- | --- | --- |
| C11 扩展（`_Atomic`） | 25 | 25（c11 下 0） |
| cast-qual | 0 | 13 |
| discards-qualifiers | 0 | 3 |
| `$` 标识符 | 2 | 2 |
| strict-prototypes | 1 | 1 |
| GNU 语句表达式 | 1 | 1 |
| **合计** | **29** | **45**（c11 下 20） |
| 有警告 / 干净 | 6 / 9 | 8 / 7 |

**结论**：默认档已经不是“零告警”，但数量可控、类别集中（const 缺失是主因）。`-Wmissing-prototypes` 全程 0 条，说明它抓不到“过度导出”，符号可见性必须用 `nm` 另设门禁。

---

## 6. 门禁设计

### 6.1 可自动化（建议先上 4 道）

| 门禁 | 判据（命令） | 阈值 | 说明 |
| --- | --- | --- | --- |
| **G1 警告清零** | 对语料每个生成 C 跑 `cc -std=c11 -c <f> -o /tmp/x.o -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wsign-conversion -Wcast-qual -Wwrite-strings -Wstrict-prototypes -Wunreachable-code` | 新增 0；首期允许 `-Wall -Wextra -Wpedantic` 为 0，扩展集按 baseline 递减 | 现成命令，今日可开；先修 cast-qual 13 条 |
| **G2 符号可见性** | `nm -g --defined-only <exe> \| awk '$2=="T"{print $3}'` | 仅 `main`（库产物仅 `pub` 符号） | 现状 57 个，必须收敛；零依赖、大收益 |
| **G3 确定性** | 同输入 `--emit-c` 两次到不同目录，路径归一后 `cmp` | 逐字节一致 | 同机已通过，需先去掉绝对路径 |
| **G4 结构 lint** | 脚本扫描生成物：重复 `#include`、重复原型、`$` 标识符、`__ct_sret`/`__ct_ret` 残留、列 0 裸块、行宽 >120 比例、单文件前奏占比 | 重复 0；`__ct_sret` 0；裸块 0；行宽 ≤0.5%；前奏占比 ≤20% | 每条都能写成 10 行 awk/grep，适合做回归 |

### 6.2 半自动（先建 baseline，再 ratchet）

| 维度 | 判据 | 说明 |
| --- | --- | --- |
| 格式固定点 | `clang-format --dry-run -Werror`（项目提供 `.clang-format`） | 现状 15/15 漂移；建议先只对“生成物格式”定规则，再逐步归一 |
| const 正确性 | `-Wcast-qual -Wwrite-strings` 计数 | 与 G1 合并即可 |
| 前奏体积 | 单文件模式 `wc -l` 的运行时行数 / 总行数 | 先定量，再决定是否拆 |
| 回溯标记 | 每个生成函数前是否有 `#line` 或 `/* file.ct:NN */` | 可脚本检查存在性，信息量仍需人看 |

### 6.3 只能人工评审

- **命名好不好**（`sort__ct1` 是否可接受、`$` 是否刺眼）。
- **分区叙事**：用户代码是否在读者期望的位置、注释是否讲清了“为什么”。
- **惯用写法取舍**：`struct X` vs typedef、`const` 放在哪一侧、聚合初始化是否指定成员。
- **“像不像人写的”整体观感**：建议每季度抽 3 个样例，由不参与发射器开发的人按清单打分。

### 6.4 落地方式建议

1. 新增 `selfhost/check-codegen-quality.sh`，输入为语料清单，输出 G1–G4 四项计数与失败明细。
2. 接入 `check-all.sh` 为硬门禁（G1/G2/G3），G4 先软后硬。
3. 维护 `test/codegen-baseline.tsv`：记录每项的当前计数，只允许下降；升级阈值需在评审报告里写明理由。
4. 生成物 golden 抽样：固定 3 个样例的 C 快照入库，发射器改动需人工看 diff——这是“读得下去”的唯一长期防线。

---

## 7. 改进路线图

**P1（先做，直接影响第一印象）**

1. CQ-1 单文件模式：运行时后置或拆出；至少让用户代码出现在前 100 行内。
2. CQ-2/CQ-3/CQ-4：清 sret 裸块、不可达 defer、双 release。
3. CQ-6：非 `pub` 符号 `static` 化 + `ct_` 前缀。

**P2（随门禁一起收敛）**

4. CQ-7/CQ-8/CQ-9：原型与 include 去重、shim 原文照搬（可一次消掉大半 `__attribute__ ( (` 与注释丢失）。
5. CQ-10/CQ-11/CQ-12：空白归一、`const char *`、只读 `self` 加 `const`。
6. CQ-13：单文件模式补 `#line`。

**P3（ polishing）**

7. 行宽、guard 前缀、恒等宏、冗余前置声明。

---

## 8. 未覆盖声明

- 仅 macOS + Apple clang 21；未测 gcc、MSVC、`-O2`。
- 语料 15 个，未覆盖多单元库产物、包管理器产物、freestanding/裸机产物。
- 警告数字随编译器版本变化；本报告给的是“类别与量级”，不是跨平台基线。
- 可读性评分为评审员观感，非用户实验；未做“C 程序员盲读”可用性测试。
- `clang-format` 可用但项目尚无 `.clang-format`，格式门禁的具体规则需另行定稿。

---

## 附录 · 复现命令

```
sh selfhost/seed-ct.sh build /tmp/cqual/bin/ct
CT_CORE_DIR=$PWD/lib/core /tmp/cqual/bin/ct --emit-c examples/01_greeter/greeter.ct -o /tmp/cqual/samples/01_greeter.c
cd /tmp/cqual/buildtest && CT_CORE_DIR=$PWD/lib/core /tmp/cqual/bin/ct build $PWD/examples/01_greeter/greeter.ct -o ./app
nm -g --defined-only ./app | awk '$2=="T"{c++} END{print c}'
cc -std=c11 -c <f>.c -o /tmp/x.o -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wcast-qual
```
