# ERRORS, EXCEPTIONS & HANDLING STANDARD LIBRARY ($std::errors)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Errors, Exceptions & Handling Standard Library** (`$std::errors`, `$default` scope). It unifies zero-cost algebraic errors (`Result[T, E]`, `Option[T]`, `Expected[T, E]`), `?` / `$try` monadic propagation, structured error chaining & backtraces, full C++ standard exception & `<system_error>` hierarchies, `$try`/`$catch`/`$finally`/`$defer` control flow, two-phase `$unwind` ABI, `$panic`/`$recover`, hardware & signal traps, multi-scale `$routine`/`$rob` supervision, resilience combinators (`Retry`, `CircuitBreaker`, `Bulkhead`), `$@` error decorators, and **custom error/exception authoring** (`$std::errors::custom`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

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

## 1. Error Handling Strategy Matrix

1. **Expected Recoverable Domain Failures** (`file not found`, `validation failure`, `timeout`) -> Return `Result[T, E]` or `Expected[T, E]` and compose with `?`, `$try`, and combinators.
2. **Deep Call-Stack Abort / C++ Interop / Resource Exhaustion** (`parse tree abort`, `OutOfRange`, `BadAlloc`, FFI boundaries) -> `$throw` typed `$cls` subclasses of `Exception` caught via `$try`/`$catch`/`$finally` and `$defer`.
3. **Invariant Bugs & Memory Corruption** (`divide by zero`, `unwrap()` on `None`, `$borrow_checker` runtime trap) -> `$panic(...)`, isolated at `$routine` / `$worker_pool` boundaries via `$recover` or terminated via `-C panic=abort`.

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
    $fn:"resolve_symbols"(mut &self) -> void;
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
    $fn:"next"(mut &self) -> Option[&dyn Error];
    $fn:"collect_messages"(&self) -> Vec[String];
}

