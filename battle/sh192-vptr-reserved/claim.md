# battle/sh192-vptr-reserved 主张书（主张席 DEV，方案 A）

- 席位：主张席（DEV）
- HEAD：`ac60af198`（`git rev-parse --short HEAD`）
- 日期：2026-12-28
- 结论建议：**A（全量改名）**，目标拼写 **`ct_<low>_vptr`**
- 明确边界：**不改 ABI/导出面**；**不宣称 SH-192 关闭**；不夹带 `__ct_*`、attribute、VLA、非 GNU 平台事项。

---

## 1 目标拼写与范围（J-2）

### 1.1 目标名

把发射器生成的每个 vptr 成员名从

```text
__<low>_vptr
```

统一改为

```text
ct_<low>_vptr
```

其中 `<low>` 是现发射器对 trait `use` 拼写做小写化后的文本（可能含单元段，如
`symbols_structops`）。映射是 1:1、全量、无例外：

| 现状（bootstrap） | 目标 |
| --- | --- |
| `__greeter_vptr` | `ct_greeter_vptr` |
| `__symbols_structops_vptr` | `ct_symbols_structops_vptr` |
| `__lex_lexops_vptr` | `ct_lex_lexops_vptr` |

依据：对 bootstrap 的 181 个名字做形状校验，**181/181** 匹配
`^__[A-Za-z0-9]+(_[A-Za-z0-9]+)*_vptr$`（E1-b 的 `shape_ok=181` 可复算）。因此目标名不会出现：
词首 `__`、任何位置 `__`、`_` 后接大写字母；不落入 C99 §7.1.3 的保留命名规则。前缀
`ct_` 是既有生成 C 符号前缀（D-055 的 `ct_abi_bridge_` 也在此命名空间）。

备选 `ct_vptr_<low>` 同样非保留，但会同时改变前后缀、扩大 diff 且丢掉与 `use`
拼写的一一对应；`ct_<low>_vptr` 只需把现有格式串中的 `__` 换成 `ct_`，选择前者。

**已知残余代价（诚实登记）**：现名以 `__` 开头，用户按 C99 不应使用；新名落在
编译器 `ct_` 前缀下，若用户 struct 恰好声明同名字段 `ct_<low>_vptr`，生成 C 会出现重复
成员。A 应带一条生成名撞车检查/稳定硬错（或纳入既有名字查重），不能静默。这不改变
ABI，但属于 A 的实现成本。

### 1.2 改动范围

只改生成 C 的**成员标识符拼写**，不改：

- vtable 符号名 `ct_<Tag>_<Trait>_vtable`、派发函数、wrapper、bridge、导出符号；
- struct 字段顺序、类型、偏移、`sizeof`、对齐；
- `.abi.h` / `.abi.c`（见 §2.2）；`--lib` 导出面；
- C 调用约定与 `.abi.h` 的 `ABI_VERSION`/`ABI_HASH`；
- 运行时 `ct_runtime.c/.h` 与 `--emit-c` 产物集。

范围包含同步项：发射器格式串、由它生成的 seed（`bootstrap/` 与
`bootstrap/MANIFEST.sha256`）、测试期望/goldens 与少量按名断言脚本、以及
`docs/language-spec.md` §4.2/4.4/4.5 的示例文本（由新 accepted D 与 REQ 签收，见 §5）。

---

## 2 现状、分布与 ABI（J-1）

- 当前 seed（即 `bootstrap/ct-ast` 的 128 `.c` + 130 `.h`）中：
  **181 个不同** `__*_vptr` 成员名、**7,495 次**出现、分布在 **96** 个 `.c/.h` 文件中。
- bootstrap 以及 test 下 `.abi.h` 的命中为 **0**；生成物中的 vptr 是 struct 内部成员，
  不是链接符号、不在导出面。
