# REF-1 W8 报告：R6-revdep-2 反向 import 归零；R6-2c 未开工；G1 未交付

> **2026-12-06 REV 判定后记（记录式）**：本报告的 §4「G1 未交付」是 DEV 当轮按
> R6-2c 口径的自述。独立复核按 [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) D2 的明文重新判定：
> **G1 交付成立**（14 目录 + 每模块 `module.toml` + 无反向 import + 旧目录消失；
> E5-7 命令列全绿），**R6-2c 不属 G1 必要条件、转 P5 后续**；R6-2c 未做，
> **P5 交付不签**。版本仍 `1.3.1`。完整证据与口径见
> [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)；本报告正文保留 DEV 当轮记录，
> 不改写历史。

> **本报告不写「重构完成」，也不写「G1 交付」。** W8 的交付是 **R6-revdep-2**：
> `grammar → semantics` 的 31 条反向 import 全部拆除（`check_revdep` observed=0，
> 白名单为空）。路径改为纯数据入口，解析期语义调用改为 grammar 自有的
> `ct_PsSem` 函数指针入口，由 `semantics/ParseEntry.h.ct` 绑定、`main.ct` 启动时注入。
> **R6-2c 未开工**：`build/module.toml` 的 deps 仍 11；`Module.h.ct` 仍有 6,584 行，
> 对 source/ast/symbols/lex/grammar/diag/tir 有 900+ 处活引用；没有删 deps 造假。
> 版本保持 **1.3.1**，REF-1 归 `v1-PH-3`；未 push、未 tag、未改 `CTC_VERSION`。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6i`，分支 `issue/ref1w6i` |
| 基线 | `fa7fa95c5`（W7 HEAD） |
| 本轮提交 | `a0f1c11d3`（红）→ `fb92bae4d`（路径纯数据）→ `0530cc8dc`（结构夹具红）→ `78371cd86`（入口化）→ `8fdc967a4`（零告警）→ `3d12abbd5`（seed）→ 文档末笔 |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-revdep-2 / A | unit path 纯数据，491 处 `mem_path` 归零 | **交付** | §1 |
| R6-revdep-2 / B | `ct_PsSem` 入口 + `TypeChk` 归位 + `TraitSlot` 走入口 | **交付** | §2；observed=0 |
| R6-2c | `build` deps → program/semantics/emit/lir | **未开工（按片停）** | §3；deps 仍 11 |
| E5-7 判定 | 六项逐项复跑 | **机械项全绿；G1 未交付** | §4 |

## 1 反向 import：32 → 0

### 1.1 路径变成纯数据（A 片）

`semantics::mem_path` 只是 `Memory.path` 的 getter；grammar 的 491 处调用把它当
诊断路径。A 片新增 `grammar::ps_path()` / `ps_set_path()`，`Parser` 导出
`ct_parse_set_path()`；build 与 cli 在原来 `mem_set_path` 的同一位置设置同一拼写。
491 处调用全部改走 `ps_path()`，9 个只读路径的单元直接删掉 `Memory` import。

### 1.2 解析期语义入口化（B 片）

`grammar/ParseSupport.h.ct` 定义 `ct_PsSem`：own / leak / probe / ty / extra 五张
普通函数指针表（每张 ≤12 字段，opaque `void *env` 指向会话），并加 39 个
`ps_mem_*` / `ps_tc_*` / `ps_ct_*` 包装。`semantics/ParseEntry.h.ct`
提供 47 个适配函数并绑定 `Memory` / `TypeCheck` / `TypeInfer` / `TypeInitRewrite`；
`main.ct` 在启动时调用 `semantics::ct_parse_entry_bind(mem, ty)` 一次。
grammar 只调用 `ps_mem_*` / `ps_tc_*` / `ps_ct_*` 包装，不再 import 或命名 semantics。

`chk_*` 的实现在 grammar 的 `ExprTypes`（`chk_h_*` + `chk_bind`），`TypeChk.h.ct`
只是值对象 + 函数指针表，因此随实现归到 `grammar/TypeChk.type.ct`；调用点改为
`grammar::chk_*`。`TraitSlot` 仍留在 semantics（它读 AST；移到 symbols 会引入
`symbols → ast` 反向边），grammar 的 4 处调用走 `ps_ct_*` 入口。

### 1.3 绿证

```console
$ python3 test/ref1/check_revdep.py --expect 0 --no-whitelist
check_revdep: 0 reverse import(s) observed (0 in the five D-049 units), 0 whitelisted, 0 unlisted, 0 stale
$ python3 tools/layering_check.py --check
layering: 111 unit(s), 14 module(s), 0 forbidden edge(s), 0 whitelisted edge(s)
$ python3 tools/module_check.py --check --recursive
module_check: 111 unit(s), 14 module declaration(s), 62 observed dep edge(s), 0 cycle(s)
$ python3 tools/module_check.py --types
module_check: types.tsv: 308 row(s), all declared, no empty shell
$ TMPDIR=.temp sh test/ref1/run.sh
test/ref1: 142 passed, 0 failed
```

`tools/ref1-revdep-whitelist.tsv` 已清空为只有说明的注释文件；夹具
`--no-whitelist` 拒绝任何行重新出现。

### 1.4 红证（T-7）

```console
$ git log --oneline -2
a0f1c11d3 test(ref1): R6-revdep-2 grammar→semantics 归零红
fa7fa95c5 docs(ref1): W7 报告、D-051 与工作流记录
$ sh test/ref1/run.sh R6-revdep      # 红提交的树
  FAIL  grammar->semantics reverse imports = 0 (no whitelist)
