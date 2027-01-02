# tools/ 工具索引

面向仓库维护者的小工具；都是 std-lib Python 或 POSIX shell，不装依赖。

| 工具 | 用途 | 入口 |
| --- | --- | --- |
| `check.sh` | 治理门禁 G0–G9 与 `lint`/`fmt-lock` 子命令的统一入口 | `bash tools/check.sh g0` … `g9`、`bash tools/check.sh lint`、`bash tools/check.sh fmt-lock` |
| `ci-preflight.sh` | CI-20 前置检查：Python >= 3.7 与治理门禁脚本齐全，缺一即失败（不 skip） | `bash tools/ci-preflight.sh` |
| `ci-gates.sh` | CI-20：逐条跑 `g1/g2/g4/g5/g6/g7/g9`（外加 `oo` 子节）并打印每道退出码，任一红即失败 | `bash tools/ci-gates.sh [g1 … oo]` |
| `oo-gates.sh` | **S7-01 OO 子节（D-099 裁定一）**：逐条跑 naming/view/ddr/type-cap 四道阶段性棘轮，缺失即红不 skip；check-all 硬链 | `bash tools/oo-gates.sh [naming view ddr type-cap]` |
| `migrate_lint.py` | **P-1.3 迁移 lint**：指针时代站点的三档 dry-run（可自动 / 需人工 / 语义需确认） | `python3 tools/migrate_lint.py` |
| `check-feature-matrix.py` | S8c 特性矩阵一致性（`g4` 调用） | `python3 tools/check-feature-matrix.py --strict` |
| `fr09_matrix.py` | TEST-33 FR-09 能力/诊断码覆盖矩阵：生成、`--check`、收口 `--strict`、负例 selftest | `python3 tools/fr09_matrix.py --check` / `--strict` / `--write` / `--selftest` |
| `gates/type_level_check.py` | REF-3b 类型级 OO 门禁（`g1` 调用）：行为类型的方法/自由实例/自由工厂，基线只缩不涨 | `python3 tools/gates/type_level_check.py [--report]` |
| `check-dg09-scope.py` | **DG-09 文件作用域可变状态（D-117，`check-ast` 调用）**：单位=定义；(a) 值形态报数 + 棘轮、(b) 单例存储与 `ns_stateful_types` 只降不增、(b) 登记表逐条对账 | `python3 tools/check-dg09-scope.py --class a\|b\|ns-stateful`、`--register`、`--report`、`--selftest` |
| `p85_inventory.py` | 语料清单 / sha256 pin（改动 `examples/**` 后重生成） | `python3 tools/p85_inventory.py …` |
| `limits_sync.py` | 容量上限镜像一致性 | `python3 tools/limits_sync.py --check` |
| `ct_fmt.py` | **LANG-69 fmt MVP 层**：行尾/EOF 保守规范化（`--write` / `--check`）；规则见 [ct-fmt-mvp-rules](../docs/planning/ct-fmt-mvp-rules.md) | `python3 tools/ct_fmt.py FILE...` |
| `gates/fmt_lock_check.py` | **LANG-69 LOCK-SHAPE1 fmt 锁**：全树 tracked `.ct` 逐一对照 MVP 形状；selftest 带正/负夹具 | `python3 tools/gates/fmt_lock_check.py [--selftest] <root>` |
| `sh94_split_check.py` | SH-94 拆分的函数体多重集检查 | `python3 tools/sh94_split_check.py …` |

## migrate_lint.py（P-1.3）

```sh
python3 tools/migrate_lint.py --selftest              # 正/负夹具，13 例
python3 tools/migrate_lint.py                          # 三档汇总（dry-run）
python3 tools/migrate_lint.py --list                   # 按档列出站点
python3 tools/migrate_lint.py --format tsv             # 站点明细
python3 tools/migrate_lint.py --files                  # 每个文件一行（清单）
python3 tools/migrate_lint.py --format json            # 机器可读
```

- **只读**：没有 `--write`，不修改任何 `.ct`；dry-run 是唯一模式。
- 扫描 `examples/`、`test/`、`lib/` 的 `.ct`；按 [test/c-boundary-allow.tsv](../test/c-boundary-allow.tsv)、
  `.m.ct`/shim 同目录、`map trait`、`#ct-raw`、`lib/**`、负例/历史夹具把 C 边界站点归入 `keep`，
  不计入三档百分比。
