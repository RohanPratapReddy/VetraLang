# VBF: EMISSION TABLES AND STRUCTURED CONTROL FLOW (VBF TO TARGET-LANGUAGE SOURCE)

- **NOTE**: Status **DESIGN** (add-only). VBF is a set of tables (types, constants, flow rows); a **table-driven emitter** turns one function at a time into target-language source through an **emission table** per target language. This file defines the table file format (`.vemt`), the structured control flow recovery (the relooper problem for goto-free targets), the lowering shims, residual constructs, naming fallbacks and the add-only `.vbfs` declarations. The engine view (profiles, idiom mode, round-trip levels, per-language limits) is Part 25 of [`../../engines/translational-engine.md`](../../engines/translational-engine.md); the sections it reads are in [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md); recovery records that raise fidelity are in [`../dcvbf/24-foreign-recovery-records.md`](../dcvbf/24-foreign-recovery-records.md).
- **NOTE (rule)**: an emitter is **data plus one fixed driver**: no template contains code that is evaluated, no table is loaded by a runtime string (a target is a member of the closed emission table set compiled into the toolchain; memory-safety 18.11 rules MSX-6 and MSX-7 apply to template expansion: placeholders are substituted as inert text, never re-scanned).

## Table of Contents

1. [Emitter Model](#1-emitter-model)
2. [The Emission Table File (`.vemt`)](#2-the-emission-table-file-vemt)
3. [Template Language](#3-template-language)
4. [Structured Control Flow Recovery](#4-structured-control-flow-recovery)
5. [Names, Readability Levels, Idiom Mode](#5-names-readability-levels-idiom-mode)
6. [Lowering Shims](#6-lowering-shims)
7. [Residual Constructs and Representability](#7-residual-constructs-and-representability)
8. [Verification of an Emission Table](#8-verification-of-an-emission-table)
9. [Add-Only `.vbfs` Declarations](#9-add-only-vbfs-declarations)
10. [Unified 64-Bit Framing, `0x04` Reverse Emission, and `adv-math-calc` DAG Emission (Additive)](#10-unified-64-bit-framing-0x04-reverse-emission-and-adv-math-calc-dag-emission-additive)
11. [Cross-Links](#11-cross-links)

---

# 1. Emitter Model

```text
 VBF function ──> [block graph] ──> [control flow recovery (Section 4)] ──> structured tree
        │                                                                        │
        │ types, constants                                                       ▼
        └────────────> [type rows] ──> [operation rows] ──> [template expansion] ──> source text
                           (emission table of the target)          ▲
        DCVBF names, spans, idioms (optional) ─────────────────────┘      [shim set] ──> prelude
```

| Stage | Input | Output | Notes |
| :-: | :--- | :--- | :--- |
| 1 | function body (`FLOW`), one function at a time | block graph with dominance and loop forest | streaming: no whole-module tree |
| 2 | block graph, target capability row | structured tree (`seq`, `if`, `loop`, `switch`, `break label`, `continue label`, `return`, `try`) | Section 4 |
| 3 | each operation | an **expression** or a **statement** by the operation row; operations with no row become a **residual construct** (Section 7) | SSA values become single-assignment locals or are inlined at their single use (profile dependent) |
| 4 | types | target type spelling by the type rows; foreign type rows (`FTYP`) give the source-language spelling when the target equals the origin language | |
| 5 | set of used shims | prelude text, emitted once per output unit | Section 6 |
| 6 | names | recovered (DCVBF `RFNM`/`RNAM`) or generated (Section 5.3) | collision check `ERR_TRANSLATE_EMIT_NAME_COLLISION` |

The emitter is deterministic (same module, table, profile gives the same bytes) and streams one function at a time; its memory is bounded by the largest function (limits of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 5).

# 2. The Emission Table File (`.vemt`)

A `.vemt` file is a tool file (not part of a module), little-endian, canonical `ULEB` lengths, magic `89 56 45 4D 54 0D 0A 1A` (`0x89`, `VEMT`, CR LF Ctrl-Z), one table per target language and dialect.

| Offset | Field | Encoding | Rule |
| --: | :--- | :--- | :--- |
| 0 | magic | 8 bytes | as above |
| 8 | `major`, `minor` | `u16`, `u16` | `1`, `0` |
| 12 | `target_lang` | `u8` | a `lang_id` of [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) Section 2.1, or `0x80` assembly-like text target, `0x81` Vetra (`.vtra`) |
| 13 | `target_dialect` | `u16` | as the `dialect` registry |
| 15 | `cap_flags` | `u32` | bit 0 `HAS_GOTO`, bit 1 `HAS_LABELED_BREAK`, bit 2 `HAS_SWITCH`, bit 3 `HAS_EXCEPTIONS`, bit 4 `HAS_INT64`, bit 5 `HAS_UNSIGNED`, bit 6 `HAS_WRAPPING_INT`, bit 7 `HAS_FLOAT32`, bit 8 `HAS_POINTERS`, bit 9 `HAS_STRUCTS_BY_VALUE`, bit 10 `HAS_TAIL_CALLS`, bit 11 `HAS_COROUTINES`, bit 12 `HAS_STATIC_TYPES`, bits 13 to 31 zero |
| 19 | `nsections` | `ULEB` | 1 to 16 |
| next | sections | rows ascending by `tag` | `tag` `u8`, `len` `ULEB`, payload |

| `tag` | Section | Row content |
| :-: | :--- | :--- |
| 1 | type rows | key `(type class, width)`: class `u8` (`0` int signed, `1` int unsigned, `2` float, `3` pointer, `4` vector, `5` struct, `6` array, `7` function, `8` handle), width `ULEB`; value: template index of the type spelling; `flags` (bit 0 `NEEDS_SHIM_ARITH` when the target type does not match the width, bit 1 `BOXED`) |
| 2 | operation rows | key: opcode (`ULEB`, extension opcodes as `0x100 + n`); value: `form` `u8` (`0` expression, `1` statement, `2` terminator handled by Section 4, `3` residual), template index, `shim_set` (bit set index of Section 6), `prec` `u8` (expression precedence 0 to 15 for parenthesisation) |
| 3 | template pool | `ntemplates` `ULEB`; each template: `len` `ULEB` (1 to 1024), bytes (ASCII, Section 3) |
| 4 | shim rows | `nshims` `ULEB`; per shim: `shim_id` `u16`, `body_template` index, `deps` list of shim ids, `needs` capability flags |
| 5 | control flow rows | one row per structured construct the target has: `kind` `u8` (`0` if, `1` if-else, `2` while, `3` do-while, `4` for-counted, `5` infinite loop, `6` switch, `7` labeled block, `8` break, `9` continue, `10` labeled break, `11` return, `12` try-catch, `13` try-finally), template index; absent kinds are what the target lacks |
| 6 | naming rules | `case` `u8` (`0` as is, `1` snake, `2` camel, `3` pascal), reserved word list (count and templates), mangling template for collisions |
| 7 | profile rows | for each profile of Section 5.1: `inline_single_use` `u8`, `max_expr_depth` `ULEB`, `emit_comments` `u8`, `rename_locals` `u8` |
| 8 | idiom rows | key: idiom code (`EMHT.idiom`, DCVBF `RFRC` idiom construct); value: template index of the idiom skeleton, `requires` condition code |
| 9 | residual rows | key: opcode or construct; value: policy `u8` (`0` refuse, `1` use shim, `2` emit a stub that throws `unsupported` at run time, only with profile `lenient`), shim id |

Limits: file at most 4 MiB, templates 4096, shims 256, rows per section 65536. A table is **verified** (Section 8) before use; a table that fails is `ERR_TRANSLATE_EMIT_PROFILE_INVALID`.

# 3. Template Language

Templates are ASCII with **placeholders** `{name}`: `{a}`, `{b}`, `{c}` operand expressions, `{t}` the destination type spelling, `{r}` the result local name, `{imm}` an immediate in target literal syntax, `{ty0}` operand type spelling, `{blk}` a structured body (control rows), `{lbl}` a label, `{shim:<id>}` the shim function name, `{ind}` the indentation of the current line. `{{` and `}}` are literal braces. Rules: a placeholder is replaced by already-final text (an operand template instance is parenthesised according to `prec`); the substituted text is **never rescanned** (no recursive expansion); an unknown placeholder, an unbalanced brace or a template above 1024 bytes is a table error. There is no conditional, loop or evaluation construct in a template (they cannot be made to run code).

Example rows (JavaScript table, `i32`): operation `add.wrap` is expression `(({a} + {b}) | 0)` with `prec` 4; `mul.ovf.s` is expression `{shim:mul_ovf_s32}({a}, {b})`; `iconst.32` is expression `{imm}`; `ret` is statement `return {a};`.

# 4. Structured Control Flow Recovery

The input is a function block graph in SSA with block parameters (edges carry arguments). Goto-free targets (JavaScript, Python, Go without labels used as gotos, wasm structured control flow, Java, C#, Rust, TypeScript, Ruby, Perl, R, Julia, Fortran structured form, Zig) need an `if`/`loop`/`switch`/`break`/`continue` tree. The algorithm below is the one every conforming emitter uses (it is deterministic, linear in blocks plus edges, and never duplicates a block unless the profile permits).

1. **Reducibility.** Compute the dominator tree and the loop forest (natural loops by back edges whose target dominates the source). A graph with a retreating edge whose target does not dominate its source is **irreducible**.
2. **Structuring of reducible regions.** Process blocks in reverse postorder. Classes: *sequence* (single successor, single predecessor); *conditional* (`brif`/`brcmp` with a join block that post-dominates both arms: `if`/`else`; one arm empty gives `if`); *switch* (`switch` terminator with a common join: `switch` where the target has one, else an if-chain); *loop* (a natural loop: header block, back edges become `continue`, exit edges become `break` out of the innermost or a labeled outer loop; a loop whose exit test is at the header is `while`, at the latch `do-while`, with no exit `infinite`, a counted pattern that matches `EMHT.loop_shape` is `for`); *early exit* (an arm that ends in `ret`/`trap`/`unreachable`/`resume` is emitted as a guard clause and the other arm continues unindented when the profile asks for guard clauses).
3. **Block parameters.** Each block parameter becomes a mutable local declared at the nearest common dominator; every edge becomes the parallel assignment of its arguments (assignments are sequenced through temporaries when the argument list reads a parameter that it also writes: the standard parallel-copy resolution; swap cycles use one temporary).
4. **Multi-level exits.** An exit that leaves more than one loop uses a labeled `break` when the target has it (`HAS_LABELED_BREAK`); otherwise the **loop-with-state** form: a `loop_state` local set before the exit, tested after each inner loop.
5. **Irreducible regions** (after step 1). Choose, per strongly connected region with several entries, the **dispatch loop** form: one `label` local holding the entry id, one `while (true) { switch (label) { ... } }` around the region, every edge into the region sets `label` and `continue`s. This is always correct, uses no duplication and costs one local and one switch per iteration. A profile may select **node splitting** (duplicate the minimum set of blocks to make the region reducible) up to a size growth factor `split_limit` (default 2); beyond it the dispatch loop is used. Region size above `reloop_limit` blocks (default 4096) is `ERR_TRANSLATE_EMIT_RELOOP_FAILED`.
6. **Exceptions.** `invoke` with a pad becomes `try { call } catch (e) { pad }` when the target has `HAS_EXCEPTIONS` and the pad maps to a catch by `exc.class`; the unwind path that only runs cleanup becomes `finally`/`defer`/`with`/RAII-like form per the control rows; without exceptions the emitter uses the **result value** form (every call returns an `fresult` pair, a check after each call; shim `vt_check`), as Go and C emit.
7. **Tail calls and coroutines.** `tailcall` with `HAS_TAIL_CALLS` is a call-return pair otherwise a trampoline loop (self tail call is a `continue` of a loop around the body); `async.*` follows the control rows `HAS_COROUTINES`, else a callback-state-machine shim.
8. **Switch.** Dense case values become `switch`; sparse values with a target limit become an if-chain or a lookup shim.
9. **Output.** The structured tree prints through the control rows (Section 2 tag 5) and the profile (Section 5.1).

Termination and cost: every step is a single pass over a bounded graph (`2^20` blocks); step 5 doubles at most once per region with splitting. The result is **semantically equal** to the block graph: for every input the same sequence of side effects and the same result (a property test compares the interpreter on the VBF with the emitted program on generated inputs; Section 8).

# 5. Names, Readability Levels, Idiom Mode

## 5.1 Profiles

| Profile | Locals | Expressions | Control flow | Comments | Use |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `compact` | SSA values inlined at the single use, others `v<index>` style | deepest | dispatch loop for irreducible, no guard clauses | none | size |
| `readable` (default) | named from DCVBF or generated (Section 5.3), single use values inlined up to `max_expr_depth` 3 | parenthesised by precedence | guard clauses, `for` from `loop_shape` | provenance comment per function (block name, source line) | review |
| `idiom` | as recovered names | rebuilt from `RFRC` idiom rows (list comprehension, `for x in`, switch, range loops) | the original structure when `RFRC` holds it, else `readable` | original comments (`RTRV`) | maintainable output; requires DCVBF records, else `ERR_TRANSLATE_RECOVERY_ABSENT` |
| `strict` | like `readable` | no residual construct allowed | any residual is `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` | none | proofs, audits |
| `lenient` | like `readable` | residuals become run-time `unsupported` stubs (table residual policy 2) | | a `RESIDUAL` comment per stub | exploration only; never default |

## 5.2 Readability levels (ordering)

`compact` < `readable` < `idiom`. A higher level never changes behaviour; it only changes spelling and shape.

## 5.3 Generated names

Without recovered names the emitter uses: functions `fn_<uid>`, locals `v_<index>`, block parameters `p_<index>`, labels `L_<block>`, structs `type_<id>` (snake case; `<uid>`, `<index>`, `<id>` are decimal numbers in the generated text only). A generated name that equals a reserved word of the target (naming rules, Section 2 tag 6) gets the mangling suffix `_x`; two names that collide after the case rule get `_1`, `_2` in uid order; unresolved collision is `ERR_TRANSLATE_EMIT_NAME_COLLISION`.

## 5.4 Idiom-preserving mode

With DCVBF records of the origin language (`RFBL`, `RFMP`, `RFNM`, `RFRC`), `idiom` uses: the recorded original names and scoping (`RFNM`), the construct shape rows (`RFRC`: for-loop form, comprehension kind, switch, decorator list, macro expansion origin) to select an idiom skeleton row (Section 2 tag 8) of the target table, and the recorded comments. Where the target language equals the origin language the emitter can reproduce the original block text when the function and its provenance hash are unchanged (`RFBL.text_sha256` equals the hash of the block text): this is the **byte-identical round trip** of translational engine Section 25.9; otherwise the output is a semantic re-emission.

# 6. Lowering Shims

A **lowering shim** is a small target-language function that stands for one VBF semantic the target lacks natively (checked arithmetic, wrapping arithmetic on a wider type, floor division, saturating arithmetic, memory (linear memory emulation for `load`/`store`/`gep` through a typed array and an offset), `ct.select`, `mem.wipe`, bit counting, 64-bit integers on a target with doubles, NaN-boxing rules, `fcmp` predicates, the result-value error convention).

| Rule | Statement |
| :--- | :--- |
| closed set | shims are rows of the emission table (Section 2 tag 4); each has a stable `shim_id`, a body template and dependencies; a shim not in the table does not exist |
| one copy | all shims of one output unit are collected, topologically ordered by `deps` and emitted once in a **prelude**; call sites reference them by the generated name `vt_<shim name>` |
| semantics | a shim implements the VBF operation **exactly** (same trap, same wrap, same NaN behaviour): the conformance set of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) style vectors per operation is run against each shim (Section 8) |
| constant time | `ct.select` and `mem.wipe` shims are emitted only for targets where the table states a constant-time-preserving body; otherwise the operation is residual with policy refuse (translational engine Section 15.1 rule: never silently weakened) |
| no capability growth | a shim never performs I/O, allocation outside the unit's own memory or dynamic evaluation |

# 7. Residual Constructs and Representability

A **residual construct** (emission side) is a VBF construct for which the target table has no row and no shim. Its handling is the table's residual policy: `refuse` (default, `ERR_TRANSLATE_EMIT_UNREPRESENTABLE` naming construct, function uid and target), `use shim`, or (profile `lenient` only) a run-time stub. The list per target is in translational engine Section 25.8. Typical residuals: `vmem.*` tiers 1 to 5 (emulated by one linear memory shim for tier 2 only), `async.*`/`tc.*` on targets without coroutines (callback shim), `ct.select`/`mem.wipe` on dynamic languages, atomics with orders on targets without them (sequentially consistent shim only when single-threaded), `stmac.step` (struct plus function emission), vector types without SIMD (scalarised loop shim), `f80`/`f128` (BigInt or decimal shim, flagged lossy), `call.ind` through foreign function pointers on managed targets (handle table shim), `inttoptr`/`ptrtoint` on managed targets (refused).

# 8. Verification of an Emission Table

A table is accepted when (a) every placeholder resolves and every shim dependency exists and is acyclic, (b) every operation of [`6-operation-set.md`](6-operation-set.md) that the target claims to support has a row, (c) the **semantic equivalence set** passes: for each operation row and shim, generated vectors (boundary values, overflow, NaN, zero, negative) are run through the interpreter and through the emitted fragment executed by the target toolchain (when the toolchain is present; absent toolchain: the table is marked unverified and `strict` is refused), (d) the structured control flow property test passes (random reducible and irreducible graphs, interpreter versus emitted program), (e) the idiom rows reproduce their skeleton from a recorded source sample. A table carries its verification date and the toolchain version in a tool line (not in the file bytes).

# 9. Add-Only `.vbfs` Declarations

The text form of [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) gains, after the type declarations and before the entities (declaration order of that grammar is kept):

```ebnf
polygdecl   = "polyglot" "version" int "flags" int NL { langrow } { blockrow } ;
langrow     = "lang" int "dialect" int { pinrow } NL ;
pinrow      = "pin" role toolword "version" int "." int "." int "hash-policy" int [ "sha256" hex64 ] ;
blockrow    = "block" int "lang" int "kind" kindword "mode" modeword "level" int
              "isolation" isoword "flags" { flagword } "uids" entity ".." entity
              "text" hex64 [ "payload" int int ] NL ;
ftypedecl   = "ftype" typeid "=" fkindword { word int } NL ;
fritdecl    = "frit" entity "rt" int "lang" int "domain" int "class" classword "cap" int "abi" int [ "payload" int ] NL ;
fpaydecl    = "fpay" int "kind" int "lang" int "target" int "pin" int "len" int "sha256" hex64 NL ;
emhtdecl    = "emht" entity { tagword int } NL ;
```

The operations print as `(u) -> - : frt.enter`, `(u) -> - : frt.leave`, `(u, [args]) -> %v : pay.run`, `(%v) -> %v : exc.class`, `() -> - : frt.poll`. Canonical printing orders declarations by their section kind and rows ascending; the assembler accepts them only with the feature word `poly` (`features poly`).

# 10. Unified 64-Bit Framing, `0x04` Reverse Emission, and `adv-math-calc` DAG Emission (Additive)

| Feature | Emission Rule |
| :--- | :--- |
| **`0x04` Translational Engine (Pure Vetra / Mixed / Pure Foreign)** | `.vemt` tables drive the **Reverse** pipeline (`Vetra/VBF/DCVBF -> Target Source -> Compile & Exec`), complementing **Forward** lowering (`Foreign -> VBF/DCVBF -> Machine Code`). **Pure Vetra**, **Mixed (Vetra + Foreign)**, and **Pure Foreign** units share the same structured control-flow recovery (Section 4) and shim prelude (Section 6). |
| **Unified 64-Bit Domains in `.vemt`** | `[Byte 7 MSB Classifier:8 \| Bytes 6..4 Header:24 \| Bytes 3..0 Payload/IDs:32]` (UVCF `Domain 26` subtype `3`, `N=64`): `0x20–0x24` system domains (`0x21` `D_32` dtypes, `0x23` Math/Science/Automata/Engines, `0x24` Fixed Constants `0x0000–0x00CF`) map to `.vemt` type/operation/constant rows; `0x81` emits DCVBF Comments/Docstrings/Trivia; `0x82` Dynamic Packages and `0x83` Dynamic Imports (`IMPI`/`FRIT`/`RIMP`) emit target import/require headers; `0x84` Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`) emit structured declarations. |
| **`adv-math-calc` & UVCF Emission** | `0x84` containers linked to `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` domain/codomain, differentiability, piecewise breakpoints) and `GRAD(42)`/`GRPH(8)`/`INOD(16)`/`ELNK(41)` UVCF DAGs emit idiomatic piecewise/calculus/transform/tensor code. Large homogeneous `CNST`/`DATA`, tensors, and `INOD`/`ELNK` arrays unpack from UVCF (`[Count:32 \| Value:32]` + `K*N`, `compressed=1` `[codec:16][raw_length:64][frame]`, `1024×` cap) prior to template substitution. |
| **O(1) Scope Delimiters (`$start` / `$end`)** | Loops, conditionals, and `0x84` containers are bracketed in VBF/DCVBF by `0xFFFFFFFE` (`$start`) and `0xFFFFFFFF` (`$end`) under `MSB 0x20` (`[kind:2 \| scope_idx:22]`), backed by `VbfFastIndex` for **O(1)** skip/loop/entity fetch and **O(log N)** PC lookup. Emitters consume these delimiters to reconstruct structured blocks and never emit `$start`/`$end` into target `.vtra` source. |

# 11. Cross-Links

[`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) · [`33-polyglot-worked-example.md`](33-polyglot-worked-example.md) · [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`../dcvbf/8-emission-and-back-conversion-procedures.md`](../dcvbf/8-emission-and-back-conversion-procedures.md) · [`../../engines/translational-engine.md`](../../engines/translational-engine.md) Part 25 · [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 18.11
