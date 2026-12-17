---
id: sh166-fill-api-shape
head: 23c1a111e
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, lib/**
---

# battle/sh166-fill-api-shape — `CharStr` 的容量参数怎么加

## 争点

SH-166：`CharStr.fill` / `copy_from` / `move_from` **没有目标容量参数**，直接越界：

```ct
char buf[4];
char *p = buf;
p.fill(65, 64);     /* 写入 64 字节到 4 字节栈缓冲 */
```

`lib/core/CharStr.m.ct:46-48`：

```ct
void copy_from(const char *src, int n);
void move_from(const char *src, int n);
void fill(int c, int n);
```

卡里给了三个修法，**没定**：①加 `cap` 参数并检查；②返回错误/截断；③把低层 API 移出默认 `core`。

## 关键新事实：全仓没有调用点

```console
$ for d in selfhost lib test; do grep -rn "\.fill(\|\.copy_from(\|\.move_from(" "$d"; done
test/ast/lang46_iface_escape/warn_loop.ct:11:static void fill(void)     <-- 无关的同名函数
test/goldens/ast/38_error_try.c:411-413                                    <-- 生成物里的定义
（无实际调用）
```

**这三个 API 从未被调用过。** 这让「兼容性」不再是约束——
但也提出一个新问题：**一个没人用的 API，为什么要有？**

## 三个修法与它们的后果

| 修法 | 形状 | 后果 |
| --- | --- | --- |
| **A 加 cap 参数** | `fill(int c, int n, int cap)` | 调用方必须传容量；多一个参数，但语义明确 |
| **B 返回错误/截断** | `int fill(int c, int n, int cap)` 返回实际写入量 | 与 A 同形但多一个返回值；调用方可以忽略返回值（回到原问题） |
| **C 移出默认 core** | 从 `lib/core` 移到别处，core 只留安全 API | 不改签名；但「别处」在哪、谁来用，未定 |

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 这三个 API 是否真的无人使用 | 三目录全扫（排除生成物与同名无关函数） |
| J-2 | `lib/core` 的 API 风格：其他内存操作怎么做容量检查 | 读 `lib/core` 里 `String` / `Vec` 的同类方法，看它们是**带 cap** 还是**返回错误** |
| J-3 | `CharStr` 的定位是「安全的字符串 API」还是「memcpy 的别名」 | 读 trait 的注释与规范 |
| J-4 | 三种修法各自的破坏面 | 无调用点 → 都是 0；差别在**未来使用者的负担** |
| J-5 | 若采 C，core 的边界在哪 | 需给出「移到哪里」的具体答案，否则 C 不可执行 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不改任何代码**，只裁定 API 形状。
- **单会话偏离**：三席同源，不得宣称独立复核。
