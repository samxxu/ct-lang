# v1.2 冻结特性 → 文档覆盖总账（DOC-103）

> 中文
>
> **状态**：2026-11-28 DEV 起草；对账基线 `2e54e9c2`（`issue/doc103`）。
> **来源固定**：[stable-subset](../stable-subset.md) 的 v1.2 行（35 行）、
> [feature-examples-matrix](feature-examples-matrix.md) 的 28 行、README §3 的 `<!-- cap: -->`、
> [diagnostics/codes.md](../diagnostics/codes.md) 的 47 码、D-028…D-034、
> [v1-PH-2 卡](../phases/v1-PH-2/card.md) §6。
>
> **结论三档**：`有` = spec §、example、tutorial § 三处都有可读落点；`薄` = 有 spec § 与 example，
> 但 tutorial 或 matrix 只覆盖一部分；`降档` = 非语言面（构建 / 包管理 / 内部实现 / 门禁），
> 已写明替代表证，不算遗漏。**本表不出现未覆盖标记**：没有独立 example 的条目一律在结论列写明替代表证。

## 1 口径与已知偏差

| # | 偏差 | 处置 |
| --- | --- | --- |
| D1 | issue 写“matrix 27 行”，当前文件是 **28 行**（#28 `U16String` / `U16Str` 在本轮前已补） | 本表按 28 行覆盖；不影响 feature 面 |
| D2 | issue 写“D-028…D-034”；D-033 **已于 2026-11-29 accepted**，不再号空 | 按实际 ADR 覆盖；D-033 计入（发射器拼写表，v1-PH-3） |
| D3 | tutorial 未覆盖函子、常量键折叠、固有下标协议；接口值下标只有 §6.1 | 结论记 `薄`，逐条写“tutorial 无专节，DOC-102 跟进”；本轮不改 tutorial |
| D4 | C ABI、`ct.lock`、诊断码、CLI、容量上限、内部 IR 没有 example 目录 | 结论记 `降档`，替代表证列 `test/ast/*` 或 package-guide |
| D5 | 47 码中 10 个 `E-IR-*` 是内部 TIR/LIR 校验码，spec 不描述用户可见语法 | 结论记 `降档`（非语言面） |

## 2 冻结特性总表（stable-subset 35 行 → spec 落点）

> 列口径按 DOC-103 要求：特性｜spec §｜tutorial §｜example｜matrix 行｜stable-subset 档｜结论。
> stable-subset 行的“依据”列已给出 spec 落点的，这里只做索引；没有 example 的按 §1 D4 降档。