- 三档定义、规则表、最新百分比与清单：见
  [docs/planning/j6-evidence/p1_3_lint.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/j6-evidence/p1_3_lint.md)。
- `tools/check.sh g4` 会跑 `--selftest`；`tools/check.sh lint` 跑自测 + 汇总。

改规则时先改 `--selftest` 的夹具（正例 + 反例），再跑 `tools/check.sh g4` 与 `lint`。

## check-dg09-scope.py（D-117 / SH-209 DG-09）

```sh
python3 tools/check-dg09-scope.py --selftest        # 13 组回归夹具
python3 tools/check-dg09-scope.py --report          # 全量分解（含 (a)/(b) 明细）
python3 tools/check-dg09-scope.py --class a         # (a) 报数；> 基线即 rc=1（目标 0）
python3 tools/check-dg09-scope.py --class b         # (b) 与 ns_stateful_types 只降不增
python3 tools/check-dg09-scope.py --register        # (b) 登记表 vs 扫描 diff=0
python3 tools/check-dg09-scope.py --write-baseline  # 首跑快照（D-117 快照仲裁）
```

- **单位=定义**，文件数只作 `[info]` 报告，不作任何判据；`ns_behavior` 不入判据。
- 扫描面 `selfhost/ct-ast/**/*.ct`；**先清块/行注释，再清字符串与字符字面量体**（保留换行与列位），
  只在花括号深度 0 的花括号外取语句；`trait`/`impl`/函数/`enum`/`namespace` 块体整体不计，
  `struct`/`union` 定义体不计但其**外层声明符**照算；`[...]` 下标、`Vec<…>`、`int **` 均接受。
- 分箱：(a) 非 const、非 struct/union 值、指针目标非 struct/union；(b) `struct X y` ∪ `struct X *y`
  （指针只是持有槽，判据见 battle `sh209-dg09-scope` K4）。**不按名字前缀计数**。
- 冻结基线 `tools/gates/dg09-scope-baseline.tsv` 与 (b) 登记 `tools/gates/dg09-b-register.tsv`；
  上调基线视为口径变更，须新 D。
- `check-ast` 里 (a) 是**报告 + 棘轮**（当前 13 条未清零，硬 0 会天天红），(b)/types/register/自测是硬门禁。

改口径时先改 `--selftest` 的夹具，再 `--write-baseline` 并由新 D 追认。


## ct_fmt.py（LANG-69 fmt MVP 层）

```sh
python3 tools/ct_fmt.py FILE...          # 格式化结果输出到 stdout
python3 tools/ct_fmt.py --write FILE...  # 原地规范化（未变化不写）
python3 tools/ct_fmt.py --check FILE...  # 不写；需要格式化时退出 1
```

- 只做字节级保守规范化：CRLF/CR→LF、去行尾空格/制表符、EOF 去空行并保留恰好一个 LF；
  不改缩进、注释、字面量与 token 文本；幂等。
- 退出码：`0` 成功；`1` `--check` 发现待格式化；`2` 用法或 I/O 错误（先读全部输入再写，
  I/O 错误不产生部分改写）。
- 冻结规则（MVP 层 + 缩进/断行/括号布局口径）：[docs/planning/ct-fmt-mvp-rules.md](../docs/planning/ct-fmt-mvp-rules.md)；
  夹具 `test/ast/lang69_fmt.sh`。
- 全树锁：`bash tools/check.sh fmt-lock`（selftest + MVP 夹具 + `fmt_lock_check.py`）；
  `selfhost/check-all.sh` 13k 硬链，接线负例 `test/gates/lang69_fmt_wiring.sh`。
- **Ct 版 `ct fmt`（FMT-CT，D-77）**：`selfhost/ct-ast/cli/Fmt.type.ct`，复用
  `lex::Lexer` 实施 MVP 层 + 布局层；入口 `ct fmt [--write|--check] FILE...`，
  退出码 0/1/2 与 MVP 相同；夹具 `test/ast/lang69_fmt_ct.sh` 由 `check-ast` 硬链。
