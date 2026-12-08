# REF-3 O2 · `AmalgamWriter` 对象化执行报告

| 项 | 值 |
| --- | --- |
| 范围 | 合并侧 `AmalgamWriter` + 裁剪侧 `ct_AmalgamTrim`；空壳 `RuntimeAmalgam` 清除 |
| 基线 | `a27df26cf`（v1.4.0） |
| 分支 | `issue/ref3o2` |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 设计 | [ref3-o2-amalgam-design.md](ref3-o2-amalgam-design.md) |
| 验收 | `python3 test/ref3/check_amalgam_object.py`；`selfhost/check-goldens-ast.sh`；`selfhost/check-all.sh` |

## M0 红（结构 + 4 组产物哈希）

`test/ref3/check_amalgam_object.py` 落库时在基线 `a27df26cf` 上运行：
`FAIL (20 of 26)`，结构侧 20 项红；行为侧 3 项绿（12 个产物哈希与基线一致）。
红证的完整原始输出在 `171329730` 的提交正文。

结构侧分两段：`--stage 1` 只判合并侧（M1 可单独转绿），`--stage 2`（默认）
再加裁剪侧与自由函数总账；`--behaviour-only` 只跑四组产物哈希。

## M1 合并侧（`0b0cd049f`）

- 单元更名 `build/RuntimeAmalgam.h.ct` → `build/AmalgamWriter.h.ct`；
  `struct RuntimeAmalgam { int unused; }` 空壳删除，`AmalgamWriter` 成为主类型
  （`ct_amal_*` 记录仍按 `ct_` 前缀作附属类型）。
- `AmalgamWriter` 以指针持有 `head`/`user`/`prelude`/`rt` 四段、
  `defs`/`decls`/`pp` 三张只写一次表与 `userrefs`（状态块 `ct_amal_merge`
  归 ABI 调用方或入口适配器的局部记录），另有 `inited`；
  `merge_header_to`/`header`/`merge_source_to`/`source`/`single` 及其合并规则
  （`merge_pp`/`put_types`/`uses_by_value`/`merge_single_header`/`contains`/
  `drop_name`/`include_name`/`pp_marker`/`pp_guard`）都是方法；
  `adopt`/`release` 是 ABI 状态块的接管/写回。
- `ct_amal_buf`/`ct_amal_list` 成为协作者对象：`reserve`/`put`/`cat`/`line`/
  `load`/`save`/`same` 与 `add`/`has_name`/`decl_seen`/`has_text`/`has_tag`；
  `read_all`/`write_all` 并入 `load`/`save`，所有对象的 `memset` 改为 `init()`
  （trait vptr 必须保留）。
- 13 个 `pub ct_amalgam_*` 签名逐字不动，函数体成为薄适配；16 个文本/字符
  helper 保留为自由函数并标 `ct-free: pure`（无状态、无 I/O；
  `item_name`/`text_is_*` 改用栈缓冲，不再碰 program arena）。
- `item_seen` → `has_name`；`pp_seen` 与 `text_seen_norm` 函数体逐字相同，
  合并为 `has_text`；`decl_seen` 保留“文本或名字”判定。算法未改。

## M2 裁剪侧（提交见 §最终结果）

- `ct_tr_names` 成为名字集合对象（`init`/`dispose`/`add`/`has`/`has_len`/
  `add_idents`/`add_vtable_idents`/`add_calls`/`word_in`）。
- `ct_AmalgamTrim` 拥有一次 SH-133 闭包的全部状态：解析后的 `items/cnt`、
  指向 `roots/calls/values` 三张名字集的指针、`keep/lib/drop` 判定表、`out`、
  `mode`、`vt_only`、`vt_changed`；`run` 保留原 `tr_trim_core` 的标记-清除本体
  （仍 ≤300 行，判定逻辑不拆），`parse`/`items_free`/`static_fn_*`/
  `items_have_def`/`vtable_*` 为方法，`trim_file`/`trim_units`/`trim_vtables`/
  `trim_single`/`trim_compile`/`trim_user`/`strip_tags` 为入口方法。
- 7 个 `ct_amalgam_trim_*`/`ct_amalgam_strip_tags` 成为薄适配；裁剪侧的
  自由函数归零。

## M2b LIR 修正（`edd8e35f3`）

`check-ast` 的 ir self-host 段发现：`--ir=on` 自举树与默认树在
`AmalgamWriter.c` 的 6 个入口函数上不同。原因是 LIR seam 只打印局部对象
自身的 vptr 初始化，不打印**值字段**里的嵌套 vptr（`w.m.head.__vptr`）；
而默认发射器会打印。用户产物逐字节不受影响，但自举树必须一致。

修正：两个对象改为**指针协作者**（`AmalgamWriter` 持有 4 段 + 3 表 +
userrefs 的指针；`ct_AmalgamTrim` 持有三个名字集的指针），状态块与名字集
由调用方/适配器的局部记录持有。局部对象只剩自身 vptr，LIR 与默认发射器
一致；`--ir=on` 自举树逐字节相同（`test/ir/run.sh` 17 checks OK）。
同一提交把 pure helper 的 scratch 从栈缓冲改回 `program::prog_alloc`：
dogfood 的 `build.fixed_buf`/`array_field` 棘轮恢复基线（10/12），
不新增 C 风格缓冲。

## 最终对象与自由函数

| 对象 | 落名 | 状态 |
| --- | --- | --- |
| `AmalgamWriter` | `pub struct AmalgamWriter` + `impl AmalgamWriterOps` | 合并状态（指针协作者）+ 17 个合并/适配方法 |
| `AmalgamBuf` | `struct ct_amal_buf` + `impl AmalgamBufOps` | 输出段 / 文件读写 / 字节比较 |
| `AmalgamList` | `struct ct_amal_list` + `impl AmalgamListOps` | 去重表 |
| `ct_AmalgamTrim` | `pub struct ct_AmalgamTrim` + `impl AmalgamTrimOps` | 裁剪状态 + 13 个方法 |
| `TrNames` | `struct ct_tr_names` + `impl TrNamesOps` | 名字集合 |

