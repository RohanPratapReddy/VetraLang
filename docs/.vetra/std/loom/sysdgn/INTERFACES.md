# sysdesign: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/std/loom/*.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (components): sd_bucket_init sd_bucket_take sd_wrr_pick sd_least_loaded sd_queue_push sd_queue_pop sd_shard_of sd_backoff_ms sd_quorum sd_scale_target 

Functions (dcompute): sd_dc_msg_valid sd_fence_check sd_hop_next sd_replay_check sd_frame_write sd_frame_read sd_lease_next 

Functions (errors): 

Functions (fsm): sd_stack_next sd_stack_guard_ready sd_node_next 

Functions (hash): sd_mix sd_jump_hash sd_hrw_pick sd_ring_add sd_ring_lookup sd_bloom_add sd_bloom_has sd_bit 

Functions (ids): sd_scope_isolated sd_scope_valid sd_id_kind_valid sd_scope_check sd_snowflake_next sd_snowflake_delta sd_snowflake_worker sd_snowflake_seq 

Functions (nodes): sd_role_domain sd_role_default_port sd_role_valid 

Functions (stubs): sd_mesh_engine_start sd_fabric_engine_start sd_dcompute_engine_start sd_process_control_start sd_hub_ipc_connect sd_template_render sd_sim_run sd_pipeline_compile sd_lease_etcd_acquire sd_broker_connect sd_cdn_fetch sd_split_dns_resolve 


## Container adapters (part `container`)

Imports `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<vetra>/std/core`). Functions `sysdgn_container_<record>_encode(lim, fields.., scratch, dst, start, &end)` and `_decode(lim, buf, start, outs.., &end)`; level 6 part.
