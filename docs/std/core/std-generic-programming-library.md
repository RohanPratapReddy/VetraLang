# COMPILE-TIME TYPE TRAITS, TYPEINFO & CONCEPTS LIBRARY ($std::traits / $std::concepts)

- **NOTE**: This specification defines the complete Compile-Time Metaprogramming, Reflection & Constraint Standard Library (`$std::traits` and `$std::concepts`), providing complete native equivalents for `<type_traits>`, `<typeinfo>`, and C++20 `<concepts>` (`$requires` clauses and zero-overhead `$comptime` constraint satisfaction), plus the Rust marker-trait vocabulary (`Send`, `Sync`, `Copy`, `Sized`) and `core::any` / `core::mem` type queries.
- **NOTE**: For the complete Standard Library specification covering generics/templates creation, parameter kinds, `$where`/`$requires` subsumption, specialization, variadic packs & fold expressions, `$template` AST synthesis, CRTP, `dyn Trait` dispatch, variance, and compile-time `TypeList` algorithms, see [`std-generic-programming-library.md`](std-generic-programming-library.md) (`$std::generics` / `$std::templates`). For `Serialize`, `Deserialize`, `Marshal`, and `ZeroCopyView` serialization traits, see [`std-serialization-and-marshal-library.md`](std-serialization-and-marshal-library.md) (`$std::serialize`). The runtime-type language rules (`$typeid`, `$dyn_cast`, `vtable[-1]`) are normative in [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) section 9; the layout of `TypeInfo` there is authoritative and this document follows it.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the concept/trait syntax used here (`$concept:`, `$requires (...)`, `$comptime $fn`) is the form already in use across `std/core`; it is logged as gap `R2-C5-02` because the conventions describe bounds in generic parameter lists but define no `$concept` declaration. Compile-stage failures are symbolic diagnostic ids (`E_TRAIT_*`, gap `R2-C5-03`); only the two *runtime* RTTI failures are band-mapped (`RttiError`, `E13377..E13378`).

## Table of contents

1. Architecture, evaluation stages, execution classes
2. Compile-time type traits (`$std::traits`): 2.1 constants and helpers, 2.2 primary categories, 2.3 composite, 2.4 properties, 2.5 relationships and operations, 2.6 transformations, 2.7 logical combinators, 2.8 layout and lifetime queries, 2.9 marker traits (Send/Sync/Copy/Sized)
3. Runtime type identification (`$std::traits::typeinfo`)
4. Language concepts (`$std::concepts`): 4.1 core, 4.2 comparison, 4.3 object, 4.4 callable, 4.5 iterator/range pointers, 4.6 defining your own concept
5. Constraint normalisation, subsumption and overload selection
6. Formal state machine: concept constraint satisfaction (`$stmac`)
7. Export declarations (`$export`)
8. Extended API reference: signatures (8.1), diagnostics (8.2), `RttiError` (8.3), thread-safety & platform (8.4), parity (8.5), migration (8.6), tests (8.7)
9. Worked examples

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Evaluation Stage |
| :--- | :--- | :--- | :--- |
| **`$std::traits`** | `<type_traits>` | `IntegralConstant`, `TrueType`, `FalseType`, primary categories, type properties, type relationships, type transformations, `conjunction`/`disjunction`/`negation` | `$comptime` AST / Type Solver |
| **`$std::traits::typeinfo`** | `<typeinfo>` | `TypeInfo`, `TypeIndex`, `BadTypeid`, `BadCast`, `typeid_of[T]()`, `type_name[T]()` | Immutable `.rodata` RTTI Descriptors |
| **`$std::concepts`** | `<concepts>` | Core language, comparison, object, and callable concepts (`SameAs`, `Integral`, `FloatingPoint`, `Movable`, `Copyable`, `Regular`, `Invocable`, `Range`) | Static Monomorphization Checker |

## 1.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPTIME** | every `$comptime $fn` predicate and `$type` transformation, every `$concept`, every `$requires` clause | evaluated by the compiler before SSA generation: zero instructions, zero bytes, no runtime representation, no `$yield` point (the solver has a recursion limit of 1024 instantiations and a step budget `$comptime_budget`, default `10^7`, exceeded = `E_TRAIT_NON_CONSTANT_EVAL`-class diagnostic) |
| **COMPUTE** (synchronous, never parks) | runtime queries of section 3 (`$typeid`, `TypeInfo.*`, `TypeIndex.*`, `dyn_cast`) | at most one pointer load plus a pre-order interval compare (`~1-3 ns`); no allocation, no lock, no `SYNC-GATE` |
| **ASYNC** | none | nothing in this library blocks or completes via `$intr` |
| **SYNC-GATE** | none | `TypeInfo` descriptors are immutable `.rodata`; there is nothing to commit or fence |

## 1.2 Why a library and not only language keywords

The language fixes the *mechanisms* (generics `[T]`, `$comptime`, `$typeid`, `$dyn_cast`, `$sizeof`); this library fixes the *vocabulary* every other std library, derive macro and user generic is written in. Rules that make the vocabulary stable: (1) predicates are pure and total on every type, never `$panic`; unknown/incomplete types make a predicate `false` only if the question is *defined* for them, otherwise the diagnostic `E_TRAIT_NON_CONSTANT_EVAL`; (2) a predicate's value for a type never changes after the type is complete; (3) all predicates are cached per `(trait, canonical type id)` in the compilation unit and shared across units through the `.vmeta` metadata (the cache key is the same 64-bit canonical hash as `TypeInfo.hash_id`).

---

# 2. COMPILE-TIME TYPE TRAITS (`$std::traits` — `<type_traits>`)

## 2.1 Fundamental Trait Constants & Helper Types
```vetra
$struct: IntegralConstant[T, V: T] {
    $const: T value <- V;
    $type: ValueType <- T;
}

$type: BoolConstant[B: bool] <- IntegralConstant[bool, B];
$type: TrueType              <- BoolConstant[true];
$type: FalseType             <- BoolConstant[false];
$type: TypeIdentity[T]       <- T;            # std::type_identity_t: blocks deduction
$comptime $fn:"is_constant_evaluated"() -> bool;   # true inside $comptime evaluation, false in generated code
```
A predicate `is_x[T]()` returns a `bool` constant; the same name suffixed `_v` is *not* provided (the call form `is_x[T]()` already is the value). `IntegralConstant[T, V]` exists so that traits can be used as *types* in type lists and in `conjunction`/`disjunction`.

## 2.2 Primary Type Categories (exactly one is `true` for every type)

| Predicate | `true` for | C++ | Rust analogue |
| :--- | :--- | :--- | :--- |
| `is_void[T]()` | `$void` (and cv-qualified) | `is_void` | `()` is a unit *value* type, not void |
| `is_null_pointer[T]()` | the type of `$null` | `is_null_pointer` | – |
| `is_integral[T]()` | `i8..i128`, `u8..u128`, `isize`, `usize`, `bool`, `char8/16/32`, `$bigint` is **not** integral (arbitrary precision is a class) | `is_integral` | `num::Integer` (crate) |
| `is_floating_point[T]()` | `f16`, `bf16`, `f32`, `f64`, `f128`, and the micro-floats (`fp8_e4m3`, ...) | `is_floating_point` | – |
| `is_complex[T]()` | `cmplx64`, `cmplx128`, `cmplx32` | – | – |
| `is_array[T]()` | `$arr[T, N]` and `$arr[T]` (unbounded slice view) | `is_array` | `[T; N]` |
| `is_enum[T]()` | `$enum` types (scoped; payload enums are `is_enum` and `is_payload_enum`) | `is_enum` | `enum` |
| `is_union[T]()` | `$union` | `is_union` | `union` |
| `is_struct[T]()` | `$struct` | `is_class` (struct) | `struct` |
| `is_class[T]()` | `$cls` | `is_class` | – |
| `is_pointer[T]()` | raw `*T`, `*const T` (not references) | `is_pointer` | `*const T` |
| `is_reference[T]()` | `&T`, `&mut T` (borrows) | `is_reference` | `&T` |
| `is_member_pointer[T]()` | field/method pointer values | `is_member_pointer` | – |
| `is_function[T]()` | `$fn` item types (not closures, not fn pointers) | `is_function` | fn item |
| `is_tuple[T]()`, `is_option[T]()`, `is_result[T]()` | `(A, B, ...)`, `Option[T]`, `Result[T, E]` | – | `Option`, `Result` |

Vetra additions to the C++ set: `is_complex`, `is_tuple`, `is_option`, `is_result`, `is_payload_enum`. `is_lvalue_reference` / `is_rvalue_reference` are N-A: Vetra has `&T` (shared) and `&mut T` (exclusive) borrows, not value categories; `is_shared_ref[T]()` and `is_mut_ref[T]()` are the replacements.

## 2.3 Composite Type Categories

| Predicate | Definition |
| :--- | :--- |
| `is_arithmetic[T]()` | `is_integral || is_floating_point` |
| `is_fundamental[T]()` | `is_arithmetic || is_void || is_null_pointer` |
| `is_scalar[T]()` | `is_arithmetic || is_enum || is_pointer || is_member_pointer || is_null_pointer` |
| `is_object[T]()` | `!is_function && !is_reference && !is_void` |
| `is_compound[T]()` | `!is_fundamental` |
| `is_integer_like[T]()` | `is_integral || is_enum` (Vetra addition: types usable as switch/index keys) |
| `is_numeric[T]()` | `is_arithmetic || is_complex || is_decimal[T]()` |

## 2.4 Type Properties

| Predicate | Meaning | Notes |
| :--- | :--- | :--- |
| `is_const[T]()` | declared `const` (immutable binding type qualifier) | Vetra's default is immutable bindings; this tests the *type-level* `const` |
| `is_volatile[T]()` | `$volatile` access qualifier (MMIO) | |
| `is_static[T]()` | static-storage item type | |
| `is_trivial[T]()` | trivially copyable **and** trivially default-constructible | |
| `is_trivially_copyable[T]()` | bitwise copy is a valid copy (`memcpy`-able) | gates the `Copy` marker (2.9) and zero-copy serialization |
| `is_trivially_destructible[T]()` | no `$drop` glue, directly or in fields | |
| `is_standard_layout[T]()` | `@repr(C)`-compatible layout rules hold | |
| `is_pod[T]()` | `is_trivial && is_standard_layout` (deprecated spelling kept for C++ parity) | |
| `is_empty[T]()` | zero-sized (ZST: no non-static fields) | |
| `is_abstract[T]()` | `$cls` with at least one abstract `$method` | |
| `is_final[T]()` | `$final` class | |
| `is_polymorphic[T]()` | has a `vtable[-1]`, i.e. at least one virtual method or a `$dyn` base | gates `$typeid(*x)` dynamic mode |
| `is_aggregate[T]()` | plain `$struct`/`$arr`/tuple initialisable by field list | |
| `is_signed[T]()` / `is_unsigned[T]()` | arithmetic type with / without a sign (`is_signed[f64]` is `true`; `bool` is unsigned) | |
| `is_bounded_array[T]()` / `is_unbounded_array[T]()` | `$arr[T, N]` / `$arr[T]` | |
| `is_scoped_enum[T]()` | `$enum` whose variants are not injected into the enclosing scope (always `true` in Vetra; kept for C++ parity) | |
| `has_unique_object_representations[T]()` | equal values have equal bytes (no padding, no NaN payload ambiguity): hashing by bytes is valid | `f32`/`f64` are `false` |
| `has_virtual_destructor[T]()` | polymorphic class with virtual `$drop` | |
| `has_niche[T]()` | a forbidden bit pattern exists (Vetra addition): `Option[T]` has the same size as `T` | |
| `needs_drop[T]()` | any field or the type itself has `$drop` glue (Rust `mem::needs_drop`) | `!is_trivially_destructible` |
| `is_decimal[T]()` | `dec32/dec64/dec128` | |

## 2.5 Relationships and Operations

| Predicate | Meaning |
| :--- | :--- |
| `is_same[T, U]()` | identical canonical type (aliases resolve; newtypes are *not* the same as their inner type) |
| `is_base_of[Base, Derived]()` | `Derived` has `Base` in its `$parent` chain or trait-inherits it (O(1) via the pre-order interval of section 3) |
| `is_convertible[From, To]()` | implicit conversion exists (no `as` needed) |
| `is_nothrow_convertible[From, To]()` | convertible and the conversion cannot unwind |
| `is_layout_compatible[T, U]()` | same size/alignment/field types in order |
| `is_pointer_interconvertible_base_of[Base, Derived]()` | `Base` subobject at offset 0 |
| `is_constructible[T, Args...]()` | `T::new(Args...)` or a literal constructor is well-formed |
| `is_default_constructible[T]()` / `is_copy_constructible[T]()` / `is_move_constructible[T]()` | the usual |
| `is_trivially_constructible[T, Args...]()`, `is_nothrow_constructible[T, Args...]()` | no user code / cannot unwind |
| `is_assignable[T, U]()` / `is_copy_assignable[T]()` / `is_move_assignable[T]()` | `*t = u` well-formed (with `&mut` access) |
| `is_swappable[T]()` / `is_swappable_with[T, U]()` / `is_nothrow_swappable[T]()` | `swap(&mut a, &mut b)` well-formed |
| `is_destructible[T]()` / `is_trivially_destructible[T]()` / `is_nothrow_destructible[T]()` | `$drop` callable |
| `is_invocable[Fn, Args...]()` / `is_invocable_r[R, Fn, Args...]()` / `is_nothrow_invocable[Fn, Args...]()` | callable with those arguments (and result convertible to `R`) |
| `is_eq_comparable[T]()`, `is_ord[T]()`, `is_hashable[T]()`, `is_default[T]()`, `is_clone[T]()`, `is_debug[T]()`, `is_display[T]()` | `T` implements `Eq`, `Ord`, `Hash`, `Default`, `Clone`, `Debug`, `Display` (the std marker traits of [`std-utilities-library.md`](std-utilities-library.md)) |
| `implements[T, Trait]()` | `T` implements `$trait: Trait` (static; `Trait` may be generic) |
| `is_derived_from_template[T, Template]()` | `T` is an instance of the generic `Template` |

## 2.6 Type Transformations (`$type` aliases resolved during monomorphization)

