# 变更日志 / Changelog

> 本文件记录已打 tag 的版本；中文为准，命令与标识符保持原样。

## v1.9.0（2026-12-22）

> minor：**SH-225 字符串转换 API 对称化**（USER 2026-12-19 裁定）。API break + 语言行为
> 新增（参数位隐式转换），按 D-49② 走 MINOR 发版，不占 PATCH（V-2）。

### 变更（API break）

- **C1**：删除 `Str::as_str()`（恒等，无意义）；`as_str` 专名化给跨类型出视图。
- **C3 / C4**：`Str::cstr()`、`String::cstr()` 改为 **`to_char_str(char *buf, int cap)`**
  栈缓冲形态——调用方传缓冲，返回写入长度，`cap` 不足返回 -1；**调用方不再 `free`**
  `cstr()` 的堆分配。
- **C5**：新增 **`CharStr::as_str()`**——视图，一次 `strlen` 构造 `{ptr, len}`，补齐三类型
  对称缺口。
- **C6**：新增 **`CharStr::to_string()`**——一跳 owning 拷贝，替代
  `Str::from_char_str(p).to_string()` 两跳。
- **C2**（battle `s225-c2-tostring` 裁定）：`String::to_string()` 保留当前**深拷贝**
  语义（`ct_str_alloc`）；“恒等删除”前提撤销，命名/迁移待另立卡。

### 语言行为新增

- **C8**：**参数位隐式转换**——形参为 `Str` 时，`String` / `CharStr` 实参在编译期自动插入
  视图转换，`do_some(Str s)` 直收三类型。**仅限参数位**；返回值/赋值/存储位不隐式。
  **拥有方向（`Str` → `String`/`CharStr`）永久显式**——隐式分配会架空 SH-150 所有权契约。
  完整生命周期/悬垂诊断仍归 LANG-62。
- **C7**：`docs/language-spec.md` 字符串章节新增最佳实践段（三类型分工表 + `as_`/`to_`
  约定 + 隐式转换规则 + 「优先 `Str` 形参 / `CharStr` 出口」口径）。

### 证据

- `bash selfhost/check-all.sh` → `check-all: OK (16 hard gates green)`
- `bash selfhost/check-ast.sh` → 1908 passed / 0 failed / 6 skipped
- `bash test/ast/sh225_c56.sh ./.temp/p1/ct` → `sh225_c56: OK`
- `bash test/ast/sh225_c8.sh ./.temp/p1/ct` → `sh225_c8: OK`
- goldens / lib-contract 已重 pin。

## v1.8.1（2026-12-19）

> patch：**v1.8.0 之后首个实际 tag/Release**。按 D-50 将原 CHANGELOG-only 的 v1.8.1（SH-202）
> 与 v1.8.2（SH-205）重排并入本版；同时纳入 M1 提前收口的 SH-155（core OOM 统一 abort）、
> SH-165/166（运行时格式串 / CharStr 容量）及同批已修未发版项。
>
> 历史注记：v1.8.1/v1.8.2 两条 CHANGELOG-only 号从未打 tag；D-49 的“v1.8.3 批量发版”由 D-50 取代。

### 修复

- **SH-205（原 v1.8.2）**：`em_mc_aux9` / `em_mc_aux11` 的 `pann` 参数注解缓冲区 4 处早退未
  `free`；改为统一 `rc = -1; goto done;` 出口释放（CWE-401），成功路径不变；
- **SH-202（原 v1.8.1）**：`pir_write_index` 的 `fflush(f) != 0 || fclose(f) != 0` 短路改为
  两路都求值并关闭（CWE-775）；
- **SH-155**：core 的 `String`/`Str`、`Vec`、`Map`、`U16String` 分配失败统一 `abort()`，不再
  返回空句柄或半增长容器；新增 `test/memory/sh155_oom/` 注入夹具；
- **SH-165 / SH-166**：运行时 `Str`/`String` 格式串拒绝；`CharStr.fill`/`copy_from`/`move_from`
  增加容量约束；
- **SH-203**：`LowerTypes` 初始化重写的越界修复；
- **SH-217**：冻结 seed 改用两步自举重签，`check-seed` 增加种子/源码版本同步断言；
- **SH-223**：audit S1b `features` 的 F-ID 计数按 D-46 路线 C 交付。

### 证据

- `bash selfhost/check-all.sh` → `check-all: OK (16 hard gates green)`
- `bash selfhost/check-seed.sh` → OK（两轮 byte-identical；含种子/源码版本同步断言）
- `bash selfhost/check-goldens-ast.sh` → 33/33、sh130 4/4
- `sh test/memory/sh155_oom/run.sh ./.temp/p1/ct` → `sh155oom: OK`
- 各修复的红/绿原始输出见对应 issue 卡。

## v1.8.0（2026-12-16）

> minor：**`v1-PH-8` 收口** —— LANG-73 编译器支持面（`.type.ct` / `.trait.ct` 文件类型
> 家族的形态硬错）+ OO 门禁子节灰度。语言面新增，非缺陷修复（V-2：phase 内新功能
> 不占 PATCH）。

### 新增

- **文件类型家族形态硬错（LANG-73 急件包 item 1a）**：`.type.ct` 单元不得定义函数
  （`error: a .type.ct unit cannot define a function`）；`.trait.ct` 单元只能声明
  trait（`error: a .trait.ct unit may only declare traits`）；同目录同 base 的
  `X.h.ct` 与 `X.type.ct` 并存报 ambiguous，不静默择一。复用既有诊断出口，
  **不新增诊断码**；
- **本地硬门禁链扩展（D-099 方案 C 余项）**：`check-all.sh` 新增三个编号块——
  `13d` libc 直调棘轮（SH-194）、`13e` TSan 线程契约负例（TEST-34）、
  `13f` 接线负例聚合（E8-5 / SH-194 / TEST-34）。三块均走既有 banner 机制，
  `run_gate` 计数保持 11（`test/docs/check-docs.py` 以该计数与四处文档比对）。

### 修复

- `pkg/PkgStore.h.ct` 的 `sha_collect_rec` 把 lstat 失败、排除集命中、symlink 硬错
  三处早退合并到单一 `release:` 出口，`free(` 由 31 回到 25（SH-177 的 fix 遗留）；
- `tools/gates/libc-ratchet-baseline.tsv` 同步下调 `PkgStore.h.ct` pin 27 → 25；
- `check-goldens-ast.sh` 对裸 ct-ast（非包装件）fail-fast 并给出正确调用方式，
  不再印 6 条 strict-boundary 伪红（D-23②）；
- `p88_metrics.md` 的 `emitted_after` 按双编译器实测重 pin 191152 → 191151（D-23①）。

### 门禁与夹具

- `test/gates/` 新增 `sh194_libc_ratchet_wiring.sh`（6 检）、`test34_tsan_wiring.sh`（8 检）；
  `s701_oo_negative_wiring.sh` 第 5 检原为**空断言**（`if`/`elif` 条件逐字相同），已改为
  真执行检测器；
- `test34_tsan_negative.sh` 修 fail-open：调用方给了不可执行的编译器时由 `skip` 改为**红**；
- `test/goldens/codegen/` 重生成：S6-01 去前缀后的 `ct_buf`→`Buf`、`ct_str_hdr`→`StrHdr`
  （38 处纯符号改名，行数不变，行为一致；battle `codegen-golden-drift-1`）。

### 收口证据

```console
$ bash selfhost/check-seed.sh
check-seed: OK (126 .c + 128 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash selfhost/check-all.sh
check-all: OK (15 hard gates green)
$ bash tools/check.sh g0 / g1 / g4 / g6 / g8 / g9
（全 rc=0）
```

### 已知问题

- 源快照自举：`v1.7.12`～`v1.7.16` 的 tag 源码不能自举（SH-213），见
  `AGENTS.md` 偏离 `released-tag-source-unbootstrappable`；本版起收口前须跑
  `git archive <tag> | tar -x && 种子自举` 作为发布判据。

## v1.7.18（2026-12-16）

> patch：**LANG-72 `?` 对 owning payload 的 over-retain**（P1）——`?` 的错误边把
> `qt.err` 浅拷贝到 `_ct_eN`、清零 `qt`、再调 `Result::err(_ct_eN)`；`err()` 工厂
> 又 retain 一次，而 `_ct_eN` 自己那次引用从未释放，载荷因此多活一份。

### 修复

- `emit/EmitWriters.h.ct` 的两处 `ety[0]` 分支改为「先物化
  `_ct_retN = ct_R_err(_ct_eN)`（返回值独占一份引用）→ `X_release(&_ct_eN)`
  → `return _ct_retN`」；`use Drop` 宿主的 host Drop 时序保持不变，只移到返回值
  物化之后；
- `emit/EmitterTry.h.ct` 的 `try_release_payload` 增加「整变量」形式（`field` 为空
  时发 `&tmp` 而不是 `&tmp.field`），对没有 `release` 方法的 payload（如 `Str`）
  自动跳过，避免发出不存在的符号。

### 证据

```console
$ bash test/ast/lang72_try_owning.sh <ct>      # 修前 refs=2 live=1
g ok=0 refs=1 live=1
g after release live=0
ok   error payload held once (refs=1)
ok   nothing leaks after release (live=0)
```

`check-ast` 1898 passed / 0 failed / 6 skipped；seed 126 .c + 128 .h 两轮逐字节。

**未覆盖**：值上下文 `T v = inner()?;` 的 host Drop（LANG-72 的 A2）与字段宿主
`h.slot?` 的 host Drop 分支不在本批范围，登记为后续项。

## v1.7.17（2026-12-15）

> patch：**SH-213 自举源码无法用种子编译**（P1）——`grammar/ExprTypes.h.ct`
> 的 `ck_type_text` 在 `cecde107e`（SH-193 g1 双门清零）里从文件级 static
> 改成实例方法，方法体内的 `self->` 自递归自举编译器解析不了，于是
> `gen-seed.sh` / `check-seed.sh` / `check-ast.sh` 全红。

### 修复

- `ck_type_text` 的递归体回到文件级 static core（`ct-free: callback`），
  `impl ExprTypesHost` 的同名方法委托给它；
- 合并 `ExprTypes.h.ct` 的两个 `impl ExprTypesHost` 块，删掉 `get()` 里重复的
  `return &g_expr_types;`；
- 红测试 `test/gates/sh213_bootstrap.sh`（impl 块数 + 单 return 双断言）。

### 已知问题（battle v1715-v1716-source-flag 裁定 B）

> **v1.7.12 至 v1.7.16 的源码快照不能自举**（`cecde107e` 起，见 SH-213）。
> 这些 tag 的**发布产物**（`bootstrap/ct-ast` 预编译种子 + `install.sh`）
> 不受影响，可正常安装使用；只有从这些 tag 的 `.ct` 源码自举构建才会失败。
> 从源码构建请用 **v1.7.17 及其后版本**。

### 附带

- **CI-23 回归修复**：`docs/tutorial.md`、`docs/tutorial.en.md` 的安装
  one-liner 仍钉 `v1.7.16`（不可自举的版本），现改钉 `v1.7.17`；
  `docs/README.en.md` 的版本行同步。该检查
  （`test/gates/ci23_seed_manifest_test.sh`）原先只在 `ci.yml` 里跑，
  按 AGENTS.md 8.3「本地先行，CI 收官」接入 `selfhost/check-all.sh`（gate 13b）。
- 57 个 `test/**/*.expected.[ch]` 与 `test/modules/p39_lib/lib.expected.abi.h`
  的生成物 banner 重钉到 v1.7.17。

## v1.7.16（2026-12-15）

> patch：**SH-178 `Parser` 类型容量超限**（B6b 三条之一，P1，OO S7-02 拆分
> 执行批 1，M0 窗裁定方案 A）——`grammar/Parser` 方法面 38 超过 type-cap
> only-down 基线，容量红线必须在链式语言面前收口（D-099 裁定二、D-14③）。

