# OO 化重构排期（2026-12-11）

> 状态：D-087 已签收（2026-12-11，EDITOR 代签；USER 授权）。**S0 冻结已通过**（REV rev3 + EDITOR 复签，2026-12-12）；**S0.5 已收口**（2026-12-12，517/517 DDR，REV PASS，[closeout](../reviews/2026-12-12-oo-s0.5-closeout.md)）；S1 进行中（S1-01～04 done，S1-05/06 open，见[任务板](oo-task-board.md) §4/§7）。
> 单位：开发日（DEV-day）；日历按 Asia/Saigon。
> 可派工任务板：[oo-task-board.md](oo-task-board.md)。  
> 不进 phase、不 bump；这是维护性重构程序。

## 1 前提

启动条件：

1. D-087 已由 EDITOR 代签（2026-12-11；USER 授权）；
2. `type-spec.tsv` 作为唯一派工入口；
3. 每批先写 DDR，再改代码；
4. 每批必须独立编译 green。

D-087 已签收。S0 done、S0.5 done（2026-12-12）；S1 进行中：S1-01～04 done，S1-05/S1-06 open，**S1 收口（[s1-closeout.md](s1-closeout.md) §4 四项完成）后 S2 才能开始**；S5.5 完成前，S6 不改名。

**最终 publish 门**（程序收口后发版前逐项勾，清单见 [release-closeout-plan.md](release-closeout-plan.md) §4）：CI-22/23 closed + release environment/signing 实测 + `make-dist`/`check-dist-install`/`check-seed` 全绿 + 产物 manifest 与 tag 一致；publish 决定归 USER。

## 2 总排期（REV 修订 2026-12-12）

| 阶段 | 日期 | 交付 | DEV-day |
| --- | --- | --- | ---: |
| S0 冻结 | 12-14～12-18 | ✅ **done**（2026-12-12，REV rev3 + EDITOR 复签）：签收、baseline、审计附录、7 张批次卡 | 3–4 |
| S0.5 逐类型 DDR | 12-21～02-05 | ✅ **done**（2026-12-12，提前）：517 个真实类型 DDR（38 行显式排除），REV PASS | 25–35 |
| S1 TModule | 02-08～03-05 | ✅ **done**（2026-12-12 收口）：S1-01～06 全 done；S1-05 的 6 红为仓内 `TMPDIR` 假红（护栏 `a018502c4`），默认 strict `1895/0/6`；S1-06 REV `review-p42` PASS + EDITOR `judge-p39-2` 复签 | 15–20 |
| S2 CallTemps | ✅ **done**（旧排 03-08～03-19，实际 2026-12-13 完成并 REV PASS） | parser-owned、109 调用点 | 7–10 |
| S3 facade 批 1 | ✅ **done**（S3-01～04 全 done，REV PASS 2026-12-13） | 10 个宿主 facade | 10–14 |
| S4 facade 批 2 | ✅ **done**（S4-01～04 全 done） | 其余 10 个宿主 facade | 10–14 |
| S5 accessor/global | ✅ **done**（S5-01～04 全 done） | 98 accessor、140 `g_*` owner | 8–12 |
| S5.5 c_name 机制 | ✅ **done**（S5.5 各子项全 done） | `#c-name` 行指令、parser/emitter、`#ct-raw` 映射、ABI 对照 | 10–15 |
| S6 命名 | ✅ **done**（S6-01～04 全 done，`ct_[a-z]`/`ct_[A-Z]` 归零） | 357 → Pascal；B6a | 12–18 |
| S7 门禁/收口 | ✅ **done**：S7-01/03 done；S7-02 Parser 38→17、LowerSession 160→86（四批全 done）；**S7-04 12-16 追加项复判 PASS**（REV `s704-recheck`） | `naming_check`/`oo_check`；B6b 决定 | 6–9 |
| 缓冲 | 07-13～07-17 | 失败重跑、回滚演练 | 3–5 |
| **合计** | **12-14～07-17** | | **110–160** |

S0.5 与 S1 不并行；S5.5 未完成，S6 不改名。
## 3 批次与类型

### S0 冻结

- 确认 D-087 已签收（2026-12-11，EDITOR 代签）；
- 冻结 `type-spec.tsv`；
- 建 6 个批次卡；
- 记录 baseline：
  ```sh
  git rev-parse HEAD
  bash selfhost/check-ast.sh
  python3 test/docs/check-docs.py
  ```
- 不写业务代码。

### S1 TModule（第一优先）

范围：

- `TModule` host；
- `ct_TmodTypes/Links/Store/Body/Insts/Adt` 6 facade；
- 43 实例方法（含 6 个 `const *_view`、`graph_has_cycle`）、4 static pure、`get` = 48；
- 724 个 `.ct` 引用（含清单 731）；
- 141 处写穿 view 必须归零。

步骤：

1. DDR：`TModule` 责任/不变量/生命周期/依赖/模式；
2. 删 facade、合并方法；
3. 调用点 `host->method`；
4. accessor 改 `const *_view`，写者收回 `TModule`；
5. `module.toml` 删 6 类型；
6. 141 处写穿归零、`graph_has_cycle` 收回；
7. 编译到 green；
8. `type-cap` 的 `TModule` 行由本条决定单独更新，不改其他行。

验收：

```sh
bash selfhost/check-ast.sh     # 1887+ passed, 0 failed
python3 test/docs/check-docs.py
```

失败即停，不进入 S2。

### S2 CallTemps

- 先定 parser/session owner；
- 禁止用 `CallTemps::get()` 规避所有权；
- 109 调用点；
- 完整编译。