- 发射器源码中的格式串落在 **5** 个文件的 **12** 行（见 §6 E1-a 清单）。
- D-113 的 accepted 记录与上述数字一致：`docs/decisions/D-113.md:17` 登记
  「`__*_vptr` 成员名（181 个，7,495 次）」为真正残留；且 D-113:18 明确不能宣称
  SH-192 合规完成。**A 只消掉这一族，不消掉 `__attribute__` 924 等与文件作用域
  `_ct_init`/`_ct_cl_*`，因此 A 也不宣称 SH-192 关闭。**
- 与 `__ct_*` 区分：D-113:14 记录词首 `__ct_` 标识符当前为 0；本战是已登记的
  `__*_vptr` 残留，不是把 D-113 拒绝过的 `__ct_*` 迁移再提一遍。
- D-055 的约束是「`.abi.h` 不得出现 `_vtbl`、`_iface`、`__vptr`……」 
  （`docs/decisions/D-055.md:200`）以及「不把 Ct vtable/`_iface`/`__vptr` 暴露给 C」
  （D-055:357）。A 不新增任何 vtable/vptr 到 `.abi.h`，改名后该禁令仍满足；新 D 只需
  记明新拼写 `ct_*_vptr` 同样不得进入公共 ABI。

### 2.1 为什么不是 ABI 变更

C 结构体成员的**名字**不参与调用约定、布局或链接；结构体布局只由字段的顺序、类型和
数量决定。改名不移动字段、不改类型、不增删字段，故 `sizeof`、offset、vtable 调用与
运行行为逐字等价。`.abi.h` 只声明函数与不透明前向声明，当前扫描 0 命中，改名后仍为 0。

### 2.2 为什么必须动 spec（不利事实，见 §7 E2）

当前 `docs/language-spec.md` 把旧拼写写进示例（422、454–459、477、489、502–503；
共 33 行命中该命名形态）。实现与 spec 目前一致；A 改名后**必须同批**由 REQ 起草新的
accepted D 并更新 spec §4.2/4.4/4.5，否则形成实现—规范漂移。D-113:19–21、27–28
已规定这类发射名契约变更需新 accepted D、EDITOR+USER 签收，不能以本判决直接改
accepted 决策或 spec。

---

## 3 可行性（J-2）

### 3.1 发射器只有 12 处格式串

E1-a 原始清单显示全部生成点：

| 文件 | 行 | 作用 |
| --- | --- | --- |
| `selfhost/ct-ast/emit/Init.type.ct` | 157、190 | 初始化项 / 语句形式的 vptr 写入 |
| `selfhost/ct-ast/emit/DeclWriter.type.ct` | 631、1972 | struct / 接口值的 vptr 成员声明 |
| `selfhost/ct-ast/lir/LowerTypes.type.ct` | 1168、1212 | 降级缓冲中的设计器 / 语句文本 |
| `selfhost/ct-ast/emit/LirPrint.type.ct` | 1563、1567 | 方法派发打印 |
| `selfhost/ct-ast/emit/EmitWriters.h.ct` | 5709、5718、5727、5736 | 初始化 / 派发 / 装箱等打印 |

此外 `Parser.h.ct:5361,6024`、`LowerStmt.type.ct:884`、`Init.type.ct:163,214,290`
等注释也写旧拼写，建议随批更新，但它们不产生代码。总计 `grep` 命中 7 文件 19 行，
其中真正决定输出的 5 文件 12 行。

所有生成点都走同一 `low` 拼写；改 `__`→`ct_` 即可获得一致结果。selfhost 的 `.ct`
源码本身不直接引用 vptr 成员名（只有格式串/注释例外），所以不需要改 Ct 源级字段写法。

### 3.2 三处必须同步，否则编译失败

声明（DeclWriter）、初始化（Init / LowerTypes）、派发（LirPrint / EmitWriters）必须
同批切换；只改声明或只改派发会产生 `no member named ...` 的硬编译失败。这一点也直接
否定了方案 C 的“只改部分路径”（§9）。

### 3.3 生成物与 seed

