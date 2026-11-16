# VETRA `$std::future`, `$std::annotations`, `$std::typing` & `$std::types` STANDARD LIBRARY

- **NOTE**: This specification defines Vetra's native **`$std::future`** (language-evolution / edition feature gates), **`$std::annotations`** (compile-time annotation access and deferred-name resolution), **`$std::typing`** (static type vocabulary, generic-parameter descriptors, structural protocols) and **`$std::types`** (type descriptors, namespaces, read-only views) standard library package (`$pkg: "std-typing"`, registered in `$default` scope).
- **NOTE**: For Vetra's compile-time generics, `$spec`, `if $comptime`, NTTPs, variadic packs, variance and `TypeList` metaprogramming, see [`std-generics-and-templates-library.md`](std-generics-and-templates-library.md); for structural constraints (`$requires`) see [`std-concepts-and-traits-library.md`](std-concepts-and-traits-library.md); for `Option`/`Result`/`Variant`/`Any` see [`std-utilities-library.md`](std-utilities-library.md) and [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** in user-facing code (`E0801`–`E0808`, `ERR_MOD_501`); the Python `__future__`, `__annotations__`, `__class_getitem__`, `__origin__`, `__args__`, `__parameters__` surfaces map to the native constructs below ([`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md): "static types; not provided at runtime").
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: **everything in this package is `COMPUTE`**: type-level facilities run in the compiler's `$comptime` evaluator (zero runtime cost), and the few run-time helpers (`TypeGuard` narrowing results, `TypedDict` validation, `SimpleNamespace`, `MappingProxyType`) are pure-local, non-blocking and never a SYNC-GATE. There is no `ASYNC` operation in this package.
- **NOTE (reflection policy)**: Vetra provides **no runtime reflection by name** ([`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) §9.3). `get_type_hints`, `get_annotations`, `get_origin`, `get_args`, `get_protocol_members`, `is_typeddict`, `new_class`-style helpers are therefore `$comptime` functions over compile-time type descriptors (`TypeRef`), with a runtime mirror only for types compiled with `$rtti` (the `TypeInfo` record). Gap `R2-C4-02`.
- **NOTE (Python parity)**: this package exists so that code and tooling written against `typing`, `types`, `annotationlib` and `__future__` find a native counterpart; every Python name is mapped either to a Vetra construct (Section 4.6, the `typing` -> Vetra table), to a `$comptime` descriptor, or listed as not provided with a reason.

## TABLE OF CONTENTS

1. Package Registration & Sub-Namespace Layout
2. `$std::future`: Edition & Feature Gates
3. `$std::annotations`: Compile-Time Annotation Access & Deferred Names
4. `$std::typing`: Type Vocabulary, Generic Parameters, Protocols
5. `$std::types`: Type Descriptors, Namespaces, Read-Only Views
6. Errors: `TypingError` and Compile-Time Diagnostics
7. Full `$export` Surface
8. Worked Examples
9. Extended API Reference: Signatures, Edge Cases, Thread-Safety, Parity
10. Tests & Benchmarks

---

# 1. PACKAGE REGISTRATION & SUB-NAMESPACE LAYOUT (`$pkg: "std-typing"`)

| Sub-Namespace | Domain | Core Capabilities | `$vmem` Tier / Scope |
| :--- | :--- | :--- | :--- |
| **`$std::future`** | Edition / Feature Gates | `FutureFeature`, `VersionInfo`, `all_feature_names`, `enable_future_feature`, `is_enabled`, `vetra_version`, `edition`; Python `__future__` names kept as always-on aliases (`annotations`, `deferred_annotations`, `division`, `generators`, `nested_scopes`, `with_statement`, `print_function`, `unicode_literals`, `absolute_import`, `generator_stop`) | `$default` / `$comptime` AST Flags |
| **`$std::annotations`** | Annotation Access | `AnnotationFormat` (`Value`, `ValueWithFakeGlobals`, `ForwardRef`, `String`), `ForwardRef`, `get_annotations`, `call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace`, `type_repr` | `$comptime` tables (`$vmem.$tier2_dram` only for `$rtti` mirrors) |
| **`$std::typing`** | Type System & Structural Protocols | `TypeVar`, `ParamSpec`, `TypeVarTuple`, `Unpack`, `Concatenate`, `Generic`, `Protocol`, `runtime_checkable`, `TypedDict`, `NamedTuple`, `NewType`, `Annotated`, `Literal`, `Final`, `ClassVar`, `Self`, `Never`, `NoReturn`, `Any`, `Union`, `Optional`, `Callable`, `TypeAlias`, `TypeAliasType`, `LiteralString`, `TypeGuard`, `TypeIs`, `Required`, `NotRequired`, `ReadOnly`, `overload`, `final`, `override`, `dataclass_transform`, `cast`, `assert_type`, `assert_never`, `reveal_type`, `get_type_hints`, `get_origin`, `get_args`, `is_typeddict`, `is_protocol`, `get_protocol_members`, `IO`, `TextIO`, `BinaryIO`, `Pattern`, `Match`, `TYPE_CHECKING` | `$default` / static + `$rtti` mirror |
| **`$std::types`** | Type Descriptors | `SimpleNamespace`, `MappingProxyType`, `GenericAlias`, `UnionType`, `CellType`, `CodeType`, `FrameType`, `TracebackType`, `NoneType`, `EllipsisType`, `NotImplementedType`, `new_class`, `prepare_class`, `resolve_bases`, `get_original_bases` | `$vmem.$tier2_dram` |

`$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`; aliases per [`containers-and-constants.md`](../../conventions/containers-and-constants.md)). Compile-time descriptors occupy no run-time memory; `SimpleNamespace` and `$rtti` mirrors allocate on `$tier2_dram`.

---

# 2. `$std::future` — EDITION & FEATURE GATES

Python's `__future__` module exists to opt a module into behaviour that will become mandatory in a later interpreter release. Vetra's equivalent mechanism has two layers: the package **edition** (`$edition: "2026"` in the manifest, [`modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md): keyword set, lint defaults, `std` ABI) and **per-module feature gates** that opt a single module into a preview behaviour before it joins the next edition. `$std::future` is the `$comptime` API over the second layer.

## 2.1 `FutureFeature` Descriptor & `VersionInfo`

```vetra
$struct: VersionInfo {
    u32 major;
    u32 minor;
    u32 patch;
    str pre;               # SemVer pre-release tag: "", "alpha.1", "rc.2"
    str build;             # SemVer build metadata (ignored in precedence)

    $fn:"cmp"(&VersionInfo other) -> Ordering;      # SemVer 2.0 precedence; build metadata ignored
    $fn:"to_string"() -> str;                         # "1.4.0-rc.2+sha.5114f85"
}

$struct: FutureFeature {
    str name;
    VersionInfo optional;                  # first release in which the gate can be enabled
    Option[VersionInfo] mandatory;         # release in which it becomes always-on; None = still opt-in
    u64 compiler_flag;                     # bit index in the module's feature mask (0..63)

    $fn:"is_mandatory"() -> bool { $ret $cslf.mandatory.is_some(); }
    $fn:"get_optional_release"() -> VersionInfo { $ret $cslf.optional; }
    $fn:"get_mandatory_release"() -> Option[VersionInfo] { $ret $cslf.mandatory; }
    $fn:"repr"() -> str { $ret "FutureFeature({$cslf.optional.to_string()}, {$cslf.mandatory}, {$cslf.compiler_flag})"; }
}

$fn:"vetra_version"() -> VersionInfo $comptime;           # the compiling toolchain version
$fn:"edition"() -> str $comptime;                         # the module's $edition, e.g. "2026"
$fn:"is_enabled"(&FutureFeature f) -> bool $comptime;
```

