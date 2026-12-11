# Antigravity 门禁安全审计评估（2026-12-11）

| 项 | 值 |
| --- | --- |
| 对象 | Antigravity Prompt 1 对抗性门禁审计 |
| 结论 | **大部分成立；应作为 GATE-SEC 立即处理** |
| 性质 | 只读评估；不改代码、不 bump |
| 影响 | 在门禁修复前，不能再用“check-all 绿”证明质量 |

## 1 无争议、已立案

| ID | 发现 | 级别 | Issue |
| --- | --- | --- | --- |
| S-1 | seed 用 `find -type f` 忽略 symlink，但 `cc *.c` 会编译 symlink | **Critical** | [SH-157](../../issues/selfhost/sh157-seed-symlink-backdoor.md) |
| S-2 | strict C 边界可被 `# include`/`# define` 空白绕过；裸 C 原型/隐式调用可通过 | **High** | [SH-158](../../issues/selfhost/sh158-c-boundary-whitespace-bypass.md) |
| S-3 | CI 未运行 `g1`（free_fn/type_level）、`g2`、`g4`、`g5`、`g6`、`g7`、`g9` | **High** | [CI-20](../../issues/ci/ci-20-run-all-gates-in-ci.md) |
| S-4 | `free_fn_check --write-baseline` 可给新 unit/重命名 unit 写入新债 | **High** | [SH-159](../../issues/selfhost/sh159-baseline-write-integrity.md) |
| S-5 | `type_level_check --write-baseline` 在空 baseline 时允许新债 | **High** | [SH-159](../../issues/selfhost/sh159-baseline-write-integrity.md) |
| S-6 | `p85_inventory` 扫描盲区；`.shim`/非 main `.ct` 不扫 | **High** | [SH-160](../../issues/selfhost/sh160-scanner-blind-spots.md) |
| S-7 | `ct build --lib` 可泄漏 `const struct`/`String *`/`Box *`/`_vtbl`/fn-ptr/未契约符号 | **High** | [SH-161](../../issues/selfhost/sh161-lib-abi-surface-leak.md) |
| S-8 | `g0`/`g9`/goldens 缺文件时 fail-open | **Medium–High** | [SH-162](../../issues/selfhost/sh162-gate-fail-open.md) |
| S-9 | `secret_scan` 只扫固定扩展，漏 `.env`/`.pem`/`ct.pkg` | **Medium** | [CI-21](../../issues/ci/ci-21-secret-scan-all-text.md) |
| S-10 | `CT_C_BOUNDARY=allow` 覆盖显式 `c-boundary = strict`；父 `ct.pkg` 继承 | **Medium** | [SH-163](../../issues/selfhost/sh163-c-boundary-env-override.md) |

## 2 有争议/不立案

| 项 | 原因 |
| --- | --- |
| B-form `NULL` dispatch 解引用 | D-055 规定 `self == NULL` 是调用方违约/UB；可硬化，但不是契约破坏 |
| seed 全量 rebuild OOM | 报告自述环境限制；安全关键阶段已确认，不能据此否定或扩大结论 |
| Python 3.6 `capture_output` 崩溃 | 宿主环境问题；应做前置检查，不混入门禁判定 |
| 部分 CWE 定级 | 方向成立，具体 CWE 可调整 |
| 攻击者模型 | 多数需要改仓库/PR/环境变量；属供应链/贡献者威胁，不是远程匿名攻击 |

## 3 影响

- seed 完整性不可信；
- strict C 边界不可信；
- 计数/类型门禁可被同数替换/新 unit 绕过；
- CI 不跑关键门禁；
- ABI `--lib` 可泄漏未契约符号；
- fail-open 让“缺文件”变成绿。

## 4 处置顺序

1. **SH-157** seed；
2. **SH-158** C 边界；
3. **CI-20** CI 接线；
4. SH-159/160 baseline/扫描器；
5. SH-161 `--lib` ABI；
6. SH-162 fail-open；
7. CI-21/SH-163 P2。

## 5 结论

> 先修门禁完整性，再冻结 BOOT-C/ABI 的 baseline。
>
> 现有 `free_fn_check`/`type_level_check` 的绿，不足以证明没有新增债务。
