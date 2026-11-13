# ERRORS, EXCEPTIONS & HANDLING STANDARD LIBRARY ($std::errors)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Errors, Exceptions & Handling Standard Library** (`$std::errors`, `$default` scope). It unifies zero-cost algebraic errors (`Result[T, E]`, `Option[T]`, `Expected[T, E]`), `?` / `$try` monadic propagation, structured error chaining & backtraces, full C++ standard exception & `<system_error>` hierarchies, `$try`/`$catch`/`$finally`/`$defer` control flow, two-phase `$unwind` ABI, `$panic`/`$recover`, hardware & signal traps, multi-scale `$routine`/`$rob` supervision, resilience combinators (`Retry`, `CircuitBreaker`, `Bulkhead`), `$@` error decorators, and **custom error/exception authoring** (`$std::errors::custom`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

- **NOTE (execution classes)**: Every API in this library is classified. `COMPUTE` (pure-local, inline, never parks): `Result`/`Option`/`Expected` combinators, `?`, `Error` accessors, `ErrorChain`, `ErrorCode`/`ErrorCondition`, `Backtrace::capture` (bounded walk, `<= 128` frames), `catch_unwind`, scope guards, `CircuitBreaker` state reads. `ASYNC` (returns `$handle[T]`; parks only the awaiting routine; completion through `$intr`/`$intr_cycle`): `Backtrace::resolve_symbols` (reads debug info, may touch storage), `DiagnosticReport::emit` (appended to the per-routine logging ring), `RetryPolicy::execute`, `CircuitBreaker::call`, `BulkheadGuard::acquire`, `RateLimiter::acquire`, `Timeout`, `signal_stream`, supervisor restarts. `$panic` is synchronous *by nature* (never returns, does not use the scheduler; not a blocking API and not a SYNC-GATE); its consequences (DLQ routing, respawn) are `ASYNC`. The only `SYNC-GATE`s are the minimal Vetra-internal gates: the top-half signal/trap acknowledge in `$std::errors::traps` and the constant-time zeroisation of secret-bearing error payloads.
- **NOTE (scope)**: this document defines the *library* of the error model whose language contract lives in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md). Items marked **PENDING CONVENTION** are proposed by this library because the conventions reference them without defining them (reused ids `R2-A3-10`..`R2-A3-19`) or because they are new gaps of this file (`R2-C1-05`, `R2-C1-06`); each is documented in its proposed form.

## TABLE OF CONTENTS

1. Architecture & dual error model
2. Core error trait, dynamic chaining & diagnostics (`SourceLocation`, `Backtrace`, `AnyError`, `ErrorGroup`)
3. Algebraic error & null-safety containers (`Option`, `Result`, `Expected`, conversion matrix)
4. Complete standard exception hierarchy (+ foreign-exception mapping tables)
5. System, OS, POSIX & `$vmem` error taxonomy (`Errc`, `ErrorCode`, platform translation)
6. Control-flow handling, scope guards, two-phase unwind ABI, panic API, `Termination`
7. Hardware traps & OS signal-to-error bridge (signals as events)
8. Concurrency, routines, pipelines & resilience patterns
9. Declarative error-handling decorators & testing
10. Formal state machines (`$stmac`)
11. Complete export declarations
12. Building custom errors & exceptions
13. Compiler & runtime diagnostic code matrix and legacy struct error definitions
14. `$vmem`, `__vetragot__`, ECC & checkpoint error definitions
15. Thread-safety, memory ownership, parity, tests & migration

---

# 1. ARCHITECTURE & DUAL ERROR MODEL (`$std::errors`)

Vetra natively bridges **recoverable algebraic return values**, **structured zero-happy-path-cost exceptions**, and **fail-fast panic isolation** through one coherent runtime contract:

| Sub-Namespace                  | Primary Responsibility                                                                                    | Runtime Cost (Happy Path)                           | Primary `$vmem` Tier Affinity         |
| :----------------------------- | :-------------------------------------------------------------------------------------------------------- | :-------------------------------------------------- | :------------------------------------ |
| **`$std::errors::core`**       | `$trait: Error`, `AnyError`, `ErrorChain`, `WithContext`, `Backtrace`, `DiagnosticReport`                 | `0` instructions unless `Err` constructed           | `$vmem.$tier0_cache` / `.rodata`      |
| **`$std::errors::algebraic`**  | `Result[T, E]`, `Option[T]`, `Expected[T, E]`, `Unexpected[E]`, `FromError`, combinators                  | Zero heap allocation; inline discriminated tag      | Registers / Stack                     |
| **`$std::errors::exceptions`** | Full C++ `<exception>` & `<stdexcept>` + specialized domain exception classes                             | Zero instructions on happy path (table-driven CFI)  | Thread Unwind Arena / `$tier2_dram`   |
| **`$std::errors::system`**     | `<system_error>` `Errc` taxonomy, `ErrorCategory`, `ErrorCode`, OS & `$vmem` fault codes                  | Packed `i32` + `.rodata` singleton pointer (`16 B`) | Registers / `.rodata`                 |
| **`$std::errors::handling`**   | `$try`, `$catch`, `$finally`, `$defer`, `$throw`, `$noexcept`, `$unwind`, `$panic`, `$recover`            | Zero setjmp; DWARF `.eh_frame` / Windows SEH        | Stack / `.eh_frame`                   |
| **`$std::errors::traps`**      | Signal-safe (`SIGSEGV`, `SIGFPE`, `SIGILL`, `SIGBUS`) & GPU fault-ring traps                              | Pre-registered OS alt-stack handler only            | Kernel Trap Frame / `$tier0_cache`    |
| **`$std::errors::resilience`** | `$routine`/`$worker_pool` supervisors, `$rob` squashing, `RetryPolicy`, `CircuitBreaker`, `Bulkhead`      | Lock-free atomic state counters                     | `$vmem.$tier0_cache` (64B cache-line) |
| **`$std::errors::decorators`** | `$@ NoThrow`, `$@ Catch`, `$@ Retry`, `$@ CircuitBreaker`, `$@ Timeout`, `FaultInjector`                  | Compile-time AST hook inline expansion              | Compile-time / Stack                  |
| **`$std::errors::custom`**     | Custom domain `$enum`/`$struct` errors, `$cls` exception inheritance, `$@ DeriveError`, custom categories | Matches native error/exception costs                | Registers / Stack / Arena             |

## 1.1 Error Handling Strategy Matrix

1. **Expected Recoverable Domain Failures** (`file not found`, `validation failure`, `timeout`) -> Return `Result[T, E]` or `Expected[T, E]` and compose with `?`, `$try`, and combinators.
2. **Deep Call-Stack Abort / C++ Interop / Resource Exhaustion** (`parse tree abort`, `OutOfRange`, `BadAlloc`, FFI boundaries) -> `$throw` typed `$cls` subclasses of `Exception` caught via `$try`/`$catch`/`$finally` and `$defer`.
3. **Invariant Bugs & Memory Corruption** (`divide by zero`, `unwrap()` on `None`, `$borrow_checker` runtime trap) -> `$panic(...)`, isolated at `$routine` / `$worker_pool` boundaries via `$recover` or terminated via `-C panic=abort`.

## 1.2 Execution Classes at a Glance

