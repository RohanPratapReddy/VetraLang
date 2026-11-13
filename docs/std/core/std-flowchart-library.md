# STANDARD FLOWCHART PROGRAMMING, MERMAID PARITY & SWITCHABLE PIPELINE TOPOLOGY LIBRARY ($std::flowchart)

- **NOTE (forward pass and eval mode, R3)**: the forward pass of every model class, layer, transform and `$pl`/`$ppl` stage in this document is the `$fw` special method, invoked as the direct object call `obj(x)` (never `obj.forward(x)`); the evaluation mode switch is `$eval` / `.eval()` (counterpart `train()`). Normative definition: [`std-dl-library.md` Sections 3.2 and 3.3](../ml-dl/std-dl-library.md).
- **NOTE (embedded code nodes, rule book Section 13)**: a node body may be a fenced Vetra segment `id{{``` ... ```}}` (statements, expression, `$fn`, `$struct`, `$cls`, `$impl`, a nested pipeline or any container); blocks pass, call and return values through ports and `FlowchartGraph::compile()` converts the entire flowchart into one generated `$pl` or `$ppl` container object (`$fw` for `$ppl`): Section 7B.
- **NOTE (self-cloning, rule book Section 14)**: large jobs may run on several clones of the engine with order-preserving merge, graceful degradation and results identical to the single-clone run: `ParallelPolicy`, `CloneBudget`, `run_parallel`, `CloneStats` (Section 7B.8).
- **NOTE (package and location)**: the flowchart library (`$std::flowchart`, package `std-flowchart`) is a member of the standard **core** package set: its file lives in `docs/std/core/` (`std/core`) and its namespace is registered like the other core libraries (`$std::hooks`, `$std::routines`, `$std::decorators`) in the `$default` prelude. It is *not* part of the graphics-flow group (`$std::graphics`, `$std::disp`); rendering to pixels stays in `$std::graphics`, while the flowchart renderers (`to_mermaid`, `to_dot`, `to_svg`, `to_json_ir`, `to_ansi_*`) are core.
- **NOTE (rule book)**: the normative rules for the languages this library parses, the validation it runs, the `$pl` / `$ppl` / `$stmac` lowering it performs, its execution contract, layout/rendering determinism and the conformance corpus are in [`../../others/flowchart-rules.md`](../../others/flowchart-rules.md) (`FLW-*` ids); where this document differs the rule book wins. Corrections made when it was introduced: `DialectMode` gains `SimpleFlow` (FLW-SCP-04); `FlowchartLimits::max_label_bytes` is `65536` like the engine's `ParseOptions` (FLW-LIM-02), not `4096`; `FlowNode.$kind` gains `checkpoint` and `stop_grad` and the IR carries the coarse 13-value `kind` next to it (FLW-KND-01); the limit check runs first in `validate()`, not last (FLW-LIM-01); a decision without `else` is an error for `FullPipeline`/`ParamPipeline` (FLW-VAL-21); `first_ok` means `WaitFirstN(1)` over `Ok` branches (FLW-SYN-06).
- **NOTE**: This specification defines the complete **Standard Flowchart Library** (`$std::flowchart`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.flowchart" get .` or `$import: $std::flowchart;`), backed internally by the [**Flowchart Parser Engine**](../../engines/flowchart-parser-engine.md) (`flowchart-parser-engine.md`). For saving, loading, and transferring compiled `$pl` / `$ppl` / `$flowchart` pipelines (`.vpl`), see [`std-model-format-and-serialization-library.md`](../ml-dl/std-model-format-and-serialization-library.md).
- **NOTE**: Supports **both** **(1) Simple Everyday & Visual Display Flowcharts** (`$flow_simple`, `quick_flow(...)`, `FlowchartMode::DisplayOnly`, instant terminal `display()` / `to_ansi_box()` / Mermaid / SVG rendering with zero `$pipeline` boilerplate), **(2) Full Executable Complex Flowcharts** acting as the **foundational dependency of the `$pipeline` / `$pl` container**—with **inbuilt conditionals, loops, switches, jumps, and error handling**, while accepting **passed-in language constructs** (containers, structs, classes/objects, functions, multi-scale routines, `$stmac` state machines, `$cl` rule tables, `$tc` governors, `$@` decorators, generics, and `$std::*` / `$std:$file:*` modules)—compiled and stored directly as runnable `$pl` / `$pipeline` containers, AND **(3) Differentiable Parametric Model Flowcharts (`$std::flowchart::parampipeline`, `FlowchartMode::ParamPipeline`)** lowered into runnable **`$ppl` / `$parampipeline`** containers for LLMs, Transformers, Mixture-of-Experts (`MoE`), and Pipeline-Parallel training, automatically **forcing all non-parametric containers inside `$ppl` to `$static`** (`ERR_PPL_NON_STATIC_CONTAINER`) so no gradients are ever cut off.
- **NOTE**: Includes **100% Mermaid Flowchart parity** (all classic shapes, all v11 `@{ shape: ... }` shapes, links, subgraphs, `&` chains, styling, click handlers, markdown strings, `dagre`/`elk` configs) via isolated `$mermaid` / `.mmd` ingestion, PLUS **strictly collision-free native inline flowchart operators** (`->>`, `-.->>`, `=>>`, `~..~`, `<<->>`, `o::o`, `x::x`, `<<-`, `++>>`, `>>++`, `-:[label]->>`, `-?[guard]->>`, `-@[switch:variant]->>`, `-!>[Handler]->>`) that never collide with existing assignment (`->`, `-->`, `<-`), pointer (`<==>`), pipe (`|>`, `||>`), bitwise (`&`, `|`), prefix diff (`---`), spawn (`~>`), mutation (`@`), or modulo (`%`) syntax.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model, Hyper-Async)**: building, validating and rendering flowcharts is `COMPUTE`; running one is `ASYNC` (`$handle[...]`, completion via `$intr`/`$intr_cycle`); there is no `SYNC-GATE` in this library. The full table is Section 8A.1.
- **NOTE (error bands)**: parser/validator diagnostics are `FlowchartError` (`E9270..E9289`, [`flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md)); the `$ppl` diagnostics keep `E6002..E6005`; this library's own runtime/API enum is `FlowchartLibError` (`@error_band("E9670..E9689")`, Section 8A.2).
- **NOTE (round-2 coverage)**: Mermaid flowchart syntax (classic + v11 shapes, links, subgraphs, styling, interaction, frontmatter), Graphviz DOT/dot layout concepts, ELK/dagre layout engines, BPMN 2.0, AWS Step Functions ASL, Argo Workflows, Airflow/Prefect/LangGraph DAG models, Taskflow/`dagrs`, plus the Vetra-native superscalar `$pl` and differentiable `$ppl` lowering.

## TABLE OF CONTENTS

1. Architecture and `$default` registration (1.1-1.2); 1B. Simple flowcharts (1B.1-1B.2)
2. Mermaid parity (2.1-2.4); 3. Collision audit and native DSL (3.1-3.2)
4. Inbuilt control flow (4.1-4.4); 5. Passing constructs in; 6. Switchable flowcharts, canary, circuit breakers, RCU
7. Lowering to `$pl` (7.1-7.2); 7A. `$ppl` and the forced-static law; 7B. Embedded code nodes, `compile()`, self-cloning execution (7B.1-7B.8)
8. Core types and API (8.1-8.2); 8A. Execution classes, errors, validation, render back-ends, interop (8A.1-8A.6)
9. Lifecycle `$stmac`; 10. `$export` and end-to-end examples (10.1-10.6); 11. Hooks (11.1-11.2); 12. Reference addendum (12.1-12.5)

---

# 1. ARCHITECTURE, `$default` REGISTRATION & EXECUTABLE `$pipeline` MODEL

```text
+---------------------------------------------------------------------------------------------------+
|  Two Authoring Dialects -> Unified Typed Flowchart IR -> Compiled & Stored as Runnable $pl/$pipeline|
|                                                                                                   |
|  [1] Raw Mermaid (.mmd / $mermaid { ... }) ──┐                                                    |
|      (100% copy-paste Mermaid v11 parity)    ├──> [FlowchartValidator: Tarjan SCC, Dominators,    |
|  [2] Native Collision-Free DSL ($flowchart) ─┘     Port Types, $borrow_checker, RAII $defer]      |
|      Inbuilt:  $if $for $while $loop $switch ──> [FlowchartCompilerBridge]                        |
|                $jump $label $try $catch $saga       ├── Lowers nodes -> $stage ($fn/$routine/$nrtn)|
|      Passed-In: $arr/$dict/$queue/$chan/$buf         ├── Lowers edges -> $latch / Vyukov $chan[T] |
|                 $struct $cls/$obj $fn $stmac         ├── Lowers switches -> $cl + $tc + RCU Epoch |
|                 $cl $tc $@ generics $std::*          └── Materializes runnable $pl / $pipeline    |
+---------------------------------------------------------------------------------------------------+
```

## 1.1 Sub-Namespace Layout Inside `$std::flowchart`
| Sub-Namespace | Core Responsibilities | Compilation / Runtime Binding |
| :--- | :--- | :--- |
| **`$std::flowchart::ast`** | Graph IR: `FlowchartGraph`, `FlowNode`, `FlowEdge`, `FlowPort`, `FlowSubgraph`, `NodeStyle`, `EdgeStyle` | Compile-time AST / `$vmem.$tier2_dram` |
| **`$std::flowchart::mermaid`** | Lossless Mermaid v11 parser (`from_mermaid`, `$mermaid` blocks, `.mmd` loader) & `.mmd` emitter (`to_mermaid`) | Compile-time / Stream Lexer |
| **`$std::flowchart::dsl`** | Collision-free inline DSL operators (`->>`, `-?[guard]->>`, `-!>[Err]->>`, `<<-`, `++>>`, `>>++`) & builder macros | Native Compiler Frontend |
| **`$std::flowchart::switch`** | `$switch_group`, `$variant`, A/B canary weights, `$mirror` taps, circuit breakers, atomic RCU epoch swap | `$tier0_cache` Lock-Free Epoch Table |
| **`$std::flowchart::validate`** | Tarjan SCC cycle verifier, `$max_iters` loop guard prover, dominator/$borrow_checker scope verifier for `$jump` | Static Compile-Time Audit |
| **`$std::flowchart::pipeline`** | **`$pipeline` / `$pl` dependency lowering bridge**: synthesizes `$stage`, `$latch`, `$chan`, `$rob`, `$worker_pool`, `$tc` | Zero-Overhead Lowered Native Code |
| **`$std::flowchart::parampipeline`** | **`$ppl` / `$parampipeline` differentiable lowering bridge**: lowers Transformer/LLM/MoE/1F1B flowcharts to unbroken VJP `$ppl` pipelines & forces non-parametric captures `$static` | Static-Coerced Differentiable IR (`$tier1_vram`) |
| **`$std::flowchart::exec`** | Direct flowchart VM / step-by-step trace recorder, dry-run simulator, deterministic replay, `--dump-pipeline-graph` | `$routine` / Debug Trace Buffer |
| **`$std::flowchart::render`** | Exporters & visualizers: `to_mermaid()`, `to_dot()`, `to_svg()`, `to_json_ir()`, `to_ansi_ascii()` (live heatmaps) | String / Buffered Output |
| **`$std::flowchart::attach`** | `$@` decorator integration (`$@ flowchart_program`, `$@ flowchart_topology`, `$@ switchable_route`) via `$std::decorators` | Compile-Time AST Hook |
| **`$std::flowchart::hooks`** | Dynamic runtime flowchart hooks (`FlowchartHookPoint`, `FlowchartHookBridge`, node/edge/guard/cycle/switch/fork-join/`$ppl` VJP & Sugiyama render hooks) via `$std::hooks` | `RemovableHandle` / `fastpath_bypass` |
| **`$std::flowchart::simple`** | Zero-boilerplate simple flowcharts (`$flow_simple`, `quick_flow`), display-only docs & `BoxStyle` / `display()` helpers | Stack / Zero-$rob Lightweight |

## 1.2 `$default` Standard Library Ingestion & `$pipeline` Dependency Binding
```vetra
# Wildcard or selective ingestion from the built-in $default standard library
at $env:$path::$default <- "std.flowchart" get .
at $env:$path::$default <- "std.flowchart.switch" get { "SwitchPolicy", "CircuitBreakerSpec", "RcuEpochHandle" }
at $env:$path::$default <- "std.flowchart.pipeline" get { "FlowchartProgram", "FlowchartCompilerBridge" }

# Explicit dependency declaration inside a $pipeline / $pl container
$pipeline: ($name <- "adaptive_router"; $deps <- [$std::flowchart]; $flowchart <- &routing_graph) {
    $threading: MIME;
    $pipelining: parallel;
    $rob: ($capacity <- 128; $in_order_commit <- true);
}
```

---

# 1B. SIMPLE FLOWCHARTS AUTHORING & VISUAL DISPLAY SHOWCASE (`$flow_simple` & `display()`)

While `$std::flowchart` scales up to superscalar MIME `$pipeline` applications, it also provides a **zero-boilerplate Simple Flowchart API** (`$flow_simple`, `quick_flow(...)`, `FlowchartMode::DisplayOnly | LightweightExec`) for everyday diagrams, documentation flows, CLI wizards, and quick step-by-step scripts—requiring **no `$rob`, `$tc`, `$switch_group`, or `$pass` setup**.

## 1B.1 Visual Gallery of Simple Flowcharts (Displayed + Executable)

### A. Simple Linear Sequential Flowchart
```mermaid
flowchart LR
    Start([Start]) --> Validate[Validate Input] --> Transform(Normalize Data) --> Save[(Save Record)] --> End([Done])
```
```text
╭───────╮     ┌────────────────┐     ╭────────────────╮     ╔═════════════╗     ╭──────╮
│ Start │ ──▶ │ Validate Input │ ──▶ │ Normalize Data │ ──▶ ║ Save Record ║ ──▶ │ Done │
╰───────╯     └────────────────┘     ╰────────────────╯     ╚═════════════╝     ╰──────╯
```
```vetra
# 3-line Simple Sequential Flowchart (Display + Optional Run)
$flow_simple: "etl_simple"(FlowDirection::LeftRight) {
    @Start ->> @Validate("Validate Input") ->> @Transform("Normalize Data") ->> @Save("Save Record") ->> @End;
}
etl_simple.display(BoxStyle::UnicodeRounded);
```

### B. Simple Conditional Yes / No Decision Flowchart
```mermaid
flowchart TD
    Req[/User Login Request/] --> Valid{Credentials Valid?}
    Valid -- "Yes" --> Dash[Load Dashboard]
    Valid -- "No" --> Err[Show Error Banner]
```
```text
             ┌────────────────────┐
             │ User Login Request │
             └─────────┬──────────┘
                       ▼
             ◇ Credentials Valid? ◇
              ╱                  ╲
         Yes ╱                    ╲ No
            ▼                      ▼
    ┌────────────────┐     ┌───────────────────┐
    │ Load Dashboard │     │ Show Error Banner │
    └────────────────┘     └───────────────────┘
```
```vetra
$flow_simple: "login_simple"(bool valid) -> str {
    @Req("User Login Request") ->> $if(valid) {
        true  ->> @Dash("Load Dashboard") ->> $ret("OK_DASHBOARD");
        false ->> @Err("Show Error Banner") ->> $ret("ERR_LOGIN");
    };
}
print_flowchart(login_simple, BoxStyle::UnicodeRounded);
```

### C. Simple Bounded Retry Loop Flowchart
```mermaid
flowchart LR
    Call[HTTP Request] --> OK{Status 200?}
    OK -- "Yes" --> Done([Return Body])
    OK -- "No && attempts < 3" --> Backoff(Sleep 100ms) --> Call
    OK -- "Max Retries" --> Fail([Raise Timeout])
```
```vetra
$flow_simple: "http_retry_simple"() {
    @Call("HTTP Request") ->> @OK{ "Status 200?" };
    @OK -?[ok === true]->> @Done;
    @OK -?[ok === false && attempts < 3]->> @Backoff("Sleep 100ms") <<- @Call;
    @OK -?[attempts >= 3]->> @Fail;
}
```

### D. Simple One-Line Array Quick-Flow (`quick_flow`)
```vetra
# Instant display-only flowchart from a plain list of stage titles
quick_flow(["Parse CLI Args", "Load Config", "Run Task", "Print Summary"], dir <- FlowDirection::TopDown)
    .display(BoxStyle::HeavyBold);
```

## 1B.2 Simple Display Configuration & `FlowchartMode` Types
```vetra
$enum: FlowchartMode {
    DisplayOnly,       # Pure diagram / documentation / layout solver (no codegen)
    LightweightExec,   # Runs directly in single-routine VM without $rob/$tc overhead
    FullPipeline,      # Full compilation & storage as runnable $pl / $pipeline container
    ParamPipeline      # Differentiable lowering into runnable $ppl / $parampipeline (forces non-$p* $static!)
}

$enum: BoxStyle {
    UnicodeRounded,    # ╭─╮│╰─╯ rounded clean terminal boxes
    UnicodeSharp,      # ┌─┐│└─┘ sharp engineering boxes
    DoubleLine,        # ╔═╗║╚═╝ emphasis / database boxes
    HeavyBold,         # ┏━┓┃┗━┛ high-contrast boxes
    AsciiPlain         # +--+|   7-bit ASCII portable rendering
}

$enum: AnsiTheme { Mono, DarkSlate, HighContrast, NeonPipeline }

$struct: RenderConfig {
    $box_style: BoxStyle;
    $theme: AnsiTheme;
    $padding_x: uint8;
    $padding_y: uint8;
    $max_label_width: uint16;
    $show_edge_labels: bool;
    $compact_mode: bool;
}
```

---

# 2. COMPLETE MERMAID FLOWCHART CONVENTIONS PARITY

Inside isolated **`$mermaid { ... }`** blocks, **`from_mermaid(...)`** calls, or `.mmd` files loaded via `$std:$file:textdoc`, `$std::flowchart::mermaid` implements **100% syntactic parity** with Mermaid flowcharts (classic AND Mermaid v11 expanded syntax).

## 2.1 Flowchart Orientations (`FlowDirection`)
| Direction Token | Layout Axis | Native Mapping |
| :--- | :--- | :--- |
| **`TB`** / **`TD`** | Top-to-Bottom (Top-Down) | `FlowDirection::TopDown` (Vertical primary dataflow) |
| **`BT`** | Bottom-to-Top | `FlowDirection::BottomUp` |
| **`LR`** | Left-to-Right | `FlowDirection::LeftRight` (Default horizontal pipeline rendering) |
| **`RL`** | Right-to-Left | `FlowDirection::RightLeft` |

## 2.2 All 14 Classic Mermaid Node Shapes
| Mermaid Syntax | Classic Shape Name | `FlowShape` Enum | Pipeline / Program Role |
| :--- | :--- | :--- | :--- |
| `id[text]` | Rectangle | `FlowShape::Rect` | Standard execution stage / statement node |
| `id(text)` | Rounded Edges | `FlowShape::Rounded` | Soft transform / helper step |
| `id([text])` | Stadium (Pill) | `FlowShape::Stadium` | Entrypoint / terminal `$ret` / endpoint |
| `id[[text]]` | Subroutine | `FlowShape::Subroutine` | Nested `$subflow` call or `$fn`/`$routine` invocation |
| `id[(text)]` | Cylindrical (Database) | `FlowShape::Cylinder` | Passed-in container / `$vmem` / SQLite / storage node |
| `id((text))` | Circle | `FlowShape::Circle` | Connector / junction / state node |
| `id>text]` | Asymmetric / Flag | `FlowShape::Asymmetric` | Event emission / signal / interrupt trigger |
| `id{text}` | Rhombus / Diamond | `FlowShape::Diamond` | Inbuilt `$if` conditional / `$match` decision branch |
| `id{{text}}` | Hexagon | `FlowShape::Hexagon` | Inbuilt `$for`/`$while`/`$loop` preparation or `$switch` |
| `id[/text/]` | Parallelogram (Lean Right) | `FlowShape::ParallelogramRight` | Ingress Input (`$chan` receive / file read) |
| `id[\text\]` | Parallelogram (Lean Left) | `FlowShape::ParallelogramLeft` | Egress Output (`$chan` send / file write) |
| `id[/text\]` | Trapezoid | `FlowShape::TrapezoidTop` | Manual operation / human `$gate` pause checkpoint |
| `id[\text/]` | Inverted Trapezoid | `FlowShape::TrapezoidBottom` | Fan-in convergence / teardown / `$defer` cleanup |
| `id(((text)))` | Double Circle | `FlowShape::DoubleCircle` | Terminal halt / sink / `$dlq` final state |

## 2.3 All Expanded Mermaid v11 `@{ shape: ... }` Semantics
Every Mermaid v11 expanded shape declaration `nodeId@{ shape: <name>, label: "...", ... }` is supported natively:
- **Process & General**: `rect` (Process), `rounded` (Event), `stadium` (Terminal), `subproc` (Subprocess), `div-rect` (Divided Process), `lin-rect` (Lined/Shaded Process), `notch-rect` (Card), `sl-rect` (Manual Input), `st-rect` (Multi-Process / `$worker_pool`), `tag-rect` (Tagged Process), `win-pane` (Internal Storage).
- **Decisions, Loops & Gates**: `diam` (Decision), `hex` (Prepare/Loop), `tri` (Extract / `extract`), `flip-tri` (Merge / `merge`), `fork` (Fork/Join horizontal bar `join`), `hourglass` (Collate / Synchronize), `delay` (Half-Rounded Delay / `$stall`), `bolt` (Communication Link / Interrupt), `flag` (Flag / Display).
- **Data, Documents & Storage**: `cyl` (Database), `lin-cyl` (Disk Storage), `h-cyl` (Direct Access Storage), `das` (Direct Access), `doc` (Document), `docs` (Multi-Document Stack), `lin-doc` (Lined Document), `tag-doc` (Tagged Document), `bow-rect` (Stored Data), `curv-trap` (Display), `lean-r` / `lean-l` (I/O), `trap-b` / `trap-t` (Manual/Collate), `odd` (Asymmetric), `brace` / `brace-r` / `braces` (Comment / Annotation), `circle`, `dbl-circ` (Stop), `sm-circ` (Start), `fr-circ` / `framed-circle` (Junction), `text`, `icon`, `image`.

## 2.4 All Mermaid Link, Arrow, Text & Graph Composition Features
- **All Edge & Head Styles**: `-->` (arrow), `---` (open line), `-.->` (dotted arrow), `-.-` (dotted line), `==>` (thick arrow), `===` (thick line), `~~~` (invisible link), `o--o` (circle heads), `x--x` (cross heads), `<-->` / `<==>` / `o-.-x` (any left/right head combination: `>`, `<`, `o`, `x`, none).
- **Variable Link Length Scaling**: Extra dashes/dots/equals (`---->`, `-...->`, `=====>`) map to `LinkSpec::rank_span` layout hints for multi-rank pipeline alignment.
- **Inline Link Text**: Both classic inline (`-- text -->`, `-. text .->`, `== text ==>`, `--- text ---`) and pipe label syntax (`-->|text|`, `-.->|text|`, `==>|text|`).
- **Node Chaining & `&` Multiplexing**: `A --> B --> C` chains; `A & B --> C & D` fans out Cartesian edges cleanly.
- **Subgraphs & Cross-Subgraph Routing**: Nested `subgraph id [Title] ... direction LR ... end`, plus edges targeting whole subgraphs (`SubA --> SubB`, `NodeX --> SubA`).
- **Rich Text, Comments, Directives & Interaction**: Markdown strings (``A["`**Bold** _italic_`"]``), escaped HTML entities (`#quot;`, `#9829;`, `#lt;`), `%%` comments, `%%{init: {'flowchart': {'curve': 'basis', 'defaultRenderer': 'elk'}}}%%`, YAML frontmatter (`layout: elk` / `dagre`), `style`, `classDef`, `class`, `:::` shorthand, `linkStyle`, `click nodeId call fnName() "Tooltip"` / `href`, and FontAwesome (`fa:fa-spinner`, `fab:fa-git`).

### Isolated Mermaid Block + Node Binding Bridge Example:
```vetra
at $env:$path::$default <- "std.flowchart" get .

# 100% unmodified Mermaid v11 flowchart ingested in isolated lexer mode,
# bound to real functions/containers, and compiled into a runnable $pipeline!
$var: FlowchartGraph raw_merm <- $mermaid {
    ---
    config:
      layout: elk
    ---
    flowchart LR
        In[/PacketIngress/] --> Gate{Validate CRC?}
        Gate -- "valid" ==> Proc[[ProcessBatch]]
        Gate -. "corrupt" .-> Drop@{ shape: dbl-circ, label: "DeadLetterSink" }
        Proc --> Pool@{ shape: st-rect, label: "WorkerPool" } & Audit[(AuditLog)]
        %% End of Mermaid block
};

$pipeline: "mermaid_ingest_pl" <- compile_from_mermaid(raw_merm, $bind <- {
    "In":    ingress_chan_read,
    "Gate":  crc32_is_valid,
    "Proc":  decode_and_enrich,
    "Pool":  $worker_pool:"simd_pool",
    "Audit": audit_ring_buf,
    "Drop":  dead_letter_sink
});
```

---

# 3. COLLISION AUDIT MATRIX & COLLISION-FREE NATIVE CUSTOM CONVENTIONS

Because operators such as `->`, `-->`, `<-`, `<--`, `---`, `<==>`, `==`, `|>`, `||>`, `&`, `|`, `@`, `~`, `~>`, `%`, `[...]`, `(...)`, and `{...}` already have first-class language semantics (assignments, pointers, pipes, bitwise/prefix ops, spawns, mutations, modulo), **writing raw Mermaid inline outside `$mermaid { ... }` would collide with executable code**. `$std::flowchart::dsl` defines strictly **non-colliding native conventions**:

## 3.1 Exact Operator Collision Audit & Resolution Table
| Raw Mermaid Token | Existing Language Meaning (Why It Collides) | Collision-Free Native Flowchart Token | Exact Graph Semantics |
| :--- | :--- | :--- | :--- |
| `-->` / `->` | Rightward group (`-->`) & single (`->`) assignment | **`->>`** | Standard directed control/data edge |
| `---` | Prefix cumulative difference (`--- arr`) | **`-::-`** / **`o::o`** | Undirected structural / circle-terminated edge |
| `<-` / `<-->` | Left assignment / `$chan` I/O | **`<<-`** (loop back) / **`<<->>`** | Backward feedback cycle / bidirectional sync edge |
| `==>` / `<==>` | Approx equality `==` / mutual pointer `<==>` | **`=>>`** / **`<=>>`** | Thick critical-path / superscalar edge |
| `-.->` | Dotted range/member collision | **`-.->>`** | Dotted async telemetry / shadow mirror edge |
| `~~~` | Bitwise `~` / async routine spawn `~>` | **`~..~`** | Invisible rank/layout anchor edge |
| `\|text\|` / `\|>` | Bitwise `\|` / serial pipe `\|>` / superscalar `\|\|>` | **`-:[text]->>`** | Edge with arbitrary string/expression label |
| Conditional label | Would overload `\|text\|` | **`-?[cond_expr]->>`** | Guard-gated conditional transition edge |
| Switch arm edge | Would collide with `$@` decorator / `@` mutation | **`-@[switch_id:variant]->>`** | Dynamic switch-group / variant-gated edge |
| Error edge | No native Mermaid equivalent | **`-!>[ErrorPattern:Handler]->>`** | Fault/exception detour edge (`$std::errors`) |
| `&` | Bitwise AND / address-of `&var` | **`++>>`** (fan-out) / **`>>++`** (fan-in) | Multicast scatter fan-out & barrier join fan-in |
| `o--o` / `x--x` | `--` conflicts with decrement operator | **`o::o`** / **`x::x`** | Event endpoint / fault-cut termination link |
| `id[text]` / `{text}` | Array indexing / dict/block delimiters | **`$node`**, **`$if`**, **`$for`**, **`$switch`**, **`$jump`**, **`$try`** | Explicit collision-free node declarations |

## 3.2 Custom Pipeline & Systems Node Shapes Beyond Mermaid
| Native Node Construct | Syntax Form | Compiled Hardware / Runtime Semantics |
| :--- | :--- | :--- |
| **Execution / Stage Node** | `$node: id @rect("Label") { ... }` | Compiles to a `$pipeline` `$stage` executing arbitrary inline statements + passed-in objects |
| **Condition Branch Node** | `$if: id (expr) { ... } $elif ... $else ...` | Inbuilt conditional diamond generating mutually exclusive edge paths |
| **Pattern Match Node** | `$match: id (val) { case Ok(x): ...; case Err(e): ... }` | Exhaustive algebraic branch (`Result`, `Option`, `$enum`, `$struct`) |
| **Bounded Loop Node** | `$for` / `$while` / `$until` / `$loop` / `$par_for` | Iterative or parallel loop with `$max_iters`, `$backoff`, `$unroll`, `$fc_break`, `$fc_continue` |
| **Switch & Variant Group** | `$switch` / `$switch_group` / `$variant` | Multi-way dispatch + runtime hot-swappable sub-topologies |
| **Jump & Anchor Label** | `$label: "anchor"` / `$jump -> @anchor` | Dominator- & `$borrow_checker`-verified non-local transfer with automatic `$defer` unwind |
| **Subflow Invocation** | `$subflow: id <- call_flow(args)` | Calls reusable modular sub-flowchart (inlined or coroutine-framed) |
| **Human / Signal Gate** | `$gate: id ($wait_signal: ...)` | Suspends `$pipeline` via `pause` and awaits external `resume` / approval token |
| **Scatter / Join Barrier** | `$scatter` (`++>>`) / `$join(mode)` (`>>++`) | Fans work across `$worker_pool` and joins via `WaitAll`, `WaitAny`, `WaitQuorum(K)`, or `FirstN(N)` |
| **Latch & ROB Boundary** | `$latch_node` / `$rob_node` | Explicit hardware `$latch[A_B]` synchronization and `$rob` in-order retirement barrier |
| **Fault / Retry / Saga / DLQ** | `$try`/`$catch`/`$retry`/`$saga`/`$dlq` | Native structured error capture, exponential backoff retry, reverse compensation, Dead-Letter Sink |
| **Shadow Mirror Tap** | `$mirror_node(ratio <- 5%)` | Non-blocking side-channel copy via `-.->>` without stalling primary SLA path |

---

# 4. INBUILT CONTROL-FLOW FLOWCHART CONSTRUCTS (THE FLOWCHART AS CODE)

In `$std::flowchart`, all control-flow primitives—**conditionals, loops, switches, jumps, and error handling**—are **inbuilt directly inside the flowchart language**. A developer writes complete program logic natively as a graph without needing external scaffolding functions for branching, looping, or error recovery.

## 4.1 Inbuilt Conditionals (`$if`, `$elif`, `$else`, `$match`, `$comptime_if`)
- Diamonds evaluate predicates directly over live payload variables, passed-in containers, or passed-in `$stmac` states:
```vetra
$if: "check_payload"(Packet pkt) {
    pkt.len == 0           ->> @drop_empty;
    pkt.priority >= 8      -:[high_prio]=>> @fast_lane;      # Thick critical path
    else                   ->> @standard_lane;
}

$match: "decode_result"(Result[Order, ParseErr] res) {
    case Ok(ord):   ->> @validate_order(ord);
    case Err(e):    -!>[ParseErr: @malformed_dlq(e)]->> @sink;
}

# Compile-time graph pruning (zero runtime branch cost when false)
$comptime_if: ($TARGET_HAS_AVX512 === true) {
    true  ->> @avx512_simd_kernel;
    false ->> @scalar_fallback_kernel;
}
```

## 4.2 Inbuilt Loops (`$for`, `$while`, `$until`, `$loop`, `$par_for`, `$fc_break`, `$fc_continue`)
- Cycles are expressed either through **structured loop nodes** or **explicit feedback back-edges (`<<-`)** guarded by `$max_iters` to guarantee termination and prevent livelock inside `$pipeline`:
```vetra
# 1. Structured $for node inside flowchart + break/continue flow nodes
$for: "batch_loop"($var: u32 i <- 0; i < batch.len; i++) {
    @rect("load_item") ->> $if: "skip_disabled"(batch[i].active === false) {
        true  ->> $fc_continue("batch_loop");     # Skips cleanly to next iteration
        false ->> @process_item(batch[i]) ->> $if: "early_stop"(quota == 0) {
            true  ->> $fc_break("batch_loop");    # Exits loop cleanly
            false ->> @loop_tail;
        };
    };
} -:[loop_done]->> @finalize_batch;

# 2. Explicit cyclic back-edge <<- with mandatory safety bounds
$node: "refine" @hex("IterativeSolver") { err_delta <- solver.step(state); }
@refine -?[err_delta > 1e-6 && iter < 64]->> @refine;    # Feedback cycle (compiled to bounded <<- edge)
@refine -?[err_delta <= 1e-6]->> @converged;
@refine -!>[MaxItersExceeded: @best_effort_fallback]->> @converged;
```

## 4.3 Inbuilt Jumps (`$label`, `$jump`) With Borrow-Checker & RAII Unwind Proof
- Unlike unsafe C `goto`, every `$jump` across nodes or nested subgraphs is verified at compile time by the **Flowchart Dominator & Borrow Analyzer (`$std::flowchart::validate`)**:
  1. **No Uninitialized Entries**: Jumping forward over a variable initialization into a node that reads that variable is rejected at compile time.
  2. **RAII & `$defer` Auto-Unwinding**: When a `$jump` exits any `$subgraph`, `$for`, or `$try` scope, the compiler automatically injects destructors (`drop`) and registered `$defer` blocks along that specific jump edge in strict LIFO order.
  3. **Aliasing XOR Mutability Preservation**: No two concurrently reachable `++>>` parallel branches may capture overlapping `$mut_ref` borrows; merges at `>>++` unify lifetimes cleanly.

```vetra
$label: "retry_ingress";
@decrypt_step -?[auth_stale === true]->> $jump(@refresh_keys) ->> $jump(@retry_ingress);
```

## 4.4 Inbuilt Error Handling (`$try`, `$catch`, `$finally`, `$defer`, `$raise`, `$retry`, `$saga`, `$dlq`)
- Fault paths are first-class visual and executable graph edges (`-!>`):
```vetra
$try: "payment_tx" {
    $defer { ledger_lock.release(); }            # Guaranteed to run on Ok, -!> Err, or $jump exit!

    @reserve_inventory ->> @charge_card ->> @emit_receipt;

    # Inline exponential backoff retry on transient network error
    @charge_card -!>[TransientNetErr] ->> $retry($attempts <- 4; $backoff_ms <- 25; $jitter <- true) {
        $on_exhausted: $raise(PaymentErr::GatewayUnavailable);
    };
} $catch(PaymentErr e) {
    # Reverse-topological Saga rollback of already completed forward steps (@reserve_inventory)
    $saga_rollback("payment_tx") ->> @dlq_sink(e);
} $finally {
    metrics.inc("tx_completed");
}
```

---

# 5. PASSING LANGUAGE CONSTRUCTS INTO FLOWCHARTS (`$pass` & `$bind`)

While control flow lives **inside** the flowchart, application data structures, OOP objects, helper routines, state machines, rules, and decorators are **passed into** the flowchart through its typed **`(...)` signature** and **`$pass { ... }` dependency injection block**:

| Language Construct Passed In | How It Is Passed Into `$flowchart` | Operations Inside Flowchart Nodes |
| :--- | :--- | :--- |
| **Containers & Buffers** (`$arr`, `$list`, `$dict`, `$queue`, `$buf`, `$reg`, `$chan`, `$rob`, `$vmem`) | `$pass { $mut_ref $queue[Job] q; $ref $dict[str,u32] cfg; $buf[FIFO:f32:1024] ring; }` | Nodes enqueue/dequeue (`q.push`, `v <- ch`), index, shift-rotate, DMA-map; borrow checker splits disjoint borrows across `++>>` forks. |
| **Structs & Classes** (`$struct`, `$cls` / `$obj`) | `$pass { $mut_ref BillingEngine eng; UserRecord usr; }` | Nodes call class methods (`eng.score(usr)`), read/mutate attributes (`eng.$last_code`), construct new `$struct`s. |
| **Functions & Routines** (`$fn`, lambdas, `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`, `$worker_pool`) | `$pass { $fn parse_fn; $nano_routine hash_nr; $worker_pool pool; }` | Bind directly to execution nodes (`$node: decode @subproc(fn <- parse_fn)` or `~> hash_nr(key)`), lowering to exact H-T-W-R tiers. |
| **State Machines (`$stmac`)** | `$pass { $mut_ref $stmac:"session_fsm" fsm; }` | Nodes call `fsm.transition(evt)`, branch in `$if`/`$switch` directly on `fsm.is_state(&$state_active)` (each state an individual `$struct: $state_*`), or drive nested protocols. |
| **Rule Tables (`$cl`) & Decorators (`$@`)** | `$pass { $cl policy_cl; }; $@ TimedTrace;` | `$cl` powers multi-way decision diamonds; `$@` wraps individual nodes, subgraphs, or the entire generated `$pipeline`. |
| **Generics, Traits & Stdlibs** (`<T: Trait>`, `$std::*`, `$std:$file:*`) | `$flowchart: "etl"<T: CsvDeserialize>(...) { $pass { CsvReader[T] r; CryptoBox c; } }` | Full compile-time monomorphization + zero-copy access to every `$std::*` / `$std:$file:*` library inside nodes. |

---

# 6. SWITCHABLE FLOWCHARTS, CANARY SPLITS, CIRCUIT BREAKERS & RCU HOT-SWAP

Complicated production pipelines rarely remain static. `$std::flowchart::switch` introduces **`$switch_group`**—a named multi-variant subgraph slot inside a flowchart that swaps live topologies with zero packet loss:

```vetra
$switch_group: "inference_route" {
    $default_variant: "gpu_fp16";
    $drain_policy: DrainOnSwitchPolicy::QuiescentRobBarrier;   # Wait for in-flight $rob tags on old variant

    $variant: "gpu_fp16" {
        @tensor_pack =>> @gpu_matmul_kernel =>> @dequantize;
    }

    $variant: "cpu_quant_int8" {
        @avx512_vnni_quant ->> @cpu_thread_pool;
    }

    $variant: "shadow_canary_v2" {
        @gpu_matmul_v2 -.->> $mirror_node("telemetry_diff");
    }

    $switch_rules: {
        # 1. Traffic-Controller backpressure trigger ($tc watermark)
        $when($tc:"gpu_tc".load_pct > 85%):     $select_variant("cpu_quant_int8");
        $when($tc:"gpu_tc".load_pct < 35%):     $select_variant("gpu_fp16");

        # 2. Automatic Circuit Breaker on high error rate
        $circuit_breaker(target: "gpu_fp16", err_rate_gt: 5%, window_ms: 5000, cooldown_ms: 15000)
            -> $fallback_variant("cpu_quant_int8");

        # 3. Weighted A/B Canary Split (traffic splitting)
        $weights: { "gpu_fp16": 90%, "shadow_canary_v2": 10% };
    }
}
```

### Lock-Free Atomic RCU Epoch Switching (`switch_variant`)
When runtime code executes `my_pipeline.switch_variant("inference_route", "cpu_quant_int8")`:
1. The dispatcher atomically increments the 64-bit RCU epoch counter and updates the active variant slot pointer (`memory_order_release`).
2. New ingress tokens immediately enter the new variant topology.
3. Tokens tagged with prior epoch IDs complete cleanly through their remaining downstream stages and retire in-order via `$rob`, guaranteeing **zero dropped payloads** and **zero corrupt half-migrated state**.

---

# 7. LOWERING, STORING & RUNNING FLOWCHARTS AS `$pl` / `$pipeline` CONTAINERS

A compiled `$flowchart` is **stored directly as a `$pl` / `$pipeline` container** (`$pipeline` is the canonical full keyword alias of `$pl`, both declaring `$deps: [$std::flowchart]` when backed by a graph topology):

## 7.1 Materialization Matrix (Flowchart IR -> `$pl` / `$pipeline` Primitives)
| Flowchart Element | Lowered `$pipeline` / `$pl` Target Construct |
| :--- | :--- |
| `$node` / `Rect` / `Subproc` | `$stage` backed by inline block, `$fn`, `$routine`, `$micro_routine`, `$nano_routine`, or `$pico_routine` |
| Standard `->>` / Thick `=>>` edge | Clocked `$latch[StageA_StageB]` (in `serial`/`parallel` HW mode) or lock-free Vyukov `$chan[T]` |
| `$if` / `$match` / `$cl` diamond | Compiled `$cl` branch table + speculative `$rob` branch tag (`$flush` on misprediction) |
| `$for` / `$while` / `<<-` back-edge | Bounded loop controller stage with `$stall` on backpressure & `$forward` operand bypass |
| `$scatter` (`++>>`) & `$join` (`>>++`) | `BulkTaskScatterBuffer` + `ChaseLevWorkStealingDeque` + `RoutineWaitGroup` / `$worker_pool` |
| `$switch_group` / `$variant` | Lock-free RCU epoch dispatch table driven by `$tc` governor / `CircuitBreaker` |
| `$try` / `-!>` / `$retry` / `$saga` | `$std::errors` unwind landing pads, backoff timer wheel, and reverse-order `$saga` stack |
| Dotted `-.->>` / `$mirror_node` | Non-blocking async side-tap into `$std::profiler` or telemetry `$chan` |

## 7.2 Three Equivalent Ways to Store & Execute Flowchart Code
```vetra
# Form A: Flowchart program compiled & stored directly into $pl / $pipeline
$pl: "ingest_app" <- $flowchart(RawFrame frame) -> Result[CleanEvent, IngestErr] {
    $pass { $mut_ref $dict[u64, Session] sessions; $stmac:"proto_fsm" fsm; }
    ...
};

# Form B: Explicit $pipeline container referencing a named $flowchart dependency
$pipeline: ($name <- "ingest_app_v2"; $deps <- [$std::flowchart]; $flowchart <- &my_graph) {
    $pass: ($sessions <- &active_sessions; $fsm <- &proto_fsm);
    $threading: MIME;
    $pipelining: parallel;
    $issue_width: 4;
}

# Form C: $@ decorator syntax wrapping a $pl / $pipeline declaration
$@ flowchart_program(&my_graph, opt_level <- Aggressive)
$pipeline: "decorated_app" { $pass { ... } }

# Running, streaming, and controlling the stored $pl / $pipeline container:
start ingest_app;
$var: Result[CleanEvent, IngestErr] single_res <- frame |> ingest_app;
$var: Arr[Result[CleanEvent, IngestErr]:64] bulk_res <- frame_batch ||> ingest_app;
ingest_app.switch_variant("inference_route", "cpu_quant_int8");
pause ingest_app;
restart ingest_app;
hlt ingest_app;
```

---

# 7A. DIFFERENTIABLE PARAMETRIC PIPELINES (`$ppl` / `$parampipeline`) & FORCED-STATIC LAW (`$std::flowchart::parampipeline`)

While `$pl` / `$pipeline` executes general systems workflows over mutable non-parametric state, complex deep-learning architectures (**LLMs, Decoder/Encoder-Decoder Transformers, Mixture-of-Experts (`MoE`), Mamba/SSMs, Diffusion DiTs, and `GPipe` / `1F1B` / `ZeroBubble` pipeline-parallel graphs**) compile from `$flowchart` directly into a **`$ppl` / `$parampipeline`** container (`$deps <- [$std::flowchart, $std::dl]`):

1. **Forced `$static` Coercion on Non-Parametric Containers (`ERR_PPL_NON_STATIC_CONTAINER`)**: Inside any `$ppl` / `$parampipeline` block (and every `$pass` capture passed into a `$flowchart` targeting `FlowchartMode::ParamPipeline`), **ALL non-parametric containers** (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) are **automatically promoted/coerced to immutable `$static` compile-time constants/metadata**. Mutating a non-parametric container dynamically inside `$ppl` is rejected (`PplStaticViolationError`) **so no graph break or dynamic host-sync detachment can EVER cut off gradients**.
2. **Unbroken VJP / Gradient Continuity Across Complex Topologies (`GradientPathCutError`)**: Residual skips, Multi-Head / Grouped-Query Attention (`$pbuf` KV-cache + `$param` QKV/O projections), MoE Top-K expert fan-out (`++>>` + `$pslice` token dispatch) and combine fan-in (`>>++` + weighted merge), and recurrent `$parray` loops preserve full reverse-mode backward tape connectivity exclusively across the 9 Parametric Training Containers (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl`/`$parampipeline`).
3. **Hybrid ML (`$std::ml`) + DL (`$std::dl`) Non-Collision & Lane Partitioning (`FPE-E010` / `FPE-E011`)**: When a `$flowchart` mixes `$std::ml` pipelines/estimators with `$std::dl` neural modules inside `$ppl`, nodes are explicitly tagged into disjoint lanes (`$ml_lane` / `ml::*` frozen `$static` vs `$dl_lane` / `dl::*` differentiable `$param` vs `$bridge_lane` / `bridge::*` surrogate bridge). Compiler Stage 5d (`verify_ppl_ml_dl_disjointness`) guarantees zero overlapping step names, `$pdict` keys, or MoE expert slot ranges (`PplMlDlCollisionError` / `E6004`), and rejects unfitted/unfrozen mutable `$std::ml` objects (`UnfrozenMlInPplError` / `E6005`).

```vetra
$enum: PplLaneTag { DlDiff, MlStatic, HybridBridge }

$struct: PplLoweringConfig {
    bool force_non_parametric_static <- true; # Enforces $static on all non-$p* captures ($pass/local)
    bool verify_continuous_vjp_paths <- true; # Rejects accidental .detach() / severed edges (FPE-E009)
    bool verify_ml_dl_disjointness   <- true; # Enforces disjoint ml::* / dl::* / bridge::* lanes (FPE-E010/E011)
    str  pipeline_schedule           <- "1f1b"; # "gpipe" | "1f1b" | "interleaved_1f1b" | "zero_bubble"
    u32  num_microbatches            <- 8u;
    bool activation_checkpointing    <- true;
}

$cls: "PplPipelineHandle" {
    $attr: $ppl_ref: &$ppl;
    $mtd: "forward_backward_microbatches"(Any input_tokens, Any target_labels) -> Result[float64, FlowchartError];
    $mtd: "assert_all_non_param_static"() -> Result[void, FlowchartError];
    $mtd: "parameters"() -> $plist[$param[Any]];
    $mtd: "buffers"() -> $plist[$pbuf[Any]];
}
```

---

# 7B. EMBEDDED CODE NODES, `compile()` INTO ONE `$pl` / `$ppl` CONTAINER OBJECT, AND SELF-CLONING EXECUTION

A node body may be a fenced Vetra segment, written `id{{``` <Vetra code> ```}}` in flowchart text (the fence is a CommonMark-style backtick fence of three or more backticks, the closing fence at least as long, the info string `vetra` optional) or built with `FlowchartGraph::code_node(...)`. The segment may be statements, an expression, a `$fn` / `$lambda`, a `$struct`, a `$cls`, an `$impl` (`$trait`, `$enum`), another pipeline (`$pl` / `$ppl` or a nested flowchart) or a container (graph, queue, tree, list, array, dict, ...). Blocks before and after a code node *pass*, *call* and *return* values through ports, and `FlowchartGraph::compile()` turns the **entire** flowchart into one generated container object, a `$ppl` (with `$fw`, called as `obj(x)`) or a `$pl` (with the existing run API). The normative rules are rule book Section 13 (`FLW-CODE-01..76`); the parser side is engine Sections 4.5, 5.7 and 6.5; this section is the API.

## 7B.1 Syntax at a glance

````text
$pl: "pricing" <- $flowchart(u64 base, u32 bps) -> u64 {
    @src{{``` $ret (base, bps); ```}} ->> @fee{{```
        $fn: "fee"(u64 amount, u32 rate_bps) -> u64 { $ret amount * rate_bps / 10000; }
    ```}} -:["bind charge = fee.ret"]->> @total{{``` $ret base + charge; ```}} ->> $ret;
}
````

| Concept | Spelling | Rule |
| :--- | :--- | :--- |
| code node | `id{{``` ... ```}}` (Mermaid-subset), `@id{{...}}`, `$node: id {{...}}` | FLW-CODE-01 |
| longer fence for a body containing triple backticks | four or more backticks around the code | FLW-CODE-05 |
| kinds | `statement`, `callable`, `definition`, `state`, `subpipeline` (classified by content, override `@code(kind: ...)`) | FLW-CODE-17..19 |
| inputs | free names, or a first-item `$pass { T x <- default; }` header | FLW-CODE-26, 38 |
| outputs | `$ret`, the last expression, `$export: { a, b };` | FLW-CODE-27, 28 |
| binding | B1 `bind dst = src` edge label, B2 same name, B3 position | FLW-CODE-29..31 |
| call / return | flow call along an edge, direct call by name; the return value goes to the successors | FLW-CODE-32, 33 |

## 7B.2 Types

```vetra
$enum: CodeKind { Statement, Callable, Definition, State, Subpipeline }
$enum: PipelineKind { Pl, Ppl }
$enum: BindMode { Label, Name, Position, Scope, Default }
$enum: JoinDelivery { Merge, Tuple, Dict }
$enum: StateLife { Object, Run }
$enum: NodeKind {                       # library view of the 14 rule-book NodeKind values; Code carries its CodeKind
    Start, End, Process, Decision, Io, Subroutine, Fork, Join, Loop, WaitEvent, Error, Checkpoint, StopGrad,
    Code(CodeKind kind)
}

$struct: CodeBlock {
    str text;                    # the Vetra segment, LF-normalised, without the fences
    u8 fence_len <- 3;           # fence used when the node is printed back (never shorter than needed, FLW-CODE-05)
    str info <- "vetra";
}

$struct: Port {                  # a typed in-port or out-port of a code node (a FlowPort with a default)
    str name; str type_name; str ownership;     # "$own" | "$ref" | "$mut_ref" | "$value"
    bool is_required <- true;
    Option[str] default <- None;
}

$struct: PortBinding {           # one resolved binding on an edge (FLW-CODE-29)
    str edge_id; str dst; str src; BindMode mode;
}

$struct: CodeNodeInfo {          # what validate()/compile() learn about one code node
    str id; CodeKind kind; $list[Port] ports_in; $list[Port] ports_out; $list[str] defs; $list[str] effects;
    StateLife life; JoinDelivery join; Option[str] entry; ParallelClass parallel_class;
}
$enum: ParallelClass { Safe, StageOnly, Serial }

$cls: "PipelineObject" {                         # the ONE generated container object (FLW-CODE-57)
    $attr: $kind: PipelineKind;
    $attr: $class_name: str;
    $mtd: "kind"() -> PipelineKind;
    $mtd: "source"() -> str;                     # the generated Vetra text (definitions, class, container header)
    $mtd: "as_pl"() -> Option[$pl];              # Some for a $pl object
    $mtd: "as_ppl"() -> Option[$ppl];            # Some for a $ppl object
    $mtd: "init_args"() -> $list[Port];          # instantiation arguments ($pass bindings without default)
    $mtd: "run_ports"() -> $list[Port];          # per-run inputs: the flowchart parameter list
    $mtd: "instantiate"($dict[str, Any] args <- {}) -> Result[PipelineInstance, FlowchartLibError];
    $mtd: "stats"() -> CompileStats;
}

$cls: "PipelineInstance" {                       # an instantiated object ($init has run)
    $mtd: "run"(Any input) -> $handle[Result[Any, FlowchartError]];                          # $pl: x |> obj ; $ppl: obj(x)
    $mtd: "run_bulk"($list[Any] inputs) -> $handle[$list[Result[Any, FlowchartError]]];      # batch ||> obj
    $mtd: "run_parallel"($list[Any] inputs, ParallelPolicy policy <- ParallelPolicy::default()) -> $handle[Result[ParallelRun, FlowchartLibError]];
    $mtd: "parameters"() -> $plist[$param[Any]];                                             # $ppl only
    $mtd: "eval"() -> &$cslf;                                                                # $ppl: the $eval switch (std-dl 3.3)
}

$struct: CompileOptions {
    Option[PipelineKind] force_kind <- None;     # None: chosen by content (FLW-CODE-56)
    PlOptions pl <- PlOptions::default();
    PplLoweringConfig ppl <- PplLoweringConfig();
    bool emit_stmac <- false;
    bool use_stage_cache <- true;                # FLW-CODE-70
    ParallelPolicy parallel <- ParallelPolicy::default();    # clones used by compile itself (FLW-CLONE-14)
}

$struct: CompileStats { u32 code_nodes; u32 stages; u32 cache_hits; u32 cache_misses; u64 compile_ns; CloneStats clones; }
```

## 7B.3 Builders

`FlowchartGraph` and `FlowchartBuilder` gain the following methods; text input is accepted by `from_native` / `from_mermaid` (the Mermaid-subset extension is accepted only with `allow_code_extension <- true`).

```vetra
$cls: "FlowchartGraph" {
    # ... methods of Section 8.2 ...
    $static $method: "from_native"(str source, $dict[str, Any] bindings <- {}) -> Result[FlowchartGraph, FlowchartError];

    # code nodes
    $mtd: "code_node"(str id, str label, str source) -> Result[&$cslf, FlowchartLibError];      # label "" shows the id; source is the segment without fences
    $mtd: "code_node_kind"(str id, CodeKind kind) -> Result[&$cslf, FlowchartLibError];           # the @code(kind: ...) override
    $mtd: "code_node_option"(str id, str key, str value) -> Result[&$cslf, FlowchartLibError];    # entry, life, join, region
    $mtd: "connect_bound"(str from_id, str to_id, $list[(str, str)] bindings) -> Result[&$cslf, FlowchartLibError];  # edge with a bind list (dst, src)
    $mtd: "code_info"(str id) -> Result[CodeNodeInfo, FlowchartLibError];                          # ERR_FCL_NOT_CODE_NODE on any other node
    $mtd: "bindings"() -> $list[PortBinding];

    # lowering to the generated container object
    $mtd: "compile"(CompileOptions opt <- CompileOptions()) -> Result[PipelineObject, FlowchartLibError];
    $mtd: "to_pl"(PlOptions opt <- PlOptions::default()) -> Result[PipelineObject, FlowchartLibError];
    $mtd: "to_ppl"(PplLoweringConfig cfg <- PplLoweringConfig()) -> Result[PipelineObject, FlowchartLibError];
    $mtd: "compile_async"(CompileOptions opt <- CompileOptions()) -> $handle[Result[PipelineObject, FlowchartLibError]];   # graphs above 10^4 nodes

    # parallel (self-cloning) variants of the engine phases, Section 7B.8
    $mtd: "validate_parallel"(ParallelPolicy p <- ParallelPolicy::default()) -> $handle[Result[ValidationReport, FlowchartLibError]];
    $mtd: "layout_parallel"(LayoutEngine engine <- LayoutEngine::Dagre, ParallelPolicy p <- ParallelPolicy::default()) -> $handle[Result[LaidOutGraph, FlowchartLibError]];
    $static $method: "parse_parallel"(str source, DialectMode mode, ParallelPolicy p <- ParallelPolicy::default()) -> $handle[Result[FlowchartGraph, FlowchartLibError]];
}
```

`compile()` runs `validate()` (all passes of rule book Section 4 plus P5a to P5c), chooses `$pl` or `$ppl` (FLW-CODE-56), and lowers (FLW-CODE-67). `to_pl()` and `to_ppl()` force the kind: forcing `$pl` on a gradient-bearing graph, or `$ppl` on a graph with illegal constructs, reports the diagnostics of the target (`E6001`..`E6005`, `ERR_FPE_REGION_MIX`) wrapped as `ERR_FCL_COMPILE_FAILED`. Every `FlowchartError` of validation is carried as the `cause` of the library error with its positions, including the `embedded` position of a code diagnostic (FLW-CODE-08).

## 7B.4 Errors

Library errors of this section are the overflow band of `FlowchartLibError` (`E1-967000000..E1-967000039`, Section 8A.2): `ERR_FCL_CODE_BLOCK_INVALID` (a `code_node` source that does not parse or classify), `ERR_FCL_PORT_BINDING` (`connect_bound` names an unknown port, a duplicate `dst`, or a non-code target), `ERR_FCL_COMPILE_FAILED` (validation or lowering failed; `cause: FlowchartError`), `ERR_FCL_INSTANTIATE_ARGS` (the `$init` arguments do not match `init_args()`), `ERR_FCL_NOT_CODE_NODE` (a code API on another node), `ERR_FCL_PARALLEL_POLICY_INVALID`, `ERR_FCL_CLONE_FAULT` (Section 7B.8), and `ERR_FCL_CHECKPOINT_MISMATCH` (resume against a non-matching snapshot, resolving the former PENDING R3-FLW-04). The parser-side diagnostics (`ERR_FPE_CODE_*`, `ERR_FPE_BAD_ANNOTATION`, ...) are `FlowchartError`, Section 8 of the engine.

## 7B.5 Worked example 1: statements, a callable and the generated `$pl` object

```vetra
$import: { $std::flowchart; }

$fn: build_pricing() -> Result[PipelineObject, FlowchartLibError] {
    $var: FlowchartGraph g <- FlowchartGraph::new("pricing", FlowDirection::LeftRight);
    g.code_node("src", "", "$ret (base, bps);")?;
    g.code_node("fee", "Fee", "$fn: \"fee\"(u64 amount, u32 rate_bps) -> u64 { $ret amount * rate_bps / 10000; }")?;
    g.code_node("total", "", "$ret base + charge;")?;
    g.connect("src", "fee", LinkKind::Standard, "")?;                                  # B3: the tuple (base, bps) becomes (amount, rate_bps)
    g.connect_bound("fee", "total", [("charge", "fee.ret")])?;                         # B1: bind charge = fee.ret
    $ret g.compile();                                                                  # same graph as the text form of 7B.1
}

$test: "pricing_compiles_to_one_pl_object" {
    $var: PipelineObject o <- build_pricing()?;
    assert_eq(o.kind(), PipelineKind::Pl);
    $var: PipelineInstance p <- o.instantiate({})?;
    assert_eq(p.run((10_000u64, 250u32)).await?, Ok(10_250u64));
}
```
The generated object (abridged; the complete text is `o.source()`, and equals rule book example CX02):
```vetra
$cls: "Pricing" {
    $mtd: $init() { }
    $mtd: "fee"(u64 amount, u32 rate_bps) -> u64 { $ret amount * rate_bps / 10000; }
    $mtd: "$_c_src"(u64 base, u32 bps) -> u64 {          # fused stage: src, fee, total
        $var: (u64, u32) args <- (base, bps);
        $var: u64 charge <- $cslf.fee(args.0, args.1);
        $ret base + charge;
    }
}
$pl: ($name <- "pricing"; $deps <- [$std::flowchart]; $object <- "Pricing"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "src" <- $micro_routine:"Pricing.$_c_src"(base, bps);
}
```

## 7B.6 Worked example 2: definitions, `state` containers and a direct call

```vetra
$fn: build_router() -> Result[PipelineObject, FlowchartLibError] {
    $var: FlowchartGraph g <- FlowchartGraph::from_native("""
        $pl: "router" <- $flowchart(str ip, str path) -> str {
            $node: types {{```
                $enum: Verdict { Allow, Deny }
                $struct: Hit { str ip; u32 n; }
            ```}}
            $node: seen {{``` $var: $dict[str, u32] counts <- {}; ```}} @code(life: object)
            $node: score {{``` $fn: "score"(&str ip) -> u32 { $ret ip.len() as u32; } ```}}
            @gate{{```
                counts[ip] <- counts.get(ip).unwrap_or(0u) + 1;
                $ret if (score(&ip) + counts[ip] > 20u) { Verdict::Deny } else { Verdict::Allow };
            ```}} ->> @answer{{``` $ret match (v) { Verdict::Allow => path, Verdict::Deny => "denied" }; ```}} ->> $ret;
        }
    """)?;
    $ret g.to_pl(PlOptions::default());
}
```
`types` is a `definition` node (hoisted, no stage), `seen` a `state` node (`life: object`, a field initialised in `$init`), `score` a *service callable* (no executable edge), `gate` a `statement` that reads and writes `counts` (a writable object-lifetime container: all accessors are in one stage, FLW-CODE-42(b), so the graph is also *not* data-parallel, FLW-CLONE-16), `answer` binds `v` positionally from `gate`. The writable `state` makes `parallel_class` of the region `serial`: `run_parallel` uses one clone for it.

## 7B.7 Worked example 3: the whole flowchart as a `$ppl` object, called with `$fw`

```vetra
$fn: build_block() -> Result[PipelineObject, FlowchartLibError] {
    $var: FlowchartGraph g <- FlowchartGraph::from_native("""
        $flowchart: "block" (TorchTensor[float32] x) -> TorchTensor[float32] {
            $node: lin {{```
                $cls: "Lin" {
                    $field: $param[float32] w;
                    $mtd: $init(usize d_in, usize d_out) { $cslf.w <- $param[float32].randn([d_in, d_out]); }
                    $mtd: $fw(TorchTensor[float32] h) -> TorchTensor[float32] { $ret h @ $cslf.w; }
                }
            ```}}
            $node: proj {{``` $var: Lin fc <- Lin(16, 16); ```}}
            @norm{{``` $ret rms_norm(x); ```}} ->> @mix{{``` $ret fc(h); ```}} ->> @res{{``` $ret x + y; ```}} ->> $ret;
        }
    """)?;
    $ret g.compile();                       # a $param-bearing module is gradient-bearing: the object is a $ppl (FLW-CODE-56)
}

$test: "block_is_a_ppl_object_with_fw" {
    $var: PipelineObject o <- build_block()?;
    assert_eq(o.kind(), PipelineKind::Ppl);
    $var: PipelineInstance net <- o.instantiate({})?;
    assert_eq(net.parameters().len(), 1u);                   # fc.w
    net.eval();
    $var: TorchTensor[float32] y <- net.run(x_batch).await?;  # the object call obj(x): $fw
    assert_eq(y.shape(), x_batch.shape());
}
```
The generated source is rule book example CX21 (`$cls: "Block"` with `$field: Lin fc`, the stage methods and `$mtd: $fw(TorchTensor[float32] x)`, plus the `$ppl:` header with `$object <- "Block"`).

## 7B.8 Self-cloning and graceful degradation: `ParallelPolicy`, `CloneBudget`, `run_parallel`, stats

The engine can clone itself for large jobs and degrade back to fewer clones without changing any result (rule book Section 14, engine Section 7A). The API:

```vetra
$enum: ClonePriority { P0, P1, P2 }

$struct: CloneBudget {                       # what a job may consume (FLW-CLONE-17, 20)
    u32 max_clones <- 0u;                    # 0: min(worker count of the $tc pool, 64)
    u32 tenant_max_clones <- 16u;            # per task_namespace_id
    u64 clone_mem_bytes <- 67108864u;        # 64 MiB reserved from the tenant's $vmem quota per clone
}

$struct: ParallelPolicy {
    u32 min_clones <- 1u;
    u32 max_clones <- 0u;                    # 0: min(worker count, 64); the absolute ceiling clone_hard_cap = 256 cannot be raised
    u32 clone_theta <- 8u;                   # work units per clone in the scaling formula
    u32 work_unit_items <- 256u;
    u64 parallel_min_bytes <- 1048576u;      # parse; the parse_async threshold
    u32 parallel_min_nodes <- 10000u;        # validate, layout, lowering; the *_async threshold
    CloneBudget budget <- CloneBudget();
    ClonePriority priority <- ClonePriority::P1;
    u32 clone_idle_ms <- 2000u;              # idle timeout before scale-down
    bool strict <- false;                    # true: a refused or unsafe spawn is an error instead of a degradation
    bool verify <- false;                    # verify_parallel: also run single-clone and compare (always on in $test)
    $static $method: "default"() -> ParallelPolicy;
    $mtd: "validate"() -> Result[void, FlowchartLibError];     # ERR_FCL_PARALLEL_POLICY_INVALID
}

$struct: CloneStats {
    u32 clones_spawned; u32 clones_peak; u32 clones_refused; u32 clones_lost;
    u64 units_total; u64 units_retried; u64 units_stolen;
    u64 spawn_latency_ns_p50; u64 spawn_latency_ns_p99; u32 queue_depth_max; u32 drain_count;
    Option[str] degraded_reason;             # e.g. "writable object state", "budget", "os pressure", "no deterministic flag"
    f64 speedup_estimate; u64 merge_ns; u64 wall_ns;
}

$struct: ParallelRun { $list[Result[Any, FlowchartError]] results; CloneStats stats; }    # results in input order, identical to the single-clone run
```

| API | Class | Notes |
| :--- | :--- | :--- |
| `PipelineInstance::run_parallel(inputs, policy)` | `ASYNC` | data-parallel replicas of the object over index ranges of `inputs`; results retired in input order (FLW-CLONE-09); a parallel-unsafe region runs on one clone and sets `degraded_reason` |
| `FlowchartGraph::parse_parallel / validate_parallel / layout_parallel` | `ASYNC` | partitioning at statement / SCC / component boundaries with an order-preserving merge (FLW-CLONE-13..15) |
| `ParallelPolicy::validate`, `CloneStats` snapshot | `COMPUTE` | |
| clone spawn, drain, merge | `ASYNC` | through `$vetra_host_ctrl`, `$clone_warm_pool`, `$rate_limiter`; the only gates are the engine's registered minimal gates |

Behaviour in short: the job starts with `min_clones`; when the input size, the node count, the queue depth or the `$tc` telemetry crosses its threshold the coordinator scales up by `min(Pool_max, Pool_base * 2^ceil(log2(depth / theta)))`; when the load stays below `$clone_despawn_solo_wm` it drains clones (finish or checkpoint at a safepoint, hand results to the coordinator, release `$vmem`, terminate); under OS pressure it drains to one clone; a lost clone's units are re-run (idempotent); a catastrophic fault re-runs the rest single-clone. **Results are identical for every clone count** (values, order, the error of the lowest failing index, diagnostics order); for a `$ppl` the loss, gradients and updates are bit-exact for a fixed `num_microbatches` and the `deterministic` kernel flag (FLW-CLONE-12).

```vetra
$fn: score_all(PipelineInstance p, $list[Any] items) -> $handle[Result[ParallelRun, FlowchartLibError]] {
    $var: ParallelPolicy pol <- ParallelPolicy::default();
    pol.min_clones <- 1u;
    pol.max_clones <- 8u;
    pol.budget.clone_mem_bytes <- 134217728u;       # 128 MiB per clone
    $ret p.run_parallel(items, pol);
}

$test: "run_parallel_equals_run_for_every_clone_count" {
    $var: PipelineInstance p <- build_pricing()?.instantiate({})?;
    $var: $list[Any] items <- (0u64..10_000u64).map($lambda(i): (i * 100u64, 250u32)).collect();
    $var: ParallelRun one <- p.run_parallel(items, ParallelPolicy{ min_clones: 1u, max_clones: 1u }).await?;
    for ($var: u32 c in 2u..9u) {
        $var: ParallelRun many <- p.run_parallel(items, ParallelPolicy{ min_clones: c, max_clones: c, verify: true }).await?;
        assert_eq(many.results, one.results);        # same values, same order
    }
}

$test: "writable_state_degrades_to_one_clone" {
    $var: PipelineInstance p <- build_router()?.instantiate({})?;
    $var: ParallelRun r <- p.run_parallel(request_batch(5_000), ParallelPolicy{ min_clones: 8u, max_clones: 8u }).await?;
    assert_eq(r.stats.clones_peak, 1u32);
    assert_eq(r.stats.degraded_reason, Some("writable object state"));
}

$test: "strict_policy_rejects_an_unsafe_parallel_request" {
    $var: ParallelPolicy pol <- ParallelPolicy{ min_clones: 4u, max_clones: 4u, strict: true };
    $match (build_router()?.instantiate({})?.run_parallel(request_batch(5_000), pol).await) {
        Err(FlowchartLibError::ERR_FCL_CLONE_FAULT) => $fail("an unsafe region is a degradation, not a clone fault"),
        Ok(_) => $fail("strict must reject"),
        Err(_) => (),
    }
}

$bench: "run_parallel_pricing_100k_clones_1_vs_8"(iterations: 10, warmup: 2) {
    black_box(pricing_instance.run_parallel(items_100k, ParallelPolicy{ min_clones: 8u, max_clones: 8u }));
}
```
Observability: `CloneStats` (above), the hooks `OnCloneSpawn`, `OnCloneDrain`, `OnCloneFault` of `FlowchartHookBridge` (observe-only), and the clone ids in `FlowchartExecutionTrace`. Limits and DoS protection: tenant cap, per-clone memory reservation inside the tenant's quota, `clone_hard_cap = 256`, spawn rate limiting by the `$rate_limiter`, and the parse/graph limits of `FlowchartLimits` bound the amplification of hostile input (FLW-CLONE-20).

> **PENDING CONVENTION (R3-FLW-10..R3-FLW-20)**: the surface forms, the `@code` annotation, the `bind` label, `$export` / `$pass` inside blocks, the `$object` header item, automatic `$ppl` selection and the clone policy defaults are proposals of the rule book (Section 12); this section implements them as written.

---

# 8. CORE TYPES, GRAPH VALIDATION & BIDIRECTIONAL RENDERING

## 8.1 Core Enumerations (`$enum`)
```vetra
$enum: FlowDirection { TopDown, BottomUp, LeftRight, RightLeft }

$enum: FlowShape {
    Rect, Rounded, Stadium, Subroutine, Cylinder, Circle, DoubleCircle,
    SmallCircle, FramedCircle, Asymmetric, Flag, Diamond, Hexagon,
    ParallelogramRight, ParallelogramLeft, TrapezoidTop, TrapezoidBottom,
    Triangle, FlippedTriangle, ForkJoinBar, Hourglass, Bolt,
    NotchedRect, LinedRect, DividedRect, StackedRect, TaggedRect, SlopedRect,
    WindowPane, BowTieRect, LinedCylinder, HorizontalCylinder, DirectStorage,
    Document, MultiDocument, LinedDocument, TaggedDocument, DelayHalfRound,
    CurvedTrapezoid, BraceLeft, BraceRight, BracesBoth, TextOnly, Icon, Image
}

$enum: LinkKind { Standard, Thick, Dotted, Invisible, Open, EventCircle, FaultCross, ErrorDetour, LoopBackEdge }
$enum: ArrowHead { None, Arrow, OpenCircle, Cross, ReverseArrow }
$enum: DialectMode { SimpleFlow, MermaidStrict, NativeCollisionFree, Hybrid }

$enum: SwitchTrigger {
    ComptimeFeatureFlag, PerPacketPredicate, DecisionTableCl,
    TrafficWatermark, CircuitBreaker, WeightedCanaryAB, RuntimeEpochSwap
}

$enum: CyclePolicy { DisallowCycles, RequireMaxItersGuard, ExplicitInfiniteDaemonLoop }
$enum: JoinMode { WaitAll, WaitAnyRace, WaitFirstN, WaitQuorum }
$enum: LayoutEngine { Auto, Dagre, Elk, OrthogonalHardware }
$enum: RenderTarget { MermaidMmd, GraphvizDot, SvgVector, JsonIR, AnsiUnicodeAscii }
```

## 8.2 Core Data Structures & Engine API (`$struct`, `$cls`)
```vetra
$struct: FlowPort {
    $name: str;
    $type_name: str;
    $ownership: str;            # "$own" | "$ref" | "$mut_ref" | "$value"
    $is_required: bool;
}

$struct: FlowNode {
    $id: str;
    $label: str;
    $shape: FlowShape;
    $kind: str;                 # "exec" | "if" | "match" | "for" | "while" | "loop" | "par_for" | "switch" | "label" | "jump" | "subflow" | "gate" | "scatter" | "join" | "try" | "catch" | "retry" | "saga" | "dlq" | "mirror" | "ret" | "checkpoint" | "stop_grad" | "code" | "code"
    $routine_tier: str;         # "fn" | "routine" | "micro_routine" | "nano_routine" | "pico_routine"
    $max_iters: uint64;         # Non-zero for bounded loop / feedback cycle nodes
    $in_ports: Arr[FlowPort:8];
    $out_ports: Arr[FlowPort:8];
    $classes: $list[str];
}

$struct: FlowEdge {
    $id: uint64;
    $from_node: str;
    $to_node: str;
    $kind: LinkKind;
    $left_head: ArrowHead;
    $right_head: ArrowHead;
    $label: str;
    $guard_expr: str;           # Optional conditional predicate (-?[guard]->>)
    $switch_variant: str;       # Optional -@[switch:variant]->> binding
    $error_type: str;           # Optional -!>[ErrType]->> binding
    $rank_span: uint8;          # Link length hint (--> vs ---->)
    $is_back_edge: bool;        # True for cycle feedback edge (<<-)
}

$struct: FlowSubgraph {
    $id: str;
    $title: str;
    $direction: FlowDirection;
    $node_ids: $list[str];
    $child_subgraphs: $list[str];
    $is_isolated_scope: bool;
}

$struct: SwitchVariant {
    $name: str;
    $subgraph_id: str;
    $weight_pct: uint8;
    $trigger: SwitchTrigger;
    $is_mirror_shadow: bool;
}

$struct: SwitchGroup {
    $group_id: str;
    $default_variant: str;
    $active_epoch: $atomic[uint64];
    $variants: $list[SwitchVariant];
    $err_trip_threshold_bps: uint16;
    $cooldown_ms: uint32;
}

$struct: VariantStats {
    $variant_name: str;
    $epoch_id: uint64;
    $invocations: $atomic[uint64];
    $errors: $atomic[uint64];
    $active_in_flight: $atomic[uint32];
    $p99_latency_ns: uint64;
}

$struct: ValidationReport {
    $is_valid: bool;
    $scc_cycle_count: uint32;
    $unguarded_cycles: $list[str];
    $unreachable_nodes: $list[str];
    $dead_end_nodes: $list[str];
    $jump_borrow_errors: $list[str];
    $port_type_mismatches: $list[str];
    $diagnostics: $list[str];
}

$struct: FlowchartExecutionTrace {
    $trace_id: uint64;
    $visited_nodes: $list[str];
    $taken_edges: $list[uint64];
    $active_variants: $dict[str, str];
    $loop_iterations: $dict[str, uint64];
    $total_ns: uint64;
    $terminated_by: str;        # "ret" | "error" | "dlq" | "saga_rollback" | "paused_gate"
}

$cls: "FlowchartGraph" {
    $attr: $name: str;
    $attr: $direction: FlowDirection;
    $attr: $dialect: DialectMode;
    $attr: $cycle_policy: CyclePolicy;
    $attr: $layout_engine: LayoutEngine;

    # Construction & Parsing
    $mtd: "new"(str name, FlowDirection dir <- FlowDirection::LeftRight) -> FlowchartGraph;
    $mtd: "from_mermaid"(str mmd_source, $dict[str, Any] node_bindings <- {}) -> Result[FlowchartGraph, FlowchartError];
    $mtd: "load_mmd_file"(str path, $dict[str, Any] node_bindings <- {}) -> Result[FlowchartGraph, FlowchartError];

    # Validation & Static Analysis (Tarjan SCC, Dominators, Borrow-Check, Port Types)
    $mtd: "validate"() -> ValidationReport;

    # Compiling & Materializing directly into runnable $pl / $pipeline container
    $mtd: "to_pipeline"($dict[str, Any] passed_bindings, str pipeline_mode <- "parallel") -> Result[$pipeline, FlowchartError];

    # Live Switching, Telemetry & Exporters
    $mtd: "to_mermaid"(bool highlight_hot_path <- false) -> str;
    $mtd: "to_dot"() -> str;
    $mtd: "to_svg"(LayoutEngine engine <- LayoutEngine::Dagre) -> str;
    $mtd: "to_json_ir"() -> str;
    $static $method: "from_json_ir"(str ir) -> Result[FlowchartGraph, FlowchartLibError];
    $mtd: "load_mmd_file_async"(str path, $dict[str, Any] node_bindings <- {}) -> $handle[Result[FlowchartGraph, FlowchartLibError]];
    $mtd: "to_ansi_ascii"() -> str;
    $mtd: "to_ansi_box"(BoxStyle style <- BoxStyle::UnicodeRounded, AnsiTheme theme <- AnsiTheme::DarkSlate) -> str;
    $mtd: "display"(BoxStyle style <- BoxStyle::UnicodeRounded, AnsiTheme theme <- AnsiTheme::DarkSlate) -> void;
}

# Simple Flowchart Display & Compilation Helper Functions
$fn: "quick_flow"($list[str] stage_titles, FlowDirection dir <- FlowDirection::LeftRight) -> FlowchartGraph;
$fn: "print_flowchart"(FlowchartGraph graph, BoxStyle style <- BoxStyle::UnicodeRounded, RenderConfig cfg <- RenderConfig::default()) -> void;
$fn: "compile_from_mermaid"(FlowchartGraph raw_mermaid, $dict[str, Any] $bind <- {}) -> Result[$pipeline, FlowchartError];

$cls: "FlowchartPipelineHandle" {
    $attr: $pipeline_ref: &$pl;
    $mtd: "exec"(Any input_payload) -> Result[Any, FlowchartError];
    $mtd: "switch_variant"(str switch_group_id, str target_variant) -> Result[uint64, FlowchartLibError];     # ASYNC (drains in-flight tokens); switch_variant_async -> $handle[...]
    $mtd: "active_variant"(str switch_group_id) -> Option[str];
    $mtd: "resume_gate"(str gate_node_id, Any approval_token) -> Result[void, FlowchartError];
    $mtd: "last_trace"() -> FlowchartExecutionTrace;
    $mtd: "variant_metrics"(str switch_group_id) -> $list[VariantStats];
}

$cls: "FlowchartBuilder" {
    $attr: $graph: FlowchartGraph;
    $mtd: "begin"(str name, FlowDirection dir <- FlowDirection::LeftRight) -> FlowchartBuilder;
    $mtd: "add_node"(FlowNode node) -> &$cslf;
    $mtd: "connect"(str from_id, str to_id, LinkKind kind <- LinkKind::Standard, str guard <- "") -> &$cslf;
    $mtd: "add_switch_group"(SwitchGroup sg) -> &$cslf;
    $mtd: "build"() -> Result[FlowchartGraph, FlowchartError];
}

$cls: "FlowchartCompilerBridge" {
    $mtd: "lower_to_pipeline"(FlowchartGraph graph, $dict[str, Any] passed_bindings, str mode <- "parallel") -> Result[$pipeline, FlowchartError];
    $mtd: "compile_parampipeline"(FlowchartGraph graph, $dict[str, Any] passed_bindings, &PplLoweringConfig config) -> Result[PplPipelineHandle, FlowchartError];
    $mtd: "dump_pipeline_graph"($pipeline pipe, RenderTarget fmt <- RenderTarget::MermaidMmd) -> str;
}

# Built-in $@ Decorator Wrappers for Flowcharts, $pl & $ppl Pipelines
$dec: "flowchart_program"(FlowchartGraph graph, str opt_level <- "Aggressive") for [Pipeline] {
    $before: { pipeline.bind_flowchart_ir(&graph, opt_level); }
}
$dec: "flowchart_parampipeline"(FlowchartGraph graph, PplLoweringConfig config <- PplLoweringConfig()) for [ParamPipeline] {
    $before: { parampipeline.bind_differentiable_ir(&graph, &config); }
}
$dec: "flowchart_topology"(FlowchartGraph graph) for [Pipeline, ParamPipeline] {
    $before: { pipeline.attach_routing_topology(&graph); }
}
$dec: "switchable_route"(str switch_group_id, str default_variant) for [Pipeline, UsageBlock] {
    $before: { pipeline.register_switch_slot(switch_group_id, default_variant); }
}
$dec: "mermaid_diagram"(FlowDirection dir <- FlowDirection::LeftRight) for [Pipeline, StateMachine] {
    $after($result): { log(target.export_mermaid(dir)); }
}
```

---

# 8A. EXECUTION CLASSES, LIBRARY ERRORS, VALIDATION RULES, INTEROP & RENDER BACK-ENDS

## 8A.1 Execution classes (Hyper-Async)

A flowchart is a *description*; building, validating and rendering one is pure `COMPUTE`, and running one is whatever its lowered `$pl` / `$ppl` is. **No call in this library is a `SYNC-GATE`**; the only gates involved are the engine-owned atomic `__pipeline__` slot commit when a token is issued and the RCU epoch pointer publish of Section 6 (a single atomic store, `memory_order_release`), neither of which user code can call.

| API | Class | Notes |
| :--- | :--- | :--- |
| `FlowchartGraph::new/from_mermaid/validate/to_mermaid/to_dot/to_svg/to_json_ir/to_ansi_*/display` | `COMPUTE` | `O(V + E)` (Sugiyama `O(V·E)` worst case); yields every 4096 nodes; `load_mmd_file` is `ASYNC` (file read, returns `$handle[Result[FlowchartGraph, FlowchartLibError]]`, twin `load_mmd_file_async`) |
| `FlowchartGraph::code_node/connect_bound/code_info/compile/to_pl/to_ppl`, `PipelineObject::instantiate` | `COMPUTE`; `compile_async` above `10^4` nodes | stage methods of the result are `ASYNC` by default, never `SYNC-GATE` (FLW-CODE-62) |
| `PipelineInstance::run/run_bulk/run_parallel`, `parse_parallel`, `validate_parallel`, `layout_parallel` | `ASYNC` | clones spawn through `$vetra_host_ctrl` (Section 7B.8) |
| `FlowchartGraph::to_pipeline`, `FlowchartCompilerBridge::lower_to_pipeline/compile_parampipeline` | `COMPUTE` (compile-time lowering); `*_async` twin when the graph has `> 10^4` nodes | result is an immutable `$pl`/`$ppl` |
| `FlowchartPipelineHandle::exec` | `ASYNC` | returns `$handle[Result[Any, FlowchartError]]`; the sync form in Section 8.2 is sugar for `.await?` on the calling routine |
| `FlowchartPipelineHandle::switch_variant` | `ASYNC` | completes when the old epoch drained according to `DrainOnSwitchPolicy`; the epoch pointer flip itself is non-blocking |
| `FlowchartPipelineHandle::resume_gate` | `COMPUTE` | publishes the approval token and wakes the parked token (the parked `$gate` node is an `ASYNC` suspension point, never an OS-thread block) |
| `FlowchartPipelineHandle::last_trace/variant_metrics/active_variant` | `COMPUTE` | snapshot reads of atomics |
| `PplPipelineHandle::forward_backward_microbatches` | `ASYNC` | pipeline-parallel schedule; completes via `$intr_cycle` |
| `FlowchartHookBridge::register_*` | `COMPUTE` | `O(1)`; handle drop unregisters |
| `$gate`, `$retry` backoff, `$wait` | `ASYNC` suspension points | timers come from the `$tc` timer wheel, not `sleep` |

```vetra
$enum: DrainOnSwitchPolicy {
    QuiescentRobBarrier,        # wait until every $rob tag of the old epoch retired (zero drop; default)
    ImmediateCut,               # new tokens use the new variant; old-epoch tokens are cancelled and re-issued on the new variant (idempotent nodes only)
    GracePeriod($ms)            # QuiescentRobBarrier with a deadline; on expiry unfinished tokens are rerouted as in ImmediateCut
}

$struct: FlowchartLimits {
    u32 max_nodes <- 1000000u;
    u32 max_edges <- 4000000u;
    u32 max_subgraph_depth <- 64u;
    u32 max_label_bytes <- 65536u;           # same default as the engine's ParseOptions (rule book FLW-LIM-02)
    u32 max_code_bytes <- 1048576u;           # per code block (rule book FLW-CODE-12)
    u32 max_fence_len <- 64u;
    u32 max_code_nodes <- 100000u;
    u32 max_code_ports <- 64u;
    u32 max_iters_default <- 1000000u;      # applied to <<- back edges that declare no $max_iters when CyclePolicy::RequireMaxItersGuard is relaxed by a lint override
}
```

## 8A.2 Library error enum (`FlowchartLibError`, `E9670..E9689`)

The parser/validator diagnostics `FPE-E001..E013` are the variants of `FlowchartError` (`E9270..E9289`, owned by [`flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md) Section 8.2) and the four `$ppl` diagnostics keep their `E6002..E6005` codes. The *runtime / API-level* conditions of this library are:

```vetra
@error_band("E9670..E9689", overflow: "E1-967000000..E1-967000039")
$enum: FlowchartLibError : u64 {
    ERR_FCL_UNKNOWN_SWITCH_GROUP = 9670,     # switch_variant / active_variant on an undeclared $switch_group
    ERR_FCL_UNKNOWN_VARIANT = 9671,
    ERR_FCL_SWITCH_DRAIN_TIMEOUT = 9672,     # DrainOnSwitchPolicy deadline expired and rerouting was forbidden (non-idempotent nodes)
    ERR_FCL_CIRCUIT_OPEN = 9673,             # circuit breaker open and no $fallback_variant configured
    ERR_FCL_WEIGHTS_INVALID = 9674,          # canary weights negative, or not summing to 100% +- 0.01 percentage points
    ERR_FCL_UNKNOWN_GATE = 9675,             # resume_gate on a node that is not a parked $gate
    ERR_FCL_GATE_TIMEOUT = 9676,             # $gate timeout with no $on_timeout edge
    ERR_FCL_BIND_MISSING = 9677,             # Mermaid node id has no entry in $bind / node_bindings
    ERR_FCL_BIND_TYPE_MISMATCH = 9678,       # bound function signature incompatible with node ports
    ERR_FCL_LIMIT_EXCEEDED = 9679,           # FlowchartLimits exceeded (nodes, edges, depth, label size)
    ERR_FCL_LAYOUT_ENGINE_UNAVAILABLE = 9680,# LayoutEngine::Elk requested but the elk backend is not linked
    ERR_FCL_RENDER_IO = 9681,                # exporter write failure
    ERR_FCL_JSON_IR_VERSION = 9682,          # to/from_json_ir schema version unsupported
    ERR_FCL_SAGA_COMPENSATION_FAILED = 9683, # a $saga compensating action itself failed (payload preserved in DLQ)
    ERR_FCL_RETRY_EXHAUSTED = 9684,          # $retry attempts exhausted and $on_exhausted absent
    ERR_FCL_TRACE_DISABLED = 9685,           # last_trace on a pipeline built without trace recording
    ERR_FCL_HOOK_REGISTRATION = 9686,        # hook target (graph/node/edge id) not found
    ERR_FCL_INTEROP_UNSUPPORTED = 9687,      # import of a construct with no flowchart equivalent (BPMN timer boundary, ASL Map with ItemReader)
    ERR_FCL_CANCELLED_TOKEN = 9688,          # a token cancelled by ImmediateCut surfaced to a non-idempotent consumer
    ERR_FCL_INTERNAL = 9689,
    # ---- overflow band E1-967000000.. (the classic band is full; registry rule R3-REG-04) ----
    ERR_FCL_CHECKPOINT_MISMATCH = E1-967000000,   # resume against a snapshot whose graph hash, version or resume set does not match (resolves R3-FLW-04)
    ERR_FCL_CODE_BLOCK_INVALID = E1-967000001,    # code_node source does not parse or classify
    ERR_FCL_PORT_BINDING = E1-967000002,          # connect_bound names an unknown port, a duplicate dst, or a non-code target
    ERR_FCL_COMPILE_FAILED = E1-967000003,        # compile() / to_pl() / to_ppl(): validation or lowering failed (cause: FlowchartError)
    ERR_FCL_INSTANTIATE_ARGS = E1-967000004,      # instantiate(args) does not match init_args()
    ERR_FCL_NOT_CODE_NODE = E1-967000005,         # code API called on a node that is not a code node
    ERR_FCL_PARALLEL_POLICY_INVALID = E1-967000006, # ParallelPolicy: min > max, max above clone_hard_cap, theta 0
    ERR_FCL_CLONE_FAULT = E1-967000007            # clone lost and unit retries plus the synchronous fallback exhausted
}
```