## 2.2 Gate registry and the Python `__future__` names

A feature gate is enabled for a module with the attribute `@future(<name>)` as the first item of the module (or with `enable_future_feature(...)` from a `$comptime` block); enabling an unknown name is `ERR_TYPE_UNKNOWN_FEATURE`, enabling a gate whose `mandatory` release is not newer than the toolchain is a no-op with a `W_FUTURE_REDUNDANT` lint. The gate registry itself is **published with each compiler release** (`vetrac print future-features --format=json`); the initial v1.0.0 registry contains no opt-in gates, so `all_feature_names` lists exactly the always-on parity names of the table below. Each later gate gets its flag bit from that release's registry (bits are never reused).

| Python `__future__` name | Python flag | Vetra status | Vetra semantics |
| :--- | :--- | :--- | :--- |
| `nested_scopes` | `CO_NESTED` | always on (mandatory 1.0.0) | lexical closure capture across nested `$fn` scopes |
| `generators` | `CO_GENERATOR` | always on | `$iter[T]` generators with `$yld` (cooperative `$yield` is a different construct) |
| `division` | `CO_FUTURE_DIVISION` | always on | `/` is true (float) division on numeric types, `//` is floor division (`/*` `*/` are GCF/LCM, see [`operations.md`](../../conventions/operations.md)) |
| `absolute_import` | `CO_FUTURE_ABSOLUTE_IMPORT` | always on | `$import` resolves absolute `$pkg` paths; relative imports require explicit `self::`/`super::` |
| `with_statement` | `CO_FUTURE_WITH_STATEMENT` | always on | `$with` blocks with deterministic exit |
| `print_function` | `CO_FUTURE_PRINT_FUNCTION` | always on | function-call print (`$std::io::println(...)`) |
| `unicode_literals` | `CO_FUTURE_UNICODE_LITERALS` | always on | string literals are UTF-8 `str` |
| `generator_stop` | `CO_FUTURE_GENERATOR_STOP` | always on | a generator body cannot leak an iterator-exhaustion signal: exhaustion is `None` from `next`, never an error value |
| `annotations` | `CO_FUTURE_ANNOTATIONS` | always on | annotations are never evaluated eagerly (Section 3: they are compile-time names) |
| `deferred_annotations` | `CO_FUTURE_DEFERRED_ANNOT` | always on | lazy annotation resolution through `$annotate` thunks (PEP 649/749 parity) |

- **`all_feature_names`**: `["nested_scopes", "generators", "division", "absolute_import", "with_statement", "print_function", "unicode_literals", "generator_stop", "annotations", "deferred_annotations"]`.
- **`$fn:"enable_future_feature"(&FutureFeature feature) -> Result[u64, TypingError] $comptime`**: sets the flag bit on the current module's `$comptime` AST header and returns the cumulative bitmask; returns `ERR_TYPE_UNKNOWN_FEATURE` for a feature outside the registry.

---

# 3. `$std::annotations` — COMPILE-TIME ANNOTATION ACCESS & DEFERRED NAMES

Vetra resolves declarations with a two-pass front end (declaration collection, then body checking) and a content-hashed interface cache, so **forward references and mutually recursive types never need thunks**: `$cls: Node { $var: next: Option[Node]; }` is simply legal. What remains of PEP 649/749 is a *tool-facing* API: macro authors, `$@derive` implementations and documentation generators need the annotations of a declaration as data, possibly before every name they mention is visible (macro expansion order). `$std::annotations` provides that data model; every function runs at `$comptime`.

## 3.1 `AnnotationFormat` & `ForwardRef`

```vetra
$enum: AnnotationFormat : u8 {
    Value = 1,                  # resolve every annotation to a TypeRef (compile error if a name is unresolved)
    ValueWithFakeGlobals = 2,   # compiler-internal: evaluate against a stub namespace (used by the thunk generator)
    ForwardRef = 3,             # resolve known names; wrap unresolved ones in ForwardRef
    String = 4                  # source text of each annotation
}

$struct: TypeRef { $name: str; $args: $list[TypeRef]; $module: str; $id: u64; }       # compile-time type descriptor

$struct: ForwardRef {
    str arg;                       # the unresolved name or expression text, e.g. "Node[T]"
    Option[str] module;
    Option[$typeid_t] owner;
    bool is_argument;              # appears as a parameter annotation
    bool is_class;                 # appears as a class-level annotation

    $fn:"evaluate"(Option[$dict[str, TypeRef]] extra_names <- None, Option[$list[TypeRef]] type_params <- None, Option[$typeid_t] owner <- None, AnnotationFormat format <- AnnotationFormat::Value) -> Result[TypeRef, TypingError];
    # Resolves arg against the module's declaration table, extra_names and type_params; unresolved + format == Value -> ERR_TYPE_UNRESOLVED_FORWARD_REF
}

$fn:"AnnotationFormat::try_from"(i32 v) -> Result[AnnotationFormat, TypingError];      # 0, 5.. -> ERR_TYPE_INVALID_FORMAT
```

## 3.2 `$AnnotationEvalFSM` State Machine (`$stmac`)

The thunk evaluator behind `Value`/`ForwardRef` resolution is modelled as an FSM; each state is its own `$struct` (`E4001`):

```vetra
$struct: $state_deferred           { $id: 0; $name: "ANNOT_DEFERRED";    $var: thunk_ptr: $tny-ptr; $var: owner_id: uint64; }
$struct: $state_resolving          { $id: 1; $name: "ANNOT_RESOLVING";   $var: format: AnnotationFormat; $var: depth: uint16; }
$struct: $state_materialized       { $id: 2; $name: "ANNOT_MATERIALIZED"; $var: cached_map: $dict[str, TypeRef]; }
$struct: $state_unresolved_forward { $id: 3; $name: "ANNOT_UNRESOLVED_FORWARD"; $var: missing_symbol: str; $var: ref_obj: ForwardRef; }
$struct: $state_eval_failed        { $id: 4; $name: "ANNOT_EVAL_FAILED"; $var: err_code: uint32; $var: reason: str; }

$stmac: ($name <- "annotation_eval_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_deferred;

    $transition: ($from <- &$state_deferred, $to <- &$state_resolving, $guard <- (evaluate_requested == true)) {
        $current_state <- &$state_resolving;
    }
    $transition: ($from <- &$state_resolving, $to <- &$state_materialized, $guard <- (all_names_resolved == true)) {
        $current_state <- &$state_materialized;
    }
    $transition: ($from <- &$state_resolving, $to <- &$state_unresolved_forward, $guard <- (missing_name == true)) {
        $current_state <- &$state_unresolved_forward;
    }
    $transition: ($from <- &$state_resolving, $to <- &$state_eval_failed, $guard <- (cycle_or_depth_exceeded == true)) {
        $current_state <- &$state_eval_failed;
    }
    $transition: ($from <- &$state_unresolved_forward, $to <- &$state_resolving, $guard <- (symbol_became_visible == true)) {
        $current_state <- &$state_resolving;
    }
}
```
The depth bound is 64 nested alias expansions (`ERR_TYPE_CYCLIC_ALIAS` beyond it, which is also how `type A = List[A]` without indirection is rejected).

