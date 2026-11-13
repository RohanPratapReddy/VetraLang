# FLOWCHART RULE BOOK: SOURCE LANGUAGES, VALIDATION, `$pl` / `$ppl` LOWERING, EXECUTION, LAYOUT AND CONFORMANCE (`FLW-*`)

- **NOTE (status)**: normative rule book of the flowchart subsystem. It is the single place where the behaviour that the [Flowchart Parser Engine](../engines/flowchart-parser-engine.md) (`flowchart-parser-engine.md`) implements and the [Standard Flowchart Library](../std/core/std-flowchart-library.md) (`$std::flowchart`, part of the standard **core** package set `std/core`) exposes is stated as numbered `MUST` / `MUST NOT` rules (`FLW-<AREA>-<nn>`), each with the diagnostic it triggers.
- **NOTE (what "will work accordingly" means)**: a flowchart that passes the rules of Sections 2-4 lowers deterministically (Section 5) into either a `$pl` / `$pipeline` microprocessor-style pipeline or a `$ppl` / `$parampipeline` differentiable pipeline, and runs under the Hyper-Async model (Section 6). A flowchart that breaks a rule is rejected with exactly the diagnostic named by the rule (Section 9); no rule is satisfied by silently repairing the input.
- **NOTE (conventions)**: all Vetra code is ` ```vetra `, grammar blocks are ` ```ebnf `, flowchart sources are shown in ` ```text ` blocks; Mermaid, Graphviz DOT, BPMN, ASL, Argo, Airflow and the ML graph formats appear only in comparison and interop tables. Standing rules honoured here: no explicit receiver parameter (the instance is `$cslf`; a chaining method returns `&$cslf`, a by-value return is `$cslf`), square-bracket generics (`Result[T, E]`, `$list[T]`), `[value; N]` array literals, `$lambda` closures, `#` comments, six `$vmem` tiers, every `$stmac` state is its own `$struct: $state_*` (`E4001`), and the hyper-async classes `ASYNC` / `COMPUTE` / `SYNC-GATE`; user flowcharts never name a dunder (the only registered Ring-0 table `__pipeline__` appears in prose).
- **NOTE (error registry)**: diagnostics use only existing variants: `FlowchartError` (`E9270..E9289`, engine Section 8.2), `FlowchartLibError` (`E9670..E9689`, library Section 8A.2), the `$ppl` family `E6001..E6005` (`DlError`) and `StmacError` (`E4001..E4017`). Where a rule needs a variant that does not exist the rule carries a `PENDING` note, the open item is logged as `R3-FLW-nn` in `/root/projects/Vetra/.dmp/.oth/round3/pending-decisions.md` and Section 1.3 defines the fallback carrier. No numeric code is invented here.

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
| `$ppl` / `$parampipeline` ([`containers-and-constants.md`](../conventions/containers-and-constants.md) 6A, [`std-dl-library.md`](../std/ml-dl/std-dl-library.md), [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md)) | differentiable pipeline over the nine parametric containers `$param $pbuf $preg $plist $pdict $pshard $pslice $parray` and `$ppl` itself; forced-static law `E6002`; gradient continuity `E6003`; lanes `E6004`/`E6005` | the data-flow, branch, shape and region rules that make a flowchart a legal `$ppl` (Section 5.3) |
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

- **FLW-SCP-04** [norm] The mode is chosen, in this order, by: the container keyword of the declaration (`$pl`/`$pipeline` -> `FullPipeline`, `$ppl`/`$parampipeline` -> `ParamPipeline`), an explicit `$mode: FlowchartMode::X;` header item, the API call (`to_pipeline` -> `FullPipeline`, `compile_parampipeline` -> `ParamPipeline`, `display()` -> `DisplayOnly`), then the dialect default (`SimpleFlow` and bare Mermaid -> `DisplayOnly`; `$flowchart` without container -> `LightweightExec`). A declared mode that contradicts the container keyword MUST be rejected. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02 variant `ERR_FPE_BAD_ANNOTATION`).

---

# 1. NOTATION

## 1.1 Rule identifiers
`FLW-<AREA>-<nn>`: `AREA` is one of `SCP` (scope), `DGN` (diagnostic carriers), `LEX` (lexing), `SYN` (native syntax), `MER` (Mermaid subset), `DOT` (Graphviz), `ANN` (annotations), `REC` (recovery), `IR` (graph IR), `KND` (node and edge kinds), `IDN` (identity and scoping), `NRM` (desugaring), `DET` (determinism), `VAL` (validation), `LIM` (limits), `PL` (`$pl` lowering), `PPL` (`$ppl` lowering), `MIX` (region mixing), `FSM` (generated `$stmac`), `EXE` (execution), `LAY` (layout), `RND` (rendering), `INC` (incremental), `INT` (interop), `CNF` (conformance). Numbers are never reused; a retired rule keeps its id with the text `RETIRED`.

