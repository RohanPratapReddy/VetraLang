# 2. C, construct by construct (C89 to C23)

Dialect registry: `PGLM` carries `1` c11, `2` c17, `3` c23. C89 and C99 inputs are accepted in the provider's mode and recorded as dialect `1` with the original `-std=` kept in `RFRC` (proposal CCL-P21 asks for codes of their own). Base dialect: C17 plus the common C23 features.

Legend for **St**: `B` base subset, `X` extended (specified here, enabled after its tests), `R` refused.

## 2.1 Declarations, scopes and storage

| Construct | St | Lowering |
| :--- | :-: | :--- |
| block, file, function and prototype scope | B | resolved by the provider; no run-time form |
| `auto` (storage class), `register` | B | ordinary local; `register` has no effect |
| `static` local | B | module global with a mangled private name; constant initialiser in `CNST`/`DATA` |
| `static` at file scope, `extern` | B | Section 1.7 |
| `typedef` | B | erased; chain kept in `RFRC` `0x22` |
| `const` object with static storage | B | `READONLY` global; a write through a cast traps (`oob`, read-only data) |
| `const` local, parameter | B | no run-time form |
| `volatile` | B | every access is a `load`/`store` with flag b4, never removed, merged or reordered against other volatile accesses |
| `restrict` (C99) | B | recorded; the `noalias` flag is **not** set, because the VBF flag promises no alias with any other pointer in the function, which is stronger than C's guarantee. It may be set when the lowering can show that stronger fact |
| `_Alignas` / `alignas` | B | `align` of the global, or an `alloca` of an over-aligned wrapper struct; alignment above 4096 refused |
| `_Thread_local` / `thread_local` | B | `THREAD_LOCAL` global |
| `_Noreturn`, `[[noreturn]]` | B | `NORETURN` flag; the call is followed by `unreachable` |
| `inline` | B | Section 1.7; `INLINE_ALWAYS`/`INLINE_NEVER` from the GNU attributes |
| attributes `[[deprecated]]`, `[[fallthrough]]`, `[[maybe_unused]]`, `[[nodiscard]]` | B | no run-time form; `RFRC` `0x04` |
| `[[unsequenced]]`, `[[reproducible]]` (C23) | B | ignored (not trusted); recorded |
| GNU `__attribute__`: `packed`, `aligned`, `weak`, `used`, `cold`, `noinline`, `always_inline`, `cleanup` | B | layout from the dump; entity flags; `cleanup` as scope cleanup |
| GNU `constructor`, `destructor` | X | proposal CCL-P12 (initialisation order); until then refused unless the module has an entry function into which the calls can be placed |
| GNU `alias`, `ifunc`, `section`, `visibility` | R / B | `alias` X (second export of one uid is not canonical, so a forwarding function), `ifunc` and `section` R, `visibility` recorded |

## 2.2 Types as written

| Construct | St | Lowering |
| :--- | :-: | :--- |
| `char`, `signed char`, `unsigned char`, short, int, long, long long, and unsigned forms | B | `int` of the target width; signedness lives in the operations |
| `_Bool` / `bool` | B | `i1` as a value, one byte in memory, 0 or 1 |
| `char8_t`, `char16_t`, `char32_t`, `wchar_t` | B | integers of the target width |
| `_BitInt(N)` (C23) | B | `int` of width N; N above 128 sets `WIDEINT`; N above 16384 refused; in memory the target ABI's size and padding, padding bits written as the ABI extension of the value |
| `float`, `double` | B | `f32`, `f64` |
| `long double` | B on x86-64 SysV through `f80` (`FLOATX`) and `frt_c_longdouble_ext`; `f128` where the ABI says binary128; `f64` where it says double; IBM double-double R |
| `_Float16`, `__bf16`, `_Float128` | X | `f16`, `bf16`, `f128` |
| `_Decimal32/64/128` | R | no decimal float type |
| `_Complex` (C99) | X | struct of two reals, or a two-lane vector for `f32`/`f64` (`fcomplex`); arithmetic expanded to the Annex G algorithm as calls into translated support functions |
| `_Imaginary` | R | not provided by the providers |
| enumerations, fixed underlying type (C23) | B | the underlying integer; constants become `iconst` |
| pointers | B | `ptr(pointee, tier 2)` (chapter 4) |
| arrays of constant length | B | `array(elem, n)` |
| incomplete types | B | pointers to them are `ptr(i8)` with `ptrcast` at uses of the completed type |
| flexible array member | B | struct without the member; access by `gep.byte` from the member offset; length checks only where the allocation length is known |
| variable length arrays, `alloca.n` | B for block locals | VLA locals use `alloca.n` in the entry block when the count is available there; otherwise a `vmem.alloc`/`vmem.free` pair tied to the scope cleanup (X). VLA in a struct, `alloca()` and `jmp` into a VLA scope R |
| variably modified parameter types (`int a[n][m]`) | X | pointer plus computed strides |
| structures, unions, anonymous members | B | chapter 3 |
| bit-fields | B | accessor sequences over an integer storage unit (chapter 3) |
| function types and pointers | B | `fn` type; `faddr`; calls through `call.ind` |
| unprototyped function `int f()` (before C23) | X | the call-site type is built from the promoted arguments; a call whose type differs from the definition's type is refused at translation-link; in C23 `()` means `(void)` |
| `nullptr_t`, `nullptr` (C23) | B | null pointer constant (`zero` of the pointer type) |
| `typeof`, `typeof_unqual`, `auto` type inference (C23), `__auto_type` | B | resolved by the provider |
| `_Generic` | B | provider selects; an association the provider cannot name is refused (`LOWERING_TOO_DYNAMIC`) |
| `constexpr` objects (C23) | B | constants |