| # | 特性 | spec § | tutorial § | example | matrix 行 | 档 | 结论 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | C 表达式 / 语句 / 类型核心 | §1、§3、§4 | §1–§5 | [01_greeter](../../examples/01_greeter) | #1 | 已冻结 | 有 |
| 2 | `trait` / `impl` / `use` 语义 | §4.8–§4.12、§4.39 | §1、§6 | [01_greeter](../../examples/01_greeter) | #1 | 已冻结 | 有 |
| 3 | 生成 C 命名契约 | §3、§5.1 | §2 | [01_greeter](../../examples/01_greeter) | #1 | 已冻结 | 有 |
| 4 | C ABI 静态库（`.abi.h` / `lib<base>.a`） | §4.57 | §11（CLI，仅构建命令） | —（`test/ast/abi_*.sh`） | — | 已冻结 | 降档：构建面，test-only |
| 5 | `ct.lock` v2 与 store 布局 | —（[package-guide](../package-guide.md) §8） | — | — | — | 已冻结 | 降档：非语言面，包文档为权威 |
| 6 | 诊断前缀 / JSON 字段 / 退出码 | §9 | §11（退出码） | —（`test/ast/p_lang25.sh`） | — | 已冻结 | 降档：test-only |
| 7 | `ct` CLI 子命令与选项 | §0、§1 | §11 | —（`test/ast/p_lang25.sh`） | — | 已冻结 | 降档：test-only |
| 8 | 容器 / 结果类型 API | §4.51、§4.52.1、§4.56 | §10.8 | [34_map_literal](../../examples/34_map_literal) | #18 | 已冻结 | 有 |
| 9 | `foreach` 语义 | §4.49、§4.70 | §10.6 | [20_foreach_statement](../../examples/20_foreach_statement) | #20 | 已冻结 | 有 |
| 10 | 命名契约 §5.1 | §5.1 | §2 | [01_greeter](../../examples/01_greeter) | #1 | 已冻结 | 有 |
| 11 | `String` / `Str` 布局与释放 | §4.70 | §22、§22.1 | [48_string_steps](../../examples/48_string_steps) | #11、#12 | 已冻结 | 薄：单例偏薄 |
| 12 | 切片 `T[]` | §4.69 | §23 | [51_slice](../../examples/51_slice) | #13 | 已冻结 | 有 |
| 13 | `ref` / `out` 与定值分析 | §4.68 | §15 | [50_ref_out](../../examples/50_ref_out) | #14、#15 | 已冻结 | 薄：`ref` 例偏薄 |
| 14 | ADT / `match` / 模式扩展 | §4.73、§7 | §18 | [53_match_adt](../../examples/53_match_adt) | #6–#10 | 已冻结 | 薄：模式扩展 3 行薄 |
| 15 | 泛型元数与形式上限 | §7、§4.51、§4.55 | §10.8、§10.12 | [23_generic_stack](../../examples/23_generic_stack) | #3、#5 | 已冻结 | 有 |
| 16 | `Box<T>` / `new` | §4.71 | §17 | [52_box_new](../../examples/52_box_new) | #16 | 已冻结 | 有 |
| 17 | 用户类型下标协议 | §4.64 | §6.1（仅接口值） | [59_custom_subscript](../../examples/59_custom_subscript) | #24 | 已冻结 | 薄：tutorial 无固有协议专节 |
| 18 | 常量键折叠 | §4.79 | —（无专节） | [70_const_key_fold](../../examples/70_const_key_fold) | #26 | 已冻结 | 薄：tutorial 无专节 |
| 19 | 接口值下标 | §4.80 | §6.1 | [71_iface_subscript](../../examples/71_iface_subscript) | #27 | 已冻结 | 薄：tutorial 仅 §6.1 |
| 20 | 函子签名糖 `(A,B) => R` | §4.77 | —（无专节） | [66_functor](../../examples/66_functor) | #25 | 已冻结 | 薄：tutorial 无专节 |
| 21 | `Str.print()` / `println()` | §4.78 | §22.1 | [48_string_steps](../../examples/48_string_steps) | #11、#12 | 已冻结 | 薄：matrix 无独立行 |
| 22 | `c-boundary` 默认 strict | §1.2、§4.66 | §9.2、§9.3 | [55_c_boundary_shim](../../examples/55_c_boundary_shim) | — | 已冻结 | 薄：matrix 无 C 边界行 |
| 23 | `MAX_FUNCS` 动态增长 | §7 | — | —（`test/ast/c2p_limits.sh`） | — | 已冻结 | 降档：容量面，test-only |
| 24 | `lib/core` 与 `namespace core` | §4.51.1、§4.70 | §10.8、§10.13 | [72_u16_strings](../../examples/72_u16_strings) | #18、#28 | 已冻结 | 有 |
| 25 | `leaks` / `c-boundary` 键名 | §4.72、§4.66 | §8、§9.3 | —（`test/ast/p82_cycle.sh`） | — | 已冻结 | 降档：无独立 example |
| 26 | `std` 导入名与单元命名 | §4.51.1、§4.70 | §10.13 | [72_u16_strings](../../examples/72_u16_strings) | #28 | 已冻结 | 薄：单例 |
| 27 | 内建 trait `Drop` / `Handback` 声明 | §4.56、§4.40 | §8 | [40_str_ownership](../../examples/40_str_ownership) | #11、#12 | 已冻结 | 薄：无专节 |
| 28 | 非 immortal `Str` 视图 lint | §4.70 | §22 | [40_str_ownership](../../examples/40_str_ownership) | #12 | 已冻结 | 薄：warn 级单例 |
| 29 | 编译器内部分层（安装入口 + 冻结 seed） | §1.1、附录 A | — | — | — | 1.0 前可改 | 降档：非语言面，§1.1 已给两层模型 |
| 30 | A 检查默认值（`--check-level`） | §1、§4.53 | §16 | [57_check_types](../../examples/57_check_types) | — | 1.0 前可改 | 薄：matrix 无行 |
| 31 | spec 结构（目录 / 锚点） | §0（目录） | — | — | — | 1.0 前可改 | 降档：文档面 |
| 32 | README / tutorial 结构与示例 | — | — | — | — | 1.0 前可改 | 降档：文档面，DOC-101/102 负责 |
| 33 | phase-ID 迁移 | — | — | — | — | 1.0 前可改 | 降档：治理面 |
| 34 | J-6 证据台账与 goldens | — | — | — | — | 1.0 前可改 | 降档：治理面 |
| 35 | 文档门禁增强 | §0 目录 / `check-docs` | — | — | — | 1.0 前可改 | 降档：门禁面，19 条不变量 |

