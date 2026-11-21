# std-errors-library: coverage by `std/core/errors` (language level 1c)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Section ids from `tests/tools/doc_sections.awk`. The exception class hierarchy of section 4 is implemented in the parts `exception_hierarchy` and `exception_runtime` of this module (sections 16 to 24 of the document, former std-errors-library) and is cross referenced here.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-errors-library#1 | informative | architecture and dual error model |
| std-errors-library#1.1 | informative | strategy matrix |
| std-errors-library#1.2 | informative | execution classes |
| std-errors-library#1.3 | informative | error models compared |
| std-errors-library#1.4 | informative | pending convention index |
| std-errors-library#2 | subset | DiagnosticSeverity, BacktraceStatus (generated), SourceLocation, SourceSpan, ErrorValue and AnyError helpers, DiagnosticReport; the trait forms and `Vec`, `String` payloads are G5a and collections |
| std-errors-library#2.1 | subset | SourceLocation_make; the `$source_location` intrinsic is a compiler feature |
| std-errors-library#2.2 | subset | the Error trait is ErrorValue with code, message, source, category, is_transient; `backtrace` and `diagnostic` give the sentinel and DiagnosticReport_from_error |
| std-errors-library#2.3 | subset | ErrorChain (next, collect_messages), context layers, root_cause, is, downcast_code, chain depth limit 4096; suppressed errors and notes are not stored |
| std-errors-library#2.4 | subset | ErrorGroup with 32 members: push, check (empty group), collect_all over a status array, split_by_code |
| std-errors-library#2.5 | blocked-by-rung | stack walking needs unwinder support (G9 runtime); Backtrace_disabled and Backtrace_capture answer the Disabled and Unsupported statuses |
| std-errors-library#2.6 | blocked-by-rung | rendering needs the format library; DiagnosticReport carries the fields |
| std-errors-library#2.7 | done | ErrorsLibError with 13 codes (generated from the doc; numbers and names tested against an independent extraction) |
| std-errors-library#3 | subset | Option_<type> and Result_<type> for the eight integer types with some, none, unwrap, unwrap_or, map, and_then, filter, or, xor, take, replace, get_or_insert, ok, err, map_err, or_else, try, to_option, from_option; `Expected` and `Infallible` need G2a |
| std-errors-library#3.1 | blocked-by-rung | the `?` and `$try` operators (G3b); `Result_<type>_try` is the status form |
| std-errors-library#3.2 | subset | the method table for the integer instances; the generic forms are G3a |
| std-errors-library#3.3 | subset | Option and Result conversions (to_option, from_option) |
| std-errors-library#3.4 | blocked-by-rung | layered conversion example (`FromError` trait: G5a) |
| std-errors-library#4 | subset | the hierarchy of exception classes is implemented as a table in the exception parts of this module; the `$cls` inheritance form is G5b |
| std-errors-library#4.1 | subset | additional domain exceptions: see the exception parts of this module |
| std-errors-library#4.2 | subset | foreign exception mapping tables: see the exception parts of this module |
| std-errors-library#4.3 | subset | ExceptionPtr and nesting: see the exception parts of this module |
| std-errors-library#4.4 | informative | exception safety guarantees |
| std-errors-library#5 | subset | system, OS, POSIX and vmem taxonomy |
| std-errors-library#5.1 | done | Errc (88 values) with Errc_name and Errc_errno_name, generated from the doc and tested against an independent extraction |
| std-errors-library#5.2 | subset | ErrorCategory, ErrorCode, ErrorCondition, the six categories, make_error_code, make_error_condition, from_errno, from_win32_error, from_ntstatus, last_os_error (takes the negative system call result), VmemErrc; message text is the variant name; `$cls` form is G5b |
| std-errors-library#5.3 | done | the translation table: Linux numbers, BSD numbers (from_bsd_errno), Win32 and Winsock numbers, the NTSTATUS bullets; every row of the table is tested from the doc text |
| std-errors-library#5.4 | subset | equivalence (equals_condition), default_error_condition, native, instance_id; `IsErrorCodeEnum` and `from_enum` need traits (G5a) |
| std-errors-library#6 | subset | control flow handling: the library state of the constructs |
| std-errors-library#6.1 | blocked-by-rung | `$try`, `$catch`, `$finally`, `$throw` (language features, G6) |
| std-errors-library#6.2 | subset | DeferStack with the three triggers, 64 guards, LIFO order; the `$defer` forms are G6 |
| std-errors-library#6.3 | blocked-by-rung | `$noexcept`, the two-step unwind ABI, `$recover` (G6, G9) |
| std-errors-library#6.4 | informative | exception boundary checklist |
| std-errors-library#6.5 | subset | ExitCode, exit_status_of, at_exit, at_quick_exit, exit_process, quick_exit_process, abort (status 134, no halt instruction); `Termination` trait is G5a |
| std-errors-library#6.6 | subset | panic count and hook, panic_begin and panic_end with the double panic and hook panic codes, PanicPayload, poison_check; `resume_unwind`, `AssertUnwindSafe`, `PoisonError` generics are G5a, G6 |
| std-errors-library#7 | subset | HardwareFault, SignalKind (generated), signal_recoverability, signal_register_check, signal_to_errc; `run_in_trap_guard` and `install_alt_stack` need rt_sigaction and sigaltstack (compiler request) |
| std-errors-library#7.1 | subset | SignalControlKind, the reserved signals 9 and 19, the async signal safe rule check |
| std-errors-library#7.2 | blocked-by-rung | `signal_stream`, `install_fault_handler`, `raise_signal`, `block_signals` (system interface and G8) |
| std-errors-library#8 | subset | resilience patterns: the computational parts |
| std-errors-library#8.1 | subset | ChannelError enum (generated); channels and the `$rob` isolation are in the sync module and G8 |
| std-errors-library#8.2 | done | BackoffKind, JitterKind, RetryPolicy (delay_for, raw_delay, run), CircuitBreakerConfig, CircuitBreaker, BulkheadGuard |
| std-errors-library#8.3 | subset | ResilienceError (generated), backoff and jitter formulas checked against 324 oracle rows, RetryBudget (permille), CircuitBreaker (consecutive failure rule; the sliding window rate is not implemented), bulkhead with FIFO queue counts, RateLimiter (GCRA, 480 oracle requests), supervisor accounting, DeadLetterEnvelope; `Hedge`, `with_fallback`, async `execute` and `supervise` are G8 |
| std-errors-library#8.4 | subset | JoinError as kind and payload code with is_transient and message; `join_all` and `select_any` are G8 |
| std-errors-library#9 | blocked-by-rung | decorators (`$@ Retry`, `$@ Timeout` ...) are G6; the functions they wrap are in section 8 |
| std-errors-library#9.1 | blocked-by-rung | decorator composition order (G6) |
| std-errors-library#9.2 | subset | FaultInjector (every n-th call or permille from a seed, disabled build code); `assert_*` helpers are `$test` features (G6) |
| std-errors-library#9.3 | subset | WarningCategory, WarningAction (generated) and WarningFilter with Default, Always, Once, Module, Ignore, Error |
| std-errors-library#10 | blocked-by-rung | `$stmac` machines (G7); the transitions are implemented: breaker, retry run, supervisor accounting, panic state |
| std-errors-library#10.1 | blocked-by-rung | error_propagation_and_unwind_fsm and its `$state_err_*` structs (G7) |
| std-errors-library#10.2 | blocked-by-rung | circuit_breaker_fault_fsm and `$state_cb_*` (G7); CircuitBreaker implements closed, open, half open |
| std-errors-library#10.3 | blocked-by-rung | supervisor_worker_recovery_fsm and `$state_sup_*` (G7); SupervisorState implements the restart window |
| std-errors-library#10.4 | blocked-by-rung | retry_policy_fsm and `$state_retry_*` (G7); RetryPolicy_run implements attempting, backoff, succeeded, exhausted |
| std-errors-library#11 | blocked-by-rung | `$export` lists (G4a); the facade uses `export: $all`; every name without a concrete form is in the name map below |
| std-errors-library#12 | blocked-by-rung | custom error building: `$trait: FromError`, `$cls`, `$@ DeriveError`, `CustomErrorBuilder`, `CustomErrorCategory` (G5a, G5b, G6) |
| std-errors-library#12.1 | blocked-by-rung | FromError trait (G5a) |
| std-errors-library#12.2 | blocked-by-rung | CustomErrorBuilder (G5b); the same layering is ErrorValue_context |
| std-errors-library#12.3 | blocked-by-rung | subclassed exceptions (G5b) |
| std-errors-library#12.4 | subset | a custom category is a static ErrorCategory record with a unique id |
| std-errors-library#12.5 | blocked-by-rung | `$@ DeriveError`, `$@ ErrorCodePrefix` (G6) |
| std-errors-library#12.6 | blocked-by-rung | multi layer example (G5a, G5b) |
| std-errors-library#12.7 | blocked-by-rung | DeriveError attribute reference (G6) |
| std-errors-library#12.8 | informative | checklist |
| std-errors-library#13 | done | the matrix: diag_registry_family names the family of every code range of the matrix |
| std-errors-library#13.1 | subset | E6001..E6007: registry rows (code, name, id); the structs have float64 members (G2f) |
| std-errors-library#13.2 | subset | E7001..E7011: the structs are defined once in the crypto library; the registry rows for those declared here |
| std-errors-library#13.3 | subset | E7101..E7115 registry rows |
| std-errors-library#13.4 | subset | E7201..E7220 registry rows |
| std-errors-library#13.5 | subset | E8001..E8022 registry rows |
| std-errors-library#13.6 | subset | E8101..E8116 registry rows |
| std-errors-library#13.7 | subset | E8201..E8218 registry rows |
| std-errors-library#14 | subset | E8301..E8317 registry rows (97 registry rows in all, every one checked against the doc) |
| std-errors-library#15 | informative | thread safety, parity, tests |
| std-errors-library#15.1 | informative | thread safety and ownership (the counters of the resilience types are single thread here) |
| std-errors-library#15.2 | informative | performance notes |
| std-errors-library#15.3 | informative | parity |
| std-errors-library#15.4 | informative | extended thread safety table |
| std-errors-library#15.5 | informative | performance notes expanded |
| std-errors-library#15.6 | informative | migration table |
| std-errors-library#15.7 | subset | tests: the oracle driven cases of `tests/stdlib/errors`; benchmarks need `$bench` (G6) |

