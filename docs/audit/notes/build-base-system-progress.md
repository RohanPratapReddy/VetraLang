# Build progress: _base system packages

Scope: _base/{concurrency, crypto, diag, encoding, errors, fs, generics, hw, mem, os, pipe, re, routines, stdio, streams, sync, sys, time, ucf, uda, vetra_io_nio, vetra_lang, vetra_net, vetra_util} and _base/vpi.vtra.
State: code written only. Nothing compiled, run or reviewed.

## What was done

1. Real implementations ported from the former tree on branch dev (vetra/std/core, vetra/std/systems) into nested modules; imports rewritten to relative paths; level markers set to 6.
2. Imitation units (in memory stand ins for system effects, toy cryptography, units named after other languages) removed; remaining imitation bodies in errors, re, pipe, diag, errors signal and panic calls replaced by real kernel calls or explicit not supported results.
3. Newly written: stdio {byte_words, event_flags, pipes, selectors, completion_ring, scan, newline_text, vectored}; fs/native {watch, positional, attributes, relocate}; crypto/os_entropy; vetra_io_nio {byte_buffer, channels}; vetra_net/sockets; sync/thread_handle; folder facades.

## Per module counts

"ledger named" = rows of docs/std/ledger with a vetra_name whose vetra_module is the package. "defined names" counts top level definitions and enum variants found by script (approximate). Rows "unmapped" carry no vetra_name: they are names of other languages that were not mapped one by one, so how many of them the written code covers is unknown.

| module | files | lines | defined names | ledger named | present | missing | ledger rows | of them unmapped |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| concurrency | 9 | 1075 | 150 | 1 | 1 | 0 | 2104 | 2036 |
| crypto | 17 | 6927 | 457 | 0 | 0 | 0 | 0 | 0 |
| diag | 69 | 10583 | 1249 | 2 | 2 | 0 | 8 | 0 |
| encoding | 107 | 26809 | 1933 | 1 | 1 | 0 | 804 | 803 |
| errors | 20 | 8925 | 1342 | 49 | 49 | 0 | 505 | 454 |
| fs | 17 | 5043 | 552 | 2 | 2 | 0 | 1933 | 1927 |
| generics | 34 | 4298 | 528 | 2 | 2 | 0 | 1265 | 1094 |
| hw | 152 | 15853 | 2758 | 0 | 0 | 0 | 0 | 0 |
| mem | 37 | 11817 | 1347 | 2 | 2 | 0 | 480 | 474 |
| os | 94 | 16464 | 2953 | 20 | 20 | 0 | 40 | 0 |
| pipe | 1 | 1260 | 67 | 0 | 0 | 0 | 0 | 0 |
| re | 7 | 4987 | 289 | 3 | 3 | 0 | 7531 | 7528 |
| routines | 13 | 2861 | 324 | 0 | 0 | 0 | 897 | 897 |
| stdio | 18 | 3528 | 583 | 25 | 25 | 0 | 1603 | 1562 |
| streams | 6 | 999 | 166 | 0 | 0 | 0 | 433 | 428 |
| sync | 22 | 3776 | 615 | 2 | 2 | 0 | 166 | 164 |
| sys | 36 | 5034 | 598 | 0 | 0 | 0 | 0 | 0 |
| time | 20 | 6170 | 536 | 3 | 3 | 0 | 4743 | 4733 |
| ucf | 1 | 2629 | 383 | 0 | 0 | 0 | 0 | 0 |
| uda | 4 | 48597 | 3452 | 0 | 0 | 0 | 0 | 0 |
| vetra_io_nio | 2 | 208 | 36 | 0 | 0 | 0 | 0 | 0 |
| vetra_lang | 14 | 2538 | 495 | 0 | 0 | 0 | 0 | 0 |
| vetra_net | 32 | 6393 | 723 | 0 | 0 | 0 | 0 | 0 |
| vetra_util | 6 | 2195 | 344 | 0 | 0 | 0 | 0 | 0 |
| total | 738 | 198969 | 21880 | 112 | 112 | 0 | 22512 | 22100 |

## Remaining

