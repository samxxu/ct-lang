# SH-204 · `pend_ls`/`pend_le` 未初始化（S5.5 `#c-name` 引入的 `-Wmaybe-uninitialized` 回归）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/grammar/ParseUnit.h.ct` |
| 严重度 | P2（当前被使用顺序掩蔽；编译器新增告警面） |
| 状态 | **verified** |
| 窗口 | **OO 会话 S5.5 批次尾立即修**（本批次自身回归，1 行；不占源码线排期窗——[D-098](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-098.md) 唯一例外） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-08（GCC 12 `-O1 -Wall` 新告警；本地抽验属实） |

## 现象

ParseUnit.h.ct:118 `int i, p, q, ls, le, pend_ls, pend_le;` 声明未初始化；
:161 条件赋值；:185/:194 使用——GCC 12 `-O1` 报 `-Wmaybe-uninitialized`
（`pend_ls`/`pend_le`，HEAD `e761a603e` 由 S5.5 `#c-name` 引入）。

## 修复方向

- 声明处 `pend_ls = -1; pend_le = -1;`（1 行；与 :194 `pend_ls >= 0` 哨兵语义一致）。

## 验收

- `-Wmaybe-uninitialized` 0 命中；`check-all` 绿；seed 两轮逐字节；随 S5.5 批次 PATCH。

## 处置（DEV，2026-12-14）

- 修复：`selfhost/ct-ast/grammar/ParseUnit.h.ct:118` 声明处 `int pend_ls = -1,
  pend_le = -1;`（与 :194 `pend_ls >= 0` 哨兵语义一致，行为不变；OO 批循例
  不 bump，同 S5.5 fix 批 `89059eb21` 口径）。
- 红证依据：本卡 pass-3 审计 GCC 12 `-O1 -Wall` 原始输出（锚 `e761a603e`，
  「本地抽验属实」）；本机最小同型复现 `/tmp/p204.c` 经 clang
  `-Wsometimes-uninitialized` 命中同款路径。
- 验证：`gen-seed` 重签 + `check-seed` 两轮逐字节 + `check-ast`
  1895 passed / 0 failed / 6 skipped（2026-12-14，含本修复的完整链）。
- 提交：fix(oo)（与本卡互链），随 D-12③ 推送。


## REV 复核（2026-12-15，本会话 REV 席位，单会话偏离）

- 独立复现：`ParseUnit.h.ct:122` `int pend_ls = -1, pend_le = -1;`（声明处初始化）；seed-ct.sh 全量重建 `-Wmaybe-uninitialized` 命中 = 0。转 verified。
