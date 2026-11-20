# unified_memory: interfaces

Import a part: `$import: $vvm::unified_memory::protocol;` with roots `vvm`, `bt`, `sc`. Agents: `UC_HOST_DEVICE` (0xFFFF) or a device index.

| Part | Contents |
| :-- | :-- |
| dir | `UmDir` rows (9 words), `umd_*`, 32 byte records with CRC32C, `umd_tmr_vote`, `umd_bounds` |
| protocol | `um_map_host/map_dev/read/write/copy_done/copy_fault/commit_write/evict/compress_done/zeroized/check_access`, `UmAct` |
| versions | `ver_lt/next`, `VerTable` (`vt_read/write/commit/stale`), `ver_cycle_check` |
| evict | `ev_pressure`, `ev_score`, `ev_pick_victim`, `ev_demote_tier`, `ev_prefetch_k`, `ev_throttle` |
| views | `vw_decide`, `View`, `vw_check`, `vw_cache_action` |
