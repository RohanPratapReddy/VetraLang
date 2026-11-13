# DUAL-DIALECT SIMD FLOWCHART PARSER, CFG VERIFIER, LAYOUT SOLVER & PIPELINE LOWERING ENGINE SPECIFICATION

- **NOTE (rule book)**: the normative rules of this engine (the exact languages accepted, validation, `$pl` / `$ppl` / `$stmac` lowering, execution, layout, incremental reparse, diagnostics, conformance corpus) are in [`../others/flowchart-rules.md`](../others/flowchart-rules.md) (`FLW-*` rule ids). Where this document and the rule book differ the rule book wins. Corrections made when the rule book was introduced: unknown Mermaid constructs raise `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (not `FPE-E002`, FLW-MER-01); the native operators `-::-` and `<=>>` are part of the grammar (FLW-SYN-07); `$flow_simple` has the declaration spelling `$flow_simple: "name"(...)` (FLW-SYN-01); a decision without `else` is an error in executable modes (FLW-VAL-21); `Mode = ExecutablePipeline` is the library's `FullPipeline`; the IR edge kind `forward` is `standard` (FLW-IR-02); layout fallback is triggered by a deterministic work budget, not by wall-clock time (FLW-LAY-03); the exception name `JumpScopeViolation` is `JumpBorrowViolation` (the Section 8.2 table name); the BPMN/ASL import statements apply to the *text parsers* only, the library `FlowchartInterop` imports them without the lexer (FLW-INT, rule-book Section 11); the incremental-reparse example edit offset is `31` (statement boundary), not `25`; `VerifyOptions::default()` verifies with execution strength while display-only verification uses a display option set (FLW-VAL-33).
- **NOTE (embedded code blocks, rule book Section 13)**: a node body may be a fenced Vetra segment `id{{``` ... ```}}` (a *code node*): it is lexed as one opaque `CODE_BLOCK` token (Section 3.2, 3.3 rule 6), parsed in `Segment` mode (Section 4.5), classified as `statement`, `callable`, `definition`, `state` or `subpipeline`, bound to its neighbours by ports and checked (Section 5.7), and the whole flowchart lowers into ONE generated container object, a `$ppl` with `$fw` or a `$pl` with the existing run API (Section 6.5). Machines: Section 7 (new parser states) and Section 7A (clone machines). New diagnostics live in the overflow band `E1-927000000..E1-927000039` (Section 8.2).
- **NOTE (self-cloning, rule book Section 14)**: for large data the engine clones itself and degrades gracefully, with results identical to the single-clone run: coordinator FSM `idle -> scaling_up -> running -> draining -> scaled_down` and clone FSM `spawned -> warming -> working -> draining -> terminated` (Section 7A), API `parse_parallel`, `validate_parallel`, `layout_parallel`, `run_parallel` (Section 8.5).
- **NOTE**: This specification defines the complete end-to-end architecture of the native **Flowchart Parser & Compilation Engine** (`flowchart-parser-engine`), powering [`$std::flowchart`](../std/core/std-flowchart-library.md) (`std-flowchart-library.md`) across all four authoring modes: **`SimpleFlow`**, **`NativeCollisionFree`**, **`MermaidStrict`** (classic + Mermaid v11 `@{ shape: ... }`), and **`Hybrid`**.
- **NOTE**: The engine bridges raw textual diagrams (`.mmd`, `$mermaid { ... }`, `$flow_simple { ... }`) and full executable native flowchart programs (`$flowchart { ... }`) directly into either **(a) verified, zero-copy runnable `$pl` / `$pipeline` containers** or **(b) Sugiyama / Dagre / ELK hierarchical visual renders** (`.mmd`, `.dot`, `.svg`, JSON IR, Unicode/ANSI box art).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders (`__xxx__`) are closed-registry, engine-only names and never appear in user-facing code examples of this document (only the registered Ring-0 table `__pipeline__` is named, in prose).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`). The engine FSM of Section 7 uses the guarded-block form (Form G) and the asynchronous execution FSM of Section 11.6 uses the edge-list form (Form E); the two are separate machines (no mixing, `E4003`).
- **NOTE (execution model)**: parse, verify, lower and print operations are pure `COMPUTE` (never park a routine); large-input parse, layout and flowchart *execution* are `ASYNC` (`$handle[T]`, completing through `$intr`/`$intr_cycle`). The only synchronous gates this engine touches are the atomic `__pipeline__` slot commit that admits a verified graph for execution and the deadlock freeze (Section 11.7).

## Table of Contents
1. Architectural Motivation & Four-Pillar Design
2. End-to-End Parsing & Compilation Pipeline
3. SIMD Prescan, Lexer, Disambiguation & Mermaid Dialect Coverage
4. Formal EBNF Grammar, Island Code, Recovery & Native Operator Semantics (4.5 Embedded Code Blocks)
5. CFG Analysis (Tarjan SCC, Dominators, Borrow Unwind) & Structural Passes (5.7 code-node passes)
6. `$pl` / `$ppl` Lowering, Sugiyama/ELK Layout, Output Formats (6.5 code-node lowering)
7. Parser & Engine State Machine (7A. Self-Cloning Coordinator and Clone Machines)
8. Arena Model, Diagnostics (`FlowchartError`), Trace, Incremental Reparse, Public API
9. Superscalar Compilation Pipeline
10. Hook Compilation & Parser-Pass Hooks
11. Hyper-Async Graph Execution, Sync Gates, Recovery
12. Reference Supplement (parity, contracts, edge cases, examples, tests, migration)

---

# 1. ARCHITECTURAL MOTIVATION & FOUR-PILLAR DESIGN

## 1.1 Why Conventional Diagram Parsers Fail on Executable Language Flowcharts
Traditional diagramming parsers (such as standalone JavaScript Mermaid parsers) and conventional imperative programming language parsers break when unified:
1. **Severe Lexical Collisions**: Mermaid flowchart tokens—`-->`, `->`, `---`, `<-`, `<-->`, `<==>`, `==`, `-.->`, `~~~`, `|label|`, `&`, `@{...}`, `%%`, `A[...]`, `A(...)`, `A{...}`—directly collide with Vetra assignments (`->`, `-->`, `<-`, `<--`), prefix array differences (`--- arr`), mutual pointers (`<==>`), approximate equality (`==`), pipeline pipes (`|>`, `||>`), bitwise AND/OR (`&`, `|`), modulo (`%`), in-place mutation (`@`), decorators (`$@`), and array/call/block brackets.
2. **Embedded Arbitrary Code Inside Visual Nodes**: Unlike pure static diagrams, an executable `$flowchart` contains live `$if`, `$for`, `$while`, `$loop`, `$par_for`, `$switch`, `$jump`, `$try`/`$catch`/`$defer`/`$saga`, `$pass` external objects (`$cls`, `$stmac`, `$queue`, `$fn`), and nested statements directly inside node bodies and edge guards (`-?[guard]->>`).
3. **Safety Across Arbitrary Jumps & Cycles**: Allowing cycles (`<<-`) and arbitrary `$jump(@label)` nodes in a multi-threaded `$pl` / `$pipeline` without formal CFG analysis causes livelocks, uninitialized variable reads, leaked RAII locks, and data races across parallel branches.
4. **Separate Layout & Execution Silos**: Conventional diagram engines cannot execute; conventional compilers cannot render visual topologies directly from IR.

## 1.2 The Four-Pillar Registrar Flowchart Engine Architecture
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
    ▼ Mode = FullPipeline / ParamPipeline ▼ Mode = DisplayOnly / DumpGraph
[Stage 6A: $pl / $pipeline IR Lowering] [Stage 6B: Sugiyama / Dagre / ELK Solver]
  ├── $stage ($fn/$routine/$nano/$pico)   ├── Greedy FAS Cycle Reversal
  ├── $latch / Vyukov $chan[T]            ├── Coffman-Graham / Longest-Path Rank
  ├── $cl + $rob Speculative Branching    ├── Barycenter Crossing Minimization
  ├── RCU Epoch Switch Table ($tc)        ├── Brandes-Kopf X/Y + Orthogonal Route
  └── $std::errors + $saga Unwind Pads    └── ANSI Unicode / SVG / DOT / Mermaid