| Transformation | Result | C++ |
| :--- | :--- | :--- |
| `remove_const[T]`, `add_const[T]`, `remove_volatile[T]`, `add_volatile[T]`, `remove_cv[T]`, `add_cv[T]` | qualifier edits | same |
| `remove_reference[T]`, `add_ref[T]` (`&T`), `add_mut_ref[T]` (`&mut T`) | borrow edits | `remove_reference`, `add_lvalue_reference` |
| `remove_pointer[T]`, `add_pointer[T]` | `*T` edits | same |
| `remove_cvref[T]` | `remove_cv[remove_reference[T]]` | `remove_cvref` |
| `make_signed[T]`, `make_unsigned[T]` | same-width integer of the other signedness; enum -> signed/unsigned of its repr | same |
| `remove_extent[T]`, `remove_all_extents[T]`, `rank[T]()`, `extent[T, N]()` | array dimension queries | same |
| `decay[T]` | by-value form (strip refs/cv, array -> view, fn item -> fn pointer) | `decay` |
| `unwrap_ref_decay[T]` | like `decay`, additionally unwraps `RefWrapper` | `unwrap_ref_decay` |
| `enable_if[Cond, T]` | `T` if `Cond`, else substitution failure (soft; prefer `$requires`) | `enable_if` |
| `conditional[Cond, T, F]` | `T` or `F` | `conditional` |
| `void_t[...]` | `$void` if all arguments are well-formed (detection idiom) | `void_t` |
| `common_type[Ts...]`, `common_reference[Ts...]` | the type all arguments convert to (ternary-operator rules) | same |
| `underlying_type[E]` | integral repr of `$enum` `E` (`E_TRAIT_INVALID_UNDERLYING_TYPE` otherwise) | `underlying_type` |
| `invoke_result[Fn, Args...]` | return type of the call (replaces `result_of`, which is **not provided**) | `invoke_result` |
| `type_identity[T]` | `T`, non-deducible | `type_identity` |
| `add_option[T]`, `remove_option[T]`, `ok_type[R]`, `err_type[R]` | `Option[T]`/`Result[T, E]` projections (Vetra additions) | – |
| `aligned_storage[N, A]`, `aligned_union[...]` | N-A (use `$arr[u8, N]` with `@align(A)` or a `$union`) | deprecated in C++23 |

```vetra
# Compile-time trait queries (selected signatures; all COMPTIME)
$comptime $fn:"is_bool"[T]() -> bool;
$comptime $fn:"is_integral"[T]() -> bool;
$comptime $fn:"is_floating_point"[T]() -> bool;
$comptime $fn:"is_same"[T, U]() -> bool;
$comptime $fn:"is_trivially_copyable"[T]() -> bool;
$comptime $fn:"is_base_of"[Base, Der]() -> bool;
$comptime $fn:"is_convertible"[From, To]() -> bool;
$comptime $fn:"is_invocable"[Fn, Args...]() -> bool;
$comptime $fn:"implements"[T, Trait]() -> bool;
$comptime $fn:"needs_drop"[T]() -> bool;
```

## 2.7 Logical combinators (short-circuit)

```vetra
$comptime $fn:"conjunction"[Ts...]() -> bool;      # all of Ts; short-circuits left to right: later Ts are NOT instantiated once one is false
$comptime $fn:"disjunction"[Ts...]() -> bool;      # any of Ts; short-circuits on first true
$comptime $fn:"negation"[T]() -> bool;
$comptime $fn:"all_of"[Pred, Ts...]() -> bool;     # fold: Pred[T0]() && Pred[T1]() && ...   (Vetra addition)
$comptime $fn:"any_of"[Pred, Ts...]() -> bool;
```
Short-circuit evaluation is *normative*: `conjunction[A, B]()` where `A` is `false` never instantiates `B`, so `conjunction[is_struct[T], has_field[T, "x"]]()` is legal for non-structs (this is the idiom that replaces SFINAE).

## 2.8 Layout and lifetime queries (Rust `core::mem`, C++ `<new>`/`<bit>` neighbours)

```vetra
$comptime $fn:"size_of"[T]() -> u64;            # = $sizeof(T)
$comptime $fn:"align_of"[T]() -> u64;           # = $alignof(T)
$comptime $fn:"alignment_of"[T]() -> u64;       # C++ spelling of align_of
$comptime $fn:"offset_of"[T](str field) -> u64; # byte offset of a $struct field, compile error for non-fields
$comptime $fn:"type_name"[T]() -> str;          # canonical path with generic arguments, e.g. "std::collections::HashMap[str, i64]"
$comptime $fn:"type_hash"[T]() -> u64;          # = TypeInfo.hash_id (64-bit, includes package id + major version)
$comptime $fn:"type_hash128"[T]() -> u128;      # 128-bit variant used for cross-process type identity (gap R2-C5-05)
$comptime $fn:"discriminant_count"[E]() -> u64; # variants of an $enum
$comptime $fn:"is_within_lifetime"[T](&T r) -> bool;   # C++26 is_within_lifetime: only meaningful in $comptime
```
`size_of`/`align_of`/`offset_of` carry the diagnostic note listed in the datatypes conventions; `size_of[T]()` of an unsized type (`str`, `$arr[T]`, `$dyn Trait`) is `E_TRAIT_NON_CONSTANT_EVAL`.

## 2.9 Marker traits (Rust `Send`/`Sync`/`Copy`/`Sized`, auto-derived)

| Marker | Auto-implemented when | Predicate |
| :--- | :--- | :--- |
| `Send` | every field is `Send` (raw pointers, `$rc` (non-atomic) are not) | `is_send[T]()` |
| `Sync` | `&T` is `Send`: every field is `Sync` (interior-mutable `Cell`/`RefCell` are not) | `is_sync[T]()` |
| `Copy` | `is_trivially_copyable[T]()` and no `$drop` and the type `$derive(Copy)` or is a fundamental type | `is_copy[T]()` |
| `Sized` | size known at compile time (not `str`, `$arr[T]`, `$dyn`) | `is_sized[T]()` |
| `Unpin` | not `$pinned` self-referential | `is_unpin[T]()` |
| `UnwindSafe` | `&mut` captures are `@unwind_safe` or wrapped (see error-handling 2.5) | `is_unwind_safe[T]()` |

These are the predicates behind `$async` task spawning (`spawn` requires `Send`), `$arc` sharing (`Sync`) and `$frozen` slab freezing (`Sync + Copy`-like readers): an unsatisfied marker is `E_TRAIT_CONCEPT_NOT_SATISFIED` naming the first offending field path.

---

# 3. RUNTIME TYPE IDENTIFICATION (`$std::traits::typeinfo` — `<typeinfo>`)

Whereas C forgets almost all type identity once source code is compiled (lowering variables to untyped register widths and raw `void*` addresses), C++ and Vetra preserve safe, immutable **Run-Time Type Information (RTTI)** descriptors in `.rodata` so running programs can inspect concrete object types safely via **`$typeid`** and `typeid_of[T]()`:

| Operation / Mode | Compile-Time / Runtime Cost | Behavior & Safety Guarantee |
| :--- | :--- | :--- |
| **`$typeid[T]()`** / **`$typeid(static_expr)`** | Zero runtime cost (`0` instructions) | Operand is NOT evaluated for non-polymorphic expressions; resolves at compile time to static `&TypeInfo` in `.rodata`. |
| **`$typeid(*poly_ref)`** (`&Base` / `dyn Trait`) | 1 pointer load (`vtable[-1]`) | Evaluates polymorphic vtable header at runtime to return exact derived `&TypeInfo` descriptor. |
| **Null Polymorphic Dereference** | Checked guard before load | `$typeid(*null_poly_ptr)` cleanly fails with `ERR_RTTI_BAD_TYPEID` (`BadTypeId`) instead of segfaulting or reading garbage memory. |
| **`dyn_cast[T](x)`** | `~2-3 ns` | `Result[&T, BadCast]`: pre-order interval subtype test; null input is `Err`, never UB. |
| **`$rtti: false`** (`realtime`, `size_opt`) | descriptors of non-polymorphic types stripped | any dynamic `$typeid`/`dyn_cast` is a compile diagnostic (`E1488`-class); static `$typeid[T]()` of a *non-stripped* polymorphic type still works |

```vetra
$struct: TypeInfo {
    $field: str canonical_name;                 # "pkg::module::Type[Args]"
    $field: u64 hash_id;                        # 64-bit, path + generic args + package id + major version (oop section 9.3)
    $field: u32 size_bytes;
    $field: u32 align_bytes;
    $field: *const TypeInfo parent;             # $parent class or null
    $field: u32 preorder;                       # pre-order number in the single-inheritance forest
    $field: u32 subtree_size;                   # number of descendants + 1 (interval test: d.preorder - b.preorder < b.subtree_size)
    $field: u16 flags;                          # bit0 abstract, bit1 final, bit2 sealed, bit3 polymorphic, bit4 trivially_copyable, bit5 needs_drop
    $field: *const VTable vtable;               # null for non-polymorphic types
    $field: *const fn(*void) drop_fn;           # null if trivially destructible

    $fn:"name"() -> str { $ret $cslf.canonical_name; }
    $fn:"short_name"() -> str;             # last path segment without generic arguments
    $fn:"demangled_name"() -> String;      # identical to name(); kept for C++ parity
    $fn:"hash_code"() -> u64 { $ret $cslf.hash_id; }
    $fn:"before"(&TypeInfo rhs) -> bool { $ret $cslf.hash_id < rhs.hash_id; }     # total order for sorted containers; unrelated to inheritance
    $fn:"equals"(&TypeInfo rhs) -> bool { $ret $cslf.hash_id == rhs.hash_id; }
    $fn:"is_derived_from"(&TypeInfo candidate_base) -> bool {
        $ret ($cslf.preorder - candidate_base.preorder) < candidate_base.subtree_size && candidate_base.preorder <= $cslf.preorder;
    }
    $fn:"implements"(&TypeInfo trait_info) -> bool;      # per-class sorted trait_table binary search, O(log k)
    $fn:"is_polymorphic"() -> bool { $ret ($cslf.flags & 0x08) != 0; }
}

$struct: TypeIndex {
    $field: *const TypeInfo info_ptr;
    $fn:"from_info"(&TypeInfo info) -> TypeIndex;
    $fn:"of"[T]() -> TypeIndex;                 # TypeIndex::from_info($typeid[T])
    $fn:"hash_code"() -> u64;
    $fn:"name"() -> str;
    # Eq, Ord (by hash_id then canonical_name), Hash, Copy, Send, Sync
}

$struct: BadTypeid { $field: str message; }
$struct: BadCast   { $field: *const TypeInfo expected; $field: *const TypeInfo actual; $field: str message; }

$comptime $fn:"is_polymorphic"[T]() -> bool;
$fn:"typeid_of"[T]() -> &TypeInfo;
$fn:"dyn_cast"[Target](&dyn Any src) -> Result[&Target, BadCast];
$fn:"dyn_cast_mut"[Target](&mut dyn Any src) -> Result[&mut Target, BadCast];
$fn:"type_id_of_val"[T](&T v) -> TypeIndex;       # Rust Any::type_id(&v)
```

## 3.1 Type identity rules

- `hash_id` is a 64-bit hash of the *canonical type path including generic arguments and the package id + major version*; two aliases of one type share it, two newtypes of one inner type do not (`$newtype: Pixels = u32` differs from `u32`). The hash function is SipHash-1-3 keyed with the fixed *type-hash key* embedded in the language edition (not randomised per process, so hashes are stable between runs and across shared objects). Width reconciled in the R2 audit: 64-bit is authoritative (`oop` 9.3 and `datatypes` 13.6 now agree); this document additionally exposes the optional wide form, `hash_id` (64) and `type_hash128` (128), and uses 64 for `before`/`equals` with the link-time collision check of oop 9.3 (gap `R2-C5-05`).
- **Cross-DSO**: `equals()` compares hashes, never addresses, so plugin shared objects that carry their own copy of a `TypeInfo` still agree; a collision between two different canonical names is a fatal link diagnostic, not a run-time condition.
- **`TypeInfo` is not reflection**: there is no field list, no method table by name, no `Class.forName`; run-time introspection by name is *not provided* (conventions: all introspection is compile time via `$fields_of[T]()`, `$methods_of[T]()`, `$variants_of[E]()`, `$traits_of[T]()`; derive macros generate any tables you need).

```vetra
$struct: BaseClassDesc {                        # emitted only when `$rtti_bases: true` (diagnostic builds); not part of TypeInfo in release
    $field: *const TypeInfo base_info;
    $field: isize offset_bytes;
    $field: bool is_public_base;
}

# Runtime inspection & HashMap lookup via TypeIndex
$fn:"dispatch_by_runtime_type"(const &DeviceBase dev, &HashMap[TypeIndex, HandlerFn] handlers) -> Result[void, BadTypeid] {
    &TypeInfo dyn_ti = $typeid(*dev);                  # Reads vtable[-1] for concrete derived type
    if (dyn_ti == $typeid[GpuAccelerator]) {
        log("Runtime matched concrete type: ", dyn_ti.name());
    }
    TypeIndex idx = TypeIndex::from_info(dyn_ti);
    if (handlers.contains(&idx)) { handlers.get(&idx)(dev); }
    $ret Ok(());
}
```

## 3.2 `Any`-style type-erased values (Rust `core::any`, C++ `std::any`)

```vetra
$trait: Any { $fn:"type_id"() -> TypeIndex; }       # blanket-implemented for every 'static-equivalent type (no borrowed fields)
$fn:"any_downcast_ref"[T](&dyn Any a) -> Option[&T];     # Some iff type_id == TypeIndex::of[T]()
$fn:"any_downcast_mut"[T](&mut dyn Any a) -> Option[&mut T];
$fn:"any_downcast"[T](Box[dyn Any] b) -> Result[Box[T], Box[dyn Any]];
$fn:"any_is"[T](&dyn Any a) -> bool;
```
Unlike Rust's `'static`-only `Any`, Vetra's `Any` is implemented for types whose lifetime parameters are all `'static` or erased by `$frozen`; borrowed types are rejected at compile time (`E_TRAIT_CONCEPT_NOT_SATISFIED`).

---

# 4. LANGUAGE CONCEPTS (`$std::concepts` — `<concepts>`)

Compile-time boolean predicates constraining generic functions, containers, algorithms, and `$@` decorators via `$requires`:

