# GENERICS & TEMPLATES CREATION, SPECIALIZATION & METAPROGRAMMING STANDARD LIBRARY ($std::generics)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Generics & Templates Standard Library** (`$std::generics`, aliased as `$std::templates`, `$default` scope). It governs parameter syntax (type, const/NTTP, lifetime, template-template, GATs), creation across every language construct (`$fn`, `$struct`, `$cls`, `$enum`, `$trait`, `$routine`, `$chan`, `$stmac`), `$where` / `$requires` constraints & subsumption, specialization, `if $comptime`, variadic parameter packs & fold expressions, `$template` / `$build` AST synthesis, CRTP/mixins, expression templates, monomorphization vs `dyn Trait` dispatch, variance/`PhantomData`, compile-time `TypeList` metaprogramming, and production usage patterns. For **`$std::future`, `$std::annotations`, `$std::typing`, and `$std::types`**, see [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: this document is the **defining site** of the generic-parameter surface (`[T, N: usize, Container[_]]`, `$spec`, `$template`, variadics, `TypeList`, `dyn` dispatch) that the conventions delegate here ([`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) Section 12; [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) maps `where`/`requires` to "bounds in the parameter list and `$concepts`"). The diagnostics are the typed `$enum` `GenericsError` (Section 14.2, band `E3800..E3839`; the former ordinals `ERR_GEN_001`..`ERR_GEN_008` are documented aliases). Generics are a **compile-time** feature: every construct here is evaluated by the compiler (`COMPUTE` at build time); the only run-time artefacts are monomorphised code and `dyn` vtables, which are plain `COMPUTE` calls (Section 1.2). Constructs that the conventions do not define verbatim carry a `PENDING CONVENTION` marker (`R2-C6-04`, `R2-C6-05`).

## Table of contents

1. Architecture & generic compilation model (dual dispatch, execution model)
2. Generic parameter kinds & syntax (parameter rules, inference, defaults, const generics)
3. Creating generic entities across Vetra (functions, closures, structs, classes, enums, traits, aliases, async, coherence)
4. Constraints, `$where`, `$requires`, concepts, auto traits & subsumption
5. Specialization, `if $comptime` & instantiation control
6. Variadic generics, parameter packs & fold expressions
7. `$template` AST blueprints, CRTP, mixins & expression templates
8. Type erasure (`dyn Trait`), variance & binary-bloat prevention
9. Compile-time `TypeList` algorithms, meta-functions & diagnostics
10. End-to-end generic usage cookbook
11. Formal state machines (`$stmac`)
12. Compile-time template monomorphization pipeline (`$pl`)
13. Complete export declarations (`$export`)
14. Extended API reference: object safety, errors, monomorphization, parity, migration & tests

---

# 1. ARCHITECTURE & GENERIC COMPILATION MODEL (`$std::generics`)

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

## 1.1 Dual Dispatch Model (`$monomorph` vs `$dyn_dispatch`)
1. **Static Monomorphization (Default)**: Generic instantiations `Vector[float32]` and `Vector[uint64]` emit distinct machine code specialized to exact SIMD register widths and alignment guarantees.
2. **Dynamic Existential Dispatch (`dyn Trait`)**: Values implementing trait interfaces can be erased behind `(data_ptr, vtable_ptr)` fat pointers when heterogeneous runtime collections or compact code footprint are preferred.

## 1.2 Execution model (Hyper-Async interplay)

| Phase | What runs | Class |
| :--- | :--- | :-: |
| Parsing, constraint solving, specialization selection, monomorphization, `$comptime` evaluation, `$template` expansion, `TypeList` algorithms | inside `vetrac` ([`compilation-engine.md`](../../engines/compilation-engine.md)); pure, deterministic, terminates under the instantiation limit (`ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT`) | build-time `COMPUTE` |
| Calls through a generic function after monomorphization | ordinary direct calls; zero overhead | `COMPUTE` |
| Calls through `dyn Trait` | one indirect call through `vtable[i]` (`call [rax+8*i]` on x86-64, `ldr`+`blr` on AArch64); no allocation, no lock | `COMPUTE` |
| Generic `$async $fn[T]`, `$routine[T]`, `$chan[T]` | the generic part is erased at compile time; each instantiation is an independent async function returning `$handle[R]` | `ASYNC` per instantiation |
| `$comptime` code | may not `$await`, `$yield`, perform I/O, read the clock or call non-`$comptime` functions (compile error); it runs on the compiler's evaluator, never on a routine | build-time only |

