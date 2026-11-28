# Interface polymorphism (Interface Polymorphism)

> English · [中文](polymorphism.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Nature: mechanism description (describing the status quo).** This document explains the
> semantics and syntax of "using a trait as a type and dispatching at run time to different
> `struct`s", corresponding to Phase 0.2 of [roadmap（中文）](roadmap.md); these capabilities **are
> implemented** (decisions D1–D7 in section 7). **Interface arrays and interface fields (boxing and
> dispatch of value fields / pointer fields at construction time) were completed on 2026-10-17**,
> pinned by `test/cases/28_iface_field.ct` and probes p01–p08 of `test/acceptance/run.sh`.
>
> Prerequisite: exits 1–8 of Phase 0 already hold (0.1.1–0.1.9), i.e. objects over "concrete,
> compile-time-known types" are fully usable.

---

## 1. Why the existing mechanisms are not enough

Today's dispatch is **static**: the compiler knows the receiver's concrete `struct` at the call
site, so it expands

```c
p.greet();                 // p: Person，Person use 了 Greeter
```

into

```c
p.__greeter_vptr->greet(&p);
```

Here `__greeter_vptr` is a field **embedded in `Person`**, whose offset is decided by `Person`'s
layout. The problem appears when "I do not know what type it is":

```c
void announce(??? who) { who.greet(); }   // 想接受任何有 Greeter 能力的东西
```

- Writing the parameter type as `void *` → there is no vtable, and `who->greet()` cannot be
  expanded;
- Because the vtable pointer **is hidden inside the object and its offset depends on the concrete
  type**, a bare `void *` cannot reach it;
- So "programming against an interface" (the same function accepting different implementations)
  simply cannot be written today.

**Conclusion**: interface polymorphism needs a new **value shape** that carries both "the object's
address" and "that object's vtable" at the same time. This is a **new feature**, not a bug fix (the
current behaviour does not silently produce bad C; it merely lacks this capability).

## 2. Core design: an interface value is a fat pointer

Generate one **interface value type** (a fat pointer) per trait:

```c
struct Greeter_iface {
    void *self;                        /* 指向具体对象 */
    struct Greeter_vtbl *vt;           /* 指向该对象的 Greeter vtable */
};
```

- `self` is a `void *`, matching the first parameter type of the methods in the vtable;
- `vt` points at the **existing** `<Struct>_<Trait>_vtable` (`&Person_Greeter_vtable`) and
  **changes nothing**: no existing struct layout, vptr naming or vtable naming;
- Interface values are passed by value (two machine words); copying copies "which object + which
  table".

## 3. Expansion rules for the three actions

### 3.1 Using a trait as a type

```c
Greeter g;                       // 变量
void announce(Greeter who);      // 参数
Greeter pick(void);              // 返回值（是否允许见 D4）
```

```c
struct Greeter_iface g;
void announce(struct Greeter_iface who);
struct Greeter_iface pick(void);
```

- A bare trait name in a **type position** is interpreted as the interface type and expands to
  `struct <Trait>_iface`.
- If a name is **both** a trait name and a struct name → ambiguity, `die` immediately (no guessing).

### 3.2 Boxing (concrete object → interface value)

```c
Person p = { .name = "Tom" };
Greeter g = p;                   // 值对象
Person *q = &p;
Greeter h = q;                   // 指针对象
```

```c
struct Person p = { .name = "Tom", .__greeter_vptr = &Person_Greeter_vtable };
struct Greeter_iface g = { (void *)&p, &Person_Greeter_vtable };
struct Person *q = &p;
struct Greeter_iface h = { (void *)q, &Person_Greeter_vtable };
```

- Boxing is just **aggregate initialisation**, with no helper function: `{ self, vt }`.
- `vt` is decided by **the static type of the right-hand side**: if the right side is
  `struct S *` → use `&S_<Trait>_vtable`; if it is `struct S` → `&S_<Trait>_vtable` and `self` takes
  the address.
- Precondition: `S` must `use` that trait; otherwise `die` (statically decidable).
- The target type is readable from the **declaration line**, so this boxing **needs no signature
  table**.

### 3.3 Dispatch (interface value → method call)

```c
g.greet();
g.greet_name("Jerry");
```

