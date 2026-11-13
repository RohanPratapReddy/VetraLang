# END-TO-END OOP, META-PROGRAMMING & LIFECYCLE CONVENTIONS SPECIFICATION

- **NOTE**: This specification defines the complete object-oriented programming (OOP) conventions, instance mechanics, member attributes, methods, generalized meta-programming builders, declarative initialization, scoped enumerations, and static/void typing.
- **NOTE**: For exhaustive generics and templates creation (`[T, N: usize, Container[_]]`), specialization, variadics, `$template` AST blueprints, CRTP, `dyn Trait` dispatch, and `TypeList` metaprogramming, see [`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md) (`$std::generics` / `$std::templates`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. `__xxx__` variables are strictly banned inside classes and functions (engine-only Phase-0), while non-inheritable class members start with **`$_`** and internal non-object-callable/non-copyable members end with **`_$`** (combining as **`$_name_$`** to prevent accidental `__` dunders) per [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. CLASS INSTANCES & ENCAPSULATION ($cls, $ins, $attr, $method)

Vetra provides high-performance, zero-overhead object-oriented programming compiled directly to static dispatch tables and inline methods.

## 1. Instance Reference ($ins)
- `$ins`: Serves as the explicit instance reference (equivalent to `self` or `this`) inside class methods and constructors.
- All member access to encapsulated attributes and sibling methods is resolved through `$ins`.

## 2. Attribute Declarations ($attr)
- `$attr`: Declares encapsulated state fields within a class, supporting explicit type declarations, default initializers, and visibility scopes.

## 3. Method Declarations ($method)
- `$method`: Declares member functions bound to the class instance or static namespace.

```vetra
$cls: ($name <- "TelemetrySensor"){
    # Member attributes
    $attr: id: int32;
    $attr: label: str;
    $attr: calibration_factor: float64 = 1.0;
    $attr: reading_cache: Arr[float64:128];

    # Instance method using $ins
    $method: "read"(float64 raw_voltage) -> float64 {
        float64 calibrated = raw_voltage * $ins.calibration_factor;
        $ins.reading_cache[0] = calibrated;
        $ret calibrated;
    }

    # Method mutating instance state
    $method: "set_calibration"(float64 new_factor) {
        $ins.calibration_factor = new_factor;
    }
}
```

## 4. Inheritance & Object-Callout Anti-Dunder Visibility Rules (`$_`, `_$`, `$_..._$`)
To prevent class methods and attributes from ever accidentally forming `__member__` dunder names, Vetra enforces asymmetric class privacy markers replacing double underscores (see [`struct,classes-and-functions.md`](struct,classes-and-functions.md#L319-L321) and [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)):
- **Single Leading `_` / Single Trailing `_`**: Skipped automatically by `$iht::$all` (inheritance) or object copy, respectively, unless explicitly included.
- **Strict Non-Inheritable Prefix (`$_`, in place of `__`)**: Members starting with **`$_`** (e.g., `$_epoch_salt`) are completely ignored by `$all` and **strictly forbidden to be inherited** (`E0809` `E_FORBIDDEN_DOLLAR_UNDER_INHERIT`).
- **Internal Non-Object-Callable / Non-Copyable Suffix (`_$`, in place of `__`)**: Members ending with **`_$`** (e.g., `audit_kernel_$`) are internal class members completely ignored during instantiated object copy and **strictly forbidden to be called or accessed via an object** (`E0810` `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL`).
- **Combined Protection (`$_member_$`)**: Combining both yields **`$_member_$`**—never `__member__`—while Phase-0 engine-only `__xxx__` dunders remain 100% forbidden inside all classes and functions (`E0801` / `E0802`).

---

# 2. GENERALIZED CONSTRUCTORS & META-BUILDERS ($build)

Vetra introduces the `$build` primitive for meta-programming, template expansion, and generalized construction.

## 1. Generalized Builder Pattern ($build)
- `$build`: A built-in metaprogramming construct that converts raw memory blocks, serialized schemas (JSON/Binary), or AST descriptors into strongly typed class or function instances:

```vetra
$cls: ($name <- "NetworkChannel"){
    $attr: host: str;
    $attr: port: uint16;
    $attr: is_secure: bool;

    # Generalized meta-builder constructor
    $build: (str host_ip, uint16 port_num, bool tls_enabled) {
        $ins.host = host_ip;
        $ins.port = port_num;
        $ins.is_secure = tls_enabled;
        log("NetworkChannel built for: ", $ins.host, ":", $ins.port);
    }
}

# Invoking the builder to instantiate an object
NetworkChannel channel = NetworkChannel.$build("192.168.1.100", 8080, true);
```

## 2. Meta-Programming Type Synthesis
- `$build` can be invoked at compile-time to synthesize specialized structures based on target hardware topologies:

```vetra
$build: "SynthesizeAcceleratorKernel"(type: float32, width: 512);
```

---

# 3. DECLARATIVE INITIALIZATION & ASSIGNMENT CONVENTIONS ($assign)

The `$assign` primitive establishes uniform, declarative assignment semantics across classes, structs, enums, functions, and state machines.

## 1. Declarative Struct and Class Initialization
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

## 2. Assignment Across State Machines & Enums
- `$assign` allows atomic parameter binding across complex structures:

```vetra
$assign(target: core_state_machine, initial_state: &$state_ready, timeout_ms: 5000);
```

---

# 4. SCOPED ENUMERATIONS ($enum)

Vetra provides strongly typed, scoped enumerations with explicit underlying bit-width specifications.

## 1. Enumeration Syntax & Underlying Typing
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

## 2. Flag Enums & Bitmask Compositions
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

---

# 5. STATIC MEMBERS & VOID TYPING ($static, $void)

## 1. Static Methods & Attributes ($static)
The `$static` keyword modifies attributes and methods based on context:
1. **Inside a Class**: A `$static` method does not receive an `$ins` reference and can be invoked directly through the class namespace without allocating an instance.
2. **Static Attributes**: Shared globally across all class instances in immutable `$vmem.$tier0_cache` or mutable `$vmem.$tier2_dram`.
3. **Before a Global / Local Variable**: Declares the variable to be completely **immutable** after initialization.

```vetra
$cls: ($name <- "MathUtils"){
    # Static shared attribute
    $static $attr: call_counter: uint64 = 0;

    # Static method callable without instantiating class
    $static $method: "clamp"(float64 val, float64 min_val, float64 max_val) -> float64 {
        MathUtils.call_counter++;
        if (val < min_val) $ret min_val;
        if (val > max_val) $ret max_val;
        $ret val;
    }
}

# Direct static invocation
float64 clamped = MathUtils.clamp(120.0, 0.0, 100.0);
```

## 2. Void Function Returns & Void Pointer Typing ($void)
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
    $attr: active_state: &$vmem.void;

    $build: () {
        $ins.active_state = &$state_standby;
    }

    $method: "activate"() {
        # Atomic transition to individual state struct
        $ins.active_state = &$state_active;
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
        $ins.pool_id = name;
        $worker_pool: name { $hyperthreads: hyperthreads; $threads: hyperthreads / 2; };
    }

    # Async micro-routine method bound to instance worker pool
    $async $micro_routine $method: "ingest_packet"($own $buf[PIPO:1500] frame) -> uint64 {
        $var: uint64 digest <- ~> $nano_routine:"fast_hash"(frame);
        $ins.out_ch <- digest;
        $ret digest;
    }
}
```

---

# 8. CLASS & METHOD `$@` DECORATOR PROTOCOL (`$wrap` / `@preserve_meta`)

Any `$cls` implementing `$method: "$wrap"[Target](Target target) -> Target` acts as a first-class `$@` decorator just like a callable Python decorator class, preserving original class/method metadata via `@preserve_meta` and enabling zero-boilerplate attachment of `$std::routines` worker pools, channels, and pipelines onto `$cls` definitions or instantiations.

---

# 9. RUN-TIME TYPE INFORMATION (RTTI) & `$typeid` ON `$cls` HIERARCHIES

Unlike C—which erases variable and pointer types to raw sizes and `void*` after compilation—C++ and Vetra preserve **Run-Time Type Information (RTTI)** on polymorphic `$cls` objects so executing programs can inspect concrete object types safely at runtime via **`$typeid`**.

## 1. `vtable[-1]` Descriptor Slot & Zero-Overhead Layout
- Non-polymorphic `$struct` and `$cls` types (classes without virtual `$method` overrides) incur **zero RTTI per-object memory overhead**; `$typeid(obj)` resolves statically at compile time to `&TypeInfo` in `.rodata`.
- Polymorphic `$cls` hierarchies store a hidden vtable pointer whose negative-index metadata header (`vtable[-1]`) points to an immutable `.rodata` `TypeInfo` descriptor (carrying canonical name, `hash_id`, byte size/alignment, and parent offset graph).

## 2. Static vs Polymorphic `$typeid` Evaluation & Checked Downcasting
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

---

# 10. TENSOR OPERATOR OVERLOADING ON CLASSES & STRUCTS

Custom mathematical objects, physical state representations, and domain-specific tensors can overload native linear algebra operators through the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

| Overloaded Operator | Syntax Form | Method Signature in `$cls` / `$struct` | Semantic Role |
| :--- | :--- | :--- | :--- |
| **Matrix Multiplication** | `a @ b` or `$matmul(a, b)` | `$operator: "@"($ref self, &Rhs other) -> Output` | 2D matrix multiplication or batched trailing GEMM. |
| **Elementwise Multiplication** | `a @* b` or `$elemul(a, b)` | `$operator: "@*"($ref self, &Rhs other) -> Output` | Elementwise Hadamard product with broadcasting. |
| **Tensor Product** | `a @@ b` or `$tprod(a, b)` | `$operator: "@@"($ref self, &Rhs other) -> Output` | Kronecker outer product expanding rank. |
| **Dot Product / Contraction** | `a *@ b` or `$dotprod(a, b)` | `$operator: "*@"($ref self, &Rhs other) -> Output` | Inner product, Frobenius contraction, or vector dot. |

```vetra
$cls: ($name <- "CustomMatrix") {
    $attr: rows: usize;
    $attr: cols: usize;
    $attr: buffer: Arr[float32:1024];

    # Overloading matrix multiplication @
    $operator: "@"($ref self, const &CustomMatrix other) -> CustomMatrix {
        $ret TensorEngine::dispatch_matmul(self, other);
    }

    # Overloading elementwise Hadamard product @*
    $operator: "@*"($ref self, const &CustomMatrix other) -> CustomMatrix {
        $ret TensorEngine::dispatch_elemul(self, other);
    }

    # Overloading tensor / Kronecker product @@
    $operator: "@@"($ref self, const &CustomMatrix other) -> CustomMatrix {
        $ret TensorEngine::dispatch_tprod(self, other);
    }

    # Overloading inner Frobenius product *@
    $operator: "*@"($ref self, const &CustomMatrix other) -> float32 {
        $ret TensorEngine::dispatch_dotprod(self, other);
    }
}
```




---

# 11. ALGEBRAIC TRAITS & METAPROGRAMMING FOR `$vec`, `$mat`, `$tensor`, `$poly`

Vetra's type system provides algebraic traits and compile-time reflection for first-class mathematical containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

```vetra
# Defining the LinearSpace Trait
$trait: LinearSpace<T> {
    $fn: "zero"() -> Self;
    $operator: "+"($ref self, &Self other) -> Self;
    $operator: "-"($ref self, &Self other) -> Self;
    $operator: "*"($ref self, T scalar) -> Self;
}

# Defining InnerProductSpace Trait
$trait: InnerProductSpace<T>: LinearSpace<T> {
    $operator: "*@"($ref self, &Self other) -> T; # Inner / Dot product
    $fn: "norm"($ref self) -> T {
        $return: (*@ self).sqrt();
    }
}

# Defining CrossProductSpace Trait for 3D/7D Vectors
$trait: CrossProductSpace {
    $operator: "%*"($ref self, &Self other) -> Self; # Cross product
}

# Custom Quaternion Struct Overloading Linear Algebra Primitives
$struct: Quaternion {
    $field: w: f64,
    $field: v: $vec<f64, 3>
}

$impl: Quaternion {
    $fn: "new"(f64 w, $vec<f64, 3> v) -> Quaternion {
        $return: Quaternion { w: w, v: v }
    }

    # Quaternion multiplication using vector dot and cross products
    $operator: "*"($ref self, &Quaternion q2) -> Quaternion {
        $var: scalar_part <- self.w * q2.w - (self.v *@ q2.v)
        $var: vector_part <- (q2.v * self.w) + (self.v * q2.w) + (self.v %* q2.v)
        $return: Quaternion::new(scalar_part, vector_part)
    }
}
```


---

# 12. SUPPLEMENTAL REFERENCE: OOP SEMANTICS, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. Cross-Language OOP & Metaprogramming Comparison

| Feature | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Value aggregate | `$struct` | `struct` | `struct` | `@dataclass` | `struct` | `record` / class |
| Polymorphic class | `$cls` (`$attr`, `$method`, `$ins`) | manual vtable | `class` (`virtual`) | `class` | `struct` + `impl` + `dyn Trait` | `class` |
| Interface / contract | `$trait` + `$impl` | function-ptr struct | concepts / pure virtual | `Protocol` / `ABC` | `trait` + `impl` | `interface` |
| Self reference | `$ins` (in `$cls`), `self` (in `$impl`) | explicit `T* self` | `this` | `self` | `self` / `&self` / `&mut self` | `this` |
| Constructor / Destructor | `$init` / `$build` & `$drop` | manual | `T()` / `~T()` | `__init__` / `__del__` | `new()` / `Drop::drop` | `T()` / `AutoCloseable` |
| Privacy / Encapsulation | `$_` (non-inheritable), `_$` (internal) | `static` / opaque ptr | `public`/`protected`/`private` | `_x` / `__x` | `pub` / `pub(crate)` / private | `public`/`protected`/`private` |
| RTTI & downcast | `$typeid`, `dyn_cast[T]` (`vtable[-1]`) | None | `typeid`, `dynamic_cast` | `type()`, `isinstance()` | `Any::type_id`, `downcast_ref` | `getClass()`, `instanceof` |
| Generics / Templates | `[T, N]`, `$template`, `$spec` | `_Generic` / macros | `template<...>` | `Generic[T]` | `<T: Trait>` | `<T extends ...>` (erased) |
| Compile-time reflection | `$comptime` + `$fields_of[T]()` / `$methods_of[T]()` + `$@derive(...)` | `_Generic` | `std::meta` (C++26) / type traits | Runtime `inspect` | Proc macros | Annotation processors |
| Inheritance control | `$abstract`, `$override`, `$final`, `$sealed ... $permits` | None | `virtual = 0`, `override`, `final` | `@abstractmethod`, `@override`, `@final` | Trait bounds / sealed pattern | `abstract`, `@Override`, `final`, `sealed` |

### Virtuality & Inheritance Modifiers (`$abstract`, `$override`, `$final`, `$sealed`) (`GAP-CONV-08`)

1. **`$abstract`**:
   - `$abstract $cls` cannot be instantiated directly (`E1000`-range error on direct construction).
   - `$abstract $method` omits its body (`;`) and MUST be implemented by every concrete subclass; declaring an `$abstract $method` on a non-`$abstract` `$cls` is a compile error.
2. **`$override`**:
   - Marks a child `$method` as overriding an inherited virtual or `$abstract` method. If no matching base signature exists (or the base method is `$final`), compilation fails (`E1000`-range), preventing silent signature mismatches.
3. **`$final`**:
   - `$final $cls` forbids subclassing entirely (enabling unconditional devirtualization); `$final $method` forbids subclasses from overriding that method.
4. **`$sealed` (`$permits`)**:
   - `$sealed $cls: Base $permits [SubA, SubB]` restricts inheritance strictly to the listed subclasses within the same `$pkg`, enabling exhaustive `match` checks.

```vetra
$sealed $cls: Codec $permits [JsonCodec, CborCodec] {
    $abstract $method: "encode"($ins, payload: &[uint8]) -> $own $list[uint8];
    $final $method: "version"($ins) -> uint32 { $return: 1u; }
}

$final $cls: JsonCodec inherits "Codec" {
    $override $method: "encode"($ins, payload: &[uint8]) -> $own $list[uint8] {
        $return: serialize_json(payload);
    }
}
```

### Compile-Time Structural Reflection & `$derive` Protocol (`GAP-CONV-09`)

1. **`$fields_of[T]()` and `$methods_of[T]()`**:
   - `$comptime`-only intrinsics returning `&'static [FieldInfo]` and `&'static [MethodInfo]` for any `$struct` or `$cls` `T`.
   - `FieldInfo` exposes `{ name: &'static str, type_id: TypeId, offset_bytes: uint64, is_public: bool, is_mutable: bool }`; `MethodInfo` exposes `{ name: &'static str, arity: uint32, is_virtual: bool, is_abstract: bool, is_final: bool }`.
   - Calling `$fields_of[T]()` or `$methods_of[T]()` outside a `$comptime` context fails compilation (`E1000`-range); `$_` / `_$` private members remain hidden from external packages.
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
    $var: methods <- $methods_of[T]();
    $return: fields.len() + (methods.len() * 0u);
}
```

## 2. Lifecycle, `$drop` & Operator Overloading Rules
1. **Construction & `$drop` Order**:
   - Construction runs parent `$init` / `$build` before child fields and child body.
   - `$drop` runs in exact reverse order: child `$drop` body first, then child fields in reverse declaration order, then parent `$drop`.
2. **Overloadable vs. Non-Overloadable Operators**:
   - Overloadable via `$operator`: arithmetic (`+`, `-`, `*`, `/`, `%`, `**`), bitwise (`&`, `|`, `^`, `~`, `<<`, `>>`), comparison (`==`, `!=`, `<`, `<=`, `>`, `>=`), indexing (`[]`), call (`$call`), and tensor/algebraic (`@`, `@*`, `@@`, `*@`, `%*`).
   - **Never overloadable**: short-circuit logical `&&` / `||`, member access `.`, scope resolution `::`, assignment `<-` / `=`, and address-of `&`.
3. **Anti-Dunder Enforcement**: Inheriting `$_member` raises `E0809`; calling `obj.member_$` or copying `_$` members raises `E0810`.

## 3. Edge Cases & Performance Notes
- **Null Polymorphic `$typeid`**: `$typeid(*ptr)` checks for null before reading `vtable[-1]` and raises `BadTypeId` cleanly (never UB).
- **Zero-Overhead Non-Polymorphic `$cls`**: Classes without virtual/overridden methods emit no vtable pointer and resolve `$typeid(obj)` statically in `.rodata`.
- **Devirtualization**: Under `$profile: release` (`-O3` + full LTO), monomorphic call sites are devirtualized and inlined automatically.
- **RTTI Stripping**: Under `$rtti: false` (`realtime` / `size_opt`), dynamic `$typeid` and `dyn_cast` fail at compile time with `E1488`.

## 4. Testing Guidance
- Test `$drop` ordering under both normal return and `$panic` phase-2 unwind.
- Test `dyn_cast[Derived](base_ref)` for matching, non-matching (`Err(BadCast)`), and null-checked cases.
- Test `$cls` inheritance with `$_` and `_$` members to verify `E0809` and `E0810` are triggered as expected.

## 5. Cross-Links
- Classes, structs & functions syntax: [`struct,classes-and-functions.md`](struct,classes-and-functions.md)
- Generics & templates: [`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md)
- Dunder & anti-dunder rules: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