```

---

# 3. SIMD PRESCAN, CONTEXT-SWITCHED LEXER & DISAMBIGUATION RULES

## 3.1 SIMD Structural Indexer (`AVX-512` / `ARM SVE2`)
Before scalar tokenization runs, a 64-byte SIMD kernel indexes all structural delimiter offsets into a compact cache-resident bitmask index (`$vmem.$tier0_cache`):
- **Line/Stmt Boundaries**: `\n`, `;`, `#`
- **Connector Stems & Arrows**: `-`, `=`, `>`, `<`, `.`, `~`, `:`, `?`, `@`, `!`, `o`, `x`
- **Delimiters & Multiplexers**: `[`, `]`, `(`, `)`, `{`, `}`, `|`, `&`, `%`
- **Strings, Escapes & Annotations**: `"`, `'`, `` ` ``, `\`

## 3.2 Token Taxonomy (`ParserTokenKind`)
| Category | Token Variants | Example Lexemes |
| :--- | :--- | :--- |
| **Header & Layout** | `KW_FLOWCHART`, `KW_GRAPH`, `KW_PPL`, `KW_PARAMPIPELINE`, `DIR_TOKEN`, `YAML_CONFIG`, `INIT_DIRECTIVE` | `flowchart`, `TD`, `TB`, `BT`, `RL`, `LR`, `$ppl`, `$parampipeline`, `layout: elk` |
| **Mermaid Shapes** | `M_RECT`, `M_ROUND`, `M_STADIUM`, `M_SUBPROC`, `M_CYL`, `M_CIRCLE`, `M_DBLCIRC`, `M_DIAM`, `M_HEX`, `M_PARA_R`, `M_PARA_L`, `M_TRAP`, `M_INV_TRAP`, `M_FLAG`, `M_V11_ATTR` | `[...]`, `([...])`, `[[...]]`, `[(...)]`, `((...))`, `@{ shape: hex }` |
| **Mermaid Links** | `M_ARROW`, `M_OPEN`, `M_DOTTED_ARROW`, `M_THICK_ARROW`, `M_INVIS`, `M_CIRCLE_LINK`, `M_CROSS_LINK`, `M_BIDIR`, `M_PIPE_LABEL` | `-->`, `---->`, `---`, `-.->`, `==>`, `~~~`, `o--o`, `\|yes\|` |
| **Collision-Free Native Edges** | `N_ARROW`, `N_THICK`, `N_DOTTED`, `N_INVIS`, `N_BIDIR`, `N_CIRCLE`, `N_CROSS`, `N_BACK_EDGE`, `N_SCATTER`, `N_JOIN` | `->>`, `=>>`, `-.->>`, `~..~`, `<<->>`, `o::o`, `x::x`, `<<-`, `++>>`, `>>++` |
| **Native Edge Modifiers** | `N_LABEL_MOD`, `N_GUARD_MOD`, `N_VARIANT_MOD`, `N_FAULT_MOD` | `-:[lbl]->>`, `-?[x>0]->>`, `-@[grp:v2]->>`, `-!>[NetErr]->>` |
| **Inbuilt Control Nodes** | `KW_IF`, `KW_ELIF`, `KW_ELSE`, `KW_MATCH`, `KW_COMPTIME_IF`, `KW_FOR`, `KW_WHILE`, `KW_UNTIL`, `KW_LOOP`, `KW_PAR_FOR`, `KW_BREAK`, `KW_CONTINUE`, `KW_SWITCH`, `KW_SWITCH_GRP`, `KW_VARIANT`, `KW_LABEL`, `KW_JUMP`, `KW_SUBFLOW`, `KW_GATE`, `KW_RET`, `KW_YIELD`, `KW_TRY`, `KW_CATCH`, `KW_FINALLY`, `KW_DEFER`, `KW_RAISE`, `KW_RETRY`, `KW_SAGA`, `KW_DLQ`, `KW_MIRROR` | `$if`, `$for`, `$switch_group`, `$jump`, `$try`, `$saga_rollback` |
| **Pass-In & Island Code** | `KW_PASS`, `ISLAND_BLOCK`, `ISLAND_EXPR`, `STYLE_CMD`, `CLICK_CMD` | `$pass { ... }`, `{ ... }`, `classDef`, `style`, `click` |
| **Embedded Code Blocks** | `CODE_OPEN` (`{{` before a fence), `CODE_BLOCK` (opaque fenced text with fence length, form, line offsets), `KW_OBJECT`, `BIND_LABEL` | `id{{``` ... ```}}`, `$object: "Name";`, `-:["bind a = left.rows"]->>` |

## 3.3 Longest-Match & $k$-Token Lookahead Disambiguation Rules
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
6. **Code nodes vs the hexagon (`{{`)**:
   - `{{` followed after white space and line breaks by three or more backticks is a code node (`CODE_OPEN`); anything else is the hexagon `{{text}}`. The fence is the maximal backtick run `n`; the block ends at the first run `m >= n` followed by `}}`; a run `>= n` not followed by `}}` is the premature fence error; `{{`, `}}`, `#`, `%%` inside are plain text; the scan is one linear pass over the SIMD backtick mask and bit-identical to the scalar path (rule book FLW-CODE-02..05, 14).

## 3.4 Mermaid Flowchart Dialect Coverage (Classic and v11)

`MermaidStrict` accepts the Mermaid flowchart language (Mermaid 11.x) and `Hybrid` accepts it inside `$mermaid { ... }` islands. Coverage is table-driven: every row names the Mermaid construct, the token kind it produces and its IR meaning. Anything not listed is rejected with `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (unknown construct, FLW-MER-01) rather than silently ignored; an unknown *shape* name is `FPE-E002` (`ERR_FPE_UNKNOWN_SHAPE`, FLW-SYN-11).

### 3.4.1 Header, Direction and Configuration
| Construct | Example | Token / IR | Notes |
| :--- | :--- | :--- | :--- |
| Header keyword | `flowchart TD` / `graph LR` | `KW_FLOWCHART` / `KW_GRAPH` | `graph` is an alias; `flowchart-elk` selects ELK layout |
| Direction | `TB`, `TD` (= `TB`), `BT`, `RL`, `LR` | `DIR_TOKEN` -> `FlowDirection` | per-subgraph `direction` is honoured only when no node inside is linked to the outside (same rule as Mermaid) |
| YAML frontmatter | `---\ntitle: X\nconfig:\n  layout: elk\n  flowchart: {curve: basis}\n---` | `YAML_CONFIG` -> `FlowDialectMeta` | `title`, `config.theme`, `config.layout` (`dagre`/`elk`), `config.flowchart.*` |
| Init directive | `%%{init: {"flowchart": {"curve": "linear"}}}%%` | `INIT_DIRECTIVE` | JSON object; merged over frontmatter (directive wins) |
| Comment | `%% text` | skipped, kept in trivia | trivia is preserved for round-trip printing |
| Config keys honoured | `curve` (`basis`, `bumpX`, `bumpY`, `cardinal`, `catmullRom`, `linear`, `monotoneX`, `monotoneY`, `natural`, `step`, `stepAfter`, `stepBefore`), `nodeSpacing` (50), `rankSpacing` (50), `padding` (15), `wrappingWidth` (200), `htmlLabels` (ignored: labels are plain/markdown), `defaultRenderer` | `FlowDialectMeta` | numbers outside `0..2000` raise `FPE-E002` |

### 3.4.2 Node Shapes
Classic bracket forms: `A[Rect]`, `A(Round)`, `A([Stadium])`, `A[[Subroutine]]`, `A[(Database)]`, `A((Circle))`, `A(((DoubleCircle)))`, `A>Asymmetric]`, `A{Diamond}`, `A{{Hexagon}}`, `A[/Parallelogram/]`, `A[\Parallelogram alt\]`, `A[/Trapezoid\]`, `A[\Trapezoid alt/]`. Mermaid v11 attribute form `A@{ shape: <name>, label: "text", icon: "...", form: "..." , pos: "t|b", h: n, w: n, constraint: "on|off" }` uses the short names below (aliases in parentheses):

| Short name | Aliases | Meaning |
| :--- | :--- | :--- |
| `rect` | `proc`, `process`, `rectangle` | process |
| `rounded` | `event` | event |
| `stadium` | `terminal`, `pill` | terminal point |
| `fr-rect` | `subprocess`, `subroutine`, `framed-rectangle` | subroutine |
| `cyl` | `db`, `database`, `cylinder` | database |
| `circle` | `circ` | start/junction |
| `diam` | `decision`, `question` | decision |
| `hex` | `hexagon`, `prepare` | preparation |
| `lean-r`, `lean-l` | `in-out`, `out-in` | input/output |
| `trap-b`, `trap-t` | `priority`, `manual` | trapezoid base-bottom/top |
| `dbl-circ` | `double-circle` | stop |
| `doc`, `docs`, `lin-doc`, `tag-doc` | `document`, `documents`, `lined-document` | document variants |
| `st-rect` | `processes`, `stacked-rectangle` | multiple process |
| `div-rect` | `divided-process` | divided process |
| `win-pane` | `internal-storage` | internal storage |
| `notch-rect` | `card` | card |
| `notch-pent` | `loop-limit` | loop limit |
| `sl-rect` | `manual-input` | manual input |
| `tri`, `flip-tri` | `extract`, `manual-file` | triangle / flipped |
| `hourglass` | `collate` | collate |
| `f-circ`, `sm-circ`, `fr-circ`, `cross-circ` | `junction`, `start`, `stop`, `summary` | small circles |
| `bolt` | `com-link`, `lightning-bolt` | communication link |
| `bow-rect` | `stored-data` | stored data |
| `h-cyl`, `lin-cyl` | `das`, `disk` | direct/sequential storage |
| `curv-trap` | `display` | display |
| `delay` | | delay |
| `brace`, `brace-r`, `braces` | `comment` | comment |
| `text` | | free text |
| `odd` | `flag`, `paper-tape` | asymmetric / flag |

Unknown short names produce `FPE-E002` (`ERR_FPE_UNKNOWN_SHAPE`) with a did-you-mean suggestion computed by Damerau-Levenshtein distance `<= 2` over the table above. Shapes map to a `NodeShape` enum used only by the layout/render backends; execution lowering ignores shape except `diam` / `decision` (becomes an `$if` diamond when the node body contains a guard) and `circle` / `stadium` (entry / exit when flagged `start`/`stop`).

### 3.4.3 Links
| Mermaid | Meaning | Token | Variants |
| :--- | :--- | :--- | :--- |
| `A --> B` | arrow | `M_ARROW` | extra dashes add rank span: `--->`, `---->` (`rank_span = dashes - 2 + 1`) |
| `A --- B` | open link | `M_OPEN` | |
| `A -- text --> B`, `A -->|text| B` | labelled arrow | `M_ARROW` + `M_PIPE_LABEL` | `A -- text --- B` for open |
| `A -.-> B`, `A -.- B` | dotted | `M_DOTTED_ARROW` | `-..->` lengthens |
| `A ==> B`, `A === B` | thick | `M_THICK_ARROW` | `====>` lengthens |
| `A ~~~ B` | invisible (layout only) | `M_INVIS` | produces no runtime edge |
| `A --o B`, `A --x B` | circle / cross end | `M_CIRCLE_LINK` / `M_CROSS_LINK` | `A---oB` is parsed as `A --- oB` (node `oB`); write `A --- o` with a space or capitalise to disambiguate (same as Mermaid) |
| `A <--> B`, `A o--o B`, `A x--x B` | bidirectional | `M_BIDIR` | |
| `A & B --> C & D` | node groups | expands to 4 edges | cartesian expansion bounded by `max_group_expansion = 4096` |
| `A e1@--> B` | edge id (v11.6) | `M_EDGE_ID` | referenced by `e1@{ animate: true, animation: fast, curve: linear }` |
| `linkStyle 0 stroke:#f66,stroke-width:2px` | style by edge index (declaration order, `default` for all) | `STYLE_CMD` | indices out of range -> warning |

Edge semantics when lowered to `$pl`: `-->`, `---`, `==>`, `-.->`, `--o` all become a forward data edge (`->>`) with a `style` attribute, a labelled edge carries the label as the edge guard name only when the label parses as a boolean expression and the source node is a decision (otherwise it is a display label), `~~~` is dropped, and bidirectional links lower to two edges in opposite directions that must form a legal bounded cycle (`$max_iters`) else `FPE-E003`.

### 3.4.4 Subgraphs, Styling and Interaction
| Construct | Example | Notes |
| :--- | :--- | :--- |
| Subgraph | `subgraph id [Title] ... end` | `end` is a reserved lowercase word: a node whose id/label is exactly `end` must be capitalised or quoted (`FPE-E001` hint) |
| Nested subgraphs | up to `max_subgraph_depth = 64` | cluster hierarchy in IR (`parent` field) |
| Edge to/from a subgraph | `A --> sg1` | allowed; routed to the cluster border |
| Style statements | `style id fill:#f9f,stroke:#333`, `classDef cls fill:#f96`, `class a,b cls`, `A:::cls`, `linkStyle` | stored in `StyleTable`; no execution effect |
| Icons / FontAwesome | `A[fa:fa-car Car]` | label contains `IconRef`; render targets without icon fonts print the text only |
| Markdown strings | ``A["`**bold** _italic_`"]`` | rendered as styled spans in SVG; stripped to plain text in ANSI |
| Interaction | `click A callback "tooltip"`, `click A href "https://x" _blank` | stored as `ClickAction::{Callback(name), Href(url, target)}`; **never executes code**: callbacks bind only to registered Vetra `$fn` names in `Hybrid`/`Native` mode, and `javascript:`/`data:`/`vbscript:` URLs are rejected with `ERR_FPE_UNSAFE_URL` |
| Tooltips and accessibility | `accTitle:`, `accDescr:` | preserved and emitted as SVG `<title>`/`<desc>` and `aria-*` attributes |
| HTML in labels | `<br/>`, `<b>`, entity codes `#quot;` `#9829;` | `<br/>` becomes a newline; other tags are escaped (no raw HTML in SVG) |

### 3.4.5 Parser Limits (all configurable on `ParseOptions`)
| Limit | Default | Violation |
| :--- | :-: | :--- |
| `max_text_bytes` | `16 MiB` | `ERR_FPE_INPUT_TOO_LARGE` (Mermaid's own default is `50_000` characters; a Mermaid-compat profile `--profile mermaid` sets that) |
| `max_nodes` / `max_edges` | `1_000_000` / `4_000_000` | `ERR_FPE_INPUT_TOO_LARGE`; streaming parse mode lifts the in-memory cap, see 12.3 |
| `max_island_depth` | `32` | `ERR_FPE_NESTING_TOO_DEEP` |
| `max_subgraph_depth` | `64` | `ERR_FPE_NESTING_TOO_DEEP` |
| `max_label_bytes` | `64 KiB` | `FPE-E002` |
| `max_group_expansion` | `4096` edges per `&` statement | `ERR_FPE_INPUT_TOO_LARGE` |
| `recovery_budget` | `1000` panic-skips | after the budget the parser stops with the diagnostics so far |
| `max_code_bytes` / `max_fence_len` | `1_048_576` per block / `64` backticks | `ERR_FPE_INPUT_TOO_LARGE` |
| `max_code_nodes` / `max_code_ports` | `100_000` / `64` in and `64` out per node | `ERR_FPE_INPUT_TOO_LARGE` |

---

# 4. FORMAL EBNF GRAMMAR, ISLAND CODE PARSING & SYNTAX RECOVERY

## 4.1 Unified Core EBNF Specification
```ebnf
FlowchartUnit   ::= SimpleFlowDecl | MermaidBlock | FlowchartProgramDecl ;

SimpleFlowDecl  ::= "$flow_simple" ":" StringLit "(" DirOpt? ")" "{" SimpleStmt* "}"        (* canonical declaration form *)
                  | "$flow_simple" "(" StringLit ("," DirOpt)? ")" "{" SimpleStmt* "}"      (* call-like alias, same IR *)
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

NativeEdgeOp    ::= "->>" | "=>>" | "-.->>" | "~..~" | "-::-" | "<<->>" | "<=>>" | "o::o" | "x::x" | "<<-"
                  | "-:" "[" StringExpr "]" "->>"
                  | "-?" "[" BoolExpr "]" "->>"
                  | "-@" "[" IDENT ":" StringExpr "]" "->>"
                  | "-!>" "[" ErrPattern (":" NodeRef)? "]" "->>" ;

EdgeChain       ::= NodeGroup ( (NativeEdgeOp | "++>>" | ">>++") NodeGroup )+ ;
NodeGroup       ::= NodeRef | "(" Branch ("," Branch)+ ")" ;      (* a branch may be a chain; see rule book FLW-SYN-03 *)
Branch          ::= NodeRef ( NativeEdgeOp NodeRef )* ;

SwitchGroupBlock::= "$switch_group" ":" StringLit "{" VariantBlock+ SwitchRulesBlock? "}" ;
VariantBlock    ::= "$variant" ":" StringLit "{" GraphItem* "}" ;
```

## 4.2 Island Code Parsing Inside Nodes & Edge Guards
Whenever the parser enters `$node: id @shape("lbl") { ... }`, `-?[ guard_expr ]->>`, or `$pass { ... }`:
1. The parser saves the outer graph state and delegates the delimited span cleanly to the **Vetra Expression / Statement Parser** (`compilation-engine` front-end).
2. Brace depth (`{ ... }`) and bracket depth (`[ ... ]`) are balanced inside string/comment-aware scanning, recording exact `SourceSpan` byte offsets so breakpoints and stack traces point directly to the line inside the flowchart node!
3. References inside `{ ... }` are resolved against local variables, `$pass` injected constructs (`$arr`, `$dict`, `$queue`, `$buf`, `$reg`, `$cls`, `$fn`, `$stmac`, `$cl`), and `$std::*` imports.

## 4.3 Panic-Mode Syntax Recovery (IDE & Live Edit Safe)
If a syntax error occurs (e.g., dangling `->>` with missing target node, unclosed `-?[`, unknown `@{ shape: ... }`, or malformed expression inside `$node`):
- The parser records a typed **`FlowchartParseError`** with exact `line`, `col`, `token`, and suggested fix (`Hint: Did you mean '->>' instead of '-->' in native $flowchart mode?`).
- It skips forward cleanly to the next safe synchronization token (`;`, `\n`, `}`, or `end`), resuming parsing on remaining nodes and subgraphs so **one syntax error never suppresses downstream diagnostics or live IDE preview rendering**.

## 4.4 Mermaid-Subset EBNF and Native Operator Semantics

```ebnf
MermaidBlock    ::= Frontmatter? Directive* ("flowchart" | "graph") Direction? NL MStmt* ;
Direction       ::= "TB" | "TD" | "BT" | "RL" | "LR" ;
MStmt           ::= MNodeChain NL | Subgraph | StyleStmt | ClassStmt | ClickStmt | LinkStyleStmt
                  | "direction" Direction NL | AccStmt | Comment ;
MNodeChain      ::= MNodeGroup ( MLink MNodeGroup )* ;
MNodeGroup      ::= MNode ( "&" MNode )* ;
MNode           ::= MId ( MShape | AttrShape )? ( ":::" MId )? ;
MShape          ::= "[" Text "]" | "(" Text ")" | "([" Text "])" | "[[" Text "]]" | "[(" Text ")]"
                  | "((" Text "))" | "(((" Text ")))" | ">" Text "]" | "{" Text "}" | "{{" Text "}}"
                  | "[/" Text "/]" | "[\" Text "\]" | "[/" Text "\]" | "[\" Text "/]" ;
AttrShape       ::= "@{" KeyValue ( "," KeyValue )* "}" ;
MLink           ::= EdgeId? ( LinkBody | LinkBody "|" Text "|" | "--" Text LinkEnd | "==" Text LinkEnd | "-." Text ".-" ) ;
Subgraph        ::= "subgraph" MId ( "[" Text "]" )? NL MStmt* "end" NL ;
```

The Mermaid grammar is LL(1) after the lexer has resolved bracket and link tokens (Section 3.3), so no backtracking beyond the lexer's `k <= 3` lookahead is needed. Text inside shapes may contain quoted strings and markdown strings; unquoted text may not contain the closing bracket sequence of its own shape (`FPE-E002`).

### 4.4.1 Native Edge Operator Semantics
| Operator | Name | Runtime meaning when lowered to `$pl` | Static rule |
| :--- | :--- | :--- | :--- |
| `->>` | forward edge | `$latch` handoff of the source stage output to the target stage | port types unify (`OutT <: InT`) |
| `=>>` | thick edge | forward edge with `$p0` priority on the `$tc` ring | same |
| `-.->>` | dotted edge | best-effort edge: item may be dropped under backpressure (`drop_oldest`) | consumer must be idempotent; checked by annotation `@idempotent` |
| `~..~` | invisible edge | layout constraint only; no runtime edge | never counted by SCC |
| `-::-` | open (undirected) edge | layout-only structural association; no runtime edge | never counted by SCC (FLW-KND-05) |
| `<=>>` | thick bidirectional | pair of thick forward edges forming a bounded cycle | requires `$max_iters` on one side (FLW-VAL-12) |
| `<<->>` | bidirectional | pair of forward edges forming a bounded cycle | requires `$max_iters` on one side |
| `o::o`, `x::x` | circle / cross decorated | forward edge with cancel (`x`) or acknowledge (`o`) semantics: `x` propagates `$handle::cancel()`, `o` requires an ack message | `x`-edges must target a stage that declares `on_cancel` |
| `<<-` | back edge | explicit cycle (loop) | requires `$max_iters > 0` or `CyclePolicy::ExplicitInfiniteDaemonLoop` |
| `-:[label]->>` | labelled edge | display label only | label is a string expression |
| `-?[guard]->>` | guarded edge | edge is taken iff `guard` evaluates `true`; guards on one source form an `$if/$elif/$else` chain in declaration order; `-?[else]->>` is the default | guards pure; exhaustiveness checked like `$match`: no `else` and no proof of exhaustiveness is an error in `FullPipeline`/`ParamPipeline` and a warning otherwise (FLW-VAL-21) |
| `-@[group:variant]->>` | variant edge | selects a `$switch_group` variant | all variants converge (Stage 5 port unification) |
| `-!>[Err:node]->>` | fault edge | taken when the source node returns `Err` matching `Err` (type or enum variant) | `ErrPattern` must be an error type in scope |
| `++>>` | fork (scatter) | spawns each target branch as an independent `$routine` | disjoint borrows (Section 5.3) |
| `>>++` | join (gather) | barrier: completes when all (or `quorum k`) branches finish | join arity equals fork arity unless `-?[quorum k]` |

> **PENDING CONVENTION (R2-B3-04)**: join-policy keywords (`all`, `any`, `quorum k`, `first_ok`), the edge attributes `@idempotent` and `@bounded_by(n)`, and the stage hook `on_cancel` are proposed by this document for the `$flowchart` dialect; the conventions define none of them (see `gaps/B3.md`).

Join policy keywords (`all`, `any`, `quorum k`, `first_ok`) change when `>>++` fires; `any`/`first_ok` cancel the remaining branches through `$handle::cancel()` and the cancelled branches run their `$defer` blocks.


## 4.5 Embedded Code Blocks (Code Nodes): Lexing, Parsing and AST

A node body written `{{` + a backtick fence + Vetra code + closing fence + `}}` is a *code node* (rule book Section 13, rules `FLW-CODE-01..15`). The engine treats the fenced text as one opaque token during the structural pass and parses it only afterwards, with the Vetra statement parser in `Segment` mode.

```ebnf
CodeBody       ::= "{{" ( SP | NL )* OpenFence InfoLine? CodeText CloseFence SP* "}}" ;
OpenFence      ::= "`" "`" "`" "`"* ;                (* maximal run, n >= 3 *)
InfoLine       ::= SP* "vetra" SP* NL ;              (* optional, default vetra *)
CloseFence     ::= "`"{m} ;                          (* first run with m >= n followed by SP* "}}" *)
NodeRef        ::= "@" IDENT ( "(" ( STRING | ExprList ) ")" )? ( "{" ( STRING | Stmt* ) "}" | CodeBody )? Annotation* ;
NodeDecl       ::= "$node" ":" Id ( "(" STRING ")" )? Annotation* NodeAttrs? ( Block | CodeBody | ";" ) ;
MNode          ::= MId ( MShape | AttrShape | ( "[" STRING "]" | "(" STRING ")" )? CodeBody )? ( ":::" MId )* ;
HeaderItem     ::= ... | "$object" ":" STRING ";" ;                                      (* FLW-CODE-57 *)
```

**Lexer.** `{{` followed (after white space and line breaks) by three or more backticks switches the lexer to *code-block mode* (the existing `k <= 3` lookahead, Section 3.3 rule 6): a single linear scan over the SIMD backtick bitmask finds the matching closing run (FLW-CODE-04); the block becomes one token `CODE_BLOCK {start, end, fence_len, form, info, line_offsets}` and the Vetra lexer never sees it until `parse_segment`. A run `>= n` not followed by `}}` is the *premature fence* (`ERR_FPE_CODE_FENCE_UNCLOSED`, hint "use a longer fence"); the text `{{`, `}}`, `#`, `%%` and `/?` inside a block are plain text for this scan.

