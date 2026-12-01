# VDK: DOCUMENTATION, FORMATTING, LINT, RULE BOOKS & CODE-GENERATION TOOLS (`vetra doc`, `fmt`, `lint`, `check`, `translate`, templates)

- **NOTE**: This file covers the VDK tools that keep source code and documentation consistent and that generate code: the static auditor (`vetra check`), the formatter, the linter, the documentation generator and doctests, the explanation catalogue, the rule books that define two embedded languages (flowcharts and regular expressions), the translator for foreign code, compile-time generation (decorators, `$comptime`, derives), project templates, and the generators the repository itself uses. The normative documents are Section 3.3 and 3.5 of [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md), the conventions ([`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md), [`../../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md), [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md), [`../../conventions/oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md)), the two rule books [`../../others/flowchart-rules.md`](../../others/flowchart-rules.md) and [`../../others/regex-rules.md`](../../others/regex-rules.md), and the engines [`../../engines/flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md), [`../../engines/regex-parser-engine.md`](../../engines/regex-parser-engine.md), [`../../engines/translational-engine.md`](../../engines/translational-engine.md). This file **cross-references and does not redefine** them.
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/`; **DOCUMENTED** = specified, not built (`vetra/cli/src/cmd_audit` does not exist; the audit parts of `vetra/std/devtools` are plan 7 wave W8); **PLATFORM** = defined by this set; **PENDING CONVENTION** = a proposal marked in the sources (`R2-...`) or here (`R6-VDK-nn`).
- **NOTE (rules)**: the language-rule statements below are summaries with the owning document named; generated documents and rule tables are data, never hand-edited.
- **NOTE (JDK mapping)**: `vetra doc` to `javadoc`; `vetra fmt` to `google-java-format`; `vetra lint` to Checkstyle and SpotBugs; `vetra check` to `javac -proc:none`; `vetra translate` to a source converter; templates to Maven archetypes; decorators and `$comptime` to annotation processing.

## Table of Contents

1. [Tool Overview](#1-tool-overview)
2. [`vetra check`: The Static Auditor](#2-vetra-check-the-static-auditor)
3. [`vetra fmt`: The Formatter](#3-vetra-fmt-the-formatter)
4. [`vetra lint`: The Linter](#4-vetra-lint-the-linter)
5. [Fix-Its and Machine-Applicable Suggestions](#5-fix-its-and-machine-applicable-suggestions)
6. [`vetra explain` and the Diagnostic Catalogue](#6-vetra-explain-and-the-diagnostic-catalogue)
7. [`vetra doc`: Documentation Generator and Doctests](#7-vetra-doc-documentation-generator-and-doctests)
8. [The Rule Books as Tooling](#8-the-rule-books-as-tooling)
9. [Flowchart Tooling](#9-flowchart-tooling)
10. [Regular-Expression Tooling](#10-regular-expression-tooling)
11. [Compile-Time Code Generation](#11-compile-time-code-generation)
12. [`vetra translate`: Foreign Code to Vetra](#12-vetra-translate-foreign-code-to-vetra)
13. [Project Templates and Scaffolding](#13-project-templates-and-scaffolding)
14. [Generators in the Repository](#14-generators-in-the-repository)
15. [Documentation Rules for Platform Documents](#15-documentation-rules-for-platform-documents)
16. [Editor-Facing Outputs](#16-editor-facing-outputs)
17. [Exit Statuses and Diagnostics](#17-exit-statuses-and-diagnostics)
18. [Implemented Versus Design](#18-implemented-versus-design)
19. [Testing These Tools](#19-testing-these-tools)
20. [Pending Conventions](#20-pending-conventions)
21. [Cross-Links](#21-cross-links)

---

# 1. Tool Overview

| Tool | Role | Reads | Writes | Status |
| :--- | :--- | :--- | :--- | :-: |
| `vetra check` | front end plus borrow check, no code generation; the audits of Section 2 | sources, manifest | diagnostics | DOCUMENTED |
| `vetra fmt` | canonical formatter | sources | sources or a diff | IMPLEMENTED as the tool `vfmt` (`vetra/vdk/tools/vfmt`, [`21-vetra-fmt-formatter-specification.md`](21-vetra-fmt-formatter-specification.md)), which is what `vetra fmt` runs |
| `vetra lint` | static linter with levels | sources | diagnostics | DOCUMENTED |
| `vetra doc` | API documentation, doctests | docstrings, `$export` surfaces | `target/doc` | DOCUMENTED |
| `vetra explain <code>` | long text of a diagnostic | built-in catalogue | stdout | DOCUMENTED |
| `vetra translate` | foreign source to `.vtra` | C, C++, Rust, Go, CUDA, Python | `.vtra`, report | DOCUMENTED |
| `vetra cache` | translation cache management | `.cache/$translate` | | DOCUMENTED |
| `vetra new`, `init` | scaffold from templates | `share/templates` | project | DOCUMENTED |
| `vetra completions` | shell completion scripts | `CommandSpec` | script | DOCUMENTED |
| flowchart compile and render | `$std::flowchart` and the parser engine | flowchart sources | `$pl`, `$ppl`, IR, layout | DOCUMENTED |
| regex compile | `$std::regex` and the regex engine | patterns | automata | DOCUMENTED |
| compile-time generation | decorators, `$comptime`, `$@derive` | items | items | DOCUMENTED |
| repository generators | `gen_isa.sh`, `gen_messages.sh`, `generate_templates.sh`, `amalgam.sh`, `extract_*.sh` | tables | `.vtra` parts | IMPLEMENTED |
| repository doc tooling | `check_layout.sh`, `cover.sh`, `doc_examples.sh`, `doc_sections.awk`, `doc_exports.awk` | docs, tree | reports | IMPLEMENTED |

The same diagnostics sink serves every tool: `--error-format=human|short|json|sarif`, `--json`, `--sarif`; the JSON Lines record and the SARIF mapping are in [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) Section 13.

---

# 2. `vetra check`: The Static Auditor

```text
vetra check [--all] [--package=<m>...] [--exclude=<m>...] [--strict-phase0] [--strict-stmac]
            [--emit-diagnostics=<path>] [--fix] [--allow-dirty]
```

`vetra check` runs the lexer, the parser and the audits below without emitting machine code. Parity: `cargo check`, `cc -fsyntax-only`, `mypy`, `javac -proc:none`. On incomplete code it still returns a tree, so diagnostics are produced for the whole file ("resilient parsing").

| Audit | Codes | Rule |
| :--- | :--- | :--- |
| Phase-0 dunder width and registry | `E0801`..`E0808` | `__xxx__` controls are Phase-0 only, with the 12, 28, 60-character bit-width law (`E0806`), a closed registry (`E0804`, `E0805`), legacy dunder ban (`E0807`), and a scope ban inside `$fn`, `$cls`, `$struct`, `$trait`, `$stmac`, `$export` and expressions (`E0808`) |
| class anti-dunder | `E0809`, `E0810` | `$_` and `_$` audit |
| state machines | `E4001` | every `$stmac` state must be an individual `$struct: $state_*` |
| exports | `ERR_MOD_501`, `WARN_MOD_401` | exporting a `__*` symbol halts; a `_*` symbol warns |
| legacy spellings | `E0811` | `ret`, `yld`, `yield`, `$return:` |
| unterminated constructs | `E0812`, `E0813` | unterminated `/? ?/` comment, unterminated triple-quote string |
| engine dunders | `E0814` | missing `__pipeline__` engine dunder |
| error bands | `E1100`..`E1119` | the error-band audit of the registry |
| borrow checking | `E0382` | use after move, with `E0502` (aliasing xor mutability) and lifetime errors in the registry |
| strict options | | `--strict-phase0` additionally rejects `__xxx__` anywhere in user code; `--strict-stmac` tightens `$stmac` structure rules |

`--fix` applies **only machine-applicable fix-its** (for example `E0811`, `ret` to `$ret`) and refuses a dirty working tree unless `--allow-dirty` (`ERR_CLI_DIRTY_TREE_REFUSED`, `E1-923000011`, exit `2`). Exit: `0`, `1`, `2`. `vetra check --verify-scaffolding` (named by plan 7 and the scaffolding document) validates the repository layout against the scaffolding tables; the implemented equivalent is `tests/tools/check_layout.sh` (Section 14). `vetra make` can require a pre-gate with `$mk_verify: true` (`ERR_MK_008` on failure).

---

# 3. `vetra fmt`: The Formatter

```text
vetra fmt [--check] [--write] [--stdin] [--emit=files|stdout|diff] [--config=<path>] [--files=<glob>...]
```

| Property | Rule |
| :--- | :--- |
| style | canonical `$xxx` style: 4-space indent (`fmt.indent` must stay `4` for the canonical `$release` gate), semicolon and brace alignment, sorted `$import` and `$export` entries |
| idempotent | `fmt(fmt(x)) == fmt(x)` |
| comments | `#` and `/? ?/` comments are never reflowed; docstring bodies (`'''`, `"""`) are byte identical |
| interpolation | text inside `f"..."` braces is untouched except whitespace around the expression |
| braces | braces are mandatory for all statement bodies in canonical form; the formatter inserts them (`conditional,control-and-loops.md`) |
| deprecated spellings | rewritten (with `vetra explain E0811`) |
| `--check` | prints a unified diff and exits `9` if any file would change |
| dirty tree | `--fix`-style rewrites refuse a dirty tree without `--allow-dirty` |

Parity: `rustfmt --check`, `black --check`, `clang-format --dry-run -Werror`, `google-java-format`. The formatter's style rules beyond the table are not collected in one convention document; the conventions state individual rules (statement termination, keyword case, `$` sigils, line continuation). The single formatter specification (R6-VDK-17) is now [`21-vetra-fmt-formatter-specification.md`](21-vetra-fmt-formatter-specification.md) (DESIGN; identity `vfmt::0:0:0`); the documentation-output layout stays **PENDING CONVENTION (R6-VDK-17)**.

**Formatter identity (`fmt_ident`, decided: `vfmt::0:0:0`, R10-DCV-02 and R14-DCV2-04; the rules and the meaning of the numbers are in [`21-vetra-fmt-formatter-specification.md`](21-vetra-fmt-formatter-specification.md) Section 12).** The recoverable-bytecode set ([`../dcvbf/4-round-trip-fidelity-levels.md`](../dcvbf/4-round-trip-fidelity-levels.md)) can only claim the round-trip levels `canonical` and `byte_identical` if the canonical formatter is a **frozen, versioned function**: a back-conversion recomputes `fmt(source_text)` and compares hashes, so the formatter that wrote the module and the one that decompiles it must be the same. `vetra fmt` therefore needs (design, DESIGN status): (1) a **formatter version identity** string `fmt_ident`, printed by `vetra fmt --print-ident` and reported in the `--json` record of every run (key `fmt_ident`); (2) frozen output rules per identity, with a conformance suite whose cases are identical for every implementation of an identity; (3) an option `--ident=<fmt_ident>` that selects an older frozen identity or fails with `ERR_DCV_FORMATTER_MISMATCH` when it is not installed. Until the identity and its suite exist, no claim above level `semantic` is made outside tests. The CLI side is `R9-CLI-17` ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 9.3). It does not change the exit statuses of `fmt` (Section 17).

