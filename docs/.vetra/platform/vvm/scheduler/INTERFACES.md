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

## `__vctrl__` kernel surfaces (ring zero, `vetra/vdk/tools/vetrac/kernels/priority/__vctrl__`)

| Module | Level | Contents |
| :-- | :-- | :-- |
| `kernel` | ring0 | the controller `ctl`: `decide`, `place`, `verify_decision`, residency, budgets (`scale_tick`, `yield_to_external`), supervision (`boot_begin`, `shutdown_begin`, `sigterm`, `fault`, `restart_party`), signals, interrupts, `syscall`, command bus, locks, `coll_*` collectives, `lane_*` and `rate_*` coupling, `fast_ctrl` (words 0x01 and 0x80 chains), `vmem_*` engine adapters |
| `bridge`, `bridge_got`, `bridge_pipeline` | user layer, user layer, ring0 | bind the hooks of `__vmmu__`, `kernels/vmem`, `__vetragot__` (ports, flat decision record) and `__pipeline__` (hooks, lanes, rate classes, signed orders) to the controller's function pointer ports |
| `bridge_vmem` | ring0 | publishes the controller's answers into the engine's adapter variables (events, orders, grants, heartbeat) |
| `dunder`, `port` | ring0, user layer | kernel word dispatch of dunder 0x0104 (`vctrl_boot`, `vctrl_entry_flat`) and the handle `VctrlKernel` that the fabric holds |

The privilege lattice forbids a call between ring zero and the user layer in both directions, and taking the address of a function across it; the two sides meet in data and function values assigned by code of the same level.

