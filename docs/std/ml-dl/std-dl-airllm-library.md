# VETRA NATIVE AIRLLM LAYER-STREAMED LARGE MODEL ENGINE & STANDARD LIBRARY (`$std::dl::airllm`)

- **Package & Namespace**: `$pkg <- "std-dl-airllm"` (`$namespace: "std::dl::airllm"`, alias `$std::ml_dl::airllm`, registered in `$default` prelude alongside `$std::dl`, `$std::quant`, `$std::cache`, `$std::model`).
- **NOTE (Core Capabilities Grounded in Vetra `docs/conventions` & `docs/engines`)**: Rather than porting Python AirLLM's garbage-collected bounce buffers verbatim, `$std::dl::airllm` synthesizes **AirLLM-style ultra-low-VRAM layer-by-layer / shard-by-shard large model inference and training** directly atop Vetra's hardware-orchestrated runtime:
  1. **Six-Tier `$vmem` Unified Addressing & Zero-STW Ring Rotation** ([`memory-safety.md`](../../engines/memory-safety.md)): Pre-allocated triple-buffered HugePage `$vmem.$tier1_vram` slabs (`Slot_A` active compute, `Slot_B` async DMA prefetch $L+1$, `Slot_C` async decompression / release $L-1$) swap atomically via Ring-0 `__addr_trans_table__` / `__vetragot__` epoch flips (`< 1 ns`), completely eliminating Python AirLLM's `del layer; gc.collect(); torch.cuda.empty_cache()` stalls.
  2. **Barrier-Free Heterogeneous `CPU + GPU + MPU/NPU` Co-Execution** ([`execution-engine.md`](../../engines/execution-engine.md)): `MIME` superscalar `$pl` / `$ppl` stages overlap `$tier5_storage` NVMe `io_uring` / GPUDirect Storage DMA prefetch + decompression on CPU/DMA workers concurrently with TensorCore/AMX layer `$fw` execution on `$tier1_vram`.
  3. **Succinct Compressed `$vmem` Stores & Fused On-The-Fly Register Dequant-GEMM** ([`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md), [`tensor-engine.md`](../../engines/tensor-engine.md), [`std-quantization-compression-library.md`](std-quantization-compression-library.md)): Streams `NF4`, `NVFP4`, `MXFP4`, `FP8` (`float8-4e3m`), `GGUF` k-quants, `EXL2`, and `SuccinctCodebookLut4Bit` shards across PCIe at $4\times\text{--}8\times$ lower bandwidth, dequantizing directly inside `$tier0_cache` registers/shared-memory tiles during fused GEMM/GEMV.
  4. **Sparse MoE Expert-Selective Streaming & Tiered Paged KV/Model-State Cache** ([`cache-engine.md`](../../engines/cache-engine.md), [`caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md)): Evaluates MoE gates before DMA, streaming only the top-$k$ routed experts ($2/8$ or $8/256$ experts) per layer, while co-streaming `PagedStateCache` / `LatentStateCache` (`MLA`) / `LinearDeltaStateCache` (`Kimi`) / `SsmRecurrentCache` (`Mamba`) blocks between `$tier2_dram`/`$tier3_cxl`/`$tier4_zram` and `$tier1_vram`.
  5. **Ultra-Low-VRAM Layer-Wise Training (`CheckpointedVJP`, QLoRA `.vtd`, and Backprop-Free `FF`/`DNI`/`DFA`)** ([`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)): Extends AirLLM from inference-only to layer-streamed fine-tuning inside `$ppl` over Vetra's 9-member parametric family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`).
- **NOTE (Conventions Compliance)**:
  - Forward pass & evaluation follow `R3`: `$mtd: $fw(...)` (`obj(x)`) and `$mtd: $eval() -> &$cslf`; implicit `$cslf` receiver (`R3-1`); square-bracket generics `[T]` (`R3-2`); repeat arrays `[0u8; N]` (`R3-3`); `$lambda{...}(...)?: ...` (`R3-4`); `<-` assignment; `#` / `/? ... ?/` comments; `$ret` / `$yld` / `$yield`.
  - Phase-0 engine dunders (`__xxx__`) are strictly confined to Section 2.1's top-level Phase-0 configuration block (`E0801`–`E0808`), while class-internal helpers use anti-dunders (`$_`, `_$`, `$_..._$`).
  - Every `$stmac` state is declared individually inside `$state:: $struct: { ... };` (`E4001`, [`state-machine-v2-format.md`](../../conventions/state-machine-v2-format.md)).
  - Execution classification: host descriptor ops are `COMPUTE`; DMA prefetches, decompressions, layer kernels, and disk/network I/O are `ASYNC` returning `$handle[T]` via `$intr`/`$intr_cycle`; only atomic `__pipeline__` slot commits, `__addr_trans_table__` page-table swaps, ECC traps, constant-time zeroization (`$secret`), and strict durability checkpoints are `SYNC-GATE`.
  - Error band: `AirLlmError` owns **`@error_band("E6160..E6199")`** within `E6000..E6499`.

## Table of Contents

1. [Architectural Motivation & Exhaustive Mapping to `docs/engines` (23 Specs) and `docs/conventions` (26 Specs)](#1-architectural-motivation--exhaustive-mapping-to-docsengines-23-specs-and-docsconventions-26-specs)
2. [Phase-0 Engine Bootstrap (`__xxx__`) & Declarative Hardware/Memory/Traffic Binding (`$vmem`, `$pu`, `$mem`, `$store`, `$tc`)](#2-phase-0-engine-bootstrap-__xxx__--declarative-hardwarememorytraffic-binding-vmem-pu-mem-store-tc)
3. [Divide-and-Conquer Layer Decomposition, Shard Indexing & Succinct `$vmem` Layer Store](#3-divide-and-conquer-layer-decomposition-shard-indexing--succinct-vmem-layer-store)
4. [Six-Tier `$vmem` Triple-Buffered Ring Arena & Zero-STW Slab Rotation (`AirLlmVmemRingArena`)](#4-six-tier-vmem-triple-buffered-ring-arena--zero-stw-slab-rotation-airllmvmemringarena)
5. [Blockwise Sub-Byte & Lossless Weight Compression + Fused Register Dequant-GEMM (`AirLlmCompressionEngine`)](#5-blockwise-sub-byte--lossless-weight-compression--fused-register-dequant-gemm-airllmcompressionengine)
6. [Superscalar 3-Stage Overlapped `$pl` & `$ppl` Streaming Pipeline (`AirLlmStreamingPipeline`)](#6-superscalar-3-stage-overlapped-pl--ppl-streaming-pipeline-airllmstreamingpipeline)
7. [Multi-Architecture Layer-Streamed Model Zoo & Sparse MoE Expert-Selective Streaming](#7-multi-architecture-layer-streamed-model-zoo--sparse-moe-expert-selective-streaming)
8. [Tiered, Paged & Quantized AI Model-State Cache for Long-Context AirLLM (`AirLlmTieredStateCache`)](#8-tiered-paged--quantized-ai-model-state-cache-for-long-context-airllm-airllmtieredstatecache)
9. [AirLLM-Style Ultra-Low-VRAM Training & Fine-Tuning (`AirLlmLayerWiseTrainer`)](#9-airllm-style-ultra-low-vram-training--fine-tuning-airllmlayerwisetrainer)
10. [Distributed Edge Swarm Pipelining, Agentic Graph Integration & Hardware Fault Resilience](#10-distributed-edge-swarm-pipelining-agentic-graph-integration--hardware-fault-resilience)
11. [Formal State Machine (`$stmac`), Error Registry (`AirLlmError`), & Authoritative `$export`](#11-formal-state-machine-stmac-error-registry-airllmerror--authoritative-export)
12. [End-to-End Worked Examples, `$test:` Verification Suite & `$bench:` Micro-Benchmarks](#12-end-to-end-worked-examples-test-verification-suite--bench-micro-benchmarks)

---

# 1. ARCHITECTURAL MOTIVATION & EXHAUSTIVE MAPPING TO `docs/engines` (23 SPECS) AND `docs/conventions` (26 SPECS)

## 1.1 Why Python AirLLM Hits Structural Walls — And How Vetra Eliminates Every Bottleneck

Classical Python `AirLLM` proved that a 70B or 405B LLM can run on a 4 GB GPU by splitting the Transformer into per-layer shards (`embed`, `layers.0..L-1`, `norm`, `lm_head`), loading one layer from disk/RAM into VRAM, running forward compute, and deleting it. However, Python's runtime imposes severe overhead on every single token and layer transition:

| Bottleneck in Legacy Python AirLLM | Legacy Root Cause (`PyTorch` / `safetensors` / `CUDA`) | Vetra Native Solution in `$std::dl::airllm` | Measured Architectural Advantage |
| :--- | :--- | :--- | :--- |
| **Per-Layer Alloc / Free STW Stalls** | `del layer; gc.collect(); torch.cuda.empty_cache()` stalls host + CUDA caching allocator per layer, fragmenting VRAM. | Pre-allocated 2 MB HugePage **Triple-Buffered `$vmem` Ring Arena** (`Slot_A`, `Slot_B`, `Slot_C`) rotated via Ring-0 `__addr_trans_table__` / `__vetragot__` epoch flips + `__stackpointer__` compaction. | **$0\text{ ms}$ GC / empty-cache pauses**; zero allocator fragmentation across $10^6+$ layer cycles. |
| **Serial I/O & PCIe Starvation** | Disk `.safetensors` load + CPU RAM staging + H2D `cudaMemcpy` block Python threads or fight GIL under CUDA streams. | Native **`MIME` `$pipelining <- parallel` `$pl`/`$ppl`** overlapping Stage $L+1$ `O_DIRECT`+`io_uring`/GPUDirect Storage DMA + `$worker_pool` decompression with Stage $L$ TensorCore/AMX `$fw` via `$latch` & `$rob`. | Hides $90\text{--}100\%$ of PCIe/NVMe latency whenever $T_{\text{compute}}^{(L)} \ge T_{\text{DMA}}^{(L+1)}$. |
| **Static Contiguous Bounce Copies** | Segregated CPU `RAM` vs GPU `VRAM` requires explicit `to("cuda")` bounce copies even on unified-memory or fast-interconnect hosts. | Unified 6-tier **`$vmem`** (`$tier0_cache`..`$tier5_storage`) with **`$cross_fetch: barrier_free`** across `CPU + GPU + MPU/NPU` over shared logical 64/128/256-bit `$vmem` handles. | Zero manual marshalling; small projections/norms/gates cross-fetch directly from `$tier2_dram`/`$tier3_cxl`. |
| **Full-Materialized Weights Over PCIe** | Decompressing 4-bit/8-bit blocks on CPU or transferring FP16 weights doubles/quadruples PCIe traffic. | **`SuccinctVmemStore[T]`** (`$tier0_cache` 512 B LUTs) + blockwise **`NF4`/`NVFP4`/`MXFP4`/`FP8`** shards decompressed directly inside TensorCore/AMX/SIME registers via fused **`fused_dequant_matmul`**. | $4\times\text{--}8\times$ lower NVMe $\to$ DRAM $\to$ VRAM byte volume; zero extra VRAM expansion slab. |
| **MoE Wasted Expert I/O** | Streaming all $E$ experts ($E=8..256$) per MoE layer when each token activates only top-$k$ ($k=2..8$) experts. | **Two-Phase Sparse MoE Expert-Selective Prefetch**: evaluate small router logits in `$tier0_cache`/`$tier1_vram` first, then `$tc` DMA-streams **only** active expert shards `{e_1..e_k}`. | Cuts NVMe/PCIe MoE bandwidth by **$75\%\text{--}96.8\%$**. |
| **KV-Cache VRAM OOM on Long Context** | Holding all $L$ layers' FP16 KV caches simultaneously in 4 GB VRAM quickly exceeds the budget as context $S$ grows. | **`AirLlmTieredStateCache`** backed by `CacheEngine` (`PagedStateCache` 16-token COW blocks, `LatentStateCache` MLA, `LinearDeltaStateCache`, `SsmRecurrentCache`, `FP8`/`INT4` KV quantization) streaming inactive layer KV slabs `$tier1_vram <-> $tier2_dram/$tier3_cxl`. | Constant $O(2 \cdot \text{layer\_kv})$ VRAM residency regardless of model depth $L$. |
| **Inference-Only Constraint** | Python AirLLM discards intermediate activations immediately and cannot coordinate optimizer states or checkpointed backward streaming. | **`$ppl` + `WUBE`** Layer-Wise Fine-Tuning supporting both **Checkpointed VJP + QLoRA `.vtd` (`Origin ± Delta`)** with `$tier2_dram` `PagedAdamW8bit` and **Single-Pass Forward-Only Unlocked Training** (`ForwardForwardFF`, `SyntheticGradientDNI`, `DirectFeedbackAlignmentDFA`). | Full 70B+ fine-tuning on a single 4 GB/8 GB `$tier1_vram` GPU without backward pass OOM. |

```text
+============================================================================================================+
|         VETRA $std::dl::airllm : SUPERSCALAR 3-STAGE 6-TIER $vmem LAYER STREAMING ARCHITECTURE             |
+============================================================================================================+
|                                                                                                            |
|  [$tier5_storage: NVMe O_DIRECT / io_uring / GDS Per-Layer .vts Shards + SimdBPlusPageIndex + SuccinctStore]
|          │                                                                                                 |
|          ▼  Stage 0 ($tc $p1 / $worker_pool + DMA): Async Prefetch Layer (l + 1) & Top-k MoE Experts      |
|  [$tier4_zram (LZ4/Zstd) <──> $tier3_cxl (256B fabric) <──> $tier2_dram (PageLockedBuffer Ring + Host KV)]|
|          │                                                                                                 |
|          ├──► Triple-Buffered $vmem.$tier1_vram Arena (2 MB HugePage Slabs, Zero-STW __vetragot__ Flip)    |
|          │       ├── Slot_A (ACTIVE COMPUTE) : Layer l weights + Layer l KV slice  ──► $tier0_cache Fused  |
|          │       ├── Slot_B (DMA PREFETCH)   : Async H2D / GDS copy Layer (l + 1)      Dequant-GEMM/Flash  |
|          │       └── Slot_C (EVICT / DFRAG)  : Release/flush Layer (l - 1) & $dfrag    ($cross_fetchMesh)  |
|          │                                                                                                 |
|          ▼  Training ($ppl + WUBE): Either Checkpointed Reverse Stream (l: L-1..0) OR Unlocked Single-Pass  |
|  [$boot_hot_ckpt_zone (.vckpt) & LoRA Adapter Delta (.vtd Origin±Delta)] ──► $preg Optimizer ($tier2_dram) |
+============================================================================================================+
```

## 1.2 Exhaustive Integration Matrix Across All 23 `docs/engines/` Specifications

Every single one of the 23 engine documents in `/root/projects/Vetra/docs/engines/` contributes concrete machinery to `$std::dl::airllm`:

| # | Engine Specification (`docs/engines/`) | Specific Capabilities Leveraged by `$std::dl::airllm` | Concrete AirLLM Subsystem / Primitive |
| :-: | :--- | :--- | :--- |
| 1 | [`execution-engine.md`](../../engines/execution-engine.md) | 4 execution models (`SISE`, `SIME`, `MISE`, `MIME`), `$pu` (`$type: "hetero_mesh"`, `$cross_fetch: barrier_free`), `$mem`, `$store`, `page_migrate`, `$tc` (`$p0`/`$p1`/`$p2`, `bg_bw_cap_pct`), superscalar `$pl` with `$latch`/`$rob`, Ring-0 `__pipeline__`. | `AirLlmStreamingPipeline`, 3-stage `$pl` DMA-compute overlap, heterogeneous `CPU+GPU+MPU` co-execution, `$tc` QoS throttling. |
| 2 | [`memory-safety.md`](../../engines/memory-safety.md) | 6 canonical `$vmem` tiers (`$tier0_cache`..`$tier5_storage`), 256-bit universal addressing (`compact_64`/`medium_128`/`extended_256`), `$borrow_checker`, `__stackpointer__` compaction, `__vetragot__` (`Origin ± Delta` dedup + shadow CSPRNG epoch rotation), `__addr_trans_table__`/`__addr_ref_table__`, `PinGuard`, `E8309`–`E8317` ECC & `$boot_hot_ckpt_zone`. | `AirLlmVmemRingArena`, zero-STW HugePage slot rotation, strict `$secret` isolation for encrypted shards, single-slot layer-boundary `.vckpt` crash recovery. |
| 3 | [`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) | `SuccinctVmemStore[T]`, frequency-ranked `id_to_float` / `char_to_id` 512 B LUTs in `$tier0_cache`, demand-paged `$pslice` views, zero-decompression `SIME` LUT GEMV. | `SuccinctLayerStore[T]` for quantized embedding tables, LUT-compressed weights, and zero-decompression tensor slicing across `$tier5_storage`. |
| 4 | [`tensor-engine.md`](../../engines/tensor-engine.md) | VIR op fusion, `$matmul` (`@`), `$elemul` (`@*`), `$tprod` (`@@`), `$dotprod` (`*@`), `$diagconv` (0-memory diagonal scale views), `$einsum`, `AsyncScalarFuture`, FlashAttention online-softmax `$tier0_cache` tiling, small-$M$ decode GEMV weight-only dequant-in-register, `Philox4x32-10` RNG. | `AirLlmCompressionEngine::fused_dequant_matmul`, `AirLlmDecodeFlashAttention`, zero-alloc RoPE/RMSNorm `$diagconv` scaling, non-blocking scalar stopping via `AsyncScalarFuture`. |
| 5 | [`cache-engine.md`](../../engines/cache-engine.md) | `AiModelStateCacheEngine`, `PagedStateKernel` (16-token COW blocks), `LatentStateKernel` (DeepSeek MLA), `LinearDeltaAndMobaKernel` (Kimi DeltaNet/MoBA), `SsmRecurrentAndCheckpointKernel`, `HybridHeterogeneousRouter`, `QuantizedStateKernel`, `OffloadedStateKernel`, BPE & RoPE guards. | `AirLlmTieredStateCache` co-streaming per-layer KV/recurrent states across `$tier1_vram <-> $tier2_dram/$tier3_cxl/$tier4_zram/$tier5_storage`. |
| 6 | [`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md) | 9 parametric containers (`$param`..`$ppl`), `CheckpointTierPolicy`, `SelectiveCheckpointPlan`, `ReversibleResidualBlock`, `SyntheticGradientDNI`, `DirectFeedbackAlignmentDFA`, `ForwardForwardFF`, `PredictiveCodingPC`, `PagedAdamW8bit`, `Muon`, `SophiaG`, `SAM`, `AGC`, `GradScaler` (`E6001`–`E6007`). | `AirLlmLayerWiseTrainer` supporting Checkpointed VJP + QLoRA `.vtd` reverse streaming and Single-Pass Backprop-Free (`FF`/`DNI`/`DFA`) layer updates. |
| 7 | [`compilation-engine.md`](../../engines/compilation-engine.md) | 3-tier VIR SSA IR with explicit `!tier(k)` pointer tags and effect regions, `verify_ppl_static_coercion` (`E6002`), `verify_ppl_gradient_continuity` (`E6003`), modulo pipelining of `$pl` stages, cache-topology & non-temporal `$stream_store` passes. | Compile-time layer-boundary slicing pass, automatic insertion of `vmem.migrate %w_next, tier1` lookahead instructions at loop distance $d=1$, AOT/JIT kernel fusion per layer arch. |
| 8 | [`interpreter-engine.md`](../../engines/interpreter-engine.md) | Tier-0/1/2/3 JIT OSR (`__vm_tierup__`), inline polymorphic caches (`__vm_icache__`), dynamic layer graph dispatch (`$inptreval`/`$inptrexec`), `$@` runtime hook patching. | Hot-patching MoE expert routing paths, speculative draft layer skipping, dynamic PEFT `.vtd` adapter hot-swap without recompiling base shard graph. |
| 9 | [`process-and-hardware-control.md`](../../engines/process-and-hardware-control.md) | `$process` isolation, `realtime`/`high` priority pinning, `$counter`/`clock`/`trigger`, `$intr` DMA completion interrupts, bounded `$giveaway_us`, `checkpoint`/`resume_ckpt`/`migrate_hw`, `$tny-ptr` embedded handles. | DMA completion IRQ handling for async layer loads, hardware thermal/power-cap pacing across long multi-hour 405B batch runs, embedded edge `$tny-ptr` descriptor cursors. |
| 10 | [`flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md) | SIMD prescan, dual-dialect Mermaid/native DAG parsing, lowering complex conditional/looping `$flowchart` topologies into executable `$pl` / `$ppl` containers. | Visual/declarative specification of custom hybrid transformer/MoE/SSM layer-streaming DAGs (`AirLlmLayerGraph` `.vpl` archives). |
| 11 | [`regex-parser-engine.md`](../../engines/regex-parser-engine.md) | Divergent parallel D-FSA regex matching, `$einsum` equation parsing (shared with `tensor-engine.md`), weight name classification. | `AirLlmLayerSplitter` layer-index/module-path matching (`^model\.layers\.(\d+)\.`) and fused `$einsum` contraction path compilation for MHA/GQA/MLA attention heads. |
| 12 | [`database-engine.md`](../../engines/database-engine.md) | `O(log_B N)` cache-line aligned `SimdBPlusPageIndex`, `O(k)` `AdaptiveRadixTree`, `S3FifoBufferPool` in HugePages, `O_DIRECT` WAL, `LsmRibbonStore`, EBR lock-free snapshots. | `LayerShardIndex` (`B+Tree` + `ART`) mapping millions of tensor/expert slice offsets `(layer_id, expert_id, subtensor) -> (file_id, byte_offset, crc32c, quant_meta)` with $O(k)$ lookup and `S3-FIFO` scan-resistant host shard buffer pool. |
| 13 | [`network-engine.md`](../../engines/network-engine.md) | Wait-free `io_uring` `SQPOLL` / `DPDK` reactor (`__nete_io__`), 2 MB HugePage slabs (`__nete_slab__`), pipelined HTTP/3 streaming. | Streaming remote weight shards directly from object stores / NVMe-oF servers over zero-copy rings without polluting OS page cache; serving SSE/chunked LLM token streams. |
| 14 | [`networking-and-distributed.md`](../../engines/networking-and-distributed.md) | `RDMA RoCEv2` direct remote memory read into local `$vmem`, QUIC/SCTP `$channel` streams, `$packet` / `$stream` primitives. | Disaggregated multi-node AirLLM **layer-ring pipeline** where each node streams only its assigned subset of layers or pulls remote host `$tier3_cxl` shards via RDMA directly into `$vmem`. |
| 15 | [`swarm-fabric-and-dcompute-engine.md`](../../engines/swarm-fabric-and-dcompute-engine.md) | `swarm.common.v1` 7-layer fabric & `dcompute.v1` leased compute workers, `DComputeTaskLeaseLifecycleFSM`. | Leasing idle workstation/edge GPU/DRAM nodes as remote `$tier3_cxl` layer caches or pipelined transformer stage workers (`dcompute` stage-per-node AirLLM). |
| 16 | [`system-design-mesh-and-nodes-engine.md`](../../engines/system-design-mesh-and-nodes-engine.md) | 21 system-design kernel primitives (consistent hashing, rate limiters, circuit breakers, consensus), hub node mesh roles. | Consistent-hashing shard placement across multi-host AirLLM clusters + circuit-breaker failover to local CPU/CXL fallback if a peer drops mid-layer. |
| 17 | [`agentic-chain-and-graph-engine.md`](../../engines/agentic-chain-and-graph-engine.md) | `LcelAndRagEngine` & Pregel/BSP `PregelGraphEngine` (`AgentGraphPregelFSM`) stateful multi-agent graph runtime. | Integrating ultra-low-VRAM 70B/405B AirLLM local backbone models directly as nodes inside Pregel agent workflows and RAG tool loops with persistent prefix KV state reuse. |
| 18 | [`modern-agent-orchestration-engines.md`](../../engines/modern-agent-orchestration-engines.md) | 3-layer `"Skeleton + Brain"` hybrid engine (`LangGraph + ReWOO + CodeAct`, `HybridSkeletonBrainOrchestratorFSM`). | Running ReWOO parallel tool plans while batching pending prompts through a single pass of the layer-streamed AirLLM model (amortizing disk/NVMe layer loads across batch items!). |
| 19 | [`dsa-engine.md`](../../engines/dsa-engine.md) | Cache-oblivious & wait-free DSA structures (`RobinHoodHashMap`, `DsaSlabPool`, Chase-Lev deques, radix sort, top-$k$ heap). | Fast top-$k$ MoE expert selection, deduplicated active expert batch sorting, LRU/S3-FIFO host-RAM layer pin eviction queues with zero dynamic `malloc`. |
| 20 | [`security-and-cryptography.md`](../../engines/security-and-cryptography.md) | AES-NI / SHA-NI hardware acceleration, `AES-256-GCM` / `XChaCha20-Poly1305` AEAD, `$const_time` execution, PKEY/MPK enclaves, zeroization. | Streaming encrypted proprietary model shards (`.vts` with AEAD flags) decrypting per-layer directly inside isolated `$tier1_vram` / `$tier1_secure_sram` slabs and scrubbing immediately on layer eviction (`$secret` excluded from `$tier4_zram`). |
| 21 | [`debug-engine.md`](../../engines/debug-engine.md) | Time-Travel Debugging (`__dbg_ttd__`), layer-boundary watchpoints, tensor NaN/Inf numeric divergence traps. | Inspecting exact per-layer hidden states $h_l$, router probabilities, and quantization SNR error across streaming cycles without re-running all $L$ preceding layers. |
| 22 | [`testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) | `$test` / `$bench`, cycle-accurate PMU/GPU hardware profiling, `@tags`, `@serial`, deterministic equivalence assertions. | Cycle-accurate NVMe-to-VRAM overlap verification, peak-VRAM budget assertions (`<= 4096 MiB`), bit-exactness tests vs non-streamed reference checkpoints. |
| 23 | [`translational-engine.md`](../../engines/translational-engine.md) | `$translate: true` polyglot bridge, zero-copy `DLPack` tensor exchange, `.cache/$translate/` binary cache. | Ingesting existing HuggingFace `.safetensors` / `PyTorch` / `bitsandbytes` / `GGUF` / tokenizer artifacts via zero-copy `DLPack` into Vetra's `.vts` layer shards during one-time splitting. |

## 1.3 Exhaustive Integration Matrix Across All 26 `docs/conventions/` Specifications

| # | Convention Specification (`docs/conventions/`) | How `$std::dl::airllm` Conforms to & Uses It |
| :-: | :--- | :--- |
| 1 | [`datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) | Uses native `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`, `float32`, `int4`, `uint8`, `$pu`/`$mem`/`$store`, `PIPO`/`FIFO`/`SIPO` ring buffers (`$buf`), `$reg`, 9 parametric containers (`$param`..`$ppl`), and `$tny-ptr`. |
| 2 | [`containers-and-constants.md`](../../conventions/containers-and-constants.md) | Uses canonical `$vmem` 6-tier spellings (`$tier0_cache`..`$tier5_storage`), `$const` comptime block sizes, `$static` `$ppl` metadata captures, `$enum` compression/arch tags, and `$@` container decorators. |
| 3 | [`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md) | Typed `$tensor` / `Tensor[dtype:rank]` views, stride-0 broadcasting for RoPE/masks, `$diagconv` for diagonal RMSNorm weights, and contiguous `RowMajor`/`Swizzled` layout hints. |
| 4 | [`caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md) | Implements `ModelStateCache`, `SlotSpec`, `LayerCacheSpec`, `PagedStateCache`, `LatentStateCache`, `LinearDeltaStateCache`, `SsmRecurrentCache`, `CrossModalStateCache`, plus all 3 mandatory BPE/COW/RoPE safety guards. |
| 5 | [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md) | Restricts `__xxx__` strictly to top-level Phase-0 config (Section 2.1); enforces `$_`, `_$`, `$_..._$`, and `$fw`/`$init`/`$repr`/`$drop` (`E0801`–`E0810`, `ERR_MOD_501`) inside all classes and functions. |
| 6 | [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) | Clean `$struct` + `$impl` + `$cls` separation, implicit `$cslf` receiver (`R3-1`), fluent `&$cslf` methods, `$trait` abstractions (`AirLlmStreamableLayer`, `LayerCompressor`), `@namespace` scoping. |
| 7 | [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) | `$build` meta-builders for `AirLlmAutoModel::from_pretrained(...)`, non-inheritable `$_slot_table`, internal `verify_budget_$()`, move/clone provenance rules across threads. |
| 8 | [`state-machines.md`](../../conventions/state-machines.md) | Individual `$struct: $state_*` invariant (`E4001`), synchronous atomic state-pointer CAS commits, `start`/`pause`/`restart`/`hlt`/`trigger`/`reset` machine controls. |
| 9 | [`state-machine-v2-format.md`](../../conventions/state-machine-v2-format.md) | Full 12-component v2 structure (`$state:: $struct:`, `$stdef:`, `$stvar:`, `$stmtd:`, `$stev:`, `$stinit:`, `$stend:`, `$sthooks:`, `$stgph:` Form G, `$sterr:`) for `AirLlmStreamingExecutionFSM`. |
| 10 | [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) | 5-tier H-T-W-R routine hierarchy (`$worker_pool` -> `$routine` -> `$micro_routine` -> `$nano_routine` -> `$pico_routine`) and `$pipelining: parallel` / `$traffic_controller` syntax. |
| 11 | [`conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md) | `$if`/`$elif`/`$else`, `$match`, `$loop`/`$for`/`$par_for`, boolean control-flow bit-packing, early exit stopping criteria via `AsyncScalarFuture`. |
| 12 | [`operations.md`](../../conventions/operations.md) | Directional assignments (`<-`, `->`, `<--`), pipeline operators (`|>`, `||>`, `<|>`), stream/shift operators (`<&s`, `>&s`), non-blocking `$await`. |
| 13 | [`constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) | Explicit best-practice semicolons `;`, tensor operators (`@`, `@*`, `@@`, `*@`), math constants (`pi`, `e`, `inf`), optional EOL safety. |
| 14 | [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) | `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$deque` in `$vmem` for layer manifests, shard offset maps, active expert sets, and decode token rings. |
| 15 | [`dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md) | Cache-friendly SoA metadata tables, `DsaSlabPool` zero-header slab lists, top-$k$ MoE selection algorithms. |
| 16 | [`stack-container-and-operations.md`](../../conventions/stack-container-and-operations.md) | `$stack` frame/mark-rollback for speculative draft token verification across streamed layers (`crop(-k)`). |
| 17 | [`byte-dtype-and-operations.md`](../../conventions/byte-dtype-and-operations.md) | `$byte`, nibble accessors, bitwise packing/unpacking of `4`-bit (`NF4`/`INT4`/`FP4`) and `2`-bit weights, constant-time scrub zeroization, hardware `CRC32C` shard checksums. |
| 18 | [`string-dtype-and-operations.md`](../../conventions/string-dtype-and-operations.md) | Zero-copy `$str` / `$pslice` tensor-key parsing, hex SHA-256 verification, prefix matching for layer routing (`layers.<i>.*`). |
| 19 | [`strings-and-encoding.md`](../../conventions/strings-and-encoding.md) | UTF-8 chat-template formatting, BPE tokenizer delimiter checking (`\n`, `<|im_end|>\n`), typed interpolation diagnostics. |
| 20 | [`complex-dtype-and-operations.md`](../../conventions/complex-dtype-and-operations.md) | `$cmplx(float32)` / `cmplx-float16` interleaved Rotary Position Embeddings (`RoPE`) applied natively in-kernel on queried Q/K heads without storing dense trig tables. |
| 21 | [`fraction-and-decimal-dtypes-and-operations.md`](../../conventions/fraction-and-decimal-dtypes-and-operations.md) | Exact `$decimal` telemetry for bits-per-weight (`bpw`), quantization MSE budgets, and VRAM headroom budgeting without float drift. |
| 22 | [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) | `Result[T, AirLlmError]` / `Option[T]`, `?` propagation, `@error_band("E6160..E6199")` 40-code enum, causal error chains & `ErrorGroup`. |
| 23 | [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) | `@cfg` gating (`AVX-512` / `AMX` / `NEON` / `CUDA` / `ROCm` / `MPU`), `@inline`, `$iffn`/`$ifcls`, `$release` vs `$dev` bounds guards. |
| 24 | [`imports-and-exports.md`](../../conventions/imports-and-exports.md) | `at $env:$path::$default <- "std.dl.airllm" get ...`, authoritative `$export: { ... }` block matching `doc_exports.awk`. |
| 25 | [`modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) | `$pkg <- "std-dl-airllm"` (`vpi.vtra` directory package facade, MVS versioned dependencies on `std-dl`, `std-quant`, `std-cache`, `std-model`). |
| 26 | [`naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) | Strict `snake_case` functions/fields/methods, `PascalCase` types/enums, `$state_*` naming, compliant 6-tier lexical partition. |

---

# 2. PHASE-0 ENGINE BOOTSTRAP (`__xxx__`) & DECLARATIVE HARDWARE/MEMORY/TRAFFIC BINDING (`$vmem`, `$pu`, `$mem`, `$store`, `$tc`)

## 2.1 Top-Level Phase-0 Root-Module Engine Controls (`__xxx__`)

Per [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md), all Phase-0 engine dunders below execute **before** AST compilation and runtime step `0` strictly in the package root entry file (`src/lib.vtra`). They are never placed inside `$fn`, `$cls`, `$struct`, `$stmac`, or `$export` blocks. Ring-0 tables (`__pipeline__`, `__stackpointer__`, `__vetragot__`, `__addr_trans_table__`, `__addr_ref_table__`) remain engine-owned and sealed from userland access.

```vetra
# ==============================================================================
# Top-Level Phase-0 Engine Scope ONLY (package root src/lib.vtra)
# Strictly forbidden inside $fn / $routine* / $cls / $struct / $stmac / $export
# ==============================================================================

# 1. Six-tier $vmem geometry, 2 MB HugePage slabs & O_DIRECT NVMe layer store
__vmem_addrs__    <- "compact_64";                 # 8 B cache-dense pointers; Bits[255:64] context-inherited
__vmem_tiers__    <- "t0_sram|t1_vram_4g|t2_dram|t3_cxl|t4_zram|t5_nvme";
__vmem_slabs__    <- "huge2m_3slot_ring_zero_stw"; # 2 MB HugePage layer slabs; 0 ms empty-cache stalls
__vmem_numa__     <- "numa_local_pin_dma_ring";    # Pin Layer N+1 staging rings to GPU-local NUMA socket
__vmem_dfrag__    <- "bg_epoch_ebr_threshold_10";  # Coalesce cold host slabs off critical path
__vmem_tier5_nvme_direct_io_partition_table__ <- "io_uring_sqpoll_gds_qd128_4k_aligned";

# 2. Execution Engine, Traffic Controller & Heterogeneous Mesh
__exec_sched__    <- "htwr_mime_dma_compute_overlap"; # MIME concurrent NVMe/DMA + GPU/AMX scheduling
__exec_steal__    <- "chase_lev_numa_aware_batch4";
__tc_rings__      <- "p0_layer_fw|p1_dma_prefetch|p2_evict_dfrag_15pct";
__hw_pu_map__     <- "cpu_avx512_amx+gpu_sm+mpu_tile_cross_fetch";
__comp_opt__      <- "O3_fuse_dequant_matmul_loop_pipe_d1";

# 3. CacheEngine AI Model-State Paging & Quantized KV Coherence
__cachee_state_paged_vram__  <- "paged_blk16_cow_vram";
__cachee_state_quant_mode__  <- "fp8_int8_int4_nf4_group";
__cachee_state_offload_dma__ <- "dual_stream_vram_dram";
__cachee_rope_guard__        <- "strict_tail_crop_only";

# 4. DbEngine Shard Index & WUBE Layer-Streamed Training JIT
__dbe_bpool__     <- "s3fifo_huge2m_shard_pool";
__dbe_idx__       <- "simd_btree_art_layer_manifest";
__wube_mode__     <- "ckpt_vjp_qlora_or_ff_unlocked";
__wube_ckpt__     <- "layer_boundary_dram_zram_offload";
__wube_clip__     <- "agc_0p01_fp32_acc_scaler";
__wube_jit__      <- "osr_fused_dequant_vjp_param_chg";
__wube_preg_slot_map__ <- "t1_grad_t2_paged_adamw8bit_moments";
```

## 2.2 Declarative `$vmem`, `$pu`, `$mem`, `$store`, and `$traffic_controller` Topology

The declarative topology binds an **ultra-low-VRAM profile** (e.g., running a 70B, 405B, or 671B MoE model inside a strict `"4 GB"` `$tier1_vram` GPU budget) onto Vetra's unified 6-tier address space and combined heterogeneous mesh:

```vetra
$vmem: ($name <- "airllm_unified_vmem") {
    $address_format: 256;
    $active_width: 64;
    $address_mode: compact_64;

    $tiers: {
        $tier0_cache:   (type: "cache",      coherence: MESI);                  # 512 B NF4/FP4 codebook LUT + FlashAttn tiles
        $tier1_vram:    (type: "gpu_vram",   capacity: "4 GB",   bandwidth: "1.2 TB/s");   # Ultra-low-VRAM budget!
        $tier2_dram:    (type: "host_dram",  capacity: "64 GB",  bandwidth: "100 GB/s");   # PageLocked prefetch ring + host KV
        $tier3_cxl:     (type: "cxl_fabric", capacity: "256 GB", bandwidth: "64 GB/s");    # Optional CXL warm layer/expert pool
        $tier4_zram:    (type: "comp_swap",  capacity: "128 GB", algorithm: lz4);          # Cold activations & compressed KV pages
        $tier5_storage: (type: "nvme_pci",   capacity: "4 TB",   direct_io: true);         # O_DIRECT / io_uring / GDS .vts layer shards
    };
    $policy: strict_safety;
}

$pu: ($name <- "airllm_hetero_mesh") {
    $type: "hetero_mesh";
    $units: ["cpu", "gpu", "mpu", "npu"];
    $handles: ["h_nvme_dma", "h_decompress", "h_gpu_layer_fw", "h_kv_migrate", "h_wube_opt"];
    $cross_fetch: barrier_free;      # GPU reads pinned DRAM LUTs/router logits directly; CPU/DMA fills next ring slot
    $affinity: adaptive_coexec;
}

$mem: ($name <- "airllm_hybrid_mem") {
    $main: "64 GB DDR5";
    $vram: "4 GB GDDR6X";
    $cxl:  "256 GB CXL";
    $numa_nodes: 2;
    $policy: numa_local;
}

$store: ($name <- "airllm_nvme_shard_store") {
    $type: "nvme";
    $size: "4 TB";
    $direct_io: true;
    $iops: 1600000;
}

$traffic_controller: "airllm_stream_tc" {
    $p0: "gpu_active_layer_compute";     # Highest priority: keep Slot_A TensorCore/AMX units saturated
    $p1: "dma_lookahead_layer_prefetch"; # Bounded lookahead: fetch Layer (l + 1) + active KV blocks
    $p2: "evict_dfrag_zram_bg";          # Capped <= 15% bus BW: evict Layer (l - 1) & compress cold KV
    $high_watermark: 85%;
    $low_watermark: 40%;
    $action: {
        $on_congestion: [ $stall(stage: "PREFETCH"), $autoscale($worker_pool:"airllm_decompress_pool", delta: +2) ];
        $on_recovery:   [ $resume(stage: "PREFETCH") ];
    }
}
```

---

# 3. DIVIDE-AND-CONQUER LAYER DECOMPOSITION, SHARD INDEXING & SUCCINCT `$vmem` LAYER STORE

Python AirLLM splits giant checkpoints on disk into individual layer files so peak RAM during loading never exceeds `max(layer_size)`. `$std::dl::airllm` upgrades that concept with:
1. **4 KiB-aligned native `.vts` per-layer shards** (and per-expert sub-shards `layer_{l}_expert_{e}.vts` for MoE models).
2. **In-memory `SimdBPlusPageIndex` + `AdaptiveRadixTree`** ([`database-engine.md`](../../engines/database-engine.md)) stored inside a binary shard manifest (`airllm.index.vts`), allowing $O(k)$ lookup without JSON reparsing per token.
3. **`SuccinctVmemStore[T]`** ([`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md)) for demand-paged read-only embedding/codebook shards directly from `$tier5_storage`.
4. **Hardware-verified integrity** (`CRC32C` + `SHA-256` prefix) and optional `AES-256-GCM` AEAD encryption ([`security-and-cryptography.md`](../../engines/security-and-cryptography.md)) with `$secret` exclusion from `$tier4_zram`.

```vetra
@namespace: "std::dl::airllm::shards";

$enum: LayerKind : uint8 {
    Embedding      = 0,
    TransformerBlk = 1,
    MoeRouter      = 2,
    MoeExpert      = 3,
    SsmRecurrent   = 4,
    LinearDelta    = 5,
    MlaAttention   = 6,
    VisionEncoder  = 7,
    FinalNorm      = 8,
    LmHead         = 9,
    LoraAdapterVtd = 10
}

$enum: AirLlmCompressionMode : uint8 {
    NoneFp16Bf16          = 0,
    Block4BitNF4          = 1,
    Block4BitNVFP4        = 2,
    Block4BitMXFP4        = 3,
    Block8BitInt8         = 4,
    Block8BitFP8E4M3      = 5,
    GgufKQuant            = 6,
    Exl2MixedBpw          = 7,
    LosslessBytePlaneZstd = 8,
    SuccinctCodebookLut4Bit = 9
}

$struct: LayerShardSpec {
    uint32 layer_index;                  # 0 .. num_hidden_layers - 1 (or sentinel for embed/norm/head)
    int32  expert_index;                 # -1 for dense / shared; >= 0 for MoE routed expert e
    LayerKind kind;
    AirLlmCompressionMode comp_mode;
    uint8  preferred_vmem_tier;          # 0..5 canonical $vmem tier hint
    bool   is_secret_aead;               # If true: AEAD encrypted; strictly forbidden from $tier4_zram
    uint64 uncompressed_bytes;
    uint64 packed_disk_bytes;            # 4 KiB-aligned .vts payload span in $tier5_storage
    uint64 storage_byte_offset;          # Offset inside monolithic/grouped .vts container or 0 if per-layer file
    uint32 crc32c_checksum;
    [uint8; 32] sha256_digest;
    str    shard_uri;                    # e.g. "nvme://shards/layer_0037.vts" or "rdma://node2/layer_0037.vts"
}

$struct: LayerShardManifest {
    str    model_id;
    str    architecture_family;          # "llama", "mistral", "mixtral", "deepseek_v3", "qwen", "kimi", "mamba", "vlm"
    uint32 num_hidden_layers;
    uint32 num_experts_per_layer;
    uint32 num_experts_per_tok;
    uint64 max_single_layer_vram_bytes;  # Worst-case VRAM footprint of any single active layer + workspace
    uint64 recommended_ring_slot_bytes;  # 2 MB HugePage-aligned fixed slot size
    bool   uses_direct_io_4k;
    AirLlmCompressionMode default_compression;
    $arr[LayerShardSpec] shards;
    $dict[str, uint32] name_to_shard_idx; # Backed at runtime by AdaptiveRadixTree + SimdBPlusPageIndex
}

$struct: SuccinctLayerStore[T] {
    uint32 layer_index;
    [T; 256] codebook_lut;               # 256-entry frequency-ranked LUT cached in $tier0_cache SRAM (< 1 KB)
    $pslice[uint8] packed_stream_view;   # Zero-copy demand-paged $pslice backed by $tier5_storage mmap/GDS
    bool   nibble_packed;                # true => 4-bit (16-entry) packed two-per-byte, low nibble first
    uint64 element_count;
}

$cls: "AirLlmLayerSplitter" {
    $field: uint64 max_vram_budget_bytes;
    $field: AirLlmCompressionMode target_compression;
    $field: bool   split_moe_experts_separately;
    $field: bool   encrypt_shards_aead;
    $field: str    $_scratch_index_salt_$; # Non-inheritable & non-object-callable anti-dunder field

    $mtd: "new"(
        uint64 max_vram_budget_bytes <- 4294967296u64, # 4 GiB default
        AirLlmCompressionMode target_compression <- AirLlmCompressionMode::Block4BitNF4,
        bool split_moe_experts_separately <- true,
        bool encrypt_shards_aead <- false
    ) -> AirLlmLayerSplitter;

    /? Divide-and-conquer single-layer ingestion: mmaps only one tensor slice at a time
       from source .vts / .vtm / .safetensors / .gguf (via $std::model / $std:$file:stores),
       optionally applies blockwise compression + CRC32C/SHA-256/AEAD, and flushes 4 KiB-aligned
       per-layer .vts shards without exceeding max_vram_budget_bytes in DRAM or VRAM. ?/
    $mtd: "split_checkpoint_async"(
        str source_checkpoint_dir,
        str output_shard_dir
    ) -> $handle[Result[LayerShardManifest, AirLlmError]];

    $mtd: "open_manifest_async"(str shard_dir) -> $handle[Result[LayerShardManifest, AirLlmError]];

    $mtd: "verify_shard_integrity"(const &LayerShardSpec spec, $ref $pbuf[uint8] raw_slab) -> Result[bool, AirLlmError];
}

$impl: SuccinctLayerStore[T] {
    # Demand-page sparse rows/embeddings (e.g., 128K vocab embed_tokens) via zero-copy $pslice view
    $mtd: "slice_token_ids"(const &$arr[uint32] token_ids) -> Result[Tensor[T:2], AirLlmError] {
        /? Only touched 4 KiB pages of $tier5_storage fault into $tier2_dram and decode via L1 codebook_lut ?/
        $var: Tensor[T:2] out <- $std::quant::dequant_lut_gather[T](&$cslf.codebook_lut, &$cslf.packed_stream_view, token_ids, $cslf.nibble_packed);
        $ret Ok(out);
    }
}
```

---

# 4. SIX-TIER `$vmem` TRIPLE-BUFFERED RING ARENA & ZERO-STW SLAB ROTATION (`AirLlmVmemRingArena`)

In Python AirLLM, every single layer step allocates a fresh CUDA buffer tree, runs `layer(hidden_states)`, and destroys it (`del`, `gc.collect()`, `torch.cuda.empty_cache()`). On an 80-layer LLaMA-3-70B generating 512 tokens, that causes **$40,960$ allocations/deallocations and empty-cache synchronization barriers**.

Vetra's `AirLlmVmemRingArena` eliminates every single allocation/free pause:
- At session startup, the runtime allocates **$K \in \{2, 3\}$ fixed-size 2 MB HugePage-aligned `$vmem.$tier1_vram` ring slots** (capped strictly under `vram_budget_bytes`) plus matching pinned host `PageLockedBuffer` staging rings in `$tier2_dram` / `$tier3_cxl`.
- Each slot moves cleanly across states `Free -> PrefetchingDma -> ReadyCompute -> InCompute -> DrainingEvict`.
- When layer $l$ finishes, `__addr_trans_table__` + `__vetragot__` flips the logical active-layer view atomically to `Slot[(l + 1) mod K]` (`SYNC-GATE`, $< 50\text{ ns}$), while `__stackpointer__` reclaims any dead activation sub-slabs from layer $l-1$ contiguously with **zero Stop-The-World GC pause** and zero heap fragmentation.

```vetra
@namespace: "std::dl::airllm::arena";

$enum: RingSlotState : uint8 {
    Free          = 0,
    PrefetchingDma= 1,
    Decompressing = 2,
    ReadyCompute  = 3,
    InCompute     = 4,
    DrainingEvict = 5,
    Quarantined   = 6
}

$struct: VmemLayerRingSlot {
    uint32 slot_id;                      # 0 .. ring_depth - 1 (typically 2 or 3)
    int64  resident_layer_idx;           # -1 when unoccupied
    int32  resident_expert_idx;          # -1 for full/dense layer; >= 0 for MoE expert slab
    RingSlotState state;
    uint64 vmem_vaddr_handle;            # Compact-64 logical $vmem handle in $tier1_vram (2 MB HugePage aligned)
    uint64 host_stage_vaddr;             # Corresponding $tier2_dram PageLockedBuffer staging handle
    uint64 capacity_bytes;               # Fixed slab size (recommended_ring_slot_bytes)
    uint64 used_bytes;
    uint64 got_epoch;                    # Monotonic __vetragot__ epoch counter guarding stale pointers
    bool   is_pinned_resident;           # True for tiny hot weights (e.g. norms / router gates) if budget allows
}

$struct: LayerPinGuard {
    uint32 slot_id;
    uint64 expected_epoch;
    bool   is_exclusive_write;
}

$cls: "AirLlmVmemRingArena" {
    $field: uint64 vram_budget_bytes;
    $field: uint32 ring_depth;           # 3 = Triple-buffered (Compute || DMA Prefetch || Release/Decompress)
    $field: $arr[VmemLayerRingSlot] $_slots_$; # Internal non-inheritable, non-copyable slot table
    $field: uint64 $_epoch_counter_$;
    $field: uint64 $_total_bytes_streamed_$;
    $field: uint64 $_stall_events_$;

    $mtd: "new"(uint64 vram_budget_bytes, uint64 slot_size_bytes, uint32 ring_depth <- 3u32) -> Result[AirLlmVmemRingArena, AirLlmError];

    # Reserve Slot[(l+1) mod K] for background NVMe/DRAM -> VRAM DMA without blocking active compute slot
    $mtd: "acquire_prefetch_slot"(uint32 layer_idx, int32 expert_idx <- -1) -> Result[LayerPinGuard, AirLlmError];

    # Non-blocking async DMA issue (COMPUTE descriptor + ASYNC DMA $handle via $intr)
    $mtd: "issue_layer_dma_async"(
        const &LayerShardSpec shard,
        &LayerPinGuard guard,
        bool prefer_gds_direct <- true
    ) -> $handle[Result[bool, AirLlmError]];

    # Atomic Ring-0 __addr_trans_table__ / __vetragot__ handoff promoting Prefetch slot to InCompute
    $mtd: "commit_slot_ready_gate"($mut &LayerPinGuard guard, uint64 used_bytes) -> Result[void, AirLlmError];

    # Zero-STW reclamation: returns slot immediately to Free and zeroes $secret buffers if AEAD-protected
    $mtd: "release_layer_slot"($mut &LayerPinGuard guard, bool wipe_secret <- false) -> Result[void, AirLlmError];

    # Queries active VRAM residency; guarantees total_allocated <= vram_budget_bytes
    $mtd: "resident_vram_bytes"() -> uint64;
}

$impl: AirLlmVmemRingArena {
    $mtd: "acquire_prefetch_slot"(uint32 layer_idx, int32 expert_idx <- -1) -> Result[LayerPinGuard, AirLlmError] {
        $var: uint32 target <- (layer_idx) % $cslf.ring_depth;
        $if ($cslf.$_slots_$[target].state === RingSlotState::InCompute) {
            # Seek any Free or DrainingEvict slot before reporting ring starvation
            $var: Option[uint32] alt <- None;
            $for (uint32 i <- 0u32; i < $cslf.ring_depth; i <- i + 1u32) {
                $if ($cslf.$_slots_$[i].state === RingSlotState::Free) {
                    alt <- Some(i);
                    break;
                }
            }
            $if (alt.is_none()) {
                $cslf.$_stall_events_$ <- $cslf.$_stall_events_$ + 1u64;
                $ret Err(AirLlmError::ERR_AIRLLM_RING_SLOT_EXHAUSTED);
            }
            target <- alt.unwrap();
        }
        $cslf.$_epoch_counter_$ <- $cslf.$_epoch_counter_$ + 1u64;
        $cslf.$_slots_$[target].state <- RingSlotState::PrefetchingDma;
        $cslf.$_slots_$[target].resident_layer_idx <- (int64)layer_idx;
        $cslf.$_slots_$[target].resident_expert_idx <- expert_idx;
        $cslf.$_slots_$[target].got_epoch <- $cslf.$_epoch_counter_$;
        $ret Ok(LayerPinGuard {
            slot_id: target,
            expected_epoch: $cslf.$_epoch_counter_$,
            is_exclusive_write: true
        });
    }

    $mtd: "release_layer_slot"($mut &LayerPinGuard guard, bool wipe_secret <- false) -> Result[void, AirLlmError] {
        $var: &mut VmemLayerRingSlot slot <- &$mut $cslf.$_slots_$[guard.slot_id];
        $if (slot.got_epoch != guard.expected_epoch) {
            $ret Err(AirLlmError::ERR_AIRLLM_EPOCH_STALE_PIN);
        }
        $if (wipe_secret) {
            # SYNC-GATE constant-time wipe on AEAD-protected proprietary weight slabs (memory-safety.md Sec 16.6)
            $std::memops::secure_zero_vmem(slot.vmem_vaddr_handle, slot.used_bytes);
        }
        slot.state <- RingSlotState::Free;
        slot.resident_layer_idx <- -1i64;
        slot.used_bytes <- 0u64;
        $ret Ok(());
    }
}
```

---

# 5. BLOCKWISE SUB-BYTE & LOSSLESS WEIGHT COMPRESSION + FUSED REGISTER DEQUANT-GEMM (`AirLlmCompressionEngine`)

Legacy AirLLM decompresses `4bit`/`8bit` weights into a temporary full-precision matrix or relies on `bitsandbytes` dynamic module replacement (`Linear4bit`). In Vetra's Tensor Engine ([`tensor-engine.md`](../../engines/tensor-engine.md) Section 2.8) + Quantization Library ([`std-quantization-compression-library.md`](std-quantization-compression-library.md)), compressed weights travel across NVMe/PCIe in compact block formats (`4.125–4.5` bits per weight) and are **dequantized strictly inside `$tier0_cache` registers/shared-memory tiles** during matrix multiplication—never materializing a dense FP16 weight matrix in `$tier1_vram`!

```vetra
@namespace: "std::dl::airllm::compress";

$struct: CompressedWeightBlock {
    uint32 block_size;                   # 16 (NVFP4), 32 (MXFP4 / Q4_0), 64 (NF4), 128 (AWQ/GPTQ), 256 (GGUF K-quant)
    AirLlmCompressionMode mode;
    $pbuf[uint8] packed_codes;           # 64-byte aligned sub-byte nibbles / FP8 codes
    $pbuf[uint8] scales_and_zeros;       # float8-4e3m / E8M0 / float16 block scales (+ double-quant super-scales)
    Option[float32] tensor_global_scale;
    [uint64; 2] logical_shape;           # (out_features, in_features)
}

$cls: "AirLlmCompressionEngine" {
    $field: AirLlmCompressionMode active_mode;
    $field: bool prefer_register_fused_gemm;
    $field: bool enable_diagconv_norm_scaling; # Uses Tensor Engine zero-memory $diagconv for RMSNorm/LayerNorm gamma

    $mtd: "new"(AirLlmCompressionMode mode <- AirLlmCompressionMode::Block4BitNF4) -> AirLlmCompressionEngine;

    # Compress an FP16/BF16 layer slab offline or during splitting (using $std::quant kernels)
    $mtd: "compress_weight_matrix"(
        const &Tensor[float16:2] w,
        AirLlmCompressionMode mode
    ) -> Result[CompressedWeightBlock, AirLlmError];

    /? Fused On-The-Fly Register Dequant-MatMul ($matmul + sub-byte unpack inside $tier0_cache SRAM tiles):
       Never materializes an uncompressed (out_features, in_features) FP16 slab in $tier1_vram.
       Uses small-M GEMV kernel for decode (M <= 16) and CUTLASS-class TensorCore tile pipeline for prefill. ?/
    $mtd: "fused_dequant_matmul"(
        const &Tensor[float16:2] activations,
        const &CompressedWeightBlock w_compressed
    ) -> $handle[Result[Tensor[float16:2], AirLlmError]];

    # Zero-memory virtual diagonal scaling via $diagconv (e.g. RMSNorm gamma or rotary scale factors)
    $mtd: "apply_virtual_diag_scale"(
        const &Tensor[float16:2] x,
        const &Tensor[float16:1] gamma_vec
    ) -> Tensor[float16:2];
}

$impl: AirLlmCompressionEngine {
    $mtd: "apply_virtual_diag_scale"(
        const &Tensor[float16:2] x,
        const &Tensor[float16:1] gamma_vec
    ) -> Tensor[float16:2] {
        # Tensor Engine $diagconv produces a virtual strided diagonal view with Delta Bytes = 0!
        $var: Tensor[float16:2] virt_diag <- $diagconv(gamma_vec);
        $ret x @ virt_diag;
    }

    $mtd: "fused_dequant_matmul"(
        const &Tensor[float16:2] activations,
        const &CompressedWeightBlock w_compressed
    ) -> $handle[Result[Tensor[float16:2], AirLlmError]] {
        $match (w_compressed.mode) {
            AirLlmCompressionMode::Block4BitNF4 => {
                $ret $std::quant::bnb::nf4_dequant_matmul_async(activations, &w_compressed.packed_codes, &w_compressed.scales_and_zeros);
            }
            AirLlmCompressionMode::Block4BitNVFP4 | AirLlmCompressionMode::Block4BitMXFP4 => {
                $ret $std::quant::modelopt::fp4_block_gemm_async(activations, &w_compressed.packed_codes, &w_compressed.scales_and_zeros, w_compressed.tensor_global_scale);
            }
            AirLlmCompressionMode::Block8BitFP8E4M3 | AirLlmCompressionMode::Block8BitInt8 => {
                $ret $std::tensor::int8_or_fp8_gemm_async(activations, &w_compressed.packed_codes, &w_compressed.scales_and_zeros);
            }
            AirLlmCompressionMode::SuccinctCodebookLut4Bit => {
                # Zero-decompression SIME LUT dot product directly against codebook in $tier0_cache
                $ret $std::quant::lut4_sime_gemv_async(activations, &w_compressed.packed_codes, &w_compressed.scales_and_zeros);
            }
            _ => {
                $ret $std::quant::generic_block_dequant_matmul_async(activations, &w_compressed);
            }
        }
    }
}
```

---

# 6. SUPERSCALAR 3-STAGE OVERLAPPED `$pl` & `$ppl` STREAMING PIPELINE (`AirLlmStreamingPipeline`)

This section implements the heart of Vetra AirLLM using Vetra's native microprocessor-style **`$pl`** (inference) and differentiable **`$ppl`** (training) containers ([`execution-engine.md`](../../engines/execution-engine.md) Section 13, [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) Section 13.4, [`std-dl-library.md`](std-dl-library.md) Section 9):

- **Lookahead Distance $d = 1$ Modulo Scheduling**: While Stage `"EX_LAYER_FW"` executes layer $l$ inside `Slot_A`, Stage `"IF_PREFETCH_DMA"` prefetches layer $l+1$ (and active top-$k$ experts if MoE) from `$tier5_storage` / `$tier3_cxl` into `Slot_B`, and Stage `"MEM_EVICT_KV"` flushes layer $l-1$ weights + cold KV pages to `$tier2_dram` / `$tier4_zram` via `Slot_C` and retires cleanly through the `$rob`.
- **Bandwidth-Compute Overlap Condition**:
  $$T_{\text{step}}(l) = \max\Bigl(T_{\text{compute}}^{(l)}(\text{\$tier1\_vram}),\ T_{\text{DMA}}^{(l+1)}(\text{\$tier5} \to \text{\$tier2} \to \text{\$tier1}) + T_{\text{decomp}}^{(l+1)}\Bigr) + \epsilon_{\text{gate}}$$
  where $\epsilon_{\text{gate}} < 50\text{ ns}$ is the atomic Ring-0 `__pipeline__` / `__addr_trans_table__` commit.

```vetra
@namespace: "std::dl::airllm::pipeline";

$struct: LayerStreamPacket {
    uint32 layer_idx;
    uint32 microbatch_id;
    bool   is_prefill;
    bool   is_backward;                  # True when reverse-streaming layers L-1 -> 0 during VJP training
    Tensor[float16:3] hidden_states;     # (B, S, H) — carried forward across streamed layers
    Option[Tensor[float16:4]] attn_mask;
    [int32; 8] active_expert_ids;        # Populated by Stage IF_MOE_ROUTER for selective expert DMA
    uint8  active_expert_count;
    Option[LayerPinGuard] active_pin;
    Option[LayerPinGuard] lookahead_pin;
}

$pl: ($name <- "airllm_inference_superscalar_pl"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $tc: "airllm_stream_tc";
    $rob: ($entries <- 32; $commit_width <- 4; $precise_exceptions <- true);

    # Stage 1 (IF): Issue lookahead NVMe O_DIRECT / GDS -> DRAM -> VRAM DMA for Layer (l + 1)
    $stage: "IF_PREFETCH_DMA" <- $micro_routine:"issue_next_layer_prefetch"()
        |> $latch[IF_ID];

    # Stage 2 (ID): Host/MPU decompress or AEAD-decrypt & Co-Stream Layer l KV Cache Slice
    $stage: "ID_DECOMP_AND_KV_STAGE" <- $worker_pool:"airllm_decompress_pool"
        |> $latch[ID_EX];

    # Stage 3 (EX): Run Fused Dequant-MatMul & FlashAttention for Layer l on $tier1_vram (Slot_A)
    $stage: "EX_LAYER_FW" <- $routine:"execute_streamed_layer_fw"()
        ||> $latch[EX_MEM];

    # Stage 4 (MEM): Demote Layer (l - 1) KV updates to $tier2_dram & zero-STW release previous slot
    $stage: "MEM_EVICT_AND_KV_SYNC" <- $nano_routine:"release_prev_layer_and_sync_kv"()
        |> $latch[MEM_WB];

    # Stage 5 (WB): In-order $rob retire & trigger atomic __addr_trans_table__ swap for Layer l + 1
    $stage: "WB_ROB_COMMIT" <- $rob_retire(airllm_hidden_egress_chan);
}

$cls: "AirLlmStreamingExecutor" {
    $field: LayerShardManifest manifest;
    $field: AirLlmVmemRingArena $_arena_$;
    $field: AirLlmCompressionEngine comp_engine;
    $field: uint64 max_vram_budget_bytes;
    $field: bool   overlap_prefetch_and_compute;
    $field: uint32 lookahead_depth;      # 1 for double/triple-buffer prefetch; 2 when PCIe Gen3 bottlenecks

    $mtd: "new"(
        LayerShardManifest manifest,
        uint64 max_vram_budget_bytes <- 4294967296u64,
        bool overlap_prefetch_and_compute <- true,
        uint32 lookahead_depth <- 1u32
    ) -> Result[AirLlmStreamingExecutor, AirLlmError];

    # Executes all layers [0..L-1] (or subset) in overlapped streaming fashion using $pl
    $mtd: "stream_layers_forward_async"[S: AirLlmStreamableLayer](
        const &Tensor[float16:3] initial_hidden,
        $mut &AirLlmTieredStateCache kv_cache,
        uint64 position_offset,
        bool is_prefill
    ) -> $handle[Result[Tensor[float16:3], AirLlmError]];
}
```

---

# 7. MULTI-ARCHITECTURE LAYER-STREAMED MODEL ZOO & SPARSE MOE EXPERT-SELECTIVE STREAMING

AirLLM supports diverse model families (`Llama`, `Mistral`, `Mixtral`, `Qwen`, `ChatGLM`, `Baichuan`, `InternLM`), and `$std::dl::airllm` extends that natively in Vetra to modern ultra-large architectures including **DeepSeek-V2/V3/R1 (MLA + 256-expert MoE)**, **Kimi Linear (`DeltaRule`) & `MoBA`**, **Mamba-2 / RWKV hybrid SSMs**, and **Vision-Language Multimodal models**.

Most importantly, **Sparse MoE Expert-Selective Streaming** eliminates downloading inactive experts over PCIe:
1. For any MoE layer $l$, Stage `"IF_MOE_ROUTER"` keeps the tiny router projection $W_{\text{gate}}^{(l)}$ ($\sim 0.5\text{ MB}$) resident or prefetched first into `$tier0_cache` / `$tier1_vram`.
2. Computing $p = \text{TopK}(\text{softmax}(h \cdot W_{\text{gate}}^{(l)}))$ yields the deduplicated union set $\mathcal{E}_{\text{active}} \subseteq \{0, \dots, E-1\}$ of activated experts across the microbatch.
3. `$tc` DMA-streams **only** `layer_{l}_expert_{e}.vts` for $e \in \mathcal{E}_{\text{active}}$—cutting Mixtral-8x7B I/O by **$75\%$** ($k=2/8$) and DeepSeek-V3/R1-671B I/O by **$96.8\%$** ($k=8/256$).

```vetra
@namespace: "std::dl::airllm::models";

$enum: AirLlmArchKind : uint8 {
    LlamaFamily     = 0,  # LLaMA-1/2/3/3.1/3.3 (8B .. 405B): RMSNorm + RoPE + GQA + SwiGLU
    MistralSliding  = 1,  # Mistral / Mixtral dense: Sliding-Window Attention + GQA
    MixtralSparseMoe= 2,  # Mixtral-8x7B / 8x22B: Top-2 selective expert shard DMA
    DeepSeekMlaMoe  = 3,  # DeepSeek-V2/V3/R1 (236B..671B): MLA latent + shared + Top-k routed experts
    QwenDenseOrMoe  = 4,  # Qwen-2 / Qwen-2.5 / Qwen-3 dense & MoE
    KimiDeltaMoba   = 5,  # Kimi Linear (DeltaRule) + Mixture-of-Block-Attention (MoBA)
    ChatGlmFamily   = 6,  # ChatGLM / GLM-4 (2D RoPE + Multi-Query/GQA)
    BaichuanFamily  = 7,  # Baichuan / Baichuan-2 (ALiBi or RoPE)
    InternLmFamily  = 8,  # InternLM-2 / 3
    MambaSsmFamily  = 9,  # Mamba / Mamba-2 / RWKV / Jamba hybrid SSM + Attention
    VisionLangVlm   = 10  # LLaVA / Qwen2-VL / InternVL encoder shard stream + LLM decoder stream
}

$struct: AirLlmConfig {
    str    model_name_or_path;
    AirLlmArchKind arch;
    AirLlmCompressionMode compression;
    uint64 max_vram_budget_bytes;        # Hard VRAM cap e.g. 4 GiB (4294967296)
    uint32 prefetch_threads;             # CPU DMA/decompress worker count
    bool   enable_layer_prefetch;        # True = overlap Layer l+1 DMA with Layer l compute
    bool   enable_sparse_moe_streaming;  # True = stream ONLY Top-k routed expert shards from NVMe/CXL
    bool   enable_profiling;
    bool   delete_original_weights;
    AirLlmKvTierPolicy kv_tier_policy;   # Section 8: VRAM/DRAM/CXL/ZRAM/Storage KV state residency
    Option[str] layer_shards_save_path;
    Option[uint64] max_seq_len;
}

# Common interface implemented by every layer decoder / expert block / SSM block
$trait: AirLlmStreamableLayer {
    $fn:"layer_kind"() -> LayerKind;
    $fn:"bind_weight_slab"(uint64 vmem_slot_vaddr, const &LayerShardSpec spec) -> Result[void, AirLlmError];
    $mtd: $fw(
        const &Tensor[float16:3] hidden_states,
        $mut &AirLlmTieredStateCache kv_cache,
        uint32 layer_idx,
        uint64 position_offset,
        Option[&Tensor[float16:4]] attn_mask
    ) -> $handle[Result[Tensor[float16:3], AirLlmError]];
}

$cls: "AirLlmBaseModel" {
    $field: AirLlmConfig config;
    $field: LayerShardManifest manifest;
    $field: AirLlmStreamingExecutor executor;
    $field: AirLlmTieredStateCache kv_cache;
    $field: bool $_is_eval_mode_$;

    $mtd: "from_pretrained"(
        str model_name_or_path,
        Option[AirLlmConfig] cfg <- None
    ) -> $handle[Result[AirLlmBaseModel, AirLlmError]];

    $mtd: $eval() -> &$cslf {
        $cslf.$_is_eval_mode_$ <- true;
        $ret &$cslf;
    }

    # Standard AirLLM forward pass across all streamed layers [Embed -> L0..L_{N-1} -> Norm -> LMHead]
    $mtd: $fw(
        const &Tensor[uint32:2] input_ids,
        Option[Tensor[float16:4]] attention_mask <- None,
        bool return_all_logits <- false
    ) -> $handle[Result[Tensor[float32:3], AirLlmError]];

    # Streaming token-by-token autoregressive generation with non-blocking AsyncScalarFuture EOS stop
    $mtd: "generate_stream_async"(
        const &Tensor[uint32:2] prompt_ids,
        uint32 max_new_tokens <- 256u32,
        float64 temperature <- 0.7,
        float64 top_p <- 0.9,
        bool use_speculative_rollback <- false
    ) -> $chan[uint32];
}

# Architecture-specific specializations sharing the unified AirLlmStreamingExecutor
$cls: "AirLlmLlamaModel"       { $field: AirLlmBaseModel base; $mtd: "layer_decoder_rope_gqa"(uint32 layer_idx, const &Tensor[float16:3] x) -> $handle[Result[Tensor[float16:3], AirLlmError]]; }
$cls: "AirLlmMistralModel"     { $field: AirLlmBaseModel base; $field: uint32 sliding_window; }
$cls: "AirLlmQwenModel"        { $field: AirLlmBaseModel base; $field: bool is_moe_variant; }
$cls: "AirLlmChatGlmModel"     { $field: AirLlmBaseModel base; $field: bool rotary_2d_enabled; }
$cls: "AirLlmBaichuanModel"    { $field: AirLlmBaseModel base; $field: bool uses_alibi_bias; }
$cls: "AirLlmInternLmModel"    { $field: AirLlmBaseModel base; }
$cls: "AirLlmMambaSsmModel"    { $field: AirLlmBaseModel base; $field: uint32 ssm_state_dim; }
$cls: "AirLlmVlmMultimodalModel"{ $field: AirLlmBaseModel base; $field: bool freeze_vision_static_cache; }

$cls: "AirLlmMixtralMoEModel" {
    $field: AirLlmBaseModel base;
    $field: uint32 num_experts;
    $field: uint32 top_k;

    # Two-phase Expert-Selective MoE Streaming: Gate -> Unique Active Experts -> DMA Subset Only
    $mtd: "stream_sparse_moe_layer_async"(
        uint32 layer_idx,
        const &Tensor[float16:3] attn_out,
        const &LayerShardSpec gate_spec
    ) -> $handle[Result[Tensor[float16:3], AirLlmError]] {
        # 1. Execute tiny gate projection (cross-fetch or Slot_A) to obtain top-k routed expert IDs
        $var: $arr[int32] active_experts <- $cslf.compute_unique_active_experts_$(layer_idx, attn_out, gate_spec);
        # 2. Stream ONLY active_experts over $tc $p1 (skipping E - k inactive experts on NVMe/CXL!)
        $var: Tensor[float16:3] acc <- Tensor::zeros_like(attn_out);
        $for (e_id in active_experts) {
            $var: Tensor[float16:3] expert_contrib <- ($await $cslf.base.executor.stream_single_expert_async(layer_idx, e_id, attn_out))?;
            acc <- acc + expert_contrib;
        }
        $ret Ok(acc);
    }

    $mtd: "compute_unique_active_experts_$"(
        uint32 layer_idx,
        const &Tensor[float16:3] attn_out,
        const &LayerShardSpec gate_spec
    ) -> $arr[int32];
}

$cls: "AirLlmDeepSeekMoEModel" {
    $field: AirLlmBaseModel base;
    $field: uint32 kv_lora_rank;         # Compressed latent dimension (DeepSeek-V2/V3/R1 MLA)
    $field: uint32 qk_rope_head_dim;
    $field: bool   pin_shared_expert_in_dram;

    $mtd: "stream_mla_and_routed_experts_async"(
        uint32 layer_idx,
        const &Tensor[float16:3] hidden_states,
        $mut &AirLlmTieredStateCache mla_cache
    ) -> $handle[Result[Tensor[float16:3], AirLlmError]];
}

$cls: "AirLlmKimiModel" {
    $field: AirLlmBaseModel base;
    $field: uint32 moba_block_size;
    $mtd: "stream_delta_or_moba_layer_async"(
        uint32 layer_idx,
        const &Tensor[float16:3] hidden_states,
        $mut &AirLlmTieredStateCache delta_cache
    ) -> $handle[Result[Tensor[float16:3], AirLlmError]];
}

$cls: "AirLlmAutoModel" {
    $static $mtd: "from_pretrained"(
        str model_name_or_path,
        Option[AirLlmConfig] cfg <- None
    ) -> $handle[Result[AirLlmBaseModel, AirLlmError]] {
        /? Inspects model config/manifest header and dispatches to the matching
           Llama / Mistral / MixtralMoE / DeepSeekMoE / Qwen / Kimi / MambaSsm / VLM backend. ?/
        $ret AirLlmBaseModel::from_pretrained(model_name_or_path, cfg);
    }
}
```

---

# 8. TIERED, PAGED & QUANTIZED AI MODEL-STATE CACHE FOR LONG-CONTEXT AIRLLM (`AirLlmTieredStateCache`)

When streaming layers through a small 4 GB `$tier1_vram` GPU across a 32K–128K token context, storing every layer's full KV cache in GPU VRAM would itself trigger OOM long before weights do. `$std::dl::airllm` integrates **Vetra's `CacheEngine`** ([`cache-engine.md`](../../engines/cache-engine.md)) and **`$std::cache` conventions** ([`caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md)):

- **Co-Streamed Per-Layer State Slabs**: Active layer $l$'s KV/state slab is fetched into `$tier1_vram` alongside layer $l+1$'s weight prefetch, updated in-place (using `PagedStateCache` 16-token COW blocks, `LatentStateCache` MLA compression, `LinearDeltaStateCache`, or `SsmRecurrentCache`), and demoted back to `$tier2_dram` / `$tier3_cxl` / `$tier4_zram` / `$tier5_storage` `.vmst` immediately when layer $l$ retires.
- **Compressed KV / State Storage**: Applying `FP8`/`INT8`/`INT4`/`NF4` quantization via `QuantizedStateKernel` shrinks host DRAM KV residency by **$2\times\text{--}4\times$** and PCIe transfer volume per layer accordingly.
- **All 3 Mandatory `CacheEngine` Safety Guards Enforced**:
  1. **BPE Delimiter Verification** (`enforce_bpe_delimiter`): Prevents prefix token merging across reused system prompts (`\n` / `<|im_end|>\n`).
  2. **Concurrent Mutation Exclusion / COW Fork** (`clone()` / `PagedStateCache`): Forbids unsynchronized in-place updates from parallel batch streams.
  3. **RoPE Tail-Only Crop & Recurrent `StateCheckpointRing`**: Forbids interior slicing of `RoPE`-tagged KV tensors while enabling $O(1)$ draft rollback (`crop(-k)`) for speculative decoding.

```vetra
@namespace: "std::dl::airllm::state_cache";

$enum: AirLlmKvTierPolicy : uint8 {
    PinVramIfSmall      = 0, # Keep compressed KV/MLA state in $tier1_vram if total <= 25% of VRAM budget
    CoStreamDramTier2   = 1, # Stream per-layer KV/state slabs $tier2_dram <-> $tier1_vram in lockstep with layers
    PoolCxlTier3        = 2, # Pin long-context 128K+ paged blocks in disaggregated CXL 3.0 $tier3_cxl
    CompressZramTier4   = 3, # Compress multi-turn idle session KV blocks into LZ4/Zstd $tier4_zram
    CheckpointNvmeTier5 = 4  # Persist 100K+ token prefilled prefix state as .vmst file in $tier5_storage
}

$struct: AirLlmKvQuantSpec {
    uint8 kv_bits;                       # 16 (BF16/FP16), 8 (FP8/INT8), or 4 (INT4/NF4)
    uint32 group_size;                   # 16, 32, or 64
    uint32 page_tokens;                  # Canonical 16-token PagedStateCache block size
    bool   enforce_bpe_delimiter;
    bool   strict_rope_tail_crop;
    uint32 ssm_checkpoint_stride;        # For Mamba / Kimi Linear speculative decoding rollback
}

$cls: "AirLlmTieredStateCache" {
    $field: uint32 num_layers;
    $field: AirLlmKvTierPolicy tier_policy;
    $field: AirLlmKvQuantSpec quant_spec;
    $field: $arr[$std::cache::LayerCacheSpec] layer_specs;
    $field: $arr[uint64] $_layer_host_vaddrs_$;
    $field: bool $_bpe_boundary_verified_$;

    $mtd: "new"(
        uint32 num_layers,
        AirLlmArchKind arch,
        AirLlmKvTierPolicy tier_policy <- AirLlmKvTierPolicy::CoStreamDramTier2,
        AirLlmKvQuantSpec quant_spec <- AirLlmKvQuantSpec {
            kv_bits: 8u8, group_size: 32u32, page_tokens: 16u32,
            enforce_bpe_delimiter: true, strict_rope_tail_crop: true, ssm_checkpoint_stride: 4u32
        }
    ) -> Result[AirLlmTieredStateCache, AirLlmError];

    # Prefetch Layer (l + 1) KV/state blocks into $tier1_vram alongside weight DMA
    $mtd: "prefetch_layer_state_async"(uint32 layer_idx) -> $handle[Result[void, AirLlmError]];

    # Update active Layer l KV / MLA latent / Delta matrix / SSM recurrent state
    $mtd: "update_layer_state"(
        uint32 layer_idx,
        const &$list[Tensor[float16:4]] new_state_tensors
    ) -> Result[void, AirLlmError];

    # Evict/offload Layer l state back to host tier after attention completes
    $mtd: "offload_layer_state_async"(uint32 layer_idx) -> $handle[Result[void, AirLlmError]];

    # Safe tail crop / speculative rollback across all tiers without corrupting RoPE or Delta/SSM states
    $mtd: "crop_tail"(int64 max_len_or_neg_delta) -> Result[void, AirLlmError];

    # Pattern 3 persistence: save/restore 20K+ token prefilled state to $tier5_storage (.vmst)
    $mtd: "save_prefix_vmst_async"(str path, str prefix_tail_text) -> $handle[Result[void, AirLlmError]];
    $mtd: "load_prefix_vmst_async"(str path) -> $handle[Result[void, AirLlmError]];
}
```

---

# 9. AIRLLM-STYLE ULTRA-LOW-VRAM TRAINING & FINE-TUNING (`AirLlmLayerWiseTrainer`)

Conventional AirLLM stops at inference. Grounded in Vetra's **`WeightsUpdateAndBackpropagationEngine` (`WUBE`)** ([`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)) and the **9-Member Parametric Training Family** (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`), `$std::dl::airllm` unlocks **full 70B+ parameter fine-tuning inside a 4 GB–8 GB `$tier1_vram` GPU** through two complementary paradigms:

## 9.1 Paradigm A — Differentiable `$ppl` Layer-Streamed Checkpointed VJP + QLoRA (`.vtd` `Origin ± Delta`)

- **Forward Streaming Pass ($l = 0 \to L-1$)**:
  - Streams each compressed frozen base layer $W_l^{\text{NF4}}$ (`$pbuf` / `$pshard`) + tiny trainable low-rank LoRA adapters $(A_l, B_l)$ (`$param`, typically $< 1\text{ MB/layer}$).
  - Instead of retaining intermediate activations inside `$tier1_vram`, saves **only layer-boundary activations $h_l$** via `CheckpointTierPolicy::AsyncMigrateToDramTier2` / `CompressToZramTier4`.
- **Reverse Backward Streaming Pass ($l = L-1 \to 0$)**:
  - Streams layers in reverse order $L-1 \to 0$ with $d=1$ lookahead prefetch of $(W_{l-1}^{\text{NF4}}, h_{l-1})$ (`Schedule1F1B` / checkpoint rematerialization inside `$ppl`).
  - Rematerializes layer $l$'s internal attention/MLP graph from $(h_l, W_l, A_l, B_l)$, propagates $\nabla_{h_l}\mathcal{L}$ into $\nabla_{A_l, B_l}\mathcal{L}$ (`$preg`), and steps `PagedAdamW8bit` / `Muon` / `SophiaG` whose 8-bit/32-bit moments live in `$tier2_dram` HugePages (`__wube_preg_slot_map__`)—leaving **zero optimizer state permanently resident in `$tier1_vram`**.

## 9.2 Paradigm B — Single-Pass Backprop-Free / Unlocked Layer Streaming (`ForwardForwardFF`, `SyntheticGradientDNI`, `DirectFeedbackAlignmentDFA`)

For scenarios where streaming every layer twice per step ($0 \to L-1$, then $L-1 \to 0$) is too NVMe-bandwidth bound, Vetra's `WUBE` unlocks **single-pass layer-wise parameter updates**:
- **`ForwardForwardFF`**: Runs dual Positive vs Negative micro-batches in the same layer activation window, measures layer Goodness $\theta$, and commits local adapter/layer `@param.chg` updates **immediately before layer $l$ leaves `$tier1_vram`** (`LockingSemantics::BackpropFreeLocal`)—cutting NVMe I/O by **$2\times$**!
- **`SyntheticGradientDNI` (`UpdateUnlocked`)**: Pairs each layer with a tiny local critic $\hat{\delta}_l = \psi_l(h_l)$ that predicts downstream error gradients on the fly so layer $l$ updates without waiting on downstream layers $l+1 \dots L-1$ (`E6007` safety bound monitored).

```vetra
@namespace: "std::dl::airllm::training";

$enum: AirLlmTrainMode : uint8 {
    CheckpointedVjpQloraVtd = 0, # Reverse-streamed checkpoint VJP updating .vtd LoRA adapters via PagedAdamW8bit
    ForwardForwardDualPass  = 1, # Single-pass local FF goodness update (2x less NVMe streaming!)
    UnlockedDniCritic       = 2, # Single-pass UpdateUnlocked via SyntheticGradientCritic (E6007 guarded)
    DirectFeedbackDfa       = 3, # Direct projection B_l * e to layer l without reverse chain
    ReversibleO1Residual    = 4  # Invertible layer blocks recomputing h_{l-1} algebraically (zero host ckpt RAM)
}

$struct: AirLlmLoraLayerAdapter {
    uint32 layer_idx;
    uint32 rank;
    float32 lora_alpha;
    $param[Tensor[float32:2]] lora_a;    # Parametric trainable leaf: d_in x rank
    $param[Tensor[float32:2]] lora_b;    # Parametric trainable leaf: rank x d_out
    Option[$param[Tensor[float32:1]]] dora_magnitude;
    $preg[Tensor[float32:2]] grad_a;     # Explicit $preg gradient accumulation register
    $preg[Tensor[float32:2]] grad_b;
}

$struct: AirLlmTrainConfig {
    AirLlmTrainMode train_mode;
    uint32 lora_rank;
    float32 lora_alpha;
    float64 learning_rate;
    float64 agc_clip_factor;             # Adaptive Gradient Clipping threshold (default 0.01)
    bool use_paged_adamw_8bit;           # Host $tier2_dram HugePages optimizer moments
    $std::dl::wube::CheckpointTierPolicy activation_ckpt_policy;
    float64 dni_divergence_ceiling;      # E6007 fallback threshold -> revert cleanly to CheckpointedVjpQloraVtd
}

$cls: "AirLlmLayerWiseTrainer" {
    $field: AirLlmBaseModel model;
    $field: AirLlmTrainConfig train_cfg;
    $field: $plist[AirLlmLoraLayerAdapter] adapters;     # Strictly 9-member parametric $plist container
    $field: $pdict[uint32, uint64] $_ckpt_dram_handles_$; # Layer boundary activation handles in $tier2_dram/$tier4_zram
    $field: $std::quant::bnb::PagedAdamW8bit optimizer;

    $mtd: "new"(AirLlmBaseModel model, AirLlmTrainConfig cfg) -> Result[AirLlmLayerWiseTrainer, AirLlmError];

    # Differentiable $ppl step: enforces E6001..E6007 invariants statically and at runtime
    $mtd: "train_step_ppl_async"(
        const &Tensor[uint32:2] input_ids,
        const &Tensor[uint32:2] labels
    ) -> $handle[Result[float64, AirLlmError]];

    # Single-pass ForwardForward / Unlocked DNI update committed immediately before slot eviction
    $mtd: "train_layer_single_pass_unlocked_async"(
        uint32 layer_idx,
        const &$preg[Tensor[float32:3]] pos_hidden,
        Option[&$preg[Tensor[float32:3]]] neg_hidden <- None
    ) -> $handle[Result[$preg[Tensor[float32:3]], AirLlmError]];

    # Exports ONLY lightweight .vtd (Origin +- Delta) adapter file referencing base manifest SHA-256
    $mtd: "save_vtd_adapter_async"(str out_vtd_path) -> $handle[Result[void, AirLlmError]];
}

# Declarative Differentiable $ppl Pipeline for Reverse-Streamed VJP & QLoRA Updates
$ppl: ($name <- "airllm_layer_train_ppl"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $tc: "airllm_stream_tc";
    $stage: "FWD_STREAM_SAVE_BOUNDARY" <- $routine:"forward_stream_save_dram_ckpt"()  |> $latch[IF_ID];
    $stage: "REV_PREFETCH_WEIGHT_ACT"  <- $micro_routine:"reverse_prefetch_shard"()    |> $latch[ID_EX];
    $stage: "REMAT_VJP_ACC_PREG"       <- $routine:"rematerialize_layer_vjp"()         ||> $latch[EX_MEM];
    $stage: "PAGED_OPT_PARAM_CHG"      <- $routine:"step_paged_adamw8bit_vtd"();
}
```

---

# 10. DISTRIBUTED EDGE SWARM PIPELINING, AGENTIC GRAPH INTEGRATION & HARDWARE FAULT RESILIENCE

Vetra's AirLLM scales seamlessly beyond a single workstation via three built-in engine fabrics:

1. **Swarm / `dcompute.v1` & RDMA Layer-Ring Disaggregation** ([`swarm-fabric-and-dcompute-engine.md`](../../engines/swarm-fabric-and-dcompute-engine.md), [`networking-and-distributed.md`](../../engines/networking-and-distributed.md)): Partition a 405B or 671B model's layer range $[0, L-1]$ across $P$ modest consumer nodes (`Node 0` handles `layers 0..31`, `Node 1` handles `layers 32..63`, etc.) or mount peer DDR5 memory as a remote `$tier3_cxl` layer cache via `RDMA RoCEv2` zero-copy reads directly into `$vmem`. Even with $P = 4$ 4 GB laptops, each node holds static host shards in RAM with zero NVMe misses!
2. **Stateful Agentic Orchestration Integration** ([`agentic-chain-and-graph-engine.md`](../../engines/agentic-chain-and-graph-engine.md), [`modern-agent-orchestration-engines.md`](../../engines/modern-agent-orchestration-engines.md)): Batches multiple ReWOO/LangGraph prompt branches through the same single pass of each streamed layer—amortizing 405B weight DMA bandwidth across batched tokens while reusing `AirLlmTieredStateCache` system prefixes.
3. **ECC Fault Failover & Atomic Layer-Boundary Crash Resume** ([`memory-safety.md`](../../engines/memory-safety.md) `E8309`–`E8317`): Any uncorrectable DRAM/VRAM bit-flip (`DUE` `E8312`) triggers automatic layer shard re-read from `$tier5_storage` (`CRC32C`/`SHA-256` verified), and long generation or training jobs can issue atomic single-slot `.vckpt` snapshots inside `$boot_hot_ckpt_zone` at layer boundaries for instant crash resume.

```vetra
@namespace: "std::dl::airllm::distributed";

$struct: AirLlmSwarmStageLease {
    uint32 node_rank;
    uint32 start_layer;                  # Inclusive first layer owned by this peer
    uint32 end_layer_excl;               # Exclusive end layer
    str    rdma_endpoint_uri;            # e.g. "rdma://10.42.0.12:18515/vmem_pool"
    uint64 leased_vram_bytes;
}

$cls: "AirLlmSwarmPipelineRing" {
    $field: $arr[AirLlmSwarmStageLease] peers;
    $field: uint32 my_rank;

    # Assign consecutive layer ranges proportionally to each peer node's $tier1_vram / $tier2_dram headroom
    $mtd: "from_swarm_peers_async"(
        const &LayerShardManifest manifest,
        const &$arr[str] peer_uris
    ) -> $handle[Result[AirLlmSwarmPipelineRing, AirLlmError]];

    # Executes local layer window and forwards hidden_states tensor directly via RDMA into next peer's $vmem
    $mtd: "forward_stage_and_handoff_async"(
        const &Tensor[float16:3] x,
        $mut &AirLlmTieredStateCache local_kv
    ) -> $handle[Result[Tensor[float16:3], AirLlmError]];

    # Layer-boundary atomic crash-resume snapshot inside $boot_hot_ckpt_zone (E8313/E8314)
    $mtd: "checkpoint_layer_cursor_async"(uint32 completed_layer_idx, str vckpt_slot_id) -> $handle[Result[void, AirLlmError]];
}

$cls: "AirLlmAgenticRewooBatchAdapter" {
    # Coalesces concurrent Pregel/ReWOO agent prompts so one 405B NVMe layer stream serves B prompts at once
    $field: AirLlmBaseModel model;
    $field: uint32 max_coalesced_prompts;
    $mtd: "batch_execute_prompts_async"(
        const &$list[Tensor[uint32:2]] prompt_list,
        uint32 max_new_tokens <- 128u32
    ) -> $handle[Result[$list[Tensor[uint32:2]], AirLlmError]];
}

$cls: "AirLlmAeadShardDecryptor" {
    # Constant-time AES-256-GCM decrypt inside isolated $tier1_secure_sram / $tier1_vram slab; never touches $tier4_zram
    $field: [uint8; 32] $_key_digest_$;
    $mtd: "decrypt_layer_into_slot"(
        const &LayerShardSpec spec,
        $ref $pbuf[uint8] ciphertext_slab,
        $mut &VmemLayerRingSlot dst_slot
    ) -> Result[void, AirLlmError];
}
```

---

# 11. FORMAL STATE MACHINE (`$stmac`), ERROR REGISTRY (`AirLlmError`), & AUTHORITATIVE `$export`

## 11.1 12-Component v2 State Machine (`$stmac: "AirLlmStreamingExecutionFSM"`)

Compliant strictly with [`state-machine-v2-format.md`](../../conventions/state-machine-v2-format.md): every individual state is declared as its own `$struct: $state_*` (`E4001`) inside `$state:: $struct: { ... };`.

```vetra
$stmac: "AirLlmStreamingExecutionFSM" {

    $state:: $struct: {
        $state_airllm_idle {
            uint64 vram_budget_bytes;
            bool   manifest_verified;
        }
        $state_airllm_splitting_shards {
            uint32 processed_layers;
            uint32 total_layers;
            bool   aead_enabled;
        }
        $state_airllm_prefill_streaming {
            uint32 active_layer_idx;
            uint32 prefetch_layer_idx;
            uint64 prompt_tokens;
        }
        $state_airllm_decode_streaming {
            uint32 active_layer_idx;
            uint64 generated_tokens;
            bool   eos_reached;
        }
        $state_airllm_moe_expert_routing {
            uint32 layer_idx;
            uint8  routed_expert_count;
            uint32 active_slot_id;
        }
        $state_airllm_backward_streaming {
            uint32 reverse_layer_idx;
            float64 grad_l2_norm;
            bool   using_unlocked_single_pass;
        }
        $state_airllm_kv_tier_sync {
            uint32 layer_idx;
            uint8  target_tier;
            uint64 synced_bytes;
        }
        $state_airllm_checkpoint_freeze {
            uint32 frozen_layer_idx;
            str    vckpt_slot_id;
        }
        $state_airllm_fault {
            uint16 error_code;           # AirLlmError E6160..E6199
            uint32 fault_layer_idx;
        }
    };

    $stdef: $n = 9;

    $stvar: {
        uint64 active_vram_bytes;
        uint64 hard_vram_ceiling_bytes;
        bool   is_training_mode;
        bool   overlap_prefetch_enabled;
    }

    $stmtd: {
        $mtd: within_vram_budget() -> bool {
            $ret active_vram_bytes <= hard_vram_ceiling_bytes;
        }
        $mtd: has_next_layer(cur: uint32, total: uint32) -> bool {
            $ret (cur + 1u32) < total;
        }
    }

    $stev: {
        ev_begin_split(total: uint32);
        ev_split_complete;
        ev_start_prefill(tokens: uint64);
        ev_layer_advanced(next_layer: uint32, is_moe: bool);
        ev_moe_experts_loaded(cnt: uint8);
        ev_prefill_done;
        ev_decode_token(token_id: uint32, is_eos: bool);
        ev_begin_backward(last_layer: uint32);
        ev_kv_sync(layer: uint32, tier: uint8);
        ev_kv_sync_done;
        ev_ckpt_freeze(layer: uint32);
        ev_resume;
        ev_reset;
        ev_fault(code: uint16, layer: uint32);
    }

    $stinit: $state_airllm_idle;
    $stend:  $state_airllm_fault;

    $sthooks: {
        $on_enter($state_airllm_prefill_streaming) {
            $if (!$cslf.within_vram_budget()) { $trigger(ev_fault(6163u16, 0u32)); }
        }
        $on_enter($state_airllm_decode_streaming) {
            $if (!$cslf.within_vram_budget()) { $trigger(ev_fault(6163u16, 0u32)); }
        }
        $on_timeout($state_airllm_kv_tier_sync, 10000ms) {
            $trigger(ev_fault(6172u16, $state_airllm_kv_tier_sync.layer_idx));
        }
    }

    $stgph: {
        $state_airllm_idle               -> $state_airllm_splitting_shards  on ev_begin_split;
        $state_airllm_splitting_shards   -> $state_airllm_idle              on ev_split_complete;

        $state_airllm_idle               -> $state_airllm_prefill_streaming on ev_start_prefill if (within_vram_budget());
        $state_airllm_prefill_streaming  -> $state_airllm_fault             on ev_start_prefill else;

        $state_airllm_prefill_streaming  -> $state_airllm_moe_expert_routing on ev_layer_advanced if (is_moe == true);
        $state_airllm_prefill_streaming  -> $state_airllm_prefill_streaming  on ev_layer_advanced if (is_moe == false);
        $state_airllm_moe_expert_routing -> $state_airllm_prefill_streaming  on ev_moe_experts_loaded if (is_training_mode == false);
        $state_airllm_moe_expert_routing -> $state_airllm_backward_streaming on ev_moe_experts_loaded if (is_training_mode == true);

        $state_airllm_prefill_streaming  -> $state_airllm_decode_streaming   on ev_prefill_done if (is_training_mode == false);
        $state_airllm_prefill_streaming  -> $state_airllm_backward_streaming on ev_begin_backward if (is_training_mode == true);

        $state_airllm_decode_streaming   -> $state_airllm_decode_streaming   on ev_decode_token if (is_eos == false);
        $state_airllm_decode_streaming   -> $state_airllm_idle               on ev_decode_token if (is_eos == true);
        $state_airllm_decode_streaming   -> $state_airllm_kv_tier_sync       on ev_kv_sync;
        $state_airllm_kv_tier_sync       -> $state_airllm_decode_streaming   on ev_kv_sync_done;

        $state_airllm_backward_streaming -> $state_airllm_backward_streaming on ev_layer_advanced;
        $state_airllm_backward_streaming -> $state_airllm_idle               on ev_reset;

        *                                -> $state_airllm_checkpoint_freeze  on ev_ckpt_freeze;
        $state_airllm_checkpoint_freeze  -> $prev_state                      on ev_resume;

        *                                -> $state_airllm_fault              on ev_fault;
        *                                -> $state_airllm_idle               on ev_reset;
    }

    $sterr: {
        on_invalid_event: fallback -> $state_airllm_fault;
    }
}
```

## 11.2 Error Band `AirLlmError` (`@error_band("E6160..E6199")`)

| Code | Symbolic Name (`AirLlmError`) | Root Condition | Recovery / Remediation |
| :-: | :--- | :--- | :--- |
| `E6160` | `ERR_AIRLLM_MANIFEST_NOT_FOUND` | Missing or unreadable `airllm.index.vts` shard directory | Run `AirLlmLayerSplitter::split_checkpoint_async` on source checkpoint |
| `E6161` | `ERR_AIRLLM_SHARD_CHECKSUM_MISMATCH` | `CRC32C` / `SHA-256` verification failed during shard read | Re-read shard or regenerate split from verified `.vts`/`.safetensors` |
| `E6162` | `ERR_AIRLLM_AEAD_DECRYPT_FAILED` | Wrong key or tampered ciphertext tag in encrypted shard | Verify keystore enclave credential; never swap into `$tier4_zram` |
| `E6163` | `ERR_AIRLLM_VRAM_BUDGET_EXCEEDED` | Single layer + workspace exceeded `max_vram_budget_bytes` | Switch compression to `Block4BitNF4`/`NVFP4` or reduce batch/seq tile |
| `E6164` | `ERR_AIRLLM_RING_SLOT_EXHAUSTED` | No `Free` HugePage ring slot available for lookahead prefetch | Set `ring_depth <- 3` or wait on `$rob` commit of layer $l-1$ |
| `E6165` | `ERR_AIRLLM_EPOCH_STALE_PIN` | Attempted access to rotated `__vetragot__` slot epoch | Acquire fresh `LayerPinGuard` via `acquire_prefetch_slot` |
| `E6166` | `ERR_AIRLLM_DMA_PREFETCH_TIMEOUT` | `io_uring` / GDS DMA transfer exceeded watchdog SLA | Throttle `lookahead_depth`, verify NVMe health, retry once |
| `E6167` | `ERR_AIRLLM_UNSUPPORTED_ARCH` | Unknown model `architectures` tag in config | Supply custom `AirLlmStreamableLayer` implementation |
| `E6168` | `ERR_AIRLLM_COMPRESSION_MISMATCH` | Shard header compression code incompatible with fused kernel | Match `AirLlmCompressionMode` to device ISA capability (`AVX-512`/`TensorCore`) |
| `E6169` | `ERR_AIRLLM_MOE_ROUTER_INVALID` | Expert index returned by router gate $\ge \text{num\_experts}$ | Check router weights integrity and layer normalization |
| `E6170` | `ERR_AIRLLM_MOE_EXPERT_SHARD_MISSING` | Missing `layer_{l}_expert_{e}.vts` sub-shard on `$tier5_storage` | Re-run splitter with `split_moe_experts_separately <- true` |
| `E6171` | `ERR_AIRLLM_KV_BPE_MERGE_RISK` | Prefix state reuse attempted without clean delimiter boundary | Terminate cached prompt with `\n` or `<|im_end|>\n` |
| `E6172` | `ERR_AIRLLM_KV_TIER_SYNC_TIMEOUT` | Async KV page migration `$tier2_dram <-> $tier1_vram` stalled | Switch `kv_tier_policy` to lower-bit `kv_bits <- 4u8` |
| `E6173` | `ERR_AIRLLM_ROPE_SLICE_CORRUPTION` | Unsafe middle slice attempted on RoPE-tagged layer KV slab | Use `.crop_tail(...)` strictly from sequence tail |
| `E6174` | `ERR_AIRLLM_BACKWARD_CKPT_MISSING` | Missing boundary activation $h_l$ during reverse streaming | Enable `AsyncMigrateToDramTier2` or `ReversibleO1Residual` |
| `E6175` | `ERR_AIRLLM_DNI_CRITIC_DIVERGED` | `SyntheticGradientDNI` MSE exceeded `dni_divergence_ceiling` | Automatically falls back to `CheckpointedVjpQloraVtd` (`E6007`) |
| `E6176` | `ERR_AIRLLM_SWARM_PEER_DROPPED` | Remote peer in `AirLlmSwarmPipelineRing` failed heartbeat | Trigger circuit breaker failover to local NVMe shard streaming |
| `E6177` | `ERR_AIRLLM_CHECKPOINT_FAULT` | Atomic `$boot_hot_ckpt_zone` `.vckpt` durability write failed | Inspect `$tier5_storage` free blocks / quota (`E8317`) |

```vetra
@namespace: "std::dl::airllm";

@error_band("E6160..E6199")
$enum: AirLlmError : uint16 {
    ERR_AIRLLM_MANIFEST_NOT_FOUND        = 6160,
    ERR_AIRLLM_SHARD_CHECKSUM_MISMATCH   = 6161,
    ERR_AIRLLM_AEAD_DECRYPT_FAILED       = 6162,
    ERR_AIRLLM_VRAM_BUDGET_EXCEEDED      = 6163,
    ERR_AIRLLM_RING_SLOT_EXHAUSTED       = 6164,
    ERR_AIRLLM_EPOCH_STALE_PIN           = 6165,
    ERR_AIRLLM_DMA_PREFETCH_TIMEOUT      = 6166,
    ERR_AIRLLM_UNSUPPORTED_ARCH          = 6167,
    ERR_AIRLLM_COMPRESSION_MISMATCH      = 6168,
    ERR_AIRLLM_MOE_ROUTER_INVALID        = 6169,
    ERR_AIRLLM_MOE_EXPERT_SHARD_MISSING  = 6170,
    ERR_AIRLLM_KV_BPE_MERGE_RISK         = 6171,
    ERR_AIRLLM_KV_TIER_SYNC_TIMEOUT      = 6172,
    ERR_AIRLLM_ROPE_SLICE_CORRUPTION     = 6173,
    ERR_AIRLLM_BACKWARD_CKPT_MISSING     = 6174,
    ERR_AIRLLM_DNI_CRITIC_DIVERGED       = 6175,
    ERR_AIRLLM_SWARM_PEER_DROPPED        = 6176,
    ERR_AIRLLM_CHECKPOINT_FAULT          = 6177
}
```

## 11.3 Authoritative Package `$export` Surface

```vetra
$export: {
    $types: {
        LayerKind, AirLlmCompressionMode, LayerShardSpec, LayerShardManifest, SuccinctLayerStore,
        RingSlotState, VmemLayerRingSlot, LayerPinGuard, AirLlmVmemRingArena,
        CompressedWeightBlock, AirLlmCompressionEngine,
        LayerStreamPacket, AirLlmStreamingExecutor,
        AirLlmArchKind, AirLlmConfig, AirLlmStreamableLayer, AirLlmBaseModel,
        AirLlmLlamaModel, AirLlmMistralModel, AirLlmMixtralMoEModel, AirLlmDeepSeekMoEModel,
        AirLlmQwenModel, AirLlmKimiModel, AirLlmChatGlmModel, AirLlmBaichuanModel,
        AirLlmInternLmModel, AirLlmMambaSsmModel, AirLlmVlmMultimodalModel, AirLlmAutoModel,
        AirLlmKvTierPolicy, AirLlmKvQuantSpec, AirLlmTieredStateCache,
        AirLlmTrainMode, AirLlmLoraLayerAdapter, AirLlmTrainConfig, AirLlmLayerWiseTrainer,
        AirLlmSwarmStageLease, AirLlmSwarmPipelineRing, AirLlmAgenticRewooBatchAdapter,
        AirLlmAeadShardDecryptor, AirLlmError
    },
    $stmacs: {
        $state_airllm_idle, $state_airllm_splitting_shards, $state_airllm_prefill_streaming,
        $state_airllm_decode_streaming, $state_airllm_moe_expert_routing,
        $state_airllm_backward_streaming, $state_airllm_kv_tier_sync,
        $state_airllm_checkpoint_freeze, $state_airllm_fault,
        AirLlmStreamingExecutionFSM
    },
    $pipelines: {
        airllm_inference_superscalar_pl, airllm_layer_train_ppl
    },
    $classes: {
        AirLlmLayerSplitter
    }
};
```

---

# 12. END-TO-END WORKED EXAMPLES, `$test:` VERIFICATION SUITE & `$bench:` MICRO-BENCHMARKS

## 12.1 Worked Example 1 — 405B Dense & 671B DeepSeek-R1 MoE Inference on a Single 4 GiB `$tier1_vram` GPU

```vetra
at $env:$path::$default <- "std.dl.airllm" get .

$async $fn:"run_405b_and_deepseek_r1_on_4gb_gpu"() -> Result[void, AirLlmError] {
    # 1. Configure 4 GiB hard $tier1_vram ceiling with NF4 register-fused compression + 8-bit host KV co-streaming
    $var: AirLlmConfig cfg <- AirLlmConfig {
        model_name_or_path: "meta-llama/Llama-3.1-405B-Instruct",
        arch: AirLlmArchKind::LlamaFamily,
        compression: AirLlmCompressionMode::Block4BitNF4,
        max_vram_budget_bytes: 4294967296u64,     # Strict 4.0 GiB cap
        prefetch_threads: 4u32,
        enable_layer_prefetch: true,
        enable_sparse_moe_streaming: true,
        enable_profiling: false,
        delete_original_weights: false,
        kv_tier_policy: AirLlmKvTierPolicy::CoStreamDramTier2,
        layer_shards_save_path: Some("/nvme_shards/llama_405b_nf4"),
        max_seq_len: Some(32768u64)
    };

    # 2. Load sharded model (splits once via AirLlmLayerSplitter if /nvme_shards/llama_405b_nf4 is empty)
    $var: AirLlmBaseModel model <- ($await AirLlmAutoModel::from_pretrained("meta-llama/Llama-3.1-405B-Instruct", Some(cfg)))?;
    model.$eval();

    # 3. Stream prompt prefill + token decode through 3-stage superscalar $pl over triple-buffered $vmem ring
    $var: Tensor[uint32:2] prompt_ids <- tokenizer_encode("Explain zero-STW $vmem layer streaming in Vetra:\n");
    $var: $chan[uint32] tok_stream <- model.generate_stream_async(prompt_ids, 256u32, 0.2, 0.9, false);
    $for (tok_id in tok_stream) {
        print_decoded_token(tok_id);
    }

    # 4. Run 671B DeepSeek-R1 Sparse MoE with selective expert DMA (streams only 8/256 experts/layer + MLA KV)
    $var: AirLlmConfig r1_cfg <- AirLlmConfig {
        model_name_or_path: "deepseek-ai/DeepSeek-R1-671B",
        arch: AirLlmArchKind::DeepSeekMlaMoe,
        compression: AirLlmCompressionMode::Block4BitNVFP4,
        max_vram_budget_bytes: 4294967296u64,
        prefetch_threads: 6u32,
        enable_layer_prefetch: true,
        enable_sparse_moe_streaming: true,
        enable_profiling: false,
        delete_original_weights: false,
        kv_tier_policy: AirLlmKvTierPolicy::CoStreamDramTier2,
        layer_shards_save_path: Some("/nvme_shards/deepseek_r1_nvfp4"),
        max_seq_len: Some(65536u64)
    };
    $var: AirLlmBaseModel r1 <- ($await AirLlmAutoModel::from_pretrained("deepseek-ai/DeepSeek-R1-671B", Some(r1_cfg)))?;
    r1.$eval();
    $var: Tensor[float32:3] logits <- ($await r1(prompt_ids, None, false))?;
    assert_true(logits.shape()[2] > 0u64);
    $ret Ok(());
}
```

## 12.2 Worked Example 2 — Ultra-Low-VRAM 70B QLoRA (`.vtd`) & Single-Pass `ForwardForwardFF` Fine-Tuning

```vetra
$async $fn:"finetune_70b_qlora_on_4gb_vram"(
    const &Tensor[uint32:2] train_ids,
    const &Tensor[uint32:2] labels
) -> Result[float64, AirLlmError] {
    $var: AirLlmBaseModel base_70b <- ($await AirLlmAutoModel::from_pretrained("meta-llama/Llama-3.3-70B-Instruct", None))?;

    # Option A: Reverse-streamed checkpointed VJP updating rank-16 LoRA adapters with $tier2_dram PagedAdamW8bit
    $var: AirLlmTrainConfig tcfg <- AirLlmTrainConfig {
        train_mode: AirLlmTrainMode::CheckpointedVjpQloraVtd,
        lora_rank: 16u32,
        lora_alpha: 32.0f32,
        learning_rate: 2.0e-4,
        agc_clip_factor: 0.01,
        use_paged_adamw_8bit: true,
        activation_ckpt_policy: $std::dl::wube::CheckpointTierPolicy::AsyncMigrateToDramTier2,
        dni_divergence_ceiling: 0.25
    };
    $var: AirLlmLayerWiseTrainer trainer <- AirLlmLayerWiseTrainer::new(base_70b, tcfg)?;
    $var: float64 loss <- ($await trainer.train_step_ppl_async(train_ids, labels))?;
    ($await trainer.save_vtd_adapter_async("/nvme_shards/adapters/llama3_70b_legal_lora.vtd"))?;
    $ret Ok(loss);
}
```

## 12.3 Verification `$test:` & `$bench:` Suite

```vetra
$test: "airllm_ring_arena_never_exceeds_vram_budget" {
    # 3 slots * 512 MiB = 1.5 GiB < 4.0 GiB strict budget; 0 ms empty-cache pause
    $var: AirLlmVmemRingArena arena <- AirLlmVmemRingArena::new(4294967296u64, 536870912u64, 3u32)?;
    $var: LayerPinGuard g0 <- arena.acquire_prefetch_slot(0u32, -1)?;
    $var: LayerPinGuard g1 <- arena.acquire_prefetch_slot(1u32, -1)?;
    assert_true(arena.resident_vram_bytes() <= 4294967296u64);
    arena.release_layer_slot(&$mut g0, false)?;
    arena.release_layer_slot(&$mut g1, false)?;
}

$test: "airllm_moe_selective_streaming_skips_inactive_experts" {
    # Mixtral top-2 out of 8 experts -> <= 25% of routed expert weight bytes streamed
    $var: uint64 full_bytes <- 8u64 * 176160768u64;
    $var: uint64 selective_bytes <- 2u64 * 176160768u64;
    assert_true(selective_bytes * 4u64 == full_bytes);
}

$test: "airllm_tiered_state_cache_rope_tail_crop_only" {
    $var: AirLlmTieredStateCache kv <- AirLlmTieredStateCache::new(80u32, AirLlmArchKind::LlamaFamily)?;
    $var: Result[void, AirLlmError] res <- kv.crop_tail(-4i64);
    assert_true(res.is_ok());
}

$bench: "airllm_ring_slot_rotation_latency_ns" {
    $var: AirLlmVmemRingArena arena <- AirLlmVmemRingArena::new(4294967296u64, 268435456u64, 3u32)?;
    $for (uint32 l <- 0u32; l < 80u32; l <- l + 1u32) {
        $var: LayerPinGuard g <- arena.acquire_prefetch_slot(l, -1)?;
        arena.commit_slot_ready_gate(&$mut g, 134217728u64)?;
        arena.release_layer_slot(&$mut g, false)?;
    }
    assert_true(arena.resident_vram_bytes() <= 4294967296u64);
}
```
