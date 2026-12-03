# END-TO-END ERROR HANDLING, DIAGNOSTICS & PANICS SPECIFICATION

- **NOTE**: This specification defines the complete error handling conventions, algebraic result/option types, panic/recover subsystems, diagnostic compiler formatting, and zero-cost stack unwinding mechanics of **Vetra**.
- **NOTE**: For the full Standard Library API surface covering `Result`/`Option`/`Expected`, standard exceptions, POSIX/`Errc`, hardware traps, resilience combinators, `$@` error decorators, and custom error/exception authoring, see [`std-errors-library.md`](../std/core/std-errors-library.md) (`$std::errors`), and for CPU hardware/software/customizable interrupts (`#DE`, `#PF`, `#GP`, `#UD`, `#AC`, `IsrErrorBridge`, `InterruptError` `E8201..E8218`), see [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) (`$std::interrupts`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 dunder diagnostics (`E0801`–`E0810`, including `E_DUNDER_LENGTH_EXCEEDED`, `E_UNREGISTERED_DUNDER`, `E_FORBIDDEN_DOLLAR_UNDER_INHERIT`, and `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL`) are detailed in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

**Contents**: 1 `Result`/`Option` (1.4 combinators, 1.5 `?` desugaring, 1.6 error chains, 1.7 ABI, 1.8 strategy choice, 1.9 `ErrorGroup`, 1.10 arithmetic faults) · 2 panic/recovery (2.4 hooks, 2.5 unwind safety, 2.6 assertions, 2.7 exit status, 2.8 stack/OOM, 2.9 strategy matrix) · 3 diagnostics (3.4 data model, 3.5 lint levels, 3.6 layout, 3.7 JSON/SARIF, 3.8 runtime sinks, 3.9 run-time warnings, 3.10 quality rules) · 4 unwinding (4.3 tables/cost) · 5 `$stmac` fault recovery · 6 routine isolation (6.3 handle errors, 6.4 supervision, 6.5 pipelines) · 7 reference (7.7 cross-language map, 7.8 FFI, 7.9 tests, 7.10 platform) · 8 error-code registry (8.14 governance).

> **Execution classes in this document**: `Result`/`Option` combinators, `?`, `$defer`/`$drop` are inline value operations (no gate). `$panic` is a synchronous non-returning transfer (not a blocking API). Everything that reports a failure *across* routines, handles or interrupts (`$handle[Result[T, E]]`, DLQ routing, warning emission, supervision restart) is **ASYNC**. The only **SYNC-GATE** items touched here are top-half ISR acknowledgement and the atomic completion-slot publish of a `$handle`.

---

# 1. ALGEBRAIC RESULT & OPTION TYPES (Result[T, E], Option[T])

Vetra prioritizes explicit, type-safe, non-throwing recoverable error handling via sum types.

## 1.1 The Result[T, E] Type
- `Result[T, E]`: An algebraic enum representing either success (`Ok(T)`) or failure (`Err(E)`).
- Eliminates silent failures, unhandled return codes, and unexpected exceptions on the happy path.

```vetra
@error_band("E60000..E60019")
$enum: FileError : uint16 {
    NOT_FOUND = 60001,
    PERMISSION_DENIED = 60002,
    DISK_FULL = 60003
}

$fn:"open_telemetry_file"(str path) -> Result[FileHandle, FileError] {
    if (!vfs.exists(path)){
        $ret Err(FileError::NOT_FOUND);
    }
    FileHandle handle = vfs.open(path);
    $ret Ok(handle);
}
```

## 1.2 Monadic Error Propagation (? Operator & $try)
- The `?` postfix operator (or `$try` prefix) unwraps an `Ok(T)` value or early-returns the `Err(E)` immediately to the calling function:

```vetra
$fn:"load_configuration"(str config_path) -> Result[Config, FileError] {
    # If open fails, returns Err immediately; otherwise assigns FileHandle
    FileHandle file = open_telemetry_file(config_path)?;
    Config cfg = parse_config(file)?;
    $ret Ok(cfg);
}
```

## 1.3 The Option[T] Null-Safety Type
- `Option[T]`: Eliminates null pointer dereference bugs by wrapping an optional value in `Some(T)` or representing absence with `None`:

```vetra
$fn:"find_sensor"(uint32 sensor_id) -> Option[SensorRef] {
    if (registry.contains(sensor_id)){
        $ret Some(registry.get(sensor_id));
    }
    $ret None;
}

# Matching on Option[T]
Option[SensorRef] opt_sensor = find_sensor(42);
match (opt_sensor){
    case Some(sensor): sensor.calibrate();
    case None: log("Sensor 42 not detected.");
}
```
## 1.4 Combinator Contract (Language-Level; Signatures Are Normative in `$std::errors`)

The complete method set of `Result[T, E]` and `Option[T]` is declared in [`std-errors-library.md`](../std/core/std-errors-library.md) Section 3; this table fixes the **semantics every implementation must satisfy** and maps it to the upstream vocabularies. All of these are pure value operations: execution class **inline / non-blocking** (no gate, no allocation, no `$handle`); closures passed in are ordinary `$fn` values and may themselves be `ASYNC` only when the method is called inside an `$async` context.

| Vetra | Semantics (invariants) | Rust | C++23 `std::expected` / `optional` | Java | Python |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `is_ok` / `is_err` | tag test; no side effect | `is_ok` / `is_err` | `has_value()` | `Optional.isPresent` | `isinstance` on a result wrapper |
| `ok()` / `err()` | consumes the value; discards the other side (runs its `$drop` exactly once) | `ok` / `err` | `value_or` / `error()` | n/a | n/a |
| `map(f)` | applies `f` to `Ok` only; `Err` passes through bit-identical | `map` | `transform` | `Optional.map` | n/a |
| `map_err(f)` | applies `f` to `Err` only; used to cross error layers | `map_err` | `transform_error` | n/a | `raise X from e` |
| `and_then(f)` | `f: T -> Result[U, E]`; short-circuits on `Err` (monadic bind) | `and_then` | `and_then` | `flatMap` | n/a |
| `or_else(f)` | `f: E -> Result[T, E2]`; recovery | `or_else` | `or_else` | `Optional.or` | `try/except` |
| `and(r)` / `or(r)` | eager variants; the unused argument is dropped | `and` / `or` | n/a | n/a | n/a |
| `unwrap` / `expect(msg)` | `$panic` on `Err`/`None`; message embeds `E`'s `message()` and the call-site `SourceLocation` | `unwrap` / `expect` | `value()` (throws `bad_expected_access`) | `Optional.get` / `orElseThrow` | `.value` |
| `unwrap_or(x)` / `unwrap_or_else(f)` / `unwrap_or_default` | total functions; `unwrap_or` evaluates its argument eagerly, `_else` lazily | same | `value_or` | `orElse` / `orElseGet` | `dict.get(k, d)` |
| `map_or(d, f)` / `map_or_else(g, f)` | fold to a single value | same | n/a | `Optional.map(...).orElse` | n/a |
| `inspect(f)` / `inspect_err(f)` | observe without consuming; `f` must not panic (a panic inside `inspect` is a normal panic) | same | n/a | `peek` (streams) | n/a |
| `flatten` / `transpose` | collapse nested `Result[Result[..]]` / swap `Result[Option[T]]` <-> `Option[Result[T]]` | same | n/a | n/a | n/a |
| `ok_or(e)` / `ok_or_else(f)` (on `Option`) | lift absence to a typed error | same | n/a | `orElseThrow` | n/a |
| `context(msg)` / `with_context(f)` | wrap `E` into `AnyError` keeping the causal chain; `with_context` is lazy | `anyhow::Context` | n/a | `new Exception(msg, cause)` | `raise X from e` |
| `try_collect(iter)` | first `Err` aborts and is returned; remaining items are not pulled (short-circuit) | `collect::<Result<Vec<_>,_>>` | n/a | n/a | n/a |
| `as_ref` / `as_mut` | borrow the payload without moving | same | `operator*` | n/a | n/a |

`Result[T, E]` and `Option[T]` are `@must_use` (see `DIR-ATTR-001` in [`directives-and-build-profiles.md`](directives-and-build-profiles.md)): discarding one without inspection raises the `unused_must_use` lint (warn in `$dev`, deny in `$release` and under `__mk_strict__`). The deliberate discard form is `discard(call());` (defined in [`conditional,control-and-loops.md`](conditional,control-and-loops.md)).

## 1.5 `?` / `$try`: Exact Desugaring

For `expr?` with `expr: Result[T, SrcE]` inside a `$fn`/`$mtd`/`$lambda` whose return type is `Result[U, TgtE]`:

```text
match (expr) {
    case Ok(v):  v                                                   # type T, zero allocation
    case Err(x): { <run $defer / $drop of live locals in LIFO order>;
                   $ret Err(FromError[SrcE]::from_err(x)); }         # type-checked at compile time
}
```

Rules:
1. `FromError[E] for E` is the implicit identity impl; any other conversion needs an explicit `$impl: FromError[SrcE] for TgtE` (std-errors Section 3, Section 12). No conversion is guessed from names or numeric bands. A missing impl is a type error in the `E1000` family.
2. `expr?` on `Option[T]` in an `Option[U]`-returning function returns `None`. Mixing (`Option` operand in a `Result` function, or the reverse) is a type error; use `ok_or`/`ok_or_else`/`ok()`.
3. The early return is a **normal return**: `$defer`, `$finally`-style guards and `$drop` run in reverse declaration order; no unwinding machinery (Section 4) is involved, so `?` is legal and cheap under `-C panic=abort`.
4. In an `$async` function the function's `$handle[Result[U, TgtE]]` completes with the `Err`; `?` never blocks and never suspends by itself. `$await h?` first awaits (the awaiting itself is ASYNC) then applies `?` to the produced `Result`.
5. In `$main`, a `Result[void, E]` return is mapped to the process exit status by Section 2.7.
6. `?` is not allowed in a `$iter[T]` generator body (the item type is `T`, not `Result`); write generators over `Result[T, E]` items instead (`$iter[Result[T, E]]`) and `$yld Err(x)` explicitly.
7. `?` inside a `$lambda` applies to the lambda's own return type, never to the enclosing function.
8. `$try expr` is the prefix spelling with identical semantics; both lower to the same HIR node, so diagnostics (`E0382`, `E1000` family) are identical.

```vetra
@error_band("E60100..E60119")
$enum: LoadError : uint16 {
    ERR_LOAD_IO = 60100,
    ERR_LOAD_PARSE = 60101,
    ERR_LOAD_SCHEMA = 60102
}

$impl: FromError[FileError] for LoadError {
    $fn:"from_err"(FileError e) -> LoadError { $ret LoadError::ERR_LOAD_IO; }
}

$fn:"load_port"(str path) -> Result[uint16, LoadError] {
    $var: FileHandle f <- open_telemetry_file(path)?;      # FileError -> LoadError via FromError
    $defer { f.close(); }                                  # runs on both `?` early-return and normal return
    $var: Config cfg <- parse_config(f).map_err($lambda(_): LoadError::ERR_LOAD_PARSE)?;
    $ret cfg.port().ok_or(LoadError::ERR_LOAD_SCHEMA);
}
```

> **Resolved (R3-4)**: the anonymous function literal is `$lambda{$name}(*args, **kwargs)?: body` (`map_err($lambda(_): ...)`); the former `|args| expr` closure spelling is not Vetra. Definition: [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 30.1.

## 1.6 Error Trait, Causal Chains and Context

Every error type implements `$trait: Error` (`code`, `message`, `source`, `category`, `is_transient`, `backtrace`, `diagnostic`; std-errors Section 2). The language contract:

- `code()` of an `@error_band` enum returns the registry code (absolute mode: the discriminant; offset mode: `lo + discriminant`); `error_id` strings are `"E"` + zero-padded decimal (Section 8.5.2).
- `source()` returns the *direct* cause only; `ErrorChain` walks to the root; `root_cause()` returns the last element. A chain is acyclic by construction (an error is moved into its wrapper); a cycle reachable through `source()` is a library bug and `ErrorChain::next` stops after `4096` links with a diagnostic note rather than looping.
- `AnyError` is the only heap-allocating error type (one allocation per wrapper, `$vmem.$tier2_dram`); typed `$enum` errors are allocation-free.
- Backtrace capture is lazy and controlled by `LG_BACKTRACE` (`0` off, `1` raw frames, `full` symbolicated); `Backtrace::disabled()` is a zero-cost sentinel; capture cost (`~1-4 us` per 32 frames raw) is paid at the *wrapper* creation, not on `?` propagation.

```vetra
$fn:"describe_chain"(&AnyError err) -> Vec[String] {
    $var: Vec[String] lines <- Vec::new();
    $var: ErrorChain chain <- err.chain();
    $var: uint32 depth <- 0u;
    while (depth < 64u) {
        match (chain.next()) {
            case Some(e): { lines.push(f"{depth}: [E{e.code():04}] {e.message()}"); }
            case None: { $ret lines; }
        }
        depth = depth + 1u;
    }
    $ret lines;
}
```

## 1.7 Layout and ABI of `Result` / `Option` (Normative for All Targets)

| Type | Layout rule | Size examples |
| :--- | :--- | :--- |
| `Option[&T]`, `Option[$own Box[T]]`, `Option[$handle[T]]` | null niche: `None` = all-zero pointer | 8 bytes (x86-64, ARM64) |
| `Option[bool]` / `Option[Enum]` | niche in invalid bool/enum value | 1 byte / size of enum |
| `Result[void, E]` with `E` a fieldless `$enum : uint16` | success is a reserved zero value only if the enum has no zero variant; otherwise a 16-bit tag + 16-bit payload | 2 or 4 bytes |
| `Result[T, E]` general | `tag : uint8` + payload union aligned to `max(align(T), align(E))` | `Result[uint32, uint16 enum]` = 8 bytes |
| error `$enum` with payload variants (`ErrSpawnFailed(int32)`) | tagged union; tag is the `@error_band` discriminant narrowed to `uint16` | 8 bytes |

Return convention: values up to 16 bytes are returned in registers (System V x86-64: `rax:rdx`; AAPCS64: `x0:x1`; Win64: up to 8 bytes in `rax`, larger via hidden `sret` pointer); larger values use the hidden `sret` out-pointer. `?` therefore compiles to one compare-and-branch on the tag (`test`/`cbz`) with the cold path marked `@cold`. Because the discriminant of an `@error_band` enum is the registry code, formatting `[E8320] VmemErrc::...` needs no lookup table on the happy path.

## 1.8 Choosing the Right Mechanism

| Situation | Mechanism | Never use |
| :--- | :--- | :--- |
| Expected, recoverable failure (I/O, parse, validation, network) | `Result[T, E]` with a band-mapped `$enum` | `$panic`, sentinel return values |
| Value may legitimately be absent | `Option[T]` | `Result` with a dummy error |
| Violated invariant / programmer bug / impossible state | `$panic` (+ `$recover` only at supervision boundaries) | `Result` (hides the bug) |
| Hardware fault, signal, ECC, CPU exception | trap bridge -> `Result[T, HardwareFault]` or `$panic` per policy ([`std-interrupts-library.md`](../std/systems/std-interrupts-library.md)) | polling `errno` |
| Several independent failures to report together | `ErrorGroup` (Section 1.9) | picking an arbitrary first error |
| Async work failing / cancelled | `$handle[Result[T, E]]`, `$handle` state (Section 6.3) | detached routines that swallow errors |
| Foreign (C) status-code API | wrap once at the FFI edge into `Result` | leaking raw `int` codes into Vetra APIs |
| Cleanup that must run on every path | `$defer` / `$drop` | duplicated cleanup before each `$ret` |

## 1.9 Aggregate Errors (`ErrorGroup`)

Python 3.11 `ExceptionGroup`/`except*`, Java `Throwable.addSuppressed`, and Go `errors.Join` all solve "more than one failure". Vetra uses a plain value type, not a new control-flow construct:

```vetra
$struct: ErrorGroup {
    $field: str message;
    $field: Vec[AnyError] errors;          # insertion order = completion order is NOT used; order is by task index
    $fn:"len"() -> usize;                                   # read-only
    $fn:"find"[E: Error]() -> Option[&E];                    # read-only; first member of type E
    $fn:"split"[E: Error]() -> (Vec[E], Option[ErrorGroup]); # consumes the group; `except*` analogue
}

$impl: Error for ErrorGroup {
    $fn:"code"() -> i32 { $ret $cslf.errors[0].code(); }             # first member's code (groups are never empty)
    $fn:"message"() -> String { $ret f"{$cslf.message}: {$cslf.errors.len()} errors"; }
}

$fn:"collect_all"[Iter, T, E: Error](Iter results) -> Result[Vec[T], ErrorGroup];
```

> **PENDING CONVENTION (R2-A3-10)**: `ErrorGroup`, `collect_all`, and the `split` (`except*`) analogue are not yet in `$std::errors`; the form above is proposed (value type + library functions, no new keyword). Cleanup errors raised while an error is already in flight (Java *suppressed*) are attached with `AnyError::context`-style `with_suppressed(e)` on the same type.

```vetra
$fn:"validate_all"(&Config cfg) -> Result[void, ErrorGroup] {
    $var: Vec[AnyError] problems <- Vec::new();
    $if (cfg.port == 0u) { problems.push(AnyError::msg("port must be non-zero")); }
    $if (cfg.workers > 4096u) { problems.push(AnyError::msg("workers exceeds 4096")); }
    $if (problems.is_empty()) { $ret Ok(()); }
    $ret Err(ErrorGroup { message: "invalid configuration", errors: problems });
}
```

## 1.10 Arithmetic, Conversion and Bounds Faults (Where They Land)

| Fault | `$dev` (`overflow-checks=on`) | `$release` (`overflow-checks=off`) | Explicit alternative (always defined) | C / C++ | Java | Python | Rust |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| signed/unsigned integer overflow | `$panic` | two's-complement wrap (defined, never UB) | `checked_*` -> `Option`, `wrapping_*`, `saturating_*`, `overflowing_*` | signed overflow is UB | silent wrap | arbitrary precision | same split |
| division / remainder by zero (integer) | `$panic` | `$panic` (always checked) | `checked_div` | UB / `SIGFPE` | `ArithmeticException` | `ZeroDivisionError` | panic |
| shift count `>= width` | `$panic` | masked by width (defined) | `checked_shl` | UB | masked | n/a | panic / masked |
| out-of-bounds index | `$panic` (`E0401` when statically provable) | `$panic` (bounds checks stay on unless `@unchecked_index` in `$unsafe`) | `get(i) -> Option` | UB | `ArrayIndexOutOfBounds` | `IndexError` | panic |
| narrowing cast | compile error `E1042` unless explicit `as`; lossy `as` truncates | same | `try_into -> Result[T, CastErrorKind]` (`E13240..E13259`) | implementation-defined | explicit cast truncates | n/a | `as` truncates |
| float invalid / div-by-zero | IEEE-754: `NaN` / `Inf`, flags in `$fenv`; no panic | same | `$fenv::trap(FE_INVALID)` converts to `FloatingPointError`-style `Err` | `fenv.h` | no trap | `FloatingPointError` only in `numpy` errstate | no trap |
| allocation failure | `$vmem` tier fallback then `Err(E8304)`/`E8309` class | same | `try_alloc -> Result` | `NULL` / `bad_alloc` | `OutOfMemoryError` | `MemoryError` | abort / `try_reserve` |
| stack overflow | guard page -> `SIGSEGV` on alt-stack -> `$panic` "stack overflow" (then abort: unwinding on an exhausted stack is unsafe) | same | `@stack_budget(bytes)` static check (`--emit-stack-sizes`) | UB / crash | `StackOverflowError` | `RecursionError` | abort |

> **PENDING CONVENTION (R2-A3-11)**: the `checked_*`/`wrapping_*`/`saturating_*`/`overflowing_*` method family, `@unchecked_index`, `@stack_budget`, `try_alloc` and the `overflow-checks` profile key are the Rust/C23 `<stdckdint.h>` analogues; their normative names belong in [`operations.md`](operations.md) / [`constants,notations-and-operators.md`](constants,notations-and-operators.md); this file only fixes *where the fault lands*.



---

# 2. PANIC & RECOVERY SUBSYSTEM ($panic, $recover)

For unrecoverable bugs, hardware anomalies, and contract violations, Vetra provides controlled panics.

## 2.1 Triggering Panics ($panic)
- `$panic`: Immediately aborts normal sequential execution, emits a source-correlated diagnostic backtrace, and initiates unwinding or immediate termination:

```vetra
$fn:"divide_exact"(int64 a, int64 b) -> int64 {
    if (b == 0){
        $panic("Fatal Division By Zero encountered in divide_exact() at cycle ", current_cycle());
    }
    $ret a / b;
}
```

## 2.2 Panic Strategies: Unwind vs. Abort
The compilation engine supports two panic strategies configurable via build profiles:
1. `-C panic=unwind` (Default): Executes two-phase stack unwinding, calling destructors (`$drop`) for all stack-allocated variables and returning memory to `$vmem`.
2. `-C panic=abort`: Immediately executes a hardware halt instruction (`UD2` on x86-64, `UDF` on ARM64), generating a minidump with zero runtime unwinding binary overhead (ideal for avionics, medical devices, and embedded microcontrollers).

## 2.3 Panic Trapping & Handle Recovery ($recover)
- `$recover`: Creates a protective barrier around worker handles, async pipelines, and thread pools, preventing an individual thread's panic from crashing the entire process:

```vetra
$handle: "h_worker" <- $async $fn:"worker_job"(){
    try {
        risky_computation();
    } catch ($panic_payload panic_err) {
        # Trapping panic to keep worker handle alive
        log("Recovered from panic in handle h_worker: ", panic_err.message);
        $recover("h_worker");
    }
    ack "h_worker";
};
```
## 2.4 Panic Payloads, Hooks and the Double-Panic Rule

- `$panic(args...)` formats its arguments with the `$format` machinery into a `PanicPayload { message, cause, location }` (std-errors Section 6.3). The `SourceLocation` is the call site (`$source_location` intrinsic), not the panic runtime.
- A **panic hook** (`set_panic_hook`) runs *before* unwinding starts, on the panicking thread/routine, with the stack intact; it receives `PanicInfo { payload, thread_id, backtrace }`. The default hook prints `thread '<name>' panicked at <file>:<line>:<col>: <message>` plus a backtrace if `LG_BACKTRACE` is set, to `stderr`. A hook must not allocate from a tier that may be exhausted (`$vmem.$tier0_cache`/`$tier1_vram` hooks are rejected at install time with `E5000`-range) and must not panic: a panic inside a hook, or a panic raised while `$drop` runs during phase 2, is a **double panic** and executes `abort` (`UD2` / `UDF`) immediately with a minidump (Section 7.4).
- Per-thread panic count: the runtime keeps `panicking: bool` in the routine control block so `$drop` can ask `$std::except::panicking()` (analogue of C++ `std::uncaught_exceptions`, Rust `thread::panicking`) and avoid fallible cleanup while unwinding.
- Panic payload types: `str`/`String` message (the `$panic` default), or any `$own dyn Error` via `$panic_with(err)`; `$recover` hands back a `PanicPayload` whose `downcast_ref[E]` recovers the original typed error.
- `$panic` is **SYNC** by nature (it never returns and does not use the scheduler); it is not a blocking API and not a SYNC-GATE of the Hyper-Async model; the *consequences* (routing to `$tc.dead_letter_ch`, respawn) are ASYNC.

## 2.5 `$recover` Semantics and Unwind Safety

`$recover` / `catch_unwind` is a **containment boundary**, not a general `try`. Rules:

1. It is only effective under `-C panic=unwind`; under `-C panic=abort` the guarded block runs but a panic aborts the process (Section 2.9).
2. Everything captured by reference into the guarded block is *possibly torn* after a panic. Vetra's unwind-safety rule (analogue of Rust `UnwindSafe`): a `&mut` borrow may cross a `$recover` boundary only if the type is marked `@unwind_safe` or the call site wraps it in `AssertUnwindSafe(...)`; `Mutex`-like types become *poisoned* when a guard is dropped while panicking and return `Err(PoisonError)` from `lock()` (opt-out: `ParkingMutex`, which never poisons).
3. Re-raising is explicit: `resume_unwind(payload)` continues unwinding without invoking the hook again.
4. A `$recover` inside `$drop` while panicking is allowed only if it is the outermost fence (otherwise double-panic abort).
5. Panics never cross an `$async` boundary silently: the `$handle[T]` of a panicked async routine reports `Err(PanicPayload)` to its awaiter (Section 6.3).
6. FFI boundaries abort (`ERR-FFI-001`, Section 7.2 rule 6) unless the import is declared `unwind`.

> **PENDING CONVENTION (R2-A3-13)**: `$panic_with`, `resume_unwind`, `AssertUnwindSafe`, `@unwind_safe`, `PoisonError`/`ParkingMutex` and `$std::except::panicking()` are proposed names; `set_panic_hook`, `catch_unwind` and `PanicPayload` already exist in [`std-errors-library.md`](../std/core/std-errors-library.md) Section 6.

```vetra
$fn:"run_plugin"(&Plugin p, &Request req) -> Result[Response, PluginFailure] {
    $var: r <- catch_unwind($lambda: p.handle(req));          # fence: a plugin bug must not take the host down
    match (r) {
        case Ok(resp):  $ret Ok(resp);
        case Err(pay): {
            log("plugin panicked at ", pay.location.file_path, ":", pay.location.line_no, ": ", pay.message);
            $ret Err(PluginFailure::Panicked(pay.message));
        }
    }
}
```

## 2.6 Assertions, Unreachable Code and Contracts

| Facility | Behaviour | Release behaviour | Upstream |
| :--- | :--- | :--- | :--- |
| `assert_eq(a, b)`, `assert_ne`, `assert_true`, `assert_close(a, b, tol)` (`$std::testing`) | `$panic` with both operands printed (`left`/`right`) and `SourceLocation` | kept (they are test tools; not compiled out unless inside a `$test` stripped build) | gtest `ASSERT_*`, JUnit `assertEquals`, `pytest` rewrites |
| `$debug_assert(cond, msg)` | checked only when `debug-assertions=on` | removed; condition not evaluated | `assert` with `NDEBUG`, Rust `debug_assert!` |
| `$assert(cond, msg)` | always checked | kept | Rust `assert!`, C `assert` (without `NDEBUG`) |
| `$unreachable()` | in `$dev`: `$panic("entered unreachable code")`; in `$release` it is the optimiser hint `@unreachable` | UB-free hint only inside `$unsafe`; otherwise lowered to `$panic` | `__builtin_unreachable`, Rust `unreachable!` / `unreachable_unchecked` |
| `$todo()` / `$unimplemented()` | `$panic` with fixed message | kept | Rust `todo!`/`unimplemented!` |
| Preconditions (`@requires(expr)`), postconditions (`@ensures(expr)`), invariants (`@invariant(expr)`) | checked in `$dev`; `$release` follows `contracts=off|observe|enforce` (`enforce` panics, `observe` logs once per site) | | C++26 contracts (`pre`/`post`/`contract_assert`), Java `assert`, Eiffel |

> **PENDING CONVENTION (R2-A3-14)**: `$assert`, `$debug_assert`, `$unreachable`, `$todo`, `$unimplemented`, `@requires`/`@ensures`/`@invariant` and the `contracts` profile key are not defined in `docs/conventions/`; proposed forms mirror C++26 contracts and Rust assertion macros. `assert_eq` & co. are defined in [`modules-and-package-manager.md`](modules-and-package-manager.md) (`$std::testing`) and std-testing docs.

## 2.7 Process Exit Status: `$main` Return, `Termination` and Abnormal Exit

| `$main` return type | Exit status |
| :--- | :--- |
| `void` / `int32` | `0` / value truncated to `0..127` (values `>= 128` reserved for signal exits) |
| `Result[void, E]` | `Ok` -> `0`; `Err(e)` -> diagnostic `[E####] message` (with causal chain) on `stderr`, exit `1` |
| `Result[int32, E]` | `Ok(n)` -> `n`; `Err` as above |
| implements `$trait: Termination` (`fn report() -> ExitCode`, consuming the value) | as returned (analogue of Rust `Termination`, Java `System.exit`, C `exit`) |

An uncaught `$panic` in the main routine: unwinding completes (phase 2), then exit `101`; `-C panic=abort`: `134` (`128 + SIGABRT`); fatal hardware trap: `128 + signo` (`SIGSEGV` -> `139`, `SIGILL` -> `132`, `SIGFPE` -> `136`). The CLI-level exit-code groups are in [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) §5.3. Exit status `101` for panics and `ExitCode` registry (`sysexits.h` parity: `64` usage, `65` data, `66` no input, `69` unavailable, `70` software, `73` cannot create, `74` I/O, `75` temp-fail, `77` permission, `78` config) follow the `ExitCode` enum registered in Section 8.13 (`E13620..E13649`, `discr: "external"`).

> **PENDING CONVENTION (R2-A3-15)**: `$trait: Termination` and exit status `101` for panics are proposed (Rust parity); the rest of this table restates existing CLI behaviour.

## 2.8 Stack Overflow, Out-of-Memory and Resource Exhaustion

- **Stack overflow**: each routine stack ends in a guard page. The fault is delivered on a pre-registered alternate signal stack (`sigaltstack` / Windows `SetThreadStackGuarantee`); the handler prints `thread '<name>' has overflowed its stack` and **aborts** (never unwinds: the stack has no room for cleanup frames). Micro/nano routines have static frame budgets checked at compile time (`--emit-stack-sizes`); exceeding the budget is a compile-time `E3000`-range diagnostic.
- **Out-of-memory**: allocation walks the `$vmem` tier fallback policy; when every permitted tier is exhausted the allocator returns `Err` through `try_alloc`-style APIs and **panics** through the infallible ones (`Box::new`-style), with the diagnostic `ERR_VMEM_*`/`E8304`/`E8309` class code; on a catastrophic fallback (`E8309`) the engine checkpoints and shuts down per the ECC/checkpoint plan.
- **Descriptor/handle exhaustion** (`EMFILE`, `ENFILE`): ordinary `Errc` values (`E13000..E13199`, offset mode) returned through `Result`; never a panic.
- **Poisoned worker**: Section 6.1.

## 2.9 Panic Strategy Matrix

| Property | `-C panic=unwind` (default `$dev`/`$release`) | `-C panic=abort` (`$bootstrap`, `$baremetal`, `$realtime`) |
| :--- | :--- | :--- |
| `$drop` / `$defer` run on panic | yes (phase 2) | no |
| `$recover` / `catch_unwind` | effective | no-op fence (panic aborts) |
| Binary size | `+5..12 %` for `.eh_frame`/LSDA tables | smallest |
| Happy-path cost | zero | zero |
| Worker isolation (Section 6.1) | per-routine | per-process (supervisor restarts the process) |
| Crash artefact | backtrace + optional minidump | minidump (`UD2`/`UDF` at fault site) |
| Mixed-mode linking | an `unwind` crate may link into an `abort` binary (its landing pads are discarded) but not the reverse (`E5000`-range link error) | |



---

# 3. COMPILER DIAGNOSTIC FORMATTING & ERROR CATALOG (E0001–E6999 compile-time; runtime bands in Section 8)

The compiler generates human-readable diagnostics with source code context, column spans, ANSI color formatting, and automated machine-readable suggestions.

## 3.1 Diagnostic Report Layout
```
error[E0382]: use of moved value: `sensor_buffer`
  --> src/compute/kernel.vtra:42:15
   |
40 |     $own Arr[float32:1024] sensor_buffer = allocate($vmem.$tier1_vram);
   |                            ------------- value originated here
41 |     consumer_handle.ingest($move(sensor_buffer));
   |                            -------------------- value moved into `consumer_handle`
42 |     float32 val = sensor_buffer[0];
   |                   ^^^^^^^^^^^^^ value used here after move
   |
   = help: borrow `&sensor_buffer` instead of moving ownership if access is still required.
   = note: see https://docs.registrar.org/errors/E0382
```

## 3.2 Diagnostic Category Catalog
The complete numeric registry (master bands, owners, per-library blocks, the `@error_band` attribute and its diagnostics) is normative in **Section 8**; this catalog lists the compile-time bands and the per-code sets that other documents define (the *reserved legacy sets* of Section 8.3).

- **`E0001`–`E0299`**: Lexical scanning, literal parsing, and token violations.
- **`E0300`–`E0599`**: Memory-safety parity slot (Rust-style diagnostics): `E0382` `UseAfterMove`, `E0401` index-bounds violation, `E0502` `AliasingXorMutability` ([`memory-safety.md`](../engines/memory-safety.md)).
- **`E0600`–`E0800`**: Syntax, declaration, and parse violations (`E0800` reserved); `E0601` `E_AMBIGUOUS_BRACKET` (a `[...]` that the bracket rules cannot classify as generic arguments or index/slice, see [`oop-and-meta-programming.md`](oop-and-meta-programming.md) Section 10.4; fatal).
- **`E0801`–`E0810`**: Phase-0 dunder diagnostics in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) (verbatim): `E0801` `E_DUNDER_IN_FUNCTION`, `E0802` `E_DUNDER_IN_CLASS`, `E0803` `E_DUNDER_IN_STRUCT_OR_TRAIT`, `E0804` `E_DUNDER_DUPLICATE_OR_ALIAS`, `E0805` `E_UNREGISTERED_DUNDER`, `E0806` `E_DUNDER_LENGTH_EXCEEDED` for `>12`/`28`/`60` char formats, `E0807` `E_FORBIDDEN_LEGACY_DUNDER`, `E0808` `E_DUNDER_NORMAL_USAGE_VIOLATION`, `E0809` `E_FORBIDDEN_DOLLAR_UNDER_INHERIT` for `$_` inheritance attempts, and `E0810` `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL` for `_$` object-callout/copy attempts.
- **`E0811`–`E0815`**: Lexical and engine-bootstrap diagnostics added with the registry: `E0811` `E_LEGACY_RETURN_YIELD_KEYWORD` (a statement starts with bare `ret`, `yld`, Python-style `yield`, or the removed `$return:` form; only `$ret` and `$yld` exist; `$yield` (scheduler yield) is unaffected; the fix-it suggests `$ret` / `$yld`; fatal; see [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)); `E0812` `E_UNTERMINATED_BLOCK_COMMENT` (end of file inside a `/? ... ?/` block comment, reported at the opening `/?`; fatal; see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.1); `E0813` `E_UNTERMINATED_TRIPLE_QUOTE` (unterminated `'''...'''` / `"""..."""` literal; fatal; same document Section 9.2); `E0814` `E_MISSING_REQUIRED_ENGINE_DUNDER` (Phase-0 bootstrap finds a required registry dunder such as `__pipeline__` unbound in the engine image; fatal engine build/boot failure, not a user-code error; see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section D); `E0815` `E_LEGACY_RECEIVER_KEYWORD` (the removed receiver keyword `$ins` appears; only `$cslf` exists; the fix-it suggests `$cslf`; fatal; see [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)). `__pipeline__` user access reuses `E0801`/`E0802`/`E0803` (scope), `E0804` (alias/redeclare), `E0808` (normal usage) and `ERR_MOD_501` (export).
- **`E0816`–`E0818`**: Identifier lexical diagnostics of [`naming-and-identifiers.md`](naming-and-identifiers.md) Section 10.2: `E0816` `E_IDENT_NON_ASCII` (a non-ASCII character adjacent to or inside an identifier run; identifiers are ASCII only; fatal), `E0817` `E_IDENT_TOO_LONG` (identifier over 255 symbols, the VBF name-pool limit; fatal), `E0818` `E_IDENT_RESERVED_FORM` (a user declaration of a leading-`__` name, an underscore followed by a capital letter, or a name with consecutive inner underscores; fatal; the inner `a__b` form has a `machine_applicable` fix-it).
- **`E0819`–`E0999`**: Reserved (lexical/dunder growth). `E0999` is a range end only.
- **`E1000`–`E1999`**: Type mismatches, invalid scalar widths, and conversion errors (`E1042` implicit narrowing, `E1043` `E_ARRAY_REPEAT_NOT_COPY` non-Copy `[value; N]` repeat value that is not a callable, `E1044` `E_ARRAY_TOO_LARGE` `N * sizeof(T)` over the target maximum object size, `E1488` RTTI disabled). **`E1100`–`E1119`** are the error-band diagnostics `ERR_BAND_*` (Section 8.5).
- **`E2000`–`E2999`**: Borrow-checker violations, lifetime misalignments, and aliasing conflicts (`E2104` use after channel handoff, `E2105` `E_LAMBDA_ESCAPE_WITHOUT_MOVE` escaping lambda without `$move`, `E2106` `E_CSLF_REF_OUTLIVES_INSTANCE` a `&$cslf` return that would outlive its instance).
- **`E3000`–`E3999`**: Concurrency errors, thread binding faults, and pipeline stage stalls (`E3000`–`E3799`; proposed `E3001` `InvalidMemoryOrder`, `E3002` `DataRaceViolation`, see the pending convention `R2-A1-19`); **`E3800`–`E3839`** is the generics/template diagnostics slot (`GenericsError`, the `ERR_GEN_*` family of [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) Section 24.2, Section 8.4); `E3840`–`E3999` are free compile-time growth.
- **`E4000`–`E4999`**: State machine invalid transition guards and missing state `$struct` registrations.
- **`E5000`–`E5999`**: Hardware architecture unsupported opcodes and memory tier violations.
- **`E6000`–`E6499`**: Parametric Training Container (`$std::dl`) & `$ppl` / `$parampipeline` differentiable graph violations (`E6001` `ERR_NON_PARAMETRIC_GRAD_CONTAINER` / `NonParametricContainerError` on non-parametric grad targets; `E6002` `ERR_PPL_NON_STATIC_CONTAINER` / `PplStaticViolationError` on mutable non-parametric capture inside `$ppl`; `E6003` `ERR_PPL_GRADIENT_PATH_CUT` / `GradientPathCutError` when a severed VJP/tape path is detected in `$ppl`; `E6004` `ERR_PPL_ML_DL_LANE_COLLISION` / `PplMlDlCollisionError` when `ml::*` and `dl::*` expert slots, `$pdict` keys, or `$pl`/`$ppl` schedulers collide inside `$ppl`; `E6005` `ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `UnfrozenMlInPplError` when an unfitted or unfrozen mutable `$std::ml` estimator enters a `$ppl` stage; `E6006` `ERR_GRAD_OVERFLOW_NAN` / `GradientOverflowNanError` when exploding/FP16-overflow `NaN`/`Inf` gradients trigger `AutogradEngine` quarantine; `E6007` `ERR_SYNTHETIC_GRAD_DIVERGENCE` / `SyntheticGradDivergenceError` when a `DNI` critic's bootstrap MSE exceeds safety bounds — see [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md)). The `DlError` enum (`@error_band("E6001..E6099")`) numbers its twelve variants sequentially `E6001`–`E6012`; `E6008`–`E6012` are the five legacy PascalCase variants after `ERR_SYNTHETIC_GRAD_DIVERGENCE` (`E6007`).
- **`E6500`–`E6999`**: Reserved (compile-time growth).
- **`E7000`–`E7099`**: Crypto core (`$std::crypto` / `$std::openssl` — PyCA `E7001`–`E7011`: `UnsupportedAlgorithm`, `InvalidTag`, `InvalidSignature`, `InvalidToken`, `InvalidKey`, `InvalidUnwrap`, `AlreadyFinalized`, `AlreadyUpdated`, `NotYetFinalized`, `X509VerificationError`, `InternalError`; enum slots `E7020`–`E7069` for `CryptoError` and `_Reasons`).
- **`E7100`–`E7199`**: SSL/TLS, `pyOpenSSL` & X.509 extensions (`E7101`–`E7115`: `SSLError`, `SSLZeroReturnError`, `SSLWantReadError`, `SSLWantWriteError`, `SSLSyscallError`, `SSLEOFError`, `SSLCertVerificationError`, `CertificateError`, `OpenSslError`, `WantX509LookupError`, `X509StoreContextError`, `ExtensionNotFound`, `AttributeNotFound`, `DuplicateExtension`, `UnsupportedGeneralNameType`; enum slot `E7120`–`E7139`).
- **`E7200`–`E7299`**: HTTP client, scraping, browser & network automation (`E7201`–`E7220`: `RequestException`, `HttpStatusError`, `TooManyRedirects`, `CurlFingerprintError`, `WebDriverException`, `TimeoutException`, `NoSuchElementException`, `StaleElementReferenceException`, `PlaywrightError`, `PlaywrightTimeoutError`, `DropItem`, `IgnoreRequest`, `CrawlError`, `SocketTimeoutError`, `ScapyInterfaceError`, `SSHException`, `AuthenticationException`, `NetmikoTimeoutException`, `NapalmMergeConfigException`, `NetconfRpcError`; enum slots `E7230`–`E7279`).
- **`E7300`–`E7399`**: Sockets, core networking, and network-automation enums (`NetError`, `NetAutoError`).
- **`E7400`–`E7799`**: Crypto libraries (PKI, symmetric ciphers, hash/KDF, DH/ECC, post-quantum, ZK/MPC/FHE, RNG) — enum slots only (Section 8.3); `E7640`–`E7699` are the platform sealing enums `SealError` (`E7640..E7659`), `VcError` (`E7660..E7679`) and `DcvbfError` (`E7680..E7699`) of `docs/platform/seal` and `docs/platform/dcvbf` (table in Section 8.3).
- **`E7800`–`E7999`**: Reserved (security/network growth).
- **`E8000`–`E8099`**: Database, PEP 249 DB-API 2.0, ORM/ODM & NoSQL/KV/Graph Driver Violations (`$std::db` / `$std::sqlalchemy` / `$std::orm` / `$std::nosql` — PEP 249 `E8001`–`E8010`: `DbWarning`, `DbError`, `DbInterfaceError`, `DbDatabaseError`, `DbDataError`, `DbOperationalError`, `DbIntegrityError`, `DbInternalError`, `DbProgrammingError`, `DbNotSupportedError`; ORM `E8011`–`E8014`: `StaleDataError`, `NoResultFound`, `MultipleResultsFound`, `ObjectDeletedError`; NoSQL/KV/Graph `E8015`–`E8022`: `PyMongoError`, `BulkWriteError`, `DuplicateKeyError`, `RedisError`, `WatchError`, `RedisLockError`, `CassandraNoHostAvailable`, `Neo4jError`). Enum slots `E8030`–`E8069` (`DbErrorKind`, `SqlAlchemyError`).
- **`E8100`–`E8199`**: Graphs, trees, constraints, and store formats (`$std::graph` / `$std::tree`) — `E8101`–`E8116`: `GraphError`, `NetworkXNoPath`, `NetworkXUnfeasible`, `NetworkXNoCycle`, `NodeNotFound`, `EdgeNotFound`, `AmbiguousSolution`, `CycleDetectedError`, `NegativeCycleError`, `TreeBalanceViolation`, `HeapUnderflowError`, `DisjointSetOutOfBounds`, `MerkleProofVerificationError`, `NonPlanarGraphError`, `GraphFormatParseError`, `TreeSerializationError`.
- **`E8200`–`E8299`**: Interrupts, traps, and hardware faults — `InterruptError` `E8201`–`E8218` ([`std-interrupts-library.md`](../std/systems/std-interrupts-library.md)); `E8230`–`E8239` reserved for async-plan names.
- **`E8300`–`E8399`**: `$vmem` safety, `__vetragot__`, ECC and checkpoint faults `E8301`–`E8317` (Section 8.6) and the `VmemErrc` slot `E8320`–`E8339` ([`memory-safety.md`](../engines/memory-safety.md), [`std-errors-library.md`](../std/core/std-errors-library.md) Section 14).
- **`E8400`–`E8499`**: DataLoader, TensorData, and sharding errors `E8401`–`E8408` ([`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md)).
- **`E8500`–`E8599`**: ORM, NoSQL, and dataframe enums (DB family overflow).
- **`E8600`–`E8899`**: File formats, serialization, archives, and codecs (`$std::file`) — enum slots only.
- **`E8900`–`E8999`**: Reserved. `E8999` is a range end only.
- **`E9000`–`E9199`**: Tensor Engine, Multidimensional Linear Algebra, Algebraic Containers & Polynomial Violations ([`tensor-engine.md`](../engines/tensor-engine.md) & [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md) — `E9001` `ERR_TENSOR_DIM_MISMATCH` on incompatible inner dimensions for `@` / `$matmul` or `*@` / `$dotprod`; `E9002` `ERR_TENSOR_BROADCAST_FAILED` on incompatible shapes for `@*` / `$elemul`; `E9003` `ERR_TENSOR_NON_SQUARE_EIGEN` on non-square matrix input to `$eigval` / `$eigvec`; `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID` on invalid axis mapping for `$diagconv`; `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` when an Einstein summation equation string fails validation in the [Regex Parser Engine](../engines/regex-parser-engine.md); `E9006` `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION` on host blocking synchronization in accelerator streams; `E9007` `ERR_TENSOR_OOM_FRAGMENTATION` on VRAM allocation exhaustion; `E9101` `ERR_VEC_DIM_MISMATCH` on mismatched vector dimensions; `E9102` `ERR_MAT_NON_CONFORMABLE` on matrix multiplication dimension mismatch; `E9103` `ERR_MAT_NON_SQUARE` on non-square matrix operations; `E9104` `ERR_MAT_SINGULAR` on singular matrix inversion; `E9105` `ERR_MAT_NON_POSITIVE_DEFINITE` on Cholesky decomposition failure; `E9106` `ERR_TENSOR_RANK_MISMATCH` on incompatible tensor rank; `E9107` `ERR_TENSOR_BROADCAST_INCOMPATIBLE` on tensor broadcasting failure; `E9108` `ERR_POLY_ZERO_DIVISOR` on polynomial division by zero; `E9109` `ERR_CROSS_PROD_INVALID_DIM` on vector cross product outside $\mathbb{R}^3$ or $\mathbb{R}^7$).
- **`E9200`–`E9299`**: Compiler, driver, and test toolchain engines (`E9201` `ERR_TEST_INVALID_TOLERANCE`); **`E9230`–`E9269`** is the `CliToolError` slice (the numeric form of the `ERR_CLI_*` command-line tags, Section 8.15).
- **`E9300`–`E9399`**: Bootstrap targets and backend gates: `E9301` stage-0 self-hosting attempted on an `OffloadMpuGpu` target (`NVIDIA_GPU`, `TPU`, `AWS_TRAINIUM_INFERENTIA`); `E9302` Apple Silicon `16 KiB` page misalignment during `Mach-O` / `$vmem` segment emit ([`targets.md`](../vetra/targets.md)).
- **`E9400`–`E9499`**: Debug, execution and interpreter engine enums (`DebugError` `E9400..E9439`, `ExecEngineError` `E9440..E9459`, `InterpError` `E9460..E9499`).
- **`E9500`–`E9599`**: Accelerator target gates (`E9501` `NEFF` partition-allocation bounds check) plus the ML dispatch/preprocessing/cluster overflow enums (`DispError` `E9510..E9539`, `PreprocError` `E9540..E9569`, `ClusterManifoldError` `E9570..E9599`; `E9570..E9599` is the ratified ML overflow slice).
- **`E9600`–`E9699`**: ML/DL runtime (`MlError` `E9600`–`E9619`: `E9600` `NotFittedError`, `E9601` `ConvergenceWarning`); block full (see Section 8.12).
- **`E9700`–`E9899`**: Network, process, and security engines (`E9701` `ERR_PROC_TINY_PTR_OUT_OF_RANGE` / `ProcError::TinyPtrOutOfRange`).
- **`E9900`–`E9979`**: Unified compute and memory (Section 8.2). **`E9980`–`E9999`**: Reserved. `E9999` is a range end only.
- **`E10000`–`E65535`**: Systems/backend/devtools/non-std (`E10000`–`E11999`), math & science (`E12000`–`E12999`), core std runtime (`E13000`–`E13999`) with its overflow band `E14000`–`E14999` (`E15000`–`E18999` reserved), user and third-party packages (`E20000`–`E59999`), documentation examples (`E60000`–`E60999`) — see Section 8.1.
- **Extended 56-bit code space `E<ns>-<num>`** (namespaces `1`–`16777215` (`u24`), embedded in `u64 = (0x00 << 56) | (namespace:u24 << 32) | number:u32` under MSB classifier `0x00`): overflow of full classic bands, future standard libraries, non-standard libraries, user custom errors and registrar-assigned package namespaces — Sections 8.5.4–8.5.6. Every classic code `Exxxx` is exactly `E0-xxxx`.

