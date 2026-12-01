# TEST-28 · 全项目评审：门禁硬阻断、conformance、golden、性能阈值与 TSan

| 项 | 值 |
| --- | --- |
| 模块 | testing（门禁/夹具；不改产品行为） |
| 定性 | 测试与门禁缺口 |
| 严重度 | **High（P1，FR-03）**；FR-08/09/18/19 为 P2/P3 |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-03/08/09/18/19；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.x**（FR-03 安全硬门禁；FR-18 固定为 **v1.2.3**）/ **v1.3**（conformance、golden、TSan） |
| 负责人 | DEV（门禁/夹具）；REV（阈值与覆盖复核） |
| 依据 | 安全套件 10 PASS 仍 `|| true`；`perf-sec08` 无调用点、50k 中位 0.181→0.211s；`test/errors` 61 组无驱动；静态 golden 25 个；TSan 仅 2 夹具 |
| 关联 | [F00 探针](../security/sec-01-scope-table-oob.md)、`selfhost/check-all.sh`、`test/security/perf-sec08.sh`、`.github/workflows/nightly.yml` |

## 1 范围

1. **FR-03 硬阻断**：
   - `test/security/run.sh` 从 `|| true` 转为硬门禁；失败必须让 `check-all.sh` 非 0。
   - `test/security/perf-sec08.sh` 接入 nightly（或独立定时 job），失败可告警/阻断按阈值定。
   - `test/errors/` 61 组恢复驱动，或删除并订正 README；不得继续“有夹具无驱动”。
2. **FR-08 conformance**：`test/conformance/` 当前 40 个文件全是包格式；二选一：更名 `test/package-conformance`，或新增语言条款 conformance 子层。
3. **FR-09 golden/负例**：扩大 `test/goldens/ast` 静态 golden；365 个裸负例至少加诊断码断言（关键文案继续 `grep -Fq`）。
4. **FR-18 性能阈值（v1.2.3）**：`test/security/perf-sec08.sh` 判定阈值收紧到 10%——现行 `2.5×` 倍率容差收紧为 `2.2×`（相对线性 `2×` 只允许 +10%），`5s` 绝对预算不变；收紧后当前 `1.72–1.97×` 仍应通过。
5. **FR-19 TSan/gates**：补充 TSan 夹具；`test/gates` 5 个负例至少全部进 CI，不只 1 个。

## 2 处置

- FR-03 先做：安全套件已 10 PASS，转硬门禁成本最低；`|| true` 删除后跑一次 `check-all.sh` 确认退出码。
- `test/errors` 与 FR-08 的“恢复/删除/更名/新增”需要用户拍板，见评估 §5；拍板前不删夹具、不改 CI 触发。
- golden/负例按模块分批补，每批只加断言不加新特性。

## 3 验收

- `check-all.sh` 在安全探针失败时返回非 0；成功时仍全绿。
- nightly 有 `perf-sec08` 的实际调用点；日志可见 50k 中位与倍率。
- `test/errors` 要么有驱动且全绿，要么不存在且 README 不再引用。
- 语言 conformance 与包 conformance 的目录名/README 不再误导。
- 新增 golden/负例断言在 `check-ast.sh` 中可复跑。
- `perf-sec08` 在 `2.2×` 阈值下仍绿；把倍率人为推到 `2.3×` 时探针非 0。

## 4 依赖与风险

- FR-03 会改变合并门禁行为，必须先确认 CI 环境能跑安全套件（59.7s，含 ASAN/工具链 skip 逻辑）。
- FR-08 的“新增语言 conformance”是长期工程，不能与 `test/errors` 清理混成一批。
- FR-18 的 `2.2×` 阈值会放大机器噪声；若参考机波动导致假红，先固定参考机/中位口径，不得放宽阈值凑绿。

## 5 执行记录

- **FR-08（完成）**：按所有者裁定采用更名方案，`test/conformance/` → `test/package-conformance/`。同步更新了门禁脚本 `test/ast/p83_conformance.sh`、数据目录内 `pkg/run.sh`、`pkg/reference.sh`、`pkg/v1/README.md` 的自引用，以及现行契约 `docs/planning/ct-pkg-get-contract.md`。历史记录（`docs/phases/v0-PH-83`、`docs/phases/v1-PH-2`、`docs/reviews/2026-11-21-phase83-rev-verdict.md`、`issues/packages/pkg-*`、`docs/planning/j6-evidence/p1_2.csv`）保持原样，它们是各自日期的快照，不改写。语言 conformance 子层仍归 v1.3（FR-09/19）。