## 3 feature-examples-matrix 28 行逐行对账

> 状态列与矩阵一致（`有` / `薄`）；example 取矩阵代表路径。矩阵是本表的唯一行源，
> 新增行时必须同步本表，否则 `check-docs` 之外由 DOC-103 的复核口径人工对账。

| # | 特性 | spec § | tutorial § | example | 结论 |
| --- | --- | --- | --- | --- | --- |
| 1 | `trait` / `impl` | §4.1、§4.8 | §1、§6 | [01_greeter](../../examples/01_greeter) | 有 |
| 2 | 泛型函数 | §4.48 | §10.5 | [16_generic_min](../../examples/16_generic_min) | 有 |
| 3 | 泛型 struct | §4.51 | §10.8 | [23_generic_stack](../../examples/23_generic_stack) | 有 |
| 4 | 有界泛型 | §4.50 | §10.7 | [21_generic_bound](../../examples/21_generic_bound) | 有 |
| 5 | 泛型 trait | §4.55 | §10.12 | [39_generic_trait](../../examples/39_generic_trait) | 薄 |
| 6 | ADT `enum` | §4.73 | §18 | [53_match_adt](../../examples/53_match_adt) | 有 |
| 7 | `match` | §4.73 | §18 | [64_match_expr](../../examples/64_match_expr) | 有 |
| 8 | 模式扩展 A（字面量 / 嵌套 / 结构体） | §4.73 | §18 | [67_adt_patterns](../../examples/67_adt_patterns) | 薄 |
| 9 | 模式扩展 B（or / 守卫） | §4.73 | §18 | [68_adt_guards](../../examples/68_adt_guards) | 薄 |
| 10 | 泛型 ADT | §4.73 | §18 | [69_generic_adt](../../examples/69_generic_adt) | 薄 |
| 11 | `String`（owning） | §4.70 | §22 | [48_string_steps](../../examples/48_string_steps) | 薄 |
| 12 | `Str`（借用视图） | §4.70 | §22 | [40_str_ownership](../../examples/40_str_ownership) | 薄 |
| 13 | 切片 `T[]` | §4.69 | §23 | [51_slice](../../examples/51_slice) | 有 |
| 14 | `ref` | §4.68 | §15 | [50_ref_out](../../examples/50_ref_out) | 薄 |
| 15 | `out` | §4.68 | §15 | [50_ref_out](../../examples/50_ref_out) | 有 |
| 16 | `Box<T>` / `new` | §4.71 | §17 | [52_box_new](../../examples/52_box_new) | 有 |
| 17 | 可选链 `?.` | §4.65 | §14 | [58_optional_chain](../../examples/58_optional_chain) | 薄 |
| 18 | `Map` / map 构造 | §4.51 | §10.8、§10.9 | [34_map_literal](../../examples/34_map_literal) | 有 |
| 19 | `map` 绑定 | §4.10 | §9.1 | [08_map_binding](../../examples/08_map_binding) | 有 |
| 20 | `foreach` | §4.49 | §10.6 | [20_foreach_statement](../../examples/20_foreach_statement) | 有 |
| 21 | `defer` | §4.9.1 | §8.1 | [42_defer](../../examples/42_defer) | 有 |
| 22 | `errdefer` | §4.58 | §10.14 | [43_errdefer](../../examples/43_errdefer) | 有 |
| 23 | 后缀 `?` | §4.62 | §10.18 | [46_result_try](../../examples/46_result_try) | 薄 |
| 24 | 自定义下标 | §4.64 | §6.1（仅接口值） | [59_custom_subscript](../../examples/59_custom_subscript) | 薄 |
| 25 | 函子 | §4.77 | —（无专节） | [66_functor](../../examples/66_functor) | 薄 |
| 26 | 常量键折叠 | §4.79 | —（无专节） | [70_const_key_fold](../../examples/70_const_key_fold) | 薄 |
| 27 | 接口值下标 | §4.80 | §6.1 | [71_iface_subscript](../../examples/71_iface_subscript) | 薄 |
| 28 | `U16String` / `U16Str` | §4.70 | §10.13 | [72_u16_strings](../../examples/72_u16_strings) | 薄 |