* Unresolved import: encoding/text_locale/numeric.vtra and encoding/config_readers (3 statements) import _base/math/decimal_float, which belongs to the math builder and did not exist when this ended. container/math/decimal is a different unit.
* Imports into stdlib/crypto and stdlib/net/transport resolve to folders written by the stdlib builder; that the imported names match is unverified.
* 22,100 ledger rows pointing at these packages are unmapped (largest: re 7,528, time 4,733, concurrency 2,036, fs 1,927, stdio 1,562, generics 1,094).
* Items the former tree itself records as blocked, subset or not built (counts per checklist; they describe the ported code unless closed above: stdio scan, pipes, selectors, vectored and descriptor calls; fs watching, positional access, locks, attributes, mounts, tree copy):
- docs/.vetra/std/core/application_dirs/GAPS.md: 4 stub
- docs/.vetra/std/core/bit_fields/GAPS.md: 2 stub
- docs/.vetra/std/core/builtins_ref/GAPS.md: 4 subset, 1 blocked
- docs/.vetra/std/core/cli_args/GAPS.md: 9 subset
- docs/.vetra/std/core/clib/GAPS.md: 10 subset, 3 blocked
- docs/.vetra/std/core/compress/GAPS.md: 5 blocked, 11 subset
- docs/.vetra/std/core/concurrency/GAPS.md: 1 blocked, 1 not built
- docs/.vetra/std/core/config_readers/GAPS.md: 2 subset
- docs/.vetra/std/core/contextvars/GAPS.md: 2 subset, 1 stub
- docs/.vetra/std/core/debug/GAPS.md: 4 blocked, 7 subset
- docs/.vetra/std/core/encoding/GAPS.md: 10 subset, 6 blocked
- docs/.vetra/std/core/errors/GAPS.md: 52 subset, 28 blocked
- docs/.vetra/std/core/flowchart_rules/GAPS.md: 1 blocked, 1 not built
- docs/.vetra/std/core/fs/GAPS.md: 5 blocked, 14 subset
- docs/.vetra/std/core/future_typing_annotations/GAPS.md: 2 subset
- docs/.vetra/std/core/generic_programming/GAPS.md: 3 subset, 3 blocked
- docs/.vetra/std/core/hash/GAPS.md: 18 subset, 10 blocked, 2 not built
- docs/.vetra/std/core/higher_order_functions/GAPS.md: 4 blocked, 3 subset
- docs/.vetra/std/core/hooks/GAPS.md: 2 blocked
- docs/.vetra/std/core/html_entities/GAPS.md: 1 subset, 1 stub
- docs/.vetra/std/core/http_servers/GAPS.md: 9 subset, 2 blocked
- docs/.vetra/std/core/identifiers/GAPS.md: 4 stub
- docs/.vetra/std/core/import_system/GAPS.md: 4 blocked, 6 subset, 1 stub
- docs/.vetra/std/core/interactive_shell/GAPS.md: 6 subset
- docs/.vetra/std/core/io/GAPS.md: 13 subset, 4 blocked
- docs/.vetra/std/core/lang_services/GAPS.md: 5 subset, 3 blocked
- docs/.vetra/std/core/legacy_net_clients/GAPS.md: 4 subset, 1 blocked
- docs/.vetra/std/core/lint_analysis/GAPS.md: 6 subset, 3 blocked, 4 not built
- docs/.vetra/std/core/logging_lib/GAPS.md: 12 subset, 1 blocked
- docs/.vetra/std/core/mail_protocols/GAPS.md: 7 subset
- docs/.vetra/std/core/mem/GAPS.md: 14 subset, 6 blocked
- docs/.vetra/std/core/native_ffi/GAPS.md: 5 subset, 1 blocked
- docs/.vetra/std/core/operator_funcs/GAPS.md: 5 subset
- docs/.vetra/std/core/os_services/GAPS.md: 4 subset, 1 not built
- docs/.vetra/std/core/platform_info/GAPS.md: 1 not built
- docs/.vetra/std/core/pretty_print/GAPS.md: 3 subset, 1 blocked
- docs/.vetra/std/core/profiler/GAPS.md: 11 subset, 3 blocked
- docs/.vetra/std/core/profiling_inspection/GAPS.md: 7 subset, 3 blocked
- docs/.vetra/std/core/regex/GAPS.md: 5 subset, 6 blocked
- docs/.vetra/std/core/routines/GAPS.md: 4 subset, 1 blocked
- docs/.vetra/std/core/sched/GAPS.md: 2 subset, 1 not built
- docs/.vetra/std/core/schema_rules/GAPS.md: 5 stub
- docs/.vetra/std/core/serialization_marshal/GAPS.md: 2 not built, 5 subset, 2 blocked
- docs/.vetra/std/core/streams/GAPS.md: 7 subset, 2 blocked, 1 not built
- docs/.vetra/std/core/strings_format/GAPS.md: 8 subset, 3 blocked
- docs/.vetra/std/core/syntax_highlighting/GAPS.md: 6 subset, 5 not built, 1 blocked
- docs/.vetra/std/core/sys_runtime/GAPS.md: 5 subset
- docs/.vetra/std/core/testing/GAPS.md: 13 subset, 3 blocked
- docs/.vetra/std/core/text_locale/GAPS.md: 1 subset, 1 blocked
- docs/.vetra/std/core/time/GAPS.md: 10 blocked, 8 subset
- docs/.vetra/std/core/unix_services/GAPS.md: 1 stub, 1 subset
- docs/.vetra/std/core/url_tools/GAPS.md: 9 subset
- docs/.vetra/std/core/user_credentials/GAPS.md: 4 subset
- docs/.vetra/std/core/utilities/GAPS.md: 13 subset, 6 blocked
- docs/.vetra/std/core/windows_services/GAPS.md: 4 subset, 1 blocked
- docs/.vetra/std/systems/bus/GAPS.md: 5 subset, 2 blocked, 1 not built
- docs/.vetra/std/systems/container_images/GAPS.md: 4 stub
- docs/.vetra/std/systems/daemon/GAPS.md: 4 subset, 1 not built
- docs/.vetra/std/systems/driver/GAPS.md: 3 subset, 2 blocked, 1 not built
- docs/.vetra/std/systems/engine/GAPS.md: 4 subset
- docs/.vetra/std/systems/firmware/GAPS.md: 5 subset
- docs/.vetra/std/systems/interrupts/GAPS.md: 7 subset, 1 not built
- docs/.vetra/std/systems/kernel/GAPS.md: 4 subset, 1 not built
- docs/.vetra/std/systems/process/GAPS.md: 4 subset, 1 not built
- docs/.vetra/std/systems/simd/GAPS.md: 4 subset
- docs/.vetra/std/systems/supervisor_sync/GAPS.md: 9 subset, 1 not built

