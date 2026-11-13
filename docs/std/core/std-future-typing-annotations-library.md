# VETRA `$std::future`, `$std::annotations`, `$std::typing` & `$std::types` STANDARD LIBRARY

- **NOTE**: This specification defines Vetra's native **`$std::future`** (language-evolution feature flags), **`$std::annotations`** (deferred & lazy annotation evaluation), **`$std::typing`** (static + runtime type system & protocols), and **`$std::types`** (runtime type descriptors & dynamic class helpers) standard library package (`$pkg: "std-typing"`, registered in `$default` scope).
- **NOTE**: For Vetra's compile-time generics, `$spec`, `if $comptime`, NTTPs, and `TypeList` metaprogramming, see [`std-generics-and-templates-library.md`](std-generics-and-templates-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** in Vetra (`E0801`–`E0808`, `ERR_MOD_501`). All language-evolution flags, deferred annotation thunks, and protocol hooks are native Vetra `$std::*` constructs (`$std::future`, `$annotate`, `annotations`, `class_get_item()`, `origin`, `args`, `parameters`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. PACKAGE REGISTRATION & SUB-NAMESPACE LAYOUT (`$pkg: "std-typing"`)

| Sub-Namespace | Domain | Core Capabilities | `$vmem` Tier / Scope |
| :--- | :--- | :--- | :--- |
| **`$std::future`** | Language Feature Flags | `FutureFeature`, `VersionInfo`, `annotations`, `deferred_annotations`, `division`, `generators`, `nested_scopes`, `with_statement`, `print_function`, `unicode_literals`, `absolute_import`, `generator_stop`, `all_feature_names`, `enable_future_feature` | `$default` / `$comptime` AST Flags |
| **`$std::annotations`** | Deferred Annotation Evaluation | `AnnotationFormat` (`Value`, `ValueWithFakeGlobals`, `ForwardRef`, `String`), `ForwardRef`, `get_annotations`, `call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace`, `type_repr` | `$vmem.$tier2_dram` (Lazy `$vmem` Annotation Thunks) |
| **`$std::typing`** | Type System & Structural Protocols | `TypeVar`, `ParamSpec`, `TypeVarTuple`, `Unpack`, `Concatenate`, `Generic`, `Protocol`, `runtime_checkable`, `TypedDict`, `NamedTuple`, `NewType`, `Annotated`, `Literal`, `Final`, `ClassVar`, `Self`, `Never`, `NoReturn`, `Any`, `Union`, `Optional`, `Callable`, `TypeAlias`, `TypeAliasType`, `LiteralString`, `TypeGuard`, `TypeIs`, `Required`, `NotRequired`, `ReadOnly`, `overload`, `final`, `override`, `dataclass_transform`, `cast`, `assert_type`, `assert_never`, `reveal_type`, `get_type_hints`, `get_origin`, `get_args`, `is_typeddict`, `is_protocol`, `get_protocol_members`, `IO`, `TextIO`, `BinaryIO`, `Pattern`, `Match`, `TYPE_CHECKING` | `$default` / Static + Runtime RTTI |
| **`$std::types`** | Runtime Type Descriptors | `SimpleNamespace`, `MappingProxyType`, `GenericAlias`, `UnionType`, `CellType`, `CodeType`, `FrameType`, `TracebackType`, `NoneType`, `EllipsisType`, `NotImplementedType`, `new_class`, `prepare_class`, `resolve_bases`, `get_original_bases` | `$vmem.$tier2_dram` |

---

# 2. `$std::future` — COMPILE-TIME LANGUAGE FEATURE GOVERNANCE

`$std::future` provides compile-time and runtime inspection of language-evolution flags in pure Vetra syntax.

