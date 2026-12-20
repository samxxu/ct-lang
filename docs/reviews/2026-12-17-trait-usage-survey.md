# selfhost trait 使用普查（2026-12-17，planning 线分析）

> 动机：USER 观察"selfhost 里很多伪 trait——数量多但通常只有一个方法"。普查结果修正了
> 表述：伪 trait 的本质不是"单方法"，而是**单实现**。方法数均值 ~7.3（中等偏上）。

## 方法

对 `selfhost/ct-ast/**` 全量文本扫描：trait 声明（`trait X { ... }` 体按括号配平）、
trait impl 块（`impl T for S`）、固有 impl（`impl S`）。方法计数按 trait 体内以 `;`
结尾的签名列。已知噪声：`ParseImplDeclOps` 因花括号失衡误吞全文计 3348，剔除后另算。

## 结果

| 维度 | 数据 |
| --- | --- |
| trait 声明总数 | **175** |
| trait impl 块总数 | 182，跨 **181** 个 trait |
| **单实现 trait** | **174/175（99.4%）**——仅 `FieldRowOps`（symbols/Symbols.type.ct）有 2 个 impl，需复核第二实现是否解析噪声 |
| 方法数分布（剔除噪声，174 个） | 单方法 13、2～4 方法 42、5～8 方法 ~55、9+ 方法 ~58；**均值 ~7.3** |
| 命名模式 | 绝大多数为 `宿主名+域后缀 Ops`（ModuleOps/ModuleLoadOps/…ModuleCcOps 同域 10 个；emit 域 40+；Parse* 15+）——OO 化 S2~S6 把单体拆成域对象时的**接缝接口**模式 |

## 结论

1. **伪 trait 的本质 = 单实现接缝接口**：每个 trait 恰好一个实现者，是 OO 化改造把
   2 万行单体拆成域对象时留下的模块间解耦缝，不是多态抽象。语言层 trait 的多态能力
   （多 impl 分派）在 selfhost 里**几乎未使用**。
2. **对 LANG-73 迁移的直接后果（重大）**：D-36"单实现 trait 内联"规则命中
   **174/175 ≈ 全部**——几乎所有 trait 随宿主类型留在 `.type.ct`，**独立 `.trait.ct`
   文件预计 0～1 个**（仅 FieldRowOps 待复核）。128 个 `.h.ct` 的改名目标几乎全为
   `.type.ct`（基名=主类型）；"一文件一 trait / 命名锚定"规则为未来真多态 trait 而设，
   现状基本不触发。**迁移工作量因此下调：无 trait 拆分批量。**
3. **遗留架构问题（不阻塞迁移，属 ARCH 线后续裁决）**：单实现 trait 是否长期保留为
   语言层 trait，还是未来折叠为固有 impl（inherent impl）？折叠可减一层间接，但会
   失去接缝的显式契约表达。建议挂 ARCH backlog（随 SH-209 窗或 M3 后讨论），迁移
   与此解耦——先按现状内联迁移，折叠与否不影响文件家族语义。

## 口径备注

- 方法计数为文本级近似（非编译器 AST 口径）；段 0 loader 双认落地后可用
  `--emit-model` 做编译器级复核。
- 本普查可作为 12-26 普查扫描器的基线对照（文本口径 vs 编译器口径差异应 <2%）。

## 复扫修正（2026-12-17 二次稳健扫描）

初扫有花括号失衡噪声（`ParseImplDeclOps` 误计 3348）。稳健复扫（181 trait）修正：

- **单方法 trait：16 个**（全清单，全部单实现）：EntryGlueOps、ExprConvertArgOps、
  ExprAtomQualOps、ExprTemplateExpandOps、ExprStaticTypeFnptrOps、ExprTraitInst、
  ParseImplInstOps、ParseTopOps、ParseTopOwnOps、ct_PkgShaNsRecOps、ct_PkgStoreNsRecOps、
  StmtAssignBodyOps、FieldRowOps、BlockBuilderOps、ct_TypeInitRewriteOps、ct_UnitGraphNsRecOps
- **两方法 trait：18 个**（AmalgamWriterSingleOps、ModuleBuildOps、DeclEmitOps、EmitTryOps、
  EmitFuncOps、EmitterTryOps、EntrySurfaceOps、ShellHeaderWriteOps、ExprPostfixTailOps、
  ExprParseOps、ExprTypes、MapBuildOps、ParseFieldOps、ParseRecordDeclOps、ParseImplDeclOps、
  ParseDeclDropOps、StmtMatchExprOps 等）
- **薄 trait 合计（≤2 方法）：34 个**，全部单实现——D-37 折叠批的第一优先组
- **多实现 trait（真多态）：全仓仅 1 个**——`FieldRowOps`（StructDef + StructTmpl，
  同文件 Symbols.h.ct）。它是唯一的真特征抽象；按 D-37 命名原则去掉 Ops 后缀即为
  特征式命名（`FieldRow`），是唯一应保留/迁入 `.trait.ct` 的 trait（一文件一 trait、
  基名锚定规则的现成示范）
- 结论修正：独立 `.trait.ct` 文件预计 **1 个**（FieldRow）；其余 180 个 trait 全部
  具备折叠为固有 impl 的条件（D-37 SH-209 窗实施）
