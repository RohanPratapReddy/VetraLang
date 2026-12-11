# 0. READER'S GUIDE & TABLE OF CONTENTS

- **Scope**: this document defines the declaration/instantiation/modification surface of namespaces, `$struct`, `$fn`, `$cls`, `$enum`, `$const`, `$var`, the declarative container forms (`$list`, `$tuple`, `$dict`, `$set`, `$arr`, `$buf`, `$reg`, `$queue`, `$ht`, `$ll`, `$tree`), state machines, pipelines, routines, decorators, lambdas (`$lambda`) and lifetimes. Rule of thumb: `$` creates, `@` modifies.
- **Template spelling vs. typed spelling**: Sections 1-24 keep the original *declaration templates* (`{Name}` placeholders, untyped `out = ...`). The typed, fully specified forms are the ones in Sections 2.4-2.5, 3.4-3.6, 4.4, 5.4, 25-30 and the collections document ([`collections-and-data-structures.md`](collections-and-data-structures.md): `$own $list[int32] xs = $list:new();`, `$hash_table[K, V]`, `$queue[T]`). Both spellings denote the same types; the declarative container forms of Sections 8-18 are sugar over them (`$list: $name <- "items" <- [...]` is a named, module-scoped `$list[any]`; `$ht` = `$hash_table`, `$ll` = `$linked_list`, `$arr` = `Arr[T:N]`).
- **Receivers (R3-1, owner decision)**: methods and functions declare **no receiver parameter**. Inside a class method the instance is reached through `$cslf` (class self) and inside a function-modification body the original function value through `$fslf`; see Section 4.5. `&self`, `&mut self`, `$self_ref`, `$self`, `$ins` (removed keyword, `E0815`) and bare `self` are not Vetra and never appear in a signature or body.
- **Execution model**: every function-level construct is classified `COMPUTE`, `ASYNC` or `SYNC-GATE` in Section 3.5; nothing outside the minimal gates (top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence) is synchronous-blocking.
- **Inheritance surface (new)**: Sections 4.1 and 4.1.1-4.1.3 give the member-level inheritance parameters (`$depth`, `$degrade`, `$reach`, `$state`, `$share`, `$dispatch`), the bounded level ladder (`$idep:set|max|mode|unbounded`) and the composition fallback. The definitive site, including the composition-first forms and the hierarchical diagnostics, is [`inheritance-and-composition.md`](inheritance-and-composition.md).

| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Namespace | 17 | Linked lists |
| 2 | Struct (2.4 layout/ABI, 2.5 derives & methods) | 18 | Trees |
| 3 | Functions (3.4 parameters, 3.5 exec classes, 3.6 calling convention) | 19 | State machines |
| 4 | Classes (4.1 inheritance parameters, levels, degradation; 4.4 visibility matrix & lifecycle, 4.5 `$cslf` receiver) | 20 | Pipelines |
| 5 | Enums (5.4 representation) | 21 | Conditional logic containers |
| 6 | Constants | 22 | Logic containers |
| 7 | Variables | 23 | Signal-processing pipelines |
| 8 | Lists | 24 | Main execution block |
| 9 | Tuples | 25 | Multi-scale routines, channels, worker pools |
| 10 | Dictionaries | 26 | `$@` decorators |
| 11 | Sets | 27 | Canonical `$state_*` invariant |
| 12 | Arrays | 28 | Tensor functions |
| 13 | Buffers | 29 | Math-container generics |
| 14 | Registers | 30 | Lambdas (`$lambda`), capture modes, lifetimes, `$callable`, `$obj`, `$ins`, parameter packs (30.7) |
| 15 | Queues | 31 | Cross-language comparison, migration, edge cases, testing |
| 16 | Hash tables | | |

---

# 1. NAMESPACE

- **NOTE**: Semicolons (`;`) at line endings are optional (`EOL` segments balanced statements across compiler/interpreter/debugger), though explicit `;` remains Vetra's best practice ([constants,notations-and-operators.md](constants,notations-and-operators.md)). Furthermore, with Phase-0 **`__par_dep__ <- "on"`** (2 pseudo-parallel-concurrent $\Delta$-offset workers), `$fn`, `$cls`, `$struct`, `$trait`, `$enum`, `$stmac`, and containers may appear in **any top-to-bottom source order** without forward-declaration failures—though placing **independent declarations at the top and dependent declarations at the bottom remains strongly recommended as Best Practice** ([compilation-engine.md](../engines/compilation-engine.md)).

## 1.1 Defining a namespace

- **NOTE**: Namespace will always be defined at the top the code just after the imports.
- It can be defined as a standalone resource struct or bound explicitly to a resource configuration:

```vetra
# Method A: Top-level header namespace struct
$struct: ($name <- "{Namespace_Name}"; $type::$env:$res){
    $pu: {$type: "cpu";};
    $mem: {$type: "cpu"; $size: "1 GB";};
    $store: {$type: ""; $size: "20 GB";};
}

# Method B: Defining resource struct and binding via $use:$resource
$struct: $name <- "R1"{
    $type: $env:$resource;
    $pu: {$type: "cpu";};
    $mem: {$type: "cpu"; $size: "1 GB";};
    $store: {$type: ""; $size: "20 GB";};
}

$namespace: $name <- "test_env"{
    $use:$resource <- $struct:R1;
}
```

- **NOTE**: that these `pu`, `mem`, `store` are unique dtypes so they need `$` before them to define them and this struct is exception to define namespaces only and they cannot be used anywhere else or else language will throw error.

## 1.2 Namespace propagation and toggling

- **NOTE**: Namespaces will always propagate when imported and needs to be toggled off by:

```vetra fragment
@namespace:$default    # or

@namespace:$std    # to toggle off and set to standard namespace or

@namespace: "{New_Namespace_Name}"    # for overload the namespace
```

## 1.3 Defining elements within a namespace

- **NOTE**: The top-level namespace defined at the header of the file applies implicitly to all definitions within that file.
- Alternatively, individual elements can be explicitly scoped to a specific namespace upon creation by prefixing with `@namespace`:

```vetra fragment
# Scoping a struct to a namespace
@namespace: "{Namespace_Name}"
$struct:$name <- "{Struct_Name}"{
    int8 x1;
    float8 x2;
}

# Scoping a function to a namespace
@namespace: "{Namespace_Name}"
$fn: $name <- "{Function_Name}"(*args, **kwargs){
    $ret value;
}

# Scoping a class to a namespace
@namespace: "{Namespace_Name}"
$cls:$name <- "{Class_Name}"{
    $mtd:$init(*args, **kwargs){
        # init body
    }
}
```

## 1.4 Cross-namespace access and calling

- **NOTE**: Elements defined under a different namespace can be accessed or called using the scope resolution operator `::`:

```vetra eol
# Calling a function from another namespace
out = "{Namespace_Name}"::"{Function_Name}"(*args, **kwargs)   # or
out = $fn:"{Namespace_Name}::{Function_Name}"(*args, **kwargs)

# Instantiating a struct from another namespace
s_out = $struct: "{Namespace_Name}::{Struct_Name}"(1, 2.0)   # or
s_out = "{Namespace_Name}"::"{Struct_Name}"(1, 2.0)

# Instantiating a class from another namespace
obj = $obj:new::"{object_name}" <- $cls:$name::"{Namespace_Name}::{Class_Name}"(*args, **kwargs)   # or
obj = "{Namespace_Name}"::"{Class_Name}"(*args, **kwargs)
```

# 2. STRUCT

- **NOTE**: use `$` only when building struct for first time and `@` for modifying that struct.

## 2.1 Building a struct for first time

```vetra
# Standard data struct
$struct:$name <- "{Struct_Name}"{
    int8 x1;
    float8 x2;
    cmplx32 x3;
}

# Resource struct (used for hardware/environment definitions)
$struct: $name <- "{Resource_Struct_Name}"{
    $type: $env:$resource;
    $pu: {$type: "cpu"; $cores: 8; $threads: 16;};
    $mem: {$type: "cpu"; $size: "16 GB";};
    $store: {$type: "nvme"; $size: "512 GB";};
}
```

- **NOTE**: the dtypes: `pu`, `mem`, `store` are resource types and are forbidden to use anywhere other than to define in namespaces and resource structs.

## 2.2 Modifying a struct

### a. Adding

```vetra fragment
@struct:"{Struct_Name}".add{
    str{100} x4;
    char[100] x7;
}
```

### b. Modifying

```vetra fragment
@struct:"{Struct_Name}".chg{
    x1.$dtype:set(int32); # for changing dtype
    x2.$qty <- 1000; # for changing array size
}
```

### c. Deletion

```vetra fragment
@struct: "{Struct_Name}".rm{
    x3;
    x7;
}
```

### d. Doing modification

```vetra fragment
@struct: "{Struct_Name}"
{
    $vars: (int8:x1, float16:x2, char{100}:x3, cmplx32:x4, int:x7); # write the modified struct variables here
}
```

### e. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@struct: "{Struct_Name}"
{
    $vars: (int8:x1, float16:x2, char{100}:x3, cmplx32:x4, int:x7); # write the modified struct variables here
}
```

### f. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@struct: "{Struct_Name}"
{
    $vars: (int8:x1, float16:x2, char{100}:x3, cmplx32:x4, int:x7); # write the modified struct variables here
}
```

## 2.3 Instantiating a struct

### a. Creating a struct instance

```vetra eol
out = $struct: "{Struct_Name}"(1, 3.456, 'avc', c'8+9j', 123456789) # instantiating with positional values or
out = $struct: "{Struct_Name}"(x1 <- 1, x2 <- 3.456, x3 <- 'avc') # instantiating with named arguments or
out = $struct: "{Struct_Name}" # instantiating without values

# Instantiating overloaded versions
out_v1 = $struct: "{Struct_Name}.0.0.1"(1, 3.456)
```

### b. Updating a struct instance

```vetra eol
# for updating
out <- out.x1(2); #  or
out.x1 <- 2;  # or
out.chg({x1:2})

# for adding
out <- out.add(cmplx32:x10 <- c'1+j') # or
out.add(cmplx32:x10 <- c'1+j')

# for removal
out <- out.rm(x7) # or
out.rm(x7)
```

### c. Reading and accessing struct fields

```vetra fragment
# direct field access
val1 = out.x1;  # or
val2 = out.x2;

# key-based access
val3 = out["x3"];

# inspecting struct metadata or keys
field_names = out.$keys;
field_types = out.$dtypes;

# unpacking struct values
(*values) = out;   # unpack all field values into a tuple or
{*kvs} = out;      # unpack into dictionary/key-value pairs
```

## 2.4 Memory layout, alignment & ABI of structs

- **Default layout (no `@repr`)**: fields keep declaration order for *source semantics* (positional construction, `$keys`, `$dtypes`, unpacking), but the compiler MAY reorder them in memory (descending alignment) to minimise padding. The layout is **not** a stable ABI; `size_of[S]()`, `align_of[S]()` and `offset_of(S, field)` are queryable at `$comptime`.
- **`@repr(C)`**: declaration order, C struct padding rules of the active ABI (System V x86-64, Win64, AAPCS64); required for any struct that crosses an `$extern: "C"` boundary, is memory-mapped, or is part of an on-disk/on-wire format.
- **`@repr(packed)`**: alignment capped at 1; taking `&field` of a misaligned field is rejected (`E2000`-range `MisalignedReference`); read/write by value is allowed and compiled as unaligned loads/stores (native on x86-64; `ldur`/`stur` on AArch64).
- **`@repr(soa)`**: the split (structure-of-arrays) layout on a **`$struct` only**. The struct's own value is unchanged -- `size_of[S]()`, `align_of[S]()` and every `offset_of(S, field)` are the same as without the attribute -- and what changes is the layout of an **array** of it: `Arr[S:N]` is stored as one contiguous column per field, column `k` at `sum_{j < k} size_of(field_j) * N` with type `Arr[FieldType:N]`, so `a.x` is a zero-copy view over that column and `a.x[i]` addresses the field of row `i`. `size_of[Arr[S:N]]()` stays `N * size_of[S]()`. A row is not storage in the array, so `a[i]` **gathers** the columns at `i` into a fresh value of `S`, `a[i] <- p` **scatters** it back field by field, and `for (p in a)` gathers per iteration; `a[i].x <- v` is refused (a field of a gathered copy is not a place in the array) -- write `a.x[i] <- v`. Refused on a `$cls`, a `$enum` or a generic struct, together with `@repr(C)`, `@repr(packed)` or `@align(N)`, and on a struct with internal padding (the columns must tile the value exactly). Examples and the column rules: [`inheritance-and-composition.md`](inheritance-and-composition.md) Section 8.3.
- **`@align(N)` on a struct**: raises alignment to `N` (power of two, `N <= 4096`); used for cache-line isolation (`@align(64)`; `@align(128)` on Apple Silicon) and page-aligned descriptors.
- **Scalar sizes**: `int8/uint8/char/bool` `1 B`; `int16/uint16/float16` `2 B`; `int32/uint32/float32` `4 B`; `int64/uint64/float64` `8 B`; `$tny-ptr` `1 B` (8-bit arena) or `2 B` (16-bit arena), fixed by the arena (datatypes §8.2); pointers/references `8 B` in `compact_64` addressing (`16 B` `medium_128`, `32 B` `extended_256` under the corresponding `__vmem_addrs__` mode, see the dunder doc); `cmplx-float32` `8 B`; `cmplx-float64` `16 B`; `int128`/`float128` `16 B` (align 16); sub-byte `int4/uint4/float4` occupy one byte as a scalar or field and 4 bits inside `Arr[...]`/`@repr(packed)` bit-packed arrays (two elements per byte, low nibble first); wide `int256 .. int8k`, `uint16k`, `float16k` are `N/8` bytes, aligned to `min(N/8, 64)`.
- **Zero-sized structs (ZST)**: `$struct: $state_empty {}` has size `0`, align `1`; arrays of ZSTs occupy no storage; `&zst` is a non-null dangling aligned address.
- **Niche optimisation**: `Option[&T]`, `Option[$own T]` (non-null), `Option[bool]`, `Option[enum]` use an invalid bit-pattern of the payload as `None`; `size_of[Option[&T]]() == size_of[&T]()`.
- **Field placement and `$vmem`**: a struct instance lives wherever its owner lives (stack, `$vmem` tier, `$rodata`); fields never carry their own tier. Large structs (`> 4 KiB`) are `$vmem` allocated by `$own`; small ones are passed in registers (Section 3.6).
- **Platform notes (foreign ABIs)**: x86-64 System V classifies a struct `<= 16 B` per eightbyte (INTEGER/SSE) and passes it in registers; larger goes to memory (hidden pointer for returns). Win64 passes aggregates of size 1/2/4/8 in a register and everything else by hidden reference. AAPCS64 passes composites `<= 16 B` in `x0..x7` and homogeneous floating-point aggregates (HFA, up to 4 members) in `v0..v7`; larger composites by reference. These rules apply to `$extern: "C"` calls.

```vetra
@repr(C)
$struct: PacketHeader {
    uint8  version;
    uint8  flags;
    uint16 length;
    uint32 sequence;
    uint64 timestamp_ns;
}

@repr(packed)
$struct: WireTag {
    uint8  kind;
    uint32 value;          # misaligned (offset 1): by-value access only
}

@align(64)
$struct: WorkerCounter {
    uint64 handled;
    uint64 dropped;
}

$test: "struct_layout_matches_abi" {
    assert_eq(size_of[PacketHeader](), 16u64);
    assert_eq(align_of[PacketHeader](), 8u64);
    assert_eq(offset_of(PacketHeader, sequence), 4u64);
    assert_eq(size_of[WireTag](), 5u64);
    assert_eq(align_of[WireTag](), 1u64);
    assert_eq(size_of[WorkerCounter](), 64u64);
    assert_eq(size_of[Option[&PacketHeader]](), size_of[&PacketHeader]());
}
```

## 2.5 Struct traits, derives & inherent methods

- `$@derive(PartialEq, Eq, PartialOrd, Ord, Hash, Clone, Copy, Default, Debug)` synthesises field-wise implementations in declaration order at `$comptime` (rules and float-field restrictions: [`collections-and-data-structures.md`](collections-and-data-structures.md) Section 10). `Copy` requires every field `Copy` and forbids `$drop`.
- Inherent methods are declared in `$impl: StructName { ... }` blocks; trait implementations in `$impl: Trait for StructName { ... }` (orphan rule: the trait or the type must be local to the package). Methods declare no receiver parameter; the instance is `$cslf` inside the body (Section 4.5). An `$impl` block participates in the member descriptor model of 4.1.1: its methods carry the same `$depth`/`$degrade`/`$dispatch` parameters as a class method, and a trait method that reaches deeper than its contract allows is `ERR_OOP_025` ([`inheritance-and-composition.md`](inheritance-and-composition.md) Section 5.3).
- Defaults: field defaults (`int32 state_id <- 0;`) are used by the no-argument instantiation and by `Default::default()`; named instantiation may omit defaulted fields.
- Modification: `out.chg({x1: 2})` mutates in place; to build a modified copy use `out.clone()` then mutate the clone.

```vetra
$@derive(Clone, PartialEq, Debug, Default)
$struct: Endpoint {
    str    host <- "127.0.0.1";
    uint16 port <- 8080;
    bool   tls  <- false;
}

$impl: Endpoint {
    $fn: "authority"() -> str {
        $ret $cslf.host + ":" + $cslf.port.to_str();
    }
    $fn: "with_tls"() -> Endpoint {
        $var: Endpoint e <- $cslf.clone();
        e.tls <- true;
        $ret e;
    }
}

$test: "endpoint_defaults_and_authority" {
    $var: Endpoint e <- Endpoint::default();
    assert_eq(e.authority(), "127.0.0.1:8080");
    assert(e.with_tls().tls);
}
```

# 3. FUNCTIONS

- **NOTE**: use `$` only when building function for first time and `@` for modifying that function.
- **NOTE**: Engine-only Phase-0 dunder variables (`__xxx__`) are strictly forbidden inside `$fn` and routines with zero exceptions (`E0801`); see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).

## 3.1 Building a function for first time

```vetra invalid
# Standard function
$fn: $name <- "{Function_Name}"(*args, **kwargs){
   # function body and function code
   $ret value; # or
   $ret [*values] or
   $ret (*values) or
   $ret {*values};
   # A generator/iterator function uses `$yld value;` instead (see "Return and yield keywords" below).
}

# Micro/nano level routine function
$fn: $routine:$name <- "{Routine_Name}"(*args, **kwargs){
   # low-latency routine execution
   $ret value;
}

# Asynchronous function
$async $fn: $name <- "{Async_Function_Name}"(*args, **kwargs){
   res = await some_task();
   ack res;
   $ret res;
}
```

### Return and yield keywords (normative)

| Keyword | Meaning | Notes |
| :--- | :--- | :--- |
| **`$ret`** | Canonical return: leaves the current `$fn` / `$mtd` / routine and gives its value(s) to the caller (`$ret v;`, `$ret [a, b];`, `$ret (a, b);`, `$ret {a, b};`, or bare `$ret;` for `$void`). | The only return keyword. The older spellings `ret` and `$return:` are not defined (`E0811`). |
| **`$yld`** | Canonical generator yield (Python `yield` semantics): suspends a generator/iterator `$fn`, produces one value to the consumer, and is resumable at the next pull. A `$fn` that contains `$yld` is a generator; `$ret;` inside it ends the sequence. | Bare `yld` and Python-style `yield` are not keywords: they are ordinary identifiers, and using them as a statement is `E0811`. |
| **`$yield`** | Cooperative **scheduler** yield: returns the current `$routine` / `$micro_routine` to the runqueue. Produces no value. | Different from `$yld`. See [`operations.md`](operations.md). |