## 2.1 `FutureFeature` Descriptor & `VersionInfo`
```vetra
$struct: VersionInfo {
    $var: major: int32;
    $var: minor: int32;
    $var: micro: int32;
    $var: releaselevel: string;   # "alpha", "beta", "candidate", "final"
    $var: serial: int32;
}

$cls: FutureFeature {
    $var: name: string;
    $var: optional: VersionInfo;
    $var: mandatory: Optional[VersionInfo];
    $var: compiler_flag: uint64;

    $fn: init(optional: VersionInfo, mandatory: Optional[VersionInfo], compiler_flag: uint64, name: string) {
        $self.optional = optional;
        $self.mandatory = mandatory;
        $self.compiler_flag = compiler_flag;
        $self.name = name;
    }

    $fn: getOptionalRelease() -> VersionInfo { $ret $self.optional; }
    $fn: getMandatoryRelease() -> Optional[VersionInfo] { $ret $self.mandatory; }
    $fn: is_mandatory() -> bool { $ret $self.mandatory != $none; }
    $fn: repr() -> string {
        $ret f"FutureFeature({$self.optional}, {$self.mandatory}, {$self.compiler_flag})";
    }
}
```

## 2.2 Complete `$std::future` Feature Registry
| Constant (`$std::future::*`) | Compiler Flag Bit | Optional Release | Mandatory Release | Vetra Semantics |
| :--- | :--- | :--- | :--- | :--- |
| **`nested_scopes`** | `0x0010` (`CO_NESTED`) | `(2, 1, 0, "beta", 1)` | `(2, 2, 0, "alpha", 0)` | Lexical closure capture across nested `$fn` scopes |
| **`generators`** | `0x0020` (`CO_GENERATOR`) | `(2, 2, 0, "alpha", 1)` | `(2, 3, 0, "final", 0)` | Enables `$yield` generator state machines |
| **`division`** | `0x2000` (`CO_FUTURE_DIVISION`) | `(2, 2, 0, "alpha", 2)` | `(3, 0, 0, "alpha", 0)` | True float `/` vs floor `//` division |
| **`absolute_import`** | `0x4000` (`CO_FUTURE_ABSOLUTE_IMPORT`) | `(2, 5, 0, "alpha", 1)` | `(3, 0, 0, "alpha", 0)` | Absolute `$import` resolution before relative |
| **`with_statement`** | `0x8000` (`CO_FUTURE_WITH_STATEMENT`) | `(2, 5, 0, "alpha", 1)` | `(2, 6, 0, "alpha", 0)` | Deterministic `$with` context manager blocks |
| **`print_function`** | `0x10000` (`CO_FUTURE_PRINT_FUNCTION`) | `(2, 6, 0, "alpha", 2)` | `(3, 0, 0, "alpha", 0)` | Function-call `print(...)` syntax |
| **`unicode_literals`** | `0x20000` (`CO_FUTURE_UNICODE_LITERALS`) | `(2, 6, 0, "alpha", 2)` | `(3, 0, 0, "alpha", 0)` | UTF-8 string literals by default |
| **`generator_stop`** | `0x80000` (`CO_FUTURE_GENERATOR_STOP`) | `(3, 5, 0, "beta", 1)` | `(3, 7, 0, "alpha", 0)` | Converts uncaught `StopIteration` inside generator to `RuntimeError` |
| **`annotations`** | `0x100000` (`CO_FUTURE_ANNOTATIONS`) | `(3, 7, 0, "beta", 1)` | `$none` | Stringified postponed evaluation of type annotations |
| **`deferred_annotations`** | `0x200000` (`CO_FUTURE_DEFERRED_ANNOT`) | `(3, 14, 0, "alpha", 1)` | `(3, 14, 0, "final", 0)` | Lazy `$annotate` thunk evaluation supporting `Value` / `ForwardRef` / `String` |

- **`all_feature_names`**: `["nested_scopes", "generators", "division", "absolute_import", "with_statement", "print_function", "unicode_literals", "generator_stop", "annotations", "deferred_annotations"]`.
- **`$fn: enable_future_feature(feature: FutureFeature) -> uint64`**: Registers the compiler flag on the current module's `$comptime` AST header and returns the cumulative bitmask.

---

# 3. `$std::annotations` — DEFERRED & LAZY ANNOTATION EVALUATION

