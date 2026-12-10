# SH-156 · 普通局部 struct 的 owning 字段不释放（即使 `use Drop`）

| 项 | 值 |
| --- | --- |
| 模块 | semantics / emit / ownership |
| 严重度 | P1 |
| 状态 | **open** |
| 窗口 | **F1：12-11～12-13；目标 v1.7.1** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Claude/Antigravity 源码审计](../reviews/2026-12-11-antigravity-source-audit-evaluation.md) |

## 现象

```ct
struct Person {
    String name;
} use Drop;

int main() {
    String n = <heap String>;
    Person p = {0};
    p.name = n;
    return 0;
}
```

`v1.7.0` 生成 C：

```c
void ct_Person_Drop_drop(void *self) {
    struct Person *_self = self;
    (void)_self;                 /* 没有释放 name */
}

int main(void) {
    struct Person p = {0};
    { String _ct_sold0 = p.name;
      p.name = ct_String_retain(&n);
      ct_String_release(&_ct_sold0); }
    ct_String_release(&n);       /* p.name 仍持有 +1 */
    return 0;                    /* 没有 ct_Person_Drop_drop(&p) */
}
```

## 影响

- 普通局部 struct 的 owning 字段泄漏；
- 即使写 `use Drop` 也不释放；
- 字段赋值已 retain，局部释放后 refs 不归零；
- 泄漏检查器没有警告；
- 所有“struct 持有 String/Vec/owning ADT”的局部都可能中招。

## 根因方向

1. `Drop` body 未生成字段 release；
2. 局部变量的 auto-drop 未登记/未发射；
3. `use Drop` 只生成空壳，未接入 cleanup 计划。

## 验收

- 上述 heap String 夹具 `leaks`/ASan 为 0；
- `use Drop` 的 struct 在 scope exit 调用 `ct_<Type>_Drop_drop`；
- Drop body 释放每个 owning 字段；
- 嵌套 struct/Vec/Map/Result 字段正例；
- 错误路径/return/提前退出不 double-free；
- 不改变 C ABI/布局；
- 红证 + 修复后 goldens/seed/check-all 绿。

## 关联

- 与 [TEST-35](../testing/test35-result-release-asymmetry.md) 同属 cleanup 计划缺口，但本条是 **struct 字段 drop**，优先级更高。