$struct: WithContext[E: Error] {
    $field: String context_msg;
    $field: SourceLocation loc;
    $field: E inner;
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

$type: VoidResult = Result[void, AnyError];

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
    $fn:"take"(mut &self) -> Option[T];
    $fn:"replace"(mut &self, T val) -> Option[T];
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
    $fn:"as_mut"(mut &self) -> Result[mut &T, mut &E];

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

## 1. How the `?` and `$try` Operator Works

When evaluating `expr?` inside a function returning `Result[T, TargetErr]`:

1. If `expr` is `Ok(v)` -> evaluates directly to `v` with zero allocation.
2. If `expr` is `Err(e)` -> invokes `FromError[SrcErr]::from_err(e)` and executes an immediate early `ret Err(converted)`.
3. Inside an `Option[T]` function, `opt_expr?` unwraps `Some(v)` or returns `None`.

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
$fn:"rethrow_if_nested"(const Exception &e) -> void;
$fn:"uncaught_exceptions"() -> i32;
$fn:"set_terminate"(void handler()) -> void();
$fn:"get_terminate"() -> void();
$fn:"terminate"() -> void;
```

---

# 5. SYSTEM, OS, POSIX & `$vmem` ERROR TAXONOMY (`$std::errors::system`)

Platform-independent error codes (`ErrorCode`), portable error conditions (`ErrorCondition`), singleton error categories (`ErrorCategory`), OS `errno`/Win32 adapters, and `$vmem` memory-tier fault taxonomy.

## 1. Exhaustive POSIX / `<system_error>` `Errc` Enumeration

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
    StateNotRecoverable         = 131   # ENOTRECOVERABLE
}
```

## 2. `ErrorCategory`, `ErrorCode`, `ErrorCondition` & `$vmem` Tier Faults

```vetra
@error_band("E8320..E8339")
$enum: VmemErrc : i32 {
    Tier0CacheExhausted  = 8320,
    Tier1VramExhausted   = 8321,
    Tier2DramExhausted   = 8322,
    Tier3NvramFault      = 8323,
    Tier5StorageIoFault  = 8324,
    CapabilityTokenRevoked = 8325,
    BorrowAliasViolation = 8326,
    UnalignedTierAccess  = 8327,
    DmaFenceTimeout      = 8328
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
    $fn:"clear"(mut &self) -> void { self.val = 0; }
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

---

# 6. CONTROL-FLOW HANDLING, SCOPE GUARDS & TWO-PHASE UNWIND ABI (`$std::errors::handling`)

## 1. `$try` / `$catch` / `$finally`, Guarded Catch & `$throw`

- `$try { ... }` introduces a zero-happy-path-cost exception-protected region backed by compiler-emitted LSDA (Language-Specific Data Area) tables.
- `$catch` supports **exact type**, **polymorphic parent matching**, **guarded predicates (`when (...)`)**, **multi-exception catch (`A | B`)**, and **wildcard fallback (`catch (...)`)**.
- `$finally { ... }` runs unconditionally on normal completion, `ret`, `$break`, or active stack unwind.

```vetra
$fn:"transactional_upload"(str uri, $own Buf[uint8] payload) -> Result[usize, AnyError] {
    ConnHandle conn = net.connect(uri)?;
    $defer { conn.close(); }                                  # Runs on ANY scope exit (LIFO)
    defer_on_err { telemetry.inc("upload_failed_count"); }    # Runs ONLY when unwinding or returning Err

    $try {
        usize sent = conn.send_all(&payload)?;
        $ret Ok(sent);
    } $catch (IoFailure e) when (e.code().value() == Errc::BrokenPipe) {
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

## 2. Deterministic LIFO Scope Guards (`$defer`, `defer_on_exit`, `defer_on_ok`, `defer_on_err`)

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
    $fn:"dismiss"(mut &self) -> void { self.active = false; }
}
```

## 3. `$noexcept`, Two-Phase `$unwind` ABI & `$panic` / `$recover`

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

$fn:"set_panic_hook"(void hook(const PanicInfo &info)) -> void;
$fn:"take_panic_hook"() -> void(const PanicInfo &info);
$fn:"catch_unwind"[T, F](F work) -> Result[T, PanicPayload];
```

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
$fn:"install_alt_stack"(usize bytes) -> Result[void, SystemError];
```

- **Full Programmable & Custom Interrupt Bridge**: CPU hardware vectors (`#DE`/`#PF`/`#GP`/`#UD`/`#AC`), multi-arch interrupt controllers, top/bottom-half deferral, `CustomInterruptBuilder`, `IsrErrorBridge`, and `InterruptStormBreaker` live in [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts::errors`, error codes `E8201..E8218`).

---

# 8. CONCURRENCY, MULTI-SCALE ROUTINES, PIPELINES & RESILIENCE PATTERNS (`$std::errors::resilience`)

Large-scale systems running thousands of `$routine`, `$micro_routine`, and `$nano_routine` tasks require structured fault containment, backoff retries, circuit breaking, and speculative pipeline rollback.

## 1. Concurrency, Channels & Speculative `$rob` Fault Isolation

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

## 2. Retry Backoff, Jitter, Circuit Breaker & Bulkhead Primitives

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
    $fn:"call"[T, E: Error, F](mut &self, F op) -> Result[T, AnyError];
    $fn:"trip_open"(mut &self) -> void;
    $fn:"reset"(mut &self) -> void;
}

$struct: BulkheadGuard {
    $field: uint32 max_concurrent;
    $fn:"acquire"(&self, uint64 timeout_ms) -> Result[BulkheadPermit, TimeoutError];
}
```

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
        loop {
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

---

# 10. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## 1. Error Propagation & Two-Phase Unwind FSM (`error_propagation_and_unwind_fsm`)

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

## 2. Circuit Breaker Resilience FSM (`circuit_breaker_fault_fsm`)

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

## 3. Worker Pool Supervisor Recovery FSM (`supervisor_worker_recovery_fsm`)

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

---

# 11. COMPLETE EXPORT DECLARATIONS (`$export`)

Exports every type, exception class, trait, enum, function, `$@` decorator, custom-builder primitive (Section 12), and `$stmac` driver under `$std::errors`:

```vetra
$export: {
    $enum:   { DiagnosticSeverity, BacktraceStatus, Infallible, Option, Result, Expected, Errc, VmemErrc, ScopeExitTrigger, SignalKind, SupervisionPolicy, ChannelError, BackoffKind, JitterKind },
    $trait:  { Error, FromError },
    $struct: { SourceLocation, SourceSpan, SymbolInfo, StackFrame, Backtrace, FixItSuggestion, DiagnosticReport, AnyError, ErrorChain, WithContext, Unexpected, ExceptionPtr, ErrorCode, ErrorCondition, ScopeGuard, PanicPayload, PanicInfo, DeadLetterEnvelope, RetryPolicy, CircuitBreakerConfig, CircuitBreaker, BulkheadGuard, CustomErrorBuilder, FaultInjector, ShardQueryError, PaymentDeclinedError, NonParametricContainerError, PplStaticViolationError, GradientPathCutError, PplMlDlCollisionError, UnfrozenMlInPplError, GradientOverflowNanError, SyntheticGradDivergenceError, UnsupportedAlgorithm, InvalidTag, InvalidSignature, InvalidToken, InvalidKey, InvalidUnwrap, AlreadyFinalized, AlreadyUpdated, NotYetFinalized, X509VerificationError, InternalError, SSLError, SSLZeroReturnError, SSLWantReadError, SSLWantWriteError, SSLSyscallError, SSLEOFError, SSLCertVerificationError, CertificateError, OpenSslError, WantX509LookupError, X509StoreContextError, ExtensionNotFound, AttributeNotFound, DuplicateExtension, UnsupportedGeneralNameType, RequestException, HttpStatusError, TooManyRedirects, CurlFingerprintError, WebDriverException, TimeoutException, NoSuchElementException, StaleElementReferenceException, PlaywrightError, PlaywrightTimeoutError, DropItem, IgnoreRequest, CrawlError, SocketTimeoutError, ScapyInterfaceError, SSHException, AuthenticationException, NetmikoTimeoutException, NapalmMergeConfigException, NetconfRpcError, DbWarning, DbError, DbInterfaceError, DbDatabaseError, DbDataError, DbOperationalError, DbIntegrityError, DbInternalError, DbProgrammingError, DbNotSupportedError, StaleDataError, NoResultFound, MultipleResultsFound, ObjectDeletedError, PyMongoError, BulkWriteError, DuplicateKeyError, RedisError, WatchError, RedisLockError, CassandraNoHostAvailable, Neo4jError, GraphError, NetworkXNoPath, NetworkXUnfeasible, NetworkXNoCycle, NodeNotFound, EdgeNotFound, AmbiguousSolution, CycleDetectedError, NegativeCycleError, TreeBalanceViolation, HeapUnderflowError, DisjointSetOutOfBounds, MerkleProofVerificationError, NonPlanarGraphError, GraphFormatParseError, TreeSerializationError, $state_err_normal_exec, $state_err_raised, $state_err_phase1_search, $state_err_phase2_cleanup, $state_err_caught_handled, $state_err_abort_terminate, $state_cb_closed, $state_cb_open, $state_cb_half_open, $state_sup_healthy, $state_sup_trapped, $state_sup_dlq_routed, $state_sup_restarted, $state_sup_escalated },
    $obj:    { Exception, LedgerCommitException, QuorumLostException, BadException, NestedException, LogicError, InvalidArgument, DomainError, LengthError, OutOfRange, RuntimeError, RangeError, OverflowError, UnderflowError, SystemError, IoFailure, FilesystemError, FutureError, FormatError, RegexError, ArithmeticError, TimeoutError, CancelledError, BadAlloc, BadArrayNewLength, BadCast, BadTypeId, BadOptionalAccess, BadVariantAccess, BadAnyCast, BadFunctionCall, BadWeakPtr, ErrorCategory, HardwareFault, CustomErrorCategory },
    $fn:     { try_collect, current_exception, rethrow_exception, make_exception_ptr, throw_with_nested, rethrow_if_nested, uncaught_exceptions, set_terminate, get_terminate, terminate, generic_category, system_category, iostream_category, future_category, vmem_category, net_category, make_error_code, make_error_condition, last_os_error, from_errno, from_win32_error, from_ntstatus, set_panic_hook, take_panic_hook, catch_unwind, run_in_trap_guard, install_alt_stack, assert_ok, assert_err, assert_throws, assert_panics },
    $dec:    { NoThrow, Catch, Recover, Retry, CircuitBreaker, Timeout, MapError, Context, PanicToResult, DeriveError, ErrorCodePrefix },
    $stmac:  { error_propagation_and_unwind_fsm, circuit_breaker_fault_fsm, supervisor_worker_recovery_fsm }
}
```

---

# 12. BUILDING CUSTOM ERRORS & EXCEPTIONS (`$std::errors::custom`)

Production libraries and applications construct domain-specific errors and exceptions using five composable idioms plus builder utilities (`CustomErrorBuilder`, `CustomErrorCategory`, `$@ DeriveError`), all integrating automatically with `?`, `AnyError`, `$try`/`$catch`, and structured diagnostics.

## 1. Custom Domain Error Enum + `$trait: FromError` (`?` Auto-Lifting)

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
        if (ec.value() == Errc::TimedOut) { $ret AuthError::BackingStoreDown; }
        $ret AuthError::InvalidCredentials;
    }
}
```

## 2. Rich Payload Struct Errors & Causal Wrapping (`CustomErrorBuilder`)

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
    $fn:"code"(&self) -> i32 { $ret 7201; }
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

## 3. Authoring Custom Subclassed Exceptions (`$cls` Inheritance & Nested Causes)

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
            $message: "Consensus quorum timed out during commit";
            $loc: SourceLocation::current();
            $ledger_epoch: epoch;
            $ack_count: 1;
            $required_count: 3;
        });
    }
}
```

## 4. Custom `ErrorCategory` Singleton (`CustomErrorCategory`)

Bind domain numeric error codes cleanly into `<system_error>` (`ErrorCode` / `ErrorCondition`) with static singleton address equality:

```vetra
$cls: ($name <- "CustomErrorCategory"; $parent <- "ErrorCategory") {
    $attr: domain_name: str;
    $method: "name"() -> str { $ret $ins.domain_name; }
    $method: "message"(i32 code_val) -> String;
    $method: "default_error_condition"(i32 code_val) -> ErrorCondition;
}

