# REF-4 R4-1 · S2 验证报告

| 项 | 值 |
| --- | --- |
| 编号 | `REF-4` R4-1（不占 phase、不 bump、不打 tag） |
| 日期 | 2026-12-08 |
| 基线 | `222b11ef0`（v1.4.0 收口） |
| 性质 | **只读验证**：夹具建在 `$TMPDIR`，仓库源码零改动 |
| 依据 | [REF-4 计划](ref4-pub-declaration-elision.md) · [R4-0 清单](ref4-r0-inventory.md) |
| 探针 | `sh test/ref4/s2_probe.sh <ct-ast>`（20 项断言；基线全绿） |
| 结论 | **S2 通过，R4-2 可开工**；四条约束见 §4 |

## 0 结论

| # | 待验证前提 | 结果 | 证据 |
| --- | --- | --- | --- |
| V1 | 同签名重复 `pub` 声明是冗余源；删后 `.h` 原型与 `.abi.h` 不变 | **成立** | §2 V1：`.abi.h` 逐字节相同，含 `LIB_ABI_HASH` 与顺序 |
| V2 | 声明若是定义外唯一 `pub`，删后导出面消失 | **成立** | §2 V2：删后 `--lib` 拒绝，`no exported functions` |
| V3 | 跨 unit 声明是多文件 `.h` 的发布点 | **成立** | §2 V3 + §3：`TypeCheck.h` 发布 `TypeInfer` 的定义 |
| V4 | 声明属性会进生成 C，删声明会丢属性 | **成立** | §2 V4：`__attribute__((unused))` 随声明出现/消失 |
| V5 | 文档只在源码，不进生成物 | **成立** | §2 V5：注释文本在 `.c`/`.h`/`.abi.h` 中零命中 |
| V6 | 声明顺序影响 `.h` 顺序；`.abi.h` 已排序 | **成立** | §2 V6：`.h` 由 `two,one` 变 `one,two`，`.abi.h` 不变 |
| B1 | multi-file `.h` 可能从声明生成 | **已确认，按 V2/V3 处理** | 只删 `dup_pub`；`pub_source`/`xunit_pub` 保留 |
| B2 | 声明上的属性/文档可能丢失 | **已确认，按 V4/V5 处理** | R4-0 标记 0 属性 / 152 文档 |
| B3 | ABI hash/声明顺序变化 | **部分确认** | `.abi.h` 顺序/hash 不变；`.h` 顺序可变，见 §4 |

## 1 方法

探针用基线 `ct-ast` 在临时目录建五个最小 unit：

```console
$ TMPDIR=<tmp> sh test/ref4/s2_probe.sh .temp/build/ct-ast-baseline
ok   V1 duplicate fixture builds
ok   V1 builds again without the declarations
ok   V1 .abi.h byte-identical (hash + order)
ok   V1 generated .h identical (2 prototypes, same order)
ok   V2 declaration-only export fixture builds
ok   V2 .abi.h declares the symbol
ok   V2 deletion is refused: app/lib.h.ct:1:1: error: no exported functions in 'app/lib.h.ct'
ok   V2 refusal writes no .abi.h
ok   V3 TypeCheck.h publishes tc_is_iface_type
ok   V3 TypeInfer.h does not publish the facade symbol
ok   V3 TBuilder imports TypeCheck only: the facade declaration is its prototype
ok   V3 TypeCheck.h.ct still carries the 16 facade declarations
ok   V4 attribute fixture builds
ok   V4 declaration attribute is carried into the generated C prototype
ok   V5 documentation comments are not emitted
ok   V4 deleting the declaration drops the attribute
ok   V4 .abi.h unchanged by the declaration-only attribute
ok   V6 order fixture builds
ok   V6 .h order follows the declaration order (two,one) then the definition order (one,two)
ok   V6 .abi.h order/hash unaffected (it is sorted)
s2_probe: OK (20 checks)
```

每个 V 夹具先 `ct-ast build --lib -I . app/lib.h.ct --outdir out`，再删声明重跑，
对比生成物；V3 直接读基线 seed 的生成头与源码 import 集。

## 2 逐项证据

### V1 重复 `pub` 声明可删

`app/lib.h.ct`：`pub int one/two` 声明 + 同签名同 `pub` 定义。删两条声明后：

```console
$ cmp first.abi.h out2/lib.abi.h && echo IDENTICAL
IDENTICAL
$ grep '^int ct_app_' out2/lib.h
int ct_app_one(int);
int ct_app_two(int);
```

`.abi.h` 的 `LIB_ABI_HASH`、原型集合与顺序逐字节不变；`.h` 也逐字节不变。
这是 R4-2 样板的安全前提。

### V2 声明是唯一导出标记时不能删

`app/lib.h.ct`：`pub int one(int);` + 不带 `pub` 的 `int one(int) { … }`。删声明后：

```console
$ ct-ast build --lib -I . app/lib.h.ct --outdir out2
app/lib.h.ct:1:1: error: no exported functions in 'app/lib.h.ct'
rc=1
```

且 `out2/` 不产生 `lib.abi.h`。删声明使定义重新登记为 `pub=0`，`--lib` 扫描
判「没有候选」，与 B1 的预测一致。**这类声明一律保留。**

### V3 跨 unit 声明决定哪个 `.h` 发布原型

真实仓库证据（基线 seed，不依赖临时夹具）：