`$std::annotations` resolves forward references, cyclic class self-references, and stringified annotations lazily and safely without importing heavy modules at definition time.

## 3.1 `AnnotationFormat` & `ForwardRef`
```vetra
$enum: AnnotationFormat {
    Value = 1,                  # Evaluates annotations to live runtime type objects
    ValueWithFakeGlobals = 2,   # Internal compiler evaluation with fake globals namespace
    ForwardRef = 3,             # Evaluates known symbols; wraps missing names in ForwardRef
    String = 4                  # Returns source/stringified representation
}

$cls: ForwardRef {
    $var: arg: string;
    $var: module: Optional[string];
    $var: owner: Optional[Any];
    $var: is_argument: bool;
    $var: is_class: bool;
    $var: extra_attrs: Dict[string, Any];

    $fn: init(arg: string, module: Optional[string] = $none, owner: Optional[Any] = $none, is_argument: bool = true, is_class: bool = false) {
        $self.arg = arg;
        $self.module = module;
        $self.owner = owner;
        $self.is_argument = is_argument;
        $self.is_class = is_class;
    }

    $fn: evaluate(globals: Optional[Dict[string, Any]] = $none, locals: Optional[Dict[string, Any]] = $none, type_params: Optional[Tuple[Any]] = $none, owner: Optional[Any] = $none, format: AnnotationFormat = AnnotationFormat::Value) -> Any {
        # Resolves arg against owner/module globals, locals, and type_params;
        # raises ERR_TYPE_001 on unresolved symbol when format == AnnotationFormat::Value
    }
}
```

## 3.2 `$AnnotationEvalFSM` State Machine (`$stmac`)
```vetra
$struct: $state_deferred { $var: thunk_ptr: $tny-ptr; $var: owner_id: uint64; }
$struct: $state_resolving { $var: format: AnnotationFormat; $var: depth: uint16; }
$struct: $state_materialized { $var: cached_map: Dict[string, Any]; }
$struct: $state_unresolved_forward { $var: missing_symbol: string; $var: ref_obj: ForwardRef; }
$struct: $state_eval_failed { $var: err_code: uint32; $var: reason: string; }

$stmac: $AnnotationEvalFSM {
    $states: [$state_deferred, $state_resolving, $state_materialized, $state_unresolved_forward, $state_eval_failed];
    $initial: $state_deferred;
    $transitions: [
        $state_deferred -> $state_resolving,
        $state_resolving -> $state_materialized,
        $state_resolving -> $state_unresolved_forward,
        $state_resolving -> $state_eval_failed,
        $state_unresolved_forward -> $state_resolving
    ];
}
```

## 3.3 Core `$std::annotations` Functions
- **`$fn: get_annotations(obj: Any, globals: Optional[Dict[string, Any]] = $none, locals: Optional[Dict[string, Any]] = $none, eval_str: bool = false, format: AnnotationFormat = AnnotationFormat::Value) -> Dict[string, Any]`**: Computes and returns a fresh dictionary of annotations for a `$fn`, `$cls`, `$struct`, or `$module`.
- **`$fn: call_annotate_function(annotate: Callable[[AnnotationFormat], Dict[string, Any]], format: AnnotationFormat, owner: Optional[Any] = $none) -> Dict[string, Any]`**: Invokes a generated `$annotate` thunk in `Value`, `ForwardRef`, or `String` mode.
- **`$fn: call_evaluate_function(evaluate: Callable[[AnnotationFormat], Any], format: AnnotationFormat, owner: Optional[Any] = $none) -> Any`**: Evaluates single deferred defaults/type-alias expressions.
- **`$fn: get_annotate_from_class_namespace(namespace: Mapping[string, Any]) -> Optional[Callable]`**: Extracts the `$annotate` thunk safely during metaclass construction.
- **`$fn: type_repr(value: Any) -> string`**: Canonical human-readable formatting for types, unions, `GenericAlias`, and `ForwardRef`.

---

# 4. `$std::typing` — STATIC & RUNTIME TYPE SYSTEM

