# REF-3 O2 · `AmalgamWriter` 对象边界设计

| 项 | 值 |
| --- | --- |
| 范围 | `selfhost/ct-ast/build/RuntimeAmalgam.h.ct`（2,511 行、73 个自由函数、1 个空壳；O2 把单元更名为 `AmalgamWriter.h.ct`） |
| 基线 | `a27df26cf`（v1.4.0） |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 的字节、用户可见 C ABI |
| 依据 | [OO 单元评审 2026-12-07](../reviews/2026-12-07-oo-unit-decomposition-review.md) §4.7 · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) · [O0-a 审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) |
| 验收 | `python3 test/ref3/check_amalgam_object.py`；`check-goldens-ast.sh`；用户产物逐字节 |

## 1 现状（基线 `a27df26cf`）

- `struct RuntimeAmalgam { int unused; }`：空壳，无状态、无方法。
- 73 个顶层函数，全部是自由函数；其中 13 个 `pub ct_amalgam_*` 是单元的出口，
  另外 60 个是 `static` 文本/缓冲/裁剪 helper。
- 两段互不共享状态的职责挤在一个单元里：
  - **合并**（`ct_amalgam_{header,source,single,merge_*,free}`）：把每个单元的
    生成 C 合进 `--emit-c` 的两种产物；状态是 4 个输出段
    `head/user/prelude/rt`、3 张“只写一次”表 `defs/decls/pp`、`userrefs`；
  - **裁剪**（`ct_amalgam_trim_*`、`ct_amalgam_strip_tags`）：SH-133/LANG-53 的
    名字闭包，把不可达运行项与 vtable 槽删掉；状态是解析后的 item 表、
    roots/calls/values 名字集、keep/lib/drop 判定表。

## 2 目标对象

| 对象 | 落名 | 拥有的状态 | 不变量 |
| --- | --- | --- | --- |
| `AmalgamWriter` | `pub struct AmalgamWriter` + `impl AmalgamWriterOps` | 指向 4 输出段 + 3 去重表 + userrefs 的**指针**（状态块 `ct_amal_merge` 归 ABI 调用方或入口适配器的局部记录）、`inited` | 同一 name/text/pp 只写一次；段顺序 head→prelude→rt；`dispose` 后字段全零；`adopt` 只把指针指向调用方块，不复制文本 |
| `AmalgamBuf` | `struct ct_amal_buf` + `impl AmalgamBufOps` | `p/len/cap` | 始终 NUL 结尾；`reserve` 只在不足时增长；`load` 读整个文件、`save` 写整个缓冲；`same` 逐字节比较 |
| `AmalgamList` | `struct ct_amal_list` + `impl AmalgamListOps` | `v/n/cap` | 每项 `text`/`name` 各自拥有；`has_*` 按当前表内容回答；`dispose` 释放每个 item |
| `ct_AmalgamTrim` | `pub struct ct_AmalgamTrim` + `impl AmalgamTrimOps` | `src/n`、`items/cnt`、指向 `roots/calls/values` 的指针、`keep/lib/drop`、`out/vt_only/mode/vt_changed` | 一次 `run` 只处理一个源码文本；keep 集单调（除 vtable 判定）；任何失败路径释放本次临时表；`out` 由调用方拥有 |
| `TrNames` | `struct ct_tr_names` + `impl TrNamesOps` | `v/n/cap`（名字集合） | 插入去重；`has_len` 与 `has` 同义；集合只增不减（除 `dispose`） |

纯数据记录（无方法、无状态行为）：`ct_amal_item`（一个生成 C 顶层项）、
`ct_tr_item`（裁剪解析出的一项）、`ct_amal_merge`（`AmalgamWriter` 的
状态块，同时是 13 个出口中 2 个的调用方可见记录）。

## 3 协作者图

```
ct_amalgam_* (13 个 ffi 薄适配)
   ├── AmalgamWriter ── ct_amal_merge { ct_amal_buf ×4, ct_amal_list ×3, userrefs }
   └── ct_AmalgamTrim ── ct_tr_names ×3, ct_amal_buf *out, ct_tr_item[]
纯文本 helper（16 个 ct-free: pure）被三者共用，不携带状态
```