## 1.2 Rule line format and severity
Every rule is one bullet: `- **FLW-AREA-nn** [severity] <statement>. Diag: <variant(s)>.` Severity tags: `[error]` the input is rejected (no IR is released for execution), `[warn]` the diagnostic is reported and processing continues, `[info]` informational, `[norm]` a normative requirement on the implementation with no input-facing diagnostic. A rule whose violation depends on the mode names the mode (`[error in FullPipeline, warn otherwise]`).

## 1.3 Diagnostic carriers
- **FLW-DGN-01** [norm] Each diagnostic is `{rule, code, symbolic, line, col, len, message, hint, related_spans}`; `rule` is the `FLW-` id, `code`/`symbolic` come from the registry variant (rendered `[E9272] FlowchartError::ERR_FPE_UNGUARDED_CYCLE` in `--json` / `--sarif`). A diagnostic list is sorted by `(line, col, rule)` and de-duplicated on `(rule, line, col)`. Diag: none.
- **FLW-DGN-02** [norm] The `FPE-E0xx` ids of engine Section 8.2 are symbolic ordinal names, never numeric codes; every `FPE-E0xx` maps to exactly the variants listed there. Diag: none.
- **FLW-DGN-03** [norm] **Fallback carrier.** A rule marked `PENDING R3-FLW-nn` names the variant that SHOULD exist. Until the registry allocates it, the engine MUST report the diagnostic with the fallback carrier `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (for a `$ppl` rule: `ERR_PPL_NON_STATIC_CONTAINER`, `E6002`) and MUST set `related_spans[0].note = "pending R3-FLW-nn"`; the `rule` field keeps the precise `FLW-` id so tooling can already distinguish the cases. Diag: none.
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
Native shape annotations are `@shape("<Mermaid bracket form>")` (for example `@shape("[Fetch]")`, `@shape("([Done])")`) or `@<short name>("label")` using a v11 short name (table below). Labels are display text: they never influence execution and never form identity (FLW-IDN-04). The table fixes the *kind* a shape implies when no explicit kind is given; execution lowering ignores the shape except where this table says so.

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
| `id{{text}}` | `hex` (`hexagon`, `prepare`) | `Hexagon` | `loop` header when it owns a `<<-`, else `process` | |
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
| `@class("a", "b")`, `@style("fill:#f9f")` | `:::a` / `classDef` | names / CSS-like text | node | display styling; no execution effect |
| `@shape("...")`, `@<short>("label")` | classic bracket / `@{ shape }` | see 2.5 | node | shape |

- **FLW-ANN-01** [error] An annotation MUST be one of the table's names with arguments of the listed types; an unknown annotation name, a wrong argument type, a `tier` outside the five tiers, a lane outside `p0 p1 p2`, a `width < 1`, or a Mermaid class with the reserved prefix `vt_` that matches no row is rejected. Annotations without the `vt_` prefix are display classes. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02 variant `ERR_FPE_BAD_ANNOTATION`).
- **FLW-ANN-02** [error] A node MUST NOT carry both `@stage` and `@ppl_stage`, nor `@stage` inside a region that is `ppl` (and vice versa) unless the region tag says otherwise (FLW-MIX-02). Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02, `ERR_FPE_REGION_MIX`).
- **FLW-ANN-03** [error] Two nodes MUST NOT declare the same stage name inside one container, and a stage name MUST be a valid Vetra string label. Diag: `ERR_FPE_DUP_NODE_ID`.
- **FLW-ANN-04** [error] `@stop_grad` and `@ppl_stage` are legal only in `ParamPipeline`; `@checkpoint` is legal in `FullPipeline` and `ParamPipeline`; `@tc` and `@stage` only in `FullPipeline` (and `@tc` in `ParamPipeline` for host-side input staging). Elsewhere the annotation is rejected in executable modes and ignored with a lint in `DisplayOnly`. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02).
- **FLW-ANN-06** [error] A node carrying `@checkpoint` or `@stop_grad` MUST be a body-less marker node (`$node: ck @checkpoint(policy: "full");`): such a node has exactly one in-edge and one out-edge, forwards its payload unchanged, and MUST NOT have a body, a label expression, input bindings or any other annotation than `@class`/`@style`. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02, `ERR_FPE_BAD_ANNOTATION`).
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
- **FLW-REC-05** [norm] The IDE-safe guarantee: for every prefix and every single-character edit of a valid unit the parser terminates in `O(n)` time and returns a graph plus diagnostics (no panic, no unbounded allocation); this is a `$fuzz` target (Section 10.5). Diag: none.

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
| `nodes[].kind` | enum | one of the 13 `NodeKind` values of Section 3.2 |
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
- **FLW-IR-05** [norm] `to_json_ir(); from_json_ir()` is the identity on the IR (round-trip invariant, Section 10.5), including `diagnostics` and `span`. Diag: none.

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

(The IR strings are `wait_event` and `stop_grad`; the hyphen is typographic.)

- **FLW-KND-01** [norm] Every node has exactly one `NodeKind`. The kind is assigned in this order: explicit native construct (`$if`, `$gate`, ...) > annotation (`@checkpoint`, `@stop_grad`, `@event`) > operator (`++>>` creates `fork`, `>>++` creates `join`) > the shape default of Section 2.5 > `process`. Diag: none.
- **FLW-KND-02** [error] Port arities of the table MUST hold after desugaring: a `decision` has one in-port and at least two out-ports (labelled, FLW-VAL-20), a `fork` has exactly one in-edge and at least two out-edges, a `join` has at least two in-edges and exactly one out-edge, a `start` has no in-edge, an `end` has no out-edge (an `end` MAY have several in-edges, which merge the arms of decisions, and `-!>` in-edges), a `checkpoint` / `stop-grad` has exactly one in and one out edge. Diag: `ERR_FPE_PORT_MISMATCH`.
- **FLW-KND-03** [error] Kind legality per region and mode: `wait-event`, `io` (other than host input staging), `error` nodes other than a terminal abort, `$switch_group`, `$mirror_node`, `-.->>` edges and `$jump` across regions are not allowed in a `ppl` region; `stop-grad` is not allowed in a `pl` region; `fork`/`join` in a `ppl` region require static arity (FLW-PPL-10). Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02 `ERR_FPE_REGION_MIX`); a `ppl` violation caused by a mutable runtime value is `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`).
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
`validate()` / `verify()` runs these passes in order; each is `COMPUTE`, `O(V + E)` unless stated, and appends diagnostics (library Section 8A.3 table, extended here): **P0** limits (4.9) -> **P1** structure and names (4.2, 4.8) -> **P2** reachability and exits (4.2) -> **P3** cycles by Tarjan SCC (4.3) -> **P4** decisions (4.4) -> **P5** forks, joins and regions (4.6) -> **P6** payload and port types (4.5) -> **P7** jumps by Lengauer-Tarjan dominators and defers (4.7) -> **P8** fork borrows (4.6) -> **P9** deadlock may-analysis (4.6) -> **P10** mode-specific passes (4.10; the `$ppl` passes of Section 5.3 run here). A pass whose prerequisite pass reported an error is skipped for the affected nodes (FLW-DGN-05).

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

- **FLW-VAL-20** [error] Every out-edge of a `decision` node MUST be labelled: it carries a guard (`-?[g]`), a boolean arm (`true`/`false`), a `case` pattern, a variant (`-@[...]`) or `else`/`default`; an unlabelled second out-edge of a node with more than one out-edge is an unlabelled decision. Labels on the out-edges of one decision MUST be pairwise distinct strings. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02, `ERR_FPE_DECISION_NOT_EXHAUSTIVE`).
- **FLW-VAL-21** [error in FullPipeline/ParamPipeline, warn otherwise] Every decision MUST be *exhaustive*: it has exactly one `else` (or `default`) arm placed last, or its arms are provably exhaustive (`$if` with `true` and `false`, `$match` over every variant of the scrutinee's enum, `Result`, `Option`, a `$switch` with `default`, a `$comptime_if` after pruning). A decision with more than one `else`, an `else` that is not last, or no `else` and no exhaustiveness proof is rejected in executable lowering modes and warned otherwise. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02, `ERR_FPE_DECISION_NOT_EXHAUSTIVE`; engine Section 4.4.1 had it as a warning in all modes: corrected).
- **FLW-VAL-22** [error] `$match` / `case` arms MUST be exhaustive over the scrutinee type (no missing variant, no unreachable pattern after a wildcard); the `$stmac`-style exhaustiveness check of the conventions applies. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02).
- **FLW-VAL-23** [norm] Guard evaluation order: the guards of one decision are evaluated in declaration order, the first true arm is taken, `else` last (the `$if/$elif/$else` chain semantics). Guards MAY overlap; the validator emits the lint `FLW-LINT-overlapping-guards` when it can prove overlap with the constant-range analysis. Diag: none (lint).
- **FLW-VAL-24** [error] Guards MUST be pure (FLW-SYN-05) and total (they cannot raise: a guard that can `$panic` is rejected in `FullPipeline`/`ParamPipeline` unless wrapped in a `$try`). Diag: `ERR_STMAC_IMPURE_GUARD` (`E4004`).
- **FLW-VAL-24a** [error] All arms of a decision MUST converge to compatible types: for each merge point the out types of the arms unify (FLW-VAL-25), the same rule as `$switch_group` variant convergence. Diag: `ERR_FPE_VARIANT_DIVERGENCE` for `$variant` arms (`FPE-E007`), `ERR_FPE_PORT_MISMATCH` for other decisions.

## 4.5 Payload and port types

- **FLW-VAL-25** [error] Along every control edge `u -> v` the out type of `u` MUST be a subtype of the in type of `v` (`OutT_u <: InT_v`), including `ErrorDetour` edges (the edge carries the error value) and `$switch_group` variant exits. Ownership MUST be respected: an `$own` payload is moved exactly once (a second consumer, including a second branch of a fork, is an error unless the payload is `$ref`/`Copy`), a `$ref` payload outlives its consumers, a `$mut_ref` payload has exactly one active holder at a time. At a *join* the payload is the tuple of the branch results in fork order (branch index order), not completion order. At a *merge* of a decision the arms' out types unify to the least upper bound. Diag: `ERR_FPE_PORT_MISMATCH` (`FPE-E006`).
- **FLW-VAL-25a** [norm] Unbound stubs have port type `Any`, which unifies with everything, but lowering to `FullPipeline`/`ParamPipeline` requires every stub to be bound (FLW-MER-08); inside `ParamPipeline` a node whose out port is `Any` cannot be proven differentiable and is rejected. Diag: `ERR_FCL_BIND_MISSING` / `ERR_PPL_GRADIENT_PATH_CUT` (`E6003`).

## 4.6 Forks, joins, regions

- **FLW-VAL-15** [error] Every `fork` MUST have exactly one matching `join` and every `join` exactly one matching `fork`. Fork `F` and join `J` match iff `F` dominates `J`, `J` post-dominates `F`, the sets of nodes on the branches from `F` to `J` are pairwise disjoint (no edge crosses between two branches before `J`), and the region `F..J` is entered only through `F` and left only through `J` (SESE). Branches MUST NOT jump out of the region except through a fault edge handled inside the region or a `$jump` whose unwind is verified (FLW-VAL-28). Nesting is by containment: matching is the innermost-first stack discipline of the written order. Diag: `ERR_FPE_DEADLOCK` as fallback carrier (PENDING R3-FLW-02, `ERR_FPE_FORK_JOIN_MISMATCH`).
- **FLW-VAL-16** [error] *Join arity.* The in-arity of a join equals the out-arity of its fork, except that `$join(quorum k)` and `$join(any)`/`first_ok` fire earlier (`1 <= k <= arity`; `k = arity` equals `all`). A quorum `k` outside `1..arity` is rejected. Cancelled branches of an early-firing join run their `$defer` blocks and release their borrows before the join's successor starts. Diag: `ERR_FPE_DEADLOCK` as fallback carrier (PENDING R3-FLW-02, `ERR_FPE_FORK_JOIN_MISMATCH`).
- **FLW-VAL-17** [norm] *Structured vs unstructured regions.* The graph is decomposed into a tree of SESE regions by the standard program-structure-tree algorithm (O(E) via cycle equivalence). A region is *structured* if it is a sequence, a decision with its merge, a fork with its join, a loop (single header, single exit), or a try region; otherwise it is *unstructured* (a cross edge between two branches, an irreducible SCC, a jump across regions, a join fed from outside its fork). Executable lowering requires a fully structured graph except for `$jump`s, which are lowered by trampolines (FLW-PL-14). `DisplayOnly` accepts unstructured regions. Diag: `ERR_FPE_UNGUARDED_CYCLE` (irreducible loop), `ERR_FPE_DEADLOCK` as fallback carrier for a join fed from outside (PENDING R3-FLW-02).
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
- **FLW-PL-03** [norm] The result is *semantically equivalent* to the IR interpreted by the `LightweightExec` VM: for every input, a lowered pipeline produces the same retired results in the same order as the interpreted graph (Section 10.5, property P-EQ). Fusion, latch insertion, unrolling and predication are transformations that preserve this equivalence; none may reorder observable effects of nodes connected by a control path. Diag: none.

## 5.2 Lowering to `$pl` / `$pipeline`

The container header follows the canonical form of [`std-routines-library.md`](../std/core/std-routines-library.md) Section 6; the compact form `$pl: Name ($mode: $serial, $topology: $SIME, $tc: "name") { $stage: X ($routine: $pico_routine) -> T; ... }` used by the engine's own compiler pipeline (engine Section 9) and by `strings-and-encoding.md` Section 6 is an equivalent spelling (`$mode` = `$pipelining`, `$topology` = `$threading`, `$tc` = the `$tc:` header line): both parse to the same container, the lowering emits the canonical form.

### 5.2.1 Header selection
- **FLW-PL-04** [norm] *Stage boundaries.* A `start` or `end` node that has no body and no binding is a *marker*: it produces no stage (`start` names the item source, `end` the retire point); with a body or binding it is an ordinary stage node. A node starts its own stage (is never fused into its predecessor) when it is: the entry; a `decision`, `fork`, `join`, `loop`, `wait-event`, `io`, `error`, `checkpoint` or `subroutine` (non-inlined) node; the target of a `Thick`, `Dotted`, `EventCircle`, `FaultCross` or `ErrorDetour` edge; annotated with `@stage`, `@tc` (with a lane different from its predecessor's) or `@checkpoint`; a cluster entry whose cluster is an isolated scope; or the first node after a `$defer` scope boundary. Diag: none.
- **FLW-PL-05** [norm] *Fusion rules* (applied when `PlOptions.fuse`). Two consecutive `process` nodes `u -> v` fuse into one stage iff all hold: F1 `u` has out-degree 1 and `v` has in-degree 1 over control edges; F2 the edge is `Standard`; F3 neither node is a stage boundary under FLW-PL-04 (`v` is not a boundary *by itself*; `u` MAY be one); F4 both are in the same region and the same `$tc` lane; F5 no fault edge leaves from the middle (the fused stage has one landing pad, so a `-!>` on `u` that targets something other than the fused stage's own handler blocks fusion); F6 the fused chain has at most `fuse_max_nodes` nodes. The fused body is the bodies in chain order (the payload between them becomes a local); ports are `in(u)` and `out(v)`; the stage name is the first id, `fused_from` lists all ids. A pure `decision` guard is evaluated inside the stage that precedes it when F1/F2/F4 hold (*guard fusion*): the branch dispatch itself remains a boundary. Diag: none.
- **FLW-PL-06** [norm] *Tier assignment.* Each stage gets the smallest routine tier able to run its body: `$pico_routine` (no stack, no allocation, `$tier0_cache` scratch), `$nano_routine`, `$micro_routine` (256-byte frame), `$routine`; plain `$fn` for a body that is inlined into the caller. A body that allocates, awaits, or calls a `$routine` needs at least `$routine`; a body with an `$await` is always `$routine`. `@stage(tier: t)` overrides downward only if the body fits, otherwise the annotation is rejected. A fused stage takes the maximum tier of its parts in the order `fn < pico < nano < micro < routine`. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02) for a tier override the body does not fit.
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
- **FLW-PL-22** [norm] *`$tc` pacing.* The container references one `$tc` governor: the name from the `$tc` header item, else the default `"tc_default_bulk"`; the emitted line is `$tc: "<name>" ($p0 <- [stage names]; $p1 <- [...]; $p2 <- [...]);` (lanes with no stage are omitted; with no lane annotation at all the line is the plain `$tc: "<name>";` of the conventions). Items enter the governor's lanes by priority: `Thick` edges and `@tc(p0)` go to `$p0` (hazard-recovery / bypass ring, served first), the default is `$p1`, and `@tc(p2)` marks bulk work; the aging rule of the governor (a `$p2` item older than `4 * preempt_quantum_us` is promoted) is not overridden. Watermarks and `@tc(... high:, low:)` configure back-pressure (FLW-PL-11). Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02) for a lane or governor that does not exist.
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
- **FLW-PL-29** [norm] *Join -> barrier.* A `join` lowers to a *gather stage* with a per-item arrival mask in `$tier0_cache`: `WaitAll` fires when all `k` bits are set, `WaitQuorum(k)` at `k` bits, `WaitAnyRace` at the first bit, `WaitFirstN(1)`/`first_ok` at the first `Ok`; early firing cancels the remaining branches (`$handle` cancellation; their `$defer` blocks run, their borrows are released before the join's successor starts). The join's payload is the tuple of branch results in branch-index order, absent entries `None` for cancelled branches; commit through the `$rob` happens in fork order. Diag: `ERR_FPE_DEADLOCK` (fallback carrier of the fork/join mismatch, FLW-VAL-15).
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
- **FLW-PPL-16** [error] *Forbidden in `$ppl`:* `wait-event`, `io` (except host input staging stages), `$retry`/`$saga`/`$dlq`, `$switch_group` (its runtime topology swap breaks the static graph; choose the variant with `$comptime_if`), `$mirror_node` and `-.->>` edges that write state, and error edges other than a terminal abort that fails the training step (`ERR_DL_STEP_CANCELLED`, `E6027`, rolls the step back to the last committed state). Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02, `ERR_FPE_REGION_MIX`), `ERR_PPL_NON_STATIC_CONTAINER` when the construct reads mutable state.

### 5.3.4 Lanes, scheduling and emitted structure
- **FLW-PPL-17** [error] *Lanes.* Every node of a hybrid `$ppl` belongs to exactly one lane: `dl::*` (differentiable, `$param`/`$pbuf`/`$preg`), `ml::*` (pre-fitted, frozen `$static` host state, read-only, excluded from `named_parameters()` and from the optimizer), or `bridge::*` (`StraightThrough`, `GumbelSoftmaxRouter`, `ParametricLift`, `FeatureConditionerStopGrad`). A value flowing from an `ml::*` node into a `dl::*` node MUST pass through an explicit `bridge::*` node. An `ml::*` estimator that is unfitted (`$state_ml_unfitted`) or not frozen (`FreezePipelineForPpl` / `FrozenEstimator`), or a `.fit()` call inside a node, is rejected. Diag: `ERR_PPL_UNFROZEN_ML_ESTIMATOR` (`E6005`, `FPE-E011`); a missing bridge is `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`).
- **FLW-PPL-18** [error] *Collision.* The sets of expert slot ranges, `$std::ml::Pipeline` step names, `$pdict` keys and schedulers of the `ml::*`, `dl::*` and `bridge::*` lanes MUST be pairwise disjoint (the offset table `ml_static_slots` + `dl_param_slots` of the `$ppl` container is checked for overlap). A flowchart that routes tokens to experts of both lanes MUST allocate disjoint ranges (for example `ml::*` slots `[0, 2)`, `dl::*` slots `[2, 10)`). Diag: `ERR_PPL_ML_DL_LANE_COLLISION` (`E6004`, `FPE-E010`).
- **FLW-PPL-19** [norm] *Schedule.* `PplLoweringConfig` selects `pipeline_schedule` in `gpipe`, `1f1b` (default), `interleaved_1f1b`, `zero_bubble` and `num_microbatches` (default 8). The stages of the pipeline-parallel partition are the `@ppl_stage` boundaries (FLW-PPL-20); without any annotation the whole forward graph is one stage. A schedule needs `num_microbatches >= number of stages`; otherwise the lowering warns (`FLW-LINT-bubble`) and continues. Diag: none.
- **FLW-PPL-20** [norm] *Stage partition.* `@ppl_stage("name")` starts a new pipeline-parallel stage at that node; every node belongs to the stage of the nearest preceding annotated node on the canonical topological order; a stage boundary MUST NOT cut a join from its fork (the fork/join region lies in one stage unless it is explicitly staged inside every branch). Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02) for a boundary inside a SESE fork/join region.
- **FLW-PPL-21** [norm] *Backward pairing.* Each forward stage is paired with its adjoint VJP kernel by the `$ppl` driver (WUBE engine); boundary activations are stored in `$preg` / `$parray`, MoE sparse routing gradients in `$pslice`, KV/RMSNorm/RoPE state in `$pbuf`, sharded parameters in `$pshard`; `activation_checkpointing` follows FLW-PPL-14. The flowchart lowering emits only forward stages and the checkpoint/stop-grad markers; the adjoint is derived, never written by the user. Diag: none.
- **FLW-PPL-22** [norm] The generated container satisfies `PplPipelineHandle::assert_all_non_param_static()` (true by FLW-PPL-02), `parameters()` lists every `$param` of the graph exactly once in canonical node order, and `buffers()` every `$pbuf`; both orders are deterministic (FLW-DET-05). Diag: none.
- **FLW-PPL-23** [norm] Lowering order and idempotence: the three Stage 5d passes run in the fixed order of this section, a failure of a pass stops lowering (later passes still report diagnostics unrelated to the failed pass), and lowering twice gives identical output. Diag: as cited.

## 5.4 Mixing `$pl` and `$ppl` regions
- **FLW-MIX-01** [norm] *Region assignment.* Every node has region `pl` or `ppl` (or `none` in `DisplayOnly`): explicit `@region(...)` on the node > the innermost enclosing cluster with a region tag > the container keyword of the declaration. A cluster tagged `@region(ppl)` inside a `$pl` container (or vice versa) is a *mixed* graph. Diag: none.
- **FLW-MIX-02** [error] A mixed graph is legal only in these forms: (a) a `$pl` whose stage is an *embedded `$ppl`* region: a cluster tagged `ppl` that is lowered as a separate `$ppl` container and referenced as one stage (a `subroutine` node bound to the `$ppl` handle) of the enclosing `$pl`, for example an ETL pipeline feeding a training step; (b) a `$ppl` whose host-side input staging stages are `io` nodes. Any other interleaving of `pl` and `ppl` nodes (a `$pl` stage in the middle of the differentiable path, a `ppl` node inside a `$pl` loop body, a back edge crossing the boundary) is rejected. Diag: `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (PENDING R3-FLW-02, `ERR_FPE_REGION_MIX`).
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

