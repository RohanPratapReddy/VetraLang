# END-TO-END OOP, META-PROGRAMMING & LIFECYCLE CONVENTIONS SPECIFICATION

- **NOTE**: This specification defines the complete object-oriented programming (OOP) conventions, instance mechanics, member attributes, methods, generalized meta-programming builders, declarative initialization, scoped enumerations, and static/void typing.
- **NOTE**: For exhaustive generics and templates creation (`[T, N: usize, Container[_]]`), specialization, variadics, `$template` AST blueprints, CRTP, `dyn Trait` dispatch, and `TypeList` metaprogramming, see [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) (`$std::generics` / `$std::templates`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. `__xxx__` variables are strictly banned inside classes and functions (engine-only Phase-0), while non-inheritable class members start with **`$_`** and internal non-object-callable/non-copyable members end with **`_$`** (combining as **`$_name_$`** to prevent accidental `__` dunders) per [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

**Contents**: 1 classes (1.5 member kinds & visibility, 1.6 layout & dispatch, 1.7 construction order, 1.8 copy/move/equality, 1.9 ownership & tiers) · 2 `$build` · 3 `$assign` · 4 enums (4.3 discriminants, payload, flags) · 5 static & `$void` (5.3 static init & thread safety) · 6 `$stmac` in classes · 7 async methods · 8 decorators (8.2 semantics) · 9 RTTI (9.3 internals) · 10 operators (10.2 full table, 10.3 traits) · 11 algebraic traits · 12 reference (12.5 Python data model, 12.6 Java/C++/Rust map, 12.7 `ERR_OOP_*`, 12.8 edge cases, 12.9 tests, 12.10 platform notes).

> **Execution classes**: class construction, method calls, operator overloads, `$typeid`/`dyn_cast` and `$drop` are plain non-blocking code with no gate. `$async` methods/constructors return `$handle[T]` (ASYNC, completion by `$intr_cycle`). Lazy static initialisation waits are ASYNC `$yield`s. No API in this document is a SYNC-GATE.

---

# 1. CLASS INSTANCES & ENCAPSULATION ($cls, $cslf, $attr, $mtd / $method)

Vetra provides high-performance, zero-overhead object-oriented programming compiled directly to static dispatch tables and inline methods.

## 1.1 Instance Reference (`$cslf`, normative, R3-1)

> **PENDING CONVENTION (R2-A3-24)**: [`struct,classes-and-functions.md`](struct,classes-and-functions.md) spells the method `$mtd`, the constructor `$init(*args, **kwargs)` and the class header `$cls:$name <- "X"{`; this document (and the keyword reference) spells them `$method`, `$build`/`$init`, `$cls: ($name <- "X")`. Both families are kept; the owner must pick one canonical spelling and declare the other an alias. The instance reference is **not** part of that open question any more: it is `$cslf` (R3-1, below).

**Receiver rule (owner decision R3-1, normative).** Methods take **no explicit receiver parameter**. A `$mtd` / `$method` signature lists only the method's own parameters; `&self`, `&mut self`, `$self_ref`, `$self`, `$ins` (removed keyword, `E0815`), `$ref self`, `mut $ref self` and bare `self` do not appear in any signature, trait method declaration or operator declaration. Inside the body of an instance method (including `$init`, `$build`, `$attr`, `$drop`, `$operator`, `$prop` accessors and `$impl` methods) the object is reached through `$cslf` (class self): `$cslf.attr`, `$cslf.helper(...)`, `$ret $cslf;`. The full definition (what `$cslf` denotes, `$static` methods, `$fslf` for function modification) is in [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 4.5.

- `$cslf`: the instance reference (the role `self` plays in Python and `this` plays in C++/Java) inside instance methods and constructors; it is an implicit name, never a parameter.
- All member access to encapsulated attributes and sibling methods is resolved through `$cslf`.
- `$cslf` is the only spelling of the instance reference. The former `$ins` is not a keyword (it was removed from the keyword table, decided 2026-11-13); the lexer rejects it with `E0815` `E_LEGACY_RECEIVER_KEYWORD` and the fix-it suggests `$cslf`.
  Superseded for the keyword itself (owner decision 2026-11-21): `$ins` is the class-reference keyword of `struct,classes-and-functions.md` Section 30.4 (`$ins::"Class"`, `$ins Class`). `E0815` `E_LEGACY_RECEIVER_KEYWORD` keeps its meaning for the OLD receiver use only: `$ins` written as an instance receiver parameter or as the receiver of a method body is still rejected with `E0815` (use `$cslf`); `$ins` as a class reference is valid.
- Whether a method only reads or also mutates the object is not written in the signature. It is stated in the method's contract text, and the borrow checker classifies the method by how its body uses `$cslf` (read-only access versus mutating access through `$cslf`); callers need exclusive access to the object for a mutating method and shared access for a read-only one.

- Returning the instance from a method uses `-> &$cslf` (reference to the same instance, in-place chaining) or `-> $cslf` (the instance by value, moved or copied); `-> Self` is a fresh value. Normative text: [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 4.5.1 (R3-RECV-03; the owner's `&$clsf` is read as `&$cslf`).

## 1.2 Attribute Declarations ($attr)
- `$attr`: Declares encapsulated state fields within a class, supporting explicit type declarations, default initializers, and visibility scopes.

## 1.3 Method Declarations ($method)
- `$method`: Declares member functions bound to the class instance or static namespace.

```vetra
$cls: ($name <- "TelemetrySensor"){
    # Member attributes
    $attr: id: int32;
    $attr: label: str;
    $attr: calibration_factor: float64 = 1.0;
    $attr: reading_cache: Arr[float64:128];

    # Instance method using $cslf
    $method: "read"(float64 raw_voltage) -> float64 {
        float64 calibrated = raw_voltage * $cslf.calibration_factor;
        $cslf.reading_cache[0] = calibrated;
        $ret calibrated;
    }

    # Method mutating instance state
    $method: "set_calibration"(float64 new_factor) {
        $cslf.calibration_factor = new_factor;
    }
}
```

## 1.4 Inheritance & Object-Callout Anti-Dunder Visibility Rules (`$_`, `_$`, `$_..._$`)
To prevent class methods and attributes from ever accidentally forming `__member__` dunder names, Vetra enforces asymmetric class privacy markers replacing double underscores (see [`struct,classes-and-functions.md`](struct,classes-and-functions.md#44-member-visibility-matrix--object-lifecycle) and [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)):
- **Single Leading `_` / Single Trailing `_`**: Skipped automatically by `$iht::$all` (inheritance) or object copy, respectively, unless explicitly included.
- **Strict Non-Inheritable Prefix (`$_`, in place of `__`)**: Members starting with **`$_`** (e.g., `$_epoch_salt`) are completely ignored by `$all` and **strictly forbidden to be inherited** (`E0809` `E_FORBIDDEN_DOLLAR_UNDER_INHERIT`).
- **Internal Non-Object-Callable / Non-Copyable Suffix (`_$`, in place of `__`)**: Members ending with **`_$`** (e.g., `audit_kernel_$`) are internal class members completely ignored during instantiated object copy and **strictly forbidden to be called or accessed via an object** (`E0810` `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL`).
- **Combined Protection (`$_member_$`)**: Combining both yields **`$_member_$`**—never `__member__`—while Phase-0 engine-only `__xxx__` dunders remain 100% forbidden inside all classes and functions (`E0801` / `E0802`).

The sigils decide **whether** a member may be inherited; the descriptors of [`inheritance-and-composition.md`](inheritance-and-composition.md) Section 2 decide **how far and in what state**. The sigils are absolute and are evaluated first: a descriptor can never re-enable a `$_member` (`E0809`), and `$reach` is irrelevant for a `_$` member. Beyond the sigils, every inherited `$attr`/`$mtd` carries the parameters below, which `compl` parses and enforces; they are the summary of the inheritance model, whose definitive site is the linked document.

| Parameter | Applies to | Values | Bounded by | Local failure |
| :--- | :--- | :--- | :--- | :--- |
| `$depth` | `$attr`, `$mtd` | `0..7`, `$leaf`, `$all` | the hierarchy budget `$idep:set`, itself capped by `$idep:max` | `ERR_OOP_022` |
| `$degrade` | `$attr`, `$mtd` | `"drop"`, `"seal"`, `"const"`, `"flatten"` (demoted to a composition member plus free function) | the member's `$depth` | `ERR_OOP_023` / `ERR_OOP_027` |
| `$reach` | `$attr` | `"rw"`, `"r"`, `"init"`, `"none"` | the ladder of the linked document Section 4.2 | `ERR_OOP_024` |
| `$state` | `$attr` | `"$ro"`, `"$frozen"`, `"$own"`, `"$vcell"` | the class invariant | `ERR_OOP_028` |
| `$share` | `$attr` | `"copy"`, `"ref"` | the ownership of the value (`$own` cannot be shared) | `ERR_OOP_028` |
| `$dispatch` | `$mtd` | `"static"`, `"virtual"`, `"dyn"` | object safety for `dyn` | `ERR_OOP_029` |

In short: `$depth` bounds reach, `$reach`/`$state`/`$share` bound mutation, `$dispatch` bounds virtuality, and each may only be **narrowed** by a child. `$iht` selection (which members) and the depth budget (`$idep:set`) stay in [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Sections 4.1 and 4.1.1-4.1.3.

## 1.5 Member Kinds and Visibility (Reference Table)

| Member | Declaration | Receives `$cslf`? | Visibility default | Notes | Upstream analogue |
| :--- | :--- | :-: | :--- | :--- | :--- |
| Instance attribute | `$attr: name: T [= default];` | via `$cslf.name` | module-private | default initialisers run in declaration order before the `$build` body | C++ data member, Java field, Python instance attribute, Rust struct field |
| Static attribute | `$static $attr: name: T = init;` | no | module-private | one per class, lazily initialised exactly once, thread-safe (see Section 5.1) | C++ `static`, Java `static`, Python class attribute, Rust `static` |
| Instance method | `$method: "name"(args) -> R { ... }` | yes | module-private | statically dispatched unless overridden (Section 1.6) | C++ non-virtual/virtual member, Java instance method |
| Static method | `$static $method: ...` | no | module-private | callable as `Class.name(...)` | C++ `static`, Java `static`, Python `@staticmethod` |
| Constructor | `$build: (args) { ... }` (alias `$init`, see struct doc) | yes | as class | may be overloaded by parameter list; fallible form returns `Result[Self, E]` (Section 1.7) | C++ ctor, Java ctor, Python `__init__`/`__new__`, Rust `fn new` |
| Destructor | `$drop` | yes | n/a | exactly once, reverse construction order (Section 12.2) | C++ dtor, Java `AutoCloseable`/`Cleaner`, Python `__del__`, Rust `Drop` |
| Operator | `$operator: "@"(...)` | yes | as class | closed operator table (Section 10.2) | C++ `operator+`, Python `__add__`, Rust `impl Add` |
| Call operator | `$operator: "$call"(...)` | yes | as class | makes instances callable | C++ `operator()`, Python `__call__`, Rust `Fn*` |
| Property (computed attribute) | `$prop: "name" { get; set; }` | yes | as class | accessor pair, no storage; `get` is a read-only accessor and `set` a mutating accessor (both reach the object through `$cslf`); may be `ASYNC` only if declared `$async` | C#/Kotlin/Python `@property`, Java getter/setter |
| Nested class | `$cls` inside `$cls` | no implicit outer | as outer | explicit `outer: &Outer` attribute when needed (no hidden outer pointer) | Java static nested (inner classes with hidden `this$0` are not provided), C++ nested class |
| Associated constant | `$const NAME: T = v;` inside `$cls`/`$trait` | no | as class | evaluated at compile time | C++ `static constexpr`, Rust associated `const` |

> **PENDING CONVENTION (R2-A3-27)**: `$prop` (accessor pair) and the nested-`$cls` rule are proposed; `$const` inside classes and `$operator "$call"` follow the dominant spelling in sibling docs. `$method`/`$mtd`, `$init`/`$build` and `$cslf`/`$cslf` are alias families in `struct,classes-and-functions.md` and the keyword reference; this document uses the long forms `$method`, `$cslf`.

**Visibility modifiers** (single table; full rules in [`modules-and-package-manager.md`](modules-and-package-manager.md) Section 6.2 and the dunder doc):

| Modifier | Visible to | Inherited by `$iht::$all`? | Copied by object copy? | C++ | Java | Python | Rust |
| :--- | :--- | :-: | :-: | :--- | :--- | :--- | :--- |
| none | defining module (file + inline children) | yes | yes | `private` (file-scope) | package-private (approx.) | public by convention | private |
| `_name` | same as none; excluded from `$iht::$all` unless named | no (unless explicit) | yes | `protected`-like | `protected` | `_x` convention | n/a |
| `name_` | same; excluded from object copy unless named | yes | no (unless explicit) | `mutable`-cache members (approx.) | `transient` | n/a | n/a |
| `$_name` | defining class only; never inherited (`E0809`) | **forbidden** | yes | `private` | `private` | `__name` mangling | private |
| `name_$` | defining class only; not object-callable, not copied (`E0810`) | yes | **no** | `private` + `= delete` copy | `private transient` | n/a | n/a |
| `$pub` | any package | yes | yes | `public` | `public` | public | `pub` |
| `$pub(pkg)` | package | yes | yes | n/a | package-private | n/a | `pub(crate)` |
| `$pub(super)` | parent module | yes | yes | n/a | n/a | n/a | `pub(super)` |

There is no `friend`; a class that must expose internals to a sibling uses `$pub(pkg)`/`$pub(super)` (declared access, auditable by `vetra lint`) instead of per-class friend lists.

A `$pub` member is inherited only as far as its `$depth` allows: exported visibility and inherited reach are independent, and a `$pub` attribute with `$depth <- 0` is readable by any code that holds an instance but is not inherited by a child class at all.

## 1.6 Object Layout, Dispatch and Size

- **Layout**: fields are laid out in declaration order **unless** the compiler reorders them to minimise padding (default `@repr(auto)`; stable only within one build); `@repr(C)` fixes declaration order and C alignment for FFI; `@repr(packed)` removes padding (unaligned access rules apply); `@align(N)` raises alignment (cache-line `64`, `$vmem` page `4096`).
- **Header**: a non-polymorphic `$cls` has **no** header: `size = layout(fields)`. A polymorphic `$cls` (declares or inherits a virtual `$method`, or implements a trait used through `dyn`) stores one `vptr` (8 bytes) at offset 0; derived classes append fields after the parent's fields.
- **Depth is finite, and virtuality is not the default**: a member declared `$dispatch <- "static"` (the default) adds no vtable slot, and a hierarchy in which no member is `virtual` emits no header at all, so a deep but non-polymorphic hierarchy carries no dispatch overhead at any level. Depth does not shrink or grow the object — the parent's fields are always present — so the locality win comes from choosing `$struct` + `Arr[T:N]` for hot data, not from inheritance ([`inheritance-and-composition.md`](inheritance-and-composition.md) Sections 2.5, 4, 8).
- **Single inheritance only**: a class has at most one `$parent`; code reuse across unrelated classes uses traits with default methods (Java/Rust model). C++ multiple and virtual inheritance, the diamond problem, `this`-pointer adjustment thunks and Python's C3 MRO are therefore **not provided**; a class may implement any number of traits.
- **Empty classes** have size `0` as members/bases (empty-base optimisation is the rule, not an optimisation), size `1` only as standalone objects with identity (`$cslf` address) required.
- **Dispatch kinds**:

| Call form | Resolution | Cost (typical) | Condition |
| :--- | :--- | :--- | :--- |
| non-overridden method on a class value or `$final` class | static, inlinable | 0-1 ns | default |
| overridden method through base reference | `vptr -> slot` indirect call | 1-3 ns + possible mispredict | declared virtual by being overridden/`$abstract` |
| trait method on concrete type | static | 0-1 ns | monomorphised |
| trait method through `dyn Trait` | fat pointer `(data, vtable)` indirect call | 1-3 ns | object-safe trait |
| generic `[T: Trait]` | monomorphised per `T` | 0-1 ns, code growth | default |
| `$sealed` hierarchy | `match` on a tag (jump table), no vptr needed when all variants are known | 1 ns | `$sealed ... $permits` |

- **Vtable layout** (per polymorphic class, `.rodata`, 64 B aligned): `[-1] TypeInfo*`, `[0] drop`, `[1] size`, `[2] align`, `[3..] virtual methods in declaration order of the topmost declaring class, then overrides in place` (so a derived vtable is a prefix-compatible extension of the parent's).
- **Devirtualisation**: a call is devirtualised when the receiver's dynamic type is known (`$final`, `$sealed` with one reachable variant, constructed locally, or whole-program `--lto=full` class-hierarchy analysis), and speculative devirtualisation with a guarded fast path is used under PGO (`--pgo-use`).

## 1.7 Construction, Initialisation Order and Fallible Constructors

1. **Order** for `Derived.$build(...)`: (a) storage is reserved (stack, or `$vmem` tier of the `$own` allocation); (b) the parent's `$build` runs to completion (parent attributes initialised, parent invariants established); (c) the derived class's attribute default initialisers run in declaration order; (d) the derived `$build` body runs. A `$build` that does not call the parent's `$build` explicitly calls the parent's zero-argument `$build` if it exists; if it does not, the missing call is a compile error (`ERR_OOP_017`).
2. **Virtual calls in constructors** resolve statically to the class *under construction* (C++ rule), never to a more-derived override (Java's rule would expose a partially initialised derived object); calling an `$abstract` method from a `$build` is `ERR_OOP_014`.
3. **Fallible construction**: a constructor that can fail is declared `$build: (...) -> Result[Self, E]`; on `Err` the already-initialised attributes are dropped in reverse order and the object's own `$drop` does **not** run (it never existed). `?` inside `$build` follows the rules of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 1.5. A panicking constructor unwinds the same way.
4. **Overloaded constructors** are distinguished by parameter lists; there are no implicit converting constructors (C++ `explicit` is the only behaviour): conversions are `$from`/`$try_from` impls.
5. **Default construction**: `@derive(Default)` generates `$build: ()` from per-field defaults; a class with no default for some field has no default constructor.
6. **Two-phase init is discouraged** (Python `__init__` then `setup()`); `$build` returns a fully valid object or an error.
7. **Execution class**: constructors are plain code (no gate). An `$async` constructor (`$async $build`) returns `$handle[Result[Self, E]]`; the object is not observable until the handle completes.

```vetra
@error_band("E60120..E60139")
$enum: PoolError : uint16 { ERR_POOL_BAD_SIZE = 60120, ERR_POOL_SPAWN = 60121 }

$cls: ($name <- "ConnectionPool") {
    $attr: size: uint16;
    $attr: workers: Vec[WorkerId] = Vec::new();         # default initialiser, runs before the body
    $attr: label_: str = "";                            # `label_` is skipped by object copy

    $build: (uint16 size) -> Result[ConnectionPool, PoolError] {
        $if (size == 0u || size > 4096u) { $ret Err(PoolError::ERR_POOL_BAD_SIZE); }
        $cslf.size = size;
        for ($var: uint16 i in 0..size) {
            $cslf.workers.push(spawn_worker().map_err($lambda(_): PoolError::ERR_POOL_SPAWN)?);   # on Err: workers already pushed are dropped in reverse
        }
        $ret Ok($cslf);
    }

    $drop {
        for ($var: usize i in 0..$cslf.workers.len()) { $cslf.workers[$cslf.workers.len() - 1 - i].stop(); }   # reverse start order
    }
}
```

## 1.8 Copy, Move, Clone and Equality Semantics

| Operation | Default | How to change | C++ | Java | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Assignment `a <- b` of a `$cls`/`$struct` value | **move** for types owning resources (`$own`, `$drop`), **bitwise copy** for `@derive(Copy)` types | `$clone()` for explicit deep copy | copy by default (rule of 5) | reference copy | reference copy | move by default |
| Explicit deep copy | `b.$clone()` (requires `Clone`; `@derive(Clone)` clones fields recursively, honouring `_`-suffixed skip rule of Section 1.4) | | copy-ctor | `clone()` | `copy.deepcopy` | `.clone()` |
| Shallow copy | `$std::functional::copy` (field-wise) | | default copy | `Object.clone` | `copy.copy` | struct update syntax |
| Passing to a function | move (consumes) or borrow `&x` / `mut &x` | `$move(x)` explicit | pass by value/ref | reference | reference | move/borrow |
| Slicing (assigning a derived value to a base-typed *value*) | **compile error** (`ERR_OOP_013`); use a reference or `$own` box | | silent slicing | n/a | n/a | n/a |
| `==` | only if `PartialEq`/`$operator: "=="` is implemented/derived; **no** identity fallback | `@derive(Eq)`; identity via `$ins_addr(a) == $ins_addr(b)` | `operator==` | `equals` (default identity) | `__eq__` (default identity) | `PartialEq` |
| Hashing | `@derive(Hash)`; invariant `a == b => hash(a) == hash(b)`; hasher is keyed per process (SipHash-1-3 or `aes`-based) to resist flooding | | `std::hash` | `hashCode` | `__hash__` | `Hash` |
| Ordering | `@derive(Ord)` lexicographic in declaration order | custom `$operator: "<"` / `cmp` | `<=>` | `Comparable` | `__lt__` | `Ord` |
| Debug/Display | `@derive(Debug)` (`{:?}`), `Display` hand-written | | `operator<<` | `toString` | `__repr__`/`__str__` | `Debug`/`Display` |
| Default | `@derive(Default)` | | default ctor | no-arg ctor | defaults | `Default` |

> **PENDING CONVENTION (R2-A3-28)**: `$clone`, `$ins_addr`, the derive-able trait names (`Clone`, `Copy`, `Eq`, `Hash`, `Ord`, `Debug`, `Default`) and `$prop` are not defined in `docs/conventions/`; `$move`, `$derive`/`$@derive` and `Eq`/`Hash` appear in this document and the diagnostic samples.

## 1.9 Ownership and Memory Tier of Objects

An object is a value; **where it lives** is a property of how it is allocated:
- Local variable: stack of the owning routine (`$routine` frame / `$micro_frame` slab slot).
- `$own` box: heap in the tier chosen by `allocate($vmem.$tierN_*)` (default `$tier2_dram`); an object that must be fast and small may be placed in `$vmem.$tier0_cache`-backed arenas; large model-state objects in `$tier1_vram`/`$tier5_storage` per the policy in the memory docs. The tier is part of the allocation, not of the class: `$drop` returns the memory to the tier it came from.
- Static attributes: `.rodata`/`.data` (immutable) or `$vmem.$tier2_dram` (mutable), see Section 5.1.
- **Cycles**: reference-counted ownership (`$shared_ptr`) leaks cycles; break them with `WeakRef` ([`std-functional-dataclasses`](../std/core/std-higher-order-functions-library.md) family) or restructure with arena indices. There is no tracing GC and no finalizer resurrection.
- Cleanup of non-memory resources (files, sockets, handles) is in `$drop`; Java's `finalize` and Python's `__del__` timing uncertainty do not exist: drop is deterministic at scope exit/last owner release.


---

# 2. GENERALIZED CONSTRUCTORS & META-BUILDERS ($build)

Vetra introduces the `$build` primitive for meta-programming, template expansion, and generalized construction.

## 2.1 Generalized Builder Pattern ($build)
- `$build`: A built-in metaprogramming construct that converts raw memory blocks, serialized schemas (JSON/Binary), or AST descriptors into strongly typed class or function instances:

```vetra
$cls: ($name <- "NetworkChannel"){
    $attr: host: str;
    $attr: port: uint16;
    $attr: is_secure: bool;

    # Generalized meta-builder constructor
    $build: (str host_ip, uint16 port_num, bool tls_enabled) {
        $cslf.host = host_ip;
        $cslf.port = port_num;
        $cslf.is_secure = tls_enabled;
        log("NetworkChannel built for: ", $cslf.host, ":", $cslf.port);
    }
}

# Invoking the builder to instantiate an object
NetworkChannel channel = NetworkChannel.$build("192.168.1.100", 8080, true);
```

## 2.2 Meta-Programming Type Synthesis
- `$build` can be invoked at compile-time to synthesize specialized structures based on target hardware topologies:

```vetra
$build: "SynthesizeAcceleratorKernel"(type: float32, width: 512);
```

---

# 3. DECLARATIVE INITIALIZATION & ASSIGNMENT CONVENTIONS ($assign)

The `$assign` primitive establishes uniform, declarative assignment semantics across classes, structs, enums, functions, and state machines.

## 3.1 Declarative Struct and Class Initialization
- `$assign`: Explicitly binds initial configurations and parameters to an entity upon creation:

```vetra
$struct: $sensor_config {
    $id: int32;
    $rate_hz: uint32;
    $gain: float32;
}

# Declarative initialization via $assign
$sensor_config cfg = $assign({
    $id: 101,
    $rate_hz: 1000,
    $gain: 2.5
});
```

## 3.2 Assignment Across State Machines & Enums
- `$assign` allows atomic parameter binding across complex structures:

```vetra
$assign(target: core_state_machine, initial_state: &$state_ready, timeout_ms: 5000);
```

---

# 4. SCOPED ENUMERATIONS ($enum)

Vetra provides strongly typed, scoped enumerations with explicit underlying bit-width specifications.

## 4.1 Enumeration Syntax & Underlying Typing
- `$enum`: Defines a named set of integral constants. By default, enums infer the smallest unsigned integer type capable of representing all variants (`uint8`, `uint16`, `uint32`):

```vetra
# Scoped enumeration with explicit uint8 underlying type
$enum: MachineState : uint8 {
    IDLE = 0,
    INITIALIZING = 1,
    PROCESSING = 2,
    PAUSED = 3,
    ERROR = 255
}

# Usage with scope resolution
MachineState current = MachineState::INITIALIZING;

if (current == MachineState::ERROR){
    intr(0x01);
}
```

## 4.2 Flag Enums & Bitmask Compositions
- Enums can represent bitwise flags for hardware control registers:

```vetra
$enum: HardwareFlags : uint16 {
    NONE        = 0x0000,
    INTERRUPT_EN= 0x0001,
    DMA_EN      = 0x0002,
    PARITY_EVEN = 0x0004,
    TURBO_MODE  = 0x0008
}

HardwareFlags config = HardwareFlags::INTERRUPT_EN | HardwareFlags::DMA_EN;
```
## 4.3 Enum Reference: Discriminants, Payload Variants, Methods and Flags

1. **Discriminants**: first variant `0` unless given; each implicit variant is previous + 1; explicit values may be any integer literal fitting the underlying type; duplicate discriminants are an error unless `@allow_alias` is given (C permits silently, Java has no values, Rust errors). The underlying type defaults to the narrowest unsigned type that holds all values (signed if a negative value occurs). `as`-casting an enum to an integer is always defined; casting an integer to an enum is **not** an `as` cast but `Enum::try_from(n) -> Result[Enum, CastErrorKind]` (invalid values never produce an out-of-range enum value, unlike C/C++).
2. **Payload (sum-type) variants**: `Variant(T1, T2)` or `Variant { field: T }`, as used by `Result`/`Option`; layout is a tag plus the largest payload; niche optimisation applies (Section 1.7 of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)). Variants may not mix explicit discriminants with payloads (the discriminant is then compiler-assigned; use `@repr(u8)` to fix the tag type).
3. **Methods and traits on enums**: `$impl: MachineState { ... }` or `$impl: Trait for MachineState`; per-variant behaviour is a `match` (exhaustive; adding a variant makes every non-wildcard `match` a compile error, which is the point). Java's constant-specific class bodies map to a `match` inside the method or to a `$sealed $cls` hierarchy when variants need different data and virtual dispatch.
4. **Iteration and names**: `MachineState::variants()` (compile-time array), `.name()` (static string, no allocation), `Enum::from_name(str) -> Option[Enum]`.
5. **Flag enums** (`$flags`/bitmask): enums whose variants are powers of two (or masks) opt in with `@derive(Flags)`; the derived operations are:

| Operation | Form | Result |
| :--- | :--- | :--- |
| union / intersection / symmetric difference | `a | b`, `a & b`, `a ^ b` | same flag type |
| complement | `~a` | `a ^ ALL` (never sets undefined bits) |
| test | `a.contains(b)`, `a.intersects(b)`, `a.is_empty()` | `bool` |
| set / clear / toggle | `a.insert(b)`, `a.remove(b)`, `a.toggle(b)` | in place |
| raw bits | `a.bits()`, `Flags::from_bits(n) -> Option[Flags]` (rejects unknown bits), `from_bits_truncate(n)` | |
| iteration | `a.iter()` yields set single-bit flags in ascending order | |

Equivalents: C `|`/`&` on `enum` or `#define` masks (no type safety), C++ `enum class` + overloaded operators or `std::bitset`, Java `EnumSet`, Python `enum.Flag`/`IntFlag`, Rust `bitflags!`. A flag enum used as a hardware register field keeps its declared underlying width (`uint16` in the example) and `@repr(C)` layout.

> **PENDING CONVENTION (R2-A3-29)**: `@derive(Flags)`, `@allow_alias`, `Enum::variants()/name()/from_name()/try_from`, and the flag method set are proposed; the operators `|`, `&`, `^`, `~` on enum values are used by the existing `HardwareFlags` example.

```vetra
$enum: Perm : uint8 { NONE = 0, READ = 1, WRITE = 2, EXEC = 4 }

$fn:"describe"(Perm p) -> str {
    $if (p.contains(Perm::READ | Perm::WRITE)) { $ret "rw"; }
    $if (p.intersects(Perm::EXEC)) { $ret "x"; }
    $ret "-";
}

$test: "flags_reject_unknown_bits" {
    assert_eq(Perm::from_bits(0b1000u), None);          # bit 3 is not a defined flag
    assert_eq(Perm::from_bits_truncate(0b1011u), Perm::READ | Perm::WRITE);
}
```


---

# 5. STATIC MEMBERS & VOID TYPING ($static, $void)

## 5.1 Static Methods & Attributes ($static)
The `$static` keyword modifies attributes and methods based on context:
1. **Inside a Class**: A `$static` method has no `$cslf` (using it there is `ERR_OOP_015`) and can be invoked directly through the class namespace without allocating an instance.
2. **Static Attributes**: Shared globally across all class instances in immutable `$vmem.$tier0_cache` or mutable `$vmem.$tier2_dram`.
3. **Before a Global / Local Variable**: Declares the variable to be completely **immutable** after initialization.

```vetra
$cls: ($name <- "MathUtils"){
    # Static shared attribute
    $static $attr: call_counter: Atomic[uint64] = Atomic::new(0u);   # race-free under hyper-async routines (Section 5.3)

    # Static method callable without instantiating class
    $static $method: "clamp"(float64 val, float64 min_val, float64 max_val) -> float64 {
        MathUtils.call_counter.fetch_add(1u);
        if (val < min_val) $ret min_val;
        if (val > max_val) $ret max_val;
        $ret val;
    }
}

# Direct static invocation
float64 clamped = MathUtils.clamp(120.0, 0.0, 100.0);
```

## 5.2 Void Function Returns & Void Pointer Typing ($void)
The `$void` keyword serves two distinct typing roles:
1. **Function / Method Return Type**: Specifies that a function does not return a value.
2. **Pointer Typing**: Specifies an untyped raw memory pointer (`void*` in `$vmem`) prior to downcasting.

```vetra
# Void return type
$fn:"reset_hardware_bus"() -> $void {
    dis-en intr;
    en intr;
    $ret;
}

# Untyped memory reference in $vmem
$ref(&$void) generic_ptr = &sensor_buffer;
```
## 5.3 Static Initialisation, Thread Safety and Hyper-Async Rules

- **Initialisation**: a `$static $attr` with a constant initialiser is placed in `.rodata`/`.data` at link time (no run-time code). One with a non-constant initialiser is initialised **lazily, exactly once, on first access**, using a once-flag (analogue of C++ function-local statics and Java class initialisation); concurrent first accesses block only the losers, as an **ASYNC** wait (a `$yield`, not an OS-thread block). A cycle (initialiser of A reads B whose initialiser reads A) is detected at run time and panics with `"static initialisation cycle: A -> B -> A"`; the compiler rejects statically provable cycles. There is **no** cross-translation-unit static-initialisation-order problem (C++ SIOF) because order is by dependency, not by link order.
- **Mutability**: a mutable `$static $attr` shared by routines is a data race unless its type is synchronised. The compiler rejects `Class.counter++` on a plain integer from code that may run on more than one routine (E3000-range concurrency diagnostic); use `Atomic[T]` or a lock type from [`std-concurrency-library.md`](../std/core/std-concurrency-library.md).
- **Per-routine state** (C++ `thread_local`, Java `ThreadLocal`, Python `threading.local`): `$routine_local $attr` (one instance per `$routine`, destroyed at routine exit). Because routines migrate between hyperthreads, thread-id-keyed state is **not** provided.
- **`$static` before a local/global variable** declares it immutable after initialisation (this document, Section 5.1 item 3); it is unrelated to storage duration.

> **PENDING CONVENTION (R2-A3-30)**: `$routine_local` is a proposed attribute modifier.


---

# 6. STATE MACHINE STRUCT-STATE INVARIANT ($stmac)

In object-oriented architectures incorporating state machines:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_standby {
    $id: 0;
    $name: "STANDBY";
    $ins_owner: "TelemetrySensor";
}

$struct: $state_active {
    $id: 1;
    $name: "ACTIVE";
    $ins_owner: "TelemetrySensor";
}

$struct: $state_meta_building {
    $id: 2;
    $name: "META_BUILDING";
    $synthesized_fields: uint16;
}

$struct: $state_decorator_wrapped {
    $id: 3;
    $name: "DECORATOR_WRAPPED";
    $wrapper_depth: uint8;
}

$struct: $state_rtti_inspected {
    $id: 4;
    $name: "RTTI_INSPECTED";
    $type_hash: uint64;
}

$struct: $state_disposed {
    $id: 5;
    $name: "DISPOSED";
    $vmem_released: bool;
}

# State machine embedded in class (statemachine / $statemachine)
$cls: ($name <- "ManagedDevice"){
    $attr: active_state: &$void;

    $build: () {
        $cslf.active_state = &$state_standby;
    }

    $method: "activate"() {
        # Atomic transition to individual state struct
        $cslf.active_state = &$state_active;
    }
}
```

---

# 7. ASYNC ROUTINE METHODS & COMPILE-TIME PIPELINED WORKER SYNTHESIS

Classes (`$cls`) natively support asynchronous methods lowered to any routine tier (`$routine`, `$micro_routine`, or `$nano_routine`) and `$build` constructors capable of synthesizing dedicated `$worker_pool` & pipelined `$pl` dispatchers per object instance:

```vetra
$cls: ($name <- "StreamProcessor") {
    $attr: pool_id: string;
    $attr: out_ch: $chan[uint64];

    $build: (string name, uint16 hyperthreads) {
        $cslf.pool_id = name;
        $worker_pool: name { $hyperthreads: hyperthreads; $threads: hyperthreads / 2; };
    }

    # Async micro-routine method bound to instance worker pool
    $async $micro_routine $method: "ingest_packet"($own $buf[PIPO:1500] frame) -> uint64 {
        $var: uint64 digest <- ~> $nano_routine:"fast_hash"(frame);
        $cslf.out_ch <- digest;
        $ret digest;
    }
}
```

---

# 8. CLASS & METHOD `$@` DECORATOR PROTOCOL (`$wrap` / `@preserve_meta`)

## 8.1 The `$wrap` Protocol

Any `$cls` implementing `$method: "$wrap"[Target](Target target) -> Target` acts as a first-class `$@` decorator just like a callable Python decorator class, preserving original class/method metadata via `@preserve_meta` and enabling zero-boilerplate attachment of `$std::routines` worker pools, channels, and pipelines onto `$cls` definitions or instantiations.
## 8.2 `$@` Decorators on Classes and Methods (Semantics)

1. A decorator is a `$cls` implementing `$method: "$wrap"[Target](Target target) -> Target`, a `$dec` block (see [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md)), or a `$fn` of type `Target -> Target`.
2. **Application order**: decorators listed top to bottom are applied **bottom to top** (the nearest one wraps first), exactly as Python; so `$@ A $@ B $cls: X` yields `A(B(X))`.
3. **Phase**: class and method decorators run at **compile time** (Phase 1 macro expansion, before type checking) unless declared `$@ runtime`; runtime wrappers that add behaviour per call are generated code, not interpreted closures, so a decorated call costs one extra direct call that the optimiser inlines.
4. `@preserve_meta` copies name, docstring (`'''...'''` first statement; kept in `$release` only with `$keep_docs`), parameter names, attributes (`@deprecated` etc.) and `$typeid` of the target to the wrapper; without it the wrapper is a distinct type.
5. A decorator may **not** change the declared type signature of a method except through the generics rules (`Target -> Target` must be the same signature up to lifetime/ownership adjustments); methods that need a different signature use a wrapper `$fn`, not a decorator (this avoids Python's untyped decorator problem).
6. Class decorators may add members (`$@derive`, `$@ DeriveError`), never remove existing ones, and cannot see members added by decorators applied outside them.
7. Execution class of a wrapped method equals that of the target; a decorator that adds waiting (retry, rate limit) must make the wrapper `$async`, which changes the caller's type to `$handle[T]` and is therefore explicit in the signature.


---

# 9. RUN-TIME TYPE INFORMATION (RTTI) & `$typeid` ON `$cls` HIERARCHIES

Unlike C—which erases variable and pointer types to raw sizes and `void*` after compilation—C++ and Vetra preserve **Run-Time Type Information (RTTI)** on polymorphic `$cls` objects so executing programs can inspect concrete object types safely at runtime via **`$typeid`**.

## 9.1 `vtable[-1]` Descriptor Slot & Zero-Overhead Layout
- Non-polymorphic `$struct` and `$cls` types (classes without virtual `$method` overrides) incur **zero RTTI per-object memory overhead**; `$typeid(obj)` resolves statically at compile time to `&TypeInfo` in `.rodata`.
- Polymorphic `$cls` hierarchies store a hidden vtable pointer whose negative-index metadata header (`vtable[-1]`) points to an immutable `.rodata` `TypeInfo` descriptor (carrying canonical name, `hash_id`, byte size/alignment, and parent offset graph).

## 9.2 Static vs Polymorphic `$typeid` Evaluation & Checked Downcasting
```vetra
$cls: ($name <- "SensorDevice") {
    $method: "sample"() -> float64 { $ret 0.0; }
}
$cls: ($name <- "LidarSensor"; $parent <- "SensorDevice") {
    $attr: rpm: uint32 = 600;
    $method: "sample"() -> float64 { $ret 42.5; }
}

$fn:"inspect_sensor"(const &SensorDevice dev) -> void {
    # Evaluates dev's vtable[-1] at runtime to identify concrete derived class:
    if ($typeid(*dev) == $typeid(LidarSensor)) {
        log("Active runtime type: ", $typeid(*dev).name());
        # Safe RTTI-checked downcast via $dyn_cast (never C-style unchecked cast)
        Result[&LidarSensor, BadCast] lidar = dyn_cast[LidarSensor](dev);
        if (lidar.is_ok()) { log("Lidar RPM = ", lidar.unwrap().rpm); }
    }
}
```
- **Null Dereference Guard**: Calling `$typeid(*null_poly_ptr)` checks for null before loading `vtable[-1]` and throws `BadTypeId` cleanly rather than crashing with undefined behavior.
## 9.3 RTTI Internals, Cost and Type Identity

| Item | Definition |
| :--- | :--- |
| `TypeInfo` | immutable `.rodata` record: `{ name: str, hash_id: uint64, size: uint32, align: uint32, parent: &TypeInfo or null, preorder: uint32, subtree_size: uint32, flags: uint16 (abstract/final/sealed/polymorphic), vtable: &VTable or null, drop: fn pointer or null }` |
| `hash_id` | 64-bit hash of the canonical type path *including generic arguments* and the package id+major version; equal types always compare equal across shared objects; collisions are checked at link time (`ERR_OOP_021`-class link diagnostic, fatal) |
| `$typeid(x)` | static: `&TypeInfo` constant. Polymorphic: `*(vptr[-1])` (one load) |
| Subtype test | `is_subtype(d, b) = (d.preorder - b.preorder) < b.subtree_size` -> `O(1)` for single inheritance (pre-order interval check, no parent-chain walk); for traits, a per-class sorted `trait_table` binary search (`O(log k)`) |
| `dyn_cast[T](x)` | `Result[&T, BadCast]`: subtype test, then `this`-pointer adjustment is `0` (single inheritance) so no pointer fix-up; null input is `Err`, never UB |
| Cost | `$typeid` equality `~1 ns`; `dyn_cast` `~2-3 ns` (one load + one compare); no allocation |
| Stripping | `$rtti: false` removes `TypeInfo` of non-polymorphic types and rejects `$typeid`/`dyn_cast` on them (`E1488`) |
| Cross-language | C++ `typeid`/`dynamic_cast` (needs `-frtti`, string-compare of `type_info::name` on some ABIs), Java `getClass()`/`instanceof`/checked casts (`ClassCastException`), Python `type()`/`isinstance()`/`issubclass()`, Rust `Any::type_id`/`downcast_ref` (`'static` only) |

Runtime *reflection by name* (Java `Class.forName`, Python `getattr`/`inspect`) is **not provided**: all introspection is compile-time (`$fields_of[T]()`, `$methods_of[T]()`, `$variants_of[E]()`, `$traits_of[T]()`); a program that needs run-time tables generates them at compile time with `$@derive` (zero cost when unused, bootstrap-friendly, no hidden metadata bloat).

> **PENDING CONVENTION (R2-A3-31)**: `$variants_of[E]()`, `$traits_of[T]()`, the `TypeInfo` field list and `$rtti` as a profile key (it is referenced by `E1488` in the existing text) are proposed completions of GAP-CONV-09.


---

# 10. TENSOR OPERATOR OVERLOADING ON CLASSES & STRUCTS

## 10.1 Tensor-Engine Operators on Classes

Custom mathematical objects, physical state representations, and domain-specific tensors can overload native linear algebra operators through the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

| Overloaded Operator | Syntax Form | Method Signature in `$cls` / `$struct` | Semantic Role |
| :--- | :--- | :--- | :--- |
| **Matrix Multiplication** | `a @ b` or `$matmul(a, b)` | `$operator: "@"(&Rhs other) -> Output` | 2D matrix multiplication or batched trailing GEMM. |
| **Elementwise Multiplication** | `a @* b` or `$elemul(a, b)` | `$operator: "@*"(&Rhs other) -> Output` | Elementwise Hadamard product with broadcasting. |
| **Tensor Product** | `a @@ b` or `$tprod(a, b)` | `$operator: "@@"(&Rhs other) -> Output` | Kronecker outer product expanding rank. |
| **Dot Product / Contraction** | `a *@ b` or `$dotprod(a, b)` | `$operator: "*@"(&Rhs other) -> Output` | Inner product, Frobenius contraction, or vector dot. |

```vetra
$cls: ($name <- "CustomMatrix") {
    $attr: rows: usize;
    $attr: cols: usize;
    $attr: buffer: Arr[float32:1024];

    # Overloading matrix multiplication @
    $operator: "@"(const &CustomMatrix other) -> CustomMatrix {
        $ret TensorEngine::dispatch_matmul($cslf, other);
    }

    # Overloading elementwise Hadamard product @*
    $operator: "@*"(const &CustomMatrix other) -> CustomMatrix {
        $ret TensorEngine::dispatch_elemul($cslf, other);
    }

    # Overloading tensor / Kronecker product @@
    $operator: "@@"(const &CustomMatrix other) -> CustomMatrix {
        $ret TensorEngine::dispatch_tprod($cslf, other);
    }

    # Overloading inner Frobenius product *@
    $operator: "*@"(const &CustomMatrix other) -> float32 {
        $ret TensorEngine::dispatch_dotprod($cslf, other);
    }
}
```



## 10.2 Complete Operator Overloading Table

Every overload is an ordinary pure method (no hidden state, no I/O); execution class: **inline, non-blocking** unless the method is `$async`. Overload resolution is by exact operand types, then by `FromError`-style `$from` implicit-widening conversions that are lossless (`uint8 -> uint32`, never `float64 -> float32`).

| Group | Operators | Method form | Notes |
| :--- | :--- | :--- | :--- |
| Arithmetic | `+ - * / % **` | `$operator: "+"(const &Rhs r) -> Out` | `**` is exponentiation; `//` floor division and `/*`, `*/` (GCF/LCM) are separate operators overloadable under the same rule |
| Unary | `-x`, `~x`, `!x` (logical not on non-`bool` is **not** overloadable) | `$operator: "neg"() -> Out` / `"~"` | |
| Bitwise / shift | `& | ^ << >>` | as arithmetic | |
| Compound assignment | `+= -= *= /= %= &= |= ^= <<= >>=` | optional `$operator: "+="(const &Rhs r)`; if absent, `a += b` lowers to `a <- a + b` | enables in-place algorithms (no temporary) |
| Comparison | `== != < <= > >=` | `"=="` and `"<"` (or a single `cmp -> Ordering`); `!=`, `>`, `<=`, `>=` are derived | `==` must be an equivalence relation, `cmp` a total order; floating-point members break totality (use `total_cmp`) |
| Index | `a[i]`, `a[i] <- v` | `$operator: "[]"(Idx i) -> &Out` and `"[]="` | bounds checking is the implementer's duty; out-of-bounds must `$panic` (never return garbage) |
| Call | `a(args)` | `$operator: "$call"(...)` | |
| Tensor/algebra | `@ @* @@ *@ %*` | Section 10 table | `%*` cross product only for `$vec` of dimension 3/7 |
| Conversion | `T::$from(x)`, `x.$into()`, `T::$try_from(x)` | `$impl: From[S] for T` / `TryFrom[S] for T` | no implicit user-defined conversions except lossless numeric widening |
| Dereference | `*x` | `$operator: "deref"` | for smart pointers; auto-deref on method call is a single step |
| Iteration | `for (x in c)` | `$trait: IntoIterator { $fn:"iter"... }` | range-for protocol |
| Context scope | `$with (r) { ... }` / `$defer` | `$drop` | scope exit calls `$drop` (replaces C++ RAII timing, Java try-with-resources, Python `__enter__/__exit__`) |
| Formatting | `f"{x}"`, `{:?}` | `Display` / `Debug` traits | |

**Never overloadable**: `&&`, `||` (short-circuit semantics), `.`, `::`, `<-`/`=`, unary `&`, `?`, `$typeid`, `as`, `sizeof`, ternary `?:` (the C++ ternary is not overloadable either); this is the union of the C++ non-overloadable set plus Vetra-specific ones.

**Reflected / right-hand operators** (Python `__radd__`): when the left operand type has no applicable overload, the compiler does *not* try the right operand's method; provide `$impl: Add[Lhs] for Rhs` explicitly (Rust model, no hidden fallback).

**Numerics and determinism**: overloaded floating-point operators on user types must preserve IEEE-754 semantics operation by operation; the optimiser may not reassociate or fuse across overloaded calls unless `@fast_math` is on the function; `@` (matmul) and `*@` follow the reduction-order guarantees of [`tensor-engine.md`](../engines/tensor-engine.md).

```vetra
$cls: ($name <- "Money") {
    $attr: cents: int64;

    $operator: "+"(const &Money other) -> Money {
        $ret Money.$build($cslf.cents.checked_add(other.cents).expect("money overflow"));   # explicit overflow policy
    }
    $operator: "=="(const &Money other) -> bool { $ret $cslf.cents == other.cents; }
    $operator: "<"(const &Money other) -> bool { $ret $cslf.cents < other.cents; }
    $operator: "+="(const &Money other) -> $void { $cslf.cents = $cslf.cents.checked_add(other.cents).expect("money overflow"); }
}
```


## 10.3 Traits in Depth (`$trait` / `$impl`)

| Feature | Rule | Upstream |
| :--- | :--- | :--- |
| Required and provided methods | `$fn:"name"() -> R;` (required; no receiver parameter, the body reaches the object through `$cslf`) / with body (default method) | Java default methods, Rust provided methods, C++ concepts + CRTP defaults |
| Supertraits | `$trait: B: A { ... }` (as `InnerProductSpace: LinearSpace`); `B` implies `A` | Java `extends`, Rust supertraits |
| Associated types / constants | `$type: Item;` / `$const N: usize;` inside a trait | Rust associated items, C++ `typename T::value_type` |
| Generic traits | `$trait: Convert[S, T]` | Rust generics, Java generic interfaces |
| Blanket impls | `$impl[T: A]: B for T` | Rust blanket impls |
| Coherence (orphan rule) | an `$impl: Trait for Type` is legal only in the package that defines `Trait` or `Type`; two impls that may overlap are rejected (`ERR_OOP_011`) | Rust orphan rule; avoids C++ ODR violations and Haskell orphan instances |
| Object safety (`dyn Trait`) | a trait is usable as `dyn Trait` only if no method has `Self` in return/argument position outside the receiver, no generic methods without `where Self: Sized`-style opt-out, and no associated consts; else `ERR_OOP_012` | Rust object safety |
| Specialisation | `$spec` (generics doc) — a more specific impl may override a blanket impl only inside one package | C++ partial specialisation, Rust (unstable) |
| Static vs dynamic dispatch | generic `[T: Trait]` monomorphises; `&dyn Trait`/`$own dyn Trait` use the vtable of Section 1.6 | Rust `impl Trait` vs `dyn Trait`, C++ templates vs virtual |
| Auto traits | `Send` (may move between routines), `Sync` (`&T` may be shared) are derived structurally; `Rc`-like single-routine types opt out | Rust `Send`/`Sync`, Java `@ThreadSafe` (documentation only) |

Mixins are expressed as traits with default methods; there is no Python-style multiple inheritance of state.

## 10.4 Generic Arguments, Indexing and Slicing: the `[...]` Disambiguation (normative, R3-2)

Owner decision R3-2: angle-bracket generics are **not** Vetra. Generic arguments are written in square brackets, the same bracket pair that Python-style indexing and slicing use. `<` and `>` are only the comparison operators and the `->` / `<-` arrows; they never open or close a generic argument list (so `a < b > c` has no generic reading, and nested closers such as `>>` cannot be mis-lexed: `$list[$list[i32]]` closes with `]]`).

| Role of `[...]` | Where it is legal | Examples |
| :--- | :--- | :--- |
| Generic arguments | directly after a type, trait, alias or generic-function name | `$list[T]`, `$dict[K, V]`, `$vec[f64, 4]`, `$mat[f64, 3, 3]`, `$poly[f64]`, `$tensor[f32, [8, 12]]`, `Result[T, E]`, `Option[T]`, `Box[dyn X]`, `Zeroizing[T]`, `CtBigUint[16]`, `$arr[u8, 64]` / `Arr[u8:64]`, `$trait: Convert[S, T]`, `$fn:"max"[T: Ord](T a, T b) -> T` |
| Generic parameter declaration | after the declared name in `$fn`, `$struct`, `$cls`, `$trait`, `$impl[...]` headers | `$struct: SpanView['a, T]`, `$fn: "pick"['a](&'a str l, &'a str r) -> &'a str`, `$impl[T: A]: B for T` |
| Indexing | directly after a value expression | `xs[i]`, `M[r, c]`, `T[b, c, .., ..]`, `names[i][j]` |
| Slicing | directly after a value expression, with `:` or a range operator | `xs[a:b]`, `xs[:n]`, `buf[0:64]`, `xs[a..b]`, `xs[a..=b]` |
| List / array literal | at the start of an expression (nothing precedes it) | `[a, b, c]`, `[0u8; 64]` (see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Section 6.7) |

**Disambiguation rules (applied by the parser in this order).**

1. **Position first.** In a *type position* (after the `:` of a declaration, a parameter type, after `->`, after `as`, in `$impl` / `$trait` / `$struct` / `$cls` headers, in `$type:` aliases, and inside another generic argument list) a `[` that follows a name is always a generic argument list. In an *expression position* a `[` that follows a value expression is an index or slice; a `[` that begins an expression is a list/array literal.
2. **Name resolution second.** In an expression position, a name followed by `[` is a generic argument list when the name resolves to a type, trait, alias or generic function (`$fn` declared with a `[...]` parameter list); it is an index when the name resolves to a value (variable, field, parameter, call result). `$list[i32]::new()` and `max[i32](a, b)` therefore take generic arguments, while `xs[i]` indexes.
3. **Statement start.** A statement that begins `Name[...]` is a declaration when the closing `]` is followed by an identifier (`Arr[int32:8] v <- [0; 8];`, `$mat[f64, 2, 2] M;`) and an expression statement otherwise (`xs[i] <- v;`, `xs[i].run();`).
4. **Argument kinds.** Inside a generic argument list each argument is parsed as a type, a `$comptime` constant expression or a lifetime according to the corresponding declared parameter (`T`, `const N: usize`, `'a`); `$vec[T, N + 1]` evaluates `N + 1` at compile time. Inside an index list every argument is a value expression, a `:` / `..` slice bound, or the ellipsis `..`.
5. **Inference, no turbofish.** Vetra has no `::<T>` call form. Generic arguments of a call are inferred from the arguments and the expected result type; explicit arguments use the same bracket form after the function name (`parse[u32](s)`), and the call parentheses follow the closing `]`.

Edge cases (all normative):

```vetra
# Type position: generic arguments (rule 1)
$var: $list[$list[i32]] grid <- $list[$list[i32]]::new();          # nested; closes with ]]
$var: $vec[f64, 3] v <- $vec[f64, 3][1.0, 2.0, 3.0];               # type, then the element literal after a fully applied type
$var: $mat[f64, 3, 3] R <- $mat[f64, 3, 3]::eye();                 # const generics, one bracket list
$arr: $name <- "frame" <- $arr[u8, 64];                            # const generic array type (also Arr[u8:64])

# Expression position: index / slice (rules 1-2)
$var: i32 first <- $list[i32]::from(raw)[0];                       # Type[T] (generic) followed by [i] (index on the call result)
$var: i32 cell  <- grid[2][3];                                     # value, then value: two indexes
$var: $list[i32] row <- grid[2][1:4];                              # index, then slice
$var: f64 e <- M[1, 2];                                            # multi-axis index

# Inference without turbofish (rule 5)
$fn:"larger"[T: Ord](T a, T b) -> T { $ret a > b ? a : b; }
$var: i64 m <- larger(3I64, 9I64);                                 # T inferred
$var: i64 n <- larger[i64](3, 9);                                  # T explicit

# Statement start (rule 3)
Arr[int32:8] samples <- [0; 8];                                    # declaration: identifier follows ]
samples[0] <- 5;                                                   # expression statement
```

**Ambiguity diagnostic.** A bracket form that rules 1-4 cannot classify (for example a name that is simultaneously a type and a value in the same scope, or a `[` after a name whose kind is unknown because the import is unresolved) is a compile error. The diagnostic is `E0601` `E_AMBIGUOUS_BRACKET` (fatal, parse band `E0600`–`E0800` of the registry, see [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 3.2 and Section 8.2), reported at the `[` with the candidate classifications (type arguments versus index/slice) and a fix-it that qualifies the name or renames the value. A `$cslf` / value shadowing a type name is therefore best avoided; rename the value.

Indexing and slicing semantics (bounds checks, `[a:b]` versus `[a..b]` ranges, ellipsis for tensors) are defined in [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 13.5 and Section 13.2 and in the container documents; this section only fixes which of the roles a `[` plays.



---

# 11. ALGEBRAIC TRAITS & METAPROGRAMMING FOR `$vec`, `$mat`, `$tensor`, `$poly`

> **Resolved (R3-2)**: generic arguments use square brackets everywhere (`LinearSpace[T]`, `$vec[f64, 3]`); angle-bracket generics are not Vetra. Disambiguation against indexing/slicing: Section 10.4. Operator declarations take no receiver parameter (R3-1); `$cslf` is the left operand inside the body.

Vetra's type system provides algebraic traits and compile-time reflection for first-class mathematical containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

```vetra eol
# Defining the LinearSpace Trait
$trait: LinearSpace[T] {
    $fn: "zero"() -> Self;
    $operator: "+"(&Self other) -> Self;
    $operator: "-"(&Self other) -> Self;
    $operator: "*"(T scalar) -> Self;
}

# Defining InnerProductSpace Trait
$trait: InnerProductSpace[T]: LinearSpace[T] {
    $operator: "*@"(&Self other) -> T; # Inner / Dot product
    $fn: "norm"() -> T {
        $ret (*@ $cslf).sqrt();
    }
}

# Defining CrossProductSpace Trait for 3D/7D Vectors
$trait: CrossProductSpace {
    $operator: "%*"(&Self other) -> Self; # Cross product
}

# Custom Quaternion Struct Overloading Linear Algebra Primitives
$struct: Quaternion {
    $field: w: f64,
    $field: v: $vec[f64, 3]
}

$impl: Quaternion {
    $fn: "new"(f64 w, $vec[f64, 3] v) -> Quaternion {
        $ret Quaternion { w: w, v: v }
    }

    # Quaternion multiplication using vector dot and cross products
    $operator: "*"(&Quaternion q2) -> Quaternion {
        $var: scalar_part <- $cslf.w * q2.w - ($cslf.v *@ q2.v)
        $var: vector_part <- (q2.v * $cslf.w) + ($cslf.v * q2.w) + ($cslf.v %* q2.v)
        $ret Quaternion::new(scalar_part, vector_part)
    }
}
```


---

# 12. SUPPLEMENTAL REFERENCE: OOP SEMANTICS, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 12.1 Cross-Language OOP & Metaprogramming Comparison

| Feature | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Value aggregate | `$struct` | `struct` | `struct` | `@dataclass` | `struct` | `record` / class |
| Polymorphic class | `$cls` (`$attr`, `$method`, `$cslf`) | manual vtable | `class` (`virtual`) | `class` | `struct` + `impl` + `dyn Trait` | `class` |
| Interface / contract | `$trait` + `$impl` | function-ptr struct | concepts / pure virtual | `Protocol` / `ABC` | `trait` + `impl` | `interface` |
| Self reference | `$cslf` (in `$cls` and `$impl` bodies; never a parameter) | explicit `T* self` | `this` | `self` | `self` / `&self` / `&mut self` | `this` |
| Constructor / Destructor | `$init` / `$build` & `$drop` | manual | `T()` / `~T()` | `__init__` / `__del__` | `new()` / `Drop::drop` | `T()` / `AutoCloseable` |
| Privacy / Encapsulation | `$_` (non-inheritable), `_$` (internal) | `static` / opaque ptr | `public`/`protected`/`private` | `_x` / `__x` | `pub` / `pub(crate)` / private | `public`/`protected`/`private` |
| RTTI & downcast | `$typeid`, `dyn_cast[T]` (`vtable[-1]`) | None | `typeid`, `dynamic_cast` | `type()`, `isinstance()` | `Any::type_id`, `downcast_ref` | `getClass()`, `instanceof` |
| Generics / Templates | `[T, N]` square-bracket arguments (Section 10.4), `$template`, `$spec` | `_Generic` / macros | `template<...>` | `Generic[T]` | `<T: Trait>` | `<T extends ...>` (erased) |
| Compile-time reflection | `$comptime` + `$fields_of[T]()` / `$methods_of[T]()` + `$@derive(...)` | `_Generic` | `std::meta` (C++26) / type traits | Runtime `inspect` | Proc macros | Annotation processors |
| Inheritance control | `$abstract`, `$override`, `$final`, `$sealed ... $permits` | None | `virtual = 0`, `override`, `final` | `@abstractmethod`, `@override`, `@final` | Trait bounds / sealed pattern | `abstract`, `@Override`, `final`, `sealed` |

### Virtuality & Inheritance Modifiers (`$abstract`, `$override`, `$final`, `$sealed`) (`GAP-CONV-08`)

> **PENDING CONVENTION (GAP-CONV-08 / R2-A3-28)**: `$abstract`, `$override`, `$final`, `$sealed ... $permits` and the symbolic diagnostics `ERR_OOP_001`..`ERR_OOP_009` are a proposed completion; they are not yet defined by the normative keyword/attribute tables or the error registry (the `ERR_OOP_*` ids are module-local symbolic members to be banded under Section 8.7 of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)). The forms below are the proposal.

1. **`$abstract`**:
   - `$abstract $cls` cannot be instantiated directly (`ERR_OOP_001`, type-checker band `E1000`-range).
   - `$abstract $method` omits its body (`;`) and MUST be implemented by every concrete subclass; declaring an `$abstract $method` on a non-`$abstract` `$cls` is a compile error (`ERR_OOP_002`); a concrete subclass that leaves one unimplemented is `ERR_OOP_003`.
2. **`$override`**:
   - Marks a child `$method` as overriding an inherited virtual or `$abstract` method. If no matching base signature exists (or the base method is `$final`), compilation fails (`ERR_OOP_004` / `ERR_OOP_005`), preventing silent signature mismatches.
3. **`$final`**:
   - `$final $cls` forbids subclassing entirely (`ERR_OOP_006`) (enabling unconditional devirtualization); `$final $method` forbids subclasses from overriding that method.
4. **`$sealed` (`$permits`)**:
   - `$sealed $cls: Base $permits [SubA, SubB]` restricts inheritance strictly to the listed subclasses within the same `$pkg` (`ERR_OOP_007`), enabling exhaustive `match` checks (`ERR_OOP_008`).

```vetra
$sealed $cls: Codec $permits [JsonCodec, CborCodec] {
    $abstract $method: "encode"(payload: &[uint8]) -> $own $list[uint8];
    $final $method: "version"() -> uint32 { $ret 1u; }
}

$final $cls: JsonCodec inherits "Codec" {
    $override $method: "encode"(payload: &[uint8]) -> $own $list[uint8] {
        $ret serialize_json(payload);
    }
}
```

### Compile-Time Structural Reflection & `$derive` Protocol (`GAP-CONV-09`)

> **PENDING CONVENTION (GAP-CONV-09 / R2-A3-28 / R2-A3-31)**: `$fields_of[T]()`, `$methods_of[T]()`, `FieldInfo`/`MethodInfo`, `$derive(...)` / `$@derive(...)` and `ERR_OOP_009` are proposed, not yet normative. The spellings `$derive`, `$@derive` and `@derive` are used interchangeably in this document; the owner has to pick one (this section uses `$@derive`, the attribute-sigil form).

1. **`$fields_of[T]()` and `$methods_of[T]()`**:
   - `$comptime`-only intrinsics returning `&[FieldInfo]` and `&[MethodInfo]` (program-lifetime `.rodata` slices) for any `$struct` or `$cls` `T`.
   - `FieldInfo` exposes `{ name: str, type_id: TypeId, offset_bytes: uint64, is_public: bool, is_mutable: bool }`; `MethodInfo` exposes `{ name: str, arity: uint32, is_virtual: bool, is_abstract: bool, is_final: bool }`.
   - Calling `$fields_of[T]()` or `$methods_of[T]()` outside a `$comptime` context fails compilation (`ERR_OOP_009`); `$_` / `_$` private members remain hidden from external packages.
2. **`$derive(...)` / `$@derive(...)` Macro Protocol**:
   - `$@derive(Eq, Hash, Debug)` (or `$derive(...)`) invokes compile-time derive generators that inspect `T` via `$fields_of[T]()` and emit `$impl: Trait for T { ... }` prior to type-checking and monomorphization.

```vetra
$@derive(Eq, Hash)
$struct: PacketMeta {
    $field: seq_id: uint64;
    $field: flags: uint16;
}

$comptime $fn: "field_count"[T]() -> uint64 {
    $var: fields <- $fields_of[T]();
    $ret fields.len();
}
```

## 12.2 Lifecycle, `$drop` & Operator Overloading Rules
1. **Construction & `$drop` Order**:
   - Construction runs parent `$init` / `$build` before child fields and child body.
   - `$drop` runs in exact reverse order: child `$drop` body first, then child fields in reverse declaration order, then parent `$drop`.
2. **Overloadable vs. Non-Overloadable Operators**:
   - Overloadable via `$operator`: arithmetic (`+`, `-`, `*`, `/`, `%`, `**`), bitwise (`&`, `|`, `^`, `~`, `<<`, `>>`), comparison (`==`, `!=`, `<`, `<=`, `>`, `>=`), indexing (`[]`), call (`$call`), and tensor/algebraic (`@`, `@*`, `@@`, `*@`, `%*`).
   - **Never overloadable**: short-circuit logical `&&` / `||`, member access `.`, scope resolution `::`, assignment `<-` / `=`, and address-of `&`.
3. **Anti-Dunder Enforcement**: Inheriting `$_member` raises `E0809`; calling `obj.member_$` or copying `_$` members raises `E0810`.

## 12.3 Edge Cases & Performance Notes
- **Null Polymorphic `$typeid`**: `$typeid(*ptr)` checks for null before reading `vtable[-1]` and raises `BadTypeId` cleanly (never UB).
- **Zero-Overhead Non-Polymorphic `$cls`**: Classes without virtual/overridden methods emit no vtable pointer and resolve `$typeid(obj)` statically in `.rodata`.
- **Devirtualization**: Under `$profile: release` (`-O3` + full LTO), monomorphic call sites are devirtualized and inlined automatically.
- **RTTI Stripping**: Under `$rtti: false` (`realtime` / `size_opt`), dynamic `$typeid` and `dyn_cast` fail at compile time with `E1488`.

## 12.4 Testing Guidance
- Test `$drop` ordering under both normal return and `$panic` phase-2 unwind.
- Test `dyn_cast[Derived](base_ref)` for matching, non-matching (`Err(BadCast)`), and null-checked cases.
- Test `$cls` inheritance with `$_` and `_$` members to verify `E0809` and `E0810` are triggered as expected.

## 12.5 Python Data Model -> Vetra Mapping

Python's special methods are a closed protocol set; Vetra implements each as a **trait or operator**, never as a `__dunder__` name (dunders are engine-only; see the dunder doc):

| Python | Vetra form | Notes |
| :--- | :--- | :--- |
| `__new__` / `__init__` | `$build` (single step) | no two-phase construction; `__new__` caching/singleton -> a `$static` factory returning `$own Self` |
| `__del__` | `$drop` | deterministic |
| `__repr__` / `__str__` | `Debug` / `Display` | |
| `__bool__` | explicit `.is_empty()` / `.is_ok()` | no implicit truthiness |
| `__eq__` / `__hash__` | `==` operator / `Hash` | defining `==` without `Hash` makes the type unusable as a hash key (compile error) |
| `__lt__`, `__le__`, `__gt__`, `__ge__`, `functools.total_ordering` | `"<"` + derived others, or `Ord` | |
| `__add__`, `__sub__`, `__mul__`, `__matmul__`, `__truediv__`, `__floordiv__`, `__mod__`, `__pow__`, `__neg__`, `__invert__`, bitwise ops | `$operator` table of Section 10.2 | `__matmul__` is `@` |
| `__iadd__` etc. | `"+="` etc. | |
| `__radd__` etc. | explicit `$impl: Add[Lhs] for Rhs` | |
| `__len__`, `__contains__` | `.len()` / `.contains(x)` methods of `Collection` traits | |
| `__getitem__`, `__setitem__`, `__delitem__` | `"[]"`, `"[]="`, `.remove(k)` | |
| `__iter__` / `__next__` | `IntoIterator` / `Iterator` | generators are `$iter[T]` with `$yld` |
| `__call__` | `"$call"` operator | |
| `__enter__` / `__exit__`, `contextlib` | `$drop` + `$defer` | |
| `__getattr__`, `__getattribute__`, `__setattr__`, `__dict__`, `__slots__` | **not provided** (attributes are static); `$prop` for computed attributes; layout is always slot-like | dynamic attribute definition (`$mtd: $attr(...)` in the struct doc) is a compile-time facility |
| descriptors, `__set_name__`, `property` | `$prop`, attribute decorators | |
| `__class_getitem__`, `Generic[T]` | `[T]` generics | |
| `__init_subclass__`, metaclasses | `$@derive` and class decorators (compile-time) | no run-time class creation |
| `__instancecheck__`, `isinstance` | `dyn_cast[T]`, `$typeid` | |
| `__copy__` / `__deepcopy__`, `pickle` hooks | `Clone` / `Serialize` derive | |
| `__format__` | `Display` with format spec | |
| `__await__`, `__aiter__`, `__anext__` | `$handle[T]`, `$async` iterator | |
| `abc.ABC`, `@abstractmethod` | `$abstract` | |
| `@dataclass(frozen=True, slots=True, order=True)` | `$struct` with `@derive(Eq, Ord, Hash, Debug, Default)`; `frozen` = immutable attributes (`$static` locals / no `mut` receivers) | |

> **PENDING CONVENTION (R2-A3-32)**: the trait names in this table (`Debug`, `Display`, `Hash`, `Ord`, `IntoIterator`, `Iterator`, `Collection`) follow `$std::traits` / `$std::iter` usage in sibling docs; the dunder doc does not enumerate a standard protocol-trait list.

## 12.6 Java, C++ and Rust Concepts -> Vetra

| Concept | Java | C++ | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| Interface with default methods | `interface` + `default` | abstract class / concepts | `trait` | `$trait` with provided methods |
| Abstract class | `abstract class` | pure virtual | n/a | `$abstract $cls` |
| Anonymous class | `new I() { ... }` | lambda / local class | closure / struct | local `$cls` + `$impl`, or an anonymous `$fn` (no hidden-capture inner class) |
| Inner class with outer `this` | inner class | nested class (no outer ptr) | n/a | explicit `outer` attribute |
| `record` | `record P(int x)` | aggregate | tuple struct | `$struct` with `@derive(Eq, Hash, Debug, Clone)` |
| Sealed hierarchy | `sealed ... permits` | `std::variant` | `enum` | `$sealed ... $permits` (+ exhaustive `match`) |
| Enum with fields | `enum E { A(1) ... }` | `enum class` + table | `enum` + `impl` | payload enum or `$impl` on enum |
| `Object` methods (`equals`, `hashCode`, `toString`, `clone`, `finalize`, `wait`/`notify`) | built into root class | none | traits | traits; **no universal root class**; `wait`/`notify` -> `$std::sync` |
| `instanceof` pattern | `x instanceof T t` | `dynamic_cast` | `downcast_ref` / `match` | `match` on `$sealed`, or `dyn_cast[T]` |
| `final` field/class/method | `final` | `const`, `final` | immutable by default | `$static` locals, `$final` |
| Static init block | `static { }` | static ctor via function-local | `lazy_static`/`OnceLock` | lazy once-init (Section 5.3) |
| Instance init block | `{ }` | ctor init list | n/a | attribute default initialisers |
| Generics: erasure vs reified | erased | templates (instantiated) | monomorphised | monomorphised, `$typeid` includes type arguments |
| Annotation processing | `@Annotation`, `javax.annotation.processing` | attributes | proc macros | `$@derive`, `$comptime` |
| `virtual`/`override`/`final` | all methods virtual by default | opt-in `virtual` | trait dispatch | non-virtual by default; overriding makes a method virtual; `$override` mandatory |
| `explicit` conversions | n/a | `explicit` ctor | `From` | no implicit conversions |
| `friend` | n/a | `friend` | module privacy | `$pub(pkg)`/`$pub(super)` |
| `mutable` member | n/a | `mutable` | `Cell`/`RefCell` | interior-mutability types (`Cell`, `Atomic[T]`) in std |
| `Deref` / smart pointers | n/a | `operator->` | `Deref` | deref operator (Section 10.2) |
| `PhantomData`, `Any` | n/a | n/a | yes | `$marker[T]`-style zero-size markers in `$std::generics`; `$typeid` replaces `Any` |
| Copy elision / RVO | n/a | mandatory in C++17 | moves | returns are constructed in place (move elision is guaranteed) |

## 12.7 Diagnostics Defined by This Document (`ERR_OOP_*`)

Type-checker diagnostics of the `E1000`–`E1999` band; the symbolic ordinal ids below are names (registry Section 8.9) and are defined only here. Their numeric `E####` allocation inside the type-checker band is pending the type-checker owner (R2-A3-26); until then tooling keys on the symbolic id.

| Id | Condition |
| :--- | :--- |
| `ERR_OOP_001` | direct construction of an `$abstract $cls` |
| `ERR_OOP_002` | `$abstract $method` declared in a non-`$abstract` class |
| `ERR_OOP_003` | concrete subclass does not implement an inherited `$abstract $method` |
| `ERR_OOP_004` | `$override` without a matching base signature |
| `ERR_OOP_005` | override of a `$final $method` |
| `ERR_OOP_006` | subclassing a `$final $cls` |
| `ERR_OOP_007` | subclass of a `$sealed $cls` not listed in `$permits` (or in another package) |
| `ERR_OOP_008` | non-exhaustive `match` over a `$sealed`/enum type |
| `ERR_OOP_009` | `$fields_of`/`$methods_of`/`$variants_of`/`$traits_of` outside a `$comptime` context |
| `ERR_OOP_010` | `$derive` on a type that does not satisfy the derive's requirements (e.g. `Eq` with a `float64` field and no `@allow_float_eq`) |
| `ERR_OOP_011` | overlapping or orphan `$impl` |
| `ERR_OOP_012` | trait is not object-safe but used as `dyn Trait` |
| `ERR_OOP_013` | slicing: derived value assigned to a base-typed value |
| `ERR_OOP_014` | `$abstract` method called from a `$build` |
| `ERR_OOP_015` | `$static $method` refers to `$cslf` |
| `ERR_OOP_016` | cyclic inheritance |
| `ERR_OOP_017` | `$build` of a subclass omits a required parent `$build` call |
| `ERR_OOP_018` | duplicate attribute/method name (within a class or between a class and an inherited non-overridden member) |
| `ERR_OOP_019` | overload of a non-overloadable operator (Section 10.2) |
| `ERR_OOP_020` | decorator changes a method signature (Section 8.2) |
| `ERR_OOP_021` | `hash_id` collision between distinct types at link time (fatal) |

The inheritance-model diagnostics are defined by [`inheritance-and-composition.md`](inheritance-and-composition.md) Section 9 and listed here for the registry; their numeric codes are allocated as `E11218`..`E11226` (see the table).

| Id | Condition |
| :--- | :--- |
| `ERR_OOP_022` | `$depth` outside `0..7`, reaching past the budget, or a child descriptor that widens a parent's (Section 2.6 of the linked document) |
| `ERR_OOP_023` | a member reached past a `drop` boundary: read, call, inherit or override |
| `ERR_OOP_024` | write through a `$reach` rung that grants only `r` / `init` / `none` |
| `ERR_OOP_025` | override, or trait implementation, of a `seal`/`const`-degraded member |
| `ERR_OOP_026` | class level above `$idep:max`, or a declaration past a `refuse`/`seal` boundary |
| `ERR_OOP_027` | `$ins` / `dyn` / `$super`-relation observed across a `flatten` boundary, a `$sealed` family or an `$abstract`/`$virtual` member inside one, a generic class with `$idep:mode <- "flatten"`, or a reference converted across the cut |
| `ERR_OOP_028` | contradictory `$state` / `$share` / `$reach` combination |
| `ERR_OOP_029` | descriptor spelling or applicability error (unknown member, parameter applied to the wrong kind, non-object-safe `dyn`, `$idep`/`$iht` outside `if $pcls`/`if $chcls`) |
| `ERR_OOP_030` | a bodyless (`$abstract` or `$fn`-declared-without-a-body) method was reached by a call that the build could not resolve to a concrete override: the emitted body traps at run time instead of falling through |

`E0809` / `E0810` (anti-dunder visibility) and `E1488` (RTTI disabled) keep their numeric codes (registry Section 3.2 / 8.2).

## 12.8 Edge Cases (Additions)

| Situation | Defined outcome |
| :--- | :--- |
| Calling a virtual method from `$drop` | resolves to the class whose `$drop` is running (like C++); calling an `$abstract` one is `ERR_OOP_014` |
| `$drop` of a partially constructed object (failed `$build`) | only the attributes initialised so far are dropped, reverse order; the object's own `$drop` does not run |
| Panic inside `$build` | same as `Err`; destructors of initialised attributes run (unwind mode) |
| Copying a class with `name_$` members | such members are skipped; the copy has their default value (or the copy fails to compile if a field has no default and is not `Clone`-skipped) |
| Overriding with a covariant return type | allowed when the override's return type is a subtype and the base return is a reference/`$own` box; value returns must match exactly |
| Overloading `$method` by return type only | rejected (`ERR_OOP_018`) |
| Name clash between an attribute in the class and an inherited attribute | `ERR_OOP_018`; no shadowing |
| Interface (trait) method name clash from two traits on one class | the call must be qualified `Trait::method(&x)`; unqualified is ambiguous (error) |
| Recursion through `dyn Trait` with generics | monomorphisation depth limit `128`, then `E5000`-range "instantiation depth exceeded" |
| `$typeid` of a generic instantiation | distinct per type argument; `hash_id` includes arguments |
| `$sealed` across packages | forbidden (the hierarchy must be closed in one `$pkg`) |
| Cyclic ownership of two objects via `$shared_ptr` | leak by design; use `WeakRef` |
| Object copy of a `$cls` containing a `$handle` | `$handle` is not `Clone` (consumed on await); copy fails to compile |

## 12.9 Test and Benchmark Catalogue

```vetra
$test: "drop_order_is_reverse_of_construction_normal_and_unwind" {
    $var: Log log <- Log::new();
    {
        $var: Child c <- Child.$build(&log);                  # logs: parent-build, child-attrs, child-build
    }                                                         # logs: child-drop-body, child-attrs-reverse, parent-drop
    assert_eq(log.entries(), ["P+", "A1+", "A2+", "C+", "C-", "A2-", "A1-", "P-"]);
    log.clear();
    $var: r <- catch_unwind($lambda: $var: Child c <- Child.$build(&log); $panic("boom"););
    assert_true(r.is_err());
    assert_eq(log.entries(), ["P+", "A1+", "A2+", "C+", "C-", "A2-", "A1-", "P-"]);    # unwind runs the same sequence
}

$test: "failed_build_drops_only_initialised_attributes" {
    $var: Log log <- Log::new();
    $var: r <- Failing.$build(&log, 2u);                      # fails after the first attribute
    assert_true(r.is_err());
    assert_eq(log.entries(), ["A1+", "A1-"]);                 # no object drop entry
}

$test: "sealed_match_is_exhaustive" {
    $var: Codec c <- JsonCodec.$build();
    $var: tag <- match (c) { case JsonCodec(_): 1u, case CborCodec(_): 2u };   # adding a variant would make this a compile error
    assert_eq(tag, 1u);
}

$test: "dyn_cast_is_constant_time_and_null_safe" {
    $var: Option[&SensorDevice] none <- None;
    assert_true(dyn_cast_opt[LidarSensor](none).is_err());
    assert_true(dyn_cast[LidarSensor](&SensorDevice.$build()).is_err());
    assert_true(dyn_cast[LidarSensor](&LidarSensor.$build()).is_ok());
}

$bench: "virtual_vs_static_vs_dyn_trait_call"(iterations: 200_000_000, warmup: 1_000_000) {
    $var: uint64 acc <- 0u;
    acc = acc + static_obj.sample_u64() + base_ref.sample_u64() + dyn_ref.sample_u64();
    $std::bench::black_box(acc);          # expected ordering: static <= dyn_trait ~= virtual (< 3 ns each on x86-64 and ARM64)
}

$bench: "typeid_and_dyn_cast"(iterations: 100_000_000) {
    $std::bench::black_box(($typeid(*base_ref) == $typeid(LidarSensor)) && dyn_cast[LidarSensor](base_ref).is_ok());
}
```

> **PENDING CONVENTION (R2-A3-33)**: test/helper names used above and in Section 12.10 (`$compile_fail`, `dyn_cast_opt`, `@drop_on`, `@allow_float_eq`, `Cell`, `$marker[T]`) are proposals; `Log` is a test-local helper type, not a std item.

Test matrix: run under `--sanitize=undefined,address`; verify no vptr is emitted for non-polymorphic classes (`vetrac emit-ir` + `--print=layout`); `size_of` golden tests for `@repr(C)` classes against a C compiler's `sizeof` on x86-64 and AArch64; compile-fail tests (`$compile_fail`) for each `ERR_OOP_*` id; fuzz `$derive` on random field lists.

## 12.10 Platform and Concurrency Notes
- `vptr` and `TypeInfo` are position-independent (relative relocations) for `-C relocation-model=pic`; on ARM64 with pointer authentication (`PAC`) vtable pointers are signed (`pacda`) and authenticated on load (`autda`), and on x86-64 with CET shadow stacks virtual calls are indirect-branch-tracking compatible (`endbr64` at every virtual-method entry).
- A class value is `Send` if all its attributes are; `Sync` if `&T` access is safe from multiple routines (no non-atomic interior mutability). Hyper-async scheduling may migrate a routine between hyperthreads at any `$await`, so `$cslf` references must not be cached in thread-local storage across `$await`.
- `$drop` runs on the routine that releases the last owner; types that must be dropped on a specific hyperthread (device handles) declare `@drop_on(owner_pool)` and are dropped via a message to that pool (ASYNC).
- GPU/TPU: classes used in kernels must be `@repr(C)`, non-polymorphic, without `$drop`; virtual dispatch is not available on device targets.

## 12.11 Cross-Links
- Classes, structs & functions syntax: [`struct,classes-and-functions.md`](struct,classes-and-functions.md)
- Inheritance parameters, level ladder, degradation, composition-first forms: [`inheritance-and-composition.md`](inheritance-and-composition.md)
- Generics & templates: [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md)
- Dunder & anti-dunder rules: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
- Std traits and derive macros: [`std-utilities-library.md`](../std/core/std-utilities-library.md), [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md), [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md)
- Error model used by fallible constructors: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 1.5
- Concurrency types (`Atomic`, locks): [`std-concurrency-library.md`](../std/core/std-concurrency-library.md)
- Tensor-engine operators: [`tensor-engine.md`](../engines/tensor-engine.md)

