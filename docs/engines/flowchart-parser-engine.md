# DUAL-DIALECT SIMD FLOWCHART PARSER, CFG VERIFIER, LAYOUT SOLVER & PIPELINE LOWERING ENGINE SPECIFICATION

- **NOTE**: This specification defines the complete end-to-end architecture of the native **Flowchart Parser & Compilation Engine** (`flowchart-parser-engine`), powering [`$std::flowchart`](../std/graphics-flow/std-flowchart-library.md) (`std-flowchart-library.md`) across all four authoring modes: **`SimpleFlow`**, **`NativeCollisionFree`**, **`MermaidStrict`** (classic + Mermaid v11 `@{ shape: ... }`), and **`Hybrid`**.
- **NOTE**: The engine bridges raw textual diagrams (`.mmd`, `$mermaid { ... }`, `$flow_simple { ... }`) and full executable native flowchart programs (`$flowchart { ... }`) directly into either **(a) verified, zero-copy runnable `$pl` / `$pipeline` containers** or **(b) Sugiyama / Dagre / ELK hierarchical visual renders** (`.mmd`, `.dot`, `.svg`, JSON IR, Unicode/ANSI box art).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. ARCHITECTURAL MOTIVATION & FOUR-PILLAR DESIGN

## 1. Why Conventional Diagram Parsers Fail on Executable Language Flowcharts
Traditional diagramming parsers (such as standalone JavaScript Mermaid parsers) and conventional imperative programming language parsers break when unified:
1. **Severe Lexical Collisions**: Mermaid flowchart tokens—`-->`, `->`, `---`, `<-`, `<-->`, `<==>`, `==`, `-.->`, `~~~`, `|label|`, `&`, `@{...}`, `%%`, `A[...]`, `A(...)`, `A{...}`—directly collide with Vetra assignments (`->`, `-->`, `<-`, `<--`), prefix array differences (`--- arr`), mutual pointers (`<==>`), approximate equality (`==`), pipeline pipes (`|>`, `||>`), bitwise AND/OR (`&`, `|`), modulo (`%`), in-place mutation (`@`), decorators (`$@`), and array/call/block brackets.
2. **Embedded Arbitrary Code Inside Visual Nodes**: Unlike pure static diagrams, an executable `$flowchart` contains live `$if`, `$for`, `$while`, `$loop`, `$par_for`, `$switch`, `$jump`, `$try`/`$catch`/`$defer`/`$saga`, `$pass` external objects (`$cls`, `$stmac`, `$queue`, `$fn`), and nested statements directly inside node bodies and edge guards (`-?[guard]->>`).
3. **Safety Across Arbitrary Jumps & Cycles**: Allowing cycles (`<<-`) and arbitrary `$jump(@label)` nodes in a multi-threaded `$pl` / `$pipeline` without formal CFG analysis causes livelocks, uninitialized variable reads, leaked RAII locks, and data races across parallel branches.
4. **Separate Layout & Execution Silos**: Conventional diagram engines cannot execute; conventional compilers cannot render visual topologies directly from IR.

## 2. The Four-Pillar Registrar Flowchart Engine Architecture
1. **Context-Switched SIMD Structural Lexer (`simd_prescan` + `DialectLexer`)**: Scans 64-byte chunks with AVX-512 / ARM SVE2 bitmasks, auto-detects YAML frontmatter / `%%{init}%%` / dialect headers, and switches cleanly between isolated Mermaid lexing and collision-free native lexing (`->>`, `-.->>`, `=>>`, `~..~`, `<<->>`, `o::o`, `x::x`, `<<-`, `++>>`, `>>++`, `-:[label]->>`, `-?[guard]->>`, `-@[variant]->>`, `-!>[Err]->>`).
2. **Lookahead Shape Parser + Embedded Statement Island Grammar**: Disambiguates all 14 classic Mermaid shapes (`[...]`, `[/.../]`, `[\...\]`, `(((...)))`, `{{...}}`), 30+ Mermaid v11 `@{ shape: ... }` attribute maps, variable-rank links (`---->`, `-...->`, `====>`), and full native expressions/blocks inside `$node { ... }`, `$pass { ... }`, and `-?[ ... ]->>`.
3. **Tarjan SCC, Lengauer-Tarjan Dominator & Borrow-Checker Unwind Engine**: Proves intentional loop termination bounds (`$max_iters`), verifies `$jump(@label)` safety against live variables, injects LIFO `$defer` / RAII drops on jump exit edges, splits disjoint `$pass` borrows across `++>>` parallel forks, and unifies port types across `$switch_group` variants.
4. **Dual Backend Emitter (`PipelineIRLowering` + `SugiyamaVisualSolver`)**: Emits either native SSA `$pl` / `$pipeline` stages (`$stage`, `$latch`, `$chan`, `$rob`, Lock-Free RCU Epoch variant switch tables) or full topological coordinates + Unicode/ANSI box-drawing, SVG, DOT, and Mermaid outputs.

---

# 2. END-TO-END FLOWCHART PARSING & COMPILATION PIPELINE

```text
[Raw Input: .mmd file | $mermaid{} | $flow_simple{} | $flowchart{}]
         │
         ▼  Stage 1: Frontmatter / Directive Prescan & Dialect Detection
[YAML Frontmatter / %%{init}%% / FlowDialectMeta]
         │
         ▼  Stage 2: SIMD 64B Bitmask Structural Index + Context-Switched Lexer
[Verified Token Stream + Exact UTF-8 SourceSpans]
         │
         ▼  Stage 3: Dual-Dialect AST & Embedded Language Island Parser + Recovery
[Unified FlowchartAST (Simple | Mermaid v11 | Full Executable Flowchart)]
         │
         ▼  Stage 4: Symbol, $pass, $stmac, $cls, Container & Generic Port Binder
[Bound Flowchart CFG (Typed FlowPort In/Out & Ownership Tags)]
         │
    ┌────┴────────────────────────────────────────┐
    ▼ Static Verification Passes                  │
[5a. Tarjan SCC Cycle Classifier ($max_iters)]    │
[5b. Lengauer-Tarjan Dominator & $jump RAII Unwind]
[5c. $borrow_checker Fork/Join & Port Unification]│
    └────┬────────────────────────────────────────┘
         │
    ┌────┴──────────────────────────────┐
    ▼ Mode = ExecutablePipeline         ▼ Mode = DisplayOnly / DumpGraph
[Stage 6A: $pl / $pipeline IR Lowering] [Stage 6B: Sugiyama / Dagre / ELK Solver]
  ├── $stage ($fn/$routine/$nano/$pico)   ├── Greedy FAS Cycle Reversal
  ├── $latch / Vyukov $chan[T]            ├── Coffman-Graham / Longest-Path Rank
  ├── $cl + $rob Speculative Branching    ├── Barycenter Crossing Minimization
  ├── RCU Epoch Switch Table ($tc)        ├── Brandes-Kopf X/Y + Orthogonal Route
  └── $std::errors + $saga Unwind Pads    └── ANSI Unicode / SVG / DOT / Mermaid
```