自由函数 **73 → 29**：13 个 `ffi`（`ct-free: ffi`，每个 ≤20 行、恰好一次对象
调用）+ 16 个 `pure`（`ct-free: pure`，无状态字节扫描）。`free_fn_check` 尚未
落库（`tools/gates/free_fn_check.py` 不存在），本轮按 O0-b 设计 §6 的口径用
`test/ref3/check_amalgam_object.py` 作结构夹具：13 个导出 + 白名单 pure，
其余任何一个自由函数出现即红。

## 不变量落点

- 合并：同一 name/text/pp 只写一次（`has_name`/`has_text`/`decl_seen`）；
  段顺序 `head → user/prelude → rt` 由 `source`/`single` 固定；
  `dispose` 后字段全零；`adopt/release` 只搬指针、不复制文本。
- 裁剪：一次 `run` 只处理一个源码文本（开头清空 `items/roots/calls/values`）；
  keep 集单调（vtable 判定除外）；任何失败路径走 `done:` 释放本次数组与
  `items`；`out` 归调用方。
- ABI：13 个 `pub ct_amalgam_*` 的名称与参数列表逐字保留（夹具逐条比对
  基线签名表）；用户可见产物由 33 个 goldens 与 12 个固定 sha256 钉住。

## 逐字节证据

`test/ref3/check_amalgam_object.py` 的四个 case 覆盖四个入口组合：

| case | 入口 | 固定产物 |
| --- | --- | --- |
| S1 | `ct --emit-c`（`merge_single` + `trim_compile`） | `out.c` |
| S2 | `ct build --emit-c=single`（`single` + `trim_single` + `strip_tags`） | `greeter.c` |
| S3 | `ct build --emit-c=multi`（`header`/`source` + `trim_units`/`trim_vtables`/`trim_user`/`trim_runtime`） | `main.c`、`ct_runtime.c/.h` |
| S4 | 默认 `ct build`（`trim_user`/`strip_tags` + SH-135） | `greeter.c`、`Vec.c`、`String.c`、`Str.c` 及三个 `.h` |

12 个 sha256 与基线完全一致；S4 产物仍按 `greeter.expected.out` 运行。
`selfhost/check-goldens-ast.sh`（`CT_C_BOUNDARY=allow`）33/33。

## 门禁（最终状态）

| 门禁 | 结果 |
| --- | --- |
| `check-seed`（gate 13） | OK：123 `.c` + 125 `.h`，两轮重建逐字节、手改负例红 |
| `check-goldens-ast`（gate 12） | 33/33 |
| `check-ast`（gate 8） | **1860 passed, 0 failed, 7 skipped**（含 ir self-host、dogfood、goldens 探针） |
| `check-warnings`（gate 9） | 748 ok, 0 failed |
| `check-semantics`（gate 10） | 24 assertions |
| `test/docs/check-docs.py`（gate 11） | OK（6,062 links；5 份历史 review 的旧路径链接随更名更新） |
| `test/pkg/run.sh`（gate 7） | 168 passed, 0 failed |
| `test/security/run.sh`（gate 14） | 10 PASS, 0 EXPECTED-FAIL |
| `check-sanitizers` | 712 checks, no sanitizer report |
| `test/run.sh`（gate 1） | 4 passed |
| `test/ast/lib_contract.sh`（gate 15） | 27 checks |
| `test/ir/run.sh` | OK（17 checks；`--ir=on` 自举树逐字节） |
| `tools/dogfood_metrics.py --check` | OK（16 domains，固定缓冲棘轮回基线） |
| `test/ast/p88_metrics.sh` | 9 passed（emitted C 49115 → 155630，pin 已更新） |
| `test/ref3/check_amalgam_object.py` | OK（26 checks） |

## 提交

| 提交 | 内容 |
| --- | --- |
| `2804ae42e` | O2 设计文档 |
| `171329730` | M0 红：结构断言 + 4 组产物哈希（红证在正文） |
| `0b0cd049f` | M1：合并侧 `AmalgamWriter`，空壳清除，单元更名 |
| `a8b840f3a` | 夹具修正：`char *name` 自由函数也计数（基线 73） |
| `ac1449527` | 更名后的历史 review 链接 |
| `131b0e16b` | M2：裁剪侧 `ct_AmalgamTrim`，自由函数 73→29 |
| `edd8e35f3` | M2b：指针协作者（LIR 自举树逐字节）+ dogfood 棘轮复位 |

## 未完成 / 边界

1. **`free_fn_check` 未落库**：按 O0-b §6 的规格由结构夹具替代；`pure`
   类别仍需 O0-c 签字（本报告按用户本轮授权先执行，REV 复核）。
2. **`run` 仍是单方法**（≤300 行）：本轮只把状态搬进对象，没有拆判定阶段；
   拆分列为 O2b，避免与逐字节目标同时动。
3. **两个内部状态记录多出 trait vptr**（`ct_amal_merge`/`ct_amal_buf`）：
   它们是编译器内部记录，仓内无 C 消费者；用户可见 C ABI 由签名表 + goldens
   + 固定哈希钉住，不受影响。对象以指针持有协作者也是 LIR seam 的硬约束。
4. **单元文件更名**带来 5 份历史 review 的旧路径链接更新（`#L` 行锚改为
   文件链接）；`battle/**` 与历史提交未改。
5. **未 push、未 bump、未打 tag**（任务约束）。
