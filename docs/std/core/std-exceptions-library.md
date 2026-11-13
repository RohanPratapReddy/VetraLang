# EXCEPTIONS, STANDARD ERROR HIERARCHY & SYSTEM ERRORS LIBRARY ($std::except)

- **NOTE**: This specification defines the C++ `<exception>`, `<stdexcept>`, and `<system_error>` Exceptions & System Error Standard Library subset (`$std::except`, aliased as `$std::error`) — seamlessly interoperable with algebraic `Result[T, E]`, `?` propagation, `$try`/`$catch`, `$panic`, `$recover`, and zero-cost stack unwinding (`$unwind`).
- **NOTE**: For the complete, exhaustive end-to-end Standard Library specification covering all errors, exceptions, handling primitives, hardware traps, resilience patterns, and custom error/exception authoring, see [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) (`$std::errors`). Hardware/software interrupts (`InterruptError` `E8201..E8218`, `#DE`/`#PF`/`#GP`/`#UD`/`#AC` -> `HardwareFault` & `Exception`, and `IsrErrorBridge`) integrate seamlessly via [`std-interrupts-library.md`](../systems/std-interrupts-library.md) (`$std::interrupts`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Integration Mechanism |
| :--- | :--- | :--- | :--- |
| **`$std::except::core`** | `<exception>` | `Exception`, `NestedException`, `ExceptionPtr`, `BadException`, `current_exception`, `rethrow_exception`, `make_exception_ptr`, `uncaught_exceptions`, `TerminateHandler` | `$try` / `$catch` + `$unwind` |
| **`$std::except::stdexcept`** | `<stdexcept>` | `LogicError`, `InvalidArgument`, `DomainError`, `LengthError`, `OutOfRange`, `RuntimeError`, `RangeError`, `OverflowError`, `UnderflowError` | Typed Catch & `Result[T, E]` |
| **`$std::except::system_error`** | `<system_error>` | `ErrorCategory`, `ErrorCode`, `ErrorCondition`, `SystemError`, `Errc`, `generic_category()`, `system_category()` | OS `errno` / Kernel Status |

---

# 2. CORE EXCEPTION RUNTIME & CAPTURE (`<exception>`)

```vetra
$cls: ($name <- "Exception") {
    $attr: message: String;
    $attr: source_loc: SourceLocation;

    $method: "what"() -> StringView;
    $method: "location"() -> SourceLocation;
}

$cls: ($name <- "BadException"; $parent <- "Exception") {}

$cls: ($name <- "NestedException") {
    $attr: inner_ptr: ExceptionPtr;
    $method: "nested_ptr"() -> ExceptionPtr;
    $method: "rethrow_nested"() -> void;
}

$struct: ExceptionPtr {
    $field: *void opaque_unwind_obj;
    $fn:"is_null"() -> bool;
}

$fn:"current_exception"() -> ExceptionPtr;
$fn:"rethrow_exception"(ExceptionPtr p) -> void;
$fn:"make_exception_ptr"[E](E err_obj) -> ExceptionPtr;
$fn:"uncaught_exceptions"() -> i32;
$fn:"set_terminate"(void handler()) -> void();
$fn:"get_terminate"() -> void();
$fn:"terminate"() -> void;
```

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

---

# 4. PLATFORM-INDEPENDENT SYSTEM ERROR CATEGORIES (`<system_error>`)

```vetra
@error_band("E13000..E13199", discr: "offset")
$enum: Errc : i32 {
    Success                = 0,
    AddressFamilyNotSupported = 97,
    AddressInUse           = 98,
    AddressNotAvailable    = 99,
    AlreadyConnected       = 106,
    ArgumentListTooLong    = 7,
    ArgumentOutOfDomain    = 33,
    BadAddress             = 14,
    BadFileDescriptor      = 9,
    BrokenPipe             = 32,
    ConnectionAborted      = 103,
    ConnectionRefused      = 111,
    ConnectionReset        = 104,
    DeadlockWouldOccur     = 35,
    DeviceOrResourceBusy   = 16,
    FileExists             = 17,
    FileTooLarge           = 27,
    HostUnreachable        = 113,
    Interrupted            = 4,
    InvalidArgument        = 22,
    IoError                = 5,
    IsADirectory           = 21,
    NoSuchFileOrDirectory  = 2,
    NotEnoughMemory        = 12,
    PermissionDenied       = 13,
    ResourceUnavailableTryAgain = 11,
    TimedOut               = 110,
    ValueTooLarge          = 75
}

$cls: ($name <- "ErrorCategory") {
    $method: "name"() -> str;
    $method: "message"(i32 condition) -> String;
    $method: "default_error_condition"(i32 code) -> ErrorCondition;
}

$struct: ErrorCode {
    $field: i32 code_val;
    $field: *const ErrorCategory cat_ptr;

    $fn:"value"() -> i32 { $ret code_val; }
    $fn:"category"() -> &ErrorCategory;
    $fn:"message"() -> String;
    $fn:"is_error"() -> bool { $ret code_val != 0; }
    $fn:"clear"() -> void { code_val = 0; }
}

$struct: ErrorCondition {
    $field: i32 cond_val;
    $field: *const ErrorCategory cat_ptr;
    $fn:"value"() -> i32;
    $fn:"message"() -> String;
}

$cls: ($name <- "SystemError"; $parent <- "RuntimeError") {
    $attr: ec: ErrorCode;
    $method: "code"() -> ErrorCode { $ret $ins.ec; }
}

$fn:"generic_category"() -> &ErrorCategory;
$fn:"system_category"() -> &ErrorCategory;
$fn:"make_error_code"(Errc e) -> ErrorCode;
$fn:"make_error_condition"(Errc e) -> ErrorCondition;
```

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

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:  { Errc },
    $struct: { ExceptionPtr, ErrorCode, ErrorCondition, $state_exc_normal_exec, $state_exc_raised, $state_exc_stack_unwinding, $state_exc_caught_handled, $state_exc_terminate_abort, $state_exc_rethrow_nested },
    $obj:   { Exception, BadException, NestedException, LogicError, InvalidArgument, DomainError, LengthError, OutOfRange, RuntimeError, RangeError, OverflowError, UnderflowError, ErrorCategory, SystemError },
    $fn:    { current_exception, rethrow_exception, make_exception_ptr, uncaught_exceptions, set_terminate, get_terminate, terminate, generic_category, system_category, make_error_code, make_error_condition },
    $stmac: { exception_unwind_and_recover_fsm }
}
```

---

# 7. PRACTICAL ERROR CODE & EXCEPTION INTEROP EXAMPLE

```vetra
at $env:$path::$default <- "std.exceptions" get { "Errc", "ErrorCode", "make_error_code" }