## 3.3 Warning & Error Suppression Directives (@warn, @error)
- Configures compiler linter behavior per module, struct, or function:

```vetra fragment
# Allow unused variables in test harness
@warn.allow(unused_variables)
$fn:"scratchpad_test"() {
    int32 temp = 100;
}

# Deny unsafe casts globally
@error.deny(unsafe_pointer_cast)
```
## 3.4 Diagnostic Data Model

A compiler/runtime diagnostic is one `DiagnosticReport` (std-errors Section 2) with these fields; every renderer (`human`, `short`, `json`, `sarif`) is a pure function of it, so output never depends on terminal state.

| Field | Type | Rule |
| :--- | :--- | :--- |
| `code` / `error_id` | `E####` / `E#####` or a registered `ERR_<PFX>_NNN` name | exactly one; absent only for free-form notes |
| `severity` | `error`, `warning`, `note`, `help`, `remark` (compile-time) / `DiagnosticSeverity` `Trace..Fatal` (runtime) | `note`/`help`/`remark` are children, never top-level |
| `message` (headline) | single line, lowercase first word, no trailing period, no ANSI | `<= 120` chars; details go to labels |
| `primary_span` | `SourceSpan{file, start, end}` (1-based line, 1-based column counted in Unicode scalar values; byte offsets also in JSON) | exactly one; macro-generated code points at the call site and carries an `expansion` chain |
| `labels` | list of `(span, text, primary?)` | secondary labels render as `-----`, primary as `^^^^^` |
| `notes` / `help` | list of strings | `help` is actionable, `note` is context |
| `suggestions` | `FixItSuggestion{span, replacement, applicability}` | applicability below |
| `children` | nested diagnostics (e.g. "previous definition here") | sorted by span |
| `backtrace` | optional | runtime diagnostics only |
| `doc_url` | `https://docs.registrar.org/errors/<code>` | `vetrac explain <code>` prints the same text offline |