## Name map: export symbols without a concrete declaration in this module

Registry structs of sections 13 and 14, carried as rows of `diag_registry` (the struct types need float64, G2f; rows exist for every one of them):
AddrTransMissError AllocatedSpaceViolationError AmbiguousSolution AttributeNotFound AuthenticationException BulkWriteError CassandraNoHostAvailable CatastrophicShutdownCheckpointError CatastrophicVmemFallbackError CertificateError CheckpointQuotaExceededError CheckpointRestoreCorruptOrIncompatibleError ClonePoolExhaustedOrFaultError CompactionOomExhaustedError CrawlError CurlFingerprintError CycleDetectedError DbDatabaseError DbDataError DbError DbIntegrityError DbInterfaceError DbInternalError DbNotSupportedError DbOperationalError DbProgrammingError DbWarning DisjointSetOutOfBounds DropItem DuplicateExtension DuplicateKeyError EdgeNotFound ElasticRouteSaturatedError ExtensionNotFound ForbiddenPhysicalAddressError ForbiddenVetraGotAccessError FrozenSlabWriteFault GotEpochExpiredError GradientOverflowNanError GradientPathCutError GraphError GraphFormatParseError HardwareEccUncorrectableError HeapUnderflowError HostSingletonCollisionError HttpStatusError IgnoreRequest IllegalRelocatedAccessError MerkleProofVerificationError MultipleResultsFound NapalmMergeConfigException NegativeCycleError Neo4jError NetconfRpcError NetmikoTimeoutException NetworkXNoCycle NetworkXNoPath NetworkXUnfeasible NodeNotFound NonParametricContainerError NonPlanarGraphError NoResultFound NoSuchElementException ObjectDeletedError OpenSslError PlaywrightError PlaywrightTimeoutError PplMlDlCollisionError PplStaticViolationError PyMongoError RedisError RedisLockError RequestException ScapyInterfaceError SocketTimeoutError SSHException SSLCertVerificationError SSLEOFError SSLError SSLSyscallError SSLWantReadError SSLWantWriteError SSLZeroReturnError StaleAddrRefError StaleDataError StaleElementReferenceException SyntheticGradDivergenceError TimeoutException TooManyRedirects TreeBalanceViolation TreeSerializationError UnfrozenMlInPplError UnsupportedGeneralNameType WantX509LookupError WatchError WebDriverException X509StoreContextError 