$fn:"validate_socket_descriptor"(i32 fd) -> Result[i32, ErrorCode] {
    if (fd < 0) {
        $ret Err(make_error_code(Errc::BadFileDescriptor));
    }
    $ret Ok(fd);
}
```

---

# 8. EXTENDED API REFERENCE: NESTED EXCEPTIONS, ERRORS, SAFETY & PARITY (`$std::except`)

## 1. Additional `<exception>` & `<system_error>` Signatures

```vetra
$fn:"throw_with_nested"[E](E outer_err) -> void;             # Wraps current_exception() inside NestedException
$fn:"rethrow_if_nested"(const &Exception ex) -> void;        # Re-throws inner ExceptionPtr if ex implements NestedException
$fn:"error_code_equiv"(&ErrorCode ec, &ErrorCondition cond) -> bool;  # Cross-category equivalence check
```

## 2. Edge Cases & Behavioral Contracts

- **`generic_category()` vs `system_category()`**: `generic_category()` represents portable POSIX `Errc` values; `system_category()` wraps raw OS error codes (`errno` on POSIX, `GetLastError()` on Windows). Comparing `ErrorCode == ErrorCondition` invokes `default_error_condition()` so `system_category()` OS codes match portable `Errc` conditions cross-platform.
- **Null `ExceptionPtr`**: calling `rethrow_exception(p)` when `p.is_null() == true` raises `ERR_EXC_001` (`NULL_EXCEPTION_PTR`) or invokes `terminate()` in `$noexcept` contexts.
- **`uncaught_exceptions()` in RAII destructors (`$drop`)**: returns the per-thread count of active in-flight exceptions, allowing `$drop` guards to distinguish normal scope exit (`uncaught_exceptions() == entry_count`) from exception unwind (`uncaught_exceptions() > entry_count`).
- **Two-exception abort rule**: throwing a new unhandled exception out of a `$drop` destructor while another exception is already unwinding immediately calls `terminate()`.

## 3. Error Codes (`ERR_EXC_001`–`ERR_EXC_006`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_EXC_001` | `NULL_EXCEPTION_PTR` | `rethrow_exception` called with a null `ExceptionPtr` |
| `ERR_EXC_002` | `BAD_EXCEPTION` | Unexpected exception type during dynamic exception translation |
| `ERR_EXC_003` | `DOUBLE_FAULT_IN_UNWIND` | Unhandled exception escaped `$drop` during active stack unwind |
| `ERR_EXC_004` | `TERMINATE_HANDLER_NULL` | `set_terminate` passed a null handler pointer |
| `ERR_EXC_005` | `UNKNOWN_SYSTEM_ERRNO` | OS error code has no mapping in `system_category()` |
| `ERR_EXC_006` | `UNWIND_DISABLED_BAREMETAL` | `$throw` / `rethrow_exception` called under `--no-exceptions` / `-baremetal` |

## 4. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `ExceptionPtr` uses atomic reference counting (`Arc`) so an exception caught on one thread can be safely transferred to another via `Promise.set_exception` and rethrown. `set_terminate` / `get_terminate` use an atomic global function pointer.
- **Category singletons**: `generic_category()` and `system_category()` return `&'static ErrorCategory` in `.rodata` (`Send + Sync`, zero allocation).

| Feature | C++ | Python | Rust | Java | Vetra (`$std::except`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Base hierarchy | `std::exception`, `<stdexcept>` | `Exception`, `ValueError`, `RuntimeError` | `std::error::Error` | `Exception`, `RuntimeException` | `Exception`, `LogicError`, `RuntimeError` |
| Cross-thread capture | `std::exception_ptr` | `sys.exc_info()` | `Box<dyn Error + Send>` | `Throwable` | `ExceptionPtr` |
| Chained / nested | `std::nested_exception` | `raise ... from ...` | `Error::source()` | `Throwable.getCause()` | `NestedException`, `throw_with_nested` |
| Portable OS error | `std::error_code` / `Errc` | `OSError` (`errno`) | `std::io::ErrorKind` | `IOException` | `ErrorCode`, `ErrorCondition`, `Errc` |

## 5. Test & Benchmark Guidance

- **Cross-thread exception test**: capture an `OutOfRange` inside `$try`/`$catch` via `current_exception()`, send the `ExceptionPtr` over a `$chan`, and verify `rethrow_exception` preserves `.what()` and `.location()`.
- **RAII unwind test**: record `uncaught_exceptions()` in `$init` vs `$drop` to verify `TransactionGuard` rolls back on unwind and commits on normal exit.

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
