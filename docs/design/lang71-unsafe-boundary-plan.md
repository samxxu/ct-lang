# LANG-71 方案 · 显式 `unsafe` 边界

> 中文。ARCH 起草 2026-12-12，锚点 `v1.7.11`（实测环境 `ct-ast v1.7.11`，由冻结 seed 构建）。
> 状态：accepted（EDITOR `judge-p39-2` 2026-12-12 复签；REV 终审 verified `0c2efc14d`）。
> 决策：8 项已由 USER 2026-12-12 确认（按推荐方案）；修订不改变这 8 项的口径，只修内部一致性与不可验收表述。
> 补丁：本方案同步给已签的 [memory-model](../memory-model.md) §8.3 打补丁（拆分“strict 硬错/`unsafe` 不豁免”与“U1–U3/`unsafe` 解除”，补 `printf`/§4.67 例外、strict-only 强制面、allow 单元隐式 unsafe、透明区域、braceless、trait 限制）；该补丁**已由 EDITOR 复签**（2026-12-12，原签收见 memory-model §14）。
> 性质：**决定稿（ARCH）**。本文件只写文档，不改源码、不碰 `selfhost/**`、不碰 `bootstrap/`；ARCH 不自签，签收与 issue 状态见 §14。
> 依据：[LANG-71](../../issues/lang/lang-71-unsafe-boundary.md)、[LANG-70](lang70-memory-model-plan.md) D6、
> [内存模型](../memory-model.md) §8/§10（已 accepted；本文件引用它，并在 §8.3 上打补丁，补丁已复签）、
> [线程契约](../threading-contract.md)、[C Shim 契约](../c-shim-contract.md)、
> [C 互操作矩阵](../c-interop-semantics-matrix.md)、spec §4.9/§4.41/§4.66/§4.67、[LANG-63 政策](../process/breaking-change-policy.md)、
> [诊断码 registry](../diagnostics/codes.md)。

