# `$std::loom` part 15: Ownership, Thread-Safety (`Send`/`Sync`), `$vmem` Tier & Complexity Matrix

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-export-library.md) | [15](./std-loom-ownership-library.md) | [16](./std-loom-migration-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 15. Ownership, Thread-Safety (`Send`/`Sync`), `$vmem` Tier & Complexity Matrix

| # | Module (`$std::loom::...`) | Primary Class | FSM & Pipeline | Ownership / Thread-Safety | `$vmem` Tier | Fast-Path Time / Space Complexity |
|---|---|---|---|---|---|---|
| 1 | `$std::loom::worker` | `LoomWorker` | `loom_wrk_fsm`, `loom_wrk_pl`, `loom_wrk_ppl` | Send: yes, Sync: no (mut) | `$tier2_dram` | O(1) claim/heartbeat; O(K) sandbox probe & wipe |
| 2 | `$std::loom::routine` | `LoomRoutine` | `loom_rtn_fsm`, `loom_rtn_pl`, `loom_rtn_ppl` | Send: yes, Sync: no | `$tier0_cache` | O(1) spawn/yield/resume; O(stack) capture |
| 3 | `$std::loom::supervisor` | `LoomSupervisor` | `loom_sup_fsm`, `loom_sup_pl`, `loom_sup_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) child lookup; O(N log N) fleet placement |
| 4 | `$std::loom::controller` | `LoomController` | `loom_ctl_fsm`, `loom_ctl_pl`, `loom_ctl_ppl` | Send: yes, Sync: no (reconciler) | `$tier2_dram` | O(R) reconcile pass; O(1) PID/hysteresis eval |
| 5 | `$std::loom::lb` | `LoomLoadBalancer` | `loom_lb_fsm`, `loom_lb_pl`, `loom_lb_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) P2C/RR; O(K) geo/RTT soft-relaxation |
| 6 | `$std::loom::arbiter` | `LoomArbiter` | `loom_arb_fsm`, `loom_arb_pl`, `loom_arb_ppl` | Send: yes, Sync: no | `$tier2_dram` | O(log N) EDF/WFQ; O(F*N) filter-score plugins |
| 7 | `$std::loom::executor` | `LoomExecutor` | `loom_exe_fsm`, `loom_exe_pl`, `loom_exe_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) work-steal deque; O(S) kill-switch withdraw |
| 8 | `$std::loom::process` | `LoomProcessRunner` | `loom_prc_fsm`, `loom_prc_pl`, `loom_prc_ppl` | Send: yes, Sync: no | `$tier2_dram` | O(1) re-exec spawn/reap; O(D) FD clean |
| 9 | `$std::loom::cron` | `LoomCronScheduler` | `loom_crn_fsm`, `loom_crn_pl`, `loom_crn_ppl` | Send: yes, Sync: no (heap) | `$tier2_dram` | O(log J) next-fire heap; O(1) jitter compute |
| 10 | `$std::loom::job_manager` | `LoomJobManager` | `loom_jobm_fsm`, `loom_jobm_pl`, `loom_jobm_ppl` | Send: yes, Sync: yes (leader) | `$tier2_dram` | O(J log C) two-level bind; O(1) SQL term check |
| 11 | `$std::loom::compute_cell` | `LoomDistributedComputeCell` | `loom_cell_fsm`, `loom_cell_pl`, `loom_cell_ppl` | Send: yes, Sync: yes | `$tier1_hbm` | O(R) gang barrier; O(1) T1-T13 transition |
| 12 | `$std::loom::channel` | `LoomChannelBus` | `loom_chn_fsm`, `loom_chn_pl`, `loom_chn_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) SPSC/MPMC ring; O(log P) jump-hash partition |
| 13 | `$std::loom::reactor` | `LoomEventReactor` | `loom_rct_fsm`, `loom_rct_pl`, `loom_rct_ppl` | Send: yes, Sync: no (pinned core) | `$tier0_cache` | O(1) io_uring/epoll dispatch; O(1) hot-ptr swap |
| 14 | `$std::loom::sync` | `LoomSynchronizer` | `loom_syn_fsm`, `loom_syn_pl`, `loom_syn_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) MCS/seqlock/CAS; O(1) SKIP-LOCKED claim |
| 15 | `$std::loom::batcher` | `LoomBatcherCoalescer` | `loom_btc_fsm`, `loom_btc_pl`, `loom_btc_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) singleflight hit; O(B) vectored flush |
| 16 | `$std::loom::stream` | `LoomStreamCepEngine` | `loom_stm_fsm`, `loom_stm_pl`, `loom_stm_ppl` | Send: yes, Sync: no (keyed) | `$tier2_dram` | O(log W) window trigger; O(1) CEP NFA transition |
| 17 | `$std::loom::context` | `LoomContextScopeTree` | `loom_ctx_fsm`, `loom_ctx_pl`, `loom_ctx_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) COW value lookup; O(C) cancel propagation |
| 18 | `$std::loom::collective` | `LoomCollectiveSimdEngine` | `loom_col_fsm`, `loom_col_pl`, `loom_col_ppl` | Send: yes, Sync: yes | `$tier1_hbm` | O(N/W + log P) AllReduce; O(R) gang quorum |
| 19 | `$std::loom::reactive` | `LoomReactiveBlackboard` | `loom_rctv_fsm`, `loom_rctv_pl`, `loom_rctv_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(E) glitch-free topo propagation; O(1) watch rev |
| 20 | `$std::loom::dag` | `LoomDagPipelineEngine` | `loom_dag_fsm`, `loom_dag_pl`, `loom_dag_ppl` | Send: yes, Sync: no (compiled) | `$tier2_dram` | O(V + E) Kahn topo; O(1) stage fire |
| 21 | `$std::loom::actor` | `LoomActorFsmEngine` | `loom_act_fsm`, `loom_act_pl`, `loom_act_ppl` | Send: yes, Sync: yes (turn) | `$tier2_dram` | O(1) mailbox enqueue & guarded transition |
| 22 | `$std::loom::workflow` | `LoomWorkflowSagaEngine` | `loom_wfl_fsm`, `loom_wfl_pl`, `loom_wfl_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) step checkpoint; O(S) LIFO compensation |
| 23 | `$std::loom::process_plane` | `LoomDurableProcessPlane` | `loom_prcp_fsm`, `loom_prcp_pl`, `loom_prcp_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) skip-locked claim; O(H) replay determinism |
| 24 | `$std::loom::alloc` | `LoomAllocator` | `loom_alc_fsm`, `loom_alc_pl`, `loom_alc_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) TLS slab/bump alloc; O(B) zeroize-on-free |
| 25 | `$std::loom::device` | `LoomAcceleratorManager` | `loom_dev_fsm`, `loom_dev_pl`, `loom_dev_ppl` | Send: yes, Sync: yes | `$tier1_hbm` | O(1) stream submit; O(D) topology/ECC scan |
| 26 | `$std::loom::pool` | `LoomResourcePoolLease` | `loom_rpl_fsm`, `loom_rpl_pl`, `loom_rpl_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) core-local cache borrow; O(log L) expiry |
| 27 | `$std::loom::reclaimer` | `LoomLifetimeReclaimer` | `loom_rec_fsm`, `loom_rec_pl`, `loom_rec_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) EBR pin/retire; O(G) reachability dry-run |
| 28 | `$std::loom::dsm` | `LoomDsmRdmaEngine` | `loom_dsm_fsm`, `loom_dsm_pl`, `loom_dsm_ppl` | Send: yes, Sync: yes | `$tier1_hbm` | O(1) one-sided put/get; O(1) RKey MR fence |
| 29 | `$std::loom::sketch` | `LoomConcurrentSketchSuite` | `loom_skt_fsm`, `loom_skt_pl`, `loom_skt_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) lock-free lookup/sketch; O(log N) Merkle proof |
| 30 | `$std::loom::power` | `LoomPowerThermalGovernor` | `loom_pwr_fsm`, `loom_pwr_pl`, `loom_pwr_ppl` | Send: yes, Sync: no (host) | `$tier0_cache` | O(1) sensor poll; O(W) energy-proportional pack |
| 31 | `$std::loom::security` | `LoomSecurityVaultEnforcer` | `loom_sec_fsm`, `loom_sec_pl`, `loom_sec_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) constant-time AEAD/token check; O(E) graph eval |
| 32 | `$std::loom::identity` | `LoomIdentityNamespaceResolver` | `loom_idn_fsm`, `loom_idn_pl`, `loom_idn_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) bit-pack decode & UUIDv7; O(log N) prefix/route |
| 33 | `$std::loom::pki` | `LoomPkiAttestationEngine` | `loom_pki_fsm`, `loom_pki_pl`, `loom_pki_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) JWT/OCSP verify; O(log L) Merkle CT proof |
| 34 | `$std::loom::kms` | `LoomKmsHsmCeremonyVault` | `loom_kms_fsm`, `loom_kms_pl`, `loom_kms_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) envelope DEK op; O(M) M-of-N share combine |
| 35 | `$std::loom::tenancy` | `LoomTenancyHierarchyEngine` | `loom_tnc_fsm`, `loom_tnc_pl`, `loom_tnc_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) closure ancestor check; O(D) narrow-only eval |
| 36 | `$std::loom::iam` | `LoomIamPolicyGraphEngine` | `loom_iam_fsm`, `loom_iam_pl`, `loom_iam_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(E) graph evaluate; O(1) compiled lookup |
| 37 | `$std::loom::credentials` | `LoomUserCredentialSessionMgr` | `loom_usr_fsm`, `loom_usr_pl`, `loom_usr_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) Argon2 verify & atomic lockout; O(F) kill fanout |
| 38 | `$std::loom::bastion` | `LoomBastionSessionGateway` | `loom_bst_fsm`, `loom_bst_pl`, `loom_bst_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) firewall element inject; O(stream) WORM record |
| 39 | `$std::loom::key_catalog` | `LoomKeyRingMetadataCatalog` | `loom_skm_fsm`, `loom_skm_pl`, `loom_skm_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) version lookup; O(K) scheduled rotate sweep |
| 40 | `$std::loom::measured_boot` | `LoomMeasuredBootTrustLoader` | `loom_boot_fsm`, `loom_boot_pl`, `loom_boot_ppl` | Send: yes, Sync: no (host) | `$tier5_storage` | O(S) verity/LUKS mount check; O(U) ordered unit boot |
| 41 | `$std::loom::ebpf_sensor` | `LoomEbpfRuntimeSensor` | `loom_ebpf_fsm`, `loom_ebpf_pl`, `loom_ebpf_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) in-kernel eBPF ring/map; O(P) correlation |
| 42 | `$std::loom::gatekeeper` | `LoomGatekeeperLimiter` | `loom_gkp_fsm`, `loom_gkp_pl`, `loom_gkp_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) GCRA/token bucket; O(H) strict-min hierarchy |
| 43 | `$std::loom::registry` | `LoomServiceRegistryRouter` | `loom_reg_fsm`, `loom_reg_pl`, `loom_reg_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(log N) prefix/coordinate match; O(1) HRW pick |
| 44 | `$std::loom::broker` | `LoomGatewayProxyRelay` | `loom_gw_fsm`, `loom_gw_pl`, `loom_gw_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) zero-copy splice/xDS; O(1) ticket pinhole |
| 45 | `$std::loom::transport` | `LoomWireTransportCodec` | `loom_tx_fsm`, `loom_tx_pl`, `loom_tx_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) zero-copy frame/JCS; O(N) varint/Zstd |
| 46 | `$std::loom::rpc` | `LoomRpcIpcContractLayer` | `loom_rpc_fsm`, `loom_rpc_pl`, `loom_rpc_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) local UDS bypass; O(S) stream credits |
| 47 | `$std::loom::topology` | `LoomMeshTopologyManager` | `loom_top_fsm`, `loom_top_pl`, `loom_top_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(V + E) 5-family solver; O(1) Vivaldi/RTT lookup |
| 48 | `$std::loom::dns` | `LoomAuthorityDnsSteering` | `loom_dns_fsm`, `loom_dns_pl`, `loom_dns_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) lock-free zone lookup; O(S) steering pipeline |
| 49 | `$std::loom::cdn` | `LoomCdnOriginShieldEngine` | `loom_cdn_fsm`, `loom_cdn_pl`, `loom_cdn_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) HRW peer fill & signed URL; O(P) purge epoch |
| 50 | `$std::loom::egress` | `LoomEgressDlpPolicyGuard` | `loom_egr_fsm`, `loom_egr_pl`, `loom_egr_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) DNS-CONNECT tuple pin; O(B) DLP regex scan |
| 51 | `$std::loom::decoy` | `LoomDecoyDeceptionTripwire` | `loom_dcy_fsm`, `loom_dcy_pl`, `loom_dcy_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) first-pkt tripwire; O(S) 5-probe containment |
| 52 | `$std::loom::client_sdk` | `LoomResilientClientSdk` | `loom_cli_fsm`, `loom_cli_pl`, `loom_cli_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) path mux + SPKI verify; O(1) Retry-After |
| 53 | `$std::loom::polyglot_ipc` | `LoomMultiPlaneIpcBridge` | `loom_ipc_fsm`, `loom_ipc_pl`, `loom_ipc_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) SO_PEERCRED & group matrix; O(1) ticket check |
| 54 | `$std::loom::netsvc` | `LoomNetworkServicesDataPlane` | `loom_netd_fsm`, `loom_netd_pl`, `loom_netd_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(log P) CIDR overlap interval check; O(R) nft render |
| 55 | `$std::loom::net_registrar` | `LoomNetworkRegistrarDataPlane` | `loom_nreg_fsm`, `loom_nreg_pl`, `loom_nreg_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) 1024b record verify; O(V+E) whole-plan check |
| 56 | `$std::loom::edge_ingress` | `LoomEdgeIngressXdsGateway` | `loom_edge_fsm`, `loom_edge_pl`, `loom_edge_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(log R) radix WAF/route match; O(1) xDS swap |
| 57 | `$std::loom::nat_relay` | `LoomNatRelayPromotionEngine` | `loom_rly_fsm`, `loom_rly_pl`, `loom_rly_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) XDP packet forward; O(1) allocation bind |
| 58 | `$std::loom::mesh_sidecar` | `LoomWireGuardMeshSidecar` | `loom_msh_fsm`, `loom_msh_pl`, `loom_msh_ppl` | Send: yes, Sync: no (host) | `$tier0_cache` | O(1) netlink cryptokey/nft set op; O(P) keepalive |
| 59 | `$std::loom::bgp_anycast` | `LoomBgpAnycastSpeaker` | `loom_bgp_fsm`, `loom_bgp_pl`, `loom_bgp_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) RPKI prefix guard & withdraw; O(B) peer sync |
| 60 | `$std::loom::clock` | `LoomClockTimerTicker` | `loom_clk_fsm`, `loom_clk_pl`, `loom_clk_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) timing wheel insert/cancel; O(1) HLC tick |
| 61 | `$std::loom::consensus` | `LoomConsensusMembership` | `loom_con_fsm`, `loom_con_pl`, `loom_con_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) leader lease read; O(N) TUF map/joint change |
| 62 | `$std::loom::shard` | `LoomShardPartitionManager` | `loom_shd_fsm`, `loom_shd_pl`, `loom_shd_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(ln S) jump hash; O(N) HRW failure-domain spread |
| 63 | `$std::loom::timesync` | `LoomAuthenticatedTimeOracle` | `loom_tim_fsm`, `loom_tim_pl`, `loom_tim_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(S) Marzullo intersect; O(1) signed receipt |
| 64 | `$std::loom::bootstrap_seed` | `LoomBootstrapSeedRelay` | `loom_seed_fsm`, `loom_seed_pl`, `loom_seed_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) static TUF serve; O(1) stateless challenge |
| 65 | `$std::loom::witness` | `LoomConsensusWitnessArbiter` | `loom_wit_fsm`, `loom_wit_pl`, `loom_wit_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) vote safety eval + fsync; O(1) lease track |
| 66 | `$std::loom::store` | `LoomWalCacheStore` | `loom_sto_fsm`, `loom_sto_pl`, `loom_sto_ppl` | Send: yes, Sync: yes | `$tier4_nvme` | O(1) S3-FIFO/TinyLFU hit & WAL append |
| 67 | `$std::loom::vfs` | `LoomVfsBlockObjectEngine` | `loom_vfs_fsm`, `loom_vfs_pl`, `loom_vfs_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) pread/pwrite/range; O(1) delete-burst check |
| 68 | `$std::loom::erasure` | `LoomErasureIntegrityEngine` | `loom_ers_fsm`, `loom_ers_pl`, `loom_ers_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(N) SIMD BLAKE3/RS-encode; O(log M) Merkle sweep |
| 69 | `$std::loom::snapshot` | `LoomSnapshotArchiveManager` | `loom_snp_fsm`, `loom_snp_pl`, `loom_snp_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(D) delta snapshot; O(V) restore drill verify |
| 70 | `$std::loom::coherence` | `LoomPolyglotCoherenceCoord` | `loom_coh_fsm`, `loom_coh_pl`, `loom_coh_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) bust fanout; O(R) deterministic projection rebuild |
| 71 | `$std::loom::redundancy` | `LoomRedundancyTakeoverEngine` | `loom_rdn_fsm`, `loom_rdn_pl`, `loom_rdn_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(N) claim/vote quorum; O(S) shard rebuild |
| 72 | `$std::loom::dist_storage` | `LoomDistributedClusterStorage` | `loom_dst_fsm`, `loom_dst_pl`, `loom_dst_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) CRUSH/PG map; O(N) atomic KV batch |
| 73 | `$std::loom::file_catalog` | `LoomFileManagementCatalog` | `loom_fsc_fsm`, `loom_fsc_pl`, `loom_fsc_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) inode/bitfield lookup; O(V) invariant check |
| 74 | `$std::loom::fleet_mirror` | `LoomFleetMainSubMirrorPlane` | `loom_mgm_fsm`, `loom_mgm_pl`, `loom_mgm_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) local sub read; O(R) role-sliced mirror sync |
| 75 | `$std::loom::volatile_cache` | `LoomVolatileKeyspaceCache` | `loom_vkc_fsm`, `loom_vkc_pl`, `loom_vkc_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) hash-tag slot lookup; O(K) tombstone fanout |
| 76 | `$std::loom::backup_vault` | `LoomBackupVaultArchive` | `loom_bkv_fsm`, `loom_bkv_pl`, `loom_bkv_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(C) dedup pull stream; O(log L) witnessed proof |
| 77 | `$std::loom::data_recovery` | `LoomDataRecoveryDrPlane` | `loom_drp_fsm`, `loom_drp_pl`, `loom_drp_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(W) WAL continuity scan; O(D) DR plan DAG verify |
| 78 | `$std::loom::snapshotter` | `LoomLazyImageSnapshotter` | `loom_snpf_fsm`, `loom_snpf_pl`, `loom_snpf_ppl` | Send: yes, Sync: no (host) | `$tier4_nvme` | O(1) mount expose; O(B) async byte-range fault |
| 79 | `$std::loom::checkpoint_handoff` | `LoomProcessCheckpointHandoff` | `loom_ckpt_fsm`, `loom_ckpt_pl`, `loom_ckpt_ppl` | Send: yes, Sync: yes | `$tier4_nvme` | O(M) iterative pre-dump; O(1) epoch cutover |
| 80 | `$std::loom::hwbridge` | `LoomHardwareFieldbusBridge` | `loom_hwb_fsm`, `loom_hwb_pl`, `loom_hwb_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) exclusive bus lock & frame op; O(spool) store-fwd |
| 81 | `$std::loom::oracle` | `LoomOracleQuorumBridge` | `loom_orc_fsm`, `loom_orc_pl`, `loom_orc_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(S) outlier trim/median; O(M) threshold/FROST sign |
| 82 | `$std::loom::search` | `LoomHybridSearchIndexEngine` | `loom_srch_fsm`, `loom_srch_pl`, `loom_srch_ppl` | Send: yes, Sync: yes | `$tier4_nvme` | O(log N) BM25+HNSW; O(1) CAS alias swap |
| 83 | `$std::loom::msg_broker` | `LoomMessageBrokerBridge` | `loom_mq_fsm`, `loom_mq_pl`, `loom_mq_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) publish/fetch/settle; O(R) DLQ dry-run replay |
| 84 | `$std::loom::mail_gateway` | `LoomTransactionalMailGateway` | `loom_mal_fsm`, `loom_mal_pl`, `loom_mal_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) suppression check; O(M) sandboxed MIME parse |
| 85 | `$std::loom::webhook` | `LoomWebhookDispatchEngine` | `loom_wbh_fsm`, `loom_wbh_pl`, `loom_wbh_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) HMAC/Ed25519 sign + SSRF check; O(1) breaker |
| 86 | `$std::loom::config` | `LoomConfigPolicyFlagEngine` | `loom_cfg_fsm`, `loom_cfg_pl`, `loom_cfg_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) ArcSwap read; O(T) 24h dry-run replay |
| 87 | `$std::loom::sim` | `LoomFaultSimVerifierHarness` | `loom_sim_fsm`, `loom_sim_pl`, `loom_sim_ppl` | Send: yes, Sync: no (seed) | `$tier2_dram` | O(1) deterministic tick; O(K) state shrink |
| 88 | `$std::loom::plugin` | `LoomPluginDynamicFfiBridge` | `loom_plg_fsm`, `loom_plg_pl`, `loom_plg_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) ABI fingerprint check; O(1) metered invoke |
| 89 | `$std::loom::inspector` | `LoomLiveRuntimeInspector` | `loom_ins_fsm`, `loom_ins_pl`, `loom_ins_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(T) async task dump; O(1) priority forensic read |
| 90 | `$std::loom::jit` | `LoomRuntimeJitCodeCache` | `loom_jit_fsm`, `loom_jit_pl`, `loom_jit_ppl` | Send: yes, Sync: no (cache) | `$tier2_dram` | O(1) W^X page flip + IC dispatch; O(N) compile |
| 91 | `$std::loom::trap` | `LoomTrapSignalDispatcher` | `loom_trp_fsm`, `loom_trp_pl`, `loom_trp_ppl` | Send: yes, Sync: yes | `$tier0_cache` | O(1) async-signal-safe ring push; O(stack) unwind |
| 92 | `$std::loom::booter` | `LoomLifecycleDiBooter` | `loom_bot_fsm`, `loom_bot_pl`, `loom_bot_ppl` | Send: yes, Sync: no (boot) | `$tier2_dram` | O(V + E) Kahn DAG boot/stop; O(1) once resolve |
| 93 | `$std::loom::schema` | `LoomSchemaSerializerRegistry` | `loom_sch_fsm`, `loom_sch_pl`, `loom_sch_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) zero-copy Arrow/view; O(N) canonical JCS |
| 94 | `$std::loom::verifier` | `LoomFuzzerPropertyVerifier` | `loom_vrf_fsm`, `loom_vrf_pl`, `loom_vrf_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) libFuzzer mutate; O(T) three-pillar oracle |
| 95 | `$std::loom::template_applier` | `LoomTemplateConfigApplier` | `loom_tpl_fsm`, `loom_tpl_pl`, `loom_tpl_ppl` | Send: yes, Sync: no (applier) | `$tier5_storage` | O(F) typed model render & sha256; O(1) no-op skip |
| 96 | `$std::loom::sql_invariants` | `LoomSqlInvariantGuardEngine` | `loom_sql_fsm`, `loom_sql_pl`, `loom_sql_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) trigger reject; O(V) invariant view sweep |
| 97 | `$std::loom::deployer` | `LoomRolloutUpgradeDeployer` | `loom_dep_fsm`, `loom_dep_pl`, `loom_dep_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(W) wave progress; O(1) kill-switch withdraw |
| 98 | `$std::loom::build_factory` | `LoomHermeticBuildFactory` | `loom_bld_fsm`, `loom_bld_pl`, `loom_bld_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) warm microVM checkout; O(M) multi-scan gate |
| 99 | `$std::loom::model_floor` | `LoomModelServingFloor` | `loom_mdl_fsm`, `loom_mdl_pl`, `loom_mdl_ppl` | Send: yes, Sync: yes | `$tier1_hbm` | O(1) LoRA/prefix route; O(B) continuous decode step |
| 100 | `$std::loom::agent_host` | `LoomAgentMcpSessionHost` | `loom_agt_fsm`, `loom_agt_pl`, `loom_agt_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) budget/turn gate; O(C) MCP tool channel call |
| 101 | `$std::loom::app_host` | `LoomApplicationPaasIfaceHost` | `loom_app_fsm`, `loom_app_pl`, `loom_app_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) iface product gate; O(R) probe reconcile |
| 102 | `$std::loom::service_host` | `LoomServiceRuntimeHost` | `loom_svc_fsm`, `loom_svc_pl`, `loom_svc_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) blue-green weight shift; O(1) cursor export |
| 103 | `$std::loom::artifact_registry` | `LoomArtifactRegistryP2pStore` | `loom_art_fsm`, `loom_art_pl`, `loom_art_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) digest lookup; O(P) P2P fanout; O(R) GC closure |
| 104 | `$std::loom::release_deploy` | `LoomReleaseDeliveryVerifier` | `loom_rel_fsm`, `loom_rel_pl`, `loom_rel_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(S) 9-scanner sandbox verify; O(N) wave rollout |
| 105 | `$std::loom::fleet_operator` | `LoomFleetOperatorProvisioner` | `loom_opr_fsm`, `loom_opr_pl`, `loom_opr_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(N) reconcile wave; O(1) tri-modal autoscale eval |
| 106 | `$std::loom::telemetry_collector` | `LoomTelemetryFourLaneCollector` | `loom_tlc_fsm`, `loom_tlc_pl`, `loom_tlc_ppl` | Send: yes, Sync: yes | `$tier4_nvme` | O(1) zero-alloc capture ring; O(W) precompute |
| 107 | `$std::loom::telemetry` | `LoomTelemetryTracerLogger` | `loom_tlm_fsm`, `loom_tlm_pl`, `loom_tlm_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) TLS lock-free ring; O(B) async batch flush |
| 108 | `$std::loom::meter` | `LoomMeterQuotaAccountant` | `loom_mtr_fsm`, `loom_mtr_pl`, `loom_mtr_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) TLS sample flush; O(E) FOCUS & bank reconcile |
| 109 | `$std::loom::auditor` | `LoomComplianceAuditCmdbEngine` | `loom_aud_fsm`, `loom_aud_pl`, `loom_aud_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) hash-chain append; O(V+E) CMDB impact closure |
| 110 | `$std::loom::ops_itsm` | `LoomOperationsItsmSloEngine` | `loom_ops_fsm`, `loom_ops_pl`, `loom_ops_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) alert dedup/correlate; O(1) multi-window burn |
| 111 | `$std::loom::billing` | `LoomCommercialBillingLedger` | `loom_bil_fsm`, `loom_bil_pl`, `loom_bil_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) balanced journal check; O(E) 7-stage cycle |
| 112 | `$std::loom::governance` | `LoomResourceGovernanceManager` | `loom_gov_fsm`, `loom_gov_pl`, `loom_gov_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(D) org-policy eval; O(V+E) IaC stack DAG apply |
| 113 | `$std::loom::obs_reconciler` | `LoomObservabilityDomainReconciler` | `loom_obs_fsm`, `loom_obs_pl`, `loom_obs_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(R) ordered catalog sync; O(1) heal boundary |
| 114 | `$std::loom::cloud_facade` | `LoomCloudOfferingFacade` | `loom_cld_fsm`, `loom_cld_pl`, `loom_cld_ppl` | Send: yes, Sync: yes | `$tier5_storage` | O(1) HRW owner route; O(S) explain == plan DAG |
| 115 | `$std::loom::foundation` | `LoomUniversalFoundation` | `loom_fnd_fsm`, `loom_fnd_pl`, `loom_fnd_ppl` | Send: yes, Sync: yes | `$tier2_dram` | O(1) invariant & envelope verify across all 18 laws |