因为变更在发射器源码（seed 编译的对象）里，需要既有 seed 先编出新编译器，再用
`CT_BOOTSTRAP_CT=<新编译器> bash selfhost/gen-seed.sh`（或仓库当前等价两段流程）
重签最终 seed；只重跑单轮无法冻结。变更只触及生成文本中的标识符，不改变行数，
因此 p88 发射行数度量原则上不变（见 E3 预测）。

---

## 4 成本/收益与回退（J-3、E4）

### 4.1 量化（可核对）

| 面 | 数量 | 说明 |
| --- | --- | --- |
| 发射器必改 | 5 文件 / 12 行 | E1-a 清单；另建议同步注释，合计 7 文件 / 19 行 |
| seed 生成物 | 96 / 258 个 `.c/.h` 文件 | 181 名 / 7,495 次；`MANIFEST.sha256` 随之重签 |
| 测试树 | 102 文件 / 362 次 | 其中 `*.expected.*` 65 文件、`test/goldens/**` 26 文件 |
| 按名断言脚本 | 5 个 `.sh` 精确依赖旧名（8 个 shell 文件提及 `_vptr`） | `p64_const_vtable.sh:60`、`sh183_cache_key_a0.sh:32`、`j5_leaf_overhead.sh:74`、`c2p_limits.sh:904`（动态）、`l29b2_methods.sh:66`（反向断言） |
| 测试基线重钉 | `test/modules/p39_lib/baseline.sha` | `split` 产物含 `__speak_vptr`（`test/modules/split/impl_dog.expected.c:29`），r8 需 `WRITE=1` 重签 |
| spec | 33 行示例 | 需新 accepted D + REQ 同批改 `docs/language-spec.md` |
| 不需要改 | p88 行数、census 行数 | 只改标识符文本，不改行数；但 golden/expected 与 p39 哈希要重签 |

### 4.2 影响门禁

- `bash selfhost/check-seed.sh`（两轮逐字节，MANIFEST）
- `bash selfhost/check-all.sh`（19 hard gates）
- `bash test/ast/p88_metrics.sh`（行数预测：应保持通过且计数不变）
- `bash test/ast/p192_fwddecl.sh`、`p192_ct_ror.sh`、`p192_no_dup_attr.sh`
- `bash test/ast/p64_const_vtable.sh`（需把 grep 断言改为 `ct_greeter_vptr`）
- `bash test/ast/sh183_cache_key_a0.sh`（探针源码改字段名）
- `bash test/ast/c2p_limits.sh`（动态前缀 `__${tr8low}_vptr` 改 `ct_`）
- `bash test/probes/j5_leaf_overhead.sh`、`bash test/ast/l29b2_methods.sh`（改名后的
  反向断言仍要通过）
- `bash test/modules/p39_lib/r8_probe.sh`（重签 baseline）
- `bash test/ast/abi_adapter.sh`（断言 `.abi.h/.abi.c` 无 `_vtbl|_iface|__vptr`：
  新拼写下继续无命中）
- goldens/expected 重生成（`selfhost/check-goldens-ast.sh` 等既有生成脚本）

### 4.3 回退步骤

A 是单目的、单发射器的文本改变：

1. revert 发射器改名提交（5 文件 12 行及注释）；
2. 恢复父提交的 `bootstrap/`（或由旧 seed 重新生成）与 `bootstrap/MANIFEST.sha256`；
3. 恢复父提交的 `test/**` 期望/goldens 与 `test/modules/p39_lib/baseline.sha`；
4. 无需用户项目迁移、无需 ABI/运行时回滚；`.abi.h` 本来就不变。

### 4.4 收益与残余

- **消除**：181 个 C99 保留成员名、7,495 次出现（全部当前 seed），且所有新生成 C
  不再带 `__*_vptr`。
- **不消除**（必须诚实列出）：`__attribute__` 等 924 次、文件作用域
  `_ct_init`/`_ct_cl_*`，以及其它保留名/SH-192 的 VLA、非 GNU 事项。SH-192 仍 open，
  不得引用 A 宣称「保留标识符合规完成」。

