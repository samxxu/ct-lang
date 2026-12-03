# SEC-02 · 包 `cflags/ldflags` 经建议命令二次注入

| 项 | 值 |
| --- | --- |
| 模块 | security / packages（`ct install` 建议命令 + `cc` 命令行） |
| 定性 | 命令注入：不可信元数据进入 shell |
| 严重度 | **High（S1）** |
| 优先级 | **P1** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [PkgInstall.h.ct:1048](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L1048)、[Module.h.ct:4635](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4635) |
| 任务卡 | [F03](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F03） |
| 报告项 | [SEC-02](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

恶意包 `ct.pkg` 的 `cflags/ldflags` 经 `ct install` 的建议命令进入 shell，形成命令注入。

## 证据

`cflags = -O1 ; touch /tmp/ctsec/w3/pwn_pkg; #` → `ct install` 打印 `ct build --cflags '-O1 ; touch …; #'`；照做后 sentinel 被创建。

## 根因

`Pkg.h.ct:2923-2929` 只把整串当一个 shell token 引用；`Module.h.ct:4635` 用 `ct_cmd_raw` 原样拼进 `cc` 行。

## 修复建议

按空白切分后逐 token 引用；拒绝 `; | & $ \` > <` 与换行；打印建议命令也走同一引用器。

## 验收判据

恶意 cflags 执行后无 sentinel 且 `-O1` 生效；`--cflags "-DFOO=1 -Iinclude"` 与 `--ldflags "-Llib -lfoo"` 正常；`check-all` 与 `test/pkg/run.sh` 绿。

## 处置

- 已实现（2026-12-01）：`cflags`/`ldflags`（命令行与包元数据）按空白切成 token，逐 token 单引号引用；token 含 `; | & $ \` > < \ " '` 直接拒绝（`ctc: compiler flags contain a shell metacharacter`），不再整串塞进引号。
- 提交 `81c88b5b`；`bash test/pkg/run.sh` 绿（`--cflags '-DMETA=1'` / `--ldflags '-lm'` 折叠打印用例），`bash test/security/run.sh` 10/10 PASS。

## 关联

- 任务卡 F03（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-02（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B1（P0）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `--cflags '-O1 ; touch /tmp/revsign/pwn'` 被拒（`ctc: compiler flags contain a shell metacharacter`），`pwn` 未创建；`bash test/pkg/run.sh` 165/0。

签收条件满足，状态置 `verified`。
