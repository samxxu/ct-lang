# 全项目评审评估结论（FR-01…FR-25）

| 项 | 值 |
| --- | --- |
| 基线 | `a00c8037`（v1.2.0；2026-12-01） |
| 日期 | 2026-12-02 |
| 席位 | 主张方（评估；不改评审报告） |
| 对象 | [2026-12-01-full-project-review.md](2026-12-01-full-project-review.md) |
| 结论 | **3 项 P1 全部认可**；P2 7 项认可、3 项部分认可；P3 10 项认可、1 项证据不足、1 项不认可为可执行缺陷（FR-17/18 经用户拍板改判为认可） |

> 本文件只记录评估与处置，不改评审报告、不改 SEC 卡、不重复已 `verified` 的卡。
> 认可项分三类落库：直接改文档、立案（见 §3）、补排期（见 §4）。

## 1. 逐条裁定

| ID | 级别 | 裁定 | 理由摘要 | 处置 |
| --- | --- | --- | --- | --- |
| FR-01 | P1 | **认可** | `parse_postfix` 约 1658 行、`parse_primary` 1509、`build_main` 1299；24/72 文件 >1000 行，回归面确实过大 | [SH-127](../../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md)，v1.3 前，`parse_postfix` 先拆 |
| FR-02 | P1 | **认可** | LIR 6 处“必须与 emitter 的 `sb_*` 一致”的镜像谓词；无对拍时会语义漂移 | 并入 [SH-127](../../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md)：抽共享谓词或加 AST/LIR 对拍 |
| FR-03 | P1 | **认可（分项）** | 安全套件 10 PASS 仍 `|| true`；`perf-sec08` 无调用点；`test/errors` 61 组无驱动 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)；安全硬门禁 v1.2.x；`test/errors` 恢复/删除需拍板 |
| FR-04 | P2 | **部分认可** | 默认 `ref=v1.1.0` 确实陈旧；但 `v1.2.0` tag 尚未创建，直接改默认会让安装器下载不存在的 tag | [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md)；先拍板 tag，再加版本一致性门禁 |
| FR-05 | P2 | **部分认可** | `timeout-minutes` 缺失成立；两个 `if: false` 的注释写明“等包重新打 tag”，是有意暂停，不是单纯空转 | [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md)；超时直接修，恢复/删除空转 job 需拍板 |
| FR-06 | P2 | **认可** | 正文 57/48 与实测 60 行不符；`E-PARSE-020` 一码两义；`E-LOWER-002` 标 retired 仍被引用 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；计数与 `999` 措辞已改，拆码/删 retired 另做 |
| FR-07 | P2 | **认可** | `lang-21/24/37` 正文旧 `open/reopened` 与表格 `verified` 冲突 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；以表格为唯一状态源，清理正文旧表述 |
| FR-08 | P2 | **部分认可** | `test/conformance/` 40 个文件全是包格式，没有语言条款；但“更名”与“新增长期语言 conformance 子层”是范围决策 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)；二选一需拍板 |
| FR-09 | P2 | **认可** | 静态 golden 25 个、365 个裸负例只断言非 0 + 定位；负向断言确实偏弱 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) |
| FR-10 | P2 | **认可** | `patterns.en.md` 缺“接口值是借用视图”警告，且中文有英文无；README 导航/计数也有漂移 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；英文警告已补，其余计数入卡 |
| FR-11 | P2 | **认可** | 8 项残余均在 SEC 卡内有记录，且集中在安装器 TOCTOU、`$top` 链接、跨进程同名等 | [SEC-27](../../issues/security/sec27-security-residuals.md)；**安装器 TOCTOU/`$top` 按用户拍板作为 bug 修复进 v1.2.1**；其余残余 v1.3 |
| FR-12 | P2 | **认可** | frontend→backend 40 处（32 个 parse 单元依赖 `Memory`）、backend→frontend 178 处、70 个文件级 static 单例 | [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md)；v1.3 |
| FR-13 | P2 | **认可** | `g_cycle_adj[256][64]` 超限静默截断会漏检循环依赖；`own_*[4096]` 超限直接 fail | [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md)；至少超限告警，动态化 v1.3 |
| FR-14 | P3 | **认可** | 文档称各域 `999` 兜底，实际只有 `E-PARSE-999` | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；措辞已改为“仅 PARSE 实装” |
| FR-15 | P3 | **不认可（证据不足）** | 报告称 `bool` 原样发射依赖 `<stdbool.h>`；当前生成的 C 是否真的输出 `bool` 未复现，存在 `_Bool` 归一化可能 | 暂不立案；请评审方给出生成 C 片段或 PoC；若成立再并入 [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) P3 |
| FR-16 | P3 | **认可** | 多处注释仍写 `MAX_FUNCS` 512，实际已动态增长到 `CAP_LIMIT=65536` | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-17 | P3 | **认可（用户改判）** | 首次 arena 固定约 37 MiB 确实让小输入也占满；用户决定先接受现状，再于 v1.2.2 按小输入基线优化 | [SH-129](../../issues/selfhost/sh129-arena-initial-capacity.md)；v1.2.2，前置评审方基线 |
| FR-18 | P3 | **认可（用户改判）** | 用户决定把 `perf-sec08` 阈值收紧到 10%；当前 1.72–1.97× 在收紧后的 2.2× 容差内 | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md)；v1.2.3 |
| FR-19 | P3 | **认可** | TSan 仅 2 个夹具；`test/gates` 5 个负例仅 1 个进 CI | [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) |
| FR-20 | P3 | **认可** | `check-all.sh` 注释称 “thirteen gates”，实际 8 道；`test/README.md` 数字过期 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-21 | P3 | **认可** | `bash test/docs/check-docs.py` 会 rc=2，入口文档未说明 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md)；`docs/README` 中英已补 `python3` 说明 |
| FR-22 | P3 | **认可** | `dist` 产物不含 `LICENSE`；`docs/dist.md` 称 11 项、测试称 13 项 | [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md) |
| FR-23 | P3 | **认可** | `docs/README.md` 评审索引只注 “v0.77 历史”，118 份评审缺入口 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-24 | P3 | **认可** | tutorial/spec/guide 有 5 个代码块逐字重复，规范值双维护 | [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) |
| FR-25 | P3 | **不认可为可执行债务** | `bootstrap/` 生成 C 与 `selfhost` 重复是 frozen seed 的固有成本，不是新增缺陷；压缩需改自举链 | 不立案；接受现状或单独立项“压缩 bootstrap”再拍板 |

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
| [SH-127](../../issues/selfhost/sh127-full-review-giant-functions-lir-mirror.md) | FR-01、FR-02 | P1 | v1.3 前 |
| [TEST-28](../../issues/testing/test28-full-review-gates-conformance-goldens.md) | FR-03、FR-08、FR-09、FR-18、FR-19 | P1/P2 | v1.2.x（FR-18 固定 v1.2.3）+ v1.3 |
| [PKG-17](../../issues/packages/pkg17-full-review-release-chain.md) | FR-04、FR-05、FR-22 | P2 | v1.2.x / v1.3 |
| [DOC-117](../../issues/docs/doc117-full-review-doc-ledger-drift.md) | FR-06、FR-07、FR-10、FR-14、FR-16、FR-20、FR-21、FR-23、FR-24 | P2/P3 | v1.2.x |
| [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) | FR-12、FR-13；FR-15 待证 | P2 | v1.3 |
| [SH-129](../../issues/selfhost/sh129-arena-initial-capacity.md) | FR-17 | P3 | **v1.2.2** |
| [SEC-27](../../issues/security/sec27-security-residuals.md) | FR-11 | P2 | **v1.2.1**（安装器）/ v1.3（其余） |

