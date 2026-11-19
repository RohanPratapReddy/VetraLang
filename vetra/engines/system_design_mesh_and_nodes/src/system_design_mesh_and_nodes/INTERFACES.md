# system_design_mesh_and_nodes: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/system-design-mesh-and-nodes-engine.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (errors): 

Functions (mesh): sdme_component_plane sdme_cache_slot sdme_shard_owner sdme_swim_suspect_ms sdme_erasure_overhead sdme_lane_claim sdme_lane_write sdme_run_check 

Functions (stubs): sdme_orchestratord_start sdme_processd_start sdme_etcd_lease sdme_wireguard_ipam sdme_swim_gossip_run sdme_process_store_connect sdme_spiffe_attest 

