# std-errors-and-exceptions-library: coverage by `std/core/src/errors` (language level 1c)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Section ids from `tests/tools/doc_sections.awk`. The exception class hierarchy of section 4 is implemented in the sibling module `exceptions` (std-exceptions-library) and is cross referenced here.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-errors-and-exceptions-library#1 | informative | architecture and dual error model |
| std-errors-and-exceptions-library#1.1 | informative | strategy matrix |
| std-errors-and-exceptions-library#1.2 | informative | execution classes |
| std-errors-and-exceptions-library#1.3 | informative | error models compared |
| std-errors-and-exceptions-library#1.4 | informative | pending convention index |
| std-errors-and-exceptions-library#2 | subset | DiagnosticSeverity, BacktraceStatus (generated), SourceLocation, SourceSpan, ErrorValue and AnyError helpers, DiagnosticReport; the trait forms and `Vec`, `String` payloads are G5a and collections |
| std-errors-and-exceptions-library#2.1 | subset | SourceLocation_make; the `$source_location` intrinsic is a compiler feature |
| std-errors-and-exceptions-library#2.2 | subset | the Error trait is ErrorValue with code, message, source, category, is_transient; `backtrace` and `diagnostic` give the sentinel and DiagnosticReport_from_error |
| std-errors-and-exceptions-library#2.3 | subset | ErrorChain (next, collect_messages), context layers, root_cause, is, downcast_code, chain depth limit 4096; suppressed errors and notes are not stored |
| std-errors-and-exceptions-library#2.4 | subset | ErrorGroup with 32 members: push, check (empty group), collect_all over a status array, split_by_code |
| std-errors-and-exceptions-library#2.5 | blocked-by-rung | stack walking needs unwinder support (G9 runtime); Backtrace_disabled and Backtrace_capture answer the Disabled and Unsupported statuses |
| std-errors-and-exceptions-library#2.6 | blocked-by-rung | rendering needs the format library; DiagnosticReport carries the fields |
| std-errors-and-exceptions-library#2.7 | done | ErrorsLibError with 13 codes (generated from the doc; numbers and names tested against an independent extraction) |
| std-errors-and-exceptions-library#3 | subset | Option_<type> and Result_<type> for the eight integer types with some, none, unwrap, unwrap_or, map, and_then, filter, or, xor, take, replace, get_or_insert, ok, err, map_err, or_else, try, to_option, from_option; `Expected` and `Infallible` need G2a |
| std-errors-and-exceptions-library#3.1 | blocked-by-rung | the `?` and `$try` operators (G3b); `Result_<type>_try` is the status form |
| std-errors-and-exceptions-library#3.2 | subset | the method table for the integer instances; the generic forms are G3a |
| std-errors-and-exceptions-library#3.3 | subset | Option and Result conversions (to_option, from_option) |
| std-errors-and-exceptions-library#3.4 | blocked-by-rung | layered conversion example (`FromError` trait: G5a) |
| std-errors-and-exceptions-library#4 | subset | the hierarchy of exception classes is implemented as a table in the exceptions module; the `$cls` inheritance form is G5b |
| std-errors-and-exceptions-library#4.1 | subset | additional domain exceptions: see the exceptions module |
| std-errors-and-exceptions-library#4.2 | subset | foreign exception mapping tables: see the exceptions module |
| std-errors-and-exceptions-library#4.3 | subset | ExceptionPtr and nesting: see the exceptions module |
| std-errors-and-exceptions-library#4.4 | informative | exception safety guarantees |
| std-errors-and-exceptions-library#5 | subset | system, OS, POSIX and vmem taxonomy |
| std-errors-and-exceptions-library#5.1 | done | Errc (88 values) with Errc_name and Errc_errno_name, generated from the doc and tested against an independent extraction |
| std-errors-and-exceptions-library#5.2 | subset | ErrorCategory, ErrorCode, ErrorCondition, the six categories, make_error_code, make_error_condition, from_errno, from_win32_error, from_ntstatus, last_os_error (takes the negative system call result), VmemErrc; message text is the variant name; `$cls` form is G5b |
| std-errors-and-exceptions-library#5.3 | done | the translation table: Linux numbers, BSD numbers (from_bsd_errno), Win32 and Winsock numbers, the NTSTATUS bullets; every row of the table is tested from the doc text |
| std-errors-and-exceptions-library#5.4 | subset | equivalence (equals_condition), default_error_condition, native, instance_id; `IsErrorCodeEnum` and `from_enum` need traits (G5a) |
| std-errors-and-exceptions-library#6 | subset | control flow handling: the library state of the constructs |
| std-errors-and-exceptions-library#6.1 | blocked-by-rung | `$try`, `$catch`, `$finally`, `$throw` (language features, G6) |
| std-errors-and-exceptions-library#6.2 | subset | DeferStack with the three triggers, 64 guards, LIFO order; the `$defer` forms are G6 |
| std-errors-and-exceptions-library#6.3 | blocked-by-rung | `$noexcept`, the two-step unwind ABI, `$recover` (G6, G9) |
| std-errors-and-exceptions-library#6.4 | informative | exception boundary checklist |
| std-errors-and-exceptions-library#6.5 | subset | ExitCode, exit_status_of, at_exit, at_quick_exit, exit_process, quick_exit_process, abort (status 134, no halt instruction); `Termination` trait is G5a |
| std-errors-and-exceptions-library#6.6 | subset | panic count and hook, panic_begin and panic_end with the double panic and hook panic codes, PanicPayload, poison_check; `resume_unwind`, `AssertUnwindSafe`, `PoisonError` generics are G5a, G6 |
| std-errors-and-exceptions-library#7 | subset | HardwareFault, SignalKind (generated), signal_recoverability, signal_register_check, signal_to_errc; `run_in_trap_guard` and `install_alt_stack` need rt_sigaction and sigaltstack (compiler request) |
| std-errors-and-exceptions-library#7.1 | subset | SignalControlKind, the reserved signals 9 and 19, the async signal safe rule check |
| std-errors-and-exceptions-library#7.2 | blocked-by-rung | `signal_stream`, `install_fault_handler`, `raise_signal`, `block_signals` (system interface and G8) |
| std-errors-and-exceptions-library#8 | subset | resilience patterns: the computational parts |
| std-errors-and-exceptions-library#8.1 | subset | ChannelError enum (generated); channels and the `$rob` isolation are in the sync module and G8 |
| std-errors-and-exceptions-library#8.2 | done | BackoffKind, JitterKind, RetryPolicy (delay_for, raw_delay, run), CircuitBreakerConfig, CircuitBreaker, BulkheadGuard |
| std-errors-and-exceptions-library#8.3 | subset | ResilienceError (generated), backoff and jitter formulas checked against 324 oracle rows, RetryBudget (permille), CircuitBreaker (consecutive failure rule; the sliding window rate is not implemented), bulkhead with FIFO queue counts, RateLimiter (GCRA, 480 oracle requests), supervisor accounting, DeadLetterEnvelope; `Hedge`, `with_fallback`, async `execute` and `supervise` are G8 |
| std-errors-and-exceptions-library#8.4 | subset | JoinError as kind and payload code with is_transient and message; `join_all` and `select_any` are G8 |
| std-errors-and-exceptions-library#9 | blocked-by-rung | decorators (`$@ Retry`, `$@ Timeout` ...) are G6; the functions they wrap are in section 8 |
| std-errors-and-exceptions-library#9.1 | blocked-by-rung | decorator composition order (G6) |
| std-errors-and-exceptions-library#9.2 | subset | FaultInjector (every n-th call or permille from a seed, disabled build code); `assert_*` helpers are `$test` features (G6) |
| std-errors-and-exceptions-library#9.3 | subset | WarningCategory, WarningAction (generated) and WarningFilter with Default, Always, Once, Module, Ignore, Error |
| std-errors-and-exceptions-library#10 | blocked-by-rung | `$stmac` machines (G7); the transitions are implemented: breaker, retry run, supervisor accounting, panic state |
| std-errors-and-exceptions-library#10.1 | blocked-by-rung | error_propagation_and_unwind_fsm and its `$state_err_*` structs (G7) |
| std-errors-and-exceptions-library#10.2 | blocked-by-rung | circuit_breaker_fault_fsm and `$state_cb_*` (G7); CircuitBreaker implements closed, open, half open |
| std-errors-and-exceptions-library#10.3 | blocked-by-rung | supervisor_worker_recovery_fsm and `$state_sup_*` (G7); SupervisorState implements the restart window |
| std-errors-and-exceptions-library#10.4 | blocked-by-rung | retry_policy_fsm and `$state_retry_*` (G7); RetryPolicy_run implements attempting, backoff, succeeded, exhausted |
| std-errors-and-exceptions-library#11 | blocked-by-rung | `$export` lists (G4a); the facade uses `export: $all`; every name without a concrete form is in the name map below |
| std-errors-and-exceptions-library#12 | blocked-by-rung | custom error building: `$trait: FromError`, `$cls`, `$@ DeriveError`, `CustomErrorBuilder`, `CustomErrorCategory` (G5a, G5b, G6) |
| std-errors-and-exceptions-library#12.1 | blocked-by-rung | FromError trait (G5a) |
| std-errors-and-exceptions-library#12.2 | blocked-by-rung | CustomErrorBuilder (G5b); the same layering is ErrorValue_context |
| std-errors-and-exceptions-library#12.3 | blocked-by-rung | subclassed exceptions (G5b) |
| std-errors-and-exceptions-library#12.4 | subset | a custom category is a static ErrorCategory record with a unique id |
| std-errors-and-exceptions-library#12.5 | blocked-by-rung | `$@ DeriveError`, `$@ ErrorCodePrefix` (G6) |
| std-errors-and-exceptions-library#12.6 | blocked-by-rung | multi layer example (G5a, G5b) |
| std-errors-and-exceptions-library#12.7 | blocked-by-rung | DeriveError attribute reference (G6) |
| std-errors-and-exceptions-library#12.8 | informative | checklist |
| std-errors-and-exceptions-library#13 | done | the matrix: diag_registry_family names the family of every code range of the matrix |
| std-errors-and-exceptions-library#13.1 | subset | E6001..E6007: registry rows (code, name, id); the structs have float64 members (G2f) |
| std-errors-and-exceptions-library#13.2 | subset | E7001..E7011: the structs are defined once in the crypto library; the registry rows for those declared here |
| std-errors-and-exceptions-library#13.3 | subset | E7101..E7115 registry rows |
| std-errors-and-exceptions-library#13.4 | subset | E7201..E7220 registry rows |
| std-errors-and-exceptions-library#13.5 | subset | E8001..E8022 registry rows |
| std-errors-and-exceptions-library#13.6 | subset | E8101..E8116 registry rows |
| std-errors-and-exceptions-library#13.7 | subset | E8201..E8218 registry rows |
| std-errors-and-exceptions-library#14 | subset | E8301..E8317 registry rows (97 registry rows in all, every one checked against the doc) |
| std-errors-and-exceptions-library#15 | informative | thread safety, parity, tests |
| std-errors-and-exceptions-library#15.1 | informative | thread safety and ownership (the counters of the resilience types are single thread here) |
| std-errors-and-exceptions-library#15.2 | informative | performance notes |
| std-errors-and-exceptions-library#15.3 | informative | parity |
| std-errors-and-exceptions-library#15.4 | informative | extended thread safety table |
| std-errors-and-exceptions-library#15.5 | informative | performance notes expanded |
| std-errors-and-exceptions-library#15.6 | informative | migration table |
| std-errors-and-exceptions-library#15.7 | subset | tests: the oracle driven cases of `tests/stdlib/errors`; benchmarks need `$bench` (G6) |