```console
$ grep -n 'ct_semantics_tc_is_iface_type' bootstrap/ct-ast/TypeCheck.h
365:int ct_semantics_tc_is_iface_type(struct semantics_TypeCheck *, const char *, char *, int);
$ grep -c 'tc_is_iface_type' bootstrap/ct-ast/TypeInfer.h
0
$ grep -n '^import semantics::' selfhost/ct-ast/tir/TBuilder.type.ct
import semantics::TraitSlot;
import semantics::TypeCheck;
```

- 定义在 `semantics/TypeInfer.type.ct:103`，但 `TypeInfer.h` 不发布该符号；
- 发布者是 `semantics/TypeCheck.type.ct:53-68` 的 16 条门面声明；
- 只 import `TypeCheck` 的 `tir/TBuilder.type.ct` 在生成 C 里靠 `TypeCheck.h` 拿到原型。

删掉门面声明会把符号移进 `TypeInfer.h`，而只 import 门面 unit 的消费者不会跟着
换头文件。因此 20 条 `xunit_pub` 必须保留。

### V4 属性随声明走

`pub int work(int x) __attribute__((unused));`（定义不带属性）生成：

```c
int ct_app_work(int) __attribute__((unused));
__attribute__((visibility("default"))) int ct_app_work(int x) { … }
```

删声明后，生成 C 只剩 `int ct_app_work(int);`，属性消失；`.abi.h` 不变。
带语义的属性（`noreturn` / `format` / `visibility`）会因此改变优化或诊断，
所以带属性的声明不能直接删。当前 `selfhost/ct-ast` 的 `pub` 声明带属性数为 **0**，
R4-2/R4-4 只处理已有的零属性声明即可。

### V5 文档不进生成物

`/* doc-marker: … */` 在 `lib.c` / `lib.h` / `lib.abi.h` 中零命中。删声明只丢源码
文档，不影响 ABI；但 R4-0 标出的 152 条带文档声明仍需先搬运或明确丢弃。

### V6 声明顺序与 `.h` 顺序

声明顺序 `two; one;`、定义顺序 `one{} two{}`：

```console
before: int ct_app_two(int); int ct_app_one(int);
after : int ct_app_one(int); int ct_app_two(int);
.abi.h: 不变（原型按名字排序，LIB_ABI_HASH 相同）
```

结论：`.abi.h` 的 ABI hash 不随声明顺序变；但生成 `.h` 的原型顺序会变。
批次清理时若声明顺序与定义顺序不同，`.h` 会重排（不是 ABI 变化，但会进
goldens/seed 的字节 diff）。R4-2 的 `CallTemps` 两者同序，不受影响。

## 3 现有仓库里的三个活样本

| 样本 | 形态 | 说明 |
| --- | --- | --- |
| `test/modules/split/impl_dog.h.ct:21` | `pub struct Dog *dog_get(void);` + 不带 `pub` 的定义 | 生成 `impl_dog.h` 有 `dog_get` 原型，`.c` 定义是 external；删声明即 V2 |
| `semantics/TypeCheck.type.ct:53-68` | 16 条跨 unit 门面 | V3；定义在 `TypeInfer.h.ct` / `TypeInitRewrite.h.ct` |
| `tir/TBuilder.type.ct:361-367` | 3 条声明与 `pub` 定义签名不同 | R4-0 的 `dup_pub_sigdiff`；基线生成头用定义签名，声明是陈旧源 |

`impl_dog.h.ct` 的生成头（基线 seed 的期望文件）只有一行原型：

```console
$ grep -n 'struct Dog \*dog_get' test/modules/split/impl_dog.expected.h
8:struct Dog *dog_get(void);
$ grep -n 'struct Dog \*dog_get' test/modules/split/impl_dog.expected.c
35:struct Dog *dog_get(void)
```

定义行没有 `static`，正是声明把 `is_pub` 粘住的证据。

## 4 对 R4-2/R4-3/R4-4 的约束

1. **只删 `dup_pub`**：同文件、同签名、定义带 `pub`。`pub_source`（654）与
   `xunit_pub`（20）不删。
2. **属性/文档先处理**：带 `__attribute__` 的声明不删（当前 0 条）；带文档的
   27 条 `dup_pub` 先搬运注释，或由 REVIEW 明确同意丢弃。
3. **每批核对 `.h` 顺序**：声明与定义不同序的 unit，删除会重排 `.h` 原型；
   `.abi.h` 的 hash/顺序不变。R4-2/`CallTemps` 同序，无需处理。
4. **跨 unit 声明不删**：`TypeCheck` 门面、`Diag`/`EmitterTry` 等 20 条是消费者
   唯一的原型来源。
5. **R4-3 的 `static` 按调用图**：前向引用/互递归保留；只有定义先于首次调用
   的 forward 才可删。R4-1 不改变该规则。

## 5 复现

```console
$ sh selfhost/seed-ct.sh build .temp/build/ct-ast-baseline
$ TMPDIR=.temp/tmp sh test/ref4/s2_probe.sh .temp/build/ct-ast-baseline
s2_probe: OK (20 checks)
```

探针只读仓库源码；所有夹具都在 `mktemp -d` 下，退出即删。

## 6 未覆盖

- `.abi.c` 的 trait 方法桥接未在本探针里重跑：`test/ast/abi_adapter.sh`（gate 8）
  覆盖 A/B/only/pub/xunit 五种形态，R4-2/R4-3 的最终门禁会复跑。
- 属性只测了声明上的 `unused`；`format`/`noreturn` 的语义差异不改变结论（属性
  随声明出现/消失），未单独立夹具。
- 声明顺序只测了同一 unit 的两个函数；跨 unit 的原型顺序由 V3 的头文件归属决定，
  不在 R4-4 的删除范围内。