## Explicit not supported results (recorded)

* errors: installing a fault handler, dumping tracebacks, print_stack, clear_frames, signal_stream, at_exit by identifier (signal handlers need a return trampoline; functions cannot be looked up by identifier).
* errors: resume_unwind ends the process as an unhandled panic (no unwinder). run_in_trap_guard runs the body without catching hardware traps.
* re: search_directory and search_directory_streaming.
* pipe: PplPipelineHandle.forward_backward_microbatches.
* stdio: kqueue and devpoll.
* re: purge, cache_info and set_cache_capacity describe a compile cache that does not exist (not changed).

## Unverified assumptions

* The ported code uses the former dialect: $sys_call with a call number, &[uint8] slices, $fn:"name", integer status results. The current compiler under vetra/vdk/tools/vetrac/compl has no $sys_call; $sys_call, $slice and $fence forms are assumed to be accepted later.
* Linux x86_64 call numbers and record layouts in the newly written units come from knowledge of the kernel interface, not from a test.
* Package facades declare the new nested modules; their names are reached by nested path. Only stdio re-exports a selection at package level. Facades of packages whose old units were removed no longer re-export the removed names.
* Generated instance units (folders named stamped) were copied without their templates and drift check.
* File names that carry algorithm names with digits (sha256, sha512, uuid_md5, crc) were kept; comments keep specification section numbers.
* Destinations assumed for other builders: _base/math/decimal_float, stdlib/crypto, stdlib/net/transport.
* uda, ucf, pipe, vetra_lang (older unit), mem allocators, encoding caches and codecs, time calendar units were kept as they were; they were screened by a heuristic only, not read.