```vetra
$fn:"evens"(u32 limit) -> $iter[u32] {
    $var: u32 i <- 0;
    while (i < limit) {
        $yld i;                  # produce a value, suspend, resume here on next pull
        i += 2;
    }
    $ret;                        # end of sequence
}

$routine:"worker"() {
    $yield;                      # give the CPU back to the scheduler (no value)
    $ret;
}
```

### Docstrings on functions
A triple-quoted literal that is the first statement of the function body is its docstring (`$doc`); see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.2. The same rule applies to `$mtd`, `$cls`, `$struct`, `$trait`, `$enum`, `$stmac` and modules.

## 3.2 Modifying a function

### a. bare modification directly

```vetra fragment
@fn: $name <- "{Function_Name}"
{
    @args: (*args, **kwargs)  # write the modified arguments here
    @body: {
        # updated or modified body here also can use original function output here to extend the function by calling `$fslf` which is returns original function's values on which you may work on.
        # it works like this: "value = $fslf; or out = $fslf[0:1];... so on" note that this only works at beginning of the body so they needs to be stored inside a var inside a function body.
        # same kind of `$ret` or `$yld` statements here as well.
    }
}
```

### b. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@fn: $name <- "{Function_Name}"
{
    @args: (*args, **kwargs)
    @body: {
        # updated logic for version 0.0.1
        $ret value;
    }
}
```

### c. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@fn: $name <- "{Function_Name}"
{
    @args: (*args, **kwargs)
    @body: {
        $ret value;
    }
}
```

## 3.3 Calling a Function

```vetra eol
# Standard call
out = $fn:"{Function_Name}"(*args, **kwargs) # when there are multiple modules with same name or
out = "{Function_Name}"(*args, **kwargs)

# Calling an overloaded version
out = "{Function_Name}.0.0.1"(*args, **kwargs)

# Calling with references
out = func(&(*args, **kwargs))
```

## 3.4 Parameters: types, defaults, named arguments & variadics

| Form | Syntax | Rules |
| :--- | :--- | :--- |
| Typed parameter | `uint32 limit`, `&str s`, `&mut $list[T] xs` | type first, then name; borrowed forms follow the borrow rules |
| Default value | `string sep <- " "` | evaluated **at each call** (never shared mutable state, unlike Python's definition-time defaults); a defaulted parameter may not precede a required one |
| Named argument at call | `f(limit <- 10, sep <- ",")` | the `<-` form already used for struct instantiation and `$queue:new(capacity <- 4096)`; positional arguments first; each name once (`E1000`-range `DuplicateNamedArg`) |
| Positional variadic | `...any args` or typed `...uint32 xs` | collected into a slice `&[T]`; the placeholder form `*args` used in the declaration templates of this file is equivalent |
| Keyword variadic | `**kwargs` | collected into `$dict[str, any]`; use only for forwarding wrappers; typed APIs should prefer a config `$struct` |
| Unpack at call | `f(*list, **map)` | positional / keyword expansion |
| Reference pass | `func(&(*args, **kwargs))` | passes the unpacked pack by reference |
| Compile-time pack (add-only) | `$var *args`, `$callable *func`, `$var **kwargs`; call `f({a, b}, {g, h}, {{x}, {y}}, {{}, {}})`; unpack `f(*ag, **kag)` | the shape of a pack is fixed at each call site, the function is instantiated per shape and loops over packs are unrolled (Section 30.7); runtime-length sequences use `...T xs` or containers |
| Receiver | none: no receiver parameter; `$cslf` in method bodies, `$fslf` in function-modification bodies | Section 4.5 (R3-1) |
| Lifetimes | `['a]` + `&'a T` | Section 30.2 |

- **Overloading**: Vetra has no C++-style arity/type overloading of same-named functions. `$overload <- "x.y.z"` creates a *versioned* alternative selected by `"name.x.y.z"(...)` (Sections 3.2/3.3); ad-hoc polymorphism uses generics, traits, or default/variadic parameters.
- **Evaluation order**: arguments are evaluated left to right; named arguments in written order, then bound by name.
- **Return forms**: single value, tuple (`$ret (a, b);` destructured by `(x, y) = f();`), `Result[T, E]`, `Option[T]`, `$iter[T]` (generators), `$handle[T]` (async), `!` (never; with `@noreturn`).

```vetra
$fn:"connect"(str host, uint16 port <- 443, uint32 timeout_ms <- 5000, ...str alpn) -> Result[Conn, NetError] {
    $ret Conn::open(host, port, timeout_ms, alpn);
}

$var: Result[Conn, NetError] c1 <- connect("example.org");
$var: Result[Conn, NetError] c2 <- connect("example.org", timeout_ms <- 250, "h2", "http/1.1");
```

## 3.5 Execution classes of function-level constructs

| Construct | Exec class | Behaviour |
| :--- | :-: | :--- |
| `$fn` (plain) | COMPUTE | runs on the calling routine; never parks it |
| `$async $fn` | ASYNC | returns `$handle[T]` immediately; `await h` parks only the awaiting routine; completion via `$intr`/`$intr_cycle`; `ack h` acknowledges completion |
| `$routine`/`$micro_routine`/`$nano_routine`/`$pico_routine` | ASYNC (spawn) / COMPUTE (inline call) | spawned with `~>`/`$spawn` returns a handle; a direct call runs inline |
| generator `$fn` with `$yld` | COMPUTE per pull | each pull runs to the next `$yld`; no scheduling involved |
| `$yield` | scheduler hand-off | returns the routine to the runqueue; never a `SYNC-GATE` |
| `start`/`pause`/`restart`/`hlt` (state machines, pipelines) | ASYNC | enqueue a lifecycle command; state change observed via `$intr`; `hlt` is a cooperative stop at the next stage boundary |
| `clock x` / `trigger x` | COMPUTE | advances one clock edge of one buffer/register/`$stmac` on the caller |
| `intr(v)` | ASYNC | raises a software interrupt: only the top half (ISR ack, atomic `__pipeline__` slot commit, `< 50 ns`) is synchronous (`SYNC-GATE`); the handler body is a bottom half |
| `valloc`/`vdealloc` | SYNC-GATE (page-table commit only) | the mapping commit is the TLB/page-table gate; zero-fill/population is lazy and asynchronous |
| `alloc`/`dealloc`/`calloc` | COMPUTE | slab allocator on the caller |
| `dfrag`, `gc` | ASYNC | request background defragmentation/collection (`__vmem_dfrag__` policy); awaiting returns a handle |
| `sfence` / `clwb` / `stream_store` | hardware ordering instruction | `sfence` is an ISA fence, not a scheduling event; a *durability* fence on `$tier5_storage` is the separate strict-durability `SYNC-GATE` |

```vetra
$async $fn:"fetch_and_store"(str url) -> Result[uint64, IoError] {
    $var: $handle[Bytes] body <- http_get(url);        # ASYNC
    $var: Bytes data <- await body?;
    $var: $handle[uint64] n <- storage.write_async("cache/" + url, data);
    $ret await n;
}
```

## 3.6 Calling convention (reference design) & inlining

> **PENDING CONVENTION (R2-A5-07)**: the Vetra-internal calling convention is not yet fixed by the owner; the last column is the reference design the bootstrap docs should confirm. The foreign (`$extern`) conventions are the platform ABIs and are normative.

| Aspect | x86-64 System V | x86-64 Win64 | AArch64 AAPCS64 | Vetra internal (reference) |
| :--- | :--- | :--- | :--- | :--- |
| Integer/pointer args | `rdi rsi rdx rcx r8 r9`, then stack | `rcx rdx r8 r9`, then stack | `x0..x7`, then stack | platform integer arg registers of the target |
| FP/SIMD args | `xmm0..xmm7` | `xmm0..xmm3` (position shared with ints) | `v0..v7` | same as platform |
| Return | `rax:rdx`, `xmm0:xmm1`, hidden ptr in `rdi` for MEMORY | `rax`, `xmm0`, hidden ptr in `rcx` | `x0..x1`, `v0..v3` (HFA), hidden ptr in `x8` | same; `$ret (a, b)` returned as a 2-register aggregate when `<= 16 B`, else hidden pointer |
| Callee-saved | `rbx rbp r12..r15` | `rbx rbp rdi rsi r12..r15 xmm6..xmm15` | `x19..x28`, `d8..d15` | platform set, plus a **pinned routine-context register** (`r15` on x86-64, `x28` on AArch64) holding the active `$tc` worker/routine control block |
| Stack alignment | 16 B at call | 16 B + 32 B shadow space | 16 B | 16 B; `$routine` frames are segmented (2-8 KB initial `$vmem` stack, grown by a stack-check prologue) |
| Red zone | 128 B below `rsp` | none | none | not used (async preemption safety) |
| Unwinding metadata | `.eh_frame` (DWARF CFI) | `.pdata`/`.xdata` | `.eh_frame` | two-phase unwinding tables (error document Section 4) |

- **Inlining**: `@inline`, `@inline(always)`, `@inline(never)`, `@cold` hints (directives doc); `__comp_opt__ { $inline_budget }` sets the module-wide budget. `$nano_routine` bodies marked `@tc_priority(p0)` are inlined into their dispatcher.
- **Recursion and TCO**: self tail calls are lowered to jumps in `-O2`+ when no `$drop` is pending in the frame. A guaranteed mutual-tail-call attribute is **not** provided: stack depth must be bounded by design (`$routine` stacks grow; `$micro_routine` frames are fixed at `$frame_limit` and unbounded recursion there is rejected, `E3000`-range).
- **Function pointers**: `$fn(Args...) -> R` is a value type; non-capturing lambdas coerce to it; pointer identity is unspecified (inlining/merging).
- **Variadic C calls**: `$extern: "C"` variadic functions use the platform variadic ABI (`al` = number of vector registers on System V x86-64; Apple arm64 passes variadic arguments on the stack).

# 4. CLASSES

- **NOTE**: use `$` only when building class for first time and `@` for modifying that class.
- **NOTE**: we call `method` (or `mtd`) here instead of `function`, and `attr` here instead of `variable`.
- **NOTE**: **A class can be composed by a collection of structs + functions**. Structs provide structured data records, memory layouts, and state representations, while functions provide algorithms, routines, and behavioral execution logic.

## 4.1 Building a class for first time

- **NOTE**: All the methods and attributes defined by names starting with `_` will be ignored by `$all` and needs to explicitly added if required and the ones starting with `$_` will be completely ignored and is completely forbidden to be inherited and will throw an error if trying to include it as well.
- **NOTE**: All the methods and attributes defined by names ending with `_` will be ignored while trying to copy an already instantiated class object and needs to be passed explicitly if required and the ones ending with `_$` will be completely ignored and is completely forbidden to be used by class object and also in copy of instantiated class object as they are internal class methods and attributes and will throw an error if trying to call as well.
- **NOTE**: Because non-inheritable members start with **`$_`** and internal non-object-callable members end with **`_$`**, combining both yields **`$_name_$`** rather than `__name__`—completely avoiding accidental dunder methods or attributes in classes; Phase-0 engine-only `__xxx__` dunder variables remain strictly forbidden inside classes (`E0802`) and functions (`E0801`) with zero exceptions, as defined in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).

```vetra
# a. Standalone or Parent class definition:
$cls:$name <- "{Class_Name}"{
    # statement to control inheritance depth if this class is a parent class:
    if $pcls{
        $idep:set <- 2;                 # deepest absolute level of this hierarchy (L0..L2); inherited, never raised
        $idep:max <- 7;                 # hard ceiling of the build (0..7); above it is ERR_OOP_026
        $idep:mode <- "seal";           # "refuse" (default) | "seal" | "flatten", see 4.1.3

        $iht:$mtd{;}; # to define all methods or
        $iht:$mtd::$all; # or write inside curly braces methods to be inherited no need to write $init as it will be explicitly inherited and same goes for attribute as:

        $iht:$attr{;}; # or
        $iht:$attr::$all; # or you may include both as:

        $iht::$all; # to include every method and attributes or
        $iht{;}; # or inside these curly braces.
        # only these will be inherited. Without a descriptor the depth budget applies (default 7) and the
        # ladder of 4.1.3 degrades reach with depth; the former "inheritance to everything to infinite" now
        # requires the explicit, lint-warned `$idep:unbounded;`.

        # Per-member inheritance parameters (4.1.1) - each row overrides `$iht::$all` for that member only:
        $iht:$mtd{
            "{Method_Name}" -> $depth <- 1, $degrade <- "seal", $dispatch <- "virtual";
        };
        $iht:$attr{
            attr1 -> $depth <- 1, $reach <- "r", $degrade <- "const", $state <- "$ro", $share <- "copy";
        };
    };

    # Class initialization stage (strictly for instance initialization and attributes)
    $mtd: $init(*args, **kwargs){
        $cslf.attr1 <- args[0];
        $cslf.attr2 <- kwargs["key"];
    }

    # Dynamic attribute definition stage (to define/modify/add/delete attributes)
    $mtd: $attr(*args, **kwargs){
        # runtime attribute manipulation
    }

    # Static method (does not depend on class instance, can be called directly)
    $static $mtd: $name <- "helper"(*args){
        $ret args[0] * 2;
    }

    # Instance method
    $mtd:$name <- "{Method_Name}"(*args, **kwargs){
        # method body accessing attributes via $cslf
        $ret $cslf.attr1;
    }
}

# b. Child class inheriting from a parent class:
$cls: ($name <- "{Child_Class_Name}"; $parent <- "{Parent_Class_Name}"){
    # or: $cls:$name <- "{Child_Class_Name}" inherits "{Parent_Class_Name}"{
    if $chcls{
        $iht:$mtd{;}; # to define all methods or
        $iht:$mtd::$all; # or write inside curly braces methods to be inherited no need to write $init as it will be explicitly inherited and same goes for attribute as:

        $iht:$attr{;}; # or
        $iht:$attr::$all; # or you may include both as:

        $iht::$all; # to include every method and attributes or
        $iht{;}; # or inside these curly braces.
        # a child descriptor may only NARROW what the parent granted (4.1.1); widening is ERR_OOP_022:
        $iht:$attr{ attr1 -> $depth <- 0, $reach <- "r", $degrade <- "const" };
    };

    $mtd:$init(*args, **kwargs){
        # call parent initializer:
        $super.$init(*args, **kwargs); # or $pcls.$mtd:$init(*args, **kwargs);

        # initialize child attributes:
        $cslf.child_attr <- "value";
    }

    $mtd:$name <- "{Child_Method_Name}"(*args, **kwargs){
        # call parent method:
        parent_res = $super.$mtd:"{Parent_Method}"();
        $ret parent_res;
    }
}

# c. Class composed by collection of structs + functions:

# Defining data structs for memory layout and payload
$struct: $name <- "HeaderInfo"{
    int32 packet_id;
    str protocol;
}

$struct: $name <- "PayloadData"{
    Arr[int8:1024] buffer;
    int32 length;
}

# Standalone functions providing computational logic
$fn: $name <- "calculate_checksum"(data){
    # checksum calculation routine
    $ret 0xABCD;
}

# Composing the class from collection of structs + functions
$cls: $name <- "NetworkPacket"{
    # Composed structs: providing data layout and state records
    $struct: HeaderInfo header;
    $struct: PayloadData payload;

    $mtd: $init(id, proto, buf_data){
        $cslf.header <- $struct:HeaderInfo(packet_id <- id, protocol <- proto);
        $cslf.payload <- $struct:PayloadData(buffer <- buf_data, length <- 1024);
    }

    # Composed functions: methods invoking standalone functions or embedding function logic
    $mtd: $name <- "verify"(){
        checksum = calculate_checksum($cslf.payload.buffer);
        $ret checksum == 0xABCD;
    }

    $mtd: $name <- "get_header"(){
        $ret $cslf.header;
    }
}
```

## 4.1.1 Inheritance parameters on `$attr` and `$mtd`

