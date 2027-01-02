---
id: LANG-74
title: "methods/impl 语法分层：自有方法集与 trait 实现的关键字区隔"
status: open
area: lang
severity: P2
opened: 2026-12-22
confirmed-by: USER（2026-12-22 设计讨论亲裁）
---

# LANG-74 · `methods`/`impl` 语法分层

## 背景

`impl` 当前承载两种语义：固有方法集（`impl X { }`）与 trait 实现表（`impl T for X`）。
C 降层事实是：**vtable 只随 trait 实现存在**（每 trait 一张表），自有方法从来都是
具名 C 函数直调——但源码上两者共用一个关键字，读者无法预判「直调还是派发」，
语法在暗示一个不存在的对称性（USER 2026-12-22 指出）。

## 终裁形态（USER 亲裁，2026-12-22）

| 形态 | 语义 | C 降层 | 成本 |
| --- | --- | --- | --- |
| `struct Vec { ... }` | 纯数据，完全 C 风格 | 原样 struct | 0 |
| `methods Vec { ... }` | 自有方法集：成员方法（隐式 self，源码参数表不写）+ 静态方法 | 具名 C 函数直调（`ct_Vec_push(&v, 42)`） | 零抽象税 |
| `impl T for X { ... }` | 专职 trait 实现 | vtable + `__vptr` 派发 | 运行时多态的代价 |

**`impl` 从此只有一个含义：实现 trait。** 源码形态 = 生成物形态 = 成本模型。

## 唯一性与弃用（USER 补充裁定，2026-12-22）

1. **唯一性约束（硬错）**：
   - 一个 type **至多一个** `methods X { }` 块——重复声明编译错误；
   - 一个 (type, trait) 对 **至多一个** `impl T for X { }` 块——重复实现编译错误。
   （方法集与实现表都是「声明一次」的实体，不是可叠加的区域——重复 = 语义冲突，
   不做合并/覆盖。）
2. **`impl X { }` 自 1.x 引入 methods 起即为 deprecated**：编译器对固有 impl 形态发
   deprecation 警告（非静默别名），明确引导迁移 `methods X { }`（鼓励形态）；
   2.0 硬切删除。

## 解析规则（新增，验收项）

- **自有方法永远优先**：宿主 `use` 的 trait 方法与 methods 块自有方法同名时，
  直调自有方法；trait 方法被遮蔽给**可移除提示**（非错误）。归 SH-182 方法解析同族。

## 边界

- `methods` 仅服务 struct；`char *` 等 C 类型视角走 map trait（`map CharStr for char *`），
  两机制正交，本卡不触碰
- **C 生成物不变**：纯语法重定向，vtable 路径零改动，发射器改动集中在解析入口

## 迁移策略

1. **1.x 双形态兼容 + 弃用告警**：解析器同时接受 `impl X { }`（**deprecated 警告**）
   与 `methods X { }`（鼓励形态）；新代码一律 methods，存量代码随批迁移
2. **2.0 硬切**：删除 `impl X { }` 形态（与 LANG-67 `Box→Rc` 同班车，MAJOR）
3. **全库迁移**：selfhost 所有固有 impl → methods（机械重命名，量级与 LANG-73
   迁移相当）；spec §4.3 重写；golden/seed 重 pin；g1 census 口径不变

## 排期约束

**锁形（02-03）之前不动语法面**——fmt 锁形会被语法迁移冲掉。本卡 = 设计先行，
实施定窗 **02-12～02-14**（D-77 顺延，原 D-72 窗 02-09～02-11，Ct 版 `ct fmt` 插队
02-04～02-08）：解析器双形态（methods 鼓励形态 + `impl X { }` deprecation 警告）+
**全库 966 块固有 impl → methods 机械迁移同窗完成**（185 个 `impl T for X` trait 实现
永久保留，不迁移；**迁移重命名后跑 `ct fmt` 自归一化**——D-77 红利，Ct 版 formatter
已就位）。迁移不得拖至 2.0 前一波：deprecation 警告 × 966 处会打红 check-warnings
0 警告口径，必须实施与迁移同窗紧挨；红利 = fmt 最终复核锁形（03-19～03-30）直接锁
纯 methods 形态，golden 一次重 pin。

## 验收

- A1：解析器双形态通过（`impl X { }` 与 `methods X { }` 同义，golden 各 pin 一份）
- A2：methods 直调产物无 vtable 引用（`nm` 断言：无 `__vptr`/`_vtbl` 符号）
- A3：自有方法优先规则 + 遮蔽提示负例（红→绿）
- A4：seed 两轮逐字节
- A5：spec §4.3 重写（三形态分工表 + 隐式 self 口径 + 解析规则）
- A6：2.0 硬切随 2.0 收口验收（删 `impl X { }` 形态后全库编译绿）
- A7：唯一性负例——同 type 双 `methods` 块、同 (type, trait) 双 `impl` 块均硬错（红→绿）

