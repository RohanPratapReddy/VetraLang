# GENERAL UTILITIES, VOCABULARY SUM TYPES, CHRONO, FUNCTIONAL & SOURCE LOCATION ($std::util)

- **NOTE**: This specification defines the complete General Utilities Standard Library (`$std::util`), covering `<utility>` (`Pair`, `exchange`, `swap`, `move`, `forward`, `IntegerSequence`, integer comparisons), `<tuple>` (`Tuple`, `tie`, `apply`, `tuple_cat`), vocabulary sum/type-erased types (`<optional>`, `<variant>`, `<any>`, `<expected>`, plus `Either`, `ControlFlow`, `Cow`), `<functional>` (`Function`, `MoveOnlyFunction`, `FunctionRef`, `ReferenceWrapper`, `invoke`, `bind`, `Hash`, functors), `<compare>` / `std::cmp` (`Ordering`, `Reverse`, `min`/`max`/`clamp`), `<typeinfo>` (`TypeInfo`, `TypeId`), `<chrono>` (clocks, durations, time points, calendars, timezones bridging [`std-time-library.md`](std-time-library.md)), and `<source_location>` (`SourceLocation` replacing legacy C file/line macros with safe `$comptime` metadata). For **`$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, and `$std::inspect`**, see [`std-functional-dataclasses-library.md`](std-functional-dataclasses-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution classes)**: Every API in this library is `COMPUTE` (pure-local, inline, non-blocking, no scheduler involvement) unless it is explicitly marked otherwise. There is no `SYNC-GATE` and no blocking-looking operation here. Calling a wrapped `$async` function through `Function[Sig]`/`invoke` returns the callee's `$handle[R]` unchanged (the wrapper itself never awaits). Clock reads in Section 4.2 are wait-free `COMPUTE`.
- **NOTE (ownership of shared vocabulary)**: `Result`, `Option`, `Expected`, `Unexpected`, `SourceLocation`, `BadOptionalAccess`, `BadVariantAccess`, `BadAnyCast`, `BadFunctionCall` and `AnyError` are **defined** in [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md); this library defines the *vocabulary-class* types (`Optional`, `Variant`, `Any`, `Function`, ...) and re-exports/aliases the shared names so that each symbol has exactly one definition site. `Optional[T]` is the C++-flavoured sibling of the language `Option[T]` (lossless conversions both ways, Section 3.1).

---

## TABLE OF CONTENTS

1. Architecture & sub-namespace layout
2. Core utilities, ordering & tuples
3. Vocabulary types (`Optional`, `Variant`, `Any`, `Expected`, `Either`, `ControlFlow`, `Cow`)
4. Function objects, chrono bridge, source location & type info
5. Formal state machine: variant & expected type-safe dispatch
6. Export declarations
7. Practical `Expected` & source-location example
8. Extended API reference (errors, ownership, parity, tests, benchmarks)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Constructs | Memory / Lowering |
| :--- | :--- | :--- | :--- |
| **`$std::util::core`** | `<utility>` | `Pair[T1, T2]`, `make_pair`, `swap`, `exchange`, `take`, `replace`, `forward`, `move`, `as_const`, `IntegerSequence`, `cmp_equal..cmp_greater_equal`, `in_range`, `to_underlying`, `identity`, `size_of`, `align_of`, `drop`, `forget` | Zero-overhead Register / Move |
| **`$std::util::cmp`** | `<compare>`, `<algorithm>` min/max | `Ordering`, `PartialOrdering`, `WeakOrdering`, `Reverse[T]`, `min`, `max`, `clamp`, `minmax`, `min_by`, `max_by`, `compare_three_way`, `lexicographical_compare` | Inline compare |
| **`$std::util::tuple`** | `<tuple>` | `Tuple[Types...]`, `make_tuple`, `tie`, `forward_as_tuple`, `tuple_cat`, `apply`, `make_from_tuple`, `TupleSize`, `ignore` | Inline Stack Record |
| **`$std::util::vocab`** | `<optional>`, `<variant>`, `<any>`, `<expected>` + `either`, `Cow` | `Optional[T]`, `Variant[Types...]`, `Monostate`, `Any`, `Expected[T, E]` (re-export), `Unexpected[E]` (re-export), `Either[L, R]`, `ControlFlow[B, C]`, `Cow[B]` | Tagged Union / SBO Buffer |
| **`$std::util::functional`** | `<functional>` | `Function[Sig]`, `MoveOnlyFunction[Sig]`, `FunctionRef[Sig]`, `ReferenceWrapper`, `invoke`, `invoke_r`, `bind`, `bind_front`, `bind_back`, `not_fn`, `mem_fn`, `Hash[T]`, `Hasher`, op functors | Inline SBO / Zero-Cost Dispatch |
| **`$std::util::chrono`** | `<chrono>` | `ChronoDuration`, `TimePoint`, `ChronoClock`, `YearMonthDay`, `YearMonthDayLast`, `YearMonthWeekday`, `ZonedTime`, `HhMmSs` (clocks themselves are the native `$std::time` clocks) | `RDTSC` / Monotonic Kernel Clock |
| **`$std::util::typeinfo`** | `<typeinfo>`, `<typeindex>` | `TypeInfo`, `TypeId`, `type_name[T]()`, `type_id[T]()`, `PhantomData[T]` | `.rodata` descriptors |
| **`$std::util::source_location`** | `<source_location>` | `SourceLocation` (`current`, `line`, `column`, `file_name`, `function_name`) | `.rodata` `$comptime` Struct |

- **Relation to the language**: tuples `(a, b)` and destructuring `(x, y) = f()` are language constructs ([`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md)); `Tuple[Types...]` is their library type. `Option[T]`/`Result[T, E]`/`match` are language-level ([`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 1).

> **PENDING CONVENTION (R2-C1-02)**: variadic type packs (`Types...` in generic parameter lists, `Ints...` value packs, and expansion of a pack `args...`) are used throughout the C++-derived vocabulary types of this document but are not defined in `docs/conventions/`. C++ has parameter packs (`template<class... Ts>`), Rust has none (per-arity impls up to 12 and macros), Java has only value varargs, Python has `TypeVarTuple` (PEP 646). Proposed Vetra form: `[Types...]` declares a type pack, `Tuple[A, B, C]` instantiates it, `*args` is the value-pack parameter and `sizeof...(Types)` is spelled `TupleSize[Tuple[Types...]]::value`; arity is unbounded at compile time but limited to `64` per instantiation (diagnostic `E1000`-range `PackTooLarge`).

---

# 2. CORE UTILITIES, ORDERING & TUPLES (`<utility>`, `<compare>`, `<tuple>`)

## 2.1 `Pair`, Swap/Exchange/Move Family, Integer Sequences

```vetra
$struct: Pair[T1, T2] {
    $field: T1 first;
    $field: T2 second;
    $fn:"new"(T1 a, T2 b) -> Pair[T1, T2];
    $fn:"swap"(&mut Pair[T1, T2] other) -> void;
    $fn:"into_tuple"(self) -> Tuple[T1, T2];
    $fn:"from_tuple"(Tuple[T1, T2] t) -> Pair[T1, T2];
    $fn:"as_refs"(&self) -> Pair[&T1, &T2];
}

$struct: IntegerSequence[T: Integral, Ints...] {
    $fn:"size"() -> u64;
}
$type: IndexSequence[Ints...] <- IntegerSequence[u64, Ints...];
$fn:"make_index_sequence"[N: u64]() -> IndexSequence[0, 1, ..., N-1];      # $comptime

$struct: IgnoreTag {}
$const: IgnoreTag ignore <- IgnoreTag {};

$fn:"make_pair"[T1, T2](T1 a, T2 b) -> Pair[T1, T2];
$fn:"swap"[T](&mut T a, &mut T b) -> void;
$fn:"exchange"[T, U <- T](&mut T obj, U new_val) -> T;
$fn:"take"[T: Default](&mut T obj) -> T;                  # replaces *obj with T::default(), returns the old value (Rust mem::take)
$fn:"replace"[T](&mut T obj, T new_val) -> T;             # Rust mem::replace (same as exchange; both names provided)
$fn:"move_val"[T](&mut T obj) -> T;
$fn:"forward_val"[T](T arg) -> T;
$fn:"as_const"[T](&T x) -> &T;
$fn:"drop"[T](T value) -> void;                           # runs $drop now (Rust mem::drop): the value is moved in and destroyed
$fn:"forget"[T](T value) -> void;                         # skips $drop (leak; use only with $unsafe ownership transfer)
$fn:"size_of"[T]() -> u64;                                # $comptime
$fn:"align_of"[T]() -> u64;                               # $comptime
$fn:"size_of_val"[T](&T v) -> u64;
$fn:"identity"[T](T x) -> T;                              # std::identity / Rust convert::identity
$fn:"to_underlying"[E: Enum](E e) -> UnderlyingOf[E];     # C++23 std::to_underlying
$fn:"in_range"[R: Integral, T: Integral](T value) -> bool;
$fn:"cmp_equal"[T: Integral, U: Integral](T a, U b) -> bool;
$fn:"cmp_not_equal"[T: Integral, U: Integral](T a, U b) -> bool;
$fn:"cmp_less"[T: Integral, U: Integral](T a, U b) -> bool;
$fn:"cmp_greater"[T: Integral, U: Integral](T a, U b) -> bool;
$fn:"cmp_less_equal"[T: Integral, U: Integral](T a, U b) -> bool;
$fn:"cmp_greater_equal"[T: Integral, U: Integral](T a, U b) -> bool;
```

- **Semantics**: `exchange(obj, v)`: `old <- obj; obj <- v; $ret old` (single `xchg` for register-sized trivially-copyable `T`). `take`/`replace` never leave `obj` uninitialised, which is why they are the sanctioned way to move out of `&mut` places (there are no moved-from "valid but unspecified" objects as in C++: a moved-from local is a compile-time use-after-move error `E0382`).
- **Move vs forward**: Vetra values move by default on last use; `move_val` exists for source parity with `std::move` and for `&mut` places; `forward_val` is the identity for perfect forwarding in generic code (reference collapsing is not needed because references are explicit types).
- **`drop`/`forget`**: `drop(x)` is a normal function whose parameter takes ownership, so the destructor runs at the end of the call (equivalent to ending the scope). `forget` bypasses `$drop` and is `$unsafe`-gated in `$release` for types with `$drop` to prevent accidental resource leaks (lint `L_FORGET_LEAK`).
- **Safe integer comparisons** (`cmp_*`, `in_range`): compare mathematical values across signed/unsigned widths without implicit conversion (`cmp_less(-1_i32, 1_u32) == true`); each is `O(1)` and branch-free (sign test + unsigned compare).
- **`size_of`/`align_of`** are `$comptime` constants following the layout rules of [`datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md); `size_of[Option[&T]] == 8` (null niche).
- **Complexity**: all `O(1)` register/stack operations; `swap` of large `T` is a bytewise exchange (`memcpy`-pair through a temporary of `min(size_of[T], 64)` bytes, vectorised).

## 2.2 Ordering, Min/Max/Clamp

```vetra
$enum: Ordering : i8 { Less = -1, Equal = 0, Greater = 1 }            # strong total order result (C++ strong_ordering, Rust Ordering)
$enum: PartialOrdering : i8 { Less = -1, Equivalent = 0, Greater = 1, Unordered = 2 }    # floats with NaN (C++ partial_ordering)
$enum: WeakOrdering : i8 { Less = -1, Equivalent = 0, Greater = 1 }   # equivalence without equality (C++ weak_ordering)

$impl: Ordering {
    $fn:"reverse"(&self) -> Ordering;
    $fn:"then"(&self, Ordering other) -> Ordering;                    # lexicographic chaining: Equal.then(x) == x
    $fn:"then_with"[F](&self, F f) -> Ordering;                       # lazy
    $fn:"is_lt"(&self) -> bool;  $fn:"is_le"(&self) -> bool;  $fn:"is_gt"(&self) -> bool;  $fn:"is_ge"(&self) -> bool;  $fn:"is_eq"(&self) -> bool;  $fn:"is_ne"(&self) -> bool;
}

$struct: Reverse[T] { $field: T value; }                              # reverses the order of T (Rust cmp::Reverse); heaps become max-heaps
$fn:"min"[T: Ord](T a, T b) -> T;                                     # returns `a` when equal (stable like C++ std::min)
$fn:"max"[T: Ord](T a, T b) -> T;                                     # returns `b` when equal (stable like C++ std::max)
$fn:"minmax"[T: Ord](T a, T b) -> (T, T);
$fn:"clamp"[T: Ord](T v, T lo, T hi) -> T;                            # $panic if lo > hi (precondition, like C++/Rust)
$fn:"min_by"[T, F](T a, T b, F cmp) -> T;
$fn:"max_by"[T, F](T a, T b, F cmp) -> T;
$fn:"min_by_key"[T, K: Ord, F](T a, T b, F key) -> T;
$fn:"compare_three_way"[T: Ord](&T a, &T b) -> Ordering;
$fn:"partial_compare"[T: PartialOrd](&T a, &T b) -> PartialOrdering;
$fn:"lexicographical_compare"[I1, I2](I1 first1, I2 first2) -> Ordering;
$fn:"total_cmp_f64"(f64 a, f64 b) -> Ordering;                        # IEEE 754 totalOrder: -NaN < -inf < ... < -0 < +0 < ... < +inf < +NaN
```

- `min`/`max` on floats require `PartialOrd` wrappers (`f64::min_nan_aware`); `min`/`max` of `Ord` types are total. `total_cmp_f64` provides sortable floats (Rust `f64::total_cmp`, C++20 `std::strong_order` for floats).
- `Ordering` values are the discriminants `-1/0/1` (not registry codes: it is not an error enum), directly usable as `i8` comparator results (`C qsort` convention: negative/zero/positive).

## 2.3 Tuples

```vetra
$class: "Tuple"[Types...] {
    $fn:"get"[I: u64]() -> &ElemAt[I];
    $fn:"get_mut"[I: u64]() -> &mut ElemAt[I];
    $fn:"size"() -> u64;
    $fn:"swap"(&mut Tuple[Types...] other) -> void;
    $fn:"map"[F](self, F f) -> Tuple[MapTypes];                       # element-wise (all elements same callable shape)
    $fn:"to_array"[T](self) -> Arr[T];                                 # homogeneous tuples only
}
$fn:"make_tuple"(*args) -> Tuple;
$fn:"tie"(*mut_refs) -> Tuple;
$fn:"forward_as_tuple"(*args) -> Tuple;                               # tuple of references
$fn:"tuple_cat"(*tuples) -> Tuple;
$fn:"apply"[Fn, Tup](Fn f, Tup t) -> auto;
$fn:"make_from_tuple"[T, Tup](Tup t) -> T;
$struct: TupleSize[Tup] { $const: u64 value; }
```

- **Layout**: fields are laid out in declaration order with natural alignment; `size_of[Tuple[u8, u32, u8]] == 12` (no reordering by default; `@layout(reorder)` lets the compiler sort by alignment: `8`). The empty tuple is `$void` (`size 0`).
- **Comparison**: `==`/`<` are lexicographic when every element supports them; `$derive(Hash)` hashes elements in order with `Hasher::write` (Section 4.1).
- **`tie`/`ignore`**: `tie(a, b) = f()` assigns through references (C++ `std::tie`); in Vetra prefer destructuring `(a, b) = f()`; `ignore` discards a position: `tie(x, ignore) = pair`.
- **Limits**: `64` elements per tuple (pack limit, `R2-C1-02`); conversions `Pair <-> Tuple[T1, T2]` are lossless and free.

---

# 3. VOCABULARY TYPES (`<optional>`, `<variant>`, `<any>`, `<expected>`, `Either`, `ControlFlow`, `Cow`)

## 3.1 `Optional[T]` (and its relation to `Option[T]`)

```vetra
# 1. Optional[T] (<optional>)
$struct: NullOptTag {}
$const: NullOptTag nullopt <- NullOptTag {};

$struct: InPlaceTag {}
$const: InPlaceTag in_place <- InPlaceTag {};

$class: "Optional"[T] {
    $field: bool has_val;
    $field: T storage;

    $fn:"has_value"() -> bool { $ret has_val; }
    $fn:"value"() -> Result[&T, UtilError];                           # ERR_UTIL_BAD_OPTIONAL_ACCESS when empty (exception form: BadOptionalAccess)
    $fn:"value_or"(T default_val) -> T;
    $fn:"value_or_else"[Fn](Fn f) -> T;                               # lazy default
    $fn:"and_then"[Fn](Fn f) -> auto;
    $fn:"transform"[Fn](Fn f) -> auto;
    $fn:"or_else"[Fn](Fn f) -> Optional[T];
    $fn:"filter"[P](P pred) -> Optional[T];
    $fn:"map_or"[U, Fn](U default_val, Fn f) -> U;
    $fn:"zip"[U](Optional[U] other) -> Optional[Pair[T, U]];
    $fn:"flatten"() -> auto;                                          # Optional[Optional[T]] -> Optional[T]
    $fn:"emplace"(*args) -> &mut T;                                   # constructs in place, destroying any previous value
    $fn:"take"() -> Optional[T];                                      # moves the value out, leaves empty
    $fn:"replace"(T new_val) -> Optional[T];
    $fn:"swap"(&mut Optional[T] other) -> void;
    $fn:"reset"() -> void;
    $fn:"into_option"(self) -> Option[T];                             # lossless
    $fn:"from_option"(Option[T] o) -> Optional[T];                    # lossless
    $fn:"is_some_and"[P](P pred) -> bool;
}
```

- **Layout**: `Optional[T]` uses the null niche for pointers/references/handles and `bool`/enum niches (Section 1.7 of the error document); otherwise `{has_val: u8, pad, storage}` (`size_of[Optional[u64]] == 16`). No heap allocation, `T` stored inline.
- **Ordering/hash**: `nullopt < any value`; comparison is `has_value` first, then `T` order; hash of empty is a fixed constant, hash of a value is `Hash[T]`.
- **Why both `Optional` and `Option`**: `Option[T]` is the language-level algebraic type used with `?` and `match`; `Optional[T]` is the C++-compatible class with in-place construction and `value()` semantics so C++-style code ports mechanically. APIs in new Vetra code take/return `Option[T]`; `Optional[T]` appears in interop/FFI headers.

## 3.2 `Variant[Types...]`, `Monostate`

```vetra
# 2. Type-Safe Tagged Union Variant[Types...] (<variant>)
$struct: Monostate {}

$class: "Variant"[Types...] {
    $field: u64 active_idx;
    $fn:"index"() -> u64 { $ret active_idx; }
    $fn:"valueless_by_exception"() -> bool;
    $fn:"emplace"[I: u64](*args) -> &mut ElemAt[I];                   # destroys the active alternative, constructs alternative I in place
    $fn:"swap"(&mut Variant[Types...] other) -> void;
    $fn:"get_if"[T]() -> Option[&T];                                  # std::get_if: None when the alternative is not active
    $fn:"get_if_mut"[T]() -> Option[&mut T];
}
$fn:"holds_alternative"[T, Types...](&Variant[Types...] v) -> bool;
$fn:"variant_get"[T, Types...](&Variant[Types...] v) -> Result[&T, UtilError];     # ERR_UTIL_BAD_VARIANT_ACCESS (exception form BadVariantAccess)
$fn:"variant_get_index"[I: u64, Types...](&Variant[Types...] v) -> Result[&ElemAt[I], UtilError];
$fn:"variant_visit"[Visitor, Variants...](Visitor vis, *Variants) -> auto;
$fn:"overloaded"(*lambdas) -> Visitor;                             # combines closures into one visitor (the C++ `overloaded{...}` idiom)
```

- **Layout**: tag (`u8` for `<= 255` alternatives, else `u16`) + union sized to the largest alternative, aligned to the largest alignment; niche optimisation applies when exactly one alternative has a niche-bearing payload.
- **Exhaustiveness**: `variant_visit` requires a visitor callable for every alternative (compile-time `E1000`-range `NonExhaustiveVisit` otherwise); for new code prefer a language `$enum` with payloads and `match` (exhaustive by construction); `Variant` is for open sets of existing types.
- **`valueless_by_exception`**: Vetra moves cannot throw in `$noexcept` types, so the valueless state arises only when an alternative's constructor `$panic`s during `emplace`/assignment under `-C panic=unwind`; the variant is then left valueless and any `variant_get`/`visit` returns `ERR_UTIL_VALUELESS_VARIANT`.
- **Ordering/hash**: by `index()` first, then the active value (`valueless` sorts first).

## 3.3 `Any` (RTTI-checked type erasure)

```vetra
# 3. Type-Erased Single Value Any (<any> - RTTI-Safe Alternative to C void*)
# Unlike C void* (which erases its target type after compilation), Any pairs obj_ptr with rtti_ptr (*const TypeInfo)
# so runtime code can inspect val.type() == $typeid[T] before safe checked any_cast[T].
$class: "Any" {
    $field: *const TypeInfo rtti_ptr;
    $field: *void obj_ptr;
    $fn:"has_value"() -> bool;
    $fn:"type"() -> &TypeInfo;                # Returns runtime $typeid descriptor of stored value
    $fn:"reset"() -> void;
    $fn:"is"[T]() -> bool;                    # type() == type_id[T]()
    $fn:"downcast_ref"[T]() -> Option[&T];    # checked, no error payload
    $fn:"downcast"[T](self) -> Result[T, Any];# on mismatch returns the Any back (Rust Box[dyn Any]::downcast)
    $fn:"emplace"[T](*args) -> &mut T;
    $fn:"swap"(&mut Any other) -> void;
}
$fn:"any_cast"[T](&Any operand) -> Result[&T, UtilError];     # ERR_UTIL_BAD_ANY_CAST (exception form BadAnyCast)
$fn:"make_any"[T](*args) -> Any;
```

> **PENDING CONVENTION (R2-C1-03)**: `$typeid[T]` (compile-time type descriptor), `TypeInfo`/`TypeId`, `type_name[T]()` and the `TypeInfo` runtime descriptor are referenced by several std docs but not defined in `docs/conventions/`. C++ `typeid(T)`/`std::type_info`/`std::type_index`, Java `Class<T>`, Python `type(x)`, Rust `TypeId::of::<T>()`/`any::type_name::<T>()`. Proposed: `$typeid[T]` is a `$comptime` expression of type `TypeId` (`u128` registry-stable hash of the fully-qualified type, never the mangled name), `type_info(&dyn Any)`/`Any::type()` give `&TypeInfo { id, name, size, align, drop_fn }`.

- **SBO**: payloads that are trivially relocatable and `<= 24` bytes (and `align <= 8`) are stored inline in `Any` without heap allocation; larger payloads heap-allocate from the caller's `$std::mem` allocator and free deterministically on `reset()` or drop. `Any` requires `T: Clone` only for `Clone for Any` (`CloneableAny`); the default `Any` is move-only (like `Box<dyn Any>`).
- **Soundness**: `any_cast[T]` compares the stored `TypeId` (128-bit hash) *and* `size`/`align`, so a hash collision cannot produce a mis-sized reference (collision probability `2^-128`; the type registry rejects collisions at link time).

## 3.4 `Expected[T, E]` and `Unexpected[E]` (re-exports)

```vetra
# 4. Expected[T, E] (<expected> - C++23, interops natively with Result[T, E])
# Definition site: std-errors-and-exceptions-library.md Section 3 (`$enum: Expected[T, E] { Value(T), Unexpected(E) }`, `$struct: Unexpected[E]`).
$use: $std::errors::{Expected, Unexpected};
$type: Expected <- $std::errors::Expected;                          # re-export, one definition site
$struct: UnexpectTag   {}
$const: UnexpectTag unexpect <- UnexpectTag {};

$impl: Expected[T, E] {                                             # vocabulary-class API on top of the algebraic type
    $fn:"has_value"(&self) -> bool;
    $fn:"value"(&self) -> Result[&T, UtilError];                    # ERR_UTIL_BAD_EXPECTED_ACCESS on the error state
    $fn:"error"(&self) -> &E;                                       # precondition !has_value(): $panic otherwise
    $fn:"value_or"(&self, T fallback) -> T;
    $fn:"error_or"(&self, E fallback) -> E;
    $fn:"and_then"[Fn](self, Fn f) -> auto;
    $fn:"or_else"[Fn](self, Fn f) -> auto;
    $fn:"transform"[Fn](self, Fn f) -> auto;
    $fn:"transform_error"[Fn](self, Fn f) -> auto;
    $fn:"swap"(&mut self, &mut Expected[T, E] other) -> $void;
    $fn:"emplace"(&mut self, *args) -> &mut T;
    $fn:"to_result"(self) -> Result[T, E];                          # lossless
    $fn:"from_result"(Result[T, E] r) -> Expected[T, E];            # lossless
}
```

## 3.5 `Either[L, R]`, `ControlFlow[B, C]`, `Cow[B]`

```vetra
$enum: Either[L, R] {                                               # Rust `either::Either`; two-way sum without error semantics
    Left(L),
    Right(R)
}

$impl: Either[L, R] {
    $fn:"is_left"(&self) -> bool;  $fn:"is_right"(&self) -> bool;
    $fn:"left"(self) -> Option[L];  $fn:"right"(self) -> Option[R];
    $fn:"map_left"[L2, F](self, F f) -> Either[L2, R];
    $fn:"map_right"[R2, F](self, F f) -> Either[L, R2];
    $fn:"either"[T, F, G](self, F on_left, G on_right) -> T;        # fold
    $fn:"flip"(self) -> Either[R, L];
    $fn:"unwrap_left"(self) -> L;                                    # $panic on Right (ERR_UTIL_EITHER_SIDE in checked forms)
}

$enum: ControlFlow[B, C] {                                          # Rust ops::ControlFlow: early-exit signalling in visitors/fold
    Continue(C),
    Break(B)
}

$impl: ControlFlow[B, C] {
    $fn:"is_break"(&self) -> bool;  $fn:"is_continue"(&self) -> bool;
    $fn:"break_value"(self) -> Option[B];
    $fn:"map_break"[B2, F](self, F f) -> ControlFlow[B2, C];
}

$enum: Cow[B] {                                                     # clone-on-write: borrowed view or owned value (Rust borrow::Cow)
    Borrowed(&B),
    Owned(OwnedOf[B])
}

$impl: Cow[B] {
    $fn:"is_borrowed"(&self) -> bool;
    $fn:"to_mut"(&mut self) -> &mut OwnedOf[B];                      # clones on first mutation: O(size) once, then O(1)
    $fn:"into_owned"(self) -> OwnedOf[B];
    $fn:"as_ref"(&self) -> &B;
}
```

- `Either` converts to `Result` with `into_result()`; its two sides are symmetric (`Left`/`Right` have no success/failure bias). `ControlFlow` is the return type of short-circuiting visitors (`try_for_each`, tree walkers); `?` is not defined on it (use `match`).
- `Cow[str]` is the idiom for "returns the input unchanged unless it needed escaping" (zero allocation on the fast path).

---

# 4. FUNCTION OBJECTS, CHRONO, SOURCE LOCATION & TYPE INFO (`<functional>`, `<chrono>`, `<source_location>`, `<typeinfo>`)

## 4.1 Function Wrappers, Binders & Operators (`<functional>`)

```vetra
$class: "Function"[Sig] {
    $fn:"is_bound"() -> bool;
    $fn:"call"(*args) -> auto;
    $fn:"swap"(&mut Function[Sig] other) -> void;
    $fn:"target"[F]() -> Option[&F];                                   # RTTI-checked access to the stored callable (std::function::target)
    $fn:"clear"() -> void;
}

$class: "MoveOnlyFunction"[Sig] {
    $fn:"is_bound"() -> bool;
    $fn:"call"(*args) -> auto;
}

$class: "FunctionRef"[Sig] {                                           # non-owning, 2 words: (data ptr, thunk); C++26 function_ref
    $fn:"new"[F](&F callable) -> FunctionRef[Sig];
    $fn:"call"(&self, *args) -> auto;
}

$struct: ReferenceWrapper[T] {
    $field: *mut T ptr;
    $fn:"get"() -> &mut T;
}
$fn:"ref_wrap"[T](&mut T x) -> ReferenceWrapper[T];                    # std::ref
$fn:"cref_wrap"[T](&T x) -> ReferenceWrapper[&T];                      # std::cref

# Transparent operator functors (callable on any pair of operands supporting the operator)
$struct: Plus[T]        { $fn:"apply"(T a, T b) -> T { $ret a + b; } }
$struct: Minus[T]       { $fn:"apply"(T a, T b) -> T { $ret a - b; } }
$struct: Multiplies[T]  { $fn:"apply"(T a, T b) -> T { $ret a * b; } }
$struct: Divides[T]     { $fn:"apply"(T a, T b) -> T { $ret a / b; } }
$struct: Modulus[T]     { $fn:"apply"(T a, T b) -> T { $ret a % b; } }
$struct: Negate[T]      { $fn:"apply"(T a) -> T { $ret -a; } }
$struct: EqualTo[T]     { $fn:"apply"(&T a, &T b) -> bool { $ret a == b; } }
$struct: NotEqualTo[T]  { $fn:"apply"(&T a, &T b) -> bool { $ret a != b; } }
$struct: LessCmp[T]     { $fn:"apply"(&T a, &T b) -> bool { $ret a < b; } }
$struct: GreaterCmp[T]  { $fn:"apply"(&T a, &T b) -> bool { $ret a > b; } }
$struct: LessEqual[T]   { $fn:"apply"(&T a, &T b) -> bool { $ret a <= b; } }
$struct: GreaterEqual[T]{ $fn:"apply"(&T a, &T b) -> bool { $ret a >= b; } }
$struct: LogicalAnd[T]  { $fn:"apply"(T a, T b) -> bool { $ret a && b; } }
$struct: LogicalOr[T]   { $fn:"apply"(T a, T b) -> bool { $ret a || b; } }
$struct: LogicalNot[T]  { $fn:"apply"(T a) -> bool { $ret !a; } }
$struct: BitAnd[T]      { $fn:"apply"(T a, T b) -> T { $ret a & b; } }
$struct: BitOr[T]       { $fn:"apply"(T a, T b) -> T { $ret a | b; } }
$struct: BitXor[T]      { $fn:"apply"(T a, T b) -> T { $ret a ^ b; } }
$struct: BitNot[T]      { $fn:"apply"(T a) -> T { $ret ~a; } }
$trait: Hasher {
    $fn:"write"(&mut self, &[u8] bytes) -> $void;
    $fn:"write_u64"(&mut self, u64 v) -> $void;
    $fn:"finish"(&self) -> u64;
}
$struct: Hash[T]        { $fn:"compute"(&T key) -> u64; $fn:"hash_into"[H: Hasher](&T key, &mut H state) -> $void; }
$fn:"hash_combine"(u64 seed, u64 value) -> u64;                       # boost-style: seed ^ (value + 0x9e3779b97f4a7c15 + (seed << 6) + (seed >> 2))

$fn:"invoke"[Fn](Fn f, *args) -> auto;
$fn:"invoke_r"[R, Fn](Fn f, *args) -> R;                               # C++23: implicit conversion of the result to R
$fn:"bind_front"[Fn](Fn f, *bound_args) -> auto;
$fn:"bind_back"[Fn](Fn f, *bound_args) -> auto;                       # C++23
$fn:"not_fn"[Pred](Pred p) -> auto;
$fn:"mem_fn"[C, M](M C::* member) -> auto;                             # method/field reference as a callable: mem_fn(Account::balance)
```

- **Relation to the callable traits** ([`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) Section 30.1): `Function[Sig]` is `Fn + Clone` (stored callable must be `Clone`), `MoveOnlyFunction[Sig]` is `FnMut + FnOnce` (invoked through `&mut self`, unique ownership of captures), `FunctionRef[Sig]` borrows an `Fn`/`FnMut` for the borrow's lifetime (`'a`), `ReferenceWrapper` lets by-reference capture pass through generic by-value APIs.
- **SBO**: `Function`/`MoveOnlyFunction` store callables up to `32` bytes (and `align <= 8`) inline (a capturing closure of four pointers fits); larger closures heap-allocate once from the caller's allocator; non-capturing closures and plain function pointers use zero storage (single thunk pointer). `call` through an unbound wrapper returns `ERR_UTIL_BAD_FUNCTION_CALL` in `Result`-forms and `$panic`s through `call` (exception form `BadFunctionCall`).
- **Dispatch cost**: indirect call through a thunk pointer (`~1-2 ns`, predictable); `invoke`, `bind_front`, `bind_back`, `not_fn`, `mem_fn` are zero-cost generics (inlined at `$comptime`, no allocation). `bind` with placeholders (`_1`, `_2`, ...) is provided for parity (arity checked at compile time, `ERR_UTIL_BAD_BIND_ARITY` is its diagnostic name; Section 8.1).
- **Integer `/` and `%`**: `Divides[int]`/`Modulus[int]` inherit the language semantics of `/` and `%` ([`operations.md`](../../conventions/operations.md)); division by zero is a `$panic`, never UB.
- **Hashing**: `Hash[T]` forwards to the `T: Hash` implementation which feeds a `Hasher`; the default hasher is `SipHash-1-3` seeded per process (HashDoS resistance, deterministic with `--hash-seed 0` for tests); `hash_combine` is for ad-hoc composition. Full hash-function families live in [`std-hash-library.md`](std-hash-library.md).
- **Execution class**: all wrapper operations are COMPUTE; wrapping an `$async $fn` is allowed (`Function[(u32) -> $handle[u64]]`); the handle is the caller's to `await`.

## 4.2 Chrono Bridge (`<chrono>`) over `$std::time`

The C++-style typed facade; every type converts to the native types of [`std-time-library.md`](std-time-library.md). Clock *behaviour* (resolution, monotonicity, leap seconds, suspend handling) is specified only there.

```vetra
$struct: ChronoDuration[Rep <- i64, Period <- nano] {
    $field: Rep count_val;
    $fn:"count"() -> Rep { $ret count_val; }
    $fn:"to_native"(&self) -> Result[$std::time::SignedDuration, TimeError];
    $fn:"from_native"($std::time::SignedDuration d) -> ChronoDuration[Rep, Period];     # truncating toward zero (duration_cast semantics)
}

$type: Nanoseconds  <- ChronoDuration[i64, nano];
$type: Microseconds <- ChronoDuration[i64, micro];
$type: Milliseconds <- ChronoDuration[i64, milli];
$type: Seconds      <- ChronoDuration[i64, Ratio[1, 1]];
$type: Minutes      <- ChronoDuration[i64, Ratio[60, 1]];
$type: Hours        <- ChronoDuration[i64, Ratio[3600, 1]];
$type: Days         <- ChronoDuration[i64, Ratio[86400, 1]];
$type: Weeks        <- ChronoDuration[i64, Ratio[604800, 1]];

$fn:"duration_cast"[To, From](From d) -> To;                              # truncates toward zero
$fn:"floor_to"[To, From](From d) -> To;
$fn:"ceil_to"[To, From](From d) -> To;
$fn:"round_to"[To, From](From d) -> To;                                   # nearest, ties to even
$fn:"abs_duration"[D](D d) -> D;

$struct: TimePoint[Clock, Dur <- Nanoseconds] {
    $field: Dur d;
    $fn:"time_since_epoch"() -> Dur { $ret d; }
    $fn:"now"() -> TimePoint[Clock, Dur];                                  # delegates to Clock::now_point()
}

$trait: ChronoClock {                                                      # implemented by the native clocks of $std::time
    $fn:"now_point"() -> TimePoint[Self, Nanoseconds];
    $fn:"is_steady"() -> bool;
}
$use: $std::time::{SteadyClock, SystemClock, HighResClock, UtcClock, TaiClock, GpsClock};
$type: HighResolutionClock <- $std::time::HighResClock;                    # C++ spelling alias; SteadyClock/SystemClock/UtcClock are the native types

$struct: YearMonthDay { $field: i16 year; $field: u8 month; $field: u8 day; }
$struct: YearMonthDayLast { $field: i16 year; $field: u8 month; }          # last day of month
$struct: YearMonthWeekday { $field: i16 year; $field: u8 month; $field: u8 weekday; $field: i8 index; }   # index 1..5, -1 = last
$struct: HhMmSs { $field: u8 hours; $field: u8 minutes; $field: u8 seconds; $field: u32 subseconds_ns; $field: bool negative; }
$struct: ZonedTime    { $field: str tz_name; $field: i64 utc_nanos; }
$fn:"year_month_day_from_days"(i64 days_since_epoch) -> YearMonthDay;
$fn:"days_from_year_month_day"(YearMonthDay ymd) -> i64;
$fn:"to_native_date"(YearMonthDay ymd) -> Result[$std::time::Date, TimeError];
$fn:"zoned_time_now"(str tz_name) -> Result[$std::time::ZonedDateTime, TimeError];
```

- **Conversions are exact for tick counts** that divide evenly; `duration_cast` truncates toward zero (C++ rule); `ceil_to`/`floor_to`/`round_to` are provided as in C++17/20.
- `ChronoDuration[Rep, Period]` arithmetic is exact in `Rep`; mixed periods promote to the common period (`gcd`-based `common_type`), overflow behaviour follows `Rep` (`$panic` in `$dev` checked arithmetic).
- `ZonedTime` is the flat record; behavioural zoned arithmetic is `$std::time::ZonedDateTime`.
- Execution class: `TimePoint::now`/`Clock::now_point` are COMPUTE wait-free reads (vDSO/TSC); no sleeping API exists here (use `$std::time::sleep`).

## 4.3 Compile-Time Source Location (`<source_location>`)

Replaces legacy C preprocessor macros cleanly under `$xxx` rules (`$source_location`). The `SourceLocation` struct is **defined** in [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) Section 2 (fields `file_path`, `line_no`, `col_no`, `function_name`); this library adds the C++-flavoured accessors as a re-export:

```vetra
$use: $std::errors::SourceLocation;
$type: SourceLocation <- $std::errors::SourceLocation;                    # re-export, one definition site

$impl: SourceLocation {
    $static $method: "current"() -> SourceLocation;                       # $comptime intrinsic ($source_location): caller site when used as a default argument
    $fn:"line"() -> u32 { $ret self.line_no; }
    $fn:"column"() -> u32 { $ret self.col_no; }
    $fn:"file_name"() -> str { $ret self.file_path; }
    $fn:"function_name"() -> str { $ret self.function_name; }
    $fn:"to_string"(&self) -> String;                                     # "path/file.vt:42:9 in fn_name"
}
```

> **PENDING CONVENTION (R2-C1-04)**: caller-location default arguments. `SourceLocation loc <- SourceLocation::current()` as a default parameter must capture the *call site*, not the callee (C++ `std::source_location::current()` default argument; Rust `#[track_caller]`; Java none (`StackWalker`); Python `inspect.currentframe().f_back`). The conventions only say defaults are evaluated at each call (struct-classes-and-functions Section 3.4). Proposed: a default argument whose initialiser is the `$source_location` intrinsic is evaluated in the caller's frame at `$comptime`; additionally `@track_caller` on a function makes `SourceLocation::current()` inside it (and `$panic`/`unwrap` locations) report the caller. Zero runtime cost: the location is a `.rodata` constant passed as a hidden argument.

- Locations are `$comptime` constants in `.rodata` (`24` bytes + interned strings); `current()` costs nothing at run time. In `$release` with `--strip-paths` the `file_path` is the package-relative path (reproducible builds).

## 4.4 Type Information (`<typeinfo>`, `<typeindex>`)

```vetra
$struct: TypeId { $field: u128 hash; }                                    # registry-stable, never the mangled name
$struct: TypeInfo {
    $field: TypeId id;
    $field: str name;
    $field: u64 size;
    $field: u64 align;
    $field: bool is_trivially_relocatable;
    $field: $fn(*mut void) -> $void drop_fn;                              # null for trivially droppable
}
$fn:"type_id"[T]() -> TypeId;                                             # $comptime
$fn:"type_name"[T]() -> str;                                              # $comptime, fully qualified, stable across builds
$fn:"type_info"[T]() -> &TypeInfo;
$struct: PhantomData[T] {}                                                # zero-sized marker for unused type parameters (Rust PhantomData)
```

- `TypeId` implements `Ord` + `Hash` (C++ `type_index`); `type_name` is intended for diagnostics, never for identity.

---

# 5. FORMAL STATE MACHINE: VARIANT & EXPECTED TYPE-SAFE DISPATCH ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_util_uninit        { $id: 0; $name: "VOCAB_UNINITIALIZED"; }
$struct: $state_util_value_active  { $id: 1; $name: "VOCAB_VALUE_ACTIVE"; $type_idx: uint64; }
$struct: $state_util_error_active  { $id: 2; $name: "VOCAB_UNEXPECTED_OR_EMPTY"; }
$struct: $state_util_bad_access    { $id: 3; $name: "VOCAB_BAD_ACCESS_TRAP"; }
$struct: $state_util_monadic_mapped { $id: 4; $name: "VOCAB_MONADIC_TRANSFORMED"; }
$struct: $state_util_any_cast_ok   { $id: 5; $name: "VOCAB_ANY_RTTI_MATCHED"; }

$stmac: ($name <- "variant_expected_dispatch_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_util_uninit;

    $transition: ($from <- &$state_util_uninit, $to <- &$state_util_value_active, $guard <- (constructed_value == true)) {
        $current_state <- &$state_util_value_active;
    }
    $transition: ($from <- &$state_util_uninit, $to <- &$state_util_error_active, $guard <- (constructed_err_or_empty == true)) {
        $current_state <- &$state_util_error_active;
    }
    $transition: ($from <- &$state_util_error_active, $to <- &$state_util_bad_access, $guard <- (unchecked_get_attempted == true)) {
        $current_state <- &$state_util_bad_access;
    }
    $transition: ($from <- &$state_util_value_active, $to <- &$state_util_monadic_mapped, $guard <- (and_then_or_transform_called == true)) {
        $current_state <- &$state_util_monadic_mapped;
    }
    $transition: ($from <- &$state_util_value_active, $to <- &$state_util_any_cast_ok, $guard <- (rtti_typeid_verified == true)) {
        $current_state <- &$state_util_any_cast_ok;
    }
    $transition: ($from <- &$state_util_value_active, $to <- &$state_util_uninit, $guard <- (reset_called == true)) {
        $current_state <- &$state_util_uninit;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { ignore, nullopt, unexpect, in_place },
    $struct: { Pair, IntegerSequence, IgnoreTag, NullOptTag, InPlaceTag, Monostate, UnexpectTag, ReferenceWrapper, Reverse, Plus, Minus, Multiplies, Divides, Modulus, Negate, EqualTo, NotEqualTo, LessCmp, GreaterCmp, LessEqual, GreaterEqual, LogicalAnd, LogicalOr, LogicalNot, BitAnd, BitOr, BitXor, BitNot, Hash, ChronoDuration, TimePoint, YearMonthDay, YearMonthDayLast, YearMonthWeekday, HhMmSs, ZonedTime, TypeId, TypeInfo, PhantomData, TupleSize, $state_util_uninit, $state_util_value_active, $state_util_error_active, $state_util_bad_access, $state_util_monadic_mapped, $state_util_any_cast_ok },
    $enum:  { Ordering, PartialOrdering, WeakOrdering, Either, ControlFlow, Cow, UtilError },
    $trait: { Hasher, ChronoClock },
    $obj:   { Tuple, Optional, Variant, Any, Function, MoveOnlyFunction, FunctionRef },
    $fn:    { make_pair, make_index_sequence, swap, exchange, take, replace, move_val, forward_val, as_const, drop, forget, size_of, align_of, size_of_val, identity, to_underlying, in_range, cmp_equal, cmp_not_equal, cmp_less, cmp_greater, cmp_less_equal, cmp_greater_equal, min, max, minmax, clamp, min_by, max_by, min_by_key, compare_three_way, partial_compare, lexicographical_compare, total_cmp_f64, make_tuple, tie, forward_as_tuple, tuple_cat, apply, make_from_tuple, holds_alternative, variant_get, variant_get_index, variant_visit, overloaded, any_cast, make_any, ref_wrap, cref_wrap, hash_combine, invoke, invoke_r, bind, bind_front, bind_back, not_fn, mem_fn, duration_cast, floor_to, ceil_to, round_to, abs_duration, year_month_day_from_days, days_from_year_month_day, to_native_date, zoned_time_now, type_id, type_name, type_info },
    $type:  { Expected, SourceLocation, Nanoseconds, Microseconds, Milliseconds, Seconds, Minutes, Hours, Days, Weeks, HighResolutionClock, IndexSequence },
    $stmac: { variant_expected_dispatch_fsm }
}
```

> **NOTE**: `Expected`, `Unexpected`, `SourceLocation` and the native clocks keep their single definition in `$std::errors` / `$std::time`; the `$type` entries above are re-exports so `$std::util::Expected` and `$std::errors::Expected` name the same type (no duplicate symbol). `Unexpected[E]` is re-exported through `Expected`'s module path only.

---

# 7. PRACTICAL EXPECTED & SOURCE LOCATION EXAMPLE

```vetra
at $env:$path::$default <- "std.util" get { "Expected", "SourceLocation", "SteadyClock" }

$fn:"trace_timed_call"(SourceLocation loc <- SourceLocation::current()) -> u32 {
    $var: auto t0 <- $std::time::Instant::now();
    $ret loc.line();
}
```

## 7.1 Worked Example: Parsing With `Expected`, `Variant` Visitor and `Function` Callbacks

```vetra
$use: $std::util::{Expected, Variant, Function, Optional, variant_visit, overloaded, holds_alternative};

$struct: ParseDiag { $field: u32 pos; $field: str what; }                       # example payload (plain data, not a registry error)

$fn:"parse_u32"(str s) -> Expected[u32, ParseDiag] {
    if (s.is_empty()) { $ret Expected::unexpected(ParseDiag { pos: 0u, what: "empty" }); }
    $var: u32 acc <- 0u;
    for ($var: usize i in 0..s.len()) {
        $var: u8 c <- s.byte_at(i);
        if (c < 48u8 || c > 57u8) { $ret Expected::unexpected(ParseDiag { pos: i as u32, what: "bad digit" }); }
        acc <- acc * 10u + ((c - 48u8) as u32);
    }
    $ret Expected::value(acc);
}

$fn:"describe"(Variant[i64, f64, str, Monostate] v) -> String {
    $ret variant_visit(overloaded(
        |x: i64| -> String { f"int {x}" },
        |x: f64| -> String { f"float {x}" },
        |x: str| -> String { f"str '{x}'" },
        |x: Monostate| -> String { "empty" }
    ), v);
}

$fn:"apply_all"(&[u32] xs, Function[(u32) -> u32] f) -> $list[u32] {
    $var: $list[u32] out <- $list::with_capacity(xs.len());
    for ($var: usize i in 0..xs.len()) { out.push(f.call(xs[i])); }
    $ret out;
}
```

---

# 8. EXTENDED API REFERENCE: ERRORS, OWNERSHIP, PARITY, TESTS & BENCHMARKS ($std::util)

## 8.1 Complete Signature Roster (items declared earlier but summarised here)

The overview tables in Section 1 reference `cmp_not_equal`, `cmp_greater`, `cmp_less_equal`, `cmp_greater_equal`, `make_from_tuple`, `TupleSize`, `bind`, and the typed clocks; their signatures are:

```vetra
$fn:"bind"[Fn](Fn f, *bound_or_placeholders) -> auto;                  # `_1 .. _N` placeholders (`$std::util::placeholders`)

$struct: Placeholder[N: u32] {}
$const: Placeholder[1] _1 <- Placeholder[1] {};
$const: Placeholder[2] _2 <- Placeholder[2] {};
$const: Placeholder[3] _3 <- Placeholder[3] {};
$const: Placeholder[4] _4 <- Placeholder[4] {};
```

`UtcClock` and the other clocks are the native `$std::time::UtcClock` etc.; `TimePoint[UtcClock, Nanoseconds]::now()` delegates to `UtcClock::now_point()` (COMPUTE, wait-free).

## 8.2 Error Codes & Edge-Case Semantics

All errors of `$std::util` are the band-mapped enum `UtilError` (band `E14100..E14119`, overflow block `E14100..E14119` of the core-std overflow band `E14000..E14999` (registry Section 8.2) because `E13000..E13999` is exhausted; registry request `R2-C1-01`). The former ordinal ids `ERR_UTIL_001`..`ERR_UTIL_005` are documented aliases (registry Section 8.9). The C++-style exception classes (`BadOptionalAccess`, `BadVariantAccess`, `BadAnyCast`, `BadFunctionCall`) are defined in [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) Section 4 and are what `$throw`-style accessors (`unwrap`, `Optional::value_unchecked_or_throw`) raise; `UtilError` is the `Result`-style form of the same conditions.

```vetra
@error_band("E14100..E14119")
$enum: UtilError : uint16 {
    ERR_UTIL_BAD_OPTIONAL_ACCESS  = 14100,   # legacy ERR_UTIL_001
    ERR_UTIL_BAD_VARIANT_ACCESS   = 14101,   # legacy ERR_UTIL_002
    ERR_UTIL_BAD_ANY_CAST         = 14102,   # legacy ERR_UTIL_003
    ERR_UTIL_BAD_EXPECTED_ACCESS  = 14103,   # legacy ERR_UTIL_004
    ERR_UTIL_BAD_FUNCTION_CALL    = 14104,   # legacy ERR_UTIL_005
    ERR_UTIL_VALUELESS_VARIANT    = 14105,
    ERR_UTIL_BAD_BIND_ARITY       = 14106,
    ERR_UTIL_EITHER_SIDE          = 14107,
    ERR_UTIL_NULL_TYPEINFO        = 14108,
    ERR_UTIL_CLAMP_BOUNDS         = 14109
}
```

| Legacy id | Variant | Trigger Condition | Recovery |
| :--- | :--- | :--- | :--- |
| `ERR_UTIL_001` | `ERR_UTIL_BAD_OPTIONAL_ACCESS` | Calling `Optional::value()` when `has_value() == false` | Use `value_or(default)` or pattern-match `Result` |
| `ERR_UTIL_002` | `ERR_UTIL_BAD_VARIANT_ACCESS` | Calling `variant_get[T]()` when active index != `T` or valueless | Check `holds_alternative[T]()` or use `variant_visit()` |
| `ERR_UTIL_003` | `ERR_UTIL_BAD_ANY_CAST` | Calling `any_cast[T]()` when `operand.type() != $typeid[T]` | Inspect `operand.type()` before casting |
| `ERR_UTIL_004` | `ERR_UTIL_BAD_EXPECTED_ACCESS` | Calling `Expected::value()` on an unexpected/error state | Inspect `has_value()` or convert via `to_result()` |
| `ERR_UTIL_005` | `ERR_UTIL_BAD_FUNCTION_CALL` | Invoking an unbound `Function` or `MoveOnlyFunction` (`!is_bound()`) | Check `is_bound()` prior to `call()` |
| - | `ERR_UTIL_VALUELESS_VARIANT` | `Variant` left valueless after a panicking `emplace` | Reassign with `emplace` before use |
| - | `ERR_UTIL_BAD_BIND_ARITY` | `bind` placeholders/arguments disagree with the callable's arity (compile-time `E1000`-range diagnostic named this way) | Fix the argument list |
| - | `ERR_UTIL_EITHER_SIDE` | `Either::unwrap_left` on `Right` (checked forms) | Test `is_left()` |
| - | `ERR_UTIL_NULL_TYPEINFO` | `TypeInfo` requested from an empty `Any` | Test `has_value()` (exception form `BadTypeId`) |
| - | `ERR_UTIL_CLAMP_BOUNDS` | `clamp(v, lo, hi)` with `lo > hi` in a checked form (the plain `clamp` `$panic`s) | Fix bounds |

* **Safe Integer Comparisons**: `cmp_equal`..`cmp_greater_equal` and `in_range[R, T]` never suffer from C/C++ signed-to-unsigned implicit promotion bugs (e.g., `cmp_less(-1_i32, 1_u32)` returns `true`).
* **`Any` SBO & RTTI**: Small trivially-relocatable payloads (`<= 24` bytes) are stored inline in `Any` without heap allocation; larger payloads heap-allocate and free deterministically on `reset()` or drop.
* **Self-assignment and aliasing**: `swap(&mut a, &mut a)` is rejected at compile time (two `&mut` to one place, `E0502`); `exchange`/`take`/`replace` on an element of a container being iterated is a borrow error, not UB.
* **Moves from `&mut`**: moving out of a `&mut T` requires `take`/`replace`/`exchange` (the compiler rejects `let x = *r;` for non-`Copy` types, `E0507`-class).

## 8.3 Thread-Safety, Memory Ownership & Language Parity

* **Ownership**: `Optional[T]`, `Variant[Types...]`, `Expected[T, E]`, and `Tuple[Types...]` own their payload inline with zero heap allocation. `MoveOnlyFunction[Sig]` enforces unique ownership of non-copyable captures. `Any` and large closures own a single heap block from the caller's allocator. `FunctionRef`, `ReferenceWrapper`, `Cow::Borrowed` borrow and carry lifetimes.
* **Thread-Safety**: Immutable reads on `Optional`, `Variant`, `Any`, `Expected`, and `SourceLocation` are thread-safe (`Sync` when `T`/`E` are `Sync`); the auto-traits `Send`/`Sync` are derived structurally (`Function[Sig]` is `Send`/`Sync` iff the stored callable is); `SteadyClock::now()` and `UtcClock::now()` are lock-free and thread-safe. No type here uses internal locking.

| Vetra Construct | C++20 / C++23 | Rust | Go | Python | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Optional[T]` | `std::optional<T>` | `Option<T>` | `*T` / `(T, bool)` | `Optional[T]` | `Optional<T>` / `OptionalInt` |
| `Variant[Types...]` | `std::variant<Ts...>` | `enum` | `any` + type switch | `Union[...]` | `sealed interface` + `switch` patterns |
| `Expected[T, E]` | `std::expected<T, E>` | `Result<T, E>` | `(T, error)` | `Result` / exceptions | `Either` (vavr) / checked exceptions |
| `Any` | `std::any` | `Box<dyn Any>` | `any` (`interface{}`) | `object` | `Object` |
| `SourceLocation` | `std::source_location` | `file!()` / `line!()` / `Location::caller` | `runtime.Caller` | `inspect.currentframe()` | `StackWalker` / `StackTraceElement` |
| `Pair[T1, T2]` | `std::pair` | `(A, B)` | struct | `tuple` | `Map.Entry` / `AbstractMap.SimpleEntry` |
| `Tuple[Types...]` | `std::tuple` | `(A, B, C)` | struct | `tuple` / `NamedTuple` | records |
| `swap` / `exchange` / `take` / `replace` | `std::swap` / `std::exchange` | `mem::swap` / `mem::replace` / `mem::take` | `a, b = b, a` | `a, b = b, a` | n/a (references) |
| `Ordering`, `Reverse`, `clamp` | `std::strong_ordering`, `std::clamp` | `cmp::Ordering`, `Reverse`, `clamp` | `cmp.Compare` | `functools.cmp_to_key` | `Comparator`, `Comparator.reverseOrder`, `Math.clamp` |
| `Either[L, R]` | `std::variant<L, R>` | `either::Either` | n/a | n/a | `vavr Either` |
| `ControlFlow[B, C]` | n/a | `ControlFlow<B, C>` | n/a | n/a | n/a |
| `Cow[B]` | n/a | `Cow<'a, B>` | n/a | n/a | n/a |
| `Function[Sig]` | `std::function` | `Box<dyn Fn>` / `Rc<dyn Fn>` | func value | callable | `java.util.function.Function` etc. |
| `MoveOnlyFunction[Sig]` | `std::move_only_function` (C++23) | `Box<dyn FnMut>` / `FnOnce` | closure | callable | `Supplier`/`Consumer` |
| `FunctionRef[Sig]` | `std::function_ref` (C++26) | `&dyn Fn` | func value | callable | n/a |
| `ReferenceWrapper[T]` | `std::reference_wrapper` | `&mut T` | pointer | n/a | n/a |
| `bind_front` / `bind_back` | `std::bind_front` / `bind_back` | closures | closures | `functools.partial` | `Function.andThen`/`compose` |
| `invoke` / `mem_fn` | `std::invoke` / `std::mem_fn` | `Fn::call` / method path | n/a | `operator.methodcaller` | `Method.invoke` / method reference |
| `Hash[T]` / `Hasher` | `std::hash` | `Hash` / `Hasher` | `hash/maphash` | `hash()` | `Object.hashCode` / `Objects.hash` |
| `TypeId` / `type_name` | `typeid` / `type_index` | `TypeId` / `type_name` | `reflect.TypeOf` | `type(x)` | `Class<?>` |
| `ChronoDuration` / `TimePoint` | `std::chrono::duration` / `time_point` | `Duration` / `Instant` | `time.Duration` | `timedelta` | `java.time.Duration` |

Not provided (with reason): **`std::declval` / `decltype`** (no unevaluated-context type tricks; use `$typeof`-style generics, concept docs); **`std::launder`** (no strict-aliasing object-lifetime rules); **`std::piecewise_construct`** (named struct instantiation covers it); **`rel_ops`** (obsolete; `Ord` derives all operators); **Java `Objects.requireNonNull`** (no null: `Option[T]`); **Python `operator.attrgetter/itemgetter/methodcaller`** (closures and `mem_fn`; the `$std::operator` shim lives in std-functional-dataclasses); **Rust `ManuallyDrop`/`MaybeUninit`** (in `$std::mem`, see [`std-mem-library.md`](std-mem-library.md)).

## 8.4 Pure Vetra Test, Property & Benchmark Examples

```vetra
at $env:$path::$default <- "std.util" get { "Optional", "Any", "any_cast", "cmp_less", "in_range" }

$fn:"verify_util_vocab_and_cmp"() -> $void {
    assert_true(cmp_less(-5_i32, 2_u32));
    assert_true(!in_range[u8, i32](-1_i32));

    Any boxed <- make_any[i64](42_i64);
    assert_true(boxed.has_value());
    $var: Result[&i64, UtilError] unboxed <- any_cast[i64](&boxed);
    assert_true(unboxed.is_ok());
}

$test: "any_cast_wrong_type_is_error" {
    $var: Any boxed <- make_any[i64](7_i64);
    assert_eq(any_cast[f64](&boxed), Err(UtilError::ERR_UTIL_BAD_ANY_CAST));
    assert_true(boxed.is[i64]());
    assert_eq(boxed.downcast_ref[i64](), Option::Some(&7_i64));
}

$test: "optional_monadic_chain_and_option_roundtrip" {
    $var: Optional[u32] a <- Optional::from_option(Option::Some(20u));
    $var: Optional[u32] b <- a.transform(|x| x + 1u).filter(|x| x > 10u);
    assert_eq(b.into_option(), Option::Some(21u));
    $var: Optional[u32] c <- Optional::from_option(Option::None);
    assert_eq(c.value(), Err(UtilError::ERR_UTIL_BAD_OPTIONAL_ACCESS));
    assert_eq(c.value_or(5u), 5u);
}

$test: "variant_visit_is_exhaustive_and_index_ordered" {
    $var: Variant[i64, str] v <- Variant::from_alternative[0](3_i64);
    assert_eq(v.index(), 0u);
    assert_true(holds_alternative[i64, i64, str](&v));
    assert_eq(variant_get[str, i64, str](&v), Err(UtilError::ERR_UTIL_BAD_VARIANT_ACCESS));
}

$test: "swap_exchange_take_replace" {
    $var: u32 a <- 1u;
    $var: u32 b <- 2u;
    swap(&mut a, &mut b);
    assert_eq((a, b), (2u, 1u));
    assert_eq(exchange(&mut a, 9u), 2u);
    $var: $list[u32] xs <- $list::of(1u, 2u, 3u);
    assert_eq(take(&mut xs).len(), 3u);
    assert_true(xs.is_empty());
    assert_eq(replace(&mut b, 5u), 1u);
}

$test: "ordering_chain_and_clamp" {
    assert_eq(Ordering::Equal.then(Ordering::Less), Ordering::Less);
    assert_eq(compare_three_way(&1u, &2u).reverse(), Ordering::Greater);
    assert_eq(clamp(15u, 0u, 10u), 10u);
    assert_eq(total_cmp_f64(-0.0, 0.0), Ordering::Less);
}

$test: "function_wrapper_unbound_call_is_error" {
    $var: Function[(u32) -> u32] f <- Function::empty();
    assert_true(!f.is_bound());
    assert_eq(f.try_call(1u), Err(UtilError::ERR_UTIL_BAD_FUNCTION_CALL));
}

$bench: "optional_value_or"(iterations: 100_000_000, warmup: 1_000_000) {
    $var: Optional[u64] o <- Optional::from_option(Option::Some(7u64));
    $std::bench::black_box(o.value_or(0u64));
}

$bench: "function_call_sbo"(iterations: 100_000_000, warmup: 1_000_000) {
    $var: u64 k <- 3u64;
    $var: Function[(u64) -> u64] f <- Function::new($move |x: u64| -> u64 { x + k });
    $std::bench::black_box(f.call(4u64));
}
```

- **Property tests**: `cmp_less(a, b) == (a as i128 < b as i128)` for all integer width pairs; `Ordering::then` is associative with identity `Equal`; `exchange(&mut x, v)` followed by `exchange(&mut x, old)` restores `x`; `Optional -> Option -> Optional` round-trips; `Any::downcast` after `make_any[T]` returns the same value for every `T`.
- **Layout assertions** (`$static_assert`): `size_of[Option[&u8]] == 8`, `size_of[Optional[u64]] == 16`, `size_of[FunctionRef[(u32) -> u32]] == 16`, `size_of[Function[(u32) -> u32]] == 48` (32-byte SBO + thunk + vtable ptr).
- **Platform notes**: `Function`/`Any` SBO thresholds are the same on x86-64 and ARM64 (`24`/`32` bytes); `Variant` tag width is target-independent; clock reads in Section 4.2 follow the platform tables of [`std-time-library.md`](std-time-library.md) Section 7.8; `size_of`/`align_of` honour the target's `$layout` (e.g. 16-byte `u128` alignment on x86-64, 16 on AArch64).
- **Numerics**: `total_cmp_f64` follows IEEE 754-2019 `totalOrder`; `Divides[f64]` yields `+/-inf`/`NaN` per IEEE (no panic), `Divides[i64]` panics on zero; `ChronoDuration` rounding follows C++ `duration_cast` (toward zero) and `round_to` ties-to-even.