| API family | Class | Notes |
| :--- | :-: | :--- |
| `Result`/`Option`/`Expected` methods, `?`, `FromError::from_err`, `AnyError::context` | COMPUTE | allocation only in `AnyError` wrappers (one block, `$tier2_dram`) |
| `Backtrace::capture` / `force_capture` | COMPUTE | bounded frame-pointer or `.eh_frame` walk, `~1-4 us` per 32 raw frames |
| `Backtrace::resolve_symbols`, `DiagnosticReport::emit`, `render_*` to a sink | ASYNC | debug-info I/O and logging-ring append never block the routine's worker |
| `$try`/`$catch`/`$finally`/`$defer` | COMPUTE | zero happy-path cost; a `$catch` body that awaits is `ASYNC` on the routine's own frame |
| `$panic` | synchronous by nature | never returns; no scheduler use; consequences are ASYNC |
| `catch_unwind` / `$recover` fence | COMPUTE | containment boundary; panics never cross an `$async` boundary silently ([`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 6.3) |
| `RetryPolicy::execute`, `CircuitBreaker::call`, `BulkheadGuard::acquire`, `RateLimiter::acquire`, `Timeout`, `Hedge` | ASYNC | all waiting is `sleep`/`Deadline`/`CancelToken` based ([`std-time-library.md`](std-time-library.md), [`std-sync-library.md`](std-sync-library.md)) |
| `run_in_trap_guard`, `signal_stream` | ASYNC wrapper over a SYNC-GATE top half | only the top-half acknowledge is synchronous |

## 1.3 Error Models Compared (Quick Orientation)

| Model | C | C++23 | Java 21 | Python 3.13 | Rust 2024 | Go | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Expected failure | `int` code + `errno` | `std::error_code`, `std::expected` | checked exceptions | exceptions | `Result<T, E>` | `(T, error)` | `Result[T, E]` + `?` |
| Absent value | `NULL` | `std::optional` | `Optional<T>` | `None` | `Option<T>` | zero value / `ok` | `Option[T]` |
| Bug / invariant | `assert`, UB | `terminate`, contracts (C++26) | `Error`, `AssertionError` | `AssertionError` | `panic!` | `panic` | `$panic` |
| Cleanup | `goto cleanup` | RAII destructors | `try-with-resources`, `finally` | `with`, `finally` | `Drop` | `defer` | `$drop`, `$defer`, `$finally` |
| Cause chain | none | `std::nested_exception` | `getCause`, `addSuppressed` | `__cause__`, `__context__`, `add_note` | `Error::source`, `anyhow` | `errors.Unwrap`, `errors.Join` | `Error::source`, `AnyError::chain`, `ErrorGroup` |
| Aggregate | n/a | n/a | `addSuppressed` | `ExceptionGroup` | `thiserror`+Vec | `errors.Join` | `ErrorGroup` |
| Stack trace | `backtrace(3)` | `std::stacktrace` | `Throwable.getStackTrace`, `StackWalker` | `traceback` | `std::backtrace` | `runtime.Callers` | `Backtrace` |
| Process exit | `exit`, `abort` | `std::exit`, `std::terminate` | `System.exit` | `sys.exit` | `process::exit`, `Termination` | `os.Exit` | `Termination`/`ExitCode`, `abort()` |

## 1.4 Pending-Convention Index for This File

| Id | Construct | Where |
| :-- | :-- | :-- |
| `R2-A3-10` | `ErrorGroup`, `collect_all`, `split`, `with_suppressed` | Section 2.4 |
| `R2-A3-13` | `$panic_with`, `resume_unwind`, `AssertUnwindSafe`, `@unwind_safe`, `PoisonError`, `panicking()` | Section 6.6 |
| `R2-A3-15` | `$trait: Termination`, exit status `101` | Section 6.5 |
| `R2-A3-17` | run-time warning filters (`catch_warnings`, categories) | Section 9.3 |
| `R2-A3-18` | supervision strategy names and `max_restarts`/`period` keys | Section 8.3 |
| `R2-A3-19` | `JoinError`, `timeout`, `$shared_handle` | Section 8.4 |
| `R2-C1-05` | exception-statement extensions: guarded `$catch ... when (...)`, multi-type `$catch (A \| B e)`, `$rethrow`, `$noexcept`, scope-conditional defers `$defer_on_ok`/`$defer_on_err`/`$defer_on_exit` | Section 6.1/6.2 |
| `R2-C1-06` | `signal_stream`/`install_fault_handler` event model for POSIX signals | Section 7.2 |

---

# 2. CORE ERROR TRAIT, DYNAMIC CHAINING & DIAGNOSTICS (`$std::errors::core`)

Every standard and user-defined error implements `$trait: Error` so stack traces, causal chains, formatting, and telemetry extractors operate uniformly without reflection bottlenecks.

```vetra
@error_band("E13500..E13519", discr: "external")
$enum: DiagnosticSeverity : uint8 {
    Trace    = 0,
    Info     = 1,
    Warn     = 2,
    Error    = 3,
    Critical = 4,
    Fatal    = 5
}

$struct: SourceLocation {
    $field: str file_path;
    $field: uint32 line_no;
    $field: uint32 col_no;
    $field: str function_name;

    $fn:"current"() -> SourceLocation;   # Compile-time intrinsic ($source_location)
}

$struct: SourceSpan {
    $field: str file_path;
    $field: uint32 start_line;
    $field: uint32 start_col;
    $field: uint32 end_line;
    $field: uint32 end_col;
}

$struct: SymbolInfo {
    $field: String demangled_name;
    $field: String module_path;
    $field: uint64 base_addr;
    $field: uint32 inline_depth;
}

$struct: StackFrame {
    $field: uint64 ip;
    $field: uint64 sp;
    $field: Option[SymbolInfo] symbol;
    $field: Option[SourceLocation] location;
}

@error_band("E13520..E13539", discr: "external")
$enum: BacktraceStatus : uint8 {
    Disabled    = 0,
    CapturedRaw = 1,
    Symbolicated = 2,
    Unsupported = 3
}

$struct: Backtrace {
    $field: BacktraceStatus status;
    $field: Vec[StackFrame] frames;

    $fn:"capture"() -> Backtrace;         # Respects LG_BACKTRACE env var
    $fn:"force_capture"() -> Backtrace;   # Unconditional walk
    $fn:"disabled"() -> Backtrace;        # Zero-cost sentinel
    $fn:"resolve_symbols"(&mut self) -> void;
    $fn:"format_pretty"(&self) -> String;
}

$struct: FixItSuggestion {
    $field: String explanation;
    $field: SourceSpan span;
    $field: String replacement;
}

$struct: DiagnosticReport {
    $field: str error_id;                 # e.g. "E0382" or "APP_AUTH_401"
    $field: DiagnosticSeverity severity;
    $field: String headline;
    $field: Option[SourceSpan] primary_span;
    $field: Vec[String] notes;
    $field: Vec[FixItSuggestion] suggestions;
    $field: Option[Backtrace] backtrace;

    $fn:"render_ansi"(&self) -> String;
    $fn:"to_json"(&self) -> String;
    $fn:"emit"(&self) -> void;
}

$trait: Error {
    $fn:"code"(&self) -> i32;
    $fn:"message"(&self) -> String;
    $fn:"source"(&self) -> Option[&dyn Error];
    $fn:"category"(&self) -> &ErrorCategory;
    $fn:"is_transient"(&self) -> bool;
    $fn:"backtrace"(&self) -> Option[&Backtrace];
    $fn:"diagnostic"(&self) -> DiagnosticReport;
}

# Dynamic type-erased error wrapper preserving full causal chain & downcasting
$struct: AnyError {
    $field: $own dyn Error inner;
    $field: Option[Backtrace] captured_bt;

    $fn:"new"[E: Error](E err) -> AnyError;
    $fn:"msg"(String text) -> AnyError;
    $fn:"context"(self, String ctx_msg) -> AnyError;
    $fn:"with_context"[F](self, F msg_fn) -> AnyError;
    $fn:"source"(&self) -> Option[&dyn Error];
    $fn:"chain"(&self) -> ErrorChain;
    $fn:"root_cause"(&self) -> &dyn Error;
    $fn:"is"[E: Error](&self) -> bool;
    $fn:"downcast_ref"[E: Error](&self) -> Option[&E];
    $fn:"downcast"[E: Error](self) -> Result[E, AnyError];
    $fn:"backtrace"(&self) -> &Backtrace;
}

$struct: ErrorChain {
    $field: Option[&dyn Error] cursor;
    $fn:"next"(&mut self) -> Option[&dyn Error];
    $fn:"collect_messages"(&self) -> Vec[String];
}

$struct: WithContext[E: Error] {
    $field: String context_msg;
    $field: SourceLocation loc;
    $field: E inner;
}
```

## 2.1 `SourceLocation` Methods and the `$source_location` Intrinsic

`SourceLocation` (above) is the single definition site; [`std-utilities-library.md`](std-utilities-library.md) re-exports it with the C++-flavoured accessors:

```vetra
$impl: SourceLocation {
    $fn:"line"(&self) -> u32 { $ret self.line_no; }
    $fn:"column"(&self) -> u32 { $ret self.col_no; }
    $fn:"file_name"(&self) -> str { $ret self.file_path; }
    $fn:"function_name"(&self) -> str { $ret self.function_name; }
    $fn:"to_string"(&self) -> String;                  # "path/file.vt:42:9 in fn_name"
}
```

- `SourceLocation::current()` is a `$comptime` intrinsic (`$source_location`): a `.rodata` constant of `24` bytes plus interned strings, zero run-time cost. As a default argument it captures the call site (`PENDING R2-C1-04`, see the utilities document). `$panic`, `unwrap`, `expect`, `ensure` record the *call-site* location through the same mechanism.

## 2.2 `Error` Trait Contract, Default Methods and Formatting

`$trait: Error` has defaults so a user enum implements only what it needs:

| Method | Default | Contract |
| :--- | :--- | :--- |
| `code()` | the registry code (`@error_band` enum: absolute = discriminant; offset = `lo + discriminant`); `0` for non-registry types | stable across releases (compatibility surface) |
| `message()` | `type_name` of the value | human text, no trailing period, no code, no cause (the chain prints causes) |
| `source()` | `None` | the *direct* cause only |
| `category()` | `generic_category()` | groups codes into an `ErrorCategory` |
| `is_transient()` | `false` | `true` only if retrying the identical operation can succeed (timeouts, `EAGAIN`, connection reset, leader election); drives `RetryPolicy` and `$@ Retry` |
| `backtrace()` | `None` | the backtrace captured at *wrapper* creation, not at propagation |
| `diagnostic()` | built from `code()`, `message()`, `source()` | structured report for sinks |

- **Formatting** (`$std::fmt`): `{}` prints `message()`; `{:#}` prints the whole chain joined by `": "` (outermost first); `{:?}` prints the `DiagnosticReport` (code, severity, chain, backtrace if captured). Diagnostics print `[E8320] VmemErrc::Tier0CacheExhausted` style headers (registry Section 8.5.2).
- **Equality**: errors compare by `code()` + value equality of the type; `AnyError` compares by `TypeId` + inner equality when `E: PartialEq` (otherwise pointer identity). `is_transient` and `category` are never part of equality.
- **`Send + Sync`**: an error type is `Send + Sync` iff all its fields are; `AnyError` requires `E: Error + Send` at construction (`E1000`-range otherwise) so it is always `Send`.
- **No `Throwable.fillInStackTrace` cost**: building an error value never walks the stack; only `AnyError::new`/`context` wrappers capture a backtrace (when enabled).

## 2.3 `AnyError`, `ErrorChain`, Suppressed Errors and Notes

```vetra
$impl: AnyError {
    $fn:"with_suppressed"(self, AnyError other) -> AnyError;       # Java addSuppressed: a cleanup error raised while another error is in flight
    $fn:"suppressed"(&self) -> &[AnyError];
    $fn:"add_note"(self, String note) -> AnyError;                  # Python 3.11 BaseException.add_note
    $fn:"notes"(&self) -> &[String];
    $fn:"is_transient"(&self) -> bool;                              # delegates to the inner error
    $fn:"downcast_mut"[E: Error](&mut self) -> Option[&mut E];
    $fn:"into_inner"(self) -> $own dyn Error;
    $fn:"from_boxed"($own dyn Error e) -> AnyError;
    $fn:"type_id"(&self) -> TypeId;
    $fn:"code"(&self) -> i32;                                       # inner error's registry code
}

$type: ErrorBox <- AnyError;                                        # historic alias used in thread-safety statements of this document

$fn:"ensure"(bool cond, String msg) -> Result[$void, AnyError];     # anyhow::ensure!: Err(AnyError::msg(msg)) when !cond
$fn:"bail_msg"[T](String msg) -> Result[T, AnyError];               # anyhow::bail!: always Err
```

- **`ErrorChain::next` stops after `4096` links** with a diagnostic note rather than looping (language contract Section 1.6); `root_cause()` returns the last element; chains are acyclic by construction (an error is moved into its wrapper).
- `AnyError` is the only heap-allocating error type: one block per wrapper (`{vtable, inner, backtrace?, notes, suppressed}`), allocated from the *current* `$std::mem` allocator in `$vmem.$tier2_dram`; typed `$enum` errors are allocation-free. `context()`/`with_context()` add one `WithContext` frame (`~48` bytes + message).
- Not provided: C++ `std::exception::what()` returning `const char*` with lifetime tied to the exception (use `message()` owning `String`), Java `Throwable.setStackTrace`/mutation after creation (errors are immutable once built), Python `__traceback__` mutation, `anyhow!`/`bail!`/`ensure!` *macros* (functions `AnyError::msg`, `bail_msg`, `ensure` instead).

## 2.4 `ErrorGroup`, `collect_all`, `split` (aggregate errors)

> **PENDING CONVENTION (R2-A3-10)**: the aggregate type is described by the language contract (Section 1.9) but not yet part of `$std::errors`; the library definition below is the proposed form (value type + functions, no new keyword).

```vetra
$struct: ErrorGroup {
    $field: str message;
    $field: Vec[AnyError] errors;          # order = task index, never completion order
}

$impl: ErrorGroup {
    $fn:"new"(str message, Vec[AnyError] errors) -> Option[ErrorGroup];       # None for an empty vector: a group is never empty
    $fn:"len"(&self) -> usize;
    $fn:"find"[E: Error](&self) -> Option[&E];                                  # first member of type E
    $fn:"split"[E: Error](self) -> (Vec[E], Option[ErrorGroup]);                # Python `except*` analogue: matching members, remainder group
    $fn:"flatten"(self) -> ErrorGroup;                                          # inlines nested groups
    $fn:"with_suppressed"(self, AnyError e) -> ErrorGroup;
}

$impl: Error for ErrorGroup {
    $fn:"code"(&self) -> i32 { $ret self.errors[0].code(); }
    $fn:"message"(&self) -> String { $ret f"{self.message}: {self.errors.len()} errors"; }
    $fn:"is_transient"(&self) -> bool { $ret self.errors.iter().all(|e| e.is_transient()); }
}

$fn:"collect_all"[Iter, T, E: Error](Iter results) -> Result[Vec[T], ErrorGroup];       # unlike try_collect, never short-circuits
$fn:"partition_results"[T, E](Vec[Result[T, E]] rs) -> (Vec[T], Vec[E]);
$fn:"sequence"[T, E](Vec[Result[T, E]] rs) -> Result[Vec[T], E];                        # first Err wins (alias of try_collect on a Vec)
$fn:"traverse"[T, U, E, F](Vec[T] xs, F f) -> Result[Vec[U], E];                        # map + sequence, stops at the first Err
```

- `collect_all` pulls every item (fan-in), `try_collect` stops at the first `Err` and leaves the rest unpulled.
- Complexity: `O(n)` time, one `Vec` allocation per output; `ErrorGroup::find`/`split` are `O(n)`.

## 2.5 Backtraces and Stack-Walking API

```vetra
$impl: Backtrace {
    $fn:"len"(&self) -> usize;
    $fn:"frames"(&self) -> &[StackFrame];
    $fn:"skip"(&self, usize n) -> Backtrace;                          # drops the innermost n frames (hides library internals)
    $fn:"to_json"(&self) -> String;
    $fn:"resolve_symbols_async"(&mut self) -> $handle[Result[$void, ErrorsLibError]];   # ASYNC form: ERR_ERRORS_BACKTRACE_UNSUPPORTED when the target has no unwind info
}

$impl: StackFrame {
    $fn:"description"(&self) -> String;                               # std::stacktrace_entry::description
    $fn:"source_file"(&self) -> Option[str];
    $fn:"source_line"(&self) -> Option[u32];
}

$fn:"walk_stack"[F](F visitor) -> $void;                            # lazy walk (Java StackWalker): visitor returns ControlFlow[$void, $void]; stops at the first Break
$fn:"current_stack_depth"() -> usize;                               # O(frames); diagnostics only
```

- **Capture modes** (`LG_BACKTRACE`): `0` disabled (zero cost, `Backtrace::disabled()`), `1` raw frames (instruction/stack pointers only), `full` symbolicated with inline frames (debug info required). `LG_BACKTRACE_MAX_FRAMES` default `128`, hard cap `1024`.
- **Walk methods**: frame-pointer chain when the target keeps frame pointers (`-C force-frame-pointers`, default in `$dev`; fastest, `~25 ns/frame`), else `.eh_frame` CFI unwinding (`~0.5-2 us/frame`, cold lookups), else ORC-style tables on bare metal; a stack-corruption guard stops at the first misaligned or non-code return address.
- **Inline frames** are expanded from DWARF `DW_TAG_inlined_subroutine` (`StackFrame::inline_depth`); async routines additionally append the **logical async chain** (the `$await` parent chain recorded in the routine control block) after a `<async boundary>` marker, because the physical stack of a resumed routine does not contain its awaiters (tokio-console/`tracing-error` `SpanTrace` analogue).
- Cost control: capture happens once per `AnyError` wrapper (not per `?` hop); `Backtrace` is shared by `Shared` handle when an error is cloned across threads.
- Platform: x86-64 SysV/Win64 and AArch64 AAPCS64 unwinding as in the language reference Section 4.3; GPU device code has no backtraces (a fault word is reported to the host stream).

## 2.6 Diagnostics Rendering and Machine-Readable Output

- `DiagnosticReport::render_ansi` produces the human layout of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 3.1/3.6 (code header, primary span with caret underline, notes, fix-its, causal chain); colours are suppressed when the sink is not a TTY or `NO_COLOR` is set.
- `to_json` emits the schema of Section 3.7 of that document (`code`, `severity`, `message`, `span`, `notes`, `suggestions`, `cause`, `backtrace`) with stable key order; `emit` (ASYNC) delivers the report to the configured sink (stderr, file, `--json`/`--sarif`).
- `DiagnosticSeverity` is a classification, not an error enum (`discr: "external"`).

```vetra
$fn:"describe_chain_pretty"(&AnyError err) -> String {
    $var: Vec[String] lines <- err.chain().collect_messages();
    $var: String out <- String::new();
    for ($var: usize i in 0..lines.len()) {
        out.push_str(f"{i}: {lines[i]}\n");
    }
    if (!err.suppressed().is_empty()) {
        out.push_str(f"({err.suppressed().len()} suppressed cleanup error(s))\n");
    }
    $ret out;
}
```

## 2.7 Library Error Enum (`ErrorsLibError`)

Errors raised by this library itself (not by user code) form one band-mapped enum, `ErrorsLibError`. The core-std block `E13000..E13999` has no free 20-code slot left, so the slot is taken from the core-std overflow band `E14000..E14999` (registry [Section 8.2](../../conventions/error-handling-and-diagnostics.md) master band table; per-enum rows in Section 8.12). Every band-bearing enum in this file is registered in exactly one place of the registry; no band is shared between two enum types:

| Enum (this file) | `@error_band` | Mode | Registry location | Role |
| :-- | :-- | :-- | :-- | :-- |
| `ErrorsLibError` | `E14120..E14139` | absolute | Section 8.12 (core-std overflow) | errors raised by this library (Section 2.7) |
| `ResilienceError` | `E14140..E14159` | absolute | Section 8.12 (core-std overflow) | retry / breaker / bulkhead / limiter (Section 8.3) |
| `JoinError` | `E14160..E14179` | absolute | Section 8.12 (core-std overflow) | handle outcome errors (Section 8.4) |
| `Errc` | `E13000..E13199` | offset | Section 8.12 (core-std) | POSIX / `<system_error>` values (Section 5.1) |
| `ChannelError` | `E13200..E13219` | absolute | Section 8.12 (core-std) | channel faults (Section 8.1) |
| `VmemErrc` | `E8320..E8339` | absolute | Section 8.12 (`$vmem` band `E8300..E8399`) | `$vmem` tier faults (Section 5.2) |
| `DiagnosticSeverity`, `BacktraceStatus`, `Result`, `SignalKind` | `E13500..E13579` (20-code slots) | `discr: "external"` | Section 8.13 (provisional bands) | classifications / signal numbers, not error types; discriminants are not registry codes |
| `AuthError`, `ConfigLoadError` | `E60080..E60099`, `E60500..E60519` | absolute | Section 8.10 (documentation examples) | worked examples only (Section 12), never library codes |

```vetra
@error_band("E14120..E14139")
$enum: ErrorsLibError : uint16 {
    ERR_ERRORS_BACKTRACE_UNSUPPORTED = 14120,    # no unwind info / stripped binary / unsupported target
    ERR_ERRORS_CHAIN_TOO_DEEP        = 14121,    # > 4096 links
    ERR_ERRORS_DOWNCAST_MISMATCH     = 14122,    # AnyError::downcast to a different type (error carries the original back)
    ERR_ERRORS_PANIC_IN_HOOK         = 14123,    # panic hook panicked: double-panic abort
    ERR_ERRORS_DOUBLE_PANIC          = 14124,    # panic raised while unwinding
    ERR_ERRORS_POISONED              = 14125,    # PoisonError surfaced by a poisoned lock
    ERR_ERRORS_ALT_STACK_FAILED      = 14126,    # sigaltstack / SetThreadStackGuarantee failed
    ERR_ERRORS_SIGNAL_UNSUPPORTED    = 14127,    # signal not available on this platform
    ERR_ERRORS_SIGNAL_RESERVED       = 14128,    # SIGKILL / SIGSTOP cannot be handled
    ERR_ERRORS_EXCEPTION_PTR_NULL    = 14129,    # rethrow of a null ExceptionPtr
    ERR_ERRORS_FAULT_INJECTION_OFF   = 14130,    # FaultInjector used in a build without `fault-injection`
    ERR_ERRORS_NOT_ASYNC_SIGNAL_SAFE = 14131,    # forbidden call inside a signal/trap top half
    ERR_ERRORS_EMPTY_GROUP           = 14132     # ErrorGroup::new on an empty vector
}
```

---

# 3. ALGEBRAIC ERROR & NULL-SAFETY CONTAINERS (`$std::errors::algebraic`)

All recoverable errors propagate cleanly without exceptions using `Result[T, E]`, `Option[T]`, `Expected[T, E]`, and `$trait: FromError[E]`.

```vetra
$enum: Infallible {}   # Uninhabited bottom type for conversions that never fail

$trait: FromError[Src] {
    $fn:"from_err"(Src err) -> Self;
}

$type: VoidResult <- Result[$void, AnyError];

$enum: Option[T] {
    Some(T),
    None
}

$impl: Option[T] {
    $fn:"is_some"(&self) -> bool;
    $fn:"is_none"(&self) -> bool;
    $fn:"unwrap"(self) -> T;
    $fn:"expect"(self, str msg) -> T;
    $fn:"unwrap_or"(self, T fallback) -> T;
    $fn:"unwrap_or_else"[F](self, F f) -> T;
    $fn:"unwrap_or_default"(self) -> T;
    $unsafe $fn:"unwrap_unchecked"(self) -> T;
    $fn:"map"[U, F](self, F f) -> Option[U];
    $fn:"and_then"[U, F](self, F f) -> Option[U];
    $fn:"or_else"[F](self, F f) -> Option[T];
    $fn:"ok_or"[E](self, E err) -> Result[T, E];
    $fn:"ok_or_else"[E, F](self, F err_fn) -> Result[T, E];
    $fn:"filter"[P](self, P pred) -> Option[T];
    $fn:"take"(&mut self) -> Option[T];
    $fn:"replace"(&mut self, T val) -> Option[T];
}

@error_band("E13540..E13559", discr: "external")
$enum: Result[T, E] {
    Ok(T),
    Err(E)
}

$impl: Result[T, E] {
    $fn:"is_ok"(&self) -> bool;
    $fn:"is_err"(&self) -> bool;
    $fn:"ok"(self) -> Option[T];
    $fn:"err"(self) -> Option[E];
    $fn:"as_ref"(&self) -> Result[&T, &E];
    $fn:"as_mut"(&mut self) -> Result[&mut T, &mut E];

    # Unwrapping
    $fn:"unwrap"(self) -> T;                       # $panic if Err
    $fn:"unwrap_err"(self) -> E;                   # $panic if Ok
    $fn:"expect"(self, str msg) -> T;
    $fn:"unwrap_or"(self, T fallback) -> T;
    $fn:"unwrap_or_else"[F](self, F f) -> T;
    $fn:"unwrap_or_default"(self) -> T;
    $unsafe $fn:"unwrap_unchecked"(self) -> T;

    # Monadic transforms
    $fn:"map"[U, F](self, F f) -> Result[U, E];
    $fn:"map_err"[E2, F](self, F f) -> Result[T, E2];
    $fn:"map_or"[U, F](self, U default_val, F f) -> U;
    $fn:"map_or_else"[U, D, F](self, D err_fn, F ok_fn) -> U;
    $fn:"and"[U](self, Result[U, E] other) -> Result[U, E];
    $fn:"or"[E2](self, Result[T, E2] other) -> Result[T, E2];
    $fn:"and_then"[U, F](self, F f) -> Result[U, E];
    $fn:"or_else"[E2, F](self, F f) -> Result[T, E2];
    $fn:"inspect"[F](&self, F f) -> &Self;
    $fn:"inspect_err"[F](&self, F f) -> &Self;
    $fn:"transpose"(self) -> Option[Result[T, E]]; # When T is Option[U]
    $fn:"flatten"(self) -> Result[T, E];           # When T is Result[U, E]

    # Context & Exception Bridging
    $fn:"context"(self, String ctx_msg) -> Result[T, AnyError];
    $fn:"with_context"[F](self, F ctx_fn) -> Result[T, AnyError];
    $fn:"into_exception"(self) -> T;               # Unwraps Ok or $throws E as Exception
}

# C++23 <expected> Vocabulary Interop Alias
$struct: Unexpected[E] {
    $field: E value;
    $fn:"error"(&self) -> &E;
}

$enum: Expected[T, E] {
    Value(T),
    Unexpected(E)
}

$fn:"try_collect"[Iter, T, E](Iter stream) -> Result[Vec[T], E];
```

## 3.1 How the `?` and `$try` Operator Works

When evaluating `expr?` inside a function returning `Result[T, TargetErr]`:

1. If `expr` is `Ok(v)` -> evaluates directly to `v` with zero allocation.
2. If `expr` is `Err(e)` -> invokes `FromError[SrcErr]::from_err(e)` and executes an immediate early `$ret Err(converted)`.
3. Inside an `Option[T]` function, `opt_expr?` unwraps `Some(v)` or returns `None`.

## 3.2 Extended `Option[T]` and `Result[T, E]` Methods

```vetra
$impl: Option[T] {
    $fn:"is_some_and"[P](self, P pred) -> bool;
    $fn:"is_none_or"[P](self, P pred) -> bool;
    $fn:"map_or"[U, F](self, U default_val, F f) -> U;
    $fn:"map_or_else"[U, D, F](self, D default_fn, F f) -> U;
    $fn:"and"[U](self, Option[U] other) -> Option[U];
    $fn:"or"(self, Option[T] other) -> Option[T];
    $fn:"xor"(self, Option[T] other) -> Option[T];
    $fn:"zip"[U](self, Option[U] other) -> Option[(T, U)];
    $fn:"unzip"[A, B](self) -> (Option[A], Option[B]);               # when T is (A, B)
    $fn:"flatten"(self) -> Option[T];                                 # when T is Option[U]
    $fn:"transpose"(self) -> Result[Option[T], E];                    # when T is Result[U, E]
    $fn:"insert"(&mut self, T val) -> &mut T;
    $fn:"get_or_insert"(&mut self, T val) -> &mut T;
    $fn:"get_or_insert_with"[F](&mut self, F f) -> &mut T;
    $fn:"as_ref"(&self) -> Option[&T];
    $fn:"as_mut"(&mut self) -> Option[&mut T];
    $fn:"as_deref"(&self) -> Option[&DerefTarget[T]];
    $fn:"inspect"[F](self, F f) -> Option[T];
    $fn:"cloned"(self) -> Option[T];                                  # from Option[&T]
    $fn:"iter"(&self) -> $iter[&T];                                   # 0 or 1 item
    $fn:"expect_none"(self, str msg) -> $void;
}

$impl: Result[T, E] {
    $fn:"is_ok_and"[P](self, P pred) -> bool;
    $fn:"is_err_and"[P](self, P pred) -> bool;
    $fn:"expect_err"(self, str msg) -> E;
    $fn:"iter"(&self) -> $iter[&T];
    $fn:"copied"(self) -> Result[T, E];                               # from Result[&T, E]
    $fn:"cloned"(self) -> Result[T, E];
    $fn:"into_ok_or_err"(self) -> T;                                  # when T == E
    $fn:"to_option_chain"(self) -> Option[T];                         # alias of ok() used in pipelines
}
```

- All are `COMPUTE`, allocation-free and `inline`; closures passed in are plain `$fn` values and may themselves be async only inside an `$async` context. Evaluation order: eager methods (`and`, `or`, `unwrap_or`) evaluate their argument before the call; the `_else` forms are lazy. `unwrap`/`expect` `$panic` with the call-site `SourceLocation` and the error's `message()`.
- `Option[T]`/`Result[T, E]` are `@must_use`; dropping one unread is the `unused_must_use` lint (deny in `$release`); explicit discard is `discard(call());`.

## 3.3 Conversion Matrix Between Vocabulary Types

| From | To | Conversion | Lossless |
| :--- | :--- | :--- | :-: |
| `Option[T]` | `Result[T, E]` | `ok_or(e)` / `ok_or_else(f)` | yes |
| `Result[T, E]` | `Option[T]` / `Option[E]` | `ok()` / `err()` | no (drops the other side) |
| `Result[T, E]` | `Expected[T, E]` | `Expected::from_result(r)` | yes |
| `Expected[T, E]` | `Result[T, E]` | `to_result()` | yes |
| `Option[T]` | `Optional[T]` ([`std-utilities-library.md`](std-utilities-library.md)) | `Optional::from_option` | yes |
| `Result[T, E]` | exception | `into_exception()` (`$throw`s `E` as `Exception`; `E` must be `Into[Exception]`) | n/a |
| exception | `Result[T, AnyError]` | `$try { ... } $catch (Exception e) { Err(AnyError::from_exception(e)) }`, or the `$@ PanicToResult`/`$@ Catch` decorators | yes (typed payload retained via `NestedException`) |
| `Result[T, E1]` | `Result[T, E2]` | `map_err(f)`, or implicit via `?` + `FromError[E1] for E2` | n/a |
| `Result[Option[T], E]` | `Option[Result[T, E]]` | `transpose()` | yes |
| `JoinError` / `PanicPayload` | `AnyError` | `AnyError::new(e)` | yes |

## 3.4 Worked Example: Layered Conversion With `?`

```vetra
@error_band("E60500..E60519")
$enum: ConfigLoadError : uint16 {
    ERR_CFGL_IO     = 60500,
    ERR_CFGL_PARSE  = 60501,
    ERR_CFGL_SCHEMA = 60502
}

$impl: Error for ConfigLoadError {
    $fn:"code"(&self) -> i32 { $ret (*self) as i32; }
    $fn:"message"(&self) -> String {
        match (self) {
            case ConfigLoadError::ERR_CFGL_IO:     $ret String::from("cannot read configuration");
            case ConfigLoadError::ERR_CFGL_PARSE:  $ret String::from("configuration is not valid text");
            case ConfigLoadError::ERR_CFGL_SCHEMA: $ret String::from("configuration violates the schema");
        }
    }
    $fn:"is_transient"(&self) -> bool { $ret *self == ConfigLoadError::ERR_CFGL_IO; }
}

$impl: FromError[ErrorCode] for ConfigLoadError {
    $fn:"from_err"(ErrorCode ec) -> ConfigLoadError { $ret ConfigLoadError::ERR_CFGL_IO; }
}

$fn:"read_port"(str path) -> Result[u16, AnyError] {
    $var: String text <- $std::fs::read_to_string(path)
        .map_err(|ec| ConfigLoadError::from_err(ec))
        .context(f"reading {path}")?;
    $var: u16 port <- text.trim().parse_u16().map_err(|_| ConfigLoadError::ERR_CFGL_PARSE)?;
    $ret Ok(port);
}
```

---

# 4. COMPLETE STANDARD EXCEPTION HIERARCHY (`$std::errors::exceptions`)

Full object-oriented exception hierarchy aligned with C++ `<exception>`, `<stdexcept>`, and every domain-specific exception thrown by standard library containers, allocators, streams, regex, formatting, reflection, and concurrency primitives:

| Class Name                | Parent Class           | Trigger / Standard Library Source                                                                                                                      |
| :------------------------ | :--------------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------- |
| **`Exception`**           | _(Root)_               | Base polymorphic exception carrying message, `SourceLocation`, and optional `Backtrace`                                                                |
| **`BadException`**        | `Exception`            | Violation of dynamic exception specification or mismatched nested exception handler                                                                    |
| **`NestedException`**     | _(Mixin / Parentable)_ | Wraps captured `ExceptionPtr` for multi-layer exception causal chaining (`throw_with_nested`)                                                          |
| **`LogicError`**          | `Exception`            | Violation of static preconditions or caller contracts                                                                                                  |
| **`InvalidArgument`**     | `LogicError`           | Null, empty, NaN, or structurally invalid caller input                                                                                                 |
| **`DomainError`**         | `LogicError`           | Mathematical input outside defined domain (`sqrt(-1.0)`, `acos(2.0)`)                                                                                  |
| **`LengthError`**         | `LogicError`           | Exceeding `max_size()` in `Vector`, `String`, `SmallVec`, `FlatMap`                                                                                    |
| **`OutOfRange`**          | `LogicError`           | Checked bounds failure in `.at(idx)`, `BitSet::test()`, `Span::subspan()`                                                                              |
| **`RuntimeError`**        | `Exception`            | Condition detectable only during dynamic program execution                                                                                             |
| **`RangeError`**          | `RuntimeError`         | Computed value unrepresentable in target domain                                                                                                        |
| **`OverflowError`**       | `RuntimeError`         | Arithmetic / buffer capacity overflow                                                                                                                  |
| **`UnderflowError`**      | `RuntimeError`         | Floating-point subnormal or stack underflow                                                                                                            |
| **`SystemError`**         | `RuntimeError`         | OS/Kernel error carrying `ErrorCode` (`ec`)                                                                                                            |
| **`IoFailure`**           | `SystemError`          | Stream read/write/seek failure (`std::ios_base::failure`)                                                                                              |
| **`FilesystemError`**     | `SystemError`          | Path-aware VFS/NVMe failure carrying `path1` and optional `path2`                                                                                      |
| **`FutureError`**         | `LogicError`           | Broken promise, already retrieved `Future`, invalid shared state                                                                                       |
| **`FormatError`**         | `RuntimeError`         | Invalid format specifier string in `$std::format`                                                                                                      |
| **`RegexError`**          | `RuntimeError`         | Malformed regex pattern or NFA backtracking explosion (`regex-parser-engine`)                                                                          |
| **`FlowchartParseError`** | `RuntimeError`         | Syntax collision, unclosed Mermaid/DSL shape, Tarjan unguarded cycle, `$jump` borrow violation, or variant port divergence (`flowchart-parser-engine`) |
| **`ArithmeticError`**     | `RuntimeError`         | Integer divide by zero, FP invalid operation, checked overflow                                                                                         |
| **`TimeoutError`**        | `RuntimeError`         | Deadline exceeded on `$chan`, `$select`, `Mutex::try_lock_for`, RPC                                                                                    |
| **`CancelledError`**      | `RuntimeError`         | Cooperative cancellation token triggered on `$routine` / `$async` task                                                                                 |
| **`BadAlloc`**            | `Exception`            | Allocator / `$vmem` tier exhaustion during allocation                                                                                                  |
| **`BadArrayNewLength`**   | `BadAlloc`             | Negative or overflowing dynamic array size passed to `$new`                                                                                            |
| **`BadCast`**             | `Exception`            | Invalid checked polymorphic downcast (`dyn_cast` / RTTI mismatch failure)                                                                              |
| **`BadTypeId`**           | `Exception`            | Null polymorphic pointer dereference inside `$typeid(...)` inspection                                                                                  |
| **`BadOptionalAccess`**   | `Exception`            | Calling `.value()` on empty `Option[T]` (`None`)                                                                                                       |
| **`BadVariantAccess`**    | `Exception`            | Accessing inactive alternative of `$std::util::Variant`                                                                                                |
| **`BadAnyCast`**          | `BadCast`              | Type mismatch in `$std::util::any_cast[T](&any)`                                                                                                       |
| **`BadFunctionCall`**     | `Exception`            | Invoking an empty `$std::util::Function` wrapper                                                                                                       |
| **`BadWeakPtr`**          | `Exception`            | Constructing `SharedPtr` directly from an expired `WeakPtr`                                                                                            |

```vetra
$cls: ($name <- "Exception") {
    $attr: message: String;
    $attr: loc: SourceLocation;
    $attr: bt: Option[Backtrace];

    $method: "what"() -> StringView { $ret $ins.message.as_view(); }
    $method: "location"() -> SourceLocation { $ret $ins.loc; }
    $method: "backtrace"() -> Option[&Backtrace] { $ret $ins.bt.as_ref(); }
}

$cls: ($name <- "BadException"; $parent <- "Exception") {}

$cls: ($name <- "NestedException") {
    $attr: inner: ExceptionPtr;
    $method: "nested_ptr"() -> ExceptionPtr { $ret $ins.inner; }
    $method: "rethrow_nested"() -> void;
}

# Logic subtree
$cls: ($name <- "LogicError";      $parent <- "Exception") {}
$cls: ($name <- "InvalidArgument"; $parent <- "LogicError") {}
$cls: ($name <- "DomainError";     $parent <- "LogicError") {}
$cls: ($name <- "LengthError";     $parent <- "LogicError") {}
$cls: ($name <- "OutOfRange";      $parent <- "LogicError") {}
$cls: ($name <- "FutureError";     $parent <- "LogicError") {
    $attr: code_val: ErrorCode;
}

# Runtime subtree
$cls: ($name <- "RuntimeError";    $parent <- "Exception") {}
$cls: ($name <- "RangeError";      $parent <- "RuntimeError") {}
$cls: ($name <- "OverflowError";   $parent <- "RuntimeError") {}
$cls: ($name <- "UnderflowError";  $parent <- "RuntimeError") {}
$cls: ($name <- "FormatError";     $parent <- "RuntimeError") {}
$cls: ($name <- "RegexError";      $parent <- "RuntimeError") { $attr: regex_err_kind: i32; }
$cls: ($name <- "ArithmeticError"; $parent <- "RuntimeError") {}
$cls: ($name <- "TimeoutError";    $parent <- "RuntimeError") { $attr: elapsed_ns: uint64; }
$cls: ($name <- "CancelledError";  $parent <- "RuntimeError") {}

# System & I/O subtree
$cls: ($name <- "SystemError";     $parent <- "RuntimeError") {
    $attr: ec: ErrorCode;
    $method: "code"() -> ErrorCode { $ret $ins.ec; }
}
$cls: ($name <- "IoFailure";       $parent <- "SystemError") {}
$cls: ($name <- "FilesystemError"; $parent <- "SystemError") {
    $attr: p1: String;
    $attr: p2: Option[String];
    $method: "path1"() -> StringView;
    $method: "path2"() -> Option[StringView];
}

# Type / Alloc / Vocabulary runtime fault exceptions
$cls: ($name <- "BadAlloc";            $parent <- "Exception") { $attr: requested_bytes: usize; }
$cls: ($name <- "BadArrayNewLength";   $parent <- "BadAlloc") {}
$cls: ($name <- "BadCast";             $parent <- "Exception") {
    $attr: expected_type: *const TypeInfo;
    $attr: actual_runtime_type: *const TypeInfo;
}
$cls: ($name <- "BadTypeId";           $parent <- "Exception") {}
$cls: ($name <- "BadOptionalAccess";   $parent <- "Exception") {}
$cls: ($name <- "BadVariantAccess";    $parent <- "Exception") { $attr: active_index: usize; }
$cls: ($name <- "BadAnyCast";          $parent <- "BadCast") {}
$cls: ($name <- "BadFunctionCall";     $parent <- "Exception") {}
$cls: ($name <- "BadWeakPtr";          $parent <- "Exception") {}

# Type-erased ExceptionPtr runtime API (<exception>)
$struct: ExceptionPtr {
    $field: *void opaque_unwind_obj;
    $fn:"is_null"(&self) -> bool;
}

$fn:"current_exception"() -> ExceptionPtr;
$fn:"rethrow_exception"(ExceptionPtr p) -> void;
$fn:"make_exception_ptr"[E](E err_obj) -> ExceptionPtr;
$fn:"throw_with_nested"[E](E err_obj) -> void;
$fn:"rethrow_if_nested"(&Exception e) -> $void;
$fn:"uncaught_exceptions"() -> i32;
$fn:"set_terminate"($fn() -> $void handler) -> $fn() -> $void;     # returns the previous handler
$fn:"get_terminate"() -> $fn() -> $void;
$fn:"terminate"() -> !;                                           # never returns (`!` = never type, `@noreturn`)
```

## 4.1 Additional Domain Exceptions

Foreign hierarchies contain classes that the C++-derived table above lacks. They are defined once here and used by every `$std::*` library that raises exceptions (the `Result`-form of each is always the primary API):

| Class | Parent | Trigger / upstream analogue |
| :--- | :--- | :--- |
| **`IllegalState`** | `LogicError` | Object not in a state that permits the call (Java `IllegalStateException`, Python `RuntimeError`) |
| **`UnsupportedOperation`** | `LogicError` | Optional operation not implemented by this implementation (Java `UnsupportedOperationException`, C++ `std::errc::not_supported`) |
| **`NotImplemented`** | `LogicError` | Placeholder behaviour (`$todo()`/`$unimplemented()`; Python `NotImplementedError`, Rust `unimplemented!`) |
| **`KeyNotFound`** | `OutOfRange` | Map lookup with `[]`/`at` on a missing key (Python `KeyError`, Java `NoSuchElementException`, C++ `map::at`) |
| **`ConcurrentModification`** | `RuntimeError` | Container mutated while an iterator is live (Java `ConcurrentModificationException`, Python `RuntimeError: dict changed size`) |
| **`ParseError`** | `InvalidArgument` | Text-to-value conversion failure (`NumberFormatException`, Python `ValueError`, Rust `ParseIntError`/`ParseFloatError`); carries `position: usize`, `kind: str` |
| **`DecodeError` / `EncodeError`** | `RuntimeError` | Invalid byte sequence / unrepresentable code point (Python `UnicodeDecodeError`/`UnicodeEncodeError`, Java `CharacterCodingException`, Rust `Utf8Error`); carries `offset`, `encoding` |
| **`AssertionFailure`** | `LogicError` | `$assert`/`assert_*` failure surfaced as an exception in test harnesses (Java `AssertionError`, Python `AssertionError`) |
| **`LinkError`** | `RuntimeError` | Unresolvable symbol/ABI mismatch at load time (Java `LinkageError`, Python `ImportError`/`ModuleNotFoundError`, C `dlopen` failure); carries `symbol`, `library` |
| **`ExecutionError`** | `RuntimeError` | A routine/task failed; wraps the cause (Java `ExecutionException`, Rust `JoinError`); implements `NestedException` |
| **`InterruptedError`** | `SystemError` | Wait interrupted by a signal (`Errc::Interrupted`, C `EINTR`, Java `InterruptedException`); async waits are cancelled via `CancelToken` instead |
| **`ConnectionError`** | `SystemError` | Network faults (`Errc::ConnectionReset/Refused/Aborted`, Python `ConnectionResetError`, Java `ConnectException`) |
| **`StackOverflowFault`** | `HardwareFault` | Guard-page hit (`SignalKind::StackOverflow`); aborts after the handler: never unwinds (language contract Section 2.8) |
| **`OutOfMemoryFault`** | `BadAlloc` | Every permitted `$vmem` tier exhausted (`E8304`/`E8309` class; Java `OutOfMemoryError`, Python `MemoryError`) |

```vetra
$cls: ($name <- "IllegalState";          $parent <- "LogicError")  {}
$cls: ($name <- "UnsupportedOperation";  $parent <- "LogicError")  {}
$cls: ($name <- "NotImplemented";        $parent <- "LogicError")  {}
$cls: ($name <- "KeyNotFound";           $parent <- "OutOfRange")  { $attr: key_repr: String; }
$cls: ($name <- "ConcurrentModification";$parent <- "RuntimeError"){}
$cls: ($name <- "ParseError";            $parent <- "InvalidArgument") { $attr: position: usize; $attr: kind: str; }
$cls: ($name <- "DecodeError";           $parent <- "RuntimeError") { $attr: offset: usize; $attr: encoding: str; }
$cls: ($name <- "EncodeError";           $parent <- "RuntimeError") { $attr: code_point: u32; $attr: encoding: str; }
$cls: ($name <- "AssertionFailure";      $parent <- "LogicError")  { $attr: left: String; $attr: right: String; }
$cls: ($name <- "LinkError";             $parent <- "RuntimeError") { $attr: symbol: String; $attr: library: String; }
$cls: ($name <- "ExecutionError";        $parent <- "RuntimeError") { $attr: task_id: u64; }
$cls: ($name <- "InterruptedError";      $parent <- "SystemError")  {}
$cls: ($name <- "ConnectionError";       $parent <- "SystemError")  {}
$cls: ($name <- "StackOverflowFault";    $parent <- "HardwareFault") {}
$cls: ($name <- "OutOfMemoryFault";      $parent <- "BadAlloc")     {}
```

## 4.2 Foreign Exception Mapping Tables

**Java (`java.lang`, `java.util`, `java.io`, `java.util.concurrent`) -> Vetra**

| Java | Vetra form |
| :--- | :--- |
| `Throwable` / `Exception` / `RuntimeException` | `Exception` / `Exception` / `RuntimeError`; checked-ness is not modelled: failures that callers must handle are `Result`, the rest are exceptions or panics |
| `Error` (`VirtualMachineError`, `StackOverflowError`, `OutOfMemoryError`, `InternalError`) | `$panic` / `StackOverflowFault` (abort) / `OutOfMemoryFault` / `$panic` (bug) |
| `IllegalArgumentException`, `IllegalStateException`, `UnsupportedOperationException` | `InvalidArgument`, `IllegalState`, `UnsupportedOperation` |
| `NullPointerException` | not provided (no null; `Option[T]`) |
| `IndexOutOfBoundsException`, `ArrayIndexOutOfBoundsException`, `StringIndexOutOfBoundsException` | `OutOfRange` (or `$panic` for unchecked indexing) |
| `ClassCastException`, `ArrayStoreException` | `BadCast`; array-store is a compile error |
| `NegativeArraySizeException` | `BadArrayNewLength` |
| `ArithmeticException` | `ArithmeticError` (or `$panic` per overflow-check profile) |
| `NumberFormatException`, `DateTimeParseException`, `InputMismatchException` | `ParseError` / `TimeError::ERR_TIME_PARSE_MISMATCH` as `Result` |
| `NoSuchElementException`, `ConcurrentModificationException` | `KeyNotFound`/`OutOfRange`, `ConcurrentModification` |
| `IOException`, `FileNotFoundException`, `UncheckedIOException` | `IoFailure`/`SystemError` + `Errc::NoSuchFileOrDirectory`; unchecked wrapper not needed |
| `InterruptedException` | cancellation via `CancelToken` (`CancelledError`); signal interruption is `Errc::Interrupted` |
| `ExecutionException`, `CompletionException` | `ExecutionError` (nested cause), `JoinError` |
| `CancellationException`, `TimeoutException` | `CancelledError`, `TimeoutError` |
| `AssertionError` | `AssertionFailure` / `$panic` for `$assert` |
| `try-with-resources` + suppressed | `$defer`/`$drop` + `AnyError::with_suppressed` |

**Python (`BaseException` tree) -> Vetra**

| Python | Vetra form |
| :--- | :--- |
| `BaseException` / `Exception` | `Exception` (root); `$panic` payload for non-recoverable |
| `SystemExit`, `KeyboardInterrupt`, `GeneratorExit` | `Termination`/`ExitCode`; `SignalKind::Interrupt` event (Section 7.2); generator drop runs `$drop` (no exception) |
| `StopIteration`, `StopAsyncIteration` | not exceptions: iterators return `Option`/end the `$iter` |
| `ArithmeticError` (`ZeroDivisionError`, `OverflowError`, `FloatingPointError`) | `ArithmeticError`, `OverflowError`; FP traps via `$fenv` |
| `AssertionError`, `AttributeError`, `NameError`, `TypeError` | `AssertionFailure`; `AttributeError`/`NameError`/`TypeError` are compile errors (`E1000`-range) |
| `BufferError`, `EOFError` | `OverflowError`; `Errc::NoDataAvailable` / end-of-stream `Option::None` |
| `ImportError`, `ModuleNotFoundError` | `LinkError` / `$std::modules` resolution error `E_MOD_*` |
| `LookupError` (`IndexError`, `KeyError`) | `OutOfRange`, `KeyNotFound` |
| `MemoryError` | `OutOfMemoryFault` |
| `OSError` (`FileNotFoundError`, `PermissionError`, `FileExistsError`, `TimeoutError`, `ConnectionError`, `BrokenPipeError`, `BlockingIOError`, ...) | `SystemError` carrying `ErrorCode` with the matching `Errc` (`NoSuchFileOrDirectory`, `PermissionDenied`, `FileExists`, `TimedOut`, `Connection*`, `BrokenPipe`, `ResourceUnavailableTryAgain`) |
| `RuntimeError` (`NotImplementedError`, `RecursionError`) | `RuntimeError`/`NotImplemented`; recursion exhaustion is `StackOverflowFault` |
| `SyntaxError`, `IndentationError` | compile diagnostics (`E0600..E0800`) / `ParseError` for runtime `eval`-like parsers |
| `ValueError`, `UnicodeError` (`UnicodeDecodeError`, `UnicodeEncodeError`) | `InvalidArgument`/`ParseError`; `DecodeError`/`EncodeError` |
| `ExceptionGroup`, `except*` | `ErrorGroup`, `ErrorGroup::split` |
| `raise X from Y`, `__cause__`, `__context__`, `__suppress_context__`, `add_note` | `AnyError::new(x)` with `source = y`, `with_suppressed`, `add_note` |
| `Warning` family (`DeprecationWarning`, `ResourceWarning`, ...) | run-time warnings of Section 9.3 (`DiagnosticSeverity::Warn`) |

**C++ (`<exception>`, `<stdexcept>`, `<system_error>`, `<new>`, `<typeinfo>`, `<future>`, `<ios>`, `<regex>`, `<format>`, `<filesystem>`)**: every standard class is present in the table of Section 4 (`exception`, `bad_exception`, `nested_exception`, `logic_error`, `invalid_argument`, `domain_error`, `length_error`, `out_of_range`, `runtime_error`, `range_error`, `overflow_error`, `underflow_error`, `system_error`, `ios_base::failure` = `IoFailure`, `filesystem_error`, `future_error`, `bad_alloc`, `bad_array_new_length`, `bad_cast`, `bad_typeid`, `bad_optional_access`, `bad_variant_access`, `bad_any_cast`, `bad_function_call`, `bad_weak_ptr`, `bad_expected_access` -> `ERR_UTIL_BAD_EXPECTED_ACCESS`, `regex_error` = `RegexError`, `format_error` = `FormatError`, `tx_exception` n/a). **Not provided**: dynamic exception specifications (`throw(X)`, removed in C++17/20), `std::unexpected`/`set_unexpected` (removed), `std::uncaught_exception()` (use `uncaught_exceptions()`), function-try-blocks on constructors (constructors are not special: use `Result`-returning `new`).

## 4.3 `ExceptionPtr` and Nested Exceptions in Detail

```vetra
$impl: ExceptionPtr {
    $fn:"is_null"(&self) -> bool;
    $fn:"rethrow"(self) -> !;                                     # ERR_ERRORS_EXCEPTION_PTR_NULL ($panic) when null
    $fn:"type_id"(&self) -> Option[TypeId];
    $fn:"what"(&self) -> Option[String];
    $fn:"clone"(&self) -> ExceptionPtr;                           # O(1): reference-counted; safe across threads
}

$fn:"nested_exceptions"(&Exception e) -> $iter[ExceptionPtr];     # walks `NestedException` links outermost first (C++ `rethrow_if_nested` loop)
$fn:"exception_to_any_error"(ExceptionPtr p) -> AnyError;
$fn:"any_error_to_exception"(AnyError e) -> Exception;
```

- An `ExceptionPtr` owns a reference-counted unwind object in the *thread unwind arena* (`$tier2_dram`); transferring it to another thread (`Promise::set_exception` -> `Future::get`) is `O(1)` and lock-free; the object is freed when the last handle drops.
- `throw_with_nested(e)` wraps the *currently handled* exception (if any) inside `NestedException` and throws `e` derived from it; `rethrow_if_nested(e)` rethrows the inner one. Chains are acyclic and depth-limited to `4096` like error chains.
- `uncaught_exceptions()` returns the number of exceptions currently unwinding on this thread (used by destructors to decide between throwing and logging: the double-panic rule).

## 4.4 Exception-Safety Guarantees

| Guarantee | Meaning | Vetra tool |
| :--- | :--- | :--- |
| **No-throw** | never raises | `$noexcept` (PENDING `R2-C1-05`): an escaping exception calls `terminate()` at the function boundary *after* phase 1 found no handler |
| **Strong** | operation either completes or has no effect | copy-and-swap (`swap`/`exchange`/`take`), `ScopeGuard` with `dismiss()` on commit |
| **Basic** | invariants hold, no leaks | `$drop`/`$defer` on every path (resources are always released) |
| **None** | possible corruption | forbidden in std: every std operation is at least Basic |

Rules: `$drop`, `swap`, move construction, and `ErrorCode` operations are `$noexcept` by contract; throwing from `$drop` while unwinding is a double panic (`abort`); library code reports expected failures through `Result` and throws only at documented exception boundaries (deep abort, C++ ABI, resource exhaustion).

---

# 5. SYSTEM, OS, POSIX & `$vmem` ERROR TAXONOMY (`$std::errors::system`)

Platform-independent error codes (`ErrorCode`), portable error conditions (`ErrorCondition`), singleton error categories (`ErrorCategory`), OS `errno`/Win32 adapters, and `$vmem` memory-tier fault taxonomy.

## 5.1 Exhaustive POSIX / `<system_error>` `Errc` Enumeration

```vetra
@error_band("E13000..E13199", discr: "offset")
$enum: Errc : i32 {
    Success                     = 0,
    OperationNotPermitted       = 1,    # EPERM
    NoSuchFileOrDirectory       = 2,    # ENOENT
    NoSuchProcess               = 3,    # ESRCH
    Interrupted                 = 4,    # EINTR
    IoError                     = 5,    # EIO
    NoSuchDeviceOrAddress       = 6,    # ENXIO
    ArgumentListTooLong         = 7,    # E2BIG
    ExecutableFormatError       = 8,    # ENOEXEC
    BadFileDescriptor           = 9,    # EBADF
    NoChildProcess              = 10,   # ECHILD
    ResourceUnavailableTryAgain = 11,   # EAGAIN / EWOULDBLOCK
    NotEnoughMemory             = 12,   # ENOMEM
    PermissionDenied            = 13,   # EACCES
    BadAddress                  = 14,   # EFAULT
    DeviceOrResourceBusy        = 16,   # EBUSY
    FileExists                  = 17,   # EEXIST
    CrossDeviceLink             = 18,   # EXDEV
    NoSuchDevice                = 19,   # ENODEV
    NotADirectory               = 20,   # ENOTDIR
    IsADirectory                = 21,   # EISDIR
    InvalidArgument             = 22,   # EINVAL
    TooManyFilesOpenInSystem    = 23,   # ENFILE
    TooManyFilesOpen            = 24,   # EMFILE
    InappropriateIoControlOp    = 25,   # ENOTTY
    TextFileBusy                = 26,   # ETXTBSY
    FileTooLarge                = 27,   # EFBIG
    NoSpaceOnDevice             = 28,   # ENOSPC
    InvalidSeek                 = 29,   # ESPIPE
    ReadOnlyFileSystem          = 30,   # EROFS
    TooManyLinks                = 31,   # EMLINK
    BrokenPipe                  = 32,   # EPIPE
    ArgumentOutOfDomain         = 33,   # EDOM
    ResultOutOfRange            = 34,   # ERANGE
    DeadlockWouldOccur          = 35,   # EDEADLK
    FilenameTooLong             = 36,   # ENAMETOOLONG
    NoLockAvailable             = 37,   # ENOLCK
    FunctionNotSupported        = 38,   # ENOSYS
    DirectoryNotEmpty           = 39,   # ENOTEMPTY
    TooManySymbolicLinkLevels   = 40,   # ELOOP
    NoMessageOfDesiredType      = 42,   # ENOMSG
    IdentifierRemoved           = 43,   # EIDRM
    NotAStream                  = 60,   # ENOSTR
    NoDataAvailable             = 61,   # ENODATA
    StreamTimeout               = 62,   # ETIME
    OutOfStreamsResources       = 63,   # ENOSR
    NoLink                      = 67,   # ENOLINK
    ProtocolError               = 71,   # EPROTO
    BadMessage                  = 74,   # EBADMSG
    ValueTooLarge               = 75,   # EOVERFLOW
    IllegalByteSequence         = 84,   # EILSEQ
    NotASocket                  = 88,   # ENOTSOCK
    DestinationAddressRequired  = 89,   # EDESTADDRREQ
    MessageSize                 = 90,   # EMSGSIZE
    WrongProtocolType           = 91,   # EPROTOTYPE
    NoProtocolOption            = 92,   # ENOPROTOOPT
    ProtocolNotSupported        = 93,   # EPROTONOSUPPORT
    OperationNotSupported       = 95,   # EOPNOTSUPP
    AddressFamilyNotSupported   = 97,   # EAFNOSUPPORT
    AddressInUse                = 98,   # EADDRINUSE
    AddressNotAvailable         = 99,   # EADDRNOTAVAIL
    NetworkDown                 = 100,  # ENETDOWN
    NetworkUnreachable          = 101,  # ENETUNREACH
    NetworkReset                = 102,  # ENETRESET
    ConnectionAborted           = 103,  # ECONNABORTED
    ConnectionReset             = 104,  # ECONNRESET
    NoBufferSpace               = 105,  # ENOBUFS
    AlreadyConnected            = 106,  # EISCONN
    NotConnected                = 107,  # ENOTCONN
    TimedOut                    = 110,  # ETIMEDOUT
    ConnectionRefused           = 111,  # ECONNREFUSED
    HostUnreachable             = 113,  # EHOSTUNREACH
    OperationInProgress         = 115,  # EINPROGRESS
    OperationCanceled           = 125,  # ECANCELED
    OwnerDead                   = 130,  # EOWNERDEAD
    StateNotRecoverable         = 131,  # ENOTRECOVERABLE
    # Linux/POSIX extensions (all <= 133; offset mode keeps registry code = 13000 + value)
    NotABlockDevice             = 15,   # ENOTBLK
    TooManyUsers                = 87,   # EUSERS
    Shutdown                    = 108,  # ESHUTDOWN
    TooManyReferences           = 109,  # ETOOMANYREFS
    HostDown                    = 112,  # EHOSTDOWN
    ConnectionAlreadyInProgress = 114,  # EALREADY
    StaleFileHandle             = 116,  # ESTALE
    DiskQuotaExceeded           = 122,  # EDQUOT
    NoMedium                    = 123,  # ENOMEDIUM
    WrongMediumType             = 124,  # EMEDIUMTYPE
    RfKill                      = 132,  # ERFKILL
    HwPoison                    = 133   # EHWPOISON
}
```

## 5.2 `ErrorCategory`, `ErrorCode`, `ErrorCondition` & `$vmem` Tier Faults

```vetra
@error_band("E8320..E8339")
$enum: VmemErrc : i32 {
    Tier0CacheExhausted  = 8320,
    Tier1VramExhausted   = 8321,
    Tier2DramExhausted   = 8322,
    Tier3CxlFault        = 8323,    # CXL.mem link/poison fault (former name Tier3NvramFault retired: tier 3 is $tier3_cxl)
    Tier5StorageIoFault  = 8324,
    CapabilityTokenRevoked = 8325,
    BorrowAliasViolation = 8326,
    UnalignedTierAccess  = 8327,
    DmaFenceTimeout      = 8328,
    Tier4ZramExhausted   = 8329     # $tier4_zram compressed-memory pool exhausted
}

$cls: ($name <- "ErrorCategory") {
    $method: "name"() -> str;
    $method: "message"(i32 code_val) -> String;
    $method: "default_error_condition"(i32 code_val) -> ErrorCondition;
    $method: "equivalent"(i32 code_val, const ErrorCondition &cond) -> bool;
}

$struct: ErrorCode {
    $field: i32 val;
    $field: *const ErrorCategory cat;

    $fn:"value"(&self) -> i32 { $ret self.val; }
    $fn:"category"(&self) -> &ErrorCategory { $ret *self.cat; }
    $fn:"message"(&self) -> String { $ret self.cat.message(self.val); }
    $fn:"default_error_condition"(&self) -> ErrorCondition;
    $fn:"is_error"(&self) -> bool { $ret self.val != 0; }
    $fn:"clear"(&mut self) -> $void { self.val <- 0; }
}

$struct: ErrorCondition {
    $field: i32 val;
    $field: *const ErrorCategory cat;

    $fn:"value"(&self) -> i32 { $ret self.val; }
    $fn:"category"(&self) -> &ErrorCategory { $ret *self.cat; }
    $fn:"message"(&self) -> String { $ret self.cat.message(self.val); }
}

$fn:"generic_category"() -> &ErrorCategory;
$fn:"system_category"() -> &ErrorCategory;
$fn:"iostream_category"() -> &ErrorCategory;
$fn:"future_category"() -> &ErrorCategory;
$fn:"vmem_category"() -> &ErrorCategory;
$fn:"net_category"() -> &ErrorCategory;

$fn:"make_error_code"(Errc e) -> ErrorCode;
$fn:"make_error_condition"(Errc e) -> ErrorCondition;
$fn:"last_os_error"() -> ErrorCode;
$fn:"from_errno"(i32 raw_errno) -> ErrorCode;
$fn:"from_win32_error"(uint32 win_err) -> ErrorCode;
$fn:"from_ntstatus"(uint32 status) -> ErrorCode;
```

## 5.3 `errno`, Win32 and NTSTATUS Translation Tables

`Errc` discriminants are the **Linux/glibc (asm-generic) `errno` numbers** and are the canonical Vetra numbering on every platform; `from_errno` translates host values through a `256`-entry `O(1)` table per platform (`Errc::OperationNotSupported` also covers `ENOTSUP`, `Errc::ResourceUnavailableTryAgain` also covers `EWOULDBLOCK`, `EDEADLOCK` is `DeadlockWouldOccur`).

| Condition | Linux | macOS / FreeBSD | Windows (Win32 / Winsock) | `Errc` |
| :--- | :-: | :-: | :--- | :--- |
| try again / would block | `EAGAIN` 11 | `EAGAIN` 35 | `WSAEWOULDBLOCK` 10035 | `ResourceUnavailableTryAgain` |
| connection in progress | `EINPROGRESS` 115 | 36 | `WSAEINPROGRESS` 10036 | `OperationInProgress` |
| already in progress | `EALREADY` 114 | 37 | `WSAEALREADY` 10037 | `ConnectionAlreadyInProgress` |
| address in use | `EADDRINUSE` 98 | 48 | `WSAEADDRINUSE` 10048 | `AddressInUse` |
| connection reset | `ECONNRESET` 104 | 54 | `WSAECONNRESET` 10054 | `ConnectionReset` |
| timed out | `ETIMEDOUT` 110 | 60 | `WSAETIMEDOUT` 10060 / `ERROR_TIMEOUT` 1460 | `TimedOut` |
| connection refused | `ECONNREFUSED` 111 | 61 | `WSAECONNREFUSED` 10061 | `ConnectionRefused` |
| not found | `ENOENT` 2 | 2 | `ERROR_FILE_NOT_FOUND` 2, `ERROR_PATH_NOT_FOUND` 3 | `NoSuchFileOrDirectory` |
| permission | `EACCES` 13 | 13 | `ERROR_ACCESS_DENIED` 5, `ERROR_SHARING_VIOLATION` 32 (mapped to `DeviceOrResourceBusy`) | `PermissionDenied` |
| exists | `EEXIST` 17 | 17 | `ERROR_ALREADY_EXISTS` 183, `ERROR_FILE_EXISTS` 80 | `FileExists` |
| invalid argument | `EINVAL` 22 | 22 | `ERROR_INVALID_PARAMETER` 87 | `InvalidArgument` |
| no space | `ENOSPC` 28 | 28 | `ERROR_DISK_FULL` 112, `ERROR_HANDLE_DISK_FULL` 39 | `NoSpaceOnDevice` |
| out of memory | `ENOMEM` 12 | 12 | `ERROR_NOT_ENOUGH_MEMORY` 8, `ERROR_OUTOFMEMORY` 14 | `NotEnoughMemory` |
| broken pipe | `EPIPE` 32 | 32 | `ERROR_BROKEN_PIPE` 109, `ERROR_NO_DATA` 232 | `BrokenPipe` |
| directory not empty | `ENOTEMPTY` 39 | 66 | `ERROR_DIR_NOT_EMPTY` 145 | `DirectoryNotEmpty` |
| too many open files | `EMFILE` 24 | 24 | `ERROR_TOO_MANY_OPEN_FILES` 4, `WSAEMFILE` 10024 | `TooManyFilesOpen` |
| name too long | `ENAMETOOLONG` 36 | 63 | `ERROR_FILENAME_EXCED_RANGE` 206 | `FilenameTooLong` |
| operation canceled | `ECANCELED` 125 | 89 | `ERROR_OPERATION_ABORTED` 995, `WSA_OPERATION_ABORTED` | `OperationCanceled` |

- **NTSTATUS** (`from_ntstatus`): `STATUS_ACCESS_DENIED` (`0xC0000022`) -> `PermissionDenied`; `STATUS_OBJECT_NAME_NOT_FOUND` (`0xC0000034`) / `STATUS_OBJECT_PATH_NOT_FOUND` (`0xC000003A`) -> `NoSuchFileOrDirectory`; `STATUS_OBJECT_NAME_COLLISION` (`0xC0000035`) -> `FileExists`; `STATUS_SHARING_VIOLATION` (`0xC0000043`) -> `DeviceOrResourceBusy`; `STATUS_NO_MEMORY` (`0xC0000017`) -> `NotEnoughMemory`; `STATUS_DISK_FULL` (`0xC000007F`) -> `NoSpaceOnDevice`; `STATUS_INVALID_PARAMETER` (`0xC000000D`) -> `InvalidArgument`; `STATUS_CANCELLED` (`0xC0000120`) -> `OperationCanceled`; `STATUS_TIMEOUT` (`0x00000102`) -> `TimedOut`. Unmapped codes keep their native value under `system_category()` and report `default_error_condition() == Errc::IoError`.
- `last_os_error()` returns the value captured by the FFI shim at the call edge (`errno`/`GetLastError()`/`WSAGetLastError()`); Vetra code never reads a global `errno` (no thread-local mutation race with `$await` migrations).
- `ErrorCode::from_errno_unchecked` is not provided; unknown host values map to `Errc::IoError` with the raw value retained in `ErrorCode::native`.

## 5.4 Categories, Equivalence and User Enums as Error Codes

```vetra
$trait: IsErrorCodeEnum {                                      # C++ std::is_error_code_enum + make_error_code ADL hook in one trait
    $fn:"category"() -> &ErrorCategory;
    $fn:"to_i32"(&self) -> i32;
}

$impl: ErrorCode {
    $fn:"from_enum"[E: IsErrorCodeEnum](E e) -> ErrorCode;       # ErrorCode { val: e.to_i32(), cat: E::category() }
    $fn:"equals_condition"(&self, &ErrorCondition c) -> bool;    # category.equivalent(value, c) || c.category.equivalent(self, c.value)
    $fn:"native"(&self) -> i64;                                  # raw platform value when category is system_category
}

$impl: ErrorCategory {
    $fn:"instance_id"(&self) -> u64;                             # category identity is address equality; id is for diagnostics/serialisation
}
```

- **Equality**: `ErrorCode == ErrorCode` iff `value` and category *address* are equal; `ErrorCode == ErrorCondition` goes through `equivalent`, so `ErrorCode{ECONNRESET, system_category} == Errc::ConnectionReset` holds on every platform (the `std::error_condition` portability contract).
- `generic_category()` holds the portable `Errc` set; `system_category()` the host numbers; `iostream_category`, `future_category`, `vmem_category` (`VmemErrc`), `net_category` (`E7300` socket band) are fixed singletons in `.rodata`; user categories are declared once (`CustomErrorCategory`, Section 12.4).
- `ErrorCode`/`ErrorCondition` are `16` bytes (`i32 val` + padding + pointer), `Copy`, trivially comparable, `Send + Sync`.
- **Rust `io::ErrorKind` mapping** (classification only): `NotFound` = `NoSuchFileOrDirectory`; `PermissionDenied` = `PermissionDenied`/`OperationNotPermitted`; `ConnectionRefused/Reset/Aborted`, `NotConnected`, `AddrInUse`, `AddrNotAvailable`, `BrokenPipe`, `AlreadyExists` = `FileExists`, `WouldBlock` = `ResourceUnavailableTryAgain`, `InvalidInput` = `InvalidArgument`, `InvalidData` = `IllegalByteSequence`/`BadMessage`, `TimedOut` = `TimedOut`, `WriteZero`/`UnexpectedEof` = stream-level `IoFailure` conditions, `Interrupted` = `Interrupted`, `Unsupported` = `FunctionNotSupported`, `OutOfMemory` = `NotEnoughMemory`, `StorageFull` = `NoSpaceOnDevice`, `ReadOnlyFilesystem` = `ReadOnlyFileSystem`, `ResourceBusy` = `DeviceOrResourceBusy`, `Deadlock` = `DeadlockWouldOccur`, `CrossesDevices` = `CrossDeviceLink`, `FileTooLarge` = `FileTooLarge`, `NotADirectory`/`IsADirectory`/`DirectoryNotEmpty`/`FilenameTooLong`/`TooManyLinks` = same-named `Errc`.

---

# 6. CONTROL-FLOW HANDLING, SCOPE GUARDS & TWO-PHASE UNWIND ABI (`$std::errors::handling`)

## 6.1 `$try` / `$catch` / `$finally`, Guarded Catch & `$throw`

- `$try { ... }` introduces a zero-happy-path-cost exception-protected region backed by compiler-emitted LSDA (Language-Specific Data Area) tables.
- `$catch` supports **exact type**, **polymorphic parent matching**, **guarded predicates (`when (...)`)**, **multi-exception catch (`A | B`)**, and **wildcard fallback (`catch (...)`)**.
- `$finally { ... }` runs unconditionally on normal completion, `$ret`, `$break`, or active stack unwind. Guarded catch (`when`), multi-type catch, `$rethrow` and `$noexcept` are proposed forms (`PENDING R2-C1-05`, Section 6.4).

```vetra
$fn:"transactional_upload"(str uri, $own Buf[uint8] payload) -> Result[usize, AnyError] {
    ConnHandle conn = net.connect(uri)?;
    $defer { conn.close(); }                                  # Runs on ANY scope exit (LIFO)
    $defer_on_err { telemetry.inc("upload_failed_count"); }  # Runs ONLY when unwinding or returning Err (PENDING R2-C1-05)

    $try {
        usize sent = conn.send_all(&payload)?;
        $ret Ok(sent);
    } $catch (IoFailure e) when (e.code().value() == (Errc::BrokenPipe as i32)) {
        log_warn("Transient broken pipe during upload: ", e.what());
        $rethrow;
    } $catch (SystemError | TimeoutError e) {
        $ret Err(AnyError::new(e).context("network transport failure"));
    } $catch (...) {
        ExceptionPtr unknown = current_exception();
        log_error("Unexpected exception captured cleanly.");
        $ret Err(AnyError::msg("unknown exception").context(uri));
    } $finally {
        conn.flush_metrics();
    }
}
```

## 6.2 Deterministic LIFO Scope Guards (`$defer`, `$defer_on_exit`, `$defer_on_ok`, `$defer_on_err`)

- `$defer` statements execute in **strict LIFO order** during normal function return, `?` early exit, `$break`, OR Phase-2 exception unwind.
- Explicit programmable `ScopeGuard[F]` lets callers disarm cleanup on commit (`guard.dismiss()`):

```vetra
$enum: ScopeExitTrigger : uint8 {
    Always    = 0,
    OnSuccess = 1,
    OnFailure = 2
}

$struct: ScopeGuard[F] {
    $field: F callback;
    $field: ScopeExitTrigger trigger;
    $field: bool active;

    $fn:"new"(F cb, ScopeExitTrigger trig) -> ScopeGuard[F];
    $fn:"dismiss"(&mut self) -> $void { self.active <- false; }
}
```

## 6.3 `$noexcept`, Two-Phase `$unwind` ABI & `$panic` / `$recover`

- **`$noexcept` Functions**: Stamped onto ABI symbols so the compiler proves statically (or converts any escaping exception into immediate `terminate()`) that no exception crosses a real-time DSP, ISR, or FFI boundary.
- **Two-Phase Zero-Cost `$unwind` ABI**:
  1. **Phase 1 (Search)**: Uses `.eh_frame` CIE/FDE (ELF/DWARF) or `.pdata`/`.xdata` (Windows SEH) tables to locate a matching `$catch` or `$recover` landing pad without mutating stack frames or local destructors. If none exists, triggers `terminate()` before destroying state so crash dumps retain exact leaf variables.
  2. **Phase 2 (Cleanup & Cleanup Landing)**: Walks frames from leaf to catcher, invoking `$drop` destructors and `$defer`/`$finally` blocks deterministically in reverse order, freeing uniquely owned `$vmem` buffers, then jumps to the catcher's landing pad.
- **`$panic` & `$recover` Runtime API**:

```vetra
$struct: PanicPayload {
    $field: String message;
    $field: Option[AnyError] cause;
    $field: SourceLocation location;
}

$struct: PanicInfo {
    $field: &PanicPayload payload;
    $field: uint64 thread_id;
    $field: Backtrace backtrace;
}

$fn:"set_panic_hook"($fn(&PanicInfo) -> $void hook) -> $void;
$fn:"take_panic_hook"() -> $fn(&PanicInfo) -> $void;
$fn:"catch_unwind"[T, F](F work) -> Result[T, PanicPayload];
```

## 6.4 `$noexcept`, Exception Boundaries and Exception-Safe Design Checklist

> **PENDING CONVENTION (R2-C1-05)**: the statement forms `$catch (...) when (pred)` (guarded catch), `$catch (A | B e)` (multi-type catch), bare `$rethrow`, `$noexcept` (function attribute), and the scope-conditional defers `$defer_on_ok { }` / `$defer_on_err { }` / `$defer_on_exit { }` are used by this library but only `$try`/`$catch`/`$finally`/`$throw`/`$defer`/`$panic`/`$recover` are defined in `docs/conventions/` ([`conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md) Section 6.4). Upstream: C++ `noexcept`, Java multi-catch `catch (A | B e)` and exception filters (C# `when`), Python `raise` (bare re-raise) and `except*`, Rust `scopeguard::defer_on_unwind!`/`defer_on_success!`. Proposed: attribute `@noexcept` spelled `$noexcept` on the signature, the other forms exactly as written in this document; `$defer_on_err` runs on `Err`-return, `?`, `$break` out of failure, or unwind; `$defer_on_ok` only on normal completion.

Design checklist for authors of std/third-party libraries:

1. Return `Result[T, E]` for anything a caller can reasonably handle; throw only for deep abort, FFI/C++ boundaries and resource exhaustion; `$panic` only for bugs.
2. Mark `$drop`, `swap`, `move`, ISR handlers, real-time DSP callbacks and FFI trampolines `$noexcept`.
3. Never throw across an `$async` boundary: the `$handle` carries `Result` (language contract Section 6.3).
4. Never throw from a top-half interrupt handler or a signal top half (E8213-class `InterruptHandlerPanic`).
5. Use `ScopeGuard` for strong guarantees: `dismiss()` after commit.
6. Keep exception hierarchies shallow (`<= 4` levels) and catch by most-derived type first; `$catch (Exception e)` is a last resort and is **not** a `$panic` handler.

## 6.5 `Termination`, `ExitCode` and Process Exit

> **PENDING CONVENTION (R2-A3-15)**: `$trait: Termination` and exit status `101` for panics are proposed (Rust parity); the exit-code table itself restates existing CLI behaviour.

```vetra
$trait: Termination {
    $fn:"report"(self) -> ExitCode;                      # analogue of Rust Termination
}

$struct: ExitCode { $field: u8 code; }                   # 0..=255; the sysexits.h registry enum lives in $std::devtools::cli (ExitCode band E13620..E13649)

$impl: ExitCode {
    $fn:"SUCCESS"() -> ExitCode;                          # 0
    $fn:"FAILURE"() -> ExitCode;                          # 1
    $fn:"from_signal"(SignalKind s) -> ExitCode;          # 128 + signo (SIGSEGV -> 139)
}

$fn:"abort"() -> !;                                       # immediate hardware halt (UD2 / UDF) + minidump; no unwinding, no $drop
$fn:"exit_process"(i32 status) -> !;                      # runs registered at-exit handlers (LIFO) and flushes stdio; status truncated to 0..255
$fn:"quick_exit_process"(i32 status) -> !;                # C quick_exit: only at_quick_exit handlers
$fn:"at_exit"($fn() -> $void handler) -> Result[$void, ErrorsLibError];   # C atexit; capacity >= 32 handlers
```

- Mapping from `$main` return values to exit status follows [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 2.7 (`Ok` -> 0, `Err(e)` -> `[E####] message` + chain on stderr and exit `1`, uncaught panic -> unwind then `101`, `-C panic=abort` -> `134`, fatal trap -> `128 + signo`).
- `exit_process` is `COMPUTE` on the calling routine but runs handlers on the main routine; never call it from a top-half handler.

## 6.6 Panic API: Hooks, Payloads, `resume_unwind`, Unwind Safety and Poisoning

> **PENDING CONVENTION (R2-A3-13)**: `$panic_with`, `resume_unwind`, `AssertUnwindSafe`, `@unwind_safe`, `PoisonError`/`ParkingMutex` and `panicking()` are proposed names (Rust `panic::panic_any`, `resume_unwind`, `AssertUnwindSafe`, `PoisonError`, `thread::panicking`; C++ `uncaught_exceptions`).

```vetra
$fn:"panic_with"[E: Error](E err) -> !;                              # $panic_with(err): payload is the typed error; recoverable by downcast
$fn:"resume_unwind"(PanicPayload payload) -> !;                      # continue unwinding without re-invoking the hook
$fn:"panicking"() -> bool;                                           # true while this routine/thread is unwinding (use in $drop to avoid fallible cleanup)
$fn:"panic_count"() -> u32;

$struct: AssertUnwindSafe[T] { $field: T inner; }                    # opt-in wrapper: asserts the caller handles torn state

$impl: PanicPayload {
    $fn:"downcast_ref"[E: Error](&self) -> Option[&E];
    $fn:"downcast"[E: Error](self) -> Result[E, PanicPayload];
    $fn:"message_str"(&self) -> Option[str];
}

$struct: PoisonError[G] {                                             # a lock guard dropped while panicking poisons the lock
    $field: G guard;                                                  # recover with into_inner(): the data may be torn
}
$impl: PoisonError[G] {
    $fn:"into_inner"(self) -> G;
    $fn:"get_ref"(&self) -> &G;
}
$enum: TryLockFailure[G] {                                            # Rust std::sync::TryLockError (renamed: not a registry error enum)
    Poisoned(PoisonError[G]),
    WouldBlock
}
```

- `catch_unwind` is only effective under `-C panic=unwind`; `&mut` captures crossing the fence must be `@unwind_safe` or wrapped in `AssertUnwindSafe` (language contract Section 2.5); `ParkingMutex` (never poisons) is the opt-out. Poisoning is reported as `ERR_ERRORS_POISONED` when converted to `AnyError`.
- **Double panic**: a panic inside a panic hook (`ERR_ERRORS_PANIC_IN_HOOK`) or while `$drop` runs during phase 2 (`ERR_ERRORS_DOUBLE_PANIC`) executes `abort()` immediately with a minidump. Hooks must not allocate from a possibly exhausted tier and must not panic.
- **Hook execution**: the hook runs on the panicking routine before unwinding, with the stack intact; the default hook prints `thread '<name>' panicked at <file>:<line>:<col>: <message>` and, if `LG_BACKTRACE` is set, the backtrace; `take_panic_hook()` restores the default.
- `PanicHookInfo` is `PanicInfo` (alias kept for Rust-source parity).

---

# 7. HARDWARE TRAPS & OS SIGNAL-TO-ERROR BRIDGE (`$std::errors::traps`)

Bridges asynchronous CPU faults, OS POSIX signals, Windows Structured Exceptions (SEH), and GPU compute ring errors safely into typed `TrapError` / `HardwareFault` structures without corrupting allocator locks.

| Signal / Fault       | Native Enum Variant              | Platform Equivalent                            | Recoverability                                  |
| :------------------- | :------------------------------- | :--------------------------------------------- | :---------------------------------------------- |
| **`SIGSEGV`**        | `SignalKind::SegFault`           | Win32 `STATUS_ACCESS_VIOLATION`                | Guarded via `$trap_guard` sandbox               |
| **`SIGFPE`**         | `SignalKind::FloatingPoint`      | Win32 `STATUS_INT_DIVIDE_BY_ZERO` / FP Invalid | Recoverable via `ArithmeticError`               |
| **`SIGILL`**         | `SignalKind::IllegalInstruction` | Win32 `STATUS_ILLEGAL_INSTRUCTION`             | Fatal unless JIT probe sandboxed                |
| **`SIGBUS`**         | `SignalKind::BusAlignment`       | Win32 `STATUS_DATATYPE_MISALIGNMENT`           | Recoverable inside mmap/DMA probe               |
| **`SIGPIPE`**        | `SignalKind::BrokenPipe`         | Socket peer close                              | Masked by default -> returns `Errc::BrokenPipe` |
| **`SIGABRT`**        | `SignalKind::Abort`              | Process `abort()`                              | Crash telemetry flush only                      |
| **`STACK_OVERFLOW`** | `SignalKind::StackOverflow`      | Win32 `STATUS_STACK_OVERFLOW`                  | Handled on pre-allocated alt-stack + red-zone   |

```vetra
@error_band("E13560..E13579", discr: "external")
$enum: SignalKind : uint16 {
    SegFault          = 11,
    FloatingPoint     = 8,
    IllegalInstruction = 4,
    BusAlignment      = 7,
    BrokenPipe        = 13,
    Abort             = 6,
    Interrupt         = 2,
    Terminate         = 15,
    StackOverflow     = 256,
    GpuDeviceLost     = 512
}

$cls: ($name <- "HardwareFault"; $parent <- "RuntimeError") {
    $attr: signal: SignalKind;
    $attr: fault_address: uint64;
    $attr: gpu_stream_id: Option[uint32];
}

# Signal-safe alt-stack trap boundary translating hardware faults into Result[T, HardwareFault]
$fn:"run_in_trap_guard"[T, F](F body) -> Result[T, HardwareFault];
$fn:"install_alt_stack"(usize bytes) -> Result[$void, SystemError];
```

- **Full Programmable & Custom Interrupt Bridge**: CPU hardware vectors (`#DE`/`#PF`/`#GP`/`#UD`/`#AC`), multi-arch interrupt controllers, top/bottom-half deferral, `CustomInterruptBuilder`, `IsrErrorBridge`, and `InterruptStormBreaker` live in [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts::errors`, error codes `E8201..E8218`).

## 7.1 POSIX/Windows Signal Catalogue and Async-Signal Safety

`SignalKind` (registered in the provisional external band; discriminants are the Linux x86-64/AArch64 signal numbers) additionally carries the process-control signals below. Synthetic kinds `StackOverflow = 256` and `GpuDeviceLost = 512` are Vetra-only.

```vetra
$enum: SignalControlKind : uint16 {                                  # extra POSIX signals handled through signal_stream (not fault signals)
    Hangup = 1, Quit = 3, User1 = 10, User2 = 12, Alarm = 14, ChildExited = 17, Continue = 18, TerminalStop = 20, WindowChange = 28
}
```

- **Cannot be handled**: `SIGKILL` (9) and `SIGSTOP` (19): registration returns `ERR_ERRORS_SIGNAL_RESERVED`.
- **Windows**: `SIGINT`/`SIGTERM`/`SIGBREAK` map to console control events (`CTRL_C_EVENT`, `CTRL_BREAK_EVENT`, `CTRL_CLOSE_EVENT`); `SIGSEGV`/`SIGFPE`/`SIGILL` map to SEH (`STATUS_ACCESS_VIOLATION`, ...). POSIX signals without a Win32 analogue return `ERR_ERRORS_SIGNAL_UNSUPPORTED`.
- **Async-signal-safe rule**: inside a signal/trap *top half* only the following are permitted: atomic loads/stores, `write(2)` to a pre-opened pipe/eventfd, `signal_stream` enqueue, `SpscRing::push`, `_exit`. Allocation, locks, `$await`, logging, `Backtrace::capture` with symbolication and any `$std` call not marked `COMPUTE`+`@async_signal_safe` are rejected at compile time inside `@signal_top_half` functions (`ERR_ERRORS_NOT_ASYNC_SIGNAL_SAFE` in `$dev` runtime checks).

## 7.2 Signals as Events: `signal_stream` and `install_fault_handler`

> **PENDING CONVENTION (R2-C1-06)**: Hyper-Async programs must not run application code inside asynchronous signal handlers. C `signal`/`sigaction`, C++ `std::signal`, Java `sun.misc.Signal`/shutdown hooks, Python `signal.signal`, Rust `signal-hook`/`tokio::signal` all expose handler registration. Proposed Vetra form: the runtime owns the OS handler (a minimal top half that sets a bit in a `sig_atomic` mask and wakes the `$tc`), and user code receives signals as a stream consumed by a normal `$routine`.

```vetra
$fn:"signal_stream"(SignalKind kind) -> Result[Receiver[SignalKind], ErrorsLibError];     # coalescing stream: a burst of identical signals yields one event (POSIX semantics for standard signals)
$fn:"signal_set"(&[SignalKind] kinds) -> Result[Receiver[SignalKind], ErrorsLibError];
$fn:"raise_signal"(SignalKind kind) -> Result[$void, ErrorsLibError];                     # raise(3)
$fn:"block_signals"(&[SignalKind] kinds) -> SignalMaskGuard;                               # pthread_sigmask scope guard
$fn:"install_fault_handler"(i32 fd) -> Result[$void, ErrorsLibError];                      # Python faulthandler: on SIGSEGV/SIGFPE/SIGABRT/SIGBUS/SIGILL dump all routine backtraces to fd, then abort
$fn:"ignore_signal"(SignalKind kind) -> Result[$void, ErrorsLibError];                     # SIG_IGN (SIGPIPE is ignored by default)
$fn:"restore_default_signal"(SignalKind kind) -> Result[$void, ErrorsLibError];            # SIG_DFL
```

- `signal_stream` is `COMPUTE` to create and `ASYNC` to consume (`await rx.recv()`); the top half is the only `SYNC-GATE`: it does an atomic OR into the pending mask and writes one byte to the runtime's wake pipe (or `signalfd`/`eventfd` on Linux, `kqueue EVFILT_SIGNAL` on BSD/macOS).
- Fault signals (`SIGSEGV`, `SIGBUS`, `SIGFPE`, `SIGILL`) are *synchronous traps*: they are never delivered as stream events; they go through `run_in_trap_guard` / the `$panic` path (Section 7 table) because the faulting instruction must be handled on the faulting stack.
- `SA_RESTART` semantics are irrelevant: blocking syscalls are not issued on routine stacks (the runtime uses non-blocking/async I/O), so `EINTR` appears only at FFI edges, where the shim retries transparently.
- Cooperative shutdown idiom: `SIGINT`/`SIGTERM` stream -> `CancelSource::cancel()` -> structured teardown with `$defer`.

```vetra
$async $fn:"run_until_shutdown"(CancelSource cancel) -> Result[$void, AnyError] {
    $var: Receiver[SignalKind] term <- signal_set(&[SignalKind::Interrupt, SignalKind::Terminate]).map_err(AnyError::new)?;
    $var: SignalKind got <- await term.recv(Option::None, Option::None).map_err(AnyError::new)?;
    $std::io::eprintln("shutdown requested by signal {got as u16}");
    cancel.cancel();
    $ret Ok($void);
}
```

---

# 8. CONCURRENCY, MULTI-SCALE ROUTINES, PIPELINES & RESILIENCE PATTERNS (`$std::errors::resilience`)

Large-scale systems running thousands of `$routine`, `$micro_routine`, and `$nano_routine` tasks require structured fault containment, backoff retries, circuit breaking, and speculative pipeline rollback.

## 8.1 Concurrency, Channels & Speculative `$rob` Fault Isolation

- **Channel Faults (`ChannelError`)**: `Closed`, `Full`, `Empty`, `Disconnected`, `Poisoned(PanicPayload)`.
- **Speculative `$rob` Exception Squashing**: In `$pipelining: parallel` superscalar pipelines, exceptions raised during speculative execution never crash sibling lanes; the fault bit travels in the `$rob` slot and executes `$flush(stages: ["IF", "ID", "EX", "MEM"], rob: &active_rob)` only upon in-order head retirement.
- **`$worker_pool` Supervision**: Failed child routines route failure records to `$tc.dead_letter_ch` (`DeadLetterEnvelope`) and obey configured restart policies:

```vetra
$enum: SupervisionPolicy : uint8 {
    OneForOne = 0,   # Restart only failed child routine
    OneForAll = 1,   # Restart entire sibling group
    RestForOne = 2,  # Restart failed routine + downstream dependents
    Escalate   = 3   # Propagate fault to parent supervisor
}

@error_band("E13200..E13219")
$enum: ChannelError : uint16 {
    Closed       = 13201,
    Full         = 13202,
    Empty        = 13203,
    Disconnected = 13204,
    Poisoned     = 13205
}

$struct: DeadLetterEnvelope {
    $field: uint64 task_id;
    $field: AnyError fault;
    $field: uint32 attempt_count;
    $field: uint64 failed_timestamp_ns;
}
```

## 8.2 Retry Backoff, Jitter, Circuit Breaker & Bulkhead Primitives

```vetra
$enum: BackoffKind : uint8 {
    FixedDelay         = 0,
    LinearBackoff      = 1,
    ExponentialBackoff = 2
}

$enum: JitterKind : uint8 {
    NoJitter           = 0,
    FullJitter         = 1,
    EqualJitter        = 2,
    DecorrelatedJitter = 3
}

$struct: RetryPolicy {
    $field: uint32 max_attempts;
    $field: uint64 base_delay_ms;
    $field: uint64 max_delay_ms;
    $field: BackoffKind backoff;
    $field: JitterKind jitter;

    $fn:"execute"[T, E: Error, F](&self, F op) -> Result[T, E];
}

$struct: CircuitBreakerConfig {
    $field: uint32 failure_threshold;
    $field: uint32 half_open_success_threshold;
    $field: uint64 open_cooldown_ms;
}

$struct: CircuitBreaker {
    $field: CircuitBreakerConfig cfg;
    $field: atomic uint32 consecutive_failures;
    $field: atomic uint32 half_open_successes;
    $field: atomic uint64 opened_at_ns;

    $fn:"new"(CircuitBreakerConfig cfg) -> CircuitBreaker;
    $fn:"call"[T, E: Error, F](&mut self, F op) -> Result[T, AnyError];
    $fn:"trip_open"(&mut self) -> void;
    $fn:"reset"(&mut self) -> void;
}

$struct: BulkheadGuard {
    $field: uint32 max_concurrent;
    $fn:"acquire"(&self, uint64 timeout_ms) -> Result[BulkheadPermit, TimeoutError];
}
```

## 8.3 Resilience Library: Retry, Backoff Maths, Circuit Breaker, Bulkhead, Rate Limiter, Hedge, Fallback, Supervisor

The resilience types return typed `ResilienceError` conditions wrapped in `AnyError` (downcast with `downcast_ref[ResilienceError]`); slot `E14140..E14159` (registry request `R2-C1-01`):

```vetra
@error_band("E14140..E14159")
$enum: ResilienceError : uint16 {
    ERR_RESILIENCE_CIRCUIT_OPEN     = 14140,
    ERR_RESILIENCE_BULKHEAD_FULL    = 14141,
    ERR_RESILIENCE_RETRY_EXHAUSTED  = 14142,
    ERR_RESILIENCE_TIMEOUT          = 14143,
    ERR_RESILIENCE_RATE_LIMITED     = 14144,
    ERR_RESILIENCE_SHUTTING_DOWN    = 14145,
    ERR_RESILIENCE_HEDGE_ALL_FAILED = 14146,
    ERR_RESILIENCE_CANCELLED        = 14147,
    ERR_RESILIENCE_FALLBACK_FAILED  = 14148,
    ERR_RESILIENCE_BUDGET_EXCEEDED  = 14149     # retry budget (retries / requests) exceeded
}
```

**Backoff and jitter formulas** (attempt index `n` starts at `0` for the first retry, `cap = max_delay_ms`, `base = base_delay_ms`):

| `BackoffKind` | Raw delay `d(n)` |
| :--- | :--- |
| `FixedDelay` | `base` |
| `LinearBackoff` | `base * (n + 1)` |
| `ExponentialBackoff` | `base * 2^n` (computed with saturating shifts) |

| `JitterKind` | Applied delay (`d = min(cap, raw)`) |
| :--- | :--- |
| `NoJitter` | `d` |
| `FullJitter` | `uniform(0, d)` (AWS Architecture Blog "Exponential Backoff and Jitter") |
| `EqualJitter` | `d/2 + uniform(0, d/2)` |
| `DecorrelatedJitter` | `min(cap, uniform(base, prev_sleep * 3))` |

```vetra
$impl: RetryPolicy {
    $fn:"execute"[T, F](&self, F op, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[T, AnyError]];
    # ASYNC. Retries only while the error's `is_transient()` is true (or `retry_if` says so), up to max_attempts, sleeping per the table above with `$std::time::sleep`
    # (never blocking a thread). Exhaustion returns ERR_RESILIENCE_RETRY_EXHAUSTED with the last error as `source()`. Non-transient errors return immediately and unchanged.
    $fn:"with_retry_if"[P](self, P pred) -> RetryPolicy;
    $fn:"with_budget"(self, RetryBudget b) -> RetryPolicy;
    $fn:"delay_for"(&self, u32 attempt, u64 prev_sleep_ms) -> Duration;     # pure; used by tests and the $@ Retry decorator
}

$struct: RetryBudget {                                  # token bucket limiting retry amplification (Finagle/gRPC retry budget)
    $field: f32 ratio;                                  # permitted retries per original request, e.g. 0.2
    $field: u32 min_per_sec;                            # floor so cold services can retry
}
```

- **Circuit breaker**: closed -> open when `consecutive_failures >= failure_threshold` (or the failure rate in a sliding window of `window_size` calls exceeds `failure_rate`); open fails fast with `ERR_RESILIENCE_CIRCUIT_OPEN` until `open_cooldown_ms`; half-open admits at most `half_open_permits` probes, closing after `half_open_success_threshold` successes and re-opening on the first probe failure. All transitions are single atomic CAS on the packed state word `{state:2, counters:30, opened_at:32}`; `call` is `ASYNC` only because it awaits the wrapped operation.
- **Bulkhead**:

```vetra
$impl: BulkheadGuard {
    $fn:"new"(u32 max_concurrent, u32 max_queue) -> BulkheadGuard;
    $fn:"acquire"(&self, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[BulkheadPermit, AnyError]];   # ASYNC; ERR_RESILIENCE_BULKHEAD_FULL when the wait queue is also full
    $fn:"try_acquire"(&self) -> Option[BulkheadPermit];     # COMPUTE
    $fn:"available"(&self) -> u32;
}
$impl: BulkheadPermit { $fn:"drop"(&mut self) -> $void; }   # RAII: releases the slot, wakes the next waiter FIFO

$struct: RateLimiter {                                      # GCRA / token bucket
    $field: u64 rate_per_sec;
    $field: u64 burst;
    $fn:"new"(u64 rate_per_sec, u64 burst) -> RateLimiter;
    $fn:"try_acquire"(&self, u64 permits) -> Result[$void, Duration];                       # Err(wait) says when to retry; COMPUTE, lock-free (one CAS on the theoretical arrival time)
    $fn:"acquire"(&self, u64 permits, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, AnyError]];   # ASYNC: sleeps exactly the missing time
}

$struct: Hedge {                                            # tail-latency hedged request (Dean & Barroso, "The Tail at Scale")
    $field: Duration delay;                                 # start the 2nd attempt after this long without a result (typically p95)
    $field: u32 max_extra;                                  # extra concurrent attempts
    $fn:"run"[T, F](&self, F op, Option[CancelToken] cancel <- Option::None) -> $handle[Result[T, AnyError]];   # first success wins, others are cancelled; all failed -> ERR_RESILIENCE_HEDGE_ALL_FAILED (ErrorGroup source)
}

$fn:"with_fallback"[T, F, G](F primary, G fallback) -> $handle[Result[T, AnyError]];       # runs fallback on Err; both failing -> ERR_RESILIENCE_FALLBACK_FAILED with an ErrorGroup
```

- **Supervisor** (language contract Section 6.4; names/keys are `PENDING R2-A3-18`):

```vetra
$struct: SupervisorSpec {
    $field: SupervisionPolicy strategy;
    $field: u32 max_restarts <- 5u;                          # default 5 per period
    $field: Duration period <- Duration::from_secs(10u);     # default 10 s
    $field: bool use_dlq <- true;
}
$fn:"supervise"[F](SupervisorSpec spec, F child_factory) -> $handle[Result[$void, AnyError]];   # ASYNC; exceeding max_restarts within period escalates to the parent; at the root the process ends with exit 101
```

## 8.4 Errors Across `$handle[T]` and `JoinError`

> **PENDING CONVENTION (R2-A3-19)**: `JoinError`, `h.cancel()`, `timeout`, and `$shared_handle` are proposed names for the handle-lifecycle surface (language contract Section 6.3).

```vetra
@error_band("E14160..E14179")
$enum: JoinError {
    Panicked(PanicPayload),
    Cancelled,
    TimedOut
}

$impl: Error for JoinError {
    $fn:"message"(&self) -> String;
    $fn:"is_transient"(&self) -> bool { $ret matches(self, JoinError::TimedOut); }
}

$fn:"join_all"[T, E](Vec[$handle[Result[T, E]]] hs) -> $handle[Vec[Result[T, E]]];          # ASYNC fan-in; completion order irrelevant, results in input order
$fn:"select_any"[T](Vec[$handle[T]] hs) -> $handle[(usize, T)];                             # first completion wins; losers are cancelled
```

- A panicking `$async $fn` yields `Err(JoinError::Panicked(payload))` to its awaiter; siblings continue (language contract Section 6.1). `JoinError` implements `Error`; `into_panic()` rethrows with `resume_unwind`. Use `collect_all` on the result vector to turn many failures into one `ErrorGroup` (Section 2.4).
- A dropped `$handle` holding an `Err` is reported once as an `unawaited_error` run-time warning (Section 9.3).

---

# 9. DECLARATIVE ERROR-HANDLING DECORATORS & TESTING (`$std::errors::decorators`)

Built natively via `$std::decorators` flat hooks (`$on_error`, `$finally`, `$around`) so repetitive retry, catch, circuit-breaker, and context enrichment logic attaches cleanly with `$@`:

| Decorator                   | Signature / Parameters                                   | Compile-Time Transformation                                                |
| :-------------------------- | :------------------------------------------------------- | :------------------------------------------------------------------------- |
| **`$@ NoThrow`**            | `$@ NoThrow`                                             | Asserts `$noexcept` on function; compiler rejects uncovered throwing calls |
| **`$@ Catch(handler)`**     | `$@ Catch(on_io_err)`                                    | Wraps body in `$on_error` handler converting/logging caught failures       |
| **`$@ Recover(fallback)`**  | `$@ Recover(default_val)`                                | Traps panics & exceptions inside `$recover` and returns fallback value     |
| **`$@ Retry(policy)`**      | `$@ Retry(max_attempts: 3, backoff: ExponentialBackoff)` | Wraps `$around` loop retrying transient `Error::is_transient()` failures   |
| **`$@ CircuitBreaker(cb)`** | `$@ CircuitBreaker(&payment_cb)`                         | Gates invocations through lock-free `CircuitBreaker::call`                 |
| **`$@ Timeout(ms)`**        | `$@ Timeout(2500)`                                       | Enforces deadline and raises `TimeoutError` if exceeded                    |
| **`$@ MapError(fn)`**       | `$@ MapError(to_api_error)`                              | Maps returned `Err(e)` via `$after` transform                              |
| **`$@ Context(msg)`**       | `$@ Context("loading shard manifest")`                   | Automatically attaches lazy `WithContext` location frame on `Err`          |
| **`$@ PanicToResult`**      | `$@ PanicToResult`                                       | Wraps body in `catch_unwind` converting `$panic` into `Err(PanicPayload)`  |

```vetra
# Custom @Retry decorator definition using flat $dec hooks
$dec: Retry($max_attempts: uint32 = 3, $base_ms: uint64 = 50) {
    $around: {
        uint32 attempt = 0;
        while (true) {
            $try {
                $ret $proceed();
            } $catch (Exception e) {
                attempt += 1;
                if (attempt >= $max_attempts) { $rethrow; }
                sleep_ms($base_ms << attempt);
            }
        }
    }
}

# Testing & Fault Injection Harness
$fn:"assert_ok"[T, E](Result[T, E] res) -> T;
$fn:"assert_err"[T, E](Result[T, E] res) -> E;
$fn:"assert_throws"[Ex, F](F block) -> Ex;
$fn:"assert_panics"[F](F block) -> PanicPayload;

$struct: FaultInjector {
    $fn:"arm_once"(str fault_site, AnyError err) -> void;
    $fn:"check_site"(str fault_site) -> Result[void, AnyError];
    $fn:"disarm_all"() -> void;
}
```

## 9.1 Additional Resilience Decorators and Composition Order

| Decorator | Signature / Parameters | Compile-Time Transformation |
| :-- | :-- | :-- |
| **`$@ Fallback(fn)`** | `$@ Fallback(default_profile)` | wraps the call with `with_fallback`; `fn` must have the same signature |
| **`$@ RateLimit(limiter)`** | `$@ RateLimit(&api_limiter)` | `await limiter.acquire(1)` before the body (`ERR_RESILIENCE_RATE_LIMITED` on deadline) |
| **`$@ Bulkhead(guard)`** | `$@ Bulkhead(&db_pool_guard)` | acquires a permit for the duration of the call (RAII) |
| **`$@ Hedge(delay_ms)`** | `$@ Hedge(80)` | runs `Hedge::run` (idempotent operations only; lint `L_HEDGE_NON_IDEMPOTENT`) |
| **`$@ Idempotent`** | marker | asserts retry/hedge safety; required by `$@ Retry`/`$@ Hedge` on functions with side effects |

- **Composition order** (outermost first, as written top to bottom): `$@ Timeout` > `$@ Retry` > `$@ CircuitBreaker` > `$@ Bulkhead` > `$@ RateLimit` > body. The compiler warns (`L_DECORATOR_ORDER`) when `Retry` is placed *inside* `CircuitBreaker` (retries would count as separate failures) or `Timeout` inside `Retry` (each attempt gets the full timeout).
- Decorator state shared across calls (the breaker, the limiter) is `Shared` and atomic; decorators add no synchronous gate.
- The `$dec: Retry` example below is **illustrative**: production code uses `RetryPolicy::execute`, which sleeps with `$std::time::sleep` (ASYNC) and honours `Deadline`/`CancelToken`.

## 9.2 Test Doubles and Fault Injection Details

```vetra
$impl: FaultInjector {
    $fn:"arm_after"(&self, str fault_site, u32 calls, AnyError err) -> $void;          # fail on the Nth call
    $fn:"arm_probability"(&self, str fault_site, f64 p, u64 seed, AnyError err) -> $void;   # deterministic with the seed
    $fn:"hits"(&self, str fault_site) -> u64;
}
$fn:"assert_err_kind"[T, E: Error](Result[T, E] res, i32 expected_code) -> $void;       # compares registry codes, not messages
$fn:"assert_transient"[T, E: Error](Result[T, E] res) -> $void;
```

- Fault sites are `$comptime` strings compiled in only with the build feature `fault-injection` (`ERR_ERRORS_FAULT_INJECTION_OFF` otherwise); the check `check_site` is one relaxed atomic load when disarmed.
- Tests use `MockClock` ([`std-time-library.md`](std-time-library.md)) so backoff sleeps complete instantly and deterministically.

## 9.3 Run-Time Warnings (`DiagnosticSeverity::Warn`)

> **PENDING CONVENTION (R2-A3-17)**: the filter layer for run-time warnings is proposed in the language contract (Section 3.9).

```vetra
$enum: WarningCategory : uint8 { Deprecation = 0, Resource = 1, Runtime = 2, User = 3, Future = 4, Numerical = 5, UnawaitedError = 6 }

$fn:"warn"(WarningCategory cat, String message, SourceLocation loc <- SourceLocation::current()) -> $void;      # ASYNC enqueue: never blocks the producer
$fn:"set_warning_filter"(WarningAction action, Option[WarningCategory] cat, Option[str] message_regex) -> $void;  # priority-ordered list, prepended
$fn:"catch_warnings"[R, F](F body) -> (R, Vec[DiagnosticReport]);                                              # collects instead of printing; restores filters on scope exit (also on panic)
$enum: WarningAction : uint8 { Default = 0, Always = 1, Once = 2, Module = 3, Ignore = 4, Error = 5 }
```

- `Default` prints once per `(code, SourceLocation)` (lock-free hash set in `$tier2_dram`); `Error` promotes a warning to `Err`/`$panic`; CLI `--rt-warn <action>[:<category>]` and `VETRA_WARN` configure filters. A full per-routine ring drops the oldest entry and increments `warnings_dropped`.

---

# 10. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 10.1 Error Propagation & Two-Phase Unwind FSM (`error_propagation_and_unwind_fsm`)

```vetra
$struct: $state_err_normal_exec     { $id: 0; $name: "ERR_ZERO_COST_NORMAL"; }
$struct: $state_err_raised          { $id: 1; $name: "ERR_RAISED_OR_PANICKED"; $code_val: i32; }
$struct: $state_err_phase1_search   { $id: 2; $name: "ERR_PHASE1_CFI_SEARCH"; $frames_scanned: uint32; }
$struct: $state_err_phase2_cleanup  { $id: 3; $name: "ERR_PHASE2_DROP_AND_DEFER"; $frames_cleaned: uint32; }
$struct: $state_err_caught_handled  { $id: 4; $name: "ERR_CAUGHT_AND_RECOVERED"; }
$struct: $state_err_abort_terminate { $id: 5; $name: "ERR_UNHANDLED_ABORT"; }

$stmac: ($name <- "error_propagation_and_unwind_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_err_normal_exec;

    $transition: ($from <- &$state_err_normal_exec, $to <- &$state_err_raised, $guard <- (fault_emitted == true)) {
        $current_state <- &$state_err_raised;
    }
    $transition: ($from <- &$state_err_raised, $to <- &$state_err_phase1_search, $guard <- (panic_strategy_is_unwind == true)) {
        $current_state <- &$state_err_phase1_search;
    }
    $transition: ($from <- &$state_err_raised, $to <- &$state_err_abort_terminate, $guard <- (panic_strategy_is_abort == true)) {
        $current_state <- &$state_err_abort_terminate;
    }
    $transition: ($from <- &$state_err_phase1_search, $to <- &$state_err_phase2_cleanup, $guard <- (landing_pad_found == true)) {
        $current_state <- &$state_err_phase2_cleanup;
    }
    $transition: ($from <- &$state_err_phase1_search, $to <- &$state_err_abort_terminate, $guard <- (landing_pad_found == false)) {
        $current_state <- &$state_err_abort_terminate;
    }
    $transition: ($from <- &$state_err_phase2_cleanup, $to <- &$state_err_caught_handled, $guard <- (all_defers_and_drops_complete == true)) {
        $current_state <- &$state_err_caught_handled;
    }
}
```

## 10.2 Circuit Breaker Resilience FSM (`circuit_breaker_fault_fsm`)

```vetra
$struct: $state_cb_closed    { $id: 0; $name: "CB_CLOSED_HEALTHY"; $failure_cnt: uint32; }
$struct: $state_cb_open      { $id: 1; $name: "CB_OPEN_FAST_FAIL"; $cooldown_until_ns: uint64; }
$struct: $state_cb_half_open { $id: 2; $name: "CB_HALF_OPEN_PROBE"; $probe_successes: uint32; }

$stmac: ($name <- "circuit_breaker_fault_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cb_closed;

    $transition: ($from <- &$state_cb_closed, $to <- &$state_cb_open, $guard <- (consecutive_failures >= threshold)) {
        $current_state <- &$state_cb_open;
    }
    $transition: ($from <- &$state_cb_open, $to <- &$state_cb_half_open, $guard <- (now_ns >= cooldown_until_ns)) {
        $current_state <- &$state_cb_half_open;
    }
    $transition: ($from <- &$state_cb_half_open, $to <- &$state_cb_closed, $guard <- (probe_successes >= required_probes)) {
        $current_state <- &$state_cb_closed;
    }
    $transition: ($from <- &$state_cb_half_open, $to <- &$state_cb_open, $guard <- (probe_failed == true)) {
        $current_state <- &$state_cb_open;
    }
}
```

## 10.3 Worker Pool Supervisor Recovery FSM (`supervisor_worker_recovery_fsm`)

```vetra
$struct: $state_sup_healthy   { $id: 0; $name: "SUP_WORKER_HEALTHY"; }
$struct: $state_sup_trapped   { $id: 1; $name: "SUP_PANIC_TRAPPED"; $worker_id: uint64; }
$struct: $state_sup_dlq_routed { $id: 2; $name: "SUP_DLQ_ENQUEUED"; }
$struct: $state_sup_restarted { $id: 3; $name: "SUP_WORKER_RESPAWNED"; }
$struct: $state_sup_escalated { $id: 4; $name: "SUP_ESCALATED_SHUTDOWN"; }

$stmac: ($name <- "supervisor_worker_recovery_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_sup_healthy;

    $transition: ($from <- &$state_sup_healthy, $to <- &$state_sup_trapped, $guard <- (child_panicked == true)) {
        $current_state <- &$state_sup_trapped;
    }
    $transition: ($from <- &$state_sup_trapped, $to <- &$state_sup_dlq_routed, $guard <- (dlq_available == true)) {
        $current_state <- &$state_sup_dlq_routed;
    }
    $transition: ($from <- &$state_sup_dlq_routed, $to <- &$state_sup_restarted, $guard <- (restarts_within_budget == true)) {
        $current_state <- &$state_sup_restarted;
    }
    $transition: ($from <- &$state_sup_dlq_routed, $to <- &$state_sup_escalated, $guard <- (restarts_within_budget == false)) {
        $current_state <- &$state_sup_escalated;
    }
    $transition: ($from <- &$state_sup_restarted, $to <- &$state_sup_healthy, $guard <- (worker_ready == true)) {
        $current_state <- &$state_sup_healthy;
    }
}
```

## 10.4 Retry Policy FSM (`retry_policy_fsm`)

```vetra
$struct: $state_retry_attempting { $id: 0; $name: "RETRY_ATTEMPTING"; $attempt: uint32; }
$struct: $state_retry_backoff    { $id: 1; $name: "RETRY_BACKOFF_SLEEP"; $delay_ms: uint64; }
$struct: $state_retry_succeeded  { $id: 2; $name: "RETRY_SUCCEEDED"; }
$struct: $state_retry_exhausted  { $id: 3; $name: "RETRY_EXHAUSTED"; }
$struct: $state_retry_aborted    { $id: 4; $name: "RETRY_ABORTED_NON_TRANSIENT_OR_CANCELLED"; }

$stmac: ($name <- "retry_policy_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_retry_attempting;

    $transition: ($from <- &$state_retry_attempting, $to <- &$state_retry_succeeded, $guard <- (op_returned_ok == true)) {
        $current_state <- &$state_retry_succeeded;
    }
    $transition: ($from <- &$state_retry_attempting, $to <- &$state_retry_backoff, $guard <- (op_failed_transient == true && attempts_left > 0 && budget_ok == true)) {
        $current_state <- &$state_retry_backoff;
    }
    $transition: ($from <- &$state_retry_backoff, $to <- &$state_retry_attempting, $guard <- (sleep_elapsed == true)) {
        $current_state <- &$state_retry_attempting;
    }
    $transition: ($from <- &$state_retry_attempting, $to <- &$state_retry_exhausted, $guard <- (op_failed_transient == true && (attempts_left == 0 || budget_ok == false))) {
        $current_state <- &$state_retry_exhausted;
    }
    $transition: ($from <- &$state_retry_attempting, $to <- &$state_retry_aborted, $guard <- (op_failed_permanent == true || cancelled == true)) {
        $current_state <- &$state_retry_aborted;
    }
    $transition: ($from <- &$state_retry_backoff, $to <- &$state_retry_aborted, $guard <- (cancelled == true || deadline_expired == true)) {
        $current_state <- &$state_retry_aborted;
    }
}
```

---

# 11. COMPLETE EXPORT DECLARATIONS (`$export`)

Exports every type, exception class, trait, enum, function, `$@` decorator, custom-builder primitive (Section 12), and `$stmac` driver under `$std::errors`:

```vetra
$export: {
    $enum:   { DiagnosticSeverity, BacktraceStatus, Infallible, Option, Result, Expected, Errc, VmemErrc, ScopeExitTrigger, SignalKind, SignalControlKind, SupervisionPolicy, ChannelError, BackoffKind, JitterKind, ErrorsLibError, ResilienceError, JoinError, TryLockFailure, WarningCategory, WarningAction },
    $trait:  { Error, FromError, Termination, IsErrorCodeEnum },
    $struct: { SourceLocation, SourceSpan, SymbolInfo, StackFrame, Backtrace, FixItSuggestion, DiagnosticReport, AnyError, ErrorChain, WithContext, ErrorGroup, Unexpected, ExceptionPtr, ErrorCode, ErrorCondition, ScopeGuard, PanicPayload, PanicInfo, AssertUnwindSafe, PoisonError, ExitCode, DeadLetterEnvelope, RetryPolicy, RetryBudget, CircuitBreakerConfig, CircuitBreaker, BulkheadGuard, BulkheadPermit, RateLimiter, Hedge, SupervisorSpec, CustomErrorBuilder, FaultInjector, ShardQueryError, PaymentDeclinedError, NonParametricContainerError, PplStaticViolationError, GradientPathCutError, PplMlDlCollisionError, UnfrozenMlInPplError, GradientOverflowNanError, SyntheticGradDivergenceError, UnsupportedAlgorithm, InvalidTag, InvalidSignature, InvalidToken, InvalidKey, InvalidUnwrap, AlreadyFinalized, AlreadyUpdated, NotYetFinalized, X509VerificationError, InternalError, SSLError, SSLZeroReturnError, SSLWantReadError, SSLWantWriteError, SSLSyscallError, SSLEOFError, SSLCertVerificationError, CertificateError, OpenSslError, WantX509LookupError, X509StoreContextError, ExtensionNotFound, AttributeNotFound, DuplicateExtension, UnsupportedGeneralNameType, RequestException, HttpStatusError, TooManyRedirects, CurlFingerprintError, WebDriverException, TimeoutException, NoSuchElementException, StaleElementReferenceException, PlaywrightError, PlaywrightTimeoutError, DropItem, IgnoreRequest, CrawlError, SocketTimeoutError, ScapyInterfaceError, SSHException, AuthenticationException, NetmikoTimeoutException, NapalmMergeConfigException, NetconfRpcError, DbWarning, DbError, DbInterfaceError, DbDatabaseError, DbDataError, DbOperationalError, DbIntegrityError, DbInternalError, DbProgrammingError, DbNotSupportedError, StaleDataError, NoResultFound, MultipleResultsFound, ObjectDeletedError, PyMongoError, BulkWriteError, DuplicateKeyError, RedisError, WatchError, RedisLockError, CassandraNoHostAvailable, Neo4jError, GraphError, NetworkXNoPath, NetworkXUnfeasible, NetworkXNoCycle, NodeNotFound, EdgeNotFound, AmbiguousSolution, CycleDetectedError, NegativeCycleError, TreeBalanceViolation, HeapUnderflowError, DisjointSetOutOfBounds, MerkleProofVerificationError, NonPlanarGraphError, GraphFormatParseError, TreeSerializationError, InvalidVectorError, VectorCollisionError, PrivilegeViolationError, IrqMaskTimeoutError, DoubleFaultTrap, SpuriousInterruptError, InterruptStormError, NonMaskableFault, IsrReentrancyViolation, IsrHeapAllocForbidden, ControllerNotInitialized, InterruptStackOverflow, InterruptHandlerPanic, SoftIrqQueueFull, NestedExceptionTrap, EoiSequenceError, AffinityInvalidError, HardwareIrqFault, StaleAddrRefError, IllegalRelocatedAccessError, AddrTransMissError, CompactionOomExhaustedError, ElasticRouteSaturatedError, ForbiddenVetraGotAccessError, ForbiddenPhysicalAddressError, GotEpochExpiredError, CatastrophicVmemFallbackError, HostSingletonCollisionError, ClonePoolExhaustedOrFaultError, HardwareEccUncorrectableError, CatastrophicShutdownCheckpointError, CheckpointRestoreCorruptOrIncompatibleError, FrozenSlabWriteFault, AllocatedSpaceViolationError, CheckpointQuotaExceededError, $state_err_normal_exec, $state_err_raised, $state_err_phase1_search, $state_err_phase2_cleanup, $state_err_caught_handled, $state_err_abort_terminate, $state_cb_closed, $state_cb_open, $state_cb_half_open, $state_sup_healthy, $state_sup_trapped, $state_sup_dlq_routed, $state_sup_restarted, $state_sup_escalated, $state_retry_attempting, $state_retry_backoff, $state_retry_succeeded, $state_retry_exhausted, $state_retry_aborted },
    $obj:    { Exception, LedgerCommitException, QuorumLostException, BadException, NestedException, LogicError, InvalidArgument, DomainError, LengthError, OutOfRange, RuntimeError, RangeError, OverflowError, UnderflowError, SystemError, IoFailure, FilesystemError, FutureError, FormatError, RegexError, FlowchartParseError, ArithmeticError, TimeoutError, CancelledError, BadAlloc, BadArrayNewLength, BadCast, BadTypeId, BadOptionalAccess, BadVariantAccess, BadAnyCast, BadFunctionCall, BadWeakPtr, IllegalState, UnsupportedOperation, NotImplemented, KeyNotFound, ConcurrentModification, ParseError, DecodeError, EncodeError, AssertionFailure, LinkError, ExecutionError, InterruptedError, ConnectionError, StackOverflowFault, OutOfMemoryFault, ErrorCategory, HardwareFault, CustomErrorCategory },
    $fn:     { try_collect, collect_all, partition_results, sequence, traverse, ensure, bail_msg, walk_stack, current_stack_depth, nested_exceptions, exception_to_any_error, any_error_to_exception, current_exception, rethrow_exception, make_exception_ptr, throw_with_nested, rethrow_if_nested, uncaught_exceptions, set_terminate, get_terminate, terminate, generic_category, system_category, iostream_category, future_category, vmem_category, net_category, make_error_code, make_error_condition, last_os_error, from_errno, from_win32_error, from_ntstatus, set_panic_hook, take_panic_hook, catch_unwind, panic_with, resume_unwind, panicking, panic_count, abort, exit_process, quick_exit_process, at_exit, run_in_trap_guard, install_alt_stack, signal_stream, signal_set, raise_signal, block_signals, install_fault_handler, ignore_signal, restore_default_signal, supervise, with_fallback, join_all, select_any, warn, set_warning_filter, catch_warnings, assert_ok, assert_err, assert_throws, assert_panics, assert_err_kind, assert_transient },
    $dec:    { NoThrow, Catch, Recover, Retry, CircuitBreaker, Timeout, MapError, Context, PanicToResult, Fallback, RateLimit, Bulkhead, Hedge, Idempotent, DeriveError, ErrorCodePrefix },
    $stmac:  { error_propagation_and_unwind_fsm, circuit_breaker_fault_fsm, supervisor_worker_recovery_fsm, retry_policy_fsm }
}
```

---

# 12. BUILDING CUSTOM ERRORS & EXCEPTIONS (`$std::errors::custom`)

Production libraries and applications construct domain-specific errors and exceptions using five composable idioms plus builder utilities (`CustomErrorBuilder`, `CustomErrorCategory`, `$@ DeriveError`), all integrating automatically with `?`, `AnyError`, `$try`/`$catch`, and structured diagnostics.

## 12.1 Custom Domain Error Enum + `$trait: FromError` (`?` Auto-Lifting)

Ideal for libraries exposing fixed algebraic error sets with zero heap allocation and automatic `?` conversion from lower-level IO or storage errors:

```vetra
@error_band("E60080..E60099")
$enum: AuthError : uint16 {
    InvalidCredentials = 60080,
    TokenExpired       = 60081,
    RateLimited        = 60082,
    BackingStoreDown   = 60083
}

$impl: Error for AuthError {
    $fn:"code"(&self) -> i32 { $ret (*self) as i32; }
    $fn:"message"(&self) -> String {
        match (self) {
            case AuthError::InvalidCredentials: $ret String::from("Invalid credentials provided");
            case AuthError::TokenExpired:       $ret String::from("Session token has expired");
            case AuthError::RateLimited:        $ret String::from("Authentication rate limit exceeded");
            case AuthError::BackingStoreDown:   $ret String::from("Identity backing store unreachable");
        }
    }
    $fn:"is_transient"(&self) -> bool {
        $ret (*self == AuthError::RateLimited) || (*self == AuthError::BackingStoreDown);
    }
}

# Automatic `?` conversion from low-level ErrorCode -> AuthError
$impl: FromError[ErrorCode] for AuthError {
    $fn:"from_err"(ErrorCode ec) -> AuthError {
        if (ec.value() == (Errc::TimedOut as i32)) { $ret AuthError::BackingStoreDown; }
        $ret AuthError::InvalidCredentials;
    }
}
```

## 12.2 Rich Payload Struct Errors & Causal Wrapping (`CustomErrorBuilder`)

When callers need structured fields (`user_id`, `shard_id`, `retry_after_ms`) AND a preserved underlying `source` chain:

```vetra
$struct: CustomErrorBuilder {
    $fn:"new"(str err_id, String msg) -> CustomErrorBuilder;
    $fn:"with_code"(self, i32 code) -> CustomErrorBuilder;
    $fn:"with_cause"[E: Error](self, E inner) -> CustomErrorBuilder;
    $fn:"with_transient"(self, bool retryable) -> CustomErrorBuilder;
    $fn:"build"(self) -> AnyError;
}

$struct: ShardQueryError {
    $field: uint32 shard_id;
    $field: String query_name;
    $field: Option[AnyError] cause;
    $field: SourceLocation site;
}

$impl: Error for ShardQueryError {
    $fn:"code"(&self) -> i32 { $ret 60201; }          # example band E60200..E60219 (documentation block), never a library code
    $fn:"message"(&self) -> String {
        $ret format("Shard {} failed executing '{}'", self.shard_id, self.query_name);
    }
    $fn:"source"(&self) -> Option[&dyn Error] {
        if (self.cause.is_some()) { $ret Some(self.cause.unwrap().inner.as_ref()); }
        $ret None;
    }
    $fn:"is_transient"(&self) -> bool { $ret true; }
}
```

## 12.3 Authoring Custom Subclassed Exceptions (`$cls` Inheritance & Nested Causes)

Subclass `Exception`, `LogicError`, `RuntimeError`, or `SystemError` when consumers handle failures via `$try`/`$catch` polymorphism or cross-language C++ ABI boundaries:

```vetra
$cls: ($name <- "LedgerCommitException"; $parent <- "RuntimeError") {
    $attr: ledger_epoch: uint64;
    $attr: tx_digest: String;

    $method: "what"() -> StringView {
        $ret format("LedgerCommitException[epoch={}]: {}", $ins.ledger_epoch, $ins.message).as_view();
    }
    $method: "epoch"() -> uint64 { $ret $ins.ledger_epoch; }
}

$cls: ($name <- "QuorumLostException"; $parent <- "LedgerCommitException") {
    $attr: ack_count: uint32;
    $attr: required_count: uint32;
}

$fn:"commit_block"(uint64 epoch) -> void {
    $try {
        replicate_to_peers(epoch);
    } $catch (TimeoutError t) {
        # Preserve original TimeoutError inside QuorumLostException
        throw_with_nested(QuorumLostException {
            message: String::from("Consensus quorum timed out during commit"),
            loc: SourceLocation::current(),
            ledger_epoch: epoch,
            tx_digest: String::new(),
            ack_count: 1,
            required_count: 3
        });
    }
}
```

## 12.4 Custom `ErrorCategory` Singleton (`CustomErrorCategory`)

Bind domain numeric error codes cleanly into `<system_error>` (`ErrorCode` / `ErrorCondition`) with static singleton address equality:

```vetra
$cls: ($name <- "CustomErrorCategory"; $parent <- "ErrorCategory") {
    $attr: domain_name: str;
    $method: "name"() -> str { $ret $ins.domain_name; }
    $method: "message"(i32 code_val) -> String;
    $method: "default_error_condition"(i32 code_val) -> ErrorCondition;
}

$const: CustomErrorCategory PAYMENT_CAT <- CustomErrorCategory { domain_name: "payment_gateway" };   # one immutable .rodata singleton: address equality == category equality

$fn:"payment_category"() -> &ErrorCategory { $ret &PAYMENT_CAT; }
```

## 12.5 Declarative Boilerplate Generation (`$@ DeriveError`, `$@ ErrorCodePrefix`)

Generate `Error`, `DiagnosticReport`, `FromError`, and formatted messages automatically at compile time via `$std::decorators`:

```vetra
$@ ErrorCodePrefix("E7")
$@ DeriveError(display: "Payment failed for order {order_id}: {reason}", transient_if: "is_timeout")
$struct: PaymentDeclinedError {
    $field: uint64 order_id;
    $field: String reason;
    $field: bool is_timeout;
    $field: Option[ErrorCode] gateway_code;
}
```

## 12.6 End-to-End Multi-Layer Custom Error & Exception Translation Example

Demonstrates crossing all three abstraction tiers safely in one cohesive flow (Storage `$vmem`/I/O -> Domain `Result[T, DomainError]` -> Boundary `QuorumLostException` / HTTP Diagnostic):

```vetra
$fn:"handle_gateway_request"(uint64 epoch, str uri) -> DiagnosticReport {
    $try {
        # Step 1: Algebraic Result[T, AnyError] -> converts to QuorumLostException at boundary
        VoidResult tx = CustomErrorBuilder::new("E60200", String::from("Replica sync delayed"))
            .with_code(503)
            .with_transient(true)
            .build()
            .into();
        tx.into_exception();
    } $catch (LedgerCommitException ex) {
        # Step 2: Walk nested exceptions and emit structured JSON/ANSI diagnostic
        $try { rethrow_if_nested(ex); } $catch (Exception inner) {
            log_error("Root cause: ", inner.what());
        }
        $ret DiagnosticReport {
            error_id: "LEDGER_COMMIT_FAIL",
            severity: DiagnosticSeverity::Critical,
            headline: String::from(ex.what()),
            primary_span: None,
            notes: Vec::from(["Epoch commit aborted safely with zero memory leaks"]),
            suggestions: Vec::new(),
            backtrace: ex.backtrace().cloned()
        };
    }
    $ret DiagnosticReport {
        error_id: "OK",
        severity: DiagnosticSeverity::Info,
        headline: String::from("Committed"),
        primary_span: None,
        notes: Vec::new(),
        suggestions: Vec::new(),
        backtrace: None
    };
}
```

## 12.7 `$@ DeriveError` Attribute Reference (thiserror / Java / Python Mapping)

`$@ DeriveError(...)` accepts the following arguments (mirroring Rust `thiserror` attributes; all are `$comptime`):

| Argument | Applies to | Effect | `thiserror` analogue |
| :--- | :--- | :--- | :--- |
| `display: "text {field}"` | struct / enum variant | generates `message()`; `{field}` and `{0}` interpolate fields | `#[error("...")]` |
| `from: Type` (field attribute `@from`) | field | generates `$impl: FromError[Type] for Self`, making `?` lift automatically; also sets `source` | `#[from]` |
| `source: field` (field attribute `@source`) | field | `source()` returns that field | `#[source]` |
| `transparent` | newtype variant | `message()` and `source()` forward to the inner error | `#[error(transparent)]` |
| `transient_if: "expr"` | type | `is_transient()` evaluates the `$comptime`-checked predicate | n/a |
| `code: N` / `code_from: field` | variant | explicit registry code (must lie in the enum's band) | n/a |
| `category: path` | type | sets `category()` | n/a |
| `backtrace` (field attribute `@backtrace`) | field of type `Backtrace` | `backtrace()` returns it | `#[backtrace]` |

- Derived output is plain `$impl: Error for T { ... }`; it contains no run-time reflection. Errors for `E1100`-family band violations are reported at the derive site.
- Java mapping: `new Exception(msg, cause)` = `display` + `@source`; `@Data class X extends Exception` = `$@ DeriveError` on a `$struct`. Python mapping: `class X(Exception)` with `__init__`/`__str__` = `$@ DeriveError(display: ...)`; `raise X(...) from e` = `@source`/`@from`.

## 12.8 Checklist for Library Error Design

1. One `$enum: <Lib>Error : uint16` per library with `@error_band` taken from the registry; variants `ERR_<LIB>_<REASON>`; document every variant's *trigger*, *recovery* and `is_transient`.
2. Never reuse a numeric code for a second meaning; add variants at the end of the band; retired variants keep their numbers (stable ABI).
3. Implement `FromError` for every lower-level error you wrap; do not stringify causes (`source()` keeps the chain).
4. Keep messages lower-case sentence fragments without the code; the code is printed by the formatter.
5. Expected-failure APIs return `Result`; accessors on invariant violation `$panic`; blocking-looking APIs are `ASYNC` and accept the trailing `deadline`/`cancel` parameters.
6. Provide `is_transient()` honestly: `RetryPolicy` trusts it.
7. Add `$test` cases asserting `code()` values (compatibility surface) and that `Err` values are `Send`.

---

# 13. COMPILER & RUNTIME DIAGNOSTIC CODE MATRIX (`$std::errors`)

| Diagnostic Family                | Prefix Range   | Handling Tier                                                                                                                                                                                                                                                                                                             | Default Build Policy                                                                                                                                                                        |
| :------------------------------- | :------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Algebraic / Borrow / Type**    | `E0001..E5999` | Compile-time static rejection                                                                                                                                                                                                                                                                                             | Hard error (`vetrac` abort)                                                                                                                                                                 |
| **Memory & `$vmem` Tier Faults** | `E8300..E8399` | `Result[T, VmemErrc]` / `BadAlloc`                                                                                                                                                                                                                                                                                        | Recoverable or `MPK` trap                                                                                                                                                                   |
| **I/O, Filesystem & Net**        | `E7300..E7399` + `E8600..E8899` | `Result[T, ErrorCode]` / `SystemError`                                                                                                                                                                                                                                                                                    | Recoverable with `$@ Retry`                                                                                                                                                                 |
| **Domain & Auth Custom**         | `E20000..E59999` | `Result[T, DomainErr]` / `AnyError`                                                                                                                                                                                                                                                                                       | Propagated via `?` + `FromError`                                                                                                                                                            |
| **DL Parametric & `$ppl`**       | `E6001..E6007` | `NonParametricContainerError`, `PplStaticViolationError`, `GradientPathCutError`, `PplMlDlCollisionError`, `UnfrozenMlInPplError`, `GradientOverflowNanError`, `SyntheticGradDivergenceError`                                                                                                                             | Static compile-time check (`vetrac`) & `ParametricGradGuard` / `PplStaticCoercionGuard` / `HybridPipelineRegistry` / `WeightsUpdateEngine` (`weights-update-and-backpropagation-engine.md`) |
| **Crypto & X.509 PKI**           | `E7001..E7011` | `UnsupportedAlgorithm`, `InvalidTag`, `InvalidSignature`, `InvalidToken`, `InvalidKey`, `InvalidUnwrap`, `AlreadyFinalized`, `AlreadyUpdated`, `NotYetFinalized`, `X509VerificationError`, `InternalError`                                                                                                                | Constant-time fail-closed `Result` (`$std::crypto`)                                                                                                                                         |
| **SSL/TLS, `pyOpenSSL` & X.509** | `E7101..E7115` | `SSLError`, `SSLZeroReturnError`, `SSLWantReadError`, `SSLWantWriteError`, `SSLSyscallError`, `SSLEOFError`, `SSLCertVerificationError`, `CertificateError`, `OpenSslError`, `WantX509LookupError`, `X509StoreContextError`, `ExtensionNotFound`, `AttributeNotFound`, `DuplicateExtension`, `UnsupportedGeneralNameType` | Non-blocking BIO/socket retry & strict TLS verification (`$std::ssl` / `$std::openssl` / `$std::crypto::x509`)                                                                              |
| **HTTP, Scraping & NetOps** | `E7201..E7220` | `RequestException`, `HttpStatusError`, `TooManyRedirects`, `CurlFingerprintError`, `WebDriverException`, `TimeoutException`, `NoSuchElementException`, `StaleElementReferenceException`, `PlaywrightError`, `PlaywrightTimeoutError`, `DropItem`, `IgnoreRequest`, `CrawlError`, `SocketTimeoutError`, `ScapyInterfaceError`, `SSHException`, `AuthenticationException`, `NetmikoTimeoutException`, `NapalmMergeConfigException`, `NetconfRpcError` | Pool/timeout/fingerprint backoff, Playwright/Selenium locator retry, Scrapy item drop & SSH/NAPALM rollback (`$std::http` / `$std::browser` / `$std::net` / `$std::net::automation`) |
| **Database, ORM & NoSQL** | `E8001..E8022` | `DbWarning`, `DbError`, `DbInterfaceError`, `DbDatabaseError`, `DbDataError`, `DbOperationalError`, `DbIntegrityError`, `DbInternalError`, `DbProgrammingError`, `DbNotSupportedError`, `StaleDataError`, `NoResultFound`, `MultipleResultsFound`, `ObjectDeletedError`, `PyMongoError`, `BulkWriteError`, `DuplicateKeyError`, `RedisError`, `WatchError`, `RedisLockError`, `CassandraNoHostAvailable`, `Neo4jError` | PEP 249 DB-API rollback, SQLAlchemy/ORM optimistic version conflict check, & Mongo/Redis/Cassandra/Neo4j transient retry (`$std::db` / `$std::sqlalchemy` / `$std::orm` / `$std::nosql`) |
| **Graphs, Trees & Formats** | `E8101..E8116` | `GraphError`, `NetworkXNoPath`, `NetworkXUnfeasible`, `NetworkXNoCycle`, `NodeNotFound`, `EdgeNotFound`, `AmbiguousSolution`, `CycleDetectedError`, `NegativeCycleError`, `TreeBalanceViolation`, `HeapUnderflowError`, `DisjointSetOutOfBounds`, `MerkleProofVerificationError`, `NonPlanarGraphError`, `GraphFormatParseError`, `TreeSerializationError` | Cycle/path/flow feasibility guard, AVL/RB/Merkle/Kuratowski invariant checks, & `.vgr`/GraphML/DOT/Newick parse error recovery (`$std::graph` / `$std::tree`) |
| **Library, resilience & std overflow** | `E14100..E14199` (reserved overflow range) | `UtilError`, `ErrorsLibError`, `ResilienceError`, `JoinError`; the core-std block `E13000..E13999` is exhausted | Typed `Result`, wrapped in `AnyError` at API boundaries | `ERR_<LIB>_*` symbolic variants; `$@ Retry` honours `is_transient()` |
| **Hardware Trap / Panic**        | `E5000..E5999` + `E8200..E8299` + `E9700..E9899` | Two-phase CFI unwind or `$Supervisor` DLQ                                                                                                                                                                                                                                                                                 | Isolated per `$routine` worker                                                                                                                                                              |

## 13.1 Parametric Training Container, `$ppl`, Hybrid ML+DL & Weights Update Error Definitions (`E6001..E6007`)

```vetra
$struct: NonParametricContainerError   { u32 code <- 6001u; str error_id <- "E6001"; str container_kind; str symbol_name; str message; }
$struct: PplStaticViolationError       { u32 code <- 6002u; str error_id <- "E6002"; str pipeline_name; str non_static_symbol; str message; }
$struct: GradientPathCutError          { u32 code <- 6003u; str error_id <- "E6003"; str node_id; str reason; str message; }
$struct: PplMlDlCollisionError         { u32 code <- 6004u; str error_id <- "E6004"; str ml_symbol; str dl_symbol; str message; }
$struct: UnfrozenMlInPplError          { u32 code <- 6005u; str error_id <- "E6005"; str estimator_name; str state_name; str message; }
$struct: GradientOverflowNanError      { u32 code <- 6006u; str error_id <- "E6006"; str layer_name; float64 grad_scale; str message; }
$struct: SyntheticGradDivergenceError  { u32 code <- 6007u; str error_id <- "E6007"; str critic_stage_id; float64 critic_mse; str message; }
```

## 13.2 Cryptographic & X.509 Verification Error Definitions (`E7001..E7011`, PyCA Parity)

> **Single definition (audit AU1)**: the eleven PyCA-parity error structs below (each also ends in a `str message` field and a `u32 code` / `str error_id` pair) are defined once, in [`std-crypto-library.md`](../crypto/std-crypto-library.md); this section is the registry-facing catalogue and no longer repeats the declarations.

| Struct | `code` | Extra fields |
| :--- | :-: | :--- |
| `UnsupportedAlgorithm` | `E7001` | `str reason;` |
| `InvalidTag` | `E7002` | `(none)` |
| `InvalidSignature` | `E7003` | `(none)` |
| `InvalidToken` | `E7004` | `(none)` |
| `InvalidKey` | `E7005` | `(none)` |
| `InvalidUnwrap` | `E7006` | `(none)` |
| `AlreadyFinalized` | `E7007` | `(none)` |
| `AlreadyUpdated` | `E7008` | `(none)` |
| `NotYetFinalized` | `E7009` | `(none)` |
| `X509VerificationError` | `E7010` | `(none)` |
| `InternalError` | `E7011` | `(none)` |

## 13.3 SSL/TLS, `pyOpenSSL` & X.509 Extension Error Definitions (`E7101..E7115`)

```vetra
$struct: SSLError                   { u32 code <- 7101u; str error_id <- "E7101"; str library; str reason; str message; }
$struct: SSLZeroReturnError         { u32 code <- 7102u; str error_id <- "E7102"; str message; }
$struct: SSLWantReadError           { u32 code <- 7103u; str error_id <- "E7103"; str message; }
$struct: SSLWantWriteError          { u32 code <- 7104u; str error_id <- "E7104"; str message; }
$struct: SSLSyscallError            { u32 code <- 7105u; str error_id <- "E7105"; i32 errno_code; str message; }
$struct: SSLEOFError                { u32 code <- 7106u; str error_id <- "E7106"; str message; }
$struct: SSLCertVerificationError   { u32 code <- 7107u; str error_id <- "E7107"; i32 verify_code; str verify_message; }
$struct: CertificateError           { u32 code <- 7108u; str error_id <- "E7108"; str hostname; str message; }
$struct: OpenSslError               { u32 code <- 7109u; str error_id <- "E7109"; str message; }
$struct: WantX509LookupError        { u32 code <- 7110u; str error_id <- "E7110"; str message; }
$struct: X509StoreContextError      { u32 code <- 7111u; str error_id <- "E7111"; i32 depth; str message; }
$struct: ExtensionNotFound          { u32 code <- 7112u; str error_id <- "E7112"; str oid; str message; }
$struct: AttributeNotFound          { u32 code <- 7113u; str error_id <- "E7113"; str oid; str message; }
$struct: DuplicateExtension         { u32 code <- 7114u; str error_id <- "E7114"; str oid; str message; }
$struct: UnsupportedGeneralNameType { u32 code <- 7115u; str error_id <- "E7115"; str name_type; str message; }
```

## 13.4 HTTP Clients, Browser Automation, Crawling & Network Automation Error Definitions (`E7201..E7220`)

```vetra
$struct: RequestException             { u32 code <- 7201u; str error_id <- "E7201"; str url; str method; str message; }
$struct: HttpStatusError              { u32 code <- 7202u; str error_id <- "E7202"; u16 status_code; str url; str message; }
$struct: TooManyRedirects             { u32 code <- 7203u; str error_id <- "E7203"; u32 redirect_count; str url; str message; }
$struct: CurlFingerprintError         { u32 code <- 7204u; str error_id <- "E7204"; str impersonate; str ja3_or_reason; str message; }
$struct: WebDriverException           { u32 code <- 7205u; str error_id <- "E7205"; str browser; str message; }
$struct: TimeoutException             { u32 code <- 7206u; str error_id <- "E7206"; u64 timeout_ms; str selector; str message; }
$struct: NoSuchElementException       { u32 code <- 7207u; str error_id <- "E7207"; str by; str locator; str message; }
$struct: StaleElementReferenceException { u32 code <- 7208u; str error_id <- "E7208"; str element_id; str message; }
$struct: PlaywrightError              { u32 code <- 7209u; str error_id <- "E7209"; str target; str message; }
$struct: PlaywrightTimeoutError       { u32 code <- 7210u; str error_id <- "E7210"; u64 timeout_ms; str action; str message; }
$struct: DropItem                     { u32 code <- 7211u; str error_id <- "E7211"; str spider; str reason; str message; }
$struct: IgnoreRequest                { u32 code <- 7212u; str error_id <- "E7212"; str url; str reason; str message; }
$struct: CrawlError                   { u32 code <- 7213u; str error_id <- "E7213"; str crawler; str url; str message; }
$struct: SocketTimeoutError           { u32 code <- 7214u; str error_id <- "E7214"; u64 timeout_ms; str endpoint; str message; }
$struct: ScapyInterfaceError          { u32 code <- 7215u; str error_id <- "E7215"; str iface; str message; }
$struct: SSHException                 { u32 code <- 7216u; str error_id <- "E7216"; str host; u16 port; str message; }
$struct: AuthenticationException      { u32 code <- 7217u; str error_id <- "E7217"; str username; str host; str message; }
$struct: NetmikoTimeoutException      { u32 code <- 7218u; str error_id <- "E7218"; str device_type; str command; str message; }
$struct: NapalmMergeConfigException   { u32 code <- 7219u; str error_id <- "E7219"; str driver; str diff; str message; }
$struct: NetconfRpcError              { u32 code <- 7220u; str error_id <- "E7220"; str error_tag; str error_path; str message; }
```

## 13.5 Database, PEP 249 DB-API 2.0, ORM/ODM & NoSQL Driver Error Definitions (`E8001..E8022`)

```vetra
$struct: DbWarning                    { u32 code <- 8001u; str error_id <- "E8001"; str driver; str message; }
$struct: DbError                      { u32 code <- 8002u; str error_id <- "E8002"; str driver; str sqlstate; str message; }
$struct: DbInterfaceError             { u32 code <- 8003u; str error_id <- "E8003"; str driver; str message; }
$struct: DbDatabaseError              { u32 code <- 8004u; str error_id <- "E8004"; str sqlstate; str message; }
$struct: DbDataError                  { u32 code <- 8005u; str error_id <- "E8005"; str sqlstate; str column_or_type; str message; }
$struct: DbOperationalError           { u32 code <- 8006u; str error_id <- "E8006"; str sqlstate; bool transient; str message; }
$struct: DbIntegrityError             { u32 code <- 8007u; str error_id <- "E8007"; str sqlstate; str constraint; str message; }
$struct: DbInternalError              { u32 code <- 8008u; str error_id <- "E8008"; str sqlstate; str message; }
$struct: DbProgrammingError           { u32 code <- 8009u; str error_id <- "E8009"; str sqlstate; str statement_hint; str message; }
$struct: DbNotSupportedError          { u32 code <- 8010u; str error_id <- "E8010"; str driver; str feature; str message; }
$struct: StaleDataError               { u32 code <- 8011u; str error_id <- "E8011"; str entity; str version_col; str message; }
$struct: NoResultFound                { u32 code <- 8012u; str error_id <- "E8012"; str entity_or_query; str message; }
$struct: MultipleResultsFound         { u32 code <- 8013u; str error_id <- "E8013"; str entity_or_query; u64 row_count; str message; }
$struct: ObjectDeletedError           { u32 code <- 8014u; str error_id <- "E8014"; str identity_key; str message; }
$struct: PyMongoError                 { u32 code <- 8015u; str error_id <- "E8015"; i32 mongo_code; str message; }
$struct: BulkWriteError               { u32 code <- 8016u; str error_id <- "E8016"; u64 write_errors; str message; }
$struct: DuplicateKeyError            { u32 code <- 8017u; str error_id <- "E8017"; str index_name; str key_pattern; str message; }
$struct: RedisError                   { u32 code <- 8018u; str error_id <- "E8018"; str command; str message; }
$struct: WatchError                   { u32 code <- 8019u; str error_id <- "E8019"; str watched_key; str message; }
$struct: RedisLockError               { u32 code <- 8020u; str error_id <- "E8020"; str lock_name; str message; }
$struct: CassandraNoHostAvailable     { u32 code <- 8021u; str error_id <- "E8021"; u32 failed_hosts; str message; }
$struct: Neo4jError                   { u32 code <- 8022u; str error_id <- "E8022"; str neo4j_code; str cypher; str message; }
```

## 13.6 Graphs, Trees, Constraints & Store Format Error Definitions (`E8101..E8116`)

```vetra
$struct: GraphError                   { u32 code <- 8101u; str error_id <- "E8101"; str graph_name; str message; }
$struct: NetworkXNoPath               { u32 code <- 8102u; str error_id <- "E8102"; str source_node; str target_node; str message; }
$struct: NetworkXUnfeasible           { u32 code <- 8103u; str error_id <- "E8103"; str algo_name; str message; }
$struct: NetworkXNoCycle              { u32 code <- 8104u; str error_id <- "E8104"; str message; }
$struct: NodeNotFound                 { u32 code <- 8105u; str error_id <- "E8105"; str node_repr; str message; }
$struct: EdgeNotFound                 { u32 code <- 8106u; str error_id <- "E8106"; str u_repr; str v_repr; str message; }
$struct: AmbiguousSolution            { u32 code <- 8107u; str error_id <- "E8107"; str algo_name; str message; }
$struct: CycleDetectedError           { u32 code <- 8108u; str error_id <- "E8108"; str edge_repr; str message; }
$struct: NegativeCycleError           { u32 code <- 8109u; str error_id <- "E8109"; str source_node; str message; }
$struct: TreeBalanceViolation         { u32 code <- 8110u; str error_id <- "E8110"; str tree_kind; i8 skew; str message; }
$struct: HeapUnderflowError           { u32 code <- 8111u; str error_id <- "E8111"; str heap_kind; str message; }
$struct: DisjointSetOutOfBounds       { u32 code <- 8112u; str error_id <- "E8112"; u64 queried_id; u64 capacity; str message; }
$struct: MerkleProofVerificationError { u32 code <- 8113u; str error_id <- "E8113"; u64 leaf_index; str message; }
$struct: NonPlanarGraphError          { u32 code <- 8114u; str error_id <- "E8114"; str obstruction; str message; }
$struct: GraphFormatParseError        { u32 code <- 8115u; str error_id <- "E8115"; str format_name; u64 line_num; str message; }
$struct: TreeSerializationError       { u32 code <- 8116u; str error_id <- "E8116"; str format_name; str message; }
```

## 13.7 Hardware, Software & Programmable Interrupt Error Definitions (`E8201..E8218`)

See [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts::errors`) for full CPU vector-to-`HardwareFault` dispatch tables, `IsrErrorBridge`, and `InterruptStormBreaker`:

> **Single definition (audit AU1)**: the eighteen interrupt error structs below (each carries `u32 code`, `str error_id` and a trailing `str message`) are defined once, in [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts::errors`); this section is the registry-facing catalogue.

| Struct | `code` | Extra fields |
| :--- | :-: | :--- |
| `InvalidVectorError` | `E8201` | `u32 vector_id; str arch;` |
| `VectorCollisionError` | `E8202` | `u32 vector_id; str existing_owner;` |
| `PrivilegeViolationError` | `E8203` | `u8 required_ring; u8 actual_ring;` |
| `IrqMaskTimeoutError` | `E8204` | `u32 vector_id; u64 timeout_ns;` |
| `DoubleFaultTrap` | `E8205` | `u64 err_code; u64 rsp;` |
| `SpuriousInterruptError` | `E8206` | `u32 vector_id; u32 cpu_id;` |
| `InterruptStormError` | `E8207` | `u32 vector_id; u64 observed_hz; u64 limit_hz;` |
| `NonMaskableFault` | `E8208` | `u32 source_flags;` |
| `IsrReentrancyViolation` | `E8209` | `u32 vector_id; u32 depth;` |
| `IsrHeapAllocForbidden` | `E8210` | `u32 vector_id; str alloc_site;` |
| `ControllerNotInitialized` | `E8211` | `str controller_name;` |
| `InterruptStackOverflow` | `E8212` | `u8 ist_slot; u64 stack_ptr;` |
| `InterruptHandlerPanic` | `E8213` | `u32 vector_id; str panic_msg;` |
| `SoftIrqQueueFull` | `E8214` | `u32 vector_id; u32 capacity;` |
| `NestedExceptionTrap` | `E8215` | `u32 outer_vec; u32 inner_vec;` |
| `EoiSequenceError` | `E8216` | `u32 vector_id;` |
| `AffinityInvalidError` | `E8217` | `u32 cpu_mask;` |
| `HardwareIrqFault` | `E8218` | `u32 vector_id; u64 raw_status;` |

# 14. UNIFIED VIRTUAL MEMORY COMPACTION, `__vetragot__` SECURITY, HOST SINGLETON, CLONE SCALING, ECC & CHECKPOINT ERROR DEFINITIONS (`E8301..E8317`)

Triggered when `__stackpointer__` compaction, sealed `__vetragot__` periodic offset guards, `__addr_trans_table__` translation, `__addr_ref_table__` epoch/validity checks, `$tc` elastic `CPU ↔ GPU` / `RAM/VRAM ↔ Storage` routing, host/VPS singleton `$vmem` lease protection, async subsystem clone scaling, hardware bit-flip/ECC failover, catastrophic shutdown emergency flush, or backend-encrypted checkpoint restore trap stale, forged, physical-address, split-brain, clone-fault, ECC-DUE, shutdown, or tamper/incompatible states ([`memory-safety.md`](../../engines/memory-safety.md), [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md)). Normal `oom` / `cpufull` / `gpufull` spikes NEVER raise `E8304`/`E8305`; any direct/indirect access to `__vetragot__`, raw physical addresses, or expired GOT offsets traps deterministically (`E8306`–`E8308`), while `E8309`–`E8314` govern L4/L5 fallback containment, host singleton split-brain prevention, clone work-stealing, ECC parity failure, PLP shutdown emergency flushes, and AEAD checkpoint integrity; `E8315`–`E8317` additionally cover frozen quantized-slab write faults, the free-only allocated-space boundary violation (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`, `E8316`, moved from `E8309`), and checkpoint-quota exhaustion (`E8317`):

```vetra
$struct: StaleAddrRefError                        { u32 code <- 8301u; str error_id <- "E8301"; u64 ref_slot_id; u64 stale_epoch; u64 current_epoch; str message; }
$struct: IllegalRelocatedAccessError              { u32 code <- 8302u; str error_id <- "E8302"; u64 attempted_vaddr; u64 moved_to_vaddr; str message; }
$struct: AddrTransMissError                       { u32 code <- 8303u; str error_id <- "E8303"; u64 handle_id; u8 tier_id; str message; }
$struct: CompactionOomExhaustedError              { u32 code <- 8304u; str error_id <- "E8304"; u64 required_bytes; u64 available_after_all_tiers_and_dfrag; str message; }
$struct: ElasticRouteSaturatedError               { u32 code <- 8305u; str error_id <- "E8305"; float64 cpu_util; float64 gpu_util; u64 storage_free_bytes; str message; }
$struct: ForbiddenVetraGotAccessError             { u32 code <- 8306u; str error_id <- "E8306"; u64 fault_pc; str access_kind; str message; }
$struct: ForbiddenPhysicalAddressError            { u32 code <- 8307u; str error_id <- "E8307"; u64 attempted_raw_addr; str target_hardware; str message; }
$struct: GotEpochExpiredError                     { u32 code <- 8308u; str error_id <- "E8308"; u64 captured_epoch; u64 active_got_epoch; str message; }
$struct: CatastrophicVmemFallbackError            { u32 code <- 8309u; str error_id <- "E8309"; u8 fallback_level; bool wal_flushed; str fault_domain; str message; }
$struct: HostSingletonCollisionError              { u32 code <- 8310u; str error_id <- "E8310"; u64 host_ctrl_id; u64 conflicting_task_id; str message; }
$struct: ClonePoolExhaustedOrFaultError           { u32 code <- 8311u; str error_id <- "E8311"; str subsystem_name; u32 active_clones; bool stolen_by_sibling; str message; }
$struct: HardwareEccUncorrectableError            { u32 code <- 8312u; str error_id <- "E8312"; u64 phys_page_retired; bool parity_reconstructed; str fault_tier; str message; }
$struct: CatastrophicShutdownCheckpointError      { u32 code <- 8313u; str error_id <- "E8313"; str trigger_reason; u8 ping_pong_slot; bool boot_zone_fua_ok; str message; }
$struct: CheckpointRestoreCorruptOrIncompatibleError { u32 code <- 8314u; str error_id <- "E8314"; u64 task_namespace_id; bool aead_auth_failed; str target_arch; str message; }
$struct: FrozenSlabWriteFault                       { u32 code <- 8315u; str error_id <- "E8315"; u64 slab_id; u64 attempted_vaddr; str message; }  # ERR_VMEM_FROZEN_SLAB_WRITE
$struct: AllocatedSpaceViolationError               { u32 code <- 8316u; str error_id <- "E8316"; u64 attempted_paddr; str owner_kind; str message; }  # ERR_VMEM_ALLOCATED_SPACE_VIOLATION
$struct: CheckpointQuotaExceededError               { u32 code <- 8317u; str error_id <- "E8317"; u64 slot_bytes; u64 reserved_bytes; str message; }  # ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED
```


---

# 15. THREAD-SAFETY, MEMORY OWNERSHIP, PARITY & TEST GUIDANCE (`$std::errors`)

## 15.1 Thread-Safety & Memory Ownership

- **`Result[T, E]` / `Option[T]` / `Expected[T, E]`**: value types (`Copy` when `T` and `E` are `Copy`); zero heap allocation, zero synchronization overhead.
- **`ErrorBox` (`$dyn Error`)**: `Send + Sync` when constructed from thread-safe errors; causal chain nodes are reference-counted (`Arc`-backed in `$vmem.$tier2_dram`) so cloning an `ExceptionPtr` across threads (`Promise.set_exception` -> `Future.get`) is `O(1)` and lock-free.
- **`ErrorCategory` singletons**: immutable `.rodata` descriptors (`'static`, `Send + Sync`); identity comparison is pointer-equal (`O(1)`).
- **`CircuitBreaker` & `Bulkhead`**: lock-free `Atomic[u64]` state transitions (`Closed` / `Open` / `HalfOpen`) and semaphore counters; safe for concurrent use across `$worker_pool` threads without external locks.

## 15.2 Performance & Platform Notes

- **Zero-cost happy path**: `Result[T, E]` + `?` uses register return + branch-predicted flag check (0 heap allocations, 0 unwind table lookups). Two-phase `$unwind` uses zero-cost `.eh_frame` (Itanium ABI on Linux/macOS) or `.pdata`/SEH (Windows x64) tables so non-throwing `$try` blocks execute with 0 instructions of setup overhead.
- **No-unwind baremetal profile (`$baremetal`)**: `$panic` aborts or jumps to the registered `$interrupt` trap vector; `Result[T, E]` remains 100% functional with zero runtime dependency.

## 15.3 Parity with Other Standard Libraries & Test Guidance

| Feature | C | C++23 | Python | Rust | Java | Vetra (`$std::errors`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Algebraic error | `errno` / return code | `std::expected<T, E>` | `None` / union | `Result<T, E>` | `Optional<T>` | `Result[T, E]`, `Expected[T, E]` |
| Error propagation | `if (err) goto cleanup;` | `co_return` / throw | `raise` / `try-except` | `?` operator | `throws` / `try-catch` | `?` / `$try` + `$defer` |
| System error codes | `<errno.h>` | `<system_error>` | `OSError` | `std::io::Error` | `IOException` | `Errc`, `ErrorCode`, `ErrorCategory` |
| Cross-thread exception | – | `std::exception_ptr` | `Future.exception()` | `Box<dyn Error + Send>` | `ExecutionException` | `ExceptionPtr`, `ErrorBox` |

- **Test guidance**: verify `$defer` LIFO execution order under normal return, `?` early return, and `$panic` unwind; test `Promise.set_exception` transferring `ExceptionPtr` across OS threads; inject `Errc::EINTR` / `EAGAIN` in retry-backoff tests to validate jittered exponential backoff.

## 15.4 Extended Thread-Safety and Ownership Table

| Type | `Send` | `Sync` | Allocation | Notes |
| :--- | :-: | :-: | :--- | :--- |
| `Result`/`Option`/`Expected` | iff payloads | iff payloads | none | value types; `Copy` when `T`, `E` are `Copy` |
| typed `$enum` errors | yes | yes | none | `uint16` discriminant (+ payload) |
| `AnyError` | yes | iff inner `Sync` | one block (`$tier2_dram`) | clone shares the block (`Shared`) when the inner error is `Clone` |
| `ErrorGroup` | yes | iff members | one `Vec` | |
| `Backtrace` | yes | yes | `Vec[StackFrame]` | shared by `Shared` when cloned |
| `ExceptionPtr` | yes | yes | reference-counted unwind object | `O(1)` clone, lock-free |
| `ErrorCategory` | yes | yes | `.rodata` singleton | address equality |
| `CircuitBreaker`, `BulkheadGuard`, `RateLimiter`, `Hedge`, `FaultInjector` | yes | yes | none after construction | atomic state; no external locks |
| `RetryPolicy`, `RetryBudget`, `SupervisorSpec` | yes | yes | none | immutable configuration |
| `ScopeGuard[F]` | iff `F` | no | none | single-owner RAII |
| `PanicPayload` | yes | no | message `String` | may hold an `AnyError` |
| `PoisonError[G]` | iff `G` | iff `G` | none | |

## 15.5 Performance and Platform Notes (Expanded)

- `?` on the success path is one compare-and-branch on the tag (`test`/`cbz`) with the error path out of line (`@cold`); `Result[u32, uint16-enum]` is `8` bytes and returned in registers.
- Constructing a typed `$enum` error is a single store; wrapping in `AnyError` costs one allocation plus an optional backtrace (`~1-4 us` per 32 raw frames); `context()` costs one more small allocation. Prefer typed errors in hot paths and wrap at the API boundary.
- `$try`/`$catch` throw path: `O(frames)` phase 1 + `O(live locals)` phase 2, `~0.5-2 us` per frame (cold CFI); use `Result` when failure is expected more often than once per `10^4` calls.
- Retry sleeps use the `$tc` timer wheel (no thread blocked); jitter RNG is a per-routine `xoshiro256**` seeded from the system RNG.
- Windows: SEH tables (`.pdata`/`.xdata`) and `AddVectoredExceptionHandler` for traps; macOS AArch64: compact unwind + DWARF fallback, `PAC` return-address authentication during the walk; Linux: `.eh_frame` + `PT_GNU_EH_FRAME` binary-search header; `$baremetal`: `-C panic=abort`, `UD2`/`UDF`, no tables.
- GPU/accelerator code has no exceptions; device-side `$panic` sets a fault word and traps the wave; the host stream completes with `Err(DeviceFault)` (`SignalKind::GpuDeviceLost`).

## 15.6 Migration Table: Foreign Error Idioms -> Vetra

| Need | C | C++23 | Java 21 | Python 3.13 | Rust 2024 | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Return error code | `return -1; errno = ENOENT;` | `std::error_code ec; return ec;` | `throw new IOException(...)` | `raise FileNotFoundError(...)` | `Err(io::Error::from(NotFound))` | `$ret Err(Errc::NoSuchFileOrDirectory)` |
| Propagate | `if (r < 0) return r;` | `if (!r) return std::unexpected(r.error());` | automatic | automatic | `?` | `?` |
| Add context | `fprintf(stderr, ...)` | `std::nested_exception` | `new X(msg, cause)` | `raise X from e` | `.context("...")` (anyhow) | `.context("...")` |
| Cleanup | `goto err_free;` | destructors | `finally`, try-with-resources | `with`, `finally` | `Drop`, `scopeguard` | `$defer`, `$drop`, `$finally`, `ScopeGuard` |
| Catch by type | n/a | `catch (const std::out_of_range& e)` | `catch (IOException e)` | `except OSError as e` | `match err { ... }` | `$catch (OutOfRange e)` / `match` |
| Aggregate | n/a | n/a | `addSuppressed` | `ExceptionGroup` | `Vec<Error>` | `ErrorGroup` |
| Panic / assert | `abort()` | `std::terminate()` | `AssertionError` | `AssertionError` | `panic!` | `$panic`, `$assert` |
| Isolate worker crash | `fork` | `std::jthread` + try/catch | `Thread.UncaughtExceptionHandler` | `try/except` in thread | `catch_unwind` | `$recover`, `catch_unwind`, supervisor |
| Retry | manual loop | manual loop | Resilience4j `Retry` | `tenacity` | `backoff`, `tokio-retry` | `RetryPolicy`, `$@ Retry` |
| Circuit breaker | n/a | n/a | Resilience4j `CircuitBreaker` | `pybreaker` | `failsafe` | `CircuitBreaker`, `$@ CircuitBreaker` |
| Signals | `sigaction` | `std::signal` | `sun.misc.Signal`, shutdown hook | `signal.signal` | `signal-hook`, `tokio::signal` | `signal_stream` (events) |
| Exit code | `exit(n)` | `std::exit(n)` | `System.exit(n)` | `sys.exit(n)` | `ExitCode`, `Termination` | `Termination`, `ExitCode`, `exit_process` |
| Stack trace | `backtrace(3)` | `std::stacktrace::current()` | `Thread.dumpStack` | `traceback.print_stack` | `Backtrace::capture` | `Backtrace::capture` |

Not provided (with reason): **`setjmp`/`longjmp`** (bypass `$drop`; replaced by `Result`/exceptions), **dynamic exception specifications / Java checked exceptions** (the `Result` type is the checked channel), **`errno` as a mutable global** (captured at FFI edges into `ErrorCode`), **`finally` that can swallow with `return`** (a `$ret` in `$finally` is a compile error `E_FINALLY_RETURN`-class), **Python bare `except:` that catches `KeyboardInterrupt`/`SystemExit`** (signals are events, exit is `Termination`), **`Throwable.fillInStackTrace` overriding** (errors are values).

## 15.7 Tests and Benchmarks

```vetra
$test: "defer_runs_in_lifo_order_on_return_and_on_question_mark" {
    $var: Vec[u32] order <- Vec::new();
    $fn:"body"(&mut Vec[u32] o, bool fail) -> Result[$void, AnyError] {
        $defer { o.push(1u); }
        $defer { o.push(2u); }
        if (fail) { $ret Err(AnyError::msg("boom")); }
        $ret Ok($void);
    }
    assert_true(body(&mut order, false).is_ok());
    assert_true(body(&mut order, true).is_err());
    assert_eq(order, Vec::from([2u, 1u, 2u, 1u]));
}

$test: "error_chain_and_downcast" {
    $var: AnyError e <- AnyError::new(Errc::TimedOut).context("calling shard").context("handling request");
    assert_eq(e.chain().collect_messages().len(), 3usize);
    assert_true(e.root_cause().code() == (Errc::TimedOut as i32));
    assert_true(e.downcast_ref[Errc]().is_some());
}

$test: "retry_policy_exhausts_on_transient_errors" {
    $var: RetryPolicy p <- RetryPolicy { max_attempts: 3u, base_delay_ms: 10u, max_delay_ms: 100u, backoff: BackoffKind::ExponentialBackoff, jitter: JitterKind::NoJitter };
    assert_eq(p.delay_for(0u, 0u), Duration::from_millis(10u));
    assert_eq(p.delay_for(2u, 0u), Duration::from_millis(40u));
    assert_eq(p.delay_for(9u, 0u), Duration::from_millis(100u));       # capped
}

$test: "error_group_split_like_except_star" {
    $var: ErrorGroup g <- ErrorGroup::new("batch", Vec::from([AnyError::new(Errc::TimedOut), AnyError::new(Errc::PermissionDenied)])).unwrap();
    $var: (Vec[Errc], Option[ErrorGroup]) parts <- g.split[Errc]();
    assert_eq(parts.0.len(), 2usize);
    assert_true(parts.1.is_none());
}

$test: "errc_translation_is_canonical" {
    assert_eq(from_errno(11).value(), Errc::ResourceUnavailableTryAgain as i32);
    assert_true(make_error_code(Errc::ConnectionReset) == make_error_condition(Errc::ConnectionReset));
}

$bench: "result_question_mark_success_path"(iterations: 100_000_000, warmup: 1_000_000) {
    $std::bench::black_box(parse_one_ok(42u32)?);
}

$bench: "any_error_wrap_without_backtrace"(iterations: 5_000_000, warmup: 100_000) {
    $std::bench::black_box(AnyError::new(Errc::TimedOut).context("x"));
}
```

- **Property tests**: `Result::map_err(f).map_err(g) == map_err(|e| g(f(e)))`; `Option -> Result -> Option` round-trips; `errno` translation tables are total over `0..=133` and idempotent through `Errc`; `ErrorChain` length equals the number of `context` calls plus one.
- **Fuzzing**: `$fuzz: "from_errno"` over all `i32`; `$fuzz: "diagnostic_json"` ensures `to_json` always parses back (balanced escaping).
- **Verification**: `vetra test --panic=unwind` and `--panic=abort` must agree on every `?`-only test; panic tests run only under unwind.