## 3.3 Core `$std::annotations` Functions

- **`$fn:"get_annotations"[T](AnnotationFormat format <- AnnotationFormat::Value) -> Result[$dict[str, TypeRef], TypingError] $comptime`**: the annotations of a `$fn` (parameters and `return`), `$cls`, `$struct`, `$enum`, `$trait` or module, in declaration order. A fresh dictionary per call (no shared mutable state; Python 3.14 returns a fresh dict too). `eval_str`-style evaluation of string annotations is `format <- Value` on a `ForwardRef` produced by `String` format.
- **`$fn:"call_annotate_function"(AnnotateThunk annotate, AnnotationFormat format, Option[$typeid_t] owner <- None) -> Result[$dict[str, TypeRef], TypingError] $comptime`**: invokes a generated `$annotate` thunk in `Value`, `ForwardRef`, or `String` mode (`ValueWithFakeGlobals` is compiler-internal and rejected with `ERR_TYPE_INVALID_FORMAT` from user code).
- **`$fn:"call_evaluate_function"(EvaluateThunk evaluate, AnnotationFormat format, Option[$typeid_t] owner <- None) -> Result[TypeRef, TypingError] $comptime`**: evaluates a single deferred default/type-alias expression.
- **`$fn:"get_annotate_from_class_namespace"(&ClassNamespace ns) -> Option[AnnotateThunk] $comptime`**: extracts the `$annotate` thunk of a declaration under construction (used by `$@derive` and `$template` expanders instead of metaclass hooks).
- **`$fn:"type_repr"(&TypeRef t) -> str $comptime`**: canonical formatting for types, unions, generic applications and `ForwardRef`s: `$list[i64]`, `Option[Node[T]]`, `Fn(i32) -> str`.

---

# 4. `$std::typing` — TYPE VOCABULARY, GENERIC PARAMETERS & PROTOCOLS

## 4.1 Type Parameters & Variadic Generics

Python's `TypeVar` family are first-class *objects* used to declare generic parameters. Vetra declares generic parameters in the declaration header (`[T]`, `[T: Bound]`, `[N: usize]`, `[Args...]`) and monomorphizes at compile time, so the library types below are `$comptime` descriptors for macro/derive authors and for source parity, not runtime values.

| Python | Vetra declaration form | Library descriptor (`$comptime`) |
| :--- | :--- | :--- |
| `TypeVar("T")` | `[T]` | `TypeParam { name, bounds, default, variance }` |
| `TypeVar("T", bound=B)` | `[T: B]` | `TypeParam.bounds = [B]` |
| `TypeVar("T", A, B)` (constrained) | `[T: A + B]` is *intersection*; a closed *choice* is an `$enum`/sum type or `$spec` overloads | `TypeParam.constraints` (choice) rejected in declarations: use `$spec` |
| `covariant=`, `contravariant=`, `infer_variance=` | variance is **inferred from use** (read-only positions covariant, `Fn` arguments contravariant, `&mut`/interior-mutable invariant); explicit `PhantomData[...]` markers override ([`std-generics-and-templates-library.md`](std-generics-and-templates-library.md)) | `TypeParam.variance: Variance` |
| `default=` | `[T <- i32]` (default type argument) | `TypeParam.default` |
| `ParamSpec("P")` | `[F: Fn(...)]` generic over a function signature; `Fn(Args...) -> R` | `ParamSpecDesc { args, kwargs }` |
| `TypeVarTuple("Ts")`, `Unpack[Ts]`, `*Ts` | variadic pack `[Ts...]`, expansion `Ts...` | `PackDesc { len }` |
| `Concatenate[A, P]` | `Fn(A, Args...) -> R` (prefix + pack) | n/a (syntactic) |

```vetra
$enum: Variance : u8 { Covariant = 0, Contravariant = 1, Invariant = 2, Bivariant = 3 }
$struct: TypeParam { str name; $list[TypeRef] bounds; Option[TypeRef] default; Variance variance; }
$fn:"type_params_of"[T]() -> $list[TypeParam] $comptime;
```

## 4.2 Special Forms, Qualifiers & Type Narrowing

| Category | Symbols Exported in `$std::typing` | Vetra counterpart |
| :--- | :--- | :--- |
| **Top / Bottom / Unions** | `Any`, `Union`, `Optional`, `Never`, `NoReturn`, `Self`, `Literal`, `LiteralString` | `any`; closed sum = `$enum` / `Variant[A, B]`; `Option[T]`; `!` / `$never`; `Self`; `Literal[...]`: no literal types, use `$enum` or const generic `[N: usize]` (PENDING `R2-C4-08`); `LiteralString` = `$const str` |
| **Qualifiers & Metadata** | `Annotated[T, ...meta]`, `Final[T]`, `ClassVar[T]`, `Required[T]`, `NotRequired[T]`, `ReadOnly[T]` | `Annotated[T, @attr...]` attaches attributes visible to `$@derive`; `Final` = `$const`/immutable binding; `ClassVar` = `$static` member; `Required`/`NotRequired` = field vs `Option[T]` field; `ReadOnly` = field without `&mut` access |
| **Type Aliases** | `TypeAlias`, `TypeAliasType(name, value, type_params=())` | `$type Name[T] = ...;` (recursive aliases allowed through an indirection: `$type Json = $enum...`) |
| **Narrowing Predicates** | `TypeGuard[T]`, `TypeIs[T]` | marker return types of a `bool`-returning `$fn`; the checker narrows the argument in the true branch (`TypeGuard`) or both branches (`TypeIs`); PENDING `R2-C4-09` (no narrowing convention exists beyond `$match`) |
| **Callable & Tuple** | `Callable[[Arg1, Arg2], Ret]`, `Callable[Concatenate[A, P], Ret]`, `Tuple[T1, T2]`, `Tuple[T, ...]` | `Fn(A1, A2) -> R`, `$tuple`, `$list[T]` / `$arr[T, N]` for homogeneous |
| **Generic Aliases** | `List`, `Dict`, `Set`, `FrozenSet`, `Deque`, `DefaultDict`, `OrderedDict`, `Counter`, `ChainMap`, `Type`, `Sequence`, `MutableSequence`, `Mapping`, `MutableMapping`, `AbstractSet`, `MutableSet`, `Iterable`, `Iterator`, `Reversible`, `Generator`, `AsyncIterable`, `AsyncIterator`, `AsyncGenerator`, `Awaitable`, `Coroutine`, `Collection`, `Container`, `Hashable`, `Sized`, `ContextManager`, `AsyncContextManager`, `SupportsInt`, `SupportsFloat`, `SupportsComplex`, `SupportsBytes`, `SupportsIndex`, `SupportsAbs`, `SupportsRound` | `$list`, `$dict`, `$set`, frozen/deque/default/ordered/counter/chain variants of [`std-collections-library.md`](std-collections-library.md); ABC traits of [`std-collections-abc-library.md`](std-collections-abc-library.md); `Supports*` are `$trait`s in [`std-concepts-and-traits-library.md`](std-concepts-and-traits-library.md) (`Into[i64]`, `Into[f64]`, ...) |
| **I/O & Regex Protocols** | `IO[AnyStr]`, `TextIO`, `BinaryIO`, `Pattern[AnyStr]`, `Match[AnyStr]`, `AnyStr` | `Reader`/`Writer` traits ([`std-io-library.md`](std-io-library.md)); `Regex`/`Captures` ([`std-regex-library.md`](std-regex-library.md)); `AnyStr` = `[S: StringLike]` |
| **Compile-Time Flag** | `TYPE_CHECKING: bool` | `$const bool TYPE_CHECKING`: `true` during the `$comptime` type-check/macro pass, folded to `false` in code generation (so `if TYPE_CHECKING { $import ... }` imports exist only for the checker) |