There is **no** `SYNC-GATE` in this library. Generic code is `Send`/`Sync`-polymorphic: auto-trait bounds propagate structurally (Section 4.3), so a generic `$routine[T]` spawned onto another worker requires `T: Send` and the compiler reports a missing bound at the instantiation site.

---

# 2. GENERIC PARAMETER KINDS & SYNTAX (`$std::generics::params`)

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

## 2.1 Parameter rules (normative)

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

# 3. CREATING GENERIC ENTITIES ACROSS VETRA (`$std::generics::creation`)

Every core language construct natively supports `[...]` generic parameterization:

## 3.1 Generic Functions, Methods & Generic Closures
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

## 3.2 Generic Structs, Classes (`$cls`), Enums (`$enum`) & Blanket Trait Impls (`$trait`)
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

## 3.3 Generic Multi-Scale Routines, Channels & State Machines (`$stmac`)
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

## 3.4 Generic aliases, constants, async functions, associated items and trait coherence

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

# 4. CONSTRAINTS, `$where`, `$requires` & CONCEPT SUBSUMPTION (`$std::generics::constraints`)

> **PENDING CONVENTION (R2-C6-04)**: the conventions document the *bounds-in-the-parameter-list* form (`[T: Copy + Ord + Send]`) and `$concepts`; the separate `$where (...)` and `$requires (...)` clauses used in this document are not defined there (the language reference maps `where`/`requires` to "bounds ... and `$concepts`, no separate where-clause"). C: n/a (`_Generic`); C++20: `requires` clauses and `concept`; Java: bounded type parameters `<T extends A & B>` only; Python: `TypeVar(bound=...)`, `Protocol`; Rust: `where` clauses. Proposed Vetra form: keep `$where (...)` for bounds on associated types/lifetimes and `$requires (...)` for arbitrary `$comptime` boolean predicates, both after the parameter list as written below; owner to confirm.

Generics validate contracts statically at call sites using four complementary constraint layers:

1. **Inline Bounds**: `[T: Copy + Ord + Send]`
2. **Rich `$where` Clauses**: Supports bounds on associated types, complex composite bounds, and lifetime outlives (`T::Item: Hash, 'a: 'b`).
3. **`$requires` Compile-Time Expressions**: Arbitrary `$comptime` boolean predicates (`$requires (sizeof[T]() <= 64 && !is_bool[T]())`).
4. **Sealed Traits & Negative Bounds**: `$sealed` prevents downstream external implementations; negative bounds (`!Send`, `!Unpin`) express exclusion contracts cleanly.

## 4.1 Concept Subsumption & Overload Resolution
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

## 4.2 Concepts (`$concepts`), bound sugar and diagnostics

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

## 4.3 Auto traits and negative bounds

- **`Send`/`Sync`/`Unpin`/`Copy`** are auto traits: derived structurally for `$struct`/`$enum` and generic instantiations (`Vector[T]: Send` iff `T: Send`). A generic `$routine[T]` or `Thread::spawn` bound (`F: Send + 'static`) is satisfied only when the captured environment satisfies it.
- **Negative bounds** (`!Send`, `!Unpin`, `!Copy`) *assert* that a type does not implement the trait (checked, `ERR_GEN_NEGATIVE_BOUND_VIOLATION`) and let a `$spec` provide an alternative implementation for exactly those types. They are only usable for auto traits and `$sealed` traits (no open-world negative reasoning).
- **Opting out**: a type containing a raw pointer is `!Send + !Sync` unless it supplies an `$unsafe $impl: Send for T {}` (the `$unsafe` marker is the proof obligation).

> **PENDING CONVENTION (R2-C6-05)**: higher-ranked bounds (`for['a] F: Fn(&'a T) -> &'a U`) and the `'static` lifetime bound spelling used above are defined by the lifetime section of the struct/classes conventions only partially. C++: n/a; Java: n/a; Python: `Callable[[T], U]` without lifetimes; Rust: `for<'a>` HRTB. Proposed Vetra form: `for['a]` prefix inside bounds, written `F: for['a] Fn(&'a T) -> &'a U`.

---

# 5. SPECIALIZATION, `if $comptime` & INSTANTIATION CONTROL (`$std::generics::specialization`)

## 5.1 Full & Partial Specialization (`$spec`)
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

## 5.2 `if $comptime (...)` — Readable SFINAE Replacement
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

## 5.3 Explicit Instantiation & Extern Templates (`$instantiate`, `$extern_template`)
Large monomorphic libraries can pre-compile canonical instantiations once in an implementation unit to slash incremental rebuild latency and eliminate duplicate ELF/PE COMDAT bloat:

```vetra
# Explicitly instantiate Vector[uint8] and Vector[float64] inside std_stl_precompiled.vtra
$instantiate $struct: Vector[uint8];
$instantiate $struct: Vector[float64];

# Suppress duplicate instantiation in client translation units (links against precompiled object)
$extern_template $struct: Vector[uint8];
```

## 5.4 Specialization rules in detail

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

## 5.5 Instantiation cost control

- **Instantiation limits** (`ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT`, `ERR_GEN_INSTANTIATION_SIZE_LIMIT`): recursion depth 256; per-template instantiation count 4096 and per-program generated code 64 MiB by default (build-profile configurable).
- **Dedup**: identical machine code of different instantiations is merged at link time (`--icf=safe`-style identical-code-folding on `.text` hashes), which is why `Vector[*mut A]` and `Vector[*mut B]` often share code even without `$@ PolymorphThin`.
- **Compile-time budget**: `vetra build --time-instantiations` prints the top-20 instantiations by compile time and code size (analogue of `-ftime-trace` / `cargo llvm-lines`).
- **Incremental builds**: instantiations are cached by `(template hash, argument hashes, compiler version)` in the build cache, so a change to an unrelated function never re-instantiates a generic.

---

# 6. VARIADIC GENERICS, PARAMETER PACKS & FOLD EXPRESSIONS (`$std::generics::variadics`)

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

## 6.1 Pack rules (normative)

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

# 7. `$template` AST BLUEPRINTS, CRTP, MIXINS & EXPRESSION TEMPLATES (`$std::generics::templates`)

Beyond parametric polymorphism (`[T]`), Vetra provides hygienic `$template` AST generators, `$build` type synthesis, static CRTP, policy mixins, and lazy SIMD expression trees.

## 7.1 Hygienic `$template` Macro-Blueprint & `$build` Synthesis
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

## 7.2 CRTP (Curiously Recurring Template Pattern) & Policy Mixins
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

## 7.3 Lazy Expression Templates (Zero-Temporary SIMD Graph Fusion)
Arithmetic operations over large vectors (`y = a * x + b - c`) build a compile-time `ExprAdd[ExprMul[VecExpr, VecExpr], VecExpr]` AST node, fusing all operators into a **single register pass** with zero temporary heap arrays.

## 7.4 Hygiene, expansion and diagnostics rules

- **Hygiene**: identifiers introduced by the template body (locals, helper functions) live in a fresh syntax context and cannot capture or be captured by call-site identifiers; only names passed as `$Param` arguments are spliced verbatim. An attempt to read a call-site local by name from inside a template is `ERR_GEN_HYGIENE_CAPTURE_CONFLICT`; to intentionally break hygiene a parameter is passed explicitly (`$template_expand: "T"(local_name)`).
- **Parameter kinds**: `$Name` parameters are fragments: identifier, type, expression, statement list, item list; a fragment of the wrong syntactic class is rejected at expansion with the template name and parameter in the message (`ERR_GEN_TEMPLATE_EXPANSION_ERROR`).
- **Expansion time**: `$template_expand` runs after parsing and before name resolution of the *expanded* items; templates may expand templates (depth limit 64, `ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT`).
- **Spans**: diagnostics inside expanded code point at both the template body and the expansion site (`note: in this expansion of DefineMetricCounter`), the Rust `macro_rules` model.
- **Templates vs generics**: use `[T]` generics whenever the abstraction can be expressed in types; `$template` is for *declaration synthesis* (defining several items, names, or fields) that generics cannot express.
- **CRTP specifics**: `as_derived()` is a compile-time cast with no run-time check (`$cslf` is statically `Derived`); the derived type must implement the base's required methods or the instantiation fails with `ERR_GEN_CONSTRAINT_UNSATISFIED`. Static polymorphism via CRTP and `dyn Trait` are mutually exclusive on one type hierarchy only by choice, not rule.

---

# 8. TYPE ERASURE (`dyn Trait`), VARIANCE & BINARY-BLOAT PREVENTION (`$std::generics::dispatch`)

## 8.1 Monomorphization Bloat Control (`$@ PolymorphThin`, `$@ Monomorph`)
| Decorator / Strategy | Behavior | When to Use |
| :--- | :--- | :--- |
| **`$@ Monomorph`** *(Default)* | Separate specialized machine code per concrete `T` | Hot math, SIMD kernels, container inner loops |
| **`$@ PolymorphThin`** | Shares one `.text` body across equal-stride pointers/handles (`*mut T`, `Unique[T]`) | Large API wrappers (`HashMap` string/pointer key setup) saving 60–80% instruction cache |
| **`dyn Trait`** | 2-word fat pointer `(data_ptr, vtable_ptr)` with `.rodata` `TypeInfo` at `vtable[-1]` | Plugin registries, heterogeneous AST nodes, runtime `$typeid` / `is_instance` |
| **`impl Trait`** | Opaque existential return hiding concrete monomorphic type | Returning zero-alloc complex iterator adapters without naming iterator chains |

