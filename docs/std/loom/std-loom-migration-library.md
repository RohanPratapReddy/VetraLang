# `$std::loom` part 16: Cross-Language Equivalents & Migration Guide

> Part of `$std::loom` (package `std-loom`, root `$std::loom`, errors `E10700..E10899`). Index: [std-loom-library.md](./std-loom-library.md). Normative reference: workers, routines and others spec (115 archetypes, 1,480 requirement pillars).  
> Siblings: [0](./std-loom-architecture-library.md) | [1](./std-loom-execution-library.md) | [2](./std-loom-channels-library.md) | [3](./std-loom-pipelines-library.md) | [4](./std-loom-memory-library.md) | [5](./std-loom-identity-library.md) | [6](./std-loom-networking-library.md) | [7](./std-loom-consensus-library.md) | [8](./std-loom-storage-library.md) | [9](./std-loom-messaging-library.md) | [10](./std-loom-compilers-library.md) | [11](./std-loom-build-deploy-library.md) | [12](./std-loom-observability-library.md) | [13](./std-loom-errors-library.md) | [14](./std-loom-export-library.md) | [15](./std-loom-ownership-library.md) | [16](./std-loom-migration-library.md) | [17](./std-loom-blueprints-library.md) | [18](./std-loom-testing-library.md)

# 16. Cross-Language Equivalents & Migration Guide

| `$std::loom` Abstraction | Rust (`tokio`/`tower`/`raft`) | Go (`stdlib`/`gRPC`/`errgroup`) | Python (`asyncio`/`ray`/`temporal`) | Erlang/OTP | C++ (`Seastar`/`Folly`) |
|---|---|---|---|---|---|
| `LoomWorker` + `LoomSupervisor` | `tokio::task` + custom restart loop | `errgroup.Group` + goroutine restart | `asyncio.TaskGroup` / Actor | `gen_server` + `supervisor` | `seastar::future` + reactor shard |
| `$stmac` (`$struct: $state_*`) | Typestate pattern + `enum` FSM | Explicit state struct + switch | `transitions` / Temporal Workflow | `gen_statem` callbacks | `std::variant` + state visitor |
| `$pl` / `$ppl` + `$latch` | `tokio::sync::mpsc` + `rayon` | Bounded `chan` + fanout goroutines | `asyncio.Queue` + `gather` | Bounded mailbox + `pmap` | `spsc_queue` + fork-join pool |
| `LoomLoadBalancer` + `LoomEdgeIngressXdsGateway` | `tower::balance` + `hyper` | `httputil.ReverseProxy` + EWMA | `aiohttp` / Envoy xDS control plane | `cowboy` + ranch pool | `proxygen` / `folly::Socket` |
| `LoomConsensusMembership` + `Ticket` | `openraft` + fencing epoch | `etcd/raft` + lease revision | `pysyncobj` + fencing token | `ra` library | `NuRaft` |
| `LoomWorkflowSagaEngine` + `LoomWalCacheStore` | `sqlx` outbox + saga worker | River/Temporal Go SDK + WAL | `temporalio` Python SDK | Saga process + Mnesia | Outbox WAL + gRPC worker |
| `LoomAgentMcpSessionHost` + `LoomAllocator` | `rig`/`candle` + slab paged KV | Go gRPC orchestrator + arena | Agentic tool host + PagedAttention | Port NIF -> tensor worker | CUDA/C++ continuous batching |
| `@Loom*Attr` (`$dec`) | Tower `Layer` + proc-macro attribute | gRPC Unary/Stream Interceptor | `@functools.wraps` async decorator | Parse transform / telemetry hook | CRTP / template policy mixin |