Mapping from legacy symbolic names used elsewhere in this document: `SwitchError` -> `ERR_FCL_UNKNOWN_SWITCH_GROUP` / `ERR_FCL_UNKNOWN_VARIANT` / `ERR_FCL_SWITCH_DRAIN_TIMEOUT`; `FlowchartParseError` -> `FlowchartError::ERR_FPE_*`; `CycleDetectedError` (unbounded `<<-`) -> `FlowchartError::ERR_FPE_UNGUARDED_CYCLE`. Hybrid-lane errors `FPE-E010`/`E011` remain `E6004`/`E6005`.

> **NOTE (overflow band, owner decision R3-REG-04)**: the classic band `E9670..E9689` is full (20 of 20); new variants use the mirror `E1-967000000..E1-967099999` (declared `E1-967000000..E1-967000039`, underlying type `u64`). The first member `ERR_FCL_CHECKPOINT_MISMATCH` resolves the former PENDING R3-FLW-04; the others serve Section 7B. The relocation question R3-FLW-00 is unchanged.

## 8A.3 Validation rules and report contents

`validate()` runs the passes below in order (all `COMPUTE`, total `O(V + E)` except where noted); each failure appends to the matching `ValidationReport` list and to `diagnostics` with its `FlowchartError` variant. The pass order, the additional decision / fork-join / region / `$ppl` passes and every rule id are defined in rule-book Sections 4 and 5.3; pass 9 (limits) is executed *first* (FLW-LIM-01) and keeps its number only for historical reference.