---

# 4. `vetra lint`: The Linter

```text
vetra lint [--deny-warnings] [--fix] [--allow=<rule>...] [--warn=<rule>...] [--deny=<rule>...]
           [--forbid=<rule>...] [--cap-lints=<level>] [--list-rules] [--explain=<rule>]
```

| Property | Rule |
| :--- | :--- |
| levels | `allow < warn < deny < forbid`; `forbid` cannot be overridden by `@warn` or `@error` attributes |
| `--deny-warnings` | equals `--deny=warnings`; exits `9` when anything fires |
| `--cap-lints` | caps lints of dependencies (default `warn` for registry dependencies) |
| configuration | `lint.level.<rule>` in `config.yml`, `$lints` in the manifest, attributes (`@warn.allow(...)`) |
| `--list-rules`, `--explain` | enumerate and describe rules |

Rules named by the CLI document: unused `$var`, dead `$stmac` states, non-exhaustive `$switch`, missing `$vmem` tier hints, unreachable code after `$ret`, `$break` or `$continue`, `$yield` outside a routine, `==` between floats (use `===` or a tolerance), shadowed loop labels, irrefutable `if let`, `$par_for` with `&mut` captures, `$select` arms without `$default` or `$timeout` in a `$nano_routine` (blocks forever). Rules named by the conventions: `L_UNREACHABLE_ARM`, `L_UNREACHABLE_CODE`, `L_SWITCH_NO_DEFAULT`, `L_SPIN_WAIT`, `L_SHADOW_LOOP_VAR`, `L_ALWAYS_TRUE_COND`, `W_UNROLL_REFUSED`, and `$pub(pkg)`/`$pub(super)` audits (`oop-and-meta-programming.md`). Lint-level names are not registry codes. Parity: `clippy`, `ruff`, `checkstyle`, `spotbugs`.

