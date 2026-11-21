# Language level 1a: typing, evaluation and lowering

Normative. Syntax: `level_one_a_grammar.md`. Messages: `level_one_a_diagnostics.md` (keys such as `const.cycle` are catalogue keys). Hooks named here are defined in `../parts/ladder/contracts/LADDER_INTERFACES.md`. Byte sequences are in `ladder_templates.table` (each row assembled and decoded with GNU `as`/`objdump`). All statements about level 0 were checked against the bootstrap compiler built by `sh build_chain.sh` (examples at the end).

## 1. Unit and level (F1.01, F1.02)

| Rule | Statement |
| :--- | :--- |
| `unit.order` | Units are loaded depth first from the root. A unit is lexed completely (lexical errors of the root come first), then its `$import` statements are opened in source order. A unit that is already loaded is skipped (once only). The unit order is the post-order: dependencies before importers, the root last. Token order, declaration order and therefore function layout order follow the unit order. |
| `unit.merge` | The compiler sees one token stream: the tokens of the units in unit order, without `$import`, `$export` statements and without the end-of-file tokens of all but the last unit. Every token keeps its unit number, so a diagnostic names the file and the line of the token. The source name of the root is `argv[1]` verbatim; of an imported unit the normalized path (below). |
| `unit.path` | `./a/b` and `../a/b` are relative to the directory of the importing unit (the text up to and including its last `/`, empty if none); `$name::a::b` is `<DIR>/a/b` for the entry `--root name=DIR` (repeatable, at most 16, a later entry with the same name wins; an unknown name is `import.root`). `.vtra` is appended to the file part. A tail `::Symbol` after the file part of a relative path is ignored. `as`, `{ }`, `$std`, `$lib` roots: `import.form`. The joined text is normalized lexically: `.` segments and repeated `/` removed, `x/..` pairs removed (a leading `..` that cannot be removed stays). Two spellings of one file are one unit iff their normalized texts are equal; symbolic links are not resolved. |
| `unit.cycle` | A path that is being loaded when it is imported again is `import.cycle` at the import. A missing or unreadable file is `ERR_BOOT_006` `import.read` with the errno, at the import's line in the importing unit. |
| `unit.main` | `main` may be defined in any unit; there is exactly one (the level-0 rules `function is defined twice` and `function main is not defined` apply to the merged stream). |
| `unit.level` | An imported unit with a pragma different from the effective level is `unit.level` at the pragma's line in that unit. |

## 2. Types (F1.04, F1.05)

Type kinds (`TY_*`): the eight of level 0 keep their numbers; `int8 int16 int32 uint16 uint32` are new kinds; `usize` and `isize` resolve to `uint64` and `int64`. Widths: 8, 16, 32, 64 bits; bool is a 0/1 value of width 8 unsigned; `ptr` and struct values are 64-bit unsigned.

| Rule | Statement |
| :--- | :--- |
| `typ1.canon` | A value stored in a slot of a sized type is canonical (extended). Narrowing = truncate to the width, then zero-extend (unsigned) or sign-extend (signed). |
| `typ1.sites` | Narrowing sites: `$var` and inferred `$var` initializer, assignment and compound assignment to a local, parameter or field, `$ret` in a function with a sized return type, the callee's parameter prologue, and `as`. `bool` and `uint8` keep their level-0 narrowing; all five new kinds narrow at the same sites. Intermediate results are not narrowed. |
| `typ1.signed` | A decision "signed" (comparisons, `//`, `%`) holds iff the effective type kind is `int8 int16 int32 int64`; "arithmetic shift" iff the left operand's own kind is one of them or a literal. For level-0 kinds this is identical to level 0. |
| `typ1.unary` | `-e` and `~e`: operand kind `bool uint8 uint16 uint32` gives `int64`; every other kind (including `int8 int16 int32`) keeps its type; a literal stays a literal. `!e` is bool. |
| `typ1.binary` | Result types as level 0 (`at_binary`): effective type for `+ - * & | ^ // %`, left type for shifts, bool for comparisons and `&&`/`||`. `ptr` rules unchanged. |
| `typ1.convert` | Implicit conversion at a store site (initializer, assignment, `$ret`, call argument, field assignment) from source type S to target type T is accepted iff: T = S; or S is a flexible literal (a literal outside the range of a **new** kind is `sized.literal`; for `uint8`, `bool`, `int64`, `uint64` the level-0 silent narrowing stays); or both are integer kinds of the same signedness and width(S) <= width(T); or both are in the level-0 set {int64, uint64, uint8, bool, ptr, struct} (permissive, as at level 0); or S is bool and T any integer kind. Everything else is `sized.narrowing` (`E1042 ...`). The check is skipped for compound assignment (the operation's type is the target's type). The check is off at level 0 and when `sized` is off. A call argument is checked against the parameter type recorded by the pre-scan. |
| `typ1.cast` | `e as T` is legal iff the source is an integer kind, bool, ptr, struct or a literal, and T is an integer kind, ptr or a struct; `as bool` and `as void` are `cast.invalid`. Integer to integer: truncate to width(T), extend by T's signedness (to a 64-bit target: the canonical value unchanged; a signed narrow source stays sign-extended, so `-1i8 as uint64` is 2^64-1). bool to integer: the 0/1 value. Integer to ptr and ptr or struct to integer or ptr: identity, then the narrowing of T. A literal is cast without a range error (`300 as uint8` is 44). The result type is T (never a literal). |
| `typ1.infer` | `$var: x <- e;` declares x with the type of e: a flexible literal gives `int64`; `true`/`false`/comparisons give bool; sized, ptr and struct types are kept; a void call is `void is not a valid variable type` (level-0 text). The initializer is narrowed as the explicit form `$var: T x <- e;` would. The conversion check of `typ1.convert` is trivially satisfied. |
| `typ1.const` | A reference to a constant is a node of the constant's declared type (not a flexible literal) holding the value; it behaves like a variable of that type for typing decisions, and generates the same bytes as the literal of that value (`cg_int`). |

