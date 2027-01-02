# v0-PH-46–v0-PH-52 定稿主张（主张席）

> **角色**：主张席。只做目标核验、边界划定、判据可执行化、依赖排序、工时与风险判断，**不写实现**。
> **范围**：`docs/phases/v0-PH-46/card.md` … `phase52.md` 七张卡，以及 [总计划](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-plan.md) 的
> §0.1 / §3 / §6 / §11。本文不改任何卡、不改 `selfhost/` / `test/` / `examples/` / `docs/language-spec.md`。
> **基线**：仓库 HEAD `24944a48`（`CTC_VERSION 0.44.1`，见 `selfhost/ct-ast/main.ct:36`）；
> `python3 test/docs/check-docs.py` 在本轮开工前 rc=0：
>
> ```text
> check-docs: OK (1184 relative links in 237 files, v0.44.1, 11 hard gates, 10 phase status, 3 适用版本 header(s))
> ```
>
> **证据口径**：每条事实给 `file:line` 或命令加输出。探针只写 `/tmp`，不入仓。
> 引用既有实测时，标「来源：提案/评审 + 文件:行」，不把二手结论当本机复跑。
> **判据用词**：**可执行**＝给出命令与可判定阈值；**不可判定**＝形容词、无目标文件、无基线数字、
> 或与仓库现有门禁能力不符。

---

## 0 结论总表

| 卡 | 结论 | 一句话理由 |
| --- | --- | --- |
| v0-PH-46 | **可定稿** | 修法已能在现有 `inst_elem_foreign` 上闭环，只需把 `MapEntry` 纳入并按「按值元素」设条件；判据补 4 条替换即可签字 |
| v0-PH-47 | **有条件定稿** | `put_owned` 缺「每条目键所有权位」的存放载体（`MapEntry` 只有 key/value、`ct_buf` 无空位）；按本文 D47-3′ 改为「`Str` 键深拷贝、删 `put_owned`」后可签 |
| v0-PH-48 | **有条件定稿** | 卡面把 `try_release_payload` 当成「同判据的第二发射点」，但该函数对指针字段直接早退；需先裁定「纳入或排除」，并补 2615 的原型发射点 |
| v0-PH-49 | **有条件定稿** | `mark_owned` 所在 `Memory` 单元没有表达式类型器，D49-1 必须先写清「哪种调用、怎么解析返回类型」；E49-2 现状已恒真 |
| v0-PH-50 | **可定稿** | 纯库入口、不动 `get`，方向无争议；只需把随机用例改成固定表，并补一条 `try_get` 出参所有权契约 |
| v0-PH-51 | **可定稿** | 缺陷点已可写死（`Expr.h.ct:4352` + `Emitter.h.ct:5024`），S0 只剩「计数」一件事；以选型 A 为默认即可冻 |
| v0-PH-52 | **有条件定稿** | 方案 A 不做参数类型匹配，因此 `v[0]` 必然展开成 `get(0)` 而不是硬错；卡内 E12 与「提示 `get_idx`」必须收缩，R52-2 与 D52-5 需二选一 |

**判据替换共 27 条**（§10 索引），**新增发现 18 条**（§9）。

---

## 1 七卡共通事实（先冻结，免得逐卡重复）

### 1.1 基线 SHA 三处并存

| 位置 | 原文 | 冲突 |
| --- | --- | --- |
| 七张卡各第 5 行 | `**基线**：94556f29（规划提交，CTC_VERSION 0.44.1）` | 把「写计划时的提交」当成开工基线 |
| [phase46.md](../phases/v0-PH-46/card.md) 第 6 行 | `基线取 v0-PH-45 收口提交` | 与上行并存 |
| [总计划](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-plan.md) 第 19–20 行 | `本波在 v0-PH-45 收口后开工` | 与「无硬前置」并存 |

而 `docs/phases/v0-PH-45/card.md:3` 的实际状态是「规划中（已定稿，待项目组签字；**未实施**）」。
**主张**：七卡的 `baseline:` 统一改成「开工时 HEAD（若 v0-PH-45 已收口则含其收口提交）」，
`94556f29` 只保留为「规划基线」并注明不用于红证。否则 T-7 红证的父提交无法唯一确定。

### 1.2 「产物逐字不变」在本仓没有现成比对器

- `selfhost/check-ast.sh:29-30`：`D34: exit status + build + output, not the generated text`。
- `selfhost/check-ast.sh:808`：`Golden .c / .h files are not compared`。
- `selfhost/check-goldens.sh:11-13`：golden 比对只覆盖 **L1**（`selfhost/l1/ctc.ct`）对
  `test/cases/*.ct` 的产物，不覆盖 `ct-ast` 的 `ct build` 产物。