## 4.1 Type Parameters & Variadic Generics
- **`TypeVar(name: string, *constraints, bound: Optional[Any] = $none, covariant: bool = false, contravariant: bool = false, infer_variance: bool = false, default: Any = NoDefault)`**
- **`ParamSpec(name: string, bound: Optional[Any] = $none, covariant: bool = false, contravariant: bool = false, default: Any = NoDefault)`** with `.args` (`ParamSpecArgs`) and `.kwargs` (`ParamSpecKwargs`).
- **`TypeVarTuple(name: string, default: Any = NoDefault)`**: Variadic type-parameter packs for tensor shapes, tuples, and heterogeneous callbacks.
- **`Unpack[Ts]`** & **`Concatenate[Arg1, ..., P]`**: Parameter pack unpacking and prefix prepending on `Callable`.

## 4.2 Special Forms, Qualifiers & Type Narrowing
| Category | Symbols Exported in `$std::typing` |
| :--- | :--- |
| **Top / Bottom / Unions** | `Any`, `Union`, `Optional`, `Never`, `NoReturn`, `Self`, `Literal`, `LiteralString` |
| **Qualifiers & Metadata** | `Annotated[T, *meta]`, `Final[T]`, `ClassVar[T]`, `Required[T]`, `NotRequired[T]`, `ReadOnly[T]` |
| **Type Aliases** | `TypeAlias`, `TypeAliasType(name, value, type_params=())` |
| **Narrowing Predicates** | `TypeGuard[T]`, `TypeIs[T]` |
| **Callable & Tuple** | `Callable[[Arg1, Arg2], Ret]`, `Callable[Concatenate[A, P], Ret]`, `Tuple[T1, T2]`, `Tuple[T, ...]` |
| **Generic Aliases** | `List`, `Dict`, `Set`, `FrozenSet`, `Deque`, `DefaultDict`, `OrderedDict`, `Counter`, `ChainMap`, `Type`, `Sequence`, `MutableSequence`, `Mapping`, `MutableMapping`, `AbstractSet`, `MutableSet`, `Iterable`, `Iterator`, `Reversible`, `Generator`, `AsyncIterable`, `AsyncIterator`, `AsyncGenerator`, `Awaitable`, `Coroutine`, `Collection`, `Container`, `Hashable`, `Sized`, `ContextManager`, `AsyncContextManager`, `SupportsInt`, `SupportsFloat`, `SupportsComplex`, `SupportsBytes`, `SupportsIndex`, `SupportsAbs`, `SupportsRound` |
| **I/O & Regex Protocols** | `IO[AnyStr]`, `TextIO`, `BinaryIO`, `Pattern[AnyStr]`, `Match[AnyStr]`, `AnyStr` |
| **Compile-Time Flag** | `TYPE_CHECKING: bool` (`true` during `$comptime` static type-check pass, `false` at runtime) |

## 4.3 Structural Protocols, `TypedDict`, `NamedTuple`, `NewType`
- **`Generic[T...]`**: Mixin base `$cls` enabling subscriptable `$cls` definitions and `orig_bases` tracking.
- **`Protocol` & `@runtime_checkable`**: Structural subtyping verified both statically (`$borrow_checker` / type-checker) and optionally at runtime via `isinstance(obj, MyProto)` when decorated with `@runtime_checkable` (raises `ERR_TYPE_009` if `isinstance` is called on a non-runtime-checkable `Protocol`).
- **`TypedDict(typename, fields, total=true, closed=false)`**: Dictionary schema with per-field `Required[T]`, `NotRequired[T]`, and `ReadOnly[T]` enforcement; `.required_keys`, `.optional_keys`, `.readonly_keys`, `.total`.
- **`NamedTuple(typename, fields)`**: Subclassable typed record bridging `$std::collections::namedtuple` with field annotations.
- **`NewType(name, tp)`**: Zero-overhead nominal distinct type wrapper at `$comptime`; identity function at runtime.

