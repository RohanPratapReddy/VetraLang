# swarm_fabric_and_dcompute: interfaces and conventions

Package `vpi.vtra`, parts in this folder (module list in `vpi.vtra`). Source: `docs/engines/swarm-fabric-and-dcompute-engine.md`. Status is an int64 (0 success, else a band value of `errors.vtra`); classes, enums, async handles, `$stmac` and floats-as-objects of the document become status codes, out parameters, caller slabs of words and functions with the module prefix. Nothing allocates and nothing calls the operating system.

Functions (errors): 

Functions (fabric): sfde_hlc_send sfde_hlc_recv sfde_matrix_index sfde_matrix_src sfde_matrix_dst sfde_dedup_seen sfde_lease_granted sfde_handoff_commit sfde_handoff_kind_valid 

Functions (stubs): sfde_quic_listen sfde_grpc_wg_connect sfde_fat_binary_run sfde_criu_checkpoint sfde_cuda_checkpoint sfde_jcs_canonicalize sfde_hub_ipc_send 