**AST and IR structures.**
```vetra
$enum: CodeKind { Statement, Callable, Definition, State, Subpipeline }
$enum: CodeForm { Block, Inline }
$enum: BindMode { Label, Name, Position, Scope, Default }
$enum: ParallelClass { Safe, StageOnly, Serial }

$struct: CodeBlock {
    str text;                         # verbatim, LF-normalised; dedent is applied only for printing
    u8 fence_len;  CodeForm form;  str info;
    Span source_span;                 # byte range of the code text in the flowchart source
    $list[u32] line_offsets;          # per-line start offsets: code (line, col) <-> file (line, col), FLW-CODE-08
    uint128 source_hash;                 # xxh3-128 of the normalised token stream (comments and white space excluded)
}

$struct: PortSpec { str name; str type_name; str ownership; bool is_required; Option[str] default; }

$struct: CodeNode {
    str id;  CodeKind kind;  CodeBlock block;
    $list[PortSpec] ports_in;  $list[PortSpec] ports_out;
    $list[str] defs;                  # hoisted definition names
    $list[str] effects;               # pure, reads_state, writes_state, io, rng, awaits
    str life;  str join;  str region; Option[str] entry;
    ParallelClass parallel_class;
    Option[Span] error_span;          # set when the node is an error node (broken: true)
}

$struct: BindingEntry { str dst; str src; BindMode mode; }
```
`FlowEdge` gains `Option[str] bind` and `$list[BindingEntry] bindings`; `FlowNode` gains `Option[CodeNode] code`. `CodeNode` is immutable after `bind_ports` and shared by clones (rule book Section 14).

---

# 5. CFG ANALYSIS, TARJAN SCC, DOMINATORS & BORROW-CHECKER UNWIND PASSES

After AST construction and `$pass` symbol binding, the analyzer constructs a typed **Control & Data Flow Graph (`FlowchartCFG`)** and runs four mandatory verification passes before compilation:

## 5.1 Tarjan Strongly Connected Components (SCC) Cycle Verifier
- Computes all maximal SCCs in $O(V + E)$ linear time using Tarjan's DFS low-link stack:
  - **SCC Size = 1 without self-loop**: Pure DAG node (`topo_rank` assigned directly).
  - **SCC Size >= 1 with cycle**: Every feedback back-edge inside the SCC MUST originate from either:
    1. A structured loop header (`$for`, `$while`, `$until`, `$par_for`), OR
    2. An explicit bounded cycle (`<<-` or loop node carrying `$max_iters > 0` or `CyclePolicy::ExplicitInfiniteDaemonLoop`).
  - Otherwise emits static compile error **`UnguardedCycleError`**, preventing accidental infinite stalls inside synchronous `$pipeline` stages.

## 5.2 Lengauer-Tarjan Dominator Tree & Safe `$jump` / RAII `$defer` Unwinding
- Computes immediate dominators (`idom[v]`) and lexical scope nesting across all `$subgraph`, `$for`, and `$try` regions:
  - **Initialization Dominance Proof**: For every `$jump(@target)`, the engine computes $\text{LCA}(\text{scope}(src), \text{scope}(dst))$. If entering `target` crosses into a lexical scope that declares uninitialized `$var` or `$own` resources without executing their initializer, the compiler rejects the jump (**`JumpBorrowViolation`**, `ERR_FPE_JUMP_SCOPE`).
  - **Automatic LIFO `$defer` & Destructor Injection**: For every scope exited along the edge `src -> LCA`, the lowering pass synthesizes an implicit **Edge Trampoline Block** containing all active RAII `drop` calls and registered `$defer { ... }` blocks in reverse declaration order before transferring control to `@target`!

## 5.3 Disjoint Borrow Checking Across `++>>` / `>>++` Parallel Forks
- When a path fans out via `++>>` onto multiple concurrent worker branches (`branch_a`, `branch_b`) and converges at `$join` (`>>++`):
  - The engine runs dataflow live-borrow analysis on all `$pass` handles (`$mut_ref`, `$ref`, `$own`).
  - Two concurrently active branches may hold overlapping `&T` (`$ref`) borrows, OR disjoint fields/slices, OR atomic/`$chan`/`$rob`-wrapped containers—but attempting to capture overlapping `$mut_ref` borrows across unserialized parallel edges triggers **`BorrowConflictAcrossForkError`**.

## 5.4 Bidirectional Port Type & Switch Variant Unification
- Every node exposes typed `in_ports` and `out_ports`. Across every `u -> v` edge (including `-!>` fault detours and `$switch_group` variant exits), the engine unifies `(OutT_u <: InT_v)` and verifies all `$variant` branches converge to compatible downstream types before lowering.