### 批 1：5 个零 self 静态迁往新单元 ParseUtilOps

- 实测首刀：`struct_name_text` / `pp_is` / `tmpl_raw_receiver` /
  `private_type_by_value` / `trait_default_edges` 均 `pub static` 且
  `self->` 依赖为 0（参数全量传入），整块迁往新单元
  `selfhost/ct-ast/grammar/ParseUtilOps.h.ct`（0 字段 host，PkgLockNs 先例，
  SH-207 初裁归 host 不新增 ns）；Parser 方法面 **38 → 33**，pin 同批收紧。
- 备料事实更正（随红提交 `b2c6dd422` 与 DDR `ParseUtilOpsRows1.md`）：
  「`trait_default_edges` 4053 行」为 span 启发式误测（实测 24 行）；
  `parser_out_*`/`check_*` 家族 owner 实为 ParseBody/ParseGeneric，
  不在 Parser 38 之列。38→≤20 终目标由批 2/批 3 对 6 个 parse trait 块
  重宿主承接（每块 87–242 个 `self->`，session 指针手术，续占 PATCH）。
- 发射名 `ct_grammar_Parser_<util>` → `ct_grammar_ParseUtilOps_<util>`：
  bootstrap 内部 ABI，非发布 ABI（S6-03② 先例已核）。
- 测试：红 `b2c6dd422`（rc=1 "grammar/Parser: methods 38 > pinned 33"，
  baseline `55d0028d1`）；实现 `84854663e` 转绿。seed→ct-ast 自举不动点
  逐字节；`test/ir/run.sh` 17/17；`check-seed` 两轮逐字节；
  oo-gates 4/4；全量 `check-ast` 1897 passed / 0 failed / 6 skipped。
- p88 度量重钉：发射 C 189182 → **189851**（+669，新单元自包含前言段）。
- `CTC_VERSION 1.7.16`；install.sh 默认 ref；README / docs/README /
  tutorial 安装 URL 与 p80–p82 版本探针同步；57 个 expected banner 重钉；
  seed 两段重钉（v1.7.16 banner）。

## v1.7.15（2026-12-15）

> patch：**installer/seed 供应链缺口**（CI-23，P1，供应链审计 P-5）——
> 文档推荐 `curl …/main/install.sh | sh`：脚本来自浮动分支，与被安装的
> 发布内容脱钩。（seed manifest 校验本体已由 SH-157 落地：install.sh 与
> seed-ct.sh 编译前强制校验 `bootstrap/MANIFEST.sha256` 并拒绝 symlink，
> 本批补机械证明与文档收口。）

### 文档钉 tag + 夹具锁行为

- README / README.en / tutorial / tutorial.en 的一键安装改为
  `raw.githubusercontent.com/samxxu/ct-lang/v<tag>/install.sh`，注明
  勿用浮动 main；发布工作流侧由 CI-22 的 check-seed/make-dist 链覆盖。
- 夹具 `test/gates/ci23_seed_manifest_test.sh`（`*_test.sh` 循环节自动跑）：
  pristine seed 通过、单字节篡改必拒、四文档 pin == `CTC_VERSION`。
  红 `3bc724e2f`（baseline `3452bd254`，4 FAIL），实现 `2374091e2`。
- `CTC_VERSION 1.7.15`；seed 重钉（v1.7.15 banner）；57 个 expected
  banner、p80-p82 与文档 pin 随 bump 同步。

## v1.7.14（2026-12-15）

> patch：**release 流水线绕过 dist/seed 检查**（CI-22，P1，供应链审计
> P-4）——`release.yml` 用未校验 glob 直接编译 seed、裸 `tar ct ctc` 打包
> （产物缺 `LICENSE`/`LICENSE.EXCEPTION`/`lib/core`），CI 所测与所发不是
> 同一产物；两次构建不可复现；无 attestation。

### 发布链改走审计过的生产者

- build job 顺序：`check-seed.sh`（gate 13）→ `make-dist.sh`（LICENSE +
  内置层 + 显式文件清单；GNU tar 下 `SOURCE_DATE_EPOCH`=tag 提交日期，
  mtime/属主/gzip 头归一，两次构建逐字节）→ 从**产物**解出 `./ct` 做
  版本与 smoke 断言 → `check-dist-install.sh --require` →
  `attest-build-provenance@v2.4.0`（`id-token: write` 仅此用途）。
- 删除 `bootstrap/ct-ast/*.c` glob 编译（SH-157 symlink 教训同源）。
- 负例：`test/gates/ci22_release_negative.sh` 注册进 `ci.yml`
  （结构 5 断言 + Linux/ZIG 在场时双构建逐字节断言）。
  红 `e9825fd47`（baseline `35134d10c`，5 FAIL），实现 `bd3ad4068`。
- `CTC_VERSION 1.7.14`；seed 重钉（v1.7.14 banner，两段 gen-seed 自洽，
  check-seed 两轮逐字节）；57 个 expected banner 与 p80/p81/p82 同步。

## v1.7.13（2026-12-15）

> patch：**`install.sh` 的 Next steps 指向安装后即删除的临时目录**（SH-212，
> P3）——v1.7.12 安装输出的示例 `ct build examples/01_greeter/greeter.ct`
> 是相对路径，只在解包期间存在，trap 清理后用户照做必失败。

### 安装器文案自足化

- `Next steps` 改为任意目录可直接执行的三条：`ct -h`、`ct --version`、
  `printf … > /tmp/hello.ct && ct /tmp/hello.ct -o /tmp/hello.c`；
  greeter 示例显式注明需先 `git clone`（源码树语境）。
- 同批小修：`mktemp` 前归一化 `${TMPDIR%/}`——macOS 的 `TMPDIR` 带尾斜杠，
  打印出 `T//ct-install.…` 双斜杠路径（无功能影响，展示整洁）。
- 纯文案：不新增选项、不改安装位置、不改下载来源（§2 行为变更闸不触发）。
- `CTC_VERSION 1.7.13`；seed 重钉（v1.7.13 banner）；57 个 expected banner
  重钉；`install.sh` 默认 ref 与 p80/p81/p82 版本探针同步。
- `red: n/a`（纯文案无行为面；缺陷证据=用户 2026-12-15 实跑输出，见
  [SH-212](issues/selfhost/sh212-install-next-steps-stale-path.md)）。

## v1.7.12（2026-12-14）

> patch：**AST 预言机路径对具名静态调用接收者求值两次**（SH-210，P2）——
> `P::get()->x1()` 形态在默认 LIR 路径正确物化（`_ct_tmpN` 声明并读用），
> 但 `CT_LIR=0` 的 AST 路径把接收者具名后仍在调用点内联重发 `ct_P_get()`：
> 临时量声明而不用（unused-variable），静态调用**求值两次**，两路径产物
> 逐字节不一致，破坏 SH-182 ③ 的单次求值承诺与 SH-131 自举不变式。

### em_mc_aux11 补具名短路

- 根因：`emit/EmitWriters.h.ct` 的 `em_mc_aux11`（静态方法调用发射器）缺
  `em_mc_aux9` 同款的 `text3` 短路——aux 分派早于通用检查，被 hoist 命名的
  静态调用在调用点仍按原始发射。
- 修复：头部补 `text3 && n != fails.raw_call` 守卫（发射具名临时量）；
  `emit_hoists` 声明自身的原始发射由 `fails.raw_call` 豁免，既有语料产物
  逐字节不变。
- 测试：`test/ast/sh182_static_recv.sh` 增补 SH-210 组：`CT_LIR=0` 与默认
  产物逐字节一致、接收者读用具名临时量。红提交 `f69d2a7ce`
  （baseline `6a1582b63`，`rc=1, "FAIL SH-210 AST path diverges from LIR"`），
  实现 `4c5182cf5`。
- `CTC_VERSION 1.7.12`；seed 重钉（v1.7.12 banner，吸收 S7-02 的
  PkgMigrateOps 拆分）；57 个 expected banner 重钉；
  链式 `T::get()->m()` 自此可正式采用（SH-182 ③ 的验收补全）。

## v1.7.11（2026-12-12）

> patch：**`Result` 局部的 owning payload 在标量复合实参后泄漏**（TEST-35，
> P1）——`examples/46_result_try` 只释放 `bad`、不释放 `ok`；旧例的 `Str`
> payload 是 immortal literal，不能证明泄漏。heap payload 夹具证明这是真缺陷：
> ok/bad 局部被 `printf("...", ok.ok ? 1 : 0)` 或
> `printf("...", x.len() + 1)` 这样的标量复合实参点名后，作用域 release 被
> 误删，`Result<String, long>` / `Result<long, String>` 的堆 `String`
> 各泄漏一次（live 1→4，`leaks --atExit` 报 4 leaks / 128 bytes）。

### 标量复合实参不再清 AutoDrop 行

- 根因：`semantics/OwnershipPlanner.h.ct` 的 `sb_autodrop_arg` 对没有
  stamped type 的复合实参（`N_TERN` / `N_BIN` / `N_CAST` / `N_COMPOUND` /
  `N_CLOSURE`）一律按“可能把 handle 交给被调者”处理，清掉表达式里出现的
  每个 owning 局部的 AutoDrop 行。
- 修复：新增 `sb_expr_scalar_leaf` / `sb_expr_scalar_value`，只在能证明结果
  为标量时跳过 handoff 标记：数字/标量 unary/标量 cast、非逗号二元、
  三元的一臂可判标量（C 要求两臂同型）、逗号取右值；call/method/compound/
  closure 等未解析形状保持原保守规则。
- 测试：`test/ast/331_result_local_release` + `test/ast/test35_result_local_release.sh`
  （挂到 check-ast）覆盖 `Result<long, String>` 的错误侧、`Result<String, long>`
  的成功侧、三元/二元实参与纯实参对照；6 条 shape 断言、live 逐项 0、
  `leaks --atExit` 0、ASan/UBSan 干净。红证 `1a1589f76`（baseline
  `5a2ce3e55`），实现 `9d9d7665c`。
- goldens / pin：`test/goldens/ast/38_error_try.c` 的 `ok` 多一行 release；
  `test/probes/p85_corpus_sha.tsv` 重钉 38/45/46 三行；
  `docs/history/p88_metrics.md` 发射 C 190050 → 190098（+48）。
- 关联发现（本版未修，建议 REQ 立案）：`?` 错误边对 owning payload 仍有一次
  over-retain（`Result<long,String>` 经 `long v = inner()?;` 传播后
  `refs=2`、release 后 live=1）；根因在 `emit/EmitWriters.h.ct` 的 try
  错误边 `_ct_eN` 临时未释放（值上下文还缺 host Drop），与本次 planner
  缺口不同源，见 TEST-35 处置段的独立证据。
- `CTC_VERSION 1.7.11`；seed 重钉（v1.7.11 banner）；55 个 expected banner
  重钉。

## v1.7.10（2026-12-12）

> patch：**默认 `ct build` 不校验摘要 / `dir` 行绕过 `--locked`**（SH-176，
> P1）——默认 build 只检查 store 目录存在，篡改 store 仍编译；`--locked`
> 只校验 `git` 行，篡改本地 `dir` 行仍编译；`ct verify` 哈希 store 副本而
> 不是 build 实际加入 `-I` 的本地目录。现在默认 build 逐行校验 `ct.lock`
> 摘要，`--locked` 按实际本地树校验 `dir` 行，`ct verify` 跟随 build 的
> `-I` 路径。

### 包摘要与 dev override

- 默认 `ct build`：`git` 行按第 7 字段校验 store 树摘要，不符报
  `does not match ct.lock`；legacy `sha256:` 摘要同样拒绝并指向 `ct migrate`。
- `dir` 行是活本地树：默认 build 拒绝，需显式 `--allow-dev-override`；
  `--locked` 按实际本地树重算 `sha256v2:` 摘要并与 lock 比对（缺摘要或不符
  即红），`--locked` 与 `--allow-dev-override` 互斥。`ct install` 打印的
  build 提示在锁含 `dir` 行时带同一 opt-in。