check_revdep: 32 reverse import(s) observed (31 in the five D-049 units), 32 whitelisted, 0 unlisted, 0 stale
check_revdep: FAIL: 32 whitelist row(s) still present
check_revdep: FAIL: observed 31 five-type reverse import(s), expected 0
rc=1
```

结构夹具的红证（同一基线树 + 新夹具）：

```console
$ python3 .temp/redtree/test/ref1/check_parser_split.py
check_parser_split: FAIL: 1 fields were not in the baseline Parser: mem   rc=1
$ python3 .temp/redtree/test/ref1/check_stmt_split.py
check_stmt_split: FAIL: 1 fields were not in the baseline Stmt: mem       rc=1
$ python3 .temp/redtree/test/ref1/check_semantics_slice.py
check_semantics_slice: FAIL: 23 grammar -> semantics import(s) remain    rc=1
```

## 2 行为不变

- seed 与 ct-ast 自举：新编译器发射自己的 C，与旧 seed 的发射结果 `diff -r` 为空
  （修复点：路径来源、入口表、`TypeChk` 归位均不改变输出）。
- 79 用户语料 / 25 goldens / 4 个 emit goldens 逐字节（见 §4 门禁）。

## 3 R6-2c：未开工，按片停

| 项 | 实测（`78371cd86`） |
| --- | --- |
| `selfhost/ct-ast/build/module.toml` deps | **11**：`source ast diag emit grammar lex lir program semantics symbols tir` |
| 目标 | 4：`program semantics emit lir` |
| `build/Module.h.ct` | **6,584** 行 |
| `build` 对非目标模块的限定引用 | source 221、ast 201、symbols 306、lex 108、grammar 59、diag 51、tir 8（合计 954） |

S1–S6 是依赖倒置而不是 import 改名：`Module` 同时是解析器宿主、符号表宿主、
发射宿主与 TIR/LIR 编排者。要把 deps 降到 4，必须把 unit 装载/解析、符号表
生命周期、诊断路径与 TIR/LIR 入口整体外移，约千处引用、数千行搬动。W8 的窗口
优先完成可独立验收的 R6-revdep-2；R6-2c 按片停，没有半成品、没有假 deps。
`semantics/ParseEntry.h.ct` 是 S2 方向的一个可用基础（parse-time 语义入口），
但 `build` 侧尚未使用它。

## 4 E5-7 判定：机械项全绿，G1 仍未交付

| # | 判据 | 命令 | 实测 | 结论 |
| --- | --- | --- | --- | --- |
| 1 | 14 模块 + 每模块 `module.toml` | `python3 tools/module_check.py --tree` | rc=0；14 声明；旧目录不在 | **绿** |
| 2 | 模块图无环 | `python3 tools/module_check.py --check --recursive` | `111 unit(s), 14 declaration(s), 62 edge(s), 0 cycle(s)` | **绿** |
| 3 | 真实类型清单、无空壳 | `python3 tools/module_check.py --types` | `308 row(s), all declared, no empty shell` | **绿** |
| 4 | 类型 ≤12/12 | `python3 tools/module_check.py --limits --fields 12 --methods 12` | rc=0 | **绿** |
| 5 | 函数 ≤250 | `python3 tools/fn_size.py --all --max 250` | `2125 function(s) measured, cap 250`，rc=0 | **绿** |
| 6 | 四类直读 = 0 | `python3 tools/direct_read_check.py --check --expect 0` | `total 0` | **绿** |
| 7 | **无反向 import** | `python3 test/ref1/check_revdep.py --expect 0 --no-whitelist` | **observed=0；0 whitelisted** | **绿** |

> E5-7 的机械判据已全部转绿（第 7 项是本轮翻绿的关键）。但 **G1 交付不成立**：
> 任务口径把 R6-2c（build deps 11→4）列为 G1 的最后两项之一，而本片未开工；
> `build` 仍不是“只做编排”。因此本报告只写「E5-7 机械项全绿」，不写「G1 交付」。

## 5 门禁

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `CT_C_BOUNDARY=allow bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | check-all 内 gate 8 | **1845 passed, 0 failed, 6 skipped** |
| check-warnings | check-all 内 gate 9 | **724 ok, 0 failed** |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（108 .c + 110 .h，两轮逐字节，手改负例红）** |
| goldens | `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <bin>` | **25/25 · 4/4** |
| pkg | check-all gate 7 | **165 passed, 0 failed** |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks，无 sanitizer 报告）** |
| REF-1 | `sh test/ref1/run.sh` | **142 passed, 0 failed** |
| --lib 契约 | check-all gate 15 | **27 checks OK** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3** |
| docs | `python3 test/docs/check-docs.py` | **OK（v1.3.1，10 hard gates）** |

> goldens 与 check-all 需要 `CT_C_BOUNDARY=allow`：5 个 2016 年代的用例带
> `#include`/函数式 `#define`，严格边界下会被拒；这是既有用例口径，不是本轮回归
> （冻结 seed 在同样命令下也是 20/25）。

## 6 未完成与下一步

| # | 未完成 | 建议 |
| --- | --- | --- |
| 1 | R6-2c build deps 11→4 | 按 [S1–S6](ref1-r6-2c-project.md) 独立立项；本轮 954 处 build 引用未动 |
| 2 | `build` 的 Parser/TBuilder/Verifier/Lexer 边界外移 | 与 R6-2c 同一片；`ParseEntry` 可复用 |
| 3 | D-051 的签收状态 | D-051 是 proposed；本轮归零已使其“白名单”前提消失，需 REQ/EDITOR 记录式签收后更新 |
| 4 | `Module.h.ct` 6,584 行 | R6-2c 的 S1–S5 范围 |

> 版本仍 **1.3.1**；不 push、不改版本、不 tag；不写「重构完成」「G1 交付」。