Suggestion applicability (parity with `rustc`'s `Applicability`, `clang` fix-its, `gcc` `-fdiagnostics-parseable-fixits`):

| Value | Meaning | Applied by `--fix` |
| :--- | :--- | :--- |
| `machine_applicable` | semantically safe, compiles after applying | yes |
| `maybe_incorrect` | plausible but may change meaning | only with `--fix --broken-code-ok` style confirmation (`--fix=all`) |
| `has_placeholders` | contains `<type>`-style holes | never |
| `unspecified` | unknown | never |

## 3.5 Severity Levels, Lint Groups and Level Control

Levels, from weakest to strongest: `allow` < `warn` < `deny` < `forbid`. `deny` turns the lint into an error without aborting at the first occurrence (all occurrences are collected). `forbid` is `deny` that cannot be lowered later by `@warn.allow`/`@error.deny` in an inner scope or by `--allow` on the command line (reported as a compile-time error; its numeric code is pending allocation by the registry owner, see R2-A3-16). `--cap-lints <level>` clamps the level of lints emitted from *dependencies* (default `warn` for registry packages, `deny` for the workspace's own packages).

| Group | Contents (examples) | Default level | Closest upstream |
| :--- | :--- | :--- | :--- |
| `correctness` | `unused_must_use`, `unreachable_code`, `overlapping_patterns`, `invalid_cast`, `mutable_transmute` | `deny` | clippy::correctness, `-Wall` subset |
| `style` | naming (`non_snake_case`, `non_camel_case_types`, `non_upper_case_globals`; superseded in part: the `naming` sub-group of [`naming-and-identifiers.md`](naming-and-identifiers.md) Section 10 replaces `non_camel_case_types` by `non_snake_case_types` because Vetra types are strict snake_case by default, `R11-NAME-01`), unused imports/variables | `warn` | `-Wunused`, rustc style lints, `checkstyle` |
| `perf` | needless copies, `$vmem` tier thrash patterns, redundant `.clone()` | `warn` | clippy::perf |
| `suspicious` | float equality, shadowed binding, `?` on never-failing conversion | `warn` | `-Wextra`, clippy::suspicious |
| `pedantic` | cast truncation, missing docs, too-many-arguments | `allow` | `-Wpedantic`, clippy::pedantic |
| `unsafe` | `unsafe_pointer_cast`, `unsafe_block_without_comment` | `warn` (`deny` in `$realtime`) | `-Wcast-align`, `unsafe_op_in_unsafe_fn` |
| `deprecated` | use of `@deprecated(since, note)` items | `warn` | `-Wdeprecated-declarations`, `[[deprecated]]`, `@Deprecated` |
| `future_incompat` | constructs that will be errors in the next `$edition` | `warn` (reported in the build summary) | rustc future-incompat report |
| `docs` | `missing_docs`, `broken_intra_doc_link`, `docstring_unterminated` (`E0813`) | `warn` | `-Wdocumentation`, rustdoc lints, `pydocstyle` |

Attribute forms (`@warn`, `@error` of Section 3.3) per scope and the extra attribute `@warn.expect(<lint>)` — suppresses the lint *and* warns if the lint did **not** fire (`unfulfilled_lint_expectation`), preventing stale suppressions (Rust `#[expect]`, Java `@SuppressWarnings` has no such check):

```vetra fragment
@warn.allow(unused_variables)                 # module/function scope; stays valid, never stale-checked
$fn:"scratch"() { int32 temp = 100; }

@warn.expect(float_equality)                  # warns if no float equality remains here
$fn:"is_exact_zero"(float64 x) -> bool { $ret x == 0.0; }

@error.deny(unsafe_pointer_cast)              # promote to error for the rest of the module
```

> **PENDING CONVENTION (R2-A3-16)**: `@warn.expect(...)`, the lint-group names, and `--cap-lints` are proposed; `@warn.allow` / `@error.deny` and the `@deprecated`/`@must_use` family are existing (Section 3.3, `DIR-ATTR-001`).

Comparison with other toolchains:

| Task | C / C++ (gcc, clang, MSVC) | Java (`javac`) | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Enable common warnings | `-Wall -Wextra` / `/W4` | `-Xlint:all` | `-W default`, `python -X dev` | default + `clippy` | default set + `vetra lint` |
| Warnings as errors | `-Werror` / `/WX` | `-Werror` | `-W error` | `-D warnings` | `--deny warnings` |
| Per-diagnostic control | `-Wno-<x>`, `#pragma GCC diagnostic` | `@SuppressWarnings("x")` | `warnings.filterwarnings` | `#[allow]`/`#[warn]`/`#[deny]`/`#[forbid]` | `@warn.allow` / `@error.deny` / `--allow|--warn|--deny|--forbid` |
| Pedantic ISO mode | `-pedantic-errors` | n/a | n/a | n/a | `--deny pedantic` |
| Error cap | `-fmax-errors=N` | `-Xmaxerrs N` | n/a | n/a | `--max-errors N` |
| Machine output | `-fdiagnostics-format=json`, `-fsarif-...` | `-XDrawDiagnostics` | `warnings` hooks | `--error-format=json` | `--error-format=json|sarif` |

## 3.6 Human Layout Details

- Gutter width = number of digits of the largest line number shown; tabs render as `4` spaces; lines longer than `--diagnostic-width` (default terminal width, `100` when piped) are windowed around the span with `...`.
- Multi-line spans draw a `/`-`|`-`\` bracket in the gutter; overlapping labels are staggered so every label text stays on its own line.
- Colours (`--color=auto` honours `NO_COLOR`/`CLICOLOR_FORCE`): `error` red-bold, `warning` yellow-bold, `note` green, `help` cyan, spans blue. Never emitted when `stderr` is not a TTY unless `--color=always`.
- Order: diagnostics are emitted in source order (file path, then line, then column); within one span, errors before warnings. The driver merges per-worker buffers into this order (Section 7.5); `--error-format=json` preserves the same order.
- Limits: at most `100` errors (`--max-errors`); after the limit a single `aborting due to N previous errors` line is printed (exit `1`). Duplicate diagnostics (same code, span and message) are collapsed with a `(repeated N times)` note.

## 3.7 JSON and SARIF Schemas

One JSON object per line (`--error-format=json`), stable field names (additions are backward compatible; removals require a new `schema` major):

```json
{
  "schema": "vetra.diagnostic/1",
  "code": "E0382",
  "severity": "error",
  "message": "use of moved value: `sensor_buffer`",
  "spans": [
    {"file": "src/compute/kernel.vtra", "line_start": 42, "col_start": 15, "line_end": 42, "col_end": 28,
     "byte_start": 1204, "byte_end": 1217, "is_primary": true, "label": "value used here after move"}
  ],
  "children": [
    {"severity": "help", "message": "borrow `&sensor_buffer` instead of moving ownership", "spans": []}
  ],
  "suggestions": [
    {"applicability": "maybe_incorrect", "span_index": 0, "replacement": "&sensor_buffer"}
  ],
  "doc_url": "https://docs.registrar.org/errors/E0382"
}
```

SARIF 2.1.0 mapping (`--sarif`, parity with `gcc -fdiagnostics-format=sarif-file`, `clang-tidy --export-fixes` converters, CodeQL consumers): `code` -> `result.ruleId`; `severity` -> `result.level` (`error`->`error`, `warning`->`warning`, `note`/`help`/`remark`->`note`); primary span -> `result.locations[0].physicalLocation` (`region.startLine/startColumn/endLine/endColumn`, `charOffset`/`charLength`); labels/secondary spans -> `result.relatedLocations`; suggestions -> `result.fixes[].artifactChanges[].replacements[]`; the registry row of Section 8.2 -> `tool.driver.rules[]` with `helpUri = doc_url`. Exit code is independent of the output format.

## 3.8 Diagnostics for Runtime Errors (Same Registry, Different Sink)

An unhandled `Err(E)` reaching a sink (`$main` return, `$tc` dead-letter, `log_error`) is rendered with the same model: `[E8320] VmemErrc::ERR_VMEM_TIER0_CACHE_EXHAUSTED: tier0 cache exhausted (requested 65536 B, free 4096 B)` followed by the `source()` chain (`caused by:` lines, depth-limited to 16 in human output, unlimited in JSON) and an optional backtrace. The `error_id` field of the JSON/SARIF output is the same string the compiler prints, so tooling can join build-time and run-time errors on one key. Telemetry sinks (`$std::log`, OpenTelemetry `exception` events) receive `code`, `category`, `is_transient`, and the chain depth; they never receive local-variable values (privacy default).

## 3.9 Warnings Subsystem at Run Time

Compile-time lints are for the compiler; **run-time warnings** (Python `warnings`, Java `System.Logger.WARNING`, C++ none, Rust `log::warn!`) are values routed through the same `DiagnosticReport` with `severity = Warn`:

- Categories: `DeprecationWarning`, `ResourceWarning` (leaked handle detected in `$drop`), `RuntimeWarning` (e.g. denormal flush), `UserWarning`, `FutureWarning`, `NumericalWarning` (loss of precision; `numpy` errstate analogue).
- Filters are a *priority-ordered list* `(action, category, message-regex, module, line)` with actions `default` (once per location), `always`, `once`, `module`, `ignore`, `error` (promote to `Err`/`$panic`). The "once per location" registry is a lock-free hash set keyed by `(code, SourceLocation)` kept in `$vmem.$tier2_dram`; filters are set by `-W` style CLI flag `--rt-warn <action>[:<category>]` or `VETRA_WARN` env var.
- Capture: `catch_warnings { ... }` collects instead of printing, and restores the previous filter list on scope exit (including on panic, because it is a scope guard).
- Execution class: emitting a warning is **ASYNC** (appended to a per-routine ring and drained by the logging routine); it never blocks the producer. A full ring drops the oldest entry and increments a `warnings_dropped` counter.

> **PENDING CONVENTION (R2-A3-17)**: the run-time warning filter API (`--rt-warn`, `VETRA_WARN`, `catch_warnings`, category names) is proposed; `$std::errors` has `DiagnosticSeverity::Warn` but no filter layer.

## 3.10 Compile-Time Diagnostics Quality Rules (for compiler authors)

1. Every diagnostic has a registry code or is a child of one; no bare `error: something went wrong`.
2. Primary span is the *smallest* span that, when edited, can fix the problem; never a whole function.
3. Messages are stable identifiers for tests; wording changes are allowed, **code and span semantics are not** (golden tests key on code + primary span + applicability).
4. No cascading errors: after a type error on `x`, uses of `x` are typed `{error}` and silently accepted (parity with rustc/clang "poison" types), so one mistake yields one diagnostic.
5. Parse recovery: the parser resynchronises on `;` / matching `}` / next `$`-keyword at column 1; a missing delimiter error always points at the *opening* token as a secondary label.
6. Suggestions are produced only when an automated fix is at least `maybe_incorrect` with a single unambiguous edit set.
7. Deterministic output: byte-identical across thread counts and platforms except for path separators (normalised with `--remap-path-prefix`).



---

# 4. TWO-PHASE ZERO-COST EXCEPTION UNWINDING

When running with `-C panic=unwind`, the execution engine employs zero-cost Call Frame Information (CFI / `.eh_frame` on ELF, SEH on Windows).

## 4.1 Zero-Cost Happy Path
- In the absence of an error or panic, `try` blocks incur **zero CPU instruction overhead**. No setjmp/longjmp or exception stack pushes are executed.

## 4.2 The Two-Phase Search and Cleanup Protocol
1. **Phase 1 (Search Phase)**:
   - The runtime walks the call stack backward from the panic site using `.eh_frame` CIE/FDE tables.
   - Determines if any frame on the stack contains an active `$recover` or `catch` handler matching the error type.
   - If no handler is found, the runtime invokes `$std::except::terminate()` without running destructors, generating a clean core dump.
2. **Phase 2 (Cleanup / Unwind Phase)**:
   - The runtime walks the stack a second time from the leaf frame to the landing pad.
   - Destructs local stack variables, returns uniquely owned `$vmem` allocations, updates register states, and jumps directly to the handler landing pad.
## 4.3 Unwind Tables and Cost Model

| Target | Unwind format | Section / mechanism | Notes |
| :--- | :--- | :--- | :--- |
| x86-64 Linux/BSD | DWARF CFI | `.eh_frame` + `.eh_frame_hdr` binary-search table + LSDA in `.gcc_except_table` | `_Unwind_RaiseException`-compatible two-phase walk |
| AArch64 Linux | DWARF CFI | same sections; `PAC`-signed return addresses are authenticated during the walk (`DW_CFA_AARCH64_negate_ra_state`) | `BTI` landing pads emitted for catch targets |
| x86-64 Windows | SEH tables | `.pdata` / `.xdata` (`UNWIND_INFO`), language-specific handler `__vetra_seh_handler` | table-based, zero cost on the non-throwing path |
| AArch64 Windows | ARM64 `.pdata`/`.xdata` | compact unwind encoding where possible | |
| AArch64 macOS | compact unwind + DWARF fallback | `__unwind_info` | 16 KiB pages (`E9302`) |
| `$baremetal` / `$realtime` | none (`-C panic=abort`) | `UD2` / `UDF` trap | no tables emitted |
| GPU (PTX/AMDGCN/SPIR-V) | none | device-side `$panic` sets a fault word and traps the wave; the host stream reports `Err(DeviceFault)` | no device unwinding |

Cost model: throw path is `O(frames)` in phase 1 plus `O(live_locals)` in phase 2, each frame costing roughly `0.5-2 us` (cold CFI lookup dominates); table size is `~1.5-3 %` of `.text`; `try`/`catch`/`$defer` on the happy path executes **zero** extra instructions (landing pads are out of line, marked `@cold`). Use `Result` for control flow that is expected to happen more often than about once per `10^4` calls; panics are for bugs.

Landing-pad generation rules: one cleanup pad per scope that owns droppable locals or has a `$defer`; pads are shared when drop sequences are identical (code-size optimisation, preserves LIFO order); a catch pad's type filter is the registry-stable `type_hash` of the matched error/payload type (not its name).

Cross-module/ABI stability: the unwind personality and LSDA format are versioned by `abi_version` in `vetra_obj`; objects with different `abi_version` cannot be linked (`ERR_CLI_013`-class link diagnostic). A `$noexcept` function that is reached by an unwinding exception calls `terminate` at the function boundary *after* phase 1 found no handler up to that frame (so the crash dump still shows the leaf).



---

# 5. STATE MACHINE FAULT RECOVERY ($stmac)

State machines handle errors and panics through deterministic fallback state transitions:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_running {
    $id: 0;
    $name: "RUNNING";
}

$struct: $state_faulted {
    $id: 1;
    $name: "FAULTED";
    $error_code: uint32;
}

$struct: $state_unwinding_phase1 {
    $id: 2;
    $name: "UNWINDING_SEARCH_PHASE";
    $fde_cursor: uint64;
}

$struct: $state_unwinding_phase2 {
    $id: 3;
    $name: "UNWINDING_CLEANUP_PHASE";
    $drops_executed: uint32;
}

$struct: $state_rob_squashed {
    $id: 4;
    $name: "ROB_SPECULATIVE_SQUASHED";
    $flushed_tokens: uint32;
}

$struct: $state_recovered_resumed {
    $id: 5;
    $name: "RECOVERED_RESUMED";
    $dlq_dispatched: bool;
}

# State machine fault recovery
$stmac: ($name <- "mission_critical_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_running;

    $transition: ($from <- &$state_running, $to <- &$state_faulted, $guard <- (has_error == true)){
        $current_state <- &$state_faulted;
        log("State machine transitioned to FAULTED state.");
    }

    $transition: ($from <- &$state_faulted, $to <- &$state_unwinding_phase1, $guard <- (unwind_enabled == true)){
        $current_state <- &$state_unwinding_phase1;
    }

    $transition: ($from <- &$state_unwinding_phase1, $to <- &$state_unwinding_phase2, $guard <- (landing_pad_found == true)){
        $current_state <- &$state_unwinding_phase2;
    }

    $transition: ($from <- &$state_unwinding_phase2, $to <- &$state_rob_squashed, $guard <- (pipeline_active == true)){
        $current_state <- &$state_rob_squashed;
    }

    $transition: ($from <- &$state_rob_squashed, $to <- &$state_recovered_resumed, $guard <- (recover_ok == true)){
        $current_state <- &$state_recovered_resumed;
    }
}
```

---

# 6. MULTI-SCALE ROUTINE WORKER PANIC ISOLATION & ROB EXCEPTION ROLLBACK

Bulk workloads running millions of concurrent `$routine`/`$micro_routine`/`$nano_routine` tasks cannot allow one poisoned input item to crash the entire `$worker_pool` or leave pipeline latches in torn speculative state.

## 6.1 Per-Routine Panic Isolation Boundaries (`$recover`)
- Every worker invocation wraps child `$routine` and `$micro_routine` frames inside an isolated `$recover("worker_sandbox")` landing pad.
- If a child routine triggers `$panic("corrupt_payload")`, the runtime:
  1. Unwinds only that routine's `$routine_frame` or releases its `$micro_frame` back to the slab allocator.
  2. Routes the failed task descriptor + diagnostic snapshot into `$tc.dead_letter_ch` (DLQ).
  3. Respawns a clean replacement worker without interrupting sibling workers on the same hyperthread.

```vetra
$micro_routine: "isolated_worker_loop"($chan[Job] rx, $chan[FailedJob] dlq) {
    $var: Job item <- rx;
    $recover("routine_panic_fence") {
        process_strict_job(item)?;
    } except (PanicError err) {
        dlq <- FailedJob { $job_id: item.id; $reason: err.$msg; };
        $tc:"bulk_pool".notify_worker_recovered();
    }
}
```

## 6.2 Speculative Pipeline Reorder Buffer (`$rob`) Precise Exception Squashing
- Inside `$pipelining: parallel` superscalar stages, out-of-order `$nano_routine` workers may execute past an unresolved branch or faulting memory load.
- Exceptions raised in speculative stages are **never delivered immediately**; instead they tag the entry's `$rob` fault bit.
- Only when that instruction reaches the `$rob` head for in-order retirement does the engine trigger `$flush(stages: ["IF", "ID", "EX", "MEM"], rob: &active_rob)`, squashing all younger speculative tokens cleanly and maintaining exact sequential exception semantics.


## 6.3 Errors Across `$handle[T]` (Hyper-Async Error Semantics)

An asynchronous operation never "throws to its caller" — the caller may have moved on. The contract:

| Event | What the awaiter observes | Notes |
| :--- | :--- | :--- |
| `$async $fn` returns `Ok(v)` / `Err(e)` | `$await h` evaluates to that `Result` | `h` has type `$handle[Result[T, E]]` |
| `$async $fn` panics (unwind mode) | `$await h` yields `Err(PanicPayload)` wrapped as `JoinError::Panicked(payload)` | the routine frame is released; siblings continue (Section 6.1) |
| handle cancelled (`h.cancel()`, owner dropped, `$select` loser) | `JoinError::Cancelled` at the next `$await`; the routine observes cancellation at its next `$yield`/`$await` point | cancellation is cooperative; `$defer`/`$drop` run |
| deadline exceeded (`$timeout(h, d)`) | `JoinError::TimedOut` (the underlying handle keeps running unless `.cancel_on_timeout`) | |
| awaited twice | second `$await` is a type error (a `$handle` is consumed) unless it is a `$shared_handle` (clones the `Result`) | |
| handle dropped without await | the result is discarded; a *dropped `Err`* is reported once as a `ResourceWarning`-class diagnostic (`unawaited_error`) to prevent silent loss | analogue of Rust "unused Result" for futures, Python "Task exception was never retrieved" |
| `$intr` delivered while the routine runs | interrupt handlers are top-half and cannot fail the routine; they set an `Err` in the handle's completion slot (`SYNC-GATE`: top-half ISR ack only) | see [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) |

> **PENDING CONVENTION (R2-A3-19)**: `JoinError` (`Panicked`/`Cancelled`/`TimedOut`), `h.cancel()`, `$timeout`, `$shared_handle`, `join_all` and `unawaited_error` are proposed names for the handle-lifecycle surface that [`conditional,control-and-loops.md`](conditional,control-and-loops.md) §`async/await/ack` and the routines std doc leave unspecified.

Execution class: all of the above is **ASYNC**; the completion slot write is a single atomic publish (the minimal SYNC-GATE of the handle protocol). Fan-out/fan-in uses `collect_all` (Section 1.9) so the first error does not hide the others, or `$select_any` when only the first matters.

```vetra
$async $fn:"fetch_all"(Vec[str] urls) -> Result[Vec[Bytes], ErrorGroup] {
    $var: Vec[$handle[Result[Bytes, NetError]]] hs <- Vec::new();
    for ($var: usize i in 0..urls.len()) { hs.push(http_get(urls[i])); }     # all started immediately (ASYNC)
    $var: Vec[Result[Bytes, NetError]] done <- $await join_all(hs);          # completion via $intr_cycle
    $ret collect_all(done.into_iter().map($lambda(r): r.map_err(AnyError::new)));
}
```

## 6.4 Supervision Strategies

Worker pools use supervision trees (Erlang/OTP, Akka vocabulary) expressed with existing `$tc`/`$recover` primitives; the policy is data, not control flow:

| Strategy | Meaning | Restart intensity | When to use |
| :--- | :--- | :--- | :--- |
| `one_for_one` | restart only the failed worker | `max_restarts` per `period` | independent request handlers |
| `one_for_all` | restart every sibling | same | tightly coupled stages (pipeline latches) |
| `rest_for_one` | restart failed worker and all started after it | same | ordered dependencies |
| `escalate` | propagate failure to the parent supervisor | n/a | unrecoverable subsystem fault |

If a worker exceeds `max_restarts` within `period` (default `5` per `10 s`) the supervisor itself fails with `escalate`; at the root this ends the process with exit `101`. Failed task descriptors always go to `$tc.dead_letter_ch` with the diagnostic snapshot, so no job is lost silently. The FSM that implements this is `supervisor_worker_recovery_fsm` in [`std-errors-library.md`](../std/core/std-errors-library.md) Section 10.3; resilience combinators (`Retry` with backoff + jitter, `CircuitBreaker`, `Bulkhead`) are in its Section 8.2.

> **PENDING CONVENTION (R2-A3-18)**: the strategy names and `max_restarts`/`period` keys are proposed spellings of the existing supervisor FSM configuration.

## 6.5 Isolation of Faults in Pipelines (`$pl` / `$ppl`)

- A fault in stage `k` of a serial `$pl` marks token `t` as poisoned; later stages pass the poisoned token through untouched (no work done) and the sink routes it to the DLQ with the stage index, so throughput of healthy tokens is unaffected.
- In differentiable `$ppl` pipelines (autograd engine), a fault during the forward pass aborts the tape for that micro-batch only; the gradient accumulators of previous micro-batches are untouched; severed VJP paths are `E6003`, non-finite gradients `E6006`.
- Parallel (`$pipelining: parallel`) stages use the `$rob` precise-exception rule of Section 6.2.


---

# 7. SUPPLEMENTAL REFERENCE: ERROR-MODEL COMPARISON, PROPAGATION RULES & TESTING

## 7.1 Vetra Error Model vs. C / C++ / Python / Rust / Java
| Concern | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Recoverable error value | `Result[T, E]` (`Ok`/`Err`) | return code / `errno` | `std::expected`, `error_code` | exceptions | `Result<T, E>` | checked exceptions |
| Optional value | `Option[T]` (`Some`/`None`) | `NULL` | `std::optional` | `None` | `Option<T>` | `Optional<T>` |
| Propagation | postfix `?` / `$try` | manual `if (rc)` | `throw`/manual | implicit unwinding | `?` | implicit unwinding / `throws` |
| Unrecoverable fault | `$panic` | `abort()` / `assert` | `std::terminate` | `SystemExit`/uncaught | `panic!` | `Error` / uncaught |
| Trapping a fault | `try`/`catch`, `$recover` | `setjmp`/`longjmp`, signals | `try`/`catch` | `try`/`except` | `catch_unwind` | `try`/`catch`/`finally` |
| Cleanup | `$drop` during phase-2 unwind | manual / `goto cleanup` | RAII destructors | `with` / `finally` | `Drop` | `try-with-resources`/`finally` |
| Policy switch | `-C panic=unwind\|abort` | `-fno-exceptions` | `-fno-exceptions` | none | `panic = "abort"` | none |
| Diagnostics catalog | `E0001`–`E65535` (numeric registry) | compiler-specific | compiler-specific | none (tracebacks) | `E0001`.. | none |

## 7.2 Propagation Rules
1. `?` is only legal inside a `$fn`/`$mtd` whose declared return type is `Result[_, E2]` or `Option[_]` where the operand's error type `E` converts to `E2` by an identity or a declared conversion; otherwise `E1000`-range type mismatch is reported.
2. `?` on `Option[T]` early-returns `None`; mixing `?` on `Result` inside an `Option`-returning function is a type error.
3. `$panic` is never implicitly converted into `Err`; only `$recover` / `catch ($panic_payload ...)` can intercept it.
4. A panic crossing a `$routine`/`$micro_routine` boundary is isolated per Section 6; a panic crossing an FFI boundary is `abort` regardless of `-C panic`.
5. `$drop` for every live owned value runs exactly once on both the `Ok`, `Err` and unwinding paths.
6. **FFI Boundary Rule (`ERR-FFI-001`)**: Panics crossing a foreign-function boundary abort immediately regardless of `-C panic`, unless the foreign import is explicitly declared `unwind`.

## 7.3 Pure-Vetra Example: Layered Error Conversion
```vetra
@error_band("E60020..E60039")
$enum: ConfigError : uint16 {
    IO_FAILURE = 60021,
    PARSE_FAILURE = 60022,
    MISSING_KEY = 60023
}

$fn:"read_port"(str config_path) -> Result[uint16, ConfigError] {
    # Err(FileError) is mapped to ConfigError::IO_FAILURE explicitly (no implicit conversion is assumed)
    $var: Result[FileHandle, FileError] opened = open_telemetry_file(config_path);
    match (opened) {
        case Err(e): $ret Err(ConfigError::IO_FAILURE);
        case Ok(file): {
            $var: Option[uint16] port = lookup_port(file);
            match (port) {
                case Some(p): $ret Ok(p);
                case None: $ret Err(ConfigError::MISSING_KEY);
            }
        }
    }
}
```

## 7.4 Edge Cases
| Situation | Defined Outcome |
| :--- | :--- |
| `$panic` inside `$drop` while already unwinding | Immediate abort (double panic), minidump emitted |
| `?` applied to a non-`Result`/`Option` operand | Compile-time type error (`E1000`-range) |
| No `catch`/`$recover` handler found in phase 1 | `terminate`, no destructors run (Section 4) |
| `$recover` handle already finished | Recovery is a no-op; diagnostic logged |
| Speculative `$rob` fault on a squashed path | Never delivered (Section 6.2) |
| `-C panic=abort` with `try`/`catch` present | `catch` blocks compile but are unreachable for panics; they still catch `Err`-style typed exceptions |

## 7.5 Complexity & Thread-Safety Notes
- Happy path: zero overhead for `try`; `?` compiles to one predictable branch.
- Phase 1 search is `O(frames)`; phase 2 cleanup is `O(live_locals)`.
- `Result`/`Option` are value types with no shared state; they are `Send`-like (safe to move between `$routine`s) iff `T` and `E` are.
- Diagnostics emission (`--json`/`--sarif`) is thread-safe: each worker buffers its diagnostics and the driver merges them in source order.

## 7.6 Testing Guidance
- Assert both `Ok` and every `Err` variant for each fallible `$fn`.
- Test unwinding with a `$drop` counter: after a `$panic` caught by `$recover`, the count of dropped values must equal the count of constructed values.
- Compile `-C panic=abort` and `-C panic=unwind` in CI and run the same suite; behavior differences must be limited to the table of Section 7.4.
- Golden-test rendered diagnostics (Section 3.1 layout) for each category range.



## 7.7 Extended Cross-Language Reference

| Upstream facility | Where it lives upstream | Vetra equivalent | Status |
| :--- | :--- | :--- | :--- |
| `errno`, `perror`, `strerror` (C) | `<errno.h>`, `<string.h>` | `Errc` (offset mode `E13000..E13199`) + `ErrorCategory`/`ErrorCode`; no thread-local `errno` is exposed to Vetra code (FFI shim converts at the edge) | mapped |
| `setjmp` / `longjmp` (C) | `<setjmp.h>` | not provided; `Result` + `$recover`; `longjmp` across Vetra frames is `ERR-FFI-001` abort | N-A |
| `assert`, `static_assert` (C23) | `<assert.h>` | `$assert` / `$debug_assert` (Section 2.6); `static_assert` -> `$comptime` assertion | mapped |
| `<stdckdint.h>` `ckd_add` (C23) | | `checked_*` family (Section 1.10) | mapped |
| `signal`, `sigaction`, `raise` | `<signal.h>` | trap bridge in [`std-errors-library.md`](../std/core/std-errors-library.md) Section 7 | mapped |
| `std::exception` hierarchy, `what()` | `<exception>`, `<stdexcept>` | `Exception` `$cls` hierarchy (std-errors Section 4); `message()` replaces `what()` | mapped |
| `std::error_code` / `error_condition` / `error_category` | `<system_error>` | `ErrorCode`, `ErrorCondition`, `ErrorCategory` (std-errors Section 5.2) | mapped |
| `std::expected`, `std::unexpected` | `<expected>` | `Expected[T, E]` alias + `Result` | mapped |
| `std::optional`, `bad_optional_access` | `<optional>` | `Option[T]`, `unwrap` panics | mapped |
| `std::terminate`, `set_terminate`, `noexcept` | `<exception>` | `$noexcept`, `terminate` via panic abort, `set_panic_hook` | mapped |
| `std::nested_exception`, `exception_ptr` | `<exception>` | `AnyError` chain, `ExceptionPtr` (std-errors Section 4) | mapped |
| `std::source_location`, `std::stacktrace` | `<source_location>`, `<stacktrace>` | `SourceLocation`, `Backtrace` | mapped |
| Java `Throwable`/`Exception`/`RuntimeException`/`Error` | `java.lang` | `Exception` subtree (recoverable, thrown via `$throw`), `$panic` (analogue of `Error`), `Result` | mapped |
| Java checked exceptions (`throws`) | language | not provided: the error type is in the return type (`Result[T, E]`), which is strictly checked and composes | N-A (replaced) |
| try-with-resources, `AutoCloseable.close` | language | `$defer` / `$drop` (deterministic, no `finally` needed) | mapped |
| `Throwable.addSuppressed`, `getSuppressed` | `java.lang` | `ErrorGroup::with_suppressed` (Section 1.9) | proposed |
| `Thread.setDefaultUncaughtExceptionHandler` | `java.lang` | `set_panic_hook` | mapped |
| Python `Exception` hierarchy, `BaseException`, `KeyboardInterrupt`, `SystemExit` | builtins | `Exception` subtree; interrupts via `$intr`; `SystemExit` -> `$main` return / `exit(code)` | mapped |
| `raise X from Y`, `__cause__`, `__context__`, `__suppress_context__` | language | `.context()` / `source()` (explicit cause only; implicit context is **not** recorded: no hidden state) | mapped |
| `ExceptionGroup`, `except*` (3.11) | builtins | `ErrorGroup::split` (Section 1.9) | proposed |
| `add_note()` (3.11) | `BaseException` | `AnyError::context` | mapped |
| `warnings`, `-W`, `PYTHONWARNINGS` | stdlib | Section 3.9 | proposed |
| `traceback`, `sys.excepthook`, `faulthandler` | stdlib | `Backtrace`, `set_panic_hook`, trap bridge | mapped |
| `contextlib.suppress`, `with` | stdlib | `result.ok()` / `discard(...)`, `$defer` | mapped |
| Rust `Result`, `?`, `From`, `Error` | core/std | `Result`, `?`, `FromError`, `$trait: Error` | mapped |
| `thiserror` | crate | `$@ DeriveError`, `$@ ErrorCodePrefix` (std-errors Section 12.5) | mapped |
| `anyhow::Error`, `.context()` | crate | `AnyError` | mapped |
| `Box<dyn Error + Send + Sync>` | std | `AnyError` (always `Send`) | mapped |
| `std::panic::catch_unwind`, `resume_unwind`, `panic::set_hook`, `take_hook` | std | Section 2.5 / std-errors Section 6.3 | mapped / proposed |
| `Termination` trait, `ExitCode` | std::process | Section 2.7 | proposed |
| `std::backtrace::Backtrace` | std | `Backtrace` | mapped |
| `#[track_caller]` | attribute | `SourceLocation::current()` passed implicitly to `expect`/`unwrap` (always, no attribute needed) | mapped |
| `color-eyre`, `miette` report renderers | crates | `DiagnosticReport::render_ansi` | mapped |
| JVM `OutOfMemoryError`, `StackOverflowError`, `AssertionError` | `java.lang` | Section 2.8 / Section 2.6 | mapped |

## 7.8 FFI Error Translation

| Foreign convention | Boundary rule | Wrapper shape |
| :--- | :--- | :--- |
| C returns `int` (`0` ok, `<0` error / `errno`) | convert immediately; never expose raw codes | `Result[T, Errc]` using `Errc::from_errno(errno_snapshot)` (snapshot taken before any other call) |
| C returns `NULL` on failure | `Option[$own Box[T]]` or `Result[.., Errc]` if `errno` is meaningful | |
| C `setjmp`/`longjmp` out of a callback | forbidden through Vetra frames (undefined for `$drop`); abort `ERR-FFI-001` | wrap the C side so the callback returns an error code |
| C++ exceptions | `unwind` import: C++ exceptions are *foreign unwinds* and are caught at the boundary and converted to `ForeignException(Errc::...)`; non-`unwind` import: `terminate` | `$extern "C++" unwind` |
| Java JNI `Throw`/`ExceptionCheck` | after every JNI call `ExceptionCheck` -> `Err(JavaException{class, message})`, `ExceptionClear` | |
| Python C-API `PyErr_Occurred` | `PyErr_Fetch` -> `Err(PythonException{type, value, traceback})` | |
| Rust `extern "C"` with `catch_unwind` | panics must not cross; Vetra calling Rust receives status codes | |
| Vetra panic reaching a non-`unwind` export | abort (never UB) | |

## 7.9 Test Catalogue (Additions)

```vetra
$test: "question_mark_runs_defers_and_converts_error" {
    $var: Counter dropped <- Counter::new();
    $var: r <- load_port_with_probe("/nonexistent", &dropped);     # FileError -> LoadError via FromError
    assert_eq(r.err().unwrap(), LoadError::ERR_LOAD_IO);
    assert_eq(dropped.get(), 1u);                                   # $defer ran exactly once on the `?` path
}

$test: "double_panic_aborts_in_drop" {
    # executed in a child process; expects exit status 134 (SIGABRT) and a minidump
    $var: out <- run_isolated("panic_in_drop_while_unwinding");
    assert_eq(out.exit_code, 134);
    assert_true(out.stderr.contains("panicked while panicking"));
}

$test: "error_group_collects_all_failures_in_task_order" {
    $var: r <- validate_all(&Config { port: 0u, workers: 5000u });
    assert_eq(r.err().unwrap().errors.len(), 2usize);
}

$test: "json_diagnostic_schema_is_stable" {
    $var: d <- compile_snippet("$fn:\"f\"() { $ret 1; }").first_error();       # missing return type
    assert_eq(d.to_json_value()["schema"], "vetra.diagnostic/1");
    assert_true(d.to_json_value()["spans"][0]["is_primary"]);
}

$bench: "result_question_mark_hot_path"(iterations: 100_000_000, warmup: 1_000_000) {
    $var: uint64 acc <- 0u;
    for ($var: uint64 i in 0..1024u) { acc = acc + parse_digit((i % 10u) as uint8).unwrap_or(0u); }
    $std::bench::black_box(acc);       # expected: <= 1.2x the cost of the same loop with no error handling
}
```

Matrix test guidance: run the entire suite twice (unwind/abort); run under `--sanitize=undefined,address` and under `--sanitize=vmem`; fuzz the diagnostic renderer with random spans (Unicode, tabs, zero-width, spans past EOF) and assert no panic and monotone ordering; golden-test the human layout and the JSON schema for one representative diagnostic per range of Section 3.2.

## 7.10 Platform and Numerical Notes
- Unwinding across a coroutine/`$routine` switch is forbidden; every routine has its own unwind root and its own panic flag (Section 2.4).
- On x86-64 the trap-to-panic bridge uses the kernel-delivered `siginfo` (`si_addr`, `si_code`) for `#PF`/`#GP`/`#DE`/`#UD`/`#AC`; on ARM64 it uses `ESR_EL1` decoded into `HardwareFault`; both map onto `E8201..E8218` (`InterruptError`).
- Floating-point exception flags are part of the observable state of a routine: they are saved/restored at routine switches, so one routine's `FE_INVALID` never leaks into another.
- GPU/TPU kernels cannot unwind; device faults are reported asynchronously on the stream and surface as `Err(DeviceFault)` at the next synchronisation point (`E9006` guards implicit host sync).

## 7.11 Cross-Links
- Diagnostics emitted by the CLI: [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) (§5.2 output contract).
- Dunder diagnostics `E0801`–`E0810`: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- Std API of every item above: [`std-errors-library.md`](../std/core/std-errors-library.md), [`std-errors-library.md`](../std/core/std-errors-library.md); interrupts/traps: [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md).
- Compiler pipeline that emits diagnostics: [`compilation-engine.md`](../engines/compilation-engine.md); memory-safety diagnostics: [`memory-safety.md`](../engines/memory-safety.md).
- Build-profile keys used here (`panic`, `overflow-checks`, `debug-assertions`, `contracts`): [`directives-and-build-profiles.md`](directives-and-build-profiles.md) and [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.2.
- Package-band manifest key (`$error_band`): [`modules-and-package-manager.md`](modules-and-package-manager.md).


---

# 8. ERROR-CODE REGISTRY & `@error_band` (`ERR-RANGE`)

This section is the **single authoritative numeric error-code registry** of Vetra. It covers every compile-time diagnostic, every runtime standard-library module, engine driver, and `non-std` subsystem, and every third-party package (resolving `MATH-GAP-1`, `GAP-SD-01`, `GAP-BUS-001`, `GAP-SYS-ERR`, `ENG-ERRCODES`, and `GAP-ML-01`). It formally blesses module-local symbolic `$enum` error types (`ERR_<LIB>_*`) and binds each of them to exactly one registry band through the **mandatory** `@error_band` attribute.

## 8.1 Registry Principles

- **One grammar, two spellings**: a registry code is a **56-bit** error band `[namespace:24 | number:32]` embedded in a `u64` unified word with MSB classifier byte `0x00`: `u64 = (0x00 << 56) | (namespace:u24 << 32) | number:u32` (Section 8.5.4). The *classic* spelling is `E` followed by 4 or 5 decimal digits (`E0382`, `E8320`, `E13007`; value `1 <= n <= 65535`) and means namespace `0`: `E8301` is exactly `E0-8301`. The *extended* spelling is `E<ns>-<num>` (`E1-923000000`). The former `R####` prefix does not exist (Section 8.8).
- **One meaning**: every code has exactly one meaning; a code is never reused for a different meaning. A retired meaning keeps its number reserved (comment `# retired`).
- **One band**: every code lies inside exactly one band of Section 8.2; every error `$enum` owns exactly one non-overlapping band (a band belongs to exactly one enum type; the same enum declared in two documents — `Errc`, `ProcessError`, `MathError` — shares its band).
- **Blocks**: runtime bands are contiguous, non-overlapping, 100-aligned blocks. Each block lists (i) a *reserved legacy struct set* — the numeric `$struct: ... { u32 code <- NNNNu; ... }` codes that `std-errors` and the engine documents define, kept verbatim — and (ii) per-enum *slots* allocated after them.
- **Slot width** per enum = `max(20, ceil(2 x variants / 10) x 10)` (at least 2x headroom for new variants). Every block keeps at least 20 free codes. A published slot is stable: a new enum takes the next free slot of its block (first-free column of Section 8.3), never an existing one. A band that is *full* is never widened into a neighbour's slot: its new variants continue in the enum's overflow band of namespace `1` (Section 8.5.6).
- **Range markers**: band-start and band-end codes (`E7000`, `E8000`, `E9999`, ...) are range markers only; no diagnostic is issued with them unless Section 8 lists them explicitly.

## 8.2 Master Band Table

The following table is normative; the compiler, the registrar, and the documentation validator embed it.

| Range | Domain | Owner (docs / modules) | Notes |
| :-- | :-- | :-- | :-- |
| `E0001`–`E0299` | Lexical scanning, literals, tokens | vetrac lexer | compile-time; `E0001`-range references stay valid |
| `E0300`–`E0599` | Memory-safety parity (Rust-style): `E0382` use-after-move, `E0401` index bounds, `E0502` aliasing-xor-mutability | borrow checker, memory-safety.md | memory-safety parity sub-slot |
| `E0600`–`E0800` | Syntax / declaration / parse (`E0800` reserved) | vetrac parser | compile-time; `E0601` `E_AMBIGUOUS_BRACKET` |
| `E0801`–`E0810` | Dunder rules (`E_DUNDER_*`, `E_FORBIDDEN_*`) | dunder-variables-and-special-identifiers.md | verbatim |
| `E0811`–`E0815` | Lexical/bootstrap codes: `E0811` legacy `ret`/`yld`/`yield`/`$return:`, `E0812` unterminated `/? ?/`, `E0813` unterminated triple-quote, `E0814` missing required engine dunder (`__pipeline__`), `E0815` removed receiver keyword `$ins` | lexical and dunder conventions | assigned |
| `E0816`–`E0818` | Identifier lexical codes: `E0816` non-ASCII identifier, `E0817` identifier over 255 symbols, `E0818` reserved identifier form | naming-and-identifiers.md | assigned |
| `E0819`–`E0999` | reserved (lexical/dunder growth) | - | `E0999` is a range end only |
| `E1000`–`E1999` | Type system: mismatches, widths, conversions | type checker | `E1042` implicit narrowing, `E1043` non-Copy array repeat value, `E1044` array over maximum object size, `E1488` RTTI disabled; `E1100`–`E1119` = error-band diagnostics (Section 8.5) |
| `E2000`–`E2999` | Borrow checker, lifetimes, aliasing | borrow checker | `E2104` use after channel handoff, `E2105` escaping lambda without `$move`, `E2106` `&$cslf` return outliving its instance (struct doc 4.5.1) |
| `E3000`–`E3799` | Concurrency, thread binding, pipeline stalls | - | compile-time; proposed `E3001` `InvalidMemoryOrder`, `E3002` `DataRaceViolation` (`R2-A1-19`) |
| `E3800`–`E3839` | Generics / templates compile-time diagnostics (`GenericsError`, `ERR_GEN_*`) | std-generic-programming-library | compile-time; `GenericsError` `E3800..E3839` (owner decision R3: moved here from `E14440..E14459`, Section 8.4) |
| `E3840`–`E3999` | reserved (compile-time growth) | - |  |
| `E4000`–`E4999` | `$stmac` state/transition rules | state-machines.md | `E4001` (`$state_*` struct rule) |
| `E5000`–`E5999` | Hardware arch, unsupported opcodes, memory-tier violations | - | compile-time |
| `E6000`–`E6499` | `$std::dl` / `$ppl` / autograd engine diagnostics and deep-learning runtime enums | std-deep-learning-library, autograd engine, compilation-engine, std/ml-dl/std-dl-* | compile-time `E6001`-`E6007` (legacy set); enum sub-bands: `DlError` `E6001..E6099`, `AutogradError` `E6100..E6129`, `E6130`–`E6199` free, `DlDistError` `E6200..E6239`, `DlDomainError` `E6240..E6269`, `DlLayerError` `E6270..E6329`, `DlOptimError` `E6330..E6369`, `DlDataError` `E6370..E6399`; `E6400`–`E6499` free |
| `E6500`–`E6999` | reserved | - | headroom for compile-time growth |
| `E7000`–`E7099` | Crypto core (PyCA parity set `E7001`-`E7011` + `CryptoError`, `_Reasons`) | std-crypto-library | block |
| `E7100`–`E7199` | SSL/TLS, pyOpenSSL, X.509 extensions (`E7101`-`E7115`) | std-crypto-secure-transport-library | block |
| `E7200`–`E7299` | HTTP, scraping, browser automation (`E7201`-`E7220`) | std-http-client, std-browser-scraping | block |
| `E7300`–`E7399` | Sockets, core net, net-automation, QUIC, DPDK enums | std-net-library, std-crypto-quic/dpdk libraries | block; `NetError` `E7300..E7329`, `NetAutoError` `E7330..E7349`, `QuicError` `E7350..E7379`, `DpdkError` `E7380..E7399` |
| `E7400`–`E7799` | Crypto libraries (PKI, cipher, hash/KDF, DH/ECC, PQ, ZK/MPC/FHE, math-RNG, ZK proof, MPC, FHE) | std/crypto/* | packed slots; `E7400`–`E7699` allocated (`ZkProofError` `E7550..E7579`, `MpcError` `E7580..E7609`, `FheError` `E7610..E7639`, `SealError` `E7640..E7659`, `VcError` `E7660..E7679`, `DcvbfError` `E7680..E7699`), `E7700`–`E7799` free |
| `E7800`–`E7999` | reserved (security/network growth) | - |  |
| `E8000`–`E8099` | Relational DB / DB-API / ORM-NoSQL driver structs (`E8001`-`E8022`) + DB enums | std-db-library, std-db-orm-library | block |
| `E8100`–`E8199` | Graphs, trees, constraints, store formats (`E8101`-`E8116` legacy set) + graph enums | std/graphs/* | `GraphAlgoError` `E8130..E8159`, `GraphStoreError` `E8160..E8179`, `TreeContainerError` `E8180..E8199` |
| `E8200`–`E8299` | Interrupts, traps, hardware faults (`E8201`-`E8218`); `E8230`-`E8239` reserved for async-plan names | std-interrupts-library | block; `InterruptExtError` `E8240..E8269` |
| `E8300`–`E8399` | `$vmem` safety, ECC, checkpoint (`E8301`-`E8317`) + `VmemErrc` + `VmemEngineError` | memory-safety.md, std-errors sec.14 | VMEM codes: Section 8.6; `VmemErrc` `E8320..E8339`, `VmemEngineError` `E8340..E8379` (umbrella `VmemFailure`) |
| `E8400`–`E8499` | DataLoader / TensorData / sharding (`E8401`-`E8408`) + `DataLoaderError` | std-deep-learning-library | block; `DataLoaderError` `E8410..E8449` |
| `E8500`–`E8599` | ORM, NoSQL, dataframe, DB-engine enums (DB family overflow) | std-db-orm/nosql, std-dataframe, DB engine | `E8500..E8579` ORM/NoSQL/DataFrame/`DbEngineError` `E8560..E8579`, `DataFrameIoError` `E8580..E8599` |
| `E8600`–`E8899` | File formats, serialization, archives, codecs, models, external stores | std/file/* | packed slots; `SerializeErrorKind` `E8820..E8859`, `CompressError` `E8860..E8869`, `MdlError` `E8870..E8889`, `ExternalStoreError` `E8890..E8899` |
| `E8900`–`E8999` | reserved | - |  |
| `E9000`–`E9199` | Tensor engine / vector / matrix / polynomial (`E9001`-`E9007`, `E9101`-`E9109`) + enums | tensor-engine, containers-vector,matrix,tensor-and-polynomials | `TensorEngineError` `E9010..E9059` (umbrella `TensorFailure`), `ContainerAlgebraError` `E9110..E9199` |
| `E9200`–`E9299` | Compiler / driver / test toolchain engines (`E9201`) + enums | compilation, execution, debug, testing engines | `TestError` `E9202..E9219`, `CompileError` `E9220..E9229`, `CliToolError` `E9230..E9269` (owner decision R3, Section 8.15), `FlowchartError` `E9270..E9289`, `RegexEngineError` `E9290..E9299` |
| `E9300`–`E9399` | Bootstrap targets & backend gates (`E9301`, `E9302`) | docs/vetra/targets.md, bootstrap docs | bootstrap targets |
| `E9400`–`E9499` | Debug, execution and interpreter engine enums | debug-engine, execution-engine, interpreter engine | `DebugError` `E9400..E9439`, `ExecEngineError` `E9440..E9459`, `InterpError` `E9460..E9499` (formerly reserved for toolchain growth) |
| `E9500`–`E9599` | Accelerator target gates (`E9501` NEFF partition bounds) + ML dispatch / preprocessing / cluster-manifold overflow | targets, tensor-engine, std/ml-dl/* | `E9501` legacy; `DispError` `E9510..E9539`, `PreprocError` `E9540..E9569`, `ClusterManifoldError` `E9570..E9599`; **`E9570..E9599` is the ratified ML overflow slice** (ML runtime block `E9600`-`E9699` is exhausted) |
| `E9600`–`E9699` | ML/DL runtime (`MlError` `E9600..E9619`; `E9600` NotFitted, `E9601` ConvergenceWarning) | std-machine-learning-library and ml-dl docs | `TreeEnsembleError` `E9620..E9639`, `QuantError` `E9640..E9659`, `MlEvalError` `E9660..E9669`, `FlowchartLibError` `E9670..E9689`, `LinearNeighborsError` `E9690..E9699`; block full |
| `E9700`–`E9899` | Network / process / security / distribution engines (`E9701` TinyPtrOutOfRange) | network-engine, process-and-hardware-control, security-and-cryptography | `ProcError` `E9710..E9739` (umbrella `ProcFailure`), `DistError` `E9740..E9769`, `NetEngineError` `E9800..E9849`, `SecurityEngineError` `E9860..E9879`, `TranslateError` `E9880..E9899` |
| `E9900`–`E9979` | Unified compute and memory: backend targets, scheduling, residency, command routing, device and kernel security | std-backends, platform/vvm unified compute and memory | band registered here (the addendum at the end of this document lists the owner document) |
| `E9980`–`E9999` | reserved | - | `E9999` is a range end only |
| `E10000`–`E11999` | Systems, backend, devtools, non-std (`ProcessError` `E10101..E10130`, kernel, bus, daemon, backend, devtools, virt, SIMD, profiler, graphics, ...) | std/systems, std/backend, std/devtools, non-std/* | `E10101`–`E10999` allocated in 20/30-code slots; `ProfilerError` `E11000..E11005`, `GraphicsError` `E11040..E11059` |
| `E12000`–`E12599` | Math, numerics, linear algebra, signals, science | std/math/*, std/science/* | former `R####` math band, now `E`-prefixed (Section 8.8); `E12000`–`E12559` allocated, `E12560`–`E12599` GradientStoreError (platform/vgr_gradient_store, docs/adv-math-calc/calculus/grad/gradient-stores.md section 24; `E12560`–`E12583` assigned, `E12584`–`E12599` free) |
| `E12600`–`E12979` | **Reserved** for math/science tree containers (`$std::tree::*` rule trees of `docs/adv-math-calc`) | owner of `docs/adv-math-calc` (locked folder) | reserved only: no enum rows here until that owner claims 20-code slots |
| `E12980`–`E12999` | reserved (math/science growth) | - |  |
| `E13000`–`E13999` | Core std runtime: `Errc` (offset mode), channel/scan/cast/collection/iter/str/mem-op/exception/algo/sync/time/fs/mem/routines enums; `E13400`–`E13899` released (non-error classification enums are exempt from `@error_band`, Section 8.13; no band owns this range) | std/core/* | `E13000`–`E13399` and `E13900`–`E13999` hold absolute enums (Section 8.12); `E13400`–`E13899` is free core-std growth; full bands overflow into namespace `1` (Section 8.5.6) |
| `E14000`–`E14999` | **Core-std overflow** (real band): std/core libraries beyond the exhausted `E13000`–`E13999` block | std/core/* | `E14000`–`E14099` Encoding/Functools/Typing/Decorator/Stl; `E14100`–`E14179` Util/ErrorsLib/Resilience/Join; `E14200..E14219` Regex, `E14220..E14239` Stream, `E14240..E14259` Hash; `E14400`–`E14439` Conc/Clib, `E14440`–`E14459` retired (was `GenericsError`, moved to `E3800..E3839`, never reused), `E14460`–`E14499` Hooks/MemRes; `E14500..E14529` LintError (std-lint-and-analysis-library), `E14530..E14549` ProfInspectError (std-profiling-and-inspection-library), `E14550..E14569` TestingLibError (std-testing-library), `E14570..E14589` DebugLibError (std-debug-library), `E14590..E14609` HighlightError (std-syntax-highlighting-library); `E14180`–`E14199`, `E14260`–`E14399`, `E14900..E14929` ValueContainerError (unified-value-container-format; std/core/value_container); `E14930..E14959` VbfTransportError (platform/vbf/transport, docs/platform/vbf/28); `E14960..E14979` FunctionCatalogError (platform/vbf/function_catalog, docs/platform/vbf/31); `E14610`–`E14899` and `E14980`–`E14999` free. Symbolic ordinal ids stay names (Section 8.9); this band holds only real `@error_band` enums |
| `E15000`–`E18999` | Reserved (growth for the core-std overflow band) | - | `E15000`–`E18999` stay reserved; symbolic ordinal ids are names, not numbers (Section 8.9) |
| `E19000`–`E19999` | reserved | - |  |
| `E20000`–`E59999` | Compact (classic-spelling) package bands, allocated per package by the registrar (`error_band` key of `registrar.pkg.yml`) | registrar | Section 8.10; larger/scaled grants use registrar namespaces `E<ns>-<num>`, `ns` in `4..16777214` (Section 8.5.5) |
| `E60000`–`E60999` | Documentation examples & test fixtures (`FileError`, `ConfigError`, `TransportError`, `StorageErrorKind`, `AuthError`, `E60200`); never used by real libraries | conventions/*, std-errors custom section |  |
| `E61000`–`E65535` | reserved | - | classic `u16` ceiling; everything beyond is the extended 56-bit space `E<ns>-<num>` under MSB classifier `0x00` (Section 8.5.4) |

### 8.2.1 Namespace Table of the Extended 56-Bit Code Space

The master table above is **namespace `0`**. The full 56-bit error-band space is `u64 = (0x00 << 56) | (ns:u24 << 32) | num:u32` under MSB classifier byte `0x00` (Section 8.5.4); the `u24` namespaces (`0..16777215`) are allocated as follows (the compiler, the registrar and the documentation validator embed this table).

| ns | Name | Owner | Number range / rule |
| :-- | :-- | :-- | :-- |
| `0` | Standard + compiler (classic space) | this registry | `E0-1`..`E0-65535` = classic `E0001`..`E65535`, bands of the master table above |
| `1` | Standard-library *overflow* and future standard libraries | this registry | `E1-1`..`E1-99999`: future standard-library bands that do not fit the classic space (slots allocated here like Section 8.2); `E1-100000`..`E1-1999999999`: the overflow mirror of classic bands (`E1-<classic-start><5 digits>`, Section 8.5.6); rest reserved |
| `2` | Non-standard libraries (customisable) | this registry (`non-std/*` table) | `E2-1`..`E2-4294967295`; slots allocated per library like Section 8.2; a customised or forked library keeps its slot or takes a new `E2_` slot, never a `E0_` slot |
| `3` | User custom errors and exceptions (application-local) | the application | `E3-1`..`E3-4294967295`; no registration; unique inside one compilation closure (`E1104`), **not publishable** (a published package using ns `3` is `E1111` / `ERR_PKG_022`) |
| `4`..`16777214` | Registrar-assigned package namespaces | the registrar service | one `u24` namespace (`0x000004..0xFFFFFE`) per package (or per publisher organisation), granted through the `error_band` key (Section 8.10); the package owns `E<ns>-1`..`E<ns>-4294967295` or the granted sub-range |
| `16777215` | Documentation examples and test fixtures (extended form) | conventions/* | `0xFFFFFF`: any `E16777215-<n>` is allowed in an example without registration; real libraries never use it (`E1111`); the classic example band stays `E60000`–`E60999` |

The classic third-party range `E20000`–`E59999` and the classic example range `E60000`–`E60999` stay valid and keep their meaning: they are part of namespace `0` (`E20100` is `E0-20100`). They are *not* mirrored into other namespaces. The registrar grants compact `E20000`–`E59999` bands while that range lasts and extended `E<ns>-` namespaces (`ns:u24`) for any larger or later grant.

**Decided 2026-11-13 (R3-REG-01).** The namespace split above is final (`u24` namespaces under MSB classifier `0x00`): `0` standard + compiler, `1` standard overflow and future standard libraries, `2` non-standard (customisable) libraries, `3` user custom errors (application-local, not publishable), `4`..`16777214` registrar-assigned packages, `16777215` (`0xFFFFFF`) documentation examples.

## 8.3 Runtime Blocks, Reserved Legacy Sets & Enum Slots

| Block | Range | Domain | Owner | Reserved legacy sets | Enum slots | First free | Free |
| :-- | :-- | :-- | :-- | :-- | --: | :-- | --: |
| DL | `E6000`–`E6499` | $std::dl / $ppl compile-time diagnostics + DlError | std-deep-learning-library, autograd-engine, compilation-engine | E6001-E6007 | 7 | `E6130` | 171 |
| CRYPTO_CORE | `E7000`–`E7099` | Crypto core (PyCA parity) | std-crypto-library, std-errors-library | E7001-E7011 | 3 | - | 9 |
| TLS | `E7100`–`E7199` | SSL/TLS, pyOpenSSL & X.509 extensions | std-crypto-secure-transport-library | E7101-E7115 | 2 | `E7170` | 35 |
| NETCLIENT | `E7200`–`E7299` | HTTP clients, browser automation, crawling & net-automation | std-net-library | E7201-E7220 | 2 | `E7280` | 30 |
| NETCORE | `E7300`–`E7399` | Sockets, core networking & net-automation | std-net-library | - | 4 | - | 0 |
| CRYPTO_LIBS | `E7400`–`E7799` | Crypto libraries (PKI, symmetric, hash/KDF, DH/ECC, PQ, ZK/MPC/FHE, RNG) | std/crypto/*, platform/seal, platform/dcvbf | - | 13 | `E7700` | 100 |
| DB | `E8000`–`E8099` | Relational DB, DB-API, ORM | std-db-library, std-db-orm-library | E8001-E8022 | 2 | `E8070` | 38 |
| GRAPH | `E8100`–`E8199` | Graphs, trees, constraints & store formats | std/graphs/* | E8101-E8116 | 3 | - | 14 |
| INTR | `E8200`–`E8299` | Interrupts, traps & hardware faults | std-interrupts-library | E8201-E8218; E8230-E8239 | 1 | `E8270` | 42 |
| VMEM | `E8300`–`E8399` | $vmem memory-safety, ECC, checkpoint | memory-safety, std-errors (VMEM structs), std-memory-ops | E8301-E8317 | 2 | `E8380` | 23 |
| DATA | `E8400`–`E8499` | DataLoader, TensorData, sharding | std-deep-learning-library | E8401-E8408 | 1 | `E8450` | 52 |
| DBX | `E8500`–`E8599` | ORM, NoSQL drivers & dataframes (DB family overflow) | std-db-orm-library, std-db-nosql-library, std-dataframe-library | - | 5 | - | 0 |
| FILE | `E8600`–`E8899` | File formats, serialization, archives, codecs | std/file/* | - | 15 | - | 0 |
| TENSOR | `E9000`–`E9199` | Tensor engine, vectors, matrices, polynomials | tensor-engine, containers-vector,matrix,tensor-and-polynomials | E9001-E9007; E9101-E9109 | 2 | `E9060` | 44 |
| TOOLCHAIN | `E9200`–`E9299` | Compiler/driver/test toolchain engines + CLI | compilation-engine, execution-engine, debug-engine, testing-and-benchmarking, docs/cli/* | E9201 | 5 | - | 1 |
| TARGETS | `E9300`–`E9399` | Bootstrap targets & backend gates | docs/vetra/targets.md, bootstrap docs | E9301-E9302 | 0 | `E9310` | 98 |
| TOOLENG | `E9400`–`E9499` | Debug, execution and interpreter engines | debug-engine, execution-engine, interpreter engine | - | 3 | - | 0 |
| ACCEL | `E9500`–`E9599` | Accelerator target gates (NEFF/TPU/NPU) | targets, tensor-engine | E9501 | 3 | - | 9 |
| ML | `E9600`–`E9699` | ML/DL runtime ($std::ml); block full | std-machine-learning-library and ml-dl docs | - | 6 | - | 0 |
| ENGSEC | `E9700`–`E9899` | Network, process & security engines | network-engine, process-and-hardware-control, security-and-cryptography | E9701 | 5 | `E9770` | 49 |
| SYS | `E10000`–`E11999` | Systems, backend, devtools & non-std | std/systems, std/backend, std/devtools, non-std/* | - | 40 | `E10000` | 1124 |
| MATHSCI | `E12000`–`E12999` | Math, numerics, linear algebra, signals & science | std/math/*, std/science/* (`E12600`–`E12979` reserved for adv-math-calc tree containers; `E12560`–`E12599` GradientStoreError) | - | 29 | `E12584` | 40 |
| CORE | `E13000`–`E13999` | Core std runtime ($std::errors, io, mem) | std-errors-library, std-errors-library, std-io-library, std-memory-ops-and-casting-library | - | 18 | `E13400` | 501 |
| COREOVF | `E14000`–`E14999` | Core-std overflow (encoding, functools, typing, util, errors-lib, resilience, join, regex, stream, hash, concurrency, C-lib, hooks, mem-res, lint, profiling-inspection, testing-lib, debug-lib, highlight); `E14440`–`E14459` retired (ex-`GenericsError`) | std/core/* | - | 21 | `E14180` | 550 |
| DOC | `E60000`–`E60999` | Documentation examples & test fixtures (never used by real libraries) | conventions/*, std-errors custom-error examples | - | 8 | `E60140` | 840 |

The CORE row is the value after the owner decision R3 (the 21 enums formerly annotated `discr: "external"` — 20 after `ReplyStatus` is deleted — are exempt and own no codes, Section 8.13: slots `39 - 21 = 18`, free `1 + 500`); the TOOLCHAIN row counts `CliToolError` `E9230..E9269`; the COREOVF row counts `GenericsError` as moved out (its old slot is retired, not free). *First free* is the lowest 10-aligned code that starts a run of at least 20 unallocated codes (legacy sets, enum bands and reserved slices removed); *Free* counts all unallocated codes of the block. Both columns are recomputed from the scan of `gen_registry_rows.py`. Per-enum slots are listed in Section 8.12 (every declaration also carries its band in its own `@error_band`). The per-code lists of Section 3.2 (`E6001`–`E6007`, `E7001`–`E7011`, `E7101`–`E7115`, `E7201`–`E7220`, `E8001`–`E8022`, `E8101`–`E8116`, `E8201`–`E8218`, `E8401`–`E8408`, `E9001`–`E9007`, `E9101`–`E9109`) are the reserved legacy sets: struct-style error types (`$struct: X { u32 code <- NNNNu; str error_id <- "E...."; ... }`) need no attribute, but their `code` MUST lie in a reserved legacy set or a registered package band, and `error_id` MUST equal `"E"` + code.

## 8.4 Compile-Time Sub-Slots and Additions

- `E0300`–`E0599` hosts `E0382`, `E0401`, and `E0502` (Rust-style memory-safety parity). `E0401` is the *index-bounds* diagnostic; `ProcError::TinyPtrOutOfRange` is `E9701`.
- `E0801`–`E0810` are the dunder diagnostics (verbatim); `E0811`–`E0815` are the lexical/bootstrap codes of Section 3.2; `ERR_MOD_501` remains the `$export` guard for dunders (a symbolic id, not a numeric code).
- `E1100`–`E1119` are the error-band diagnostics of Section 8.5.
- `E6001`–`E6029` belong to the `DlError` band `E6001..E6099` (Section 8.12). Owner decision R3: `DlError` **keeps** its compile-time (`ERR_PPL_*`) and runtime variants in one band; the `ml-dl` library is mostly driven through the JIT interpreter, so users correct or customise the code, compile it separately and ship it to a server for training, and one band serves both uses.
- **`E3800`–`E3839` generics slot** (owner decision R3): `GenericsError` (`$enum`, 20 variants, 40-code slot = `max(20, ceil(2 x 20 / 10) x 10)`) moves from the runtime overflow band `E14440..E14459` to the compile-time band `E3800..E3839`, because every `ERR_GEN_*` is a `vetrac` compile-time diagnostic. `E3000`–`E3799` keep the concurrency meaning (existing `E3000`-range cross-references stay valid); `E3840`–`E3999` stay free. `E14440`–`E14459` are **retired** (Section 8.14 item 2: never reused). The doc-level change is `@error_band("E3800..E3839")` plus the new discriminants below; the legacy ordinals `ERR_GEN_001`..`ERR_GEN_008` remain documented aliases of variants 0..7.

| Old code | New code | Variant | Legacy ordinal alias |
| :-- | :-- | :-- | :-- |
| `E14440` | `E3800` | `ERR_GEN_CONSTRAINT_UNSATISFIED` | `ERR_GEN_001` |
| `E14441` | `E3801` | `ERR_GEN_RECURSIVE_INSTANTIATION_LIMIT` | `ERR_GEN_002` |
| `E14442` | `E3802` | `ERR_GEN_AMBIGUOUS_PARTIAL_SPEC` | `ERR_GEN_003` |
| `E14443` | `E3803` | `ERR_GEN_NOT_OBJECT_SAFE` | `ERR_GEN_004` |
| `E14444` | `E3804` | `ERR_GEN_PACK_ARITY_MISMATCH` | `ERR_GEN_005` |
| `E14445` | `E3805` | `ERR_GEN_HYGIENE_CAPTURE_CONFLICT` | `ERR_GEN_006` |
| `E14446` | `E3806` | `ERR_GEN_MISSING_EXTERN_INSTANTIATION` | `ERR_GEN_007` |
| `E14447` | `E3807` | `ERR_GEN_VARIANCE_VIOLATION` | `ERR_GEN_008` |
| `E14448` | `E3808` | `ERR_GEN_OVERLAPPING_IMPL` | - |
| `E14449` | `E3809` | `ERR_GEN_ORPHAN_IMPL` | - |
| `E14450` | `E3810` | `ERR_GEN_CONST_PARAM_TYPE_INVALID` | - |
| `E14451` | `E3811` | `ERR_GEN_CANNOT_INFER` | - |
| `E14452` | `E3812` | `ERR_GEN_DEFAULT_PARAM_ORDER` | - |
| `E14453` | `E3813` | `ERR_GEN_INSTANTIATION_SIZE_LIMIT` | - |
| `E14454` | `E3814` | `ERR_GEN_INVALID_SPECIALIZATION` | - |
| `E14455` | `E3815` | `ERR_GEN_SEALED_TRAIT_VIOLATION` | - |
| `E14456` | `E3816` | `ERR_GEN_ASSOC_TYPE_UNRESOLVED` | - |
| `E14457` | `E3817` | `ERR_GEN_NEGATIVE_BOUND_VIOLATION` | - |
| `E14458` | `E3818` | `ERR_GEN_DYN_UPCAST_INVALID` | - |
| `E14459` | `E3819` | `ERR_GEN_TEMPLATE_EXPANSION_ERROR` | - |

The rule is `new = old - 10640` (`14440 - 10640 = 3800`). `E3820`–`E3839` are the 20 free codes of the slot. The enum's underlying type may stay `u16`. The doc-level change is applied: the generics library (heading 14.2, registry note, discriminants, header note) and `std-memory-resources-library.md` Section 9.2 now carry `E3800..E3839`.

## 8.5 `@error_band` Attribute: Grammar and Semantics

### 8.5.1 Syntax

```text
error_band_attr := "@error_band" "(" band_lit [ "," "overflow" ":" band_lit ] [ "," "discr" ":" mode_lit ] ")" ;
band_lit       := "\"" code ".." code "\"" ;           # e.g. "E8320..E8339" or "E4-1..E4-65535"  (exactly two dots, no spaces)
code           := classic_code | ext_code ;
classic_code   := "E" digit digit digit digit [ digit ] ; # 4 or 5 decimal digits, value 1 <= n <= 65535; means namespace 0
ext_code       := "E" ns "-" num ;                        # ns: decimal u24 (0..16777215, 0 allowed), num: decimal u32 (>= 1), no leading zeros
mode_lit       := "\"absolute\"" | "\"offset\"" ;       # default "absolute"
```

Both ends of a band lie in the **same namespace** (`E8300..E0-8399` is accepted and equals `E8300..E8399`; `E8300..E1-5` is `E1110`). `E0-<n>` and the classic `E<n>` denote the same code; the canonical spelling of a namespace-0 code is the classic one (zero-padded to 4 digits), of any other code `E<ns>-<num>` (Section 8.5.4). The `overflow:` band is the mirror band of Section 8.5.6 and is legal only on an absolute-mode band of namespace `0` whose `lo <= 19999`. The mode `"external"` of the earlier provisional registry is withdrawn (Section 8.13): classification enums carry no `@error_band`; the validator still reads a leftover `discr: "external"` as an *exemption* so a tree that has not been migrated yet stays valid.
```text
# examples
@error_band("E8320..E8339")                                   # classic, namespace 0
@error_band("E0-8320..E0-8339")                               # the same band, extended spelling
@error_band("E9230..E9269", overflow: "E1-923000000..E1-923000019")   # full band + its overflow
@error_band("E4-1..E4-65535")                                 # a registrar-assigned package namespace
@error_band("E3-1..E3-99")                                    # application-local user errors
```

The attribute stands on the line(s) immediately before the `$enum` header (other attributes may be interleaved). **`@error_band` is mandatory**: *exactly one* per error `$enum` in every std, non-std, engine, cli, and conventions document, and in every third-party package; an error `$enum` without it is a compile-time error (`E1100`).

### 8.5.2 Semantics

- An *error `$enum`* is an `$enum` that (i) appears as `E` in `Result[T, E]` / `Err(...)`, or (ii) implements the `$std::errors` `Error` trait, or (iii) (documentation-validator heuristic) has a name ending in `Error`, `Err`, `Errors`, `Errc`, `Fault`, `Diagnostic`, `Exception`, `ErrorKind`, or has any `ERR_*` / `Err<Reason>` variant. Rules (i)/(ii) are the compiler's definition and decide `E1100`; rule (iii) is only how the documentation validator finds candidates. **Exemption**: an `$enum` that is a *classification* (protocol status, ISA vector, mode, policy, state, severity) and satisfies neither (i) nor (ii) is not an error type and needs no `@error_band`; the validator's false positives of rule (iii) are the explicit exemption list of Section 8.13 (an exempt enum must not carry a band).
- **Absolute mode** (default): a variant's *registry code number* equals its discriminant. The first variant without `= n` gets `lo`; every later implicit variant gets previous + 1; an explicit `Name = n` uses `n`, an integer literal inside `[lo, hi]`. Payload variants (`ErrFoo(u32)`) cannot carry `= n`; they take the next sequential number. Discriminants are therefore **absolute registry numbers, not zero-based**: `A = 0, B = 1` is written `A = 8700, B = 8701` in band `E8700..E8719`.
- **Offset mode** (`discr: "offset"`): explicit discriminants are externally mandated numbers (POSIX `errno`, `0..131`) and are kept as-is; the registry code is `lo + discriminant`, which must be `<= hi`. Used by `Errc` (`@error_band("E13000..E13199", discr: "offset")`).
- **External mode is withdrawn** (Owner decision R3): the provisional `discr: "external"` registration of classification enums no longer exists; those enums are exempt from `@error_band` (Section 8.13) and own no codes. Migration rule for tools: a leftover `discr: "external"` annotation on an enum of the exemption list is read as the exemption (no error, no band check).
- **Code string**: namespace 0: `"E"` + the decimal number zero-padded to at least 4 digits (`E0382`, `E8320`, `E13007`; never `E0-8320`); namespace `ns != 0`: `"E" + ns + "-" + num` without padding (`E1-923000000`, `E4-17`). `error_id` fields of error structs and `--json` / `--sarif` output use this string; diagnostics print `[E8320] VmemErrc::Tier0CacheExhausted`. `vetrac print diagnostic-codes --format=json` additionally carries `ns` and `num` as `u32` fields and `code` as the `u64` (Section 8.14).
- **Underlying type** must hold the 56-bit `u64` value (`(0x00 << 56) | (ns:u24 << 32) | num:u32`) of `hi`: for a namespace-0 band `uint16` / `u16` or wider (an 8-bit underlying type is rejected for every absolute/offset registry enum, e.g. `ChannelError : uint8` is written `uint16`); for a band (or `overflow:` band) with `ns != 0` the type must be `u64`. An omitted underlying type is inferred as the narrowest of `uint16` / `uint32` / `u64` that holds `hi`. Discriminants of namespace-0 variants stay plain integers (`= 8320`); a variant in another namespace is written with the code literal (`= E1-923000000`), which is a `u64` compile-time constant in error-enum discriminants.
- A band must be a slot registered in Section 8.12 (the compiler embeds the table), a mirror overflow band (Section 8.5.6), an application-local namespace-3 band, or a registered package band (Section 8.10). Bands of different enums never intersect; one enum declared in two documents shares its band.
- **Third-party and example bands**: a package declares the bands that the registrar granted to it (`error_band` key, compact `E20000`–`E59999` or its own `u24` namespace `E<ns>-`, Section 8.10); documentation examples and test fixtures use only `E60000`–`E60999` or namespace `16777215` (`0xFFFFFF`), which real libraries never use.

### 8.5.3 Band Diagnostics (`E1100`–`E1119`, type-system band)

| Code | Symbolic | Trigger |
| :-- | :-- | :-- |
| `E1100` | `ERR_BAND_MISSING` | error `$enum` without `@error_band` |
| `E1101` | `ERR_BAND_MALFORMED` | attribute string does not match the grammar, `lo > hi`, `discr` mode unknown, or namespace exceeds `u24` (`> 16777215` / `0xFFFFFF`) or number exceeds `u32` (different namespaces: `E1110`; overflow band not the mirror: `E1112`) |
| `E1102` | `ERR_BAND_VARIANT_OUT_OF_RANGE` | explicit or implicit discriminant outside `[lo, hi]` of the primary band and of the `overflow:` band (compared as `u64`) |
| `E1103` | `ERR_BAND_DUPLICATE_CODE` | two variants of one enum resolve to the same code |
| `E1104` | `ERR_BAND_OVERLAP` | band intersects the band of another enum (any package; compared as `u64` intervals, so `E8300..E8399` and `E0-8350..E0-8360` overlap) |
| `E1105` | `ERR_BAND_UNREGISTERED` | band is not a registered slot or lies outside the owner's block (a namespace the package was not granted: `E1111`) |
| `E1106` | `ERR_BAND_MULTIPLE` | more than one `@error_band` on one enum |
| `E1107` | `ERR_BAND_EXHAUSTED` | more variants than codes in the band **and** in its overflow band, or more variants than the band holds and no overflow band exists for it (offset mode, `lo >= 20000`, `ns != 0`); an absolute namespace-0 enum with `lo <= 19999` that is merely full is told to add `overflow:` (Section 8.5.6) |
| `E1108` | `ERR_BAND_RESERVED_RANGE` | enum band or explicit value inside a reserved legacy struct set / reserved block |
| `E1109` | `ERR_BAND_UNDERLYING_TOO_NARROW` | underlying integer type cannot hold `hi` (e.g. `uint8`; any `ns != 0` band needs `u64`) |
| `E1110` | `ERR_BAND_NAMESPACE_MISMATCH` | the two ends of a band string lie in different namespaces |
| `E1111` | `ERR_BAND_NAMESPACE_NOT_GRANTED` | the band's namespace is not granted to the declaring package (`ns >= 4` not its own, `ns 3` in a published package, `ns 1`/`2` outside the registry, the example namespace in a real library) |
| `E1112` | `ERR_BAND_OVERFLOW_NOT_MIRROR` | an `overflow:` band is not the namespace-1 mirror band of the primary band (Section 8.5.6) |
| `E1113` | `ERR_BAND_EXEMPT_ENUM_BANDED` | an enum of the exemption list (Section 8.13) carries an `@error_band` |

`E1114`–`E1119` are reserved for future band rules. The dedicated namespace and overflow diagnostics `E1110`–`E1113` were allocated on 2026-11-13 (decision `R3-REG-09`); the folded legacy outcomes `E1101` / `E1105` / `E1102` remain for the generic cases. The vague "compile-time diagnostic (`E1000`-range)" outcome for out-of-band discriminants is replaced by `E1102`.

### 8.5.4 Extended 56-Bit Code Space (`u64 = (0x00 << 56) | (namespace:u24 << 32) | number:u32`, shown `E<u24>-<u32>`)

Owner decision R3 (scaling) & MSB classifier binding: the error-band space is **56 bits** (`[namespace:24 | number:32]`) routed by MSB classifier byte **`0x00`** (`bits[63:56]`) in the 64-bit unified word (`bits[55:32]` = `namespace:u24`, `bits[31:0]` = `number:u32`).

- **Value**: `code = (0x00 << 56) | ((ns & 0xFFFFFF) << 32) | num`, where `ns` is `u24` (`0..16777215`) and `num` is `u32` (`>= 1`). Classic codes are the `ns = 0` slice: `E8301` has value `8301` (`0x00_000000_0000206D`) and is exactly `E0-8301`; every classic band, `E0001`-range reference and `error_id` stays valid unchanged.
- **Literal** (owner decision R3): `E<u24>-<u32>` — `E`, the 24-bit namespace in decimal, a hyphen, the 32-bit number in decimal; the 56-bit payload is *shown* as its `u24` and `u32` parts. It replaces the earlier underscore spelling `E<ns>_<num>`, which does not exist. The hyphen is the only separator: no digit separators inside a code literal, so `E1-923000000` is unambiguous (MSB classifier `0x00`, namespace `1`, number `923000000`). Both halves are written without leading zeros (`E0-8301`, not `E0-08301`); the classic spelling keeps its zero padding to four digits (`E0382`). In a band the two literals are joined by `..` (`E1-8300..E1-8399`); the prose range form `E8301-E8317` of classic codes is unaffected because a hyphen followed by `E` is a range dash, not a half separator.
- **Order and arithmetic**: codes compare as `u64` (with Byte 7 fixed to `0x00`); a band is a closed 56-bit `u64` interval whose ends have the same namespace, so a band never crosses a namespace boundary and "next variant" arithmetic never carries from `num` into `ns` (past `hi` it is `E1102`).
- **Underlying type**: `u64` for any band with `ns != 0` (Section 8.5.2); the classic `u16` rule is unchanged for `ns = 0`.
- **Interchange**: the textual form is the canonical code string (Section 8.5.2); binary interchange is the 64-bit unified word with MSB byte `0x00` (`0x00_NNNNNN_CCCCCCCC`); the JSON dump of the registry carries `ns`, `num` and `code`.
- **Where each namespace is used**: Section 8.2.1. Everything in Sections 8.1 to 8.14 that is stated for `E####` holds for `E<ns>-<num>` with the stated generalisation (one meaning per code, one band per enum, no overlaps, lifecycle rules of Section 8.14).

**Decided 2026-11-13 (R3-REG-02).** The hyphen is the only separator; `E0-<n>` is accepted as input but never canonical (the classic spelling is canonical for namespace 0); discriminants of other namespaces are written with the code literal as a `u64` constant.

### 8.5.5 Namespaces and Their Allocation

The namespaces (`u24`, `0..16777215`) are fixed by the table of Section 8.2.1 (`0` standard + compiler, `1` standard overflow and future standard libraries, `2` non-standard customisable libraries, `3` user custom errors and exceptions, `4..16777214` registrar-assigned package namespaces, `16777215` documentation examples). Allocation rules:

1. **Namespace `0`** is changed only by this registry (Sections 8.1–8.4, 8.14); `E20000`–`E59999` and `E60000`–`E60999` are ordinary namespace-0 ranges and stay as defined in Section 8.10.
2. **Namespace `1`** is changed only by this registry: `E1-1`..`E1-99999` are reserved for future standard libraries whose bands do not fit the classic space (a new slot is allocated like in Section 8.2: contiguous, non-overlapping, at least 20 codes, a row in the registry); `E1-100000` and above is the overflow mirror and is **not** allocated by row (Section 8.5.6).
3. **Namespace `2`** is changed by the registry owner for `non-std/*` libraries and for customised or forked standard libraries: one slot per library, allocated like a namespace-0 slot, stable once published.
4. **Namespace `3`** needs no allocation. It belongs to the application that is compiled: its bands must not overlap inside one compilation closure (`E1104`), and a package that is published must not declare them (`E1111`, `ERR_PKG_022`). User code that needs globally unique codes asks the registrar for a package namespace.
5. **Namespaces `4`..`16777214`** (`0x000004..0xFFFFFE`) are granted only by the registrar service through the package manifest key `error_band` ([`modules-and-package-manager.md`](modules-and-package-manager.md) Section 1.2.7); the registrar guarantees that no two grants overlap and that a namespace is never granted twice.
6. **Namespace `16777215`** (`0xFFFFFF`) is for examples and test fixtures in extended form; it needs no registration.

**Decided 2026-11-13 (R3-REG-03).** `E1-1`..`E1-99999` is reserved for future standard libraries, `E1-100000`..`E1-1999999999` is the overflow mirror, and each package or organisation owns one namespace (`ns >= 4`).

### 8.5.6 Overflow Rule for Full Bands

Owner decision R3 (headroom): a full band is never extended by borrowing a neighbour's codes and never needs a registry row. Its new variants use a **mirror band in namespace `1`**.

1. **Eligible**: an absolute-mode enum of namespace `0` whose band is `E<lo>..E<hi>` with `lo <= 19999` (the standard registry, `E0001`–`E19999`). Offset-mode enums (`Errc`) are not eligible (their codes are externally mandated); enums at `E20000` and above, in `E60000`–`E60999` and in other namespaces extend inside their own namespace (the registrar grants another band or a wider one).
2. **The mirror**: the overflow band of the enum with primary start `lo` is `E1-<lo * 100000> .. E1-<lo * 100000 + 99999>` — 100 000 codes owned by that enum alone. Reading rule: **the last five digits of the number are the index inside the overflow band; the digits before them are the classic start of the enum band** (`E1-923000000` = classic block `9230`, index `00000`; `E1-100000` = `E0001`, index 0; `E1-1300000000` = `E13000`). Because `lo <= 19999`, the largest mirror code is `E1-1999999999 < 2^32`.
3. **Use**: implicit numbering continues after the last code of the primary band into the first code of the overflow band; explicit variants use the code literal. Overflow codes are `u64` (underlying type `u64`).
4. **Declaration**: the overflow band is written next to the primary one — `@error_band("E9230..E9269", overflow: "E1-923000000..E1-923000019")` — and the compiler checks that it lies inside the mirror of `lo` (otherwise `E1112`). Declaring `overflow:` on a band that is not yet full is legal (a pre-declared headroom) and costs nothing.
5. **Uniqueness and lookup**: the mirror of a band is derivable from the band alone, so the registry needs no extra row and a reader finds a variant's overflow codes by the rule above. Two enums with different `lo` never share a mirror (`lo * 100000` is injective on `lo <= 19999`); the same enum in two documents shares its mirror like it shares its band.
6. **Diagnostics**: using an overflow code that lies outside the declared `overflow:` band is `E1102`; two enums whose overflow bands intersect, `E1104`; the primary band full, no `overflow:` declared and a further variant added, `E1107`. The dedicated codes for the overflow rule are `E1111` and `E1112` (Section 8.5.3).
7. **Free choice of band**: this rule replaces the earlier "request a row" governance of Section 8.14 item 1 for a *full* band. A *new enum* still takes the next free slot of its block (Section 8.3).

**Decided 2026-11-13 (R3-REG-04).** A band `E<lo>..E<hi>` with `lo <= 19999` overflows into `E1-<lo*100000>..E1-<lo*100000+99999>`, declared with `overflow:`; the factor `100000` keeps the classic start readable in front of it; the underlying type is `u64`. `CliToolError` (Section 8.15) is the first user of the rule; `RegexEngineError` (`E9290..E9299`, mirror `E1-929000000..E1-929000019`, the clone, partition and counting failures of the regex engine) is the second.

## 8.6 VMEM Codes (`E8301`–`E8317`)

| Code | Name | Source | Status |
| :-- | :-- | :-- | :-- |
| `E8301` | StaleAddrRefError | vmem_stackpointer_addr_trans_ref_tables_plan | assigned |
| `E8302` | IllegalRelocatedAccessError | same | assigned |
| `E8303` | AddrTransMissError | same | assigned |
| `E8304` | CompactionOomExhaustedError | vmem_stackpointer / elastic plans | assigned |
| `E8305` | ElasticRouteSaturatedError | vmem_elastic_cpu_gpu_storage_routing_plan | assigned |
| `E8306` | ForbiddenVetraGotAccessError (alias `VetraGotUserAccessViolation` retired) | vmem_vetragot_periodic_offset_security_plan | assigned |
| `E8307` | ForbiddenPhysicalAddressError | same | assigned |
| `E8308` | GotEpochExpiredError | same | assigned |
| `E8309` | CatastrophicVmemFallbackError | vmem_async_hyperfast_stable_plan | L4/L5 containment code |
| `E8310` | HostSingletonCollisionError | vmem_host_singleton_async_clones_plan | assigned |
| `E8311` | ClonePoolExhaustedOrFaultError | same | assigned |
| `E8312` | HardwareEccUncorrectableError (alias `VmemEccUncorrectableFault` retired) | vmem_ecc_bitflip_shutdown_checkpoint_resume_plan | assigned |
| `E8313` | CatastrophicShutdownCheckpointError | same | assigned |
| `E8314` | CheckpointRestoreCorruptOrIncompatibleError (covers AEAD/CRC mismatch) | same | assigned |
| `E8315` | ERR_VMEM_FROZEN_SLAB_WRITE (frozen quantized slab write fault) | memory-safety.md | frozen slab write |
| `E8316` | ERR_VMEM_ALLOCATED_SPACE_VIOLATION | async_interrupt_engines_plan sec.5.2, memory-safety, README | allocated-space guard (formerly overlapped `E8309`) |
| `E8317` | ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED (ex `VmemCheckpointQuotaExceeded`) | memory-safety.md | checkpoint quota (formerly overlapped `E8314`) |

`E8318`–`E8319` are reserved; `VmemErrc` takes slot `E8320..E8339`; `E8340..E8379` belong to `VmemEngineError` (Section 8.12); `E8380`–`E8399` are free.

## 8.7 Formal Blessing of Module-Local Symbolic `$enum` Errors (`ERR_<LIB>_*`)

Standard library modules, engine drivers, and `non-std` packages are **formally blessed** to expose strongly-typed, module-local `$enum` error types (e.g., `ProcessError`, `BusError`, `MathError`, `ModelFormatError`) whose variants use either `ERR_<LIB>_*` symbolic names or `Err<Reason>` PascalCase names, without requiring every call site to manipulate raw integer error codes.

### Normative Rules
1. **Band Ownership**: Every `$enum` error type declared in a stdlib, engine, `non-std`, or third-party module MUST declare its assigned registry band with exactly one `@error_band("E####..E####")` (or the extended form `E<ns>-<num>`, optionally with its `overflow:` band; Section 8.5); there is no alternative mapping form. Non-error classification enums are exempt (Section 8.13).
2. **Deterministic Mapping**: Each symbolic variant maps 1-to-1 to a stable registry code: in absolute mode the code equals the discriminant (`ProcessError::ERR_PROC_BINARY_NOT_FOUND -> "E10101"`, `MathError::ERR_MATH_DOMAIN -> "E12000"`).
3. **Naming**: variants of every error `$enum` are `ERR_<LIB>_<REASON>` (upper snake case); `<LIB>` is a module prefix `[A-Z][A-Z0-9]{1,11}` unique across the registry (suggested prefixes in Section 8.12; existing in-document prefixes such as `ERR_PROC_`, `ERR_PPL_`, `ERR_VMEM_`, `ERR_TENSOR_`, `ERR_MAT_` are grandfathered). Legacy PascalCase `Err<Reason>` / `<Reason>Error` variants remain legal; new variants should use `ERR_<LIB>_*`. Struct error names stay `PascalCase` `...Error` / `...Exception` / `...Fault`.
4. **Zero-Cost Propagation**: Inside `Result[T, E]`, the `$enum` discriminant is a compact integer (`uint16` or wider; or a tagged union when carrying payload such as `ErrSpawnFailed(int32)`), incurring zero heap allocation.
5. **CLI & `--json`/`--sarif` Emission**: When an unhandled `Err(E)` is surfaced to a diagnostic sink, the runtime formats both the symbolic variant name and its registry code (`[E10101] ProcessError::ERR_PROC_BINARY_NOT_FOUND`).

## 8.8 The `R####` Prefix Is Removed

The former runtime-math prefix `R` does not exist in the registry; math, numerics, linear algebra, signals, and science enums use `E12000`–`E12999`. Rationale: no library ever defined an individual `R`-code, and a second prefix would require a second grammar, a second `error_id` shape, and two collision domains.

## 8.9 Symbolic Ordinal Ids Are Names, Not Numbers

Symbolic ordinal ids (`ERR_ALGO_003`, `WARN_MOD_401`, `FPE-E010`, `ERR-FFI-001`) are *names*, never numeric registry codes: they never appear as `@error_band` variants and never as `error_id` numbers, and they do not occupy `E####` numbers. Rule: `ERR_<PFX>_NNN` / `WARN_<PFX>_NNN` / `FPE-ENNN` / `ERR-FFI-NNN`; each `<PFX>` is registered once, and `NNN` is unique within a prefix and defined in exactly one document.

## 8.10 Third-Party Packages, User Bands, and Documentation Examples

- **Package bands**: every package that declares error enums receives its bands from the registrar service; the grant is written into the package manifest as the `error_band` key of `registrar.pkg.yml` (`$error_band`, [`modules-and-package-manager.md`](modules-and-package-manager.md) Section 1.2.7, Owner decision R3). A grant is either a **compact band** inside `E20000`–`E59999` (classic spelling, first come first served while the range lasts) or an **extended 56-bit namespace** `E<ns>-<lo>..E<ns>-<hi>` with `ns` in `4..16777214` (`u24`, Section 8.5.5). The registrar keeps the allocation table, guarantees disjoint grants, and the compiler resolves `E1104` (overlap) and `E1105` (unregistered) against it. A package declares its `@error_band` values exactly like a standard-library module, inside its grant; it extends a full band by asking the registrar for another band (no overflow mirror outside namespace `0`).
- **Reserved ranges** (Owner decision R3): namespace `1` (future standard libraries, overflow of full standard bands), namespace `2` (non-standard and customisable libraries) and namespace `3` (users' own custom errors and exceptions, application-local) are reserved as in Section 8.2.1; namespace `3` is never granted to a package and never published.
- **User custom errors**: application code declares its errors in `E3-<lo>..E3-<hi>` (for example `@error_band("E3-1..E3-99")`, underlying type `u64`); no registration is needed, uniqueness is checked over the compilation closure (`E1104`), and a library meant for publication requests a registrar grant instead (`ERR_PKG_022`).
- **`E60000`–`E60999`** (and namespace `16777215` / `0xFFFFFF`) are reserved for documentation examples and test fixtures (`FileError` `E60000..E60019`, `ConfigError` `E60020..E60039`, `TransportError`, `StorageErrorKind`, `AuthError` `E60080..E60099`, free-form example strings from `E60100`, e.g. `E60200`). Real libraries MUST NOT use them (`E1105`). The same rule means an example in any document may use any code inside `E60000`–`E60999` without registering it.
- Non-registry numeric literals (MongoDB native error 11000, HTTP statuses, gRPC codes, exit codes, signal numbers, CPU vectors) are not registry codes and are never written with an `E` prefix.

**Decided 2026-11-13 (R3-REG-05).** The registrar grants a compact `E20000`–`E59999` band while that range is free and an extended namespace afterwards or on request; the grant is made when the package name is claimed; the manifest side is specified in `modules-and-package-manager.md`.

## 8.11 Pure-Vetra Example: Band-Mapped Symbolic `$enum` Errors

```vetra
$pkg: "err_range_demo";

@error_band("E10101..E10130")
$enum: ProcessError : uint16 {
    ERR_PROC_BINARY_NOT_FOUND = 10101,   # Registry code: E10101
    ERR_PROC_PERMISSION_DENIED = 10102,  # Registry code: E10102
    ERR_PROC_WAIT_TIMEOUT = 10104        # Registry code: E10104 (same number as std-process `ErrWaitTimeout`)
}

@error_band("E12000..E12019")
$enum: MathError : uint16 {
    ERR_MATH_DOMAIN = 12000,            # Registry code: E12000 (std-math `DomainError`)
    ERR_MATH_SINGULAR_MATRIX = 12005,   # Registry code: E12005 (std-math `SingularMatrix`)
    ERR_MATH_INEXACT_RESULT = 12008     # Registry code: E12008 (std-math `InexactResult`)
}

$fn:"safe_sqrt"(float64 x) -> Result[float64, MathError] {
    $if (x < 0.0) {
        $ret Err(MathError::ERR_MATH_DOMAIN);
    }
    $ret Ok($std::math::sqrt_unchecked(x));
}
```

## 8.12 Per-Enum Bands (Appendix)

Generated from the `@error_band` declarations of `docs/` by `.dmp/.oth/round2/tools/gen_registry_rows.py` (every declaration sits on the line directly before its `$enum` header; absolute mode unless the Mode column says otherwise). 194 declarations / 192 distinct bands after the owner decisions R3 (the 21 provisional `external` annotations are removed: those enums are exempt, Section 8.13; `CliToolError` is added; `GenericsError` moved to `E3800..E3839`). Bands in this appendix are written in classic spelling; an `overflow:` band, when declared, is listed in the Mode column. *First..last code* is the first and last code actually assigned by the declared variants; *Width* is the band size; free codes in a band are `last+1..hi`. `Errc`, `ProcessError`, and `MathError` are declared in two documents (a stub in the conventions plus the library) and share one band; the library document's variant count is authoritative. The suggested symbolic prefix of an enum is `ERR_<UPPER_SNAKE(enum name without Error/ErrorKind)>_` (for example `ERR_X509_PKI_`, `ERR_DATA_FRAME_`).

**Umbrella types (`*Failure`).** A function that can fail with errors of several registry enums returns an *umbrella* `$enum` whose name ends in `Failure` and whose variants wrap the member error enums (`Result[T, XxxFailure]`). Umbrella enums carry **no** `@error_band` and own no codes: each wrapped error keeps its own registry code. Existing umbrellas: `VmemFailure` ([`engines/memory-safety.md`](../engines/memory-safety.md)), `TensorFailure` ([`engines/tensor-engine.md`](../engines/tensor-engine.md)), `ProcFailure` ([`engines/process-and-hardware-control.md`](../engines/process-and-hardware-control.md)), `AlgebraFailure` ([`conventions/containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)). `SendFailure`/`RecvFailure`/`TryLockFailure` in `std-routines-library`/`std-errors-library` are value-carrying outcome types, not umbrellas and not error enums.

### E3800-E3839 generics (compile-time)

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `GenericsError` | `E3800..E3839` | absolute | 20 | `E3800`..`E3819` | 40 | [`std/core/std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) |

### E4000-E4999 `$stmac` state machines

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `StmacError` | `E4000..E4099` | absolute | 17 | `E4001`..`E4017` | 100 | [`conventions/state-machines.md`](state-machines.md) |

### E6000-E6499 deep learning ($std::dl, AUTOGRAD ENGINE)

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `DlError` | `E6001..E6099` | absolute | 29 | `E6001`..`E6029` | 99 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `AutogradError` | `E6100..E6129` | absolute | 15 | `E6100`..`E6114` | 30 | [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) |
| `DlDistError` | `E6200..E6239` | absolute | 27 | `E6200`..`E6226` | 40 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `DlDomainError` | `E6240..E6269` | absolute | 18 | `E6240`..`E6257` | 30 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `DlLayerError` | `E6270..E6329` | absolute | 25 | `E6270`..`E6294` | 60 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `DlOptimError` | `E6330..E6369` | absolute | 34 | `E6330`..`E6363` | 40 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `DlDataError` | `E6370..E6399` | absolute | 30 | `E6370`..`E6399` | 30 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |

### E7000-E7099 crypto core

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `CryptoError` | `E7020..E7039` | absolute | 16 | `E7020`..`E7035` | 20 | [`std/crypto/std-crypto-library.md`](../std/crypto/std-crypto-library.md) |
| `_Reasons` | `E7040..E7069` | absolute | 15 | `E7040`..`E7054` | 30 | [`std/crypto/std-crypto-library.md`](../std/crypto/std-crypto-library.md) |
| `CryptoEnclaveError` | `E7070..E7099` | absolute | 18 | `E7070`..`E7087` | 30 | [`std/crypto/std-crypto-library.md`](../std/crypto/std-crypto-library.md) |

### E7100-E7199 SSL/TLS

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `SslErrorKind` | `E7120..E7139` | absolute | 20 | `E7120`..`E7139` | 20 | [`std/crypto/std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) |
| `TlsError` | `E7140..E7169` | absolute | 30 | `E7140`..`E7169` | 30 | [`std/crypto/std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) |

### E7200-E7299 HTTP, scraping, browser

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `HttpClientError` | `E7230..E7259` | absolute | 30 | `E7230`..`E7259` | 30 | [`std/net/std-net-library.md`](../std/net/std-net-library.md) |
| `BrowserCrawlError` | `E7260..E7279` | absolute | 9 | `E7260`..`E7268` | 20 | [`std/net/std-net-library.md`](../std/net/std-net-library.md) |

### E7300-E7399 sockets, core net, QUIC/DPDK

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `NetError` | `E7300..E7329` | absolute | 30 | `E7300`..`E7329` | 30 | [`std/net/std-net-library.md`](../std/net/std-net-library.md) |
| `NetAutoError` | `E7330..E7349` | absolute | 20 | `E7330`..`E7349` | 20 | [`std/net/std-net-library.md`](../std/net/std-net-library.md) |
| `QuicError` | `E7350..E7379` | absolute | 25 | `E7350`..`E7374` | 30 | [`std/net/std-net-library.md`](../std/net/std-net-library.md) |
| `DpdkError` | `E7380..E7399` | absolute | 14 | `E7380`..`E7393` | 20 | [`std/net/std-net-library.md`](../std/net/std-net-library.md) |

### E7400-E7799 crypto libraries

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `X509PkiError` | `E7400..E7419` | absolute | 20 | `E7400`..`E7419` | 20 | [`std/crypto/std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) |
| `CipherError` | `E7420..E7449` | absolute | 21 | `E7420`..`E7440` | 30 | [`std/crypto/std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md) |
| `HashKdfError` | `E7450..E7469` | absolute | 20 | `E7450`..`E7469` | 20 | [`std/crypto/std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md) |
| `DhEccError` | `E7470..E7489` | absolute | 20 | `E7470`..`E7489` | 20 | [`std/crypto/std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md) |
| `PqProtoError` | `E7490..E7509` | absolute | 20 | `E7490`..`E7509` | 20 | [`std/crypto/std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md) |
| `ZkMpcFheError` | `E7510..E7529` | absolute | 17 | `E7510`..`E7526` | 20 | [`std/crypto/std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md) |
| `MathRngError` | `E7530..E7549` | absolute | 20 | `E7530`..`E7549` | 20 | [`std/crypto/std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md) |
| `ZkProofError` | `E7550..E7579` | absolute | 25 | `E7550`..`E7574` | 30 | [`std/crypto/std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md) |
| `MpcError` | `E7580..E7609` | absolute | 25 | `E7580`..`E7604` | 30 | [`std/crypto/std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md) |
| `FheError` | `E7610..E7639` | absolute | 25 | `E7610`..`E7634` | 30 | [`std/crypto/std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md) |
| `SealError` | `E7640..E7659` | absolute | 20 | `E7640`..`E7659` | 20 | [`platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) |
| `VcError` | `E7660..E7679` | absolute | 20 | `E7660`..`E7679` | 20 | [`platform/seal/19-vc-error-enum.md`](../platform/seal/19-vc-error-enum.md) |
| `DcvbfError` | `E7680..E7699` | absolute | 20 | `E7680`..`E7699` | 20 | [`platform/dcvbf/12-dcvbf-error-enum.md`](../platform/dcvbf/12-dcvbf-error-enum.md) |

### E8000-E8099 relational DB

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `DbErrorKind` | `E8030..E8049` | absolute | 18 | `E8030`..`E8047` | 20 | [`std/db/std-db-library.md`](../std/db/std-db-library.md) |
| `SqlAlchemyError` | `E8050..E8069` | absolute | 20 | `E8050`..`E8069` | 20 | [`std/db/std-db-orm-library.md`](../std/db/std-db-orm-library.md) |

### E8100-E8199 graphs, trees, stores

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `GraphAlgoError` | `E8130..E8159` | absolute | 27 | `E8130`..`E8156` | 30 | [`std/core/std-algorithms-library.md`](../std/core/std-algorithms-library.md) |
| `GraphStoreError` | `E8160..E8179` | absolute | 18 | `E8160`..`E8177` | 20 | [`std/core/std-data-structures-library.md`](../std/core/std-data-structures-library.md) |
| `TreeContainerError` | `E8180..E8199` | absolute | 20 | `E8180`..`E8199` | 20 | [`std/core/std-data-structures-library.md`](../std/core/std-data-structures-library.md) |

### E8200-E8299 interrupts

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `InterruptExtError` | `E8240..E8269` | absolute | 20 | `E8240`..`E8259` | 30 | [`std/systems/std-interrupts-library.md`](../std/systems/std-interrupts-library.md) |

### E8300-E8399 `$vmem`

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `VmemErrc` | `E8320..E8339` | absolute | 10 | `E8320`..`E8329` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `VmemEngineError` | `E8340..E8379` | absolute | 16 | `E8340`..`E8355` | 40 | [`engines/memory-safety.md`](../engines/memory-safety.md) |

### E8400-E8499 data loading

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `DataLoaderError` | `E8410..E8449` | absolute | 23 | `E8410`..`E8432` | 40 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |

### E8500-E8599 ORM / NoSQL / dataframe

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `OrmErrorKind` | `E8500..E8519` | absolute | 20 | `E8500`..`E8519` | 20 | [`std/db/std-db-orm-library.md`](../std/db/std-db-orm-library.md) |
| `NoSqlErrorKind` | `E8520..E8539` | absolute | 20 | `E8520`..`E8539` | 20 | [`std/db/std-db-nosql-library.md`](../std/db/std-db-nosql-library.md) |
| `DataFrameError` | `E8540..E8559` | absolute | 20 | `E8540`..`E8559` | 20 | [`std/db/std-dataframe-library.md`](../std/db/std-dataframe-library.md) |
| `DbEngineError` | `E8560..E8579` | absolute | 16 | `E8560`..`E8575` | 20 | [`engines/database-engine.md`](../engines/database-engine.md) |
| `DataFrameIoError` | `E8580..E8599` | absolute | 20 | `E8580`..`E8599` | 20 | [`std/db/std-dataframe-library.md`](../std/db/std-dataframe-library.md) |

### E8600-E8899 file formats, serialization, archives

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `JsonError` | `E8600..E8619` | absolute | 20 | `E8600`..`E8619` | 20 | [`std/file/std-file-json-jsonl-library.md`](../std/file/std-file-json-jsonl-library.md) |
| `CsvErrorKind` | `E8620..E8639` | absolute | 20 | `E8620`..`E8639` | 20 | [`std/file/std-file-csv-tsv-library.md`](../std/file/std-file-csv-tsv-library.md) |
| `XmlHtmlError` | `E8640..E8659` | absolute | 20 | `E8640`..`E8659` | 20 | [`std/file/std-file-xml-html-library.md`](../std/file/std-file-xml-html-library.md) |
| `ConfigFormatError` | `E8660..E8679` | absolute | 20 | `E8660`..`E8679` | 20 | [`std/file/std-file-yaml-toml-ini-library.md`](../std/file/std-file-yaml-toml-ini-library.md) |
| `TextMarkdownError` | `E8680..E8699` | absolute | 15 | `E8680`..`E8694` | 20 | [`std/file/std-file-text-markdown-library.md`](../std/file/std-file-text-markdown-library.md) |
| `ParquetArrowError` | `E8700..E8719` | absolute | 20 | `E8700`..`E8719` | 20 | [`std/file/std-file-parquet-arrow-library.md`](../std/file/std-file-parquet-arrow-library.md) |
| `BinaryStoreError` | `E8720..E8739` | absolute | 20 | `E8720`..`E8739` | 20 | [`std/file/std-file-sqlite-hdf5-binary-library.md`](../std/file/std-file-sqlite-hdf5-binary-library.md) |
| `ArchiveError` | `E8740..E8759` | absolute | 20 | `E8740`..`E8759` | 20 | [`std/file/std-file-archive-bundle-library.md`](../std/file/std-file-archive-bundle-library.md) |
| `ExcelError` | `E8760..E8779` | absolute | 20 | `E8760`..`E8779` | 20 | [`std/file/std-file-excel-library.md`](../std/file/std-file-excel-library.md) |
| `DocumentFormatError` | `E8780..E8799` | absolute | 20 | `E8780`..`E8799` | 20 | [`std/file/std-file-pdf-docx-library.md`](../std/file/std-file-pdf-docx-library.md) |
| `MediaError` | `E8800..E8819` | absolute | 20 | `E8800`..`E8819` | 20 | [`std/file/std-file-media-formats-library.md`](../std/file/std-file-media-formats-library.md) |
| `SerializeErrorKind` | `E8820..E8859` | absolute | 30 | `E8821`..`E8850` | 40 | [`std/core/std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) |
| `CompressError` | `E8860..E8869` | absolute | 10 | `E8860`..`E8869` | 10 | [`std/core/std-compress-library.md`](../std/core/std-compress-library.md) |
| `MdlError` | `E8870..E8889` | absolute | 20 | `E8870`..`E8889` | 20 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `ExternalStoreError` | `E8890..E8899` | absolute | 10 | `E8890`..`E8899` | 10 | [`std/file/std-file-external-store-formats-library.md`](../std/file/std-file-external-store-formats-library.md) |

### E9000-E9199 tensor engine

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `TensorEngineError` | `E9010..E9059` | absolute | 16 | `E9010`..`E9025` | 50 | [`engines/tensor-engine.md`](../engines/tensor-engine.md) |
| `ContainerAlgebraError` | `E9110..E9199` | absolute | 12 | `E9110`..`E9121` | 90 | [`conventions/containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md) |

### E9200-E9499 toolchain engines

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `TestError` | `E9202..E9219` | absolute | 15 | `E9202`..`E9216` | 18 | [`engines/testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) |
| `CompileError` | `E9220..E9229` | absolute | 10 | `E9220`..`E9229` | 10 | [`engines/compilation-engine.md`](../engines/compilation-engine.md) |
| `CliToolError` | `E9230..E9269` | absolute, `overflow: E1-923000000..E1-923000019` | 60 | `E9230`..`E1-923000019` | 40 + 20 | [`cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) |
| `FlowchartError` | `E9270..E9289` | absolute, `overflow: E1-927000000..E1-927000039` | 37 | `E9270`..`E1-927000016` | 20 + 40 | [`engines/flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) |
| `RegexEngineError` | `E9290..E9299` | absolute, `overflow: E1-929000000..E1-929000019` | 28 | `E9290`..`E1-929000017` | 10 + 20 | [`engines/regex-parser-engine.md`](../engines/regex-parser-engine.md) |
| `DebugError` | `E9400..E9439` | absolute | 19 | `E9400`..`E9418` | 40 | [`engines/debug-engine.md`](../engines/debug-engine.md) |
| `ExecEngineError` | `E9440..E9459` | absolute | 18 | `E9440`..`E9457` | 20 | [`engines/execution-engine.md`](../engines/execution-engine.md) |
| `InterpError` | `E9460..E9499` | absolute | 18 | `E9460`..`E9477` | 40 | [`engines/interpreter-engine.md`](../engines/interpreter-engine.md) |

### E9500-E9599 accelerator gates, ML preprocessing/dispatch/cluster overflow

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `DispError` | `E9510..E9539` | absolute | 30 | `E9510`..`E9539` | 30 | [`std/graphics-flow/std-disp-library.md`](../std/graphics-flow/std-disp-library.md) |
| `PreprocError` | `E9540..E9569` | absolute | 25 | `E9540`..`E9564` | 30 | [`std/ml-dl/std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) |
| `ClusterManifoldError` | `E9570..E9599` | absolute | 22 | `E9570`..`E9591` | 30 | [`std/ml-dl/std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) |

### E9600-E9699 ML/DL runtime

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `MlError` | `E9600..E9619` | absolute | 20 | `E9600`..`E9619` | 20 | [`std/ml-dl/std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) |
| `TreeEnsembleError` | `E9620..E9639` | absolute | 20 | `E9620`..`E9639` | 20 | [`std/ml-dl/std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) |
| `QuantError` | `E9640..E9659` | absolute | 20 | `E9640`..`E9659` | 20 | [`std/ml-dl/std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) |
| `MlEvalError` | `E9660..E9669` | absolute | 10 | `E9660`..`E9669` | 10 | [`std/ml-dl/std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) |
| `FlowchartLibError` | `E9670..E9689` | absolute, `overflow: E1-967000000..E1-967000039` | 28 | `E9670`..`E1-967000007` | 20 + 40 | [`std/core/std-flowchart-library.md`](../std/core/std-flowchart-library.md) |
| `LinearNeighborsError` | `E9690..E9699` | absolute | 10 | `E9690`..`E9699` | 10 | [`std/ml-dl/std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) |

> `FlowchartError` and `FlowchartLibError` are full classic bands and use the overflow rule of Section 8.5.6: `FlowchartError` `E9270..E9289` + `overflow: E1-927000000..E1-927000039` (17 overflow variants: the four former PENDING R3-FLW-02 members, the code-node variants and the self-cloning variants), `FlowchartLibError` `E9670..E9689` + `overflow: E1-967000000..E1-967000039` (8 overflow variants incl. `ERR_FCL_CHECKPOINT_MISMATCH`, former PENDING R3-FLW-04); both enums are `u64`-backed.

> `FlowchartLibError` (`E9670..E9689`) is the error enum of the `std/core` flowchart library (`$std::flowchart`, [`std/core/std-flowchart-library.md`](../std/core/std-flowchart-library.md)); the library moved from `std/graphics-flow` to the core package set, but the band stays in this ML/DL runtime slice until the owner decides on a core-std overflow slot (pending decision R3-FLW-00).

### E9700-E9899 network / process / security engines

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `ProcError` | `E9710..E9739` | absolute | 17 | `E9710`..`E9726` | 30 | [`engines/process-and-hardware-control.md`](../engines/process-and-hardware-control.md) |
| `DistError` | `E9740..E9769` | absolute | 30 | `E9740`..`E9769` | 30 | [`engines/networking-and-distributed.md`](../engines/networking-and-distributed.md) |
| `NetEngineError` | `E9800..E9849` | absolute | 21 | `E9800`..`E9820` | 50 | [`engines/network-engine.md`](../engines/network-engine.md) |
| `SecurityEngineError` | `E9860..E9879` | absolute | 16 | `E9860`..`E9875` | 20 | [`engines/security-and-cryptography.md`](../engines/security-and-cryptography.md) |
| `TranslateError` | `E9880..E9899` | absolute | 18 | `E9880`..`E9897` | 20 | [`engines/translational-engine.md`](../engines/translational-engine.md) |

### E10000-E11999 systems, backend, devtools, non-std

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `ProcessError` | `E10101..E10130` | absolute | 3 | `E10101`..`E10104` | 30 | [`conventions/error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) |
| `ProcessError` | `E10101..E10130` | absolute | 30 | `E10101`..`E10130` | 30 | [`std/systems/std-process-library.md`](../std/systems/std-process-library.md) |
| `KernelError` | `E10200..E10229` | absolute | 30 | `E10200`..`E10229` | 30 | [`std/systems/std-kernel-library.md`](../std/systems/std-kernel-library.md) |
| `DriverError` | `E10230..E10259` | absolute | 30 | `E10230`..`E10259` | 30 | [`std/systems/std-driver-library.md`](../std/systems/std-driver-library.md) |
| `FirmwareError` | `E10260..E10279` | absolute | 20 | `E10260`..`E10279` | 20 | [`std/systems/std-firmware-library.md`](../std/systems/std-firmware-library.md) |
| `BusError` | `E10280..E10329` | absolute | 34 | `E10280`..`E10313` | 50 | [`std/systems/std-bus-library.md`](../std/systems/std-bus-library.md) |
| `DaemonError` | `E10330..E10359` | absolute | 30 | `E10330`..`E10359` | 30 | [`std/systems/std-daemon-library.md`](../std/systems/std-daemon-library.md) |
| `EngineError` | `E10360..E10379` | absolute | 20 | `E10360`..`E10379` | 20 | [`std/systems/std-engine-library.md`](../std/systems/std-engine-library.md) |
| `BackendError` | `E10380..E10409` | absolute | 30 | `E10380`..`E10409` | 30 | [`std/backend/std-backend-library.md`](../std/backend/std-backend-library.md) |
| `ApiError` | `E10410..E10429` | absolute | 20 | `E10410`..`E10429` | 20 | [`std/backend/std-backend-api-library.md`](../std/backend/std-backend-api-library.md) |
| `OrmAuthError` | `E10430..E10459` | absolute | 30 | `E10430`..`E10459` | 30 | [`std/backend/std-backend-orm-auth-library.md`](../std/backend/std-backend-orm-auth-library.md) |
| `WorkersError` | `E10460..E10479` | absolute | 20 | `E10460`..`E10479` | 20 | [`std/backend/std-backend-workers-library.md`](../std/backend/std-backend-workers-library.md) |
| `FullstackError` | `E10480..E10499` | absolute | 15 | `E10480`..`E10494` | 20 | [`std/backend/std-backend-fullstack-library.md`](../std/backend/std-backend-fullstack-library.md) |
| `DesktopError` | `E10500..E10519` | absolute | 20 | `E10500`..`E10519` | 20 | [`std/backend/std-backend-desktop-library.md`](../std/backend/std-backend-desktop-library.md) |
| `DevtoolsError` | `E10520..E10539` | absolute | 20 | `E10520`..`E10539` | 20 | [`std/devtools/std-devtools-library.md`](../std/devtools/std-devtools-library.md) |
| `CliError` | `E10540..E10559` | absolute | 20 | `E10540`..`E10559` | 20 | [`std/devtools/std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) |
| `SysdevError` | `E10560..E10579` | absolute | 20 | `E10560`..`E10579` | 20 | [`std/devtools/std-devtools-sysdev-library.md`](../std/devtools/std-devtools-sysdev-library.md) |
| `DevtoolsFirmwareError` | `E10580..E10599` | absolute | 20 | `E10580`..`E10599` | 20 | [`std/devtools/std-devtools-firmware-library.md`](../std/devtools/std-devtools-firmware-library.md) |
| `DevtoolsGuiError` | `E10600..E10619` | absolute | 20 | `E10600`..`E10619` | 20 | [`std/devtools/std-devtools-gui-library.md`](../std/devtools/std-devtools-gui-library.md) |
| `TuiError` | `E10620..E10639` | absolute | 15 | `E10620`..`E10634` | 20 | [`std/devtools/std-devtools-tui-library.md`](../std/devtools/std-devtools-tui-library.md) |
| `WebuiError` | `E10640..E10659` | absolute | 20 | `E10640`..`E10659` | 20 | [`std/devtools/std-devtools-webui-library.md`](../std/devtools/std-devtools-webui-library.md) |
| `EdgeError` | `E10660..E10679` | absolute | 20 | `E10660`..`E10679` | 20 | [`non-std/net/lib-net-edge-library.md`](../non-std/net/lib-net-edge-library.md) |
| `NatError` | `E10680..E10699` | absolute | 20 | `E10680`..`E10699` | 20 | [`non-std/net/lib-net-nat-library.md`](../non-std/net/lib-net-nat-library.md) |
| `ClusterError` | `E10700..E10719` | absolute | 20 | `E10700`..`E10719` | 20 | [`non-std/sys/lib-sys-cluster-library.md`](../non-std/sys/lib-sys-cluster-library.md) |
| `SysIpcError` | `E10720..E10739` | absolute | 20 | `E10720`..`E10739` | 20 | [`non-std/sys/lib-sys-ipc-library.md`](../non-std/sys/lib-sys-ipc-library.md) |
| `MqError` | `E10740..E10759` | absolute | 20 | `E10740`..`E10759` | 20 | [`non-std/sys/lib-sys-mq-streaming-library.md`](../non-std/sys/lib-sys-mq-streaming-library.md) |
| `SysSecError` | `E10760..E10779` | absolute | 20 | `E10760`..`E10779` | 20 | [`non-std/sys/lib-sys-observability-security-library.md`](../non-std/sys/lib-sys-observability-security-library.md) |
| `SysProcError` | `E10780..E10799` | absolute | 20 | `E10780`..`E10799` | 20 | [`non-std/sys/lib-sys-proc-sandbox-library.md`](../non-std/sys/lib-sys-proc-sandbox-library.md) |
| `SysStoreError` | `E10800..E10819` | absolute | 20 | `E10800`..`E10819` | 20 | [`non-std/sys/lib-sys-storage-distrib-library.md`](../non-std/sys/lib-sys-storage-distrib-library.md) |
| `HypervisorError` | `E10820..E10839` | absolute | 20 | `E10820`..`E10839` | 20 | [`non-std/virt/lib-virt-hypervisor-library.md`](../non-std/virt/lib-virt-hypervisor-library.md) |
| `ContainerError` | `E10840..E10859` | absolute | 20 | `E10840`..`E10859` | 20 | [`non-std/virt/lib-virt-container-library.md`](../non-std/virt/lib-virt-container-library.md) |
| `CgroupError` | `E10860..E10879` | absolute | 20 | `E10860`..`E10879` | 20 | [`non-std/virt/lib-virt-cgroup-library.md`](../non-std/virt/lib-virt-cgroup-library.md) |
| `EnclaveError` | `E10880..E10899` | absolute | 20 | `E10880`..`E10899` | 20 | [`non-std/virt/lib-virt-enclave-library.md`](../non-std/virt/lib-virt-enclave-library.md) |
| `VirtMemoryError` | `E10900..E10919` | absolute | 20 | `E10900`..`E10919` | 20 | [`non-std/virt/lib-virt-memory-library.md`](../non-std/virt/lib-virt-memory-library.md) |
| `VirtSandboxError` | `E10920..E10939` | absolute | 20 | `E10920`..`E10939` | 20 | [`non-std/virt/lib-virt-sandbox-library.md`](../non-std/virt/lib-virt-sandbox-library.md) |
| `VirtioError` | `E10940..E10959` | absolute | 20 | `E10940`..`E10959` | 20 | [`non-std/virt/lib-virt-virtio-library.md`](../non-std/virt/lib-virt-virtio-library.md) |
| `VirtWasmError` | `E10960..E10979` | absolute | 20 | `E10960`..`E10979` | 20 | [`non-std/virt/lib-virt-wasm-library.md`](../non-std/virt/lib-virt-wasm-library.md) |
| `SimdError` | `E10980..E10999` | absolute | 16 | `E10980`..`E10995` | 20 | [`std/systems/std-simd-library.md`](../std/systems/std-simd-library.md) |
| `ProfilerError` | `E11000..E11005` | absolute | 6 | `E11000`..`E11005` | 6 | [`std/core/std-profiler-library.md`](../std/core/std-profiler-library.md) |
| `GraphicsError` | `E11040..E11059` | absolute | 19 | `E11040`..`E11058` | 20 | [`std/graphics-flow/std-graphics-library.md`](../std/graphics-flow/std-graphics-library.md) |
| `supervisor_sync_error` | `E11060..E11079` | absolute | 20 | `E11060`..`E11079` | 20 | [`std/systems/std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) |

### E12000-E12999 math, numerics, science

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `MathError` | `E12000..E12019` | absolute | 3 | `E12000`..`E12008` | 20 | [`conventions/error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) |
| `MathError` | `E12000..E12019` | absolute | 15 | `E12000`..`E12014` | 20 | [`std/math/std-math-library.md`](../std/math/std-math-library.md) |
| `AdvMathError` | `E12020..E12039` | absolute | 14 | `E12020`..`E12033` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `NumericsError` | `E12040..E12059` | absolute | 13 | `E12040`..`E12052` | 20 | [`std/math/std-numerics-library.md`](../std/math/std-numerics-library.md) |
| `CalculusError` | `E12060..E12079` | absolute | 15 | `E12060`..`E12074` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `CombinatoricsProbError` | `E12080..E12099` | absolute | 16 | `E12080`..`E12095` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `DiffEqError` | `E12100..E12119` | absolute | 16 | `E12100`..`E12115` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `QhullError` | `E12120..E12139` | absolute | 7 | `E12120`..`E12126` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `GeometryFieldError` | `E12140..E12159` | absolute | 10 | `E12140`..`E12149` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `OdrError` | `E12160..E12179` | absolute | 6 | `E12160`..`E12165` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `RootsOptimizeError` | `E12180..E12199` | absolute | 14 | `E12180`..`E12193` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `SeriesApproxError` | `E12200..E12219` | absolute | 15 | `E12200`..`E12214` | 20 | [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) |
| `ControlDomainError` | `E12220..E12239` | absolute | 18 | `E12220`..`E12237` | 20 | [`std/math/std-control-library.md`](../std/math/std-control-library.md) |
| `DecompositionError` | `E12240..E12259` | absolute | 14 | `E12240`..`E12253` | 20 | [`std/math/std-linalg-decompositions-solvers-library.md`](../std/math/std-linalg-decompositions-solvers-library.md) |
| `LinAlgErrorKind` | `E12260..E12279` | absolute | 18 | `E12260`..`E12277` | 20 | [`std/math/std-linalg-decompositions-solvers-library.md`](../std/math/std-linalg-decompositions-solvers-library.md) |
| `PolyDomainError` | `E12280..E12299` | absolute | 8 | `E12280`..`E12287` | 20 | [`std/math/std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md) |
| `PolyAlgebraError` | `E12300..E12319` | absolute | 12 | `E12300`..`E12311` | 20 | [`std/math/std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md) |
| `TensorAlgebraError` | `E12320..E12339` | absolute | 16 | `E12320`..`E12335` | 20 | [`std/math/std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md) |
| `LinalgMatrixError` | `E12340..E12359` | absolute | 12 | `E12340`..`E12351` | 20 | [`std/math/std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md) |
| `LinalgPackageError` | `E12360..E12379` | absolute | 20 | `E12360`..`E12379` | 20 | [`std/math/std-matrix-tensor-library.md`](../std/math/std-matrix-tensor-library.md) |
| `SignalsError` | `E12380..E12399` | absolute | 17 | `E12380`..`E12396` | 20 | [`std/math/std-signals-library.md`](../std/math/std-signals-library.md) |
| `TransformError` | `E12400..E12419` | absolute | 16 | `E12400`..`E12415` | 20 | [`std/math/std-transforms-library.md`](../std/math/std-transforms-library.md) |
| `ScienceSimError` | `E12420..E12439` | absolute | 16 | `E12420`..`E12435` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |
| `PowerSystemsError` | `E12440..E12459` | absolute | 15 | `E12440`..`E12454` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |
| `ElectrodynamicsError` | `E12460..E12479` | absolute | 14 | `E12460`..`E12473` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |
| `MechanicsError` | `E12480..E12499` | absolute | 11 | `E12480`..`E12490` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |
| `OpticsError` | `E12500..E12519` | absolute | 16 | `E12500`..`E12515` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |
| `QuantumPhysicsError` | `E12520..E12539` | absolute | 17 | `E12520`..`E12536` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |
| `ThermodynamicsError` | `E12540..E12559` | absolute | 14 | `E12540`..`E12553` | 20 | [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) |

### E13000-E13999 core std

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `Errc` | `E13000..E13199` | offset | 88 | `E13000`..`E13133` | 200 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `ChannelError` | `E13200..E13219` | absolute | 5 | `E13201`..`E13205` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `ScanErrorKind` | `E13220..E13239` | absolute | 5 | `E13220`..`E13224` | 20 | [`std/core/std-io-library.md`](../std/core/std-io-library.md) |
| `CastErrorKind` | `E13240..E13259` | absolute | 9 | `E13241`..`E13249` | 20 | [`std/core/std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) |
| `CollectionError` | `E13260..E13279` | absolute | 8 | `E13260`..`E13267` | 20 | [`conventions/collections-and-data-structures.md`](collections-and-data-structures.md) |
| `StdCollectionError` | `E13280..E13299` | absolute | 8 | `E13280`..`E13287` | 20 | [`std/core/std-data-structures-library.md`](../std/core/std-data-structures-library.md) |
| `IterError` | `E13300..E13319` | absolute | 11 | `E13300`..`E13310` | 20 | [`std/core/std-algorithms-library.md`](../std/core/std-algorithms-library.md) |
| `StrError` | `E13320..E13349` | absolute | 12 | `E13321`..`E13332` | 30 | [`std/core/std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) |
| `MemOpErrorKind` | `E13350..E13364` | absolute | 15 | `E13350`..`E13364` | 15 | [`std/core/std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) |
| `ExceptionError` | `E13365..E13370` | absolute | 6 | `E13365`..`E13370` | 6 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `CollectionInterfaceError` | `E13371..E13376` | absolute | 6 | `E13371`..`E13376` | 6 | [`std/core/std-data-structures-library.md`](../std/core/std-data-structures-library.md) |
| `RttiError` | `E13377..E13378` | absolute | 2 | `E13377`..`E13378` | 2 | [`std/core/std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) |
| `AlgoError` | `E13380..E13399` | absolute | 15 | `E13380`..`E13394` | 20 | [`std/core/std-algorithms-library.md`](../std/core/std-algorithms-library.md) |
| `SyncError` | `E13900..E13919` | absolute | 19 | `E13900`..`E13918` | 20 | [`std/core/std-sync-library.md`](../std/core/std-sync-library.md) |
| `TimeError` | `E13920..E13939` | absolute | 19 | `E13920`..`E13938` | 20 | [`std/core/std-time-library.md`](../std/core/std-time-library.md) |
| `FsErrorKind` | `E13940..E13959` | absolute | 20 | `E13940`..`E13959` | 20 | [`std/core/std-fs-library.md`](../std/core/std-fs-library.md) |
| `MemError` | `E13960..E13979` | absolute | 12 | `E13960`..`E13971` | 20 | [`std/core/std-mem-library.md`](../std/core/std-mem-library.md) |
| `RoutinesError` | `E13980..E13999` | absolute | 17 | `E13980`..`E13996` | 20 | [`std/core/std-routines-library.md`](../std/core/std-routines-library.md) |

### E14000-E14999 core-std overflow

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `EncodingErrorKind` | `E14000..E14019` | absolute | 14 | `E14000`..`E14013` | 20 | [`std/core/std-encoding-library.md`](../std/core/std-encoding-library.md) |
| `FunctoolsError` | `E14020..E14039` | absolute | 19 | `E14020`..`E14038` | 20 | [`std/core/std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) |
| `TypingError` | `E14040..E14059` | absolute | 10 | `E14040`..`E14049` | 20 | [`std/core/std-future-typing-annotations-library.md`](../std/core/std-future-typing-annotations-library.md) |
| `DecoratorError` | `E14060..E14079` | absolute | 6 | `E14060`..`E14065` | 20 | [`std/core/std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) |
| `ContainerUsageError` | `E14080..E14099` | absolute | 7 | `E14080`..`E14086` | 20 | [`std/core/std-data-structures-library.md`](../std/core/std-data-structures-library.md) |
| `UtilError` | `E14100..E14119` | absolute | 10 | `E14100`..`E14109` | 20 | [`std/core/std-utilities-library.md`](../std/core/std-utilities-library.md) |
| `ErrorsLibError` | `E14120..E14139` | absolute | 13 | `E14120`..`E14132` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `ResilienceError` | `E14140..E14159` | absolute | 10 | `E14140`..`E14149` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `JoinError` | `E14160..E14179` | absolute | 3 | `E14160`..`E14162` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `RegexError` | `E14200..E14219` | absolute | 20 | `E14200`..`E14219` | 20 | [`std/core/std-regex-library.md`](../std/core/std-regex-library.md) |
| `StreamError` | `E14220..E14239` | absolute | 10 | `E14220`..`E14229` | 20 | [`std/core/std-streams-library.md`](../std/core/std-streams-library.md) |
| `HashError` | `E14240..E14259` | absolute | 8 | `E14240`..`E14247` | 20 | [`std/core/std-hash-library.md`](../std/core/std-hash-library.md) |
| `ConcError` | `E14400..E14419` | absolute | 20 | `E14400`..`E14419` | 20 | [`std/core/std-concurrency-library.md`](../std/core/std-concurrency-library.md) |
| `ClibErrorKind` | `E14420..E14439` | absolute | 20 | `E14420`..`E14439` | 20 | [`std/core/std-clib-library.md`](../std/core/std-clib-library.md) |
| `HooksError` | `E14460..E14479` | absolute | 16 | `E14460`..`E14475` | 20 | [`std/core/std-hooks-library.md`](../std/core/std-hooks-library.md) |
| `MemResError` | `E14480..E14499` | absolute | 16 | `E14480`..`E14495` | 20 | [`std/core/std-memory-resources-library.md`](../std/core/std-memory-resources-library.md) |
| `LintError` | `E14500..E14529` | absolute | 18 | `E14500`..`E14517` | 30 | [`std/core/std-lint-and-analysis-library.md`](../std/core/std-lint-and-analysis-library.md) |
| `ProfInspectError` | `E14530..E14549` | absolute | 13 | `E14530`..`E14542` | 20 | [`std/core/std-profiling-and-inspection-library.md`](../std/core/std-profiling-and-inspection-library.md) |
| `TestingLibError` | `E14550..E14569` | absolute | 18 | `E14550`..`E14567` | 20 | [`std/core/std-testing-library.md`](../std/core/std-testing-library.md) |
| `DebugLibError` | `E14570..E14589` | absolute | 18 | `E14570`..`E14587` | 20 | [`std/core/std-debug-library.md`](../std/core/std-debug-library.md) |
| `HighlightError` | `E14590..E14609` | absolute | 14 | `E14590`..`E14603` | 20 | [`std/core/std-syntax-highlighting-library.md`](../std/core/std-syntax-highlighting-library.md) |

### E60000-E60999 documentation examples

| Enum | `@error_band` | Mode | Variants | First..last code | Width | Doc |
| :-- | :-- | :-- | --: | :-- | --: | :-- |
| `FileError` | `E60000..E60019` | absolute | 3 | `E60001`..`E60003` | 20 | [`conventions/error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) |
| `ConfigError` | `E60020..E60039` | absolute | 3 | `E60021`..`E60023` | 20 | [`conventions/error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) |
| `TransportError` | `E60040..E60059` | absolute | 3 | `E60040`..`E60042` | 20 | [`conventions/datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) |
| `StorageErrorKind` | `E60060..E60079` | absolute | 3 | `E60061`..`E60063` | 20 | [`conventions/datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) |
| `AuthError` | `E60080..E60099` | absolute | 4 | `E60080`..`E60083` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |
| `LoadError` | `E60100..E60119` | absolute | 3 | `E60100`..`E60102` | 20 | [`conventions/error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) |
| `PoolError` | `E60120..E60139` | absolute | 2 | `E60120`..`E60121` | 20 | [`conventions/oop-and-meta-programming.md`](oop-and-meta-programming.md) |
| `ConfigLoadError` | `E60500..E60519` | absolute | 3 | `E60500`..`E60502` | 20 | [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) |

## 8.13 Exempt Classification Enums (No `@error_band`)

Owner decision R3: enums that are **not errors but classifications** — protocol status numbers, ISA vectors, exit codes, modes, policies, states, severities, wire statuses — are **exempt** from `@error_band`. They own no registry code, need no slot, and the provisional range `E13400`–`E13899` of the earlier registry (with `discr: "external"`) is released (Section 8.2, row `E13000`–`E13999`). The exemption is not an annotation (the owner introduced none): it is a property of the enum.

**Rule.** An `$enum` needs `@error_band` exactly when it is an *error enum* in the sense of Section 8.5.2 (i)/(ii): it is used as `E` of `Result[T, E]` / `Err(...)`, or it implements the `$std::errors` `Error` trait. Everything else is exempt. A classification enum that is later used as the error type of a `Result` stops being exempt at that moment (`E1100`) and takes a slot like any other error enum; a diagnostic classification value that merely *reports* an error kind (`DiagnosticSeverity`, `FaultCategory`) never does.

**How tools tell the difference.** The compiler decides by (i)/(ii). The documentation validator (`check_codes.py`) finds candidates by the name/variant heuristic of Section 8.5.2 (iii) (name ending `Error`, `Err`, `Errc`, `Fault`, `Diagnostic`, `Exception`, `ErrorKind`, or a variant named `ERR_*` / `Err<Reason>`) and then drops the enums of the **exemption list below** (matched by enum name); an enum on this list needs no band and a band on it is flagged (the leftover `discr: "external"` annotations have been removed from all documents). A new classification enum whose name or variants trip the heuristic is added to this table in the same change (name, file, reason); one whose name does not trip it needs nothing. The umbrella enums `*Failure` (Section 8.12) follow the same "no band" rule for a different reason.

**`ReplyStatus` removed.** The example enum `ReplyStatus` of [`imports-and-exports.md`](imports-and-exports.md) (a duplicate of `HttpStatus`: `200/404/500`) is deleted; the example reuses the standard `HttpStatus` of [`containers-and-constants.md`](containers-and-constants.md), imported from the standard library (the importing document names it the way it names any other std type) and every use of `ReplyStatus::Ok / NotFound / ServerError` becomes `HttpStatus::Ok / NotFound / ServerError` (variant names as declared in `HttpStatus`). The exemption list therefore has **20** enums.

| File | Enum | Variants | Why exempt (classification, not an error type) |
| :-- | :-- | --: | :-- |
| [`conventions/containers-and-constants.md`](containers-and-constants.md) | `HttpStatus` | 3 | protocol status numbers (200/404/500) |
| [`non-std/sys/lib-sys-observability-security-library.md`](../non-std/sys/lib-sys-observability-security-library.md) | `FaultCategory` | 4 | error classification (retry policy), not an error type |
| [`std/backend/std-backend-api-library.md`](../std/backend/std-backend-api-library.md) | `GrpcStatusCode` | 17 | protocol status numbers |
| [`std/core/std-encoding-library.md`](../std/core/std-encoding-library.md) | `CodecErrorPolicy` | 5 | codec error-handling policy (Strict/Ignore/Replace) |
| [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) | `DiagnosticSeverity` | 6 | severity level, not an error |
| [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) | `BacktraceStatus` | 4 | backtrace capture status |
| [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) | `Result` | 2 | generic Result[T,E] |
| [`std/core/std-errors-library.md`](../std/core/std-errors-library.md) | `SignalKind` | 10 | POSIX signal numbers |
| [`std/crypto/std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) | `ReasonFlags` | 10 | X.509 CRL revocation reason flags |
| [`std/crypto/std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) | `OCSPResponseStatus` | 6 | OCSP wire status |
| [`std/devtools/std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) | `ExitCode` | 20 | process exit codes (sysexits) |
| [`std/file/std-file-excel-library.md`](../std/file/std-file-excel-library.md) | `CellErrorKind` | 14 | spreadsheet cell error VALUES (#DIV/0!) |
| [`std/math/std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `ConvergenceStatus` | 10 | solver status incl. failure variants |
| [`std/math/std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md) | `SparseWarning` | 2 | warning enum holding a NegativeCycleError variant (diagnostic) |
| [`std/math/std-matrix-tensor-library.md`](../std/math/std-matrix-tensor-library.md) | `ErrMode` | 6 | error-handling MODE (Ignore/Warn/Raise), not an error type |
| [`std/science/std-physics-library.md`](../std/science/std-physics-library.md) | `FaultType` | 4 | power-system fault physics (balanced 3-phase, SLG...), not an error |
| [`std/systems/std-bus-library.md`](../std/systems/std-bus-library.md) | `CanErrorState` | 3 | CAN controller state machine (ErrorActive/Passive/BusOff) |
| [`std/systems/std-engine-library.md`](../std/systems/std-engine-library.md) | `TrapKind` | 6 | VM trap taxonomy (VM-internal) |
| [`std/systems/std-interrupts-library.md`](../std/systems/std-interrupts-library.md) | `X86Vector` | 31 | CPU vector numbers (0..255) with ERR-ish names; hardware ABI, not registry codes |
| [`std/systems/std-interrupts-library.md`](../std/systems/std-interrupts-library.md) | `RiscVExceptionCause` | 16 | ISA exception-cause numbers (hardware ABI) |

**Decided 2026-11-13 (R3-REG-06).** An enum is exempt by rule (not used as `E` of a `Result`, no `Error` trait) plus an explicit list for the validator's heuristic false positives; `SparseWarning` and `ConvergenceStatus` remain exempt.

## 8.14 Registry Governance, Lifecycle and Tooling

1. **Allocation**: a new variant takes the next free code inside its enum's band (absolute mode); a new enum takes the next free slot of its block (Section 8.3 "First free"); a *full* band takes its overflow band in namespace `1` (Section 8.5.6, no registry request); a new block needs a registry-owner decision. Allocation requests are PRs against this section **and** the enum's own document; the validator `python3 .dmp/.oth/round2/tools/check_codes.py` fails when a code lies outside its band, is reused with a different meaning, or an error `$enum` lacks `@error_band` (`E1100`).
2. **Lifecycle states** of a code: `assigned` -> `deprecated` (still emitted, `@deprecated(since, note)` on the variant; the long text says what replaces it) -> `retired` (never emitted; number stays reserved forever with the comment `# retired`, Section 8.1). Codes are never renumbered or recycled, even across `$edition` boundaries.
3. **Stability promise**: the *code* of a diagnostic and the semantic of its primary span are stable within an `$edition`; message wording and secondary labels may change in any release; suggestions may be added or tightened. Tests and tooling must key on `error_id`, never on message text.
4. **Long descriptions**: every code in Sections 3.2 and 8.2-8.13 has a long description reachable by `vetrac explain <code>` (offline; embedded from the registry), containing: cause, minimal erroneous example, minimal corrected example, and links to the owning document. The `doc_url` of Section 3.7 is derived from the same record.
5. **Severity is a property of the use site, not of the code**: a code may be emitted as `warning` (lint) or `error` depending on lint level; the registry stores the *default* level for lint-style codes.
6. **Machine consumption**: `vetrac print diagnostic-codes --format=json` dumps the whole registry (`code`, `symbol`, `band`, `owner`, `default_level`, `status`, `since`); IDEs, SARIF consumers, and CI baselines use it. A baseline file (`vetra lint --baseline lint-baseline.json`) records accepted diagnostics by `(code, file, normalized-span-hash)` so legacy code can adopt `deny` incrementally (clang-tidy `--warnings-as-errors` + suppression-file, rustc `--cap-lints` + per-crate allow parity).
7. **Collision rule across prefixes** (Section 8.9): `ERR_<PFX>_NNN` ordinal ids are unique per prefix and defined in exactly one document; numeric `E####` codes are unique globally. A third-party package's band (compact `E20000..E59999` or extended `E<ns>-`, `ns >= 4`) is granted by the registrar; the manifest key that carries it is `error_band` (`$error_band`) in `registrar.pkg.yml` ([`modules-and-package-manager.md`](modules-and-package-manager.md) Section 1.2.7) and `vetra pkg publish` rejects a package whose enums use codes outside its granted band (`E1105`, `ERR_PKG_022`). Uniqueness is over the `u64` value, so `E20100` and `E0-20100` are one code.
8. **Test obligations** for any change to this registry: (a) band arithmetic test (every `@error_band` in `docs/` parses in classic and `E<ns>-<num>` spelling, `lo <= hi` as `u64`, same namespace at both ends, no overlap except documented shared bands, `overflow:` bands equal the mirror of Section 8.5.6, exempt enums of Section 8.13 carry no band); (b) `error_id == "E" + zero-padded(code)` for every struct-style legacy error; (c) golden `explain` text exists for each code; (d) the table of Section 8.12 equals the set of `@error_band` declarations found by the validator.
9. **The binary registry** (Section 8.16): `platform/vre/registry/err.vrg` is the source of truth for Vetra tools; it is regenerated from the source tree by `tools/build_registry.sh` and checked by `tools/error_registry_check.sh` (part of `lint_names.sh` and `check_layout.sh`). A new module registers a band before it uses numbers (procedure and format: [`10-error-registry-vrg-format.md`](../platform/vre/10-error-registry-vrg-format.md)).

## 8.15 `CliToolError` Allocation Table (`E9230`–`E9269` + overflow)

Owner decision R3: the command-line tags `ERR_CLI_*` of `docs/cli/*.md` become one numeric `$enum`, `CliToolError`, in the slice `E9230..E9269` of the toolchain block (Section 8.3). The three CLI documents define **60 distinct conditions** — `ERR_CLI_001`..`018` (build/make), `019`..`032` (checkpoint/TTD), `033`..`048` (run/exec/debug flags, debug document) and a second `033`..`044` (project/package commands, architecture document, same ordinals, different meanings) — more than the 40 codes of the slice. The first 40 take `E9230..E9269` in the order *makefile document, debug document*; the other 20 take the first 20 codes of the **overflow band** `E1-923000000..E1-923000019` of Section 8.5.6 (the mirror of `lo = 9230`). The legacy ordinals stay documented aliases of the variants; because the two documents reuse `033`..`044`, the variant name is authoritative and the ordinal is qualified by its document in the *Legacy tag* column. `ERR_MK_*` and `ERR_BOOT_*` stay symbolic names (Section 8.9); `CliError` (`E10540..E10559`) stays the library-level enum of `$std::devtools::cli`.

The enum itself (all 60 variants with their explicit codes) is declared once, in [`cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 6.4, as `@error_band("E9230..E9269", overflow: "E1-923000000..E1-923000019") $enum: CliToolError : u64`; the table below is the registry's copy of that numbering and `check_codes.py` compares both.

| Code | Variant | Legacy tag | Source doc | Condition | Exit |
| :-- | :-- | :-- | :-- | :-- | :-: |
| `E9230` | `ERR_CLI_BAD_FLAG` | `ERR_CLI_001` | makefile | Invalid, repeated or unknown CLI flag; bad flag value | 2 |
| `E9231` | `ERR_CLI_UNKNOWN_COMMAND` | `ERR_CLI_002` | makefile | Unknown command or subcommand | 2 |
| `E9232` | `ERR_CLI_MANIFEST_INVALID` | `ERR_CLI_003` | makefile + architecture | Malformed, unreadable or not-found `registrar.pkg.yml` (workspace discovery failed) | 3 |
| `E9233` | `ERR_CLI_BUILD_FILE_MISSING` | `ERR_CLI_004` | makefile | Missing `.vtramk` file, non-`.vtramk` extension on `-f`, ambiguous `*.vtramk`, unknown `$mk_target` | 3 |
| `E9234` | `ERR_CLI_BAD_CODEGEN_OPTION` | `ERR_CLI_005` | makefile | Invalid `-O` / `--lto` / `-C key=value` or incompatible `--sanitize` combination | 2 |
| `E9235` | `ERR_CLI_DEPENDS_CYCLE` | `ERR_CLI_006` | makefile | Cyclic `$mk_depends` | 1 |
| `E9236` | `ERR_CLI_INCLUDE_CYCLE` | `ERR_CLI_007` | makefile | Cyclic `$mk_include` chain | 1 |
| `E9237` | `ERR_CLI_RULE_FAILED` | `ERR_CLI_008` | makefile | Rule failed (non-zero exit) | 1 |
| `E9238` | `ERR_CLI_RULE_SIGNALED` | `ERR_CLI_009` | makefile | Rule terminated by signal | 1 |
| `E9239` | `ERR_CLI_BAD_TARGET_TRIPLE` | `ERR_CLI_010` | makefile | Bad `--target` / `--cross-arch` triple or unsupported ISA | 2 |
| `E9240` | `ERR_CLI_BAD_EMIT_KIND` | `ERR_CLI_011` | makefile | Bad `--emit` kind or kind not valid for the target | 2 |
| `E9241` | `ERR_CLI_OUTPUT_PATH_INVALID` | `ERR_CLI_012` | makefile | Output path unwritable, or `-o` is a file with several `--emit` kinds | 2 |
| `E9242` | `ERR_CLI_BOOTSTRAP_STAGE_MISMATCH` | `ERR_CLI_013` | makefile | Bootstrap stage-N / stage-N+1 compiler hashes differ | 7 |
| `E9243` | `ERR_CLI_NONDETERMINISTIC_BUILD` | `ERR_CLI_014` | makefile | `--deterministic` produced different bytes twice | 7 |
| `E9244` | `ERR_CLI_WORKSPACE_MEMBER_MISSING` | `ERR_CLI_015` | makefile | `--workspace` member listed but missing on disk | 3 |
| `E9245` | `ERR_CLI_UNKNOWN_PRINT_KEY` | `ERR_CLI_016` | makefile | Unknown `vetrac print` key | 2 |
| `E9246` | `ERR_CLI_BAD_MESSAGE_FORMAT` | `ERR_CLI_017` | makefile | Unknown `--message-format` / `--error-format` | 2 |
| `E9247` | `ERR_CLI_SYSROOT_INVALID` | `ERR_CLI_018` | makefile | `--sysroot` missing or lacks target libc/runtime stubs | 3 |
| `E9248` | `ERR_CLI_CKPT_BAD_TARGET` | `ERR_CLI_019` | debug | Invalid `load_from` target, missing `<ckpt_id>`, unknown `checkpoint` subcommand | 6 |
| `E9249` | `ERR_CLI_CKPT_SLOT_NOT_FOUND` | `ERR_CLI_020` | debug | Checkpoint slot not found or already deleted | 6 |
| `E9250` | `ERR_CLI_CKPT_HEADER_INVALID` | `ERR_CLI_021` | debug | Slot/bundle header invalid (bad magic, unsupported `format_version`, bundle signature failure) | 6 |
| `E9251` | `ERR_CLI_CKPT_TTL_EXPIRED` | `ERR_CLI_022` | debug | Checkpoint TTL expired and auto-reaped | 6 |
| `E9252` | `ERR_CLI_CKPT_QUOTA_EXCEEDED` | `ERR_CLI_023` | debug | Checkpoint zone quota exceeded or zone not provisioned (surfaces `E8317`) | 6 |
| `E9253` | `ERR_CLI_CKPT_AEAD_MISMATCH` | `ERR_CLI_024` | debug | Backend AEAD tag mismatch | 6 |
| `E9254` | `ERR_CLI_CKPT_IMPORT_CONFLICT` | `ERR_CLI_025` | debug | `checkpoint import`: id collision or bundle epoch older than staged slot | 6 |
| `E9255` | `ERR_CLI_CKPT_RESTORE_CORRUPT` | `ERR_CLI_026` | debug | Decompression or ECC/CRC32C verification failure (`E8312`/`E8314`) | 6 |
| `E9256` | `ERR_CLI_TTD_TRACE_INVALID` | `ERR_CLI_027` | debug | `.vttd` trace invalid, truncated or recorded on an incompatible ISA | 6 |
| `E9257` | `ERR_CLI_CKPT_MIGRATION_FAILED` | `ERR_CLI_028` | debug | Cross-ISA/topology migration failed without `--cpu-fallback` | 6 |
| `E9258` | `ERR_CLI_TTD_OUT_OF_WINDOW` | `ERR_CLI_029` | debug | TTD `goto`/`rstep` target outside the recorded window | 6 |
| `E9259` | `ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS` | `ERR_CLI_030` | debug | `--ckpt-ttl` outside `30m`..`7d` | 6 |
| `E9260` | `ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED` | `ERR_CLI_031` | debug | `--ttl-extend` beyond `7d` from slot creation | 6 |
| `E9261` | `ERR_CLI_TTD_RING_UNAVAILABLE` | `ERR_CLI_032` | debug | `--ttd` trace ring unavailable on `$baremetal` | 6 |
| `E9262` | `ERR_CLI_EXEC_BINARY_INVALID` | `ERR_CLI_033 (debug doc)` | debug | `vetra exec` stale/non-Vetra binary or supervisor spawn failure | - |
| `E9263` | `ERR_CLI_RUN_TARGET_AMBIGUOUS` | `ERR_CLI_034 (debug doc)` | debug | `vetra run` target ambiguous or not found | - |
| `E9264` | `ERR_CLI_BAREMETAL_NOT_RUNNABLE` | `ERR_CLI_035 (debug doc)` | debug | `--profile=$baremetal` cannot run on a hosted OS | - |
| `E9265` | `ERR_CLI_TARGET_NO_EMULATION` | `ERR_CLI_036 (debug doc)` | debug | Non-native `--target` without an emulation backend | - |
| `E9266` | `ERR_CLI_CWD_INVALID` | `ERR_CLI_037 (debug doc)` | debug | `--cwd` missing or inaccessible | - |
| `E9267` | `ERR_CLI_CLONES_OUT_OF_RANGE` | `ERR_CLI_038 (debug doc)` | debug | `--clones=N` outside `1..=1024` | - |
| `E9268` | `ERR_CLI_COEXEC_UNKNOWN_TOKEN` | `ERR_CLI_039 (debug doc)` | debug | `--coexec` unknown token | - |
| `E9269` | `ERR_CLI_TC_QOS_INVALID` | `ERR_CLI_040 (debug doc)` | debug | `--tc-qos` malformed or weights not summing to `100` | - |
| `E1-923000000` | `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR` | `ERR_CLI_041 (debug doc)` | debug | `--ckpt-interval` below the `250ms` floor | - |
| `E1-923000001` | `ERR_CLI_STRICT_DEVICE_ABSENT` | `ERR_CLI_042 (debug doc)` | debug | `--strict`: requested co-execution device class absent | 1 |
| `E1-923000002` | `ERR_CLI_STRICT_CKPT_ZONE_ABSENT` | `ERR_CLI_043 (debug doc)` | debug | `--strict`: `$boot_hot_ckpt_zone` not provisioned | 5 |
| `E1-923000003` | `ERR_CLI_STRICT_ECC_UNAVAILABLE` | `ERR_CLI_044 (debug doc)` | debug | `--strict`: requested hardware ECC not available | 5 |
| `E1-923000004` | `ERR_CLI_DEBUG_SESSION_DENIED` | `ERR_CLI_045 (debug doc)` | debug | `debug --attach/--core/--ckpt` permission or session-open failure | - |
| `E1-923000005` | `ERR_CLI_PROFILE_CONFIG_INVALID` | `ERR_CLI_046 (debug doc)` | debug | `vetra profile` configuration error or collection failure | - |
| `E1-923000006` | `ERR_CLI_RESTORE_TIMEOUT` | `ERR_CLI_047 (debug doc)` | debug | Restore pipeline `--timeout` expired | - |
| `E1-923000007` | `ERR_CLI_PRUNE_REFUSED_LIVE_SLOT` | `ERR_CLI_048 (debug doc)` | debug | `checkpoint prune` refused: slot belongs to a running task | - |
| `E1-923000008` | `ERR_CLI_PACKAGE_NAME_INVALID` | `ERR_CLI_033 (architecture doc)` | architecture | Invalid package/project name (reserved `$`-keyword, dunder-shaped, bad characters, length > 64) | 2 |
| `E1-923000009` | `ERR_CLI_NEW_TARGET_EXISTS` | `ERR_CLI_034 (architecture doc)` | architecture | `vetra new` target directory exists and is non-empty | 2 |
| `E1-923000010` | `ERR_CLI_INSTALL_CONFLICT` | `ERR_CLI_035 (architecture doc)` | architecture | `vetra install` binary-name collision, or `uninstall` of an unknown package | 2 |
| `E1-923000011` | `ERR_CLI_DIRTY_TREE_REFUSED` | `ERR_CLI_036 (architecture doc)` | architecture | `vetra fmt`/`lint --fix` refused: dirty tree without `--allow-dirty` | 2 |
| `E1-923000012` | `ERR_CLI_PUBLISH_REJECTED` | `ERR_CLI_037 (architecture doc)` | architecture | `vetra pkg publish` rejected (path-only dependency, missing `$license`, dirty tree) | 3 |
| `E1-923000013` | `ERR_CLI_PKG_ADD_UNSATISFIABLE` | `ERR_CLI_038 (architecture doc)` | architecture | `vetra pkg add` requirement unsatisfiable | 3 |
| `E1-923000014` | `ERR_CLI_AUDIT_ADVISORY` | `ERR_CLI_039 (architecture doc)` | architecture | `vetra pkg audit` advisory at or above `--deny` severity | 1 |
| `E1-923000015` | `ERR_CLI_REGISTRY_UNREACHABLE` | `ERR_CLI_040 (architecture doc)` | architecture | Registry unreachable after `net.retries` attempts | 8 |
| `E1-923000016` | `ERR_CLI_OFFLINE_CACHE_MISS` | `ERR_CLI_041 (architecture doc)` | architecture | `--offline`: required package missing from cache | 8 |
| `E1-923000017` | `ERR_CLI_LOCKFILE_WOULD_CHANGE` | `ERR_CLI_042 (architecture doc)` | architecture | `--locked`/`--frozen`: `pkg.lock` would change | 3 |
| `E1-923000018` | `ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` | `ERR_CLI_043 (architecture doc)` | architecture | Registry/index signature or archive content-hash mismatch | 8 |
| `E1-923000019` | `ERR_CLI_ARCHIVE_REJECTED` | `ERR_CLI_044 (architecture doc)` | architecture | Archive extraction rejected (path traversal, absolute path, symlink escape, decompression bomb) | 8 |

The table is the **single** numbering of these tags; the three CLI documents now refer to the variant name (and its code) instead of defining ordinals (the enum is declared once in `cli/vetra-cli-architecture-and-commands.md` Section 6.4; the legacy ordinals remain as documented aliases, qualified by document where `033`..`044` collide). The overlapping `ERR_CLI_033`..`044` definitions of the architecture document are removed (its reserved ranges `045`–`060` and the debug document's `049`–`079` reservations are dropped: new CLI conditions take the next free overflow code `E1-923000020`...), and the `--json` examples print `error_id` next to the tag. `CliToolError::ERR_CLI_BAD_FLAG` prints as `[E9230] ERR_CLI_BAD_FLAG`; an overflow variant prints as `[E1-923000008] ERR_CLI_PACKAGE_NAME_INVALID`.

**Decided 2026-11-13 (R3-REG-07).** `CliToolError` keeps the 60 conditions as written: 40 in `E9230..E9269` (makefile and debug documents) plus 20 in the overflow band (including the architecture document's colliding `033`..`044`); the underlying type is `u64`.

**Decided 2026-11-13 (R3-REG-08).** `ERR_MK_001`..`028` and `ERR_BOOT_*` stay symbolic names and get no numeric codes.


- **Addendum (catalog errors, add-only)**: `E12600`..`E12979` slots for 23 continuous + 36 discrete tree containers and the 3 catalog host modules stay unassigned: per-container numbers PENDING. Catalog engine drafts use `E16001`..`E16008` (outside MATHSCI; re-home PENDING).


## 8.16 Generated Registry Table (`err.vrg`)

The binary `platform/vre/registry/err.vrg` is the source of truth of this registry for Vetra tools (format and procedures: [`10-error-registry-vrg-format.md`](../platform/vre/10-error-registry-vrg-format.md)). A code is a **56-bit** error band embedded in a 64-bit word with MSB classifier byte `0x00`: Byte 7 (MSB) is `0x00`, Bytes 6..4 (`bits[55:32]`) are the `u24` namespace, and Bytes 3..0 (`bits[31:0]`) are the `u32` local number. Namespace `0` is the classic space of Section 8.2 (`E8380` is namespace `0`, local `8380`); a namespace from `1` upward is the id of the module that owns the code, in the module table of the file (modules in sorted path order). In the file this module-id rule replaces the extended namespace table of Section 8.2.1 for every code that exists as a constant in the source tree. The tables below are generated from the file by `registry_tool doctable` and refreshed by `tools/build_registry.sh -w`; `tools/error_registry_check.sh` fails when they are out of date. Do not edit them by hand.

<!-- err.vrg table: begin -->
| Band (namespace 0) | Domain | Rows | Status |
| :-- | :-- | --: | :-- |
| `E0001`-`E0299` | Lexical scanning, literals, tokens | 52 | assigned |
| `E0300`-`E0599` | Memory-safety parity (Rust-style): E0382 use-after-move, E0401 index bounds, E0502 aliasing-xor-mutability | 1 | assigned |
| `E0600`-`E0800` | Syntax / declaration / parse (E0800 reserved) | 0 | assigned |
| `E0801`-`E0810` | Dunder rules (E_DUNDER_, E_FORBIDDEN_) | 4 | assigned |
| `E0811`-`E0815` | Lexical/bootstrap codes: E0811 legacy ret/yld/yield/$return:, E0812 unterminated /? ?/, E0813 unterminated t | 1 | assigned |
| `E0816`-`E0818` | Identifier lexical codes: E0816 non-ASCII identifier, E0817 identifier over 255 symbols, E0818 reserved iden | 0 | assigned |
| `E0819`-`E0999` | - | 1 | reserved |
| `E1000`-`E1999` | Type system: mismatches, widths, conversions | 4 | assigned |
| `E2000`-`E2999` | Borrow checker, lifetimes, aliasing | 0 | assigned |
| `E3000`-`E3799` | Concurrency, thread binding, pipeline stalls | 0 | assigned |
| `E3800`-`E3839` | Generics / templates compile-time diagnostics (GenericsError, ERR_GEN_) | 20 | assigned |
| `E3840`-`E3999` | - | 1 | reserved |
| `E4000`-`E4999` | $stmac state/transition rules | 0 | assigned |
| `E5000`-`E5999` | Hardware arch, unsupported opcodes, memory-tier violations | 0 | assigned |
| `E6000`-`E6499` | $std::dl / $ppl / autograd engine diagnostics and deep-learning runtime enums | 135 | assigned |
| `E6500`-`E6999` | - | 1 | reserved |
| `E7000`-`E7099` | Crypto core (PyCA parity set E7001-E7011 + CryptoError, _Reasons) | 16 | assigned |
| `E7100`-`E7199` | SSL/TLS, pyOpenSSL, X.509 extensions (E7101-E7115) | 51 | assigned |
| `E7200`-`E7299` | HTTP, scraping, browser automation (E7201-E7220) | 40 | assigned |
| `E7300`-`E7399` | Sockets, core net, net-automation, QUIC, DPDK enums | 50 | assigned |
| `E7400`-`E7799` | Crypto libraries (PKI, cipher, hash/KDF, DH/ECC, PQ, ZK/MPC/FHE, math-RNG, ZK proof, MPC, FHE) | 229 | assigned |
| `E7800`-`E7999` | - | 1 | reserved |
| `E8000`-`E8099` | Relational DB / DB-API / ORM-NoSQL driver structs (E8001-E8022) + DB enums | 48 | assigned |
| `E8100`-`E8199` | Graphs, trees, constraints, store formats (E8101-E8116 legacy set) + graph enums | 77 | assigned |
| `E8200`-`E8299` | Interrupts, traps, hardware faults (E8201-E8218); E8230-E8239 reserved for async-plan names | 30 | assigned |
| `E8300`-`E8399` | $vmem safety, ECC, checkpoint (E8301-E8317) + VmemErrc + VmemEngineError | 43 | assigned |
| `E8400`-`E8499` | DataLoader / TensorData / sharding (E8401-E8408) + DataLoaderError | 2 | assigned |
| `E8500`-`E8599` | ORM, NoSQL, dataframe, DB-engine enums (DB family overflow) | 77 | assigned |
| `E8600`-`E8899` | File formats, serialization, archives, codecs, models, external stores | 193 | assigned |
| `E8900`-`E8999` | - | 1 | reserved |
| `E9000`-`E9199` | Tensor engine / vector / matrix / polynomial (E9001-E9007, E9101-E9109) + enums | 24 | assigned |
| `E9200`-`E9299` | Compiler / driver / test toolchain engines (E9201) + enums | 68 | assigned |
| `E9300`-`E9399` | Bootstrap targets & backend gates (E9301, E9302) | 38 | assigned |
| `E9400`-`E9499` | Debug, execution and interpreter engine enums | 60 | assigned |
| `E9500`-`E9599` | Accelerator target gates (E9501 NEFF partition bounds) + ML dispatch / preprocessing / cluster-manifold over | 33 | assigned |
| `E9600`-`E9699` | ML/DL runtime (MlError E9600..E9619; E9600 NotFitted, E9601 ConvergenceWarning) | 21 | assigned |
| `E9700`-`E9899` | Network / process / security / distribution engines (E9701 TinyPtrOutOfRange) | 107 | assigned |
| `E9900`-`E9979` | Unified compute and memory: backend targets, scheduling, residency, command routing, device and kernel secur | 29 | assigned |
| `E9980`-`E9999` | - | 1 | reserved |
| `E10000`-`E11999` | Systems, backend, devtools, non-std (ProcessError E10101..E10130, kernel, bus, daemon, backend, devtools,  | 1215 | assigned |
| `E12000`-`E12599` | Math, numerics, linear algebra, signals, science | 54 | assigned |
| `E12600`-`E12979` | - | 1 | reserved |
| `E12980`-`E12999` | - | 1 | reserved |
| `E13000`-`E13999` | Core std runtime: Errc (offset mode), channel/scan/cast/collection/iter/str/mem-op/exception/algo/sync/tim | 86 | assigned |
| `E14000`-`E14999` | Core-std overflow (real band): std/core libraries beyond the exhausted E13000–E13999 block | 210 | assigned |
| `E15000`-`E18999` | - | 1 | reserved |
| `E19000`-`E19999` | - | 1 | reserved |
| `E20000`-`E59999` | Compact (classic-spelling) package bands, allocated per package by the registrar (error_band key of regist | 0 | assigned |
| `E60000`-`E60999` | Documentation examples & test fixtures (FileError, ConfigError, TransportError, StorageErrorKind, AuthErro | 0 | assigned |
| `E61000`-`E65535` | - | 1 | reserved |

| Namespace | Module | Rows | Rows in namespace 0 | Local numbers |
| --: | :-- | --: | --: | :-- |
| 1 | `cli/arg_parser` | 14 | 14 | 1-14 |
| 2 | `engine_controls/dunder_evaluator` | 4 | 3 | 1-1000 |
| 3 | `engine_controls/vmem_startup` | 6 | 0 | 1-6 |
| 4 | `engine_controls/width_validator` | 4 | 3 | 1-807 |
| 5 | `engines/agentic_chain_and_graph` | 6 | 6 | 14700-14799 |
| 6 | `engines/autograd_engine` | 23 | 23 | 6001-6129 |
| 7 | `engines/cache` | 7 | 0 | 14600-14699 |
| 8 | `engines/database` | 17 | 17 | 8560-8576 |
| 9 | `engines/distributed` | 31 | 31 | 9740-9770 |
| 10 | `engines/dsa` | 5 | 1 | 14500-14599 |
| 11 | `engines/flowchart_parser` | 36 | 20 | 9270-927000014 |
| 12 | `engines/hw_control` | 18 | 18 | 9710-9739 |
| 13 | `engines/memory_safety` | 17 | 17 | 8340-8379 |
| 14 | `engines/modern_agent_orchestration` | 6 | 6 | 14705-14798 |
| 15 | `engines/network` | 22 | 22 | 9800-9821 |
| 16 | `engines/regex_parser` | 11 | 11 | 9290-9309 |
| 17 | `engines/security` | 17 | 17 | 9860-9879 |
| 18 | `engines/swarm_fabric_and_dcompute` | 1 | 0 | 15728897-15728897 |
| 19 | `engines/system_design_mesh_and_nodes` | 1 | 0 | 15728898-15728898 |
| 20 | `engines/tensor` | 24 | 24 | 9001-9059 |
| 21 | `engines/testing_bench` | 17 | 17 | 9201-9219 |
| 22 | `engines/vmem_succinct_store` | 6 | 6 | 14400-14499 |
| 23 | `non_std/net/edge` | 20 | 20 | 10660-10679 |
| 24 | `non_std/net/nat` | 20 | 20 | 10680-10699 |
| 25 | `non_std/sys/cluster` | 20 | 20 | 10700-10719 |
| 26 | `non_std/sys/ipc` | 20 | 20 | 10720-10739 |
| 27 | `non_std/sys/mq_streaming` | 20 | 20 | 10740-10759 |
| 28 | `non_std/sys/observability_security` | 20 | 20 | 10760-10779 |
| 29 | `non_std/sys/proc_sandbox` | 20 | 20 | 10780-10799 |
| 30 | `non_std/sys/storage_distrib` | 20 | 20 | 10800-10819 |
| 31 | `non_std/virt/cgroup` | 20 | 20 | 10860-10879 |
| 32 | `non_std/virt/container` | 20 | 20 | 10840-10859 |
| 33 | `non_std/virt/enclave` | 20 | 20 | 10880-10899 |
| 34 | `non_std/virt/hypervisor` | 20 | 20 | 10820-10839 |
| 35 | `non_std/virt/memory` | 20 | 20 | 10900-10919 |
| 36 | `non_std/virt/sandbox` | 20 | 20 | 10920-10939 |
| 37 | `non_std/virt/virtio` | 20 | 20 | 10940-10959 |
| 38 | `non_std/virt/wasm` | 20 | 20 | 10960-10979 |
| 39 | `platform/dcvbf/errors` | 20 | 20 | 7680-7699 |
| 40 | `platform/seal/design` | 20 | 20 | 7640-7659 |
| 41 | `platform/vbf/function_catalog` | 12 | 12 | 14960-14971 |
| 42 | `platform/vbf/stream` | 1 | 1 | 9467-9467 |
| 43 | `platform/vbf/transport` | 22 | 22 | 14930-14951 |
| 44 | `platform/vc/errors` | 20 | 20 | 7660-7679 |
| 45 | `platform/vdk/backends/formats` | 2 | 2 | 9906-9913 |
| 46 | `platform/vdk/backends/targets` | 8 | 5 | 9900-9982 |
| 47 | `platform/vdk/compilation` | 10 | 10 | 9220-9229 |
| 48 | `platform/vdk/dictionary/errors` | 24 | 24 | 9320-9343 |
| 49 | `platform/vdk/frontend/diagnostics` | 50 | 22 | 1-36 |
| 50 | `platform/vdk/layout` | 22 | 21 | 1-9300 |
| 51 | `platform/vdk/lowering` | 6 | 6 | 9344-9349 |
| 52 | `platform/vdk/pipeline/chain` | 2 | 2 | 9350-9351 |
| 53 | `platform/vdk/translational` | 19 | 19 | 9880-9899 |
| 54 | `platform/vdk/typed` | 4 | 4 | 9301-9304 |
| 55 | `platform/vgr_gradient_store/layout` | 24 | 24 | 12560-12583 |
| 56 | `platform/vre/hosting` | 2 | 0 | 1-2 |
| 57 | `platform/vre/layout` | 34 | 0 | 1-34 |
| 58 | `platform/vre/modules` | 7 | 7 | 64-70 |
| 59 | `platform/vre/registry` | 24 | 0 | 1-24 |
| 60 | `platform/vvm/compression/base` | 20 | 20 | 8380-8399 |
| 61 | `platform/vvm/debugger` | 20 | 20 | 9400-9439 |
| 62 | `platform/vvm/debugger/executor/errors` | 10 | 10 | 9471-9480 |
| 63 | `platform/vvm/executor` | 19 | 19 | 9440-9459 |
| 64 | `platform/vvm/jit` | 16 | 0 | 1-16 |
| 65 | `platform/vvm/memory` | 23 | 7 | 401-8358 |
| 66 | `platform/vvm/routing` | 29 | 22 | 9900-9928 |
| 67 | `platform/vvm/traps` | 7 | 4 | 9230-9477 |
| 68 | `platform/vvm/vbf_interpreter/base` | 11 | 6 | 9460-9470 |
| 69 | `std/backend/api` | 21 | 21 | 10410-10430 |
| 70 | `std/backend/backend` | 31 | 30 | 10380-10410 |
| 71 | `std/backend/desktop` | 20 | 20 | 10500-10519 |
| 72 | `std/backend/fullstack` | 15 | 15 | 10480-10494 |
| 73 | `std/backend/orm_auth` | 30 | 29 | 10430-10459 |
| 74 | `std/backend/workers` | 20 | 20 | 10460-10479 |
| 75 | `std/cache/cache` | 13 | 13 | 14600-14699 |
| 76 | `std/core/algorithms/base` | 15 | 15 | 13380-13394 |
| 77 | `std/core/algorithms/base/graph` | 29 | 29 | 8130-8158 |
| 78 | `std/core/algorithms/base/iterator` | 12 | 12 | 13300-13311 |
| 79 | `std/core/algorithms/base/sorted_sequence` | 2 | 0 | 3-4 |
| 80 | `std/core/algorithms/topological` | 6 | 0 | 1-6 |
| 81 | `std/core/annotationlib` | 7 | 0 | 1-7 |
| 82 | `std/core/application_dirs` | 3 | 0 | 1-3 |
| 83 | `std/core/bit_fields` | 1 | 0 | 1-1 |
| 84 | `std/core/builtins_ref` | 7 | 0 | 1-7 |
| 85 | `std/core/compress` | 10 | 10 | 8860-8869 |
| 86 | `std/core/concurrency` | 20 | 15 | 14400-14419 |
| 87 | `std/core/config_readers` | 11 | 0 | 1-20 |
| 88 | `std/core/config_readers/toml_reader` | 9 | 0 | 9-17 |
| 89 | `std/core/contextvars` | 4 | 0 | 1-4 |
| 90 | `std/core/data_structures` | 12 | 12 | 14500-14511 |
| 91 | `std/core/data_structures/graph` | 28 | 28 | 8102-8178 |
| 92 | `std/core/data_structures/heap` | 2 | 0 | 1-2 |
| 93 | `std/core/data_structures/stack` | 7 | 7 | 13260-13269 |
| 94 | `std/core/data_structures/tree` | 20 | 20 | 8180-8199 |
| 95 | `std/core/debug` | 1 | 0 | 14599-14599 |
| 96 | `std/core/encoding` | 14 | 14 | 14000-14013 |
| 97 | `std/core/fs` | 7 | 2 | 1-1003 |
| 98 | `std/core/future_typing_annotations` | 10 | 10 | 14040-14049 |
| 99 | `std/core/generic_programming` | 22 | 22 | 3800-13378 |
| 100 | `std/core/higher_order_functions` | 25 | 25 | 14020-14065 |
| 101 | `std/core/hooks` | 16 | 16 | 14460-14475 |
| 102 | `std/core/html_entities` | 2 | 0 | 1-2 |
| 103 | `std/core/http_servers` | 36 | 0 | 7830-7865 |
| 104 | `std/core/identifiers` | 12 | 0 | 1-12 |
| 105 | `std/core/io` | 1 | 1 | 1001-1001 |
| 106 | `std/core/legacy_net_clients` | 13 | 0 | 7910-7922 |
| 107 | `std/core/mail_protocols` | 24 | 0 | 7870-7893 |
| 108 | `std/core/mem/tracking` | 1 | 1 | 13972-13972 |
| 109 | `std/core/operator_funcs` | 8 | 0 | 1-8 |
| 110 | `std/core/os_services` | 6 | 0 | 1-6 |
| 111 | `std/core/platform_info` | 5 | 0 | 1-5 |
| 112 | `std/core/pretty_print` | 3 | 0 | 1-3 |
| 113 | `std/core/regex` | 20 | 20 | 14200-14219 |
| 114 | `std/core/routines` | 20 | 18 | 22-13997 |
| 115 | `std/core/scalar_dtypes/byte` | 6 | 0 | 1-6 |
| 116 | `std/core/scalar_dtypes/complex` | 6 | 0 | 8-14 |
| 117 | `std/core/scalar_dtypes/decimal` | 6 | 0 | 15-20 |
| 118 | `std/core/scalar_dtypes/fraction` | 6 | 0 | 22-27 |
| 119 | `std/core/sched` | 3 | 0 | 1-3 |
| 120 | `std/core/schema_rules` | 3 | 0 | 1-3 |
| 121 | `std/core/serialization_marshal` | 8 | 8 | 8821-8846 |
| 122 | `std/core/stats_basic` | 7 | 0 | 1-7 |
| 123 | `std/core/streams` | 10 | 10 | 14220-14229 |
| 124 | `std/core/string/methods` | 1 | 1 | 13332-13332 |
| 125 | `std/core/strings_format` | 12 | 11 | 13321-13332 |
| 126 | `std/core/sys_runtime` | 14 | 0 | 1-14 |
| 127 | `std/core/testing` | 2 | 0 | 9203-9211 |
| 128 | `std/core/text_locale` | 8 | 0 | 1-9 |
| 129 | `std/core/time` | 19 | 19 | 13920-13938 |
| 130 | `std/core/unix_services` | 6 | 0 | 1-6 |
| 131 | `std/core/url_tools` | 27 | 0 | 7800-7826 |
| 132 | `std/core/value_container/base` | 22 | 22 | 14900-14921 |
| 133 | `std/core/zoneinfo` | 10 | 0 | 1-10 |
| 134 | `std/crypto/advanced_schemes` | 117 | 113 | 7490-7635 |
| 135 | `std/crypto/core` | 16 | 16 | 7020-7035 |
| 136 | `std/crypto/primitives/hash` | 20 | 20 | 7450-7469 |
| 137 | `std/crypto/primitives/number` | 20 | 20 | 7530-7549 |
| 138 | `std/crypto/secure_transport/certificate` | 16 | 16 | 7400-7421 |
| 139 | `std/crypto/secure_transport/transport` | 51 | 51 | 7120-7170 |
| 140 | `std/db/core` | 28 | 28 | 8001-8047 |
| 141 | `std/db/dataframe` | 20 | 20 | 8540-8559 |
| 142 | `std/db/nosql` | 20 | 20 | 8520-8539 |
| 143 | `std/db/orm` | 20 | 20 | 8500-8519 |
| 144 | `std/db/orm/sql` | 20 | 20 | 8050-8069 |
| 145 | `std/db/time_series` | 3 | 0 | 1-3 |
| 146 | `std/db/vector_index` | 3 | 0 | 1-3 |
| 147 | `std/devtools/cli` | 20 | 20 | 10540-10559 |
| 148 | `std/devtools/code_quality/code_format` | 6 | 6 | 11668-11673 |
| 149 | `std/devtools/code_quality/complexity/gate` | 8 | 8 | 11760-11767 |
| 150 | `std/devtools/code_quality/complexity/metric` | 8 | 8 | 11752-11759 |
| 151 | `std/devtools/code_quality/dead/prune` | 8 | 8 | 11704-11711 |
| 152 | `std/devtools/code_quality/dead/remove` | 8 | 8 | 11688-11695 |
| 153 | `std/devtools/code_quality/dependency_check` | 8 | 8 | 11696-11703 |
| 154 | `std/devtools/code_quality/fast_lint` | 8 | 8 | 11580-11587 |
| 155 | `std/devtools/code_quality/identifier_spell` | 8 | 8 | 11736-11743 |
| 156 | `std/devtools/code_quality/import_boundary` | 8 | 8 | 11744-11751 |
| 157 | `std/devtools/code_quality/security_lint` | 8 | 8 | 11720-11727 |
| 158 | `std/devtools/code_quality/semantic_lint` | 8 | 8 | 11636-11643 |
| 159 | `std/devtools/code_quality/style_lint` | 8 | 8 | 11628-11635 |
| 160 | `std/devtools/code_quality/unused_find` | 8 | 8 | 11680-11687 |
| 161 | `std/devtools/code_quality/word_spell` | 8 | 8 | 11728-11735 |
| 162 | `std/devtools/debugger/console_debug` | 8 | 8 | 11432-11439 |
| 163 | `std/devtools/debugger/debug_adapter` | 8 | 8 | 11440-11447 |
| 164 | `std/devtools/debugger/line_trace` | 8 | 8 | 11424-11431 |
| 165 | `std/devtools/debugger/print_inspect` | 8 | 8 | 11416-11423 |
| 166 | `std/devtools/debugger/step_debug` | 8 | 8 | 11400-11407 |
| 167 | `std/devtools/debugger/step_debug/enhanced` | 8 | 8 | 11408-11415 |
| 168 | `std/devtools/devtools` | 20 | 20 | 10520-10539 |
| 169 | `std/devtools/editor_support/editor_widget` | 4 | 4 | 11942-11945 |
| 170 | `std/devtools/editor_support/language_server` | 7 | 7 | 11934-11940 |
| 171 | `std/devtools/editor_support/semantic_token` | 6 | 6 | 11950-11955 |
| 172 | `std/devtools/editor_support/syntax_highlight` | 5 | 5 | 11870-11874 |
| 173 | `std/devtools/firmware` | 20 | 20 | 10580-10599 |
| 174 | `std/devtools/gui` | 20 | 20 | 10600-10619 |
| 175 | `std/devtools/profiler/allocation/profile` | 5 | 5 | 11788-11792 |
| 176 | `std/devtools/profiler/allocation/timing` | 8 | 8 | 11456-11463 |
| 177 | `std/devtools/profiler/call/count` | 6 | 6 | 11820-11825 |
| 178 | `std/devtools/profiler/call/tree` | 4 | 4 | 11796-11799 |
| 179 | `std/devtools/profiler/line/cost` | 4 | 4 | 11812-11815 |
| 180 | `std/devtools/profiler/line/resource` | 5 | 5 | 11780-11784 |
| 181 | `std/devtools/profiler/memory_line` | 4 | 4 | 11828-11831 |
| 182 | `std/devtools/profiler/stack_sampler` | 5 | 5 | 11804-11808 |
| 183 | `std/devtools/source_parsing/concrete_tree` | 6 | 6 | 11652-11657 |
| 184 | `std/devtools/source_parsing/incremental_parse` | 6 | 6 | 11660-11665 |
| 185 | `std/devtools/source_parsing/syntax_tree` | 6 | 6 | 11644-11649 |
| 186 | `std/devtools/sysdev` | 20 | 20 | 10560-10579 |
| 187 | `std/devtools/terminal_ui/escape/color` | 4 | 4 | 11886-11889 |
| 188 | `std/devtools/terminal_ui/escape/text` | 4 | 4 | 11894-11897 |
| 189 | `std/devtools/terminal_ui/file_view` | 5 | 5 | 11902-11906 |
| 190 | `std/devtools/terminal_ui/interactive_shell` | 4 | 4 | 11910-11913 |
| 191 | `std/devtools/terminal_ui/line_editor` | 6 | 6 | 11926-11931 |
| 192 | `std/devtools/terminal_ui/prompt_repl` | 4 | 4 | 11918-11921 |
| 193 | `std/devtools/terminal_ui/terminal/app` | 5 | 5 | 11878-11882 |
| 194 | `std/devtools/terminal_ui/terminal/render` | 8 | 8 | 11448-11455 |
| 195 | `std/devtools/testing/async_test` | 4 | 4 | 11542-11545 |
| 196 | `std/devtools/testing/benchmark` | 8 | 8 | 11768-11775 |
| 197 | `std/devtools/testing/browser_automation` | 5 | 5 | 11510-11514 |
| 198 | `std/devtools/testing/coverage_plugin` | 4 | 4 | 11494-11497 |
| 199 | `std/devtools/testing/disposable_container` | 5 | 5 | 11566-11570 |
| 200 | `std/devtools/testing/environment_matrix` | 4 | 4 | 11526-11529 |
| 201 | `std/devtools/testing/line_coverage` | 8 | 8 | 11712-11719 |
| 202 | `std/devtools/testing/parallel_test` | 4 | 4 | 11534-11537 |
| 203 | `std/devtools/testing/property_test` | 5 | 5 | 11486-11490 |
| 204 | `std/devtools/testing/session_run` | 5 | 5 | 11518-11522 |
| 205 | `std/devtools/testing/test/mock` | 5 | 5 | 11502-11506 |
| 206 | `std/devtools/testing/test/run` | 6 | 6 | 11470-11475 |
| 207 | `std/devtools/testing/unit_test` | 5 | 5 | 11478-11482 |
| 208 | `std/devtools/testing/web/request_mock` | 4 | 4 | 11550-11553 |
| 209 | `std/devtools/testing/web/response_mock` | 4 | 4 | 11558-11561 |
| 210 | `std/devtools/tui` | 15 | 15 | 10620-10634 |
| 211 | `std/devtools/type_checker/incremental_check` | 8 | 8 | 11596-11603 |
| 212 | `std/devtools/type_checker/legacy_check` | 8 | 8 | 11620-11627 |
| 213 | `std/devtools/type_checker/scale_check` | 8 | 8 | 11588-11595 |
| 214 | `std/devtools/type_checker/standard_check` | 8 | 8 | 11604-11611 |
| 215 | `std/devtools/type_checker/strict_check` | 8 | 8 | 11612-11619 |
| 216 | `std/devtools/webui` | 20 | 20 | 10640-10659 |
| 217 | `std/file/archive_bundle` | 15 | 15 | 8740-8757 |
| 218 | `std/file/csv_tsv` | 10 | 10 | 8620-8638 |
| 219 | `std/file/excel` | 21 | 20 | 8760-8780 |
| 220 | `std/file/external_store_formats` | 11 | 10 | 8890-8900 |
| 221 | `std/file/geospatial_formats` | 4 | 0 | 1-4 |
| 222 | `std/file/json_jsonl` | 9 | 9 | 8600-8614 |
| 223 | `std/file/lakehouse_tables` | 2 | 0 | 1-2 |
| 224 | `std/file/media_formats` | 21 | 21 | 8800-8820 |
| 225 | `std/file/model_formats` | 3 | 0 | 1-3 |
| 226 | `std/file/notebook_cells` | 2 | 0 | 1-2 |
| 227 | `std/file/object_store` | 4 | 0 | 1-4 |
| 228 | `std/file/parquet_arrow` | 21 | 21 | 8700-8720 |
| 229 | `std/file/pdf_docx` | 20 | 20 | 8780-8799 |
| 230 | `std/file/sqlite_hdf_five_binary` | 21 | 19 | 8720-8740 |
| 231 | `std/file/text_markdown` | 4 | 4 | 8680-8691 |
| 232 | `std/file/xml_html` | 7 | 7 | 8640-8656 |
| 233 | `std/file/yaml_toml_ini` | 12 | 12 | 8660-8679 |
| 234 | `std/graphics_flow/charts` | 4 | 0 | 1-4 |
| 235 | `std/graphics_flow/disp` | 31 | 31 | 9510-9540 |
| 236 | `std/graphics_flow/graphics` | 20 | 20 | 11040-11059 |
| 237 | `std/graphs/vgr` | 33 | 0 | 1-33 |
| 238 | `std/loom/errors` | 200 | 0 | 10700-10899 |
| 239 | `std/loom/sysdgn` | 13 | 0 | 15728641-15728896 |
| 240 | `std/math/advanced_math/common` | 11 | 11 | 12000-12364 |
| 241 | `std/math/linalg_float/decompositions_solvers` | 1 | 1 | 12254-12254 |
| 242 | `std/math/linalg_float/matrix_tensor` | 2 | 2 | 12361-12362 |
| 243 | `std/math/matrix_tensor` | 2 | 2 | 12363-12365 |
| 244 | `std/ml_dl/deep_learning/base` | 44 | 44 | 6130-6330 |
| 245 | `std/ml_dl/deep_learning/base/distributed` | 2 | 2 | 6200-6201 |
| 246 | `std/ml_dl/deep_learning/base/domains` | 1 | 1 | 6240-6240 |
| 247 | `std/ml_dl/deep_learning/base/model_format` | 7 | 7 | 8870-8876 |
| 248 | `std/ml_dl/deep_learning/base/paged_serving` | 12 | 12 | 9660-9671 |
| 249 | `std/ml_dl/deep_learning/base/precision` | 2 | 2 | 6370-6371 |
| 250 | `std/ml_dl/deep_learning/base/quantization` | 2 | 2 | 9640-9641 |
| 251 | `std/ml_dl/deep_learning/base/tensors` | 6 | 0 | 6001-6006 |
| 252 | `std/ml_dl/deep_learning/base/training` | 63 | 63 | 6400-6462 |
| 253 | `std/ml_dl/deep_learning/data_loading` | 2 | 2 | 8410-8411 |
| 254 | `std/ml_dl/machine_learning/base` | 9 | 6 | 9540-9691 |
| 255 | `std/ml_dl/machine_learning/estimator` | 3 | 3 | 9600-9602 |
| 256 | `std/net/directory_services` | 3 | 0 | 1-3 |
| 257 | `std/net/directory_services/naming` | 27 | 0 | 4-30 |
| 258 | `std/net/message_queue` | 3 | 0 | 1-3 |
| 259 | `std/net/net` | 31 | 30 | 7300-7329 |
| 260 | `std/net/net/automation` | 20 | 20 | 7330-7349 |
| 261 | `std/net/net/browser_scraping` | 10 | 10 | 7260-7269 |
| 262 | `std/net/net/http_client` | 31 | 30 | 7230-7259 |
| 263 | `std/net/net/socket` | 3 | 0 | 2-536870912 |
| 264 | `std/net/remote_shell` | 3 | 0 | 1-3 |
| 265 | `std/net/web_platform` | 8 | 0 | 1-8 |
| 266 | `std/science/physics/base` | 10 | 10 | 12420-12540 |
| 267 | `std/science/physics/float` | 5 | 4 | 12480-12484 |
| 268 | `std/science/units/base` | 19 | 0 | 12980-12998 |
| 269 | `std/systems/bus` | 34 | 34 | 10280-10313 |
| 270 | `std/systems/container_images` | 3 | 0 | 1-3 |
| 271 | `std/systems/daemon` | 30 | 30 | 10330-10359 |
| 272 | `std/systems/driver` | 30 | 30 | 10230-10259 |
| 273 | `std/systems/engine` | 20 | 20 | 10360-10379 |
| 274 | `std/systems/firmware` | 29 | 20 | 1-10279 |
| 275 | `std/systems/interrupts` | 30 | 30 | 8240-8269 |
| 276 | `std/systems/kernel` | 30 | 30 | 10200-10229 |
| 277 | `std/systems/process` | 30 | 30 | 10101-10130 |
| 278 | `std/systems/simd` | 16 | 16 | 10980-10995 |
<!-- err.vrg table: end -->

---

## ADDENDUM (add-only): `E9900`..`E9979` UNIFIED COMPUTE AND MEMORY (band registered in Section 8.2)

| Band | Domain | Owner doc | Enum |
| :--- | :--- | :--- | :--- |
| `E9900`–`E9979` | Unified compute and memory: backend targets, scheduling, residency, command routing, device and kernel security | [`../platform/vvm/33-unified-compute-and-memory-command-routing.md`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) Section 10 | `UnifiedComputeError` `E9900..E9928` used, `E9929..E9979` free; `E9980`–`E9999` stays reserved. The earlier "Reserved `E9900`–`E9999`" lines above are narrowed accordingly once the owner confirms. |

---

## ADDENDUM (add-only): `PolyglotError` BAND CLAIM `E1-1000..E1-1079` (docs only, nothing registered in code)

| Band | Domain | Owner doc | Enum | Status |
| :--- | :--- | :--- | :--- | :--- |
| `E1-1000`..`E1-1079` | Translational engine, fused polyglot code: presence rule and closed provider table (`E1-1000..E1-1007`), fused block syntax and scope (`E1-1008..E1-1017`), foreign lowering and payloads (`E1-1018..E1-1024`), link and pipeline (`E1-1025..E1-1029`), reverse emission (`E1-1030..E1-1037`), extension and sandbox (`E1-1038..E1-1039`); `E1-1040..E1-1079` free | [`../engines/translational-engine.md`](../engines/translational-engine.md) Part 28.4 and 28.5 | `PolyglotError` (`uint64`, 39 variants, slot width 80) | **claimed in documentation (PENDING R15-POLY-08)**; not present in `platform/vre/registry/err.vrg` |

Reasoning (registry Sections 8.1, 8.5.5, 8.5.6): the engines block `E9700`-`E9899` is full (`TranslateError` `E9880..E9899` has 18 of 20 used and keeps its band; its mirror `E1-988000000..E1-988000019` is declared for future variants), the classic space `E15000`-`E18999` stays reserved for core-std growth, and a new enum may not widen a full band, so the new enum takes the first free 100-aligned block of the namespace `1` range `E1-1`..`E1-99999`. Verifier failures of the new VBF sections use `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with a `PolyglotError` cause; DCVBF failures reuse `DcvbfError` entries.


## ADDENDUM (add-only): PROPOSED SLOT `E1-2400`..`E1-2439` (`BareError`, PENDING)

Diagnostics of the bare metal bypass tag; codes `E1-2400`..`E1-2425` listed in [`bare-metal-bypass.md`](bare-metal-bypass.md) Section 12, 64-bit words in [`../platform/vbf/35-bare-metal-bypass-lowering.md`](../platform/vbf/35-bare-metal-bypass-lowering.md) Section 7.4. Status DESIGN: no registry rows yet.

## ADDENDUM (add-only): PROPOSED SLOT `E1-2440`..`E1-2479` (`SyncRegionError`, PENDING)

Diagnostics of the sync tag; codes `E1-2440`..`E1-2471` listed in [`sync-regions.md`](sync-regions.md) Section 16, 64-bit words in [`../platform/vbf/36-sync-region-lowering.md`](../platform/vbf/36-sync-region-lowering.md) Section 7.4. Status DESIGN: no registry rows yet.

## ADDENDUM (add-only): PROPOSED SLOT `E1-2600`..`E1-2699` (`TranslationLoweringError`, PENDING)

Diagnostics shared by the lowering of foreign languages; the per-language enums of the other bands and the reconciled allocation are in [`../platform/vdk/translational/shared-lowering-scheme.md`](../platform/vdk/translational/shared-lowering-scheme.md) Section 6. Status DESIGN: no registry rows yet.