---

# 3. SIMD PRESCAN, CONTEXT-SWITCHED LEXER & DISAMBIGUATION RULES

## 1. SIMD Structural Indexer (`AVX-512` / `ARM SVE2`)
Before scalar tokenization runs, a 64-byte SIMD kernel indexes all structural delimiter offsets into a compact cache-resident bitmask index (`$vmem.$tier0_cache`):
- **Line/Stmt Boundaries**: `\n`, `;`, `#`
- **Connector Stems & Arrows**: `-`, `=`, `>`, `<`, `.`, `~`, `:`, `?`, `@`, `!`, `o`, `x`
- **Delimiters & Multiplexers**: `[`, `]`, `(`, `)`, `{`, `}`, `|`, `&`, `%`
- **Strings, Escapes & Annotations**: `"`, `'`, `` ` ``, `\`

## 2. Token Taxonomy (`ParserTokenKind`)
| Category | Token Variants | Example Lexemes |
| :--- | :--- | :--- |
| **Header & Layout** | `KW_FLOWCHART`, `KW_GRAPH`, `KW_PPL`, `KW_PARAMPIPELINE`, `DIR_TOKEN`, `YAML_CONFIG`, `INIT_DIRECTIVE` | `flowchart`, `TD`, `TB`, `BT`, `RL`, `LR`, `$ppl`, `$parampipeline`, `layout: elk` |
| **Mermaid Shapes** | `M_RECT`, `M_ROUND`, `M_STADIUM`, `M_SUBPROC`, `M_CYL`, `M_CIRCLE`, `M_DBLCIRC`, `M_DIAM`, `M_HEX`, `M_PARA_R`, `M_PARA_L`, `M_TRAP`, `M_INV_TRAP`, `M_FLAG`, `M_V11_ATTR` | `[...]`, `([...])`, `[[...]]`, `[(...)]`, `((...))`, `@{ shape: hex }` |
| **Mermaid Links** | `M_ARROW`, `M_OPEN`, `M_DOTTED_ARROW`, `M_THICK_ARROW`, `M_INVIS`, `M_CIRCLE_LINK`, `M_CROSS_LINK`, `M_BIDIR`, `M_PIPE_LABEL` | `-->`, `---->`, `---`, `-.->`, `==>`, `~~~`, `o--o`, `\|yes\|` |
| **Collision-Free Native Edges** | `N_ARROW`, `N_THICK`, `N_DOTTED`, `N_INVIS`, `N_BIDIR`, `N_CIRCLE`, `N_CROSS`, `N_BACK_EDGE`, `N_SCATTER`, `N_JOIN` | `->>`, `=>>`, `-.->>`, `~..~`, `<<->>`, `o::o`, `x::x`, `<<-`, `++>>`, `>>++` |
| **Native Edge Modifiers** | `N_LABEL_MOD`, `N_GUARD_MOD`, `N_VARIANT_MOD`, `N_FAULT_MOD` | `-:[lbl]->>`, `-?[x>0]->>`, `-@[grp:v2]->>`, `-!>[NetErr]->>` |
| **Inbuilt Control Nodes** | `KW_IF`, `KW_ELIF`, `KW_ELSE`, `KW_MATCH`, `KW_COMPTIME_IF`, `KW_FOR`, `KW_WHILE`, `KW_UNTIL`, `KW_LOOP`, `KW_PAR_FOR`, `KW_BREAK`, `KW_CONTINUE`, `KW_SWITCH`, `KW_SWITCH_GRP`, `KW_VARIANT`, `KW_LABEL`, `KW_JUMP`, `KW_SUBFLOW`, `KW_GATE`, `KW_RET`, `KW_YIELD`, `KW_TRY`, `KW_CATCH`, `KW_FINALLY`, `KW_DEFER`, `KW_RAISE`, `KW_RETRY`, `KW_SAGA`, `KW_DLQ`, `KW_MIRROR` | `$if`, `$for`, `$switch_group`, `$jump`, `$try`, `$saga_rollback` |
| **Pass-In & Island Code** | `KW_PASS`, `ISLAND_BLOCK`, `ISLAND_EXPR`, `STYLE_CMD`, `CLICK_CMD` | `$pass { ... }`, `{ ... }`, `classDef`, `style`, `click` |

## 3. Longest-Match & $k$-Token Lookahead Disambiguation Rules
Because multi-character Mermaid delimiters and native operators overlap by prefix, the lexer applies deterministic longest-match + lookahead state transitions:
1. **`---` Resolution ($k=3$ lookahead at column 0 vs mid-line)**:
   - At byte 0 of `$mermaid` / `.mmd` block -> `YAML_FRONTMATTER_OPEN` until matching `---`.
   - In `MermaidStrict` mid-line -> `---` (`M_OPEN`), `--- text ---` (`M_OPEN_LABELED`), `---->` (`M_ARROW` with `rank_span = 2`), or in `NativeCollisionFree` -> `--- arr` stays native prefix cumulative difference while graph edges strictly use `->>` / `-::-`!
2. **Nested Bracket Disambiguation (`(((`, `((`, `([`, `[[`, `[(`, `[/`, `[\`, `{{`)**:
   - Greedy 3-char match first (`(((...)))` Double Circle), then 2-char (`([...]`, `[[...]]`, `[(...)]`, `((...))`, `{{...}}`, `[/.../]`, `[/...\]`, `[\...\]`, `[\.../]`), then 1-char (`[...]`, `(...)`, `{...}`).
   - Inside `$node { code }` or `-?[ expr ]->>`, the lexer enters **Native Island Mode**: balanced `[...]` inside `arr[i]` is tokenized as native subscript indexing—never mistaken for a Mermaid node rectangle!
3. **Markdown Strings & Escaped HTML Entities**:
   - Opening ``"`...`"`` disables internal shape-bracket scanning until closing ``"` ``; `#quot;` / `#9829;` / `#lt;` entities decode into UTF-8 display strings without prematurely closing brackets or quotes.
4. **Percent Comments (`%%` vs `%`)**:
   - In `MermaidStrict`, `%%{...}%%` parses as an inline JSON layout directive and `%% ...` parses as a line comment; in `NativeCollisionFree`, `%` remains modulo and `#` is comment.
5. **v11 `@{ ... }` vs Native `@` Mutation / `$@` Decorator**:
   - In `MermaidStrict` or immediately trailing a bare Mermaid node ID with `{ shape: ... }`, `@{...}` parses as `M_V11_ATTR`. Outside isolated Mermaid blocks, `@node_id` references a declared node label/anchor and `$@` triggers `$std::decorators`.

---

# 4. FORMAL EBNF GRAMMAR, ISLAND CODE PARSING & SYNTAX RECOVERY

## 1. Unified Core EBNF Specification
```ebnf
FlowchartUnit   ::= SimpleFlowDecl | MermaidBlock | FlowchartProgramDecl ;

SimpleFlowDecl  ::= "$flow_simple" "(" IDENT? ("," DirOpt)? ")" "{" SimpleStmt* "}"
                  | "quick_flow" "(" StringList ("," RenderOpt)* ")" ;

SimpleStmt      ::= NodeExpr ( NativeEdgeOp SimpleExpr )* ";" ;

FlowchartProgramDecl
                ::= ("$pl" | "$pipeline" | "$ppl" | "$parampipeline") ":" StringLit "<-"
                    "$flowchart" ParamList? ("->" TypeExpr)? "{"
                        HeaderMeta*
                        PassBlock?
                        GraphItem*
                    "}"
                  | "$flowchart" ":" StringLit ParamList? ("->" TypeExpr)? "{" ... "}" ;

PassBlock       ::= "$pass" "{" (OwnershipSpec? TypeExpr IDENT ("<-" Expr)? ";")+ "}" ;

GraphItem       ::= NodeDecl
                  | InbuiltCtrlNode
                  | EdgeChain ";"
                  | SubgraphBlock
                  | SwitchGroupBlock
                  | TryCatchBlock
                  | LabelOrJumpStmt ";" ;

InbuiltCtrlNode ::= IfDiamond | MatchNode | ComptimeIfNode
                  | LoopNode | SwitchDispatchNode | GateNode ;

NativeEdgeOp    ::= "->>" | "=>>" | "-.->>" | "~..~" | "<<->>" | "o::o" | "x::x" | "<<-"
                  | "-:" "[" StringExpr "]" "->>"
                  | "-?" "[" BoolExpr "]" "->>"
                  | "-@" "[" IDENT ":" StringExpr "]" "->>"
                  | "-!>" "[" ErrPattern (":" NodeRef)? "]" "->>" ;

EdgeChain       ::= NodeGroup ( (NativeEdgeOp | "++>>" | ">>++") NodeGroup )+ ;
NodeGroup       ::= NodeRef | "(" NodeRef ("," NodeRef)+ ")" ;

SwitchGroupBlock::= "$switch_group" ":" StringLit "{" VariantBlock+ SwitchRulesBlock? "}" ;
VariantBlock    ::= "$variant" ":" StringLit "{" GraphItem* "}" ;
```

## 2. Island Code Parsing Inside Nodes & Edge Guards
Whenever the parser enters `$node: id @shape("lbl") { ... }`, `-?[ guard_expr ]->>`, or `$pass { ... }`:
1. The parser saves the outer graph state and delegates the delimited span cleanly to the **Vetra Expression / Statement Parser** (`compilation-engine` front-end).
2. Brace depth (`{ ... }`) and bracket depth (`[ ... ]`) are balanced inside string/comment-aware scanning, recording exact `SourceSpan` byte offsets so breakpoints and stack traces point directly to the line inside the flowchart node!
3. References inside `{ ... }` are resolved against local variables, `$pass` injected constructs (`$arr`, `$dict`, `$queue`, `$buf`, `$reg`, `$cls`, `$fn`, `$stmac`, `$cl`), and `$std::*` imports.

## 3. Panic-Mode Syntax Recovery (IDE & Live Edit Safe)
If a syntax error occurs (e.g., dangling `->>` with missing target node, unclosed `-?[`, unknown `@{ shape: ... }`, or malformed expression inside `$node`):
- The parser records a typed **`FlowchartParseError`** with exact `line`, `col`, `token`, and suggested fix (`Hint: Did you mean '->>' instead of '-->' in native $flowchart mode?`).
- It skips forward cleanly to the next safe synchronization token (`;`, `\n`, `}`, or `end`), resuming parsing on remaining nodes and subgraphs so **one syntax error never suppresses downstream diagnostics or live IDE preview rendering**.

---

# 5. CFG ANALYSIS, TARJAN SCC, DOMINATORS & BORROW-CHECKER UNWIND PASSES

After AST construction and `$pass` symbol binding, the analyzer constructs a typed **Control & Data Flow Graph (`FlowchartCFG`)** and runs four mandatory verification passes before compilation:

## 1. Tarjan Strongly Connected Components (SCC) Cycle Verifier
- Computes all maximal SCCs in $O(V + E)$ linear time using Tarjan's DFS low-link stack:
  - **SCC Size = 1 without self-loop**: Pure DAG node (`topo_rank` assigned directly).
  - **SCC Size >= 1 with cycle**: Every feedback back-edge inside the SCC MUST originate from either:
    1. A structured loop header (`$for`, `$while`, `$until`, `$par_for`), OR
    2. An explicit bounded cycle (`<<-` or loop node carrying `$max_iters > 0` or `CyclePolicy::ExplicitInfiniteDaemonLoop`).
  - Otherwise emits static compile error **`UnguardedCycleError`**, preventing accidental infinite stalls inside synchronous `$pipeline` stages.

## 2. Lengauer-Tarjan Dominator Tree & Safe `$jump` / RAII `$defer` Unwinding
- Computes immediate dominators (`idom[v]`) and lexical scope nesting across all `$subgraph`, `$for`, and `$try` regions:
  - **Initialization Dominance Proof**: For every `$jump(@target)`, the engine computes $\text{LCA}(\text{scope}(src), \text{scope}(dst))$. If entering `target` crosses into a lexical scope that declares uninitialized `$var` or `$own` resources without executing their initializer, the compiler rejects the jump (**`JumpScopeViolation`**).
  - **Automatic LIFO `$defer` & Destructor Injection**: For every scope exited along the edge `src -> LCA`, the lowering pass synthesizes an implicit **Edge Trampoline Block** containing all active RAII `drop` calls and registered `$defer { ... }` blocks in reverse declaration order before transferring control to `@target`!

## 3. Disjoint Borrow Checking Across `++>>` / `>>++` Parallel Forks
- When a path fans out via `++>>` onto multiple concurrent worker branches (`branch_a`, `branch_b`) and converges at `$join` (`>>++`):
  - The engine runs dataflow live-borrow analysis on all `$pass` handles (`$mut_ref`, `$ref`, `$own`).
  - Two concurrently active branches may hold overlapping `&T` (`$ref`) borrows, OR disjoint fields/slices, OR atomic/`$chan`/`$rob`-wrapped containers—but attempting to capture overlapping `$mut_ref` borrows across unserialized parallel edges triggers **`BorrowConflictAcrossForkError`**.

## 4. Bidirectional Port Type & Switch Variant Unification
- Every node exposes typed `in_ports` and `out_ports`. Across every `u -> v` edge (including `-!>` fault detours and `$switch_group` variant exits), the engine unifies `(OutT_u <: InT_v)` and verifies all `$variant` branches converge to compatible downstream types before lowering.

## 5. Stage 5d — `$ppl` / `$parampipeline` Forced-Static & Continuous-Gradient Verifier
When lowering a `$flowchart` with `FlowchartMode::ParamPipeline` into a **`$ppl` / `$parampipeline`** container (for LLMs, Transformers, MoE routers/experts, Mamba/SSMs, or 1F1B stages):
1. **`verify_ppl_static_coercion`**: Every non-parametric container (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) captured in `$pass` or declared inside nodes is promoted to immutable `$static` compile-time metadata; any write/push/pop/mutation on it emits **`FPE-E008` (`PplStaticViolationError` / `ERR_PPL_NON_STATIC_CONTAINER`)**.
2. **`verify_ppl_gradient_continuity`**: Traces VJP dataflow across every differentiable node edge, residual skip, `$scatter` (`++>>`) / `$join` (`>>++`) MoE dispatch-combine, and `$parray` loop unroll—guaranteeing zero accidental gradient cut-offs (`FPE-E009` `GradientPathCutError`) and enforcing that gradients/updation strictly target the 9 Parametric Training Containers (`$param`..`$parray`, `$ppl`).
3. **`verify_ppl_ml_dl_disjointness`**: Partitions every node into disjoint typed lanes (`$ml_lane` / `ml::*` frozen `$static` vs `$dl_lane` / `dl::*` differentiable `$param` vs `$bridge_lane` / `bridge::*` surrogate bridge), asserting zero expert-slot/step-name/`$pdict` collisions (`FPE-E010` `PplMlDlCollisionError` / `E6004`), rejecting unfitted/unfrozen mutable `$std::ml` estimators inside `$ppl` (`FPE-E011` `UnfrozenMlInPplError` / `E6005`), and validating an explicit `$bridge_lane` (`StraightThrough`, `GumbelSoftmaxRouter`, `ParametricLift`, `FeatureConditionerStopGrad`) whenever `ml::*` flows into `dl::*`.

---

# 6. DUAL/TRI BACKEND: `$pl`, `$ppl` (`$parampipeline`) LOWERING & SUGIYAMA VISUAL LAYOUT SOLVER

## 1. Backend A — Executable `$pipeline` (`$pl`) Lowering (`FlowchartIR` -> Native Code / Bytecode)
1. **Basic-Block & Stage Coalescing**: Linear zero-branch chains (`A ->> B ->> C`) in `SISE` or tight CPU loops can coalesce into fused `$nano_routine` blocks or stay stage-decoupled behind `$latch[A_B]` registers for parallel throughput pipelining (`$pipelining: parallel`).
2. **Branch Speculation & `$rob` Emission**: `$if` / `$match` / `$cl` diamonds emit branch tags allocated in `$rob`; mispredictions invoke `$flush` cleanly.
3. **RCU Epoch `$switch_group` Tables**: Compiles each `$switch_group` into an array of variant function/stage tables indexed by an atomic 64-bit epoch word in `$tier0_cache`, with `$tc` congestion hooks and `CircuitBreaker` sliding-window counters wired automatically.
4. **Fault & Saga Tables**: `$try` / `-!>` regions emit zero-cost DWARF/eh-table landing pads (`$std::errors`) plus a reverse-topological Saga undo cursor bitmask tracking which forward nodes succeeded before failure.

## 1B. Backend C — Differentiable `$ppl` (`$parampipeline`) Lowering (`FlowchartIR` -> Unbroken VJP Model Graph)
1. **Static-Metadata Folding**: Folds all coerced `$static` non-parametric `$pass` containers (shapes, head counts, expert indices, layer schedules) into compile-time constants—eliminating dynamic graph breaks.
2. **Reverse-Mode Tape & Microbatch Scheduler**: Pairs each forward `$stage` with its adjoint VJP kernel storing boundary activations in `$preg` / `$parray`, MoE sparse routing gradients in `$pslice`, KV/RMSNorm/RoPE state in `$pbuf`, sharded parameters in `$pshard`, and coordinates `GPipe` / `1F1B` / `ZeroBubble` schedules across pipeline stages.

## 2. Backend B — Sugiyama / Dagre / ELK Hierarchical Visual Layout Solver
When `to_ansi_ascii()`, `display()`, `to_svg()`, `to_dot()`, or `--dump-pipeline-graph` runs (including for **`$flow_simple`** display-only diagrams):
1. **Greedy Feedback Arc Set (Cycle Reversal)**: Temporarily reverses cycle back-edges (`<<-`) so layering operates strictly on a DAG.
2. **Layer Rank Assignment**: Runs Longest-Path / Coffman-Graham layering (`LayoutEngine::Dagre` | `LayoutEngine::Elk` | `LayoutEngine::OrthogonalHardware`), splitting long multi-rank edges (`---->`) into virtual dummy nodes.
3. **Edge-Crossing Minimization**: Sweeps alternating top-down / bottom-up passes using Barycenter & Median ordering within each rank and subgraph cluster.
4. **Coordinate & Spline / Orthogonal Routing**: Applies Brandes-Köpf balanced coordinate placement and routes rectilinear (`90°`) or cubic Bezier edges avoiding node bounding boxes.
5. **Target Rasterizers**:
   - **Unicode / ANSI Box Rasterizer (`to_ansi_box` / `to_ansi_ascii`)**: Draws rounded (`╭─╮│╰─╯`), sharp (`┌─┐│└─┘`), double (`╔═╗║╚═╝`), or pure ASCII (`+--+`) boxes with centered multi-line labels, directional arrow glyphs (`──▶`, `══▶`, `╌╌▶`), edge badges, and optional live execution latency/variant heatmaps!
   - **SVG / DOT / Mermaid Pretty-Printer**: Emits crisp CSS-styled `<svg>`, Graphviz `.dot`, or round-tripped `.mmd`.

---

# 7. FORMAL PARSER & ENGINE STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state inside **`flowchart_parser_engine_fsm`** MUST be declared as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_fpe_idle                   { $id: 0;  $name: "FPE_IDLE";                   $source_len: uint64; }
$struct: $state_fpe_prescan_frontmatter    { $id: 1;  $name: "FPE_PRESCAN_FRONTMATTER";    $dialect_detected: str; }
$struct: $state_fpe_lexing_simd            { $id: 2;  $name: "FPE_LEXING_SIMD";            $tokens_emitted: uint64; }
$struct: $state_fpe_parsing_ast            { $id: 3;  $name: "FPE_PARSING_AST";            $nodes_built: uint32; }
$struct: $state_fpe_parsing_embedded_code  { $id: 4;  $name: "FPE_PARSING_EMBEDDED_CODE";  $island_depth: uint16; }
$struct: $state_fpe_resolving_pass_symbols { $id: 5;  $name: "FPE_RESOLVING_PASS_SYMBOLS"; $bound_count: uint32; }
$struct: $state_fpe_verifying_cfg_scc      { $id: 6;  $name: "FPE_VERIFYING_CFG_SCC";      $scc_count: uint32; }
$struct: $state_fpe_checking_borrows_unwinds { $id: 7; $name: "FPE_CHECKING_BORROWS";     $unwinds_emitted: uint32; }
$struct: $state_fpe_lowering_pipeline_ir   { $id: 8;  $name: "FPE_LOWERING_PIPELINE_IR";   $stages_lowered: uint32; }
$struct: $state_fpe_solving_visual_layout  { $id: 9;  $name: "FPE_SOLVING_VISUAL_LAYOUT";  $crossings: uint32; }
$struct: $state_fpe_error_recovery         { $id: 10; $name: "FPE_ERROR_RECOVERY";         $panic_skips: uint32; }

$stmac: ($name <- "flowchart_parser_engine_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fpe_idle;

    $transition: ($from <- &$state_fpe_idle, $to <- &$state_fpe_prescan_frontmatter, $guard <- (has_input == true)) {
        $current_state <- &$state_fpe_prescan_frontmatter;
    }
    $transition: ($from <- &$state_fpe_prescan_frontmatter, $to <- &$state_fpe_lexing_simd, $guard <- (frontmatter_ok == true)) {
        $current_state <- &$state_fpe_lexing_simd;
    }
    $transition: ($from <- &$state_fpe_lexing_simd, $to <- &$state_fpe_parsing_ast, $guard <- (lex_complete == true)) {
        $current_state <- &$state_fpe_parsing_ast;
    }
    $transition: ($from <- &$state_fpe_parsing_ast, $to <- &$state_fpe_parsing_embedded_code, $guard <- (entered_island_block == true)) {
        $current_state <- &$state_fpe_parsing_embedded_code;
    }
    $transition: ($from <- &$state_fpe_parsing_embedded_code, $to <- &$state_fpe_parsing_ast, $guard <- (island_closed == true)) {
        $current_state <- &$state_fpe_parsing_ast;
    }
    $transition: ($from <- &$state_fpe_parsing_ast, $to <- &$state_fpe_error_recovery, $guard <- (syntax_error_hit == true)) {
        $current_state <- &$state_fpe_error_recovery;
    }
    $transition: ($from <- &$state_fpe_error_recovery, $to <- &$state_fpe_parsing_ast, $guard <- (sync_token_found == true)) {
        $current_state <- &$state_fpe_parsing_ast;
    }
    $transition: ($from <- &$state_fpe_parsing_ast, $to <- &$state_fpe_resolving_pass_symbols, $guard <- (ast_finished == true && display_only == false)) {
        $current_state <- &$state_fpe_resolving_pass_symbols;
    }
    $transition: ($from <- &$state_fpe_parsing_ast, $to <- &$state_fpe_solving_visual_layout, $guard <- (ast_finished == true && display_only == true)) {
        $current_state <- &$state_fpe_solving_visual_layout;
    }
    $transition: ($from <- &$state_fpe_resolving_pass_symbols, $to <- &$state_fpe_verifying_cfg_scc, $guard <- (symbols_bound == true)) {
        $current_state <- &$state_fpe_verifying_cfg_scc;
    }
    $transition: ($from <- &$state_fpe_verifying_cfg_scc, $to <- &$state_fpe_checking_borrows_unwinds, $guard <- (cfg_valid == true)) {
        $current_state <- &$state_fpe_checking_borrows_unwinds;
    }
    $transition: ($from <- &$state_fpe_checking_borrows_unwinds, $to <- &$state_fpe_lowering_pipeline_ir, $guard <- (borrows_verified == true)) {
        $current_state <- &$state_fpe_lowering_pipeline_ir;
    }
    $transition: ($from <- &$state_fpe_lowering_pipeline_ir, $to <- &$state_fpe_solving_visual_layout, $guard <- (dump_graph_requested == true)) {
        $current_state <- &$state_fpe_solving_visual_layout;
    }
}
```

---

# 8. ARENA ALLOCATION, INCREMENTAL REPARSING, DIAGNOSTICS & WORKED TRACE

## 1. Arena Memory Model & Incremental Edit Reparsing (`FlowchartEditDelta`)
- All AST nodes, edges, token slices, and layout virtual nodes live inside a contiguous **`ArenaAllocator`** slab (`$std::memory`), zeroing per-node heap churn and allowing $O(1)$ bulk teardown after compilation or live re-render.
- When an IDE, hot-reload daemon, or live CLI modifies a single `$subgraph` or `$variant`, **`FlowchartParserEngine::reparse_incremental(delta)`** re-lexes only the affected byte range and updates downstream dominators/layout without reparsing untouched subgraphs (`< 0.4 ms` on 5,000-node graphs).

## 2. Diagnostic Error Codes (`$std::errors` Integration)
| Diagnostic Code | Raised Exception (`$std::errors`) | Trigger Condition & Recovery Hint |
| :--- | :--- | :--- |
| **`FPE-E001`** | `FlowchartParseError` | Ambiguous `-->`/`---`/`&` used outside `$mermaid` block -> suggests `->>` / `++>>` |
| **`FPE-E002`** | `FlowchartParseError` | Unclosed Mermaid shape delimiter or malformed `@{ shape: ... }` attribute |
| **`FPE-E003`** | `UnguardedCycleError` | Tarjan SCC detected cycle lacking `$for`/`$while` header or `$max_iters` cap |
| **`FPE-E004`** | `JumpBorrowViolation` | `$jump(@label)` bypasses variable initialization or exits incompatible lock |
| **`FPE-E005`** | `BorrowConflictAcrossForkError` | Overlapping `$mut_ref` captured by concurrent `++>>` branches |
| **`FPE-E006`** | `PortMismatchError` | Upstream node output type incompatible with downstream input port |
| **`FPE-E007`** | `VariantTypeDivergence` | Two `$variant` blocks inside one `$switch_group` emit mismatched exit types |
| **`FPE-E008`** | `PplStaticViolationError` | Non-parametric container mutated inside `$ppl` / `$parampipeline` (`ERR_PPL_NON_STATIC_CONTAINER`); mark `$static` or move mutable training state into `$param`/`$pbuf`/`$preg` |
| **`FPE-E009`** | `GradientPathCutError` | Backward VJP graph severed inside `$ppl` due to detached node or un-tracked container (`ERR_PPL_GRADIENT_PATH_CUT`) |
| **`FPE-E010`** | `PplMlDlCollisionError` | Overlapping `ml::*` and `dl::*` expert slot, `$std::ml::Pipeline` step name, `$pdict` key, or `$pl`/`$ppl` scheduler inside `$ppl` (`ERR_PPL_ML_DL_LANE_COLLISION` / `E6004`) |
| **`FPE-E011`** | `UnfrozenMlInPplError` | Unfitted (`$state_ml_unfitted`) or unfrozen mutable `$std::ml` estimator entered a `$ppl` stage without `FrozenEstimator` / `$ml_lane` freeze (`ERR_PPL_UNFROZEN_ML_ESTIMATOR` / `E6005`) |

## 3. End-to-End Parser Trace Example
```vetra
# Trace of parsing & lowering a simple decision flow + visual terminal display
$var: str src <- """
    $flow_simple("login_check", FlowDirection::LeftRight) {
        @Start ->> @AuthCheck -?[valid]->> @Dashboard;
        @AuthCheck -?[else]->> @RetryError;
    }
""";

$var: FlowchartGraph g <- FlowchartParserEngine::parse(src, DialectMode::NativeCollisionFree)?;
# 1. Prescan  -> dialect = NativeCollisionFree, UTF-8 clean
# 2. SIMD Lex -> tokens: [KW_FLOW_SIMPLE, AT_NODE("Start"), N_ARROW, AT_NODE("AuthCheck"), N_GUARD_MOD("valid"), ...]
# 3. AST      -> 4 nodes, 3 edges (fast path skips heavy $rob lowering in Simple Display mode)
# 4. CFG      -> Tarjan SCCs = 4 singletons (DAG), 0 cycles, dominators verified
# 5. Layout   -> Sugiyama Rank 0:[Start] -> Rank 1:[AuthCheck] -> Rank 2:[Dashboard, RetryError]
$print(g.to_ansi_box(BoxStyle::UnicodeRounded));
```

---

# 9. SUPERSCALAR FLOWCHART COMPILATION PIPELINE (`$pl` / `$tc`)

```vetra
$pl: FlowchartEnginePipeline ($mode: $serial, $topology: $SIME, $tc: "flowchart_compiler_tc") {
    $stage: SimdPrescanStage ($routine: $pico_routine) -> uint64;
    $stage: DialectLexStage ($routine: $nano_routine) -> FlowchartGraph;
    $stage: TarjanSccVerifyStage ($routine: $micro_routine) -> bool;
    $stage: SugiyamaRenderStage ($routine: $routine) -> str;
}
```

---

# 10. FLOWCHART HOOK COMPILATION, ZERO-OVERHEAD DISPATCH & PARSER-PASS HOOKS (`$std::hooks`)

The Flowchart Parser Engine integrates natively with [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks`) and [`std-flowchart-library.md`](../std/graphics-flow/std-flowchart-library.md) (`$std::flowchart::hooks`) at both compile time and runtime:

1. **Compile-Time Parser & Verifier Pass Hooks (`FlowchartParserPassHookPoint`)**:
   - Exposes `OnSimdPrescan`, `OnDialectLex`, `OnAstBuild`, `OnTarjanScc`, `OnDominatorUnwind`, `OnBorrowForkJoin`, `OnPipelineLower`, and `OnSugiyamaLayout` via `RemovableHandle` so linters, IDE visualizers, and miscompilation bisectors can inspect `FlowchartGraph` IR at any compilation stage.
2. **Zero-Overhead Runtime Lowering (`FlowchartCompilerBridge`)**:
   - Every `@node`, `->>` edge, `-?[guard]->>` branch, `<<-` cycle, `$switch_group` RCU swap, `++>>` fork, `>>++` join, and `$ppl` VJP stage lowers with a branch-predicted `fastpath_bypass` guard—incurring zero runtime overhead when `active_count == 0` while supporting live dynamic attach/detach via `RemovableHandle` and `HookGuard`.

```vetra
$struct: FlowchartParserPassHookPoint { str pass_name; } # "OnSimdPrescan" | "OnDialectLex" | "OnAstBuild" | "OnTarjanScc" | "OnDominatorUnwind" | "OnBorrowForkJoin" | "OnPipelineLower" | "OnSugiyamaLayout"

$fn:"register_flowchart_parser_pass_hook"(FlowchartParserPassHookPoint point, Fn[void(&HookContext, &FlowchartGraph)] hook) -> RemovableHandle;
```




---

# 11. HYPER-ASYNC GRAPH EXECUTION, MINIMAL SYNC GATES, RING-0 `__pipeline__` & RECOVERY FALLBACK

The Vetra Flowchart Parser & Execution Engine evaluates visual flowchart graphs, decision diamonds, and concurrency forks using a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (Tarjan SCC cycle verification, Lengauer-Tarjan dominator/RAII `$defer` unwind gates, Ring-0 `__pipeline__` slot commits, and catastrophic deadlock topological recovery), while **everything else**—node evaluation, `++>>` / `>>++` parallel forks, `$spec_predict` branch pre-arming, and Sugiyama visual layout solving—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 1. Non-Blocking Asynchronous Flowchart Node Execution
- **Non-Blocking Node Dispatches**: Every flowchart node (`@node`), decision diamond (`-?[guard]->>`), and sub-flow invocation dispatches asynchronously into fiber worker pools without thread sleep stalls.
- **Immediate Edge Continuation Handles**: Graph transitions return asynchronous edge promises immediately, allowing concurrent graph branches (`++>>` fork) to execute in lock-free parallelism.

## 2. Ring-0 `__pipeline__` Flowchart Waitlist Coordination
- Under massive graph fan-out surges, pending sub-flow branches that exceed available compute slots are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` operates within the Ring-0 supervisor boundary, strictly separated from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor join nodes (`>>++`) resolve dependencies.

## 3. Asynchronous Multi-Step Lookahead Branch Staging (`$spec_predict`)
- Anticipates downstream graph transitions $K$ steps in advance:
  - **Sub-Graph Context Pre-Arming**: Pre-allocates execution frames and registers for anticipated decision diamond targets.
  - **Memory Pre-Staging in Free `$vmem`**: Stages input payloads for downstream nodes into verified-free physical RAM slabs.
  - **Zero-Loss Near-Miss Locality Retention**: If a decision diamond evaluates to `false` instead of `true`, the pre-staged memory payloads and pre-allocated frames are immediately repurposed for the alternate branch path with zero re-allocation penalty.

## 4. Autonomous Flowchart Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter monitors active graph fork depths and worker pool queues.
- Meters recursive or high-fanout graph evaluations dynamically using non-blocking token buckets, preventing fork explosion.

## 5. Catastrophic Deadlock Interception & Synchronous Topological Fallback
- If a circular cycle deadlock, orphan join condition, or unhandled graph trap occurs:
  1. The Flowchart Engine intercepts the deadlock before thread starvation.
  2. Degrades graph traversal to a **deterministic synchronous topological fallback mode**: pauses async edge dispatch, constructs a synchronous topological sort of remaining active nodes, and evaluates the graph in single-step lock-step.
  3. Safely drains stuck join buffers, logs cycle diagnostic traces, and resumes normal asynchronous graph processing.

## 6. Formal Asynchronous Flowchart State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Flowchart State Machine Phase (E4001 compliance)
$struct: $state_aflow_idle {
    $field: timestamp: u64
}

$struct: $state_aflow_waitlisted {
    $field: node_id: u32,
    $field: priority_tier: u8,
    $field: waitlist_depth: u32
}

$struct: $state_aflow_lookahead_prearmed {
    $field: node_id: u32,
    $field: downstream_branch_target: u32
}

$struct: $state_aflow_rate_throttled {
    $field: active_fork_depth: u32,
    $field: tokens_remaining: u32
}

$struct: $state_aflow_async_evaluating {
    $field: node_id: u32,
    $field: fiber_id: u32
}

$struct: $state_aflow_near_miss_reused {
    $field: node_id: u32,
    $field: reused_payload_bytes: u64
}

$struct: $state_aflow_catastrophic_deadlock_fault {
    $field: graph_id: u32,
    $field: deadlocked_node_mask: u64
}

$struct: $state_aflow_sync_topological_fallback {
    $field: sorted_nodes_count: u32,
    $field: lock_step_active: bool
}

$stmac: AsyncFlowchartExecutionFSM {
    $states: [
        $state_aflow_idle,
        $state_aflow_waitlisted,
        $state_aflow_lookahead_prearmed,
        $state_aflow_rate_throttled,
        $state_aflow_async_evaluating,
        $state_aflow_near_miss_reused,
        $state_aflow_catastrophic_deadlock_fault,
        $state_aflow_sync_topological_fallback
    ]

    $transition: ($state_aflow_idle -> $state_aflow_waitlisted) on "graph_fork_surge"
    $transition: ($state_aflow_waitlisted -> $state_aflow_lookahead_prearmed) on "lookahead_prearm"
    $transition: ($state_aflow_lookahead_prearmed -> $state_aflow_rate_throttled) on "fork_depth_saturated"
    $transition: ($state_aflow_lookahead_prearmed -> $state_aflow_async_evaluating) on "tokens_available"
    $transition: ($state_aflow_rate_throttled -> $state_aflow_async_evaluating) on "backpressure_cleared"
    $transition: ($state_aflow_async_evaluating -> $state_aflow_near_miss_reused) on "decision_diamond_alternate"
    $transition: ($state_aflow_near_miss_reused -> $state_aflow_async_evaluating) on "adjacent_node_reused"
    $transition: ($state_aflow_async_evaluating -> $state_aflow_catastrophic_deadlock_fault) on "cycle_deadlock_trapped"
    $transition: ($state_aflow_catastrophic_deadlock_fault -> $state_aflow_sync_topological_fallback) on "engage_sync_topological_recovery"
    $transition: ($state_aflow_sync_topological_fallback -> $state_aflow_idle) on "graph_recovered_clean"
}
```

## 7. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Tarjan SCC Cycle & Dominator Unwind Gate** | **Minimal Internal Sync Gate** | Validates acyclic invariants, disjoint borrow ownership across `++>>`/`>>++` forks, and RAII `$defer` unwind paths before graph dispatch. |
| **Ring-0 `__pipeline__` Slot Commit & Deadlock Freeze** | **Minimal Internal Sync Gate** | Commits PB-FCFE join waitlist slots (`cmpxchg16b`/`ldaxp`) and freezes async edge dispatch on `cycle_deadlock_trapped` for lock-step topological recovery. |
| **Node Evaluation, Forks & Sugiyama Layout** | **Hyper-Async (`$async`, `$handle[T]`)** | `@node` execution, decision diamond guards, `++>>` parallel forks, and Sugiyama visual layout rendering run non-blockingly via `$handle[T]` edge promises. |
| **Join Completion & Branch Pre-Arming** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | Forked branch completions fire `$intr` join-barrier wakeups; `$intr_cycle` drives `$spec_predict` downstream context pre-arming and `$rate_limiter` depth metering. |

```vetra
# Hyper-Async Flowchart Engine with Minimal Graph-Validation Sync Gate
$intr:"on_fork_branch_done"(uint32 join_node_id, uint32 branch_mask) -> $void {
    __flow_rt__.notify_join_barrier(join_node_id, branch_mask);
}

$intr_cycle:"flow_fork_rate_tick"(uint64 tick_ns) -> $void {
    __flow_rt__.replenish_fork_tokens(tick_ns);
}

$async $fn:"compile_and_run_flow"(FlowchartIR graph) -> Result[$handle[FlowResult], FlowError] {
    # Minimal Internal Sync Gate: verify Tarjan SCCs, dominators, and borrow disjointness
    VerifiedGraph verified = graph.verify_cfg_and_borrows_sync()?;
    # Hyper-Async: dispatch root node and parallel forks via $handle[T]
    $handle[FlowResult] run_fut <- verified.execute_async();
    $ret Ok(run_fut);
}
```

**Failure & Stability Invariants**:
1. No flowchart with an unverified cycle or conflicting `++>>` mutable borrow can enter async execution because `verify_cfg_and_borrows_sync` gates dispatch.
2. On runtime deadlock (`$state_aflow_catastrophic_deadlock_fault`), the Ring-0 sync gate pauses edge scheduling before deterministic topological fallback drains stuck join buffers.


---

# 12. REFERENCE SUPPLEMENT: PARSER API CONTRACTS, ERROR RECOVERY GUARANTEES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra flowchart engine |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Parser generator | `yacc`/`bison` | Boost.Spirit, ANTLR | `lark`, `pyparsing` | `nom`, `pest`, `lalrpop` | ANTLR, JavaCC | SIMD structural indexer + hand-tuned recursive descent |
| Diagram text | Graphviz DOT (`libcgraph`) | same | `graphviz`, `mermaid-py` | `petgraph` + dot | JGraphT | `.mmd`, `$mermaid {}`, `$flow_simple {}`, `$flowchart {}` |
| Graph algorithms | custom | Boost.Graph | `networkx` | `petgraph` | JGraphT | Tarjan SCC, Lengauer-Tarjan dominators (Section 4 of this doc) |
| Layout | `dot` | same | `networkx.layout` | `layout-rs` | JGraphX | Sugiyama / Dagre / ELK |
| Error recovery | bison `error` token | custom | exceptions | `Result` + recovery | ANTLR strategies | panic-mode recovery, IDE-safe |
| Incremental reparse | none | tree-sitter | tree-sitter | tree-sitter | none | subtree reuse keyed by line range |

## 2. Contracts

| Stage | Time | Space | Notes |
| :--- | :-: | :-: | :--- |
| Structural indexing | `O(n)` bytes, SIMD-width parallel | `O(n/8)` bitmaps | AVX-512 / SVE2 with scalar fallback |
| Tokenization | `O(n)` | `O(tokens)` | longest-match with k-token lookahead |
| Parsing | `O(n)` | `O(depth)` stack | no backtracking beyond k tokens |
| Cycle verification (Tarjan) | `O(V + E)` | `O(V)` | cycles are legal only through loop constructs |
| Dominator tree (Lengauer-Tarjan) | `O(E α(E, V))` | `O(V)` | validates `$jump` and RAII `$defer` unwinding |
| Layout (Sugiyama) | `O(V · E)` typical | `O(V + E)` | crossing minimization is heuristic |

Thread-safety: a parsed graph is immutable and shareable; mutation goes through copy-on-write edit transactions. Memory ownership: the graph arena owns nodes and edges; lowered `$pl` containers take ownership of node payloads by move.

## 3. Edge Cases

1. **Unicode node labels**: UTF-8 validated; invalid sequences produce a diagnostic with byte offset, never mojibake.
2. **Self-loop edge**: allowed only with a guard that references mutable state; otherwise rejected as a trivially infinite loop.
3. **Disconnected subgraphs**: allowed; each component with no entry node yields a warning.
4. **Duplicate node ids with different labels**: error unless labels match exactly.
5. **Very large diagrams** (>= 100 k nodes): streaming parse with bounded memory; layout switches to a linear-time heuristic.
6. **Island code with unbalanced delimiters**: recovery resynchronizes on the next node terminator; the broken node is kept as an error node so tooling still sees the graph.
7. **Parallel fork borrow conflict** across `++>>` / `>>++`: compile-time error naming both branches.
> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`–`E9899` (`E9200`–`E9299` compiler/driver/test toolchain, `E9300`–`E9399` bootstrap targets, `E9500`–`E9599` accelerator gates, `E9600`–`E9699` ML/DL runtime, `E9700`–`E9799` network/process/security) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); engine diagnostics are numeric struct/table codes, and any engine `$enum` MUST carry `@error_band(...)`.

## 4. Pure-Vetra Example: Parse-Verify-Run Gate

```vetra
$fn:"load_diagram"(str source) -> Result[Graph, ParseError] {
    Graph g = flowchart_parse(source)?;
    verify_acyclic_or_loop_guarded(g)?;
    verify_dominators(g)?;
    $ret Ok(g);
}

$test: "reject_unguarded_self_loop" {
    Result[Graph, ParseError] r = load_diagram("flowchart TD\n A --> A");
    assert_exact(r.is_err());
}
```

## 5. Performance, Platform & Test Guidance

- **Targets**: >= 1 GB/s structural indexing on AVX-512 hosts; >= 200 MB/s end-to-end tokenize+parse.
- **Platform**: SVE2 vector length is queried at runtime (never assumed); WebAssembly builds use scalar paths.
- **Tests**: round-trip (`parse -> print -> parse` equality), corpus of malformed inputs with golden diagnostics, `$fuzz` on the tokenizer, differential tests against Mermaid reference rendering for supported syntax.

## 6. Cross-Links
[`regex-parser-engine.md`](regex-parser-engine.md) · [`interpreter-engine.md`](interpreter-engine.md) · [`compilation-engine.md`](compilation-engine.md) · [`../std/graphics-flow/std-flowchart-library.md`](../std/graphics-flow/std-flowchart-library.md)
