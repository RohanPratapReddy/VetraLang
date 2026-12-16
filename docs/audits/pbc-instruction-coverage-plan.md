# pbc instruction coverage: audit and plan

Written 2026-12-15. Status: plan accepted by the owner; work starts after this file. Nothing below is built yet unless the status column says so.

## 1. Audit: what pbc emits against the manuals

Method: 58 compl test programs through `pbc --target=X -S` for each of the 28 targets, mnemonics read from the assembly text and compared with the manual-derived table `.dmp/.chips/instruction_tables/all_instructions.csv`. Nothing ran on non-x86 hardware and the assembly was not checked with an assembler. The sample is light on floating point, atomics and SIMD, so "emitted 0" means "not seen in this sample".

Limits of the sources: for x86, ARM, RISC-V, MIPS, PowerPC and the other large CPUs the table rows come from assembler output, not from the manuals. `.dmp` holds only x86 volume 3 (system programming), no x86 volume 2 and no Arm Architecture Reference Manual.

| Target | Manual mnemonics | Emitted | Emitted and in the manual |
|---|---|---|---|
| x86_64 | 1722 | 78 | 39 (AT&T against Intel names; understated) |
| arm64 | 1203 | 67 | 67 |
| riscv64 | 989 | 74 | 70 |
| riscv32 | 860 | 48 | 44 |
| powerpc | 611 | 61 | 59 |
| thumb | 818 | 50 | 44 |
| avr | 120 | 48 | 45 |
| msp430 | 88 | 40 | 33 |
| mips | 568 | 54 | 47 |
| loongarch64 | 1120 | 53 | 47 |
| hexagon, sparc, rx, arc | 394, 89, 105, 401 | 43, 48, 48, 50 | 9, 22, 23, 27 (name matching is rough here) |

Build failures: riscv32 and powerpc fail 15 of 58 programs, all for system calls (clear message). The other 32 and 16 bit targets fail 17 to 20 programs with "an instruction the X back end does not have", which does not name the instruction. PIC10 builds 0 of 58 (hardware limits).

### Missing groups

Missing on every target (never emitted, and the intermediate form has no operation to ask for them; it has rotate only):
- bit counting: popcount, count leading zeros, count trailing zeros
- byte and bit order: byte swap, bit reverse; bit field extract and insert
- fused multiply-add
- saturating add and subtract; DSP multiply-accumulate
- conditional select (only 13 x86 conditional set and move forms exist)
- crypto and CRC (AES, SHA, carry-less multiply, CRC, random numbers)

Weakly covered:
- vector and SIMD: only x86_64 and arm64 emit vector instructions, and only add, sub, and, or, xor, 16 bit multiply, equality compares on 16 byte blocks (`pbc/compile/machine/from_vbf/simd.vtra`); every other target goes lane by lane
- atomics and barriers: a handful per target; no ARM64 LSE (`cas`, `ldadd`, `swp`)
- block moves: `rep movsb` and `rep stosb` on x86, plain loops elsewhere
- privileged and system instructions: only reachable through inline assembly, and only x86 has an inline assembler (about 25 mnemonics)
- microcontrollers: the reference table (`pbc/shared/reference/data/micro.vtra`) holds 1 to 11 mnemonics per chip against 32 to 268 in the manuals; no multiply or divide forms, no bit-test or bit-set forms

Xtensa builds 38 of 58 but there is no instruction table for it in `.dmp`, only the ISA manual.

## 2. Plan

### 2.1 New operations
New numbers go after `VO_ASM=61`; existing numbers do not move; `VO_MAX` grows.

| Group | Operations | Without a native instruction |
|---|---|---|
| Bit counting | popcount, clz, ctz | inline sequence; clz and ctz of 0 give the bit width |
| Order | bswap (16, 32, 64), bitrev | shift and mask sequence |
| Bit fields | bext, bins (start, width) | shift and mask |
| Fused multiply-add | fma (f32, f64, one rounding) | software routine in the runtime; never a separate multiply and add |
| Saturating | sat_add, sat_sub, signed and unsigned, 8 to 64 bit | add or subtract, then clamp |
| Min, max, abs | integers and floats | compare and select; NaN rule below |
| Select | select cond, a, b | branch around a move |
| Atomics | swap, fetch add, and, or, xor, compare and swap, fence with an ordering argument | today's lock or loop form |

Crypto and CRC are not part of this change. They are algorithm kernels and belong in vlib on top of intrinsics, later.