## 关联

[LANG-67](lang-67-rc-naming-arc-weak.md)（2.0 班车）· [SH-225](../selfhost/sh225-string-conversion-symmetry.md)
（静态方法归宿，D-61 同方向终点）· [SH-182](../selfhost/sh182-method-resolution-limits.md)（解析同族）·
[LANG-73](lang-73-file-type-family.md)（`.type.ct` 文件家族——type + methods 同单元天然契合）

## 处置（DEV，2026-12-31）

实施提交 `feat(lang74)`（红提交 `test(ast): LANG-74 红`，`baseline: 0ece55ddf`）。

- **A1（双形态）**：`Parser.h.ct` 的 `parse_impl(is_pub, is_methods)` 同时承载 `impl`/`methods`；
  `methods X { … }` 与 `methods<T> Name<Args> { … }` 走既有 N_IMPL/固有方法发射路径；
  `impl X { … }` 仍接受并输出 deprecation 警告 `'impl X { … }' is deprecated; write 'methods X { … }'`
  （`--deny-deprecated` 沿用 LANG-63 机制）。`Stmt.h.ct` 关键字表加入 `methods`；`.m.ct` 白名单拒绝 methods。
  夹具 `test/ast/lang74_methods/prog.ct` 与 `test/ast/lang74_impl_compat/prog.ct` 各 pin 一份。
- **A2（无 vtable）**：`test/ast/lang74_methods.sh` 断言 `nm` 与生成 C 均无 `__vptr` / `_vtbl`。
- **A3（自有方法优先 + 遮蔽提示）**：`Expr.h.ct` 的 `pf_call_inherent` 选择自有方法时查宿主 `use` 的 trait
  方法，新增 W-TRAIT-003 非错误提示
  `method 'f' is declared by trait 'T' and shadowed by the own method; the own method is used`
  （复用 `record_amb_warn` 的记录通道、按消息判 kind 18，不新增 `Diag` 方法面）。
- **A4（seed）**：seed 重签；`check-seed` 两轮逐字节（见收口证）。
- **A5（spec）**：`docs/language-spec.md`（及 `.en.md`）§4.3 重写为三形态分工表 + 隐式 self 口径 + 解析规则
  （唯一性 / deprecated 别名 / 自有方法优先）；§3 总览、§4.60 同步；诊断码表登记 W-TRAIT-003。
- **A7（唯一性负例）**：相邻重复 `methods X` 块硬错 `duplicate methods block`；重复 `impl T for X` 硬错
  `duplicate impl of trait`；两者由 `test/ast/lang74_methods.sh` 红→绿覆盖。跨声明分段的存量
  `methods` 块（REF-3c 分节结构，如 Ns 伴随类型）保持可解析，同一 `(type, trait)` 重复实现仍全量拒绝。
  **（2027-01-01 [D-133](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-133.md) 修订：'跨声明分段保持可解析'条款作废——
  USER 裁定 methods 块 = 唯一定义处，任意位置同类型第二块硬错 + 全语料归一，实施归
  [LANG-80](lang-80-methods-unique-block.md)）**
- **全库迁移**：selfhost 966 + lib/test/examples 共 1094 块固有 `impl X {` → `methods X {`；
  `impl T for X` 与 `impl<T> … use Trait` 不迁移；仅注释/空行分隔的相邻同 type 非泛型分节块合并
  （泛型 pattern 块 `Map<char*,V>` / `Map<K,V>`、`Box<Box<T>>` / `Box<Box<Box<T>>>` 保留各自声明）。
  迁移脚本/红绿证见 `.temp/lang74/`；`ct fmt` 自归一化；seed 重签 129 `.c` + 131 `.h`（146603 行），
  `docs/history/p88_metrics.md` 同步 `emitter_after=1854` / `emitted_after=133220`。
- **A6**：2.0 硬切随 2.0 收口（保留卡片；本轮不实现）。

**红→绿证**：

- `baseline: 0ece55ddf`（red commit `test(ast): LANG-74 红`）
- red：`bash test/ast/lang74_methods.sh .temp/lang74/ct-ast-old` → `rc=1`，`2 passed, 5 failed`
- green：`bash test/ast/lang74_methods.sh .temp/lang74/ct-ast-final` → `rc=0`，`11 passed, 0 failed`

