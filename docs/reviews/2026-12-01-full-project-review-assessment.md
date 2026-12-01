# 全项目评审评估结论（FR-01…FR-25）

| 项 | 值 |
| --- | --- |
| 基线 | `a00c8037`（v1.2.0；2026-12-01） |
| 日期 | 2026-12-02 |
| 席位 | 主张方（评估；不改评审报告） |
| 对象 | [2026-12-01-full-project-review.md](2026-12-01-full-project-review.md) |
| 结论 | **3 项 P1 全部认可**；P2 7 项认可、3 项部分认可（均已完成）；P3 12 项全部裁定（FR-15 为文档项，FR-17/18 改判认可，FR-25 接受现状） |

> 本文件只记录评估与处置，不改评审报告、不改 SEC 卡、不重复已 `verified` 的卡。
> 认可项分三类落库：直接改文档、立案（见 §3）、补排期（见 §4）。

## 1. 逐条裁定

| ID | 级别 | 裁定 | 理由摘要 | 处置 |
| --- | --- | --- | --- | --- |
| FR-01 | P1 | **认可** | `parse_postfix` 约 1658 行、`parse_primary` 1509、`build_main` 1299；24/72 文件 >1000 行，回归面确实过大 | [SH-127](../../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md)，**v1.2.8**，`parse_postfix` 先拆 |
| FR-02 | P1 | **认可** | LIR 6 处“必须与 emitter 的 `sb_*` 一致”的镜像谓词；无对拍时会语义漂移 | 并入 [SH-127](../../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md)：抽共享谓词或加 AST/LIR 对拍 |
| FR-03 | P1 | **认可（分项）** | 安全套件 10 PASS 仍 `|| true`；`perf-sec08` 无调用点；`test/errors` 61 组无驱动 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)；安全硬门禁 **v1.2.4**；`test/errors` 驱动或删除 |
| FR-04 | P2 | **部分认可（已完成）** | 默认 `ref=v1.1.0` 确实陈旧；`v1.2.0` tag 已打并推送，默认值可安全升级 | [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md)；tag、默认 ref 与版本一致性门禁已完成（PKG-17 §5） |
| FR-05 | P2 | **部分认可（已完成）** | `timeout-minutes` 缺失成立；两个 `if: false` 的注释写明“等包重新打 tag”，是有意暂停，不是单纯空转 | [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md)；超时与两个 job 恢复已完成（PKG-17 §5） |
| FR-06 | P2 | **认可** | 正文 57/48 与实测 60 行不符；`E-PARSE-020` 一码两义；`E-LOWER-002` 标 retired 仍被引用 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；计数与 `999` 措辞已改，拆码/删 retired 另做 |
| FR-07 | P2 | **认可** | `lang-21/24/37` 正文旧 `open/reopened` 与表格 `verified` 冲突 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；以表格为唯一状态源，清理正文旧表述 |
| FR-08 | P2 | **部分认可（已落地更名）** | `test/conformance/` 40 个文件全是包格式，没有语言条款；更名与新建语言子层是范围决策 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)；已更名 `test/package-conformance`（`380fe9ea`），语言子层未建 |
| FR-09 | P2 | **认可** | 静态 golden 25 个、365 个裸负例只断言非 0 + 定位；负向断言确实偏弱 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) |
| FR-10 | P2 | **认可** | `patterns.en.md` 缺“接口值是借用视图”警告，且中文有英文无；README 导航/计数也有漂移 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；英文警告已补，其余计数入卡 |
| FR-11 | P2 | **认可（按 A 拍板）** | 8 项残余均在 SEC 卡内有记录，且集中在安装器 TOCTOU、`$top` 链接、跨进程同名等 | [SEC-27](../../issues/security/sec27-security-residuals.md)；SEC-27 整体落 **v1.2.1** 热修窗口；其余残余在同卡记录接受/关闭结论 |
| FR-12 | P2 | **认可** | frontend→backend 40 处（32 个 parse 单元依赖 `Memory`）、backend→frontend 178 处、70 个文件级 static 单例 | [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md)；**v1.2.9** |
| FR-13 | P2 | **认可** | `g_cycle_adj[256][64]` 超限静默截断会漏检循环依赖；`own_*[4096]` 超限直接 fail | [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md)；至少超限告警，动态化后续 hotfix |
| FR-14 | P3 | **认可** | 文档称各域 `999` 兜底，实际只有 `E-PARSE-999` | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；措辞已改为“仅 PARSE 实装” |
| FR-15 | P3 | **认可（改判：文档项）** | 评审方已补生成 C 证据：`bool` 透传是规范 §4.23 的既定设计，不是实现缺陷；真正问题是示例缺 `--c-boundary=allow` 说明 | 不立案；已在 `language-spec` §4.23 注明（`531428e3` / `db7190a0`） |
| FR-16 | P3 | **认可** | 多处注释仍写 `MAX_FUNCS` 512，实际已动态增长到 `CAP_LIMIT=65536` | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-17 | P3 | **认可（用户改判）** | 首次 arena 固定约 37 MiB 确实让小输入也占满；用户决定先接受现状，再按小输入基线优化 | [SH-129](../../issues/selfhost/sh129-arena-initial-capacity.md)；窗口让位给 LANG-48，登记 **v1.2.17**，前置评审方基线 |
| FR-18 | P3 | **认可（用户改判）** | 用户决定把 `perf-sec08` 阈值收紧到 10%；当前 1.72–1.97× 在收紧后的 2.2× 容差内 | [TEST-29](../../issues/testing/test29-perf-sec08-threshold.md)；v1.2.18（原 v1.2.3 让位给 LANG-49），先评估随机红风险与基线 |
| FR-19 | P3 | **认可** | TSan 仅 2 个夹具；`test/gates` 5 个负例仅 1 个进 CI | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) |
| FR-20 | P3 | **认可** | `check-all.sh` 注释称 “thirteen gates”，实际 8 道；`test/README.md` 数字过期 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-21 | P3 | **认可** | `bash test/docs/check-docs.py` 会 rc=2，入口文档未说明 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；`docs/README` 中英已补 `python3` 说明 |
| FR-22 | P3 | **认可** | `dist` 产物不含 `LICENSE`；`docs/dist.md` 称 11 项、测试称 13 项 | [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md) |
| FR-23 | P3 | **认可** | `docs/README.md` 评审索引只注 “v0.77 历史”，118 份评审缺入口 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-24 | P3 | **认可** | tutorial/spec/guide 有 5 个代码块逐字重复，规范值双维护 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-25 | P3 | **接受现状（用户拍板 A）** | `bootstrap/` 生成 C 与 `selfhost` 的重复是 frozen seed 的固有成本，不是新增缺陷；压缩需改自举链 | 不立项压缩；已写入 [architecture](../architecture.md) §1（D-022 自举链成本） |

