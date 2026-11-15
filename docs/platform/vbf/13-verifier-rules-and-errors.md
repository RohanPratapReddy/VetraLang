# VBF VERIFIER RULES, RESOURCE LIMITS AND ERROR REPORTING

- **NOTE**: A VBF module is untrusted input. This file defines the **verifier**: the ordered checks (structural, naming, type, dataflow, resource), their relation to the 13 checks of the VVM verifier, the two verification levels (safe and canonical), the failure payload, and the mapping to the existing error registry. **No new error code is introduced**: the registry entries `ERR_INTERP_BYTECODE_VERIFY` (`E9467`), `ERR_COMP_CACHE_CORRUPT` (`E9227`), `ERR_COMP_IR_VERIFY_FAILED` (`E9221`), `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`) and the link family are reused; a dedicated band is **PENDING CONVENTION (R8-VBF-06)**. Status: **DESIGN**.
- **NOTE (basis)**: VVM checks in [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 3; VIR verifier in [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.6; registry in [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.

## Table of Contents

1. [Principles](#1-principles)
2. [Levels](#2-levels)
3. [The Checks in Order](#3-the-checks-in-order)
4. [Check Details](#4-check-details)
5. [Resource Limits](#5-resource-limits)
6. [Failure Payload](#6-failure-payload)
7. [Mapping to the Error Registry](#7-mapping-to-the-error-registry)
8. [Relation to the VVM Verifier](#8-relation-to-the-vvm-verifier)
9. [Cross-Links](#9-cross-links)

---

# 1. Principles

| Principle | Statement |
| :--- | :--- |
| nothing unverified is lowered | the VRE lowers only a module that passed the safe level |
| linear | every check is linear in the module size (dominance with near-linear algorithms); no check iterates to a type fixed point |
| bounded | every count, length and depth is checked against the limits of Section 5 **before** memory is reserved |
| order | checks run in order and stop at the first failure (as the VVM verifier does), so the payload names one rule |
| no trust in producers | the verifier does not assume canonical form, sorted tables or declared features; it checks them |
| safety only | the safe level proves the module is well formed and type-correct; it does **not** re-run the borrow checker or prove source-level memory safety (Section 4.8) |

# 2. Levels

| Level | Checks | Used by |
| :--- | :--- | :--- |
| **safe** | checks 1 to 17 of Section 3 (check 17 may be skipped on request), excluding the canonical-only rows; for a module that declares `DCV` also check 18 `recovery` (`vetra dcvbf verify --level=recovery`, [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) Section 5), which a lowering reader may skip because it ignores the content of kinds 48 to 63 | VRE before lowering, loaders, the compiler cache reader |
| **canonical** | safe plus every row marked "canonical" in files 3 to 9 | release pipelines, `vbf verify --canonical`, conformance tests |
| **hash-only** | check 1 only | quick integrity test (`vbf hash`) |

# 3. The Checks in Order

| # | Check | What is checked | VVM analogue |
| :-: | :--- | :--- | :--- |
| 1 | `container` | magic, version, header size, reserved bytes, flags, features known, section table (order, bounds, contiguity, sizes), compression limits, leaf hashes, `core_hash`, `full_hash` | `header` |
| 2 | `features` | every capability used is declared in `required_features` (types, operations, sections); `HAS_DEBUG` consistent; `SPEC` consistent with `META` | `profile` |
| 3 | `encoding` | minimal `ULEB`/`SLEB`; counts consistent with section sizes; no trailing bytes; `body_size` consistent | part of `header`, `opcode` |
| 4 | `names` | name pool alphabet, first-symbol rule, length, order, uniqueness, padding; path well formed | `consts` (strtab part) |
| 5 | `types` | type table rules ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 4.2) | `consts` (descriptor part) |
| 6 | `consts` | constant pool and `DATA` rules; global initializers | `consts` |
| 7 | `decl` | `META`, `IMPT`, `EXPT`, `GLOB`, `FUNC`, body count, variant sets present in `TREQ` | `header` (function table) |
| 8 | `target` | `TREQ` predicates and variant sets | none |
| 9 | `opcode` | every opcode assigned and feature-declared; operand templates decode; unused bits zero; selectors in range | `opcode` |
| 10 | `cfg` | block structure, terminators, edges, reachability, `PAD` rules, switch order | `branch` |
| 11 | `ssa` | operand distances in range; definition dominates use | `regbounds`, `typestate` (definedness) |
| 12 | `typing` | operand and result types per operation rules; call signatures; edge argument types; memory orders legal | `typestate` (kind match) |
| 13 | `effects` | `PURE`, `NORETURN`, `INLINE_*` consistency; `never` calls not followed by a use | none |
| 14 | `eh` | `invoke`, `resume`, landing pads | `exc` |
| 15 | `native` | capability class of every native import is a defined class and is granted by the session | `native` |
| 16 | `limits` | static frame size, values, blocks, instructions per function, call depth bounds where static | `stack` |
| 17 | `debug` | debug sections well formed (skippable on request) | none |
| 18 | `recovery` | **defined by DCVBF** ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 6): `DCV` declared iff kind 48 present; `DCVM` and `DCVW` parse; kinds 50 to 63 agree with the `DCVM` section list; `plain_core_hash` equals the recomputed plain projection hash; policy and wrap count agree; reserved fields zero; never needs a key; skippable on request like check 17; runs only on a module that declares `DCV` (a plain module has nothing to check) | none |

The `canonical` rows are enforced in the same checks when the level is canonical. Check 18 is **not part of plain VBF**: it is the one check the DCVBF set adds ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 3, row 7); a reader that does not know bit 12 never reaches it because check 1 refuses the module (unknown required feature). Failures of check 18 map to `DcvbfError` ([`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)) as the cause of `ERR_INTERP_BYTECODE_VERIFY` with check name `recovery`.

# 4. Check Details

## 4.1 `container` (check 1)

| Rule id | Failure |
| :-: | :--- |
| V1.01 | file shorter than the header |
| V1.02 | bad magic |
| V1.03 | `major` zero or newer than the verifier |
| V1.04 | `header_size` not 112; reserved bytes not zero; undefined flag bits |
| V1.05 | unknown required feature bit |
| V1.06 | `section_count` above 64; table extends past the file |
| V1.07 | `file_size` differs from the file length or exceeds `2^32 - 1` |
| V1.08 | section kinds not strictly ascending; kind in a reserved range without `OPTIONAL`; `OPTIONAL` on a kind that may not be optional; required section missing |
| V1.09 | payload outside the file, a gap, an overlap, or offsets not contiguous |
| V1.10 | compression bits reserved or without feature `ZSTD`; `raw_size` inconsistent; ratio above 1024; decompression exceeded `raw_size` or ended short |
| V1.11 | `core_hash` mismatch |
| V1.12 | `full_hash` mismatch |

## 4.2 `names`, `types`, `consts`, `decl`, `target`

The rules are the tables of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Sections 3 to 10 and [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6; each row names its check. Rule ids are `V4.nn` (names), `V5.nn` (types), `V6.nn` (consts and data), `V7.nn` (declarations), `V8.nn` (target), numbered in table order; the first test list in [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) Section 5 fixes the numbering when the implementation exists.

## 4.3 `cfg`, `ssa`, `typing`

| Rule id | Failure |
| :-: | :--- |
| V10.01 | block 0 has parameters, or is the target of an edge |
| V10.02 | a block has no terminator, or a terminator is not last |
| V10.03 | an edge target out of range; argument count differs from the target's parameter count |
| V10.04 | a block is unreachable from block 0 |
| V10.05 | `switch` cases not ascending or not unique, or a case value not representable |
| V10.06 | a `PAD` block reached by a normal edge, or without exactly one pointer parameter |
| V10.07 | `ret` operand count or type differs from the function result; `ret` in a `NORETURN` function |
| V11.01 | operand distance zero or larger than the number of defined values |
| V11.02 | operand definition does not dominate the use |
| V12.01 | operand types differ where the operation requires equality |
| V12.02 | operand or result not of the integer, float, pointer or vector class the operation requires |
| V12.03 | edge argument type differs from the parameter type |
| V12.04 | call argument count or type differs from the callee type (a `fnvar` callee: fixed part) |
| V12.05 | invalid memory order for the operation (for example `release` on a load); failure order of `cmpxchg` stronger than the success order |
| V12.06 | `gep.field` on a non-struct type or field index out of range |
| V12.07 | `fptoui` and relatives with a non-float operand; `trunc` to a wider type; `zext`/`sext` to a narrower type; `bitcast` between types of different size |
| V12.08 | `vec.shuffle` mask length or index out of range; vector element type not an integer or float |
| V12.09 | `async.await` operand not a `handle`; `tc.route` on a non-handle |
| V12.10 | `trap` reason outside 1 to 11 |

Dominance: block 0 dominates all; immediate dominators are computed in layout (reverse postorder) order with the iterative algorithm of Cooper, Harvey and Kennedy, or the Lengauer-Tarjan algorithm, both near-linear; because layout order is a reverse postorder the first pass already converges for reducible graphs, and irreducible graphs add a bounded number of passes (limit: 8, beyond which the module is rejected as `limits`).

## 4.4 `effects`, `eh`, `native`, `limits`

| Rule id | Failure |
| :-: | :--- |
| V13.01 | a `PURE` function contains a store, an atomic, a call to a non-`PURE` function, an `async.*`, `vmem.*` or `intr.*` operation |
| V13.02 | `INLINE_ALWAYS` and `INLINE_NEVER` together |
| V13.03 | a function with result type `never` reaches `ret` |
| V14.01 | `invoke` unwind edge target is not a `PAD` block |
| V14.02 | `resume` operand is not a pointer |
| V14.03 | `invoke`, `resume` or `PAD` used without feature `EH` |
| V15.01 | a native import's capability class is undefined, or not granted by the session |
| V16.01 | static frame (sum of constant-size `alloca` bytes at their **target-independent upper bound**) above the policy limit; values, blocks or instructions above the limits of Section 5 |

## 4.5 What "the VVM checks that apply" become

| VVM check | VBF counterpart |
| :--- | :--- |
| 1 `header` | 1 `container`, 3 `encoding`, 7 `decl` |
| 2 `profile` | 2 `features` |
| 3 `opcode` | 9 `opcode` |
| 4 `regbounds` | 11 `ssa` (operand bounds) |
| 5 `branch` | 10 `cfg` |
| 6 `consts` | 4 `names`, 5 `types`, 6 `consts` |
| 7 `typestate` | 11 `ssa` plus 12 `typing` (no lattice, because values have one type) |
| 8 `refmap` | **not applicable**: reference maps are derived at lowering |
| 9 `ownmove` | **not applicable**: see Section 4.8 |
| 10 `stack` | 16 `limits` |
| 11 `exc` | 14 `eh` |
| 12 `native` | 15 `native` |
| 13 `osr` | **not applicable**: OSR maps are a VM-lowering product |

## 4.6 Typing of values

Each value has one type for its whole life (SSA); there is no kind lattice, no join and no `BOT`/`TOP`. A type is computed per operation (Section 1 of [`6-operation-set.md`](6-operation-set.md)); block parameter types are declared; function parameter types come from the function type. Equality is structural.

## 4.7 Order of checks and fast rejection

Checks 1 to 3 run on bytes alone; 4 to 8 on the declaration sections; 9 to 16 on bodies; 17 and 18 on the optional debug and recovery sections. A reader that cannot afford to parse bodies (for example a size policy) can stop after check 8 and reject by policy.

## 4.8 What the verifier does not prove

| Not proved | Reason | Mitigation |
| :--- | :--- | :--- |
| borrow and ownership soundness (`$own`, `$move`, lifetimes) | borrow facts are erased before MIR output; re-proving them needs the source-level model | the producer is trusted only as far as the **seal** (a signed module comes from a key the policy trusts); an untrusted VBF module is memory-safe only in the sense that every operation is defined and every unsafe access is bounds-checked in checking builds; **PENDING CONVENTION (R8-VBF-05)**: carry move/drop facts so an independent re-check is possible |
| `$const_time` properties | no secret qualification in version 1 | **PENDING CONVENTION (R8-VBF-15)** |
| termination | not decidable | resource limits at run time, not verification time |
| equivalence with source | out of scope | conformance testing |

# 5. Resource Limits

The global limits of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 8 apply. Additional per-function limits enforced by `limits` (design defaults, tightened by policy):

| Quantity | Limit |
| :--- | :--- |
| blocks | `2^20` |
| values | `2^22` |
| instructions | `2^22` |
| edge arguments per terminator | 65535 |
| `switch` cases | 65535 |
| dominator passes (irreducible) | 8 |
| verification time | proportional to size; a policy wall-clock bound may abort with `ERR_INTERP_TIMEOUT` |
| memory during verification | at most a small constant factor of the module size plus per-function tables, bounded by `values` and `blocks` |

Exceeding a limit is a verification failure, never a crash or an allocation attempt beyond the limit.

# 6. Failure Payload

A failure is reported as one line (shape only, text stable within a release line):

```text
vbf.verify: check=<name> rule=<Vnn.nn> fn=<index|-> bb=<index|-> insn=<index|-> detail="<text>"
```

| Field | Meaning |
| :--- | :--- |
| `check` | the check name of Section 3 |
| `rule` | the stable rule id of Section 4 |
| `fn`, `bb`, `insn` | function index, block index, instruction index in the block (`-` when not applicable) |
| `detail` | short text; never contains module bytes beyond a bounded excerpt |

Payload texts are stable within a release line and tests compare them exactly (the VVM practice).

# 7. Mapping to the Error Registry

| Situation | Registry entry | Notes |
| :--- | :--- | :--- |
| verification failure in the VRE or a loader | `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) | payload of Section 6 |
| VBF read from the compiler cache or a `.virb`-profile file failed integrity or major check | `ERR_COMP_CACHE_CORRUPT` (`E9227`) | logged at warning level, treated as a miss, rebuild continues (compilation engine Section 16) |
| the VIR obtained from a verified VBF fails the VIR verifier after lowering starts, or a producer cannot express a name in the alphabet | `ERR_COMP_IR_VERIFY_FAILED` (`E9221`) | an ICE class entry; writes a reproducer bundle |
| target cannot lower the module (feature, variant, specialization, tier) | `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`) | |
| undefined import at link or lowering | `ERR_COMP_LINK_UNDEFINED_SYMBOL` (`E9224`) | |
| duplicate export across a link set | `ERR_COMP_LINK_DUPLICATE_SYMBOL` (`E9225`) | |
| relocation range at assembly | `ERR_COMP_RELOC_OVERFLOW` (`E9226`) | |
| capability not granted | `ERR_INTERP_SANDBOX_VIOLATION` (`E9463`) | |
| time or memory budget exceeded during verification | `ERR_INTERP_TIMEOUT` (`E9464`), `ERR_INTERP_MEMORY_LIMIT` (`E9465`) | |
| a DCVBF module fails check 18 `recovery` | a `DcvbfError` member ([`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md), `E7680..E7699`) as the cause of `ERR_INTERP_BYTECODE_VERIFY` | check name `recovery` |
| hash or signature mismatch against the seal manifest | the seal set's `SealError` entries | defined by [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) and its later files, not here |

Process exit statuses follow the unified CLI table ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 1.2): `1` for compile-class failures; `8` for signature or registry failures; `6` is reserved for checkpoint integrity and is **not** used for VBF; the VM-tool statuses `65` (verifier rejection) and `67` (load failure) are the closest precedents and are reused only by a `vbf`-aware VVM tool, **PENDING CONVENTION (R8-VBF-22)**.

# 8. Relation to the VVM Verifier

The VVM verifier checks a **runnable** image whose registers, frames and typestate are fixed; the VBF verifier checks a **portable** module whose registers are virtual and whose types are explicit. They share the structure (ordered checks, first failure wins, payload with check, function and position, exact texts) and the registry entry `ERR_INTERP_BYTECODE_VERIFY`, so tooling that handles one handles the other. A `.vmar` produced by the VM lowering is verified **again** by the VVM verifier at load; VBF verification does not replace it.

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`21-security-considerations.md`](21-security-considerations.md) · [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) · [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)
