# scheduler: interfaces

Import a part: `$import: $vvm::scheduler::vctrl;` with roots `vvm` (platform/vvm), `bt` (platform/vdk/lib), `sc` (std/core). Integer units: mega flops, giga flops per second, MB/s, ns, permille. Status values: `int64`, 0 success, else `UC_E_*` (routing/ids).

| Part | Contents |
| :-- | :-- |
| caps | `Caps`, `uc_target_name/find/check/class/page/os_ok`, `uc_caps_has/require/cpu/gpu/unified` |
| cost | `uc_eff`, `uc_derate`, `uc_t_launch/compute/move/queue`, `uc_total` |
| vctrl | the controller part: `WorkNode`, `Decision`, `Vctrl`, `vctrl_place` (steps 1 to 6), `vctrl_sign`, `vctrl_signed_ok`, device state accessors |
| pools | `CpuPool` (steal half, NUMA near first), `GpuQueues`, `gq_grid_blocks` |
| balance | `bal_d_target`, `bal_decide_queue`, `bal_shard`, `bal_recompute_or_spill`, `bal_slices` |
| determinism | modes, fixed reduction tree, `det_check` replay |
| fallback | `fb_next`, `fb_report`, `fb_on_error`, `fb_tile_split` |

All placement and orchestration decisions live in `vctrl`; consumers read its signed decisions through routing/ring0.
