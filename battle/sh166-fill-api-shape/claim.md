# battle/sh166-fill-api-shape 主张席（DEV）— 采 A：加 cap 参数

## 立场摘要

采 **A**（加 `cap` 参数并检查）。理由不是「A 更好」，而是**`lib/core` 里其他类型都不需要
调用方传 cap——因为它们自己持有容量；`CharStr` 没有容量，所以必须由调用方给**。

## E1 — 命令与原始输出

**J-1：三个 API 从未被调用过。**

```console
$ for d in selfhost lib test; do grep -rn "\.fill(\|\.copy_from(\|\.move_from(" "$d"; done
test/ast/lang46_iface_escape/warn_loop.ct:11:static void fill(void)   <-- 无关的同名函数
test/goldens/ast/38_error_try.c:411-413                                  <-- 生成物里的定义
（无实际调用）
```

**J-2：`lib/core` 的风格是「类型自持容量 + 方法返回成败」。**

`lib/core/Vec.h.ct:200-207`：

```ct
/* Grows by doubling; 0 when the allocation fails, 1 on success. */
pub int push(T v)
```

`push` **不要求调用方传 cap**——`Vec` 自己持有 `h->cap`，空间不够就 `realloc`。
返回值只表达「分配成功没有」。

**对照 `lib/core/Str.h.ct` 的头注释**：

> `Str` borrows a UTF-8 byte range. **It never owns**, so it has no refcount drop…

`Str` 是**只读视图**，所以它不存在容量问题——它根本不写。

## E2 — 锚点

- **【决定性】** `lib/core/Vec.h.ct:204` 的 `pub int push(T v)`：自持容量 + 返回成败；
- **【支持 A】** `lib/core/CharStr.m.ct:46-48`：三个方法接收**裸指针**，没有任何容量信息——
  它既不是 `Vec`（自持容量），也不是 `Str`（只读不写），而是**第三种形态：可写的裸指针操作**；
- **【不利于 A，承认】** 加 cap 参数让调用方多写一个值，而 `Vec` 的调用方不用——
  两种风格并存；
- **【不利于 C】** 卡里说「把低层 API 移出默认 core」，但**没说移到哪里**。
  没有目的地的方案不可执行（J-5）。

## E3 — 可证伪预测

若 A 正确：

1. `p.fill(65, 64, 4)` 在 `cap=4`、`n=64` 时**不写入**或**截断到 4**，不越界；
2. `Vec::push` 的调用方式不变（它不需要 cap）。

预测 1 可验证：构造 `char buf[4]` + `fill(65, 64, 4)`，跑 ASan 应无报错。

## E4 — 代价量化

| 修法 | 调用点改动 | 破坏面 | 未来使用者的负担 |
| --- | --- | --- | --- |
| **A 加 cap** | 0（无调用点） | 0 | 每次调用多传一个值 |
| B 加 cap + 返回值 | 0 | 0 | 多传一个值 + 要检查返回值 |
| C 移出 core | 0 | 0 | 「别处」未定，等于没做 |

**B 比 A 多的那点**是「调用方可以忽略返回值」——那就回到了原问题（写了越界也不报）。
A 至少**强制**调用方提供容量，编译器会挡住漏传。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点应是：「`Vec` 自持容量、`Str` 只读不写，两者都不需要 cap 参数；
`CharStr` 要 cap，等于承认它是个异类——那为什么不干脆**删掉它**？」

**这个论点很强，我没有好反驳。** 事实是：

- 全仓**零调用**；
- `lib/core` 已有 `Vec`（自持容量的动态数组）与 `Str`（只读视图）；
- `CharStr` 提供的是「对裸指针做 memset/memcpy」——这与 C 的 `memset`/`memcpy` 完全同义，
  **没有任何 Ct 层的增值**。

**如果判定席认为该删，我会执行。** 但删 API 是不可逆决定（虽然零调用），
应该由 REQ/EDITOR 定，不是 DEV 顺手做的事。

**我的立场收窄为**：
1. 若保留 → 采 A（加 cap）；B 不够（返回值可忽略），C 不可执行（无目的地）；
2. 若删除 → 也可接受，但需 REQ 明确「core 不再提供裸指针写操作」这条边界。

## 关于卡的三个选项

卡里给的 ①加 cap ②返回错误/截断 ③移出 core——**①②并不互斥**（A+B 可同时做），
③没有目的地。本席的 A 是「①」，不采纳「②的返回值部分」的理由见 E4。

- 席位：DEV（本会话席位；单会话偏离见 `question.md`）