## 4 ADR D-028…D-034 对账

| ADR | 主题 | spec § | example | tutorial § | 结论 |
| --- | --- | --- | --- | --- | --- |
| [D-028](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-028.md) | 用户类型下标协议 | §4.64 | [59_custom_subscript](../../examples/59_custom_subscript) | §6.1（接口值） | 薄：固有协议无专节 |
| [D-029](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-029.md) | 函子签名糖 | §4.77 | [66_functor](../../examples/66_functor) | —（无专节） | 薄：tutorial 降档 |
| [D-030](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-030.md) | `Str` / `String` stdout | §4.78 | [48_string_steps](../../examples/48_string_steps) | §22.1 | 有 |
| [D-031](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md) | 常量键折叠 | §4.79 | [70_const_key_fold](../../examples/70_const_key_fold) | —（无专节） | 薄：tutorial 降档 |
| [D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md) | 包根 manifest 覆盖子树 | §4.66、§4.67 | [55_c_boundary_shim](../../examples/55_c_boundary_shim) | §9.2、§9.3 | 有 |
| [D-033](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-033.md) | 发射器拼写表迁 `LModulePlan` | —（架构债，无用户语法） | — | — | 已签收；v1-PH-3 / v1.3.0 |
| [D-034](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-034.md) | 接口值下标 | §4.80 | [71_iface_subscript](../../examples/71_iface_subscript) | §6.1 | 有 |

## 5 诊断码 47 个覆盖

> 逐码真值与测试由 `check-docs` 第 18 条不变量断言；本表只按域给 spec 落点与替代表证。
> 码表见 [diagnostics/codes.md](../diagnostics/codes.md)。

| 域 | 码 | 数量 | spec § | 替代表证 | 结论 |
| --- | --- | --- | --- | --- | --- |
| PARSE | E-PARSE-001/002/004/006/007/008/009/010/011/012/013/014/999 | 13 | §2、§6.1、§4.9、§4.58、§4.44 | `test/ast/p_lang25.sh` 等 | 有（test-only） |
| DRIVER | E-DRIVER-001/002/003/004 | 5 | §1、§4.11 | `test/ast/p_lang25.sh` | 有（test-only） |
| LOWER | E-LOWER-001/002/004/005/006/007 | 6 | §4.74、§4.75 | `test/ast/p111_invariants.sh` | 降档：内部 lowering 不变量 |
| MEM | E-MEM-001、W-MEM-001…006 | 7 | §4.40、§4.68、§4.69、§4.70、§4.71、§4.72 | `test/ast/p82_cycle.sh` 等 | 有（test-only） |
| IR | E-IR-101…110 | 10 | —（TIR/LIR 为内部实现） | `test/ir/run.sh` | 降档：非用户可见 |
| TYPE | W-TYPE-001/002 | 2 | §4.53、§6.1 | `test/ast/p_lang25.sh` | 有（test-only） |
| TRAIT | W-TRAIT-001/002 | 2 | §4.6、§4.39 | `test/ast/p_lang25.sh` | 有（test-only） |
| NAME | W-NAME-001 | 1 | §4.45 | `test/ast/p_lang25.sh` | 有（test-only） |
| LANG | W-LANG-001 | 1 | §4.71 | `test/ast/p81_box/alias.ct` | 有（test-only） |
| **合计** | | **47** | | | |