```c
g.vt->greet(g.self);
g.vt->greet_name(g.self, "Jerry");
```

- The first argument of `g.vt->m(...)` is always `g.self` (already in the vtable's `void *`
  parameter position, **no `&` is added**).
- Trigger condition: `g` is a variable/parameter/field of interface type, the member name is a
  method of that trait, and it is immediately followed by `(`.
- **Polymorphism happens here**: if `g` holds a `Person` it calls `Person_Greeter_greet`, if it
  holds a `Shop` it calls `Shop_Greeter_greet`, and the compiler does not need to know which.

### 3.4 Complete example (design intent)

```c
trait Greeter { void greet(); }
struct Person { char *name; } use Greeter;
struct Shop { char *name; } use Greeter;

impl Greeter for Person { void greet() { printf("hi %s\n", self->name); } }
impl Greeter for Shop   { void greet() { printf("shop %s\n", self->name); } }

void announce(Greeter who) {      /* 只依赖接口，不依赖具体类型 */
    who.greet();
}

int main(void) {
    Person p = { .name = "Tom" };
    Shop   s = { .name = "Mart" };
    announce(p);                  /* -> hi Tom */
    announce(s);                  /* -> shop Mart */
    return 0;
}
```

`announce` expands to `void announce(struct Greeter_iface who) { who.vt->greet(who.self); }`, and
the call sites box into `&Person_Greeter_vtable` / `&Shop_Greeter_vtable` respectively — **one
function, two implementations**.

## 4. Naming and artefacts

| New artefact | Rule | Example |
| --- | --- | --- |
| Interface value type | `<Trait>_iface` | `struct Greeter_iface` |

- **No existing naming is changed** (`<Trait>_vtbl`, `__<trait>_vptr`, `<Struct>_<Trait>_<method>`,
  `<Struct>_<Trait>_vtable`).
- The interface value type is a **type**, so like `<Trait>_vtbl` it is written into both the
  generated `.c` and `.h`.

## 5. Semantic boundaries (must be stated clearly in the documentation)

| Item | Semantics |
| --- | --- |
| Ownership | An interface value **only borrows** the object; it does not own or release it. The object's lifetime is the caller's responsibility (the same as a C pointer). |
| Dangling | The object dies before the interface value → dangling (as with a raw pointer). No reference counting / GC is introduced. |
| Downcast | **Not supported** (the fat pointer holds only `self` and `vt`, no type information). Only the one-way "concrete → interface" boxing exists. |
| Empty interface value | Allowed (e.g. an unassigned `Greeter g;` → `{0,0}`); dispatching on an empty value **crashes**, with no implicit null check. |
| Boxing target | The declaration line can decide the target type → implicit boxing; at a **function argument** the parameter type cannot be seen → automatic boxing depends on D3. |
| Across compilation units | Today `<Struct>_<Trait>_vtable` is `static`; if an interface value must cross `.c` files it has to become external linkage — **needed only for multi-file in Phase 1**, so Phase 0 within one file is unaffected. |

## 6. Relation to the Phase 0.1 construction semantics

- Boxing **does not write the vptr**: it only reads `&Person_Greeter_vtable` (a static table); the
  object's own vptr has already been written by the 0.1.6–0.1.8 construction semantics.
- Interface values therefore **do not** take part in "construction point" recursion: `Greeter g =
  p;` does not add anything to `p`.
- If an interface value is a **struct field** (`struct Holder { Greeter g; }`): the field is a fat
  pointer (two pointers wide) and its initialisation is likewise just aggregate initialisation;
  with `Holder h;` the field is `{0,0}` (whether this is allowed depends on D4/D7).

## 7. Decisions to confirm (the user must decide before landing)

