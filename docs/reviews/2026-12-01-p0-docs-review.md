# ct-lang P0 文档评审报告（主线入门与迁移）

| 项 | 值 |
| --- | --- |
| 基线 | `5009c593` + 工作区文档版本（评审时 `tutorial.md` 有未提交改动，其余 5 份为 HEAD 版本） |
| 日期 | 2026-12-01 |
| 席位 | REV（文档评审；只读，未改代码） |
| 对象 | `guide-for-c-programmers.md`、`memory-guide.md`、`idioms.md`、`bindings-and-patterns.md`、`patterns.md`（P0 主线入门与迁移）；`tutorial.md` 已单独评审并另有报告 |
| 方法 | 每份文档一个独立评审单元静态走查 + REV 复核；从工作区源码构建编译器实跑片段；`test/docs/check-docs.py` 全量校验 |
| 环境 | macOS 27.2 / arm64；Apple clang 21.0.0；`ct v1.2.0` |
| 结论 | **5 份均不建议按现状合并**：P1 × 18、P2 × 16、P3 × 13；`check-docs` 全绿，问题集中在内容准确性 |
| 产物 | 本报告；构建与运行产物在 `/tmp/ctp0/`（未入库） |

> 本报告只记录评审结论与复现证据，不包含代码或文档修改；评审期间未执行 `git add` / `commit`。

## 1. 范围与方法

### 1.1 范围

- `docs/guide-for-c-programmers.md`（577 行）：C 程序员心智模型、String/Str、ADT、性能、迁移边界、互操作。
- `docs/memory-guide.md`（615 行）：所有权、引用计数、Drop、defer/errdefer、字段/全局/容器、C 边界。
- `docs/idioms.md`（163 行）：惯用法。
- `docs/bindings-and-patterns.md`（859 行）：C 绑定与跨边界模式。
- `docs/patterns.md`（205 行）：设计模式。
- `docs/tutorial.md` 另行评审，不重复计入本报告统计。

### 1.2 方法

- 每个评审单元通读全文，列出可验证断言，再对照 `language-spec.md`、`tutorial.md`、`README.md`、`lib/core/` 与编译器源码逐条核验。
- 从工作区源码构建：`cc -std=c99 -O1 -I bootstrap/ct-ast bootstrap/ct-ast/*.c -o /tmp/ctp0/<doc>/bin/ct`；运行设 `CT_CORE_DIR=<repo>/lib/core`；片段复制到 `/tmp` 后构建，避免仓库内生成 `.ctbuild`。
- `python3 test/docs/check-docs.py` 校验链接、锚点、DOC-88（spec 行锚）、DOC-94（`Ct` 命名）。
- 级别：**P1** 事实错误 / 坏示例 / 坏链接；**P2** 不一致或误导；**P3** 措辞与表述。

## 2. 总体结论

1. **不是零散笔误，而是系统性过时口径**：同一组错误在 3–4 份文档中重复出现，逐份改会漏，应先统一口径。
2. **最高风险是 ADT payload 所有权与 `print` 格式串**：多处写法会直接教读者写出悬垂、双释放或 `%n` 内存写。
3. **bindings-and-patterns 的可执行性问题最多**：9 处 Ct 片段在 strict 边界下含 `#include`，另有 4 处示例本身跑不通。
4. 文档格式与门禁健康：链接、锚点、DOC-88/DOC-94 均通过；问题全部在内容层。

## 3. 跨文档系统性问题（优先横扫）