## Name map: export symbols without a concrete declaration in this module

Registry structs of sections 13 and 14, carried as rows of `diag_registry` (the struct types need float64, G2f; rows exist for every one of them):
AddrTransMissError AllocatedSpaceViolationError AmbiguousSolution AttributeNotFound AuthenticationException BulkWriteError CassandraNoHostAvailable CatastrophicShutdownCheckpointError CatastrophicVmemFallbackError CertificateError CheckpointQuotaExceededError CheckpointRestoreCorruptOrIncompatibleError ClonePoolExhaustedOrFaultError CompactionOomExhaustedError CrawlError CurlFingerprintError CycleDetectedError DbDatabaseError DbDataError DbError DbIntegrityError DbInterfaceError DbInternalError DbNotSupportedError DbOperationalError DbProgrammingError DbWarning DisjointSetOutOfBounds DropItem DuplicateExtension DuplicateKeyError EdgeNotFound ElasticRouteSaturatedError ExtensionNotFound ForbiddenPhysicalAddressError ForbiddenVetraGotAccessError FrozenSlabWriteFault GotEpochExpiredError GradientOverflowNanError GradientPathCutError GraphError GraphFormatParseError HardwareEccUncorrectableError HeapUnderflowError HostSingletonCollisionError HttpStatusError IgnoreRequest IllegalRelocatedAccessError MerkleProofVerificationError MultipleResultsFound NapalmMergeConfigException NegativeCycleError Neo4jError NetconfRpcError NetmikoTimeoutException NetworkXNoCycle NetworkXNoPath NetworkXUnfeasible NodeNotFound NonParametricContainerError NonPlanarGraphError NoResultFound NoSuchElementException ObjectDeletedError OpenSslError PlaywrightError PlaywrightTimeoutError PplMlDlCollisionError PplStaticViolationError PyMongoError RedisError RedisLockError RequestException ScapyInterfaceError SocketTimeoutError SSHException SSLCertVerificationError SSLEOFError SSLError SSLSyscallError SSLWantReadError SSLWantWriteError SSLZeroReturnError StaleAddrRefError StaleDataError StaleElementReferenceException SyntheticGradDivergenceError TimeoutException TooManyRedirects TreeBalanceViolation TreeSerializationError UnfrozenMlInPplError UnsupportedGeneralNameType WantX509LookupError WatchError WebDriverException X509StoreContextError 

