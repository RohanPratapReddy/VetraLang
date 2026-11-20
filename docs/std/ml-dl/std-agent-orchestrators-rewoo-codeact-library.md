# STANDARD MODERN AGENT ORCHESTRATION LIBRARY (`$std::agent_orch` / `$std::rewoo` / `$std::codeact` / `$std::smolagents`)

- **NOTE**: Member #8 of the **`std-dl`** Standard Library Package ([`std-deep-learning-library.md`](std-deep-learning-library.md), `$default` scope via `$std::agent_orch`, `$std::rewoo`, `$std::codeact`, `$std::smolagents`). Provides native Vetra implementations of **Plan-and-Execute / `ReWOO` & `LLMCompiler`** (`#E1`, `#E2`, `#E3` topological wave DAG compiler), **`CodeAct`** (`smolagents` `CodeAgent` / OpenHands / Claude Code sandboxed interpreter actions), **Native Interleaved `<think>` + Parallel Structured Tool Loops** (`Claude 4` / `o3`/`o4` / `Gemini 2.5/3` / `DeepSeek-R1`), **Event-Driven Actor Handoffs** (`OpenAI Agents SDK` / `AutoGen v0.4` / `CrewAI Flows`), **Bounded ReAct Micro-Node** comparison & adapter, and the production **3-Layer "Skeleton + Brain" Hybrid Architecture (`LangGraph + ReWOO + CodeAct`)**.
- **NOTE**: Backed by [`modern-agent-orchestration-engines.md`](../../engines/modern-agent-orchestration-engines.md) and composes directly atop [`std-langchain-and-langgraph-library.md`](std-langchain-and-langgraph-library.md) (`StateGraph`, `InMemorySaver` / `VetraVmemCheckpointer`, `interrupt()`, `$@tool`). Adheres strictly to `$struct` + `$impl` + `$cls` composition, Rule `R3-1` (implicit `$cslf` receiver, no explicit `self` param), `COMPUTE` / `ASYNC` / `SYNC-GATE` taxonomy, and v2 `$stmac`.

---

## Table of Contents

