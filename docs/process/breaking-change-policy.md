# 破坏性语法变更弃用窗政策（LANG-63）

> 状态：accepted（2026-12-12 EDITOR `judge-p39-2` 复签；依据 REV verified + §7 定向测试）。
> 适用：Ct 源语言语法、语义、ABI 的 breaking change。  
> 版本：维护工作，不 bump。

## 1 规则

### 1.1 标准弃用窗

破坏性变更必须：

1. 在 MINOR 引入新写法，同时保留旧写法；
2. 旧写法至少 **一个完整 MINOR** 可用；
3. 旧写法产生 warning，默认可见；
4. 下一个 **MAJOR** 才硬切；
5. CHANGELOG 标 breaking；
6. 提供迁移配方。

### 1.2 时序

```text
v1.8.0: 新写法 + 旧写法 warning
v1.9.0: 旧写法仍 warning
v2.0.0: 旧写法删除
```

MINOR 内不得直接删旧写法。

### 1.3 例外

只有以下情况可缩短：

- 安全漏洞；
- 编译器错误导致旧写法不可保留；
- 用户明确书面裁定。

例外必须有 decision：

```text
decision: D-<n>
reason:
scope:
signer: USER
expiry:
```

没有 decision 的硬切一律拒绝。

## 2 warning 语义

- 默认 `ct build` 输出 warning；`ct check` 保持既有 severity（可能 error），不由本政策改变；
- `ct build/compile --deny-deprecated` 可把 deprecated 变红（已实现，见 [LANG-63 最小机制](../planning/lang63-implementation.md)）；
- 默认 warning 保留现有 `warning: ... is deprecated` 文本与 `W-MEM-004`；deny 形态固定 `error: deprecated: ...` 与 `W-DEPRECATED`，便于迁移脚本匹配；
- 同一文件同一旧写法只报一次，避免刷屏；
- 不提供全局关闭 deprecation warning 的开关；`--check-level=off` 不影响 deprecated。

## 3 迁移配方

每个 breaking change 必须提供：

```text
旧写法:
新写法:
sed 配方（不能自动时写手工步骤）:
不能自动迁移的情况:
```

- 简单替换给 `sed`；
- 结构变化给手工迁移步骤；
- 配方必须可复跑、幂等；
- 迁移后旧 warning 清零。

## 4 测试

每个 breaking change 必须有：

- 旧写法 fixture：warning、仍可编译；
- 新写法 fixture：无 warning；
- 移除后 fixture：下一个 MAJOR 才红；
- `--deny-deprecated` 负例：旧写法红；
- CHANGELOG/迁移文档锚点。

## 5 验收（deny-only）

```sh
# 旧写法：默认 build 仍 warning，rc=0
ct build old.ct
test $? -eq 0

# 旧写法：--deny-deprecated 变 error，rc=1
ct build --deny-deprecated old.ct
test $? -eq 1

# 新写法：无 denylisted deprecated
ct build new.ct
test $? -eq 0

# ct check 不参与 LANG-63 的 warning 断言（其既有 severity 不变）
```

> `--deny-deprecated` 需要当前源码构建的编译器；冻结 seed 不含该 flag。

- 默认 warning 文案保持 `warning: ... is deprecated`，**不强制** `deprecated:` 前缀；
- deny 形态固定 `error: deprecated: ...` 与 `W-DEPRECATED`；
- 旧写法至少跨一个 MINOR；
- 硬切只在 MAJOR；
- 例外有 decision。

## 6 不做什么

- 不追溯改写 v1.5.0 历史；
- 不为所有变更强制 deprecation；
- 不允许“MINOR 直接硬切”作为默认；
- 不允许无 decision 的例外。

## 7 EDITOR 复签（2026-12-12）

结论：**accepted。** 依据：

- REV 已 **verified**（issue §8）；
- 用当前源码构建的编译器（冻结 seed 不含 `--deny-deprecated`）跑 `sh test/ast/lang63_deny_deprecated.sh .temp/l63/cur`：**12/12 ok，rc=0**；
- §5 三条命令实测：`ct build old.ct` rc=0、`warning: 'T a[]'…`；`ct build --deny-deprecated old.ct` rc=1、`error: deprecated: 'T a[]'…`；`ct build new.ct` rc=0；
- `--diag-codes` 下默认 warning 为 `W-MEM-004`、deny 为 `W-DEPRECATED`；普通 warning 不被 deny 升级；`ct check` 拒绝 `--deny-deprecated` 且既有 severity/文本不变。

§2 已删除 off 关闭通道，只承诺 `ct build` 的默认 warning；`ct check` 的 severity 不由本政策改变。例外仍须 decision + USER；本签收只接受政策，不替代每个 breaking change 的例外 decision。

签收：EDITOR `judge-p39-2`，2026-12-12。