$global static CustomErrorCategory PAYMENT_CAT = CustomErrorCategory { $domain_name: "payment_gateway"; };

$fn:"payment_category"() -> &ErrorCategory { $ret &PAYMENT_CAT; }
```

## 5. Declarative Boilerplate Generation (`$@ DeriveError`, `$@ ErrorCodePrefix`)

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

## 6. End-to-End Multi-Layer Custom Error & Exception Translation Example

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
            $error_id: "LEDGER_COMMIT_FAIL";
            $severity: DiagnosticSeverity::Critical;
            $headline: String::from(ex.what());
            $primary_span: None;
            $notes: Vec::from(["Epoch commit aborted safely with zero memory leaks"]);
            $suggestions: Vec::new();
            $backtrace: ex.backtrace().cloned();
        };
    }
    $ret DiagnosticReport {
        $error_id: "OK";
        $severity: DiagnosticSeverity::Info;
        $headline: String::from("Committed");
        $primary_span: None;
        $notes: Vec::new();
        $suggestions: Vec::new();
        $backtrace: None;
    };
}
```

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
| **Hardware Trap / Panic**        | `E5000..E5999` + `E8200..E8299` + `E9700..E9899` | Two-phase CFI unwind or `$Supervisor` DLQ                                                                                                                                                                                                                                                                                 | Isolated per `$routine` worker                                                                                                                                                              |

