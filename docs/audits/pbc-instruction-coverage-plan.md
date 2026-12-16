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

### Status: bit fields, SPIR-V natives, error text
- `__bit_extract_<u8..u64, i8..i64>__(value, start, width)` and `__bit_insert_<u8..u64>__(value, field, start, width)` are front-end intrinsics built from shifts, masks and select (a width equal to the type width is handled). Signed extract sign-extends. Test: `tests/vetrac/compl/lang/bit_field_reference`. Suite: pass=535, the same 15 known failures. The two names in the plan, bext and bins, became these.
- SPIR-V native forms: fma as GLSL.std.450 Fma, popcount as OpBitCount, bit reverse as OpBitReverse (32 and 64 bit integers). Checked only by counting the instructions in the output; no spirv-val on this host. clz, ctz and byte swap stay on the shared expansion (FindUMsb is 32 bit only).
- Errors for an operation a back end has no code for now name it: "this VIR operation (name, number n) on target" (x86_64, aarch64, riscv64, nvptx64, amdgcn) through `vir_op_name` and `vir_unsupported_text` in `shared/container/vir.vtra`.
- Reference-table rows (`shared/reference/data`): not added. The table is read by the table-driven chip back ends under keys such as `op/ffma/f64`; those back ends never receive the new operations (the expansion runs first), so a row would never be read. Add rows together with native chip forms.
- A mini build matrix (the five new tests on six targets, release profile for SPIR-V): all compile on x86_64, aarch64, riscv64, nvptx64, amdgcn. SPIR-V refuses the big tests for reasons outside these operations (casts from some types not lowered, more than 4000 temporaries in the fma test, checked integer operations under the dev profile). The original 36-program matrix definition was lost with an earlier context; it has not been rerun.

### Status: native select, AMD byte swap and fma
- Select is native on x86_64 (test, mov, cmovne: bytes 48 0F 45 C1 in the output), aarch64 (cmp, csel; both words checked with clang) and nvptx64 (setp, selp.b64). riscv64 (without Zicond), amdgcn and SPIR-V keep the mask expansion.
- amdgcn: byte swap (16, 32, 64 bit) by v_perm_b32 with a byte selector, and fma by v_fma_f32 and v_fma_f64; the opcodes and operand words were taken from clang's gfx900 assembler. The output was inspected; nothing was run on a device.
- Suite: pass=535, the same 15 known failures.
- Still open: native forms for chip targets (powerpc, thumb, mips, loongarch64, the microcontrollers), SPIR-V clz, ctz and byte swap, riscv64 select with Zicond, the original 36-program matrix.

### Status: native forms on chip targets (code written; chip output not run)
- New chip operation `IR_BIT_UNARY` (number 70, kind in c: `BU_COUNT`, `BU_LEADING`, `BU_TRAILING`, `BU_SWAP`, `BU_REVERSE`) in `compile/machine/common/layout.vtra`; `from_vbf/instructions.vtra` turns the five bit operations into it.
- Which operations a chip takes natively is a bit set made by `na_bit_mask` (`from_vbf/targets.vtra`, bits 0-4 for values of up to 32 bits, bits 8-12 for 64 bit) and kept in the context slot `C_CHIP_BITS` (5808); the shared reader (`bo_chip_native`, `vir_expand_bits(cx, 2)`) cannot see the chip constants, which are built after it. `vir_expand_bits` now takes 0 (none), 1 (machine code targets) or 2 (chip path).
- LoongArch64: clz, ctz, revb, bitrev at all widths (no count of ones). MIPS32r2: clz, ctz (32 minus clz of not x and x minus one), byte order by wsbh and rotr; 64 bit byte order only. Thumb: rev on ARMv6-M, ARMv8-M base and ARMv6K; clz, rbit and rev on the Thumb 2 cores (ARMv7-M, v7E-M, v8-M main, v7-A, v7-R), values of up to 32 bits (64 bit byte order too).
- Checked: the compiler rebuilds itself; the LoongArch64 and MIPS output for a small program holds the new instructions (clz.w, ctz.w, revb.2w, revb.2h, revb.d, bitrev.w; clz, wsbh, rotr), and every instruction form was assembled by clang for loongarch64, mipsel (mips32r2), thumbv7m and thumbv6m. Not checked: Thumb in a program (the core is not set on the pbc command line, so the mask is empty and the expansion is used), execution on any chip.
- Not done: count of ones on any chip; powerpc (cntlzw, popcntw), riscv32 (Zbb), hexagon, sparc, m68k, xtensa, tricore, sh4, arc and the 8 and 16 bit chips. They keep the shared expansion. fma and select on chips: not done.

