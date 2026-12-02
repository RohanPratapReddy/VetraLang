# __vmmu__ interfaces

## Named surface (what kernels/vmem calls)
`allocate_frames`, `free_frames`, `resize_tier`, `map`, `unmap`, `translate`, `reverse_translate`, `pin`, `retire`, `shootdown`, `compact` (thin total functions over the parts below; every one takes the unit and the ring 0 token except `translate`).

## Parts
- Frames and pools: `fa_alloc_budget`, `fa_release`, `pool_grow`, `pool_shrink`, `pool_room`, `vmmu_adopt_frames`, `vmmu_mark_foreign`, `fallback_tier`, `vmmu_map_chain`.
- Mappings: `vmmu_map_new`, `vmmu_map_lazy`, `vmmu_clone_cow`, `vmmu_free`, `vmmu_pin`, `vmmu_unpin`, `vmmu_protect`, `vmmu_freeze`, `vmmu_resolve`, `vmmu_load64`, `vmmu_store64`, `vmmu_describe`, `vmmu_tier_stats`, `vmmu_capabilities`.
- Pointers: `ptr_pack`, `addr_make`, `addr_widen`, `addr_narrow_ok`, `vmmu_ptr_add`, `vmmu_expose_provenance`, `vmmu_with_exposed_provenance`.
- Translation: page table walkers of x86-64 (4 and 5 level), AArch64, RISC-V (39, 48, 57), flat GPU and MPU; `tlb_*`, `vmmu_tlb_resize`, `vmmu_tlb_tune`, `shoot_all`; devices `vmmu_dev_attach`, `vmmu_dev_map`, `vmmu_bus_resolve`, `vmmu_reverse_translate`, `vmmu_reverse_logical`.
- Movement: `mig_run` (`vmmu_migrate`), `compact_tier`, `compact_cycle`, `cmp_fire`, `got_rekey`, `vmmu_policy_tick`, `vmmu_policy_predict`, `vmmu_spill`, `vmmu_clone_signal`, `vmmu_clone_watch`.
- Protection against faults: `ecc_due`, `ecc_scrub`, `ecc_retire_frame`, `tables_scrub`, `tables_verify`, `pf_handle`, `vmmu_contain`.
- Checkpoint: `vmmu_checkpoint`, `vmmu_restore_from`, `vmmu_checkpoint_tick`, `vmmu_checkpoint_policy`, `vmmu_checkpoint_finish`, `vmmu_checkpoint_reap`.
- Dunders (absorbed): `dun_bind`, `dun_apply`, `dun_dispatch`, `dun_close_root`, `dun_fsm_step`; in `kernel.vtra`: `VmemDunderKernel::bootstrap_singletons`, `apply_config`, `dispatch_0x03`.
- Supervision for `__vctrl__`: `vmmu_health`, `vmmu_status`, `vmmu_quiesce`, `vmmu_drain`, `vmmu_resume`, `vmmu_reset`, `vmmu_on_signal`, `vmmu_power_fail`, `vmmu_order_accept` (signed orders, reject E9924). The adapter `VmmuKernel` in `kernel.vtra` exposes the same hooks.
- Budget: `vmmu_on_external_pressure`, `vmmu_report_resident_footprint`, `vmmu_can_grow`, `vmmu_release_frames`, `vmmu_shrink_tables`, `vmmu_pressure_level`, `vmmu_pressure_order`, `vmmu_client_budget`.

## Direction of each integration (ring 0 lattice: a user layer module never imports the unit)
| Sibling | Direction | Surface |
| :-- | :-- | :-- |
| `kernels/vmem` (`bridge.vtra`) | vmem calls the unit | named surface above; `vmmu_map_new`, `vmmu_free` |
| `__vctrl__` (`bridge.vtra`) | controller calls the unit (supervision hooks) and sends orders | `vmmu_health` ... `vmmu_on_signal`, `vmmu_order_accept` |
| `__pipeline__` | the unit tells the pipeline by a signed order (operation 7, pressure); the pipeline does not import the unit | `vmmu_pressure_level`, `vmmu_pressure_order` (word, mac, epoch) |
| `__vetragot__` | the table mirrors the unit: frames of a handle, events, epoch | `vmmu_frame_of`, `vmmu_events_since`, `vmmu_event_head`, `vmmu_seal_epoch` |
| registry | the adapter binds the dunders once in ring 0 | `VmmuKernel::bootstrap_singletons`, `VmemDunderKernel::bootstrap_singletons` |

Tests of the directions: `registry_boot`, `sibling_surface`, `surface_named` (this layer) and the integration cases of `tests/vdk/kernels/vmem` and `tests/vdk/kernels/vetragot/t_int_vmem`.

## Containment ladder and shadow copy
`vmmu_contain_raise` (level, now_ms, out order), `vmmu_contain_step` (waiting and escalation), `vmmu_drain_ack` (acknowledgement of the drain order, sequence and work left), `vmmu_contain_healthy`; shadow copy `vmmu_snapshot_take`, `vmmu_snapshot_commit`, `vmmu_snapshot_rollback`, `vmmu_snapshot_limit`, `vmmu_migrate_safe`. The drain order is the pipeline supervisor operation 2 (argument: budget in ticks) signed like the pressure order; the caller delivers it and sends the acknowledgement back.