### 2.2 Decisions (owner accepted my recommendations, 2026-12-15)
- fma on a target without it: a correct software routine (slow, exact), not a refusal.
- min and max with NaN: if either operand is NaN the result is NaN; a non-propagating variant only on request.
- CPU feature gating: popcnt, lzcnt, FMA (x86) and Zbb, Zicond (RISC-V) are used only when the target profile names them; the default profile uses the shared expansion.
- crypto and CRC: left out of this change.

### 2.3 Front end
- Language words for the new operations, following the naming rules (snake_case, no digits, no language names). First read how `bswap`, `rol`, `ror` are exposed today (`bswap` is a seed word in `compl/seedwords.vtra`) and match that.
- Add the operations to the VBF operation table and the compl encoder and decoder (the decoder names 121 of 196 documented operations).
- Extend `pbc/shared/machine_description/accepted_operations.vtra` in the same change: per target, "native instruction" or "inline sequence".

### 2.4 Lowering rule
- A shared pass expands each new operation into existing operations before any back end runs. Every target works from the first day. This is the always correct path.
- A back end overrides an operation with its native instruction. Removing the override falls back to the shared expansion.
- A target that cannot do an operation at all (fma without a float unit when no routine fits, atomics on PIC) refuses with an error that names the operation and the target. The same change makes the existing "an instruction the X back end does not have" message name the operation.

### 2.5 Native forms, in order
1. x86_64: popcnt, lzcnt or bsr, tzcnt or bsf, bswap, vfmadd231, cmov, lock xadd, xchg, cmpxchg, mfence (feature gated).
2. arm64: clz, rbit, rev, cnt, fmadd, csel, sqadd, sqsub, ubfx, bfi, LSE atomics with load-exclusive and store-exclusive fallback, dmb.
3. riscv64 and riscv32: Zbb (clz, ctz, cpop, rev8, min, max), fmadd, AMOs, fence (profile gated).
4. powerpc, thumb, mips, loongarch64: the forms each has (cntlzw, fmadd, isel, clz, rev, sel, and so on).
5. AVR, MSP430, 8051, STM8, PIC, C2000, PRU, MAXQ: shared expansion first; native forms (mul, bit set and test, swap) after the reference table has their rows.
6. GPUs: PTX popc, clz, brev, fma, min, max, atom; AMDGCN equivalents; SPIR-V OpBitCount, Fma and the rest.

### 2.6 Reference tables
`pbc/shared/reference/data/*.vtra` gets one row per new operation and target (`op/...` key, exact assembly template), as `op/ffma/f64` has in riscv.vtra.

### 2.7 Verification (after the code is written)
- Reference results: a table of inputs with edge cases (0, all ones, minimum value, NaN, width boundaries) and expected outputs computed in plain Vetra without the new operations; the same program run natively on x86_64 must match.
- Cross-target: build every target, check the assembly text, and check byte level with `llvm-mc` for ARM64, RISC-V and PTX (the byte-level checks still open from before). Nothing runs on non-x86 hardware; reports say so.
- Regressions: compl suite (529 pass, 15 known failures: array_bounds_trap, async_words, divzero_trap, err_attr_section, err_internal_member, err_layout_unknown_statement, err_modify_unknown_struct, err_repr_align, float_to_int_trap, float_to_unsigned_trap, layout_classes, list_view_escapes_kept, overflow_trap_dev, slice_bounds, sync_marks), the 36 program build matrix, the SPIR-V structure check, and the compiler rebuilding itself byte for byte.
- Rerun the audit of section 1 and compare the numbers.

### 2.8 Order of work and commits
1. Operation table, written list, shared expansion, operation-naming diagnostics.
2. Front-end words and encoder.
3. x86_64, arm64, riscv64, riscv32 native forms with reference rows.
4. powerpc, thumb, mips, loongarch64.
5. GPUs.
6. Microcontrollers.
7. Tests and the audit rerun.

Commits are made by explicit path after a stage, only when the owner says "make commits online". No pushes to main, no merges.