| Pass | Algorithm | Detects | Variant |
| :--- | :--- | :--- | :--- |
| 1 Structure | node/edge id table, shape and kind checks | duplicate ids, unknown shapes, missing entry/exit | `ERR_FPE_DUP_NODE_ID`, `ERR_FPE_UNKNOWN_SHAPE`, `ERR_FPE_NO_ENTRY` |
| 2 Reachability | BFS from entries | `unreachable_nodes`, `dead_end_nodes` (warnings) | `ERR_FPE_UNREACHABLE_NODE` |
| 3 Cycles | Tarjan SCC ([`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md) `tarjan_scc`) | `scc_cycle_count`; SCC without `$max_iters`/loop header = `unguarded_cycles` | `ERR_FPE_UNGUARDED_CYCLE` |
| 4 Jumps | dominator tree (Lengauer-Tarjan) + live-variable analysis | jump bypassing initialization or a `$defer` | `ERR_FPE_JUMP_SCOPE` |
| 5 Fork borrows | per-branch capture sets of `++>>` | overlapping `$mut_ref` | `ERR_FPE_FORK_BORROW_CONFLICT` |
| 6 Ports | type unification along edges | `port_type_mismatches` | `ERR_FPE_PORT_MISMATCH` |
| 7 Variants | exit-type check across `$variant`s | diverging exit types | `ERR_FPE_VARIANT_DIVERGENCE` |
| 8 Deadlock | join/back-edge analysis | `>>++` reachable only via an unbounded back edge | `ERR_FPE_DEADLOCK` |
| 9 Limits | `FlowchartLimits` | size/depth overruns | `ERR_FCL_LIMIT_EXCEEDED` |
| 5a-5c Code nodes | segment parse and classification, port binding, embedded type and borrow check (rule book Section 13.4) | `ERR_FPE_CODE_*` (overflow band of `FlowchartError`), `ERR_FPE_PORT_MISMATCH`, `E6001`..`E6004` in `ppl` regions | see engine 8.2 |

`ValidationReport::is_valid` is `true` iff no pass produced an error-class diagnostic (warnings do not invalidate).

## 8A.4 Render back-ends: Mermaid, DOT, SVG, JSON IR

| Back-end | API | Fidelity | Key mapping rules |
| :--- | :--- | :--- | :--- |
| Mermaid | `to_mermaid(highlight_hot_path)` | lossless for graphs that came from Mermaid (round trip yields identical node/edge sets); native-only constructs (`$switch_group`, `-!>`) are emitted as annotated subgraphs/`%%` comments | `FlowShape` -> `id@{ shape: ... }` for v11 shapes, classic bracket form for the 14 classic shapes; `LinkKind` -> `-->`, `==>`, `-.->`, `~~~`, `---`; guard edges -> `|guard|` labels; `highlight_hot_path` adds `linkStyle` red for `=>>` edges and edges with the highest `taken_edges` count |
| Graphviz DOT | `to_dot()` | structural | `FlowShape::Diamond` -> `shape=diamond`, `Stadium` -> `shape=box, style=rounded`, `Cylinder` -> `shape=cylinder`, `Hexagon` -> `shape=hexagon`, `Circle` -> `shape=circle`, `DoubleCircle` -> `shape=doublecircle`, `ParallelogramRight/Left` -> `shape=parallelogram`, `TrapezoidTop/Bottom` -> `shape=trapezium/invtrapezium`, `Document` -> `shape=note`; subgraph -> `subgraph cluster_<id>`; `LinkKind::Dotted` -> `style=dashed`, `Thick` -> `penwidth=3`, `Invisible` -> `style=invis`, `ArrowHead::OpenCircle` -> `arrowhead=odot`, `Cross` -> `arrowhead=tee`; `rankdir` from `FlowDirection` (`TB`,`BT`,`LR`,`RL`) |
| SVG | `to_svg(engine)` | layout + vector | `LayoutEngine::Dagre` = layered Sugiyama (rank by longest path, crossing minimisation by barycenter sweeps up to 24, Brandes-Kopf coordinates) shared with [`$std::graph::layout::sugiyama_layout`](../graphs/std-graphs-algorithms-library.md); `Elk` = orthogonal edge routing (needs the ELK backend, else `ERR_FCL_LAYOUT_ENGINE_UNAVAILABLE`); `OrthogonalHardware` = pipeline-diagram layout (stages as columns, latches as bars); `Auto` picks Dagre for DAGs and Elk for graphs with ports; output is deterministic for a fixed graph and has no external references (no scripts, no `href` to non-`#` targets) |
| JSON IR | `to_json_ir()` / `from_json_ir(str)` | exact | schema `{"version":1,"name","direction","dialect","nodes":[FlowNode],"edges":[FlowEdge],"subgraphs":[FlowSubgraph],"switch_groups":[SwitchGroup]}`; unknown `version` -> `ERR_FCL_JSON_IR_VERSION`; field order stable (alphabetical) so the IR is diff-able and content-addressable |
| ANSI box art | `to_ansi_box(style, theme)` | display only | box characters from `BoxStyle`; labels wrapped at `RenderConfig::max_label_width`; the 7-bit `AsciiPlain` style is the fallback when the terminal reports no UTF-8 |

Mermaid ingestion security: `click nodeId call fn()` handlers are *never executed* from `$mermaid`/`.mmd` input; they become a `$bind` lookup that must be provided explicitly by the program (`ERR_FCL_BIND_MISSING` otherwise). `click href` targets are kept only as data (rendered to SVG only for `http`/`https`/`mailto`/`#fragment` schemes; `javascript:` is dropped with warning `W_FC_UNSAFE_URL`, matching `ERR_FPE_UNSAFE_URL` in strict mode). HTML labels are escaped; `%%{init: ...}%%` directives that select `securityLevel: "loose"` are ignored.

## 8A.5 Interchange with other workflow notations (`$std::flowchart::interop`)

```vetra
$enum: InteropFormat { BpmnXml, AwsStatesLanguage, ArgoWorkflowYaml, AirflowDagPy, PlantUmlActivity, D2 }

$cls: "FlowchartInterop" {
    $mtd: "export"(const &FlowchartGraph g, InteropFormat fmt) -> Result[String, FlowchartLibError];
    $mtd: "import"(str source, InteropFormat fmt) -> Result[FlowchartGraph, FlowchartLibError];
}
```

| Format | Import | Export | Mapping highlights | Not mapped (`ERR_FCL_INTEROP_UNSUPPORTED` on import) |
| :--- | :--- | :--- | :--- | :--- |
| BPMN 2.0 XML (Camunda/Flowable) | yes | yes | task -> `Rect`, exclusive gateway -> `Diamond` with guard edges, parallel gateway -> `++>>`/`>>++`, error boundary event -> `-!>`, subprocess -> `$subgraph`/`Subroutine`, user task -> `$gate` | timer/compensation boundary events on loops, event-based gateways |
| AWS Step Functions (ASL JSON) | yes | yes | `Task` -> node, `Choice` -> `$if`/`$match`, `Parallel` -> scatter/join, `Map` (inline) -> `$par_for`, `Retry`/`Catch` -> `$retry`/`-!>`, `Wait` -> delay `$gate` | `Map` with `ItemReader`/distributed mode, `.waitForTaskToken` callbacks beyond `$gate` |
| Argo Workflows YAML | export, limited import | yes | DAG templates -> graph, `withItems` -> `$par_for`, `retryStrategy` -> `$retry` | artifacts repositories, suspend templates with `intermediate` params |
| Airflow DAG (Python) | export only | yes | operators -> nodes, `>>` dependencies -> `->>` | dynamic task mapping |
| PlantUML activity / D2 | export only | yes | readable diagrams for docs | -- |

Interop never executes foreign code: imports produce `FlowchartGraph` nodes whose bodies are empty stubs requiring `$bind` before `to_pipeline`.

## 8A.6 Worked example: build programmatically, validate, render three ways, hot-swap safely

```vetra
$import: { $std::flowchart; }

$fn: build_and_render() -> Result[(String, String, String), FlowchartLibError] {
    $var: FlowchartBuilder b <- FlowchartBuilder::begin("etl", FlowDirection::LeftRight);
    b.add_node(FlowNode{ $id: "read",  $label: "Read",   $shape: FlowShape::ParallelogramRight, $kind: "exec" });
    b.add_node(FlowNode{ $id: "check", $label: "Valid?", $shape: FlowShape::Diamond,            $kind: "if"   });
    b.add_node(FlowNode{ $id: "save",  $label: "Save",   $shape: FlowShape::Cylinder,           $kind: "exec" });
    b.add_node(FlowNode{ $id: "dlq",   $label: "DLQ",    $shape: FlowShape::DoubleCircle,       $kind: "dlq"  });
    b.connect("read", "check", LinkKind::Standard, "");
    b.connect("check", "save", LinkKind::Standard, "ok == true");
    b.connect("check", "dlq",  LinkKind::ErrorDetour, "ok == false");
    $var: FlowchartGraph g <- b.build().map_err($lambda(e): FlowchartLibError::ERR_FCL_INTERNAL)?;

    $var: ValidationReport rep <- g.validate();
    assert_true(rep.$is_valid);
    $ret Ok((g.to_mermaid(false), g.to_dot(), g.to_svg(LayoutEngine::Dagre)));
}

$fn: swap_safely(&FlowchartPipelineHandle h) -> Result[void, FlowchartLibError] {
    # ASYNC: completes once the old epoch drained (QuiescentRobBarrier); errors are typed
    $var: u64 epoch <- h.switch_variant("inference_route", "cpu_quant_int8").await?;
    assert_eq(h.active_variant("inference_route"), Some("cpu_quant_int8"));
    $ret Ok(());
}
```

---

# 9. FORMAL LIFECYCLE STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state inside `flowchart_program_orchestrator_fsm` is declared as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_fc_drafting          { $id: 0; $name: "FC_DRAFTING";          $epoch: uint64; }
$struct: $state_fc_validating_cfg    { $id: 1; $name: "FC_VALIDATING_CFG";    $scc_checked: bool; }
$struct: $state_fc_borrow_checking   { $id: 2; $name: "FC_BORROW_CHECKING";   $jumps_verified: bool; }
$struct: $state_fc_lowering_pipeline { $id: 3; $name: "FC_LOWERING_PIPELINE"; $stages_built: uint32; }
$struct: $state_fc_running_active    { $id: 4; $name: "FC_RUNNING_ACTIVE";    $in_flight: uint32; }
$struct: $state_fc_switching_epoch   { $id: 5; $name: "FC_SWITCHING_EPOCH";   $draining_rob: bool; }
$struct: $state_fc_fault_recovering  { $id: 6; $name: "FC_FAULT_RECOVERING";  $saga_unwound: bool; }

$stmac: ($name <- "flowchart_program_orchestrator_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fc_drafting;

    $transition: ($from <- &$state_fc_drafting, $to <- &$state_fc_validating_cfg, $guard <- (ast_complete == true)) {
        $current_state <- &$state_fc_validating_cfg;
    }
    $transition: ($from <- &$state_fc_validating_cfg, $to <- &$state_fc_borrow_checking, $guard <- (report.$is_valid == true)) {
        $current_state <- &$state_fc_borrow_checking;
    }
    $transition: ($from <- &$state_fc_borrow_checking, $to <- &$state_fc_lowering_pipeline, $guard <- (borrow_and_jumps_ok == true)) {
        $current_state <- &$state_fc_lowering_pipeline;
    }
    $transition: ($from <- &$state_fc_lowering_pipeline, $to <- &$state_fc_running_active, $guard <- (pipeline_armed == true)) {
        $current_state <- &$state_fc_running_active;
    }
    $transition: ($from <- &$state_fc_running_active, $to <- &$state_fc_switching_epoch, $guard <- (switch_requested == true)) {
        $current_state <- &$state_fc_switching_epoch;
    }
    $transition: ($from <- &$state_fc_switching_epoch, $to <- &$state_fc_running_active, $guard <- (old_epoch_in_flight === 0)) {
        $current_state <- &$state_fc_running_active;
    }
    $transition: ($from <- &$state_fc_running_active, $to <- &$state_fc_fault_recovering, $guard <- (unhandled_fault == true)) {
        $current_state <- &$state_fc_fault_recovering;
    }
    $transition: ($from <- &$state_fc_fault_recovering, $to <- &$state_fc_running_active, $guard <- (recovery_settled == true)) {
        $current_state <- &$state_fc_running_active;
    }
}
```

---

# 10. COMPLETE `$export` SURFACE & END-TO-END EXAMPLES

## 10.1 Module `$export` Table
```vetra
$export: {
    $enum: {
        FlowDirection, FlowShape, LinkKind, ArrowHead, DialectMode, FlowchartMode, PplLaneTag, DrainOnSwitchPolicy, InteropFormat, FlowchartLibError,
        CodeKind, PipelineKind, BindMode, JoinDelivery, StateLife, NodeKind, ParallelClass, ClonePriority,
        SwitchTrigger, CyclePolicy, JoinMode, LayoutEngine, RenderTarget, BoxStyle, AnsiTheme
    },
    $struct: {
        FlowPort, FlowNode, FlowEdge, FlowSubgraph, SwitchGroup, SwitchVariant,
        CodeBlock, Port, PortBinding, CodeNodeInfo, CompileOptions, CompileStats, CloneBudget, ParallelPolicy, CloneStats, ParallelRun,
        VariantStats, ValidationReport, FlowchartExecutionTrace, RenderConfig, PplLoweringConfig, FlowchartLimits, FlowchartHookPoint, FlowchartHookContext,
        $state_fc_drafting, $state_fc_validating_cfg, $state_fc_borrow_checking,
        $state_fc_lowering_pipeline, $state_fc_running_active,
        $state_fc_switching_epoch, $state_fc_fault_recovering,
        $state_auth_anon, $state_auth_verified, $state_auth_locked
    },
    $cls:    { PipelineObject, PipelineInstance, FlowchartGraph, FlowchartBuilder, FlowchartPipelineHandle, PplPipelineHandle, FlowchartCompilerBridge, FlowchartInterop, FlowchartHookBridge },
    $fn:     { quick_flow, print_flowchart, compile_from_mermaid },
    $stmac:  { flowchart_program_orchestrator_fsm },
    $dec:    { flowchart_program, flowchart_parampipeline, flowchart_topology, switchable_route, mermaid_diagram }
}
```

## 10.2 Example 1 — Complete Application Written Inside `$flowchart` & Stored as `$pl` (Inbuilt Control Flow + Passed-In Language Constructs)
```vetra
at $env:$path::$default <- "std.flowchart" get .
at $env:$path::$default <- "std.decorators" get .

# External state machine passed INTO the flowchart (every state is an individual $struct)
$struct: $state_auth_anon     { $id: 0; $name: "ANON"; }
$struct: $state_auth_verified { $id: 1; $name: "VERIFIED"; }
$struct: $state_auth_locked   { $id: 2; $name: "LOCKED"; }

$stmac: ($name <- "session_auth_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_auth_anon;
    $transition: ($from <- &$state_auth_anon, $to <- &$state_auth_verified, $guard <- (token_ok == true)) {
        $current_state <- &$state_auth_verified;
    }
    $transition: ($from <- &$state_auth_verified, $to <- &$state_auth_locked, $guard <- (fail_strikes >= 3)) {
        $current_state <- &$state_auth_locked;
    }
}

# External class, container, and function passed INTO the flowchart
$cls: "RateLimiter" {
    $attr: $max_rps: u32;
    $mtd: "allow"(u64 client_id) -> bool { $ret client_id != 0; }
}

$fn:"enrich_record"(OrderItem item, u32 tax_bps) -> CleanOrder {
    $ret CleanOrder { $id: item.id; $total_cents: item.price + ((item.price * tax_bps) // 10000); };
}

$var: RateLimiter global_limiter <- RateLimiter::new($max_rps <- 10000);
$var: $queue[CleanOrder] egress_q;
$var: $dict[str, u64] counters <- { "ok": 0, "rejected": 0 };

# Entire executable program written using inbuilt flowchart constructs + passed-in constructs,
# compiled and stored directly as a runnable $pl container!
$@ TimedTrace(label <- "ORDER_FLOW_APP")
$pl: "order_processor_pl" <- $flowchart(Arr[OrderItem:64] batch, u64 client_id) -> Result[u32, AppErr] {
    $direction: FlowDirection::TopDown;

    # Passed-in constructs bound cleanly with borrow guarantees
    $pass {
        $mut_ref RateLimiter limiter <- &mut global_limiter;
        $mut_ref $queue[CleanOrder] out_q <- &mut egress_q;
        $mut_ref $dict[str, u64] stats <- &mut counters;
        $mut_ref $stmac:"session_auth_fsm" auth <- &mut session_auth_fsm;
        $fn enrich <- enrich_record;
    }

    $var: u32 processed <- 0;

    $try: "order_tx" {
        $defer { auth.log_audit(client_id); }

        # Inbuilt $label + $if over passed-in $cls & $stmac state
        $label: "entry_gate";
        $if: "check_auth_and_rate"(auth.is_state(&$state_auth_locked) || !limiter.allow(client_id)) {
            true  ->> @reject_node { stats["rejected"]++; $raise(AppErr::Forbidden); };
            false ->> @for_entry;
        };

        # Inbuilt $for loop with $fc_continue and $fc_break
        $for: "for_entry"($var: u32 i <- 0; i < 64; i++) {
            @inspect_item ->> $if: "empty_slot"(batch[i].id == 0) {
                true  ->> $fc_continue("for_entry");
                false ->> $switch: "tier_route"(batch[i].tier) {
                    case 0:  ->> @fast_enrich {
                        $var: CleanOrder c <- enrich(batch[i], 500);
                        out_q.push(c);
                        processed++;
                    };
                    case 99: ->> $fc_break("for_entry");       # Sentinel stops batch cleanly
                    default: ->> @std_enrich {
                        $var: CleanOrder c <- enrich(batch[i], 825);
                        out_q.push(c);
                        processed++;
                    };
                };
            };
        } -:[batch_complete]->> @commit_ok {
            stats["ok"] += processed;
        } ->> $ret(Ok(processed));

    } $catch(AppErr err) {
        @handle_err ->> $ret(Err(err));
    }
};

# Execute the compiled flowchart directly as a $pl pipeline container!
start order_processor_pl;
$var: Result[u32, AppErr] res <- (my_batch, 42) |> order_processor_pl;
```

## 10.3 Example 2 — Switchable `$pipeline` Backed by `$tc` Congestion & Hot Runtime Swap
```vetra
at $env:$path::$default <- "std.flowchart" get .
at $env:$path::$default <- "std.routines" get { "TrafficControllerGovernor", "HyperthreadWorkerPool" }

$flowchart: "telemetry_fabric"(Packet p) -> ProcessedPkt {
    $pass {
        $tc:"fabric_tc" tc_gov;
        $worker_pool:"simd_pool" simd_w;
        $chan[ProcessedPkt] dlq_ch;
    }

    @ingress(p) =>> $switch_group: "compute_path" {
        $default_variant: "simd_fast";
        $drain_policy: DrainOnSwitchPolicy::QuiescentRobBarrier;

        $variant: "simd_fast" {
            @avx512_parse =>> @simd_score($pool <- simd_w);
        }
        $variant: "low_power_scalar" {
            @scalar_parse ->> @scalar_score;
        }
        $variant: "canary_ml" {
            @onnx_embed ->> @ml_score -.->> $mirror_node("ab_shadow_diff");
        }

        $switch_rules: {
            $when(tc_gov.queue_fill_pct() > 85%): $select_variant("low_power_scalar");
            $when(tc_gov.queue_fill_pct() < 30%): $select_variant("simd_fast");
            $weights: { "simd_fast": 95%, "canary_ml": 5% };
        }
    } -!>[ScoreErr: @to_dlq { dlq_ch <- p.as_dead_letter(); }] ->> $ret;
}

# Store and run as a parallel superscalar $pipeline with $std::flowchart dependency
$pipeline: ($name <- "telemetry_pl"; $deps <- [$std::flowchart]; $flowchart <- &telemetry_fabric) {
    $threading: MIME;
    $pipelining: parallel;
    $issue_width: 8;
    $rob: ($capacity <- 256; $in_order_commit <- true);
}

start telemetry_pl;
telemetry_pl.switch_variant("compute_path", "canary_ml");    # Zero-drop atomic RCU epoch swap!
$print(telemetry_fabric.to_mermaid(highlight_hot_path <- true));
$print(telemetry_fabric.to_ansi_ascii());
```

## 10.4 Example 3 — Cross-Subgraph Jump, Human Approval `$gate`, & Parallel Fan-Out/Barrier Join
```vetra
$flowchart: "deploy_workflow"(ReleaseArtifact art) -> DeployStatus {
    $pass { $cls:"KubeClient" k8s; $fn sign_verify; }

    $subgraph: "security_checks" {
        $direction: FlowDirection::LeftRight;
        @verify_sig { sign_verify(art) } ++>> (@sast_scan, @sbom_audit) >>++ $join(JoinMode::WaitAll);
    } -?[security_ok === false]->> $jump(@abort_deploy);

    # Suspend execution cleanly until operator signals resume
    @security_checks ->> $gate: "prod_approval"($timeout <- 30min) {
        $on_approved: ->> @rollout_k8s { k8s.apply(art); } ->> $ret(DeployStatus::Succeeded);
        $on_timeout:  ->> $jump(@abort_deploy);
    };

    $label: "abort_deploy";
    @rollback_step ->> $saga_rollback("deploy_workflow") ->> $ret(DeployStatus::Aborted);
}
```

## 10.5 Example 4 — Transformer + Mixture-of-Experts (`MoE`) LLM Flowchart Compiled Into `$ppl` / `$parampipeline`
```vetra
at $env:$path::$default <- "std.flowchart" get .
at $env:$path::$default <- "std.dl" get {
    "GroupedQueryAttention", "TopKRouter", "MoEExpertGroup", "RMSNorm", "RotaryEmbeddingYaRN", "CrossEntropyLoss"
}

# Compiled as a differentiable $ppl / $parampipeline container:
# ALL non-parametric containers in $pass/locals (cfg $dict, expert_ids $arr) are FORCED $static,
# guaranteeing unbroken gradient flow from CrossEntropyLoss back through MoE experts & GQA to embeddings!
$ppl: "llama_moe_8x7b_block" <- $flowchart($preg[float16] tokens_h, TorchTensor[i64] targets) -> ($preg[float16] logits, $preg[float32] total_loss) {
    $direction: FlowDirection::LeftRight;

    $pass {
        $param[float16] tok_emb_w;                # Learnable embedding weight ($param)
        $pbuf[float16]  kv_cache;                 # Stateful non-grad KV cache buffer ($pbuf)
        RMSNorm         attn_norm;                # RMSNorm weight ($param)
        GroupedQueryAttention gqa;                # Q/K/V/O projections ($param) + YaRN RoPE ($pbuf)
        TopKRouter      router;                   # Router gate projection ($param) -> $pslice dispatch
        $plist[MoEExpertGroup] experts;           # SwiGLU experts ($param) tracked via $plist
        $dict[str, usize] static_cfg;             # Non-parametric -> FORCED $static by $ppl!
    }

    @tok_lookup {
        $var: $preg[float16] h0 <- embed_lookup(tok_emb_w, tokens_h);
    } ->> @norm1 {
        $var: $preg[float16] h1 <- attn_norm(h0);
    } ->> @gqa_stage {
        $var: $preg[float16] attn_out <- gqa(h1, kv_cache);
    } ->> @res_add1 {
        # Residual skip preserves unbroken VJP gradient sum h0 + attn_out
        $var: $preg[float16] h2 <- h0 + attn_out;
    } ->> @moe_gate {
        # Top-K MoE scatter (++>>) -> active experts -> gather join (>>++) with sparse $pslice grads
        ($var: $pslice[float16] dispatch_idx, $var: $preg[float32] aux_lb_loss) <- router(h2, static_cfg["top_k"]);
    } ++>> (@expert_dispatch_0..static_cfg["num_experts"]) >>++ @moe_combine {
        $var: $preg[float16] h3 <- h2 + combine_experts(experts, dispatch_idx);
    } ->> @loss_head {
        $var: $preg[float32] total_loss <- cross_entropy(h3, targets) + (0.01 * aux_lb_loss);
    } ->> $ret((h3, total_loss));
};
```

## 10.6 Example 5 — Collision-Free Hybrid ML (`$std::ml`) + DL (`$std::dl`) Mixture-of-Experts (`$ppl`)
```vetra
at $env:$path::$default <- "std.flowchart" get .
at $env:$path::$default <- "std.ml" get { "ColumnTransformer", "HistGradientBoostingClassifier", "FreezePipelineForPpl", "HybridGradPolicy" }
at $env:$path::$default <- "std.dl" get { "GroupedQueryAttention", "SwiGLUFFN", "HybridExpertRouter", "HybridMixtureOfExpertsLayer", "CrossEntropyLoss" }

# Pre-fitted ML components are frozen BEFORE entering $ppl (rejects $state_ml_unfitted via E6005 / FPE-E011):
$ppl: "hybrid_gbdt_transformer_moe" <- $flowchart($preg[float32] x_emb, &$static Mat[float64] x_tab, TorchTensor[i64] targets) -> ($preg[float32] logits, $preg[float32] loss) {
    $direction: FlowDirection::LeftRight;

    $pass {
        $static ColumnTransformer              ml_tab_ct;      # $ml_lane ("ml::tab_ct") — immutable $static
        $static HistGradientBoostingClassifier ml_gbdt_expert; # $ml_lane ("ml::gbdt_0") — excluded from named_parameters()
        GroupedQueryAttention                  dl_gqa;         # $dl_lane ("dl::gqa")
        HybridExpertRouter                     hybrid_router;  # Routes disjointly to ml::* slots [0..2) & dl::* slots [2..10)
        $plist[SwiGLUFFN]                      dl_experts;     # $dl_lane ("dl::exp_*")
    }

    @ml_static_lane {
        # Runs in isolated host $tier0_cache lane; excluded from optimizer param_groups
        $var: $static Mat[float64] tab_feats <- ml_tab_ct.transform(x_tab);
    } ->> @bridge_residual_spine {
        # Continuous residual bridge guarantees x_emb keeps unbroken VJP backward flow
        $var: $preg[float32] backbone_in <- dl_gqa.forward_with_stop_grad_cond(x_emb, tab_feats);
    } ->> @hybrid_router_dispatch {
        # Disjoint slot ranges prevent ML/DL expert ID or $pdict collisions (FPE-E010 / E6004)
        ($var: $pslice[float32] dispatch, $var: $preg[float32] router_probs) <- hybrid_router.route(backbone_in);
    } ++>> (@ml_expert_gbdt_ste, @dl_experts_swiglu) >>++ @hybrid_combine {
        $var: $preg[float32] fused <- StraightThroughBridge::combine(router_probs, ml_gbdt_expert, dl_experts, dispatch);
    } ->> @loss_stage {
        $var: $preg[float32] loss <- cross_entropy(fused, targets);
    } ->> $ret((fused, loss));
};
```

---

# 11. FLOWCHART, SWITCH-TOPOLOGY & `$ppl` RUNTIME HOOKS (`$std::hooks`)

`$std::flowchart::hooks` integrates [`std-hooks-library.md`](std-hooks-library.md) (`$std::hooks`) directly into every flowchart node, edge, guard, cycle, `$switch_group` variant, parallel `++>>` / `>>++` fork-join, differentiable `$ppl` VJP stage, and Mermaid/Sugiyama render pass—providing dynamic `RemovableHandle` & RAII `HookGuard` interception with zero-overhead `fastpath_bypass` when no hooks are armed.

## 11.1 Complete Flowchart Hook Point Taxonomy

| Category | Hook Registration API | Trigger & Interception Semantics |
| :--- | :--- | :--- |
| **Node & Subgraph** | `register_node_pre_hook`, `register_node_post_hook`, `register_node_error_hook`, `register_subgraph_enter_hook`, `register_subgraph_exit_hook` | Fires before/after `@node` execution, on `-!>[Err]->>` error edges, or on subgraph entry/exit; may inspect or transform port payloads. |
| **Edge, Guard & Cycle** | `register_edge_transfer_hook`, `register_guard_eval_hook`, `register_cycle_iter_hook`, `register_jump_unwind_hook` | Fires on `->>` / `-.->>` / `=>>` edge handoffs, `-?[guard]->>` predicate evaluation, `<<-` loop iterations (`$max_iters` telemetry), and `$jump(@label)` RAII `$defer` unwinds. |
| **Switchable Topology & RCU** | `register_switch_variant_hook`, `register_canary_route_hook`, `register_mirror_tap_hook`, `register_circuit_breaker_trip_hook` | Fires on `$switch_group` `$variant` selection, A/B canary weight shifts, `$mirror` shadow taps, circuit-breaker trips, and lock-free RCU epoch swaps. |
| **Parallel Fork/Join & `$ppl` VJP** | `register_fork_scatter_hook`, `register_join_gather_hook`, `register_ppl_vjp_stage_hook`, `SavedTensorsHooksGuard` | Fires on `++>>` scatter, `>>++` gather, `$ppl` backward VJP stage rematerialization, and `$vmem` `FP8`/`INT8` saved-tensor compression across flowchart stages. |
| **Parser, Layout & Render** | `register_mermaid_parse_hook`, `register_sugiyama_layout_hook`, `register_render_emit_hook` | Fires during `.mmd` / `$mermaid` ingestion, Sugiyama/Dagre/ELK coordinate solving, and `.svg` / `.dot` / ANSI box-art emission. |

```vetra
$struct: FlowchartHookPoint {
    str kind; # "OnNodePre" | "OnNodePost" | "OnNodeError" | "OnSubgraphEnter" | "OnSubgraphExit" | "OnEdgeTransfer" | "OnGuardEval" | "OnCycleIter" | "OnJumpUnwind" | "OnSwitchVariant" | "OnCanaryRoute" | "OnMirrorTap" | "OnCircuitBreakerTrip" | "OnForkScatter" | "OnJoinGather" | "OnPplVjpStage" | "OnMermaidParse" | "OnSugiyamaLayout" | "OnRenderEmit"
}

$struct: FlowchartHookContext {
    u64 hook_id;
    str graph_name;
    str node_or_edge_id;
    u64 tc_coord;
    u64 rcu_epoch;
    u32 cycle_iter;
    str active_variant;
}

$cls: "FlowchartHookBridge" {
    $field: HookGuard guard;

    $mtd: "new"() -> FlowchartHookBridge;
    $mtd: "register_node_pre_hook"(str graph_name, str node_id, Fn[Option[Any](&FlowchartHookContext, Any)] hook) -> RemovableHandle;
    $mtd: "register_node_post_hook"(str graph_name, str node_id, Fn[Option[Any](&FlowchartHookContext, Any)] hook) -> RemovableHandle;
    $mtd: "register_node_error_hook"(str graph_name, str node_id, Fn[void(&FlowchartHookContext, &Any)] hook) -> RemovableHandle;
    $mtd: "register_subgraph_enter_hook"(str graph_name, str subgraph_id, Fn[void(&FlowchartHookContext)] hook) -> RemovableHandle;
    $mtd: "register_subgraph_exit_hook"(str graph_name, str subgraph_id, Fn[void(&FlowchartHookContext)] hook) -> RemovableHandle;
    $mtd: "register_edge_transfer_hook"(str graph_name, str edge_id, Fn[Option[Any](&FlowchartHookContext, Any)] hook) -> RemovableHandle;
    $mtd: "register_guard_eval_hook"(str graph_name, str edge_id, Fn[void(&FlowchartHookContext, bool)] hook) -> RemovableHandle;
    $mtd: "register_cycle_iter_hook"(str graph_name, str cycle_id, Fn[bool(&FlowchartHookContext, u32)] hook) -> RemovableHandle;
    $mtd: "register_jump_unwind_hook"(str graph_name, str label_id, Fn[void(&FlowchartHookContext)] hook) -> RemovableHandle;
    $mtd: "register_switch_variant_hook"(str switch_group, Fn[void(&FlowchartHookContext, str, u64)] hook) -> RemovableHandle;
    $mtd: "register_canary_route_hook"(str switch_group, Fn[void(&FlowchartHookContext, str, float64)] hook) -> RemovableHandle;
    $mtd: "register_mirror_tap_hook"(str switch_group, Fn[void(&FlowchartHookContext, &Any)] hook) -> RemovableHandle;
    $mtd: "register_circuit_breaker_trip_hook"(str switch_group, Fn[void(&FlowchartHookContext, str)] hook) -> RemovableHandle;
    $mtd: "register_fork_scatter_hook"(str graph_name, str fork_id, Fn[void(&FlowchartHookContext, u32)] hook) -> RemovableHandle;
    $mtd: "register_join_gather_hook"(str graph_name, str join_id, Fn[void(&FlowchartHookContext, u32)] hook) -> RemovableHandle;
    $mtd: "register_ppl_vjp_stage_hook"(str ppl_name, str stage_id, Fn[void(&FlowchartHookContext, &$preg[Any])] hook) -> RemovableHandle;
    $mtd: "register_mermaid_parse_hook"(Fn[void(&FlowchartHookContext, &FlowchartGraph)] hook) -> RemovableHandle;
    $mtd: "register_sugiyama_layout_hook"(Fn[void(&FlowchartHookContext, &FlowchartGraph)] hook) -> RemovableHandle;
    $mtd: "register_render_emit_hook"(Fn[Option[str](&FlowchartHookContext, str)] hook) -> RemovableHandle;
}
```

## 11.2 Worked Example — Attaching Hooks to a Switchable `$flowchart` & `$ppl` MoE Graph

```vetra
at $env:$path::$default <- "std.flowchart" get .
at $env:$path::$default <- "std.hooks" get { "HookGuard", "RemovableHandle", "SavedTensorsHooksGuard" }

$var: FlowchartHookBridge fc_hooks <- FlowchartHookBridge::new();

# 1. Trace MoE scatter/gather & switch-variant RCU swaps without editing the flowchart body
$var: RemovableHandle h_fork <- fc_hooks.register_fork_scatter_hook("hybrid_gbdt_transformer_moe", "moe_gate", ($ref ctx, u32 fanout) => {
    # Record active expert fanout at current $tc coordinate
});
$var: RemovableHandle h_vjp <- fc_hooks.register_ppl_vjp_stage_hook("hybrid_gbdt_transformer_moe", "gqa_stage", ($ref ctx, $ref grad_reg) => {
    # Audit GQA backward gradient norm inside $ppl
});
$var: RemovableHandle h_sw <- fc_hooks.register_switch_variant_hook("adaptive_router", ($ref ctx, str variant_name, u64 epoch) => {
    # Log lock-free RCU epoch variant swap
});
```

---

# 12. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 12.1 Cross-Language Parity Map

| Capability | C / C++ (Taskflow / Boost.Graph) | Python (LangGraph / Prefect / Mermaid) | Rust (`petgraph` / `dagrs`) | Java (CompletableFuture DAG / Camunda) | Vetra `$std::flowchart` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Flowchart-as-code & Mermaid | Graphviz DOT (non-exec) | Mermaid v11 (render only), LangGraph | `mermaid-rs` (render only) | BPMN | `$flowchart`, `$flow_simple`, `$mermaid` (executable + bidirectional render) |
| Parallel fork/join DAG | `tf::Taskflow` | `asyncio.gather` / Ray | `dagrs`, `rayon` | `ForkJoinPool` | `++>>` / `>>++`, `$pl` / `$pipeline` |
| Switchable / canary / RCU | custom | feature flags | `arc-swap` | custom | `$switch_group`, `$variant`, `$canary`, `$mirror`, RCU hot-swap |
| Differentiable pipelines | custom | `torch.distributed.pipelining`, `nn.Sequential` | custom | custom | `$ppl` / `$parampipeline` (`$static` coercion + `FPE-E009..E011`) |
| Runtime hooks | custom | PyTorch hooks | callbacks | interceptors | `FlowchartHookBridge` (`RemovableHandle`, `HookGuard`) |
| Workflow interchange | BPMN engines | `bpmn-python`, Airflow DAG export | `dagrs` YAML | Camunda BPMN, AWS Step Functions SDK | `FlowchartInterop` (BPMN, ASL, Argo, Airflow, PlantUML, D2) |
| Layout engines | Graphviz `dot`, ELK (Java) | `dagre`, `graphviz`, Mermaid `elk` renderer | `layout-rs` | ELK `elkjs`/Eclipse ELK | `LayoutEngine::{Dagre, Elk, OrthogonalHardware}` over `$std::graph::layout::sugiyama_layout` |
| Code inside nodes | n8n Code node (JS) | n8n Code node, Node-RED function | custom | BPMN script task | fenced Vetra segments classified, port-bound, type- and borrow-checked and compiled into one `$pl` / `$ppl` object (`compile()`) |
| Self-parallel execution | Taskflow executor | `multiprocessing`, Ray | `rayon` | `ForkJoinPool` | self-cloning coordinator, order-preserving merge, graceful degradation (`run_parallel`) |
| Human approval / long-running | Camunda user task | Prefect `pause_flow_run`, LangGraph `interrupt` | custom | Camunda user task | `$gate` + `resume_gate` (`ASYNC` suspension) |
| Saga / compensation | custom | Temporal sagas | custom | Camunda compensation | `$saga` / `$saga_rollback` |

## 12.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `$flow_simple` / `display()` | `O(V + E)` Sugiyama layout | Allocates render string / SVG / ANSI buffer | Pure; thread-safe | `FlowchartParseError` |
| `$mermaid` isolated lexer | `O(bytes)` | Produces `FlowchartGraph` IR | Pure; thread-safe | `FlowchartParseError` |
| `$pl` / `$pipeline` lowering | `O(V + E)` compile; `O(stages)` run | Stage latches in `$tier0_cache`/`$tier2_dram` | Stage-parallel (`MIME`) on `$tc` | `CycleDetectedError` (unbounded `<<-`) |
| `$ppl` / `$parampipeline` | `O(V + E)` VJP audit; `O(microbatches · stages)` | `$param`/`$preg` + `$static` non-`$p*` captures | Stage-parallel (`1f1b` / `zero_bubble`) | `FPE-E009`, `FPE-E010` (`E6004`), `FPE-E011` (`E6005`) |
| `$switch_group` RCU swap | `O(1)` atomic epoch pointer flip | Old variant reclaimed after EBR grace period | Lock-free concurrent readers; single writer swap | — |
| `FlowchartHookBridge` | `O(1)` bypass when unarmed; `O(hooks)` when armed | `RemovableHandle` RAII unregister | Thread-safe hook registry | — |

## 12.3 Edge Cases & Error Invariants

1. **Unbounded cyclic back-edges (`<<-`)**: every `<<-` back-edge in a `$flowchart` must declare `$max_iters` or a provable termination guard (the counter-guard inference of FLW-VAL-13); unbounded cycles without `$max_iters` fail compilation (`ERR_FPE_UNGUARDED_CYCLE`, FLW-VAL-11/12).
2. **Broken VJP path in `$ppl` (`FPE-E009`)**: calling `.detach()` or routing a differentiable `$preg` through a non-parametric mutable container inside `$ppl` severs backpropagation and fails Stage 5 verification with `FPE-E009`.
3. **Hybrid ML+DL lane collision (`FPE-E010` / `E6004`) & unfrozen ML (`FPE-E011` / `E6005`)**: `ml::*` and `dl::*` slot ranges must be strictly disjoint, and every `$std::ml` estimator entering `$ppl` must be frozen as `$static` via `FreezePipelineForPpl`.
4. **Canary weights sum**: `$switch_group` canary weights are normalized or validated to sum to `1.0` (`100%`); a circuit-breaker trip routes `100%` traffic to the fallback `$variant`.
5. **`$jump(@label)` RAII unwind**: jumping out of a nested subgraph unwinds all active `$defer` guards and fires `register_jump_unwind_hook` in reverse construction order.

6. **Code blocks**: a body containing triple backticks needs a longer fence; `{{` and `}}` inside code are text; a block is atomic for incremental reparse; unbound or ambiguous inputs are errors, never guesses (rule book FLW-CODE-04, 05, 39, 72).
7. **Clones**: parallel-unsafe regions (writable object `state`, ordered side effects, `$gate`, unstructured fork/join, `$ppl` without the `deterministic` flag) run on one clone and report `degraded_reason`; results never depend on the clone count (FLW-CLONE-10, 16, 25).

## 12.4 Performance, Platform & Test Guidance

- **Zero-Overhead Hook Bypass**: when no hooks are registered on `FlowchartHookBridge`, `fastpath_bypass` emits zero indirect calls in compiled `$pl`/`$ppl` stages.
- **Testing & Benchmarks**:
  - **Mermaid round-trip**: ingest `.mmd` via `$mermaid`, compile to `$pl`, execute, and re-export `.mmd`/`.svg` verifying node/edge isomorphism.
  - **`$ppl` negative tests**: assert `FPE-E009`, `FPE-E010`/`E6004`, and `FPE-E011`/`E6005` fail at compile/registration time.
  - **Benchmarks**: measure RCU `$switch_group` variant-swap latency (`ns`), `++>>` / `>>++` fork-join dispatch overhead, and Sugiyama layout time on 1,000-node graphs.
- **Cross-links**: [`std-dl-library.md`](../ml-dl/std-dl-library.md), [`std-ml-eval-pipelines-datasets-library.md`](../ml-dl/std-ml-eval-pipelines-datasets-library.md), [`std-hooks-library.md`](std-hooks-library.md).

## 12.5 Migration table and additional tests

| From | Snippet | Vetra |
| :--- | :--- | :--- |
| Mermaid | `flowchart LR; A-->B` (docs, README) | `$mermaid { flowchart LR  A --> B }` or native `@A ->> @B;` |
| Graphviz | `digraph { a -> b }` + `dot -Tsvg` | `g.to_dot()` / `g.to_svg(LayoutEngine::Dagre)` |
| LangGraph | `StateGraph(S).add_node(...).add_conditional_edges(...)` | `$flowchart` with `-?[guard]->>` edges; `FlowchartBuilder` for programmatic construction |
| Airflow | `a >> [b, c] >> d` | `@a ++>> (@b, @c) >>++ @d` |
| AWS Step Functions | `"Retry":[{"ErrorEquals":["States.TaskFailed"],"MaxAttempts":3}]` | `-!>[TransientNetErr] ->> $retry($attempts <- 3; $backoff_ms <- 25)` |
| Camunda / BPMN | user task awaiting approval | `$gate: "prod_approval"($timeout <- 30min)` + `resume_gate` |
| Feature-flag rollout (LaunchDarkly, Argo Rollouts canary) | weighted canary | `$weights: { "simd_fast": 95%, "canary_ml": 5% }` |
| C++ Taskflow | `tf::Taskflow; A.precede(B)` | `@A ->> @B` compiled to `$pl` |
| Rust `dagrs` / Java `CompletableFuture.allOf` | fan-out/join | `++>>` / `>>++ $join(JoinMode::WaitAll)` |

```vetra
$test: "mermaid_round_trip_is_isomorphic" {
    $var: FlowchartGraph g <- FlowchartGraph::from_mermaid("flowchart LR\n  A[In] --> B{Ok?}\n  B -- yes --> C[(Save)]\n  B -.-> D((Drop))", {})?;
    $var: FlowchartGraph h <- FlowchartGraph::from_mermaid(&g.to_mermaid(false), {})?;
    assert_eq(g.to_json_ir(), h.to_json_ir());
}

$test: "unguarded_back_edge_rejected" {
    $var: FlowchartGraph g <- build_cycle_without_max_iters();
    $var: ValidationReport r <- g.validate();
    assert_true(!r.$is_valid);
    assert_true(r.$unguarded_cycles.len() == 1u);
}

$test: "canary_weights_must_sum_to_100" {
    $match (build_switch_group_with_weights([95, 10])) {
        Err(FlowchartLibError::ERR_FCL_WEIGHTS_INVALID) => (),
        _ => $fail("weights 95+10 must be rejected"),
    }
}

$bench: "sugiyama_layout_1000_nodes"(iterations: 20, warmup: 3) { black_box(graph_1000.to_svg(LayoutEngine::Dagre)); }
$bench: "rcu_switch_variant_latency"(iterations: 100000, warmup: 1000) { black_box(pipeline.switch_variant_async("route", "b")); }
```


> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `FlowchartLibError` -> `@error_band("E9670..E9689", overflow: "E1-967000000..E1-967000039")` (parser diagnostics: `FlowchartError`, `E9270..E9289`). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **PENDING CONVENTION (R2-E1-04)**: `DrainOnSwitchPolicy::GracePeriod($ms)` payload form, `FlowchartInterop`/`InteropFormat`, and `FlowchartLimits` are proposed library APIs (no upstream equivalent has identical semantics). Logged in `gaps/E1.md`. Band `E9670..E9689` (`FlowchartLibError`) is registered in the error document Section 8.12 (`$ppl` lowering lives in the ML/DL runtime band).