## Deferred

* Nothing in these packages was derived from docs/adv-math-calc; no module deferred for it.

## Decisions taken

* Prefer the former real code over rewriting; nested modules, never flattened.
* Remove an imitation unit rather than keep it beside the real module.
* docs/std/ledger was not edited.

## Removed units and their exported names

* sync: removed names: SYNC_CACHE_LINE_PAD SYNC_GATE_RETRY_MAX SYNC_RING_RETRY_MAX SYNC_SEQ_RETRY_MAX SYNC_CRITICAL_INSN_MAX SyncError Ring0SyncError MemoryOrder SyncMemScope sync_order_valid_for_load sync_order_valid_for_store sync_order_valid_for_cas_failure sync_error_code ring0_error_code $state_sync_unlocked $state_sync_locked_uncontended $state_sync_contended_spinning $state_sync_parked_waiter $state_sync_handoff_waking $state_sync_timed_out sync_lock_contention_fsm sync_core_smoke_test atomic_thread_fence atomic_signal_fence AtomicBool AtomicI64 AtomicU64 AtomicPtr AtomicFlag AtomicStampedRef AtomicMarkableRef SeqLock StripedCounter64 sync_atomics_smoke_test Mutex TimedMutex RecursiveMutex RwLock SpinLock TicketSpinLock McsQueueLock CondVar UniqueLockGuard SharedLockGuard ScopedLock sync_locks_condvar_smoke_test CountingSemaphore BinarySemaphore Latch Barrier OnceFlag OnceLock LazyLock HazardPointerDomain EpochReclaimer Ring0CommitGate IpiTlbAckRing sync_coordination_ring0_smoke_test TreiberLockFreeStack MichaelScottLockFreeQueue VyukovBoundedMpmcRing LamportSpscRing ClhQueueLock FairRwSpinLock EventCountWaiter PhaserSynchronizer ExchangerSlot FlatCombiningQueue WaitFreeSnapshotRegister sync_sync_ext_smoke_test JavaAqsSynchronizer JavaStampedLock JavaTieredPhaser JavaExchangerArena JavaCyclicBarrier JavaVarHandleFence GoStarvingMutex GoRwMutexBatch GoWaitGroup64 GoOnceValueCell GoSyncMapDual JsAtomicsFutexQueue PyThreadingRLock PyCriticalSection RFlockDescriptor RSynchronicityMutex sync_sync_polyglot_smoke_test CppAtomicRefSlot CppLatch CppPhaseBarrier CppCountingSemaphore LinuxFutex2Waitv UserspaceRcuGrace CppClhQueueLock CppMcsQueueLock TicketBackoffSpinLock ParkingLotRawMutex ParkingLotBucketTable RustSeqLockCell RustLazyOnceCell sync_sync_systems_polyglot_smoke_test
* concurrency: removed names: CONC_DEFAULT_STACK_BYTES CONC_MIN_STACK_BYTES CONC_MAX_RECURSION_DEPTH CONC_DEFAULT_GRAIN_SIZE ConcError ThreadPriority FutureStatus CpuAffinityMask conc_error_code $state_cnc_created $state_cnc_runnable $state_cnc_running $state_cnc_parked $state_cnc_detached $state_cnc_panicked $state_cnc_joined conc_thread_lifecycle_fsm concurrency_core_smoke_test conc_hardware_concurrency ThreadBuilder Thread JThread ThreadLocalStorage NumaAffinityPolicy concurrency_threads_smoke_test SharedFuture Future Promise PackagedTask ThreadPoolExecutor WorkStealingPool par_for_range par_reduce_range async_spawn concurrency_futures_executors_smoke_test BoundedMpmcChannel UnboundedMpscChannel OneshotChannel BroadcastChannel WatchChannel SelectMultiplexer concurrency_channels_actors_smoke_test ActorMailbox ActorSupervisorTree ForkJoinTaskPool ParallelChunkSplitter BarrierPhaseCoordinator ReadCopyUpdateDomain QuiescentStateReclaimer ScopedThreadGroup AsyncMutexQueue AsyncSemaphoreQueue TimeoutRaceCombinator concurrency_concurrency_ext_smoke_test ForkJoinWorkQueue CompletableFutureDag FlowSubmissionPublisher AkkaActorSupervision JsWebWorkerPort JsBroadcastChannelBus JsWebLockManager PyThreadPoolExecutor PyProcessPoolTracker PyBiasedRefcountSlot RFutureClusterRegistry RParallelForkScheduler RcppParallelGrainSplitter RMiraiDaemonRouter concurrency_concurrency_polyglot_smoke_test CppStopTokenSource CppJthreadController TbbFlowGraphNode TbbLimiterNode OmpScheduleChunker GoErrGroup GoSingleflightGroup GoSelectCasePermuter GoFanOutPipeline RayonSplitThief CrossbeamArrayChannel CrossbeamSelectOp ActixMailboxRouter FlumeMpmcQueue concurrency_concurrency_systems_polyglot_smoke_test
* os: removed names: OsEnvEntry OsEnvTable os_getcwd_sim os_umask_set PlatformInfo os_uname_info PasswdEntry GroupEntry OsNetrcRecord NetrcCredentials UserCredentials os_platform_creds_smoke_test OS_TERMIOS_ECHO OS_TERMIOS_ICANON OS_TERMIOS_ISIG OS_TERMIOS_OPOST OS_TERMIOS_ICRNL OS_TERMIOS_IXON OS_TERMIOS_CS8 TermiosConfig PtyPair RlimitSpec SyslogClient FcntlCmd os_fcntl_apply OsRegEntry WinRegKey MsvcrtConsole OsWinHandleSlot WinHandleTable os_unix_windows_services_smoke_test OsCmdEnvPair ProcessCommand ExitStatus ChildProcess StdioPipe SharedMemorySegment PosixMessageQueue CpuAffinitySet ClibHeaderBridge DynamicLibrary CTypeLayout FfiCif FfiClosure os_process_ipc_ffi_smoke_test EpollEventLoop KqueueEventFilter SignalActionTable SignalMaskSet ProcessGroupTable DaemonPidFileLock UnixDomainSocketFrame Elf64HeaderParser PeCoffHeaderParser PosixShmRingChannel ResourceQuotaEnforcer EnvironmentPathResolver os_os_ext_smoke_test PosixSpawnFileActions LinuxClone3Namespaces LinuxUserNsIdMap CgroupV2Controller CgroupV2PsiMonitor SeccompBpfFilterTable PosixRlimitTable ElfDlopenSymbolCache os_os_polyglot_smoke_test JavaProcessHandleTree JavaServiceLoaderRegistry JavaForeignLinkerDescriptor GoExecCmdSupervisor GoSignalNotifyContext GoSysProcAttrCreds GoOsRootTraversalGuard RustNixCapBitset RustLibloadingCache RustSignalHookSelfPipe NodeOsCpuLoadMetrics NodeChildProcessStdio PyOsSchedAffinityMask PySubprocessTimeoutFsm PyPtyMasterSlavePair RProcessxSupervisor RUtilsLockfileTimeout os_os_systems_polyglot_smoke_test
* fs: removed names: SyncFile BufferedFileReader BufferedFileWriter AtomicFileWriter LineCache FileCmp fs_sync_file_smoke_test AsyncFile IoUringFileQueue DirectNvmeBlockDevice MemoryMappedFile AdvisoryFileLock TempFile TempDir shutil_copy_tree shutil_move shutil_disk_usage fs_async_file_nvme_smoke_test VfsInodeTable VfsDentryCache PathMountTable InotifyWatchTable FileDescriptorTable TarArchiveHeader ZipLocalFileHeader WalJournalLog MappedRingFile DirectoryDiffScanner fs_fs_ext_smoke_test JavaNioWatchService JavaFileLockOverlapTree JavaPosixPermMask JavaSecureDirStream JsFileSystemWritableSwap NodeFsPromisesGlob PyPathlibPureEngine PyShutilDirfdTree PyFnmatchTranslator PyFilecmpDigestCache RFsPathNormalizer RConnectionFsTable fs_fs_polyglot_smoke_test CppFsCopyOptionsEngine CppWeaklyCanonicalNormalizer LinuxIoUringSqeRing LinuxOpenat2ResolveSandbox LinuxInotifyWatchTable GoIoFsValidPathSandbox GoEmbedFsRadixTable GoFilepathVolumeClean RustCaminoUtf8Path RustWalkDirCursor RustGitignoreRuleMatcher RustNamedTempFileAtomic RustNotifyDebouncer fs_fs_systems_polyglot_smoke_test
* sys: removed names: SysRuntimeConfig BuiltinsCatalog ModuleSpec ImportFinder ImportLoader sys_runtime_builtins_smoke_test EventBusPubSub PluginRegistryTable FeatureFlagEvaluator CircuitBreakerState TelemetryCounterRegistry StructuredConfigMerger CommandLineSubcommandRouter DiagnosticSpanStack RuntimeMemoryStatsCollector ModuleDependencyGraph SemVerVersion sys_sys_ext_smoke_test CppAtExitLifoStack GnuGetoptLongParser DwarfEhFrameCursor SanitizerAsanShadowMap SanitizerTsanVectorClock JavaRuntimeShutdownHooks JavaStackWalkerStream JavaThreadMxDeadlockDetector JavaClassLoaderLayer GoSoftMemoryLimiter GoFlagSetRegistry GoContextCancelCause sys_sys_polyglot_smoke_test RustPanicHookCatcher RustClapCommandSpec RustEnvLogFilter RustBacktraceResolver NodeProcessNextTickQueue NodeUtilParseArgs PySysMonitoringTool PyAuditHookChain PyGcGenerationTracker ROptionsScopedRegistry RWithrDeferStack ROptparseCliMessenger sys_sys_systems_polyglot_smoke_test
* routines: removed names: LoomVirtualThreadCarrier LoomContinuationScope StructuredTaskScope ScopedValueSnapshot JsEventLoopScheduler JsPromiseWithResolvers JsAsyncDisposableStack PyAsyncioTaskGroup PyContextVarsHamt RCoroGenerator RLaterEventLoop RPromisesChain routines_routines_polyglot_smoke_test CppCoroutinePromise CppSymmetricTransfer StdExecSenderPipeline StdExecRunLoop StdExecWhenAllState BoostFiberStealer GoGmpLocalRunQueue GoGmpGlobalScheduler GoSysmonPreemptor GoStackCopier TokioWorkerStealer TokioCoopBudget TokioJoinSet TokioCancelTree RustWakerVtableState FuturesUnorderedQueue routines_routines_systems_polyglot_smoke_test
* mem: removed names: PanamaArena PanamaMemorySegment PanamaStructLayout JavaCleanerQueue JfrHeapSampler GoMspanAllocator GoRuntimePinner GoWeakPointerTable GoArenaChunk JsResizableArrayBuffer JsSharedArrayBufferRing JsDataViewCursor JsFinalizationRegistry PyTracemallocDiff PymallocArenaPool PySharedMemList RLobstrInspector RAltrepCompactSeq RGcGenerationPool mem_mem_polyglot_smoke_test JemallocTcacheBin JemallocExtentDecay MimallocPageShard TcmallocTransferCache PmrMonotonicBuffer PmrUnsyncPool OutPtrAdapter ProvenanceLaunderSlot BumpaloArena TypedArenaPool ArcSwapCell PinGuard MaybeUninitTracker SmallVecBuffer mem_mem_systems_polyglot_smoke_test
* hw: removed names: HwIdtGateType HwCapRights IdtBuilder LocalApic GicV3Controller RiscvPlic InterruptDisableGuard IsrErrorBridge CapabilityToken MmioRegion DmaRingDescriptor IommuDomain hw_interrupts_kernel_driver_smoke_test HwI2cSpeed HwSpiMode HwPowerState HwRestartStrategy I2cController SpiBus CanFrame PcieConfigSpace AcpiTableHeader PowerStateGovernor DaemonSupervisor ServiceWatchdog VpuExecutionEngine OciImageManifest hw_bus_firmware_daemon_engine_smoke_test UrlParsed MimeTypeTable RobotsRule BasicHttpServer SmtpEnvelope HwImapSessionState ImapCommand BaseFtpSession CmathFunctions DecimalFloat128 BasicStatsAccumulator hw_core_net_math_helpers_smoke_test NvmeSubmissionQueue NvmeCompletionQueue VirtioSplitVring PcieBarAllocator PcieMsixTable UsbTransferUrb CanFdFrameCodec FdtDeviceTreeParser AcpiMadtEntry SimdMatrix4x4F64 SimdCrc32cAccelerator CpuTopologyCacheMap ThermalGovernorLoop hw_hw_ext_smoke_test Avx512MaskRegister SimdLane256I32 ArmSvePredicateReg RiscvRvvConfigState LinuxPmuCounterGroup PcieCapWalker NvmeQueuePairDoorbell I2cSpiBusFrame hw_hw_polyglot_smoke_test JavaVectorSpeciesMask GoCpuFeatureMatrix GoNetipAddrPrefix RustEmbeddedHalGpio RustSmoltcpCubicBbr WasmSimd128Lane WebGpuDispatchGrid PySocketCmsgAncillary RBlasThreadConfig FpuEnvStatusRegister hw_hw_systems_polyglot_smoke_test
* diag: removed names: GtestExpectMatrix GbenchComplexityEstimator SpdlogAsyncRingSink JmhConfidenceInterval Slf4jMdcStack JfrEventRingChunk GoFuzzCorpusMutator GoSlogRecordHandler GoPprofFoldedStack diag_diag_polyglot_smoke_test RustTracingSubscriber CriterionBootstrapStats ProptestValueShrinker MietteSourceSpanRenderer W3cTraceparentContext OtelSpanExporter PytestFixtureDag HypothesisChoiceTree RWaldoToleranceDiff RRlangTraceBackTree RBenchMarkResult diag_diag_systems_polyglot_smoke_test
* crypto: removed names: Sha256StreamingState ChaCha20BlockState Poly1305TagState AesKeySchedule256 GhashFieldMul MontgomeryModularArith ShamirSecretSharing PedersenCommitmentSlot MlKemLatticeRing MlDsaHintTable NoiseHandshakeState Tls13RecordHeader Asn1DerTlvCodec PemArmorCodec JwtCompactClaims crypto_crypto_ext_smoke_test OpenSslEvpCipherCtx LibsodiumSecretboxXsalsa20 LibsodiumArgon2idKdf LibsodiumBlake2bTreeHash LibsodiumGuardedMlock JavaPkcs12KeyStore JavaAesKeyWrapRfc3394 JavaAesSivDeterministic JavaSp80090aDrbg GoTls13KeySchedule GoCryptoSubtleOps GoMlKem768Fips203 GoSlhDsaFips205 crypto_crypto_polyglot_smoke_test RustSubtleChoice RustMerlinStrobeTranscript RustEd25519BatchVerifier RustZeroizeOnDropGuard RustTurboShake128 WebCryptoJwkRecord JoseJwtVerifier PySecretsCsprng PyFernetTokenEngine RDigestVectorHasher ROpensslKeypairVault RSodiumSipHash24 crypto_crypto_systems_polyglot_smoke_test
* encoding: removed names: CompFlushMode CompDeflateStrategy DeflateCompressor GzipStream ZlibStream Bzip2Block LzmaFilter ZstdFrameCompressor Lz4FastBlock encoding_compress_smoke_test CppFmtSpecParser SimdjsonStructuralTape CppProtobufWireCodec FlatBufferVtableReader JavaBase64MimeCodec JavaCharsetErrorHandler CborMajorTypeCodec GoCsvRfc4180Parser GoPemBlockCodec GoAscii85Codec encoding_encoding_polyglot_smoke_test RustSerdeDataValue RustBincodeWireCodec RustPostcardVarint RustLz4BlockCodec RustZstdFrameHeader JsStructuredCloneGraph JsPunycodeBootstring PyPickleOpcodeVm PyTomlibTableParser PyTarUstarHeader RReadrColGuesser RJsonliteFrameOrient RRdsXdrStreamHeader encoding_encoding_systems_polyglot_smoke_test
* generics: removed names: JavaWildcardVarianceSolver JavaMethodHandleChain JavaMutableCallSite JavaSwitchPointGuard JavaSealedExhaustivenessMatrix Tc39DecoratorContext TsStructuralAssignability JsProxyTrapTable PyPep695TypeParamSpec PyC3MroLinearizer PySingleDispatchRegistry RS3MethodTable RS4DispatchEngine RR6ClassGenerator RS7ClassSpec RRlangQuosureEnv RVctrsPtype2Coercer generics_generics_polyglot_smoke_test CppConceptConstraintTable CppTypeTraitMatrix CppSfinaeOverloadRanker CppInplaceFunctionBox CppCrtpMixinComposer CppStaticMetaInfoNode GoStructTagParser GoInterfaceItabCache GoOrderedConstraintSet RustTraitCoherenceChecker RustDynTraitVtable RustPhantomVarianceTable RustGatFamilyInstantiator RustPinProjectDescriptor generics_generics_systems_polyglot_smoke_test
* time: removed names: JavaInstantClock JavaTemporalAdjusters JavaZoneRulesResolver JavaChronoFieldValidator Tc39TemporalPlainDate Tc39TemporalDurationIso Tc39TemporalDisambiguator JsPerformanceTimeline PyPep495FoldResolver PyRfc5545RRuleIter PyTzifTransitionTable RPosixCtLtConverter RLubridateEngine RHmsTimeVector RClockResolvePolicy time_time_polyglot_smoke_test CppChronoYearMonthDay CppUtcLeapSecondTable CppGpsTaiClock PosixTimerfdCoalescer GoDualClockTime GoTimerFourHeap GoReferenceLayoutEngine RustJiffZonedClock TokioHashedWheelTimer6x64 RustQuantaTscClock time_time_systems_polyglot_smoke_test
* streams: removed names: DEFAULT_STREAM_BUFFER_SIZE PRINT_STACK_STAGING_BYTES CONSOLE_RING_BACKPRESSURE_BYTES FORMAT_BASE_FIELD FORMAT_ADJUST_FIELD FORMAT_FLOAT_FIELD FORMAT_DEFAULT_MASK MANIP_SETW MANIP_SETPRECISION MANIP_SETFILL MANIP_SETBASE MANIP_SETIOSFLAGS MANIP_RESETIOSFLAGS STRM_O_RDONLY STRM_O_WRONLY STRM_O_RDWR STRM_O_CREAT STRM_O_EXCL STRM_O_TRUNC STRM_O_APPEND STRM_O_DIRECT IoStateFlags OpenMode SeekDir FormatFlags StreamError open_mode_to_posix_flags StreamBufHooks Insertable Extractable StreamManip BasicStreamBuf IosBase IStream OStream IOStream cin cout cerr clog sync_with_stdio FileBuf IFStream OFStream FStream StringBuf StringStream IStringStream OStringStream OSpanStream ISpanStream setw setprecision setfill setbase setiosflags resetiosflags fixed scientific hexfloat defaultfloat hex dec oct boolalpha noboolalpha showbase noshowbase showpoint noshowpoint showpos noshowpos uppercase nouppercase unitbuf nounitbuf left right internal quoted endl flush flush_manip ends ws skipws noskipws OSyncStreamBuf OSyncStream emit_on_flush noemit_on_flush flush_emit print println eprint eprintln fprint_stream vprint_unicode vprint_nonunicode format_to_stream IStreamIterator OStreamIterator IStreamBufIterator TeeStream LimitedStream ChainStream copy_stream $state_strm_uninit $state_strm_buffering $state_strm_sync_emit $state_strm_eof $state_strm_fault $state_strm_closed stream_buffer_flush_fsm StreamFrameRecord StreamStateRecord streams_container_stream_frame_encode streams_container_stream_frame_decode streams_container_stream_state_encode streams_container_stream_state_decode streams_lib_smoke_test
* sys: removed names: HookEntry HookChain HookRegistry PreCallHook PostCallHook AuditHookTable AtexitRegistry GcController SysTraceHook UnraisableHook sys_hooks_gc_atexit_smoke_test