---

## 5 新决策、owner、窗口与边界（J-4）

### 5.1 需要新 accepted D：是

- 依据：D-113:19–21、27–28 要求发射名契约变更走新的 accepted 命名 D，且不能以
  battle 判决直接改 accepted 决策/spec。A 涉及 spec §4.5 的具体拼写示例，故需要
  新 D（例如 D-115，名称由 REQ 排号）记录目标拼写 `ct_<low>_vptr`、影响面与失效条件。
- 签收：REQ 起草；EDITOR + USER 签收（沿用 D-113 对同类变更的签收口径）。
- 关联：D-055 不删不改；新 D 注明 D-055:200/357 的「不得暴露内部 vtable」继续有效，
  只是禁现名由 `__vptr` 扩展为 `__vptr`/`ct_*_vptr`。D-064 的 `__ct_tmpN` 漂移与本战
  无关，不得夹带。

### 5.2 owner 与窗口

- owner：DEV（发射器/seed/测试/生成物）；REQ（新 accepted D + spec §4.5）；测试脚本
  由 test owner 复核（按 §7.12 T6）。
- 窗口建议：**01-19～01-23**（SH-192 既有窗口；D-112:19 的同类先例），不在本轮
  battle 内改源码/seed/test/docs；若用户以 B-5 要求立即实施，仍必须先有 new accepted D
  与 spec 同批，不得跳流程。

### 5.3 与 VLA / attribute / 非 GNU 的边界（不混杂）

| 已 accepted 决定 | 本次是否受影响 |
| --- | --- |
| D-111：VLA 维持、需新 ADR | 不动；A 不改 `Str.shim.h` 或 VLA 路径 |
| D-114：attribute 判 B、非 GNU out-of-scope | 不动；A 不宏化 `__attribute__`，不声称非 GNU 可编译 |
| D-055：ABI/`.abi.h`/vtable 边界 | 保持；`.abi.h` 零 vptr 命中不变 |
| D-113：`__ct_*` 不迁移、漂移需新 D | 不重开 `__ct_*`；只处理其已登记的 `__*_vptr` 残留 |
| SH-189 / SH-209 | 不夹带；A 不改变产物集/自包含口径 |

### 5.4 失效/重开条件

实施中若发现必须改 `.abi.h`/导出符号/字段布局/`--emit-c` 产物集/运行时契约，**停止并
另开 accepted D**；若新 D 或 spec 修订未获签收，A 不实施，回到登记；若测试之外出现
依赖旧 `__*_vptr` 的外部消费者或调试/脚本契约，按新范围重评。

---

## 6 E1（可复制命令 + 原始输出）

### E1-a 分布、ABI 与发射点

命令：

```bash
cd /Users/samxx/dsh-ws/ct-lang
echo "distinct=$(grep -rhoE '\b__[A-Za-z0-9_]+_vptr\b' bootstrap --include='*.c' --include='*.h' | sort -u | wc -l | tr -d ' ')"
echo "occurrences=$(grep -roE '\b__[A-Za-z0-9_]+_vptr\b' bootstrap --include='*.c' --include='*.h' | wc -l | tr -d ' ')"
echo "bootstrap_files=$(grep -rlE '\b__[A-Za-z0-9_]+_vptr\b' bootstrap --include='*.c' --include='*.h' | wc -l | tr -d ' ')"
echo "abi_h_hits=$(grep -rhE '\b__[A-Za-z0-9_]+_vptr\b' bootstrap test --include='*.abi.h' | wc -l | tr -d ' ')"
echo "emitter_fmt_sites=$(grep -rnE '__%s_vptr' selfhost/ct-ast --include='*.ct' | wc -l | tr -d ' ')"
grep -rnE '__%s_vptr' selfhost/ct-ast --include='*.ct'
grep -n '__symbols_structops_vptr' bootstrap/ct-ast/Symbols.h
```

原始输出：