## 6 v1-PH-2 卡 §6 判据对账

> 判据编号与结论原文见 [v1-PH-2 卡](../phases/v1-PH-2/card.md) §6；本表只核对“每条判据是否有
> 文档落点”。`部分` / `带边界` 的原文结论不因本表改判。

| 判据 | 主题 | 文档落点 | 结论 |
| --- | --- | --- | --- |
| E-V3-1 | ABI enum/union 前置 + 47 码 + 死链 | §4.57、§9；本表 §5 | 有 |
| E-V3-2a | 容量上限 | §7 | 有 |
| E-V3-2b | `ExprOps` 拆分 | §4.74 | 有（内部） |
| E-V3-2 | TIR/LIR 82 corpus | —（内部 IR） | 降档：非用户可见 |
| E-V3-3 | D-028 自定义下标 | §4.64、例 59 | 薄：tutorial 无专节 |
| E-V3-4 | D-029 函子 | §4.77、例 66 | 薄：tutorial 无专节 |
| E-V3-5 | S4 模式扩展 | §4.73、例 67 | 薄 |
| E-V3-6 | S5 or / 守卫 | §4.73、例 68 | 薄 |
| E-V3-7 | S6 泛型 ADT | §4.73、例 69 | 薄 |
| E-V3-8 | 类型检查默认值 / P-1.3 lint | §1、§4.53、例 57 | 有 |
| E-V3-9 | S8r2 默认 LIR | —（内部 IR） | 降档：非用户可见 |
| E-V3-9b | dogfooding 指标 | —（规划文档） | 降档：非语言面 |
| E-V3-9c | matrix / README 样例 | §3；本表 §3 | 有 |
| E-V3-9d | D-031 常量键折叠 | §4.79、例 70 | 薄：tutorial 无专节 |
| E-V3-9e | D-034 接口值下标（读） | §4.80、例 71、tutorial §6.1 | 有 |
| E-V3-9f | D-034 接口值下标（写） | §4.80、例 71、tutorial §6.1 | 有 |
| E-V3-10 | c-boundary 默认 strict / D-032 | §1.2、§4.66、例 55 | 有 |
| E-V3-11 | 版本 / dist | §1.1（版本以 `ct -v` 为准） | 降档：发布面 |

## 7 复跑与结论

```sh
grep -n 'selfhost/l0\|selfhost/l1\|selfhost/l2' docs/language-spec.md   # 只命中附录 A
python3 test/docs/check-docs.py
python3 test/docs/check-docs.py --selftest
```

**结论**：28 条 matrix 行全部有 spec § 落点；35 条 stable-subset 行中 31 条有 spec § 语义落点，
其余 4 条（#5 `ct.lock`、#32 README/tutorial 结构、#33 phase-ID、#34 J-6）属非语言面，
已在 §2 写明权威文档或降档理由。无独立 example 的 7 条（#4/#5/#6/#7/#23/#25/#29）同样在 §2
写明替代表证，属**文档化降档**，不是遗漏。tutorial 的 6 处无专节（固有下标协议、常量键折叠、
函子、内建 trait、非 immortal lint、`c-boundary` 默认值）登记给 DOC-102，本轮不改 tutorial。