> The definitive site for everything in 4.1.1-4.1.3 is [`inheritance-and-composition.md`](inheritance-and-composition.md); the text below is the summary that applies to the class declaration surface. The descriptor parameters and the `$idep` budget keywords are parsed and enforced by `compl` (see that document's Section 12 for the two forms that remain unimplemented).

Inside `if $pcls` / `if $chcls`, a member row sets how far that member travels and in what state. A row overrides the `$iht::$all` default row for **that member only**; it never selects a member that `$iht` did not select, and it can never re-enable a `$_` member (`E0809` stays absolute).

| Parameter | Applies to | Values | Default | Meaning |
| :--- | :--- | :--- | :--- | :--- |
| `$depth` | `$mtd`, `$attr` | `0..7`, `$leaf`, `$all` | `$all` | levels **below the declaring class** that still reach the member; `0` = never inherited, `$leaf` = immediate child only, `$all` = the rest of the budget (`$idep:set − level of the declaring class`) |
| `$degrade` | `$mtd`, `$attr` | `"drop"`, `"seal"`, `"const"`, `"flatten"` | `"drop"` | the member's state at the first level **past** `$depth` (4.1.3) |
| `$reach` | `$attr` only | `"rw"`, `"r"`, `"init"`, `"none"` | ladder (4.1.3) | inherited write rights; `init` = writable only inside the declaring class's `$init` |
| `$state` | `$attr` only | `"$ro"`, `"$frozen"`, `"$own"`, `"$vcell"` | as declared | mutability discipline: immutable after construction, deeply immutable shared, owned/movable, or explicit interior mutability |
| `$share` | `$attr` only | `"copy"`, `"ref"` | `"copy"` | per-instance copy of the state, or an explicit shared handle; a value reaches deeper levels as a copy or by explicit reference, never by silent aliasing |
| `$dispatch` | `$mtd` only | `"static"`, `"virtual"`, `"dyn"` | `"static"` | vtable slot or not; `dyn` requires an object-safe `$trait` |

```vetra
$cls: $name <- "Account" {
    if $pcls {
        $idep:set <- 2;
        $iht:$mtd {
            deposit    -> $depth <- 1, $degrade <- "seal", $dispatch <- "virtual";
            balance_of -> $depth <- 1, $dispatch <- "static";
            audit      -> $depth <- 0;                     # never inherited
        };
        $iht:$attr {
            balance -> $depth <- 1, $reach <- "r", $degrade <- "const", $state <- "$ro";
        };
    };
    $var: uint64 balance;
    $mtd: "deposit"(uint64 amount) -> Result[uint64, LedgerError] { ... }
    $mtd: "balance_of"() -> uint64 { $ret $cslf.balance; }
    $mtd: "audit"() -> str { $ret "internal"; }
}
```

Rules (full set in the linked document):

1. **Narrowing only.** Along the capability ladder `override → seal → const → drop`, a child may move a member down but never up: it may reduce `$depth`, strengthen `$degrade`, or move `$dispatch` from `virtual` to `static`; the reverse is `ERR_OOP_022`. `flatten` is a demotion to composition (Section 7), not a rung of that ladder.
2. **`$state` wins over ad-hoc mutation.** `$state <- "$ro"` with `$reach <- "rw"` is `ERR_OOP_028`; interior mutability is `$vcell` or nothing. When `$state` is given and `$reach` is omitted, `$reach` is the highest rung that state allows (`$ro` → `init`, `$frozen` → `r`, `$own` → `rw`), not the ladder default.
3. **Order of evaluation.** sigil rules (`$_`, `_`) → `$iht` selection → `$depth` → `$degrade` → `$reach`/`$state`.
4. **Wrong kind is an error.** `$reach` on a `$mtd`, `$dispatch` on an `$attr`, an unknown member name, or `$idep`/`$iht` outside `if $pcls`/`if $chcls` is `ERR_OOP_029`.
5. **Effect on `$cslf` in the body.** A method whose effective state is `seal` still reads `$cslf` freely; a `const`-degraded attribute is read through `$cslf` but any assignment to `$cslf.<attr>` is `ERR_OOP_024`; a `drop`-degraded member is not a member at that level at all, so `$cslf.<name>` does not resolve.
6. **Visibility to `$comptime`.** `$depth_of[T, "m"]()` / `$lv_of[T]()` expose the effective values; `$methods_of[T]()` omits a `drop`-degraded member, and `is_final` / `is_mutable` reflect `seal` / `r`.

## 4.1.2 Levels of inheritance and the depth budget

A hierarchy is bounded. The level of a class relative to its root is `L0` (root), `L1` (child), `L2` (grandchild) ... up to `L7`; `L8+` is refused. `L4` and deeper is the warning zone where `inherit_depth` fires, because a hierarchy that deep is normally a trait plus a data `$struct`.

| Keyword | Meaning | Default |
| :--- | :--- | :--- |
| `$idep:set <- n` | the deepest **absolute** level of the hierarchy that participates (`L0..Ln`); inherited, a child may lower it but not raise it | `7` |
| `$idep:max <- n` | hard ceiling of the build, `n` ∈ `0..7`; a budget or a class level above it is `ERR_OOP_026` | `7` |
| `$idep:mode <- "refuse" \| "seal" \| "flatten"` | what happens at `budget + 1` | `"refuse"` |
| `$idep:unbounded;` | restores unbounded reach; legal, but `inherit_depth` reports `error` and whole-program devirtualisation of the hierarchy is disabled | off |

`$idep:set` and `$idep:max` answer different questions: `set` is the policy of *this hierarchy*, `max` is the capability of *this build*. A hierarchy may set `2` under a build ceiling of `7`; a hierarchy that sets `8` is refused even if no class is that deep.

```vetra
$cls: $name <- "Shape" {
    if $pcls {
        $idep:set <- 2;        # L0..L2 participate; L3 is the boundary
        $iht::$all;            # everything inherited; the ladder of 4.1.3 applies per level
    };
    $abstract $mtd: "area"() -> f64;
}
```

The former sentence "inheritance to everything to infinite" is superseded: unbounded reach is `$idep:unbounded` and is reported on every build.

## 4.1.3 Inheritance degradation and the composition fallback

A capability **decays as it travels down**: write rights on state, override rights on behaviour, and finally presence itself. With no descriptor at all, the ladder is:

| relative depth `d` | `$attr` reach | `$mtd` capability |
| :-: | :--- | :--- |
| 0-1 | `rw` | `override` |
| 2 | `r` | `override` |
| 3 | `r` | `seal` |
| 4 | `init` | `seal` |
| 5 | `init` | `const` |
| 6 | `none` | `const` |
| 7 | `none` | `drop` |

At the first level past a member's `$depth`, `$degrade` decides its state, and that state persists downward:

| `$degrade` | At the boundary and below | Overridable | Object bytes |
| :--- | :--- | :-: | :--- |
| `"drop"` (default) | absent from the access surface; any access is `ERR_OOP_023` | no | unchanged (the parent's bytes remain; a `drop` boundary is an access boundary, never a layout change) |
| `"seal"` | present and callable, not overridable (`ERR_OOP_025`) | no | unchanged |
| `"const"` | read-only, never written below the boundary | no | unchanged |
| `"flatten"` | demoted to a composition member + free function | no | moved into the embedded struct |

**The composition fallback.** When a hierarchy is deeper than its budget and behaviour must be preserved, `$idep:mode <- "flatten"` rewrites the class past the boundary at compile time: it becomes a `$struct` embedding the parent's state as a `parent` field at offset 0, inherited fields and methods route through that embedded value, `$super` and `$super.$init` go through it, and an inner `$virtual` member becomes a `_vh_<name>` function-pointer field. The layout is byte-identical (`sizeof` and every own-field offset), so it is a semantics-preserving restructure. Subtype tests, `dyn` upcasts, sealed families and open hierarchies refuse the rewrite across the boundary (`ERR_OOP_027`), so `flatten` is a local migration tool and never changes the meaning of a program that observes the hierarchy from outside; `vetra lint inherit_impact` reports every rewritten class on every build.

```vetra
# before: L3 over a budget of 2
$cls: "MtlsNode" ($parent <- "TlsNode") { $attr: client_ca: Cert; }

# after flatten: a struct, not a class
$struct: MtlsNode { TlsNode parent; Cert client_ca; }
$fn: "MtlsNode_handshake"(MtlsNode &n) -> Result[Session, TlsError] { ... }
$impl: MtlsNode { $mtd: "handshake"() -> Result[Session, TlsError] { $ret MtlsNode_handshake($cslf); } }
```

The call site `MtlsNode(...).handshake()` keeps its method-call spelling because the transform also emits an `$impl: MtlsNode` block whose methods forward to the generated free functions; only code that observed the *class relation* (a subtype test or a `dyn` upcast) has to change, and that case is refused up front by `ERR_OOP_027`. The composed form is the shorter spelling of the same intent and is preferred for new code: `$compose: [TlsNode];` on a `$cls`, or a plain `$struct` plus free `$fn` ([`inheritance-and-composition.md`](inheritance-and-composition.md) Sections 5 and 7).

## 4.2 Updating the class

### a. simple update

- **NOTE**: Use `$` for new methods and attributes, and `@` for updating/modifying existing ones.

```vetra fragment
@cls:$name <- "{Class_Name}"(*args, **kwargs){
    $attr: {*args, **kwargs} # define all args needed old + new ones.

    # adding a new method using $
    $mtd:$name <- "{New_Method}"(*($attr), *argsv, **kwargsv){
        # new method body
    }

    # modifying an existing method using @
    @mtd: "{Existing_Method}"(*args, **kwargs){
        # updated method body
    }

    $cslf.$init.reload($mtd::"{New_Method}") # <- now this reinitialize the updated `$init` function.
}
```

### b. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@cls:$name <- "{Class_Name}"(*args, **kwargs){
    $mtd:$name <- "{New_Method}"(*args, **kwargs){
        # new method body for v0.0.1
    }
}
```

### c. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@cls:$name <- "{Class_Name}"(*args, **kwargs){
    $mtd:$name <- "{New_Method}"(*args, **kwargs){
        # new method body for v0.0.1 in namespace
    }
}
```

## 4.3 Instantiating

### a. the class object

```vetra invalid
# Standard instantiation
$obj:new::"{object_name}" <- $cls:$name::"{Class_Name}"(*args, **kwargs)   # or
new_obj = "{Class_Name}"(*args, **kwargs)                                 # or
new_obj = $cls:{Class_Name}(*args, **kwargs)

# Calling an overloaded version
new_obj_v1 = "{Class_Name}.0.0.1"(*args, **kwargs)
```

### b. copying or assigning the class

```vetra fragment
$obj:new::"{object_name}" <- $cls:$name::"{Class_Name}"   # or
new_obj = "{Class_Name}"
```

### c. Accessing and modifying attributes on an instance object

```vetra
# reading an attribute
val = new_obj.attr1;   # or
val = $obj:new::"{object_name}".attr1;

# modifying an attribute
new_obj.attr1 <- new_val;   # or
new_obj.attr1 = new_val;

# inspecting instance attributes
all_attrs = new_obj.$attrs;
```

### d. Calling methods on an instance object

```vetra
# direct method invocation
res = new_obj.method_name(*args, **kwargs);   # or

# explicit method invocation via dispatch
res = new_obj.$mtd:"{Method_Name}"(*args, **kwargs);

# static method invocation directly on class
res = "{Class_Name}".helper(10);
```

## 4.4 Member-visibility matrix & object lifecycle

### a. Visibility sigil matrix

| Member spelling | `$iht::$all` includes it | Explicit `$iht` may include it | Copied by instance copy | Accessible as `obj.m` | Accessible as `$cslf.m` inside the class |
| :--- | :-: | :-: | :-: | :-: | :-: |
| `m` | yes | yes | yes | yes | yes |
| `_m` | no | yes (explicit) | yes | yes | yes |
| `m_` | yes | yes | no (unless passed explicitly) | yes | yes |
| `$_m` | no | **no** (`E0809`) | yes | yes | yes |
| `m_$` | yes | yes | no | **no** (`E0810`) | yes |
| `$_m_$` | no | **no** (`E0809`) | no | **no** (`E0810`) | yes |

(`__m__` is never a legal member name: `E0802`; `$_m_$` is the sanctioned replacement, see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).)

### b. Lifecycle order (normative)

1. **Construction**: allocate (stack / `$vmem` per `$own`), default-initialise attributes in declaration order, run the class `$init`; in a child class `$super.$init(...)` (or `$pcls.$mtd:$init(...)`) runs the parent `$init` **before** the child's own initialisation statements; composed `$struct` members are initialised in declaration order.
2. **Attribute stage**: `$mtd: $attr(...)` runs after `$init` and may define/modify/add/delete attributes at runtime; it is the only place dynamic attributes are legal.
3. **Destruction**: `$drop` runs child-first, then each parent up the chain; attributes are dropped in **reverse** declaration order after the user `$drop` body; a panic inside `$drop` continues dropping the remaining members then re-raises (a second panic aborts). Degradation follows the boundary (4.1.3): a `drop`-degraded member has no name below the boundary but still occupies its parent's bytes, so it is still initialised and still dropped there; a `const`-degraded attribute is initialised once by its declaring class and never written below the boundary; a `seal` at the boundary still runs the parent `$init` during construction (the seal forbids overrides, not construction).
4. **Copy**: copying an instantiated object copies attributes except those ending in `_` (unless passed explicitly) or `_$`; dynamic attributes added after construction are not copied unless listed.
5. **Move**: `$own` objects move by header transfer; a moved-from binding is inaccessible (`E0382`).
6. **Static methods**: `$static $mtd` has no `$cslf`; callable as `"Class".helper(...)` before any instance exists.
7. **Threading**: methods run on the caller; an object shared across routines must be `Sync` (`$arc`, channels, or `$frozen` data); an `$async $mtd` returns `$handle[T]` and captures `$cslf` by shared borrow unless `$move`.

```vetra
$cls:$name <- "Account" {
    $var: uint64 balance;
    $var: uint64 audit_salt_$;                 # internal, never on obj or copy

    $mtd: $init(uint64 initial) {
        $cslf.balance <- initial;
        $cslf.audit_salt_$ <- 0x5EC0;
    }

    $mtd: $drop() { log("closing account with ", $cslf.balance); }

    $mtd: $name <- "deposit"(uint64 amount) -> Result[uint64, LedgerError] {
        $cslf.balance <- $cslf.balance.checked_add(amount)?;
        $ret Ok($cslf.balance);
    }
}

$cls: ($name <- "Savings"; $parent <- "Account") {
    if $chcls { $iht::$all; };
    $mtd: $init(uint64 initial, float64 rate) {
        $super.$init(initial);                # parent first
        $cslf.rate <- rate;
    }
}
```

## 4.5 The `$cslf` Receiver and `$fslf` (normative, R3-1)

Owner decision R3-1: there is **no explicit receiver parameter** in any method or function signature. The spellings `&self`, `&mut self`, `$self_ref`, `$self`, `$ins`, `$cslf` (as a parameter) and bare `self` are all removed from signatures and parameter lists; a signature lists only the callee's own parameters.

| Name | Meaning | Where it is legal |
| :--- | :--- | :--- |
| `$cslf` | **class self**: the instance the method was invoked on (the role of Python `self`, C++/Java `this`) | in the body of every non-static `$mtd` / `$method` (including `$init`, `$build`, `$attr`, `$drop`, `$operator`, `$prop` accessors) and of methods in `$impl` blocks; `$cslf.attr`, `$cslf.method(...)`, `$ret $cslf;` |
| `$fslf` | **function self** as already defined in Section 3.2: the original (decorated / modified) function's value, available at the beginning of an `@fn` modification body (`value = $fslf;` `out = $fslf[0:1];`) | only inside `@fn` modification bodies, exactly as defined in Section 3.2; it is **not** an instance reference |

Rules:

1. **Signatures.** `$mtd: "area"() -> f64`, `$operator: "+"(const &Money other) -> Money`, `$fn: "eq"(other: &Self) -> bool;` (trait). The instance is implicit and never listed.
2. **Static methods have no `$cslf`.** A `$static $mtd` is callable as `"Class".helper(...)` before any instance exists; referring to `$cslf` inside it is rejected (`ERR_OOP_015`, see the OOP document Section 12.7).
3. **Reading and mutating.** The instance is reached the same way for every method; the signature does not say whether the method mutates. Where it matters, the method's contract text states it (for example "read-only", "mutates `balance`", "consumes the object"); the borrow checker classifies the method by how its body uses `$cslf`: read-only access, or mutating access through `$cslf` (assignment to `$cslf.field`, calling a mutating operation on a member). A mutating method needs exclusive access to the object for the duration of the call; a read-only method needs shared access. The exclusive/shared borrow rules of the safety documents apply unchanged.
4. **Consuming methods.** A method that consumes the object (the former by-value receiver) documents "consumes the object" in its contract; after the call the caller's binding is moved (`E0382` on later use).
5. **Lambdas and `$async` methods.** An `$async $mtd` returns `$handle[T]` and captures `$cslf` by shared access unless `$move` is given; a lambda written inside a method reaches `$cslf` through the ordinary capture rules of Section 30.1.
6. **No other spelling.** No other receiver spelling is defined; `$ins` is no longer a keyword (removed from the keyword table, decided 2026-11-13) and the lexer rejects it with `E0815` `E_LEGACY_RECEIVER_KEYWORD`.
  Superseded for the keyword itself (owner decision 2026-11-21): `$ins` is the class-reference keyword of `struct,classes-and-functions.md` Section 30.4 (`$ins::"Class"`, `$ins Class`). `E0815` `E_LEGACY_RECEIVER_KEYWORD` keeps its meaning for the OLD receiver use only: `$ins` written as an instance receiver parameter or as the receiver of a method body is still rejected with `E0815` (use `$cslf`); `$ins` as a class reference is valid.

**Trait method contracts and `$impl` blocks (decided 2026-11-13).** A trait method declaration states in its contract text whether implementations must be read-only or mutating; the borrow checker classifies each implementation body (read-only versus mutating access through `$cslf`) and rejects an implementation whose classification contradicts the contract. The bodies of an `$impl` block for a `$struct` use `$cslf`, exactly like class methods; no other receiver spelling exists.

### 4.5.1 Returning the instance: `$cslf` and `&$cslf` (normative, R3-RECV-03)

Owner decision R3-RECV-03 (2026-11-13): a method that hands back "the object it was called on" does so with one of two return-type spellings, both written in the **return-type position** only. (The owner's text writes the second form as `&$clsf`; this is read as a typo of `&$cslf`.) `$cslf` is never a parameter (rule 1 above) and is distinct from `Self` (the fresh-value return).

| Return type | Meaning | Cost and effect on the caller |
| :--- | :--- | :--- |
| `-> $cslf` | the instance this method was called on, **by value** | each call moves it out (non-`Copy` types) or copies it (`Copy` types). After a move the original binding is consumed: later use is `E0382`. Large objects (DataLoaders, tensors) are moved or copied at every step. |
| `-> &$cslf` | a **reference to the same instance** | no copy, identity preserved, mutation happens in place; the caller's variable stays valid, so `cmd.arg("-l"); cmd.arg("-a");` keeps compiling and `cmd.arg("-l").arg("-a")` chains in place. This replaces the former `-> &mut Self` / `-> &Self` builder returns. |
| `-> Self` | a **fresh value** of the class (`new`, `from_*`, `clone`, `with_*` producing a new object) | never the receiver; unrelated to chaining |

`-> &$cslf` does not reintroduce `&mut`: whether the access is shared or exclusive is classified by the borrow checker from the method body (R3-RECV-01), exactly as for any other method.

```vetra
$cls: "CommandBuilder" {
    $attr: args: $list[string];
    $mtd: $init() { $cslf.args <- $list[string].new(); }

    # chaining, in place: same object, no copy
    $mtd: "arg"(string a) -> &$cslf {
        $cslf.args.push(a);
        $ret &$cslf;
    }

    # by value: the caller's variable is consumed (E0382 on later use)
    $mtd: "finish"() -> $cslf {
        $cslf.args.push("--done");
        $ret $cslf;
    }

    # constructor-style: a fresh object, never the receiver
    $static $mtd: "new"() -> Self { $ret Self.$build(); }
}

CommandBuilder cmd <- CommandBuilder.new();
cmd.arg("-l").arg("-a");      # chains in place
cmd.arg("-h");                # still valid: `arg` returned a reference
CommandBuilder done <- cmd.finish();
# cmd.arg("-x");              # error E0382: `finish` returned `$cslf` by move
```

Edge cases:

1. **Temporaries.** Returning `&$cslf` from a method called on a temporary and keeping that reference past the statement (`CommandBuilder &r <- CommandBuilder.new().arg("x");`) is rejected with `E2106` `E_CSLF_REF_OUTLIVES_INSTANCE`. Using the chain inside one expression statement is fine.
2. **Lifetime.** The returned reference is tied to the instance, not to the argument references; it lives no longer than the caller's binding, and the borrow of the instance lasts as long as any reference derived from it is live (aliasing XOR mutability, `E0502`).
3. **`$async` and `$handle`.** `$async $mtd ... -> $handle[&$cslf]` is allowed only when the caller keeps the instance alive until the handle is awaited; otherwise `E2106`. `$async ... -> $handle[$cslf]` moves the instance into the task (the original is consumed).
4. **`$move` and lambdas.** `$move` of the instance after `-> &$cslf` while the reference is live is `E0382` use after move as usual. A lambda written in the body that returns `&$cslf` must capture the instance with `$move` if it escapes the frame (`E2105`); a non-escaping lambda reaches `$cslf` by ordinary capture.
5. **Trait methods.** A trait method may declare `-> &$cslf` or `-> $cslf`; every implementation must return the same form (`$cslf` in a trait denotes the implementing type). A trait that must return the implementor as a fresh value uses `Self`.
6. **Static methods** have no instance: `-> $cslf` / `-> &$cslf` on a `$static $mtd` is rejected (same rule as rule 2, `ERR_OOP_015`).
7. **Copy versus move.** `-> $cslf` on a `Copy` type copies; on every other type it moves. A chain `a.f().g()` where `f` returns `$cslf` by value therefore works only because the temporary is consumed by `g`.

| Language | Return the receiver in place | Return the receiver by value | Vetra |
| :--- | :--- | :--- | :--- |
| Rust | `&mut Self` / `&Self` | `self` -> `Self` | `&$cslf` / `$cslf` |
| C++ | `return *this;` as `T&` | `return *this;` as `T` (copy) | `&$cslf` / `$cslf` |
| Java | `return this;` (always a reference) | clone | `&$cslf` / `$cslf` |
| Python | `return self` (always a reference) | `copy.copy(self)` | `&$cslf` / `$cslf` |

# 5. ENUMS

- **NOTE**: use `$` only when building enum for first time and `@` for modifying that enum.

## 5.1 Building an enum for first time

```vetra
$enum:$name <- "{Enum_Name}"{
    MEMBER_1 <- 0;
    MEMBER_2 <- 1;
    MEMBER_3 <- 2;
    # or auto-incremented / default values:
    MEMBER_A;
    MEMBER_B;
    MEMBER_C;
}
```

- **NOTE**: Enums can also be explicitly typed (e.g. `str`, `int32`):

```vetra
$enum: ($name <- "{Enum_Name}"; $dtype: str){
    STATUS_OK <- "OK";
    STATUS_WARN <- "WARN";
    STATUS_ERR <- "ERROR";
}
```

## 5.2 Modifying an enum

### a. Adding

```vetra fragment
@enum:"{Enum_Name}".add{
    MEMBER_4 <- 3;
    MEMBER_D;
}
```

### b. Deletion

```vetra fragment
@enum:"{Enum_Name}".rm{
    MEMBER_2;
    MEMBER_B;
}
```

### c. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@enum: "{Enum_Name}"{
    MEMBER_1 <- 10;
    MEMBER_2 <- 20;
}
```

### d. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@enum: "{Enum_Name}"{
    MEMBER_1 <- 10;
    MEMBER_2 <- 20;
}
```