## 4.3 Structural Protocols, `TypedDict`, `NamedTuple`, `NewType`

- **`Generic[T...]`**: marker accepted for source parity; a type is generic by its `[T...]` header. `generic_args_of[T]()` returns the applied arguments at compile time.
- **`Protocol` & `@runtime_checkable`**: structural subtyping is `$requires`-based conformance ([`std-concepts-and-traits-library.md`](std-concepts-and-traits-library.md)): a `Protocol` is a `$trait` whose conformance is *checked structurally* at each use (`[T: SupportsClose]` compiles if `T` has the required methods, no `$impl` needed; PENDING `R2-C4-07` for the `@structural` marker). `@runtime_checkable` additionally emits a `TypeInfo`-based method-presence test for the `$dyn`/`any` path: `is_instance_dyn[P](&any x) -> bool` checks *presence* of the protocol's methods (not full signatures); calling it on a non-checkable protocol is `ERR_TYPE_PROTOCOL_NOT_CHECKABLE`.
- **`TypedDict(typename, fields, total=true, closed=false)`**: Vetra's records are `$struct`s; `TypedDict` is the **validation view** over a dynamic `$dict[str, any]`: `$@derive(TypedDictView)` on a `$struct` generates `validate(&$dict[str, any]) -> Result[Self, TypingError]` (`ERR_TYPE_MISSING_KEY`, `ERR_TYPE_EXTRA_KEY` when `closed`, `ERR_TYPE_TYPE_MISMATCH` for a field of the wrong type) and the reverse `to_dict()`. Metadata queries (`required_keys`, `optional_keys`, `readonly_keys`, `total`) are `$comptime` constants.
- **`NamedTuple(typename, fields)`**: a `$struct` with positional construction and tuple conversion (`$@derive(NamedTuple)`: `to_tuple()`, `from_tuple()`, `fields()`, `_replace`-style `with(field <- value)`); bridges [`std-collections-library.md`](std-collections-library.md) `namedtuple`.
- **`NewType(name, tp)`**: `$newtype Name = T;` (declaration spelling inferred from the `$type` / `$newtype` keyword pair of the datatypes doc; **PENDING CONVENTION (R2-C4-10)**: the conventions name the keywords but give no declaration grammar), a zero-overhead nominal wrapper: same layout as `T`, distinct to the type checker, free conversion functions `Name::from(t)` / `.into_inner()`; erased entirely in code generation.

## 4.4 Decorators, Type Assertions & Introspection Helpers