| # | 系统性问题 | 涉及文档 | 正确口径（已核实） |
| --- | --- | --- | --- |
| S1 | ADT owning payload 被写成“无 Drop glue / move 语义 / 构造不 retain” | `idioms.md` §2、`guide-for-c-programmers.md` §4、（`memory-guide.md` 部分段落） | spec §4.73：构造 / 拷贝 / 按值实参 / 绑定均 retain，作用域出口自动 release；裸 `Str` payload 声明即硬错 |
| S2 | `print` / `println` 被推荐为通用输出，未注明“只接常量格式串” | `idioms.md` §1、`patterns.md` §8、`memory-guide.md` §1、`guide-for-c-programmers.md` §3/§7 | spec §4.78：receiver 即 C 格式串，`%n` 可写内存；不可信文本用 `write()` / `puts()` |
| S3 | 示例在 strict C 边界下写 `#include`，且部分 Ct 片段误标为 `c` | `bindings-and-patterns.md` 多处、`memory-guide.md` §3/§11 | 编译器报 `a strict C boundary forbids '#include'`（`Parser.h.ct:2129`）；需 `.m.ct` / `.shim.h` 或显式 allow |
| S4 | “`own` 只认 `malloc` / `calloc`”已过时 | `memory-guide.md` §2/§9/§10、`bindings-and-patterns.md` §5 | 编译器已支持“返回 `struct X *` 的工厂调用”（`Memory.h.ct:158`） |
| S5 | 文档引用的诊断文案已过期 | `bindings-and-patterns.md` §2/§3/§6/§9 | 按当前编译器实际输出更新，不再引用旧 clang / Ct 文案 |

## 4. memory-guide.md（P1 × 3、P2 × 5、P3 × 2）

