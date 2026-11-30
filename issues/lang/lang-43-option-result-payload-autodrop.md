# LANG-43 · Option/Result 值载荷自动释放（D34-8 档3）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core`（`Option.h.ct` / `Result.h.ct`）+ backend（泛型实例化的 Drop 胶着） |
| 定性 | 内存债（D34-8 字面原始面 (e) 残余：`Option.h.ct:13`、`Result.h.ct:13` 的「release 是 no-op（D34-8）」注释 removal） |
| 严重度 | **Medium**（no-op 是文档化推迟而非隐藏错误；D34-8 的字面对象；P36 已评估为 M，不确定性解除） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [D34-8 评估报告 §1(e) 残余、§3 档3](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；**[P36 评估](../../docs/design/2026-11-30-p36-generic-drop-arch-eval.md)（前置 P0 ✅）**；D34-8（[v0-PH-34 卡](../../docs/phases/v0-PH-34/card.md)「`own` payload 的自动释放推迟到 P36」）；spec:2668 |
| 状态 | open |
| 进度 | REQ 已立案（2026-11-30）；**前置 P0（P36）✅ 已评估：规模 M、泛型 Drop 轴已交付、留 v1.2**；待 DEV |
| 负责人 | ARCH（✅ P0）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-D**（与 LANG-44 同批）；评估报告 §4 的「v2」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | [LANG-44](lang-44-local-container-autodrop.md)（同批 B-D）；[LANG-41](lang-41-arg-temp-owner-release.md)/[LANG-42](lang-42-view-return-release-order.md)（临时量-逃逸基础设施先行）；[REQ-AUTODROP](../../docs/planning/requirements-pool.md) |

## 1 问题

评估报告 §1(e)：用户 ADT 载荷胶着已做（LANG-29 S2/B3），**Option/Result 值载荷**未做——
`lib/core/Option.h.ct:13` 与 `lib/core/Result.h.ct:13` 的注释自述「release 是 no-op（D34-8）」；
spec:2668 写明「自动释放与 pattern matching 属后续阶段」。D34-8 的原始推迟理由即
**泛型 Drop 轴（P36）未落地**——**✅ [P36 评估](../../docs/design/2026-11-30-p36-generic-drop-arch-eval.md)
（2026-11-30）实测解除：泛型 Drop 轴（PH-36 E36-1/2/4）早已交付，`Option<String>` 的 Drop 胶水体
已在生成并级联（EmitDecl.h.ct:951-1064），真正缺的只是值-local 出口登记
（`lw_own_kind`，Lower.h.ct:2384 经 `lw_spelling_container:2877` 排除 Option_/Result_）。P36 = M。**

## 2 方案 / 路线（引用评估报告 §3 档3，不重复正文）

技术路线以 [D34-8 评估报告 §3 档3](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

- **前置子项 P0 ✅ 已关闭**（2026-11-30 [P36 评估](../../docs/design/2026-11-30-p36-generic-drop-arch-eval.md)）：
  泛型 Drop 轴已交付，路线1（库方法变真 + helpers 门放开 + 两路清理边登记）成立，规模 M——
  **留 v1.2，无需回报所有者裁决**（原「L 以上风险回报裁决」条款未触发）；
- **同批配套（P36 评估 §4 唯一实质风险）**：`unwrap()` 浅拷贝别名——载荷自动释放后，
  `o.unwrap()` 的返回副本必须同批改 `retain`，否则 owner 释放后取值即 UAF；
- 冲突面（评估 §3 档3 风险列）：与 `release()`/`clear()` 的双释放冲突——
  `Option.h.ct:33-34` 已有零载荷守卫；显式 `impl Drop` 宿主不叠加
  （先例：`EmitDecl.h.ct:966`/`:974` 显式 impl 整体关闭胶水体）；
- 规模 **M**（P36 评估 §5，编译器 ~150-200 行 + 夹具）。

## 3 判据（评估报告 §3 档3 草样）

| # | 判据 |
| --- | --- |
| J1 | `Option<String> o = {1, s.to_string()};` 作用域出口载荷自动释放，`ct_str_live_count()` 回基线（live=0 贡献） |
| J2 | `clear()` 后载荷释放**一次**：无二次 `release`、无泄漏 |
| J3 | 显式 `impl Drop` 宿主不叠加（负例夹具：胶水体不写第二份 release，先例口径 `EmitDecl.h.ct:966`/`:974`） |
| J4 | **P0 ✅ 已关闭**（2026-11-30 P36 评估入档，结论 M）；`unwrap()` 同批改 `retain`——负例夹具：`o.unwrap()` 所得值在 owner 作用域出口后仍有效（无 UAF，ASan 绿） |
| J5 | ASan 绿 + 全门禁：`check-all`、`check-ast` + fixpoint、`check-seed` 两轮、goldens、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-D）

1. ~~ARCH P0 专项~~ ✅ 已关闭（2026-11-30 P36 评估 = M，留 v1.2）；
2. DEV 红证：`Option`/`Result` 载荷 live 探针收进夹具（如 `test/ast/lang43_payload_drop.sh`），先红后绿（T-7）；
3. DEV 实施：载荷 release 语义 + `clear()` 一次性 + 显式 Drop 宿主豁免 + `unwrap()` retain（同批配套）；
4. 与 LANG-44 同批（B-D）统一重钉；REV 复核 J1–J5 → EDITOR 签收（非作者席位）。

## 5 DEV 处置（分支 `issue/lang4344`；未 push / 未改版本 / 未打 tag）

### 5.1 路线

按 P36 评估路线 1（不新增 Option/Result 编译器专门分支）：

- **R1a 库方法变真**（`lib/core/Option.h.ct` / `lib/core/Result.h.ct`）：
  `release()` / `clear()` 走元素协议 `__ct_elem_release`（Result 第二载荷
  `__ct_elem2_release`）并置零载荷；`release()` 对已释放载荷是 no-op；
  `set` / `set_ok` / `set_err` 先释放旧载荷再把实参引用移入（move）；
  `ok` / `err` 工厂 retain 新载荷；`retain()` 给出载荷 retain 的副本。
  D34-8 的 no-op 注释删除。
- **R1b 实例元素 helper**（`backend/emit/EmitShell.h.ct`）：`inst_emit_elem_*`
  门从 Vec/Map 放开到 Option（`ctype[0]`）与 Result（`ctype[0]`、`ctype[1]`
  两对，`__elem2_*`）；magic 绑定在 `EmitExpr.h.ct`。
- **R1c 值-local 出口**（`backend/emit/EmitExpr.h.ct`）：`Option_*` / `Result_*`
  值局部登记 `adrop` 行，块尾与每个出口走 `<Inst>_release`；模板拼写经
  实例替换解析。转手保守不释放。
- **两路一致**（`backend/lir/Lower.h.ct`）：含此类值局部、Option/Result 返回
  类型或 `set`/`set_ok`/`set_err` 调用的函数 abort 到 AST body，`--ir=on` 与
  `--ir=off` 逐字节一致（`test/ir` 的 ready 夹具不含这些形态）。
- spec:2668 与 `Option` / `Result` 注释改写为自动释放口径。

### 5.2 红证（baseline `db7666922cf289604aca85066226f7e16076b758`，实现前）

```console
$ git archive db766692 | tar -x -C /tmp/base-l43   # 干净基线 + 夹具
$ bash test/ast/lang43_payload_drop.sh /tmp/ct-l43-base
FAIL lang43: j1 output: 3c3 < after 0 --- > after 2
FAIL lang43: j2 output: 1d0 < probe 7
FAIL lang43: j3 output: 1,2c1,2 < after explicit host 0 < after glue host 0 --- > after explicit host 1 > after glue host 1
FAIL lang43: j4 output: 2c2 < live=0 --- > live=1
ok   J3 explicit Drop host (single release, no stacked glue)
ok   J4 unwrap returns a retained copy
ok   J1 AST/LIR paths emit the same C
FAIL lang43: J4 ASan output: 2c2 < live=0 --- > live=1
lang43_payload_drop: 3 checks, 5 failed
exit=1
```

### 5.3 判据 J1–J5（最终树）

| # | 结果 | 证据 |
| --- | --- | --- |
| J1 | ✅ | `lang43_payload_drop.sh j1`：`base 0 / inner 2 / after 0`；块尾 `Option_String_release(&a)`、`Result_String_int_release(&r)` |
| J2 | ✅ | `j2`：`probe 7 / after clear / end` 各一行；`clear()` 释放后块尾不再释放（`has` 已置 0） |
| J3 | ✅ | `J3 explicit Drop host`：`Host_Drop_drop` 内 `explicit_rel=1 explicit_cascade=0`；`GlueHost_Drop_drop` 内 `glue_cascade=1 glue_rel=0` |
| J4 | ✅ | `j4`：`v=kept live=1 / live=0`；`Option_String_unwrap` 内含 `String_retain`；ASan/UBSan 无报告 |
| J5 | ✅ | 见 5.5 |

### 5.4 发射 C 抽样（最终 seed）

```console
int main(void) {
    ...
{
        struct Option_String a = Option_String_none();
        { a.value = Str_to_string(...); }
        a.has = 1;
        struct Result_String_int r = { 0 };
        { r.value = Str_to_string(...); }
        r.ok = 1;
        ...
        Result_String_int_release(&r);
        Option_String_release(&a);
    }
    ...
}

static void Option_String_clear(void *self) {
    struct Option_String *_self = (struct Option_String *)self;
    if ((!_self->has)) { return; }
    Option_String__elem_release((&_self->value));
    memset((&_self->value), 0, sizeof(_self->value));
    _self->has = 0;
}
```

### 5.5 门禁（最终树）

```
selfhost/check-all.sh            -> check-all: OK (8 hard gates green)
  gate 8 check-ast               -> self-compile (fixpoint: 2 rounds byte-identical);
                                    ir: OK (85 corpus byte-identical, 4 TIR negatives,
                                    6 LIR negatives, 9 LIR fixtures, 2 module builds, selfhost=1)
  gate 9 check-warnings          -> 630 ok, 0 failed
  gate 11 check-docs             -> OK (v1.2.0, 8 hard gates, 4375 links, ...)
  gate 12 goldens                -> 25/25
  gate 13 check-seed             -> OK (73 .c + 75 .h, two rebuild rounds byte-identical)
selfhost/check-sanitizers.sh     -> OK (708 checks, no sanitizer report)
tools/check.sh g0/g1/g6/g8       -> OK
test/ast/p85_spike/p85_m0/p88_emit/p88_metrics -> 14/4/3/9 passed
```

### 5.6 提交（本批同树）

| 提交 | 内容 |
| --- | --- |
| `5eea5e18` | `test(ast): LANG-43 红`（父 `db766692`；夹具 + check-ast 接线） |
| `1e923c2f` | `fix(selfhost): LANG-43 Option/Result 值载荷作用域释放` |
| `0783434a` | `fix(selfhost): LANG-43/44 同批收口修正`（range 声明、set 移动、LIR 出口） |
| `a4e8a64d` | `chore(seed): LANG-43/44 同批重钉 bootstrap/MANIFEST + p85/p88` |
| `948e006d` | `fix(selfhost): LANG-43 容器载荷读取保守漏放` |
| `419a3d15` | `chore(seed): LANG-43 容器载荷读取口径同批重钉 + p88` |
| 本提交 | `docs(issues): LANG-43/44 DEV 处置与红绿证据` |

### 5.7 观察与边界

- **漏放优于错放**：赋字段/全局/别名、按值传出、取地址、返回视图/闭包都
  撤销该局部的自动释放（泄漏，不二次释放）；`set` 移动实参，调用方此后
  不得再释放该实参。
- **非零字面量聚合初始化**（`{ 1, v }`）不登记（可能别名），保持漏放；
  `o.value = …` 的字段写入是安全形态（J1 使用）。
- **容器载荷**（`Option<Vec<T>>.unwrap` 等）：D-013 的 owning-return 账本
  不含容器，读取是浅拷贝；目的局部与 carrier 同域时保守撤销 carrier 的
  自动释放（`948e006d`），String / 用户 ADT 载荷仍 retain（J4）。
- 与 D-013 / D-015 无冲突；未动版本号、tag；未 push。

## 6 签收（留空）


> 待 REV 复核通过后由 EDITOR（非作者席位）填写；立案时本节为空。
