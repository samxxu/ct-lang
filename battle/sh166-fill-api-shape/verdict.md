---
id: sh166-fill-api-shape
head: 23c1a111e
round: 1
---

# battle/sh166-fill-api-shape 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点收敛

主张 A（加 cap），反对 D（删除）。两边都基于「`CharStr` 是裸指针操作、无价值」这个前提。

**本席查到一个两边都没看的事实，推翻了那个前提：**

```ct
/* lib/core/CharStr.m.ct */
int  transform_locale(char *out, int cap);          <-- 有 cap
int  split_into(const char *sep, char *out, int cap, int slot_size);  <-- 有 cap
void copy_from(const char *src, int n);             <-- 没有
void move_from(const char *src, int n);             <-- 没有
void fill(int c, int n);                            <-- 没有
```

**同一个 trait 里，别的写方法都带 `cap`，只有这三个漏了。**

所以这不是「`CharStr` 该不该存在」，而是「**这三个签名与本 trait 其余部分不一致**」。

## 2 对照逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 三个 API 是否无人使用 | ✅ 全仓零调用（两席各自复核） |
| J-2 | `lib/core` 的风格 | `Vec::push` 自持容量 + 返回成败；`Str` 只读不写 |
| J-3 | `CharStr` 的定位 | **可写字符操作**：多数方法带 `cap`，三个例外 |
| J-4 | 三种修法的破坏面 | 全部为 0（零调用）；差别在是否消除成因 |
| J-5 | 若采 C（移出 core） | 无目的地，不可执行——**不采** |

## 3 裁定

### 裁定一：采 A —— 加 `cap` 参数

理由不是「A 更优雅」，而是**J-3：这三个签名与本 trait 的其他写方法不一致**。
`transform_locale` 与 `split_into` 已经示范了本 trait 的写法：

> 写操作带 `cap`，调用方必须声明目标容量。

三个例外补齐即可，不引入新风格。

**签名**（与既有风格一致，不发明返回值）：

```ct
void copy_from(const char *src, int n, int cap);
void move_from(const char *src, int n, int cap);
void fill(int c, int n, int cap);
```

**返回值改为 `int`，`-1` 表示超限**（`n > cap` 或 `cap <= 0`）。

**这一条是本席在实现前自我修正的**：原裁定一写「不采 B（返回实际写入量）」，理由是
trait 内其他方法返回的是语义结果而非「写了多少」——**那个理由对，但结论下错了**。
核对既有实现后发现更硬的事实：

```ct
/* lib/core/Str.shim.h: transform_locale，本 trait 里带 cap 的方法 */
if (!s || !out || cap <= 0) return -1;
n = strxfrm(out, s, (size_t)cap);
return n >= (size_t)cap ? -1 : (int)n;      <-- 超限返回 -1，不截断
```

`transform_locale` 与 `split_into` **两个带 cap 的方法都返回 `int`，超限返回 `-1`**。
若三个方法只加 `cap` 而保留 `void`，`n > cap` 时**无法报告**——只能静默截断或静默拒绝，
那正是 SH-166 要消除的「静默出错」的另一种形态。

所以形状是：

```ct
int copy_from(const char *src, int n, int cap);   /* -1 超限 */
int move_from(const char *src, int n, int cap);   /* -1 超限 */
int fill(int c, int n, int cap);                  /* -1 超限 */
```

**仍不采「返回实际写入量」**：返回的是成败，与既有两个方法一致，不发明第三种约定。

### 裁定二：不采 D（删除）

反对席的论据是「`CharStr` 无 Ct 层增值，与 C 同义」。**这个论据对本 trait 不成立**——
`CharStr` 里还有 `compare_locale`、`parse_long`、`span_of`、`find_any` 等
**在 C 里没有直接对应**的方法。删三个方法可以，删整个 trait 不行；而只删这三个、
留下其余，等于承认「这个 trait 有意义，但这三个签名有 bug」。
**那答案就是修签名，不是删。**

### 裁定三：反对席的一处论据被驳回

反对席引用 `lib/core/Str.h.ct:9` 的「no API keeps a writable alias」，
主张这是 **core 的整体规矩**。**核对原文，它只管 `Str`**：

```ct
/* lib/core/Str.h.ct:88-91 */
/* The one view constructor: a read-only narrowing of the source range. The
   parameter is `const char *`, so a `char *` owner widens implicitly here and
   a caller can never receive a writable alias to a borrowed `Str`. */
```

主语是「a borrowed `Str`」，不是 `core`。把局部规则外推成全局规则，是这次反对席的
论据弱点——**它让「删除」显得比实际更有依据**。

### 裁定四：越界时的行为，本裁定不定

`n > cap` 时是**截断**、**拒绝写入**还是**断言失败**，本经裁定**不指定**——
三种都可接受，但必须**统一**并与 `split_into` / `transform_locale` 的既有做法一致。
这一点交 DEV 在实现时按既有代码的惯例定，并在 SH-166 的处置段写明。

## 4 未消解

- **`n > cap` 的具体行为**：见裁定四，交实现时定；
- **未验证仓外使用者**：两席都只证明了本仓零调用。加参数是**破坏性签名变更**，
  若 `lib/` 对外发布，需要按 MINOR 处理——本席未查版本规则对它的适用；
- **未验证修复后的 ASan 结果**：本裁定只定形状，没有实做；
- **`CharStr.m.ct` 是 `.m.ct`**（映射单元），改签名要同时改映射行与 shim，
  本席未核这两处的具体改法。

## 5 对 SH-166 的直接影响

卡的三个选项里，**①（加 cap 并检查）被采纳**；②的「返回错误」部分不采（见裁定一）；
③（移出 core）不可执行，不采。

DEV 实现时应同时做：
1. 三个签名加 `cap`，映射行与 shim 同步；
2. `cap` 检查按本 trait 既有惯例实现；
3. **加负例**（`fill(c, 64, 4)` 不越界），并入 SH-166 的验收。

- 裁决：EDITOR（本会话席位）