| ID | 级别 | 位置 | 结论 |
| --- | --- | --- | --- |
| M1 | P1 | [`L84`](../memory-guide.md#L84)、L105、L289、L321 | “`own` 只接受 `malloc` / `calloc`”与实现相反；工厂调用已合法，生成的 AutoDrop 正常 |
| M2 | P1 | [`L225`](../memory-guide.md#L225) | “传参存全局不会报警”已过时：编译器报 `E-MEM-001 ... declare the parameter 'borrow'`（`Mem2Writes.h.ct:355`） |
| M3 | P1 | L65、L515 | 示例含 `#include`，strict 下直接编译失败 |
| M4 | P2 | L55 | 栈上 `use Drop` 不会自动调用 `P_Drop_drop`；文档易读成自动回收 |
| M5 | P2 | L598-606 | `static` 容器无 `atexit` 析构，与“Drop 可清空”表述冲突 |
| M6 | P2 | L126-127 | `delete mk()` 把有副作用的实参求值 3 次 |
| M7 | P2 | L181/L352 vs L548/L579 | `borrow` 是“提案未落地”还是“已落地”，前后矛盾 |
| M8 | P2 | L9 | 推荐 `print` 未注明不可信文本限制 |
| M9 | P3 | L93 | 注释按字面是 use-after-free |
| M10 | P3 | L5、L84、L405 | 版本与章节引用错位（工厂例外实为 §7.6） |

## 5. idioms.md（P1 × 2、P2 × 2、P3 × 4）

| ID | 级别 | 位置 | 结论 |
| --- | --- | --- | --- |
| I1 | P1 | [`L49`](../idioms.md#L49) | “ADT payload 不生成 Drop glue、按 move 只释放一次”与 spec §4.73 及本文 §7 自相矛盾 |
| I2 | P1 | [`L38`](../idioms.md#L38) | 把 `print` / `println` 作为输出首选，未写安全约束；实测 `%d` 被求值 |
| I3 | P2 | L58、L153 | 仍把“ADT 负载”列为 `Str` 可编译位置，实际声明即硬错 |
| I4 | P2 | L160 | SH-110 已 `verified`，文档仍写“修复中，被拒” |
| I5 | P3 | L10 | §11（裸 ASCII）无 `print` 行 |
| I6 | P3 | L76 | owning 实参漏 `Str` |
| I7 | P3 | L88 | `_` 提示仅在 `--types` 下出现 |
| I8 | P3 | L149 | 附录写裸 `CT`，违反 DOC-94 |

## 6. bindings-and-patterns.md（P1 × 5、P2 × 7、P3 × 3）

| ID | 级别 | 位置 | 结论 |
| --- | --- | --- | --- |
| B1 | P1 | L16、L141-158 等 9 处 | Ct 片段在 strict 下含 `#include`（部分围栏误标 `c`），实测硬错 |
| B2 | P1 | [`L137`](../bindings-and-patterns.md#L137) | `logf -> fprintf(stderr, …)` 报“`stderr` 不是绑定参数”，§2 正例跑不通 |
| B3 | P1 | L251 | 裸调 `calc_run` 报“需限定命名空间”，应写 `lib::calc_run` |
| B4 | P1 | L401-441 | “`own` 只认 `malloc` / `calloc`”过时；工厂调用可编译，但文档未提示无 AutoDrop 时需手写释放 |
| B5 | P1 | L516-524 | 先 `store 1` 再以 `expected=0` 做 CAS，必然失败并 `return 1`，示例无输出 |
| B6 | P2 | L532 | `-std=c99` 与正文“c11”不符 |
| B7 | P2 | L75 | 引用的不可变字段错误文案已变 |
| B8 | P2 | L284 | `use after move` 在当前实现中是错误，文档置于“接收” |
| B9 | P2 | L266 | `must be initialized` 为 C 抛错前输出，示例无实际意义 |
| B10 | P2 | L470 | `Map` 0 键行为只对 `char*` 成立 |
| B11 | P2 | L786 | `traits.json` 被写成位于 `examples/09_shim_c`，实际在 `examples/46_shim_contract` |
| B12 | P3 | L15、L141、L173、L236 | 围栏标签混用，出现“标 `c` 实为 Ct” |
| B13 | P3 | L707 | 元素释放机制描述过窄 |
| B14 | P3 | L142 | 生成的 typedef 名带命名空间前缀 |

## 7. patterns.md（P1 × 2、P2 × 2、P3 × 4）

| ID | 级别 | 位置 | 结论 |
| --- | --- | --- | --- |
| F1 | P1 | [`L35`](../patterns.md#L35)、L58-73 | 接口值是 `(void*)&obj` 借用视图；Observer 把局部对象存入更长寿命容器，ASan 报 `stack-use-after-return`，`ct` 无诊断 |
| F2 | P1 | [`L205`](../patterns.md#L205) | 把 `println` 写成“字节语义”，与 spec §4.78 相反；实测 `"100% ok"` 输出乱码 |
| F3 | P2 | L30-42 | Factory Method fixture 需 C 边界 allow 才能编译，且带 2 条泄漏告警；文档称“零告警” |
| F4 | P2 | L29-30 | 探针只跑 `cc -Wall -Wextra`，不检查 `ct` 诊断，泄漏告警不失败 |
| F5 | P3 | L99-117 | §5 与 §6 所有权口径冲突 |
| F6 | P3 | L65 | Singleton 机制引用错 |
| F7 | P3 | L115 | `leaks` 权威链接错 |
| F8 | P3 | L174 | `match` 主语表述含混 |

## 8. guide-for-c-programmers.md（摘要，P1 × 6）

已单独交付完整评审。要点：§4 ADT 自相矛盾（裸 `Str` payload、构造 retain、Drop glue、“move 语义”）；§3 错称 `"x".to_string()` 非法、全局 `Str` 硬错；§7 漏 `print` / `%n` 与公开不安全构造器；`test/run.sh` 计数错。详见对应评审记录。

## 9. 处置优先级

1. **P0-1 系统口径**：S1–S5，同一段话在 3–4 份文档重复，先统一。
2. **P0-2 可执行性**：B1–B5（bindings 示例跑不通）、M1–M3（`own` / store / `#include` 事实错误）。
3. **P0-3 安全提示**：S2 与 F2、I2、M8、guide §7——`print` 只能是常量格式串；不可信文本改 `write()` / `puts()`。
4. **P0-4 其余 P2**：诊断文案批量更新；F1 需补运行时检查或明确“借用不得逃逸”。
5. 修完跑 `check-docs` + 各文档片段构建；本报告只读，未改任何文件。

## 10. 验证状态与限制

- **REV 直接复核**：S1/S2/S4/S5、M1/M2、B1 的关键事实，已对照 spec 与编译器源码（`Memory.h.ct:158`、`Mem2Writes.h.ct:355`、`Parser.h.ct:2129`）确认。
- **独立评审单元实测**：其余运行时结论（ASan、`ct build` / `ct compile` 行为、探针数量）来自各单元，未逐条重跑。
- 性能与设计取舍类断言无法实跑，按“无法验证”处理。
- 安全评审基线早于工作区：聚合字面量伪造句柄现已被拒，未计入遗漏项。
- 英文镜像与 `tutorial.md` 不在本报告范围。
