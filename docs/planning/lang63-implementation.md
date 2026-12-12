# LANG-63 最小机制实现契（2026-12-12）

## 目标

让 LANG-63 政策可执行，不引入大范围 CLI 改造。

## 1 CLI

`ct build` / `ct compile` 接受：

```text
--deny-deprecated
```

- 默认关闭；
- 关闭时：deprecated 仍 warning；
- 打开时：deprecated 一律 error，进程退出 1；
- `ct check` 不新增该参数（仍按自身规则）。

## 2 文本契约

所有 deprecation warning 必须以固定前缀：

```text
warning: deprecated: <旧写法> ... 
```

`--deny-deprecated` 下：

```text
error: deprecated: <旧写法> ...
```

同一条 diagnostic 必须有稳定 code（建议 `W-DEPRECATED` / `E-DEPRECATED`）。

## 3 实现点

- Driver：解析 flag，写入 `Diag` 的 `deny_deprecated`；
- Diag：`record_*` 遇到 deprecated 消息时统一前缀/严重度；
- 退出：`deny_deprecated` 下 deprecated 计入 errors，不靠 grep；
- 不改 C ABI；
- 不改普通 warning 行为。

## 4 测试

- 旧 `T a[]` fixture：
  - 默认：warning，rc=0；
  - `--deny-deprecated`：error，rc=1；
  - 文案含 `deprecated:`；
- 新 `T[]`/`T a[N]`：无 deprecated；
- `ct check`：行为不变；
- 3 条负例（缺 flag/错文案/未变红）。

## 5 关闭 LANG-63

1. 本契实现并测试；
2. EDITOR 复签 `breaking-change-policy.md`；
3. LANG-63 issue 由 REV 按台账关闭；
4. 不把“政策文本”当“机制已实现”。

## 6 状态

- 契约：ready；
- 代码：未实现；
- 因此 LANG-63 仍 open。