## 5.5 Stage 5d — `$ppl` / `$parampipeline` Forced-Static & Continuous-Gradient Verifier
When lowering a `$flowchart` with `FlowchartMode::ParamPipeline` into a **`$ppl` / `$parampipeline`** container (for LLMs, Transformers, MoE routers/experts, Mamba/SSMs, or 1F1B stages):
1. **`verify_ppl_static_coercion`**: Every non-parametric container (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`) captured in `$pass` or declared inside nodes is promoted to immutable `$static` compile-time metadata; any write/push/pop/mutation on it emits **`FPE-E008` (`PplStaticViolationError` / `ERR_PPL_NON_STATIC_CONTAINER`)**.
2. **`verify_ppl_gradient_continuity`**: Traces VJP dataflow across every differentiable node edge, residual skip, `$scatter` (`++>>`) / `$join` (`>>++`) MoE dispatch-combine, and `$parray` loop unroll—guaranteeing zero accidental gradient cut-offs (`FPE-E009` `GradientPathCutError`) and enforcing that gradients/updation strictly target the 9 Parametric Training Containers (`$param`..`$parray`, `$ppl`).
3. **`verify_ppl_ml_dl_disjointness`**: Partitions every node into disjoint typed lanes (`$ml_lane` / `ml::*` frozen `$static` vs `$dl_lane` / `dl::*` differentiable `$param` vs `$bridge_lane` / `bridge::*` surrogate bridge), asserting zero expert-slot/step-name/`$pdict` collisions (`FPE-E010` `PplMlDlCollisionError` / `E6004`), rejecting unfitted/unfrozen mutable `$std::ml` estimators inside `$ppl` (`FPE-E011` `UnfrozenMlInPplError` / `E6005`), and validating an explicit `$bridge_lane` (`StraightThrough`, `GumbelSoftmaxRouter`, `ParametricLift`, `FeatureConditionerStopGrad`) whenever `ml::*` flows into `dl::*`.

## 5.6 Additional Structural Passes (Stage 5e-5g)

Before lowering the engine runs three cheap, mandatory structural passes in addition to the four verifiers above. All are `COMPUTE` (pure, `O(V + E)`), emit diagnostics rather than abort, and are individually disable-able with `--no-flow-pass=<name>` for fuzzing.

| Pass | Checks | Diagnostic | Severity |
| :--- | :--- | :--- | :--- |
| `unreachable_nodes` | forward DFS from every entry node; nodes never reached (excluding `~..~` edges and nodes in `$subflow` libraries) | `ERR_FPE_UNREACHABLE_NODE` | warning |
| `entry_exit` | exactly the declared entries have in-degree 0; every non-daemon flow has at least one exit (out-degree 0 node or `$ret`) | `ERR_FPE_NO_ENTRY` | error (no entry) / warning (no exit) |
| `duplicate_ids` | node id table: same id with different label or shape | `ERR_FPE_DUP_NODE_ID` (`FPE-E012`) | error unless label and shape match exactly |

Deadlock analysis for forks: a `>>++` join whose branch set contains a branch that can reach a `<<-` back edge without a bounded `$max_iters` is flagged as a potential livelock (`ERR_FPE_DEADLOCK` / `FPE-E013`), because the join would wait forever; this is a conservative may-analysis (no false negatives on the supported subset, false positives suppressed with `@bounded_by(n)` on the branch entry).


## 5.7 Code-Node Passes: Classification, Port Binding, Embedded Check (P5a, P5b, P5c)

After AST construction and `$pass` symbol binding, graphs with code nodes run three more passes (rule book Section 13.2 to 13.4):

1. **P5a `classify_code`** (per node, parallelisable): `parse_segment`, item split into `D F P C S`, hoisting of definitions, the ordered algorithm of FLW-CODE-17 with the tie-breaks of FLW-CODE-18, verification of an explicit `@code(kind: ...)` (FLW-CODE-19); definitions are published to the object definition scope with name-uniqueness check (FLW-CODE-20, 40).
2. **P5b `bind_ports`** (canonical node order, FLW-DET-05): input discovery (free names, optional `$pass` header), output discovery (`$ret`, last expression, `$export`), then the three binding modes in precedence B1 label, B2 name, B3 position, then object scope, then default (FLW-CODE-26..39); call and return contracts (FLW-CODE-32, 33); join delivery `tuple` / `merge` / `dict` (FLW-CODE-35); ownership requirements of consumers against producers (FLW-CODE-37, 41).
3. **P5c `check_code`**: embedded type check and borrow check on the signatures, effect sets, capture sets and the race rule (FLW-CODE-42, 45, 48), call-graph acyclicity by Tarjan SCC (FLW-CODE-54), forbidden constructs (FLW-CODE-46, 47), and in `ppl` regions the static-container, gradient and control-flow rules (FLW-CODE-49..51) which feed the Stage 5d verifiers of Section 5.5.

All three are `COMPUTE`; they run before P6 (port types) and P8 (fork borrows), which then see the ports of code nodes.

---

# 6. DUAL/TRI BACKEND: `$pl`, `$ppl` (`$parampipeline`) LOWERING & SUGIYAMA VISUAL LAYOUT SOLVER

## 6.1 Backend A — Executable `$pipeline` (`$pl`) Lowering (`FlowchartIR` -> Native Code / Bytecode)
1. **Basic-Block & Stage Coalescing**: Linear zero-branch chains (`A ->> B ->> C`) in `SISE` or tight CPU loops can coalesce into fused `$nano_routine` blocks or stay stage-decoupled behind `$latch[A_B]` registers for parallel throughput pipelining (`$pipelining: parallel`).
2. **Branch Speculation & `$rob` Emission**: `$if` / `$match` / `$cl` diamonds emit branch tags allocated in `$rob`; mispredictions invoke `$flush` cleanly.
3. **RCU Epoch `$switch_group` Tables**: Compiles each `$switch_group` into an array of variant function/stage tables indexed by an atomic 64-bit epoch word in `$tier0_cache`, with `$tc` congestion hooks and `CircuitBreaker` sliding-window counters wired automatically.
4. **Fault & Saga Tables**: `$try` / `-!>` regions emit zero-cost DWARF/eh-table landing pads (`$std::errors`) plus a reverse-topological Saga undo cursor bitmask tracking which forward nodes succeeded before failure.

## 6.2 Backend C — Differentiable `$ppl` (`$parampipeline`) Lowering (`FlowchartIR` -> Unbroken VJP Model Graph)
1. **Static-Metadata Folding**: Folds all coerced `$static` non-parametric `$pass` containers (shapes, head counts, expert indices, layer schedules) into compile-time constants—eliminating dynamic graph breaks.
2. **Reverse-Mode Tape & Microbatch Scheduler**: Pairs each forward `$stage` with its adjoint VJP kernel storing boundary activations in `$preg` / `$parray`, MoE sparse routing gradients in `$pslice`, KV/RMSNorm/RoPE state in `$pbuf`, sharded parameters in `$pshard`, and coordinates `GPipe` / `1F1B` / `ZeroBubble` schedules across pipeline stages.

## 6.3 Backend B — Sugiyama / Dagre / ELK Hierarchical Visual Layout Solver
When `to_ansi_ascii()`, `display()`, `to_svg()`, `to_dot()`, or `--dump-pipeline-graph` runs (including for **`$flow_simple`** display-only diagrams):
1. **Greedy Feedback Arc Set (Cycle Reversal)**: Temporarily reverses cycle back-edges (`<<-`) so layering operates strictly on a DAG.
2. **Layer Rank Assignment**: Runs Longest-Path / Coffman-Graham layering (`LayoutEngine::Dagre` | `LayoutEngine::Elk` | `LayoutEngine::OrthogonalHardware`), splitting long multi-rank edges (`---->`) into virtual dummy nodes.
3. **Edge-Crossing Minimization**: Sweeps alternating top-down / bottom-up passes using Barycenter & Median ordering within each rank and subgraph cluster.
4. **Coordinate & Spline / Orthogonal Routing**: Applies Brandes-Köpf balanced coordinate placement and routes rectilinear (`90°`) or cubic Bezier edges avoiding node bounding boxes.
5. **Target Rasterizers**:
   - **Unicode / ANSI Box Rasterizer (`to_ansi_box` / `to_ansi_ascii`)**: Draws rounded (`╭─╮│╰─╯`), sharp (`┌─┐│└─┘`), double (`╔═╗║╚═╝`), or pure ASCII (`+--+`) boxes with centered multi-line labels, directional arrow glyphs (`──▶`, `══▶`, `╌╌▶`), edge badges, and optional live execution latency/variant heatmaps!
   - **SVG / DOT / Mermaid Pretty-Printer**: Emits crisp CSS-styled `<svg>`, Graphviz `.dot`, or round-tripped `.mmd`.

## 6.4 Layout Algorithms, Options and Output Formats

### 6.4.1 Layout Options (`LayoutOptions`)
| Option | Default | Meaning |
| :--- | :-: | :--- |
| `engine` | `Dagre` | `Dagre`, `Elk`, `OrthogonalHardware` (for circuit-like diagrams) |
| `direction` | from header | `TB`/`BT`/`LR`/`RL` |
| `node_sep` / `rank_sep` | `50` / `50` | spacing in layout units (px for SVG, character cells for ANSI) |
| `ranker` (Dagre) | `NetworkSimplex` | `NetworkSimplex` (optimal total edge length), `TightTree`, `LongestPath` (fastest, widest) |
| `acyclicer` | `GreedyFas` | cycle breaking (`GreedyFas`, `Dfs`) |
| `edge_routing` | `Splines` | `Splines` (cubic Bezier through virtual nodes), `Polyline`, `Orthogonal` |
| `elk_algorithm` | `layered` | ELK algorithms: `layered` (Sugiyama), `mrtree`, `force`, `stress`, `radial`, `box`, `disco` (disconnected components) |
| `crossing_minimization` | `Barycenter` | `Barycenter`, `Median`, `LayerSweep` (ELK), `Greedy` + transpose refinement; sweeps default `24` |
| `compact` | `true` | Brandes-Köpf with four alignments averaged |
| `cluster_padding` | `15` | subgraph padding |
| `max_runtime_ms` | `2000` | documents the work budget `max_layout_work` (`25_000` units per ms); when the *work counter* (not the wall clock) exceeds it, fall back to `LongestPath` + `Barycenter` with 4 sweeps (never fail; FLW-LAY-03) |
| `deterministic` | `true` | tie-breaking by node declaration order; output is byte-identical across x86-64 and ARM64 |

### 6.4.2 Complexity and Quality
| Phase | Time | Notes |
| :--- | :-: | :--- |
| Cycle removal (greedy FAS, Eades-Lin-Smyth) | `O(E)` | `<= E/2 - V/6` reversed edges bound |
| Network-simplex ranking | `O(V E)` typical, worst-case exponential bound not reached in practice | `LongestPath` is `O(V + E)` |
| Long-edge splitting | `O(E x span)` | dummy nodes are arena nodes |
| Crossing minimization | `O(sweeps x E log V)` | NP-hard exactly; heuristic |
| Coordinate assignment (Brandes-Köpf) | `O(V + E)` | |
| Edge routing | `O(E x bends)` | orthogonal routing uses a visibility graph per cluster |

Layout of a `5,000`-node DAG targets `< 250 ms` with `LongestPath`, `< 1.5 s` with `NetworkSimplex`. Layout is `ASYNC` (`layout_async` returns `$handle[LaidOutGraph]`) and cancellable; the synchronous `layout` is a convenience wrapper allowed only on small graphs (`<= 2,000` nodes) in `$test` and CLI contexts.

### 6.4.3 Output Formats and IR Schema
| Format | Writer | Round-trip | Notes |
| :--- | :--- | :-: | :--- |
| Mermaid (`.mmd`) | `to_mermaid()` | yes (`parse -> print -> parse` equality) | trivia/comments preserved unless `strip_trivia` |
| Graphviz DOT | `to_dot()` | export only | `rankdir`, `shape` mapped from `NodeShape` (`box`, `ellipse`, `diamond`, `cylinder`, `hexagon`, `parallelogram`) |
| SVG | `to_svg(SvgStyle)` | export only | no scripts, no external references, deterministic ids |
| JSON IR | `to_json()` | yes | schema below |
| ANSI/Unicode, ASCII | `to_ansi_box`, `to_ansi_ascii` | export only | `BoxStyle::{UnicodeRounded, UnicodeSharp, UnicodeDouble, Ascii}` |
| PNG/PDF | via `$std::graphics` rasteriser consuming the SVG | export only | not part of this engine |

```json
{
  "version": 1,
  "dialect": "NativeCollisionFree",
  "direction": "LR",
  "nodes": [ {"id": "AuthCheck", "label": "Auth", "shape": "diam", "parent": null,
              "span": {"line": 3, "col": 5, "len": 9}, "x": 120.0, "y": 40.0, "w": 90.0, "h": 50.0} ],
  "edges": [ {"id": "e0", "from": "Start", "to": "AuthCheck", "kind": "standard",
              "label": null, "guard": null, "variant": null, "rank_span": 1,
              "route": [[60,40],[120,40]]} ],
  "clusters": [],
  "styles": {"classes": {}, "link_styles": []},
  "diagnostics": []
}
```
Version bumps are additive; consumers must ignore unknown fields. The sample shows a subset of the schema and lists keys in reading order; the complete field set (node `kind`, `lib_kind`, `region`, `bind`, `attrs`, edge `back`, `error`, `clusters`, `switch_groups`) and the alphabetical key order of the writer are defined in rule-book Section 3.1 (FLW-IR-01, FLW-IR-02).


## 6.5 Backend D: Code-Node Lowering into One Container Object

The lowering of a graph with code nodes is `COMPILE_OBJECT` (rule book FLW-CODE-67): definitions are hoisted, `state` containers become `$field`s initialised in `$init`, callable entries become methods, executable code nodes become stage methods `$_c_<id>` (fused per FLW-PL-05), the container header is the `$pl:` or `$ppl:` header of Backend A / C plus `$object`, the entry point is `$fw` for `$ppl` or the existing `$pl` run API, an optional `$stmac` has one state per executable code node, and the emitted text is compiled by the compilation engine (type check, borrow check) with diagnostics mapped back to the embedded positions (FLW-CODE-71). The object kind is chosen by FLW-CODE-56 (container keyword, `$mode`, `@code(region:)`, then content: gradient-bearing code selects `$ppl`); mixed graphs become one outer `$pl` object with `ppl` member objects (FLW-CODE-65). Compiled stage methods are cached under the content key of FLW-CODE-70 in `$vmem.$tier2_dram` (`256 MiB` LRU, optional `$tier5_storage` persistence), shared by all threads and clones.

Incremental behaviour (FLW-CODE-72): a code block is an atomic damage unit; only the edited node is re-segmented, re-classified and re-bound; an unchanged *signature* (kind, ports, exports, effects, direct calls, defined symbols) re-checks only the node and re-lowers only its stage method; a changed signature re-checks the closure of dependants (bound out-ports, or the `used_by` index for definitions and service callables). A fence edit that changes the number of backtick runs `>= 3` in the document is structural (damage to the end of the unit, with the `25 %` full-parse fallback). Thread safety (FLW-CODE-73): segment ASTs, binding tables and the stage cache are read-only shared; `parse_segment`, `bind_ports` and `compile_object` of different nodes run concurrently and merge diagnostics by the `(line, col, rule)` sort.

---

# 7. FORMAL PARSER & ENGINE STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state inside **`flowchart_parser_engine_fsm`** MUST be declared as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_fpe_idle                   { $id: 0;  $name: "FPE_IDLE";                   uint64 source_len <- 0; }
$struct: $state_fpe_prescan_frontmatter    { $id: 1;  $name: "FPE_PRESCAN_FRONTMATTER";    str dialect_detected <- ""; }
$struct: $state_fpe_lexing_simd            { $id: 2;  $name: "FPE_LEXING_SIMD";            uint64 tokens_emitted <- 0; }
$struct: $state_fpe_parsing_ast            { $id: 3;  $name: "FPE_PARSING_AST";            uint32 nodes_built <- 0; }
$struct: $state_fpe_parsing_embedded_code  { $id: 4;  $name: "FPE_PARSING_EMBEDDED_CODE";  uint16 island_depth <- 0; }
$struct: $state_fpe_resolving_pass_symbols { $id: 5;  $name: "FPE_RESOLVING_PASS_SYMBOLS"; uint32 bound_count <- 0; }
$struct: $state_fpe_verifying_cfg_scc      { $id: 6;  $name: "FPE_VERIFYING_CFG_SCC";      uint32 scc_count <- 0; }
$struct: $state_fpe_checking_borrows_unwinds { $id: 7; $name: "FPE_CHECKING_BORROWS";     uint32 unwinds_emitted <- 0; }
$struct: $state_fpe_lowering_pipeline_ir   { $id: 8;  $name: "FPE_LOWERING_PIPELINE_IR";   uint32 stages_lowered <- 0; }
$struct: $state_fpe_solving_visual_layout  { $id: 9;  $name: "FPE_SOLVING_VISUAL_LAYOUT";  uint32 crossings <- 0; }
$struct: $state_fpe_error_recovery         { $id: 10; $name: "FPE_ERROR_RECOVERY";         uint32 panic_skips <- 0; }
$struct: $state_fpe_scanning_code_fence    { $id: 11; $name: "FPE_SCANNING_CODE_FENCE";    uint8 fence_len <- 0; uint32 blocks_indexed <- 0; }
$struct: $state_fpe_classifying_code_nodes { $id: 12; $name: "FPE_CLASSIFYING_CODE_NODES"; uint32 nodes_classified <- 0; }
$struct: $state_fpe_binding_ports          { $id: 13; $name: "FPE_BINDING_PORTS";          uint32 inputs_bound <- 0; uint32 inputs_unbound <- 0; }
$struct: $state_fpe_checking_code_segments { $id: 14; $name: "FPE_CHECKING_CODE_SEGMENTS"; uint32 blocks_checked <- 0; }
$struct: $state_fpe_compiling_object       { $id: 15; $name: "FPE_COMPILING_OBJECT";       uint32 methods_emitted <- 0; uint32 cache_hits <- 0; }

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
    $transition: ($from <- &$state_fpe_resolving_pass_symbols, $to <- &$state_fpe_verifying_cfg_scc, $guard <- (symbols_bound == true && has_code_nodes == false)) {
        $current_state <- &$state_fpe_verifying_cfg_scc;
    }
    $transition: ($from <- &$state_fpe_parsing_ast, $to <- &$state_fpe_scanning_code_fence, $guard <- (code_open_seen == true)) {
        $current_state <- &$state_fpe_scanning_code_fence;
    }
    $transition: ($from <- &$state_fpe_scanning_code_fence, $to <- &$state_fpe_parsing_ast, $guard <- (fence_closed == true)) {
        $current_state <- &$state_fpe_parsing_ast;
    }
    $transition: ($from <- &$state_fpe_scanning_code_fence, $to <- &$state_fpe_error_recovery, $guard <- (fence_unclosed == true)) {
        $current_state <- &$state_fpe_error_recovery;
    }
    $transition: ($from <- &$state_fpe_resolving_pass_symbols, $to <- &$state_fpe_classifying_code_nodes, $guard <- (symbols_bound == true && has_code_nodes == true)) {
        $current_state <- &$state_fpe_classifying_code_nodes;
    }
    $transition: ($from <- &$state_fpe_classifying_code_nodes, $to <- &$state_fpe_binding_ports, $guard <- (kinds_assigned == true)) {
        $current_state <- &$state_fpe_binding_ports;
    }
    $transition: ($from <- &$state_fpe_binding_ports, $to <- &$state_fpe_checking_code_segments, $guard <- (ports_bound == true)) {
        $current_state <- &$state_fpe_checking_code_segments;
    }
    $transition: ($from <- &$state_fpe_checking_code_segments, $to <- &$state_fpe_verifying_cfg_scc, $guard <- (code_checked == true)) {
        $current_state <- &$state_fpe_verifying_cfg_scc;
    }
    $transition: ($from <- &$state_fpe_lowering_pipeline_ir, $to <- &$state_fpe_compiling_object, $guard <- (has_code_nodes == true && object_requested == true)) {
        $current_state <- &$state_fpe_compiling_object;
    }
    $transition: ($from <- &$state_fpe_compiling_object, $to <- &$state_fpe_solving_visual_layout, $guard <- (dump_graph_requested == true)) {
        $current_state <- &$state_fpe_solving_visual_layout;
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

# 7A. SELF-CLONING COORDINATOR AND CLONE STATE MACHINES (`$stmac`)

The engine can clone itself for one job (parse, validate, layout, compile or run of one flowchart or one generated `$pl` / `$ppl` object) and degrade back to fewer clones, with results identical to the single-clone run (rule book Section 14, `FLW-CLONE-01..32`). The mechanism is the host clone design of [`execution-engine.md`](execution-engine.md) and [`memory-safety.md`](memory-safety.md) Section 9, reused by name: the singleton `$vetra_host_ctrl` owns the one `$vmem` array; clones are `$tc_worker_clone` workers with `$got_shard_clone` mappings spawned asynchronously from `$clone_warm_pool` (no stop-the-world pause); the compiled program, IR, definitions and read-only `state` are shared read-only, everything a clone writes is copy-on-write from the singleton (`$state_cmp_got_dedup_delta_cow`); the scaling formula is `min(Pool_max, Pool_base * 2^ceil(log2(depth / theta)))`; the queue is a PB-FCFE queue; spawns pass the autonomous `$rate_limiter`; despawn follows `$clone_despawn_solo_wm` (`25 %`) over `$clone_despawn_cooldown_ms` (`500 ms`); faulty clones trigger lease revocation and sibling work stealing (`E8311`); under OS pressure the `$tc` giveaway drains to one clone; a catastrophic fault falls back to the deterministic synchronous single-clone path (Section 11.5). Clone spawn is `ASYNC`; the only gates are the registered minimal ones; user code never touches `__pipeline__`.

**Coordinator machine** (`flowchart_clone_coordinator_fsm`, one per job, Form E):
```vetra
$struct: $state_fcc_idle        { u64 job_id <- 0; u32 clones_live <- 0; }
$struct: $state_fcc_scaling_up  { u32 target_clones <- 0; u32 spawn_pending <- 0; u32 clones_refused <- 0; }
$struct: $state_fcc_running     { u32 clones_live <- 1; u32 queue_depth <- 0; u32 units_done <- 0; u32 units_total <- 0; }
$struct: $state_fcc_draining    { u32 clones_draining <- 0; u32 units_reassigned <- 0; u8 reason <- 0; }
$struct: $state_fcc_scaled_down { u32 clones_live <- 1; u64 merge_ns <- 0; bool degraded <- false; }

$stmac: ($name <- "flowchart_clone_coordinator_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_fcc_idle,
        $struct:$state_fcc_scaling_up,
        $struct:$state_fcc_running,
        $struct:$state_fcc_draining,
        $struct:$state_fcc_scaled_down
    ];
    $init: $struct:$state_fcc_idle;

    $transition: (from: $state_fcc_idle,        to: $state_fcc_scaling_up,  on: trigger_met);            # size, node count, depth, $tc telemetry (FLW-CLONE-18)
    $transition: (from: $state_fcc_idle,        to: $state_fcc_running,     on: single_clone_job);       # below every trigger: the ordinary path
    $transition: (from: $state_fcc_scaling_up,  to: $state_fcc_running,     on: clones_ready);
    $transition: (from: $state_fcc_scaling_up,  to: $state_fcc_running,     on: spawn_refused_degraded); # budget or rate limit: run with the clones at hand
    $transition: (from: $state_fcc_running,     to: $state_fcc_scaling_up,  on: surge_detected);         # dq_dt spike or ring_fill_pct >= 75 %
    $transition: (from: $state_fcc_running,     to: $state_fcc_draining,    on: load_below_solo_wm);     # $clone_despawn_solo_wm for $clone_despawn_cooldown_ms
    $transition: (from: $state_fcc_running,     to: $state_fcc_draining,    on: job_complete);
    $transition: (from: $state_fcc_running,     to: $state_fcc_draining,    on: os_pressure);            # $tc giveaway (FLW-CLONE-22)
    $transition: (from: $state_fcc_running,     to: $state_fcc_draining,    on: cancel_requested);
    $transition: (from: $state_fcc_running,     to: $state_fcc_draining,    on: catastrophic_fault);     # then the synchronous fallback (FLW-CLONE-23)
    $transition: (from: $state_fcc_running,     to: $state_fcc_draining,    on: idle_timeout);
    $transition: (from: $state_fcc_draining,    to: $state_fcc_scaled_down, on: all_clones_terminated);
    $transition: (from: $state_fcc_scaled_down, to: $state_fcc_idle,        on: result_merged);
    $transition: (from: $state_fcc_scaled_down, to: $state_fcc_scaling_up,  on: new_job_trigger);
}
```

**Clone machine** (`flowchart_clone_fsm`, one per clone, Form E):
```vetra
$struct: $state_fcl_spawned    { u64 clone_id <- 0; u64 spawn_ns <- 0; bool from_warm_pool <- false; }
$struct: $state_fcl_warming    { u64 clone_id <- 0; u64 pages_mapped <- 0; }          # $got_shard_clone mapping, COW image
$struct: $state_fcl_working    { u64 clone_id <- 0; u32 unit_index <- 0; u64 units_done <- 0; }
$struct: $state_fcl_draining   { u64 clone_id <- 0; bool at_safepoint <- false; u32 units_handed_off <- 0; }
$struct: $state_fcl_terminated { u64 clone_id <- 0; u8 cause <- 0; u64 vmem_released_bytes <- 0; }

