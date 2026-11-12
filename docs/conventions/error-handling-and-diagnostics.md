# END-TO-END ERROR HANDLING, DIAGNOSTICS & PANICS SPECIFICATION

- **NOTE**: This specification defines the complete error handling conventions, algebraic result/option types, panic/recover subsystems, diagnostic compiler formatting, and zero-cost stack unwinding mechanics of **Vetra**.
- **NOTE**: For the full Standard Library API surface covering `Result`/`Option`/`Expected`, standard exceptions, POSIX/`Errc`, hardware traps, resilience combinators, `$@` error decorators, and custom error/exception authoring, see [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) (`$std::errors`), and for CPU hardware/software/customizable interrupts (`#DE`, `#PF`, `#GP`, `#UD`, `#AC`, `IsrErrorBridge`, `InterruptError` `E8201..E8218`), see [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) (`$std::interrupts`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 dunder diagnostics (`E0801`–`E0810`, including `E_DUNDER_LENGTH_EXCEEDED`, `E_UNREGISTERED_DUNDER`, `E_FORBIDDEN_DOLLAR_UNDER_INHERIT`, and `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL`) are detailed in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ALGEBRAIC RESULT & OPTION TYPES (Result[T, E], Option[T])

Vetra prioritizes explicit, type-safe, non-throwing recoverable error handling via sum types.

## 1. The Result[T, E] Type
- `Result[T, E]`: An algebraic enum representing either success (`Ok(T)`) or failure (`Err(E)`).
- Eliminates silent failures, unhandled return codes, and unexpected exceptions on the happy path.

```vetra
$enum: FileError : uint16 {
    NOT_FOUND = 1,
    PERMISSION_DENIED = 2,
    DISK_FULL = 3
}

$fn:"open_telemetry_file"(str path) -> Result[FileHandle, FileError] {
    if (!vfs.exists(path)){
        ret Err(FileError::NOT_FOUND);
    }
    FileHandle handle = vfs.open(path);
    ret Ok(handle);
}
```

## 2. Monadic Error Propagation (? Operator & $try)
- The `?` postfix operator (or `$try` prefix) unwraps an `Ok(T)` value or early-returns the `Err(E)` immediately to the calling function:

```vetra
$fn:"load_configuration"(str config_path) -> Result[Config, FileError] {
    # If open fails, returns Err immediately; otherwise assigns FileHandle
    FileHandle file = open_telemetry_file(config_path)?;
    Config cfg = parse_config(file)?;
    ret Ok(cfg);
}
```

## 3. The Option[T] Null-Safety Type
- `Option[T]`: Eliminates null pointer dereference bugs by wrapping an optional value in `Some(T)` or representing absence with `None`:

```vetra
$fn:"find_sensor"(uint32 sensor_id) -> Option[SensorRef] {
    if (registry.contains(sensor_id)){
        ret Some(registry.get(sensor_id));
    }
    ret None;
}

# Matching on Option[T]
Option[SensorRef] opt_sensor = find_sensor(42);
match (opt_sensor){
    case Some(sensor): sensor.calibrate();
    case None: log("Sensor 42 not detected.");
}
```

---

# 2. PANIC & RECOVERY SUBSYSTEM ($panic, $recover)

For unrecoverable bugs, hardware anomalies, and contract violations, Vetra provides controlled panics.

## 1. Triggering Panics ($panic)
- `$panic`: Immediately aborts normal sequential execution, emits a source-correlated diagnostic backtrace, and initiates unwinding or immediate termination:

```vetra
$fn:"divide_exact"(int64 a, int64 b) -> int64 {
    if (b == 0){
        $panic("Fatal Division By Zero encountered in divide_exact() at cycle ", current_cycle());
    }
    ret a / b;
}
```

## 2. Panic Strategies: Unwind vs. Abort
The compilation engine supports two panic strategies configurable via build profiles:
1. `-C panic=unwind` (Default): Executes two-phase stack unwinding, calling destructors (`$drop`) for all stack-allocated variables and returning memory to `$vmem`.
2. `-C panic=abort`: Immediately executes a hardware halt instruction (`UD2` on x86-64, `UDF` on ARM64), generating a minidump with zero runtime unwinding binary overhead (ideal for avionics, medical devices, and embedded microcontrollers).

## 3. Panic Trapping & Handle Recovery ($recover)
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

---

# 3. COMPILER DIAGNOSTIC FORMATTING & ERROR CATALOG (E0001–E9999)

The compiler generates human-readable diagnostics with source code context, column spans, ANSI color formatting, and automated machine-readable suggestions.

## 1. Diagnostic Report Layout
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

## 2. Diagnostic Category Catalog
- **`E0001`–`E0999`**: Lexical scanning, token parsing, and syntax violations (including **`E0801`–`E0810`** in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md): `E0801` `E_DUNDER_IN_FUNCTION`, `E0802` `E_DUNDER_IN_CLASS`, `E0803` `E_DUNDER_IN_STRUCT_OR_TRAIT`, `E0804` `E_DUNDER_DUPLICATE_OR_ALIAS`, `E0805` `E_UNREGISTERED_DUNDER`, `E0806` `E_DUNDER_LENGTH_EXCEEDED` for `>12`/`28`/`60` char formats, `E0807` `E_FORBIDDEN_LEGACY_DUNDER`, `E0808` `E_DUNDER_NORMAL_USAGE_VIOLATION`, `E0809` `E_FORBIDDEN_DOLLAR_UNDER_INHERIT` for `$_` inheritance attempts, and `E0810` `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL` for `_$` object-callout/copy attempts).
- **`E1000`–`E1999`**: Type mismatches, invalid scalar widths, and conversion errors.
- **`E2000`–`E2999`**: Borrow-checker violations, lifetime misalignments, and aliasing conflicts.
- **`E3000`–`E3999`**: Concurrency errors, thread binding faults, and pipeline stage stalls.
- **`E4000`–`E4999`**: State machine invalid transition guards and missing state `$struct` registrations.
- **`E5000`–`E5999`**: Hardware architecture unsupported opcodes and memory tier violations.
- **`E6000`–`E6999`**: Parametric Training Container (`$std::dl`) & `$ppl` / `$parampipeline` differentiable graph violations (`E6001` `ERR_NON_PARAMETRIC_GRAD_CONTAINER` / `NonParametricContainerError` on non-parametric grad targets; `E6002` `ERR_PPL_NON_STATIC_CONTAINER` / `PplStaticViolationError` on mutable non-parametric capture inside `$ppl`; `E6003` `ERR_PPL_GRADIENT_PATH_CUT` / `GradientPathCutError` when a severed VJP/tape path is detected in `$ppl`; `E6004` `ERR_PPL_ML_DL_LANE_COLLISION` / `PplMlDlCollisionError` when `ml::*` and `dl::*` expert slots, `$pdict` keys, or `$pl`/`$ppl` schedulers collide inside `$ppl`; `E6005` `ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `UnfrozenMlInPplError` when an unfitted or unfrozen mutable `$std::ml` estimator enters a `$ppl` stage; `E6006` `ERR_GRAD_OVERFLOW_NAN` / `GradientOverflowNanError` when exploding/FP16-overflow `NaN`/`Inf` gradients trigger `WeightsUpdateEngine` quarantine; `E6007` `ERR_SYNTHETIC_GRAD_DIVERGENCE` / `SyntheticGradDivergenceError` when a `DNI` critic's bootstrap MSE exceeds safety bounds — see [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md)).
- **`E7000`–`E7999`**: Cryptographic, SSL/TLS, `pyOpenSSL`, X.509 PKI, HTTP Client, Scraping & Network Automation Violations (`$std::crypto` / `$std::ssl` / `$std::openssl` — PyCA `E7001`–`E7011`: `UnsupportedAlgorithm`, `InvalidTag`, `InvalidSignature`, `InvalidToken`, `InvalidKey`, `InvalidUnwrap`, `AlreadyFinalized`, `AlreadyUpdated`, `NotYetFinalized`, `X509VerificationError`, `InternalError`; SSL/OpenSSL/X.509 `E7101`–`E7115`: `SSLError`, `SSLZeroReturnError`, `SSLWantReadError`, `SSLWantWriteError`, `SSLSyscallError`, `SSLEOFError`, `SSLCertVerificationError`, `CertificateError`, `OpenSslError`, `WantX509LookupError`, `X509StoreContextError`, `ExtensionNotFound`, `AttributeNotFound`, `DuplicateExtension`, `UnsupportedGeneralNameType`; plus HTTP/Scraping/Net-Automation `E7201`–`E7220`: `RequestException`, `HttpStatusError`, `TooManyRedirects`, `CurlFingerprintError`, `WebDriverException`, `TimeoutException`, `NoSuchElementException`, `StaleElementReferenceException`, `PlaywrightError`, `PlaywrightTimeoutError`, `DropItem`, `IgnoreRequest`, `CrawlError`, `SocketTimeoutError`, `ScapyInterfaceError`, `SSHException`, `AuthenticationException`, `NetmikoTimeoutException`, `NapalmMergeConfigException`, `NetconfRpcError`).
- **`E8000`–`E8999`**: Database, PEP 249 DB-API 2.0, ORM/ODM & NoSQL/KV/Graph Driver Violations (`$std::db` / `$std::sqlalchemy` / `$std::orm` / `$std::nosql` — PEP 249 `E8001`–`E8010`: `DbWarning`, `DbError`, `DbInterfaceError`, `DbDatabaseError`, `DbDataError`, `DbOperationalError`, `DbIntegrityError`, `DbInternalError`, `DbProgrammingError`, `DbNotSupportedError`; ORM `E8011`–`E8014`: `StaleDataError`, `NoResultFound`, `MultipleResultsFound`, `ObjectDeletedError`; NoSQL/KV/Graph `E8015`–`E8022`: `PyMongoError`, `BulkWriteError`, `DuplicateKeyError`, `RedisError`, `WatchError`, `RedisLockError`, `CassandraNoHostAvailable`, `Neo4jError`).
- **`E9000`–`E9999`**: Tensor Engine, Multidimensional Linear Algebra, Algebraic Containers & Polynomial Violations ([`tensor-engine.md`](../engines/tensor-engine.md) & [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md) — `E9001` `ERR_TENSOR_DIM_MISMATCH` on incompatible inner dimensions for `@` / `$matmul` or `*@` / `$dotprod`; `E9002` `ERR_TENSOR_BROADCAST_FAILED` on incompatible shapes for `@*` / `$elemul`; `E9003` `ERR_TENSOR_NON_SQUARE_EIGEN` on non-square matrix input to `$eigval` / `$eigvec`; `E9004` `ERR_TENSOR_DIAGCONV_AXIS_INVALID` on invalid axis mapping for `$diagconv`; `E9005` `ERR_TENSOR_EINSUM_PARSE_ERROR` when an Einstein summation equation string fails validation in the [Regex Parser Engine](../engines/regex-parser-engine.md); `E9006` `ERR_TENSOR_IMPLICIT_SYNC_VIOLATION` on host blocking synchronization in accelerator streams; `E9007` `ERR_TENSOR_OOM_FRAGMENTATION` on VRAM allocation exhaustion; `E9101` `ERR_VEC_DIM_MISMATCH` on mismatched vector dimensions; `E9102` `ERR_MAT_NON_CONFORMABLE` on matrix multiplication dimension mismatch; `E9103` `ERR_MAT_NON_SQUARE` on non-square matrix operations; `E9104` `ERR_MAT_SINGULAR` on singular matrix inversion; `E9105` `ERR_MAT_NON_POSITIVE_DEFINITE` on Cholesky decomposition failure; `E9106` `ERR_TENSOR_RANK_MISMATCH` on incompatible tensor rank; `E9107` `ERR_TENSOR_BROADCAST_INCOMPATIBLE` on tensor broadcasting failure; `E9108` `ERR_POLY_ZERO_DIVISOR` on polynomial division by zero; `E9109` `ERR_CROSS_PROD_INVALID_DIM` on vector cross product outside $\mathbb{R}^3$ or $\mathbb{R}^7$).

## 3. Warning & Error Suppression Directives (@warn, @error)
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

---

# 4. TWO-PHASE ZERO-COST EXCEPTION UNWINDING

When running with `-C panic=unwind`, the execution engine employs zero-cost Call Frame Information (CFI / `.eh_frame` on ELF, SEH on Windows).

## 1. Zero-Cost Happy Path
- In the absence of an error or panic, `try` blocks incur **zero CPU instruction overhead**. No setjmp/longjmp or exception stack pushes are executed.

## 2. The Two-Phase Search and Cleanup Protocol
1. **Phase 1 (Search Phase)**:
   - The runtime walks the call stack backward from the panic site using `.eh_frame` CIE/FDE tables.
   - Determines if any frame on the stack contains an active `$recover` or `catch` handler matching the error type.
   - If no handler is found, the runtime invokes `std::terminate()` without running destructors, generating a clean core dump.
2. **Phase 2 (Cleanup / Unwind Phase)**:
   - The runtime walks the stack a second time from the leaf frame to the landing pad.
   - Destructs local stack variables, returns uniquely owned `$vmem` allocations, updates register states, and jumps directly to the handler landing pad.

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

## 1. Per-Routine Panic Isolation Boundaries (`$recover`)
- Every worker invocation wraps child `$routine` and `$micro_routine` frames inside an isolated `$recover("worker_sandbox")` landing pad.
- If a child routine triggers `$panic("corrupt_payload")`, the runtime:
  1. Unwinds only that routine's `$routine_frame` or releases its `$micro_frame` back to the slab allocator.
  2. Routes the failed task descriptor + diagnostic snapshot into `$tc.dead_letter_ch` (DLQ).
  3. Respawns a clean replacement worker without interrupting sibling workers on the same hyperthread.

```vetra
$micro_routine: "isolated_worker_loop"($chan[Job] rx, $chan[FailedJob] dlq) {
    $recover("routine_panic_fence") {
        $var: Job item <- rx;
        process_strict_job(item)?;
    } except (PanicError err) {
        dlq <- FailedJob { $job_id: item.id; $reason: err.$msg; };
        $tc:"bulk_pool".notify_worker_recovered();
    }
}
```

## 2. Speculative Pipeline Reorder Buffer (`$rob`) Precise Exception Squashing
- Inside `$pipelining: parallel` superscalar stages, out-of-order `$nano_routine` workers may execute past an unresolved branch or faulting memory load.
- Exceptions raised in speculative stages are **never delivered immediately**; instead they tag the entry's `$rob` fault bit.
- Only when that instruction reaches the `$rob` head for in-order retirement does the engine trigger `$flush(stages: ["IF", "ID", "EX", "MEM"], rob: &active_rob)`, squashing all younger speculative tokens cleanly and maintaining exact sequential exception semantics.

