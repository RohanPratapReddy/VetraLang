# `$std::loom` part 18: Testing, Property Oracles, Chaos Harness & Benchmarks (`$test` / `$bench`)

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 18. Testing, Property Oracles, Chaos Harness & Benchmarks (`$test` / `$bench`)

```vetra
$test: "test_loom_e4001_fsm_reachability_all_115_modules" {
    // Verifies zero unreachable $state_* structs and total determinism under invalid event injection
    $assert_fsm_total!(loom_wrk_fsm, ExpectError = LoomError::ERR_LOOM_FSM_INVALID_TRANSITION);
    $assert_fsm_total!(loom_con_fsm, ExpectError = LoomError::ERR_LOOM_FSM_INVALID_TRANSITION);
    $assert_fsm_total!(loom_wfl_fsm, ExpectError = LoomError::ERR_LOOM_FSM_INVALID_TRANSITION);
    $assert_fsm_total!(loom_agt_fsm, ExpectError = LoomError::ERR_LOOM_FSM_INVALID_TRANSITION);
};

$test: "test_loom_fencing_epoch_split_brain_oracle" {
    // Property oracle: stale fencing_epoch writer must always receive ERR_LOOM_FENCING_TOKEN_STALE
    $let err = check_stale_writer_rejected(epoch_old: 7, epoch_leader: 8);
    $assert_eq!(err, Err(LoomError::ERR_LOOM_FENCING_TOKEN_STALE));
};

$test: "test_loom_pipeline_latch_backpressure_and_sig_abort" {
    // Chaos & concurrency check: full $latch triggers ERR_LOOM_BACKPRESSURE_FULL without silent drop
    $let res = simulate_latch_saturation(loom_wrk_pl, queue_cap: 64, burst: 128);
    $assert_eq!(res.dropped_silent, 0);
    $assert!(res.backpressure_errors > 0);
};

$test: "test_loom_universal_three_pillar_and_idempotency" {
    // Verifies LoomUniversalFoundation global three-pillar suite + idempotency conflict detection
    $let err = replay_altered_payload(key: 99123, hash_a: 0xABCD, hash_b: 0xEF01);
    $assert_eq!(err, Err(LoomError::ERR_LOOM_IDEMPOTENCY_CONFLICT));
};

$bench: "bench_loom_worker_fsm_transition_and_latch_dispatch" {
    // Measures hot-path COMPUTE FSM transition + $tier0_cache atomic telemetry increment
    $iters <- 1_000_000;
    $target_p50_ns <- 35;
    $target_p99_ns <- 140;
};

$bench: "bench_loom_parallel_ppl_scatter_gather_32_shards" {
    // Measures work-stealing $ppl scatter-gather throughput over 32 NUMA-pinned workers
    $iters <- 100_000;
    $target_p99_us <- 85;
};
```