## 4.4 Decorators, Type Assertions & Introspection Helpers
- **Decorators**: `@overload` (`get_overloads(func)`, `clear_overloads()`), `@final`, `@override`, `@no_type_check`, `@no_type_check_decorator`, `@dataclass_transform(eq_default=true, order_default=false, kw_only_default=false, frozen_default=false, field_specifiers=())`.
- **Type Check & Introspection Functions**: `cast(typ, val)`, `assert_type(val, typ)`, `assert_never(arg: Never) -> NoReturn`, `reveal_type(obj)`, `get_type_hints(obj, globalns=$none, localns=$none, include_extras=false)`, `get_origin(tp)`, `get_args(tp)`, `is_typeddict(tp)`, `is_protocol(tp)`, `get_protocol_members(tp)`.

---

# 5. `$std::types` — RUNTIME TYPE OBJECTS & DYNAMIC CLASS HELPERS

- **`SimpleNamespace(**kwargs)`**: Lightweight mutable attribute bag stored in `$vmem.$tier2_dram` with structural equality and `repr()`.
- **`MappingProxyType(mapping)`**: Read-only dynamic view over a mapping; mutations raise `ERR_TYPE_018`.
- **`GenericAlias(origin, args)`**: Runtime representation of `List[int64]` / `Dict[string, float64]` with `.origin`, `.args`, `.parameters`, `.unpacked`.
- **`UnionType`**: Runtime representation of `int64 | string` with `.args`.
- **Singleton & VM Runtime Types**: `NoneType`, `EllipsisType`, `NotImplementedType`, `CellType`, `CodeType`, `FrameType`, `TracebackType`, `FunctionType`, `MethodType`, `ModuleType`.
- **Dynamic Class Construction**: `new_class(name, bases=(), kwds=$none, exec_body=$none)`, `prepare_class(name, bases=(), kwds=$none)`, `resolve_bases(bases)`, `get_original_bases(cls)`.

---

# 6. ERROR CODES (`ERR_TYPE_001`–`ERR_TYPE_024`)

| Error Code | Condition | Severity |
| :--- | :--- | :--- |
| `ERR_TYPE_001` | Unresolved `ForwardRef` during `AnnotationFormat::Value` evaluation | Runtime / TypeError |
| `ERR_TYPE_002` | Cyclic annotation or `TypeAliasType` self-evaluation overflow | Compile / RuntimeError |
| `ERR_TYPE_003` | Invalid `ParamSpec` / `Concatenate` placement outside `Callable` or generic args | Compile Error |
| `ERR_TYPE_004` | Duplicate or conflicting `@final` class inheritance / method override | Compile Error |
| `ERR_TYPE_005` | `@override` method does not override any base-class member | Compile Error |
| `ERR_TYPE_006` | `Final[T]` variable or attribute reassigned after initialization | Compile Error |
| `ERR_TYPE_007` | `TypedDict` missing `Required` key or unexpected extra key when `closed=true` | Compile / KeyError |
| `ERR_TYPE_008` | Attempted mutation of `ReadOnly[T]` `TypedDict` field | Compile Error |
| `ERR_TYPE_009` | `isinstance()` / `issubclass()` called on `Protocol` lacking `@runtime_checkable` | Runtime TypeError |
| `ERR_TYPE_010` | `TypeVar` constraint or `bound` violation at specialization site | Compile Error |
| `ERR_TYPE_011` | `Unpack[Ts]` used outside tuple/callable/generic argument list | Compile Error |
| `ERR_TYPE_012` | `assert_type(val, typ)` static type mismatch | Compile Error |
| `ERR_TYPE_014` | `assert_never(arg)` reached at runtime or non-exhaustive match statically | Compile / AssertionError |
| `ERR_TYPE_016` | Unknown `$std::future` feature name requested | Compile SyntaxError |
| `ERR_TYPE_018` | Mutation attempted on immutable `MappingProxyType` | Runtime TypeError |
| `ERR_TYPE_020` | `get_overloads` / `@overload` missing concrete implementation body | Compile / RuntimeError |
| `ERR_TYPE_022` | `TypeGuard` / `TypeIs` callable returns non-`bool` or lacks at least one positional arg | Compile Error |
| `ERR_TYPE_024` | `AnnotationFormat` invalid integer or unsupported evaluation mode | Runtime ValueError |