## 2.3 Initialisation

| Construct | St | Lowering |
| :--- | :-: | :--- |
| static initialiser with constants and addresses of functions or constant data | B | `CNST` aggregate or `DATA` bytes with `RELOC` |
| static initialiser holding the address of a **mutable** global | X | no relocation target exists (limit CCL-L9); lowered as a store in module initialisation (proposal CCL-P12), refused if no initialisation point exists |
| designated initialisers, compound literals | B | file scope: static data; block scope: `alloca` plus stores, remaining bytes zero |
| empty initialiser `{}` (C23), partial initialiser | B | zero of the whole object, then the stores |
| padding bytes | B | always zero after initialisation and aggregate copy from a fresh object, so that no stale memory leaves the program |
| uninitialised automatic object | B | zero-initialised (chapter 4); an optional diagnostic names provably read-before-write objects |

## 2.4 Expressions

| Construct | St | Lowering |
| :--- | :-: | :--- |
| evaluation order | B | fixed **left to right** for operands and arguments, side effects completed in that order; this is one of the orders C allows |
| integer promotions, usual arithmetic conversions | B | explicit `sext`/`zext`/`trunc`/conversion ops exactly as the provider's implicit cast nodes state |
| `+ - *` unsigned | B | `add.wrap`, `sub.wrap`, `mul.wrap` |
| `+ - *` signed | B | `$dev`: `add.ovf.s`, `sub.ovf.s`, `mul.ovf.s`; `$release`: wrap; `$overflow <- trap` forces trap |
| unary `-`, `~`, `!` | B | `neg.wrap` or `sub.ovf.s` from 0; `not`; compare with zero then `zext` |
| `/`, `%` | B | `udiv`/`urem`, `sdiv`/`srem`; zero divisor traps `div0`; `INT_MIN / -1` traps `overflow` in both profiles |
| `<<`, `>>` | B | `shl.def`, `lshr.def`, `ashr.def` (counts are taken as VBF defines them); `$dev` uses the `.trap` forms; signed left shift follows C23 two's complement bit semantics |
| bit operations | B | `and`, `or`, `xor` |
| comparisons | B | `icmp.*` or `fcmp` (`oeq`, `une` for `!=`, ordered forms for `< <= > >=`) |
| `&&`, `\|\|`, `?:` | B | control flow; `select` only when both arms are pure and cannot trap |
| comma | B | sequence |
| assignment, compound assignment, `++`, `--` | B | the left operand is evaluated once; `volatile` performs exactly one load and one store; `_Atomic` uses `atomic.*` (chapter 7) |
| member access, subscripting, `&`, `*` | B | `gep.field.p`, `gep.elem.ps`/`pu`, loads and stores; `bounds` for arrays of known length |
| pointer arithmetic, difference, relational comparison | B | chapter 4 |
| casts | B | integer: `trunc`/`zext`/`sext`; int-float: `sitofp`, `uitofp`, `fptosi`, `fptoui` (these trap when out of range) ; pointer-pointer: `ptrcast`; pointer-integer: chapter 4; union and `memcpy` reinterpretation: store and load, or `bitcast` |
| `sizeof`, `alignof`, `offsetof` | B | constants from the target layout; `sizeof` of a VLA is computed at run time |
| function call | B | `call`, `call.ind`, `invoke` where unwinding is possible |
| call through a pointer of an incompatible type | B | refused when statically visible; at run time the `call.ind` function type is part of the pointer type, and a reinterpreted function pointer is checked as a foreign target (proposal CCL-P09) |
| statement expressions `({ })`, `?:` with omitted middle (GNU) | X | blocks; shared temporary |
| `__builtin_expect`, `__builtin_unreachable`, `unreachable()` (C23), `__builtin_assume` | B | first ignored (or `PROF` hint); `unreachable` is a **defined trap**; assume is ignored |
| `__builtin_*_overflow`, `<stdckdint.h>` (C23) | B | the `.ovf` result pair is not available as a value, so computed with wrap plus a comparison, or in a wider width; `mul.wide`, `add.carry.*` |
| `<stdbit.h>` (C23), `__builtin_popcount/clz/ctz/bswap` | B | `popcnt`, `clz`, `ctz`, `bswap`, `bitrev` |

