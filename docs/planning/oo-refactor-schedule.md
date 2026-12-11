# OO 化重构排期（2026-12-11）

> 状态：D-087 已签收（2026-12-11，EDITOR 代签；USER 授权），S0 可启动。
> 单位：开发日（DEV-day）；日历按 Asia/Saigon。  
> 不进 phase、不 bump；这是维护性重构程序。

## 1 前提

启动条件：

1. D-087 已签收（2026-12-11，EDITOR 代签；USER 2026-12-11 授权）；
2. `type-spec.tsv` 作为唯一派工入口；
3. 每批先写 DDR，再改代码；
4. 每批必须独立编译 green。

D-087 已签收，按本排期启动；未签收不排期、不派工、不改源码（历史规则）。

## 2 总排期

| 阶段 | 日期 | 交付 | DEV-day |
| --- | --- | --- | ---: |
| S0 冻结 | 12-14～12-18 | 签收、baseline、批次卡 | 3–4 |
| S1 TModule | 12-21～01-08 | `TModule` 6 facade、724 引用、48 方法、141 写穿归零 | 10–16 |
| S2 CallTemps | 01-04～01-15 | parser-owned `CallTemps`、109 调用点 | 5–7 |
| S3 facade 批 1 | 01-11～01-22 | 10 个宿主 facade | 8–12 |
| S4 facade 批 2 | 01-25～02-05 | 其余 10 个宿主 facade | 8–12 |
| S5 accessor/global | 02-08～02-19 | 98 accessor 分类、140 `g_*` owner | 8–12 |
| S6 命名 | 02-22～03-05 | 357 个源命名 | 10–15 |
| S7 门禁/收口 | 03-08～03-19 | `naming_check`/`oo_check` 接 CI、回归 | 4–6 |
| 缓冲 | 03-22～03-26 | 失败重跑、回滚演练 | 3–5 |
| **合计** | **12-14～03-26** | | **59–87** |

S1 与 S2 可并行；S3/S4 按 subsystem 并行，但同一文件只能一个 owner。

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
| TModule 729 引用 | 单独 S1，不混批 |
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

## 8 启动前阻塞清单（2026-12-11）

| # | 阻塞 | 级别 | 现状 | 解除条件 |
| --- | --- | --- | --- | --- |
| B1 | battle `oo-refactor-1` 工具校验未过 | P0 | `check-battle.py` 30 errors：缺 front matter/E1–E5/`verify.json` | 补齐材料并 `check-battle` 退出 0；否则判决只能算人工记录 |
| B2 | `TModule` 迁移未 green | P0 | `/tmp` 试验在 `Verifier.h.ct` 等失败；141 写穿未归零 | S1 先 DDR + 分 stage，`check-ast` 0 failed |
| B3 | 555 类型 DDR 未排期 | P0 | 排期只覆盖 26 facade、98 accessor、357 命名；未给 250 keep-row/98 keep-instance/73 pure 的逐类型 DDR 工时 | 增加 S0.5 逐类型 DDR 批次；没有 DDR 不派工 |
| B4 | `CallTemps` owner 未定 | P1 | S2 只写“parser/session owner”，无具体持有链 | 先出 `CallTemps` DDR；禁止 `get()` 规避 |
| B5 | 357 命名迁移工时偏乐观 | P1 | 10–15d 未含 134 文件调用点/ABI 例外 | 拆 `ct_[a-z]` 与 `ct_[A-Z]` 两批，先做影响面 |
| B6 | `type-cap` 基线已有 3 条无关红 | P1 | `AmalgamTrim/LowerSession/ct_OwnDecl` | S7 前单独立案；不得用 `--write-baseline` 掩盖 |
| B7 | 无具名 DEV/REV/EDITOR 资源 | P1 | 排期只写“DEV” | S0 前指定 owner，未指定不算开工 |

**结论：S0 可以做文档冻结/baseline；S1 不得启动，直到 B1/B2/B3 解除。**
