# `$std::loom` part 13: Typed Error Model (`LoomError`, `E10700..E10899`) & Recovery Matrix

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-reference-tables-library.md) | [15](./std-loom-reference-tables-library.md) | [16](./std-loom-reference-tables-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 13. Typed Error Model (`LoomError`, `E10700..E10899`) & Recovery Matrix

Every fallible API in `$std::loom` returns `Result[T, LoomError]` (sync) or `$handle[Result[T, LoomError]]` (async) from the reserved error band **`E10700..E10899`** (zero overlap across all existing `docs/std/` packages).

```vetra invalid
@error_band("E10700..E10899")
$enum: LoomError : u16 {
    ERR_LOOM_INVALID_CONFIG = 10700, // Typed configuration or invariant bounds check failed at construction/reconfigure.
    ERR_LOOM_DEADLINE_EXCEEDED = 10701, // Operation exceeded caller-supplied Option[Deadline] budget.
    ERR_LOOM_CANCELLED = 10702, // Structured CancelToken triggered cooperative task or pipeline abort.
    ERR_LOOM_BACKPRESSURE_FULL = 10703, // Bounded $latch or mailbox exceeded high watermark; caller must shed or yield.
    ERR_LOOM_FSM_INVALID_TRANSITION = 10704, // Illegal typed FSM event attempted from incompatible $state_* variant.
    ERR_LOOM_FENCING_TOKEN_STALE = 10705, // Monotonic epoch/fencing token superseded by higher-term leader.
    ERR_LOOM_QUORUM_UNREACHABLE = 10706, // Majority/Byzantine quorum of replicas unavailable within election timeout.
    ERR_LOOM_SPLIT_BRAIN_DETECTED = 10707, // Conflicting authoritative writers detected; strict fencing halted mutation.
    ERR_LOOM_CKPT_CORRUPTED = 10708, // CRC32C/BLAKE3 checksum or Merkle root mismatch while verifying snapshot/WAL.
    ERR_LOOM_AUTHZ_DENIED = 10709, // ABAC/RBAC/capability policy evaluation denied principal action on resource.
    ERR_LOOM_ATTESTATION_FAILED = 10710, // mTLS SVID, SPIFFE workload identity, or enclave quote verification failed.
    ERR_LOOM_VMEM_PRESSURE_OOM = 10711, // $vmem arena tier pressure tripped admission gate; cold spill or reject active.
    ERR_LOOM_CIRCUIT_OPEN = 10712, // Fail-fast circuit breaker open due to downstream error-budget burn.
    ERR_LOOM_IDEMPOTENCY_CONFLICT = 10713, // Idempotency key replayed with mismatched canonical payload digest.
    ERR_LOOM_INVARIANT_VIOLATION = 10714, // Runtime conservation, monotonicity, or postcondition oracle failed.
    ERR_LOOM_WRK_FAULT = 10715, // Domain execution or invariant fault in Worker (`$std::loom::worker`).
    ERR_LOOM_RTN_FAULT = 10716, // Domain execution or invariant fault in Routine (`$std::loom::routine`).
    ERR_LOOM_SUP_FAULT = 10717, // Domain execution or invariant fault in Supervisor / Hypervisor (`$std::loom::supervisor`).
    ERR_LOOM_CTL_FAULT = 10718, // Domain execution or invariant fault in Controller (`$std::loom::controller`).
    ERR_LOOM_LB_FAULT = 10719, // Domain execution or invariant fault in Load Balancer (`$std::loom::lb`).
    ERR_LOOM_ARB_FAULT = 10720, // Domain execution or invariant fault in Arbiter / Scheduler (`$std::loom::arbiter`).
    ERR_LOOM_EXE_FAULT = 10721, // Domain execution or invariant fault in Executor / Runtime (`$std::loom::executor`).
    ERR_LOOM_PRC_FAULT = 10722, // Domain execution or invariant fault in Process / Subprocess / Pty Runner (`$std::loom::process`).
    ERR_LOOM_CRN_FAULT = 10723, // Domain execution or invariant fault in Cron / Calendar / Recurring-job Scheduler (`$std::loom::cron`).
    ERR_LOOM_JOBM_FAULT = 10724, // Domain execution or invariant fault in Job-manager / Two-level-scheduler / Cron-dag & Capacity-demand Engine (`$std::loom::job_manager`).
    ERR_LOOM_CELL_FAULT = 10725, // Domain execution or invariant fault in Distributed-compute-cell / Three-mode-coordinator / Gang-scheduler & Accelerator-fabric Engine (`$std::loom::compute_cell`).
    ERR_LOOM_CHN_FAULT = 10726, // Domain execution or invariant fault in Channel / Queue / Bus (`$std::loom::channel`).
    ERR_LOOM_RCT_FAULT = 10727, // Domain execution or invariant fault in Reactor / Poller / Event Loop (`$std::loom::reactor`).
    ERR_LOOM_SYN_FAULT = 10728, // Domain execution or invariant fault in Synchronizer / Coordinator (`$std::loom::sync`).
    ERR_LOOM_BTC_FAULT = 10729, // Domain execution or invariant fault in Batcher / Coalescer / Singleflight Engine (`$std::loom::batcher`).
    ERR_LOOM_STM_FAULT = 10730, // Domain execution or invariant fault in Stream / Window / Cep Engine (`$std::loom::stream`).
    ERR_LOOM_CTX_FAULT = 10731, // Domain execution or invariant fault in Context / Scope / Cancellation Tree (`$std::loom::context`).
    ERR_LOOM_COL_FAULT = 10732, // Domain execution or invariant fault in Collective / Data-parallel / Simd Engine (`$std::loom::collective`).
    ERR_LOOM_RCTV_FAULT = 10733, // Domain execution or invariant fault in Reactive / Signal / Blackboard / Tuple-space Engine (`$std::loom::reactive`).
    ERR_LOOM_DAG_FAULT = 10734, // Domain execution or invariant fault in Pipeline / Graph / Dag Engine (`$std::loom::dag`).
    ERR_LOOM_ACT_FAULT = 10735, // Domain execution or invariant fault in Actor / State Machine (fsm) (`$std::loom::actor`).
    ERR_LOOM_WFL_FAULT = 10736, // Domain execution or invariant fault in Workflow / Saga / Transaction Engine (`$std::loom::workflow`).
    ERR_LOOM_PRCP_FAULT = 10737, // Domain execution or invariant fault in Durable-process-engine / Human-task-workflow / Event-runbook & Lock Coordinator (`$std::loom::process_plane`).
    ERR_LOOM_ALC_FAULT = 10738, // Domain execution or invariant fault in Allocator / Memory & Buffer Manager (`$std::loom::alloc`).
    ERR_LOOM_DEV_FAULT = 10739, // Domain execution or invariant fault in Device / Accelerator / Offload Manager (`$std::loom::device`).
    ERR_LOOM_RPL_FAULT = 10740, // Domain execution or invariant fault in Resource Pool / Lease Manager (`$std::loom::pool`).
    ERR_LOOM_REC_FAULT = 10741, // Domain execution or invariant fault in Reclaimer / Gc / Lifetime Engine (`$std::loom::reclaimer`).
    ERR_LOOM_DSM_FAULT = 10742, // Domain execution or invariant fault in Dsm / Pgas / One-sided Rdma Engine (`$std::loom::dsm`).
    ERR_LOOM_SKT_FAULT = 10743, // Domain execution or invariant fault in Concurrent-collection & Probabilistic-sketch Suite (`$std::loom::sketch`).
    ERR_LOOM_PWR_FAULT = 10744, // Domain execution or invariant fault in Power / Thermal / Energy Governor (`$std::loom::power`).
    ERR_LOOM_SEC_FAULT = 10745, // Domain execution or invariant fault in Security / Capability / Vault Enforcer (`$std::loom::security`).
    ERR_LOOM_IDN_FAULT = 10746, // Domain execution or invariant fault in Identity / Naming / Hierarchical-id & Namespace Resolver (`$std::loom::identity`).
    ERR_LOOM_PKI_FAULT = 10747, // Domain execution or invariant fault in Pki / Certificate-authority / Attestation & Trust-anchor Engine (`$std::loom::pki`).
    ERR_LOOM_KMS_FAULT = 10748, // Domain execution or invariant fault in Cryptographic-kms / Hsm / Enclave & Ceremony Vault (`$std::loom::kms`).
    ERR_LOOM_TNC_FAULT = 10749, // Domain execution or invariant fault in Tenancy-hierarchy / Organization-tree & Scope-inheritance Engine (`$std::loom::tenancy`).
    ERR_LOOM_IAM_FAULT = 10750, // Domain execution or invariant fault in Iam / Policy-graph / Capability-delegation & Attribution Engine (`$std::loom::iam`).
    ERR_LOOM_USR_FAULT = 10751, // Domain execution or invariant fault in User-credential / Authentication-session / Mfa & Lockout Manager (`$std::loom::credentials`).
    ERR_LOOM_BST_FAULT = 10752, // Domain execution or invariant fault in Bastion / Privileged-session-recorder / Jit-access & Break-glass Gateway (`$std::loom::bastion`).
    ERR_LOOM_SKM_FAULT = 10753, // Domain execution or invariant fault in Security-management / Key-ring-catalog & Secret-metadata Engine (`$std::loom::key_catalog`).
    ERR_LOOM_BOOT_FAULT = 10754, // Domain execution or invariant fault in Hardware-root-of-trust / Measured-boot / Luks-tpm & Verity-os Loader (`$std::loom::measured_boot`).
    ERR_LOOM_EBPF_FAULT = 10755, // Domain execution or invariant fault in Ebpf / Runtime-security-sensor / Syscall-auditor & Containment Enforcer (`$std::loom::ebpf_sensor`).
    ERR_LOOM_GKP_FAULT = 10756, // Domain execution or invariant fault in Gatekeeper / Limiter / Circuit Breaker (`$std::loom::gatekeeper`).
    ERR_LOOM_REG_FAULT = 10757, // Domain execution or invariant fault in Registry / Directory / Discovery / Router (`$std::loom::registry`).
    ERR_LOOM_GW_FAULT = 10758, // Domain execution or invariant fault in Broker / Relay / Proxy / Gateway (`$std::loom::broker`).
    ERR_LOOM_TX_FAULT = 10759, // Domain execution or invariant fault in Transport / Wire / Codec Layer (`$std::loom::transport`).
    ERR_LOOM_RPC_FAULT = 10760, // Domain execution or invariant fault in Rpc / Ipc / Service-contract Layer (`$std::loom::rpc`).
    ERR_LOOM_TOP_FAULT = 10761, // Domain execution or invariant fault in Topology / Mesh / Overlay Manager (`$std::loom::topology`).
    ERR_LOOM_DNS_FAULT = 10762, // Domain execution or invariant fault in Dns / Name-steering / Anycast & Challenge Responder (`$std::loom::dns`).
    ERR_LOOM_CDN_FAULT = 10763, // Domain execution or invariant fault in Cdn / Content-delivery / Origin-shield & Asset-distribution Engine (`$std::loom::cdn`).
    ERR_LOOM_EGR_FAULT = 10764, // Domain execution or invariant fault in Egress-controller / Outbound-policy / Dlp & Exfiltration Guard (`$std::loom::egress`).
    ERR_LOOM_DCY_FAULT = 10765, // Domain execution or invariant fault in Decoy / Honeypot / Canary-token & Deception Tripwire Engine (`$std::loom::decoy`).
    ERR_LOOM_CLI_FAULT = 10766, // Domain execution or invariant fault in Client-sdk / Edge-consumer / Topology-hiding & Resilient-session Engine (`$std::loom::client_sdk`).
    ERR_LOOM_IPC_FAULT = 10767, // Domain execution or invariant fault in Multi-plane-ipc / Polyglot-lane-bridge & Colocation-isolation Supervisor (`$std::loom::polyglot_ipc`).
    ERR_LOOM_NETD_FAULT = 10768, // Domain execution or invariant fault in Networking-services / Ipam / Virtual-network & Firewall-ruleset Data-plane Engine (`$std::loom::netsvc`).
    ERR_LOOM_NREG_FAULT = 10769, // Domain execution or invariant fault in Network-registrar / Urid-allocator / Sealed-record & Routing-plan Engine (`$std::loom::net_registrar`).
    ERR_LOOM_EDGE_FAULT = 10770, // Domain execution or invariant fault in Edge-ingress / Xds-envoy / Waf & Api-gateway Engine (`$std::loom::edge_ingress`).
    ERR_LOOM_RLY_FAULT = 10771, // Domain execution or invariant fault in Nat-traversal / Stun-turn-derp / Blind-ciphertext Relay & Promotion Engine (`$std::loom::nat_relay`).
    ERR_LOOM_MSH_FAULT = 10772, // Domain execution or invariant fault in Wireguard / Encrypted-overlay / Netlink & Nftables Mesh-agent Sidecar (`$std::loom::mesh_sidecar`).
    ERR_LOOM_BGP_FAULT = 10773, // Domain execution or invariant fault in Bgp / Anycast-speaker / Route-health-injector & Drain Choreographer (`$std::loom::bgp_anycast`).
    ERR_LOOM_CLK_FAULT = 10774, // Domain execution or invariant fault in Clock / Timer / Ticker (`$std::loom::clock`).
    ERR_LOOM_CON_FAULT = 10775, // Domain execution or invariant fault in Consensus / Replication / Membership Engine (`$std::loom::consensus`).
    ERR_LOOM_SHD_FAULT = 10776, // Domain execution or invariant fault in Shard / Partition / Rebalance Manager (`$std::loom::shard`).
    ERR_LOOM_TIM_FAULT = 10777, // Domain execution or invariant fault in Time-synchronization / Authenticated-clock / Leap-smear & Fencing-oracle Engine (`$std::loom::timesync`).
    ERR_LOOM_SEED_FAULT = 10778, // Domain execution or invariant fault in Bootstrap-seed / Tuf-network-map / Trust-root-rotator & Joiner-enrollment Relay (`$std::loom::bootstrap_seed`).
    ERR_LOOM_WIT_FAULT = 10779, // Domain execution or invariant fault in Consensus-witness / Log-less-arbiter / Vote-safety & Split-brain-prevention Engine (`$std::loom::witness`).
    ERR_LOOM_STO_FAULT = 10780, // Domain execution or invariant fault in Store / Cache / Journal (wal) (`$std::loom::store`).
    ERR_LOOM_VFS_FAULT = 10781, // Domain execution or invariant fault in Vfs / File / Block & Object I/o Engine (`$std::loom::vfs`).
    ERR_LOOM_ERS_FAULT = 10782, // Domain execution or invariant fault in Compression / Erasure-coding / Integrity Engine (`$std::loom::erasure`).
    ERR_LOOM_SNP_FAULT = 10783, // Domain execution or invariant fault in Snapshot / Backup / Archive / Tiering Manager (`$std::loom::snapshot`).
    ERR_LOOM_COH_FAULT = 10784, // Domain execution or invariant fault in Polyglot-persistence / Cross-engine-coherence & Cdc-projection Coordinator (`$std::loom::coherence`).
    ERR_LOOM_RDN_FAULT = 10785, // Domain execution or invariant fault in Redundancy / Stand-in-takeover / Recycle-bin & Disaster-recovery Drill Engine (`$std::loom::redundancy`).
    ERR_LOOM_DST_FAULT = 10786, // Domain execution or invariant fault in Distributed-storage / Object-block-nvmeof & Placement-group Engine (`$std::loom::dist_storage`).
    ERR_LOOM_FSC_FAULT = 10787, // Domain execution or invariant fault in File-management / Posix-webdav / Bit-packed-metadata & Inode Catalog Engine (`$std::loom::file_catalog`).
    ERR_LOOM_MGM_FAULT = 10788, // Domain execution or invariant fault in Fleet-management / Authoritative-main-to-local-sub Mirror & Db-control Plane (`$std::loom::fleet_mirror`).
    ERR_LOOM_VKC_FAULT = 10789, // Domain execution or invariant fault in Volatile-cache / Structured-keyspace / Invalidation-fanout & Hot-slot Counter Engine (`$std::loom::volatile_cache`).
    ERR_LOOM_BKV_FAULT = 10790, // Domain execution or invariant fault in Backup-vault / Pull-window / Object-lock & Witnessed-merkle Archive Engine (`$std::loom::backup_vault`).
    ERR_LOOM_DRP_FAULT = 10791, // Domain execution or invariant fault in Data-recovery / Pitr-window / Recovery-point-verifier & Dr-plane Engine (`$std::loom::data_recovery`).
    ERR_LOOM_SNPF_FAULT = 10792, // Domain execution or invariant fault in Lazy-image-snapshotter / Content-addressed-rootfs & Local-artifact-cache Engine (`$std::loom::snapshotter`).
    ERR_LOOM_CKPT_FAULT = 10793, // Domain execution or invariant fault in Process-checkpoint / Criu-migration & Live-state-handoff Engine (`$std::loom::checkpoint_handoff`).
    ERR_LOOM_HWB_FAULT = 10794, // Domain execution or invariant fault in Hardware-bridge / Peripheral-adapter / Fieldbus & Iot-protocol Gateway (`$std::loom::hwbridge`).
    ERR_LOOM_ORC_FAULT = 10795, // Domain execution or invariant fault in Oracle / External-truth / Quorum-aggregator & Verifiable-randomness Bridge (`$std::loom::oracle`).
    ERR_LOOM_SRCH_FAULT = 10796, // Domain execution or invariant fault in Search / Inverted-vector-hybrid Index & Ranking Engine (`$std::loom::search`).
    ERR_LOOM_MQ_FAULT = 10797, // Domain execution or invariant fault in Message-broker / Stream-queue-bridge / Delivery-token & Dlq-replay Engine (`$std::loom::msg_broker`).
    ERR_LOOM_MAL_FAULT = 10798, // Domain execution or invariant fault in Transactional-mail / Outbound-notification & Inbound-ticket-parsing Gateway (`$std::loom::mail_gateway`).
    ERR_LOOM_WBH_FAULT = 10799, // Domain execution or invariant fault in Webhook-dispatcher / Event-subscription & Signature-verification Engine (`$std::loom::webhook`).
    ERR_LOOM_CFG_FAULT = 10800, // Domain execution or invariant fault in Config / Policy / Feature-flag Engine (`$std::loom::config`).
    ERR_LOOM_SIM_FAULT = 10801, // Domain execution or invariant fault in Simulator / Harness / Fault Injector (`$std::loom::sim`).
    ERR_LOOM_PLG_FAULT = 10802, // Domain execution or invariant fault in Plugin / Dynamic-loader / Ffi Bridge (`$std::loom::plugin`).
    ERR_LOOM_INS_FAULT = 10803, // Domain execution or invariant fault in Live-inspector / Runtime-debugger / Admin-console (`$std::loom::inspector`).
    ERR_LOOM_JIT_FAULT = 10804, // Domain execution or invariant fault in Jit / Runtime-compiler / Code-cache Manager (`$std::loom::jit`).
    ERR_LOOM_TRP_FAULT = 10805, // Domain execution or invariant fault in Trap / Interrupt / Signal / Unwind Dispatcher (`$std::loom::trap`).
    ERR_LOOM_BOT_FAULT = 10806, // Domain execution or invariant fault in Dependency-injector / Lifecycle-graph / Booter (`$std::loom::booter`).
    ERR_LOOM_SCH_FAULT = 10807, // Domain execution or invariant fault in Schema / Serializer / Type-registry Engine (`$std::loom::schema`).
    ERR_LOOM_VRF_FAULT = 10808, // Domain execution or invariant fault in Fuzzer / Property-tester / Verifier Bridge (`$std::loom::verifier`).
    ERR_LOOM_TPL_FAULT = 10809, // Domain execution or invariant fault in Declarative-template-renderer / Foreign-edit-detector & Staged-os-config Applier (`$std::loom::template_applier`).
    ERR_LOOM_SQL_FAULT = 10810, // Domain execution or invariant fault in Sql-state-invariant / Guard-trigger / Append-only-history & Migration-ledger Engine (`$std::loom::sql_invariants`).
    ERR_LOOM_DEP_FAULT = 10811, // Domain execution or invariant fault in Deployer / Rollout / Upgrade Coordinator (`$std::loom::deployer`).
    ERR_LOOM_BLD_FAULT = 10812, // Domain execution or invariant fault in Build-factory / Hermetic-sandbox / Supply-chain & Artifact-admission Engine (`$std::loom::build_factory`).
    ERR_LOOM_MDL_FAULT = 10813, // Domain execution or invariant fault in Model-serving / Inference-floor / Embedding & Adapter-routing Engine (`$std::loom::model_floor`).
    ERR_LOOM_AGT_FAULT = 10814, // Domain execution or invariant fault in Autonomous-agent / Tool-gateway / Mcp & Session-sandbox Host (`$std::loom::agent_host`).
    ERR_LOOM_APP_FAULT = 10815, // Domain execution or invariant fault in Application-host / Microvm-container-wasm-paas & Interface-layer Engine (`$std::loom::app_host`).
    ERR_LOOM_SVC_FAULT = 10816, // Domain execution or invariant fault in Service-runtime-host / Blue-green-rollout & Local-control-plane Engine (`$std::loom::service_host`).
    ERR_LOOM_ART_FAULT = 10817, // Domain execution or invariant fault in Artifact-registry / Oci-weight-store / Continuous-rescanner & P2p-distributor (`$std::loom::artifact_registry`).
    ERR_LOOM_REL_FAULT = 10818, // Domain execution or invariant fault in Release-deployment / Independent-verifier / Wave-attestation & Delivery-layer Engine (`$std::loom::release_deploy`).
    ERR_LOOM_OPR_FAULT = 10819, // Domain execution or invariant fault in Fleet-operator / Bare-metal-vm-provisioner / Patch-campaign & Autoscaling Engine (`$std::loom::fleet_operator`).
    ERR_LOOM_TLC_FAULT = 10820, // Domain execution or invariant fault in Telemetry-collector / Four-lane-ingest / Cardinality-guard & Recording-rule Engine (`$std::loom::telemetry_collector`).
    ERR_LOOM_TLM_FAULT = 10821, // Domain execution or invariant fault in Telemetry / Tracer / Profiler / Logger (`$std::loom::telemetry`).
    ERR_LOOM_MTR_FAULT = 10822, // Domain execution or invariant fault in Meter / Resource-accountant / Quota-ledger (`$std::loom::meter`).
    ERR_LOOM_AUD_FAULT = 10823, // Domain execution or invariant fault in Compliance-auditor / Tamper-evident-ledger / Cmdb & Forensic-investigation Engine (`$std::loom::auditor`).
    ERR_LOOM_OPS_FAULT = 10824, // Domain execution or invariant fault in Operations / Incident-response / Itsm-ticketing & Slo-burn Alert Engine (`$std::loom::ops_itsm`).
    ERR_LOOM_BIL_FAULT = 10825, // Domain execution or invariant fault in Commercial-billing / Usage-rating / Double-entry-ledger & Settlement Engine (`$std::loom::billing`).
    ERR_LOOM_GOV_FAULT = 10826, // Domain execution or invariant fault in Resource-governance / Quota-hierarchy / Landing-zone & Iac-lifecycle Manager (`$std::loom::governance`).
    ERR_LOOM_OBS_FAULT = 10827, // Domain execution or invariant fault in Logs-metrics-netmon-health / Four-domain Observability Data-plane Reconciler (`$std::loom::obs_reconciler`).
    ERR_LOOM_CLD_FAULT = 10828, // Domain execution or invariant fault in Cloud-control-plane / Offering-facade / Five-layer-reconciler & Provider-crosswalk Engine (`$std::loom::cloud_facade`).
    ERR_LOOM_FND_FAULT = 10829, // Domain execution or invariant fault in Universal Stdlib Cross-cutting Contract / Primitive & Invariant Foundation (`$std::loom::foundation`).
    ERR_LOOM_WIRE_FRAME_CORRUPT = 10830, // Transport framing magic/length/varint malformed or truncated.
    ERR_LOOM_PROTOCOL_VERSION_MISMATCH = 10831, // Peer advertised incompatible ALPN or wire schema version.
    ERR_LOOM_CONNECTION_DRAINING = 10832, // Peer sent HTTP/2 GOAWAY or graceful drain notice.
    ERR_LOOM_TLS_HANDSHAKE_TIMEOUT = 10833, // TLS/mTLS handshake or OCSP stapling exceeded handshake deadline.
    ERR_LOOM_KEY_ROTATION_PENDING = 10834, // Envelope DEK/KEK version expired during dual-key grace rollover.
    ERR_LOOM_REPLAY_NONCE_SEEN = 10835, // One-time anti-replay nonce or timestamp window already consumed.
    ERR_LOOM_SECRET_REVOKED = 10836, // Dynamic leased credential or JIT secret was explicitly revoked.
    ERR_LOOM_TENANT_QUOTA_EXHAUSTED = 10837, // Tenant hard cap on CPU, $vmem, IOPs, or token spend reached.
    ERR_LOOM_NOISY_NEIGHBOR_ISOLATED = 10838, // Work-stealing/cgroup cell isolated due to tail-latency interference.
    ERR_LOOM_SHARD_MOVED_PERMANENT = 10839, // Consistent-hash ring rebalanced; retry against new shard owner epoch.
    ERR_LOOM_SHARD_SPLITTING = 10840, // Key-range dual-write split barrier active; retry on new routing generation.
    ERR_LOOM_VECTOR_CLOCK_DIVERGED = 10841, // Concurrent causally unordered versions require merge or LWW tie-break.
    ERR_LOOM_READ_STALE_REPLICA = 10842, // Follower applied_index lags behind caller read-your-writes LSN.
    ERR_LOOM_SERIALIZABLE_CONFLICT = 10843, // SSI read-write dependency cycle detected at commit barrier.
    ERR_LOOM_DEADLOCK_VICTIM_ABORT = 10844, // Wait-for graph cycle broken by wound-wait youngest-txn abort.
    ERR_LOOM_TWO_PC_PRESUMED_ABORT = 10845, // Coordinator prepare lease expired before Commit decision persisted.
    ERR_LOOM_SAGA_COMPENSATION_FAILED = 10846, // Backward compensating action exhausted retries; parked in intervention queue.
    ERR_LOOM_DAG_CYCLE_DETECTED = 10847, // Topological validator detected cycle in task/stage dependency graph.
    ERR_LOOM_PLACEMENT_UNSATISFIABLE = 10848, // No healthy node matches GPU/VRAM/NUMA/locality affinity constraints.
    ERR_LOOM_PREEMPTED_HIGHER_PRIO = 10849, // Work unit preempted cleanly at preemption barrier by higher priority class.
    ERR_LOOM_LEASE_RENEWAL_LOST = 10850, // Heartbeat missed lease TTL; worker immediately drops leadership.
    ERR_LOOM_BARRIER_PARTICIPANT_LEFT = 10851, // Distributed barrier member disconnected prior to arrival quorum.
    ERR_LOOM_WAL_APPEND_IO_FAIL = 10852, // Direct/fsync WAL append failed; node enters read-only safety quarantine.
    ERR_LOOM_COMPACTION_STALLED = 10853, // L0 SSTable count hit write-stall limit during background compaction.
    ERR_LOOM_SCHEMA_INCOMPATIBLE = 10854, // Payload schema evolution violates BACKWARD/FULL compatibility contract.
    ERR_LOOM_DESER_POISON_PILL = 10855, // Repeated decode failure routes immutable payload to dead-letter vault.
    ERR_LOOM_TOKEN_BUDGET_DEPLETED = 10856, // Inference/agent prompt+completion token ceiling exhausted for session.
    ERR_LOOM_CONTEXT_WINDOW_OVERFLOW = 10857, // Prompt + paged KV cache exceeds model context sequence capacity.
    ERR_LOOM_GUARDRAIL_POLICY_TRIPPED = 10858, // PII/toxicity/injection/tool-sandbox guardrail blocked output or tool call.
    ERR_LOOM_TOOL_SANDBOX_VIOLATION = 10859, // Seccomp/landlock/ebpf monitor terminated disallowed syscall or egress.
    ERR_LOOM_MODEL_WARMUP_NOT_READY = 10860, // Model weights/KV arena still streaming from NVMe into $tier1_hbm/$tier2_dram.
    ERR_LOOM_BATCH_PADDING_UNDERFLOW = 10861, // Micro-batch coalescer flushed partial frame at max-wait timer.
    ERR_LOOM_ZERO_COPY_PIN_REFUSED = 10862, // RDMA/DMA page pinning quota exceeded; fell back to bounded copy.
    ERR_LOOM_CLOCK_SKEW_BOUND_EXCEEDED = 10863, // TrueTime/PTP uncertainty interval exceeded causal commit threshold.
    ERR_LOOM_HLC_DRIFT_JUMP = 10864, // Physical clock backwards jump detected beyond HLC drift tolerance.
    ERR_LOOM_CDC_GAP_UNRECOVERABLE = 10865, // WAL/binlog offset pruned prior to CDC connector ACK; snapshot required.
    ERR_LOOM_WATERMARK_LATE_DROP = 10866, // Event arrived past allowed lateness horizon; routed to late-data sink.
    ERR_LOOM_DLQ_RETENTION_EXPIRED = 10867, // Dead-letter item aged past replay window and moved to cold archive.
    ERR_LOOM_OUTBOX_LAG_THRESHOLD = 10868, // Transactional outbox polling lag breached SLA threshold.
    ERR_LOOM_FANOUT_PARTIAL_FAILURE = 10869, // Parallel $ppl branch failed after exceeding tolerated straggler budget.
    ERR_LOOM_SPECULATIVE_HEDGE_LOST = 10870, // Cancelled slower speculative hedge branch after quorum winner finished.
    ERR_LOOM_EBPF_VERIFIER_REJECTED = 10871, // eBPF/XDP bytecode failed kernel verifier safety/loop checks.
    ERR_LOOM_NUMA_NODE_OFFLINE = 10872, // Target NUMA socket or CPU affinity mask unavailable in topology.
    ERR_LOOM_BACKUP_VERIFICATION_FAIL = 10873, // Synthetic restore/checksum verification drill failed on backup slice.
    ERR_LOOM_DR_PROMOTION_BLOCKED = 10874, // Cross-region DR failover blocked due to RPO lag exceeding threshold.
    ERR_LOOM_BLUE_GREEN_CANARY_REGRESS = 10875, // Automated canary analysis detected p99/error regression vs baseline.
    ERR_LOOM_FEATURE_FLAG_EVAL_MISS = 10876, // Dynamic rule evaluation fell back to statically compiled safe default.
    ERR_LOOM_MIGRATION_LOCK_HELD = 10877, // DDL online schema migration advisory lock held by peer executor.
    ERR_LOOM_CONNECTION_POOL_EXHAUSTED = 10878, // Pool max-wait exceeded while all checked-out connections active.
    ERR_LOOM_PREPARED_STMT_EVICTED = 10879, // Backend invalidated prepared statement cache following schema DDL.
    ERR_LOOM_DNS_NEGATIVE_CACHE_HIT = 10880, // NXDOMAIN negative TTL active; upstream resolution throttled.
    ERR_LOOM_CONTROL_PLANE_UNREACHABLE = 10881, // xDS/config snapshot stream offline; operating in cached LKG mode.
    ERR_LOOM_GOSSIP_ANTI_ENTROPY_LAG = 10882, // SWIM/CRDT gossip delta digest missed epoch; triggering full sync.
    ERR_LOOM_EGRESS_POLICY_BLOCKED = 10883, // Outbound destination denied by L7/SNI zero-trust egress allowlist.
    ERR_LOOM_NAT_PORT_EXHAUSTION = 10884, // Ephemeral 5-tuple SNAT port block saturated for gateway VIP.
    ERR_LOOM_VPN_TUNNEL_REKEY_FAIL = 10885, // WireGuard/IPsec tunnel handshake stalled; failing over to backup POP.
    ERR_LOOM_RATE_LIMIT_BURST_CAP = 10886, // Distributed GCRA/token-bucket rejected burst; see retry_after_ms.
    ERR_LOOM_WAF_SIGNATURE_BLOCKED = 10887, // Deep packet / L7 inspection matched adversarial SQLi/XSS/SSRF rule.
    ERR_LOOM_BOT_CHALLENGE_REQUIRED = 10888, // Behavioral risk score requires client attestation or PoW challenge.
    ERR_LOOM_TRACE_SAMPLING_DROPPED = 10889, // Tail-sampling ring buffer dropped non-anomalous debug spans.
    ERR_LOOM_ALERT_SILENCE_CONFLICT = 10890, // Duplicate alert inhibit/silence rule collision resolved by priority.
    ERR_LOOM_COST_CAP_HARD_STOP = 10891, // Organization cloud/compute spend reached hard circuit ceiling.
    ERR_LOOM_CHAOS_FAULT_INJECTED = 10892, // Intentional chaos monkey fault injection active under active experiment ID.
    ERR_LOOM_SHADOW_DIFF_DIVERGED = 10893, // Dark-launch shadow mirror response diverged beyond tolerance budget.
    ERR_LOOM_CONFORMANCE_ORACLE_FAIL = 10894, // Jepsen/linearizability or determinism oracle reported violation.
    ERR_LOOM_ARTIFACT_SBOM_UNTRUSTED = 10895, // Unsigned artifact, missing SLSA provenance, or banned CVE detected.
    ERR_LOOM_WEBHOOK_DELIVERY_EXHAUSTED = 10896, // Signed webhook receiver returned 5xx/timeout past exponential backoff cap.
    ERR_LOOM_TENANT_EXPORT_REDACT_ERR = 10897, // PII/GDPR erasure or audit export pre-flight verification failed.
    ERR_LOOM_HOT_RELOAD_ROLLBACK = 10898, // In-place config/plugin generation swap failed readiness check; kept previous generation.
    ERR_LOOM_INTERNAL_PANIC_RECOVERED = 10899 // Supervisor catch_unwind trapped worker fault and initiated clean restart.
};
```

### 13.1 Complete `E10700..E10899` Diagnostic & Recovery Matrix

| Error Code | Symbol | Domain / Category | Retry / Recovery Policy | Diagnostic Condition |
|---|---|---|---|---|
| E10700 | `ERR_LOOM_INVALID_CONFIG` | Validation | No | Typed configuration or invariant bounds check failed at construction/reconfigure. |
| E10701 | `ERR_LOOM_DEADLINE_EXCEEDED` | Timing | Yes (Idempotent) | Operation exceeded caller-supplied Option[Deadline] budget. |
| E10702 | `ERR_LOOM_CANCELLED` | Lifecycle | No | Structured CancelToken triggered cooperative task or pipeline abort. |
| E10703 | `ERR_LOOM_BACKPRESSURE_FULL` | FlowControl | Yes (Backoff) | Bounded $latch or mailbox exceeded high watermark; caller must shed or yield. |
| E10704 | `ERR_LOOM_FSM_INVALID_TRANSITION` | StateMachine | No | Illegal typed FSM event attempted from incompatible $state_* variant. |
| E10705 | `ERR_LOOM_FENCING_TOKEN_STALE` | Consensus | Re-acquire | Monotonic epoch/fencing token superseded by higher-term leader. |
| E10706 | `ERR_LOOM_QUORUM_UNREACHABLE` | Consensus | Yes (Backoff) | Majority/Byzantine quorum of replicas unavailable within election timeout. |
| E10707 | `ERR_LOOM_SPLIT_BRAIN_DETECTED` | Safety | Freeze+Reconcile | Conflicting authoritative writers detected; strict fencing halted mutation. |
| E10708 | `ERR_LOOM_CKPT_CORRUPTED` | Durability | Rollback | CRC32C/BLAKE3 checksum or Merkle root mismatch while verifying snapshot/WAL. |
| E10709 | `ERR_LOOM_AUTHZ_DENIED` | Security | No | ABAC/RBAC/capability policy evaluation denied principal action on resource. |
| E10710 | `ERR_LOOM_ATTESTATION_FAILED` | Security | No | mTLS SVID, SPIFFE workload identity, or enclave quote verification failed. |
| E10711 | `ERR_LOOM_VMEM_PRESSURE_OOM` | Memory | Shed/Spill | $vmem arena tier pressure tripped admission gate; cold spill or reject active. |
| E10712 | `ERR_LOOM_CIRCUIT_OPEN` | Resilience | HalfOpen Probe | Fail-fast circuit breaker open due to downstream error-budget burn. |
| E10713 | `ERR_LOOM_IDEMPOTENCY_CONFLICT` | Correctness | Inspect Receipt | Idempotency key replayed with mismatched canonical payload digest. |
| E10714 | `ERR_LOOM_INVARIANT_VIOLATION` | Correctness | Quarantine | Runtime conservation, monotonicity, or postcondition oracle failed. |
| E10715 | `ERR_LOOM_WRK_FAULT` | Module::worker | Policy/FSM | Domain execution or invariant fault in Worker (`$std::loom::worker`). |
| E10716 | `ERR_LOOM_RTN_FAULT` | Module::routine | Policy/FSM | Domain execution or invariant fault in Routine (`$std::loom::routine`). |
| E10717 | `ERR_LOOM_SUP_FAULT` | Module::supervisor | Policy/FSM | Domain execution or invariant fault in Supervisor / Hypervisor (`$std::loom::supervisor`). |
| E10718 | `ERR_LOOM_CTL_FAULT` | Module::controller | Policy/FSM | Domain execution or invariant fault in Controller (`$std::loom::controller`). |
| E10719 | `ERR_LOOM_LB_FAULT` | Module::lb | Policy/FSM | Domain execution or invariant fault in Load Balancer (`$std::loom::lb`). |
| E10720 | `ERR_LOOM_ARB_FAULT` | Module::arbiter | Policy/FSM | Domain execution or invariant fault in Arbiter / Scheduler (`$std::loom::arbiter`). |
| E10721 | `ERR_LOOM_EXE_FAULT` | Module::executor | Policy/FSM | Domain execution or invariant fault in Executor / Runtime (`$std::loom::executor`). |
| E10722 | `ERR_LOOM_PRC_FAULT` | Module::process | Policy/FSM | Domain execution or invariant fault in Process / Subprocess / Pty Runner (`$std::loom::process`). |
| E10723 | `ERR_LOOM_CRN_FAULT` | Module::cron | Policy/FSM | Domain execution or invariant fault in Cron / Calendar / Recurring-job Scheduler (`$std::loom::cron`). |
| E10724 | `ERR_LOOM_JOBM_FAULT` | Module::job_manager | Policy/FSM | Domain execution or invariant fault in Job-manager / Two-level-scheduler / Cron-dag & Capacity-demand Engine (`$std::loom::job_manager`). |
| E10725 | `ERR_LOOM_CELL_FAULT` | Module::compute_cell | Policy/FSM | Domain execution or invariant fault in Distributed-compute-cell / Three-mode-coordinator / Gang-scheduler & Accelerator-fabric Engine (`$std::loom::compute_cell`). |
| E10726 | `ERR_LOOM_CHN_FAULT` | Module::channel | Policy/FSM | Domain execution or invariant fault in Channel / Queue / Bus (`$std::loom::channel`). |
| E10727 | `ERR_LOOM_RCT_FAULT` | Module::reactor | Policy/FSM | Domain execution or invariant fault in Reactor / Poller / Event Loop (`$std::loom::reactor`). |
| E10728 | `ERR_LOOM_SYN_FAULT` | Module::sync | Policy/FSM | Domain execution or invariant fault in Synchronizer / Coordinator (`$std::loom::sync`). |
| E10729 | `ERR_LOOM_BTC_FAULT` | Module::batcher | Policy/FSM | Domain execution or invariant fault in Batcher / Coalescer / Singleflight Engine (`$std::loom::batcher`). |
| E10730 | `ERR_LOOM_STM_FAULT` | Module::stream | Policy/FSM | Domain execution or invariant fault in Stream / Window / Cep Engine (`$std::loom::stream`). |
| E10731 | `ERR_LOOM_CTX_FAULT` | Module::context | Policy/FSM | Domain execution or invariant fault in Context / Scope / Cancellation Tree (`$std::loom::context`). |
| E10732 | `ERR_LOOM_COL_FAULT` | Module::collective | Policy/FSM | Domain execution or invariant fault in Collective / Data-parallel / Simd Engine (`$std::loom::collective`). |
| E10733 | `ERR_LOOM_RCTV_FAULT` | Module::reactive | Policy/FSM | Domain execution or invariant fault in Reactive / Signal / Blackboard / Tuple-space Engine (`$std::loom::reactive`). |
| E10734 | `ERR_LOOM_DAG_FAULT` | Module::dag | Policy/FSM | Domain execution or invariant fault in Pipeline / Graph / Dag Engine (`$std::loom::dag`). |
| E10735 | `ERR_LOOM_ACT_FAULT` | Module::actor | Policy/FSM | Domain execution or invariant fault in Actor / State Machine (fsm) (`$std::loom::actor`). |
| E10736 | `ERR_LOOM_WFL_FAULT` | Module::workflow | Policy/FSM | Domain execution or invariant fault in Workflow / Saga / Transaction Engine (`$std::loom::workflow`). |
| E10737 | `ERR_LOOM_PRCP_FAULT` | Module::process_plane | Policy/FSM | Domain execution or invariant fault in Durable-process-engine / Human-task-workflow / Event-runbook & Lock Coordinator (`$std::loom::process_plane`). |
| E10738 | `ERR_LOOM_ALC_FAULT` | Module::alloc | Policy/FSM | Domain execution or invariant fault in Allocator / Memory & Buffer Manager (`$std::loom::alloc`). |
| E10739 | `ERR_LOOM_DEV_FAULT` | Module::device | Policy/FSM | Domain execution or invariant fault in Device / Accelerator / Offload Manager (`$std::loom::device`). |
| E10740 | `ERR_LOOM_RPL_FAULT` | Module::pool | Policy/FSM | Domain execution or invariant fault in Resource Pool / Lease Manager (`$std::loom::pool`). |
| E10741 | `ERR_LOOM_REC_FAULT` | Module::reclaimer | Policy/FSM | Domain execution or invariant fault in Reclaimer / Gc / Lifetime Engine (`$std::loom::reclaimer`). |
| E10742 | `ERR_LOOM_DSM_FAULT` | Module::dsm | Policy/FSM | Domain execution or invariant fault in Dsm / Pgas / One-sided Rdma Engine (`$std::loom::dsm`). |
| E10743 | `ERR_LOOM_SKT_FAULT` | Module::sketch | Policy/FSM | Domain execution or invariant fault in Concurrent-collection & Probabilistic-sketch Suite (`$std::loom::sketch`). |
| E10744 | `ERR_LOOM_PWR_FAULT` | Module::power | Policy/FSM | Domain execution or invariant fault in Power / Thermal / Energy Governor (`$std::loom::power`). |
| E10745 | `ERR_LOOM_SEC_FAULT` | Module::security | Policy/FSM | Domain execution or invariant fault in Security / Capability / Vault Enforcer (`$std::loom::security`). |
| E10746 | `ERR_LOOM_IDN_FAULT` | Module::identity | Policy/FSM | Domain execution or invariant fault in Identity / Naming / Hierarchical-id & Namespace Resolver (`$std::loom::identity`). |
| E10747 | `ERR_LOOM_PKI_FAULT` | Module::pki | Policy/FSM | Domain execution or invariant fault in Pki / Certificate-authority / Attestation & Trust-anchor Engine (`$std::loom::pki`). |
| E10748 | `ERR_LOOM_KMS_FAULT` | Module::kms | Policy/FSM | Domain execution or invariant fault in Cryptographic-kms / Hsm / Enclave & Ceremony Vault (`$std::loom::kms`). |
| E10749 | `ERR_LOOM_TNC_FAULT` | Module::tenancy | Policy/FSM | Domain execution or invariant fault in Tenancy-hierarchy / Organization-tree & Scope-inheritance Engine (`$std::loom::tenancy`). |
| E10750 | `ERR_LOOM_IAM_FAULT` | Module::iam | Policy/FSM | Domain execution or invariant fault in Iam / Policy-graph / Capability-delegation & Attribution Engine (`$std::loom::iam`). |
| E10751 | `ERR_LOOM_USR_FAULT` | Module::credentials | Policy/FSM | Domain execution or invariant fault in User-credential / Authentication-session / Mfa & Lockout Manager (`$std::loom::credentials`). |
| E10752 | `ERR_LOOM_BST_FAULT` | Module::bastion | Policy/FSM | Domain execution or invariant fault in Bastion / Privileged-session-recorder / Jit-access & Break-glass Gateway (`$std::loom::bastion`). |
| E10753 | `ERR_LOOM_SKM_FAULT` | Module::key_catalog | Policy/FSM | Domain execution or invariant fault in Security-management / Key-ring-catalog & Secret-metadata Engine (`$std::loom::key_catalog`). |
| E10754 | `ERR_LOOM_BOOT_FAULT` | Module::measured_boot | Policy/FSM | Domain execution or invariant fault in Hardware-root-of-trust / Measured-boot / Luks-tpm & Verity-os Loader (`$std::loom::measured_boot`). |
| E10755 | `ERR_LOOM_EBPF_FAULT` | Module::ebpf_sensor | Policy/FSM | Domain execution or invariant fault in Ebpf / Runtime-security-sensor / Syscall-auditor & Containment Enforcer (`$std::loom::ebpf_sensor`). |
| E10756 | `ERR_LOOM_GKP_FAULT` | Module::gatekeeper | Policy/FSM | Domain execution or invariant fault in Gatekeeper / Limiter / Circuit Breaker (`$std::loom::gatekeeper`). |
| E10757 | `ERR_LOOM_REG_FAULT` | Module::registry | Policy/FSM | Domain execution or invariant fault in Registry / Directory / Discovery / Router (`$std::loom::registry`). |
| E10758 | `ERR_LOOM_GW_FAULT` | Module::broker | Policy/FSM | Domain execution or invariant fault in Broker / Relay / Proxy / Gateway (`$std::loom::broker`). |
| E10759 | `ERR_LOOM_TX_FAULT` | Module::transport | Policy/FSM | Domain execution or invariant fault in Transport / Wire / Codec Layer (`$std::loom::transport`). |
| E10760 | `ERR_LOOM_RPC_FAULT` | Module::rpc | Policy/FSM | Domain execution or invariant fault in Rpc / Ipc / Service-contract Layer (`$std::loom::rpc`). |
| E10761 | `ERR_LOOM_TOP_FAULT` | Module::topology | Policy/FSM | Domain execution or invariant fault in Topology / Mesh / Overlay Manager (`$std::loom::topology`). |
| E10762 | `ERR_LOOM_DNS_FAULT` | Module::dns | Policy/FSM | Domain execution or invariant fault in Dns / Name-steering / Anycast & Challenge Responder (`$std::loom::dns`). |
| E10763 | `ERR_LOOM_CDN_FAULT` | Module::cdn | Policy/FSM | Domain execution or invariant fault in Cdn / Content-delivery / Origin-shield & Asset-distribution Engine (`$std::loom::cdn`). |
| E10764 | `ERR_LOOM_EGR_FAULT` | Module::egress | Policy/FSM | Domain execution or invariant fault in Egress-controller / Outbound-policy / Dlp & Exfiltration Guard (`$std::loom::egress`). |
| E10765 | `ERR_LOOM_DCY_FAULT` | Module::decoy | Policy/FSM | Domain execution or invariant fault in Decoy / Honeypot / Canary-token & Deception Tripwire Engine (`$std::loom::decoy`). |
| E10766 | `ERR_LOOM_CLI_FAULT` | Module::client_sdk | Policy/FSM | Domain execution or invariant fault in Client-sdk / Edge-consumer / Topology-hiding & Resilient-session Engine (`$std::loom::client_sdk`). |
| E10767 | `ERR_LOOM_IPC_FAULT` | Module::polyglot_ipc | Policy/FSM | Domain execution or invariant fault in Multi-plane-ipc / Polyglot-lane-bridge & Colocation-isolation Supervisor (`$std::loom::polyglot_ipc`). |
| E10768 | `ERR_LOOM_NETD_FAULT` | Module::netsvc | Policy/FSM | Domain execution or invariant fault in Networking-services / Ipam / Virtual-network & Firewall-ruleset Data-plane Engine (`$std::loom::netsvc`). |
| E10769 | `ERR_LOOM_NREG_FAULT` | Module::net_registrar | Policy/FSM | Domain execution or invariant fault in Network-registrar / Urid-allocator / Sealed-record & Routing-plan Engine (`$std::loom::net_registrar`). |
| E10770 | `ERR_LOOM_EDGE_FAULT` | Module::edge_ingress | Policy/FSM | Domain execution or invariant fault in Edge-ingress / Xds-envoy / Waf & Api-gateway Engine (`$std::loom::edge_ingress`). |
| E10771 | `ERR_LOOM_RLY_FAULT` | Module::nat_relay | Policy/FSM | Domain execution or invariant fault in Nat-traversal / Stun-turn-derp / Blind-ciphertext Relay & Promotion Engine (`$std::loom::nat_relay`). |
| E10772 | `ERR_LOOM_MSH_FAULT` | Module::mesh_sidecar | Policy/FSM | Domain execution or invariant fault in Wireguard / Encrypted-overlay / Netlink & Nftables Mesh-agent Sidecar (`$std::loom::mesh_sidecar`). |
| E10773 | `ERR_LOOM_BGP_FAULT` | Module::bgp_anycast | Policy/FSM | Domain execution or invariant fault in Bgp / Anycast-speaker / Route-health-injector & Drain Choreographer (`$std::loom::bgp_anycast`). |
| E10774 | `ERR_LOOM_CLK_FAULT` | Module::clock | Policy/FSM | Domain execution or invariant fault in Clock / Timer / Ticker (`$std::loom::clock`). |
| E10775 | `ERR_LOOM_CON_FAULT` | Module::consensus | Policy/FSM | Domain execution or invariant fault in Consensus / Replication / Membership Engine (`$std::loom::consensus`). |
| E10776 | `ERR_LOOM_SHD_FAULT` | Module::shard | Policy/FSM | Domain execution or invariant fault in Shard / Partition / Rebalance Manager (`$std::loom::shard`). |
| E10777 | `ERR_LOOM_TIM_FAULT` | Module::timesync | Policy/FSM | Domain execution or invariant fault in Time-synchronization / Authenticated-clock / Leap-smear & Fencing-oracle Engine (`$std::loom::timesync`). |
| E10778 | `ERR_LOOM_SEED_FAULT` | Module::bootstrap_seed | Policy/FSM | Domain execution or invariant fault in Bootstrap-seed / Tuf-network-map / Trust-root-rotator & Joiner-enrollment Relay (`$std::loom::bootstrap_seed`). |
| E10779 | `ERR_LOOM_WIT_FAULT` | Module::witness | Policy/FSM | Domain execution or invariant fault in Consensus-witness / Log-less-arbiter / Vote-safety & Split-brain-prevention Engine (`$std::loom::witness`). |
| E10780 | `ERR_LOOM_STO_FAULT` | Module::store | Policy/FSM | Domain execution or invariant fault in Store / Cache / Journal (wal) (`$std::loom::store`). |
| E10781 | `ERR_LOOM_VFS_FAULT` | Module::vfs | Policy/FSM | Domain execution or invariant fault in Vfs / File / Block & Object I/o Engine (`$std::loom::vfs`). |
| E10782 | `ERR_LOOM_ERS_FAULT` | Module::erasure | Policy/FSM | Domain execution or invariant fault in Compression / Erasure-coding / Integrity Engine (`$std::loom::erasure`). |
| E10783 | `ERR_LOOM_SNP_FAULT` | Module::snapshot | Policy/FSM | Domain execution or invariant fault in Snapshot / Backup / Archive / Tiering Manager (`$std::loom::snapshot`). |
| E10784 | `ERR_LOOM_COH_FAULT` | Module::coherence | Policy/FSM | Domain execution or invariant fault in Polyglot-persistence / Cross-engine-coherence & Cdc-projection Coordinator (`$std::loom::coherence`). |
| E10785 | `ERR_LOOM_RDN_FAULT` | Module::redundancy | Policy/FSM | Domain execution or invariant fault in Redundancy / Stand-in-takeover / Recycle-bin & Disaster-recovery Drill Engine (`$std::loom::redundancy`). |
| E10786 | `ERR_LOOM_DST_FAULT` | Module::dist_storage | Policy/FSM | Domain execution or invariant fault in Distributed-storage / Object-block-nvmeof & Placement-group Engine (`$std::loom::dist_storage`). |
| E10787 | `ERR_LOOM_FSC_FAULT` | Module::file_catalog | Policy/FSM | Domain execution or invariant fault in File-management / Posix-webdav / Bit-packed-metadata & Inode Catalog Engine (`$std::loom::file_catalog`). |
| E10788 | `ERR_LOOM_MGM_FAULT` | Module::fleet_mirror | Policy/FSM | Domain execution or invariant fault in Fleet-management / Authoritative-main-to-local-sub Mirror & Db-control Plane (`$std::loom::fleet_mirror`). |
| E10789 | `ERR_LOOM_VKC_FAULT` | Module::volatile_cache | Policy/FSM | Domain execution or invariant fault in Volatile-cache / Structured-keyspace / Invalidation-fanout & Hot-slot Counter Engine (`$std::loom::volatile_cache`). |
| E10790 | `ERR_LOOM_BKV_FAULT` | Module::backup_vault | Policy/FSM | Domain execution or invariant fault in Backup-vault / Pull-window / Object-lock & Witnessed-merkle Archive Engine (`$std::loom::backup_vault`). |
| E10791 | `ERR_LOOM_DRP_FAULT` | Module::data_recovery | Policy/FSM | Domain execution or invariant fault in Data-recovery / Pitr-window / Recovery-point-verifier & Dr-plane Engine (`$std::loom::data_recovery`). |
| E10792 | `ERR_LOOM_SNPF_FAULT` | Module::snapshotter | Policy/FSM | Domain execution or invariant fault in Lazy-image-snapshotter / Content-addressed-rootfs & Local-artifact-cache Engine (`$std::loom::snapshotter`). |
| E10793 | `ERR_LOOM_CKPT_FAULT` | Module::checkpoint_handoff | Policy/FSM | Domain execution or invariant fault in Process-checkpoint / Criu-migration & Live-state-handoff Engine (`$std::loom::checkpoint_handoff`). |
| E10794 | `ERR_LOOM_HWB_FAULT` | Module::hwbridge | Policy/FSM | Domain execution or invariant fault in Hardware-bridge / Peripheral-adapter / Fieldbus & Iot-protocol Gateway (`$std::loom::hwbridge`). |
| E10795 | `ERR_LOOM_ORC_FAULT` | Module::oracle | Policy/FSM | Domain execution or invariant fault in Oracle / External-truth / Quorum-aggregator & Verifiable-randomness Bridge (`$std::loom::oracle`). |
| E10796 | `ERR_LOOM_SRCH_FAULT` | Module::search | Policy/FSM | Domain execution or invariant fault in Search / Inverted-vector-hybrid Index & Ranking Engine (`$std::loom::search`). |
| E10797 | `ERR_LOOM_MQ_FAULT` | Module::msg_broker | Policy/FSM | Domain execution or invariant fault in Message-broker / Stream-queue-bridge / Delivery-token & Dlq-replay Engine (`$std::loom::msg_broker`). |
| E10798 | `ERR_LOOM_MAL_FAULT` | Module::mail_gateway | Policy/FSM | Domain execution or invariant fault in Transactional-mail / Outbound-notification & Inbound-ticket-parsing Gateway (`$std::loom::mail_gateway`). |
| E10799 | `ERR_LOOM_WBH_FAULT` | Module::webhook | Policy/FSM | Domain execution or invariant fault in Webhook-dispatcher / Event-subscription & Signature-verification Engine (`$std::loom::webhook`). |
| E10800 | `ERR_LOOM_CFG_FAULT` | Module::config | Policy/FSM | Domain execution or invariant fault in Config / Policy / Feature-flag Engine (`$std::loom::config`). |
| E10801 | `ERR_LOOM_SIM_FAULT` | Module::sim | Policy/FSM | Domain execution or invariant fault in Simulator / Harness / Fault Injector (`$std::loom::sim`). |
| E10802 | `ERR_LOOM_PLG_FAULT` | Module::plugin | Policy/FSM | Domain execution or invariant fault in Plugin / Dynamic-loader / Ffi Bridge (`$std::loom::plugin`). |
| E10803 | `ERR_LOOM_INS_FAULT` | Module::inspector | Policy/FSM | Domain execution or invariant fault in Live-inspector / Runtime-debugger / Admin-console (`$std::loom::inspector`). |
| E10804 | `ERR_LOOM_JIT_FAULT` | Module::jit | Policy/FSM | Domain execution or invariant fault in Jit / Runtime-compiler / Code-cache Manager (`$std::loom::jit`). |
| E10805 | `ERR_LOOM_TRP_FAULT` | Module::trap | Policy/FSM | Domain execution or invariant fault in Trap / Interrupt / Signal / Unwind Dispatcher (`$std::loom::trap`). |
| E10806 | `ERR_LOOM_BOT_FAULT` | Module::booter | Policy/FSM | Domain execution or invariant fault in Dependency-injector / Lifecycle-graph / Booter (`$std::loom::booter`). |
| E10807 | `ERR_LOOM_SCH_FAULT` | Module::schema | Policy/FSM | Domain execution or invariant fault in Schema / Serializer / Type-registry Engine (`$std::loom::schema`). |
| E10808 | `ERR_LOOM_VRF_FAULT` | Module::verifier | Policy/FSM | Domain execution or invariant fault in Fuzzer / Property-tester / Verifier Bridge (`$std::loom::verifier`). |
| E10809 | `ERR_LOOM_TPL_FAULT` | Module::template_applier | Policy/FSM | Domain execution or invariant fault in Declarative-template-renderer / Foreign-edit-detector & Staged-os-config Applier (`$std::loom::template_applier`). |
| E10810 | `ERR_LOOM_SQL_FAULT` | Module::sql_invariants | Policy/FSM | Domain execution or invariant fault in Sql-state-invariant / Guard-trigger / Append-only-history & Migration-ledger Engine (`$std::loom::sql_invariants`). |
| E10811 | `ERR_LOOM_DEP_FAULT` | Module::deployer | Policy/FSM | Domain execution or invariant fault in Deployer / Rollout / Upgrade Coordinator (`$std::loom::deployer`). |
| E10812 | `ERR_LOOM_BLD_FAULT` | Module::build_factory | Policy/FSM | Domain execution or invariant fault in Build-factory / Hermetic-sandbox / Supply-chain & Artifact-admission Engine (`$std::loom::build_factory`). |
| E10813 | `ERR_LOOM_MDL_FAULT` | Module::model_floor | Policy/FSM | Domain execution or invariant fault in Model-serving / Inference-floor / Embedding & Adapter-routing Engine (`$std::loom::model_floor`). |
| E10814 | `ERR_LOOM_AGT_FAULT` | Module::agent_host | Policy/FSM | Domain execution or invariant fault in Autonomous-agent / Tool-gateway / Mcp & Session-sandbox Host (`$std::loom::agent_host`). |
| E10815 | `ERR_LOOM_APP_FAULT` | Module::app_host | Policy/FSM | Domain execution or invariant fault in Application-host / Microvm-container-wasm-paas & Interface-layer Engine (`$std::loom::app_host`). |
| E10816 | `ERR_LOOM_SVC_FAULT` | Module::service_host | Policy/FSM | Domain execution or invariant fault in Service-runtime-host / Blue-green-rollout & Local-control-plane Engine (`$std::loom::service_host`). |
| E10817 | `ERR_LOOM_ART_FAULT` | Module::artifact_registry | Policy/FSM | Domain execution or invariant fault in Artifact-registry / Oci-weight-store / Continuous-rescanner & P2p-distributor (`$std::loom::artifact_registry`). |
| E10818 | `ERR_LOOM_REL_FAULT` | Module::release_deploy | Policy/FSM | Domain execution or invariant fault in Release-deployment / Independent-verifier / Wave-attestation & Delivery-layer Engine (`$std::loom::release_deploy`). |
| E10819 | `ERR_LOOM_OPR_FAULT` | Module::fleet_operator | Policy/FSM | Domain execution or invariant fault in Fleet-operator / Bare-metal-vm-provisioner / Patch-campaign & Autoscaling Engine (`$std::loom::fleet_operator`). |
| E10820 | `ERR_LOOM_TLC_FAULT` | Module::telemetry_collector | Policy/FSM | Domain execution or invariant fault in Telemetry-collector / Four-lane-ingest / Cardinality-guard & Recording-rule Engine (`$std::loom::telemetry_collector`). |
| E10821 | `ERR_LOOM_TLM_FAULT` | Module::telemetry | Policy/FSM | Domain execution or invariant fault in Telemetry / Tracer / Profiler / Logger (`$std::loom::telemetry`). |
| E10822 | `ERR_LOOM_MTR_FAULT` | Module::meter | Policy/FSM | Domain execution or invariant fault in Meter / Resource-accountant / Quota-ledger (`$std::loom::meter`). |
| E10823 | `ERR_LOOM_AUD_FAULT` | Module::auditor | Policy/FSM | Domain execution or invariant fault in Compliance-auditor / Tamper-evident-ledger / Cmdb & Forensic-investigation Engine (`$std::loom::auditor`). |
| E10824 | `ERR_LOOM_OPS_FAULT` | Module::ops_itsm | Policy/FSM | Domain execution or invariant fault in Operations / Incident-response / Itsm-ticketing & Slo-burn Alert Engine (`$std::loom::ops_itsm`). |
| E10825 | `ERR_LOOM_BIL_FAULT` | Module::billing | Policy/FSM | Domain execution or invariant fault in Commercial-billing / Usage-rating / Double-entry-ledger & Settlement Engine (`$std::loom::billing`). |
| E10826 | `ERR_LOOM_GOV_FAULT` | Module::governance | Policy/FSM | Domain execution or invariant fault in Resource-governance / Quota-hierarchy / Landing-zone & Iac-lifecycle Manager (`$std::loom::governance`). |
| E10827 | `ERR_LOOM_OBS_FAULT` | Module::obs_reconciler | Policy/FSM | Domain execution or invariant fault in Logs-metrics-netmon-health / Four-domain Observability Data-plane Reconciler (`$std::loom::obs_reconciler`). |
| E10828 | `ERR_LOOM_CLD_FAULT` | Module::cloud_facade | Policy/FSM | Domain execution or invariant fault in Cloud-control-plane / Offering-facade / Five-layer-reconciler & Provider-crosswalk Engine (`$std::loom::cloud_facade`). |
| E10829 | `ERR_LOOM_FND_FAULT` | Module::foundation | Policy/FSM | Domain execution or invariant fault in Universal Stdlib Cross-cutting Contract / Primitive & Invariant Foundation (`$std::loom::foundation`). |
| E10830 | `ERR_LOOM_WIRE_FRAME_CORRUPT` | Transport | Reset Stream | Transport framing magic/length/varint malformed or truncated. |
| E10831 | `ERR_LOOM_PROTOCOL_VERSION_MISMATCH` | Transport | Negotiate | Peer advertised incompatible ALPN or wire schema version. |
| E10832 | `ERR_LOOM_CONNECTION_DRAINING` | Transport | Reconnect | Peer sent HTTP/2 GOAWAY or graceful drain notice. |
| E10833 | `ERR_LOOM_TLS_HANDSHAKE_TIMEOUT` | Security | Yes (Jitter) | TLS/mTLS handshake or OCSP stapling exceeded handshake deadline. |
| E10834 | `ERR_LOOM_KEY_ROTATION_PENDING` | Security | Retry w/ New Key | Envelope DEK/KEK version expired during dual-key grace rollover. |
| E10835 | `ERR_LOOM_REPLAY_NONCE_SEEN` | Security | No | One-time anti-replay nonce or timestamp window already consumed. |
| E10836 | `ERR_LOOM_SECRET_REVOKED` | Security | Re-issue | Dynamic leased credential or JIT secret was explicitly revoked. |
| E10837 | `ERR_LOOM_TENANT_QUOTA_EXHAUSTED` | MultiTenancy | Upgrade/Throttle | Tenant hard cap on CPU, $vmem, IOPs, or token spend reached. |
| E10838 | `ERR_LOOM_NOISY_NEIGHBOR_ISOLATED` | MultiTenancy | Reroute Cell | Work-stealing/cgroup cell isolated due to tail-latency interference. |
| E10839 | `ERR_LOOM_SHARD_MOVED_PERMANENT` | Partitioning | Refresh Map | Consistent-hash ring rebalanced; retry against new shard owner epoch. |
| E10840 | `ERR_LOOM_SHARD_SPLITTING` | Partitioning | Yes (Brief Wait) | Key-range dual-write split barrier active; retry on new routing generation. |
| E10841 | `ERR_LOOM_VECTOR_CLOCK_DIVERGED` | Replication | CRDT/Resolve | Concurrent causally unordered versions require merge or LWW tie-break. |
| E10842 | `ERR_LOOM_READ_STALE_REPLICA` | Consistency | Route Leader | Follower applied_index lags behind caller read-your-writes LSN. |
| E10843 | `ERR_LOOM_SERIALIZABLE_CONFLICT` | Transactions | Abort+Retry | SSI read-write dependency cycle detected at commit barrier. |
| E10844 | `ERR_LOOM_DEADLOCK_VICTIM_ABORT` | Transactions | Yes (Jitter) | Wait-for graph cycle broken by wound-wait youngest-txn abort. |
| E10845 | `ERR_LOOM_TWO_PC_PRESUMED_ABORT` | Transactions | Reconcile Log | Coordinator prepare lease expired before Commit decision persisted. |
| E10846 | `ERR_LOOM_SAGA_COMPENSATION_FAILED` | Workflow | DLQ/Human | Backward compensating action exhausted retries; parked in intervention queue. |
| E10847 | `ERR_LOOM_DAG_CYCLE_DETECTED` | Scheduling | Fix Spec | Topological validator detected cycle in task/stage dependency graph. |
| E10848 | `ERR_LOOM_PLACEMENT_UNSATISFIABLE` | Scheduling | Relax Taints | No healthy node matches GPU/VRAM/NUMA/locality affinity constraints. |
| E10849 | `ERR_LOOM_PREEMPTED_HIGHER_PRIO` | Scheduling | Checkpoint+Requeue | Work unit preempted cleanly at preemption barrier by higher priority class. |
| E10850 | `ERR_LOOM_LEASE_RENEWAL_LOST` | Coordination | Step Down | Heartbeat missed lease TTL; worker immediately drops leadership. |
| E10851 | `ERR_LOOM_BARRIER_PARTICIPANT_LEFT` | Coordination | Re-form | Distributed barrier member disconnected prior to arrival quorum. |
| E10852 | `ERR_LOOM_WAL_APPEND_IO_FAIL` | Storage | Failsafe Halt | Direct/fsync WAL append failed; node enters read-only safety quarantine. |
| E10853 | `ERR_LOOM_COMPACTION_STALLED` | Storage | Throttle Writes | L0 SSTable count hit write-stall limit during background compaction. |
| E10854 | `ERR_LOOM_SCHEMA_INCOMPATIBLE` | Serialization | Adapter/Reject | Payload schema evolution violates BACKWARD/FULL compatibility contract. |
| E10855 | `ERR_LOOM_DESER_POISON_PILL` | Serialization | Move to DLQ | Repeated decode failure routes immutable payload to dead-letter vault. |
| E10856 | `ERR_LOOM_TOKEN_BUDGET_DEPLETED` | AI/Metering | Renew Grant | Inference/agent prompt+completion token ceiling exhausted for session. |
| E10857 | `ERR_LOOM_CONTEXT_WINDOW_OVERFLOW` | AI/Inference | Compact/Evict | Prompt + paged KV cache exceeds model context sequence capacity. |
| E10858 | `ERR_LOOM_GUARDRAIL_POLICY_TRIPPED` | AI/Safety | Block+Audit | PII/toxicity/injection/tool-sandbox guardrail blocked output or tool call. |
| E10859 | `ERR_LOOM_TOOL_SANDBOX_VIOLATION` | Sandbox | Kill Container | Seccomp/landlock/ebpf monitor terminated disallowed syscall or egress. |
| E10860 | `ERR_LOOM_MODEL_WARMUP_NOT_READY` | AI/Inference | Route Warm Pool | Model weights/KV arena still streaming from NVMe into $tier1_hbm/$tier2_dram. |
| E10861 | `ERR_LOOM_BATCH_PADDING_UNDERFLOW` | Batching | Flush Partial | Micro-batch coalescer flushed partial frame at max-wait timer. |
| E10862 | `ERR_LOOM_ZERO_COPY_PIN_REFUSED` | Memory | Fallback Copy | RDMA/DMA page pinning quota exceeded; fell back to bounded copy. |
| E10863 | `ERR_LOOM_CLOCK_SKEW_BOUND_EXCEEDED` | Timing | Quarantine Node | TrueTime/PTP uncertainty interval exceeded causal commit threshold. |
| E10864 | `ERR_LOOM_HLC_DRIFT_JUMP` | Timing | Re-sync NTP | Physical clock backwards jump detected beyond HLC drift tolerance. |
| E10865 | `ERR_LOOM_CDC_GAP_UNRECOVERABLE` | Streaming | Resnapshot | WAL/binlog offset pruned prior to CDC connector ACK; snapshot required. |
| E10866 | `ERR_LOOM_WATERMARK_LATE_DROP` | Streaming | Side Output | Event arrived past allowed lateness horizon; routed to late-data sink. |
| E10867 | `ERR_LOOM_DLQ_RETENTION_EXPIRED` | Messaging | Archive Cold | Dead-letter item aged past replay window and moved to cold archive. |
| E10868 | `ERR_LOOM_OUTBOX_LAG_THRESHOLD` | Messaging | Scale Relays | Transactional outbox polling lag breached SLA threshold. |
| E10869 | `ERR_LOOM_FANOUT_PARTIAL_FAILURE` | Pipeline | Compensate | Parallel $ppl branch failed after exceeding tolerated straggler budget. |
| E10870 | `ERR_LOOM_SPECULATIVE_HEDGE_LOST` | Pipeline | Accept Winner | Cancelled slower speculative hedge branch after quorum winner finished. |
| E10871 | `ERR_LOOM_EBPF_VERIFIER_REJECTED` | Kernel | Fallback User | eBPF/XDP bytecode failed kernel verifier safety/loop checks. |
| E10872 | `ERR_LOOM_NUMA_NODE_OFFLINE` | Hardware | Migrate Memory | Target NUMA socket or CPU affinity mask unavailable in topology. |
| E10873 | `ERR_LOOM_BACKUP_VERIFICATION_FAIL` | Recovery | Re-run Backup | Synthetic restore/checksum verification drill failed on backup slice. |
| E10874 | `ERR_LOOM_DR_PROMOTION_BLOCKED` | Recovery | Manual Override | Cross-region DR failover blocked due to RPO lag exceeding threshold. |
| E10875 | `ERR_LOOM_BLUE_GREEN_CANARY_REGRESS` | Deployment | Auto Rollback | Automated canary analysis detected p99/error regression vs baseline. |
| E10876 | `ERR_LOOM_FEATURE_FLAG_EVAL_MISS` | Config | Use Fallback | Dynamic rule evaluation fell back to statically compiled safe default. |
| E10877 | `ERR_LOOM_MIGRATION_LOCK_HELD` | Database | Retry Next Slot | DDL online schema migration advisory lock held by peer executor. |
| E10878 | `ERR_LOOM_CONNECTION_POOL_EXHAUSTED` | Database | Shed Waiters | Pool max-wait exceeded while all checked-out connections active. |
| E10879 | `ERR_LOOM_PREPARED_STMT_EVICTED` | Database | Re-prepare | Backend invalidated prepared statement cache following schema DDL. |
| E10880 | `ERR_LOOM_DNS_NEGATIVE_CACHE_HIT` | Discovery | Poll Upstream | NXDOMAIN negative TTL active; upstream resolution throttled. |
| E10881 | `ERR_LOOM_CONTROL_PLANE_UNREACHABLE` | Discovery | Use LastKnownGood | xDS/config snapshot stream offline; operating in cached LKG mode. |
| E10882 | `ERR_LOOM_GOSSIP_ANTI_ENTROPY_LAG` | Discovery | Full State Sync | SWIM/CRDT gossip delta digest missed epoch; triggering full sync. |
| E10883 | `ERR_LOOM_EGRESS_POLICY_BLOCKED` | Network | Audit Alert | Outbound destination denied by L7/SNI zero-trust egress allowlist. |
| E10884 | `ERR_LOOM_NAT_PORT_EXHAUSTION` | Network | Allocate IP Pool | Ephemeral 5-tuple SNAT port block saturated for gateway VIP. |
| E10885 | `ERR_LOOM_VPN_TUNNEL_REKEY_FAIL` | Network | Rotate Endpoint | WireGuard/IPsec tunnel handshake stalled; failing over to backup POP. |
| E10886 | `ERR_LOOM_RATE_LIMIT_BURST_CAP` | Traffic | Retry-After | Distributed GCRA/token-bucket rejected burst; see retry_after_ms. |
| E10887 | `ERR_LOOM_WAF_SIGNATURE_BLOCKED` | Traffic | Quarantine IP | Deep packet / L7 inspection matched adversarial SQLi/XSS/SSRF rule. |
| E10888 | `ERR_LOOM_BOT_CHALLENGE_REQUIRED` | Traffic | Issue Challenge | Behavioral risk score requires client attestation or PoW challenge. |
| E10889 | `ERR_LOOM_TRACE_SAMPLING_DROPPED` | Observability | Adjust HeadRatio | Tail-sampling ring buffer dropped non-anomalous debug spans. |
| E10890 | `ERR_LOOM_ALERT_SILENCE_CONFLICT` | Observability | Merge Window | Duplicate alert inhibit/silence rule collision resolved by priority. |
| E10891 | `ERR_LOOM_COST_CAP_HARD_STOP` | FinOps | Pause NonCrit | Organization cloud/compute spend reached hard circuit ceiling. |
| E10892 | `ERR_LOOM_CHAOS_FAULT_INJECTED` | Verification | Expected Fault | Intentional chaos monkey fault injection active under active experiment ID. |
| E10893 | `ERR_LOOM_SHADOW_DIFF_DIVERGED` | Verification | Inspect Diff | Dark-launch shadow mirror response diverged beyond tolerance budget. |
| E10894 | `ERR_LOOM_CONFORMANCE_ORACLE_FAIL` | Verification | Block Release | Jepsen/linearizability or determinism oracle reported violation. |
| E10895 | `ERR_LOOM_ARTIFACT_SBOM_UNTRUSTED` | SupplyChain | Block Deploy | Unsigned artifact, missing SLSA provenance, or banned CVE detected. |
| E10896 | `ERR_LOOM_WEBHOOK_DELIVERY_EXHAUSTED` | Integration | Disable Endpoint | Signed webhook receiver returned 5xx/timeout past exponential backoff cap. |
| E10897 | `ERR_LOOM_TENANT_EXPORT_REDACT_ERR` | Compliance | Halt Export | PII/GDPR erasure or audit export pre-flight verification failed. |
| E10898 | `ERR_LOOM_HOT_RELOAD_ROLLBACK` | Runtime | Keep ActiveGen | In-place config/plugin generation swap failed readiness check; kept previous generation. |
| E10899 | `ERR_LOOM_INTERNAL_PANIC_RECOVERED` | Runtime | Isolate Worker | Supervisor catch_unwind trapped worker fault and initiated clean restart. |

