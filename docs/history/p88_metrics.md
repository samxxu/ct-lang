# v0-PH-88 S88c 度量与 sharp edge：发射器按 kind 切片（v0.88.0）

> **S88c 交付物**。切片：`backend/emit/Emitter.h.ct` 的五个 kind 判别函数
> （`emit_node` / `emit_expr` / `emit_type_decl` / `emit_inline` / `emit_field`）。
> 控制组 = 基线 `47a8f786`（v0.87.0）；实验组 = 基线 + S88a 切片 + S88b fixpoint 参数化。
> 探针：`p88_emit`（切片清单 + 变异自测 + 66 语料逐字节）、`p88_fixpoint`（2/3 轮）、
> `p88_metrics`（本文数字复算）。原始输出见 [test/probes/p88_evidence.txt](../../test/probes/p88_evidence.txt)。

<!-- p88-metrics: emitter_before=8876 emitter_after=1844 total_slices=76 expr_slices=34
     node_slices=26 decl_slices=6 inline_slices=8 field_slices=2
     emitted_before=47736 emitted_after=139497 io_cap=4096
     (LANG-63 后复测：发射 C 190098 -> 190164（+66：deprecated 策略）；
      REV §10 修复 main/build-help 后 190164 -> 190192（+28）)
    (S1-01 后复测：发射 C 190192 -> 190241（+49：TModule 六个 const view +
     graph_has_cycle 的原型/定义）
    (S1-02 B1 后复测：发射 C 190241 -> 190127（-114：删 ct_TmodAdt facade 后，
     114 个发射单元各少一行 `struct tir_ct_TmodAdt;` 前置声明；9 个方法并入
     TModule、13 个调用点改 `m->`，方法定义行数不变）
    (S1-02 B2 后复测：发射 C 190127 -> 190009（-118：123 个发射单元的 .c
     各少一行 `struct tir_ct_TmodInsts;` 前置声明（-123），TModule.c 的 5 个
     方法各多一行隐式接收者 `struct tir_TModule *_self = self;`（+5）；
     5 个方法并入 TModule、9 个调用点改 `m->`，其余行数不变）
    (S1-02 B3 后复测：发射 C 190009 -> 189893（-116：123 个发射单元的 .c
     各少一行 `struct tir_ct_TmodStore;` 前置声明（-123），TModule.c 的 7 个
     方法各多一行隐式接收者 `struct tir_TModule *_self = self;`（+7）；
     7 个方法并入 TModule、18 个调用点改 `m->`，其余行数不变）
    (S1-02 B4 后复测：发射 C 189893 -> 189777（-116：123 个发射单元的 .c
     各少一行 `struct tir_ct_TmodBody;` 前置声明（-123），TModule.c 的 7 个
     方法各多一行隐式接收者 `struct tir_TModule *_self = self;`（+7）；
     7 个方法并入 TModule、85 个调用点改 `m->`，其余行数不变）
    (S1-02 B5 后复测：发射 C 189777 -> 189659（-118：123 个发射单元的 .c
     各少一行 `struct tir_ct_TmodTypes;` 前置声明（-123），TModule.c 的 5 个
     实例方法各多一行隐式接收者 `struct tir_TModule *_self = self;`（+5），
     4 个纯静态方法是 static 函数、不产生接收者行；9 个方法并入 TModule、
     138 个调用点改 `m->x(...)` 或 `TModule::x(...)`，其余行数不变）
    (S1-02 B6 后复测：发射 C 189659 -> 189501（-158：122 个非 TModule
     单元的 .c 各少一行 `struct tir_ct_TmodLinks;` 前置声明（-122），
     TModule.c 1768 -> 1733（-35）：它自己也少一行前置声明，10 条 facade
     方法前置声明与六个 record accessor 的定义随 facade 消失，
     tmod_mark / graph_view_node / graph_view_edge / tmod_report 四个实例
     方法各多一行隐式接收者 `struct tir_TModule *_self = self;`，graph 两个
     方法改走 `self->graph`、去掉中转局部 `struct TGraph *g`；Verifier.c
     817 -> 816（-1：`graph_view` 是 const，环查询改走
     `TModule::graph_has_cycle`，不再经本地 `struct TGraph *g`）；其余单元
     只有符号重命名，行数不变）
     (S1-03 后复测：发射 C 189501 -> 189939（+438：TModule 的 45 个写行为
     方法——41 个 setter、`tmod_struct_set_ownership` 与 4 个计数器——的
     原型/定义，以及 141 个写穿调用点改为 `m->method(...)` 后的展开；
     6 个 const view、方法总数 48 -> 93 与 76 切片不变，seed 两轮逐字节
     不变）
     (TEST-35 后复测：发射 C 190050 -> 190098（+48：`OwnershipPlanner` 的
      `sb_expr_scalar_leaf` / `sb_expr_scalar_value` 判定标量复合实参，
      不再误清 owning 局部的 AutoDrop 行；`test/cases/38_error_try` 的
      `ok` 多一行 release；切片清单仍为 76，seed 两轮逐字节不变)
     (SH-176 后复测：发射 C 189934 -> 190050（+116：`Pkg` 的 lock-root 扫描
      对每个 `dir`/`git` 行校验树摘要，`PkgLock` 的 verify 按 build 的 `-I`
      路径分派（`dir` 行哈希实际本地树），`PkgInstall` 的 build 提示在锁含
      `dir` 行时带 `--allow-dev-override`；切片清单仍为 76，seed 两轮逐字节
      不变）
     (SH-169 后复测：发射 C 189927 -> 189934（+7：`Driver::run` 在
      `compile_unit` 后新增 `rc < 0` 分支，报告已记录的诊断后返回 1，
      不再带 `prog == -1` 进入 emit；切片清单仍为 76，seed 两轮逐字节不变）
     (SH-158 后复测：发射 C 189536 -> 189927（+391：`ParseSupport` 的
      指令规范化/宏体 allow-list/`#ct-raw` 关键字读取与 `Parser` 的
      prologue 检查、单元末尾的未声明调用/裸原型检查；候选调用表用
      interned 指针按需增长，不新增固定数组或 `snprintf`；宏体再拒绝
      调用式 `name(` 与非大写裸标识符（`sizeof` 等常量运算符除外）；
      切片清单仍为 76，seed 两轮逐字节不变）
     (SH-175 后复测：发射 C 189184 -> 189536（+352：树摘要 v2 长度前缀、
      `sha_paths_check`、`ct migrate` 的 legacy 分支与 v1 摘要兼容路径；
      十进制长度用内联循环、内容用逐字节读取，避免新增 C-style 计数；
      切片清单仍为 76，seed 两轮逐字节不变）
     (SH-164 后复测：发射 C 189098 -> 189184（+86：`source/Sh.h.ct` 新增
      `c_string` 文件名转义与 `comment_string` 注释转义（六个 `#line`、生成
      `_Static_assert` 与两处注释路径），`build/Module.h.ct` 的 `base_name`
      拒绝不能进入 `#include` 的基名；切片清单仍为 76，seed 两轮逐字节不变）
     (SH-168 后复测：发射 C 189090 -> 189098（+8：`Parser.parse_pat_arg`
      新增 `pat_arg_room` 长度守卫的定义/原型/调用形状）；切片清单仍为 76，
      seed 两轮逐字节不变）
     (SH-153 后复测：发射 C 189066 -> 189090（+24：`String` 存活计数改用
      `atomic` 后，只有真正 lower 原子内建的单元带 helper 块（多单元形态由
      单元级标记决定，不再给每个 unit 加块）；编译器侧的 unit 级标记、
      single 裁剪与 C99 兼容扫描使自身发射净 +24 行；切片清单仍为 76，
      seed 两轮逐字节不变）
     (SH-156 后复测：发射 C 188771 -> 189066（+295：普通局部 use-Drop 宿主的
      登记/出口 Drop、`?` 错误边物化与 LIR 值局部回落；切片清单仍为 76，
      seed 两轮逐字节不变）
     (v1-PH-7 S1–S3 后复测：发射 C 166704 -> 166913（+209：LANG-61 的
      指针型接收者判定 `hoist_chain_pointer_receiver` / `hoist_order_unstable` /
      `cond_receiver_check`、左到右副作用屏障与 LIR 条件回落；切片清单仍为
      76，seed 两轮逐字节不变）
     （REF-3c O7.6 后复测：发射 C 177718 -> 179110（+1392：Symbols /
      diag / source 的静态 namespace 与伴生方法）
     （REF-3c O7.8–O7.11 后复测：发射 C 183294 -> 188771（+5477：32 个 unit 的静态 namespace/方法声明）；O7.7 时为 179110 -> 183294（+4184：27 个 grammar
      unit 的静态 namespace 声明/原型、单例 accessor 与 seed 重排；切片清单
      仍为 76，seed 两轮逐字节不变）
     (REF-3c O7.3 后复测：发射 C 171415 -> 173121（+1706：LIR 降级单元的
      方法化 / companion 方法名与 `LowerSession` 的 trait vtable；切片清单仍为
      76，seed 两轮逐字节不变）
     (REF-3c O7.4 后复测：发射 C 173121 -> 174902（+1781：TModule/LModule 的
      companion/静态方法名与内联的模板参数行、TGraph/Verifier 的方法面；
      切片清单仍为 76，seed 两轮逐字节不变）
     (REF-3c O7.6 后复测：发射 C 177718 -> 179110（+1392：source/diag/
      symbols 的 15 个静态宿主与 Symbols 的 9 条方法、6 条 ct_SymRows
      方法；9 处 accessor-result 链落局部绑定以满足 CT_LIR=0 的 AST
      自举；Emitter.h.ct 仍 1838；切片清单仍为 76，seed 两轮逐字节不变）
     (REF-3c O7.5 后复测：发射 C 174902 -> 177718（+2816：LirPrint 的
      `LirPrinter` + 五个 trait 子对象、Emitter/EntryWriter/EmitBoundary
      的 8 个伴生宿主与 6 个小单元的静态 namespace；Emitter.h.ct 1741 ->
      1838（+97：三个 companion 的声明与 impl 块前置）；切片清单仍为 76，
      seed 两轮逐字节不变）
     (THREAD-1 T3 后复测：发射 C 166616 -> 166704（+88：默认 LIR 打印的
      cast-postfix 基座括号 helper、EmitWriters 的同形回退 helper 与
      Parser 的形参 `own` 检查；切片清单仍为 76，seed 两轮不变）
     (v1-PH-6 S1–S3 后复测：发射 C 165981 -> 166616（+635：import 两条
      路径探测与大小写防护、`AliasRow` 的 target/kind 两列与静态 trait
      别名调用、type-class 局部声明与宿主推断；切片清单仍为 76，
      seed 两轮逐字节不变）
     (REF-3b T3/T4 对象化后复测：发射 C 165584 -> 165981（+397：ParseSupport/
      Expr/Emitter/Parser/Symbols 的自由实例改为方法后，方法原型带
      `struct <T> *` 接收者、调用点经对象；Emitter.h.ct 1737 -> 1741
      （+4：`emit_sync_alloc` 收进固有 impl 的包装行）；切片清单仍为 76)
     (REF-3b T2 对象化后复测：发射 C 165405 -> 165584（+179：MapBuild/
      Driver/Lexer/Stmt/Module/Memory 的自由实例改为方法后，方法原型带
      `struct <T> *` 接收者、调用点经对象；切片清单仍为 76)
     (REF-3b T1 对象化后复测：发射 C 165273 -> 165405（+132：TokenStream 的
      52 个 `ts_*` 自由函数改为实例方法，方法体改走 `self->`、原型带
      `struct TokenStream *`；Arena `grow_nodes` 与 Diag 的同类搬运合计；
      切片清单仍为 76，seed 两轮不变)
     (v1-PH-5 S4a 删点形态后复测：发射 C 165206 -> 165273（+67：三条固定
      迁移文案、`expr_dot_call_ahead` 前瞻与 `static_call_ahead` 的
      `.name(` 返回值；S4b seed 再生与 S5b 版本 banner 不改行数）；
      切片清单仍为 76，seed 两轮不变)
     (v1-PH-5 S1a/S1b 后复测：发射 C 165065 -> 165206（+144：静态调用
      `pp_static_call` 构造器、form 6 / 3 段宿分流、非 pub struct 的
      pub 方法原型与指针规则）；切片清单仍为 76，seed 两轮不变)
     (SH-151 修复后复测：发射 C 164978 -> 165065（+87：Result / Box 静态
      泛型工厂的入口 retain / 出口 release 与 owning 实参临时；四类载荷
      leaks 0，95 用户语料、33 goldens、seed 两轮不变，切片清单仍为 76）
     (v1.4.1 JSON P-4 Ct 侧修复（SH-143 / SH-144 / SH-145 / SH-147）后复测：
      发射 C 164818 -> 164978（+160：ADT 字段级联、指针/字段覆写 sold、
      接收者临时与 malloc 指针局部登记）；95 用户语料逐字节、33 goldens、
      seed 两轮不变，切片清单仍为 76)
     (W6 fn cap `emit_impls` 532→193 + `emit_impls_trait_rows` 207 /
      `emit_impls_inherent_rows` 149 后复测：发射 C 138517 -> 138542
      （+25：两个 static 阶段头/尾）；79 用户语料逐字节、25 goldens 与
      自举/seed 两轮不变，切片清单仍为 76)
     (R6-revdep-2 `grammar -> semantics` 归零后复测：unit path 改成
      `ps_path()` 纯数据；37 个 `ps_mem_*` / `ps_tc_*` / `ps_ct_*` 入口包装 +
      `semantics/ParseEntry.h.ct` 的适配函数与 5 张 entry 表使发射 C
      141150 -> 142826（+1676 行）；grammar 的 31 条反向 import 归零，
      79 用户语料、25 goldens、自举与 seed 两轮不变，切片清单仍为 76)
     (W6 R6-cycle TIR/LIR checkpoint 拆分后复测：`Verifier.h.ct` 1004 -> 299 行，
      LIR 段移入 `backend/lir/LirExpect.type.ct`（780 行）；发射 C
      138542 -> 138894（+352：新单元头/尾与跨单元入口）；79 用户语料、
      25 goldens、自举两轮与 seed 两轮不变，切片清单仍为 76)
     (R6-DOD `->sup->` 入口化后复测：51 个方法 + 7 个字段访问改走
      `ps_*` 入口（2,261 行 → 0），新增约 62 个 distinct callee，
      `CallSite` 的 distinct-call 容量 2048 -> 4096（容量，无诊断变化）；
      编译器自身发射 C 138205 -> 138517（+312：62 个 entry 定义 + 调用行）
     (D-054 W11 Symbols session 迁移后复测：74 个角色入口撤掉、9 个
      session facade + AliasExport/MethodSigOps/FieldRowOps 的 vtable 字段
      与零模板进入生成 C，编译器自身发射 C 151440 -> 151961（+521 行）；
      25 goldens、seed 两轮、p88 切片清单（76）不变)
     (R6-2 `Module` 50→12 方法后复测：38 个阶段/查询方法移出 facade 成为
      顶层函数（9 个 `pub` 窄入口给 Driver），vtable/thunk 消失使编译器
      自身发射 C 138277 -> 138205（-72）；79 用户语料逐字节、25 goldens、
      自举两轮与 seed 两轮不变，切片清单仍为 76)
     (R6-2 `load_unit` 448→171 + 4 个 `mod_lu_*` 阶段、`br_options`
      367→122 + 3 个 `br_opt_*` 阶段后复测：编译器自身发射 C
      138210 -> 138277（+67）；79 用户语料逐字节、25 goldens、自举两轮
      与 seed 两轮不变，切片清单仍为 76)
     (R6-1/R6-4a 后复测：`Command`/子命令与 return-place 共享决策表使
      发射 C 137934 -> 138210（+276）；用户语料、25 goldens、自举两轮与
      seed 两轮不变，切片清单仍为 76)
     (R6-fn W6 终端函数 ≤250 第一批后复测：`pp_qual`/`pp_call`/
      `template_expand`/`parse_foreach`/`top_decl`/`tb_stmt`/
      `lw_stmt_decl`/`parse_decl_node`/`parse_match`/`parse_match_expr`/
      `tc_maybe_box` 拆出 helper，发射 C 138948 -> 139191（+243：helper
      定义与调用行）；79 用户语料、25 goldens、自举两轮与 seed 两轮不变，
      切片清单仍为 76；`p88helpers` 的三处 NodeKind 穷举 match 随
      `tc_maybe_box` 拆到 `tc_mb_*`，inventory 仍为 3)

     (R6-fn W6f 剩余 9 个函数拆分后复测：`parse_enum_def`/`parse_impl`/
      `parse_func`/`parse_type`/`parse_trait`/`parse_impl_inst`/`MapBuild.parse`/
      `parse_expr_stmt_node`/`pat_parse_atom` 拆出 free helper，发射 C
      139191 -> 139482（+291：helper 定义与调用行）；79 用户语料、25 goldens、
      自举两轮与 seed 两轮不变，切片清单仍为 76)

     (R6-types 8 个类型拆分后复测：Expr/Stmt/Parser/ParseSupport 的 host
      字段收进 ct_* 记录，16 个方法/入口改 free；发射 C 139482 -> 140744
      （+1262：新记录字段路径与 free 入口定义/调用行）；79 用户语料、
      25 goldens、自举两轮与 seed 两轮不变，切片清单仍为 76)

     (R6-revdep 把 trait-slot / overload 拼写从 grammar 下沉到
      semantics/TraitSlot.type.ct 后复测：lir/tir 不再 import grammar，
      发射 C 140744 -> 141173（+429：新单元定义/调用行）；79 用户语料、
      25 goldens、自举两轮与 seed 两轮不变，切片清单仍为 76)

     (R6-revdep W7 删除 24 条 grammar -> semantics import 并把 5 个单元的
      type_key_text 改走 symbols::type_key_text_low 后复测：发射 C
      141173 -> 141150（-23：23 个单元头各少一行 include）；79 用户语料、
      25 goldens、自举两轮与 seed 两轮不变，切片清单仍为 76)

     (R4-3 `Diag` 会话化后复测：`DiagStore` trait/隐式接收者退场，10 个
      相等入口改为 `struct Diag *` 会话参数，发射 C 134055 -> 134004
      （-51，去掉 vtable/转发）；用户语料、25 goldens、自举两轮与 seed
      两轮不变，切片清单仍为 76)
     (R4-1 `Symbols` 拆分后复测：60 字段拆成 `Scope` + 9 个 ≤15 字段的
      表记录，`struct Symbols` 不透明（9 字段），跨单元改走 9 个
      `sym_*_of` 入口与 9 个 `sym_alias_*` 入口；发射 C 133016 -> 134055
      （+1039），用户语料、25 goldens、自举两轮与 seed 两轮不变，切片
      清单仍为 76)
     (LANG-50 导出头按值泛型实例诊断后复测：EmitShell 的按值布局检查 +
      为保留字段行/列改走 fail_emit，发射 C 118778 -> 118917（+139）；
      用户语料、25 goldens、自举两轮与 seed 两轮不变，切片清单仍为 76)
     (SH-126 B3 CcCommand shim 源补漏后复测：`--emit-c` 建议行恢复
      `<base>.shim.c`（与 batch 39 契约一致），发射 C 110276 -> 110274；
      用户语料 1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B4 parse_primary 拆分后复测：发射 C 110615 -> 110711（+96），
      用户语料 1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B4 parse_primary S10（6 处 snprintf -> ct_internf）后复测：
      发射 C 110711 -> 110699（-12），用户语料、goldens、自举两轮不变)
     (REF-1 W3 R3-2 Parser 拆分后复测：Parser 字段/方法 host 与八个
      >400 函数拆分让发射 C 131193 -> 131632（+439）；用户语料、25
      goldens、自举两轮与 seed 两轮不变，切片清单仍为 76)
     (SH-126 B3 CcCommand 段②后复测：默认链接行与 `--emit-c` 建议行共用
      `cc_compose()`，删除第二份内联拼写（-71 行编译器自身 C）；用户语料
      1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 Symbols 类型组窄入口后复测：19 个 `sym_type_*` 入口
      原型/转发定义 +76 行编译器自身 C；用户语料 1,254 文件逐字节、
      25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 Symbols 类型组 S10 后复测：五个 ensure_*_capacity 收成
      `sym_rows_ensure` 行块增长器，发射 C 110350 -> 110276（-74：五份
      增长/清零/上限代码变一处）；用户语料 1,254 文件、25 goldens、
      自举两轮不变，切片清单仍为 76)
     (SH-126 B3 Symbols 函数组两段后复测：11 个 `sym_fn_*` 入口 +76 行，
      参数行查找收成 `sym_fn_param_row` -38 行；合计 110276 -> 110314
      （+38）；用户语料 1,254 文件、25 goldens、自举两轮不变)
     (SH-126 B3 Symbols scope 组段①后复测：30 个 `sym_scope_*` 入口
      原型/转发定义 +120 行编译器自身 C；用户语料 1,254 文件逐字节、
      25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 Symbols scope 组段②后复测：六处变量行查找收成
      `sym_scope_var_row`，helper 与六处消长净 0（发射 C 仍 110434）；
      用户语料 1,254 文件、25 goldens、自举两轮不变)
     (SH-126 B3 Symbols adt 组段①后复测：27 个 `sym_adt_*` 入口
      原型/转发定义 +108 行编译器自身 C（110434 -> 110542）；用户语料
      1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 Symbols adt 组段②后复测：三份接收者归一收成
      `sym_adt_recv_key`，发射 C 110542 -> 110521（-21）；用户语料
      1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 Symbols 收尾后复测：`SymbolOps` 降为单元内 trait，
      vtable 发射形态随之改变，发射 C 110521 -> 110615（+94）；用户语料
      1,254 文件逐字节、25 goldens、自举两轮不变)
     (SH-126 B3 CcCommand 段①后复测：`--emit-c` 建议行改由 CcCommand
      的 `cc_compose()` 组装（+494 行编译期自身 C，新增单元与值对象）；
      用户语料 1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 BuiltinLayer S10 后复测：文件名表 + 槽位/Box 判定进
      `BuiltinLayer`，发射 C 109827 -> 109853（仅编译器自身）；用户语料
      1,254 文件、25 goldens、自举两轮不变，切片清单仍为 76)
     (SH-126 B3 BuiltinLayer 后复测：Module 的两行层槽位/`nbuiltin` 收进
      `BuiltinLayer` 单元（+316 行编译期自身 C）；用户语料 1,254 文件逐字节、
      25 goldens、自举两轮均不变，切片清单仍为 76，本次不改 kind 分支)
     (DOC-117 后复测：退役码 `E-LOWER-002` 的源码映射删除，发射 C 105210 -> 105207 行；
      切片清单仍为 76，判别式仍各读 1 次)
     (SEC-08 / SEC-22 后复测：Parser.h.ct 的尾指针与限定名拒绝增行，发射 C
      104705 -> 105345 行；切片清单仍为 76，判别式仍各读 1 次)
     (LANG-45 S1b 后复测：扁平位置局部聚合改走结构化字段写入（Stmt.h.ct /
      EmitExpr.h.ct / ParseSupport.h.ct 增行），发射 C 104372 -> 104705 行；
      切片清单仍为 76，判别式仍各读 1 次，本次不改 kind 分支)
     (LANG-36 F2 后复测：整结构 return（含 block-scope static）/ 赋值表达式 /
      成员 / 解引用目标的守卫落在 EmitExpr.h.ct 与 Lower.h.ct，发射 C
      101705 -> 101870 行，切片清单仍为 76)
     (v1-PH-2 S8 收尾 D-013 真 lowering 后复测：owning 句柄局部/形参/结果、
      rebind、struct raw init 字段 retain、跳转清理与 match 守卫/or-pattern 进
      LIR；`Emitter.h.ct` 仍 1623，发射 C 92473 -> 93703 行（仅 .c）)
     (v1-PH-2 S8 尾外壳 LModule 契约后复测：`emit_program` / `write_unit_header_body`
      的 PP / 类型 / 全局 / 断言 / 函数遍历改读 `LModulePlan` 的 shell 行；
      `Emitter.h.ct` 1545 -> 1623，发射 C 91853 -> 92473 行。)
     (v1-PH-2 S8 外壳收尾后复测：include / 原型 / 实例闭包 / ADT-Box 胶水改读
      shell 行并删除宿主与外壳的 AST/符号表兜底；`Emitter.h.ct` 1623 -> 1590，
      `EmitShell.h.ct` 1726 -> 1557，Module.h.ct 3575 -> 4099，发射 C
      93703 -> 94195 行（新源码行数增长，用户语料不变）。)
     (v1-PH-2 S8 最终收尾：map / model JSON 与剩余九处写者的选择迁入
      `LModulePlan` 行；Emitter.h.ct 仍 1590，Module.h.ct 4099 -> 4675，
      LModule.h.ct 1163 -> 1274，发射 C 94195 -> 94941 行（仅编译器自身源码
      增长；82 语料、403 个 test/ast 夹具与自举 C 树逐字节不变）。)
     (SH-117 后复测：out/ref owning 赋值点补 release 旧值（sb_assign）并把 ref/out
      形参登记进类型表（sb_push_params），Emitter.h.ct 9814 -> 9830；P-3.5 的
      `String`/`Str` → `char *` 检查与 `ref` 显式 release 硬错在 Expr.h.ct，
      发射 C 52218 -> 52282)
     (SH-118 后复测：`chk_brace_init` 跳过 `{ 0 }` 聚合零填充与 String/Str 字段的
      字符串字面量，发射 C 52282 -> 52304)
     (v1-PH-0 S0.5 后复测：五个判别函数的 if 链改为 84 臂的穷尽 match，76 个
      `em_*` 切片各占一臂；`expr_ctype` / `maybe_box` / `chk_type` 同步改为
      NodeKind match。动作等价由 66 语料逐字节、345 诊断逐字、2 轮自举不动点复核)
     (S1a-0 C2n-3 后复测：Emitter/Init/Emit* 的持久文本改 pool 文本、生成成员
      路径/初始化项/诊断改 run-scoped builder，Emitter.h.ct 10218 行；发射 C
      66858 行（仅 .c）。切片清单仍为 76，判别式仍各读 1 次，本次不改 kind 分支)
     (LANG-43/44 同批复测：Option/Result 值载荷与局部 Vec/Map/Box 句柄的
      作用域出口释放落在 EmitExpr.h.ct / EmitShell.h.ct / Stmt.h.ct /
      Lower.h.ct；Emitter.h.ct 仍 1611，发射 C 102779 -> 103453 行
      （仅编译器自身源码增长，用户语料与 25 个 golden 不变）)
     (S1a-0 C2o 后复测：Lexer/Parser/Symbols 的 token/导入/限定名/导出表按需；
      Emitter.h.ct 不变（10218），发射 C 67123 行（仅 .c），切片清单仍为 76)
     (S1a-0 C2p-3 后复测：类型拼写/实例名按需；Emitter.h.ct 10218 -> 10214，
      发射 C 67123 -> 67577 行（仅 .c），切片清单仍为 76)
     (S1a-0 C2p-4 后复测：持久类型行改指针行（`MethodSig.ptype` /
      `Closure.ptype`/`pname` / ADT 字段、变体与标签名 / `map binding` 两侧 /
      `Symbols.ret_type` / 类型别名展开），发射器 `map binding` 的 pair 直接读
      pool 文本；Emitter.h.ct 10214 -> 10215，发射 C 67577 -> 67620 行
      （仅 .c），切片清单仍为 76)
     (S1a-0 C2p-5 后复测：`expr_type`/`expr_ctype` 的 38 处调用改 pool 文本入口、
      `sb_expr_type`/`emit_gsub_type` 新增 pool 形式、`write_abi_header` 的 fwd
      改指针行；`Emitter.h.ct` 10215 -> 10315，发射 C 67620 -> 68188 行
      （仅 .c），切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-6 后复测：`MapBuild.parse` 的 host 拼写、`Emitter.gtarg`/`gtparam`
      与 `emit_gsub_type` 的三个 scratch 行、match 结果临时量类型、`foreach`
      item 绑定、`_Atomic`/`_Alignas` 说明符改 pool 文本；`Emitter.h.ct`
      10315 -> 10318，发射 C 68188 -> 68338 行（仅 .c），切片清单仍为 76，
      判别式仍各读 1 次)
     (S1a-0 C2p-7 后复测：`parse_postfix` 的成员名、`parse_impl` 的方法名、
      `parse_enum_def` 的成员名、label/goto 名改 pool 文本，match 绑定名改
      指针行，`rewrite_init_names` 的标识符按整段 intern；`Emitter.h.ct`
      不变（10318），发射 C 68338 -> 68353 行（仅 .c），切片清单仍为 76，
      判别式仍各读 1 次)
     (S1a-0 C2p-8 后复测：发射器的 base/lifetime/vptr 读者行、Box/ADT 生命周期
      文本、impl/inst 名字、map recipe 参数类型与后缀、Run-scoped 初始化名、
      `Result` 操作数/列、Drop 字段类型改 pool 文本或精确块；`Emitter.h.ct`
      10318 -> 10321，发射 C 68353 -> 68377 行（仅 .c），切片清单仍为 76，
      判别式仍各读 1 次)
     (S1a-0 C2p-9 后复测：`ExprBinding`/`MapBuild`/`StmtLoop`/`StmtRangeText`/
      `StmtRangeScan`/`ExprCallCheck`/`ExprTypeText` 的 recipe、类型比较键与
      诊断改 pool 文本或 `ct_scratch_fmt`，`MapBind.params` 改指针行；
      `Emitter.h.ct` 不变（10321），发射 C 68377 -> 68571 行（仅 .c），
      切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-10 后复测：`static_ctype` 家族（`static_ctype_text` /
      `ctype_expand_text` / `fnptr_ret_text` / `peel_ptr_text` / `result_*_text` /
      `inst_subst_type_text`）与 Expr 调用点、ExprOptional / ExprPure / ExprTry /
      ExprSubscript 改 pool 文本；`Emitter.h.ct` 不变（10321），发射 C
      68571 -> 68633 行（仅 .c），切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-10 第二批复测：`chk_type_text` 家族（`chk_type` /
      `chk_assignable` / `chk_brace_init` / `chk_callptr_args` / `chk_mcall_args` /
      `closure_match` / `lit_coerce`）与 ExprClosure / ExprAdtCtor /
      ExprInstantiate / ExprTraitInst / ExprSubscript 改 pool 文本；
      `Emitter.h.ct` 不变（10321），发射 C 68633 -> 68726 行（仅 .c），
      切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-10 第三批复测：Stmt 的语句层文本（切片视图的 `{ptr,len}`
      复合字面量、Map 重复键解码与诊断、`_Alignas` 捕获、限定类型前瞻、
      yield/return/赋值/初始化器的类型行）与 StmtMatch / ParseSupport /
      StmtControl 改 pool 文本或 run-scoped 块；`Emitter.h.ct` 不变（10321），
      发射 C 68726 -> 68768 行（仅 .c），切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-10 第四批复测：Expr 的表达式层文本（`$` 目标名、`_Generic`
      选择、绑定转换的返回/接收者、静态 trait/struct 调用的实例与方法名、
      原子内建的类型、C 边界 handle 诊断）改 pool 文本 / `ct_scratch_fmt`；
      `inst_method_ret_text` 落在 TypeCheck；`Emitter.h.ct` 不变（10321），
      发射 C 68768 -> 68868 行（仅 .c），切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-10 第五批复测：Parser 的解析器文本（`borrow` 的 struct 名、
      `_Alignas` 捕获、泛型边界、成员/结构体/enum/ADT/trait 的注册诊断、
      `impl` 实例与 trait 实例名、drop 字段诊断）改 pool 文本 /
      `ct_scratch_fmt` / run-scoped 块；`Emitter.h.ct` 不变（10321），
      发射 C 68868 -> 68903 行（仅 .c），切片清单仍为 76，判别式仍各读 1 次)
     (S1a-0 C2p-11 后复测：TypeCheck/Module/ModuleBoundary/Memory/Symbols/
      SymbolsTypeText/Pkg 的剩余 160 字节文本行改 pool 文本、裁剪视图或
      run-scoped 行；Emitter.h.ct 不变（10321），发射 C 68903 -> 68745 行
      （仅 .c，删除三个无调用方的 buffer 形式后净减），切片清单仍为 76，
      判别式仍各读 1 次)
     (LANG-26 后复测：`out` 写回转换与 `CT_BINDING_CONVERSION` 开关落在
      Expr.h.ct / Emitter.h.ct / Arena.h.ct；Emitter.h.ct 10343 -> 10415，
      发射 C 54413 -> 54712，切片清单不变)
     (LANG-29 S4/B5 后复测：表达式 `match` 的 statement-expression 发射与
      sb_assign 的 match 结果临时量类型回落落在 Emitter.h.ct；切片清单仍为 76，
      判别式仍各读 1 次)
     (LANG-29 S4/B4 后复测：`map binding` 的 aux 12 展开、pair 键归一与
      --emit-map 的 registry 跳过落在 Emitter.h.ct；切片清单仍为 76)
     (S1a-0 C1 后复测：map 表与 `MapBind` 参数并行表改堆块、`--emit-map` /
      `map_visible` 全表扫描改持槽位、`emit_recipe` 的 16 项暂存改按绑定分配，
      落在 Emitter.h.ct；Emitter.h.ct 10929 -> 10953，发射 C 59247 -> 59373，
      切片清单仍为 76。同批的 `MAX_PKG_DEPS` 只改 Pkg/Driver，Emitter.h.ct
      不变，发射 C 59373 -> 59667。S1a-0 C3 的 ADT 计数动态化改
      Symbols/Stmt/Parser，Emitter.h.ct 仍不变，发射 C 59667 -> 59805)
     (S1a-0 C2 后复测：raw 块收到 TEXT_LIMIT、缓存键 / 初始化文本 / pkg 锁文本
      改按需堆块，落在 Parser/Cache/Module/TypeCheck/Stmt/Pkg；Emitter.h.ct
      仍不变，发射 C 60111 -> 60462，切片清单仍为 76)
     (S1a-0 C2e 后复测：Pkg 的 17 处 MAX_PKG_CMD 命令/路径缓冲改为 owned 按需
      文本，只改 Pkg.h.ct；Emitter.h.ct 仍不变，发射 C 60462 -> 60851，切片清单
      仍为 76)
     (S1a-0 C2f/C2g 后复测：cc 命令行与 cflags/ldflags 累加器按需增长，落在
      Module/Driver/ModuleBoundary/main；Emitter.h.ct 仍不变，发射 C 60851 ->
      61005，切片清单仍为 76)
     (S1a-0 C2h 后复测：Pkg 的行读取改 `pkg_text_fgets`、index `seen` 改指针行、
      诊断消息改 `pkg_text_setf`，落在 Pkg.h.ct / main.ct；Emitter.h.ct 仍不变，
      发射 C 61005 -> 61169，切片清单仍为 76)
     (S1a-0 C2i 后复测：包目录/树扫描路径改 `pkg_pathf` 精确分配、`sha_collect` /
      `sha_sort` 改指针行、`copy_tree` / `split_spec` / `IndexRow.dir` 按需，只改
      Pkg.h.ct；Emitter.h.ct 仍不变，发射 C 61169 -> 61335，切片清单仍为 76)
     (S1a-0 C2j 后复测：manifest 的 dep 行改 `struct DepList`（每行一条精确字符串，
      递归安全），`remember_dep` 的重复行比较按 spec 全长；只改 Pkg.h.ct，
      Emitter.h.ct 仍不变，发射 C 61335 -> 61409，切片清单仍为 76)
     (S1a-0 C2l 后复测：`MAX_PATH` 退场的诊断/缓存切片。`Diag.file` 改记录
      持有的精确自有路径（`diag_reset` 释放），`Cache.paths` 的目录/键文件
      改自有块，Sh 增 `ct_text_fmt`/`ct_text_dup` 与 run-scoped scratch 池。
      Emitter.h.ct 不变（10965），发射 C 61465 -> 61718，切片清单仍为 76)
     (S1a-0 C2m 后复测：Unit.path/shim_*、Module 的 outdir/map_path/
      model_path 与导入解析、Driver 的默认输出/`-I` 根、Emitter 的
      `.c`/`.h`/header guard、ModuleBoundary 的 root/candidate 全部改
      `char *` 或 run-scoped scratch 块；Emitter.h.ct 10965 -> 10966，
      发射 C 61718 -> 61636，切片清单仍为 76)
     (S1a-0 C2k 后复测：`MAX_PKG_PATH` 退场，store / 锁行 / 索引 / 锁根路径
      改精确自有字符串，落在 Pkg.h.ct 与 Driver.h.ct；Emitter.h.ct 仍不变，
      发射 C 61409 -> 61465，切片清单仍为 76)
     (v1-PH-2 S1a-1 A3 后复测：`ExprOptional` 五个 optional 方法整段搬入
      `frontend/parse/ExprOptional.h.ct`，Emitter.h.ct 不变（10966），发射 C
      61812 -> 61989，切片清单仍为 76)
     (v1-PH-2 S1a-1 A4 后复测：`ExprTraitInst.parse_trait_inst_type` 搬入
      `frontend/parse/ExprTraitInst.h.ct`，Emitter.h.ct 不变（10966），发射 C
      61989 -> 62167，切片清单仍为 76)
     (v1-PH-2 S1a-1 前置后复测：`Symbols` 的 import 别名行由定长
      `char[24][160]` 改按需堆块（`ensure_alias_capacity`，24 倍增到
      `MAX_IMPORT_ALIASES_MAX`），只改 Symbols.h.ct；Emitter.h.ct 不变
      （10966），发射 C 62167 -> 62205，切片清单仍为 76)
     (v1-PH-2 S1a-1 A5 后复测：`ExprRecvMut.recv_mut_check` 搬入
      `frontend/parse/ExprRecvMut.h.ct`，Emitter.h.ct 不变（10966），发射 C
      62205 -> 62384，切片清单仍为 76)
     (v1-PH-2 S1a-1 A6 后复测：`ExprTry` 三个 `?` 方法搬入
      `frontend/parse/ExprTry.h.ct`，Emitter.h.ct 不变（10966），发射 C
      62384 -> 62564，切片清单仍为 76)
     (v1-PH-2 S1a-1 A1 后复测：`ExprTypes` 七个检查方法与
      `chk_type_static` / `closure_match` / `str_handle_value` 三个 helper 搬入
      `frontend/parse/ExprTypes.h.ct`，Emitter.h.ct 不变（10966），发射 C
      62564 -> 62745，切片清单仍为 76)
     (v1-PH-2 S1a-1 A7 后复测：`ExprBinding.binding_convert` 与 9 个
      `bind_conv_*` helper 闭包搬入 `frontend/parse/ExprBinding.h.ct`，
      Emitter.h.ct 不变（10966），发射 C 62745 -> 62927，切片清单仍为 76；Phase A 完成)
     (v1-PH-2 S1a-1 B1 后复测：`ExprOps` 的 6 个调用检查方法拆成
      `ExprCallCheck` trait，方法体搬入 `frontend/parse/ExprCallCheck.h.ct`，
      Emitter.h.ct 不变（10966），发射 C 62927 -> 63114，切片清单仍为 76)
     (v1-PH-2 S1a-1 B2 后复测：`ExprOps` 的 11 个闭包方法拆成
      `ExprClosure` trait，方法体与 6 个 closure helper 搬入
      `frontend/parse/ExprClosure.h.ct`，Emitter.h.ct 不变（10966），发射 C
      63114 -> 63302，切片清单仍为 76)
     (v1-PH-2 S1a-1 B3 后复测：`ExprOps` 的 10 个实例化方法拆成
      `ExprInstantiate` trait，方法体与 `expr_generic_param` 搬入
      `frontend/parse/ExprInstantiate.h.ct`，Emitter.h.ct 不变（10966），发射 C
      63302 -> 63491，切片清单仍为 76)
     (v1-PH-2 S1a-1 B4 后复测：`ExprOps` 的 4 个类型解析方法拆成
      `ExprTypeParse` trait，方法体、`type_only_qualifiers` 与
      `g_expr_inst_override` 搬入 `frontend/parse/ExprTypeParse.h.ct`，
      Emitter.h.ct 不变（10966），发射 C 63491 -> 63681，切片清单仍为 76)
     (v1-PH-2 S1a-1 B5 后复测：`ExprOps` 的 16 个静态类型方法拆成
      `ExprStaticType` trait，方法体与 14 个 ctype/token helper 搬入
      `frontend/parse/ExprStaticType.h.ct`，Emitter.h.ct 不变（10966），发射 C
      63681 -> 63872，切片清单仍为 76；Phase B 完成)
     (v1-PH-2 S1a-1 C1 后复测：`StmtOps` 的 4 个 match 方法拆成
      `StmtMatch` trait，方法体与 `match_expr_type_key` 搬入
      `frontend/parse/StmtMatch.h.ct`，Emitter.h.ct 不变（10966），发射 C
      63872 -> 64050，切片清单仍为 76)
     (v1-PH-2 S1a-1 C2 后复测：`StmtOps` 的 6 个循环方法拆成
      `StmtLoop` trait，方法体与 5 个 helper 搬入
      `frontend/parse/StmtLoop.h.ct`，Emitter.h.ct 不变（10966），发射 C
      64050 -> 64229，切片清单仍为 76)
     (v1-PH-2 S1a-1 C3 后复测：`StmtOps` 的 7 个 switch/label 方法拆成
      `StmtSwitch` trait，方法体与 3 个 helper 搬入
      `frontend/parse/StmtSwitch.h.ct`，Emitter.h.ct 不变（10966），发射 C
      64229 -> 64409，切片清单仍为 76)
     (v1-PH-2 S1a-1 C4 后复测：`StmtOps` 的 5 个控制流方法拆成
      `StmtControl` trait，方法体搬入 `frontend/parse/StmtControl.h.ct`，
      Emitter.h.ct 不变（10966），发射 C 64409 -> 64590，切片清单仍为 76)
     (v1-PH-2 S1a-1 C5 后复测：`StmtOps` 的 7 个未初始化跟踪方法拆成
      `StmtUninit` trait，方法体搬入 `frontend/parse/StmtUninit.h.ct`，
      Emitter.h.ct 不变（10966），发射 C 64590 -> 64772，切片清单仍为 76；
      Phase C 完成，StmtOps 只留 8 个文法方法)
     (v1-PH-2 S1a-1 D2 后复测：`EmitOps` 的 4 个 invariant 方法拆成
      `EmitInvariant` trait，方法体搬入 `backend/emit/EmitInvariant.type.ct`；
      Emitter.h.ct 10966 -> 10717，发射 C 64772 -> 64987，切片清单仍为 76)
     (v1-PH-2 S1a-1 D1 后复测：`EmitOps` 的 5 个 hoist 方法拆成
      `EmitHoist` trait，方法体与 2 个 helper 搬入
      `backend/emit/EmitHoist.h.ct`；Emitter.h.ct 10717 -> 10430，发射 C
      64987 -> 65203，切片清单仍为 76)
     (v1-PH-2 S1a-1 D3 后复测：`EmitOps` 的 4 个初始化器方法拆成
      `EmitInit` trait，方法体与 `sb_rewrite_init` 搬入
      `backend/emit/EmitInit.h.ct`；Emitter.h.ct 10430 -> 10153，发射 C
      65203 -> 65420，切片清单仍为 76；D1–D3 完成)
     (v1-PH-2 S1a-0 C2n-0 后复测：新增 `runtime/text/Intern.h.ct`
      （字符串驻留池，`TypeAlias.name`/`.target` 改 `const char *`），
      Emitter.h.ct 不变（10153），发射 C 65420 -> 65713（+202 新单元 +
      91 既有 .c：每文件新增一行前向声明，Symbols.c 的 8 处 ct_intern
      赋值与 13 行旧 snprintf 删除），切片清单仍为 76)
     (v1-PH-2 S1a-0 C2n-1 后复测：Symbols/Module/MapTable/Unit 的持久文本
      字段改 `const char *` + `ct_intern`/`ct_intern_join`，写点带显式 OOM
      分支；Emitter.h.ct 10153 -> 10154，发射 C 65713 -> 66061（Symbols/
      Parser/MapBuild 的写点行数与检查分支），切片清单仍为 76)
     (S1a-0 C4 后复测：`Limits.h.ct` 归并为 `CAP_LIMIT` / `TEXT_LIMIT` / `NODE_LIMIT`，
      删除 40 个 `*_MAX` 镜像宏并各留一个 `CAP_LIMIT`；`Emitter.h.ct` 10321 -> 10317，
      发射 C 68745 -> 68663 行（仅 .c；差值是每单元少掉的 `#define ..._MAX` 行），
      切片清单仍为 76，判别式仍各读 1 次)
     (S1b-S1 后复测：新增 `backend/tir/TModule` / `TBuilder` 与
      `backend/verify/Verifier` 三个单元（TIR typed shadow，只读 AST、默认
      不参与发射），Emitter.h.ct 不变，发射 C 68663 -> 73692（+5029：三个
      新单元的 .c/.h + 每个既有单元头部的三行前向声明），切片清单仍为 76)
     (S1b-S2 后复测：新增 `backend/lir/LModule` / `Lower` 两个单元与 CP2
      校验（`Emitter.h.ct` 10317 -> 10323，只增加了 metadata defer 副本的
      跳过与 node_mentions 剔除），发射 C 73692 -> 77933（+4241：两个新单元
      的 .c/.h + 每个既有单元头部的两行前向声明；LIR 默认关闭，用户语料
      生成物逐字节不变），切片清单仍为 76)
     (v1-PH-2 S8b D4 后复测：`backend/mem/Memory.h.ct` 的
      `expr_mentions` / `expr_returns` / `leak_assign` 左值分类改读
      `Arena.NodeKind` 的 `match`（节点池仍保留 int tag）；Emitter.h.ct 不变
      （1590），发射 C 94941 -> 94951 行（+10：match 临时量与真 lowering 的
      语句形状；用户语料生成物逐字节不变），切片清单仍为 76)
     (v1-PH-2 S8b D2 后复测：`Symbols` 的三组并行数组改行块
      （`TypeRow` / `AliasRow` / `BareTypeRow`），8 处 realloc 并为 3 处；
      新增三个行类型进头文件。Emitter.h.ct 不变（1590），发射 C
      94951 -> 95127 行（+176：行类型定义与列名展开；用户语料生成物逐字节
      不变），切片清单仍为 76)
     (v1-PH-2 S8b D3 后复测：`Emitter` 的 allocator 名从 64 字节行改
      驻留文本（`--alloc` 的逗号切分用 `ct_intern_len`，默认值是字面量），
      去掉 4 个 `snprintf` 与 memcpy；Emitter.h.ct 不变（1590），
      发射 C 95127 -> 95143 行（+16：结构体字段由数组变指针、切分逻辑；
      用户语料生成物逐字节不变），切片清单仍为 76)
     (v1-PH-2 S8b D3b 后复测：`StmtMatch` 的 match 成员路径行改
      `ct_scratch_fmt` 运行期文本，去掉 5 组 malloc + snprintf + free 与
      一处 512 字节 `rbase` 拷贝；Emitter.h.ct 不变（1590），发射 C
      95143 -> 95100 行（-43：手写缓冲样板消失；用户语料生成物逐字节
      不变），切片清单仍为 76)
     (v1-PH-2 S8b D3c 后复测：`EmitExpr` / `EmitDecl` 的生成标识符
      （`__ct_new%d` / `__ct_q%d` / `__ct_mres%d` / `__arg%d` / `struct %s`）
      与整数输出改 `ct_scratch_fmt` / `ct_internf`，去掉 5 个定长行；
      Emitter.h.ct 不变（1590），发射 C 95100 -> 95096 行（-4；用户语料
      生成物逐字节不变），切片清单仍为 76)
     (S8B-REM-1 R5 后复测：`Symbols.funcs` 与 `Fn` 的参数三条并行行
      （`ptype`/`pdim`/`pann`）改 `Vec` 行块——函数表是 `Vec<struct Fn>`
      藏在不进头文件的 `FnTable` 指针后，每个函数参数是 `Vec<struct FnParam>`
      藏在 `FnParamSet` 指针后，行搬移只搬句柄；Symbols 的 `funcs` 与参数表
      realloc 4 处归零。发射 C 95088 -> 95994 行（+906：两个 `Vec` 实例与
      行访问器；用户语料生成物逐字节不变），切片清单仍为 76)
     (S8B-REM-1 R6 后复测：`Symbols.vars` 与 `scope` 作用域栈改 `Vec` 行块——
      变量表是 `Vec<struct Var>` 藏在 `VarTable` 指针后，作用域栈是 `Vec<int>`
      藏在 `ScopeStack` 指针后；`varcap`/`scopecap` 两个容量字段消失，逐单元
      复位只把 `nvar`/`nscope` 归零，复用行不重分配，读写全部走 `var_at` /
      `scope_at`。Symbols 的 `vars`/`scope` realloc 2 处归零。发射 C
      95994 -> 96750 行（+756：两个 `Vec` 实例与行访问器；用户语料生成物逐字节
      不变），切片清单仍为 76)
     (S8B-REM-1 R7 后复测：`Symbols.structs` 与 `StructDef`/`StructTmpl` 的
      `fields` 改 `Vec` 行块——声明半与实例半共用 `Vec<struct StructDef>`，
      藏在 `StructTable` 指针后并按插入序排列（`nstruct_inst` 仍数实例半），
      每行字段是 `Vec<struct Field>` 藏在 `FieldSet` 指针后，行搬移只搬句柄；
      该表 realloc 3 处归零，`calloc` +3（三个 backing 记录）。发射 C
      96750 -> 97535 行（+785：三个 `Vec` 实例、行访问器与 `StructDef` /
      `StructTmpl` 的 `field_at`；用户语料生成物逐字节不变），切片清单仍为 76)
     (D-032 / Q-2 后复测：`c_boundary_for` / `leaks_for` 共用包根解析
      `pkgroot_for`——从单元目录向上到所属根找最近 `ct.pkg`，新增
      `selfhost/ct-ast/ct.pkg` 与 `lib/core/ct.pkg` 两处内部层 manifest；
      Module.h.ct 4676 -> 4853，发射 C 97535 -> 97707 行（+172：解析 helper 与
      `find_builtin` 的根记录；用户语料生成物逐字节不变），切片清单仍为 76)
     (S8B-REM-1 R8 后复测：D4 把 9 条 ≥3 臂同主语 `else if (…kind == …)` 链改
      `match`（Diag 2 / ExprTypeParse 2 / Stmt 2 / EmitExpr 2 / Expr 1），
      节点池 `kind` 仍为 int，match 主语先绑局部；Lower / Verifier / EmitHeader
      的 3 条链因模式文法不收宏常量而登记不改。发射 C 97860 -> 97845 行
      （cat 口径 -15；按文件计 .c 97869 -> 97845 = -24：Diag 两条 13 臂链
      -43、EmitExpr -6、ExprTypeParse -8，Stmt +19 / Expr +14 为 match
      临时量与臂块；其余单元只是 `__ct_matchN` 编号位移。用户语料生成物
      逐字节不变），切片清单仍为 76)
     (SH-124 后复测：cast 目标分类新增 Expr.h.ct +227 / EmitExpr.h.ct +43
      行，Parser 的 #include 记录改一行；发射 C 99149 -> 99417 行（+268，
      仅编译器自身源码增长；82 语料、p85 pin、25 goldens 逐字节不变），
      切片清单仍为 76，判别式仍各读 1 次)
     (SH-125 F2 后复测：内置层判定由 `lib/core/...` 路径拼写改为
      `find_builtin` 解析出的 provenance（`Memory.in_builtin_layer` +
      `in_layer_file`，Box 走 `builtin_tmpl_hi`），Memory/Parser/Stmt/Expr/
      Module/Driver 各增少量分支；发射 C 99417 -> 99441 行（+24，仅编译器
      自身源码增长；用户语料、p85 pin 与 25 goldens 逐字节不变），切片清单
      仍为 76，判别式仍各读 1 次)
     (LANG-33 S3 后复测：`Str.print` / `println` / `byte_index_of_from` /
      `str_compare` 改调 `lib/core/Str.shim.h` 的 `ct_str_*` 基座，
      `CharStr.m.ct` 进内置层第九槽；Emitter.h.ct 1587 -> 1588（槽位注释），
      发射 C 99441 -> 99719 行——只随 Str/String 语料的生成 C 增长，切片清单
      仍为 76、判别式仍各读 1 次。)
     (LANG-33 B1 后复测：`MapTable` 增 `shadowed` / `used`，包映射与内置层
      同 host key + 同方法重叠时置位；未限定派发、`--emit-map`、`-I` 与
      shim 复制跳过 shadowed，限定拼写仍可选到。发射 C 99729 -> 99868 行
      （+139，仅编译器自身源码增长；与层绑定无关的程序 C/cc/map 逐字节
      不变），切片清单仍为 76、判别式仍各读 1 次。)
     (LANG-36 S1 后复测：`T` / `K` / `V` 位置的容器内部搬移按 SH-102 豁免整结构
      守卫（只限内置 Vec/Map 实例体），含 owning 字段的聚合体元素由编译器按字段
      写 `__elem_retain` / `__elem_release`，`Option<String>` 这类嵌套实例体移到
      命名单元；Emitter.h.ct 不变（1589），发射 C 101379 -> 101618 行（+239，
      仅编译器自身源码与新元素 glue 路径，切片清单仍为 76)
     (LANG-36 S2 后复测：声明初始化 `N b = a` 纳入整结构守卫，与 `b = a` 同报
      `E-LANG-001`；文案改为可执行的逐字段复制指引，`Diag.h.ct` 增一条映射，
      发射 C 101618 -> 101667 行（+49，切片清单仍为 76)
     (LANG-36 S1b 后复测：同一模板单元内的嵌套实例元素（`Vec<Vec<Node>>`）也按
      “实例自身是否由命名单元发射”判定归属，`inst_arg_foreign` 提前到同单元
      早退之前；发射 C 101667 -> 101670 行（+3，切片清单仍为 76)
     (LANG-36 S1c 后复测：非泛型 ADT 元素的实例体按 ADT 声明单元归属
      （`Vec<JsonNode>` / `Map<String,JsonNode>` 的 build 模式），
      发射 C 101670 -> 101684 行（+14，切片清单仍为 76)
     (LANG-36 F1 后复测：LIR 对「按值 owning 聚合体 = place」的声明初始化 /
      赋值不再直接打印浅拷贝，改为回退 AST 守卫（`E-LANG-001`，含形参 place
      与 `for` 初始化器）；发射 C 101684 -> 101705 行（+21，仅编译器自身源码
      `Lower.h.ct` 的判定 helper 与两处 abort 分支；用户语料与自身发射树
      逐字节不变），切片清单仍为 76)
     (LANG-36 F3 后复测：容器 body 豁免改由 `Emitter.cbody` 作用域标志判定，
      `impl_emit_method` 在方法结束时恢复 ginst / gtname / gtntparam，
      `emit_unit_body` 入口清零；Emitter.h.ct 1610 -> 1611，发射 C
      101870 -> 101884 行（+14，仅编译器自身源码），切片清单仍为 76)
     (LANG-36 F4 后复测：三个整结构守卫的右值 place 判定改为递归（条件表达式
      取两臂、逗号表达式取末项、cast 取操作数），AST 的 `sb_rhs_place` /
      `sb_ret_place_unsafe` 与 LIR 的 `lw_tir_rhs_place` 同口径；发射 C
      101884 -> 101942 行（+58，仅编译器自身源码 `EmitExpr.h.ct` /
      `Lower.h.ct`），Emitter.h.ct 仍 1611，切片清单仍为 76)
     (LANG-48/49 同批后复测：ADT 构造 payload 与静态工厂的 `Str` 形参接入
      字面量绑定（`ExprAdtCtor.h.ct` 的绑定循环、`Expr.h.ct` 的静态方法视图
      重写与其 `Str` 形参门控），发射 C 105345 -> 105404 行（+59，仅编译器
      自身源码；用户语料仅示例 53/72 的直传写法按预期改字节），
      Emitter.h.ct 仍 1611，切片清单仍为 76)
     (LANG-41/42 同批后复测：实参位 owning 临时量走 `emit_argtemp` 语句
      表达式（Arena 边表 + Expr.h.ct 判定 + EmitterCore 声明），LIR 以
      `has_argtemp` 让该单元走 AST seam；返回借用视图的 owner release 移到
      `__ct_sretN` 写入之后、`return` 之前，AST 块尾/impl body 对无条件
      return 不再重复打印尾释放。发射 C 102352 -> 102779 行（+427，仅编译器
      自身源码 `Expr.h.ct` / `EmitExpr.h.ct` / `EmitDecl.h.ct` /
      `Lower.h.ct` 等），Emitter.h.ct 仍 1611，切片清单仍为 76)
     (删除内置官方 pin 表后复测：`Pkg.h.ct` 去掉 `pkg_pin_lookup` 与
      `pnames` / `pvers` / `purls` / `ptags` / `pshas` 五个数组，以及
      `ct update` 的旧 `std/std` 自动迁移，发射 C 105404 -> 105210 行
      （-194，仅编译器自身源码），Emitter.h.ct 仍 1611，切片清单仍为 76)
     (Q-7 拼写表后复测：`LModule.h.ct` 增 `LSpellRow` 行表与 `lmod_spell_*`
      访问器，`Module.h.ct` 增三个行 builder（ABI / ADT 生命周期 / map
      prologue），`EmitHeader.h.ct` / `EmitShell.h.ct` 的写者改为纯行打印；
      Emitter.h.ct 仍 1611，Module.h.ct 5289 -> 5478，LModule.h.ct 1278 ->
      1361，EmitHeader.h.ct 738 -> 756，EmitShell.h.ct 1838 -> 1727，
      发射 C 105207 -> 105389 行（仅编译器自身源码增长；87 语料、
      模块工程、ABI/ADT 夹具与自举 C 树逐字节不变）。)
     (SH-127 FR-01 拆分 `parse_postfix` 后复测：Expr.h.ct 的 postfix 循环
      按表达式形态拆为 14 个 `pf_*` free function（parse_postfix 1653 ->
      136 行）；FR-02 的 AST/LIR 对拍同时修正 `lw_container_body` 的
      容器 provenance（Lower.h.ct）。Expr.h.ct 净增约 100 行、Lower.h.ct
      增 7 行，发射 C 105389 -> 105495 行（+106，仅编译器自身源码），
      Emitter.h.ct 仍 1611，切片清单仍为 76。)
     (SH-127 S3 拆分 `lw_one_stmt` 后复测：Lower.h.ct 的 19 个 TStmt kind
      按语句种类拆为 17 个 `lw_stmt_*` slice（lw_one_stmt 1016 -> 67 行），
      发射 C 105495 -> 105573 行（+78，仅编译器自身源码），Emitter.h.ct
      仍 1611，切片清单仍为 76。)
     (SH-128 FR-13 容量诊断后复测：Diag.h.ct 增 kind 16（W-MEM-007）记录与
      两种发射臂，Module.h.ct 的 cycle_check 增窗口/出边截断报告，Memory.h.ct
      与 Stmt.h.ct 的 own 上限文案改为可操作；发射 C 105573 -> 105650 行
      （+77，仅编译器自身源码），Emitter.h.ct 仍 1611，切片清单仍为 76。)
     (SH-128 FR-12 删除两个 parse 死 import 后复测：ExprTry.h.ct /
      ExprTypeText.h.ct 不再 import backend::mem::Memory，发射 C 105650 ->
      105648 行（-2，仅这两行 `#include "Memory.h"`；用户程序发射 C 逐字节
      不变），Emitter.h.ct 仍 1611，切片清单仍为 76。)
     (SH-130 两形态 `--emit-c` 后复测：新编译器发射同一棵基线树时也按
      用户 TU + ct_runtime.c/.h 输出并带每函数 `/* file.ct:NN */` 标记，
      故 before 由 48223 变为 49131、after 由 118917 变为 123312；
      切片清单仍为 76，Emitter.h.ct 1611 -> 1617 是 layout bind 的 6 行)
     (SH-131 O2 后复测：`.format()` 与 owning 实参临时的三条语句路径
      （声明/返回/实参）由 GNU 语句表达式展开为具名临时 + 普通语句，
      EmitExpr.h.ct / EmitHoist.h.ct / EmitterCore.h.ct 增行；发射 C
      124657 -> 124979（+322，仅编译器自身源码增长）；用户语料 1,254 文件、
      25 goldens、emit 4/4、seed 两轮不变，切片清单仍为 76)
     (LANG-51 后复测：导出头的完整布局实例改由唯一属主头发布，实例布局、
      元素胶体与方法定义随属主单元落码，消费方只留一次外部调用；发射 C
      124979 -> 126228（+1249，仅编译器自身源码增长：属主行重排与新增的
      层头依赖）；用户语料、25 goldens、自举两轮与 seed 两轮不变，切片清单
      仍为 76。合并主线 SH-128/SH-129 后复测：老主线 124979 -> 125001（+22，
      `Module.c` 6989 -> 7011 的动态边表），故当前树为 126250；LANG-51 自身
      的 +1249 不变，用户语料、25 goldens、seed 两轮不变，切片清单仍为 76)
     (LANG-51 F2/F3 修复后复测：`EmitShell` +103（前向元素解析、实例名归一化
      诊断与非递归前向引用的 Ct 拒绝）、`EmitExpr` +15（容器 push/set/put
      保留调用方句柄）、`Expr` +7（实例方法形参按 ibase 替换后建立 owning
      实参临时量），发射 C 126250 -> 126375（+125，仅编译器自身源码）；
      用户语料、25 goldens、自举两轮与 seed 两轮不变，切片清单仍为 76。
      F3b 语句位置的 argtemp 不绑定未使用结果：`EmitExpr` +8，发射 C
      126375 -> 126383；F3c set/set_ok/set_err 不建实参临时量：`Expr` +4，
      发射 C 126383 -> 126387；用户语料、goldens 与 seed 两轮不变)
     (LANG-51 REV P2 后复测：`EmitShell` +108（前向实参按类型拼写识别、
      嵌套实例诊断名递归归一），发射 C 126387 -> 126495（+108，仅编译器
      自身源码）；用户语料、25 goldens、自举两轮与 seed 两轮不变，切片
      清单仍为 76。P1 的 `Module.h.ct` 注释 +1 行只改 seed 里的行号注释，
      不改变发射 C 行数)
     (SH-135 后复测：默认 `ct build` 的内置层 decl 级裁剪新增
      `ModuleOps.br_trim_builtin` 与 `ct_amalgam_trim_units`，发射 C
      127359 -> 127487（+128，仅编译器自身源码；`--emit-c` 产物不变，
      裁剪只作用于默认构建的内置层）；用户语料、25 goldens、自举两轮与
      seed 两轮不变，切片清单仍为 76)
     (SH-136 后复测：`ct_spell_plan_add_mappro` 的可达性行由
      `int reach[MAX_UNITS]` 改为按 `nunits` 分配的 `calloc` 堆块，去重行
      由 `char seen[64][256]` 改为按实际行数增长的指针表（64 行后不再去重、
      超长行被截断记忆两处一并修）；`Module.h.ct` +57 行，发射 C
      127487 -> 127515（+28，仅编译器自身源码；用户语料、25 goldens、
      自举两轮与 seed 两轮不变，切片清单仍为 76)
     (CI-18 / E31-12 后复测：DCE 的 `tr_static_fn_proto` / `tr_items_have_def`
      丢弃无同 TU 定义的 static 函数原型，`const_key_fold` 的不透明导出类型
      检查 +8 行；发射 C 127515 -> 127603（+88，仅编译器自身源码；用户语料、
      25 goldens 与 seed 两轮不变，切片清单仍为 76)
     (PKG-26 A1/A2 后复测：`build/ModuleBoundary.type.ct` 增加 C11 构造扫描器
      （+113 行），`build/Module.h.ct` 增加默认标准判定与调用（+90 行）；
      发射 C 142826 -> 143108（+282，仅编译器自身源码）；79 用户语料、
      25 goldens、自举与 seed 两轮不变，切片清单仍为 76)
     (LANG-51 指针实参前向引用后复测：`build/Module.h.ct` 新增
      `ct_forward_struct_row` / `ct_forward_ptr_tag` / `module_tag_forward_ptrs`，
      按解析后的 tag 重写指针实参拼写（`B *` -> `struct lib_B *`）；发射 C
      143108 -> 143263（+155，仅编译器自身源码）；79 用户语料、25 goldens、
      自举与 seed 两轮不变，切片清单仍为 76)
     (SH-131 A3 后复测：`emit/EmitWriters.h.ct` 增条件表达式 lowering
      （`?:` 值分支、if/while/for 条件、`&&`/`||` 子表达式）、固定诊断
      E-LOWER-003 与 `diag/DiagRegistry.type.ct` 一行；与 LANG-51 合流后发射 C
      143263 -> 143859（+596，仅编译器自身源码）；268 语料逐字节、25 goldens、
      seed 两轮不变，切片清单仍为 76)
     (R6-2c S1 把 `build` 的 parse 会话移入 `grammar/ParseUnit.h.ct` 并加
      `build/ParseBoundary.h.ct` 适配层后复测：`Module.h.ct` 6,789 -> 6,380 行，
      新增两个单元（约 1,126 行 .ct）使编译器自身发射 C
      143859 -> 145316（+1,457：新单元定义/入口调用行，另有全局 fwd 列表
      每个 .h/.c 各加 3 行）；79 用户语料、25 goldens、seed 两轮与 J-7 不变，
      切片清单仍为 76)
     (R6-2c S2 把 `build` 的语义会话边移入 `semantics/CheckEntry.type.ct` 并加
      `build/CheckBoundary.type.ct` 适配层后复测：`Module.h.ct` 6,396 -> 6,398 行，
      新增两个单元（231 行 .ct，发射 .c 783 行）使编译器自身发射 C
      145316 -> 146533（+1,217：新单元定义/入口调用行，另有全局 fwd 列表
      对 `ct_CheckOpts`/`ct_CheckPoint`/`CheckBoundary` 每个 .h/.c 各加 3 行）；
      79 用户语料、25 goldens、seed 两轮与 J-7 不变，切片清单仍为 76)
     (R6-2c S3 把 `build` 的 shell/map/model 规划与发射边移入
      `emit/EmitEntry.h.ct` 并加 `build/EmitBoundary.type.ct` 适配层后复测：
      `Module.h.ct` 6,398 -> 4,580 行，规划约 1,814 行 .ct 随入口搬到 emit，
      两个新单元使编译器自身发射 C 146533 -> 148097（+1,564：新单元定义/
      入口调用行，另有全局 fwd 列表对 `EmitEntry`/`EmitBoundary` 每个 .h/.c
      各加 3 行）；79 用户语料、25 goldens、seed 两轮与 J-7 不变，
      切片清单仍为 76)
     (R6-2c S4 把 `build` 的 lower 会话边移入 `lir/LowerEntry.type.ct` 并加
      `build/LowerBoundary.type.ct` 适配层后复测：`Module.h.ct` 4,580 -> 4,578 行
      （19 行 `lir::` 直连改为 16 次边界调用），两个新单元使编译器自身发射 C
      148097 -> 149097（+1,000 行）；79 用户语料、25 goldens、seed 两轮与
      J-7 不变，切片清单仍为 76)
     (R6-2c S5 把 Module 的 arena/symbol 协作者收进
      `program/BuildCtx.type.ct`（不透明 void*），source 适配收进
      `program/BuildApi.h.ct`，符号表/AST/诊断体收进
      `semantics/BuildChecks.type.ct` 与 `semantics/DiagApi.type.ct`；
      `Module.h.ct` 4,578 -> 4,048 行，三个新单元使编译器自身发射 C
      149097 -> 151261（+2,164 行，含全局 fwd 列表）；79 用户语料、
      25 goldens、J-7 不变，seed 两轮留待 S6 重新生成后复测，切片清单
      仍为 76)
     (R6-2c S6 把 `build/module.toml` deps 11 -> 4：Cache/CcCommand/
      RuntimeAmalgam/ModuleBoundary 的 source 适配改走
      `program/BuildApi`，`ParseBoundary` 迁入 `semantics`；编译器自身
      发射 C 151261 -> 151293（+32：跨模块调用行与单元 banner 路径；R6-2d 后为 151283，头部 pin 已更新），
      79 用户语料、25 goldens、seed 两轮与 J-7 不变，切片清单仍为 76)
     (PKG-27 裸名回落 `CT_REGISTRY` 后复测：`pkgo_get_spec` 删除裸名硬错
      分支，`pkgo_get_git` 对裸名把 publisher 钉成 `ct`（一个 else-if 分支）；
      编译器自身发射 C 151969 -> 151970（+1 行），79 用户语料、25 goldens、
      seed 两轮与切片清单（76）不变)
     (PKG-28 `c-boundary` 进入已知键集合后复测：`pkgo_read_manifest` 增加
      一个值校验分支（合法值 `strict` / `allow` 静默，未知值报固定诊断）；
      编译器自身发射 C 151970 -> 151977（+7 行），79 用户语料、25 goldens、
      seed 两轮与切片清单（76）不变)
     (v1.3.8 资源路径修复合集 SH-140/SH-139/SH-138/SH-141 后复测：
      `Symbols` 的 impl 匹配/绑定收成单一 done 出口、`Parser::ensure_rels`
      改为先建两张新表、`Driver::load_builtin` 四个错误出口释放 insrc、
      `hoist_scan` 的 ct_internf 失败释放 chain；编译器自身发射 C
      153129 -> 153182（+53 行：free 调用、oom 标签与分支）；79 用户语料、
      25 goldens、seed 两轮与切片清单（76）不变；SH-142 复核不成立、不改代码)
     (REF-3 O4 `TBuilder` 对象化后复测：58 个 `tb_*` 自由函数改为 10 个窄
      trait 的方法，`ct_TbState` + 4 个子 builder 的 vtable/转发进入编译器
      自身 C；发射 C 156188 -> 157051（+863 行：10 个 impl 的 thunk 与
      跨对象调用行）；79 用户语料、25 goldens、seed 两轮与切片清单（76）
      不变)
     (REF-3 O5 `Expr`/`Parser`/`Stmt` 子对象化后复测：87 + 53 + 43 个
      helper 改为 16 个子对象的窄 trait 方法，vtable/转发与对象注入进入
      编译器自身 C；发射 C 157051 -> 159932（+2881 行）；79 用户语料、
      25 goldens、seed 两轮与切片清单（76）不变)
     (REF-3c O7.2 TypeInfer 对象化后复测：33 条 `tc_*` 从自由函数改为 `ct_TypeInfer` 宿主的方法与 5 个 companion 静态方法，发射 C 169011 -> 169858（+847：trait 原型/方法原型、companion 方法原型与调用点前缀）；切片清单仍为 76，seed 两轮逐字节不变)
     (REF-3c O7.2 OwnershipPlanner 对象化后复测：104 条 `sb_*`/`adt_*`/`own_*` 从自由函数改为 `ct_OwnPlanner` 宿主的方法（含 7 条递归 trait slice）与 11 个 companion 静态方法，发射 C 169858 -> 171415（+1557：trait/companion 方法原型、`ct_OwnPlanner::get` 与调用点前缀）；切片清单仍为 76，seed 两轮逐字节不变)
     
    (LANG-73 段 0 后复测：Emitter.h.ct 1838 -> 1839（+1：`import symbols::Field;`
     一行，Field 从 Symbols 拆出后 emit/Emitter 需显式导入）；发射 C
     191171 -> 192278（+1107：Symbols.h.ct 拆出 Field.type.ct 与 FieldRow.trait.ct
     两个新单元，各产出 .c/.h 并带自己的 import/原型；段 0 的 FieldRow 示范迁移；
     其后 +4：把  后缀判定抽成 Parser 里唯一的 static 谓词，
     消掉重复的 strlen/strcmp（libc 棘轮只降不升））
     (SH-155/165/166/222 后复测：Emitter.h.ct 1839 -> 1847（+8：SH-155 的 emit_unit
      失败消息打印与注释）；发射 C 192282 -> 192392（+110：SH-203 的 rewrite 预算与 snprintf 检查、SH-165 的 Str/String
      printf 接收者改数据-only、SH-166 的 CharStr 三个写方法补 cap 参数、SH-222
      的 emit-model 可见性/路径与 SH-155 的失败消息；切片清单仍为 76，seed 两轮
      逐字节不变）
     (S1a/S1b 后复测：发射 C 192392 -> 192887（+495：--emit-model-all 选项、
      全单元 plan 分支与 ct-audit/v1 draft writer；含 trait/ADT 类型导出、
      features 空字段、imports/globals/calls/locals 四批 S1b 字段与 impl 方法）；
      Emitter.h.ct 仍 1847，切片清单仍为 76）
     (CI-25 后复测：发射 C 192887 -> 192955（+68：switch case 末尾 fallthrough
      注释与 StmtMatch 字符字面量缓冲扩容；LIR 与 AST 输出对齐后空 case/return
      不再多发注释）；同编译器的基线树 +4 到 49119；Emitter.h.ct 仍 1847，
      切片清单仍为 76）
     (S1b nodes 后复测：发射 C 192955 -> 193114（+159：--emit-model-all 的
      units[].nodes 选中结构节点导出 + ps_init_raw 行号状态修复 + 泛型实例
      导出去掉两处 skip）；Emitter.h.ct 仍 1847，切片清单仍为 76）
-->

- **S2-02 后的 live 校准**：`CallTemps` 由 row 改 host，7 个 `ct_CallTempsNs`
  static 改为 `impl CallTemps` 实例方法，`g_calltemps` 移入
  `Parser.scratch.calltemps`，并新增跨单元访问器 `ct_parser_calltemps()`；发射 C
  189939 → **189854**（-85）。`Emitter.h.ct` 行数与 76 切片不变。

- **S3-01（TGraph）后的 live 校准**：`ct_TgNs` 的 8 个 host-param static 并入
  `impl ct_layers` 实例方法，`tg_reserve`/`tg_dfs` 留文件级 helper；发射 C
  189854 → **189749**（-105：删 `ct_TgNs` 结构/前置声明与静态前缀）。

- **S3-01b（TirEntry）后的 live 校准**：`ct_TirEntry` 静态伴生并入 `TirEntry`
  （4 个 build/shadow 实例方法 + `get` + `ct_tir_shadow_on`），`g_tb` 保留为顶层
  static、`TirEntry.tb` 指向它；发射 C 189749 → **189765**（+16）。

- **S3-02a（ExprAdtCtor）后的 live 校准**：`ct_ExprAdtCtorNs` 删除，两个读者
  并入 `ExprNew` trait impl，`get` 为 inherent accessor；发射 C 189765 →
  **189644**（-121）。

- **S3-02b（ExprCallCheck）后的 live 校准**：`ct_ExprCallCheckNs` 删除，7 个调用
  判断并入 `ExprBinding` trait impl，`get` 为 inherent accessor；发射 C 189644 →
  **189518**（-126）。

- **S3-02c/d（ExprClosure/ExprInstantiate）后的 live 校准**：两个 host-only
  namespace（只含 `host()`）删除，改为 inherent `get()`；发射 C 189518 →
  **189272**（-246）。

- **S3-03a（ExprOptional）后的 live 校准**：`ct_ExprOptionalNs` 删除
  （host + trait_inst_spell 并入目标）；发射 C 189272 → **189149**（-123）。

- **S3-03c/d（ParserApi/ParserCall）后的 live 校准**：两个 static-only namespace
  删除，21 个 static 并入 `impl Parser`（实例化迁移留后续）；发射 C
  189149 → **188903**（-246）。

- **S3-03b（ExprTypes）后的 live 校准**：`ct_ExprTypesNs` 删除；6 个 ck_* 作为
  static 并入 `ct_ExprTypes`（递归 core 抽 `ck_type_text_impl`，get 带回调绑定）；
  发射 C 188903 → **188762**（-141）。

- **S4-01a（ct_LmodPlanRows）后的 live 校准**：9 个 plan-row static 并入
  LModule；发射 C 188762 → **188639**（-123）。

- **S4-01b（ct_LverNs1/2）后的 live 校准**：errors/quiet 收为 ct_LverNs1 单例，
  ct_LverNs2 只读 view；发射 C 188639 → **188688**（+49）。

- **S4-01c/d（ct_LwHostNs1/2）后的 live 校准**：LowerConfig 收为 4 个 int 字段的
  单例（规避跨单元不完整类型），LwHostNs2 只读 view；发射 C 188688 →
  **188734**（+46）。

- **S4-02a（ct_CheckEntryNs）后的 live 校准**：7 个 entry static 并入
  ct_CheckOpts；发射 C 188734 → **188611**（-123）。

- **S4-03a（ct_CcCommandNs）后的 live 校准**：cc_compose 并入 CcCommand；
  发射 C 188611 → **188488**（-123）。

- **S4-03b（ct_UnitGraphNs）后的 live 校准**：unitgraph_reaches/cache_order
  并入 UnitGraph；发射 C 188488 → **188365**（-123）。

- **S4-02b（ct_TraitSlotNs）后的 live 校准**：8 个 slot 入口并入 TraitSlot；
  发射 C 188365 → **188242**（-123）。

- **S4-03c（ct_ModuleNs）后的 live 校准**：br_status_code/import_file_exists_cs
  并入 Module；发射 C 188242 → **188119**（-123）。

- **S4-02c（ct_TypeCheckNs）后的 live 校准**：5 个入口并入 TypeCheck；
  发射 C 188119 → **187996**（-123）。

- **S5.5-01（#c-name parser 预扫描）后的 live 校准**：`set_source` 增加指令
  预扫描（私有副本 + 类型绑定表），发射 C 187996 → **188249**（+253）。

- **S5.5-02（#c-name emitter 映射）后的 live 校准**：导出 `ct_dir_cname_*`
  自由函数，Parser/TIR/EmitHeader/EmitWriters/DeclWriter 统一查表；发射 C
  188249 → **188458**（+209）。

- **S5.5 REV 修复后的 live 校准**：`ct_dir_cname_reset` 按 run 清除、非 struct
  `#c-name` 硬诊断；发射 C 188458 → **188511**（+53）。

- **S5.5 REV R3 修复后的 live 校准**：owner 宽扫 147（含大写段）、
  同类型冲突 `#c-name` 硬诊断；发射 C 188511 → **188521**（+10）。

- **S5.5 REV R3 最终校准**：冲突诊断检测 + 夹具；发射 C 188521 → **188530**（+9）。

- **SH-182 P1 复测**：N_METHOD 前登记（三站点）；发射 C 188530 → **188531**（+1：
  `Parser.c` 净 +1 行，60-/59+）。

- **SH-193 M1 复测**：`ck_type_text_impl` 方法化 + 10 条 `ct-free:` 标签；发射 C
  188531 → **188533**（+2：ExprTypes.c 方法体隐式接收者行；标签为注释不进产物）。

- **D-13④ 复测**：`ct_cstd_scan_file` 行视图重写（DG-08）；发射 C 188533 →
  **188539**（+6：ModuleBoundary.c 扫描器重写的净行差）。

- **SH-193 M2 + S6-03① 复测**：拆 `ck_type_text` 委托层（方法化收尾）+
  `AmalgamTrim` 死字段 `src/n` 删除；发射 C 188539 → **188528**（-11）。

- **SH-182③ + S6-03② 合并态复测**：text4 四钩物化（含 `<` 守卫）与
  OwnDecl→OwnHost 合并同树；发射 C 188528 → **188462**（-66）。

- **S7 偏离收敛子批1+2 复测**：ExprTypes/Parser 21 个 static-on-host 转实例
  + 55 调用点入口绑定；发射 C 188462 → **188510**（+48：绑定行与实例化
  `_self` 位增，orphan 清理后）。

- **SH-210 fix（v1.7.12）**：`em_mc_aux11` 补 text3 具名短路（AST 路径静态调用
  接收者单次求值对齐 LIR）；发射 C 189178 → **189182**（+4：守卫判断/发射/
  return 与包裹行）。

- **SH-178 批1（S7-02 拆分执行，M0 方案 A）**：5 个零 self 静态迁往新单元
  `grammar/ParseUtilOps.type.ct`；发射 C 189182 → **189851**（+669：新单元自包含
  前言 ~680 行；`Parser.c` 减方法体，调用点改 `ParseUtilOps::` 前缀）。

- **S7-02 PkgInstall 拆分（SH-180，D-099 裁定二）**：`migrate_v2_legacy` 131 行
  整块迁往新单元 `pkg/PkgMigrateOps.type.ct`；发射 C 188510 → **189178**（+668：
  新增 `PkgMigrateOps.c` 680 行——生成物逐单元自包含，新单元携带自己的
  前言/结构定义段；`PkgInstall.c` 相应减行，其余单元各 ±1 行 import 面）。

- **SH-205 修复后复测（2026-12-17）**：发射 C **191151 → 191171（+20）**。
  `EmitWriters.h.ct` 的 `em_mc_aux9` / `em_mc_aux11` 各自把 2 处早退改成
  `rc = -1; goto done;`、并在统一出口 `free(pann)`，新增 4 个 `goto`、2 个 `done:` 标签
  与 2 个 `rc` 局部变量——发射行数随之增加，属**预期变化**，非回归。
  以实测 191171 重 pin（同本条 D-23 口径：以双编译器实测为准）。

- **SH-194 棘轮对账复测（2026-12-16）**：发射 C = **191151**（baseline 与 patched
  双编译器实测一致，证明与 SH-177/`pkg/PkgStore.type.ct` 改动无关；初始行
  `emitted_after=191152` 与 HEAD 差 1 字节，属早期记录口径，此后链尾未随
  v1.7.17/18 各 fix 同步）。按 D-8「基线以官方口径实测重 pin」条款，**以本次
  双编译器实测 191151 为准重 pin**；链尾注记为权威口径，初始行仅存历史。

## 1 切片清单

判别式 = `self->arena->nodes[n].kind`；每个切片 = 一个 kind 的完整分支体
（含其注释），被判别函数以 `nk` 传入。切片函数是**文件级 static 函数**，不是
trait 方法：trait 方法数计入 `MAX_METHODS`（64），且 `EmitOps` 已接近该上限。

| 判别函数 | 切片前函数体 | 切片后判别体 | 切片数 | 覆盖 kind |
| --- | --- | --- | --- | --- |
| `emit_expr` | 1162 行 | 41 行 | 34 | 33（`N_BIN` 两支：comma / 其余） |
| `emit_node` | 980 行 | 40 行 | 26 | 28（`N_DECL`/`N_EXPR`/`N_BIN` 参与多支） |
| `emit_type_decl` | 199 行 | 13 行 | 6 | 5（`N_ENUM` 两支：ADT / C enum） |
| `emit_inline` | 154 行 | 15 行 | 8 | 8（`N_DECL || N_FIELD` 一支） |
| `emit_field` | 46 行 | 9 行 | 2 | 2 |
| **合计** | **2541 行** | **118 行** | **76** | — |

- **SH-120（v1-PH-1 S0）后的 live 校准**：`Emitter.h.ct` 10415 → 10446 行（+31：
  `String.h` 头名映射、八槽注释与实例胶水前的 retain/release 前置声明），发射 C
  54712 → 54792（+80：内建层拆分后的四个字符串单元、单元归属与前置声明）。上面 PH-88
  的历史数字保持不变；本文件头部的 `emitter_after` / `emitted_after` 是 p88_metrics 的
  live pin，随每次 emitter 变更同步。
- **TEST-35 后的 live 校准**：`semantics/OwnershipPlanner.type.ct`
  新增 `sb_expr_scalar_leaf` / `sb_expr_scalar_value`：标量复合实参
  （`cond ? a : b`、`a + b`、标量 cast、unary）不会再被 `sb_autodrop_arg`
  当作 handle handoff 而清掉 owning 局部的 AutoDrop 行；发射 C
  190050 → **190098**（+48）；`Emitter.h.ct` 行数与 76 切片不变，
  `test/cases` 仅 `38_error_try` 多一行 release。
- **SH-176（v1.7.10）后的 live 校准**：`pkg/Pkg.h.ct` 的 lock-root 扫描对
  每个 `git` 行无条件校验 store 树摘要、对 `dir` 行按 `--locked` 校验实际
  本地树（默认构建需 `--allow-dev-override`）；`pkg/PkgLock.type.ct` 的
  `pkg_verify_lock` 增加 `actual` 模式（`ct verify` 跟随 build 的 `-I`）；
  `pkg/PkgInstall.type.ct` 的 build 提示在锁含 `dir` 行时带 opt-in；发射 C
  189934 → **190050**（+116）；`Emitter.h.ct` 行数与 76 切片不变，
  `test/cases` 语料不变。
- **SH-164（v1.7.4）后的 live 校准**：`source/Sh.h.ct` 新增
  `ct_ScratchNs::c_string`（路径按 C 字符串字面量转义），六个 `#line`、
  生成 `_Static_assert` 与两处路径注释改经 `c_string` / `comment_string`；
  `build/Module.h.ct` 的 `base_name` 拒绝不能进入 `#include` 的基名；
  发射 C 189098 → **189184**（+86）；`Emitter.h.ct` 行数与 76 切片不变，
  `test/cases` 语料不变。
- **SH-168（v1.7.3）后的 live 校准**：`Parser.h.ct` 新增 `pat_arg_room` 长度
  守卫（8 处调用），发射 C 189090 → **189098**（+8：函数定义、原型与
  调用形状）；`Emitter.h.ct` 行数与 76 切片不变，`test/cases` 语料不变。
- **v1-PH-2 S8（IR-2）后的 live 校准**：`Emitter.h.ct` 11065 → 11088 行（+23：
  `ct_emit_bind_plan` 取代裸 `builtin_live` 指针，内建头文件改由
  `LModulePlan` 提供），新增 `backend/tir/TGraph.h.ct` 一个单元（语义判活与实例
  环检测），发射 C 87910 → 88858（+948：TGraph 单元 + 发射器计划绑定）。
  默认 `ct build` 由 LIR 打印函数体；用户语料/自举发射 C 与 AST 路径逐字节相同。
  切片清单仍为 76。
- **v1-PH-2 S9（全局默认 strict）后的 live 校准**：`Emitter.h.ct` 11088 → 11085
  行（-3：四条系统 include 收进 `Emitter.shim.h`，`.h.ct` 只写自己的 shim），
  发射 C 88858 → 88919（+61：每个单元一条 shim include 取代原来的 3–5 条系统
  include，`ct build` 把 shim 复制进产物目录）。
  `p88_metrics` 的 baseline 树按它自己的年代用显式 allow 发射。
- **D-032 M2（selfhost include-only shim 退场）后的 live 校准**：66 个 shim 中 63 个
  只有 `#include`，删除后系统头回到各自 `.h.ct` 顶部（包根 `selfhost/ct-ast/ct.pkg`
  为 allow）；保留 `Module` / `ModuleBoundary` / `Pkg` 三个只放 C 原型/宏的 shim。
  `Emitter.h.ct` 1590 → 1594（+4：一条 shim include 换回四条系统 include），
  发射 C 97707 → 97858（+151：`.c` 前导重新展开各单元的系统 include；82 语料
  与自举 C 树的语义不变）。
  `p88_metrics` 的 baseline 树按它自己的年代用显式 allow 发射。
- **D-032 M3（lib/core include-only shim 退场）后的 live 校准**：`lib/core` 8 个 shim
  （6 个顶层 + `utf16/U16Str`、`utf16/U16String`）只有 `#include`，删除后系统头回到
  各自 `.h.ct` 顶部（包根 `lib/core/ct.pkg` 为 allow，覆盖 `utf16/` 子树，不再单加
  manifest）；`bootstrap/ct-ast/*.shim.h` 5 → 3（`Result` / `Vec` 随 lib/core 退场）。
  编译器闭包内的这两个单元在发射 C 里直接展开系统 include，发射 C 97858 → 97860
  （+2；82 语料与自举 C 树的语义不变）。
- **SH-126 B0（TModule/LModule 纯声明搬移）后的 live 校准**：TIR/LIR 的
  `pub struct` 声明搬入 `backend/tir/TModuleTypes.type.ct` 与
  `backend/lir/LModuleTypes.type.ct`（两个新单元各带命名标记行），行为单元只留
  kind 宏、私有行与函数；函数体多重集 1,884 个逐哈希不变。发射 C
  105648 → 106151（+503 = `TModuleTypes.c` 173 + `LModuleTypes.c` 172 + 各单元
  多一条 Types include），用户语料 25/25 与自举不动点不变；切片清单仍为 76。
- **SH-126 B1（Pkg 去 trait + 6 组件拆分）后的 live 校准**：`trait PkgOps`
  的 45 个方法改为 `pkgo_*` 自由函数，`Pkg.h.ct` 按
  `PkgText <- PkgMeta <- PkgStore <- PkgLock/PkgGit <- PkgInstall <- Pkg`
  拆成 6 个新单元 + 组合根（`struct Pkg`/`g_pkg` 在 PkgText）。
  发射 C 106151 → 107513（+1,362：6 个新单元的声明/原型/跨单元调用与
  头文件 include；函数体多重集 1,884 个逐哈希不变）。用户语料 25/25、
  自举不动点与 seed 两轮不变；切片清单仍为 76。
- **SH-126 B1 段② S10 第 1 片（`seen` → `Vec<char *>`）后的 live 校准**：
  `struct Pkg` 的 `char **seen` + `seencap` + `nseen` 与 `pkgo_seen_ensure`
  删除，去重/追加改 `seen.get(i)`/`seen.len()`/`seen.push(ident)`，命令结束
  `seen.release()`。发射 C 107513 → 107508（−5：增长器与三元组赋值消失，
  Vec 方法调用补回）；用户语料 25/25、自举不动点与 seed 两轮不变。
- **SH-126 B2 段①（Diag 码表拆出）后的 live 校准**：`DiagRegistry.h.ct`
  承载 LANG-25 的两张码表（错误码 / 警告码），`Diag.h.ct` 只留 store；
  码表函数体逐字节不变，宿主保留 `pub` 原型以便消费者仍只 import `Diag`。
  发射 C 107508 → 107770（+262：新单元的声明/原型/两个 `#include` 与跨单元
  调用）；用户语料 25/25、自举不动点与 seed 两轮不变；切片清单仍为 76。
- **SH-126 B2 段②（Diag 码表 S10）后的 live 校准**：40 + 16 条 if 链改成
  两张 C 透传行表，查询循环各一次；发射 C 107770 → 107848（+78：两张表的
  行体与循环骨架）。用户语料 25/25、自举不动点与 seed 两轮不变；切片 76。
- **SH-126 B2 段①（ParseSupport std 表拆出）后的 live 校准**：std typedef
  的两张并行数组与 `map_std_typedef` 搬入 `StdTable.h.ct`，函数体逐字节不变；
  发射 C 107848 → 108114（+266：新单元的头/原型/数组与两处跨单元调用）。
  用户语料 25/25、自举不动点与 seed 两轮不变；切片清单仍为 76。
- **SH-126 B2 段②（ParseSupport std 表 S10）后的 live 校准**：两张并行
  数组合成一张 `StdRow` 行表；header 证据从 `char[16][64]` + 计数改成
  `Vec<char *>`（intern 池持有文本）。发射 C 108114 → 108240（+126：行表
  行体 + Vec 方法调用/字段）。用户语料 25/25、自举不动点与 seed 两轮不变。
- **SH-126 B2 段①（Driver 源码探针拆出）后的 live 校准**：12 个无状态
  源码探针（file_has_import / src_* / layer_wanted）搬入 `SourceScan.h.ct`，
  函数体逐字节不变；发射 C 108240 → 108510（+270：新单元头/原型与 12 个
  跨单元调用）。用户语料 25/25、自举不动点与 seed 两轮不变。
- **SH-126 B2 段②（Driver/SourceScan S10）后的 live 校准**：`layer_wanted`
  改 `match`、内建层文件名改 `g_layer_files[]` 表、shim 名改 `ct_internf`。
  发射 C 108510 → 108526（+16：match 臂与表体，snprintf 拷贝消失）。
  用户语料 25/25、自举不动点与 seed 两轮不变。
- **SH-126 B2 段①（TypeCheck 拆 TypeInfer / TypeInitRewrite）后的 live 校准**：
  TypeOps 去 trait 后，19 个方法 + 19 个 kind helper 与初始化重写按职责搬入
  `TypeInfer.h.ct` / `TypeInitRewrite.h.ct`；上限改走 session 的三个窄查询，
  新单元不复制 cap 镜像。发射 C 108526 → 109087（+561：两个新单元的头/
  原型/跨单元调用与 facade 声明）。用户语料 25/25、自举不动点与 seed 两轮
  不变；切片清单仍为 76。
- **SH-126 B2 段②（TypeInfer kind 分派 S10）后的 live 校准**：`tc_expr_type`
  的 if 链改 NodeKind `match`；发射 C 109087 → 109090（+3）。用户语料 25/25、
  自举不动点与 seed 两轮不变。
- **SH-126 B2 上限镜像修复后的 live 校准**：`TypeInfer`/`TypeInitRewrite`
  改为局部 cap 镜像（`TEXT_LIMIT` / `CAP_LIMIT` / `MAX_INIT_TEXT`），删除
  session 上的三个无参查询；发射 C 109090 → 109075（−15：三个查询函数体与
  调用点）。用户语料 25/25、自举不动点（含 `--ir=on` 逐字节）与 seed 两轮
  不变。
- **SH-126 B2 session 单元整理后的 live 校准**：`TypeCheck.h.ct` 去掉已搬
  函数的注释、无用的 N_* 宏与过期声明（264 → 109 行），注释回填到
  TypeInfer / TypeInitRewrite 的定义上方；函数体不变。发射 C
  109075 → 109048（−27：删掉的宏/原型/查询）。用户语料 25/25、自举不动点
  （含 `--ir=on`）与 seed 两轮不变。
- **SH-126 B3 段①（Stmt parse_stmt 拆分）后的 live 校准**：`parse_stmt`
  859 → 128 行，17 个语句形态各成 `StmtOps` 方法（`ps_*`），分派体只留
  单行形态与声明/表达式尾巴；方法体逐行搬移。发射 C 109048 → 109173
  （+125：17 个方法的 vtable 槽、原型与包装）。用户语料 25/25、自举不动点
  与 seed 两轮不变；切片清单仍为 76。
- **SH-126 B3 段②（TBuilder BuildContext）后的 live 校准**：`TBuilder` 的
  arena / symbols / type 三个协作者收进 `struct BuildContext ctx`，删除
  三个零参全局访问器，`tb_line`/`tb_col` 与四个查询 helper 显式接收 builder。
  发射 C 109173 → 109248（+75：上下文结构与显式参数的调用形态）。用户语料
  25/25、自举不动点与 seed 两轮不变。
- **SH-126 B3 段①（Module 拆 UnitGraph）后的 live 校准**：两张单元图查询
  （传递可达 / 依赖优先序）搬入 `UnitGraph.h.ct`，`Module` 只构造视图并
  调用自由函数。发射 C 109248 → 109511（+263：新单元头/原型/包装与跨单元
  调用）。用户语料 25/25、自举不动点与 seed 两轮（87 .c + 89 .h）不变。
- **SH-126 B3 Symbols 类型组窄入口后的 live 校准**：`SymbolOps` 的 19 个
  类型方法发布为 `sym_type_*` 窄入口（原型 + 转发定义，trait 方法仍是唯一
  实现），62 个直接调用点改走入口。发射 C 110274 → 110350（+76：19 个
  入口的 4 行定义）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与
  seed 两轮（89 .c + 91 .h）不变；切片清单仍为 76。
- **SH-126 B3 Symbols 类型组 S10 后的 live 校准**：五个 `ensure_*_capacity`
  的重复增长代码收成 `sym_rows_ensure`（types/bares/aliases/taliases/
  gtaliases），发射 C 110350 → 110276（-74）。用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（89 .c + 91 .h）不变；切片清单仍为 76。
- **SH-126 B3 Symbols 函数组两段后的 live 校准**：11 个 `sym_fn_*` 入口
  原型/转发定义 +44 行；`fn_ptype`/`fn_pdim`/`fn_pann` 的三份参数行查找收成
  `sym_fn_param_row` −6 行；发射 C 110276 → 110314（+38）。用户语料 1,254
  文件逐字节、25 goldens、自举两轮与 seed 两轮（89 .c + 91 .h）不变；
  切片清单仍为 76。
- **SH-126 B3 Symbols scope 组段①后的 live 校准**：`SymbolOps` 的 30 个
  作用域方法发布为 `sym_scope_*` 窄入口（原型 + 转发定义），500 个直接调用点
  改走入口。发射 C 110314 → 110434（+120：30 个入口的 4 行定义）。用户语料
  1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮（89 .c + 91 .h）不变；
  切片清单仍为 76。
- **SH-126 B3 Symbols scope 组段②后的 live 校准**：六个 name→var 行读取
  收成 `sym_scope_var_row`（helper 6 行 − 六处内联查找），发射 C 净 0
  （110434 → 110434）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与
  seed 两轮（89 .c + 91 .h）不变；切片清单仍为 76。
- **SH-126 B3 Symbols adt 组段①后的 live 校准**：`SymbolOps` 的 27 个
  ADT/trait 方法发布为 `sym_adt_*` 窄入口（原型 + 转发定义），687 个直接
  调用点改走入口。发射 C 110434 → 110542（+108：27 个入口的 4 行定义）。
  用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （89 .c + 91 .h）不变；切片清单仍为 76。
- **SH-126 B3 Symbols adt 组段②后的 live 校准**：三个 trait 派发读取的
  接收者归一（`struct ` 前缀 / 尾部 `*` / intern）收成 `sym_adt_recv_key`，
  发射 C 110542 → 110521（-21）。用户语料 1,254 文件逐字节、25 goldens、
  自举两轮与 seed 两轮（89 .c + 91 .h）不变；切片清单仍为 76。
- **SH-126 B3 Symbols 收尾后的 live 校准**：四组入口落地后 `SymbolOps`
  降为单元内 trait（`pub trait` → `trait`），跨单元只剩 `sym_type_*` /
  `sym_fn_*` / `sym_scope_*` / `sym_adt_*` 四族入口；trait 私有化改变
  vtable 的发射形态，发射 C 110521 → 110615（+94）。用户语料 1,254 文件
  逐字节、25 goldens、自举两轮与 seed 两轮（89 .c + 91 .h）不变；
  切片清单仍为 76。
- **REF-1 W1 P0（R1-1/R1-2）后的 live 校准**：`Module` 拆为 `Program` /
  `UnitTable` / `ImportTable` / `RunOptions` 并各自成单元，`Unit` / `MapTable`
  落 `program/`，构建编排落 `build/`。发射 C 126474 → 127758（+1284：
  拆分类型与四个新单元的声明/头、字段归属注释与 namespace 前缀；用户语料与
  `test/cases` 的发射 C 不变，`01_trait_basic` 与改造前逐字节相同）。
  W1 REV 修复轮把 `ModuleOps` 的 8 个助手方法改为 `static` 自由函数（方法
  58 → 50），发射 C 再 127758 → **127742**（−16：8 个 vtable 槽/方法原型减少，
  仅编译器自身源码；用户语料与 `test/cases` 不变，seed 两轮不变）。
  切片清单仍为 76；`emitter_after` 1655 不变。
- **v1-PH-2 S8b（源码狗粮化）后的 live 校准**：每个片按实际发射 C 行数推进头部的
  `emitted_after` live pin；PH-88 的历史数字不动。
  - D1 `runtime/arena` 方法化：`Arena.c` 的两个池增长 helper 进 `ArenaOps`，发射 C
    88919 → 88923（+4：两条方法签名/调用形状）。
  - D1 `tool/` 方法化：`Diag` 的告警表增长器与 `Pkg` 的 17 个文本/池 helper 进
    `DiagStore` / `PkgOps`，发射 C 88923 → 88977（+54：方法签名、调用形状与
    `PkgOps` vtable 增长）；`Pkg` 仅余 3 个变参 builder 自由函数（真 trait 方法
    不能变参）。
  - D1 `frontend/sym` 方法化：`symbols_grow` 进 `SymbolOps`，发射 C
    88977 → 88979（+2：一条方法签名/调用形状）。
  - D2 `tool/sh` 容器化：run-scoped path pool 的 `char **` + count + capacity
    三件套改一个 `Vec<char *>`，发射 C 88979 → 89453（+474：内建 `Vec` 实例
    `Vec.c` 进入产物；编译器自身第一次使用容器）。
  - D5 `runtime/text` 错误路径：Intern 的插入/增长入口改 `Result`（`grow()?`
    传播、`errdefer` 释放半成品块），公共 `ct_intern*` 保持 NULL 契约；发射 C
    89453 → 90663（+1210：内建 `Result` 实例 `Result.c` 进入产物，Intern 内部
    错误路径改 Result）。
  - D2 `tool/pkg` 容器化：`Pkg.owned` 的 `char **` + count + capacity 三件套
    改 `Vec<char *>`，发射 C 90663 → 90652（-11：注册表增长代码收进容器）。
- **v1-PH-2 S8 S8r2（单文件默认 LIR）后的 live 校准**：`Emitter.h.ct` 仍为
  9872 行（本轮只改 `Lower` / `Driver` / `Verifier` / `TIR`，未动发射器）；
  发射 C 91182 → 91573（+391：LIR 默认切换、保守回退与 TIR 静默校验的宿主
  代码）。切片清单仍为 76，82 语料与自举 C 树逐字节相同。
- **v1-PH-2 S8 剩余子集 D6（EmitExpr）后的 live 校准**：`Emitter.h.ct`
  9978 → 9872 行（-106：D6 的 6 个无 kind 依赖 helper 纯搬到新单元
  `backend/emit/EmitExpr.h.ct`），发射 C 91006 → 91182（+176：新增单元与
  vtable/初始化形状；82 语料与自举 C 树逐字节相同）。切片清单仍为 76。
- **v1-PH-2 S8 剩余子集 D5（EmitDecl）后的 live 校准**：`Emitter.h.ct`
  10358 → 9978 行（-380：D5 的 13 个方法 + 3 个自由函数纯搬到新单元
  `backend/emit/EmitDecl.h.ct`），发射 C 90830 → 91006（+176：新增单元与
  vtable/初始化形状；82 语料与自举 C 树逐字节相同）。切片清单仍为 76。
- **v1-PH-2 S8 剩余子集（外壳 LModule 第一步 + D4）后的 live 校准**：
  `Emitter.h.ct` 11085 → 10358 行（-727：D4 的 10 个写者方法纯搬移到新单元
  `backend/emit/EmitHeader.type.ct`；同片先把 `g_shell_u` / `g_shell_header` 移入
  `LModulePlan`、`g_shell_emit_state` 移入 `struct Emitter`，不增删方法），
  发射 C 90652 → 90830（+178：新增 EmitHeader 单元与它的 vtable/初始化形状；
  82 语料与自举 C 树逐字节相同）。切片清单仍为 76（D4 搬的是外壳方法，不是
  `em_*` kind 切片）。
- **v1-PH-2 S8 尾（D6 + D5 + 外壳 EmitShell）后的 live 校准**：`Emitter.h.ct`
  9872 → 1545 行（-8327：D6 的五个分发器与 147 个 `em_*` / `sb_*` /
  `match_*` 自由函数搬入 `EmitExpr.h.ct`；D5 的 `emit_type_decl` /
  `emit_impls` 与 27 个胶水函数搬入 `EmitDecl.h.ct`；`write_unit_header(_body)` /
  `emit_unit_body` 与 28 个外壳函数搬入新单元 `EmitShell.h.ct`），发射 C
  91573 → 91853（+280：三个编写单元的 head / 前置声明、vtable 与单元边界；
  82 语料与自举 C 树逐字节相同，seed 两轮逐字节）。切片清单仍为 76
  （34/26/6/8/2），判别式仍各读 1 次，现分布在 `EmitExpr.h.ct`
  （expr / node / inline / field）与 `EmitDecl.h.ct`（decl）。
- **v1-PH-2 S7-c（REQ-MEM-2 写入摘要）后的 live 校准**：`Emitter.h.ct` 仍为
  11065 行；新增 `frontend/parse/Mem2Writes.h.ct` 一个单元，发射 C 87080 → 87839
  （+759：定义出口的直接写扫描、一层组合与调用点判定）。发射器与切片清单不变。
- **v1-PH-2 S6（泛型 ADT）后的 live 校准**：`Emitter.h.ct` 10944 → 11065 行
  （+109：ADT 模板行不发射、实例布局走同一个 `emit_adt_layout_body`、实例按需
  预发射与 `adt_row_for_emit` 的模板→实例映射），发射 C 86371 → 86930
  （+552：模板/实例注册、嵌套实例解析与泛型 impl 的 `self` 类型；`--ir=on`
  与 AST 路径逐字节相同）。切片清单仍为 76；实例表随 `CAP_LIMIT` 增长。
- **v1-PH-2 S6b（按 unit 遮蔽内置 Option/Result）后的 live 校准**：发射 C
  86930 → 87080（+150：模板行按 unit 解析、`StructInst`/`StructImpl` 的
  `tmpl_row` 身份、阴影实例的 `ct_adt_*` 编码与 `?` 的内置判定，以及不遮蔽
  模板的 build-wide 兼容回退；`Emitter.h.ct` 行数不变，切片清单仍为 76）。
- **v1-PH-2 S5（ADT 模式 B：or / 守卫）后的 live 校准**：`Emitter.h.ct`
  10525 → 10944 行（+419：or-pattern 的 DNF 条件组、按组选绑定访问器、
  守卫 arm 的 flag 形状与 `emit_match_arm_ext`），发射 C 85158 → 86371
  （+1213：模式解析的 DNF/守卫、TIR `guard` 行与 LIR 回退检查；or/守卫的
  LIR 打印按 per-function fallback 回到 AST body seam，产物逐字节相同）。
  切片清单仍为 76；`io_names` 由 1024 提到 2048（S5 新增约 28 个 callee）。
- **v1-PH-2 S4（ADT 模式 A）后的 live 校准**：`Emitter.h.ct` 10467 → 10525 行
  （+58：arm 条件串与绑定访问路径的发射、非 ADT 主语的 `__ct_matchN` 声明、
  `emit_arm_conds` helper），发射 C 84025 → 85158（+1133：模式条件/路径的
  解析、检查与 AST/TIR/LIR 三处透传代码）。切片清单仍为 76，判别式仍各读 1 次；
  旧语料生成 C 与基线逐字节相同。
- **v1-PH-2 S3（D-029 函子签名糖）后的 live 校准**：`Emitter.h.ct` 10467 → 10467 行
  （发射器未改；糖在类型解析/声明检查与 LIR 打印层，见 `ExprTypeParse.h.ct`、
  `ExprStaticType.h.ct`、`Lower.h.ct`），发射 C 83529 → 84025（+496：新增解析、
  签名检查与诊断代码）。切片清单仍为 76；旧语料 314 个可编译源文件的生成 C 与
  基线逐字节相同（D-029 §11）。
- **v1-PH-2 S2（D-028 下标协议）后的 live 校准**：`Emitter.h.ct` 10414 → 10467 行
  （+53：重载方法的 `$<enc(key)>` 符号后缀与 body seam 键，解析/类型匹配在
  `frontend/parse/ExprSubscript.h.ct`、`ExprTypeText.h.ct`），发射 C 82754 → 83529
  （+775：新增匹配/候选/诊断代码与 `Node.suffix` 行，生成物只对新语法变化；旧语料
  由 66 文件逐字节与 p52 夹具复核）。切片清单仍为 76。
- **v1-PH-1 S1（SH-94，纯搬移）后的 live 校准**：`Emitter.h.ct` 11257 → 11062 行
  （-195：`EmitterQuery` 11 个只读查询函数与 `EmitterMapText` 6 个 map recipe
  文本/可重复性函数整段搬出；函数体逐字节不变），发射 C 56610 → 57158（+548：
  新增两个单元的头/前置声明与搬移后的单元边界，行为由 70 语料逐字节与 25/25
  goldens 复核）。切片清单仍为 76，判别式仍各读 1 次。
- **v1-PH-1 S1 方法级拆分（SH-94，纯搬移）后的 live 校准**：`Emitter.h.ct`
  11062 → 10740 行（-322：`EmitterCore` 抽出 `struct Emitter` 与 `EmitOps`
  声明，`EmitterTry` 搬出 4 个 postfix `?` 方法；函数体逐字节不变），发射 C
  57158 → 57769（+611：四个 Core 与三个方法子单元的头/前置声明和单元边界；
  Expr/Stmt 的方法组同批）。切片清单仍为 76，判别式仍各读 1 次。方法与布局见
  [sh94-m1-core-layout](../design/sh94-m1-core-layout.md)。
- **v1-PH-2 S1b-S1（TIR typed shadow）后的 live 校准**：`Emitter.h.ct` 不变
  （10317），发射 C 68663 → 73692 行（+5029：`backend/tir/TModule`、
  `backend/tir/TBuilder`、`backend/verify/Verifier` 三个新单元的 `.c`/`.h`，
  外加每个既有单元头部的三行前向声明；TIR 默认关闭，用户语料生成物逐字节
  不变）。切片清单仍为 76，判别式仍各读 1 次。
- **v1-PH-2 S1b-S2c（LIR 全覆盖）后的 live 校准**：`Emitter.h.ct` 10376 → 10414
  （+38：impl 方法体与 plain-struct inherent 方法体的发射缝，hook 签名加
  `stmts` 模式），发射 C 79794 → 82754（+2960：TIR 的 ADT/结构体表，LIR 的
  match / 闭包 / `?` / 语句头提升 / 切片 / 字符串句柄 / switch / do-while /
  清理，V5/V6/V9 与 `bodies printed` 计数）。切片清单仍为 76，判别式仍各读
  1 次；语料 78/78 unit、295/295 函数体由 LIR 打印且逐字节，自举 72/72
  unit、1473 个函数体由 LIR 打印且整棵树逐字节。
- **v1-PH-2 S1b-S2b（LIR 发射缝）后的 live 校准**：`Emitter.h.ct` 10323 → 10376
  （+53：函数体 seam 的 hook 与 `ct_emit_ntmp`），发射 C 77933 → 79794
  （+1861：`backend/lir/Lower` 的 seam、方法/虚派发、数组 vptr 环、`foreach` /
    `loop` / 容器初值等行），76 切片与 34/26/6/8/2 不变；
  语料 78/78 逐字节、自举 65 个 `.c` unit 逐字节、seed 两轮由 gate 13 复核。
- **v1-PH-2 S1b-S2（LIR 子集）后的 live 校准**：`Emitter.h.ct` 10317 → 10323
  （+6：跳过 TIR 的 metadata defer 副本、`node_mentions` 不把它当作发射体），
  发射 C 73692 → 77933 行（+4241：`backend/lir/LModule`、`backend/lir/Lower`
  两个新单元的 `.c`/`.h`，外加每个既有单元头部的两行前向声明；LIR 默认关闭，
  用户语料生成物逐字节不变）。切片清单仍为 76，判别式仍各读 1 次。
- **LANG-29 S4/B4（v1-PH-1 S2b）后的 live 校准**：`Emitter.h.ct` 11173 → 11257 行
  （+84：`map binding` 的 aux 12 recipe 展开、pair 键归一、候选歧义诊断与
  `--emit-map` registry 跳过），发射 C 56258 → 56610（+352：同一代码的生成物）。
  切片清单仍为 76，判别式仍各读 1 次；本次没有新增 kind 分支。
- **LANG-29 S4/B5（v1-PH-1 S2b）后的 live 校准**：`Emitter.h.ct` 11086 → 11173 行
  （+87：表达式 `match` 的 statement-expression 发射、`emit_match_arm` 的通配位
  位测试与 `sb_assign` 的结果临时量类型回落），发射 C 55475 → 56258（+783：同一
  代码的生成物）。切片清单仍为 76，判别式仍各读 1 次；本次没有新增 kind 分支。
- **LANG-29 S3/B2（v1-PH-1 S2b）后的 live 校准**：`Emitter.h.ct` 11003 → 11086 行
  （+83：ADT 固有 impl 的方法体发射、`match(self)` 的值解引用、方法调用与 pub
  原型的 ADT 回落），发射 C 55384 → 55475（+91：同一代码的生成物）。切片清单仍为
  76，判别式仍各读 1 次；本次没有新增 kind 分支。
- **LANG-29 S2/B3（v1-PH-1 S2b）后的 live 校准**：`Emitter.h.ct` 10701 → 11003 行
  （+318：ADT payload 的 owning 判定、`sb` 作用域/参数/返回的通用 retain-release、
  按 variant 发射的 `T_retain`/`T_release` 与构造/绑定插入点），发射 C 55045 →
  55384（+339：同一代码的生成物，外加内建层调用点不变）。切片清单仍为 76，
  判别式仍各读 1 次；本次没有新增 kind 分支。
- **LANG-29 S1/B1（v1-PH-1 S2b）后的 live 校准**：`Emitter.h.ct` 10446 → 10701 行
  （+255：ADT payload 布局闭合校验、按拓扑序防环/深度上限的实例壳预发射，及其
  单测注释），发射 C 54792 → 55045（+253：同一代码的生成物）。切片清单仍为 76，
  判别式仍各读 1 次；本次没有新增 kind 分支。
- `Emitter.h.ct`：8876 → 10415 行（**+1539，+17.3%**）。S88c 的增量来自 76 个
  函数头/参数/`(void)` 行与切片注释；后续阶段（SH-117、SH-118、v1-PH-0 S0.5、
  LANG-26）在同一文件继续增长，分支体本身逐字搬移（见 §3 的等价证据）。
- 每个判别函数的 `nodes[n].kind` 读数从 29/34/6/13/2 次降为 **各 1 次**；
  切片体内同结点 kind 的读取改为使用传入值 `nk`（`p88_emit` 逐个核对）。

## 2 编译/运行开销

| 指标 | 控制组 | 实验组 | 变化 |
| --- | --- | --- | --- |
| `ct-ast build --emit-c` 墙钟（5 次中位，同一台机） | 0.74 s | 0.76 s | +2.7%（噪声内） |
| `cc -Wall -Wextra -std=c99` 全产物（27 个 `.c`，5 次中位） | 0.62 s | 0.62 s | 0 |
| 发射 C 总行数（本版 ct-ast 对两棵树 `--emit-c`；实验组为 v0.88.1 复测） | 48,223 | 48,870 | +647（+1.34%） |
| 编译告警（`-Wall -Wextra -std=c99`） | 0 | 0 | 0 |
| 自举不动点 | 2 轮一致 | 2/3 轮一致 | — |

测量方法：同一目录、`TMPDIR` 私有、取 5 次 wall time 的中位数；`--emit-c` 只
计编译器自身时间，不含 `cc`。发射 C 行数用**同一版 ct-ast** 分别对基线树
（`git archive 47a8f786`）与当前树发射，隔离源码差异。

## 3 等价证据（D-017 A1）

- **第 1 层（测试语料）**：66 个语料（`test/cases/*.ct` + `examples/*/*.ct`）
  banner 归一后逐字节一致（`p88_emit` 第 3 项；清单
  [test/probes/p85_corpus_sha.tsv](../../test/probes/p85_corpus_sha.tsv)）。
- **诊断**：344 条负例 `exit + stderr sha256` 与
  [p86_error_diags.tsv](../../test/probes/p86_error_diags.tsv) 逐条一致
  （`p86_errors` 23/0；S1a-0 C1 把 `generic_too_many` 从负例改为增长正例，减 1）。
- **自举不动点**：`CT_FIXPOINT_ROUNDS=2` 与 `=3` 均逐字节一致（原始输出见 §5）。
- **第 2 层（编译器自身产物）**：允许差异；以不动点 + ASan + 行为测试验收。

## 4 sharp edge

| # | 坑 | 证据/后果 | 处置 |
| --- | --- | --- | --- |
| 1 | **不同 callee 名上限 512**：`Expr` 的 `io_names[512]` 记录全程序直接调用的源名，76 个切片把 ct-ast 自己的树推过上限（`too many distinct calls`，落在 `Pkg.h.ct`） | `ct-ast` 编译自己失败，自举链断 | 容量按 v0-PH-88 提到 1024（`io_names`/`io_owner`/`io_known`/`io_line` 与检查式），**只在 ct-ast 内部**；诊断文本不变，只是触发点后移 |
| 2 | 宏不跨单元：`io_names` 的维度写进 `Expr.h`，`#define` 只进 `Expr.c` | 用 `MAX_IO_CALLS` 宏时生成 C 报 `undeclared identifier` | 维度写死字面量 1024，检查式同数；注释说明原因 |
| 3 | `MAX_FUNCS` 曾是整程序顶层函数预算（512）；76 个新 free function 后 425 → 501 | 再切一批（>11 个函数）会撞顶 | SH-109 已把该表动态化（初值 512、安全阀 `MAX_FUNCS_MAX` 65536）；C2n-2 在同一单元只新增 `ct_internf` 这 1 个顶层 helper，表按需增长，不再是硬顶。历史 501/512 数字保留作对照 |
| 4 | `emit_node` 的 `N_DECL` 前处理**不返回**：它处理完后落回表达式语句支（`N_DECL` 也在该支的条件里） | 直接搬成函数会把原本的 fall-through 变成"已处理"，语义改变 | 该切片用三态：返回 `2` = 继续判别，其余返回值原样透传；判别处 `if (r != 2) return r;`。这是唯一一个 fall-through 支（脚本与探针均核对） |
| 5 | 方法体里的 `self` 在发射 C 中拼作 `_self`；切片是自由函数，`self` 是普通参数 | 如果切片签名写成方法会撞 `MAX_METHODS` 且改 vtable | 自由函数 + 显式 `struct Emitter *self` 参数；ABI/命名契约不变 |
| 6 | `String` 拼接/可增长 buffer **在本切片不适用** | 发射器是流式的：`self->out` 是 `FILE *`，逐 token `fputs/fprintf`，没有"先拼整行再写"的路径；剩余固定缓冲都受 `MAX_TEXT`=160 与 `header_guard(cap)` 的契约约束 | 不改：引入 `lib/std` 的 `String` 会给引导编译器增加一次分配器依赖与第二份 String 实现，收益为零（R88-3 的"必要时局部保留 buffer"）；登记为未覆盖项，供 M1/v1.1 复核 |
| 7 | **错误路径 `?`/errdefer 不适用**：L2 引导链不下降 v0-PH-40/v0-PH-44（v0-PH-86 battle A，REVIEW 已签），写进 ct-ast 源码会被原样发射成非法 C | 本切片保留原有 `return -1`/`fail_from`；没有可挂的 `?`/errdefer | 按 v0-PH-86 口径不改；与字面 `match` 同承接到 `v1-PH-0` |
| 8 | `-Wunused-variable`：切片里为了承接原函数顶部局部量（`c`/`op`/`m`）补声明，但有的分支只在嵌套作用域声明同名变量 | 首轮出现 1 条 unused 告警 | 切片内补 `(void)name;`；最终零告警 |

## 5 原始输出

```console
$ CT_FIXPOINT_ROUNDS=2 bash selfhost/check-ast.sh --fixpoint-only .temp/ct-ast
fixpoint: 2 rounds byte-identical
$ CT_FIXPOINT_ROUNDS=3 bash selfhost/check-ast.sh --fixpoint-only .temp/ct-ast
fixpoint: 3 rounds byte-identical
$ bash test/ast/p88_emit.sh .temp/ct-ast
  p88emit: slices=76
  p88emit: missing-arm negative is red
  p88emit: 66 corpus files are byte-identical
p88emit: 3 passed, 0 failed
$ bash selfhost/check-ast.sh          # 日常 2 轮
... self-compile (fixpoint: 2 rounds byte-identical) ...
```

## 6 与 v0-PH-85 spike 对照

v0-PH-85 的单切片 spike 是词法器 `next`（391 → 425 行，+8.7%；发射 C +42 行；
`--emit-c` 1053 → 994 ms，噪声内；零告警）。v0-PH-88 是**按 kind 切片**的另一种
形状：函数数增加更多（+76），行数 +5.6%，发射 C +0.88%，时间不变，零告警。
两者的共同结论一致：**切片本身不带来可测的运行时/构建开销**；差别在判据：
spike 只切一个方法，v0-PH-88 切 5 个判别函数并新增了"漏一个 kind 就掉切片"的清单
约束（`p88_emit` 的变异自测）。

## 7 未覆盖 / 遗留

1. 字面 `match` 未写进 ct-ast：L2 引导链不实现 v0-PH-84（证据
   [battle/p88-emit-match](../../battle/p88-emit-match/verdict.md)）；承接目标为
   **v1.0 seed cutover（`v1-PH-0`）**，届时把 76 个切片机械改成「一 kind 一臂，
   共用体调同一 helper」（v0-PH-84 无 or 模式）。
2. `String`/可增长 buffer 见 §4 第 6 条：判定不适用，未改。
3. `MAX_FUNCS` 已按 SH-109 动态化（初值 512 / 安全阀 65536），历史余量 11（501/512）
   不再是硬顶；C2n-2 的 `ct_internf` 是唯一新增的顶层 helper，容量按需增长。
- **LANG-31 / Q-12（常量键折叠，v1-PH-2 S8a）后的 live 校准**：
  `frontend/parse/ExprSubscript.h.ct` 新增常量键识别 / 字段优先 / 歧义与未知字段诊断，
  `ExprCore.h.ct` 增一条 trait 方法，`Expr.h.ct` 在下标分支接入；`Emitter.h.ct` 行数不变
  （1594），发射 C 97845 → 98065（+220：识别 helper、候选表与两条诊断文案）。
  82 语料与自举 C 树的语义不变（语料 pin 只新增 `examples/70_const_key_fold` 一行），
  seed 两轮逐字节。
- **SH-123-S1b（D3 `Pkg` kind 借用文本，2026-11-29）后的 live 校准**：
  `index_row_check` 的 `kind` 出参由 `char *` + `size_t` 改为 `const char **`，7 处
  `snprintf(kind, kcap, "%s", "…")` 改直接借用字面量；`Pkg.h.ct` 18+/17−（+1），
  发射 C 98,785 → **98,787**（+2：两个调用点新增加 `kind = ""` 初始化；7 处改写净 0 行）。
  `Emitter.h.ct` 行数不变（1,594），76 切片不变；82 语料与自举 C 树语义不变，seed 两轮逐字节。
- **SH-94-S2a（未使用 / 重复的 cap 镜像清零，2026-11-29）后的 live 校准**：
  `frontend/sym/Limits.h.ct` 仍是唯一取值处；本轮把 6 个只在单元内定义的
  `MAX_*` 补进权威，删掉 unit 内从未引用的镜像与同单元重复定义共 149 条
  `#define`（125 条首轮 + 24 条仅注释死镜像；权威 50 → 52 caps，镜像 258 → 109），
  并删掉失去所指的 `cap mirrors` 注释。`Emitter.h.ct` 1,594 → **1,587**，发射 C
  98,787 → **98,638**（只少源内宏行，语义不变；补进权威的 6 条不进入发射闭包）。
  `tools/limits_sync.py --check` 增死镜像 / 重复镜像 / 带行尾注释镜像三类判据
  与 selftest 负例；76 切片、82 语料与自举 C 树语义不变，seed 两轮逐字节。

- **SH-123-S1c2（trait 方法参数行块，2026-11-29）后的 live 校准**：
  `MethodSig` 的 `ptype` / `pann` 两条并行数组改为 `struct MethParam { type; ann }`
  的 `Vec` 行块（`MethodSig.pset`），53 + 25 个引用站点改走
  `type_at` / `ann_at` / `set_param` / `has_params`；`ensure_meth_param_capacity`
  的两处 `realloc` 归零，全仓 `realloc(` 87 → **85**，`calloc(` 52 → 53
  （每个参数行块一个 `MethParamSet`），`snprintf(` 285 不变。发射 C
  98,638 → **99,149** 行（仅 .c：3 个访问器、`Vec<struct MethParam>` 特化与泛型
  实例的逐行复制；`Emitter.h.ct` 行数不变）。`Symbols.c` 的 120 列 code 计数
  76 → **73**、`Parser.c` 370 → **369**、全部生成 C 2,955 → **2,951**；
  语法、诊断与用户语料生成 C 不变，seed 两轮逐字节。

- **LANG-35 F1（模板原始字节写出，2026-11-29）后的 live 校准**：
  `frontend/parse/Expr.h.ct` 的模板展开不再合成 `.print()`，改为
  `ct_str_emit_raw(newline, len, ptr)`：字面段长度用 `(int)(sizeof("…") - 1)`，
  `Str` / `String` 占位段取 `.len` / `.ptr`，`println` 的换行走内核的 newline 位。
  新增 `tmpl_str_node` / `tmpl_seg_len` / `tmpl_member` / `tmpl_raw_call` /
  `tmpl_placeholder_raw` 与 `tmpl_flush_newline`，删除 `tmpl_seg_node` /
  `tmpl_view_print`；`lib/core/Str.shim.h` 新增薄适配器 `ct_str_emit_raw`
  （常量 `"%.*s"`，数据不进格式串；`vfprintf` 仍只 1 处）。发射 C
  101,276 → **101,378**（+102：五个新 helper 的方法体与模板调用形状）；
  `Emitter.h.ct` 行数不变，76 切片不变；语料/自举生成 C 只在模板与 shim
  上变化，seed 两轮逐字节。

- **LANG-35 F9（模板 shim 依赖登记，2026-11-29）后的 live 校准**：
  `frontend/parse/Expr.h.ct` 的 `tmpl_raw_call` 在合成
  `ct_str_emit_raw(newline, len, ptr)` 时置 `builtin_map_used`，与映射调用同一
  登记：内置字符串映射单元 `CharStr.m.ct` 的 C base 就是 `Str.shim.h`，登记后
  产物带上 `#include "Str.shim.h"` 与 core `-I`，纯字面 / 纯标量 / `char *`
  模板的 `ct build` 因此能过 cc。发射 C 101,378 → **101,379**（+1：一行登记
  语句；注释不发射）；`Emitter.h.ct` 行数不变（1,587），76 切片不变；82 语料
  无模板字面量，生成 C 不变，seed 两轮逐字节。

- **LANG-37 + LANG-38（`.format()` 唯一入口 + `Str.concat` 命名退场，2026-11-30）
  后的 live 校准**：`Expr.h.ct` 新增 `.format()` 载体、`tmpl_fmt_item` /
  `tmpl_alloc_call` 与 `TMPL_FMT_*` 标签，`print` / `println` 的模板触发与
  raw 初始化器 D035-3b 扫描退役；`EmitExpr.h.ct` 新增 `emit_format`（GNU
  statement expression：`ct_str_alloc` + `ct_str_append*`），`EmitHoist` /
  `ExprStaticType` / `TypeCheck` / `Lower` 各加一条 `.format()` 分支与
  `has_stmt_expr` AST-body 回退；`lib/core/Str.shim.h` 新增 append / write /
  stdout / stderr 内核；`lib/core/String.h.ct` 增 `Str.concat` / `String.concat`
  / `print_to` / `println_to`，删 `str_dup` / `str_dup_len` / `str_concat`。
  发射 C 101,379 → **102,138**（+759：新 helper、shim 与 String 单元方法体；
  两个发射点把生成的 `str_dup_len(` 改为 `ct_str_alloc(`）；`Emitter.h.ct`
  行数不变，76 切片不变（`emit_format` 不在 `em_*` 切片清单）。`p85` 语料
  重钉：37 个使用 `String` 的 examples 逐字节变化（`str_dup_len` → `ct_str_alloc`
  与 String 单元方法体），其余不变；seed 两轮逐字节。

- **LANG-39（尾随 defer 的 `$` 别名按声明类型注册，2026-11-30）后的 live
  校准**：`frontend/parse/StmtDefer.h.ct` 的 `parse_trailing_defer` 在 parse
  块前 push 一个临时作用域，把 `$` 以声明变量的类型（并复制数组/切片/视图
  等类型形态位）登记进符号表，块解析结束后 pop；块解析期的 `N_MCALL` trait
  解析因此与直接写变量名一致（`$` 的 `N_VAR` 仍由 `trailing_alias` 改写为
  声明名，TIR/发射端不变）。发射 C 102,138 → **102,164**（+26：临时作用域
  的 push/declare/pop 与类型形态位复制；注释不发射）；`Emitter.h.ct` 行数
  不变，76 切片不变；标量 `$`（int/long/`_Bool`/`bool`/`char *`）与
  `examples/43_errdefer` 的生成 C 逐字节不变，seed 两轮逐字节。

- **LANG-40（实参位 `String` / 字面量 -> `Str` 零拷贝视图，2026-11-30）后的
  live 校准**：`frontend/parse/Expr.h.ct` 新增 `strview_rewrite` /
  `strview_place` / `strview_type_is`，普通函数、有界模板、trait 与静态
  recipe 四条实参走查在 `argtype_check(_static)` 前按期望类型绑定：字面量
  复用 `lit_coerce`，`String` place 合成用户本来要写的 `as_str()`
  （`N_MCALL aux=9`，`ct_str_view(ptr,len)` 零拷贝）。发射 C 102,164 →
  **102,352**（+188：三个 helper 的方法体与四处调用点；注释不发射）；
  `Emitter.h.ct` 行数不变，76 切片不变；语料与自举的实参 walk 形状不变，
  seed 两轮逐字节。

- **SH-126 B4 Module::build_main 拆分后的 live 校准**：`Module::build_main`
  1191 → 32 行，per-run 行收进 `struct BuildRun`，按职责拆 8 个 `br_*`
  阶段（选项 / 复位 / 内置层 / 载入 / `--lib` / cache / 发射 / 链接）。
  发射 C 110699 → 111062（+363：上下文类型、8 个方法签名与分派；只改
  编译器自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与
  seed 两轮（89 .c + 91 .h）不变；`Emitter.h.ct` 仍 1611，切片清单仍为 76。

- **SH-126 B4 Module S10（重复块单一实现）后的 live 校准**：
  `br_copy_shim`（`--lib` / 普通构建两份 shim 拷贝）、`br_ar_objects`
  （ar 确定性/回退两份对象列表）、`br_status_code`（三处
  `128 + (st & 0x7f)`）各收成一处；发射 C 111062 → 111021（-41）。
  用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮不变；
  `Emitter.h.ct` 仍 1611，切片清单仍为 76。

- **SH-126 B4 Lower 行表（并行数组 -> 行记录 + Vec）后的 live 校准**：
  `struct Lower` 的八组定长并行数组收成 6 个行记录 + `Vec`（`ct_hoist_ref`
  / `ct_hoist_slot` / `ct_into_slot` / `ct_own_local` / `ct_param_own` /
  `ct_closure_binding`），清理序列改用 `Vec<int>`，到 64/256 的静默拒绝删除。
  发射 C 111021 → 113672（+2651：每个单元的类型前向声明 +12 行，`Lower.c`
  的行记录与向量实现；只改编译器自身源码）。用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（89 .c + 91 .h）不变；
  `Emitter.h.ct` 仍 1611，切片清单仍为 76。

- **SH-126 B4 Lower 会话化（g_lower -> LowerSession）后的 live 校准**：
  `struct Lower` 更名 `struct LowerSession` 并移入新单元
  `backend/lir/LowerSession.type.ct`；行表退到私有表指针后，LModule 持有
  `void *lower`，build 与发射缝从同一模块取回会话。发射 C 113672 → 114613
  （+941：新单元的会话/行表访问函数与 LModule 字段；只改编译器自身源码）。
  用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （90 .c + 92 .h）不变；`Emitter.h.ct` 仍 1611，切片清单仍为 76。

- **SH-126 B4 EmitExpr g_sb 窄入口后的 live 校准**：所有权记账状态
  `g_sb` 改为 EmitExpr 单元私有，Shell / Decl / Host 共 18 处直接读写
  改走 `sb_begin` / `sb_clear` / `sb_reset`（`EmitHeader` 不再命名状态）。
  发射 C 114613 → 114622（+9：三个入口函数 − Emitter 初始化两行）；
  `Emitter.h.ct` 1611 → 1610。用户语料 1,254 文件逐字节、25 goldens、
  自举两轮与 seed 两轮（90 .c + 92 .h）不变；切片清单仍为 76。
  OwnershipPlanner 本体（把决策与发射分开）未做，next window 承接。

- **SH-126 B4 closure 绑定上限镜像修正后的 live 校准**：`lw_closure_register`
  保留 emitter 的 64 绑定硬上限（AST 回退报同一条诊断），行表本身仍为
  `Vec`。发射 C 114622 → 114625（+3）。用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（90 .c + 92 .h）不变。

- **SH-126 B4 LowerTypes 拆分后的 live 校准**：类型 / 拼写 / 结构查询
  （43 个 `pub` + 5 个私有）搬入 `backend/lir/LowerTypes.type.ct`，宿主
  `Lower.h.ct` 6,809 → 5,749 行，跨单元调用改为命名空间限定。发射 C
  114625 → 114960（+335：新单元的函数体与前向声明；只改编译器自身源码）。
  用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （91 .c + 93 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍为 76。

- **SH-126 B4 LowerTypes S10（行表化）后的 live 校准**：容器前缀与
  String/U16String owning 类型改为 C 透传行表 + 查询函数，去掉两组重复
  拼写。发射 C 114960 → 115177（+217：两张行表与两个查询函数；只改
  编译器自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与
  seed 两轮（91 .c + 93 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 CleanupPlanner 拆分后的 live 校准**：清理集合规划（scope 链、
  active 过滤、defer/delete 实体化、loop/break 目标栈）搬入
  `backend/lir/CleanupPlanner.type.ct`，会话增加三个递归缝回调。发射 C
  115177 → 115528（+351：新单元函数体 + 两个包装；只改编译器自身源码）。
  用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （92 .c + 94 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 CleanupPlanner S10（链向量化）后的 live 校准**：scope 链由
  调用方 `int chain[LX_MAX_CHAIN]` 换成 `Vec<int>`，删除 256 上限与四个
  调用方的栈数组。发射 C 115528 → 115572（+44：向量推送/取值与释放；
  只改编译器自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮
  与 seed 两轮（92 .c + 94 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 LowerExpr 拆分后的 live 校准**：表达式半边（kind 分派、
  actual/closure 参数、语句头 hoist 扫描、条件行写入）搬入
  `backend/lir/LowerExpr.type.ct`。发射 C 115572 → 115981（+409：新单元函数体；
  只改编译器自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与
  seed 两轮（93 .c + 95 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 LowerExpr S10（条件文本对象化）后的 live 校准**：match 条件
  文本由三个裸局部 + `lw_conds_put` 换成一个 `ct_cond_text` 值对象与四个
  入口。发射 C 115981 → 116085（+104：对象与入口函数；只改编译器自身源码）。
  用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （93 .c + 95 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 LowerStmt 拆分后的 live 校准**：语句分派、17 个语句片、块
  helper、语句头 hoist 与 match arm 块搬入 `backend/lir/LowerStmt.type.ct`；
  Lower 五单元（Session / Types / CleanupPlanner / Expr / Stmt）到齐，
  宿主 `Lower.h.ct` 2,848 行。发射 C 116085 → 116484（+399：新单元函数体；
  只改编译器自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与
  seed 两轮（94 .c + 96 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 LowerStmt S10（intern 化）后的 live 校准**：vptr 类型/接收者
  拼写改 `ct_internf` / `ct_intern_len`，去掉 512/1024 三个固定缓冲区。
  发射 C 116484 → 116482（-2：三处 snprintf 与缓冲声明消失；只改编译器
  自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （94 .c + 96 .h）不变；`Emitter.h.ct` 仍 1610，切片清单仍 76。

- **SH-126 B4 OwnershipPlanner 拆分后的 live 校准**：所有权状态与 61 个
  `sb_*` / 类型拼写 helper 搬入 `semantics/OwnershipPlanner.type.ct`；
  `EmitExpr` 只留打印路径。`Emitter.h.ct` 1610 → 1611（新增一行 planner
  import，p88 的 emitter 行数按该文件计）；发射 C 116482 → 116840
  （+358：新单元函数体；只改编译器自身源码）。用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（95 .c + 97 .h）不变；切片清单仍 76。

- **SH-126 B4 OwnershipPlanner S10（行表化）后的 live 校准**：标量类型与
  容器生命周期前缀改为 C 透传行表 + 查询，去掉 12 条长度比较与 4 条前缀
  比较。发射 C 116840 → 116830（-10：行表与循环替代逐条比较；只改编译器
  自身源码）。用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （95 .c + 97 .h）不变；`Emitter.h.ct` 仍 1611，切片清单仍 76。

- **SH-126 B4 搬迁后死 import 清理的 live 校准**：五个后端单元删掉 12 行
  只被搬走函数使用的 frontend import；`sh128` 的 backend→frontend 预算
  187 → 175（budget 178）。发射 C 116830 → 116820（-10：多余的 include/
  前向声明）。用户语料 1,254 文件逐字节、25 goldens、自举两轮不变。

- **SH-126 B4 Lower kind view（S10 前置，TStmtKind/TExprKind）后的 live
  校准**：`TModuleTypes.h.ct` 新增两个 `pub enum`（枚举 tag 视图，
  与 `TS_*`/`TK_*` 编号逐值对应，`tools/lower_kind_check.py` 机械钉住）。
  只改编译器自身源码，发射 C 116820 → 116821（+1：新增枚举的 C 类型
  声明）；用户语料 1,254 文件逐字节、25 goldens、自举两轮与 seed 两轮
  （95 .c + 97 .h）不变。

- **SH-126 B4 Lower `switch` → `match`（S10）后的 live 校准**：
  `lw_one_stmt` / `lw_expr_body` 改为 `TStmtKind` / `TExprKind` 的
  穷尽 `match`（`TK_INDEX/TK_DEREF/TK_ADDR` 的 SH-96 特例与
  `TK_UNARY/TK_CAST` 共用一条或臂，保持原 fall-through）。只改编译器
  自身源码，发射 C 116821 → 116865（+44）；用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（95 .c + 97 .h）不变。

- **SH-126 B4 O3 segment ①（EmitExpr 走 OwnershipPlanner 窄入口）后的
  live 校准**：`EmitExpr` 的 89 处 `g_sb` 直接读写改为 planner 的
  `sb_funcbody_take` / `sb_block_*` / `sb_*_pending` / `sb_method_begin` /
  `sb_*_row` 入口；块收尾压缩也移入 `sb_block_leave`。只改编译器自身
  源码，发射 C 116865 → 116925（+60）；用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（95 .c + 97 .h）不变。

- **SH-126 B4 O3 segment ②（OwnershipPlanner 有状态对象 + Vec 行记录 +
  own_decide）后的 live 校准**：`StrRetain` 的八组定长并行数组换成四个
  `Vec<struct sb_*_row>`，`OwnershipPlanner` 持私有行表指针并引入
  `OwnDecision` / `own_decide` 单一枚举入口（return 处置由 planner
  决定）；`em_node_block` 的字段收尾压缩改在行表上过滤。只改编译器
  自身源码，发射 C 116925 → 118778（+1853）；用户语料 1,254 文件
  逐字节、25 goldens、自举两轮与 seed 两轮（95 .c + 97 .h）不变。

- **LANG-50（导出头按值泛型实例诊断）后的 live 校准**：`EmitShell`
  新增 `header_layout_check` / `header_inst_available`，`Module` 的
  `write_unit_header` 失败改走 `fail_emit` 以保留字段行/列。只改编译器
  自身源码，发射 C 118778 → 118917（+139）；用户语料 1,254 文件逐字节、
  25 goldens、自举两轮与 seed 两轮（95 .c + 97 .h）不变。

- **REF-1 W2 P1（R2-2 四个 source 位置类型）后的 live 校准**：
  `Pos` / `Span` / `LineIndex` / `SourceFile` 落 `runtime/text`，120 个
  函数、202 处声明、897 个调用点的 `(int line, int col)` 位置对改为
  `struct Pos`（`pos_new` 构造）。只改编译器自身源码，发射 C 127742 →
  **128106**（+364：四个类型的声明/头、`pos_new` 调用形状与参数改名）；
  用户语料与 `test/cases` 的发射 C 不变（25 goldens 逐字节、`16
  emit/codegen` 4/4），自举两轮不变。`emitter_after` 1655 不变。
- **REF-1 W2 P1（R2-4 NodeRef + arena_node 入口）后的 live 校准**：
  `Arena` 的节点池对外改走 `arena_node(arena, i)`（越界返回 0），新增
  `NodeRef`（arena+index 值视图，`noderef_kind` 的越界回答 -1；R2-5 的
  不透明化前先把三处宿主字段访问留在 Arena 内）。全树 4,178 处
  `->arena->nodes[i]` 改为入口调用。只改编译器自身源码，发射 C 128106 →
  **128114**（+8）；用户语料逐字节（25 goldens 4/4）、自举两轮不变。

- **REF-1 W2 P1（R2-3 TokenStream + lex 入口）后的 live 校准**：新增
  `TokenStream` 会话（peek/next/expect/mark/reset/span），`ParseSupport`
  的 lex_next/accept 走会话；Lexer 的 17 个字段对外改为 `lex_*`
  getter/setter + `lex_tok_is`/`lex_tok_copy`/`lex_tok_cstr`/`lex_tok_first`
  入口，21 个单元 2,754 处 `self->lex->` 直读归零。只改编译器自身源码，
  发射 C 128114 → **129192**（+1078：入口函数声明/定义与调用形状）；
  用户语料逐字节（25 goldens 4/4）、自举两轮不变。Lexer.h.ct 482 → 565
  行，p86 的度量行同步（391 → 565）。

- **REF-1 W2 P1（R2-5 Arena 入口补齐）后的 live 校准**：Arena 的池计数
  `nnode` / `nargtemp` / `noutconv`、两张改写表 `argtemp[i]` / `outconv[i]`
  与字面池 `str_at/str_begin/str_put/str_end`、`alloc`/`reset` 对外改为
  `arena_*` 入口（`arena_get()->` 两处同步），23 个单元 197 处
  `->arena->` 成员访问归零，为 Arena 不透明做前置。只改编译器自身源码，
  发射 C 129192 → **129262**（+70）；用户语料逐字节、自举两轮不变。

- **REF-1 W2 P1（R2-5 Arena 不透明）后的 live 校准**：`struct Arena` 不再
  导出（头只有 tag），剩余 578 处经 `ar`/`a`/`arena`/`ar0` 的
  `->nodes[i]`/`->nnode`/改写表/字面池访问改走 `arena_node`/`arena_*` 入口
  （TGraph 的同名 `nodes` 是它自己的行表，未动）。只改编译器自身源码，
  发射 C 129262 → **129274**（+12）；用户语料逐字节、自举两轮不变。

- **REF-1 W2 P1（R2-5 Lexer 不透明）后的 live 校准**：`struct Lexer` 不再
  导出（头只有 tag），`ExprPure`/`StmtRangeScan` 两处局部 Lexer 指针的
  字段访问改走 `lex_*` 入口。只改编译器自身源码，发射 C 129274 →
  **129294**（+20）；用户语料逐字节、自举两轮不变。

- **REF-1 W2 P1（R2-5 J-5 ② 入口开销）后的 live 校准**：扫描器函数体改为
  自由函数 `lex_next` 本体、`LexOps::next` 薄委托，数字/浮点分支拆
  `lex_scan_digit`（新函数 ≤200 行）；消费者入口不再多一层包装调用。
  只改编译器自身源码，发射 C 129294 → **129295**（+1）；J-5 探针
  lex_next 2.768 → 2.724 ns/op（−1.6%），arena_get 0.438 → 0.437 ns/op。

- **REF-1 W2 修复轮（R2-8 TokenStream reset/span）后的 live 校准**：`TokenStream`
  增加 `marked` 字段、`ts_reset` 返回 `int`（未 mark 显式失败）、`ts_span` 的
  `toktrunc` 分支改用 `pos - tokstart` 的真实长度；只改编译器自身源码，发射 C
  129295 → **129308**（+13）；用户语料逐字节（25 goldens 4/4）、自举两轮不变。

- **REF-1 W3（R3-2 parse_decl_node 拆分）后的 live 校准**：`parse_decl_node`
  559 → 275 行，按分支职责抽出 `pdn_slice_init`（102）/`pdn_brace_init`（90）/
  `pdn_bind_local`（114）；行为不变（345 负例逐字、`--types`、goldens 4/4、
  seed 两轮逐字节）。只改编译器自身源码，发射 C 129308 → **129338**（+30）。

- **REF-1 W3（R3-1 Expr / R3-3 Stmt 状态拆分）后的 live 校准**：`Expr`
  70 字段/103 方法 → 16 字段/18 方法（9 个 `ct_Expr*` 族宿主）；`Stmt`
  48 行/59 声明符 → 15 字段（6 个 `ct_Stmt*` 族宿主），方法分族另计。
  只改编译器自身源码，发射 C 129338 → **131190**；行为不变（342 负例逐字、
  `--types`、goldens 4/4、seed 两轮逐字节）。

- **REF-1 W3（R3-4 第二片：Memory 字段 / `chk_*` / OwnershipPlanner 入口化）
  后的 live 校准**：`Memory` 其余 12 字段的 111 处直读改 24 个 `mem_*`
  入口；`chk_*` 判断面改 `semantics::TypeChk` 的 `ct_ChkHost` 调度表 +
  `ct_ChkPos` 值对象（71 处直调/直读归零）；`OwnershipPlanner` 迁入
  `semantics/`，打印/查询依赖改注入的 `ct_OwnHost`（新 `OwnBind` 单元）。
  只改编译器自身源码，发射 C 131632 → **133016**（+1384）；`Emitter.h.ct`
  1655 → **1657**（+2：`OwnBind` import 与 `own_host_init`）；用户语料逐字节
  （25 goldens 4/4、J-7 342 诊断逐字、`--types` 58）、自举与 seed 两轮不变。

- **REF-2 W12（parse_record_def 拆分）后的 live 校准**：`parse_record_def`
  251 → 227 行，`use` 子句尾段抽成同文件静态自由函数
  `parser_record_use_clause`（不进 `ParseOps`，避免方法数 12→13）。
  只改编译器自身源码，发射 C **151961 → 151969**（+8：函数定义/调用与注释）；
  用户语料、25 goldens、 `test/cases` 发射 C 与 seed 两轮逐字节不变，
  切片清单仍为 76。


- **v1-PH-4（v1.4.0，trait C ABI adapter）后的 live 校准**：`Emitter.h.ct`
  新增 `ct_emit_abi_source` 入口（1654 → 1663，+9）；ABI plan 行、hidden
  bridge、`.abi.c` wrapper / `ct_<Trait>Obj` tag dispatch 与 `.abi.h` 合并排序
  使发射 C **151969 → 153182 → 155101**（本阶段 +1919，含新 `program/AbiPlan`
  单元与两个 writer 单元的分支）。无 `ABI` 方法时 `.abi.h` 与发射 C 逐字节不变；
  切片清单仍为 76。

- **REF-3 O6 S1（EmitWriters writer 子对象化）后的 live 校准**：7.6k 行递归簇
  的 150 个 `struct Emitter *` 自由函数收进 19 个 `ct_Emit*` 子对象（窄 trait +
  `ct_EmitSlices` 单例组合记录），`g_oc_bypass_node` 归 `ct_EmitExpr`，
  `EmitBuf` 持有 `EmitBufOps`；自由函数只剩 36 个已标 `ct-free:` 的跨单元
  入口、`ct_OwnHost` 回调与纯分类器。只改编译器自身源码，发射 C
  **159932 → 163241**（+3309：对象 vtable、方法转发与注入）；`Emitter.h.ct`
  **1734 → 1735**（+1：`ct_emit_bind` 里的 `writers_init` 注入）。用户语料
  逐字节（12 产物 sha256、L31-14 诊断 transcript）、自举与 seed 两轮不变，
  切片清单仍为 76。

- **REF-3 O6 S2（Module 自由函数宿主对象化）后的 live 校准**：`build/Module.h.ct`
  的 63 个 `module_*`/`mod_*`/`br_*`/`pkgroot_*` 自由函数收进 9 个 `ct_Module*`
  子对象（窄 trait + `g_mslices` 单例组合记录），6 个文件级 `g_*`
  （`g_module_legacy_*`、`g_pkgroot_*`、`g_units`）清除；自由函数只剩 17 个
  跨单元 facade / C ABI 入口 / 纯回调。发射 C **163241 → 164863**（+1622：
  对象 vtable、方法转发与注入）；`Emitter.h.ct` 1735 不变。用户语料逐字节
  （12 产物 sha256、L31-14 诊断 transcript）、自举与 seed 两轮不变，切片清单
  仍为 76。

- **REF-3 O5b / O6 S3（facade 窄 trait + plan 逐点化）后的 live 校准**：4 个
  facade 拆成 17 个窄 trait、7 个宽 impl 拆成 20 个窄 trait；`LModulePlan` 的
  21 个访问器改为方法，262 个调用点改为经注入指针调用（`EmitEnv.plan` /
  `WriterContext.plan` / `EntryWriter.plan`）。发射 C **164863 → 164818**
  （-45：plan 方法转发取代自由访问器；窄 trait 的 vtable 行数已计入 S1/S2），
  `Emitter.h.ct` **1735 → 1737**（+1 import、+1 `env.plan` 注入）。用户语料
  逐字节（12 产物 sha256、L31-14 诊断 transcript）、自举与 seed 两轮不变，
  切片清单仍为 76。

- **REF-3c O7.1（解析四 unit 自由函数方法化）后的 live 校准**：`ParseSupport`
  49 条进 6 个 0 字段 companion，`ParseBoundary` 40 条进 5 个、`ParseUnit`
  41 条进 5 个、`ParseEntry` 1 条 bind 进 `ct_PeEntry`（其余 47 条是
  `ct_Ps*Hooks` 的 C 函数指针，保持 `callback`）。发射 C **166913 → 169011**
  （+2098：companion 的静态方法原型/定义与 `#line` 单元尾部）；`Emitter.h.ct`
  1741 不变。用户语料与诊断逐字不变，自举两轮/seed 两轮不变，切片清单仍为 76。

- **SH-226（strict C 边界放行 ct_str_stdout/ct_str_stderr）后的 live 校准**：`pp_builtin_io`
  直调例外名单 19→21。发射 C **193165 → 193166**（+1：名单新行）；`Emitter.h.ct`
  1847 不变。用户语料/seed 两轮不变，切片清单仍为 76。

- **SH-195 D2 切片①（tir `TGraph` 的 nodes / edges 上 `Vec<Tnode>` / `Vec<Tedge>`）后的 live 校准**：
  `tg_reserve` 删除，`struct TGraph` 两行表 → 两个 `Vec<T>`；泛型实例化发射
  `Vec_tir__Tnode` / `Vec_tir__Tedge` 两套 12 个方法（+682 行：两套 Vec 实例化减去
  未新增的 accessor 方法）。发射 C **193166 → 193848**；
  `Emitter.h.ct` 1847 不变。用户语料/seed 两轮不变，切片清单仍为 76。

- **SH-195 D2 切片②（source/lex 缓冲区 → `Vec<T>`）后的 live 校准**：`LineIndex.starts` → `Vec<int>`，
  `Lexer.cbuf` / `TokenStream.cbuf` → `Vec<char>`（`Vec_char` 一套 12 个方法新实例化，
  `Vec_int` 已存在）。发射 C **193848 → 194034**（+186）；`Emitter.h.ct` 1847 不变。
  用户语料/seed 两轮不变，切片清单仍为 76。

- **SH-195 D2 切片③（emit 三张 layout 状态表 → `Vec<int>`）后的 live 校准**：
  `DeclWriter.adt_layout_state` / `inst_layout_state` 与 `EmitHoistScratch.shell_emit_state`
  改 `Vec<int>`（`Vec_int` 已实例化，无新泛型代码）；`ensure_*` 从 realloc 变 `push(0)` 循环。
  发射 C **194034 → 194038**（+4：`init` 收成一字段赋值，`MAX_LAYOUT_ADTS` 死镜像从 authority
  删除）；`Emitter.h.ct` 1847 不变。用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片④（grammar `Mem2Writes` 两张边表 → `Vec<T>`）后的 live 校准**：`mem2_args` / `mem2_calls`
  改 `Vec<struct ct_mem2_arg>` / `Vec<struct ct_mem2_call>`（两套新泛型实例化 + 结构体元素
  retain/release 辅助）；`Mem2Writes.add_arg/add_call` 从 realloc 增长变 `len()/push`，读侧
  `len()/at(e)->`。发射 C **194038 → 194730**（+692）；`Emitter.h.ct` 1847 不变。
  用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片⑤（lir `LowerLoops` 两张栈表 → `Vec<int>`）后的 live 校准**：`loops`/`breaks` 由
  `int *` + `*cap` 变 `Vec<int>`；`CleanupPlanner` 的 push/peek 改 `push`/`get`，`LowerStmt` 的两处
  计数递减同时 `pop()`。发射 C **194730 → 194733**（+3，`LowerStmt.c`）；`Emitter.h.ct` 1847 不变。
  用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片⑥（emit `EntryWriter` 的 header-plan 备忘 + dedupe/reach 行 → `Vec`）后的 live 校准**：
  `EntryWriter.plan_hdr_state` → `Vec<int>`；`ct_spell_plan_add_mappro` 的局部 `seen` → `Vec<char *>`、
  `reach` → `Vec<int>`（该函数的 `calloc`/`free` 全去，source-audit H4 随之清零）。发射 C
  **194733 → 194729**（−4：两条局部数组的 realloc/calloc/free 行去掉，Vec 访问多出几行）；
  `Emitter.h.ct` 1847 不变。用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片⑦（emit `EmitWriters` 收尾）后的 live 校准**：`EmitHoistScratch` 的 `hoist_calls` /
  `stmt_hoists` / `reach`、`EmitIntoScratch.into_nodes` 改 `Vec<int>`，两个局部 `chain` 改局部
  `Vec<int>`；`EmitBuf` 整条记录改用两个文件级自由函数 `or_buf_add` / `or_buf_int` + 局部
  `Vec<char>` 行装配（记录内的 per-record 缓冲无法在不毁 vtable 的前提下清零）；`MAX_HOISTS` /
  `MAX_INTOS` 死镜像连同权威一起退休。发射 C **194729 → 194881**（+152）；`Emitter.h.ct`
  **1847 → 1848**（注释 +1 行）。用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片⑧（`symbols` 域收敛到单点 grower）后的 live 校准**：`Symbols` 的 14 处各自
  倍增块（含注册表 / ADT / 模板）改调 `SymRows::rows_ensure`，`symbols` 域 `realloc`
  **17 → 3**（`Symbols` 1 + `SymbolsTypeText` 2）；`Symbols.h` 不动（19/0）。发射 C
  **194881 → 194658**（−223：14 段手写倍增/填充块收敛为一行调用）。用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片⑩（grammar `StmtSwitch` label/goto 行收敛）后的 live 校准**：两个 ensure 的同一段
  倍增块收敛为 `Stmt::ensure_label_rows`；grammar 域 `realloc` **23 → 22**（全树 60 → 59）。发射 C
  **194658 → 194647**（−11）。用户语料/seed 两轮不变，切片清单 76。

- **SH-195 D2 切片⑫（`build/AmalgamWriter` 三个 grow 收敛）后的 live 校准**：`Amal_buf::reserve`、
  `Amal_list::add`、指针列表与 `Tr_item` 解析行改调 `AmalgamWriterTextNs::amal_rows_grow`（`int` 槽位
  基址，按 `d2-charstr-ratchet` 裁决不引入 `char *`）；build 域 `realloc` **10 → 7**、全树 59 → 56、
  `char *` 6869（−17）。发射 C **194647 → 194653**（+6）。用户语料/seed 两轮不变，切片清单 76。

- **SH-192 重复 `__attribute__((unused))` 切片（vt-only trim 不再重复前插）后的 live 校准**：
  `AmalgamWriter.h.ct` 新增已带前缀的查重分支（源码 **3054 → 3065**，+11 行）；发射 C
  **199955 → 199964**（+9）。用户语料/seed 两轮不变，切片清单 76。

- **SH-209 DG-11 重复 free 阶梯切片（`StmtMatch.parse_match` covered 单一 cleanup helper）后的 live 校准**：
  22 处 `free(covered); return ...;` 收敛为 `StmtMatchNs::pm_cover_done(covered, rc)`（新 static 方法一处
  free + return；source-audit H5 禁新 goto，故不写 cleanup 标签），发射 C **199964 → 199949**（−15）。
  用户语料/seed 两轮不变，切片清单 76。

- **SH-192 前置声明按单元裁剪（battle `sh192-fwddecl` A / D-112）后的 live 校准**：
  build 的 `ModuleBuild::br_fwd_trim_pair` 在每个单元 `.c`/`.h` 产品定稿后，按
  `.c`+同名 `.h` 的最终正文（去掉前置声明块）整词引用裁剪 `struct/union X;` 行；
  用户单元生效；内置层单元保留完整块（其导出泛型实例的名称/布局带用户元素 tag，
  LANG-51 钉住 tag 先于布局），`.abi.*`、`ct_runtime.c/.h`、shim 与单文件形态不改。
  发射 C **199941 → 130930**
  （−69,011；用户单元 `.c` 的前置行按各自 pair 的引用保留，`ct_runtime.c` 不变）；
  同编译器重发的基线树 49119 → 47736（−1,383）。seed 两轮同源，切片清单 76。

- **SH-209 DG-11 重复 free 阶梯切片（`PkgShaNsRec.sha_collect_rec` full/r 复用 TextNs::release）后的 live 校准**：
  9 处 `free(full)`/`free(r)` 收敛为 `source::TextNs::release(&full, &fullcap)` 与
  `source::TextNs::release(&r, &rcap)`（复用既有 helper，无新方法/无新 `char *`），发射 C
  **130930 → 130932**（+2）。用户语料/seed 两轮不变，切片清单 76。

- **SH-209 DG-11 重复 free 阶梯切片（`Expr.template_expand` flat 复用 TextNs::release）后的 live 校准**：
  5 处 `free(flat)` 收敛为 `source::TextNs::release(&flat, &flatcap)`（复用既有 helper，
  无新方法/无新 `char *`），发射 C **130932 → 130933**（+1）。用户语料/seed 两轮不变，
  切片清单 76。

- **SH-209 DG-11 重复 free 阶梯切片（`PkgCommandNs.pkg_index_refresh` errs/buf 复用 TextNs::release）后的 live 校准**：
  `free(errs)` 2 处与 `free(buf)` 1 处收敛为 `source::TextNs::release(&errs, &errscap)` 与
  `source::TextNs::release(&buf, &bufcap)`（复用既有 helper，无新方法/无新 `char *`），发射 C
  **130933 → 130935**（+2）。用户语料/seed 两轮不变，切片清单 76。

- **SH-209 DG-11 重复 free 阶梯切片（`PkgStoreNs.pkgo_dir_digest_mode` full 复用 TextNs::release）后的 live 校准**：
  2 处 `free(full)` 收敛为 `source::TextNs::release(&full, &fullcap)`（复用既有 helper，
  无新方法/无新 `char *`），发射 C **130935 → 130936**（+1）。用户语料/seed 两轮不变，
  切片清单 76。

- **SH-209 DG-11 重复 free 切片（`Cache.store` hp/dir/kf end-only cleanup 复用 TextNs::release）后的 live 校准**：
  3 处 `free(hp)`/`free(dir)`/`free(kf)` 收敛为 `source::TextNs::release(&hp, &hpcap)` /
  `release(&dir, &dircap)` / `release(&kf, &kfcap)`（复用既有 helper，无新方法/无新 `char *`），
  发射 C **130936 → 130939**（+3）。用户语料/seed 两轮不变，切片清单 76。

- **SH-209 DG-09 第五片（`EmitBind`/`Emitter` 的 slice 标志 → `EmitModes` 字段）后的 live 校准**：
  `emit/Emitter.h.ct` 的文件级 `static int *g_slice_used`（L1 口径五文件之一）迁为
  `struct EmitModes` 的 `int *slice_used` 字段——`bind_flags` 收到的指针不再转手存文件级，
  而是与同批次的 `freestanding`/`alloc_map` 一样落到 `g_emit.modes`/`g_emit.alloc`。三处访问改
  `g_emit.modes.slice_used = slice_used;`（bind，仍是 `pub static`，`main.ct` 按静态路径调用）、
  `ctx->slice_used = e->modes.slice_used;`（注入）、
  `if (self->modes.slice_used && *self->modes.slice_used)`（`_ct_slice_*` 决策）。`WriterContext`
  继续持有注入字段（子 writer 的缝，ShellWriter 不碰 host）。**无新增类型、无新文件级全局、
  无 `get()` 访问器、`impl` 内无 `static`**（D-116 A′）。发射 C **131218 → 131217**（−1：删掉
  `static int * emit_g_slice_used;` 一行，字段与三处访问都不增行；方法数不变，切片清单 76）。
  slice 行为逐字节不变（`test/ast` 282 个夹具与 3 个 slice/range 夹具对新旧编译器逐字节一致；
  有切片程序仍打印 `_ct_slice_*` 并跑到 pin 输出 2/3/4，无切片程序不打印辅助函数）。

- **SH-209 DG-09 首个切片（`StrPool` 有状态伪命名空间 → 真实例）后的 live 校准**：
  `StrPoolNs` 五个静态方法改为 `impl StrPool` 的 `get`/`begin`/`put`/`end`/`at`，
  文件级 `static struct StrPool g_strpool` 改为实例指针 `static struct StrPool *g_strpool`
  （首次 `get()` 时 `calloc` 记录），16 个单元 74 个调用点改 `ast::StrPool::get()->...`。
  发射 C **130939 → 131039**（+100：实例方法的 `struct ast_StrPool *self` 形参、
  `get()` 的惰性建实例、以及调用点经访问器的两级调用；方法数不变，切片清单 76）。
  用户语料/seed 两轮不变（`test/ast` 206 个夹具新旧编译器逐字节一致）。

- **SH-209 DG-09 第四片（`LirPrint` 的 range 游标 → 实例字段）后的 live 校准**：
  `emit/LirPrint.type.ct` 的文件级 `static int g_lir_range_k` 迁为 `struct LirPrinter` 的 `int k` 字段，
  两处读写（`LirExprLeaf::expr_10` 的 `LE_INIT_RANGE` 写、`expr_9` 的 `LE_RANGEK` 读）改
  `self->p->k`；打印机本来就是调用方栈上值（`LirPrinter::init(&pp, w)`），故**无新增类型、无 `get()`
  访问器、`impl` 内无 `static`**（D-116 A′）。发射 C **131219 → 131218**（−1：删掉 `static int
  emit_g_lir_range_k;` 一行，两处访问与结构体字段都不增行；方法数不变，切片清单 76）。
  range 行为逐字节不变（`test/ast/109..117` 与 `test/cases` 33 个文件对新旧编译器逐字节一致）。

- **SH-209 DG-09 第三片（`AbiPlan` 有状态伪命名空间 → 真实例）后的 live 校准**：
  `program/AbiPlan.type.ct` 的 `g_abi_rows`/`g_abi_n` 迁为 `pub struct AbiPlan` 的 `rows`/`n` 字段，
  `AbiPlanNs` 的 6 个静态方法改为单块 `impl AbiPlan` 的实例方法，`AbiPlan::get()` 为唯一静态访问器；
  3 单元 36 个调用点改 `program::AbiPlan::get()->…`。发射 C **131181 → 131219**（+38：六个实例方法
  的接收者参数与 `_self` 局部、`get()` 的句柄返回；`.abi.h` 与 p39 r3/r8 逐字节不变）。
  用户语料/seed 两轮不变（`test/ast` 206 个夹具新旧编译器逐字节一致）。

- **SH-209 DG-09 第二片（`Scratch` 有状态伪命名空间 → 真实例，D-116 A′）后的 live 校准**：
  `source/Sh.h.ct` 的 `static Vec<char *> g_scratch` 迁为 `pub struct Scratch` 的实例字段，`ScratchNs`
  的 11 个静态方法改为单块 `impl Scratch` 的实例方法（`die`/`keep` 也在内，D-116：`static` 方法经
  `x->m()` 调用会丢接收者），`Scratch::get()` 为唯一静态访问器；17 单元 75 个调用点改
  `source::Scratch::get()->…`，条件/实参位置先绑 `struct Scratch *pool = Scratch::get();`。
  发射 C **131039 → 131181**（+142：每个实例方法多一个 `struct source_Scratch *` 接收者参数与
  `_self` 局部，`get()` 改为句柄返回）。用户语料/seed 两轮不变（`test/ast` 206 个夹具新旧编译器逐字节一致）。

- **SH-209 DG-09 第七片（`ParseUnit` 的 4 条 (a) 收进 `PuCfg`，`get()` 单例形态）后的 live 校准**：
  `grammar/ParseUnit.h.ct` 的 `g_pe_inited` / `g_ct_ncname` / `g_ct_cname_buf` / `g_ct_cname_len`
  收为 `PuCfg` 的 `pe_inited` / `cname_rows` / `cname_src` / `cname_len`，实例是 `PuCfg::get()` 内的
  function-local `static`（battle `sh209-dg09-ab` 判 B；无文件作用域持有槽，(b) 行集不变）。
  发射 C **131217 → 131220**（+3：`get()` 的定义与原型各一行，外加 `set_src` 那行接收者表达式
  由标识符变成 `ct_grammar_PuCfg_get()->cname_src` 的两次调用；无新类型、无新字段声明之外的
  结构变化）。seed 两轮自举不变（`test/ast` 夹具新旧编译器逐字节一致，144,432 → 144,439 行）。

- **SH-209 DG-09 第八片（`Mem2Writes` 的 `mem2_args`/`mem2_calls` 收进 `Mem2Writes`，`get()` 单例形态）后的 live 校准**：
  `grammar/Mem2Writes.type.ct` 的两条 (a) 文件级 `Vec` 定义收为既有 `Mem2Writes` 记录的 `args`/`calls` 指针字段，两个表本体与该记录实例都是 `Mem2Writes::get()` 内的 function-local `static`（D-117 形态优先，battle `sh209-dg09-ab` 判 B；无文件作用域持有槽，(b) 行集与基线不动）。因 `pub struct Mem2Writes` 的导出面不能用私有 `ct_mem2_arg`/`ct_mem2_call` 作按值字段（ShellWriter E-TYPE-003），字段持指针、表留在 `get()` 内；三个访问函数各绑一次 `struct Mem2Writes *m2 = Mem2Writes::get();`。发射 C **131220 → 131232**（+12：`Mem2Writes.c` 删 2 行文件级全局、增 `get()` 原型/定义与三个函数内的 `m2` 绑定及表的引用改写；`Mem2Writes.h` 仍是全字段完整布局，只是两个字段变为指向 `Vec` 实例的指针；无新类型、无新导出类型）。seed 两轮自举不变（`test/ast` 夹具新旧编译器逐字节一致）。

- **SH-209 DG-09 第九片（`Intern` 的 5 条 (a) 收进 `Intern`，`get()` 单例形态）后的 live 校准**：
  `source/Intern.h.ct` 的 `g_ct_dir_ncname`（#c-name 表游标）与 `g_iset`/`g_ilen`/`g_icap`/`g_icount`（开放寻址池的槽表/长度/容量/计数）收为既有 `Intern` 记录的 `ct_dir_ncname`/`iset`/`ilen`/`icap`/`icount` 字段，记录实例是 `Intern::get()` 内的 function-local `static`（D-117 形态优先，battle `sh209-dg09-ab` 判 B；无文件作用域持有槽，五个 (a) 定义清零，(b) 行集与基线不动）。D-117 (b) 的 `g_ct_dir_cnames` 静态数组留在文件作用域，本轮未动。`InternNs` 的静态方法名/签名与 773 处调用面不变，方法内部改经 `Intern::get()` 访问状态；三个 free `ct_dir_cname_*` 入口保留。发射 C **131232 → 131239**（+7：删除 5 行文件级全局、`Intern.c` 增加 `get()` 原型/定义与五个函数内的 `struct Intern *in = Intern::get();` 绑定、字段引用改写；`Intern.h` 的 `Intern` 布局从 1 字段变为 6 字段）。seed 两轮自举逐字节一致（144,454 → 144,467 行）；无新类型/新 `char *` 声明/新 goto。

- **SH-209 DG-09 阶段 II 首片（`EmitBoundary` 的 `g_entry` 收进 function-local static）后的 live 校准**：
  `build/EmitBoundary.type.ct` 的 D-117 (b) 文件作用域值定义 `static struct EntryWriter g_entry;`（原 L40，27 处转发引用）删除，改为既有 `EmitBoundaryRun` 的 private static `entry_writer()` 内 function-local `static struct EntryWriter` 持有（函数作用域，不计入 (a)/(b)；D-117 阶段 II 形态优先；未新增类型、未新增 `char *`/goto、未改 27 个 `EmitBoundary*` 对外函数名/签名）。`EntryWriter::get()` 未新增：`EntryWriter` 在 `tools/gates/type-cap-baseline.tsv` 已 pin 到 69 方法（only-down），加 get() 会到 70。发射 C **131239 → 131271**（+32：`EmitBoundary.c` 删除 1 行文件级全局、增加 `entry_writer()` 原型/定义（含 6 个 trait vptr 初始化）与 27 个转发函数内的 `struct emit_EntryWriter *e = ct_build_EmitBoundaryRun_entry_writer();` 绑定及 `e->` 改写）。seed 两段自举重签（144,467 → 144,499 行，两轮逐字节一致）。`--class a` 仍 0，`--class b` **130 → 129**（baseline 130 不动，ratchet ok），`ns_stateful_types` 24，`--register` rows=129 scan=129 diff=0。

- **SH-209 DG-09 阶段 II 第二片（`StmtMatch` 的 `g_stmt_match` 收进 `StmtMatchNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/StmtMatch.type.ct` 的 (b) 文件作用域值定义 `static struct StmtMatchHost g_stmt_match;`（原 L131，仅一处引用）删除，改为既有 `StmtMatchNs::host()` 内 function-local `static struct StmtMatchHost` 持有并返回地址。未新增 `StmtMatchHost::get()`（type-cap pin 11 方法，only-down），`host()` 名/签名与 `Stmt.h.ct` 跨单元调用面不变；同文件 `g_pat` 仍在文件作用域，属后续片。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行正好抵消，`StmtMatch.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `StmtMatch.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **129 → 128**（baseline 130 不动，ratchet ok），`ns_stateful_types` 24，`--register` rows=128 scan=128 diff=0。

- **SH-209 DG-09 阶段 II 第三片（`TypeCheck` 的 `g_type` 收进 `TypeCheck::type_get()` 内 function-local `static`）后的 live 校准**：
  `semantics/TypeCheck.type.ct` 的 (b) 文件作用域值定义 `static struct TypeCheck g_type;`（原 L95，仅一处引用 `TypeCheck::type_get()`）删除，改为既有 `TypeCheck::type_get()` 内 function-local `static struct TypeCheck type_session;` 持有并返回地址。未新增 `TypeCheck::get()`（既有 `type_get()` 已是跨单元访问器，名/签名不变），未新增类型/字段/方法/`char *`/goto；`main.ct`、`TBuilder.type.ct` 的调用面不变；该单元无其他文件级数据，迁移后 (a)=0、(b)=0。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `type_get()` 内新增的 function-local static 行正好抵消，`TypeCheck.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `TypeCheck.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **128 → 127**（baseline 130 不动，ratchet ok），`ns_stateful_types` 24，`--register` rows=127 scan=127 diff=0；`source-audit-baseline.tsv` 删除该文件的 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第四片（`Arena` 的 `g_arena` 收进 `Arena::get()` 内 function-local `static`）后的 live 校准**：
  `ast/Arena.type.ct` 的 (b) 文件作用域值定义 `static struct Arena g_arena;`（原 L177，仅一处引用 `Arena::get()`）删除，改为既有 `Arena::get()` 内 function-local `static struct Arena arena_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`（既有 `Arena::get()` 已是跨单元访问器，名/签名不变）；`main.ct`、`ParseUnit.h.ct`、`LirExpect.type.ct`、`TraitSlot.type.ct`、`TBuilder.type.ct` 的调用面不变；该单元无其他文件级数据，迁移后 (a)=0、(b)=0。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行正好抵消，`Arena.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `Arena.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **127 → 126**（baseline 130 不动，ratchet ok），`ns_stateful_types` 24，`--register` rows=126 scan=126 diff=0；`source-audit-baseline.tsv` 删除该文件的 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第五片（`LverNs1` 的 `g_lver1_state` 收进 `LverNs1::get()` 内 function-local `static`）后的 live 校准**：
  `lir/LirExpect.type.ct` 的 (b) 文件作用域值定义 `static struct LverNs1 g_lver1_state;`（原 L40，仅一处引用 `LverNs1::get()`）删除，改为既有 `LverNs1::get()` 内 function-local `static struct LverNs1 lver1_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`（既有 `LverNs1::get()` 已是会话访问器，名/签名不变）；`Lower.h.ct` 的跨单元调用面与同单元 `g_lver2_view` owner view 不变。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行正好抵消，`LirExpect.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `LirExpect.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **126 → 125**（baseline 130 不动，ratchet ok），`ns_stateful_types` 24，`--register` rows=125 scan=125 diff=0；`source-audit-baseline.tsv` 的 `LirExpect.type.ct` H3 **2 → 1**（`g_lver1_state` 行删除、`g_lver2_view` 行保留，only-down）。

- **SH-209 DG-09 阶段 II 第六片（`StmtDefer` 的 `g_stmt_defer` 收进 `StmtDeferNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/StmtDefer.type.ct` 的 (b) 文件作用域值定义 `static struct StmtDefer g_stmt_defer;`（原 L111，仅一处引用）删除，改为既有 `StmtDeferNs::host()` 内 function-local `static struct StmtDefer stmt_defer_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `StmtDefer::get()`（type-cap pin 11 字段 / 13 方法），`host()` 名/签名/可见性与 `Stmt.h.ct` 跨单元调用面不变。`StmtDefer` 带 trait impl：生成 C 的 vptr 静态初始化进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行正好抵消，`StmtDefer.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `StmtDefer.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **125 → 124**（baseline 130 不动，ratchet ok），`ns_stateful_types` **24 → 23**，`--register` rows=124 scan=124 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第七片（`StmtUninitHost` 的 `g_stmt_uninit` 收进 `StmtUninitNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/StmtUninit.type.ct` 的 (b) 文件作用域值定义 `static struct StmtUninitHost g_stmt_uninit;`（原 L122，仅一处引用）删除，改为既有 `StmtUninitNs::host()` 内 function-local `static struct StmtUninitHost stmt_uninit_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `StmtUninitHost::get()`（type-cap pin row/1/7），`host()` 名/签名/可见性与 `Stmt.h.ct:4401` 跨单元调用面不变。`StmtUninitHost` 带 trait impl：生成 C 的 vptr 静态初始化进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行正好抵消，`StmtUninit.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `StmtUninit.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **124 → 123**（baseline 130 不动，ratchet ok），`ns_stateful_types` **23 → 22**，`--register` rows=123 scan=123 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第八片（`StmtControlHost` 的 `g_stmt_control` 收进 `StmtControlNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/StmtControl.type.ct` 的 (b) 文件作用域值定义 `static struct StmtControlHost g_stmt_control;`（原 L120，仅一处引用）删除，改为既有 `StmtControlNs::host()` 内 function-local `static struct StmtControlHost stmt_control_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `StmtControlHost::get()`（type-cap pin row/8/5），`host()` 名/签名/可见性与 `Stmt.h.ct:4403` 跨单元调用面不变。`StmtControlHost` 带 trait impl：生成 C 的 vptr 静态初始化进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行正好抵消，`StmtControl.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `StmtControl.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **123 → 122**（baseline 130 不动，ratchet ok），`ns_stateful_types` **22 → 21**，`--register` rows=122 scan=122 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。


- **SH-209 DG-09 阶段 II 第九片（`StmtLoopHost` 的 `g_stmt_loop` 收进 `StmtLoopNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/StmtLoop.type.ct` 的 (b) 文件作用域值定义 `static struct StmtLoopHost g_stmt_loop;`（原 L281，仅一处引用）删除，改为既有 `StmtLoopNs::host()` 内 function-local `static struct StmtLoopHost stmt_loop_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `StmtLoopHost::get()`（type-cap pin row/3/6），`host()` 名/签名/可见性与 `Stmt.h.ct:4407` 跨单元调用面不变。`StmtLoopHost` 带 trait impl：生成 C 的 vptr 静态初始化进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行正好抵消，`StmtLoop.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `StmtLoop.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **122 → 121**（baseline 130 不动，ratchet ok），`ns_stateful_types` **21 → 20**，`--register` rows=121 scan=121 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。


- **SH-209 DG-09 阶段 II 第十片（`ExprClosureHost` 的 `g_expr_closure` 收进 `ExprClosureHost::get()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprClosure.type.ct` 的 (b) 文件作用域值定义 `static struct ExprClosureHost g_expr_closure;`（原 L345，仅一处引用）删除，改为既有 `ExprClosureHost::get()` 内 function-local `static struct ExprClosureHost expr_closure_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `ExprClosureHost::get()`（type-cap pin host/9/12），`get()` 名/签名/可见性与 `Expr.h.ct:7939` 跨单元调用面不变。`ExprClosureHost` 带 trait impl：生成 C 的 vptr 静态初始化进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行正好抵消，`ExprClosure.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `ExprClosure.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **121 → 120**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 20，`--register` rows=120 scan=120 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。


- **SH-209 DG-09 阶段 II 第十一片（`ExprOptionalHost` 的 `g_expr_optional` 收进 `ExprOptionalHost::get()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprOptional.type.ct` 的 (b) 文件作用域值定义 `static struct ExprOptionalHost g_expr_optional;`（原 L123，仅一处引用）删除，改为既有 `ExprOptionalHost::get()` 内 function-local `static struct ExprOptionalHost expr_optional_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `ExprOptionalHost::get()`（type-cap pin host/1/8），`get()` 名/签名/可见性与 `Expr.h.ct:7943` 跨单元调用面不变。`ExprOptionalHost` 带 trait impl：生成 C 的 vptr 静态初始化进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行正好抵消，`ExprOptional.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `ExprOptional.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **120 → 119**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 20，`--register` rows=119 scan=119 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。


- **SH-209 DG-09 阶段 II 第十二片（`ExprCallCheck` 的 `g_expr_call_check` 收进 `ExprCallCheck::get()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprCallCheck.type.ct` 的 (b) 文件作用域值定义 `static struct ExprCallCheck g_expr_call_check;`（原 L217，仅一处引用）删除，改为既有 `ExprCallCheck::get()` 内 function-local `static struct ExprCallCheck expr_call_check_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `ExprCallCheck::get()`（type-cap pin host/2/9），`get()` 名/签名/可见性与 `Expr.h.ct:7937` 跨单元调用面不变。`ExprCallCheck` 带 trait impl（`impl ExprBinding for ExprCallCheck`）：生成 C 的 vptr 静态初始化进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行正好抵消，`ExprCallCheck.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `ExprCallCheck.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **119 → 118**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 20，`--register` rows=118 scan=118 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。


- **SH-209 DG-09 阶段 II 第十三片（`ExprInstantiateHost` 的 `g_expr_instantiate` 收进 `ExprInstantiateHost::get()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprInstantiate.type.ct` 的 (b) 文件作用域值定义 `static struct ExprInstantiateHost g_expr_instantiate;`（原 L148，仅一处引用）删除，改为既有 `ExprInstantiateHost::get()` 内 function-local `static struct ExprInstantiateHost expr_instantiate_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `ExprInstantiateHost::get()`（type-cap pin host/4/13），`get()` 名/签名/可见性与 `Expr.h.ct:7935` 跨单元调用面不变。`ExprInstantiateHost` 带**两个** trait impl（`ExprInstantiate` / `ExprInstantiateCallOps`）：生成 C 的**两个** vptr 静态初始化器（`__grammar_exprinstantiate_vptr`、`__grammar_exprinstantiatecallops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二片 `ExprCallCheck` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除（含其 vptr 初始化器续行）与 `get()` 内新增的 function-local static 行（含两个 vptr 初始化器续行）行数正好抵消，`ExprInstantiate.c` 仍 1076 行；seed 两段自举重签仍为 144,499 行（仅 `ExprInstantiate.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **118 → 117**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 20，`--register` rows=117 scan=117 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。


- **SH-209 DG-09 阶段 II 第十四片（`ExprStaticTypeHost` 的 `g_expr_static_type` 收进 `ExprStaticTypeNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprStaticType.type.ct` 的 (b) 文件作用域值定义 `static struct ExprStaticTypeHost g_expr_static_type;`（原 L444，文件内仅一处引用 `ExprStaticTypeNs::host()` 的 `return &g_expr_static_type;`）删除（连同前置 REF-3c O7.7 注释一并改写），改为既有 `ExprStaticTypeNs::host()` 内 function-local `static struct ExprStaticTypeHost expr_static_type_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`host()` 名/签名/可见性与 `Expr.h.ct:7931` 跨单元调用面不变。`ExprStaticTypeHost` 带**三个** trait impl（`ExprStaticType` / `ExprStaticTypeCtypeOps` / `ExprStaticTypeFnptrOps`）：生成 C 的**三个** vptr 静态初始化器（`__grammar_exprstatictype_vptr`、`__grammar_exprstatictypectypeops_vptr`、`__grammar_exprstatictypefnptrops_vptr`）进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二/十三片 `ExprCallCheck` / `ExprInstantiateHost` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除（含三条 vptr 初始化器续行）与 `host()` 内新增的 function-local static 行（含三条 vptr 初始化器续行）行数正好抵消，`ExprStaticType.c` 仍 1531 行；seed 两段自举重签仍为 144,499 行（仅 `ExprStaticType.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **117 → 116**（baseline 130 不动，ratchet ok），`ns_stateful_types` **20 → 19**（`impl ExprStaticTypeNs` 不再引用文件作用域数据），`--register` rows=116 scan=116 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第十五片（`ExprSubscriptHost` 的 `g_expr_subscript` 收进 `ExprSubscriptNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprSubscript.type.ct` 的 (b) 文件作用域值定义 `static struct ExprSubscriptHost g_expr_subscript;`（原 L133，文件内仅一处引用 `ExprSubscriptNs::host()` 的 `return &g_expr_subscript;`）删除（连同前置 REF-3c O7.7 注释一并改写），改为既有 `ExprSubscriptNs::host()` 内 function-local `static struct ExprSubscriptHost expr_subscript_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`host()` 名/签名/可见性与 `Expr.h.ct:7941` 跨单元调用面不变。`ExprSubscriptHost` 带**一个** trait impl（`ExprSubscript`，7 实例方法）：生成 C 的 vptr 静态初始化器（`__grammar_exprsubscript_vptr`）进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二/十三/十四片 `ExprCallCheck`/`ExprInstantiateHost`/`ExprStaticTypeHost` 同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`ExprSubscript.c` 仍 1120 行；seed 两段自举重签仍为 144,499 行（仅 `ExprSubscript.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **116 → 115**（baseline 130 不动，ratchet ok），`ns_stateful_types` **19 → 18**（`impl ExprSubscriptNs` 不再引用文件作用域数据），`--register` rows=115 scan=115 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第十六片（`ExprTypeParseHost` 的 `g_expr_type_parse` 收进 `ExprTypeParseNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprTypeParse.type.ct` 的 (b) 文件作用域值定义 `static struct ExprTypeParseHost g_expr_type_parse;`（原 L139，文件内仅一处引用 `ExprTypeParseNs::host()` 的 `return &g_expr_type_parse;`）删除（连同前置 REF-3c O7.7 注释一并改写），改为既有 `ExprTypeParseNs::host()` 内 function-local `static struct ExprTypeParseHost expr_type_parse_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`host()` 名/签名/可见性与 `Expr.h.ct:7933` 跨单元调用面不变。`ExprTypeParseHost` 带**一个** trait impl（`ExprTypeParse`，7 实例方法）：生成 C 的 vptr 静态初始化器（`__grammar_exprtypeparse_vptr`）进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十五片同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`ExprTypeParse.c` 仍 1591 行；seed 两段自举重签仍为 144,499 行（仅 `ExprTypeParse.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **115 → 114**（baseline 130 不动，ratchet ok），`ns_stateful_types` **18 → 17**（`impl ExprTypeParseNs` 不再引用文件作用域数据），`--register` rows=114 scan=114 diff=0；`source-audit-baseline.tsv` 该文件 H3 **2 → 1**（only-down；同单元保留的 `g_expr_inst_override` 归 `Expr`，不属本片）。

- **SH-209 DG-09 阶段 II 第十七片（`StmtSwitchHost` 的 `g_stmt_switch` 收进 `StmtSwitchNs::host()` 内 function-local `static`）后的 live 校准**：
  `grammar/StmtSwitch.type.ct` 的 (b) 文件作用域值定义 `static struct StmtSwitchHost g_stmt_switch;`（原 L155，连同其 R3-3 注释，文件内仅两处引用——文件级定义 + `StmtSwitchNs::host()` 的 `return &g_stmt_switch;`）删除，改为既有 `StmtSwitchNs::host()` 内 function-local `static struct StmtSwitchHost stmt_switch_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`host()` 名/签名/可见性与 `Stmt.h.ct:4405` 跨单元调用面不变；该单元迁移后没有任何文件作用域数据定义。`StmtSwitchHost` 带**一个** trait impl（`StmtSwitch`，8 实例方法）：生成 C 的 vptr 静态初始化器（`__grammar_stmtswitch_vptr`）进入 `host()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十六片同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `host()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`StmtSwitch.c` 行数不变；seed 两段自举重签仍为 144,499 行（仅 `StmtSwitch.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **114 → 113**（baseline 130 不动，ratchet ok），`ns_stateful_types` **17 → 16**（`impl StmtSwitchNs` 不再引用文件作用域数据），`--register` rows=113 scan=113 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第十八片（`Cache` 的 `g_cache` 收进 `Cache::get()` 内 function-local `static`）后的 live 校准**：
  `build/Cache.type.ct` 的 (b) 文件作用域值定义 `static struct Cache g_cache;`（原 L273，连同「实例须在 impl 之后」注释，文件内仅两处引用——文件级定义 + `Cache::get()` 的 `return &g_cache;`）删除，改为既有 `Cache::get()` 内 function-local `static struct Cache cache_session;` 持有并返回地址（该注释的实质移入工厂注释）。未新增类型/字段/方法/`char *`/goto，未新增 `get()`（type-cap 未 pin `Cache`，且 `get()` 已是唯一访问器），`get()` 名/签名/可见性与 `main.ct:98`（`cache = build::Cache::get();`）跨单元调用面不变。`Cache` 带**一个** trait impl（`CacheOps`，6 实例方法）：生成 C 的 vptr 静态初始化器（`__build_cacheops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十七片同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`Cache.c` 仍 262 行；seed 两段自举重签仍为 144,499 行（仅 `Cache.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **113 → 112**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 16（该单元无零字段 `*Ns`），`--register` rows=112 scan=112 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第十九片（`Memory` 的 `g_memory` 收进 `Memory::get()` 内 function-local `static`）后的 live 校准**：
  `semantics/Memory.type.ct` 的 (b) 文件作用域值定义 `static struct Memory g_memory;`（原 L731，连同「实例须在 impl 之后——vptr 初始化器需要 vtable 前向声明」注释，文件内仅两处引用——文件级定义 + `Memory::get()` 的 `return &g_memory;`）删除，改为既有 `Memory::get()` 内 function-local `static struct Memory memory_session;` 持有并返回地址（该注释的实质移入工厂注释）。未新增类型/字段/方法/`char *`/goto，未新增 `get()`（type-cap pin `host/7/43` 不变，且 `get()` 已是唯一访问器），`get()` 名/签名/可见性与 `main.ct:107`（`mem = semantics::Memory::get();`）跨单元调用面不变。`Memory` 带**一个** trait impl（`MemoryOps`，12 实例方法）：生成 C 的 vptr 静态初始化器（`__semantics_memoryops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十八片同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`Memory.c` 仍 838 行；seed 两段自举重签仍为 144,499 行（仅 `Memory.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **112 → 111**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 16（该单元无零字段 `*Ns`），`--register` rows=111 scan=111 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第二十片（`TypeInitRewriteNs` 的 `g_ct_TypeInitRewriteNs` 收进 `TypeInitRewriteNs::get()` 内 function-local `static`）后的 live 校准**：
  `semantics/TypeInitRewrite.type.ct` 的 (b) 文件作用域值定义 `static struct TypeInitRewriteNs g_ct_TypeInitRewriteNs;`（原 L47，文件内仅两处引用——文件级定义 + `TypeInitRewriteNs::get()` 的 `return &g_ct_TypeInitRewriteNs;`）删除，改为既有 `TypeInitRewriteNs::get()` 内 function-local `static struct TypeInitRewriteNs type_init_rewrite_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性不变，`tc_needs_init` 仍经 `ns->tc_needs_init_rec(self_, type)` 调 trait 方法；六块 `impl TypeInitRewriteNs` 的 7 个 static 成员与 `impl ct_TypeInitRewriteOps` 的唯一实例方法保持。`TypeInitRewriteNs` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__semantics_ct_typeinitrewriteops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至十九片同走 `emit_vptr_stmts`）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`TypeInitRewrite.c` 仍 648 行；seed 两段自举重签仍为 144,499 行（仅 `TypeInitRewrite.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **111 → 110**（baseline 130 不动，ratchet ok），`ns_stateful_types` **16 → 15**（`impl TypeInitRewriteNs` 不再引用文件作用域数据），`--register` rows=110 scan=110 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down，H2/H4 保留）。


- **SH-209 DG-09 阶段 II 第二十一片（`OwnRows` 的 `g_own_rows` 收进既有 `OwnRows::own_obj()` 内 function-local `static`）后的 live 校准**：
  `semantics/OwnershipPlanner.type.ct` 的 (b) 文件作用域值定义 `static struct StrRetain g_own_rows;`（原 L135，文件内仅一处引用：`OwnRows::own_obj()` 的 `if (!g_own.rows) g_own.rows = &g_own_rows;`）删除，改为既有 `OwnRows::own_obj()` 内 function-local `static struct StrRetain own_rows_session;`，赋值改为 `if (!g_own.rows) g_own.rows = &own_rows_session;`。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`own_obj()` 名/签名/可见性与 `OwnRows::own_state()` 等调用面不变；`StrRetain` 是普通 11 字段记录（无 trait impl/vptr），`g_own` 保留为本单元另一条 (b)（不在本片范围）。发射 C **131271 → 131271（不变）**：文件级全局行删除与 `own_obj()` 内新增的 function-local static 行各 1 行、正好抵消，`OwnershipPlanner.c` 仍 3596 行；seed 两段自举重签仍为 144,499 行（仅 `OwnershipPlanner.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **110 → 109**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15（该单元无零字段 `*Ns`，`g_own` 保留），`--register` rows=109 scan=109 diff=0；`source-audit-baseline.tsv` 该文件 H3 **4 → 3**（only-down，H4 保留）。


- **SH-209 DG-09 阶段 II 第二十二片（`OwnPlanner` 的 `g_own` 收进 `OwnPlanner::get()` 内 function-local `static`）后的 live 校准**：
  `semantics/OwnershipPlanner.type.ct` 的 (b) 文件作用域值定义 `static struct OwnPlanner g_own;`（原 L269，文件内三处引用）删除，改为既有 `OwnPlanner::get()` 内 function-local `static struct OwnPlanner own_planner_session;` 并返回其地址；`OwnRows::own_obj()` 改为经 `OwnPlanner::get()` 取实例（`struct OwnPlanner *o = OwnPlanner::get(); if (!o->rows) o->rows = &own_rows_session; return o;`），第二十一片的 `static struct StrRetain own_rows_session;` 原样保留。未新增类型/字段/方法/`char *`/goto，未新增 `get()`；`get()` 名/签名/可见性与 `own_obj()`/`own_state()` 调用面不变。`OwnPlanner` 带 `impl OwnRec for OwnPlanner`：生成 C 的 vptr 静态初始化器进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十片同走 `emit_vptr_stmts`）。发射 C **131271 → 131272**（文件级全局行删除、`get()` 内新增 function-local static 行含 vptr 初始化器，净 +1 行；`OwnershipPlanner.c` 3596 → 3597 行）；seed 两段自举重签为 144,500 行（仅 `OwnershipPlanner.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **109 → 108**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=108 scan=108 diff=0；`source-audit-baseline.tsv` 该文件 H3 **3 → 2**（only-down，H4 2 保留；余下两条是 const 表）。
- **SH-209 DG-09 阶段 II 第二十三片（并行；`UnitGraphNsRec` 的 `g_ct_UnitGraphNsRec` 收进 `UnitGraphNsRec::get()` 内 function-local `static`）后的 live 校准**：
  `build/UnitGraph.type.ct` 的 (b) 文件作用域值定义 `static struct UnitGraphNsRec g_ct_UnitGraphNsRec;`（原 L88，文件内仅两处引用——文件级定义 + `UnitGraphNsRec::get()` 的 `return &g_ct_UnitGraphNsRec;`）删除，改为既有 `UnitGraphNsRec::get()` 内 function-local `static struct UnitGraphNsRec unit_graph_ns_rec_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `unitgraph_cache_order` 的调用面不变；`impl UnitGraph` 的两个 static 查询与 2 个字段、`ct_UnitGraphNsRecOps` 的唯一实例方法保持；`g_pkg`/`g_pat` 未动。`UnitGraphNsRec` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__build_ct_unitgraphnsrecops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十二片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变；第二十二片后的基线）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`UnitGraph.c` 行数不变；seed 两段自举重签仍为 **144,500 行**（仅 `UnitGraph.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **109 → 108**（单独片；合并后 108 → 107），`ns_stateful_types` 仍 15（类型名以 `NsRec` 结尾），`--register` 合并后 rows=107 scan=107 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down，H4 1 保留）。- **SH-209 DG-09 阶段 II 第二十四片（`Lexer` 的 `g_lexer` 收进 `Lexer::get()` 内 function-local `static`）后的 live 校准**：
  `lex/Lexer.type.ct` 的 (b) 文件作用域值定义 `static struct Lexer g_lexer;`（原 L249，文件内仅两处引用——文件级定义 + `Lexer::get()` 的 `return &g_lexer;`）删除，改为既有 `Lexer::get()` 内 function-local `static struct Lexer lexer_session;` 并返回其地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `main.ct`/`ParseUnit.h.ct` 调用面不变；`impl Lexer` 的 10 个实例方法与唯一 static `get()`、`impl LexOps for Lexer` 的 5 个实例方法、`impl LexerNs` 的 `num_accumulate` 与 6 个类型布局保持；`g_pkg`/`g_pat` 未动。`Lexer` 带一个 trait impl：生成 C 的 vptr 初始化器（`__lex_lexops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十三片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的带 vptr 初始化器的 function-local static 行各 1 行、正好抵消（`Lexer.c` 行数不变）；seed 两段自举重签仍为 **144,500 行**（仅 `Lexer.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **107 → 106**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=106 scan=106 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。
  `build/UnitGraph.type.ct` 的 (b) 文件作用域值定义 `static struct UnitGraphNsRec g_ct_UnitGraphNsRec;`（原 L88，文件内仅两处引用——文件级定义 + `UnitGraphNsRec::get()` 的 `return &g_ct_UnitGraphNsRec;`）删除，改为既有 `UnitGraphNsRec::get()` 内 function-local `static struct UnitGraphNsRec unit_graph_ns_rec_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `unitgraph_cache_order` 的调用面不变；`impl UnitGraph` 的两个 static 查询与 2 个字段、`ct_UnitGraphNsRecOps` 的唯一实例方法保持；`g_pkg`/`g_pat` 未动。`UnitGraphNsRec` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__build_ct_unitgraphnsrecops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十二片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变；第二十二片后的基线）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`UnitGraph.c` 行数不变；seed 两段自举重签仍为 **144,500 行**（仅 `UnitGraph.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **109 → 108**（单独片；合并后 108 → 107），`ns_stateful_types` 仍 15（类型名以 `NsRec` 结尾），`--register` 合并后 rows=107 scan=107 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down，H4 1 保留）。

- **SH-209 DG-09 阶段 II 第二十五片（并行；`ExprAdtCtor` 的 `g_expr_adt_ctor` 收进 `ExprAdtCtor::get()` 内 function-local `static`）后的 live 校准**：
  `grammar/ExprAdtCtor.h.ct` 的 (b) 文件作用域值定义 `static struct ExprAdtCtor g_expr_adt_ctor;`（原 L48，连同 R3-1 注释；文件内仅两处引用——文件级定义 + `ExprAdtCtor::get()` 的 `return &g_expr_adt_ctor;`）删除，改为既有 `ExprAdtCtor::get()` 内 function-local `static struct ExprAdtCtor expr_adt_ctor_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `Expr.h.ct:7945` 的跨单元调用面不变；`ExprAdtCtor` 的单字段 `e`、`use ExprNew;` 与 `impl ExprNew for ExprAdtCtor` 的 5 个实例方法保持。`ExprAdtCtor` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__grammar_exprnew_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十三片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`ExprAdtCtor.c` 行数不变；seed 两段自举重签仍为 144,500 行（仅 `ExprAdtCtor.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **107 → 106**（合并后 **106 → 105**）（本分支；单独片，与并行 Lexer 片合并后 106 → 105；baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` 合并后 rows=105 scan=105 diff=0；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down，H7 保留）；`lang73-census.tsv` 该 `.h.ct` 行数 529 → 525。


- **SH-209 DG-09 阶段 II 第二十六片（`ParseSupport` 的 `g_support` 收进 `ParseSupport::get()` 内 function-local `static`）后的 live 校准**：
  `grammar/ParseSupport.h.ct` 的 (b) 文件作用域值定义 `static struct ParseSupport g_support;`（原 L234，文件内仅两处引用——文件级定义 + 既有 `ParseSupport::get()` 的 `return &g_support;`）删除，改为既有 `ParseSupport::get()` 内 function-local `static struct ParseSupport parse_support_session;` 持有并返回地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `Parser.h.ct:7101`、`ParseUnit.h.ct:268` 的跨单元调用面不变；`ParseSupport` 的 3 字段与 82 实例方法（77 个固有 `ps_*` + 5 个 `SupportOps` trait 方法）、`use SupportOps;` 与同单元范围外 `g_sem`/`g_unit_path` 保持。`ParseSupport` 带**一个** trait impl：生成 C 的 vptr 初始化器（`__grammar_supportops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十五片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`ParseSupport.c` 行数不变；seed 两段自举重签行数不变（仅 `ParseSupport.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **105 → 104**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=104 scan=104 diff=0；`source-audit-baseline.tsv` 该文件 H3 **3 → 2**（only-down）。
- **SH-209 DG-09 阶段 II 第二十七片（并行；`PkgShaNsRec` 的 `g_ct_PkgShaNsRec` 收进 `PkgShaNsRec::get()` 内 function-local `static`）后的 live 校准**：
  `pkg/PkgStore.type.ct` 的 (b) 文件作用域值定义 `static struct PkgShaNsRec g_ct_PkgShaNsRec;`（原 L449，文件内仅两处引用——文件级定义 + `PkgShaNsRec::get()` 的 `return &g_ct_PkgShaNsRec;`）删除，改为既有 `PkgShaNsRec::get()` 内 function-local `static struct PkgShaNsRec pkg_sha_ns_rec_session;` 并返回其地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `PkgShaNs::sha_collect` 的 `PkgShaNsRec::get()` 调用面不变；`impl PkgShaNsRec` 的既有 static inline `ror32` 与 `get()`、`impl ct_PkgShaNsRecOps for PkgShaNsRec` 的唯一实例方法 `sha_collect_rec`、`pub struct PkgShaNsRec { } use ct_PkgShaNsRecOps` 与 7 个类型布局保持；`g_ct_PkgStoreNsRec`（下一片）、`g_hexd`/`g_sha_k`、`g_pkg`/`g_pat` 未动。`PkgShaNsRec` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__pkg_ct_pkgshansrecops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十五片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`PkgStore.c` 仍 923 行；seed 两段自举重签仍为 144,500 行（仅 `PkgStore.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **105 → 104**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=103 scan=103 diff=0（合并后 103）；`source-audit-baseline.tsv` 该文件 H3 **4 → 3**（only-down）。- **SH-209 DG-09 阶段 II 第二十八片（`PkgStoreNsRec` 的 `g_ct_PkgStoreNsRec` 收进 `PkgStoreNsRec::get()` 内 function-local `static`）后的 live 校准**：
  `pkg/PkgStore.type.ct` 的 (b) 文件作用域值定义 `static struct PkgStoreNsRec g_ct_PkgStoreNsRec;`（原 L610，文件内仅两处引用——文件级定义 + `PkgStoreNsRec::get()` 的 `return &g_ct_PkgStoreNsRec;`）删除，改为既有 `PkgStoreNsRec::get()` 内 function-local `static struct PkgStoreNsRec pkg_store_ns_rec_session;` 并返回其地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `PkgStoreNs::pkgo_copy_tree` 的 `PkgStoreNsRec::get()` 调用面不变；`impl PkgStoreNsRec` 的既有 static helper `pkgo_copy_tree_done` 与 `get()`、`impl ct_PkgStoreNsRecOps for PkgStoreNsRec` 的唯一实例方法 `pkgo_copy_tree_rec`、`pub struct PkgStoreNsRec { } use ct_PkgStoreNsRecOps` 与 7 个类型布局保持；上一片 `PkgShaNsRec` 的 function-local 持有槽、`g_hexd`/`g_sha_k`、`g_pkg`/`g_pat` 未动。本单元迁移后没有可变文件作用域数据定义。`PkgStoreNsRec` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__pkg_ct_pkgstorenrecops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十七片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`PkgStore.c` 仍 923 行；seed 两段自举重签仍为 144,500 行（仅 `PkgStore.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **103 → 102**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=102 scan=102 diff=0；`source-audit-baseline.tsv` 该文件 H3 **3 → 2**（only-down）。
  `pkg/PkgStore.type.ct` 的 (b) 文件作用域值定义 `static struct PkgShaNsRec g_ct_PkgShaNsRec;`（原 L449，文件内仅两处引用——文件级定义 + `PkgShaNsRec::get()` 的 `return &g_ct_PkgShaNsRec;`）删除，改为既有 `PkgShaNsRec::get()` 内 function-local `static struct PkgShaNsRec pkg_sha_ns_rec_session;` 并返回其地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `PkgShaNs::sha_collect` 的 `PkgShaNsRec::get()` 调用面不变；`impl PkgShaNsRec` 的既有 static inline `ror32` 与 `get()`、`impl ct_PkgShaNsRecOps for PkgShaNsRec` 的唯一实例方法 `sha_collect_rec`、`pub struct PkgShaNsRec { } use ct_PkgShaNsRecOps` 与 7 个类型布局保持；`g_ct_PkgStoreNsRec`（下一片）、`g_hexd`/`g_sha_k`、`g_pkg`/`g_pat` 未动。`PkgShaNsRec` 带**一个** trait impl：生成 C 的 vptr 静态初始化器（`__pkg_ct_pkgshansrecops_vptr`）进入 `get()` 内 function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十五片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行（含 vptr 初始化器）各 1 行、正好抵消，`PkgStore.c` 仍 923 行；seed 两段自举重签仍为 144,500 行（仅 `PkgStore.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **105 → 104**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=103 scan=103 diff=0（合并后 103）；`source-audit-baseline.tsv` 该文件 H3 **4 → 3**（only-down）。

- **SH-209 DG-09 阶段 II 第二十九片（并行；`TModule` 的 `g_tir` 收进既有 `TModule::get()` 内 function-local `static`）后的 live 校准**：
  `tir/TModule.type.ct` 的 (b) 文件作用域值定义 `static struct TModule g_tir;`（原 L252，文件内仅两处引用——文件级定义 + 既有 `TModule::get()` 的 `return &g_tir;`）删除，改为既有 `TModule::get()` 内 function-local `static struct TModule t_module_session;` 并返回其地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `TBuilder.type.ct:2441`、`LirExpect.type.ct:152`、`Lower.h.ct:930/1035` 的跨单元调用面不变；8 个 `impl TModule` 块的 5 static + 89 instance 成员（含 6 个 const view 与 `graph_has_cycle`）与 `TModuleTypes.type.ct` 的 6 字段布局保持；`TModule` 本单元无 trait impl，无 vptr 初始化器。因 `p85_inventory` 的 impl 头回溯限制，删除最后一条文件作用域语句后首个 impl 的头会被 `#define` 宏块污染，本片把既有 `namespace tir;` 一行移到宏块之后、首个 impl 之前（宏为预处理级，不改变符号/生成 C 行数；checker 钉住该终止符）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行各 1 行、正好抵消，`TModule.c` 仍 1653 行；seed 两段自举重签仍为 **144,500 行**（仅 `TModule.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **103 → 102**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=101 scan=101 diff=0（合并后 101）；`source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down）。

- **SH-209 DG-09 阶段 II 第三十片（并行；`TirEntry` 的 `g_tirentry` 收进既有 `TirEntry::get()` 内 function-local `static`）后的 live 校准**：
  `tir/TBuilder.type.ct` 的 (b) 文件作用域值定义 `static struct TirEntry g_tirentry;`（原 L3040，文件内仅两处引用——文件级定义 + 既有 `TirEntry::get()` 的 `return &g_tirentry;`）删除，改为既有 `TirEntry::get()` 内 function-local `static struct TirEntry tirentry_session;` 持有，设置 `tb = &g_tb` 后返回其地址。未新增类型/字段/方法/`char *`/goto，未新增 `get()`，`get()` 名/签名/可见性与 `Lower.h.ct:950/1048`、`LowerEntry.type.ct:167`、`Driver.h.ct:1445` 的跨单元调用面不变；同单元另一条 (b) `static struct TBuilder g_tb;`（下一片目标）保留不动；`TBuilder` 的 6 字段 / 14 方法（`TBuilderOps` 6 + `TBuilderDeclOps` 8）与 8 个类型布局保持；`TirEntry` 本单元无 trait impl，无 vptr 初始化器。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `get()` 内新增的 function-local static 行各 1 行、正好抵消，`TBuilder.c` 行数不变；seed 两段自举重签仍为 **144,500 行**（仅 `TBuilder.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **101 → 100**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=100 scan=100 diff=0；`source-audit-baseline.tsv` 该文件 H3 **2 → 1**（only-down，H5 14 保留）。
- **SH-209 DG-09 阶段 II 第三十片（`TypeInferHost` 的 `g_ti` 收进既有 `of()` 内 function-local `static`）后的 live 校准**：
  `semantics/TypeInfer.type.ct` 的 (b) 文件作用域值定义 `static struct TypeInferHost g_ti;`
  （原 L107，文件内仅两处引用——文件级定义 + 既有 `TypeInferHost::of()` 的 `g_ti.ty = tc;` /
  `return &g_ti;`）删除，改为既有 `TypeInferHost::of(struct TypeCheck *tc)` 内 function-local
  `static struct TypeInferHost type_infer_session;` 持有并返回地址；`of()` 每次调用仍执行
  `type_infer_session.ty = tc;`，保持同一对象随每次 tc 更新 `.ty` 的原语义。未新增
  get()/类型/字段/方法/`char *`/goto，无 D-116 形态；`of()` 名/签名/可见性与 8 个
  `TypeInferQuery` 入口的 `of(h)` 调用面不变；`TypeInferHost` 的 1 字段 `ty`、`use TypeInferRec;`
  与 8 个 trait 实例方法保持；`g_pkg`/`g_pat` 未动。`TypeInferHost` 带**一个** trait impl：
  生成 C 的 vptr 初始化器（`__semantics_typeinferrec_vptr`）进入 `of()` 内 function-local
  static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十九片同走
  `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：文件级全局行删除与 `of()` 内新增的
  带 vptr 初始化器的 function-local static 行各 1 行、正好抵消，`TypeInfer.c` 仍 2103 行；
  seed 两段自举重签仍为 **144,500 行**（仅 `TypeInfer.c` 与 manifest 变化，两轮逐字节一致）。
  `--class a` 仍 0，`--class b` **101 → 100**（baseline 130 不动，ratchet ok），
  `ns_stateful_types` 仍 15，`--register` rows=99 scan=99 diff=0（合并后 99）；
  `source-audit-baseline.tsv` 删除该文件 H3 1 行（only-down，H2 1 / H4 2 保留）。

- **SH-209 DG-09 阶段 II 捆绑片（D-119，`grammar/Expr.h.ct` 的 `g_tmpl`/`g_conv`/`g_scan`/`g_atom`/`g_postfix` 收进 `ct_expr_bind()` 内 function-local `static`）后的 live 校准**：
  `grammar/Expr.h.ct` 的 (b) 文件作用域值定义 `static struct ExprTemplate g_tmpl;` / `static struct ExprConvert g_conv;` / `static struct ExprScan g_scan;` / `static struct ExprAtom g_atom;` / `static struct ExprPostfix g_postfix;`（原 L346-350，同文件同宿主 `Expr`，D-119 单片 5 条）删除，改为既有 `ct_expr_bind()` 内 function-local `static` 会话 `tmpl_session`/`conv_session`/`scan_session`/`atom_session`/`postfix_session`，函数内这五个名字及 `g_chain` 上的 `&g_*` 引用改为局部变量地址；`g_chain`（L346）与 `g_expr`（L476）保持文件作用域、留给后续片。未新增 `get()`/类型/字段/方法/`char *`/goto，无 D-116 形态；五个宿主均带 trait impl，生成的 vptr 初始化器（`__grammar_exprtemplateops_vptr`、`__grammar_exprconvertops_vptr`+`__grammar_exprconvertargops_vptr`、`__grammar_exprscanops_vptr`、`__grammar_expratomops_vptr` 等、`__grammar_exprpostfixops_vptr` 等）从文件级 static 转入 `ct_expr_bind()` 内 function-local static（同 `emit_vptr_stmts` 路径）。发射 C **131272 → 131272（不变）**：5 个文件级全局块删除与 5 个带 vptr 初始化器的 function-local static 新增正好抵消（`Expr.c` 行数不变）；seed 两段自举重签仍为 **144,500 行**（仅 `Expr.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **99 → 94**（baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，`--register` rows=94 scan=94 diff=0；`source-audit-baseline.tsv` 该文件 H3 **7 → 2**（only-down；余下 H3 为 `g_chain`/`g_expr`）。
- **SH-209 DG-09 阶段 II 捆绑片（D-119；`Parser` 的 `g_tr`/`g_gen`/`g_en`/`g_imp`/`g_body` 收进 `ct_parse_bind()` 内 function-local `static`）后的 live 校准**：
  `grammar/Parser.h.ct` 的 5 条 (b) 文件作用域值定义（`g_tr`/`g_gen`/`g_en`/`g_imp`/`g_body`，原 L249–253）
  删除，改为既有 `ct_parse_bind(...)` 内 5 条 function-local static（`tr_session`/`gen_session`/
  `en_session`/`imp_session`/`body_session`），该函数内 30 条 slice 接线改为对应局部变量地址；
  `g_parse`/`g_parse_decl` 接线不变。未新增类型/字段/方法/get()、无 `char *`/goto、无 D-116 形态；
  5 个类型均带 trait impl，生成 C 的 vptr 初始化器随实例进入 function-local static（与
  `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 及第十二至三十片同走 `emit_vptr_stmts`）。
  发射 C **131272 → 131272（不变）**：5 条文件级全局行（含多行 vptr 初始化器）与 5 条 function-local
  static 行（含 vptr 初始化器）一一抵消，`Parser.c` 行数不变；seed 两段自举重签仍为 **144,500 行**
  （仅 `Parser.c` 与 manifest 变化，两轮逐字节一致）。`--class a` 仍 0，`--class b` **99 → 94**
  （5 条捆绑；与并行 Expr 捆绑片合并后 89；baseline 130 不动，ratchet ok），`ns_stateful_types` 仍 15，
  `--register` rows=89 scan=89 diff=0（合并后 89）；`source-audit-baseline.tsv` 该文件 H3 **8 → 2**（only-down，
  H4 4 / H5 45 保留）；`p88_metrics` 9/9。- **SH-209 DG-09 阶段 II 捆绑片（D-119；`Stmt.h.ct` 的 `g_agg`/`g_own`/`g_brace`/`g_assign`/`g_special` 收进 `ct_stmt_bind()` 内 function-local `static`）后的 live 校准**：
  `grammar/Stmt.h.ct` 的 5 条 (b) 文件作用域值定义（原 L250–254，同文件同宿主 `Stmt`）
  删除，改为既有 `ct_stmt_bind(...)` 内 5 条 function-local static（`agg_session`/`own_session`/
  `brace_session`/`assign_session`/`special_session`），该函数内 30 条 slice 接线改为局部变量
  地址；`g_stmt`（新 L4348）保留文件作用域、接线不变。未新增类型/字段/方法/get()、无
  `char *`/goto、无 D-116 形态；5 个类型均带 trait impl，生成 C 的 vptr 初始化器随实例进入
  function-local static（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 及
  第十二至三十片同走 `emit_vptr_stmts`）。发射 C **131272 → 131272（不变）**：5 条文件级
  全局块删除与 5 条带 vptr 初始化器的 function-local static 新增正好抵消，`Stmt.c` 行数不变；
  seed 两段自举重签仍为 **144,500 行**（仅 `Stmt.c` 与 manifest 变化，两轮逐字节一致）。
  `--class a` 仍 0，`--class b` **89 → 84**（baseline 130 不动，ratchet ok；与并行 EmitWriters
  捆绑片合并后由 lead 统一为 79），`ns_stateful_types` 仍 15，`--register` rows=84 scan=84
  diff=0；`source-audit-baseline.tsv` 该文件 H3 **6 → 1**（only-down，余下 H3 为 `g_stmt`）。
  H4 4 / H5 45 保留）；`p88_metrics` 9/9。
- **SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitWriters.h.ct` 的 5 条 `Emitter` slice 单例 → `writers_init()` 内 function-local `static`**
  （2026-12-30）：`emit/EmitWriters.h.ct` 的 `g_hoist`/`g_cond`/`g_init`/`g_expr`/`g_argtemp`（原 L518–522）
  删除，改为既有 `writers_init()` 内 5 条 function-local static（`hoist_session`/`cond_session`/
  `init_session`/`expr_session`/`argtemp_session`），函数内 10 条 `e`/`g_slices` 接线与
  `expr_session.bypass_node = -1` 改为局部变量。`static struct EmitSlices g_slices;` **保留文件作用域**
  （全文 896 处引用，876 处在 `writers_init()` 之外，无既有访问器、Emitter 无 `slices` 字段），本片不迁；
  其余 14 条 slice 单例与 `g_own_host`/`g_body_hook` 不动。未新增类型/字段/方法/get()、无 `char *`/goto、
  无 D-116 形态；5 个宿主均带 trait impl，trait vptr 初始化器随实例进入 function-local static
  （既有 `emit_vptr_stmts` 路径）。发射 C **131272 不变**（`EmitWriters.c` 17 行增 / 17 行删，
  行数不变）；seed 两段自举重签仍为 **144,500 行**（仅 `EmitWriters.c` 与 manifest 变化），
  `check-seed` 两轮逐字节。`--class a` 0、`--class b` **89 → 84**（5 条捆绑；baseline 130 不动，ratchet ok）、
  `ns_stateful_types` 15、`--register` rows=79 scan=79 diff=0（合并后 79）；source-audit baseline 该文件 H3 **22 → 17**；
  `p88_metrics` 9/9。新增 `tools/emitslices_state_check.py`（38 例自测）+ `test/ast/p209_emitslices_state.sh`
  接 `check-ast`；`tools/emit_backptr_check.py` 的 5 个持有槽名同步为 `*_session`。前 33 片探针的绝对
  `b/rows/scan` pin 同步为 84。
- **SH-209 DG-09 阶段 II 捆绑片（D-119）：`ParseEntry.h.ct` 的 5 条 hook 表 → `PeEntry::bind()` 内 function-local `static`**
  （2026-12-30）：`semantics/ParseEntry.h.ct` 的 `g_own`/`g_leak`/`g_probe`/`g_ty`/`g_extra`（原 L342–346）
  删除，改为既有 `PeEntry::bind()` 内 5 条 function-local static（`own_session`/`leak_session`/
  `probe_session`/`ty_session`/`extra_session`），52 条回调接线与 5 条 `g_sem.<slot> = &<session>;` 保持，
  `PsSem::bind(&g_sem)` 保持；`static struct PsSem g_sem;` 保留文件作用域（留给后续片）。未新增类型/
  字段/方法/get()、无 `char *`/goto、无 D-116 形态；5 宿主为纯回调表（无 trait impl/无 vptr）。
  发射 C **131272 不变**（`ParseEntry.c` 64 行增 / 64 行删，行数不变）；seed 两段自举重签仍为
  **144,500 行**（仅 `ParseEntry.c` 与 manifest 变化），`check-seed` 两轮逐字节。`--class a` 0、
  `--class b` **79 → 74**（5 条捆绑；baseline 130 不动，ratchet ok）、`ns_stateful_types` 15、
  `--register` rows=74 scan=74 diff=0；source-audit baseline 该文件 H3 **6 → 1**；`p88_metrics` 9/9。
  新增 `tools/peentry_state_check.py` + `test/ast/p209_peentry_state.sh` 接 `check-ast`。前 34 片探针的
  绝对 `b/rows/scan` pin 同步为 74。

- **SH-209 DG-09 阶段 II 捆绑片（D-119）：`Module.h.ct` 的 5 条 slice 单例 → `slices_init()` 内 function-local `static`**
  （2026-12-30）：`build/Module.h.ct` 的 `g_paths`/`g_scan`/`g_layout`/`g_modunits`/`g_cc`（原 L342–346）
  删除，改为既有 `Module::slices_init()` 内 5 条 function-local static（`paths_session`/`scan_session`/
  `layout_session`/`modunits_session`/`cc_session`），10 条接线（5 条 `.m = (struct Module *)self;` +
  5 条 `g_mslices.<slot> = &<session>;`）改为局部变量；`g_mslices` 保留文件作用域（178 处引用），
  `g_options`/`g_build`/`g_load`/`g_finish`/`g_module` 留给后续片。未新增类型/字段/方法/get()、无
  `char *`/goto、无 D-116 形态；5 宿主均带 trait impl（19/11/8/12/3 实例方法），trait vptr 随实例进入
  function-local static（既有 `emit_vptr_stmts` 路径）。发射 C **131272 不变**（`Module.c` 行数不变）；
  seed 两段自举重签仍为 **144,500 行**（仅 `Module.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  `--class a` 0、`--class b` **74 → 69**（5 条捆绑；baseline 130 不动，ratchet ok）、`ns_stateful_types` 15、
  `--register` rows=69 scan=69 diff=0；source-audit baseline 该文件 H3 **11 → 6**；`p88_metrics` 9/9。
  新增 `tools/moduleslices_state_check.py` + `test/ast/p209_moduleslices_state.sh` 接 `check-ast`，并同步
  `tools/module_backptr_check.py` 的 5 个 BINDINGS 名。前 35 片探针的绝对 `b/rows/scan` pin 同步为 69。

- **SH-209 DG-09 阶段 II 捆绑片（D-119 尾片）：`Module.h.ct` 余下 4 条 slice 单例 → `slices_init()` 内 function-local `static`**
  （2026-12-30）：`build/Module.h.ct` 的 `g_options`/`g_build`/`g_load`/`g_finish` 删除，改为既有
  `Module::slices_init()` 内 4 条 function-local static（`options_session`/`build_session`/`load_session`/
  `finish_session`），8 条接线改为局部变量；至此 9 条 slice 单例全部为 function-local static，仅剩
  `g_mslices` 与 `g_module` 两条文件作用域数据。未新增类型/字段/方法/get()、无 `char *`/goto、无 D-116 形态；
  4 宿主均带 trait impl（5/6/5/4 实例方法），trait vptr 随实例进入 function-local static（既有
  `emit_vptr_stmts` 路径）。发射 C **131272 不变**；seed 两段自举重签仍为 **144,500 行**（仅 `Module.c` 与
  manifest 变化），`check-seed` 两轮逐字节。`--class a` 0、`--class b` **69 → 65**（4 条捆绑；baseline 130
  不动，ratchet ok）、`ns_stateful_types` 15、`--register` rows=65 scan=65 diff=0；source-audit baseline
  该文件 H3 **6 → 2**；`p88_metrics` 9/9。新增 `tools/moduleslices2_state_check.py` +
  `test/ast/p209_moduleslices2_state.sh` 接 `check-ast`，同步 `tools/module_backptr_check.py` 的余下 4 个
  BINDINGS 名并扩 `tools/moduleslices_state_check.py` / `test/ast/p209_moduleslices_state.sh` 覆盖 9 宿主。
  前 36 片探针的绝对 `b/rows/scan` pin 同步为 65。

- **SH-209 DG-09 阶段 II 捆绑片（D-119）：`Symbols.type.ct` 的 4 条 registry template 单例 → `Symbols::new()` 内 function-local `static`**
  （2026-12-30）：`symbols/Symbols.type.ct` 的 `g_tmpl_reg_template`/`g_inst_reg_template`/
  `g_impl_reg_template`/`g_adt_reg_template`（原 L1480–1483）删除，改为 `Symbols::new()` 内 4 条
  function-local static（`tmpl_reg_template_session`/`inst_reg_template_session`/
  `impl_reg_template_session`/`adt_reg_template_session`），4 条 `p->registries.<slot> = <session>;` 拷贝
  语义不变。`g_symbols_template` 保留文件作用域（函数局部化会让 LIR seam `--ir=on` 多发 4 条嵌套 vptr
  初始化器、`test/ir/run.sh` 红），另有 3 条跨方法引用也保留。未新增类型/字段/方法/get()、无 `char *`/
  goto、无 D-116 形态；4 宿带 trait impl，trait vptr 随实例进入 function-local static。发射 C **131272
  不变**；seed 两段自举重签仍为 **144,500 行**（仅 `Symbols.c` 与 manifest 变化），`check-seed` 两轮逐字节。
  `--class a` 0、`--class b` **65 → 61**、`ns_stateful_types` 15、`--register` rows=61 scan=61 diff=0；
  source-audit baseline 该文件 H3 **8 → 4**；`p88_metrics` 9/9。新增 `tools/symbolstemplates_state_check.py` +
  `test/ast/p209_symbolstemplates_state.sh` 接 `check-ast`。前 37 片探针的绝对 `b/rows/scan` pin 同步为 61。

- **SH-209 DG-09 阶段 II 捆绑片（D-119）：`ExprTypes.h.ct` 的 2 条 host 单例 → `ExprTypesHost::get()` 内 function-local `static`**
  （2026-12-30）：`grammar/ExprTypes.h.ct` 的 `g_expr_types`（原 L254）/`g_chk_host`（L257）删除，改为
  `ExprTypesHost::get()` 内 2 条 function-local static（`expr_types_host_session`/`chk_host_session`），7 条
  ChkHost 回调接线、`TypeChkNs::chk_bind(&chk_host_session);` 与 `return &expr_types_host_session;` 保持。
  未新增类型/字段/方法/get()、无 `char *`/goto、无 D-116 形态；`ExprTypesHost` 带 trait impl 走既有
  `emit_vptr_stmts`；`ChkHost` 纯回调表。`--class a` 0、`--class b` **61 → 59**、`ns_stateful_types` 15、
  `--register` rows=59 scan=59 diff=0；source-audit baseline 该文件 H3 **2 → 0**。新增
  `tools/exprtypes_state_check.py` + `test/ast/p209_exprtypes_state.sh` 接 `check-ast`。前 38 片探针的绝对
  `b/rows/scan` pin 同步为 59。

- **SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitWriters.h.ct` 第二批 5 条 slice 单例 → `writers_init()` 内 function-local `static`**
  （2026-12-30）：`g_inl`(518)/`g_exprkind`(519)/`g_call`(520)/`g_calltail`(521)/`g_try`(522) 删除，改为
  `writers_init()` 内 5 条 function-local static（`inl_session`/`exprkind_session`/`call_session`/
  `calltail_session`/`try_session`），10 条接线改为局部变量；`g_slices` 与其余 9 条 slice 单例保留文件
  作用域。5 宿主均带 trait impl（12/26/6/4/2），trait vptr 走既有 `emit_vptr_stmts`。发射 C **131272 不变**；
  seed 两段自举重签行数不变，`check-seed` 两轮逐字节。`--class a` 0、`--class b` **59 → 54**、
  `ns_stateful_types` 15、`--register` rows=54 scan=54 diff=0；source-audit baseline `EmitWriters.h.ct` H3
  **17 → 12**。新增 `tools/emitslices2_state_check.py` + `test/ast/p209_emitslices2_state.sh` 接 `check-ast`，
  并扩 `tools/emitslices_state_check.py` / `test/ast/p209_emitslices_state.sh` 覆盖 10 宿主。前 39 片探针 pin
  同步为 54。


- **SH-209 DG-09 阶段 II 收尾（DG09-TOZERO，2026-12-30）**：剩余 53 条 (b) 单例迁入 function-local
  static（捆绑片）；`Emitter.h.ct` 因迁移 helper 局部指针由 1848 → **1877** 行，发射 C 总量
  131272 → **131622**（净 +350：局部持有与字段/方法改动；`p88_metrics` 的 76 slice 清单
  (34/26/6/8/2) 与 io_cap 4096 不变，live 校准后 9/9）。seed 重签 144,500 → **144,911** 行。
  `--class a` 0、`--class b` **54 → 1**、`ns_stateful_types` **15 → 5**。