## 3. Notes for the work
- Uncommitted work from before this plan (SPIR-V gap lowerings and chip-target routing) is listed in the 2026-12-15 session summary: `pbc/compile/gpu/spirv/code.vtra`, `pbc/compile/lowering/verbs.vtra`, `pbc/command/main.vtra`, `pbc/command/vpi.vtra`, `pbc/compile/reader/run.vtra`, `pbc/shared/target_facts/names.vtra`, new `pbc/shared/machine_description/accepted_operations.vtra`. Keep those apart from the new work when committing.
- Seed-dialect restriction: code compiled in the first build stage by the seed compiler must avoid reserved words such as `any` and constants defined late in `vir.vtra`.
- Build: `sh .dmp/.scripts/vdk/tools/vcmd/build_compl.sh <dir>/compl` (about 3 to 4 minutes; exit 0 means the compiler and pbc rebuilt themselves byte for byte). Do not edit compl, `pbc/shared` or `pbc/command` while a build runs.
- Scratch from the audit: `/root/.tmp/audit3` (summary.tsv, used_<target>.txt, generated assembly, test containers).

## 4. Status log

### 2026-12-15, first stage (code written, tested on x86_64 only)

Findings that change the plan:
- The VBF operation set already assigns opcodes: popcnt 4C, clz 4D, ctz 4E, bswap 4F, bitrev 50, bext 51 and bdep 52 (parallel extract and deposit, not field extract), saturating add and subtract 23, 24, 28, 29, select 63, fma 6D, atomics 98 to A9 (docs/platform/vbf/6-operation-set.md). No new opcodes are invented; the work is the compiler words, the container writer, the decoder and the back ends.
- compl exposes operations as intrinsics (`__fsqrt64__` style) that emit VIR directly; there is no language word table to extend.
- A VIR operation has only a, b and imm, so a three operand operation (fma, select) needs the ARG-sequence form that VO_ASM uses. That is why fma and select are not in the first stage.
- Integer min, max and abs have no VBF opcode; they stay compare and select and are not new operations.

Done:
- VIR: VO_POPCNT 62, VO_CLZ 63, VO_CTZ 64, VO_BSWAP 65, VO_BITREV 66, VO_SATADD 67, VO_SATSUB 68 (imm 1 = signed), VO_MAX 69; the use and define predicates and the verifier know them (pbc/shared/container/vir.vtra); the unsupported-operation counter array was 64 entries and is now 128 (recovery_core.vtra).
- compl: intrinsics `__bit_count_T__`, `__bit_lead_T__`, `__bit_trail_T__`, `__bit_swap_T__`, `__bit_rev_T__` (unsigned T from u8 to u64) and `__sat_add_T__`, `__sat_sub_T__` (T from i8 or u8 to i64 or u64) (compl/bytecode/compiler.vtra, secrets.vtra).
- Container writer: the operations are written with the assigned opcodes (recovery_core.vtra); the decoder reads them (pbc/compile/reader/decode.vtra).
- Shared expansion: `vir_expand_bits` rewrites every operation the target has no native instruction for into plain operations (shifts, masks, adds, no multiply, no branch). It runs before the back end on every path: the container path (`reader/run.vtra`), the x86_64 direct path (`x86_64/linux.vtra`) and both chip paths (`from_vbf/module.vtra`, `from_vbf/virb.vtra`). `bo_native` is the single switch that says which target takes an operation natively; it is false everywhere, so every target uses the expansion today.
- Tests (in tests/vetrac/compl/lang): `bit_operations_reference`, `saturating_operations_reference`: 600 and 800 rounds against loop-based references, all widths; both pass natively on x86_64, and copies with a deliberately wrong reference fail. compl suite: 531 pass, the same 15 known failures.
- Build check: a program using every operation (compiled with `--no-prelude`) builds as assembly for 27 of the 28 targets and for nvptx64, amdgcn and spirv; PIC18 refuses it because the frame would exceed 3800 bytes.

Not done yet (next):
- native instructions: nothing is emitted natively; `bo_native` returns false. Order from section 2.5.
- fma, select (ARG-sequence form), bext and bdep, wider atomics, reference table rows, the byte-level checks.
- arm64, riscv64 and the chip outputs were not run on hardware or an emulator; only x86_64 was run.
- Programs that pull the compl prelude become flow containers that include the runtime (system calls); those do not build for firmware targets. This is older behaviour and is why the earlier matrix had 15 to 20 failures per chip target.

