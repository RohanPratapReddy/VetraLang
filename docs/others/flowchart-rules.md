# FLOWCHART RULE BOOK: SOURCE LANGUAGES, VALIDATION, `$pl` / `$ppl` LOWERING, EXECUTION, LAYOUT AND CONFORMANCE (`FLW-*`)

- **NOTE (status)**: normative rule book of the flowchart subsystem. It is the single place where the behaviour that the [Flowchart Parser Engine](../engines/flowchart-parser-engine.md) (`flowchart-parser-engine.md`) implements and the [Standard Flowchart Library](../std/core/std-flowchart-library.md) (`$std::flowchart`, part of the standard **core** package set `std/core`) exposes is stated as numbered `MUST` / `MUST NOT` rules (`FLW-<AREA>-<nn>`), each with the diagnostic it triggers.
- **NOTE (what "will work accordingly" means)**: a flowchart that passes the rules of Sections 2-4 lowers deterministically (Section 5) into either a `$pl` / `$pipeline` microprocessor-style pipeline or a `$ppl` / `$parampipeline` differentiable pipeline, and runs under the Hyper-Async model (Section 6). A flowchart that breaks a rule is rejected with exactly the diagnostic named by the rule (Section 9); no rule is satisfied by silently repairing the input.
- **NOTE (conventions)**: all Vetra code is ` ```vetra `, grammar blocks are ` ```ebnf `, flowchart sources are shown in ` ```text ` blocks; Mermaid, Graphviz DOT, BPMN, ASL, Argo, Airflow and the ML graph formats appear only in comparison and interop tables. Standing rules honoured here: no explicit receiver parameter (the instance is `$cslf`; a chaining method returns `&$cslf`, a by-value return is `$cslf`), square-bracket generics (`Result[T, E]`, `$list[T]`), `[value; N]` array literals, `$lambda` closures, `#` comments, six `$vmem` tiers, every `$stmac` state is its own `$struct: $state_*` (`E4001`), and the hyper-async classes `ASYNC` / `COMPUTE` / `SYNC-GATE`; user flowcharts never name a dunder (the only registered Ring-0 table `__pipeline__` appears in prose).
- **NOTE (embedded code and self-cloning)**: Section 13 adds *code nodes* (`id{{``` ... ```}}`: any Vetra segment as a node, bound to its neighbours by ports, the whole flowchart converting to one `$pl` / `$ppl` container object; rule ids `FLW-CODE-nn`) and Section 14 adds *self-cloning and self-graceful degradation* of the engine for parallel processing of large data and large sources (`FLW-CLONE-nn`). Sections 2 to 12 carry the hooks (grammar 2.3, shapes 2.5, annotations 2.7, IR 3.1, node kinds 3.2, passes 4.1, limits 4.9, lowering 5.7, incremental 8, diagnostics 9, conformance 10.5 to 10.7).
- **NOTE (error registry)**: diagnostics use registered variants only: `FlowchartError` (`E9270..E9289` plus its owner-approved overflow band `E1-927000000..E1-927000039`, engine Section 8.2), `FlowchartLibError` (`E9670..E9689` plus `E1-967000000..E1-967000039`, library Section 8A.2), the `$ppl` family `E6001..E6005` (`DlError`) and `StmacError` (`E4001..E4017`). Both classic bands are full; the new variants use the overflow rule R3-REG-04 of the registry (Section 8.5.6), which also resolves the former PENDING items R3-FLW-02 and R3-FLW-04. Where a rule still needs a variant that does not exist (only R3-FLW-03) the rule carries a `PENDING` note, the open item is logged as `R3-FLW-nn` in `/root/projects/Vetra/.dmp/.oth/round3/pending-decisions.md` and Section 1.3 defines the fallback carrier. No numeric code is invented here.

## Table of Contents

0. Purpose, Status and Relationships
1. Notation
2. The Flowchart Source Languages (native, Simple, Mermaid subset, DOT)
3. Semantic Model (graph IR, node and edge kinds, identity and scoping, desugaring, determinism)
4. Well-Formedness and Validation Rules
5. Lowering Rules (`$pl`, `$ppl`, mixing, generated `$stmac`)
6. Execution Semantics under Hyper-Async
7. Layout and Rendering Rules
8. Incremental Reparse and Diff Rules
9. Diagnostics Table (rule id -> variant)
10. Conformance (worked examples, invalid flowcharts, property invariants, tests)
11. Interoperability Table
12. Open Questions (`PENDING R3-FLW-nn`)
13. Embedded Code Blocks (code nodes: `{{``` ... ```}}`, classification, ports, safety, lowering to one container object)
14. Self-Cloning and Self-Graceful Degradation for Parallel Processing

---

# 0. PURPOSE, STATUS AND RELATIONSHIPS

## 0.1 Status and normative language
The words **MUST**, **MUST NOT**, **SHOULD**, **MAY** are used as in RFC 2119. A rule is *normative* when it carries a `FLW-` id; prose and examples that are not rules are informative. Every implementation of the flowchart parser engine, every library call of `$std::flowchart`, and every generated `$pl` / `$ppl` / `$stmac` MUST satisfy all rules whose scope covers it. Test suites reference rules by id (`$test: "FLW-VAL-04_unguarded_cycle"`).

- **FLW-SCP-01** [norm] The rule book is versioned together with the IR schema (`"version": 1`); an implementation MUST report the rule-book version it implements in `FlowchartParserEngine` metadata and in `to_json_ir()` output (`"rules": "FLW-1"`); consumers MUST ignore unknown fields (additive evolution). Diag: none.
- **FLW-SCP-02** [norm] Where this rule book and the prose of the engine or the library disagree, this rule book wins and the prose is corrected (the alignment pass that introduced this document lists every correction in the NOTE at the top of each of those two documents). Where this rule book and the conventions (`docs/conventions/*`) disagree, the conventions win and this rule book MUST be corrected. Diag: none.

## 0.2 Relationship table

| Document / construct | Role | What this rule book adds |
| :--- | :--- | :--- |
| [`flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) | implementation: SIMD prescan, lexer, parser, CFG passes, `$pl`/`$ppl` lowering, layout, incremental reparse, `FlowchartError` | the exact language accepted (Section 2), the validation contract (Section 4), the lowering algorithms (Section 5) and the conformance corpus (Section 10) |
| [`std-flowchart-library.md`](../std/core/std-flowchart-library.md) | user API `$std::flowchart`: `FlowchartGraph`, `FlowchartBuilder`, `FlowchartCompilerBridge`, `$switch_group`, interop, hooks, `FlowchartLibError` | the IR contract the API serialises, the limits it enforces, the lifecycle rules |
| `$pl` / `$pipeline` ([`std-routines-library.md`](../std/core/std-routines-library.md) Section 6, [`execution-engine.md`](../engines/execution-engine.md) Sections 7 and 13) | microprocessor-style user pipeline: `$threading` `SISE`/`SIME`/`MISE`/`MIME`, `$pipelining` `none`/`serial`/`parallel`, `$issue_width`, `$stage`, `$latch`, `$rob`, `$tc`, `$forward`/`$stall`/`$flush` | how a verified graph becomes stages, latches, ROB and `$tc` policy (Section 5.2) |
| `$ppl` / `$parampipeline` ([`containers-and-constants.md`](../conventions/containers-and-constants.md) 6A, [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md), [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md)) | differentiable pipeline over the nine parametric containers `$param $pbuf $preg $plist $pdict $pshard $pslice $parray` and `$ppl` itself; forced-static law `E6002`; gradient continuity `E6003`; lanes `E6004`/`E6005` | the data-flow, branch, shape and region rules that make a flowchart a legal `$ppl` (Section 5.3) |
| `$stmac` ([`state-machines.md`](../conventions/state-machines.md)) | state machines; every state an individual `$struct: $state_*` (`E4001`); Form E (edge list) and Form G (guarded block) never mixed (`E4003`) | the generated control FSM of a flowchart (Section 5.5) |
| error registry ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 8) | bands `E9270..E9289` (`FlowchartError`), `E9670..E9689` (`FlowchartLibError`), `E6000..E6499` (DL) | the rule-id -> variant map (Section 9) |
| Ring-0 `__pipeline__` ([`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md), engine Section 11.2) | supervisory waitlist; strictly distinct from userland `$pl` and `$ppl` | the admission contract (Section 6.2); user flowcharts never name it |

## 0.3 Scope and non-goals
- **FLW-SCP-03** [norm] The rule book covers: parsing the accepted source languages, building and verifying the graph IR, lowering to `$pl` / `$ppl` / `$stmac`, the execution contract of the lowered artefacts, layout and rendering determinism, incremental reparse, and the interop mapping. It does not define: the semantics of arbitrary Vetra statements inside node bodies (the [compilation engine](../engines/compilation-engine.md) and [interpreter engine](../engines/interpreter-engine.md) own them), the numerics of autograd (the WUBE engine owns them), the `$tc` governor internals ([`std-routines-library.md`](../std/core/std-routines-library.md)), or pixel rasterisation (`$std::graphics`). Diag: none.

## 0.4 Modes
A graph is always processed in exactly one `FlowchartMode` (library Section 1B.2). Rules that differ per mode say so explicitly; unmarked rules apply to all modes.

| Mode | Purpose | Verification strength | Lowering |
| :--- | :--- | :--- | :--- |
| `DisplayOnly` | diagrams, documentation, `$flow_simple`, `quick_flow` | structural + warnings (cycles legal, visual only) | none (layout / render only) |
| `LightweightExec` | single-routine VM run without `$rob` / `$tc` | executable checks of Section 4 (cycles bounded) | direct interpretation of the IR, no stages |
| `FullPipeline` | stored as a runnable `$pl` / `$pipeline` | all rules of Section 4 as errors | `$pl` (Section 5.2) |
| `ParamPipeline` | stored as a runnable `$ppl` / `$parampipeline` | all rules of Section 4 as errors + the `$ppl` rules of Section 5.3 | `$ppl` (Section 5.3) |

- **FLW-SCP-04** [norm] The mode is chosen, in this order, by: the container keyword of the declaration (`$pl`/`$pipeline` -> `FullPipeline`, `$ppl`/`$parampipeline` -> `ParamPipeline`), an explicit `$mode: FlowchartMode::X;` header item, the API call (`to_pipeline` / `to_pl` -> `FullPipeline`, `compile_parampipeline` / `to_ppl` -> `ParamPipeline`, `compile()` -> chosen by content, FLW-CODE-56, `display()` -> `DisplayOnly`), then the dialect default (`SimpleFlow` and bare Mermaid -> `DisplayOnly`; `$flowchart` without container -> `LightweightExec`). A declared mode that contradicts the container keyword MUST be rejected. Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`).

---

# 1. NOTATION

## 1.1 Rule identifiers
`FLW-<AREA>-<nn>`: `AREA` is one of `SCP` (scope), `DGN` (diagnostic carriers), `LEX` (lexing), `SYN` (native syntax), `MER` (Mermaid subset), `DOT` (Graphviz), `ANN` (annotations), `REC` (recovery), `IR` (graph IR), `KND` (node and edge kinds), `IDN` (identity and scoping), `NRM` (desugaring), `DET` (determinism), `VAL` (validation), `LIM` (limits), `PL` (`$pl` lowering), `PPL` (`$ppl` lowering), `MIX` (region mixing), `FSM` (generated `$stmac`), `EXE` (execution), `LAY` (layout), `RND` (rendering), `INC` (incremental), `INT` (interop), `CNF` (conformance), `CODE` (embedded code blocks, Section 13), `CLONE` (self-cloning and degradation, Section 14). Numbers are never reused; a retired rule keeps its id with the text `RETIRED`.

## 1.2 Rule line format and severity
Every rule is one bullet: `- **FLW-AREA-nn** [severity] <statement>. Diag: <variant(s)>.` Severity tags: `[error]` the input is rejected (no IR is released for execution), `[warn]` the diagnostic is reported and processing continues, `[info]` informational, `[norm]` a normative requirement on the implementation with no input-facing diagnostic. A rule whose violation depends on the mode names the mode (`[error in FullPipeline, warn otherwise]`).

## 1.3 Diagnostic carriers
- **FLW-DGN-01** [norm] Each diagnostic is `{rule, code, symbolic, line, col, len, message, hint, related_spans}` plus the optional `embedded: {node, code_line, code_col}` of FLW-CODE-08; `rule` is the `FLW-` id, `code`/`symbolic` come from the registry variant (rendered `[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE` in `--json` / `--sarif`). A diagnostic list is sorted by `(line, col, rule)` and de-duplicated on `(rule, line, col)`. Diag: none.
- **FLW-DGN-02** [norm] The `FPE-E0xx` ids of engine Section 8.2 are symbolic ordinal names, never numeric codes; every `FPE-E0xx` maps to exactly the variants listed there. Diag: none.
- **FLW-DGN-03** [norm] **Fallback carrier.** A rule marked `PENDING R3-FLW-nn` names the variant that SHOULD exist. Until the registry allocates it, the engine MUST report the diagnostic with the fallback carrier `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (for a `$ppl` rule: `ERR_PPL_NON_STATIC_CONTAINER`, `E6002`) and MUST set `related_spans[0].note = "pending R3-FLW-nn"`; the `rule` field keeps the precise `FLW-` id so tooling can already distinguish the cases. Diag: none. (After the overflow-band allocation of Section 9 only the PENDING R3-FLW-03 still uses a fallback carrier.)
- **FLW-DGN-04** [norm] Warnings and infos that have no registry variant (for example an empty diagram) are *lints*: they carry `rule` and a message but `code = null`; they never abort and are never counted in `ValidationReport::is_valid`. Diag: none.
- **FLW-DGN-05** [norm] A diagnostic caused by an earlier error (cascade) MUST be suppressed: once a node is an error node (FLW-REC-03) no `FLW-VAL-*` rule except FLW-VAL-30 reports on it. Diag: none.

## 1.4 Grammar and code conventions
EBNF follows ISO 14977 spelling used by the engine: `::=` definition, `|` alternative, `*` `+` `?` repetition, `( )` grouping, `"..."` terminals, `(* ... *)` comments. Lexical classes are named in capitals (`IDENT`, `STRING`, `INT`, `NL`). Vetra snippets use `$ret`, `Result[T, E]`, `$handle[T]`, `$await`, `<-` assignment, `#` comments.

## 1.5 Terms
- **Graph**: the `FlowchartGraph` IR after parsing and desugaring (Section 3). **Entry**: node of kind `start`. **Exit**: node of kind `end` (or an out-degree-0 node when the mode allows implicit exits).
- **Region**: a single-entry single-exit (SESE) sub-graph; **structured region**: built only from sequence, decision/merge, fork/join and loop regions (Section 4.6).
- **Stage**: one `$stage` of a `$pl` / `$ppl`; **fused stage**: stage made from several nodes (FLW-PL-05).
- **Differentiable edge**: an edge on which a gradient flows (Section 5.3); **cut**: an edge that blocks the gradient.
- **Lane**: `ml::*`, `dl::*` or `bridge::*` partition of a `$ppl` (E6004/E6005).

---

# 2. THE FLOWCHART SOURCE LANGUAGES

## 2.1 Dialects and selection
The engine accepts four authoring dialects (`DialectMode`): `SimpleFlow` (the `$flow_simple` / `quick_flow` sub-language), `NativeCollisionFree` (`$flowchart` programs and `$pl:`/`$ppl:` containers with the collision-free operators), `MermaidStrict` (classic Mermaid and Mermaid 11 `@{ shape: ... }` in `.mmd` files and `$mermaid { ... }` islands) and `Hybrid` (native program with `$mermaid` islands).

| Source form | Dialect | Default mode | Detection |
| :--- | :--- | :--- | :--- |
| file `*.mmd` or text starting (after frontmatter/directives/comments) with `flowchart` / `graph` | `MermaidStrict` | `DisplayOnly` | header keyword |
| `$flow_simple: "name"(...) { ... }`, `quick_flow([...])` | `SimpleFlow` | `DisplayOnly` | keyword |
| `$flowchart: "name"(...) -> T { ... }` | `NativeCollisionFree` | `LightweightExec` | keyword |
| `$pl: "name" <- $flowchart(...) -> T { ... }` (also `$pipeline`) | `NativeCollisionFree` | `FullPipeline` | container keyword |
| `$ppl: "name" <- $flowchart(...) -> T { ... }` (also `$parampipeline`) | `NativeCollisionFree` | `ParamPipeline` | container keyword |
| native program containing `$mermaid { ... }` | `Hybrid` | per container | island keyword |

- **FLW-LEX-01** [error] The dialect of a source unit is fixed by its first significant token and MUST NOT change inside the unit; the only way to cross dialects is a `$mermaid { ... }` island (native -> Mermaid) whose body is lexed in `MermaidStrict` until its balanced closing brace. A Mermaid-only operator (`-->`, `---`, `&`, `|label|`) outside an island, or a native-only operator (`->>`, `++>>`) inside `MermaidStrict`, MUST be reported at the first foreign token and parsing MUST continue in the declared dialect. Diag: `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` (`FPE-E001`; hint names the native replacement, for example `->>` for `-->`).
- **FLW-LEX-02** [info] An empty unit (header only) is valid and produces a graph with zero nodes and the lint "empty flowchart". Diag: none (lint).

## 2.2 Lexical rules
- **FLW-LEX-03** [error] Input is UTF-8. A leading byte-order mark MUST be stripped and CRLF normalised to LF in the line index (spans keep original byte offsets). Invalid sequences MUST be reported with their byte offset and MUST NOT be replaced silently. Diag: `ERR_FPE_INVALID_UTF8`.
- **FLW-LEX-04** [norm] Whitespace (space, tab, LF, CR, form feed) separates tokens and is otherwise insignificant in the native dialects; in `MermaidStrict` a line break terminates a statement exactly as in Mermaid, and `;` also terminates a statement. Diag: none.
- **FLW-LEX-05** [norm] Comments: native dialects use `#` to end of line and `/? ... ?/` (non-nesting, unterminated -> the language-level lexer error `E0812` of the conventions); `MermaidStrict` uses `%% text` to end of line. `%%{ ... }%%` is a directive, not a comment (FLW-MER-03). Comments are trivia: preserved for round-trip printing unless `strip_trivia`. Diag: none (an unterminated block comment is reported by the language lexer, not by this subsystem).
- **FLW-LEX-06** [norm] Identifiers. Native `IDENT` follows Vetra: `[A-Za-z_][A-Za-z0-9_]*`, Unicode letters allowed, case-sensitive, not a reserved `$`-keyword. Mermaid `MId`: one or more characters from `[\p{L}\p{N}_.-]`; a quoted string in `id["text"]` is a label, never an id; an id MUST NOT begin with a digit-only run followed by `-` that would lex as a link. Diag: `ERR_FPE_UNCLOSED_SHAPE` for a malformed id span (unterminated quote), otherwise none.
- **FLW-LEX-07** [norm] Strings. Native `STRING` is double-quoted with escapes `\\ \" \n \t \r \u{HEX}`; a raw triple-quoted string spans lines. Mermaid text accepts quoted strings, markdown strings (`"` + backtick ... backtick + `"`), and the entity forms `#quot;`, `#lt;`, `#gt;`, `#amp;`, `#NNNN;` (decimal code point). A quote or bracket inside a quoted/markdown string never closes a shape. Diag: `ERR_FPE_UNCLOSED_SHAPE` for an unterminated string.
- **FLW-LEX-08** [norm] Reserved words. In Mermaid text the lowercase word `end` is reserved (a node whose id or unquoted label is exactly `end` MUST be capitalised or quoted), as are `graph`, `flowchart`, `subgraph`, `direction`, `style`, `class`, `classDef`, `click`, `linkStyle`, `default`. In native text every `$`-prefixed word of the conventions is reserved, and node ids MUST NOT equal a v11 shape short name or alias (`rect`, `hex`, `diam`, ... Section 2.5), so that `@rect("label")` is unambiguous. Diag: `ERR_FPE_DUP_NODE_ID` for a node id that collides with a reserved shape name (the id/namespace collision class of FLW-VAL-26); `ERR_FPE_UNCLOSED_SHAPE` with an `end` hint for the Mermaid case.
- **FLW-LEX-09** [norm] Longest match with at most `k = 3` tokens of lookahead decides every overlap of Mermaid links and native operators (engine Section 3.3): `---` at column 0 of a unit is a frontmatter fence, `((( ` before `((` before `(`, `[/` and `[\` before `[`, `{{` before `{`. Inside native island code (a `{ ... }` node body, a guard `-?[ ... ]->>`, or a `$pass` block) the lexer MUST switch to *island mode*: brackets are balanced and tokenised as Vetra subscripts/calls, never as Mermaid shapes. Diag: none.
- **FLW-LEX-10** [norm] The SIMD structural index is an optimisation only: results MUST be bit-identical with the scalar fallback on every platform (AVX-512, AVX2, SVE2, NEON, scalar). Diag: none.

## 2.3 The native language (complete EBNF)

```ebnf
(* ---- units ---- *)
FlowchartUnit    ::= SimpleFlowDecl | MermaidBlock | NativeProgram ;
NativeProgram    ::= ContainerHead? FlowchartDecl ;
ContainerHead    ::= ( "$pl" | "$pipeline" | "$ppl" | "$parampipeline" ) ":" STRING "<-" ;
FlowchartDecl    ::= "$flowchart" ":" STRING ParamList? ( "->" TypeExpr )? Body      (* standalone *)
                   | "$flowchart" ParamList? ( "->" TypeExpr )? Body ;               (* after ContainerHead *)
Body             ::= "{" HeaderItem* GraphItem* "}" ;
ParamList        ::= "(" ( Param ( "," Param )* )? ")" ;
Param            ::= TypeExpr IDENT ( "<-" Expr )? ;

(* ---- header ---- *)
HeaderItem       ::= DirectionItem | ModeItem | CycleItem | TcItem | PlItem | PassBlock | LimitItem ;
PlItem           ::= "$threading" ":" ( "SISE" | "SIME" | "MISE" | "MIME" ) ";"
                   | "$pipelining" ":" ( "none" | "serial" | "parallel" ) ";"
                   | "$issue_width" ":" INT ";" ;
DirectionItem    ::= "$direction" ":" "FlowDirection" "::" DirName ";" ;
DirName          ::= "TopDown" | "BottomUp" | "LeftRight" | "RightLeft" ;
ModeItem         ::= "$mode" ":" "FlowchartMode" "::" ( "DisplayOnly" | "LightweightExec" | "FullPipeline" | "ParamPipeline" ) ";" ;
CycleItem        ::= "$cycle_policy" ":" "CyclePolicy" "::" ( "DisallowCycles" | "RequireMaxItersGuard" | "ExplicitInfiniteDaemonLoop" ) ";" ;
TcItem           ::= "$tc" ":" STRING ";" ;
LimitItem        ::= "$limits" ":" "(" ( IDENT "<-" INT ( "," IDENT "<-" INT )* )? ")" ";" ;
PassBlock        ::= "$pass" "{" ( OwnershipSpec? TypeExpr IDENT ( "<-" Expr )? ";" )+ "}" ;
OwnershipSpec    ::= "$own" | "$ref" | "$mut_ref" | "$static" ;

(* ---- graph items ---- *)
GraphItem        ::= NodeDecl | CtrlNode | EdgeChain ";" | SubgraphBlock
                   | SwitchGroupBlock | TryCatchBlock | LabelStmt ";" | JumpStmt ";" | ClassItem ;
NodeDecl         ::= "$node" ":" Id Annotation* NodeAttrs? ( Block | ";" ) ;
NodeAttrs        ::= "(" NodeAttr ( "," NodeAttr )* ")" ;
NodeAttr         ::= "$max_iters" "<-" INT | "$deadline" "<-" Duration | "$tier" "<-" Tier | IDENT "<-" Expr ;
Tier             ::= "fn" | "routine" | "micro_routine" | "nano_routine" | "pico_routine" ;
Block            ::= "{" ( Stmt )* "}" ;                       (* Vetra statements: island code *)
Id               ::= IDENT | STRING ;
Duration         ::= INT ( "ns" | "us" | "ms" | "s" | "min" | "h" ) ;

(* ---- node references and terms ---- *)
NodeRef          ::= "@" IDENT ( "(" ( STRING | ExprList ) ")" )? ( "{" ( STRING | Stmt* ) "}" )? Annotation* ;
NodeTerm         ::= NodeRef | CtrlNode | RetTerm | JumpTerm | LoopExitTerm | JoinTerm | MirrorTerm | SagaTerm | RetryTerm ;
RetTerm          ::= "$ret" ( "(" Expr? ")" )? ;
JumpTerm         ::= "$jump" "(" "@" IDENT ")" ;
LoopExitTerm     ::= ( "$fc_break" | "$fc_continue" ) "(" STRING ")" ;
JoinTerm         ::= "$join" "(" JoinSpec ")" ;
JoinSpec         ::= "all" | "any" | "first_ok" | "quorum" INT | "JoinMode" "::" IDENT ( "(" INT ")" )? ;
MirrorTerm       ::= "$mirror_node" "(" ( STRING | IDENT "<-" Expr ) ")" ;
SagaTerm         ::= "$saga_rollback" "(" STRING ")" ;
RetryTerm        ::= "$retry" "(" ( "$attempts" "<-" INT ( ";" "$backoff_ms" "<-" INT )? ( ";" "$jitter" "<-" BOOL )? ) ")" Block? ;
NodeGroup        ::= NodeTerm | "(" Branch ( "," Branch )+ ")" | RangeGroup ;
Branch           ::= NodeTerm ( EdgeOp NodeTerm )* ;                 (* a branch is a chain; its last node leaves the group *)
RangeGroup       ::= "(" "@" IDENT "_" INT ".." StaticExpr ")" ;      (* expands to IDENT_<lo> .. IDENT_<hi-1> *)

(* ---- edges ---- *)
EdgeChain        ::= NodeGroup ( ChainOp NodeGroup )+ ;
ChainOp          ::= EdgeOp | "++>>" | ">>++" ;
EdgeOp           ::= "->>" | "=>>" | "-.->>" | "~..~" | "-::-" | "<<->>" | "<=>>" | "o::o" | "x::x" | "<<-"
                   | "-:" "[" StringExpr "]" ( "->>" | "=>>" )
                   | "-?" "[" ( BoolExpr | "else" | "quorum" INT ) "]" ( "->>" | "=>>" )
                   | "-@" "[" IDENT ":" StringExpr "]" "->>"
                   | "-!>" "[" ErrPattern ( ":" NodeRef )? "]" "->>" ;
ErrPattern       ::= TypeExpr ( "::" IDENT )? ;

(* ---- inbuilt control nodes ---- *)
CtrlNode         ::= IfDiamond | MatchNode | ComptimeIf | LoopNode | SwitchNode | GateNode | SubflowNode ;
IfDiamond        ::= "$if" ":" Id "(" Expr ")" "{" ( ArmBool | ArmGuard )+ "}" ;
ArmBool          ::= ( "true" | "false" ) ChainOp NodeGroup ( ChainOp NodeGroup )* ";" ;
ArmGuard         ::= ( BoolExpr | "else" ) ( ChainOp | ( "-:" "[" StringExpr "]" ( "->>" | "=>>" ) ) ) NodeGroup ( ChainOp NodeGroup )* ";" ;
MatchNode        ::= "$match" ":" Id "(" Expr ")" "{" ( "case" Pattern ":" ChainOp NodeGroup ( ChainOp NodeGroup )* ";" )+ "}" ;
ComptimeIf       ::= "$comptime_if" ":" "(" StaticExpr ")" "{" ArmBool+ "}" ;
LoopNode         ::= ( "$for" | "$while" | "$until" | "$loop" | "$par_for" ) ":" Id LoopHead? "{" GraphItem* "}" ( EdgeOp NodeGroup )? ;
LoopHead         ::= "(" ( Expr | ForHead ) ")" ;
ForHead          ::= "$var" ":" TypeExpr IDENT "<-" Expr ";" BoolExpr ";" Expr ;
SwitchNode       ::= "$switch" ":" Id "(" Expr ")" "{" ( ( "case" Expr | "default" ) ":" ChainOp NodeGroup ";" )+ "}" ;
GateNode         ::= "$gate" ":" Id "(" ( "$timeout" "<-" Duration | "$wait_signal" "<-" Expr )* ")" "{" GateArm+ "}" ;
GateArm          ::= ( "$on_approved" | "$on_timeout" | "$on_signal" ) ":" ChainOp NodeGroup ( ChainOp NodeGroup )* ";" ;
SubflowNode      ::= "$subflow" ":" Id "<-" Expr ;
LabelStmt        ::= "$label" ":" STRING ;
JumpStmt         ::= JumpTerm ;
SubgraphBlock    ::= "$subgraph" ":" Id Annotation* "{" GraphItem* "}" ( EdgeOp NodeGroup )? ;
SwitchGroupBlock ::= "$switch_group" ":" STRING "{" SwitchHeader* VariantBlock+ SwitchRules? "}" ;
SwitchHeader     ::= ( "$default_variant" ":" STRING | "$drain_policy" ":" "DrainOnSwitchPolicy" "::" IDENT ) ";" ;
VariantBlock     ::= "$variant" ":" STRING "{" GraphItem* "}" ;
SwitchRules      ::= "$switch_rules" ":" "{" ( Stmt )* "}" ;
TryCatchBlock    ::= "$try" ":" Id "{" ( "$defer" Block | GraphItem )* "}"
                     ( "$catch" "(" TypeExpr IDENT ")" Body )? ( "$finally" Body )? ;
ClassItem        ::= "$class" ":" STRING "{" ( IDENT ":" STRING ";" )* "}" ;

(* ---- annotations (Section 2.7) ---- *)
Annotation       ::= "@" IDENT ( "(" AnnArg ( "," AnnArg )* ")" )? ;
AnnArg           ::= ( IDENT ":" )? ( STRING | INT | BOOL | IDENT | Duration ) ;

(* ---- Simple flow ---- *)
SimpleFlowDecl   ::= "$flow_simple" ":" STRING "(" ( ParamList | DirArg )? ")" ( "->" TypeExpr )? "{" SimpleStmt* "}"
                   | "$flow_simple" "(" STRING ( "," DirArg )? ")" "{" SimpleStmt* "}"        (* call-like alias *)
                   | "quick_flow" "(" "[" STRING ( "," STRING )* "]" ( "," QuickOpt )* ")" ;
DirArg           ::= "FlowDirection" "::" DirName ;
QuickOpt         ::= ( "dir" "<-" DirArg ) | ( IDENT "<-" Expr ) ;
SimpleStmt       ::= EdgeChain ";" | IfDiamond ";" | NodeDecl ;
```

- **FLW-SYN-01** [error] A native unit MUST match `FlowchartUnit`; every deviation is a parse error reported with `line`, `col`, offending token and a fix hint, followed by panic-mode recovery (FLW-REC-01). The two spellings of `$flow_simple` (declaration form `$flow_simple: "name"(...)` and call-like alias `$flow_simple("name", dir)`) are equivalent and MUST produce identical IR; the printer emits the declaration form. Diag: `ERR_FPE_UNCLOSED_SHAPE` for an unclosed delimiter, `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` for a Mermaid operator in native text, `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` for any other unrecognised construct.
- **FLW-SYN-02** [norm] A `NodeRef` in a chain has three argument forms distinguished by content: a lone string literal in `( )` is the node *label*; any other expression list in `( )` is the node's *input payload bindings* (call form, for example `@validate_order(ord)`); braces containing exactly one string literal declare a *decision* label (`@OK{ "Status 200?" }`, the `{ }` of Mermaid), braces containing anything else are an inline *body* block. A name equal to a v11 short shape name used as `@rect("Label")` declares an *anonymous* node of that shape whose id is synthesised as `_n<ordinal>`. Diag: none.
- **FLW-SYN-03** [norm] Chain evaluation is left to right: `A op1 B op2 C` is `A op1 B` followed by `B op2 C`; a chain operator applies to the group on its right, and a parenthesised group `(B, C)` repeats the operator for each member in written order; a member may itself be a chain (`(@a ->> @b, @c)`), in which case the operator applies to the first node of the chain and the *last* node of the chain is the node that leaves the group for the next operator. Diag: none.
- **FLW-SYN-04** [error] `++>>` MUST be followed by a `NodeGroup` of at least two terms (or a `RangeGroup`) and the matching `>>++` (FLW-VAL-15); `>>++` MUST be followed by exactly one `NodeTerm` (a `$join(...)` term or a node). A `RangeGroup` upper bound MUST be a `StaticExpr` (compile-time constant or `$static` value) not larger than `max_group_expansion` (4096). Diag: `ERR_FPE_UNCLOSED_SHAPE` (malformed group), `ERR_FPE_INPUT_TOO_LARGE` (range too large), `ERR_PPL_NON_STATIC_CONTAINER` (range bound not static inside `$ppl`).
- **FLW-SYN-05** [error] Guard expressions (`-?[ ... ]`, `$if` conditions, `$match` scrutinees) are island code and MUST be pure: no assignment, no I/O, no blocking call, no `$await`. This is the same rule as the `$stmac` guard purity rule. Diag: `ERR_STMAC_IMPURE_GUARD` (`E4004`).
- **FLW-SYN-06** [norm] Joins: the policy words of `JoinSpec` map to the library's `JoinMode` as `all` -> `WaitAll`, `any` -> `WaitAnyRace`, `quorum k` -> `WaitQuorum(k)`, `first_ok` -> `WaitFirstN(1)` restricted to branches that completed with `Ok`. A bare `>>++` is `all`. `-?[quorum k]->>` on the join's incoming side is the alias `quorum k`. Diag: none.

**Code nodes (Section 13).** `NodeRef`, `NodeDecl` and the Mermaid `MNode` gain the body alternative `CodeBody` (`{{` + backtick fence + Vetra segment + closing fence + `}}`); the productions `CodeNodeRef`, `CodeNodeDecl`, `MCodeNode`, `CodeBody`, `BindLabel`, `InputHeader` and `ExportStmt` are given in Sections 13.1 and 13.3, and the `ParallelPolicy` vocabulary in Section 14.3. `HeaderItem` gains `ObjectItem ::= "$object" ":" STRING ";"` (the generated class a container is bound to, FLW-CODE-57); `Annotation` gains the name `code` (Section 2.7).

- **FLW-SYN-17** [norm] A node body written `{{` + fence is a *code node* (FLW-CODE-01..15); a `{{ ... }}` without a fence stays the hexagon of Section 2.5; a `{ ... }` island stays an island body (always a `statement`-like process node, no classification). The three body forms are mutually exclusive on one node. Diag: `ERR_FPE_CODE_KIND_CONFLICT`.

## 2.4 Native edge operators

| Operator | `LinkKind` | Heads (left/right) | Rank span | Executable? | Meaning |
| :--- | :--- | :--- | :-: | :-: | :--- |
| `->>` | `Standard` | `None` / `Arrow` | 1 | yes | control and data edge |
| `=>>` | `Thick` | `None` / `Arrow` | 1 | yes | critical-path edge: `$p0` priority on the `$tc` ring (FLW-PL-22) |
| `-.->>` | `Dotted` | `None` / `Arrow` | 1 | yes, best effort | telemetry / shadow edge, may drop (`drop_oldest`) |
| `~..~` | `Invisible` | `None` / `None` | 1 | no | layout anchor; never part of control flow or SCC |
| `-::-` | `Open` | `None` / `None` | 1 | no | undirected structural association; layout only, no runtime edge |
| `<<->>` | `Standard` | `Arrow` / `Arrow` | 1 | yes | bidirectional: two `Standard` edges forming a bounded cycle |
| `<=>>` | `Thick` | `Arrow` / `Arrow` | 1 | yes | thick bidirectional: two `Thick` edges forming a bounded cycle |
| `o::o` | `EventCircle` | `OpenCircle` / `OpenCircle` | 1 | yes | event endpoint: acknowledge (`o`) semantics, requires an ack message |
| `x::x` | `FaultCross` | `Cross` / `Cross` | 1 | yes | cancel (`x`) semantics: propagates `$handle` cancellation; target MUST declare `on_cancel` |
| `<<-` | `LoopBackEdge` | `None` / `Arrow` (target upstream) | 1 | yes | explicit back edge of a loop; MUST be bounded |
| `-:[text]->>` | `Standard` | as `->>` | 1 | yes | label only (string expression) |
| `-?[guard]->>` | `Standard` | as `->>` | 1 | yes | edge taken iff `guard` is true; `-?[else]->>` is the default |
| `-@[group:variant]->>` | `Standard` | as `->>` | 1 | yes | selects a `$switch_group` variant |
| `-!>[Err:node]->>` | `ErrorDetour` | `None` / `Arrow` | 1 | yes | fault edge taken when the source returns `Err` matching the pattern |
| `++>>` / `>>++` | (fork / join node, FLW-NRM-08) | - | - | yes | scatter / barrier |

- **FLW-SYN-07** [norm] `-::-` and `<=>>` are accepted in addition to the engine's original token list; they are the collision-free spellings that the library's collision audit (library Section 3.1) already names for the undirected structural edge and the thick bidirectional edge. Diag: none.
- **FLW-SYN-08** [error] The `x::x` operator MUST target a stage that declares `on_cancel`; the `o::o` operator MUST be matched by an ack-producing target. A violation is a port/contract mismatch. Diag: `ERR_FPE_PORT_MISMATCH`.
- **FLW-SYN-09** [error] `-.->>` edges MUST target an idempotent consumer: the target is annotated `@idempotent`, or is a `$mirror_node`, `$chan` sink or telemetry stage. Diag: `ERR_FPE_PORT_MISMATCH` (the dropped-item contract of the port is violated).
- **FLW-SYN-10** [error] A `-!>[Err]` edge's `ErrPattern` MUST name an error type or enum variant in scope; `-!>[Err:node]` names the handler explicitly, otherwise the edge targets the next node of the chain. Diag: `ERR_FPE_PORT_MISMATCH`.

## 2.5 Node forms, labels and shapes
Native shape annotations are `@shape("<Mermaid bracket form>")` (for example `@shape("[Fetch]")`, `@shape("([Done])")`) or `@<short name>("label")` using a v11 short name (table below). Labels are display text: they never influence execution and never form identity (FLW-IDN-04); the only edge text with an execution effect is the `bind` list of FLW-CODE-30, which is stored as an edge attribute and not as a label. The table fixes the *kind* a shape implies when no explicit kind is given; execution lowering ignores the shape except where this table says so.

| Mermaid classic form | v11 short name (aliases) | `FlowShape` | Default `NodeKind` | Note |
| :--- | :--- | :--- | :--- | :--- |
| `id[text]` | `rect` (`proc`, `process`, `rectangle`) | `Rect` | `process` | |
| `id(text)` | `rounded` (`event`) | `Rounded` | `process` | |
| `id([text])` | `stadium` (`terminal`, `pill`) | `Stadium` | `start` if no in-edge, `end` if no out-edge, else `process` | terminal |
| `id[[text]]` | `fr-rect` (`subprocess`, `subroutine`, `framed-rectangle`) | `Subroutine` | `subroutine` | |
| `id[(text)]` | `cyl` (`db`, `database`, `cylinder`) | `Cylinder` | `io` | storage node |
| `id((text))` | `circle` (`circ`) | `Circle` | `process` (junction) | |
| `id(((text)))` | `dbl-circ` (`double-circle`) | `DoubleCircle` | `end` | stop |
| `id>text]` | `odd` (`flag`, `paper-tape`) | `Asymmetric` | `wait-event` when it has an `@event` annotation, else `process` | event emission |
| `id{text}` | `diam` (`decision`, `question`) | `Diamond` | `decision` | |
| `id{{text}}` | `hex` (`hexagon`, `prepare`) | `Hexagon` | `loop` header when it owns a `<<-`, else `process`; with a fenced body (`id{{``` ... ```}}`) kind `code` (FLW-CODE-01) | |
| `id[/text/]` | `lean-r` (`in-out`) | `ParallelogramRight` | `io` (ingress) | |
| `id[\text\]` | `lean-l` (`out-in`) | `ParallelogramLeft` | `io` (egress) | |
| `id[/text\]` | `trap-b` (`priority`) | `TrapezoidTop` | `wait-event` (human `$gate`) | |
| `id[\text/]` | `trap-t` (`manual`) | `TrapezoidBottom` | `process` (fan-in / `$defer` cleanup) | |
| `@{ shape: fork }` / `join` | `fork` | `ForkJoinBar` | `fork` or `join` by in/out degree | |
| `@{ shape: hourglass }` | `hourglass` (`collate`) | `Hourglass` | `join` (synchronise) | |
| `@{ shape: delay }` | `delay` | `DelayHalfRound` | `wait-event` (timer) | |
| `@{ shape: sm-circ }` / `f-circ` / `fr-circ` | `sm-circ` (`start`), `f-circ` (`junction`), `fr-circ` (`stop`) | `SmallCircle` / `FramedCircle` | `start` / `process` / `end` | |
| `@{ shape: bolt }` | `bolt` (`com-link`) | `Bolt` | `wait-event` (interrupt) | |
| other v11 shapes | `doc docs lin-doc tag-doc st-rect div-rect win-pane notch-rect notch-pent sl-rect tri flip-tri bow-rect h-cyl lin-cyl curv-trap brace brace-r braces text icon image` and the aliases of engine Section 3.4.2 | see library `FlowShape` | `process` (documents, storage and annotations: `io` for `doc*`, `*cyl`, `bow-rect`, `curv-trap`; `braces` family are comments and produce no node) | `st-rect` is a multiple-process: it lowers to a `$worker_pool` stage (FLW-PL-12) |

- **FLW-SYN-11** [error] An unknown short name MUST produce a did-you-mean suggestion computed with Damerau-Levenshtein distance `<= 2` over this table. Diag: `ERR_FPE_UNKNOWN_SHAPE` (`FPE-E002`).
- **FLW-SYN-12** [warn] `NodeShape` is used only by layout and render back-ends; a shape whose default kind contradicts an explicit annotation kind (for example a `diam` carrying `@stage` with a body that never branches) is a lint, and the explicit annotation wins. Diag: none (lint).
- **FLW-SYN-13** [norm] A `diam` / `decision` node becomes a decision node only if it has two or more outgoing edges (or one guarded edge plus `else`); a diamond with one out-edge is a `process` with a lint. Diag: none (lint).

## 2.6 Subgraphs (clusters)
- **FLW-SYN-14** [norm] `subgraph id [Title] ... end` (Mermaid) and `$subgraph: id { ... }` (native) declare a *cluster*: a named set of nodes and nested clusters. A cluster is a grouping and layout entity; it is also a lexical scope for `$defer`/RAII (Section 4.8) when it is a native `$subgraph`/`$for`/`$try`. Clusters nest up to `max_subgraph_depth = 64`. Diag: `ERR_FPE_NESTING_TOO_DEEP` when exceeded.
- **FLW-SYN-15** [norm] An edge whose end is a cluster id is *expanded* (FLW-NRM-04): an edge into a cluster targets the cluster's unique entry node, an edge out of it leaves from the cluster's exit nodes; a cluster without a unique entry (or, for a source end, without any exit) makes the edge illegal in executable modes and a layout-only edge to the cluster border in `DisplayOnly`. Diag: `ERR_FPE_NO_ENTRY` (executable modes).
- **FLW-SYN-16** [norm] A per-cluster `direction` is honoured by layout only when no node inside the cluster is linked to a node outside it (same rule as Mermaid); otherwise the graph direction applies and the lint `FLW-LINT-direction-ignored` is emitted. Diag: none (lint).

## 2.7 Annotations that bind a node to `$pl`, `$ppl` and `$tc`
Annotations are `@name(args)` attributes after a node id (the same attribute spelling as `@inline`, `@unroll`, `@error_band` in the conventions). The vocabulary below is new to the flowchart subsystem and is `PENDING CONVENTION (R3-FLW-01)`; the semantics are fixed by this rule book. In Mermaid text they are written as classes with the reserved prefix `vt_` (`A:::vt_stage_nano`, `classDef vt_tc_p0`), because Mermaid has no attribute syntax.

| Annotation | Mermaid class form | Args | Binds | Effect |
| :--- | :--- | :--- | :--- | :--- |
| `@stage("NAME", tier: nano)` | `vt_stage_<tier>` | name (string, default: node id), `tier` in `pico micro nano routine fn`, `latch: bool` (default true), `width: INT` (default 1) | node -> `$pl` stage | forces a stage boundary (disables fusion across it), sets routine tier and lane width (FLW-PL-04/05/12) |
| `@ppl_stage("NAME", tier: routine)` | `vt_ppl_stage` | name, `tier`, `microbatch_boundary: bool` | node -> `$ppl` stage | stage boundary of the pipeline-parallel partition (FLW-PPL-20) |
| `@tc(p0)` | `vt_tc_p0`, `vt_tc_p1`, `vt_tc_p2` | lane in `p0 p1 p2`; optional `high: 85%`, `low: 30%` | node -> `$tc` policy | selects the priority lane of the stage's items and optional watermarks (FLW-PL-22) |
| `@checkpoint(policy: "selective")` | `vt_checkpoint` | `policy` in `full`, `selective`, `recompute`; `to: "tier5_storage"` | node kind `checkpoint` | durable resume point in `$pl` (FLW-EXE-14), activation-checkpoint boundary in `$ppl` (FLW-PPL-14) |
| `@stop_grad` | `vt_stop_grad` | none | node kind `stop-grad` | identity forward, zero VJP (FLW-PPL-12) |
| `@event("NAME")` | `vt_event` | event name | node kind `wait-event` | node parks until the named event / `$handle` / `$chan` message (FLW-PL-17) |
| `@idempotent` | `vt_idempotent` | none | node | permits being target of `-.->>` and of `ImmediateCut` re-issue |
| `@bounded_by(n)` | `vt_bounded_by_<n>` | positive integer | branch entry / loop | declares an iteration bound; suppresses `FPE-E013` false positives (FLW-VAL-18) |
| `@region(pl)` / `@region(ppl)` | `vt_region_pl`, `vt_region_ppl` | region tag | node or cluster | explicit region for mixed graphs (FLW-MIX-01) |
| `@code(kind: callable, entry: "f", life: run, join: dict, region: ppl)` | `vt_code_<kind>` | `kind` in `statement callable definition state subpipeline`; `entry` string; `life` in `object run`; `join` in `merge tuple dict`; `region` in `pl ppl` | code node | explicit kind and port policy of a code node (FLW-CODE-19, 21, 35, 43, 56); legal only on a code node |
| `@class("a", "b")`, `@style("fill:#f9f")` | `:::a` / `classDef` | names / CSS-like text | node | display styling; no execution effect |
| `@shape("...")`, `@<short>("label")` | classic bracket / `@{ shape }` | see 2.5 | node | shape |

- **FLW-ANN-01** [error] An annotation MUST be one of the table's names with arguments of the listed types; an unknown annotation name, a wrong argument type, a `tier` outside the five tiers, a lane outside `p0 p1 p2`, a `width < 1`, or a Mermaid class with the reserved prefix `vt_` that matches no row is rejected. Annotations without the `vt_` prefix are display classes. Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`).
- **FLW-ANN-02** [error] A node MUST NOT carry both `@stage` and `@ppl_stage`, nor `@stage` inside a region that is `ppl` (and vice versa) unless the region tag says otherwise (FLW-MIX-02). Diag: `ERR_FPE_REGION_MIX` (`E1-927000003`).
- **FLW-ANN-03** [error] Two nodes MUST NOT declare the same stage name inside one container, and a stage name MUST be a valid Vetra string label. Diag: `ERR_FPE_DUP_NODE_ID`.
- **FLW-ANN-04** [error] `@stop_grad` and `@ppl_stage` are legal only in `ParamPipeline`; `@checkpoint` is legal in `FullPipeline` and `ParamPipeline`; `@tc` and `@stage` only in `FullPipeline` (and `@tc` in `ParamPipeline` for host-side input staging). Elsewhere the annotation is rejected in executable modes and ignored with a lint in `DisplayOnly`. Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`).
- **FLW-ANN-06** [error] A node carrying `@checkpoint` or `@stop_grad` MUST be a body-less marker node (`$node: ck @checkpoint(policy: "full");`): such a node has exactly one in-edge and one out-edge, forwards its payload unchanged, and MUST NOT have a body, a label expression, input bindings or any other annotation than `@class`/`@style`. Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`).
- **FLW-ANN-05** [norm] Annotations never alter well-formedness: removing every annotation from a valid graph MUST leave a graph that still passes Section 4 (lowering defaults replace the annotations). Diag: none.

## 2.8 The supported Mermaid subset
`MermaidStrict` accepts exactly the Mermaid 11.x flowchart language of engine Section 3.4 (the tables there are normative for shapes, links, subgraphs, styling, interaction and limits). The complete grammar:

```ebnf
MermaidBlock   ::= Frontmatter? Directive* Header NL MStmt* ;
Frontmatter    ::= "---" NL ( YamlLine NL )* "---" NL ;
Directive      ::= "%%{" JsonObject "}%%" NL ;
Header         ::= ( "flowchart" | "graph" | "flowchart-elk" ) ( Direction )? ;
Direction      ::= "TB" | "TD" | "BT" | "RL" | "LR" ;
MStmt          ::= ( MChain | Subgraph | StyleStmt | ClassDefStmt | ClassStmt | ClickStmt
                   | LinkStyleStmt | DirectionStmt | AccStmt | EdgeAttrStmt ) ( NL | ";" ) | Comment ;
MChain         ::= MGroup ( MLink MGroup )* ;
MGroup         ::= MNode ( "&" MNode )* ;
MNode          ::= MId ( MShape | AttrShape )? ( ":::" MId )* ;
MShape         ::= "[" Text "]" | "(" Text ")" | "([" Text "])" | "[[" Text "]]" | "[(" Text ")]"
                 | "((" Text "))" | "(((" Text ")))" | ">" Text "]" | "{" Text "}" | "{{" Text "}}"
                 | "[/" Text "/]" | "[\" Text "\]" | "[/" Text "\]" | "[\" Text "/]" ;
AttrShape      ::= "@{" KeyValue ( "," KeyValue )* "}" ;
KeyValue       ::= ( "shape" | "label" | "icon" | "form" | "pos" | "h" | "w" | "constraint" ) ":" ( STRING | NUMBER | IDENT ) ;
MLink          ::= EdgeId? ( Arrow | Arrow "|" Text "|" | LabelledArrow ) ;
EdgeId         ::= IDENT "@" ;
Arrow          ::= LeftHead? Stem RightHead? ;
LeftHead       ::= "<" | "o" | "x" ;
RightHead      ::= ">" | "o" | "x" ;
Stem           ::= "-"{2,} | "="{2,} | "-." "."* "-" | "~~~" ;
LabelledArrow  ::= ( "--" Text ( "-->" | "---" ) ) | ( "==" Text ( "==>" | "===" ) ) | ( "-." Text ( ".->" | ".-" ) ) ;
Subgraph       ::= "subgraph" MId ( "[" Text "]" )? NL MStmt* "end" ;
StyleStmt      ::= "style" MId StyleList ;
ClassDefStmt   ::= "classDef" ( MId ( "," MId )* | "default" ) StyleList ;
ClassStmt      ::= "class" MId ( "," MId )* MId ;
ClickStmt      ::= "click" MId ( "call" IDENT "(" ")" | "href" STRING | IDENT ) ( STRING )? ( "_blank" | "_self" | "_parent" | "_top" )? ;
LinkStyleStmt  ::= "linkStyle" ( INT ( "," INT )* | "default" ) StyleList ;
EdgeAttrStmt   ::= IDENT "@{" KeyValueAny ( "," KeyValueAny )* "}" ;
DirectionStmt  ::= "direction" Direction ;
AccStmt        ::= ( "accTitle" ":" Text ) | ( "accDescr" ":" Text ) | ( "accDescr" "{" Text "}" ) ;
```

- **FLW-MER-01** [error] Anything outside the subset (another Mermaid diagram type such as `sequenceDiagram`, `stateDiagram`, `classDiagram`, an unknown statement, an unknown `@{ }` key, an HTML tag other than `<br/>`, `<b>`, `<i>`) MUST be rejected, never ignored. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE`.
- **FLW-MER-02** [error] Mermaid text is lexed and parsed with `MermaidStrict` rules even inside a `$mermaid` island; native operators inside it are foreign tokens (FLW-LEX-01). Diag: `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN`.
- **FLW-MER-03** [norm] Configuration precedence: YAML frontmatter < `%%{init: ...}%%` directive (the directive wins). Honoured keys: `title`, `config.theme`, `config.layout` (`dagre`, `elk`), `config.flowchart.{curve, nodeSpacing(50), rankSpacing(50), padding(15), wrappingWidth(200), htmlLabels(ignored), defaultRenderer}`; numeric spacings outside `0..2000` are rejected; `securityLevel: "loose"` is ignored. Diag: `ERR_FPE_UNCLOSED_SHAPE` (`FPE-E002`, malformed/out-of-range configuration value).
- **FLW-MER-04** [norm] Link semantics: `-->`, `---`, `==>`, `===`, `-.->`, `-.-`, `--o`, `--x`, `o--o`, `x--x`, `<-->`, `<==>`, `o-.-x` and every left/right head combination map to `LinkKind` + heads per library Section 2.4; extra dashes/dots/equals add `rank_span = len - 2 + 1`; `~~~` is invisible and yields no runtime edge; `A ---oB` parses as `A --- oB` (node `oB`, the Mermaid rule) with a hint to add a space. Diag: none.
- **FLW-MER-05** [norm] `&` groups expand in the cartesian order: `A & B --> C & D` yields edges `A->C, A->D, B->C, B->D` (left group major, right group minor, each in written order); the expansion is bounded by `max_group_expansion = 4096` per statement. Diag: `ERR_FPE_INPUT_TOO_LARGE` when exceeded.
- **FLW-MER-06** [norm] Mermaid edge ids (`e1@-->`) and `linkStyle` indices: an edge id MUST be unique; `linkStyle N` addresses the N-th edge in declaration order (0-based, after `&` expansion, invisible links included); an out-of-range index is a warning. Diag: `ERR_FPE_DUP_NODE_ID` for a duplicate edge id (name-collision class); warning lint for an out-of-range index.
- **FLW-MER-07** [error] `click`: callbacks are never executed from Mermaid input; `click A call f()` becomes an explicit `$bind` lookup (`ClickAction::Callback`), and `href` accepts only `http`, `https`, `mailto` and relative paths; `javascript:`, `data:` and `vbscript:` MUST be rejected (library: dropped with warning `W_FC_UNSAFE_URL` outside strict mode). Diag: `ERR_FPE_UNSAFE_URL`.
- **FLW-MER-08** [norm] Lowering a Mermaid graph to an executable mode requires bindings: every node id with no `$bind` entry in `compile_from_mermaid(..., $bind)` is a stub. In `FullPipeline`/`ParamPipeline` a missing binding is an error; in `DisplayOnly`/`LightweightExec` it is a lint. Diag: `ERR_FCL_BIND_MISSING` (`E9677`); `ERR_FCL_BIND_TYPE_MISMATCH` (`E9678`) when the bound function's signature does not fit the node's ports.
- **FLW-MER-09** [norm] A bidirectional Mermaid link (`<-->`, `o--o`, `x--x`) lowers to two opposite edges that MUST form a legal bounded cycle (FLW-VAL-12) in executable modes; in `DisplayOnly` cycles are legal and purely visual. Diag: `ERR_FPE_UNGUARDED_CYCLE` (executable modes).
- **FLW-MER-10** [norm] Mermaid round trip: `parse -> to_mermaid -> parse` MUST be a fixed point on the IR (node/edge sets, labels, shapes, clusters, styles, trivia unless `strip_trivia`). Native-only constructs (`$switch_group`, `-!>`, annotations) print as annotated subgraphs and `%%` comments that the parser recognises and restores. Diag: none.

## 2.9 Graphviz DOT
- **FLW-DOT-01** [error] DOT is an *export-only* format: `to_dot()` produces it, no parser accepts it (DOT has shapes and rank hints but no flowchart semantics). Feeding DOT text (`digraph`, `graph {`, `strict digraph`) to any dialect MUST be rejected with a hint to use `FlowchartInterop` or Mermaid. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE`.
- **FLW-DOT-02** [norm] DOT export mapping (library Section 8A.4 is the shape table): `rankdir` from `FlowDirection` (`TB`, `BT`, `LR`, `RL`); clusters -> `subgraph cluster_<id>`; `Dotted` -> `style=dashed`; `Thick` -> `penwidth=3`; `Invisible` -> `style=invis`; `OpenCircle` -> `arrowhead=odot`; `Cross` -> `arrowhead=tee`; node ids are the IR ids quoted; output is deterministic (ids and edges in IR order, no timestamps); DOT text is shown in ` ```text ` fences. Diag: `ERR_FPE_RENDER_TARGET` when the target cannot express the graph.

## 2.10 Lexical and syntax error recovery
- **FLW-REC-01** [norm] Panic-mode recovery: after a syntax error the parser records the diagnostic and skips to the next synchronisation token (`;`, LF, `}`, or `end` in Mermaid), then resumes, so one error never suppresses later diagnostics. Diag: the diagnostic of the error that triggered recovery.
- **FLW-REC-02** [norm] `recovery_budget = 1000` panic-skips per unit; after the budget the parser stops and returns the diagnostics collected so far with the graph built so far. Diag: none.
- **FLW-REC-03** [norm] A node whose island code is unbalanced or unparsable is kept as an *error node* (kind `error`, flag `broken: true`, original span preserved) so tooling still sees the graph; the engine resynchronises on the next node terminator. Diag: the diagnostic of the island error.
- **FLW-REC-04** [norm] Recovery never invents edges or nodes beyond the error node, never changes the dialect, and never turns an error into a warning; the unit is *not executable* while any error diagnostic exists (the graph IR may still be rendered). Diag: none.
- **FLW-REC-05** [norm] The IDE-safe guarantee: for every prefix and every single-character edit of a valid unit the parser terminates in `O(n)` time and returns a graph plus diagnostics (no panic, no unbounded allocation); this is a `$fuzz` target (Section 10.4). Diag: none.

---

# 3. SEMANTIC MODEL

## 3.1 The graph IR
The result of parsing (after the desugaring of Section 3.5) is one `FlowchartGraph`: an immutable, arena-allocated, `Send + Sync` value. Its serialised form is the JSON IR (`to_json_ir()` / `from_json_ir()`), shown here with every normative field. The engine's illustrative sample (engine Section 6.4.3) is a subset of this schema.

```json
{
  "version": 1,
  "rules": "FLW-1",
  "dialect": "NativeCollisionFree",
  "mode": "FullPipeline",
  "name": "ingest_flow",
  "direction": "LR",
  "cycle_policy": "RequireMaxItersGuard",
  "nodes": [
    {"id": "fetch", "label": "Fetch", "kind": "process", "lib_kind": "exec", "shape": "rect",
     "parent": null, "region": "pl", "tier": "micro_routine", "max_iters": 0,
     "bind": {"stage": "fetch", "tc": "p1"}, "annotations": ["stage"],
     "in_ports":  [{"name": "url", "type_name": "str", "ownership": "$value", "is_required": true}],
     "out_ports": [{"name": "body", "type_name": "Bytes", "ownership": "$own", "is_required": true}],
     "classes": [], "broken": false,
     "span": {"line": 4, "col": 5, "len": 61}}
  ],
  "edges": [
    {"id": "e0", "from": "fetch", "to": "parse", "kind": "standard", "left_head": "none", "right_head": "arrow",
     "label": null, "guard": null, "variant": null, "error": null, "rank_span": 1, "back": false,
     "attrs": {}, "span": {"line": 12, "col": 5, "len": 12}}
  ],
  "clusters": [],
  "switch_groups": [],
  "styles": {"classes": {}, "link_styles": []},
  "bindings": {},
  "diagnostics": []
}
```

| Field | Type | Meaning |
| :--- | :--- | :--- |
| `version` | int | IR schema version (`1`); unknown version -> `ERR_FCL_JSON_IR_VERSION` (`E9682`) in `from_json_ir` |
| `rules` | str | rule-book version (`FLW-SCP-01`) |
| `dialect` | enum | `SimpleFlow`, `NativeCollisionFree`, `MermaidStrict`, `Hybrid` (library `DialectMode`; the library's enum gains the `SimpleFlow` member) |
| `mode` | enum | `FlowchartMode` |
| `nodes[].kind` | enum | one of the 14 `NodeKind` values of Section 3.2 (`code` is the 14th, FLW-CODE-17) |
| `nodes[].lib_kind` | str | the library's fine-grained `FlowNode.$kind` (`exec`, `if`, `match`, `for`, `while`, `loop`, `par_for`, `switch`, `label`, `jump`, `subflow`, `gate`, `scatter`, `join`, `try`, `catch`, `retry`, `saga`, `dlq`, `mirror`, `ret`, plus `checkpoint`, `stop_grad`) |
| `nodes[].region` | enum | `pl`, `ppl` or `none` (display only) |
| `nodes[].tier` | enum | routine tier of the stage this node is lowered to |
| `nodes[].bind` | object | resolved annotation bindings (`stage`, `ppl_stage`, `tc`, `checkpoint`, `event`) |
| `edges[].kind` | enum | `standard`, `thick`, `dotted`, `invisible`, `open`, `event_circle`, `fault_cross`, `error_detour`, `loop_back_edge` (snake-case of `LinkKind`; the engine sample's `forward` is the alias of `standard`) |
| `edges[].back` | bool | `true` for a loop back edge (explicit `<<-` or a back edge found by DFS of a declared loop) |
| `clusters[]` | array | `{id, title, direction, node_ids, child_clusters, is_isolated_scope, region}` |
| `switch_groups[]` | array | library `SwitchGroup` |
| `diagnostics[]` | array | diagnostics of Section 1.3 |

- **FLW-IR-01** [norm] Required node fields: `id`, `kind`, `shape`, `span`; required edge fields: `id`, `from`, `to`, `kind`, `span`; every other field has the default shown in the sample. `from_json_ir` MUST reject an IR with a missing required field, a dangling `from`/`to`, an unknown enum string, or a duplicate node/edge/cluster id. Diag: `ERR_FCL_JSON_IR_VERSION` (`E9682`) for version/field-set mismatch; `ERR_FCL_INTERNAL` (`E9689`) is NEVER used for malformed input.
- **FLW-IR-02** [norm] The JSON writer emits object keys in alphabetical order, arrays in IR order, integers without exponent and floats with the shortest round-trip form, so the IR is diff-able and content-addressable. The engine sample lists keys in reading order for readability only. Diag: none.
- **FLW-IR-03** [norm] `span` is `{line, col, len}` in original-byte coordinates (1-based line and column, column counted in bytes). A node built by the builder API has `span = null`. Diag: none.
- **FLW-IR-04** [norm] Version bumps are additive: a reader MUST ignore unknown fields; a writer MUST NOT remove or retype a field within version 1. Diag: none.
- **FLW-IR-05** [norm] `to_json_ir(); from_json_ir()` is the identity on the IR (round-trip invariant, Section 10.4), including `diagnostics` and `span`. Diag: none.

**Code node and edge fields (Section 13).** A node of `kind: code` carries, in addition to the fields above: `code {text, fence, form, info}` (verbatim block, LF-normalised; `form` is `block` or `inline`), `code_kind` (`statement`, `callable`, `definition`, `state`, `subpipeline`), `ports {in: [FlowPort + default], out: [FlowPort]}`, `defs [str]` (hoisted definition names), `effects [str]`, `life`, `join`, `region`, `entry`, `source_hash` (xxh3-128 of the normalised token stream) and `parallel_class` (`safe`, `stage_only`, `serial`, FLW-CLONE-10). An edge into a code node carries `bind` (the parsed `bind` list or null) and `bindings [{dst, src, mode}]` with `mode` in `label`, `name`, `position`, `scope`, `default`. Example:

```json
{"id": "fee", "kind": "code", "lib_kind": "code", "shape": "hex", "code_kind": "callable", "region": "pl",
 "code": {"text": "$fn: \"fee\"(u64 amount, u32 rate_bps) -> u64 { $ret amount * rate_bps / 10000; }", "fence": 3, "form": "block", "info": "vetra"},
 "ports": {"in": [{"name": "amount", "type_name": "u64", "ownership": "$value", "is_required": true},
                  {"name": "rate_bps", "type_name": "u32", "ownership": "$value", "is_required": true}],
           "out": [{"name": "ret", "type_name": "u64", "ownership": "$value", "is_required": true}]},
 "defs": [], "effects": ["pure"], "entry": "fee", "parallel_class": "safe"}
```

## 3.2 Node kinds

| `NodeKind` | `lib_kind` values | Native syntax | Mermaid default shape | In ports | Out ports | `$pl` target | `$ppl` target |
| :--- | :--- | :--- | :--- | :-: | :-: | :--- | :--- |
| `start` | `exec` with entry flag | first node / `@entry` stage | `stadium`, `sm-circ` | 0 | 1 | stage 0 (item source) | graph input (`$preg` argument) |
| `end` | `ret` | `$ret(...)`, last node | `dbl-circ`, `fr-circ` | n (merge) | 0 | retire / `$rob_retire` | graph output (loss / logits) |
| `process` | `exec`, `mirror`, `label` | `$node:`, `@id`, `@id { ... }` | `rect`, `rounded` | n | 1 | `$stage` | `$stage` (pure differentiable op) |
| `decision` | `if`, `match`, `switch` | `$if`, `$match`, `$switch`, `{ }` | `diam` | 1 | >= 2 | `$cl` branch table / `$if` | static prune or predicated select |
| `io` | `exec` with io flag | `[/ /]`, `[\ \]`, `[( )]` shapes | `lean-r`, `lean-l`, `cyl`, `doc` | 1 | 1 | `$chan`/storage stage (ASYNC) | host input staging only |
| `subroutine` | `subflow` | `$subflow: id <- call(...)` | `fr-rect` | n | 1 | nested `$pl` call or fused body | nested `$ppl` sub-block (inlined) |
| `fork` | `scatter` | `++>>` | `fork` bar | 1 | k >= 2 | `$worker_pool` scatter (`||>`) | static fan-out (MoE dispatch) |
| `join` | `join` | `>>++`, `$join(...)` | `fork`/`hourglass` | k | 1 | barrier + `$rob` ordered commit | static combine (sum / concat / weighted) |
| `loop` | `for`, `while`, `until`, `loop`, `par_for` | loop blocks, `<<-` with header | `hex` | 1 + back | 1 + exit | bounded loop controller or unroll | `$parray` static unroll only |
| `wait-event` | `gate` | `$gate`, `@event(...)` | `trap-b`, `delay`, `bolt`, `odd` | 1 | 1 (+ timeout) | `$await` suspension | not allowed |
| `error` | `try`, `catch`, `retry`, `saga`, `dlq` | `$try`, `-!>`, `$retry`, `$saga_rollback` | `dbl-circ` | 1 | 0..1 | landing pad / `$recover` boundary / saga cursor | abort only (step failure) |
| `checkpoint` | `checkpoint` | `@checkpoint(...)` | `win-pane` | 1 | 1 | durable resume point | activation-checkpoint boundary |
| `stop-grad` | `stop_grad` | `@stop_grad` | `hourglass`-class `vt_stop_grad` | 1 | 1 | not allowed | identity forward, zero VJP |
| `code` | `code` | `@id{{``` ... ```}}`, `$node: id {{``` ... ```}}` | `hex` with a fenced body | n (bound inputs) | n (exports + `ret`) | stage method, hoisted definition, object field or nested stage group (`code_kind`, Section 13.2) | pure stage method, `$static`/parametric field or hoisted module (Section 13.4) |

(The IR strings are `wait_event` and `stop_grad`; the hyphen is typographic.)

- **FLW-KND-01** [norm] Every node has exactly one `NodeKind`. The kind is assigned in this order: explicit native construct (`$if`, `$gate`, ...) > a fenced code body (`code`, FLW-CODE-01) > annotation (`@checkpoint`, `@stop_grad`, `@event`) > operator (`++>>` creates `fork`, `>>++` creates `join`) > the shape default of Section 2.5 > `process`. Diag: none.
- **FLW-KND-02** [error] Port arities of the table MUST hold after desugaring: a `decision` has one in-port and at least two out-ports (labelled, FLW-VAL-20), a `fork` has exactly one in-edge and at least two out-edges, a `join` has at least two in-edges and exactly one out-edge, a `start` has no in-edge, an `end` has no out-edge (an `end` MAY have several in-edges, which merge the arms of decisions, and `-!>` in-edges), a `checkpoint` / `stop-grad` has exactly one in and one out edge. Diag: `ERR_FPE_PORT_MISMATCH`.
- **FLW-KND-03** [error] Kind legality per region and mode: `wait-event`, `io` (other than host input staging), `error` nodes other than a terminal abort, `$switch_group`, `$mirror_node`, `-.->>` edges and `$jump` across regions are not allowed in a `ppl` region; `stop-grad` is not allowed in a `pl` region; `fork`/`join` in a `ppl` region require static arity (FLW-PPL-10). Diag: `ERR_FPE_REGION_MIX` (`E1-927000003`); a `ppl` violation caused by a mutable runtime value is `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`).
- **FLW-KND-04** [norm] Ports carry `FlowPort {name, type_name, ownership, is_required}`; `ownership` is one of `$own`, `$ref`, `$mut_ref`, `$value`. The out-port type of a node is its declared return type, or the type of the last expression of its body; an unbound stub has port type `Any` until bound. Diag: none.

## 3.3 Edge kinds
The edge kinds are the `LinkKind` of the library (Section 2.4 table). Three further classifications are derived by the validator and stored in `attrs`:

| Class | Definition | Used by |
| :--- | :--- | :--- |
| *forward* | edge not on any cycle after loop identification | topological order (FLW-DET-05) |
| *back* | the closing edge of a declared loop (`<<-`, or the loop-header edge of `$for`/`$while`/...) | cycle rules (4.3), unroll (FLW-PL-15) |
| *data-carrying* | edge whose source out-port has a non-`void` type | payload rules (4.5), gradient edges (5.3) |

- **FLW-KND-05** [norm] Edge kind semantics are fixed: `Invisible` and `Open` edges are *layout-only*: they are not control flow, not counted by SCC, not lowered, not validated for ports, and never appear in a `$stmac`. `Dotted` is best-effort control+data with `drop_oldest` backpressure. `Thick` equals `Standard` plus the `$p0` lane. `EventCircle`/`FaultCross` are acknowledge/cancel edges. `ErrorDetour` is control+data of the error value. `LoopBackEdge` is a back edge. Diag: none.

## 3.4 Identity and scoping

- **FLW-IDN-01** [error] Node ids, cluster ids and (when present) stage names share one namespace per graph and MUST be unique within it; ids are case-sensitive. Redeclaring an id with the same label and shape (and the same kind and annotations) is a no-op merge (FLW-IDN-03); otherwise it is a collision. Diag: `ERR_FPE_DUP_NODE_ID` (`FPE-E012`).
- **FLW-IDN-02** [norm] A node first mentioned in an edge without a declaration (`A --> B`, `@a ->> @b`) is declared implicitly: label = id, shape `rect`, kind `process`, port type `Any` (an unbound stub, FLW-MER-08). A later explicit declaration refines the implicit one and is not a collision. Diag: none.
- **FLW-IDN-03** [norm] Merge rule for repeated declarations: same label + shape + kind -> merge; a refinement that only adds an annotation, class or body to an implicit declaration -> merge; anything else -> collision (FLW-IDN-01). Diag: `ERR_FPE_DUP_NODE_ID`.
- **FLW-IDN-04** [norm] Identity is the id only: labels, shapes, classes, styles, spans and annotations are attributes. Two graphs are *isomorphic as flowcharts* when there is a bijection of ids preserving edge kinds, guards, variants and node kinds; layout and styling never take part. Diag: none.
- **FLW-IDN-05** [norm] Edge ids are `e<k>` with `k` the 0-based ordinal of the edge in declaration order after chain, group and cluster expansion (FLW-NRM-02..04); an explicit Mermaid edge id (`e1@-->`) replaces the generated id and MUST NOT equal another edge's id or a generated id `e<k>` of a different edge. Diag: `ERR_FPE_DUP_NODE_ID`.
- **FLW-IDN-06** [norm] Synthesised ids: anonymous nodes `_n<k>`, fork nodes `fork_<k>`, join nodes `join_<k>` (`k` = ordinal of the first source mention), implicit start `start_0`, terminal `$ret` nodes `end_<k>` (`k` = ordinal of the `$ret` mention, also used for an implicit end), loop headers `<loop id>`. Synthesised ids MUST NOT collide with user ids; a user id of the form `_n<digits>`, `fork_<digits>`, `join_<digits>`, `start_0`, `end_<digits>` is reserved. Diag: `ERR_FPE_DUP_NODE_ID`.
- **FLW-IDN-07** [norm] Lexical scoping: variables declared in a node body are scoped to the innermost enclosing native `$subgraph`, `$for`/`$while`/`$until`/`$loop`/`$par_for`, `$try`, `$variant` or the node itself; `$pass` bindings are scoped to the whole container. A name resolves innermost-first; shadowing a `$pass` binding is a lint. Node and cluster *ids* are not lexically scoped: they are global to the graph (as in Mermaid). Diag: none (lint for shadowing).
- **FLW-IDN-08** [norm] A cluster's `is_isolated_scope` is `true` exactly for native `$subgraph`, `$variant` and `$try` clusters (they open a variable and RAII scope); Mermaid `subgraph` clusters are not isolated scopes. Diag: none.
- **FLW-IDN-09** [norm] Names derived by lowering are deterministic functions of ids: `$pl` stage name = node id (or `@stage` name, or `<first id>` of a fused stage), latch name `<StageA>_<StageB>` (non-alphanumerics replaced by `_`), `$stmac` state struct `$state_<flow>_<id>` and state machine name `<flow>_fsm` (all lowercase snake case); a derived name that collides with another derived name is made unique by the suffix `_<k>` in declaration order. Diag: none.

## 3.5 Desugaring (normalisation) passes
- **FLW-NRM-01** [norm] The normalisation passes run in this fixed order and nowhere else: N1 chain expansion, N2 group expansion, N3 cluster-edge expansion, N4 bidirectional split, N5 layout-only edge extraction, N6 control-node desugaring, N7 fork/join node creation, N8 loop identification, N9 error-region desugaring, N10 switch-group desugaring, N11 implicit start/end, N12 canonical ordering. Passes are pure and idempotent. Diag: none.
- **FLW-NRM-02** [norm] N1: `A op B op C` becomes edges `A op B` and `B op C` (FLW-SYN-03); each edge carries the `LinkKind`, guard, label, variant and error pattern of its operator. Diag: none.
- **FLW-NRM-03** [norm] N2: groups expand cartesian-major-left: for `(A, B) op (C, D)` the edges are `A->C, A->D, B->C, B->D`; `RangeGroup` members expand in ascending index order; Mermaid `&` follows FLW-MER-05. Diag: `ERR_FPE_INPUT_TOO_LARGE` over 4096 edges per statement.
- **FLW-NRM-04** [norm] N3: an edge into cluster `S` is retargeted to the entry node of `S` (the unique node of `S` with no predecessor inside `S`), an edge out of `S` is replaced by one edge per exit node of `S` (no successor inside `S`) in declaration order; the original cluster edge is kept as a `display` edge for layout. Diag: `ERR_FPE_NO_ENTRY` when `S` has no unique entry in an executable mode.
- **FLW-NRM-05** [norm] N4: `A <<->> B` becomes edges `A->B` and `B->A` (the second marked `back` if it closes the loop opened by a declared loop header, otherwise both are plain edges and the SCC rule decides); `<=>>`, Mermaid `<-->`, `o--o`, `x--x` likewise with their kinds. Diag: `ERR_FPE_UNGUARDED_CYCLE` when the pair is not a legal bounded cycle.
- **FLW-NRM-06** [norm] N5: `Invisible` and `Open` edges move from the control graph to the `layout_constraints` list in IR order. Diag: none.
- **FLW-NRM-07** [norm] N6: `$if`/`$match`/`$switch`/`$comptime_if` and guarded chains become `decision` nodes whose out-edges are the arms in written order, each with its guard or label; `$comptime_if` is *pruned* first (the dead arm and everything reachable only through it are removed before any other validation, so it costs nothing at run time and cannot raise unreachable-node warnings); several `-?[g]->>` edges leaving one source node form one decision node in declaration order, with `-?[else]->>` as the default arm. Diag: none.
- **FLW-NRM-08** [norm] N7: each `++>>` creates a `fork` node `fork_<k>` with one out-edge per branch in written order (branch index = position), each `>>++` creates a `join` node `join_<k>` carrying its `JoinMode` (default `WaitAll`) and arity; the nearest enclosing unmatched fork is the partner (FLW-VAL-15). Diag: `ERR_FPE_UNCLOSED_SHAPE` for a malformed group (syntax); matching errors are FLW-VAL-15.
- **FLW-NRM-09** [norm] N8: loops are identified by Tarjan SCC (FLW-VAL-10). `$for`/`$while`/`$until`/`$loop`/`$par_for` blocks become a `loop` node with a body region and an exit edge; `$fc_break`/`$fc_continue` become edges to the loop's exit node / header. A `<<-` edge (or any edge whose target dominates its source inside an SCC) is marked `back: true`; its target is recorded as the *loop header* (`attrs.loop_header = true`, `attrs.max_iters = n`) without changing the header's node kind (a `hex` shape or a loop block makes it kind `loop`). Diag: none.
- **FLW-NRM-10** [norm] N9: `$try { ... } $catch(E e) { ... } $finally { ... }` becomes a try region: every node inside gets an implicit `ErrorDetour` edge to the catch entry for errors of type `E` unless an explicit `-!>` edge already handles them; `$defer` blocks are attached to the region's scope (RAII list in reverse declaration order); `$retry` becomes an `error` node with a bounded back edge (`$attempts` is its `max_iters`); `$saga_rollback` becomes an `error` node holding the reverse-topological compensation cursor. Diag: none.
- **FLW-NRM-11** [norm] N10: a `$switch_group` becomes a `decision`-like dispatch node (`lib_kind: switch`) with one `-@[group:variant]` edge per `$variant`; variants are sub-clusters; rules, weights and the drain policy are stored in `switch_groups[]`. Diag: none.
- **FLW-NRM-12** [norm] N11: if the graph has no `start` node and exactly one node with in-degree 0, that node becomes `start` (info lint "implicit entry"); if there is no `end` node and exactly one node with out-degree 0 and it is not an `error` node, it becomes `end` (info lint "implicit exit"). Otherwise nothing is invented and the validator reports. Diag: none (lint) / `ERR_FPE_NO_ENTRY` from FLW-VAL-01.
- **FLW-NRM-13** [norm] N12 (canonical order): nodes are ordered by the byte offset of their first mention, edges by the byte offset of their operator after expansion (cartesian order within one operator), clusters by their opening token; ties (synthesised nodes) by the order of the construct that created them. This order is the *declaration order* used by every later rule. Diag: none.

## 3.6 Determinism
- **FLW-DET-01** [norm] Parsing, normalisation, verification, lowering, layout and rendering are pure functions of `(source bytes, options, engine version)`. No result may depend on hash-table iteration order, thread scheduling, wall-clock time, memory addresses, locale, or the SIMD width; `deterministic = false` is not offered. Diag: none.
- **FLW-DET-02** [norm] Every collection in the IR and in every intermediate is an ordered vector in declaration order or a sorted vector with a stated key; unordered maps are used only as lookup indices and are never iterated. Diag: none.
- **FLW-DET-03** [norm] The content hash of a graph is `xxh3-128` over the canonical JSON IR (FLW-IR-02) with `span`, `diagnostics`, coordinates and `styles` excluded; two graphs with equal content hash are isomorphic with identical node order. The hash identifies lowering inputs and checkpoint compatibility (FLW-EXE-15). Diag: none.
- **FLW-DET-04** [norm] Floating-point values that appear in the IR (coordinates, weights) are produced by IEEE-754 binary64 arithmetic evaluated in a fixed order with `FE_TONEAREST` and without fused multiply-add re-association across steps; coordinates are rounded to 1/64 of a layout unit before storage. Diag: none.
- **FLW-DET-05** [norm] *Canonical topological order.* For the DAG obtained by deleting `back` edges and layout-only edges, the order is Kahn's algorithm with a ready set ordered by declaration index (smallest first). All lowering stage numbering, latch naming and `$stmac` state ids derive from this order. Diag: none.
- **FLW-DET-06** [norm] Diagnostics are produced in a fixed pass order (Section 4.1) and sorted by `(line, col, rule)`; the same input yields the same diagnostic list byte for byte on x86-64 and ARM64. Diag: none.
- **FLW-DET-07** [norm] Runtime determinism of an executing flowchart is defined in FLW-EXE-09 to FLW-EXE-11; the static results above never depend on it. Diag: none.

---

# 4. WELL-FORMEDNESS AND VALIDATION RULES

## 4.1 Pass order
`validate()` / `verify()` runs these passes in order; each is `COMPUTE`, `O(V + E)` unless stated, and appends diagnostics (library Section 8A.3 table, extended here): **P0** limits (4.9) -> **P1** structure and names (4.2, 4.8) -> **P2** reachability and exits (4.2) -> **P3** cycles by Tarjan SCC (4.3) -> **P4** decisions (4.4) -> **P5** forks, joins and regions (4.6) -> **P5a/P5b/P5c** segment parse and classification, port binding, embedded type and borrow check (Section 13.4; only graphs with code nodes) -> **P6** payload and port types (4.5) -> **P7** jumps by Lengauer-Tarjan dominators and defers (4.7) -> **P8** fork borrows (4.6) -> **P9** deadlock may-analysis (4.6) -> **P10** mode-specific passes (4.10; the `$ppl` passes of Section 5.3 run here). A pass whose prerequisite pass reported an error is skipped for the affected nodes (FLW-DGN-05).

- **FLW-VAL-30** [norm] Error nodes (`broken: true`) are exempt from every rule of this section except the limits of 4.9; every diagnostic about structure that touches an error node is attributed to the original parse error (FLW-REC-03). Diag: none.

## 4.2 Entry, exit, termination

- **FLW-VAL-01** [error in FullPipeline/ParamPipeline/LightweightExec, warn otherwise] There MUST be exactly one entry: after FLW-NRM-12 the graph has exactly one `start` node. Zero entries, or several in-degree-0 nodes none of which is `start`, is an error in executable modes; in `DisplayOnly` each connected component without an entry yields a warning and the layout still succeeds. A graph with several `start` nodes is legal only in `DisplayOnly` and inside `$subflow` libraries marked `@entry`. Diag: `ERR_FPE_NO_ENTRY` (`FPE`-class; error / warning as stated).
- **FLW-VAL-02** [error] A `start` node MUST have in-degree 0 in the control graph (back edges excluded) and MUST NOT be the target of an `ErrorDetour`. Diag: `ERR_FPE_PORT_MISMATCH`.
- **FLW-VAL-03** [warn] *Reachability.* Every node MUST be reachable from the entry by a forward walk over control edges (excluding `Invisible`/`Open` edges and `~..~`); nodes of `$subflow` libraries and `@entry` stages are roots. An unreachable node is reported and, in executable modes, *removed* from lowering (it never becomes a stage or a `$stmac` state). Diag: `ERR_FPE_UNREACHABLE_NODE` (warning).
- **FLW-VAL-04** [warn] Every non-daemon flowchart MUST have at least one exit: an `end` node, a `$ret`, or an out-degree-0 node. A flowchart with `CyclePolicy::ExplicitInfiniteDaemonLoop` and no exit is a daemon and is exempt. Diag: `ERR_FPE_NO_ENTRY` (warning, the *no-exit* case of the variant).
- **FLW-VAL-05** [warn] A dead-end node (out-degree 0, kind not `end`, not an `error` terminal) is reported in `dead_end_nodes`; in executable modes it is treated as an implicit `$ret` of its value with a lint. Diag: `ERR_FPE_UNREACHABLE_NODE` (warning; the library's `dead_end_nodes` list).
- **FLW-VAL-06** [error in executable modes] *Termination.* Every execution path MUST end at an exit, an `error` terminal, or inside a loop with a finite bound; the combination of FLW-VAL-10..14 (all cycles bounded) and FLW-VAL-15..18 (all joins satisfiable) is the proof obligation. A flowchart that cannot be proven terminating is rejected unless `CyclePolicy::ExplicitInfiniteDaemonLoop` is declared. Diag: `ERR_FPE_UNGUARDED_CYCLE`.

## 4.3 Cycles

- **FLW-VAL-10** [norm] Cycles are found by Tarjan SCC in `O(V + E)`: an SCC of size 1 without a self-edge is acyclic; any other SCC is a cycle. Edges of kind `Invisible`/`Open` and `display` edges are not considered. Diag: none.
- **FLW-VAL-11** [error in executable modes, warn in DisplayOnly] Every cycle MUST pass through a declared loop construct: a loop node (`$for`, `$while`, `$until`, `$loop`, `$par_for`), a `hex` loop header with a `<<-` back edge, or a `<<-` edge whose target dominates its source. Every feedback edge of the SCC MUST originate from such a construct. A cycle formed only by plain edges (including a Mermaid `C --> A` back link) is an *unguarded cycle*. `DisplayOnly` treats cycles as legal visual structure and reports the lint `FLW-LINT-cycle-display`. Diag: `ERR_FPE_UNGUARDED_CYCLE` (`FPE-E003`).
- **FLW-VAL-12** [error] A declared cycle MUST be bounded: the loop node or `<<-` edge carries `$max_iters > 0`, or `CyclePolicy::ExplicitInfiniteDaemonLoop` is in force, or the bound is inferred by FLW-VAL-13. A bidirectional pair (`<<->>`, `<=>>`, `<-->`) is a legal cycle only if one of its two edges is bounded the same way. Structured `$for` over a finite range and `$while`/`$until` with an inferable counter are bounded; `$loop` is bounded only by `$max_iters`. Diag: `ERR_FPE_UNGUARDED_CYCLE`.
- **FLW-VAL-13** [norm] *Bound inference.* A guard of the form `c < K`, `c <= K` or `c != K` (with `K` a compile-time constant integer) on the edge that re-enters the cycle bounds the loop at `ceil((K - c0) / s)` (for `<`), `floor((K - c0) / s) + 1` (for `<=`) iterations when all of these hold: `c` is an integer variable initialised to a compile-time constant `c0` by a node that dominates the loop entry; every path around the cycle increments `c` by the same positive compile-time constant `s` exactly once; `c` is written nowhere else in the SCC. The inferred bound is stored as `max_iters` with `attrs.inferred = true`. A guard on a *floating-point* variable or on a mutable container never infers a bound (example: `err_delta > 1e-6 && iter < 64` is bounded by its `iter < 64` conjunct only if the conjunct itself satisfies the rule). Diag: none (inference), `ERR_FPE_UNGUARDED_CYCLE` when no bound results.
- **FLW-VAL-14** [error in executable modes] An SCC with more than one entry node from outside (an *irreducible* loop) MUST be rejected; the author restructures it into a loop with a single header or uses `$jump` with a trampoline (FLW-VAL-28). Diag: `ERR_FPE_UNGUARDED_CYCLE`.
- **FLW-VAL-19a** [warn] A self-loop edge is legal only when its guard reads mutable state that the node body writes (otherwise it is trivially infinite); otherwise FLW-VAL-11 applies. Diag: `ERR_FPE_UNGUARDED_CYCLE`.

## 4.4 Decisions

- **FLW-VAL-20** [error] Every out-edge of a `decision` node MUST be labelled: it carries a guard (`-?[g]`), a boolean arm (`true`/`false`), a `case` pattern, a variant (`-@[...]`) or `else`/`default`; an unlabelled second out-edge of a node with more than one out-edge is an unlabelled decision. Labels on the out-edges of one decision MUST be pairwise distinct strings. Diag: `ERR_FPE_DECISION_NOT_EXHAUSTIVE` (`E1-927000001`).
- **FLW-VAL-21** [error in FullPipeline/ParamPipeline, warn otherwise] Every decision MUST be *exhaustive*: it has exactly one `else` (or `default`) arm placed last, or its arms are provably exhaustive (`$if` with `true` and `false`, `$match` over every variant of the scrutinee's enum, `Result`, `Option`, a `$switch` with `default`, a `$comptime_if` after pruning). A decision with more than one `else`, an `else` that is not last, or no `else` and no exhaustiveness proof is rejected in executable lowering modes and warned otherwise. Diag: `ERR_FPE_DECISION_NOT_EXHAUSTIVE` (`E1-927000001`); engine Section 4.4.1 had it as a warning in all modes: corrected).
- **FLW-VAL-22** [error] `$match` / `case` arms MUST be exhaustive over the scrutinee type (no missing variant, no unreachable pattern after a wildcard); the `$stmac`-style exhaustiveness check of the conventions applies. Diag: `ERR_FPE_DECISION_NOT_EXHAUSTIVE` (`E1-927000001`).
- **FLW-VAL-23** [norm] Guard evaluation order: the guards of one decision are evaluated in declaration order, the first true arm is taken, `else` last (the `$if/$elif/$else` chain semantics). Guards MAY overlap; the validator emits the lint `FLW-LINT-overlapping-guards` when it can prove overlap with the constant-range analysis. Diag: none (lint).
- **FLW-VAL-24** [error] Guards MUST be pure (FLW-SYN-05) and total (they cannot raise: a guard that can `$panic` is rejected in `FullPipeline`/`ParamPipeline` unless wrapped in a `$try`). Diag: `ERR_STMAC_IMPURE_GUARD` (`E4004`).
- **FLW-VAL-24a** [error] All arms of a decision MUST converge to compatible types: for each merge point the out types of the arms unify (FLW-VAL-25), the same rule as `$switch_group` variant convergence. Diag: `ERR_FPE_VARIANT_DIVERGENCE` for `$variant` arms (`FPE-E007`), `ERR_FPE_PORT_MISMATCH` for other decisions.

## 4.5 Payload and port types

- **FLW-VAL-25** [error] Along every control edge `u -> v` the out type of `u` MUST be a subtype of the in type of `v` (`OutT_u <: InT_v`), including `ErrorDetour` edges (the edge carries the error value) and `$switch_group` variant exits. Ownership MUST be respected: an `$own` payload is moved exactly once (a second consumer, including a second branch of a fork, is an error unless the payload is `$ref`/`Copy`), a `$ref` payload outlives its consumers, a `$mut_ref` payload has exactly one active holder at a time. At a *join* the payload is the tuple of the branch results in fork order (branch index order), not completion order. At a *merge* of a decision the arms' out types unify to the least upper bound. Diag: `ERR_FPE_PORT_MISMATCH` (`FPE-E006`).
- **FLW-VAL-25a** [norm] Unbound stubs have port type `Any`, which unifies with everything, but lowering to `FullPipeline`/`ParamPipeline` requires every stub to be bound (FLW-MER-08); inside `ParamPipeline` a node whose out port is `Any` cannot be proven differentiable and is rejected. Diag: `ERR_FCL_BIND_MISSING` / `ERR_PPL_GRADIENT_PATH_CUT` (`E6003`).

## 4.6 Forks, joins, regions

- **FLW-VAL-15** [error] Every `fork` MUST have exactly one matching `join` and every `join` exactly one matching `fork`. Fork `F` and join `J` match iff `F` dominates `J`, `J` post-dominates `F`, the sets of nodes on the branches from `F` to `J` are pairwise disjoint (no edge crosses between two branches before `J`), and the region `F..J` is entered only through `F` and left only through `J` (SESE). Branches MUST NOT jump out of the region except through a fault edge handled inside the region or a `$jump` whose unwind is verified (FLW-VAL-28). Nesting is by containment: matching is the innermost-first stack discipline of the written order. Diag: `ERR_FPE_FORK_JOIN_MISMATCH` (`E1-927000002`).
- **FLW-VAL-16** [error] *Join arity.* The in-arity of a join equals the out-arity of its fork, except that `$join(quorum k)` and `$join(any)`/`first_ok` fire earlier (`1 <= k <= arity`; `k = arity` equals `all`). A quorum `k` outside `1..arity` is rejected. Cancelled branches of an early-firing join run their `$defer` blocks and release their borrows before the join's successor starts. Diag: `ERR_FPE_FORK_JOIN_MISMATCH` (`E1-927000002`).
- **FLW-VAL-17** [norm] *Structured vs unstructured regions.* The graph is decomposed into a tree of SESE regions by the standard program-structure-tree algorithm (O(E) via cycle equivalence). A region is *structured* if it is a sequence, a decision with its merge, a fork with its join, a loop (single header, single exit), or a try region; otherwise it is *unstructured* (a cross edge between two branches, an irreducible SCC, a jump across regions, a join fed from outside its fork). Executable lowering requires a fully structured graph except for `$jump`s, which are lowered by trampolines (FLW-PL-14). `DisplayOnly` accepts unstructured regions. Diag: `ERR_FPE_UNGUARDED_CYCLE` (irreducible loop), `ERR_FPE_FORK_JOIN_MISMATCH` (`E1-927000002`) for a join fed from outside.
- **FLW-VAL-18** [error] *Deadlock may-analysis.* A join whose branch set contains a branch that can reach a back edge without a bounded `max_iters`, or whose branch contains a `wait-event` without a timeout edge, is a potential livelock/deadlock. The analysis is conservative (no false negatives on the supported subset); a false positive is suppressed by `@bounded_by(n)` on the branch entry or by a `$timeout`. At run time the deadlock is intercepted by the freeze and the topological fallback of FLW-EXE-12. Diag: `ERR_FPE_DEADLOCK` (`FPE-E013`).
- **FLW-VAL-19** [error] *Disjoint borrows.* Two branches of one fork MUST NOT capture overlapping `$mut_ref` borrows: the per-branch capture sets (from the `$pass` bindings each branch reads or writes) are computed by dataflow; branches may share `$ref` borrows, disjoint fields or slices, or atomic / `$chan` / `$rob`-wrapped containers. Diag: `ERR_FPE_FORK_BORROW_CONFLICT` (`FPE-E005`), the message names both branches.

## 4.7 Jumps, defers, borrows

- **FLW-VAL-28** [error] `$jump(@label)`: the engine computes the lowest common ancestor of the lexical scopes of source and target. The jump MUST NOT enter a scope that declares an uninitialised `$var`/`$own` resource without running its initialiser, and MUST NOT exit a scope that holds an incompatible lock or an unfinished borrow. For every scope exited between source and the LCA the lowering inserts a trampoline running the active RAII drops and `$defer` blocks in LIFO order before control reaches the target. Diag: `ERR_FPE_JUMP_SCOPE` (`FPE-E004`).
- **FLW-VAL-29** [norm] A `$label` MUST be unique per container and every `$jump` target MUST exist; a jump into a `ppl` region from a `pl` region (or vice versa) is a region violation (FLW-KND-03). Diag: `ERR_FPE_JUMP_SCOPE` (missing label), `ERR_FPE_DUP_NODE_ID` (duplicate label).

## 4.8 Names, edges, variants

- **FLW-VAL-26** [error] Name collisions (Section 3.4): duplicate node/cluster/stage ids, an id that equals a reserved shape name or synthesised-id pattern, and a node id equal to a cluster id. Diag: `ERR_FPE_DUP_NODE_ID` (`FPE-E012`) unless label, shape and kind match exactly (then merge, no diagnostic).
- **FLW-VAL-27** [warn] Names that differ only by case (`Fetch` / `fetch`), or labels that duplicate another node's label in the same cluster, produce the lint `FLW-LINT-near-collision`; they are legal because ids are case-sensitive. Diag: none (lint).
- **FLW-VAL-31** [error] `$switch_group` rules: exactly one `$default_variant` that names a declared `$variant`; every `-@[group:variant]` edge names an existing variant; canary `$weights` are non-negative and sum to `100% +- 0.01` percentage points; the exit types of all variants converge (FLW-VAL-24a). Diag: `ERR_FPE_VARIANT_DIVERGENCE` (types), `ERR_FCL_WEIGHTS_INVALID` (`E9674`, weights), `ERR_FCL_UNKNOWN_VARIANT` (`E9671`, unknown variant), `ERR_FCL_UNKNOWN_SWITCH_GROUP` (`E9670`).
- **FLW-VAL-32** [error] `$gate` nodes MUST declare an `$on_approved` arm and either an `$on_timeout` arm or no `$timeout`; a `$gate` with a `$timeout` and no `$on_timeout` arm is rejected (it would raise `ERR_FCL_GATE_TIMEOUT` at run time by construction). Diag: `ERR_FCL_GATE_TIMEOUT` (`E9676`).

## 4.9 Limits

| Limit | Default | Source | Diagnostic |
| :--- | :-: | :--- | :--- |
| `max_text_bytes` | `16 MiB` | `ParseOptions` (profile `mermaid`: `50_000` characters) | `ERR_FPE_INPUT_TOO_LARGE` |
| `max_nodes` / `max_edges` | `1_000_000` / `4_000_000` | `ParseOptions`, `FlowchartLimits` | `ERR_FPE_INPUT_TOO_LARGE` (parse), `ERR_FCL_LIMIT_EXCEEDED` (builder / `from_json_ir` / `validate`) |
| `max_island_depth` | `32` | `ParseOptions` | `ERR_FPE_NESTING_TOO_DEEP` |
| `max_subgraph_depth` | `64` | `ParseOptions`, `FlowchartLimits` | `ERR_FPE_NESTING_TOO_DEEP` (parse), `ERR_FCL_LIMIT_EXCEEDED` (API) |
| `max_label_bytes` | `64 KiB` (65_536) | `ParseOptions`, `FlowchartLimits` (library default corrected from 4096) | `ERR_FPE_UNCLOSED_SHAPE` (parse, `FPE-E002`), `ERR_FCL_LIMIT_EXCEEDED` (API) |
| `max_group_expansion` | `4096` edges per statement | `ParseOptions` | `ERR_FPE_INPUT_TOO_LARGE` |
| `max_unroll` | `1024` iterations | `PlOptions`, `PplLoweringConfig` (rule-book default) | `ERR_FPE_INPUT_TOO_LARGE` |
| `recovery_budget` | `1000` panic-skips | `ParseOptions` | none (parser stops, FLW-REC-02) |
| `max_nesting_forks` | `64` fork/join depth | rule-book default | `ERR_FPE_NESTING_TOO_DEEP` |
| `max_code_bytes` | `1_048_576` per code block | `ParseOptions`, `FlowchartLimits` (FLW-CODE-12) | `ERR_FPE_INPUT_TOO_LARGE` |
| `max_fence_len` | `64` backticks | same | `ERR_FPE_INPUT_TOO_LARGE` |
| `max_code_nodes` / `max_code_ports` | `100_000` per graph / `64` in and `64` out per node | same | `ERR_FPE_INPUT_TOO_LARGE` |
| `clone_hard_cap` | `256` clones per job | engine constant (FLW-CLONE-17) | refused spawn (lint, or `ERR_FPE_CLONE_BUDGET_EXCEEDED` under `strict`) |

- **FLW-LIM-01** [error] A limit violation MUST abort with the named diagnostic before the memory the violation would need is allocated (counting happens on the structural index, not after building the graph). Streaming parse (`parse_stream`) lifts the in-memory cap but still enforces `max_nodes`. Diag: as in the table.
- **FLW-LIM-02** [norm] The parse-time limits of `ParseOptions` (engine Section 3.4.5) and the API-time limits of `FlowchartLimits` (library Section 8A.1) carry the *same defaults*; a graph that parses within the parse limits MUST NOT be rejected by the API limits. The two structs differ only in the diagnostic family used (`FlowchartError` at parse time, `FlowchartLibError` at API time). Diag: none.
- **FLW-LIM-03** [norm] Limits are configurable only downwards at the CLI of untrusted-input services (`--profile mermaid`), and upwards only by explicit `ParseOptions`; no limit may be disabled. Diag: none.

## 4.10 Mode-specific passes

- **FLW-VAL-33** [norm] `DisplayOnly`: P0, P1, P2 (warnings), P3 as lint; skips P4 exhaustiveness errors (warnings), P6, P7, P8, P9. The result is always a laid-out graph unless the input cannot be parsed. Diag: none beyond the cited rules.
- **FLW-VAL-34** [norm] `LightweightExec`: P0 to P9 with executable severities; no stage formation; the IR is interpreted by the single-routine VM (nodes run in the canonical topological order of FLW-DET-05 with fork branches as `$routine`s). Diag: as cited.
- **FLW-VAL-35** [norm] `FullPipeline`: P0 to P9 plus the lowering preconditions of Section 5.2. `ParamPipeline`: P0 to P9 plus Section 5.3 (static coercion E6002, gradient continuity E6003, ml/dl disjointness E6004/E6005). `ValidationReport::is_valid` is true iff no pass produced an error-class diagnostic. Diag: as cited.

---

# 5. LOWERING RULES

Lowering is `COMPUTE` (pure, `O(V + E)`; `lower_pl_async` / `lower_ppl_async` twins for graphs above `10^4` nodes) and consumes only a *verified* graph. It never repairs: every precondition is a rule of Sections 2-4.

## 5.1 Common contract

- **FLW-PL-01** [norm] `lower_pl($own VerifiedGraph g, PlOptions o) -> Result[$pl, FlowchartError]` MUST be called only with a graph of mode `FullPipeline` whose validation produced no error-class diagnostic, whose nodes all have `region = pl`, and whose stubs are all bound; `lower_ppl($own VerifiedGraph g) -> Result[$ppl, FlowchartError]` likewise for `ParamPipeline` and `region = ppl`. A violated precondition is reported with the diagnostic of the rule that was violated, never with a generic lowering error. Diag: as cited; `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` for a construct with no lowering in the target.
- **FLW-PL-02** [norm] Lowering is a deterministic function of `(graph content hash, options)`: the same pair yields the same `$pl` / `$ppl` text byte for byte (stage numbering by FLW-DET-05, names by FLW-IDN-09). `PlOptions` has the fields `fuse: bool` (default `true`), `fuse_max_nodes: u32` (8), `issue_width: Option[u32]`, `threading: Option[str]`, `pipelining: Option[str]`, `max_unroll: u32` (1024), `emit_stmac: bool` (`false`), `trace: bool` (`false`). Diag: none.
- **FLW-PL-03** [norm] The result is *semantically equivalent* to the IR interpreted by the `LightweightExec` VM: for every input, a lowered pipeline produces the same retired results in the same order as the interpreted graph (Section 10.4, property P-EQ). Fusion, latch insertion, unrolling and predication are transformations that preserve this equivalence; none may reorder observable effects of nodes connected by a control path. Diag: none.

## 5.2 Lowering to `$pl` / `$pipeline`

The container header follows the canonical form of [`std-routines-library.md`](../std/core/std-routines-library.md) Section 6; the compact form `$pl: Name ($mode: $serial, $topology: $SIME, $tc: "name") { $stage: X ($routine: $pico_routine) -> T; ... }` used by the engine's own compiler pipeline (engine Section 9) and by `strings-and-encoding.md` Section 6 is an equivalent spelling (`$mode` = `$pipelining`, `$topology` = `$threading`, `$tc` = the `$tc:` header line): both parse to the same container, the lowering emits the canonical form.

### 5.2.1 Header selection
- **FLW-PL-04** [norm] *Stage boundaries.* A `start` or `end` node that has no body and no binding is a *marker*: it produces no stage (`start` names the item source, `end` the retire point); with a body or binding it is an ordinary stage node. A node starts its own stage (is never fused into its predecessor) when it is: the entry; a `decision`, `fork`, `join`, `loop`, `wait-event`, `io`, `error`, `checkpoint` or `subroutine` (non-inlined) node; the target of a `Thick`, `Dotted`, `EventCircle`, `FaultCross` or `ErrorDetour` edge; annotated with `@stage`, `@tc` (with a lane different from its predecessor's) or `@checkpoint`; a cluster entry whose cluster is an isolated scope; or the first node after a `$defer` scope boundary. Diag: none.
- **FLW-PL-05** [norm] *Fusion rules* (applied when `PlOptions.fuse`). Two consecutive `process` nodes `u -> v` fuse into one stage iff all hold: F1 `u` has out-degree 1 and `v` has in-degree 1 over control edges; F2 the edge is `Standard`; F3 neither node is a stage boundary under FLW-PL-04 (`v` is not a boundary *by itself*; `u` MAY be one); F4 both are in the same region and the same `$tc` lane; F5 no fault edge leaves from the middle (the fused stage has one landing pad, so a `-!>` on `u` that targets something other than the fused stage's own handler blocks fusion); F6 the fused chain has at most `fuse_max_nodes` nodes. The fused body is the bodies in chain order (the payload between them becomes a local); ports are `in(u)` and `out(v)`; the stage name is the first id, `fused_from` lists all ids. A pure `decision` guard is evaluated inside the stage that precedes it when F1/F2/F4 hold (*guard fusion*): the branch dispatch itself remains a boundary. Diag: none.
- **FLW-PL-06** [norm] *Tier assignment.* Each stage gets the smallest routine tier able to run its body: `$pico_routine` (no stack, no allocation, `$tier0_cache` scratch), `$nano_routine`, `$micro_routine` (256-byte frame), `$routine`; plain `$fn` for a body that is inlined into the caller. A body that allocates, awaits, or calls a `$routine` needs at least `$routine`; a body with an `$await` is always `$routine`. `@stage(tier: t)` overrides downward only if the body fits, otherwise the annotation is rejected. A fused stage takes the maximum tier of its parts in the order `fn < pico < nano < micro < routine`. Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`) for a tier override the body does not fit.
- **FLW-PL-07** [norm] *Stage order and naming.* Stages are numbered `1..K` in the canonical topological order of the stage graph (FLW-DET-05 applied to the quotient graph where fused chains are single vertices). `$stage` strings are the stage names of FLW-IDN-09; a fork's scatter stage is named after the fork node (`fork_<k>`) and its gather stage after the join node (`join_<k>`); branch stages keep their node-id names and carry the lane index of their branch. Diag: none.
- **FLW-PL-08** [norm] *`$pipelining` / `$threading` / `$issue_width`.* Explicit header items (`$pipelining: ...;`, `$threading: ...;`, `$issue_width: N;`) win. Otherwise: `$pipelining <- none` if the graph has one stage; `serial` if it has no fork and no `@stage(width > 1)`; `parallel` if it has a fork or a wide stage. `$threading <- SISE` for `none`/`serial` graphs; `MIME` for `parallel` graphs; `SIME` only when explicitly requested and FLW-PL-24 holds; `MISE` only when explicitly requested (redundant lockstep with a voted commit stage; the generator adds the `VOTE` stage of `pl_mise_lockstep_tmr_voted`). `$issue_width <- 1` for `none`/`serial`; for `parallel` the maximum fork fan-out clamped to the `$tc` governor's worker count. Diag: none.
- **FLW-PL-09** [norm] *Header text.* The emitted header is `$pl: ($name <- "<graph name>"; $deps <- [$std::flowchart]; $threading <- T; $pipelining <- P; $issue_width <- W) { ... }` followed by, in this order: the `$tc: "<name>" ($p0 <- [...]; $p1 <- [...]; $p2 <- [...]);` lane-map line (FLW-PL-22; the lane map is part of PENDING R3-FLW-01), the `$rob: ($entries <- 16 * W; $commit_width <- W; $precise_exceptions <- true);` line when `P = parallel` (the 128 entries of an 8-wide pipeline in the conventions' examples), then the `$stage` lines. Diag: none.

### 5.2.2 Edges, latches, back-pressure
- **FLW-PL-10** [norm] *Latches.* Between consecutive stages in `serial` and `parallel` pipelines the lowering inserts one `$latch[<A>_<B>]` (double-buffered, `valid` bit, ready/valid handshake, entries tagged with the pipeline epoch); `|>` connects serial stages, `||>` connects a wide stage to its latch. In an `none` pipeline there are no latches. Where one stage feeds several successors (decision arms, fork branches) one latch per out-edge is created and the producer writes the latch selected by the branch tag. Diag: none.
- **FLW-PL-11** [norm] *Back-pressure.* A stage MAY write its out-latch only when the downstream stage has consumed the previous value; a full latch stalls the producer (`$stall`), which propagates upstream to the source and to the `$tc` governor, whose watermarks (`high` default `85%`, `low` default `30%`, or `@tc(... high:, low:)`) then throttle admission. `Dotted` edges instead use a bounded `$chan[T]` with `drop_oldest` and never stall their producer. Channel capacity for `parallel` pipelines is the smallest power of two `>= 4 * issue_width`. Diag: none.
- **FLW-PL-12** [norm] *Wide stages.* `@stage(width: n)` on a node, a Mermaid `st-rect` (multiple process) shape, or a fork's branch set lowers to a `$worker_pool` stage fed by `||>` with `n` lanes; results leave through the `$rob` in lane order. Each lane runs an instance of the stage body; instances MUST NOT share a `$mut_ref` (FLW-VAL-19). Diag: `ERR_FPE_FORK_BORROW_CONFLICT`.

### 5.2.3 Control constructs
- **FLW-PL-13** [norm] *Decision.* In `none` and `serial` pipelines a `decision` together with its structured arms up to the merge node forms ONE *region stage* whose body is the `if / else if / else` chain (guards in declaration order, `else` last, arms inlined); only an arm that contains a stage boundary (a wait, loop, fork, `io`, checkpoint, or `@stage`) splits the region into separate stages, in which case the decision stage writes one latch per arm selected by the branch tag. In `parallel` pipelines the decision is its own stage that emits a *branch tag* allocated in the `$rob` and speculates the arm the predictor selects (a `$cl` branch table); a misprediction triggers `$flush` of every in-flight entry whose epoch is greater than the branch epoch (`O(1)` epoch bump, lazy reclamation) and the correct arm is re-issued. `$match` lowers to a `$match` on the scrutinee, `$switch` to a jump table (indirect index clamped branchlessly under `spectre_v1=on`). Diag: none.
- **FLW-PL-14** [norm] *Jumps.* `$jump(@label)` lowers to a transfer to the target stage through a *trampoline*: a generated block running, in LIFO order, the RAII drops and `$defer` blocks of every scope exited between the source and the lowest common ancestor scope (FLW-VAL-28), then the transfer. Trampolines are inserted per jump edge, never shared between edges with different exit sets. Diag: `ERR_FPE_JUMP_SCOPE`.
- **FLW-PL-15** [norm] *Loops.* A `loop` node, or a loop header with a back edge (its whole SCC becomes one *loop region stage*), lowers to a loop-controller stage with `$stall` on back-pressure and `$forward` operand bypass for the loop-carried payload. If the trip count is a compile-time constant `n <= max_unroll` and the loop body is a single fused stage of tier `pico` or `nano` with no wait or error node, the controller is *unrolled*: `n` copies of the body are chained and no back edge survives. Otherwise the loop is a `$loop` (or `$for`/`$while`/`$until`) controller whose iteration counter is checked against `max_iters` on every pass: reaching the bound raises `MaxItersExceeded` on the loop's fault edge when one exists (library 4.2), else the loop exits normally with the lint count recorded in the trace. `$par_for` lowers to a `$par_for` over a `$worker_pool` with `$chunk` chosen so that chunk count `>= 4 * issue_width`. Diag: `ERR_FPE_INPUT_TOO_LARGE` when an explicitly requested unroll exceeds `max_unroll`.
- **FLW-PL-16** [norm] *Fault edges.* Every stage is a `$recover` boundary and a `$try` region: a `-!>[Err:H]` edge lowers to a `$catch(Err e)` landing pad that routes the error value to stage `H`; a `$panic` inside a stage is caught at its boundary, the pipeline flushes all `$rob` entries younger than the faulting entry (`$precise_exceptions`) and the faulting item completes with `Err`. A `$retry` node lowers to a bounded back edge with a backoff timer wheel entry (`$tc` timer, never `sleep`) and `$jitter`; exhaustion raises `ERR_FCL_RETRY_EXHAUSTED` (`E9684`) unless `$on_exhausted` is declared. A `$saga` region lowers to a reverse-topological compensation cursor (bitmask of completed forward nodes); a failing compensation raises `ERR_FCL_SAGA_COMPENSATION_FAILED` (`E9683`) with the payload preserved in the `$dlq`. Diag: `ERR_FCL_RETRY_EXHAUSTED`, `ERR_FCL_SAGA_COMPENSATION_FAILED` (run time).
- **FLW-PL-17** [norm] *Wait nodes.* A `wait-event` node (`$gate`, `@event`, `delay`/timer) lowers to a stage whose body is an `$await` on a `$handle[T]` or `$chan` receive; the item token is parked and the stage returns to its pool (an OS thread never blocks); timers come from the `$tc` timer wheel. A `$gate` is resumed by `resume_gate(node, token)`. A declared `$timeout` becomes the `$on_timeout` edge; an expired wait without that edge is `ERR_FCL_GATE_TIMEOUT` (`E9676`). Diag: `ERR_FCL_UNKNOWN_GATE` (`E9675`) when `resume_gate` names a node that is not a parked gate.
- **FLW-PL-18** [norm] *`$switch_group`.* Each group lowers to an array of variant stage tables indexed by an atomic 64-bit epoch word in `$tier0_cache` (RCU): new tokens read the current epoch, tokens of the old epoch drain and retire in order through the `$rob` (`DrainOnSwitchPolicy`); `$tc` watermarks, circuit breakers and canary weights are wired from `$switch_rules`. Diag: `ERR_FCL_SWITCH_DRAIN_TIMEOUT` (`E9672`), `ERR_FCL_CIRCUIT_OPEN` (`E9673`) (run time).
- **FLW-PL-19** [norm] *Taps.* `-.->>` edges and `$mirror_node` lower to a non-blocking copy into a telemetry `$chan` (`drop_oldest`); the tap MUST NOT write any state read by the primary path and its failure never fails the primary item. Diag: `ERR_FPE_PORT_MISMATCH` (non-idempotent target, FLW-SYN-09).
- **FLW-PL-20** [norm] *Checkpoint nodes in `$pl`.* A `checkpoint` node lowers to a stage that, between latches, serialises a snapshot (FLW-EXE-14) and then forwards the unchanged payload; it never changes the payload. Diag: `ERR_FCL_INTERNAL` (`E9689`) is never used for a snapshot failure; snapshot failures use the I/O diagnostics of the storage library.
- **FLW-PL-21** [norm] *Hazards.* `RAW` between adjacent stages is resolved by `$forward` (zero bubbles) or, for a load-use pair, one `$stall`; `WAR`/`WAW` are removed by tag renaming from the `$rob`; a structural hazard (all pool workers busy, `$rob` full) stalls issue. The lowering emits `$forward` wherever a stage reads a value its direct predecessor writes. Diag: none.
- **FLW-PL-22** [norm] *`$tc` pacing.* The container references one `$tc` governor: the name from the `$tc` header item, else the default `"tc_default_bulk"`; the emitted line is `$tc: "<name>" ($p0 <- [stage names]; $p1 <- [...]; $p2 <- [...]);` (lanes with no stage are omitted; with no lane annotation at all the line is the plain `$tc: "<name>";` of the conventions). Items enter the governor's lanes by priority: `Thick` edges and `@tc(p0)` go to `$p0` (hazard-recovery / bypass ring, served first), the default is `$p1`, and `@tc(p2)` marks bulk work; the aging rule of the governor (a `$p2` item older than `4 * preempt_quantum_us` is promoted) is not overridden. Watermarks and `@tc(... high:, low:)` configure back-pressure (FLW-PL-11). Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`) for a lane or governor that does not exist.
- **FLW-PL-23** [norm] *`$rob`.* Results retire in input order: the `$rob` commit pointer advances only over contiguous completed entries (a single CAS of the retire pointer, the only gate of the pipeline, FLW-EXE-02); fork branch results are committed in branch-index order. Diag: none.
- **FLW-PL-24** [norm] *SIME predication.* Under `$threading <- SIME` a `decision` lowers to *predicated mask execution* (both arms computed under lane masks, `k0`-`k7` on AVX-512 or `p0`-`p7` on SVE2) only if both arms are pure and side-effect free; otherwise the lowering uses the scalar fallback arm-by-arm and records the lint `FLW-LINT-simd-divergence`. A `wait-event`, `io`, `error` or `fork` node inside a SIME region is rejected. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE`.
- **FLW-PL-25** [norm] *Subroutines.* A `subroutine` node bound to a `$fn`/routine is inlined into its stage when its tier fits (FLW-PL-06); a `subroutine` bound to another `$pl` becomes a stage whose body submits to that pipeline and awaits its `$handle`; recursion through subroutines is rejected (the call graph MUST be a DAG). Diag: `ERR_FPE_UNGUARDED_CYCLE`.
- **FLW-PL-26** [norm] *Idempotence and tracing.* `lower_pl` of the same graph twice yields identical output; with `PlOptions.trace` every stage is wrapped by the `OnPipelineLower` instrumentation wrapper of the hooks, which MUST NOT change results (hook removal restores the exact original code path). Diag: none.
- **FLW-PL-27** [norm] *Admission.* Handing the lowered `$pl` to the scheduler (`start <pl>`) performs exactly one atomic `__pipeline__` slot commit (FLW-EXE-02); the generated code never names `__pipeline__`. Diag: none.

### 5.2.4 The lowering algorithm (normative summary)
```text
LOWER_PL(g, o):
  1. assert verified(g) and mode(g) = FullPipeline and region(all nodes) = pl              (FLW-PL-01)
  2. remove unreachable nodes; prune $comptime_if arms                                     (FLW-VAL-03, FLW-NRM-07)
  3. order  <- canonical topological order of g without back/layout edges                  (FLW-DET-05)
  4. boundaries <- { n | n is a stage boundary }                                           (FLW-PL-04)
  5. for n in order: if fusable(prev_stage, n) then extend prev_stage else open new stage  (FLW-PL-05)
  6. tier(stage) <- smallest tier that fits its body; check @stage overrides               (FLW-PL-06)
  7. threading, pipelining, issue_width <- explicit header, else derived                   (FLW-PL-08)
  8. for each stage edge: create latch / channel / branch tag; assign $tc lane             (FLW-PL-10, 11, 22)
  9. lower control constructs: decision, fork/join, loop (unroll or controller),
     fault edges, waits, taps, checkpoints, switch groups, jumps                            (FLW-PL-13 .. 20)
 10. emit header + $tc + $rob + stage lines; optional $stmac                               (FLW-PL-09, FLW-FSM-*)
 11. verify the emitted container: stage graph is acyclic modulo declared loop controllers,
     every latch has one producer and one consumer, every branch tag has a flush target
```

### 5.2.5 Fork and join lowering
- **FLW-PL-28** [norm] *Fork -> parallel stages.* A `fork` node `F` with `k` out-edges lowers to one *scatter stage* (a `BulkTaskScatterBuffer` writer) followed by `k` branch stage chains running on the `$worker_pool` of width `k` (`||>`); each scattered item carries the pair `(item id, branch index)` through the `$rob`; branch bodies are lowered recursively (they may contain forks, decisions, loops). A fork inside a `parallel` pipeline raises the `$issue_width` to at least its fan-out. Diag: none.
- **FLW-PL-29** [norm] *Join -> barrier.* A `join` lowers to a *gather stage* with a per-item arrival mask in `$tier0_cache`: `WaitAll` fires when all `k` bits are set, `WaitQuorum(k)` at `k` bits, `WaitAnyRace` at the first bit, `WaitFirstN(1)`/`first_ok` at the first `Ok`; early firing cancels the remaining branches (`$handle` cancellation; their `$defer` blocks run, their borrows are released before the join's successor starts). The join's payload is the tuple of branch results in branch-index order, absent entries `None` for cancelled branches; commit through the `$rob` happens in fork order. Diag: `ERR_FPE_FORK_JOIN_MISMATCH` (`E1-927000002`, FLW-VAL-15); `ERR_FPE_DEADLOCK` for a deadlock.
- **FLW-PL-30** [norm] Completion of a join is signalled by the `$intr` `on_fork_branch_done(join id, branch mask)` handler; a branch that never completes (a deadlock the analysis could not exclude) is handled by FLW-EXE-12. Diag: none.

## 5.3 Lowering to `$ppl` / `$parampipeline`

The container is `$ppl: ($name <- "<graph name>"; $deps <- [$std::dl, $std::flowchart]) { ... }` with `$static` declarations first, then `$stage` lines in forward order (see the conventions' `moe_block_pipeline` example). Verification runs as Stage 5d in this order: `verify_ppl_static_coercion` (FLW-PPL-02..04), `verify_ppl_gradient_continuity` (FLW-PPL-05..08), `verify_ppl_ml_dl_disjointness` (FLW-PPL-17..18); lowering (FLW-PPL-19..23) runs only if all three pass.

### 5.3.1 Static-container rule (`E6002`)
- **FLW-PPL-01** [norm] A graph is lowered to `$ppl` only in mode `ParamPipeline` (FLW-PL-01); the generated container declares `$deps <- [$std::dl, $std::flowchart]`; its forward pass is the `$fw` special method, invoked as the object call `model(x)` (never `.forward(x)`); evaluation mode is `$eval` / `.eval()`. Diag: none.
- **FLW-PPL-02** [error] *Static-container rule.* Every non-parametric container (`$var`, `$buf`, `$reg`, `$arr`, `$list`, `$tuple`, `$dict`, `$set`, `$ll`, `$queue`, `$tree`, `$ht`, and plain structs) that is declared in a node body or captured through `$pass` is *promoted* to `$static` (immutable compile-time metadata). Reading it is legal. Any write, push, pop, insert, remove, `+=`, in-place method call or aliasing as `$mut_ref` is rejected. The check is a dataflow query over all node bodies, edge guards and `$pass` bindings, including calls into functions that mutate their argument. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`, `FPE-E008`, `PplStaticViolationError`); the hint is "mark `$static` or move the mutable training state into `$param`/`$pbuf`/`$preg`".
- **FLW-PPL-03** [norm] Scalars: a captured scalar (`i64`, `f32`, `bool`, `str`) that is never written is a compile-time constant; a scalar that is written inside a node is a non-parametric container in the sense of FLW-PPL-02 unless it is a loop counter of a statically unrolled loop (FLW-PPL-13). Hyperparameters, shapes, head counts, expert indices and layer schedules MUST be `$static`; they are folded into compile-time constants so no dynamic graph break remains. Diag: `ERR_PPL_NON_STATIC_CONTAINER`.
- **FLW-PPL-04** [error] *Gradient exclusivity.* Gradients, optimizer state and in-place training updates may exist only on the nine parametric containers `$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray` and on the `$ppl` itself. A node that requests `.backward()`, `GradientTape.watch()`, a leaf `.grad`, or an `Optimizer.step()` over a non-parametric container (including a `$static` one) is rejected. `$pbuf` holds forward-only state (no gradient). Diag: `ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`E6001`, `NonParametricContainerError`).

### 5.3.2 Gradient path (`E6003`)
- **FLW-PPL-05** [norm] *Differentiable data-flow graph* `D`. `D` is the subgraph of control+data edges `u -> v` such that the payload type is a floating-point tensor held in (or derived from) a `$preg` / `$param` / `$pslice` / `$parray` value, and the edge kind is `Standard` or `Thick`. Not differentiable: `Dotted`, `Invisible`, `Open`, `EventCircle`, `FaultCross`, `ErrorDetour`, variant edges `-@`, guard predicates (the *mask* of a select is a constant for the VJP), integer/index/bool payloads, and any edge into or out of a `stop-grad` node's backward direction. Residual skips, `++>>`/`>>++` dispatch-combine edges and `$parray` unroll copies are ordinary edges of `D`. Diag: none.
- **FLW-PPL-06** [error] *Gradient path rule.* There MUST be a path in `D` from every `$param` (and every `$pshard`/`$pslice` sparse parameter) that is not declared frozen to at least one *loss output* (an `end` node whose type is a scalar `$preg[float]`, or a node annotated as loss by the `FlowchartMode::ParamPipeline` return signature), and a path in `D` from every loss output back to the entry inputs that require gradients, with no *undeclared cut*. A cut is undeclared when a differentiable value passes through: a write into a non-parametric container, a `.detach()` call, a non-differentiable cast or comparison used as a value, a host synchronisation (`.item()`, `.numpy()`), an integer/bool conversion, or a node whose out port is `Any`. A cut declared by a `stop-grad` node (FLW-PPL-12) or by freezing a parameter (`requires_grad = false`) is legal. Diag: `ERR_PPL_GRADIENT_PATH_CUT` (`E6003`, `FPE-E009`, `GradientPathCutError`); the diagnostic carries the first node of the broken path in `node_id` and the reason.
- **FLW-PPL-07** [norm] *Cut detection algorithm.* Compute `D`; mark every node whose body contains a cut construct; compute forward reachability `R_f` from the parameters and backward reachability `R_b` from the loss outputs over `D` with the marked nodes treated as sinks; every parameter not in `R_b` and every loss output not in `R_f` is a violation, reported with the nearest marked node. `O(V + E)` plus body scanning. Diag: `ERR_PPL_GRADIENT_PATH_CUT`.
- **FLW-PPL-08** [error] A node that consumes a differentiable value and produces a *non-differentiable* value that later re-enters `D` (for example `argmax` then used as a float weight) is a cut of the path unless a `bridge::*` node (StraightThrough, GumbelSoftmax, ParametricLift) declares the surrogate gradient (FLW-PPL-17). Diag: `ERR_PPL_GRADIENT_PATH_CUT`.

### 5.3.3 Shapes, branches, loops, fan-out
- **FLW-PPL-09** [error] *No dynamic shapes.* Every tensor shape, rank and dtype in a `ppl` region MUST be a function of `$static` values and constants only. A node whose output shape depends on tensor *values* (boolean-mask indexing, `nonzero`, variable-length slicing, data-dependent `top_k` count, dynamic padding) or on a non-static container is rejected; the allowed replacements are fixed-capacity forms (static `top_k`, capacity factor, padding to a static length plus a mask). Diag: `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`) when the shape reads a non-static container; PENDING R3-FLW-03 (`ERR_PPL_DYNAMIC_CONTROL_FLOW` in `DlError`) when the shape depends on tensor values, fallback carrier `ERR_PPL_NON_STATIC_CONTAINER`.
- **FLW-PPL-10** [error] *Static fan-out.* A `fork` in a `ppl` region MUST have a static arity (a `RangeGroup` over a `$static` bound or an explicit group); the number of experts, heads or pipeline replicas is therefore a compile-time constant and every branch is instantiated at lowering time. The matching `join` MUST declare a combine operation as its body (sum, concatenation, weighted merge); the join's VJP splits the incoming gradient to the branches by that operation. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (non-static arity), `ERR_FPE_PORT_MISMATCH` (join without combine).
- **FLW-PPL-11** [error] *Branches in `$ppl`.* A `decision` in a `ppl` region is allowed in exactly two forms. (a) *Compile-time*: the guard is a `StaticExpr` over `$static` values and constants: the decision is pruned at lowering (the dead arm vanishes, no runtime branch, no gradient effect), exactly like `$comptime_if`. (b) *Static predication*: a data-dependent guard is lowered to a predicated `select` over tensors: both arms are computed, the mask selects elementwise; both arms MUST be pure, have identical static shapes and dtypes, and produce differentiable payloads; the VJP routes the upstream gradient to the selected arm by the mask and a zero gradient (still connected) to the other. A data-dependent branch that cannot be written as a select (different shapes, side effects, early exit) is rejected. `$match` on tensor values and `$switch` are rejected. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (guard reads a non-static container), `ERR_FPE_PORT_MISMATCH` (arm shapes differ); PENDING R3-FLW-03 (`ERR_PPL_DYNAMIC_CONTROL_FLOW`) for control flow that is neither form, fallback carrier `ERR_PPL_NON_STATIC_CONTAINER`.
- **FLW-PPL-12** [norm] *Stop-grad nodes.* A `stop-grad` node forwards its input unchanged and contributes a zero VJP: the edge into it is differentiable up to the node, the edge out of it starts a new gradient scope (`FeatureConditionerStopGrad`, EMA/target networks, frozen features). It is legal only in a `ppl` region, on a data-carrying edge, and its presence makes the cut *declared*. A `stop-grad` whose removal would not change `D` (nothing differentiable on either side) yields the lint `FLW-LINT-useless-stop-grad`. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` in a `pl` region (FLW-KND-03).
- **FLW-PPL-13** [error] *Loops.* The only legal loop in a `ppl` region is a statically unrolled `loop` node: trip count a `$static` constant `<= max_unroll`, carried state held in a `$parray` (recurrent, Mamba/SSM, diffusion and Neural-ODE steps), body pure over `$param`/`$pbuf`/`$preg`; the loop is unrolled at lowering and every iteration is an ordinary stage group on `D`. A `<<-` back edge without a static trip count, `$while`/`$until`/`$loop` with a data-dependent bound and `$par_for` over runtime data are rejected. Diag: `ERR_FPE_UNGUARDED_CYCLE` (unbounded), `ERR_PPL_NON_STATIC_CONTAINER` (dynamic bound), `ERR_FPE_INPUT_TOO_LARGE` (over `max_unroll`).
- **FLW-PPL-14** [norm] *Checkpoint nodes.* A `checkpoint` node in a `ppl` region is an *activation-checkpoint boundary*: the activation at the node is stored in `$preg`, everything between the previous checkpoint (or input) and this node is recomputed during the backward pass (`CheckpointedVJP`, `SelectiveCheckpointPlan`; `policy: "full"` stores nothing but the inputs, `"selective"` stores the cheap-to-store, expensive-to-recompute tensors, `"recompute"` recomputes everything). The recomputed region MUST be pure and deterministic: it MUST NOT read non-static state or draw random numbers without a saved RNG state. The node must lie on `D`. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (impure region), `ERR_PPL_GRADIENT_PATH_CUT` (not on `D`).
- **FLW-PPL-15** [norm] *Residual and skip edges* are edges of `D` with identity VJP at the add node; the lowering keeps them as extra operands of the join/add stage and never materialises them through a non-parametric container. Diag: `ERR_PPL_GRADIENT_PATH_CUT` when a skip is routed through a mutable container.
- **FLW-PPL-16** [error] *Forbidden in `$ppl`:* `wait-event`, `io` (except host input staging stages), `$retry`/`$saga`/`$dlq`, `$switch_group` (its runtime topology swap breaks the static graph; choose the variant with `$comptime_if`), `$mirror_node` and `-.->>` edges that write state, and error edges other than a terminal abort that fails the training step (`ERR_DL_STEP_CANCELLED`, `E6027`, rolls the step back to the last committed state). Diag: `ERR_FPE_REGION_MIX` (`E1-927000003`), `ERR_PPL_NON_STATIC_CONTAINER` when the construct reads mutable state.

### 5.3.4 Lanes, scheduling and emitted structure
- **FLW-PPL-17** [error] *Lanes.* Every node of a hybrid `$ppl` belongs to exactly one lane: `dl::*` (differentiable, `$param`/`$pbuf`/`$preg`), `ml::*` (pre-fitted, frozen `$static` host state, read-only, excluded from `named_parameters()` and from the optimizer), or `bridge::*` (`StraightThrough`, `GumbelSoftmaxRouter`, `ParametricLift`, `FeatureConditionerStopGrad`). A value flowing from an `ml::*` node into a `dl::*` node MUST pass through an explicit `bridge::*` node. An `ml::*` estimator that is unfitted (`$state_ml_unfitted`) or not frozen (`FreezePipelineForPpl` / `FrozenEstimator`), or a `.fit()` call inside a node, is rejected. Diag: `ERR_PPL_UNFROZEN_ML_ESTIMATOR` (`E6005`, `FPE-E011`); a missing bridge is `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`).
- **FLW-PPL-18** [error] *Collision.* The sets of expert slot ranges, `$std::ml::Pipeline` step names, `$pdict` keys and schedulers of the `ml::*`, `dl::*` and `bridge::*` lanes MUST be pairwise disjoint (the offset table `ml_static_slots` + `dl_param_slots` of the `$ppl` container is checked for overlap). A flowchart that routes tokens to experts of both lanes MUST allocate disjoint ranges (for example `ml::*` slots `[0, 2)`, `dl::*` slots `[2, 10)`). Diag: `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`, `FPE-E010`).
- **FLW-PPL-19** [norm] *Schedule.* `PplLoweringConfig` selects `pipeline_schedule` in `gpipe`, `1f1b` (default), `interleaved_1f1b`, `zero_bubble` and `num_microbatches` (default 8). The stages of the pipeline-parallel partition are the `@ppl_stage` boundaries (FLW-PPL-20); without any annotation the whole forward graph is one stage. A schedule needs `num_microbatches >= number of stages`; otherwise the lowering warns (`FLW-LINT-bubble`) and continues. Diag: none.
- **FLW-PPL-20** [norm] *Stage partition.* `@ppl_stage("name")` starts a new pipeline-parallel stage at that node; every node belongs to the stage of the nearest preceding annotated node on the canonical topological order; a stage boundary MUST NOT cut a join from its fork (the fork/join region lies in one stage unless it is explicitly staged inside every branch). Diag: `ERR_FPE_BAD_ANNOTATION` (`E1-927000000`) for a boundary inside a SESE fork/join region.
- **FLW-PPL-21** [norm] *Backward pairing.* Each forward stage is paired with its adjoint VJP kernel by the `$ppl` driver (WUBE engine); boundary activations are stored in `$preg` / `$parray`, MoE sparse routing gradients in `$pslice`, KV/RMSNorm/RoPE state in `$pbuf`, sharded parameters in `$pshard`; `activation_checkpointing` follows FLW-PPL-14. The flowchart lowering emits only forward stages and the checkpoint/stop-grad markers; the adjoint is derived, never written by the user. Diag: none.
- **FLW-PPL-22** [norm] The generated container satisfies `PplPipelineHandle::assert_all_non_param_static()` (true by FLW-PPL-02), `parameters()` lists every `$param` of the graph exactly once in canonical node order, and `buffers()` every `$pbuf`; both orders are deterministic (FLW-DET-05). Diag: none.
- **FLW-PPL-23** [norm] Lowering order and idempotence: the three Stage 5d passes run in the fixed order of this section, a failure of a pass stops lowering (later passes still report diagnostics unrelated to the failed pass), and lowering twice gives identical output. Diag: as cited.

## 5.4 Mixing `$pl` and `$ppl` regions
- **FLW-MIX-01** [norm] *Region assignment.* Every node has region `pl` or `ppl` (or `none` in `DisplayOnly`): explicit `@region(...)` on the node > the innermost enclosing cluster with a region tag > the container keyword of the declaration. A cluster tagged `@region(ppl)` inside a `$pl` container (or vice versa) is a *mixed* graph. Diag: none.
- **FLW-MIX-02** [error] A mixed graph is legal only in these forms: (a) a `$pl` whose stage is an *embedded `$ppl`* region: a cluster tagged `ppl` that is lowered as a separate `$ppl` container and referenced as one stage (a `subroutine` node bound to the `$ppl` handle) of the enclosing `$pl`, for example an ETL pipeline feeding a training step; (b) a `$ppl` whose host-side input staging stages are `io` nodes. Any other interleaving of `pl` and `ppl` nodes (a `$pl` stage in the middle of the differentiable path, a `ppl` node inside a `$pl` loop body, a back edge crossing the boundary) is rejected. Diag: `ERR_FPE_REGION_MIX` (`E1-927000003`).
- **FLW-MIX-03** [error] A `ppl` region MUST NOT contain a nested `$pl` region or a second pipeline scheduler: the `$ppl` owns exactly one schedule (FLW-PPL-19), and host-side `ml::*` experts are lane stages of that schedule (read-only `$tier0_cache` host lanes joined through a `bridge::*` node), not a nested `$pl`. This is the `$pl`/`$ppl` scheduler collision of the conventions. Diag: `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`).
- **FLW-MIX-04** [norm] *Boundary semantics.* `pl -> ppl`: the payload is staged into `$preg` inputs (host-to-device copy through `$vmem` tier migration); non-parametric state of the `$pl` side is *not* visible inside the `$ppl` unless passed as `$static` metadata at lowering time. `ppl -> pl`: the outputs are delivered as non-parametric values (detached copies); the gradient stops at the container boundary by definition and this is not an `E6003` cut. Parameters never cross the boundary by reference. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`) when a mutable `$pl` container is captured by the `ppl` side.
- **FLW-MIX-05** [norm] *MoE collision case (summary).* In a Mixture-of-Experts flowchart the router (`$pslice` dispatch with static `top_k` and `num_experts`) fans out through a static `fork` to expert stages; `dl::*` experts are `$plist[...]` parametric stages, `ml::*` experts are frozen host stages, each group with its own disjoint slot range and `$pdict` key space (FLW-PPL-18); the combine join merges both groups through `bridge::*`; any overlap of slot ids, step names or keys, or a second scheduler, is `E6004`. Diag: `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`).
- **FLW-MIX-06** [norm] The `pl` side of a mixed graph keeps all `$pl` rules (Section 5.2); the `ppl` side keeps all `$ppl` rules (Section 5.3); the two lowerings run independently and are glued only by the boundary node. Diag: as cited.

## 5.5 The generated `$stmac`

With `PlOptions.emit_stmac` (and always for `LightweightExec`) the lowering emits the *control state machine* of the flowchart: one state per control node, so the flow can be stepped, traced, paused, resumed and serialised (`.vsm`) like any `$stmac`. The machine models the position of the control token; concurrency inside a fork is modelled by one sub-machine per branch plus the join counter in the join state.

- **FLW-FSM-01** [norm] *One struct per state (`E4001`).* Every reachable node `n` (in the canonical order of FLW-DET-05) yields exactly one `$struct: $state_<flow>_<id>` carrying `$id: <index>;` (0-based position in that order) and `$name: "<FLOW>_<ID>";` (upper snake case) plus the payload fields of FLW-FSM-03. No state is an integer, a string or an anonymous struct. Diag: `ERR_STMAC_STATE_NOT_STRUCT` (`E4001`) if an implementation ever emits one (a generator bug, never an input error).
- **FLW-FSM-02** [norm] *Form E only (`E4003`).* The machine is `$stmac: ($name <- "<flow>_fsm"; $model <- "finite-state-machines")` in the edge-list form: `$states: [...]` in canonical order, `$init: $struct:$state_<flow>_<start id>;` then one `$transition:` per control edge; Form G is never mixed in. Diag: `ERR_STMAC_MIXED_SYNTAX` (`E4003`, generator bug).
- **FLW-FSM-03** [norm] *Payload fields* by kind: `process` / `io` / `subroutine`: `u64 entered_ns <- 0;`; `decision`: `u32 taken_arm <- 0;`; `loop` and every loop header (target of a back edge): `u64 iteration <- 0; u64 max_iters <- <n>;`; `fork`: `u32 branches <- <k>;`; `join`: `u32 arrived_mask <- 0; u32 needed <- <k>;`; `wait-event`: `u64 deadline_ns <- 0;`; `error` (`retry`): `u32 attempt <- 0;`; `checkpoint`: `u64 snapshot_epoch <- 0;`; `end`: `bool ok <- true;`. Diag: none.
- **FLW-FSM-04** [norm] *Transition table.* For every control edge `u -> v` (not layout-only, not `Dotted`) emit `$transition: (from: $state_<flow>_<u>, to: $state_<flow>_<v>, on: <event>, if: <guard>);` where `event` is `clock` for a normal completion edge, `fault` for an `ErrorDetour`, `signal_<name>` for the arm of a `wait-event` and `timeout` for its timeout arm; `if:` is the edge guard (omitted when absent). Transitions leaving one source appear in declaration order, `else` last, so the first enabled transition is the one the flowchart takes (state-machine selection rule: declaration order). Diag: none.
- **FLW-FSM-05** [norm] *Guards are pure (`E4004`).* The `if:` expression is the validated pure guard of FLW-SYN-05; the generator copies it verbatim and never wraps a call with effects. Diag: `ERR_STMAC_IMPURE_GUARD` (`E4004`) was already reported at validation.
- **FLW-FSM-06** [norm] *Loops.* A `loop` node state has two outgoing transitions: the body transition `if: iteration < max_iters && <guard>` and the exit transition `else`; for a `<<-` loop the back-edge transition carries the guard conjoined with `iteration < max_iters` and its body increments the header state's `iteration` field; the `iteration` field is incremented only by transition bodies (`out:` side effects live in the transition, never in a guard). Diag: none.
- **FLW-FSM-07** [norm] *Fork and join.* A `fork` state transitions to the first state of every branch by the sub-machine start events `branch_<i>` (one sub-machine per branch named `<flow>_fsm_<fork id>_b<i>`, same Form E rules); the matching `join` state is entered when the last required branch's `end` event arrives (`arrived_mask` updated by the `join_arrive` internal transition) and leaves with `clock`. Diag: none.
- **FLW-FSM-08** [norm] *Dangling transitions and reachability (`E4014`, `E4009`).* No transition names a missing state (every edge endpoint is a reachable node by FLW-VAL-03); unreachable nodes are not emitted, so `ERR_STMAC_UNREACHABLE_STATE` (`E4009`) cannot occur for generated machines. Diag: `ERR_STMAC_DANGLING_TRANSITION` (`E4014`, generator bug).
- **FLW-FSM-09** [norm] *Determinism of the model.* The generated machine uses `$model <- "finite-state-machines"` (not the DFA model), so overlapping guards are legal and resolved by declaration order (FLW-VAL-23); `ERR_STMAC_NONDETERMINISTIC` (`E4005`) is therefore never raised for it. Diag: none.
- **FLW-FSM-10** [norm] *Execution machine of the engine.* The two machines that the engine documents (`flowchart_parser_engine_fsm`, Form G, engine Section 7; `AsyncFlowchartExecutionFSM`, Form E, engine Section 11.6) and the library lifecycle machine (`flowchart_program_orchestrator_fsm`, library Section 9) are *engine-level* machines, separate from the per-flowchart machine of this section and never mixed with it or with each other. Diag: `ERR_STMAC_MIXED_SYNTAX` (`E4003`) if mixed.

---

## 5.6 Lowering of code nodes
Code nodes are lowered by the rules of Section 13.5 (`FLW-CODE-56..71`): they are `process` nodes for stage formation and fusion (FLW-PL-04, FLW-PL-05), `definition`, `state` and service-callable nodes create no stage, the whole flowchart becomes one generated class plus one `$pl` / `$ppl` container (`$object` header item), a `$ppl` object gets the `$fw` special method, and the generated `$stmac` has one state per executable code node (FLW-CODE-66). Lowering may be run on several clones (Section 14) with identical output.

# 6. EXECUTION SEMANTICS UNDER HYPER-ASYNC

## 6.1 Execution classes

| Operation | Class | Rationale |
| :--- | :--- | :--- |
| `parse`, `verify`, `lower_pl`, `lower_ppl`, all `to_*` writers, `validate()`, `reparse_incremental` | `COMPUTE` | pure, never parks a routine; yields every 4096 nodes |
| `parse_async` / `parse_stream` above `1 MiB`, `layout_async`, `lower_*_async` above `10^4` nodes, `load_mmd_file` | `ASYNC` (`$handle[T]`, completion through `$intr`/`$intr_cycle`) | large work is chunked over the `$tc` worker pool and cancellable |
| code-node stage methods, `parse_segment`, `bind_ports`, `compile_object`; clone spawn, drain and merge | `ASYNC` by default; `COMPUTE` for a block that provably never parks; never `SYNC-GATE` (FLW-CODE-62, FLW-CLONE-30) | embedded code runs under the same model |
| node evaluation, fork branches, `exec`, `$gate`/`@event` waits, `$retry` backoff, `switch_variant` | `ASYNC` | every node dispatch returns an edge promise immediately |
| `resume_gate`, `last_trace`, `variant_metrics`, hook registration | `COMPUTE` | atomic publish / snapshot reads |
| admission commit of a verified graph (`__pipeline__` slot commit), `$rob` retire-pointer CAS, deadlock freeze | `SYNC-GATE` | the minimal internal gates of Section 6.2 |
| RCU epoch pointer publish | single atomic store (`memory_order_release`), not a gate callable by user code | library Section 6 |

## 6.2 Gates, admission and the Ring-0 waitlist

- **FLW-EXE-01** [norm] Verification (Tarjan SCC, dominators, borrow disjointness, `$ppl` passes) is pure `COMPUTE` that *precedes* admission; it is never a gate and never blocks other routines. A graph with an error-class diagnostic MUST NOT reach admission (no unverified cycle and no conflicting `++>>` mutable borrow can enter async execution). Diag: none.
- **FLW-EXE-02** [norm] *The only gates.* A flowchart execution uses exactly these `SYNC-GATE`s, all engine-owned and none callable from user code: G1 the atomic `__pipeline__` slot commit that admits a verified graph (and the single CAS of the `$rob` retire pointer, same class); G2 the deadlock freeze that pauses async edge dispatch on `cycle_deadlock_trapped`. The `$stmac` active-state-pointer commit of a generated machine is the state machine's own gate (conventions, `state-machines.md` 1.6.2). Everything else (node evaluation, forks, joins, layout, speculation) is `ASYNC`. Diag: none.
- **FLW-EXE-03** [norm] *Admission.* `execute_async` / `start <pl>` performs one G1 commit per graph (not per item); items afterwards enter through the `$tc` lanes. If no slot is free the graph waits in the Ring-0 waitlist (FLW-EXE-05) and the call returns a `$handle` immediately. Diag: none.
- **FLW-EXE-04** [norm] Every node dispatch returns a `$handle[T]` at once (no thread sleep, no busy wait); a node that has to wait (`$await`, `$gate`, timer, channel receive) is a suspension point of its routine, never an OS-thread block; completion arrives by `$intr` / `$intr_cycle` (`on_fork_branch_done`, rate ticks). Diag: none.
- **FLW-EXE-05** [norm] *Interaction with `__pipeline__`.* Under a fan-out surge, pending branches that exceed the available compute slots are held in the Ring-0 `__pipeline__` waitlist, dispatched Priority-Based First-Come-First-Executed (higher `$tc` tier first, strict FIFO inside a tier) as predecessor joins resolve dependencies. `__pipeline__` is a supervisory table distinct from userland `$pl` and `$ppl`: stage work reaches the hardware only by being submitted through (and ordered by) it. A flowchart's `@tc(p0/p1/p2)` lane is the only user-visible handle on this ordering. Diag: none.
- **FLW-EXE-06** [error] User flowcharts, node bodies, guards and generated code MUST NOT name `__pipeline__` or any engine dunder; the closed registry of the dunder rules applies (an engine dunder in user text is rejected by the language lexer). The lowering never emits one. Diag: reported by the language lexer (dunder rules); none from this subsystem.

## 6.3 Cancellation
- **FLW-EXE-07** [norm] *Cancel contract.* Dropping or cancelling the `$handle` of a running flowchart (or of one item) cancels it cooperatively: cancellation is delivered at the next suspension point of every active node, propagates along `x::x` edges (`$handle::cancel()` of the target) and down every active fork branch, runs the `$defer` blocks and RAII drops of every active scope in LIFO order, runs pending `$saga` compensations, and completes the handle with the error of the cancelled step (for `$ppl` steps `ERR_DL_STEP_CANCELLED` `E6027`, rolled back to the last committed state). Cancellation never leaves a half-written `$pass` container: a node body is atomic with respect to cancellation unless it contains an `$await`. Diag: `ERR_FCL_CANCELLED_TOKEN` (`E9688`) when a token cancelled by `ImmediateCut` reaches a non-idempotent consumer.
- **FLW-EXE-08** [norm] A cancelled join branch is cancelled before the join's successor starts; the join's payload marks it `None`; the borrows of a cancelled branch are released before any other branch of the next region may take them. Diag: none.

## 6.4 Determinism at run time
- **FLW-EXE-09** [norm] *Order of results.* Items retire in input order (the `$rob` commit pointer); the output of a pipeline is therefore a deterministic function of the input sequence regardless of stage timing. Diag: none.
- **FLW-EXE-10** [norm] *Order inside a graph.* Guards are evaluated in declaration order; fork branch results are delivered to the join in branch-index order, not completion order; a loop iteration count is a function of its guard; `$par_for` partitions are merged in index order. Therefore a graph without `first_ok`, `any`, `WaitFirstN`, `WaitAnyRace`, `ImmediateCut`, `$mirror_node`/`-.->>` drops or wall-clock guards (`$timeout`, `$deadline`) is *run-time deterministic*. Diag: none.
- **FLW-EXE-11** [norm] *Declared non-determinism.* The constructs listed in FLW-EXE-10 are timing-dependent by design. The runtime MUST record the observable choice (winning branch index, dropped item ids, timer expiry) in the `FlowchartExecutionTrace`; in *replay mode* (`$std::flowchart::exec`) the recorded choices are substituted so that a replayed run reproduces the original results exactly. A graph using them is marked `nondeterministic: true` in the IR `attrs`. Diag: none.

## 6.5 Deadlock, rate limiting, speculation
- **FLW-EXE-12** [norm] *Deadlock interception.* If a cycle deadlock, an orphan join or an unhandled graph trap is detected, the engine intercepts it before thread starvation: it takes gate G2 (freeze async edge dispatch), builds a synchronous topological order of the remaining active nodes (FLW-DET-05 restricted to them), evaluates them in single-step lock-step, drains stuck join buffers, logs the cycle diagnostic trace and resumes asynchronous processing. The execution FSM transitions `async_evaluating -> catastrophic_deadlock_fault -> sync_topological_fallback -> idle`. Diag: `ERR_FPE_DEADLOCK` (`E9285`) is recorded in the trace.
- **FLW-EXE-13** [norm] *Rate limiting.* The autonomous `$rate_limiter` meters fork depth and queue fill with non-blocking token buckets (replenished by the `$intr_cycle` `flow_fork_rate_tick`); a throttled fork waits in `$state_aflow_rate_throttled` until back-pressure clears; the limiter never blocks a thread and never drops items (it delays). Diag: none.
- **FLW-EXE-17** [norm] *Speculation.* `$spec_predict` pre-arms the frames and pre-stages payloads of the next `K` decision targets in free `$vmem`; if a decision takes the alternate arm, the pre-staged frames are repurposed with zero re-allocation (near-miss reuse); speculation is a pure optimisation: it MUST NOT change results or effects (a speculated arm has no observable effect until its branch tag retires through the `$rob`). Diag: none.

## 6.6 Resumability and checkpointing
- **FLW-EXE-14** [norm] *Snapshot content.* A `checkpoint` node (or `$gate` park) snapshots, in this order: the graph content hash (FLW-DET-03), the control position (node id and loop iteration counters), the token payload (serialised with the model-format library), the mutable `$pass` containers named by the node's resume set (`$own`/`$mut_ref` bindings; `$ref` and `$static` bindings are re-bound by name), `join` arrival masks of the enclosing regions, the active `$switch_group` epoch and variant, the `$retry` attempt counters and the pending `$saga` cursor. The snapshot is written to the tier named by `@checkpoint(to: ...)` (default `$tier5_storage`, a `.vsm`/`.vpl` blob) and is *atomic*: the previous snapshot stays valid until the new one is durable (strict durability fence, the only gate involved). Diag: `ERR_FCL_CHECKPOINT_MISMATCH` (`E1-967000000`, for resume); write failures use the storage library's diagnostics.
- **FLW-EXE-15** [error] *Resume.* `resume` re-enters the flowchart at the node *after* the checkpoint with the restored payload and state. It MUST refuse a snapshot whose graph content hash differs from the loaded graph, whose version is unknown, or whose resume set cannot be re-bound. Nodes before the checkpoint are not re-executed; a node after it that is not `@idempotent` MUST NOT run twice for one snapshot. Diag: `ERR_FCL_JSON_IR_VERSION` (`E9682`, version) / `ERR_FCL_CHECKPOINT_MISMATCH` (`E1-967000000`, hash or resume set).
- **FLW-EXE-16** [norm] A parked `$gate` is a snapshot point implicitly: after a process restart `resume_gate(node, token)` on the restored graph continues the parked token; `resume_gate` on a node that is not parked is `ERR_FCL_UNKNOWN_GATE` (`E9675`). Diag: `ERR_FCL_UNKNOWN_GATE`.
- **FLW-EXE-18** [norm] *`$ppl` execution.* `forward_backward_microbatches` is `ASYNC` and completes through `$intr_cycle`; the pipeline-parallel schedule overlaps stages across microbatches; a `checkpoint` in a `ppl` region is not a durable snapshot but a recompute boundary (FLW-PPL-14); a durable training checkpoint is taken by the optimizer/`WeightsUpdateEngine` outside the flowchart. Diag: none.
- **FLW-EXE-19** [norm] *Hooks.* Hook points (`OnNodePre`, `OnEdgeTransfer`, `OnForkScatter`, `OnJoinGather`, `OnPplVjpStage`, ...) are `COMPUTE`, lock-free, and observe only; a hook that raises is isolated and detached; with zero hooks each point is one predicted-not-taken branch. Diag: `ERR_FCL_HOOK_REGISTRATION` (`E9686`) for an unknown target.

---

# 7. LAYOUT AND RENDERING RULES

## 7.1 Layout algorithm (normative choices)
Layout is `COMPUTE` for small graphs and `ASYNC` (`layout_async -> $handle[LaidOutGraph]`, cancellable) above `2,000` nodes; the synchronous `layout` is allowed only on graphs of at most `2,000` nodes in `$test` and CLI contexts.

- **FLW-LAY-01** [norm] *Phases.* (1) cycle removal by greedy feedback-arc-set (Eades-Lin-Smyth, `O(E)`) reversing back edges only (declared back edges first, then arcs chosen by the heuristic in declaration order); (2) layering by network-simplex ranking (default `Ranker::NetworkSimplex`; `TightTree`, `LongestPath` selectable) with long edges split into virtual dummy nodes (one per crossed rank); (3) crossing minimisation by alternating down/up barycenter sweeps with transpose refinement, default 24 sweeps; (4) coordinate assignment by Brandes-Koepf with the four alignments (up-left, up-right, down-left, down-right) averaged in this fixed order; (5) edge routing (`Splines`, `Polyline` or `Orthogonal`). ELK algorithms (`layered`, `mrtree`, `force`, `stress`, `radial`, `box`, `disco`) are selected by `config.layout: elk`; `OrthogonalHardware` draws stages as columns and latches as bars. Diag: `ERR_FPE_LAYOUT_FAILED` (`E9286`) when no phase can produce a layout.
- **FLW-LAY-02** [norm] *Determinism and tie-breaking.* Every tie is broken by declaration index (FLW-NRM-13): the initial order inside a rank is the DFS preorder following out-edges in declaration order; equal barycenters keep the previous relative order (stable sort); the network-simplex entering/leaving edge choice picks the smallest `(tail index, head index)`; Brandes-Koepf conflict marking and block alignment scan left to right, nodes by index; cluster contents are laid out recursively and their order inside a rank follows the first mention of their members. Output is byte-identical across x86-64 and ARM64 and across thread counts. Diag: none.
- **FLW-LAY-03** [norm] *Budgets are work units, not time.* The fallback to `LongestPath` + 4 barycenter sweeps is triggered by a deterministic *work budget* (`max_layout_work`, abstract edge-visit units derived from `max_runtime_ms` by the fixed ratio `25_000` units per millisecond), never by reading the wall clock; `max_runtime_ms` therefore documents the budget and does not make results depend on machine speed. Cancellation through the handle is the only wall-clock-dependent exit and returns a cancelled handle, never a partial layout. Graphs above `100,000` nodes use the linear-time heuristic from the start. Diag: none.
- **FLW-LAY-04** [norm] *Geometry invariants of every laid-out graph (property L-GEO).* No two node boxes of the same cluster overlap; a node inside a cluster lies inside the cluster box (padding `cluster_padding`, default 15); along every forward edge `rank(target) > rank(source)` (back edges reversed during layout point upward and are re-reversed when drawn); edge routes do not cross node boxes except their endpoints; coordinates are multiples of 1/64 (FLW-DET-04). Diag: `ERR_FPE_LAYOUT_FAILED`.
- **FLW-LAY-05** [norm] Layout-only edges (`Invisible`, `Open`) take part in ranking as weight-1 constraints in layout and nowhere else; `rank_span` of a link adds that many ranks minimum. `fixed_pos` (set by an `OnSugiyamaLayout` hook) pins a node; pinned nodes keep their coordinates and constrain their neighbours. Diag: none.

## 7.2 Back-ends

| Back-end | Writer | Round trip | Normative rules |
| :--- | :--- | :-: | :--- |
| Mermaid | `to_mermaid(highlight_hot_path)` | yes | FLW-MER-10; deterministic order of statements: header, directives, clusters, nodes, edges (IR order), `classDef`, `class`, `linkStyle` |
| Graphviz DOT | `to_dot()` | export | FLW-DOT-02, shown in ` ```text ` |
| SVG | `to_svg(SvgStyle)` | export | FLW-RND-02 |
| JSON IR | `to_json_ir()` | yes | FLW-IR-02, FLW-IR-05 |
| Text art | `to_ansi_box(BoxStyle, AnsiTheme)`, `to_ansi_ascii()`, `display()` | export | FLW-RND-03 |
| PNG / PDF | via `$std::graphics` consuming the SVG | export | outside this subsystem |

- **FLW-RND-01** [norm] Writers are `COMPUTE`, `O(V + E)`, and MUST fail with `ERR_FPE_RENDER_TARGET` (`E9289`) only when the target cannot express the graph (for example `AsciiPlain` for a non-Latin label with no fallback glyph is replaced by `?` and warns instead; a target that has no notion of clusters prints them as comments). Writers never execute code, never read the file system and never include a timestamp. Diag: `ERR_FPE_RENDER_TARGET`; `ERR_FCL_RENDER_IO` (`E9681`) for an exporter write failure.
- **FLW-RND-02** [norm] SVG: no `<script>`, no event attributes, no external references (no `href`/`xlink:href` except `#` fragments), ids derived deterministically (`n<index>`, `e<index>`, `c<index>` in IR order), numbers printed with at most two decimals and without trailing zeros, text escaped (`& < > " '`), bidirectional control characters in labels escaped, `<title>` / `<desc>` from `accTitle` / `accDescr`, `<br/>` in labels becomes separate `<tspan>` lines, markdown strings become styled `<tspan>`s. Diag: `ERR_FPE_UNSAFE_URL` when a click target is unsafe (FLW-MER-07).
- **FLW-RND-03** [norm] Text art: box glyph sets are `UnicodeRounded`, `UnicodeSharp`, `DoubleLine`, `HeavyBold`, `AsciiPlain`; labels wrap at `max_label_width` on grapheme-cluster boundaries and cell width follows the East-Asian-Width table; edges use `──▶`, `══▶`, `╌╌▶` (standard, thick, dotted) with ASCII fallbacks `-->`, `==>`, `..>`; the 7-bit `AsciiPlain` style is selected automatically when the terminal reports no UTF-8; live heatmaps (`highlight_hot_path`) change only colour, never geometry. Diag: none.
- **FLW-RND-04** [norm] A render is a pure function of `(laid-out graph, style, theme)`: the same inputs give the same bytes; theme colours are table values (`Mono`, `DarkSlate`, `HighContrast`, `NeonPipeline`), never environment-dependent. Diag: none.

---

# 8. INCREMENTAL REPARSE AND DIFF RULES

- **FLW-INC-01** [norm] *Delta.* `reparse_incremental($mut_ref g, $ref d)` accepts `FlowchartEditDelta {byte_start, old_len, new_text}`; several deltas in one batch MUST be sorted by `byte_start` and non-overlapping, and are applied as one transaction (all or none). A delta that refers to a document version older than the engine's current version is rejected. Diag: `ERR_FPE_STALE_DELTA` (`E9288`, the caller rebases on the latest text).
- **FLW-INC-02** [norm] *Damage region.* The damage region is the byte range of the edit expanded to the enclosing statement boundaries (`;`, newline, the enclosing `{ ... }` of the nearest `$subgraph`/`$variant`/island), then widened by one token on each side so multi-character operators re-lex correctly. Only the damage region is re-indexed (the 64-byte structural masks of untouched blocks are shifted by the delta length, not recomputed) and re-tokenised with the lexer mode stack restored from the snapshot at the region start. Diag: none.
- **FLW-INC-03** [norm] *Reuse.* AST nodes outside the region are reused when their span hash (`xxh3` of normalised token kinds and literal text) is unchanged; reused nodes are re-parented, never copied, and spans after the edit are adjusted by arithmetic offset. Diag: none.
- **FLW-INC-04** [norm] *Local re-verification.* Tarjan SCC and dominators are updated only for SCCs and scopes that contain a changed node or edge (dirty bits propagated to the condensation DAG); the borrow analysis re-runs only on affected forks; the regions of the program-structure tree are recomputed for the enclosing SESE regions only; layout uses the previous ranks and orders as a warm start (so interactive edits move few nodes). Diag: none.
- **FLW-INC-05** [norm] *Fallback.* If the damage region exceeds `25%` of the document, or the edit changes the dialect header (frontmatter, `%%{init}%%`, the first line, the container keyword), a full parse runs. Diag: none.
- **FLW-INC-06** [norm] *Equivalence invariant.* For every edit sequence `reparse_incremental(edits)` yields a graph *structurally equal* to `parse(text_after_edits)`: same nodes, edges, clusters, styles, spans, diagnostics (including ordering), generated ids and content hash. Because edge ids are ordinals (FLW-IDN-05) an insertion renumbers the following edges: the incremental result MUST renumber exactly as a full parse does and report the mapping `id_map {old -> new}` for tooling. Diag: none.
- **FLW-INC-07** [norm] *Diff.* `FlowchartGraph::diff(a, b)` is defined on isomorphism by id (FLW-IDN-04): added/removed nodes and edges (an edge is identified by `(from, to, kind, guard, variant, error)`), changed attributes (label, shape, kind, annotations, bodies by hash), moved clusters; its result is ordered by declaration order of `b` then `a` and is deterministic. Layout coordinates and styles are reported separately as `presentation` changes and never as semantic changes. Diag: none.
- **FLW-INC-09** [norm] Code blocks are atomic damage units and edits are re-checked by signature (FLW-CODE-72); clone-parallel re-parse never changes the result (FLW-CLONE-32). Diag: none.
- **FLW-INC-08** [norm] Cost target: `O(damage + affected_SCC_size + affected_layers)`, `< 0.4 ms` for a single-node edit on a 5,000-node graph, no heap allocation on the hot path (arena reuse). Diag: none.

---

# 9. DIAGNOSTICS TABLE

The table is generated from the rules of Sections 1-8: every rule with an input-facing diagnostic appears once per variant it may raise. Severity `E` = error, `W` = warning, `C` = condition-dependent (see the rule). Codes of the form `E1-9nnnnnnnn` are overflow-band codes (registry Section 8.5.6); a row marked `fallback carrier` (only R3-FLW-03) shows the variant actually emitted until the pending variant exists (FLW-DGN-03).

| Rule | Sev | Variant | Code | Note |
| :--- | :-: | :--- | :-: | :--- |
| `FLW-SCP-04` | N | `ERR_FPE_BAD_ANNOTATION` | `E1-927000000` | |
| `FLW-LEX-01` | E | `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` | `E9270` |  |
| `FLW-LEX-03` | E | `ERR_FPE_INVALID_UTF8` | `E9284` |  |
| `FLW-LEX-06` | N | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-LEX-07` | N | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-LEX-08` | N | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-LEX-08` | N | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-SYN-01` | E | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-SYN-01` | E | `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` | `E9270` |  |
| `FLW-SYN-01` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-SYN-04` | E | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-SYN-04` | E | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` |  |
| `FLW-SYN-04` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-SYN-05` | E | `ERR_STMAC_IMPURE_GUARD` | `E4004` |  |
| `FLW-SYN-08` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-SYN-09` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-SYN-10` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-SYN-11` | E | `ERR_FPE_UNKNOWN_SHAPE` | `E9278` |  |
| `FLW-SYN-14` | N | `ERR_FPE_NESTING_TOO_DEEP` | `E9282` |  |
| `FLW-SYN-15` | N | `ERR_FPE_NO_ENTRY` | `E9280` |  |
| `FLW-ANN-01` | E | `ERR_FPE_BAD_ANNOTATION` | `E1-927000000` | |
| `FLW-ANN-02` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-ANN-03` | E | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-ANN-04` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-ANN-06` | E | `ERR_FPE_BAD_ANNOTATION` | `E1-927000000` | |
| `FLW-MER-01` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-MER-02` | E | `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` | `E9270` |  |
| `FLW-MER-03` | N | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-MER-05` | N | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` |  |
| `FLW-MER-06` | N | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-MER-07` | E | `ERR_FPE_UNSAFE_URL` | `E9283` |  |
| `FLW-MER-08` | N | `ERR_FCL_BIND_MISSING` | `E9677` |  |
| `FLW-MER-08` | N | `ERR_FCL_BIND_TYPE_MISMATCH` | `E9678` |  |
| `FLW-MER-09` | N | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-DOT-01` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-DOT-02` | N | `ERR_FPE_RENDER_TARGET` | `E9289` |  |
| `FLW-IR-01` | N | `ERR_FCL_JSON_IR_VERSION` | `E9682` |  |
| `FLW-IR-01` | N | `ERR_FCL_INTERNAL` | `E9689` |  |
| `FLW-KND-02` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-KND-03` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-KND-03` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | mutable runtime value in a `ppl` region |
| `FLW-KND-03` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-IDN-01` | E | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-IDN-03` | N | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-IDN-05` | N | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-IDN-06` | N | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-NRM-03` | N | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` |  |
| `FLW-NRM-04` | N | `ERR_FPE_NO_ENTRY` | `E9280` |  |
| `FLW-NRM-05` | N | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-NRM-08` | N | `ERR_FPE_UNCLOSED_SHAPE` | `E9271` |  |
| `FLW-NRM-12` | N | `ERR_FPE_NO_ENTRY` | `E9280` |  |
| `FLW-VAL-01` | C | `ERR_FPE_NO_ENTRY` | `E9280` |  |
| `FLW-VAL-02` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-VAL-03` | W | `ERR_FPE_UNREACHABLE_NODE` | `E9279` |  |
| `FLW-VAL-04` | W | `ERR_FPE_NO_ENTRY` | `E9280` |  |
| `FLW-VAL-05` | W | `ERR_FPE_UNREACHABLE_NODE` | `E9279` |  |
| `FLW-VAL-06` | C | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-11` | C | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-12` | E | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-13` | N | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-14` | C | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-19a` | W | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-20` | E | `ERR_FPE_DECISION_NOT_EXHAUSTIVE` | `E1-927000001` | |
| `FLW-VAL-21` | C | `ERR_FPE_DECISION_NOT_EXHAUSTIVE` | `E1-927000001` | |
| `FLW-VAL-22` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-VAL-24` | E | `ERR_STMAC_IMPURE_GUARD` | `E4004` |  |
| `FLW-VAL-24a` | E | `ERR_FPE_VARIANT_DIVERGENCE` | `E9276` |  |
| `FLW-VAL-24a` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-VAL-25` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-VAL-25a` | N | `ERR_FCL_BIND_MISSING` | `E9677` |  |
| `FLW-VAL-25a` | N | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-VAL-15` | E | `ERR_FPE_FORK_JOIN_MISMATCH` | `E1-927000002` | |
| `FLW-VAL-16` | E | `ERR_FPE_FORK_JOIN_MISMATCH` | `E1-927000002` | |
| `FLW-VAL-17` | N | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-VAL-17` | N | `ERR_FPE_DEADLOCK` | `E9285` |  |
| `FLW-VAL-18` | E | `ERR_FPE_DEADLOCK` | `E9285` |  |
| `FLW-VAL-19` | E | `ERR_FPE_FORK_BORROW_CONFLICT` | `E9274` |  |
| `FLW-VAL-28` | E | `ERR_FPE_JUMP_SCOPE` | `E9273` |  |
| `FLW-VAL-29` | N | `ERR_FPE_JUMP_SCOPE` | `E9273` |  |
| `FLW-VAL-29` | N | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-VAL-26` | E | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-VAL-31` | E | `ERR_FPE_VARIANT_DIVERGENCE` | `E9276` |  |
| `FLW-VAL-31` | E | `ERR_FCL_WEIGHTS_INVALID` | `E9674` |  |
| `FLW-VAL-31` | E | `ERR_FCL_UNKNOWN_VARIANT` | `E9671` |  |
| `FLW-VAL-31` | E | `ERR_FCL_UNKNOWN_SWITCH_GROUP` | `E9670` |  |
| `FLW-VAL-32` | E | `ERR_FCL_GATE_TIMEOUT` | `E9676` |  |
| `FLW-PL-01` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-PL-06` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-PL-12` | N | `ERR_FPE_FORK_BORROW_CONFLICT` | `E9274` |  |
| `FLW-PL-14` | N | `ERR_FPE_JUMP_SCOPE` | `E9273` |  |
| `FLW-PL-15` | N | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` |  |
| `FLW-PL-16` | N | `ERR_FCL_RETRY_EXHAUSTED` | `E9684` |  |
| `FLW-PL-16` | N | `ERR_FCL_SAGA_COMPENSATION_FAILED` | `E9683` |  |
| `FLW-PL-17` | N | `ERR_FCL_UNKNOWN_GATE` | `E9675` |  |
| `FLW-PL-18` | N | `ERR_FCL_SWITCH_DRAIN_TIMEOUT` | `E9672` |  |
| `FLW-PL-18` | N | `ERR_FCL_CIRCUIT_OPEN` | `E9673` |  |
| `FLW-PL-19` | N | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-PL-20` | N | `ERR_FCL_INTERNAL` | `E9689` |  |
| `FLW-PL-22` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-PL-24` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-PL-25` | N | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-PL-29` | N | `ERR_FPE_DEADLOCK` | `E9285` |  |
| `FLW-PPL-02` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-PPL-03` | N | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-PPL-04` | E | `ERR_NON_PARAMETRIC_GRAD_CONTAINER` | `E6001` |  |
| `FLW-PPL-06` | E | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-PPL-07` | N | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-PPL-08` | E | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-PPL-09` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | fallback carrier; pending `ERR_PPL_DYNAMIC_CONTROL_FLOW` (R3-FLW-03) |
| `FLW-PPL-10` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-PPL-10` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-PPL-11` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | fallback carrier; pending `ERR_PPL_DYNAMIC_CONTROL_FLOW` (R3-FLW-03) |
| `FLW-PPL-11` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` | fallback carrier; pending `ERR_PPL_DYNAMIC_CONTROL_FLOW` (R3-FLW-03) |
| `FLW-PPL-12` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-PPL-13` | E | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` |  |
| `FLW-PPL-13` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-PPL-13` | E | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` |  |
| `FLW-PPL-14` | N | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-PPL-14` | N | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-PPL-15` | N | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-PPL-16` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-PPL-16` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | mutable runtime value in a `ppl` region |
| `FLW-PPL-16` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-PPL-17` | E | `ERR_PPL_UNFROZEN_ML_ESTIMATOR` | `E6005` |  |
| `FLW-PPL-17` | E | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` |  |
| `FLW-PPL-18` | E | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` |  |
| `FLW-PPL-20` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-MIX-02` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-MIX-03` | E | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` |  |
| `FLW-MIX-04` | N | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-MIX-05` | N | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` |  |
| `FLW-FSM-01` | N | `ERR_STMAC_STATE_NOT_STRUCT` | `E4001` |  |
| `FLW-FSM-02` | N | `ERR_STMAC_MIXED_SYNTAX` | `E4003` |  |
| `FLW-FSM-05` | N | `ERR_STMAC_IMPURE_GUARD` | `E4004` |  |
| `FLW-FSM-08` | N | `ERR_STMAC_DANGLING_TRANSITION` | `E4014` |  |
| `FLW-FSM-10` | N | `ERR_STMAC_MIXED_SYNTAX` | `E4003` |  |
| `FLW-EXE-07` | N | `ERR_FCL_CANCELLED_TOKEN` | `E9688` |  |
| `FLW-EXE-12` | N | `ERR_FPE_DEADLOCK` | `E9285` |  |
| `FLW-EXE-14` | N | `ERR_FCL_CHECKPOINT_MISMATCH` | `E1-967000000` | |
| `FLW-EXE-15` | E | `ERR_FCL_JSON_IR_VERSION` | `E9682` | version |
| `FLW-EXE-15` | E | `ERR_FCL_CHECKPOINT_MISMATCH` | `E1-967000000` | hash or resume set |
| `FLW-EXE-16` | N | `ERR_FCL_UNKNOWN_GATE` | `E9675` |  |
| `FLW-EXE-19` | N | `ERR_FCL_HOOK_REGISTRATION` | `E9686` |  |
| `FLW-LAY-01` | N | `ERR_FPE_LAYOUT_FAILED` | `E9286` |  |
| `FLW-LAY-04` | N | `ERR_FPE_LAYOUT_FAILED` | `E9286` |  |
| `FLW-RND-01` | N | `ERR_FPE_RENDER_TARGET` | `E9289` |  |
| `FLW-RND-01` | N | `ERR_FCL_RENDER_IO` | `E9681` |  |
| `FLW-RND-02` | N | `ERR_FPE_UNSAFE_URL` | `E9283` |  |
| `FLW-INC-01` | N | `ERR_FPE_STALE_DELTA` | `E9288` |  |
| `FLW-INT-01` | N | `ERR_FCL_BIND_MISSING` | `E9677` |  |
| `FLW-INT-02` | E | `ERR_FCL_INTEROP_UNSUPPORTED` | `E9687` |  |
| `FLW-INT-04` | N | `ERR_FPE_RENDER_TARGET` | `E9289` |  |
| `FLW-INT-05` | N | `ERR_FCL_INTEROP_UNSUPPORTED` | `E9687` |  |
| `FLW-INT-05` | N | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` |  |
| `FLW-CODE-01` | E | `ERR_FPE_CODE_SYNTAX` | `E1-927000005` | malformed form |
| `FLW-CODE-03` | E | `ERR_FPE_CODE_SYNTAX` | `E1-927000005` | fence shorter than 3 |
| `FLW-CODE-03` | E | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` | fence longer than `max_fence_len` |
| `FLW-CODE-04` | E | `ERR_FPE_CODE_FENCE_UNCLOSED` | `E1-927000004` | unclosed or premature fence |
| `FLW-CODE-05` | E | `ERR_FPE_CODE_FENCE_UNCLOSED` | `E1-927000004` | |
| `FLW-CODE-06` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | info string is not `vetra` |
| `FLW-CODE-09` | E | `E0812` | `E0812` | unterminated `/?` in a block (language lexer) |
| `FLW-CODE-10` | E | `ERR_FPE_CODE_SYNTAX` | `E1-927000005` | |
| `FLW-CODE-11` | E | `ERR_FPE_CODE_KIND_CONFLICT` | `E1-927000008` | island body or marker with a code body |
| `FLW-CODE-12` | E | `ERR_FPE_INPUT_TOO_LARGE` | `E9281` | bytes, nodes, ports |
| `FLW-CODE-12` | E | `ERR_FPE_NESTING_TOO_DEEP` | `E9282` | |
| `FLW-CODE-13` | E | `ERR_FPE_INVALID_UTF8` | `E9284` | |
| `FLW-CODE-15` | E | `ERR_FPE_CODE_SYNTAX` | `E1-927000005` | embedded parse error |
| `FLW-CODE-16` | E | `ERR_FPE_CODE_SYNTAX` | `E1-927000005` | |
| `FLW-CODE-17` | E | `ERR_FPE_CODE_KIND_CONFLICT` | `E1-927000008` | |
| `FLW-CODE-19` | E | `ERR_FPE_CODE_KIND_CONFLICT` | `E1-927000008` | inadmissible override |
| `FLW-CODE-19` | E | `ERR_FPE_BAD_ANNOTATION` | `E1-927000000` | unknown argument |
| `FLW-CODE-20` | E | `ERR_FPE_CODE_DEF_CONFLICT` | `E1-927000012` | duplicate, cyclic, executable edge |
| `FLW-CODE-21` | E | `ERR_FPE_CODE_KIND_CONFLICT` | `E1-927000008` | no or several entry candidates |
| `FLW-CODE-21` | E | `ERR_FPE_CODE_DEF_CONFLICT` | `E1-927000012` | duplicate entry name |
| `FLW-CODE-22` | E | `ERR_FPE_CODE_STATE_SCOPE` | `E1-927000013` | |
| `FLW-CODE-24` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | `$ppl` outside a compatible region |
| `FLW-CODE-24` | E | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` | `$pl` inside `ppl` |
| `FLW-CODE-25` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | |
| `FLW-CODE-27` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` | uninferable result type |
| `FLW-CODE-28` | E | `ERR_FPE_CODE_EXPORT_CONFLICT` | `E1-927000010` | |
| `FLW-CODE-30` | E | `ERR_FPE_CODE_UNBOUND_INPUT` | `E1-927000006` | unknown `src` |
| `FLW-CODE-30` | E | `ERR_FPE_CODE_AMBIGUOUS_BINDING` | `E1-927000007` | duplicate `dst` |
| `FLW-CODE-31` | E | `ERR_FPE_CODE_AMBIGUOUS_BINDING` | `E1-927000007` | payload larger than inputs |
| `FLW-CODE-32` | E | `ERR_FPE_CODE_CALL_ARITY` | `E1-927000011` | |
| `FLW-CODE-32` | E | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` | call cycle |
| `FLW-CODE-34` | E | `ERR_FPE_FORK_BORROW_CONFLICT` | `E9274` | |
| `FLW-CODE-35` | E | `ERR_FPE_CODE_AMBIGUOUS_BINDING` | `E1-927000007` | |
| `FLW-CODE-37` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` | |
| `FLW-CODE-39` | E | `ERR_FPE_CODE_UNBOUND_INPUT` | `E1-927000006` | |
| `FLW-CODE-39` | E | `ERR_FPE_CODE_AMBIGUOUS_BINDING` | `E1-927000007` | |
| `FLW-CODE-40` | E | `ERR_FPE_CODE_DEF_CONFLICT` | `E1-927000012` | |
| `FLW-CODE-42` | E | `ERR_FPE_FORK_BORROW_CONFLICT` | `E9274` | |
| `FLW-CODE-43` | E | `ERR_FPE_CODE_STATE_SCOPE` | `E1-927000013` | |
| `FLW-CODE-44` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | non-abort error edge in `ppl` |
| `FLW-CODE-46` | E | `E0801` | `E0801` | engine dunder (language lexer; `E0802`, `E0803`, `E0808` by scope) |
| `FLW-CODE-47` | E | `ERR_FPE_CODE_FORBIDDEN_CONSTRUCT` | `E1-927000009` | |
| `FLW-CODE-49` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | |
| `FLW-CODE-50` | E | `ERR_NON_PARAMETRIC_GRAD_CONTAINER` | `E6001` | |
| `FLW-CODE-50` | E | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` | |
| `FLW-CODE-51` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | fallback carrier; pending `ERR_PPL_DYNAMIC_CONTROL_FLOW` (R3-FLW-03) |
| `FLW-CODE-53` | E | `ERR_STMAC_IMPURE_GUARD` | `E4004` | |
| `FLW-CODE-54` | E | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` | |
| `FLW-CODE-55` | W | `ERR_FPE_UNREACHABLE_NODE` | `E9279` | |
| `FLW-CODE-56` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-CODE-58` | E | `ERR_FCL_INSTANTIATE_ARGS` | `E1-967000004` | |
| `FLW-CODE-61` | E | `ERR_FPE_BAD_ANNOTATION` | `E1-927000000` | |
| `FLW-CODE-65` | E | `ERR_FPE_REGION_MIX` | `E1-927000003` | |
| `FLW-CODE-74` | E | `ERR_FCL_JSON_IR_VERSION` | `E9682` | |
| `FLW-CODE-75` | E | `ERR_FPE_RENDER_TARGET` | `E9289` | |
| `FLW-CLONE-10` | C | `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` | `E1-927000015` | only with `strict` |
| `FLW-CLONE-12` | C | `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` | `E1-927000015` | only with `strict` |
| `FLW-CLONE-16` | C | `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` | `E1-927000015` | only with `strict` |
| `FLW-CLONE-17` | E | `ERR_FCL_PARALLEL_POLICY_INVALID` | `E1-967000006` | |
| `FLW-CLONE-20` | C | `ERR_FPE_CLONE_BUDGET_EXCEEDED` | `E1-927000014` | only with `strict` |
| `FLW-CLONE-23` | E | `ERR_FCL_CLONE_FAULT` | `E1-967000007` | retries and fallback exhausted |
| `FLW-CLONE-24` | E | `ERR_FCL_CANCELLED_TOKEN` | `E9688` | |
| `FLW-CLONE-25` | E | `ERR_FPE_CLONE_DIVERGENCE` | `E1-927000016` | engine bug detector |
| `FLW-CLONE-27` | E | `ERR_FPE_CLONE_DIVERGENCE` | `E1-927000016` | `verify_parallel` |

Variant -> code reference (every variant is registered: classic codes, or overflow-band codes of the registry rule R3-REG-04):

| Variant | Code | Enum | Variant | Code | Enum |
| :--- | :-: | :--- | :--- | :-: | :--- |
| `ERR_STMAC_STATE_NOT_STRUCT` | `E4001` | `StmacError` | `ERR_STMAC_MIXED_SYNTAX` | `E4003` | `StmacError` |
| `ERR_STMAC_IMPURE_GUARD` | `E4004` | `StmacError` | `ERR_STMAC_DANGLING_TRANSITION` | `E4014` | `StmacError` |
| `ERR_NON_PARAMETRIC_GRAD_CONTAINER` | `E6001` | `DlError` | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | `DlError` |
| `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` | `DlError` | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` | `DlError` |
| `ERR_PPL_UNFROZEN_ML_ESTIMATOR` | `E6005` | `DlError` | `ERR_FPE_AMBIGUOUS_MERMAID_TOKEN` | `E9270` | `FlowchartError` |
| `ERR_FPE_UNCLOSED_SHAPE` | `E9271` | `FlowchartError` | `ERR_FPE_UNGUARDED_CYCLE` | `E9272` | `FlowchartError` |
| `ERR_FPE_JUMP_SCOPE` | `E9273` | `FlowchartError` | `ERR_FPE_FORK_BORROW_CONFLICT` | `E9274` | `FlowchartError` |
| `ERR_FPE_PORT_MISMATCH` | `E9275` | `FlowchartError` | `ERR_FPE_VARIANT_DIVERGENCE` | `E9276` | `FlowchartError` |
| `ERR_FPE_DUP_NODE_ID` | `E9277` | `FlowchartError` | `ERR_FPE_UNKNOWN_SHAPE` | `E9278` | `FlowchartError` |
| `ERR_FPE_UNREACHABLE_NODE` | `E9279` | `FlowchartError` | `ERR_FPE_NO_ENTRY` | `E9280` | `FlowchartError` |
| `ERR_FPE_INPUT_TOO_LARGE` | `E9281` | `FlowchartError` | `ERR_FPE_NESTING_TOO_DEEP` | `E9282` | `FlowchartError` |
| `ERR_FPE_UNSAFE_URL` | `E9283` | `FlowchartError` | `ERR_FPE_INVALID_UTF8` | `E9284` | `FlowchartError` |
| `ERR_FPE_DEADLOCK` | `E9285` | `FlowchartError` | `ERR_FPE_LAYOUT_FAILED` | `E9286` | `FlowchartError` |
| `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | `FlowchartError` | `ERR_FPE_STALE_DELTA` | `E9288` | `FlowchartError` |
| `ERR_FPE_RENDER_TARGET` | `E9289` | `FlowchartError` | `ERR_FCL_UNKNOWN_SWITCH_GROUP` | `E9670` | `FlowchartLibError` |
| `ERR_FCL_UNKNOWN_VARIANT` | `E9671` | `FlowchartLibError` | `ERR_FCL_SWITCH_DRAIN_TIMEOUT` | `E9672` | `FlowchartLibError` |
| `ERR_FCL_CIRCUIT_OPEN` | `E9673` | `FlowchartLibError` | `ERR_FCL_WEIGHTS_INVALID` | `E9674` | `FlowchartLibError` |
| `ERR_FCL_UNKNOWN_GATE` | `E9675` | `FlowchartLibError` | `ERR_FCL_GATE_TIMEOUT` | `E9676` | `FlowchartLibError` |
| `ERR_FCL_BIND_MISSING` | `E9677` | `FlowchartLibError` | `ERR_FCL_BIND_TYPE_MISMATCH` | `E9678` | `FlowchartLibError` |
| `ERR_FCL_RENDER_IO` | `E9681` | `FlowchartLibError` | `ERR_FCL_JSON_IR_VERSION` | `E9682` | `FlowchartLibError` |
| `ERR_FCL_SAGA_COMPENSATION_FAILED` | `E9683` | `FlowchartLibError` | `ERR_FCL_RETRY_EXHAUSTED` | `E9684` | `FlowchartLibError` |
| `ERR_FCL_HOOK_REGISTRATION` | `E9686` | `FlowchartLibError` | `ERR_FCL_INTEROP_UNSUPPORTED` | `E9687` | `FlowchartLibError` |
| `ERR_FCL_CANCELLED_TOKEN` | `E9688` | `FlowchartLibError` | `ERR_FCL_INTERNAL` | `E9689` | `FlowchartLibError` |
| `ERR_FPE_BAD_ANNOTATION` | `E1-927000000` | `FlowchartError` | `ERR_FPE_DECISION_NOT_EXHAUSTIVE` | `E1-927000001` | `FlowchartError` |
| `ERR_FPE_FORK_JOIN_MISMATCH` | `E1-927000002` | `FlowchartError` | `ERR_FPE_REGION_MIX` | `E1-927000003` | `FlowchartError` |
| `ERR_FPE_CODE_FENCE_UNCLOSED` | `E1-927000004` | `FlowchartError` | `ERR_FPE_CODE_SYNTAX` | `E1-927000005` | `FlowchartError` |
| `ERR_FPE_CODE_UNBOUND_INPUT` | `E1-927000006` | `FlowchartError` | `ERR_FPE_CODE_AMBIGUOUS_BINDING` | `E1-927000007` | `FlowchartError` |
| `ERR_FPE_CODE_KIND_CONFLICT` | `E1-927000008` | `FlowchartError` | `ERR_FPE_CODE_FORBIDDEN_CONSTRUCT` | `E1-927000009` | `FlowchartError` |
| `ERR_FPE_CODE_EXPORT_CONFLICT` | `E1-927000010` | `FlowchartError` | `ERR_FPE_CODE_CALL_ARITY` | `E1-927000011` | `FlowchartError` |
| `ERR_FPE_CODE_DEF_CONFLICT` | `E1-927000012` | `FlowchartError` | `ERR_FPE_CODE_STATE_SCOPE` | `E1-927000013` | `FlowchartError` |
| `ERR_FPE_CLONE_BUDGET_EXCEEDED` | `E1-927000014` | `FlowchartError` | `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` | `E1-927000015` | `FlowchartError` |
| `ERR_FPE_CLONE_DIVERGENCE` | `E1-927000016` | `FlowchartError` | `ERR_FCL_CHECKPOINT_MISMATCH` | `E1-967000000` | `FlowchartLibError` |
| `ERR_FCL_CODE_BLOCK_INVALID` | `E1-967000001` | `FlowchartLibError` | `ERR_FCL_PORT_BINDING` | `E1-967000002` | `FlowchartLibError` |
| `ERR_FCL_COMPILE_FAILED` | `E1-967000003` | `FlowchartLibError` | `ERR_FCL_INSTANTIATE_ARGS` | `E1-967000004` | `FlowchartLibError` |
| `ERR_FCL_NOT_CODE_NODE` | `E1-967000005` | `FlowchartLibError` | `ERR_FCL_PARALLEL_POLICY_INVALID` | `E1-967000006` | `FlowchartLibError` |
| `ERR_FCL_CLONE_FAULT` | `E1-967000007` | `FlowchartLibError` | `E0801` | `E0801` | language lexer (`E_DUNDER_IN_FUNCTION`) |

---

# 10. CONFORMANCE

An implementation conforms when it reproduces, for every example below, the stated validation result, the IR (up to the fields shown) and the lowering structure (stage set, order, latches, header values), and when it satisfies the property invariants of Section 10.4. Examples are normative test vectors; the id of the rules they exercise is given in each heading.

- **FLW-CNF-01** [norm] The conformance corpus consists of: the worked examples of 10.1 (valid), the invalid flowcharts of 10.2 with their exact diagnostics, the property invariants of 10.4, and a *rule-coverage table* proving that every `FLW-` rule with a diagnostic has at least one positive and one negative test. A build whose coverage table has an uncovered rule fails CI. Diag: none.
- **FLW-CNF-02** [norm] Golden files compare *structurally* (IR equality, diagnostic list equality including `rule`, `code`, `line`, `col`); layout goldens compare ranks, orders and rounded coordinates (FLW-DET-04). Differential tests against the Mermaid reference renderer compare AST and edge lists for the supported subset, never pixels. Diag: none.

Conventions of the examples: IR snippets omit fields at their default value (`label` = id, `shape` = `rect`, `region`, `span`, empty arrays); `kind` is the `NodeKind`/`LinkKind` string; stage lines are in canonical order (FLW-DET-05); routine bodies that the user wrote are abbreviated with `...` only inside the *source* text, never inside Vetra code.

## 10.1 Worked examples (valid flowcharts)

### X01 Linear ETL, serial pipeline, forced stage boundaries (FLW-PL-04..09)
```text
$pl: "etl" <- $flowchart(str raw) -> Result[Rec, EtlErr] {
    @read("Read") ->> @parse("Parse") @stage("PARSE", tier: nano) ->> @clean("Clean")
                  ->> @store("Store") @stage("STORE") ->> $ret;
}
```
Validation: entry `read` (implicit start, FLW-NRM-12, info lint), exit `end_0`, DAG, no diagnostics. Stage formation: boundaries are `read` (entry), `parse` (`@stage`), `store` (`@stage`); `clean` fuses into `PARSE` (F1-F6 hold). Header: no fork, so `serial`, `SISE`, `$issue_width <- 1`, no `$rob`.
```json
{"nodes":[{"id":"read","kind":"start","lib_kind":"exec"},{"id":"parse","kind":"process","bind":{"stage":"PARSE"}},
          {"id":"clean","kind":"process"},{"id":"store","kind":"process","bind":{"stage":"STORE"}},{"id":"end_0","kind":"end"}],
 "edges":[{"id":"e0","from":"read","to":"parse","kind":"standard"},{"id":"e1","from":"parse","to":"clean","kind":"standard"},
          {"id":"e2","from":"clean","to":"store","kind":"standard"},{"id":"e3","from":"store","to":"end_0","kind":"standard"}]}
```
```vetra
$pl: ($name <- "etl"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "read"  <- $micro_routine:"read_body"(raw)  |> $latch[read_PARSE];
    $stage: "PARSE" <- $nano_routine:"PARSE_body"()     |> $latch[PARSE_STORE];   # fused: parse + clean
    $stage: "STORE" <- $micro_routine:"STORE_body"();
}
```

### X02 Mermaid decision with `else`, region stage in a serial pipeline (FLW-MER-08, FLW-VAL-21, FLW-PL-13)
```text
flowchart TD
    S([Start]) --> V{Valid?}
    V -->|true| OK[Load]
    V -->|else| ERR[Reject]
    OK --> E([End])
    ERR --> E
```
Bindings: `compile_from_mermaid(g, $bind <- { "V": is_valid, "OK": load_item, "ERR": reject_item })`. Validation: `S` and `E` are body-less markers; `V` is a decision with out-edges `true` and `else` (exhaustive, `else` last); `OK`/`ERR` merge at `E` (same payload type `Resp`). No diagnostics.
```json
{"nodes":[{"id":"S","kind":"start","shape":"stadium"},{"id":"V","kind":"decision","shape":"diam"},{"id":"OK","kind":"process"},
          {"id":"ERR","kind":"process"},{"id":"E","kind":"end","shape":"stadium"}],
 "edges":[{"id":"e0","from":"S","to":"V","kind":"standard"},{"id":"e1","from":"V","to":"OK","kind":"standard","guard":"true"},
          {"id":"e2","from":"V","to":"ERR","kind":"standard","guard":"else"},{"id":"e3","from":"OK","to":"E","kind":"standard"},{"id":"e4","from":"ERR","to":"E","kind":"standard"}]}
```
Lowering: serial pipeline, the decision and both single-node arms form one region stage `V` (no arm contains a boundary).
```vetra
$pl: ($name <- "g_decision"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "V" <- $nano_routine:"V_region"(item);
}

$nano_routine:"V_region"(Req item) -> Resp {
    if (is_valid(item)) { $ret load_item(item); } else { $ret reject_item(item); }
}
```

### X03 Bounded retry loop, bound inferred from the guard (FLW-VAL-11..13, FLW-PL-15)
```text
$pl: "http_retry" <- $flowchart(Url u) -> Result[Body, NetErr] {
    $pass { $mut_ref Stats st; }
    $node: init  @rect("Init")    { st.attempts <- 0; }
    $node: call  @rect("Request") { r <- $await http_get(u); }
    $node: back  @rect("Backoff") { $await sleep_backoff(st.attempts); st.attempts += 1; }
    @init ->> @call ->> @ok{ "Status 200?" };
    @ok -?[r.status == 200]->> $ret(Ok(r.body));
    @ok -?[st.attempts < 3]->> @back <<- @call;
    @ok -?[else]->> $ret(Err(NetErr::Exhausted));
}
```
Validation: SCC `{call, ok, back}`; the back edge `back -> call` has a target that dominates its source (FLW-VAL-11 third alternative); inference (FLW-VAL-13): guard `st.attempts < 3` on the edge `ok -> back`, `st.attempts` initialised to the constant `0` by `init` (dominates the loop entry), incremented by `1` exactly once per cycle (in `back`), written nowhere else in the SCC, so `max_iters = ceil((3 - 0) / 1) = 3` (`attrs.inferred = true`); `ok` is exhaustive (`else` last); no diagnostics.
```json
{"nodes":[{"id":"init","kind":"start"},{"id":"call","kind":"process","attrs":{"loop_header":true,"max_iters":3,"inferred":true}},
          {"id":"back","kind":"process"},{"id":"ok","kind":"decision","shape":"diam"},{"id":"end_0","kind":"end"},{"id":"end_1","kind":"end"}],
 "edges":[{"id":"e0","from":"init","to":"call","kind":"standard"},{"id":"e1","from":"call","to":"ok","kind":"standard"},
          {"id":"e2","from":"ok","to":"end_0","kind":"standard","guard":"r.status == 200"},
          {"id":"e3","from":"ok","to":"back","kind":"standard","guard":"st.attempts < 3"},
          {"id":"e4","from":"back","to":"call","kind":"loop_back_edge","back":true},
          {"id":"e5","from":"ok","to":"end_1","kind":"standard","guard":"else"}]}
```
Lowering: `init` (entry stage) then one *loop region stage* for the SCC; the iteration counter is checked against `max_iters` on every back-edge traversal.
```vetra
$pl: ($name <- "http_retry"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "init" <- $nano_routine:"init_body"(st)      |> $latch[init_call];
    $stage: "call" <- $routine:"call_loop_body"(u, st);
}

$routine:"call_loop_body"(Url u, $mut_ref Stats st) -> Result[Body, NetErr] {
    $var: u64 iters <- 0;
    $loop {
        $var: Resp r <- $await http_get(u);
        if (r.status == 200) { $ret Ok(r.body); }
        if (!(st.attempts < 3)) { $ret Err(NetErr::Exhausted); }
        $await sleep_backoff(st.attempts);
        st.attempts += 1;
        iters += 1;
        if (iters > 3) { $ret Err(NetErr::Exhausted); }      # max_iters guard (FLW-PL-15)
    }
}
```

### X04 Fork and join, parallel pipeline, disjoint borrows (FLW-VAL-15, FLW-VAL-19, FLW-PL-28, FLW-PL-29)
```text
$pl: "fanout" <- $flowchart(Doc d) -> Result[Report, AppErr] {
    $pass { $mut_ref Index idx; $mut_ref Archive arc; }
    @load("Load") ++>> (@index("Index") { idx.add(&d); }, @archive("Archive") { arc.put(&d); })
                  >>++ @merge("Merge") ->> $ret;
}
```
Validation: fork `fork_0` (arity 2) and join `join_0` (`WaitAll`) match: `fork_0` dominates `join_0`, `join_0` post-dominates it, branch node sets `{index}` and `{archive}` are disjoint; capture sets `{idx}` and `{arc}` are disjoint `$mut_ref`s (no `FPE-E005`). Header: has a fork, so `parallel`, `MIME`, `$issue_width <- 2`, `$rob` of `16 * 2 = 32` entries.
```json
{"nodes":[{"id":"load","kind":"start"},{"id":"fork_0","kind":"fork"},{"id":"index","kind":"process"},{"id":"archive","kind":"process"},
          {"id":"join_0","kind":"join","attrs":{"join":"WaitAll","arity":2}},{"id":"merge","kind":"process"},{"id":"end_0","kind":"end"}],
 "edges":[{"id":"e0","from":"load","to":"fork_0","kind":"standard"},{"id":"e1","from":"fork_0","to":"index","kind":"standard"},
          {"id":"e2","from":"fork_0","to":"archive","kind":"standard"},{"id":"e3","from":"index","to":"join_0","kind":"standard"},
          {"id":"e4","from":"archive","to":"join_0","kind":"standard"},{"id":"e5","from":"join_0","to":"merge","kind":"standard"},
          {"id":"e6","from":"merge","to":"end_0","kind":"standard"}]}
```
```vetra
$pl: ($name <- "fanout"; $deps <- [$std::flowchart]; $threading <- MIME; $pipelining <- parallel; $issue_width <- 2) {
    $tc: "tc_default_bulk";
    $rob: ($entries <- 32; $commit_width <- 2; $precise_exceptions <- true);
    $stage: "load"    <- $routine:"load_body"(d)             |> $latch[load_fork_0];
    $stage: "fork_0"  <- $nano_routine:"fork_0_scatter"()    ||> $latch[fork_0_lanes];
    $stage: "index"   <- $worker_pool:"fanout_lane_0"        ||> $latch[index_join_0];
    $stage: "archive" <- $worker_pool:"fanout_lane_1"        ||> $latch[archive_join_0];
    $stage: "join_0"  <- $nano_routine:"join_0_gather"()     |> $latch[join_0_merge];    # WaitAll, arrival mask 0b11, commit in lane order
    $stage: "merge"   <- $routine:"merge_body"();
}
```

### X05 Fault edge, bounded retry, fork and `$recover` boundary (FLW-SYN-10, FLW-PL-16)
```text
$pl: "ingest_flow" <- $flowchart(str url) -> Result[Bytes, NetError] {
    $pass { $own Bytes body; $mut_ref Stats stats; }
    $node: fetch @shape("[Fetch]")   { body <- $await http_get(url)?; }
    $node: parse @shape("[Parse]")   { stats.rows <- parse_rows(&body)?; }
    $node: retry @shape("[Backoff]") { $await sleep_backoff(stats.attempts); stats.attempts += 1; }
    $node: left  @shape("[Index]")   { index_rows(&stats); }
    $node: right @shape("[Archive]") { archive_body(&body); }
    $node: done  @shape("([Done])")  { $ret Ok(body); }
    fetch -!>[NetError::ERR_NET_TIMEOUT:retry]->> retry;
    retry -?[stats.attempts < 5]->> fetch;
    fetch ->> parse ++>> (left, right) >>++ done;
}
```
Validation: SCC `{fetch, retry}`; the edge `retry -> fetch` returns to a dominating node and its guard `stats.attempts < 5` infers `max_iters = 5` (initial value `0` from `Stats` default, a compile-time constant); the fork borrows `stats` mutably in `left` and `body` immutably in `right` (disjoint, no `FPE-E005`); `done` consumes `body` only after the join. No diagnostics. Lowering (excerpt, the header is `MIME`/`parallel`/width 2):
```vetra
$stage: "fetch" <- $routine:"fetch_body"(url)   |> $latch[fetch_parse];
$stage: "parse" <- $micro_routine:"parse_body"() |> $latch[parse_fork_0];

$routine:"fetch_body"(str url) -> Result[Bytes, NetError] {
    try {
        $ret Ok($await http_get(url)?);
    } catch (NetError e) {                              # landing pad of the -!> edge
        if (e == NetError::ERR_NET_TIMEOUT) { $ret route_to_retry(e); }    # edge to stage "retry"
        $ret Err(e);
    } catch ($panic_payload p) {                        # every stage is a $recover boundary (FLW-PL-16)
        $recover("fetch");
        $ret Err(NetError::ERR_NET_TIMEOUT);
    }
}
```

### X06 Wait node with timeout, `$await` suspension (FLW-VAL-32, FLW-PL-17)
```text
$pl: "deploy" <- $flowchart(Release rel) -> DeployStatus {
    @verify("Verify") ->> $gate: "approve"($timeout <- 30min) {
        $on_approved: ->> @rollout("Rollout") ->> $ret(DeployStatus::Succeeded);
        $on_timeout:  ->> $ret(DeployStatus::Aborted);
    };
}
```
Validation: `approve` is kind `wait_event` with an `$on_approved` and an `$on_timeout` arm (FLW-VAL-32), so no run-time `ERR_FCL_GATE_TIMEOUT`; the join-free graph has no deadlock risk (FLW-VAL-18: the wait has a timeout edge). Lowering: the gate stage parks the item token on the approval `$chan` and and a `$tc` timer-wheel entry of `30min`; no OS thread blocks.
```vetra
$pl: ($name <- "deploy"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "verify"  <- $routine:"verify_body"(rel)       |> $latch[verify_approve];
    $stage: "approve" <- $routine:"approve_gate"()         |> $latch[approve_rollout];
    $stage: "rollout" <- $routine:"rollout_body"();
}

$routine:"approve_gate"(Release rel) -> Result[ApprovalToken, GateErr] {
    $select {
        case tok <- approval_ch(rel.id): { $ret Ok(tok); }                       # the $on_approved edge
        case $timeout(30min): { $ret Err(GateErr::Timeout); }                    # the $on_timeout edge
    }
}
```

### X07 `$tc` pacing lanes with a thick edge (FLW-PL-22)
```text
$pl: "telemetry" <- $flowchart(Packet p) -> Result[Out, PktErr] {
    @classify("Classify") @tc(p0) =>> @score("Score") ->> @emit("Emit") @tc(p2) ->> $ret;
}
```
Validation: annotations legal in `FullPipeline` (FLW-ANN-04); the `=>>` edge puts `score` in lane `$p0` (it is also a stage boundary, FLW-PL-04); `emit` is bulk lane `$p2`. Lowering header with lane map; back-pressure watermarks default `85%` / `30%`.
```vetra
$pl: ($name <- "telemetry"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk" ($p0 <- ["classify", "score"]; $p2 <- ["emit"]);
    $stage: "classify" <- $nano_routine:"classify_body"(p)  |> $latch[classify_score];
    $stage: "score"    <- $nano_routine:"score_body"()      |> $latch[score_emit];
    $stage: "emit"     <- $micro_routine:"emit_body"();
}
```

### X08 SIME predicated decision with pure arms (FLW-PL-24)
```text
$pl: "relu_lane" <- $flowchart(f32 v) -> f32 {
    $threading: SIME;
    $pipelining: parallel;
    $if: "sign"(v > 0.0) {
        true ->> @keep("Keep") @stage("KEEP", tier: pico) ->> $ret(v);
        else ->> @zero("Zero") @stage("ZERO", tier: pico) ->> $ret(0.0);
    };
}
```
Validation: both arms are pure and single-expression, so predication is legal (FLW-PL-24); `v > 0.0` is a pure guard (FLW-SYN-05). Lowering: the decision becomes one `$pico_routine` whose `if/else` the SIME lowering turns into mask execution (`k0` on AVX-512, `p0` on SVE2); no branch tag is emitted.
```vetra
$pl: ($name <- "relu_lane"; $deps <- [$std::flowchart]; $threading <- SIME; $pipelining <- parallel; $issue_width <- 16) {
    $tc: "tc_default_bulk";
    $rob: ($entries <- 256; $commit_width <- 16; $precise_exceptions <- true);
    $stage: "sign" <- $pico_routine:"sign_region"(v) ||> $latch[sign_retire];
}

$pico_routine:"sign_region"(f32 v) -> f32 {
    if (v > 0.0) { $ret v; } else { $ret 0.0; }        # predicated: both arms pure
}
```

### X09 `$switch_group` with RCU epoch dispatch (FLW-VAL-31, FLW-PL-18)
```text
$pl: "route" <- $flowchart(Pkt p) -> Out {
    $switch_group: "path" {
        $default_variant: "fast";
        $drain_policy: DrainOnSwitchPolicy::QuiescentRobBarrier;
        $variant: "fast" { @fast_parse =>> @fast_score; }
        $variant: "safe" { @safe_parse ->> @safe_score; }
        $switch_rules: { $weights: { "fast": 90%, "safe": 10% }; }
    }
}
```
Validation: default variant exists; canary weights sum to `100%`; both variants end in `Out` (variants converge); region legal (`$switch_group` is a `pl` construct). Lowering: one dispatch stage plus per-variant stage tables addressed by the epoch word.
```vetra
$pl: ($name <- "route"; $deps <- [$std::flowchart]; $threading <- MIME; $pipelining <- parallel; $issue_width <- 2) {
    $tc: "tc_default_bulk" ($p0 <- ["fast_score"]);
    $rob: ($entries <- 32; $commit_width <- 2; $precise_exceptions <- true);
    $stage: "path"       <- $nano_routine:"path_dispatch"(p)     ||> $latch[path_variants];     # reads the 64-bit epoch word
    $stage: "fast_parse" <- $micro_routine:"fast_parse_body"()   |> $latch[fast_parse_fast_score];
    $stage: "fast_score" <- $micro_routine:"fast_score_body"()   |> $latch[fast_score_retire];
    $stage: "safe_parse" <- $micro_routine:"safe_parse_body"()   |> $latch[safe_parse_safe_score];
    $stage: "safe_score" <- $micro_routine:"safe_score_body"()   |> $latch[safe_score_retire];
}
```

### X10 Cluster with edges to the cluster id, display only (FLW-SYN-15, FLW-NRM-04)
```text
flowchart LR
    A[Ingest] --> sg1
    subgraph sg1 [Validation]
        direction TB
        B[Schema] --> C[Range]
    end
    sg1 --> D[Store]
```
Validation (`DisplayOnly`): cluster `sg1` has the unique entry `B` and exit `C`; the edge `A -> sg1` expands to `A -> B` and `sg1 -> D` to `C -> D` (the original cluster edges are kept as `display` edges for layout); `direction TB` is honoured because no node inside is linked to an outside *node* by a user-written edge. No diagnostics.
```json
{"nodes":[{"id":"A","kind":"start"},{"id":"B","kind":"process","parent":"sg1"},{"id":"C","kind":"process","parent":"sg1"},{"id":"D","kind":"end"}],
 "edges":[{"id":"e0","from":"A","to":"B","kind":"standard","attrs":{"via_cluster":"sg1"}},{"id":"e1","from":"B","to":"C","kind":"standard"},
          {"id":"e2","from":"C","to":"D","kind":"standard","attrs":{"via_cluster":"sg1"}}],
 "clusters":[{"id":"sg1","title":"Validation","direction":"TB","node_ids":["B","C"]}]}
```

### X11 Checkpoint marker in a `$pl` and resume (FLW-ANN-06, FLW-PL-20, FLW-EXE-14, FLW-EXE-15)
```text
$pl: "etl_ckpt" <- $flowchart(Batch b) -> Result[Stats, EtlErr] {
    $node: ck1 @checkpoint(policy: "full");
    @extract("Extract") ->> @transform("Transform") ->> @ck1 ->> @load("Load") ->> $ret;
}
```
Validation: `ck1` is a body-less marker with one in- and one out-edge; legal in `FullPipeline`. Lowering: a snapshot stage between `transform` and `load`; on resume the engine re-enters at `load` with the restored payload.
```vetra
$pl: ($name <- "etl_ckpt"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "extract"   <- $routine:"extract_body"(b)      |> $latch[extract_transform];
    $stage: "transform" <- $routine:"transform_body"()     |> $latch[transform_ck1];
    $stage: "ck1"       <- $routine:"ck1_snapshot"()       |> $latch[ck1_load];    # writes .vsm to $tier5_storage, then forwards the payload
    $stage: "load"      <- $routine:"load_body"();
}

$test: "X11_resume_skips_completed_nodes" {
    $var: FlowchartGraph g <- FlowchartParserEngine::parse(etl_ckpt_src, DialectMode::NativeCollisionFree)?;
    $var: Snapshot s <- run_until_checkpoint(&g, "ck1", sample_batch())?;
    assert_eq(s.graph_hash, g.content_hash());
    $var: Result[Stats, EtlErr] r <- $await resume(&g, s);
    assert_eq(count_calls("extract_body"), 1u64);          # not re-executed on resume
    assert(r.is_ok());
}
```

### X12 `$jump` out of a `$try` scope with `$defer` unwinding (FLW-VAL-28, FLW-PL-14)
```text
$pl: "jmp" <- $flowchart(Req r) -> Result[Resp, E] {
    $pass { $mut_ref Lock lk; }
    $try: "tx" {
        $defer { lk.release(); }
        @acquire ->> @work ->> $if: "stale"(r.stale) {
            true  ->> $jump(@refresh);
            false ->> $ret(Ok(resp));
        };
    }
    $label: "refresh";
    @refresh_keys ->> $ret(Err(E::Retry));
}
```
Validation: the jump exits the `tx` try scope (LCA = container); the target scope declares no uninitialised `$var`/`$own`; `lk` is not borrowed across the jump, so no `FPE-E004`. Lowering: a trampoline on the jump edge runs the active `$defer` (`lk.release()`) in LIFO order, then transfers to stage `refresh_keys`.
```vetra
$stage: "work" <- $routine:"work_body"(r, lk) |> $latch[work_refresh_keys];

$routine:"tramp_stale_refresh"($mut_ref Lock lk) -> $void {
    lk.release();                                        # the $defer of scope "tx", LIFO order
}
```

### X13 Quorum join cancels the remaining branches (FLW-VAL-16, FLW-PL-29, FLW-EXE-08)
```text
$pl: "replicate" <- $flowchart(Blob b) -> Result[Ack, RepErr] {
    @prep ++>> (@r1, @r2, @r3) >>++ $join(quorum 2) ->> $ret;
}
```
Validation: arity 3, quorum `2` in `1..3`; the replicas hold disjoint targets. Lowering: gather stage with `needed = 2` of the arrival mask `0b111`; when the second `Ok` arrives the third replica is cancelled (its `$defer` blocks run before the successor starts); the join payload is `(Some(a), Some(b), None)`.
```vetra
$stage: "join_0" <- $nano_routine:"join_0_gather"() |> $latch[join_0_retire];    # needed = 2, arity = 3, cancels the stragglers
```

### X14 Mermaid `&` groups: deterministic expansion and the entry rule (FLW-MER-05, FLW-NRM-03, FLW-VAL-01)
```text
flowchart TD
    A & B --> C & D
    C --> E
    D --> E
```
`DisplayOnly`: edges `e0 A->C`, `e1 A->D`, `e2 B->C`, `e3 B->D`, `e4 C->E`, `e5 D->E` (cartesian, left major); `A` and `B` are both entries: legal, lint `FLW-LINT-multiple-entries`. The same text lowered in `FullPipeline` is rejected: `ERR_FPE_NO_ENTRY` (see I02).

### X15 `$ppl` transformer block with residual skip (FLW-PPL-02..08, FLW-PPL-15)
```text
$ppl: "tiny_block" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    $pass { $param[float32] wq; $param[float32] wk; $param[float32] wv; $param[float32] wo; $static usize heads <- 8; }
    @inp{ h <- x; } ++>> ( @norm{ x_n <- rms_norm(h); } ->> @attn{ y <- attention(x_n, wq, wk, wv, heads) @ wo; }, @skip{ s <- h; } )
                    >>++ @add{ out <- y + s; } ->> $ret(out);
}
```
Validation: static coercion: `heads` is `$static`, read only (no `E6002`); gradient continuity: `D` contains the main path `inp -> norm -> attn -> add` and the residual path `inp -> skip -> add`; every `$param` (`wq wk wv wo`) reaches the loss/output through `attn` (no undeclared cut, no `E6003`); the join `add` declares its combine (`y + s`). Replacing `$static usize heads` by a mutable `$var: usize heads` that a node increments is `E6002` (I09 shows the pattern).
```vetra
$ppl: ($name <- "tiny_block"; $deps <- [$std::dl, $std::flowchart]) {
    $static usize heads <- 8;
    $stage: "inp"  <- $fn:"inp_body"(x);
    $stage: "norm" <- $fn:"norm_body"(&$preg[float32] h);
    $stage: "attn" <- $fn:"attn_body"(&$preg[float32] x_n, wq, wk, wv, wo, heads);
    $stage: "skip" <- $fn:"skip_body"(&$preg[float32] h);                 # identity VJP
    $stage: "add"  <- $fn:"add_body"(&$preg[float32] y, &$preg[float32] s);
}
```

### X16 `$ppl` MoE: router, static fan-out range, sparse combine (FLW-PPL-09, FLW-PPL-10, FLW-MIX-05)
```text
$ppl: "moe_block" <- $flowchart($preg[float16] h) -> $preg[float16] {
    $pass { $plist[Expert] experts; $param[float16] gate_w; $static usize num_experts <- 4; $static usize top_k <- 2; }
    @route{ ($var: $pslice[float16] disp, $var: $preg[float32] aux) <- router(h, gate_w, top_k); }
        ++>> (@expert_0..num_experts) >>++ @combine{ out <- h + combine_experts(experts, disp); } ->> $ret(out);
}
```
Validation: the `RangeGroup` `(@expert_0..num_experts)` has a `$static` bound (`4`) and expands to `expert_0 .. expert_3` in ascending order (FLW-NRM-03); the join declares its combine; shapes depend only on `$static` values (FLW-PPL-09); `$pslice` dispatch carries sparse gradients. Lowering: four expert stages are instantiated at lowering time.
```vetra
$ppl: ($name <- "moe_block"; $deps <- [$std::dl, $std::flowchart]) {
    $static usize num_experts <- 4;
    $static usize top_k <- 2;
    $stage: "route"    <- $fn:"route_body"(&$preg[float16] h, gate_w, top_k);
    $stage: "expert_0" <- $fn:"expert_body"(&$pslice[float16] disp, experts[0]);
    $stage: "expert_1" <- $fn:"expert_body"(&$pslice[float16] disp, experts[1]);
    $stage: "expert_2" <- $fn:"expert_body"(&$pslice[float16] disp, experts[2]);
    $stage: "expert_3" <- $fn:"expert_body"(&$pslice[float16] disp, experts[3]);
    $stage: "combine"  <- $fn:"combine_body"(&$preg[float16] h);          # join VJP splits the gradient per expert
}
```

### X17 `$ppl` branches: compile-time prune and static predication (FLW-PPL-11)
```text
$ppl: "clip_block" <- $flowchart($preg[float16] h) -> $preg[float16] {
    $pass { $param[float16] w; $static f32 limit <- 6.0; $static bool use_scale <- true; }
    @proj{ z <- h @ w; } ->> $comptime_if: (use_scale) {
        true  ->> @scale{ z2 <- z * 0.9; } ->> @guard;
        false ->> @guard;
    };
    @guard{ m <- max_abs(z2); } ->> $if: "big"(m > limit) {
        true  ->> @shrink{ y <- z2 * 0.5; } ->> $ret(y);
        else  ->> @keep{ y <- z2; } ->> $ret(y);
    };
}
```
Validation: `$comptime_if` over the `$static` flag `use_scale` is pruned at lowering (the `false` arm and its edge vanish: no runtime branch, no gradient effect, no unreachable-node warning). `big` is data dependent: both arms are pure, have the same static shape and dtype and are differentiable, so it lowers to a predicated select; the `limit` read is legal (static). Lowering `big`:
```vetra
$stage: "big" <- $fn:"big_select"(&$preg[float16] z2, limit);

$fn:"big_select"(&$preg[float16] z2, f32 limit) -> $preg[float16] {
    $var: $preg[float16] mask <- (max_abs(z2) > limit);                    # constant w.r.t. the VJP
    $ret (mask) ? (z2 * 0.5) : z2;                                          # both arms computed; VJP routes by the mask
}
```

### X18 `$ppl` stop-grad and activation checkpoint (FLW-PPL-12, FLW-PPL-14, FLW-ANN-06)
```text
$ppl: "ssl_step" <- $flowchart($preg[float32] x) -> $preg[float32] {
    $pass { $param[float32] enc_w; $param[float32] head_w; $pbuf[float32] ema_w; }
    $node: ck @checkpoint(policy: "selective");
    $node: sg @stop_grad;
    @inp{ x1 <- x; } ++>> ( @enc{ f <- enc(x1, enc_w); } ->> @ck ->> @head{ p <- head(f, head_w); },
                            @tgt{ t <- enc(x1, ema_w); } ->> @sg )
                    >>++ @loss{ l <- mse(p, t); } ->> $ret(l);
}
```
Validation: `D` reaches `enc_w` and `head_w` from the loss through the online branch; the target branch crosses `sg`, a *declared* cut, and `ema_w` is a `$pbuf` (forward-only, no gradient) so no `E6003`; `ck` lies on `D`, and the recomputed region `enc` is pure over `$param`/`$pbuf`.
```vetra
$stage: "enc"  <- $fn:"enc_body"(&$preg[float32] x1, enc_w);
$stage: "ck"   <- $fn:"ck_boundary"(&$preg[float32] f);               # stores f in $preg, enc is recomputed in the backward pass
$stage: "head" <- $fn:"head_body"(&$preg[float32] f, head_w);
$stage: "tgt"  <- $fn:"enc_body"(&$preg[float32] x1, ema_w);
$stage: "sg"   <- $fn:"stop_grad_identity"(&$preg[float32] t);        # forward identity, VJP = 0
```

### X19 Hybrid ML/DL MoE with an explicit bridge lane (FLW-PPL-17, FLW-PPL-18)
```text
$ppl: "hybrid_moe" <- $flowchart($preg[float32] x_emb, &$static Mat[float64] x_tab) -> $preg[float32] {
    $pass { $static HistGradientBoostingClassifier ml_gbdt; GroupedQueryAttention dl_gqa; $plist[SwiGLUFFN] dl_experts; HybridExpertRouter router; }
    @feat{ tf <- ml_gbdt.transform(x_tab); } ->> @bridge{ b <- StraightThroughBridge::lift(tf); }
      ->> @backbone{ z <- dl_gqa(x_emb, b); } ->> @disp{ (d, p) <- router.route(z); }
      ++>> (@ml_expert{ ym <- ml_gbdt_expert(d); }, @dl_expert{ yd <- dl_experts(d); }) >>++ @fuse{ out <- fuse(p, ym, yd); } ->> $ret(out);
}
```
Validation: lanes `ml::gbdt` (frozen `$static`, read-only), `bridge::lift`, `dl::*`; the value from `ml::*` reaches `dl::*` only through `bridge`; slot ranges `ml [0, 2)` and `dl [2, 10)` are disjoint, `$pdict` keys disjoint; the estimator is fitted and frozen. No `E6004`/`E6005`. Only one scheduler (FLW-MIX-03): the host `ml::*` expert is a lane stage of the same schedule.
```vetra
$ppl: ($name <- "hybrid_moe"; $deps <- [$std::dl, $std::flowchart]) {
    $static HistGradientBoostingClassifier ml_gbdt;          # ml:: lane, excluded from named_parameters()
    $stage: "feat"      <- $fn:"feat_body"(x_tab);                                        # ml:: host lane
    $stage: "bridge"    <- $fn:"bridge_lift"(&$static Mat[float64] tf);                   # bridge:: StraightThrough
    $stage: "backbone"  <- $fn:"backbone_body"(&$preg[float32] x_emb, b);                 # dl::
    $stage: "ml_expert" <- $fn:"ml_expert_body"(&$pslice[float32] d);                     # ml:: read-only host lane
    $stage: "dl_expert" <- $fn:"dl_expert_body"(&$pslice[float32] d, dl_experts);         # dl::
    $stage: "fuse"      <- $fn:"fuse_body"(p, ym, yd);
}
```

### X20 Mixed graph: `$pl` data pipeline embedding a `$ppl` training step (FLW-MIX-01..04)
```text
$pl: "train_loop" <- $flowchart(Shard s) -> Result[f32, TrainErr] {
    @load("Load") ->> @tok("Tokenize") ->> @step("TrainStep") ->> @log("Log") ->> $ret;
    $subgraph: step_blk @region(ppl) {
        @fwd{ l <- model_loss(tokens_p, targets_p); } ->> $ret(l);
    }
}
```
Validation: `step_blk` is a cluster tagged `ppl` inside a `pl` container: the legal embedded form (FLW-MIX-02 (a)); the cluster is lowered as its own `$ppl`, bound to the node `step` as a `subroutine`; the `pl` side keeps all `$pl` rules, the `ppl` side all `$ppl` rules; the boundary stages tokens into `$preg` inputs and returns a detached `f32` loss to `log` (no `E6003`: the gradient stops at the container boundary by definition).
```vetra
$ppl: ($name <- "train_loop_step_blk"; $deps <- [$std::dl, $std::flowchart]) {
    $stage: "fwd" <- $fn:"fwd_body"(&$preg[float16] tokens_p, targets_p);
}

$pl: ($name <- "train_loop"; $deps <- [$std::flowchart]; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "load" <- $routine:"load_body"(s)                 |> $latch[load_tok];
    $stage: "tok"  <- $micro_routine:"tok_body"()             |> $latch[tok_step];
    $stage: "step" <- $routine:"step_call_ppl"()              |> $latch[step_log];     # submits to the $ppl and awaits its $handle
    $stage: "log"  <- $micro_routine:"log_body"();
}
```

### X21 Generated `$stmac` of X03 (FLW-FSM-01..09)
Canonical node order (FLW-DET-05; declaration indices `init 0, call 1, back 2, ok 3, end_0 4, end_1 5`, the back edge excluded): `init, call, ok, back, end_0, end_1` -> state ids `0..5`.
```vetra
$struct: $state_http_retry_init  { $id: 0; $name: "HTTP_RETRY_INIT";  u64 entered_ns <- 0; }
$struct: $state_http_retry_call  { $id: 1; $name: "HTTP_RETRY_CALL";  u64 entered_ns <- 0; u64 iteration <- 0; u64 max_iters <- 3; }
$struct: $state_http_retry_ok    { $id: 2; $name: "HTTP_RETRY_OK";    u32 taken_arm <- 0; }
$struct: $state_http_retry_back  { $id: 3; $name: "HTTP_RETRY_BACK";  u64 entered_ns <- 0; }
$struct: $state_http_retry_end_0 { $id: 4; $name: "HTTP_RETRY_END_0"; bool ok <- true; }
$struct: $state_http_retry_end_1 { $id: 5; $name: "HTTP_RETRY_END_1"; bool ok <- true; }

$stmac: ($name <- "http_retry_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_http_retry_init, $struct:$state_http_retry_call, $struct:$state_http_retry_ok,
              $struct:$state_http_retry_back, $struct:$state_http_retry_end_0, $struct:$state_http_retry_end_1];
    $init: $struct:$state_http_retry_init;

    $transition: (from: $state_http_retry_init, to: $state_http_retry_call, on: clock);
    $transition: (from: $state_http_retry_call, to: $state_http_retry_ok,   on: clock);
    $transition: (from: $state_http_retry_ok,   to: $state_http_retry_end_0, on: clock, if: r.status == 200);
    $transition: (from: $state_http_retry_ok,   to: $state_http_retry_back,  on: clock, if: st.attempts < 3);
    $transition: (from: $state_http_retry_ok,   to: $state_http_retry_end_1, on: clock);                          # else, last
    $transition: (from: $state_http_retry_back, to: $state_http_retry_call,  on: clock, if: iteration < max_iters, out: bump_iteration());
}
```
Transition table (generated, FLW-FSM-04): six rows, one per control edge `e1..e5` plus the back edge; the `else` arm has no `if:` and is last among the transitions leaving `ok`; no state is a raw integer (`E4001`), Form E only (`E4003`), no dangling transition (`E4014`), guards pure (`E4004`).

### X22 Mermaid cycle: legal in `DisplayOnly`, rejected for execution (FLW-VAL-11, FLW-MER-09)
```text
flowchart LR
    S([Start]) --> A{Valid?}
    A -->|yes| B[[Process]]
    A -.->|no| C[(Retry queue)]
    B ==> E((End))
    C --> A
```
`DisplayOnly`: the cycle `A -> C -> A` is visual structure (lint `FLW-LINT-cycle-display`); layout succeeds. `FullPipeline`: `ERR_FPE_UNGUARDED_CYCLE` at the edge `C --> A` (no declared loop construct, no `$max_iters`; adding `$max_iters` on `C` through the class `vt_bounded_by_5` or a `$for` makes it legal).

### X23 Incremental reparse equals full parse (FLW-INC-01..06)
Base text (31 bytes): `"flowchart TD\n A --> B\n B --> C\n"`. Delta `{byte_start: 31, old_len: 0, new_text: " C --> D\n"}` (an append at the statement boundary after the last line). Damage region = the appended statement widened by one token; the two earlier statements are reused by span hash; SCC/dominators updated only for the new edge `e2`; result: edges `e0 A->B`, `e1 B->C`, `e2 C->D`, identical (graph, diagnostics, spans, ids, content hash) to `parse("flowchart TD\n A --> B\n B --> C\n C --> D\n")`. An insertion *between* statements renumbers the following edge ids exactly as a full parse would and reports `id_map`.
```vetra
$test: "X23_incremental_equals_full_parse" {
    $var: str base <- "flowchart TD\n A --> B\n B --> C\n";
    $var: FlowchartGraph g <- FlowchartParserEngine::parse(base, DialectMode::MermaidStrict).unwrap();
    FlowchartParserEngine::reparse_incremental(&mut g, &FlowchartEditDelta{byte_start: 31, old_len: 0, new_text: " C --> D\n"}).unwrap();
    $var: FlowchartGraph full <- FlowchartParserEngine::parse("flowchart TD\n A --> B\n B --> C\n C --> D\n", DialectMode::MermaidStrict).unwrap();
    assert_exact(g.structurally_equal(&full));
    assert_eq(g.content_hash(), full.content_hash());
}
```

### X24 Deterministic layout tie-break (FLW-LAY-01, FLW-LAY-02)
```text
flowchart TB
    A --> B
    A --> C
    B --> D
    C --> D
```
Ranks by network simplex: `A` 0, `B` and `C` 1, `D` 2. The order inside rank 1 is `B, C` because the initial order is the DFS preorder by declaration index (`B` is declared before `C`) and the barycenters of `B` and `C` are equal (both `A`'s column), so the stable sort keeps `B` left of `C`; `D` is centred under them (Brandes-Koepf average of the four alignments, rounded to 1/64). Re-running on x86-64 and ARM64 with any thread count yields byte-identical SVG.

## 10.2 Invalid flowcharts and their exact diagnostics

Diagnostics are shown as they appear in `--json` text form: `severity[code] Variant (FPE id) RULE at line:col: message`. A `PENDING` carrier shows the fallback variant and the `pending` note (FLW-DGN-03).

### I01 Unguarded cycle (`FullPipeline`)
```text
$pl: "bad" <- $flowchart(int x) -> int {
    $node: a { x <- x + 1; }
    $node: b { x <- x * 2; }
    @a ->> @b ->> @a;
}
```
```text
error[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE (FPE-E003) FLW-VAL-11 at 4:5: cycle {a, b} has no declared loop construct and no $max_iters; add $for/$while or bound the back edge with <<- and $max_iters
```

### I02 No unique entry (`FullPipeline` of X14)
```text
error[E9280] FlowchartError::ERR_FPE_NO_ENTRY FLW-VAL-01 at 2:5: 2 nodes with in-degree 0 (A, B) and no start node; declare exactly one entry
```

### I03 Decision without `else` (`FullPipeline`)
```text
$pl: "d" <- $flowchart(int x) -> int {
    $if: "p"(x > 0) { x > 10 ->> @big ->> $ret(2); x > 0 ->> @small ->> $ret(1); };
}
```
```text
error[E1-927000001] FlowchartError::ERR_FPE_DECISION_NOT_EXHAUSTIVE FLW-VAL-21 at 2:5: decision "p" has no else arm and no exhaustiveness proof (FPE-E015)
```
In `DisplayOnly` the same decision is a warning with the same rule id.

### I04 Duplicate node id with a different label
```text
flowchart TD
    A[Load] --> B
    A[Store] --> B
```
```text
error[E9277] FlowchartError::ERR_FPE_DUP_NODE_ID (FPE-E012) FLW-IDN-01 at 3:5: node id "A" redeclared with label "Store" (first declared with "Load" at 2:5)
```

### I05 Unknown v11 shape name
```text
flowchart LR
    X@{ shape: hexagn, label: "Prep" } --> Y
```
```text
error[E9278] FlowchartError::ERR_FPE_UNKNOWN_SHAPE (FPE-E002) FLW-SYN-11 at 2:5: unknown shape "hexagn"; did you mean "hexagon" (hex)?
```

### I06 Port type mismatch
```text
$pl: "m" <- $flowchart(str s) -> int {
    $node: len @rect("Len") { $ret s.len(); }
    $node: up  @rect("Upper") { $ret s.upper(); }
    @len ->> @up ->> $ret;
}
```
```text
error[E9275] FlowchartError::ERR_FPE_PORT_MISMATCH (FPE-E006) FLW-VAL-25 at 4:5: out type usize of "len" is not a subtype of in type str of "up"
```

### I07 Overlapping mutable borrows across a fork
```text
$pl: "f" <- $flowchart(Doc d) -> int {
    $pass { $mut_ref Index idx; }
    @load ++>> (@a { idx.add(&d); }, @b { idx.remove(&d); }) >>++ @done ->> $ret;
}
```
```text
error[E9274] FlowchartError::ERR_FPE_FORK_BORROW_CONFLICT (FPE-E005) FLW-VAL-19 at 3:35: branches "a" and "b" of fork_0 both capture $mut_ref idx
```

### I08 Join quorum outside the arity
```text
$pl: "q" <- $flowchart(Blob b) -> int {
    @prep ++>> (@r1, @r2) >>++ $join(quorum 3) ->> $ret;
}
```
```text
error[E1-927000002] FlowchartError::ERR_FPE_FORK_JOIN_MISMATCH (FPE-E016) FLW-VAL-16 at 2:36: $join(quorum 3) can never fire: fork_0 has arity 2
```

### I09 Mutation of a non-parametric container inside `$ppl`
```text
$ppl: "p" <- $flowchart($preg[float16] h) -> $preg[float16] {
    $pass { $param[float16] w; $dict[str, usize] cfg; }
    @a{ cfg["step"] <- cfg["step"] + 1; z <- h @ w; } ->> $ret(z);
}
```
```text
error[E6002] PplStaticViolationError ERR_PPL_NON_STATIC_CONTAINER (FPE-E008) FLW-PPL-02 at 3:9: write to non-parametric $dict "cfg" inside $ppl; mark $static or move the state into $param/$pbuf/$preg
```

### I10 Gradient cut by `.detach()`
```text
$ppl: "p" <- $flowchart($preg[float16] h) -> $preg[float16] {
    $pass { $param[float16] w; }
    @a{ z <- (h @ w).detach(); } ->> @b{ y <- z * 2.0; } ->> $ret(y);
}
```
```text
error[E6003] GradientPathCutError ERR_PPL_GRADIENT_PATH_CUT (FPE-E009) FLW-PPL-06 at 3:12: .detach() on a differentiable value cuts the path from $param "w" to the output (declare the cut with a @stop_grad node if intended)
```

### I11 Gradient requested on a non-parametric container
```text
$ppl: "p" <- $flowchart($preg[float16] h) -> $preg[float16] {
    $pass { $param[float16] w; $var: f32 scale; }
    @a{ y <- h @ w; scale.backward(); } ->> $ret(y);
}
```
```text
error[E6001] NonParametricContainerError ERR_NON_PARAMETRIC_GRAD_CONTAINER FLW-PPL-04 at 3:25: .backward() on non-parametric $var "scale"
```

### I12 `ml::*` / `dl::*` slot collision
```text
error[E6004] PplMlDlCollisionError ERR_PPL_ML_DL_LANE_COLLISION (FPE-E010) FLW-PPL-18 at 6:5: expert slot range ml::[0, 4) overlaps dl::[2, 10) at slots 2..3
```

### I13 Unfitted ML estimator inside `$ppl`
```text
error[E6005] UnfrozenMlInPplError ERR_PPL_UNFROZEN_ML_ESTIMATOR (FPE-E011) FLW-PPL-17 at 4:9: estimator "ml_gbdt" is $state_ml_unfitted / not frozen; freeze it with FreezePipelineForPpl before entering $ppl
```

### I14 Unsafe click URL
```text
flowchart TD
    A[Open] --> B
    click A href "javascript:alert(1)"
```
```text
error[E9283] FlowchartError::ERR_FPE_UNSAFE_URL FLW-MER-07 at 3:5: scheme "javascript:" is not allowed in click targets (only http, https, mailto, relative paths)
```

### I15 Invalid UTF-8
```text
error[E9284] FlowchartError::ERR_FPE_INVALID_UTF8 FLW-LEX-03 at 2:11: invalid UTF-8 sequence 0xC3 0x28 at byte offset 27
```

### I16 `@stop_grad` in a `$pl`
```text
error[E1-927000000] FlowchartError::ERR_FPE_BAD_ANNOTATION (FPE-E014) FLW-ANN-04 at 3:5: @stop_grad is legal only in ParamPipeline
```

### I17 Nested `$pl` region inside a `$ppl` (second scheduler)
```text
error[E6004] PplMlDlCollisionError ERR_PPL_ML_DL_LANE_COLLISION FLW-MIX-03 at 7:5: region "ingest" (pl) nested in $ppl "train": a $ppl owns exactly one scheduler
```

### I18 Dynamic shape inside `$ppl`
```text
$ppl: "p" <- $flowchart($preg[float16] h) -> $preg[float16] {
    $pass { $param[float16] w; }
    @a{ z <- h @ w; sel <- z[z > 0.0]; } ->> $ret(sel);
}
```
```text
error[E6002] PplStaticViolationError ERR_PPL_NON_STATIC_CONTAINER FLW-PPL-09 at 3:30: boolean-mask indexing yields a data-dependent shape; use a static capacity plus a mask (pending R3-FLW-03: ERR_PPL_DYNAMIC_CONTROL_FLOW)
```

### I19 `$jump` into a scope that skips an initialiser
```text
error[E9273] FlowchartError::ERR_FPE_JUMP_SCOPE (FPE-E004) FLW-VAL-28 at 5:9: $jump(@inner) enters scope "blk" without running the initialiser of $var "n" at 7:13
```

### I20 Subgraph nesting over the limit
```text
error[E9282] FlowchartError::ERR_FPE_NESTING_TOO_DEEP FLW-SYN-14 at 66:1: subgraph depth 65 exceeds max_subgraph_depth = 64
```

### I21 Stale delta
```text
error[E9288] FlowchartError::ERR_FPE_STALE_DELTA FLW-INC-01 at 0:0: delta refers to document version 7 but the engine is at version 9; rebase on the latest text
```

### I22 Dotted edge into a non-idempotent consumer
```text
error[E9275] FlowchartError::ERR_FPE_PORT_MISMATCH (FPE-E006) FLW-SYN-09 at 4:5: -.->> may drop items but "charge" is not @idempotent
```

### I23 Wait node without timeout inside a join branch
```text
error[E9285] FlowchartError::ERR_FPE_DEADLOCK (FPE-E013) FLW-VAL-18 at 3:20: join_0 waits for a branch that parks on $gate "approve" with no $on_timeout and no @bounded_by
```

### I24 Graphviz DOT as input
```text
error[E9287] FlowchartError::ERR_FPE_UNSUPPORTED_DIALECT_FEATURE FLW-DOT-01 at 1:1: Graphviz DOT is export-only; convert with FlowchartInterop or write Mermaid
```

### I25 Unbounded `$while` inside `$ppl`
```text
error[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE FLW-PPL-13 at 4:5: loop "refine" has a data-dependent bound; only statically unrolled loops are legal in $ppl
```

### I26 Native operator inside Mermaid
```text
flowchart TD
    A ->> B
```
```text
error[E9270] FlowchartError::ERR_FPE_AMBIGUOUS_MERMAID_TOKEN (FPE-E001) FLW-LEX-01 at 2:7: native operator "->>" in MermaidStrict; did you mean "-->"? (parsing continues in the declared dialect)
```

### I27 Impure guard
```text
error[E4004] StmacError ERR_STMAC_IMPURE_GUARD FLW-SYN-05 at 3:13: guard calls counter.inc(), which has a side effect; move the effect into the node body
```

### I28 Irreducible loop (two entries into one SCC)
```text
error[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE FLW-VAL-14 at 5:5: SCC {b, c} has two entries (a -> b, a -> c); restructure into a loop with one header or use $jump
```

## 10.3 Rule-coverage cross reference
The table lists, per area, the examples that exercise the rules (positive `X`, negative `I`); the coverage tool of FLW-CNF-01 recomputes it.

| Area | Positive | Negative |
| :--- | :--- | :--- |
| `LEX`, `SYN`, `MER`, `DOT`, `ANN` | X02, X07, X10, X11, X14, X18 | I04, I05, I14, I15, I16, I24, I26, I27 |
| `IR`, `KND`, `IDN`, `NRM`, `DET` | X03, X10, X14, X16, X21, X23 | I04, I22 |
| `VAL`, `LIM` | X03, X04, X05, X06, X09, X12, X13 | I01, I02, I03, I06, I07, I08, I19, I20, I23, I28 |
| `PL` | X01 to X13 | I01, I22 |
| `PPL`, `MIX` | X15 to X20 | I09 to I13, I17, I18, I25 |
| `FSM` | X21 | I27 |
| `CODE` | CX01 to CX24 | CI01 to CI25 |
| `CLONE` | CX06, CX07, CX17 (parallel-safe and not), Section 10.7 | CI15 |
| `EXE`, `INC`, `LAY` | X06, X11, X13, X23, X24 | I21 |

## 10.4 Property invariants
Each property is a `$test` / `$fuzz` target over generated flowcharts (a generator producing structured graphs: sequences, decisions, forks, loops with bounds, try regions) and over the corpus above.

| Id | Property |
| :--- | :--- |
| P-RT | `parse(print(parse(s)))` equals `parse(s)` as IR (Mermaid and native printers); `from_json_ir(to_json_ir(g))` equals `g` (FLW-IR-05) |
| P-DET | two runs, any thread count, any SIMD width, give identical IR, diagnostics, lowering text, layout and SVG bytes (FLW-DET-01) |
| P-ISO | renaming labels, styles, classes or comments never changes the content hash, the validation result or the lowering (FLW-IDN-04) |
| P-SCC | the SCC set of `validate()` equals the strongly connected components of a naive reachability closure; the dominator tree equals Cooper-Harvey-Kennedy |
| P-TERM | every graph accepted by `FullPipeline` validation terminates: each cycle has a finite `max_iters`, each join is satisfiable (property of FLW-VAL-06), checked by exhaustive small-state simulation |
| P-ORD | the canonical topological order is a linear extension of the forward-edge relation, and it is the lexicographically smallest one by declaration index (FLW-DET-05) |
| P-STG | every node of a lowered `$pl` belongs to exactly one stage; fused stages are chains satisfying F1-F6; no stage graph cycle exists except declared loop controllers |
| P-EQ | for random inputs the lowered `$pl` and the `LightweightExec` interpretation of the same graph produce identical retired results in identical order (FLW-PL-03), with and without fusion |
| P-ROB | results retire in input order for every pipeline width and every stage latency assignment (FLW-EXE-09) |
| P-FORK | a join receives branch results in branch-index order, independent of completion order (FLW-EXE-10) |
| P-CANCEL | cancelling at any suspension point leaves no leaked `$defer`, no held borrow and no half-written `$pass` container (FLW-EXE-07) |
| P-STATIC | no accepted `$ppl` contains a write to a non-parametric container (FLW-PPL-02); every captured non-parametric container is `$static` after lowering |
| P-GRAD | for an accepted `$ppl`, every `$param` has a non-zero-capable path to the loss; numeric gradients (central finite differences, float64) agree with the VJP within tolerance on random inputs; every declared `stop-grad` yields exactly zero gradient across the cut |
| P-PRED | the static predication of FLW-PPL-11 equals the branching evaluation of the same decision for every input (forward values and gradients) |
| P-LANE | the `ml::*`, `dl::*`, `bridge::*` slot, key and step-name sets of an accepted hybrid `$ppl` are pairwise disjoint (FLW-PPL-18) |
| P-FSM | the generated `$stmac` has one `$struct: $state_*` per reachable node, Form E only, no dangling transition, and its transition relation equals the control edge set (FLW-FSM-01..08) |
| P-INC | `reparse_incremental` equals the full parse after any edit sequence, including diagnostics, spans, ids and content hash (FLW-INC-06) |
| P-LAY | layout satisfies L-GEO (FLW-LAY-04): no overlaps, monotone ranks along forward edges, nodes inside their clusters |
| P-REC | the parser terminates in `O(n)` on every prefix and every single-character edit of every corpus unit and always returns a graph plus diagnostics (FLW-REC-05) |
| P-CODE-FENCE | for every block text and every fence length `n` that is longer than any backtick run of the text, `{{` + `n` backticks + text + `n` backticks + `}}` parses to a node whose `code.text` equals the text; shortening the fence to a run length present in the text yields exactly `ERR_FPE_CODE_FENCE_UNCLOSED` (FLW-CODE-04, 05) |
| P-CODE-BIND | binding is deterministic, order-independent of thread scheduling, and every bound pair satisfies `OutT <: InT`; renaming a node-local never changes the bindings, the generated text modulo local names, or the content hash (FLW-CODE-29, 40, 68) |
| P-CODE-EQ | the lowered object and the `LightweightExec` interpretation of a graph with code nodes retire identical results in identical order, with and without fusion (FLW-CODE-69) |
| P-CODE-INC | after any edit inside one block, `reparse_incremental` equals the full parse including kinds, ports, bindings and diagnostics, and only the node and its signature-dependants are re-checked (FLW-CODE-72) |
| P-CODE-RACE | no accepted graph contains two parallel accessors of one writable `state` container (FLW-CODE-42) |
| P-CLONE-EQ | parse, validate, layout, lowering and `run` give the single-clone result for every clone count `1..N` (FLW-CLONE-25) |
| P-CLONE-FAULT | killing any clone at any safepoint, also during drain, never changes the result and never loses or duplicates a work unit (FLW-CLONE-23, 24) |
| P-CLONE-ORDER | retired order equals input order for random unit latencies and random steals (FLW-CLONE-08) |
| P-CLONE-DEGRADE | every construct of FLW-CLONE-16 gives the single-clone result and the lint `FLW-LINT-clone-degraded` |
| P-CLONE-CANCEL | cancellation at any time delivers the prefix of results before the first cancelled index and the cancellation error of that index (FLW-CLONE-24) |
| P-CLONE-BITS | `$ppl` loss, gradients and updates are bit-exact across clone counts for fixed `num_microbatches` with the `deterministic` kernel flag (FLW-CLONE-12) |
| P-LIM | inputs at `limit - 1`, `limit` and `limit + 1` for every limit of Section 4.9 produce accept, accept, reject with the named diagnostic and without exceeding memory proportional to `limit` |

```vetra
$test: "FLW-VAL-11_unguarded_cycle_is_rejected" {
    $var: Result[FlowchartGraph, FlowchartError] r <- load_diagram_for(FlowchartMode::FullPipeline,
        "$pl: \"bad\" <- $flowchart(int x) -> int {\n $node: a { x <- x + 1; }\n $node: b { x <- x * 2; }\n @a ->> @b ->> @a;\n}");
    assert_exact(r.is_err());
    assert_eq(r.unwrap_err(), FlowchartError::ERR_FPE_UNGUARDED_CYCLE);
}

$test: "P-ORD_canonical_order_is_lexicographically_smallest" {
    $var: FlowchartGraph g <- FlowchartParserEngine::parse("flowchart TD\n A --> B\n A --> C\n B --> D\n C --> D\n", DialectMode::MermaidStrict).unwrap();
    assert_eq(g.canonical_order(), ["A", "B", "C", "D"]);
}

$test: "P-DET_lowering_is_byte_identical" {
    $var: VerifiedGraph v <- FlowchartParserEngine::verify(&sample_graph(), VerifyOptions::default()).unwrap();
    $var: str a <- FlowchartParserEngine::lower_pl(v.clone(), PlOptions::default()).unwrap().to_text();
    $var: str b <- FlowchartParserEngine::lower_pl(v, PlOptions::default()).unwrap().to_text();
    assert_eq(a, b);
}

$test: "FLW-PPL-06_declared_cut_is_legal" {
    assert(ppl_compiles(ssl_step_src));                        # X18: stop-grad declares the cut
    assert_eq(ppl_error(detach_src), Some(DlError::ERR_PPL_GRADIENT_PATH_CUT));   # I10
}

$fuzz: "FLW-REC-05_parser_never_panics"(Arr[uint8:1024] mutated_input) {
    $var: Result[FlowchartGraph, FlowchartError] r <- FlowchartParserEngine::parse(str::from_utf8_lossy(&mutated_input), DialectMode::NativeCollisionFree);
    assert(r.is_ok() || r.err().is_some());                    # always a typed result, never a panic
}
```

## 10.5 Worked examples: embedded code nodes (valid)

Examples `CX01`..`CX24` exercise Section 13. Flowchart sources that contain triple-backtick fences are shown inside a *longer* fence (four backticks), so the fences nest as in CommonMark (FLW-CODE-05). Every example gives the source, the port bindings, the classification and the lowered object (the generated class and the container header; generated local names `$_c_<id>_<name>` are abbreviated to the plain name where no collision exists). Unless stated, validation produces no diagnostic other than the info lint "implicit entry / exit" (FLW-NRM-12).

### CX01 STATEMENT chain fused into one stage (FLW-CODE-17, 23, 31, 60)
````text
$pl: "greet" <- $flowchart(str name) -> str {
    @mk{{```
        $var: str msg <- "hello, " + name;
        $ret msg;
    ```}} ->> @shout{{```
        $ret msg.to_upper();
    ```}} ->> $ret;
}
````
Ports: `mk` has no free name (`name` is a flowchart parameter: object scope, not a port); `shout` has the free name `msg`, bound **B3** to the anonymous result of `mk` (`str`). Classification: both `statement`. Stages: both are `process` nodes, F1 to F6 hold, so they fuse (`fused_from: [mk, shout]`).
```vetra
$cls: "Greet" {
    $mtd: $init() { }
    $mtd: "$_c_mk"(str name) -> str {                       # fused stage body: mk then shout
        $var: str msg <- "hello, " + name;
        $var: str msg_1 <- msg;                             # port mk -> shout became a local (FLW-PL-05)
        $ret msg_1.to_upper();
    }
}
$pl: ($name <- "greet"; $deps <- [$std::flowchart]; $object <- "Greet"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "mk" <- $micro_routine:"Greet.$_c_mk"(name);
}
```

### CX02 CALLABLE as a flow call, positional arguments, named return binding (FLW-CODE-21, 30, 32, 33)
````text
$pl: "pricing" <- $flowchart(u64 base, u32 bps) -> u64 {
    @src{{```
        $ret (base, bps);
    ```}} ->> @fee{{```
        $fn: "fee"(u64 amount, u32 rate_bps) -> u64 { $ret amount * rate_bps / 10000; }
    ```}} -:["bind charge = fee.ret"]->> @total{{```
        $ret base + charge;
    ```}} ->> $ret;
}
````
Ports: `src` out `ret: (u64, u32)`; `fee` in `amount, rate_bps` (the entry's parameters), bound **B3** positionally from the tuple (the edge `src -> fee` has no label); `fee` out `ret: u64`; `total` in `charge`, bound **B1** from `fee.ret` by the `bind` label. Classification: `src` statement, `fee` callable (flow call, one executable in-edge), `total` statement. The three nodes fuse; the entry stays a method.
```vetra
$cls: "Pricing" {
    $mtd: $init() { }
    $mtd: "fee"(u64 amount, u32 rate_bps) -> u64 { $ret amount * rate_bps / 10000; }
    $mtd: "$_c_src"(u64 base, u32 bps) -> u64 {
        $var: (u64, u32) args <- (base, bps);               # src
        $var: u64 charge <- $cslf.fee(args.0, args.1);      # flow call of fee: positional binding
        $ret base + charge;                                 # total
    }
}
$pl: ($name <- "pricing"; $deps <- [$std::flowchart]; $object <- "Pricing"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "src" <- $micro_routine:"Pricing.$_c_src"(base, bps);       # fused_from: src, fee, total
}
```

### CX03 SERVICE callable called directly by a statement (FLW-CODE-21, 32, 55)
````text
$pl: "norm_flow" <- $flowchart(str raw) -> str {
    $node: clean {{```
        $fn: "clean"(str s) -> str { $ret s.trim().to_lower(); }
    ```}}
    @use{{``` $ret clean(raw); ```}} ->> $ret;
}
````
Ports: `clean` has no executable edge, so it is a *service callable* (root, no stage, FLW-CODE-55); `use` calls it by name (direct call, an ordinary function call in `use`'s stage). Classification: `clean` callable (service), `use` statement. The call graph `use -> clean` is acyclic.
```vetra
$cls: "NormFlow" {
    $mtd: $init() { }
    $mtd: "clean"(str s) -> str { $ret s.trim().to_lower(); }
    $mtd: "$_c_use"(str raw) -> str { $ret $cslf.clean(raw); }
}
$pl: ($name <- "norm_flow"; $deps <- [$std::flowchart]; $object <- "NormFlow"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "use" <- $micro_routine:"NormFlow.$_c_use"(raw);
}
```

### CX04 DEFINITION: `$struct` plus `$impl`, hoisted and used by name (FLW-CODE-20)
````text
$pl: "geo" <- $flowchart(f64 x, f64 y) -> f64 {
    $node: shapes {{```
        $struct: Pt { f64 x; f64 y; }
        $impl: Pt { $fn: "norm"() -> f64 { $ret ($cslf.x * $cslf.x + $cslf.y * $cslf.y).sqrt(); } }
    ```}}
    @mk{{``` $ret Pt { x: x, y: y }; ```}} ->> @len{{``` $ret p.norm(); ```}} ->> $ret;
}
````
Ports: `shapes` has none; `mk` uses `Pt` (object scope); `len` has the free name `p`, **B3** from `mk`'s result of type `Pt`. Classification: `shapes` definition (no stage, no state, no edge), `mk` and `len` statements (fused).
```vetra
$struct: Pt { f64 x; f64 y; }                                        # hoisted into the definition scope
$impl: Pt { $fn: "norm"() -> f64 { $ret ($cslf.x * $cslf.x + $cslf.y * $cslf.y).sqrt(); } }
$cls: "Geo" {
    $mtd: $init() { }
    $mtd: "$_c_mk"(f64 x, f64 y) -> f64 {
        $var: Pt p <- Pt { x: x, y: y };
        $ret p.norm();
    }
}
$pl: ($name <- "geo"; $deps <- [$std::flowchart]; $object <- "Geo"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "mk" <- $nano_routine:"Geo.$_c_mk"(x, y);
}
```

### CX05 DEFINITION: `$enum` and `$cls`, a definition node never takes an edge (FLW-CODE-20)
````text
$pl: "grade" <- $flowchart(u32 score) -> Level {
    $node: model {{```
        $enum: Level { Low, Mid, High }
        $cls: "Grader" {
            $field: u32 cut;
            $mtd: $init(u32 cut) { $cslf.cut <- cut; }
            $mtd: "grade"(u32 s) -> Level { $ret if (s >= $cslf.cut) { Level::High } else { Level::Low }; }
        }
    ```}}
    $node: g {{``` $ret Grader(50u).grade(score); ```}}
    @g ->> $ret;
}
````
`model` is a `definition` node (the `$enum` and `$cls` go to the definition scope); `g` is a `statement` that builds the class locally. An edge such as `model ->> g` would be `ERR_FPE_CODE_DEF_CONFLICT` (I10 of Section 10.6).
```vetra
$enum: Level { Low, Mid, High }
$cls: "Grader" { $field: u32 cut;  $mtd: $init(u32 cut) { $cslf.cut <- cut; }  $mtd: "grade"(u32 s) -> Level { $ret if (s >= $cslf.cut) { Level::High } else { Level::Low }; } }
$cls: "Grade" {
    $mtd: $init() { }
    $mtd: "$_c_g"(u32 score) -> Level { $ret Grader(50u).grade(score); }
}
$pl: ($name <- "grade"; $deps <- [$std::flowchart]; $object <- "Grade"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "g" <- $micro_routine:"Grade.$_c_g"(score);
}
```

### CX06 STATE `$dict` shared read-only by two parallel branches (FLW-CODE-22, 34, 35, 42(c), 43, 63)
````text
$pl: "tag_flow" <- $flowchart(str text) -> (u32, u32) {
    $node: cfg {{``` $var: $dict[str, u32] weights <- {"a": 2, "b": 3}; ```}}
    @split{{``` $ret text; ```}} ++>> (
        @wa{{``` $ret weights["a"] * t.len(); ```}},
        @wb{{``` $ret weights["b"] * t.len(); ```}}
    ) >>++ @pair{{```
        $ret (a, b);
    ```}} ->> $ret;
}
````
Ports: `cfg` is a `state` node with the out-port `weights` (`$dict[str, u32]`, `$ref`, life `object`), reached **by name** (object scope) by `wa` and `wb`; `split` out `ret: str` is delivered to both branches as the shared `$ref` input `t` (**B3**; a read-only borrow may be shared by all branches, FLW-CODE-34); the join delivers the tuple `(wa, wb)`; `pair` has the free names `a`, `b`, **B3** positionally in order of first occurrence. Both branches only read `weights`, so FLW-CODE-42(c) allows sharing; the fork makes the pipeline `parallel` (FLW-PL-08).
```vetra
$cls: "TagFlow" {
    $field: $dict[str, u32] weights;                         # state node cfg, life object
    $mtd: $init() { $cslf.weights <- {"a": 2, "b": 3}; }
    $mtd: "$_c_wa"(&str t) -> u32 { $ret $cslf.weights["a"] * t.len(); }
    $mtd: "$_c_wb"(&str t) -> u32 { $ret $cslf.weights["b"] * t.len(); }
    $mtd: "$_c_pair"(u32 a, u32 b) -> (u32, u32) { $ret (a, b); }
}
$pl: ($name <- "tag_flow"; $deps <- [$std::flowchart]; $object <- "TagFlow"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 2) {
    $tc: "tc_default_bulk";
    $rob: ($entries <- 32; $commit_width <- 2; $precise_exceptions <- true);
    $stage: "fork_0" <- $nano_routine:"TagFlow.$_c_split"(text) ||> $latch[fork_0_wa];
    $stage: "wa"     <- $nano_routine:"TagFlow.$_c_wa"()        ||> $latch[wa_join_0];
    $stage: "wb"     <- $nano_routine:"TagFlow.$_c_wb"()        ||> $latch[wb_join_0];
    $stage: "join_0" <- $nano_routine:"TagFlow.$_c_pair"()      |> $latch[join_0_end];
}
```

### CX07 STATE `$queue` accessed by two adjacent statements: pinned into one stage (FLW-CODE-42(b), 60)
````text
$pl: "batcher" <- $flowchart(u32 item) -> u32 {
    $node: backlog {{``` $var: $queue[u32] q <- $queue:new(capacity <- 1024); ```}}
    @push{{``` q.push(item); ```}} ->> @drain{{```
        $var: u32 sum <- 0;
        while (q.len() > 0) { sum += q.pop().unwrap(); }
        $ret sum;
    ```}} ->> $ret;
}
````
Ports: `q` is a `state` port (`$mut_ref` of the field, life `object`); `push` and `drain` both mutate it, so they are accessors of one mutable state: the lowering *fuses* them into one stage (they are adjacent `process` nodes, F1 to F6), which satisfies FLW-CODE-42(b). Separating them with `@stage("DRAIN")` would be `ERR_FPE_FORK_BORROW_CONFLICT` (I15 of Section 10.6) unless `q` were a `$chan`.
```vetra
$cls: "Batcher" {
    $field: $queue[u32] q;
    $mtd: $init() { $cslf.q <- $queue:new(capacity <- 1024); }
    $mtd: "$_c_push"(u32 item) -> u32 {                       # fused: push, drain
        $cslf.q.push(item);
        $var: u32 sum <- 0;
        while ($cslf.q.len() > 0) { sum += $cslf.q.pop().unwrap(); }
        $ret sum;
    }
}
$pl: ($name <- "batcher"; $deps <- [$std::flowchart]; $object <- "Batcher"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "push" <- $micro_routine:"Batcher.$_c_push"(item);
}
```

### CX08 STATE `$list` with `life: run`, moved along ports (FLW-CODE-41, 43)
````text
$pl: "collect" <- $flowchart(Arr[u32:4] xs) -> $list[u32] {
    $node: acc @code(kind: state, life: run) {{``` $var: $list[u32] out <- []; ```}}
    @fill{{``` for ($var: u32 i in 0..4) { out.push(xs[i] * 2); } $ret out; ```}} ->> $ret;
}
````
Ports: `acc` is a `state` node with `life: run`: `out` is created at the start of each run, `$own`, and `fill` moves it out (**B2**: the name `out` is bound from the state port, ownership `$own` because the block returns it). Because it never outlives one item, concurrent items share nothing (FLW-CODE-43). Without `life: run` the same graph would be subject to the single-stage rule of FLW-CODE-42(b) and `$ret out` would be a move out of the object (rejected).
```vetra
$cls: "Collect" {
    $mtd: $init() { }                                         # no object-lifetime state
    $mtd: "$_c_fill"(Arr[u32:4] xs) -> $list[u32] {
        $var: $list[u32] out <- [];                           # run-lifetime state, constructed at run start
        for ($var: u32 i in 0..4) { out.push(xs[i] * 2); }
        $ret out;
    }
}
$pl: ($name <- "collect"; $deps <- [$std::flowchart]; $object <- "Collect"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "fill" <- $micro_routine:"Collect.$_c_fill"(xs);
}
```

### CX09 STATE `Arr` ring with the repeat literal, read by a callable through a reference (FLW-CODE-22, 30, 41)
````text
$pl: "ring_sum" <- $flowchart(u32 idx) -> u32 {
    $node: ring {{``` $var: Arr[u32:8] buf <- [1u32; 8]; ```}}
    @pick{{```
        $fn: "pick"(&Arr[u32:8] b, u32 i) -> u32 { $ret b[i % 8]; }
    ```}} ->> $ret;
    ring -:["bind b = ring.buf, i = idx"]->> pick;
}
````
Ports: `buf` is the out-port of `ring` (`Arr[u32:8]`, `$ref`: the only consumer reads it); the callable's parameter `b` is bound **B1** from `ring.buf` (as a reference to the field, no copy), `i` **B1** from the flowchart parameter `idx` (an unqualified `src` that is no out-port of the predecessor may name a flowchart parameter or a container `$pass` name, FLW-CODE-30). Classification: `ring` state, `pick` callable (flow call; the second edge is a data edge from the state node).
```vetra
$cls: "RingSum" {
    $field: Arr[u32:8] buf;
    $mtd: $init() { $cslf.buf <- [1u32; 8]; }                 # repeat literal, N = 8 is a compile-time constant
    $mtd: "pick"(&Arr[u32:8] b, u32 i) -> u32 { $ret b[i % 8]; }
    $mtd: "$_c_pick"(u32 idx) -> u32 { $ret $cslf.pick(&$cslf.buf, idx); }
}
$pl: ($name <- "ring_sum"; $deps <- [$std::flowchart]; $object <- "RingSum"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "pick" <- $nano_routine:"RingSum.$_c_pick"(idx);
}
```

### CX10 STATE `$tree` built once, walked by a statement (FLW-CODE-22)
````text
$pl: "route" <- $flowchart(str ip) -> str {
    $node: rules {{```
        $tree: $name <- "routing" {
            $root: "eval_ip" {
                $left: "local" { $leaf: "internal"; };
                $right: "wan" { $leaf: "gateway"; };
            };
        }
    ```}}
    @walk{{``` $ret routing.dispatch(ip); ```}} ->> $ret;
}
````
Classification: `rules` holds one named container construction (the `$tree` literal), so it is a `state` node (not `definition`: a `$tree` literal is a container, tie-break (b)/(a) of FLW-CODE-18). `routing` is an out-port by name; `walk` reads it through the object scope.
```vetra
$cls: "Route" {
    $field: $tree[str] routing;
    $mtd: $init() {
        $cslf.routing <- routing_tree();                      # the $tree literal of the block, built once
    }
    $mtd: "$_c_walk"(str ip) -> str { $ret $cslf.routing.dispatch(ip); }
}
$pl: ($name <- "route"; $deps <- [$std::flowchart]; $object <- "Route"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "walk" <- $micro_routine:"Route.$_c_walk"(ip);
}
```

### CX11 STATE `$graph` shared read-only with a callable doing a traversal (FLW-CODE-22, 32)
````text
$pl: "reach" <- $flowchart(u32 from, u32 to) -> bool {
    $node: topo {{``` $var: $graph[u32] g <- $graph[u32]:from_edges([(0, 1, 1), (1, 2, 1), (2, 3, 1)]); ```}}
    $node: path {{```
        $fn: "reachable"(&$graph[u32] g, u32 a, u32 b) -> bool { $ret g.bfs(a).contains(b); }
    ```}}
    @ask{{``` $ret reachable(&g, from, to); ```}} ->> $ret;
}
````
Ports: `topo` state (`g`, `$ref`); `path` has no executable edge: a service callable; `ask` calls it directly with `&g` (the name `g` resolves to the state port through the object scope). The service callable and the state are roots; `ask` is the only stage.
```vetra
$cls: "Reach" {
    $field: $graph[u32] g;
    $mtd: $init() { $cslf.g <- $graph[u32]:from_edges([(0, 1, 1), (1, 2, 1), (2, 3, 1)]); }
    $mtd: "reachable"(&$graph[u32] g, u32 a, u32 b) -> bool { $ret g.bfs(a).contains(b); }
    $mtd: "$_c_ask"(u32 from, u32 to) -> bool { $ret $cslf.reachable(&$cslf.g, from, to); }
}
$pl: ($name <- "reach"; $deps <- [$std::flowchart]; $object <- "Reach"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "ask" <- $micro_routine:"Reach.$_c_ask"(from, to);
}
```

### CX12 SUBPIPELINE: a nested flowchart becomes a stage group, nested fences (FLW-CODE-05, 24, 64)
`````text
$pl: "outer" <- $flowchart(str s) -> u64 {
    @prep{{``` $ret s.trim(); ```}} ->> @hash{{````
        $pl: "hasher" <- $flowchart(str t) -> u64 {
            @mix{{``` $ret fnv1a(t); ```}} ->> $ret;
        }
    ````}} ->> $ret;
}
`````
The `hash` block contains a node that itself uses a three-backtick fence, so the block uses a four-backtick fence (and this document shows the source in five). Ports: the nested flowchart's parameter is the input of `hash`, **B3** from `prep`; its result is `u64`. Classification: `prep` statement, `hash` subpipeline (one pipeline item). `hash` is a stage boundary (`subroutine`, FLW-PL-04); the nested `$pl` is a member object `Hasher` of the outer object.
```vetra
$cls: "Outer" {
    $field: Hasher hash_member;                               # nested member object (FLW-CODE-64)
    $mtd: $init() { $cslf.hash_member <- Hasher(); }
    $mtd: "$_c_prep"(str s) -> str { $ret s.trim(); }
    $async $mtd: "$_c_hash"(str t) -> u64 { $ret $await (t |> $cslf.hash_member); }
}
$pl: ($name <- "outer"; $deps <- [$std::flowchart]; $object <- "Outer"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "prep" <- $micro_routine:"Outer.$_c_prep"(s) |> $latch[prep_hash];
    $stage: "hash" <- $routine:"Outer.$_c_hash"();
}
```

### CX13 SUBPIPELINE: a nested `$ppl` inside a `$ppl`, one schedule (FLW-CODE-24, 64; FLW-MIX-03)
`````text
$ppl: "twin" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    $node: blk {{````
        $ppl: "mlp" <- $flowchart(TorchTensor[float32] h) -> TorchTensor[float32] {
            $node: w {{``` $var: Linear fc1 <- Linear(16, 16, true); $var: Linear fc2 <- Linear(16, 16, true); ```}}
            @up{{``` $ret relu(fc1(h)); ```}} ->> @down{{``` $ret fc2(z); ```}} ->> $ret;
        }
    ````}}
    @pre{{``` $ret rms_norm(x); ```}} ->> @blk ->> @post{{``` $ret y + x; ```}} ->> $ret;
}
`````
A nested `$ppl` inside a `ppl` region is legal (FLW-CODE-24): its stages join the enclosing schedule and its `$param`s the enclosing `parameters()` list under the prefix `blk`. Inside, `w` is a `state` node (two modules), `up` and `down` bind by **B3** (`z`). `post` has the free name `y`, **B3** from `blk`; `x` is the residual flowchart parameter. Classification: `pre`, `post` statements; `blk` subpipeline.
```vetra
$cls: "Twin" {
    $field: Mlp blk;                                          # nested $ppl member; parameters() = blk.* + own
    $mtd: $init() { $cslf.blk <- Mlp(); }
    $mtd: "$_c_pre"(TorchTensor[float32] x) -> TorchTensor[float32] { $ret rms_norm(x); }
    $mtd: "$_c_post"(TorchTensor[float32] y, TorchTensor[float32] x) -> TorchTensor[float32] { $ret y + x; }
    $mtd: $fw(TorchTensor[float32] x) -> TorchTensor[float32] {
        $var: TorchTensor[float32] h <- $cslf.$_c_pre(x);
        $var: TorchTensor[float32] y <- $cslf.blk(h);         # object call of the member: its $fw
        $ret $cslf.$_c_post(y, x);
    }
}
$ppl: ($name <- "twin"; $deps <- [$std::dl, $std::flowchart]; $object <- "Twin") {
    $stage: "pre"  <- $routine:"Twin.$_c_pre"(x);
    $stage: "blk"  <- $routine:"Twin.blk"();
    $stage: "post" <- $routine:"Twin.$_c_post"();
}
```

### CX14 Binding by label B1 with rename (FLW-CODE-29, 30)
````text
$pl: "stats" <- $flowchart(Arr[f64:4] xs) -> f64 {
    @sum{{``` $var: f64 total <- 0.0; for ($var: u32 i in 0..4) { total += xs[i]; } $export: { total }; ```}}
      -:["bind s = total"]->> @mean{{``` $ret s / 4.0; ```}} ->> $ret;
}
````
Ports: `sum` out `total: f64` (exported), `ret` absent (no `$ret`, the last statement is the export); `mean` in `s`; the label binds `s = total` (**B1**), overriding any name match (`s` is not exported by `sum`).
```vetra
$cls: "Stats" {
    $mtd: $init() { }
    $mtd: "$_c_sum"(Arr[f64:4] xs) -> f64 {                   # fused: sum, mean
        $var: f64 total <- 0.0;
        for ($var: u32 i in 0..4) { total += xs[i]; }
        $var: f64 s <- total;                                 # B1 binding s = total
        $ret s / 4.0;
    }
}
$pl: ($name <- "stats"; $deps <- [$std::flowchart]; $object <- "Stats"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "sum" <- $micro_routine:"Stats.$_c_sum"(xs);
}
```

### CX15 Binding by exported name B2, several ports (FLW-CODE-28, 29)
````text
$pl: "parse2" <- $flowchart(str line) -> u32 {
    @split{{``` $var: $list[str] parts <- line.split(","); $var: u32 n <- parts.len(); $export: { parts, n }; ```}}
      ->> @use{{``` $ret n + parts[0].len(); ```}} ->> $ret;
}
````
Ports: `split` exports `parts`, `n`; `use` has the free names `n`, `parts`: both resolved by **B2** (same names), so no payload and no label are needed; order does not matter.
```vetra
$cls: "Parse2" {
    $mtd: $init() { }
    $mtd: "$_c_split"(str line) -> u32 {
        $var: $list[str] parts <- line.split(",");
        $var: u32 n <- parts.len();
        $ret n + parts[0].len();                              # use, with n and parts bound by name
    }
}
$pl: ($name <- "parse2"; $deps <- [$std::flowchart]; $object <- "Parse2"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "split" <- $micro_routine:"Parse2.$_c_split"(line);
}
```

### CX16 Positional binding B3 with a payload tuple and a default (FLW-CODE-31, 38)
````text
$pl: "clamp" <- $flowchart(i32 v) -> i32 {
    @bounds{{``` $ret (-10, 10, v); ```}} ->> @apply{{```
        $pass { i32 lo; i32 hi; i32 x <- 0; }
        $ret if (x < lo) { lo } else if (x > hi) { hi } else { x };
    ```}} ->> $ret;
}
````
Ports: `bounds` out `ret: (i32, i32, i32)`. `apply` declares three inputs in the `$pass` header (`lo`, `hi` required, `x` defaulted); B1 and B2 bind nothing, so `U = [lo, hi, x]` in header order and `P = (-10, 10, v)` has `k = 3`: `lo <- -10`, `hi <- 10`, `x <- v`; positional binding never reorders. If `bounds` returned only a pair `(-10, 10)`, `x` would take its default `0`.
```vetra
$cls: "Clamp" {
    $mtd: $init() { }
    $mtd: "$_c_bounds"(i32 v) -> i32 {
        $var: (i32, i32, i32) p <- (-10, 10, v);
        $var: i32 lo <- p.0;  $var: i32 hi <- p.1;  $var: i32 x <- p.2;     # B3 in header order
        $ret if (x < lo) { lo } else if (x > hi) { hi } else { x };
    }
}
$pl: ($name <- "clamp"; $deps <- [$std::flowchart]; $object <- "Clamp"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "bounds" <- $nano_routine:"Clamp.$_c_bounds"(v);
}
```

### CX17 Fork and join, tuple delivery in branch order (FLW-CODE-35, 63; P-FORK)
````text
$pl: "minmax" <- $flowchart(Arr[i32:8] xs) -> (i32, i32) {
    @in{{``` $ret xs; ```}} ++>> (
        @lo{{``` $var: i32 m <- v[0]; for ($var: u32 i in 1..8) { if (v[i] < m) { m <- v[i]; } } $ret m; ```}},
        @hi{{``` $var: i32 m <- v[0]; for ($var: u32 i in 1..8) { if (v[i] > m) { m <- v[i]; } } $ret m; ```}}
    ) >>++ @both{{``` $ret (a, b); ```}} ->> $ret;
}
````
Both branches read the shared `$ref` input `v` (B3 from `in`); the locals `m` of the two blocks do not collide (FLW-CODE-40). The join delivers `(lo, hi)` in branch order whatever finishes first; `both` binds `a`, `b` by **B3**.
```vetra
$cls: "Minmax" {
    $mtd: $init() { }
    $mtd: "$_c_lo"(&Arr[i32:8] v) -> i32 { $var: i32 m <- v[0]; for ($var: u32 i in 1..8) { if (v[i] < m) { m <- v[i]; } } $ret m; }
    $mtd: "$_c_hi"(&Arr[i32:8] v) -> i32 { $var: i32 m <- v[0]; for ($var: u32 i in 1..8) { if (v[i] > m) { m <- v[i]; } } $ret m; }
    $mtd: "$_c_both"(i32 a, i32 b) -> (i32, i32) { $ret (a, b); }
}
$pl: ($name <- "minmax"; $deps <- [$std::flowchart]; $object <- "Minmax"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 2) {
    $tc: "tc_default_bulk";
    $rob: ($entries <- 32; $commit_width <- 2; $precise_exceptions <- true);
    $stage: "fork_0" <- $nano_routine:"Minmax.$_c_in"(xs) ||> $latch[fork_0_lo];
    $stage: "lo"     <- $micro_routine:"Minmax.$_c_lo"()  ||> $latch[lo_join_0];
    $stage: "hi"     <- $micro_routine:"Minmax.$_c_hi"()  ||> $latch[hi_join_0];
    $stage: "join_0" <- $nano_routine:"Minmax.$_c_both"() |> $latch[join_0_end];
}
```

### CX18 Join with `merge` delivery and with `dict` delivery (FLW-CODE-35)
````text
$pl: "report" <- $flowchart(u32 n) -> str {
    @go{{``` $ret n; ```}} ++>> (
        @cnt{{``` $var: u32 rows <- m * 2; $export: { rows }; ```}},
        @cost{{``` $var: u32 price <- m * 5; $export: { price }; ```}}
    ) >>++ @fmt{{``` $ret "rows=" + rows.to_str() + " price=" + price.to_str(); ```}} ->> $ret;
}
````
Ports: `cnt` and `cost` bind `m` **B3** from `go` (shared `$ref`/`Copy` `u32`); the join consumer `fmt` has the free names `rows`, `price`; the exported names of the branch tails match them (**B2**, `merge` delivery). Exporting `rows` from both branches would be `ERR_FPE_CODE_AMBIGUOUS_BINDING` unless `bind rows = cnt.rows` is written (CI06).
```vetra
$cls: "Report" {
    $mtd: $init() { }
    $mtd: "$_c_cnt"(u32 m) -> u32 { $ret m * 2; }
    $mtd: "$_c_cost"(u32 m) -> u32 { $ret m * 5; }
    $mtd: "$_c_fmt"(u32 rows, u32 price) -> str { $ret "rows=" + rows.to_str() + " price=" + price.to_str(); }
}
$pl: ($name <- "report"; $deps <- [$std::flowchart]; $object <- "Report"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 2) {
    $tc: "tc_default_bulk";
    $rob: ($entries <- 32; $commit_width <- 2; $precise_exceptions <- true);
    $stage: "fork_0" <- $nano_routine:"Report.$_c_go"(n)   ||> $latch[fork_0_cnt];
    $stage: "cnt"    <- $nano_routine:"Report.$_c_cnt"()   ||> $latch[cnt_join_0];
    $stage: "cost"   <- $nano_routine:"Report.$_c_cost"()  ||> $latch[cost_join_0];
    $stage: "join_0" <- $micro_routine:"Report.$_c_fmt"()  |> $latch[join_0_end];
}
```
`dict` delivery: the same fork with the consumer written as
````text
    ) >>++ $join(all) -:["bind r = *"]->> @fmt{{``` $ret (r["cnt"] + r["cost"]).to_str(); ```}} ->> $ret;
````
where the branch results are plain `ret` values (`u32`); `r` is `$dict[str, u32]` with the keys `"cnt"`, `"cost"` (branch-tail ids, in branch-index order); the generated stage method receives `$dict[str, u32] r` built by the join's gather stage.

### CX19 Decision merge with code arms, least upper bound (FLW-CODE-35; FLW-VAL-21, 24a)
````text
$pl: "sign" <- $flowchart(i64 v) -> str {
    $if: "s"(v >= 0) {
        true  ->> @pos{{``` $ret "pos"; ```}} ->> @out;
        false ->> @neg{{``` $ret "neg"; ```}} ->> @out;
    };
    $node: out {{``` $ret label + ":" + v.to_str(); ```}}
    @out ->> $ret;
}
````
Both arms deliver `str` to `out`; the free name `label` is bound **B3** in each arm (same input set, types unify to `str`). The decision is exhaustive (`true` / `false`).
```vetra
$cls: "Sign" {
    $mtd: $init() { }
    $mtd: "$_c_s"(i64 v) -> str {                             # region stage of the decision (FLW-PL-13)
        $var: str label <- "";
        if (v >= 0) { label <- "pos"; } else { label <- "neg"; }
        $ret label + ":" + v.to_str();                        # out
    }
}
$pl: ($name <- "sign"; $deps <- [$std::flowchart]; $object <- "Sign"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "s" <- $micro_routine:"Sign.$_c_s"(v);
}
```

### CX20 Error edge: `Result` unwrapped on the normal edge, `err` bound by the handler (FLW-CODE-44; FLW-SYN-10)
````text
$pl: "load" <- $flowchart(str path) -> Result[u32, IoErr] {
    @read{{``` $ret Ok(read_text(path)?.len()); ```}} -!>[IoErr]->> @fail{{``` $ret Err(err); ```}} ->> $ret;
    @read ->> @done{{``` $ret Ok(n); ```}} ->> $ret;
}
````
`read` returns `Result[u32, IoErr]` and has a `-!>` edge: the normal edge carries `u32`, the fault edge carries `IoErr` under the port name `err`. `done` binds `n` **B3** from the unwrapped `u32`.
```vetra
$cls: "Load" {
    $mtd: $init() { }
    $mtd: "$_c_read"(str path) -> Result[u32, IoErr] { $ret Ok(read_text(path)?.len()); }
    $mtd: "$_c_fail"(IoErr err) -> Result[u32, IoErr] { $ret Err(err); }
    $mtd: "$_c_done"(u32 n) -> Result[u32, IoErr] { $ret Ok(n); }
}
$pl: ($name <- "load"; $deps <- [$std::flowchart]; $object <- "Load"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "read" <- $routine:"Load.$_c_read"(path) |> $latch[read_done];     # landing pad of -!> routes IoErr to "fail" (FLW-PL-16)
    $stage: "done" <- $nano_routine:"Load.$_c_done"();
    $stage: "fail" <- $nano_routine:"Load.$_c_fail"();
}
```

### CX21 Whole flowchart as a `$ppl` object with `$fw` (FLW-CODE-56, 57, 59; FLW-PPL-01..06)
````text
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
````
The source has no container keyword and is compiled by `compile()` (mode chosen by FLW-CODE-56); `proj` constructs a parametric container (through the `$cls` with a `$param` field), so the content-based rule of FLW-CODE-56(4) selects `$ppl`. `lin` is a `definition`; `proj` is a `state` node (named construction `fc`, a module: `life: object`, registered by `parameters()`); `norm`, `mix`, `res` are `statement` nodes; `mix` binds `h` **B3** from `norm`, `res` binds `y` **B3** from `mix`, and `x` is the residual flowchart parameter. Static rule: the only non-`$param` state is read-only (promoted `$static`), so E6002 does not fire; the gradient path `x -> norm -> mix -> res` reaches the loss through differentiable nodes (E6003 does not fire).
```vetra
$cls: "Lin" { $field: $param[float32] w;  $mtd: $init(usize d_in, usize d_out) { $cslf.w <- $param[float32].randn([d_in, d_out]); }  $mtd: $fw(TorchTensor[float32] h) -> TorchTensor[float32] { $ret h @ $cslf.w; } }
$cls: "Block" {
    $field: Lin fc;                                           # state node proj, life object, a $param holder
    $mtd: $init() { $cslf.fc <- Lin(16, 16); }
    $mtd: "$_c_norm"(TorchTensor[float32] x) -> TorchTensor[float32] { $ret rms_norm(x); }
    $mtd: "$_c_mix"(TorchTensor[float32] h) -> TorchTensor[float32] { $ret $cslf.fc(h); }
    $mtd: "$_c_res"(TorchTensor[float32] y, TorchTensor[float32] x) -> TorchTensor[float32] { $ret x + y; }
    $mtd: $fw(TorchTensor[float32] x) -> TorchTensor[float32] {          # obj(x) runs the whole flow
        $var: TorchTensor[float32] h <- $cslf.$_c_norm(x);
        $var: TorchTensor[float32] y <- $cslf.$_c_mix(h);
        $ret $cslf.$_c_res(y, x);
    }
}
$ppl: ($name <- "block"; $deps <- [$std::dl, $std::flowchart]; $object <- "Block") {
    $stage: "norm" <- $routine:"Block.$_c_norm"(x);
    $stage: "mix"  <- $routine:"Block.$_c_mix"();
    $stage: "res"  <- $routine:"Block.$_c_res"();
}
$var: Block net <- Block();               # instantiation: $init
$var: TorchTensor[float32] out <- net(x_batch);   # object call: $fw
```

### CX22 Mixed graph: a `$pl` object embedding a `$ppl` member (FLW-CODE-65; FLW-MIX-02(a), FLW-MIX-04)
````text
$pl: "etl_train" <- $flowchart(Arr[f32:16] raw) -> f32 {
    $node: net @code(region: ppl) {{``` $var: Mlp model <- Mlp(16, 4); ```}}
    $subgraph: step @region(ppl) {
        @fwd{{``` $ret model(feats).sum(); ```}}
    }
    @clean{{``` $ret raw.map($lambda(v): if (v < 0.0f32) { 0.0f32 } else { v }); ```}} ->> @step ->> $ret;
}
````
`clean` is a `pl` statement; `step` is a cluster tagged `ppl` (one `fwd` statement; the edge into the cluster id is expanded to its entry `fwd`, FLW-NRM-04), `net` is a gradient-bearing `state` node (a module) in the `ppl` region and `fwd` reaches it by name. The outer object is `$pl`; the `ppl` region is generated as the member object `EtlTrainStep`, held in a `$field` and called from a `subroutine` stage. The payload `clean -> fwd` (`feats`, **B3**) is staged into `$preg` inputs, the result comes back detached (FLW-MIX-04).
```vetra
$cls: "EtlTrainStep" {
    $field: Mlp model;                                        # parameters() of the ppl member
    $mtd: $init() { $cslf.model <- Mlp(16, 4); }
    $mtd: $fw($preg[float32] feats) -> $preg[float32] { $ret $cslf.model(feats).sum(); }
}
$cls: "EtlTrain" {
    $field: EtlTrainStep step;                                # member object, the only $ppl part
    $mtd: $init() { $cslf.step <- EtlTrainStep(); }
    $mtd: "$_c_clean"(Arr[f32:16] raw) -> Arr[f32:16] { $ret raw.map($lambda(v): if (v < 0.0f32) { 0.0f32 } else { v }); }
    $mtd: "$_c_step"(Arr[f32:16] feats) -> f32 { $ret $cslf.step($preg[float32].stage(feats)).detach().to_f32(); }
}
$pl: ($name <- "etl_train"; $deps <- [$std::flowchart, $std::dl]; $object <- "EtlTrain"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "tc_default_bulk";
    $stage: "clean" <- $micro_routine:"EtlTrain.$_c_clean"(raw) |> $latch[clean_step];
    $stage: "step"  <- $routine:"EtlTrain.$_c_step"();                       # subroutine stage bound to the $ppl member
}
```

### CX23 Fence escaping, `{{` and `}}` as plain text, inline and block forms (FLW-CODE-03, 04, 05, 07)
`````text
$pl: "doc" <- $flowchart(str name) -> str {
    @tpl{{````vetra
        $var: str fence <- "```";                  # a run of three backticks is plain text inside a four-backtick fence
        $var: str open <- "{{" + name + "}}";      # {{ and }} are plain text
        $ret fence + open + fence;
    ````}} ->> $ret;
}
`````
The outer fence has five backticks (so the example can show the four-backtick fence); the code node uses a four-backtick fence with the optional info string `vetra` (block form). The string `"```"` is a run of three backticks, shorter than `n = 4`, hence text. With a three-backtick fence the same text would be the premature fence of CI02. Dedent removes the common four-space indent in `source()` only.
```vetra
$cls: "Doc" {
    $mtd: $init() { }
    $mtd: "$_c_tpl"(str name) -> str {
        $var: str fence <- "```";
        $var: str open <- "{{" + name + "}}";
        $ret fence + open + fence;
    }
}
$pl: ($name <- "doc"; $deps <- [$std::flowchart]; $object <- "Doc"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "tpl" <- $micro_routine:"Doc.$_c_tpl"(name);
}
```

### CX24 Mermaid-subset code node with a label and a `kind` override (FLW-CODE-01, 10, 19)
````text
flowchart LR
    S([Start]) --> D["Double it"]{{```
        $fn: "double"(i64 v) -> i64 { $ret v * 2; }
    ```}}:::vt_code_callable --> E([End])
````
Mermaid-subset text (`MermaidStrict` with the code extension, mode `DisplayOnly` by default; `compile` with bindings promotes it to `FullPipeline`): the label `Double it` precedes `{{`; the class `vt_code_callable` is the Mermaid spelling of `@code(kind: callable)` (the content is admissible, so the override only confirms the classification). `S` and `E` are markers (no stage). `D` is a flow-called callable whose parameter `v` is bound **B3** from the payload entering the flowchart.
```vetra
$cls: "Flow" {
    $mtd: $init() { }
    $mtd: "double"(i64 v) -> i64 { $ret v * 2; }
    $mtd: "$_c_D"(i64 v) -> i64 { $ret $cslf.double(v); }
}
$pl: ($name <- "flow"; $deps <- [$std::flowchart]; $object <- "Flow"; $threading <- SISE; $pipelining <- none; $issue_width <- 1) {
    $stage: "D" <- $micro_routine:"Flow.$_c_D"(v);
}
```

## 10.6 Invalid code nodes and their exact diagnostics

Same notation as Section 10.2. `FlowchartError` codes in the overflow band are written in the extended form `E1-927000nnn`; the position `l:c` is the flowchart-file position and `[code l:c]` the embedded position (FLW-CODE-08).

### CI01 Unterminated fence
````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{```
        $ret x + 1;
    }} ->> $ret;
}
````
```text
error[E1-927000004] FlowchartError::ERR_FPE_CODE_FENCE_UNCLOSED (FPE-E018) FLW-CODE-04 at 2:7: fence of 3 backticks opened here is never closed by a run of >= 3 backticks followed by "}}"; the `}}` at 4:5 follows no fence
```

### CI02 Premature fence (a body containing a run that would close it)
````text
$pl: "bad" <- $flowchart(str s) -> str {
    @a{{```
        $ret "```" + s;
    ```}} ->> $ret;
}
````
```text
error[E1-927000004] FlowchartError::ERR_FPE_CODE_FENCE_UNCLOSED (FPE-E018) FLW-CODE-04 at 3:18: run of 3 backticks not followed by "}}" inside a fence of length 3 (premature fence); use a longer fence (4 backticks) for the block
```

### CI03 Foreign language in the info string
````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{```python
        return x + 1
    ```}} ->> $ret;
}
````
```text
error[E9287] FlowchartError::ERR_FPE_UNSUPPORTED_DIALECT_FEATURE FLW-CODE-06 at 2:10: info string "python" is not "vetra"; foreign code is never embedded
```

### CI04 Embedded syntax error, with the embedded mapping
````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{```
        $var: int y <- (x + ;
        $ret y;
    ```}} ->> $ret;
}
````
```text
error[E1-927000005] FlowchartError::ERR_FPE_CODE_SYNTAX (FPE-E019) FLW-CODE-16 at 3:28 [code 1:22]: expected an expression before ';' (unclosed '(' opened at 3:25); node "a" is kept as an error node (FLW-CODE-15)
```

### CI05 Unbound input
````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{``` $ret x; ```}} ->> @b{{``` $ret total + bonus; ```}} ->> $ret;
}
````
```text
error[E1-927000006] FlowchartError::ERR_FPE_CODE_UNBOUND_INPUT (FPE-E020) FLW-CODE-39 at 2:45: input "bonus" of node "b" is unbound (candidates considered: B1 none, B2 none, B3 exhausted by "total", object scope none)
```
A node with the single free name `total` would be valid: B3 binds it to the result of `a`.

### CI06 Ambiguous binding (two producers export the same name)
````text
$pl: "bad" <- $flowchart(u32 n) -> u32 {
    @go{{``` $ret n; ```}} ++>> (
        @l{{``` $var: u32 r <- m + 1; $export: { r }; ```}},
        @r{{``` $var: u32 r <- m + 2; $export: { r }; ```}}
    ) >>++ @use{{``` $ret r; ```}} ->> $ret;
}
````
```text
error[E1-927000007] FlowchartError::ERR_FPE_CODE_AMBIGUOUS_BINDING (FPE-E021) FLW-CODE-35 at 5:21: input "r" of node "use" can be bound by branch tails "l" and "r" (B2, merge delivery); add `bind r = l.r` on the edge into "use"
```

### CI07 Kind conflict (a pipeline mixed with statements)
`````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{````
        $var: int y <- x;
        $pl: "inner" <- $flowchart(int z) -> int { @i{{``` $ret z; ```}} ->> $ret; }
    ````}} ->> $ret;
}
`````
```text
error[E1-927000008] FlowchartError::ERR_FPE_CODE_KIND_CONFLICT (FPE-E022) FLW-CODE-17 at 4:9: node "a" mixes a pipeline item with a statement; a subpipeline node holds exactly one pipeline and nothing else (split the node)
```

### CI08 Override that the content does not admit
````text
$pl: "bad" <- $flowchart(int x) -> int {
    $node: a @code(kind: state) {{``` $fn: "f"(int v) -> int { $ret v; } ```}}
    @a ->> $ret;
}
````
```text
error[E1-927000008] FlowchartError::ERR_FPE_CODE_KIND_CONFLICT (FPE-E022) FLW-CODE-19 at 2:20: @code(kind: state) requires only named container constructions; the block contains the function "f"
```

### CI09 Duplicate definition across two nodes
````text
$pl: "bad" <- $flowchart(int x) -> int {
    $node: d1 {{``` $struct: Pt { int x; } ```}}
    $node: d2 {{``` $struct: Pt { int y; } ```}}
    @a{{``` $ret x; ```}} ->> $ret;
}
````
```text
error[E1-927000012] FlowchartError::ERR_FPE_CODE_DEF_CONFLICT (FPE-E026) FLW-CODE-20 at 3:24: definition "Pt" of node "d2" collides with the definition of node "d1" (2:24) in one object scope
```

### CI10 Executable edge incident to a DEFINITION node
````text
$pl: "bad" <- $flowchart(int x) -> int {
    $node: d {{``` $enum: E { A, B } ```}}
    @a{{``` $ret x; ```}} ->> @d ->> $ret;
}
````
```text
error[E1-927000012] FlowchartError::ERR_FPE_CODE_DEF_CONFLICT (FPE-E026) FLW-CODE-20 at 3:30: node "d" is a definition node (no stage, no ports) and cannot be the target of the executable edge "->>"; use "-::-" for a layout-only association
```

### CI11 Engine dunder inside a block
````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{``` $ret __pipeline__.depth(); ```}} ->> $ret;
}
````
```text
error[E0808] E_DUNDER_REFERENCED FLW-CODE-46 at 2:20 [code 1:7]: engine dunder `__pipeline__` is not usable in user code (reported by the language lexer with the embedded mapping)
```

### CI12 Blocking synchronisation in a block
````text
$pl: "bad" <- $flowchart(str s) -> str {
    @a{{```
        $var: str m <- inbox.recv_blocking();
        $ret m;
    ```}} ->> $ret;
}
````
```text
error[E1-927000009] FlowchartError::ERR_FPE_CODE_FORBIDDEN_CONSTRUCT (FPE-E023) FLW-CODE-47 at 3:24 [code 1:21]: `recv_blocking` is a blocking SYNC-GATE-class call; only the engine-owned gates exist, use `$await inbox.recv()`
```

### CI13 Port type mismatch
````text
$pl: "bad" <- $flowchart(str s) -> u32 {
    @a{{``` $ret s.len(); ```}} ->> @b{{```
        $pass { str t; }
        $ret t.len();
    ```}} ->> $ret;
}
````
```text
error[E9275] FlowchartError::ERR_FPE_PORT_MISMATCH (FPE-E006) FLW-CODE-37 at 2:30: input "t: str" of node "b" is bound (B3) to the result of "a" of type usize; usize is not a subtype of str
```

### CI14 Call arity mismatch
````text
$pl: "bad" <- $flowchart(u64 a) -> u64 {
    $node: f {{``` $fn: "f"(u64 x, u64 y) -> u64 { $ret x + y; } ```}}
    @use{{``` $ret f(a); ```}} ->> $ret;
}
````
```text
error[E1-927000011] FlowchartError::ERR_FPE_CODE_CALL_ARITY (FPE-E025) FLW-CODE-32 at 3:19 [code 1:7]: call of "f" passes 1 argument but the entry requires 2 (parameter "y" has no default)
```

### CI15 Two stages access one mutable STATE container
````text
$pl: "bad" <- $flowchart(u32 item) -> u32 {
    $node: backlog {{``` $var: $queue[u32] q <- $queue:new(capacity <- 64); ```}}
    @push{{``` q.push(item); ```}} ->> @drain{{``` $ret q.pop().unwrap(); ```}} @stage("DRAIN") ->> $ret;
}
````
```text
error[E9274] FlowchartError::ERR_FPE_FORK_BORROW_CONFLICT (FPE-E005) FLW-CODE-42 at 4:60: state container "q" is written by node "push" (stage "push") and accessed by node "drain" (stage "DRAIN"); different stages run different items at once; fuse them or make "q" a $chan
```

### CI16 `$ppl`: mutation of a non-parametric container in embedded code
````text
$ppl: "bad" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    $node: log {{``` $var: $list[u32] hits <- []; ```}}
    @a{{``` hits.push(1); $ret relu(x); ```}} ->> $ret;
}
````
```text
error[E6002] DlError::ERR_PPL_NON_STATIC_CONTAINER (FPE-E008) FLW-CODE-49 at 3:10 [code 1:1]: `hits.push(1)` mutates the non-parametric container "hits" (promoted to $static in a $ppl); mark it $static or move the mutable training state into $param/$pbuf/$preg
```

### CI17 `$ppl`: gradient cut inside a block
````text
$ppl: "bad" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    $node: w {{``` $var: Linear fc <- Linear(8, 8, true); ```}}
    @a{{``` $ret fc(x).detach(); ```}} ->> $ret;
}
````
```text
error[E6003] DlError::ERR_PPL_GRADIENT_PATH_CUT (FPE-E009) FLW-CODE-50 at 3:23 [code 1:12]: `.detach()` cuts the gradient path from parameter "fc.w" to the loss at node "a"; declare the cut with a stop-grad marker node
```

### CI18 `$ppl`: gradient requested on a non-parametric container
````text
$ppl: "bad" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    $node: cache {{``` $var: $list[f32] c <- [0.0f32; 4]; ```}}
    @a{{``` c.backward(); $ret x; ```}} ->> $ret;
}
````
```text
error[E6001] DlError::ERR_NON_PARAMETRIC_GRAD_CONTAINER FLW-CODE-50 at 3:10 [code 1:1]: `.backward()` requested on the non-parametric container "c"; only the nine parametric containers carry gradients
```

### CI19 `$ppl`: data-dependent loop
````text
$ppl: "bad" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    @a{{```
        $var: TorchTensor[float32] h <- x;
        while (h.norm().item() > 1.0f32) { h <- h * 0.5f32; }
        $ret h;
    ```}} ->> $ret;
}
````
```text
error[E6002] DlError::ERR_PPL_NON_STATIC_CONTAINER (FPE-E008) FLW-CODE-51 at 4:16 [code 2:16]: loop bound depends on a tensor value; only a statically unrolled loop with a $static trip count is legal in a $ppl (pending R3-FLW-03: ERR_PPL_DYNAMIC_CONTROL_FLOW)
```

### CI20 `$ppl` subpipeline in a `$pl` object without an embedding region
`````text
$pl: "bad" <- $flowchart(Arr[f32:4] v) -> f32 {
    @a{{````
        $ppl: "m" <- $flowchart(TorchTensor[float32] t) -> TorchTensor[float32] { @r{{``` $ret relu(t); ```}} ->> $ret; }
    ````}} ->> $ret;
}
`````
```text
error[E1-927000003] FlowchartError::ERR_FPE_REGION_MIX (FPE-E017) FLW-CODE-24 at 2:7: node "a" is a $ppl subpipeline in a pl region that is not tagged @region(ppl); a $ppl is legal only inside a ppl region or as an embedded region (FLW-MIX-02(a))
```

### CI21 `$pl` subpipeline inside a `$ppl` (second scheduler)
`````text
$ppl: "bad" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    @a{{````
        $pl: "q" <- $flowchart(TorchTensor[float32] t) -> TorchTensor[float32] { @r{{``` $ret t; ```}} ->> $ret; }
    ````}} ->> $ret;
}
`````
```text
error[E6004] DlError::ERR_PPL_ML_DL_LANE_COLLISION (FPE-E010) FLW-CODE-24 at 2:7: node "a" nests a $pl inside a $ppl region: a second pipeline scheduler (FLW-MIX-03)
```

### CI22 Call cycle across nodes
````text
$pl: "bad" <- $flowchart(u32 n) -> u32 {
    $node: f {{``` $fn: "f"(u32 x) -> u32 { $ret g(x); } ```}}
    $node: g {{``` $fn: "g"(u32 x) -> u32 { $ret f(x); } ```}}
    @a{{``` $ret f(n); ```}} ->> $ret;
}
````
```text
error[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE (FPE-E003) FLW-CODE-54 at 2:35 [code 1:24]: direct calls form the cycle f -> g -> f over nodes {f, g}; the call graph of code nodes must be acyclic
```

### CI23 Export of an undefined name and a duplicate export
````text
$pl: "bad" <- $flowchart(int x) -> int {
    @a{{``` $var: int y <- x; $export: { y, z, y }; ```}} ->> $ret;
}
````
```text
error[E1-927000010] FlowchartError::ERR_FPE_CODE_EXPORT_CONFLICT (FPE-E024) FLW-CODE-28 at 2:41 [code 1:34]: exported name "z" is neither defined in the block nor an input
error[E1-927000010] FlowchartError::ERR_FPE_CODE_EXPORT_CONFLICT (FPE-E024) FLW-CODE-28 at 2:44 [code 1:37]: name "y" is exported twice
```

### CI24 `life: run` on a parametric container
````text
$ppl: "bad" <- $flowchart(TorchTensor[float32] x) -> TorchTensor[float32] {
    $node: w @code(kind: state, life: run) {{``` $var: Linear fc <- Linear(8, 8, true); ```}}
    @a{{``` $ret fc(x); ```}} ->> $ret;
}
````
```text
error[E1-927000013] FlowchartError::ERR_FPE_CODE_STATE_SCOPE (FPE-E027) FLW-CODE-43 at 2:34: life: run is not allowed for parametric containers (module "fc" holds $param); trained state must persist in the object
```

### CI25 Code block over the size limit and an over-long fence
```text
error[E9281] FlowchartError::ERR_FPE_INPUT_TOO_LARGE FLW-CODE-12 at 2:7: block of node "a" has 1048577 bytes, the limit max_code_bytes is 1048576
error[E9281] FlowchartError::ERR_FPE_INPUT_TOO_LARGE FLW-CODE-03 at 9:7: opening fence of 65 backticks exceeds max_fence_len = 64
```
Inputs at `limit - 1` and `limit` bytes are accepted (property P-LIM).

## 10.7 Tests and benchmarks for code nodes and clones

```vetra
$test: "FLW-CODE-04_premature_fence_is_rejected" {
    $var: Result[FlowchartGraph, FlowchartError] r <- load_diagram_for(FlowchartMode::FullPipeline, ci02_source);      # CI02
    assert_exact(r.is_err());
    assert_eq(r.unwrap_err(), FlowchartError::ERR_FPE_CODE_FENCE_UNCLOSED);
}

$test: "FLW-CODE-17_classification_of_every_kind" {
    assert_eq(code_kind_of(cx02_source, "fee"), CodeKind::Callable);
    assert_eq(code_kind_of(cx04_source, "shapes"), CodeKind::Definition);
    assert_eq(code_kind_of(cx06_source, "cfg"), CodeKind::State);
    assert_eq(code_kind_of(cx12_source, "hash"), CodeKind::Subpipeline);
    assert_eq(code_kind_of(cx01_source, "mk"), CodeKind::Statement);
}

$test: "FLW-CODE-29_binding_precedence" {
    $var: BindingTable b <- bind_ports_of(cx14_source);
    assert_eq(b.mode_of("mean", "s"), BindMode::Label);        # B1 beats B2 and B3
    assert_eq(bind_ports_of(cx15_source).mode_of("use", "n"), BindMode::Name);
    assert_eq(bind_ports_of(cx16_source).mode_of("apply", "lo"), BindMode::Position);
}

$test: "FLW-CODE-59_ppl_object_is_called_by_fw" {
    $var: PipelineObject o <- FlowchartGraph::from_native(cx21_source)?.compile()?;
    assert_eq(o.kind(), PipelineKind::Ppl);
    $var: Block net <- o.instantiate({})?;
    assert_eq(net(x_batch).shape(), x_batch.shape());           # object call -> $fw
}

$test: "P-CODE-EQ_lowered_object_equals_interpretation" {
    for ($var: str src in code_corpus()) {
        assert_eq(run_lowered(src, sample_inputs(src)), run_interpreted(src, sample_inputs(src)));
    }
}

$test: "P-CLONE-EQ_results_do_not_depend_on_clone_count" {
    $var: FlowchartGraph g <- synthetic_dag(200_000, 800_000, seed: 7);
    $var: Report one <- FlowchartGraph::validate_parallel(&g, ParallelPolicy{ min_clones: 1, max_clones: 1 }).unwrap();
    for ($var: u32 c in 2..17) {
        $var: Report many <- FlowchartGraph::validate_parallel(&g, ParallelPolicy{ min_clones: c, max_clones: c }).unwrap();
        assert_eq(many.diagnostics, one.diagnostics);             # same list, same order
        assert_eq(many.content_hash, one.content_hash);
    }
}

$test: "P-CLONE-FAULT_killing_a_clone_loses_nothing" {
    $var: Job j <- run_parallel_job(cx17_object(), batch_of(4096), ParallelPolicy{ min_clones: 4, max_clones: 8 });
    j.inject_fault(CloneFault::Kill, at_safepoint: 3);
    assert_eq(j.finish().await?, run_single(cx17_object(), batch_of(4096)));
}

$bench: "code_node_compile_1000_blocks"(iterations: 20, warmup: 3) { black_box(graph_with_code_nodes(1000).compile()); }
$bench: "parse_64mib_source_clones_8"(iterations: 5, warmup: 1) {
    black_box(FlowchartGraph::parse_parallel(source_64mib(), ParallelPolicy{ min_clones: 8, max_clones: 8 }));
}
```

---

# 11. INTEROPERABILITY TABLE

Interchange is a library layer (`FlowchartInterop`, [`std-flowchart-library.md`](../std/core/std-flowchart-library.md) Section 8A.5) that builds or reads `FlowchartGraph` values *without* going through the text lexers of Section 2: the engine's parsers accept only the dialects of Section 2.1 (so the engine's statement that BPMN/DOT have no in-engine import and the library's BPMN/ASL/Argo importers do not contradict each other). The graph a foreign import produces is checked by exactly the rules of Section 4.

- **FLW-INT-01** [norm] Interop never executes foreign code. An import produces nodes whose bodies are empty stubs (port type `Any`) that require `$bind` before lowering (FLW-MER-08); expressions in foreign guards are kept as opaque strings until bound. Diag: `ERR_FCL_BIND_MISSING` (`E9677`) at lowering.
- **FLW-INT-02** [error] A foreign construct with no flowchart equivalent MUST be rejected at import with the construct named, never approximated silently. Diag: `ERR_FCL_INTEROP_UNSUPPORTED` (`E9687`).
- **FLW-INT-03** [norm] Imported graphs start in `DisplayOnly`; promoting them to `FullPipeline` / `ParamPipeline` runs the full validation (an imported cycle without a bound is `ERR_FPE_UNGUARDED_CYCLE` at promotion, not at import). Diag: as cited.
- **FLW-INT-04** [norm] Export is deterministic (FLW-DET-01) and total on the subset the target can express; `export(import(x))` MUST be structurally equal to `x` for the supported subset of every format with import support (round-trip property of the interop corpus). Diag: `ERR_FPE_RENDER_TARGET` (`E9289`) when the target cannot express a native construct.
- **FLW-INT-05** [norm] ML graph formats (TensorFlow `GraphDef`/SavedModel, PyTorch FX `GraphModule`, ONNX) interoperate only with `$ppl`: they are *static dataflow graphs of differentiable ops*, matching FLW-PPL-05..13. Import into `ParamPipeline` is accepted only for static shapes and static control flow: ONNX `If` / FX `torch.cond` with a compile-time constant condition is pruned, ONNX `Loop` / `Scan` / TF `while_loop` with a constant trip count is unrolled into a `$parray` loop (FLW-PPL-13); dynamic shapes, data-dependent control flow and custom ops without a `$std::dl` binding are rejected. Export writes the *forward* graph only (the adjoint is derived). Diag: `ERR_FCL_INTEROP_UNSUPPORTED`; a dynamic shape found after import is `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`, FLW-PPL-09).

| External notation | Import | Export | Mapping to the flowchart model | Not mapped / rejected |
| :--- | :-: | :-: | :--- | :--- |
| **Mermaid** `flowchart` | yes (native dialect, Section 2.8) | yes | shapes <-> `FlowShape`, links <-> `LinkKind` and heads, `subgraph` <-> cluster, `classDef`/`style`/`linkStyle` <-> `StyleTable`, `click` <-> `ClickAction` (never executed) | other diagram types, HTML tags other than `<br/>`/`<b>`/`<i>`, `securityLevel: loose` |
| **Graphviz DOT** | no (FLW-DOT-01) | yes | `rankdir`, `shape` from `FlowShape`, `cluster_<id>`, `style=dashed/invis`, `penwidth=3`, `arrowhead=odot/tee` | everything on import (DOT has no flowchart semantics) |
| **BPMN 2.0 XML** | yes | yes | task -> `process`; exclusive gateway -> `decision` with guard edges and `else` for the default flow; parallel gateway -> `fork` / `join` (`all`); inclusive gateway -> `fork` with guards plus `join any`; error boundary event -> `-!>`; subprocess -> cluster / `subroutine`; user task -> `$gate`; start/end events -> `start`/`end` | timer and compensation boundary events on loops, event-based gateways, message flows between pools, BPMNDI layout (layout is recomputed) |
| **AWS Step Functions (ASL)** | yes | yes | `Task` -> `process`; `Choice` -> `decision` (`else` = `Default`); `Parallel` -> `fork`/`join all`; `Map` (inline) -> `$par_for`; `Retry` -> `$retry`; `Catch` -> `-!>`; `Wait` -> timer `wait-event`; `Succeed`/`Fail` -> `end` / `error` terminal; `Pass` -> `process` identity | `Map` with `ItemReader` or distributed mode, `.waitForTaskToken` beyond `$gate`, JSONata/JSONPath transforms (kept opaque) |
| **Argo Workflows YAML** | limited | yes | DAG template -> graph; `dependencies` -> edges; `withItems` -> `$par_for`; `retryStrategy` -> `$retry`; `steps` groups -> `fork`/`join` | artifact repositories, `suspend` templates with `intermediate` parameters, `resource` templates |
| **Airflow DAG** | no (export only) | yes | operators -> `process`; `a >> [b, c] >> d` <-> `@a ++>> (@b, @c) >>++ @d`; `BranchPythonOperator` <-> `decision` | dynamic task mapping, sensors with reschedule mode, trigger rules other than `all_success`/`one_success`/`all_done` |
| **Prefect / Dagster** | no (export only) | yes | flow/job -> graph, task/op -> `process`, mapped tasks -> `$par_for`, `wait_for` / `deps` -> edges, retries -> `$retry` | dynamic graphs (runtime-generated tasks), assets/materialisation semantics, sensors/schedules |
| **LangGraph / Temporal / Camunda** | no | partial (via BPMN/ASL) | state graph nodes -> `process`, conditional edges -> guard edges, `interrupt` -> `$gate`, sagas -> `$saga` | arbitrary Python control flow |
| **TensorFlow graph / SavedModel** | yes, `$ppl` only | yes (forward) | op -> `process` (stub bound to `$std::dl` functional), `Const` -> `$static`, `Variable` -> `$param`/`$pbuf`, `tf.cond` with constant predicate -> pruned decision, `while_loop` with constant trips -> `$parray` unroll | dynamic shapes, `TensorArray` with dynamic size, string ops, custom ops |
| **PyTorch FX `GraphModule`** | yes, `$ppl` only | yes (forward) | `call_module` -> `process`, `get_attr` -> `$param`/`$pbuf`/`$static`, `call_function` -> `process`, `torch.cond` with constant predicate -> pruned decision, residual `add` -> join with combine | data-dependent control flow (`torch.cond` on tensor values without a select form), `torch.nonzero`/mask-indexing (dynamic shape), in-place ops on non-parametric tensors |
| **ONNX** | yes, `$ppl` only | yes (forward) | node -> `process`, initializer -> `$param` (trainable) or `$static` (constant), `If` with constant `cond` -> pruned, `Loop`/`Scan` with constant trip -> unroll | dynamic axes, sequence/optional types, `NonZero`, `Loop` with dynamic trip, `Compress` |

---

# 12. OPEN QUESTIONS (`PENDING R3-FLW-nn`)

Each item is logged in `/root/projects/Vetra/.dmp/.oth/round3/pending-decisions.md`. Until the owner decides, the rule book's *proposed* form is what the engine implements and what the documents cite.

> **PENDING CONVENTION (R3-FLW-01)**: annotation vocabulary for binding nodes to `$pl` / `$ppl` / `$tc` (`@stage`, `@ppl_stage`, `@tc`, `@checkpoint`, `@stop_grad`, `@event`, `@region`), the reserved Mermaid class prefix `vt_`, the node attribute `$max_iters` / `$tier` / `$deadline` header form and the generated `$tc: "<name>" ($p0 <- [...]; ...)` lane-map line. The conventions define the `@name(args)` attribute spelling and `$tc:"name"`, but none of these names or the lane map. Proposal: as written in Section 2.7 and FLW-PL-22.

> **RESOLVED (R3-FLW-02)**: the four `FlowchartError` variants `ERR_FPE_BAD_ANNOTATION`, `ERR_FPE_DECISION_NOT_EXHAUSTIVE`, `ERR_FPE_FORK_JOIN_MISMATCH` and `ERR_FPE_REGION_MIX` exist since the overflow-band rule R3-REG-04 gave the full band `E9270..E9289` the mirror `E1-927000000..E1-927099999` (declared `E1-927000000..E1-927000039`): `E1-927000000..E1-927000003`. The fallback carriers are removed from every rule and from the diagnostics table.

> **PENDING CONVENTION (R3-FLW-03)**: a `DlError` member `ERR_PPL_DYNAMIC_CONTROL_FLOW` (next free slot after `E6029`, inside `E6001..E6099`) for data-dependent shapes or control flow in a `ppl` region that is neither a static prune nor a static predication (FLW-PPL-09, FLW-PPL-11). Until then the fallback is `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`).

> **RESOLVED (R3-FLW-04)**: `ERR_FCL_CHECKPOINT_MISMATCH` is `E1-967000000`, the first variant of the overflow band of `FlowchartLibError` (`E1-967000000..E1-967000039`, mirror of `E9670`).

> **PENDING CONVENTION (R3-FLW-05)**: the native operators `-::-` (undirected structural edge) and `<=>>` (thick bidirectional edge) appear in the library's collision table but not in the engine's token list; this rule book defines them (Section 2.4). Confirm the semantics (layout-only association, and a bounded thick cycle pair) or drop them from the library table.

> **PENDING CONVENTION (R3-FLW-06)**: two spellings of the `$pl` header exist in the conventions: the canonical `($name <- ...; $threading <- ...; $pipelining <- ...; $issue_width <- ...)` with `$stage: "N" <- $routine:"f"() |> $latch[...]`, and the compact `$pl: Name ($mode: ..., $topology: ..., $tc: ...)` with `$stage: Name ($routine: ...) -> T;` (engine Section 9, `strings-and-encoding.md` Section 6). This rule book accepts both and emits the canonical one. Confirm whether the compact form should be retired from the conventions.

> **PENDING CONVENTION (R3-FLW-07)**: whether `checkpoint` and `stop-grad` nodes should be keywords (`$checkpoint:`, `$stop_grad:`) instead of the body-less marker annotations of FLW-ANN-06. The annotation spelling was chosen to avoid adding keywords to the conventions.

> **PENDING CONVENTION (R3-FLW-08)**: DOT, PlantUML, D2 and draw.io are export-only (FLW-DOT-01, Section 11); confirm that no importer is wanted (DOT has no flowchart semantics), or specify a restricted DOT-subset importer.

> **PENDING CONVENTION (R3-FLW-09)**: the default `max_label_bytes` is `64 KiB` in the engine and was `4096` in the library; this rule book fixes `64 KiB` for both (FLW-LIM-02) and the library is corrected. Confirm, or choose a smaller shared default for untrusted-input services (Mermaid's own limit is `50_000` characters per diagram).

> **PENDING CONVENTION (R3-FLW-10)**: surface forms of code nodes: `id{{``` ... ```}}` (Mermaid-subset extension, not accepted by standard Mermaid), `@id{{...}}` and `$node: id {{...}}` (native), label before `{{`, `Hexagon` as the default shape, the new `NodeKind` `code` (14th), `ParserTokenKind` `CODE_BLOCK` (FLW-CODE-01, 14). Proposal: as written.

> **PENDING CONVENTION (R3-FLW-11)**: the annotation `@code(kind:, entry:, life:, join:, region:)` and the Mermaid classes `vt_code_<kind>` (the owner's "explicit `kind:` annotation if the vocabulary allows"); the vocabulary of Section 2.7 is itself R3-FLW-01. Proposal: Section 2.7 row.

> **PENDING CONVENTION (R3-FLW-12)**: the `bind` edge label (`bind dst = src, ...`, sources `name`, `node.name`, `[i]`, `*`) and the precedence of the three binding modes B1 label > B2 name > B3 position (FLW-CODE-29..31). This makes one kind of edge text executable, an exception to "labels are display text" (FLW-IDN-04). Proposal: as written.

> **PENDING CONVENTION (R3-FLW-13)**: `$export: { names };` and an optional first-item `$pass { ... }` header *inside a code block* as the export and typed-input/default statements (FLW-CODE-26, 28); both exist in the conventions only at module / container scope, and the `$export` spelling itself is R2-A4-14. Proposal: as written.

> **PENDING CONVENTION (R3-FLW-14)**: the shape of the generated object: one `$cls` plus the `$pl` / `$ppl` header, bound by the new header item `$object: "<Class>"`; instantiation arguments are the container `$pass` bindings without default; a `$ppl` object has `$fw`, a `$pl` object keeps the existing run API (`|>`, `||>`, `start`, `exec`) and has NO direct call `obj(x)` (FLW-CODE-57..59). Question for the owner: should `$pl` objects accept `obj(x)` too?

> **PENDING CONVENTION (R3-FLW-15)**: the classification algorithm and tie-breaks of FLW-CODE-17 / 18 (unnamed container literal = `statement`, `$stmac` = `state`, a lone `$lambda` = `callable`, service callables, definitions hoisted from any block).

> **PENDING CONVENTION (R3-FLW-16)**: automatic selection of `$ppl` when any code node is gradient-bearing (FLW-CODE-56(4)); the alternative is to require an explicit container keyword.

> **PENDING CONVENTION (R3-FLW-17)**: `state` lifetime default `object` with `life: run` override, the single-stage rule for writable shared state and the rejection of `life: run` on parametric containers (FLW-CODE-42, 43).

> **PENDING CONVENTION (R3-FLW-18)**: on a code node with `-!>` edges the normal edge carries the unwrapped `T` and the fault edge `E` under the port name `err` (FLW-CODE-44).

> **PENDING CONVENTION (R3-FLW-19)**: default code-node limits `max_code_bytes = 1 MiB`, `max_fence_len = 64`, `max_code_nodes = 100_000`, `max_code_ports = 64` (FLW-CODE-12); the placement of new FPE ordinal names `FPE-E014..FPE-E030`.

> **PENDING CONVENTION (R3-FLW-20)**: self-cloning policy numbers and classes: `clone_theta = 8`, `work_unit_items = 256`, `parallel_min_bytes = 1 MiB`, `parallel_min_nodes = 10^4`, `clone_mem_bytes = 64 MiB`, `tenant_max_clones = 16`, `max_clones = min(workers, 64)`, `clone_hard_cap = 256`, `clone_idle_ms = 2000`, `clone_heartbeat_ms = 250`, `unit_retry_max = 2`; the `parallel_class` analysis; `$ppl` data-parallel only over a fixed logical micro-batch count with the `deterministic` kernel flag (FLW-CLONE-10, 12, 17, 20, 23).

> **PENDING CONVENTION (R3-FLW-21)**: the overflow bands are declared 40 codes wide (`E1-927000000..E1-927000039`, `E1-967000000..E1-967000039`) although the mirror owns 100 000; widen when needed; the underlying type of both enums changes from `uint16` to `u64` (registry rule R3-REG-04).

Further questions that do not need a registry decision are answered in the text: the join policy words versus `JoinMode` (FLW-SYN-06), the join result order (FLW-VAL-25), `first_ok` (`WaitFirstN(1)` over `Ok` branches), the layout fallback trigger (FLW-LAY-03), and the engine/library naming differences (`ExecutablePipeline` is `FullPipeline`, the engine IR `forward` edge kind is `standard`).

---

# 13. EMBEDDED CODE BLOCKS (CODE NODES: ``{{``` ... ```}}``)

A *code node* is a flowchart node whose body is a fenced segment of Vetra code. The delimiter is the two characters `{{`, a CommonMark-style backtick fence, the code, a closing fence of at least the same length, and `}}`. The segment may be any Vetra code the owner listed: statements, one expression, a function (`$fn`, `$lambda`), a `$struct`, a `$cls`, an `$impl` (and `$trait` / `$enum`), another pipeline (`$pl` / `$ppl` literal or a nested flowchart), or a container (graph, queue, tree, list, array, dict, and so on). The embedded segment is integrated into the graph by *ports*: the blocks before and after a code node pass, call and return values through it, and the whole flowchart converts automatically into **one** `$pl` or `$ppl` container object (Section 13.5). Every sub-decision that the owner did not state is marked `PENDING CONVENTION (R3-FLW-10 .. R3-FLW-19)` and is listed in Section 12.

- **NOTE (what is reused)**: the `$fn` / `$struct` / `$cls` / `$impl` / `$cslf` / `&$cslf` / `$lambda` rules of [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) (no explicit receiver; the instance is `$cslf`), the `$pass { ... }` block of Section 2.3 (typed, defaulted inputs), `$export` of [`imports-and-exports.md`](../conventions/imports-and-exports.md), the `$fw` special method and the `$eval` switch of [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) Sections 3.2 and 3.3, the `$stmac` rules of [`state-machines.md`](../conventions/state-machines.md), and the move / borrow rules of FLW-VAL-19 and FLW-VAL-25. No new keyword is introduced; the new spellings (`@code(...)`, the `bind` edge label, `$object`) are the PENDING items.
- **NOTE (diagnostic carriers)**: the new variants live in the owner-approved *overflow band* of `FlowchartError` (`E1-927000000..E1-927000039`, mirror of `E9270`, registry Section 8.5.6 rule R3-REG-04) and `FlowchartLibError` (`E1-967000000..E1-967000039`, mirror of `E9670`). The same overflow band also resolves the former PENDING items R3-FLW-02 and R3-FLW-04 (Section 9, Section 12).

## 13.1 Surface syntax, fences and lexing

```ebnf
(* ---- code node forms (extend NodeRef, NodeDecl, MNode of Sections 2.3 and 2.8) ---- *)
CodeNodeRef    ::= "@" IDENT ( "(" STRING ")" )? CodeBody Annotation* ;                  (* native chain term; label = lone string *)
CodeNodeDecl   ::= "$node" ":" Id ( "(" STRING ")" )? Annotation* NodeAttrs? CodeBody ;  (* native declaration *)
MCodeNode      ::= MId ( "[" STRING "]" | "(" STRING ")" )? CodeBody ( ":::" MId )* ;     (* Mermaid-subset extension, Section 13.1 FLW-CODE-01 *)

(* ---- the body: lexical, scanned by the structural index, never by the Vetra lexer ---- *)
CodeBody       ::= "{{" ( SP | NL )* OpenFence InfoLine? CodeText CloseFence SP* "}}" ;
OpenFence      ::= BT BT BT BT* ;                     (* maximal run of n >= 3 backticks; n is the fence length *)
InfoLine       ::= SP* "vetra" SP* NL ;               (* optional language word on the opening line, only "vetra" *)
CodeText       ::= ( ANY - ( BT{n} | longer run ) )* ;(* plain text; runs shorter than n are text; "{{" and "}}" are text *)
CloseFence     ::= BT{m} ;                            (* first run of m >= n backticks that is followed by SP* "}}" *)
BT             ::= "`" ;
```

- **FLW-CODE-01** [norm] *Node forms.* A code node is written `id{{``` code ```}}` in the Mermaid-subset text and in the native text as `@id{{``` code ```}}` (chain term), `$node: id {{``` code ```}}` (declaration) or `$node: id ("Label") @code(kind: callable) {{``` code ```}}` (with label and annotations). The Mermaid-subset form is an *extension* of the subset of Section 2.8: standard Mermaid renderers do not accept it, so `to_mermaid` prints the display form (FLW-CODE-75) unless `allow_extensions` is set. The node's `FlowShape` is `Hexagon` (the `{{ }}` of Mermaid) and its `NodeKind` is `code` (FLW-CODE-17); an explicit `@shape(...)` wins for rendering only. `> **PENDING CONVENTION (R3-FLW-10)**`: the surface forms, the Mermaid-subset extension and the `Hexagon` default shape. Diag: `ERR_FPE_CODE_SYNTAX` for a malformed form.
- **FLW-CODE-02** [norm] *Disambiguation with the hexagon.* After `{{` the lexer skips spaces, tabs and line breaks and looks at the next three bytes (the existing `k <= 3` lookahead of FLW-LEX-09): three or more backticks open a code node, anything else is the ordinary hexagon / loop-header text `id{{text}}` of Section 2.5. A hexagon text that must start with backticks is written as a quoted string `id{{"`x"}}`. The decision is made on the structural index, never by trial parsing. Diag: none.
- **FLW-CODE-03** [norm] *Opening fence.* The opening fence is the maximal run of backticks directly after `{{` (and optional white space); its length `n` MUST be `>= 3` and `<= max_fence_len` (64). The remainder of the opening line decides the form: empty or a lone `vetra` word (the info string) means *block form* (the code starts on the next line); anything else means *inline form* (the code starts right after the run). Diag: `ERR_FPE_CODE_SYNTAX` (run shorter than 3), `ERR_FPE_INPUT_TOO_LARGE` (run longer than `max_fence_len`).
- **FLW-CODE-04** [error] *Closing fence and matching.* The block ends at the first backtick run of length `m >= n` that is followed, after optional spaces, by `}}`. A run of length `>= n` that is NOT followed by `}}` is a *premature fence*: it is never silently taken as text (the hint says "use a longer fence": CommonMark would close the fence there, so the author must lengthen it). A run shorter than `n` is plain text. End of input before the closing delimiter is an error. Matching is purely textual (it ignores Vetra strings and comments), so it is a single linear scan on the SIMD backtick bitmask. Diag: `ERR_FPE_CODE_FENCE_UNCLOSED` (`FPE-E018`).
- **FLW-CODE-05** [norm] *Escaping.* There is no escape character inside a block. A body that itself contains a run of `k` backticks that would close or break the fence is written inside a fence of length `n > k` (``` ```` ``` encloses triple backticks), exactly as in CommonMark. The text `{{` and `}}` inside the code are plain text (they close nothing, because only a `}}` that follows a closing run counts); a Vetra string such as `"}}"` is therefore legal as long as it is not directly preceded by a backtick run of length `>= n`. Diag: `ERR_FPE_CODE_FENCE_UNCLOSED`.
- **FLW-CODE-06** [error] *Info string.* The info string is optional and defaults to `vetra`; any other language word (`python`, `rust`, `c`, ...) is rejected: foreign code is never embedded (the repository convention that other languages appear only in comparison tables). Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE`.
- **FLW-CODE-07** [norm] *Newlines and white space.* Inside the block the line structure is preserved byte for byte (CRLF is normalised to LF in the line index only): the end-of-line segment rule of the language (a line end with balanced `( ) [ ] { }` ends a statement, `;` is optional) applies to the embedded code unchanged, so newlines ARE significant inside a block. For the *printed* generated code and for `source()` a common leading indentation of all non-blank lines is removed (exact byte prefix, tabs and spaces are not mixed); this *dedent* never changes semantics or spans. Outside the block, white space is insignificant (native) or follows FLW-LEX-04 (Mermaid-subset: the block, however many lines it spans, is one token, so the statement ends after the closing `}}`). Diag: none.
- **FLW-CODE-08** [norm] *Line and column mapping.* The code of a block has its own coordinates `(code_line, code_col)`, 1-based, with `code_line = 1` on the first line of the code (the line after the opening fence in block form, the opening line in inline form). Every diagnostic raised by the embedded parser, type checker, borrow checker or by generated-code verification carries the flowchart-file position `{line, col, len}` of the offending token AND the optional field `embedded: {node, code_line, code_col}`; stack traces and breakpoints use the file position. The mapping is a per-line offset table built once from the structural index (`O(lines)`), so incremental reparse (FLW-CODE-72) never re-scans untouched blocks. Diag: as the underlying diagnostic.
- **FLW-CODE-09** [norm] *Comments.* Fence scanning (FLW-CODE-04) precedes all other lexing, so a `#` or `/? ... ?/` comment inside the block cannot hide a closing fence. Inside the block the comment forms are the Vetra ones (`#`, `/? ... ?/`); the flowchart comments `#` (native), `%%` (Mermaid) and `/? ?/` apply only outside blocks, and a `%%` inside a block is plain code text. Comments inside a block are preserved in `source()`. Diag: `E0812` (unterminated `/?`), reported by the language lexer with the embedded mapping.
- **FLW-CODE-10** [error] *Labels.* The label of a code node, if any, comes before `{{`: a lone string in `( )` (native) or in `[ ]` / `( )` (Mermaid-subset). A label never contains code and never influences execution (FLW-IDN-04); a node without a label displays its id. A label after the block, or a second `{{ }}` on the same node, is rejected. Diag: `ERR_FPE_CODE_SYNTAX`.
- **FLW-CODE-11** [norm] *Where a code node may appear.* Everywhere a node may: as a chain term, in a `NodeGroup` / `Branch` / `RangeGroup`, as a fork branch, as a decision arm target, as a loop body member, as a `$variant` member, inside `$subgraph` / `$try` clusters, and in `MermaidStrict` `&` groups. It MUST NOT carry a body in addition (`{ ... }` island) and MUST NOT carry `@checkpoint` or `@stop_grad` (FLW-ANN-06 marker rule). A `{{ }}` hexagon without a fence and a code node can never be redeclared into each other (identity merge FLW-IDN-03 requires an equal body hash). Diag: `ERR_FPE_CODE_KIND_CONFLICT` (island body or marker annotation together with a code body), `ERR_FPE_DUP_NODE_ID`.
- **FLW-CODE-12** [error] *Sizes.* Limits of Section 4.9 (rows added): `max_code_bytes = 1_048_576` per block, `max_fence_len = 64`, `max_code_nodes = 100_000` per graph, `max_code_ports = 64` in-ports and 64 out-ports per node; embedded nesting (a nested pipeline literal or flowchart inside a block inside a nested one) counts against `max_island_depth = 32`. Violations are detected on the structural index before any block is parsed. `> **PENDING CONVENTION (R3-FLW-19)**`: the default values. Diag: `ERR_FPE_INPUT_TOO_LARGE` (bytes, nodes, ports, fence), `ERR_FPE_NESTING_TOO_DEEP` (depth).
- **FLW-CODE-13** [error] *Encoding.* A block is UTF-8; a NUL byte or an invalid sequence is rejected with its byte offset (FLW-LEX-03 applies per block); a BOM inside a block is text. Diag: `ERR_FPE_INVALID_UTF8`.
- **FLW-CODE-14** [norm] *Bit-identical indexing.* The structural index marks a block as one opaque token (`CODE_BLOCK`, new `ParserTokenKind`) with start, end, fence length, form, and the line-offset table; scalar and SIMD paths MUST produce identical tokens (FLW-LEX-10). The Vetra lexer runs on the block text later, lazily, in `COMPUTE` slices of at most 4096 tokens. Diag: none.
- **FLW-CODE-15** [norm] *Error nodes.* A block that cannot be parsed (embedded syntax error, unclosed fence) is kept as an *error node* (kind `error`, `broken: true`, span and text preserved, FLW-REC-03); the parser resynchronises after the block's closing `}}` when the fence closed, otherwise at the end of the input line that contains the unmatched opening fence's `{{`, so a missing closing fence cannot swallow the rest of the file silently: the engine scans for the next line that starts with `$node:`, `@`, `$subgraph:` or a Mermaid id and reports `ERR_FPE_CODE_FENCE_UNCLOSED` once. Diag: `ERR_FPE_CODE_SYNTAX` (embedded parse error, with the `embedded` mapping), `ERR_FPE_CODE_FENCE_UNCLOSED`.

## 13.2 Classification: the five kinds of code node

The embedded text is parsed as a *segment* (`parse_segment`): a sequence of items, each item being a **definition** (`$struct`, `$cls`, `$impl`, `$trait`, `$enum`, and the `$struct: $state_*` of a `$stmac`), a **function** (`$fn`, `$async $fn`, a bound or bare `$lambda`), a **pipeline** (a `$pl` / `$pipeline` / `$ppl` / `$parampipeline` literal or declaration, or a nested `$flowchart` / `$flow_simple` text), a **container construction** (a declaration with a name whose type is one of the container kinds `$arr $list $tuple $dict $set $ll $queue $tree $ht $buf $reg $chan`, a `$graph[...]`, a `$stmac`, or one of the nine parametric containers `$param $pbuf $preg $plist $pdict $pshard $pslice $parray`), or any other **statement / expression**.

| `code_kind` | Content | Runtime stage | Visible to | Ports |
| :--- | :--- | :-: | :--- | :--- |
| `statement` | statements and/or one expression (the last expression is the value) | yes | its successors through ports | in: free names; out: `$ret` / last value / exports |
| `callable` | exactly one entry function (`$fn`, `$async $fn`, `$lambda`), with optional private helpers and definitions | yes if on a control path (flow call), otherwise a *service* method | flow successors; every code node by direct call | in: the entry's parameters; out: its return value |
| `definition` | only `$struct`, `$cls`, `$impl`, `$trait`, `$enum` | no (hoisted) | every node of the generated object that names the symbol | none |
| `state` | one or more named container constructions | no stage (initialised in `$init` or at run start) | consumers through ports (references or moves) | out: one port per declared container name |
| `subpipeline` | exactly one pipeline literal, declaration or nested flowchart | yes (a nested stage group or a `subroutine` stage) | its successors | in: the nested pipeline's parameters; out: its result |

- **FLW-CODE-16** [error] *Segment parse.* The block is parsed by the Vetra statement parser of the compilation engine in `Segment` mode: top-level statements, expressions and definitions are all legal, `$ret` at top level returns from the *node* (not from the container), and the segment never opens a module scope. The segment is parsed exactly once per `(block hash)`; the AST and the item list are cached with the node. Diag: `ERR_FPE_CODE_SYNTAX`.
- **FLW-CODE-17** [norm] *Classification algorithm (exact).* `CLASSIFY(block)`: (1) read `@code(kind: K)` if present (FLW-CODE-19); (2) split the items into `D` (definitions), `F` (functions), `P` (pipelines), `C` (named container constructions) and `S` (the rest); (3) hoist `D` out of the block: they belong to the object definition scope whatever the kind (FLW-CODE-20); let `R = F + P + C + S` be the remainder; (4) if `R` is empty the kind is `definition`; (5) else if `P` is non-empty: the kind is `subpipeline` iff `P` has exactly one item and `F`, `C`, `S` are empty, otherwise the node is rejected; (6) else if `R` is exactly one function (`|F| = 1`, `C`, `S` empty) the kind is `callable`; (7) else if `C` is non-empty and `F`, `S` are empty the kind is `state`; (8) otherwise the kind is `statement`. With an explicit override `K`, steps (4)-(8) only *verify* that the content is admissible for `K` (the admissibility column of the table above). The result is stored as `code_kind` in the IR, with the full item list and the `defs` list. `> **PENDING CONVENTION (R3-FLW-15)**`: the algorithm as a whole (the owner named the five kinds, not the decision procedure). Diag: `ERR_FPE_CODE_KIND_CONFLICT`.
- **FLW-CODE-18** [norm] *Tie-breaking (normative, in this order).* (a) A block with definitions plus anything else is classified on the remainder; definitions never make a node `statement`. (b) A lone anonymous container *literal* (`[1, 2, 3]`, `{"a": 1}`, `[0u8; 64]` without a name) is a `statement` whose value is that container; only a *named* construction (`$var: $queue[Job] q <- ...;`) is `state`. (c) A lone `$lambda` (bound to a name or bare) is `callable`; a bare lambda's entry name is the node id. (d) A function plus any other statement or container makes the node `statement` and the function a block-local helper. (e) A `$stmac` declaration is `state` (the machine is an instance, its `$struct: $state_*` states are hoisted definitions). (f) A `subpipeline` never mixes with `statement` code: the author splits the node. (g) Several functions without a designated entry are rejected (FLW-CODE-21). Diag: `ERR_FPE_CODE_KIND_CONFLICT`.
- **FLW-CODE-19** [error] *Explicit `kind:` override.* The annotation `@code(kind: statement | callable | definition | state | subpipeline)` (new row of the table of Section 2.7; Mermaid class `vt_code_<kind>`) fixes the kind; the content MUST then be admissible, otherwise the node is rejected rather than reclassified (no silent repair). The same annotation carries the optional arguments `entry: "name"` (FLW-CODE-21), `life: object | run` (FLW-CODE-43), `join: merge | tuple | dict` (FLW-CODE-35) and `region: pl | ppl` (FLW-CODE-56). It is legal only on a code node. `> **PENDING CONVENTION (R3-FLW-11)**`: the annotation name, its arguments and the Mermaid class prefix. Diag: `ERR_FPE_CODE_KIND_CONFLICT` (inadmissible content), `ERR_FPE_BAD_ANNOTATION` (unknown argument, wrong type, `@code` on a non-code node).
- **FLW-CODE-20** [norm] *DEFINITION nodes.* Definitions (from a `definition` node or hoisted from any block) are placed into the object's *definition scope* in the canonical node order; no stage, no `$stmac` state and no control position exists for them. A symbol is visible to every node of the generated object that names it (visibility is by use, not by edge; the engine records an implicit dependency `used_by` per symbol, drawn as a layout-only `display` edge). Two definitions of the same name in one object, a definition cycle (a `$struct` containing itself by value), or an executable edge (`->>`, `=>>`, `-.->>`, `-!>`, `<<-`) incident to a `definition` node is rejected; layout-only edges (`-::-`, `~..~`) are allowed. Diag: `ERR_FPE_CODE_DEF_CONFLICT` (`FPE-E026`).
- **FLW-CODE-21** [error] *CALLABLE nodes.* The *entry* is the unique function of the block, else the function whose name equals the node id, else the one named by `@code(entry: "name")`; remaining functions are *private helpers* of the node. The entry has an ordinary Vetra signature (typed parameters with optional defaults, a return type, `$async` allowed, no explicit receiver); its parameters are the node's in-ports in declaration order and its return type is the node's single out-port `ret`. A callable with at least one executable in-edge or out-edge is a *flow call stage*; a callable with none is a *service callable*: a method of the generated object only, a root of reachability (FLW-CODE-55), callable from any code node (FLW-CODE-32). The entry's name MUST be unique in the object (it becomes a method name). Diag: `ERR_FPE_CODE_KIND_CONFLICT` (no or several candidates), `ERR_FPE_CODE_DEF_CONFLICT` (duplicate entry name).
- **FLW-CODE-22** [norm] *STATE nodes.* A `state` node declares containers; each declared name is an out-port (`ownership` `$ref` or `$mut_ref` of the object field, or `$own` for `life: run`, FLW-CODE-41/43), its type the construction's type. The initialiser expressions run exactly once at `$init` (life `object`) or at the start of each run (life `run`), in declaration order, after all definitions are hoisted; an initialiser MAY read the instantiation arguments (`$pass` names) and other STATE names declared earlier in canonical order, but not run-time payloads. A STATE node needs no in-edge; it is connected to its consumers by ordinary edges or by name (FLW-CODE-29). Diag: `ERR_FPE_CODE_STATE_SCOPE`.
- **FLW-CODE-23** [norm] *STATEMENT nodes.* The statements run in written order as the body of one stage method; the result is `$ret expr` if present, else the value of the last expression statement, else `void`; locals die at the node's end. A `statement` node behaves exactly like a `process` node with an island body for fusion, tier and hazard purposes (FLW-PL-04..06, FLW-PL-21). Diag: none.
- **FLW-CODE-24** [error] *SUBPIPELINE nodes.* A nested `$pl` / `$ppl` literal or a nested flowchart becomes a nested *stage group* (a `subroutine` stage, FLW-PL-25, or inlined if its tier fits). Its parameters are the node's in-ports, its result the out-port. A nested `$ppl` is legal only inside a region that is `ppl` or in the `$pl`-embeds-`$ppl` form of FLW-MIX-02(a); a nested `$pl` inside a `ppl` region is the second-scheduler collision of FLW-MIX-03; recursion through nested pipelines is rejected (FLW-PL-25). The nested container is verified and lowered as a *member object* of the outer object (FLW-CODE-65). Diag: `ERR_FPE_REGION_MIX` (`$ppl` outside a compatible region), `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`, `$pl` inside `ppl`), `ERR_FPE_UNGUARDED_CYCLE` (recursion).
- **FLW-CODE-25** [error] *Kind legality per region.* In a `ppl` region: `statement` and `callable` nodes MUST be pure over parametric containers and `$static` values (FLW-CODE-48..51); `state` nodes may declare parametric containers (the nine) and promote every other container to `$static` (FLW-PPL-02); `definition` nodes may define `$cls` modules with `$fw` and `$param` fields; `subpipeline` follows FLW-CODE-24. In a `pl` region every kind is legal, a `state` node holding a parametric container is not (the node moves to a `ppl` region, FLW-CODE-56). Diag: `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`), `ERR_FPE_REGION_MIX`.

## 13.3 Ports, binding, call and return

A code node is connected to its neighbours by *ports*. An **in-port** is a free name of the block; an **out-port** is a named value the block offers. Ports carry `FlowPort {name, type_name, ownership, is_required}` (FLW-KND-04) plus the new IR field `default` (FLW-CODE-38). Edges keep their meaning (control and data, Section 3.3): the edge `u -> v` moves the values bound by FLW-CODE-29 from `u`'s out-ports to `v`'s in-ports.

```ebnf
(* ---- binding label on an edge into a code node (Section 13.3) ---- *)
BindLabel   ::= "bind" SP+ BindItem ( SP* "," SP* BindItem )* ;
BindItem    ::= IDENT ( SP* "=" SP* Source )? ;     (* dst = src ; a bare name means dst = src = name *)
Source      ::= IDENT ( "." IDENT )?                (* export name, or producer-node-id "." export name *)
              | "[" INT "]"                        (* element of the anonymous payload tuple *)
              | "*" ;                              (* dict of all producers, keyed by producer node id *)
(* ---- block header and export statement (inside the code text) ---- *)
InputHeader ::= "$pass" "{" ( OwnershipSpec? TypeExpr IDENT ( "<-" Expr )? ";" )+ "}" ;   (* first item of the block only *)
ExportStmt  ::= "$export" ":" "{" IDENT ( "," IDENT )* "}" ";"? ;
```

- **FLW-CODE-26** [norm] *Input discovery.* The inputs of a block are (1) the names declared in its optional first-item `$pass { ... }` header (typed, with optional ownership and default value; the same syntax as the container-level `PassBlock`), and (2) the *free names*: identifiers read or written in the block that are not defined in it (locals, parameters of its own functions, loop variables, definitions of the block) and not resolved by the object scope (definitions, `$std::*` imports, service callables, `$pass` names of the container, flowchart parameters). Free names are found by the same scope analysis as for any Vetra segment (`O(block)`), in order of first occurrence. For a `callable` the inputs are the entry's parameters instead (FLW-CODE-21); free names of a callable's body that are not parameters are resolved only in the object scope and are errors otherwise. Diag: `ERR_FPE_CODE_UNBOUND_INPUT` (see FLW-CODE-39).
- **FLW-CODE-27** [norm] *Outputs.* The out-ports of a node are: the result port `ret` (anonymous value: the argument of a top-level `$ret`, else the value of the last expression, absent when the node yields `void`), plus one named port per exported name (FLW-CODE-28); a `state` node's out-ports are its declared container names, a `callable`'s only port is `ret`, a `definition` node has none. Out-port types are inferred by the embedded type checker; an uninferable type (underdetermined generic, `Any`) is an error in `FullPipeline` and `ParamPipeline` (the node must annotate the value). Diag: `ERR_FPE_PORT_MISMATCH` (uninferable or conflicting result types of several `$ret`).
- **FLW-CODE-28** [norm] *Export syntax.* Names are exported with the existing `$export` statement used *inside the block*: `$export: { rows, total };`. The names MUST be defined in the block (locals, containers, or definitions: a definition exported this way is also hoisted) or be inputs of the block (forwarding); exporting a name twice, or a name that is not in scope, is an error. `$export` has no effect at module level inside a block (a block never opens a module). The exported *value* is the value at the end of the node (after the last statement), moved or referenced according to FLW-CODE-41. `> **PENDING CONVENTION (R3-FLW-13)**`: reusing `$export` and `$pass` as the node-level export and input-header statements (the conventions define both only at container and module scope; five `$export` spellings are already open as R2-A4-14, this rule uses `$export: { a, b }`). Diag: `ERR_FPE_CODE_EXPORT_CONFLICT`.
- **FLW-CODE-29** [norm] *The three binding modes and their precedence.* For every input `x` of a node `v` and every in-edge `u -> v`, the value is bound by the first mode that applies: **B1 label-bound** (an explicit `bind` label on the edge names `x`, FLW-CODE-30), **B2 name-bound** (the producer `u` exports or declares an out-port named `x`; for a join: some branch tail exports `x`, FLW-CODE-35), **B3 positional** (FLW-CODE-31). A name that is bound by none of them is looked up in the object scope (definitions, STATE ports reached by name, service callables, container `$pass` names, flowchart parameters); if it is found there it is *not* a port, otherwise it is unbound (FLW-CODE-39). A port binding that shadows an object-scope name is legal and gives the lint `FLW-LINT-code-shadow` (FLW-CODE-40). Bindings are resolved once, in the canonical order of FLW-DET-05, and stored in the IR (`bindings` per edge: `[{dst, src, mode}]`). `> **PENDING CONVENTION (R3-FLW-12)**`: the precedence B1 > B2 > B3 (the owner named the three modes, not their order). Diag: none (see FLW-CODE-39).
- **FLW-CODE-30** [norm] *Binding label.* An edge whose target is a code node and whose label text starts with `bind` followed by white space carries a `BindLabel`: native `-:["bind a = left.rows, b"]->>`, Mermaid-subset `A -->|bind a = left.rows, b| B`. `dst` is the consumer's input name, `src` the producer's out-port (`name`), an unqualified name that is no out-port of the predecessor and names a flowchart parameter or a container-level `$pass` binding (an object-scope source), a qualified `node.name` (the producer must be that predecessor, or, at a join, one of the branch tails), `[i]` (element `i` of the anonymous payload tuple of the producer, 0-based) or `*` (a `$dict[str, T]` of every producer's anonymous result, keyed by producer node id, only at a join). The `bind` list is an edge attribute (`bind` in the IR), not display text: it is part of edge identity for `diff` (FLW-INC-07) and excluded from `label`. A label that does not start with `bind` stays display-only, so FLW-IDN-04 and property P-ISO hold unchanged. A `dst` that is not an input of the consumer, a `src` that does not exist, a duplicate `dst`, or a `bind` label on an edge into a non-code node is rejected. Diag: `ERR_FPE_CODE_UNBOUND_INPUT` (unknown `src`), `ERR_FPE_CODE_AMBIGUOUS_BINDING` (duplicate `dst`, or `src` ambiguous), `ERR_FPE_PORT_MISMATCH` (unknown `dst`).
- **FLW-CODE-31** [norm] *Positional binding (B3).* Let `P` be the producer's anonymous result and `U` the ordered list of inputs still unbound after B1 and B2: for a `callable` the entry's parameters in declaration order, for any other kind the free names in order of first occurrence. If the type of `P` is a tuple `(T0, ..., Tk-1)` with `k >= 2` its elements are positional, otherwise `P` is one value (`k = 1`; a producer without result has `k = 0`). Then `U[i] <- P[i]` for `i < min(k, |U|)`; inputs left over after the payload is exhausted use their default or are unbound; payload elements left over (`k > |U|`) are an error, except `|U| = 0`, where the payload is discarded with the lint `FLW-LINT-code-unused-payload`. Diag: `ERR_FPE_CODE_AMBIGUOUS_BINDING` (`k > |U| > 0`), `ERR_FPE_CODE_UNBOUND_INPUT`.
- **FLW-CODE-32** [norm] *Call.* A call has two forms. (1) *Flow call*: the control edge `p ->> f` into a `callable` node `f` calls `f`'s entry with the bound values of `p`: positional binding gives the argument tuple (B3), named binding gives named arguments (B1/B2), mixing follows FLW-CODE-29 per parameter; each item that reaches `f` is one call, and the call runs inside `f`'s stage. (2) *Direct call*: any code node may call the entry of any `callable` node `f` by its name, `f(a, b)` or `f(x <- a)` with the ordinary Vetra named-argument form, when `f` is a service callable or a flow callable of the same object; the call is an ordinary synchronous function call inside the caller's stage (no flow edge is traversed, no item is created); `$async` entries return a `$handle[T]` like any async function. The arguments are type-checked against the entry signature. The *call graph* over code nodes (flow edges plus direct calls) MUST be acyclic (FLW-CODE-54). Diag: `ERR_FPE_CODE_CALL_ARITY` (argument count or names do not match the entry and no defaults cover the difference), `ERR_FPE_PORT_MISMATCH` (argument type), `ERR_FPE_UNGUARDED_CYCLE` (cross-node call cycle).
- **FLW-CODE-33** [norm] *Return.* The return value of a `callable` (or the `ret` port of any node) is delivered to every successor over the edge that leaves it: as the anonymous payload (B3) or under a name if the successor binds it by `bind x = f.ret` (the result port of a callable is named `ret`; a plain `statement`'s `$ret` likewise). For a *direct call* the return value is the value of the call expression. A node that returns `Result[T, E]` follows FLW-CODE-44. A `void` result delivers an empty payload; a successor that needs an input cannot be satisfied by it. Diag: `ERR_FPE_CODE_UNBOUND_INPUT`.
- **FLW-CODE-34** [norm] *Fan-out.* One out-port bound to several consumers: under a `decision` only one arm runs, so the value is moved or referenced by whichever arm is taken; under a `fork` every branch receives it, so FLW-VAL-25 applies: an `$own` value cannot go to two branches (error) unless it is `Copy`, a `$ref` is shared by all, and a `$mut_ref` is granted to at most one branch. Diag: `ERR_FPE_PORT_MISMATCH` (second move), `ERR_FPE_FORK_BORROW_CONFLICT`.
- **FLW-CODE-35** [norm] *Fan-in and joins.* Several predecessors of a code node are legal only (a) through a `join` (`>>++`), or (b) as the arms of one decision merging into it (FLW-VAL-24a). At a join, the consumer receives the branch results by one of three delivery policies, chosen per consumer by `@code(join: ...)`, default `merge` when at least one input is name-bound (B2) to a branch export, else `tuple`: **`tuple`**: the anonymous payload is the tuple of the branch results in branch-index order (FLW-VAL-25), bound positionally (B3); **`merge`**: the union of the names exported by the branch tails (B2), a name exported by two branches is `ERR_FPE_CODE_AMBIGUOUS_BINDING` unless a `bind` label selects the producer (`bind a = left.rows`); **`dict`**: `bind r = *` gives one `$dict[str, T]` keyed by branch-tail node ids in branch-index order (all results must unify to `T`). For an early-firing join (`any`, `first_ok`, `quorum k`) the value of a cancelled branch is absent and the bound type is `Option[T]` (FLW-PL-29); a consumer that does not treat it as `Option` is a type error. At a decision merge the arms' bindings MUST produce the same input set with unifying types (least upper bound). Diag: `ERR_FPE_CODE_AMBIGUOUS_BINDING`, `ERR_FPE_PORT_MISMATCH` (type or `Option` mismatch), `ERR_FPE_VARIANT_DIVERGENCE` (`$variant` arms); the fork/join structure itself is checked by FLW-VAL-15.
- **FLW-CODE-36** [norm] *Cycles and loops.* A code node inside a loop (`$for`, `$while`, `<<-`) receives its loop-carried input over the back edge exactly like any other node: the back edge's bindings follow FLW-CODE-29 and the type of the carried port MUST be the same on the forward and the back edge (FLW-VAL-25); a code node inside a loop body whose block declares a `state` container does not re-create it per iteration (the STATE node belongs to the object, FLW-CODE-43), whereas a *local* container of a `statement` node is created per execution. Diag: `ERR_FPE_PORT_MISMATCH`.
- **FLW-CODE-37** [norm] *Types along edges.* For every bound pair, `OutT(src) <: InT(dst)` (FLW-VAL-25). If an input has no declared type (no `$pass` header entry), its type is *inferred by binding*: `InT := OutT(src)` and the block is then type-checked under that assumption; if several edges bind the same input, the types MUST unify to their least upper bound. A declared type (header or callable parameter) is checked against the producer. Ownership: the consumer's required ownership (`$own` if the block moves or consumes the value, `$mut_ref` if it mutates in place, `$ref` if it only reads: classified by the borrow analysis of the block) MUST be satisfiable by the producer's port: `$own` needs an owned value with a single consumer path, `$mut_ref` needs an exclusive holder, `$ref` is always satisfiable unless the holder is exclusively borrowed at that moment. `ErrorDetour` edges carry the error value (FLW-CODE-44). Diag: `ERR_FPE_PORT_MISMATCH` (`FPE-E006`).
- **FLW-CODE-38** [norm] *Defaults and optional inputs.* An input declared in the `$pass` header with `<- expr` is *optional*: `is_required = false`, `default = "<expr text>"`; when no edge binds it, the default is evaluated in the node's stage at each execution (a `$const` expression is folded at lowering); defaults are evaluated left to right and MAY read earlier inputs. A callable's defaulted parameter behaves the same. A required input without any binding is FLW-CODE-39. Diag: none.
- **FLW-CODE-39** [error] *Unbound and ambiguous inputs.* After the binding passes (B1, B2, B3, object scope, default) an input that remains unbound is an error naming the node, the input and the candidate producers considered; an input for which two or more producers qualify in the same mode (two predecessors exporting `x`, `bind` naming one `dst` twice, an ambiguous positional split) is ambiguous. Neither is repaired by position or by guessing. In `DisplayOnly` both are lints (the graph is still laid out). Diag: `ERR_FPE_CODE_UNBOUND_INPUT` (`FPE-E020`), `ERR_FPE_CODE_AMBIGUOUS_BINDING` (`FPE-E021`).
- **FLW-CODE-40** [norm] *Shadowing and hygiene.* Names are node-local unless exported (FLW-CODE-28) or declared by a `state` node. A local that shadows an input, an object-scope name or an inner-scope local gives the lint `FLW-LINT-code-shadow`; two nodes may use the same local names without any collision. The generated code never exposes a local: lowering renames node-locals and ports to the anti-dunder forms `$_c_<id>_<name>` (a `$_` name is never inherited and never user-visible, conventions Section 4.1; no `__x__` dunder is generated, FLW-EXE-06). Object-scope names (definitions, `state` ports, callable entries, helper methods) share one namespace with unique names; a collision is `ERR_FPE_CODE_DEF_CONFLICT` (definitions, entries) or `ERR_FPE_CODE_EXPORT_CONFLICT` (an export that collides with an object-scope name used by a consumer). Diag: as stated; lint otherwise.
- **FLW-CODE-41** [norm] *Mutation, aliasing and moves.* Values move along ports by the ordinary rules: a bound `$own` value is moved to the consumer (the producer's binding is dead afterwards, `E0382` is reported on a later use in the producer's block); a `$ref` value is a shared borrow that outlives all its consumers; a `$mut_ref` value has one active holder at a time. Containers held by a `state` node are *owned by the generated object* and handed out as references to the field (`&$cslf.<name>`, the `$cslf` / `&$cslf` forms of the struct/classes conventions: a reference to the same instance, no copy); a consumer that *moves* a state container out of the object (`life: run` only) consumes it. Cloning is explicit (`.clone()`). Diag: `ERR_FPE_PORT_MISMATCH`, `E0382` (language level, with the embedded mapping).
- **FLW-CODE-42** [error] *Data races are compile errors.* The capture set of a node is the set of its ports with ownership `$mut_ref` or `$own`, plus the `state` containers it accesses mutably through the object. (a) Two branches of one fork MUST NOT have overlapping capture sets where one side writes (FLW-VAL-19, extended to code nodes and `state` names). (b) A `state` container with `life: object` that is written by a stage MUST be accessed (read or write) by that stage only, unless it is a concurrent container (`$chan`, `$rob`-wrapped, atomic): different stages work on different items at the same time in `serial` and `parallel` pipelines, so cross-stage sharing of a plain mutable container is a race; the lowering fuses accessors of the same mutable state into one stage when they are adjacent (F1 to F6 permitting) and rejects the graph otherwise. (c) A `state` read by several stages and written by none is shared `$ref`. Diag: `ERR_FPE_FORK_BORROW_CONFLICT` (`FPE-E005`, the message names both nodes and the container).
- **FLW-CODE-43** [norm] *STATE lifetimes.* `life: object` (default): the container is a field of the generated object, constructed once in `$init`, lives as long as the object, and is shared by every run (every `obj(x)` call or every item of a `$pl`). `life: run`: the container is constructed at the start of each run (each item), moved along ports, and dropped when the run's last consumer finishes; it can never be shared across items, so FLW-CODE-42(b) does not apply to it. `life: run` is rejected for the nine parametric containers (they are object parameters: trained state must persist, FLW-PPL-04) and for `$chan`. The lifetime of a STATE in a `ppl` region is always `object`. `> **PENDING CONVENTION (R3-FLW-17)**`: the default `object` and the `life:` argument. Diag: `ERR_FPE_CODE_STATE_SCOPE` (`FPE-E027`).
- **FLW-CODE-44** [norm] *Errors along edges.* If the block's result type is `Result[T, E]` (or the block uses `?`) and the node has at least one `-!>` out-edge, the normal out-edges carry the unwrapped `T` and each `-!>[Pat:handler]` edge carries the matching error value `E` (FLW-VAL-25, `ErrorDetour`); without a `-!>` edge, normal edges carry the `Result[T, E]` value unchanged and an unhandled `Err` is the failure of the item at the stage's `$recover` boundary (FLW-PL-16). The `?` operator inside a block returns `Err` from the *node*. A handler node binds the error through its inputs like any value (positional B3 or `bind e = err`, the port of an `ErrorDetour` edge is named `err`). In a `ppl` region the only legal error edge is a terminal abort (FLW-PPL-16). `> **PENDING CONVENTION (R3-FLW-18)**`: the unwrap-on-handled-edge rule. Diag: `ERR_FPE_PORT_MISMATCH` (type of the error value), `ERR_FPE_REGION_MIX` (a non-abort error edge in a `ppl` region, FLW-PPL-16).

## 13.4 Safety and validation of embedded code

Validation of a graph with code nodes runs the passes of Section 4.1 plus three new passes between P5 and P6 (`P5a` segment parse and classification, `P5b` port discovery and binding, `P5c` embedded type and borrow check); `P6` (payload and port types) and `P8` (fork borrows) then also see the ports and the capture sets of code nodes.

- **FLW-CODE-45** [error] *Checked as part of the generated object.* Embedded code is type-checked and borrow-checked by the compilation engine front end *as part of the object that lowering generates* (FLW-CODE-67 step 10), not as free-standing text: ports are typed parameters, definitions are in scope, `state` containers are fields. A diagnostic of the type or borrow checker is reported at the embedded position (FLW-CODE-08). `validate()` runs the check on the *unlowered* node signatures (steps 1 to 6 of FLW-CODE-67 in "check only" mode) so that `FlowchartGraph::validate` and `compile` report the same errors. Diag: the language-level diagnostic (`E0382`, type errors, ...) with the `embedded` mapping; `ERR_FPE_PORT_MISMATCH` for a port type error.
- **FLW-CODE-46** [error] *Forbidden: engine dunders.* A block MUST NOT name `__pipeline__` or any other engine dunder (FLW-EXE-06): the language lexer rejects it with the dunder family (`E0801` inside a `$fn` / lambda / routine, `E0802` inside a `$cls`, `E0803` inside a `$struct` / `$trait`, `E0808` at node top level), mapped to the embedded span. The generated code never contains one; generated names use `$_c_<id>_<name>` (FLW-CODE-40). Diag: `E0801` / `E0802` / `E0803` / `E0808` (language lexer, not a `FlowchartError`).
- **FLW-CODE-47** [error] *Forbidden: blocking synchronisation.* Embedded code runs under the Hyper-Async model: it MUST NOT call an operation whose class is a blocking `SYNC-GATE` (a blocking mutex `lock`, a synchronous channel `recv` / `send`, `sleep`, a synchronous file or socket read), because only the minimal engine-owned gates exist (FLW-EXE-02: the `__pipeline__` slot commit and `$rob` retire CAS, the deadlock freeze, the `$stmac` active-state commit, top-half ISR acknowledge, TLB/page-table commit, capability / ECC trap, constant-time zeroisation, strict durability fence), and none of them is callable from user code. The allowed forms are the `ASYNC` ones (`$await ch.recv()`, `$await sleep_ms(n)` on the `$tc` timer wheel, `$handle[T]`). The check is the execution-class table of each called API. Diag: `ERR_FPE_CODE_FORBIDDEN_CONSTRUCT` (`FPE-E023`).
- **FLW-CODE-48** [norm] *Effect classification.* Each block gets an effect set computed by the embedded checker: `pure` (no reads or writes outside inputs and locals), `reads_state`, `writes_state` (mutates a `state` container or a `$mut_ref` port), `io` (an `ASYNC` I/O call), `rng` (draws random numbers), `awaits` (contains `$await`). The set is stored in the IR (`effects`) and drives: tier selection (FLW-CODE-61), the SIME predication rule (FLW-PL-24: both arms `pure`), the `ppl` legality rules below, guard purity (FLW-CODE-53) and the cancellation contract (FLW-CODE-52). Diag: none.
- **FLW-CODE-49** [error] *`$ppl` regions: static containers.* In a `ppl` region every container constructed or captured by a code node that is not one of the nine parametric containers is promoted to `$static` (FLW-PPL-02): reads are legal; a write, `push`, `pop`, `insert`, `remove`, `+=`, an in-place method call or an aliasing as `$mut_ref` is rejected, including writes through a called function or a direct call into a `callable` node. The `state` node's initialiser is the only place that may build a non-parametric container. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`, `FPE-E008`).
- **FLW-CODE-50** [error] *`$ppl` regions: gradient exclusivity and continuity.* A code node that requests `.backward()`, `GradientTape.watch()`, a leaf `.grad` or an `Optimizer.step()` over a non-parametric container is rejected (`E6001`, FLW-PPL-04); a code node that cuts the gradient path (`.detach()`, `.item()`, `.numpy()`, an integer or comparison used as a value that re-enters the differentiable graph, a write into a non-parametric container, an `Any`-typed out-port) is rejected unless the cut is declared by a `stop-grad` marker node or by a frozen parameter (FLW-PPL-06, FLW-PPL-08). The gradient-path analysis treats every code node as a node whose body is scanned for cut constructs (FLW-PPL-07), and the ports of `statement` / `callable` / `subpipeline` nodes are the edges of `D`. Diag: `ERR_NON_PARAMETRIC_GRAD_CONTAINER` (`E6001`), `ERR_PPL_GRADIENT_PATH_CUT` (`E6003`, `FPE-E009`).
- **FLW-CODE-51** [error] *`$ppl` regions: loops, recursion and dynamic control flow.* Inside a `ppl` region the embedded code may contain only a statically unrolled loop (a `$for` with a compile-time trip count `<= max_unroll`, carried state in a `$parray`), no recursion (direct or through direct calls, FLW-CODE-54), no `$await` of external I/O, and only the two branch forms of FLW-PPL-11 (a compile-time pruned `$comptime_if` or a pure shape-preserving select). A `$while` / `$until` / `$loop` with a data-dependent bound, a recursion whose depth is not a `$static`, a data-dependent `$match` or an early `$ret` under a data-dependent condition is rejected. Diag: `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`; the dedicated `ERR_PPL_DYNAMIC_CONTROL_FLOW` is the PENDING item R3-FLW-03), `ERR_FPE_UNGUARDED_CYCLE` (unbounded loop), `ERR_FPE_INPUT_TOO_LARGE` (over `max_unroll`).
- **FLW-CODE-52** [norm] *Cancellation points.* The lowering inserts a cancellation check at the entry of every executable code node's stage method and after every `$await` inside it; a node body without `$await` is atomic with respect to cancellation (FLW-EXE-07), so a block that has run to completion never leaves a half-written `state` container, and cancellation of a run drops the `life: run` containers of the run in LIFO order after `$defer` blocks. A `$defer` inside a block is scoped to the node. Diag: none.
- **FLW-CODE-53** [error] *Code nodes in guards and decisions.* A guard, `$if` condition or `$match` scrutinee that is *computed* by a code node is an ordinary value: the code node that produces it follows the rules above, while the guard expression itself stays pure and total (FLW-SYN-05, FLW-VAL-24). A direct call of a `callable` from inside a guard is legal only if the callable is `pure` (effect set of FLW-CODE-48) and cannot `$panic`. Diag: `ERR_STMAC_IMPURE_GUARD` (`E4004`).
- **FLW-CODE-54** [error] *Acyclic call graph.* The graph over code nodes whose edges are the executable flow edges (loops excluded: a declared bounded loop is a legal back edge, FLW-VAL-11) plus the direct-call edges `caller -> callee` MUST contain no cycle through two or more nodes; a callable that calls itself inside its own block is an ordinary recursive function and is the author's responsibility (not a graph cycle) except in `ppl` regions (FLW-CODE-51). The check is Tarjan SCC over the call graph, `O(V + E + C)` with `C` the number of direct calls. Diag: `ERR_FPE_UNGUARDED_CYCLE`.
- **FLW-CODE-55** [norm] *Reachability exemptions.* `definition` nodes and *service* callables are roots: they are never reported by FLW-VAL-03 and never removed from lowering even though they have no executable edge; a `state` node with no in-edge is also a root (its initialisation is part of `$init`) but IS reported (warning, `ERR_FPE_UNREACHABLE_NODE`) when no node consumes any of its ports, directly or by name. Diag: `ERR_FPE_UNREACHABLE_NODE` (warning).

## 13.5 Lowering a flowchart with code nodes into ONE container object

The goal of this section is that the entire flowchart converts automatically into a single `$pl` or `$ppl` container object (rule book Section 5 for the stage structure, this section for what code nodes add).

- **FLW-CODE-56** [norm] *Object kind selection (`$pl` or `$ppl`).* In order: (1) the container keyword of the declaration (`$pl` / `$pipeline` -> `$pl`, `$ppl` / `$parampipeline` -> `$ppl`) or the API call (`to_pl()`, `to_ppl()`); (2) an explicit `$mode:` header item (FLW-SCP-04); (3) `@code(region: pl | ppl)` on nodes, `@region(...)` on clusters (FLW-MIX-01); (4) inference by content: a node is *gradient-bearing* if its block (or a definition it uses) constructs or uses one of the nine parametric containers, defines a `$cls` with a `$fw` or `$param` / `$pbuf` field, or calls `.backward()`, `GradientTape` or a `$std::dl` operation on a `$preg`; if any node is gradient-bearing the object is `$ppl`, otherwise `$pl`. A graph whose nodes mix gradient-bearing and non-gradient-bearing *executable* regions follows FLW-MIX-01..06 (the gradient-bearing region becomes a `ppl` region); a gradient-bearing node and an explicitly `$pl` container is `ERR_FPE_REGION_MIX`. `> **PENDING CONVENTION (R3-FLW-16)**`: automatic `$ppl` inference by content (the owner stated the goal "`$pl` or `$ppl`", not the criterion). Diag: `ERR_FPE_REGION_MIX`.
- **FLW-CODE-57** [norm] *Shape of the generated object.* The object is one generated `$cls` named `<Graph>` (the graph name in `PascalCase`; collisions get `_<k>`, FLW-IDN-09) plus the container header that the existing lowering emits (`$pl:` header of FLW-PL-09 or `$ppl:` header of Section 5.3), bound to the class by the header item `$object: "<Graph>";`. The class contains, in this order and each in canonical node order: (1) all hoisted definitions as nested items; (2) one `$field` per `state` container (named by the container name; collisions are FLW-CODE-40); (3) one `$field` per nested member object (FLW-CODE-65); (4) `$mtd: $init(...)`; (5) one `$mtd` per callable entry and per private helper (helpers renamed `$_c_<id>_<name>`); (6) one stage method `$_c_<id>` per executable code node; (7) the entry point of FLW-CODE-59. Instance access is `$cslf` (no explicit receiver), a chaining method returns `&$cslf`. `> **PENDING CONVENTION (R3-FLW-14)**`: the `$object` header item and the one-class-plus-container shape. Diag: none.
- **FLW-CODE-58** [norm] *Instantiation arguments and `$init`.* The instantiation arguments are the container-level `$pass { ... }` bindings that have no default and no initialiser (they are what `$pipeline: ( ... $pass: ($sessions <- &active_sessions) )` passes in Form B of the library), in declaration order; the flowchart parameter list `$flowchart(T x, ...)` is NOT part of instantiation, it is the per-run input (FLW-CODE-59). `$init(args)` constructs, in canonical order, the `state` containers of `life: object` (running their initialisers), then the member objects, then registers parameters and buffers (for `$ppl`, `parameters()` / `buffers()` in canonical order, FLW-PPL-22). `$init` is `COMPUTE`; it is the only place where STATE initialisers run. Instantiating with the wrong argument count or types is `ERR_FCL_INSTANTIATE_ARGS` at the library level (`PipelineObject::instantiate`). Diag: `ERR_FCL_INSTANTIATE_ARGS` (`E1-967000004`).
- **FLW-CODE-59** [norm] *Entry points.* **`$ppl` object**: the generated class defines the `$fw` special method with the flowchart's parameter list and result type, `$mtd: $fw(T x, ...) -> R`, so that `obj(x)` runs the whole flow (two-stage call protocol: `Obj(args)` instantiates through `$init`, `obj(x)` calls `$fw`; no `.forward(x)`); `$fw` runs the stage methods in canonical stage order inside the pipeline schedule of FLW-PPL-19, `.eval()` / `$eval` switches the stages' mode flag (std-deep-learning-library 3.3), and hooks attach to the call (3.2 rule 3). **`$pl` object**: the existing `$pl` run API of the conventions and the routines library is used and nothing new is invented: `x |> obj` (one item, serial pipe), `batch ||> obj` (bulk), `start obj;` / `pause obj;` / `restart obj;` / `hlt obj;`, the library handle `FlowchartPipelineHandle::exec`, and `switch_variant` for `$switch_group`s; a `$pl` object does not define `$fw` (the direct object call is documented for the `std::dl` / `std::ml` pipelines). Every run of either kind returns the flowchart's declared result type; the call itself is `ASYNC` for `$pl` (a `$handle`) and follows the autograd rules of std-dl 3.2 for `$ppl`. `> **PENDING CONVENTION (R3-FLW-14)**`: whether a plain `$pl` object should also accept the direct call `obj(x)`. Diag: `ERR_DL_FW_MISSING` (`E6029`) if a generator bug omits `$fw` on a `$ppl` object (never an input error).
- **FLW-CODE-60** [norm] *Stages, fusion and neighbouring nodes.* A `statement` or flow-called `callable` node is a `process` node for FLW-PL-04 / FLW-PL-05 (stage boundaries and fusion F1 to F6): a chain of such nodes fuses into one stage whose body is the stage methods in chain order, the payload between them becoming a local; the fused body is *one* method `$_c_<first id>` (`fused_from` lists all ids); a `subpipeline` is a stage boundary (a `subroutine` node, FLW-PL-04); a `definition` node and a `state` node create no stage, no latch and no `$stmac` state; a service callable creates no stage. A code node is never fused across a fork, join, decision, loop, error, checkpoint or `@stage` boundary, and a node with `awaits` is not fused into a predecessor of tier `pico` or `nano`. A decision guard evaluated by the preceding code node follows guard fusion of FLW-PL-05. Diag: none.
- **FLW-CODE-61** [norm] *Tier selection.* The tier of a code stage follows FLW-PL-06 using the effect set of FLW-CODE-48: `pure` blocks without allocation fit `$pico_routine` / `$nano_routine`, a block that allocates or builds a container needs at least `$micro_routine`, a block with `$await` or a call to a `$routine` is `$routine`; `@stage(tier: t)` can lower the tier only if the block fits. Diag: `ERR_FPE_BAD_ANNOTATION` (override does not fit).
- **FLW-CODE-62** [norm] *Execution classes.* Code nodes are `ASYNC` by default: a stage method is dispatched through the `$tc` lanes and the `$handle` of FLW-EXE-04, and a block that provably never parks (effect set `pure`, no `awaits`) is run as `COMPUTE` on the caller routine. No code node is a `SYNC-GATE`: user code cannot declare one, and the gates of FLW-EXE-02 stay engine-owned and unnamed in generated code. `$init` and `parse_segment` / `bind_ports` / `compile_object` are `COMPUTE` (yielding every 4096 nodes), the `*_async` twins are `ASYNC` for graphs above `10^4` nodes. Diag: none.
- **FLW-CODE-63** [norm] *Parallel branches.* Fork branches that contain code nodes lower as in FLW-PL-28 / FLW-PL-29: each branch is a stage chain of generated methods running on the `$worker_pool`; branch methods receive only their bound ports and the `$ref` / disjoint `$mut_ref` captures validated by FLW-CODE-42; the join delivers the branch results by the policy of FLW-CODE-35 in branch-index order. In a `ppl` region the fork arity is static (FLW-PPL-10) and every branch method is instantiated at lowering. Diag: as cited.
- **FLW-CODE-64** [norm] *SUBPIPELINE lowering.* A nested `$pl` becomes a stage whose body submits the item to the nested container and awaits its `$handle` (FLW-PL-25); a nested `$ppl` inside a `ppl` region is inlined as a stage group of the enclosing `$ppl` (one schedule, FLW-MIX-03) and its parameters join the enclosing `parameters()` list under the stage's name prefix; a nested flowchart text is parsed, verified and lowered by the same engine, recursively, with the rule that the nested object is a *member* of the outer one. Diag: `ERR_FPE_REGION_MIX`, `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`).
- **FLW-CODE-65** [norm] *Mixed graphs.* For a graph whose regions differ (FLW-MIX-02(a)) the outer object is the `$pl` object and each embedded `ppl` region is generated as a *member object* (its own `$cls` plus `$ppl` container) held in a `$field` of the outer class and called from a `subroutine` stage; the whole flowchart is still **one** top-level object, and the boundary semantics are those of FLW-MIX-04 (`pl -> ppl` stages the payload into `$preg` inputs, `ppl -> pl` delivers detached values). Diag: `ERR_FPE_REGION_MIX`, `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`, mutable `$pl` state captured by the `ppl` side).
- **FLW-CODE-66** [norm] *Generated `$stmac`.* With `emit_stmac` (and for `LightweightExec`) every executable code node is a control node with its own `$struct: $state_<flow>_<id>` (`E4001`): `statement` and flow-called `callable`: `u64 entered_ns <- 0; u32 inputs_bound <- <n>;`; `subpipeline`: `u64 entered_ns <- 0; u64 inner_epoch <- 0;` plus the nested sub-machine `<flow>_fsm_<id>_sub`; `definition`, `state` and service callables have no state (they are not control positions); the transition table is that of FLW-FSM-04 over the executable edges, Form E only (`E4003`), guards copied verbatim (`E4004`). Diag: `ERR_STMAC_STATE_NOT_STRUCT` (`E4001`, generator bug only).
- **FLW-CODE-67** [norm] *The algorithm (normative summary).*
```text
COMPILE_OBJECT(g, o):                                                         (rule ids)
  1. parse_segment(every code node); classify; mark broken nodes as error nodes   (FLW-CODE-15..18)
  2. hoist definitions; build the object definition scope; check name uniqueness   (FLW-CODE-20, 40)
  3. discover inputs and outputs of every node                                     (FLW-CODE-26..28)
  4. bind ports in canonical order: B1 label, B2 name, B3 position, object scope,
     default; report unbound / ambiguous                                           (FLW-CODE-29..39)
  5. type the ports along edges (inference by binding), check ownership            (FLW-CODE-37, 41)
  6. call graph acyclicity; capture sets; race check; effect sets                  (FLW-CODE-42, 48, 54)
  7. choose the object kind; assign regions                                        (FLW-CODE-56, FLW-MIX-01)
  8. run the mode passes: P0..P10 incl. Stage 5d for ppl regions                   (FLW-CODE-49..51)
  9. lower: stage formation, fusion, tiers, latches, header, fork/join, loops      (FLW-PL-04..30, FLW-PPL-*)
 10. emit the object: definitions, fields, $init, methods, stage methods, entry
     ($fw or $pl run API), optional $stmac; compile the emitted text with the
     compilation engine (type check, borrow check) and map diagnostics back         (FLW-CODE-45, 57..59, 66, 71)
 11. verify: every node of the graph maps to a method or a definition or a field,
     every port to a parameter or a return slot, every call in the emitted text
     resolves; the call graph of the emitted object equals that of step 6
```
- **FLW-CODE-68** [norm] *Determinism and naming.* Classification, binding, kind selection, names and the generated text are deterministic functions of `(graph content hash, options)` (FLW-DET-01, FLW-PL-02): the content hash covers each block's *normalised token stream* (comments and white space excluded), its kind and annotations, but not its span, so renaming a label or reformatting a block never changes the lowering (property P-ISO). No ordering depends on hash iteration (FLW-DET-02). Diag: none.
- **FLW-CODE-69** [norm] *Equivalence.* For every input the lowered object and the `LightweightExec` interpretation of the same graph produce the same results in the same order (FLW-PL-03, property P-EQ, extended by P-CODE-EQ): the interpreter evaluates each code node by calling the same stage method, so fusion, latch insertion, unrolling and predication never change observable results, and a direct call equals a call of the method. Diag: none.
- **FLW-CODE-70** [norm] *Compiled-stage cache.* The compiled form of a stage method is cached under the key `xxh3-128(normalised block tokens, resolved port types and ownerships, effect set, mode, rule-book version, engine version, target triple)` in a bounded LRU in `$vmem.$tier2_dram` (`code_cache_bytes`, default `256 MiB`), optionally persisted to `$tier5_storage`; a hit skips steps 10's compilation of that method; cache entries are immutable, shared between threads, and never keyed by source position, so moving a node or editing another node never invalidates it. Diag: none.
- **FLW-CODE-71** [norm] *Source mapping of generated code.* Each emitted method carries a position table `generated line -> (node, code_line, code_col)`; a diagnostic or trace frame inside generated code is mapped to the embedded position, and a frame in compiler-generated glue (latch handshakes, trampolines, `$fw` scaffolding) is reported as `<flowchart>:<node>` with the node's opening position. Diag: as the underlying diagnostic.

## 13.6 Incremental behaviour, IR and interoperability

- **FLW-CODE-72** [norm] *Incremental reparse.* A code block is atomic for FLW-INC-02: an edit inside a block has the damage region of that node's whole `{{ ... }}` text (never less, never the neighbouring statements). Only that node is re-segmented, re-classified and re-bound; its *signature* (kind, ports in and out with types and ownerships, exported names, effect set, direct-call set, defined symbols) is compared to the old one: an unchanged signature re-checks only the node itself and re-lowers only its stage method (the compiled-stage cache of FLW-CODE-70 answers every other stage); a changed signature re-binds and re-checks the node's dependants (the closure over bound out-ports, and, for `definition` nodes and service callables, the `used_by` index of the names that changed). An edit that changes the number of backtick runs `>= 3` in the document (a fence edit that could merge or split blocks) is treated as structural: damage region = from the first affected `{{` to the end of the unit, with the FLW-INC-05 fallback above 25 %. The equivalence invariant FLW-INC-06 holds including bindings, kinds, diagnostics and the content hash. Diag: none.
- **FLW-CODE-73** [norm] *Thread safety.* A graph with code nodes stays immutable and `Send + Sync`; the segment ASTs, binding tables and the compiled-stage cache are shared read-only, mutation of the cache is through lock-free insertion of immutable entries; `parse_segment`, `bind_ports` and `compile_object` of different nodes run concurrently on the `$tc` worker pool and merge their diagnostics by the sort of FLW-DGN-01 (so the result never depends on thread order). Diag: none.
- **FLW-CODE-74** [norm] *IR fields.* A code node adds the fields of Section 3.1 (table "code node fields"): `code`, `code_kind`, `ports`, `defs`, `effects`, `life`, `join`, `region`, `source_hash`; an edge adds `bind` and `bindings`. `to_json_ir` carries the block text verbatim (`code.text`, LF-normalised, with `code.fence` and `code.form`) so that `from_json_ir(to_json_ir(g))` is the identity (FLW-IR-05); the content hash (FLW-DET-03) hashes `code.text` through its normalised token stream (FLW-CODE-68). A reader MUST ignore unknown fields (FLW-IR-04). Diag: `ERR_FCL_JSON_IR_VERSION` (`E9682`) for a code node field set that violates the schema.
- **FLW-CODE-75** [norm] *Export and round trip.* `to_mermaid` prints a code node as the hexagon `id{{"label"}}` plus the comment `%% vt:code <id> <kind> <hash>` (display-only: renderers see the hexagon, never the code); with `allow_extensions` it prints the exact `{{``` ... ```}}` form (re-parsing it is a fixed point, FLW-MER-10); `to_dot` prints `shape=hexagon, tooltip=<kind>`; `to_svg` and the text-art writers never include code text (labels only). `to_json_ir` is the lossless form. A code node has no equivalent in the BPMN / ASL / Argo / Airflow interop formats: export prints it as a task stub carrying the id, import never produces one (FLW-INT-01), and exporting a graph whose code node cannot be represented is `ERR_FCL_INTEROP_UNSUPPORTED` unless `stub_code` is set. Diag: `ERR_FPE_RENDER_TARGET` (`E9289`), `ERR_FCL_INTEROP_UNSUPPORTED` (`E9687`).
- **FLW-CODE-76** [norm] *Limits table.* The limits of FLW-CODE-12 are rows of Section 4.9 and fields of `ParseOptions` (engine 3.4.5) and `FlowchartLimits` (library 8A.1); parse time and API time carry the same defaults (FLW-LIM-02). Diag: as FLW-CODE-12.

---

# 14. SELF-CLONING AND SELF-GRACEFUL DEGRADATION FOR PARALLEL PROCESSING (`FLW-CLONE-*`)

Owner requirement: the flowchart parser engine MUST be able to *clone itself* into several copies for the same flowchart (a generated `$pl` / `$ppl` object, or the parse / validate / layout of one huge flowchart source) and run them in parallel where the data or the graph is large, and MUST *degrade gracefully* back to fewer copies (down to one) when the work shrinks, the host is under pressure or a clone fails, **without any observable difference in the results**. This section is the rule set; the machines are in engine Section 7A, the API in library Section 7B.

- **NOTE (reused design)**: nothing here invents a runtime mechanism. It uses the clone design of [`execution-engine.md`](../engines/execution-engine.md) (*Exponential Async Clone Spawn and Minimal-Traffic Despawn*) and [`memory-safety.md`](../engines/memory-safety.md) Section 9: the host-wide singleton `$vetra_host_ctrl` that owns the one `$vmem` array, asynchronous clones spawned from `$clone_warm_pool` (`$got_shard_clone` Ring-0 shadow replicas partitioned by `LogicalSlotRange`, `$tc_worker_clone`), `__vetragot__` tables synchronised by 1-cycle EBR flips, copy-on-write of per-clone mutable state from the singleton, despawn below `$clone_despawn_solo_wm` (`25 %`) over `$clone_despawn_cooldown_ms` (`500 ms`) with zero-drop draining and EBR ownership merge, lease revocation plus sibling work-stealing for faulty clones (`E8311`, `E8309`), the elastic worker pool formula `min(Pool_max, Pool_base * 2^ceil(log2(depth / theta)))` of the README, Priority-Based First-Come-First-Executed (PB-FCFE) queues, the autonomous `$rate_limiter`, the `$tc` Traffic Controller giveaway (OS-fairness invariant), and the deterministic synchronous fallback. User code never touches `__pipeline__` (FLW-EXE-06); every clone operation below is `ASYNC` except the registered minimal gates.
- **NOTE (new carriers)**: `ERR_FPE_CLONE_BUDGET_EXCEEDED`, `ERR_FPE_CLONE_NOT_PARALLEL_SAFE`, `ERR_FPE_CLONE_DIVERGENCE` (`FlowchartError` overflow band, `E1-927000014..E1-927000016`) and `ERR_FCL_PARALLEL_POLICY_INVALID`, `ERR_FCL_CLONE_FAULT` (`FlowchartLibError` overflow band, `E1-967000006`, `E1-967000007`).

## 14.1 Clones: what is shared, what is copied, how they are spawned

- **FLW-CLONE-01** [norm] *The unit of cloning.* A *clone* is an engine worker context (`FlowchartClone`, backed by a `$tc_worker_clone` and a `$got_shard_clone` mapping) that executes one *work unit* of a *job*. A job is one of: `run` (items or shards of one generated object), `parse`, `validate`, `layout`, `compile` (code-node classification, binding and stage-method compilation). One *coordinator* per job (the `FlowchartCloneCoordinator`) owns the work queue, the clone set, the merge and the statistics; a job with one clone is the ordinary single-clone path, not a special mode. Diag: none.
- **FLW-CLONE-02** [norm] *Shared read-only.* The compiled program is shared by all clones without copying: the immutable `FlowchartGraph` / IR (it is already `Send + Sync`, FLW-DET-01), the verified graph, the lowered `$pl` / `$ppl` text, the compiled stage methods (the cache of FLW-CODE-70), the object definitions, the `life: object` `state` containers that are never written (FLW-CODE-42(c)) and all `$static` data are mapped into each clone's address range through `$got_shard_clone` as read-only pages of the one `$vmem` array; no byte is duplicated. Diag: none.
- **FLW-CLONE-03** [norm] *Per-clone mutable state: copy-on-write.* Whatever a clone may write (its `life: run` containers, node locals, latches and `$rob` slices of its shard, trace buffers, the clone's diagnostic list) is allocated from the clone's own `$vmem` slabs; data inherited from the host singleton (the object's initial `state` image after `$init`, the engine tables) is shared copy-on-write (`$state_cmp_got_dedup_delta_cow`): the first write by a clone promotes its page, no other clone sees it. A clone never writes shared pages in place. Diag: none.
- **FLW-CLONE-04** [norm] *Spawn is asynchronous.* The coordinator requests clones from the host controller; clones come from `$clone_warm_pool` (already-mapped, pre-armed workers) or are created cold, with no stop-the-world pause and no blocking of the requesting routine: the request returns a set of `$handle[FlowchartClone]`s at once and clones join the job as each completes `warming`. The only `SYNC-GATE`s involved are the registry's minimal gates (the host-controller lease commit and the `got_epoch` EBR flip of `$vetra_host_ctrl`, both engine-owned, FLW-EXE-02 list), and never one callable from user code. Diag: none.
- **FLW-CLONE-05** [norm] *Scaling formula.* The target clone count of a job is `target = clamp(min_clones, min(Pool_max, Pool_base * 2^ceil(log2(depth / theta))), max_clones)` with `Pool_base = min_clones` (at least 1), `Pool_max = min(max_clones, budget_clones)`, `depth` the number of queued work units of the job (PB-FCFE queue depth) and `theta = clone_theta` work units per clone (default `8`); `target = min_clones` when `depth <= theta`. The count grows exponentially with demand (`2^k` spawns per scaling step) and is re-evaluated every `$intr_cycle` tick of the coordinator (default every `5 ms`). `budget_clones` is the budget of FLW-CLONE-17. Diag: none.
- **FLW-CLONE-06** [norm] *Clones are engine-internal.* A clone is not a user-visible `$pl` stage and does not change the object, its stage graph, its `$rob` order, its generated `$stmac` or its hooks: hook registration is shared (a hook observes events of all clones, tagged with the clone id), `last_trace` merges the clone traces (FLW-CLONE-24). Diag: none.

## 14.2 Partitioning

- **FLW-CLONE-07** [norm] *Three partitioning strategies, chosen per job.* **(a) data-parallel replicas** of the generated object over disjoint contiguous ranges of the input items of a batch (`batch ||> obj`, `Arr[...]` inputs, `$std::dl` micro-batches); **(b) stage replication**: a slow stage of one `$pl` is run by several clones (fan-out of the stage with ordered fan-in); **(c) source partitioning**: parse, validate and layout of one huge flowchart source are split by the structure of the graph. A job may use (a) and (b) together; (c) applies to the engine's own phases. Diag: none.
- **FLW-CLONE-08** [norm] *Order is the contract.* In every strategy the unit of partition is an *index range* of an ordered sequence (input items, statements in byte order, SCCs in canonical order, components by smallest declaration index) and the merge is a fold *in index order*; completion order never reaches a result (FLW-EXE-09, FLW-EXE-10). The partition of a job into work units depends only on `(job content, work_unit_size)` and never on the clone count (FLW-CLONE-26 explains why this makes results independent of the clone count). Diag: none.
- **FLW-CLONE-09** [norm] *(a) Data-parallel replicas of a `$pl` object.* The coordinator cuts the batch into work units of `work_unit_items` items (default `256`; the cut is a function of the batch length only), gives each clone a replica of the object (shared read-only program, copy-on-write state image, FLW-CLONE-02/03) and runs the units; results are retired in unit order through the `$rob` of the *coordinator* (not of the clones). A replica's `life: run` state is per item already, so replicas share nothing mutable. Diag: none.
- **FLW-CLONE-10** [error] *Parallel-safety classes.* A graph, an object or a region is **parallel-safe** (strategy (a) or (b) allowed) only if ALL hold: (1) no `state` container with `life: object` is written by any node (FLW-CODE-42: read-only shared state is fine; writable state is per-item `life: run`); (2) no *ordered side effect*: no node with effect `io` or `writes_state` on an external resource, no `$mirror_node` / `-.->>` tap that writes, no `$saga`, no `$gate` / `wait-event`, no checkpoint (FLW-PL-20) inside the replicated region; (3) the region is fully structured (FLW-VAL-17: no unstructured fork/join, no `$jump` across the cut, no irreducible loop); (4) for `$ppl`: static control flow only (FLW-PPL-09..13, no residual FLW-CODE-51 construct) and the `deterministic` kernel flag of FLW-CLONE-12; (5) no node uses `rng` without a per-item seeded stream. The analysis is a dataflow query over the effect sets (FLW-CODE-48) and capture sets, `O(V + E)`, stored in the IR as `parallel_class: safe | stage_only | serial` per region. `stage_only` regions (a stateful stage that is the sole accessor of its state) allow stage replication only when that stage is the *single* writer and all items are tagged with a sequence number the stage serialises by (then it degrades to one clone for that stage). Diag: `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` (`FPE-E029`) only when the policy is `strict` and parallelism was demanded; otherwise a lint `FLW-LINT-clone-degraded` and the region runs with fewer clones.
- **FLW-CLONE-11** [norm] *(b) Stage replication.* A stage that is the bottleneck (its input latch is full for more than the `high` watermark, FLW-PL-11, while its successor is idle) and whose region is parallel-safe is executed by `k` clones through a `$worker_pool` of width `k` (FLW-PL-12 mechanics); items carry `(item id, lane)` and the results leave in item order through the coordinator's `$rob` (FLW-PL-23). The stage must not be a boundary node of kind `fork`, `join`, `decision` (the decision itself stays single), `loop` or `wait-event`; the replicated body is the fused stage body. Diag: as FLW-CLONE-10.
- **FLW-CLONE-12** [norm] *`$ppl` replicas: what is bit-exact.* A `$ppl` object may be replicated data-parallel across micro-batches (`num_microbatches`, FLW-PPL-19) only. The number of *logical* micro-batch shards is a property of the job (`num_microbatches`, fixed), not of the clone count; clones execute logical shards. Then: (1) **forward values per item are bit-exact** for every clone count (an item is computed by one clone with the same kernels and the same intra-item reduction order); (2) **gradients, the loss and the optimizer update are bit-exact** for every clone count because the cross-shard reduction is a fixed binary tree over logical shard indices (`ReduceOp::SUM` of `CollectiveOps::all_reduce`, `$pshard` sharded parameters reduce-scatter by logical rank) executed in that tree order regardless of which clone produced which shard, with the `deterministic` kernel flag (no atomics-based reductions, fixed tile order); (3) changing `num_microbatches` changes the summation association and therefore the low-order bits: that is a job parameter change, not a clone effect, and is outside the invariant. Without the `deterministic` flag a `$ppl` job runs on one clone (degraded, lint). Diag: lint `FLW-LINT-clone-degraded`; `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` under `strict`.
- **FLW-CLONE-13** [norm] *(c) Parsing a huge source.* Above `parallel_min_bytes` the SIMD structural index is built per 1 MiB chunk by the clones (FLW-LEX-10: bit-identical to scalar), then the token stream is split at *statement boundaries* (`;`, LF at depth 0), at the end of `$subgraph` / `$variant` / `$try` blocks and after Mermaid statements; a code block (`{{``` ... ```}}`) is atomic (FLW-CODE-14) and a fence is never split; each chunk is parsed independently into a partial graph with chunk-local ordinals, and the merge assigns the final declaration order by byte offset (FLW-NRM-13), renumbers edges `e<k>` exactly as a full parse (FLW-IDN-05) and resolves implicit nodes, `&` groups that straddle no boundary and cross-chunk edge endpoints. Chunk-spanning constructs (a group or chain split by a boundary the splitter did not see) are detected by the merge and cause that chunk pair to be re-parsed as one unit. Diag: as the parse diagnostics; the result equals `parse` (FLW-INC-06 style invariant).
- **FLW-CLONE-14** [norm] *(c) Validation.* Passes whose result is local to a strongly connected component or a cluster (P1 names within the component, P3 cycles, P4 decisions, P6 ports, FLW-CODE passes P5a to P5c per code node) run one work unit per component or cluster in canonical order; passes that are global by nature (P2 reachability from the entry, P5 fork/join dominance on the program-structure tree, P7 dominators, P9 deadlock may-analysis, the binding of ports across component borders) run on the merged graph, sequentially or as parallel *region* units of the PST whose borders are SESE regions (FLW-VAL-17). The diagnostic lists of all units are merged by the sort of FLW-DGN-01 `(line, col, rule)` and de-duplicated, so the list equals the single-clone list byte for byte. Cascade suppression (FLW-DGN-05) is applied after the merge. Diag: as cited.
- **FLW-CLONE-15** [norm] *(c) Layout.* Layout runs one work unit per *connected component* (Sugiyama phases 1 to 5 per component, FLW-LAY-01); components are packed afterwards in order of the smallest declaration index of their nodes (FLW-LAY-02), so coordinates equal the single-clone layout; a graph with one giant component is *not* split (layout of a component stays in one clone; only the crossing-minimisation sweeps may use *speculative parallel sweeps* whose winner is chosen by the lowest `(crossings, seed index)`, deterministic, and which are disabled below `10^4` nodes). Diag: none.
- **FLW-CLONE-16** [norm] *Not parallel-safe, in one list.* The following force one clone for the affected unit (they never cause a wrong result, only less parallelism): writable `life: object` `state` containers; nodes with ordered side effects or taps; `$gate` / `wait-event`, `$retry` with shared attempt counters, `$saga`, checkpoint nodes; unstructured fork/join regions, `$jump`s and irreducible SCCs; `$switch_group` (the epoch is object-global); `$ppl` regions with any residual dynamic control flow or without the `deterministic` flag; code nodes whose effect set contains `rng` without a per-item seed; and a source whose chunks cannot be separated at a boundary (a single statement larger than the chunk). Diag: lint `FLW-LINT-clone-degraded` naming the reason, or `ERR_FPE_CLONE_NOT_PARALLEL_SAFE` under `strict`.

## 14.3 Triggers and policy

```ebnf
(* ParallelPolicy, rendered here only to fix the vocabulary; the API form is library Section 7B *)
ParallelPolicy ::= "min_clones" INT "max_clones" INT "clone_theta" INT "work_unit_items" INT
                   "parallel_min_bytes" INT "parallel_min_nodes" INT "clone_mem_bytes" INT
                   "tenant_max_clones" INT "priority" ( "p0" | "p1" | "p2" ) "strict" BOOL ;
```

- **FLW-CLONE-17** [norm] *Policy fields and defaults.* `min_clones = 1`, `max_clones = min(worker count of the `$tc` pool, 64)`, `clone_theta = 8` work units, `work_unit_items = 256`, `parallel_min_bytes = 1 MiB` (the existing `parse_async` threshold, FLW-EXE class table), `parallel_min_nodes = 10^4` (the existing `*_async` threshold), `clone_mem_bytes = 64 MiB` per clone, `tenant_max_clones = 16` per `task_namespace_id`, `priority = p1`, `strict = false`; `budget_clones = min(tenant_max_clones - tenant_clones_in_use, free_vmem_budget / clone_mem_bytes)`. The absolute ceiling `clone_hard_cap = 256` per host job cannot be raised by a policy. `> **PENDING CONVENTION (R3-FLW-20)**`: the default values (the owner named the mechanism, not the numbers). Diag: `ERR_FCL_PARALLEL_POLICY_INVALID` (library: `min_clones < 1`, `min_clones > max_clones`, `max_clones > clone_hard_cap`, `clone_theta = 0`).
- **FLW-CLONE-18** [norm] *Triggers (scale up).* A job spawns beyond `min_clones` only when at least one trigger holds *and* the unit is parallel-safe: (1) **size**: the input exceeds `parallel_min_bytes` (parse, `ParseOptions`-level), the graph exceeds `parallel_min_nodes` (validate, layout, lowering), or a batch has more than `theta * work_unit_items` items; (2) **queue depth**: `depth > clone_theta` work units queued; (3) **`$tc` telemetry**: the burst derivative `dq_dt` of the job queue spikes or `ring_fill_pct >= 75 %` of its PB-FCFE ring (the host design's surge criterion) while the host `$tc` reports spare capacity (`P_os` below the giveaway threshold); (4) an explicit `run_parallel(..., min_clones = k)`. Triggers are read from lock-free EWMA counters; no trigger reads the wall clock for a decision that affects results (only for *when* to spawn). Diag: none.
- **FLW-CLONE-19** [norm] *Queues, priority and rate limiting.* Work units sit in a PB-FCFE queue: higher `priority` lane first (`p0` > `p1` > `p2`, aging rule of the governor not overridden), strict FIFO inside a lane; clones pull from the queue (work stealing between clones of the same job only, `ChaseLevWorkStealingDeque` of the fork lowering); spawn requests pass through the autonomous `$rate_limiter` (token bucket replenished by the `$intr_cycle`), so a surge cannot start more than `2^k` clones per scaling step; a throttled spawn waits in the coordinator's `scaling_up` state, never blocking a thread. Diag: none.
- **FLW-CLONE-20** [error] *Budgets and DoS protection.* (1) Per-tenant: the sum of clones of all jobs of one `task_namespace_id` never exceeds `tenant_max_clones`; (2) memory: a clone is admitted only if `clone_mem_bytes` can be reserved in the tenant's `$vmem` quota (tier order `$tier2_dram` first, `$tier3_cxl` / `$tier4_zram` on pressure), never from another tenant's quota or from space the OS owns (`E8316` stays a fatal halt); (3) input: `max_clones`, `clone_hard_cap` and the limits of Section 4.9 bound the amplification of a hostile input (a source with `10^6` tiny statements cannot make more than `max_clones` clones nor more than `max_nodes` nodes); (4) a clone's output is accounted against the job's limits before the merge allocates it. A refused spawn is not an error: the job runs with the clones it has (down to one) and records `clones_refused`; under `strict` the refusal is an error. Diag: `ERR_FPE_CLONE_BUDGET_EXCEEDED` (`FPE-E027`, only under `strict`).

## 14.4 Self-graceful degradation

- **FLW-CLONE-21** [norm] *Scale-down protocol.* When `depth <= clone_theta` and the load stays below `$clone_despawn_solo_wm` (`25 %`) for `$clone_despawn_cooldown_ms` (`500 ms`), after an idle timeout (`clone_idle_ms`, default `2000`), at the end of the job, on cancellation or under pressure (FLW-CLONE-22), the coordinator drains clones one by one: (1) the clone stops accepting new work units (its queue slot is closed); (2) it *finishes* the unit it runs or reaches the next *safepoint* (a unit boundary, or a cancellation point of FLW-CODE-52 / `$await` for a long unit) where it checkpoints the partial result of the unit; (3) it *hands off* results and any residual state (partial unit results, trace and diagnostic buffers, `life: run` containers of items in flight) to the coordinator, which merges them at their index positions; (4) it releases its `$vmem` slabs and caches (compiled-stage cache entries stay in the shared cache; per-clone arenas, latches and `$rob` slices are returned tier by tier), merges EBR ownership and returns the worker to `$clone_warm_pool` or terminates it. A drain never discards a completed unit and never reorders results. The last clone is the solo state (`scaled_down`). Diag: none.
- **FLW-CLONE-22** [norm] *OS-pressure degradation.* The coordinator subscribes to the `$tc` giveaway signal (`P_os`): when host pressure exceeds the critical threshold the job first stops *spawning*, then drains clones in reverse spawn order down to `min_clones`, and under *critical* pressure down to **one** clone running in cooperative-preemption quanta (Vetra never starves host daemons); when pressure normalises the scaling formula of FLW-CLONE-05 may spawn again after the cooldown. Degradation changes timing only. Diag: none.
- **FLW-CLONE-23** [norm] *Faults.* (1) *Clone loss* (lease revoked, `E8311` class event, crash of a worker, missing heartbeat for `clone_heartbeat_ms`, default `250`): the coordinator marks the clone `terminated` and re-queues every unit that clone had not *completed and handed off* at the head of its lane; units are **idempotent by construction** (parallel-safe regions have no ordered side effects, FLW-CLONE-10) so re-running a unit on a sibling or on the singleton path yields the same result, and a unit is retried at most `unit_retry_max` times (default `2`) before the job degrades to the synchronous fallback; (2) *catastrophic fault* (interrupt storm, uncorrectable fault, `cycle_deadlock_trapped`, divergence detected in `verify_parallel`): the coordinator freezes dispatch, cancels the clones, and re-runs the *whole remaining job* on a single clone in the deterministic synchronous fallback (lock-step topological order, FLW-EXE-12), then reports the fault; (3) a fault inside a unit's user code (an `Err` or `$panic` of a code node) is not a clone fault: it is the result of that item (FLW-PL-16) and is reported exactly as in the single-clone run. Diag: `ERR_FCL_CLONE_FAULT` (library, when retries and the fallback are both exhausted).
- **FLW-CLONE-24** [norm] *Cancellation and no result loss.* Cancelling the job's `$handle` cancels every clone cooperatively (FLW-EXE-07): clones stop at the next suspension point, run `$defer` blocks and drop `life: run` state in LIFO order, hand back what they completed, and the job completes with the cancellation error of the *lowest-index* unit that observed it (never a clone-order choice); results of completed units before the cancelled index are delivered. A job that completes normally has delivered every unit exactly once: the coordinator keeps a per-unit completion bitmap, and a unit completed twice (retry after a late result) keeps the first-merged result and discards the second after checking equality in `verify_parallel` mode. Diag: `ERR_FCL_CANCELLED_TOKEN` (`E9688`) as in FLW-EXE-07.

## 14.5 The invariant and its tests

- **FLW-CLONE-25** [norm] *Hard invariant (clone transparency).* For every job, every clone count `c` in `1..max_clones` and every schedule of spawns, drains, retries and faults, the observable result of the job is identical to the result of the single-clone run: the output **values** (bit-identical, with the `$ppl` qualification of FLW-CLONE-12), their **order** (input order), the **error choice** (when several items or units fail, the error of the lowest input index; a graph with several diagnostics yields the same sorted list), the **diagnostics order** (FLW-DGN-01 sort), the generated **text** of lowering, the IR and the content hash, and the layout coordinates (FLW-DET-04). Statistics, timing, trace clone ids and the number of clones are the only things allowed to differ. Diag: `ERR_FPE_CLONE_DIVERGENCE` (`FPE-E030`) is raised by `verify_parallel` (below) when the invariant is found broken, and is an engine bug, never an input error.
- **FLW-CLONE-26** [norm] *Why it holds (proof obligations).* (1) the partition into work units is a function of the job content, not of `c` (FLW-CLONE-08); (2) a unit's result is a pure function of the shared read-only program, the unit's input range and its private state (FLW-CLONE-02/03, parallel-safety of FLW-CLONE-10); (3) the merge is an ordered fold over unit indices; (4) any floating-point reduction across units uses a tree fixed by the *logical* shard index (FLW-CLONE-12); (5) every nondeterministic *construct* (FLW-EXE-10 list) forces one clone for its region; (6) retries are idempotent. An implementation MUST keep these six obligations as assertions of `verify_parallel`. Diag: none.
- **FLW-CLONE-27** [norm] *`verify_parallel` mode.* When enabled (`ParallelPolicy.verify = true`, always in `$test` and fuzz builds) the coordinator additionally runs the job on one clone in the synchronous path and compares the two results structurally (values byte-wise, diagnostics, order); the first difference raises `ERR_FPE_CLONE_DIVERGENCE` naming the unit and the difference. It costs `2x` and is off in production. Diag: `ERR_FPE_CLONE_DIVERGENCE`.
- **FLW-CLONE-28** [norm] *Property tests.* Properties P-CLONE-EQ (results for `c = 1, 2, 3, ..., N` equal the `c = 1` result, for parse, validate, layout, lowering and `run`, over the corpus and generated graphs), P-CLONE-FAULT (killing any clone at any safepoint, including during drain, never changes the result and never loses or duplicates a unit), P-CLONE-ORDER (retired order equals input order under random unit latencies), P-CLONE-DEGRADE (every parallel-unsafe construct of FLW-CLONE-16 gives the single-clone result with the lint), P-CLONE-CANCEL (cancellation at any time delivers the prefix of results up to the first cancelled index) and P-CLONE-BITS (the `$ppl` micro-batch reduction is bit-exact across clone counts for fixed `num_microbatches`) are listed in Section 10.4. Diag: none.

## 14.6 Observability and limits

- **FLW-CLONE-29** [norm] *Statistics.* Each job records `CloneStats {clones_spawned, clones_peak, clones_refused, clones_lost, units_total, units_retried, units_stolen, spawn_latency_ns_p50, spawn_latency_ns_p99, queue_depth_max, drain_count, degraded_reason: Option[str], speedup_estimate, merge_ns, wall_ns}` (library Section 7B) and the FSM states of both machines are visible through `FlowchartTrace`; stats are updated with relaxed atomics, never inside a result path, and never influence a result. Hook points `OnCloneSpawn`, `OnCloneDrain`, `OnCloneFault` are `COMPUTE`, lock-free and observe-only (FLW-EXE-19). Diag: none.
- **FLW-CLONE-30** [norm] *Execution classes and thread safety.* Spawning, draining, work-unit dispatch and merging are `ASYNC` (`$handle`, completion by `$intr` / `$intr_cycle`); `CloneStats` snapshots and `ParallelPolicy` validation are `COMPUTE`; the coordinator is a single logical owner of the queue (lock-free MPMC, no gate), clones never share a mutable byte except through the coordinator's merge slots (one writer per slot). No clone calls `__pipeline__` or any engine dunder. Diag: none.
- **FLW-CLONE-31** [norm] *Cost model (when it pays).* Parallel execution is chosen only above the thresholds of FLW-CLONE-18; spawn cost (a warm clone `< 50 us`, a cold clone `< 2 ms` including COW mapping) must be below `1/8` of the estimated unit time (`unit_time_ns * theta`), otherwise `target = min_clones`; the estimate is the moving average of recorded unit times. Targets of the benchmarks of Section 10.4: parse `>= 0.7 * c` speedup up to `c = 8` for sources above `64 MiB`, validate `>= 0.6 * c` for graphs with `>= 10^5` components, `$pl` batch run `>= 0.8 * c` for pure stages. Diag: none.
- **FLW-CLONE-32** [norm] *Interplay with incremental reparse and caching.* `reparse_incremental` is always single-clone for damage regions below `parallel_min_bytes` (FLW-INC-08 hot path allocates nothing); a full re-parse fallback (FLW-INC-05) may use clones; compiled-stage cache lookups and inserts are lock-free and shared by all clones; a clone never invalidates the cache. Diag: none.