| # | Question | Candidates | Impact |
| --- | --- | --- | --- |
| D1 | How should the interface type be written? | A. the bare trait name `Greeter g` (recommended, most readable; `die` when a trait/struct share a name)／B. explicit `Greeter_iface g` (unambiguous but verbose)／C. `dyn Greeter g` (a new keyword) | Decides the syntax surface and the lexical-conflict surface |
| D2 | Boxing form | A. implicit (inferred from the declaration target type, recommended) + B. also support an explicit fallback (e.g. `Greeter(p)`) | Decides whether explicit conversion syntax is introduced |
| D3 | Should a function **argument** be boxed automatically | A. not automatically, require it explicitly (`announce(Greeter(p))`)／B. build a **function signature table** and box automatically (`announce(p)`, recommended but heavier, depends on "definition before use") | Decides whether polymorphic functions get "zero ceremony" |
| D4 | Are interface **arrays / struct fields / return values** in scope | A. all of them／B. first only variables + parameters + local boxing (minimal)／C. variables + parameters + return values | Decides the interaction with 0.1.7 (arrays) |
| D5 | Should calling an empty interface value do an implicit null check | A. no (recommended, consistent with C, zero cost)／B. generate `if (g.vt) …` | Performance vs safety |
| D6 | Is the new artefact name `<Trait>_iface` confirmed | A. confirmed (same style as `<Trait>_vtbl`, recommended)／B. choose another | Once published, the name is a contract |
| D7 | Relation to "an object containing a nested object must be declared inside a function" | A. treat interface fields as ordinary (pointer-width) fields that do not trigger recursive construction (recommended)／B. special-case them | Keeps the Phase 0.1 construction rules simple |

**Decided (2026-10-11, confirmed by the user, taking the recommended option in each row)**: D1 = bare
trait name; D2 = implicit boxing + explicit `Greeter(p)` fallback; D3 = build the function signature
table and box automatically; D4 = variables + parameters + return values (interface arrays/fields
for now excluded); D5 = no implicit null check; D6 = confirm `<Trait>_iface`; D7 = interface fields
are ordinary fields.

**Landing implementation note** (0.2a–0.2d are implemented; the implementation wins):

1. The boxing artefact's shape is a **compound literal**
   `(struct Greeter_iface){ (void *)&p, &Person_Greeter_vtable }`; declarations, assignments,
   arguments and `return` share one boxer (`box_to_iface()`).
2. Boxing can act only on a **variable** or `&variable` (plus "a function call that already returns
   an interface value of the same kind"). When the type cannot be inferred from the expression it
   **reports an error and exits**, producing no bad C.
3. `g = ...;` (assignment), `return ...;` (return) and arguments all rely on **known type
   information**: assignment/return look at the variable or the current function's return type,
   arguments at the **function signature table** (hence the existing "definition before use" rule;
   when the signature is not visible at the call site, no boxing happens).
4. The function-definition line itself **does not box arguments** (otherwise the parameter list
   would be taken for a call) — if a single-line function body needs to box a concrete object, write
   it across several lines or box explicitly.
5. The type of an interface **field** is expanded to `struct <Trait>_iface` (compiles and is
   assignable) but **does not take part** in construction-point recursion; interface **arrays** are
   not supported for now and `die` at declaration.

## 8. Acceptance and testing requirements

- **Runtime cases (required)**: the same interface variable/parameter holds **two different
  structs** one after the other and prints each implementation's result; covering value-object
  boxing, pointer-object boxing, interface parameters and reassignment of interface variables.
- **Reverse verification**:
  - All 27 existing cases stay green (including the byte-identical `ctc ctc.c` pass-through);
  - Identifiers named `Greeter`, `g.vt` and the like in ordinary C do not conflict;
  - Using a concrete object as an interface without boxing must `die` and must not produce bad C.
- **Negative cases**: a `struct S` that does not `use` the trait yet is boxed → `die`; a trait /
  struct name clash → `die`.
- **Documentation**: the naming and expansion rules go into `docs/language-spec.md`; the
  transformation table in `README.md` is synchronised; editor syntax covers the new type.

## 9. Landing order (suggested)

```
0.2a 接口值类型 + 变量/参数类型展开 + 派发（g.m()）        ← 最小可用，先做
0.2b 隐式装箱（从声明目标类型推断）
0.2c （若 D3=B）函数签名表 + 实参自动装箱                  ← 让「多态函数」零仪式
0.2d （若 D4 放宽）接口数组 / 字段 / 返回值
```

## 10. Explicit non-goals

- No inheritance, virtual base classes, RTTI / `dynamic_cast`, or reflection.
- No generic structs / containers (`List<Greeter>`); generic **functions** landed in Phase 26
  (language-spec §4.48（中文）).
- No reference counting / GC; lifetime remains the caller's responsibility.
- The published vptr / vtable naming and existing struct layouts are not changed.