```text
distinct=181
occurrences=7495
bootstrap_files=96
abi_h_hits=0
emitter_fmt_sites=12
selfhost/ct-ast/lir/LowerTypes.type.ct:1168:        n = source::TextNs::copy_into(buf + u, cap - u, source::ct_scratch_fmt("%s.%s__%s_vptr = &ct_%s_%s_vtable",
selfhost/ct-ast/lir/LowerTypes.type.ct:1212:        n = source::TextNs::copy_into(buf + u, cap - u, source::ct_scratch_fmt("%s%s.__%s_vptr = &ct_%s_%s_vtable;\n", u > 0 ? "" : "",
selfhost/ct-ast/emit/LirPrint.type.ct:1563:                fprintf(w->cursor.out, ".__%s_vptr->%s(&", low,
selfhost/ct-ast/emit/LirPrint.type.ct:1567:                fprintf(w->cursor.out, "->__%s_vptr->%s(", low,
selfhost/ct-ast/emit/EmitWriters.h.ct:5709:            fprintf(ct_host->env.out, ")->__%s_vptr, __FILE__, %d, \"", low, (*ct_host->env.arena->node(n)).line);
selfhost/ct-ast/emit/EmitWriters.h.ct:5718:            fprintf(ct_host->env.out, "->__%s_vptr->%s(", low, (*ct_host->env.arena->node(n)).text2);
selfhost/ct-ast/emit/EmitWriters.h.ct:5727:            fprintf(ct_host->env.out, ").__%s_vptr, __FILE__, %d, \"", low, (*ct_host->env.arena->node(n)).line);
selfhost/ct-ast/emit/EmitWriters.h.ct:5736:            fprintf(ct_host->env.out, ".__%s_vptr->%s(&", low, (*ct_host->env.arena->node(n)).text2);
selfhost/ct-ast/emit/DeclWriter.type.ct:631:                fprintf(self->ctx->host->env.out, "const struct %s_vtbl *__%s_vptr;\n", use, low);
selfhost/ct-ast/emit/DeclWriter.type.ct:1972:            fprintf(self->ctx->host->env.out, "    const struct %s_vtbl *__%s_vptr;\n", use, low);
selfhost/ct-ast/emit/Init.type.ct:157:            fprintf(f, "%s.__%s_vptr = &ct_%s_%s_vtable", prefix, low, base,
selfhost/ct-ast/emit/Init.type.ct:190:            fprintf(f, "%s.__%s_vptr = &ct_%s_%s_vtable;\n", recv, low, tb,
672:    const struct symbols_StructOps_vtbl *__symbols_structops_vptr;
```

### E1-b 测试/spec 依赖面

命令：

```bash
cd /Users/samxx/dsh-ws/ct-lang
git rev-parse --short HEAD
echo "test_files=$(grep -rlE '\b__[A-Za-z0-9_]+_vptr\b' test | wc -l | tr -d ' ')"
echo "test_occurrences=$(grep -roE '\b__[A-Za-z0-9_]+_vptr\b' test | wc -l | tr -d ' ')"
echo "test_expected_files=$(grep -rlE '\b__[A-Za-z0-9_]+_vptr\b' test --include='*.expected.*' | wc -l | tr -d ' ')"
echo "spec_lines=$(grep -cE '__[a-z0-9_]+_vptr|__<[^>]+>_vptr' docs/language-spec.md | tr -d ' ')"
echo "shell_files=$(grep -rlE '__[A-Za-z0-9_]+_vptr|__%s_vptr|_vptr' test --include='*.sh' | wc -l | tr -d ' ')"
echo "shape_ok=$(grep -rhoE '\b__[A-Za-z0-9_]+_vptr\b' bootstrap --include='*.c' --include='*.h' | sort -u | grep -cE '^__[A-Za-z0-9]+(_[A-Za-z0-9]+)*_vptr$' | tr -d ' ')"
grep -n '__speak_vptr' test/modules/split/impl_dog.expected.c
grep -n '__greeter_vptr' docs/language-spec.md | head -2
sed -n '60p' test/ast/p64_const_vtable.sh
sed -n '32p' test/ast/sh183_cache_key_a0.sh
```