## 3. Constants (F1.03)

| Rule | Statement |
| :--- | :--- |
| `const.decl` | `$const: T NAME <- cexpr;` (or `T:NAME`). T is an integer kind, bool (`const.type` otherwise). Constants are globals: they share the name space with functions, structs and buffers (`name is already declared` etc.), are visible in every unit and in every function; a local may shadow a constant like a buffer. They may be declared in any order; the pre-scan registers name and type, the value is computed on first use (or at the declaration by the main pass), exactly once. |
| `const.operands` | Literals (integer with or without suffix, character, true, false), other constants, parentheses, `as`, the operators of the runtime grammar. Anything else (a local, buffer, function call, string, `$sys_*`) is `const.notconst`. |
| `const.eval` | Evaluation uses the typing and arithmetic of run-time expressions (effective type, literal adoption, signed/unsigned decisions of `typ1.signed`, 64-bit wrap, `//` and `%` floor, shift counts mod 64, logical operators yielding 0/1, `&&`/`||` evaluate both sides: constant expressions have no side effects) and no narrowing of intermediate results. `as T` narrows. |
| `const.range` | The final value must fit the declared type: signed T of width W: the 64-bit pattern read as signed lies in -2^(W-1)..2^(W-1)-1; unsigned T of width W < 64: pattern < 2^W; `int64`, `uint64`: any pattern; bool: 0 or 1. Otherwise `const.range` (there is no silent narrowing in a constant). |
| `const.div` | `//` or `%` by zero, and `INT64_MIN` by -1 in a signed operation, are `const.div`. |
| `const.cycle` | A constant whose evaluation re-enters itself is `const.cycle`, reported at the line of the reference that closes the cycle. |
| `const.uses` | A constant name may stand wherever an integer literal of its type may: expressions, `$buf` sizes (`$buf[uint8:N]`, size >= 1 and the 4 GiB bound of level 0 apply to the value), `$case` labels, other constants. A constant is not an lvalue (`the left side of <- must be a variable or a struct field`), not callable (`called name is not a function`), `addr_of(N)` is the level-0 message. |
| `const.order` | Errors surface in source order of the main pass; a constant used before its declaration is evaluated at the first use (error line = the line of the offending token inside the initializer). A lenient evaluation (pre-scan) never reports: a failure leaves the buffer unregistered and the main pass reports it. |

## 4. Literals (F1.06)

Character literals and `..` are specified lexically. Typing: `'x'` is a flexible literal; a suffixed integer has the suffix type; `"..."`, `b"..."`, `c"..."` all have type `ptr` at this rung and evaluate to the address of the decoded bytes followed by one NUL byte in the data pool (appended in source order like every string, no merging). The typed forms (`str`, byte slice) arrive with typed memory and must keep programs of this rung valid (they decay to `ptr`).

## 5. Statements

### 5.1 Compound assignment (F1.07)

`L op= e;` is exactly `L <- L op e;`: same typing (`at_binary(op, type(L), type(e))`), same bytes (the left operand is loaded first, then `e`, then the operator; narrowing and the store by the target type). `L` is a local, a parameter or `s.f` (the only lvalues of this rung, so single evaluation of the address is vacuous; the evaluation order is left value, then `e`). `L` that is not assignable gives the level-0 message `the left side of <- must be a variable or a struct field`. It is a statement, not an expression.

### 5.2 `$loop` and `$for` (F1.09)