## 5.3 Accessing and using an enum

```vetra
# member value access
val = "{Enum_Name}"::MEMBER_1;   # or
val = $enum:"{Enum_Name}"::MEMBER_1;

# checking member existence
exists = "{Enum_Name}".has("MEMBER_1");

# getting all members or values
all_members = "{Enum_Name}".$all;
all_names = "{Enum_Name}".$keys;
all_values = "{Enum_Name}".$values;
```

## 5.4 Enum representation, discriminants & conversions

- **Underlying type**: `$enum: Name : u16 { ... }` (as used by every error enum) fixes the discriminant type; the default is the smallest unsigned type that holds all discriminants (`u8` for `<= 256` members), or `i32` when a negative discriminant is present. `($dtype: str)` string-valued enums store an interned id in the same integer slot and the string in a static table; `==` compares ids.
- **Discriminant rules**: explicit values may be sparse; omitted members continue from the previous value + 1 (first = 0); duplicates are rejected (`E1000`-range `DuplicateDiscriminant`) unless the enum is an alias set; discriminants must fit the underlying type.
- **Error enums** carry `@error_band("E####..E####")` and absolute discriminants inside the band (band diagnostics `E1100`..`E1119`; error document Section 8.5).
- **Conversions** (generated): `Name::from_discr(d) -> Option[Name]` (`None` for unknown), `Name::try_from(d) -> Result[Name, EnumError]`, `n as u16`, `Name::values() -> &[Name]` (declaration order), `Name::names() -> &[str]`, `n.name() -> str`. Casting an arbitrary integer to an enum with `as` is rejected (`E1000`-range); use `from_discr`.
- **Exhaustiveness**: `$match` over an enum must cover every member or contain `_`.
- **Layout**: C-like enums are the underlying integer; `@repr(C)` forces an `int`-sized discriminant for FFI; payload-carrying enums (`Option[T]`, `Result[T, E]`) are tag + max(payload) with niche packing.
- **Bit sets of members**: use `$set[Name]` (dense bitset form, [`collections-and-data-structures.md`](collections-and-data-structures.md) Section 3.3); no separate flag-enum construct is defined.

```vetra
$enum: LinkState : u8 {
    DOWN     = 0,
    TRAINING = 1,
    UP       = 2
}

$fn:"parse_link_state"(uint8 raw) -> Result[LinkState, EnumError] {
    $ret LinkState::try_from(raw);
}

$test: "enum_roundtrip_and_unknown" {
    assert_eq(LinkState::from_discr(1u8), Some(LinkState::TRAINING));
    assert_eq(LinkState::from_discr(9u8), None);
    assert_eq(LinkState::UP as u8, 2u8);
    assert_eq(LinkState::values().len(), 3u64);
}
```

# 6. CONSTANTS

- **NOTE**: use `$` only when defining a constant for first time and `@` for modifying that constant.
- **NOTE**: constants are immutable once assigned and cannot be reassigned with regular assignment (`=`, `<-`). Modification requires `@const`.

## 6.1 Defining a constant for first time

```vetra
# untyped or inferred constant
$const: $name <- "{Const_Name}" <- {Value};   # or

# explicitly typed constant
$const: int32:MAX_CONNECTIONS <- 1024;
$const: float32:PI <- 3.14159;
$const: str:DEFAULT_HOST <- "localhost";
$const: cmplx32:UNIT_PHASOR <- c'0+1j';
```

## 6.2 In-Place Immutability Conversion

- Existing mutable variables can be converted into constants in-place:

```vetra
float pie = pi;
$const: pie;   # forcefully converts the variable to an immutable version
```

## 6.3 Modifying a constant

### a. Simple modification

```vetra fragment
@const: "{Const_Name}" <- {New_Value};   # or
@const: int32:MAX_CONNECTIONS <- 2048;
```

### b. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@const: "{Const_Name}" <- {New_Value};
```

### c. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@const: "{Const_Name}" <- {New_Value};
```

## 6.4 Accessing a constant

```vetra
# direct access
val = "{Const_Name}";   # or
val = $const:"{Const_Name}";

# cross-namespace access
val = "{Namespace_Name}"::"{Const_Name}";   # or
val = $const:"{Namespace_Name}::{Const_Name}";
```

## 6.5 Constant evaluation rules

- `$const` initialisers must be `$comptime`-evaluable: literals, other `$const`s, `size_of`/`align_of`, arithmetic/bit operations, string concatenation, pure `$comptime $fn` calls; no I/O, no runtime allocation, no reads of `$var`.
- A `$const` of a non-`Copy` type (`str`, `$list`) is placed in `$rodata` and is `$frozen`; reading it yields a shared borrow with `'static` lifetime.
- `$const` vs `$comptime`: a `$const` is a named immutable *value*; `$comptime` marks code or blocks that execute during compilation; a `$const` may be computed by `$comptime` code.
- Overflow in a constant expression is a compile error (`E1000`-range), never a wrap, regardless of `$release`/`$dev` profile.
- Array lengths, `$struct` field `$qty` sizes, generic `const N` arguments and `@align(N)` take `$const` expressions of integer type.
- Cross-language: C `constexpr`/`#define`, C++ `constexpr`/`consteval`, Rust `const`/`const fn`, Java `static final` (compile-time constants inline), Python none (convention).

```vetra
$const: uint64:PAGE <- 4096u64;
$const: uint64:RING_BYTES <- 64u64 * PAGE;
$const: str:BANNER <- "node-" + "alpha";

$comptime $fn:"crc_table_entry"(uint32 n) -> uint32 {
    $var: uint32 c <- n;
    for (k in 0..8) { c <- if ((c & 1u32) != 0u32) { 0xEDB88320u32 ^ (c >&s 1) } else { c >&s 1 }; }
    $ret c;
}
$const: uint32:CRC0 <- crc_table_entry(1u32);          # evaluated at compile time
```

# 7. VARIABLES

- **NOTE**: use `$` only when defining a variable for first time and `@` for modifying that variable's properties.
- **NOTE**: `$var` represents mutable variables. Constants are a strict subset of variables.

## 7.1 Defining a variable for first time

### a. Standard variable declarations

```vetra fragment
# Untyped / type-inferred variables
$var: $name <- "counter" <- 0;
$var: $name <- "label" <- "node-01";

# Explicitly typed variables (scalar data types from int4 to int8k, uint4 to uint16k, float4 to float16k, char, str, complex)
int32 count = 0;
float64 rate <- 0.05;
str node_id <- "worker-1";
cmplx-float32 impedance <- c'10.5+2.1j';

# Group and directional assignments
a <- 10;               # Left single assignment
10 -> a;               # Right single assignment
(a, b, c) <-- (1, 2, 3);    # Left group assignment
(1, 2, 3) --> (a, b, c);    # Right group assignment
((a, b), (c, d)) <--- ((1, 2), (3, 4)); # Left collection of groups assignment
```

### b. Memory and Pointer Variables

```vetra fragment
# Address-of and pointer dereference
int32 x <- 100;
&x;                    # Memory address location of x
*ptr;                  # Pointer dereference of ptr

# Pointer relationship operators
ptr1 <-=> var1;        # ptr1 is pointer to var1
var1 <=-> ptr1;        # var1 is pointed to by ptr1
ptr1 <==> ptr2;        # mutual pointers pointing to each other
ref1 <&-> var1;        # ref1 address reference to var1
var1 <-&> ref1;        # var1 address reference to ref1

# Dynamic memory allocation
ptr = alloc(int32, 1024);     # dynamic memory allocation
vptr = valloc(4096);          # page-aligned virtual memory
dealloc(ptr);                 # free allocated memory
tny-ptr tptr = &x;            # memory-efficient constrained tiny pointer
```

## 7.2 Modifying a variable

```vetra fragment
# In-place value modification
count <- count + 1;
rate <- 0.10;

# Changing variable attributes / data type
@var: "counter".chg{
    $dtype: set(int64);
}

# Converting to immutable constant in-place
$const: counter;
```

## 7.3 Accessing a variable

```vetra
val = counter;
val = "{Namespace_Name}"::counter; # cross-namespace access
```

# 8. LISTS

- **NOTE**: use `$` only when building list for first time and `@` for modifying that list.

## 8.1 Building a list for first time

```vetra
# Untyped dynamic list
$list: $name <- "items" <- [1, 2, 3, "four", 5.0];

# Typed list
$list: ($name <- "numbers"; $dtype: int32) <- [10, 20, 30, 40];

# Empty list definition
$list: $name <- "buffer_queue" <- [];
```

## 8.2 Modifying a list

```vetra eol fragment
# Element insertion and removal
@list: "items".add(100);       # append element
@list: "items".insert(0, -1);  # insert at index
@list: "items".rm(2);          # remove by value or index

# Overload version
$overload <- "0.0.1"
@list: "items" <- [100, 200, 300];
```

## 8.3 Accessing and using a list

```vetra
# Indexing and slicing
first = items[0];
sub = items[1:3];

# List inspection
len = items.$len;
all_items = items.$all;
```

# 9. TUPLES

- **NOTE**: tuples are immutable ordered collections once created. Use `$` to define for first time.

## 9.1 Building a tuple for first time

```vetra
# Standard tuple
$tuple: $name <- "coords" <- (10, 20, 30);
$tuple: $name <- "record" <- ("id-01", 127.0.0.1, 8080);
```

## 9.2 Accessing and Destructuring

```vetra fragment
# Direct indexing
x = coords[0];
y = coords[1];

# Tuple destructuring / unpacking
(*vals) = coords;              # unpack all into variables
(first, *rest) = record;       # head and tail destructuring
```

Packs of function parameters (Section 30.7) look like tuples at the call (`f({a, b}, ..)`) but are compile-time only: `pack.pop($idx:0)` shortens the pack at conversion, it is not the tuple method.

# 10. DICTIONARIES

- **NOTE**: use `$` only when building dictionary for first time and `@` for modifying that dictionary.

## 10.1 Building a dictionary for first time

```vetra
$dict: $name <- "config" <- {
    "host": "127.0.0.1",
    "port": 9000,
    "ssl": true
};

# Typed dictionary
$dict: ($name <- "lookup"; $key_type: str; $val_type: int32) <- {
    "alpha": 1,
    "beta": 2
};
```

## 10.2 Modifying a dictionary

```vetra fragment
# Adding or updating keys
@dict: "config".add{"timeout": 30};
@dict: "config".chg{"port": 9001};
@dict: "config".rm{"ssl"};

# In-place dynamic assignment
config["retries"] <- 3;
```

## 10.3 Accessing and using a dictionary

```vetra
val = config["host"];
keys = config.$keys;
values = config.$values;
all_pairs = config.$all;
```

# 11. SETS

- **NOTE**: sets are unordered collections of unique elements.

## 11.1 Building a set for first time

```vetra
$set: $name <- "tags" <- {"admin", "operator", "viewer"};
$set: ($name <- "ids"; $dtype: int32) <- {101, 102, 103};
```

## 11.2 Modifying a set

```vetra fragment
@set: "tags".add("auditor");
@set: "tags".rm("viewer");
```

## 11.3 Set Operations

```vetra
# Set algebra operators
s_union = set_a | set_b;        # Union
s_inter = set_a & set_b;        # Intersection
s_diff = set_a - set_b;         # Difference
s_symm = set_a ^ set_b;         # Symmetric difference
is_in = tags.has("admin");      # Element membership
```

# 12. ARRAYS

- **NOTE**: arrays are fixed-size or multi-dimensional contiguous memory collections.

## 12.1 Building an array for first time

```vetra
# Canonical syntax: Arr[dtype:size]
$arr: $name <- "matrix_1d" <- Arr[int32:1024];
$arr: $name <- "matrix_2d" <- Arr[float64:16, 16];

# Initialized array
$arr: $name <- "weights" <- Arr[float32:4] <- [0.1, 0.2, 0.3, 0.4];
```

## 12.2 Modifying an array

```vetra fragment
@arr: "weights".chg{
    [0] <- 0.99;
}
```

## 12.3 Accessing an array

```vetra
val = weights[0];
row_val = matrix_2d[2, 3];
slice_val = matrix_1d[0:64];
```

# 13. BUFFERS

- **NOTE**: use `$` only when building buffer for first time and `@` for modifying that buffer.
- **NOTE**: Supported buffer architectures: `SISO`, `SIPO`, `PIPO`, `PISO`, `LILO`, `LIFO`, `FIFO`, `FILO`, `Universal`.

## 13.1 Building a buffer for first time

```vetra
# Canonical syntax: BUF[type:size]
$buf: $name <- "rx_stream" <- BUF[FIFO:1024];
$buf: $name <- "tx_stack" <- BUF[LIFO:512];
$buf: $name <- "serial_io" <- BUF[SIPO:64];
$buf: $name <- "univ_buf" <- BUF[Universal:2048];
```

## 13.2 Modifying a buffer

```vetra fragment
@buf: "rx_stream".chg{
    $size: 2048;
}
```

## 13.3 Buffer Shift, Rotate, and Clock Operations

```vetra fragment
# Buffer shift operators
rx_stream <&s 1;        # bitwise left shift
rx_stream <<&s 2;       # value left shift inside buffer
rx_stream >&s 1;        # bitwise right shift
rx_stream >>&s 2;       # value right shift inside buffer

# Buffer rotate operators
rx_stream <&r 1;        # bitwise left rotate
rx_stream <<&r 1;       # value left rotate inside buffer
rx_stream >&r 1;        # bitwise right rotate
rx_stream >>&r 1;       # value right rotate inside buffer

# Synchronization
clock rx_stream;        # synchronous clock edge trigger
trigger rx_stream;      # sync/async operational trigger
```

# 14. REGISTERS

- **NOTE**: hardware/virtual registers for bit-level computation, state flags, and accumulator logic.

## 14.1 Building a register for first time

```vetra
$reg: ($name <- "ACC"; $bits <- 64; $mode <- Universal);
$reg: ($name <- "STATUS_REG"; $bits <- 16);
```

## 14.2 Modifying a register

```vetra fragment
@reg: "ACC".chg{
    $bits: 128;
}
```

## 14.3 Register Micro-instructions

```vetra
# Register shift/rotate micro-instructions
ACC.LS(2);              # Left shift
ACC.RS(2);              # Right shift
ACC.LR(1);              # Left rotate
ACC.RR(1);              # Right rotate

# Setting and reading bits
ACC <- 0xDEADBEEF;
flag = STATUS_REG[0];   # read bit 0
```

# 15. QUEUES

- **NOTE**: sequential First-In-First-Out data structures.

## 15.1 Building a queue for first time

```vetra
$queue: $name <- "task_queue" <- {};
$queue: ($name <- "event_queue"; $dtype: str; $capacity <- 500);
```

## 15.2 Modifying a queue

```vetra fragment
@queue: "task_queue".chg{
    $capacity <- 1000;
}
```

## 15.3 Using a queue

```vetra
# Enqueue, Dequeue, Peek
task_queue.enqueue(task_item);
item = task_queue.dequeue();
next_item = task_queue.peek();
count = task_queue.count();
is_empty = task_queue.is_empty();
```

# 16. HASH TABLES

- **NOTE**: high-speed memory lookup key-value mapping containers.

## 16.1 Building a hash table for first time

```vetra
$ht: $name <- "symbol_table"{
    $buckets <- 256;
    $probe <- linear;   # or quadratic, chain
}
```

## 16.2 Modifying a hash table

```vetra fragment
@ht: "symbol_table".add{
    "symbol_x": 0x1000;
}
@ht: "symbol_table".rm{
    "symbol_old";
}
```

## 16.3 Accessing a hash table

```vetra
addr = symbol_table["symbol_x"];
has_key = symbol_table.has("symbol_x");
```

# 17. LINKED LISTS

- **NOTE**: dynamically allocated pointer-connected sequence nodes.

## 17.1 Building a linked list for first time

```vetra
# Singly or doubly linked list
$ll: ($name <- "packet_chain"; $type <- doubly_linked){
    $node_type: str;
}
```

## 17.2 Modifying a linked list

```vetra fragment
@ll: "packet_chain".add("node_data");
@ll: "packet_chain".insert(0, "head_data");
@ll: "packet_chain".rm("head_data");
```

## 17.3 Accessing and traversing

```vetra
head_node = packet_chain.$head;
next_node = head_node.*next;
prev_node = next_node.*prev;
```

# 18. TREES

- **NOTE**: conditional and non-conditional binary or multi-branch tree structure containers.

## 18.1 Building a tree for first time

```vetra
# Binary or multi-branch tree
$tree: ($name <- "ast_tree"; $type <- binary){
    $root: "root_expr";
}

# Conditional decision tree
$tree: ($name <- "decision_tree"; $type <- conditional){
    $branches: 4;
}
```

## 18.2 Modifying a tree

```vetra fragment
@tree: "ast_tree".insert("child_node", parent <- "root_expr");
@tree: "ast_tree".rm("child_node");
```

## 18.3 Traversing a tree

```vetra
ast_tree.traverse(inorder);
ast_tree.traverse(preorder);
ast_tree.traverse(postorder);
```

# 19. STATE MACHINES

