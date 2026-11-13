# COMPILE-TIME TYPE TRAITS, TYPEINFO & CONCEPTS LIBRARY ($std::traits / $std::concepts)

- **NOTE**: This specification defines the complete Compile-Time Metaprogramming, Reflection & Constraint Standard Library (`$std::traits` and `$std::concepts`), providing complete native equivalents for `<type_traits>`, `<typeinfo>`, and C++20 `<concepts>` (`$requires` clauses and zero-overhead `$comptime` constraint satisfaction), plus the Rust marker-trait vocabulary (`Send`, `Sync`, `Copy`, `Sized`) and `core::any` / `core::mem` type queries.
- **NOTE**: For the complete Standard Library specification covering generics/templates creation, parameter kinds, `$where`/`$requires` subsumption, specialization, variadic packs & fold expressions, `$template` AST synthesis, CRTP, `dyn Trait` dispatch, variance, and compile-time `TypeList` algorithms, see [`std-generics-and-templates-library.md`](std-generics-and-templates-library.md) (`$std::generics` / `$std::templates`). For `Serialize`, `Deserialize`, `Marshal`, and `ZeroCopyView` serialization traits, see [`std-serialization-and-marshal-library.md`](std-serialization-and-marshal-library.md) (`$std::serialize`). The runtime-type language rules (`$typeid`, `$dyn_cast`, `vtable[-1]`) are normative in [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) section 9; the layout of `TypeInfo` there is authoritative and this document follows it.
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

    $fn:"name"(&self) -> str { $ret self.canonical_name; }
    $fn:"short_name"(&self) -> str;             # last path segment without generic arguments
    $fn:"demangled_name"(&self) -> String;      # identical to name(); kept for C++ parity
    $fn:"hash_code"(&self) -> u64 { $ret self.hash_id; }
    $fn:"before"(&self, &TypeInfo rhs) -> bool { $ret self.hash_id < rhs.hash_id; }     # total order for sorted containers; unrelated to inheritance
    $fn:"equals"(&self, &TypeInfo rhs) -> bool { $ret self.hash_id == rhs.hash_id; }
    $fn:"is_derived_from"(&self, &TypeInfo candidate_base) -> bool {
        $ret (self.preorder - candidate_base.preorder) < candidate_base.subtree_size && candidate_base.preorder <= self.preorder;
    }
    $fn:"implements"(&self, &TypeInfo trait_info) -> bool;      # per-class sorted trait_table binary search, O(log k)
    $fn:"is_polymorphic"(&self) -> bool { $ret (self.flags & 0x08) != 0; }
}

$struct: TypeIndex {
    $field: *const TypeInfo info_ptr;
    $fn:"from_info"(&TypeInfo info) -> TypeIndex;
    $fn:"of"[T]() -> TypeIndex;                 # TypeIndex::from_info($typeid[T])
    $fn:"hash_code"(&self) -> u64;
    $fn:"name"(&self) -> str;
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
$trait: Any { $fn:"type_id"(&self) -> TypeIndex; }       # blanket-implemented for every 'static-equivalent type (no borrowed fields)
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

The iterator/range concept family (`InputIterator`, `ForwardIterator`, `BidirectionalIterator`, `RandomAccessIterator`, `ContiguousIterator`, `Sentinel`, `Range`, `SizedRange`, `ViewConcept`, `BorrowedRange`) is *owned* by [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md); this library only supplies the vocabulary they are built from (`Movable`, `Semiregular`, `WeaklyIncrementable`). The collection protocol traits (`Sequence`, `Mapping`, `Set`) are in [`std-collections-abc-library.md`](std-collections-abc-library.md).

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

> **PENDING CONVENTION (R2-C5-01)**: the band `E13377..E13378` is claimed by this document (last free core-std pocket `E13365..E13379`, shared with `ExceptionError` and `CollectionAbcError`) and needs its row in section 8.12 of the error document. Width 2 equals the variant count.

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

`BadTypeid`/`BadCast` are the *exception classes* of [`std-exceptions-library.md`](std-exceptions-library.md) (`BadTypeId`, `BadCast`); `RttiError` is the `Result`-flavoured twin, and the two convert both ways (`BadCast` carries `RttiError::ERR_RTTI_BAD_CAST` as its `code()`).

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
    t.by_type.insert(TypeIndex::of[T](), |a| {
        $match any_downcast_ref[T](a) { Some(x) => f(x), $none => Err(AnyError::from(BadCast { message: "handler type mismatch" })) }
    });
}

$fn:"dispatch"(&HandlerTable t, &dyn Any msg) -> Result[void, AnyError] {
    $match t.by_type.get(&type_id_of_val(msg)) {
        Some(h) => h(msg),
        $none   => Err(AnyError::from(BadCast { message: "no handler for message type" }))
    }
}
```