### S3/S4 其余 facade

按 subsystem 分批：

| 批 | subsystem | facade 数 |
| --- | --- | ---: |
| S3a | TIR/TGraph | 2 |
| S3b | grammar/Expr | 8 |
| S3c | LIR | 4 |
| S4a | semantics/ownership | 5 |
| S4b | source/build | 4 |
| S4c | 剩余 | 3 |

每批：

1. 该批类型 DDR；
2. 合并/删除 facade；
3. 调用点迁移；
4. 编译 green。

### S5 accessor / global

- 98 个 accessor 逐项分 `view` / behavior；
- 140 个 `g_*` 建 owner 表；
- 非 owner 不得访问；
- 新增 `g_*` 红。

### S6 命名

- `^ct_[a-z]` 先清；
- `^ct_[A-Z]` 后清；
- C 名由 emitter 映射；
- 357 个存量只降不升。

### S7 门禁/收口

- `naming_check` 接 `check-all`；
- `oo_check` 接 `check-all`；
- 先 warn，后红；
- 负例：facade、`ct_` target、非 owner `g_*`；
- 回归 `check-ast`/goldens/seed；
- 收口报告。

## 4 依赖

```text
S0 → S1 → S2
          ↘ S3 → S4 → S5 → S6 → S7
```

- **S1 未收口（[s1-closeout.md](s1-closeout.md) §4 四项完成），S2 不开工**；
- S1 未 green，S3 不开工；
- S2 未完整编译，不进入批量 facade；
- S5/S6 可与 S3/S4 部分并行，但同文件不并行；
- S7 最后，不得提前接硬门禁。

## 5 每批完成定义

- DDR 已签；
- 该批类型行全部迁完；
- `check-ast` 0 failed；
- `check-docs` 绿；
- no new `ct_` 源类型；
- no new facade；
- no new `g_*`；
- diff 只含该批；
- 可单独回滚。

## 6 风险与缓冲

| 风险 | 处置 |
| --- | --- |
| TModule 724 引用（含清单 731） | 单独 S1，不混批 |
| 批量替换破坏调用点 | 每批小步，编译后提交 |
| 命名迁移破坏 C ABI | 先 `c_name` 映射 |
| accessor 暴露内部 | 只读 `*_view`，不挂行为 |
| 工作树并发 | 单 owner；锁批次文件 |
| 时间不足 | 先保 S1/S2/S3，S6 可延后但不可跳过 |

## 7 不做什么

- 不做 555 类型大爆炸；
- 不把未 green 写成完成；
- 不在 S0 前改源码；
- 不为了排期牺牲验收；
- 不把文档行数当进度。

## 8 阻塞项状态（2026-12-12 REV 修订）

| # | 阻塞 | 状态 | 解除 |
| --- | --- | --- | --- |
| B1 | battle 工具校验 | **closed** | `check-battle.py oo-refactor-1` = 0 errors |
| B2 | TModule 未 green | **转为 S1 退出判据** | S1 分 stage；check-ast 0 failed |
| B3 | 555 DDR 未排期 | **closed** | 新增 S0.5，25–35 dev-days |
| B4 | CallTemps owner | **closed** | [CallTemps DDR](../design/oo-calltemps-ddr.md)：Parser/session 持有，无 get |
| B5 | 源名/C 名机制 | **open（S5.5）** | `c_name` 目前只是 TSV 列；先实现类型级 c_name + `#ct-raw` 映射，再改名；规则见 [oo-naming-abi.md](../design/oo-naming-abi.md) |
| B6a | 命名 2 条 | **open（S6）** | `AmalgamTrim` / `OwnDecl` 改名；依赖 B5 |
| B6b | 容量 3 条 | **open（S7 前修复）** | Parser/LowerSession/PkgInstall 分别立案；check 0 violations 后才接 OO 门禁 |
| B7 | 资源未具名 | **closed** | ARCH `lead`、DEV `dev-v136`、REV `review-p42`、EDITOR `judge-p39-2` |

S0 做 baseline；S0.5 做 DDR；S1 才改 TModule。

## 9 执行层阻塞 → battle

执行层争议按 [oo-blocker-battle-policy.md](oo-blocker-battle-policy.md) 立 battle；普通编译错误由 DEV 修，不进 battle。

## 10 S0.5 退出条件

S0.5 不是“写完就行”，必须：

1. `type-spec.tsv` 增 `ddr` 路径 + `ddr_signed` sha 两列；
2. 517 行真实类型全覆盖，38 行（34 deleted + 4 phantom）显式排除；
3. `tools/check-oo-ddr.py --check` 四条断言：
   - 517 全覆盖；38 排除；
   - 模板必填段非空；
   - 类型/文件/c_name join 一致；
   - `owner != '-'`；
4. host/session/value 235 份 100% REV；row/dto 260 份 ≥10% 抽样；
5. 至少 3 条负例变红；
6. W1（TModule/S1–S3 类型）先冻结，W2 其余；不得等 517 全写完才开 S1。

## 11 REV 发现的剩余缺口

- `c_name` 目前只是 TSV 列，没有语言/emitter 机制；S5.5 交付前 B5 不得宣称完成；
- 90 处 `#ct-raw` 需要显式映射；
- type-spec 的 `owner='-'` 与 `c_name='-'` 需在 S0.5 前半段补齐；
- 8 行 `test/ir/run.sh` 缺 `<ct-ast>` 参数；
- `check_oo.py` / `check_names.py` 是试点脚本，不能直接接门禁；
- `type-cap` baseline 需要 `--amend --decision` 迁移流程。