## CI 清账（CI-HEAD-FIX，2026-12-31）

队列行 `CI-HEAD-FIX`：清 `HEAD` 三平台真红（`LANG-74 methods` 迁移回归）。
CI 红证（`baseline: 40dca8469`，同代码 `94bf84394`；run `52886200430` 三平台 failure：
ubuntu-gcc / macos-clang / ubuntu-clang-smoke，日志 `.temp/cihead/fail-94bf-*.log`）：

- `FAIL  LANG-26 binding-site conversion: ...` / `FAIL  p86/errors: p86errors: 22 passed, 1 failed` /
  `FAIL  lang32/v: ...` / `FAIL  PH-81-S1 Box<T>/new: ...` / `FAIL  p209/emitboundary ...` /
  `FAIL  p209/emit_backptr ...` / `FAIL  PH-72-R2 subscript ...` / `FAIL  S1b-S1 TIR shadow ...` /
  `FAIL  p42/pub-syntax ...` / `FAIL  p33: impl_bound_dup ...` / `FAIL  SH-192 forward declaration trim ...`
  → `AST compiler (Phase 9.1–9.7 + 10.x–12.x + batches 13–39) (exit 1)`，`check-all: FAIL`。

**根因与修复**：

1. **IR 双缝 vptr 初始化不等价**（`S1b-S1 TIR shadow`）：`DG09-TOZERO` 把 `g_symbols_template`
   迁成 `Symbols::new()` 内 `symbols_template_session` 后，AST 发射器 `InitOps.emit_field_vptrs`
   只递归一层嵌套（`struct Registries` 无自有 vptr → `.registries.tmpl/inst/impl/adt` 四行漏发），
   而 LIR 侧 `lw_vptr_items` 递归到底。修 `emit/Init.type.ct`：`emit_field_vptrs` 保持
   `(si, started, raw, lvl)` 签名——顶层扫描初始器文本，递归层把父路径暂放 `raw`（仅 `lvl==0`
   扫描初始器），用 `source::ct_scratch_fmt("%s.%s", lvl == 0 ? "" : raw, name)` 在 run-scoped 池
   里拼路径并递归嵌套值字段，返回 `started`。不新增 `char *` 形参/字段（避免 `SH-227` charstr
   棘轮 50 上升）也不新增固定缓冲（避免 `SH-126 S11` dogfood `fixed_buf`/`array_field` 棘轮
   20/22 上升）。默认 LIR 路径输出不变；seed 因源码变更重签 129 `.c` + 131 `.h`（146603→146612 行）。
2. **p86 诊断清单重钉**（`p86/errors` 6 differ）：`impl_bound_dup` + `nested_pattern_{arr,depth,fnptr,ptr,wild}`
   的夹具源码随迁移 `impl`→`methods`，诊断列号 +3（如 `9:9`→`9:12`）；`test/probes/p86_error_diags.tsv`
   六行 sha 重钉（同一 exit=1）。`selfhost/check-ast.sh` 的 `p33_diag` 七处列号 pin 同步 +3（含 `impl_pattern_deep157`）。
3. **夹具仍用弃用 `impl X { }` 泄漏 deprecation 警告**：`lang26_conv.sh` / `lang32_v.sh` /
   `p42_pub.sh` / `p72_subscript.sh` 内嵌夹具的固有 `impl` → `methods`；`p81_box.sh` 的
   `lib/core/Box.h.ct` 形状断言 `^impl<T> Box<T>` → `^methods<T> Box<T>`；`p42_pub.sh`
   的 `pub impl` 负例改 `pub methods` 并同步诊断文案 `a pub methods block is not supported; mark methods pub individually`。
4. **p209 探针账**：`tools/emit_backptr_check.py` BINDINGS 9 个 `g_*` → `*_session`（19 宿主全
   function-local static）；`p209_emitboundary_instance.sh` 与全部 40 个 `p209_*_state.sh`
   的 live pin 54/15/54/54 → 1/5/1/1（`DG09-TOZERO` 后实测值）。
5. **SH-192 树规模 pin**：`cli/Fmt.type.ct` 并入使编译单元 128+130 → 129+131；`p192_fwddecl.sh`
   同步树计数与成对头文件计数（127→128）。
6. **度量重钉**：`docs/history/p88_metrics.md` `emitted_after` 133220→133229（seed 行
   146603→146612）。
