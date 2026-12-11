# D-087 审计附录（S0-02）

| # | 判据 | 命令 | 阈值 | 产物 | 责任 | 负例 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 逐类型 DDR | `tools/check-oo-ddr.py --check` | 517/38，0 missing | DDR index | ARCH/DEV | 缺 ddr |
| 2 | 代码迁移完成 | 批卡 verify | 0 failed | 批提交 | DEV | 旧 facade |
| 3 | check-ast | `bash selfhost/check-ast.sh` | 0 failed；N/M 记录 | 日志 | DEV | 编不过 |
| 4 | view 写穿 | `tools/check-oo-view.py --check` | 6 const / 0 mutable / 0 write | 报告 | DEV | 加 setter |
| 5 | check-docs | `python3 test/docs/check-docs.py` | OK | 输出 | DEV | 死链 |
| 6 | 无新增 ct_/facade/g_* | `tools/check-naming.py --check` + audit | baseline 只降 | 报告 | REV | 新增 |
| 7 | diff 只含该批 | `git diff --name-only` | 批路径集合 | 提交 | REV | 越界 |
| 8 | 可回滚 | `git revert --no-edit <sha>` | 后续 check 仍绿 | 回滚记录 | REV | 不能 revert |

## 说明

- 第 3 条必须钉 `passed/failed/skipped` 三值，不能写 `1887+`；
- 第 4 条依赖 `check-oo-view.py`，S0 只写脚本、不接 CI；
- 第 6 条命名 baseline 以实测为准：**385 次出现 / 323 个唯一 pub ct_* 类型**，不是 357；
- 第 8 条由 REV 在 S1 开始前演练一次。