$stmac: ($name <- "flowchart_clone_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_fcl_spawned,
        $struct:$state_fcl_warming,
        $struct:$state_fcl_working,
        $struct:$state_fcl_draining,
        $struct:$state_fcl_terminated
    ];
    $init: $struct:$state_fcl_spawned;

    $transition: (from: $state_fcl_spawned,  to: $state_fcl_warming,    on: worker_attached);
    $transition: (from: $state_fcl_spawned,  to: $state_fcl_terminated, on: spawn_cancelled);
    $transition: (from: $state_fcl_warming,  to: $state_fcl_working,    on: warm_done);
    $transition: (from: $state_fcl_warming,  to: $state_fcl_terminated, on: cancel_requested);
    $transition: (from: $state_fcl_working,  to: $state_fcl_draining,   on: drain_requested);      # scale-down protocol (FLW-CLONE-21)
    $transition: (from: $state_fcl_working,  to: $state_fcl_terminated, on: lease_revoked);        # fault: the coordinator re-queues the units (FLW-CLONE-23)
    $transition: (from: $state_fcl_draining, to: $state_fcl_terminated, on: handoff_done);         # safepoint reached, results handed to the coordinator, $vmem released
    $transition: (from: $state_fcl_draining, to: $state_fcl_terminated, on: lease_revoked);
}
```
The two machines are separate engine-level machines, never mixed with each other or with the per-flowchart `$stmac` of rule book Section 5.5 (`E4003`); every state is its own `$struct: $state_*` (`E4001`). A `working` clone stays in `working` between units (self-loop: no transition is needed).

**Protocol summary.** Spawn (`scaling_up`): the coordinator requests `target - live` clones through the `$rate_limiter`; each returns a `$handle` and becomes `warming` (COW image mapped) then `working`. Work: clones pull work units from the PB-FCFE queue (index ranges, FLW-CLONE-08), store results in coordinator-owned merge slots (one writer per slot), and send heartbeats. Merge: results are folded *in unit-index order*, so the output never depends on which clone ran what. Drain (`draining`): stop accepting units, finish or checkpoint at a safepoint, hand off results and state, release `$vmem` tiers and caches, terminate (FLW-CLONE-21). Fault: a lost clone's unfinished units are re-queued (idempotent by FLW-CLONE-10); a catastrophic fault freezes dispatch and re-runs the remaining job on one clone (Section 11.5). Parallel-unsafe regions (FLW-CLONE-16) are never given more than one clone.

**Partitioning in the engine.** Parse: the structural index is built per `1 MiB` chunk, the token stream is cut at statement and `$subgraph` boundaries (a `CODE_BLOCK` is atomic), chunks are parsed into partial graphs and merged by byte offset (edge ids and declaration order are renumbered exactly as a full parse, FLW-CLONE-13). Validate: per SCC / cluster for local passes, per SESE region of the program-structure tree for structural passes, global passes on the merged graph; diagnostics merged by `(line, col, rule)` (FLW-CLONE-14). Layout: per connected component, packed in order of smallest declaration index (FLW-CLONE-15). Compile and run: per code node / per input shard; `$ppl` data-parallel replicas run logical micro-batch shards with a fixed binary reduction tree, so loss and gradients are bit-exact for every clone count at a fixed `num_microbatches` and the `deterministic` kernel flag (FLW-CLONE-12).

**Policy, limits and DoS protection.** `ParallelPolicy` (`min_clones`, `max_clones`, `clone_theta`, `work_unit_items`, `parallel_min_bytes`, `parallel_min_nodes`, `clone_mem_bytes`, `tenant_max_clones`, `priority`, `strict`, `verify`) defaults: rule book FLW-CLONE-17 (PENDING R3-FLW-20). A clone is admitted only inside the tenant's `$vmem` quota and `task_namespace_id` clone cap; `clone_hard_cap = 256`; refused spawns degrade (lint) unless `strict` (`ERR_FPE_CLONE_BUDGET_EXCEEDED`). Observability: `CloneStats` and the hooks `OnCloneSpawn`, `OnCloneDrain`, `OnCloneFault` (observe-only, FLW-CLONE-29).

**Invariant.** For every clone count `1..N`, every spawn / drain / retry / fault schedule, results, order, error choice, diagnostics order, lowering text, IR, content hash and layout coordinates equal the single-clone run (FLW-CLONE-25); `verify_parallel` re-runs the job single-clone and compares (`ERR_FPE_CLONE_DIVERGENCE` on a difference).

```vetra
$test: "clone_count_does_not_change_validation" {
    $var: FlowchartGraph g <- synthetic_dag(200_000, 800_000, seed: 7);
    $var: ValidationReport one <- FlowchartParserEngine::validate_parallel(&g, ParallelPolicy{ min_clones: 1, max_clones: 1 }).unwrap();
    for ($var: u32 c in 2..17) {
        $var: ValidationReport many <- FlowchartParserEngine::validate_parallel(&g, ParallelPolicy{ min_clones: c, max_clones: c }).unwrap();
        assert_eq(many.diagnostics, one.diagnostics);
    }
}

$test: "unsafe_region_degrades_to_one_clone" {
    $var: Job j <- FlowchartParserEngine::run_parallel(&shared_mutable_state_object(), batch_of(10_000), ParallelPolicy{ min_clones: 8, max_clones: 8 });
    assert_eq(j.stats().clones_peak, 1u32);
    assert_eq(j.stats().degraded_reason, Some("writable object state"));
}

