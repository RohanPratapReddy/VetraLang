# END-TO-END ERROR HANDLING, DIAGNOSTICS & PANICS SPECIFICATION

- **NOTE**: This specification defines the complete error handling conventions, algebraic result/option types, panic/recover subsystems, diagnostic compiler formatting, and zero-cost stack unwinding mechanics of **Vetra**.
- **NOTE**: For the full Standard Library API surface covering `Result`/`Option`/`Expected`, standard exceptions, POSIX/`Errc`, hardware traps, resilience combinators, `$@` error decorators, and custom error/exception authoring, see [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) (`$std::errors`), and for CPU hardware/software/customizable interrupts (`#DE`, `#PF`, `#GP`, `#UD`, `#AC`, `IsrErrorBridge`, `InterruptError` `E8201..E8218`), see [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) (`$std::interrupts`).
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

The complete method set of `Result[T, E]` and `Option[T]` is declared in [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) Section 3; this table fixes the **semantics every implementation must satisfy** and maps it to the upstream vocabularies. All of these are pure value operations: execution class **inline / non-blocking** (no gate, no allocation, no `$handle`); closures passed in are ordinary `$fn` values and may themselves be `ASYNC` only when the method is called inside an `$async` context.

| Vetra | Semantics (invariants) | Rust | C++23 `std::expected` / `optional` | Java | Python |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `is_ok` / `is_err` | tag test; no side effect | `is_ok` / `is_err` | `has_value()` | `Optional.isPresent` | `isinstance` on a result wrapper |
| `ok()` / `err()` | consumes self; discards the other side (runs its `$drop` exactly once) | `ok` / `err` | `value_or` / `error()` | n/a | n/a |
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