原始输出：

```text
ac60af198
test_files=102
test_occurrences=362
test_expected_files=65
spec_lines=33
shell_files=8
shape_ok=181
29:static struct Dog g_dog = { .n = 7, .__speak_vptr = &Dog_Speak_vtable };
422:    struct Greeter_vtbl *__greeter_vptr;
477:struct Person p = { .name = "Tom", .age = 36, .__greeter_vptr = &Person_Greeter_vtable };
if grep -q '^    const struct Greeter_vtbl \*__greeter_vptr;$' "$tmp/prog.c"; then
    rc = c->__build_cacheops_vptr->key(c, path, "imports",
```

---

## 7 E2（file:line；至少一条不利于己方）

### 7.1 支持己方

| 锚点 | 内容/作用 |
| --- | --- |
| `docs/decisions/D-113.md:17` | accepted 记录确认残留为 181 个 `__*_vptr`、7,495 次；A 的目标正是这一族 |
| `selfhost/ct-ast/emit/Init.type.ct:157,190` | 初始化项/语句生成点，均打印 `__%s_vptr` |
| `selfhost/ct-ast/emit/DeclWriter.type.ct:631,1972` | struct/接口成员声明点，均打印 `__%s_vptr` |
| `selfhost/ct-ast/lir/LowerTypes.type.ct:1168,1212` | 降级缓冲文本生成点 |
| `selfhost/ct-ast/emit/LirPrint.type.ct:1563,1567` | 方法派发点 |
| `selfhost/ct-ast/emit/EmitWriters.h.ct:5709,5718,5727,5736` | 初始化/派发/装箱点 |
| `bootstrap/ct-ast/Symbols.h:672` | 生成物实例：`const struct symbols_StructOps_vtbl *__symbols_structops_vptr;` |
| `docs/decisions/D-055.md:200` | `.abi.h` 不得出现内部 vtable 符号；A 的 0 命中与不改 ABI 与之一致 |

### 7.2 不利于己方（必须正视）

| 锚点 | 内容 | 为何不利 |
| --- | --- | --- |
| `docs/language-spec.md:422`（另 454–459、477、489、502–503） | spec 直接写 `struct Greeter_vtbl *__greeter_vptr;` 与 `__<trait>_vptr` 重写示例 | A 会造成实现—spec 漂移，必须新 accepted D 与 REQ 改 spec（本席禁止写 `docs/**`） |
| `test/ast/p64_const_vtable.sh:60` | `if grep -q '^    const struct Greeter_vtbl \*__greeter_vptr;$' ...` | 按名断言；不同步改测试，A 会让该门禁失败 |
| `test/ast/sh183_cache_key_a0.sh:32` | `rc = c->__build_cacheops_vptr->key(...)` | 探针直接读取内部字段名，必须同步改 |
| `test/probes/j5_leaf_overhead.sh:74` | `l->__lex_lexops_vptr->next(l);` | 同上 |
| `test/modules/split/impl_dog.expected.c:29` / `test/modules/p39_lib/baseline.sha` | `. __speak_vptr` 出现在期望文件，r8 基线须重签 | 证明 A 不是“只改发射器”；成本是真实回归面 |
| `docs/decisions/D-113.md:11-12` | 上一战对 `__ct_*` 判 C′：主张 A 被拒、B 不采 | B/C 方会引为「已有一致先例」；A 需要论证为何 vptr 不同 |
| `docs/decisions/D-113.md:22-23,27-28` | 本轮零代码；未来命名 D 另排；重开需新 accepted 命名 D/用户指令 | A 不能在无新 accepted D 下直接落地；这是程序性硬前置 |
| `docs/decisions/D-114.md:11-15,25-26` | attribute 判 B、不授权改源码/seed/golden/测试 | B 方会引为「本轮同样应登记不实施」；A 必须靠 D-113:28 的「与 `__*_vptr` 同批改则范围重开」单独成立 |

