# GENERICS & TEMPLATES CREATION, SPECIALIZATION & METAPROGRAMMING STANDARD LIBRARY ($std::generics)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Generics & Templates Standard Library** (`$std::generics`, aliased as `$std::templates`, `$default` scope). It governs parameter syntax (type, const/NTTP, lifetime, template-template, GATs), creation across every language construct (`$fn`, `$struct`, `$cls`, `$enum`, `$trait`, `$routine`, `$chan`, `$stmac`), `$where` / `$requires` constraints & subsumption, specialization, `if $comptime`, variadic parameter packs & fold expressions, `$template` / `$build` AST synthesis, CRTP/mixins, expression templates, monomorphization vs `dyn Trait` dispatch, variance/`PhantomData`, compile-time `TypeList` metaprogramming, and production usage patterns. For **`$std::future`, `$std::annotations`, `$std::typing`, and `$std::types`**, see [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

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

## 1. Dual Dispatch Model (`$monomorph` vs `$dyn_dispatch`)
1. **Static Monomorphization (Default)**: Generic instantiations `Vector[float32]` and `Vector[uint64]` emit distinct machine code specialized to exact SIMD register widths and alignment guarantees.
2. **Dynamic Existential Dispatch (`dyn Trait`)**: Values implementing trait interfaces can be erased behind `(data_ptr, vtable_ptr)` fat pointers when heterogeneous runtime collections or compact code footprint are preferred.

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
    $fn:"next_ref"['a](mut &'a self) -> Option[Self::Item['a]];
}

# 4. Explicit Turbofish Calling vs Partial Inference (_)
FixedRing[float64, 128] sensor_ring = FixedRing[_, 128]::new();
Vector[int32] vec_out = collect_into[Vector, _, int32](sensor_ring.iter());
```

---

# 3. CREATING GENERIC ENTITIES ACROSS VETRA (`$std::generics::creation`)

Every core language construct natively supports `[...]` generic parameterization:

## 1. Generic Functions, Methods & Generic Closures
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

## 2. Generic Structs, Classes (`$cls`), Enums (`$enum`) & Blanket Trait Impls (`$trait`)
```vetra
# Generic Class with $attr, $build constructor, and $method
$cls: ($name <- "BoundedCache"[K: Hash + Eq, V, MAX_CAP: usize]) {
    $attr: entries: HashMap[K, V];

    $build: () {
        $ins.entries = HashMap[K, V]::with_capacity(MAX_CAP);
    }

    $method: "insert_checked"(K key, V value) -> Result[void, LengthError] {
        if ($ins.entries.len() >= MAX_CAP) { $ret Err(LengthError::new("cache full")); }
        $ins.entries.insert(key, value);
        $ret Ok(());
    }
}

# Generic Algebraic Enum
$enum: Either[L, R] {
    Left(L),
    Right(R)
}

# Blanket $trait implementation for every T satisfying Debug + Clone
$trait: PrintableClone { $fn:"print_cloned"(&self) -> Self; }

$impl[T: Debug + Clone]: PrintableClone for T {
    $fn:"print_cloned"(&self) -> Self {
        log_debug(self);
        $ret self.clone();
    }
}
```

## 3. Generic Multi-Scale Routines, Channels & State Machines (`$stmac`)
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

# 4. CONSTRAINTS, `$where`, `$requires` & CONCEPT SUBSUMPTION (`$std::generics::constraints`)

Generics validate contracts statically at call sites using four complementary constraint layers:

1. **Inline Bounds**: `[T: Copy + Ord + Send]`
2. **Rich `$where` Clauses**: Supports bounds on associated types, complex composite bounds, and lifetime outlives (`T::Item: Hash, 'a: 'b`).
3. **`$requires` Compile-Time Expressions**: Arbitrary `$comptime` boolean predicates (`$requires (sizeof[T]() <= 64 && !is_bool[T]())`).
4. **Sealed Traits & Negative Bounds**: `$sealed` prevents downstream external implementations; negative bounds (`!Send`, `!Unpin`) express exclusion contracts cleanly.

## 1. Concept Subsumption & Overload Resolution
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

---

# 5. SPECIALIZATION, `if $comptime` & INSTANTIATION CONTROL (`$std::generics::specialization`)

## 1. Full & Partial Specialization (`$spec`)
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

## 2. `if $comptime (...)` — Readable SFINAE Replacement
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

## 3. Explicit Instantiation & Extern Templates (`$instantiate`, `$extern_template`)
Large monomorphic libraries can pre-compile canonical instantiations once in an implementation unit to slash incremental rebuild latency and eliminate duplicate ELF/PE COMDAT bloat:

```vetra
# Explicitly instantiate Vector[uint8] and Vector[float64] inside std_stl_precompiled.vtra
$instantiate $struct: Vector[uint8];
$instantiate $struct: Vector[float64];

# Suppress duplicate instantiation in client translation units (links against precompiled object)
$extern_template $struct: Vector[uint8];
```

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

---

# 7. `$template` AST BLUEPRINTS, CRTP, MIXINS & EXPRESSION TEMPLATES (`$std::generics::templates`)

Beyond parametric polymorphism (`[T]`), Vetra provides hygienic `$template` AST generators, `$build` type synthesis, static CRTP, policy mixins, and lazy SIMD expression trees.

## 1. Hygienic `$template` Macro-Blueprint & `$build` Synthesis
```vetra
# Reusable $template blueprint generating typed atomic counters + telemetry accessors
$template: "DefineMetricCounter"($StructName, $CounterType, $LabelStr) {
    $struct: $StructName {
        $field: atomic $CounterType count;
        $fn:"inc"(&self) -> $CounterType { $ret self.count.fetch_add(1) + 1; }
        $fn:"label"() -> str { $ret $LabelStr; }
    }
}

# Instantiate at compile time
$template_expand: "DefineMetricCounter"(HttpReqCounter, uint64, "http.requests.total");

# $build meta-synthesis for hardware-specialized kernels
$build: "SynthesizeFftButterfly"[DType: FloatingPoint, RADIX: usize](vmem_tier: VmemTier::Tier1Vram);
```

## 2. CRTP (Curiously Recurring Template Pattern) & Policy Mixins
```vetra
# Static zero-vtable polymorphism via CRTP
$cls: ($name <- "ComparableBase"[Derived]) {
    $method: "not_equal"(const &Derived rhs) -> bool {
        $ret !($ins.as_derived().equals(rhs));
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

## 3. Lazy Expression Templates (Zero-Temporary SIMD Graph Fusion)
Arithmetic operations over large vectors (`y = a * x + b - c`) build a compile-time `ExprAdd[ExprMul[VecExpr, VecExpr], VecExpr]` AST node, fusing all operators into a **single register pass** with zero temporary heap arrays.

---

# 8. TYPE ERASURE (`dyn Trait`), VARIANCE & BINARY-BLOAT PREVENTION (`$std::generics::dispatch`)

## 1. Monomorphization Bloat Control (`$@ PolymorphThin`, `$@ Monomorph`)
| Decorator / Strategy | Behavior | When to Use |
| :--- | :--- | :--- |
| **`$@ Monomorph`** *(Default)* | Separate specialized machine code per concrete `T` | Hot math, SIMD kernels, container inner loops |
| **`$@ PolymorphThin`** | Shares one `.text` body across equal-stride pointers/handles (`*mut T`, `Unique[T]`) | Large API wrappers (`HashMap` string/pointer key setup) saving 60–80% instruction cache |
| **`dyn Trait`** | 2-word fat pointer `(data_ptr, vtable_ptr)` with `.rodata` `TypeInfo` at `vtable[-1]` | Plugin registries, heterogeneous AST nodes, runtime `$typeid` / `is_instance` |
| **`impl Trait`** | Opaque existential return hiding concrete monomorphic type | Returning zero-alloc complex iterator adapters without naming iterator chains |

### RTTI Inside `dyn Trait` Fat Pointers
- Unlike C callbacks or erased `void*` structs that discard concrete type identity at compile time, every `dyn Trait` vtable reserves `vtable[-1]` for the concrete implementor's immutable `TypeInfo` descriptor, permitting `$typeid(dyn_ref)`, `is_instance[ConcreteType](dyn_ref)`, and checked `dyn_cast[ConcreteType](dyn_ref)` safely at runtime.

## 2. Subtyping Variance & `PhantomData[T]`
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

---

# 10. END-TO-END GENERIC USAGE COOKBOOK (`$std::generics::examples`)

Combining parameter packs, NTTPs, policies, `if $comptime`, and `$std::routines` end-to-end:

```vetra
# End-to-End 1: Variadic Type-Safe EventBus[Events...] routing strictly typed events
$struct: EventBus[Events...] {
    $field: TypeList[Events...] registered_types;

    $fn:"emit"[E](mut &self, E event_payload)
        $requires (TypeListContains[TypeList[Events...], E] == true)
    {
        self.dispatch_to_subscribers(event_payload);
    }
}

# End-to-End 2: Policy-Driven Cache-Aligned RingBuffer with Compile-Time Power-of-2 Guard
$fn:"make_aligned_ring"[T: Send + Copy, N: usize, BoundsPolicy <- StrictBoundsCheck]() -> FixedRing[T, N]
    $requires ((N & (N - 1)) == 0 && N > 0)
{
    $ret FixedRing[T, N]::new();
}
```

---

# 11. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 1. Template Instantiation & Monomorphization Pipeline FSM (`template_instantiation_fsm`)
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

## 2. Generic Parameterized Ring Buffer FSM (`generic_stmac_ring_fsm`)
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

## 3. Variadic Pack & Fold Expansion FSM (`variadic_fold_expansion_fsm`)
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
    $enum:     { Either },
    $trait:    { LendingIterator, PrintableClone },
    $struct:   { FixedRing, PackedStorage, IndexSequence, NoBoundsCheck, StrictBoundsCheck, PhantomData, PhantomPinned, TypedHandle, TypeList, SourceTemplateSite, EventBus, $state_tpl_parsed, $state_tpl_constraint_eval, $state_tpl_spec_selected, $state_tpl_monomorphed, $state_tpl_codegen_emitted, $state_tpl_rejected, $state_gen_ring_empty, $state_gen_ring_ready, $state_gen_ring_full, $state_pack_captured, $state_pack_head_pop, $state_pack_fold_step, $state_pack_exhausted },
    $obj:      { BoundedCache, ComparableBase, PolicyBuffer },
    $fn:       { collect_into, swap_pair, advance_iter, fast_serialize, pack_len, sum_all, all_true, for_each_arg, apply_tuple, always_false, type_name_of, type_hash_of, make_aligned_ring },
    $template: { DefineMetricCounter },
    $stmac:    { template_instantiation_fsm, generic_stmac_ring_fsm, variadic_fold_expansion_fsm },
    $pl:       { template_monomorph_pipeline }
}
```

---

# 14. EXTENDED API REFERENCE: OBJECT SAFETY, ERRORS, MONOMORPHIZATION & PARITY (`$std::generics`)

## 1. `dyn Trait` Object-Safety Rules & `$spec` Precedence

- **Object-safety (`dyn Trait`)**: a `$trait` is object-safe iff:
  1. All supertraits are object-safe and `$trait` does not require `Self: Sized` on the trait itself.
  2. Every dynamically dispatched method takes `&self`, `&mut self`, or `Box[Self]`, has no generic type parameters on the method, and does not return `Self` by value (methods marked `$where (Self: Sized)` are excluded from the vtable and remain callable on concrete types).
  3. Every vtable reserves slot `vtable[-1]` for `&'static TypeInfo` enabling `$typeid` and `dyn_cast`.
- **Specialization (`$spec`) ordering**: full specialization > partial specialization (more constrained pattern) > primary template. If two partial `$spec` declarations overlap with neither strictly more specialized, compilation fails with `ERR_GEN_003`.
- **Instantiation depth limit**: recursive template/pack expansion defaults to max depth `256` (configurable via `__comp_ir_lowering_flags__`), failing with `ERR_GEN_002` instead of hanging `vetrac`.

## 2. Error Codes (`ERR_GEN_001`–`ERR_GEN_008`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_GEN_001` | `CONSTRAINT_UNSATISFIED` | Type/NTTP argument violates `$where` or `$requires` bound |
| `ERR_GEN_002` | `RECURSIVE_INSTANTIATION_LIMIT` | Template or `TypeList` recursion exceeded max depth (default 256) |
| `ERR_GEN_003` | `AMBIGUOUS_PARTIAL_SPEC` | Two `$spec` patterns match equally with no subsumption winner |
| `ERR_GEN_004` | `NOT_OBJECT_SAFE` | `dyn Trait` formed for a trait with generic methods or `Self`-by-value returns |
| `ERR_GEN_005` | `PACK_ARITY_MISMATCH` | Parallel pack expansion `...` zips two packs of unequal length |
| `ERR_GEN_006` | `HYGIENE_CAPTURE_CONFLICT` | `$template` expansion attempted unhygienic identifier collision |
| `ERR_GEN_007` | `MISSING_EXTERN_INSTANTIATION` | `$extern_template` declared without matching `$instantiate` in linked unit |
| `ERR_GEN_008` | `VARIANCE_VIOLATION` | Covariant/contravariant position used with invariant `&mut T` / `Cell[T]` |

## 3. Thread-Safety, Memory Ownership & Binary-Size Notes

- **`PhantomData[T]` & drop-check**: embedding `PhantomData[T]` inside a raw-pointer wrapper informs the borrow checker that dropping the wrapper may drop `T`, preventing dangling borrows in `$drop`. `PhantomPinned` opts out of `Unpin` for self-referential futures/coroutines.
- **Binary size**: use `$@ PolymorphThin` on large generic wrappers whose inner operations depend only on `(size, align, drop_fn)`, and `$instantiate` / `$extern_template` for ubiquitous instantiations like `Vector[u8]` and `HashMap[string, JsonValue]`.
- **Thread-safety**: generic containers inherit `Send` / `Sync` conditionally (`$impl[T: Send]: Send for Vector[T]`) with zero runtime cost.

## 4. Parity with Other Standard Libraries & Test Guidance

| Feature | C++20 | Python | Rust | Java | Vetra (`$std::generics`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Parametric generics | `template<typename T>` | `class Box[T]:` (3.12+) | `struct Box<T>` | `class Box<T>` (erased) | `$struct: Box[T]` (monomorphized) |
| Const generics (NTTP) | `template<size_t N>` | – | `const N: usize` | – | `[N: usize]` |
| Variadic packs & folds | `Args...`, `(args + ...)` | `TypeVarTuple` / `Unpack` | Declarative macros | Varargs (boxed) | `[Args...]`, `(args + ...)` |
| Compile-time branch | `if constexpr` | `if TYPE_CHECKING:` | – | – | `if $comptime (...)` |
| Dynamic dispatch | `virtual` vtable | Duck typing | `dyn Trait` | `interface` | `dyn Trait` (`vtable[-1]` RTTI) |

- **Test guidance**: test `if $comptime` dead-branch pruning with types that lack methods used in the untaken branch; verify `ERR_GEN_004` on non-object-safe `dyn Trait`; benchmark binary size before/after `$@ PolymorphThin` on `HashMap` wrappers.

```vetra
at $env:$path::$default <- "std.generics" get { "PhantomData", "TypeList", "TypeListSortByAlign" }

$trait: Serializable { $fn:"byte_size"(&self) -> usize; }

$fn:"total_wire_bytes"(items: &[&dyn Serializable]) -> usize {
    $var: usize acc <- 0u;
    for (item in items) { acc <- acc + item.byte_size(); }
    $ret acc;
}
```

