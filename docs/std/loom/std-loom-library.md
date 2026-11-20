# `$std::loom` — Universal Concurrent Runtime, Distributed Coordination, Service Fabric & Durable Application Library

> **Package**: `$pkg <- "std-loom"`  
> **Root Namespace**: `$std::loom`  
> **Error Band**: `@error_band("E10700..E10899")` (`LoomError : u16`)  
> **Normative Reference**: All **115 archetypes** and **1,480 requirement pillars** specified in workers, routines and others spec  
> **Vetra Language Compliance**: Strict `$xxx` keyword discipline (zero double-underscore identifiers), E4001 typed FSM states (`$struct: $state_*`), R3-1 implicit class owner (`$cslf`), explicit `$vmem` tier attribution (`$tier0_cache`, `$tier1_hbm`, `$tier2_dram`, `$tier4_nvme`, `$tier5_storage`), Hyper-Async execution classes (`COMPUTE` / `ASYNC` / `SYNC-GATE`), bounded `$pl` / `$ppl` / `$latch` / `$sig` pipelines, and structured `Deadline` + `CancelToken` propagation.

## Normative Library Invariants

1. **Zero Hidden Allocation on Hot Paths**: Sync (`COMPUTE`) validation, hash/CRC checks, token buckets, and atomic metric increments stay strictly inside `$tier0_cache` / `$tier2_dram` pre-reserved memory.
2. **Every I/O Method Is Cancellation-Safe**: Every `$async $fn` returns `$handle[Result[T, LoomError]]` and accepts trailing `(Option[Deadline] deadline, Option[CancelToken] cancel)`. Dropping a `$handle` without `.await` triggers structured child cancellation.
3. **E4001 FSM Completeness**: Every stateful entity models its lifecycle via `$struct: $state_<prefix>_*` structs governed by `$stmac` (`$model <- finite-state-machines`), guaranteeing compile-time unreachable transition rejection.
4. **Epoch & Fencing Token Discipline**: Every distributed writer, lock holder, queue consumer, and leader carries a monotonic `fencing_epoch : u64` inside its `Ticket` to eliminate split-brain hazards.
5. **Unified Decorator Interception**: Every module ships an aspect `$dec: "Loom<Component>Attr"` usable directly over user `$fn`, `$routine`, `$class`, `$struct`, `$pl`, and `$stmac` declarations.


## Parts

- [0. Architecture, Package Manifest, `$vmem` Tiers & Execution Classes](./std-loom-architecture-library.md)
- [1. Execution Units, Supervision, Control Loops & Scheduling](./std-loom-execution-library.md)
- [2. Channels, Reactors, Synchronization, Contexts, Reactive Blackboards & Collectives](./std-loom-channels-library.md)
- [3. Pipelines, DAGs, Actors/FSMs, Durable Workflows, Sagas & Process Planes](./std-loom-pipelines-library.md)
- [4. Memory, Allocators, Reclaimers/GC, Buffers, Devices, DSM/RDMA, Concurrent Collections & Power Governors](./std-loom-memory-library.md)
- [5. Identity, Naming, PKI, KMS/HSM, Tenancy, IAM, Credentials, Bastion, Measured Boot & Runtime Security](./std-loom-identity-library.md)
- [6. Networking, Transport, RPC/IPC, Polyglot Lanes, DNS, Edge/WAF, CDN, Egress/DLP, NAT Relay, Mesh Sidecar, BGP & Deception](./std-loom-networking-library.md)
- [7. Consensus, Clocks, Time-Sync, Bootstrap Seeds, Witnesses & Sharding](./std-loom-consensus-library.md)
- [8. Storage, VFS, Cache, Polyglot Coherence, File/Fleet Catalogs, Erasure Coding, Backup Vaults, Redundancy, DR, Snapshotters & Checkpoints](./std-loom-storage-library.md)
- [9. Messaging Brokers, Hybrid Search, Oracles, Hardware/IoT Bridges, Transactional Mail & Webhooks](./std-loom-messaging-library.md)
- [10. Compilers/JIT, Plugins/FFI, Schemas, Config/Policy, Templates, SQL Invariants, Dependency Injection/Booters, Traps, Live Inspectors & Simulators](./std-loom-compilers-library.md)
- [11. Build Factories, Artifact Registries, Release Deployers, App/Service Hosts, Model Serving Floors, Autonomous Agents & Fleet Operators](./std-loom-build-deploy-library.md)
- [12. Telemetry, 4-Domain Observability, Compliance Auditing/CMDB, ITSM Operations, Commercial Billing/Ledger, Resource Governance, Cloud Facade & Universal Foundation](./std-loom-observability-library.md)
- [13. Typed Error Model (`LoomError`, `E10700..E10899`) & Recovery Matrix](./std-loom-errors-library.md)
- [14. Unified `$export` Manifest](./std-loom-reference-tables-library.md)
- [15. Ownership, Thread-Safety (`Send`/`Sync`), `$vmem` Tier & Complexity Matrix](./std-loom-reference-tables-library.md)
- [16. Cross-Language Equivalents & Migration Guide](./std-loom-reference-tables-library.md)
- [17. End-to-End Worked Application Blueprints (`$workflow` & `$example`)](./std-loom-blueprints-library.md)
- [18. Testing, Property Oracles, Chaos Harness & Benchmarks (`$test` / `$bench`)](./std-loom-testing-library.md)