Exception hierarchy classes, implemented in the exceptions module as kind tables (the `$cls` form is G5b):
BadException current_exception DomainError Exception ExceptionPtr get_terminate LengthError LogicError make_exception_ptr NestedException OutOfRange OverflowError RangeError rethrow_exception rethrow_if_nested RuntimeError set_terminate SystemError terminate throw_with_nested uncaught_exceptions UnderflowError 

`$stmac` state structs (G7):
$state_cb_closed $state_cb_half_open $state_cb_open $state_err_abort_terminate $state_err_caught_handled $state_err_normal_exec $state_err_phase1_search $state_err_phase2_cleanup $state_err_raised $state_retry_aborted $state_retry_attempting $state_retry_backoff $state_retry_exhausted $state_retry_succeeded $state_sup_dlq_routed $state_sup_escalated $state_sup_healthy $state_sup_restarted $state_sup_trapped 

Everything else is a decorator, trait, generic container, test helper, signal installation or async function that needs the rung named in the section rows above (G2a Option and Result as enums, G3a generics, G5a traits, G5b classes, G6 decorators and closures, G7 stmac, G8 async and signals):
AffinityInvalidError AlreadyFinalized AlreadyUpdated any_error_to_exception ArithmeticError assert_err assert_err_kind AssertionFailure assert_ok assert_panics assert_throws assert_transient AssertUnwindSafe BadAlloc BadAnyCast BadArrayNewLength BadCast BadFunctionCall BadOptionalAccess BadTypeId BadVariantAccess BadWeakPtr bail_msg block_signals Bulkhead BulkheadPermit CancelledError Catch catch_unwind catch_warnings circuit_breaker_fault_fsm collect_all ConcurrentModification ConnectionError Context ControllerNotInitialized current_stack_depth CustomErrorBuilder CustomErrorCategory DecodeError DeriveError DoubleFaultTrap EncodeError ensure EoiSequenceError ErrorCodePrefix error_propagation_and_unwind_fsm exception_to_any_error ExecutionError Expected Fallback FilesystemError FixItSuggestion FlowchartParseError FormatError FromError FutureError HardwareIrqFault Hedge Idempotent ignore_signal IllegalState Infallible install_alt_stack install_fault_handler InternalError InterruptedError InterruptHandlerPanic InterruptStackOverflow InterruptStormError InvalidKey InvalidSignature InvalidTag InvalidToken InvalidUnwrap InvalidVectorError IoFailure IrqMaskTimeoutError IsErrorCodeEnum IsrHeapAllocForbidden IsrReentrancyViolation join_all KeyNotFound LedgerCommitException LinkError MapError nested_exceptions NestedExceptionTrap NonMaskableFault NoThrow NotImplemented NotYetFinalized Option OutOfMemoryFault PanicToResult panic_with ParseError partition_results PaymentDeclinedError PoisonError PrivilegeViolationError QuorumLostException raise_signal RateLimit Recover RegexError restore_default_signal Result resume_unwind Retry retry_policy_fsm run_in_trap_guard ScopeGuard select_any sequence set_warning_filter ShardQueryError signal_set signal_stream SoftIrqQueueFull SpuriousInterruptError StackFrame StackOverflowFault supervise supervisor_worker_recovery_fsm SymbolInfo Termination Timeout TimeoutError traverse try_collect TryLockFailure Unexpected UnsupportedAlgorithm UnsupportedOperation VectorCollisionError walk_stack warn WithContext with_fallback X509VerificationError 
