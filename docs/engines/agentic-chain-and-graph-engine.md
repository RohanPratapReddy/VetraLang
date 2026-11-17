# END-TO-END HIGH-SPEED AGENTIC CHAIN & STATEFUL GRAPH ENGINE SPECIFICATION (`AgentGraphEngine`)

- **NOTE**: This specification defines Vetra's native **Agentic Chain & Stateful Graph Execution Engine (`AgentGraphEngine`)**, providing zero-allocation LCEL runnable pipe fusion (`LcelPipeFusionCompiler`), Pregel/Bulk Synchronous Parallel (BSP) stateful cyclic graph execution (`PregelBspSuperstepEngine`), Copy-on-Write `$vmem` time-travel checkpointing (`VetraVmemCheckpointer`), SIMD HNSW + BM25 Hybrid Retrieval-Augmented Generation (`HybridRagIndexEngine`), and deterministic Human-in-the-Loop interrupt/resume gates powering **`$std::langchain`** and **`$std::langgraph`** ([`std-langchain-and-langgraph-library.md`](../std/ml-dl/std-langchain-and-langgraph-library.md)).
- **NOTE**: Bridges cleanly without duplication to [`modern-agent-orchestration-engines.md`](modern-agent-orchestration-engines.md) (`RewooDagCompilerEngine`, `CodeActSandboxEngine`, `InterleavedToolReasoningEngine`, `EventActorHandoffEngine`, and 3-Layer Hybrid Skeleton+Brain orchestrator), [`flowchart-parser-engine.md`](flowchart-parser-engine.md) (`$pl` / `$pipeline` stages & `$deque[work_steal]`), [`cache-engine.md`](cache-engine.md) (`$std::cache::state` model state caching & `CacheBackedEmbeddings`), and [`database-engine.md`](database-engine.md) (`SqliteSaver` / `PostgresSaver` / `HNSW` page stores).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__agce_*__`)** execute **before** AST compilation and runtime step `0` per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Internal engine members strictly use **`$_`**, **`_$`** , **`$_..._$`** anti-dunder sigils.
- **NOTE**: Every `$stmac` state machine adheres to the 12-component v2 format ([`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md)), with each `$state_*` declared individually inside `$state:: $struct: { ... };` (`E4001`) and supporting `Any -> Any` (`* -> *`) transitions.

---

## 1. Engine Position, Pipeline Architecture & Phase-0 `__agce_*__` Initialization

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__agce_*__)<br/>Pre-boot LCEL Fusion, Pregel BSP Arenas, COW $vmem Checkpoints & HNSW Index"]
    LCEL["LcelAndRagEngine<br/>Pipe Fusion Compiler | Parallel Fan-Out | HNSW + BM25 RRF Retrieval"]
    PREGEL["PregelGraphEngine<br/>Plan -> Execute ($deque[work_steal]) -> Channel Reducers -> Checkpoint"]
    CTRL["Dynamic Control & HITL<br/>Send() Map-Reduce | Command(goto/update) | interrupt() Suspend/Resume"]
    MUX["Multi-Mode StreamMux<br/>values | updates | messages (token) | custom | debug + subgraphs"]
    VMEM["Vetra $vmem Hierarchy<br/>$tier0_cache <-> $tier1_vram <-> $tier2_dram <-> $tier4_zram <-> $tier5_storage"]

    P0 --> LCEL --> VMEM
    P0 --> PREGEL --> CTRL --> MUX --> VMEM