---

## 8 E3（可证伪预测）

若 A 按 §1–§5 实施并重签，运行下列命令应得到指定结果；任一项不符即 A 不成立：

1. 对实施后的 seed 运行 E1-a 扫描：
   - `__[A-Za-z0-9_]+_vptr` 应为 **`distinct=0`、`occurrences=0`**；
   - `\bct_[A-Za-z0-9_]+_vptr\b` 应为 **`distinct=181`、`occurrences=7495`**（字段数/出现数不变，只换拼写）；
   - `bootstrap_files` 仍为 96（或仅因无关切片变化，不得出现新成员）。
2. `.abi.h` 扫描（`_vtbl|_iface|vptr`）仍为 **0** 命中；`git diff -- '*.abi.h'` 为空；
   `test/modules/p39_lib/lib.expected.abi.h` 字节不变，ABI hash 不变。
3. seed 总行数与 HEAD 相同（仅标识符文本变化）；`bash selfhost/check-seed.sh` rc=0；
   `bash test/ast/p88_metrics.sh` rc=0 且发射行数计数值与 HEAD 相同；
   `bash selfhost/check-all.sh` 输出 `check-all: OK (19 hard gates green)`。
4. 反向验证测试耦合：只改发射器而**不**同步测试时，
   `bash test/ast/p64_const_vtable.sh` 应失败于
   `FAIL p64cv: __greeter_vptr is not a pointer to const`；同步为
   `ct_greeter_vptr` 后应 rc=0。这预测了 A 的最小失败面，排除了「A 只改发射器即可」的说法。
5. 回归后 `bash test/modules/p39_lib/r8_probe.sh` rc=0（`baseline.sha` 已按新拼写重签）；
   `bash test/ast/sh183_cache_key_a0.sh`、`c2p_limits.sh`、`j5_leaf_overhead.sh`、`l29b2_methods.sh` rc=0。

---

## 9 E5（对 B/C 最强论点的 steelman 与回应）

> 说明：截至本主张书提交，反对席的 `counter.md` 尚未出证；以下引用目前已有的最强
> 反方文本：`question.md` 的方案 B/C 原文，以及已 accepted 的 D-113/D-114 原文。若
> 反对席后续给出更强制论据，本席在下一轮按 §7.11 追加 E1/E2 回应。

### 9.1 对 B 的最强论点

对方（B）原文：`battle/sh192-vptr-reserved/question.md:20`

> 「方案 B：保留当前 vptr 名，按当前 GCC/Clang 平台与 P3 登记，不投入大规模改名。」

以及既有判决原文：`docs/decisions/D-113.md:11-12`

> 「本轮不对 `__ct_*` 命名族做全量迁移；主张 A 被拒，B 不采。」

`docs/decisions/D-114.md:11-14`

> 「生成 C 的 `__attribute__((unused))` 本轮保持原样，不做 `CT_UNUSED` 宏化……非 GNU
> 编译器支持按 `requirements-pool:731` 登记为 out-of-scope/P3。」

**steelman（B 最有力的版本）**：在 Linux/macOS 的 GCC/Clang 上，词首 `__` 的成员名
从未被证明造成失败；这些名字是 struct 的成员而不是链接符号，不出现在 `.abi.h`
（E1-a 的 0 命中可证），而且 C99 §7.1.3 的保留是名称规则而非可观测的运行时错误。
181 个名字、7,495 次出现分布在 96 个 seed 文件、102 个测试文件和 33 行 spec 示例上；
为理论性命名问题付出两段自举、重签 seed/goldens、重写测试探针、新增 accepted D 和
spec 修订，收益为 0 运行时行为变化。D-113/D-114 刚刚在同类 hygiene 项上选择了
登记而非改名，SH-192 是 P3「随 SH-189 或 S7 后清账」，B 与既有处理一致。

**回应**：