Exception hierarchy classes, implemented in the exception parts of this module as kind tables (the `$cls` form is G5b):
BadException current_exception DomainError Exception ExceptionPtr get_terminate LengthError LogicError make_exception_ptr NestedException OutOfRange OverflowError RangeError rethrow_exception rethrow_if_nested RuntimeError set_terminate SystemError terminate throw_with_nested uncaught_exceptions UnderflowError 

`$stmac` state structs (G7):
$state_cb_closed $state_cb_half_open $state_cb_open $state_err_abort_terminate $state_err_caught_handled $state_err_normal_exec $state_err_phase1_search $state_err_phase2_cleanup $state_err_raised $state_retry_aborted $state_retry_attempting $state_retry_backoff $state_retry_exhausted $state_retry_succeeded $state_sup_dlq_routed $state_sup_escalated $state_sup_healthy $state_sup_restarted $state_sup_trapped 

Everything else is a decorator, trait, generic container, test helper, signal installation or async function that needs the rung named in the section rows above (G2a Option and Result as enums, G3a generics, G5a traits, G5b classes, G6 decorators and closures, G7 stmac, G8 async and signals):
AffinityInvalidError AlreadyFinalized AlreadyUpdated any_error_to_exception ArithmeticError assert_err assert_err_kind AssertionFailure assert_ok assert_panics assert_throws assert_transient AssertUnwindSafe BadAlloc BadAnyCast BadArrayNewLength BadCast BadFunctionCall BadOptionalAccess BadTypeId BadVariantAccess BadWeakPtr bail_msg block_signals Bulkhead BulkheadPermit CancelledError Catch catch_unwind catch_warnings circuit_breaker_fault_fsm collect_all ConcurrentModification ConnectionError Context ControllerNotInitialized current_stack_depth CustomErrorBuilder CustomErrorCategory DecodeError DeriveError DoubleFaultTrap EncodeError ensure EoiSequenceError ErrorCodePrefix error_propagation_and_unwind_fsm exception_to_any_error ExecutionError Expected Fallback FilesystemError FixItSuggestion FlowchartParseError FormatError FromError FutureError HardwareIrqFault Hedge Idempotent ignore_signal IllegalState Infallible install_alt_stack install_fault_handler InternalError InterruptedError InterruptHandlerPanic InterruptStackOverflow InterruptStormError InvalidKey InvalidSignature InvalidTag InvalidToken InvalidUnwrap InvalidVectorError IoFailure IrqMaskTimeoutError IsErrorCodeEnum IsrHeapAllocForbidden IsrReentrancyViolation join_all KeyNotFound LedgerCommitException LinkError MapError nested_exceptions NestedExceptionTrap NonMaskableFault NoThrow NotImplemented NotYetFinalized Option OutOfMemoryFault PanicToResult panic_with ParseError partition_results PaymentDeclinedError PoisonError PrivilegeViolationError QuorumLostException raise_signal RateLimit Recover RegexError restore_default_signal Result resume_unwind Retry retry_policy_fsm run_in_trap_guard ScopeGuard select_any sequence set_warning_filter ShardQueryError signal_set signal_stream SoftIrqQueueFull SpuriousInterruptError StackFrame StackOverflowFault supervise supervisor_worker_recovery_fsm SymbolInfo Termination Timeout TimeoutError traverse try_collect TryLockFailure Unexpected UnsupportedAlgorithm UnsupportedOperation VectorCollisionError walk_stack warn WithContext with_fallback X509VerificationError 

