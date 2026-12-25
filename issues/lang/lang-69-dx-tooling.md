# LANG-69 · DX 工具链：LSP/fmt/test/tree-sitter

| 项 | 值 |
| --- | --- |
| 模块 | tooling / DX |
| 严重度 | P2（采用率） |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 触发 | deferred（[D-089](../../docs/decisions/D-089.md) 触发条件 + 最小起步；**`ct fmt` MVP 定形已提前**：[D-34](../../docs/planning/task-dispatch-2026-12-13.md)/[D-35](../../docs/planning/task-dispatch-2026-12-13.md) 2026-12-17 USER 方案 A + 冲突修正——本窗内完成 MVP 定形（不含锁形）；首次全量锁形重锚 **03-06 迁移批收口**（源码线独占）；06-01～06-19 M3 后最终复核锁形） |
| 窗口 | **tools 线 01-22～01-28**（D-24 2026-12-16 USER 批准 + D-34 扩容：SH-177/194/208 提前后腾空的窗；tools 线不占 selfhost 单写者；窗内仅 fmt MVP 定形，锁形另锚 03-06） |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

`editors/` 只有 README/LICENSE；无内置：

- LSP；
- `ct fmt`；
- `ct test`；
- `ct doc`；
- Tree-sitter grammar。

## 目标

- 最小 LSP：诊断、跳转、补全；
- `ct fmt`：稳定格式化；
- `ct test`：测试发现/运行；
- Tree-sitter/编辑器语法；
- 复用 `--diagnostics=json`/`--emit-model`。

## 验收

- VS Code/Neovim 至少一个客户端可用；
- 格式化幂等；
- 测试运行器零依赖；
- 不改变编译器语义；
- **终版 formatter 以 Ct 实现**（2026-12-25 D-76，USER 确认；**D-77 提前**）：复用 selfhost
  编译器自己的 lexer/parser（单一语法事实源，parser 改动 formatter 自动跟上，
  永不漂移），交付形态 = `ct fmt` 子命令；**实施窗提前至 02-04～02-08**（D-77，USER 批
  "可以尽快提前吧"——锁形后第一窗，先于 LANG-74 迁移，使 966 块迁移重命名后直接
  `ct fmt` 自归一化）；03-19～03-30 终锁窗复核其对 methods/unsafe 新语法面的覆盖；
  Python 版 `ct_fmt.py` 在 Ct 版可用后降级为门禁 `--check` 薄封装或退役（裁判层薄封装
  可保留 Python——自举顺序约束，裁判不得依赖选手；语法感知本体必须是 Ct）。

## 优先级

先 LSP + fmt，再 test/tree-sitter。

## fmt MVP 定形记录（2026-12-20）

- 交付 tools-only `tools/ct_fmt.py`；只做行尾/EOF 的保守规范化：CRLF/CR→LF、去每行尾随空格/制表符、去尾部空行并保留一个结尾 LF；不改缩进、注释、字面量和 token 文本。
- 命令形态：`python3 tools/ct_fmt.py FILE...` 输出到 stdout；`--write` 原地写；`--check` 有需要格式化时退出 1。
- **可用性时间表（2026-12-25 D-76，USER 问"什么时候可以使用 ct fmt"；D-77 加速）**：
  ①**现在即可用**——MVP 层（行尾/EOF 规范化）`python3 tools/ct_fmt.py --write/--check`，
  selfhost 131 文件已全量通过 check；②**01-22～01-28** MVP 规则定形（缩进/断行/括号
  口径冻结成文）；③**01-28～02-03** 首次全量锁形（MVP 层全量固化 + 棘轮挂上）；
  ④**02-04～02-08** **`ct fmt` 子命令（Ct 语法感知版）交付**（D-77 提前，原 03-16～27）——
  "作为编译器原生子命令"的可用时点，先于 LANG-74 迁移；⑤03-19～03-30 终锁窗复核
  新语法面覆盖 + 最终锁形。
- `test/ast/lang69_fmt.sh`：红证（tool 缺失）→ 转绿 5/5；幂等、--check 拒绝/接受。
- 明确限制：本 MVP 不重排/重缩进源布局；首次全量锁形及后续 `ct fmt` CLI 集成仍需单独窗口/任务，不在本次工具产品范围内。

### 首次全量锁形（2026-12-20）

- 使用 `tools/ct_fmt.py` 对 `selfhost` 全部 `.ct` 源做第一次锁形：64 个文件、仅行尾/EOF 规范化（无缩进/注释/token 改动）。
- 重生成 seed，`check-seed` 两轮逐字节；刷新 `lang73-census.tsv` 行数；将 p88 历史指标中的当前 `Emitter.h.ct` 行数 re-pin 为 1846。
- `selfhost/check-all.sh` 16 硬门禁全绿（日志 `.temp/m2/check-all-fmtlockb.log`）。