## 2. 本批直接改文档

| 项 | 改动 |
| --- | --- |
| FR-06 / FR-14 | `docs/diagnostics/codes.md` / `codes.en.md`：计数改为 60（E 45 + W 15），分域计数按实测更新；`999` 改为“当前仅 PARSE 实装” |
| FR-10 | `docs/patterns.en.md`：补“接口值是借用视图 / 无编译期诊断、无运行期检查”警告 |
| FR-21 | `docs/README.md` / `README.en.md`：注明必须用 `python3 test/docs/check-docs.py`，`bash` 会 rc=2 |

以下不改：评审报告本身、已 `verified` 的 SEC 卡、`v1.2.0` tag、CI job 开关。

## 3. 立案

| 卡 | 覆盖 | 优先级 | 窗口 |
| --- | --- | --- | --- |
| [SH-127](../../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md) | FR-01、FR-02 | P1 | **v1.2.8** |
| [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) | FR-03、FR-08、FR-09、FR-19 | P1/P2 | **v1.2.4**（FR-03）/ **v1.2.11**（FR-08/09/19） |
| [TEST-29](../../issues/testing/test29-perf-sec08-threshold.md) | FR-18 | P3 | **v1.2.18**（原 v1.2.3 让位给 LANG-49） |
| [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md) | FR-04、FR-05、FR-22 | P2 | **v1.2.6**（FR-22；其余已完成） |
| [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) | FR-06、FR-07、FR-10、FR-14、FR-16、FR-20、FR-21、FR-23、FR-24 | P2/P3 | **v1.2.5** |
| [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) | FR-12、FR-13；FR-15 待证 | P2 | **v1.2.9** |
| [SH-129](../../issues/selfhost/sh129-arena-initial-capacity.md) | FR-17 | P3 | **v1.2.17**（原 v1.2.2 让位给 LANG-48） |
| [SEC-27](../../issues/security/sec27-security-residuals.md) | FR-11 | P2 | **v1.2.1** |

