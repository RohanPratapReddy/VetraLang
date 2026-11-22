# execution engine: interfaces

Import `$import: $vm::executor;` with roots `en`, `bt` (`platform/vdk/lib`), `ec` (`engine_controls`). Reused: `$bt::str`, `$ec::control_registry` (`ctl_find_name`). Status values: `int64`, 0 success, else an `ERR_EXEC_*` code.

| Part | Functions |
| :-- | :-- |
| errors | `ERR_EXEC_*` (9440..9457, 9459), `exec_error_name` |
| models | `exec_model_find/name/streams/select`, `exec_vote_exact`, `exec_vote_dmr`, `exec_sime_should_scalarize` |
| tiers | `exec_tier_latency_ns`, `exec_tier_bandwidth_gbps`, `exec_migrate_cost_ns`, `exec_migrate_check` |
| traffic | `exec_throttle_state`, `exec_clone_target`, `exec_despawn_ready`, `exec_ckpt_interval_check`, `exec_ladder_level/action` |
| control | `exec_control_check` |
| host (level three; needs roots `stdlib` and `sc` = `std/core` for the sync base) | `exec_boot`, `exec_shutdown`, `exec_booted`, `exec_cpu_count`, `exec_tier_base`, `exec_tier_region_bytes`, `exec_pool_start`, `exec_pool_stop`, `exec_pool_workers`, `exec_task_set`, `exec_dispatch`, `exec_streams`, `exec_result`, `exec_last_value`, `exec_page_migrate`, `exec_checkpoint`, `exec_checkpoint_seq`, `exec_restore` |

Percentages and milliseconds are integers; the document's `0.85` style watermarks are passed as `85`. Floating tolerance voting is not offered (no floats).

`typed` (level 8): `Option`, `Result`, `ExecHost`, `LocalHost`, `exec_bring_up`, `exec_migrate`, `exec_vote_float`, `exec_fill_ratio`, `ExecJob` (`poll`, `take`).

`tiers` also holds `exec_tier_select(heat, first, second, jit, jit_tier)`: the tier policy of the JIT (zero below 10, one from 10, two from the first `--tierup` value); the JIT itself is `../jit`.