**主张**：凡卡里写「生成物逐字不变 / 逐字节相同」的，一律改成「S0 用基线提交构建一次编译器，
把对照形态的产物存 `/tmp/pNN-base/`；收口用新编译器重生成后 `cmp`」。这条命令可执行、
不落仓、且与 [总计划 §10.3](https://github.com/samxxu/ct-governance/blob/main/docs/design/phase46-52-plan.md) 要求的 `cmp`/`git diff` 一致。

### 1.3 sanitizer 不报泄漏（三张卡自相矛盾）

`selfhost/check-all.sh:12-24` 列出的 11 道硬门禁**不含** `check-sanitizers.sh`；总计划 §10.3 也写明
该脚本 `detect_leaks=0`。因此：

- v0-PH-47 `E47-2`：`ASAN 无 leak / double-free`，
- v0-PH-48 `E48-3`：`无 use-after-free / double-free / leak`，
- v0-PH-49 `E49-1`：`ASAN 无泄漏`，

三条判据都与各自卡内 §8.2 的「不宣称泄漏检测」冲突。**主张**：删除 `leak` 字样，只保留
use-after-free / double-free；泄漏用「显式释放计数器」断言（§10 R5 / R9 / R13）。

### 1.4 实现归属

七卡均写「本仓库只维护判据，实现由外部 harness 执行」（例如 [phase46.md](../phases/v0-PH-46/card.md) 第 4 行）。
本文只评卡，不代写实现；下述「修法」都是给卡定冻结面，不是补丁。

---

## 2 v0-PH-46 — `Map` 元素完整性

### 2.1 目标是否单一

**是。** 一句话：让 `Map<K, 用户 struct>`（按值元素）在 `ct build` 下可编译。
证据：`docs/proposals/ct-json-capability-blockers.md:82-86` 的 `field has incomplete type` 与
`:100-106` 的四种形态对照表，只有 `Map<char *, JsonRef>` 失败。

### 2.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| `MapEntry` 的**定义位置/可见性** | 键白名单、键比较、键所有权 | v0-PH-47 |
| 按值用户 struct 元素的 build 模式完整性 | `Map` API 与 `MapEntry` 字段布局 | 本卡 D46-1 冻结 |
| `--lib` 导出面不回归 | 跨单元 Drop / 指针字段胶水 | v0-PH-48 |
| 四种既有形态零漂移 | 新增「元素必须完整类型」的语言限制 | 明确不引入 |

补一条边界（卡里没有）：**只对「按值存储的用户 struct 元素」改归属**；`Map<char *, US *>`、
`Map<char *, void *>`、`Map<char *, int>` 必须零变化。理由见 §2.5 风险。

### 2.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法（可执行） |
| --- | --- | --- |
| E46-1 | 「输出与单文件模式一致」没有命令 | `"$work/ct-ast" main.ct -o a.c && cc -std=c99 a.c -o a && ./a > a.out`；`"$work/ct-ast" build main.ct -o out && cc out/*.c -o b && ./b > b.out`；`cmp a.out b.out` |
| E46-2 | `check-goldens 82/82` 是魔法数，且该脚本只覆盖 L1（§1.2） | 按 §1.2 的 `/tmp/p46-base` 快照 `cmp` 四种形态产物；再用 `bash selfhost/check-ast.sh \| tail -1` = `0 failed` |
| E46-3 | 「`nm -g` 面与第 39 相口径一致」不是命令；且 v0-PH-46 §8.2 「新增 `MapEntry_*` 符号」说法错误 | 用 [phase39-draft.md](../phases/v0-PH-39/card.md):142 的归一化符号集（导出集合 ∪ `expected.internal`）做 diff；**不**允许新增符号（C 的 struct 定义不产生符号，见 §9 F2） |
| E46-4 | `grep -c 'struct MapEntry_'` 没写目标文件；多实例下 `= 1` 不成立 | 对示例实例断言：`grep -c 'struct MapEntry_char_p_JsonRef {' out/Vec.h` = 0；`grep -l 'struct MapEntry_char_p_JsonRef {' out/*.c \| wc -l` = 1 |
| E46-5 | 「无新增告警」没有基线数字 | `bash selfhost/check-warnings.sh \| tail -1` = `0 failed`，并把编译总数写成「基线 N + 本相新增数」 |
| E46-6 | 可执行 | 保留 |

### 2.4 依赖与顺序

- 46 → 47 → 50 串行成立：三者都动 `Map` 生成物与 `lib/std/Vec.h.ct`（总计划 §3）。
- 46 之前只差 v0-PH-45 收口（§1.1），不是功能依赖。
- **必须调整的一点**：47 的 `Map<Str, 用户 struct>` 夹具只有在 46 收口后才能同时覆盖「Str 键 + 按值元素」；
  否则 47 只能退到指针元素（47 卡 §8 已写，但应提升为收口条件而不是可选项）。

### 2.5 工作量与风险

**量级：小（≤50 行）**，不是卡上的 150–280。证据：现成机制已经存在——
`Emitter.h.ct:1981-2016` 的 `inst_elem_foreign` 已把「外单元元素」的实例下沉到命名它的单元，
`Emitter.h.ct:1609-1625` 已在 header 模式用 `if (inst_elem_foreign(...)) continue;` 跳过共享头。
缺口只是 `inst_elem_foreign` 的模板白名单：

```c
/* Emitter.h.ct:1994-1997 */
if (strcmp(ins[ii].tmpl, "Vec") != 0 && strcmp(ins[ii].tmpl, "Map") != 0
    && strcmp(ins[ii].tmpl, "Option") != 0 && strcmp(ins[ii].tmpl, "Result") != 0)
    return 0;
```

`MapEntry` 不在其中，于是它按 `via_hdr` 进了共享头（`Emitter.h.ct:1609-1615`、`Stmt.h.ct:955` 命名）。

主要风险（都指向具体形态）：

1. **误伤指针元素**：若把 `MapEntry` 无条件纳入，`Map<char*, US*>` 的条目也可能被搬走，违反 O3。
   必须先用 `elem_plain_owner` 判「按值 plain struct」——该函数对 `"struct X *"` 返回 -1
   （`Emitter.h.ct:1967-1976`，`find_struct` 按基名匹配），正好可以当条件。
2. **两个单元各写一份 `MapEntry`**：`emit_struct_insts` 的非 header 分支只让
   `insts[i].owner` 写（`Emitter.h.ct:1621-1625`），但 `MapEntry` 的 owner 与 `Map` 的 owner 是否同一，
   S0 必须确认；冻结「同一个实例的 Map 方法与 MapEntry 定义必须同单元」。
3. **`map_brace_target` 的名字依赖**：`Stmt.h.ct:955` 用 `MapEntry_%s` 拼名，定义搬走后
   结构体字面量仍在同一单元，安全；但 S3 必须加一条 `Map<char*, US>{...}` 的 build 夹具。

### 2.6 定稿建议

**可定稿。** 需冻结的条目：

1. 修法冻结为「扩展 `inst_elem_foreign` 覆盖 `MapEntry`，条件为按值 plain struct 元素」。
2. O3 增加限定语「按值元素才搬，指针元素零变化」。
3. 采用 §2.3 的 E46-1…E46-5 替换写法。
4. baseline 按 §1.1 改。
5. 工量改为「小（编译器 ≤50 行 + 夹具 50–100）」。
6. 在 S0 交付物里点名 `Emitter.h.ct:1981-2016` 与 `:1609-1625`。

---

## 3 v0-PH-47 — 容器键协议与键所有权

### 3.1 目标是否单一

**否，卡里是两条能力**：`Str` 键（内容比较）与 `put_owned`（复制键 + 释放）。
两条可以分别回滚（S2 / S3），但**共用同一份 `Map` 生成物**，所以放在一相可接受；
不可接受的是 `put_owned` 的所有权载体在卡里不存在（§3.5）。

### 3.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| `Map<Str, V>` 按「长度 + 字节」比较 | 任意用户类型键协议 | D47-1 已冻结 |
| 键所有权契约（借用 / 复制 / 释放） | 哈希表 / 改线性扫描 | 不做 |
| 白名单文案更新 | `get` 返回形态、越界/缺键语义 | v0-PH-50 |
| `Map<char*, V>` 零迁移 | 键的排序 / foreach 排序 | v0-PH-29 契约 |

### 3.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法 |
| --- | --- | --- |
| E47-2 | `ASAN 无 leak` 与 §1.3 冲突；且 `put_owned` 的释放路径没有定义（§3.5） | 改成「UAF / double-free 为 0」+「显式释放计数器」：夹具里给 `Str` 分配打计数，`release()` 后计数归零；命令 `p47_str_ownership && bash selfhost/check-sanitizers.sh` |
| E47-3 | 「既有 125 条 golden」无出处；`check-goldens` 不覆盖 ct-ast（§1.2） | `/tmp/p47-base` 快照 `cmp`；+ `bash selfhost/check-ast.sh \| tail -1` = `0 failed` |
| E47-4 | 「`p47_errors.sh` 两条负例」没点名既有断言 | 点名 `selfhost/check-ast.sh:6964`（`L31_nested_map_key`）与 `:7128`（`map_key_bad`），断言只改这两条的键类型清单 |
| E47-5 | 「既有 Map 遍历夹具继续绿」是形容词 | 点名夹具：`test/ast/` 内含 `foreach` + `Map` 的用例（S0 列清单）逐个 `grep -F "ok    <name>"` |
| E47-1 / E47-6 / E47-7 | 基本可执行 | 保留 |

### 3.4 依赖与顺序

46 → 47 → 50 正确，理由同 §2.4。47 的 `Str` 键入口是 50 `E50-5` 的前置；50 的 `Vec` 部分不依赖 47，
卡里已写，可接受。

### 3.5 工作量与风险

**量级：中偏大。** 主要风险全部指向代码形态：

1. **`put_owned` 没有所有权位可放**。`MapEntry` 只有 `key` / `value`
   （`lib/std/Vec.h.ct:47-50`），`ct_buf` 只有 `refs/len/cap/data`（`:30-35`）。要区分「借用键」与
   「拥有键」，必须有每条目的一位信息；现有结构没有位置。卡里 S3「只加入口，不改 `put`」无法落地。
2. **泛型 `memcmp` 对 `Str` 比的是 16 字节**。通用 `Map<K,V>::put` 用
   `memcmp(&es[i].key, &k, sizeof(k))`（`Vec.h.ct:371`、`:406`），而 `Str` 是
   `{ char *data; int len; }`（`lib/std/Str.h.ct:19-22`）。本机实测该布局
   `sizeof=16 offset_len=8 pad=4`（`cc` 探针，`/tmp/strprobe.c`），即比较会读进 4 字节填充。
   因此「只放开白名单」必然得到不确定结果，D47-5 的判断是对的，但卡里没写清必须整段特化。
3. **`foreach item.key` 的借用语义**：`Map<Str,V>` 若深拷贝键，`item.key` 若按值给出，用户对副本
   `release()` 会释放容器仍持有的 buffer（`Str` 的 `impl Drop` 见 `Str.h.ct:24-30`）。必须在卡里
   定义：`foreach` 暴露的 `key` 是**借用**，禁止释放；并用一条负例/夹具锁住。

**主张（battle 裁定）D47-3′**：v1 不做 `put_owned`，改为按**键类型二分所有权**：

- `char *` 键：维持借用，零迁移（现有 125+ 形态与 golden 不动）。
- `Str` 键：`put` 即**深拷贝字节**（新建 buffer），`release` / `remove` / `clear` 释放该 buffer；
  `Str` 是值句柄，调用方的临时 `Str` 到期被 Drop 也不会留下悬空键。
- 因为 `Map<Str,V>` 是本相新增实例，没有历史语义要保，所以「全拥有」不需要每条目标志位，
  也就不需要改 `MapEntry` / `ct_buf` 布局。

这样 D47-4 的「只复制 struct 等于没复制」风险消失，R47-2 的「独立字节缓冲」自然成立，
E47-2 的「改源缓冲仍可查」仍然成立（而且更强：源 `Str` 被释放也可查）。

### 3.6 定稿建议

**有条件定稿。** 条件：

1. 采纳 D47-3′：删除 `put_owned`（不保留别名），O2 / O3 / E47-2 / L47-2 同步改写。
2. 冻结 `Str` 键特化范围：`put` / `get` / `remove` / `clear` / `release` / `foreach` 六处同一比较函数。
3. 加一条契约：`foreach item.key` 是借用，禁止 `release()`；加负例或夹具。
4. 采用 §3.3 的 4 条替换判据。
5. 工量按「`Map` 特化 100–180 + 夹具 80–160 + 文档 40–80」重估（去掉 `put_owned` 后仍在中档）。

---

## 4 v0-PH-48 — Drop 语义闭环

### 4.1 目标是否单一

**是（一个症状、两个成因）**：`delete` / AutoDrop 必须执行定义单元的真实 Drop 体，且指针字段的胶水
必须指向子对象。两个成因共享「Drop 出口」这一条链路，合在一相可接受。

### 4.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| 指针字段胶水改传子对象（判空、不取址，`Emitter.h.ct:3132`） | 自动 `free` 子指针 | D48-1 冻结 |
| 跨单元 `delete` 调真实体（非 `static` + `extern`） | Drop 顺序 / `defer` / `errdefer` / `own` 相对顺序 | v0-PH-38 / 40 |
| 不可见即硬错（L48-2），不发空桩 | Drop 体进 `.abi.h` | 不做 |
| `try_release_payload` 本相不碰 | 容器 `release` 是否跑元素 Drop | v0-PH-50 |

### 4.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法 |
| --- | --- | --- |
| E48-3 | 含 `leak`，与 §1.3 冲突 | 只断言 ASAN 无 UAF / double-free：`p48_drop_asan.sh` rc=0 |
| E48-4 | 「既有 Drop 夹具继续绿」是形容词 | 点名 `check-ast.sh` 中现存的 Drop 夹具（S0 列清单）逐个 `grep -F "ok    <name>"` |
| E48-6 | 「两处胶水点同判据」与代码事实不符（§4.5） | 收缩为只锁 `Emitter.h.ct:3132`：生成 C 的指针字段胶水含判空、不取址；`try_release_payload` 不在本相断言面（如需纳入，须先定义借用指针的释放权，另立卡） |
| E48-2 | 「输出 `res drop 7` + `done`」可执行，但顺序未锁 | `printf '%s\n' "$(./d4)"` 与 `printf 'res drop 7\ndone\n'` 逐字比较（`cmp`） |

### 4.4 依赖与顺序

- 48 → 49 成立：49 的 AutoDrop 依赖 48 修好的 Drop 体与跨单元符号。
- 48 与 46 只共享发射器，可并行开发、门禁串行；总计划 §8 的排法可接受。
- 与 v0-PH-42 方法可见性的冲突由 D48-2 单独一档链接性解决，方向正确。

### 4.5 工作量与风险

**量级：中。** 三个具体风险：

1. **卡里说的「第二处同类胶水」不是同类**。`Emitter.h.ct:5800-5801` 属于
   `try_release_payload`（Phase 44，`?` 丢弃载荷时的释放），该函数在 `Emitter.h.ct:5764-5770`
   对含 `*` 的类型**直接 `return 0`**，根本不会发指针字段的胶水。也就是说：
   - 它现在不会读错值，只是**不做**指针字段释放；
   - 若本相要「同判据」，得先定义「临时载荷里的指针字段是拥有还是借用」。
     `try_release_payload` 的注释写的是「临时量拥有唯一副本」（`Emitter.h.ct:5749-5753`），
     但指针字段指向的子对象是否唯一，代码里没有依据；贸然补上会引入 double-free。
   **主张**：v1 明确**排除**该点（写进非目标），E48-6 改为只锁 `:3132`；把 `try_release_payload`
   的指针字段释放单列为「未立项项」。
2. **漏了原型发射点**。跨单元修法只改函数体不够：`Emitter.h.ct:2615-2619` 会给每个
   `uses_drop` 结构体发 `static ... <S>_Drop_drop(void *self);` 原型，消费单元还发空桩
   （`Emitter.h.ct:3114-3139`）。若不改这里，定义单元即使非 `static`，消费单元的 `static` 声明
   仍会造成「声明为 static 但无定义」或冲突。S0 必须把该点写进「定位」表。
3. **`--lib` 可见性**：`--lib` 下非 `pub` 顶层函数/全局发 `static`
   （`docs/language-spec.md:2339`）。Drop 胶水不在 `.abi.h`，但必须绕过该规则；D48-2 已写，
   E48-2 的 build 夹具要覆盖 `--lib` 与非 `--lib` 两种。

### 4.6 定稿建议

**有条件定稿。** 条件：

1. 裁定「`try_release_payload` 本相不碰」并写进非目标；E48-6 相应收缩。
2. 在 S0 锚点表补 `Emitter.h.ct:2615-2619`。
3. 采用 §4.3 的 4 条替换判据。
4. 冻结 L48-2 文案与「不发空桩」的边界：只有「无 Drop 字段」的合法空体保留。

---

## 5 v0-PH-49 — `own` 所有权转移

### 5.1 目标是否单一

**是。** 一句话：让 `own T *p = <factory call>()` 可用，且失败值不参与 AutoDrop。

### 5.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| 初始化式接受「返回 `struct X *` 的函数调用」 | 返回类型位置 `own` | D49-4 冻结 |
| 零值不记账 | 借用检查 / 生命周期 | REQ-MEM-2 |
| 返回类型位置文案更可操作 | 栈对象 / 任意指针表达式 | D49-1 冻结 |
| 双 `own` 绑定可判定形态硬错 | 容器 `release` 语义 | v0-PH-50 |

### 5.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法 |
| --- | --- | --- |
| E49-1 | `ASAN 无泄漏` 与 §1.3 冲突 | `p49_own_factory` 运行输出 + UAF/double-free=0；泄漏用「工厂分配计数 = Drop 计数」断言 |
| E49-2 | **现状已恒真**：生成的释放都是 `if (p) { ... }`（`Emitter.h.ct:3799-3815`），零值分支本来就不释放；它不能当红证 | 改成可失败断言：`grep -n 'if (p) { P_Drop_drop(p); free(p);' out.c` 恰好 1 处 + 运行期「`make()` 返回 0 时析构计数 = 0」 |
| E49-6 | 「清理链顺序不变」没有期望串 | 夹具固定输出三行（`drop` / `errdefer` / `free`）并用 `cmp` 比期望文件 |
| E49-5 | 「产物逐字不变」需命令 | `/tmp/p49-base` 快照 `cmp`（基线形态是 `own p = malloc(...)`） |

### 5.4 依赖与顺序

48 → 49 必须保持：跨单元 Drop 不修，`E49-1` 的「块尾执行 Drop」在 build 模式会调空桩
（`docs/proposals/ct-json-capability-blockers.md:238-245`）。卡里已写，且 49 的夹具含跨单元一例，正确。

### 5.5 工作量与风险

**量级：中。** 关键风险在判定点的能力边界：

1. **`Memory` 单元没有表达式类型器**。`mark_owned` 与 `expr_alloc` 在
   `selfhost/ct-ast/backend/mem/Memory.h.ct:84-131`；`Memory` 只有 `arena` / `sym` / `path`
   （`:45-52`），没有 `static_ctype`。要判「调用返回 `struct X *`」，只能走
   `self->sym->find_func`（`Symbols.h.ct:782`、`:802-805`）。因此 D49-1 必须写清：
   - 只认**自由函数**还是也认方法调用；
   - 查名用 `cname` 还是源名（命名空间下两者不同，`Symbols.h.ct:81-88`）；
   - 泛型函数实例（`ginsts`）是否接受。
   **主张**：v1 只认「同单元可见的自由函数，按源名/`cname` 双查，泛型与 `extern` 一律拒绝」，
   理由是可静态判定的面最小，且能覆盖 `json_decode` 这类工厂。
2. **返回类型必须与声明匹配**：现在只校验声明侧「是 struct 指针且 `use Drop`」
   （`Memory.h.ct:100-106`）。D49-1 要加一条：工厂返回类型去掉 `*` 后必须与声明基名一致，
   否则 `own Leaf *p = make_node()` 会把 `Node*` 记成 `Leaf` 的 Drop。
3. **`.h.ct` 不能用 `defer` / `errdefer`**：`docs/language-spec.md:432`、总计划 §11 #13。
   夹具不得用 defer 收口，失败分支只能显式释放。

### 5.6 定稿建议

**有条件定稿。** 条件：

1. D49-1 补「调用形态 + 名字解析 + 返回类型匹配 + 拒绝面」四句（按 §5.5）。
2. 替换 E49-1 / E49-2 / E49-5 / E49-6。
3. 在 S0 锚点表补 `Memory.h.ct:96`（`expr_alloc` 白名单）、`:100-106`（Drop 校验）、
   `Parser.h.ct:794`（文件作用域拒绝）。
4. 明确「双 `own` 绑定」只拦同作用域同名（D49-5 已写），不做数据流。

---

## 6 v0-PH-50 — 容器取用契约

### 6.1 目标是否单一

**是。** 一句话：让「没取到」可判，同时不改既有 `get` 的零值语义。

### 6.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| `Vec::has` / `try_get`、`Map::has` / `try_get` | 改 `get` 签名 / 零值语义 | D50-1 冻结 |
| 契约：越界/缺键只能用新入口区分 | `release` 跑元素 Drop | 不做（需独立相） |
| 契约：容器 `release` 的现有行为 | 自动释放 / 缺键插入 | v0-PH-29 |
| `Str` 键入口复用 v0-PH-47 比较 | 新语法（`v[i]?`） | 不做 |

### 6.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法 |
| --- | --- | --- |
| E50-3 | 「随机 32 例」不可复现，随机种子没定 | 固定 32 行表（索引、期望命中、期望值），夹具逐行 `printf` 并与期望文件 `cmp` |
| E50-4 | 「既有夹具 + golden 零 diff」不是命令 | `bash selfhost/check-ast.sh \| tail -1` = `0 failed` + `/tmp/p50-base` 快照 `cmp` |
| E50-1 | 没定义 `out` 的初值；对持有资源的 `T` 覆盖写会泄漏 | 加前置契约：`out` 必须是零初始化或已释放的对象；夹具含 `Str` 连续 `try_get` 两次并显式 `release` |
| E50-5 | 「与 v0-PH-47 比较一致」没命令 | 用 v0-PH-47 的同一组 `\0` 键用例，`cmp` 两相的输出文件 |

### 6.4 依赖与顺序

47 → 50 正确（`Str` 键的 `has` / `try_get`）；`Vec` 部分不依赖 47，卡里已允许「47 未收口则延后 Str 入口」，
可接受。但若采纳 §3.6 的 D47-3′，E50-5 与 50 卡里的「复用 v0-PH-47 比较」要同步成「复用 `Str` 键深拷贝后的比较函数」。

### 6.5 工作量与风险

**量级：小。** 风险：

1. **出参所有权**：`try_get(int i, T *out)` 对 `T = Str` 或带 Drop 的用户 struct 是覆盖写；
   调用方若传入已持有的对象，旧资源泄漏。必须在契约里写「先释放或零初始化」，并在
   `package-guide.md` 给标准写法。sanitizer 不报泄漏（§1.3），所以只能靠显式释放计数夹具。
2. **契约措辞与规范现有句子的关系**：`docs/language-spec.md:2326` 写「容器元素协议（Phase 31）对
   普通 struct 同样生效：`Vec<Str>` / `Vec<Probe>` 的 `release()` 会调用元素的 `release()`」。
   这说的是元素类型自己声明的 `release` 方法，不是 `impl Drop`；实现也只对
   `elem_has_life` 发调用，否则发 `(void)e;`（`Emitter.h.ct:2127-2142`）。
   本卡 O3 写「`release` 不跑元素 Drop」是对的，但必须补一句「元素协议只认 `retain` / `release`
   固有方法，`impl Drop` 不参与」，否则读者会把规范那句读成「会跑 Drop」。

### 6.6 定稿建议

**可定稿。** 冻结条目：

1. 采用 §6.3 的 4 条替换判据（32 例固定表、`out` 契约、命名化回归、`Str` 对齐）。
2. O3 的契约句补「元素协议只认 `retain`/`release`；`impl Drop` 不参与」。
3. 在 `package-guide.md` 明写 `try_get` 出参的三种合法初值（零初始化 / 已 `release` / 未初始化 POD）。
4. 若采纳 D47-3′，E50-5 的「复用比较」指向 `Str` 特化。

---

## 7 v0-PH-51 — 指针接收者 `.` 调用

### 7.1 目标是否单一

**是。** 一句话：`.` 作用于指针接收者时不得再发射 `S_f(&p)`。

### 7.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| `.` + 指针接收者的发射/诊断 | 方法结果作接收者（SH-73 / B-2） | 独立缺陷 |
| `->` 路径不变 | 指针接收者进入 `[]` 协议 | v0-PH-52 明确不做 |
| 产物级 `-Werror=incompatible-pointer-types` 断言 | 改 `.` / `->` 文法 | 不做 |
| 选型 A/B 的冻结 | 多层自动解引用链 | 单独评估 |

### 7.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法 |
| --- | --- | --- |
| E51-1 | A/B 两套断言混在一条，收口时无法判断该跑哪套 | 按 S0 冻结的选型只保留一套，另一套移到卡内 §8 交接（不进门禁） |
| E51-3 | 「逐夹具编译」没定义范围 | 只对 `test/ast/p51_*` 的新夹具：`cc -std=c99 -Werror=incompatible-pointer-types -c <gen>.c` rc=0 |
| E51-4 | 「既有用量数为 0」没有可复现的计数方法 | 定义计数命令：`bash selfhost/check-ast.sh` 的产物不落盘，改为「对所有 `test/ast/*/prog.ct` 与 `examples/*/*.ct` 生成 C，逐个加 `-Werror=incompatible-pointer-types` 编译，统计失败夹具名」；原始清单进 S0 报告 |

### 7.4 依赖与顺序

- 51 必须先于 52 的**连写**验收，卡里正确；52 的单层下标不依赖 51，也正确。
- 51 可与 46–50 并行开发，门禁串行：可接受。
- **不需要等用户预裁定**：D51-1A/B 已构成完整决策规则；冻结「A 为默认，S0 计数 >0 才转 B 且需签字」
  即可。总计划 §0.1 的「待用户裁定」应改成「按 S0 计数触发」。

### 7.5 工作量与风险

**量级：小。** 缺陷点已经可以写死，不必留给 S0「找分支」：

- 解析：`selfhost/ct-ast/frontend/parse/Expr.h.ct:4352`
  `self->arena->nodes[m].aux = arrow ? 10 : 9;`——只看 `arrow`，不看接收者是否指针；
  同一分支在 `:4232-4245` 已经把接收者类型尾部 `*` 剥进 `piface`，信息现成。
- 发射：`selfhost/ct-ast/backend/emit/Emitter.h.ct:5022-5024`
  `fprintf(... "%s_%s(" ...); if (aux == 9) fputs("&", ...)`——`.` 一律加 `&`。

风险：

1. **`into` 接收者已经是对的**：`Expr.h.ct:4172-4182` 对 `N_INTO_SELF` / `N_INTO` 的指针接收者
   强制 `arrow = 1`。修 `.` 时不能把这段改掉，否则会回归 Phase 30 的接收者提升。
2. **类型宿主映射 / static 方法**走别的 `aux` 分支（`Emitter.h.ct:4987`、`:5051`），不要顺手改。
3. **选型 B 的 golden 面**：自动解引用会改所有「指针接收者 + `.`」的生成物；若 S0 计数不为 0，
   必须按 §1.2 做快照 `cmp`，并在提交正文写迁移清单。

### 7.6 定稿建议

**可定稿。** 冻结条目：

1. 默认选型 A；B 仅在 S0 计数 >0 且用户签字后启用。
2. §7.3 的三条替换判据 + §7.5 的计数命令。
3. S0 交付物固定为「计数清单 + 原始编译告警」两项，不允许只写「统计过了」。
4. 冻结「`->` 路径零 diff」与「`self` 绑定不动」为收口条件。

---

## 8 v0-PH-52 — 自定义类型下标 `[]`

### 8.1 目标是否单一

**是。** 一句话：用户类型在 `impl` 里声明 `get` / `set` 后，`obj[k]` / `obj[k] = v` 展开为方法调用；
缺协议时编译期硬错。

### 8.2 范围边界

| 本卡做 | 本卡不做 | 归属 |
| --- | --- | --- |
| 读形态（非泛型 + 泛型实例） | 方案 B（按参数类型选 `get`） | 另立需求 |
| 写形态（语句 + 左值接收者） | 指针接收者 / 连写 `v["a"]["b"]` | 不做（包层 `JsonRef`） |
| RL1-L1–L1-L9 九条硬错 | 其他运算符重载 | 不做 |
| C 数组 / 指针 / `Vec` / `Map` 透传 | trait 提供的 `get` / `set` | 不做 |
| 单层边界 `RL1-E11` | `set`-only 类型 | 不做 |

**新增边界（本文主张）**：`v[0]`（整数下标）**本期不主张**。理由见 §8.5 风险 1。

### 8.3 验收判据是否可执行

| ID | 现写法的问题 | 替换写法 |
| --- | --- | --- |
| RL1-E10 | 「任务清单每项可独立验收」是重言式，没有断言对象 | 删除，或替换成提案 §5 的 `verify` 列命令：如 `./selfhost/check-ast.sh 2>&1 \| grep -F "ok    233_custom_index_read"` |
| RL1-E11 | 「字符串键由 `cc` 报错、数字键是指针算术」可判定，但没命令；且「数字键」容易与「协议命中」混淆 | 夹具生成 `p["k"]` 与 `p[1]`；断言 `grep -c 'p\["k"\]' gen.c` = 1 且 `cc` rc=1；断言 `grep -c 'p\[1\]' gen.c` = 1 且运行输出等于 `(p+1)->n` 的值 |
| RL1-E12 | `v[0]` 在方案 A 下**不会硬错**（§8.5 风险 1）；「提示 `get_idx`」没有对应诊断 | 收缩为：`JsonValue` **值**接收者上 `v["k"]` 可编译并返回正确节点；`v[0]` 移出验收，改为「显式 `v.get_idx(0)` 方法调用可编译」 |
| RL1-E4 | 「`file:line:col` 与文案逐字命中」可执行，但没有位置表 | 冻结时附九条负例的 `文件:行:列` 表（S1 填），并断言 `grep -F "<file>:<line>:<col>: error: <文案>"` |

### 8.4 依赖与顺序

- v0-PH-31（`v[i]` / `m[k]` 糖）与 v0-PH-34（非泛型固有 `impl`）均已完成（`docs/roadmap.md:47`、`:50`），
  前置成立。
- 51 → 52 只在**连写**上必要；单层不依赖 51，卡里正确。
- 52 的收口不依赖 46–50，可并行开发（门禁串行）。

### 8.5 工作量与风险

**量级：中偏大。** 五个具体风险：

1. **方案 A 与「`v[0]` 硬错」互相矛盾**。方案 A 的匹配条件是「方法名 + 参数个数 + 非 `static`」
   （[custom-index-protocol.md](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/custom-index-protocol.md):47-48、:106-115），**不看参数类型**。
   若 `JsonValue` 有 `get(char *)`，则 `v[0]` 会命中并展开成 `v.get(0)`（生成 `JsonValue_get(&v, 0)`）。
   字面量 `0` 在 C 里是空指针常量，`cc` 不诊断（变量整数下标才给 int-to-pointer warning）；
   运行到 `Map::get` 的 `k == 0` 分支返回 0
   （`lib/std/Vec.h.ct:260-269`）。也就是说：**`v[0]` 不是硬错，而是静默返回空**——正是本波要消灭的形态。
   卡里 E12 的「硬错（提示 `get_idx`）」在本仓没有对应诊断（全仓 `get_idx` 只出现在 4 份文档里，
   `grep` 无实现），不可能靠九条 `RL1-L*` 实现。
2. **未解析接收者的行为自相矛盾**：D52-5 说「缺协议是硬错，不回退 C 下标」，R52-2 说
   「`static_ctype` 推不出时不静默（硬错而非回退）」，但草案 `RL1-R1` 说「失败保持 C 语义」
   （[custom-index-protocol.md](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/custom-index-protocol.md):222）。现状也是「推不出就保留
   C 下标」（`Expr.h.ct:4101-4158`）。三者只能留一个。
3. **`static_ctype` 的覆盖面**：`f().box[k]`、字段链、union 成员等形态可能推不出；若选「硬错」，
   会把今天合法的 C 下标（如宏/`#ct-raw` 里的数组）误杀。
4. **写形态的 AST 改写**：提案 §3.2 把右值挂到下标节点的 `next`（`:127-129`），若下标子表达式共享会
   改到别处（草案 `RL1-R4` 已登记）；S2 需夹具 `x[f()] = v` 断言 `f()` 只出现一次。
5. **泛型类型名还原**：`RL1-D6` 要求先 `ct_inst_find` 还原 `Box<int>`，失败才退回 `Box_int`
   （草案 `:51`、`:226`）；S4 要有负例。

**主张（battle 裁定）**：

- 采用「已解析为 `struct` / 泛型实例且无匹配 `get` → 硬错；`static_ctype` 无法解析 → 保持 C 语义」。
  这与今天的实现边界一致，也是唯一不误杀 C 代码的选项；R52-2 的「硬错而非回退」改写为
  「**已判定**无协议时硬错；**未判定**时保持 C 语义并在文档写明」。
- `v[0]` 从验收里删除；JSON 包的数字索引用显式 `get_idx(i)` 方法调用，不承诺下标糖。
  这符合「挂不进现有门禁的能力就不主张」的原则，不靠 skip 假装覆盖。

### 8.6 定稿建议

**有条件定稿。** 条件：

1. 采纳 §8.5 的两条裁定：未解析接收者保持 C 语义；`v[0]` 本期不主张。
2. 删除 RL1-E10；按 §8.3 重写 E11 / E12 / E4。
3. 冻结「诊断集仍是 RL1-L1–L1-L9」，不新增 `get_idx` 提示类文案。
4. S0 锚点改用实测行号：`container_index_check` 在 `Expr.h.ct:3867-3883`，
   `[` 后缀在 `Expr.h.ct:4083-4162`（卡里引的 `:3957-4007` 实际是 `container_addr_check` /
   `brace_arg_ok`）。
5. E11 明确夹具接收者：`JsonValue` **值**（`struct X x;`），不是指针；指针接收者按 E11 仍是 C 语义。

---

## 9 新增发现（卡里没写）

| # | 发现 | 证据 | 影响 |
| --- | --- | --- | --- |
| F1 | v0-PH-46 的真实修法是扩 `inst_elem_foreign` 覆盖 `MapEntry`，不是新增机制 | `Emitter.h.ct:1981-2016`、`:1609-1625`、`:1994-1997` 白名单 | 工量从 150–280 降到 ≤50 |
| F2 | `MapEntry_*` 不会出现在 `nm -g`，v0-PH-46 §8.2 的「允许新增符号」说法错误 | 本机 `nm -g --defined-only` 探针只列出 `_f`；C struct 定义不产生符号 | 避免把类型名当 ABI |
| F3 | E46-4 的 `grep -c` 没有目标文件，多实例下 `=1` 不成立 | `Emitter.h.ct:1616/1623` 按实例逐个发射 | 判据不可执行 |
| F4 | `put_owned` 没有每条目所有权位；`MapEntry` 只有 key/value，`ct_buf` 无空位 | `Vec.h.ct:30-35`、`:47-50` | v0-PH-47 的核心设计缺口 |
| F5 | 泛型 `Map<K,V>` 用 `memcmp` 16 字节比较 `Str`，含 4 字节 padding | `Vec.h.ct:371`、`:406`；`Str.h.ct:19-22`；本机 `sizeof=16 offset_len=8 pad=4` | 只放白名单会得到不确定结果 |
| F6 | `foreach item.key` 若按值暴露 `Str`，用户 `release()` 会释放容器仍持有的 buffer | `Str.h.ct:24-30`；`docs/language-spec.md:2326` 的元素协议只讲 `release` 方法 | v0-PH-47 新双释放风险 |
| F7 | v0-PH-47 的「125 条 golden」无出处；负例实际叫 `L31_nested_map_key` / `map_key_bad`，不是 `L29-*` | `check-ast.sh:6964`、`:7128` | 判据与卡面都需改 |
| F8 | v0-PH-48 的「第二处同类胶水」是 `try_release_payload`，对指针字段直接早退 | `Emitter.h.ct:5764-5770`、`:5800-5801` | 「同判据」不成立 |
| F9 | v0-PH-48 漏了消费单元的 `static` 原型发射点 | `Emitter.h.ct:2615-2619` | 只改函数体不足以跨单元 |
| F10 | v0-PH-49 的判定单元没有表达式类型器，只能查 `Symbols` | `Memory.h.ct:45-52`、`Symbols.h.ct:782-805` | D49-1 需写解析方式 |
| F11 | v0-PH-49 E49-2 现状已由 `if (p)` 守卫保证 | `Emitter.h.ct:3799-3815` | 不能作为红证 |
| F12 | v0-PH-50 `try_get` 出参覆盖已持有资源会泄漏 | 新 API，卡里无所有权句；§1.3 sanitizer 不报泄漏 | 需契约 + 计数器夹具 |
| F13 | 「`release` 不跑元素 Drop」与规范 §4.56 的措辞需对齐 | `docs/language-spec.md:2326`；`Emitter.h.ct:2127-2142` | 契约必须写「只认 retain/release」 |
| F14 | v0-PH-51 缺陷点可写死，S0 无需「找分支」 | `Expr.h.ct:4352`、`:4232-4245`；`Emitter.h.ct:5022-5024` | 减少 S0 不确定性 |
| F15 | v0-PH-52 方案 A 下 `v[0]` 会展开成 `get(0)` 并静默返回空，不会硬错 | 方案 A 匹配规则 `custom-index-protocol.md:47-48`；`Vec.h.ct:260-269`；全仓 `get_idx` 无实现 | E12 必须收缩 |
| F16 | v0-PH-52 R52-2 与 D52-5 互相矛盾 | `phase52.md` R52-2 / D52-5；草案 `RL1-R1:222` | 必选其一 |
| F17 | v0-PH-52 E10 是重言式；卡内锚点 `:3957-4007` 已过期 | `Expr.h.ct:3867-3883`（守卫）、`:4083-4162`（`[` 后缀） | 判据与锚点都要改 |
| F18 | 七卡 baseline 与 v0-PH-45「未实施」并存 | `phase45.md:3`；各卡第 5 行；总计划 `:19-20` | 红证父提交无法唯一确定 |

---

## 10 判据替换索引（共 27 条）

| # | 卡 | 原判据 | 替换要点 |
| --- | --- | --- | --- |
| R1 | 46 | E46-1 | 双模式生成 + `cmp` 输出 |
| R2 | 46 | E46-2 | `/tmp` 快照 `cmp` + `check-ast` 末行 |
| R3 | 46 | E46-3 | E39-2 归一化符号集 diff；禁止新增符号 |
| R4 | 46 | E46-4 | 指定文件：header=0、consumer=1 |
| R5 | 47 | E47-2 | 去 leak；UAF/double-free + 显式释放计数 |
| R6 | 47 | E47-3 | 快照 `cmp`；删「125 条」 |
| R7 | 47 | E47-4 | 点名 `check-ast.sh:6964/:7128` |
| R8 | 47 | E47-5 | 点名 `foreach` + `Map` 夹具清单 |
| R9 | 48 | E48-3 | 去 leak |
| R10 | 48 | E48-4 | 点名既有 Drop 夹具 |
| R11 | 48 | E48-6 | 只锁 `:3132`；`try_release_payload` 移出断言面 |
| R12 | 48 | E48-2 | 两行输出 `cmp`（锁顺序） |
| R13 | 49 | E49-1 | 去 leak；分配/Drop 计数相等 |
| R14 | 49 | E49-2 | 生成 C 的 `if (p)` 守卫 + 运行期析构计数=0 |
| R15 | 49 | E49-6 | 固定三行期望输出 `cmp` |
| R16 | 49 | E49-5 | 快照 `cmp` |
| R17 | 50 | E50-1 | 加 `out` 初值契约与 `Str` 两连用例 |
| R18 | 50 | E50-3 | 32 例固定表 |
| R19 | 50 | E50-4 | `check-ast` 末行 + 快照 `cmp` |
| R20 | 50 | E50-5 | 与 v0-PH-47 同组 `\0` 用例 `cmp` |
| R21 | 51 | E51-1 | 按冻结选型保留单套断言 |
| R22 | 51 | E51-3 | 仅新夹具 + `-Werror=incompatible-pointer-types` |
| R23 | 51 | E51-4 | 定义全量计数命令并附清单 |
| R24 | 52 | RL1-E10 | 删除或替换为逐任务 `verify` 命令 |
| R25 | 52 | RL1-E11 | 生成 C 文本 + `cc` rc + 运行偏移三重断言 |
| R26 | 52 | RL1-E12 | 收缩为 `v["k"]` 单层；`v[0]` 移出验收 |
| R27 | 52 | RL1-E4 | 冻结九条负例的 `file:line:col` 表 |

---

## 11 定稿总表

| 卡 | 判定 | 一句话理由 | 需冻结的关键条目 |
| --- | --- | --- | --- |
| v0-PH-46 | **可定稿** | 修法在 `inst_elem_foreign` 上闭环，按值元素条件可保 O3 | 修法点、按值条件、E46-1…E46-5、baseline、工量降级 |
| v0-PH-47 | **有条件定稿** | `put_owned` 缺所有权载体；改「`Str` 深拷贝、删 `put_owned`」后可签 | D47-3′、六处比较同源、`item.key` 借用、4 条判据 |
| v0-PH-48 | **有条件定稿** | 第二发射点不是同判据，且原型点漏了 | 排除 `try_release_payload`、补 2615、4 条判据、L48-2 边界 |
| v0-PH-49 | **有条件定稿** | D49-1 没定义调用形态与返回类型解析 | 四句判定规则、E49-2 替换、S0 锚点 |
| v0-PH-50 | **可定稿** | 纯库入口，方向无争议；补出参契约即可 | 固定 32 例、`out` 所有权、元素协议措辞 |
| v0-PH-51 | **可定稿** | 缺陷点可写死，选型规则已完整；默认 A | 默认 A、计数命令、S0 两项交付、零 diff 条件 |
| v0-PH-52 | **有条件定稿** | 方案 A 下 `v[0]` 不会硬错，E12/R52-2 必须收缩 | 未解析保持 C 语义、`v[0]` 不主张、删 E10、重写 E11/E12/E4 |

> 排序建议不变：**46 → 47 → 50**、**48 → 49**、**51 → 52**；46 与 48 可并行开发、门禁串行。
> 唯一新增的排序约束：47 的 `Map<Str, 用户 struct>` 夹具以 46 收口为条件。