# 6. EXECUTION SEMANTICS UNDER HYPER-ASYNC

## 6.1 Execution classes

| Operation | Class | Rationale |
| :--- | :--- | :--- |
| `parse`, `verify`, `lower_pl`, `lower_ppl`, all `to_*` writers, `validate()`, `reparse_incremental` | `COMPUTE` | pure, never parks a routine; yields every 4096 nodes |
| `parse_async` / `parse_stream` above `1 MiB`, `layout_async`, `lower_*_async` above `10^4` nodes, `load_mmd_file` | `ASYNC` (`$handle[T]`, completion through `$intr`/`$intr_cycle`) | large work is chunked over the `$tc` worker pool and cancellable |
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
- **FLW-EXE-14** [norm] *Snapshot content.* A `checkpoint` node (or `$gate` park) snapshots, in this order: the graph content hash (FLW-DET-03), the control position (node id and loop iteration counters), the token payload (serialised with the model-format library), the mutable `$pass` containers named by the node's resume set (`$own`/`$mut_ref` bindings; `$ref` and `$static` bindings are re-bound by name), `join` arrival masks of the enclosing regions, the active `$switch_group` epoch and variant, the `$retry` attempt counters and the pending `$saga` cursor. The snapshot is written to the tier named by `@checkpoint(to: ...)` (default `$tier5_storage`, a `.vsm`/`.vpl` blob) and is *atomic*: the previous snapshot stays valid until the new one is durable (strict durability fence, the only gate involved). Diag: PENDING R3-FLW-04 (`ERR_FCL_CHECKPOINT_MISMATCH` for resume); write failures use the storage library's diagnostics.
- **FLW-EXE-15** [error] *Resume.* `resume` re-enters the flowchart at the node *after* the checkpoint with the restored payload and state. It MUST refuse a snapshot whose graph content hash differs from the loaded graph, whose version is unknown, or whose resume set cannot be re-bound. Nodes before the checkpoint are not re-executed; a node after it that is not `@idempotent` MUST NOT run twice for one snapshot. Diag: `ERR_FCL_JSON_IR_VERSION` (`E9682`, version) / PENDING R3-FLW-04 (`ERR_FCL_CHECKPOINT_MISMATCH`, fallback carrier `ERR_FCL_INTERNAL`).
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
- **FLW-INC-08** [norm] Cost target: `O(damage + affected_SCC_size + affected_layers)`, `< 0.4 ms` for a single-node edit on a 5,000-node graph, no heap allocation on the hot path (arena reuse). Diag: none.