```

### 1.1 Phase-0 Top-Level Engine Startup Controls (`__agce_*__`, Pre-AST & Pre-Step 0)

```vetra
# Top-level Phase-0 Engine Scope ONLY (strictly forbidden inside $fn / $cls / $struct / $export)
__agce_lcel_jit__      <- "pipe_fusion_pl_stage";     # Fuse a | b | c RunnableSequence chains into zero-alloc $pl stages
__agce_pregel_bsp__    <- "superstep_cow_worksteal";  # Pregel BSP barrier over per-core Chase-Lev work-stealing deques
__agce_ckpt_cow_vmem__ <- "sub_us_zram_sqlite_pg";    # Copy-on-Write $tier2_dram/$tier4_zram/$tier5_storage checkpoints
__agce_tool_sandbox__  <- "parallel_async_toolnode";  # Concurrent sandboxed ToolNode execution w/ schema verification
__agce_rag_hnsw_rrf__  <- "simd_hnsw_bm25_rrf60";     # SIMD AVX-512 HNSW dense + BM25 sparse Reciprocal Rank Fusion
__agce_stream_mux__    <- "5mode_subgraphs_ring";     # Lock-free $chan_ring multiplexing values/updates/messages/custom/debug
__agce_interrupt_gate__<- "hitl_durable_suspend";     # Durable $handle suspension for interrupt() + Command::resume
__agce_swarm_router__  <- "supervisor_handoff_zero";  # Zero-copy Command::PARENT + handoff message routing
```

---

## 2. Asymptotic & Hardware-Realized Complexity Matrix

| Agentic / Graph Workload | Python LangChain / LangGraph Bottleneck | `AgentGraphEngine` Kernel & Hardware Strategy | Realized Time | Realized Space / Gain |
| :--- | :--- | :--- | :---: | :--- |
| **LCEL Chain Invocation (`a \| b \| c`)** | Deep nested Python coroutine & pydantic wrapper stack ($50\text{–}200\;\mu\text{s}$/hop overhead) | `LcelPipeFusionCompiler`: fuses static sequences & `RunnableParallel` branches into contiguous `$pl` pipeline stages | **$< 200\;\text{ns}$ / hop** | Zero intermediate dict allocations |
| **Pregel Superstep State Channels** | `copy.deepcopy` cloning full message/state dicts every step; Python GIL serialization | `PregelBspSuperstepEngine`: immutable Copy-on-Write `$vmem` channel slices + atomic `BinaryOperatorAggregate` reducers | **$\Theta(\Delta)$ per step** (`COW`) | Zero duplicate immutable message copies |
| **Time-Travel Checkpointing (`get_state` / `update_state`)** | Heavy JSON/Pickle serialization to disk every node transition | `VetraVmemCheckpointer`: structural page delta snapshot in `$tier2_dram`/`$tier4_zram` + async `$tier5_storage` SQLite/Postgres flush | **$< 1\;\mu\text{s}$ snapshot** | Delta-compressed page deltas |
| **Parallel Tools (`ToolNode`) & Map-Reduce (`Send`)** | `asyncio.gather` task object allocation + single-thread tool CPU blocking | `$deque[work_steal]` + `SendBatchDispatcher` dispatching all independent tool calls and `Send(node, arg)` branches in parallel | **$O(\max_i T_i)$ critical path** | Per-worker `$tier0_cache` scratchpads |
| **Hybrid RAG Retrieval (`BM25` + Vector + Rerank)** | Unindexed Python numpy loops + full serialization between retriever & reranker | SIMD `HNSW` / `IVF-PQ` in `$vmem` + inverted `BM25` + Reciprocal Rank Fusion (`RRF`) + `CacheBackedEmbeddings` | **$O(\log N)$ ANN + $O(K)$ RRF** | Zero-copy `Document` slice views |

---

## 3. LangChain Runnable & RAG Subsystem (`LcelAndRagEngine`)

```vetra
$struct: AgentGraphEngineConfig {
    uint64 recursion_limit;           # Default 25 supersteps (maps LangGraph Config recursion_limit)
    uint64 max_concurrency;           # Bounded parallel Runnable.batch / Send fanout
    uint64 rrf_k_constant;            # Default 60 for EnsembleRetriever Reciprocal Rank Fusion
    bool   enable_lcel_stage_fusion;  # Compile RunnableSequence into $pl zero-copy pipeline stages
    bool   enable_cow_checkpoints;    # Enable sub-microsecond Vmem COW snapshots on superstep barrier
    bool   sandbox_tool_execution;    # Enforce capability/schema guards before ToolNode invocation
}
```

### 3.1 `LcelPipeFusionCompiler`

Compiles composable runnables directly into deterministic Vetra execution graphs:
* **`RunnableSequence` (`|` pipe operator):** Eliminates intermediate dictionary allocations between pure transforms (`PromptTemplate | BaseChatModel | StrOutputParser`).
* **`RunnableParallel` & `RunnablePassthrough::assign`:** Fans out independent branches concurrently onto `$deque[work_steal]` and merges typed fields atomically.
* **`RunnableBranch`, `RunnableLambda`, `RunnableEach`, `RunnableBinding`:** Supports predicate routing, `.with_fallbacks([...])` automatic fault failover, `.with_retry(stop_after_attempt, exponential_jitter)` backoff, `.bind_tools(...)`, `.with_structured_output[T]`, `.configurable_fields(...)`, and `.configurable_alternatives(...)`.

### 3.2 `HybridRagIndexEngine`

* **Ingestion & Splitting:** Streaming document loaders (`TextLoader`, `PdfLoader`, `CsvLoader`, `JsonLoader`, `MarkdownLoader`, `WebBaseLoader`, `DirectoryLoader`) feeding SIMD-accelerated text splitters (`RecursiveCharacterTextSplitter`, `MarkdownHeaderTextSplitter`, `SemanticChunker`).
* **Embeddings, VectorStore & Hybrid Reranking:** Pairs `CacheBackedEmbeddings` (backed by `$std::cache::disk` / `memory`) with SIMD HNSW/IVF-PQ `VectorStore` (`similarity_search`, Maximum Marginal Relevance `MMR`), `EnsembleRetriever` (`BM25Retriever` + Dense `RRF`), `MultiQueryRetriever`, `ParentDocumentRetriever`, `SelfQueryRetriever`, and `ContextualCompressionRetriever`.

---

## 4. LangGraph Pregel/BSP Stateful Graph, Checkpoint & Multi-Agent Subsystem (`PregelGraphEngine`)

### 4.1 Pregel Bulk Synchronous Parallel (BSP) Superstep Loop

Every compiled `StateGraph` executes in deterministic atomic **Supersteps**:
1. **`Plan` Phase:** Identifies active nodes subscribed to updated state channels (or triggered directly via `START` edges, `add_conditional_edges`, `Send`, or `Command::goto`). Checks `recursion_limit` and `RemainingSteps` / `IsLastStep`.
2. **`Execute` Phase:** Runs all selected nodes in the current superstep concurrently on `$deque[work_steal]`, each reading an **immutable Copy-on-Write view** of pre-step channels. Pure graph transitions use `COMPUTE`; LLM inference, network tools, and external I/O use `ASYNC` (`$handle[...]`).
3. **`Update` & `Checkpoint` Phase:** Deterministically reduces all emitted channel writes via registered channel semantics:
   - **`LastValue`:** Single write per superstep (conflict raises `ERR_AGENT_INVALID_CONCURRENT_UPDATE`).
   - **`BinaryOperatorAggregate`:** Associative parallel reduction (e.g. list append, set union, sum).
   - **`add_messages`:** Message-ID deduplication, in-place message update by matching `id`, and **`RemoveMessage(id)`** deletion handling.
   - **`Topic` / `EphemeralValue` / `UntrackedValue`:** Pub-sub accumulated log, single-step transient channel cleared at barrier, and non-checkpointed scratchpad channel.

### 4.2 Dynamic Control Flow, Human-in-the-Loop, Checkpointing & Streaming

* **Dynamic Map-Reduce (`Send(node, arg)`):** Conditional edge functions emit `$list[Send]` to dynamically spawn arbitrary numbers of worker subgraph/node instances with independent per-branch state payloads, synchronized cleanly at the next BSP superstep reducer.
* **Edgeless Routing (`Command { update, goto, resume, graph }`):** Nodes return `Command` to atomically mutate state channels and route directly to target node(s) — or bubble upward across nested subgraphs via `graph <- Command::PARENT`.
* **Human-in-the-Loop (`interrupt(payload)`):** Freezes the graph mid-node at a durable `SYNC-GATE` checkpoint (`VetraVmemCheckpointer` / `SqliteSaver` / `PostgresSaver`), returning control to the caller cleanly (`$state_interrupted`). Resumes idempotently when reinvoked with `Command { resume <- user_input }` on the same `thread_id`.
* **Time-Travel Checkpointing & Long-Term `BaseStore`:** `get_state(config)`, `get_state_history(config)` (full ancestor chain with `checkpoint_id`), and `update_state(config, values, as_node)` allowing deterministic state editing and fork-replay from any historical superstep; paired with namespace-scoped cross-thread `BaseStore` (`put`, `get`, semantic `search`, `delete`).
* **Multi-Mode Stream Multiplexer (`StreamMode`):** Emits typed chunks over `$chan_ring` across any combination of `"values"`, `"updates"`, `"messages"` (token-by-token `AIMessageChunk` streaming), `"custom"`, and `"debug"`, with recursive `subgraphs <- true` attribution.

---

## 5. Formal Engine State Machine (`$stmac: "AgentGraphPregelFSM"`)

Complies strictly with [`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md) — every `$state_*` is declared individually inside `$state:: $struct: { ... };`, supporting `Any -> Any` (`* -> *`) transitions and 64-byte cache-line packing:

```vetra
$stmac: "AgentGraphPregelFSM" {

    $state:: $struct: {
        $state_graph_idle {
            uint64 thread_id_hash;
            uint64 last_checkpoint_id;
        }
        $state_pregel_planning {
            uint32 superstep_idx;
            uint32 active_node_count;
        }
        $state_executing_nodes_and_tools {
            uint32 in_flight_workers;
            uint64 send_fanout_count;
            bool   is_parallel_toolnode;
        }
        $state_channel_reducing_and_ckpt {
            uint32 channel_writes_count;
            uint64 delta_bytes_written;
        }
        $state_interrupted_hitl {
            uint64 interrupt_id;          # Paused via interrupt() awaiting Command::resume
            uint64 durable_ckpt_id;
        }
        $state_streaming_flush {
            uint8  active_stream_mask;    # bitmask: values|updates|messages|custom|debug
            uint64 emitted_chunks;
        }
        $state_completed {
            uint32 total_supersteps;
            uint64 elapsed_ns;
        }
        $state_fault {
            uint32 error_code;            # AgentError E14700..E14799
            uint32 failing_node_id;
        }
    };

    $stdef: $n = 8;

    $stvar: {
        uint32 recursion_limit;
        uint32 current_superstep;
        bool   has_checkpointer;
        bool   subgraphs_streaming;
    }

    $stmtd: {
        $mtd: over_recursion_limit() -> bool {
            $ret $cslf.current_superstep >= $cslf.recursion_limit;
        }
        $mtd: reset_run_counters() -> void {
            current_superstep <- 0u32;
        }
    }

    $stev: {
        ev_start_invoke(thread_hash: uint64);
        ev_nodes_scheduled(count: uint32, send_count: uint64);
        ev_superstep_workers_done(writes: uint32);
        ev_interrupt_triggered(intr_id: uint64, ckpt_id: uint64);
        ev_command_resume(ckpt_id: uint64);
        ev_stream_tick(mask: uint8);
        ev_ckpt_committed;
        ev_command_end;
        ev_abort(err_code: uint32, node_id: uint32);
        ev_reset_graph;
    }

    $stinit: $state_graph_idle;
    $stend:  $state_completed, $state_fault;

    $sthooks: {
        $on_enter($state_pregel_planning) {
            if ($cslf.over_recursion_limit()) {
                $trigger(ev_abort(14700u32, 0u32)); # ERR_AGENT_RECURSION_LIMIT
            }
        }
        $on_enter($state_channel_reducing_and_ckpt) {
            current_superstep <- current_superstep + 1u32;
        }
        $on_transition($state_graph_idle -> $state_pregel_planning) {
            reset_run_counters();
        }
        $on_timeout($state_executing_nodes_and_tools, 60000ms) {
            $trigger(ev_abort(14706u32, 0u32)); # ERR_AGENT_TOOL_TIMEOUT
        }
    }

    $stgph: {
        $state_graph_idle               -> $state_pregel_planning          on ev_start_invoke;
        $state_pregel_planning          -> $state_executing_nodes_and_tools on ev_nodes_scheduled;
        $state_pregel_planning          -> $state_completed                on ev_command_end;
        $state_executing_nodes_and_tools-> $state_channel_reducing_and_ckpt on ev_superstep_workers_done;
        $state_executing_nodes_and_tools-> $state_interrupted_hitl         on ev_interrupt_triggered;
        $state_interrupted_hitl         -> $state_pregel_planning          on ev_command_resume;
        $state_channel_reducing_and_ckpt-> $state_streaming_flush          on ev_stream_tick;
        $state_channel_reducing_and_ckpt-> $state_pregel_planning          on ev_ckpt_committed;
        $state_streaming_flush          -> $state_pregel_planning          on ev_ckpt_committed;

        *                               -> $state_fault                    on ev_abort;
        *                               -> $state_graph_idle               on ev_reset_graph;
        *                               -> *                               on ev_reset_graph; # Any -> Any recovery reset
    }

    $sterr: {
        on_invalid_event: fallback -> $state_fault;
    }
}
```