| Category | Standard Concept Predicates (`C++20 <concepts>`) |
| :--- | :--- |
| **Core Language** | `SameAs[T, U]`, `DerivedFrom[Der, Base]`, `ConvertibleTo[From, To]`, `CommonReferenceWith[T, U]`, `CommonWith[T, U]`, `Integral[T]`, `SignedIntegral[T]`, `UnsignedIntegral[T]`, `FloatingPoint[T]`, `BooleanTestable[B]`, `AssignableFrom[LHS, RHS]`, `Swappable[T]`, `SwappableWith[T, U]`, `Destructible[T]`, `ConstructibleFrom[T, Args...]`, `DefaultInitializable[T]`, `MoveConstructible[T]`, `CopyConstructible[T]` |
| **Object Concepts** | `Movable[T]`, `Copyable[T]`, `Semiregular[T]`, `Regular[T]` |
| **Comparison Concepts** | `EqualityComparable[T]`, `EqualityComparableWith[T, U]`, `TotallyOrdered[T]`, `TotallyOrderedWith[T, U]`, `ThreeWayComparable[T]` |
| **Callable & Range** | `Invocable[F, Args...]`, `RegularInvocable[F, Args...]`, `Predicate[F, Args...]`, `Relation[R, T, U]`, `EquivalenceRelation[R, T, U]`, `StrictWeakOrder[R, T, U]` |
| **Vetra additions** | `Numeric[T]`, `Hashable[T]`, `Sendable[T]` (`Send`), `Shareable[T]` (`Sync`), `Cloneable[T]`, `Defaultable[T]`, `Displayable[T]`, `Debuggable[T]`, `Ord[T]` (strict-weak `cmp`), `ByteCopyable[T]` (`is_trivially_copyable && has_unique_object_representations`), `ZeroCopy[T]` (valid for `ZeroCopyView` casts) |

## 4.1 Normative definitions

```vetra
$concept: SameAs[T, U]            <- is_same[T, U]() && is_same[U, T]();           # symmetric by definition
$concept: DerivedFrom[Der, Base]  <- is_base_of[Base, Der]() && is_convertible[&Der, &Base]();
$concept: ConvertibleTo[F, T]     <- is_convertible[F, T]() && $requires { static_cast[T](declval[F]()) };
$concept: Integral[T]             <- is_integral[T]();
$concept: SignedIntegral[T]       <- Integral[T] && is_signed[T]();
$concept: UnsignedIntegral[T]     <- Integral[T] && !is_signed[T]();
$concept: FloatingPoint[T]        <- is_floating_point[T]();
$concept: Destructible[T]         <- is_nothrow_destructible[T]();
$concept: ConstructibleFrom[T, As...] <- Destructible[T] && is_constructible[T, As...]();
$concept: MoveConstructible[T]    <- ConstructibleFrom[T, T] && ConvertibleTo[T, T];
$concept: CopyConstructible[T]    <- MoveConstructible[T] && ConstructibleFrom[T, &T] && ConvertibleTo[&T, T];
$concept: Swappable[T]            <- is_swappable[T]();
$concept: Movable[T]              <- is_object[T]() && MoveConstructible[T] && AssignableFrom[&mut T, T] && Swappable[T];
$concept: Copyable[T]             <- CopyConstructible[T] && Movable[T] && AssignableFrom[&mut T, &T];
$concept: Semiregular[T]          <- Copyable[T] && DefaultInitializable[T];
$concept: EqualityComparable[T]   <- $requires (&T a, &T b) { a == b -> BooleanTestable; a != b -> BooleanTestable; };
$concept: TotallyOrdered[T]       <- EqualityComparable[T] && $requires (&T a, &T b) { a < b; a > b; a <= b; a >= b; };
$concept: Regular[T]              <- Semiregular[T] && EqualityComparable[T];
$concept: Invocable[F, As...]     <- is_invocable[F, As...]();
$concept: RegularInvocable[F, As...] <- Invocable[F, As...];             # equality preserving: documentation-level, not checkable
$concept: Predicate[F, As...]     <- RegularInvocable[F, As...] && BooleanTestable[invoke_result[F, As...]];
$concept: Relation[R, T, U]       <- Predicate[R, T, T] && Predicate[R, U, U] && Predicate[R, T, U] && Predicate[R, U, T];
$concept: StrictWeakOrder[R, T, U] <- Relation[R, T, U];                # syntactic part; irreflexivity/transitivity are semantic requirements (runtime checked in debug by std::algo)
$concept: Hashable[T]             <- EqualityComparable[T] && implements[T, Hash]();
$concept: Ord[T]                  <- TotallyOrdered[T] && implements[T, OrdTrait]();
$concept: Numeric[T]              <- is_numeric[T]();
```
Semantic requirements (equality-preserving invocation, strict weak ordering axioms) cannot be checked by the compiler; they are *documented preconditions* whose violation is a library-level contract error (`ERR_ALGO_COMPARATOR_INCONSISTENT` in `$std::algo` debug builds), the same position C++20 takes.

## 4.2 Iterator and range concepts (pointer only)

The iterator/range concept family (`InputIterator`, `ForwardIterator`, `BidirectionalIterator`, `RandomAccessIterator`, `ContiguousIterator`, `Sentinel`, `Range`, `SizedRange`, `ViewConcept`, `BorrowedRange`) is *owned* by [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md); this library only supplies the vocabulary they are built from (`Movable`, `Semiregular`, `WeaklyIncrementable`). The collection protocol traits (`Sequence`, `Mapping`, `Set`) are in [`std-collections-library.md`](std-collections-library.md).

## 4.3 Defining a concept

```vetra
$concept: HashableKey[T] <- TotallyOrdered[T] && is_trivially_copyable[T]();

$concept: Serializable[T] <- implements[T, Serialize]() && $requires (&T v, &mut Writer w) { v.serialize(w) -> Result[void, IoError]; };
```
A concept body is a `$comptime` boolean expression over predicates, other concepts and `$requires { expr }` *expression-validity* tests (the body is checked for well-formedness only, never evaluated; an optional `-> Concept` suffix constrains its type). A concept is not a type and not a value; it may not be recursive, specialised or used as a template argument, but it may be passed as a `Pred` argument to `all_of`/`any_of` (as a compile-time symbol).

---

# 5. CONSTRAINT NORMALISATION, SUBSUMPTION AND OVERLOAD SELECTION

1. **Atomic constraint identity**: two constraints subsume only if they refer to the same named `$concept` or `$comptime` predicate with identical normalized parameter mapping (unexpanded boolean expressions do not subsume).
2. **Conjunction / Disjunction ordering**: `P && Q` subsumes `P` and `Q` individually; `P` subsumes `P || Q`.
3. **Most-constrained overload selection**: when two `$fn` overloads match a call, the compiler picks the one whose normalized `$requires` clause strictly subsumes the other; otherwise it emits `E_TRAIT_AMBIGUOUS_OVERLOAD` (legacy `ERR_TRAIT_002`).
4. **Short-circuit `$comptime` evaluation**: `A && B` does not instantiate `B` if `A` evaluates to `false` (preventing hard errors on invalid member accesses).
5. **Normal form**: a constraint is expanded to a disjunction of conjunctions of atomic constraints; negation `!P` is an *atomic* constraint (it never subsumes anything and is subsumed only by itself), which is why `Integral[T]` does not subsume `!FloatingPoint[T]`.
6. **Parameter mapping**: substitution into an atomic constraint's arguments happens before comparison; `SameAs[T, T]` is *not* the trivial constraint `true` (it is the atom `SameAs` with mapping `(T, T)`).
7. **Diagnostics**: a failed constraint prints the failing atomic predicate, its substituted arguments and the chain of `$concept` expansions (`E_TRAIT_CONCEPT_NOT_SATISFIED`, legacy `ERR_TRAIT_001`); the report is deterministic and lists atoms left to right.
8. **Where constraints may appear**: bound position (`[T: Integral]`), trailing `$requires (...)` clause on `$fn`, `$cls`, `$struct`, `$trait` impls and `$dec` targets, and as `$static_assert(Concept[T])` / `$if $comptime (Concept[T]) { ... }` for conditional code.

---

# 6. FORMAL STATE MACHINE: CONCEPT CONSTRAINT SATISFACTION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`. (State names use the prefix `$state_cnc_`: the earlier `$state_cmp_*` prefix collided with the profiler's complexity-estimator states.)

```vetra
$struct: $state_cnc_trait_eval     { $id: 0; $name: "CONCEPT_EVALUATING_TRAITS"; }
$struct: $state_cnc_satisfied      { $id: 1; $name: "CONCEPT_CONSTRAINTS_SATISFIED"; }
$struct: $state_cnc_subsumed       { $id: 2; $name: "CONCEPT_MORE_CONSTRAINED_PICKED"; }
$struct: $state_cnc_rejected       { $id: 3; $name: "CONCEPT_DIAGNOSTIC_REJECTED"; }
$struct: $state_cnc_rtti_verified  { $id: 4; $name: "CONCEPT_RTTI_VTABLE_VERIFIED"; }
$struct: $state_cnc_monomorphized  { $id: 5; $name: "CONCEPT_TEMPLATE_MONOMORPHIZED"; }

$stmac: ($name <- "concept_constraint_satisfaction_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cnc_trait_eval;

    $transition: ($from <- &$state_cnc_trait_eval, $to <- &$state_cnc_satisfied, $guard <- (all_requires_true == true)) {
        $current_state <- &$state_cnc_satisfied;
    }
    $transition: ($from <- &$state_cnc_satisfied, $to <- &$state_cnc_subsumed, $guard <- (overload_subsumes == true)) {
        $current_state <- &$state_cnc_subsumed;
    }
    $transition: ($from <- &$state_cnc_trait_eval, $to <- &$state_cnc_rejected, $guard <- (requires_failed == true)) {
        $current_state <- &$state_cnc_rejected;
    }
    $transition: ($from <- &$state_cnc_subsumed, $to <- &$state_cnc_monomorphized, $guard <- (specialization_emitted == true)) {
        $current_state <- &$state_cnc_monomorphized;
    }
    $transition: ($from <- &$state_cnc_satisfied, $to <- &$state_cnc_rtti_verified, $guard <- (polymorphic_typeid_checked == true)) {
        $current_state <- &$state_cnc_rtti_verified;
    }
}
```

The machine runs per generic call site inside the type solver (compile time); `$state_cnc_rtti_verified` is the link-time check that a `$typeid`-using call has its `TypeInfo` (or `$rtti: false` rejection) resolved.

---

# 7. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $struct: { IntegralConstant, BoolConstant, TrueType, FalseType, TypeInfo, TypeIndex, BadTypeid, BadCast, BaseClassDesc, $state_cnc_trait_eval, $state_cnc_satisfied, $state_cnc_subsumed, $state_cnc_rejected, $state_cnc_rtti_verified, $state_cnc_monomorphized },
    $enum:   { RttiError },
    $fn:    { is_bool, is_integral, is_floating_point, is_same, is_trivially_copyable, is_base_of, is_convertible, is_invocable, implements, needs_drop, size_of, align_of, offset_of, type_name, type_hash, type_hash128, conjunction, disjunction, negation, typeid_of, dyn_cast, dyn_cast_mut, type_id_of_val, any_downcast_ref, any_downcast_mut, any_downcast, any_is, checked_midpoint },
    $stmac: { concept_constraint_satisfaction_fsm }
}
```
Every other predicate of section 2 and every concept of section 4 is exported by the same blocks under its name (the `$export` block lists the representative symbols; the complete lists are generated from the tables of sections 2 and 4 by the doc-to-registry tool and checked by the duplicate-symbol validator).

---

# 8. EXTENDED API REFERENCE: SIGNATURES, SUBSUMPTION, ERRORS & PARITY (`$std::traits` / `$std::concepts`)

## 8.1 Complete Compile-Time Trait & Transformation Signatures

```vetra
# Additional Property & Introspection Queries ($comptime)
$comptime $fn:"is_const"[T]() -> bool;
$comptime $fn:"is_trivial"[T]() -> bool;
$comptime $fn:"is_standard_layout"[T]() -> bool;
$comptime $fn:"is_signed"[T]() -> bool;
$comptime $fn:"is_unsigned"[T]() -> bool;
$comptime $fn:"is_constructible"[T, Args...]() -> bool;
$comptime $fn:"is_copy_constructible"[T]() -> bool;
$comptime $fn:"is_move_constructible"[T]() -> bool;
$comptime $fn:"is_assignable"[T, U]() -> bool;
$comptime $fn:"is_destructible"[T]() -> bool;
$comptime $fn:"is_swappable"[T]() -> bool;
$comptime $fn:"is_nothrow_invocable"[Fn, Args...]() -> bool;
$comptime $fn:"alignment_of"[T]() -> u64;
$comptime $fn:"size_of"[T]() -> u64;
$comptime $fn:"has_unique_object_representations"[T]() -> bool;
$comptime $fn:"is_send"[T]() -> bool;
$comptime $fn:"is_sync"[T]() -> bool;

# Type Transformations ($type aliases resolved during Phase-1 monomorphization)
$type: remove_const[T]          <- ...;
$type: add_const[T]             <- const T;
$type: remove_reference[T]      <- ...;
$type: remove_cvref[T]          <- ...;
$type: decay[T]                 <- ...;
$type: conditional[B: bool, T, F] <- ...;
$type: common_type[Ts...]       <- ...;
$type: underlying_type[E]       <- ...;
$type: invoke_result[Fn, Args...] <- ...;
$type: make_unsigned[T]         <- ...;
$type: make_signed[T]           <- ...;
```
(`...` is the compiler-intrinsic definition, spelled with the ellipsis literal of the conventions.)

## 8.2 Compile-stage diagnostics

| Diagnostic id | Stage | Trigger |
| :--- | :---: | :--- |
| `E_TRAIT_CONCEPT_NOT_SATISFIED` (legacy `ERR_TRAIT_001`) | Compile | Type argument fails `$requires` or concept bound (prints failing atomic constraint) |
| `E_TRAIT_AMBIGUOUS_OVERLOAD` (legacy `ERR_TRAIT_002`) | Compile | Neither candidate overload strictly subsumes the other |
| `E_TRAIT_INVALID_UNDERLYING_TYPE` (legacy `ERR_TRAIT_003`) | Compile | `underlying_type[T]` invoked on a non-`$enum` type |
| `E_TRAIT_NON_CONSTANT_EVAL` (legacy `ERR_TRAIT_004`) | Compile | Trait predicate depends on a runtime-only value, recursion/step budget exceeded, `size_of` of an unsized type |
| `E_TRAIT_RTTI_STRIPPED` (legacy `ERR_TRAIT_007`) | Compile | `$typeid` or `typeid_of` called under `$baremetal`/`$rtti: false` on a stripped type (also the `E1488` class of the conventions) |

These ids are **symbolic** (no numeric code yet; gap `R2-C5-03`): the ordinals `ERR_TRAIT_00x` are retired as codes. They are fatal diagnostics of the compiler, not values a program can observe.

## 8.3 Error enum `RttiError` (`E13377..E13378`)

> **Registry note (was R2-C5-01)**: band `E13377..E13378` (`RttiError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13377..E13378")
$enum: RttiError : u16 {
    ERR_RTTI_BAD_TYPEID = 13377,    # $typeid(*null_poly_ptr)
    ERR_RTTI_BAD_CAST   = 13378     # checked dyn_cast[Target] failed the subtype test
}
```

| Legacy ordinal | Variant | Stage | Trigger |
| :--- | :--- | :---: | :--- |
| `ERR_TRAIT_005` | `ERR_RTTI_BAD_TYPEID` | Runtime | `$typeid(*poly_ptr)` evaluated on a null polymorphic pointer (`BadTypeid`) |
| `ERR_TRAIT_006` | `ERR_RTTI_BAD_CAST` | Runtime | Checked `dyn_cast[Target](&base)` failed type check (`BadCast`) |

`BadTypeid`/`BadCast` are the *exception classes* of [`std-errors-library.md`](std-errors-library.md) (`BadTypeId`, `BadCast`); `RttiError` is the `Result`-flavoured twin, and the two convert both ways (`BadCast` carries `RttiError::ERR_RTTI_BAD_CAST` as its `code()`).

## 8.4 Thread-Safety, Memory Ownership & Platform Notes

- **`.rodata` RTTI immutability**: every `TypeInfo` descriptor is emitted once per canonical type into read-only `.rodata`, never heap-allocated and never freed (`'static` lifetime). Size: ~56 bytes per type (`canonical_name` is a slice into the string table); a program with 20 000 polymorphic types spends ~1.1 MB; `$rtti: false` strips non-polymorphic descriptors.
- **Thread-safety**: `TypeInfo` and `TypeIndex` are `Copy + Send + Sync + Hash + Ord`; comparing two `TypeInfo` pointers or `hash_id` values is lock-free and wait-free (`O(1)`).
- **Cross-DSO / shared library identity**: `TypeInfo.hash_id` is a 64-bit keyed SipHash of the canonical mangled module+type path, ensuring `equals()` remains valid across dynamically loaded `.so`/`.dll` plugins even if `.rodata` addresses differ.
- **Zero-cost `$comptime`**: all `$std::traits` and `$std::concepts` predicates are completely erased before SSA codegen (0 bytes, 0 instructions).
- **Platform**: descriptors are position-independent (`.rodata` relative relocations on ELF, `__DATA_CONST` on Mach-O, `.rdata` on PE); on ARM64 with PAC the vtable pointer is authenticated before `vtable[-1]` is read; GPU device code has no RTTI (`$typeid` is static-only there).
- **Determinism**: the solver visits instantiations in source order and caches by `(predicate, canonical type id)`; results do not depend on compile parallelism. Type-hash keys are part of the edition, so `hash_id` is identical on x86-64 and ARM64.

