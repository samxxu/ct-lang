# unit-parity ABI 代码讲解（B-5）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-02 |
| 基线 | `main`（`2705ebe1`）；编译器 `ct v1.2.4` 自举构建 |
| 环境 | macOS `arm64`，Apple clang 21.0.0，`-std=c99` |
| 目的 | 用真实生成物讲清 B-5：同一 struct 在生产方与消费方尺寸不同，为什么两边都能编译、链接器不报、运行时静默出错 |
| 结论 | 现象**可复现**；B-5 的 ABI 方向仍属所有者裁定，本讲解不选方向 |

---

## 1 场景：一个 `pub` 字段，一个私有字段

生产方 `vis.h.ct`（同一单元内定义结构与函数，因此函数体能看到私有字段）：

```ct
pub struct Vis {
    pub int id;
    int secret;
}

pub Vis make(int id) { Vis v; v.id = id; v.secret = 99; return v; }
pub int peek(Vis v) { return v.secret; }
pub int producer_sizeof(void) { return (int)sizeof(Vis); }
pub void fill(Vis *a) { a[0].id = 10; a[0].secret = 99; a[1].id = 20; a[1].secret = 98; }
```

消费方 `main.ct` 只 `import vis;`，按值接收、按值传参、按数组使用：

```ct
import vis;

int main(void) {
    Vis v = make(1);
    printf("consumer sizeof=%zu producer sizeof=%d\n", sizeof(Vis), producer_sizeof());
    printf("id=%d peek(v)=%d (expected 99)\n", v.id, peek(v));
    Vis arr[8];
    fill(arr);
    printf("after fill: arr[0].id=%d arr[1].id=%d\n", arr[0].id, arr[1].id);
    return 0;
}
```

这段证明：**两边的源码完全相同，差异只来自“这个单元能看到哪些字段”**。

---

## 2 生成物原文：导出头

`out/vis.h`（消费方看到的完整定义）：

```c
struct Vis;
struct Vis {
#ifdef CT_UNIT_PRIVATE
    int id;
    int secret;
#else
    int id;
#endif
};
struct Vis make(int);
int peek(struct Vis);
int producer_sizeof(void);
void fill(struct Vis *);
```

这段证明：**公开头把“是否含私有字段”交给宏切换**——消费方展开后只有 `id`，`sizeof` 自然是 4。

---

## 3 生成物原文：生产方的私有区

`out/vis.c` 开头与函数体：

```c
#define CT_UNIT_PRIVATE 1
#include "vis.h"

struct Vis make(int id) {
    struct Vis v;
    v.id = id;
    v.secret = 99;
    return v;
}
int peek(struct Vis v) { return v.secret; }
int producer_sizeof(void) { return (int)(sizeof(struct Vis)); }
void fill(struct Vis * a) {
    a[0].id = 10;
    a[0].secret = 99;
    a[1].id = 20;
    a[1].secret = 98;
}
```

这段证明：**同一个 `struct Vis` 在 `.c` 里是 8 字节、在 `.h` 的消费方视角是 4 字节**，而两处都叫同一个 tag。

---

## 4 生成物原文：消费方

`out/main.c` 的用户代码（去掉运行时前奏）：

```c
#include "vis.h"

int main(void) {
    struct Vis v = make(1);
    printf("consumer sizeof=%zu producer sizeof=%d\n",
           sizeof(struct Vis), producer_sizeof());
    printf("id=%d peek(v)=%d (expected 99)\n", v.id, peek(v));
    struct Vis arr[8];
    fill(arr);
    printf("after fill: arr[0].id=%d arr[1].id=%d\n", arr[0].id, arr[1].id);
    return 0;
}
```

这段证明：**消费方所有 `sizeof`、赋值、下标都按 4 字节步长生成**，与生产方的 8 字节步长没有交汇点。

---

## 5 真实输出

```
consumer sizeof=4 producer sizeof=8
id=1 peek(v)=0 (expected 99)
after fill: arr[0].id=10 arr[1].id=99
```

这段证明：**两边各算各的尺寸，结果是错的，但进程返回 0，没有任何诊断**。

---

## 6 三个“为什么”

### 6.1 为什么两边都能编译