## 7. Parametric Training Container, `$ppl`, Hybrid ML+DL & Weights Update Error Definitions (`E6001..E6007`)

```vetra
$struct: NonParametricContainerError   { u32 code <- 6001u; str error_id <- "E6001"; str container_kind; str symbol_name; str message; }
$struct: PplStaticViolationError       { u32 code <- 6002u; str error_id <- "E6002"; str pipeline_name; str non_static_symbol; str message; }
$struct: GradientPathCutError          { u32 code <- 6003u; str error_id <- "E6003"; str node_id; str reason; str message; }
$struct: PplMlDlCollisionError         { u32 code <- 6004u; str error_id <- "E6004"; str ml_symbol; str dl_symbol; str message; }
$struct: UnfrozenMlInPplError          { u32 code <- 6005u; str error_id <- "E6005"; str estimator_name; str state_name; str message; }
$struct: GradientOverflowNanError      { u32 code <- 6006u; str error_id <- "E6006"; str layer_name; float64 grad_scale; str message; }
$struct: SyntheticGradDivergenceError  { u32 code <- 6007u; str error_id <- "E6007"; str critic_stage_id; float64 critic_mse; str message; }
```

## 8. Cryptographic & X.509 Verification Error Definitions (`E7001..E7011`, PyCA Parity)