## 2.5 Statements and control flow

| Construct | St | Lowering |
| :--- | :-: | :--- |
| `if`, `while`, `do`, `for` | B | blocks and `brif`/`brcmp`; loop shape in `RFRC` `0x00` |
| `switch`, fallthrough, GNU case ranges | B | `switch` with ascending unique cases; fallthrough is a `br`; a range of at most 256 values is expanded, larger ranges become two compares |
| Duff's device and jumps into nested statements | B | ordinary edges: VBF allows irreducible graphs |
| `break`, `continue`, `return` | B | edges through cleanups; `ret`, `ret.void`, `ret.i` |
| `goto` and labels | B | `br`; label names in `RFRC` `0x24`. A jump into the scope of a VLA or past a declaration with a cleanup is refused |
| labels at ends of blocks, declarations after labels (C23) | B | provider |
| computed `goto *p`, `&&label` | R | VBF has no indirect branch (proposal CCL-P03 sketches a `switch` rewrite for the case where all targets are address-taken labels of the same function and the values never leave it) |
| nested functions (GNU) | R | needs executable trampolines |
| reaching the end of a value-returning function | B | `trap` `unreachable`, except `main`, which returns 0 |

## 2.6 Functions

| Construct | St | Lowering |
| :--- | :-: | :--- |
| parameters and results of scalar type | B | direct |
| aggregates by value | B | VBF aggregate values; the target ABI classification applies only at `ABI_C` boundaries |
| array and function parameter adjustment, `static` in array parameters | B | pointer; `static n` ignored as a promise, optionally checked in `$dev` |
| calls to variadic foreign functions | B | `fnvar` type with `ABI_C` |
| defining variadic functions, `va_start`, `va_arg`, `va_copy`, `va_end` | X (L2) | VBF has no `va_*` operations. The definition receives a hidden pointer to a typed argument pack built at each call site by the lowering; a call from foreign code uses `frt_c_varargs_pack`; `va_arg` of a type that does not match the pack element traps `type` |
| `main` with `argc`, `argv`, `envp` | B | a generated entry function builds the arguments through the standard library |
| recursion | B | direct; stack exhaustion is a defined trap |
| `tail` calls | B | `tailcall` only when the source demands it (`__attribute__((musttail))`) and the signatures match |

## 2.7 Features by standard

| Standard | Added surface | Treatment |
| :--- | :--- | :--- |
| C89/C90 | core language, implicit `int`, implicit function declaration | implicit `int` and implicit declarations are refused (diagnostic names the declaration) |
| C95 | digraphs, wide-character headers | provider; library per chapter 8 |
| C99 | `//` comments, mixed declarations, VLA, `restrict`, `inline`, `_Bool`, `_Complex`, designated initialisers, compound literals, flexible members, `long long`, variadic macros, hex floats, `_Pragma` | rows above |
| C11 | `_Generic`, `_Static_assert`, `_Alignas`, `_Alignof`, `_Noreturn`, `_Atomic`, `_Thread_local`, anonymous members, `<threads.h>`, Unicode literals | rows above; chapter 7 |
| C17 | defect fixes only | as C11 |
| C23 | `bool`, `nullptr`, `constexpr`, `typeof`, `auto`, `_BitInt`, `[[attributes]]`, `#embed`, `#elifdef`, binary literals, digit separators, `{}`, fixed enum types, `unreachable`, `<stdbit.h>`, `<stdckdint.h>`, `memset_explicit`, removal of old-style definitions and trigraphs, two's complement required | rows above; `memset_explicit` maps to `mem.wipe` |

`_Static_assert` is evaluated by the provider; a failure is `ERR_TRN_BLOCK_TYPE_ERROR`.