### Status: native forms
- x86_64-linux: byte swap (bswap, rol for 16 bits), leading zeros (bsr), trailing zeros (bsf) are emitted natively; both reference tests pass natively (compl suite 531 pass, the same 15 known failures).
- aarch64: count (fmov, cnt, addv, umov), leading zeros (clz), trailing zeros (rbit, clz, capped at the width), byte swap (rev, rev16), bit reverse (rbit, lsr) are emitted natively. The instruction words were checked against clang's assembler; the output has never run (no aarch64 machine here).
- Chip targets never take native forms (the chip path passes a false flag to the expansion pass).
- popcnt/lzcnt on x86_64 and Zbb on riscv are waiting for a target-feature profile.
- Feature switch: `pbc --features=zbb,popcnt` (context slot C_FEATURES, bits FEAT_ZBB, FEAT_POPCNT); none by default. x86_64 popcnt (F3 REX.W 0F B8) with `popcnt`; riscv64 clz, ctz, cpop, rev8 (Zbb, narrow widths adjusted with addi, minu, srli) with `zbb`. The reference test passes natively with `--features=popcnt`; the riscv64 words were checked against clang's assembler and never run.
- nvptx64: popc, clz, brev, prmt (byte swap), min (narrow trailing zeros) are emitted natively; PTX text only, never assembled (no ptxas here).
- amdgcn (gfx900): scalar s_bcnt1, s_flbit, s_ff1, s_brev with s_cselect/s_min/s_lshr for the widths; instruction words checked against clang's gfx900 assembler; byte swap stays on the shared expansion (no scalar byte swap).
- Not native yet: spirv (OpBitCount, OpBitReverse, GLSL FindUMsb), and the chip targets (powerpc, thumb, mips, loongarch64 and the MCUs), whose path goes through the chip IR and needs new IR operations plus a change in each chip's code.vtra.
- compl suite after these changes: 531 pass, the same 15 known failures.

### Status: fused multiply-add and conditional select
- Intermediate form: two operations with a third operand (VO_FMA, VO_SELECT); the third operand is a temporary named in the immediate field, marked by `vop_uses_c` and handled in the verifier, the simplifier, the inliner, the register scoring and the secrecy pass. Container opcodes 63 (select, shape vvv) and 6D (fma, shape fvvv) are accepted in the writer, the validator and the reader.
- compl: `__fma_f32__`, `__fma_f64__`, `__select_<u8..u64,i8..i64,f32,f64>__`.
- Software fallback (every target without the instruction, the default on x86_64 and every chip target): select is the mask form (no branch); fma for 64 bits is the exact product (Dekker) and the sum of three parts with the last addition rounded to odd; for 32 bits the exact double product and a round-to-odd sum. Exact for products and results in the normal range below 2^996; a non-finite operand or result gives the plain a * b + c (so an overflowing result is infinity, a NaN stays a NaN); results in the subnormal range can be off by one unit in the last place. 270 double and 260 single vectors (Python math.fma and exact fractions as the oracle) pass with the fallback and with the hardware instruction.
- Native fma: aarch64 fmadd, riscv64 fmadd.d and fmadd.s, nvptx64 fma.rn (words checked against clang's assembler, never run); x86_64 vfmadd213sd and vfmadd213ss with `--features=fma` (run natively). No native select yet (cmov, csel, selp stay on the mask form).
- A slot clash was found and fixed: the feature bits shared a context slot with the x86_64 back end's register cache; the earlier `popcnt` check on programs that pull the prelude therefore ran on the expansion. Rechecked with the new slot: the bit operation test has 4 popcnt instructions and passes.

### Status: minimum, maximum, absolute value, atomics
- `__min_<type>__`, `__max_<type>__` (u8 to u64, i8 to i64, f32, f64) and `__abs_<type>__` (signed integers, f32, f64) are front-end intrinsics built from compare and select, so they work on every target. NaN in either operand of min or max gives NaN; float abs clears the sign bit. Min or max of -0.0 and +0.0 returns whichever operand the compare picks. Test: `tests/vetrac/compl/lang/minimum_maximum_absolute_reference`. Suite after this: pass=534, the same 15 known failures.
- Wider atomics: already provided by `$atomic[T]` in `compl/prelude.vtra` (8, 16, 32, 64 bit; add, sub, and, or, xor, nand, min, max, exchange, compare and swap; word CAS loop for narrow widths). Native fetch-and/or/xor (lock and/or/xor, LSE ldclr/ldset/ldeor, amoand/amoor/amoxor, PTX atom.and/or/xor) would be speed only; not done. Acquire and release orderings are carried out as sequentially consistent.
- `accepted_operations.vtra` list updated for the new operations.
- Still open: bit extract and deposit, native select, reference-table rows, naming the operation in back-end errors, SPIR-V and chip-target natives, amdgcn byte swap and fma, 36-program build matrix.