7. **两条棘轮回归**：
   - dogfood（CI run `52922938060` 三平台 `SH-126 S11 dogfood metrics`：emit `fixed_buf`
     20→21 / `array_field` 22→23）：首版用 `char pfx[2048]` 会话字段触发；改 run-scoped 路径后
     `python3 tools/dogfood_metrics.py --check` → `OK`（16 domains）。
   - charstr（CI run `52949284528` ubuntu-gcc `13h) charstr ratchet`：`emit/Init.type.ct:
     char * 52 > pinned 50`）：二版新增 `const char *pfx` 形参（trait + impl 各 1 处）；改为
     复用既有 `raw` 参数承载递归路径（`lvl` 区分顶层/嵌套）后
     `python3 tools/gates/charstr_ratchet_check.py .` → `OK`（char *=6837，Init.type.ct 回到 50）。

**红证**（`.temp/cihead/`；`baseline: 40dca8469`，夹具/探针类红证在改夹具前用 baseline 源码构建的 `seed2-ct-ast` 采集）：

- `bash test/ast/p72_subscript.sh .temp/cihead/seed2-ct-ast` → `rc=1`：
  `FAIL p72/subscript: ok rejected / ...:3:1: warning: 'impl J { }' is deprecated; write 'methods J { }'`（`p72.log`）。
- `bash test/ast/p42_pub.sh .temp/cihead/seed2-ct-ast` → `rc=1`：
  `FAIL pub-syntax: ... pos.h.ct:4:1: warning: 'impl Counter { }' is deprecated ...`（`p42.log`）。
- `bash test/ast/p86_errors.sh .temp/cihead/seed2-ct-ast` → `rc=1`：
  `FAIL p86errors: checked 342 diagnostics, 6 differ ...`（`p86.log`）。
- `bash test/ast/lang26_conv.sh .temp/cihead/seed2-ct-ast` → `rc=1`：`switch: off also disabled ... 'impl Node { }' is deprecated`（`l26.log`）。
- `bash test/ast/lang32_v.sh .temp/cihead/seed2-ct-ast` → `rc=1`：`FAIL lang32v: ct check: exit 1`（`l32v.log`）。
- `sh test/ast/p81_box.sh .temp/cihead/seed2-ct-ast` → `rc=1`：`FAIL p81/box: lib/core/Box.h.ct Box<T> declaration`（`p81.log`）。
- 其余五项（TIR shadow / p209 / p192 / p33）红证见 CI 日志 `fail-94bf-ubuntu.log` 行 996–1023、
  1202–1216、2520–2535、2702。

**本地绿证**（`.temp/cihead/`，用 `seed2-ct-ast`）：

- `CT_LIR=0 ... build --emit-c ... -o .temp/cihead/ast2` → `rc=0`，与 `bootstrap/ct-ast`
  逐字节 `diff -r` = 0；`bash test/ir/run.sh .temp/cihead/seed2-ct-ast` → `rc=0`（复核人实跑）。
- `bash test/ast/p209_emitboundary_instance.sh .temp/cihead/seed2-ct-ast` → `rc=0`（`ebnd2.log`）；
  `bash test/ast/p209_emit_backptr.sh` → `rc=0`（`eb2.log`）。
- `bash test/ast/p192_fwddecl.sh .temp/cihead/seed2-ct-ast` → `rc=0`（`p192c.log`：129+131、128/128、4064/146612=2.77%）。
- `bash test/ast/p72_subscript.sh` / `p42_pub.sh` / `p86_errors.sh` / `lang26_conv.sh` /
  `lang32_v.sh` / `p81_box.sh` 逐项 `rc=0`；`bash selfhost/check-goldens-ast.sh` → 33/33（`goldens.log`）。
- `bash selfhost/check-seed.sh` → 两轮逐字节通过（`checkseed2.log`；重签后 `.temp/cihead2/checkseed.log` 同）。
- `bash selfhost/check-warnings.sh` → `777 ok, 0 failed`；`source_audit_gate` rc=0（H over baseline 0，W 3694）。
- 门禁：`g0/g1/g2/g4/g5/g6/g8/g9`、`fmt-lock`、`libc-ratchet`、`charstr-ratchet`、`trait-names`、
  `adt-signals`、`oo-gates`（4/4）全绿。

**边界**：不动版本号；不动默认 LIR 发射路径输出。

**CI 三平台绿 run 锚点**：run [`52965159267`](https://github.com/samxxu/ct-lang/actions/runs/52965159267)
（code commit `135da92fb`）：`ubuntu-gcc` success / `ubuntu-clang-smoke` success / `macos-clang` success。
队列 `CI-HEAD-FIX` 置 `done=1` 随本行所在 docs/queue 提交推送（dev-prompt 硬判据）。
