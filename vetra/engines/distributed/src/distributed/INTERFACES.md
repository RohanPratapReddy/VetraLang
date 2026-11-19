# distributed engine: interfaces and conventions

Facade `../distributed.vtra`, parts in this folder: see the module list of `vpi.vtra`. Import `$import: $ex::distributed;` (compile with `--root ex=<vetra>/engines/distributed/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: none.

Functions (consensus): dist_quorum dist_log_up_to_date dist_vote_grant dist_term_check dist_commit_index dist_append_ok dist_next_index_on_fail dist_election_timeout dist_joint_quorum dist_ballot dist_paxos_promise dist_lease_valid 

Functions (placement): dist_jump_hash dist_rendezvous_weight dist_rendezvous_pick dist_ring_lookup dist_replicas 

Functions (raft): dist_raft_init dist_raft_pos dist_raft_term_at dist_raft_last_term dist_raft_append_local dist_raft_request_vote dist_raft_handle_append dist_sm_init dist_sm_get dist_sm_apply dist_apply_entries dist_raft_leader_commit dist_raft_snapshot_install dist_paxos_prepare dist_paxos_accept dist_paxos_run 

Functions (crdt): dist_gcounter_merge dist_gcounter_value dist_pncounter_value dist_lww_merge dist_orset_init dist_orset_add dist_orset_remove dist_orset_contains dist_orset_merge dist_swim_merge dist_swim_tick 

Functions (gossip): dist_gossip_round dist_antientropy_sync dist_exp dist_ln dist_phi_init dist_phi_heartbeat dist_phi_mean dist_phi_stddev dist_phi_accrual dist_phi_failed 

Stubs (answer the not-implemented status): dist_socket_open dist_stream_frame dist_channel_net dist_resolve dist_dpdk_attach dist_xdp_attach dist_rdma_post dist_rdma_poll_cq dist_quic_open dist_tc_route dist_raft_node_run dist_netpoller_run dist_gossip_swim_run 

Functions (time): dist_lamport_observe dist_hlc_pack dist_hlc_phys dist_hlc_logical dist_hlc_now dist_hlc_update dist_vc_compare dist_vc_merge 

Tables: `pipeline.tbl` (name, execution class, built or stub).

Language level: every unit of this package is `$lang: 9;` (units of one compilation share a level); tests compile through `tests/engines/distributed/build_unit.sh`, which passes the level by option. Floats, generics, closures and enums with payloads are used where the engine needs them.