- **NOTE**: use `$` only when building state machine for first time and `@` for modifying.
- **NOTE**: In all state machines, **every individual state MUST strictly be defined as a `$struct`**. Classes are not permitted as states; states are structured records containing state parameters, registers, outputs, and flags.
- **NOTE**: Supported state machine models:
  1. `finite-state-machines` (FSM)
  2. `finite-state-automaton` (FSA)
  3. `mealy-machine` (output determined by current state struct and current input)
  4. `moore-machine` (output determined solely by current state struct)
  5. `markov-chain` (stochastic transition probabilities across state structs)
  6. `regular-expressions`
  7. `non-finite continuous linear state systems` (continuous state vector in struct)
  8. `non-finite continuous non-linear state systems`
  9. `continuously approximated non finite state systems`
  10. `local space-time approximated non finite state systems`
  11. `non-linear chaotic state systems`

## 19.1 Building a state machine for first time

### a. Standard Discrete State Machine (Every state as a $struct)

```vetra
# Every state is defined as an individual $struct
$struct: $name <- "IdleState"{
    int32 state_id <- 0;
    str status <- "IDLE";
    bool ready <- true;
}

$struct: $name <- "ActiveState"{
    int32 state_id <- 1;
    str status <- "RUNNING";
    float32 power_level <- 0.85;
}

$struct: $name <- "FaultState"{
    int32 state_id <- 9;
    str status <- "ERROR";
    int32 error_code <- 0x404;
}

# State machine binding state structs
$stmac: ($name <- "motor_controller"; $model <- mealy_machine){
    # All states registered as structs
    $states: [$struct:IdleState, $struct:ActiveState, $struct:FaultState];
    $init: $struct:IdleState;

    # Transitions triggered by clock/trigger and conditions
    $transition: (from: IdleState, to: ActiveState, on: trigger, if: speed > 0);
    $transition: (from: ActiveState, to: FaultState, on: trigger, if: temp > 100);
    $transition: (from: FaultState, to: IdleState, on: reset);
}
```

### b. Moore and Markov State Machines (State Structs with Outputs & Probabilities)

```vetra
# Moore Machine: Output vector stored directly inside the state struct
$struct: $name <- "MooreStateA"{
    int32 id <- 0;
    int32 out_code <- 0b001;    # output strictly determined by state struct
}

$struct: $name <- "MooreStateB"{
    int32 id <- 1;
    int32 out_code <- 0b010;
}

$stmac: ($name <- "traffic_light"; $model <- moore_machine){
    $states: [$struct:MooreStateA, $struct:MooreStateB];
    $init: $struct:MooreStateA;
    $transition: (from: MooreStateA, to: MooreStateB, on: clock);
}

# Markov Chain: State struct holds state payload and emission probabilities
$struct: $name <- "WeatherSunny"{
    int32 id <- 0;
    float32 prob_stay <- 0.70;
    float32 prob_rain <- 0.30;
}

$struct: $name <- "WeatherRainy"{
    int32 id <- 1;
    float32 prob_stay <- 0.50;
    float32 prob_sunny <- 0.50;
}

$stmac: ($name <- "weather_markov"; $model <- markov_chain){
    $states: [$struct:WeatherSunny, $struct:WeatherRainy];
    $init: $struct:WeatherSunny;
    $transition: (from: WeatherSunny, to: WeatherRainy, on: clock, prob: WeatherSunny.prob_rain);
    $transition: (from: WeatherRainy, to: WeatherSunny, on: clock, prob: WeatherRainy.prob_sunny);
}
```

### c. Continuous and Non-Linear State Systems (State Vectors in Structs)

```vetra
# Continuous State Vector Struct
$struct: $name <- "LinearVectorState"{
    Arr[float64:4] x;           # state coordinate vector in struct
    Arr[float64:4] dx;          # state differential velocity vector in struct
    float64 time_delta <- 0.001;
}

$stmac: ($name <- "kalman_state_system"; $model <- continuous_linear){
    $states: [$struct:LinearVectorState];
    $init: $struct:LinearVectorState;
    $transition: (from: LinearVectorState, to: LinearVectorState, on: clock, eval: dx * time_delta);
}
```

## 19.2 Modifying a state machine

### a. Adding a new state struct and transition

```vetra fragment
# Define new state struct
$struct: $name <- "StandbyState"{
    int32 state_id <- 2;
    str status <- "STANDBY";
    float32 power_level <- 0.10;
}

# Add state struct to state machine
@stmac: "motor_controller".add{
    $state: $struct:StandbyState;
    $transition: (from: IdleState, to: StandbyState, on: clock);
    $transition: (from: StandbyState, to: ActiveState, on: trigger);
}
```

### b. Removing a state struct or transition

```vetra fragment
@stmac: "motor_controller".rm{
    $state: $struct:StandbyState;
}
```

### c. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@stmac: "motor_controller"{
    $init: $struct:StandbyState;
}
```

### d. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@stmac: "motor_controller"{
    $init: $struct:StandbyState;
}
```

## 19.3 Executing and Controlling a State Machine

```vetra
# State machine lifecycle controls
start motor_controller;
pause motor_controller;
restart motor_controller;
hlt motor_controller;

# Triggering state advancement
clock motor_controller;        # advance synchronous state
trigger motor_controller;      # advance on sync/async trigger

# Reading active state (returns the active state $struct)
active_struct = motor_controller.$state;
curr_id = motor_controller.$state.state_id;
curr_status = motor_controller.$state.status;
```

# 20. PIPELINES

- **NOTE**: use `$` only when building pipeline for first time and `@` for modifying.
- **NOTE**: Pipelines can scale from low-level **CPU and Memory Management** routines up to **highly complex, heterogeneous multi-system pipelines** composing hardware resources, buffers, registers, state machines, signal processing, and asynchronous tasks.
- **NOTE**: Supported instruction and threading models:
  - `SISE`: Single Instruction Single Execution
  - `SIME`: Single Instruction Multiple Execution
  - `MISE`: Multiple Instruction Single Execution
  - `MIME`: Multiple Instruction Multiple Execution
- **NOTE**: Hardware resource binding: pipelines can explicitly allocate and control `$pu` (CPU/GPU/vCPU/vGPU), `$mem`, and `$store`.

## 20.1 Building a pipeline for first time

### a. Low-Level Memory and CPU Management Pipeline

- Pipelines can directly orchestrate memory allocation, page mapping, defragmentation, and CPU thread pools:

```vetra
# Dedicated pipeline managing physical/virtual memory and CPU lifecycle
$pl: ($name <- "mem_cpu_manager"; $threading <- SISE){
    # Target resource constraints
    $pu: {$type: "cpu"; $cores: 4; $threads: 8;};
    $mem: {$size: "2 GB";};

    # Stage 1: Virtual memory page allocation and MMU table entry mapping
    $stage: 1 <- $routine:"allocate_pages"(){
        vptr = valloc(65536);          # allocate page-aligned virtual memory
        vpage_entry = vpage(vptr);      # map virtual page table entry
        $ret vptr;
    };

    # Stage 2: Memory zeroing and initialization
    $stage: 2 <- $fn:"zero_memory"(vptr){
        calloc(vptr, 65536);
        $ret vptr;
    };

    # Stage 3: Memory defragmentation and garbage collection maintenance
    $stage: 3 <- $routine:"maintenance"(){
        dfrag;                          # trigger memory defragmentation engine
        gc;                             # trigger garbage collector
    };

    # Stage 4: Clean memory deallocation and page release
    $stage: 4 <- $fn:"release"(vptr){
        vdealloc(vptr);                 # free virtual memory back to the system
    };
}
```

### b. High-Throughput Buffered Stream Pipeline

- Pipelines integrating hardware FIFO/LIFO/SIPO buffers and vectorized parallel execution:

```vetra
$pl: ($name <- "buffered_stream_pipeline"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 8; $threads: 16;};
    $buf: $name <- "ingress_buf" <- BUF[FIFO:4096];

    # Stage 1: Ingesting streaming data into hardware buffer
    $stage: 1 <- $fn:"ingest"(raw_bytes){
        ingress_buf.enqueue(raw_bytes);
        trigger ingress_buf;
        $ret ingress_buf;
    };

    # Stage 2: Parallel value shift and SIME computation
    $stage: 2 <- $fn:"vector_transform"(buf){
        # value right shift across buffer elements
        $ret buf >>&s 1;
    };

    # Stage 3: Accumulator register write
    $stage: 3 <- $routine:"store_acc"(val){
        ACC <- val;
        clock ACC;
    };
}
```

### c. Highly Complex Heterogeneous Hybrid Pipeline

- Full-scale pipeline composing hardware resources, interrupts, structs, state machines, signal processing, and asynchronous network storage:

```vetra
$pl: ($name <- "telemetry_hybrid_pipeline"; $threading <- MIME){
    # Heterogeneous hardware resource configuration
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096; $handles: 4;};
    $mem: {$type: "gpu"; $size: "16 GB";};
    $store: {$type: "nvme"; $size: "1 TB";};

    # Stage 1: Peripheral hardware activation and interrupt synchronization
    $stage: 1 <- $routine:"hardware_init"(){
        en peripheral_sensor;           # enable sensor peripheral
        intr(0x21);                     # trigger software interrupt ISR
        $ret read_sensor_packet();
    };

    # Stage 2: Data packet validation using structured state
    $stage: 2 <- $fn:"validate_packet"(packet){
        if (packet.crc !== 0x00){
            $ret packet;
        } else {
            jmp fault_handler;
        }
    };

    # Stage 3: State machine integration (where every state is a struct)
    $stage: 3 <- $stmac:"motor_controller";

    # Stage 4: Spectral signal transformation (FFT pipeline integration)
    $stage: 4 <- $sig:"audio_fft_pipeline";

    # Stage 5: Asynchronous multi-system dispatch with counter synchronization
    $stage: 5 <- $async $fn:"sync_and_store"(data){
        counter.trigger;                # synchronize multi-system counter
        await storage_node.save(data);   # await async I/O
        ack data;                       # acknowledge completion
        $ret data;
    };
}
```

### d. High-Scale Pipeline with Traffic Controller & Multi-Handle MIME Orchestration

- Complex pipelines can be orchestrated and load-balanced via a dedicated `$traffic_controller`:

```vetra
# Traffic controller instance for pipeline cluster
$traffic_controller: $name <- "pipeline_tc"{
    $policy: priority_qos;
    $queues: {
        $p0: $queue: ($name <- "fast_path"; $capacity <- 2048);
        $p1: $queue: ($name <- "bulk_path"; $capacity <- 32768);
    };
    $backpressure: {
        $high_watermark: 0.80;
        $action: throttle;
    };
}

# Massively parallel pipeline bound to traffic controller
$pl: ($name <- "mesh_data_pipeline"; $threading <- MIME){
    $pu: {
        $type: "gpu";
        $cores: 4096;
        $threads: 8192;
        $handles: ["h_rx", "h_dsp", "h_tx"];
    };
    $tc: "pipeline_tc";

    # Stage 1: Ingestion routed by traffic controller
    $stage: 1 <- $routine:"tc_ingest"(stream){
        pipeline_tc.route(stream, priority <- p0);
        $ret stream;
    };

    # Stage 2: Parallel execution across handles
    $stage: 2 <- $fn:"parallel_compute"(stream){
        scatter(stream, handles: ["h_rx", "h_dsp"], chunk_size: 8192);
        gather(handles: ["h_rx", "h_dsp"], target: processed_buf);
        $ret processed_buf;
    };

    # Stage 3: Direct dispatch to egress handle
    $stage: 3 <- $async $fn:"egress"(buf){
        pipeline_tc.dispatch(buf, target_handle <- "h_tx");
        ack buf;
    };
}
```

### e. Cache-Optimized Pipeline with Prefetch Streams & Streaming Stores

- Real-time or bulk high-throughput pipelines can integrate explicit `$cache` topology configurations, hardware prefetch streams, cache line writebacks (`clwb`), and non-temporal streaming stores (`stream_store`) to achieve zero-pollution memory operations:

```vetra
# Cache-optimized pipeline bypassing intermediate cache hierarchies
$pl: ($name <- "cache_aware_etl_pipeline"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 16; $threads: 32;};
    $cache: {
        $topology: "cpu_cache_mesh";
        $line_size: 64;
        $l1d_prefetch: true;
    };

    # Stage 1: Software prefetching stream chunks ahead of processing
    $stage: 1 <- $routine:"prefetch_stage"(stream_chunk){
        # Prefetch next chunk with read intent and temporal locality
        prefetch_stream(&stream_chunk, $distance <- 1024, $channels <- 2);
        $ret stream_chunk;
    };

    # Stage 2: In-cache transformation utilizing L1/L2 fast cache
    $stage: 2 <- $fn:"transform_stage"(chunk){
        processed = chunk |> vectorized_transform;
        # Write back dirty lines without evicting to retain warm cache
        clwb(&processed);
        $ret processed;
    };

    # Stage 3: Non-temporal streaming store directly to main memory bypassing L1/L2
    $stage: 3 <- $routine:"streaming_egress"(processed_data){
        stream_store(&egress_buffer, processed_data);
        sfence;                      # drain write-combining buffer to memory
        $ret egress_buffer;
    };
}
```

## 20.2 Modifying a pipeline

### a. Adding a stage

```vetra fragment
@pl: "telemetry_hybrid_pipeline".add{
    $stage: 6 <- $fn:"broadcast_metrics";
}
```

### b. Changing pipeline resource or threading model

```vetra fragment
@pl: "telemetry_hybrid_pipeline".chg{
    $threading <- MIME;
    $pu: {$type: "gpu"; $cores: 4096;};
}
```

### c. Removing a stage

```vetra fragment
@pl: "telemetry_hybrid_pipeline".rm{
    $stage: 6;
}
```

### d. with overload

```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@pl: "telemetry_hybrid_pipeline"{
    $stage: 1 <- $routine:"fast_hw_init";
}
```

### e. with namespace

```vetra eol fragment
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@pl: "telemetry_hybrid_pipeline"{
    $stage: 1 <- $routine:"fast_hw_init";
}
```

## 20.3 Executing and Controlling Pipelines

```vetra
# 1. Piped sequential execution via |> operator
output = raw_input |> mem_cpu_manager;
final_result = raw_bytes |> stage_1 |> stage_2 |> stage_3;

# 2. Asynchronous execution with await and acknowledgement
$async out = telemetry_hybrid_pipeline.run(raw_input);
await out;
ack out;

# 3. Pipeline lifecycle controls
start telemetry_hybrid_pipeline;
pause telemetry_hybrid_pipeline;
restart telemetry_hybrid_pipeline;
hlt telemetry_hybrid_pipeline;
```

# 21. CONDITIONAL LOGIC CONTAINERS

- **NOTE**: containers encapsulating branching rules and pattern-matching tables.

## 21.1 Building a conditional logic container for first time

```vetra
$cl: $name <- "dispatch_rules"{
    switch (status_code){
        case 200: $ret "OK";
        case 404: $ret "NOT_FOUND";
        case 500: $ret "SERVER_ERROR";
        else: $ret "UNKNOWN";
    }

    # Comparison evaluations: ==, ===, >, >>, >>>, <, <<, <<<, >=, >==, <=, <==
    if (priority >>> threshold){
        jmp emergency_handler;
    }
}
```

## 21.2 Modifying a conditional logic container

```vetra fragment
@cl: "dispatch_rules".add{
    case 403: $ret "FORBIDDEN";
}
```

## 21.3 Evaluating conditional logic

```vetra
result = dispatch_rules.eval(code);
```

# 22. LOGIC CONTAINERS

- **NOTE**: digital, boolean, and bitwise combinational logic gate containers.

## 22.1 Building a logic container for first time

```vetra
$log: $name <- "alu_logic"{
    # Bitwise and boolean operators: |, ||, &, &&, ^, ^^, ~, !
    out_and = in_a & in_b;
    out_or  = in_a | in_b;
    out_xor = in_a ^ in_b;
    out_not = ~in_a;
}
```

## 22.2 Modifying a logic container

```vetra fragment
@log: "alu_logic".add{
    out_nand = ~(in_a & in_b);
}
```

## 22.3 Evaluating logic

```vetra
eval_out = alu_logic.compute(a <- 0xFF, b <- 0x0F);
```

# 23. SIGNAL PROCESSING PIPELINES

- **NOTE**: FFT, continuous spectral processing, and filter pipelines.

## 23.1 Building a signal processing pipeline for first time

```vetra
$sig: $name <- "audio_fft_pipeline"{
    $sampling_rate: 48000;
    $window: "hanning";
    $points: 1024;
    $dtype: cmplx-float32;

    $filter: (type: "bandpass", low: 20.0, high: 20000.0);
    $transform: "fft";
}
```

## 23.2 Modifying a signal pipeline

```vetra fragment
@sig: "audio_fft_pipeline".chg{
    $sampling_rate: 96000;
    $points: 2048;
}
```

## 23.3 Running a signal pipeline

```vetra
frequency_spectrum = audio_stream |> audio_fft_pipeline;
```

# 24. MAIN EXECUTION BLOCK

- **NOTE**: dedicated entry point block for top-level file execution.

```vetra
$main{
    # Instantiating objects and binding functions
    obj = $cls:{Class_Name}(*args, **kwargs);
    func = $fn:{Function_Name}(*args, **kwargs);

    # Formatted printing and reference unpacking &(*args, **kwargs)
    fprint("obj-func = {obj.new_method(&(*args, **kwargs))}, function = {func(&(*argsv, **kwargsv))}\n", *(*args, **kwargs, *argsv, **kwargsv));
}
```

---

# 25. MULTI-SCALE ROUTINE HIERARCHY, CHANNELS, WORKER POOLS & MICROPROCESSOR PIPELINES