### Status: chip native forms, second round
- Thumb: a core that is not named is built by the assembler as ARMv8-M main (`assembler_args`), so it now counts as a Thumb 2 core: clz, rbit and rev are used by default; only ARMv6-M, ARMv8-M base and ARMv6K get rev alone, ARMv4T and ARMv5TE none. (The first round left the default core out, so Thumb never took a native form.) Output of a test program holds `clz`, `rbit`, `rev`; the whole file assembles with clang (thumbv8m.main) apart from the generic `_start` stub that every non-described chip gets (lines like `li %r3, 0`, not mine).
- Hexagon: cl0, ct0, brev, swiz (byte order) and popcount; count, bit reverse and byte order also at 64 bit, zeros at up to 32 bits. PowerPC: cntlzw for the leading zeros and, with it, the trailing zeros, up to 32 bits (no popcntw: not in every PowerPC core). The PowerPC output assembles with clang; Hexagon's instruction forms were checked with clang before the code was written.
- Still on the shared expansion: riscv32 (needs Zbb named; the chip path has no feature switch), sparc, m68k, xtensa, tricore, sh4, arc and the 8 and 16 bit chips; count of ones on every chip but Hexagon; fma and select on every chip.

### Status: chip native forms, third round (code and builds only; nothing run)
- The generic start up code in `na_entry` was written for PowerPC and was given to every target that is not x86_64, arm64 or RISC-V (Thumb, Hexagon, MIPS and the others got `li %r3, 0`). Such a unit now carries one comment line saying that the target needs a chip description for start up code.
- riscv32: count, leading and trailing zeros and the byte order of up to 32 bits through the B extension (cpop, clz, ctz, rev8, inside `.option arch, +zbb`), only when `--features=zbb` is given (`na_bit_mask` now takes the features). Instruction forms assembled with clang earlier; the pbc output was not looked at.
- SH-4: byte order of 16, 32 and 64 bit values (swap.b, swap.w). TriCore: leading zeros of up to 32 bits (clz, extr.u, add). Neither assembler is on this host: the text is from the manuals and unchecked.
- Not done: sparc, m68k, xtensa, arc and the 8 and 16 bit chips (no instruction known to be in every core of the family, or no assembler here to check one); count of ones except Hexagon and riscv32 with Zbb; fma and select on every chip (the chip back ends without a float unit take float operations as integer code, and riscv32 and PowerPC have no float).
- Checks owed: run the chip output of every target above through its assembler, and the suite once more; both were left out on request.