# Exceptions part (sections 16 to 24 of the document, former exceptions document): coverage by the parts `exception_hierarchy` and `exception_runtime` (language level 1c)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Section ids from `tests/tools/doc_sections.awk`.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-errors-library#17 | informative | architecture and sub-namespace layout |
| std-errors-library#17.1 | informative | execution classes |
| std-errors-library#17.2 | informative | choosing between exceptions and Result |
| std-errors-library#18 | subset | the exception runtime and capture |
| std-errors-library#18.1 | subset | ExceptionObject: what, location, cause, notes, suppressed, with_cause, code; NestedException is the kind of a wrapper object; `type_info` is `Exception_is_a` over kinds; the lazily captured backtrace is the errors module sentinel |
| std-errors-library#18.2 | subset | ExceptionPtr (clone, release, is_null, type_kind), make_exception_ptr, current_exception, rethrow_exception (null pointer and baremetal codes), uncaught_exceptions, terminate, set_terminate, get_terminate; `panicking` is in the errors module |
| std-errors-library#18.3 | subset | terminate: the installed handler runs, a returning handler and the recursion guard end in status 134; `set_terminate(null)` is `clear_terminate`; the `ERR_EXC_TERMINATE_HANDLER_NULL` code exists in the enum and is returned by no function (a null function pointer cannot be passed) |
| std-errors-library#18.4 | subset | throw_with_nested, rethrow_if_nested, error_code_equiv, ExceptionGroup split (with pool), leaf_exceptions; `subgroup` is split with the rest discarded; closures G6 |
| std-errors-library#19 | done | the class table: 47 classes with parents, derivation closure over all 2209 pairs checked against the doc tables by an independent extraction |
| std-errors-library#19.1 | done | `$catch` matching by the pre-order interval test and by the parent walk (both implemented and compared); payload fields for the classes that carry them |
| std-errors-library#20 | informative | system error categories |
| std-errors-library#20.1 | done | Errc is defined once in the errors module (88 values) |
| std-errors-library#20.2 | done | ErrorCategory, ErrorCode, ErrorCondition, SystemError (SystemError_new), the six categories: errors module |
| std-errors-library#20.3 | done | last_os_error, from_errno, from_win32_error, from_ntstatus (errors module), errno_to_errc and win32_to_errc (here); the 78 portable conditions are the Errc values, checked over 0..200 |
| std-errors-library#21 | blocked-by-rung | the `$stmac` (G7); `exc_fsm_next` implements the transitions and is tested over all 30 (state, event) pairs; the `$state_exc_*` structs are the six state ids |
| std-errors-library#22 | blocked-by-rung | `$export` lists (G4a); the facade uses `export: $all` |
| std-errors-library#23 | informative | interop examples |
| std-errors-library#23.1 | blocked-by-rung | Errc through Result (G3b); the same flow is `make_error_code` with a status |
| std-errors-library#23.2 | blocked-by-rung | portable condition matching across categories (generic Result); `ErrorCode_equals_condition` is the test |
| std-errors-library#23.3 | blocked-by-rung | wrapping a low level failure and carrying it across routines (G8) |
| std-errors-library#23.4 | blocked-by-rung | `uncaught_exceptions` guard in `$drop` (G5b); the counter is `uncaught_exceptions()` |
| std-errors-library#24 | informative | extended API reference |
| std-errors-library#24.1 | done | the summary table of signatures: all listed functions exist (the generic and non returning forms in status or bool form) |
| std-errors-library#24.2 | subset | edge cases: null ExceptionPtr, nesting without a current exception, double fault in unwind (`exc_throw_in_drop`), baremetal; slicing and `Send` checks are static, the emergency pool is not modelled |
| std-errors-library#24.3 | done | ExceptionError with its 6 codes and legacy ordinals, generated from the doc, tested against an independent extraction |
| std-errors-library#24.4 | informative | thread safety and parity |
| std-errors-library#24.5 | informative | parity with other languages |
| std-errors-library#24.6 | informative | migration table |
| std-errors-library#24.7 | subset | test guidance: the derivation and runtime cases of `tests/stdlib/errors`; benchmarks need `$bench` (G6) |