Vetra generalizes user-space concurrency into a five-tier routine construct family (`$hyperthread`, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`) paired with first-class `$worker_pool`, `$chan[T]`, `$select`, and microprocessor-grade serial/parallel pipelines (`$pl`).

## 25.1 Multi-Scale Routine Declarations & Attribute Mutation
Every routine tier supports structural declaration, inline `$` field mutation, `@` annotation/namespace binding, and `$overload` versioning:

| Construct | Alias | Memory Frame | Typical Lifetime & Dispatch | Ideal Workload |
| :--- | :--- | :--- | :--- | :--- |
| **`$routine`** | Language Routine | Segmented `2 KB - 8 KB` `$vmem` stack | `~30-80 ns`, full stack unwinding | Blocking I/O, deep call trees, `$select` servers |
| **`$micro_routine`** | `$mrtn` | `128 B - 512 B` compiler `$struct` frame | `~5-15 ns`, stackless continuation | Million-scale connection & stream parsers |
| **`$nano_routine`** | `$nrtn` | `0 B` heap/stack (pinned GPR/SIMD regs) | `1-3 cycles`, `$tc` `$p0` bypass | Packet checksums, latch transforms, ALU micro-ops |
| **`$pico_routine`** | `$warp_routine` | Predicated mask bits (`k0-k7` / `P0-P15`) | `< 1 ns` lockstep lane execution | `SIME` SIMD vector lanes & GPU SIMT warps |

```vetra
# Language Routine ($routine): growable stack, Go-style channel orchestration
$routine: "session_orchestrator"($chan[Command] cmd_rx, $chan[Status] st_tx) {
    $stack_init: 4096;
    $preemptible: true;

    $var: Command c;
    while (c <- cmd_rx) {
        $var: u64 res <- ~> $micro_routine:"execute_cmd"(c);
        st_tx <- Status { $code: 200; $digest: res; };
    }
}

# Micro-Routine ($micro_routine / $mrtn): lowered to compact stackless $struct
$micro_routine: "execute_cmd"(Command cmd) -> u64 {
    $frame_limit: 256B;
    $var: u64 crc <- $await $nano_routine:"crc64_fast"(cmd.payload_ptr, cmd.len);
    $ret crc;
}

# Nano-Routine ($nano_routine / $nrtn): register-only zero-allocation quantum
$nano_routine: "crc64_fast"($tny-ptr ptr, u32 len) -> u64 {
    $regs_only: true;
    @tc_priority(p0);
    # Executes inside worker ALU/CRC port without stack push
    $ret hw_crc64(ptr, len);
}

# Pico/Warp Routine ($pico_routine): lockstep vector lane execution
$pico_routine: "mask_normalize"(f32x16 vec, m16 active_mask) -> f32x16 {
    @lane_predicated(active_mask);
    $ret vec * 0.00390625;
}
```

## 25.2 Structural Mutation, Overloading & Namespacing on Routines & Worker Pools
- `$` mutates live runtime properties (stack cap, `$tc` binding, priority); `@` annotates external hardware affinity or namespaces.

```vetra
@namespace: "net.dataplane"
$overload <- "2.1.0"
$worker_pool: "ingress_workers" {
    $hyperthreads: 16;
    $threads: 8;
    $queue_capacity: 65536;
    $steal_policy: "smt_first";
}

# Runtime $ property override on worker pool and routine
$"ingress_workers".$threads <- 12;
$"session_orchestrator".$stack_init <- 8192;
```

## 25.3 Pipelining Paradigms inside `# PIPELINES ($pl)`: None vs. Serial vs. Parallel Superscalar
Pipelines explicitly select `$pipelining: none | serial | parallel`:
1. **`$pipelining: none` (Unpipelined Monolithic)**: Zero latch overhead; item `N+1` starts only after item `N` commits.
2. **`$pipelining: serial` (Scalar In-Order Microprocessor Pipeline)**: Sequential `IF -> ID -> EX -> MEM -> WB` stages bridged by clocked `$latch` registers (`$forward` bypass enabled on RAW dependencies; `$stall` on load-use hazard; `$flush` on mispredicted branch).
3. **`$pipelining: parallel` (Superscalar Out-of-Order `W`-Wide Pipeline)**: Parallel `||>` multi-issue dispatch into reservation stations drained by `$worker_pool` routines and retired in strict order via `$rob`.

```vetra
$pl: ($name <- "superscalar_bulk_transform"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
    $tc: "bulk_tc_governor";
    $workers: "ingress_workers";
    $rob: ($entries <- 128; $commit_width <- 8; $precise_exceptions <- true);

    $stage: "IF"  <- $micro_routine:"batch_fetch"(input_ring)    |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"classify_op"()               |> $latch[ID_EX];
    $stage: "EX"  <- $worker_pool:"ingress_workers"              ||> $latch[EX_MEM];   # 8-wide parallel lanes
    $stage: "MEM" <- $micro_routine:"scatter_write"()            |> $latch[MEM_WB];
    $stage: "WB"  <- $rob_retire(output_ring);
}
```

---

# 26. PYTHON-STYLE `$@` DECORATORS FOR `$std::routines` CAPABILITY ATTACHMENT

All `$struct`, `$cls`, `$fn`, `$routine`, `$micro_routine`, `$nano_routine`, `$pl`, and `$stmac` constructs support stacked **`$@`** decorators matching Python's `@` bottom-up wrapping order (`outer(inner(target))`) using exports from the `$default` [`std-routines-library.md`](../std/core/std-routines-library.md):

```vetra
$@ TrafficControllerGovernor($high_watermark <- 85%, $low_watermark <- 30%)
$@ ParallelSuperscalarPipeline($width <- 8, $forwarding <- true)
$@ HyperthreadWorkerPool($hyperthreads <- 16, $tier <- MicroRoutine)
$fn:"bulk_process"(Arr[Packet:4096] pkts) -> Arr[Packet:4096] {
    $ret transform_packets(pkts);
}
```

---

# 27. CANONICAL `$struct: $state_*` INVARIANT FOR OBJECT, ROUTINE & PIPELINE STATE MACHINES

In strict compliance with the Vetra language specification, every state referenced inside any `$stmac` construct MUST be declared as an individual `$struct: $state_*` carrying strongly typed per-state fields:

```vetra
# Explicit State Struct Definitions (1 $struct: $state_* per state)
$struct: $state_scf_uninitialized { $type_id: u32; $vmem_tier: u8; }
$struct: $state_scf_constructed   { $self_ptr: u64; $vtable_hash: u64; $ref_count: u32; }
$struct: $state_scf_dispatched    { $routine_id: u64; $worker_lane: u16; $priority: u8; }
$struct: $state_scf_pipelined     { $stage_idx: u8; $latch_token: u64; $rob_slot: u16; }
$struct: $state_scf_suspended     { $continuation_ptr: u64; $await_chan_id: u32; }
$struct: $state_scf_finalized     { $dtor_status: i32; $reclaimed_bytes: u64; }

$stmac: ($name <- "unified_construct_lifecycle_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_scf_uninitialized, $struct:$state_scf_constructed, $struct:$state_scf_dispatched, $struct:$state_scf_pipelined, $struct:$state_scf_suspended, $struct:$state_scf_finalized];
    $init: $struct:$state_scf_uninitialized;
    # terminal state: $state_scf_finalized (no outgoing transitions; entry action runs on arrival)

    $transition: (from: $state_scf_uninitialized, to: $state_scf_constructed, on: $ev_construct, out: allocate_and_bind_vtable());
    $transition: (from: $state_scf_constructed, to: $state_scf_dispatched, on: $ev_invoke_routine);
    $transition: (from: $state_scf_constructed, to: $state_scf_pipelined, on: $ev_enter_pipeline);
    $transition: (from: $state_scf_constructed, to: $state_scf_finalized, on: $ev_destroy, out: invoke_drop_and_release_slab());
    $transition: (from: $state_scf_dispatched, to: $state_scf_suspended, on: $ev_yield_await);
    $transition: (from: $state_scf_dispatched, to: $state_scf_pipelined, on: $ev_enter_pipeline);
    $transition: (from: $state_scf_dispatched, to: $state_scf_constructed, on: $ev_complete);
    $transition: (from: $state_scf_pipelined, to: $state_scf_constructed, on: $ev_rob_retire);
    $transition: (from: $state_scf_pipelined, to: $state_scf_suspended, on: $ev_yield_await);
    $transition: (from: $state_scf_suspended, to: $state_scf_dispatched, on: $ev_chan_ready, out: resume_continuation_frame());
}
```

---

# 28. TENSOR FUNCTIONS, RECEIVERS & CONTRACTION METHODS

Functions (`$fn`), classes (`$cls`), and structs (`$struct`) integrate seamlessly with the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

1. **Tensor Function Signatures & Operators**:
   - Functions accept and return multi-dimensional tensors, evaluating `@` (matrix multiplication on 2D matrices or batched trailing 2 dimensions), `@*` / `*` (elementwise multiplication), `@@` (tensor product), `*@` (dot product), `$eigval`, `$eigvec`, `$diagconv` (virtual zero-memory diagonal view), and `$einsum` (parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md)):

```vetra
$fn:"linear_projection"(Tensor[float32:3] X, Mat[float32] W, Vec[float32] bias) -> Tensor[float32:3] {
    # Batched GEMM on trailing 2 dimensions + elementwise bias broadcast
    $var: Tensor[float32:3] Y <- (X @ W) @* bias;
    $ret Y;
}

$fn:"spectral_diagonal_decompose"(Mat[float32] covariance) -> (Vec[float32], Mat[float32], Mat[float32]) {
    $var: Vec[float32] lams <- $eigval(covariance);   # Eigenvalues
    $var: Mat[float32] vecs <- $eigvec(covariance);   # Eigenvector modal matrix
    $var: Mat[float32] diag <- $diagconv(lams);       # Zero-memory virtual diagonal matrix
    $ret (lams, vecs, diag);
}

$fn:"attention_scaled_einsum"(Tensor[float32:4] Q, Tensor[float32:4] K, Tensor[float32:4] V) -> Tensor[float32:4] {
    # Einsum parsed via Regex Parser Engine and compiled into fused TensorCore micro-kernels
    $var: Tensor[float32:4] attn <- $einsum("bhqd,bhkd->bhqk", Q, K);
    $var: Tensor[float32:4] out  <- $einsum("bhqk,bhkd->bhqd", attn, V);
    $ret out;
}
```



---

# 29. FIRST-CLASS MATHEMATICAL CONTAINER GENERICS (`$vec`, `$mat`, `$tensor`, `$poly`)

Functions, structs, and classes declare parameterized signatures (square-bracket generics, Section 10.4 of [`oop-and-meta-programming.md`](oop-and-meta-programming.md)) for the first-class mathematical containers ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

```vetra eol
# 1. Vector Transformations & Projections
$fn: "vector_orthogonal_projection"[T: Float, const N: usize](
    $vec[T, N] u,
    $vec[T, N] v
) -> ($vec[T, N], $vec[T, N]) {
    $var: proj <- (u *@ v / (v *@ v)) * v          # Projection of u onto v
    $var: rej  <- u - proj                         # Orthogonal rejection (perpendicular)
    $ret (proj, rej)
}

# 2. Matrix Linear System Solver & Inversion
$fn: "solve_linear_system"[T: Float, const N: usize](
    $mat[T, N, N] A,
    $vec[T, N] b
) -> $vec[T, N] {
    $ret $solve(A, b)                          # Solves A * x = b via LU/Cholesky
}

# 3. Matrix Polynomial Evaluation
$fn: "evaluate_matrix_poly"[T: Float, const N: usize](
    $mat[T, N, N] A,
    $poly[T] P
) -> $mat[T, N, N] {
    $ret P(A)                                  # Evaluates P(A) -> $mat[T, N, N]
}

# 4. Tensor Multi-Head Attention Function
$fn: "scaled_dot_product_attention"[T: Float, const B: usize, const H: usize, const S: usize, const D: usize](
    $tensor[T, [B, H, S, D]] Q,
    $tensor[T, [B, H, S, D]] K,
    $tensor[T, [B, H, S, D]] V,
    T scale
) -> $tensor[T, [B, H, S, D]] {
    $var: scores <- $einsum("bhqd,bhkd->bhqk", Q, K) * scale
    $var: weights <- scores.softmax(axis: -1)
    $var: context <- $einsum("bhqk,bhkd->bhqd", weights, V)
    $ret context
}
```


---

# 30. LAMBDAS (`$lambda`), CAPTURE MODES & EXPLICIT LIFETIMES (`'a`, `'static`) (`GAP-CONV-15`, `GAP-CONV-16`, `R3-4`)

## 30.1 Lambda Syntax (`$lambda`), `$move` Capture & Callable Traits (`GAP-CONV-15`, owner decision R3-4)

Owner decision R3-4 (normative form): `$lambda{$name}(*args, **kwargs)?: <body>`. The `|x| expr` / `|x| -> T { ... }` closure spelling of Rust, and every other lambda spelling (`lambda x: ...`, `(x) -> ...`, `[=](auto x) { ... }`), is **not** Vetra.

- **Grammar** (EBNF, same notation as the import grammar):

```
lambda_expr   = [ capture_list ] [ "$move" ] "$lambda" [ "{" lambda_name "}" ] [ "(" [ param_list ] ")" ] [ "->" type ] ":" lambda_body ;
capture_list  = "[" capture_item { "," capture_item } "]" ;
capture_item  = [ "&" | "&mut" | "$move" ] ident ;
lambda_name   = ident ;
param_list    = param { "," param } ;                      (* same parameter forms as $fn, Section 3.4 *)
lambda_body   = stmt_line | "{" { statement } "}" ;
stmt_line     = statement { ";" statement } [ ";" ] ;      (* one logical line, no braces *)
```

