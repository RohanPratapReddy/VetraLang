# EXCEPTIONS, STANDARD ERROR HIERARCHY & SYSTEM ERRORS LIBRARY ($std::except)

- **NOTE**: This specification defines the C++ `<exception>`, `<stdexcept>`, and `<system_error>` Exceptions & System Error Standard Library subset (`$std::except`, aliased as `$std::error`) — seamlessly interoperable with algebraic `Result[T, E]`, `?` propagation, `$try`/`$catch`, `$panic`, `$recover`, and zero-cost stack unwinding (`$unwind`). It also carries the Java `Throwable` chaining/suppression model, Python 3.11+ exception groups and notes, and the Rust `Error::source` / `panic` interplay as mappings.
- **NOTE**: For the complete, exhaustive end-to-end Standard Library specification covering all errors, exceptions, handling primitives, hardware traps, resilience patterns, and custom error/exception authoring, see [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) (`$std::errors`). The language rules (Result/`?`, panic strategies, two-phase unwinding, diagnostic catalogue) are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md). Hardware/software interrupts (`InterruptError` `E8201..E8218`, `#DE`/`#PF`/`#GP`/`#UD`/`#AC` -> `HardwareFault` & `Exception`, and `IsrErrorBridge`) integrate seamlessly via [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the six legacy ordinals `ERR_EXC_001`..`ERR_EXC_006` are replaced by the typed `$enum` [`ExceptionError`](#83-error-enum-exceptionerror-e13365e13370) (`E13365..E13370`). `Errc` is the same enum as in `std-errors-and-exceptions-library.md` (shared band `E13000..E13199`, offset mode): the variant list below is the complete one. The `$try`/`$catch`/`$throw` statement forms are those already used by the std errors library (gap `R2-C5-06`: the conventions list the keywords but do not give a grammar).

## Table of contents

1. Architecture & execution classes
2. Core exception runtime & capture (`<exception>`): 2.1 `Exception`, 2.2 `ExceptionPtr` and cross-thread transfer, 2.3 `terminate`, 2.4 nesting, suppression and groups
3. Standard exception class hierarchy (`<stdexcept>`)
4. Platform-independent system error categories (`<system_error>`): 4.1 `Errc`, 4.2 categories/codes/conditions, 4.3 OS adapters
5. Formal state machine: zero-cost unwind & recovery (`$stmac`)
6. Export declarations (`$export`)
7. Practical interop examples
8. Extended API reference: signatures (8.1), contracts (8.2), `ExceptionError` (8.3), thread-safety & tiers (8.4), parity (8.5), migration (8.6), tests (8.7)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Integration Mechanism |
| :--- | :--- | :--- | :--- |
| **`$std::except::core`** | `<exception>` | `Exception`, `NestedException`, `ExceptionPtr`, `BadException`, `current_exception`, `rethrow_exception`, `make_exception_ptr`, `uncaught_exceptions`, `panicking`, `TerminateHandler` | `$try` / `$catch` + `$unwind` |
| **`$std::except::stdexcept`** | `<stdexcept>` | `LogicError`, `InvalidArgument`, `DomainError`, `LengthError`, `OutOfRange`, `RuntimeError`, `RangeError`, `OverflowError`, `UnderflowError` (+ the domain exceptions of the errors library) | Typed Catch & `Result[T, E]` |
| **`$std::except::system_error`** | `<system_error>` | `ErrorCategory`, `ErrorCode`, `ErrorCondition`, `SystemError`, `Errc`, `generic_category()`, `system_category()` | OS `errno` / Kernel Status |

## 1.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** (synchronous, never parks) | construction of any exception object, `what`/`location`/`backtrace`, `ErrorCode`/`ErrorCondition` methods, `make_error_code`, `current_exception`, `make_exception_ptr`, `uncaught_exceptions` | pure CPU; no lock; capture of a backtrace is lazy (section 2.1) and `COMPUTE` at `~1-4 us` per 32 frames |
| **SYNC-GATE** | `throw` / `rethrow_exception` / `terminate`: the two-phase unwind is a *synchronous non-returning transfer* of control (error-handling 2.4: "SYNC by nature, not a blocking API"); under `-C panic=abort` the transfer is a trap | not one of the Hyper-Async gates (no ISR ack, page-table commit, strict durability fence): it never parks the routine; the *consequences* of an unhandled exception in a `$routine` (supervisor respawn, `$tc.dead_letter_ch`) are ASYNC |
| **ASYNC** | an exception leaving an `$async $fn` is delivered to the awaiter as `Err(PanicPayload)` / the typed exception through `$handle[T]`; `ExceptionPtr` transfer between routines uses a `$chan` send | nothing blocks the OS thread |

## 1.2 Choosing between exceptions and `Result`

Vetra's primary error model is `Result[T, E]` with band-mapped `$enum` errors (allocation-free); the exception hierarchy exists for (a) interop with C++/Java/Python style libraries that throw, (b) conditions that cannot sensibly be threaded through every return type (constructors, `$drop`-adjacent code, deeply nested callbacks), and (c) the `$panic` payload path. Rule of thumb from the conventions: if a failure is expected more often than about once per `10^4` calls use `Result`; exceptions cost `0.5-2 us` per frame on the throw path and zero on the happy path.

---

# 2. CORE EXCEPTION RUNTIME & CAPTURE (`<exception>`)

## 2.1 `Exception`

```vetra
$cls: ($name <- "Exception") {
    $attr: message: String;
    $attr: source_loc: SourceLocation;
    $attr: bt: Option[Backtrace];                 # lazily captured; None when LG_BACKTRACE=0

    $method: "what"() -> StringView;
    $method: "location"() -> SourceLocation;
    $method: "backtrace"() -> Option[&Backtrace];
    $method: "cause"() -> Option[&Exception];     # direct cause (Java getCause, Python __cause__)
    $method: "notes"() -> &$list[String];         # Python 3.11 add_note(); printed after the message
    $method: "add_note"(String note) -> void;
    $method: "add_suppressed"(ExceptionPtr s) -> void;     # Java Throwable.addSuppressed; see 2.4
    $method: "suppressed"() -> &$list[ExceptionPtr];
    $method: "with_cause"(ExceptionPtr c) -> $self;        # Python `raise ... from c`
    $method: "code"() -> i32;                      # registry code when the exception wraps an @error_band enum, else 0
    $method: "type_info"() -> &TypeInfo;           # $typeid(*self)
}

$cls: ($name <- "BadException"; $parent <- "Exception") {}

$cls: ($name <- "NestedException") {
    $attr: inner_ptr: ExceptionPtr;
    $method: "nested_ptr"() -> ExceptionPtr;
    $method: "rethrow_nested"() -> void;
}
```
`SourceLocation` is `{ file_path: str, line_no: u32, column_no: u32, function_name: str }`, filled with the call site by the `$source_location` intrinsic (not by the exception constructor). Backtrace capture is controlled by `LG_BACKTRACE` (`0` off, `1` raw frames, `full` symbolicated); with it off, `backtrace()` is `None` and construction costs one allocation of the message only. An exception object is a normal `$cls` value: it lives in `$tier2_dram`, is moved (not copied) into the unwinder, and is destroyed by the handler that finishes handling it.

## 2.2 `ExceptionPtr` and cross-thread transfer

```vetra
$struct: ExceptionPtr {
    $field: *void opaque_unwind_obj;               # atomically ref-counted handle to the heap exception object
    $fn:"is_null"() -> bool;
    $fn:"type_info"() -> Option[&TypeInfo];        # dynamic type of the held exception
    $fn:"clone"() -> ExceptionPtr;                 # atomic ref-count increment, no copy of the exception
}

$fn:"current_exception"() -> ExceptionPtr;
$fn:"rethrow_exception"(ExceptionPtr p) -> void;
$fn:"make_exception_ptr"[E](E err_obj) -> ExceptionPtr;
$fn:"uncaught_exceptions"() -> i32;
$fn:"panicking"() -> bool;                         # analogue of Rust thread::panicking; true while a panic unwinds this routine
$fn:"set_terminate"(void handler()) -> void();
$fn:"get_terminate"() -> void();
$fn:"terminate"() -> void;
```
`current_exception()` returns a non-null pointer only inside a `$catch` handler (or a function called from one); anywhere else it is null (`is_null() == true`). `make_exception_ptr[E](e)` never throws (it moves `e` onto the heap; allocation failure `$panic`s as for any allocation). A pointer may be sent over a `$chan` and rethrown on another `$routine`; the rethrow preserves the dynamic type, `what()`, `location()` and `backtrace()` (the backtrace is that of the *original* throw site).

## 2.3 `terminate` and handlers

- `terminate()` calls the installed handler (`set_terminate`); the default handler prints `terminate called after throwing an instance of '<type name>'` + `what()` (if an exception is current) and `abort`s. It is called when: no handler matches in phase 1 of unwinding (before any destructor ran, so the core dump keeps the leaf frame), an exception escapes a `$noexcept` function *after* phase 1 found no handler up to that boundary, a second exception leaves a `$drop` while the first unwinds (the double-fault rule), or `rethrow_exception(null)` runs in a `$noexcept` context.
- Handlers must not return: a handler that returns is itself a `terminate()` recursion guard hit and the process aborts immediately (no second handler call). `set_terminate(null)` is `ERR_EXC_TERMINATE_HANDLER_NULL`. The handler is stored in an atomic global (`SeqCst` store/`Acquire` load); installing it from several routines is race-free but the last writer wins.
- Under `-C panic=abort`, `$throw` of an exception object calls the terminate handler directly; `$try`/`$catch` bodies still compile (the handlers are dead code). Under `$baremetal`/`--no-exceptions`, `$throw` is a compile error (`E_EXC_UNWIND_DISABLED` class, runtime `ERR_EXC_UNWIND_DISABLED_BAREMETAL` for dynamic `rethrow_exception`).

## 2.4 Nesting, suppression and exception groups

```vetra
$fn:"throw_with_nested"[E](E outer_err) -> void;             # wraps current_exception() inside NestedException (C++11)
$fn:"rethrow_if_nested"(const &Exception ex) -> void;        # re-throws inner ExceptionPtr if ex implements NestedException
$fn:"error_code_equiv"(&ErrorCode ec, &ErrorCondition cond) -> bool;   # cross-category equivalence check

$cls: ($name <- "ExceptionGroup"; $parent <- "Exception") {          # Python 3.11 ExceptionGroup / Java addSuppressed aggregate
    $attr: members: $list[ExceptionPtr];
    $method: "split"(Fn[(&Exception) -> bool] pred) -> Tuple[Option[ExceptionGroup], Option[ExceptionGroup]];   # (matching, rest) preserving structure
    $method: "subgroup"(Fn[(&Exception) -> bool] pred) -> Option[ExceptionGroup];
    $method: "leaf_exceptions"() -> $list[ExceptionPtr];          # flattened
}
```
`Exception` additionally carries `$method: "add_suppressed"(ExceptionPtr s) -> void` (Java `Throwable.addSuppressed`) and `$method: "suppressed"() -> &$list[ExceptionPtr]`; they are listed with the other `Exception` methods in 2.1.
`ExceptionGroup` is the std-exceptions face of the `ErrorGroup` aggregate of the conventions (error-handling 1.9); `$catch (ExceptionGroup g)` handlers use `split` to handle some members and re-raise the rest. `$finally`/`$defer` bodies that throw while an exception is unwinding attach the *new* exception to the in-flight one via `add_suppressed` **only** if it is caught inside the cleanup; an exception *escaping* a `$drop` during unwind is the double-fault `terminate()`.

---

# 3. STANDARD EXCEPTION CLASS HIERARCHY (`<stdexcept>`)

All standard exceptions derive cleanly from `Exception`, organized into **compile-detectable `LogicError`** vs **runtime `RuntimeError`** branches:

| Class Name | Parent Class | Trigger / Semantic Condition |
| :--- | :--- | :--- |
| **`LogicError`** | `Exception` | Violation of logical preconditions or class invariants |
| **`InvalidArgument`** | `LogicError` | Null/malformed argument passed to a function or constructor |
| **`DomainError`** | `LogicError` | Mathematical input outside defined domain (e.g., `sqrt(-1)`) |
| **`LengthError`** | `LogicError` | Attempt to exceed container `max_size()` |
| **`OutOfRange`** | `LogicError` | Bounds violation in `Vector::at()`, `String::at()`, `BitSet::test()` |
| **`RuntimeError`** | `Exception` | Events detectable only during execution |
| **`RangeError`** | `RuntimeError` | Internal calculation result cannot be represented in output type |
| **`OverflowError`** | `RuntimeError` | Arithmetic overflow beyond maximum representable value |
| **`UnderflowError`** | `RuntimeError` | Arithmetic underflow toward subnormal zero |

The complete domain subtree (`SystemError`, `IoFailure`, `FilesystemError`, `FutureError`, `FormatError`, `RegexError`, `ArithmeticError`, `TimeoutError`, `CancelledError`, `BadAlloc`, `BadArrayNewLength`, `BadCast`, `BadTypeId`, `BadOptionalAccess`, `BadVariantAccess`, `BadAnyCast`, `BadFunctionCall`, `BadWeakPtr`, `FlowchartParseError`) is defined once, with its triggers, in [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) section 4; this document owns the C++ `<stdexcept>` core and `SystemError`, and the two sets are the *same classes* (one definition per class: this file re-declares only the `<stdexcept>` base classes shown below for the self-contained reading).

```vetra
$cls: ($name <- "LogicError";      $parent <- "Exception") {}
$cls: ($name <- "InvalidArgument"; $parent <- "LogicError") {}
$cls: ($name <- "DomainError";     $parent <- "LogicError") {}
$cls: ($name <- "LengthError";     $parent <- "LogicError") {}
$cls: ($name <- "OutOfRange";      $parent <- "LogicError") {}

$cls: ($name <- "RuntimeError";    $parent <- "Exception") {}
$cls: ($name <- "RangeError";      $parent <- "RuntimeError") {}
$cls: ($name <- "OverflowError";   $parent <- "RuntimeError") {}
$cls: ($name <- "UnderflowError";  $parent <- "RuntimeError") {}
```

## 3.1 Catching, ordering and matching

- `$catch (T e)` matches when `$typeid(*thrown).is_derived_from($typeid[T])` (the O(1) pre-order interval test of `std-concepts-and-traits-library.md` section 3); handlers are tried top to bottom, so catch the most derived type first. `$catch (Exception e)` is the catch-all for Vetra exceptions; foreign exceptions (C++ `std::exception`, Java `Throwable`, Python `BaseException` through FFI) arrive as `ForeignException { origin: str, message: String }`, a subclass of `Exception`, unless the import was declared `unwind` (conventions: FFI boundaries abort otherwise).
- `$catch` binds by reference to the in-flight object (no slicing, no copy); to keep the exception beyond the handler call `current_exception()` (cheap) or `e.clone_ptr()`.
- A handler that ends normally *handles* the exception: destructors of the unwound frames already ran in phase 2, `uncaught_exceptions()` drops back by one. `$throw;` (bare) rethrows the current exception unchanged (identity, location and backtrace preserved); `$throw e;` throws a *copy-moved* `e` with a new `location()`.
- Exception classes may carry typed payload fields (`TimeoutError.elapsed_ns`, `BadAlloc.requested_bytes`, `FilesystemError.path1/path2`); every payload field is part of the class contract and listed in the errors library.

---

# 4. PLATFORM-INDEPENDENT SYSTEM ERROR CATEGORIES (`<system_error>`)

## 4.1 `Errc`

`Errc` is the portable POSIX/`<system_error>` condition set. It is declared identically in this file and in `std-errors-and-exceptions-library.md` (one enum in two documents, shared band `E13000..E13199`, `discr: "offset"`: registry code = `E13000 + errno`, so `Errc::NoSuchFileOrDirectory` is `E13002`, `Errc::TimedOut` is `E13110`).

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
The values are the Linux/glibc `errno` numbers; macOS/BSD and Windows raw codes differ and are translated by the OS adapters of 4.3, so `Errc` values are **portable condition identities, not raw OS codes**. The set covers the POSIX conditions of C++ `std::errc`; `Success` is the only non-error member. `Errc` is `Copy + Eq + Hash`; a value outside the table is not an `Errc` (conversion from a raw int goes through `from_errno`, which maps unknown codes to `ErrorCode { val, system_category }` and `ERR_EXC_UNKNOWN_SYSTEM_ERRNO` only when a strict mapping is requested).

## 4.2 `ErrorCategory`, `ErrorCode`, `ErrorCondition`, `SystemError`

```vetra
$cls: ($name <- "ErrorCategory") {
    $method: "name"() -> str;                                              # "generic", "system", "vmem", "net", "iostream", "future"
    $method: "message"(i32 condition) -> String;                          # strerror-equivalent (locale-independent English; localisation is a separate layer)
    $method: "default_error_condition"(i32 code) -> ErrorCondition;
    $method: "equivalent"(i32 code, const &ErrorCondition cond) -> bool;
    $method: "equivalent_code"(const &ErrorCode ec, i32 condition) -> bool;
}

$struct: ErrorCode {
    $field: i32 code_val;
    $field: *const ErrorCategory cat_ptr;

    $fn:"value"() -> i32 { $ret code_val; }
    $fn:"category"() -> &ErrorCategory;
    $fn:"message"() -> String;
    $fn:"is_error"() -> bool { $ret code_val != 0; }
    $fn:"clear"() -> void { code_val = 0; }
    $fn:"default_error_condition"() -> ErrorCondition;
    # == compares (category identity, value); == against ErrorCondition uses category.equivalent
}

$struct: ErrorCondition {
    $field: i32 cond_val;
    $field: *const ErrorCategory cat_ptr;
    $fn:"value"() -> i32;
    $fn:"category"() -> &ErrorCategory;
    $fn:"message"() -> String;
}

$cls: ($name <- "SystemError"; $parent <- "RuntimeError") {
    $attr: ec: ErrorCode;
    $method: "code"() -> ErrorCode { $ret $ins.ec; }
}

$fn:"generic_category"() -> &ErrorCategory;
$fn:"system_category"() -> &ErrorCategory;
$fn:"iostream_category"() -> &ErrorCategory;
$fn:"future_category"() -> &ErrorCategory;
$fn:"make_error_code"(Errc e) -> ErrorCode;
$fn:"make_error_condition"(Errc e) -> ErrorCondition;
```
The categories are `.rodata` singletons (`Send + Sync`, address identity is category identity, also across shared objects because each category is registered by name at load and deduplicated). A user category (`CustomErrorCategory`) is declared with `$cls: ... $parent <- "ErrorCategory"` and exposes a `static` accessor returning one `.rodata` instance; two categories with the same `name()` but different addresses are *different* (as in C++).

## 4.3 OS adapters

```vetra
$fn:"last_os_error"() -> ErrorCode;                  # errno (POSIX) / GetLastError (Win32) of the CURRENT routine's last failing syscall, system_category
$fn:"from_errno"(i32 raw_errno) -> ErrorCode;
$fn:"from_win32_error"(u32 win_err) -> ErrorCode;
$fn:"from_ntstatus"(u32 status) -> ErrorCode;
$fn:"errno_to_errc"(i32 raw_errno) -> Option[Errc];  # Some only for the 78 portable conditions
$fn:"win32_to_errc"(u32 win_err) -> Option[Errc];    # ERROR_FILE_NOT_FOUND(2) -> NoSuchFileOrDirectory, ERROR_ACCESS_DENIED(5) -> PermissionDenied, ERROR_ALREADY_EXISTS(183) -> FileExists, WSAECONNRESET(10054) -> ConnectionReset, ...
```
There is **no thread-local `errno` exposed to Vetra code**: syscalls return `Result[T, ErrorCode]` and the FFI shim copies `errno` to a `ErrorCode` at the call edge (error-handling 8). `last_os_error()` is therefore only meaningful immediately after a *foreign* call made inside `$unsafe`. Mappings: `EWOULDBLOCK == EAGAIN` map to the same `Errc`; `ENOTSUP == EOPNOTSUPP` likewise; Windows `ERROR_*`/`WSAE*` and NTSTATUS values map through a static perfect-hash table (`~350` entries) to `Errc` where a portable condition exists, otherwise `ErrorCode` keeps the raw value in `system_category` and compares equal to no `Errc`.

---

# 5. FORMAL STATE MACHINE: ZERO-COST UNWIND & RECOVERY ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_exc_normal_exec     { $id: 0; $name: "EXC_ZERO_COST_HAPPY_PATH"; }
$struct: $state_exc_raised          { $id: 1; $name: "EXC_RAISED_CAPTURED"; $err_code: i32; }
$struct: $state_exc_stack_unwinding { $id: 2; $name: "EXC_TWO_PHASE_UNWINDING"; $frames_popped: uint32; }
$struct: $state_exc_caught_handled  { $id: 3; $name: "EXC_CAUGHT_AND_RECOVERED"; }
$struct: $state_exc_terminate_abort { $id: 4; $name: "EXC_UNHANDLED_TERMINATE"; }
$struct: $state_exc_rethrow_nested  { $id: 5; $name: "EXC_NESTED_RETHROW_CHAINED"; }

$stmac: ($name <- "exception_unwind_and_recover_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_exc_normal_exec;

    $transition: ($from <- &$state_exc_normal_exec, $to <- &$state_exc_raised, $guard <- (exception_thrown == true)) {
        $current_state <- &$state_exc_raised;
    }
    $transition: ($from <- &$state_exc_raised, $to <- &$state_exc_stack_unwinding, $guard <- (panic_mode_is_unwind == true)) {
        $current_state <- &$state_exc_stack_unwinding;
    }
    $transition: ($from <- &$state_exc_stack_unwinding, $to <- &$state_exc_caught_handled, $guard <- (matching_catch_found == true)) {
        $current_state <- &$state_exc_caught_handled;
    }
    $transition: ($from <- &$state_exc_stack_unwinding, $to <- &$state_exc_terminate_abort, $guard <- (no_handler_found == true)) {
        $current_state <- &$state_exc_terminate_abort;
    }
    $transition: ($from <- &$state_exc_caught_handled, $to <- &$state_exc_rethrow_nested, $guard <- (throw_with_nested_called == true)) {
        $current_state <- &$state_exc_rethrow_nested;
    }
}
```
Mapping to the two-phase protocol: `$state_exc_raised` = exception object captured (phase 0); `$state_exc_stack_unwinding` covers phase 1 (search, no destructors run) followed by phase 2 (cleanup, landing pads); `$state_exc_terminate_abort` is reached from phase 1 failing *before* any destructor ran. Under `-C panic=abort` the transition `raised -> stack_unwinding` is guarded false and `raised -> terminate_abort` is taken immediately.

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:  { Errc, ExceptionError },
    $struct: { ExceptionPtr, ErrorCode, ErrorCondition, $state_exc_normal_exec, $state_exc_raised, $state_exc_stack_unwinding, $state_exc_caught_handled, $state_exc_terminate_abort, $state_exc_rethrow_nested },
    $obj:   { Exception, BadException, NestedException, ExceptionGroup, LogicError, InvalidArgument, DomainError, LengthError, OutOfRange, RuntimeError, RangeError, OverflowError, UnderflowError, ErrorCategory, SystemError },
    $fn:    { current_exception, rethrow_exception, make_exception_ptr, uncaught_exceptions, panicking, set_terminate, get_terminate, terminate, throw_with_nested, rethrow_if_nested, error_code_equiv, generic_category, system_category, iostream_category, future_category, make_error_code, make_error_condition, last_os_error, from_errno, from_win32_error, from_ntstatus, errno_to_errc, win32_to_errc },
    $stmac: { exception_unwind_and_recover_fsm }
}
```

---

# 7. PRACTICAL ERROR CODE & EXCEPTION INTEROP EXAMPLES

## 7.1 Errc through Result

```vetra
at $env:$path::$default <- "std.exceptions" get { "Errc", "ErrorCode", "make_error_code" }

$fn:"validate_socket_descriptor"(i32 fd) -> Result[i32, ErrorCode] {
    if (fd < 0) {
        $ret Err(make_error_code(Errc::BadFileDescriptor));
    }
    $ret Ok(fd);
}
```

## 7.2 Portable condition matching across categories

```vetra
$fn:"is_retryable"(&ErrorCode ec) -> bool {
    # Works for Linux ECONNRESET(104), macOS ECONNRESET(54) and Windows WSAECONNRESET(10054): all compare equal to the portable condition.
    $ret ec == make_error_condition(Errc::ConnectionReset)
      || ec == make_error_condition(Errc::TimedOut)
      || ec == make_error_condition(Errc::ResourceUnavailableTryAgain)
      || ec == make_error_condition(Errc::Interrupted);
}
```

## 7.3 Wrapping a low-level failure and carrying it across routines

```vetra
$fn:"load_table"(str path) -> $void {
    $try {
        $var: Bytes b <- read_file_sync_for_demo(path)?;          # error type ErrorCode
        parse_table(b);
    } $catch (SystemError e) {
        throw_with_nested(RuntimeError { message: f"cannot load table {path}" });   # NestedException carries `e`
    }
}

$async $fn:"supervisor"(Chan[ExceptionPtr] errs) -> $void {
    while (true) {
        $var: ExceptionPtr p <- errs.recv().await?;
        $try { rethrow_exception(p); }
        $catch (NestedException n) {
            $try { n.rethrow_nested(); } $catch (SystemError inner) { log("root cause: ", inner.code().message()); }
        }
    }
}
```

## 7.4 `uncaught_exceptions` guard

```vetra
at $env:$path::$default <- "std.exceptions" get { "uncaught_exceptions", "LogicError" }

$cls: ($name <- "RollbackGuard") {
    $attr: entry_uncaught: i32;
    $mtd: $init() { $cslf.entry_uncaught <- uncaught_exceptions(); }
    $mtd: $drop() {
        if (uncaught_exceptions() > $cslf.entry_uncaught) {
            $std::io::println("Unwinding: rolling back transaction");
        }
    }
}
```

---

# 8. EXTENDED API REFERENCE: NESTED EXCEPTIONS, ERRORS, SAFETY & PARITY (`$std::except`)

## 8.1 Additional signatures (summary table)

| API | Signature | Class | Throws / errors |
| :--- | :--- | :-: | :--- |
| `current_exception` | `() -> ExceptionPtr` | COMPUTE | never |
| `rethrow_exception` | `(ExceptionPtr p) -> $never` | SYNC (transfer) | `ERR_EXC_NULL_EXCEPTION_PTR` / `terminate` in `$noexcept` |
| `make_exception_ptr` | `[E](E err) -> ExceptionPtr` | COMPUTE | allocation `$panic` |
| `throw_with_nested` | `[E](E outer) -> $never` | SYNC (transfer) | `ERR_EXC_BAD_EXCEPTION` if no current exception |
| `rethrow_if_nested` | `(&Exception ex) -> $void` | SYNC when nested | none if not nested |
| `uncaught_exceptions` | `() -> i32` | COMPUTE | never |
| `panicking` | `() -> bool` | COMPUTE | never |
| `set_terminate` | `(void handler()) -> void()` | COMPUTE | `ERR_EXC_TERMINATE_HANDLER_NULL` |
| `terminate` | `() -> $never` | SYNC | never returns |
| `make_error_code` / `make_error_condition` | `(Errc) -> ErrorCode / ErrorCondition` | COMPUTE | never |
| `from_errno` / `from_win32_error` / `from_ntstatus` | `(raw) -> ErrorCode` | COMPUTE | never |
| `error_code_equiv` | `(&ErrorCode, &ErrorCondition) -> bool` | COMPUTE | never |

## 8.2 Edge Cases & Behavioral Contracts

- **`generic_category()` vs `system_category()`**: `generic_category()` represents portable POSIX `Errc` values; `system_category()` wraps raw OS error codes (`errno` on POSIX, `GetLastError()` on Windows). Comparing `ErrorCode == ErrorCondition` invokes `default_error_condition()` so `system_category()` OS codes match portable `Errc` conditions cross-platform.
- **Null `ExceptionPtr`**: calling `rethrow_exception(p)` when `p.is_null() == true` fails with `ERR_EXC_NULL_EXCEPTION_PTR` (as a thrown `BadException`) or invokes `terminate()` in `$noexcept` contexts.
- **`uncaught_exceptions()` in RAII destructors (`$drop`)**: returns the per-thread count of active in-flight exceptions, allowing `$drop` guards to distinguish normal scope exit (`uncaught_exceptions() == entry_count`) from exception unwind (`uncaught_exceptions() > entry_count`). It counts *exceptions* only; `panicking()` covers panics (an exception thrown by `$throw` and a `$panic` unwind share the unwinder, so both increment the counter and `panicking()` is `true` for either while unwinding).
- **Two-exception abort rule**: throwing a new unhandled exception out of a `$drop` destructor while another exception is already unwinding immediately calls `terminate()` (`ERR_EXC_DOUBLE_FAULT_IN_UNWIND` is the diagnostic value passed to the handler).
- **`$noexcept`**: a `$noexcept` function that is *reached* by an unwinding exception calls `terminate()` at the function boundary after phase 1 found no handler up to that frame.
- **Slicing**: exceptions are caught by reference to the dynamic object; assigning a derived exception to a base *value* is a compile error (`Exception` is not `Copy`).
- **Exception objects must be `Send`** to cross a `$routine`/`$handle` boundary (checked statically at `spawn`); a non-`Send` exception thrown from a spawned task is converted to a `PanicPayload` string at the boundary (message and location kept, identity lost).
- **Allocation failure while throwing**: the unwinder pre-reserves a 4 KiB emergency pool per routine so `$throw BadAlloc` itself cannot fail with out-of-memory.
- **Windows SEH / foreign exceptions**: structured exceptions (access violation, divide error) are translated at the alt-stack trap boundary into `HardwareFault`/`Exception`; they are never thrown *through* Vetra frames as raw SEH records.

## 8.3 Error enum `ExceptionError` (`E13365..E13370`)

> **PENDING CONVENTION (R2-C5-01)**: the band `E13365..E13370` is claimed by this document (last free core-std pocket `E13365..E13379`, shared with `CollectionAbcError` and `RttiError`) and needs its row in section 8.12 of the error document. Width 6 equals the variant count; there are no growth slots.

```vetra
@error_band("E13365..E13370")
$enum: ExceptionError : u16 {
    ERR_EXC_NULL_EXCEPTION_PTR        = 13365,
    ERR_EXC_BAD_EXCEPTION             = 13366,
    ERR_EXC_DOUBLE_FAULT_IN_UNWIND    = 13367,
    ERR_EXC_TERMINATE_HANDLER_NULL    = 13368,
    ERR_EXC_UNKNOWN_SYSTEM_ERRNO      = 13369,
    ERR_EXC_UNWIND_DISABLED_BAREMETAL = 13370
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_EXC_001` | `ERR_EXC_NULL_EXCEPTION_PTR` | `rethrow_exception` called with a null `ExceptionPtr` |
| `ERR_EXC_002` | `ERR_EXC_BAD_EXCEPTION` | Unexpected exception type during dynamic exception translation; `throw_with_nested` with no current exception |
| `ERR_EXC_003` | `ERR_EXC_DOUBLE_FAULT_IN_UNWIND` | Unhandled exception escaped `$drop` during active stack unwind |
| `ERR_EXC_004` | `ERR_EXC_TERMINATE_HANDLER_NULL` | `set_terminate` passed a null handler pointer |
| `ERR_EXC_005` | `ERR_EXC_UNKNOWN_SYSTEM_ERRNO` | OS error code has no mapping in `system_category()` under a strict mapping request |
| `ERR_EXC_006` | `ERR_EXC_UNWIND_DISABLED_BAREMETAL` | `$throw` / `rethrow_exception` called under `--no-exceptions` / `-baremetal` |

The ordinals are names only (error document section 8.9): they never appear as numeric codes. `ExceptionError` values are carried by `BadException` (`code()`), by the argument of the terminate handler, and by `Result[void, ExceptionError]` of the few fallible control functions; `Errc` is a different enum (OS conditions) and is not folded into it.

## 8.4 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `ExceptionPtr` uses atomic reference counting (`Arc`) so an exception caught on one thread can be safely transferred to another via `Promise.set_exception` and rethrown. `set_terminate` / `get_terminate` use an atomic global function pointer. The unwinder state (in-flight exception stack, `uncaught_exceptions` counter, emergency pool) is per-routine, so concurrent throws on different routines never contend.
- **Category singletons**: `generic_category()` and `system_category()` return `&'static ErrorCategory` in `.rodata` (`Send + Sync`, zero allocation).
- **Tiers**: exception objects and messages live in `$vmem.$tier2_dram` (thread-local slab); backtrace buffers (<= 64 frames x 16 B) are slab-allocated on first access of `backtrace()`; no exception state is placed in `$tier0_cache` (it is cold by definition).
- **Cost model** (from the conventions): happy path 0 instructions; throw `0.5-2 us` per frame; table size `1.5-3 %` of `.text`.

## 8.5 Parity with other languages

| Feature | C++ | Python | Rust | Java | Vetra (`$std::except`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Base hierarchy | `std::exception`, `<stdexcept>` | `Exception`, `ValueError`, `RuntimeError` | `std::error::Error` | `Exception`, `RuntimeException` | `Exception`, `LogicError`, `RuntimeError` |
| Cross-thread capture | `std::exception_ptr` | `sys.exc_info()` | `Box<dyn Error + Send>` | `Throwable` | `ExceptionPtr` |
| Chained / nested | `std::nested_exception` | `raise ... from ...` | `Error::source()` | `Throwable.getCause()` | `NestedException`, `throw_with_nested`, `Exception.cause()` |
| Suppressed / groups | – | `ExceptionGroup`, `add_note` | – | `addSuppressed` | `ExceptionGroup`, `add_suppressed`, `add_note` |
| Portable OS error | `std::error_code` / `Errc` | `OSError` (`errno`) | `std::io::ErrorKind` | `IOException` | `ErrorCode`, `ErrorCondition`, `Errc` |
| Terminate handler | `std::set_terminate` | `sys.excepthook` | `panic::set_hook` | `Thread.setDefaultUncaughtExceptionHandler` | `set_terminate`, `set_panic_hook` (errors library) |
| Unwinding check | `std::uncaught_exceptions` | – | `thread::panicking` | – | `uncaught_exceptions`, `panicking` |
| Checked exceptions | dynamic specs (removed) | – | – | `throws` | Not provided (`Result[T, E]` replaces) |
| Not provided | `std::exception_ptr` from foreign runtimes without `unwind` import, `std::unexpected` (removed) | bare `except:` catching `KeyboardInterrupt`/`SystemExit` (`$catch (Exception)` does not match control-flow `Cancelled`) | – | `finally` overriding `$ret` (a `$finally` cannot `$ret`, only `$defer`-like cleanup) | – |

## 8.6 Migration table

| Source | Idiom | Vetra |
| :--- | :--- | :--- |
| C++ | `try { f(); } catch (const std::out_of_range& e) { ... e.what() ... }` | `$try { f(); } $catch (OutOfRange e) { ... e.what() ... }` |
| C++ | `std::error_code ec = std::make_error_code(std::errc::timed_out);` | `$var: ErrorCode ec <- make_error_code(Errc::TimedOut);` |
| C++ | `ec == std::errc::no_such_file_or_directory` | `ec == make_error_condition(Errc::NoSuchFileOrDirectory)` |
| C++ | `std::rethrow_exception(std::current_exception())` | `rethrow_exception(current_exception())` |
| C++ | `std::throw_with_nested(std::runtime_error("x"))` | `throw_with_nested(RuntimeError { message: "x" })` |
| Java | `throw new IllegalArgumentException("m", cause)` | `$throw InvalidArgument { message: "m", cause: Some(cause_ptr) }` |
| Java | `try (...) { } finally { }` + `addSuppressed` | `$defer` / `$finally` + `Exception.add_suppressed` |
| Python | `raise ValueError("x") from err` | `$throw InvalidArgument { message: "x" }` with `.cause` set via `with_cause(err)` |
| Python | `except* TypeError as eg:` | `$catch (ExceptionGroup g) { g.split(is_type_error) ... }` |
| Python | `OSError(errno.ENOENT, ...)` / `e.errno` | `SystemError` carrying `make_error_code(Errc::NoSuchFileOrDirectory)` / `e.code().value()` |
| Rust | `err.source()` loops | `Exception.cause()` / `ErrorChain` of the errors library |
| Rust | `std::panic::catch_unwind` | `$recover` / `catch_unwind` (errors library) |
| C | `errno == ENOENT` | `ec == make_error_condition(Errc::NoSuchFileOrDirectory)` |

## 8.7 Test & Benchmark Guidance

- **Cross-thread exception test**: capture an `OutOfRange` inside `$try`/`$catch` via `current_exception()`, send the `ExceptionPtr` over a `$chan`, and verify `rethrow_exception` preserves `.what()` and `.location()`.
- **RAII unwind test**: record `uncaught_exceptions()` in `$init` vs `$drop` to verify `TransactionGuard` rolls back on unwind and commits on normal exit.
- **Double-fault test**: a `$drop` that throws during unwind must reach the terminate handler exactly once with `ERR_EXC_DOUBLE_FAULT_IN_UNWIND` (run in a child process; assert exit status `134`).
- **Category tests**: every `Errc` member's `message()` is non-empty ASCII; `make_error_code(e) == make_error_condition(e)`; Linux `ECONNRESET(104)` in `system_category` equals `Errc::ConnectionReset`; unknown errno 9999 compares equal to no `Errc`.
- **Allocation test**: with the allocator forced to fail (`$fault_inject(alloc)`), `$throw BadAlloc` still reaches its handler (emergency pool).
- **Benchmarks**: happy-path `$try` block adds 0 instructions (check disassembly); throw/catch across 10 frames <= 25 us cold, <= 8 us warm.

```vetra
at $env:$path::$default <- "std.exceptions" get { "uncaught_exceptions", "LogicError", "Errc", "make_error_code", "make_error_condition" }

$test: "errc_conditions_are_portable" {
    $var: ErrorCode ec <- from_errno(104);                                  # ECONNRESET on Linux
    assert_true(ec == make_error_condition(Errc::ConnectionReset));
    assert_false(from_errno(9999) == make_error_condition(Errc::IoError));
    assert_eq(make_error_code(Errc::TimedOut).value(), 110);
    assert_true(make_error_code(Errc::Success).is_error() == false);
}

$test: "nested_exception_chain" {
    $var: String root <- "";
    $try {
        $try { $throw OutOfRange { message: "idx 9 of 3" }; }
        $catch (OutOfRange e) { throw_with_nested(RuntimeError { message: "lookup failed" }); }
    } $catch (RuntimeError outer) {
        rethrow_if_nested(&outer);                                           # rethrows the OutOfRange held by the NestedException
    } $catch (OutOfRange inner) {
        root = String::from(inner.what());
    }
    assert_eq(root, "idx 9 of 3");
}

$bench: "throw_catch_depth_10"(iterations: 1000, warmup: 100) {
    $try { thrower_at_depth(10); } $catch (LogicError e) { black_box(e.what()); }
}
```
