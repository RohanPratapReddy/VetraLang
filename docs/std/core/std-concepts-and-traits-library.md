# COMPILE-TIME TYPE TRAITS, TYPEINFO & CONCEPTS LIBRARY ($std::traits / $std::concepts)

- **NOTE**: This specification defines the complete Compile-Time Metaprogramming, Reflection & Constraint Standard Library (`$std::traits` and `$std::concepts`), providing complete native equivalents for `<type_traits>`, `<typeinfo>`, and C++20 `<concepts>` (`$requires` clauses and zero-overhead `$comptime` constraint satisfaction).
- **NOTE**: For the complete Standard Library specification covering generics/templates creation, parameter kinds, `$where`/`$requires` subsumption, specialization, variadic packs & fold expressions, `$template` AST synthesis, CRTP, `dyn Trait` dispatch, variance, and compile-time `TypeList` algorithms, see [`std-generics-and-templates-library.md`](std-generics-and-templates-library.md) (`$std::generics` / `$std::templates`). For `Serialize`, `Deserialize`, `Marshal`, and `ZeroCopyView` serialization traits, see [`std-serialization-and-marshal-library.md`](std-serialization-and-marshal-library.md) (`$std::serialize`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Evaluation Stage |
| :--- | :--- | :--- | :--- |
| **`$std::traits`** | `<type_traits>` | `IntegralConstant`, `TrueType`, `FalseType`, primary categories, type properties, type relationships, type transformations | `$comptime` AST / Type Solver |
| **`$std::traits::typeinfo`** | `<typeinfo>` | `TypeInfo`, `TypeIndex`, `BadTypeid`, `BadCast`, `typeid_of[T]()` | Immutable `.rodata` RTTI Descriptors |
| **`$std::concepts`** | `<concepts>` | Core language, comparison, object, and callable concepts (`SameAs`, `Integral`, `FloatingPoint`, `Movable`, `Copyable`, `Regular`, `Invocable`, `Range`) | Static Monomorphization Checker |

---

# 2. COMPILE-TIME TYPE TRAITS (`$std::traits` — `<type_traits>`)

## 1. Fundamental Trait Constants & Helper Types
```vetra
$struct: IntegralConstant[T, V: T] {
    $const: T value <- V;
    $type: ValueType <- T;
}

$type: BoolConstant[B: bool] <- IntegralConstant[bool, B];
$type: TrueType              <- BoolConstant[true];
$type: FalseType             <- BoolConstant[false];
```

## 2. Primary, Composite, Property & Relationship Traits
| Group | Standard Type Trait Predicates (`-> $const bool value`) |
| :--- | :--- |
| **Primary Type Categories** | `is_void[T]`, `is_bool[T]`, `is_null_pointer[T]`, `is_integral[T]`, `is_floating_point[T]`, `is_complex[T]`, `is_array[T]`, `is_enum[T]`, `is_struct[T]`, `is_class[T]`, `is_pointer[T]`, `is_reference[T]`, `is_function[T]` |
| **Composite Type Categories** | `is_arithmetic[T]`, `is_fundamental[T]`, `is_scalar[T]`, `is_object[T]`, `is_compound[T]`, `is_member_pointer[T]` |
| **Type Properties** | `is_const[T]`, `is_static[T]`, `is_trivial[T]`, `is_trivially_copyable[T]`, `is_standard_layout[T]`, `is_pod[T]`, `is_empty[T]`, `is_abstract[T]`, `is_final[T]`, `is_signed[T]`, `is_unsigned[T]` |
| **Operations & Relationships** | `is_constructible[T, Args...]`, `is_copy_constructible[T]`, `is_move_constructible[T]`, `is_assignable[T, U]`, `is_destructible[T]`, `is_same[T, U]`, `is_base_of[Base, Derived]`, `is_convertible[From, To]`, `is_invocable[Fn, Args...]` |
| **Type Transformations** | `remove_const[T]`, `add_const[T]`, `remove_reference[T]`, `remove_pointer[T]`, `add_pointer[T]`, `make_signed[T]`, `make_unsigned[T]`, `decay[T]`, `enable_if[Cond, T]`, `conditional[Cond, T, F]`, `void_t[...]`, `common_type[...]`, `underlying_type[E]`, `invoke_result[Fn, Args...]` |

```vetra
# Compile-time trait queries
$comptime $fn:"is_bool"[T]() -> bool;
$comptime $fn:"is_integral"[T]() -> bool;
$comptime $fn:"is_floating_point"[T]() -> bool;
$comptime $fn:"is_same"[T, U]() -> bool;
$comptime $fn:"is_trivially_copyable"[T]() -> bool;
$comptime $fn:"is_base_of"[Base, Der]() -> bool;
$comptime $fn:"is_convertible"[From, To]() -> bool;
$comptime $fn:"is_invocable"[Fn, Args...]() -> bool;
```

---

# 3. RUNTIME TYPE IDENTIFICATION (`$std::traits::typeinfo` — `<typeinfo>`)

Whereas C forgets almost all type identity once source code is compiled (lowering variables to untyped register widths and raw `void*` addresses), C++ and Vetra preserve safe, immutable **Run-Time Type Information (RTTI)** descriptors in `.rodata` so running programs can inspect concrete object types safely via **`$typeid`** and `typeid_of[T]()`:

| Operation / Mode | Compile-Time / Runtime Cost | Behavior & Safety Guarantee |
| :--- | :--- | :--- |
| **`$typeid[T]()`** / **`$typeid(static_expr)`** | Zero runtime cost (`0` instructions) | Operand is NOT evaluated for non-polymorphic expressions; resolves at compile time to static `&TypeInfo` in `.rodata`. |
| **`$typeid(*poly_ref)`** (`&Base` / `dyn Trait`) | 1 pointer load (`vtable[-1]`) | Evaluates polymorphic vtable header at runtime to return exact derived `&TypeInfo` descriptor. |
| **Null Polymorphic Dereference** | Checked guard before load | `$typeid(*null_poly_ptr)` cleanly raises `BadTypeId` instead of segfaulting or reading garbage memory. |

```vetra
$struct: BaseClassDesc {
    $field: *const TypeInfo base_info;
    $field: isize offset_bytes;
    $field: bool is_public_base;
}

$struct: TypeInfo {
    $field: u64 hash_id;
    $field: str canonical_name;
    $field: u64 size_bytes;
    $field: u64 align_bytes;
    $field: bool polymorphic_flag;
    $field: &[BaseClassDesc] bases;

    $fn:"name"(&self) -> str { $ret self.canonical_name; }
    $fn:"demangled_name"(&self) -> String;
    $fn:"hash_code"(&self) -> u64 { $ret self.hash_id; }
    $fn:"before"(&self, &TypeInfo rhs) -> bool { $ret self.hash_id < rhs.hash_id; }
    $fn:"equals"(&self, &TypeInfo rhs) -> bool { $ret self.hash_id == rhs.hash_id; }
    $fn:"is_derived_from"(&self, &TypeInfo candidate_base) -> bool;
}

$struct: TypeIndex {
    $field: *const TypeInfo info_ptr;
    $fn:"from_info"(&TypeInfo info) -> TypeIndex;
    $fn:"hash_code"(&self) -> u64;
    $fn:"name"(&self) -> str;
}

$struct: BadTypeid { $field: str message; }
$struct: BadCast   { $field: str message; }

$comptime $fn:"is_polymorphic"[T]() -> bool;
$fn:"typeid_of"[T]() -> &TypeInfo;

# Runtime inspection & HashMap lookup via TypeIndex
$fn:"dispatch_by_runtime_type"(const &DeviceBase dev, &HashMap[TypeIndex, HandlerFn] handlers) -> Result[void, BadTypeId] {
    &TypeInfo dyn_ti = $typeid(*dev);                  # Reads vtable[-1] for concrete derived type
    if (dyn_ti == $typeid[GpuAccelerator]) {
        log("Runtime matched concrete type: ", dyn_ti.name());
    }
    TypeIndex idx = TypeIndex::from_info(dyn_ti);
    if (handlers.contains(&idx)) { handlers.get(&idx)(dev); }
    $ret Ok(());
}
```

---

# 4. LANGUAGE CONCEPTS (`$std::concepts` — `<concepts>`)

Compile-time boolean predicates constraining generic functions, containers, algorithms, and `$@` decorators via `$requires`:

| Category | Standard Concept Predicates (`C++20 <concepts>`) |
| :--- | :--- |
| **Core Language** | `SameAs[T, U]`, `DerivedFrom[Der, Base]`, `ConvertibleTo[From, To]`, `CommonReferenceWith[T, U]`, `CommonWith[T, U]`, `Integral[T]`, `SignedIntegral[T]`, `UnsignedIntegral[T]`, `FloatingPoint[T]`, `BooleanTestable[B]`, `AssignableFrom[LHS, RHS]`, `Swappable[T]`, `Destructible[T]`, `ConstructibleFrom[T, Args...]` |
| **Object Concepts** | `Movable[T]`, `Copyable[T]`, `Semiregular[T]`, `Regular[T]` |
| **Comparison Concepts** | `EqualityComparable[T]`, `TotallyOrdered[T]`, `ThreeWayComparable[T]` |
| **Callable & Range** | `Invocable[F, Args...]`, `RegularInvocable[F, Args...]`, `Predicate[F, Args...]`, `Relation[R, T, U]`, `EquivalenceRelation[R, T, U]`, `StrictWeakOrder[R, T, U]` |

```vetra
# Constrained generic binary search using $concepts
$fn:"checked_midpoint"[T: Integral](T a, T b) -> T
    $requires (SameAs[T, T] && !is_bool[T]())
{
    $ret a + ((b - a) // 2);
}
```

---

# 5. FORMAL STATE MACHINE: CONCEPT CONSTRAINT SATISFACTION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_cmp_trait_eval     { $id: 0; $name: "CONCEPT_EVALUATING_TRAITS"; }
$struct: $state_cmp_satisfied      { $id: 1; $name: "CONCEPT_CONSTRAINTS_SATISFIED"; }
$struct: $state_cmp_subsumed       { $id: 2; $name: "CONCEPT_MORE_CONSTRAINED_PICKED"; }
$struct: $state_cmp_rejected       { $id: 3; $name: "CONCEPT_DIAGNOSTIC_REJECTED"; }
$struct: $state_cmp_rtti_verified  { $id: 4; $name: "CONCEPT_RTTI_VTABLE_VERIFIED"; }
$struct: $state_cmp_monomorphized  { $id: 5; $name: "CONCEPT_TEMPLATE_MONOMORPHIZED"; }

$stmac: ($name <- "concept_constraint_satisfaction_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cmp_trait_eval;

    $transition: ($from <- &$state_cmp_trait_eval, $to <- &$state_cmp_satisfied, $guard <- (all_requires_true == true)) {
        $current_state <- &$state_cmp_satisfied;
    }
    $transition: ($from <- &$state_cmp_satisfied, $to <- &$state_cmp_subsumed, $guard <- (overload_subsumes == true)) {
        $current_state <- &$state_cmp_subsumed;
    }
    $transition: ($from <- &$state_cmp_trait_eval, $to <- &$state_cmp_rejected, $guard <- (requires_failed == true)) {
        $current_state <- &$state_cmp_rejected;
    }
    $transition: ($from <- &$state_cmp_subsumed, $to <- &$state_cmp_monomorphized, $guard <- (specialization_emitted == true)) {
        $current_state <- &$state_cmp_monomorphized;
    }
    $transition: ($from <- &$state_cmp_satisfied, $to <- &$state_cmp_rtti_verified, $guard <- (polymorphic_typeid_checked == true)) {
        $current_state <- &$state_cmp_rtti_verified;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $struct: { IntegralConstant, BoolConstant, TrueType, FalseType, TypeInfo, TypeIndex, BadTypeid, BadCast, $state_cmp_trait_eval, $state_cmp_satisfied, $state_cmp_subsumed, $state_cmp_rejected, $state_cmp_rtti_verified, $state_cmp_monomorphized },
    $fn:    { is_bool, is_integral, is_floating_point, is_same, is_trivially_copyable, is_base_of, is_convertible, is_invocable, typeid_of, checked_midpoint },
    $stmac: { concept_constraint_satisfaction_fsm }
}
```

---

# 7. EXTENDED API REFERENCE: SIGNATURES, SUBSUMPTION, ERRORS & PARITY (`$std::traits` / `$std::concepts`)

## 1. Complete Compile-Time Trait & Transformation Signatures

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
$comptime $fn:"alignment_of"[T]() -> u64;
$comptime $fn:"size_of"[T]() -> u64;

# Type Transformations ($type aliases resolved during Phase-1 monomorphization)
$type: remove_const[T]          <- ...;
$type: add_const[T]             <- const T;
$type: remove_reference[T]      <- ...;
$type: decay[T]                 <- ...;
$type: conditional[B: bool, T, F] <- ...;
$type: common_type[Ts...]       <- ...;
$type: underlying_type[E]       <- ...;
$type: invoke_result[Fn, Args...] <- ...;
```

## 2. Concept Subsumption & Constraint Normalization Rules

1. **Atomic constraint identity**: two constraints subsume only if they refer to the same named `$concept` or `$comptime` predicate with identical normalized parameter mapping (unexpanded boolean expressions do not subsume).
2. **Conjunction / Disjunction ordering**: `P && Q` subsumes `P` and `Q` individually; `P` subsumes `P || Q`.
3. **Most-constrained overload selection**: when two `$fn` overloads match a call, the compiler picks the one whose normalized `$requires` clause strictly subsumes the other; otherwise it emits `ERR_TRAIT_002` (`AMBIGUOUS_CONCEPT_OVERLOAD`).
4. **Short-circuit `$comptime` evaluation**: `A && B` does not instantiate `B` if `A` evaluates to `false` (preventing hard errors on invalid member accesses).

## 3. Error Codes (`ERR_TRAIT_001`–`ERR_TRAIT_007`)

| Code | Name | Stage | Trigger |
| :--- | :--- | :---: | :--- |
| `ERR_TRAIT_001` | `CONCEPT_NOT_SATISFIED` | Compile | Type argument fails `$requires` or concept bound (prints failing atomic constraint) |
| `ERR_TRAIT_002` | `AMBIGUOUS_CONCEPT_OVERLOAD` | Compile | Neither candidate overload strictly subsumes the other |
| `ERR_TRAIT_003` | `INVALID_UNDERLYING_TYPE` | Compile | `underlying_type[T]` invoked on a non-`$enum` type |
| `ERR_TRAIT_004` | `NON_CONSTANT_TRAIT_EVAL` | Compile | Trait predicate depends on a runtime-only value |
| `ERR_TRAIT_005` | `BAD_TYPEID_NULL_DEREF` | Runtime | `$typeid(*poly_ptr)` evaluated on a null polymorphic pointer (`BadTypeid`) |
| `ERR_TRAIT_006` | `BAD_DYNAMIC_CAST` | Runtime | Checked `$dyn_cast[Target](&base)` failed type check (`BadCast`) |
| `ERR_TRAIT_007` | `RTTI_STRIPPED_TARGET` | Compile | `$typeid` or `typeid_of` called under `-baremetal` with `--no-rtti` |

## 4. Thread-Safety, Memory Ownership & Platform Notes

- **`.rodata` RTTI immutability**: every `TypeInfo` descriptor is emitted once per canonical type into read-only `.rodata`, never heap-allocated and never freed (`'static` lifetime).
- **Thread-safety**: `TypeInfo` and `TypeIndex` are `Copy + Send + Sync + Hash + Ord`; comparing two `TypeInfo` pointers or `hash_id` values is lock-free and wait-free (`O(1)`).
- **Cross-DSO / shared library identity**: `TypeInfo.hash_id` is a 64-bit FNV-1a / SipHash of the canonical mangled module+type path, ensuring `equals()` remains valid across dynamically loaded `.so`/`.dll` plugins even if `.rodata` addresses differ.
- **Zero-cost `$comptime`**: all `$std::traits` and `$std::concepts` predicates are completely erased before SSA codegen (0 bytes, 0 instructions).

## 5. Parity with Other Standard Libraries

| Feature | C | C++20 | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Type predicates | `_Generic` | `<type_traits>` | `typing.get_origin` | Marker traits (`Copy`, `Sized`) | `Class<T>` | `$std::traits` |
| Generic constraints | – | `<concepts>` (`requires`) | `typing.Protocol` | Trait bounds (`T: Ord`) | `<T extends Comparable>` | `$std::concepts` (`$requires`) |
| Runtime type ID | – | `std::type_info` / `type_index` | `type(x)` / `isinstance` | `std::any::TypeId` | `Object.getClass()` | `TypeInfo` / `TypeIndex` / `$typeid` |
| Type transformations | – | `std::remove_const_t`, `decay_t` | `Annotated` | Associated types | – | `remove_const`, `decay`, `common_type` |

## 6. Test & Benchmark Guidance

- **Negative compilation tests (`vetra test --compile-fail`)**: verify each concept violation emits `ERR_TRAIT_001` pointing to the exact failing atomic predicate, and ambiguous overloads emit `ERR_TRAIT_002`.
- **RTTI stress**: test `$typeid(*null_ptr)` returns `Err(BadTypeid)` without crashing, and verify `TypeIndex` works as a `HashMap` key across threads.

```vetra
at $env:$path::$default <- "std.concepts" get { "Integral", "TotallyOrdered" }

$concept: HashableKey[T] <- TotallyOrdered[T] && is_trivially_copyable[T]();

$fn:"clamp_val"[T: TotallyOrdered](T v, T lo, T hi) -> T {
    if (v < lo) { $ret lo; }
    if (v > hi) { $ret hi; }
    $ret v;
}

$fn:"clamp_val"[T: Integral](T v, T lo, T hi) -> T {
    # Subsumes TotallyOrdered[T] when T is Integral
    $ret (v < lo) ? lo : ((v > hi) ? hi : v);
}
```