```vetra
$struct: UnsupportedAlgorithm  { u32 code <- 7001u; str error_id <- "E7001"; str reason; str message; }
$struct: InvalidTag            { u32 code <- 7002u; str error_id <- "E7002"; str message; }
$struct: InvalidSignature      { u32 code <- 7003u; str error_id <- "E7003"; str message; }
$struct: InvalidToken          { u32 code <- 7004u; str error_id <- "E7004"; str message; }
$struct: InvalidKey            { u32 code <- 7005u; str error_id <- "E7005"; str message; }
$struct: InvalidUnwrap         { u32 code <- 7006u; str error_id <- "E7006"; str message; }
$struct: AlreadyFinalized      { u32 code <- 7007u; str error_id <- "E7007"; str message; }
$struct: AlreadyUpdated        { u32 code <- 7008u; str error_id <- "E7008"; str message; }
$struct: NotYetFinalized       { u32 code <- 7009u; str error_id <- "E7009"; str message; }
$struct: X509VerificationError { u32 code <- 7010u; str error_id <- "E7010"; str message; }
$struct: InternalError         { u32 code <- 7011u; str error_id <- "E7011"; str message; }
```

## 9. SSL/TLS, `pyOpenSSL` & X.509 Extension Error Definitions (`E7101..E7115`)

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

## 10. HTTP Clients, Browser Automation, Crawling & Network Automation Error Definitions (`E7201..E7220`)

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

## 11. Database, PEP 249 DB-API 2.0, ORM/ODM & NoSQL Driver Error Definitions (`E8001..E8022`)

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

## 12. Graphs, Trees, Constraints & Store Format Error Definitions (`E8101..E8116`)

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

## 13. Hardware, Software & Programmable Interrupt Error Definitions (`E8201..E8218`)