- `ct verify`：逐行校验 build 实际加入 `-I` 的路径（`dir` 行哈希本地树并
  检查 `ns-root` 目录；`git` 行仍查 store 与摘要）；`ct install` /
  `ct update` 保持 store-backed 契约。
- 负例：`test/pkg/sh176_lock_verify.sh`（篡改 store → 默认 build 红；篡改
  `dir` → `--locked` 红；无 opt-in 的 `dir` 行红；verify 篡改/缺失 `dir`
  红；合法 store 与 pinned `dir` 构建不变）。`p71_pkgstrict.sh` 改用真实
  `dir` 行；pkg27/pkg28/pkg33 的本地 `dir` 构建显式 opt-in。
- 文档：`docs/package-guide.md` / `.en.md` §7.3/§7.5；
  `docs/history/p88_metrics.md` 发射 C 190050。
- `CTC_VERSION 1.7.10`；seed 重钉（v1.7.10 banner）；55 个 expected banner
  重钉。

## v1.7.9（2026-12-12）

> patch：**CI 门禁覆盖缺陷修复**（CI-20，High）——主 Linux/macOS job 只跑
> G0/G8 与部分 selftest，`g1`/`g2`/`g4`/`g5`/`g6`/`g7`/`g9` 完全不在 CI；
> PR 新增未标自由函数、自由实例或 secret 仍可全绿。现在两个主 job 在
> checkout 后先跑 Python >= 3.7 preflight，再逐条跑七道治理门禁并打印每个
> gate 的退出码；缺脚本/依赖直接红，不 skip。`g7` 补上「锁文件与依赖清单
> 一致」判据（seed 锁 `bootstrap/MANIFEST.sha256`）。

### CI 门禁覆盖

- `.github/workflows/ci.yml`：`ubuntu-gcc` 与 `macos-clang` 增加
  `tools/ci-preflight.sh` 与 `tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9` 两步，
  不设 `continue-on-error`。
- `tools/ci-preflight.sh`：Python >= 3.7（打印实际版本）、
  `python3`/`git`/`tar` 在 PATH、门禁入口与脚本/账本/规范副本齐全；缺一
  命名并退出 1。
- `tools/ci-gates.sh`：逐门执行 `tools/check.sh` 并打印
  `gate <g>: exit <rc>`；任一非 0 整体失败。
- `tools/check.sh g7`：新增 seed 锁校验——`bootstrap/MANIFEST.sha256` 必须
  逐文件匹配 `bootstrap/ct-ast`（`seed_verify` fail-closed），在任何编译前
  报 `seed lock`；secret scan 与 `check-warnings` 判据不变。
- 负例：`test/gates/ci20_gate_coverage_test.sh`（双 job 覆盖、缺脚本、
  未标自由函数、假 AWS key 经同一 runner）与 `test/gates/g7_lock_test.sh`
  （篡改 seed manifest）。
- 文档：`README.md` / `README.en.md` §9 与 `tools/README.md` 同步 gate 列表。
- `CTC_VERSION 1.7.9`；seed 重钉（v1.7.9 banner）；55 个 expected banner
  重钉（`test/cases/*.expected.*`、`test/goldens/ast/sh130/*`、
  `test/modules/p39_lib/lib.expected.abi.h`）。

## v1.7.8（2026-12-12）

> patch：**Driver 失败路径缺陷修复**（SH-169）——`Driver::run` 只判
> `compile_unit` 的 `1` / `2`，漏掉 `-1`。`-1` 是失败（`fail("out of
> memory")` / `fail("too many warnings")`），诊断已记录在 parser store 而未
> 由返回值带回；漏判使它落入 `emit`：`-o` 先被打开截断，随后以
> `prog == -1` 在 `arena->node(-1)` 段错误。`ct check` 不解析输出路径，
> `out == NULL` 时 emit 的 `cannot write '(null)'` 还会覆盖真正的诊断。
> 现在所有 `rc < 0` 直接报告已记录的诊断并返回 1，不进入 emit；`rc == 1`
> / `rc == 2` 语义与正常路径逐字节不变。

### Driver 失败路径

- `run` 在 `compile_unit` 后新增 `rc < 0` 分支：无记录时补
  `compilation failed`，再经 `ct_parse_report()` 输出（文本与 JSON 同源），
  返回 1。`emit` 不再执行，已有 `-o` 文件保持原字节。
- `rc == 1`（错误已报告）与 `rc == 2`（`ct check`、`--show-c-boundary`、
  `--show-io-headers` 的模式答复）继续原路返回，退出码不变。
- 触发面仍是原来的 `fail` 出口：基名超 `TEXT_LIMIT`（65536）时 `c_base`
  的 `intern_len` 返回 NULL；内置层 `vendor/std` 影子告警遇到警告上限时
  `std_shadow_warn` 失败。两条都走 `fail` 记诊断后返回 -1。

### 测试与证据

- 新增 `test/ast/sh169_driver_negative_rc.sh`（接入 `check-ast`）：超长基名
  `-1` 的 compile / check 两种输出形态、已有 `-o` 逐字节保留、无 emitter
  banner、`rc == 1` 语法错误、`rc == 2` 边界、正常 compile；另有
  `rc < 0` 分支的静态断言。
- 红证（`baseline: 802d8e7ab`）：旧 seed 下 compile 分支进程 SIGSEGV
  （shell 报 139），`-o` 由 23 字节变为 4096 字节且带 emitter banner；
  `ct check` 报 `cannot write '(null)'`；探针 `6 passed, 8 failed`（exit 1）。
- 实现后 `sh169: 14 passed, 0 failed`；`check-ast` 1890 passed / 0 failed /
  7 skipped；`check-seed` 两轮逐字节；goldens 33/33 + emit 4/4；pkg 169/169；
  security 13 PASS / 0 EXPECTED-FAIL；sanitizer OK；`check-all: OK (10 hard
  gates green)`；`p88metrics` 9/9（发射 C 189927 -> 189934）。
- `CTC_VERSION 1.7.8`；seed 以 v1.7.8 banner 重钉；55 个 expected banner
  与 p80/p81/p82 版本探针同步。

## v1.7.7（2026-12-11）

> patch：**strict C 边界安全缺陷修复**（SH-158）——strict 检查用
> `tok_prefix("#include")` / `"#define"` 比对原始指令行，`# include` 或
> `#\tdefine` 加一个空白就能跳过；对象式宏体可夹带 `extern` / `__asm__` /
> `__attribute__((constructor))`；裸 C 原型与隐式 `system()` 调用可通过。
> 现在预处理行先剥 `#`、水平空白与注释再判定；strict `.ct` / `.h.ct`
> 使用 allow-list（本单元 shim include + 常量对象式宏）；对象式宏体按
> 常量表达式 token allow-list 校验；strict 单元末尾诊断未声明调用，
> 无定义的非 static/pub/extern 原型单独拒绝。`.m.ct` prologue 与
> `.ct` 共用同一读取器。正常 `.ct` 语法、C ABI、`ABI_VERSION` 与既有
> 诊断码不变。

### 指令规范化与 strict allow-list

- 新增 `ct_PsUtilNs::pp_keyword` / `pp_skip` / `pp_include_span` /
  `pp_define_class`：跳过 `#`、空格/制表符/回车与 `/* */`、`//` 注释后
  读取指令名与参数；`# include`、`#\tdefine`、`# /*c*/ define` 与紧凑写法
  走同一路径。`ps_map_include` 也改用同一读取器，`# include` 同样记入
  标准头 typedef 证据。
- strict `.ct` / `.h.ct` 只允许 `#include "<本单元>.shim.h"`、常量型
  对象式 `#define`，以及（allow 模式的）`#ct-raw`；其余指令（`#pragma`、
  `#if`、`#line`、`#include_next` 等）报 allow-list 诊断。`#ct-raw` /
  `#ct-endraw` 的 allow 模式识别也接受空白变体。
- 对象式宏体只接受常量表达式 token：字面量、非 C 声明词的标识符、
  算术/位/逻辑运算符、`?:`、`,`、`.`、括号；`extern` / `static` /
  `typedef` / `inline` / 类型词 / `__asm__` / `__attribute__` /
  `__declspec` / `_Pragma` / `_Alignas` / `_Atomic`、`;` `{}` `[]` `#` `\`
  与孤立 `=` 一律拒绝。空体只在 `.m.ct` 作为 feature-test 宏保留。
- `.m.ct` prologue 仍只允许 `#include` 与对象式宏；函数式宏与注入体
  统一走同一诊断，不再依赖指令拼写。

### 未声明调用与裸原型

- strict 单元在正文读完后判定未声明调用：先记录当时未解析的直接调用
  （去重、按 interned 指针动态增长），单元结束时前向定义的 Ct 函数、
  递归调用与函数指针变量都已完成解析；只有 §4.67 的 19 个 libc 直接
  调用名例外。`system`、`abs` 等未声明 C 函数现在报错并给出 shim /
  `.m.ct` 出口。
- 非 `static`、非 `pub`、非 `extern` 且本单元没有定义的原型按裸 C
  声明拒绝；`int abs(int);` 不能再把 `system` 变成“已声明”。本单元
  前向声明、`pub` 跨单元接口与 `static` 前向声明保持合法。
- 候选表不新增固定数组或 `snprintf`，dogfood C-style 计数保持不上升。

### 测试与证据

- 新增 `test/security/run.sh` 的 SEC-20：覆盖 `# include`、`# define F(x)`、
  对象式 `extern` / `__asm__` / `__attribute__((constructor))` 注入、裸原型、
  隐式 `system()`、未知 strict 指令，以及常量宏、Ct 前向声明、own shim、
  规范化 `.m.ct` prologue 正例；`.m.ct` 函数式/注入体仍红。
- 红证（`baseline: e0739297c`）：旧 seed 下 SEC-20 为
  `EXPECTED-FAIL (strict '# include' was accepted)`，security
  `12 PASS, 1 EXPECTED-FAIL`（exit 1）；实现后 `13 PASS, 0 EXPECTED-FAIL`。
- `check-ast` 1889 passed / 0 failed / 7 skipped；`check-seed` 两轮逐字节；
  `check-goldens-ast` 33/33；pkg 套件、sanitizer、`check-all: OK
  (10 hard gates)` 全绿；`docs/history/p88_metrics.md` 发射 C 行数
  189536 -> 189927。

## v1.7.6（2026-12-11）

> patch：**供应链安全缺陷修复**（SH-175）——树摘要把每条记录写成
> `<rel>\n<mode>f<bytes>`，没有长度或结束分隔。把一个文件的字节拆成两个
> 文件可以保持整条流不变，`ct get --index` / `ct verify` /
> `ct build --locked` 都会继续通过。现在树摘要按记录框架化并版本化为
> `sha256v2:`；旧 `sha256:` 仍可解析，但任何消费者都不会把它当成当前
> 摘要，而是明确报 legacy 并指向 `ct migrate`。正常包摘要稳定；用户语法、
> C ABI、`ABI_VERSION` 与既有诊断码不变。

### 树摘要框架化（`sha256v2:`）

- `sha256_file` 改为长度前缀记录：`<path-len>:<path>`，目录接 `d`，文件接
  `<mode-len>:<mode>f<bytes-len>:<bytes>`；树头只写一次 `ct-tree-v2\n`。
  路径/模式/内容都由显式长度定界，文件内容无法再拼出相邻记录头，拆分/
  合并文件会改变摘要。
- 新增 `sha_paths_check`：空路径、绝对路径、`.`/`..` 分量、重复路径、
  超过 `TEXT_LIMIT` 的超大记录在摘要开始前拒绝；文件按 stat 长度精确读取，
  hashing 期间长度变化即失败。
