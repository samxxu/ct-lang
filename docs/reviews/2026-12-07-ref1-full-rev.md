# REF-1 R6-2d 复核：三个 full DoD 尾项落地，重构完成仍不成立

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-07 |
| 席位 | DEV（实现/证据）；VERIFY/EDITOR/REQ/REVIEW 记录式待签 |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1full`；分支 `issue/ref1full` |
| 基线 | `62f83bd9a`（R6-2c 完成后的 HEAD） |
| 版本 | **1.3.2 不动**；不 bump、不 tag、不 push、不改 `CTC_VERSION` |
| 结论 | S1–S3 三片先红后绿；`--opaque` 方法计数、`--exports` 窄面、`--two-instance` 命令均绿。**仍不写「重构完成」**：D-045 §4 的生成头外部函数（`Lexer` 43 / `Arena` 16 / `Symbols` 202）与 singleton host 的真双实例构造仍是设计债。 |

> 本报告只做实现与证据；不改用户语法、C ABI、诊断码；D-040 D1 的单元/代码行/
> 单单元参考数按 D1.3 只记录，不设门禁。

## 0 一句话

- **可执行尾项已补齐**：`--opaque` 不再只判字段，`ArenaOps` 8→5；`--exports` 读
  `module.toml` 的窄面而不是 `pub` 类型数；`--two-instance` 有命令与 25 份夹具。
- **仍不能写「重构完成」**：D-045 说的生成头 6/5/10 需要把字段级 accessor 调用点
  迁到 `TokenStream`/`NodeRef`，是 W3 规模迁移；本批只把**方法面**收到 6/5/10。
  singleton host（`lexer_get`/`arena_get`/...）的夹具只能取同一 process handle 的
  两个指针，`--two-instance` 的严格「构造两个实例」仍未成立。

## 1 三片红/绿

| 片 | 红提交 | 实现提交 | 红证（原始输出，rc=1） |
| --- | --- | --- | --- |
| S1 opaque 方法 | `678db8874` | `fe341e6de` | `module_check --selftest`：`TypeError: check_opaque() takes 2 positional arguments but 3 were given`；旧 `--opaque` rc=0，Arena 8 方法未被检查 |
| S2 `--exports` | `2e4351dae` | `e5e521864` | `module_check --selftest`：`FAIL: exports entry count over cap: expected red`、`FAIL: main facade methods over cap: expected red` |
| S3 `--two-instance` | `044919b00` | `d9fec7a2b` | `module_check --selftest`：`NameError: name 'check_two_instance' is not defined` |

S1–S3 的实现提交的直接父都是对应红提交。红证均由 `--selftest` 产生，未用实现后代码复跑。

## 2 S1：opaque 方法计数与 Arena 8→5

`--opaque` 现在计 `impl <Trait> for <leaf>` 的方法数与叶子声明 `} use <Trait>;`
的 trait 原型数的较大者；cap 为 `Lexer` 6 / `Arena` 5 / `Symbols` 10。负例：
7 方法的叶子在 cap 6 下红，6 方法绿。

`ArenaOps` 从 8 个方法收到 5 个：`alloc` / `str_begin` / `str_put` / `str_at` /
`reset`。`grow_nodes` / `grow_strpool` / `str_end` 改为单元内 static 助手；
`arena_str_end` 仍是对外 wrapper，行为不变。

```console
$ python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols
module_check: Lexer    methods  6 (cap 6)
module_check: Arena    methods  5 (cap 5)
module_check: Symbols  methods  9 (cap 10)
rc=0
```

生成头外部函数（D-045 §4 的 W3 债）：

```console
$ for h in Lexer Arena Symbols; do printf '%s ' $h; grep -cE '^[A-Za-z_].*\(.*\);' bootstrap/ct-ast/$h.h; done
Lexer 43
Arena 16
Symbols 202
```

## 3 S2：`--exports` 窄面

旧实现按每模块 `pub struct|union|enum|trait` 数计，12 个模块超 3，和 J-1 §2.3 的
「facade 方法或窄 `pub` 函数族」不一致。新实现读 `module.toml exports`：

- 条目是 facade 类型/trait，或 `prefix_*` 形式的 `pub` 函数族；
- 每模块条目 ≤3；
- 第一条 facade 的方法面 ≤10；
- 每个条目必须能在本模块解析到声明/函数族。

14 份 `module.toml` 的 `exports` 收窄到实际对外面（2–3 条）。`Module` 的
`find_builtin`/`is_builtin_unit` 从 facade 方法改为 `module_*` 自由函数
（方法 12→10），`Driver` 的唯一调用点同步。

```console
$ python3 tools/module_check.py --exports --max 3
rc=0
$ python3 tools/module_check.py --selftest
rc=0
```

## 4 S3：`--two-instance`

命令读 `selfhost/types.tsv` 的 25 个 value/session/host 行，要求
`test/ast/two_instance/<Type>.ct` 存在，且含 `TWO-INSTANCE: <Type>` 标记、
两个实例/句柄声明（或构造调用）与一条 `if`/`assert` 不变量断言；`row` 免。

```console
$ python3 tools/module_check.py --two-instance
module_check: 25 behaviour type(s), fixtures in test/ast/two_instance
rc=0
```

夹具分三类：

- 真双会话：`TokenStream`（两个 `token_stream` 值各自 mark/reset）、`Diag`
  （`diag_session_new` 两个会话）；
- 有 `_get` 的 singleton host：两个句柄断言同址（`Lexer`/`Arena`/`Symbols`/
  `Expr`/`Parser`/`Stmt`/`Memory`/`Emitter`/`Init`/`Cache`/`Module` 等）；
- 无公开构造入口：`ct_EmitCtx`/`Driver` 用两个指针句柄；`ct_Ps*`/`ct_CheckOpts`/
  `ct_CheckPoint` 用两个值声明。

**边界**：singleton host 没有公开的第二个构造入口，夹具只证明「当前只能 acquire
同一 handle」；「无单例构造两个实例」的设计目标未成立，见 §6。

## 5 Full DoD 对照

### 5.1 D-040 D1–D4

| 判据 | 实测 | 判定 |
| --- | --- | --- |
| D1 单元 108–109 | 123 个 `.ct` | **记录**（D1.3 不设门禁） |
| D1 代码行 ≤86,422 | 92,374（去空行/注释） | **记录** |
| D1 单单元 ≤800 | 35 个 >800，最大 7,633（`emit/EmitWriters.h.ct`） | **记录** |
| D2 14 目录 / 每模块 `module.toml` / 无反向 import / 旧目录消失 | `--tree` rc=0；`--check` 123/14/56/0；revdep 0/0/0/0 | **成立** |
| D3 叶子字段可见性 | `--opaque` rc=0；生成头只有 tag | **成立** |
| D3 叶子方法面 | `Lexer` 6/6、`Arena` 5/5、`Symbols` 9/10 | **成立** |
| D3 生成头外部函数 6/5/10 | `Lexer` 43、`Arena` 16、`Symbols` 202 | **未达（W3 迁移债）** |
| D4 P2 合批范围 | 历史 W3 判据，本批不重开 | **不重判** |

### 5.2 E5-7 与新增命令

| 判据 | 命令 | 实测 |
| --- | --- | --- |
| 真实类型清单、无空壳 | `module_check --types` | 324 行，全声明 |
| 行为类型 ≤12/12 | `module_check --limits --fields 12 --methods 12` | rc=0 |
| 函数 ≤250 | `fn_size.py --all --max 250` | 2,339 函数，0 超限 |
| 四类直读 0 | `direct_read_check.py --check --expect 0` | total 0 |
| 模块/无环 | `module_check --check --recursive` | 123/14/56/0 |
| `--exports` | `module_check --exports --max 3` | rc=0 |
| `--two-instance` | `module_check --two-instance` | 25/25 夹具，rc=0 |
| `--opaque` | `module_check --opaque --leaves ...` | 6/6·5/5·9/10，rc=0 |

## 6 为什么仍不写「重构完成」

D-040 §3 的「重构完成」要求方案 §2 全部门禁绿。以下两项不是本轮能靠改工具或加夹具
消除的：

1. **D-045 生成头外部函数**：`Lexer` 43 / `Arena` 16 / `Symbols` 202，目标 6/5/10。
   这些是字段级 accessor（`lex_tok`/`lex_set_tok`、`arena_nnode`/`arena_str_*`）与
   token 谓词的公开 wrapper，调用点 2,000+；收窄要把消费者改走 `TokenStream`/
   `NodeRef`/窄会话，按 D-045 是 W3 规模迁移，不能塞进本轮。
2. **singleton host 的真双实例**：`Lexer`/`Arena`/`Symbols`/`Expr`/`Parser`/`Stmt`/
   `Memory`/`Emitter`/`Init`/`Cache`/`Module` 只有 `*_get()`，没有公开的
   `*_new()`。`--two-instance` 的 J-1 阈值是「夹具齐全」，本轮按该阈值绿；
   但设计目标「无单例下构造两个实例」未成立。

D-040 D1 的 123 / 92,374 / 35 个 >800 按 D1.3 只记录，不参与判定；不得为凑数合并。

## 7 门禁与版本

### 7.1 门禁（基线 `62f83bd9a`，实现 HEAD 见 §1）

```console
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)      # rc=0
$ bash selfhost/check-seed.sh
check-seed: OK (120 .c + 122 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ sh test/ref1/run.sh
test/ref1: 154 passed, 0 failed
$ sh test/ref1/j7_baseline.sh ./.temp/newbuild2/ct
j7_baseline: 3 passed, 0 failed          # 342 诊断 / 58 types / 4 goldens
$ bash selfhost/check-goldens-ast.sh ./.temp/newbuild2/ct
check-goldens-ast: 25/25
$ bash test/goldens/check-emit-goldens.sh ./.temp/newbuild2/ct
check-emit-goldens: 4/4
$ bash test/pkg/run.sh
summary: 166 passed, 0 failed
$ bash test/security/run.sh
security probes: 10 PASS, 0 EXPECTED-FAIL
$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (711 checks, no sanitizer report)
$ python3 test/docs/check-docs.py
check-docs: OK (5668 links, v1.3.2, 10 hard gates)
$ bash tools/check.sh g0|g1|g6|g8|g9
g0 OK / g1 OK / g6 OK / g8 OK / g9 OK
```

环境口径：本机 `test/ast/66_type_host_literals` 等 5 个旧夹具在严格 C 边界下
（`ct check --types` 无 `CT_C_BOUNDARY=allow`）会红；本轮按 W5/W6 报告的先例以
`CT_C_BOUNDARY=allow CT_HARNESS_TEMP_ALLOW=1 TMPDIR=/tmp/ref1full-tmp` 复跑
check-all，p69 的 5 个旧夹具绿；`test/ast/two_instance/` 是 REF-1 夹具目录，
不是编译器语料，`p69_fp.sh` 已加一行跳过（它们不带 `prog.ct`，check-ast 主体不扫）。

`--exports` 的收窄还让 `test/ref1/check_r6_4a.py` 需要的
`OwnPlaceKind`/`own_ret_place_decide` 留在 semantics 的 exports 里；
semantics 的条目为 3，`--exports` 仍绿。

### 7.2 p88 指标重钉

`ArenaOps`/`Module` 的源改动使 p88 的 `emitted_after` 从 151293 降到 151283；
`docs/history/p88_metrics.md` 的 live pin 同步更新，历史段保留原值并注明本次重钉。
`test/ast/p88_metrics.sh` 复跑 9/9。

### 7.3 版本与边界

- 版本 **1.3.2** 不动；未 push、未 tag、未改 `CTC_VERSION`；
- `bootstrap/` 只由 `gen-seed.sh` 重生成；未手改；
- 本批未改用户语法/C ABI/诊断码；
- REF-1 归 `v1-PH-3`，不新增 phase，不涉及 1.4.0/1.5.0。

## 8 结论

- **R6-2d 完成**（三片先红后绿、三命令绿、门禁绿）。
- **不写「重构完成」、不签「P5 交付」、不声称收口**；剩余两项见 §6。