See [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts::errors`) for full CPU vector-to-`HardwareFault` dispatch tables, `IsrErrorBridge`, and `InterruptStormBreaker`:

```vetra
$struct: InvalidVectorError        { u32 code <- 8201u; str error_id <- "E8201"; u32 vector_id; str arch; str message; }
$struct: VectorCollisionError      { u32 code <- 8202u; str error_id <- "E8202"; u32 vector_id; str existing_owner; str message; }
$struct: PrivilegeViolationError   { u32 code <- 8203u; str error_id <- "E8203"; u8 required_ring; u8 actual_ring; str message; }
$struct: IrqMaskTimeoutError       { u32 code <- 8204u; str error_id <- "E8204"; u32 vector_id; u64 timeout_ns; str message; }
$struct: DoubleFaultTrap           { u32 code <- 8205u; str error_id <- "E8205"; u64 err_code; u64 rsp; str message; }
$struct: SpuriousInterruptError    { u32 code <- 8206u; str error_id <- "E8206"; u32 vector_id; u32 cpu_id; str message; }
$struct: InterruptStormError       { u32 code <- 8207u; str error_id <- "E8207"; u32 vector_id; u64 observed_hz; u64 limit_hz; str message; }
$struct: NonMaskableFault          { u32 code <- 8208u; str error_id <- "E8208"; u32 source_flags; str message; }
$struct: IsrReentrancyViolation    { u32 code <- 8209u; str error_id <- "E8209"; u32 vector_id; u32 depth; str message; }
$struct: IsrHeapAllocForbidden     { u32 code <- 8210u; str error_id <- "E8210"; u32 vector_id; str alloc_site; str message; }
$struct: ControllerNotInitialized  { u32 code <- 8211u; str error_id <- "E8211"; str controller_name; str message; }
$struct: InterruptStackOverflow    { u32 code <- 8212u; str error_id <- "E8212"; u8 ist_slot; u64 stack_ptr; str message; }
$struct: InterruptHandlerPanic     { u32 code <- 8213u; str error_id <- "E8213"; u32 vector_id; str panic_msg; str message; }
$struct: SoftIrqQueueFull          { u32 code <- 8214u; str error_id <- "E8214"; u32 vector_id; u32 capacity; str message; }
$struct: NestedExceptionTrap       { u32 code <- 8215u; str error_id <- "E8215"; u32 outer_vec; u32 inner_vec; str message; }
$struct: EoiSequenceError          { u32 code <- 8216u; str error_id <- "E8216"; u32 vector_id; str message; }
$struct: AffinityInvalidError      { u32 code <- 8217u; str error_id <- "E8217"; u32 cpu_mask; str message; }
$struct: HardwareIrqFault          { u32 code <- 8218u; str error_id <- "E8218"; u32 vector_id; u64 raw_status; str message; }
```

## 14. Unified Virtual Memory Compaction, `__vetragot__` Security, Host Singleton, Clone Scaling, ECC & Checkpoint Errors (`E8301..E8317`)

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

# 14. THREAD-SAFETY, MEMORY OWNERSHIP, PARITY & TEST GUIDANCE (`$std::errors`)

## 1. Thread-Safety & Memory Ownership

- **`Result[T, E]` / `Option[T]` / `Expected[T, E]`**: value types (`Copy` when `T` and `E` are `Copy`); zero heap allocation, zero synchronization overhead.
- **`ErrorBox` (`$dyn Error`)**: `Send + Sync` when constructed from thread-safe errors; causal chain nodes are reference-counted (`Arc`-backed in `$vmem.$tier2_dram`) so cloning an `ExceptionPtr` across threads (`Promise.set_exception` -> `Future.get`) is `O(1)` and lock-free.
- **`ErrorCategory` singletons**: immutable `.rodata` descriptors (`'static`, `Send + Sync`); identity comparison is pointer-equal (`O(1)`).
- **`CircuitBreaker` & `Bulkhead`**: lock-free `Atomic[u64]` state transitions (`Closed` / `Open` / `HalfOpen`) and semaphore counters; safe for concurrent use across `$worker_pool` threads without external locks.

## 2. Performance & Platform Notes

- **Zero-cost happy path**: `Result[T, E]` + `?` uses register return + branch-predicted flag check (0 heap allocations, 0 unwind table lookups). Two-phase `$unwind` uses zero-cost `.eh_frame` (Itanium ABI on Linux/macOS) or `.pdata`/SEH (Windows x64) tables so non-throwing `$try` blocks execute with 0 instructions of setup overhead.
- **No-unwind baremetal profile (`-baremetal`)**: `$panic` aborts or jumps to the registered `$interrupt` trap vector; `Result[T, E]` remains 100% functional with zero runtime dependency.

## 3. Parity with Other Standard Libraries & Test Guidance

| Feature | C | C++23 | Python | Rust | Java | Vetra (`$std::errors`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Algebraic error | `errno` / return code | `std::expected<T, E>` | `None` / union | `Result<T, E>` | `Optional<T>` | `Result[T, E]`, `Expected[T, E]` |
| Error propagation | `if (err) goto cleanup;` | `co_return` / throw | `raise` / `try-except` | `?` operator | `throws` / `try-catch` | `?` / `$try` + `$defer` |
| System error codes | `<errno.h>` | `<system_error>` | `OSError` | `std::io::Error` | `IOException` | `Errc`, `ErrorCode`, `ErrorCategory` |
| Cross-thread exception | – | `std::exception_ptr` | `Future.exception()` | `Box<dyn Error + Send>` | `ExecutionException` | `ExceptionPtr`, `ErrorBox` |

- **Test guidance**: verify `$defer` LIFO execution order under normal return, `?` early return, and `$panic` unwind; test `Promise.set_exception` transferring `ExceptionPtr` across OS threads; inject `Errc::EINTR` / `EAGAIN` in retry-backoff tests to validate jittered exponential backoff.
