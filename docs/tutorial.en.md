# Ct Tutorial

> English · [中文](tutorial.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Applies to**: the current mainline **ct-ast** (no fixed version number here; run `ct -v`
> for the actual version). This tutorial uses only spellings that the gates have already run
> in `examples/**` and `test/**`, and every command can be pasted and executed directly; for
> syntax details [language-spec](language-spec.en.md) is authoritative.
>
> After reading you will know: how to install, how to compile a first program, what the
> artefact looks like, how method dispatch is written, how interfaces are boxed, how to
> organise multiple files, how memory is managed, how `map` binds a trait to an existing C
> library, and which spellings are hard errors.

## Contents (26 chapters)

**Entry path** (get it running first, then add concepts):

1. [Installation](#0-installation): install `ct` and confirm `ct -v`.
2. [The first program](#1-the-first-program-one-trait-one-struct-one-implementation): `examples/01_greeter`, one trait, one struct, one implementation.
3. [Minimal interface-value and `String` sample](#11-minimal-sample-interface-value-and-string): first see how an interface value is boxed, then how `String` is used.
4. [trait as a type (interface polymorphism)](#6-trait-as-a-type-interface-polymorphism) and [`String` / `Str`](#22-string--str-owning-or-borrowing-phase-80-available-since-v0800).
5. [ADT / `match`](#18-minimal-adt-and-match-phase-84-available-since-v0840).
6. [Generics](#105-generic-functions-one-source-many-types) and [generic structs / containers](#108-generic-structs-vec--map-and-container-foreach).
7. [Advanced / C interop](#9-map-and-bindings-binding-a-trait-to-an-existing-c-library): `map` / bindings, plus the [core paradigm](#core-paradigm-start-from-a-string--hide-construction-in-a-factory--object-method-chain) after §9 (the C interop chapter) and the special topics after §10.

**All 26 chapters** (numbering is preserved, not reordered; the unnumbered "core paradigm" has moved after §9 as the C interop chapter):

- [0. Installation](#0-installation)
- [1. The first program: one trait, one struct, one implementation](#1-the-first-program-one-trait-one-struct-one-implementation)
- [2. Reading the artefact: the naming contract](#2-reading-the-artefact-the-naming-contract)
- [3. Method dispatch: what can be a receiver](#3-method-dispatch-what-can-be-a-receiver)
- [4. Multiple traits and object collaboration](#4-multiple-traits-and-object-collaboration)
- [5. Composition, arrays and heap objects](#5-composition-arrays-and-heap-objects)
- [6. trait as a type: interface polymorphism](#6-trait-as-a-type-interface-polymorphism)
- [7. Modularity: namespace, import, pub, multiple files](#7-modularity-namespace-import-pub-multiple-files)
- [8. Memory: Drop, delete, own, leak warnings](#8-memory-drop-delete-own-leak-warnings)
- [9. map and bindings: binding a trait to an existing C library](#9-map-and-bindings-binding-a-trait-to-an-existing-c-library)
- [Core paradigm: start from a string → hide construction in a factory → object method chain](#core-paradigm-start-from-a-string--hide-construction-in-a-factory--object-method-chain)
- [10. Builtin layer, the std package, and language-feature topics](#10-builtin-layer-the-std-package-and-language-feature-topics)
- [11. Command-line cheat sheet](#11-command-line-cheat-sheet)
- [12. Pitfalls](#12-pitfalls)
- [13. Mid-chain materialisation $name (Phase 76, available since v0.76.0)](#13-mid-chain-materialisation-name-phase-76-available-since-v0760)
- [14. Optional chaining (Phase 53, available since v0.53.0)](#14-optional-chaining----phase-53-available-since-v0530)
- [15. ref / out parameters (Phase 78, available since v0.78.0)](#15-ref--out-parameters-phase-78-available-since-v0780)
- [16. Optional type checking: `ct check --types` (Phase 32)](#16-optional-type-checking-ct-check---types-phase-32)
- [17. Box<T> and new (Phase 81, available since v0.81.0)](#17-box-and-new-phase-81-available-since-v0810)
- [18. Minimal ADT and match (Phase 84, available since v0.84.0)](#18-minimal-adt-and-match-phase-84-available-since-v0840)
- [19. Lexical boundaries: long names, long strings and adjacent literals](#19-lexical-boundaries-long-names-long-strings-and-adjacent-literals-v0-ph-86-on-demand-from-v1-ph-2-s1a-0-c2o)
- [20. Parser/checker discriminants: slice first, then switch to match (moved to selfhost/README)](#20-parserchecker-discriminants-slice-first-then-switch-to-match-v0-ph-87-v0870)
- [21. Emitter slices and the bootstrap fixed point: 2 rounds daily, 3 before a tag (moved to selfhost/README)](#21-emitter-slices-and-the-bootstrap-fixed-point-2-rounds-daily-3-before-a-tag-v0-ph-88-v0880)
- [22. String / Str: owning or borrowing (Phase 80, available since v0.80.0)](#22-string--str-owning-or-borrowing-phase-80-available-since-v0800)
- [23. Slices: the length travels with the pointer (Phase 79, available since v0.79.0)](#23-slices-t-the-length-travels-with-the-pointer-phase-79-available-since-v0790)
- [24. Next steps](#24-next-steps)

**Reading by layer (alternative)**: values / ownership → §1–§5, §8; borrow views → §22, §23;
handles → §17; ADT → §18; modules and `map` / std → §7, §9, §10; parameter sugar `ref` /
`out` → §15. The stable chapters are anchored on **commands that have actually run** (the
gate fixtures in `examples/**` / `test/**`); this tutorial does not restate the spec
line by line.

## 0. Installation

You need three things: a C compiler (`cc`, clang or GCC ≥ 8 on macOS), `curl` or `wget`, and
`tar`.

```sh
curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/v1.9.0/install.sh | sh
# pin a release tag, never the floating main
```

It: downloads the source archive → bootstraps locally through four levels (L0 → L1 → L2 →
**ct-ast**) → installs `ct` into `~/.local/bin` → adds the `ctc` alias as a symlink. It
downloads source only, **not prebuilt binaries**, and does not need `git`.

```sh
ct -v            # ct v<版本>        （安装入口，能力最全；版本以实际输出为准）
ctc -v           # ctc v<版本>       （兼容别名，同一个二进制）
```

| Need | How |
| --- | --- |
| Install elsewhere | `install.sh --prefix "$HOME/bin"` |
| Install a specific version | `install.sh --version <tag>` (installs `main` by default; `<tag>` has the form `v<major>.<minor>.<patch>`, per the release page) |
| Install from a local clone (offline) | `CT_SOURCE_DIR=. sh install.sh` |
| Change compiler | `CC=gcc sh install.sh` |
| Just try it temporarily | `CT_SOURCE_DIR=. sh install.sh --prefix /tmp/ct-try/bin` (installs into a temporary prefix; delete `/tmp/ct-try` to clean up) |

`install.sh` is the repo's **only** installation script: there is no Makefile, no third-party
dependency and no build path entry. GCC ≥ 8 users need not add `-Wno-format-truncation` by
hand; the script detects it.

## 1. The first program: one trait, one struct, one implementation

A `.ct` file is a mixture of "ordinary C code + a few declarative constructs". The file below
adds only a `trait`, an `impl` and one factory (full version in
[examples/01_greeter/greeter.ct](../examples/01_greeter/greeter.ct)):

```ct
trait Greeter {
    void greet();
    void greet_name(String name);
}

struct Person {
    String name;
    int age;
} use Greeter;

impl Greeter for Person {
    void greet() {
        printf("Hello, I'm ");
        self->name.print();
        printf(", age %d\n", self->age);
    }
    void greet_name(String name) {
        printf("Hello ");
        name.print();
        printf(", I'm ");
        self->name.print();
        printf("\n");
    }
}

/* 工厂：字段顺序与默认值属于实现，调用点只给业务参数。 */
static Person person(String name, int age) {
    Person p = { .name = name, .age = age };
    return p;
}

int main() {
    Person p = person("Tom", 36);
    String jerry = "Jerry";
    p.greet();
    p.greet_name(jerry);
    return 0;
}
```

Run it with three commands:

```sh
ct hello.ct -o hello.c        # 生成 hello.c（普通 .ct 不写 .h；只有 .h.ct 单元才写）
cc hello.c -o hello           # 生成物是普通 C，编译器只需看到 .c
./hello
```

```text
Hello, I'm Tom, age 36
Hello Jerry, I'm Tom
```

Three things to remember:

1. **`self` is implicit**. A method body inside `impl` writes `self->name` directly; no
   parameter declaration and no cast.
2. **`use Greeter` goes at the end of the struct** and decides which vptr fields the struct
   carries.
3. **`impl` must implement every method of the trait**; missing one is a compile error.
4. **`name` uses `String`, not `char *`**: a string field must own its data; when you only
   borrow, write `Str` (§22). Printing goes through `print()` / `println()`, no longer by
   pushing the field into `printf("%s")`.

For the `String` / `Str` trade-off and the full rules of `print()` / `println()`, see chapter 22;
for now just follow the sample.

### 1.1 Minimal sample: interface value and `String`

The first program already uses a trait method; below, "interface value" and "`String`" are
each compressed into a minimal sample. Both are pure Ct with no `char *` or C interop — the C
boundary waits until §9 and the "core paradigm" chapter.

**Interface value**: write the trait name as a type and you get a `{ self, vt }` fat pointer;
`Show s = one;` is boxing ([full chapter](#6-trait-as-a-type-interface-polymorphism)):

```ct
trait Show { void show(); }

struct Lit { int v; } use Show;

impl Show for Lit {
    void show() { printf("%d\n", self->v); }
}

int main(void)
{
    Lit one = { .v = 1 };
    Show s = one;          /* 装箱：{ &one, &Lit_Show_vtable } */
    s.show();              /* 1 */
    return 0;
}
```

**`String`**: a string that owns its data; a literal can initialise it directly, `as_str()`
lends out a `Str` view and `release()` ends ownership
([full chapter](#22-string--str-owning-or-borrowing-phase-80-available-since-v0800),
[examples/40_str_ownership](../examples/40_str_ownership/str_ownership.ct)):

```ct
int main(void)
{
    String who = "ct";
    Str prefix = "hello, ";
    String msg = prefix.concat(who.as_str());
    msg.println();         /* hello, ct */
    msg.release();
    return 0;
}
```

There is only one rule: does this data need to live past this line? → `String`; just one
look → `Str`.

## 2. Reading the artefact: the naming contract

The generated C is readable and the rules are fixed
([language-spec §5](language-spec.en.md)):

| Artefact | Rule | Example |
| --- | --- | --- |
| vtable type | `<Trait>_vtbl` | `struct Greeter_vtbl` |
| interface-value type | `<Trait>_iface` | `struct Greeter_iface` (a `{ self, vt }` fat pointer) |
| vptr field in a struct | `__<lower-case trait>_vptr` | `__greeter_vptr` |
| method implementation | `<Struct>_<Trait>_<method>` | `Person_Greeter_greet` |
| vtable variable | `<Struct>_<Trait>_vtable` | `Person_Greeter_vtable` |
| implicit parameter | always `self`; the cast target in the body is always `_self` | — |

After expanding `hello.ct`, `p.greet();` becomes `p.__greeter_vptr->greet(&p);` — **every
method call is a vptr call**, with no type checking and no special cases. That is what "no
optimisation, readable artefact" means.

## 3. Method dispatch: what can be a receiver

The same `object.method()` rewrite covers several receiver shapes (see
[examples/03_receivers](../examples/03_receivers/receivers.ct),
[examples/04_rvalue](../examples/04_rvalue/rvalue.ct),
[examples/05_body_dispatch](../examples/05_body_dispatch/body_dispatch.ct)):

| Spelling | Generated |
| --- | --- |
| `p.greet();` | `p.__greeter_vptr->greet(&p);` |
| `q->greet();` (`q` is `Person *`) | `q->__greeter_vptr->greet(q);` |
| `ps[i].greet();` | compute the subscript first, then take the vptr |
| `slots[0]->greet();` (pointer-array element) | as above, the element is used as a pointer |
| `b.who->greet();` (field chain) | dereference level by level, then dispatch |
| `make_person("Ann", 30).greet();` | the receiver is evaluated **exactly once** and hoisted into a temporary |
| `self->lhs->emit();` / `o->m();` / `one.m();` inside an `impl` body | also goes through the vptr — recursive data structures rely on it |

`examples/05_body_dispatch` demonstrates the last row with an `Add`/`Num` tree: this is exactly
how the compiler itself walks the AST.

## 4. Multiple traits and object collaboration

One struct can `use` several traits, and the same trait can land on several structs with one
implementation each ([examples/02_market](../examples/02_market/market.ct)):

```ct
trait Purse { int balance(); int spend(int amount); void earn(int amount); }
trait Reporter { void report(); }

struct Trader { String name; int coins; } use Purse, Reporter;
struct Shop   { String name; int price; int units; int coins; } use Purse, Reporter;

impl Purse for Trader {
    int spend(int amount) {
        if (amount > self->coins) { return 0; }   /* 钱不够，拒绝 */
        self->coins -= amount;
        return amount;
    }
    ...
}

impl Purse for Shop {
    int spend(int amount) {
        printf("shop ");
        self->name.print();
        printf(" never spends %d\n", amount);
        return 0;                                 /* 店家永远不花钱 */
    }
    ...
}
```

Interaction between objects is written in ordinary C code:
`fruit.earn(alice.spend(fruit.price() * n))` — the return value flows between objects, and
every hop dispatches through its own vtable. The role of a trait here is to **constrain the
shape**, not to inherit.

## 5. Composition, arrays and heap objects

> **B-7 boundary (read first)**: the `Person *` / `malloc` shown in this section is the
> **struct-reference and lifetime** form (E4/E2 exceptions), not the everyday first choice.
> For single-object heap allocation prefer `Box<T>` + `new` from §17; keep the pointer
> spelling of §5 only when interfacing with C, or when the sample's subject is exactly the
> release point of `delete` / `own`.

A struct field may directly use a **pointer** to another struct; the compiler supplies the
vptr for arrays and heap objects ([language-spec §4.4 / §4.7](language-spec.en.md); the
snippets below reuse `Person` / `Greeter` from chapter 1):

```ct
struct Box { Person *who; };

Person p = { .name = "Tom" };               /* 声明处补 vptr */
Person ps[2];
ps[0].name = "Ann";                         /* 数组：逐元素写 vptr（循环变量固定 __ct_i） */
Person *q = malloc(sizeof(struct Person));  /* 堆对象：声明后自动写 vptr */
q->name = "Bob";
Box b = { .who = q };

p.greet();        /* hi Tom */
ps[0].greet();    /* hi Ann */
b.who->greet();   /* hi Bob */
delete q;
```

Three practical rules:

- **Arrays must** be `Type name[<n>];` — no initialiser, and the subscript must be a constant.
- **Heap objects** accept only the two initialiser forms `T *p = malloc(sizeof(struct T));` /
  `calloc(...)`; the vptr is filled in right after.
- **File-scope struct objects** get their vptr written before `main` by the compiler-generated
  constructor `__ct_init` (`__attribute__((constructor))`), so globals can dispatch directly.

## 6. trait as a type: interface polymorphism

Write the trait name as a type and you get an "interface value" — a fat pointer carrying its
own vtable pointer ([language-spec §4.8](language-spec.en.md)):

```ct
trait Node { void show(); }

struct Lit { int v; } use Node;
struct Add { Node lhs; Node rhs; } use Node;   /* 接口作为字段 */

impl Node for Lit {
    void show() { printf("%d", self->v); }
}

impl Node for Add {
    void show() {
        printf("(");
        self->lhs.show();                      /* 值字段派发：lhs.vt->show(lhs.self) */
        printf(" + ");
        self->rhs.show();
        printf(")");
    }
}

int main(void) {
    Lit one = { .v = 1 };
    Lit two = { .v = 2 };
    Add sum;
    sum.lhs = one;                             /* 语句赋值时自动装箱 */
    sum.rhs = two;
    sum.show();                                /* (1 + 2) */
    return 0;
}
```

The full runnable version is
[examples/06_iface_field](../examples/06_iface_field/iface_field.ct), which prints `(1 + 2)`.

Boxing rules:

| Spelling | Result |
| --- | --- |
| `Node n;` | The empty interface value `{0, 0}` — **dispatch crashes**, as in C |
| `Node n = p;` | Boxing: `(struct Node_iface){ &p, &Lit_Node_vtable }` |
| `Node n = q;` (`q` is `Lit *`) | `self` takes `q` itself, without `&` |
| `n = p;` | Box against the trait declared by `n` |
| `void f(Node n);` + `f(p);` | The argument is boxed against the trait in the signature |
| `Node n = f();` (returns an interface) | Use the returned fat pointer directly |

ct-ast also relaxes three L0 restrictions: interface **arrays**, interface **array fields**
and **boxing at the construction point** all work (see `test/cases/**` and
`docs/language-spec.md §4.8` for the item-by-item comparison).

### 6.1 Interface subscript: `s[k]` / `s[k] = v` (I2 / D-034, available since v1.2)

An interface value can also be subscripted, but this is a **method declared by a trait**, not a
new container protocol: write the method-level modifier `index` after the parameter list of a
trait method signature and before the `;` (for example `int get(int k) index;`; `index` is not
a reserved word and is still an ordinary identifier elsewhere), and that method becomes the
read version of "the interface value is subscriptable"; declare
`void set(int k, int v) index;` as well and `s[k] = v` works too. The read looks only at the
trait declaration and matches the key's static type literally (a string literal's static type
is a C string pointer, so a `Str` parameter does not match; bind the key to a `Str` variable
first), while the write requires `set` to return `void` with a matching key type; writing when
the trait declares no `index set` is a compile-time hard error, and there is no runtime branch
where "a read-only implementation is silently written". It adds no vtable slot and generates
the same C shape as explicit `s.get(k)` / `s.set(k, v)`; `x[k]` on a concrete struct still goes
through the inherent `impl` of §4.64, and the two do not fall back to each other — to use the
interface subscript, first box the value into an interface variable. Full sample in
[examples/71_iface_subscript](../examples/71_iface_subscript/prog.ct), details in
[language-spec §4.80](language-spec.en.md).

### 6.2 Constant-key folding: `p["x"]` → `p.x` (I1 / D-031, available since v1.2)

When a string-literal key in read position is exactly the field name of a **non-pointer user
struct value**, the compiler folds it into a field access during parsing; the artefact has the
same shape as a hand-written `p.x`, with no `get` call and no temporary
([examples/70_const_key_fold](../examples/70_const_key_fold/prog.ct)):

```ct
struct Point { int x; int y; }

int main(void)
{
    Point p;
    p.x = 7;
    p.y = 9;
    printf("%d %d\n", p["x"], p["y"]);   /* 7 9 */
    return 0;
}
```

- **Only read positions fold**: `p["x"] = v`, `p["x"] += v`, `p["x"]++` / `--` still follow
  the write rules of §4.64 and do not fold; `&p["x"]` is a read position and can fold to
  `&p.x`.
- **The key must hit the field literally**: a single string literal with no escape and no
  concatenation; variable keys, `'x'` character literals, nested keys `p["a"]["b"]`, arrays /
  slices / containers / interface values are all outside this section.
- **Priority**: field hit and no matching instance `get(char *)` on the type → fold; field and
  `get` both hit → compile-time ambiguity hard error (D031-1); no field hit but a `get` exists
  → fall back to the existing `get` resolution; neither → unknown-field hard error (D031-2).
- The rule is in [language-spec §4.79](language-spec.en.md#479-constant-key-folding-v1-ph-2-s8a-ct-ast-only);
  the decision is [D-031（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md).

I2 (interface subscript `s[k]` / `s[k] = v`) is a different mechanism, see §6.1; the
boundary between them is "struct field read" vs "the trait's `index` method slot", with an
item-by-item comparison in §4.79 / §4.80.

## 7. Modularity: namespace, import, pub, multiple files

One file is one unit, and `ct build` compiles several units into the same directory. The
three keywords have clear roles:

```ct
/* shapes.h.ct —— 文件名以 .h 结尾时，同时发布 shapes.h，供其它单元共享类型 */
pub trait Speak { void hi(); }
pub struct Dog { int n; } use Speak;
```

```ct
/* impl_dog.h.ct —— 承载 impl 的单元必须写成 .h.ct 才能被 import；
   impl 与它建的 vtable 都是 static，只在本单元可见 */
import shapes;
#include <stdio.h>

impl Speak for Dog {
    void hi() { printf("woof %d\n", self->n); }
}

static Dog g_dog = { .n = 7 };
pub struct Dog *dog_get(void);
struct Dog *dog_get(void) { return &g_dog; }
```

```ct
/* main.ct —— 只看得见类型和访问器，靠指针上的 vptr 派发 */
import shapes;
import impl_dog;

int main(void) { dog_get()->hi(); return 0; }
```

```sh
ct build -I . main.ct -o app        # 默认：生成的 C 放进 .ctbuild/，一步产出可执行文件 app
./app                               # woof 7（shapes.h.ct / impl_dog.h.ct / main.ct）
ct build --emit-c -I . main.ct -o build   # 只发 C：每单元 .c/.h，并打印建议的 cc 行
```

Key points:

- **Only `pub` exports**. A `pub` function / struct / trait goes into the `.h`; `impl` methods
  and vtables are always `static`.
- **A unit that carries an `impl` must be written as `.h.ct`**: `import x;` accepts `x.h.ct`
  or the mapping unit `x.m.ct`; a plain `.ct` publishes no interface and cannot be imported
  (writing `import impl_dog;` requires `impl_dog.h.ct` on disk; having both `x.h.ct` and
  `x.m.ct` under the same root reports an import ambiguity; for the full rules see
  `language-spec` §4.10).
- **Across units, only pointers + vptr travel**: vtable symbols do not leave the unit, and
  "passing an object out" is less trouble than "passing a type out".
- **`namespace a;` is a file-level declaration** (semicolon form); the block form
  `namespace A { … }` is rejected; a directory can also be mapped to a namespace with
  `--ns-root <dir>` (`src/hal/uart.h.ct` → `hal`).
- **Cross-namespace calls must be qualified**: `a::one()`, `Point::size(p)`; an unqualified
  call is legal only within the same namespace.
- **`import` supports aliases**: `import app::model::Point as Point;`.

These spellings are part of the daily regression in `test/modules/{split,ns_funcs,ns_qual,ns_dir}`.

## 8. Memory: Drop, delete, own, leak warnings

> **Everyday first choice**: use `Box<T>` + `new` from §17 for single-object heap allocation,
> and `.release()` to free; this section keeps `malloc` / `own T *` / `delete` because they are
> **the behaviour itself of the handle protocol and leak warnings** (the E2 lifetime
> exception), and also the escape hatch for C interop. Do not rewrite this section's samples
> as `Box` just to "remove pointers" — that would delete the release points being demonstrated.

Three freeing mechanisms, chosen by need (`test/modules/autodrop`, `test/modules/leak`). For
complete ownership, factory and pooling practice see [memory-guide](memory-guide.en.md)
(which records that the AutoDrop defect SH-33 was fixed in 0.16.0).

```ct
#include <stdio.h>
#include <stdlib.h>

struct Box { int n; } use Drop;

impl Drop for Box {
    void drop() { printf("drop %d\n", self->n); }
}

int main(void) {
    Box *p = malloc(sizeof(struct Box));
    p->n = 1;
    delete p;                     /* -> if (p) { Box_Drop_drop(p); free(p); p = 0; } */

    {
        own Box *b = malloc(sizeof(struct Box));
        b->n = 2;                 /* 作用域出口自动释放 */
    }

    Box *leak = malloc(sizeof(struct Box));
    leak->n = 3;
    return 0;                     /* 未释放：编译期告警 */
}
```

The output is `drop 1` immediately followed by `drop 2`, plus one warning:

```sh
$ ct leak.ct -o leak.c
leak.ct:20: warning: potential leak: 'leak' (Box*) allocated but never deleted
```

- **`delete p;`** frees immediately: if there is a `Drop`, call `drop()` first, then `free`,
  **and null the assignable argument** (`p = 0;`), so `p == 0` always holds afterwards and no
  manual clearing is needed; when the argument is not an lvalue (such as `delete get();`), it
  is freed without assignment.
- **`own T *p = malloc(...)`** hands over ownership: it is freed automatically at the closing
  `}` of the scope and before every `return`, in reverse declaration order; reassigning it or
  passing `p` out as an independent rvalue (`q = p;`, `return p;`) counts as a transfer of
  ownership and the backstop no longer applies. Constraints: it must be a **struct pointer**
  with `use Drop`, initialised by `malloc`/`calloc`; the `}` must be at the **start of a
  line**, while `return` has no positional requirement (an inline `if (c) return 1;` also gets
  the release injected inside the branch). That "start of line" requirement actually belongs
  only to the frozen L2 line-rewriting pipeline.
- **A leak is a warning, not an error**, in a fixed format:

```sh
$ ct leak.ct -o leak.c
leak.ct:20: warning: potential leak: 'leak' (Box*) allocated but never deleted

$ ct --diagnostics=json leak.ct -o leak.c    # 机器可读，写 stdout
```

Escape detection is **conservative** (better to miss a release than to release wrongly). To
silence it, really free; do not expect it to guess.

### 8.1 Block-level `defer`

`defer { … }` runs when the block exits, in LIFO order, covering normal fall-through,
`return`, `break` and `continue`; within the same block it runs before the automatic release
of `own`. It accepts only the block form and can be used only inside a function body.

```ct
int read_file(const char *path)
{
    FILE *f = fopen(path, "rb");
    if (!f) return -1;
    defer { fclose(f); }
    return parse(f);
}
```

`return expr` stores the value in a temporary before running the defer, so rewriting a local
inside the defer does not change the return value. A `goto` that jumps out of a block with a
defer is a hard error; `return` / `break` / `continue` / a nested defer inside a defer are
forbidden. A runnable sample is `examples/42_defer`.

## 9. `map` and bindings: binding a trait to an existing C library

> **C interop boundary (B-7)**: this whole section is the Ct↔C seam; `char *`, `->` and
> `#include` are part of the library / ABI, so do not rewrite signatures here to "remove
> pointers". For ordinary Ct style see §1–§8, §15–§23.

If you do not want to change a C library just to use it, use `map` to bind an **already
declared global instance** as a trait implementation. This is the official way to plug a fake
HAL into Ct ([test/bindings/mock-hal/uart.h.ct](../test/bindings/mock-hal/uart.h.ct)):

```ct
#include "mock_hal.h"          /* 直通，让你看见库的真实声明 */

trait Controller { int send(char *buf, int len); }

struct mock_uart { int fd; };  /* 镜像库里的布局 */
struct mock_uart uart1;        /* 必须是已声明的全局变量 */

map trait Controller for instance uart1 {
    send(buf, len) -> mock_uart_send(&uart1, buf, len);
}

pub int mock_hal_send(char *buf, int len) {
    Controller c;
    c = uart1;                 /* 用实例级 vtable 装箱：Uart 不必 use Controller */
    return c.send(buf, len);
}
```

The compiler emits a `<instance>_<Trait>_<method>` wrapper function and `<instance>_<Trait>_vtable` for
the instance, and `c.send(...)` dispatches through it. Hard constraints: the instance must be
a file-scope global; the binding must cover **every** method of the trait and bind **only
once**; the right side of `->` accepts only a restricted call subset (literals, visible names,
member paths rooted at the instance).

`map` is supported only in **ct-ast**; neither L0 nor L2 understands it. For a complete,
directly runnable example see
[examples/08_map_binding/](../examples/08_map_binding/map_binding.ct) (two instances, one
vtable each).

### 9.1 Zero-cost mapping: `.m.ct` and type hosts

When you need no object and want no wrapper, write the mapping into a **mapping unit** with the
`.m.ct` suffix. It carries only `#include` / `#define`, `pub trait` and `map`, and **produces
no `.c` / `.h` at all**; the directory containing the file must equal its `namespace`:

```ct
/* libc/libc.m.ct */
#include <stdlib.h>

namespace libc;

pub trait Env { char *get(char *name); }

map trait Env for namespace libc {
    get(name) -> getenv(name);
}
```

```ct
/* main.ct */
import libc::libc;

int main(void)
{
    char *home = libc::Env::get("HOME");
    ...
}
```

`ct build --emit-c main.ct -o out/` produces only `main.c` (no `libc.c`), and the call site is
replaced directly with `getenv(("HOME"))`; the prologue's `#include <stdlib.h>` has been
expanded into `main.c`, with no wrapper and no vtable. Type hosts work the same way:
`map trait CStr for type char *` makes `char a[] = "42"; a.to_int()` become `atoi((a))`
directly. Runnable examples are in `test/modules/map_unit{,_type,_cross}`.

### 9.2 Sibling shim: shapes a recipe cannot express

A recipe can express only **one top-level call**; macros, globals and calls needing conversion
cannot be written. Add a pair of same-directory, same-base C files `<base>.shim.h` /
`<base>.shim.c` to the mapping unit, put the adaptation inside, and bind the recipe to it:

**C comparison** (shim):

```c
/* posix/socket.shim.h —— 头文件式 shim，没有 .shim.c */
#include <errno.h>
#include <sys/socket.h>

static inline int ct_sock_pair(int *sv) { return socketpair(AF_UNIX, SOCK_STREAM, 0, sv); }
static inline int ct_sock_errno(void) { return errno; }
```

```ct
/* posix/socket.m.ct */
namespace posix;

pub trait Socket { int pair(int *sv); int err(); }

map trait Socket for namespace posix {
    pair(sv) -> ct_sock_pair(sv);
    err() -> ct_sock_errno();
}
```

The consumer's generated `.c` automatically carries `#include "socket.shim.h"`, and the `cc`
command line assembled by `ct build` automatically adds `-I <shim directory>` (and lists the
`.shim.c` as a source file when present). `posix::Socket::err()` therefore expands to
`ct_sock_errno()`. For a complete example see `test/bindings/posix-socket/`; changing the shim
rebuilds the consumer. A `.shim.c` without a matching `.shim.h` reports
`a shim source needs a matching .shim.h`. Ct also does not understand `enum` constants from C
headers (an all-caps spelling merely trips the macro heuristic and is not parsing), so wrap
them into functions in this same shim layer and bind those; for the rule and the symbol
categories see [language-spec §4.43](language-spec.en.md).

### 9.3 Raw block: `#ct-raw`

A third way to connect, besides mapping and shims: carry a piece of C **byte for byte** into the
generated `.c`. `#ct-raw` and `#ct-endraw` must each occupy a line and start in column 1; the
text inside the block is not lexed or parsed:

```ct
#ct-raw
#define TRIPLE(x) ((x) * 3)
static int raw_helper(int n) { return n + 1; }
#ct-endraw
```

The artefact writes one `#line` line after the block (restoring the source line number after
the block); `--no-line` removes only that anchor and leaves the block contents unchanged. A
block is capped at 65536 bytes (the formal cap `TEXT_LIMIT`, purely resource protection);
`.m.ct` still accepts only `#include` / `#define`; ct-ast's own source must not use the block.
Rules and diagnostics in
[language-spec §4.41](language-spec.en.md#441-raw-pass-through-ct-raw-phase-173-ct-ast-only).

## Core paradigm: start from a string → hide construction in a factory → object method chain

> **Position of this chapter (DOC-102)**: this is the complete walk-through of **C interop**,
> moved from the start of the tutorial to after §9; the opening now runs
> "installation → first program → trait/interface → `String` → ADT/`match` → generics →
> advanced/C interop". For everyday code read §1–§8, §15–§23 first; come back to this chapter
> only when interfacing with a C library, a shim or a mapping unit.

> **C interop boundary (B-7)**: the `char *` / `map trait` in this section and §9 is the
> **ABI of a C mapping unit** (the factory hangs on the mapped host), not ordinary Ct string
> style. Everyday code uses `String` / `Str` / `Vec` / `Map` / `Box` / slices / `ref`·`out`
> from §1–§8, §15–§23; the per-file rationale for the boundary is in
> [pointer-free-exemptions（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-exemptions.md).

Ct's main programming paradigm is one sentence with three fixed stages:

1. **The starting point is a string**, not a constructor.
2. **Create an object type defined by a trait through a factory**, not a struct; the struct is
   an implementation detail and does not appear in user code.
3. **Chain calls on the interface**, with configuration methods returning the same interface
   type.

These three stages, the decision between the two paths, and the current breakpoints are
explained in full exactly once in
[language-spec §4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths);
this section does not repeat them and only walks through samples according to it.

**Pick the tier first, then read the sample** (the criteria are the same as §4.10.1):

| Your object | Which tier | Sample in this tutorial |
| --- | --- | --- |
| Stateless, single implementation, caller does not need to face an interface | Lightweight: methods hang directly on a basic type and return the same type | [Minimal mechanism](#minimal-mechanism-lightweight-path-string-splitting) |
| Stateful, multiple implementations, caller faces an interface | Full: string → factory → trait object → interface chain | the HTTP walk-through below |

The lightweight path is not wrong; wrapping simple conversions in an interface is merely a
detour.

**Note**: the HTTP walk-through below shows the **target shape** of the full path. On v0.88.3
it still cannot run as written: stage 2 (string factory → trait object) is still constrained by
the cross-unit / boxing boundary of §4.10.1; stage 3 "hop by hop after an interface value is
stored in a variable" is runnable (SH-72 / SH-74), and a chain within one expression was
lifted by SH-110; cross-unit factory / boxing boundaries are still checked under §4.10.1. So
the runnable version [examples/47_chain_factory](../examples/47_chain_factory/src/main.ct) is
the **static host shape**: the host is a struct inside the mapping unit, invisible to user
code. First look at the call site:

```ct
//@ct-requires: ct-ast
import http::http;              /* 工厂与对象方法都由这个映射单元提供 */

#include <stdio.h>

int main(void)
{
    /* 1. 字符串起手：接收者还是 char *，method("GET") 是挂在 char * 上的工厂。 */
    /* 2. 从 .method("GET") 返回开始，接收者已经是请求对象；                   */
    /*    header()/timeout() 都按值返回对象本身，所以能继续链。                */
    int status = "https://api.example.com/users"
                     .method("GET")
                     .header("Accept", "application/json")
                     .timeout(3000)
                     .send()
                     .status();     /* 3. send() 返回响应对象；status() 在它上面收口 */

    /* 4. 同一条入口再走一次：工厂每次都产出一个新请求对象，链之间互不影响。 */
    char *body = "https://api.example.com/users"
                     .method("GET")
                     .header("Accept", "application/json")
                     .send()
                     .body();

    printf("%d %s\n", status, body);   /* 200 {"users":3} */
    return 0;
}
```

This code does not leak "how the request object is built" into the call site. The division of
labour across three receiver layers and three files is:

**Layer 1: `char *` carries only the factory.** The mapping in `http.m.ct` binds `method()` to
the C function `http_request_new()`:

```ct
pub type CRequest = struct HttpRequest;
pub type CResponse = struct HttpResponse;

pub trait HttpEntry {
    CRequest method(char *verb);
}

map trait HttpEntry for type char * {
    method(s, verb) -> http_request_new(s, verb);
}
```

**Layer 2: the request object's configuration methods all return the host itself.** `CRequest`
is the internal host alias (an implementation detail the call site cannot see); the return
type of `header()` / `timeout()` is exactly that, so after every hop the receiver is still the
same object type and the chain does not break:

```ct
pub trait RequestBuilder {
    CRequest header(char *name, char *value);
    CRequest timeout(int ms);
    CResponse send();
}

map trait RequestBuilder for type CRequest {
    header(r, name, value) -> http_request_header(r, name, value);
    timeout(r, ms)         -> http_request_timeout(r, ms);
    send(r)                -> http_request_send(r);
}
```

**Layer 3: `send()` switches to a response object.** Only the closing method hangs on the
response host:

```ct
pub trait ResponseView {
    int status();
    char *body();
}

map trait ResponseView for type CResponse {
    status(r) -> http_response_status(r);
    body(r)   -> http_response_body(r);
}
```

**Construction and stub live in `http.shim.h` (ordinary C).** The factory fills in the fields
at once; `send()` is the only place that will connect to curl in future and currently always
returns 200 + JSON:

**C comparison** (shim):

```c
struct HttpRequest { char *url; char *verb; char *accept; int timeout_ms; int headers; };
struct HttpResponse { int status; char *body; };

static inline struct HttpRequest http_request_new(const char *url, const char *verb)
{
    struct HttpRequest r;
    r.url = (char *)url;
    r.verb = (char *)verb;
    r.accept = "";
    r.timeout_ms = 0;
    r.headers = 0;
    return r;
}

/* stub：不发网络。接 curl 时把这里换成 curl_easy_perform。 */
static inline struct HttpResponse http_request_send(struct HttpRequest r)
{
    struct HttpResponse resp;
    if (r.timeout_ms < 0) {
        resp.status = 408;
        resp.body = "stub: timeout";
    } else {
        resp.status = 200;
        resp.body = "{\"users\":3}";
    }
    return resp;
}
```

The full shim and the other three functions are in
[examples/47_chain_factory/src/http/http.shim.h](../examples/47_chain_factory/src/http/http.shim.h).

The artefact is one nested C call, with no wrapper, vtable or interface value:

**C comparison** (artefact):

```c
int status = http_response_status((http_request_send((http_request_timeout(
    (http_request_header((http_request_new(("https://api.example.com/users"), ("GET"))),
                         ("Accept"), ("application/json"))), (3000))))));
```

Run it once:

```sh
ct build examples/47_chain_factory/src/main.ct -o /tmp/http47
/tmp/http47
# 200 {"users":3}
```

### Minimal mechanism (lightweight path: string splitting)

The request object above is stateful and must take the full path. If you are only applying a
few stateless transformations to a string, you need neither an object nor a vtable — hang the
methods directly on `char *`, have them return `char *`, and the chain holds (full program in
[examples/48_string_steps](../examples/48_string_steps/src/main.ct)):

```ct
import text::text;

int main(void)
{
    int n = "alpha,beta,gamma".split_once(',').split_once(',').len();
    char *last = "alpha,beta,gamma".split_once(',').split_once(',');
    printf("%s %d\n", last, n);   /* gamma 5 */
    return 0;
}
```

The mapping unit has only two tables, no state and no interface value:

```ct
pub trait TextSteps {
    char *split_once(char sep);
    int len();
}

map trait TextSteps for type char * {
    split_once(s, sep) -> text_split_once(s, sep);
    len(s)            -> text_len(s);
}
```

The artefact is likewise nested raw C calls, `char *` all the way in and `char *` all the way
out:

**C comparison** (artefact):

```c
int n = text_len((text_split_once((text_split_once(("alpha,beta,gamma"), (','))), (','))));
```

```sh
ct build examples/48_string_steps/src/main.ct -o /tmp/text48
/tmp/text48
# gamma 5
```

**What differs between the tiers**: this tier has no object, no multiple implementations and no
interface value; as soon as a string must carry state, have several implementations, or face
an interface at the call site, you must return to the full path. The criteria are in
[§4.10.1](language-spec.en.md#4101-chain-builder-paradigm-authoritative-definition-and-the-two-paths).

### Two common misreadings

**Misreading one: reading "an impl method cannot be a receiver" as "Ct does not support
chaining".** The correct reading is that **the two paths must be considered separately**. Every
hop of a type-host static mapping (this section) is a recipe substitution, the receiver may be
a literal, a variable, or the result of calling a function declared to Ct, and the chain can be
arbitrarily long; classic `impl` / inherent `impl` go through the dispatch path, and since
SH-110 a method result can also be materialised per hop and used as the next receiver
(evaluated once). So "chaining" holds on both paths; for the historical boundary see the
[measurement record（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/history/reports/chain-builder-paradigm/probe.md).

**Misreading two: reading "hang a factory on `char *`" as "add state to a string".** The
correct reading is that the `char *` host **carries only the factory**; it has no fields and
stores no state. State lives in the request object returned by the factory (internally a
struct, an implementation detail). `char *` also does not support `impl`
(`impl Trait for char *` reports `impl for undefined struct 'char'`); methods come only from an
imported `.m.ct` mapping unit, and without the import they do not exist — the call reports
`no method 'get' for type 'char *'`.

## 10. Builtin layer, the std package, and language-feature topics

`std` is a separate **ct-pkg package** (publisher `ct`, package name `std`, namespace still
`std::<mod>`); it is not released with this repository and is not inside the `ct` binary.
`ct get` writes it into the shared store and writes a v2 `ct.lock`, and `ct build` automatically
supplies the store's include root from the lock, so consumers no longer write `-I` by hand:

```sh
ct get --index <file> ct/std@0.20.0   # or ct get <git-url> / ct get ./local-checkout
ct build main.ct -o main
```

This build **has no built-in official pin table** and resolves no external package by name: the
bare name `std` and `ct/std` both give an explicit diagnostic that points at a git URL, a local
directory, or an explicit index; a named package must be written `<publisher>/<name>` with
`--index` / `CT_INDEX`. The output of `ct get` writes the source as `url@<package version>`,
with the tag listed separately; an old project's `std/std` lock only warns and is no longer
migrated automatically.

For the module list, entry `import`s and the full API entry see
[std-catalog](std-catalog.en.md); `Vec<T>` / `Map<K,V>` are compiler built-ins, not in the
package, and need no import. This section covers only `std` usage and traps, not the module
list again.

The namespace is always `std::<mod>`, and there is only one call shape: methods. Modules whose
hosts are existing C types (`str` / `fs` / `utf8`) use `<Trait>.m.ct` static mapping plus a
same-base `<Trait>.shim.h`; Ct's own types (`arena` / `test`) write `pub trait` +
`struct ... use Trait` + `impl` directly in `.h.ct`:

```ct
import std::test::Test;

int main(void)
{
    Test t;
    Test *tp = &t;
    char buf[32];

    tp->init();
    tp->check_eq_int("ct".len(), 2, "len");          // expands to ct_str_len("ct"); core needs no import
    tp->check_eq_int("a".concat("b", buf, 32), 0, "concat");
    return tp->report();
}
```

> **Strict C boundary**: this block imports `std`, and `std 0.20.0`'s `test` / `arena` units still
> contain `#include`. Packages default to strict, so a plain build reports
> `error: a strict C boundary forbids '#include'; use .m.ct or <base>.shim.h`; add
> `--c-boundary=allow` explicitly (or write `c-boundary = allow` in your own `ct.pkg`), for
> example `ct build main.ct -o main --c-boundary=allow`.

The package's `ns-root` after a local install is
`$CT_HOME/pkg/ct/std/<version>/<ns-root>/`. `std::vec` / `std::map` were removed in std 0.3.0;
containers now use the built-in `Vec` / `Map`. Entry points for the other modules are collected
in [std-catalog §2](std-catalog.en.md#2-the-std-package-modules).

Containers, arena and test share the same call shape but not the same mechanism: `Arena` /
`Test` use native OO, every struct carries `use ...Ops` and methods dispatch through the vtable;
`Vec` / `Map` are compiler built-in generic structs whose methods are called directly — no
vtable, no import. Both accept `p->method()` (for stack values and heap objects) and
`v.method()`; for native OO the compiler fills in the vptr at the declaration and passes `&v`,
but an object from `malloc` cannot call methods directly before it is assigned into an
initialised value (the vptr is garbage; segfaults measured), so everything below declares a
value before taking its address:

```ct
import std::arena::Arena;
import std::test::Test;

int main(void)
{
    Vec<int> v = {};
    Vec<int> *p = &v;
    p->push(1);
    int n = p->len();

    Map<String, int> m = {};
    Map<String, int> *mp = &m;
    Str key = "k";
    mp->put(key, 1);

    Arena a;
    Arena *ap = &a;
    ap->init(32);

    Test t;
    Test *tp = &t;
    tp->init();
    tp->check_eq_int(n, 1, "vec push");
    tp->check_eq_int(mp->has(key), 1, "map has");
    tp->report();

    v.release();
    m.release();
    a.free_all();
    return 0;
}
```

The old `VecInt` / `MapStrInt` names retired with the generic containers; a `Map` key cannot be
a borrowed `Str` (`Map<Str, int>` is a hard error, [spec §4.70](language-spec.en.md)) — use an
owning `String` to store a key, while `put` still takes a `Str`, so pass a literal or `as_str()`
directly. This block imports `std` too, so add `--c-boundary=allow` when building (see above).

The receivers of `str` / `fs` / `utf8` are `char *`, written with `.`; the receiver of `utf8`'s
`encode` is the output buffer:

```ct
char *path = "a.txt";
path.exists();
path.read(buf, 64);

char *s = "héllo";
int cps = s.count_codepoints();    // code points; s.len() counts bytes
buf.encode(233, 16);
```

A few points to remember:

- **`lowercase(out, cap)` / `uppercase(out, cap)` write a caller buffer**: the receiver is read
  only and the result is written to `out`; `cap` is the total size of `out` in bytes, including
  the trailing NUL. They return 0 on success and `-1` when it does not fit or a pointer is
  `NULL`. This is not an in-place transform, so `"abc".lowercase(buf, 16)` is safe on a literal,
  but `buf` must be writable.
- **`CharStr.len()` counts bytes, `Utf8Ops.count_codepoints()` counts code points**: `"é"` gives
  `len() == 2` and `count_codepoints() == 1`; the two names are not interchangeable.
- **Native OO's `use` appends a vptr to the struct**: `sizeof` grows by 8 and the member
  appears in the exported header (named like `__<trait>_vptr`); the in-file order
  must be `trait → struct(use) → impl`; an object from a bare `malloc` cannot call methods
  directly (the vptr is garbage; segfault exit 139 measured) — declare a value first.
- **Methods of a `use` struct cannot be inlined**: accessors such as `at()` / `len()` called
  directly get folded to 0 under `-O2`, while going through the vtable costs a fixed ~1 ns per
  call; the indirect-call overhead of the mechanism itself is ≈0 — only inlining is lost.
- **Method names on `char *` are globally shared**: if two visible traits declare a method with
  the same name, the call site reports
  `ambiguous type-host map for method 'x' on type 'char *'`; grep before adding one.
- **A header-only shim's implementation is copied per consumer** (`String.shim.h` is about 190
  lines / 5.5K), so set breakpoints in the consumer; an `.m.ct` prologue allows only
  `#include` / `#define`, so a mapping module cannot be compressed into a single file.

Three conventions: a buffer that is too small returns `-1` / `NULL` and never truncates
silently; **do not rely on `delete`** — every resource type has explicit `free()` / `reset()` /
`clear()`; `Map` has a fixed capacity, rejects new keys when full, and never rehashes
automatically. For details see the package's `std/README.md` (after `ct get` it lives at
`$CT_HOME/pkg/ct/std/<version>/<ns-root>/README.md`).

Each module's reference (full method set, parameters, return values, memory ownership, that
module's traps) is in the package at `std/<mod>/README.md`, path
`$CT_HOME/pkg/ct/std/<version>/<ns-root>/<mod>/README.md`; the package **no longer has a
separate `tutorial.md`**, and each module's usage examples have been folded into its README.
This document does not copy that content; for the index of modules and entry imports see
[std-catalog](std-catalog.en.md).

> **This chapter has two parts**: from 10.1 on, most sections are **language-feature topics**
> (closures, `loop`, `foreach`, generics, error exits, atomics, closure contracts, functors),
> not `std` APIs; if you only want the package itself, stop after this chapter's opening
> (before 10.1).

### 10.1 Closures: bringing context into a callback

The classic trouble with C callbacks is context: a function pointer carries code but cannot
carry local values such as `unit` or `limit`, so you either write global variables or hand-write
a `struct` plus a layer of `void *` casts. Phase 21's `=>` folds those two steps into the
language: the literal is created at the declaration, captures are copied by value into a
stack environment struct, and the two words `(fn, env)` travel together on a call.

The surface type is still a function pointer, the return type is given by the declaration on
the left (not inferred), parameters must carry types, and no parameters is written `()`; the
examples below contain one expression body and one block body (`mul` and `twice`).

Closures are really useful in container callback positions.
[examples/10_closure_pipeline/closure_pipeline.ct](../examples/10_closure_pipeline/closure_pipeline.ct)
is a complete, compilable and runnable example (file header comment omitted):

```ct
#include <stdio.h>

static int fold(int (*fn)(void *env, int acc, int x), void *env, int n)
{
    int acc = 0;

    loop(n) {
        acc = fn(env, acc, i + 1);
    }
    return acc;
}

int main(void)
{
    int factor = 3;
    int limit = 1;
    int (*mul)(int acc, int x) = (int acc, int x) => acc + x * factor;
    int (*cap)(int acc, int x) = (int acc, int x) => acc + x + limit;
    int (*twice)(int acc, int x) = (int acc, int x) => {
        int t = acc;

        loop(2) {
            t = t + x;
        }
        return t;
    };

    limit = 100;
    printf("mul %d\n", fold(mul, 3));
    printf("cap %d\n", fold(cap, 3));
    printf("twice %d\n", fold(twice, 3));
    printf("lit %d\n", fold((int acc, int x) => acc + x, 3));

    /* one closure per round: each snapshot keeps that round's `i` */
    loop(3) {
        int (*snap)(int x) = (int x) => x + i * 10;

        printf("snap %d\n", snap(1));
    }
    return 0;
}
```

```sh
ct build closure_pipeline.ct -o closure_pipeline && ./closure_pipeline
# mul 18
# cap 9
# twice 12
# lit 6
# snap 1
# snap 11
# snap 21
```

- **Capture by value, evaluated at the creation point**: when `cap` captures `limit` it is 1,
  and the later `limit = 100` cannot change the copy inside the closure, so the `cap` line is 9
  (the sum of `1+1`, `2+1`, `3+1`). To share writable state, capture a pointer and write back
  through `*p = …`.
- **Captured names are read-only**: writing a captured name in the body (`n = …`, `n++`, a
  compound assignment) reports
  `a captured variable cannot be reassigned inside a closure`; taking its address `&n` reports
  `the address of a captured variable cannot be taken inside a closure`.
- **Things that cannot be captured**: arrays
  (`a closure cannot capture the array 'a' (capture a pointer to it instead)`), `own` /
  `borrow` variables, and another closure. Globals, function names, type names and enum
  constants do not enter the env and are used by name directly.
- **A closure variable is a binding, not a value**: it can be called (`mul(...)`, `snap(1)`) or
  the whole binding pair can be handed to a `(fn, env)` parameter (`fold(mul, 3)`); it cannot
  be copied, reassigned, returned, used as a field or an array element. If you need another
  name, write the literal again in place (`fold((int acc, int x) => acc + x, 3)`).
- **Two argument spellings**: an inline literal fills the adjacent
  `ret (*fn)(void *env, …)` + `void *env` slots at once; an already declared binding counts as
  two items too. Both require the closure's parameter list to match the host tail parameter by
  parameter (count and type), otherwise
  `this closure's parameter N is '…', but the expected type is '…'`.
- **env does not outlive this call**: after a container receives `(fn, env)`, it may use it only
  during this call and must not store it in a field, a global or a return. Storing it is E8
  (below).

**Closures in static-mapping calls (Phase 25)**

The static mapping of `.m.ct` (see §9.1) accepts closures under the same rules as ordinary
calls: as long as the host method's parameter pair is `ret (*fn)(void *env, …)` + `void *env`,
`a.each(...)` accepts a closure directly, with arity counting two items.

```ct
int base = 10;
int a[4] = { 1, 2, 3, 4 };

a.each(4, (int x) => { printf("%d\n", x + base); });   /* 11 12 13 14 */
```

The artefact is a raw C call, with the closure laid down under the same `(fn, env)` ABI:

**C comparison** (artefact):

```c
ct_each_int(a, 4, __ct_cl_tramp_0, &(struct __ct_cl_env_0){ .base = base });
```

The recipe must reference both the `fn` and the `env` of this argument exactly once: referencing
one twice, only half, or neither, or putting the closure at the end of `...`, are all
compile-time hard errors. The environment is still a stack compound literal, and the shim must
consume it synchronously within this call (same "env does not outlive this call" as above).

**Tier ①: when the context must outlive the stack frame**

A closure's environment lives on the stack of the declaring scope and is gone once the scope
ends, so three scenarios do not work: the C API has no `void *` environment slot (the `qsort`
comparator has only two `const void *`); the callback must be saved for a later call (event
tables, timers, container fields); the callback must cross a unit into `.h.ct` (headers carry
only ordinary function pointers).

In those cases fall back to tier ①: a `struct` holds the state, a `trait` describes the
callback shape, and a two-line adapter satisfies `(void *self, …)`.
[examples/09_callback](../examples/09_callback/callback.ct) is the template — `Adder` is the
state, `IntOp` is the callback shape, `adder_call` is the adapter, and the container accepts
only `(fn, env)`. ct-pkg collects common signatures into the `Callable` family; this repository
does not build it in.

**What the compiler cannot see**

- **E8**: the `env` is handed to an opaque receiver as `void *` and stored there. The compiler
  does not track where pointers go and will not stop it.
- **E9**: a `goto` jumps across a closure declaration into its scope, and the env is
  uninitialised on the path taken; the compiler performs no dominance analysis.

**Diagnostic cheat sheet**

| Spelling | Error |
| --- | --- |
| `f = g;` or `f2 = f;` after declaration | `this closure is a binding, not a value (inline it or use a struct + trait)` |
| `return f;` | `a closure cannot escape through 'return'` |
| storing in a field / array element | `a closure cannot be stored in a field, an element or a container` |
| passing to a position that is not `(fn, env)` | `a closure argument must fill a '(fn, env)' parameter pair` |
| initialiser of a global / `pub` global | `a closure cannot be stored in '<name>' (its scope outlives the closure)` |

For the full rules see [language-spec §4.44](language-spec.en.md).

### 10.2 `loop(n)`: count only

When you just need "run n times", stop writing `for (int i = 0; i < n; i++)`.
`loop(n) { … }` expands to exactly that native `for`:

**C comparison** (`loop(n)` expansion): the expansion and its bounds follow
[language-spec §4.45](language-spec.en.md#445-loopn-counting-loop-phase-22-ct-ast-only); the block is not duplicated here.

- **`i` starts at 0 and goes to `n-1`, and is an ordinary writable `int`**: the body can read
  and change it (`i++`, `i = i + 1`), and `break` / `continue` / `return` behave exactly as in
  a hand-written `for`. `loop(0)` and `loop(-2)` are both zero rounds and do not error.
- **`i` is invisible after the loop**: writing `i` after `loop(3) { … }` is an undeclared
  identifier. To keep a result, accumulate into a variable outside the loop (`calls` in the
  example below).
- **The count is evaluated once**: the expression is bound to a private temporary
  `__ct_loop_n_K` and the condition reads the temporary. `loop(count())` calls `count` exactly
  once no matter how many rounds.
- **`loop` is a contextual keyword**: `int loop = 3;`, the label `loop:`, `goto loop;` and
  `x = loop + 1;` remain ordinary identifiers; it is sugar only when statement position is
  immediately followed by `(`.

**Nesting and shadowing**: when an inner `loop` shadows the outer implicit `i`, compile mode
prints `warning: loop shadows the outer 'i'; use a native for to name the inner counter`; the
same code is recorded as a `loop_shadow` error under `ct check`. Hand-writing `int i` or a
native `for` in the body is ordinary C shadowing and is not diagnosed. If you really need two
counters, write a native `for (i = 0, j = n; …)`.

**`own` and early exit**: an `own` variable is released at the block end, before `break` and
before `continue`, so both a normal round and an early exit release it; native `for` / `while`
behave the same. (`goto` jumping out by layers is still a v1 exception, see §4.9.) In the
regression suite `test/ast/loop_own_drop` covers the normal block end, and
`examples/tour/15_memory/drop_loop_break` covers `break` / `continue`.

**When to fall back to a native `for`**

- the counter is still needed after the loop;
- you need a step, a reverse direction, or two counters;
- you need a non-`int` counter (`size_t`) or a range beyond `INT_MAX`;
- the body has a `goto` that jumps out by layers while holding an `own` resource (see above;
  `break` / `continue` already release correctly).

[examples/11_loop_semantics](../examples/11_loop_semantics/loop_semantics.ct) covers these
behaviours and the range form of 10.3 in one file (original `main`):

```ct
int main(void)
{
    /* the implicit counter starts at 0 and stops before the count */
    loop(3) {
        printf("count %d\n", i);
    }
    /* zero rounds are not a diagnostic */
    loop(0) {
        printf("never\n");
    }
    /* the count expression runs once, however many rounds follow */
    loop(count()) {
        printf("once %d\n", i);
    }
    printf("calls %d\n", calls);

    /* half-open [2, 5): the lower bound is evaluated first, once each */
    loop(lo()..hi()) {
        printf("range %d\n", i);
    }
    /* an empty range is silent */
    loop(4..2) {
        printf("never\n");
    }
    /* `loop(0..b)` folds to `loop(b)` and prints the same thing */
    loop(0..3) {
        printf("zero %d\n", i);
    }

    /* break / continue / writing `i` work exactly as in a native for */
    loop(5) {
        if (i == 2) {
            continue;
        }
        if (i == 4) {
            break;
        }
        printf("skip %d\n", i);
    }
    loop(3) {
        printf("write %d\n", i);
        i = i + 1;
    }
    return 0;
}
```

```sh
ct build loop_semantics.ct -o loop_semantics && ./loop_semantics
# count 0
# count 1
# count 2
# once 0
# once 1
# once 2
# calls 1
# eval lo
# eval hi
# range 2
# range 3
# range 4
# zero 0
# zero 1
# zero 2
# skip 0
# skip 1
# skip 3
# write 0
# write 2
```

(`calls 1` proves `count()` is called only once; `skip` lacks 2 and 4, the result of
`continue` and `break`; `write` prints only 0 and 2, because the body increases `i` and skips
the next round.)

**Syntax hard errors**: `loop()` → `loop needs a count expression`;
`loop(3) printf("x");` → `loop body must be a block`; `loop(3, x)` →
`loop takes exactly one count; use a native for to name the counter`. A statically decidable
non-integer count (such as `double`) is one
`warning: type mismatch: 'loop' count must be an integer (got 'double'); the value is converted to int`
in compile mode, becomes `error:` under `ct check`, and is still converted to `int` at runtime
by C rules. Details in [language-spec §4.45](language-spec.en.md).

### 10.3 `loop(a..b)`: count from a to b-1

When the start is not 0, write the range in the parentheses: `loop(2..5)` is
`for (int i = 2; i < 5; i++)`, half-open. The expansion is exactly:

**C comparison** (`loop(a..b)` expansion): the expansion follows
[language-spec §4.46](language-spec.en.md#446-loopab-half-open-range-loop-phase-23-ct-ast-only); the block is not duplicated here.

- **Half-open interval `[a, b)`**: `i` starts at `a` and goes to `b-1`. `b <= a` is zero
  rounds, with no error and no warning; there is no reverse, no step and no closed interval.
- **Both bounds are evaluated once, `a` before `b`**: both assignments are written into the
  **same** initialiser of `i`, ordered by the comma operator (C99 §6.5.17), with the upper
  bound stored in a private temporary `__ct_loop_hi_K`. This does not rely on the order of
  initialisers of multiple declarators in one declaration — C99 §6.7.8 does not specify that
  order. The `eval lo` before `eval hi`, once each, in the 10.2 example is exactly this rule.
- **`i` is identical to `loop(n)`**: scope, `break` / `continue` / `return`, `i--` / `++i`, and
  capture by value in closures (one snapshot per round) are all unchanged. `own` release also
  hangs at the block end: a normal round releases it, while `break` / `continue` skip the block
  end and therefore the release (see the 10.2 note; native loops behave the same).
- **`loop(0..b)` is the same as `loop(b)`**: the literal lower bound `0` is folded during
  parsing, and the artefact is byte-identical. The folding is purely syntactic: `0L..b` and
  `0x0..b` also fold, while `-0..b` and `0+0..b` do not (semantically equivalent, but no
  constant folding).
- **`..` is a single token**: `2..8` is not split into the floating literals `2.` and `.8`, and
  `...` remains three dots.
- **Bounds must be integers**: pointers, arrays, `struct` / `union` values and function
  pointers are the hard error `a loop bound must be an integer (got 'int *')` (an array
  variable gives `(got the array 'a')`); `loop(..b)` / `loop(a..)` report
  `a loop range needs both bounds`; `loop(1..2..3)` is a syntax error. Statically decidable
  non-integer scalars such as `float` / `double` / `void` still only warn (once per bound) and
  are converted to `int` at runtime by C rules.
- **Bounds are stored in `int`**: both `i` and the temporaries are `int`; `size_t` / `long`
  bounds beyond `INT_MAX` are truncated by C's conversion rules. For very large counts write a
  native `for`.

**Combining with closures**: a closure in the body captures `i` by value, one snapshot per
round. [examples/12_closure_in_loop](../examples/12_closure_in_loop/closure_in_loop.ct) puts
three things together — the container iterates with `loop(from..to)`, `shift` is created before
`bias = 1000` (so it still captures 7), and a fresh `scale` per round pins that round's `i`
(original):

```ct
#include <stdio.h>

static int map_sum(int *xs, int from, int to, int (*fn)(void *env, int x), void *env)
{
    int sum = 0;

    loop(from..to) {
        sum = sum + fn(env, xs[i]);
    }
    return sum;
}

int main(void)
{
    int xs[5];
    int bias = 7;
    int (*shift)(int x) = (int x) => x + bias;

    loop(5) {
        xs[i] = i * i;
    }
    /* `shift` was built above: it still holds 7, not 1000 */
    bias = 1000;

    printf("shift %d\n", map_sum(xs, 1, 4, shift));

    /* a fresh closure per round, each one pinning its own `i` */
    loop(2..4) {
        int (*scale)(int x) = (int x) => x * i;

        printf("round %d %d\n", i, map_sum(xs, 0, 2, scale));
    }
    return 0;
}
```

```sh
ct build closure_in_loop.ct -o closure_in_loop && ./closure_in_loop
# shift 35
# round 2 2
# round 3 3
```

(`shift` is the sum of adding 7 to each of `xs[1..4)`, i.e. 1, 4 and 9; `scale` in `round`
multiplies `xs[0..2)`, i.e. 0 and 1, by that round's `i`.)

Details and diagnostics in [language-spec §4.46](language-spec.en.md).

### 10.4 `0..n($)`: write the table directly into the source

Some tables are naturally computed from an index. `0..n(<expression>)` keeps the source in the
shape of a formula while the compiler expands it for you:

```ct
#include <stdio.h>

static const int sq[] = 0..11($ * $);

int main(void)
{
    printf("%d %d %d\n", sq[0], sq[3], sq[10]);
    return 0;
}
```

```sh
ct build table.ct -o table && ./table
# 0 9 100
```

`$` is the **index**, not a variable: it runs from `0` to `10` (half-open), and the artefact is
a brace list of the same length with `$` replaced by the corresponding constant:

**C comparison** (`0..n($)` expansion):

```c
static const int sq[] = { (((int)0) * ((int)0)), (((int)1) * ((int)1)), …, (((int)10) * ((int)10)) };
```

- **No loop, no temporaries**: the artefact is an initialiser list, so it can be written on a
  file-scope `static const` (and also inside a function).
- **Bounds accept only literals**: `0..n($)` is a compile error
  (`a range bound must be an integer literal (got 'n')`). This ensures `0..13(` is never read
  as a function call.
- **`$` is invalid outside this initialiser**: `int x = $;` is a syntax error, and `int a[$];`,
  `&$`, `$++` each have their own diagnostic and never degrade into "undeclared variable".
- **Do not put side effects in the element expression**: C does not guarantee the evaluation
  order of the initialisers in the list.

Details and diagnostics in [language-spec §4.47](language-spec.en.md).

### 10.5 Generic functions: one source, many types

`T id<T>(T x)` declares a template with a single type parameter; at the call site
`id<int>(42)` specifies the concrete type, and the compiler emits one `static` C function per
concrete type:

```ct
#include <stdio.h>

T id<T>(T x)
{
    return x;
}

int main(void)
{
    int a = id<int>(42);
    char *p = id<char *>("hi");
    printf("%d %s\n", a, p);
    return 0;
}
```

```sh
ct build gen.ct -o gen && ./gen
# 42 hi
```

- **Explicit instantiation**: `id(42)` is a compile error
  (`generic function 'id' needs a type argument`); there is no type inference.
- **The template does not become a C symbol**: the artefact contains only the two `static`
  functions `id__ct1` and `id__ct2`; the template itself is not emitted.
- **Functions only**: generic structs, traits, constraints, multiple type parameters, `pub`
  generics, and recursive / nested generic calls are unsupported, each with its own error at
  the source.
- **One copy per type**: the same `(template, type)` reuses one instance across call sites.
- **Type parameters really substitute in type positions**: parameter / return / local
  declarations, `(T)`, `sizeof(T)`, `_Alignof(T)`, `offsetof(T, field)` and `va_arg(ap, T)` are
  all replaced by the concrete type and no `T` remains in the artefact; `_Generic` selection
  bodies pass through unchanged, so writing `_Generic(..., T: ...)` inside a template body is a
  hard error instead of emitting an undeclared name.

Details and diagnostics in [language-spec §4.48](language-spec.en.md).

### 10.6 `foreach`: iterate an array without an index

When iterating a one-dimensional array you need not maintain an index yourself.
`foreach (array) { … item … }` gives you the current element `item` directly inside the block:

```ct
#include <stdio.h>

struct Point {
    int x;
    int y;
};

int main(void)
{
    int nums[] = {3, 1, 4, 1, 5};
    struct Point pts[2] = {{1, 2}, {3, 4}};
    int total = 0;
    int sx = 0;

    foreach (nums) {
        if (item == 1) continue;
        total = total + item;
    }
    foreach (pts) {
        sx = sx + item.x;
    }
    printf("%d %d\n", total, sx);
    return 0;
}
```

```sh
ct build walk.ct -o walk && ./walk
# 12 4
```

- **The expansion is an ordinary `for`**: the length `sizeof(x) / sizeof((x)[0])` is read once
  before the loop, and `item` is a by-value copy of the element; the artefact has no runtime
  object, and `break` / `continue` / `return` match a hand-written loop.
- **Only one-dimensional array variables are accepted**: bare pointers, multidimensional arrays,
  array parameters and array members are hard errors (if the length is unknown, it is not
  guessed), and interface-value elements are not copied either.
- **`item` is visible only inside the block**; referring to it outside is an undeclared
  identifier; when a nested `foreach` shadows the outer `item`, compile mode warns and
  `ct check` treats it as an error.
- **`foreach` is a contextual keyword**: `int foreach = 3;`, the label `foreach:`, and
  `goto foreach;` all work as usual.

The container protocol (`len()` + `get(int)`) and explicit binding names are not in this
phase; details and diagnostics in [language-spec §4.49](language-spec.en.md).

### 10.7 Constrained generics: let a generic know whom to call

A generic function knows nothing about `T`, so it cannot even call `a.cmp(&b)`. Add a trait
constraint to the type parameter and the template body can call that trait's methods; each
concrete struct gets its own instance, lowered to raw C calls:

```ct
#include <stdio.h>

trait Compare {
    int cmp(void *other);
}

struct Num {
    int v;
} use Compare;

impl Compare for Num {
    int cmp(void *other)
    {
        struct Num *o = (struct Num *)other;
        return self->v - o->v;
    }
}

T max2<T: Compare>(T a, T b)
{
    if (a.cmp(&b) > 0) {
        return a;
    }
    return b;
}

int main(void)
{
    struct Num p;
    struct Num q;

    p.v = 3;
    q.v = 7;
    printf("%d\n", max2<struct Num>(p, q).v);
    return 0;
}
```

```sh
ct build max2.ct -o max2 && ./max2
# 7
```

- **Syntax**: `T name<T: Trait>(…)`, with a single type parameter, a single constraint and
  explicit instantiation; `T: A + B` is an immediate error.
- **What the constraint answers**: `x.m(…)` / `p->m(…)` / `arr[i].m(…)` in the template body
  (including trait default methods) resolve against the constraint's method table, and
  arguments are checked against that signature; a method absent from the constraint errors
  during parsing and never leaks to C.
- **Instantiation must satisfy the constraint**: the type argument must be a struct (or a
  pointer to a struct) with `use Trait` or `impl Trait for S`; otherwise L28-5 / L28-6 at the
  call site. An `impl` written after the call site also counts.
- **Lowering is a raw call**: `Num_Compare_vtable.cmp(&a, (&b))`, with no read of
  `__compare_vptr`, no boxing and no struct layout change; across units the generated header of
  the dependent unit gains only one `extern struct Compare_vtbl …` line.
- **`char *` cannot satisfy a constraint directly** (`impl` works only on structs): when you
  need string comparison, wrap the pointer in a struct; a complete example is
  `examples/21_generic_bound`.

Details in [language-spec §4.50](language-spec.en.md).

### 10.8 Generic structs, `Vec` / `Map` and container `foreach`

`struct Name<T, U>` defines a template: every combination of type arguments yields an
independent C struct, with `T` substituted in place in the fields. `impl<T> Name<Args>` adds
methods to those instances, dispatched statically at the call site, with no vtable.
`Vec` / `Map` are built-ins and need no `import`:

```ct
#include <stdio.h>

struct Stack<T> {
    T items[8];
    int n;
}

impl<T> Stack<T> {
    int push(T v)
    {
        if (self->n >= 8) return 0;
        self->items[self->n] = v;
        self->n = self->n + 1;
        return 1;
    }
}

int main(void)
{
    Vec<int> v;
    Map<String, int> ages;
    Stack<int> st;

    v.h = 0;
    v.data = 0;
    v.push(10);
    v.push(20);
    foreach (v) {
        printf("[%d] %d\n", i, item);
    }

    ages.h = 0;
    ages.entries = 0;
    Str bo = "bo";
    Str amy = "amy";
    ages.put(bo, 31);
    ages.put(amy, 24);
    foreach (ages) {
        item.key.print();
        printf("=%d\n", item.value);
    }

    st.n = 0;
    st.push(7);
    printf("%d\n", st.items[0]);

    v.release();
    ages.release();
    return 0;
}
```

- **`foreach` bindings**: arrays and `Vec` provide both `item` (a value copy) and a read-only
  `i`; `Map` provides only `item`, which is an entry, read as `item.key` / `item.value`.
  Writing `i`, redeclaring `item`/`i`, or using `i` inside a `Map` body are all hard errors.
- **`Map` order**: insertion order; a duplicate key changes the value in place; `remove` shifts
  the following entries left.
- **Reference counting**: `Vec` / `Map` are handles sharing a `ct_buf`; `retain` adds one,
  `release` subtracts one and returns the remaining count, freeing at zero; after `release` the
  handle is invalid, and releasing the same handle again `abort`s (even if a sibling handle
  produced by `retain` still holds the shared buffer).
- **Constructing a `Vec` from a range**: `Vec<int> v = 4..8 { $ * $ };` uses the same spelling
  as an array's `0..3($)`, and `$` is still the element index. The artefact is a compound
  literal handed to `Vec<T>::from`, so it is semantically equivalent to
  `Vec<int> v = Vec<int>::from((int[4]){ 16, 25, 36, 49 }, 4);` — static entries can be called
  directly, and `static Ret name(params)` inside an `impl` is exactly such a method without
  `self`.
- **Type positions**: `>>` is split automatically (`Box<Box<int>>` is legal); an instance may
  have at most two levels of parameters and nesting at most four.
- Known limitations: inherent methods check only arity, not argument types; `v[i]` / `m["k"]`
  and the `Map` literal `{ "k": 1 }` are not supported yet (each errors at compile time:
  `a Vec is not subscriptable: use get(i) / set(i, v)`,
  `a Map is not subscriptable: use get(key)`,
  `a Map cannot be initialized from a brace list`). The built-in layer loads automatically on
  both `ct compile` and `ct build`, needing no `import` / `-I`; an old project that still has
  `import std::vec` collides with the built-in name
  (`'Vec' is a built-in type and cannot be redeclared`) and must upgrade the `std` package or
  remove that import.
- A `Map` key accepts only `int` / `long` / `char *` / `Str`; other types are hard errors at the
  type argument (L29-8 / L47-1). A `Str` key is compared by `len` + bytes, deep-copied on
  `put`, and safe with embedded `\0`; the `Str` keys exposed by `foreach` are borrows and must
  not be `release`d.
- Complete samples: [22_foreach_map](../examples/22_foreach_map/foreach_map.ct),
  [23_generic_stack](../examples/23_generic_stack/generic_stack.ct),
  [24_vec_ops](../examples/24_vec_ops/vec_ops.ct),
  [25_wordcount](../examples/25_wordcount/wordcount.ct),
  [26_range_vec](../examples/26_range_vec/range_vec.ct),
  [27_map_keys](../examples/27_map_keys/map_keys.ct).

Details in [language-spec §4.51](language-spec.en.md).

### 10.9 Container expressiveness: interface values, nesting, literals and borrowing (Phase 31)

Phase 31 makes containers ordinary element/value types and defines the whole ownership protocol
around handles:

```ct
Vec<Vec<int>> rows = {};
Vec<int> row = {1, 2};
rows.push(row);

/* 字面量键的常量表用 C 字符串键：不复制、零分配（普通词表用 Map<String, V>） */
Map<char *, int> counts = {"a": 1, "b": 2};
counts.put("c", 3);
int n = rows[0].len();      /* v[i] / m[k] 只读，等价于 get */
int first = counts["a"];
```

- **Elements**: interface values (`Vec<Show>`) and containers (`Vec<Vec<int>>`) can both be
  elements; an interface element is a **non-owning** copy and the container does not close the
  object out; an interface pointer (`Vec<Show *>`) is the hard error L31-1.
- **Handle layout (H-A)**: the handle has only one `h` pointer, and `ct_buf` holds `refs` /
  `len` / `cap` / `data`, so a sibling handle produced by `retain` never points at old storage
  because the other side grew.
- **Borrow views**: `get` / `entry` / `foreach item` are all borrows and own nothing; releasing
  a borrow reports
  `cannot release a borrowed container view; call retain() first`. Borrows propagate through
  copy initialisation/assignment; `pop` hands over ownership and releasing its result is legal.
- **Invalidation**: using an old view after `put` / `remove` / `clear` / `release` on the
  container in the same block reports
  `a borrowed view is invalidated by a later mutation…`; mutating the container being iterated
  inside a `foreach` body reports `cannot mutate the container being iterated…`.
- **Subscript sugar**: `v[i]` / `m[k]` are read-only; assignment, compound assignment,
  increment, taking the address and member assignment are all L31-3/4/5 — use `set` / `put` to
  write.
- **Brace initialisers**: `Vec<T> v = {…}` and `Map<K, V> m = {k: v, …}` are available only in
  local declarations; an empty `{}` gives a non-empty header; a duplicate key is the
  compile-time hard error `duplicate key` (L31-16), while a duplicate key at runtime overwrites
  in place.
- **Allocation order**: a header failure always `abort`s (an unreleasable handle never
  escapes); a growth failure `return 0`s / returns a partial table before retain; the `from`
  failure path does not `free`.
- Complete samples: [33_vec_brace_init](../examples/33_vec_brace_init),
  [34_map_literal](../examples/34_map_literal).

Details in [language-spec §4.53](language-spec.en.md).

### 10.10 Bounded generic structs and nested impl patterns (Phase 33)

A `struct` type parameter may carry one trait bound, and template instances are validated in
the unit that creates them; the `impl` method body inherits the bound by position, the template
body may call bound methods directly, and dispatch remains compile-time static:

```ct
trait Show { int show(); }
struct Circle { int r; } use Show;

struct Box<T: Show> { T value; }

impl<T> Box<T> {
    int reveal() { return self->value.show(); }
}

int main(void)
{
    Box<Circle> b;
    b.value.r = 7;
    printf("%d\n", b.reveal());   /* Box_Circle_reveal → Circle_Show_vtable.show */
    return 0;
}
```

- **A bound is not boxing**: `Box<Circle>` stores `Circle` inline and `show()` lowers to
  `Circle_Show_vtable.show(&b.value)`, adding no vptr and changing no layout; at instantiation,
  if the argument has neither `use Show` nor `impl Show for <argument>`, the instance reports
  `instance argument '…' does not satisfy the bound 'Show'`.
- **One bound per parameter**: `T: A + B` and repeating a bound on the impl are hard errors
  (L33-3 / L33-2).
- **Bound visibility**: a consumer unit that cannot see the bound trait reports L33-6 instead
  of dragging it to link time; a declaration without instantiation still compiles.
- **Nested patterns**: `impl<T> Box<Box<T>>` and `impl<T> Pair<int, Box<T>>` match structurally,
  and `Box<Box<Circle>>` dispatches to the outer method; a bare `T` in a pattern is not
  registered as a fake instance. depth = number of `Box`es − 1; above 4 (that is, 6 `Box`es) reports
  L33-4, and shapes such as `_` / `T[2]` / `T *` / function pointers report L33-5.
- **Across units**: when the element and the container template are not in the same unit, the
  consumer unit emits its own private `static` element helpers and instance method copies, and
  the `.h` has only types — `Vec<Point>` / `Vec<Show>` need no element move into the same unit.
- Generic traits and supertraits are provided by Phase 35. Complete samples:
  [36_bounded_struct](../examples/36_bounded_struct),
  [37_nested_pattern](../examples/37_nested_pattern).

Details in [language-spec §4.54](language-spec.en.md).

### 10.11 Ecosystem reuse: `pub` generics, cross-unit inherent methods and `Option`/`Result` (Phase 34)

A library unit's `pub` generic function keeps the template body in the `.h.ct`, and consumers
emit their own `static` instance on demand; a non-generic struct can also gain inherent methods
with `impl Name { … }`, defined once by the owner and taken as a prototype by consumers:

```ct
/* eco.h.ct */
pub struct Counter { int n; }

impl Counter {
    static Counter make(int n) { Counter c; c.n = n; return c; }
    void bump() { self.n = self.n + 1; }
    int get() { return self.n; }
}

pub T twice<T>(T x) { return x + x; }
```

```ct
/* main.ct */
#include <stdio.h>
import eco;

int main(void)
{
    Counter c = Counter::make(3);
    c.bump();
    Option<int> some = { 1, c.get() };
    Result<int, char *> ok = { 1, twice<int>(2), 0 };
    printf("%d %d\n", some.unwrap(), ok.unwrap());
    some.release();
    ok.release();
    return 0;
}
```

- **Static calls are spelled `::`** (v1.5.0): `Counter::make(3)` is the non-generic form,
  generics write `Vec<int>::from(...)`, and namespaced calls write `ns::Type::name(...)`. The old
  dot spellings (ending in `.name(`) are hard errors, each with its own migration message.
- **`Option` / `Result` are library code**: `lib/core/Option.h.ct` and `Result.h.ct` are
  ordinary generic structs needing no `import`; `{ 1, v }` means a value and `{ 0 }` means
  empty, and `Result` is `{ 1, v, 0 }` / `{ 0, 0, e }`.
- **Access**: `unwrap_or` supplies a default, `unwrap` `abort`s on the empty / error side;
  `set` / `clear` (for `Result`, `set_ok` / `set_err`) change the tag in place.
- **Instance ownership**: when `Point` is in the consumer unit, the layout and methods of
  `Option<Point>` are emitted in the consumer, and the library header keeps only a forward
  declaration.
- **Boundaries**: payloads are copied by value and `release` is a no-op; `?`, pattern matching
  and automatic payload release belong to later phases.

Complete sample: [38_ecosystem_reuse](../examples/38_ecosystem_reuse). Details in
[language-spec §4.51](language-spec.en.md).

### 10.12 Generic traits: `trait Iter<T>` and `Iter<int>` (Phase 35)

A trait can also carry type parameters: after declaring `trait Iter<T>`, `Iter<int>` is an
independent trait instance with its own vtable and iface struct;
`impl Iter<int> for Range` fills its method slots, and interface values dispatch as usual:

```ct
trait Iter<T> {
    T next(void);
}

struct Range {
    int cur;
} use Iter<int>;

impl Iter<int> for Range {
    int next(void) { return self->cur; }
}

int main(void)
{
    Range r = { .cur = 3 };
    Iter<int> it = r;
    printf("%d %d\n", r.next(), it.next());   /* 3 3 */
    return 0;
}
```

- **Naming**: the instance name is `Iter_int` and the artefacts follow —
  `Iter_int_vtbl` / `Iter_int_iface` / `__iter_int_vptr` / `Range_Iter_int_next`;
  `Iter<char *>` becomes `Iter_char_p_*`, with nested arguments escaped
  (`Iter<Vec<int>>` → `Iter_Vec_lint_r_*`). Non-generic trait artefact names are unchanged.
- **Constraints**: `trait Seq<T: Show>` validates the argument in the instance-creating unit;
  when `int` has no `Show` it reports `'int' does not satisfy the bound 'Show' of 'Seq'`;
  `T: Iter<int>` as a generic function constraint also dispatches by instance row.
- **Generic trait × generic struct**: only the one-to-one
  `impl<T> MyVec<T> use Iter<T>` is supported; other shapes report
  `unsupported generic trait implementation shape`.
- **Cross-unit boundary**: an instance can be created only in the template owner unit; a
  consumer may name `Iter<int>`, but creating one reports
  `a generic trait instance must be created in its owner unit`.
- **Not done**: default method bodies (`a generic trait cannot carry a default method body`
  is reported), supertraits and interface composition, multiple bounds.

Complete sample: [39_generic_trait](../examples/39_generic_trait). Details in
[language-spec §4.55](language-spec.en.md).

### 10.13 Generic `Drop` and length-prefixed strings `Str` (Phase 36)

`Drop` can also have a generic implementation like a trait: `impl<T> Drop for Box<T>`
monomorphises one `Box_int_Drop_drop` / `Box_Str_Drop_drop` per argument and leaves no
template-state `Box_Drop_drop`. Two notes:

- **Declaration order, full responsibility**: with no explicit `impl Drop`, the compiler
  recursively generates drop glue for every field with `use Drop`, in field declaration order;
  `Vec` / `Map` value fields enter this glue too (the container cascades to release its
  elements, and an empty handle is null-checked and skipped). Once you write `impl Drop`
  (including the generic form), field glue is **no longer** generated and releasing resources is
  your job.
- **A field must not be released twice in `drop()`**: writing `self->buf.release()` twice
  reports `field 'buf' is released more than once in drop()`.

Strings use the built-in `String` / `Str` (`lib/core/String.h.ct` and `lib/core/Str.h.ct`; the
UTF-16 pair is in `lib/core/utf16/`, with the canonical names `core::utf16::U16String` /
`core::utf16::U16Str`). The layout of `Str` is `{ char *ptr; int len; }`, and `len` is the
contract (an embedded `\0` is kept; the code does not rely on a terminating NUL):

```ct
Str s = str_from("hello");
Str t = s.retain();          /* 深拷贝，t 有独立 buffer */
s.release();                 /* 释放 s，t 不受影响 */

own Str *p = malloc(sizeof(struct Str));
*p = str_from("heap");
delete p;                    /* Drop 释放 buffer，再 free 结构体并置空 */
```

Passing a `Str` by value copies only the pointer; for an independent copy you must
explicitly `retain()`. `Option<T>` / `Result<T,E>` already carry `use Drop`, and their
`none()` / `ok()` / `err()` zero-initialise the unused payload so the glue releases safely.

Complete sample: [40_str_ownership](../examples/40_str_ownership). Details in
[language-spec §4.56](language-spec.en.md).

### 10.14 `errdefer` and explicit error exits (Phase 40)

`defer` cleans up unconditionally; `errdefer` runs only on an **explicit error exit**. Errors
are marked by syntax, not guessed from the return type:

```ct
static int load(void)
{
    int fd = open_db();
    int n = read_all(fd) errdefer { if ($ < 0) rollback(fd); };
    defer { if (fd) close_db(fd); }
    if (n < 0) {
        return err: -1;
    }
    return n;
}
```

`return err: …` / `break err:` / `continue err:` are the three error exits; an ordinary
`return` / `break` / `continue` runs only `defer` and discards `errdefer`. The `$` in a
trailing declaration is a read-only alias for the variable name on the left; the `errdefer`
block must itself guard the value that may fail.

Complete sample: [43_errdefer](../examples/43_errdefer). Details in
[language-spec §4.58](language-spec.en.md).

### 10.15 Atomic concurrency: `atomic T` and `ct_atomic_*` (Phase 41)

```ct
atomic int hits = 0;
atomic bool stop = 0;
int expected = 0;

ct_atomic_store(&hits, 1);
if (!ct_atomic_cas(&hits, &expected, 2))
    return 1;
while (!ct_atomic_load(&stop))
    ;
```

- Four base types: `atomic int` / `atomic long` / `atomic bool` / `atomic void *`, mapped to
  C11 `_Atomic(T)`.
- Operations: `ct_atomic_load` / `ct_atomic_store` / `ct_atomic_cas`, all seq_cst; the CAS
  `expected` must be passed by address.
- `atomic int *` is "a pointer to an atomic int", while `atomic void *` is "an atomic null
  pointer".
- `atomic` is a contextual modifier: `int atomic = 1;` is still an ordinary variable;
  `<stdatomic.h>`'s `atomic_load/store` are still ordinary calls.
- Atomic units use C11: `ct build` adds `-std=c11` automatically; add `-std=c11` yourself for C
  generated by `ct compile`.
- Complete sample: [examples/44_atomic_counter](../examples/44_atomic_counter); concurrency
  fixtures are in `test/ast/p41_cancel_flag` / `p41_refcount`, and TSan in
  `selfhost/check-tsan.sh`.

### 10.16 Method-level `pub`: private by default (Phase 42)

An `impl`'s inherent methods are private by default; only `pub` makes them public across units:

```ct
pub struct Counter { int n; }
impl Counter {
    pub int get() { return self.n; }
    int secret() { return self.n; }
}
```

The same unit can call `secret`; another unit reports `method is private to its unit`. A
private method does not enter the `.h`, and its definition is emitted `static`. `pub` may be
written only on an inherent impl of a `pub struct` in `.h.ct`; trait impl methods and
block-level `pub impl` are hard errors. Full rules in
[language-spec §4.60](language-spec.en.md).

### 10.17 The payload type of `return err:` (Phase 43)

The payload of `return err: expr;` must be assignable to the function's return type. With
return type `Result<int, char *>`:

```ct
Result<int, char *> f(int n)
{
    if (n < 0) return err: (Result<int, char *>){ 0, 0, "bad" };
    return (Result<int, char *>){ 1, n, 0 };
}
```

Writing `return err: 1;` reports
`return: expected 'struct Result_int_char_p', got 'int'`, and `ct compile` never writes bad C.
`break err:` / `continue err:` have no payload and are unaffected.

### 10.18 Propagating errors with `?` (Phase 44)

```ct
Result<int, char *> parse(int n)
{
    if (n < 0) return err: (Result<int, char *>){ 0, 0, "negative" };
    return (Result<int, char *>){ 1, n * 2, 0 };
}

Result<long, char *> twice(int n)
{
    long v = parse(n)?;                    // 失败时直接返回外层 Result
    return (Result<long, char *>){ 1, v + 1, 0 };
}
```

`?` is only for functions returning `Result`; when the outer type is `void`, failure is a
plain `return;`. `a ? b : c` is still the conditional operator; a postfix `?` holds only when
what follows cannot start an expression.

### 10.19 Type contracts for pointers and closures (Phase 45)

`ct check --types` now compares a pointer's base type and star count: `struct A *` cannot be
assigned directly to `char *` or `struct B *`; `void *`, bare `0`, typedefs, arrays, closures
and function pointers are still skipped. A `return` inside a closure block body is no longer
checked against the outer function's return type, avoiding a false positive in
`examples/18_generic_string_table`.

> **Compatibility window**: an old v1 project may still have `ct install` print
> `-I vendor/std ...` and read through vendor; that is the compatibility path kept before S7,
> and new projects should upgrade with `ct migrate` (see
> [package-guide §8](package-guide.en.md#8-v1-migration-ct-migrate)).

### 10.20 Functor signature sugar: `(A, B) => R` (available since v1.2)

`(A, B) => R` is another spelling of the C function-pointer type `R (*)(A, B)`: same ABI, same
call, zero run-time cost. It is only a **type**, not a closure value — it assigns both ways
directly to a hand-written `int (*)(int, int)`. Closure rules are unchanged: a non-capturing
closure can only be bound to this type directly at its declaration; a capturing closure is
still a binding and cannot be stored, returned or passed
([spec §4.77](language-spec.en.md)).

```ct
typedef (int, int) => int Bin;

static int add(int a, int b) { return a + b; }
static int apply(Bin f, int a, int b) { return f(a, b); }

int main(void) { printf("%d\n", apply(add, 2, 3)); return 0; }
```

```sh
ct build bin.ct -o bin && ./bin
# 5
```

- typedefs, struct fields, array tables and parameters all accept this spelling; an element
  taken out of a table can be called directly.
- Complete sample: [examples/66_functor](../examples/66_functor) (sample run outputs `5 9 42`).
- Spec: [spec §4.77](language-spec.en.md).

## 11. Command-line cheat sheet

| Command | Purpose |
| --- | --- |
| `ct <in.ct>` / `ct compile <in.ct>` | Single-file compile: a plain `.ct` writes only `.c`; a `.h.ct` additionally writes a same-name `.h`; accepts only a **single-file unit**, and `import` requires `ct build` (`-I` likewise applies only to build) |
| `ct <in.ct> -o <out.c>` | Specify the output path |
| `ct check <in.ct>` | Run only the restricted semantic checks without writing `.c` (single-file units only; `import` is not accepted): call-site arity / argument types / trait method ambiguity / impl signature drift (plus existing leak / borrow findings) are reported as `error:`, any finding exits `1`, clean exits `0` |
| `ct build <in.ct>… [-o <exe>]` | Multi-file build: generated `.c` goes into `.ctbuild/` by default, then the C compiler produces the executable (`-o` is the file name, default `a.out`) |
| `ct build --emit-c … -o <dir>` | Emit C only: the user TUs plus one `ct_runtime.c/.h`, `-o` is the output directory, and the suggested `cc` line is printed; has an incremental cache |
| `ct build --emit-c=single … -o <dir>` | Emit one `.c` only: user code first, the `lib/core` runtime section after it, and every user function carries a `/* file.ct:NN */` marker |
| `ct build … --runtime-checks` | Check for a null vtable before interface dispatch and abort with `file:line` if null; off by default, and the artefact is unchanged when off |
| `ct build … --outdir <dir>` | Change the intermediate artefact directory in the default form (default `.ctbuild/`) |
| `ct build … --cc <path>` / `--cflags <s>` / `--ldflags <s>` | Pass through the C compiler and compile/link arguments (repeatable, also space-separated); flag values are spliced into the command verbatim as shell fragments, **do not pass untrusted content** |
| `ct build … -I <dir>` | Add an import search root (repeatable) |
| `ct build … --ns-root <dir>` | Root of a directory = namespace validation tree |
| `ct … --emit-map <file\|->` | Write the reverse mapping table JSON (trait/struct/function/impl/map → generated C symbol) |
| `ct … --diagnostics=json\|text` | Warning format (default `text` to stderr); under `ct check` the same records are reported as errors (`file:line:col:`), and JSON objects carry `"severity":"error"` and `"col"` |
| `ct … --line` / `--no-line` | Override the `#line` default (`build` defaults on, `compile` defaults off) |
| `ct … --std=c99\|gnu99` | Written into the C compiler command line; the artefact is unchanged for now |
| `ct get [--force] <spec>[@<range>]` | Fetch a package into the shared store (`$CT_HOME/pkg/<publisher>/<name>/<version>/`) and write v2 `ct.lock` (the only subcommand that uses system `git`); **there is no built-in pin table**, a bare name always gets a diagnostic, and a named package writes `<publisher>/<name>` with `--index <file>` / `CT_INDEX` or uses a git URL / local directory; an unsatisfied `requires` fails without touching the existing `ct.lock` (`--force` continues with a warning) |
| `ct update` | Offline: v2 validates the store and keeps pinned versions; v1 re-resolves along the old vendor path |
| `ct install` | Offline validation of `ct.lock` and the store, assembling each package's `cflags` / `ldflags` and the store's `-I` into **one** build command |
| `ct verify [--strict]` | Offline validation of the store and v2 `ct.lock`; `--strict` rejects `dir` lines and v1 locks |
| `ct migrate` | Offline rewrite of a v1 `vendor/` tree into the store and a v2 `ct.lock` |
| `ct pkg check <dir>` | Read-only preflight: validates the four `ct.pkg` fields `name` / `publisher` / `version` / `ns-root`; not a publishing API |
| `ct index verify [<file>] [--json]` | Local read-only index audit: line-by-line structural validation, no network, no store/lock writes; exit codes `0` / `1` / `2` |
| `ct -v` / `ct -h` | Version / usage |

Exit codes: success `0`, syntax or I/O error `1`; `ct index verify` also has `2` (index
unreadable or usage error). **Source diagnostics** (parse and semantic
time) have the form `file:line:col: error: description`; among semantic records (call-site
arity / argument types / trait method ambiguity / impl signature drift), `ct build` treats only
**impl signature drift** as a hard error (exits `1`, writes no `.c`), while the rest remain
`warning:`; `ct compile` keeps all of them as warnings; `ct check` raises the same records to
`error:` and exits `1`; **driver** errors (cannot open the input, wrong arguments, over a limit)
start with `ctc: ` and do not pretend to point at a line.

## 12. Pitfalls

Ordered by "most often hit". Items 2–4 are limitations of the **frozen L2 line-rewriting
pipeline**; ct-ast (the mainline) is an AST pipeline, so "across lines / one-line function body /
continued comment line" do not apply (comparison in
[language-spec §6.2](language-spec.en.md)):

1. **Order-sensitive**: the compiler scans once, in order; a definition must precede its use,
   and a function not yet in the signature table gets no special treatment.
2. **Statements across lines are not rewritten (L2 only)**: L2 works line by line, so
   `p.greet()` written across lines, or a construction and a statement on the same line
   (`int main(){ … p.greet(); }`), are not rewritten; one statement per line is an **L2** hard
   requirement. ct-ast has no such limit and dispatches either spelling normally.
3. **Block comments protect only the first line (L2 only)**: in L2 a continuation line of
   `/* … */` is treated as an ordinary code line, and `self` and method calls inside it are
   rewritten as usual; do not write code-looking text in a multi-line comment. ct-ast
   **discards the whole comment** (source comments are not kept in the artefact), so code in a
   comment is neither rewritten nor left behind.
4. **One-line function bodies are not processed (L2 only)**: when
   `int f() { return 1; }` shares a line with the function header, L2 does not rewrite the
   dispatch in the body; ct-ast dispatches normally.
5. **`switch` / `do-while` / `goto` are all supported** (since batch 7, see §4.13 / §4.16 and
   the README transformation table); the earlier claim of `unexpected token` at `{` is
   outdated, and there is no longer any need to build the L0 seed by hand as a workaround.
6. **Block namespaces and unqualified cross-namespace calls** are rejected by ct-ast; use the
   semicolon declaration plus qualified calls.
7. **Array fields of struct type**: unsupported in L0 / L2; ct-ast supports them (writing the
   vptr element by element, see §6 and [language-spec §6](language-spec.en.md)); for other
   combinations check [language-spec §4.8](language-spec.en.md) first.
8. **Capacity grows on demand**: count tables double from their initial values (such as
   `MAX_FUNCS` 512, `MAX_TRAITS` 64) to the formal cap `CAP_LIMIT`=65536, and text to
   `TEXT_LIMIT`=65536 bytes; only depth / error recovery keep fixed values. Over-limit is an
   error, never a silent truncation ([§7](language-spec.en.md) has the policy table; the
   old `too many …` cap table has been retired).

## 13. Mid-chain materialisation `$name` (Phase 76, available since v0.76.0)

> **Status: Phase 76 is planned; current `ct` does not accept `$name`, and this section is not
> runnable syntax.** For now use the two-line chain split or `into` from §13.4; this section is
> for review/preview only, so do not mistake the plan for the present.
> Basis: [Phase 76 card（中文）](phases/v0-PH-76/card.md),
> [battle inline-materialize-2（中文）](../battle/inline-materialize-2/verdict.md).

### 13.1 Goal

Ct encourages method chains; some chains need to keep an intermediate return value for reuse or
debugging:

```ct
M x;
N y;

a.m()$x.n()$y;
```

The planned semantics is ordinary assignment:

```ct
x = a.m();
y = x.n();
```

- multiple `$name`s;
- a trailing `$name` is allowed;
- `name` must be declared, and is **not required to be initialised**;
- the type of `name` must equal the return type of that hop;
- it takes over no ownership and changes no vptr/boxing/AutoDrop.

### 13.2 Allowed shapes

```ct
/* trait 接口：只能声明，不能 {} 默认值 */
Trait t;
a.m()$t.n();

/* 具体 struct：声明或 {} 均可 */
S s;
S z = {};
a.m()$s.n();

/* 普通 struct：声明本身不保证字段零；{} 显式零 */
P p;
P q = {};
a.m()$p.n();

/* 标量：int i; 不是 0；$i 赋值后才安全 */
int i;
a.m()$i.n();

/* 指针：空值用 0 */
M *ptr = 0;
a.m()$ptr.n();
```

### 13.3 Rejected shapes

```ct
Trait t = {};          /* trait 没有具体类型，不能构造 */
N x;
a.m()$x.n();           /* 类型不匹配 */
a.void_method()$x.n(); /* 返回 void，无可赋值结果 */
a?.m()$x.n();          /* ?.m 未实现 */
own M x = ...;
a.m()$x.n();           /* own/borrow/const 目标拒绝 */
a.m()$M x.n();         /* $ 不是声明 */
if (a.m()$x.n()) { }   /* 条件位置 */
f(a.m()$x.n());        /* 实参位置 */
arr[a.m()$x.n()];      /* 下标位置 */
"url".method()$x.n();  /* type-host/recipe 不在 v1 */
```

### 13.4 How to write it now

```ct
/* 链中物化：v0.76.0 起可用（语句表达式内） */
M x;
a.m()$x.n();

/* 等价的显式拆链 */
M y = a.m();
y.n();

/* 同一对象的兄弟方法：当前可用 */
a into {
    .m();
    .n();
}
```

### 13.5 Optional-chain interaction (not implemented yet)

```ct
a.m()$x?.n().l()       /* 设计目标：x 先物化，再走可选链 */
a.m()$x?.n()$y.l()     /* 拒绝：$y 在可选链之后，可能未赋值 */
```

- **Current state**: `$x` was implemented in v0.76.0 (see §13.1–13.4); `?.n()` is an optional
  method call and L53-7 is still unsupported.
- **After L53-7 lands**: `$x` may be followed by an optional chain; `$x` is assigned before the
  null check.
- **Permanently rejected**: `$y` must not appear after `?.` or inside an optional branch; an
  optional chain may skip the assignment, so `$y.l()` has no provable initial value.
- **v1 scope**: Phase 76 does not implement L53-7; `$x?.field` / `$x?[i]` may use the already
  implemented field/subscript optional chain, while `$x?.n()` still reports L53-7.

### 13.6 Boundary with SH-73 (lifted by SH-110)

Since SH-110, the result of a dynamically dispatched method can be the next receiver:

```ct
a.m().n();      /* 编译，按 hop 物化；每跳只求值一次 */
```

`$name` remains a usable explicit materialisation spelling, but is no longer a prerequisite for
chaining.

## 14. Optional chaining `?.` / `?[` (Phase 53, available since v0.53.0)

`p?.f` / `p?[i]` take effect only on a **pointer receiver**: when the receiver is `0` the whole
expression yields `0`, and when it is non-null it equals `p->f` / `p[i]`. Struct values, values
containing `Drop`, and optional method calls are out of scope.

```ct
#include <stdio.h>

struct Node { int value; struct Node *next; }

int main(void)
{
    struct Node n = { 3, 0 };
    struct Node *p = &n;
    struct Node *missing = 0;
    printf("%d %d %d\n", p?.value, p?.next?.value, missing?.value);
    return 0;
}
```

```sh
ct build opt.ct -o opt && ./opt
# 3 0 0
```

- `p?.value` reads the field when `p` is non-null; `p?.next?.value` short-circuits to `0` when
  any hop is null.
- `?[` has the same shape: `m?[k]` on a `Map` pointer does `get` then a null check, evaluated
  once.
- **Explicitly not done**: `T?` / `Maybe<T>`, the optional method call `p?.m()`, `p?.b = 1`,
  `&p?.b`; these belong to L53-7 and later. For `$name` interacting with `?.` see §13.5.
- Basis: [spec §4.65](language-spec.en.md#465-optional-chaining----phase-53-ct-ast-only).

## 15. `ref` / `out` parameters (Phase 78, available since v0.78.0)

> Complete runnable sample: [examples/50_ref_out](../examples/50_ref_out/prog.ct); the code
> here is a teaching fragment.

No more `&` / `*` in the source: `ref` means a readable/writable borrowed parameter, and `out`
means a parameter written by the callee. Both are keywords only in a **parameter list**;
`int out;` and `time_t *ref;` remain ordinary declarations.

```ct
void inc(ref int x)
{
    x = x + 1;          /* 发射 (*x) = ((*x) + 1); */
}

bool parse_length(Str s, out int len)
{
    len = s.len;        /* out 必须在每条退出路径赋值 */
    return len != 0;
}

int main(void)
{
    int v = 1;
    int n;
    inc(v);             /* 发射 inc(&v); */
    if (parse_length("ab", n)) {
        return (v == 2 && n == 2) ? 0 : 1;
    }
    return 1;
}
```

The signature is emitted as an ordinary C pointer (`void inc(int *);`), reads and writes in the
body are emitted as `(*name)`, and the call site takes `&` automatically:

**C comparison** (`ref` / `out` emission):

```c
void inc(int * x) {
    (*x) = ((*x) + 1);
}
int main(void) {
    int v = 1;
    inc(&v);
    ...
}
```

### 15.1 What may be passed

An argument to `ref` / `out` must be an **assignable place**: a variable, a field, `*p`, an
array element, a `Vec` element (`v[i]`, emitted as `at()`); a `Map` element is a `V *` in the
language, so the writable position is written `*m[k]`. Literals, expressions, call results,
casts and custom subscripts are all hard errors
(`ref/out argument must be an assignable place`).

### 15.2 Two constraints on `out`

- **Caller initialisation**: scalars, structs without `Drop` and pointers may be
  uninitialised; owning types (`String` / `Str`, `Box<T>`, `Vec<T>`, `Map<K,V>`, a struct with
  `use Drop`) must already have a value, otherwise
  `out owning argument must be initialized`.
- **Assignment on every exit path**: `ct build` and `ct check` make this a hard error by
  default. Order and `if/else` are exact; loops, `switch` and `goto` are conservative
  (assignments inside a loop/`switch` do not count as a value after the loop; at a `goto` jump
  the value must already be assigned). Every `return` in the body and the function end are
  checked.

### 15.3 Methods, traits and boundaries

Trait methods, trait default bodies, `impl` methods, inherent methods and generic impls use the
same rules; vtable slots and implementation definitions both emit `T *`, and an impl's
`ref`/`out` annotations must match the trait. Array/function-pointer forms of ref/out
parameters, borrow checking of `ref`, and interprocedural constants are not in this phase; the
pass-through risk of a stored `ref` is still carried by the contract and direct lints (J-4b,
contract in [§4.68](language-spec.en.md)).

## 16. Optional type checking: `ct check --types` (Phase 32)

The default `ct check` performs only syntax and existing semantic checks; to have it catch
obvious type errors as well, add `--types`:

```sh
ct check --types app.ct
```

It watches only three places: declaration initialisers and assignments (including
`.field = expr` inside an `into` block), `return`, and the inherent method arguments of `Vec` /
`Map` and user generics.

```ct
int x = "s";            // initializer: expected 'int', got 'char *'
x = "s";                // assignment: expected 'int', got 'char *'
int f() { return "s"; } // return: expected 'int', got 'char *'
int g() { return; }     // return: missing a value (function returns 'int')
Vec<int> v = {1};
v.push("s");            // argument 1: expected 'int', got 'char *'
```

The decision is coarse-grained: when both sides are pointers, base types and levels are not
compared; arithmetic kinds always pass; a bare `0` fills any pointer; positions that cannot be
decided (arrays, closures, function pointers, an actual `void` value) stay silent. Since v1.2,
`ct build` / `ct compile` perform these three checks by default (`error` by default;
`--check-level=warn|off` downgrades/disables); `ct check` still needs an explicit `--types`,
and its output is unchanged.

## 17. `Box<T>` and `new` (Phase 81, available since v0.81.0)

> Complete runnable sample: [examples/52_box_new](../examples/52_box_new/prog.ct); the code
> here is a teaching fragment.

A single heap object now has an owning handle; no more hand-written `malloc` / `free` / `T *`:

```ct
struct Record { int id; String tag; }

int main(void) {
    Box<Record> r = new Record { 7, "x" };
    r.id = 8;                            // b.f / b.f = 自动解引用
    char tagbuf[8];
    r.tag.to_char_str(tagbuf, 8);
    printf("%d %s\n", r.id, tagbuf);
    r.release();                         // 显式释放（同 Vec 的协议）
    return 0;
}
```

`Box<T>` is a 16-byte handle (`ct_Box_hdr *h` + `T *ptr`), with an 8-byte `{refs, aux}` header
before the payload; `release()` frees the payload's owning fields by static type when the count
reaches zero, and `retain()` shares it. `at()` returns a borrowed `T *` view that is invalid
after `release()` (ASan catches it; the compiler does no runtime check).

`new` is a contextual keyword: only `new T { ... }` is a construction; `int new;` and `r.new`
remain identifiers. It accepts only named, non-generic structs; `new String` / arrays /
containers / built-in handles are hard errors; a global/`static` initialiser cannot use `new`
either (runtime allocation).

Duplicate an existing value with a factory, not with `new`:

```ct
struct Point { int x; int y; }
Point p = { 1, 2 };
Box<Point> b = Box<Point>::of(p);       // 复制构造；owning 叶 retain
```

`Box<String>` goes only through `Box<String>::of(s)`; `new String` is still a hard error.
`Box<Str>` and `struct Bad { Str tag; }` are hard errors at the type/declaration level.
Reference cycles are the author's responsibility: after two objects `retain()` each other,
releasing the handles still leaks, and the compiler does not report cycles; `--debug-leaks`, if
implemented, would report only unpaired alloc/release counts. Cross-unit `Box<T>` under
`ct build` is still unsupported in v0.81.0; single-file / single-unit build works since SH-116
(compile mode always worked).

## 18. Minimal ADT and `match` (Phase 84, available since v0.84.0)

A payload list on a member turns an `enum` into a **nominal sum type**; `match` takes it apart
with exhaustive arms. v0.84 lands the minimal set first (nominal sum type, payloads, exhaustion
checking, variable binding); S4–S6 of v1-PH-2 add literal / nested / struct patterns, or /
guards and generic ADTs. Complete runnable samples in
[examples/67_adt_patterns](../examples/67_adt_patterns/prog.ct),
[examples/68_adt_guards](../examples/68_adt_guards/prog.ct) and
[examples/69_generic_adt](../examples/69_generic_adt/prog.ct). An executable fragment covering
S4/S5/S6 is in [examples/67_adt_patterns](../examples/67_adt_patterns/prog.ct).

The normative ADT declaration and `match` form is in
[language-spec §4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only); this chapter covers usage only and does not duplicate the code.
An empty variant is still written `Shape.Empty() => { return 0; }`, and `match` must cover every variant.

**The two-shape rule**: a member with a parenthesised payload = ADT; when no member has a
payload = an existing C `enum` (members remain file-scope integer constants). The two shapes
cannot be mixed: once a payload exists, an explicit `= 1` or a payload-free member is a hard
error.

**Construction**: `Shape.Circle(2)`; a zero-payload variant is written `Shape.Empty()` (the
parentheses are mandatory). A bare variant name (`Circle(2)`) is not introduced. An argument
count/type that does not match the payload fields is a compile error:

```ct
Shape bad = Shape.Circle(1, 2);   // error: 'Shape.Circle' takes 1 argument, but 2 given
Shape also = Shape.Circle("x");   // error: argument 1 of 'Shape.Circle': expected 'int', got 'char *'
```

**Exhaustion**: every variant must be written, or one explicit `_` fallback; missing one is a
compile error with a location:

```ct
match (s) {
    Shape.Circle(r) => { return r; }
}                                  // error: match does not cover variant 'Shape.Rect'

match (s) {
    Shape.Circle(r) => { return r; }
    _ => { return 0; }             // 显式兜底；不写就是漏分支
}
```

`ct check --types` hints "all variants are covered but `_` is still written" (a wildcard hides
future variants). `match` remains an ordinary identifier: `match(x);`, `int match(int)`,
`n.match(...)` are all unchanged.

**Bindings are copies**: each arm binds a copy of the payload value, and changing it does not
change the matched value; arm bodies have no fallthrough, and finishing one arm leaves the
`match`. So "compute first, then fall out" is natural:

```ct
int n = 0;
match (s) {
    Shape.Circle(r) => { n = r; }
    Shape.Rect(w, h) => { n = w * h; }
    Shape.Empty() => { n = 0; }
}
// 这里 n 已被赋值
```

**The subject can be a pointer**: `match (node) { Node.Num(v) => …, Node.Add(l, r) => … }`
(with `node` a `Node *`) has the same shape as a value subject; `break` in an arm still means
the enclosing loop's break.

**Layout**: an ADT is a value type; the normative `struct Shape { int tag; union { … } u; }`
layout is in [language-spec §Layout and ABI](language-spec.en.md#layout-and-abi-frozen); the block is not duplicated here.

`int tag` is at offset 0 with the payload union right after it; for a `pub` ADT this definition
enters the generated header together with four `_Static_assert`s. An ADT has no vtable, no
allocation, and is not a trait interface value. Once a `pub enum` is placed in `.h.ct`, other
units can `import` it and construct/match directly.

**Expression form (since LANG-29 S4 / B5)**: the same `match (s) { … }` can also be used as a
value:

```ct
int area2(Shape s)
{
    return match (s) {
        Shape.Circle(r) => { yield 3 * r * r; }
        Shape.Rect(w, h) => w * h,
        _ => 0,
    };
}
```

An arm writes `Pattern => expr`, or a block with `yield expr;` as the only normal exit; all
value-producing arms must have the same type; an arm ending in `return` / `break` / `continue`
is treated as diverging. The subject is still evaluated once.

**Pattern extensions (v1-PH-2 S4 / S5)**: besides variant patterns, `match` also accepts three
kinds of pattern, which can be combined:

- **literal**: an integer / character literal compared by value (`bool` is written `0` / `1`;
  string literals are not supported);
- **nested / struct**: a payload position may contain any pattern
  (`Shape.At(Point { x: 0, y })`), where `x: 0` is an explicit subpattern, `y` is a field
  shorthand binding, and `..` absorbs the remaining fields;
- **or / guard**: `Circle(r) | Square(r)` chooses either at any pattern position, and
  `pattern if expr` is evaluated after matching and falls through to the next arm when false;
  **a guard does not count towards exhaustion**, so an unguarded arm must still cover that
  variant.

```ct
match (s) {
    Shape.Circle(r) | Shape.Square(r) => { return r * r; }
    Shape.Rect(w, h) if w > h => { return w; }
    Shape.Rect(w, h) => { return h; }
}
```

**Generic ADTs (S6)**: a payload of `enum Opt<T> { Some(T v), None() }` may mention type
parameters; the instance `Opt<int>` has an independent layout, and construction and patterns
may write the full name `Opt<int>.Some(7)` or infer it from the subject type as `Opt.Some(v)`;
a generic instance can itself be a type argument (`Opt<Opt<int>>`). Full usage in
[examples/69_generic_adt](../examples/69_generic_adt/prog.ct). An executable fragment covering
S4/S5/S6 is in [examples/67_adt_patterns](../examples/67_adt_patterns/prog.ct).

**Boundaries**: the subject of `match` is an ADT, a struct or an integer-family value (a plain
`int` must carry literal arms and `_`; outside an ADT subject, the old diagnostic
`match needs an ADT value` remains); owning payloads are bound as retained copies, ADT values
are shallow-shared by retain/release and released automatically at scope exit (LANG-29 S2 / B3).
Counts: ADTs / variants / payload fields grow on demand to the formal cap 65536; the old
semantic caps 64 / 16 / 8 have been retired. The behaviour of C enums and `switch` is
completely unchanged.

For mechanically rewriting `node->kind` discrimination into an exhaustive `match`, see
[patterns §6](patterns.en.md#6-rewriting-kind-discrimination-as-an-exhaustive-match).

## 19. Lexical boundaries: long names, long strings and adjacent literals (v0-PH-86; on demand from v1-PH-2 S1a-0 C2o)

> **§20–§21 are compiler internals** (parser discriminants, emitter fixed point) and ordinary
> users can skip them; §19 is about the user-visible identifier / literal length caps, needed
> only when writing over-long names or literals. Maintenance notes are in
> [selfhost/README（中文）](../selfhost/README.md).

The lexer stores tokens as views into the source buffer; a single identifier / string literal is
accommodated on demand up to the formal text limit `TEXT_LIMIT` = 65536 bytes. The old
159-character identifier and 158-byte single-literal limits have been retired: 2000-byte names
and literals work directly. Only beyond 65536 bytes (the resource-protection cap) does it report
`identifier is too long (over the 65536-byte formal text limit)` or
`string literal exceeds 65536 bytes; split it`, never silently truncating. Adjacent literals are
still concatenated at compile time:

```ct
#include <stdio.h>

int main(void)
{
    const char *s = "hello, " "world";   /* 相邻字面量拼接 */
    printf("%s\n", s);
    return 0;
}
```

A real program should not reach the formal limit; when a longer static text is needed, prefer
adjacent literals or write it into an initialiser. Implementation details (the `{ptr,len}`
view, no NUL guarantee, conversion only at the C boundary) are in
[language-spec §2](language-spec.en.md#2-lexical-and-writing-requirements-ct-ast); user code does not need to
care.

## 20. Parser/checker discriminants: slice first, then switch to `match` (v0-PH-87, v0.87.0)

> Implementation detail; the full text now lives in
> [selfhost/README（中文）](../selfhost/README.md#实现注记判别式切片与发射器不动点20--21)
> (Chinese-only). In one sentence: move each kind's branch body into a named function, read kind
> exactly once in the discriminant, and a missing arm is a compile error — never a silent
> fallback.

## 21. Emitter slices and the bootstrap fixed point: 2 rounds daily, 3 before a tag (v0-PH-88, v0.88.0)

> Implementation detail; the full text now lives in
> [selfhost/README（中文）](../selfhost/README.md#实现注记判别式切片与发射器不动点20--21)
> (Chinese-only). In one sentence: the emitter likewise reads kind once and calls one slice
> function; the bootstrap fixed point is 2 rounds daily and 3 before a tag.

## 22. `String` / `Str`: owning or borrowing (Phase 80, available since v0.80.0)

> Complete runnable sample: [examples/40_str_ownership](../examples/40_str_ownership/str_ownership.ct);
> the code here is a teaching fragment.

**There is only one rule** (same source as [idioms §3](idioms.en.md)): does this data need
to live past this line → `String`; just one look → `Str`.

```ct
String greet(Str name)
{
    Str prefix = "hello, ";
    return prefix.concat(name);
}

int main(void)
{
    String who = "ct";
    String msg = greet(who.as_str());
    msg.println();
    msg.release();
    return 0;
}
```

```sh
ct build greet.ct -o greet && ./greet
# hello, ct
```

- `who` is the owner and `who.as_str()` lends a view; `msg` is a new owner made inside the
  function and is returned together with ownership.
- A literal / the empty string is an immortal read-only block and `release()` is a no-op; for an
  independent copy use `to_string()`.
- `Str` is a `{ptr,len}` view: it **cannot be a struct field or a `Map` key** (hard error);
  `Vec<Str>`, `Option<Str>`, ADT payloads and a global `Str` compile, but they store a view and
  the owner must die first ([spec §4.70](language-spec.en.md)). Storing a non-immortal
  source in those positions warns from v1.1 (`ct check` treats it as an error); views of a
  literal / parameter / global / `self` do not warn (LANG-22).
- Release layering: locals/parameters automatic; a `String` field has glue when the host has
  `use Drop` and no explicit impl; `Vec`/`Map` fields, globals and ADT payloads are handled by
  the author ([idioms §2](idioms.en.md)).
- `char *` methods come from the built-in layer `core::CharStr` and need no import (LANG-33 /
  D-036; std 0.20.0's `std::str::CharStr` is removed in 0.21.0 — during the migration core wins
  and emits one warning); `.data` has no NUL guarantee.

### 22.1 Writing a string to stdout: `print()` / `println()` (LANG-35, available since v1.2)

`Str` / `String` / `char *` all share the same **variadic** exit: the receiver is the C format
string, and extra arguments go to C's `printf` rules unchanged. C-style code therefore works
directly—no `to_char_str(buf, cap)` first and no manual `String` concatenation.

```ct
int main(void)
{
    Str tag = "net";
    tag.print();                       // data channel: prints "net" itself, no newline
    printf("\n");

    Str msg = "Hello %s, I am %s, and %d years old\n";
    msg.printf("Tom", "Jason", 31);    // format channel; put \n in the format

    String owned = "%s:%d\n".to_string();
    owned.printf("port", 8080);        // port:8080 + newline
    owned.release();

    "raw %s / %d / %ld\n".printf("x", 7, 1234567890L);
    "100%%\n".printf();                // 100% (write %% in printf)
    "100%\n".println();                // data channel: 100% verbatim
    return 0;
}
```

- `print` / `println` are the **data channel**: they write the receiver's bytes, never interpret
  `%`, and keep an embedded `\0` as data; `println` adds exactly one `'\n'` to `print`. Neither
  accepts extra arguments.
- `printf` is the **format channel**: the receiver is a C format string, the tail is passed through,
  and `%` is interpreted by C. It does **not** add a newline; put `\n` in the format when needed.
- `Str` / `String` data writes use `fwrite`, so an embedded `\0` is preserved; `char *` data writes
  use `fputs`, so the first `\0` truncates. The format channel (`Str` / `String.printf`) builds a
  NUL view, so it also truncates at the first `\0`.
- **The 32 KB threshold belongs to the format channel only**: `Str` / `String.printf` writes a
  receiver of 32768 bytes or longer as raw bytes; the data channel has no threshold and always
  writes every byte.
- The variadic tail is not type- or count-checked; mistakes surface only at run time and are the
  caller's responsibility; the first time a Ct method receives the tail, stderr gets one warning
  (the `.m.ct` `char *` recipe is silent).
- Implementation: the data channel is `fwrite` / `fputc` (`char *` uses `fputs` / `fprintf`) and
  never touches `va_list`; `char *printf` is C `printf`; only `Str` / `String.printf` goes through
  `ct_str_emit`. `ct_str_emit_cstr` is deleted.
- The complete specification is [spec §4.78](language-spec.en.md), the ruling is
  [D-039（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md); for the brace template form see §22.2.

### 22.2 Template literals: the only entry `.format()` (LANG-32 / LANG-37, available since v1.2)

> English is informative; the Chinese `tutorial.md` is normative.

`.format()` on a string literal receiver expands `{name}` / `{a.b.c}` into a **new owning
`String`**; `print` / `println` / `printf` do not parse braces; the first two are the data channel
and `printf` is the §22.1 C-format channel.

```ct
struct User { int age; String name; }

int main(void)
{
    char *who = "Ct";
    int n = 3;
    struct User u;
    u.name = "ann";
    u.age = 30;
    String s = "hi {who}, {u.name} is {u.age}, n={n}.".format();
    s.println_to(ct_str_stdout());       // hi Ct, ann is 30, n=3.
    s.release();
    "hi {who}".println();                // pass-through: hi {who}
    return 0;
}
```

- Placeholder whitelist: `Str` / `String` / `char *` / `int` / `long` / `bool`; anything else
  needs `.as_str()` first, otherwise the compile-time error is D035-2. A field path writes `.`
  only (bind a pointer receiver to a local first).
- **`.format()` does no printf parsing**: literal segments and `Str` / `String` placeholders are
  appended by bytes, so `%` / `%s` / `%n` in template text or values are data (`%n` writes no
  memory). This is a different path from §22.1: only `.format()` parses braces; `print` /
  `println` print literal braces.
- `{{` / `}}` are literal braces (inside `.format()` only); `\{` / `\}` are **not** escapes.
  `.format()` is a value expression (assign / return / pass it); it takes no arguments
  (`format() takes no arguments`). The old D035-3b (a template statement has no value) is retired.
- To write a stream use `Str` / `String` `print_to(out)` / `println_to(out)`: the parameter is
  `void *`, and neither `%` nor braces are parsed; `ct_str_stdout()` / `ct_str_stderr()` provide
  the standard-stream handles (usable under strict). `println()` is data-only; use `printf(...)`
  when the text needs C format interpretation.
- A literal receiver calling a non-template method materialises a **compile-time length `Str`**
  view when no visible `char *` host declares the method; the `char *` candidate wins. `char *`
  `.print()` uses `fputs` and stops at the first `\0`; a materialised `Str` uses `fwrite` and keeps
  every byte (`"a\0b".print()` is 1 byte on the `char *` path, 3 on the `Str` path).
- Methods may be variadic (`int printf(...)` / `int add(int a, ...)`): for an instance method
  `self` is the C-required named parameter and the vtable slot is
  `ret (*)(void *, <named...>, ...)`. The variadic tail is **not** type- or count-checked; the
  first call through a tail prints one `ctc: warning: … passed through unchecked …` to stderr and
  an error in that segment surfaces only at run time, on the caller. A trait and its impl must
  agree on `...` (D035-7), and a closure cannot be passed in the tail (D035-8).
- Spec: [§4.82](language-spec.en.md) (`.format()` / `print_to`), [§4.83](language-spec.en.md)
  (variadic methods); decision [D-035（中文）](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md).

### 22.3 UTF-16 type pair: `U16String` / `U16Str` (Phase 80, available since v0.80.0)

Beyond UTF-8's `String` / `Str`, the builtin layer also has a pair of UTF-16 handles: `U16String`
owns, `U16Str` borrows; the canonical names (from v1.2) are `core::utf16::U16String` /
`core::utf16::U16Str`. UTF-16 values come only from **explicit factories** — a literal never
becomes UTF-16 implicitly — and crossing encodings goes only through the factories, for example
`U16String::from_utf8(Str)`.

```ct
int main(void)
{
    String s = "hi";
    Str v = s.as_str();
    U16String u = U16String::from_utf8(v);   // explicit cross-encoding
    U16Str w = u.as_str();

    printf("%d %d %d %d\n", s.len, v.len, u.len, w.len);
    u.release();
    s.release();
    return 0;
}
```

A factory's `Str` formal is a binding site: a literal may be passed directly (it materialises as a
zero-copy immortal `Str` view), so `U16String u = U16String::from_utf8("abc")` is equivalent to
binding a `Str` first; `U16String x = "abc"` remains a hard error.

```sh
ct build u16.ct -o u16 && ./u16
# 2 2 2 2
```

- `U16String` / `U16Str` share the 8-byte `ct_str_hdr` header and count the payload in
  `uint16_t`; code-unit classification and views are provided by `ct_u16_*`, while UTF-8
  decoding reuses `ct_str_seq_len` / `ct_str_decode`.
- Complete sample: [examples/72_u16_strings](../examples/72_u16_strings); API see
  [lib/core/README](../lib/core/README.en.md).
- Spec: [the UTF-16 section of spec §4.70](language-spec.en.md).

## 23. Slices `T[]`: the length travels with the pointer (Phase 79, available since v0.79.0)

> Complete runnable sample: [examples/51_slice](../examples/51_slice/prog.ct); the code here is
> a teaching fragment.

```ct
int sum(int[] xs)
{
    int total = 0;
    for (int i = 0; i < xs.len; i++) total += xs[i];
    return total;
}

int main(void)
{
    int a[] = { 3, 1, 4, 1, 5 };
    int[] s = a;
    printf("%d %d\n", sum(s), sum(s[1..3]));
    return 0;
}
```

```sh
ct build sum.ct -o sum && ./sum
# 14 5
```

- `int[] s = a;` supplies the length automatically from a fixed-size array; `s[1..3]` is
  half-open (elements 1, 2 → `1 + 4 = 5`).
- For parameters write `sum(int[] xs)`, not `sum(int *xs, int n)`; `xs.len` is the element
  count.
- `T a[] = { … }` is still kept (an inferred-length C array); `T a[]` as a parameter / field /
  uninitialised declaration is deprecated — warns in v0.79, hard error in v1
  ([spec §4.69](language-spec.en.md)).
- Position whitelist: parameter / local / return; fields, globals, interface values, `Box<T>`,
  `Option`/`Result`, containers, array elements, generic arguments and closure captures are all
  hard errors.
- `s[i]` has a bounds trap; `s.get(i)` is a soft access; writing an element of `const T[]` is a
  hard error.

## 24. Next steps

- [language-spec.md](language-spec.en.md) — the authoritative definition of every expansion rule
- [polymorphism.md](polymorphism.en.md) — why vtable rather than some other spelling
- [architecture.md（中文）](architecture.md) — how the compiler rewrites line by line
- [roadmap.md（中文）](roadmap.md) — what has landed and what comes next
- Special-topic chapters: §14 optional chaining, §15 `ref` / `out`, §16 `ct check --types`,
  §17 `Box`, §18 ADT/`match`, §22 `String` / `Str`, §23 slices `T[]` (first use the top-level
  "entry path" / "reading by layer" to pick a layer)
- `examples/**` — 71 example directories (measured with
  `find examples -mindepth 1 -maxdepth 1 -type d | wc -l`; `49_socket` is documentation-only;
  full index in [examples/README.md](../examples/README.en.md)); `test/cases/**` — the minimal
  snapshot for each syntax point
- Editor support: the separate repository [ct-vscode](https://github.com/samxxu/ct-vscode)
  (declarative highlighting, snippets, a jump index, zero runtime dependencies)
- Dialects: `examples/07_dialect/` demonstrates "a DSL in comments → plain Ct", of which the
  compiler is completely unaware
- Package management: `ct get` / `ct update` / `ct install` / `ct verify`; for the manifest
  format see [phases/v0-PH-8/card.md（中文）](phases/v0-PH-8/card.md), and for the 17.5
  increments (comparator ranges, offline re-resolution, explicit indexes, build metadata) see
  [phases/v0-PH-17/card.md（中文）](phases/v0-PH-17/card.md)
