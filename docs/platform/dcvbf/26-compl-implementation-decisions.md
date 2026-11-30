# DCVBF AND VBF CORE: DECISIONS TAKEN BY THE REFERENCE COMPILER (compl)

- **NOTE**: This file lists every place where the implementation in `vetra/vdk/tools/vetrac/compl` had to choose because a convention is pending, a section is not built, or the compiler has no information the format asks for. Each row names the default that was taken so that it can be changed in one place. Written 2026-11-30 while the owner was away; nothing here changes a normative file.
- **NOTE (status)**: what is built is in Section 1; what is not built is in Section 3; the questions for the owner are in Section 4.

## 1. Built

| Area | State |
| :--- | :--- |
| VBF core declaration sections | `META`, `IMPI` (native modules), `TYPS`, `CNST` (data addresses only), `DATA`, `ENTY`; function bodies `FLOW` in SSA with canonical block order |
| canonical forms | dead pure instruction removal, immediate forms, `neg`, fused compare and branch, `ret.i`, `store.i`, `load.n`, `store.n`, compact constants, types and constants numbered in order of first use |
| verifier | `compl --verify-core FILE [--canonical]` |
| back end | reads the core only (the provisional function section exists only in the bootstrap compiler) |
| DCVBF | manifest, wraps for tier 1 and tier 2 keys, sections `RSRC`, `RNAM`, `RTX1`, `RTX2`; sealing with XChaCha20-Poly1305 in segments; VLZ inner compression |
| certificates | `VCERT` files per `seal/12`: issue, parse, chain validation (signatures, validity, CA and path length, scope and constraint narrowing, subject binding, constraints `recovery_hashes` and `recovery_max_tier`) |
| authorization | at emission (`--recipient-vc`) and at recovery (`--dcv-recover --vc ... --anchor`) |
| commands | `--emit-dcvbf`, `--dcv-recover`, `--dcv-strip`, `--dcv-inspect`, `--vc-issue`, `--vc-verify`, `--verify-core`, `--crypto` |

## 2. Defaults taken where a convention is pending

| Pending item | Default taken | Where |
| :--- | :--- | :--- |
| `R14-VBF2-09` native namespace ids | namespace 1 = Linux system call table (ordinal = call number), namespace 2 = processor services (1 time stamp counter, 2 pause) | `vbfcore` writer, `core_backend` reader |
| `R8-VBF-09` capability classes of natives | 1 files for most calls, 2 memory for `mmap` family, 3 exit for `exit` and `exit_group`; processor services use 1 | writer |
| trap reasons of the compiler | overflow to 2, divide by zero to 1, no match to 8, unreachable to 7, bounds to 6 | writer and `lw_trap_kind` |
| shifts | the `.def` forms in every profile: the language gives 0 (the sign fill) for a count at least the width, also in `$dev` | writer |
| dictionary of the text streams | `RTX1` uses `dict_id 0`; `RTX2` uses `dict_id 2` primed with the plaintext of `RTX1` only (dictionary 1 of the spec is not frozen, so it counts as empty) | `dcv_build` |
| fidelity | the compiler keeps no syntax tree, so the canonical text is empty (tool line `compl-no-tree/1`) and the layout script of each file inserts the whole file: `fidelity` 2 is claimed and checked by the recovery (byte identical), but no `RAST` exists | `dcv_build` |
| names | `RNAM` holds the local function names that fit the symbol set; a function whose name does not (operators, instances) has no row | `dcv_build` |
| wraps | `--recipient` wraps the tier 1 key and the master key to the key; `--recipient-tier1` adds a tier 1 wrap for a second key; wraps sorted by key id and tier | `dcv_build` |
| `recovery_policy` | always 1 (recoverable only with a VC authorizing source recovery); `recovery_authority` zero unless `--authority` | `dcv_build` |
| raw keys | `--recipient KEY` and `--dcv-recover --raw-key` exist for the first stage (owner decision); the tool prints a warning that no authorization was checked | `dcv_build`, `dcv_recover_cli` |
| certificate scope bits and constraint tags | exactly the tables of `seal/12` | `vc_*` |
| revocation | not built: validation prints a warning and treats the chain as unrevoked | `vc_validate` |
| time | the local clock (`$sys_time`) unless `--at N` | commands |
| `vcfpack` (header.pdf container) | magic `0xCF`, version flags `0x10`, CRC-4 polynomial x^4 + x + 1, SEC-DED over the non power of two positions of a 71 bit Hamming code; Reed-Solomon polynomial `0x11D` with roots alpha^0 up to alpha^(2t-1) | `vcfpack.vtra` |

## 3. Not built

| Item | Why |
| :--- | :--- |
| `RAST`, `RMAP`, `RTRV`, `RLIT`, `RIMP`, `RRES` | the compiler has no syntax tree and does not keep spans, comments or literal spellings; the byte identical recovery above does not need them |
| data that holds addresses (vtables, tables of strings) | the constant pool has no kind for a function address or a data address inside data; a module that has such data keeps the provisional function section and has no `FLOW` (the bootstrap path) |
| global variables | `gaddr` and the global entity rows are not written |
| block parameters in the back end | the verifier accepts them, the lowering refuses them (the writer produces none) |
| `switch`, `invoke`, vectors, aggregates, `srem.fl`, `fabs`, float predicates other than `oeq`, `une`, `olt`, `ole`, `ogt`, `oge` | no producer or consumer yet |
| `trap.if`, `bounds` canonical forms | the three trap terminators of the compiler stay as blocks |
| `dcvbf_extra_hash` separate from the full hash | `DCVW` is inside the full hash, so rewrapping changes it |
| dual control, `recovery_modules`, `recovery_publishers`, `product_prefixes` | need a seal manifest or approvals; a certificate that states them is refused for recovery |
| `ecc_mode` BCH or erasure, `stripe_parity` above 0 (vcfpack) | refused by the tool |

## 4. Questions for the owner

1. How is data that holds addresses to be written in the core: a new constant kind (function address, data address inside data), or an initializer function convention (`R6-VVM-12`)?
2. Is the degenerate fidelity 2 (empty canonical text, whole file inserted) acceptable until a tree exists, or should recovery stay unavailable without `RAST`?
3. Dictionary 1 of the text streams: when is it frozen?
4. Should the language shift semantics (0 for a count of at least the width) become the profile independent rule in `vbf/6`, instead of `.trap` in `$dev`?