- 输出前缀 `sha256v2:<64 hex>`；`sha256:<64 hex>` 仍被解析（索引/lock 不会
  把它当语法错误），但 lock/verify/`--locked` 明确报 legacy 并要求
  `ct migrate`，索引行报 legacy 并要求重新生成，store 写入/去重拒绝旧摘要。
- `ct migrate` 成为显式迁移入口：v1 lock 用旧 v1 流校验一次后重钉 v2；
  已是 v2、但行内仍是 `sha256:` 的 lock 从 store 重算并重写该行。store 不
  持久化摘要，迁移后按 v2 重算；旧摘要不再被静默信任。

### 测试

- 新增 `test/pkg/sh175_framing.sh`：构造 `a.txt = "hello\n" + "b.txt\n0f" +
  "BBBB"` 与拆分树，要求摘要不同，且 `ct get --index` / `ct verify` /
  `ct build --locked` 三者拒绝拆分树；旧 `sha256:` lock/index 必须被识别并
  可 `ct migrate`；`test/pkg/sh175_paths.ct` 覆盖空/重复/超大记录负例。
- conformance 新建 `test/package-conformance/pkg/v2/`（v1 留作历史），pkg18/
  regen 的独立 shell 摘要实现同步 v2，第三方 fixture 与 p77/p83/pkg19/
  security 的期望前缀改为 `sha256v2:`。
- 红证（`baseline: 3c2541571`）：拆分树与原树同为
  `sha256:ccee9e7b…`，三个消费者全部通过，`sh175: 1 passed, 10 failed`；
  实现 `d3484ece8` + `dd90e91a8` 后 `sh175: 12 passed, 0 failed`，pkg `169 passed, 0 failed`，
  conformance v2 `19 passed, 0 failed`。

## v1.7.5（2026-12-11）

> patch：**供应链安全缺陷修复**（SH-157）——`bootstrap/ct-ast` 用
> `find -type f` 枚举（符号链接不可见），却用 `"$dir"/*.c` 编译（符号链接
> 被跟随）。在 seed 目录放 `ln -s .hidden_payload zz.c`，manifest、名字集合
> 与两轮逐字节检查全部保持绿色，链接目标却进入 `ct`。现在三个 seed 入口
> （`check-seed.sh` / `seed-ct.sh` / `install.sh`）统一：seed 只接受普通
> `.c`/`.h` 文件，symlink/目录/FIFO/socket/设备、隐藏文件与额外文件一律
> fail closed；编译使用 manifest 校验后的显式文件列表，不再用 glob。
> 正常 seed 的字节与两轮重建不变；用户语法、C ABI、`ABI_VERSION` 与既有
> 诊断码不变。

### seed 内容校验与显式编译清单

- 新增 `selfhost/seed-files.sh`：唯一的 seed 内容规则——seed 目录必须是
  真目录；每个直接子项必须是普通文件（符号链接、目录、FIFO、socket、
  设备拒绝，CWE-59）；名字不得隐藏、必须是安全的 `*.c`/`*.h`
  （`[A-Za-z_][A-Za-z0-9_.]*`）；manifest 必须恰好列出这些文件、无重复、
  摘要相符。函数只读，违规时输出原因并返回非零。
- `selfhost/check-seed.sh`：先校验目录与 manifest，失败时**不编译**直接
  红；编译、两轮重建与手改负例都使用显式 `.c` 清单。新增第 6 组负例：
  符号链接、FIFO、目录、隐藏 `.c`、额外文件各红，干净 fixture 作正控制。
- `selfhost/seed-ct.sh`：`build` / `astsrc` / `exists` 先校验（目录 +
  manifest）再按显式清单编译/复制；`SEED_CT_ROOT` 只替换数据树。
- `install.sh`：下载/解包后、编译前内联同一套规则（保留对 v1.0+ 旧 ref
  的兼容），再用显式文件列表编译，替代 `"$seed"/*.c`。
- 同源加固：`check-ast.sh`、`test/run.sh`、`test/security/run.sh` 的
  ASan 编译器、`make-dist.sh` 与 `gen-seed.sh` 的 seed 构建/冻结都走
  同一校验与显式清单。

### 测试

- `test/security/run.sh` 新增 SEC-19：symlink `.c` 必须被 `seed-ct.sh
  astsrc` 拒绝、`install.sh` 必须在编译前拒绝，共享校验器必须拒绝
  symlink/FIFO/目录/隐藏 `.c`/额外文件，干净 fixture 与真实 seed 仍被接受；
- 红证（`baseline: 642ec54fa`）：`EXPECTED-FAIL SEC-19`，`seed-ct.sh
  astsrc` 把 `zz.c -> .hidden_payload` 拷成普通文件；
- 绿证：`PASS SEC-19`（12 PASS / 0 EXPECTED-FAIL），`check-seed` 两轮
  重建逐字节且第 6 组负例全红，`check-all: OK (10 hard gates)`、
  goldens 33/33、emit 4/4、pkg、security 与 sanitizer 全绿；
- seed 重钉 `v1.7.5`；`CTC_VERSION`、install 默认 ref、README/docs/AGENTS
  与 p80/p81/p82 探针同步。

## v1.7.4（2026-12-11）

> patch：**安全缺陷修复**（SH-164）——`#line` / 生成物注释 / 生成
> `_Static_assert` 把源文件名原样插进 C 字符串字面量；文件名含 `"` 与换行时
> 可闭合字面量并在默认 `ct build` 生成物顶层注入 `#include` 与
> `__attribute__((constructor))`，产物执行前运行任意 C。现在所有路径按 C
> 字符串转义（`"` `\` `\r` `\n` `\t`，其他控制字节用八进制，`?` 防三字符组），
> 普通路径逐字节不变；C ABI、`ABI_VERSION`、用户语法与既有诊断码不变。

### `#line` / 注释 / 断言里的文件名统一转义

- `selfhost/ct-ast/source/Sh.h.ct` 新增
  `ct_ScratchNs::c_string(const char *)`：把路径编码为 C 字符串字面量内容；
  `\` `"` `?` 前加反斜杠，`\r` / `\n` / `\t` 写成对应转义，其他
  `< 0x20` 与 `0x7f` 写成 `\NNN` 八进制；普通路径无特殊字节，输出不变；
- 六个 `#line` 发射点（`cli/Driver.h.ct`、`emit/ShellWriter.h.ct` 两处、
  `emit/DeclWriter.h.ct` 三处）改用 `c_string`；
- `DeclWriter.h.ct` 的 `/* closure at ... */` 与 `EmitterCore.h.ct` 的
  `/* file:line */` 改走 `comment_text`，路径含 `*/` 时不再闭合注释；
- `EmitWriters.h.ct` 的生成 `_Static_assert(..., "file:line")` 同样经
  `c_string`；
- `build/Module.h.ct` 的 `base_name` 拒绝含 `"` / `\` / 控制字节的基名
  （`a source file name cannot be used in a C include`）：头文件名不是
  字符串字面量、不能转义，`.h.ct` 的 `#include "<base>.h"` 因此不再被破坏。

### 测试

- `test/security/run.sh` 新增 SEC-18：恶意文件名 `a"` + 换行 + `#include`
  + constructor + `#line 1 "b.ct` 的生成 C 不得含顶层注入声明，cc 产物不得
  输出 `PWNED`；同一探针钉住合法路径 `#line 1 "plain.ct"` 不变；
- 红证：修复前 `EXPECTED-FAIL SEC-18`（生成物顶层出现 constructor）；
  修复后 `PASS`；goldens 33/33、emit 4/4（合法路径输出不变）；
- seed 重钉 `v1.7.4`，两轮重建逐字节；`check-sanitizers`、pkg、
  security 与 10 道 check-all 硬门禁全绿。

## v1.7.3（2026-12-11）

> patch：**缺陷修复**（SH-168）——`parse_pat_arg` 的 `>` 分支在 160 字节
> impl-pattern 行写满后仍调用 `snprintf(out + n, (size_t)(cap - n), ...)`；
> `n >= cap` 时 `cap - n` 下溢为巨大 `size_t`，继续写越界（157 层嵌套 `<`
> 可触发，ASan 报 heap-buffer-overflow）。补长度守卫后超长 pattern 报
> `an impl pattern is too long`；C ABI、`ABI_VERSION`、用户语法、合法
> pattern 的接受边界与既有 `E-*` 诊断码不变。

### `parse_pat_arg` 写入前检查剩余空间

- 新增文件内 `static int pat_arg_room(int n, int cap, int need)`：
  `n >= 0 && n < cap && need < cap - n`，`need` 含结尾 NUL；
- `<` / `>` / `*` 的写入先要 2 字节，`>>` 要 3 字节，标识符与括号 token
  要 `txl + 1`，整数字面量要 32 字节；两处 `tok_copy` 与每一处
  `snprintf` 前都先查剩余空间；
- 原先缺失守卫的 `>` 分支与其它分支统一走同一判据；拒绝文案仍是
  `an impl pattern is too long`，`MAX_TEXT` 不变；
- 深度上限 L33-4 仍由 `base + depth > 4` 决定：超长输入先报长度，
  6 个 `Box` 仍报 `impl pattern nesting exceeds 4 levels`。

### 测试

- 新增 `test/ast/errors/impl_pattern_deep157.ct`：157 层嵌套 `<` 后接
  `>`，修复前 ASan 在 `parse_pat_arg` 报 160 字节行后越界写；
  `check-ast.sh` 以 p33_diag 钉住 `4:329: error: an impl pattern is too long`；
- 既有 `207_depth4_boundary`（5 个 `Box`）与 203–206 嵌套 pattern 夹具
  仍全绿；`check-sanitizers.sh` 的负例循环自动覆盖该 PoC；
- seed 重钉 `v1.7.3`，两轮重建逐字节；goldens 33/33、emit 4/4、pkg、
  security 与 10 道 check-all 硬门禁全绿。

## v1.7.2（2026-12-11）

> patch：**缺陷修复**（SH-153）——`String` 堆缓冲的全局存活计数 `ct_str_live`
> 改为原子操作；两个线程各自持有**互不相干**的 `String` 时不再有数据竞争。
> 单线程计数语义、`String` / `ct_str_hdr` 布局、C ABI 与用户语法不变；
> RC 本身仍非原子（同一句柄跨线程共享仍是契约违规）；不新增 `E-*` 诊断码。

### `ct_str_live` 原子化

- `lib/core/String.h.ct`：`static int ct_str_live` → `static atomic int`
  （C11 `_Atomic(int)`，emitter 以 seq_cst `__atomic_*` 内建实现）；
- `ct_str_alloc` / `Str.concat` 的 `+1` 与 `String.release` / `Drop` 的 `-1`
  改走文件内 `ct_str_live_add`（`ct_atomic_load` + `ct_atomic_cas` 循环），
  `ct_str_live_count()` 走 `ct_atomic_load`；整条路径不再有裸 `++` / `--` / 读；
- 不加锁、不引入线程局部；`String` / `ct_str_hdr` 布局与 C ABI 不变；
- `ct_str_hdr.refs` 仍是非原子 RC：`docs/threading-contract.md` 的
  “同一句柄不得被两个线程同时持有”不变，本 patch 只消除调试计数器引入的
  额外竞争。

### 测试

- 新增 `test/ast/sh153_str_live_race`：两个线程各循环 4000 次分配 / 释放
  独立 `String`，`selfhost/check-tsan.sh` 以 `-fsanitize=thread` 编译运行；
  修复前 TSan 报 `ct_str_live` data race，修复后
  `check-tsan: 3 passed, 0 failed`；
- `--emit-c=single` 回归：atomic helper 块发射在用户段，用户段静态内联死代码
  裁剪把定义丢掉，产物编不过；`trim_single` 用户段现豁免 `static inline`
  （仅 single；multi 用户单元仍按原规则裁剪），`sh130_emit_modes.sh` 27/27；
