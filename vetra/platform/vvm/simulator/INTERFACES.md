# simulator: interfaces

Import: `$import: $vvm::simulator::world;` with roots `vvm`, `bt`, `sc`. One world at a time. `sim_reset`, `sim_add_cpu/gpu/unified`, `sim_extent`, `sim_node`, `sim_node_in`, `sim_run`, `sim_fence`, `sim_lose_device`, command log accessors (`sim_log_*`), `sim_dir_state`, `sim_cpu_grid`. `cmdlog` holds the recorded command rows.