For `expr?` with `expr: Result[T, SrcE]` inside a `$fn`/`$mtd`/closure whose return type is `Result[U, TgtE]`:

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
7. `?` inside a closure applies to the closure's own return type, never to the enclosing function.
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
    $var: Config cfg <- parse_config(f).map_err(|_| LoadError::ERR_LOAD_PARSE)?;
    $ret cfg.port().ok_or(LoadError::ERR_LOAD_SCHEMA);
}
```

> **PENDING CONVENTION (R2-A3-12)**: the closure literal `|args| expr` used in `map_err(|_| ...)` is the dominant sibling-doc form but closure/lambda notation is not defined in `docs/conventions/`; until it is, treat it as shorthand for an anonymous `$fn`.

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
    $fn:"len"(&self) -> usize;
    $fn:"find"[E: Error](&self) -> Option[&E];        # first member of type E
    $fn:"split"[E: Error](self) -> (Vec[E], Option[ErrorGroup]);   # `except*` analogue
}

$impl: Error for ErrorGroup {
    $fn:"code"(&self) -> i32 { $ret self.errors[0].code(); }             # first member's code (groups are never empty)
    $fn:"message"(&self) -> String { $ret f"{self.message}: {self.errors.len()} errors"; }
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

> **PENDING CONVENTION (R2-A3-13)**: `$panic_with`, `resume_unwind`, `AssertUnwindSafe`, `@unwind_safe`, `PoisonError`/`ParkingMutex` and `$std::except::panicking()` are proposed names; `set_panic_hook`, `catch_unwind` and `PanicPayload` already exist in [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) Section 6.

```vetra
$fn:"run_plugin"(&Plugin p, &Request req) -> Result[Response, PluginFailure] {
    $var: r <- catch_unwind(|| p.handle(req));          # fence: a plugin bug must not take the host down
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
| implements `$trait: Termination` (`fn report(self) -> ExitCode`) | as returned (analogue of Rust `Termination`, Java `System.exit`, C `exit`) |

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
- **`E0600`–`E0800`**: Syntax, declaration, and parse violations (`E0800` reserved).
- **`E0801`–`E0810`**: Phase-0 dunder diagnostics in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) (verbatim): `E0801` `E_DUNDER_IN_FUNCTION`, `E0802` `E_DUNDER_IN_CLASS`, `E0803` `E_DUNDER_IN_STRUCT_OR_TRAIT`, `E0804` `E_DUNDER_DUPLICATE_OR_ALIAS`, `E0805` `E_UNREGISTERED_DUNDER`, `E0806` `E_DUNDER_LENGTH_EXCEEDED` for `>12`/`28`/`60` char formats, `E0807` `E_FORBIDDEN_LEGACY_DUNDER`, `E0808` `E_DUNDER_NORMAL_USAGE_VIOLATION`, `E0809` `E_FORBIDDEN_DOLLAR_UNDER_INHERIT` for `$_` inheritance attempts, and `E0810` `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL` for `_$` object-callout/copy attempts.
- **`E0811`–`E0814`**: Lexical and engine-bootstrap diagnostics added with the registry: `E0811` `E_LEGACY_RETURN_YIELD_KEYWORD` (a statement starts with bare `ret`, `yld`, Python-style `yield`, or the removed `$return:` form; only `$ret` and `$yld` exist; `$yield` (scheduler yield) is unaffected; the fix-it suggests `$ret` / `$yld`; fatal; see [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)); `E0812` `E_UNTERMINATED_BLOCK_COMMENT` (end of file inside a `/? ... ?/` block comment, reported at the opening `/?`; fatal; see [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.1); `E0813` `E_UNTERMINATED_TRIPLE_QUOTE` (unterminated `'''...'''` / `"""..."""` literal; fatal; same document Section 9.2); `E0814` `E_MISSING_REQUIRED_ENGINE_DUNDER` (Phase-0 bootstrap finds a required registry dunder such as `__pipeline__` unbound in the engine image; fatal engine build/boot failure, not a user-code error; see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) Section D). `__pipeline__` user access reuses `E0801`/`E0802`/`E0803` (scope), `E0804` (alias/redeclare), `E0808` (normal usage) and `ERR_MOD_501` (export).
- **`E0815`–`E0999`**: Reserved (lexical/dunder growth). `E0999` is a range end only.
- **`E1000`–`E1999`**: Type mismatches, invalid scalar widths, and conversion errors (`E1042` implicit narrowing, `E1488` RTTI disabled). **`E1100`–`E1119`** are the error-band diagnostics `ERR_BAND_*` (Section 8.5).
- **`E2000`–`E2999`**: Borrow-checker violations, lifetime misalignments, and aliasing conflicts.
- **`E3000`–`E3999`**: Concurrency errors, thread binding faults, and pipeline stage stalls.
- **`E4000`–`E4999`**: State machine invalid transition guards and missing state `$struct` registrations.
- **`E5000`–`E5999`**: Hardware architecture unsupported opcodes and memory tier violations.
- **`E6000`–`E6499`**: Parametric Training Container (`$std::dl`) & `$ppl` / `$parampipeline` differentiable graph violations (`E6001` `ERR_NON_PARAMETRIC_GRAD_CONTAINER` / `NonParametricContainerError` on non-parametric grad targets; `E6002` `ERR_PPL_NON_STATIC_CONTAINER` / `PplStaticViolationError` on mutable non-parametric capture inside `$ppl`; `E6003` `ERR_PPL_GRADIENT_PATH_CUT` / `GradientPathCutError` when a severed VJP/tape path is detected in `$ppl`; `E6004` `ERR_PPL_ML_DL_LANE_COLLISION` / `PplMlDlCollisionError` when `ml::*` and `dl::*` expert slots, `$pdict` keys, or `$pl`/`$ppl` schedulers collide inside `$ppl`; `E6005` `ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `UnfrozenMlInPplError` when an unfitted or unfrozen mutable `$std::ml` estimator enters a `$ppl` stage; `E6006` `ERR_GRAD_OVERFLOW_NAN` / `GradientOverflowNanError` when exploding/FP16-overflow `NaN`/`Inf` gradients trigger `WeightsUpdateEngine` quarantine; `E6007` `ERR_SYNTHETIC_GRAD_DIVERGENCE` / `SyntheticGradDivergenceError` when a `DNI` critic's bootstrap MSE exceeds safety bounds — see [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md)). The `DlError` enum (`@error_band("E6001..E6099")`) numbers its twelve variants sequentially `E6001`–`E6012`; `E6008`–`E6012` are the five legacy PascalCase variants after `ERR_SYNTHETIC_GRAD_DIVERGENCE` (`E6007`).
- **`E6500`–`E6999`**: Reserved (compile-time growth).
- **`E7000`–`E7099`**: Crypto core (`$std::crypto` / `$std::openssl` — PyCA `E7001`–`E7011`: `UnsupportedAlgorithm`, `InvalidTag`, `InvalidSignature`, `InvalidToken`, `InvalidKey`, `InvalidUnwrap`, `AlreadyFinalized`, `AlreadyUpdated`, `NotYetFinalized`, `X509VerificationError`, `InternalError`; enum slots `E7020`–`E7069` for `CryptoError` and `_Reasons`).
- **`E7100`–`E7199`**: SSL/TLS, `pyOpenSSL` & X.509 extensions (`E7101`–`E7115`: `SSLError`, `SSLZeroReturnError`, `SSLWantReadError`, `SSLWantWriteError`, `SSLSyscallError`, `SSLEOFError`, `SSLCertVerificationError`, `CertificateError`, `OpenSslError`, `WantX509LookupError`, `X509StoreContextError`, `ExtensionNotFound`, `AttributeNotFound`, `DuplicateExtension`, `UnsupportedGeneralNameType`; enum slot `E7120`–`E7139`).
- **`E7200`–`E7299`**: HTTP client, scraping, browser & network automation (`E7201`–`E7220`: `RequestException`, `HttpStatusError`, `TooManyRedirects`, `CurlFingerprintError`, `WebDriverException`, `TimeoutException`, `NoSuchElementException`, `StaleElementReferenceException`, `PlaywrightError`, `PlaywrightTimeoutError`, `DropItem`, `IgnoreRequest`, `CrawlError`, `SocketTimeoutError`, `ScapyInterfaceError`, `SSHException`, `AuthenticationException`, `NetmikoTimeoutException`, `NapalmMergeConfigException`, `NetconfRpcError`; enum slots `E7230`–`E7279`).
- **`E7300`–`E7399`**: Sockets, core networking, and network-automation enums (`NetError`, `NetAutoError`).
- **`E7400`–`E7799`**: Crypto libraries (PKI, symmetric ciphers, hash/KDF, DH/ECC, post-quantum, ZK/MPC/FHE, RNG) — enum slots only (Section 8.3).
- **`E7800`–`E7999`**: Reserved (security/network growth).
- **`E8000`–`E8099`**: Database, PEP 249 DB-API 2.0, ORM/ODM & NoSQL/KV/Graph Driver Violations (`$std::db` / `$std::sqlalchemy` / `$std::orm` / `$std::nosql` — PEP 249 `E8001`–`E8010`: `DbWarning`, `DbError`, `DbInterfaceError`, `DbDatabaseError`, `DbDataError`, `DbOperationalError`, `DbIntegrityError`, `DbInternalError`, `DbProgrammingError`, `DbNotSupportedError`; ORM `E8011`–`E8014`: `StaleDataError`, `NoResultFound`, `MultipleResultsFound`, `ObjectDeletedError`; NoSQL/KV/Graph `E8015`–`E8022`: `PyMongoError`, `BulkWriteError`, `DuplicateKeyError`, `RedisError`, `WatchError`, `RedisLockError`, `CassandraNoHostAvailable`, `Neo4jError`). Enum slots `E8030`–`E8069` (`DbErrorKind`, `SqlAlchemyError`).
- **`E8100`–`E8199`**: Graphs, trees, constraints, and store formats (`$std::graph` / `$std::tree`) — `E8101`–`E8116`: `GraphError`, `NetworkXNoPath`, `NetworkXUnfeasible`, `NetworkXNoCycle`, `NodeNotFound`, `EdgeNotFound`, `AmbiguousSolution`, `CycleDetectedError`, `NegativeCycleError`, `TreeBalanceViolation`, `HeapUnderflowError`, `DisjointSetOutOfBounds`, `MerkleProofVerificationError`, `NonPlanarGraphError`, `GraphFormatParseError`, `TreeSerializationError`.
- **`E8200`–`E8299`**: Interrupts, traps, and hardware faults — `InterruptError` `E8201`–`E8218` ([`std-interrupts-library.md`](../std/systems/std-interrupts-library.md)); `E8230`–`E8239` reserved for async-plan names.
- **`E8300`–`E8399`**: `$vmem` safety, `__vetragot__`, ECC and checkpoint faults `E8301`–`E8317` (Section 8.6) and the `VmemErrc` slot `E8320`–`E8339` ([`memory-safety.md`](../engines/memory-safety.md), [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) Section 14).
- **`E8400`–`E8499`**: DataLoader, TensorData, and sharding errors `E8401`–`E8408` ([`std-dataloader-and-tensordata-library.md`](../std/ml-dl/std-dataloader-and-tensordata-library.md)).
- **`E8500`–`E8599`**: ORM, NoSQL, and dataframe enums (DB family overflow).
- **`E8600`–`E8899`**: File formats, serialization, archives, and codecs (`$std::file`) — enum slots only.
- **`E8900`–`E8999`**: Reserved. `E8999` is a range end only.
- **`E9000`–`E9199`**: Tensor Engine, Multidimensional Linear Algebra, Algebraic Containers & Polynomial Violations ([`tensor-engine.md`](../engines/tensor-engine.md) & [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md) — `E9001` `ERR_TENSOR_DIM_MISMATCH` on incompatible inner dimensions for `@` / `$matmul` or `*@` / `$dotprod`; `E9002` `ERR_TENSOR_BROADCAST_FAILED` on incompatible shapes for `@*` / `$elemul`; `E9003` `ERR_TENSOR_NON_SQUARE_EIGEN` on non-square matrix input to `$eigval` / `$eigvec`; `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID` on invalid axis mapping for `$diagconv`; `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` when an Einstein summation equation string fails validation in the [Regex Parser Engine](../engines/regex-parser-engine.md); `E9006` `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION` on host blocking synchronization in accelerator streams; `E9007` `ERR_TENSOR_OOM_FRAGMENTATION` on VRAM allocation exhaustion; `E9101` `ERR_VEC_DIM_MISMATCH` on mismatched vector dimensions; `E9102` `ERR_MAT_NON_CONFORMABLE` on matrix multiplication dimension mismatch; `E9103` `ERR_MAT_NON_SQUARE` on non-square matrix operations; `E9104` `ERR_MAT_SINGULAR` on singular matrix inversion; `E9105` `ERR_MAT_NON_POSITIVE_DEFINITE` on Cholesky decomposition failure; `E9106` `ERR_TENSOR_RANK_MISMATCH` on incompatible tensor rank; `E9107` `ERR_TENSOR_BROADCAST_INCOMPATIBLE` on tensor broadcasting failure; `E9108` `ERR_POLY_ZERO_DIVISOR` on polynomial division by zero; `E9109` `ERR_CROSS_PROD_INVALID_DIM` on vector cross product outside $\mathbb{R}^3$ or $\mathbb{R}^7$).
- **`E9200`–`E9299`**: Compiler, driver, and test toolchain engines (`E9201` `ERR_TEST_INVALID_TOLERANCE`).
- **`E9300`–`E9399`**: Bootstrap targets and backend gates: `E9301` stage-0 self-hosting attempted on an `OffloadMpuGpu` target (`NVIDIA_GPU`, `TPU`, `AWS_TRAINIUM_INFERENTIA`); `E9302` Apple Silicon `16 KiB` page misalignment during `Mach-O` / `$vmem` segment emit ([`targets.md`](../vetra/targets.md)).
- **`E9400`–`E9499`**: Reserved (toolchain growth).
- **`E9500`–`E9599`**: Accelerator target gates (`E9501` `NEFF` partition-allocation bounds check).
- **`E9600`–`E9699`**: ML/DL runtime (`MlError` `E9600`–`E9619`: `E9600` `NotFittedError`, `E9601` `ConvergenceWarning`).
- **`E9700`–`E9899`**: Network, process, and security engines (`E9701` `ERR_PROC_TINY_PTR_OUT_OF_RANGE` / `ProcError::TinyPtrOutOfRange`).
- **`E9900`–`E9999`**: Reserved. `E9999` is a range end only.
- **`E10000`–`E65535`**: Systems/backend/devtools/non-std (`E10000`–`E11999`), math & science (`E12000`–`E12999`), core std runtime (`E13000`–`E13999`), user and third-party packages (`E20000`–`E59999`), documentation examples (`E60000`–`E60999`) — see Section 8.1.

## 3.3 Warning & Error Suppression Directives (@warn, @error)
- Configures compiler linter behavior per module, struct, or function:

```vetra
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
| `style` | naming (`non_snake_case`, `non_camel_case_types`, `non_upper_case_globals`), unused imports/variables | `warn` | `-Wunused`, rustc style lints, `checkstyle` |
| `perf` | needless copies, `$vmem` tier thrash patterns, redundant `.clone()` | `warn` | clippy::perf |
| `suspicious` | float equality, shadowed binding, `?` on never-failing conversion | `warn` | `-Wextra`, clippy::suspicious |
| `pedantic` | cast truncation, missing docs, too-many-arguments | `allow` | `-Wpedantic`, clippy::pedantic |
| `unsafe` | `unsafe_pointer_cast`, `unsafe_block_without_comment` | `warn` (`deny` in `$realtime`) | `-Wcast-align`, `unsafe_op_in_unsafe_fn` |
| `deprecated` | use of `@deprecated(since, note)` items | `warn` | `-Wdeprecated-declarations`, `[[deprecated]]`, `@Deprecated` |
| `future_incompat` | constructs that will be errors in the next `$edition` | `warn` (reported in the build summary) | rustc future-incompat report |
| `docs` | `missing_docs`, `broken_intra_doc_link`, `docstring_unterminated` (`E0813`) | `warn` | `-Wdocumentation`, rustdoc lints, `pydocstyle` |

Attribute forms (`@warn`, `@error` of Section 3.3) per scope and the extra attribute `@warn.expect(<lint>)` — suppresses the lint *and* warns if the lint did **not** fire (`unfulfilled_lint_expectation`), preventing stale suppressions (Rust `#[expect]`, Java `@SuppressWarnings` has no such check):

```vetra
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
    $ret collect_all(done.into_iter().map(|r| r.map_err(AnyError::new)));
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

If a worker exceeds `max_restarts` within `period` (default `5` per `10 s`) the supervisor itself fails with `escalate`; at the root this ends the process with exit `101`. Failed task descriptors always go to `$tc.dead_letter_ch` with the diagnostic snapshot, so no job is lost silently. The FSM that implements this is `supervisor_worker_recovery_fsm` in [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) Section 10.3; resilience combinators (`Retry` with backoff + jitter, `CircuitBreaker`, `Bulkhead`) are in its Section 8.2.

> **PENDING CONVENTION (R2-A3-18)**: the strategy names and `max_restarts`/`period` keys are proposed spellings of the existing supervisor FSM configuration.

## 6.5 Isolation of Faults in Pipelines (`$pl` / `$ppl`)

- A fault in stage `k` of a serial `$pl` marks token `t` as poisoned; later stages pass the poisoned token through untouched (no work done) and the sink routes it to the DLQ with the stage index, so throughput of healthy tokens is unaffected.
- In differentiable `$ppl` pipelines (WUBE autograd), a fault during the forward pass aborts the tape for that micro-batch only; the gradient accumulators of previous micro-batches are untouched; severed VJP paths are `E6003`, non-finite gradients `E6006`.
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
| `signal`, `sigaction`, `raise` | `<signal.h>` | trap bridge in [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) Section 7 | mapped |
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
- Std API of every item above: [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md), [`std-exceptions-library.md`](../std/core/std-exceptions-library.md); interrupts/traps: [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md).
- Compiler pipeline that emits diagnostics: [`compilation-engine.md`](../engines/compilation-engine.md); memory-safety diagnostics: [`memory-safety.md`](../engines/memory-safety.md).
- Build-profile keys used here (`panic`, `overflow-checks`, `debug-assertions`, `contracts`): [`directives-and-build-profiles.md`](directives-and-build-profiles.md) and [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.2.
- Package-band manifest key (`$error_band`): [`modules-and-package-manager.md`](modules-and-package-manager.md).


---

# 8. ERROR-CODE REGISTRY & `@error_band` (`ERR-RANGE`)

This section is the **single authoritative numeric error-code registry** of Vetra. It covers every compile-time diagnostic, every runtime standard-library module, engine driver, and `non-std` subsystem, and every third-party package (resolving `MATH-GAP-1`, `GAP-SD-01`, `GAP-BUS-001`, `GAP-SYS-ERR`, `ENG-ERRCODES`, and `GAP-ML-01`). It formally blesses module-local symbolic `$enum` error types (`ERR_<LIB>_*`) and binds each of them to exactly one registry band through the **mandatory** `@error_band` attribute.

## 8.1 Registry Principles

- **One grammar**: a registry code is `E` followed by 4 or 5 decimal digits (`E0382`, `E8320`, `E13007`); value `1 <= n <= 65535`. The former `R####` prefix does not exist (Section 8.8).
- **One meaning**: every code has exactly one meaning; a code is never reused for a different meaning. A retired meaning keeps its number reserved (comment `# retired`).
- **One band**: every code lies inside exactly one band of Section 8.2; every error `$enum` owns exactly one non-overlapping band (a band belongs to exactly one enum type; the same enum declared in two documents — `Errc`, `ProcessError`, `MathError` — shares its band).
- **Blocks**: runtime bands are contiguous, non-overlapping, 100-aligned blocks. Each block lists (i) a *reserved legacy struct set* — the numeric `$struct: ... { u32 code <- NNNNu; ... }` codes that `std-errors` and the engine documents define, kept verbatim — and (ii) per-enum *slots* allocated after them.
- **Slot width** per enum = `max(20, ceil(2 x variants / 10) x 10)` (at least 2x headroom for new variants). Every block keeps at least 20 free codes. A published slot is stable: a new enum takes the next free slot of its block (first-free column of Section 8.3), never an existing one.
- **Range markers**: band-start and band-end codes (`E7000`, `E8000`, `E9999`, ...) are range markers only; no diagnostic is issued with them unless Section 8 lists them explicitly.

## 8.2 Master Band Table

The following table is normative; the compiler, the registrar, and the documentation validator embed it.

| Range | Domain | Owner (docs / modules) | Notes |
| :-- | :-- | :-- | :-- |
| `E0001`–`E0299` | Lexical scanning, literals, tokens | vetrac lexer | compile-time; `E0001`-range references stay valid |
| `E0300`–`E0599` | Memory-safety parity (Rust-style): `E0382` use-after-move, `E0401` index bounds, `E0502` aliasing-xor-mutability | borrow checker, memory-safety.md | memory-safety parity sub-slot |
| `E0600`–`E0800` | Syntax / declaration / parse (`E0800` reserved) | vetrac parser | compile-time |
| `E0801`–`E0810` | Dunder rules (`E_DUNDER_*`, `E_FORBIDDEN_*`) | dunder-variables-and-special-identifiers.md | verbatim |
| `E0811`–`E0814` | Lexical/bootstrap codes: `E0811` legacy `ret`/`yld`/`yield`/`$return:`, `E0812` unterminated `/? ?/`, `E0813` unterminated triple-quote, `E0814` missing required engine dunder (`__pipeline__`) | lexical and dunder conventions | assigned |
| `E0815`–`E0999` | reserved (lexical/dunder growth) | - | `E0999` is a range end only |
| `E1000`–`E1999` | Type system: mismatches, widths, conversions | type checker | `E1042` implicit narrowing, `E1488` RTTI disabled; `E1100`–`E1119` = error-band diagnostics (Section 8.5) |
| `E2000`–`E2999` | Borrow checker, lifetimes, aliasing | borrow checker | `E2104` use after channel handoff |
| `E3000`–`E3999` | Concurrency, thread binding, pipeline stalls | - | compile-time |
| `E4000`–`E4999` | `$stmac` state/transition rules | state-machines.md | `E4001` (`$state_*` struct rule) |
| `E5000`–`E5999` | Hardware arch, unsupported opcodes, memory-tier violations | - | compile-time |
| `E6000`–`E6499` | `$std::dl` / `$ppl` / WUBE compile-time diagnostics | std-dl-library, WUBE, compilation-engine | `E6001`-`E6007`; `DlError` band `E6001..E6099` |
| `E6500`–`E6999` | reserved | - | headroom for compile-time growth |
| `E7000`–`E7099` | Crypto core (PyCA parity set `E7001`-`E7011` + `CryptoError`, `_Reasons`) | std-crypto-library | block |
| `E7100`–`E7199` | SSL/TLS, pyOpenSSL, X.509 extensions (`E7101`-`E7115`) | std-ssl-tls-library | block |
| `E7200`–`E7299` | HTTP, scraping, browser automation (`E7201`-`E7220`) | std-http-client, std-browser-scraping | block |
| `E7300`–`E7399` | Sockets, core net, net-automation enums | std-net-library, std-net-automation-library | block |
| `E7400`–`E7799` | Crypto libraries (PKI, cipher, hash/KDF, DH/ECC, PQ, ZK/MPC/FHE, RNG) | std/crypto/* | packed slots |
| `E7800`–`E7999` | reserved (security/network growth) | - |  |
| `E8000`–`E8099` | Relational DB / DB-API / ORM-NoSQL driver structs (`E8001`-`E8022`) + DB enums | std-db-library, std-db-sqlalchemy-library | block |
| `E8100`–`E8199` | Graphs, trees, constraints, store formats (`E8101`-`E8116`) | std/graphs/* | reserved set only (no enums) |
| `E8200`–`E8299` | Interrupts, traps, hardware faults (`E8201`-`E8218`); `E8230`-`E8239` reserved for async-plan names | std-interrupts-library | block |
| `E8300`–`E8399` | `$vmem` safety, ECC, checkpoint (`E8301`-`E8317`) + `VmemErrc` | memory-safety.md, std-errors sec.14 | VMEM codes: Section 8.6 |
| `E8400`–`E8499` | DataLoader / TensorData / sharding (`E8401`-`E8408`) | std-dataloader-and-tensordata-library | block |
| `E8500`–`E8599` | ORM, NoSQL, dataframe enums (DB family overflow) | std-db-orm/nosql, std-dataframe | block |
| `E8600`–`E8899` | File formats, serialization, archives, codecs | std/file/* | packed slots |
| `E8900`–`E8999` | reserved | - |  |
| `E9000`–`E9199` | Tensor engine / vector / matrix / polynomial (`E9001`-`E9007`, `E9101`-`E9109`) | tensor-engine, containers-vector,matrix,tensor-and-polynomials | tensor numbers `E9001`–`E9109` live here |
| `E9200`–`E9299` | Compiler / driver / test toolchain engines (`E9201`) | compilation, execution, debug, testing engines | toolchain engines |
| `E9300`–`E9399` | Bootstrap targets & backend gates (`E9301`, `E9302`) | docs/vetra/targets.md, bootstrap docs | bootstrap targets |
| `E9400`–`E9499` | reserved (toolchain growth) | - |  |
| `E9500`–`E9599` | Accelerator target gates (`E9501` NEFF partition bounds) | targets, tensor-engine |  |
| `E9600`–`E9699` | ML/DL runtime (`MlError` `E9600..E9619`; `E9600` NotFitted, `E9601` ConvergenceWarning) | std-ml-library |  |
| `E9700`–`E9899` | Network / process / security engines (`E9701` TinyPtrOutOfRange) | network-engine, process-and-hardware-control, security-and-cryptography |  |
| `E9900`–`E9999` | reserved | - | `E9999` is a range end only |
| `E10000`–`E11999` | Systems, backend, devtools, non-std (`ProcessError` `E10101..E10130`, kernel, bus, daemon, backend, devtools, virt, ...) | std/systems, std/backend, std/devtools, non-std/* |  |
| `E12000`–`E12999` | Math, numerics, linear algebra, signals, science  | std/math/*, std/science/* | former `R####` math band, now `E`-prefixed (Section 8.8) |
| `E13000`–`E13999` | Core std runtime: `Errc` (offset mode), `ChannelError`, `ScanErrorKind`, `CastErrorKind`; `E13400`–`E13899` provisional `external`-mode registrations (Section 8.13) | std/core/* |  |
| `E14000`–`E18999` | Reserved; symbolic ordinal ids are names, not numbers (Section 8.9) | - |  |
| `E19000`–`E19999` | reserved | - |  |
| `E20000`–`E59999` | User & third-party package bands (allocated per package) | registrar | Section 8.10 |
| `E60000`–`E60999` | Documentation examples & test fixtures (`FileError`, `ConfigError`, `TransportError`, `StorageErrorKind`, `AuthError`, `E60200`); never used by real libraries | conventions/*, std-errors custom section |  |
| `E61000`–`E65535` | reserved | - | `u16` ceiling |

## 8.3 Runtime Blocks, Reserved Legacy Sets & Enum Slots

| Block | Range | Domain | Owner | Reserved legacy sets | Enum slots | First free | Free |
| :-- | :-- | :-- | :-- | :-- | --: | :-- | --: |
| DL | `E6000`–`E6499` | $std::dl / $ppl compile-time diagnostics + DlError | std-dl-library, weights-update-and-backpropagation-engine, compilation-engine | E6001-E6007 | 1 (`DlError` `E6001..E6099`) | `E6100` | 400 |
| CRYPTO_CORE | `E7000`–`E7099` | Crypto core (PyCA parity) | std-crypto-library, std-errors-and-exceptions-library | E7001-E7011 | 2 | `E7070` | 30 |
| TLS | `E7100`–`E7199` | SSL/TLS, pyOpenSSL & X.509 extensions | std-ssl-tls-library | E7101-E7115 | 1 | `E7140` | 60 |
| NETCLIENT | `E7200`–`E7299` | HTTP clients, browser automation, crawling & net-automation | std-http-client-library, std-browser-scraping-library | E7201-E7220 | 2 | `E7280` | 20 |
| NETCORE | `E7300`–`E7399` | Sockets, core networking & net-automation | std-net-library, std-net-automation-library | - | 2 | `E7350` | 50 |
| CRYPTO_LIBS | `E7400`–`E7799` | Crypto libraries (PKI, symmetric, hash/KDF, DH/ECC, PQ, ZK/MPC/FHE, RNG) | std/crypto/* | - | 7 | `E7550` | 250 |
| DB | `E8000`–`E8099` | Relational DB, DB-API, ORM | std-db-library, std-db-sqlalchemy-library | E8001-E8022 | 2 | `E8070` | 30 |
| GRAPH | `E8100`–`E8199` | Graphs, trees, constraints & store formats | std/graphs/* | E8101-E8116 | 0 | `E8100` | 100 |
| INTR | `E8200`–`E8299` | Interrupts, traps & hardware faults | std-interrupts-library | E8201-E8218; E8230-E8239 | 0 | `E8200` | 100 |
| VMEM | `E8300`–`E8399` | $vmem memory-safety, ECC, checkpoint | memory-safety, std-errors (VMEM structs), std-memory-ops | E8301-E8317 | 1 | `E8340` | 60 |
| DATA | `E8400`–`E8499` | DataLoader, TensorData, sharding | std-dataloader-and-tensordata-library | E8401-E8408 | 0 | `E8400` | 100 |
| DBX | `E8500`–`E8599` | ORM, NoSQL drivers & dataframes (DB family overflow) | std-db-orm-library, std-db-nosql-library, std-dataframe-library | - | 3 | `E8560` | 40 |
| FILE | `E8600`–`E8899` | File formats, serialization, archives, codecs | std/file/* | - | 11 | `E8820` | 80 |
| TENSOR | `E9000`–`E9199` | Tensor engine, vectors, matrices, polynomials | tensor-engine, containers-vector,matrix,tensor-and-polynomials | E9001-E9007; E9101-E9109 | 0 | `E9000` | 200 |
| TOOLCHAIN | `E9200`–`E9299` | Compiler/driver/test toolchain engines | compilation-engine, execution-engine, debug-engine, testing-and-benchmarking | E9201 | 0 | `E9200` | 100 |
| TARGETS | `E9300`–`E9399` | Bootstrap targets & backend gates | docs/vetra/targets.md, bootstrap docs | E9301-E9302 | 0 | `E9300` | 100 |
| TOOLRESV | `E9400`–`E9499` | Reserved (toolchain growth) | - | - | 0 | `E9400` | 100 |
| ACCEL | `E9500`–`E9599` | Accelerator target gates (NEFF/TPU/NPU) | targets, tensor-engine | E9501 | 0 | `E9500` | 100 |
| ML | `E9600`–`E9699` | ML/DL runtime ($std::ml) | std-ml-library and ml-dl docs | - | 1 | `E9620` | 80 |
| ENGSEC | `E9700`–`E9899` | Network, process & security engines | network-engine, process-and-hardware-control, security-and-cryptography | E9701 | 0 | `E9700` | 200 |
| SYS | `E10000`–`E11999` | Systems, backend, devtools & non-std | std/systems, std/backend, std/devtools, non-std/* | - | 35 | `E10980` | 1020 |
| MATHSCI | `E12000`–`E12999` | Math, numerics, linear algebra, signals & science  | std/math/*, std/science/* | - | 28 | `E12560` | 440 |
| CORE | `E13000`–`E13999` | Core std runtime ($std::errors, io, mem) | std-errors-and-exceptions-library, std-exceptions-library, std-io-library, std-memory-ops-and-casting-library | - | 3 | `E13260` | 740 |
| DOC | `E60000`–`E60999` | Documentation examples & test fixtures (never used by real libraries) | conventions/*, std-errors custom-error examples | - | 5 | `E60100` | 900 |

Per-enum slots are listed in Section 8.12 (every declaration also carries its band in its own `@error_band`). The per-code lists of Section 3.2 (`E6001`–`E6007`, `E7001`–`E7011`, `E7101`–`E7115`, `E7201`–`E7220`, `E8001`–`E8022`, `E8101`–`E8116`, `E8201`–`E8218`, `E8401`–`E8408`, `E9001`–`E9007`, `E9101`–`E9109`) are the reserved legacy sets: struct-style error types (`$struct: X { u32 code <- NNNNu; str error_id <- "E...."; ... }`) need no attribute, but their `code` MUST lie in a reserved legacy set or a registered package band, and `error_id` MUST equal `"E"` + code.

## 8.4 Compile-Time Sub-Slots and Additions

- `E0300`–`E0599` hosts `E0382`, `E0401`, and `E0502` (Rust-style memory-safety parity). `E0401` is the *index-bounds* diagnostic; `ProcError::TinyPtrOutOfRange` is `E9701`.
- `E0801`–`E0810` are the dunder diagnostics (verbatim); `E0811`–`E0814` are the lexical/bootstrap codes of Section 3.2; `ERR_MOD_501` remains the `$export` guard for dunders (a symbolic id, not a numeric code).
- `E1100`–`E1119` are the error-band diagnostics of Section 8.5.
- `E6001`–`E6012` belong to the `DlError` band `E6001..E6099` (Section 8.12).

## 8.5 `@error_band` Attribute: Grammar and Semantics

### 8.5.1 Syntax

```text
error_band_attr := "@error_band" "(" band_lit [ "," "discr" ":" mode_lit ] ")" ;
band_lit       := "\"" code ".." code "\"" ;           # e.g. "E8320..E8339"  (exactly two dots, no spaces)
code           := "E" digit digit digit digit [ digit ] ; # 4 or 5 decimal digits, value 1 <= n <= 65535
mode_lit       := "\"absolute\"" | "\"offset\"" | "\"external\"" ;   # default "absolute"
```

The attribute stands on the line(s) immediately before the `$enum` header (other attributes may be interleaved). **`@error_band` is mandatory**: *exactly one* per error `$enum` in every std, non-std, engine, cli, and conventions document, and in every third-party package; an error `$enum` without it is a compile-time error (`E1100`).

### 8.5.2 Semantics

- An *error `$enum`* is an `$enum` that (i) appears as `E` in `Result[T, E]` / `Err(...)`, or (ii) implements the `$std::errors` `Error` trait, or (iii) (documentation-validator heuristic) has a name ending in `Error`, `Err`, `Errors`, `Errc`, `Fault`, `Diagnostic`, `Exception`, `ErrorKind`, or has any `ERR_*` / `Err<Reason>` variant.
- **Absolute mode** (default): a variant's *registry code number* equals its discriminant. The first variant without `= n` gets `lo`; every later implicit variant gets previous + 1; an explicit `Name = n` uses `n`, an integer literal inside `[lo, hi]`. Payload variants (`ErrFoo(u32)`) cannot carry `= n`; they take the next sequential number. Discriminants are therefore **absolute registry numbers, not zero-based**: `A = 0, B = 1` is written `A = 8700, B = 8701` in band `E8700..E8719`.
- **Offset mode** (`discr: "offset"`): explicit discriminants are externally mandated numbers (POSIX `errno`, `0..131`) and are kept as-is; the registry code is `lo + discriminant`, which must be `<= hi`. Used by `Errc` (`@error_band("E13000..E13199", discr: "offset")`).
- **External mode** (`discr: "external"`): the enum is annotated for registration only; its discriminants are protocol, ISA, or application values (HTTP statuses, gRPC codes, exit codes, signal numbers, CPU vectors) or its variants are classifications rather than error codes. The band is a nominal reservation of the type's identity inside the provisional range `E13400`–`E13899` (Section 8.13); discriminants are *not* registry codes and are exempt from `E1102` and `E1109`.
- **Code string**: `"E"` + the decimal number zero-padded to at least 4 digits (`E0382`, `E8320`, `E13007`). `error_id` fields of error structs and `--json` / `--sarif` output use this string; diagnostics print `[E8320] VmemErrc::Tier0CacheExhausted`.
- **Underlying type** must hold `hi`: `uint16` / `u16` or wider (an 8-bit underlying type is rejected for every absolute/offset registry enum, e.g. `ChannelError : uint8` is written `uint16`). An omitted underlying type is inferred as the narrowest of `uint16` / `uint32` that holds `hi`.
- A band must be a slot registered in Section 8.12 / 8.13 (the compiler embeds the table) or a registered package band (Section 8.10). Bands of different enums never intersect; one enum declared in two documents shares its band.
- **Third-party and example bands**: a package declares its bands inside the package range `E20000`–`E59999` (Section 8.10); documentation examples and test fixtures use only `E60000`–`E60999`, which real libraries never use.

### 8.5.3 Band Diagnostics (`E1100`–`E1119`, type-system band)

| Code | Symbolic | Trigger |
| :-- | :-- | :-- |
| `E1100` | `ERR_BAND_MISSING` | error `$enum` without `@error_band` |
| `E1101` | `ERR_BAND_MALFORMED` | attribute string does not match the grammar, `lo > hi`, or `discr` mode unknown |
| `E1102` | `ERR_BAND_VARIANT_OUT_OF_RANGE` | explicit or implicit discriminant outside `[lo, hi]` |
| `E1103` | `ERR_BAND_DUPLICATE_CODE` | two variants of one enum resolve to the same code |
| `E1104` | `ERR_BAND_OVERLAP` | band intersects the band of another enum (any package) |
| `E1105` | `ERR_BAND_UNREGISTERED` | band is not a registered slot / lies outside the owner's block |
| `E1106` | `ERR_BAND_MULTIPLE` | more than one `@error_band` on one enum |
| `E1107` | `ERR_BAND_EXHAUSTED` | more variants than codes in the band |
| `E1108` | `ERR_BAND_RESERVED_RANGE` | enum band or explicit value inside a reserved legacy struct set / reserved block |
| `E1109` | `ERR_BAND_UNDERLYING_TOO_NARROW` | underlying integer type cannot hold `hi` (e.g. `uint8`) |

`E1110`–`E1119` are reserved for future band rules. The vague "compile-time diagnostic (`E1000`-range)" outcome for out-of-band discriminants is replaced by `E1102`.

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

`E8318`–`E8319` are reserved; `VmemErrc` takes slot `E8320..E8339`; `E8340`–`E8399` are free.

## 8.7 Formal Blessing of Module-Local Symbolic `$enum` Errors (`ERR_<LIB>_*`)

Standard library modules, engine drivers, and `non-std` packages are **formally blessed** to expose strongly-typed, module-local `$enum` error types (e.g., `ProcessError`, `BusError`, `MathError`, `ModelFormatError`) whose variants use either `ERR_<LIB>_*` symbolic names or `Err<Reason>` PascalCase names, without requiring every call site to manipulate raw integer error codes.

### Normative Rules
1. **Band Ownership**: Every `$enum` error type declared in a stdlib, engine, `non-std`, or third-party module MUST declare its assigned registry band with exactly one `@error_band("E####..E####")` (Section 8.5); there is no alternative mapping form.
2. **Deterministic Mapping**: Each symbolic variant maps 1-to-1 to a stable registry code: in absolute mode the code equals the discriminant (`ProcessError::ERR_PROC_BINARY_NOT_FOUND -> "E10101"`, `MathError::ERR_MATH_DOMAIN -> "E12000"`).
3. **Naming**: variants of every error `$enum` are `ERR_<LIB>_<REASON>` (upper snake case); `<LIB>` is a module prefix `[A-Z][A-Z0-9]{1,11}` unique across the registry (suggested prefixes in Section 8.12; existing in-document prefixes such as `ERR_PROC_`, `ERR_PPL_`, `ERR_VMEM_`, `ERR_TENSOR_`, `ERR_MAT_` are grandfathered). Legacy PascalCase `Err<Reason>` / `<Reason>Error` variants remain legal; new variants should use `ERR_<LIB>_*`. Struct error names stay `PascalCase` `...Error` / `...Exception` / `...Fault`.
4. **Zero-Cost Propagation**: Inside `Result[T, E]`, the `$enum` discriminant is a compact integer (`uint16` or wider; or a tagged union when carrying payload such as `ErrSpawnFailed(int32)`), incurring zero heap allocation.
5. **CLI & `--json`/`--sarif` Emission**: When an unhandled `Err(E)` is surfaced to a diagnostic sink, the runtime formats both the symbolic variant name and its registry code (`[E10101] ProcessError::ERR_PROC_BINARY_NOT_FOUND`).

## 8.8 The `R####` Prefix Is Removed

The former runtime-math prefix `R` does not exist in the registry; math, numerics, linear algebra, signals, and science enums use `E12000`–`E12999`. Rationale: no library ever defined an individual `R`-code, and a second prefix would require a second grammar, a second `error_id` shape, and two collision domains.

## 8.9 Symbolic Ordinal Ids Are Names, Not Numbers

Symbolic ordinal ids (`ERR_ALGO_003`, `WARN_MOD_401`, `FPE-E010`, `ERR-FFI-001`) are *names*, never numeric registry codes: they never appear as `@error_band` variants and never as `error_id` numbers, and they do not occupy `E####` numbers. Rule: `ERR_<PFX>_NNN` / `WARN_<PFX>_NNN` / `FPE-ENNN` / `ERR-FFI-NNN`; each `<PFX>` is registered once, and `NNN` is unique within a prefix and defined in exactly one document.

## 8.10 Third-Party Packages, User Bands, and Documentation Examples

- **`E20000`–`E59999`** are user and third-party package bands. Each package is granted one or more non-overlapping contiguous bands inside this range; the registrar keeps the allocation table, and the compiler resolves `E1104` (overlap) and `E1105` (unregistered) against it. A package declares its `@error_band` values exactly like a standard-library module.
  - **PENDING CONVENTION (R2-A3-20)**: the manifest mechanism that carries a package's allocated band is the `$error_band` field of `registrar.pkg.yml`, proposed in [`modules-and-package-manager.md`](modules-and-package-manager.md) Section 1.2; until the owner confirms it, package bands are assigned by the registrar out of band.
- **`E60000`–`E60999`** are reserved for documentation examples and test fixtures (`FileError` `E60000..E60019`, `ConfigError` `E60020..E60039`, `TransportError`, `StorageErrorKind`, `AuthError` `E60080..E60099`, free-form example strings from `E60100`, e.g. `E60200`). Real libraries MUST NOT use this band (`E1105`). The same rule means an example in any document may use any code inside `E60000`–`E60999` without registering it.
- Non-registry numeric literals (MongoDB native error 11000, HTTP statuses, gRPC codes, exit codes, signal numbers, CPU vectors) are not registry codes and are never written with an `E` prefix.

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

Every row is declared with `@error_band("<band>")` on the line directly before its `$enum` header (absolute mode unless stated). Suggested `ERR_<LIB>` prefix in the last column. `Errc`, `ProcessError`, and `MathError` are declared in two documents and share one band.

| File | Enum | `@error_band` | Variants | Width | Suggested `<LIB>` |
| :-- | :-- | :-- | --: | --: | :-- |
| std/ml-dl/std-dl-library.md | `DlError` | `E6001..E6099` | 12 | 99 | `ERR_DL_` |
| std/crypto/std-crypto-library.md | `CryptoError` | `E7020..E7039` | 2 | 20 | `ERR_CRYPTO_` |
| std/crypto/std-crypto-library.md | `_Reasons` | `E7040..E7069` | 11 | 30 | `ERR_REASONS_` |
| std/crypto/std-ssl-tls-library.md | `SslErrorKind` | `E7120..E7139` | 7 | 20 | `ERR_SSL_` |
| std/net/std-http-client-library.md | `HttpClientError` | `E7230..E7259` | 11 | 30 | `ERR_HTTP_CLIENT_` |
| std/net/std-browser-scraping-library.md | `BrowserCrawlError` | `E7260..E7279` | 9 | 20 | `ERR_BROWSER_CRAWL_` |
| std/net/std-net-library.md | `NetError` | `E7300..E7329` | 11 | 30 | `ERR_NET_` |
| std/net/std-net-automation-library.md | `NetAutoError` | `E7330..E7349` | 9 | 20 | `ERR_NET_AUTO_` |
| std/crypto/std-crypto-x509-pki-library.md | `X509PkiError` | `E7400..E7419` | 10 | 20 | `ERR_X509_PKI_` |
| std/crypto/std-crypto-symmetric-library.md | `CipherError` | `E7420..E7449` | 12 | 30 | `ERR_CIPHER_` |
| std/crypto/std-crypto-hash-kdf-library.md | `HashKdfError` | `E7450..E7469` | 10 | 20 | `ERR_HASH_KDF_` |
| std/crypto/std-crypto-dh-ecc-library.md | `DhEccError` | `E7470..E7489` | 7 | 20 | `ERR_DH_ECC_` |
| std/crypto/std-crypto-pq-protocols-library.md | `PqProtoError` | `E7490..E7509` | 9 | 20 | `ERR_PQ_PROTO_` |
| std/crypto/std-crypto-zk-mpc-fhe-library.md | `ZkMpcFheError` | `E7510..E7529` | 8 | 20 | `ERR_ZK_MPC_FHE_` |
| std/crypto/std-crypto-math-rng-library.md | `MathRngError` | `E7530..E7549` | 10 | 20 | `ERR_MATH_RNG_` |
| std/db/std-db-library.md | `DbErrorKind` | `E8030..E8049` | 7 | 20 | `ERR_DB_` |
| std/db/std-db-sqlalchemy-library.md | `SqlAlchemyError` | `E8050..E8069` | 7 | 20 | `ERR_SQL_ALCHEMY_` |
| std/core/std-errors-and-exceptions-library.md | `VmemErrc` | `E8320..E8339` | 9 | 20 | `ERR_VMEM_` |
| std/db/std-db-orm-library.md | `OrmErrorKind` | `E8500..E8519` | 6 | 20 | `ERR_ORM_` |
| std/db/std-db-nosql-library.md | `NoSqlErrorKind` | `E8520..E8539` | 6 | 20 | `ERR_NO_SQL_` |
| std/db/std-dataframe-library.md | `DataFrameError` | `E8540..E8559` | 6 | 20 | `ERR_DATA_FRAME_` |
| std/file/std-file-json-jsonl-library.md | `JsonError` | `E8600..E8619` | 8 | 20 | `ERR_JSON_` |
| std/file/std-file-csv-tsv-library.md | `CsvErrorKind` | `E8620..E8639` | 6 | 20 | `ERR_CSV_` |
| std/file/std-file-xml-html-library.md | `XmlHtmlError` | `E8640..E8659` | 6 | 20 | `ERR_XML_HTML_` |
| std/file/std-file-yaml-toml-ini-library.md | `ConfigFormatError` | `E8660..E8679` | 6 | 20 | `ERR_CONFIG_FORMAT_` |
| std/file/std-file-text-markdown-library.md | `TextMarkdownError` | `E8680..E8699` | 4 | 20 | `ERR_TEXT_MARKDOWN_` |
| std/file/std-file-parquet-arrow-library.md | `ParquetArrowError` | `E8700..E8719` | 7 | 20 | `ERR_PARQUET_ARROW_` |
| std/file/std-file-sqlite-hdf5-binary-library.md | `BinaryStoreError` | `E8720..E8739` | 7 | 20 | `ERR_BINARY_STORE_` |
| std/file/std-file-archive-bundle-library.md | `ArchiveError` | `E8740..E8759` | 8 | 20 | `ERR_ARCHIVE_` |
| std/file/std-file-excel-library.md | `ExcelError` | `E8760..E8779` | 6 | 20 | `ERR_EXCEL_` |
| std/file/std-file-pdf-docx-library.md | `DocumentFormatError` | `E8780..E8799` | 6 | 20 | `ERR_DOCUMENT_FORMAT_` |
| std/file/std-file-media-formats-library.md | `MediaError` | `E8800..E8819` | 5 | 20 | `ERR_MEDIA_` |
| std/ml-dl/std-ml-library.md | `MlError` | `E9600..E9619` | 9 | 20 | `ERR_ML_` |
| conventions/error-handling-and-diagnostics.md | `ProcessError` | `E10101..E10130` | 3 | 30 | `ERR_PROCESS_` |
| std/systems/std-process-library.md | `ProcessError` | `E10101..E10130` | 12 | 30 | `ERR_PROCESS_` |
| std/systems/std-kernel-library.md | `KernelError` | `E10200..E10229` | 12 | 30 | `ERR_KERNEL_` |
| std/systems/std-driver-library.md | `DriverError` | `E10230..E10259` | 11 | 30 | `ERR_DRIVER_` |
| std/systems/std-firmware-library.md | `FirmwareError` | `E10260..E10279` | 10 | 20 | `ERR_FIRMWARE_` |
| std/systems/std-bus-library.md | `BusError` | `E10280..E10329` | 22 | 50 | `ERR_BUS_` |
| std/systems/std-daemon-library.md | `DaemonError` | `E10330..E10359` | 13 | 30 | `ERR_DAEMON_` |
| std/systems/std-engine-library.md | `EngineError` | `E10360..E10379` | 10 | 20 | `ERR_ENGINE_` |
| std/backend/std-backend-library.md | `BackendError` | `E10380..E10409` | 11 | 30 | `ERR_BACKEND_` |
| std/backend/std-backend-api-library.md | `ApiError` | `E10410..E10429` | 9 | 20 | `ERR_API_` |
| std/backend/std-backend-orm-auth-library.md | `OrmAuthError` | `E10430..E10459` | 11 | 30 | `ERR_ORM_AUTH_` |
| std/backend/std-backend-workers-library.md | `WorkersError` | `E10460..E10479` | 8 | 20 | `ERR_WORKERS_` |
| std/backend/std-backend-fullstack-library.md | `FullstackError` | `E10480..E10499` | 7 | 20 | `ERR_FULLSTACK_` |
| std/backend/std-backend-desktop-library.md | `DesktopError` | `E10500..E10519` | 8 | 20 | `ERR_DESKTOP_` |
| std/devtools/std-devtools-library.md | `DevtoolsError` | `E10520..E10539` | 7 | 20 | `ERR_DEVTOOLS_` |
| std/devtools/std-devtools-cli-library.md | `CliError` | `E10540..E10559` | 8 | 20 | `ERR_CLI_` |
| std/devtools/std-devtools-sysdev-library.md | `SysdevError` | `E10560..E10579` | 9 | 20 | `ERR_SYSDEV_` |
| std/devtools/std-devtools-firmware-library.md | `DevtoolsFirmwareError` | `E10580..E10599` | 10 | 20 | `ERR_DEVTOOLS_FIRMWARE_` |
| std/devtools/std-devtools-gui-library.md | `DevtoolsGuiError` | `E10600..E10619` | 6 | 20 | `ERR_DEVTOOLS_GUI_` |
| std/devtools/std-devtools-tui-library.md | `TuiError` | `E10620..E10639` | 5 | 20 | `ERR_TUI_` |
| std/devtools/std-devtools-webui-library.md | `WebuiError` | `E10640..E10659` | 7 | 20 | `ERR_WEBUI_` |
| non-std/net/lib-net-edge-library.md | `EdgeError` | `E10660..E10679` | 8 | 20 | `ERR_EDGE_` |
| non-std/net/lib-net-nat-library.md | `NatError` | `E10680..E10699` | 7 | 20 | `ERR_NAT_` |
| non-std/sys/lib-sys-cluster-library.md | `ClusterError` | `E10700..E10719` | 7 | 20 | `ERR_CLUSTER_` |
| non-std/sys/lib-sys-ipc-library.md | `SysIpcError` | `E10720..E10739` | 9 | 20 | `ERR_SYS_IPC_` |
| non-std/sys/lib-sys-mq-streaming-library.md | `MqError` | `E10740..E10759` | 7 | 20 | `ERR_MQ_` |
| non-std/sys/lib-sys-observability-security-library.md | `SysSecError` | `E10760..E10779` | 7 | 20 | `ERR_SYS_SEC_` |
| non-std/sys/lib-sys-proc-sandbox-library.md | `SysProcError` | `E10780..E10799` | 6 | 20 | `ERR_SYS_PROC_` |
| non-std/sys/lib-sys-storage-distrib-library.md | `SysStoreError` | `E10800..E10819` | 7 | 20 | `ERR_SYS_STORE_` |
| non-std/virt/lib-virt-hypervisor-library.md | `HypervisorError` | `E10820..E10839` | 7 | 20 | `ERR_HYPERVISOR_` |
| non-std/virt/lib-virt-container-library.md | `ContainerError` | `E10840..E10859` | 7 | 20 | `ERR_CONTAINER_` |
| non-std/virt/lib-virt-cgroup-library.md | `CgroupError` | `E10860..E10879` | 6 | 20 | `ERR_CGROUP_` |
| non-std/virt/lib-virt-enclave-library.md | `EnclaveError` | `E10880..E10899` | 7 | 20 | `ERR_ENCLAVE_` |
| non-std/virt/lib-virt-memory-library.md | `VirtMemoryError` | `E10900..E10919` | 10 | 20 | `ERR_VIRT_MEMORY_` |
| non-std/virt/lib-virt-sandbox-library.md | `VirtSandboxError` | `E10920..E10939` | 10 | 20 | `ERR_VIRT_SANDBOX_` |
| non-std/virt/lib-virt-virtio-library.md | `VirtioError` | `E10940..E10959` | 10 | 20 | `ERR_VIRTIO_` |
| non-std/virt/lib-virt-wasm-library.md | `VirtWasmError` | `E10960..E10979` | 10 | 20 | `ERR_VIRT_WASM_` |
| conventions/error-handling-and-diagnostics.md | `MathError` | `E12000..E12019` | 3 | 20 | `ERR_MATH_` |
| std/math/std-math-library.md | `MathError` | `E12000..E12019` | 9 | 20 | `ERR_MATH_` |
| std/math/std-advanced-math-library.md | `AdvMathError` | `E12020..E12039` | 5 | 20 | `ERR_ADV_MATH_` |
| std/math/std-numerics-library.md | `NumericsError` | `E12040..E12059` | 8 | 20 | `ERR_NUMERICS_` |
| std/math/std-advmath-calculus-limits-library.md | `CalculusError` | `E12060..E12079` | 4 | 20 | `ERR_CALCULUS_` |
| std/math/std-advmath-combinatorics-prob-library.md | `CombinatoricsProbError` | `E12080..E12099` | 4 | 20 | `ERR_COMBINATORICS_PROB_` |
| std/math/std-advmath-diffeq-library.md | `DiffEqError` | `E12100..E12119` | 5 | 20 | `ERR_DIFF_EQ_` |
| std/math/std-advmath-geometry-fields-library.md | `QhullError` | `E12120..E12139` | 3 | 20 | `ERR_QHULL_` |
| std/math/std-advmath-geometry-fields-library.md | `GeometryFieldError` | `E12140..E12159` | 4 | 20 | `ERR_GEOMETRY_FIELD_` |
| std/math/std-advmath-roots-optimize-library.md | `OdrError` | `E12160..E12179` | 3 | 20 | `ERR_ODR_` |
| std/math/std-advmath-roots-optimize-library.md | `RootsOptimizeError` | `E12180..E12199` | 5 | 20 | `ERR_ROOTS_OPTIMIZE_` |
| std/math/std-advmath-series-approx-library.md | `SeriesApproxError` | `E12200..E12219` | 4 | 20 | `ERR_SERIES_APPROX_` |
| std/math/std-control-library.md | `ControlDomainError` | `E12220..E12239` | 10 | 20 | `ERR_CONTROL_DOMAIN_` |
| std/math/std-linalg-decompositions-solvers-library.md | `DecompositionError` | `E12240..E12259` | 4 | 20 | `ERR_DECOMPOSITION_` |
| std/math/std-linalg-decompositions-solvers-library.md | `LinAlgErrorKind` | `E12260..E12279` | 5 | 20 | `ERR_LIN_ALG_` |
| std/math/std-linalg-polynomials-library.md | `PolyDomainError` | `E12280..E12299` | 2 | 20 | `ERR_POLY_DOMAIN_` |
| std/math/std-linalg-polynomials-library.md | `PolyAlgebraError` | `E12300..E12319` | 4 | 20 | `ERR_POLY_ALGEBRA_` |
| std/math/std-linalg-tensors-library.md | `TensorAlgebraError` | `E12320..E12339` | 4 | 20 | `ERR_TENSOR_ALGEBRA_` |
| std/math/std-linalg-vectors-matrices-library.md | `LinalgMatrixError` | `E12340..E12359` | 4 | 20 | `ERR_LINALG_MATRIX_` |
| std/math/std-matrix-tensor-library.md | `LinalgPackageError` | `E12360..E12379` | 3 | 20 | `ERR_LINALG_PACKAGE_` |
| std/math/std-signals-library.md | `SignalsError` | `E12380..E12399` | 6 | 20 | `ERR_SIGNALS_` |
| std/math/std-transforms-library.md | `TransformError` | `E12400..E12419` | 6 | 20 | `ERR_TRANSFORM_` |
| std/science/std-science-library.md | `ScienceSimError` | `E12420..E12439` | 4 | 20 | `ERR_SCIENCE_SIM_` |
| std/science/std-science-electrical-powersystems-library.md | `PowerSystemsError` | `E12440..E12459` | 4 | 20 | `ERR_POWER_SYSTEMS_` |
| std/science/std-science-electrodynamics-library.md | `ElectrodynamicsError` | `E12460..E12479` | 5 | 20 | `ERR_ELECTRODYNAMICS_` |
| std/science/std-science-mechanics-kinematics-library.md | `MechanicsError` | `E12480..E12499` | 4 | 20 | `ERR_MECHANICS_` |
| std/science/std-science-optics-library.md | `OpticsError` | `E12500..E12519` | 4 | 20 | `ERR_OPTICS_` |
| std/science/std-science-quantum-library.md | `QuantumPhysicsError` | `E12520..E12539` | 4 | 20 | `ERR_QUANTUM_PHYSICS_` |
| std/science/std-science-thermodynamics-library.md | `ThermodynamicsError` | `E12540..E12559` | 4 | 20 | `ERR_THERMODYNAMICS_` |
| std/core/std-errors-and-exceptions-library.md | `Errc` | `E13000..E13199` (`discr: "offset"`) | 76 | 200 | `ERR_GENERIC_` |
| std/core/std-exceptions-library.md | `Errc` | `E13000..E13199` (`discr: "offset"`) | 28 | 200 | `ERR_GENERIC_` |
| std/core/std-errors-and-exceptions-library.md | `ChannelError` | `E13200..E13219` | 5 | 20 | `ERR_CHANNEL_` |
| std/core/std-io-library.md | `ScanErrorKind` | `E13220..E13239` | 5 | 20 | `ERR_SCAN_` |
| std/core/std-memory-ops-and-casting-library.md | `CastErrorKind` | `E13240..E13259` | 9 | 20 | `ERR_CAST_` |
| conventions/error-handling-and-diagnostics.md | `FileError` | `E60000..E60019` | 3 | 20 | `ERR_FILE_` |
| conventions/error-handling-and-diagnostics.md | `ConfigError` | `E60020..E60039` | 3 | 20 | `ERR_CONFIG_` |
| conventions/datatypes,buffers,registers-and-containers.md | `TransportError` | `E60040..E60059` | 3 | 20 | `ERR_TRANSPORT_` |
| conventions/datatypes,buffers,registers-and-containers.md | `StorageErrorKind` | `E60060..E60079` | 3 | 20 | `ERR_STORAGE_` |
| std/core/std-errors-and-exceptions-library.md | `AuthError` | `E60080..E60099` | 4 | 20 | `ERR_AUTH_` |

## 8.13 Provisional Bands (`discr: "external"`)

The following enums are not strict error types (protocol/ISA numbers, classifications, modes, or statuses). They are annotated for registration only, with `discr: "external"`, inside the provisional range `E13400`–`E13899`; their discriminants are not registry codes (Section 8.5).

| File | Enum | `@error_band` | Variants | Why external |
| :-- | :-- | :-- | --: | :-- |
| conventions/containers-and-constants.md | `HttpStatus` | `E13400..E13419` | 3 | protocol status numbers (200/404/500) |
| conventions/imports-and-exports.md | `HttpStatus` | `E13420..E13439` | 3 | protocol status numbers (200/404/500) |
| non-std/sys/lib-sys-observability-security-library.md | `FaultCategory` | `E13440..E13459` | 4 | error classification (retry policy), not an error type |
| std/backend/std-backend-api-library.md | `GrpcStatusCode` | `E13460..E13479` | 6 | protocol status numbers |
| std/core/std-encoding-library.md | `CodecErrorPolicy` | `E13480..E13499` | 5 | codec error-handling policy (Strict/Ignore/Replace) |
| std/core/std-errors-and-exceptions-library.md | `DiagnosticSeverity` | `E13500..E13519` | 6 | severity level, not an error |
| std/core/std-errors-and-exceptions-library.md | `BacktraceStatus` | `E13520..E13539` | 4 | backtrace capture status |
| std/core/std-errors-and-exceptions-library.md | `Result` | `E13540..E13559` | 2 | generic Result[T,E] |
| std/core/std-errors-and-exceptions-library.md | `SignalKind` | `E13560..E13579` | 10 | POSIX signal numbers |
| std/crypto/std-crypto-x509-pki-library.md | `ReasonFlags` | `E13580..E13599` | 10 | X.509 CRL revocation reason flags |
| std/crypto/std-crypto-x509-pki-library.md | `OCSPResponseStatus` | `E13600..E13619` | 6 | OCSP wire status |
| std/devtools/std-devtools-cli-library.md | `ExitCode` | `E13620..E13649` | 12 | process exit codes (sysexits) |
| std/file/std-file-excel-library.md | `CellErrorKind` | `E13650..E13669` | 7 | spreadsheet cell error VALUES (#DIV/0!) |
| std/math/std-advanced-math-library.md | `ConvergenceStatus` | `E13670..E13689` | 7 | solver status incl. failure variants |
| std/math/std-linalg-vectors-matrices-library.md | `SparseWarning` | `E13690..E13709` | 2 | warning enum holding a NegativeCycleError variant (diagnostic) |
| std/math/std-matrix-tensor-library.md | `ErrMode` | `E13710..E13729` | 6 | error-handling MODE (Ignore/Warn/Raise), not an error type |
| std/science/std-science-electrical-powersystems-library.md | `FaultType` | `E13730..E13749` | 4 | power-system fault physics (balanced 3-phase, SLG...), not an error |
| std/systems/std-bus-library.md | `CanErrorState` | `E13750..E13769` | 3 | CAN controller state machine (ErrorActive/Passive/BusOff) |
| std/systems/std-engine-library.md | `TrapKind` | `E13770..E13789` | 6 | VM trap taxonomy (VM-internal) |
| std/systems/std-interrupts-library.md | `X86Vector` | `E13790..E13859` | 31 | CPU vector numbers (0..255) with ERR-ish names; hardware ABI, not registry codes |
| std/systems/std-interrupts-library.md | `RiscVExceptionCause` | `E13860..E13899` | 16 | ISA exception-cause numbers (hardware ABI) |

## 8.14 Registry Governance, Lifecycle and Tooling

1. **Allocation**: a new variant takes the next free code inside its enum's band (absolute mode); a new enum takes the next free slot of its block (Section 8.3 "First free"); a new block needs a registry-owner decision. Allocation requests are PRs against this section **and** the enum's own document; the validator `python3 .dmp/.oth/round2/tools/check_codes.py` fails when a code lies outside its band, is reused with a different meaning, or an error `$enum` lacks `@error_band` (`E1100`).
2. **Lifecycle states** of a code: `assigned` -> `deprecated` (still emitted, `@deprecated(since, note)` on the variant; the long text says what replaces it) -> `retired` (never emitted; number stays reserved forever with the comment `# retired`, Section 8.1). Codes are never renumbered or recycled, even across `$edition` boundaries.
3. **Stability promise**: the *code* of a diagnostic and the semantic of its primary span are stable within an `$edition`; message wording and secondary labels may change in any release; suggestions may be added or tightened. Tests and tooling must key on `error_id`, never on message text.
4. **Long descriptions**: every code in Sections 3.2 and 8.2-8.13 has a long description reachable by `vetrac explain <code>` (offline; embedded from the registry), containing: cause, minimal erroneous example, minimal corrected example, and links to the owning document. The `doc_url` of Section 3.7 is derived from the same record.
5. **Severity is a property of the use site, not of the code**: a code may be emitted as `warning` (lint) or `error` depending on lint level; the registry stores the *default* level for lint-style codes.
6. **Machine consumption**: `vetrac print diagnostic-codes --format=json` dumps the whole registry (`code`, `symbol`, `band`, `owner`, `default_level`, `status`, `since`); IDEs, SARIF consumers, and CI baselines use it. A baseline file (`vetra lint --baseline lint-baseline.json`) records accepted diagnostics by `(code, file, normalized-span-hash)` so legacy code can adopt `deny` incrementally (clang-tidy `--warnings-as-errors` + suppression-file, rustc `--cap-lints` + per-crate allow parity).
7. **Collision rule across prefixes** (Section 8.9): `ERR_<PFX>_NNN` ordinal ids are unique per prefix and defined in exactly one document; numeric `E####` codes are unique globally. A third-party package's `E20000..E59999` band is granted by the registrar; the manifest key that carries it is `$error_band` in `registrar.pkg.yml` ([`modules-and-package-manager.md`](modules-and-package-manager.md) Section 1.2) and `vetra pkg publish` rejects a package whose enums use codes outside its granted band (`E1105`).
8. **Test obligations** for any change to this registry: (a) band arithmetic test (every `@error_band` in `docs/` parses, `lo <= hi`, no overlap except documented shared bands); (b) `error_id == "E" + zero-padded(code)` for every struct-style legacy error; (c) golden `explain` text exists for each code; (d) the table of Section 8.12 equals the set of `@error_band` declarations found by the validator.