---

# 5. Fix-Its and Machine-Applicable Suggestions

JSON diagnostics carry `fixits`, an array of `{file, start, end, replacement, applicability}` with `applicability` in `machine-applicable`, `maybe-incorrect`, `has-placeholders`; SARIF maps them to `result.fixes[]`. `vetra check --fix` and `vetra lint --fix` apply only `machine-applicable` entries. The compiler flags `--fix` and `--fix-dry-run` are the same facility at build time. A fix-it never changes semantics unless marked `maybe-incorrect`, and then only with explicit confirmation by the user.

---

# 6. `vetra explain` and the Diagnostic Catalogue

| Item | Rule |
| :--- | :--- |
| command | `vetra explain <E####\|ERR_*>` and `vetrac explain`; prints the long explanation, a minimal reproducer and the fix-it; an unknown code exits `2` (`ERR_CLI_BAD_FLAG`) |
| catalogue | built in, "generated from the code registry", versioned with the toolchain so output never refers to a retired code |
| machine dump | `vetrac print diagnostic-codes --format=json` dumps the registry (`code`, `symbol`, `band`, `owner`, `default_level`, `status`, `since`) |
| listed in the kit | `share/catalog/` ([`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) Section 4.5) |

---

# 7. `vetra doc`: Documentation Generator and Doctests

```text
vetra doc [--open] [--output=./target/doc] [--no-deps] [--document-private-items] [--test]
          [--format=html|md|json] [--theme=light|dark|auto]
```

| Property | Rule |
| :--- | :--- |
| source | docstrings (first statement `'''` or `"""`) and `$export` surfaces; `$keep_docs` is required to keep docs in `$release` binaries |
| output | cross-linked HTML or Markdown API documentation; `--format=json` is the machine-readable item graph with stable item ids (rustdoc JSON parity) |
| doctests | `--test` compiles and runs every ` ```vetra ` fence in docstrings; failures exit `11`; reported under the synthetic module `doc::<item>` by `vetra test --doc` |
| `--open` | opens the result (`BROWSER`) |
| standard library | the kit's `share/docs` holds the generated API documentation of `$std::*` (layout PENDING R6-VDK-17) |

Parity: `javadoc`, `rustdoc`, `pydoc`, `doxygen`. The language for documentation text inside docstrings is Markdown; fences other than `vetra`, `text`, and a short list are not run.

---

# 8. The Rule Books as Tooling

The two documents of `docs/others` are **rule books**: normative, rule-id-addressed specifications that a tool must reproduce. They are the model for how an embedded language is specified in the kit, and they ship as data.

| Property | Flowchart rule book | Regex rule book |
| :--- | :--- | :--- |
| prefix | `FLW-<AREA>-nn` | `RGX-<AREA>-nn` |
| size | 3,237 lines | 5,519 lines |
| rule line | `[norm]` / `[error]` / `[warn]` severity with a diagnostic carrier | `(MUST)` / `(SHOULD)` with a named diagnostic |
| precedence | the rule book wins over the engine and library prose (`FLW-SCP-02`) | rule book first for language, semantics, limits, pipeline invariants and state machines (`RGX-GEN-02`) |
| engine | [`../../engines/flowchart-parser-engine.md`](../../engines/flowchart-parser-engine.md) | [`../../engines/regex-parser-engine.md`](../../engines/regex-parser-engine.md) |
| library | [`../../std/core/std-flowchart-library.md`](../../std/core/std-flowchart-library.md) | [`../../std/core/std-regex-library.md`](../../std/core/std-regex-library.md) |
| error bands | `FlowchartError` `E9270..E9289` (plus overflow `E1-927000000..E1-927000039`), `FlowchartLibError` `E9670..E9689` | `RegexEngineError` `E9290..E9299` |
| tool form | `engines/flowchart_parser/rules/` rule tables generated by awk, checked in with the source hash in a header | `engines/regex_parser/rules/` likewise |
| drift check | hand edits forbidden and detected by the check of plan 7 (Section 7.5 there) | same |
| conformance | worked examples X01.., invalid flowcharts with exact diagnostics, property invariants, a rule-coverage table | conformance suite, properties, fuzzing, a blow-up register |

In the kit the rule tables are `share/rules/` and the repository holds them under `vetra/engines/{flowchart_parser,regex_parser}/rules/` once built (neither exists). Plan 7 wave W4 builds both (Section 9 of [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md)).

---

# 9. Flowchart Tooling

The flowchart system is a code generator from diagrams to executable pipelines.

| Stage | Content (flowchart rule book) |
| :--- | :--- |
| source languages | native (`$flowchart`, `$pl`/`$ppl` container heads, `$node`, edge operators `->>`, `=>>`, `-.->>`, guarded and error edges), the simple form (`$flow_simple`, `quick_flow`), a Mermaid subset (`MermaidStrict`), Graphviz DOT |
| modes | `DisplayOnly` (diagrams), `LightweightExec` (single-routine VM run), `FullPipeline` (a `$pl`), `ParamPipeline` (a `$ppl`) |
| semantic model | graph IR with node and edge kinds, identity, scoping, desugaring, determinism (`"version": 1`, `"rules": "FLW-1"` in `to_json_ir()` output) |
| validation | entry, exit, termination, cycles, decisions, payload and port types, forks, joins, regions, jumps, defers, borrows, names, limits |
| lowering | to `$pl`/`$pipeline` (stage formation, latches, header values), to `$ppl`/`$parampipeline`, mixed regions, the generated `$stmac`, code nodes (embedded Vetra segments) |
| execution | under Hyper-Async: admission contract, no use of the Ring-0 `__pipeline__` by user flowcharts |
| layout and rendering | deterministic ranks, orders and rounded coordinates (`FLW-DET-04`) |
| incremental | reparse and diff rules |
| interop | mapping table to Mermaid, DOT, BPMN, ASL, Argo, Airflow and ML graph formats |

Compiler integration: `vetrac ... --dump-pipeline-graph` visualizes `$pl` stages and lowered flowchart topologies (Mermaid, DOT, SVG, ASCII), and `--dump-state-machine` emits graphs of `$stmac` structs; `.mmd` and `$flowchart` blocks in a source file are parsed by the parser engine (compilation engine Section 1.1). The embedded tool commands (a stand-alone `vetra flowchart` command) are not defined by the CLI documents; use the library (`FlowchartBuilder`, `FlowchartCompilerBridge`, `compile_from_mermaid`). Rendering to SVG for docs is a library function, not a command.

---

# 10. Regular-Expression Tooling

| Aspect | Rule (regex rule book) |
| :--- | :--- |
| pipeline | pattern source and normalization, lexing, grammar, AST normal form and simplification, literal prefilters, Thompson NFA, UTF-8 automata, byte-class partitioning, lazy DFA with minimization and a reverse automaton, one-pass automaton, PikeVM, recurrent-memory matcher, strategy ladder, divergent D-FSA, counting divergent automaton (the default engine core), frozen lane with online learning, conventional backtracking with a router |
| safety | linear-time contract: a pattern using only FSA-status constructs in the linear class is matched in `O(len(target))` time and bounded space (`RGX-GEN-03`); the blow-up register (Section 15) lists structural bounds |
| determinism | spans and captures depend only on pattern, flags, haystack and start, never on strategy, SIMD width, threads, chunking, cache state or prefilter |
| dialects | the Vetra dialect and a Python `re` compatibility dialect (Section 14 of the rule book) |
| compile-time use | a regex literal can be compiled to an automaton at build time through `$comptime`; the strategy chosen is observable through diagnostics but never through results |
| errors | `RegexEngineError` `E9290..E9299`, library `RegexError`, `ERR_STMAC_IMPURE_GUARD` for impure guards of the generated state machines |

The kit exposes regex as the library `$std::regex`, as the pattern engine inside `vetra fuzz`, `vetra lint` and the doc tools where they search text, and (planned) as a `grep`-style `GrepEngine`. No `vetra` subcommand is dedicated to regex.

---

# 11. Compile-Time Code Generation

| Mechanism | Time | Stage | Rule |
| :--- | :--- | :--- | :--- |
| decorators `$@ D`, `$dec` definitions, attribute macros | after name resolution, before inference of the decorated item | compiler phase 6 | hygienic (fresh syntax context per expansion), bottom-up; the expansion trace is kept for diagnostics; recursion limits `E_EXPANSION_LIMIT` (symbolic, PENDING `R2-B4-17`) |
| `$comptime` and `$const` evaluation | compile time | const-eval VIR interpreter | sandboxed: no I/O, no syscalls, no `$unsafe`; deterministic |
| `$@derive(...)` plug-ins | compile time | host triple only | run in the host build context; build-dependency plug-ins are compiled for the host (`ERR_PKG_024` for the wrong triple) |
| `@cfg(...)` and `$if*` symbol-existence directives | compile time | parser pruning | evaluated against the **target** |
| monomorphization | compile time | phase 6 | per instantiation; stable hash suffix on clashes |
| `.vtramk` codegen rules | build time | `vetra make` | outputs with `$mk_restat: true` so unchanged output does not trigger downstream rebuilds; explicit declared inputs and outputs |
| build-time Phase-0 engine tables | build time | Phase-0 | `__nete_*__`, `__dbe_*__` JIT table lowering for network and database engines (compilation engine Section 1.1) |
| flowchart and `$stmac` lowering | compile time | VIR construction | generated state machines and pipelines |

There is no textual preprocessor: `#include` and macros are replaced by `$import`, `$comptime`, decorators and `@cfg` (compilation engine Section 16.1 "not provided"). Generated Vetra files are data: they carry a header naming their generator, are regenerated and diffed in CI, and are never edited by hand (repository rule, Section 14).

---

# 12. `vetra translate`: Foreign Code to Vetra

```text
vetra translate <input_file> --lang=<python|c|cpp|rust|go|cuda> [-o out.vtra] [--translate-all]
                [--report=<path>] [--strict] [--map-types=<file>] [--dry-run]
vetra cache --list-translate | --clean-translate | --clean-ckpt-expired [--dry-run] [--older-than=<dur>] [--json]
```

| Property | Rule |
| :--- | :--- |
| engine | hands source to the translational engine (`$lang:$properties`); LLVM IR is only an interchange format |
| output | `.vtra` text; `-o -` writes to stdout |
| gaps | unsupported constructs become `TODO(translate)` comments plus a JSON entry in `--report`; `--strict` turns any entry into exit `1` |
| safety | translation never executes foreign code |
| cache | `.cache/$translate/<hash>/` (`bridge.so`, `symbols.map`); `vetra cache --list-translate` lists size and age; `--clean-translate` deletes; `vetrac ... --translate-all` pre-compiles all `$translate: true` modules ahead of time |
| foreign libraries at build time | `$translate: true` modules with `$lang`, `$run`, `get` clauses; `CC`, `CXX`, `AR`, `LD`, `PKG_CONFIG_PATH` are used only here and ignored in the sandbox unless allow-listed |
| sandbox | the translator in sandboxed builds uses the allow-list `$mk_allow_env` |

Parity: `c2rust`-style tools. Bridge debugging (cross-boundary unwinding) is in [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md) Section 5.4.

---

# 13. Project Templates and Scaffolding

`vetra new <name> [--template=app|lib|baremetal|ml_dl|server|workspace|plugin] [--vcs=git|none] [--edition=2026] [--license=<spdx>] [--name=<pkg_name>] [--path=<dir>]` and `vetra init [--workspace] [--template=...] [--edition=2026] [--force]`. The seven templates are described in [`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) Section 6.1. Rules: package names `[a-z][a-z0-9_-]{0,63}`, reserved `$`-keywords and dunder-shaped names refused (`ERR_CLI_PACKAGE_NAME_INVALID`); an existing non-empty target is `ERR_CLI_NEW_TARGET_EXISTS`; `init` never overwrites an existing manifest; writes are `ASYNC` and fenced by one directory-level durability fence so a crash never leaves a half-written project. `--license` also writes a `LICENSE` header from the SPDX template store; `--vcs=git` writes `.gitignore` (`/target`, `/.cache`, the lock file kept for applications).

Scaffolding of the **repository** itself is governed by [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md): module file names exactly those of its Section 3 tables; folders exactly those of Section 2; families too large for one file become a thin facade plus parts in a sibling folder named after the module, parts named by function, never by number. The checker is `tests/tools/check_layout.sh` (Section 14).

---

# 14. Generators in the Repository

All implemented generators are POSIX `sh` and `awk`; all have a `--check` mode that regenerates into a temporary directory, compares with the committed file and fails on drift.

| Generator | Source of truth | Generated | Check |
| :--- | :--- | :--- | :--- |
| `platform/vvm/interpreter/tools/gen_isa.sh` | `spec/isa.tbl` | opcode tables and the dispatch decision tree | `build.sh --check` |
| `platform/vvm/interpreter/tools/gen_messages.sh` | `spec/verifier_messages.tbl` | verifier message part | same |
| `platform/vdk/tools/gen_messages.sh` | `spec/primitive_messages.table`, `messages_extra.table` | `messages.vtra` and the message constants of `constants.tbl` | `--check` |
| `platform/vdk/tools/generate_templates.sh` | `spec/primitive_templates.table`, `ladder_templates*.table`, `aggregate` tables | `templates.vtra`, `template_extensions.vtra`, `memory_templates.vtra`, `aggregate_templates.vtra` after verifying each row against the table | `--check` |
| `platform/vdk/tools/extract_messages.sh`, `extract_templates.sh` | the primitive compiler (sources and debug build) | the two `primitive_*.table` files | `--check` |
| `platform/vdk/tools/amalgam.sh` | part files and `order.txt` | `compiler.vtra` | `--check` |
| `platform/vdk/tools/subst_consts.awk` | `constants.tbl` | constants substituted in parts | in `amalgam.sh` |
| `tests/tools/stamp.awk` | `<module>.stamp` templates and `stamp.list` | concrete instances until generics exist | `stamp_check.sh` |
| `std/graphs/gen/*` (design) | catalogs under `docs/adv-math-calc` | frozen rule containers and lookup images in `data/adv_math_calc` (written in Vetra, no Python) | `verify_gen.vtra` |

Repository naming laws enforced by `platform/vdk/tools/lint_names.sh`: no digits or ordinals in file or folder names inside `vetra/` except spec-mandated names (`x86_64`, `elf64`, `uint8`, `sha256`), no `phase`, `plan` or `stage<N>` words in names, comments or docs, no references to the private notes folder; exceptions in `lint_names.allow` and `tests/tools/layout.allow`.

---

# 15. Documentation Rules for Platform Documents

The platform documents follow the repository documentation rules, which the doc tooling checks.

| Rule | Detail |
| :--- | :--- |
| language fences | ` ```vetra ` is pure Vetra with `$xxx` syntax and `#` comments; allowed other fences: `text`, `mermaid`, `yaml`, `json`, `ebnf`; assembly only in `docs/vetra` architecture documents; foreign-language code only as tables or prose |
| structure | title, `NOTE` bullets, table of contents, numbered `# N.` sections with `## N.M` subsections, a final cross-links section |
| status marks | `IMPLEMENTED`, `DESIGN` or `DOCUMENTED`, `PLATFORM`, `PENDING CONVENTION (R6-<SET>-nn)` |
| error codes | registry names and codes only, never invented; symbolic ids (`ERR_MK_*`, `ERR_BOOT_*`, `ERR_PKG_*`) are names, not numeric codes |
| line endings | LF |
| links | relative; implementation paths in backticks, never links |
| drift | one table per fact; an edit in the owning table is propagated by search |
| census | `tests/tools/doc_examples.sh census` classifies every ` ```vetra ` block (runnable, test, fragment, gated, pseudo); the plan keeps the manifest `tests/stdlib/doc_examples.manifest` |
| section ids | `doc_sections.awk` derives `<doc-stem>#<n.m>` ids from headings outside fences with kind and gate tags, the basis of the traceability gate |

Python is never used as repository code (the validators the documentation authors run during authoring are outside the product); the product's own tooling is Vetra, `sh` and `awk`.

---

# 16. Editor-Facing Outputs

| Output | Producer | Consumer |
| :--- | :--- | :--- |
| JSON Lines diagnostics, SARIF 2.1.0 | every tool with `--json` and `--sarif` | editors, code scanning |
| fix-its with applicability | diagnostics | quick-fix menus |
| `vetra metadata` | package graph | IDE project models |
| `vetra doc --format=json` | item graph with stable ids | documentation sites, hover cards |
| DAP | `vetra debug --dap` | debuggers in editors |
| LSP | `$std::devtools::core` `LspDiagnosticBridge` (a minimal server: `initialize`, `didOpen`, `didChange`, `didSave`, `publishDiagnostics`, `shutdown`) | editors |
| completions | `vetra completions` | shells |

No `vetra lsp` command is defined and the language-server feature set is not specified: **PENDING CONVENTION (R6-VDK-13)**, see [`11-development-workflow-and-editor-integration.md`](11-development-workflow-and-editor-integration.md).

---

# 17. Exit Statuses and Diagnostics

| Tool | Statuses |
| :--- | :--- |
| `check` | `0`, `1`, `2` |
| `fmt --check` | `0`, `9` (and `1` if a file does not parse) |
| `lint` | `0`, `1`, `9` |
| `doc --test` | `0`, `1`, `11` |
| `translate` | `0`, `1` with `--strict`, `2` |
| `explain` | `0`, `2` |
| `new`, `init` | `0`, `2` (`ERR_CLI_PACKAGE_NAME_INVALID`, `ERR_CLI_NEW_TARGET_EXISTS`) |

Combination rule: the numerically smallest applicable class wins, except signal exits and `5`/`6` traps.

---

# 18. Implemented Versus Design

| Area | State |
| :--- | :--- |
| `fmt`, `lint`, `check`, `doc`, `explain`, `translate` commands | DESIGN; plan 7 builds the command fronts in W2 and the std devtools library in W8 |
| check libraries under `cli/src/check/` (name law, layout, dunder placement, `$stmac` front) | DESIGN, plan 7 W2 lane E |
| repository generators and their `--check` modes | IMPLEMENTED |
| repository doc tooling | IMPLEMENTED (`tests/tools`) |
| the name-law linter | IMPLEMENTED (`platform/vdk/tools/lint_names.sh`) |
| rule tables from the two rule books | DESIGN, plan 7 W4 |

---

# 19. Testing These Tools

| Tool | Test intent |
| :--- | :--- |
| `fmt` | idempotence over a corpus; `--check` exits `9` on a seeded diff; comment and docstring preservation byte for byte |
| `lint` | each rule has a positive and a negative case; level lattice including `forbid` immunity; `--deny-warnings` |
| `check` | each audit code has a reject case; `--fix` refuses a dirty tree |
| `doc` | doctest extraction equals the census; `--format=json` ids stable across two runs |
| `translate` | `--strict` turns report entries into exit `1`; no foreign code executed |
| rule books | every rule id is covered by a test (rule-coverage table); golden files compared structurally |
| repository | `tests/tools/*_test.sh` with deliberately wrong inputs |

---

# 20. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-13 | language server command and feature set |
| R6-VDK-17 | one formatter specification; layout of shipped generated API documentation (the formatter version identity `fmt_ident` is `R10-DCV-02`, owned by the DCVBF set) |

Inherited: `R2-B4-17` (symbolic compile diagnostics and attribute spellings), `R2-A3-nn` families of the CLI documents, `R3-FLW-nn` open questions of the flowchart rule book.

---

# 21. Cross-Links

[`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`11-development-workflow-and-editor-integration.md`](11-development-workflow-and-editor-integration.md) · [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) · [`../../others/flowchart-rules.md`](../../others/flowchart-rules.md) · [`../../others/regex-rules.md`](../../others/regex-rules.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)  · [`../../std/core/std-lint-and-analysis-library.md`](../../std/core/std-lint-and-analysis-library.md) (library behind `check`, `lint`, `fmt`) · [`../../std/core/std-syntax-highlighting-library.md`](../../std/core/std-syntax-highlighting-library.md)