FR-15、FR-25 不立案，理由见 §1。

## 4. 排期

| 批次 | 内容 | 依赖/出口 |
| --- | --- | --- |
| **v1.2.1** | 安装器 TOCTOU / `$top` 链接判定（SEC-27，FR-11） | 作为 fix 提交，不依赖 tag |
| **v1.2.2** | arena 首次容量按小输入基线扩张（SH-129，FR-17） | 前置：评审方小输入基线 |
| **v1.2.3** | `perf-sec08` 阈值收紧到 10%（TEST-28，FR-18） | 收紧后当前 1.72–1.97× 仍应绿 |
| v1.2.x 热修 | FR-03 安全硬门禁；FR-06/07/10/14/16/20/21/23/24 文档收口；FR-04 版本一致性门禁 | 不依赖 tag；门禁全绿即合 |
| 拍板后 | FR-04 默认 `ref` 改 `v1.2.0`；FR-05 空转 job 恢复/删除；FR-08 conformance 更名/新建；FR-25 是否接受 | 需用户/所有者拍板，见 §5 |
| v1.3 前 | FR-01/02（SH-127）；FR-05 超时与 FR-22 dist LICENSE（PKG-17）；FR-11 其余残余（SEC-27） | SH-127 先 `parse_postfix` |
| v1.3 | FR-12/13（SH-128）；FR-08/09/19（TEST-28） | 与 v1-PH-3、SH-126 合并列车协调 |

## 5. 不认可 / 需要拍板的点

### 5.1 本轮已拍板

1. **FR-11 安装器 TOCTOU / `$top`**：作为 bug 修复进 **v1.2.1**（SEC-27），不推 v1.3。
2. **FR-17 arena 首次容量**：先接受现状，在 **v1.2.2** 按小输入基线优化（SH-129）。
3. **FR-18 性能阈值**：**v1.2.3** 把 `perf-sec08` 阈值收紧到 10%（倍率容差 2.2×）。

### 5.2 仍需拍板

1. **FR-04 默认 ref**：认可“陈旧”，不认可“现在就改 1.2.0”。当前 `git tag` 无 `v1.2.0`，改了会 404。拍板：先打并推送 `v1.2.0` tag，还是保留 `v1.1.0` 只加版本门禁。
2. **FR-05 `if: false`**：认可“无总超时”；不认可把两个 job 当作纯空转删除。注释写明等包重新打 tag。拍板：恢复（先打 tag）还是删除（承认不再发布）。
3. **FR-08 conformance**：认可“名不副实”；不认可直接改名为唯一解。拍板：更名 `test/package-conformance`，还是新增语言 conformance 子层。
4. **FR-11 其余残余**：安装器两项已定 v1.2.1；跨进程同名、`PATH` 继承等仍需拍板：v1.3 是否给预算，或书面接受风险。
5. **FR-15 `bool`**：证据不足。拍板：请评审方补生成 C/PoC；成立则按 P3 修，不成立则关闭。
6. **FR-25 bootstrap 重复**：不认可为可执行债务。拍板：接受 frozen seed 成本，还是单独立项压缩。

## 6. 边界

- 未运行 `check-all.sh` 全量、`check-ast.sh` 全量、TSan、Renode/QEMU；本轮只做文档与台账。
- 未改 `install.sh`、workflow、代码、测试；FR-03 的硬门禁留给 TEST-28 实施，避免在评估批次里引入门禁行为变化。
- 评审报告未修改；所有“认可”以本评估和新建卡为准。
- v1.2.1 / v1.2.2 / v1.2.3 已写入 [roadmap](../roadmap.md) 的补丁版本序列；本轮不移动版本号，实际 bump 由对应修复提交完成。