`$loop block`: executes the block forever; `$break` leaves, `$continue` jumps to the top. It counts as a loop for the depth limit and for `$break`/`$continue`.

`$for (i in a .. b) block` and `..=`:

1. `a` is evaluated, then `b`, each once, in that order, before the first test. `b` is kept in a hidden frame slot (full 64 bits, not narrowed).
2. The loop variable `i` is a new local visible in the block only (the level-0 no-shadowing rule applies to its name). Its type T: the type of `a` unless `a` is a flexible literal, then the type of `b` unless that is a literal too, then `int64`; if both are typed and `b` is a wider integer kind than `a`, T is the type of `b`. `i` is initialized with `a` narrowed to T and is an ordinary local: the body may assign it.
3. Test (at the top of every iteration): `i < end` (half-open) or `i <= end` (inclusive) with the signed/unsigned decision of T (`typ1.signed`). When false the loop ends.
4. After the body (and at `$continue`): half-open: `i <- i + 1` (narrowed to T); inclusive: if `i == end` the loop ends, else `i <- i + 1`. So `$for (i in 0u8..=255u8)` terminates and `..=` at the type maximum is safe; a half-open bound beyond T's range runs forever (a literal bound that does not fit T is `for.range`).
5. `$break` leaves the loop; `$continue` goes to step 4.

Two frame slots are consumed per `$for`, `i` first, the hidden end second, allocated in tree order like `$var` slots.

### 5.3 `$switch` (F1.10)

1. The scrutinee is evaluated once; its type must be an integer kind, bool or ptr (`switch.value` otherwise). It stays in `rax` while the labels are tested.
2. Labels are constant expressions (`cexpr`); `lo .. hi` is inclusive; every label value must fit the scrutinee's type (`case.range`, the check of `const.range` for the scrutinee type; for a literal-typed scrutinee `int64`); `lo` greater than `hi` in the scrutinee's order is `case.empty`. Order comparisons use the signedness of the scrutinee type.
3. A label equal to or overlapping a label of an earlier arm or of the same arm is `case.overlap` at the later label.
4. Labels are tested in source order, arm by arm; the first match runs its block and then the code after the `$switch`. No fall through. If none matches the `else` block runs when present. `else` may appear once, last (`switch.else`); a switch without `else` and without a match does nothing. An empty switch evaluates the scrutinee only.
5. Lowering never uses a jump table (byte contract): chain of compares, see 7.
6. `$break`/`$continue` in an arm refer to the enclosing loop (error as level 0 when there is none). `$ret` and `$var` in arms behave as in `$if` blocks (each arm is a scope).

### 5.4 Traps (F1.12)

| Statement | Behaviour |
| :--- | :--- |
| `$panic(e);` | `e` is evaluated (any expression; it must be the address of a NUL-terminated byte string, typically a string literal; no type check). The program writes `vetra: panic: ` then the bytes up to the first NUL, then LF, to descriptor 2 and exits with status 1. No source location is printed. |
| `$assert(c, m);` | `c` is evaluated; when it is zero, `m` is evaluated and the program panics as above with `m`; otherwise `m` is not evaluated. |
| `$unreachable();` | writes `vetra: runtime trap (unreachable)` and LF to descriptor 2, exit status 1. |

The statements do not return; the compiler performs no flow analysis (a non-void function still ends with `$ret`).

### 5.5 More than 6 parameters (F1.11)

Up to 255 parameters and 255 arguments at level >= 1a (the messages `more than 6 parameters` / `more than 6 call arguments` remain at level 0). Arguments are evaluated left to right; the first six travel in `rdi rsi rdx rcx r8 r9`, argument k >= 7 at `[rsp + 8*(k-7)]` at the `call`, which the caller removes after the call. The callee copies stack parameter k (0-based index i >= 6, at `[rbp + 16 + 8*(i-6)]`) into frame slot i in its prologue (after the register spills, in order, with the usual narrowing), so every access to a parameter uses the slot rule of level 0 (`OD-07`). `main` with more than 6 parameters is accepted; its extra parameters hold whatever the start stub left on the stack.

## 6. Evaluation order summary

Binary operators: left, then right. Calls: arguments left to right. `$for`: `a`, `b`. Compound assignment: left value, then `e`. `$switch`: scrutinee, then labels in source order (constants). `$assert`: condition, then (only on failure) message. Constants: demand order (no observable effect).

## 7. Lowering

Existing hooks are reused wherever the byte sequence equals the sequence of the written-out level-0 form.