C 的 `struct` 布局是**每个翻译单元独立决定**的。`vis.c` 在 `CT_UNIT_PRIVATE` 下看到两个字段，`main.c` 只看到一个；两个 TU 各自内部自洽，编译器没有义务跨 TU 比对布局。

### 6.2 为什么链接器不检查

链接器只按**符号名 + 调用约定**解析 `make`、`peek`、`fill`，它看到的只是“有一个叫 `peek` 的函数，参数按 ABI 传递”。`struct Vis` 在链接期不是实体，没有大小、没有字段、没有哈希。**C 工具链默认不携带任何 ABI 指纹**，所以 8 字节与 4 字节可以安静地连在一起。

### 6.3 为什么结果错但没人报错

- `sizeof(struct Vis)` 在各自 TU 编译期常量折叠：4 与 8。
- `peek(v)` 按值传参：消费方只复制 4 字节，寄存器高 32 位被清零，生产方读 `secret` 得到 0。
- `fill(arr)` 按生产方的 8 字节步长写；消费方按 4 字节步长解释，`arr[1].id` 实际读到第 0 个元素的 `secret`（99）。
- 因为示例用了 `arr[8]`，写入仍在栈内，ASan 也不会报——**这是纯 ABI 错配，不是越界**。

Ct 侧同样没有兜底：§4.51 把“层头字段不完整”写成合法态，导出头不携带布局指纹，也没有 fail-closed 诊断。

---

## 7 方案 A / B / C 会让这段代码变成什么样

### 方案 A：头里给全布局

```c
/* vis.h */
struct Vis {
    int id;
    int secret;   /* 私有字段也进入公开 ABI */
};
```

消费方 `sizeof=8`，`peek(v)` 能读到 99，`fill` 步长一致。代价：`secret` 的**名字、类型、偏移被冻结为 ABI**，以后删改即破坏兼容；私有性从“不可见”退化为“可见但不能写”的约定。

### 方案 B：只给句柄

```c
/* vis.h */
struct Vis;                       /* 不透明，不提供布局 */
struct Vis *vis_make(int id);
int vis_peek(const struct Vis *v);
void vis_fill(struct Vis *a, int n);
```

消费方不能再写 `Vis v;`、`sizeof(Vis)`、`Vis arr[8]`，只能持有指针并调用访问器；`main.ct` 也必须改成 `Vis *v = make(1);`。代价：按值语义、栈上数组、内联字段访问全部消失。

### 方案 C：按“有无非 `pub` 字段”二分

```c
/* 全 pub：按值，给完整布局 */
struct Point { int x; int y; };

/* 含非 pub：强制句柄，只给 tag */
struct Vis;
struct Vis *make(int id);
```

规则：**只要存在一个非 `pub` 字段，公开头就只发 `struct Vis;`**；全 `pub` 才发完整布局。这样不需要全局改 ABI，但语言必须明确定义“哪些结构按值可导出”，并在消费方误用不透明类型时给 Ct 诊断而不是交给 `cc`。

---

## 8 与 B-5 的关系

- 本讲解补齐了 J-9 中“双尺寸后果”的可执行证据：`sizeof` 4 vs 8、`peek` 返回 0、`arr[1].id` 读到 99、进程 rc=0。
- 它**不构成方向裁定**：A/B/C 的破坏面、消费方成本、C 宿主互操作仍未量化，B-5 维持 `unresolved-owner`。
- 对 v1.2.6：允许加 fail-closed 诊断（例如导出头出现不完整按值字段即报错），禁止把该现象写成“已知限制”。
- 对 v1.2.7：在所有者裁定前，禁止实现方默认选择 A/B/C 中任一方向。

---

## 9 复现命令

```
sh selfhost/seed-ct.sh build /tmp/b5/ct
cd /tmp/b5
CT_CORE_DIR=<repo>/lib/core ./ct build main.ct -o prog --outdir out
./prog
```

生成物在 `out/vis.h`、`out/vis.c`、`out/main.c`。

---

## 10 未验证

- 仅 macOS `arm64` + Apple clang；gcc/Linux、`-O2`、Windows 未测。
- 未测 C++ 宿主、`extern "C"` 之外的互操作。
- 未测 `fill` 越界到栈保护区的崩溃形态（本讲解刻意用 `arr[8]` 避免崩溃，以展示“静默错值”）。
