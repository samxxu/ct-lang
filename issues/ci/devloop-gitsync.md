---
id: DEVLOOP-GITSYNC
title: "dev-loop 派发前自带 git fetch/pull（云端席提案，规划线裁定采纳）"
status: open
area: multi
severity: P1
opened: 2027-01-02
confirmed-by: 规划线裁定（云端席报告四项之二）
source: 云端席 W1 状态报告（2027-01-02）
---

# DEVLOOP-GITSYNC · loop 原生 gitsync

## 实证

2027-01-02 云端席因 dev-loop 不自带 fetch/pull、只读本地队列副本，**空转 6 小时
18 分**（中午补录的 5 条 W1 行直到手动 pull 才领到）。

## 方案（裁定：采纳合并进 dev-loop 本体，两席共用）

- 派发前执行 `git fetch && git pull --rebase --autostash`
- **三守卫**（任一命中则跳过 pull、直接按本地队列派发，绝不碰 WIP）：
  ① 在途 pi 存在；② rebase 进行中；③ 工作树不洁（他席未提交改动在位）
- 云端已装的 2 分钟 gitsync timer **降为兜底保留**（loop 自带后正常不触发）

## 验收

- [ ] 两席 loop 均能自主看到队列补录（夹具：远端新行 → 下一趟派发即领）
- [ ] 守卫夹具：三情形各自跳过 pull、WIP 无损
- [ ] 本地 launchd 形态零回归；红→绿证据落 `.temp/`