- atomic helper 按单元收窄：解析层见过的 `ct_atomic_*` 不再写进每个产品，
  plain 程序保持无 `_Atomic`、默认 c99、显式 gnu99 可用；真实 `_Atomic`
  （无 emitter 兼容行）仍在 gnu99 下报红；String 的 c99 产物可构建运行；
- 既有 `ct_str_live_count()` 夹具（p80 / p81 / lang30 / lang36 / 329 等）
  逐字不变；goldens 33/33、emit 4/4、seed 两轮逐字节。

## v1.7.1（2026-12-11）

> patch：**缺陷修复**（SH-156）——普通局部 `use Drop` struct 的 owning 字段在
> 作用域出口、提前 `return`、`?` 错误边与循环 `break`/`continue` 上不再泄漏；
> C ABI、`ABI_VERSION`、布局与用户语法不变，不新增 `E-*` 诊断码。

### 普通局部 `use Drop` struct 自动 drop

- 普通（非 `own`）的 by-value `use Drop` 局部现在按 owning 局部登记：出口发
  `ct_<S>_Drop_drop(&local)`；字段胶体继续由 SH-145 的声明顺序级联覆盖
  `String` / `Vec` / 嵌套 `use Drop` struct / `Result` 等字段；
- 提前 `return` 与 `?` 错误边同样释放；返回的 `Result` 先物化（错误载荷已
  `retain`）再 drop，避免读已释放载荷；
- `?` 操作数是宿主字段（浅拷贝）时保守保留宿主，优先泄漏而不是 UAF /
  double free；该形态不在本 patch 的零泄漏承诺内；
- LIR 对 `use Drop` 值局部整函数回落 AST writer（与 LANG-43/44 同一机制）。

### 测试

- 新增 `test/ast/329_struct_value_drop` 与 `test/ast/sh156_struct_value_drop.sh`：
  `Person{String}` / `Holder{String,Vec,Inner,Result}` 作用域出口、提前 return、
  `?` 错误边、`break`/`continue`、返回值 move、`?` 字段浅拷贝负例；
  `ct_str_live_count()` 逐项为 0，ASan clean；
- 既有 `sh145` / `sh143` / `p44_try_drop` / `p48_drop` / `p_lang27_cascade` /
  `sh151_result_byvalue` 全绿；goldens 33/33、emit 4/4。

## v1.7.0（2026-12-10）

> minor：**语言行为放宽**（v1-PH-7 / LANG-61 / D-064）——指针型临时接收者的方法调用
> 可在实参、`if`/`while` 条件、`return`、比较操作数与链式中间节使用；值型临时接收者、
> `&f()`、`f().field` 仍拒。`E-LOWER-001` 文案与码不变（只收窄触发条件）；C ABI、
> `ABI_VERSION`、值接收者与接口接收者的 hop 规则不变；不新增 `E-*` 诊断码。

### 指针型临时接收者

- 接收者静态类型是指向既有存储的指针时（`T *`、接口指针、内置 `ct_*` 指针），
  `s->scope()->find_var(n)` 在实参、`if`/`while` 条件、`return`、比较操作数与两级 hop 中合法；
- 降级把每个 hop 物化为 `T * _ct_tmpN = <receiver>;`（语句头部、自内向外、只求值一次），
  不复制被指对象、不 `retain`/`release`、不改变其存活期；
- 接收者左侧同一语句内有未物化的副作用操作数（方法调用、赋值、`++`/`--`）时仍报
  `E-LOWER-001`，hoist 不改变从左到右的求值顺序；
- 值型临时接收者仍只在语句 / 赋值起点允许；`if (f().m())` 与 `(&f())->m()` 现在给出
  定位诊断，而不是产出编不过的 C；
- 循环条件里的指针接收者保持内联（每次条件求值各求一次），不提到循环外；
- 接口/数组/函数指针接收者的既有诊断与 hop 规则不变。

### 规格与测试

- spec §4.5（中/英）增补“指针型临时接收者”条款与仍拒清单；
- 新增 `test/ast/p161_ptrtmp.sh`：三条正例（实参/条件/两级 hop）+ 与本地绑定逐字一致 +
  每 hop 只求值一次；负例（值型、`&f()`、`f().field`、副作用操作数、接口 hop）逐字保留；
- `docs/diagnostics/codes.md` 与 `test/ast/errors/diag-codes.tsv` 无新增行。

## v1.6.0（2026-12-10）

> minor：**新增语言能力**（v1-PH-6）——`import ... as` 覆盖静态宿主，静态 mapping
> trait 按 type class 在局部物化。无破坏性变更、无兼容窗：旧写法（限定调用、`char *`、
> 既有类型别名）逐字不变。C ABI 与 `ABI_VERSION` 不变；不新增 `E-*` 诊断码。

### `import ... as` 覆盖所有可导入的已导出名字

- 目标可以是 struct / union / enum / typedef / trait / `.m.ct` 静态 map trait（namespace host）；
- `import std::io::Stdout as out; out.puts("hi");` 展开为
  `std::io::Stdout.puts("hi")` 的既有 recipe，不产生 iface / vtable；
- import 路径支持两种布局：整条路径是 unit（`std::io::Stdout` → `std/io/Stdout.m.ct`）
  或父路径是 unit（`app::model::Point` → `app/model.h.ct`）。两条都在时报
  `import '<path>' is ambiguous: both '<A>' and '<B>' are units`；都不在时保留
  `cannot resolve import '<path>'`（整条路径，不再是被截断的 `std/io`）；
- 固定诊断：函数目标 `import alias target '<X>' is a function, not a type or static trait`、
  未导出 `the imported unit does not export that name`、别名冲突 `one alias names two imports`。
  静态 trait 没有 namespace host（如 `CharStr`）时，别名调用报
  `a static trait alias has no host to call '<m>'; call it on a concrete value`。

### 静态 mapping trait 是 type class（`CharStr` 局部推断）

- `CharStr cs = "some char";` 推断宿主 `char *`，生成 C `char * cs = "some char";`，
  方法仍走 `map trait CharStr for type char *`；不生成 struct / iface / vtable / 装箱；
- 宿主按初始化式的静态类型匹配该 trait 的 type-host 行，单宿主为回退；第二个静态映射
  trait（自定义 `for type` 宿主）同样可声明；
- 首版只做**局部变量 + 初始化式**：`CharStr cs;` 报
  `the type class 'CharStr' needs an initializer to infer its host type; declare a concrete type instead`；
  参数 / 返回值 / 字段 / 容器元素继续报既有的 `a static trait has no interface value`（泛型物化另立卡）；
- `import core::CharStr as cs; cs s = "x";` 与别名组合可用；
- 不做动态接口值、fat pointer、异构 `Vec<CharStr>`、未初始化推断、隐式泛型参数。

### 文档与证据

