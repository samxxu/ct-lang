# 复核台账（2026-12-20，D-60 配套；同日 USER 终裁简化）

> **机制（USER 终裁）**：复核由 **DEV 派 subagent** 执行（协议模板 [checker-protocol.md](checker-protocol.md)），
> **不设独立 session、不建扫描机制**。Checker 结论即收口闸：绿 → 收口提交；红 → 当场修复重查。
> 风险注记：Checker 与 DEV 同宿主，独立性靠上下文隔离 + 协议模板入仓（DEV 不可自由措辞）缓解；
> 如需强化审计可再启用独立评审 session，届时另行裁定。

## 复核结果记录

| 卡 | Checker 结论 | 收口 commit | 备注 |
| --- | --- | --- | --- |
| [SH-167](../../issues/selfhost/sh167-mct-macro-abi-hash.md) | 通过（A1～A4 逐项满足，`checker-sh167-2`；首轮 `checker-sh167` 因 A1 打回，修复后放行；卡保持 open，状态词归 REV） | 本行所在 `docs(sh167)` 提交 | 复核对象 `75c3c1d23..1d51921eb`（修复 `9efd8d67a`、接线 `1d51921eb`）；新增 `CstdScanNs::shim_keyword_macro` + `lu_register` 真实拒绝 shim 的 C 关键字宏（`#define float double`，原夹具靠反向宏偶然红）；夹具 6/6 并接 `check-ast` gate 8；seed 重签 274797 行 + `check-seed` 两轮逐字节；charstr/libc/dogfood/type-cap/p88/census/g1 全绿；`check-all: OK (18 hard gates green)`；残余：导出符号重定义/`--lib` 验证 TU/`nm` 交叉校验不在验收四条内 |
| [SH-225](../../issues/selfhost/sh225-string-conversion-symmetry.md) | 通过（A1～A6 满足，`checker-sh225-2`；首轮 `checker-sh225` 因 A1/A3/A5 打回，第 2 轮修复后放行；卡保持 open，状态词归 REV） | 本行所在 `docs(sh225)` 提交 | 复核对象 `59b061b77..3d720209c`（红→修复）；A1 按 REV 12-20 P2-1 备选方案把 `CharStr.to_str()` 标为 SH-150 兼容别名（不删 API）；A3 char* 占位改走 `ct_Str_from_char_str`（as_str 映射）；A5 spec 补 SH-150 理由与参数位例外（§4.78）；A2 README `cstr()` 现行说明改 `to_char_str`；seed 重签 274789 行 + check-seed 两轮逐字节；`check-all: OK (18 hard gates green)`；p88 194825→194817；目标夹具/棘轮/g1/g6/g8/docs 全绿 |
| [SH-223-sh165](../../issues/selfhost/sh223-sh165-regression-tests.md) | 通过（验收 1～3 满足，`checker-sh223s165`；卡保持 open，状态词归 REV） | 本行所在 `docs(sh223s165)` 提交 | 复核对象 `bf04f2901`（修复）+`bc51a06e8`（夹具/p88/登记），当前树 `6fd47b183`；compile 字面量 `.printf` 生成 C printf 并运行正确；lang30/33/35/p88 全绿；`check-all: OK (18 hard gates green)`；观察：现象诊断文本已随成员删除过时、lang35 头注释旧、`ct_str_emit` 阈值与 J8 REV 待办 |
| [SH-224](../../issues/selfhost/sh224-template-format-single-alloc.md) | 通过（A1～A4 满足，`checker-sh224`；卡保持 open，状态词归 REV） | 本行所在 `docs(sh224)` 提交 | 复核对象 `45464154c`（红）+`1f9187d98`（实现），当前树 `0bb7e52e4`；format=Str 视图 parts+单次 `ct_str_format`（3/8/32 段实测 malloc=1 realloc=0），字节对拍一致；golden 4/4+33/33；`check-seed` 两轮逐字节；`check-all: OK (18 hard gates green)`（SH-226 三红已消）；夹具 `sh224_format_parts.sh` 未接 check-all（残余事实） |
| [SH-223 features](../../issues/selfhost/sh223-features-fid-join.md) | 通过（D-46 三验收门 (a)(b)(c) 满足，`checker-sh223`；卡保持 open，状态词归 REV） | 本行所在 `docs(sh223)` 提交 | 复核对象 `fcc48c509`（后续 3819e3084/7bd30d2d9/07580a20b）在当前树 `63c1285c2` 复验；57 F-ID=13 inferred+44 manual，coverage.missing=[]，13/13 inferred 与 facts 独立重算相等；F-35=0 系 SH-195 D4 switch 归零（非漏计）；审计夹具 11/0（63c1285c2 重 pin）；libc/charstr/dogfood/g0/g1/g6/g8/docs/oo-gates 绿 |
| [SH-230](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md) | 通过（A1～A3 满足，`checker-sh230`；卡保持 open，状态词归 REV） | 本行所在 `docs(sh230)` 提交 | 复核对象 `a297aab0e` + `d844ae0b0`（红证 `a27d1ca9b`，原 `ef5078849` rebase 后 sha 重写）；五信号 pin 63/32/2,156/0/0；独立门禁 `tools/gates/dogfood_adt_check.py` + `tools/gates/dogfood-adt-baseline.json`（与 SH-194 解耦）；接线 `tools/check.sh adt-signals` / check-all 13i / gate 8 / 13f 接线负例；checker 独立重跑全绿 + 自建临时树五方向负例红；`check-all: OK (18 hard gates green)`；证据 `.temp/sh230/` |
| [SH-228](../../issues/selfhost/sh228-installer-keep-source-tree.md) | 通过（A1～A5 满足，`checker-sh228`） | 本行所在 `fix(sh228)` 提交 | 复核对象 `3cc6fd636`（仅卡面 H-a..H-e 名称与链接订正后 amend，sha 见 git log）；红证 `.temp/sh229/sh228-red3.out`、绿证 `sh228-green2.out`，独立重跑 check-install 37 ok、g0/g1/g6/g7/g8/check-docs 全绿 |
| [SH-229](../../issues/selfhost/sh229-gcc-model-all-intermittent-crash.md) | 通过（首轮红 → 补证后第 2 轮绿：A2～A5 满足，A1 实质满足、措辞待 REV 修订；`checker-sh229-2`） | `d11bec1e2` | A1 以 valgrind 栈替代 ASan（ASan 对 libc 内写已释放 FILE 不可见）；A3 100/100 轮；A4 ubuntu-gcc 连续 3 run 绿（51573861301、51583032581、51593178696）；A5 G2 新常量 `ct_str_live_add`（SH-153）；证据 `.temp/sh229/` |
| [SH-226](../../issues/selfhost/sh226-ct-str-stdout-boundary.md) | 通过（A1/A3 满足、A2 实质满足；`checker-sh226`） | 本行所在 `fix(sh226)` 提交 | §4.82 契约「strict 下无需 include」；`pp_builtin_io` 19→21；复核对象 `fd9a877b1`（夹具 `CT_C_BOUNDARY=strict` 钉死与卡面订正后 amend）；`check-all` 16 硬门禁绿（首跑 gate 8 夹具环境红已修） |
| [SH-216](../../issues/selfhost/sh216-memory-test-matrix-gaps.md) | 通过（七要素矩阵 ≥2 正 / ≥2 负；`checker-sh216`） | `51348c886`（复核对象 `972f642a1`，加本台账行后 amend） | 新增 5 组 `test/errors` 负例（§2 三处整结构拷贝 / §7.1 Str 字段 / §8.1 裸指针赋整数字面量）+ `borrow` 正例索引 62/64；`test/errors/run.sh` 41 active/26 retired OK；仅测试与文档，无源码改动 |
| [SH-227](../../issues/selfhost/sh227-charstr-ratchet.md) | **部分通过**（A1/A4/A5 满足；A2 不满足、A3 待 SH-195；`checker-sh227`；卡保持 open） | `1798c7792` | `charstr-ratchet` 门禁 + wiring 负例 + 文档 A5；基线 139 非白名单单元 / 6862 处（+ 白名单 `CharStr.m.ct` 24 = 140 / 6886）；A2/A3 为迁移终态，由棘轮只降不升追踪 |

| [SH-191](../../issues/selfhost/sh191-stmtmatch-format-truncation-gcc12.md) | 通过（`checker-sh191` 独立复核：当前 HEAD 严格 GCC 12.5.0 0 告警；归因更正为 CI-25 `fe9a38717`；建议 REQ/REV 关闭，卡保持 open，状态词归 REQ/REV；无阻断、无需改码/工具链 pin） | 本行所在 `docs(sh191)` 提交 | 复核对象 HEAD `0d166b5de`；`test/ast/sh191_gcc12_warnings.sh` 实跑 OK + 独立全量严格扫描 0 告警；原始报告基线 `cdaad5296` 的 `lit[64]` 由 CI-25 `fe9a38717` 扩容修复；当前 HEAD 经 SH-195 D3 `41a4f521e` 移除 `snprintf`；残余：夹具未接线/skip 默绿/不查编译错误/glob 非 manifest/无等级 2；check-seed GCC 包装屏蔽相关告警；CI 未 pin 12 |

> 制度前遗留待复核项（原 REV 签收指派，随机制简化并入常规复核流）：
> [SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md)、TEST-34（D-23③）。
