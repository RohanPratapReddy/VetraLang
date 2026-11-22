# interrupts/dispatch: interfaces

Top half to bottom half machinery above the controller models. Callbacks are `fn(uint64) -> uint64` closures; a nonzero answer of a bottom half or worker is a failure.

| Source | Functions |
| :--- | :--- |
| `deferral` | `soft_irq_dispatcher_new`, `IrqEventPayload`, `ThreadedIrqWorker` with `threaded_irq_worker_spawn_for_vector`, `_wake_from_top_half`, `_run`, `_pending`, `_quiesce_and_join` |
| `custom` | `VectorPool` (`vector_pool_new`, `_alloc_dynamic`, `_release`; 0 to 31, 0xF0 to 0xFF except 0xFA reserved), `CustomIntrBuilder` and `custom_interrupt_builder_*` setters (first error sticks), `custom_interrupt_builder_build(&b, &pool, &out)`, `custom_interrupt_trigger_async`, `_drain_async`, `_run_bottom_half`, `_unregister` |
| `lines` | `VirtualIrqLine` (`virtual_irq_line_create`, `_assert_level`, `_pulse_edge`, `_pending`, `_take`), `IntrSimulator` (`interrupt_simulator_new`, `_set_arch`, `_bind`, `_fire_vector`, `_inject_storm`, `_inject_spurious`, `_is_masked`, `_complete_bottom_half`, `_reset_storm`, `_can_preempt`, `_fired`) |
| `bridge` | `FaultInfo`, `isr_error_bridge_translate_cpu_trap(arch, vector, error_code, fault_addr, &out)`, `TrapGuard` (`_guard_new`, `_raise_trap`, `_run_trap_guarded`), `DeadLetters` (`_emit_dead_letter`, `_isolate_bottom_half`) |
| `awaiter` | `IrqCompletion`, `IrqAwaiter`: `irq_awaiter_for_vector`, `_for_signal`, `_post`, `_try_next`, `_next`, `_next_batch`, `_lost_events`, `_timeout`, `_pump`, `_close` |
| `flows` | `irq_domain_unmap`, `_alloc_hierarchy`, `_set_flow`, `_flow_of`; `FlowRun`, `irq_flow_dispatch`, `_latch_edge`; `IrqDesc`, `IrqTelemetryStats`, `irq_desc_*` |
| `cpus` | `IpiService` (`ipi_service_new`, `_send`, `_send_mask`, `_handle`, `_call_function`, `_shootdown`, `_set_online`, `_set_irq_enabled`), `NmiWatchdog`, `AffinityMgr` (`irq_affinity_manager_*`, `irq_spread_masks`), `irq_latency_probe_enable`, `_histogram` |
