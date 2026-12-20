# battle/s225-c2-tostring 主张席（DEV）

## 立场

C2 的前提「`String::to_string()` 恒等」与源码不符：当前实现是深拷贝（`ct_str_alloc`），且 p81 等夹具依赖该语义。因此不应按“删除恒等成员”直接删除；可保留深拷贝，另立命名/迁移决策，或先找显式深拷贝替换形态。

## E1 命令与原始输出

```console
$ sed -n '233,240p' lib/core/String.h.ct
    /* A new String over an independent copy. */
    pub String to_string() {
        return ct_str_alloc(self->ptr, self->len);
    }
```

```console
$ sed 's/lit\.to_string()/lit.copy()/' test/ast/p81_box/record.ct > .temp/m2/record-copy.ct
$ ./.temp/m2/ct-c8 build .temp/m2/record-copy.ct -o .temp/m2/record-copy.bin
$ ./.temp/m2/record-copy.bin | head -2
id=7 tag=5 refs=1 tag_refs=-1
after source release tag_refs=-1 live=0
```

## E2 锚点

- `lib/core/String.h.ct:235`：`to_string()` 调用 `ct_str_alloc`（深拷贝），不是返回 self；**不利于己方**：C2 卡片文本确实要求删除。
- `docs/planning/sh225-preflight.md`：C2 动机会影响 p81/lang22/lang45 等夹具。
- `test/ast/p81_box/record.ct:14`、`test/ast/p81_box/boxstr.ct:9`：调用点依赖深拷贝后的独立引用计数。

## E3 可证伪预测

若 C2 按“恒等”删除，则上述夹具的 `tag_refs` 语义会变化；若改 `copy()`，输出与 expected 不符（已验证）；因此该删除需要迁移方案而不是无痛删除。

## E4 代价量化

- 用 `s.as_str().to_string()` 迁移能保留深拷贝，但 aggregate initializer 会触发 LANG-45“method call on call result”限制；需绑定临时变量或提供单一深拷贝 helper；
- 改 `copy()` 会改变共享引用计数语义，破坏 p81 等期望；
- 保留当前方法则与 C2 卡片字面冲突，需 REQ 修订卡面或新立命名。

## E5 对反对席最强论点的 steelman 回应

反对席会说“卡片已经签收，应删除”。本席接受卡片治理权威，但要求先修正其事实前提：当前不是恒等；删除会破坏已签收夹具的深拷贝断言，不能把语义变化藏在 C2 里。