- **Name** `{$name}`: the optional lambda name (the `{Name}` placeholder convention of this document); an unnamed lambda omits it. A name only labels the lambda for diagnostics, `$bench` and stack traces; it does not bind a symbol in the enclosing scope (bind with `$var:` / `$const:`).
- **Parameter list** `(*args, **kwargs)?`: the whole list is optional. A zero-argument lambda omits it (`$lambda: println("tick")`). Parameters take the `$fn` forms of Section 3.4: untyped names, typed `uint32 limit`, defaults `string sep <- " "`, `*args`, `**kwargs`.
- **Body after `:`, single line (the rule).** No braces. Several statements may share the line, separated by `;`: `$lambda(int32 x): total += mul(x); $ret total;`. The body extends to the end of the logical line (EOL rule, [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.3) or, when the lambda is an argument, to the first `,` / `)` / `]` / `}` at nesting depth 0. A single expression body yields its value.
- **Braces (fallback).** If the statements cannot be written on one line, curly braces are allowed: `$lambda(int32 x): { ... }`.
- **Best practice (normative recommendation).** If a lambda needs braces, do not write it as a lambda: define the function with `$fn` and bind it to the variable instead (`$var: auto f <- my_fn;`, `$fn(Args) -> R` function-pointer value). The reason is the one the owner gave: the compiler/interpreter reads a one-line lambda in a single pass and schedules asynchronous prefetch and prediction for it, so one-line lambdas execute faster than brace bodies; a named `$fn` gets the same treatment through its definition.
- **Capture modes** (unchanged from `GAP-CONV-15`):
  1. **Inferred minimal capture (default)**: each free variable is captured by the least restrictive mode the body needs: shared access if only read, exclusive access if mutated, move if consumed.
  2. **`$move` prefix**: `$move $lambda(args): body` moves (copies for `Copy` types) every referenced outer binding into the lambda environment; required when the lambda outlives the current stack frame (`$spawn` / `~>`, returned from a `$fn`).
  3. **Explicit capture list**: `[&cfg, &mut acc, $move buf] $lambda(x): ...` pins the mode per variable (`E2000`-range if a variable is used inconsistently with its declared mode).
- **Callable trait hierarchy (`$std::core`)** (names kept as already defined; no receiver is written):
  - `FnOnce(Args...) -> R`: may be called once; it may consume its captured state; implemented by **all** lambdas.
  - `FnMut(Args...) -> R`: may be called repeatedly and may mutate captured state; supertrait `FnOnce`; implemented by lambdas that do not move out of captured state.
  - `Fn(Args...) -> R`: may be called repeatedly and only reads captured state; supertraits `FnMut + FnOnce`; implemented by read-only or non-capturing lambdas. Non-capturing lambdas also coerce to function pointers `$fn(Args...) -> R`.
- **Error codes**: `E0382` (use of outer binding after `$move` capture), `E2105` (escaping lambda without `$move`), `E2000`-range (calling an `FnOnce` lambda more than once; conflicting exclusive access while the lambda is live), `E1000`-range (callable trait bound mismatch).

**Final rules (decided 2026-11-13).**

- **Name braces (R3-LAM-01).** The braces of `{name}` are literal: `$lambda{sq}(x): x * x`. An anonymous lambda omits the braces entirely.
- **Return type (R3-LAM-02).** A lambda may annotate its return type with an arrow after the parameter list and before the colon: `$lambda(int32 x) -> int32: x * factor`. Without the arrow the return type is inferred.
- **Value of the body (R3-LAM-03).** A body that is a lone expression yields that expression's value; a body of several statements yields its value only through `$ret`.
- **Escaping lambdas (R3-LAM-04).** A lambda that outlives the current stack frame (spawned, stored beyond the frame, returned from a `$fn`) without the `$move` prefix is rejected at compile time with `E2105` `E_LAMBDA_ESCAPE_WITHOUT_MOVE` (no default capture-by-value or by-reference is chosen); write `$move $lambda(...)`.

## 30.2 Explicit Lifetime Parameters (`'a`, `'static`) & Elision Rules (`GAP-CONV-16`)
- **Syntax**:
  - On functions: `$fn: "name"['a, 'b: 'a](&'a str x, &'b str y) -> &'a str { ... }` (`'b: 'a` means `'b` outlives `'a`).
  - On structs/classes: `$struct: SpanView['a, T] { &'a [T] slice; uint32 tag; }`.
  - **`'static`**: Special lifetime spanning the entire program duration (string literals `"..."`, `$const` statics, and required by detached `$routine` / thread spawns).
- **Lifetime Elision Rules** (applied automatically when `'a` is omitted):
  1. Each elided input reference parameter receives a distinct fresh lifetime (`'0`, `'1`, ...).
  2. If there is **exactly one** input lifetime parameter, it is assigned to **all** elided output reference lifetimes.
  3. In `$mtd` methods, the lifetime of the borrow taken through `$cslf` (read-only or mutating access to the instance) is assigned to all elided output reference lifetimes.
  - If an output reference lifetime remains ambiguous after Rules 1–3, compilation fails with `E2000`-range (`AmbiguousLifetimeElision`), requiring explicit `'a` annotations.
- **Dangling Reference Prevention**: Returning a reference to a local variable or passing a non-`'static` borrow into a `'static` bound is rejected at compile time with `E2000`-range (`DanglingLifetimeBorrow`).

```vetra
$import: $std::core::{Fn, FnMut, FnOnce};

# 1. Explicit lifetime on struct & function (GAP-CONV-16)
$struct: TextWindow['a] {
    &'a str head;
    &'a str tail;
}

$fn: "pick_longer"['a](&'a str lhs, &'a str rhs) -> &'a str {
    if (lhs.len() >= rhs.len()) { $ret lhs; }
    $ret rhs;
}

# Elision Rule 2 applies automatically (single input ref -> output ref)
$fn: "first_line"(&str s) -> &str {
    $ret s.split_once("\n").0;
}

# 2. Lambdas, $move capture, and Fn/FnMut/FnOnce traits (GAP-CONV-15, R3-4)
$fn: "apply_twice"[F: FnMut(int32) -> int32](int32 init, F &mut step) -> int32 {
    $var: int32 v <- step(init);
    $ret step(v);
}

$fn: "lambda_showcase"() -> int32 {
    $var: int32 factor <- 3;
    $var: int32 total  <- 0;

    # Fn lambda (shared access to factor; one line, no braces)
    $var: auto mul <- $lambda(int32 x): x * factor;

    # FnMut lambda (exclusive access to total; two statements on one line)
    $var: auto accum <- $lambda(int32 x): total += mul(x); $ret total;

    $var: int32 res <- apply_twice(2, &mut accum);   # (2*3) + (6*3) = 24

    # $move lambda owning a heap buffer for async/detached execution (zero-argument: no parameter list)
    $var: str owned_tag <- str::from("worker-1");
    $var: auto printer <- $move $lambda: println(owned_tag);     # owned_tag moved into the lambda
    printer();                                       # FnOnce / Fn invocation

    # Needs braces? Then it is not a lambda any more: define a $fn and bind it (best practice)
    $var: auto reporter <- report_total;             # `$fn: "report_total"(int32 t)` defined elsewhere
    $ret res;
}
```

---

## 30.3 `$callable`: First-Class Value-Producing Call Targets (add-only, 2026-11-20)

A `$callable` is a value that, when called, ALWAYS returns a value. It can be a function, a class method, a lambda, the output of an FSM, the output of a pipeline, the output of a process, a routine, or a similar value-producing call target. It can NOT be an object, an FSM itself, a struct or a plain variable (those are `$obj` references, Section 30.4, or ordinary values). `$callable` is distinct from the trait family of 30.1: `Fn`/`FnMut`/`FnOnce` classify closures by what they capture; `$callable` is the one type that ranges over every kind of call target below.

- **Syntax.** In parameters, locals and struct fields: `$callable f` (signature inferred), `$callable[(float64, float64) -> float64] f` (declared signature), and in generic spelling `Container[$callable]` (30.5). Untyped value parameters are written `$var x` (float64 unless a call context or a `$var: T x` declaration says otherwise). Example: `$fn:"const_rule"($var c, $callable f, $var x) { $ret c * f(x); }`. The older spelling `fn(float64) -> float64 f`, used by generated rule rows, means the same as `$callable[(float64) -> float64] f` and is accepted as an alias.
- **Signature (decision).** A declared signature wins. Without one, a parameter takes the signature from its call sites in the body: every call `f(a, b)` fixes the argument count (all arguments `float64`, result `float64` for the derivative rule rows; calls with different argument counts are an error); a callable that is only passed on takes the signature of the receiving parameter of the callee; otherwise the default is `(float64) -> float64`. A local `$callable` without a signature has the default signature. Typing is structural: two callables are interchangeable when their signatures are equal.
- **Call.** `f(x)`, `f(x, y)`, `tbl[i](x)`, `f(g(x))`: the call syntax is the ordinary call syntax; the value of the call is the produced value. A `$callable` is never `void`-returning in this section; a void call target is not a callable.
- **What may be bound, and the conversion rule for each kind.**

| Bound kind | Conversion | Status in the bootstrap front end |
| :--- | :--- | :--- |
| named `$fn` | the function address (`faddr`); call through it is `call.ind` | built |
| non-capturing `$lambda` | the address of the function the lambda body is lifted to | refused: `lambda bound to a callable not in the converted subset` |
| capturing lambda or closure, bound method | a pair `(function address, environment pointer)`; the environment is a struct of the captures (30.1 capture modes); a bound method captures the receiver as its environment | specified, refused |
| FSM output, pipeline output, process output, routine | a thunk adapter: a generated non-capturing function over the state or handle that yields the produced value (one produced value per call; a producer that has none yet blocks or returns `Err` per its own contract) | specified, refused |

- **Not bindable.** An object, an FSM itself, a struct, a plain variable, a container, a class reference: `E2107` `E_CALLABLE_BIND_NOT_CALLABLE`. The front end message is `value bound to a callable is not a function or a callable of the same signature`.
- **Identity.** `$callable` has no equality, no ordering and no hash (`E2108` `E_CALLABLE_NOT_COMPARABLE`; front end: `comparison of callables is not defined`). Pointer identity of function addresses is unspecified (inlining and merging, 30.1).
- **Ownership.** A function address is a plain copyable value. A callable with an environment owns its environment: copying it is `$move` unless the environment is `Copy`; a callable never outlives the objects its environment references (`E2105` rules of 30.1 apply).
- **Storage.** `$callable` values are in the address domain of the process: they are not serializable by name from untrusted data (30.5 rule d).

## 30.4 `$obj` and `$ins`: First-Class References to Objects and Classes (add-only, 2026-11-20)

Interpretation (confirmed by the owner 2026-11-20): `$obj::"object-name"` and the short form `$obj object_name` are a first-class reference to the EXISTING object named `object-name`: a handle usable as an argument, a return value, a field of a class or struct, an element of a container, a stage input of a pipeline, a state variable or an event payload of an `$stmac`. `$ins::"class-name"` and the short form `$ins class_name` are a first-class reference to the CLASS named `class-name`, as a value: the class itself passed around, used to instantiate, to read static members, to check `is`/subclass relations and to select a trait implementation. A callable (30.3) returns a value; an object or class reference is not a callable.

- **Two spellings, one construct.** The quoted form `$obj::"name"` may carry names that are not plain identifiers; the bare form `$obj name` takes a snake_case identifier. Resolution rules are identical. Both resolve at compile time: `$obj` against the bindings in scope, `$ins` against the closed table of classes of the build. Neither is ever resolved from a runtime string.
- **Types in parameter lists, fields, results, containers.** `$obj Account acct` (a reference to an `Account` object), `$ins Account kind` or `$ins kind` (a class reference), the quoted forms `$obj::"Account"`/`$ins::"Account"` as type words, and `Container[$obj Account]`, `Container[$ins]`.
- **Representation.** An object reference is the address of the object's slot (a pointer to the struct layout). A class reference is a constant: the address of the immutable class descriptor in constant data; one descriptor per class, so equal classes give equal addresses.
- **Ownership and borrowing** (docs/engines/memory-safety.md section 3). The default passing mode of an object reference is a shared borrow (`$ref`); `$mut_ref` is an exclusive borrow; `$move` transfers the object into the callee; `$own` makes the callee the owner. A reference may not outlive the object (`E2109` `E_OBJ_REF_OUTLIVES_OBJECT`). The borrow checker is not implemented in the bootstrap profile: these checks are language rules and are UNENFORCED there.
- **Mutability.** Through a shared reference the object is read-only; through `$mut_ref` it is writable. A class reference is immutable.
- **Null.** A reference is never null; absence is `Option[$obj T]`. A class reference is never null.
- **Identity.** `==` on two object references compares identity (the same object); value equality is the object's own `==` on the dereferenced values. Class references compare by identity of the descriptor (`==` is exact class equality; subclass tests are `$is`/`$sub_of` operations on the descriptor).
- **Boundaries.** `$stmac` state variables and event payloads hold object references by reference, and a reference may not escape the machine that owns the object (`E2110` `E_OBJ_REF_ESCAPES_BOUNDARY`); handing an object across a machine boundary is `$move` or a copy of its value. `$pl`/`$ppl` stage inputs take a reference only inside one pipeline instance; across a stage that runs on another core the object is moved or copied, never aliased.
- **Exploit classes** (docs/engines/memory-safety.md section 18.11): no instantiation by a wire-supplied name; `$ins` names are resolved at build time against the closed table and a name that is not in the table is a build error (`E2111` `E_INS_NAME_NOT_IN_CLOSED_TABLE`; front end: `class name is not in the closed table`); an object or class reference decoded from untrusted data does not exist.
- **Cross-language reading.** C++ reference or `T*` to a live object and `typeid`/class descriptor; Java object reference and `Class<T>`; Python object and class objects (`type`); Rust `&T`/`&mut T` and `TypeId` plus a registry of constructors; Vetra: `$obj` and `$ins`, reference semantics with compile-time resolution.
- **Diagnostics.** `object name is not defined`, `object reference to a variable that is not an object`, `object parameter needs a struct type`, `class name is not in the closed table`, `class reference not in the converted subset` (bootstrap front end) and `E2109` to `E2111` above.

## 30.5 Containers of `$obj`, `$ins` and `$callable` (add-only, 2026-11-20)

Rules for every container type. (a) Holding: a container may hold `$obj` references, `$ins` class references and `$callable` values as elements or values; as KEYS (dictionary, set, hash table, ordered tree, priority order) an `$obj` uses identity hash and identity equality, an `$ins` uses descriptor identity, a `$callable` is not hashable and not comparable and is refused as a key (`E2108`); an ordered container of references needs an explicit comparator (no default order). (b) Ownership: a container of references BORROWS the objects (it never frees them; every element reference must not outlive its object); `$move` of an object into a container makes the container the owner (the element type is then `$own` of the class, not `$obj`); a callable with an environment is owned by the container; growth that moves the backing store invalidates element references taken with `&`, not the stored `$obj`/`$ins`/`$callable` values. (c) The container itself is an ordinary value: passed, returned and stored in structs, classes, pipeline stages and `$stmac` state or events like any variable (copy for small fixed arrays of copyable elements, `$move` for owning containers, `$ref`/`$mut_ref` borrow otherwise). (d) Serialization: object, class and callable references are NOT serializable by name from untrusted data (docs/engines/memory-safety.md 18.11); in the unified value container they map to the address domain only through closed compile-time tables (class descriptor index, function table index); a stored form without such a table is refused. (e) Generic spelling: `Container[$obj T]`, `Container[$ins T]`, `Container[$callable]`, `Container[$callable[(float64) -> float64]]`.

| Container | holds `$obj` | holds `$ins` | holds `$callable` | passed as value | notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| fixed array `[T:N]`, `Arr[T:N]` | yes | yes | yes | copy (elements are copyable references) | bootstrap front end: built (`tbl[i](x)`, `$for`, parameters) |
| slice `&[T]` | yes | yes | yes | reference (pointer and length) | specified; bootstrap front end refuses slices of references |
| `$buf` | yes | yes | yes | reference | local `$buf[T:N]` of references built |
| list `$list[T]`, `DynamicArray[T]` | yes | yes | yes | `$move` or borrow | growth invalidates `&` of elements |
| tuple | yes | yes | yes | copy or move per fields | specified |
| dict / map (ordered, unordered) | value: yes; key: `$obj`, `$ins` by identity; callable key refused | yes | value only | `$move` or borrow | ordered variants need a comparator for keys |
| set (ordered, unordered) | yes (identity) | yes (identity) | no (not hashable) | `$move` or borrow | |
| stack, queue, deque | yes | yes | yes | `$move` or borrow | |
| heap / priority queue | yes with a comparator | yes with a comparator | yes (payload, never the priority) | `$move` or borrow | |
| ring buffer | yes | yes | yes | `$move` or borrow | single-producer rules unchanged |
| linked list, tree, graph nodes | yes (node payload) | yes | yes | `$move` or borrow | payload only; node links stay owned by the structure |
| hash table `$ht` | value yes; key by identity | yes | value only | `$move` or borrow | |
| matrix / tensor / polynomial | no (numeric element types only) | no | no | per element dtype | refused |
| string, bytes buffers | no | no | no | per dtype | refused |
| `$stmac` state, event payload | yes (by reference, no escape) | yes | yes (thunk adapters) | per 30.4 boundaries | |
| `$pl` / `$ppl` stage inputs and outputs | yes (no aliasing across cores) | yes | yes | move or copy across stages | |
| parametric family `$param` .. `$ppl` | no (numeric element types only) | no | no | per element dtype | refused |
| user `$struct` / `$cls` containers | yes as fields | yes as fields | yes as fields | per field rules | `$struct` fields of reference type built for `$obj` |

## 30.6 Diagnostics added by 30.3 to 30.5 (add-only)

`E2107` `E_CALLABLE_BIND_NOT_CALLABLE`, `E2108` `E_CALLABLE_NOT_COMPARABLE` (also callable as a key or in an ordered container), `E2109` `E_OBJ_REF_OUTLIVES_OBJECT`, `E2110` `E_OBJ_REF_ESCAPES_BOUNDARY`, `E2111` `E_INS_NAME_NOT_IN_CLOSED_TABLE`, `E2112` `E_CALLABLE_SIGNATURE_CONFLICT` (calls of one callable with different argument counts or a bound value of another signature).

## 30.7 Variadic Parameter Packs: `$var *name`, `$callable *name`, `$var **name` (add-only, 2026-11-21)

A **pack** is a parameter that stands for a sequence of arguments whose length and kinds are fixed at every call site. Vetra is statically typed and its intermediate form (VBF) is SSA with fixed value counts, so packs are COMPILE-TIME packs, in the way of C++ variadic templates and not of Python `*args` (a runtime tuple): the shape of a pack is a property of the call, the function is instantiated once per distinct shape, and every loop over a pack is unrolled when the unit is converted. A sequence whose length is only known while the program runs is not a pack: it uses the container types (`$list[T]`, `&[T]`, `$dict`, Sections 8 to 12 and 3.4).

### 30.7.1 Grammar

```text
pack_param      := "$var" "*" name            # value pack: each element is a group of values (30.7.2)
                 | "$callable" "*" name       # callable pack: each element is one call target (30.3), named at compile time
                 | "$var" "**" name           # keyword pack: each element is a group of named values
pack_function   := "$fn" ":" string "(" { fixed_param "," } pack_param { "," pack_param } ")" [ "->" type ] block
pack_call       := name "(" { expr "," } group { "," group } ")"       # fixed arguments first, then one brace group per pack parameter, in parameter order
group           := "{" [ element { "," element } ] "}"
element         := expr                       # a group of one value (value pack), or the name of a function (callable pack)
                 | "{" [ expr { "," expr } ] "}"                       # a group of values (value pack)
                 | "{" [ name "<-" expr { "," name "<-" expr } ] "}"   # a keyword group (keyword pack); {} is the empty group
splat_call      := target "(" { "*" pack_ref | "**" pack_ref | expr } ")"     # unpack a positional group and a keyword group into one call
lockstep_for    := ( "for" | "$for" ) "(" "{" name { "," name } "}" "<-" "{" splat { "," splat } "}" ")" block
splat           := "*" pack_name | "**" pack_name
pack_ref        := loop_name | pack_name "[" integer "]"
pack_pop        := pack_name "." "pop" "(" "$idx" ":" integer ")" ";"
```

Fixed (ordinary) parameters may precede the pack parameters; a fixed parameter after a pack parameter is refused. `$callable **name` is refused (keyword values are values). The function name of a pack function is a string, like every `$fn` (the call site uses the identifier).

### 30.7.2 Elements, groups and typing

| Pack kind | What one element is | Parameters of an instance | Typing |
| :--- | :--- | :--- | :--- |
| `$var *name` | a group of `m >= 0` values; a bare expression `x` is a group of one | one `$var` parameter per value, named `name_E_J` (element E, value J, counted from zero) | each value is a `$var`: `float64` unless a `$var: T` form says otherwise (30.3); an integer immediate converts exactly to a float constant |
| `$callable *name` | one call target: the name of a `$fn` of the unit (a compile-time call target), or the name of a `$callable` variable or parameter of the caller | a `$fn` name: none, the call target is substituted in the body and every call is a direct call; a callable variable: one `$callable` parameter `name_E`, the body calls it indirectly (`call.ind`), so one instance serves every variable of that position | the signature is the signature of the named `$fn`, or the inferred signature of the callable variable (30.3); a target that is neither (a lambda, a closure, a bound method, an expression) is refused (`E2115`) |
| `$var **name` | a keyword group `{k <- v, ..}` (possibly empty); the names are compile-time identifiers | one `$var` parameter per entry, named `name_E_K` | as `$var *name`; the names are resolved against the parameter names of the callee at the splat call (30.7.4) |

Result type: a declared `-> T` wins; a pack function that declares none and executes `$ret expr;` returns `float64` (the default `$var` type of 30.3). The three functions of the owner's sample (30.7.8) declare no result type.

An element is bound by its position: the pack `{sin_like, cos_like}` has element 0 = `sin_like`, element 1 = `cos_like`. Packs that are iterated together must have the same length (30.7.3).

### 30.7.3 Lockstep `for` over packs (decision: error on length mismatch)

`for ({a, b, c} <- {*pa, *pb, **pc}) { body }` visits the packs in lockstep: iteration `i` binds `a` to element `i` of `pa`, `b` to element `i` of `pb`, `c` to element `i` of `pc`. The loop is unrolled at conversion: the body is emitted once per iteration, each copy in its own block (so `$var` names declared in the body are local to one iteration), and no loop counter exists at run time. The packs may be of different kinds (the sample mixes a value pack, a callable pack, a value pack and a keyword pack).

- **Length rule (decision).** All packs of one `for` must have the same current length; a mismatch is the compile-time error `E2113 E_PACK_LENGTH_MISMATCH` (front end: `pack lengths differ in a lockstep for`). Python `zip` stops at the shortest and silently drops values; Vetra refuses, because a pack length is known at compile time, so a mismatch is always a mistake. Truncation is written explicitly with `pop`.
- **Spelling (decision).** The loops document spells the statement `for (`; the converter's own loop keyword is `$for`. Both spellings are accepted for the lockstep form and mean the same (the dollar form is the canonical keyword spelling, `for` is the documented bare alias, as with `$ret` and `ret`). The ordinary range and sequence loops keep their forms (`conditional,control-and-loops.md` Section 4).
- **Binding.** `a`, `b`, `c` are names of elements: `a` of a value pack with a single value is that value (`c * f(..)`); a group is used through a splat (`*ag`); a callable element is a call target (`f(..)` or passing `f` on as a call target); a keyword group is used through `**kag`. Using a group of several values as one value is `E2118`.
- **Zero iterations.** Empty packs give a loop that emits nothing.

### 30.7.4 Splat calls, indexing, `pop`

- **Splat call.** `f(*ag, **kag)` expands the positional group `ag` into positional arguments and the keyword group `kag` into the remaining parameters of `f` by name. Names are resolved at conversion against the parameter names of the callee: the positional values fill the first parameters, the keyword entries must name exactly the next parameters (any order); a name that is not the parameter at its position is `E2117 E_PACK_KEYWORD_UNRESOLVED` (front end: `keyword pack entry does not fill the parameters of the callee`). A keyword pack never selects a function or a parameter by a runtime string: the names are identifiers written in the source (the exploit-class rule of `docs/engines/memory-safety.md` Section 18.11: no dispatch by runtime-supplied names).
- **Indexing.** `func[0]`, `args[0]`, `kwargs[0]` select element 0 of a pack; the index is an integer literal (or a compile-time constant); `func[0](*args[0], **kwargs[0])` is a splat call of the first call target with the first groups. An index outside the current pack is `E2114 E_PACK_POSITION_INVALID`; an index that is not known at compile time is `E2118 E_PACK_DYNAMIC_INDEX`.
- **`pop`.** `pack.pop($idx:n);` removes element `n` of the pack for the rest of the function body: the pack becomes shorter at compile time (the shorter pack has the shape of the original without that element). `$idx:n` is the named-index argument form: `$idx` is the index word that `$par_for` (`conditional,control-and-loops.md` Section 10.3) already uses for a position, and `name:value` is the argument form of the `$fn:`/`$var:` headers. `n` must be an integer literal; a value-dependent index is `E2118`. `pop` is legal only on a pack parameter; on any other name `x.pop(..)` keeps its meaning of the container method (Sections 8 to 11). Popping all packs by the same index keeps them aligned, as `chain_rule` in 30.7.8 does.
- **Order.** Evaluation order of a splat call: positional values left to right, then keyword values in the order of the callee's parameters.

### 30.7.5 Instantiation and naming (monomorphization)

A function with a pack parameter is a TEMPLATE: it is not converted by itself and has no entity until it is called. Each call fixes a SHAPE: for every pack parameter its length; for every element of a value pack its group size; for every element of a callable pack the callee name; for every element of a keyword pack its entry names. Calls with equal shapes share one instance; a new shape makes a new instance, named deterministically `<function>__<shape>`:

- the shape text lists the pack parameters in order; each pack is written as a count letter (`a` is 0, `b` is 1, `c` is 2, and so on to `z`) and `_`, then one item per element followed by `_`: the group size as a count letter for value and keyword packs (a keyword pack adds `_` and the entry name for every entry), the callee name for a callable pack (the text `_var` for a callable variable);
- examples: `superposition_rule({2.0, 3.0}, {sin_like, cos_like}, {{x}, {x}}, {{}, {}})` is the instance `superposition_rule__c_b_b_c_sin_like_cos_like_c_b_b_c_a_a_` (two constants of one value each; two callees; two groups of one value; two empty keyword groups);
- the instance takes the fixed parameters, then the generated `$var` parameters in pack order, element order, value order; the call site is rewritten to pass the flattened values in the same order;
- instances are functions of the unit that contains the call; a template is not exported and is not visible to importers (an importer repeats the call, which instantiates in its own unit);
- template calls nest: a call inside the argument group of another template call is expanded first (innermost first), and a template body may call another template; the generated instance is an ordinary function, so its calls are expanded in the next round (a bound of sixteen rounds ends a runaway chain with `E2116`);

Conversion therefore needs no run-time pack: there is no tuple, no loop counter and no indirect call; callee names are substituted, so the optimizer sees direct calls it can inline. The cost is code size proportional to the number of distinct shapes, as in C++.

### 30.7.6 Declarations: `=` and `<-`, untyped `$var`

The conventions document `constants,notations-and-operators.md` Section 5.1 defines `<-` and `=` as the same left single assignment; the same holds in declarations: `$var out <- 0;` and `$var out = 1;` are declarations with an initializer, and `out <- out + x;` and `out = out + x;` are assignments. The converter normalizes the bare `=` inside function bodies to `<-` after lexing (outside function bodies `=` keeps its other uses: enum member values, defaults). An untyped declaration `$var out <- expr;` takes the type of its initializer; an integer immediate makes a `float64` variable (30.3). The three sample functions use both spellings in one body on purpose; the difference is only spelling.

### 30.7.7 Cross-language table

| Concept | Python | C++ | Rust | Go | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| positional variadic | `*args`: a runtime tuple | `Args... args`: a compile-time parameter pack | macro repetition `$($x:expr),*`; slices for runtime | `args ...T`: a runtime slice | `$var *args`: a compile-time pack of groups |
| keyword variadic | `**kwargs`: a runtime dict | none (a struct of options) | none (a builder or struct) | none (an options struct) | `$var **kwargs`: a compile-time ordered map name to value |
| unpack at call | `f(*a, **k)` | `f(args...)` | macro expansion | `f(args...)` | `f(*ag, **kag)` |
| iterate | `for x in args`, `zip(a, b)` stops at the shortest | fold expressions `(... + f(args))`, `std::apply`, index sequences | macro repetition, `zip` on iterators | `for _, x := range args` | `for ({a, b} <- {*pa, *pb})` unrolled, error on a length mismatch |
| index and remove | `args[0]`, `args.pop(0)` (runtime) | `std::get<0>(t)`, `tuple_cat` to drop | pattern `[first, rest @ ..]` | `args[0]`, `args[1:]` | `args[0]`, `args.pop($idx:0)` (compile time) |
| callable elements | any object | callable types in the pack | closures / `fn` pointers | func values | named `$fn` only, direct calls |
| instantiation | one function object | one instance per type list | one expansion per macro call | one function | one instance per shape, named `f__shape` |
| runtime-length case | the same syntax | `std::vector`, `std::span` | slices | the same syntax | containers (`$list[T]`, `&[T]`) |

### 30.7.8 Examples (the owner's sample, verbatim)

```vetra
$fn: "superposition_rule"($var *const, $callable *func, $var *args, $var **kwargs){
    $var out <- 0;
    for ({c, f, ag, kag} <- {*const, *func, *args, **kwargs}){ out <- out + c * f(*ag, **kag); }
    $ret out;
}
$fn: "multivariate_product_rule"($callable *func, $var *args, $var **kwargs){
    $var out = 1;
    for ({f, ag, kag} <- {*func, *args, **kwargs}){ out <- out * f(*ag, **kag); }
    $ret out;
}
$fn: "chain_rule"($callable *func, $var *args, $var **kwargs){
    $var out <- func[0](*args[0], **kwargs[0]);
    func.pop($idx:0); args.pop($idx:0); kwargs.pop($idx:0);
    for ({f, ag, kag} <- {*func, *args, **kwargs}){ out <- f(out); }
    $ret out;
}
```

Calls: `superposition_rule({2.0, 3.0}, {sin_like, cos_like}, {{x}, {x}}, {{}, {}})` is `2.0 * sin_like(x) + 3.0 * cos_like(x)`; `multivariate_product_rule({sin_like, cos_like, affine}, {{x}, {x}, {y}}, {{}, {}, {slope <- x}})` is `sin_like(x) * cos_like(x) * affine(y, x)` (the keyword entry fills the second parameter of `affine`); `chain_rule({sin_like, cos_like, sin_like}, {{x}, {}, {}}, {{}, {}, {}})` is `sin_like(cos_like(sin_like(x)))` (the first function is applied to the first groups, then `pop` aligns the three packs and the loop applies the rest to the running value).

### 30.7.9 Diagnostics and what is not covered

New codes in the style of 30.6: `E2113` `E_PACK_LENGTH_MISMATCH` (lockstep `for` over packs of different length), `E2114` `E_PACK_POSITION_INVALID` (`pop` or index outside the current pack), `E2115` `E_PACK_ELEMENT_NOT_CALLABLE` (a callable element that is not a function name), `E2116` `E_PACK_SHAPE_MISMATCH` (a call without one brace group per pack parameter, a pack parameter shape that is not supported), `E2117` `E_PACK_KEYWORD_UNRESOLVED`, `E2118` `E_PACK_DYNAMIC_INDEX` (index or `pop` position not known at compile time, a group used as one value, a pack used as a runtime value). Front end messages: `pack lengths differ in a lockstep for`, `pop or index position is not a compile-time position inside the pack`, `callable pack element is not a function name`, `template call needs one brace group per pack parameter`, `keyword pack entry does not fill the parameters of the callee`, `pack element used as a value without a splat or a single value`, `malformed lockstep for over packs`, `lockstep for names a parameter that is not a pack`, `pack expansion capacity exceeded`, `pack parameter shape not in the converted subset`.

Honest limits of the bootstrap front end (specified here, refused or absent there): (a) runtime-length packs do not exist (use containers); (b) callable pack elements are the names of a `$fn` of the same unit or of a `$callable` variable of the caller (a lambda, a closure, a bound method, a function of an imported unit named as a call target are refused or read as a variable; the single-callable form of 30.3 is the alternative); (c) value packs are `$var` (`float64`); typed packs `$var: T *name` and packs of other kinds are not converted; (d) a pack passed on whole to another template is written by splatting its elements into the group of the inner call (`g({*ag}, ..)` for a value pack, `{**kag}` for a keyword pack); a callable pack is passed element by element; (e) capacities: 16 templates, 32 elements per pack, 128 instances, 4096 expressions per call; (f) packs in methods, classes, lambdas and in imported units are not converted; (g) the lockstep `for` over ordinary values and the pack builtins (`len` of a pack, slicing of a pack) are not defined; (h) the exactness of a derived rule row is a property of the callables, not of the pack form.

## 30.8 Names Found in Data Never Resolve to Code (add-only, 2026-11-21)

Rule: a name, url, key, class name, function name or address that is read from data (a file, a message, a log line, an environment value, a binding, a directory entry) is inert text. It is never used to select a `$obj`, `$ins`, `$callable`, a module, a library or a provider. The names of 30.3 to 30.5 resolve at compile time against closed tables; the only run time selection allowed is by a number or an enum member that the receiver validates against a table compiled into the receiver (for example a provider id or a schema number in `std/net/directory_services`, a callable catalog name or hash in `docs/platform/vvm/36-function-addresses-and-callable-transport.md`). Consequences: (a) no `$ins` is created from a string; (b) a lookup string is never scanned for `${...}` or similar expansions; (c) a key such as `__proto__`, `constructor` or `then` is an ordinary key; (d) a decoder fills plain data structs. Diagnostics: a compile time use of a data value as a name is `E_NAME_FROM_DATA` (proposed; the checker is not built, the library enforces the rule by construction). Library: `docs/std/net/std-directory-services-library.md` sections 7 to 22.

# 31. CROSS-LANGUAGE COMPARISON, MIGRATION, EDGE CASES & TESTING

## 31.1 Cross-Language Struct, Class & Function Comparison

| Feature | Vetra | C (C23) | C++ (C++23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Value struct | `$struct` | `struct` | `struct` | `@dataclass` | `struct` | `record` |
| Polymorphic class | `$cls` (`$attr`, `$mtd`, `$cslf` in bodies, no receiver parameter) | manual | `class` | `class` | `struct` + `dyn Trait` | `class` |
| Function / method | `$fn` / `$mtd` | function | function / method | `def` | `fn` | method |
| Anonymous function (lambda) | `$lambda{$name}(*args, **kwargs)?: body` (`$move`, `Fn`/`FnMut`/`FnOnce`) | None (func ptr) | `[=]` / `[&]` lambda | `lambda` / nested `def` | `\|x\| ...` / `move \|x\|` | `(x) -> ...` |
| Lifetime parameters | `'a`, `'static` + elision rules | None (manual) | C++26 `lifetimebound` | None (GC) | `'a`, `'static` + elision | None (GC) |
| Default & named args | `param <- default`, `name <- val` | None | default args only | default + kwargs | None | None |
| Variadic args | `...any args` / typed pack | `<stdarg.h>` `...` | parameter pack `Args...` | `*args`, `**kwargs` | macros (`vec![]`) | `T... args` |
| Privacy / anti-dunder | `_` / `$_` (no inherit) / `_$` (internal) | `static` | `private` / `protected` | `_` / `__` | `pub` / private | `private` / `protected` |
| Enum | `$enum` (`: u16`, `@error_band`) | `enum` | `enum class` | `enum.Enum` | `enum` | `enum` |
| Namespace | `$namespace`, `@namespace` | none (prefixes) | `namespace` | module | `mod` | `package` |
| Constant | `$const` | `const` / `constexpr` (C23) | `constexpr` / `const` | convention (`UPPER`) | `const` / `static` | `static final` |
| Fixed array | `Arr[T:N]`, literal `[v; N]` (repeat) / `[a, b, c]` | `T a[N]` / `{0}` | `std::array<T, N>` / `{}` | `[0] * N` | `[T; N]` / `[v; N]` | `T[]` / `new T[N]` |
| Struct layout control | `@repr(C)`, `@repr(packed)`, `@align(N)` | `_Alignas`, `#pragma pack` | `alignas`, `#pragma pack` | `ctypes.Structure` | `#[repr(C)]`, `#[repr(packed)]`, `#[repr(align)]` | none (`@Contended`) |
| Destructor | `$drop` | none | `~T()` | `__del__` | `Drop` | `AutoCloseable` / `Cleaner` |
| Method dispatch | static or `vtable` (RTTI `vtable[-1]`) | function pointers | `virtual` | dynamic | static or `dyn` | virtual |

## 31.2 Migration table: C / C++ / Java / Python / Rust constructs to Vetra

| Source construct | Vetra equivalent |
| :--- | :--- |
| C `struct S {int a;};`, C++ `struct`, Rust `struct`, Python `@dataclass`, Java `record` | `$struct:$name <- "S"{ int32 a; }` (+ `@repr(C)` for ABI structs) |
| C++ `class` with `private:`/`protected:` | `$cls` with `_x`, `$_x`, `x_$` visibility sigils (matrix in Section 4.4) |
| C++ `protected` inheritance, Java `extends` (unbounded reuse) | `$cls` with `$parent` + a bounded descriptor: `$idep:set` / `$idep:max` and per-member `$depth`/`$reach`/`$degrade` (4.1.1-4.1.3) |
| C++ `final` / Java `final` (class or method) | `$final $cls` / `$final $mtd`, or `$idep:mode <- "seal"` at the budget boundary (4.1.2) |
| Java `sealed ... permits`, C# `sealed` hierarchy | `$sealed $cls: Base $permits [SubA, SubB]` ([`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 12) |
| Python multiple inheritance / C++ CRTP mixin | `$compose:` for state + `$mix_fields`/`$mix_methods` for injected members; no state is inherited from two parents ([`inheritance-and-composition.md`](inheritance-and-composition.md) Sections 5.1, 5.4) |
| C++ `struct` member by value, Go embedded struct | `$compose: [Data]` and `$delegate:` (5.1, 5.2 of the same document) |
| C++ copy/move constructors, `= delete` | `Clone`/move semantics; `$drop` for cleanup; no user copy constructors |
| Java interface / Rust trait / C++ concept | `$trait` ([`oop-and-meta-programming.md`](oop-and-meta-programming.md)) |
| C++ `std::function` / lambda, Rust `Box<dyn Fn>` / `\|x\|` closure, Java `Function<T,R>` / `(x) -> ...`, Python `lambda` / callable | `$lambda{$name}(*args, **kwargs)?: body` or `$fn` bound to a variable; types `Fn`/`FnMut`/`FnOnce` + `$fn(Args) -> R` pointers (Section 30) |
| C `enum`, C++ `enum class`, Java `enum`, Rust C-like `enum`, Python `Enum` | `$enum` (Section 5) |
| Rust `enum` with payload / `Option` / `Result` | `Option[T]`, `Result[T, E]`; user payload enums via the generics doc |
| C `#define N 10`, C++ `constexpr`, Rust `const`, Java `static final` | `$const: int32:N <- 10;` |
| C `static` local, Rust `static` | module-level `$const` / `$own` global in `$vmem` with explicit tier |
| Python `*args, **kwargs`, C varargs, C++ parameter packs | `...any args` / `*args, **kwargs` / typed pack (Section 3.4) |
| Python default mutable-argument bug | not possible: defaults evaluated per call |
| Python `yield`, C# `yield return`, JS generators | `$yld` in a `$fn` returning `$iter[T]` |
| Python `async def`/`await`, Rust `async fn`, Java `CompletableFuture`, C++ coroutines | `$async $fn`, `await`, `ack`, `$handle[T]` |
| Go goroutines, Erlang processes, Java virtual threads | `$routine`, `$micro_routine`, `$nano_routine` + `$chan[T]`, `$select` (Section 25) |
| C `volatile` register access, `asm` | `$reg`, `$buf`, hardware micro-instructions (Sections 13-14) |
| C `union` / Rust `union` | tagged `Option`/enum; raw reinterpretation via `@repr(C)` struct + `$unsafe` cast |
| C bitfields `int x : 3` | `@repr(packed)` struct with sub-byte `int4`/`uint4` or explicit mask/shift; no implicit bitfield syntax |
| Java `Object.equals/hashCode/toString` | `$@derive(PartialEq, Eq, Hash, Debug)`, `$str`/`$repr` |
| Python `__slots__`, C++ `final` | fixed `$struct` layout; `$cls` without dynamic `$attr` stage |
| C `typedef`, Rust `type`, C++ `using` | type aliases: see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) |

## 31.3 Edge Cases, ABI Layout & Memory Rules
1. **Zero-Sized `$struct` (ZST)**: A `$struct` with zero fields (e.g., marker states `$struct: $state_empty {}`) has size `0` bytes and alignment `1`; arrays of ZSTs consume `0` bytes in `$vmem`.
2. **Lambda Capture & `$borrow_checker`**: Capturing a `$own` value by move into a `$lambda` or `$async` routine makes the outer binding inaccessible (`E0382`); capturing with exclusive access (`&mut` in a capture list) prevents concurrent borrows until the lambda drops.
3. **Anti-Dunder Class Copy & Inheritance**: Instantiated object copy skips trailing `_$` members and raises `E0810` if accessed externally (`obj.foo_$`); child `$cls` inheritance blocks leading `$_` members with `E0809`.
4. **Tail-Call Optimization (TCO)**: Self-recursive tail calls in `$fn` and `$nano_routine` are lowered to jumps in `-O2`/`-O3` (`release`) when no `$drop` destructors remain active in the frame.
5. **Loose example syntax**: examples in Sections 1-24 intentionally keep the original *declaration template* spellings (`{Name}` placeholders, untyped `out = ...`, `*args, **kwargs`); typed, normative signatures are given in Sections 3.4, 25-30. Generic parameter lists (Section 29, `[T: Float, const N: usize]`) use the square-bracket form fixed by owner decision R3-2 (disambiguation rules: Section 10.4 of [`oop-and-meta-programming.md`](oop-and-meta-programming.md)).
6. **Namespace propagation**: an imported file's `@namespace` stays active until toggled (`@namespace:$default` / `$std`); two files exporting the same element name into one namespace is `E0804`-style duplicate-symbol (`ERR_MOD_*` family in the imports document).
7. **Struct field removal (`rm`)**: removing a field referenced by existing instances/layout is a layout-breaking change; the compiler requires an `$overload` version bump when the struct is exported.
8. **`$const` modification**: `@const` re-binding is only allowed before the first use in the same compilation unit or under an `$overload` version; otherwise `E2000`-range `ConstReassigned`.
9. **Enum `rm`**: removing a member that a `$match` references is a compile error at every use site (no silent fall-through).

## 31.4 Testing & Cross-Links
- **Testing**: Test `$struct` field add/modify/remove, `$cls` inheritance with `_` vs `$_` vs `_$` (all rows of the Section 4.4 matrix), default/named arguments, enum `from_discr`/`try_from` boundaries, struct layout assertions (Section 2.4), and `$borrow_checker` diagnostics on moved captures. Use `$test:` for behaviour and `$bench:` for call-overhead (`$fn` vs `$nano_routine` vs `$lambda` vs function pointer).
- **Inheritance descriptors (4.1.1-4.1.3)**: negative `$test`s assert `ERR_OOP_022` (depth widening / out of range), `ERR_OOP_023` (use past a `drop` boundary), `ERR_OOP_024` (write above the granted `$reach`), `ERR_OOP_025` (override of a `seal`/`const` member), `ERR_OOP_026` (level above `$idep:max` / past a `refuse`/`seal` boundary), `ERR_OOP_027` (an observation across a `flatten` boundary), `ERR_OOP_028` (contradictory `$state`/`$share`/`$reach`) and `ERR_OOP_029` (descriptor spelling/kind). Positive tests assert the ladder table of 4.1.3 through `$depth_of`/`$reaches` at `$comptime`, and a flattened hierarchy is compared field-by-field against its pre-transform layout (`lang/cls_flatten_layout` asserts the golden `sizeof` and offsets of `L0..L4`; `lang/cls_flatten_parent_field`, `lang/cls_flatten_super` and `lang/cls_flatten_hook` assert the routed member, `$super` and `_vh_` field). Repeat the visibility matrix for inherited members whose `$depth` ends above or below the sigil boundary.

```vetra
$bench: "call_overhead_direct_vs_lambda"(iterations: 1000, warmup: 50) {
    $var: uint64 acc <- 0u64;
    $var: auto add <- $lambda(uint64 a, uint64 b): a + b;
    for (i in 0..1000000) { acc <- add(acc, i as uint64); }
    black_box(acc);
}
```

- **Cross-Links**:
  - OOP & RTTI (`$typeid`, `vtable[-1]`): [`oop-and-meta-programming.md`](oop-and-meta-programming.md)
  - Dunder & anti-dunder rules: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
  - Generics & templates: [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md)
  - Collections (list/dict/set/queue/hash-table full APIs): [`collections-and-data-structures.md`](collections-and-data-structures.md)
  - State machine rules: [`state-machines.md`](state-machines.md)
  - Error codes and bands: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
  - Inheritance parameters, levels, degradation and composition: [`inheritance-and-composition.md`](inheritance-and-composition.md)