1. **成本并非“大规模手工改名”**：生成点只有 5 文件 12 行格式串（E1-a），seed 与
   测试是确定性重生成/重签，不是逐文件人工判断；单目的、单发射器的替换，回退只需
   revert 一组提交（§4.3）。这是少量机械改动，不是新协议。
2. **B 会把残留永久冻结并增大以后成本**：D-113:17 已把它登记为“真正残留的 C99 保留名”；
   每个新切片都会继续复制这 7,495 次出现，未来迁移要重签的 seed/测试只会更多。
   P3 是优先级，不是正确性豁免；在不改变 ABI 的前提下现在消掉是最便宜的点。
3. **B 与 D-113 C′ 的先例不可直接类比**：D-113 拒绝的 `__ct_*` 族当前词首标识符数为
   **0**（D-113:14），主要残留在字符串字面量；本战 181/7,495 是实际成员标识符。
   D-113:27-28 还把「与 `__*_vptr` 同批改」写为范围重开条件，正是当前 battle。
4. **B 正确之处要承认**：A 不能消除 `__attribute__` 924 等、文件作用域
   `_ct_init`/`_ct_cl_*`，也不改变非 GNU 可编译性；所以 A 必须被表述为“消掉 vptr
   命名族”的局部卫生切片，而不是 SH-192 关闭，不得借 A 声称 SH-189/D-114 范围完成。
   在这一收窄下，B 的“无运行时收益”不再是反对理由，因为它的目标是名称合规而非行为。

### 9.2 对 C 的最强论点

对方（C）原文：`battle/sh192-vptr-reserved/question.md:21`

> 「方案 C：只改新生成/部分路径，或拆到未来 portability 决策。」

以及 D-113 原文：`docs/decisions/D-113.md:22-23`

> 「本轮零代码、零 seed 变更；……未来命名 D 另排。」

**steelman（C 最有力的版本）**：C 风险最低。可以先只让新生成路径用非保留拼写，
旧 seed/既有产物保持不动，等未来 portability 决策或 S7 再统一切换；这样避免一次性
重签 96 个 seed 文件和 102 个测试文件，也避免在 spec 与测试上制造大 diff。既然
D-113 已选择把命名变更留给未来 D，C 是同一原则的延伸。

**回应**：

1. **同一 struct 中每个 trait 只有一个 vptr 成员**，初始化（Init/LowerTypes）、
   声明（DeclWriter）与派发（LirPrint/EmitWriters）必须读写同一个名字。只改新路径
   会产生新旧两种成员名并存的生成 C；编译/派发任一侧用错就报 `no member` 硬错，
   必须同时维护两套消费逻辑，风险高于一次性全量切换。“只改新生成”还会让 seed、
   测试期望与新发射器互相混拼，回归面反而更难钉死。
2. **C 不消除任何当前保留名**：181/7,495 原样留在 HEAD 与所有既有 seed 中，SH-192
   的该项仍是未清；所谓“未来 portability 决策”没有 owner/窗口/截止条件，且未来仍要
   做同样一次全量替换，还多了兼容旧拼写的负担。
3. **A 已经把“未来 portability 决策”限定为 min 必要范围**：不触碰 VLA/attribute/
   非 GNU，只做 vptr 名替换；这正是 D-113 留下的“未来命名 D”。若新 accepted D 或
   spec 修订在本窗口拿不到，C（继续登记）是合理回退，但不能以 C 冒充“逐步降低
   违规数”——它降低的是 0。

---

## 10 结论

A 在 12 行发射器格式串上完成全量改写，消除 181 个 C99 保留成员名 / 7,495 次出现；
ABI/`.abi.h`/运行时不变。代价是确定性的 seed 重签、测试/goldens 同步与一次新的
accepted 命名 D + spec 修订；B 会把残留永久留下，C 只改部分路径会产生双拼写且不减少
当前违规。请求裁判：在**同时要求 new accepted D 与 spec 同批、且不宣称 SH-192/非 GNU
关闭**的前提下，采纳 A；若新 D 不能签收，则按 C′/B 登记而不做半吊子改名。
