---
phase-id: v1-PH-3
version-minor: 3
---

# v1-PH-3 — v1.3（已取消）：Q-7 发射器拼写表迁入 LModulePlan

> **状态：已取消（2026-12-02，所有者）**：v1.3 没有新语言特性、不发布；本卡不再作为 phase 收口，
> Q-7 并入 hotfix **v1.2.5**（架构批；内容与判据不变）。
> **性质：架构债，不是用户语言特性。** 唯一成功判据是生成 C 逐字节不变；不改 ABI、诊断、命名契约。
> **前置**：`v1-PH-2`（v1.2.0）收口并 tag；Q-7 ADR `D-033` accepted（`23eaab8d`）。
> **Owner**：DEV 实施；ARCH 保持 ADR 解释；VERIFY 独立验证；REV 复核；EDITOR 签收。

> **DEV 实施记录（2026-12-03）**：S1–S4 已落（`356071f6` / `c3b6f5ef` /
> `f540c803` / `663230cf`，seed 各随片重建）；三条拼写路径零 `Symbols`
> 读取（`backend/emit/**` `sym->` 380 → 367，−13 全部在 `write_abi_header`），
> `emit_plan_only.py` 三段零命中且 `--selftest` 红；生成 C/map/model 与
> baseline `c66e6c67` 逐字节不变。**REV 复核通过（2026-12-03，
> [报告](../../reviews/2026-12-03-q7-rev.md)）**：E3-1…E3-5 全部独立复现，
> 4 项不阻断观察见报告 §7。**Q-7 随 hotfix v1.2.5 完成**（本卡不发布 v1.3）。
>
> **剩余边界（不阻断本条完成）**：① S1 盘点表未作为独立书面交付物入库，
> REV 以 D-033 §1 实测表与代码行号替代核验（报告 §8）；② map 缺行没有独立的
> “选择行 → 拼写行缺失”失败路径，不作硬错要求；③ 函数体发射、`LPS_PROTO` /
> `LPS_DROP`、Drop 定义体、vtable/实例/Box 胶水、map/model JSON 仍按 D-033
> §4.3 保留 `Symbols` 读取；④ `emit_plan_only` 探针的 `frontend::sym::`
> 右边界与 `abi_param_row` 冻结表缺口（报告 O1/O2）留待下一窗口。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-3`（`MINOR = 3` ↔ `v1.3.0`） |
| 目标 | 把 ABI 头、ADT 生命周期、map prologue 的拼写文本迁入 `LModulePlan`；发射器只读行，不再读 `Symbols` |
| 范围 | S1 盘点/拼写表字段 → S2 `write_abi_header` → S3 `emit_adt_life_defs`/helper → S4 map prologue + 删残留 |
| 非目标 | 函数体发射、`LPS_PROTO`/`LPS_DROP`、Drop 定义体、vtable/Box 胶水、`Symbols` 表结构、C ABI/命名契约 |
| 交付物 | `LSpellRow` 与 `LModulePlan` 行表；三条路径改读行；机器判据；逐字节证据 |
| 任务清单 | §2（S1–S4） |
| 退出判据 | E3-1…E3-5（§3） |
| version-minor | 3 |
| 已知风险 | R3-1…R3-4（§4） |

## 1 入口

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 前置 | `v1.2.0` tag 已由所有者执行 | 已满足 |
| ADR | `D-033` accepted；`LSpellRow` 字段与不变量冻结 | 已完成 |
| 总闸 | 三条路径零 `Symbols` 读取；生成 C 逐字节不变；seed 两轮 | 待 |
| 回退 | 每片独立提交、独立回退；不改版本号直到收口 | 设计 |

## 2 任务

| 任务 | 交付 | 验收 | effort |
| --- | --- | --- | --- |
| S1 | 盘点三条路径；在 `backend/lir/LModule.h.ct` 增 `LSpellRow` 与 `lmod_spell_*`；冻结每条路径的行种类/字段 | 盘点表与 D-033 §3 逐项对应；`lmod_spell_*` 可编译；无生成物变化 | M |
| S2 | `write_abi_header` 改读 `LSP_FUNC`/`LSP_PARAM`，删 13 处直接 `sym->` | 生成 C 逐字节不变；该函数 0 处 `sym->`；goldens 25/25 | M |
| S3 | `emit_adt_life_defs` 及 `ct_adts`/`adt_*` helper 改读 `LSP_ADTDEF`/`LSP_ADTVAR`/`LSP_ADTFIELD` | 生成 C 逐字节不变；helper 入参改造；`retain`/`release` 定义不变 | M |
| S4 | map prologue 改读 `LSP_MAPPL`；删残留拼写读取 | 生成 C 逐字节不变；prologue 顺序/去重不变；三条路径零 `Symbols` 读取 | M |

> 顺序固定 S1 → S2 → S3 → S4；每片独立提交/回退，未过当前片不进入下一片。

## 3 退出判据

| ID | 断言 |
| --- | --- |
| E3-1 | ABI 头 / ADT 生命周期 / map prologue 生成 C 逐字节不变 |
| E3-2 | 三条路径不再直接读 `Symbols`；S1 盘点表逐项关闭 |
| E3-3 | `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh` 25/25；`check-ast` 0 失败 |
| E3-4 | `check-seed` 两轮逐字节；`check-all` 8 门；`check-warnings` 0 |
| E3-5 | D-033、Q-7、REQ-SPELL-1、roadmap 状态同步；REV 只读复核通过 |

## 4 风险

| 风险 | 缓解 |
| --- | --- |
| 行表 realloc 后持有行指针失效 | 行是 POD；只按下标迭代；R5/R7 教训 |
| 拼写文本与旧输出漂移 | 每片固定 baseline，逐字节；不允许顺手改格式 |
| 三条路径实际读取点与旧清单不符 | S1 按实测冻结；D-033 已修正 `write_abi_header` 13 处、另两条 0 处直接读取 |
| 多后端复用只是名义 | 以“零 Symbols 读取 + 行表可独立消费”为机器判据，不以文件搬移代替 |

## 5 不做什么

- 不新增用户语法/API；
- 不改 C ABI、命名契约、诊断文本；
- 不拆函数体发射；
- 不为“架构好看”改生成 C。