## Name map

Symbols of the `$export` block that live in the errors module and are available through this facade (now the same module): Errc, ErrorCategory, ErrorCode, ErrorCondition, from_errno, from_ntstatus, from_win32_error, future_category, generic_category, iostream_category, last_os_error, make_error_code, make_error_condition, panicking, system_category. ExceptionGroup is an ExceptionObject used as a group (functions ExceptionGroup_*). The `$stmac` exception_unwind_and_recover_fsm and its states $state_exc_normal_exec, $state_exc_raised, $state_exc_stack_unwinding, $state_exc_caught_handled, $state_exc_terminate_abort and $state_exc_rethrow_nested are G7; the transition function exc_fsm_next is the implementation. The exception classes themselves are the kinds of ExcKind.

Renamed identifiers (owner decision): code names differ from the doc in one place where the permanent naming rule forces it; the table is in tests/stdlib/errors/RENAMES.md.

# Diagnostics part (sections 25 to 34 of the document, former diagnostics document; its former section k is 25 + k): status per section, parts `diagnostic_*`

| Section | Status | Notes |
| :--- | :--- | :--- |
| 27 traceback functions | subset | format_list, format_tb, format_exception, format_exception_only, format_exc, print_exception, print_exc, extract_tb, extract_stack, walk_tb, walk_stack, clear_frames, source_line over caller frame tables and files; live frame capture blocked (see diagnostic/GAPS.md) |
| 28.1 FrameSummary | subset | four fields; no columns, no locals |
| 28.2 StackSummary | subset | limit and repeat collapse; no colorize |
| 28.3 TracebackException | subset | cause and context chain; no exception groups, notes, syntax error fields |
| 29.1 categories, filters, actions | done | fourteen categories (flat hierarchy under Warning), defaults, filter table |
| 29.2 functions | subset | filterwarnings, simplefilter, resetwarnings, -W option parse, decision with once, module, default registries, formatwarning, warn, showwarning, deprecated, unawaited routine warning over frame tables; `skip_file_prefixes` and regex filters not built |
| 29.3 classes | subset | `catch_warnings` as enter and exit over a saved table; WarningMessage not built |
| 30 faulthandler | subset | state, header and dump text, timeout and signal checks, fault injection; native handlers, register, dump_traceback_later and native stack dump blocked (see diagnostic/GAPS.md) |
| 31 error band | subset | numbers PENDING in the doc; 14610..14621 taken here |
| tests | later | repeat collapse boundaries, chain depth, filter order, once registry, option parse errors |
