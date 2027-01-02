# 阻塞问题排除计划（2026-12-12）

> 范围：LANG-63/66/67/69/70/71、CI-22/23。  
> 目标不是“全部实现”，而是每条都有确定去向：关闭、签字、或带触发条件的 deferred。

## 1 总原则

- 先分“发布链 / 语言语义 / 架构方向”三条线；
- 每条线有单一 owner、产物、验收命令、负例；
- `deferred` 必须有触发条件，不能当垃圾桶；
- 没有签字/决策的条目不得标记 closed；
- 最终 publish 只认 CI-22/23 关闭 + release environment/signing 验证。

## 2 发布链（P0，先做）

> 派工/负例/最终 publish 门清单见 [release-closeout-plan.md](release-closeout-plan.md)（GLM 2026-12-12 落稿）；本节保留原文修复口径。

### CI-22 release 绕过 dist/seed

- Owner：DEV `dev-v136`；REV `review-p42`
- 修复：
  1. `release.yml` 删除手写 `tar -czf`；
  2. 调用 `selfhost/make-dist.sh`、`check-dist-install.sh --require`、`check-seed.sh`；
  3. 固定 `PUBLISH_TAGS` 为本次 tag，禁止默认旧 tag；
  4. 产物必须含 `LICENSE`、`LICENSE.EXCEPTION`、`lib/core`。
- 负例：
  - 删 `LICENSE` → release 红；
  - 改 seed 一字节 → release 红；
  - tag 不匹配 → release 红。
- 关闭：CI 绿 + 负例 3 条 + 产物清单。

### CI-23 installer/seed 不校验 manifest

- Owner：DEV `dev-v136`；REV `review-p42`
- 修复：
  1. `seed-ct.sh` 编译前校验 `bootstrap/MANIFEST.sha256`；
  2. `install.sh` 校验下载包 manifest + release 签名；
  3. 文档改为 tag-pinned，不接受 `curl main`；
  4. 失败闭锁，不自动跳过。
- 负例：改 seed 一字节、删 manifest、错 tag → 红。
- 关闭：三负例 + 正常安装绿 + 文档无 curl main。

### 最终 publish 门

只有同时满足才允许发布：

```text
CI-22 closed
CI-23 closed
release environment/signing 实测
make-dist/check-dist-install/check-seed 全绿
产物 manifest 与 tag 一致
```

## 3 内存/unsafe（P1，设计线）

### LANG-70 内存模型规范

- Owner：ARCH `lead`；REQ 签字
- 产物：[LANG-70 方案](../design/lang70-memory-model-plan.md)；后续 `docs/memory-model.md`
- 状态：**accepted / verified**（EDITOR 2026-12-12）；[memory-model.md](../memory-model.md) 已签；
- 关闭：已完成。

### LANG-71 unsafe 边界

- Owner：ARCH `lead`；REV 复核；EDITOR 复签 memory-model 补丁
- 产物：[LANG-71 方案](../design/lang71-unsafe-boundary-plan.md) + [memory-model](../memory-model.md) §8.3 补丁（待 EDITOR 复签）
- 口径：`unsafe` 是**调用边界标记**（LANG-70 D6）；强制面只在 strict 单元；`c-boundary = allow` 是单元级审计面（隐式 unsafe）；Ct 自有 `T *` 解引用仍 safe
- 必填：`.m.ct` 映射调用、`unsafe` 声明的 Ct 构造器、`void *`/整数 → 指针 cast（字面量 `0` 除外）；strict 硬错（C 调用、`malloc/free`、`extern`、`#ct-raw`）**不**由 `unsafe` 豁免
- 负例：safe 代码调映射 / 调 `unsafe` 构造器 / `void*` 转指针 → 红；Ct 自有 `T *` 解引用**不**报
- 状态：**accepted / verified**（EDITOR 2026-12-12；memory-model §8.3 补丁已复签）；实现归 M3。
- 关闭：已完成设计签收；实现另排。

## 4 语言政策与架构（P2，决策线）

### LANG-63 breaking change 政策

- Owner：REQ/ARCH
- 产物：[breaking-change-policy.md](../process/breaking-change-policy.md)
- 状态：**accepted / verified**（EDITOR 2026-12-12；--deny-deprecated 已实现并通过 check-ast）；
- 决定：1 个 MINOR warning，下个 MAJOR 硬切；
- 关闭：已完成。

> `LANG-68` 已由 USER 2026-12-12 裁定为 `rejected`：`loop(n)` 隐式 `i` 是刻意语法，不是阻塞。

### LANG-66 TypeId 图

- Owner：ARCH
- 决策：**deferred（带触发条件）**，落稿 [D-088](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-088.md)（2026-12-12；待 EDITOR 签收）；
- 触发：深泛型 >4 层实地阻塞 / `MAX_TEXT=160` 截断 / TypeInfer 实测超阈值 / v2 启动；
- 关闭：decision 已落稿，EDITOR 签收后本条关闭。

### LANG-67 Rc/Arc/Weak

- Owner：ARCH
- 产物：[LANG-67 方案](../design/lang67-rc-naming-plan.md)
- 状态：**accepted / verified**（EDITOR 2026-12-12）；
- 关闭：已完成。

### LANG-69 DX 工具链

- Owner：ARCH/REQ
- 决策：**deferred（带触发条件 + 最小起步范围）**，落稿 [D-089](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-089.md)（2026-12-12；待 EDITOR 签收）；
- 触发：首个外部采用者提出 IDE 需求 / 2.0 feature freeze / 生态发布后采用率评估；
- 最小起步：LSP-min（诊断+跳转，复用 `--diagnostics=json`/`--emit-model`）+ `ct fmt`（幂等）；`ct test`/tree-sitter/`ct doc` 后置；
- 关闭：decision 已落稿，EDITOR 签收后本条关闭。

## 5 排期

| 日期 | 事项 |
| --- | --- |
| 12-15～12-17 | CI-22、CI-23 修复 + 负例（计划：`release-closeout-plan.md`，GLM 2026-12-12 落稿） |
| 12-15～12-17 | ~~LANG-63 政策、LANG-70 内存模型~~ ✅ **done**（2026-12-12，均 verified） |
| 12-15～12-19 | ~~LANG-67 决策~~ ✅ **done**（verified）；LANG-66/69 决策记录（D-088 / D-089）✅ **EDITOR 已签收（2026-12-12，USER 授权）**；D-091/D-090、DOC-118 同批签收/指派 |
| ~~12-22～01-09~~ | ~~LANG-71 unsafe 设计~~ ✅ **done**（2026-12-12，verified；实现归 M3） |
| 01-12 | 发布链复核/最终 publish 门（清单：`release-closeout-plan.md` §4） |

与 OO 排期冲突时：CI-22/23 优先；LANG-70/71 设计可与 OO DDR 并行，但不共享同一 DEV 文件。

## 6 关闭定义

- CI-22/23：代码/CI 修复 + 负例 + 复核；
- LANG-70/71：文档/决策 + 签字 + 负例；
- LANG-63/66/67/69：decision（accepted 或 deferred + 触发条件）；
- 任何条目没有 owner/验收/负例，不得写 closed。