---

# 9. DIAGNOSTICS TABLE

The table is generated from the rules of Sections 1-8: every rule with an input-facing diagnostic appears once per variant it may raise. Severity `E` = error, `W` = warning, `C` = condition-dependent (see the rule). `PENDING` variants are not yet in the registry (Section 12); the table shows the fallback carrier actually emitted (FLW-DGN-03).

| Rule | Sev | Variant | Code | Note |
| :--- | :-: | :--- | :-: | :--- |
| `FLW-SCP-04` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_BAD_ANNOTATION` (R3-FLW-02) |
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
| `FLW-ANN-01` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_BAD_ANNOTATION` (R3-FLW-02) |
| `FLW-ANN-02` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_REGION_MIX` (R3-FLW-02) |
| `FLW-ANN-03` | E | `ERR_FPE_DUP_NODE_ID` | `E9277` |  |
| `FLW-ANN-04` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-ANN-06` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_BAD_ANNOTATION` (R3-FLW-02) |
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
| `FLW-KND-03` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_REGION_MIX` (R3-FLW-02) |
| `FLW-KND-03` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | fallback carrier; pending `ERR_FPE_REGION_MIX` (R3-FLW-02) |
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
| `FLW-VAL-20` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_DECISION_NOT_EXHAUSTIVE` (R3-FLW-02) |
| `FLW-VAL-21` | C | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_DECISION_NOT_EXHAUSTIVE` (R3-FLW-02) |
| `FLW-VAL-22` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-VAL-24` | E | `ERR_STMAC_IMPURE_GUARD` | `E4004` |  |
| `FLW-VAL-24a` | E | `ERR_FPE_VARIANT_DIVERGENCE` | `E9276` |  |
| `FLW-VAL-24a` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-VAL-25` | E | `ERR_FPE_PORT_MISMATCH` | `E9275` |  |
| `FLW-VAL-25a` | N | `ERR_FCL_BIND_MISSING` | `E9677` |  |
| `FLW-VAL-25a` | N | `ERR_PPL_GRADIENT_PATH_CUT` | `E6003` |  |
| `FLW-VAL-15` | E | `ERR_FPE_DEADLOCK` | `E9285` | fallback carrier; pending `ERR_FPE_FORK_JOIN_MISMATCH` (R3-FLW-02) |
| `FLW-VAL-16` | E | `ERR_FPE_DEADLOCK` | `E9285` | fallback carrier; pending `ERR_FPE_FORK_JOIN_MISMATCH` (R3-FLW-02) |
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
| `FLW-PPL-16` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_REGION_MIX` (R3-FLW-02) |
| `FLW-PPL-16` | E | `ERR_PPL_NON_STATIC_CONTAINER` | `E6002` | fallback carrier; pending `ERR_FPE_REGION_MIX` (R3-FLW-02) |
| `FLW-PPL-17` | E | `ERR_PPL_UNFROZEN_ML_ESTIMATOR` | `E6005` |  |
| `FLW-PPL-17` | E | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` |  |
| `FLW-PPL-18` | E | `ERR_PPL_ML_DL_LANE_COLLISION` | `E6004` |  |
| `FLW-PPL-20` | N | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` |  |
| `FLW-MIX-02` | E | `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` | `E9287` | fallback carrier; pending `ERR_FPE_REGION_MIX` (R3-FLW-02) |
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
| `FLW-EXE-14` | N | `ERR_FCL_CHECKPOINT_MISMATCH` | PENDING | PENDING R3-FLW-04 |
| `FLW-EXE-15` | E | `ERR_FCL_JSON_IR_VERSION` | `E9682` | fallback carrier; pending `ERR_FCL_CHECKPOINT_MISMATCH` (R3-FLW-04) |
| `FLW-EXE-15` | E | `ERR_FCL_INTERNAL` | `E9689` | fallback carrier; pending `ERR_FCL_CHECKPOINT_MISMATCH` (R3-FLW-04) |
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

Variant -> code reference (all existing variants; no code is invented here):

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
error[E9287] FlowchartError::ERR_FPE_UNSUPPORTED_DIALECT_FEATURE FLW-VAL-21 at 2:5: decision "p" has no else arm and no exhaustiveness proof (pending R3-FLW-02: ERR_FPE_DECISION_NOT_EXHAUSTIVE)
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
error[E9285] FlowchartError::ERR_FPE_DEADLOCK (FPE-E013) FLW-VAL-16 at 2:36: $join(quorum 3) can never fire: fork_0 has arity 2 (pending R3-FLW-02: ERR_FPE_FORK_JOIN_MISMATCH)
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
error[E9287] FlowchartError::ERR_FPE_UNSUPPORTED_DIALECT_FEATURE FLW-ANN-04 at 3:5: @stop_grad is legal only in ParamPipeline (pending R3-FLW-02: ERR_FPE_BAD_ANNOTATION)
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

> **PENDING CONVENTION (R3-FLW-02)**: new `FlowchartError` variants (the band `E9270..E9289` is full: 20 of 20 slots): `ERR_FPE_DECISION_NOT_EXHAUSTIVE` (FLW-VAL-20..22), `ERR_FPE_FORK_JOIN_MISMATCH` (FLW-VAL-15..17), `ERR_FPE_BAD_ANNOTATION` (FLW-SCP-04, FLW-ANN-01..06, FLW-PL-06, FLW-PL-22), `ERR_FPE_REGION_MIX` (FLW-ANN-02, FLW-KND-03, FLW-PPL-16, FLW-MIX-02, FLW-PPL-20). Needs a registry decision: extend the band (a neighbouring free slice) or re-use existing variants permanently. Until then every such diagnostic carries the fallback `ERR_FPE_UNSUPPORTED_DIALECT_FEATURE` (FLW-DGN-03), `ERR_FPE_DEADLOCK` for fork/join mismatch.

> **PENDING CONVENTION (R3-FLW-03)**: a `DlError` member `ERR_PPL_DYNAMIC_CONTROL_FLOW` (next free slot after `E6029`, inside `E6001..E6099`) for data-dependent shapes or control flow in a `ppl` region that is neither a static prune nor a static predication (FLW-PPL-09, FLW-PPL-11). Until then the fallback is `ERR_PPL_NON_STATIC_CONTAINER` (`E6002`).

> **PENDING CONVENTION (R3-FLW-04)**: a `FlowchartLibError` member `ERR_FCL_CHECKPOINT_MISMATCH` (snapshot graph hash, version or resume set does not match the loaded graph; FLW-EXE-14, FLW-EXE-15); the band `E9670..E9689` is full (20 of 20). Until then the fallback is `ERR_FCL_JSON_IR_VERSION` for version errors and `ERR_FCL_INTERNAL` for the others (never used for malformed input, FLW-IR-01).

> **PENDING CONVENTION (R3-FLW-05)**: the native operators `-::-` (undirected structural edge) and `<=>>` (thick bidirectional edge) appear in the library's collision table but not in the engine's token list; this rule book defines them (Section 2.4). Confirm the semantics (layout-only association, and a bounded thick cycle pair) or drop them from the library table.

> **PENDING CONVENTION (R3-FLW-06)**: two spellings of the `$pl` header exist in the conventions: the canonical `($name <- ...; $threading <- ...; $pipelining <- ...; $issue_width <- ...)` with `$stage: "N" <- $routine:"f"() |> $latch[...]`, and the compact `$pl: Name ($mode: ..., $topology: ..., $tc: ...)` with `$stage: Name ($routine: ...) -> T;` (engine Section 9, `strings-and-encoding.md` Section 6). This rule book accepts both and emits the canonical one. Confirm whether the compact form should be retired from the conventions.

> **PENDING CONVENTION (R3-FLW-07)**: whether `checkpoint` and `stop-grad` nodes should be keywords (`$checkpoint:`, `$stop_grad:`) instead of the body-less marker annotations of FLW-ANN-06. The annotation spelling was chosen to avoid adding keywords to the conventions.

> **PENDING CONVENTION (R3-FLW-08)**: DOT, PlantUML, D2 and draw.io are export-only (FLW-DOT-01, Section 11); confirm that no importer is wanted (DOT has no flowchart semantics), or specify a restricted DOT-subset importer.

> **PENDING CONVENTION (R3-FLW-09)**: the default `max_label_bytes` is `64 KiB` in the engine and was `4096` in the library; this rule book fixes `64 KiB` for both (FLW-LIM-02) and the library is corrected. Confirm, or choose a smaller shared default for untrusted-input services (Mermaid's own limit is `50_000` characters per diagram).

Further questions that do not need a registry decision are answered in the text: the join policy words versus `JoinMode` (FLW-SYN-06), the join result order (FLW-VAL-25), `first_ok` (`WaitFirstN(1)` over `Ok` branches), the layout fallback trigger (FLW-LAY-03), and the engine/library naming differences (`ExecutablePipeline` is `FullPipeline`, the engine IR `forward` edge kind is `standard`).