- **Decorators**: `@overload`, `@final`, `@override`, `@no_type_check`, `@no_type_check_decorator`, `@dataclass_transform(eq_default=true, order_default=false, kw_only_default=false, frozen_default=false, field_specifiers=())`.
  - `@override` on a method that overrides nothing is a compile error (`ERR_TYPE_OVERRIDE_NOTHING`); `@final` on a class prevents inheritance and on a method prevents override (`ERR_TYPE_FINAL_VIOLATION`).
  - `@overload` is for source parity with Python: Vetra has no same-name overloading ([`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) §3.4: use generics, traits, or versioned `$overload <- "x.y.z"`); `get_overloads(f)` returns the `$overload` versions of `f` at compile time and `clear_overloads()` is a no-op.
  - `@dataclass_transform` marks a `$dec`/`$@derive` implementation as dataclass-like so the checker synthesizes the `init` signature for classes it decorates (parameters as in the Python signature).
- **Type Check & Introspection Functions** (all `$comptime`, erased in `release` unless noted): `cast[T](v) -> T` (no-op at run time, type-level assertion; **unchecked**: a wrong cast is a logic error, use `dyn_cast[T]` for a checked downcast), `assert_type[T](v)` (static equality of the inferred type with `T`: `ERR_TYPE_ASSERT_TYPE_MISMATCH`), `assert_never(arg: Never) -> !` (exhaustiveness proof; if reached at run time it `$panic`s with `ERR_TYPE_UNREACHABLE`), `reveal_type(expr)` (compiler note printing the inferred type), `get_type_hints[T]()`, `get_origin[T]()`, `get_args[T]()`, `is_typeddict[T]()`, `is_protocol[T]()`, `get_protocol_members[T]()`.

## 4.5 Type predicates and narrowing results

`TypeGuard[T]` / `TypeIs[T]` annotate a `bool`-returning function so that after `$if (is_str(v)) { ... }` the argument is known to be `T` in the branch. `TypeIs[T]` requires `T` to be a subtype of the parameter's declared type and narrows both branches (`v: A | B`, `TypeIs[A]` gives `B` in `else`); `TypeGuard[T]` narrows only the true branch and permits an unrelated `T`. The predicate must take at least one positional parameter; the narrowed parameter is the first (`ERR_TYPE_BAD_GUARD_SIGNATURE` otherwise). Runtime cost is zero: narrowing is a checker fact.

## 4.6 `typing` -> Vetra mapping (what to write)

| `typing` / Python 3.13 | Write in Vetra |
| :--- | :--- |
| `x: int` | `i64 x` / `$var: i64 x` |
| `Optional[int]` | `Option[i64]` |
| `Union[str, int]` | `$enum: StrOrInt { S(str), I(i64) }` or `Variant[str, i64]` |
| `list[int]`, `dict[str, int]` | `$list[i64]`, `$dict[str, i64]` |
| `Callable[[int], str]` | `Fn(i64) -> str` |
| `Iterator[int]`, `Generator[int, None, None]` | `$iter[i64]` |
| `Awaitable[int]`, `Coroutine[...]` | `$handle[i64]` |
| `type[T]` | `$typeid_t` / `[T]` generic parameter |
| `Self` | `Self` |
| `Literal["a", "b"]` | `$enum: Mode { A, B }` |
| `TypedDict` | `$struct` + `$@derive(TypedDictView)` |
| `Protocol` | `$trait` + structural `$requires` |
| `NewType("UserId", int)` | `$newtype UserId = i64;` |
| `Final` | `$const` |
| `ClassVar` | `$static` |
| `cast(T, x)` | `cast[T](x)` (unchecked) or `dyn_cast[T](&x)` (checked) |
| `isinstance(x, T)` | `is_instance_dyn[T](&x)` (`$dyn`/`$rtti`) or `$match` on an `$enum` |
| `TYPE_CHECKING` | `TYPE_CHECKING` const |

---

# 5. `$std::types` — TYPE DESCRIPTORS, NAMESPACES & READ-ONLY VIEWS

- **`SimpleNamespace(**kwargs)`**: a mutable attribute bag backed by an ordered `$dict[str, any]` in `$vmem.$tier2_dram`, with structural equality and `repr()`. It exists for dynamic-config glue; typed code should use a `$struct`. Attribute access is by name through `get(name)`/`set(name, value)` (no `.name` sugar, no runtime reflection).
- **`MappingProxyType(mapping)`**: read-only dynamic view over a mapping: it exposes only read-only methods (`get`, `contains`, `iter`, `len`, `keys`, `values`, `items`, `copy`), so mutation is a **compile error** for typed code; on the `$any` path a mutating call fails with `ERR_TYPE_READONLY_VIOLATION`. It still reflects later mutations made through the original mutable owner (a *live view*, the owner is borrowed shared while the proxy lives, which the borrow checker enforces).
- **`GenericAlias(origin, args)`**: `$comptime` descriptor of an applied generic (`$list[i64]`, `$dict[str, f64]`) with `.origin`, `.args`, `.parameters`, `.unpacked`; the runtime mirror exists only with `$rtti`.
- **`UnionType`**: descriptor of a closed sum (`$enum` variants / `Variant[A, B]`) with `.args`; there is no anonymous structural union at run time.
- **Singleton & VM Runtime Types**: `NoneType` (the type of `None`/unit `()`), `EllipsisType` (range-rest marker `..`), `NotImplementedType` (not provided: operators return `Option`/`Result` instead of a sentinel), `CellType` (closure capture cell: compile-time only), `CodeType`, `FrameType`, `TracebackType` (debug-info descriptors, available with debug info; `TracebackType` is the `Backtrace` of the errors library), `FunctionType`, `MethodType`, `ModuleType` (all `$comptime` descriptors of the corresponding declarations).
- **Dynamic Class Construction**: `new_class(name, bases=(), kwds=$none, exec_body=$none)`, `prepare_class(name, bases=(), kwds=$none)`, `resolve_bases(bases)`, `get_original_bases(cls)`. Vetra classes are created by declaration; the dynamic helpers are `$comptime $template` entry points that synthesize a `$cls` (fields, methods, bases) at compile time and **cannot** run in a deployed binary (no code generation at run time; JIT-style synthesis is a toolchain function, not a library one). `resolve_bases` applies `__mro_entries__`-style rewriting for `Generic[...]`-parametrized bases (`$comptime`); `get_original_bases` returns the bases as written.

---

# 6. ERRORS: `TypingError` AND COMPILE-TIME DIAGNOSTICS

Most of the 24 legacy ordinals were *compile-time* diagnostics (Python raises `TypeError` at definition time only for a few). Per error doc §8.9 a symbolic ordinal is a name, not a number; compile diagnostics keep symbolic names and use the type-system band `E1000`-range where the registry has a slot, otherwise they await a numeric slot (`R2-C4-06`). **Run-time-observable** failures (the `$comptime` evaluator's `Result` returns and the dynamic validation helpers) are the registered enum `TypingError`:

```vetra
@error_band("E14040..E14059")
$enum: TypingError : u16 {
    ERR_TYPE_UNRESOLVED_FORWARD_REF   = 14040,   # legacy ERR_TYPE_001
    ERR_TYPE_CYCLIC_ALIAS             = 14041,   # legacy ERR_TYPE_002 (runtime/comptime evaluator form)
    ERR_TYPE_MISSING_KEY              = 14042,   # legacy ERR_TYPE_007 (TypedDictView.validate: required key absent)
    ERR_TYPE_EXTRA_KEY                = 14043,   # legacy ERR_TYPE_007 (closed view with unexpected key)
    ERR_TYPE_READONLY_VIOLATION       = 14044,   # legacy ERR_TYPE_018 ($any path mutation of MappingProxyType / ReadOnly field)
    ERR_TYPE_PROTOCOL_NOT_CHECKABLE   = 14045,   # legacy ERR_TYPE_009
    ERR_TYPE_UNREACHABLE              = 14046,   # legacy ERR_TYPE_014 (assert_never reached at run time)
    ERR_TYPE_UNKNOWN_FEATURE          = 14047,   # legacy ERR_TYPE_016
    ERR_TYPE_INVALID_FORMAT           = 14048,   # legacy ERR_TYPE_024
    ERR_TYPE_TYPE_MISMATCH            = 14049    # TypedDictView.validate / SimpleNamespace typed get: value of wrong type
}
```

| Legacy | Variant / diagnostic | Severity |
| :--- | :--- | :--- |
| `ERR_TYPE_001` | `TypingError::ERR_TYPE_UNRESOLVED_FORWARD_REF` | `$comptime` Result / compile error for `Value` format |
| `ERR_TYPE_002` | `TypingError::ERR_TYPE_CYCLIC_ALIAS` | `$comptime` Result / compile error |
| `ERR_TYPE_003` | compile diagnostic `ERR_TYPE_PARAMSPEC_PLACEMENT` (symbolic) | compile error |
| `ERR_TYPE_004` | compile diagnostic `ERR_TYPE_FINAL_VIOLATION` (symbolic) | compile error |
| `ERR_TYPE_005` | compile diagnostic `ERR_TYPE_OVERRIDE_NOTHING` (symbolic) | compile error |
| `ERR_TYPE_006` | compile diagnostic `ERR_TYPE_FINAL_REASSIGNED` (symbolic; the assign-to-immutable `E0xxx` borrow diagnostics apply) | compile error |
| `ERR_TYPE_007` | `TypingError::ERR_TYPE_MISSING_KEY` / `ERR_TYPE_EXTRA_KEY` | `Result` |
| `ERR_TYPE_008` | compile diagnostic `ERR_TYPE_READONLY_FIELD_WRITE` (symbolic) | compile error |
| `ERR_TYPE_009` | `TypingError::ERR_TYPE_PROTOCOL_NOT_CHECKABLE` | `Result` (dynamic path) |
| `ERR_TYPE_010` | unsatisfied trait bound, `E1000`-range (not a library code) | compile error |
| `ERR_TYPE_011` | compile diagnostic `ERR_TYPE_UNPACK_PLACEMENT` (symbolic) | compile error |
| `ERR_TYPE_012` | compile diagnostic `ERR_TYPE_ASSERT_TYPE_MISMATCH` (symbolic) | compile error |
| `ERR_TYPE_014` | `TypingError::ERR_TYPE_UNREACHABLE` (also `$panic` payload) / static non-exhaustive `$match` `E1000`-range | `$panic` or compile error |
| `ERR_TYPE_016` | `TypingError::ERR_TYPE_UNKNOWN_FEATURE` | `$comptime` Result |
| `ERR_TYPE_018` | `TypingError::ERR_TYPE_READONLY_VIOLATION` (compile error for typed code) | `Result` / compile error |
| `ERR_TYPE_020` | compile diagnostic `ERR_TYPE_OVERLOAD_NO_IMPL` (symbolic) | compile error |
| `ERR_TYPE_022` | compile diagnostic `ERR_TYPE_BAD_GUARD_SIGNATURE` (symbolic) | compile error |
| `ERR_TYPE_024` | `TypingError::ERR_TYPE_INVALID_FORMAT` | `Result` |

> **PENDING CONVENTION (R2-C4-06)**: the symbolic compile diagnostics above (`ERR_TYPE_PARAMSPEC_PLACEMENT`, `ERR_TYPE_FINAL_VIOLATION`, `ERR_TYPE_OVERRIDE_NOTHING`, `ERR_TYPE_FINAL_REASSIGNED`, `ERR_TYPE_READONLY_FIELD_WRITE`, `ERR_TYPE_UNPACK_PLACEMENT`, `ERR_TYPE_ASSERT_TYPE_MISMATCH`, `ERR_TYPE_OVERLOAD_NO_IMPL`, `ERR_TYPE_BAD_GUARD_SIGNATURE`) need a compile-time sub-slot in the `E1000`-range type-system band; proposal: allocate nine consecutive numbers after the last assigned type-system code and register them under owner `std-typing`.

---

# 7. FULL `$export` SURFACE

```vetra
$export: {
    $fn: {
        # $std::future
        enable_future_feature, vetra_version, edition, is_enabled,
        # $std::annotations
        get_annotations, call_annotate_function, call_evaluate_function,
        get_annotate_from_class_namespace, type_repr,
        # $std::typing
        overload, get_overloads, clear_overloads, final, override, no_type_check, no_type_check_decorator,
        dataclass_transform, cast, assert_type, assert_never, reveal_type, get_type_hints,
        get_origin, get_args, is_typeddict, is_protocol, get_protocol_members, type_params_of,
        runtime_checkable, is_instance_dyn,
        # $std::types
        new_class, prepare_class, resolve_bases, get_original_bases
    };
    $obj: {
        # $std::typing special forms and aliases
        TypeVar, ParamSpec, ParamSpecArgs, ParamSpecKwargs, TypeVarTuple, Unpack, Concatenate,
        Any, Union, Optional, Literal, LiteralString, Annotated, Final, ClassVar, Self, Never, NoReturn,
        TypeAlias, TypeAliasType, TypeGuard, TypeIs, Required, NotRequired, ReadOnly,
        Callable, Tuple, Generic, Protocol, TypedDict, NamedTuple, NewType,
        List, Dict, Set, FrozenSet, Deque, DefaultDict, OrderedDict, Counter, ChainMap, Type,
        Sequence, MutableSequence, Mapping, MutableMapping, AbstractSet, MutableSet,
        Iterable, Iterator, Reversible, Generator, AsyncIterable, AsyncIterator, AsyncGenerator,
        Awaitable, Coroutine, Collection, Container, Hashable, Sized,
        ContextManager, AsyncContextManager, IO, TextIO, BinaryIO, Pattern, Match, AnyStr,
        SupportsInt, SupportsFloat, SupportsComplex, SupportsBytes, SupportsIndex, SupportsAbs, SupportsRound,
        # $std::future / annotations / types
        FutureFeature, ForwardRef, TypeRef, TypeParam,
        SimpleNamespace, MappingProxyType, GenericAlias, UnionType,
        CellType, CodeType, FrameType, TracebackType, FunctionType, MethodType, ModuleType,
        NoneType, EllipsisType, NotImplementedType
    };
    $struct: {
        VersionInfo,
        $state_deferred, $state_resolving, $state_materialized, $state_unresolved_forward, $state_eval_failed
    };
    $enum: { AnnotationFormat, Variance, TypingError };
    $const: {
        TYPE_CHECKING, all_feature_names,
        nested_scopes, generators, division, absolute_import, with_statement,
        print_function, unicode_literals, generator_stop, annotations, deferred_annotations
    };
    $stmac: { annotation_eval_fsm }
}
```

---

# 8. WORKED EXAMPLES

## 8.1 Using the edition API and reading annotations at compile time
```vetra
$import: { $std::future; $std::annotations; $std::typing; $std::types; }

$cls: Node[T] {
    $var: value: T;
    $var: next: Option[Node[T]];                    # self-reference needs no forward-declaration trick
}

$const: u64 FEATURES <- $std::future::enable_future_feature(&$std::future::deferred_annotations).unwrap();   # $comptime
$const: $dict[str, TypeRef] NODE_HINTS <- $std::annotations::get_annotations[Node[i32]](AnnotationFormat::Value).unwrap();
$static_assert(NODE_HINTS.len() == 2u, "value and next");
$static_assert($std::annotations::type_repr(&NODE_HINTS["next"]) == "Option[Node[i32]]", "resolved form");
```

## 8.2 A `$@derive`-style helper using `ForwardRef` format
```vetra
at $env:$path::$default <- "std.typing" get { "get_annotations", "AnnotationFormat", "ForwardRef", "TypingError" }

# During macro expansion some names are not yet visible: ask for ForwardRef placeholders instead of failing.
$fn:"describe_fields"[T]() -> Result[$list[str], TypingError] $comptime {
    $var: $dict[str, TypeRef] hints <- get_annotations[T](AnnotationFormat::ForwardRef)?;
    $var: $list[str] out <- [];
    for ((name, ty) in hints.iter()) { out.push("{name}: {type_repr(ty)}"); }
    $ret Ok(out);
}
```

## 8.3 Validating dynamic data through a TypedDict view and `NewType`
```vetra
at $env:$path::$default <- "std.typing" get { "TypedDict", "NewType", "TypingError" }

$newtype UserId = i64;

$@ derive(TypedDictView)
$struct: UserRecord {
    UserId id;
    str name;
    Option[str] email;                              # NotRequired[str]
}

$fn:"load_user"(&$dict[str, any] raw) -> Result[UserRecord, TypingError] {
    $ret UserRecord::validate(raw);                 # ERR_TYPE_MISSING_KEY / ERR_TYPE_TYPE_MISMATCH / (closed) ERR_TYPE_EXTRA_KEY
}
```

## 8.4 Structural protocol and type narrowing
```vetra
at $env:$path::$default <- "std.typing" get { "Protocol", "runtime_checkable", "TypeIs" }

$@ runtime_checkable
$trait: Closeable { $fn:"close"() -> void; }          # structural: any type with `close` conforms

$fn:"close_all"[T: Closeable](&mut $list[T] xs) -> void { for (x in xs.iter_mut()) { x.close(); } }

$fn:"is_str"(Variant[str, i64] val) -> TypeIs[str] { $ret val.is::<str>(); }

$fn:"describe"(Variant[str, i64] v) -> str {
    if (is_str(v)) { $ret v.as_str(); }               # v narrowed to str here
    $ret "int {v.as_i64()}";                          # and to i64 here (TypeIs narrows both branches)
}
```

---

# 9. EXTENDED API REFERENCE: SIGNATURES, EDGE CASES, SAFETY & PARITY

## 9.1 Core Introspection & Dynamic Class Signatures

```vetra
$fn:"get_type_hints"[T](bool include_extras <- false) -> Result[$dict[str, TypeRef], TypingError] $comptime;
$fn:"get_origin"[T]() -> Option[TypeRef] $comptime;                      # $list[i64] -> Some($list); i64 -> None
$fn:"get_args"[T]() -> $list[TypeRef] $comptime;
$fn:"cast"[T](any val) -> T;                                             # no run-time effect; unchecked
$fn:"assert_type"[T](T val) -> T $comptime;                              # static-only check; erased in release codegen
$fn:"assert_never"(Never arg) -> !;                                      # exhaustiveness check; $panic if reached at runtime
$fn:"reveal_type"[T](T obj) -> T $comptime;                              # emits compiler note with inferred type
$fn:"new_class"(str name, $list[TypeRef] bases <- [], Option[$dict[str, any]] kwds <- None, Option[$template_fn] exec_body <- None) -> Result[TypeRef, TypingError] $comptime;
$fn:"resolve_bases"($list[TypeRef] bases) -> $list[TypeRef] $comptime;
$fn:"is_instance_dyn"[P](&any x) -> Result[bool, TypingError];           # runtime_checkable protocols only; method presence
```

## 9.2 Edge Cases & Behavioral Invariants

- **`TypeGuard[T]` vs `TypeIs[T]`**: `TypeGuard[T]` narrows only the `true` branch of an `if` statement and does not require `T` to be a subtype of the input type. `TypeIs[T]` (PEP 742 parity) requires `T <: InputType` and narrows **both** the `true` branch (to `T`) and the `false` branch (to `InputType \ T`).
- **Cyclic types & `AnnotationFormat::ForwardRef`**: self-referential and mutually recursive classes (`Node.next: Option[Node[T]]`) need no deferral in Vetra; `AnnotationFormat::Value` fails with `ERR_TYPE_UNRESOLVED_FORWARD_REF` only for a name that is not declared anywhere in the module graph, whereas `AnnotationFormat::ForwardRef` synthesizes a `ForwardRef` placeholder (used while a macro expands before a declaration exists).
- **`MappingProxyType` live view**: `MappingProxyType(m)` is read-only (mutation is a compile error; `ERR_TYPE_READONLY_VIOLATION` on the dynamic path), but still reflects subsequent mutations made through the original mutable `m` (the original owner is `&mut`-borrowed *only outside* the proxy's lifetime: while the proxy is alive the owner is frozen by the borrow checker, so the "live" view is observed only across re-borrows).
- **`NewType` vs `$type` alias**: `$newtype UserId = i64;` is erased to `i64` at run time (zero wrapper bytes) while remaining nominally distinct during `$comptime` type-checking; a `$type Id = i64;` alias is *not* distinct. Recursive aliases are supported through indirection (`$type Json = $enum { Null, Bool(bool), Num(f64), Str(str), Arr($list[Json]), Obj($dict[str, Json]) }`).
- **`@runtime_checkable` `Protocol` scope**: runtime `is_instance_dyn[P](&x)` verifies method *presence* (by name and arity via the `$rtti` method table), not full parameter/return type signatures; full signature checking occurs at `$comptime`.
- **`cast` is not `dyn_cast`**: `cast[T](v)` performs no run-time test; a mismatching `cast` through `any` is undefined at the logic level (but memory-safe because `any` carries its `TypeInfo`; a wrong `cast` from `any` is detected on use and `$panic`s with a `BadCast` payload in debug).
- **`TYPE_CHECKING` imports**: `if TYPE_CHECKING { $import: { heavy::Types; } }` imports are resolved by the checker but removed before code generation, so they create no dependency edge in the built artifact (identical to Python's circular-import idiom).
- **`all_feature_names` is the registry**, not a hard-coded list: tooling must call it rather than copy the table of Section 2.2.

## 9.3 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `$comptime` descriptors (`TypeRef`, `GenericAlias`, `UnionType`, `TypeParam`) are immutable (`Send + Sync`) and exist only in the compiler. `$rtti` mirror tables are read-only `.rodata`. `SimpleNamespace` is `Send`, not `Sync` (interior mutation requires `&mut`); `MappingProxyType` is `Sync` when its target is `Sync`.
- **Zero-cost erasure**: `TYPE_CHECKING` is folded to `false` in code generation, `cast()` / `assert_type()` / `reveal_type()` emit 0 instructions in `release` profile.
- **Ownership**: `SimpleNamespace` owns its values; `MappingProxyType` borrows its target; `TypeRef` values are interned and `Copy`.

| Feature | C++ | Python 3.14 | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Feature flags | `-std=c++20` | `__future__` | `#![feature(...)]` / editions | `--enable-preview` | `$std::future` + `$edition` |
| Deferred annotations | – | `annotationlib` (PEP 649/749) | – | – | `$std::annotations` (compile-time) |
| Structural protocols | C++20 `concept` | `typing.Protocol` | `trait` | `interface` | `Protocol`, `$trait` + `$requires` |
| Type narrowing | `if constexpr` | `TypeGuard` / `TypeIs` | `match` / `if let` | `instanceof` pattern | `TypeGuard[T]`, `TypeIs[T]`, `$match` |
| Generic parameters | templates | `TypeVar`/`ParamSpec`/`TypeVarTuple` | generics, const generics | generics (erased) | `[T]`, `[N: usize]`, `[Ts...]` (monomorphized) |
| Newtypes | strong typedef libs | `NewType` | tuple struct | value classes (Valhalla) | `$newtype` |
| Record validation | – | `TypedDict` | `serde` + `struct` | records / Bean Validation | `$@derive(TypedDictView)` |
| Read-only map view | `std::span` / const ref | `types.MappingProxyType` | `&HashMap` | `Collections.unmodifiableMap` | `MappingProxyType` |
| Runtime type queries | `typeid` (RTTI) | `isinstance`, `type()` | `Any::type_id` | `getClass()`, `instanceof` | `$typeid`, `dyn_cast[T]`, `is_instance_dyn` (`$rtti`) |

> **PENDING CONVENTION (R2-C4-07)**: structural conformance of a `Protocol` (a `$trait` satisfied by any type with matching methods, `@structural` marker) is proposed; conventions define only nominal `$trait`/`$impl` plus `$requires`.

> **PENDING CONVENTION (R2-C4-08)**: `Literal[...]` types have no convention (mapped to `$enum` / const generics).

> **PENDING CONVENTION (R2-C4-09)**: flow-sensitive narrowing through `TypeGuard[T]` / `TypeIs[T]` marker return types is proposed; only `$match` exhaustiveness is defined.

> **PENDING CONVENTION (R2-C4-10)**: the declaration grammar of `$type` aliases and `$newtype` wrappers is not defined in the conventions (keywords only); `$type Name[T] = ...;` and `$newtype Name = T;` are used.

Not provided (with reason): `Literal[...]` types (use `$enum` or const generics; `R2-C4-08`), `NotImplementedType` sentinel (operators return `Option`/`Result`), eager annotation evaluation (`eval_str` on live objects: no run-time reflection), `CodeType`/`FrameType` introspection of running frames outside debug builds, run-time `new_class` in deployed binaries.

---

# 10. TESTS & BENCHMARKS

- **Static + runtime parity**: run `vetra check` to verify `assert_type`, `assert_never`, `$const`/`Final`, read-only fields, `@override` and `@final` diagnostics (the symbolic `ERR_TYPE_*` compile diagnostics of Section 6) with expected-diagnostic fixtures in `vetra`-fenced `[HARD ERROR ...]` blocks; run `$comptime` tests for `get_annotations(.., ForwardRef)` on mutually recursive classes.
- **Round trips**: `UserRecord::validate(to_dict(x)) == Ok(x)` for derived `TypedDictView` types with random field values; closed-view rejection of extra keys.
- **Compile-time cost**: `get_annotations` on a type with 1000 fields must not exceed `O(n)` evaluator steps; tracked by the compile-time-budget benchmark of the compilation engine.

```vetra
at $env:$path::$default <- "std.typing" get { "Protocol", "runtime_checkable", "TypeIs", "get_annotations", "AnnotationFormat", "enable_future_feature", "TypingError", "MappingProxyType", "SimpleNamespace" }

$@ runtime_checkable
$trait: Closeable { $fn:"close"() -> void; }

$fn:"is_str"(Variant[str, i64] val) -> TypeIs[str] {
    $ret val.is::<str>();
}

$test: "unknown_feature_is_rejected" {
    $var: FutureFeature f <- FutureFeature { name: "teleport", optional: VersionInfo { major: 9u, minor: 0u, patch: 0u, pre: "", build: "" }, mandatory: None, compiler_flag: 63u };
    $assert(enable_future_feature(&f) == Err(TypingError::ERR_TYPE_UNKNOWN_FEATURE));
}

$test: "annotation_format_try_from_rejects_out_of_range" {
    $assert(AnnotationFormat::try_from(0) == Err(TypingError::ERR_TYPE_INVALID_FORMAT));
    $assert(AnnotationFormat::try_from(3) == Ok(AnnotationFormat::ForwardRef));
    $assert(AnnotationFormat::try_from(9) == Err(TypingError::ERR_TYPE_INVALID_FORMAT));
}

$test: "mapping_proxy_reflects_owner_after_reborrow" {
    $var: $dict[str, i64] d <- {"version": 1};
    { $var: MappingProxyType[str, i64] ro <- MappingProxyType::new(&d); $assert(ro.get("version") == Some(&1)); }
    d.insert("version", 2);
    { $var: MappingProxyType[str, i64] ro2 <- MappingProxyType::new(&d); $assert(ro2.get("version") == Some(&2)); }
}

$test: "simple_namespace_equality_is_structural" {
    $var: SimpleNamespace a <- SimpleNamespace::new(); a.set("host", "127.0.0.1"); a.set("port", 8080);
    $var: SimpleNamespace b <- SimpleNamespace::new(); b.set("host", "127.0.0.1"); b.set("port", 8080);
    $assert(a == b);
}

$bench: "simple_namespace_set_get"(iterations: 100, warmup: 10) {
    $var: SimpleNamespace ns <- SimpleNamespace::new();
    for (i in 0..10000u32) { ns.set("k", i); black_box(ns.get("k")); }
}
```

---

# ADDENDUM: `types` AND `__future__` PARITY (add-only)

## B.1 `types` (missing names plus the full checklist)

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `GeneratorType` | `GeneratorHandle[Y, S, R]` | B | suspended routine producing `Y`; methods `send throw close` map to `resume(S) -> Option[Y]`, `throw_into(Exception)`, `close()` |
| `CoroutineType` | `$future[T]` / `$handle[T]` | B | awaitable; `send throw close` as above |
| `AsyncGeneratorType` | `AsyncGeneratorHandle[Y, S]` | B | `asend athrow aclose` -> `resume_async throw_into_async close_async` |
| `DynamicClassAttribute` | `$attr dynamic_member` | S | member visible on instances only, not on the type; compile-time marker |
| `FunctionType`, `LambdaType`, `MethodType`, `BuiltinFunctionType`, `BuiltinMethodType` | `FnRef`, `BoundMethod`, `NativeFn` | B | |
| `CodeType`, `FrameType`, `TracebackType`, `CellType` | inspection types of std-profiling-and-inspection | S | read-only views |
| `MappingProxyType` | `ReadOnlyMap[K, V]` | B | |
| `SimpleNamespace` | `SimpleNamespace` | B | existing |
| `ModuleType` | `ModuleRef` | S | import system |
| `GenericAlias`, `UnionType` | generic instantiation / `Union[...]` types | B | compile-time |
| `NoneType`, `EllipsisType`, `NotImplementedType` | `NoneType`, `EllipsisType`, `NotImplementedOpType` | B | |
| descriptor types (`WrapperDescriptorType MethodWrapperType MethodDescriptorType ClassMethodDescriptorType GetSetDescriptorType MemberDescriptorType`), `CapsuleType` | none | O | CPython object model internals |
| `new_class`, `resolve_bases`, `prepare_class`, `get_original_bases`, `coroutine` | `new_type` S (compile-time macro only), others O | S/O | no runtime class creation; `coroutine` decorator is `$async` |

## B.2 `__future__`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `all_feature_names` | `$const ALL_FEATURE_NAMES: slice[str]` | `nested_scopes generators division absolute_import with_statement print_function unicode_literals barry_as_FLUFL generator_stop annotations`; in Vetra every one is already the default and reports `mandatory` |
| `barry_as_FLUFL` | `$const FEATURE_BARRY_AS_FLUFL: Feature` | decision: recognized for porting; `!=` stays the only inequality operator, `<>` is rejected with `ERR_FUTURE_UNKNOWN_FEATURE` |
| `_Feature` class | `Feature` | `optional_release() -> (uint32, uint32, uint32, str, uint32)`, `mandatory_release() -> Option[(...)]`, `compiler_flag() -> uint32` |
| each feature constant (`nested_scopes` ... `annotations`) | `FEATURE_*` constants of type `Feature` | names snake_case upper |

Error: `ERR_FUTURE_UNKNOWN_FEATURE` (number PENDING, in the existing annotations error enum).

Tests: `ALL_FEATURE_NAMES` length is ten, every `Feature` reports a mandatory release, unknown feature name fails, generator resume/throw/close sequence, `ReadOnlyMap` mutation is a compile error.