## 8.5 Parity with Other Standard Libraries

| Feature | C | C++20 | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Type predicates | `_Generic` | `<type_traits>` | `typing.get_origin` | Marker traits (`Copy`, `Sized`) | `Class<T>` | `$std::traits` |
| Generic constraints | – | `<concepts>` (`requires`) | `typing.Protocol` | Trait bounds (`T: Ord`) | `<T extends Comparable>` | `$std::concepts` (`$requires`) |
| Runtime type ID | – | `std::type_info` / `type_index` | `type(x)` / `isinstance` | `std::any::TypeId` | `Object.getClass()` | `TypeInfo` / `TypeIndex` / `$typeid` |
| Type transformations | – | `std::remove_const_t`, `decay_t` | `Annotated` | Associated types | – | `remove_const`, `decay`, `common_type` |
| Type-erased value | `void*` | `std::any` | any object | `dyn Any` | `Object` | `dyn Any`, `any_downcast_ref` |
| Layout queries | `sizeof`, `_Alignof`, `offsetof` | `sizeof`, `alignof`, `offsetof` | `ctypes.sizeof` | `size_of`, `align_of`, `offset_of!` | – | `size_of`, `align_of`, `offset_of` |
| Not provided | `typeof` (C23 exists; use `$typeid`) | `std::result_of`, `std::aligned_storage` | `inspect`, `__class__.__mro__` | `type_name` runtime for generic unsized, specialization | reflection by name (`Class.forName`) | – |

## 8.6 Migration table

| Source idiom | Vetra |
| :--- | :--- |
| C++ `template<typename T> requires std::integral<T>` | `$fn:"f"[T: Integral](T x)` |
| C++ `if constexpr (std::is_same_v<T, int>)` | `$if $comptime (is_same[T, i32]()) { ... }` |
| C++ `static_assert(std::is_trivially_copyable_v<T>)` | `$static_assert(is_trivially_copyable[T]())` |
| C++ `typeid(*p) == typeid(Derived)` | `$typeid(*p) == $typeid[Derived]` |
| C++ `dynamic_cast<D*>(p)` | `dyn_cast[D](p)` (a `Result`, never UB) |
| C++ `std::any_cast<T>(&a)` | `any_downcast_ref[T](&a)` |
| Rust `fn f<T: Copy + Send>(x: T)` | `$fn:"f"[T: Copy + Send](T x)` / `$requires (is_copy[T]() && is_send[T]())` |
| Rust `std::mem::size_of::<T>()` / `needs_drop::<T>()` | `size_of[T]()` / `needs_drop[T]()` |
| Rust `Any::downcast_ref::<T>()` | `any_downcast_ref[T](a)` |
| Java `obj instanceof Foo` / `Foo.class.isInstance(o)` | `$typeid(*o).is_derived_from($typeid[Foo])` or `dyn_cast[Foo](o).is_ok()` |
| Python `isinstance(x, int)`, `issubclass(A, B)` | `is_integral[T]()`, `is_base_of[B, A]()` (static) / `dyn_cast` (dynamic) |
| Python `typing.Protocol` | `$trait` + `implements[T, Trait]()` |
| C `_Generic(x, int: ..., double: ...)` | overloads or `$if $comptime (is_same[T, ...])` |

## 8.7 Test & Benchmark Guidance

- **Negative compilation tests (`vetra test --compile-fail`)**: verify each concept violation emits `E_TRAIT_CONCEPT_NOT_SATISFIED` pointing to the exact failing atomic predicate, and ambiguous overloads emit `E_TRAIT_AMBIGUOUS_OVERLOAD`.
- **RTTI stress**: test `$typeid(*null_ptr)` returns `Err(BadTypeid)` without crashing, and verify `TypeIndex` works as a `HashMap` key across threads.
- **Truth tables**: for the 25 sample types of the C++ standard's `<type_traits>` tests (int, `const volatile int`, `int*`, `int&`, arrays, enums, unions, classes, abstract/final/polymorphic classes, function types) assert the exact predicate vector of sections 2.2-2.4.
- **Subsumption tests**: `Integral` vs `SignedIntegral` overloads pick the narrower; `P || Q` vs `P` ambiguous; `!P` never subsumes.
- **Benchmarks**: compile-time cost of 10^4 `is_same` instantiations must stay under 40 ms (cache hit path); runtime `$typeid` equality <= 1 ns; `dyn_cast` <= 3 ns.

```vetra
$test: "type_trait_truth_table_primitives" {
    assert_true(is_integral[i32]());          assert_false(is_integral[f64]());
    assert_true(is_floating_point[f32]());    assert_true(is_arithmetic[u8]());
    assert_true(is_trivially_copyable[(i32, f64)]());
    assert_false(is_trivially_copyable[String]());
    assert_true(is_same[remove_cvref[&mut i32], i32]());
    assert_true(is_convertible[i16, i64]());  assert_false(is_convertible[i64, i16]());   # narrowing needs `as`
    assert_eq(size_of[Option[&u32]](), size_of[&u32]());                                  # niche
    assert_true(needs_drop[$list[i32]]());    assert_false(needs_drop[(i32, i32)]());
}

$test: "rtti_dyn_cast_and_null_guard" {
    $var: Box[dyn SensorDevice] s <- Box::new(LidarSensor { rpm: 600 });
    assert_true($typeid(*s).is_derived_from($typeid[SensorDevice]));
    assert_true(dyn_cast[LidarSensor](&*s).is_ok());
    assert_eq(dyn_cast[CameraSensor](&*s).unwrap_err().code(), RttiError::ERR_RTTI_BAD_CAST);
}
```

---

# 9. WORKED EXAMPLES

## 9.1 Constrained generics with subsumption

```vetra
at $env:$path::$default <- "std.concepts" get { "Integral", "TotallyOrdered" }

$concept: HashableKey[T] <- TotallyOrdered[T] && is_trivially_copyable[T]();

$fn:"clamp_val"[T: TotallyOrdered](T v, T lo, T hi) -> T {
    if (v < lo) { $ret lo; }
    if (v > hi) { $ret hi; }
    $ret v;
}

# `Integral` alone does NOT subsume `TotallyOrdered` (different atoms, rule 5.1), so the integer overload states both:
# `Integral[T] && TotallyOrdered[T]` is a conjunction that strictly subsumes `TotallyOrdered[T]` (rule 5.2) and wins for integers.
$fn:"clamp_val"[T: Integral](T v, T lo, T hi) -> T
    $requires (TotallyOrdered[T])
{
    $ret (v < lo) ? lo : ((v > hi) ? hi : v);
}

# Constrained generic midpoint without overflow
$fn:"checked_midpoint"[T: Integral](T a, T b) -> T
    $requires (!is_bool[T]())
{
    $ret a + ((b - a) // 2);
}
```

## 9.2 Concept-based serializer dispatch with detection idiom

```vetra
$concept: HasLen[T] <- $requires (&T v) { v.len() -> u64; };

$fn:"describe"[T](&T v) -> String {
    $if $comptime (conjunction[is_struct[T], HasLen[T]]()) {
        $ret f"{type_name[T]()} with {v.len()} elements";
    } $elif $comptime (is_arithmetic[T]()) {
        $ret f"{type_name[T]()} scalar of {size_of[T]() * 8} bits";
    } $else {
        $ret f"{type_name[T]()} ({size_of[T]()} bytes)";
    }
}
```

## 9.3 Plugin handler table keyed by `TypeIndex`

```vetra
$struct: HandlerTable { $field: HashMap[TypeIndex, Fn[(&dyn Any) -> Result[void, AnyError]]] by_type; }

$fn:"register"[T: Any](&mut HandlerTable t, Fn[(&T) -> Result[void, AnyError]] f) -> void {
    $fn:"handle"(&dyn Any a) -> Result[void, AnyError] {
        $match any_downcast_ref[T](a) { Some(x) => f(x), $none => Err(AnyError::from(BadCast { message: "handler type mismatch" })) }
    }
    t.by_type.insert(TypeIndex::of[T](), handle);     # multi-line body: a named $fn bound to a value, not a $lambda
}

$fn:"dispatch"(&HandlerTable t, &dyn Any msg) -> Result[void, AnyError] {
    $match t.by_type.get(&type_id_of_val(msg)) {
        Some(h) => h(msg),
        $none   => Err(AnyError::from(BadCast { message: "no handler for message type" }))
    }
}
```

---

# 10. GENERICS & TEMPLATES CREATION, SPECIALIZATION & METAPROGRAMMING STANDARD LIBRARY ($std::generics)

