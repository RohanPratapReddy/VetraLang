# END-TO-END UNIFIED CACHING & AI MODEL-STATE EXECUTION ENGINE SPECIFICATION (`CacheEngine`)

- **NOTE**: This specification defines Vetra's native **Unified Caching & AI Model-State Execution Engine (`CacheEngine`)**, combining lock-minimal L1/DRAM memoization hash tables, eviction-policy ring/heap kernels (`LRU`, `LFU`, `TTL`, `TLRU`, `FIFO`, `RR`), sharded SQLite/NVMe persistent stores (`FanoutCache`), HTTP response interceptors (`CachedSession`), pipelined async distributed backends (`Redis` / `Memcached`), and GPU `$tier1_vram` **Architecture-Agnostic Model State Engines (`AiModelStateCacheEngine`)** supporting DeepSeek compressed latent states, Kimi linear gated-delta & `MoBA` block-sparse states, Mamba/RWKV recurrent SSM states, Diffusion/DiT timestep skip states, `vLLM`-style `PagedStateCache` (`PagedAttention`), `FP8`/`INT8`/`INT4`/`NF4` quantized state slabs, and async DMA offloaded state engines powering **`$std::cache`** ([`std-cache-library.md`](../std/cache/std-cache-library.md)).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__cachee_*__`)** execute **before** AST compilation and runtime step `0` per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Internal engine members strictly use **`$_`**, **`_$`** , **`$_..._$`** anti-dunder sigils.
- **NOTE**: Every `$stmac` state machine adheres to the 12-component v2 specification ([`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md)), with each `$state_*` declared individually inside `$state:: $struct: { ... };` (`E4001`) and supporting `Any -> Any` (`* -> *`) transitions.

---

## 1. Engine Position, Pipeline Architecture & Phase-0 `__cachee_*__` Initialization

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__cachee_*__)<br/>Pre-boot L1 Memo Arena, Eviction Slabs, Fanout WAL, Paged State VRAM & Offload DMA"]
    ROUTE["Dual-Track Cache Router<br/>Function/Map Cache vs. Generalized AI ModelStateCache Stream"]
    GENCACHE["GeneralCacheEngine<br/>LRU / LFU / TTL / TLRU / FIFO / RR + Sharded SQLite + HTTP + Redis/Memcached"]
    STATECACHE["AiModelStateCacheEngine<br/>DeepSeek Latent / Kimi Linear+MoBA / Mamba SSM / Diffusion / Dynamic / Static / Paged / Quantized / Offloaded"]
    GUARDS["Safety & Correctness Verifiers<br/>BPE Delimiter Guard + COW In-Place Guard + RoPE Tail-Crop & Checkpoint Ring Guard"]
    VMEM["Vetra $vmem Hierarchy<br/>$tier0_cache <-> $tier1_vram <-> $tier2_dram <-> $tier3_cxl <-> $tier4_zram <-> $tier5_storage"]

    P0 --> ROUTE
    ROUTE --> GENCACHE --> VMEM
    ROUTE --> STATECACHE --> GUARDS --> VMEM
```

### 1.1 Phase-0 Top-Level Engine Startup Controls (`__cachee_*__`, Pre-AST & Pre-Step 0)

```vetra
# Top-level Phase-0 Engine Scope ONLY (strictly forbidden inside $fn / $cls / $struct / $export)
__cachee_l1_memo_arena__    <- "swiss64_lru_4mb";          # Pre-allocate $tier0_cache/$tier2_dram intrusive LRU hash slabs
__cachee_evict_policy__     <- "lru_lfu_ttl_tlru_fifo";    # Register policy dispatch tables (O(1) buckets & timing wheel)
__cachee_disk_shards__      <- "fanout_8_sqlite_wal";      # Sharded FanoutCache NVMe SQLite WAL store ($tier5_storage)
__cachee_dist_wire__        <- "resp3_memcached_pipeline"; # Pipelined multi_get / multi_set async distributed framing
__cachee_state_paged_vram__ <- "paged_blk16_cow_vram";     # Non-contiguous 16-token virtual-memory state pages in $tier1_vram
__cachee_state_quant_mode__ <- "fp8_int8_int4_nf4_group";  # Per-slot/layer quantization kernels across any SlotSpec
__cachee_state_offload_dma__<- "dual_stream_vram_dram";    # Async CUDA copy stream for OffloadedCache lookahead prefetch
__cachee_rope_guard__       <- "strict_tail_crop_only";    # Enforce tail-only crop on RoPE slots & CheckpointRing on SSM/Linear
```

---

## 2. Asymptotic & Hardware-Realized Complexity Matrix

| Caching Workload | Conventional Bottleneck | `CacheEngine` Kernel & Hardware Strategy | Realized Time | Realized Space / Savings |
| :--- | :--- | :--- | :---: | :--- |
| **`$@lru_cache` / `cachetools` Hit & Evict** | GIL-locked `OrderedDict` nodes; linear TTL scans; mutex contention | Contiguous `RobinHoodHashMap` + pooled `DoublyLinkedList` / frequency buckets + hierarchical TTL timing wheel | $\Theta(1)$ hit/miss/evict | Zero per-node `malloc` headers (`DsaSlabPool`) |
| **Persistent `DiskCache` / `FanoutCache`** | Single-file SQLite write lock bottleneck | `shards = 8` hash-partitioned SQLite WAL stores + `$tier5_storage` file streaming (`read = true`) + tag index | $O(1)$ sharded ops; atomic `transact()` | Multi-GB out-of-core w/ bounded RAM (`cull`) |
| **HTTP Caching (`CachedSession`)** | Synchronous network stalls + redundant re-parsing | Canonical `(method, url, headers, body)` digest + `from_cache`/`expires` fast path + `only_if_cached` short-circuit | $O(1)$ local hit | Zero network RTT on warm hit |
| **Distributed Cache (`aiocache` / Redis / Memcached)** | Sequential per-key `await` RTT storms | Pipelined `multi_get` / `multi_set` coalesced iovec batching + `DcvbfSerializer` / `MsgPackSerializer` | $O(1 \cdot \text{RTT})$ batch | Single TCP frame for $K$ keys |
| **Autoregressive Sequence & State Steps** | $O(N^2)$ prefix recomputation or per-step dynamic tensor reallocation | `StaticCache`, `PagedStateCache`, `LatentStateCache` (DeepSeek), `LinearDeltaStateCache` (Kimi Linear), `SsmRecurrentCache` (Mamba/RWKV) | $O(1)$–$O(N)$ per step ($O(1)$ for SSM/Delta) | Up to $93\%$ VRAM reduction (`MLA` latent) or constant $O(1)$ context state (`SSM`/`Delta`) |
| **Paged / Quantized / Offloaded Model State** | Contiguous `max_seq_len` pre-alloc wastes $>60\%$ VRAM; long-context OOM | Non-contiguous `PagedStateCache` blocks (COW prefix fork) + fused `FP8`/`INT8`/`INT4`/`NF4` group quant + dual-stream DMA offload | $O(1)$ block lookup + overlap hide | **$2\text{–}4\times$ state compression**; **$>95\%$ VRAM utilization** |

---

## 3. General-Purpose, Disk, HTTP & Distributed Cache Subsystem (`GeneralCacheEngine`)

```vetra
$struct: CacheEngineConfig {
    uint64  max_entries;              # None (unbounded) or bounded capacity >= 1
    float64 default_ttl_sec;          # Positive expiration duration for TTLCache / DiskCache / Redis
    uint32  fanout_shards;            # Default 8 shards for FanoutCache ($tier5_storage)
    uint32  state_page_tokens;        # Canonical 16-token block size for PagedStateCache
    uint8   default_quant_bits;       # 16 (FP16/BF16), 8 (FP8/INT8), or 4 (INT4/NF4)
    bool    enforce_bpe_delimiter;    # Verify clean \n or <|im_end|>\n boundary before prefix state commit
    bool    strict_rope_tail_crop;    # Disallow unsafe middle-slice edits on RoPE-tagged tensor slots
}
```

* **`LruPolicyKernel` / `LfuPolicyKernel` / `TtlTimingWheelKernel` / `FifoAndRandomKernel`:** Powers `$@cache`, `$@lru_cache`, `$@cached_property`, `LRUCache`, `LFUCache`, `TTLCache`, `TLRUCache`, `FIFOCache`, `RRCache`, `call_unwrapped` (`$_wrapped_$`), and `keys::{hashkey, methodkey, typedkey}` over zero-header `DsaSlabPool` slots.
* **`FanoutDiskCacheEngine` (`diskcache` Parity):** Hash-sharded SQLite WAL + blob stores in `$tier5_storage`, atomic `transact()` (`incr`/`decr`), tag index (`evict(tag)`), `cull()`, `check()`, `volume()`, `stats()`.
* **`HttpCacheInterceptorEngine` (`requests-cache` Parity):** Session & global interception (`CachedSession`, `install_cache`, `uninstall_cache`, `cache_disabled`, `only_if_cached`, `CachedResponseMeta`, `delete`).
* **`AsyncDistributedCacheEngine` (`aiocache` Parity):** Pipelined `ASYNC` coroutines over `SimpleMemoryCache`, `RedisCache`, `MemcachedCache` with `JsonSerializer`, `PickleSerializer`, `MsgPackSerializer`, and `DcvbfSerializer`.

---

## 4. Generalized AI Model State & Paged Execution Subsystem (`AiModelStateCacheEngine`)

### 4.1 `GeneralizedSlotDescriptor` & Architecture-Specific Kernels

All AI model caches compile arbitrary per-layer `LayerCacheSpec` declarations into **`GeneralizedSlotDescriptor`** entries inside **`AiModelStateCacheEngine`** (`$vmem.$tier1_vram`), supporting any tensor rank (`1D`..`8D`) and any state transition semantics:

* **`LatentStateKernel` (`MLA` — DeepSeek-V2 / V3 / R1):** Caches low-rank compressed joint latent sequence states `c_latent` `(B, S, latent_rank)` independently from decoupled rotary positional embeddings `rope_state` `(B, 1, S, rope_dim)` using per-slot `QuantSpec` (`FP8` / `BF16`).
* **`LinearDeltaAndMobaKernel` (`Kimi Linear` / `DeltaNet` & `Kimi MoBA`):** Executes in-place gated delta fast-weight matrix state updates `delta_matrix` `(B, H, D, D)` (`DeltaRuleUpdate`) + rolling short convolution buffers `conv_buf` + block-sparse centroid router indexes (`BlockSparseIndex` for Mixture-of-Block-Attention `MoBA`), paired with `StateCheckpointRing` for `.crop()` rollback.
* **`SsmRecurrentAndCheckpointKernel` (`Mamba` / `Mamba-2` / `S4` / `RWKV` / `RetNet` / `Griffin` / `xLSTM`):** Manages fixed-shape recurrent hidden states `ssm_h` (`InPlaceStateTransition`) + rolling convolution state `conv_state` (`RingOverwrite`), recording checkpoints at configurable `checkpoint_stride` intervals so speculative decoding rollbacks (`crop(-k)`) restore prior states in $O(1)$.
* **`HybridHeterogeneousRouter` (`Jamba` / `Zamba` / `Nemotron-H` & Custom Hybrids):** Dispatches per-layer calls dynamically across heterogeneous slot mixtures (full sequence projections, sliding-window groups, compressed latents, delta-rule matrices, Mamba SSMs, and static cross-modal encoder buffers).
* **`DiffusionTimestepCacheKernel` (`DiT` / `U-Net` / `DeepCache`):** Caches static `CFG` conditioning tensors (`WriteOnceStatic`) and timestep-indexed skip/attention feature tensors across denoising iterations.
* **`StaticCacheKernel` & `DynamicCacheKernel`:** Pre-allocated static `$tier1_vram` slabs (zero allocation for CUDA Graphs / JIT) or dynamically growing per-layer projection lists with $O(1)$ tail `crop(max_length)`, beam search reorder (`batch_repeat_interleave`, `batch_select_indices`, `reorder_cache`), and `from_legacy_cache` / `to_legacy_cache`.
* **`PagedStateCacheKernel` (`vLLM` PagedAttention Parity):** Splits growable sequence slots of ANY rank/dtype into fixed `P = 16`-token non-contiguous physical pages in `$tier1_vram` mapped via `Arr[uint32:max_blocks]`, supporting zero fragmentation and Copy-on-Write (`COW`) shared prompt prefixes.
* **`QuantizedStateKernel` & `OffloadedStateKernel`:** Packs newly updated state tensors into `FP8` / `INT8` / `INT4` / `NF4` (`QuantizedCache`) or asynchronously streams cold layers `$tier1_vram <-> $tier2_dram` over overlapping CUDA DMA engines (`OffloadedCache`).

### 4.2 Safety & Correctness Verifiers

1. **BPE Delimiter Check (`enforce_bpe_delimiter`):** Validates clean prefix termination (`\n` or `<|im_end|>\n`) before prefix state reuse.
2. **Concurrent In-Place Mutation Ownership:** Enforces exclusive write access on mutable state handles; parallel workers must use `clone()` (`deepcopy`) or COW `PagedStateCache` blocks.
3. **RoPE & Recurrent Rollback Guard (`strict_rope_tail_crop`):** Rejects arbitrary interior slicing on `PosEncodingKind::RoPE` slots while routing `crop()` on SSM/Delta layers through `StateCheckpointRing`.

---

## 5. Formal Engine State Machine (`$stmac: "CacheEngineExecutionFSM"`)

Complies strictly with [`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md) — every `$state_*` is declared individually inside `$state:: $struct: { ... };`, supporting `Any -> Any` (`* -> *`) transitions:

```vetra
$stmac: "CacheEngineExecutionFSM" {

    $state:: $struct: {
        $state_ready_lookup {
            uint64 active_entries;
            uint64 hit_count;
            uint64 miss_count;
        }
        $state_evicting_or_expiring {
            uint8  policy_id;             # 0=LRU, 1=LFU, 2=TTL, 3=TLRU, 4=FIFO, 5=RR
            uint64 victim_count;
        }
        $state_model_prefill {
            uint64 prefix_tokens;
            bool   bpe_boundary_ok;
        }
        $state_model_step {
            uint64 current_seq_len;
            uint32 active_layer_idx;
        }
        $state_model_cropped {
            uint64 cropped_to_len;        # Tail slice or CheckpointRing rollback offset
        }
        $state_dma_or_dist_wait {
            uint64 handle_token;          # $handle token for OffloadedCache DMA / disk / Redis
            uint8  backend_tier;
        }
        $state_bypassed {
            uint64 bypassed_calls;        # call_unwrapped() or session.cache_disabled()
        }
        $state_fault {
            uint32 error_code;            # CacheError E14600..E14699
            uint64 sequence_pos;
        }
    };

    $stdef: $n = 8;

    $stvar: {
        uint64 max_capacity_items_or_tokens;
        uint8  active_quant_bits;         # 16, 8, or 4
        bool   is_model_state_mode;
    }

    $stmtd: {
        $mtd: is_full() -> bool {
            $ret $cslf.max_capacity_items_or_tokens > 0u64 &&
                 $state_ready_lookup.active_entries >= $cslf.max_capacity_items_or_tokens;
        }
        $mtd: validate_state_crop(new_len: uint64, cur_len: uint64) -> bool {
            $ret new_len <= cur_len;
        }
    }

    $stev: {
        ev_lookup(hit: bool);
        ev_insert_full;
        ev_evict_complete;
        ev_model_begin_prefill(tokens: uint64, delim_ok: bool);
        ev_model_update_step(layer: uint32);
        ev_model_crop(new_len: uint64);
        ev_async_offload_or_net(token: uint64, tier: uint8);
        ev_intr_done;
        ev_enter_bypass;
        ev_exit_bypass;
        ev_reset;
        ev_fault(code: uint32);
    }

    $stinit: $state_ready_lookup;
    $stend:  $state_fault;

    $sthooks: {
        $on_enter($state_model_prefill) {
            if (!$state_model_prefill.bpe_boundary_ok) { $trigger(ev_fault(14605u32)); }
        }
        $on_enter($state_model_cropped) {
            if (!$cslf.validate_state_crop($state_model_cropped.cropped_to_len, $state_model_step.current_seq_len)) {
                $trigger(ev_fault(14606u32)); # ERR_CACHE_ROPE_SLICE_CORRUPTION
            }
        }
        $on_timeout($state_dma_or_dist_wait, 15000ms) {
            $trigger(ev_fault(14608u32)); # ERR_CACHE_BACKEND_TIMEOUT
        }
    }

    $stgph: {
        $state_ready_lookup        -> $state_ready_lookup        on ev_lookup if (hit == true);
        $state_ready_lookup        -> $state_evicting_or_expiring on ev_insert_full;
        $state_evicting_or_expiring -> $state_ready_lookup       on ev_evict_complete;

        $state_ready_lookup        -> $state_model_prefill       on ev_model_begin_prefill if (delim_ok == true);
        $state_model_prefill       -> $state_fault               on ev_model_begin_prefill else;
        $state_model_prefill       -> $state_model_step          on ev_model_update_step;
        $state_model_step          -> $state_model_step          on ev_model_update_step;
        $state_model_step          -> $state_model_cropped       on ev_model_crop;
        $state_model_cropped       -> $state_model_step          on ev_model_update_step;

        $state_ready_lookup        -> $state_dma_or_dist_wait    on ev_async_offload_or_net;
        $state_model_step          -> $state_dma_or_dist_wait    on ev_async_offload_or_net;
        $state_dma_or_dist_wait    -> $state_model_step          on ev_intr_done if (is_model_state_mode == true);
        $state_dma_or_dist_wait    -> $state_ready_lookup        on ev_intr_done else;

        $state_ready_lookup        -> $state_bypassed            on ev_enter_bypass;
        $state_bypassed            -> $state_ready_lookup        on ev_exit_bypass;

        *                          -> $state_fault               on ev_fault;
        *                          -> $state_ready_lookup        on ev_reset;
        *                          -> *                          on ev_reset; # Any -> Any cache engine reset
    }

    $sterr: {
        on_invalid_event: fallback -> $state_fault;
    }
}
```