### Status: conditional move on chips, and what the chip documents allow (code and builds only)
- New chip operation `IR_SELECT` (71): d is the value of b when a is not zero, else the value of the temporary named in c. Mask bit 16 is a move of up to 32 bits, bit 24 of 64 bits. Written for MIPS (movn on both words), LoongArch64 (maskeqz, masknez, or), Hexagon (cmp.eq, mux), TriCore (cmov through d15) and the Thumb 2 cores of up to 32 bits (cmp, it ne, movne). The instruction forms come from the instruction table (`.dmp/.chips/instruction_tables`, rows "extracted from manual" or "checked with assembler"); nothing was assembled or run.
- Found in the chip documents and not coded, with the reason:
  - SPARC V8 (the target of the build): no count, swap or move instruction; `popc` is V9 only.
  - ColdFire: BITREV, BYTEREV and FF1 exist (CFPRM) but only on the later ISA versions; the chip registry holds no ISA key for m68k, so a build for a 68000 would get an instruction it lacks.
  - Xtensa: NSAU is an option of the core (the Miscellaneous Operations option), MOVEQZ and MOVNEZ are in the core; the registry names no option per chip (an ESP8266 differs from an ESP32), so no mask can be made without a new key in the chip description.
  - ARC (ARCv2 EM and HS): FFS, FLS, NORM and SWAP exist; the rows hold no description (SWAP exchanges the 16 bit halves, not the bytes), so the edge cases (zero input) are not known.
  - TriCore POPCNT.W exists only from TC1.6.2; the registry holds one generic tricore chip with no core version.
  - MSP430 SWPB and PIC24 SWAP exchange the two bytes of a 16 bit word; the emitters of those chips were not read for a 16 bit byte swap.
  - fma: no chip of the chip path has a float unit in this path (floats are integer code), so nothing to attach it to.

### Status: chip forms from the manuals, second part (code and builds only)
- New feature names in `--features`: `coldfire_bits` (m68k), `nsau` (xtensa), `bitscan` (arc); `popcnt` now also gates TriCore POPCNT.W, `zbb` also riscv32. They stand in for the missing core keys in the chip registry: a build names the option its core has, and without it the shared expansion is used.
- ColdFire (CFPRM, ISA_A+ and ISA_C): BITREV, BYTEREV, FF1 as opcode words (FF1 answers 32 for zero); leading zeros FF1, trailing zeros FF1 of the reversed bits with a guard bit for narrow values, 64 bit swaps by the register pair.
- Xtensa: NSAU for leading and trailing zeros (with `nsau`); MOVNEZ select always (core instruction).
- ARC (EM manual): FLS and FFS with the Z flag and add.z for the zero case, with `bitscan`. SWAP is not used (it swaps the 16 bit halves, not bytes); byte order stays on the shared expansion.
- MSP430 SWPB and PIC24 SWAP/EXCH: byte order of 16, 32 and 64 bit values.
- TriCore: POPCNT.W for the count of ones (with `popcnt`), 64 bit by the sum of both words.
- SPARC V8 has no such instruction; fma on chips has no float unit to attach to.
- Not run: suite, assembler checks (no assembler for xtensa, arc, msp430, pic24, tricore; ColdFire opcode numbers unverified), any chip execution.

### Status: SPIR-V zeros, riscv64 Zicond, Thumb 64 bit select, ARC byte order, chip options (code and builds only)
- SPIR-V: leading zeros as (width - 1) minus GLSL FindUMsb, trailing zeros as UMin of FindILsb and the width, for values of up to 32 bits (narrow values are cut to their width first). No byte swap instruction exists in SPIR-V, so that stays on the shared expansion; 64 bit zero counts too (FindUMsb and FindILsb take 32 bit operands).
- riscv64: native conditional move with czero.eqz, czero.nez and or, when `--features=zicond` is named.
- Thumb 2: the conditional move also covers 64 bit values (two passes of cmp, it ne, movne).
- ARC: SWAPE (the swap option) for the byte order, `--features=swape`; 16 bit moved down, 64 bit with the words exchanged.
- Chip registry: new setting `options` (comma separated names of `--features`). The chip description feeds `na_bit_mask`, so a chip names its own options instead of the command line. Set for esp32 and esp8266 (`nsau`; XCHAL_HAVE_NSA is 1 in the core configuration headers of the maker, also inherited by the s2 and s3). Not set for ARC, TriCore or ColdFire chips: the manuals list the options as optional and no source in the folder says which a given chip has.
- Still not coded: SPARC V8 (no instruction), fma on chips (no float unit).
- Checks owed: suite, assembler checks, execution (not run on request).