> 不在 FR 编号内的 hotfix：Q-7 / [v1-PH-3](../phases/v1-PH-3/card.md)（**v1.2.7**）、
> [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) + REQ-DOGFOOD-1（**v1.2.10**）。
> FR-15 为文档项、FR-25 为接受现状，均不立案，理由见 §1。

## 4. 排期

| 批次 | 内容 | 依赖/出口 |
| --- | --- | --- |
| **v1.2.1** | SEC-27 安全残余收口（FR-11） | 无；fix 提交 |
| **v1.2.2** | ADT 构造实参字面量 bug（LANG-48） | 无；最靠前可用补丁 |
| **v1.2.17** | arena 首次容量（SH-129，FR-17；原 v1.2.2 让位） | 评审方小输入基线 |
| **v1.2.3** | `U16String.from_utf8("abc")` 字面量直传（LANG-49） | 无；紧接 LANG-48 |
| **v1.2.18** | `perf-sec08` 阈值 2.5×→2.2×（TEST-29，FR-18；原 v1.2.3 让位） | 本地 ≥10 轮 + CI 基线分布 |
| **v1.2.4** | FR-03 安全硬门禁（TEST-28） | 无；建议在 v1.2.3 后 |
| **v1.2.5** | 文档/台账/码表漂移（DOC-117） | 无 |
| **v1.2.6** | dist 许可与清单（PKG-17，FR-22） | `v1.2.0` tag、dist 构建 |
| **v1.2.7** | Q-7 拼写表迁入 `LModulePlan`（v1-PH-3） | D-033 accepted |
| **v1.2.8** | 巨函数 + LIR 镜像谓词（SH-127，FR-01/02） | v1.2.7；SH-126 D0–B2 预备 |
| **v1.2.9** | 分层 + 容量硬边界（SH-128，FR-12/13） | v1.2.8 |
| **v1.2.10** | SH-126 大单元拆分 + REQ-DOGFOOD-1 | SH-126 D0–B2、v1.2.8、v1.2.9 |
| **v1.2.11** | conformance/golden/TSan（TEST-28，FR-08/09/19） | v1.2.4 |

## 5. 不认可 / 需要拍板的点

### 5.1 本轮已拍板

1. **FR-11 安全残余（按 A）**：SEC-27 整体落 **v1.2.1** 热修窗口；安装器 TOCTOU / `$top` 修复，其余残余在同卡逐项给出接受/关闭结论。
2. **FR-17 arena 首次容量**：先接受现状，按小输入基线优化（SH-129）；窗口从 v1.2.2 让位给 LANG-48，登记 **v1.2.17**。
3. **FR-18 性能阈值**：**v1.2.18** 把 `perf-sec08` 阈值收紧到 10%（倍率容差 2.2×）；原 v1.2.3 让位给 LANG-49。
4. **FR-25 bootstrap 重复**：按 A 接受 frozen seed 的固有成本，不立项压缩；已写入 [architecture](../architecture.md) §1。

### 5.2 仍需拍板

暂无。FR-11 已按 A 并入 §5.1，其余项见 5.1 与后续执行卡。

> FR-04 / FR-05 / FR-08 / FR-15 已由后续提交关闭：`v1.2.0` tag 与默认 ref 门禁、workflow 超时与 job 恢复、`test/package-conformance` 更名、§4.23 文档注记；逐项见 PKG-17 §5 与 `531428e3` / `db7190a0` / `380fe9ea`。

## 6. 边界

- 未运行 `check-all.sh` 全量、`check-ast.sh` 全量、TSan、Renode/QEMU；本轮只做文档与台账。
- 未改 `install.sh`、workflow、代码、测试；FR-03 的硬门禁留给 TEST-28 实施，避免在评估批次里引入门禁行为变化。
- 评审报告未修改；所有“认可”以本评估和新建卡为准。
- v1.2.1 保持不变；v1.2.2 让给 ADT 构造字面量 bug（LANG-48），v1.2.3 让给 U16 字面量 bug（LANG-49）；SH-129 移到 v1.2.17，TEST-29 移到 v1.2.18。补丁序列见 [roadmap](../roadmap.md)；实际 bump 由对应修复提交完成。