| 项 | 值 |
| --- | --- |
| 目标 | 把 C/FFI 调用、映射调用、手工内存、`void *` 解引用、内联 C 收进可搜索的 `unsafe` 边界 |
| 口径 | `unsafe` 是**调用边界标记**，不是 provenance 检查器/沙箱（memory-model §8.3） |
| 落点 | 本文件；[blocker-resolution-plan](https://github.com/samxxu/ct-governance/blob/main/docs/planning/blocker-resolution-plan.md) §3 已指向本文件（旧名 `design/unsafe-boundary.md` 作废，不另建第二份） |
| 强制面 | **只在 strict 单元**（默认）；`c-boundary = allow` 的包是**单元级审计面**（memory-model §8.2、D-032） |
| 现状 | 1.x 没有 `unsafe` 关键字；strict 已硬错挡掉大部分 C 出口（见 §9.1 实测） |
| 签字 | 见 §11；本稿不自签 |

## 1 结论摘要

1. **两种形态**：语句区域 `unsafe { … }` + 定义处修饰（自由函数/固有方法/静态方法）。**不做表达式级**；区域是**透明标记**（不开新作用域），所以任意单条表达式都能被区域覆盖。
2. **强制面只在 strict 单元**：strict 是"safe 代码"的定义域；`c-boundary = allow`（`selfhost/ct-ast`、`lib/core`、显式 allow 的 host mock）是 C 边界本体，按 **单元级隐式 unsafe** 处理，不要求逐点标记（否则编译器自身数千处 libc 调用都要标，收益为零）。
3. **strict 里新增的强制项只有三条**：U1 `.m.ct` 静态映射方法调用；U2 调用声明为 `unsafe` 的 Ct 函数（公开 unsafe 构造器：`Str::from_char_str`、`Str::from_bytes`、`Vec<T>::from`、`Map<K,V>::from`；`char *.to_str` 属 U1）；U3 `void *`/整数 → 指针的 cast（字面量 `0` 除外）。其余（shim 函数调用、`extern`、`malloc/free`、`#ct-raw`、外部 `#include`）**已经是 strict 硬错**，`unsafe` 不能豁免，也不该豁免。
4. **safe 仍 safe**：Ct 自有 `T *` 的解引用/下标/取字段（D6 ③ 的完整列表）、`own`/`delete`/`defer`/`Drop`、数组与切片索引、`atomic`、容器 API、`Str`/`String` 的普通方法（被声明为 `unsafe` 的构造器除外）。**不要求**给指针解引用加 `unsafe`。
5. **safe wrapper 只有一种**：`.ct`/`.h.ct` 里**未标 `unsafe`** 的 Ct 函数；其体内所有 C 交互必须在 `unsafe` 区域内。`.m.ct` 不能定义函数、也不能暴露 safe wrapper——映射调用本身就是 C 调用。
6. **`#ct-raw` 不新增标记**：预处理器块无法被语句区域包裹；处置是「strict 硬错（既有）+ allow 单元隐式 unsafe」，审计靠 `grep -n '#ct-raw'`。
7. **诊断分两段**：迁移窗 `W-LANG-002/003/004`（warning，`ct check` 不升级）→ 2.0 `E-LANG-002/003/004`（error）；单一开关 `--unsafe-level=warn|error` 让 2.0 形态今天就能验。
8. **自举边界是硬约束**：**不在 `selfhost/**`/`lib/core` 写 `unsafe` 标记，不碰 `bootstrap/`**；这两个包是 allow 单元，本来就不需要标记（allow = 边界），所以 seed 流程与今天一致。

## 2 决策表

| # | 决策 | 决定 | 依据/后果 |
| --- | --- | --- | --- |
| D1 | 语法形态 | `unsafe { … }` 语句区域 + 定义处 `unsafe` 修饰；无表达式级 | Rust 的表达式级需要块表达式语法改造；透明区域让表达式级变得不必要 |
| D2 | 区域语义 | **透明标记，不是作用域**：不建符号表帧、不新增清理层（`own`/`defer` 仍在外层块登记并执行）、`break`/`continue`/`return`/`goto` 不变；`own` 仍在**外层块**出口释放 | 否则 `unsafe { Str s = …; }` 的 `s` 出不去，逼出表达式级或声明外提 |
| D3 | 强制面 | 仅 strict 单元执行 U1–U3；allow 单元 = 单元级隐式 unsafe，`unsafe` 标记可选、不诊断 | memory-model §8.2/§8.3、D6 ⑤；避免编译器自身大规模改造 |
| D4 | 必须 unsafe | U1 映射调用、U2 `unsafe` 声明调用、U3 `void*`/整数→指针 cast（字面量 `0` 除外）；FFI 回调的 ctx 解引用由 U3 覆盖 | §4 边界表 |
| D5 | 仍 safe | Ct 自有 `T*` 解引用、`own`/`delete`、`&local`、字段/数组元素、`Box.at`/`Vec.at`/`Map.get`、切片下标、`atomic`、`printf` 族、`Str`/`String` 普通方法（`unsafe` 构造器除外） | memory-model §8.3 的既有列表，不改判 |
| D6 | 手工内存 | strict 里 `malloc/free/calloc/realloc` 已是硬错（不能靠 `unsafe` 救，见 §5.1bis）；allow 里隐式 unsafe；`own p = malloc(…)` 在 allow 单元保持原样，**不需要**加标记 | 实测见 §9.1；这样 `own` 仍是安全所有权构造 |
| D7 | 包装 | 每个 C 函数最多一个 safe wrapper（非 unsafe 的 Ct 函数，体内 C 交互在 `unsafe` 区域）；shim 的 `borrow`/`transfer-in`/`transfer-out`/`ctx:` 由 wrapper 翻译 | D6 ④、c-shim-contract O-1…O-8/C-1…C-6/D-1…D-5 |
| D8 | 诊断 | 窗内 `W-LANG-002/003/004`；2.0 `E-LANG-002/003/004`；`--unsafe-level`；`ct check` 窗内不升级（显式例外） | §5.2；LANG-63 |
| D9 | 迁移 | 窗口起点 = M3 开卡时确定的 `version-minor`（`v1.<n>.0`）；**M3 未开卡前起点待定**；窗内 warning ≥1 个完整 MINOR，2.0.0 硬错；仓内 strict 语料在 M3 内迁完；不提供自动迁移 | §7；M3 是 roadmap milestone，暂无 phase 卡片 |
| D10 | 自举 | **不在 `selfhost/**`/`lib/core` 写 `unsafe` 标记，不碰 `bootstrap/`**（两者是 allow 单元，本来就不需要标记） | §7.3 |
| D11 | 关键字 | 上下文关键字：语句位置后接 `{`、或声明位置修饰函数头；其余位置是普通标识符 | 实测 `int unsafe = 3;` 可编译，仓内零个同名标识符 |

## 3 语法与语义

**S1 区域**：`unsafe` 在语句位置、后接 `{` 时开启区域，到匹配 `}` 结束。区域内可含任意语句（`own`/`defer`/`errdefer`/`return`/`break` 都按外层块规则）；空区域 `unsafe { }` 合法；区域可嵌套，冗余标记不报诊断。区域**不改变**生成的 C（不发射任何字符、`#line` 不变），因此 goldens/seed 不变。`unsafe` 只能作为**块语句**，braceless 形态见 S1b。

**S1b braceless 不接受**：`unsafe` 区域只能出现在**语句列表**里；作为 braceless 控制结构的 body 时**直接硬错**，父结构是 `if`/`else`/`for`/`while`/`do`/`loop` 一律拒绝：`error: an unsafe block cannot be the body of a brace-less 'if'; add braces around the body`（关键词按实际替换）。这是**语法级硬错**，码位在 M3 开卡时取下一个空闲 parse 码（本文 `E-PARSE-024` 只是预分配候选；实现提交按 LANG-25 在 `docs/diagnostics/codes.md` 登记），不在迁移窗、不随 `--unsafe-level` 变化；编译器**不得**替它补 `{}`、不得因此改变 AutoDrop 或清理顺序——这是诊断，不是语法糖。`if (c) { unsafe { … } }` 合法；`if (c) unsafe { … }` 红。

```ct
void probe(const char *raw)
{
    unsafe {
        Str s = Str::from_char_str(raw);   /* U2：公开 unsafe 构造器 */
        int n = s.len();                   /* 区域内；s 在区域结束后仍可见（D2 透明） */
        printf("n=%d\n", n);
    }
}
```

**S2 函数修饰**：`unsafe` 写在函数**定义**（自由函数、固有方法、`pub static` 方法）的声明位置，位于 `pub` 之后、`static`/返回类型之前。函数体整体即 unsafe 区域，调用方必须在 `unsafe` 区域内。trait 声明与 trait impl 方法上的 `unsafe` 不在 M3 范围（规范源见 memory-model §8.3）。

```ct
impl Str {
    /* 函数体是安全代码，但调用方契约（C 指针生命周期）不安全 ⇒ 声明为 unsafe */
    pub unsafe static Str from_char_str(const char *p) { … }
}

unsafe int worker_entry(void *context)        /* 函数级：整段是 unsafe 区域 */
{
    struct Ctx *c = (struct Ctx *)context;    /* U3 */
    return c->n;
}
```

**S3 上下文关键字**：`unsafe` 只有两种位置是关键字；`int unsafe = 3;`、`struct S unsafe;` 仍是合法标识符。若某单元已有名为 `unsafe` 的 typedef/类型（仓内零命中），迁移时改名。

**S4 明确不做**（见 §10）：表达式级 `unsafe`、`unsafe` 作用域/生命周期语义、trait 方法上的 `unsafe`、per-recipe safe 标记、allow 单元的逐点检查。

## 4 边界表（逐操作）

| 操作 | 1.x 现状（实测） | M3 归属 | 诊断 |
| --- | --- | --- | --- |
| 调用 shim 头声明的 C 函数（strict） | **硬错**：`a strict C boundary forbids a call to undeclared function 'x_add'` | 不变 | 既有 strict 文本 |
| 调用 `extern` 函数 / 裸 C 原型（strict） | **硬错** | 不变 | 既有 |
| 手工 `malloc/calloc/realloc/free`（strict） | **硬错**（`'malloc'` 同一条） | 不变；`unsafe` 不放宽 | 既有 |
| `#ct-raw`（strict） | **硬错** | 不变 | 既有 |
| `#ct-raw`（allow 单元） | 允许 | **隐式 unsafe**（无标记） | 无；审计 `grep -n '#ct-raw'` |
| 任何 C 调用 / `malloc` / `free`（allow 单元） | 允许 | **隐式 unsafe**（单元级） | 无 |
| `.m.ct` 静态映射方法调用（strict） | **允许（缺口）**：`char *p; p.len()` rc=0 | **U1**：必须进 `unsafe` | `W/E-LANG-002` |
| 调用 `unsafe` 声明的 Ct 函数（strict） | 无此形态 | **U2**：必须进 `unsafe` | `W/E-LANG-003` |
| `void *` / 整数 → 指针 cast（strict） | **允许（缺口）**：`(void*)s` + `(char*)v` rc=0 | **U3**：必须进 `unsafe`（字面量 `0` 作空指针常量除外） | `W/E-LANG-004` |
| `T *` 解引用/下标/`->`（Ct 自有） | 允许 | **仍 safe** | 无 |
| `own T *p = malloc(…)`（allow 单元） | 允许 | 仍允许（`own` 是安全构造；C 调用在 allow 单元隐式 unsafe） | 无 |
| `delete p`、`own p = 0` | 允许 | **仍 safe** | 无 |
| `printf` 族（§4.67 显式 libc 例外） | 允许（strict 也允许） | **仍 safe**（唯一 C 调用例外） | 无 |
| FFI 回调（Ct 函数交给 C，`void *ctx`） | 由 allow 单元承载 | 可以是 safe wrapper（ctx 解引用在函数内 `unsafe` 区域）；整段是边界代码时推荐 `unsafe`；allow 靠 review | `W/E-LANG-004`（strict） |

> `void *` **不能直接解引用**（类型错误）；必须先 cast 成具体指针类型，而该 cast 就是 U3。所以"解引用 `void *`"由 U3 覆盖，不另设诊断。`T *` 与 `void *` 之间**安全方向**是 `T * → void *`（传 ctx/回调参数），不要求 `unsafe`。字面量 `0` 是空指针常量：`(T *)0`、`void *p = 0` 都**不**要求 `unsafe`（只排字面量 `0`，`(T *)n` 的整数 `n` 仍属 U3）；`0L`/`0x0` 同为空指针常量（**非阻断**：A71-4 暂只测 `0`，M3 实现时按 C 规则一并认作空指针常量）。

## 5 与 strict C boundary 的关系

**5.1 `unsafe` ≠ `--c-boundary=allow`。** `unsafe` 只解除 U1–U3 的 unsafe 诊断；strict 的 `#include`/`extern`/裸原型/函数式宏/`#ct-raw`/未声明调用**一律不变**。反过来，`c-boundary = allow` 不产生 `unsafe` 义务（D3）。

**5.1bis `unsafe` 不是"允许危险操作"的开关。** 在 strict 单元的 `unsafe` 区域里仍然**不能**写 `malloc`、`#include`、`extern`、`#ct-raw`——这些是文件/边界级硬错，区域管不到。strict 里做手工内存与 C 调用的**唯一合法通道**是 `.m.ct` 映射到 shim（`transfer-out` + 配对释放，见 §6 W-5）：`unsafe` 标记的是"我调用了映射"，不是"我获得豁免"。这也解释了为什么 §4 表里手工 `malloc/free` 在 strict 是硬错而不是 U 集成员。

**5.2 诊断码**（新，`LANG` 域；registry 只追加）

| code | 级别 | 含义 | 消息（固定文本） |
| --- | --- | --- | --- |
| `W-LANG-002` | warning（窗内） | strict 单元里调用 `.m.ct` 映射方法 | `a call to the C mapping 'len' must be inside an unsafe block or an unsafe function` |
| `W-LANG-003` | warning（窗内） | strict 单元里调用 `unsafe` 函数 | `a call to the unsafe function 'from_char_str' must be inside an unsafe block or an unsafe function` |
| `W-LANG-004` | warning（窗内） | strict 单元里 `void*`/整数 → 指针 | `a cast from 'void *' to 'struct Ctx *' must be inside an unsafe block or an unsafe function` |
| `E-LANG-002/003/004` | error（2.0） | 同上三条的硬错形态 | 同文本 |

- 2.0 切换时 `W-LANG-002/003/004` 在 registry 标 `retired`，不重编号。窗内 `ct check` **不升级**本族（显式例外；理由：存量未迁移，升级会让窗内在 `ct check` 下全树红）。`--check-level` 不影响本族。
- `--unsafe-level=warn|error`（`ct build`/`ct compile`/`ct check` 均接受）：1.x 默认 `warn`；2.0 默认 `error` 且 `error` 全覆盖（`warn` 值被拒）。只能升级不能降级；无全局 off。
- 每处调用点各报一次（不跨文件去重）；warning 不改变退出码，error 退出 1。

## 6 shim / `.m.ct` 包装规则

| # | 规则 |
| --- | --- |
| W-1 | `.m.ct` 是映射单元：不得定义函数（既有硬错）、不得分配、不得创建 `own`（契约）；recipe 是 C 文本，映射调用**一律按 C 调用处理** ⇒ strict 里必须在 `unsafe` 区域内（U1）。`.m.ct` 不能暴露 safe wrapper。 |
| W-2 | **谁能暴露 safe wrapper**：只有 `.ct`/`.h.ct` 中未标 `unsafe` 的 Ct 函数/方法。每个 C 函数最多一个；体内所有 C 交互在 `unsafe` 区域内；失败返回 `Result`/`Option`，不 `abort`（core OOM 除外）。 |
| W-3 | `/* borrow */`：wrapper 只在本调用内使用，不保存视图、不 `release`、不跨线程；wrapper 返回视图时文档必须写 owner 存活期。 |
| W-4 | `/* transfer-in */`：wrapper 调用后不得再碰该句柄；若 Ct 侧仍需访问，先复制或重新 `borrow`；wrapper 注释写明「返回后归 shim」。 |
| W-5 | `/* transfer-out */`：wrapper 必须返回 owning 形态（`own T *` 或带 `impl Drop` 的包装类型）并用配对的 `<domain>_free`/`release`（c-shim-contract O-4）；**不得**把裸 `T *` 以「调用方负责释放」的口头约定交回 safe 代码（Ct 的 `T*` 解引用是 safe，编译器不会替它记释放责任）。 |
| W-6 | `/* ctx: isr\|task */`：wrapper 注释保留 ctx 标签；ISR 路径禁止分配/阻塞/`Drop`/retain/release/`printf`（D-3、C-4/C-5）。编译器不检查，属 review 义务。 |
| W-7 | 回调：Ct 函数可以是 safe wrapper，只要 `void *ctx` 的解引用在函数内的 `unsafe` 区域（U3）；函数体整段都是边界代码时推荐直接标 `unsafe`。把函数交给 C 发生在某个 C 调用内（strict 中即 U1/U2 区域）。不强制整函数 `unsafe`。 |
| W-8 | `Str`/切片跨边界只走 `const char *` + len（N-7）；shim 头不得出现 Ct 内部类型（N-6）。 |

**伪 safe wrapper 的两种形态**：① 未标 `unsafe` 却直接写 U1/U2/U3 → 编译器可查，`W/E-LANG-002/003/004` 打红；② 有 `unsafe` 区域但漏了 NULL 检查/长度检查/把借用视图返回给更长寿命 → 编译器不查（见 §10），靠 review + ASan 负例（`examples/tour/15_memory/manual_shim_wrong` 同类）。

## 7 迁移窗与步骤

**7.1 窗口**：按 LANG-63 标准窗。M3 目前是 [MEM-OWN 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) 的 **milestone，没有 phase 卡片**；窗口起点 = **M3 开卡时**该 phase 的 `version-minor` 对应版本 `v1.<n>.0`。**M3 未开卡前，窗口起点待定（pre-card）**；开卡时把 `n` 写进 phase 卡片并回填本节。本方案不预设 `n`、也不宣称“机械可查”。旧写法（未标 `unsafe` 的 U1–U3 点）继续可编译但报 warning，**至少保持一个完整 MINOR**；`v2.0.0` 起硬错。2.0 形态今天即可验证：`--unsafe-level=error`。

**7.2 现有代码怎么标**
1. 跑 `ct build --unsafe-level=warn`，得到 `W-LANG-002/003/004` 清单（这是唯一迁移清单）。
2. 若该调用点所在函数整体就是 C 包装 → 整个函数加 `unsafe`（推荐，最小改动）。
3. 否则在调用语句外层插 `unsafe {` … `}`；区域透明，声明无需外提。
4. 复跑直到 0 命中；再用 `--unsafe-level=error` 复核。
5. 不提供自动迁移工具：区域边界是契约判断（哪些语句属于 C 边界），自动插入会扩大 unsafe 面、掩盖 reviewer 的责任。
6. 仓内 strict 语料（`test/**` 的映射单元消费方、`examples/**`、`test/bindings/**`）在 M3 内迁完；否则 `check-ast` 的 diagnostics golden 会因新增 warning 而漂移。`own p = malloc(…)` 一类在 allow 单元，**不在**迁移清单内。

**7.3 自举边界（硬约束）**
1. M3 实现提交：解析器/检查器支持 `unsafe`；**不在 `selfhost/**`/`lib/core` 写 `unsafe` 标记**（`bootstrap/` 的冻结 seed 是旧编译器，不认识新语法），**不碰 `bootstrap/`**。
2. 门禁：`bash selfhost/check-ast.sh` 全绿；seed 流程与今天一致（出 tag 时 `bash selfhost/gen-seed.sh` 两次逐字节一致，gate 13）——源码没有新语法、生成 C 不变。
3. M3 之后也**不**在 `selfhost/**`/`lib/core` 写 `unsafe` 标记：二者是 allow 单元，按单元级隐式 unsafe 处理，标记只增加噪声。若将来要给 `realpath`/core 的 C 调用加标注，另开提案，不在本方案范围。

## 8 负例（夹具骨架）

| # | 构造 | 期望 |
| --- | --- | --- |
| N1 | `import core::CharStr; int f(char *p){ return p.len(); }`（strict） | `W-LANG-002`；`--unsafe-level=error` 时 rc=1 |
| N2 | 同 N1，把 `return p.len();` 放进 `unsafe { … }` | 0 诊断，rc=0 |
| N3 | `Str f(const char *p){ return Str::from_char_str(p); }`（strict） | `W-LANG-003`；`unsafe` 包裹后转绿 |
| N4 | `struct S *f(void *p){ return (struct S *)p; }`（strict） | `W-LANG-004`；函数加 `unsafe` 或区域包裹后转绿 |
| N4b | `struct S *f(void){ return (struct S *)0; }`（strict） | **0 条 U 诊断**（字面量 `0` 是空指针常量） |
| N5 | allow 单元（`ct.pkg: c-boundary = allow`）里 `free(p);`、`#ct-raw` | **0 条 U 诊断**（allow 是边界；防误期望） |
| N6 | strict 单元 `#ct-raw` / `#include <stdio.h>` / `malloc(4)` | 既有 strict 硬错，文本不变 |
| N7 | `int unsafe = 3;`、`struct S unsafe;` | 合法（上下文关键字） |
| N8 | 伪 safe wrapper：`.h.ct` 里 `pub Str wrap(char *p){ return Str::from_char_str(p); }` | `W/E-LANG-003` 打红；加 `unsafe` 区域后绿 |
| N9 | 语义型伪 wrapper：有 `unsafe` 区域、但漏 NULL/长度检查 | **不产生 U 诊断**（§10 未实现项）；由 review + ASan 负例兜底 |

## 9 验收判据与命令

**9.1 现状证据（2026-12-12，`ct-ast v1.7.11`（冻结 seed 构建），strict 目录内实测；两条 `ct build` 探针设 `CT_CORE_DIR=lib/core`）**

| 探针 | 结果 |
| --- | --- |
| 本单元 shim 声明 `x_add` 后调用 `x_add(1,2)` | rc=1，`error: a strict C boundary forbids a call to undeclared function 'x_add'; declare it in <base>.shim.h or map it in .m.ct` |
| `void *p = malloc(4); free(p);` | rc=1，同一条（`'malloc'`） |
| `own S *s = malloc(sizeof(struct S));` | rc=1，同一条（`'malloc'`） |
| `void *v=(void*)s; char *t=(char*)v; *t` | **rc=0（缺口 → U3）** |
| `char *p; p.len();`（`import core::CharStr`） | **rc=0（缺口 → U1）** |
| `Str::from_char_str(p)` | **rc=0（缺口 → U2）** |
| `int unsafe = 3;` | rc=0（上下文关键字安全） |

**9.2 判据（M3 落地后执行）**

> `<ct-ast>` = M3 分支构建出的编译器（`selfhost/check-ast.sh` 的 `$work/ct-ast`），**不是** `command -v ct`（那可能是旧版本）。每个夹具脚本都按这个参数收二进制。

| # | 判据 | 命令 | 阈值 |
| --- | --- | --- | --- |
| A71-1 | 本文件存在、≤300 行、无死链 | `wc -l docs/design/lang71-unsafe-boundary-plan.md; python3 test/docs/check-docs.py; echo $?` | `≤300`；`0` |
| A71-2 | 正例：区域/函数/标识符/嵌套/braceless 负例 | `bash test/ast/lang71_unsafe.sh <ct-ast>` | `OK lang71/unsafe`，rc=0 |
| A71-3 | 负例 N1/N3/N4/N8 在 error 形态打红 | 同上脚本的 `--unsafe-level=error` 段 | 每条 `error:` 命中固定文本；rc=1 |
| A71-4 | 负例 N4b/N5 证明 `0` 与 allow 不报 | 同上脚本 | 0 命中，rc=0 |
| A71-5 | 行为不变 | `bash selfhost/check-ast.sh`（gate 8）；`bash selfhost/check-goldens-ast.sh <ct-ast>` | 全绿；goldens 0 差异 |
| A71-6 | 实现提交不碰 seed、不写 CT 标记 | `git diff --stat <impl>^ <impl> -- bootstrap/`；`git diff -U0 <impl>^ <impl> -- selfhost/ lib/ \| grep -cE -e '^\+[[:space:]]*(pub[[:space:]]+)?unsafe[[:space:]]*\{' -e '^\+[[:space:]]*(pub[[:space:]]+)?unsafe[[:space:]]+[A-Za-z_]'` | 前者输出为空；后者为 `0`。第二条只匹配 Ct 标记用法（块 `unsafe {`、声明位 `unsafe <类型>`），**不**匹配实现自身的 `"unsafe"` 字符串、`is_unsafe`/`unsafe_flag` 等标识符或诊断文本 |
| A71-7 | 仓内 strict 语料迁移完成 | 按 `test/c-boundary-allow.tsv` 分流后，对其余 `examples/**`、`test/**` 入口逐条 `ct build --unsafe-level=error` | 0 error |
| A71-8 | 审计可搜索 | `test $(grep -rn 'unsafe' --include='*.ct' --include='*.h.ct' lib selfhost examples test \| wc -l) -gt 0; echo $?`；`#ct-raw` 同式 | 两条均 `rc=0`（迁移后有 unsafe 点；raw 仅在 allow 单元） |
| A71-9 | 诊断码注册一致 | `python3 test/docs/check-docs.py` | 码表与源码字面量集合一致 |

> A71-6 的 `grep -c` 在 0 命中时 rc=1；验收按输出文本 `0`，不按该 rc（非阻断）。

## 10 未实现项与不承诺

- 不做表达式级 `unsafe`（区域透明使之不必要；将来若要，是追加式 MINOR）。
- 不做 `unsafe` 的作用域/生命周期语义；它不是沙箱，也不提供线程安全。
- 不给 `.m.ct` recipe / shim 头提供 per-function safe 标记；映射调用一律 unsafe。
- 不检查 allow 单元内的逐点 C 交互（单元级审计面）。
- 不跟踪指针 provenance / 间接调用（函数指针变量存 C 函数）；strict 里拿不到 C 函数名，因此这不是 strict 侧的洞；allow 侧不查。
- 不做语义级 wrapper 正确性（NULL/长度/借用生命周期/ISR 上下文）——review + ASan + 真板兜底。
- 不支持 trait 声明/impl 上的 `unsafe`；`#ct-raw` 无标记；不提供自动迁移。
- 不改变 `ct check` 对既有 warning 的升级策略（本族为例外）；不改变 `c-boundary` 的任何行为。

## 11 签字事项（2026-12-12 已签）

| # | 事项 | 建议签署人 | 不签的后果 |
| --- | --- | --- | --- |
| 1 | `unsafe` 形态：透明区域 + 函数修饰，不做表达式级（D1/D2） | REQ + REV | LANG-71 无法进入实现；M3 无语法基线 |
| 2 | 强制面只在 strict 单元；`c-boundary = allow` 的包按单元级隐式 unsafe（D3） | **USER**（收窄 LANG-71 字面验收） | 要么接受编译器自身数千处标记，要么 LANG-71 无法收口 |
| 3 | `.m.ct` 映射调用一律 unsafe：`char *` 的 `CharStr` 38 个方法在 strict 中需要 `unsafe`，用户改用 `Str`/`String` 或自建 wrapper | **USER**（可感知的 API 降级） | 映射语法与"safe 代码不调 C"二选一 |
| 4 | `Str::from_char_str`/`from_bytes`/`Vec::from`/`Map::from` 改为 `unsafe` 声明（源码不兼容，走 LANG-63 窗） | REQ | 公开 unsafe 构造器无法标记，LANG-71 目标第 4 项落空 |
| 5 | 迁移窗 + 双阶段码 + `--unsafe-level` + 窗内 `ct check` 不升级 | REQ | 窗内全树红，或硬切违反 LANG-63 |
| 6 | `#ct-raw` 不加标记（strict 硬错 + allow 隐式 unsafe） | REQ | 内联 C 的处置悬空 |
| 7 | 自举边界：不在 `selfhost/**`/`lib/core` 写 `unsafe` 标记，不碰 `bootstrap/` | REQ + DEV 排期 | 旧 seed 无法解析新语法，check-ast/seed 门禁红 |
| 8 | §10 的未实现项（尤其伪 wrapper 语义不检查）被接受为 1.x 边界 | REQ + REV | LANG-71 会被要求做 provenance/borrow checker |
| 9 | memory-model §8.3 补丁（P1-1：A/B 段拆分、`printf` 例外、strict-only、allow 隐式 unsafe、透明区域、braceless、trait 限制） | **EDITOR 复签**（原 `judge-p39-2`） | 补丁不生效，M3 缺规范源；本方案与已签 memory-model 不一致 |

> USER 2026-12-12 已确认 8 项；REV 终审 verified `0c2efc14d`；第 9 项（memory-model §8.3 补丁）由 EDITOR `judge-p39-2` 复签，见 §14。

## 12 反例（防误读）

| 误读 | 纠正 |
| --- | --- |
| `unsafe` 是沙箱/安全保证 | 否；只是把 C 边界显式化，不阻止任何行为 |
| `unsafe { }` 是新作用域 | 否；透明标记，`own`/`defer` 仍归外层块 |
| `unsafe` 可以放宽 strict | 否；`#include`/`extern`/`malloc`/`#ct-raw` 在 strict 仍硬错 |
| Ct 自有 `T *` 解引用要 `unsafe` | 否；memory-model §8.3 的 safe 列表不变 |
| allow 单元"已经安全" | 否；是**审计面**，按单元级隐式 unsafe 处理 |
| 标了 `unsafe` 就说明代码安全 | 否；标记的是调用方责任，不是正确性证明 |
| `own p = malloc()` 在 strict 可用 | 否；strict 本来就硬错（实测），`unsafe` 也救不了 |
| 映射方法是零成本的，所以 safe | 否；零成本不等于无契约，映射调用就是 C 调用 |

## 13 修订记录（REV reopened 2026-12-12）

| 复核项 | 修订 |
| --- | --- |
| P1-1 | [memory-model](../memory-model.md) §8.3 重写：A 段 strict 硬错（`unsafe` 不豁免）/ B 段 U1–U3（`unsafe` 解除）；补 `printf`/§4.67 例外、strict-only 强制面、allow 单元隐式 unsafe、透明区域、braceless、trait 限制；§12-7 与 §14 同步；本文件头部声明补丁需 EDITOR 复签（§11-9；已复签，见 §14） |
| P1-2 | 新增 S1b：`unsafe` 只能作块语句；braceless 的 `if`/`else`/`for`/`while`/`do`/`loop` body 直接硬错，不补 `{}`、不改 AutoDrop |
| P1-3 | §7.1 窗口起点改为「M3 开卡时确定 `version-minor`；**未开卡前待定**」，删“机械可查”；D9 同步 |
| P2 | D10/§7.3/§11-7 改为「不写 `selfhost/**`/`lib/core` 标记、不碰 `bootstrap/`」；§1.4/D5 排除 U2 构造器；U3 排除字面量 `0`（D4/§4/N4b）；W-7 改为允许 safe wrapper + 内部 unsafe；A71-5 传 `<ct-ast>`（同时 A71-2 不再用 `command -v ct`）；A71-6 改 `git diff <impl>^ <impl> -- bootstrap/`；A71-8 改 `test $(…) -gt 0`；blocker plan §3 旧验收同步 |
| P3 | S2 删除无依据的 trait 硬错文本与“声明/定义必须一致”；trait 限制移入 memory-model §8.3；S1b 的 `E-PARSE-024` 改为预分配候选，最终码位在 M3 开卡时取下一个空闲 parse 码 |

**REV 复审（同日，3 处 + P3）**：① 头部“只引用、不重新定义”改为“引用 + §8.3 补丁（复签见 §14）”；② §1 落点改为 `docs/planning/blocker-resolution-plan.md` §3 已指向本文件（旧名 `design/unsafe-boundary.md` 作废），并同步 [lang70-memory-model-plan.md](lang70-memory-model-plan.md) D6 落点；③ A71-6 改为只匹配 Ct 标记用法（块/声明位），注明不含实现自身的字符串与标识符；P3 顺手：S1b 分配 `E-PARSE-024`（预分配）、memory-model/D2 改为“不新增清理层”措辞、§9.1 版本改 `ct-ast v1.7.11`（按 v1.7.11 冻结 seed 复跑 §9.1 全部探针，结果与 v1.7.9 相同）。

## 14 签收（2026-12-12）

- USER 8 项（D1–D8）2026-12-12 已确认。
- REV 终审 verified：commit `0c2efc14d`（REV 时方案 251 行；memory-model 219 行）。
- EDITOR `judge-p39-2` 2026-12-12 **accepted**：本方案整体；memory-model §8.3 补丁，生效范围 `55c7f0818..0c2efc14d`（memory-model 的 §8.3、§11 unsafe 行、§12 判据 7、§14；其余节未改）。
- 非阻断：① A71-6 的 `grep -c` 零命中 rc=1，按输出 `0` 判；② `0L`/`0x0` 同为空指针常量，A71-4 暂只测 `0`；③ `E-PARSE-024` 仅预分配候选，最终码位在 M3 开卡时取下一个空闲 parse 码。
