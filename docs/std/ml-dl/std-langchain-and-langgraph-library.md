# STANDARD AGENTIC CHAINS, RAG & STATEFUL MULTI-AGENT GRAPH LIBRARY SPECIFICATION (`$std::langchain` & `$std::langgraph`)

- **NOTE**: Member #7 of the **`std-dl`** Standard Library Package ([`std-deep-learning-library.md`](std-deep-learning-library.md), `$default` scope via `$std::langchain`, `$std::langgraph`, `$std::dl::agent`). Provides exhaustive native Vetra parity with **Python `LangChain` (LCEL `Runnable` composition, Messages, Prompts, Structured Outputs, Tools, Loaders, Splitters, Embeddings, VectorStores, Hybrid Retrievers, Chains, Memory)** and **`LangGraph` (Pregel `StateGraph`, Typed Reducers & Channels, `Send` Map-Reduce, `Command` Edgeless Control Flow, `interrupt()` Human-in-the-Loop, Time-Travel Checkpointers, Cross-Thread `BaseStore`, Multi-Mode Streaming, `ToolNode`, ReAct, Supervisor, and Swarm Multi-Agent Architectures)**.
- **NOTE**: Backed by `AgentGraphEngine` ([`agentic-chain-and-graph-engine.md`](../../engines/agentic-chain-and-graph-engine.md)) and paired with [`modern-agent-orchestration-engines.md`](../../engines/modern-agent-orchestration-engines.md) + [`std-agent-orchestrators-rewoo-codeact-library.md`](std-agent-orchestrators-rewoo-codeact-library.md) (`$std::rewoo`, `$std::codeact`, `$std::agent_orch::hybrid`), bridges cleanly to `$std::cache` ([`std-cache-library.md`](../cache/std-cache-library.md)) for cached embeddings & model prefix states, [`flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md) for `$pl` stage fusion, and `E14700..E14799` error handling.
- **NOTE**: All conventions strictly follow **`$xxx`** standards: `$struct` + `$impl` + `$cls` composition, Rule `R3-1` (implicit `$cslf` receiver in `$impl` methods, zero explicit `self` params), square-bracket arrays `Arr[T:N]`, `$vmem` tier placement, `COMPUTE` / `ASYNC` / `SYNC-GATE` classes, and v2 `$stmac` (`$state:: $struct:` + `* -> *`).

---

## Table of Contents

1. [Sub-Namespace Architecture, Hyper-Async Model & `AgentError` Band (`E14700..E14799`)](#1-sub-namespace-architecture-hyper-async-model--agenterror-band-e14700e14799)
2. [LangChain Runnable Protocol & LCEL Composition (`$std::langchain::runnable`)](#2-langchain-runnable-protocol--lcel-composition-stdlangchainrunnable)
3. [Messages, Prompts, Chat Models & Structured Output Parsers (`messages`, `prompts`, `models`, `output_parsers`)](#3-messages-prompts-chat-models--structured-output-parsers-messages-prompts-models-output_parsers)
4. [Tools, Toolkits, RAG Pipeline & Conversation Memory (`tools`, `rag`, `memory`)](#4-tools-toolkits-rag-pipeline--conversation-memory-tools-rag-memory)
5. [LangGraph `StateGraph`, Channels, `Send`, `Command` & Human-in-the-Loop (`$std::langgraph`)](#5-langgraph-stategraph-channels-send-command--human-in-the-loop-stdlanggraph)
6. [Checkpointers, Time-Travel, `BaseStore` & Prebuilt Multi-Agent Systems (`checkpoint`, `store`, `prebuilt`)](#6-checkpointers-time-travel-basestore--prebuilt-multi-agent-systems-checkpoint-store-prebuilt)
7. [Export Declarations (`$export`) & End-to-End Worked Examples](#7-export-declarations-export--end-to-end-worked-examples)

---

## 1. Sub-Namespace Architecture, Hyper-Async Model & `AgentError` Band (`E14700..E14799`)

| Sub-Namespace | Ecosystem Parity | Primary Types & Operations |
| :--- | :--- | :--- |
| **`$std::langchain::runnable`** | `langchain_core.runnables` | `Runnable[I, O]`, `RunnableSequence` (`\|`), `RunnableParallel`, `RunnablePassthrough`, `RunnableLambda`, `RunnableBranch`, `RunnableEach`, `RunnableBinding`, `RunnableConfig` |
| **`$std::langchain::messages`** | `langchain_core.messages` | `BaseMessage`, `SystemMessage`, `HumanMessage`, `AIMessage` (`tool_calls`, `usage_metadata`), `ToolMessage`, `RemoveMessage`, `AIMessageChunk`, `trim_messages`, `filter_messages`, `merge_message_runs` |
| **`$std::langchain::prompts`** | `langchain_core.prompts` | `PromptTemplate`, `ChatPromptTemplate`, `MessagesPlaceholder`, `FewShotChatMessagePromptTemplate`, `SemanticSimilarityExampleSelector`, `MaxMarginalRelevanceExampleSelector` |
| **`$std::langchain::models`** | `langchain_core.language_models` | `BaseChatModel`, `ChatResponse`, `.bind_tools()`, `.with_structured_output[T]()` |
| **`$std::langchain::output_parsers`** | `langchain_core.output_parsers` | `StrOutputParser`, `JsonOutputParser`, `StructOutputParser[T]`, `XMLOutputParser`, `YamlOutputParser`, `OutputFixingParser`, `RetryWithErrorOutputParser` |
| **`$std::langchain::tools`** | `langchain_core.tools` | `$@tool`, `BaseTool`, `StructuredTool`, `ToolCall`, `ToolException`, `InjectedToolArg`, `InjectedState`, `InjectedStore`, `InjectedToolCallId` |
| **`$std::langchain::rag`** | `langchain` + `langchain_text_splitters` + `langchain_community` | `Document`, Document Loaders, Text Splitters, `Embeddings`, `CacheBackedEmbeddings`, `VectorStore`, Retrievers, RAG Chains |
| **`$std::langchain::memory`** | `langchain_core.chat_history` | `BaseChatMessageHistory`, `InMemoryChatMessageHistory`, `RunnableWithMessageHistory`, `ConversationBufferWindowMemory`, `ConversationSummaryBufferMemory` |
| **`$std::langgraph::graph`** | `langgraph.graph` | `StateGraph`, `MessageGraph`, `CompiledStateGraph`, `START`, `END`, `add_node`, `add_edge`, `add_conditional_edges`, `compile` |
| **`$std::langgraph::channels`** | `langgraph.channels` & `graph.message` | `LastValue`, `BinaryOperatorAggregate`, `add_messages`, `Topic`, `EphemeralValue`, `UntrackedValue`, `IsLastStep`, `RemainingSteps` |
| **`$std::langgraph::types`** | `langgraph.types` | `Send(node, arg)`, `Command { update, goto, resume, graph }`, `interrupt(payload)`, `Interrupt`, `StreamMode`, `StateSnapshot` |
| **`$std::langgraph::checkpoint`** | `langgraph.checkpoint` | `BaseCheckpointSaver`, `InMemorySaver`, `SqliteSaver`, `AsyncSqliteSaver`, `PostgresSaver`, `AsyncPostgresSaver`, `VetraVmemCheckpointer` |
| **`$std::langgraph::store`** | `langgraph.store` | `BaseStore`, `InMemoryStore`, `PostgresStore` (`put`, `get`, `search`, `delete`, namespace hierarchical indexing) |
| **`$std::langgraph::prebuilt`** | `langgraph.prebuilt` & `langgraph_supervisor` / `swarm` | `create_react_agent`, `ToolNode`, `tools_condition`, `ValidationNode`, `create_supervisor`, `create_swarm`, `create_handoff_tool` |

### 1.1 Hyper-Async Execution Classes & Error Band

* **`COMPUTE`:** Pure prompt template rendering, `RunnablePassthrough`, deterministic message filtering/trimming (`trim_messages`), HNSW local search, `add_messages` reducer evaluation, and `StateGraph` compilation.
* **`ASYNC` (`*_async` / `$handle[...]`):** `ainvoke`, `abatch`, `astream`, `astream_events`, remote `BaseChatModel` calls, parallel `ToolNode` / `Send` fan-out on `$deque[work_steal]`, `AsyncSqliteSaver`/`AsyncPostgresSaver`, and multi-agent handoffs.
* **`SYNC-GATE`:** Atomic Pregel superstep channel commit, `interrupt()` durable checkpoint freeze, and WAL/PostgreSQL transaction durability barriers inside `AgentGraphEngine`.

```vetra
@error_band("E14700..E14799")
$enum: AgentError : uint32 {
    ERR_AGENT_RECURSION_LIMIT           <- 14700u32, # Superstep count exceeded config.recursion_limit (default 25)
    ERR_AGENT_GRAPH_INTERRUPT           <- 14701u32, # Execution paused cleanly at HITL interrupt() barrier
    ERR_AGENT_INVALID_CONCURRENT_UPDATE <- 14702u32, # Multiple nodes wrote to single-writer LastValue channel
    ERR_AGENT_TOOL_EXECUTION            <- 14703u32, # ToolException raised inside ToolNode
    ERR_AGENT_STRUCTURED_PARSE_FAILED   <- 14704u32, # Schema validation failed after OutputFixing/Retry exhausted
    ERR_AGENT_CHECKPOINT_NOT_FOUND      <- 14705u32, # Missing thread_id or checkpoint_id in time-travel replay
    ERR_AGENT_TOOL_TIMEOUT              <- 14706u32, # Node/tool execution exceeded configured deadline
    ERR_AGENT_UNKNOWN_GRAPH_NODE        <- 14707u32, # Edge or Command::goto targeted nonexistent node
    ERR_AGENT_GRAPH_CYCLE_UNREACHABLE   <- 14708u32, # Invalid StateGraph topology without START/reachable path
    ERR_AGENT_FALLBACKS_EXHAUSTED       <- 14709u32  # Primary runnable and all .with_fallbacks() failed
}
```

---

## 2. LangChain Runnable Protocol & LCEL Composition (`$std::langchain::runnable`)

Every component (prompt, model, parser, retriever, chain, compiled graph) implements `$trait: Runnable[I, O]`:

```vetra
$struct: RunnableConfig {
    Option[$str]       run_name;
    $list[$str]        tags;
    $dict[$str, Value] metadata;
    $dict[$str, Value] configurable; # Holds thread_id, checkpoint_id, model overrides, store handles
    uint32             recursion_limit;  # Default 25
    Option[uint32]     max_concurrency;
}

$trait: Runnable[I, O] {
    $mtd: "invoke"(I input, Option[RunnableConfig] config <- None) -> Result[O, AgentError];
    $mtd: "ainvoke"(I input, Option[RunnableConfig] config <- None) -> $handle[Result[O, AgentError]];
    $mtd: "batch"($list[I] inputs, Option[RunnableConfig] config <- None) -> Result[$list[O], AgentError];
    $mtd: "abatch"($list[I] inputs, Option[RunnableConfig] config <- None) -> $handle[Result[$list[O], AgentError]];
    $mtd: "stream"(I input, Option[RunnableConfig] config <- None) -> StreamIter[Result[O, AgentError]];
    $mtd: "astream"(I input, Option[RunnableConfig] config <- None) -> AsyncStream[Result[O, AgentError]];
    $mtd: "astream_events"(I input, Option[RunnableConfig] config <- None) -> AsyncStream[StreamEvent];
    $mtd: "astream_log"(I input, Option[RunnableConfig] config <- None) -> AsyncStream[RunLogPatch];
}
```

### 2.1 LCEL Combinators & Resilience Wrappers

| Construct | Behavior & Vetra Execution |
| :--- | :--- |
| **`RunnableSequence` (`a \| b \| c`)** | Composes outputs sequentially; `LcelPipeFusionCompiler` fuses adjacent pure steps into single `$pl` stages. |
| **`RunnableParallel` (`$dict { "k1": r1, "k2": r2 }`)** | Executes branches concurrently on `$deque[work_steal]` over shared input and returns structured map. |
| **`RunnablePassthrough` + `.assign(...)`** | Forwards input unchanged or merges dynamically computed fields alongside existing dict keys. |
| **`RunnableLambda(fn)` & `RunnableEach(bound)`** | Wraps arbitrary Vetra `$fn` / `$lambda` closures or maps a runnable elementwise over input `$list[I]`. |
| **`RunnableBranch([(cond, r), ...], default_r)`** | Evaluates predicate conditions sequentially and routes to first matching runnable branch. |
| **`.bind(...)` & `.with_config(...)`** | Partially binds kwargs (e.g. `stop <- ["\n"]`, `tools <- [...]`) or attaches default `RunnableConfig`. |
| **`.with_fallbacks(fallbacks)` & `.with_retry(...)`** | Automatic provider failover chain and exponential backoff w/ jitter on transient failures. |
| **`.configurable_fields(...)` / `.configurable_alternatives(...)`** | Swap hyperparameters or entire model/retriever implementations dynamically via `config.configurable`. |

---

## 3. Messages, Prompts, Chat Models & Structured Output Parsers (`messages`, `prompts`, `models`, `output_parsers`)

* **Typed Messages (`BaseMessage` hierarchy):**
  - `SystemMessage { content, id }`, `HumanMessage { content, id }`, `AIMessage { content, tool_calls: $list[ToolCall], usage_metadata, response_metadata, id }`, `ToolMessage { content, tool_call_id, name, status, id }`, `RemoveMessage { id }`, and stream delta `AIMessageChunk` (supports `+` delta concatenation!).
  - Utilities: **`trim_messages`** (token-budget window keeping `"first"`/`"last"` system prompt integrity), **`filter_messages`** (include/exclude by type/name/id), and **`merge_message_runs`** (coalesces consecutive same-role messages).
* **Prompt Templates & Few-Shot Selectors:**
  - `PromptTemplate::from_template(...)`, `ChatPromptTemplate::from_messages(...)`, `MessagesPlaceholder("history", optional <- true)`, `FewShotChatMessagePromptTemplate`, `SemanticSimilarityExampleSelector`, `MaxMarginalRelevanceExampleSelector`.
* **Chat Models & Output Parsers:**
  - `BaseChatModel`: Supports `bind_tools(tools, tool_choice <- "auto", parallel_tool_calls <- true)` and **`with_structured_output[T: StructSchema](method <- "json_schema" | "function_calling")`** returning typed Vetra `$struct` `T` directly.
  - Parsers: `StrOutputParser`, `JsonOutputParser`, `StructOutputParser[T]` *(Pydantic parity)*, `XMLOutputParser`, `YamlOutputParser`, `OutputFixingParser`, `RetryWithErrorOutputParser`.

---

## 4. Tools, Toolkits, RAG Pipeline & Conversation Memory (`tools`, `rag`, `memory`)

### 4.1 Tools & State/Store Injection (`$std::langchain::tools`)

* **`$@tool`** & **`StructuredTool::from_function(...)`**: Decorates any documented Vetra `$fn` to auto-generate JSON/struct parameter schemas for LLM tool calling, supporting synchronous `COMPUTE` and `ASYNC` tools (`return_direct <- true`, `handle_tool_error <- true`, artifact tuple `(content, artifact)`).
* **Hidden Runtime Injections (hidden from LLM JSON schema, injected cleanly by `ToolNode`):**
  - `InjectedToolArg` — arbitrary caller/runtime secret or DB connection handle
  - `InjectedState` — injects current LangGraph graph state snapshot
  - `InjectedStore` — injects cross-thread long-term `BaseStore`
  - `InjectedToolCallId` — injects exact `tool_call_id` for emitting matching `ToolMessage`.

### 4.2 Retrieval-Augmented Generation (`$std::langchain::rag`) & Memory (`$std::langchain::memory`)

* **Documents, Loaders & Splitters:** `Document { page_content: $str, metadata: $dict[$str, Value], id: Option[$str] }`; `TextLoader`, `PdfLoader`, `CsvLoader`, `JsonLoader`, `MarkdownLoader`, `WebBaseLoader`, `DirectoryLoader`; `RecursiveCharacterTextSplitter`, `MarkdownHeaderTextSplitter`, `SemanticChunker`.
* **Embeddings & Stores:** `Embeddings` trait + **`CacheBackedEmbeddings`** (backed by `$std::cache` in `$tier2_dram` / `$tier5_storage`), `VectorStore` (`add_documents`, `similarity_search`, `similarity_search_with_score`, **`max_marginal_relevance_search`** (`MMR`), `as_retriever`).
* **Retrievers & Composite RAG Chains:**
  - `MultiQueryRetriever` (LLM query rewriting fan-out), `ContextualCompressionRetriever` (cross-encoder/LLM reranker), **`EnsembleRetriever`** (`BM25Retriever` + Dense Vector `RRF`), `ParentDocumentRetriever`, `SelfQueryRetriever` (LLM metadata filter synthesis).
  - `create_stuff_documents_chain`, `create_retrieval_chain`, `create_history_aware_retriever`.
* **Conversation Memory:** `InMemoryChatMessageHistory`, `RunnableWithMessageHistory`, `ConversationBufferWindowMemory`, `ConversationSummaryBufferMemory`.

---

## 5. LangGraph `StateGraph`, Channels, `Send`, `Command` & Human-in-the-Loop (`$std::langgraph`)

Unlike DAG-only chains, LangGraph models cyclic, branching, multi-actor stateful computations using the **Pregel Bulk Synchronous Parallel (BSP)** model (`StateGraph`):

```vetra
$struct: StateGraph($_state_struct) {
    $dict[$str, NodeFn]            nodes;
    $list[($str, $str)]            edges;             # Includes START and END sentinel edges
    $dict[$str, ConditionalRouter] conditional_edges;
    $dict[$str, ChannelReducer]    channels;
}

$impl: StateGraph {
    $static $fn: "new"() -> StateGraph[$_state_struct];
    $mtd: "add_node"($str name, $lambda action, Option[RetryPolicy] retry <- None) -> &mut StateGraph[$_state_struct];
    $mtd: "add_edge"($str src, $str dst) -> &mut StateGraph[$_state_struct];
    $mtd: "add_conditional_edges"($str src, $lambda path_fn, Option[$dict[$str, $str]] path_map <- None) -> &mut StateGraph[$_state_struct];
    $mtd: "compile"(
        Option[BaseCheckpointSaver] checkpointer <- None,
        Option[BaseStore]           store <- None,
        $list[$str]                 interrupt_before <- [],
        $list[$str]                 interrupt_after <- []
    ) -> Result[CompiledStateGraph[$_state_struct], AgentError];
}

$cls: StateGraph(*args, **kwargs) {
    $struct: StateGraph($_state_struct);
    $impl:   StateGraph;
}
```

### 5.1 State Channel Reducers & Special Meta-Channels

| Channel / Reducer | Semantics |
| :--- | :--- |
| **`LastValue[T]`** | Default channel; retains most recent write per superstep (errors if >1 parallel node writes concurrently). |
| **`BinaryOperatorAggregate[T, Op]`** | Combines multiple parallel writes in one superstep deterministically via associative reducer `$lambda(old, new) -> merged`. |
| **`add_messages`** | Deduplicates and updates `$list[BaseMessage]` by `msg.id`; automatically removes messages matching `RemoveMessage(id)`. |
| **`Topic[T]`**, **`EphemeralValue[T]`**, **`UntrackedValue[T]`** | Pub-sub history stream (`Topic`), single-step transient value (`EphemeralValue`), and uncheckpointed scratch state (`UntrackedValue`). |
| **`IsLastStep` & `RemainingSteps`** | Injected metadata indicating whether `current_superstep + 1 >= recursion_limit` for graceful termination before `ERR_AGENT_RECURSION_LIMIT`. |

### 5.2 Dynamic Fan-Out (`Send`), Edgeless Control (`Command`), `interrupt()` & Streaming Modes

* **`Send(node: $str, arg: Value)`:** Returned from `add_conditional_edges` to spawn $K$ dynamic parallel branch executions on the next superstep (Map-Reduce agent pattern).
* **`Command { update: Option[StatePatch], goto: Option[Variant[$str, $list[$str]]], resume: Option[Value], graph: Option[$str] }`:** Allows any node to both update state channels and dynamically route (`goto <- "next_node"` / `END`), jump to parent graph (`graph <- Command::PARENT`), or supply human input (`resume <- ...`).
* **`interrupt(payload: Value) -> Value`:** Suspends execution cleanly inside any node (`interrupt_before` / `interrupt_after` or programmatic `interrupt()`), persists full state to checkpointer, and seamlessly injects the human response upon `graph.invoke(Command { resume: answer }, config)`.
* **Multi-Mode Streaming (`StreamMode`):** Supports single or simultaneous streaming of `"values"` (full state), `"updates"` (per-node state deltas), `"messages"` (token-by-token `AIMessageChunk` + metadata), `"custom"` (`StreamWriter`), and `"debug"`, with nested `subgraphs <- true`.

---

## 6. Checkpointers, Time-Travel, `BaseStore` & Prebuilt Multi-Agent Systems (`checkpoint`, `store`, `prebuilt`)

### 6.1 Checkpointers, Time-Travel & Long-Term Memory (`BaseStore`)

* **Checkpointers (`BaseCheckpointSaver`):** `InMemorySaver` (dev/tests), `SqliteSaver` & `AsyncSqliteSaver` (local persistent WAL), `PostgresSaver` & `AsyncPostgresSaver` (production distributed), and Vetra-native **`VetraVmemCheckpointer`** (sub-microsecond Copy-on-Write `$tier2_dram`/`$tier4_zram` checkpoints).
* **Time-Travel & State Editing:**
  - `compiled.get_state(config) -> StateSnapshot` *(current values, `next` pending nodes, active `tasks` & `interrupts`, `config`)*
  - `compiled.get_state_history(config) -> $list[StateSnapshot]` *(reverse-chronological checkpoint lineage)*
  - `compiled.update_state(config, values, as_node <- None) -> RunnableConfig` *(forks a brand-new `checkpoint_id` branch to replay/rewind execution from any prior step without mutating history).*
* **Cross-Thread Long-Term `BaseStore`:** `InMemoryStore` & `PostgresStore` supporting namespaced (`namespace: $tuple[$str...]`, `key: $str`) persistent memories across independent `thread_id` sessions (`put`, `get`, semantic vector `search`, `delete`).

### 6.2 Prebuilt Single- & Multi-Agent Patterns (`$std::langgraph::prebuilt`)

* **`ToolNode(tools, handle_tool_errors <- true)`** & **`tools_condition`**: Executes all `AIMessage.tool_calls` concurrently on `$deque[work_steal]`, populates `InjectedState` / `InjectedStore` / `InjectedToolCallId`, and wraps exceptions cleanly into `ToolMessage(status <- "error")`.
* **`create_react_agent(model, tools, checkpointer <- None, store <- None, state_modifier <- None, response_format <- None)`**: Complete cyclic Reasoning + Acting agent graph with optional structured final response (`response_format`), pre-model trim hooks, and HITL tool interrupts.
* **`create_supervisor(agents, model, prompt, output_mode <- "last_message")`** & **`create_swarm(agents, default_active_agent)` + `create_handoff_tool(agent_name, description)`**: Prebuilt hierarchical Supervisor routing and decentralized Peer-to-Peer Agent Swarm handoffs built cleanly over `Command(goto, graph <- Command::PARENT)`.

---

## 7. Export Declarations (`$export`) & End-to-End Worked Examples

### 7.1 Worked Example 1 — LCEL Hybrid RAG Chain

```vetra
use std::langchain::prompts::ChatPromptTemplate;
use std::langchain::runnable::{ RunnableParallel, RunnablePassthrough };
use std::langchain::output_parsers::StrOutputParser;

$var: ChatPromptTemplate prompt = ChatPromptTemplate::from_messages([
    ("system", "Answer concisely using context:\n{context}"),
    ("human", "{question}")
]);

$var: auto rag_chain = (
    RunnableParallel { "context": ensemble_retriever | format_docs, "question": RunnablePassthrough::new() }
    | prompt
    | chat_model.with_fallbacks([backup_model])
    | StrOutputParser::new()
);

$var: $str answer = rag_chain.invoke("How does PagedStateCache prevent fragmentation?")?;
```

### 7.2 Worked Example 2 — Cyclic Stateful LangGraph Agent with HITL `interrupt()`, ToolNode & Time-Travel

```vetra
use std::langgraph::graph::{ StateGraph, START, END };
use std::langgraph::channels::add_messages;
use std::langgraph::types::{ Command, interrupt };
use std::langgraph::checkpoint::VetraVmemCheckpointer;
use std::langgraph::prebuilt::{ ToolNode, tools_condition };

$struct: AgentState {
    @reducer(add_messages)
    $list[BaseMessage] messages;
    uint32             step_count;
}

$@tool
$fn: "query_prod_metrics"($str service_name) -> $str {
    $var: Value approval = interrupt($dict { "confirm_query": service_name });
    $ret "Metrics for " + service_name + " (approved=" + approval.to_str() + "): p99=12ms";
}

$fn: "agent_node"(AgentState state) -> $dict[$str, Value] {
    $var: AIMessage reply = model_with_tools.invoke(state.messages)?;
    $ret $dict { "messages": [reply], "step_count": state.step_count + 1u32 };
}

$var: StateGraph[AgentState] workflow = StateGraph::new();
workflow.add_node("agent", agent_node)
        .add_node("tools", ToolNode::new([query_prod_metrics]))
        .add_edge(START, "agent")
        .add_conditional_edges("agent", tools_condition)
        .add_edge("tools", "agent");

$var: auto app = workflow.compile(checkpointer <- Some(VetraVmemCheckpointer::new()))?;
$var: RunnableConfig cfg = RunnableConfig { configurable: $dict { "thread_id": "ops-42" }, recursion_limit: 25u32 };

# 1. Runs until interrupt() pauses cleanly before executing sensitive tool
app.invoke($dict { "messages": [HumanMessage::new("Check checkout latency")] }, Some(cfg));

# 2. Resume with human approval -> completes cycle & emits final AIMessage
$var: AgentState result = app.invoke(Command { resume: Some(Value::from(true)) }, Some(cfg))?;
```

### 7.3 Export Manifest

```vetra
$export namespace "$std::langchain" {
    $export: runnable, messages, prompts, models, output_parsers, tools, rag, memory;
    $export: Runnable, RunnableConfig, RunnableSequence, RunnableParallel, RunnablePassthrough, RunnableLambda, RunnableBranch, RunnableEach;
    $export: BaseMessage, SystemMessage, HumanMessage, AIMessage, ToolMessage, RemoveMessage, AIMessageChunk, trim_messages, filter_messages, merge_message_runs;
    $export: ChatPromptTemplate, PromptTemplate, MessagesPlaceholder, StrOutputParser, JsonOutputParser, StructOutputParser;
    $export: Document, RecursiveCharacterTextSplitter, CacheBackedEmbeddings, VectorStore, EnsembleRetriever, ContextualCompressionRetriever;
    $export: tool, StructuredTool, InjectedState, InjectedStore, InjectedToolArg, InjectedToolCallId, RunnableWithMessageHistory;
}

$export namespace "$std::langgraph" {
    $export: graph, channels, types, checkpoint, store, prebuilt;
    $export: StateGraph, MessageGraph, CompiledStateGraph, START, END;
    $export: LastValue, BinaryOperatorAggregate, add_messages, Topic, EphemeralValue, UntrackedValue, IsLastStep, RemainingSteps;
    $export: Send, Command, interrupt, StreamMode, StateSnapshot, AgentError;
    $export: InMemorySaver, SqliteSaver, AsyncSqliteSaver, PostgresSaver, AsyncPostgresSaver, VetraVmemCheckpointer;
    $export: InMemoryStore, PostgresStore, create_react_agent, ToolNode, tools_condition, create_supervisor, create_swarm, create_handoff_tool;
}
```