---

# 7. FULL `$export` SURFACE & USAGE EXAMPLE

```vetra
$import: { $std::future; $std::annotations; $std::typing; $std::types; }

$fn: main() -> void {
    $var: flag = $std::future::enable_future_feature($std::future::deferred_annotations);

    $cls: Node[T] $extends ($std::typing::Generic[T]) {
        $var: value: T;
        $var: next: Optional[Node[T]] = $none;
    }

    $var: hints = $std::annotations::get_annotations(Node, format: $std::annotations::AnnotationFormat::ForwardRef);
    $var: origin = $std::typing::get_origin(List[int64]);
    $var: ns = $std::types::SimpleNamespace(host: "127.0.0.1", port: 8080);
    $var: ro = $std::types::MappingProxyType({"version": 1});
}

$export: {
    # $std::future
    FutureFeature, VersionInfo, enable_future_feature, all_feature_names,
    nested_scopes, generators, division, absolute_import, with_statement,
    print_function, unicode_literals, generator_stop, annotations, deferred_annotations,
    # $std::annotations
    AnnotationFormat, ForwardRef, get_annotations, call_annotate_function,
    call_evaluate_function, get_annotate_from_class_namespace, type_repr,
    $AnnotationEvalFSM, $state_deferred, $state_resolving, $state_materialized, $state_unresolved_forward, $state_eval_failed,
    # $std::typing
    TypeVar, ParamSpec, ParamSpecArgs, ParamSpecKwargs, TypeVarTuple, Unpack, Concatenate,
    Any, Union, Optional, Literal, LiteralString, Annotated, Final, ClassVar, Self, Never, NoReturn,
    TypeAlias, TypeAliasType, TypeGuard, TypeIs, Required, NotRequired, ReadOnly,
    Callable, Tuple, Generic, Protocol, runtime_checkable, TypedDict, NamedTuple, NewType,
    List, Dict, Set, FrozenSet, Deque, DefaultDict, OrderedDict, Counter, ChainMap, Type,
    Sequence, MutableSequence, Mapping, MutableMapping, AbstractSet, MutableSet,
    Iterable, Iterator, Reversible, Generator, AsyncIterable, AsyncIterator, AsyncGenerator,
    Awaitable, Coroutine, Collection, Container, Hashable, Sized,
    ContextManager, AsyncContextManager, IO, TextIO, BinaryIO, Pattern, Match, AnyStr,
    SupportsInt, SupportsFloat, SupportsComplex, SupportsBytes, SupportsIndex, SupportsAbs, SupportsRound,
    overload, get_overloads, clear_overloads, final, override, no_type_check, no_type_check_decorator,
    dataclass_transform, cast, assert_type, assert_never, reveal_type, get_type_hints,
    get_origin, get_args, is_typeddict, is_protocol, get_protocol_members, TYPE_CHECKING,
    # $std::types
    SimpleNamespace, MappingProxyType, GenericAlias, UnionType,
    CellType, CodeType, FrameType, TracebackType, FunctionType, MethodType, ModuleType,
    NoneType, EllipsisType, NotImplementedType, new_class, prepare_class, resolve_bases, get_original_bases
}
```

---

# 8. EXTENDED API REFERENCE: SIGNATURES, EDGE CASES, SAFETY & PARITY

## 1. Core Introspection & Dynamic Class Signatures

```vetra
$fn:"get_type_hints"(obj: Any, globalns: Optional[Dict[string, Any]] = $none, localns: Optional[Dict[string, Any]] = $none, include_extras: bool = false) -> Result[Dict[string, Any], TypeError];
$fn:"get_origin"(tp: Any) -> Optional[Any];
$fn:"get_args"(tp: Any) -> Tuple[Any, ...];
$fn:"cast"[T](tp: Type[T], val: Any) -> T;                       # Zero-cost compile-time cast; identity at runtime
$fn:"assert_type"[T](val: T, tp: Type[T]) -> T;                  # Static-only check; erased in release codegen
$fn:"assert_never"(arg: Never) -> NoReturn;                      # Exhaustiveness check; panics if reached at runtime
$fn:"reveal_type"[T](obj: T) -> T;                               # Emits compiler diagnostic note with inferred type
$fn:"new_class"(name: string, bases: Tuple = (), kwds: Optional[Dict[string, Any]] = $none, exec_body: Optional[Callable] = $none) -> Type;
$fn:"resolve_bases"(bases: Tuple) -> Tuple;
```