| Construct | Hook sequence |
| :--- | :--- |
| `L op= e` | as `L <- L op e`: `cg_local_load`/`cg_field_load`, `cg_binary_begin`, e, `cg_binary_end`, `cg_narrow`, `cg_local_store`/`cg_field_store` |
| constant reference, character literal | `cg_int(value)` |
| `e as T` | e; `cg_narrow(kind of T)` (no hook for 64-bit and ptr targets) |
| `cg_narrow` for new kinds | `xg_narrow` templates of `ladder_templates.table` (`narrow_*`) |
| inferred `$var` | as `$var` with the inferred type |
| `$loop` | `xg_loop_open()`; statements; `xg_loop_close()` (`jmp` to the head; `$break` chain lands after it; `$continue` jumps to the head) |
| `$for` | `a` (narrow, store slot i via `cg_slot_new`), `b` (store hidden slot via `cg_slot_new`); `xg_for_open()`; `cg_local_load(i)`, `cg_binary_begin()`, `cg_local_load(end)`, `cg_binary_end(BOP_LT or BOP_LE, signed)`; `xg_for_test()`; body; `xg_for_next()` (the `$continue` target); inclusive only: `cg_local_load(i)`, `cg_binary_begin()`, `cg_local_load(end)`, `cg_binary_end(BOP_EQ, 0)`, `xg_for_last()`; then `cg_local_load(i)`, `cg_binary_begin()`, `cg_int(1)`, `cg_binary_end(BOP_ADD, 0)`, `cg_narrow(K(T))`, `cg_local_store(i)`; `xg_for_close()` |
| `$switch` | scrutinee; `xg_switch_open(narms, signed)`; for each arm k, label: `xg_switch_label(k, lo, hi)`; `xg_switch_dispatch_end()`; for each arm k: `xg_switch_arm(k)`, block, `xg_switch_arm_end()`; else: `xg_switch_else()`, block; `xg_switch_close()` |
| `$panic(e)` | e; `xg_panic()` (`jmp` to the panic stub, address in `rax`) |
| `$assert(c, m)` | c; `xg_assert_open()` (`test rax,rax ; jne skip`); m; `xg_panic()`; `xg_assert_close()` (skip lands) |
| `$unreachable()` | `xg_unreachable()` (`jmp` to the unreachable stub) |
| call with n > 6 | `xg_call_open(n)` (before the first argument: allocate the stack argument area incl. alignment pad); each argument e_i: e_i then `cg_call_arg()` for i <= 6, or `xg_call_stack_arg(i)` for i >= 7 (store at the area); `xg_call(label, n)` (pop register arguments, `call`, free the area) |
| parameter i >= 6 | `cg_fn_param(i, kind)` extended: `mov rax,[rbp+16+8*(i-6)]` then spill to slot i, then the usual narrowing |

The stubs (`rs_`) are appended after the last function, only when referenced, in the order panic then unreachable; both are reached by `jmp rel32` chains resolved at the end of the compilation, so a level-0 program (which references none) is byte identical. Alignment of the stack argument area: at open time with `t` temporaries pending and `s = n - 6` stack arguments, `pad = (t + s) & 1` and the area is `8*(s + pad)` bytes (`sub rsp, imm8`); the arguments occupy the low slots, the pad the highest; `cg_depth` is raised by `s + pad` for the duration so the ordinary pad rule of `cg_call` finds an even count.

`$switch` compare shapes (rax = scrutinee; rcx scratch): label value fits a sign-extended 32-bit immediate: `cmp rax, imm32` else `mov rcx, imm64 ; cmp rax, rcx`; single label: `je arm`; range: signed `cmp lo ; jl next ; cmp hi ; jle arm ; next:`, unsigned `jb` and `jbe`; all jumps `rel32`.

## 8. Interaction with level 0 and verified current behaviour

At level 0 (checked with the built bootstrap compiler): `$lang: 1;` gives `unknown $-keyword` at line 1; `$var: int32 x <- 1;` gives `unsupported Language-1 type: int32`; `$const`, `$import`, `$panic`, `$switch` give `unknown $-keyword`; `'a'` gives `invalid character in source`; `x += 1;` gives `'=' is not an operator in Vetra-0; use <- to assign and == to compare`; `$var: x <- 1;` gives `unknown type name`; seven parameters give `more than 6 parameters`; `3 as int64` and `3 as;` give `expected ';'`; `1u8` gives `malformed integer literal`; a local named like a function is accepted (value 5 returned in the probe), which is why `OD-22` overrides the earlier design note. All of these stay as they are at level 0.

Hooks are guarded by the effective level and the feature mask: with level 0 each hook returns before reading anything but the level slot. The new back end paths are reached only from nodes the level-0 front end cannot build. The differential layer (`tests/platform/vdk/compiler/differential`) and the three-generation chain therefore stay green; the ladder corpus adds the level-1a suites on top (`ladder_levels`).