- spec：§4.42.1（alias 目标与两条 import 路径）、§4.84（静态 type class 局部推断）；
- tutorial：§10.21；决策 [D-059](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-059.md)、设计
  [v160-import-alias-type-class](https://github.com/samxxu/ct-governance/blob/main/docs/design/v160-import-alias-type-class.md)；
- 探针：`test/ast/p160_alias.sh`、`test/ast/p160_charstr.sh`（先红后绿，
  红证见 [LANG-59](issues/lang/lang-59-import-alias-namespace-host.md) §7/§8 与
  [LANG-60](issues/lang/lang-60-mapping-host-type.md) §7）。

## v1.5.0（2026-12-09）

> minor：**破坏性语言语法变更**（v1-PH-5）——静态方法调用统一为 `::`，旧点形态
> 硬错且无兼容窗；同版完成 Arena 试点（`ArenaOps` 删除、5 个固有方法）。不升
> MAJOR：D-057 裁定机械迁移、`MINOR = 5`（先例 `v1.3.0`）；`.abi.h` 导出面与
> `ABI_VERSION` 不变。

### 破坏性变更：静态方法调用统一为 `::`

三种旧写法全部是硬错，各给一条固定文案（不新增 `E-*` 诊断码）：

| 旧（≤ v1.4.2） | 新（v1.5.0） | 固定文案 |
| --- | --- | --- |
| `Type.name(args)` | `Type::name(args)` | `'.' is not the static call form; write 'Type::name(...)'` |
| `Type<Args>.name(args)` | `Type<Args>::name(args)` | `generic static methods use '::'; write 'Type<Args>::name(...)'` |
| `ns::Type.name(args)` | `ns::Type::name(args)` | `write 'ns::Type::name(...)'` |

泛型形态 `Type<Args>::name(args)` 在旧版已经是唯一合法写法，本版只把它与
非泛型/命名空间形态对齐。`Type::Member`（ADT 变体、枚举值、关联常量）不是静态
调用，不受影响；实例方法与 `->` 规则不变。`ct migrate` 不处理语法，首发只给
`sed` 配方（先 `grep` 确认命中，再按需执行）：

```sh
grep -nE '\b[A-Z][A-Za-z0-9_]*(<[^<>]*>)?[[:space:]]*\.[[:space:]]*[a-z_][A-Za-z0-9_]*[[:space:]]*\(' --include='*.ct' -r .
# Type.name( -> Type::name(
perl -pi -e 's/\b([A-Z][A-Za-z0-9_]*(?:<[^<>]*>)?)[[:space:]]*\.[[:space:]]*([a-z_][A-Za-z0-9_]*[[:space:]]*\()/$1::$2/g' $(git ls-files '*.ct')
# ns::Type.name( -> ns::Type::name(
perl -pi -e 's/\b((?:[a-z_][A-Za-z0-9_]*::)+[A-Z][A-Za-z0-9_]*)[[:space:]]*\.[[:space:]]*([a-z_][A-Za-z0-9_]*[[:space:]]*\()/$1::$2/g' $(git ls-files '*.ct')
```

正则只匹配“大写开头的类型名 / 限定路径 + `.name(`”，不会碰 `obj.method()` 与
`Type::Member`；替换后按编译器文案逐条复跑即可。

### Arena 试点（仅影响编译器内部与 `bootstrap/ct-ast`）

- `ast::arena_get/alloc/nnode/truncate/node` 改为 `Arena` 的 5 个固有方法
  （`Arena::get` / `a->make_node` / `a->nnode` / `a->truncate` / `a->node`）；
  `parser` / `checker` / `emitter` 共 4981 处调用点迁移。
- 删除 `pub trait ArenaOps`（`alloc` 并入 `make_node`）；生成头恰好 5 条
  `ct_ast_Arena_*`，不再有 `ct_ast_arena_node` / `ArenaOps_iface` / `ArenaOps_vtbl`，
  不导出 Arena 布局（D-045 cap 5 不变）。仓外 C 消费者为零（D-057），因此不升 MAJOR。
- 私有 struct 的 `pub` 方法放宽到“指针形态可导出”（S1b）：生成头只放 tag 与指针
  原型，按值仍硬错。

### 其它

- `module_check.py --opaque` 计入固有 `impl Type { pub ... }`；Arena 由此从盲区
  变为 5/5 的硬门禁。
- 版本落点、seed 重生成、goldens 33/33、`--lib` 契约 27 项见 phase 收口记录；
  本版不自动打 tag。

## v1.4.2（2026-12-09）

> patch：Result 静态泛型工厂 by-value 载荷所有权修复。

- SH-151：`Result<T,E>::ok/err` 的泛型 by-value 载荷按普通方法入口 retain / 出口 release；`Vec`/`String`/ADT/`?` 传播 0 泄漏。
- 版本落点、seed、goldens 更新到 1.4.2。

## v1.4.1（2026-12-09）

> patch：JSON P-4 Ct 侧所有权修复合集。

- SH-143：`return JArr(v)` 按 D-056 move，不 retain 局部容器。
- SH-144：`*p` / 字段覆写释放旧 owning 值；零值/自赋值安全。
- SH-145：`use Drop` 宿主的 ADT 字段级联 release（含 Option/Result/Vec）。
- SH-147：`Str`/`String`/`U16Str`/`U16String` 返回调用直接 `.to_string()` 的接收者物化。
- SH-150/CORE-STR：`Str.from_char_str`/`from_bytes`/`CharStr.to_str`；`ct_str_view` 退出公开面。
- SH-146/148/149：R4/R6/G-15 契约文档与 `ct get` 链只读验证；不改代码。
- P-4：本仓同形状探针全绿；JSON B 整树复跑仍由外部 JSON 仓执行。

## v1.4.0（2026-12-08）

> minor：trait 成员方法的 C ABI adapter（v1-PH-4，LANG-58）。additive：既有
> `pub` 导出面、既有 `.abi.h` 声明与 `ABI_VERSION` 不变。

- 新语法：impl 方法定义首 token 可写 `ABI`（上下文标记，非保留字）；`ABI char *f()`
  是标记，`ABI f()` 仍按返回类型 `ABI` 的普通方法解析；重复标记、泛型 impl、
  `Drop`/`Handback`/`index` 给固定诊断。
- A 形态：`trait impl` / 固有 impl 的显式 `ABI` 方法生成 `ct_<Type>_<method>`
  不透明句柄 + 自由函数；定义单元生成 hidden bridge `ct_abi_bridge_*`，直接调用
  具体方法符号，不经过 vtable；`ABI pub` 复用既有 `pub` 符号（default visibility），
  不生成 bridge/wrapper。
- B 形态：同一 trait ≥2 个参与 impl 时生成 `ct_<Trait>Obj` + tag dispatch
  （`from_<Type>` / `<method>` / `free`）；布局只在 `.abi.c` 内，`.abi.h` 只有
  前置声明，不暴露 vtable。
- 产物：项目级一个 `<root-base>.abi.h` + 至多一个 `<root-base>.abi.c`；导出集为
  「`pub` 自由函数 ∪ `ABI` 方法」；`.abi.h` 继续按 C 符号名排序、FNV-1a hash、
  `ABI_VERSION 1`；无 `ABI` 方法时产物与 hash 逐字节不变。
- 拒绝：泛型方法/impl/receiver、接口值、`Box<T>`、按值 struct/union/ADT、
  `Vec`/`Map`/`Option`/`Result`/`Str`/`String`/`U16*`、`own`、变参、函数指针返回，
  均带 `文件:行:列`，且在写任何 `.abi.h`/`.abi.c`/`.a` 之前失败。
- 测试：`test/ast/abi_adapter.sh`（A/B、ABI-pub、跨单元、C 消费者编译/链接/运行、
  10 条负例）；既有 `--lib` 契约与 `p39` `.abi.h` golden 不变。
- 版本落点、seed 重生成、goldens、check-all/pkg/security/sanitizer 见收口记录；
  本版不自动打 tag。

## v1.3.8（2026-12-08）

> patch：bootstrap C 资源路径修复合集。

- SH-140 Symbols `vals`/`set` impl 匹配失败泄漏。
- SH-139 Parser `ensure_rels` 二次 realloc 悬空指针。
- SH-138 Driver `load_builtin` 错误出口 `insrc` 泄漏。
- SH-141 `hoist_scan` `chain` OOM 泄漏。
- SH-142 `tmpname` 复核不成立，`rejected`（owned pool 已释放，单独 free 会双释放）。
- 每项独立红/绿；check-all 10、seed 两轮、goldens 33/33、pkg 168。

## v1.3.7（2026-12-08）

> patch：累积维护发布（内容与 v1.3.6 相同，按所有者要求单独成版）。

- 包含 v1.3.6 的 LANG-55/56/57、PKG-27/28 全部修复。
- 无新增运行时行为；版本落点、seed 与生成 C banner 更新到 1.3.7。

## v1.3.6（2026-12-08）

> patch：1.3.6 缺陷批。

- LANG-55 P0：导出 ADT 的 `retain`/`release` 胶水在公开头改为外部链接，消费者链接通过。
- LANG-56 P1：`match` 的 String/Vec/Map/Box/嵌套 ADT 绑定统一 retain 副本，arm 尾 release。
- LANG-57 P2：非 `pub` ADT 出现在导出面给固定 `E-TYPE-003`；`match (*ptr)`/字段链可推断，条件主语给 `E-TYPE-004`。
- PKG-27 P1：`ct get std` 裸名回落 `CT_REGISTRY`。
- PKG-28：包清单 `c-boundary` 不再误报 unknown key；非法值固定诊断。
- 版本落点、seed 重生成、goldens 33/33。

## v1.3.5（2026-12-07）

> patch：deferred 收口批（测试/文档，无运行时行为变更）。

- TEST-30：GCC 15 的 91 行生成 C 基线入库；GCC 版本识别修复。
- TEST-29：nightly `perf-sec08` CI 样本入卡（2.04× / 2.02×）。
- TEST-28：FR-09 静态 golden 25→35；365/365 负例诊断码断言；FR-19 六个 gates 夹具进 CI。
- TEST-22：T22-S Renode DMA→USART2 软件模拟通过；T22-H 真板仍 deferred/HW-1。
- DOC-116：24 份英文镜像全文同步，`check-docs` EN 断言绿。
- PKG-16：index 契约书面确认，verified。

## v1.3.4（2026-12-07，已发布；tag v1.3.4 → dce379156）

> patch：REF-2 / v1.3.4 尾波收口（W9–W12）。维护性重构，不新增语言特性、不改 C ABI、不改用户可见行为。

- **REF-2 W9**：[D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) 表句柄/会话设计替代 SH-126 B3 的逐方法 `pub` 入口；
  冻结 112 基线、10 facade 映射、回滚边界。
- **REF-2 W10**：22 个进程级 registry 归 `Symbols.registries`（`TmplReg`/`InstReg`/`ImplReg`/`AdtReg`）；
  真 `symbols_new` host 构造与内部 `sym_host_free`；10 处外部 `symbols_get` 线程化后删除。
- **REF-2 W11**：74 个角色入口按 B1–B6 迁到 9 个 session facade；6 个零调用记录方法去 `pub`；
  `Symbols` 生成头外部函数 90→10（`--opaque` 方法面 9→0）。
- **REF-2 W12**：`--externals` 改为 cap 10 + `tools/ref1-externals-baseline.tsv` 只降不升
  （6/5/10，D-052 例外移除）；`--two-instance` 30 行、6 个真 `symbols_new` 构造夹具
  （D-053 的 25 行夹具例外移除）；`parse_record_def` 251→227；`--types` 333 行真实清单。
- **全量 DoD**：14 模块 / 0 环 / 0 反向 import / 四类直读 0 / 类型 ≤12 / 函数 ≤250；
  `check-all` 10 道、seed 两轮逐字节、goldens、J-7 3/3、REF-1 全绿、pkg、security、sanitizer。
- **版本落点**：`CTC_VERSION` 与 README / docs / install.sh / AGENTS.md / test/cases banner /
  `bootstrap/`（`gen-seed.sh` 生成）同步到 `1.3.4`。
- **未做**：tag、push；待用户显式指令。
- **不做**：不新增用户语法、不改 `--lib` 契约面、不做宿主不透明化。

## v1.3.3（2026-12-06）

> patch：LANG-54 core `CharStr` 的 `slice` / `compare` 映射修复。

- `slice(...)` → `ct_str_slice_copy(...)`；`compare(...)` → `ct_str_compare_cstr(...)`，与 `Str.shim.h` 实际函数名一致。
- `lang33_charstr.sh` 新增 S7：slice 三例、compare 三态；原始 repro rc=0。
- 发布：tag `v1.3.3`；单独从 `v1.3.2` 切，不混 REF-1。

## v1.3.2（2026-12-06）

> patch：phase 3 内的三个真实缺陷修复。

- **PKG-26 A**：默认构建检测产品 C 的 C11 构造（`_Atomic` 等），未显式 `--std` 时自动升 `-std=c11`；显式 `c99/gnu99` 冲突固定诊断。
- **SH-131 A3**：`?:`/`if`/`while`/`for` 条件与 `&&`/`||` 子表达式中的 `.format()`/owning argtemp 展开为 C99 语句；不可提升形态 `E-LOWER-003`。
- **LANG-51 边界**：`Vec<B *>`/`Map<String,B *>` 等指针实参前向引用先发 tag，`B` 可稍后声明；按值仍按 D-037 硬错。
- 门禁：`check-all` 10 门绿、seed 两轮、goldens、`check-sanitizers` 711。
- 已知边界：`--emit-c` 仍非稳定 C ABI；`--lib`/`.abi.h` 不变；PKG-26 B/C/D 未做。

## v1.3.1（2026-12-04）

> patch：[`--emit-c` 清理](issues/lang/lang-53-emit-c-cleanup.md)（LANG-53，v1-PH-3 第二阶段）。

- **S1 U2**：用户段 Drop/生命周期 extern 声明与 keep-set 同源，不再留下无定义声明。
- **S2 compile 模式**：`ct hello.ct --emit-c=single` 按 keep-set/按需 shim 裁剪；`hello_str` 1300→111 行、`hello_lit` 88 行。
- **S3 用户单元 DCE**：裁不可达私有函数/方法；`pub`、取地址、raw、shim 引用保留。
- **S4 缓存**：keep-set 摘要进入 `cache_key_of`；增删调用后增量与 clean 逐字节一致。
- **S5**：U2/compile/DCE/缓存夹具；goldens/P85/P88 更新；`check-all` 10 门绿。
- **复核**：[REV 报告](docs/reviews/2026-12-04-lang53-rev.md)；LANG-53 `verified`；E1–E5 已处置。
- 已知边界：`--emit-c` 仍非稳定 C ABI；`--lib`/`.abi.h` 契约面不变。

## v1.3.0（2026-12-04）

> 破坏性 MINOR（D-037 的 ABI 方向 C），不是 patch。

本批为**破坏性 MINOR**（D-037 的 ABI 方向 C），不是 patch；主要交付是
[LANG-51](issues/lang/lang-51-exported-header-generic-layout.md)（`verified`）、
[LANG-52](issues/lang/lang-52-print-data-channel.md)（`verified`）与
[D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md) 的字符串出口拆分、
生成 C 的 DCE 批次（[SH-133](issues/selfhost/sh133-emit-c-dead-code-elimination.md) /
[SH-135](issues/selfhost/sh135-default-build-dead-code-elimination.md) /
[TEST-31](issues/testing/test31-emit-size-budget.md) /
[TEST-32](issues/testing/test32-lib-contract-full-surface.md) 均 `verified`，
[SH-134](issues/selfhost/sh134-core-unit-split.md) `rejected`），另含 `v1.2.6` tag
之后入树的 fix 与测试台账收口。本段为 v1.3.0 正式发布记录。

### 破坏性变更：LANG-51 导出头 ABI 方向 C

导出 `.h.ct` 的 `pub struct` 及其泛型实例在公开头里只有两种合法形态：

- **完整布局**：全字段 `pub`，或全私有但属核心完整布局类型（`Box` / `Option` / `String` 等）；
  布局、胶体与方法由**能给出完整布局的唯一属主头/单元**发布一次。
- **不透明（tag）**：含任一非 `pub` 字段的混合可见性类型，头里只有 `struct X;` 与
  指针 API；按值使用（含定义单元内）在 Ct 阶段硬错，不再落到 `cc` 的
  `field has incomplete type`。

同时删除 `#ifdef CT_UNIT_PRIVATE` 双视图：公开头与实现视图必须同尺寸，同一 tag 不得有
两种字段集合。完整布局实例的所有者、`MapEntry` 先于 `Map`、内层先于外层，以及递归/
不可闭合形态的固定诊断见
[语言规范 §4.11.2 / §4.51](docs/language-spec.md#4112-字段级可见性lang-9--v0-ph-73)。

**这会改头文件与 ABI，旧用法需要迁移，不能按 patch 混入。**

### 迁移清单（LANG-51 §8.6 的完整清单保持有效）

1. **混合可见性导出类型降为 tag**：`pub struct` 只要含任一非 `pub` 字段，头里不再有字段；
   消费方改为 `X *` + 指针 API。
2. **按值使用在 Ct 硬错**（定义单元同样）：`X v;`、`X a[n]`、`X f(X)`、返回 `X`、
   字段 `X`、`sizeof(X)` 与含 `X` 按值的泛型实参均报
   `opaque type '<tag>' cannot be used by value; use a pointer (D-037)`。
3. **`#ifdef CT_UNIT_PRIVATE` 删除**：生成物不再出现该宏；外部头解析器改读 tag。
4. **实例布局/方法随唯一属主头/单元落码**：手工 C 集成必须包含属主头并链接全部
   `ct build` 产物，不能只拿单个 `.c`。
5. **实例方法变为属主单元的外部符号**：`nm` 面变大；`.abi.h` 公开声明不变。
6. **递归/不可闭合元素形态新增硬错**：`Foo { Vec<Foo> }`、互递归（按值）改为指针或去掉自引用。
7. **层活集补洞**：类型只用的 `Vec<String>` / `Map<String,User>` 会强制 `String`/`Str`/`Vec`
   等层单元进入产物与头包含；产物文件集可能比 `v1.2.6` 大。
8. **不回归**：`Foo { Vec<Foo*> }` 指针字段、`Vec<int>`、`Map<int,int>`、`Vec<Foo *>`、
   `Map<char *, Foo *>` 不变。

### 破坏性变更：`print` / `println` 数据通道，`printf` 格式通道（D-039）

`print` / `println` 只写 receiver 的字节，不再解释 `%`、不再接受额外实参；
`println` 追加恰好一个 `'\n'`。格式化改为显式出口 `printf(...)`，不自动换行。

- **纯数据路径零 shim**：`Str` / `String` 的 `print` / `println` 生成 `fwrite` + `fputc`；
  `char *` 的 `.m.ct` recipe 生成 `fputs` / `fprintf`。`"hello".println()` 的
  `--emit-c=single` 产物不再调用 `ct_str_emit_cstr`，`hello_lit` 21 行、
  `hello_str` 约 99 行。
- **格式路径**：`char *printf` 直接映射 C `printf`（零 shim）；`Str` / `String.printf`
  经唯一内核 `ct_str_emit` 构造 NUL 视图，保留 32 KB 阈值。删除
  `ct_str_emit_cstr` / `ct_str_write_cstr`；`ct_str_emit_raw` 保留给模板。
- **迁移**：`"x=%d".println(x)` → `"x=%d\n".printf(x)`（或
  `"x=%d".printf(x); "\n".print();`）；`write` / `puts` 仍是数据通道别名。
- **字节语义**：`Str` / `String` 的数据通道保留内嵌 `\0`；`char *` 的数据通道与
  格式通道都在首个 NUL 截断；`%` 只有 `printf` 解释。完整表格见
  [§4.78](docs/language-spec.md)。
- **不回归**：`--lib` / `.abi.h` / `struct` 布局 / vtable / `ct_*` 符号名不变。

### DCE 批次：自用面裁剪 + 契约面守卫（`v1.2.6` tag 之后入树）

按 [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md) 的「契约面全量、自用面裁剪」，生成 C 的自用产物
不再整单元输出；独立复核报告见
[DCE 批次复核](docs/reviews/2026-12-04-dce-batch-rev.md)。

- **`--emit-c`（SH-133，`verified`）**：`multi` / `single` 按 decl 级可达性裁剪运行时
  定义与声明；无派发的 vtable 整表不发射，部分派发只初始化可达槽；`--lib` 不裁。
  `hello_str` 的 `single` 636 → 126 行、`multi` 运行时 610 → 91 行；契约面
  `lib-contract: OK (27 checks)` 与 `sh131-portability: 26 passed` 不变。
- **默认 `ct build`（SH-135，`verified`）**：同一 keep-set 作用于内置单元 `.c` / `.h`；
  用户单元完整保留，`--lib` 不读取 keep-set；缓存仍按内置单元强制 dirty，增量与
  clean 构建逐字节一致。`hello_str` 的 `String.c` 393 → 83 行、`Str.c` 290 → 32 行。
- **体积门禁（TEST-31，`verified`）**：`check-emit-size.sh` 锁 5 条预算
  （140 / 40 / 110 / 25 / 10，只降不升）与死符号 / vtable / 行为 / 确定性，共 37 项；
  `check-all` 软接线、macOS CI 硬跑。
- **契约面守卫（TEST-32，`verified`）**：`test/ast/lib_contract.sh` 锁 `--lib` 的
  7 个层单元、符号族、`.abi.h` 与 A/B 变体一致性，共 27 项，接为 `check-all` 硬门禁 15。
- **SH-136（`verified`）**：`ct_spell_plan_add_mappro` 的 `reach[64]` 与
  `seen[64][256]` 改为按单元表 / 行数动态增长，>64 单元构建不再越界写；70 单元与
  95 单元自举在 ASan/UBSan 下 0 报告。
- **SH-134（`rejected`）**：decl DCE 已让按需产物（`len`-only 69 行 / `slice`-only
  97 行）达标，拆 `lib/core` 大单元无额外收益、槽表改造风险不对称；不执行拆分。
- **证据链（U4）**：红证 `2b50418b9` / `94a9761b4` / `b6254dc1f` 在侧支，树干对应
  `93886c7bd` / `d4401dd4a` / `611f39858`（逐文件相同）；登记在
  [SH-133](issues/selfhost/sh133-emit-c-dead-code-elimination.md) §8.4。

### 继承自 `v1.2.6` 的 ABI / 源码兼容说明

- **LANG-50（fail-closed 前置）**：布局不可见的导出头按值使用在 Ct 阶段硬错；`1.3.0`
  不改变该文案，只把「完整布局可见」的形态从诊断转为正例。
- **LANG-47 / CQ-11**：`Str.ptr` 为 `const char *`、`String.ptr` 保持 `char *`，结构布局与
  调用约定不变，但函数原型带 `const`，**旧头文件编译的 TU 必须全量重编**。
  这两项已在 `v1.2.6` 交付，`1.3.0` 只承接其兼容口径。

### `v1.2.6` 之后入树的 fixes

- **SH-128（P0）**：直接成环分析改动态行表/边池（`CYCLE_ROWS=256` 窗口移除），
  >256 struct 不再误报；`ct check` 在 12.5k/25k/50k 三档恢复 exit 0。
- **SH-129**：arena 首次容量 `MAX_NODES` → `MAX_NODES/64`（4096 节点，约 384 KiB），
  小输入 RSS 27.4 MiB → 3.2–3.5 MiB（约 8.5×），50k 不回归；已 `verified`。
- **LANG-51 F1–F5 / REV P1/P2**：p88 pin 复测、互递归与非递归前向引用改 Ct 固定诊断、
  完整布局 Drop 的两处漏放与 `Option`/`Result` move 修复、英文 §4.11.2 镜像、
  属主头字段/ABI 面断言、seed 重钉；`lang51` 41/0。
- **DCE 批次**：TEST-31 / SH-133 / SH-135 / SH-136 / TEST-32 全部落地并 REV `verified`；
  SH-134 实测后 `rejected`（DCE 已达成按需，拆分无额外收益）。详见上一节。
- **TEST-28 / TEST-30 台账**：`test/errors` 恢复驱动（35 active / 26 retired + selftest）；
  TEST-30 修回基线行数、新增跨机记录骨架（Linux 行仍 pending）。
- **SEC-27 / SH-129**：REV 复核后转 `verified`；安全残余仍按威胁模型接受项保留。
- **TEST-28 / TEST-29 / TEST-30**：已交付部分有证据，未完成部分（FR-09/19、CI 样本、
  GCC 基线与跨机 Linux 行）**保留 `deferred` 并写触发条件**，未伪造 `verified`。

### 已知边界（如实登记，不阻断本批准备）

- **`--emit-c` 不是稳定 C ABI**：自用面按可达性裁剪，运行时声明面随入口缩小；
  直接调用运行时私有符号的 C 宿主应改用 `--lib`（契约面全量）。
- **用户 vtable 未派发槽可能为 `NULL`**：`--emit-c` 两种形态对内置层与用户单元的
  vtable 同口径裁剪；有派发时只初始化可达槽，未派发槽为 `NULL`，调用点必须保证
  不命中。`--lib` 的 vtable 整表全量；默认 `ct build` 只裁内置层。
- **声明面缩小（U2）**：`--emit-c` 用户段仍可能带 `extern` 声明而无定义（实测
  `ct_U16String_Drop_drop`、`ct_String_Drop_drop`）；「声明与定义一起裁」只对
  `ct_runtime.h` 成立。该现象在 `v1.2.6` 前已存在，不是 DCE 批次回归；修法是把
  keep-set 移入 `LModulePlan`，另立卡，不在本批声称已修。
- **shim 根未实现**：DCE 的根集合不读取 `*.shim.h` / `*.shim.c` 文本；当前仓库所有
  shim 都不命名内置运行时符号（`grep` 0 命中），将来若命名会在链接期显式失败，
  不会静默错删。
- **DCE 机制偏差**：keep-set 落在发射产物的 decl 级名字闭包，未迁入 `TGraph`；
  REV 已接受（过近似、不会错删），图化重构不在本批。
- **指针前向引用**：`Vec<B *>` 写在 `B` 之前仍只在 `cc` 失败；不属本次按值形态，
  见 [LANG-51 §11.4](issues/lang/lang-51-exported-header-generic-layout.md)。
- **用户泛型双实参**：`Pair<A,B>` 两个非内建按值实参仍无法由单一头闭合，
  保留 LANG-50 的指针建议。
- **Linux LSan**：本机 Apple clang 无 LSan，macOS `leaks` 0/0 不等价于 Linux CI；CI 腿未在本机执行。
- **GCC / 跨机**：`test/codegen-baseline.tsv` 仍无 `compiler=gcc` 行，跨机记录只有
  macOS 参考行，见 [TEST-30](issues/testing/test30-codegen-quality-gates.md) §8。

### 发布动作（所有者手工，本段不作完成声明）

1. 把版本落点（`CTC_VERSION`、`README.md`、`docs/README.md`、`AGENTS.md`）移到 `1.3.0`；
2. 把本段标题改为已发布日期，并按 D-037 / LANG-51 §8.6 附迁移说明；
3. 创建 annotated tag `v1.3.0` 并推 tag（按 6.7 V-7，本段不代做）。

## v1.2.6（2026-12-04，代码生成批）

本批集中处理生成 C 的质量：`--emit-c` 两形态与回溯、C99 可移植性与符号卫生、
发射器去冗余，以及两项语言/ABI 契约（LANG-50 导出头诊断、LANG-47 `Str.ptr` const）。
SH-129（arena 首次容量）未随本批交付，仍 `open` 等评审方基线。

### 语言 / ABI

- **LANG-50（诊断先行，fail-closed）**：导出 `.h.ct` 的 `pub struct` 按值使用布局不可见的
  泛型实例（如 `Vec<String>` / `Vec<UserStruct>` / `Map<String,UserStruct>`）时，`ct build`
  在写头前、cc 之前给出固定 Ct 诊断并非零退出，不再生成不完整 C：
  `exported field '...' uses generic instance '...' whose layout is not available in this header; use a pointer field (D-037)`。
  指针字段、`Vec<int>` / `Map<int,int>` 等完整布局形态、`String` / `Option<int>` 与普通 `.ct`
  不受影响；`ct check` 单单元路径不覆盖多单元导出头。完整布局支持留给
  [LANG-51](issues/lang/lang-51-exported-header-generic-layout.md) / `1.3.0`。
- **LANG-47 / CQ-11（源码级不兼容，需重编）**：`Str.ptr` 由 `char *` 改为 `const char *`，
  `String.ptr` 保持 `char *`（所有者写入/`free`）；`String -> Str` 的每个视图经
  `ct_str_view(const char *, int)` 显式收窄；只读 `Str` 参数/返回值在生成 C 中同为 `const`；
  `Str` 字面量不再发射 `(char *)` cast。**结构布局与调用约定不变**（`sizeof(Str)` /
  偏移在 LP64 仍为 16 字节），但函数原型带 `const`，旧头文件编译的 TU **必须全量重编**，
  旧 `.o` / 预编译库 / dist 产物在重编前不得声称兼容。生成 C 的 `-Wcast-qual` 与
  `-Wdiscarded-qualifiers` 在 15 语料降为 0；goldens（`--emit-c` 多文件与 `=single`）、
  seed、codegen baseline 已重生成。审计与迁移表见
  [LANG-47](issues/lang/lang-47-str-const-ptr-abi.md)。

### 代码生成

- **SH-130（`--emit-c` 两形态）**：默认 `ct build --emit-c` 产用户 `.c`/`.h` + 一份独立
  `ct_runtime.c`/`ct_runtime.h`（用户 TU 只 `#include "ct_runtime.h"`）；`--emit-c=single`
  保留单文件形态，运行时段后置、用户代码在前；非法取值非零退出并列出两种取值。
  两种形态都为每个用户函数补 `/* <稳定路径>:<声明行> */` 回溯标记（含 trait /
  inherent / generic impl 方法，O1 修正声明行），生成物不写绝对路径，同输入两目录
  逐字节一致。`--emit-c=bogus` 用法与 `build --help` 同步。见
  [SH-130](issues/selfhost/sh130-single-file-emit-layout.md)。
- **SH-131（可移植性与符号卫生）**：`.format()` / owning 实参临时在声明、`return`、
  调用实参三条路径展开为具名临时与普通 C99 语句，不再发 GNU 语句表达式；sret 改为
  具名 `__ct_retvalN` + 普通 `return`，删除列 0 裸块；非 `pub` 生成函数与运行时内部
  辅助一律 `static`，导出统一 `ct_` 前缀，`nm -g` 全局 `T` 只剩 `main` + `ct_*`。
  15 语料 `cc -std=c99 -pedantic-errors` 全过；`sh131-portability: 26 passed, 0 failed`。
  见 [SH-131](issues/selfhost/sh131-codegen-portability-symbols.md)。
- **SH-132（发射器清理）**：`return` 后不再发第二组 defer 清理；显式 `release()` 后抑制
  同作用域自动 release；按 TU 去重 `#include` 与原型；聚合初始化、attribute 空格与
  `$` 标识符归一；只读接收者去 `(struct X *)self` 自转换、内部名收敛 `_ct_*`；
  头文件 guard 统一 `CT_`、`retain(&place)` 括号与最长行收敛。`sh132-cleanup: 14 passed`。
  顺带按最坏前缀放大 `lw_rewrite_raw` / `lw_rewrite_struct_init` 缓冲，消除
  sanitizer 容量偏小。见 [SH-132](issues/selfhost/sh132-emitter-cleanup.md)。

### 已知边界（如实登记）

- **A3 条件表达式边界（SH-131）**：`?:` 的值分支、`if` 条件等条件子树整体不提升
  （保求值次数与语义），其中的 `.format()` 仍发 `({ ... })`；当它出现在声明初值 /
  `return` / 调用实参时，该语句需要 GNU C，不满足 `-std=c99 -pedantic-errors`。
  三处直接路径为 0，条件分支不是本修复引入的回归，作为文档化边界保留；`&&` / `||`
  与 `?:` 分支里的 `format().len()` 仍先被既有临时对象规则拒绝。
- **`const self` 边界（SH-132）**：只读接收者未加 `const`——跨 vtable/ABI 的只读分析
  未落地，强加会让现存 `retain`/`release`/`len` 调用丢限定符。本批交付去自转换与
  `_ct_*` 收敛，`const self` 是否另立卡由 REQ 定。
- **容量边界**：直接成环分析仍只覆盖固定窗口（256 行 / 每 struct 64 条出边），
  超出由 W-MEM-007 明确报告“未分析”，不静默；`lw_rewrite_*` 缓冲改按最坏 4 倍
  估算，是保守放大而非动态容量；`MAX_*` 容量表仍未动态化。
- **SH-129 未随本批**：arena 首次容量仍按 `MAX_NODES`（约 37 MiB），待评审方小输入
  基线到位后另开窗口。

## v1.2.5（2026-12-03，架构批）

本批为 `v1.2.x` hotfix 架构批次，不含用户可见语言/ABI/诊断变更；生成 C 与 `v1.2.4`
baseline 逐字节不变。`v1-PH-3`（v1.3）已取消，Q-7 随本批交付。

### 架构

- **Q-7 / D-033**：ABI 头、ADT 生命周期与 map prologue 的拼写文本迁入 `LModulePlan`
  的 `LSpellRow` 行表；三条路径零 `Symbols` 读取，生成 C / map / model 与 baseline
  `c66e6c67` 逐字节相同。S1–S4 = `356071f6` / `c3b6f5ef` / `f540c803` / `663230cf`；
  REV 复核通过（[报告](docs/reviews/2026-12-03-q7-rev.md)）。
- **SH-127**：`parse_postfix` 1,653 → 136 行（≤400），`Lower::lw_one_stmt` 1,016 → 67 行，
  17 个 `lw_stmt_*` 切片最长 291 行（≤500）；LIR/emitter 镜像谓词新增 8 件 AST/LIR
  对拍夹具，2 件在基线红、HEAD 绿；1,254 语料 + 82 模块入口 + 自举树 0 differences。
  REV 复核通过（[报告](docs/reviews/2026-12-03-sh127-rev.md)）。
- **SH-128**：新增 W-MEM-007 直接成环容量窗口诊断（>256 行 / >64 出边不再静默，
  `ct check` / `leaks = error` 升 error）；4,097 条 `own`/`borrow` 超限给可操作错误；
  分层棘轮 `frontend→backend` 40 → 38 行、`parse→Memory` 28 → 26 单元，
  `backend→frontend` 178 行不变。REV 复核通过
  （[报告](docs/reviews/2026-12-03-sh128-rev.md)）。
- **SH-126 B1–B4**：`Pkg` 去命名空间 trait + 6 组件；`Diag` / `ParseSupport` / `Driver` /
  `TypeCheck` 四单元两段拆分；`Symbols` 四组窄入口（`sym_type_*` / `sym_fn_*` /
  `sym_scope_*` / `sym_adt_*`）+ `SymbolOps` 私有化；`Lower` 拆五单元、
  `EmitExpr` 抽 `OwnershipPlanner`、`g_sb` 在 `backend/emit/**` 清零；`parse_primary`
  与 `build_main` 分派化。
- **S10**：`Lower` 两条判别路径改穷尽 `match`；`OwnershipPlanner` 改为有状态对象，
  15 个定长行数组 → 4 个 `Vec<行记录>`；`own_decide` 单一决策入口（RETURN）。
- **S11**：新增 `tools/dogfood_metrics.py` 与 18 域基线，C 风格信号只降、L2 特征只升；
  `backend/emit` 的 `array_field` 23 → 13、导出的 `global_state` 3 → 0、
  `vec` 14 → 18、`match` 8 → 9（对首次基线）。B4e / O3 复核通过
  （[报告](docs/reviews/2026-12-03-sh126-b4e-rev.md)）。

### 已知边界

- `own_decide` 目前只覆盖 RETURN；DECL / ASSIGN / JUMP 仍走既有 `sb_*` 入口，不做半搬。
- `FldSnap` 仍是 128 行的 if-merge 快照（既有契约），不是未完成的行表。
- `parse_primary` / `Module::build_main` 只评估、未拆；CLI 选项组合没有独立逐字节 oracle。
- 容量表未动态化：>256 行仍只分析前 256 行，但会明确报告“未分析”，不再静默。
- `backend→frontend` 178 行未减（shared 层下移与 `ParseContext` 留后续片）；
  Q-7 的 S1 盘点表未作为独立书面交付物入库。
- SH-126/127/128 已按 REV 报告转 `verified`；剩余边界分别登记在三条 issue 的收口节。

### 说明

- 版本落点：`selfhost/ct-ast/main.ct`、`install.sh` 默认 ref、README/README.en、
  docs/README/docs/README.en、`docs/dist.md`/`docs/dist.en.md`、`AGENTS.md` 当前版本、
  p39 ABI banner、p80/p81/p82 版本断言。
- **tag 由所有者按收口流程执行**；本提交不创建、不推送 tag。

## v1.2.4（2026-12-02，质量门禁与文档批）

### 门禁与测试

- **TEST-28 / FR-03**：`test/security/run.sh` 从“只报告”转为第 9 道硬门禁；任一探针失败
  （含 EXPECTED-FAIL 仍复现）或套件缺失都会让 `check-all.sh` 非零。nightly 新增
  `perf-sec08` 作业，固定 12.5k / 25k / 50k 三档并记录中位与倍率。
- **TEST-29**：`perf-sec08` 的两个倍率上限由 2.5× 收紧到 2.2×；v1.2.3 基线上 t25/t12.5
  为 1.85–1.91×、t50/t25 为 1.90–2.00×（本地 10 轮），收紧后连续多轮绿。
- **TEST-30**：新增 `selfhost/check-codegen-quality.sh`、`test/codegen-baseline.tsv` 与
  3 个生成 C golden。G1-T1（`-std=c11 -Wall -Wextra -Wpedantic`）在 15 个语料上硬零；
  T2 扩展集按（语料、编译器、类别）ratchet；G3 同机两次发射路径归一后逐字节一致；
  G2/G4 记录基线。`check-all.sh` 以 `--soft` 接入，macOS CI 另跑一次硬门禁。

### 文档与发布

- **DOC-117**：`E-PARSE-020` 拆分出 `E-PARSE-023`（range bound 越界）；`E-LOWER-002`
  退役后不再被源码引用；码表总数与分域计数、中英文码集合由 `check-docs` 断言；
  `lang-21/24/37` 的旧状态表述改为历史记录；`tour` 计数订正为 18 簇 80 样；
  tutorial/guide 的 4 个重复 C 代码块收敛到 language-spec 单一来源。
- **PKG-17 / FR-22**：dist tarball 增加 `LICENSE` 与 `LICENSE.EXCEPTION`；
  `docs/dist.md` 的内置层计数订正为 13，`p83_dist.sh` 与 `check-dist-install.sh`
  断言两个许可文件存在且非空。

### 说明

- 本版本同步创建 GitHub Release（`PUBLISH_TAGS` 含 `v1.2.4`）。

## v1.2.3（2026-12-02，仅 tag，不出 GitHub Release）

### 破坏性变更

- **`ct get` 不再按名字解析外部包**：本构建删除了内置官方 pin 表。
  - 裸名（如 `ct get std`）一律硬错，诊断会提示改用 git URL、本地目录或显式索引行；
  - `<publisher>/<name>`（如 `ct get ct/std@0.20.0`）必须提供 `--index <file>` 或 `CT_INDEX`；
  - `ct update` 不再把旧 `std/std` 锁行自动迁移为 `ct/std`，改为明确诊断；
  - 可用替代：`ct get https://github.com/ct-pkg/std`、`ct get ./path-to-std`、
    `ct get --index <file> ct/std@0.20.0`。

### 修复

- LANG-48：ADT 构造 payload 接受字符串字面量（`Msg.Text("hi")`），与普通调用和声明初始化一致；
  `CT_BINDING_CONVERSION=0` 仍恢复旧的 `expected/got` 硬错。
- LANG-49：`U16String.from_utf8("abc")` 端到端可用；生成的 C 直接传 immortal `struct Str`，
  消除“`ct check` 绿、`ct build` 红”；`U16String x = "abc"` 仍硬错。

### 说明

- 本版本只打 tag，不创建 GitHub Release（`PUBLISH_TAGS` 不含 `v1.2.3`）。