1. [Sub-Namespaces, Architecture Decision Guide & Bounded ReAct Micro-Node](#1-sub-namespaces-architecture-decision-guide--bounded-react-micro-node)
2. [Plan-and-Execute, `ReWOO` & `LLMCompiler` Upfront DAG Library (`$std::rewoo`)](#2-plan-and-execute-rewoo--llmcompiler-upfront-dag-library-stdrewoo)
3. [`CodeAct` Executable Action Library & Sandbox Tiers (`$std::codeact` / `$std::smolagents`)](#3-codeact-executable-action-library--sandbox-tiers-stdcodeact--stdsmolagents)
4. [Native Interleaved `<think>` Reasoning, Event-Driven Actor Handoffs & Classic ReAct Micro-Adapter](#4-native-interleaved-think-reasoning-event-driven-actor-handoffs--classic-react-micro-adapter)
5. [Complete 3-Layer "Skeleton + Brain" Hybrid Agent (`HybridSkeletonBrainAgent`) & Worked Examples](#5-complete-3-layer-skeleton--brain-hybrid-agent-hybridskeletonbrainagent--worked-examples)
6. [Export Manifest (`$export`)](#6-export-manifest-export)

---

## 1. Sub-Namespaces, Architecture Decision Guide & Bounded ReAct Micro-Node

| Sub-Namespace | Parity Ecosystem | Primary Components | Execution Class |
| :--- | :--- | :--- | :---: |
| **`$std::rewoo`** | `ReWOO` / `LLMCompiler` / Plan-and-Execute | `RewooPlanStep`, `RewooDagGraph`, `RewooPlanner`, `RewooWaveExecutor`, `RewooSolver`, `LLMCompilerReplanner` | `COMPUTE` (parse/DAG sort) + `ASYNC` (parallel waves) |
| **`$std::codeact`** (`$std::smolagents`) | HF `smolagents`, `OpenHands`, `Claude Code` | `CodeAgent`, `CodeActSandboxConfig`, `AstRestrictedSandbox`, `WasmSandbox`, `MicroVmSandbox` (`E2B`/`Docker`), `final_answer` | `COMPUTE` / `ASYNC` (`MicroVm`) + `SYNC-GATE` (`interrupt`) |
| **`$std::agent_orch::interleaved`** | Anthropic Tool Runner, OpenAI `o3`/`o4`, Gemini `2.5`/`3`, `DeepSeek-R1` | `InterleavedThinkingRunner`, `ThinkingBlock`, `BoundedReactMicroNode` (`max_steps <- 2..3`) | `ASYNC` |
| **`$std::agent_orch::actors`** | OpenAI Agents SDK, `AutoGen v0.4`, `CrewAI Flows` | `EventDrivenActorRouter`, `ActorMailbox`, `HandoffDescriptor`, `ContextSliceFilter` | `ASYNC` |
| **`$std::agent_orch::hybrid`** | Production 3-Layer `LangGraph + ReWOO + CodeAct` | `HybridAgentState`, `HybridSkeletonBrainAgent`, `rewoo_planner_node`, `rewoo_worker_node`, `codeact_sandbox_node`, `solver_node`, `route_after_codeact` | Combined (`PREGEL` + `WAVE` + `SANDBOX`) |

### 1.1 When to Select Which Orchestration Pattern

* **Stateful Graph (`$std::langgraph`):** Choose when workflows require strict deterministic guardrails, Human-in-the-Loop approvals, and checkpointed session persistence.
* **Plan-and-Execute / `ReWOO` / `LLMCompiler` (`$std::rewoo`):** Choose when tasks have predictable multi-step tool dependencies and you want to cut `N` LLM calls down to **`2` calls (Planner + Solver)**.
* **`CodeAct` (`$std::codeact` / `$std::smolagents`):** Choose when tasks need native loops, `if/else` branching, filtering, math aggregations, or API composition (`plot_chart(clean_data(fetch_sql(query)))`) without bloating context windows with raw JSON.
* **Hybrid "Skeleton + Brain" (`$std::agent_orch::hybrid`):** Combines LangGraph (Macro State, Fault Tolerance & Self-Healing), ReWOO (0-LLM Parallel I/O Waves), and CodeAct (Turing-Complete In-Memory Computation).

---

## 2. Plan-and-Execute, `ReWOO` & `LLMCompiler` Upfront DAG Library (`$std::rewoo`)

```vetra
$struct: RewooPlanStep {
    $str        var_name;             # Symbolic placeholder, e.g. "#E1", "#E2", "#E3"
    $str        tool_name;            # Target registered tool identifier
    $str        raw_args;             # Argument template referencing upstream #Ek placeholders
    $list[$str] dependencies;         # Extracted #Ek upstream variable names
}

$struct: RewooDagGraph {
    $list[RewooPlanStep] steps;
    $dict[$str, Value]   evidence;    # Resolved map: {"#E1": 391.0, "#E2": 245.1, "#E3": 1.6}
}

$impl: RewooDagGraph {
    $static $fn: "parse"(
        $str plan_text                # Matches r"(#E\d+)\s*=\s*(\w+)\[(.*?)\]"
    ) -> Result[RewooDagGraph, AgentError];

    $mtd: "execute_rewoo_dag_async"(
        &$dict[$str, AsyncToolFn] tools
    ) -> $handle[Result[$dict[$str, Value], AgentError]] {
        # Topological wave scheduler: finds all steps whose #Ek dependencies are in evidence,
        # substitutes resolved placeholder values, and runs each ready wave concurrently in $deque[work_steal].
        # Eliminates ALL intermediate LLM calls between waves.
    }
}

$cls: RewooDagGraph(*args, **kwargs) {
    $struct: RewooDagGraph;
    $impl:   RewooDagGraph;
}

$struct: RewooWaveExecutor {
    $dict[$str, AsyncToolFn] tools;
}

$impl: RewooWaveExecutor {
    $mtd: "run_waves_async"($str plan_text) -> $handle[Result[$dict[$str, Value], AgentError]];
}

$cls: RewooWaveExecutor(*args, **kwargs) { $struct: RewooWaveExecutor; $impl: RewooWaveExecutor; }

$struct: RewooPlanner { BaseChatModel planner_model; }
$struct: RewooSolver  { BaseChatModel solver_model; }
$struct: LLMCompilerReplanner { BaseChatModel replan_model; uint32 max_replans; }
```

* **Zero-Intermediate-Call Revenue Comparison Trace (`search_revenue[Apple]`, `search_revenue[Microsoft]`, `math_ratio[#E1, #E2]`):** Cutting `4` sequential ReAct LLM calls down to **`2` total calls** (`Planner` -> Wave 1 parallel `Apple = 391.0`, `Microsoft = 245.1` -> Wave 2 `math_ratio = 1.6` -> `Solver`), resolving `{'#E1': 391.0, '#E2': 245.1, '#E3': 1.6}` with zero intermediate LLM round-trips. `LLMCompilerReplanner` repairs failed sub-branches dynamically if an upstream tool errors.

---

## 3. `CodeAct` Executable Action Library & Sandbox Tiers (`$std::codeact` / `$std::smolagents`)

```vetra
$enum: SandboxIsolationTier : uint8 {
    AstRestricted <- 0u8,             # Local restricted AST + allowlisted __builtins__ (fast COMPUTE)
    WasmIsolated  <- 1u8,             # Memory-safe WASM module isolate
    MicroVmE2B    <- 2u8              # E2B / Docker ephemeral container sandbox (full bash/python)
}

$struct: CodeActSandboxConfig {
    SandboxIsolationTier isolation;
    uint64               timeout_ms;
    $list[$str]          allowed_builtins; # e.g., ["zip", "round", "len", "sum", "dict", "sorted"]
    bool                 require_hitl_approval;
}

$struct: CodeAgent {
    BaseChatModel        model;
    $dict[$str, ToolFn]  tools;       # Exposed directly as callable functions inside sandbox scope
    CodeActSandboxConfig sandbox_cfg;
    uint32               max_steps;
}

$impl: CodeAgent {
    $static $fn: "new"(BaseChatModel model, $list[StructuredTool] tools, CodeActSandboxConfig cfg <- CodeActSandboxConfig::default()) -> CodeAgent;
    $mtd: "run"($str task) -> Result[Value, AgentError];
    $mtd: "run_async"($str task) -> $handle[Result[Value, AgentError]];
    $mtd: "execute_code_block"($str script, $dict[$str, Value] local_env) -> Result[Value, AgentError];
}

$cls: CodeAgent(*args, **kwargs) {
    $struct: CodeAgent;
    $impl:   CodeAgent;
}
```

### 3.1 Worked Example — Single-Turn `CodeAgent` Filtering Regions (`smolagents` Parity)

```vetra
use std::codeact::{ CodeAgent, tool };

$@tool
$fn: "get_server_latency"($str region) -> float64 {
    $var: $dict[$str, float64] latencies = $dict { "us-east": 42.5, "eu-west": 118.0, "ap-south": 89.2, "us-west": 55.1 };
    $ret latencies.get(region, 999.0f64);
}

$var: CodeAgent agent = CodeAgent::new(model, [get_server_latency]);
# In ONE turn, agent emits & runs a sandboxed loop calling final_answer([('us-east', 42.5), ('us-west', 55.1), ('ap-south', 89.2)]):
$var: Value res = agent.run("Check latency for us-east, eu-west, ap-south, us-west; return regions under 100ms sorted.")?;
```

---

## 4. Native Interleaved `<think>` Reasoning, Event-Driven Actor Handoffs & Classic ReAct Micro-Adapter

```vetra
$struct: ThinkingBlock { $str raw_think_tokens; uint64 thinking_token_count; }
$struct: InterleavedThinkingRunner { BaseChatModel reasoning_model; ToolNode tool_runner; uint32 max_turns; }
$struct: ContextSliceFilter { uint64 max_recent_messages; bool preserve_system; }
$struct: HandoffDescriptor { $str target_agent; $str reason; ContextSliceFilter filter; }
$struct: ActorMailbox { $str actor_id; $queue[Value] inbox; }
$struct: EventDrivenActorRouter { $dict[$str, ActorMailbox] actors; $list[HandoffDescriptor] routes; }

$struct: BoundedReactMicroNode {
    BaseChatModel        model;
    $dict[$str, ToolFn]  tools;
    uint32               max_steps;    # Strictly bounded micro-node default <= 3 (replaces legacy macro react_agent_loop)
}
```

* **`InterleavedThinkingRunner`:** Captures native `<think>` traces (`ThinkingBlock`) interleaved with parallel JSON schema `ToolCall` bursts (`Claude 4`, `OpenAI o3`/`o4`, `Gemini 2.5`/`3`, `DeepSeek-R1`, Anthropic Tool Runner).
* **`EventDrivenActorRouter` & `HandoffDescriptor`:** Event-driven multi-agent actor bus (`OpenAI Agents SDK`, `AutoGen v0.4`, `CrewAI Flows`, `PydanticAI` Graphs, `LlamaIndex Workflows` parity) routing control and filtered context slices (`ContextSliceFilter`) via `ActorMailbox` between triage/supervisor and specialist actors.
* **`BoundedReactMicroNode` (`react_agent_loop` Micro-Node):** Demotes legacy ReAct (`Thought -> Action -> Observation`, regex `Action:`/`Action Input:` parsing) from macro-orchestrator to a safe bounded (`max_steps <= 3`) micro-node inside deterministic outer `StateGraph` loops (`call_model_node`, `ToolNode`, `tools_condition`, `InMemorySaver`).

---

## 5. Complete 3-Layer "Skeleton + Brain" Hybrid Agent (`HybridSkeletonBrainAgent`) & Worked Examples

Combines **LangGraph** (`StateGraph[HybridAgentState]` + `InMemorySaver` / `VetraVmemCheckpointer`), **ReWOO** (`rewoo_planner_node` + `rewoo_worker_node`), and **CodeAct** (`codeact_sandbox_node` + self-healing retry `route_after_codeact` + optional Human-in-the-Loop `interrupt()` before executing code):

```vetra
use std::langgraph::graph::{ StateGraph, START, END };
use std::langgraph::checkpoint::VetraVmemCheckpointer;
use std::langgraph::types::interrupt;
use std::rewoo::RewooDagGraph;

$struct: HybridAgentState {
    $str               task;
    $str               plan;          # ReWOO DAG plan string (#E1, #E2)
    $dict[$str, Value] evidence;      # Parallel resolved outputs
    $str               python_code;   # CodeAct sandbox script
    Option[$str]       code_output;
    Option[$str]       code_error;
    uint32             retries;       # Self-heal counter (max 3)
    Option[$str]       final_answer;
}

$fn: "route_after_codeact"(HybridAgentState state) -> $str {
    if (state.code_error.is_some() && state.retries < 3u32) {
        $ret "rewoo_planner";         # Deterministic self-heal loop back to planner
    }
    $ret "solver";
}

$fn: "fetch_quarterly_sales_async"($str region) -> $handle[Result[$list[$dict[$str, Value]], AgentError]] {
    $var: $dict[$str, $list[$dict[$str, Value]]] db = $dict {
        "NA": [$dict{"month":"Jan","rev":120}, $dict{"month":"Feb","rev":95}, $dict{"month":"Mar","rev":150}],
        "EU": [$dict{"month":"Jan","rev":80},  $dict{"month":"Feb","rev":110},$dict{"month":"Mar","rev":130}]
    };
    $ret $handle::ready(Ok(db.get(region.trim(), [])));
}

$fn: "rewoo_planner_node"(HybridAgentState state) -> $dict[$str, Value] {
    # 1st LLM Call: emits ReWOO DAG plan + CodeAct computation script (incorporates code_error on self-heal retries)
    $var: $str plan_dag = "Plan: Fetch NA sales\n#E1 = fetch_quarterly_sales[NA]\nPlan: Fetch EU sales\n#E2 = fetch_quarterly_sales[EU]";
    $var: $str py_script = "na = evidence['#E1']; eu = evidence['#E2']; result = {r['month']: {'total': r['rev']+e['rev'], 'na_share': round(r['rev']/(r['rev']+e['rev']), 2)} for r, e in zip(na, eu) if r['rev']+e['rev'] > 210}";
    $ret $dict { "plan": plan_dag, "python_code": py_script, "code_error": None };
}

$fn: "rewoo_worker_node"(HybridAgentState state) -> $dict[$str, Value] {
    # 0 LLM Calls: resolves #E1 and #E2 concurrently in a single topological wave
    $var: RewooDagGraph dag = RewooDagGraph::parse(state.plan)?;
    $var: $dict[$str, Value] resolved = dag.execute_rewoo_dag_async(&async_tools).$await?;
    $ret $dict { "evidence": resolved };
}

$fn: "codeact_sandbox_node"(HybridAgentState state) -> $dict[$str, Value] {
    # Executes generated script inside AstRestricted / WASM / E2B MicroVM sandbox against resolved evidence
    $var: CodeAgent runner = CodeAgent::new(model, []);
    match (runner.execute_code_block(state.python_code, $dict { "evidence": state.evidence })) {
        Ok(out_val)  => { $ret $dict { "code_output": Some(out_val.to_str()), "code_error": None }; }
        Err(tb_err)  => { $ret $dict { "code_error": Some(tb_err.to_str()), "retries": state.retries + 1u32 }; }
    }
}

$fn: "solver_node"(HybridAgentState state) -> $dict[$str, Value] {
    # 2nd LLM Call: synthesizes final natural-language answer from ReWOO evidence + CodeAct result
    $var: $str summary = "Task: " + state.task + "\nCodeAct Result: " + state.code_output.unwrap_or("");
    $ret $dict { "final_answer": Some(summary) };
}

$struct: HybridSkeletonBrainAgent {
    CompiledStateGraph[HybridAgentState] compiled_graph;
    SandboxIsolationTier                 sandbox_tier;
    bool                                 hitl_code_gate;
}

$impl: HybridSkeletonBrainAgent {
    $static $fn: "new"(bool hitl_code_gate <- false, SandboxIsolationTier sandbox <- SandboxIsolationTier::AstRestricted) -> Result[HybridSkeletonBrainAgent, AgentError] {
        $var: CompiledStateGraph[HybridAgentState] g = build_hybrid_skeleton_brain_graph(hitl_code_gate, sandbox)?;
        $ret Ok(HybridSkeletonBrainAgent { compiled_graph: g, sandbox_tier: sandbox, hitl_code_gate: hitl_code_gate });
    }
    $mtd: "run"(HybridAgentState init_state, RunnableConfig config) -> Result[HybridAgentState, AgentError] {
        $ret $cslf.compiled_graph.invoke(init_state, Some(config));
    }
}

$cls: HybridSkeletonBrainAgent(*args, **kwargs) {
    $struct: HybridSkeletonBrainAgent;
    $impl:   HybridSkeletonBrainAgent;
}

$fn: "build_hybrid_skeleton_brain_graph"(bool hitl_code_gate <- false, SandboxIsolationTier sandbox <- SandboxIsolationTier::AstRestricted) -> Result[CompiledStateGraph[HybridAgentState], AgentError] {
    $var: StateGraph[HybridAgentState] builder = StateGraph::new();
    builder.add_node("rewoo_planner", rewoo_planner_node)
           .add_node("rewoo_worker", rewoo_worker_node)
           .add_node("codeact_sandbox", codeact_sandbox_node)
           .add_node("solver", solver_node)
           .add_edge(START, "rewoo_planner")
           .add_edge("rewoo_planner", "rewoo_worker")
           .add_edge("rewoo_worker", "codeact_sandbox")
           .add_conditional_edges("codeact_sandbox", route_after_codeact)
           .add_edge("solver", END);

    $var: $list[$str] intr_before = hitl_code_gate ? ["codeact_sandbox"] : [];
    $ret builder.compile(checkpointer <- Some(VetraVmemCheckpointer::new()), interrupt_before <- intr_before);
}
```

* **End-to-End Trace (`NA` & `EU` Quarterly Sales Calculation):**
  1. `rewoo_planner_node` (LLM Call #1) emits `#E1 = fetch_quarterly_sales[NA]`, `#E2 = fetch_quarterly_sales[EU]`, plus CodeAct script computing months with combined revenue `> 210` and `na_share`.
  2. `rewoo_worker_node` (0 LLM Calls) fetches `#E1` and `#E2` in parallel (`asyncio` / `$deque[work_steal]`).
  3. `codeact_sandbox_node` executes the loop in isolated memory against `evidence["#E1"]` / `evidence["#E2"]` (or pauses via `interrupt()` if `hitl_code_gate == true`), outputting `{'Mar': {'total': 280, 'na_share': 0.54}}`.
  4. `route_after_codeact` checks `code_error` (self-heals up to `retries < 3`); on success routes to `solver_node` (LLM Call #2) -> `END`.

---

## 6. Export Manifest (`$export`)

```vetra
$export namespace "$std::agent_orch" {
    $export: RewooPlanStep, RewooDagGraph, RewooPlanner, RewooWaveExecutor, RewooSolver, LLMCompilerReplanner;
    $export: CodeAgent, CodeActSandboxConfig, SandboxIsolationTier;
    $export: InterleavedThinkingRunner, ThinkingBlock, BoundedReactMicroNode;
    $export: EventDrivenActorRouter, ActorMailbox, HandoffDescriptor, ContextSliceFilter;
    $export: HybridAgentState, HybridSkeletonBrainAgent, build_hybrid_skeleton_brain_graph, route_after_codeact;
}
```
