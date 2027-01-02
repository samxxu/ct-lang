# LANG-67 · `Box` 改名/RC 语义与 `Arc`/`Weak`

| 项 | 值 |
| --- | --- |
| 模块 | core / memory model |
| 严重度 | P2（API 设计） |
| 状态 | verified |

> REV 终审 verified `9776760ab`；EDITOR 2026-12-12 签收方案 + memory-model §4.6 补丁。
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

`Box<T>` 实际是共享引用计数，与 Rust `Box`（唯一所有权）命名冲突。  
`refs` 非原子，跨线程共享是数据竞争；无 `Weak<T>`。

## 目标

- 1.x 保留 `Box<T>` 规范名；M2 加 `Rc<T>` 同布局别名，2.0 才把 `Rc<T>` 转正并硬切 `Box<T>`；
- `Arc<T>`（原子）与 `Weak<T>` 只定语义、2.0 落地；1.x 不提供；
- 文档写清 Send/Sync 边界（不引入 `Send`/`Sync` 标记）；
- 不静默让非原子句柄跨线程。

## 方案草案

- [LANG-67 Rc 命名方案](https://github.com/samxxu/ct-governance/blob/main/docs/design/lang67-rc-naming-plan.md)
- 1.x Rc 别名、2.0 硬切、Arc/Weak 2.0；核心决策已确认，REV 终审 verified（`9776760ab`）；EDITOR 2026-12-12 签收；
- 不因有方案自动关闭。

## 验收

> 口径：按 LANG-70 D1–D8（USER 2026-12-12 确认），见 [memory-model](../../docs/memory-model.md) §4。

- M2：`Rc<T>` 与 `Box<T>` 同布局/同符号/同 ABI 的正例；`Rc` 不自动克隆；
- 2.0：`Arc<T>` 原子共享、`Weak<T>::upgrade()` 正例；`Weak` 只配 `Arc`；
- 非原子跨线程负例：同一 `String`/`Box`/`Vec` 不得由两线程持有，只允许 move/深拷贝；
- 1.x `Box` 不加弃用 warning；2.0 硬切 `Box`→`Rc`；
- 不改变 C ABI 布局，除非 MAJOR。

## 签收（2026-12-12）

- USER 决策：2026-12-12 确认 Box 1.x 无 warning、2.0 硬切走 LANG-63 例外；Arc/Weak 只 2.0、Weak 只配 Arc；Rc 为编译期拼写别名；RC 计数按本方案；2.0 既有 Box/Rc ABI/符号不变、Arc/Weak additive；Send/Sync 沿用 LANG-70 D7。
- REV 终审 **verified**：commit `9776760ab`（方案 286 行；memory-model 223 行）。
- EDITOR `judge-p39-2` 2026-12-12 **accepted**：方案整体；memory-model §4.6 补丁，生效范围 `57f17ed24..9776760ab`（§4.6、§14；其余节未改）。
- 非阻断：N13 只覆盖 Rc（Arc/Weak 迁移检查未覆盖）；sed 只覆盖 `.ct`/`.h.ct`（文档手工迁移）；§13⑥ 与无 warning 的对应在 2.0 MAJOR decision 复核。

## M2 实现（2026-12-19）

- `Rc<T>` / `core::Rc<T>` 在类型位置、`Rc<T>::of` 静态调用、`impl<T> Rc<T>`、`Vec<Rc<T>>` 等路径规范化为 `Box<T>`；用户 `struct Rc<T>` 仍可遮蔽，普通标识符 `Rc` 保持合法。
- `Arc<T>` / `Weak<T>` 在 1.x 报 `E-LANG-005`；`Rc<T>` / `Box<T>` 静默，`--deny-deprecated` 无 warning。
- 夹具：`test/ast/lang67_rc_alias.sh`（已接入 `selfhost/check-ast.sh`）。
  - `Box`/`Rc` `--emit-c --no-line` 逐字节一致；
  - 生成 C 无 `Rc_` 符号，保留 `Box_Item__new` / `Box_Item__payload_release`；
  - `Rc::of`、`Vec<Rc<T>>`、句柄复制不自动 clone；
  - `Arc`/`Weak` 负例、用户 `struct Rc<T>` 遮蔽、标识符 `Rc`。
- 文档同步：spec §4.71、memory-model §4.5/§11、glossary、`docs/diagnostics/codes(.en).md`。
- 验证：`lang67/rc-alias: 8 passed, 0 failed`；`p81_box: OK`；`check-all: OK (16 hard gates green)`；`check-seed: OK`；`check-goldens` 通过。
- 未 bump 版本、未发版；版本归属待后续 release 窗口。
