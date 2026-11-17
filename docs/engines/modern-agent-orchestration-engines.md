# MODERN AGENT ORCHESTRATION ENGINES SPECIFICATION (`AgentOrchestrationEngines`)

- **NOTE**: This specification defines Vetra's five core **Modern Agent Orchestration Engines** and the production **3-Layer "Skeleton + Brain" Hybrid Engine (`LangGraph + ReWOO + CodeAct`)**, replacing legacy unconstrained ReAct text-scratchpad `while` loops with deterministic stateful cyclic graphs, native RL-trained interleaved reasoning + parallel tool calls, upfront DAG compilation (`ReWOO` / `LLMCompiler`), sandboxed executable code actions (`CodeAct`), and event-driven multi-agent handoffs. Powers **`$std::agent_orch`** ([`std-agent-orchestrators-rewoo-codeact-library.md`](../std/ml-dl/std-agent-orchestrators-rewoo-codeact-library.md)) and complements [`agentic-chain-and-graph-engine.md`](agentic-chain-and-graph-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__maoe_*__`)** execute **before** AST compilation and runtime step `0` per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Internal engine members strictly use **`$_`**, **`_$`** , **`$_..._$`** anti-dunder sigils.
- **NOTE**: Every `$stmac` state machine adheres to the 12-component v2 format ([`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md)), with each `$state_*` declared individually inside `$state:: $struct: { ... };` (`E4001`) and supporting `Any -> Any` (`* -> *`) transitions.

---

## Table of Contents

1. [Why Pure ReAct Was Replaced as the Macro-Orchestrator & How It Survives Today](#1-why-pure-react-was-replaced-as-the-macro-orchestrator--how-it-survives-today)
2. [The 5 Core Engines Powering Modern Agent Orchestrators & Comparison Matrix](#2-the-5-core-engines-powering-modern-agent-orchestrators--comparison-matrix)
3. [Engine Architectural Shifts: ReAct vs. Stateful Graph vs. ReWOO DAG vs. CodeAct Sandbox](#3-engine-architectural-shifts-react-vs-stateful-graph-vs-rewoo-dag-vs-codeact-sandbox)
4. [Production 3-Layer "Skeleton + Brain" Hybrid Engine (`LangGraph + ReWOO + CodeAct`)](#4-production-3-layer-skeleton--brain-hybrid-engine-langgraph--rewoo--codeact)
5. [Formal Engine State Machine (`$stmac: "HybridSkeletonBrainOrchestratorFSM"`)](#5-formal-engine-state-machine-stmac-hybridskeletonbrainorchestratorfsm)

---

## 1. Why Pure ReAct Was Replaced as the Macro-Orchestrator & How It Survives Today

In classic ReAct (2022–2023), agents ran inside an unstructured `while` loop prompting the LLM to emit alternating `Thought -> Action -> Observation` strings into a linear text scratchpad. That architecture encountered four severe production bottlenecks:

1. **Sequential Latency & Token Bloat:** Every single tool invocation required a complete LLM round-trip, repeatedly re-sending the entire growing scratchpad.
2. **Brittle Text Parsing:** Extracting `Action:` and `Action Input:` with regular expressions broke frequently on nested JSON payloads and multi-line strings.
3. **Myopic Planning:** Choosing only one local action ahead trapped agents in repetitive failure loops with zero global dependency planning.
4. **No Native State Persistence:** Crashing on step `14` of a `15`-step ReAct loop destroyed the entire execution history with no checkpoint or replay.

**How ReAct Survives Today (Macro vs. Micro):** ReAct was **demoted from the macro-orchestrator to a bounded micro-node**. Modern orchestrators use a deterministic `StatefulGraphEngine`, `RewooDagCompilerEngine`, or `EventActorHandoffEngine` at the top level, while individual graph nodes can optionally run a short, bounded `2`-to-`3` step native interleaved tool-calling ReAct subloop to resolve localized ambiguity.

### 1.1 Phase-0 Top-Level Engine Startup Controls (`__maoe_*__`, Pre-AST & Pre-Step 0)

```vetra
# Top-level Phase-0 Engine Scope ONLY (strictly forbidden inside $fn / $cls / $struct / $export)
__maoe_graph_pregel__    <- "pregel_cow_ckpt_v1";     # Deterministic StatefulGraphEngine w/ per-superstep checkpoints
__maoe_interleaved_think__<- "native_think_parallel"; # Hardware batching of <think> + parallel structured tool schemas
__maoe_rewoo_dag_wave__  <- "topo_wave_placeholder";  # Resolve #E1/#E2/#E3 ReWOO & LLMCompiler DAG waves w/ 0 LLM calls
__maoe_codeact_sandbox__ <- "ast_wasm_e2b_microvm";   # Isolated AST/WASM/E2B-Docker Python/Vetra/Bash execution sandbox
__maoe_actor_handoff__   <- "sliced_ctx_event_bus";   # Zero-copy actor mailbox & filtered context handoff router
__maoe_hybrid_skeleton__ <- "langgraph_rewoo_codeact";# Enable 3-Layer Skeleton+Brain fusion + self-heal retry <= 3
```

---

## 2. The 5 Core Engines Powering Modern Agent Orchestrators & Comparison Matrix

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__maoe_*__)<br/>Boot Pregel Checkpoints, ReWOO Wave Pool, CodeAct Sandbox & Actor Router"]
    E1["1. StatefulGraphEngine<br/>LangGraph / LlamaIndex Workflows / PydanticAI"]
    E2["2. InterleavedToolReasoningEngine<br/>Claude 4 / o3-o4 / Gemini 2.5-3 / DeepSeek-R1"]
    E3["3. RewooDagCompilerEngine<br/>ReWOO / LLMCompiler (#E1..#Ek Waves)"]
    E4["4. CodeActSandboxEngine<br/>smolagents / OpenHands / Claude Code"]
    E5["5. EventActorHandoffEngine<br/>OpenAI Agents SDK / AutoGen v0.4 / CrewAI Flows"]
    HYB["3-Layer Hybrid Skeleton + Brain<br/>LangGraph Skeleton + ReWOO Parallel I/O + CodeAct Compute"]

    P0 --> E1 --> HYB
    P0 --> E2 --> HYB
    P0 --> E3 --> HYB
    P0 --> E4 --> HYB
    P0 --> E5 --> HYB
```

| Engine Architecture | Primary Mechanism | Latency / Cost | Determinism & Control | Representative Frameworks | Vetra Engine Kernel |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **Classic ReAct** *(Legacy)* | Sequential `Thought -> 1 Action -> Observation` text loop | High (`1` LLM call per action) | Low (LLM owns entire loop) | Legacy LangChain `AgentExecutor` | Bounded micro-node fallback |
| **Stateful Graph / Pregel** | Checkpointed state machine with cyclic nodes & edges | Medium (parallel branches) | **High** (explicit transition edges) | `LangGraph`, `PydanticAI` Graphs, `LlamaIndex Workflows`, `CrewAI Flows` | `StatefulGraphEngine` |
| **Plan-and-Execute / Compiler** | Upfront DAG planning (`#E1`, `#E2`) + parallel wave execution + solver/replanner | **Low** (`2` LLM calls total: Planner + Solver) | Medium-High (structured plan) | `LLMCompiler`, `ReWOO`, `BabyAGI`-style planners | `RewooDagCompilerEngine` |
| **CodeAct** | Agent writes & runs multi-step Python/Vetra/Bash in a sandbox | **Low** (`1` turn runs loops/APIs) | Medium (sandboxed execution) | Hugging Face `smolagents` (`CodeAgent`), `OpenHands`, `Claude Code` | `CodeActSandboxEngine` |
| **Native Interleaved Tool Loop** | RL-trained internal `<think>` + parallel JSON tool schemas | Medium (batched tool calls) | Medium (schema-constrained) | Anthropic Tool Runner (`Claude 4`), OpenAI Agents SDK (`o3`/`o4`), `Gemini 2.5/3`, `DeepSeek-R1` | `InterleavedToolReasoningEngine` |
| **Event-Driven Actor / Handoffs** | Lightweight actors & filtered-slice triage/supervisor handoffs | Low-Medium | High (typed event channels) | OpenAI Agents SDK, `AutoGen v0.4`, `CrewAI Flows` | `EventActorHandoffEngine` |

### 2.1 Engine Deep-Dive Contracts

1. **`StatefulGraphEngine`:** Represents workflows via a typed schema (`TypedDict` / `$struct`), explicit nodes, deterministic `add_conditional_edges`, Human-in-the-Loop `interrupt()`, and automatic per-superstep checkpointing (`InMemorySaver` / `VetraVmemCheckpointer`) for crash recovery and time-travel replay.
2. **`InterleavedToolReasoningEngine`:** Moves reasoning inside model weights via `<think>` blocks paired with native structured parallel JSON tool calls; dispatches multiple independent calls concurrently in a single turn.
3. **`RewooDagCompilerEngine` (`ReWOO` & `LLMCompiler`):** An upfront **Planner** emits all dependent tool steps at once using symbolic variable placeholders (`#E1`, `#E2`, `#E3`); a zero-LLM **Wave Executor** resolves dependency levels concurrently (`asyncio` / `$deque[work_steal]`) and substitutes outputs; a **Solver** synthesizes the final response in **2 total LLM calls** (or triggers a **Replanner** edge if a task fails).
4. **`CodeActSandboxEngine` (`smolagents` / OpenHands / Claude Code):** Treats executable Python / Vetra / Bash as the unified action space. Loops, conditionals, filtering, aggregations, `try/except`, and composition (`plot_chart(clean_data(fetch_sql(query)))`) stay in sandbox RAM instead of bloating context tokens across multiple JSON round-trips; enforces AST allowlists (`__builtins__` restrictions), WASM bounds, or ephemeral Docker / `E2B` MicroVM isolation.
5. **`EventActorHandoffEngine`:** Replaces monolithic prompts with lightweight event-driven actors passing filtered context slices across triage/specialist boundaries.

---

## 3. Engine Architectural Shifts: ReAct vs. Stateful Graph vs. ReWOO DAG vs. CodeAct Sandbox

### 3.1 Shift 1: Classic `react_agent_loop` vs. Typed Stateful Cyclic Graph

| Property | Classic `react_agent_loop` (`while` + Regex) | Stateful Cyclic Graph (`StateGraph[AgentState]`) |
| :--- | :--- | :--- |
| **State Storage** | Unstructured mutable `scratchpad: str` (lost on crash) | Typed schema `AgentState { messages: Annotated[list, add_messages] }` + automatic per-node Checkpointer |
| **Tool Parsing & Call** | Brittle regex `r"Action:\s*(\w+)\nAction Input:\s*(.*)"` -> 1 sequential call | Native `.bind_tools([get_weather])` + `ToolNode` executing parallel tool calls automatically |
| **Control Boundary** | Ad-hoc string match (`"Final Answer:" in llm_response`) | Explicit edges `START -> "agent"`, `add_conditional_edges("agent", tools_condition)`, `"tools" -> "agent"` |

### 3.2 Shift 2: `RewooDagCompilerEngine` (`4` LLM Calls -> `2` LLM Calls)

Given *"Compare the revenue of Apple and Microsoft and calculate their ratio"*:
* **ReAct:** `4` sequential LLM calls (`Think -> Apple -> Think -> Microsoft -> Think -> Ratio -> Answer`).
* **ReWOO (`execute_rewoo_dag`):**
  1. **Planner (LLM Call #1):** Emits `#E1 = search_revenue[Apple]`, `#E2 = search_revenue[Microsoft]`, `#E3 = math_ratio[#E1, #E2]`.
  2. **DAG Executor (0 LLM Calls):** Parses `#E\d+` dependencies. **Wave 1** launches `#E1` (`391.0`) and `#E2` (`245.1`) concurrently; **Wave 2** substitutes values into `math_ratio[391.0, 245.1]` -> `#E3 = 1.6`.
  3. **Solver (LLM Call #2):** Generates final response from `{'#E1': 391.0, '#E2': 245.1, '#E3': 1.6}`.

### 3.3 Shift 3: `CodeActSandboxEngine` (`smolagents` `CodeAgent`) & Engine Selection Matrix

In a latency comparison across `['us-east', 'eu-west', 'ap-south', 'us-west']` calling `get_server_latency(region)` to return regions `< 100ms` sorted fastest-to-slowest:
* **JSON Tool Calling:** Forces multiple multi-turn JSON round-trips passing raw payloads back and forth through the context window.
* **CodeAct (`1` Single Turn):** Generates one Python/Vetra loop (`for r in regions: ms = get_server_latency(region=r); ...; final_answer(fast_regions)`) producing `[('us-east', 42.5), ('us-west', 55.1), ('ap-south', 89.2)]` inside the sandbox.

* **When to Choose Which Engine:**
  - **Stateful Graph (`LangGraph`):** Strict workflow guardrails, Human-in-the-Loop approvals, and checkpointed session persistence.
  - **Plan-and-Execute / `ReWOO` / `LLMCompiler`:** Predictable multi-step dependencies prioritizing minimal latency and token cost.
  - **`CodeAct`:** Loops, data transformations, math, API composition, and file/system manipulation.

---

## 4. Production 3-Layer "Skeleton + Brain" Hybrid Engine (`LangGraph + ReWOO + CodeAct`)

```text
[START]
   |
   v
[1. ReWOO Planner Node (1st LLM Call)] -> emits #E1, #E2 DAG plan + sandbox script
   |
   v
[2. Parallel ReWOO Worker Node (0 LLM Calls)] -> resolves #E1, #E2 concurrently via async wave
   |
   v  (Optional HITL interrupt_before gate for user approval/edit of script)
[3. CodeAct Sandbox Node] -> executes script against evidence["#E1"], evidence["#E2"] in RAM
   |
   +--- (If code_error & retries < 3) ---> Self-Heal Loop back to [1. ReWOO Planner Node]
   |
   v (If Success)
[4. Solver Node (2nd LLM Call)] ---------> synthesizes final answer -> [END]
```

* **Engine Isolation Options for `codeact_sandbox_node`:**
  1. **`AstRestrictedSandbox`** *(zero-overhead local mode)*: Pre-validates AST opcodes + exposes explicit allowlisted globals (`zip`, `round`, `len`, `sum`, `dict`) and typed `evidence`.
  2. **`WasmSandbox` / `E2B` / Docker MicroVM (`MicroVmSandbox`):** Hardware-isolated container sandbox (`ASYNC` `$handle[...]`) for untrusted generated shell/Python packages or filesystem mutations, combinable with an upfront Human-in-the-Loop `interrupt()` gate before execution.

---

## 5. Formal Engine State Machine (`$stmac: "HybridSkeletonBrainOrchestratorFSM"`)

Complies strictly with [`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md) — every `$state_*` is declared individually inside `$state:: $struct: { ... };`, supporting `Any -> Any` (`* -> *`) transitions and 64-byte cache-line packing:

```vetra
$stmac: "HybridSkeletonBrainOrchestratorFSM" {

    $state:: $struct: {
        $state_idle {
            uint64 thread_id_hash;
        }
        $state_rewoo_planning {
            uint32 retry_attempt;         # Incremented on CodeAct traceback self-heal loop
            bool   is_replan;
        }
        $state_rewoo_wave_executing {
            uint32 wave_index;
            uint32 ready_tasks_count;
            uint32 remaining_tasks_count;
        }
        $state_hitl_code_approval {
            uint64 interrupt_id;          # Optional pause before CodeAct executes generated code
        }
        $state_codeact_sandbox_running {
            uint8  sandbox_tier;          # 0=AST-Restricted, 1=WASM, 2=MicroVM (E2B/Docker)
            uint64 timeout_ms;
        }
        $state_solving_final {
            uint32 evidence_keys_count;
        }
        $state_completed {
            uint64 total_llm_calls;       # Optimal baseline = 2 (Planner + Solver)
        }
        $state_fault {
            uint32 error_code;            # ERR_AGENT_RECURSION_LIMIT / sandbox / timeout
            uint32 retries_exhausted;
        }
    };

    $stdef: $n = 8;

    $stvar: {
        uint32 max_retries;               # Canonical self-heal guardrail = 3
        uint32 current_retries;
        bool   require_hitl_before_codeact;
    }

    $stmtd: {
        $mtd: can_self_heal() -> bool {
            $ret $cslf.current_retries < $cslf.max_retries;
        }
        $mtd: reset_orchestrator() -> void {
            current_retries <- 0u32;
        }
    }

    $stev: {
        ev_start_task(thread_hash: uint64);
        ev_plan_ready(total_steps: uint32);
        ev_wave_complete(pending_left: uint32);
        ev_all_waves_resolved;
        ev_hitl_approved;
        ev_codeact_ok;
        ev_codeact_exception;
        ev_solver_done(llm_calls: uint64);
        ev_abort(code: uint32);
        ev_reset;
    }

    $stinit: $state_idle;
    $stend:  $state_completed, $state_fault;

    $sthooks: {
        $on_enter($state_rewoo_planning) {
            if ($state_rewoo_planning.is_replan) { current_retries <- current_retries + 1u32; }
        }
        $on_transition($state_idle -> $state_rewoo_planning) {
            reset_orchestrator();
        }
        $on_timeout($state_codeact_sandbox_running, 30000ms) {
            $trigger(ev_abort(14706u32));
        }
    }

    $stgph: {
        $state_idle                    -> $state_rewoo_planning          on ev_start_task;
        $state_rewoo_planning          -> $state_rewoo_wave_executing    on ev_plan_ready;
        $state_rewoo_wave_executing    -> $state_rewoo_wave_executing    on ev_wave_complete if (pending_left > 0u32);
        $state_rewoo_wave_executing    -> $state_hitl_code_approval      on ev_all_waves_resolved if (require_hitl_before_codeact == true);
        $state_rewoo_wave_executing    -> $state_codeact_sandbox_running on ev_all_waves_resolved else;
        $state_hitl_code_approval      -> $state_codeact_sandbox_running on ev_hitl_approved;
        $state_codeact_sandbox_running -> $state_solving_final           on ev_codeact_ok;
        $state_codeact_sandbox_running -> $state_rewoo_planning          on ev_codeact_exception if ($cslf.can_self_heal());
        $state_codeact_sandbox_running -> $state_fault                   on ev_codeact_exception else;
        $state_solving_final           -> $state_completed               on ev_solver_done;

        *                              -> $state_fault                   on ev_abort;
        *                              -> $state_idle                    on ev_reset;
        *                              -> *                              on ev_reset; # Any -> Any hybrid recovery reset
    }

    $sterr: {
        on_invalid_event: fallback -> $state_fault;
    }
}
```