- **NOTE (merged document)**: this part was the document `std-generics-and-templates-library.md`; its sections keep their order and are numbered here as former number + 10 (its former section k is section 10+k of this document); a textual "Section k" inside this part means section 10+k.

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Generics & Templates Standard Library** (`$std::generics`, aliased as `$std::templates`, `$default` scope). It governs parameter syntax (type, const/NTTP, lifetime, template-template, GATs), creation across every language construct (`$fn`, `$struct`, `$cls`, `$enum`, `$trait`, `$routine`, `$chan`, `$stmac`), `$where` / `$requires` constraints & subsumption, specialization, `if $comptime`, variadic parameter packs & fold expressions, `$template` / `$build` AST synthesis, CRTP/mixins, expression templates, monomorphization vs `dyn Trait` dispatch, variance/`PhantomData`, compile-time `TypeList` metaprogramming, and production usage patterns. For **`$std::future`, `$std::annotations`, `$std::typing`, and `$std::types`**, see [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: this document is the **defining site** of the generic-parameter surface (`[T, N: usize, Container[_]]`, `$spec`, `$template`, variadics, `TypeList`, `dyn` dispatch) that the conventions delegate here ([`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) Section 12; [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) maps `where`/`requires` to "bounds in the parameter list and `$concepts`"). The diagnostics are the typed `$enum` `GenericsError` (Section 14.2, band `E3800..E3839`; the former ordinals `ERR_GEN_001`..`ERR_GEN_008` are documented aliases). Generics are a **compile-time** feature: every construct here is evaluated by the compiler (`COMPUTE` at build time); the only run-time artefacts are monomorphised code and `dyn` vtables, which are plain `COMPUTE` calls (Section 1.2). Constructs that the conventions do not define verbatim carry a `PENDING CONVENTION` marker (`R2-C6-04`, `R2-C6-05`).

## Table of contents

11. Architecture & generic compilation model (dual dispatch, execution model)
12. Generic parameter kinds & syntax (parameter rules, inference, defaults, const generics)
13. Creating generic entities across Vetra (functions, closures, structs, classes, enums, traits, aliases, async, coherence)
14. Constraints, `$where`, `$requires`, concepts, auto traits & subsumption
15. Specialization, `if $comptime` & instantiation control
16. Variadic generics, parameter packs & fold expressions
17. `$template` AST blueprints, CRTP, mixins & expression templates
18. Type erasure (`dyn Trait`), variance & binary-bloat prevention
19. Compile-time `TypeList` algorithms, meta-functions & diagnostics
20. End-to-end generic usage cookbook
21. Formal state machines (`$stmac`)
22. Compile-time template monomorphization pipeline (`$pl`)
23. Complete export declarations (`$export`)
24. Extended API reference: object safety, errors, monomorphization, parity, migration & tests

---

# 11. ARCHITECTURE & GENERIC COMPILATION MODEL (`$std::generics`)

Vetra pairs zero-overhead static monomorphization with controlled polymorphic type erasure so library authors never have to choose blindly between runtime speed and binary size:

| Sub-Namespace | Core Domain | Compilation Phase | `$vmem` Impact |
| :--- | :--- | :--- | :--- |
| **`$std::generics::params`** | Type, NTTP, Lifetime, Higher-Kinded, GATs, Turbofish | AST Parsing & Type Resolution | Zero runtime metadata unless `dyn` |
| **`$std::generics::creation`** | Generic `$fn`, `$struct`, `$cls`, `$enum`, `$trait`, `$routine`, `$stmac` | Monomorphizer / Lowering | Specialized code in `.text` |
| **`$std::generics::constraints`** | Inline bounds, `$where`, `$requires`, `$sealed`, Subsumption | Static Constraint Solver | Compile-time proof only |
| **`$std::generics::specialization`** | `$spec` full/partial specialization, `if $comptime`, `$instantiate` | Specialization Dispatch Table | Pruned dead branches |
| **`$std::generics::variadics`** | Packs (`Args...`), Fold expressions, `IndexSequence` | Recursive Pack Unroller | Unrolled inline instructions |
| **`$std::generics::templates`** | `$template` AST blueprints, `$build`, CRTP, Mixins, Expression Templates | AST Hygiene & Synthesis Engine | Zero intermediate heap buffers |
| **`$std::generics::dispatch`** | `$@ Monomorph`, `$@ PolymorphThin`, `dyn Trait` vtables, Variance | Codegen & Object-Safety Check | `.rodata` vtable + compact 2-word fat ptr |
| **`$std::generics::meta`** | `TypeList[Ts...]`, `TypeName`, `TypeHash`, `$static_assert`, Diagnostics | `$comptime` VM Evaluator | Zero runtime bytes unless inspected |

## 11.1 Dual Dispatch Model (`$monomorph` vs `$dyn_dispatch`)
1. **Static Monomorphization (Default)**: Generic instantiations `Vector[float32]` and `Vector[uint64]` emit distinct machine code specialized to exact SIMD register widths and alignment guarantees.
2. **Dynamic Existential Dispatch (`dyn Trait`)**: Values implementing trait interfaces can be erased behind `(data_ptr, vtable_ptr)` fat pointers when heterogeneous runtime collections or compact code footprint are preferred.

## 11.2 Execution model (Hyper-Async interplay)

| Phase | What runs | Class |
| :--- | :--- | :-: |
| Parsing, constraint solving, specialization selection, monomorphization, `$comptime` evaluation, `$template` expansion, `TypeList` algorithms | inside `vetrac` ([`compilation-engine.md`](../../engines/compilation-engine.md)); pure, deterministic, terminates under the instantiation limit (`ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT`) | build-time `COMPUTE` |
| Calls through a generic function after monomorphization | ordinary direct calls; zero overhead | `COMPUTE` |
| Calls through `dyn Trait` | one indirect call through `vtable[i]` (`call [rax+8*i]` on x86-64, `ldr`+`blr` on AArch64); no allocation, no lock | `COMPUTE` |
| Generic `$async $fn[T]`, `$routine[T]`, `$chan[T]` | the generic part is erased at compile time; each instantiation is an independent async function returning `$handle[R]` | `ASYNC` per instantiation |
| `$comptime` code | may not `$await`, `$yield`, perform I/O, read the clock or call non-`$comptime` functions (compile error); it runs on the compiler's evaluator, never on a routine | build-time only |

There is **no** `SYNC-GATE` in this library. Generic code is `Send`/`Sync`-polymorphic: auto-trait bounds propagate structurally (Section 4.3), so a generic `$routine[T]` spawned onto another worker requires `T: Send` and the compiler reports a missing bound at the instantiation site.

---

# 12. GENERIC PARAMETER KINDS & SYNTAX (`$std::generics::params`)

Parameters are declared uniformly inside square brackets `[...]` across all declarations and explicit turbofish call sites:

| Parameter Kind | Declaration Syntax | Example Use Case | Default Support |
| :--- | :--- | :--- | :--- |
| **Type Parameter** | `[T, U]` | Generic container element or key/value pair | `[T, Alloc <- DefaultAlloc[T]]` |
| **Const Value (NTTP)** | `[T, N: usize, M: AlignMode]` | Fixed arrays, ring capacities, SIMD lane widths | `[T, N: usize <- 64]` |
| **Lifetime / Region** | `['a, 'b: 'a, T: 'a]` | Borrow-checked `$ref(&'a T)` slices & iterators | Elided automatically when unambiguous |
| **Higher-Kinded / Template-Template** | `[Container[_], T]` | Storage-agnostic algorithm or graph builder | `[C[_] <- Vector[_]]` |
| **Associated Types & GATs** | `$trait` internal `$type: Item['a]` | Zero-copy lending iterators & stream decoders | `$type: Err <- Infallible` |
| **Variadic Pack** | `[Args...]` / `[N: usize...]` | Type-safe `Tuple[Args...]`, variadic `printf` / events | Allowed at trailing parameter position |

```vetra
# 1. Non-Type Const Parameter (NTTP) + Default Type Parameter
$struct: FixedRing[T, N: usize <- 64, Alloc <- DefaultArena] {
    $field: Arr[T: N] slots;
    $field: Alloc allocator;
}

# 2. Higher-Kinded Template-Template Parameter
$fn:"collect_into"[Container[_], Iter, T](Iter src) -> Container[T]
    $requires (IsIterable[Iter] && IsAppendable[Container, T])
{
    Container[T] out = Container[T]::with_capacity_hint(src.size_hint());
    for (T item in src) { out.push(item); }
    $ret out;
}

# 3. Generic Associated Type (GAT) inside Trait
$trait: LendingIterator {
    $type: Item['a] $where (Self: 'a);
    $fn:"next_ref"['a]() -> Option[Self::Item['a]];
}

# 4. Explicit Turbofish Calling vs Partial Inference (_)
FixedRing[float64, 128] sensor_ring = FixedRing[_, 128]::new();
Vector[int32] vec_out = collect_into[Vector, _, int32](sensor_ring.iter());
```

## 12.1 Parameter rules (normative)

1. **Order** in one parameter list: lifetimes first, then type/template-template/const parameters in any order, then at most one trailing pack (`Args...`). A defaulted parameter must not precede a non-defaulted one (`ERR_GEN_DEFAULT_PARAM_ORDER`), except that a pack may follow defaults.
2. **Const (non-type) parameter types** are restricted to types with structural equality known at compile time: all integer types, `bool`, `char`, `char32`, fieldless/`$enum` types, and `$struct`s whose fields are all of these types and which `$derive(Eq)` (C++20 structural types). `f32`/`f64`, `str`, pointers and references are **not** allowed (`ERR_GEN_CONST_PARAM_TYPE_INVALID`); float-valued behaviour is obtained with a `$const` of the instantiation instead (C++ allows `double` NTTP since C++20; Rust forbids it: Vetra follows Rust to keep type identity decidable).
3. **Const arguments** must be `$comptime`-evaluable. A const-expression in argument position is written in braces when it is not a literal or a single identifier: `FixedRing[u8, {N * 2}]` (Rust's `{ N * 2 }` rule). Two instantiations are the same type iff their evaluated const arguments are equal.
4. **Inference**: `_` asks the compiler to infer an argument from the call/initialiser context (Hindley-Milner-style unification within one function body; never across function boundaries, never from the return type of a *later* statement). A parameter that remains unconstrained is `ERR_GEN_CANNOT_INFER` with the unresolved parameter list in the diagnostic. Default arguments are used only when inference leaves a parameter unconstrained **and** a default exists; defaults never override an inferred value.
5. **Explicit arguments** (`f[A, B](...)`): may be a prefix of the list; the rest are inferred or defaulted.
6. **Lifetime parameters** follow the lifetime section of [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) (elision rules apply to `$fn`/`$mtd` signatures; struct fields must name them).
7. **Higher-kinded parameters** `C[_]`, `C[_, _]` accept any generic type constructor of matching arity, including partially applied aliases (`$type: Map1[V] <- HashMap[str, V]`).
8. **Scope**: a generic parameter is visible in the signature, bounds and body of its declaration only; shadowing an outer parameter is a lint (`L_SHADOWED_GENERIC`).
9. **Identity**: `Vector[i32]` declared in two packages is the same type; instantiation happens once per program per distinct argument tuple (deduplicated at link time, COMDAT-style).

---

# 13. CREATING GENERIC ENTITIES ACROSS VETRA (`$std::generics::creation`)

Every core language construct natively supports `[...]` generic parameterization:

## 13.1 Generic Functions, Methods & Generic Closures
```vetra
$fn:"swap_pair"[A, B]((A, B) p) -> (B, A) {
    $ret (p.1, p.0);
}

# Generic lambda closure capturing constrained types
$var generic_clamp = [T: TotallyOrdered](T val, T lo, T hi) -> T {
    if (val < lo) { $ret lo; }
    if (val > hi) { $ret hi; }
    $ret val;
};
```

## 13.2 Generic Structs, Classes (`$cls`), Enums (`$enum`) & Blanket Trait Impls (`$trait`)
```vetra
# Generic Class with $attr, $build constructor, and $method
$cls: ($name <- "BoundedCache"[K: Hash + Eq, V, MAX_CAP: usize]) {
    $attr: entries: HashMap[K, V];

    $build: () {
        $cslf.entries = HashMap[K, V]::with_capacity(MAX_CAP);
    }

    $method: "insert_checked"(K key, V value) -> Result[void, LengthError] {
        if ($cslf.entries.len() >= MAX_CAP) { $ret Err(LengthError::new("cache full")); }
        $cslf.entries.insert(key, value);
        $ret Ok(());
    }
}

# Generic Algebraic Enum
$enum: Either[L, R] {
    Left(L),
    Right(R)
}

# Blanket $trait implementation for every T satisfying Debug + Clone
$trait: PrintableClone { $fn:"print_cloned"() -> Self; }

$impl[T: Debug + Clone]: PrintableClone for T {
    $fn:"print_cloned"() -> Self {
        log_debug();
        $ret $cslf.clone();
    }
}
```

## 13.3 Generic Multi-Scale Routines, Channels & State Machines (`$stmac`)
- **Strict Invariant**: Parameterized state machines instantiate every individual state strictly as an individual `$struct: $state_*`.

```vetra
# Generic producer-consumer worker routine
$micro_routine: "generic_stage_worker"[InT: Send, OutT: Send, F: Fn(InT) -> OutT](
    $chan[InT] rx,
    $chan[OutT] tx,
    F mapper
) {
    for (InT item in rx) {
        tx <- mapper(item);
    }
}
```

---

## 13.4 Generic aliases, constants, async functions, associated items and trait coherence

```vetra
# Generic type alias and generic constant
$type: Pair[T]            <- (T, T);
$type: ByteRing[N: usize] <- FixedRing[u8, N];
$const: usize CACHE_LINE_WORDS[T] <- 64u / size_of[T]();        # a parameterised constant: one value per instantiation, folded at compile time

# Generic async function: each instantiation returns its own $handle[R]
$async $fn:"fetch_all"[K: Hash + Eq, V: Send](&[K] keys, Fn[$handle[V](K)] loader) -> Result[HashMap[K, V], FetchError] {
    $var: HashMap[K, V] out <- HashMap[K, V]::with_capacity(keys.len());
    for (K k in keys) { out.insert(k, await loader(k)); }
    $ret Ok(out);
}

# Trait with an associated type, an associated constant and a default method
$trait: Codec {
    $type: Item;
    $const: usize FRAME_BYTES;
    $fn:"encode"(&Self::Item v, &mut $buf[u8] out) -> Result[usize, EncodeError];
    $fn:"encode_all"(&[Self::Item] vs, &mut $buf[u8] out) -> Result[usize, EncodeError] {     # default body, overridable
        $var: usize n <- 0u;
        for (v in vs) { n <- n + $cslf.encode(v, out)?; }
        $ret Ok(n);
    }
}
```

**Trait coherence (impl overlap and orphan rules)**:

1. **Overlap**: two `$impl`s of the same trait for types that could unify are rejected (`ERR_GEN_OVERLAPPING_IMPL`) unless one is a `$spec` strictly more specific than the other (Section 5.1). Negative reasoning is limited to what is known in the *current package graph* (no "the downstream crate might implement it" assumption for `$sealed` traits).
2. **Orphan rule**: `$impl: Trait for Type` is allowed only if the trait **or** the type is defined in the current package (`ERR_GEN_ORPHAN_IMPL`); blanket impls `$impl[T]: Trait for T` are allowed only in the trait's own package (coherence matches Rust's orphan rules, as the conventions require).
3. **Associated type projection** `T::Item` is normalised at the use site; an unresolvable projection is `ERR_GEN_ASSOC_TYPE_UNRESOLVED`.
4. **Method resolution** order for `x.m()`: inherent methods, then methods of traits in scope (deref-chain), then blanket impls; ambiguity between two trait methods of the same name must be disambiguated with `Trait::m(&x)` (diagnostic names both traits).

---

# 14. CONSTRAINTS, `$where`, `$requires` & CONCEPT SUBSUMPTION (`$std::generics::constraints`)

> **PENDING CONVENTION (R2-C6-04)**: the conventions document the *bounds-in-the-parameter-list* form (`[T: Copy + Ord + Send]`) and `$concepts`; the separate `$where (...)` and `$requires (...)` clauses used in this document are not defined there (the language reference maps `where`/`requires` to "bounds ... and `$concepts`, no separate where-clause"). C: n/a (`_Generic`); C++20: `requires` clauses and `concept`; Java: bounded type parameters `<T extends A & B>` only; Python: `TypeVar(bound=...)`, `Protocol`; Rust: `where` clauses. Proposed Vetra form: keep `$where (...)` for bounds on associated types/lifetimes and `$requires (...)` for arbitrary `$comptime` boolean predicates, both after the parameter list as written below; owner to confirm.

Generics validate contracts statically at call sites using four complementary constraint layers:

1. **Inline Bounds**: `[T: Copy + Ord + Send]`
2. **Rich `$where` Clauses**: Supports bounds on associated types, complex composite bounds, and lifetime outlives (`T::Item: Hash, 'a: 'b`).
3. **`$requires` Compile-Time Expressions**: Arbitrary `$comptime` boolean predicates (`$requires (sizeof[T]() <= 64 && !is_bool[T]())`).
4. **Sealed Traits & Negative Bounds**: `$sealed` prevents downstream external implementations; negative bounds (`!Send`, `!Unpin`) express exclusion contracts cleanly.

## 14.1 Concept Subsumption & Overload Resolution
When multiple generic overloads satisfy a call site, the compiler automatically selects the **more constrained** overload using C++20 Concept Subsumption without ambiguity errors:

```vetra
# Base overload: ForwardIterator
$fn:"advance_iter"[It](mut &It it, usize dist)
    $requires (ForwardIterator[It])
{
    for (usize i = 0; i < dist; i += 1) { it.step_next(); }
}

# More constrained overload (subsumes ForwardIterator): O(1) RandomAccessIterator
$fn:"advance_iter"[It](mut &It it, usize dist)
    $requires (ForwardIterator[It] && RandomAccessIterator[It])
{
    it.jump_offset(dist as isize);   # Automatically picked for contiguous slices/Vectors
}
```

## 14.2 Concepts (`$concepts`), bound sugar and diagnostics

A **concept** is a named, reusable bound: a conjunction of trait bounds plus optional `$comptime` predicates. Concepts are *not* a separate type system: `[T: Numeric]` is exactly `[T: Add + Mul + Copy + Default]` after expansion.

```vetra
$concept: Numeric[T] <- Add[T] + Sub[T] + Mul[T] + Div[T] + Copy + Default;
$concept: SmallPod[T] <- Copy + $requires (size_of[T]() <= 16 && is_pod[T]());
$concept: ByteLike[T]  <- Copy + $requires (size_of[T]() == 1);

$fn:"dot"[T: Numeric, N: usize](&Arr[T: N] a, &Arr[T: N] b) -> T {
    $var: T acc <- T::default();
    for (usize i in 0..N) { acc <- acc + a[i] * b[i]; }
    $ret acc;
}
```

- **Subsumption**: concept `A` subsumes `B` iff the *atomic constraints* of `B` are a subset of those of `A` after normalisation (C++20 rules); `$requires` predicates are atomic and compared by token equality of the normalised expression, so two textually different predicates never subsume each other. This is what makes the overload pair of Section 4.1 deterministic.
- **Diagnostics quality** (`ERR_GEN_CONSTRAINT_UNSATISFIED`): the compiler prints the *innermost failing atomic constraint*, the instantiation chain (`while instantiating dot[bool, 3] at file:line`), and, for trait bounds, the closest implemented trait ("`bool` does not implement `Add[bool]`; `Add[u8]` exists"). Chains are truncated to 10 frames with `... N more` (`--verbose-instantiation` prints all).
- **Checking time**: bounds are checked at the **call site** (definition-time checking of the body against the declared bounds, as Rust; unlike C++ where unconstrained templates are checked at instantiation). A body that uses an operation not implied by its bounds is an error even if every current instantiation would work (`ERR_GEN_CONSTRAINT_UNSATISFIED` at the definition).

## 14.3 Auto traits and negative bounds

- **`Send`/`Sync`/`Unpin`/`Copy`** are auto traits: derived structurally for `$struct`/`$enum` and generic instantiations (`Vector[T]: Send` iff `T: Send`). A generic `$routine[T]` or `Thread::spawn` bound (`F: Send + 'static`) is satisfied only when the captured environment satisfies it.
- **Negative bounds** (`!Send`, `!Unpin`, `!Copy`) *assert* that a type does not implement the trait (checked, `ERR_GEN_NEGATIVE_BOUND_VIOLATION`) and let a `$spec` provide an alternative implementation for exactly those types. They are only usable for auto traits and `$sealed` traits (no open-world negative reasoning).
- **Opting out**: a type containing a raw pointer is `!Send + !Sync` unless it supplies an `$unsafe $impl: Send for T {}` (the `$unsafe` marker is the proof obligation).

> **PENDING CONVENTION (R2-C6-05)**: higher-ranked bounds (`for['a] F: Fn(&'a T) -> &'a U`) and the `'static` lifetime bound spelling used above are defined by the lifetime section of the struct/classes conventions only partially. C++: n/a; Java: n/a; Python: `Callable[[T], U]` without lifetimes; Rust: `for<'a>` HRTB. Proposed Vetra form: `for['a]` prefix inside bounds, written `F: for['a] Fn(&'a T) -> &'a U`.

---

# 15. SPECIALIZATION, `if $comptime` & INSTANTIATION CONTROL (`$std::generics::specialization`)

## 15.1 Full & Partial Specialization (`$spec`)
Provides dedicated high-efficiency data layouts or vectorized algorithms for specific type shapes while keeping the primary generic contract intact:

```vetra
# Primary template
$struct: PackedStorage[T] {
    $field: Vec[T] items;
}

# Full Specialization: Vectorized bit-packed storage for bool
$spec $struct: PackedStorage[bool] {
    $field: Vec[uint64] bit_words;
    $field: usize bit_count;
}

# Partial Specialization: Specialized storage for any pointer type [*mut U]
$spec[U] $struct: PackedStorage[*mut U] {
    $field: Vec[NonNull[uint8]] tagged_ptrs;
}
```

## 15.2 `if $comptime (...)` — Readable SFINAE Replacement
Replaces brittle SFINAE / `enable_if` overloads with single-function compile-time branch pruning (unselected branches are never codegen-lowered for unsupported operations):

```vetra
$fn:"fast_serialize"[T](const &T val, mut &[uint8] out) -> Result[usize, CastError] {
    if $comptime (is_trivially_copyable[T]() && is_pod[T]()) {
        # Zero-loop direct SIMD byte copy when T is Pod
        $const: usize sz = size_of[T]();
        mem_copy(out.as_mut_ptr(), (&val) as *const void, sz)?;
        $ret Ok(sz);
    } else {
        # Falls back to structured serializer trait for nested strings/vecs
        $ret val.encode_fields(out);
    }
}
```

## 15.3 Explicit Instantiation & Extern Templates (`$instantiate`, `$extern_template`)
Large monomorphic libraries can pre-compile canonical instantiations once in an implementation unit to slash incremental rebuild latency and eliminate duplicate ELF/PE COMDAT bloat:

```vetra
# Explicitly instantiate Vector[uint8] and Vector[float64] inside std_stl_precompiled.vtra
$instantiate $struct: Vector[uint8];
$instantiate $struct: Vector[float64];

# Suppress duplicate instantiation in client translation units (links against precompiled object)
$extern_template $struct: Vector[uint8];
```

## 15.4 Specialization rules in detail

| Rule | Behaviour |
| :--- | :--- |
| Selection | for an instantiation the compiler collects every matching `$spec`; the **most specialized** wins (strictly more specific parameter pattern); no match falls back to the primary template |
| Validity | a `$spec` must be *at least as constrained* as the primary and must name the same parameter count after substitution; a `$spec` that matches **no** type the primary could accept is `ERR_GEN_INVALID_SPECIALIZATION` |
| Layout independence | a specialization may change fields, methods and layout; generic code that relies on the primary's layout must use accessors/traits, not field names (a specialization that drops a field used by generic code is reported at the use site) |
| Partial ordering | `$spec[U] PackedStorage[*mut U]` is more specific than `PackedStorage[T]`; `$spec PackedStorage[*mut u8]` is more specific than the former |
| Ambiguity | two equally specific partial specializations -> `ERR_GEN_AMBIGUOUS_PARTIAL_SPEC` (resolved by adding a third that is more specific than both) |
| Order of declaration | irrelevant (no first-match semantics), unlike C++ overload sets of non-template functions |
| Cross-package | a `$spec` of a foreign generic is allowed only for a **local** type argument (orphan rule, Section 3.4) |
| Functions | functions are not partially specialized; use overloads constrained by `$requires`/concepts (Section 4.1) or `if $comptime` (Section 5.2) |

## 15.5 Instantiation cost control

- **Instantiation limits** (`ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT`, `ERR_GEN_INSTANTIATION_SIZE_LIMIT`): recursion depth 256; per-template instantiation count 4096 and per-program generated code 64 MiB by default (build-profile configurable).
- **Dedup**: identical machine code of different instantiations is merged at link time (`--icf=safe`-style identical-code-folding on `.text` hashes), which is why `Vector[*mut A]` and `Vector[*mut B]` often share code even without `$@ PolymorphThin`.
- **Compile-time budget**: `vetra build --time-instantiations` prints the top-20 instantiations by compile time and code size (analogue of `-ftime-trace` / `cargo llvm-lines`).
- **Incremental builds**: instantiations are cached by `(template hash, argument hashes, compiler version)` in the build cache, so a change to an unrelated function never re-instantiates a generic.

---

# 16. VARIADIC GENERICS, PARAMETER PACKS & FOLD EXPRESSIONS (`$std::generics::variadics`)

Zero-overhead variadic packs `[Args...]` enable arbitrarily typed tuples, structured formatters, event buses, and type-safe RPC signatures without runtime reflection:

```vetra
$fn:"pack_len"[Args...]() -> usize {
    $ret sizeof_pack[Args...];
}

# Unary Right Fold: sums 0..N numeric arguments inline at compile time
$fn:"sum_all"[Args: Numeric...](Args args...) -> CommonType[Args...] {
    $ret (args + ... + 0);
}

# Unary Left Boolean Conjunction Fold: validates all predicates
$fn:"all_true"[Bools...](Bools flags...) -> bool {
    $ret (... && flags);
}

# Iterate heterogeneously over a variadic pack without tuple allocation
$fn:"for_each_arg"[F, Args...](mut &F visitor, Args args...) -> void {
    (visitor(args), ...);
}

# Compile-time IndexSequence for unpack & tuple indexing
$struct: IndexSequence[Indices: usize...] {}
$type: MakeIndexSequence[N: usize] <- IntrinsicMakeIdxSeq[N];

$fn:"apply_tuple"[F, TupleArgs...](F func, (TupleArgs...) tup) -> InvokeResult[F, TupleArgs...] {
    $ret apply_with_seq(func, tup, MakeIndexSequence[sizeof_pack[TupleArgs...]]::new());
}
```

## 16.1 Pack rules (normative)

| Construct | Meaning | Notes |
| :--- | :--- | :--- |
| `[Args...]` | declares a type pack | at most one pack per list, trailing |
| `Args args...` | function parameter pack | one runtime parameter per pack element |
| `sizeof_pack[Args...]` | pack length, `$comptime usize` | C++ `sizeof...(Args)` |
| `pack[I]` / `args[I]` | index with a `$comptime` index | out of range -> `ERR_GEN_PACK_ARITY_MISMATCH` at compile time |
| `(f(args), ...)` | comma fold over the pack, left to right | the only guaranteed evaluation order |
| `(args + ... + init)` / `(... && flags)` | binary / unary right and left folds | empty pack: `+` -> `init`, `&&` -> `true`, `||` -> `false`; fold of `,` -> `$void`; other operators with an empty pack and no `init` are `ERR_GEN_PACK_ARITY_MISMATCH` |
| `Pair[Ts, Us]...` | parallel expansion (zip) | packs must have equal length |
| `(Tuple[Args...])` | tuple whose element types are the pack | `.0`, `.1`, ... indices are comptime |
| `$for (A in Args...) { ... }` | compile-time loop unrolled per element | body instantiated once per pack element; `A` is a type alias in the body |

Recursion over packs (`head/tail` splitting) is supported but folds and `$for` are preferred: they instantiate linearly instead of quadratically and do not consume the recursion limit.

```vetra
# Heterogeneous visitor: calls `f` for every element of a tuple without any allocation (the C++17 std::apply + fold idiom)
$fn:"for_each_tuple"[F, Ts...]((Ts...) t, F f) -> $void {
    $for (usize i in 0..sizeof_pack[Ts...]) { f(t[i]); }       # $for over a comptime range: unrolled, `t[i]` indexes with a comptime index
}

# Zipped parallel expansion: ties each type to its default
$struct: Defaults[Ts...] { $field: Tuple[Ts...] values; $fn:"new"() -> Defaults[Ts...] { $ret Defaults[Ts...] { values: (Ts::default(), ...) }; } }
```

---

# 17. `$template` AST BLUEPRINTS, CRTP, MIXINS & EXPRESSION TEMPLATES (`$std::generics::templates`)

Beyond parametric polymorphism (`[T]`), Vetra provides hygienic `$template` AST generators, `$build` type synthesis, static CRTP, policy mixins, and lazy SIMD expression trees.

## 17.1 Hygienic `$template` Macro-Blueprint & `$build` Synthesis
```vetra
# Reusable $template blueprint generating typed atomic counters + telemetry accessors
$template: "DefineMetricCounter"($StructName, $CounterType, $LabelStr) {
    $struct: $StructName {
        $field: atomic $CounterType count;
        $fn:"inc"() -> $CounterType { $ret $cslf.count.fetch_add(1) + 1; }
        $fn:"label"() -> str { $ret $LabelStr; }
    }
}

# Instantiate at compile time
$template_expand: "DefineMetricCounter"(HttpReqCounter, uint64, "http.requests.total");

# $build meta-synthesis for hardware-specialized kernels
$build: "SynthesizeFftButterfly"[DType: FloatingPoint, RADIX: usize](vmem_tier: VmemTier::Tier1Vram);
```

## 17.2 CRTP (Curiously Recurring Template Pattern) & Policy Mixins
```vetra
# Static zero-vtable polymorphism via CRTP
$cls: ($name <- "ComparableBase"[Derived]) {
    $method: "not_equal"(const &Derived rhs) -> bool {
        $ret !($cslf.as_derived().equals(rhs));
    }
}

# Orthogonal Policy-Based Host Class
$struct: NoBoundsCheck {}
$struct: StrictBoundsCheck {}

$cls: ($name <- "PolicyBuffer"[T, CheckPolicy <- StrictBoundsCheck, AllocPolicy <- DefaultArena]) {
    $attr: storage: Arr[T];
    $method: "read_at"(usize idx) -> Result[T, OutOfRange];
}
```

## 17.3 Lazy Expression Templates (Zero-Temporary SIMD Graph Fusion)
Arithmetic operations over large vectors (`y = a * x + b - c`) build a compile-time `ExprAdd[ExprMul[VecExpr, VecExpr], VecExpr]` AST node, fusing all operators into a **single register pass** with zero temporary heap arrays.

## 17.4 Hygiene, expansion and diagnostics rules

- **Hygiene**: identifiers introduced by the template body (locals, helper functions) live in a fresh syntax context and cannot capture or be captured by call-site identifiers; only names passed as `$Param` arguments are spliced verbatim. An attempt to read a call-site local by name from inside a template is `ERR_GEN_HYGIENE_CAPTURE_CONFLICT`; to intentionally break hygiene a parameter is passed explicitly (`$template_expand: "T"(local_name)`).
- **Parameter kinds**: `$Name` parameters are fragments: identifier, type, expression, statement list, item list; a fragment of the wrong syntactic class is rejected at expansion with the template name and parameter in the message (`ERR_GEN_TEMPLATE_EXPANSION_ERROR`).
- **Expansion time**: `$template_expand` runs after parsing and before name resolution of the *expanded* items; templates may expand templates (depth limit 64, `ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT`).
- **Spans**: diagnostics inside expanded code point at both the template body and the expansion site (`note: in this expansion of DefineMetricCounter`), the Rust `macro_rules` model.
- **Templates vs generics**: use `[T]` generics whenever the abstraction can be expressed in types; `$template` is for *declaration synthesis* (defining several items, names, or fields) that generics cannot express.
- **CRTP specifics**: `as_derived()` is a compile-time cast with no run-time check (`$cslf` is statically `Derived`); the derived type must implement the base's required methods or the instantiation fails with `ERR_GEN_CONSTRAINT_UNSATISFIED`. Static polymorphism via CRTP and `dyn Trait` are mutually exclusive on one type hierarchy only by choice, not rule.

---

# 18. TYPE ERASURE (`dyn Trait`), VARIANCE & BINARY-BLOAT PREVENTION (`$std::generics::dispatch`)

## 18.1 Monomorphization Bloat Control (`$@ PolymorphThin`, `$@ Monomorph`)
| Decorator / Strategy | Behavior | When to Use |
| :--- | :--- | :--- |
| **`$@ Monomorph`** *(Default)* | Separate specialized machine code per concrete `T` | Hot math, SIMD kernels, container inner loops |
| **`$@ PolymorphThin`** | Shares one `.text` body across equal-stride pointers/handles (`*mut T`, `Unique[T]`) | Large API wrappers (`HashMap` string/pointer key setup) saving 60–80% instruction cache |
| **`dyn Trait`** | 2-word fat pointer `(data_ptr, vtable_ptr)` with `.rodata` `TypeInfo` at `vtable[-1]` | Plugin registries, heterogeneous AST nodes, runtime `$typeid` / `is_instance` |
| **`impl Trait`** | Opaque existential return hiding concrete monomorphic type | Returning zero-alloc complex iterator adapters without naming iterator chains |

### RTTI Inside `dyn Trait` Fat Pointers
- Unlike C callbacks or erased `void*` structs that discard concrete type identity at compile time, every `dyn Trait` vtable reserves `vtable[-1]` for the concrete implementor's immutable `TypeInfo` descriptor, permitting `$typeid(dyn_ref)`, `is_instance[ConcreteType](dyn_ref)`, and checked `dyn_cast[ConcreteType](dyn_ref)` safely at runtime.

## 18.2 Subtyping Variance & `PhantomData[T]`
- **Covariance**: `&'a T`, `Box[T]` preserve subtype direction (`'static` -> `'short`).
- **Contravariance**: Function inputs `fn(&T)` reverse direction.
- **Invariance**: `mut &T`, `Cell[T]`, `RefCell[T]` forbid widening or narrowing to prevent heap corruption.
- **`PhantomData[T]` & `PhantomPinned`**: Zero-size (`0 B`) compiler markers instructing the borrow checker and drop checker about logical ownership/variance/immovability when wrapping raw `*mut T` handles.

```vetra
$struct: PhantomData[T] {}    # 0-byte marker encoding drop-check + variance
$struct: PhantomPinned {}     # 0-byte opt-out of Unpin for self-referential generic containers

$struct: TypedHandle[T] {
    $field: uint64 raw_id;
    $field: PhantomData[T] marker;
}
```

## 18.3 `dyn Trait` forms, layout and cost

| Form | Layout | Notes |
| :--- | :--- | :--- |
| `&dyn Trait` / `&mut dyn Trait` | `(data_ptr, vtable_ptr)`, 16 B | borrowed; no allocation |
| `Box[dyn Trait]` / `Unique[dyn Trait]` | 16 B fat pointer | owned; `$drop` via `vtable.drop` |
| `Shared[dyn Trait]` | `(ptr to [strong][weak][value], vtable_ptr)` | `Send + Sync` only with `dyn Trait + Send + Sync` |
| `dyn Trait + Send + Sync` | same vtable | marker traits are part of the type, not the vtable |
| `dyn A + B` | only for auto traits as the extra bounds | combining two non-auto traits needs a supertrait `$trait: AB : A + B` |

- **Vtable layout** (`.rodata`): `[-1] TypeInfo*`, `[0] drop`, `[1] size`, `[2] align`, then the object-safe methods in declaration order, then supertrait methods (supertrait vtables are *prefixes*, which makes **upcasting** `&dyn Sub -> &dyn Super` a pointer reinterpretation; upcasting between unrelated traits is `ERR_GEN_DYN_UPCAST_INVALID`).
- **Dispatch cost**: one load + one indirect call (~1-3 ns, predicted); no inlining across the call (devirtualisation happens when the concrete type is provable, `-O2`+).
- **Generic methods** on a trait are excluded from the vtable only when marked `$where (Self: Sized)`; otherwise the trait is not object-safe (Section 14.1).
- **Downcast**: `dyn_cast[Concrete](&dyn)` compares `TypeInfo` identity (`$typeid`) and costs one load and compare (RTTI model of [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) Section 9).
- **Any**: `&dyn Any` is `dyn` over the empty trait with RTTI only; `$typeid` replaces `std::any::type_name` for identity (names are for diagnostics, not identity).

---

# 19. COMPILE-TIME `TypeList` ALGORITHMS, META-FUNCTIONS & DIAGNOSTICS (`$std::generics::meta`)

Declarative compile-time operations over arbitrary type lists (`TypeList[Ts...]`):

```vetra
$struct: TypeList[Ts...] {}

# Compile-time metafunction transforms (0 bytes emitted at runtime)
$type: TypeListLen[List]                  <- MetaLen[List];
$type: TypeListHead[List]                 <- MetaHead[List];
$type: TypeListTail[List]                 <- MetaTail[List];
$type: TypeListConcat[ListA, ListB]       <- MetaConcat[ListA, ListB];
$type: TypeListContains[List, Target]     <- MetaContains[List, Target];
$type: TypeListIndexOf[List, Target]      <- MetaIndexOf[List, Target];
$type: TypeListUnique[List]               <- MetaDeduplicate[List];
$type: TypeListMap[List, Transformer]     <- MetaMap[List, Transformer];
$type: TypeListSortByAlign[List]          <- MetaSortAlignDesc[List];  # Minimizes struct padding waste!

# Instantiation-deferred static assertion & metadata reflection
$comptime $fn:"always_false"[T]() -> bool { $ret false; }
$comptime $fn:"type_name_of"[T]() -> str;
$comptime $fn:"type_hash_of"[T]() -> uint64;

$struct: SourceTemplateSite {
    $field: str generic_name;
    $field: str instantiated_args;
    $field: SourceLocation call_site;
}
```

## 19.1 Additional `TypeList` meta-functions and compile-time reflection

```vetra
$type: TypeListAt[List, I: usize]         <- MetaAt[List, I];            # out of range -> ERR_GEN_PACK_ARITY_MISMATCH
$type: TypeListReverse[List]              <- MetaReverse[List];
$type: TypeListFilter[List, Pred]         <- MetaFilter[List, Pred];     # Pred: a concept or `$comptime` predicate on a type
$type: TypeListZip[ListA, ListB]          <- MetaZip[ListA, ListB];      # equal lengths required
$type: TypeListFold[List, Init, F]        <- MetaFold[List, Init, F];    # type-level fold (F: binary meta-function)
$type: TypeListAppend[List, T]            <- MetaAppend[List, T];
$type: TypeListRemove[List, T]            <- MetaRemove[List, T];

# Reflection intrinsics (all $comptime-only; declared in the conventions, summarised here)
#   $fields_of[T](), $methods_of[T](), $variants_of[T](), $traits_of[T](), size_of[T](), align_of[T](), offset_of[T](field), $typeid[T], is_pod[T](), is_trivially_copyable[T]()
$comptime $fn:"total_field_bytes"[T]() -> usize {
    $var: usize n <- 0u;
    for (f in $fields_of[T]()) { n <- n + size_of_id(f.type_id); }
    $ret n;
}

$static_assert(size_of[PacketMeta]() == total_field_bytes[PacketMeta](), "PacketMeta must have no padding");
```

- Meta-functions are **pure type-level functions**: they never allocate at run time, are memoised per argument tuple, and count against the instantiation limit once per distinct application.
- `$static_assert(cond, msg)` inside a generic is evaluated per instantiation; use `always_false[T]()` in an untaken `else` branch to produce a clean "unsupported type" error instead of a cascade (C++ `static_assert(dependent_false<T>)`).
- Diagnostics from meta code: `$compile_error(msg)`/`$compile_warning(msg)` are the `$comptime` intrinsics of the directives document; both include the instantiation chain.

---

# 20. END-TO-END GENERIC USAGE COOKBOOK (`$std::generics::examples`)

Combining parameter packs, NTTPs, policies, `if $comptime`, and `$std::routines` end-to-end:

```vetra
# End-to-End 1: Variadic Type-Safe EventBus[Events...] routing strictly typed events
$struct: EventBus[Events...] {
    $field: TypeList[Events...] registered_types;

    $fn:"emit"[E](E event_payload)
        $requires (TypeListContains[TypeList[Events...], E] == true)
    {
        $cslf.dispatch_to_subscribers(event_payload);
    }
}

# End-to-End 2: Policy-Driven Cache-Aligned RingBuffer with Compile-Time Power-of-2 Guard
$fn:"make_aligned_ring"[T: Send + Copy, N: usize, BoundsPolicy <- StrictBoundsCheck]() -> FixedRing[T, N]
    $requires ((N & (N - 1)) == 0 && N > 0)
{
    $ret FixedRing[T, N]::new();
}
```

## 20.1 More worked examples

```vetra
# End-to-End 3: unit-safe quantities with phantom units (zero runtime cost, errors at compile time)
$struct: Metre {}      $struct: Second {}      $struct: MetrePerSecond {}
$struct: Quantity[Unit] { $field: f64 v; $field: PhantomData[Unit] unit; }

$impl[U]: Add[Quantity[U]] for Quantity[U] {
    $fn:"add"(Quantity[U] rhs) -> Quantity[U] { $ret Quantity[U] { v: $cslf.v + rhs.v, unit: PhantomData {} }; }
}
$fn:"speed"(Quantity[Metre] d, Quantity[Second] t) -> Quantity[MetrePerSecond] {
    $ret Quantity[MetrePerSecond] { v: d.v / t.v, unit: PhantomData {} };
}
# speed(d, d)  -> compile error: expected Quantity[Second], found Quantity[Metre]
# d + t        -> compile error: no impl Add[Quantity[Metre]] for Quantity[Second]

# End-to-End 4: compile-time-sized matrix multiply with dimension checking through const parameters
$struct: Matrix[T: Numeric, R: usize, C: usize] { $field: Arr[T: {R * C}] data; }
$fn:"matmul"[T: Numeric, R: usize, K: usize, C: usize](&Matrix[T, R, K] a, &Matrix[T, K, C] b) -> Matrix[T, R, C] {
    $var: Matrix[T, R, C] out <- Matrix[T, R, C]::zeroed();
    for (usize i in 0..R) { for (usize j in 0..C) {
        $var: T acc <- T::default();
        for (usize k in 0..K) { acc <- acc + a.data[i * K + k] * b.data[k * C + j]; }
        out.data[i * C + j] <- acc;
    } }
    $ret out;
}
# matmul(&Matrix[f32, 2, 3], &Matrix[f32, 4, 2]) -> ERR_GEN_CONSTRAINT_UNSATISFIED: K = 3 vs K = 4 (inner dimensions differ)

# End-to-End 5: typed builder (state encoded in type parameters; `build` exists only when both are Set)
$struct: Unset {}   $struct: Set[T] { $field: T value; }
$struct: ServerBuilder[Host, Port] { $field: Host host; $field: Port port; }
$impl[P]: ServerBuilder[Unset, P] { $fn:"host"(str h) -> ServerBuilder[Set[str], P] { $ret ServerBuilder { host: Set { value: h }, port: $cslf.port }; } }
$impl[H]: ServerBuilder[H, Unset] { $fn:"port"(u16 p) -> ServerBuilder[H, Set[u16]] { $ret ServerBuilder { host: $cslf.host, port: Set { value: p } }; } }
$impl: ServerBuilder[Set[str], Set[u16]] { $fn:"build"() -> Server { $ret Server::new($cslf.host.value, $cslf.port.value); } }
```

---

# 21. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 21.1 Template Instantiation & Monomorphization Pipeline FSM (`template_instantiation_fsm`)
```vetra
$struct: $state_tpl_parsed          { $id: 0; $name: "TPL_AST_PARSED"; }
$struct: $state_tpl_constraint_eval { $id: 1; $name: "TPL_CONSTRAINTS_CHECKING"; $requires_cnt: uint32; }
$struct: $state_tpl_spec_selected   { $id: 2; $name: "TPL_SPECIALIZATION_MATCHED"; }
$struct: $state_tpl_monomorphed     { $id: 3; $name: "TPL_MONOMORPH_LOWERED"; }
$struct: $state_tpl_codegen_emitted { $id: 4; $name: "TPL_CODEGEN_EMITTED"; }
$struct: $state_tpl_rejected        { $id: 5; $name: "TPL_CONSTRAINT_REJECTED"; }

$stmac: ($name <- "template_instantiation_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tpl_parsed;

    $transition: ($from <- &$state_tpl_parsed, $to <- &$state_tpl_constraint_eval, $guard <- (params_bound == true)) {
        $current_state <- &$state_tpl_constraint_eval;
    }
    $transition: ($from <- &$state_tpl_constraint_eval, $to <- &$state_tpl_spec_selected, $guard <- (constraints_satisfied == true)) {
        $current_state <- &$state_tpl_spec_selected;
    }
    $transition: ($from <- &$state_tpl_constraint_eval, $to <- &$state_tpl_rejected, $guard <- (constraints_satisfied == false)) {
        $current_state <- &$state_tpl_rejected;
    }
    $transition: ($from <- &$state_tpl_spec_selected, $to <- &$state_tpl_monomorphed, $guard <- (ast_cloning_complete == true)) {
        $current_state <- &$state_tpl_monomorphed;
    }
    $transition: ($from <- &$state_tpl_monomorphed, $to <- &$state_tpl_codegen_emitted, $guard <- (ir_lowered == true)) {
        $current_state <- &$state_tpl_codegen_emitted;
    }
}
```

## 21.2 Generic Parameterized Ring Buffer FSM (`generic_stmac_ring_fsm`)
```vetra
$struct: $state_gen_ring_empty { $id: 0; $name: "GEN_RING_EMPTY"; }
$struct: $state_gen_ring_ready { $id: 1; $name: "GEN_RING_PARTIAL"; $occupied: usize; }
$struct: $state_gen_ring_full  { $id: 2; $name: "GEN_RING_FULL"; }

$stmac[T, N: usize]: ($name <- "generic_stmac_ring_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_gen_ring_empty;

    $transition: ($from <- &$state_gen_ring_empty, $to <- &$state_gen_ring_ready, $guard <- (pushed_one == true)) {
        $current_state <- &$state_gen_ring_ready;
    }
    $transition: ($from <- &$state_gen_ring_ready, $to <- &$state_gen_ring_full, $guard <- (occupied == N)) {
        $current_state <- &$state_gen_ring_full;
    }
    $transition: ($from <- &$state_gen_ring_full, $to <- &$state_gen_ring_ready, $guard <- (popped_one == true)) {
        $current_state <- &$state_gen_ring_ready;
    }
    $transition: ($from <- &$state_gen_ring_ready, $to <- &$state_gen_ring_empty, $guard <- (occupied == 0)) {
        $current_state <- &$state_gen_ring_empty;
    }
}
```

## 21.3 Variadic Pack & Fold Expansion FSM (`variadic_fold_expansion_fsm`)
```vetra
$struct: $state_pack_captured  { $id: 0; $name: "PACK_CAPTURED"; $remaining_arity: usize; }
$struct: $state_pack_head_pop  { $id: 1; $name: "PACK_HEAD_SPLIT"; }
$struct: $state_pack_fold_step { $id: 2; $name: "PACK_FOLD_OP_EMITTED"; }
$struct: $state_pack_exhausted { $id: 3; $name: "PACK_EXPANSION_COMPLETE"; }

$stmac: ($name <- "variadic_fold_expansion_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pack_captured;

    $transition: ($from <- &$state_pack_captured, $to <- &$state_pack_head_pop, $guard <- (remaining_arity > 0)) {
        $current_state <- &$state_pack_head_pop;
    }
    $transition: ($from <- &$state_pack_captured, $to <- &$state_pack_exhausted, $guard <- (remaining_arity == 0)) {
        $current_state <- &$state_pack_exhausted;
    }
    $transition: ($from <- &$state_pack_head_pop, $to <- &$state_pack_fold_step, $guard <- (fold_op_applied == true)) {
        $current_state <- &$state_pack_fold_step;
    }
    $transition: ($from <- &$state_pack_fold_step, $to <- &$state_pack_captured, $guard <- (tail_rebound == true)) {
        $current_state <- &$state_pack_captured;
    }
}
```

---

# 22. COMPILE-TIME TEMPLATE MONOMORPHIZATION PIPELINE (`$pl`)

```vetra
$pl: ($name <- "template_monomorph_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "concept_check"   { $nano_routine: "evaluate_requires_clauses"() -> void {} }
    $stage: "specialize_emit" { $micro_routine: "lower_specialized_ssa_ir"() -> void {} }
}
```

---

# 23. COMPLETE EXPORT DECLARATIONS (`$export`)

```vetra
$export: {
    $enum:     { Either, GenericsError },
    $trait:    { LendingIterator, PrintableClone, Codec },
    $concept:  { Numeric, SmallPod, ByteLike },
    $type:     { Pair, ByteRing, TypeListAt, TypeListReverse, TypeListFilter, TypeListZip, TypeListFold, TypeListAppend, TypeListRemove },
    $struct:   { FixedRing, PackedStorage, IndexSequence, Quantity, Metre, Second, MetrePerSecond, Matrix, Unset, Set, ServerBuilder, Defaults, NoBoundsCheck, StrictBoundsCheck, PhantomData, PhantomPinned, TypedHandle, TypeList, SourceTemplateSite, EventBus, $state_tpl_parsed, $state_tpl_constraint_eval, $state_tpl_spec_selected, $state_tpl_monomorphed, $state_tpl_codegen_emitted, $state_tpl_rejected, $state_gen_ring_empty, $state_gen_ring_ready, $state_gen_ring_full, $state_pack_captured, $state_pack_head_pop, $state_pack_fold_step, $state_pack_exhausted },
    $obj:      { BoundedCache, ComparableBase, PolicyBuffer },
    $fn:       { collect_into, swap_pair, advance_iter, fast_serialize, pack_len, sum_all, all_true, for_each_arg, apply_tuple, always_false, type_name_of, type_hash_of, make_aligned_ring, for_each_tuple, total_field_bytes, dot, matmul, fetch_all, speed },
    $template: { DefineMetricCounter },
    $stmac:    { template_instantiation_fsm, generic_stmac_ring_fsm, variadic_fold_expansion_fsm },
    $pl:       { template_monomorph_pipeline }
}
```

---

# 24. EXTENDED API REFERENCE: OBJECT SAFETY, ERRORS, MONOMORPHIZATION & PARITY (`$std::generics`)

## 24.1 `dyn Trait` Object-Safety Rules & `$spec` Precedence

- **Object-safety (`dyn Trait`)**: a `$trait` is object-safe iff:
  1. All supertraits are object-safe and `$trait` does not require `Self: Sized` on the trait itself.
  2. Every dynamically dispatched method reaches the instance through `$cslf` (shared, exclusive, or by `Box[Self]` ownership), has no generic type parameters on the method, and does not return `Self` by value (methods marked `$where (Self: Sized)` are excluded from the vtable and remain callable on concrete types).
  3. Every vtable reserves slot `vtable[-1]` for `&'static TypeInfo` enabling `$typeid` and `dyn_cast`.
- **Specialization (`$spec`) ordering**: full specialization > partial specialization (more constrained pattern) > primary template. If two partial `$spec` declarations overlap with neither strictly more specialized, compilation fails with `ERR_GEN_AMBIGUOUS_PARTIAL_SPEC`.
- **Instantiation depth limit**: recursive template/pack expansion defaults to max depth `256` (configurable via `__comp_ir_lowering_flags__`), failing with `ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT` instead of hanging `vetrac`.

## 24.2 Error enum `GenericsError` (`E3800..E3839`)

> **Registry note (was R2-C6-01; owner decision R3)**: band `E3800..E3839` (`GenericsError`, the 40-code compile-time generics slot) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.4 (old-to-new table) and Section 8.12. The enum was moved from the runtime overflow range `E14440..E14459` (now retired, never reused, Section 8.14) because every `ERR_GEN_*` is a **compile-time diagnostic** surfaced by `vetrac`; `ERR_OOP_012` of the OOP conventions is the same condition as `ERR_GEN_NOT_OBJECT_SAFE`.

```vetra
@error_band("E3800..E3839")
$enum: GenericsError : u16 {
    ERR_GEN_CONSTRAINT_UNSATISFIED       = 3800,   # type/NTTP argument violates a bound, $where, $requires or concept
    ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT = 3801,  # template or TypeList recursion exceeded max depth (default 256)
    ERR_GEN_AMBIGUOUS_PARTIAL_SPEC       = 3802,   # two $spec patterns match equally with no subsumption winner
    ERR_GEN_NOT_OBJECT_SAFE              = 3803,   # dyn Trait formed for a trait with generic methods or Self-by-value returns
    ERR_GEN_PACK_ARITY_MISMATCH          = 3804,   # parallel pack expansion zips packs of unequal length; pack index out of range; empty fold without identity
    ERR_GEN_HYGIENE_CAPTURE_CONFLICT     = 3805,   # $template expansion attempted unhygienic identifier capture
    ERR_GEN_MISSING_EXTERN_INSTANTIATION = 3806,   # $extern_template declared without matching $instantiate in the linked unit
    ERR_GEN_VARIANCE_VIOLATION           = 3807,   # covariant/contravariant position used with invariant &mut T / Cell[T]
    ERR_GEN_OVERLAPPING_IMPL             = 3808,   # two $impl of one trait for unifiable types
    ERR_GEN_ORPHAN_IMPL                  = 3809,   # impl of a foreign trait for a foreign type
    ERR_GEN_CONST_PARAM_TYPE_INVALID     = 3810,   # const parameter of a non-structural type (f64, str, pointer, reference)
    ERR_GEN_CANNOT_INFER                 = 3811,   # a generic parameter remained unconstrained
    ERR_GEN_DEFAULT_PARAM_ORDER          = 3812,   # defaulted parameter before a non-defaulted one
    ERR_GEN_INSTANTIATION_SIZE_LIMIT     = 3813,   # instantiation count or generated code size limit exceeded
    ERR_GEN_INVALID_SPECIALIZATION       = 3814,   # $spec not a refinement of the primary template
    ERR_GEN_SEALED_TRAIT_VIOLATION       = 3815,   # impl of a $sealed trait outside its package
    ERR_GEN_ASSOC_TYPE_UNRESOLVED        = 3816,   # associated type projection cannot be normalised
    ERR_GEN_NEGATIVE_BOUND_VIOLATION     = 3817,   # type implements a trait excluded by a negative bound
    ERR_GEN_DYN_UPCAST_INVALID           = 3818,   # dyn upcast between unrelated traits
    ERR_GEN_TEMPLATE_EXPANSION_ERROR     = 3819    # $template fragment of the wrong syntactic class or malformed expansion
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_GEN_001` | `ERR_GEN_CONSTRAINT_UNSATISFIED` | Type/NTTP argument violates `$where` or `$requires` bound |
| `ERR_GEN_002` | `ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT` | Template or `TypeList` recursion exceeded max depth (default 256) |
| `ERR_GEN_003` | `ERR_GEN_AMBIGUOUS_PARTIAL_SPEC` | Two `$spec` patterns match equally with no subsumption winner |
| `ERR_GEN_004` | `ERR_GEN_NOT_OBJECT_SAFE` | `dyn Trait` formed for a trait with generic methods or `Self`-by-value returns |
| `ERR_GEN_005` | `ERR_GEN_PACK_ARITY_MISMATCH` | Parallel pack expansion `...` zips two packs of unequal length |
| `ERR_GEN_006` | `ERR_GEN_HYGIENE_CAPTURE_CONFLICT` | `$template` expansion attempted unhygienic identifier collision |
| `ERR_GEN_007` | `ERR_GEN_MISSING_EXTERN_INSTANTIATION` | `$extern_template` declared without matching `$instantiate` in linked unit |
| `ERR_GEN_008` | `ERR_GEN_VARIANCE_VIOLATION` | Covariant/contravariant position used with invariant `&mut T` / `Cell[T]` |
| (new) | `ERR_GEN_OVERLAPPING_IMPL` ... `ERR_GEN_TEMPLATE_EXPANSION_ERROR` | see enum comments |

The slot has 20 of 40 codes used (`E3820..E3839` are free headroom). The `ERR_GEN_NNN` ordinals are names only (error document Section 8.9). Where this document's prose says `ERR_GEN_003` etc. in older cross-references, read the symbolic variant.

## 24.3 Thread-Safety, Memory Ownership & Binary-Size Notes

- **`PhantomData[T]` & drop-check**: embedding `PhantomData[T]` inside a raw-pointer wrapper informs the borrow checker that dropping the wrapper may drop `T`, preventing dangling borrows in `$drop`. `PhantomPinned` opts out of `Unpin` for self-referential futures/coroutines.
- **Binary size**: use `$@ PolymorphThin` on large generic wrappers whose inner operations depend only on `(size, align, drop_fn)`, and `$instantiate` / `$extern_template` for ubiquitous instantiations like `Vector[u8]` and `HashMap[string, JsonValue]`.
- **Thread-safety**: generic containers inherit `Send` / `Sync` conditionally (`$impl[T: Send]: Send for Vector[T]`) with zero runtime cost.

## 24.4 Parity with Other Standard Libraries, Migration & Test Guidance

| Feature | C++20 | Python | Rust | Java | Vetra (`$std::generics`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Parametric generics | `template<typename T>` | `class Box[T]:` (3.12+) | `struct Box<T>` | `class Box<T>` (erased) | `$struct: Box[T]` (monomorphized) |
| Const generics (NTTP) | `template<size_t N>` | – | `const N: usize` | – | `[N: usize]` |
| Variadic packs & folds | `Args...`, `(args + ...)` | `TypeVarTuple` / `Unpack` | Declarative macros | Varargs (boxed) | `[Args...]`, `(args + ...)` |
| Compile-time branch | `if constexpr` | `if TYPE_CHECKING:` | – | – | `if $comptime (...)` |
| Dynamic dispatch | `virtual` vtable | Duck typing | `dyn Trait` | `interface` | `dyn Trait` (`vtable[-1]` RTTI) |
| Constraints | `requires`/`concept` | `Protocol`, `TypeVar(bound=)` | `where`, trait bounds | `<T extends A & B>` | `[T: A + B]`, `$requires`, `$concepts` |
| Specialization | full/partial template specialization | -- | unstable `min_specialization` | -- | `$spec` (local types only) |
| Variadic generics | parameter packs | `TypeVarTuple` | (macros; tuple impls) | varargs (boxed) | `[Args...]`, folds, `$for` |
| Higher-kinded | template-template parameters | -- | GATs (no HKT) | -- | `C[_]`, GATs |
| Reflection | P2996 (C++26) | `inspect`, runtime | proc-macros | `java.lang.reflect` (runtime) | `$fields_of[T]()` etc. (compile time only) |
| Not provided | SFINAE (use `if $comptime`/`$requires`) | runtime generics checks | negative reasoning on open traits | type erasure of generics (bytecode-level) | N-A |

## 24.5 Migration: other languages -> Vetra generics

| Source idiom | Vetra equivalent |
| :--- | :--- |
| C++ `template<class T> requires Integral<T> T f(T);` | `$fn:"f"[T: Integral](T x) -> T` |
| C++ `if constexpr (std::is_integral_v<T>)` | `if $comptime (is_integral[T]()) { ... } else { ... }` |
| C++ `template<class... Ts> void f(Ts... xs) { (g(xs), ...); }` | `$fn:"f"[Ts...](Ts xs...) -> void { (g(xs), ...); }` |
| C++ `extern template class Vector<int>;` | `$extern_template $struct: Vector[i32];` |
| Rust `fn f<T: Ord + Copy>(x: T) where T::Item: Hash` | `$fn:"f"[T: Ord + Copy](T x) $where (T::Item: Hash)` |
| Rust `struct S<const N: usize>` | `$struct: S[N: usize]` |
| Rust `impl<T: Display> Foo for T {}` | `$impl[T: Display]: Foo for T {}` |
| Rust `Box<dyn Trait + Send>` | `Box[dyn Trait + Send]` |
| Java `<T extends Comparable<T>> T max(List<T>)` | `$fn:"max"[T: Ord](&[T] xs) -> Option[T]` (monomorphized, no boxing) |
| Python `def f(x: T) -> T` with `T = TypeVar("T", bound=Ord)` | `$fn:"f"[T: Ord](T x) -> T` (checked, not advisory) |

- **Test guidance**: test `if $comptime` dead-branch pruning with types that lack methods used in the untaken branch; verify `ERR_GEN_NOT_OBJECT_SAFE` on non-object-safe `dyn Trait`; benchmark binary size before/after `$@ PolymorphThin` on `HashMap` wrappers. Compile-fail tests assert the exact diagnostic variant through the compile-fail facility of the testing engine ([`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md)). Also: property-test `TypeListSortByAlign` against a reference sort; fuzz the constraint solver with random bound graphs (no panics, termination within the instantiation limit); measure compile time of 10^4 trivial instantiations (budget < 2 s).

```vetra
at $env:$path::$default <- "std.generics" get { "PhantomData", "TypeList", "TypeListSortByAlign" }

$trait: Serializable { $fn:"byte_size"() -> usize; }

$fn:"total_wire_bytes"(items: &[&dyn Serializable]) -> usize {
    $var: usize acc <- 0u;
    for (item in items) { acc <- acc + item.byte_size(); }
    $ret acc;
}
```

