# ERRORS, EXCEPTIONS & HANDLING STANDARD LIBRARY ($std::errors)

- **NOTE**: This specification defines the complete, exhaustive, end-to-end **Errors, Exceptions & Handling Standard Library** (`$std::errors`, `$default` scope). It unifies zero-cost algebraic errors (`Result[T, E]`, `Option[T]`, `Expected[T, E]`), `?` / `$try` monadic propagation, structured error chaining & backtraces, full C++ standard exception & `<system_error>` hierarchies, `$try`/`$catch`/`$finally`/`$defer` control flow, two-phase `$unwind` ABI, `$panic`/`$recover`, hardware & signal traps, multi-scale `$routine`/`$rob` supervision, resilience combinators (`Retry`, `CircuitBreaker`, `Bulkhead`), `$@` error decorators, and **custom error/exception authoring** (`$std::errors::custom`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & DUAL ERROR MODEL (`$std::errors`)

Vetra natively bridges **recoverable algebraic return values**, **structured zero-happy-path-cost exceptions**, and **fail-fast panic isolation** through one coherent runtime contract:

| Sub-Namespace | Primary Responsibility | Runtime Cost (Happy Path) | Primary `$vmem` Tier Affinity |
| :--- | :--- | :--- | :--- |
| **`$std::errors::core`** | `$trait: Error`, `AnyError`, `ErrorChain`, `WithContext`, `Backtrace`, `DiagnosticReport` | `0` instructions unless `Err` constructed | `$vmem.$tier0_cache` / `.rodata` |
| **`$std::errors::algebraic`** | `Result[T, E]`, `Option[T]`, `Expected[T, E]`, `Unexpected[E]`, `FromError`, combinators | Zero heap allocation; inline discriminated tag | Registers / Stack |
| **`$std::errors::exceptions`** | Full C++ `<exception>` & `<stdexcept>` + specialized domain exception classes | Zero instructions on happy path (table-driven CFI) | Thread Unwind Arena / `$tier2_dram` |
| **`$std::errors::system`** | `<system_error>` `Errc` taxonomy, `ErrorCategory`, `ErrorCode`, OS & `$vmem` fault codes | Packed `i32` + `.rodata` singleton pointer (`16 B`) | Registers / `.rodata` |
| **`$std::errors::handling`** | `$try`, `$catch`, `$finally`, `$defer`, `$throw`, `$noexcept`, `$unwind`, `$panic`, `$recover` | Zero setjmp; DWARF `.eh_frame` / Windows SEH | Stack / `.eh_frame` |
| **`$std::errors::traps`** | Signal-safe (`SIGSEGV`, `SIGFPE`, `SIGILL`, `SIGBUS`) & GPU fault-ring traps | Pre-registered OS alt-stack handler only | Kernel Trap Frame / `$tier0_cache` |
| **`$std::errors::resilience`** | `$routine`/`$worker_pool` supervisors, `$rob` squashing, `RetryPolicy`, `CircuitBreaker`, `Bulkhead` | Lock-free atomic state counters | `$vmem.$tier0_cache` (64B cache-line) |
| **`$std::errors::decorators`** | `$@ NoThrow`, `$@ Catch`, `$@ Retry`, `$@ CircuitBreaker`, `$@ Timeout`, `FaultInjector` | Compile-time AST hook inline expansion | Compile-time / Stack |
| **`$std::errors::custom`** | Custom domain `$enum`/`$struct` errors, `$cls` exception inheritance, `$@ DeriveError`, custom categories | Matches native error/exception costs | Registers / Stack / Arena |

## 1. Error Handling Strategy Matrix
1. **Expected Recoverable Domain Failures** (`file not found`, `validation failure`, `timeout`) -> Return `Result[T, E]` or `Expected[T, E]` and compose with `?`, `$try`, and combinators.
2. **Deep Call-Stack Abort / C++ Interop / Resource Exhaustion** (`parse tree abort`, `OutOfRange`, `BadAlloc`, FFI boundaries) -> `$throw` typed `$cls` subclasses of `Exception` caught via `$try`/`$catch`/`$finally` and `$defer`.
3. **Invariant Bugs & Memory Corruption** (`divide by zero`, `unwrap()` on `None`, `$borrow_checker` runtime trap) -> `$panic(...)`, isolated at `$routine` / `$worker_pool` boundaries via `$recover` or terminated via `-C panic=abort`.

---

# 2. CORE ERROR TRAIT, DYNAMIC CHAINING & DIAGNOSTICS (`$std::errors::core`)

Every standard and user-defined error implements `$trait: Error` so stack traces, causal chains, formatting, and telemetry extractors operate uniformly without reflection bottlenecks.

```vetra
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

| Class Name | Parent Class | Trigger / Standard Library Source |
| :--- | :--- | :--- |
| **`Exception`** | *(Root)* | Base polymorphic exception carrying message, `SourceLocation`, and optional `Backtrace` |
| **`BadException`** | `Exception` | Violation of dynamic exception specification or mismatched nested exception handler |
| **`NestedException`** | *(Mixin / Parentable)* | Wraps captured `ExceptionPtr` for multi-layer exception causal chaining (`throw_with_nested`) |
| **`LogicError`** | `Exception` | Violation of static preconditions or caller contracts |
| **`InvalidArgument`** | `LogicError` | Null, empty, NaN, or structurally invalid caller input |
| **`DomainError`** | `LogicError` | Mathematical input outside defined domain (`sqrt(-1.0)`, `acos(2.0)`) |
| **`LengthError`** | `LogicError` | Exceeding `max_size()` in `Vector`, `String`, `SmallVec`, `FlatMap` |
| **`OutOfRange`** | `LogicError` | Checked bounds failure in `.at(idx)`, `BitSet::test()`, `Span::subspan()` |
| **`RuntimeError`** | `Exception` | Condition detectable only during dynamic program execution |
| **`RangeError`** | `RuntimeError` | Computed value unrepresentable in target domain |
| **`OverflowError`** | `RuntimeError` | Arithmetic / buffer capacity overflow |
| **`UnderflowError`** | `RuntimeError` | Floating-point subnormal or stack underflow |
| **`SystemError`** | `RuntimeError` | OS/Kernel error carrying `ErrorCode` (`ec`) |
| **`IoFailure`** | `SystemError` | Stream read/write/seek failure (`std::ios_base::failure`) |
| **`FilesystemError`** | `SystemError` | Path-aware VFS/NVMe failure carrying `path1` and optional `path2` |
| **`FutureError`** | `LogicError` | Broken promise, already retrieved `Future`, invalid shared state |
| **`FormatError`** | `RuntimeError` | Invalid format specifier string in `$std::format` |
| **`RegexError`** | `RuntimeError` | Malformed regex pattern or NFA backtracking explosion (`regex-parser-engine`) |
| **`FlowchartParseError`** | `RuntimeError` | Syntax collision, unclosed Mermaid/DSL shape, Tarjan unguarded cycle, `$jump` borrow violation, or variant port divergence (`flowchart-parser-engine`) |
| **`ArithmeticError`** | `RuntimeError` | Integer divide by zero, FP invalid operation, checked overflow |
| **`TimeoutError`** | `RuntimeError` | Deadline exceeded on `$chan`, `$select`, `Mutex::try_lock_for`, RPC |
| **`CancelledError`** | `RuntimeError` | Cooperative cancellation token triggered on `$routine` / `$async` task |
| **`BadAlloc`** | `Exception` | Allocator / `$vmem` tier exhaustion during allocation |
| **`BadArrayNewLength`** | `BadAlloc` | Negative or overflowing dynamic array size passed to `$new` |
| **`BadCast`** | `Exception` | Invalid checked polymorphic downcast (`dyn_cast` / RTTI mismatch failure) |
| **`BadTypeId`** | `Exception` | Null polymorphic pointer dereference inside `$typeid(...)` inspection |
| **`BadOptionalAccess`** | `Exception` | Calling `.value()` on empty `Option[T]` (`None`) |
| **`BadVariantAccess`** | `Exception` | Accessing inactive alternative of `$std::util::Variant` |
| **`BadAnyCast`** | `BadCast` | Type mismatch in `$std::util::any_cast[T](&any)` |
| **`BadFunctionCall`** | `Exception` | Invoking an empty `$std::util::Function` wrapper |
| **`BadWeakPtr`** | `Exception` | Constructing `SharedPtr` directly from an expired `WeakPtr` |

```vetra
$cls: ($name <- "Exception") {
    $attr: message: String;
    $attr: loc: SourceLocation;
    $attr: bt: Option[Backtrace];

    $method: "what"() -> StringView { ret $ins.message.as_view(); }
    $method: "location"() -> SourceLocation { ret $ins.loc; }
    $method: "backtrace"() -> Option[&Backtrace] { ret $ins.bt.as_ref(); }
}

$cls: ($name <- "BadException"; $parent <- "Exception") {}

$cls: ($name <- "NestedException") {
    $attr: inner: ExceptionPtr;
    $method: "nested_ptr"() -> ExceptionPtr { ret $ins.inner; }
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
    $method: "code"() -> ErrorCode { ret $ins.ec; }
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
$enum: VmemErrc : i32 {
    Tier0CacheExhausted  = 4001,
    Tier1VramExhausted   = 4002,
    Tier2DramExhausted   = 4003,
    Tier3NvramFault      = 4004,
    Tier5StorageIoFault  = 4005,
    CapabilityTokenRevoked = 4010,
    BorrowAliasViolation = 4011,
    UnalignedTierAccess  = 4012,
    DmaFenceTimeout      = 4013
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

    $fn:"value"(&self) -> i32 { ret self.val; }
    $fn:"category"(&self) -> &ErrorCategory { ret *self.cat; }
    $fn:"message"(&self) -> String { ret self.cat.message(self.val); }
    $fn:"default_error_condition"(&self) -> ErrorCondition;
    $fn:"is_error"(&self) -> bool { ret self.val != 0; }
    $fn:"clear"(mut &self) -> void { self.val = 0; }
}

$struct: ErrorCondition {
    $field: i32 val;
    $field: *const ErrorCategory cat;

    $fn:"value"(&self) -> i32 { ret self.val; }
    $fn:"category"(&self) -> &ErrorCategory { ret *self.cat; }
    $fn:"message"(&self) -> String { ret self.cat.message(self.val); }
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
        ret Ok(sent);
    } $catch (IoFailure e) when (e.code().value() == Errc::BrokenPipe) {
        log_warn("Transient broken pipe during upload: ", e.what());
        $rethrow;
    } $catch (SystemError | TimeoutError e) {
        ret Err(AnyError::new(e).context("network transport failure"));
    } $catch (...) {
        ExceptionPtr unknown = current_exception();
        log_error("Unexpected exception captured cleanly.");
        ret Err(AnyError::msg("unknown exception").context(uri));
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

| Signal / Fault | Native Enum Variant | Platform Equivalent | Recoverability |
| :--- | :--- | :--- | :--- |
| **`SIGSEGV`** | `SignalKind::SegFault` | Win32 `STATUS_ACCESS_VIOLATION` | Guarded via `$trap_guard` sandbox |
| **`SIGFPE`** | `SignalKind::FloatingPoint` | Win32 `STATUS_INT_DIVIDE_BY_ZERO` / FP Invalid | Recoverable via `ArithmeticError` |
| **`SIGILL`** | `SignalKind::IllegalInstruction` | Win32 `STATUS_ILLEGAL_INSTRUCTION` | Fatal unless JIT probe sandboxed |
| **`SIGBUS`** | `SignalKind::BusAlignment` | Win32 `STATUS_DATATYPE_MISALIGNMENT` | Recoverable inside mmap/DMA probe |
| **`SIGPIPE`** | `SignalKind::BrokenPipe` | Socket peer close | Masked by default -> returns `Errc::BrokenPipe` |
| **`SIGABRT`** | `SignalKind::Abort` | Process `abort()` | Crash telemetry flush only |
| **`STACK_OVERFLOW`** | `SignalKind::StackOverflow` | Win32 `STATUS_STACK_OVERFLOW` | Handled on pre-allocated alt-stack + red-zone |

```vetra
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

$enum: ChannelError : uint8 {
    Closed       = 1,
    Full         = 2,
    Empty        = 3,
    Disconnected = 4,
    Poisoned     = 5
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

| Decorator | Signature / Parameters | Compile-Time Transformation |
| :--- | :--- | :--- |
| **`$@ NoThrow`** | `$@ NoThrow` | Asserts `$noexcept` on function; compiler rejects uncovered throwing calls |
| **`$@ Catch(handler)`** | `$@ Catch(on_io_err)` | Wraps body in `$on_error` handler converting/logging caught failures |
| **`$@ Recover(fallback)`** | `$@ Recover(default_val)` | Traps panics & exceptions inside `$recover` and returns fallback value |
| **`$@ Retry(policy)`** | `$@ Retry(max_attempts: 3, backoff: ExponentialBackoff)` | Wraps `$around` loop retrying transient `Error::is_transient()` failures |
| **`$@ CircuitBreaker(cb)`** | `$@ CircuitBreaker(&payment_cb)` | Gates invocations through lock-free `CircuitBreaker::call` |
| **`$@ Timeout(ms)`** | `$@ Timeout(2500)` | Enforces deadline and raises `TimeoutError` if exceeded |
| **`$@ MapError(fn)`** | `$@ MapError(to_api_error)` | Maps returned `Err(e)` via `$after` transform |
| **`$@ Context(msg)`** | `$@ Context("loading shard manifest")` | Automatically attaches lazy `WithContext` location frame on `Err` |
| **`$@ PanicToResult`** | `$@ PanicToResult` | Wraps body in `catch_unwind` converting `$panic` into `Err(PanicPayload)` |

```vetra
# Custom @Retry decorator definition using flat $dec hooks
$dec: Retry($max_attempts: uint32 = 3, $base_ms: uint64 = 50) {
    $around: {
        uint32 attempt = 0;
        loop {
            $try {
                ret $proceed();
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
    $struct: { SourceLocation, SourceSpan, SymbolInfo, StackFrame, Backtrace, FixItSuggestion, DiagnosticReport, AnyError, ErrorChain, WithContext, Unexpected, ExceptionPtr, ErrorCode, ErrorCondition, ScopeGuard, PanicPayload, PanicInfo, DeadLetterEnvelope, RetryPolicy, CircuitBreakerConfig, CircuitBreaker, BulkheadGuard, CustomErrorBuilder, FaultInjector, ShardQueryError, PaymentDeclinedError, $state_err_normal_exec, $state_err_raised, $state_err_phase1_search, $state_err_phase2_cleanup, $state_err_caught_handled, $state_err_abort_terminate, $state_cb_closed, $state_cb_open, $state_cb_half_open, $state_sup_healthy, $state_sup_trapped, $state_sup_dlq_routed, $state_sup_restarted, $state_sup_escalated },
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
$enum: AuthError : uint16 {
    InvalidCredentials = 4010,
    TokenExpired       = 4011,
    RateLimited        = 4029,
    BackingStoreDown   = 5003
}

$impl: Error for AuthError {
    $fn:"code"(&self) -> i32 { ret (*self) as i32; }
    $fn:"message"(&self) -> String {
        match (self) {
            case AuthError::InvalidCredentials: ret String::from("Invalid credentials provided");
            case AuthError::TokenExpired:       ret String::from("Session token has expired");
            case AuthError::RateLimited:        ret String::from("Authentication rate limit exceeded");
            case AuthError::BackingStoreDown:   ret String::from("Identity backing store unreachable");
        }
    }
    $fn:"is_transient"(&self) -> bool {
        ret (*self == AuthError::RateLimited) || (*self == AuthError::BackingStoreDown);
    }
}

# Automatic `?` conversion from low-level ErrorCode -> AuthError
$impl: FromError[ErrorCode] for AuthError {
    $fn:"from_err"(ErrorCode ec) -> AuthError {
        if (ec.value() == Errc::TimedOut) { ret AuthError::BackingStoreDown; }
        ret AuthError::InvalidCredentials;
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
    $fn:"code"(&self) -> i32 { ret 7201; }
    $fn:"message"(&self) -> String {
        ret format("Shard {} failed executing '{}'", self.shard_id, self.query_name);
    }
    $fn:"source"(&self) -> Option[&dyn Error] {
        if (self.cause.is_some()) { ret Some(self.cause.unwrap().inner.as_ref()); }
        ret None;
    }
    $fn:"is_transient"(&self) -> bool { ret true; }
}
```

## 3. Authoring Custom Subclassed Exceptions (`$cls` Inheritance & Nested Causes)
Subclass `Exception`, `LogicError`, `RuntimeError`, or `SystemError` when consumers handle failures via `$try`/`$catch` polymorphism or cross-language C++ ABI boundaries:

```vetra
$cls: ($name <- "LedgerCommitException"; $parent <- "RuntimeError") {
    $attr: ledger_epoch: uint64;
    $attr: tx_digest: String;

    $method: "what"() -> StringView {
        ret format("LedgerCommitException[epoch={}]: {}", $ins.ledger_epoch, $ins.message).as_view();
    }
    $method: "epoch"() -> uint64 { ret $ins.ledger_epoch; }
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
    $method: "name"() -> str { ret $ins.domain_name; }
    $method: "message"(i32 code_val) -> String;
    $method: "default_error_condition"(i32 code_val) -> ErrorCondition;
}

$global static CustomErrorCategory PAYMENT_CAT = CustomErrorCategory { $domain_name: "payment_gateway"; };

$fn:"payment_category"() -> &ErrorCategory { ret &PAYMENT_CAT; }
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
        VoidResult tx = CustomErrorBuilder::new("E7404", String::from("Replica sync delayed"))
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
        ret DiagnosticReport {
            $error_id: "LEDGER_COMMIT_FAIL";
            $severity: DiagnosticSeverity::Critical;
            $headline: String::from(ex.what());
            $primary_span: None;
            $notes: Vec::from(["Epoch commit aborted safely with zero memory leaks"]);
            $suggestions: Vec::new();
            $backtrace: ex.backtrace().cloned();
        };
    }
    ret DiagnosticReport {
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

| Diagnostic Family | Prefix Range | Handling Tier | Default Build Policy |
| :--- | :--- | :--- | :--- |
| **Algebraic / Borrow / Type** | `E0001..E0999` | Compile-time static rejection | Hard error (`vetrac` abort) |
| **Memory & `$vmem` Tier Faults** | `E1000..E1999` | `Result[T, VmemErrc]` / `BadAlloc` | Recoverable or `MPK` trap |
| **I/O, Filesystem & Net** | `E2000..E3999` | `Result[T, ErrorCode]` / `SystemError` | Recoverable with `$@ Retry` |
| **Domain & Auth Custom** | `E4000..E7999` | `Result[T, DomainErr]` / `AnyError` | Propagated via `?` + `FromError` |
| **Hardware Trap / Panic** | `E9000..E9999` | Two-phase CFI unwind or `$Supervisor` DLQ | Isolated per `$routine` worker |
