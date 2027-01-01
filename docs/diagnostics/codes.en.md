# Diagnostic code registry (LANG-25)

> English · [中文](codes.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Status: minimal implementation (v1.2 subset)**. Corresponds to [LANG-25（中文）](../../issues/lang/lang-25-diagnostic-code-registry.md);
> the table is the single source of truth, and `test/docs/check-docs.py` verifies that this
> document matches the set of code literals in the source, with no duplicates and a legal format.
> This document registers only codes that are **implemented and wired in**; diagnostics not yet
> wired in are not given invented codes.

## Contents

- [1 Code scheme](#1-code-scheme)
- [2 Dual-channel contract](#2-dual-channel-contract)
- [3 Code table](#3-code-table)
- [4 Extension and duplicate-check rules](#4-extension-and-duplicate-check-rules)
- [5 Boundaries and non-goals](#5-boundaries-and-non-goals)

## 1 Code scheme

Format: `E-<domain>-<three-digit number>` / `W-<domain>-<three-digit number>`.

| Segment | Rule |
| --- | --- |
| Prefix | `E` = error by default, `W` = warning by default; this is the **default severity of the compile/build mode**, and `ct check` may still raise the same code to `error` under its existing policy without changing the code itself |
| Domain | Uppercase with underscores; currently `PARSE` / `DRIVER` / `LOWER` / `TYPE` / `TRAIT` / `NAME` / `MEM` / `LANG` / `IR` |
| Number | `001`–`899` are concrete codes; `999` is the **domain's catch-all for unclassified diagnostics**, at most one per domain |
| Stability | Codes are only appended, never renumbered or reused; when a diagnostic is deleted, its code is marked `retired` and the row is kept, and the number stays permanently vacant |

## 2 Dual-channel contract

| Channel | Behaviour |
| --- | --- |
| Default text | **Byte-for-byte unchanged**: no code is emitted (the LANG-10 snapshot gate still compares the original bytes) |
| `--diag-codes` text | ` [<code>]` is appended at the end of the line; position, level and message text do not move |
| `--diagnostics=json` | Every record **must carry** `"code":"<code>"`; the parse-error document and the warning document share the same name and value |
| Shared object | Text and JSON take their values from the same `ct_diag_code_for_error()` / `ct_diag_warn_code()`; building the strings separately is forbidden |

Example (the same warning):

```console
$ ct-ast --diag-codes prog.ct -o /tmp/x.c
prog.ct:4: warning: potential leak: 'p' (S*) allocated but never deleted [W-MEM-001]
$ ct-ast --diagnostics=json prog.ct -o /tmp/x.c
{"warnings":[{"code":"W-MEM-001","type":"potential_leak",...}]}
```

## 3 Code table

| code | default level | meaning | first version | sample | corresponding test |
| --- | --- | --- | --- | --- | --- |
| E-PARSE-001 | error | The syntactic structure does not hold (generic token mismatch) | v0.88.3+ (unreleased) | `error: unexpected token` | test/ast/p_lang25.sh |
| E-PARSE-002 | error | An expression is required where an expression is missing | v0.88.3+ (unreleased) | `error: expected an expression` | test/ast/p_lang25.sh |
| E-PARSE-004 | error | Reference to an undeclared variable | v0.88.3+ (unreleased) | `error: use of an undeclared variable` | test/ast/p_lang25.sh |
| E-PARSE-006 | error | Control transfer inside a `defer` body | v0.88.3+ (unreleased) | `error: a defer block cannot transfer control` | test/ast/p38_defer_control.ct |
| E-PARSE-007 | error | Control transfer inside an `errdefer` body | v0.88.3+ (unreleased) | `error: an errdefer block cannot transfer control` | test/ast/errors/p40_errdefer_control |
| E-PARSE-008 | error | `break` outside a loop or switch | v0.88.3+ (unreleased) | `error: break is only allowed in a loop or switch` | test/ast/p_lang25.sh |
| E-PARSE-009 | error | `continue` outside a loop | v0.88.3+ (unreleased) | `error: continue is only allowed in a loop` | test/ast/p_lang25.sh |
| E-PARSE-010 | error | Unreachable statement after a jump | v0.88.3+ (unreleased) | `error: unreachable code after a jump` | test/ast/p_lang25.sh |
| E-PARSE-011 | error | auto-drop needs the `}` at the start of a line | v0.88.3+ (unreleased) | `error: auto-drop requires the closing '}' at the start of a line` | test/ast/p_lang25.sh, test/modules/autodrop_layout |
| E-PARSE-012 | error | `goto` crosses a block with `defer` | v0.88.3+ (unreleased) | `error: a goto cannot cross a block with defer` | test/ast/errors/p38_goto_cross.ct |
| E-PARSE-013 | error | `errdefer` rolls back an `own` object | v0.88.3+ (unreleased) | `error: an own object cannot be rolled back by errdefer` | test/ast/errors/p40_errdefer_own |
| E-PARSE-014 | error | A closure escapes through `return` | v0.88.3+ (unreleased) | `error: a closure cannot escape through 'return'` | test/ast/p_lang25.sh |
| E-PARSE-015 | error | The source contains an embedded NUL byte (SEC-21/F19a) | v1.2.0+ (unreleased) | `error: the source contains an embedded NUL byte` | test/ast/p_sec19a.sh |
| E-PARSE-016 | error | A block comment is not closed before EOF (SEC-21/F19a) | v1.2.0+ (unreleased) | `error: an unterminated block comment reaches the end of the file` | test/ast/p_sec19a.sh |
| E-PARSE-017 | error | A literal contains a bare newline (SEC-22/F19a) | v1.2.0+ (unreleased) | `error: a string or character literal contains a bare newline; use '\n'` | test/ast/p_sec19a.sh |
| E-PARSE-018 | error | A literal contains two `?` characters, which C may read as a trigraph (SEC-22/F19a) | v1.2.0+ (unreleased) | `error: a literal contains two '?' characters, which C may read as a trigraph; escape one` | test/ast/p_sec19a.sh |
| E-PARSE-019 | error | A string or character literal is not closed before EOF (SEC-21/F19a) | v1.2.0+ (unreleased) | `error: an unterminated string or character literal reaches the end of the file` | test/ast/p_sec19a.sh |
| E-PARSE-020 | error | An integer literal does not fit `long` (SEC-21/F19a) | v1.2.0+ (unreleased) | `error: an integer literal is too large for 'long'` | test/ast/p_sec19a.sh |
| E-PARSE-021 | error | A declaration name is a C keyword, standard macro or GNU spelling (SEC-22/F19a) | v1.2.0+ (unreleased) | `error: identifier is a C keyword or standard macro; rename it` | test/ast/p_sec19a.sh, test/ast/p_sec22.sh |
| E-PARSE-022 | error | Two source names generate one C name (SEC-22/F19a) | v1.2.0+ (unreleased) | `error: 'a::b::c' and 'a_b_c' both generate the C name 'a_b_c' (first at x.ct:1); rename one` | test/ast/p_sec22.sh |
| E-PARSE-023 | error | A range bound is out of range (SEC-21/F19a) | v1.2.0+ (unreleased) | `error: a range bound is out of range` | test/ast/p_sec19a.sh |
| E-PARSE-024 | error | An explicit `unsafe` block cannot be the body of a brace-less control structure (LANG-71 S1b) | v1.9.0+ (unreleased) | `error: an unsafe block cannot be the body of a brace-less 'if'; add braces around the body` | test/ast/lang71_unsafe.sh |
| E-TYPE-001 | error | A `use Drop` handle is forged with an aggregate literal (SEC-17/F06) | v1.2.0+ (unreleased) | `error: a handle cannot be initialized by a brace list` | test/security/cases/agg_string.ct |
| E-TYPE-002 | error | An aggregate initializer contains a method call: a flat positional local is supported (LANG-45 S1b); unsupported forms are refused here (S1a) | v1.2.0+ (unreleased) | `error: an aggregate initializer with a method call is not supported yet; assign each field after the declaration` | test/ast/lang45_agginit_call.sh, test/ast/p_lang45.sh |
| E-TYPE-003 | error | LANG-57: an exported function return/parameter, or an exported `pub struct` field, uses a non-`pub` ADT/struct by value (directly or through a by-value generic instance such as `Vec` / `Map`); declare it `pub` or move the use off the exported surface | v1.3.6+ (unreleased) | `error: exported function 'make_vals' uses non-pub type 'Val'; declare 'Val' pub or move this use off the exported surface` | test/ast/lang57_export_diag.sh |
| E-TYPE-004 | error | LANG-57: the static type of a `match` subject expression cannot be inferred (for example a conditional expression); bind it to an intermediate value first | v1.3.6+ (unreleased) | `error: cannot determine the type of the match subject` | test/ast/lang57_export_diag.sh |
| E-PARSE-999 | error | Catch-all for unclassified parse/semantic errors | v0.88.3+ (unreleased) | `error: unclosed #ct-raw (expected #ct-endraw)` | test/ast/p_lang25.sh |
| E-DRIVER-001 | error | An import cannot be resolved | v0.88.3+ (unreleased) | `error: cannot resolve import 'x/Y'` | test/ast/p_lang25.sh |
| E-DRIVER-002 | error | The input file cannot be opened | v0.88.3+ (unreleased) | `ctc: cannot open the input file` | test/ast/p_lang25.sh |
| E-DRIVER-003 | error | A `.m.ct` unit produces no output | v0.88.3+ (unreleased) | `ctc: a .m.ct unit produces no output` | test/ast/p_lang25.sh |
| E-DRIVER-004 | error | The output file or output directory cannot be written or created | v0.88.3+ (unreleased) | `ctc: cannot write ...` | test/ast/p_lang25.sh |
| E-LOWER-001 | error | A temporary receiver is not at the start of a statement/assignment and cannot be safely materialised | v0.88.3+ (unreleased) | `error: a method call on a temporary is only allowed at the start of a statement or of an assignment` | test/ast/p_lang25.sh |
| E-LOWER-002 | error | (retired) Since S1a-0 C1 MAX_HOISTS grows dynamically; there is no "too many hoists" cap | v0.88.3+ (unreleased) | `error: too many hoisted receivers in one statement` (no emitting path) | — |
| E-LOWER-003 | error | A conditional expression cannot be lifted to C99 statements: an uninferable temporary type, a `do-while` condition, a `for` initialiser/step, and the other extreme shapes | v1.3.1+ (unreleased) | `error: cannot lift a conditional expression to C99: ...` | test/ast/sh131_portability.sh |
| E-LOWER-004 | error | SH-111 I1: cleanup-edge shape / control transfer / cycles | v0.88.3+ (unreleased) | `error: lowering invariant I1: ...` | test/ast/p111_invariants.sh |
| E-LOWER-005 | error | SH-111 I2: a defer on the same edge is later than the release | v0.88.3+ (unreleased) | `error: lowering invariant I2: ...` | test/ast/p111_invariants.sh |
| E-LOWER-006 | error | SH-111 I3: an errdefer appears on a normal exit | v0.88.3+ (unreleased) | `error: lowering invariant I3: ...` | test/ast/p111_invariants.sh |
| E-LOWER-007 | error | SH-111 I4: a receiver temporary is missing or duplicated | v0.88.3+ (unreleased) | `error: lowering invariant I4: ...` | test/ast/p111_invariants.sh |
| E-LANG-001 | error | LANG-36: a whole-struct copy would shallow-copy an owning `String` field — assignment (local / global / member / deref / index target), declaration initialiser (including a `for` initialiser), and a non-local `return` from a parameter / global / field / deref / index place; a local `return` is a move and is not reported (an arm of a conditional / comma does not get that move); the right-hand-side place test is recursive (a conditional takes both arms, a comma takes its last operand); the instance method body of a built-in `Vec` / `Map` is container glue and exempt (scoped per method body, not spread to the rest of the unit or to later units) | v1.2.0+ (unreleased) | `error: whole-struct assignment would shallow-copy its owning String field; copy each owning field explicitly (for example dst.s = src.s.copy())`; the return form is `whole-struct return would shallow-copy …` | test/ast/lang36_s2.sh |
| E-MEM-001 | error | REQ-MEM-2: a parameter not marked `borrow` is written to a global/field/container (call site) | v1.2.0+ (unreleased) | `error: call to 'put': parameter 'c' is stored outside the call (write at line 4); declare the parameter 'borrow'` | test/ast/errors/mem2_n1_write_global.ct |
| E-IR-101 | error | TIR V1: an expression/declaration lacks a `TypeId`, or a type parameter escapes the template body (`v1.2.0+` unreleased) | v1.2.0+ (unreleased) | `error: TIR expression has no type id` | test/ir/run.sh |
| E-IR-102 | error | TIR V2: illegal value category (assignment target / `++`/`--` / address-of requires a place) | v1.2.0+ (unreleased) | `error: assignment target is not a place` | test/ir/run.sh |
| E-IR-103 | error | TIR V3: a call has no resolved target, or a virtual slot does not belong to the receiver trait, or a recipe has no key | v1.2.0+ (unreleased) | `error: call has no resolved target` | test/ir/run.sh |
| E-IR-104 | error | TIR V4: an instance lacks a template/argument, or the instance closure is cyclic | v1.2.0+ (unreleased) | `error: instance has no open template` | test/ir/run.sh |
| E-IR-105 | error | LIR V5: a temporary is undeclared, duplicated, or used in a block it does not belong to | v1.2.0+ (unreleased) | `error: a temporary is used outside its declaring block` | test/ir/run.sh |
| E-IR-106 | error | LIR V6: the exit cleanup set disagrees with exit() recomputed per §4.3 | v1.2.0+ (unreleased) | `error: the cleanup set does not match the recomputed exit order` | test/ir/run.sh |
| E-IR-107 | error | LIR V7: an errdefer appears on a normal edge, or the same exit has duplicate cleanup entries | v1.2.0+ (unreleased) | `error: an errdefer runs on a normal exit` | test/ir/run.sh |
| E-IR-108 | error | LIR V8: the same exit drops/releases twice, or a drop names an undeclared object | v1.2.0+ (unreleased) | `error: the exit drops the same object twice` | test/ir/run.sh |
| E-IR-109 | error | LIR V9: an illegal terminator, a missing jump target, break/continue pointing at a non-loop block, or a `void` function returning a value | v1.2.0+ (unreleased) | `error: terminator jumps to a block that does not exist` | test/ir/run.sh |
| E-IR-110 | error | LIR V10: empty raw C behaviour, an illegal origin, or untrusted raw C naming a compiler-local helper | v1.2.0+ (unreleased) | `error: untrusted raw C names a compiler-local helper` | test/ir/run.sh |
| W-TYPE-001 | warning | The argument count does not match the signature; `ct check` raises it to error | v0.88.3+ (unreleased) | `warning: arity mismatch: 'f' takes 2 argument(s), 1 given` | test/ast/p_lang25.sh |
| W-TYPE-002 | warning | The argument type does not match the signature; `ct check` raises it to error | v0.88.3+ (unreleased) | `warning: type mismatch: 'f' argument 1: ...` | test/ast/p_lang25.sh |
| E-LANG-005 | error | LANG-67 M2: Ct 1.x does not provide `Arc<T>` / `Weak<T>` (those land in 2.0); `Rc<T>` is a silent alias | v1.8.1+ (unreleased) | `error: 'Arc<T>' is not available in Ct 1.x; it lands in 2.0` (`Weak` likewise) | test/ast/lang67_rc_alias.sh |
| E-LANG-002 | error | LANG-77 / LANG-71 U1: a strict unit calling a `.m.ct` mapping method must be inside an `unsafe` block/function (the error form under `--unsafe-level=error`) | v1.9.0+ (unreleased) | `error: a call to the C mapping 'len' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| E-LANG-003 | error | LANG-77 / LANG-71 U2: a strict unit calling an `unsafe`-declared Ct function must be inside an `unsafe` block/function (the error form under `--unsafe-level=error`) | v1.9.0+ (unreleased) | `error: a call to the unsafe function 'danger' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| E-LANG-004 | error | LANG-77 / LANG-71 U3: a strict unit cast from `void *`/integer to a pointer must be inside an `unsafe` block/function (literal `0` excepted; the error form under `--unsafe-level=error`) | v1.9.0+ (unreleased) | `error: a cast from 'void *' to 'struct S *' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| W-TYPE-003 | warning | An interface value borrows an automatic-storage local and is stored in a longer-lived container (LANG-46); `ct check` raises it to error | v1.2.0+ (unreleased) | `warning: interface value of the local 'l' is stored where it outlives this frame ...` | test/ast/lang46_iface_escape.sh |
| W-TRAIT-001 | warning | Two traits declare a method with the same name; the first in `use` order wins | v0.88.3+ (unreleased) | `warning: ambiguous method: 'f' declared by 'A' and 'B'` | test/ast/p_lang25.sh |
| W-TRAIT-002 | warning | The impl method signature disagrees with the trait | v0.88.3+ (unreleased) | `warning: signature mismatch: ...` | test/ast/p_lang25.sh |
| W-TRAIT-003 | warning | An own `methods` method has the same name as a `use`d trait method of the host: the own method wins and the trait method is shadowed (LANG-74); `ct check` raises it to error under its existing policy | v1.9.0+ (unreleased) | `warning: method 'f' is declared by trait 'T' and shadowed by the own method; the own method is used` | test/ast/lang74_methods.sh |
| W-NAME-001 | warning | An inner `loop` shadows the outer implicit counter | v0.88.3+ (unreleased) | `warning: inner loop shadows ...` | test/ast/p_lang25.sh |
| W-NAME-002 | warning | A declaration name is in the C implementation's reserved family (`__*` / `_[A-Z]*`, SEC-22/F19a) | v1.2.0+ (unreleased) | `warning: declaration name '__foo' is reserved for the C implementation` | test/ast/p_sec22.sh |
| W-DRIVER-001 | warning | The project `vendor/std` shadows the built-in container layer | v0.88.3+ (unreleased) | `warning: the built-in Vec/Map supersede ...` | test/ast/p_lang25.sh |
| W-MEM-001 | warning | Allocated but never freed | v0.88.3+ (unreleased) | `warning: potential leak: 'p' (S*) allocated but never deleted` | test/ast/p_lang25.sh |
| W-MEM-002 | warning | A possible leak on a conditional return path | v0.88.3+ (unreleased) | `warning: potential leak: ... may leak on a return path` | test/ast/p_lang25.sh |
| W-MEM-003 | warning | A borrowed pointer escapes through `return` | v0.88.3+ (unreleased) | `warning: a borrowed pointer escapes through 'return'` | test/ast/p_lang25.sh |
| W-MEM-004 | warning | A slice view escapes together with a local array | v0.88.3+ (unreleased) | `warning: slice escape: ...` | test/ast/p_lang25.sh |
| W-MEM-005 | warning | A `Box<X>` field forms a direct cycle | v0.88.3+ (unreleased) | `warning: ... direct cycle ...` | test/ast/p82_cycle.sh |
| W-MEM-006 | warning | A borrowed `Str` / `U16Str` view escapes | v0.88.3+ (unreleased) | `warning: borrowed 'Str' view escapes ...` | test/ast/p_lang25.sh |
| W-MEM-007 | warning | The direct-cycle analysis hit its 64-`Box<X>`-edges-per-struct window, so the result is incomplete (SH-128 FR-13); the row count no longer has a window (the graph is dynamic), and `ct check` / `leaks = error` raise it to error | v1.2.5+ | `warning: the direct-cycle analysis keeps at most 64 Box<X> edges per struct ...` | test/ast/p128_capacity.sh |
| W-LANG-001 | warning | `box<T>` deprecated alias (LANG-24); since LANG-24 Stage B it is a hard error and the warning path is unreachable (TEST-33 records it as dead) | v0.88.3+ (unreleased) | `warning: 'box<T>' is deprecated; write 'Box<T>'` | test/ast/p81_box/alias.ct |
| W-LANG-002 | warning | LANG-77 / LANG-71 U1: a strict unit calls a `.m.ct` mapping method; `--unsafe-level=error` turns it into `E-LANG-002`, and `ct check` does not escalate this family | v1.9.0+ (unreleased) | `warning: a call to the C mapping 'len' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| W-LANG-003 | warning | LANG-77 / LANG-71 U2: a strict unit calls an `unsafe`-declared Ct function; `--unsafe-level=error` turns it into `E-LANG-003`, and `ct check` does not escalate this family | v1.9.0+ (unreleased) | `warning: a call to the unsafe function 'danger' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |
| W-LANG-004 | warning | LANG-77 / LANG-71 U3: a strict unit casts `void *`/an integer to a pointer (literal `0` excepted); `--unsafe-level=error` turns it into `E-LANG-004`, and `ct check` does not escalate this family | v1.9.0+ (unreleased) | `warning: a cast from 'void *' to 'struct S *' must be inside an unsafe block or an unsafe function` | test/ast/lang71_unsafe.sh |

## 4 Extension and duplicate-check rules

1. **Register first, implement second**: a new code first adds one row to this table, then lands
   the string in the two mapping functions of `tool/diag/Diag.h.ct`; the two sets must be equal.
2. **Duplicate checking is a gate**: `test/docs/check-docs.py` asserts that this table has no
   duplicate code, a legal format, a consistent level prefix, no empty cell and at least 20 rows,
   and scans the code-literal set of `selfhost/ct-ast/**/*.ct` to be equal item by item with this
   document. One row missing, one row extra or a wrong case all turn red.
3. **No reuse**: when a code's meaning changes, add a new code; keep the old code and mark it
   `retired` in this table (a `retired` row is not deleted, but the source must no longer
   reference it).
4. **One batch at a time**: this table registers **74** wired-in codes across 9 domains
   (`E` 54 + `W` 20: PARSE 23, DRIVER 5, LOWER 7, IR 10, TYPE 7, LANG 9, MEM 8, NAME 2, TRAIT 3); existing diagnostics that are not mapped fall back to each domain's `999`, and new
   domains must not be invented.
5. **Tests**: every code has at least one re-runnable command (the last column of the table
   above); adding a code must add a positive or negative case in the same change, not just edit
   the document.

## 5 Boundaries and non-goals

- It does not change severities or exit codes; `--diag-codes` affects only the end of the text line.
- It does not make `--diag-codes` the default: the default text must match the LANG-10
  byte-for-byte snapshot.
- Parse/driver errors currently have no `sem_error` JSON channel (LANG-10 7b covers only the
  failures recorded in `ParseSupport`); the JSON `code` covers the two record kinds that already
  enter JSON (parse failure and warning store).
- No LSP and no diagnostic internationalisation; LSP field mapping is a later capability.