### RTTI Inside `dyn Trait` Fat Pointers
- Unlike C callbacks or erased `void*` structs that discard concrete type identity at compile time, every `dyn Trait` vtable reserves `vtable[-1]` for the concrete implementor's immutable `TypeInfo` descriptor, permitting `$typeid(dyn_ref)`, `is_instance[ConcreteType](dyn_ref)`, and checked `dyn_cast[ConcreteType](dyn_ref)` safely at runtime.

## 8.2 Subtyping Variance & `PhantomData[T]`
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

## 8.3 `dyn Trait` forms, layout and cost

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

# 9. COMPILE-TIME `TypeList` ALGORITHMS, META-FUNCTIONS & DIAGNOSTICS (`$std::generics::meta`)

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

## 9.1 Additional `TypeList` meta-functions and compile-time reflection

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

# 10. END-TO-END GENERIC USAGE COOKBOOK (`$std::generics::examples`)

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

## 10.1 More worked examples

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

# 11. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 11.1 Template Instantiation & Monomorphization Pipeline FSM (`template_instantiation_fsm`)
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

## 11.2 Generic Parameterized Ring Buffer FSM (`generic_stmac_ring_fsm`)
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

## 11.3 Variadic Pack & Fold Expansion FSM (`variadic_fold_expansion_fsm`)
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

# 12. COMPILE-TIME TEMPLATE MONOMORPHIZATION PIPELINE (`$pl`)

```vetra
$pl: ($name <- "template_monomorph_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "concept_check"   { $nano_routine: "evaluate_requires_clauses"() -> void {} }
    $stage: "specialize_emit" { $micro_routine: "lower_specialized_ssa_ir"() -> void {} }
}
```

---

# 13. COMPLETE EXPORT DECLARATIONS (`$export`)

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

# 14. EXTENDED API REFERENCE: OBJECT SAFETY, ERRORS, MONOMORPHIZATION & PARITY (`$std::generics`)

## 14.1 `dyn Trait` Object-Safety Rules & `$spec` Precedence

- **Object-safety (`dyn Trait`)**: a `$trait` is object-safe iff:
  1. All supertraits are object-safe and `$trait` does not require `Self: Sized` on the trait itself.
  2. Every dynamically dispatched method reaches the instance through `$cslf` (shared, exclusive, or by `Box[Self]` ownership), has no generic type parameters on the method, and does not return `Self` by value (methods marked `$where (Self: Sized)` are excluded from the vtable and remain callable on concrete types).
  3. Every vtable reserves slot `vtable[-1]` for `&'static TypeInfo` enabling `$typeid` and `dyn_cast`.
- **Specialization (`$spec`) ordering**: full specialization > partial specialization (more constrained pattern) > primary template. If two partial `$spec` declarations overlap with neither strictly more specialized, compilation fails with `ERR_GEN_AMBIGUOUS_PARTIAL_SPEC`.
- **Instantiation depth limit**: recursive template/pack expansion defaults to max depth `256` (configurable via `__comp_ir_lowering_flags__`), failing with `ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT` instead of hanging `vetrac`.

## 14.2 Error enum `GenericsError` (`E3800..E3839`)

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

## 14.3 Thread-Safety, Memory Ownership & Binary-Size Notes

- **`PhantomData[T]` & drop-check**: embedding `PhantomData[T]` inside a raw-pointer wrapper informs the borrow checker that dropping the wrapper may drop `T`, preventing dangling borrows in `$drop`. `PhantomPinned` opts out of `Unpin` for self-referential futures/coroutines.
- **Binary size**: use `$@ PolymorphThin` on large generic wrappers whose inner operations depend only on `(size, align, drop_fn)`, and `$instantiate` / `$extern_template` for ubiquitous instantiations like `Vector[u8]` and `HashMap[string, JsonValue]`.
- **Thread-safety**: generic containers inherit `Send` / `Sync` conditionally (`$impl[T: Send]: Send for Vector[T]`) with zero runtime cost.

## 14.4 Parity with Other Standard Libraries, Migration & Test Guidance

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

## 14.5 Migration: other languages -> Vetra generics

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