- `AmalgamWriter` 只做合并；它不读 AST、不裁剪。
- `ct_AmalgamTrim` 只做名字闭包；它不决定哪个文件是 runtime，也不写产品布局。
- 两者通过 `ct_amal_buf` 交接文本，不共享可变状态。
- 文件列表、drop 表是**每次调用的输入**，不是对象状态；不塞进对象（它们由
  `Module` 决定，见 `Module.h.ct` 的 `br_amalgam`）。裁剪的 roots/文件集合
  由单次 `run` 持有。

## 4 自由函数政策（`free_fn_check` 未落库时的结构夹具口径）

基线 73 → 目标 29：

| 类别 | 数量 | 约束（由 `test/ref3/check_amalgam_object.py` 断言） |
| --- | ---: | --- |
| `ffi`：13 个 `pub ct_amalgam_*` | 13 | 签名与基线逐字相同；每个 ≤ 15 行；恰好一次对象方法调用；不做业务判断 |
| `pure`：文本/字符 helper | 16 | 只依赖参数、无 I/O、无 `g_`/`self->`；`amal_space/ident*`、`norm_eq`、`item_name`、`strip_attr`、`is_keyword`、`text_is_*`、`next_item`、`seek_nl`、`item_copy`、`amal_dup`、`tr_is_ident*`；行数 ≤ 300 |
| 其他（`factory`/`entry`/未标记） | 0 | 出现即红 |

`ct-free` 标签紧贴声明：`/* ct-free: ffi -- ... */`、`/* ct-free: pure -- ... */`。
纯 helper 保留的理由：它们逐字节扫描每个产物，改成 vtable 方法会让每个字符多一次
间接调用；它们不持有状态，不属于“自由函数宿主”。这与 SH-137 的
`pure`/`factory` 待签例外一致，O0-c 未签前由本报告显式登记并由 REV 复核。

`item_name` / `text_is_forward` / `text_is_type` 的 4 KiB scratch 仍取自
`program::prog_alloc`（与基线一致），不新增 C 风格固定缓冲，`dogfood` 的
`fixed_buf`/`array_field` 棘轮不动；pure 指“无对象/文件级状态、无 I/O、
确定性”，分配器 scratch 不改变这一判定。

## 5 出口与 C ABI

13 个 `pub ct_amalgam_*` 的名称与参数列表**逐字保留**，函数体只做
“构造/接管对象 → 一次方法调用 → 释放/写回”。因此：

- 单元导出的 C 函数集合与签名不变（结构夹具逐条比对基线签名表）；
- 用户可见 ABI 指生成 C 的 `ct_runtime`/用户符号与 `--emit-c` 产物，基线
  `selfhost/check-goldens-ast.sh` 与 `test/ref3/check_amalgam_object.py` 的
  固定哈希共同钉住；
- 两个调用方可见记录 `struct ct_amal_merge`/`struct ct_amal_buf` 因新增
  `use` 方法而多出 trait vptr 字段：它们是编译器内部状态块，仓内无 C 消费者，
  不是用户 ABI；`ct_amalgam_*` 的签名与语义不变。此项在报告“未完成/边界”节登记。

## 6 分片与红绿

| 片 | 交付 | 单独回滚 |
| --- | --- | --- |
| M0 红 | `test/ref3/check_amalgam_object.py`：结构（stage 1 合并 / stage 2 裁剪）+ 4 组产物哈希 characterization | 只删测试文件 |
| M1 | 合并侧：`AmalgamBuf/AmalgamList/AmalgamWriter`；13 个 ffi 适配；清 `RuntimeAmalgam` 空壳 | `git revert` 该提交 |
| M2 | 裁剪侧：`TrNames/ct_AmalgamTrim`；`tr_trim_core` 的本地工作集收进对象 | 同上 |

每步都要求 `check-goldens-ast.sh` 与固定哈希全绿；任一步不绿即停在该片，
不把后续片混进同一提交。

## 7 不做什么

- 不改合并/裁剪算法（包括 `pp_seen` 与 `text_seen_norm` 的等价合并只在两者
  函数体逐字相同时进行，且由夹具覆盖）；
- 不拆 `tr_trim_core` 的判定逻辑（本次只把状态搬进对象；拆分是后续 O2b）；
- 不新增/删除生成 C 的项、不调顺序、不改空白折叠；
- 不 bump 版本、不打 tag、不 push。
