# tier_binding: interfaces

Code `vetra/platform/vvm/compression/tier_binding/` (sub-modules `hotness`, `binding`, `spill`, `prefetch`, `extract`); import `$vvm::compression::tier_binding`. Design: `docs/platform/vvm/41` section 3. Test: `cmp_tier_binding` (84 checks).

| Function | Purpose |
| :-- | :-- |
| `cmp_tb_recency(idle)`, `cmp_tb_hotness(hits, idle)` | Q10 halving table, frequency times recency |
| `cmp_tb_policy_default/ok(&CmpTbPolicy)` | defaults 8192, 4096, 1024, 256, cooldown 1000 ms, gate 514457, neural_min 256; ok needs warm_down < warm_up <= hot_down < hot_up |
| `cmp_tb_class_next(&p, cur, score, since_move_ms, pinned)`, `cmp_tb_bind(&p, class, entropy_q16, size, &CmpTbBind)`, `cmp_tb_decide(&p, ..., &CmpTbOut)` | class with hysteresis and cooldown, class to tier and codec, the full decision (move, why) |
| `cmp_tb_spill_pick(used, capacity, hi_pm, lo_pm, score, size, flags, count, order, &CmpRes)` | victims above the high watermark; `ERR_CMP_QUOTA_EXCEEDED` when pinned blocks make the low watermark unreachable |
| `cmp_tb_direction(prev, cur)`, `cmp_tb_prefetch(&CmpAq, resident, count, prev, cur, window, &CmpRes)`, `cmp_tb_demand(&CmpAq, block, &CmpRes)` | `async_io` requests, nearest first |
| `cmp_tb_span_range(f, off, len, &CmpTbSpan)`, `cmp_tb_piece(&span, block, &CmpRes)` | blocks and pieces of a byte range of a routed set |
| `cmp_tb_arena_init/find/resident/pin/unpin/get`, `cmp_tb_read_range(...)` | the hot arena (up to 16 slots, LRU, pinnable) |

Tests: recency and product tables, policy rejects, every threshold edge (one below, exactly at), cooldown, pinned, bind table, decide, oscillation (18 moves in 200 windows with cooldown, none inside the band, checked against an independent awk simulation), spill chooser by hand (order, ties, pinned, unreachable, no underflow, hostile arguments), prefetch order, clipping, coalescing, demand lane, full queue, spans and pieces, arena LRU, pin, quota, failed decode leaves it unchanged, whole set through two slots.

## Second round: hooks

`hooks/tiers` (`cmp_tbh_probe_ram`, `_probe_file`, `_probe_device`, `cmp_tbh_reg_add`, `cmp_tbh_alloc`, `cmp_tbh_put`, `cmp_tbh_get`), `hooks/blocks` (`cmp_tbh_mgr_init`, `cmp_tbh_store`, `cmp_tbh_load`, `cmp_tbh_apply`), `hooks/driver` (`cmp_tbh_run_one`, `cmp_tbh_drive`), `hooks/archive` (`cmp_tbh_arc_init`, `cmp_tbh_extract_file`); signatures are in the header comment of each file; design in docs/platform/vvm/44 section 4.