## 2. Edge Cases & Behavioral Invariants

- **`TypeGuard[T]` vs `TypeIs[T]`**: `TypeGuard[T]` narrows only the `true` branch of an `if` statement and does not require `T` to be a subtype of the input type. `TypeIs[T]` (PEP 742 parity) requires `T <: InputType` and narrows **both** the `true` branch (to `T`) and the `false` branch (to `InputType \ T`).
- **Cyclic `ForwardRef` & `AnnotationFormat::ForwardRef`**: self-referential classes (`Node.next: Optional[Node[T]]`) evaluate lazily via `$annotate` thunks; `AnnotationFormat::Value` raises `ERR_TYPE_001` if a referenced symbol is not yet defined, whereas `AnnotationFormat::ForwardRef` synthesizes a `ForwardRef` placeholder for later resolution.
- **`MappingProxyType` live view**: `MappingProxyType(m)` is read-only (`ERR_TYPE_018` on `set_item` / `del_item`), but still reflects subsequent mutations made through the original mutable `m`.
- **`NewType` vs `TypeAliasType`**: `NewType("UserId", i64)` is erased to `i64` at runtime (zero wrapper allocation) while remaining nominally distinct during `$comptime` type-checking. `TypeAliasType` supports recursive type aliases (`type Json = None | bool | i64 | str | List[Json]`).
- **`@runtime_checkable` `Protocol` scope**: runtime `isinstance(x, MyProto)` verifies attribute/method *presence*, not full parameter/return type signatures; full signature checking occurs at `$comptime`.

## 3. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `AnnotationFormat` lazy thunk evaluation is synchronized per owner via an atomic `OnceFlag` so concurrent `get_annotations()` calls never double-evaluate or race. `GenericAlias`, `UnionType`, and `TypeVar` descriptors are immutable (`Send + Sync`).
- **Zero-cost erasure**: `TYPE_CHECKING` is folded to `false` at runtime, `cast()` / `assert_type()` / `reveal_type()` emit 0 instructions in `release` profile.

| Feature | C++ | Python 3.14 | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Feature flags | `-std=c++20` | `__future__` | `#![feature(...)]` | `--enable-preview` | `$std::future` |
| Deferred annotations | – | `annotationlib` (PEP 649/749) | – | – | `$std::annotations` |
| Structural protocols | C++20 `concept` | `typing.Protocol` | `trait` | `interface` | `Protocol`, `$trait` |
| Type narrowing | `if constexpr` | `TypeGuard` / `TypeIs` | `match` / `if let` | `instanceof` pattern | `TypeGuard[T]`, `TypeIs[T]` |
| Read-only map view | `std::span` / const ref | `types.MappingProxyType` | `&HashMap` | `Collections.unmodifiableMap` | `MappingProxyType` |

## 4. Test & Benchmark Guidance

- **Static + runtime parity**: run `vetra check` to verify `assert_type`, `assert_never`, `Final[T]`, `ReadOnly[T]`, and `@override` errors (`ERR_TYPE_004`–`ERR_TYPE_014`), and run runtime tests for `get_annotations(..., format: ForwardRef)` on mutually recursive classes.

```vetra
at $env:$path::$default <- "std.typing" get { "Protocol", "runtime_checkable", "TypeIs" }

$@ runtime_checkable
$cls: Closeable $extends (Protocol) {
    $fn: close(&mut $self) -> void {}
}

$fn: is_str(val: Union[string, int64]) -> TypeIs[string] {
    $ret typeof(val) == string;
}
```