$bench: "parse_64mib_clones_1_vs_8"(iterations: 5, warmup: 1) {
    black_box(FlowchartParserEngine::parse_parallel(source_64mib(), DialectMode::NativeCollisionFree, ParallelPolicy{ min_clones: 8, max_clones: 8 }));
}
```

---

# 8. ARENA ALLOCATION, INCREMENTAL REPARSING, DIAGNOSTICS & WORKED TRACE

## 8.1 Arena Memory Model & Incremental Edit Reparsing (`FlowchartEditDelta`)
- All AST nodes, edges, token slices, and layout virtual nodes live inside a contiguous **`ArenaAllocator`** slab (`$std::memory`), zeroing per-node heap churn and allowing $O(1)$ bulk teardown after compilation or live re-render.
- When an IDE, hot-reload daemon, or live CLI modifies a single `$subgraph` or `$variant`, **`FlowchartParserEngine::reparse_incremental(delta)`** re-lexes only the affected byte range and updates downstream dominators/layout without reparsing untouched subgraphs (`< 0.4 ms` on 5,000-node graphs).

## 8.2 Diagnostic Error Codes (`$std::errors` Integration)

Diagnostic ids `FPE-E001`..`FPE-E030` are symbolic ordinal *names* (registry rule 8.9: never numeric codes). Each id maps to exactly one variant of the numeric error enum `FlowchartError` below (toolchain-engine band `E9200`–`E9299`, sub-band `E9270..E9289`); the four `$ppl` diagnostics keep their compile-time `E6002`..`E6005` registry codes (`DL` band) and are *not* duplicated in `FlowchartError`.

> **PENDING CONVENTION (R2-B3-03)**: the sub-band `E9270..E9289` is proposed for the registry post-pass (toolchain engines own `E9200`–`E9299`; the CLI document proposes `E9230..E9269`, so `E9270..E9289` is adjacent and unclaimed).

> **NOTE (overflow band, owner decision R3-REG-04)**: the classic band is full (20 of 20). New variants use the overflow mirror `E1-927000000..E1-927099999` of `E9270`; this document declares the first 40 codes (`overflow: "E1-927000000..E1-927000039"`), and the underlying type is `u64`. The four formerly PENDING variants (R3-FLW-02) are the first four members; the code-node and clone variants follow (rule book Sections 13 and 14).

```vetra
@error_band("E9270..E9289", overflow: "E1-927000000..E1-927000039")
$enum: FlowchartError : u64 {
    ERR_FPE_AMBIGUOUS_MERMAID_TOKEN = 9270,   # FPE-E001
    ERR_FPE_UNCLOSED_SHAPE = 9271,            # FPE-E002 (unclosed delimiter / malformed @{ })
    ERR_FPE_UNGUARDED_CYCLE = 9272,           # FPE-E003
    ERR_FPE_JUMP_SCOPE = 9273,                # FPE-E004
    ERR_FPE_FORK_BORROW_CONFLICT = 9274,      # FPE-E005
    ERR_FPE_PORT_MISMATCH = 9275,             # FPE-E006
    ERR_FPE_VARIANT_DIVERGENCE = 9276,        # FPE-E007
    ERR_FPE_DUP_NODE_ID = 9277,               # FPE-E012
    ERR_FPE_UNKNOWN_SHAPE = 9278,             # FPE-E002 (unknown shape name)
    ERR_FPE_UNREACHABLE_NODE = 9279,          # warning class
    ERR_FPE_NO_ENTRY = 9280,
    ERR_FPE_INPUT_TOO_LARGE = 9281,
    ERR_FPE_NESTING_TOO_DEEP = 9282,
    ERR_FPE_UNSAFE_URL = 9283,
    ERR_FPE_INVALID_UTF8 = 9284,
    ERR_FPE_DEADLOCK = 9285,                  # FPE-E013
    ERR_FPE_LAYOUT_FAILED = 9286,
    ERR_FPE_UNSUPPORTED_DIALECT_FEATURE = 9287,
    ERR_FPE_STALE_DELTA = 9288,
    ERR_FPE_RENDER_TARGET = 9289,
    # ---- overflow band E1-927000000.. (the classic band is full; registry rule R3-REG-04) ----
    ERR_FPE_BAD_ANNOTATION = E1-927000000,            # FPE-E014 (resolves R3-FLW-02)
    ERR_FPE_DECISION_NOT_EXHAUSTIVE = E1-927000001,   # FPE-E015
    ERR_FPE_FORK_JOIN_MISMATCH = E1-927000002,        # FPE-E016
    ERR_FPE_REGION_MIX = E1-927000003,                # FPE-E017
    ERR_FPE_CODE_FENCE_UNCLOSED = E1-927000004,       # FPE-E018 unclosed or premature code fence
    ERR_FPE_CODE_SYNTAX = E1-927000005,               # FPE-E019 malformed code-node form or embedded parse error
    ERR_FPE_CODE_UNBOUND_INPUT = E1-927000006,        # FPE-E020
    ERR_FPE_CODE_AMBIGUOUS_BINDING = E1-927000007,    # FPE-E021
    ERR_FPE_CODE_KIND_CONFLICT = E1-927000008,        # FPE-E022
    ERR_FPE_CODE_FORBIDDEN_CONSTRUCT = E1-927000009,  # FPE-E023
    ERR_FPE_CODE_EXPORT_CONFLICT = E1-927000010,      # FPE-E024
    ERR_FPE_CODE_CALL_ARITY = E1-927000011,           # FPE-E025
    ERR_FPE_CODE_DEF_CONFLICT = E1-927000012,         # FPE-E026
    ERR_FPE_CODE_STATE_SCOPE = E1-927000013,          # FPE-E027
    ERR_FPE_CLONE_BUDGET_EXCEEDED = E1-927000014,     # FPE-E028 (strict policy only)
    ERR_FPE_CLONE_NOT_PARALLEL_SAFE = E1-927000015,   # FPE-E029 (strict policy only)
    ERR_FPE_CLONE_DIVERGENCE = E1-927000016           # FPE-E030 (engine bug detector of verify_parallel)
}
```

| Diagnostic Code | Raised Exception (`$std::errors`) / Variant | Trigger Condition & Recovery Hint |
| :--- | :--- | :--- |
| **`FPE-E001`** | `FlowchartParseError` / `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` | Ambiguous `-->`/`---`/`&` used outside `$mermaid` block -> suggests `->>` / `++>>` |
| **`FPE-E002`** | `FlowchartParseError` / `ERR_FPE_UNCLOSED_SHAPE`, `ERR_FPE_UNKNOWN_SHAPE` | Unclosed Mermaid shape delimiter or malformed `@{ shape: ... }` attribute |
| **`FPE-E003`** | `UnguardedCycleError` / `ERR_FPE_UNGUARDED_CYCLE` | Tarjan SCC detected cycle lacking `$for`/`$while` header or `$max_iters` cap |
| **`FPE-E004`** | `JumpBorrowViolation` / `ERR_FPE_JUMP_SCOPE` | `$jump(@label)` bypasses variable initialization or exits incompatible lock |
| **`FPE-E005`** | `BorrowConflictAcrossForkError` / `ERR_FPE_FORK_BORROW_CONFLICT` | Overlapping `$mut_ref` captured by concurrent `++>>` branches |
| **`FPE-E006`** | `PortMismatchError` / `ERR_FPE_PORT_MISMATCH` | Upstream node output type incompatible with downstream input port |
| **`FPE-E007`** | `VariantTypeDivergence` / `ERR_FPE_VARIANT_DIVERGENCE` | Two `$variant` blocks inside one `$switch_group` emit mismatched exit types |
| **`FPE-E008`** | `PplStaticViolationError` (`E6002`, `ERR_PPL_NON_STATIC_CONTAINER`) | Non-parametric container mutated inside `$ppl` / `$parampipeline`; mark `$static` or move mutable training state into `$param`/`$pbuf`/`$preg` |
| **`FPE-E009`** | `GradientPathCutError` (`E6003`, `ERR_PPL_GRADIENT_PATH_CUT`) | Backward VJP graph severed inside `$ppl` due to detached node or un-tracked container |
| **`FPE-E010`** | `PplMlDlCollisionError` (`E6004`, `ERR_PPL_ML_DL_LANE_COLLISION`) | Overlapping `ml::*` and `dl::*` expert slot, `$std::ml::Pipeline` step name, `$pdict` key, or `$pl`/`$ppl` scheduler inside `$ppl` |
| **`FPE-E011`** | `UnfrozenMlInPplError` (`E6005`, `ERR_PPL_UNFROZEN_ML_ESTIMATOR`) | Unfitted (`$state_ml_unfitted`) or unfrozen mutable `$std::ml` estimator entered a `$ppl` stage without `FrozenEstimator` / `$ml_lane` freeze |
| **`FPE-E012`** | `FlowchartParseError` / `ERR_FPE_DUP_NODE_ID` | Same node id declared with different label/shape |
| **`FPE-E013`** | `FlowDeadlockError` / `ERR_FPE_DEADLOCK` | `>>++` join reachable only through an unbounded back edge (potential livelock) |

| **`FPE-E014`** | `FlowchartParseError` / `ERR_FPE_BAD_ANNOTATION` | Unknown `@name(args)` annotation, wrong argument, tier override that does not fit |
| **`FPE-E015`** | `FlowchartParseError` / `ERR_FPE_DECISION_NOT_EXHAUSTIVE` | Decision without `else` or without an exhaustiveness proof; unlabelled arm |
| **`FPE-E016`** | `ForkJoinMismatchError` / `ERR_FPE_FORK_JOIN_MISMATCH` | Fork without matching join, arity or quorum outside the arity |
| **`FPE-E017`** | `RegionMixError` / `ERR_FPE_REGION_MIX` | `pl` and `ppl` nodes interleaved illegally; `$ppl` code node in a `pl` region without embedding |
| **`FPE-E018`** | `CodeFenceError` / `ERR_FPE_CODE_FENCE_UNCLOSED` | Unclosed or premature backtick fence of a code node |
| **`FPE-E019`** | `CodeSyntaxError` / `ERR_FPE_CODE_SYNTAX` | Malformed code-node form, or an embedded parse error (with the `embedded` position) |
| **`FPE-E020`** | `CodeBindingError` / `ERR_FPE_CODE_UNBOUND_INPUT` | Input of a code node bound by no label, name, position, scope or default |
| **`FPE-E021`** | `CodeBindingError` / `ERR_FPE_CODE_AMBIGUOUS_BINDING` | Two producers qualify in one binding mode, or the payload is larger than the inputs |
| **`FPE-E022`** | `CodeKindError` / `ERR_FPE_CODE_KIND_CONFLICT` | Mixed or inadmissible content for the kind; no callable entry |
| **`FPE-E023`** | `CodeForbiddenError` / `ERR_FPE_CODE_FORBIDDEN_CONSTRUCT` | Blocking synchronisation or other forbidden construct in a block |
| **`FPE-E024`** | `CodeExportError` / `ERR_FPE_CODE_EXPORT_CONFLICT` | `$export` of an undefined or duplicate name, collision with object scope |
| **`FPE-E025`** | `CodeCallError` / `ERR_FPE_CODE_CALL_ARITY` | Direct or flow call whose arguments do not fit the callable entry |
| **`FPE-E026`** | `CodeDefinitionError` / `ERR_FPE_CODE_DEF_CONFLICT` | Duplicate or cyclic definition; executable edge on a definition node |
| **`FPE-E027`** | `CodeStateError` / `ERR_FPE_CODE_STATE_SCOPE` | Illegal `state` lifetime (`life: run` on a parametric container, instantiation order) |
| **`FPE-E028`** | `CloneBudgetError` / `ERR_FPE_CLONE_BUDGET_EXCEEDED` | Spawn refused by tenant, memory or rate budget under the `strict` policy |
| **`FPE-E029`** | `CloneSafetyError` / `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` | Parallelism demanded on a parallel-unsafe region under `strict` |
| **`FPE-E030`** | `CloneDivergenceError` / `ERR_FPE_CLONE_DIVERGENCE` | `verify_parallel` found a result that differs from the single-clone run (engine bug) |

Severity per variant: `ERR_FPE_UNREACHABLE_NODE` and `ERR_FPE_NO_ENTRY` (no-exit case) are warnings; all others are errors. Diagnostics carry `{code, symbolic, line, col, len, message, hint, related_spans}` and render in `--json`/`--sarif` as `[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE`.

## 8.3 End-to-End Parser Trace Example
```vetra
# Trace of parsing & lowering a simple decision flow + visual terminal display
$var: str src <- """
    $flow_simple: "login_check"(FlowDirection::LeftRight) {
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

## 8.4 Incremental Reparse Algorithm

`FlowchartParserEngine::reparse_incremental(delta)` accepts a `FlowchartEditDelta { byte_start, old_len, new_text }` (multiple deltas are applied as one batch, sorted and non-overlapping):
1. **Damage region**: expand `[byte_start, byte_start + old_len)` to the enclosing statement boundaries using the line index (`;`, newline, or the enclosing `{ ... }` of the nearest `$subgraph`/`$variant`/island), then widen by one token on each side so multi-character operators re-lex correctly.
2. **Re-lex**: only the damage region is re-indexed by the SIMD prescan (the 64-byte structural masks of untouched blocks are shifted by the delta length, not recomputed) and re-tokenized; the lexer mode stack is restored from the snapshot stored at the region start.
3. **Subtree reuse**: AST nodes outside the region are reused if their span hash (`xxh3` of normalized token kinds + literal text) is unchanged; reused nodes are re-parented, never copied; spans after the edit are adjusted by arithmetic offset, not re-parsed.
4. **Local re-verification**: Tarjan SCC and dominators are updated only for SCCs and scopes that contain a changed node or edge (dirty-bit propagation to the condensation DAG); borrow analysis re-runs on affected `++>>` forks only.
5. **Layout reuse**: ranks and orders of untouched layers are kept as the starting point of crossing minimization (warm start), so interactive edits move few nodes.
6. **Fallback**: if the damaged region would exceed `25%` of the document or the edit changes the dialect header (frontmatter, `%%{init}%%`, first line), a full parse runs. `ERR_FPE_STALE_DELTA` is returned when `delta` refers to a document version older than the engine's current version (callers must rebase on the latest text).

7. **Code blocks** (rule book FLW-CODE-72): a `{{``` ... ```}}` block is atomic; the damage region is the whole node text; only that node is re-segmented, re-classified and re-bound, dependants are re-checked only when the node's *signature* changed, and a fence edit that changes the number of backtick runs `>= 3` is structural (damage to the end of the unit).

Cost: `O(damage + affected_SCC_size + affected_layers)`; target `< 0.4 ms` for a single-node edit on a 5,000-node graph (arena reuse, no allocation on the hot path). Correctness invariant (checked by `$test` fuzz): for every edit sequence, `reparse_incremental(edits)` yields a graph structurally equal to `parse(text_after_edits)` including diagnostics and spans.

## 8.5 Public API Surface

| Symbol | Signature | Exec | Complexity | Errors |
| :--- | :--- | :-: | :-: | :--- |
| `FlowchartParserEngine::parse` | `$fn:"parse"(str src, DialectMode mode, ParseOptions opt <- ParseOptions::default()) -> Result[FlowchartGraph, FlowchartError]` | COMPUTE (pure; `<= 1 MiB` input) | `O(n)` | all `ERR_FPE_*` parse class |
| `parse_async` | `$async $fn:"parse_async"(str src, DialectMode mode, ParseOptions opt) -> Result[$handle[FlowchartGraph], FlowchartError]` | ASYNC (chunks the SIMD prescan over the `$tc` worker pool above `1 MiB`) | `O(n / workers)` | same |
| `parse_stream` | `$async $fn:"parse_stream"($mut_ref ByteStream s, DialectMode mode) -> Result[$handle[FlowchartGraph], FlowchartError]` | ASYNC; bounded memory | `O(n)` | `ERR_FPE_INPUT_TOO_LARGE` only when node cap hit |
| `reparse_incremental` | `$fn:"reparse_incremental"($mut_ref FlowchartGraph g, $ref FlowchartEditDelta d) -> Result[$void, FlowchartError]` | COMPUTE | `O(damage)` | `ERR_FPE_STALE_DELTA` |
| `verify` | `$fn:"verify"($ref FlowchartGraph g, VerifyOptions o) -> Result[VerifiedGraph, FlowchartError]` | COMPUTE | `O(V + E)` + borrow analysis `O(F x B)` | `ERR_FPE_UNGUARDED_CYCLE`, `ERR_FPE_JUMP_SCOPE`, `ERR_FPE_FORK_BORROW_CONFLICT`, `ERR_FPE_PORT_MISMATCH`, `ERR_FPE_VARIANT_DIVERGENCE` |
| `lower_pl` | `$fn:"lower_pl"($own VerifiedGraph g, PlOptions o) -> Result[$pl, FlowchartError]` | COMPUTE | `O(V + E)` | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` |
| `lower_ppl` | `$fn:"lower_ppl"($own VerifiedGraph g) -> Result[$ppl, FlowchartError]` | COMPUTE | `O(V + E)` | `E6002`..`E6005` family |
| `parse_segment` | `$fn:"parse_segment"($ref CodeBlock b) -> Result[$list[CodeItem], FlowchartError]` | COMPUTE | `O(block)` | `ERR_FPE_CODE_SYNTAX` |
| `classify_code` | `$fn:"classify_code"($mut_ref FlowchartGraph g) -> Result[$void, FlowchartError]` | COMPUTE | `O(code bytes)` | `ERR_FPE_CODE_KIND_CONFLICT`, `ERR_FPE_CODE_DEF_CONFLICT` |
| `bind_ports` | `$fn:"bind_ports"($mut_ref FlowchartGraph g) -> Result[BindingTable, FlowchartError]` | COMPUTE | `O(V + E + ports)` | `ERR_FPE_CODE_UNBOUND_INPUT`, `ERR_FPE_CODE_AMBIGUOUS_BINDING`, `ERR_FPE_PORT_MISMATCH` |
| `to_pl` | `$fn:"to_pl"($own VerifiedGraph g, PlOptions o) -> Result[PipelineObject, FlowchartError]` | COMPUTE (`ASYNC` twin above `10^4` nodes) | `O(V + E)` | `ERR_FPE_REGION_MIX`, `E6002`.. |
| `to_ppl` | `$fn:"to_ppl"($own VerifiedGraph g) -> Result[PipelineObject, FlowchartError]` | COMPUTE | `O(V + E)` | `E6001`..`E6005`, `ERR_FPE_REGION_MIX` |
| `compile_object` | `$fn:"compile_object"($own VerifiedGraph g, CompileOptions o) -> Result[PipelineObject, FlowchartError]` | COMPUTE (`compile_object_async` above `10^4` nodes) | `O(V + E + code bytes)` | all of the above |
| `parse_parallel`, `validate_parallel`, `layout_parallel`, `run_parallel` | `$async $fn:"parse_parallel"(str src, DialectMode m, ParallelPolicy p) -> $handle[Result[FlowchartGraph, FlowchartError]]` (and the three twins) | ASYNC (clones spawn through `$vetra_host_ctrl`, Section 7A) | `O(n / clones)` plus merge | `ERR_FPE_CLONE_BUDGET_EXCEEDED`, `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` (`strict`), `ERR_FPE_CLONE_DIVERGENCE` |
| `layout_async` | `$async $fn:"layout_async"($ref FlowchartGraph g, LayoutOptions o) -> $handle[LaidOutGraph]` | ASYNC | see 6.4.2 | `ERR_FPE_LAYOUT_FAILED` |
| `to_*` writers | `to_mermaid`, `to_dot`, `to_svg`, `to_json`, `to_ansi_box`, `to_ansi_ascii` | COMPUTE | `O(V + E)` | `ERR_FPE_RENDER_TARGET` |
| `register_flowchart_parser_pass_hook` | see Section 10 | COMPUTE (registration is an atomic pointer swap) | `O(1)` | none |

`FlowchartGraph` is immutable and `Send + Sync`; every returned diagnostic list is sorted by `(line, col)`. Thread-safety, ownership and allocation: all graph memory lives in the graph's `ArenaAllocator` in `$vmem.$tier2_dram` (the hot token index and bitmask scratch use `$tier0_cache`); dropping the graph frees the arena in `O(1)`. The engine never blocks; the only gate it touches is the `__pipeline__` slot commit when `lower_pl` hands a verified pipeline to the scheduler (Section 11).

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

> **NOTE (two `$pl` spellings, rule book R3-FLW-06)**: the compact header and `$stage: Name ($routine: ...) -> T;` form above is equivalent to the canonical `$pl: ($name <- ...; $threading <- SIME; $pipelining <- serial; $issue_width <- N) { $tc: "flowchart_compiler_tc"; $stage: "SimdPrescanStage" <- $pico_routine:"..."() |> $latch[...]; ... }` of [`std-routines-library.md`](../std/core/std-routines-library.md) Section 6 (`$mode` = `$pipelining`, `$topology` = `$threading`). Flowchart lowering emits the canonical form (rule book FLW-PL-09).

Stage-to-routine mapping rationale: the SIMD prescan is a branch-free loop over 64-byte blocks, so it runs as a `$pico_routine` (no stack, no allocation, `$tier0_cache` bitmask scratch); the lexer reads the bitmask and emits tokens as a `$nano_routine`; SCC verification touches the whole graph and uses a `$micro_routine` (256 B frame + explicit work stack in the arena); layout/rendering allocates and may take milliseconds, so it is a full `$routine`. With `$topology: $SIME` many diagrams (a documentation set, a notebook of cells) flow through the same pipeline: one item per diagram, stages overlap across items, results arrive in input order through the `$rob`. The pipeline's `$tc` (`flowchart_compiler_tc`) gives interactive edits `$p0` and batch builds `$p2`, so an IDE keystroke is never queued behind a corpus rebuild.

## 9.1 Stage Contract Table

| Stage | Input -> output | Routine | Execution class | Complexity | Failure (`FlowchartError`, `E9270..E9289`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `SimdPrescanStage` | UTF-8 bytes -> `u64` structural bitmask per 64-byte block (quotes, brackets, `@`, arrows) | `$pico_routine` | COMPUTE | `O(N)`, ~1 byte/cycle/lane group | `ERR_FPE_INVALID_UTF8`, `ERR_FPE_INPUT_TOO_LARGE` |
| `DialectLexStage` | bitmask + bytes -> `FlowchartGraph` (nodes, edges, subgraphs) | `$nano_routine` | COMPUTE | `O(N)` with `k`-token lookahead | `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN`, `ERR_FPE_UNCLOSED_SHAPE`, `ERR_FPE_UNKNOWN_SHAPE`, `ERR_FPE_DUP_NODE_ID` |
| `TarjanSccVerifyStage` | graph -> `bool` (+ SCC table, dominator tree) | `$micro_routine` | COMPUTE | `O(V + E)` Tarjan; `O(E * alpha(V))` Lengauer-Tarjan | `ERR_FPE_UNGUARDED_CYCLE`, `ERR_FPE_JUMP_SCOPE`, `ERR_FPE_NO_ENTRY`, `ERR_FPE_DEADLOCK` |
| `SugiyamaRenderStage` | graph -> `str` (SVG / DOT / ANSI) | `$routine` | ASYNC above the `parse_async` size threshold, else COMPUTE | cycle removal + layering + crossing reduction (barycenter sweeps) + coordinate assignment, roughly `O(V * E)` | `ERR_FPE_LAYOUT_FAILED`, `ERR_FPE_UNSAFE_URL` |

Pipelining uses one `$latch` per boundary; with `$topology: $SIME` a diagram corpus occupies up to `$issue_width` stages at once. No stage is a SYNC-GATE: the only gate in the engine is the single CAS commit of the `$rob` retire pointer (`__pipeline__` slot-commit class), which orders results by input index.

```vetra
$test: "pipeline_returns_results_in_input_order" {
    $var: $list[str] docs <- [
        "$flow_simple: \"a\"(FlowDirection::LeftRight) { @S ->> @T; }",
        "$flow_simple: \"b\"(FlowDirection::TopDown) { @X ->> @Y; @Y ->> @X; }",    # unguarded cycle (the corpus pipeline verifies with execution strength)
        "$flow_simple: \"c\"(FlowDirection::LeftRight) { @P ->> @Q; }"
    ];
    $var: $list[Result[FlowchartGraph, FlowchartError]] rs <- ($await FlowchartEnginePipeline::run_batch(docs));
    assert_eq(rs.len(), 3usize);
    assert(rs[0].is_ok());
    assert_eq(rs[1].err().unwrap(), FlowchartError::ERR_FPE_UNGUARDED_CYCLE);
    assert(rs[2].is_ok());                                    # one failure never reorders or aborts its neighbours
}
```

> **PENDING CONVENTION (R2-AFIX-04)**: `FlowchartEnginePipeline::run_batch` (corpus entry point of the `$pl` above) is a proposed name; today a corpus is fed item by item through `parse_async`.

## 9.2 Upstream Parity

| Upstream | Pipeline shape | Vetra counterpart |
| :--- | :--- | :--- |
| Mermaid (v11) | Langium/Jison-generated parser -> `FlowDB` -> layout adapters (dagre, ELK) -> SVG via D3; no executable semantics | Stages 1-2 for the `MermaidStrict` dialect; layout via Section 6.3; execution only for native dialects |
| Graphviz `dot` | parse -> rank (network simplex) -> order (mincross) -> position (network simplex on aux graph) -> splines -> render | `SugiyamaRenderStage` implements the same four phases; `to_dot()` exports for round-tripping |
| BPMN 2.0 (OMG) | XML interchange (`bpmn:process`), token-flow semantics, gateways (XOR/AND/OR), no layout normative (BPMNDI optional) | `-?[guard]->>` = XOR gateway, `++>>`/`>>++` = AND split/join; the engine's *text parsers* accept no BPMN XML (N-A); the library `FlowchartInterop` imports/exports BPMN without the lexer (rule book Section 11) |
| PlantUML activity / D2 / draw.io (mxGraph) | text/XML to layout engine (Graphviz, ELK, TALA, dagre) | not provided; `to_dot()`/`to_svg()` are the bridge formats |
| LLVM `opt -dot-cfg` / `-view-cfg` | CFG emission after verification | `--dump-pipeline-graph` (Section 10) |


---

# 10. FLOWCHART HOOK COMPILATION, ZERO-OVERHEAD DISPATCH & PARSER-PASS HOOKS (`$std::hooks`)

The Flowchart Parser Engine integrates natively with [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks`) and [`std-flowchart-library.md`](../std/core/std-flowchart-library.md) (`$std::flowchart::hooks`) at both compile time and runtime:

1. **Compile-Time Parser & Verifier Pass Hooks (`FlowchartParserPassHookPoint`)**:
   - Exposes `OnSimdPrescan`, `OnDialectLex`, `OnAstBuild`, `OnTarjanScc`, `OnDominatorUnwind`, `OnBorrowForkJoin`, `OnPipelineLower`, and `OnSugiyamaLayout` via `RemovableHandle` so linters, IDE visualizers, and miscompilation bisectors can inspect `FlowchartGraph` IR at any compilation stage.
2. **Zero-Overhead Runtime Lowering (`FlowchartCompilerBridge`)**:
   - Every `@node`, `->>` edge, `-?[guard]->>` branch, `<<-` cycle, `$switch_group` RCU swap, `++>>` fork, `>>++` join, and `$ppl` VJP stage lowers with a branch-predicted `fastpath_bypass` guard—incurring zero runtime overhead when `active_count == 0` while supporting live dynamic attach/detach via `RemovableHandle` and `HookGuard`.

```vetra
$struct: FlowchartParserPassHookPoint { str pass_name; } # "OnSimdPrescan" | "OnDialectLex" | "OnAstBuild" | "OnTarjanScc" | "OnDominatorUnwind" | "OnBorrowForkJoin" | "OnPipelineLower" | "OnSugiyamaLayout"

$fn:"register_flowchart_parser_pass_hook"(FlowchartParserPassHookPoint point, Fn[void(&HookContext, &FlowchartGraph)] hook) -> RemovableHandle;
```

Hook points and what each hook may observe or mutate (hooks run on the pass's own routine; a hook that panics is isolated and detached, the compilation continues):

| Hook point | Runs after | Receives | May mutate | Typical user |
| :--- | :--- | :--- | :--- | :--- |
| `OnSimdPrescan` | Stage 1-2 prescan | dialect, bitmask statistics, byte counts | nothing | profilers |
| `OnDialectLex` | lexing | token stream (read-only) | nothing | syntax highlighters, IDE semantic tokens |
| `OnAstBuild` | AST + recovery | `FlowchartGraph` (pre-binding) | node labels/styles only (never structure) | linters, formatters |
| `OnTarjanScc` | Stage 5a | SCC condensation DAG | nothing | cycle visualisers |
| `OnDominatorUnwind` | Stage 5b | idom tree, planned trampolines | nothing | `$jump` auditors |
| `OnBorrowForkJoin` | Stage 5c | fork/join borrow sets | nothing | race detectors |
| `OnPipelineLower` | Stage 6A/6C | `FlowchartIR` | may add `$stage` instrumentation wrappers | tracing/metrics injectors |
| `OnSugiyamaLayout` | Stage 6B | ranks, orders, coordinates | may pin node positions (`fixed_pos`) | manual layout tweaks |

Dispatch cost: with zero registered hooks each point is a single predicted-not-taken branch on `active_count` (`< 1 ns`); with hooks, registration is an atomic pointer swap on a copy-on-write hook array (readers never lock). Registration and removal are `COMPUTE`; hook execution is `COMPUTE` on the pass routine, so a slow hook delays only its own compilation.




---

# 11. HYPER-ASYNC GRAPH EXECUTION, MINIMAL SYNC GATES, RING-0 `__pipeline__` & RECOVERY FALLBACK

The Vetra Flowchart Parser & Execution Engine evaluates visual flowchart graphs, decision diamonds, and concurrency forks using a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (the atomic Ring-0 `__pipeline__` slot commit that admits a verified graph, and the catastrophic-deadlock freeze before topological recovery; Tarjan SCC / dominator / borrow verification is pure `COMPUTE` that *precedes* admission and is not a gate), while **everything else**—node evaluation, `++>>` / `>>++` parallel forks, `$spec_predict` branch pre-arming, and Sugiyama visual layout solving—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 11.1 Non-Blocking Asynchronous Flowchart Node Execution
- **Non-Blocking Node Dispatches**: Every flowchart node (`@node`), decision diamond (`-?[guard]->>`), and sub-flow invocation dispatches asynchronously into fiber worker pools without thread sleep stalls.
- **Immediate Edge Continuation Handles**: Graph transitions return asynchronous edge promises immediately, allowing concurrent graph branches (`++>>` fork) to execute in lock-free parallelism.

## 11.2 Ring-0 `__pipeline__` Flowchart Waitlist Coordination
- Under massive graph fan-out surges, pending sub-flow branches that exceed available compute slots are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` operates within the Ring-0 supervisor boundary, strictly separated from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor join nodes (`>>++`) resolve dependencies.

## 11.3 Asynchronous Multi-Step Lookahead Branch Staging (`$spec_predict`)
- Anticipates downstream graph transitions $K$ steps in advance:
  - **Sub-Graph Context Pre-Arming**: Pre-allocates execution frames and registers for anticipated decision diamond targets.
  - **Memory Pre-Staging in Free `$vmem`**: Stages input payloads for downstream nodes into verified-free physical RAM slabs.
  - **Zero-Loss Near-Miss Locality Retention**: If a decision diamond evaluates to `false` instead of `true`, the pre-staged memory payloads and pre-allocated frames are immediately repurposed for the alternate branch path with zero re-allocation penalty.

## 11.4 Autonomous Flowchart Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter monitors active graph fork depths and worker pool queues.
- Meters recursive or high-fanout graph evaluations dynamically using non-blocking token buckets, preventing fork explosion.

## 11.5 Catastrophic Deadlock Interception & Synchronous Topological Fallback
- If a circular cycle deadlock, orphan join condition, or unhandled graph trap occurs:
  1. The Flowchart Engine intercepts the deadlock before thread starvation.
  2. Degrades graph traversal to a **deterministic synchronous topological fallback mode**: pauses async edge dispatch, constructs a synchronous topological sort of remaining active nodes, and evaluates the graph in single-step lock-step.
  3. Safely drains stuck join buffers, logs cycle diagnostic traces, and resumes normal asynchronous graph processing.

## 11.6 Formal Asynchronous Flowchart State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Flowchart State Machine Phase (E4001 compliance)
$struct: $state_aflow_idle {
    u64 timestamp <- 0;
}

$struct: $state_aflow_waitlisted {
    u32 node_id <- 0;
    u8 priority_tier <- 0;
    u32 waitlist_depth <- 0;
}

$struct: $state_aflow_lookahead_prearmed {
    u32 node_id <- 0;
    u32 downstream_branch_target <- 0;
}

$struct: $state_aflow_rate_throttled {
    u32 active_fork_depth <- 0;
    u32 tokens_remaining <- 0;
}

$struct: $state_aflow_async_evaluating {
    u32 node_id <- 0;
    u32 fiber_id <- 0;
}

$struct: $state_aflow_near_miss_reused {
    u32 node_id <- 0;
    u64 reused_payload_bytes <- 0;
}

$struct: $state_aflow_catastrophic_deadlock_fault {
    u32 graph_id <- 0;
    u64 deadlocked_node_mask <- 0;
}

$struct: $state_aflow_sync_topological_fallback {
    u32 sorted_nodes_count <- 0;
    bool lock_step_active <- false;
}

$stmac: ($name <- "AsyncFlowchartExecutionFSM"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_aflow_idle,
        $struct:$state_aflow_waitlisted,
        $struct:$state_aflow_lookahead_prearmed,
        $struct:$state_aflow_rate_throttled,
        $struct:$state_aflow_async_evaluating,
        $struct:$state_aflow_near_miss_reused,
        $struct:$state_aflow_catastrophic_deadlock_fault,
        $struct:$state_aflow_sync_topological_fallback
    ];
    $init: $struct:$state_aflow_idle;

    $transition: (from: $state_aflow_idle, to: $state_aflow_waitlisted, on: graph_fork_surge);
    $transition: (from: $state_aflow_waitlisted, to: $state_aflow_lookahead_prearmed, on: lookahead_prearm);
    $transition: (from: $state_aflow_lookahead_prearmed, to: $state_aflow_rate_throttled, on: fork_depth_saturated);
    $transition: (from: $state_aflow_lookahead_prearmed, to: $state_aflow_async_evaluating, on: tokens_available);
    $transition: (from: $state_aflow_rate_throttled, to: $state_aflow_async_evaluating, on: backpressure_cleared);
    $transition: (from: $state_aflow_async_evaluating, to: $state_aflow_near_miss_reused, on: decision_diamond_alternate);
    $transition: (from: $state_aflow_near_miss_reused, to: $state_aflow_async_evaluating, on: adjacent_node_reused);
    $transition: (from: $state_aflow_async_evaluating, to: $state_aflow_catastrophic_deadlock_fault, on: cycle_deadlock_trapped);
    $transition: (from: $state_aflow_catastrophic_deadlock_fault, to: $state_aflow_sync_topological_fallback, on: engage_sync_topological_recovery);
    $transition: (from: $state_aflow_sync_topological_fallback, to: $state_aflow_idle, on: graph_recovered_clean);
}
```

## 11.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Pre-dispatch verification (Tarjan SCC, dominators, borrow disjointness)** | **COMPUTE (not a gate)** | Pure `O(V + E)` analysis that validates acyclic invariants, disjoint borrow ownership across `++>>`/`>>++` forks, and RAII `$defer` unwind paths; it must complete before admission but never blocks other routines. |
| **Ring-0 `__pipeline__` Slot Commit (graph admission) & Deadlock Freeze** | **SYNC-GATE (atomic `__pipeline__` slot commit)** | Commits PB-FCFE join waitlist slots (`cmpxchg16b`/`ldaxp`) and freezes async edge dispatch on `cycle_deadlock_trapped` for lock-step topological recovery. |
| **Node Evaluation, Forks & Sugiyama Layout** | **ASYNC (`$handle[T]`)** | `@node` execution, decision diamond guards, `++>>` parallel forks, and Sugiyama visual layout rendering run non-blockingly via `$handle[T]` edge promises. |
| **Join Completion & Branch Pre-Arming** | **ASYNC (`$intr`, `$intr_cycle`)** | Forked branch completions fire `$intr` join-barrier wakeups; `$intr_cycle` drives `$spec_predict` downstream context pre-arming and `$rate_limiter` depth metering. |

```vetra
# Hyper-Async Flowchart Engine with Minimal Graph-Validation Sync Gate
$intr:"on_fork_branch_done"(uint32 join_node_id, uint32 branch_mask) -> $void {
    flow_runtime().notify_join_barrier(join_node_id, branch_mask);
}

$intr_cycle:"flow_fork_rate_tick"(uint64 tick_ns) -> $void {
    flow_runtime().replenish_fork_tokens(tick_ns);
}

$async $fn:"compile_and_run_flow"(FlowchartIR graph) -> Result[$handle[FlowResult], FlowError] {
    # Pure COMPUTE pre-dispatch verification (Tarjan SCCs, dominators, borrow disjointness)
    VerifiedGraph verified = graph.verify_cfg_and_borrows()?;
    # ASYNC admission (the only gate is the atomic __pipeline__ slot commit inside execute_async)
    $handle[FlowResult] run_fut <- verified.execute_async();
    $ret Ok(run_fut);
}
```

**Failure & Stability Invariants**:
1. No flowchart with an unverified cycle or conflicting `++>>` mutable borrow can enter async execution because `verify_cfg_and_borrows` must succeed before `execute_async` can admit the graph.
2. On runtime deadlock (`$state_aflow_catastrophic_deadlock_fault`), the Ring-0 `__pipeline__` freeze gate pauses edge scheduling before deterministic topological fallback drains stuck join buffers.


---

# 12. REFERENCE SUPPLEMENT: PARSER API CONTRACTS, ERROR RECOVERY GUARANTEES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 12.1 Cross-Language Parity Matrix

| Capability | C | C++ | Python | Rust | Java | JS / other | Vetra flowchart engine |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Parser generator | `yacc`/`bison`, `re2c` | Boost.Spirit, ANTLR4 C++ | `lark`, `pyparsing` | `nom`, `pest`, `lalrpop`, `winnow` | ANTLR, JavaCC | `jison` (Mermaid), Lezer, PEG.js | SIMD structural indexer + hand-tuned recursive descent |
| Diagram text | Graphviz DOT (`libcgraph`) | same | `graphviz`, `mermaid-py` | `petgraph` + dot | JGraphT | Mermaid, PlantUML, D2 | `.mmd`, `$mermaid {}`, `$flow_simple {}`, `$flowchart {}` |
| Graph algorithms | custom | Boost.Graph (`strong_components`) | `networkx` (`strongly_connected_components`, `immediate_dominators`) | `petgraph` (`tarjan_scc`, `dominators::simple_fast`) | JGraphT | `graphlib` | Tarjan SCC, Lengauer-Tarjan dominators (Section 5 of this doc) |
| Layout | `dot` / `libgvc` | same | `networkx.layout`, `grandalf` | `layout-rs`, `rust-sugiyama` | JGraphX, ELK-Java | dagre, elkjs, d3-dag | Sugiyama / Dagre / ELK algorithms (Section 6) |
| Error recovery | bison `error` token | custom | exceptions | `Result` + recovery | ANTLR strategies | tree-sitter ERROR nodes | panic-mode recovery, IDE-safe |
| Incremental reparse | none | tree-sitter | tree-sitter | tree-sitter | none | tree-sitter, Lezer | subtree reuse keyed by line range and span hash (Section 8.4) |
| CFG verification | LLVM `Dominators`, `LoopInfo` | LLVM / MLIR | `ast`/`dis` modules (no verifier) | rustc MIR borrowck, dominators | ASM `Analyzer` | n/a | Tarjan SCC + dominators + borrow unwind on the diagram itself |
| Executable diagrams | none | none | none | none | BPMN engines (Camunda) | n8n, Node-RED, Airflow DAG | verified `$pl` / `$ppl` lowering |
| Code inside diagram nodes | none | none | none | none | BPMN script tasks | n8n Code node, Node-RED function node | fenced Vetra segments (`{{``` ... ```}}`): classified, port-bound, type- and borrow-checked, lowered into one `$pl` / `$ppl` object |
| Self-parallel parser / validator | `OpenMP` | `std::execution::par`, TBB | `multiprocessing` | `rayon` | parallel streams | worker threads | self-cloning coordinator with order-preserving merge and graceful degradation (Section 7A) |

## 12.2 Contracts

| Stage | Time | Space | Notes |
| :--- | :-: | :-: | :--- |
| Structural indexing | `O(n)` bytes, SIMD-width parallel | `O(n/8)` bitmaps | AVX-512 / SVE2 with scalar fallback |
| Tokenization | `O(n)` | `O(tokens)` | longest-match with k-token lookahead |
| Parsing | `O(n)` | `O(depth)` stack | no backtracking beyond k tokens |
| Cycle verification (Tarjan) | `O(V + E)` | `O(V)` | cycles are legal only through loop constructs |
| Dominator tree (Lengauer-Tarjan) | `O(E α(E, V))` | `O(V)` | validates `$jump` and RAII `$defer` unwinding |
| Layout (Sugiyama) | `O(V · E)` typical | `O(V + E)` | crossing minimization is heuristic |

Thread-safety: a parsed graph is immutable and shareable; mutation goes through copy-on-write edit transactions. Memory ownership: the graph arena owns nodes and edges; lowered `$pl` containers take ownership of node payloads by move. Determinism: parse, verify and layout results are bit-identical for the same input, options and engine version (no hash-order or thread-order dependence); `deterministic = false` is not offered.

## 12.3 Edge Cases

1. **Unicode node labels**: UTF-8 validated; invalid sequences produce a diagnostic with byte offset (`ERR_FPE_INVALID_UTF8`), never mojibake. Bidi control characters in labels are escaped in SVG/ANSI output to prevent spoofing.
2. **Self-loop edge**: allowed only with a guard that references mutable state; otherwise rejected as a trivially infinite loop.
3. **Disconnected subgraphs**: allowed; each component with no entry node yields a warning.
4. **Duplicate node ids with different labels**: error unless labels match exactly (`ERR_FPE_DUP_NODE_ID`).
5. **Very large diagrams** (>= 100 k nodes): streaming parse with bounded memory; layout switches to a linear-time heuristic (`LongestPath`, 4 sweeps).
6. **Island code with unbalanced delimiters**: recovery resynchronizes on the next node terminator; the broken node is kept as an error node so tooling still sees the graph.
7. **Parallel fork borrow conflict** across `++>>` / `>>++`: compile-time error naming both branches.
8. **Reserved word `end`** as a node id inside Mermaid: diagnostic with hint to capitalise or quote.
9. **`o`/`x` ambiguity** in `A---oB`: parsed per Mermaid rules (node `oB`); a hint suggests a space.
10. **Empty diagram / header only**: valid, produces a graph with zero nodes and the info diagnostic "empty flowchart".
11. **BOM and CRLF input**: BOM stripped, CRLF normalised to LF in the line index; spans refer to original bytes.
12. **Click URLs**: only `http`, `https`, `mailto` and relative paths are accepted (`ERR_FPE_UNSAFE_URL` otherwise).
13. **Mixed dialect tokens** (`->>` inside `MermaidStrict`): reported with the position of the first foreign token; recovery continues in the declared dialect.

> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`–`E9899` (`E9200`–`E9299` compiler/driver/test toolchain, `E9300`–`E9399` bootstrap targets, `E9500`–`E9599` accelerator gates, `E9600`–`E9699` ML/DL runtime, `E9700`–`E9899` network/process/security engines) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); every engine `$enum` MUST carry `@error_band(...)` (`FlowchartError` is declared in Section 8.2 with `@error_band("E9270..E9289")`).

14. **Embedded code blocks**: a block that contains a run of backticks `>=` its fence (use a longer fence), an unclosed fence (reported once, the parser resynchronises at the next node start), `{{` or `}}` inside code (plain text), a `{{` hexagon whose text starts with backticks (quote it), a code node with two bodies, a direct call into a downstream callable (call-graph cycle), a `state` container used from two stages (single-stage rule), `life: run` on a parametric container, a nested pipeline inside a code block (the block needs a fence one longer than the nested blocks).
15. **Self-cloning**: parallel-unsafe regions (writable `state`, ordered side effects, `$gate`, unstructured fork/join, `$ppl` without the `deterministic` flag) run on one clone and give the lint `FLW-LINT-clone-degraded`; a lost clone's units are re-run on a sibling; a catastrophic fault re-runs the remaining job single-clone; results never depend on the clone count.

## 12.4 Pure-Vetra Example: Parse-Verify-Run Gate

```vetra
$fn:"load_diagram"(str source) -> Result[FlowchartGraph, FlowchartError] {
    FlowchartGraph g = FlowchartParserEngine::parse(source, DialectMode::MermaidStrict)?;
    VerifiedGraph v = FlowchartParserEngine::verify(&g, VerifyOptions::default())?;
    $ret Ok(v.into_graph());
}

$test: "reject_unguarded_self_loop" {
    Result[FlowchartGraph, FlowchartError] r = load_diagram("flowchart TD\n A --> A");
    assert_exact(r.is_err());
    assert_exact(r.unwrap_err() == FlowchartError::ERR_FPE_UNGUARDED_CYCLE);
}
```
`VerifyOptions::default()` verifies with *execution strength* (the rules of `FullPipeline`, rule book FLW-VAL-33..35), which is why the self-loop is rejected; a display-only caller passes `VerifyOptions::display_only()`, under which cycles are legal visual structure (lint `FLW-LINT-cycle-display`). `PlOptions` (`lower_pl`) is defined by FLW-PL-02 of the rule book.

## 12.5 Worked Examples

### 12.5.1 Mermaid Source to ANSI and SVG
```vetra
$async $fn:"render_mermaid"(str mmd) -> Result[(str, str), FlowchartError] {
    $var: ParseOptions opt <- ParseOptions::default();
    opt.max_nodes <- 50_000;
    FlowchartGraph g = $await FlowchartParserEngine::parse_async(mmd, DialectMode::MermaidStrict, opt)?;
    LaidOutGraph lg = $await FlowchartParserEngine::layout_async(&g, LayoutOptions{engine: LayoutEngine::Dagre, ranker: Ranker::NetworkSimplex});
    $ret Ok((lg.to_ansi_box(BoxStyle::UnicodeRounded), lg.to_svg(SvgStyle::default())));
}
```
Input accepted by the call above (round-trips through `to_mermaid`):
```mermaid
flowchart LR
    S([Start]) --> A{Valid?}
    A -->|yes| B[[Process]]
    A -.->|no| C[(Retry queue)]
    B ==> E((End))
    C --> A
```
The `C --> A` edge closes a cycle; in `MermaidStrict` display mode cycles are legal (visual only). Lowering the same graph to `$pl` without a `$max_iters` bound raises `FPE-E003`.

### 12.5.2 Native Flowchart with Fork, Join, Fault Edge and Bounded Retry
```vetra
$pl: "ingest_flow" <- $flowchart (str url) -> Result[Bytes, NetError] {
    $pass { $own Bytes body; $mut_ref Stats stats; }

    $node: fetch   @shape("[Fetch]")   { body <- $await http_get(url)?; }
    $node: parse   @shape("[Parse]")   { stats.rows <- parse_rows(&body)?; }
    $node: retry   @shape("[Backoff]") { $await sleep_backoff(stats.attempts); stats.attempts += 1; }
    $node: left    @shape("[Index]")   { index_rows(&stats); }
    $node: right   @shape("[Archive]") { archive_body(&body); }
    $node: done    @shape("([Done])")  { $ret Ok(body); }

    fetch -!>[NetError::ERR_NET_TIMEOUT:retry]->> retry;
    retry -?[stats.attempts < 5]->> fetch;       # bounded: $max_iters 5 inferred from the guard
    fetch ->> parse ++>> (left, right) >>++ done;
}
```
Verification outcome: SCC `{fetch, retry}` is a legal cycle (guard bounds attempts, inferred `$max_iters = 5`); the fork `(left, right)` borrows `stats` mutably in `left` and `body` immutably in `right`, which are disjoint (`FPE-E005` not raised); `done` consumes `body` only after the join.

### 12.5.3 `$ppl` Transformer Block as a Flowchart
```vetra
$ppl: "tiny_block" <- $flowchart (TorchTensor[float32] x) -> TorchTensor[float32] {
    $pass { $param[float32] wq; $param[float32] wk; $param[float32] wv; $param[float32] wo; $static usize heads <- 8; }
    $node: norm  @shape("[RMSNorm]")   { x_n <- rms_norm(x); }
    $node: attn  @shape("[Attention]") { y <- attention(x_n, wq, wk, wv, heads) @ wo; }
    $node: add   @shape("((+))")       { out <- x + y; }
    x ->> norm ->> attn ->> add;
    x ->> add;                                       # residual skip: gradient identity path
}
```
`verify_ppl_gradient_continuity` confirms both the main and residual paths reach `out` through differentiable nodes; the mutable counter variant (replace `$static usize heads` with a `$var`) raises `FPE-E008`.

### 12.5.4 IDE Live-Edit Loop with Incremental Reparse
```vetra
$async $fn:"live_preview"($mut_ref FlowchartGraph g, $mut_ref $chan[FlowchartEditDelta] edits) -> Result[$void, FlowchartError] {
    $loop {
        $var: Option[FlowchartEditDelta] d <- $await edits.recv();
        $match: d {
            None => { $ret Ok($void); }                              # channel closed
            Some(delta) => {
                FlowchartParserEngine::reparse_incremental(&mut g, &delta)?;
                LaidOutGraph lg = $await FlowchartParserEngine::layout_async(&g, LayoutOptions::default());
                publish_preview(lg.to_svg(SvgStyle::default()));
            }
        }
    }
}
```

## 12.6 Performance, Platform & Test Guidance

- **Targets**: >= 1 GB/s structural indexing on AVX-512 hosts; >= 200 MB/s end-to-end tokenize+parse; single-edit incremental reparse `< 0.4 ms` on 5,000 nodes; Tarjan SCC `< 5 ms` per 100,000 edges.
- **Platform**: SVE2 vector length is queried at runtime (never assumed); WebAssembly builds use scalar paths; x86-64 without AVX-512 uses AVX2 (32-byte) masks; ARM64 without SVE2 uses NEON (16-byte). Results are bit-identical across all variants (checked by differential tests).
- **Tests**: round-trip (`parse -> print -> parse` equality), corpus of malformed inputs with golden diagnostics, `$fuzz` on the tokenizer and on the incremental reparser (equivalence to full parse), differential tests against the Mermaid reference renderer for the supported syntax subset (AST/edge-list comparison, not pixel comparison), property tests for SCC (compare with a naive reachability closure) and dominators (compare with the iterative Cooper-Harvey-Kennedy algorithm), `$bench` for each stage.

```vetra
$test: "incremental_equals_full_parse" {
    $var: str base <- "flowchart TD\n A --> B\n B --> C\n";
    $var: FlowchartGraph g <- FlowchartParserEngine::parse(base, DialectMode::MermaidStrict).unwrap();
    FlowchartParserEngine::reparse_incremental(&mut g, &FlowchartEditDelta{byte_start: 31, old_len: 0, new_text: " C --> D\n"}).unwrap();
    $var: FlowchartGraph full <- FlowchartParserEngine::parse("flowchart TD\n A --> B\n B --> C\n C --> D\n", DialectMode::MermaidStrict).unwrap();
    assert_exact(g.structurally_equal(&full));
}

$bench: "tarjan_scc_100k_edges"(iterations: 50, warmup: 5) {
    $var: FlowchartGraph g <- synthetic_dag(25_000, 100_000, seed: 42);
    black_box(FlowchartParserEngine::verify(&g, VerifyOptions::default()));
}
```

### 12.6.1 Tests and benchmarks for code nodes

```vetra
$test: "code_node_block_form_and_fence_matching" {
    $var: str src <- "$pl: \"g\" <- $flowchart(str name) -> str {\n @mk{{```\n $ret name.to_upper();\n ```}} ->> $ret;\n}";
    $var: FlowchartGraph g <- FlowchartParserEngine::parse(src, DialectMode::NativeCollisionFree).unwrap();
    $var: CodeNode n <- g.code_node("mk").unwrap();
    assert_eq(n.kind, CodeKind::Statement);
    assert_eq(n.block.fence_len, 3u8);
    assert_eq(n.block.form, CodeForm::Block);
}

$test: "code_node_premature_fence_is_an_error" {
    $var: str src <- "$pl: \"g\" <- $flowchart(str s) -> str {\n @a{{```\n $ret \"```\" + s;\n ```}} ->> $ret;\n}";
    assert_eq(FlowchartParserEngine::parse(src, DialectMode::NativeCollisionFree).unwrap_err(), FlowchartError::ERR_FPE_CODE_FENCE_UNCLOSED);
}

$test: "code_node_incremental_edit_rechecks_only_dependants_on_signature_change" {
    $var: FlowchartGraph g <- FlowchartParserEngine::parse(cx02_source(), DialectMode::NativeCollisionFree).unwrap();
    $var: ReparseReport r <- FlowchartParserEngine::reparse_incremental(&mut g, &edit_inside_block("fee", "amount * rate_bps / 100")).unwrap();
    assert_eq(r.rechecked_nodes, ["fee"]);                       # same signature: only the node itself
    $var: ReparseReport r2 <- FlowchartParserEngine::reparse_incremental(&mut g, &edit_param_type("fee", "u64", "u128")).unwrap();
    assert_eq(r2.rechecked_nodes, ["fee", "src", "total"]);      # signature changed: the dependants are re-bound
}

$bench: "classify_and_bind_10k_code_nodes"(iterations: 20, warmup: 3) {
    $var: FlowchartGraph g <- synthetic_code_graph(10_000, seed: 3);
    black_box(FlowchartParserEngine::bind_ports(&mut g));
}
```

## 12.7 Migration: Other Tools to Vetra Flowcharts

| Source tool / construct | Vetra equivalent |
| :--- | :--- |
| Mermaid `flowchart` file | `.mmd` loaded with `DialectMode::MermaidStrict`; embed with `$mermaid { ... }` |
| Graphviz DOT `digraph` | `to_dot()` export; import is `N-A` (FLW-DOT-01) (DOT has no flowchart semantics: shapes and rank hints only) |
| PlantUML activity diagram | not parsed; convert via Mermaid export of PlantUML (`N-A` in-engine) |
| draw.io / Lucidchart XML | `N-A` (binary/XML geometry; use Mermaid export) |
| Airflow DAG / Prefect flow | `$pl` / `$flowchart` with `++>>`/`>>++` and `$saga`; `$std::flowchart` library provides operators |
| BPMN gateways (XOR/AND) | `-?[guard]->>` (XOR), `++>>`/`>>++` (AND), join policy `any` (OR) |
| LLVM CFG `dot` (`opt -dot-cfg`) | export only, via `to_dot()` |
| tree-sitter incremental edit | `FlowchartEditDelta` + `reparse_incremental` |

## 12.8 Cross-Links
[`regex-parser-engine.md`](regex-parser-engine.md) · [`interpreter-engine.md`](interpreter-engine.md) · [`compilation-engine.md`](compilation-engine.md) · [`../std/core/std-flowchart-library.md`](../std/core/std-flowchart-library.md) · [`../conventions/state-machines.md`](../conventions/state-machines.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)
