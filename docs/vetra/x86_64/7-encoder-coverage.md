# VETRA STAGE 0 x86-64 ENCODER: COVERAGE TABLE

- **NOTE**: this file lists every mnemonic the stage 0 assembly encoder (`vetra/platform/vdk/seed/src/encoder.inc`, data `encoder_tables.inc`) can encode, with the number of forms and the encoding class. It is generated from `vetra/platform/vdk/tools/encoder_forms_*.table` by `awk -v mode=coverage -f vetra/platform/vdk/tools/encoder_forms.awk` and is add-only next to the other files of this folder (conversion tables 1-6).
- **NOTE (what is verified)**: all 4,915 forms are checked by 338,948 known answers computed with GNU as 2.46 + objdump (`vetra/tests/platform/vdk/seed/encoder/cases.table`; 64-bit, 32-bit and 16-bit mode for the legacy forms, 32-bit mode for the VEX/EVEX/XOP forms that exist there, REX2 register variants) plus a decode check (`decode.table`). Forms whose preferred GNU encoding differs are tested through the alternate GNU spelling: `mov` with moffs through `movabs`, `enter`, the x87 `st(i)` destination forms (GNU as assembles `fsub st(i),st` as `dc e8+i`, `fsubr` as `dc e0+i`), and EVEX `vmovq` store `d6` by disassembly text (GNU as prefers `66 W1 7e`). Memory-only tests (flag `N`) cover forms GNU as never selects for register operands (preferred encodings: `r/m,r` over `r,r/m` for ALU, `mov` and `xchg`; load over store form for `movaps/movups/vmov*`; REX2 over EVEX for APX register operands without a new destination).
- **MPX (reference only)**: GNU as 2.46 and llvm-mc 21 cannot assemble MPX (removed from both). The forms `bndmk bndcl bndcu bndcn bndmov bndldx bndstx` are encoded from the Intel opcode map (`0F 1A`/`0F 1B` with F3/F2/66/none prefix) and verified by decoding: the test disassembles the encoder bytes with `objdump -d` (which still decodes MPX) and compares the text with the expected Intel text (`decode.table`, flag `M`).
- **Not assemblable and not encoded**: AMX-TRANSPOSE (`t2rpntlvwz0..`, `ttdpbf16ps`, `tconjtfp16`, `ttransposed`, `tcmmimfp16ps` transposed forms), AMX-FP8 `tdpfp8ps` spellings other than `tdpbf8ps tdphf8ps tdphbf8ps tdpbhf8ps`, the pre-final AVX10.2 spellings (`vaddnepbf16`, `vcvtne2ph2bf8`, `vcvtnebf162ibs`): GNU as 2.46 rejects them, they are superseded by the final spellings listed here, and there is no second assembler on the host to serve as oracle.
- **Encoding classes**: `legacy` = optional prefixes, REX or REX2 (D5, registers r16..r31), 0F/0F38/0F3A escape, opcode, ModRM, SIB, displacement, immediate (3DNow: `0F 0F /r` plus the suffix opcode byte); `vex` = C5/C4 prefix (maps 0F, 0F38, 0F3A, 5); `evex` = 62 prefix with opmask, zeroing, broadcast, rounding/sae and disp8*N compression (maps 0F, 0F38, 0F3A, 5, 6); `xop` = 8F prefix (AMD, maps 8, 9); `apx-evex` = promoted EVEX map 4 (new data destination, no-flags, ccmp/ctest conditions, cfcmov, setzu, push2/pop2). The encoder has a mode field (64-bit, 32-bit, 16-bit: operand-size prefix toggling, 16-bit ModRM addressing, rel16 and far pointer immediates).
- **Operand shape letters**: `R` ModRM.reg, `V` VEX/EVEX.vvvv, `M` ModRM.rm or memory, `O` opcode+register, `S` is4 register, `I` immediate, `J` relative; types `b w d q` general register, `x y z` xmm ymm zmm, `k` opmask, `p` mmx, `s` st(i), `t` tile, `n` bound register, `m` memory only; `.n` after a type is the memory operand size in bits. Feature = the CPUID gate (`base` = baseline x86-64).
- **Seed use**: the integer, SSE2 scalar, atomic, fence and system forms are what the self-hosted compiler needs from the seed (construct classes `EF_*` in `emitter_forms.inc`); the SIMD, AVX-512, AVX10, AMX and APX forms are the instruction set for the Vetra-level assembler and the Stage-2+ lowerings of files 3-6.

## Counts

| Group | Table | Forms |
| :--- | :--- | --: |
| integer, bit, string, stack, control, system, atomics, BMI, ADX, xsave | `encoder_forms_integer.table` | 720 |
| CET, TSX, far transfers, 32-bit mode only forms, VMX, SVM, ring 0 and newer system instructions | `encoder_forms_system.table` | 102 |
| x87 | `encoder_forms_x87.table` | 131 |
| MMX, SSE, SSE2, SSE3, SSSE3, SSE4.1, SSE4.2, AES, PCLMUL, SHA, GFNI | `encoder_forms_sse.table` | 383 |
| AVX, AVX2, FMA, F16C, VAES, mask registers, AMX | `encoder_forms_avx.table` | 737 |
| AVX-512 F VL BW DQ CD VNNI BF16 VPOPCNTDQ BITALG | `encoder_forms_evex.table` | 1,196 |
| AVX-512 VBMI VBMI2 IFMA, AVX512-FP16, vector GFNI/VAES/VPCLMULQDQ, AVX-VNNI (INT8, INT16), AVX-IFMA, AVX-NE-CONVERT, SHA512, SM3, SM4 | `encoder_forms_evexmore.table` | 306 |
| XOP, FMA4 | `encoder_forms_amd.table` | 139 |
| APX (push2/pop2, jmpabs, new data destination, no-flags, ccmp/ctest) | `encoder_forms_apx.table` | 619 |
| AVX10.1/10.2 (BF16, FP8 conversions, saturating conversions, minmax, IBS, VNNI INT8/INT16, comx), AMX-FP8/TF32/MOVRS/AVX512, MOVRS, VP2INTERSECT, 4FMAPS, 4VNNIW, AVX512PF/ER, 3DNow/3DNow+, MPX, APX cfcmov/setzu/imulzu/pushp/popp, HRESET, PCONFIG, SGX, PREFETCHI, RAO-INT, CMPccXADD, MSRLIST, WRMSRNS, LKGS, SEV-SNP, FRED, PTWRITE | `encoder_forms_newest.table` | 582 |

## Mnemonics

| mnemonic | forms | encoding | feature | operand shapes (first forms) |
| :-- | --: | :-- | :-- | :-- |
| `vfmaddps` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmaddpd` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmaddss` | 2 | vex  | fma4 | `Rx,Vx,Mx.32,Sx; Rx,Vx,Sx,Mx.32` |
| `vfmaddsd` | 2 | vex  | fma4 | `Rx,Vx,Mx.64,Sx; Rx,Vx,Sx,Mx.64` |
| `vfmsubps` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmsubpd` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmsubss` | 2 | vex  | fma4 | `Rx,Vx,Mx.32,Sx; Rx,Vx,Sx,Mx.32` |
| `vfmsubsd` | 2 | vex  | fma4 | `Rx,Vx,Mx.64,Sx; Rx,Vx,Sx,Mx.64` |
| `vfnmaddps` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfnmaddpd` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfnmaddss` | 2 | vex  | fma4 | `Rx,Vx,Mx.32,Sx; Rx,Vx,Sx,Mx.32` |
| `vfnmaddsd` | 2 | vex  | fma4 | `Rx,Vx,Mx.64,Sx; Rx,Vx,Sx,Mx.64` |
| `vfnmsubps` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfnmsubpd` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfnmsubss` | 2 | vex  | fma4 | `Rx,Vx,Mx.32,Sx; Rx,Vx,Sx,Mx.32` |
| `vfnmsubsd` | 2 | vex  | fma4 | `Rx,Vx,Mx.64,Sx; Rx,Vx,Sx,Mx.64` |
| `vfmaddsubps` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmaddsubpd` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmsubaddps` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfmsubaddpd` | 4 | vex  | fma4 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vfrczps` | 2 | xop  | xop | `Rx,Mx.128; Ry,My.256` |
| `vfrczpd` | 2 | xop  | xop | `Rx,Mx.128; Ry,My.256` |
| `vfrczss` | 1 | xop  | xop | `Rx,Mx.32` |
| `vfrczsd` | 1 | xop  | xop | `Rx,Mx.64` |
| `vpcmov` | 4 | xop  | xop | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy; Rx,Vx,Sx,Mx.128` |
| `vpperm` | 2 | xop  | xop | `Rx,Vx,Mx.128,Sx; Rx,Vx,Sx,Mx.128` |
| `vpcomb` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomw` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomq` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomub` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomuw` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomud` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vpcomuq` | 1 | xop  | xop | `Rx,Vx,Mx.128,Ib` |
| `vphaddbw` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddbd` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddbq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddwd` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddwq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphadddq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddubw` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddubd` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddubq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphadduwd` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphadduwq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphaddudq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphsubbw` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphsubwd` | 1 | xop  | xop | `Rx,Mx.128` |
| `vphsubdq` | 1 | xop  | xop | `Rx,Mx.128` |
| `vpshlb` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshlw` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshld` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshlq` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshab` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshaw` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshad` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vpshaq` | 2 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128` |
| `vprotb` | 3 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128; Rx,Mx.128,Ib` |
| `vprotw` | 3 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128; Rx,Mx.128,Ib` |
| `vprotd` | 3 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128; Rx,Mx.128,Ib` |
| `vprotq` | 3 | xop  | xop | `Rx,Mx.128,Vx; Rx,Vx,Mx.128; Rx,Mx.128,Ib` |
| `vpmacssww` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacsswd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacssdql` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacssdd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacssdqh` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacsww` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacswd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacsdql` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacsdd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmacsdqh` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmadcsswd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `vpmadcswd` | 1 | xop  | xop | `Rx,Vx,Mx.128,Sx` |
| `push2` | 1 | apx-evex  | apx | `Vq,Mq` |
| `pop2` | 1 | apx-evex  | apx | `Vq,Mq` |
| `jmpabs` | 1 | legacy  | apx | `Iq` |
| `add` | 42 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `or` | 42 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `adc` | 34 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `sbb` | 34 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `and` | 42 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `sub` | 42 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `xor` | 42 | apx-evex legacy  | apx base | `Vb,Mb.8,Rb; Vw,Mw.16,Rw; Vd,Md.32,Rd` |
| `inc` | 10 | apx-evex legacy  | apx base | `Vb,Mb.8; Vw,Mw.16; Vd,Md.32` |
| `dec` | 10 | apx-evex legacy  | apx base | `Vb,Mb.8; Vw,Mw.16; Vd,Md.32` |
| `neg` | 8 | apx-evex legacy  | apx base | `Vb,Mb.8; Vw,Mw.16; Vd,Md.32` |
| `not` | 8 | apx-evex legacy  | apx base | `Vb,Mb.8; Vw,Mw.16; Vd,Md.32` |
| `imul` | 16 | apx-evex legacy  | apx base | `Vw,Rw,Mw.16; Vd,Rd,Md.32; Vq,Rq,Mq.64` |
| `rol` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `ror` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `rcl` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `rcr` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `shl` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `shr` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `sar` | 24 | apx-evex legacy  | apx base | `Vb,Mb.8,Ib; Vw,Mw.16,Ib; Vd,Md.32,Ib` |
| `ccmpo` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpno` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpb` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpae` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpe` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpne` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpbe` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpa` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmps` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpns` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpt` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpf` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpl` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpge` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmple` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ccmpg` | 15 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctesto` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestno` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestb` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestae` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `cteste` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestne` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestbe` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctesta` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctests` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestns` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestt` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestf` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestl` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestge` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestle` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `ctestg` | 8 | apx-evex  | apx | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `vaddps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vaddpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vaddss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vaddsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vmulps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vmulpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vmulss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vmulsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vsubps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vsubpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vsubss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vsubsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vminps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vminpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vminss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vminsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vdivps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vdivpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vdivss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vdivsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vmaxps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vmaxpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vmaxss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vmaxsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vandps` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vandpd` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vandnps` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vandnpd` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vorps` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vorpd` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vxorps` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vxorpd` | 5 | vex evex  | avx avx512dq | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vunpcklps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vunpcklpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vunpckhps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vunpckhpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vsqrtps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vsqrtpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vsqrtss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vsqrtsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vrsqrtps` | 2 | vex  | avx | `Rx,Mx.128; Ry,My.256` |
| `vrsqrtss` | 1 | vex  | avx | `Rx,Vx,Mx.32` |
| `vrcpps` | 2 | vex  | avx | `Rx,Mx.128; Ry,My.256` |
| `vrcpss` | 1 | vex  | avx | `Rx,Vx,Mx.32` |
| `vcmpps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rk,Vx,Mx.128,Ib` |
| `vcmppd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rk,Vx,Mx.128,Ib` |
| `vcmpss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32,Ib; Rk,Vx,Mx.32,Ib` |
| `vcmpsd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64,Ib; Rk,Vx,Mx.64,Ib` |
| `vshufps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vshufpd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vcomiss` | 2 | vex evex  | avx avx512f | `Rx,Mx.32; Rx,Mx.32` |
| `vcomisd` | 2 | vex evex  | avx avx512f | `Rx,Mx.64; Rx,Mx.64` |
| `vucomiss` | 2 | vex evex  | avx avx512f | `Rx,Mx.32; Rx,Mx.32` |
| `vucomisd` | 2 | vex evex  | avx avx512f | `Rx,Mx.64; Rx,Mx.64` |
| `vmovups` | 10 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Mx.128,Rx` |
| `vmovupd` | 10 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Mx.128,Rx` |
| `vmovaps` | 10 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Mx.128,Rx` |
| `vmovapd` | 10 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Mx.128,Rx` |
| `vmovdqa` | 4 | vex  | avx | `Rx,Mx.128; Ry,My.256; Mx.128,Rx` |
| `vmovdqu` | 4 | vex  | avx | `Rx,Mx.128; Ry,My.256; Mx.128,Rx` |
| `vmovss` | 6 | vex evex  | avx avx512f | `Rx,Vx,Mx; Rx,Mm.32; Mm.32,Rx` |
| `vmovsd` | 6 | vex evex  | avx avx512f | `Rx,Vx,Mx; Rx,Mm.64; Mm.64,Rx` |
| `vmovlps` | 2 | vex  | avx | `Rx,Vx,Mm.64; Mm.64,Rx` |
| `vmovhps` | 2 | vex  | avx | `Rx,Vx,Mm.64; Mm.64,Rx` |
| `vmovlpd` | 2 | vex  | avx | `Rx,Vx,Mm.64; Mm.64,Rx` |
| `vmovhpd` | 2 | vex  | avx | `Rx,Vx,Mm.64; Mm.64,Rx` |
| `vmovhlps` | 1 | vex  | avx | `Rx,Vx,Mx` |
| `vmovlhps` | 1 | vex  | avx | `Rx,Vx,Mx` |
| `vmovddup` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.64; Ry,My.256; Rx,Mx.64` |
| `vmovshdup` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vmovsldup` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vmovd` | 4 | vex evex  | avx avx512f | `Rx,Md.32; Md.32,Rx; Rx,Md.32` |
| `vmovq` | 10 | vex evex  | avx avx512f | `Rx,Mq; Mq,Rx; Rx,Mx.64` |
| `vmovntdq` | 5 | vex evex  | avx avx512vl avx512f | `Mm.128,Rx; Mm.256,Ry; Mm.128,Rx` |
| `vmovntps` | 5 | vex evex  | avx avx512vl avx512f | `Mm.128,Rx; Mm.256,Ry; Mm.128,Rx` |
| `vmovntpd` | 5 | vex evex  | avx avx512vl avx512f | `Mm.128,Rx; Mm.256,Ry; Mm.128,Rx` |
| `vmovntdqa` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mm.128; Ry,Mm.256; Rx,Mm.128` |
| `vlddqu` | 2 | vex  | avx | `Rx,Mm.128; Ry,Mm.256` |
| `vmovmskps` | 2 | vex  | avx | `Rd,Mx; Rd,My` |
| `vmovmskpd` | 2 | vex  | avx | `Rd,Mx; Rd,My` |
| `vpmovmskb` | 2 | vex  | avx2 | `Rd,Mx; Rd,My` |
| `vmaskmovdqu` | 1 | vex  | avx | `Rx,Mx` |
| `vcvtsi2ss` | 4 | vex evex  | avx avx512f | `Rx,Vx,Md.32; Rx,Vx,Mq.64; Rx,Vx,Md.32` |
| `vcvtsi2sd` | 4 | vex evex  | avx avx512f | `Rx,Vx,Md.32; Rx,Vx,Mq.64; Rx,Vx,Md.32` |
| `vcvttss2si` | 4 | vex evex  | avx avx512f | `Rd,Mx.32; Rq,Mx.32; Rd,Mx.32` |
| `vcvtss2si` | 4 | vex evex  | avx avx512f | `Rd,Mx.32; Rq,Mx.32; Rd,Mx.32` |
| `vcvttsd2si` | 4 | vex evex  | avx avx512f | `Rd,Mx.64; Rq,Mx.64; Rd,Mx.64` |
| `vcvtsd2si` | 4 | vex evex  | avx avx512f | `Rd,Mx.64; Rq,Mx.64; Rd,Mx.64` |
| `vcvtss2sd` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vcvtsd2ss` | 2 | vex evex  | avx avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vcvtps2pd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vcvtpd2ps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx; Rx,My; Rx,Mx.128` |
| `vcvtdq2ps` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vcvtps2dq` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vcvttps2dq` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vcvtdq2pd` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vcvttpd2dq` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx; Rx,My; Rx,Mx.128` |
| `vcvtpd2dq` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx; Rx,My; Rx,Mx.128` |
| `vcvtph2ps` | 5 | vex evex  | f16c avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vcvtps2ph` | 5 | vex evex  | f16c avx512vl avx512f | `Mx.64,Rx,Ib; Mx.128,Ry,Ib; Mx.64,Rx,Ib` |
| `vpunpcklbw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpcklwd` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpckldq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpacksswb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpcmpgtb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpcmpgtw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpcmpgtd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpackuswb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpckhbw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpckhwd` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpckhdq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpackssdw` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpcklqdq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpunpckhqdq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpcmpeqb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpcmpeqw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpcmpeqd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpaddq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmullw` | 8 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubusb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubusw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpminub` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpand` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpaddusb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpaddusw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaxub` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpandn` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpavgb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpavgw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmulhuw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmulhw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubsb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpminsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpor` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpaddsb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpaddsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaxsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpxor` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpmuludq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaddwd` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsadbw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsubq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpaddb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpaddw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpaddd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsrlw` | 10 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsrld` | 10 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsrlq` | 10 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsraw` | 10 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsrad` | 10 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsllw` | 10 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpslld` | 10 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsllq` | 10 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,Mx.128; Vx,Mx,Ib` |
| `vpsrldq` | 5 | vex evex  | avx2 avx512bw | `Vx,Mx,Ib; Vy,My,Ib; Vx,Mx.128,Ib` |
| `vpslldq` | 5 | vex evex  | avx2 avx512bw | `Vx,Mx,Ib; Vy,My,Ib; Vx,Mx.128,Ib` |
| `vpshufd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rx,Mx.128,Ib` |
| `vpshufhw` | 5 | vex evex  | avx2 avx512bw | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rx,Mx.128,Ib` |
| `vpshuflw` | 5 | vex evex  | avx2 avx512bw | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rx,Mx.128,Ib` |
| `vpextrw` | 2 | vex  | avx | `Rd,Mx,Ib; Md.16,Rx,Ib` |
| `vpinsrw` | 1 | vex  | avx | `Rx,Vx,Md.16,Ib` |
| `vaddsubps` | 2 | vex  | avx | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vaddsubpd` | 2 | vex  | avx | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vhaddps` | 2 | vex  | avx | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vhaddpd` | 2 | vex  | avx | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vhsubps` | 2 | vex  | avx | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vhsubpd` | 2 | vex  | avx | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpshufb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vphaddw` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vphaddd` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vphaddsw` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpmaddubsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vphsubw` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vphsubd` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vphsubsw` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpsignb` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpsignw` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpsignd` | 2 | vex  | avx2 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vpmulhrsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmuldq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpcmpeqq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpackusdw` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpcmpgtq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rk,Vx,Mx.128` |
| `vpminsb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpminsd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpminuw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpminud` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaxsb` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaxsd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaxuw` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmaxud` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpmulld` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpabsb` | 5 | vex evex  | avx2 avx512bw | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vpabsw` | 5 | vex evex  | avx2 avx512bw | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vpabsd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rx,Mx.128` |
| `vptest` | 2 | vex  | avx | `Rx,Mx.128; Ry,My.256` |
| `vphminposuw` | 1 | vex  | avx | `Rx,Mx.128` |
| `vtestps` | 2 | vex  | avx | `Rx,Mx.128; Ry,My.256` |
| `vtestpd` | 2 | vex  | avx | `Rx,Mx.128; Ry,My.256` |
| `vpalignr` | 5 | vex evex  | avx2 avx512bw | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vpblendw` | 2 | vex  | avx2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib` |
| `vblendps` | 2 | vex  | avx | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib` |
| `vblendpd` | 2 | vex  | avx | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib` |
| `vblendvps` | 2 | vex  | avx | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy` |
| `vblendvpd` | 2 | vex  | avx | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy` |
| `vpblendvb` | 2 | vex  | avx2 | `Rx,Vx,Mx.128,Sx; Ry,Vy,My.256,Sy` |
| `vroundps` | 2 | vex  | avx | `Rx,Mx.128,Ib; Ry,My.256,Ib` |
| `vroundpd` | 2 | vex  | avx | `Rx,Mx.128,Ib; Ry,My.256,Ib` |
| `vroundss` | 1 | vex  | avx | `Rx,Vx,Mx.32,Ib` |
| `vroundsd` | 1 | vex  | avx | `Rx,Vx,Mx.64,Ib` |
| `vdpps` | 2 | vex  | avx | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib` |
| `vdppd` | 1 | vex  | avx | `Rx,Vx,Mx.128,Ib` |
| `vmpsadbw` | 5 | vex evex  | avx2 avx10_2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vpclmulqdq` | 5 | vex evex  | pclmul vpclmulqdq | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vpextrb` | 1 | vex  | avx | `Md.8,Rx,Ib` |
| `vpextrd` | 1 | vex  | avx | `Md.32,Rx,Ib` |
| `vpextrq` | 1 | vex  | avx | `Mq.64,Rx,Ib` |
| `vextractps` | 1 | vex  | avx | `Md.32,Rx,Ib` |
| `vpinsrb` | 1 | vex  | avx | `Rx,Vx,Md.8,Ib` |
| `vinsertps` | 1 | vex  | avx | `Rx,Vx,Mx.32,Ib` |
| `vpinsrd` | 1 | vex  | avx | `Rx,Vx,Md.32,Ib` |
| `vpinsrq` | 1 | vex  | avx | `Rx,Vx,Mq.64,Ib` |
| `vpcmpestrm` | 1 | vex  | avx | `Rx,Mx.128,Ib` |
| `vpcmpestri` | 1 | vex  | avx | `Rx,Mx.128,Ib` |
| `vpcmpistrm` | 1 | vex  | avx | `Rx,Mx.128,Ib` |
| `vpcmpistri` | 1 | vex  | avx | `Rx,Mx.128,Ib` |
| `vaesenc` | 5 | vex evex  | vaes | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vaesenclast` | 5 | vex evex  | vaes | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vaesdec` | 5 | vex evex  | vaes | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vaesdeclast` | 5 | vex evex  | vaes | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vaesimc` | 1 | vex  | aes | `Rx,Mx.128` |
| `vaeskeygenassist` | 1 | vex  | aes | `Rx,Mx.128,Ib` |
| `vgf2p8mulb` | 5 | vex evex  | gfni | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vgf2p8affineqb` | 5 | vex evex  | gfni | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vgf2p8affineinvqb` | 5 | vex evex  | gfni | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rx,Vx,Mx.128,Ib` |
| `vpmovsxbw` | 5 | vex evex  | avx2 avx512bw | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vpmovsxbd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.32; Ry,Mx.64; Rx,Mx.32` |
| `vpmovsxbq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.16; Ry,Mx.32; Rx,Mx.16` |
| `vpmovsxwd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vpmovsxwq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.32; Ry,Mx.64; Rx,Mx.32` |
| `vpmovsxdq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vpmovzxbw` | 5 | vex evex  | avx2 avx512bw | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vpmovzxbd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.32; Ry,Mx.64; Rx,Mx.32` |
| `vpmovzxbq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.16; Ry,Mx.32; Rx,Mx.16` |
| `vpmovzxwd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vpmovzxwq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.32; Ry,Mx.64; Rx,Mx.32` |
| `vpmovzxdq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rx,Mx.64` |
| `vbroadcastss` | 5 | vex evex  | avx avx512vl avx512f | `Rx,Mx.32; Ry,Mx.32; Rx,Mx.32` |
| `vbroadcastsd` | 3 | vex evex  | avx avx512f | `Ry,Mx.64; Ry,Mx.64; Rz,Mx.64` |
| `vbroadcastf128` | 1 | vex  | avx | `Ry,Mm.128` |
| `vbroadcasti128` | 1 | vex  | avx2 | `Ry,Mm.128` |
| `vpbroadcastb` | 8 | vex evex  | avx2 avx512bw | `Rx,Mx.8; Ry,Mx.8; Rx,Mx.8` |
| `vpbroadcastw` | 8 | vex evex  | avx2 avx512bw | `Rx,Mx.16; Ry,Mx.16; Rx,Mx.16` |
| `vpbroadcastd` | 8 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.32; Ry,Mx.32; Rx,Mx.32` |
| `vpbroadcastq` | 8 | vex evex  | avx2 avx512vl avx512f | `Rx,Mx.64; Ry,Mx.64; Rx,Mx.64` |
| `vpermilps` | 10 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Mx.128,Ib` |
| `vpermilpd` | 10 | vex evex  | avx avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Mx.128,Ib` |
| `vperm2f128` | 1 | vex  | avx | `Ry,Vy,My.256,Ib` |
| `vperm2i128` | 1 | vex  | avx2 | `Ry,Vy,My.256,Ib` |
| `vpermq` | 5 | vex evex  | avx2 avx512f | `Ry,My.256,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vpermpd` | 5 | vex evex  | avx2 avx512f | `Ry,My.256,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vpermd` | 3 | vex evex  | avx2 avx512f | `Ry,Vy,My.256; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermps` | 3 | vex evex  | avx2 avx512f | `Ry,Vy,My.256; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vextractf128` | 1 | vex  | avx | `Mx.128,Ry,Ib` |
| `vextracti128` | 1 | vex  | avx2 | `Mx.128,Ry,Ib` |
| `vinsertf128` | 1 | vex  | avx | `Ry,Vy,Mx.128,Ib` |
| `vinserti128` | 1 | vex  | avx2 | `Ry,Vy,Mx.128,Ib` |
| `vmaskmovps` | 4 | vex  | avx | `Rx,Vx,Mm.128; Ry,Vy,Mm.256; Mm.128,Vx,Rx` |
| `vmaskmovpd` | 4 | vex  | avx | `Rx,Vx,Mm.128; Ry,Vy,Mm.256; Mm.128,Vx,Rx` |
| `vpmaskmovd` | 4 | vex  | avx2 | `Rx,Vx,Mm.128; Ry,Vy,Mm.256; Mm.128,Vx,Rx` |
| `vpmaskmovq` | 4 | vex  | avx2 | `Rx,Vx,Mm.128; Ry,Vy,Mm.256; Mm.128,Vx,Rx` |
| `vpsllvd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsllvq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsrlvd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsrlvq` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpsravd` | 5 | vex evex  | avx2 avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vgatherdps` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.32,Vx; Ry,Mvy.32,Vy; Rx,Mvx.32` |
| `vgatherdpd` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.64,Vx; Ry,Mvx.64,Vy; Rx,Mvx.64` |
| `vgatherqps` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.32,Vx; Rx,Mvy.32,Vx; Rx,Mvx.32` |
| `vgatherqpd` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.64,Vx; Ry,Mvy.64,Vy; Rx,Mvx.64` |
| `vpgatherdd` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.32,Vx; Ry,Mvy.32,Vy; Rx,Mvx.32` |
| `vpgatherdq` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.64,Vx; Ry,Mvx.64,Vy; Rx,Mvx.64` |
| `vpgatherqd` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.32,Vx; Rx,Mvy.32,Vx; Rx,Mvx.32` |
| `vpgatherqq` | 5 | vex evex  | avx2 avx512f | `Rx,Mvx.64,Vx; Ry,Mvy.64,Vy; Rx,Mvx.64` |
| `vzeroupper` | 1 | vex  | avx | `-` |
| `vzeroall` | 1 | vex  | avx | `-` |
| `vldmxcsr` | 1 | vex  | avx | `Mm.32` |
| `vstmxcsr` | 1 | vex  | avx | `Mm.32` |
| `vfmadd132ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmadd132pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmadd213ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmadd213pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmadd231ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmadd231pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmadd132ss` | 2 | vex evex  | fma avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vfmadd132sd` | 2 | vex evex  | fma avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vfmadd213ss` | 2 | vex evex  | fma avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vfmadd213sd` | 2 | vex evex  | fma avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vfmadd231ss` | 2 | vex evex  | fma avx512f | `Rx,Vx,Mx.32; Rx,Vx,Mx.32` |
| `vfmadd231sd` | 2 | vex evex  | fma avx512f | `Rx,Vx,Mx.64; Rx,Vx,Mx.64` |
| `vfmsub132ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsub132pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsub213ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsub213pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsub231ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsub231pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsub132ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfmsub132sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfmsub213ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfmsub213sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfmsub231ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfmsub231sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfnmadd132ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmadd132pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmadd213ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmadd213pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmadd231ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmadd231pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmadd132ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfnmadd132sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfnmadd213ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfnmadd213sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfnmadd231ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfnmadd231sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfnmsub132ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmsub132pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmsub213ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmsub213pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmsub231ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmsub231pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfnmsub132ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfnmsub132sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfnmsub213ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfnmsub213sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfnmsub231ss` | 1 | vex  | fma | `Rx,Vx,Mx.32` |
| `vfnmsub231sd` | 1 | vex  | fma | `Rx,Vx,Mx.64` |
| `vfmaddsub132ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmaddsub132pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmaddsub213ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmaddsub213pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmaddsub231ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmaddsub231pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsubadd132ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsubadd132pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsubadd213ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsubadd213pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsubadd231ps` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vfmsubadd231pd` | 5 | vex evex  | fma avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `kmovw` | 4 | vex  | avx512f | `Rk,Mk.16; Mm.16,Rk; Rk,Md` |
| `kmovb` | 4 | vex  | avx512dq | `Rk,Mk.8; Mm.8,Rk; Rk,Md` |
| `kmovd` | 4 | vex  | avx512bw | `Rk,Mk.32; Mm.32,Rk; Rk,Md` |
| `kmovq` | 4 | vex  | avx512bw | `Rk,Mk.64; Mm.64,Rk; Rk,Mq` |
| `kandw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `kandb` | 1 | vex  | avx512dq | `Rk,Vk,Mk` |
| `kandd` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kandq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kandnw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `kandnb` | 1 | vex  | avx512dq | `Rk,Vk,Mk` |
| `kandnd` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kandnq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `korw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `korb` | 1 | vex  | avx512dq | `Rk,Vk,Mk` |
| `kord` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `korq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kxnorw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `kxnorb` | 1 | vex  | avx512dq | `Rk,Vk,Mk` |
| `kxnord` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kxnorq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kxorw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `kxorb` | 1 | vex  | avx512dq | `Rk,Vk,Mk` |
| `kxord` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kxorq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kaddw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `kaddb` | 1 | vex  | avx512dq | `Rk,Vk,Mk` |
| `kaddd` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kaddq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `knotw` | 1 | vex  | avx512f | `Rk,Mk` |
| `knotb` | 1 | vex  | avx512dq | `Rk,Mk` |
| `knotd` | 1 | vex  | avx512bw | `Rk,Mk` |
| `knotq` | 1 | vex  | avx512bw | `Rk,Mk` |
| `kortestw` | 1 | vex  | avx512f | `Rk,Mk` |
| `kortestb` | 1 | vex  | avx512dq | `Rk,Mk` |
| `kortestd` | 1 | vex  | avx512bw | `Rk,Mk` |
| `kortestq` | 1 | vex  | avx512bw | `Rk,Mk` |
| `ktestw` | 1 | vex  | avx512f | `Rk,Mk` |
| `ktestb` | 1 | vex  | avx512dq | `Rk,Mk` |
| `ktestd` | 1 | vex  | avx512bw | `Rk,Mk` |
| `ktestq` | 1 | vex  | avx512bw | `Rk,Mk` |
| `kunpckbw` | 1 | vex  | avx512f | `Rk,Vk,Mk` |
| `kunpckwd` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kunpckdq` | 1 | vex  | avx512bw | `Rk,Vk,Mk` |
| `kshiftrb` | 1 | vex  | avx512dq | `Rk,Mk,Ib` |
| `kshiftrw` | 1 | vex  | avx512f | `Rk,Mk,Ib` |
| `kshiftrd` | 1 | vex  | avx512bw | `Rk,Mk,Ib` |
| `kshiftrq` | 1 | vex  | avx512bw | `Rk,Mk,Ib` |
| `kshiftlb` | 1 | vex  | avx512dq | `Rk,Mk,Ib` |
| `kshiftlw` | 1 | vex  | avx512f | `Rk,Mk,Ib` |
| `kshiftld` | 1 | vex  | avx512bw | `Rk,Mk,Ib` |
| `kshiftlq` | 1 | vex  | avx512bw | `Rk,Mk,Ib` |
| `ldtilecfg` | 1 | vex  | amx | `Mm.0` |
| `sttilecfg` | 1 | vex  | amx | `Mm.0` |
| `tilerelease` | 1 | vex  | amx | `-` |
| `tilezero` | 1 | vex  | amx | `Rt` |
| `tileloadd` | 1 | vex  | amx | `Rt,Mm.0` |
| `tileloaddt1` | 1 | vex  | amx | `Rt,Mm.0` |
| `tilestored` | 1 | vex  | amx | `Mm.0,Rt` |
| `tdpbssd` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tdpbsud` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tdpbusd` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tdpbuud` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tdpbf16ps` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tdpfp16ps` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tcmmimfp16ps` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `tcmmrlfp16ps` | 1 | vex  | amx | `Rt,Mt,Vt` |
| `vpermb` | 3 | evex  | avx512vbmi | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermi2b` | 3 | evex  | avx512vbmi | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermt2b` | 3 | evex  | avx512vbmi | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpmultishiftqb` | 3 | evex  | avx512vbmi | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpcompressb` | 3 | evex  | avx512vbmi2 | `Mx.128,Rx; My.256,Ry; Mz.512,Rz` |
| `vpcompressw` | 3 | evex  | avx512vbmi2 | `Mx.128,Rx; My.256,Ry; Mz.512,Rz` |
| `vpexpandb` | 3 | evex  | avx512vbmi2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpexpandw` | 3 | evex  | avx512vbmi2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpshldw` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpshldd` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpshldq` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpshrdw` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpshrdd` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpshrdq` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpshldvw` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpshldvd` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpshldvq` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpshrdvw` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpshrdvd` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpshrdvq` | 3 | evex  | avx512vbmi2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpmadd52luq` | 5 | evex vex  | avx512ifma avxifma | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpmadd52huq` | 5 | evex vex  | avx512ifma avxifma | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpshufbitqmb` | 3 | evex  | avx512bitalg | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vaddph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vaddsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vmulph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vmulsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vsubph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vsubsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vdivph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vdivsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vminph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vmaxph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vminsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vmaxsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vsqrtph` | 3 | evex  | avx512fp16 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vsqrtsh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vcmpph` | 3 | evex  | avx512fp16 | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vcmpsh` | 1 | evex  | avx512fp16 | `Rk,Vx,Mx.16,Ib` |
| `vcomish` | 1 | evex  | avx512fp16 | `Rx,Mx.16` |
| `vucomish` | 1 | evex  | avx512fp16 | `Rx,Mx.16` |
| `vmovsh` | 2 | evex  | avx512fp16 | `Rx,Mm.16; Mm.16,Rx` |
| `vmovw` | 3 | evex  | avx512fp16 avx10_2 | `Rx,Md.16; Md.16,Rx; Rx,Mx` |
| `vrcpph` | 3 | evex  | avx512fp16 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vrsqrtph` | 3 | evex  | avx512fp16 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vscalefph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vgetexpph` | 3 | evex  | avx512fp16 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vgetmantph` | 3 | evex  | avx512fp16 | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vrndscaleph` | 3 | evex  | avx512fp16 | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vreduceph` | 3 | evex  | avx512fp16 | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vfpclassph` | 3 | evex  | avx512fp16 | `Rk,Mx.128,Ib; Rk,My.256,Ib; Rk,Mz.512,Ib` |
| `vcvtdq2ph` | 3 | evex  | avx512fp16 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvtph2dq` | 3 | evex  | avx512fp16 | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvtph2psx` | 3 | evex  | avx512fp16 | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvtps2phx` | 3 | evex  | avx512fp16 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvtsh2ss` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vcvtss2sh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.32` |
| `vcvtsh2sd` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vcvtsd2sh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.64` |
| `vcvtsi2sh` | 2 | evex  | avx512fp16 | `Rx,Vx,Md.32; Rx,Vx,Mq.64` |
| `vcvttsh2si` | 2 | evex  | avx512fp16 | `Rd,Mx.16; Rq,Mx.16` |
| `vcvtsh2si` | 2 | evex  | avx512fp16 | `Rd,Mx.16; Rq,Mx.16` |
| `vfmadd132ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmadd213ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmadd231ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsub132ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsub213ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsub231ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmadd132ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmadd213ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmadd231ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmsub132ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmsub213ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmsub231ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmaddsub132ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmaddsub213ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmaddsub231ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsubadd132ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsubadd213ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsubadd231ph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmadd132sh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vfmadd213sh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vfmadd231sh` | 1 | evex  | avx512fp16 | `Rx,Vx,Mx.16` |
| `vfmulcph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfcmulcph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmaddcph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfcmaddcph` | 3 | evex  | avx512fp16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpdpbusd` | 5 | vex evex  | avxvnni avx512vnni | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbusds` | 5 | vex evex  | avxvnni avx512vnni | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwssd` | 5 | vex evex  | avxvnni avx512vnni | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwssds` | 5 | vex evex  | avxvnni avx512vnni | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbssd` | 5 | vex evex  | avxvnniint8 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbssds` | 5 | vex evex  | avxvnniint8 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbsud` | 5 | vex evex  | avxvnniint8 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbsuds` | 5 | vex evex  | avxvnniint8 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbuud` | 5 | vex evex  | avxvnniint8 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpbuuds` | 5 | vex evex  | avxvnniint8 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwsud` | 5 | vex evex  | avxvnniint16 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwsuds` | 5 | vex evex  | avxvnniint16 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwusd` | 5 | vex evex  | avxvnniint16 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwusds` | 5 | vex evex  | avxvnniint16 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwuud` | 5 | vex evex  | avxvnniint16 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vpdpwuuds` | 5 | vex evex  | avxvnniint16 avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rx,Vx,Mx.128` |
| `vbcstnebf162ps` | 2 | vex  | avxneconvert | `Rx,Mm.16; Ry,Mm.16` |
| `vbcstnesh2ps` | 2 | vex  | avxneconvert | `Rx,Mm.16; Ry,Mm.16` |
| `vcvtneebf162ps` | 2 | vex  | avxneconvert | `Rx,Mm.128; Ry,Mm.256` |
| `vcvtneeph2ps` | 2 | vex  | avxneconvert | `Rx,Mm.128; Ry,Mm.256` |
| `vcvtneobf162ps` | 2 | vex  | avxneconvert | `Rx,Mm.128; Ry,Mm.256` |
| `vcvtneoph2ps` | 2 | vex  | avxneconvert | `Rx,Mm.128; Ry,Mm.256` |
| `vcvtneps2bf16` | 5 | vex evex  | avxneconvert avx512bf16 | `Rx,Mx; Rx,My; Rx,Mx.128` |
| `vsha512rnds2` | 1 | vex  | sha512 | `Ry,Vy,Mx` |
| `vsha512msg1` | 1 | vex  | sha512 | `Ry,Mx` |
| `vsha512msg2` | 1 | vex  | sha512 | `Ry,My` |
| `vsm3msg1` | 1 | vex  | sm3 | `Rx,Vx,Mx.128` |
| `vsm3msg2` | 1 | vex  | sm3 | `Rx,Vx,Mx.128` |
| `vsm3rnds2` | 1 | vex  | sm3 | `Rx,Vx,Mx.128,Ib` |
| `vsm4key4` | 2 | vex  | sm4 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vsm4rnds4` | 2 | vex  | sm4 | `Rx,Vx,Mx.128; Ry,Vy,My.256` |
| `vmovdqa32` | 6 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vmovdqa64` | 6 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vmovdqu32` | 6 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vmovdqu64` | 6 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vmovdqu8` | 6 | evex  | avx512bw | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vmovdqu16` | 6 | evex  | avx512bw | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtusi2ss` | 2 | evex  | avx512f | `Rx,Vx,Md.32; Rx,Vx,Mq.64` |
| `vcvtusi2sd` | 2 | evex  | avx512f | `Rx,Vx,Md.32; Rx,Vx,Mq.64` |
| `vcvttss2usi` | 2 | evex  | avx512f | `Rd,Mx.32; Rq,Mx.32` |
| `vcvttsd2usi` | 2 | evex  | avx512f | `Rd,Mx.64; Rq,Mx.64` |
| `vcvtss2usi` | 2 | evex  | avx512f | `Rd,Mx.32; Rq,Mx.32` |
| `vcvtsd2usi` | 2 | evex  | avx512f | `Rd,Mx.64; Rq,Mx.64` |
| `vcvtudq2ps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtps2udq` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttps2udq` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtudq2pd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvtpd2udq` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvttpd2udq` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvtqq2pd` | 3 | evex  | avx512dq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtuqq2pd` | 3 | evex  | avx512dq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtpd2qq` | 3 | evex  | avx512dq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtpd2uqq` | 3 | evex  | avx512dq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttpd2qq` | 3 | evex  | avx512dq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttpd2uqq` | 3 | evex  | avx512dq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtps2qq` | 3 | evex  | avx512dq | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvtps2uqq` | 3 | evex  | avx512dq | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvttps2qq` | 3 | evex  | avx512dq | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvttps2uqq` | 3 | evex  | avx512dq | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vpermw` | 3 | evex  | avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpblendmb` | 3 | evex  | avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpblendmw` | 3 | evex  | avx512bw | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpcmpb` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vpcmpub` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vpcmpw` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vpcmpuw` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vptestmb` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vptestmw` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vptestnmb` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vptestnmw` | 3 | evex  | avx512bw | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vbroadcastf32x4` | 2 | evex  | avx512f | `Ry,Mm.128; Rz,Mm.128` |
| `vbroadcasti32x4` | 2 | evex  | avx512f | `Ry,Mm.128; Rz,Mm.128` |
| `vbroadcastf64x2` | 2 | evex  | avx512dq | `Ry,Mm.128; Rz,Mm.128` |
| `vbroadcastf32x8` | 1 | evex  | avx512dq | `Rz,Mm.256` |
| `vbroadcastf64x4` | 1 | evex  | avx512f | `Rz,Mm.256` |
| `vbroadcasti32x8` | 1 | evex  | avx512dq | `Rz,Mm.256` |
| `vbroadcasti64x4` | 1 | evex  | avx512f | `Rz,Mm.256` |
| `vpandd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpandq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpandnd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpandnq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpord` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vporq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpxord` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpxorq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpmullq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpmaxsq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpmaxuq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpminsq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpminuq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpsravq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vprolvd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vprolvq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vprorvd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vprorvq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermi2d` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermi2q` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermi2ps` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermi2pd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermt2d` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermt2q` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermt2ps` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpermt2pd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vblendmps` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vblendmpd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpblendmd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpblendmq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vscalefps` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vscalefpd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vpabsq` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpcmpd` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vpcmpud` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vpcmpq` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vpcmpuq` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vptestmd` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vptestmq` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vptestnmd` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vptestnmq` | 3 | evex  | avx512vl avx512f | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vpternlogd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpternlogq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `valignd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `valignq` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vshuff32x4` | 2 | evex  | avx512f | `Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vshuff64x2` | 2 | evex  | avx512f | `Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vshufi32x4` | 2 | evex  | avx512f | `Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vshufi64x2` | 2 | evex  | avx512f | `Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpsraq` | 6 | evex  | avx512vl avx512f | `Vx,Mx.128,Ib; Vy,My.256,Ib; Vz,Mz.512,Ib` |
| `vprold` | 3 | evex  | avx512vl avx512f | `Vx,Mx.128,Ib; Vy,My.256,Ib; Vz,Mz.512,Ib` |
| `vprolq` | 3 | evex  | avx512vl avx512f | `Vx,Mx.128,Ib; Vy,My.256,Ib; Vz,Mz.512,Ib` |
| `vprord` | 3 | evex  | avx512vl avx512f | `Vx,Mx.128,Ib; Vy,My.256,Ib; Vz,Mz.512,Ib` |
| `vprorq` | 3 | evex  | avx512vl avx512f | `Vx,Mx.128,Ib; Vy,My.256,Ib; Vz,Mz.512,Ib` |
| `vpmovdb` | 3 | evex  | avx512vl avx512f | `Mx.32,Rx; Mx.64,Ry; Mx.128,Rz` |
| `vpmovdw` | 3 | evex  | avx512vl avx512f | `Mx.64,Rx; Mx.128,Ry; My.256,Rz` |
| `vpmovqd` | 3 | evex  | avx512vl avx512f | `Mx.64,Rx; Mx.128,Ry; My.256,Rz` |
| `vpmovqw` | 3 | evex  | avx512vl avx512f | `Mx.32,Rx; Mx.64,Ry; Mx.128,Rz` |
| `vpmovwb` | 3 | evex  | avx512bw | `Mx.64,Rx; Mx.128,Ry; My.256,Rz` |
| `vextractf32x4` | 2 | evex  | avx512f | `Mx.128,Ry,Ib; Mx.128,Rz,Ib` |
| `vextracti32x4` | 2 | evex  | avx512f | `Mx.128,Ry,Ib; Mx.128,Rz,Ib` |
| `vextractf64x2` | 2 | evex  | avx512dq | `Mx.128,Ry,Ib; Mx.128,Rz,Ib` |
| `vextracti64x2` | 2 | evex  | avx512dq | `Mx.128,Ry,Ib; Mx.128,Rz,Ib` |
| `vextractf32x8` | 1 | evex  | avx512dq | `My.256,Rz,Ib` |
| `vextractf64x4` | 1 | evex  | avx512f | `My.256,Rz,Ib` |
| `vextracti32x8` | 1 | evex  | avx512dq | `My.256,Rz,Ib` |
| `vextracti64x4` | 1 | evex  | avx512f | `My.256,Rz,Ib` |
| `vinsertf32x4` | 2 | evex  | avx512f | `Ry,Vy,Mx.128,Ib; Rz,Vz,Mx.128,Ib` |
| `vinserti32x4` | 2 | evex  | avx512f | `Ry,Vy,Mx.128,Ib; Rz,Vz,Mx.128,Ib` |
| `vinsertf64x2` | 2 | evex  | avx512dq | `Ry,Vy,Mx.128,Ib; Rz,Vz,Mx.128,Ib` |
| `vinserti64x2` | 2 | evex  | avx512dq | `Ry,Vy,Mx.128,Ib; Rz,Vz,Mx.128,Ib` |
| `vinsertf32x8` | 1 | evex  | avx512dq | `Rz,Vz,My.256,Ib` |
| `vinsertf64x4` | 1 | evex  | avx512f | `Rz,Vz,My.256,Ib` |
| `vinserti32x8` | 1 | evex  | avx512dq | `Rz,Vz,My.256,Ib` |
| `vinserti64x4` | 1 | evex  | avx512f | `Rz,Vz,My.256,Ib` |
| `vrcp14ps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vrcp14pd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vrsqrt14ps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vrsqrt14pd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vrcp14ss` | 1 | evex  | avx512f | `Rx,Vx,Mx.32` |
| `vrcp14sd` | 1 | evex  | avx512f | `Rx,Vx,Mx.64` |
| `vrsqrt14ss` | 1 | evex  | avx512f | `Rx,Vx,Mx.32` |
| `vrsqrt14sd` | 1 | evex  | avx512f | `Rx,Vx,Mx.64` |
| `vgetexpps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vgetexppd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vgetmantps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vgetmantpd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vrndscaleps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vrndscalepd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vrndscaless` | 1 | evex  | avx512f | `Rx,Vx,Mx.32,Ib` |
| `vrndscalesd` | 1 | evex  | avx512f | `Rx,Vx,Mx.64,Ib` |
| `vfixupimmps` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vfixupimmpd` | 3 | evex  | avx512vl avx512f | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vreduceps` | 3 | evex  | avx512dq | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vreducepd` | 3 | evex  | avx512dq | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vrangeps` | 3 | evex  | avx512dq | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vrangepd` | 3 | evex  | avx512dq | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vpconflictd` | 3 | evex  | avx512cd | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpconflictq` | 3 | evex  | avx512cd | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vplzcntd` | 3 | evex  | avx512cd | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vplzcntq` | 3 | evex  | avx512cd | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpopcntd` | 3 | evex  | avx512vpopcntdq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpopcntq` | 3 | evex  | avx512vpopcntdq | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpopcntb` | 3 | evex  | avx512bitalg | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpopcntw` | 3 | evex  | avx512bitalg | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtne2ps2bf16` | 3 | evex  | avx512bf16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vdpbf16ps` | 3 | evex  | avx512bf16 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vcompressps` | 3 | evex  | avx512vl avx512f | `Mx.128,Rx; My.256,Ry; Mz.512,Rz` |
| `vcompresspd` | 3 | evex  | avx512vl avx512f | `Mx.128,Rx; My.256,Ry; Mz.512,Rz` |
| `vpcompressd` | 3 | evex  | avx512vl avx512f | `Mx.128,Rx; My.256,Ry; Mz.512,Rz` |
| `vpcompressq` | 3 | evex  | avx512vl avx512f | `Mx.128,Rx; My.256,Ry; Mz.512,Rz` |
| `vexpandps` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vexpandpd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpexpandd` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vpexpandq` | 3 | evex  | avx512vl avx512f | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vscatterdps` | 3 | evex  | avx512f | `Mvx.32,Rx; Mvy.32,Ry; Mvz.32,Rz` |
| `vscatterdpd` | 3 | evex  | avx512f | `Mvx.64,Rx; Mvx.64,Ry; Mvy.64,Rz` |
| `vscatterqps` | 3 | evex  | avx512f | `Mvx.32,Rx; Mvy.32,Rx; Mvz.32,Ry` |
| `vscatterqpd` | 3 | evex  | avx512f | `Mvx.64,Rx; Mvy.64,Ry; Mvz.64,Rz` |
| `vpscatterdd` | 3 | evex  | avx512f | `Mvx.32,Rx; Mvy.32,Ry; Mvz.32,Rz` |
| `vpscatterdq` | 1 | evex  | avx512f | `Mvx.64,Rx` |
| `vpscatterqd` | 1 | evex  | avx512f | `Mvx.32,Rx` |
| `vpscatterqq` | 1 | evex  | avx512f | `Mvx.64,Rx` |
| `cmp` | 19 | legacy  | base | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `mov` | 30 | legacy  | base sys | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `movzx` | 5 | legacy  | base | `Rw,Mb.8; Rd,Mb.8; Rq,Mb.8` |
| `movsx` | 5 | legacy  | base | `Rw,Mb.8; Rd,Mb.8; Rq,Mb.8` |
| `movsxd` | 1 | legacy  | base | `Rq,Md.32` |
| `lea` | 3 | legacy  | base | `Rw,Mm.0; Rd,Mm.0; Rq,Mm.0` |
| `xchg` | 7 | legacy  | base | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `test` | 12 | legacy  | base | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `mul` | 4 | legacy  | base | `Mb.8; Mw.16; Md.32` |
| `div` | 4 | legacy  | base | `Mb.8; Mw.16; Md.32` |
| `idiv` | 4 | legacy  | base | `Mb.8; Mw.16; Md.32` |
| `shld` | 6 | legacy  | base | `Mw.16,Rw,Ib; Md.32,Rd,Ib; Mq.64,Rq,Ib` |
| `shrd` | 6 | legacy  | base | `Mw.16,Rw,Ib; Md.32,Rd,Ib; Mq.64,Rq,Ib` |
| `bt` | 6 | legacy  | base | `Mw.16,Rw; Md.32,Rd; Mq.64,Rq` |
| `bts` | 6 | legacy  | base | `Mw.16,Rw; Md.32,Rd; Mq.64,Rq` |
| `btr` | 6 | legacy  | base | `Mw.16,Rw; Md.32,Rd; Mq.64,Rq` |
| `btc` | 6 | legacy  | base | `Mw.16,Rw; Md.32,Rd; Mq.64,Rq` |
| `bsf` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `bsr` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `popcnt` | 3 | legacy  | popcnt | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `lzcnt` | 3 | legacy  | abm | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `tzcnt` | 3 | legacy  | bmi1 | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `bswap` | 2 | legacy  | base | `Od; Oq` |
| `cmovo` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovno` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovb` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovae` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmove` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovne` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovbe` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmova` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovs` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovns` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovp` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovnp` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovl` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovge` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovle` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cmovg` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `seto` | 1 | legacy  | base | `Mb.8` |
| `setno` | 1 | legacy  | base | `Mb.8` |
| `setb` | 1 | legacy  | base | `Mb.8` |
| `setae` | 1 | legacy  | base | `Mb.8` |
| `sete` | 1 | legacy  | base | `Mb.8` |
| `setne` | 1 | legacy  | base | `Mb.8` |
| `setbe` | 1 | legacy  | base | `Mb.8` |
| `seta` | 1 | legacy  | base | `Mb.8` |
| `sets` | 1 | legacy  | base | `Mb.8` |
| `setns` | 1 | legacy  | base | `Mb.8` |
| `setp` | 1 | legacy  | base | `Mb.8` |
| `setnp` | 1 | legacy  | base | `Mb.8` |
| `setl` | 1 | legacy  | base | `Mb.8` |
| `setge` | 1 | legacy  | base | `Mb.8` |
| `setle` | 1 | legacy  | base | `Mb.8` |
| `setg` | 1 | legacy  | base | `Mb.8` |
| `jo` | 2 | legacy  | base | `J8; J32` |
| `jno` | 2 | legacy  | base | `J8; J32` |
| `jb` | 2 | legacy  | base | `J8; J32` |
| `jae` | 2 | legacy  | base | `J8; J32` |
| `je` | 2 | legacy  | base | `J8; J32` |
| `jne` | 2 | legacy  | base | `J8; J32` |
| `jbe` | 2 | legacy  | base | `J8; J32` |
| `ja` | 2 | legacy  | base | `J8; J32` |
| `js` | 2 | legacy  | base | `J8; J32` |
| `jns` | 2 | legacy  | base | `J8; J32` |
| `jp` | 2 | legacy  | base | `J8; J32` |
| `jnp` | 2 | legacy  | base | `J8; J32` |
| `jl` | 2 | legacy  | base | `J8; J32` |
| `jge` | 2 | legacy  | base | `J8; J32` |
| `jle` | 2 | legacy  | base | `J8; J32` |
| `jg` | 2 | legacy  | base | `J8; J32` |
| `jmp` | 5 | legacy  | base | `J8; J32; Mq.64` |
| `call` | 4 | legacy  | base | `J32; Mq.64; Mm.48` |
| `push` | 12 | legacy  | base | `Ow; Oq; Mw.16` |
| `pop` | 9 | legacy  | base | `Ow; Oq; Mw.16` |
| `ret` | 2 | legacy  | base | `-; Iw` |
| `retf` | 2 | legacy  | base | `-; Iw` |
| `leave` | 1 | legacy  | base | `-` |
| `nop` | 4 | legacy  | base | `-; Mw.16; Md.32` |
| `pause` | 1 | legacy  | base | `-` |
| `hlt` | 1 | legacy  | base | `-` |
| `int3` | 1 | legacy  | base | `-` |
| `int` | 1 | legacy  | base | `Ib` |
| `ud2` | 1 | legacy  | base | `-` |
| `iretq` | 1 | legacy  | base | `-` |
| `enter` | 1 | legacy  | base | `Iw,Ib` |
| `loop` | 1 | legacy  | base | `J8` |
| `loope` | 1 | legacy  | base | `J8` |
| `loopne` | 1 | legacy  | base | `J8` |
| `jrcxz` | 1 | legacy  | base | `J8` |
| `movsb` | 1 | legacy  | base | `-` |
| `movsw` | 1 | legacy  | base | `-` |
| `movsd` | 3 | legacy  | base sse2 | `-; Rx,Mx.64; Mx.64,Rx` |
| `movsq` | 1 | legacy  | base | `-` |
| `cmpsb` | 1 | legacy  | base | `-` |
| `cmpsw` | 1 | legacy  | base | `-` |
| `cmpsd` | 2 | legacy  | base sse2 | `-; Rx,Mx.64,Ib` |
| `cmpsq` | 1 | legacy  | base | `-` |
| `stosb` | 1 | legacy  | base | `-` |
| `stosw` | 1 | legacy  | base | `-` |
| `stosd` | 1 | legacy  | base | `-` |
| `stosq` | 1 | legacy  | base | `-` |
| `lodsb` | 1 | legacy  | base | `-` |
| `lodsw` | 1 | legacy  | base | `-` |
| `lodsd` | 1 | legacy  | base | `-` |
| `lodsq` | 1 | legacy  | base | `-` |
| `scasb` | 1 | legacy  | base | `-` |
| `scasw` | 1 | legacy  | base | `-` |
| `scasd` | 1 | legacy  | base | `-` |
| `scasq` | 1 | legacy  | base | `-` |
| `insb` | 1 | legacy  | base | `-` |
| `insw` | 1 | legacy  | base | `-` |
| `insd` | 1 | legacy  | base | `-` |
| `outsb` | 1 | legacy  | base | `-` |
| `outsw` | 1 | legacy  | base | `-` |
| `outsd` | 1 | legacy  | base | `-` |
| `cbw` | 1 | legacy  | base | `-` |
| `cwde` | 1 | legacy  | base | `-` |
| `cdqe` | 1 | legacy  | base | `-` |
| `cwd` | 1 | legacy  | base | `-` |
| `cdq` | 1 | legacy  | base | `-` |
| `cqo` | 1 | legacy  | base | `-` |
| `lahf` | 1 | legacy  | base | `-` |
| `sahf` | 1 | legacy  | base | `-` |
| `cmc` | 1 | legacy  | base | `-` |
| `clc` | 1 | legacy  | base | `-` |
| `stc` | 1 | legacy  | base | `-` |
| `cli` | 1 | legacy  | base | `-` |
| `sti` | 1 | legacy  | base | `-` |
| `cld` | 1 | legacy  | base | `-` |
| `std` | 1 | legacy  | base | `-` |
| `pushfq` | 1 | legacy  | base | `-` |
| `popfq` | 1 | legacy  | base | `-` |
| `xlat` | 1 | legacy  | base | `-` |
| `fwait` | 1 | legacy  | base | `-` |
| `in` | 6 | legacy  | base | `Xb0,Ib; Xd0,Ib; Xw0,Ib` |
| `out` | 6 | legacy  | base | `Ib,Xb0; Ib,Xd0; Ib,Xw0` |
| `cmpxchg` | 4 | legacy  | base | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `xadd` | 4 | legacy  | base | `Mb.8,Rb; Mw.16,Rw; Md.32,Rd` |
| `cmpxchg8b` | 1 | legacy  | cx8 | `Mm.64` |
| `cmpxchg16b` | 1 | legacy  | cx16 | `Mm.128` |
| `rdrand` | 3 | legacy  | rdrand | `Mw; Md; Mq` |
| `rdseed` | 3 | legacy  | rdseed | `Mw; Md; Mq` |
| `rdpid` | 1 | legacy  | rdpid | `Mq` |
| `movbe` | 6 | legacy  | movbe | `Rw,Mm.16; Rd,Mm.32; Rq,Mm.64` |
| `crc32` | 5 | legacy  | sse42 | `Rd,Mb.8; Rd,Mw.16; Rd,Md.32` |
| `adcx` | 2 | legacy  | adx | `Rd,Md.32; Rq,Mq.64` |
| `adox` | 2 | legacy  | adx | `Rd,Md.32; Rq,Mq.64` |
| `movnti` | 2 | legacy  | sse2 | `Mm.32,Rd; Mm.64,Rq` |
| `andn` | 2 | vex  | bmi1 | `Rd,Vd,Md.32; Rq,Vq,Mq.64` |
| `bextr` | 2 | vex  | bmi1 | `Rd,Md.32,Vd; Rq,Mq.64,Vq` |
| `blsi` | 2 | vex  | bmi1 | `Vd,Md.32; Vq,Mq.64` |
| `blsmsk` | 2 | vex  | bmi1 | `Vd,Md.32; Vq,Mq.64` |
| `blsr` | 2 | vex  | bmi1 | `Vd,Md.32; Vq,Mq.64` |
| `bzhi` | 2 | vex  | bmi2 | `Rd,Md.32,Vd; Rq,Mq.64,Vq` |
| `mulx` | 2 | vex  | bmi2 | `Rd,Vd,Md.32; Rq,Vq,Mq.64` |
| `pdep` | 2 | vex  | bmi2 | `Rd,Vd,Md.32; Rq,Vq,Mq.64` |
| `pext` | 2 | vex  | bmi2 | `Rd,Vd,Md.32; Rq,Vq,Mq.64` |
| `rorx` | 2 | vex  | bmi2 | `Rd,Md.32,Ib; Rq,Mq.64,Ib` |
| `sarx` | 2 | vex  | bmi2 | `Rd,Md.32,Vd; Rq,Mq.64,Vq` |
| `shlx` | 2 | vex  | bmi2 | `Rd,Md.32,Vd; Rq,Mq.64,Vq` |
| `shrx` | 2 | vex  | bmi2 | `Rd,Md.32,Vd; Rq,Mq.64,Vq` |
| `prefetchnta` | 1 | legacy  | sse | `Mm.0` |
| `prefetcht0` | 1 | legacy  | sse | `Mm.0` |
| `prefetcht1` | 1 | legacy  | sse | `Mm.0` |
| `prefetcht2` | 1 | legacy  | sse | `Mm.0` |
| `prefetchw` | 1 | legacy  | prefetchw | `Mm.0` |
| `clflush` | 1 | legacy  | clflush | `Mm.8` |
| `clflushopt` | 1 | legacy  | clflushopt | `Mm.8` |
| `clwb` | 1 | legacy  | clwb | `Mm.8` |
| `lfence` | 1 | legacy  | sse2 | `-` |
| `mfence` | 1 | legacy  | sse2 | `-` |
| `sfence` | 1 | legacy  | sse | `-` |
| `syscall` | 1 | legacy  | base | `-` |
| `sysret` | 1 | legacy  | sys | `-` |
| `sysenter` | 1 | legacy  | sys | `-` |
| `sysexit` | 1 | legacy  | sys | `-` |
| `cpuid` | 1 | legacy  | base | `-` |
| `rdtsc` | 1 | legacy  | base | `-` |
| `rdtscp` | 1 | legacy  | base | `-` |
| `rdpmc` | 1 | legacy  | sys | `-` |
| `rdmsr` | 1 | legacy  | sys | `-` |
| `wrmsr` | 1 | legacy  | sys | `-` |
| `xgetbv` | 1 | legacy  | xsave | `-` |
| `xsetbv` | 1 | legacy  | xsave | `-` |
| `xend` | 1 | legacy  | rtm | `-` |
| `xtest` | 1 | legacy  | rtm | `-` |
| `swapgs` | 1 | legacy  | sys | `-` |
| `monitor` | 1 | legacy  | sys | `-` |
| `mwait` | 1 | legacy  | sys | `-` |
| `clac` | 1 | legacy  | sys | `-` |
| `stac` | 1 | legacy  | sys | `-` |
| `serialize` | 1 | legacy  | base | `-` |
| `invd` | 1 | legacy  | sys | `-` |
| `wbinvd` | 1 | legacy  | sys | `-` |
| `clts` | 1 | legacy  | sys | `-` |
| `emms` | 1 | legacy  | mmx | `-` |
| `lgdt` | 1 | legacy  | sys | `Mm.0` |
| `lidt` | 1 | legacy  | sys | `Mm.0` |
| `sgdt` | 1 | legacy  | sys | `Mm.0` |
| `sidt` | 1 | legacy  | sys | `Mm.0` |
| `lldt` | 1 | legacy  | sys | `Mw.16` |
| `ltr` | 1 | legacy  | sys | `Mw.16` |
| `invlpg` | 1 | legacy  | sys | `Mm.8` |
| `fxsave` | 1 | legacy  | fxsr | `Mm.0` |
| `fxrstor` | 1 | legacy  | fxsr | `Mm.0` |
| `ldmxcsr` | 1 | legacy  | sse | `Mm.32` |
| `stmxcsr` | 1 | legacy  | sse | `Mm.32` |
| `xsave` | 1 | legacy  | xsave | `Mm.0` |
| `xrstor` | 1 | legacy  | xsave | `Mm.0` |
| `xsaveopt` | 1 | legacy  | xsave | `Mm.0` |
| `xsavec` | 1 | legacy  | xsave | `Mm.0` |
| `rdfsbase` | 2 | legacy  | fsgsbase | `Md; Mq` |
| `rdgsbase` | 2 | legacy  | fsgsbase | `Md; Mq` |
| `wrfsbase` | 2 | legacy  | fsgsbase | `Md; Mq` |
| `wrgsbase` | 2 | legacy  | fsgsbase | `Md; Mq` |
| `fxsave64` | 1 | legacy  | fxsr | `Mm.0` |
| `fxrstor64` | 1 | legacy  | fxsr | `Mm.0` |
| `xsave64` | 1 | legacy  | xsave | `Mm.0` |
| `xrstor64` | 1 | legacy  | xsave | `Mm.0` |
| `xsaveopt64` | 1 | legacy  | xsave | `Mm.0` |
| `xsavec64` | 1 | legacy  | xsave | `Mm.0` |
| `xsaves` | 1 | legacy  | xsave | `Mm.0` |
| `xrstors` | 1 | legacy  | xsave | `Mm.0` |
| `sysretq` | 1 | legacy  | sys | `-` |
| `verr` | 1 | legacy  | sys | `Mw.16` |
| `verw` | 1 | legacy  | sys | `Mw.16` |
| `sldt` | 1 | legacy  | sys | `Mw.16` |
| `str` | 1 | legacy  | sys | `Mw.16` |
| `smsw` | 1 | legacy  | sys | `Mw.16` |
| `lmsw` | 1 | legacy  | sys | `Mw.16` |
| `rdpkru` | 1 | legacy  | pku | `-` |
| `wrpkru` | 1 | legacy  | pku | `-` |
| `xlatb` | 1 | legacy  | base | `-` |
| `vaddbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vsubbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vmulbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vdivbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vmaxbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vminbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vsqrtbf16` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vscalefbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vrcpbf16` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vrsqrtbf16` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vgetexpbf16` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vfmadd132bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmadd213bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmadd231bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsub132bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsub213bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfmsub231bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmadd132bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmadd213bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmadd231bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmsub132bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmsub213bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vfnmsub231bf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vgetmantbf16` | 3 | evex  | avx10_2 | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vrndscalebf16` | 3 | evex  | avx10_2 | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vreducebf16` | 3 | evex  | avx10_2 | `Rx,Mx.128,Ib; Ry,My.256,Ib; Rz,Mz.512,Ib` |
| `vfpclassbf16` | 3 | evex  | avx10_2 | `Rk,Mx.128,Ib; Rk,My.256,Ib; Rk,Mz.512,Ib` |
| `vcmpbf16` | 3 | evex  | avx10_2 | `Rk,Vx,Mx.128,Ib; Rk,Vy,My.256,Ib; Rk,Vz,Mz.512,Ib` |
| `vcomisbf16` | 1 | evex  | avx10_2 | `Rx,Mx.16` |
| `vcvtbf162ibs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtbf162iubs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttbf162ibs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttbf162iubs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtph2ibs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtph2iubs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttph2ibs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttph2iubs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtps2ibs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvtps2iubs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttps2ibs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttps2iubs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttpd2dqs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvttpd2udqs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvttpd2qqs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttpd2uqqs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttps2dqs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttps2udqs` | 3 | evex  | avx10_2 | `Rx,Mx.128; Ry,My.256; Rz,Mz.512` |
| `vcvttps2qqs` | 3 | evex  | avx10_2 | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvttps2uqqs` | 3 | evex  | avx10_2 | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vcvttsd2sis` | 1 | evex  | avx10_2 | `Rd,Mx.64` |
| `vcvttsd2usis` | 1 | evex  | avx10_2 | `Rd,Mx.64` |
| `vcvttss2sis` | 1 | evex  | avx10_2 | `Rd,Mx.32` |
| `vcvttss2usis` | 1 | evex  | avx10_2 | `Rd,Mx.32` |
| `vminmaxps` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vminmaxpd` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vminmaxph` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vminmaxbf16` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128,Ib; Ry,Vy,My.256,Ib; Rz,Vz,Mz.512,Ib` |
| `vminmaxss` | 1 | evex  | avx10_2 | `Rx,Vx,Mx.32,Ib` |
| `vminmaxsd` | 1 | evex  | avx10_2 | `Rx,Vx,Mx.64,Ib` |
| `vminmaxsh` | 1 | evex  | avx10_2 | `Rx,Vx,Mx.16,Ib` |
| `vcvt2ps2phx` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vcvtbiasph2bf8` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Rx,Vy,My.256; Ry,Vz,Mz.512` |
| `vcvtbiasph2bf8s` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Rx,Vy,My.256; Ry,Vz,Mz.512` |
| `vcvtbiasph2hf8` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Rx,Vy,My.256; Ry,Vz,Mz.512` |
| `vcvtbiasph2hf8s` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Rx,Vy,My.256; Ry,Vz,Mz.512` |
| `vcvt2ph2bf8` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vcvt2ph2bf8s` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vcvt2ph2hf8` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vcvt2ph2hf8s` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vcvtph2bf8` | 3 | evex  | avx10_2 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvtph2bf8s` | 3 | evex  | avx10_2 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvtph2hf8` | 3 | evex  | avx10_2 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvtph2hf8s` | 3 | evex  | avx10_2 | `Rx,Mx.128; Rx,My.256; Ry,Mz.512` |
| `vcvthf82ph` | 3 | evex  | avx10_2 | `Rx,Mx.64; Ry,Mx.128; Rz,My.256` |
| `vdpphps` | 3 | evex  | avx10_2 | `Rx,Vx,Mx.128; Ry,Vy,My.256; Rz,Vz,Mz.512` |
| `vucomxss` | 1 | evex  | avx10_2 | `Rx,Mx.32` |
| `vucomxsd` | 1 | evex  | avx10_2 | `Rx,Mx.64` |
| `vucomxsh` | 1 | evex  | avx10_2 | `Rx,Mx.16` |
| `vcomxss` | 1 | evex  | avx10_2 | `Rx,Mx.32` |
| `vcomxsd` | 1 | evex  | avx10_2 | `Rx,Mx.64` |
| `vcomxsh` | 1 | evex  | avx10_2 | `Rx,Mx.16` |
| `vmovrsb` | 3 | evex  | avx10_2_movrs | `Rx,Mm.128; Ry,Mm.256; Rz,Mm.512` |
| `vmovrsw` | 3 | evex  | avx10_2_movrs | `Rx,Mm.128; Ry,Mm.256; Rz,Mm.512` |
| `vmovrsd` | 3 | evex  | avx10_2_movrs | `Rx,Mm.128; Ry,Mm.256; Rz,Mm.512` |
| `vmovrsq` | 3 | evex  | avx10_2_movrs | `Rx,Mm.128; Ry,Mm.256; Rz,Mm.512` |
| `movrs` | 4 | legacy  | movrs | `Rb,Mm.8; Rw,Mm.16; Rd,Mm.32` |
| `prefetchrst2` | 1 | legacy  | movrs | `Mm.0` |
| `vp2intersectd` | 3 | evex  | avx512vp2intersect | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `vp2intersectq` | 3 | evex  | avx512vp2intersect | `Rk,Vx,Mx.128; Rk,Vy,My.256; Rk,Vz,Mz.512` |
| `v4fmaddps` | 1 | evex  | avx5124fmaps | `Rz,Vz,Mm.128` |
| `v4fnmaddps` | 1 | evex  | avx5124fmaps | `Rz,Vz,Mm.128` |
| `v4fmaddss` | 1 | evex  | avx5124fmaps | `Rx,Vx,Mm.128` |
| `v4fnmaddss` | 1 | evex  | avx5124fmaps | `Rx,Vx,Mm.128` |
| `vp4dpwssd` | 1 | evex  | avx5124vnniw | `Rz,Vz,Mm.128` |
| `vp4dpwssds` | 1 | evex  | avx5124vnniw | `Rz,Vz,Mm.128` |
| `vgatherpf0dps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vgatherpf1dps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vscatterpf0dps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vscatterpf1dps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vgatherpf0qps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vgatherpf1qps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vscatterpf0qps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vscatterpf1qps` | 1 | evex  | avx512pf | `Mvz.32` |
| `vgatherpf0dpd` | 1 | evex  | avx512pf | `Mvy.64` |
| `vgatherpf1dpd` | 1 | evex  | avx512pf | `Mvy.64` |
| `vscatterpf0dpd` | 1 | evex  | avx512pf | `Mvy.64` |
| `vscatterpf1dpd` | 1 | evex  | avx512pf | `Mvy.64` |
| `vgatherpf0qpd` | 1 | evex  | avx512pf | `Mvz.64` |
| `vgatherpf1qpd` | 1 | evex  | avx512pf | `Mvz.64` |
| `vscatterpf0qpd` | 1 | evex  | avx512pf | `Mvz.64` |
| `vscatterpf1qpd` | 1 | evex  | avx512pf | `Mvz.64` |
| `vexp2ps` | 1 | evex  | avx512er | `Rz,Mz.512` |
| `vexp2pd` | 1 | evex  | avx512er | `Rz,Mz.512` |
| `vrcp28ps` | 1 | evex  | avx512er | `Rz,Mz.512` |
| `vrcp28pd` | 1 | evex  | avx512er | `Rz,Mz.512` |
| `vrsqrt28ps` | 1 | evex  | avx512er | `Rz,Mz.512` |
| `vrsqrt28pd` | 1 | evex  | avx512er | `Rz,Mz.512` |
| `vrcp28ss` | 1 | evex  | avx512er | `Rx,Vx,Mx.32` |
| `vrcp28sd` | 1 | evex  | avx512er | `Rx,Vx,Mx.64` |
| `vrsqrt28ss` | 1 | evex  | avx512er | `Rx,Vx,Mx.32` |
| `vrsqrt28sd` | 1 | evex  | avx512er | `Rx,Vx,Mx.64` |
| `tmmultf32ps` | 1 | vex  | amx_tf32 | `Rt,Mt,Vt` |
| `tdpbf8ps` | 1 | vex  | amx_fp8 | `Rt,Mt,Vt` |
| `tdphf8ps` | 1 | vex  | amx_fp8 | `Rt,Mt,Vt` |
| `tdphbf8ps` | 1 | vex  | amx_fp8 | `Rt,Mt,Vt` |
| `tdpbhf8ps` | 1 | vex  | amx_fp8 | `Rt,Mt,Vt` |
| `tileloaddrs` | 1 | vex  | amx_movrs | `Rt,Mm.0` |
| `tilemovrow` | 2 | evex  | amx_avx512 | `Rz,Mt,Ib; Rz,Mt,Vd` |
| `tcvtrowd2ps` | 1 | evex  | amx_avx512 | `Rz,Mt,Ib` |
| `tcvtrowps2bf16h` | 1 | evex  | amx_avx512 | `Rz,Mt,Ib` |
| `pf2id` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pf2iw` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfacc` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfadd` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfcmpeq` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfcmpge` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfcmpgt` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfmax` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfmin` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfmul` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfnacc` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfpnacc` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfrcp` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfrcpit1` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfrcpit2` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfrsqit1` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfrsqrt` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfsub` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pfsubr` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pi2fd` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pi2fw` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pswapd` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pavgusb` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `pmulhrw` | 1 | legacy  | 3dnow | `Rp,Mp.64` |
| `femms` | 1 | legacy  | 3dnow | `-` |
| `prefetch` | 1 | legacy  | 3dnow | `Mm.0` |
| `bndmk` | 1 | legacy  | mpx | `Rn,Mm.0` |
| `bndcl` | 1 | legacy  | mpx | `Rn,Mq.0` |
| `bndcu` | 1 | legacy  | mpx | `Rn,Mq.0` |
| `bndcn` | 1 | legacy  | mpx | `Rn,Mq.0` |
| `bndmov` | 2 | legacy  | mpx | `Rn,Mn.0; Mn.0,Rn` |
| `bndldx` | 1 | legacy  | mpx | `Rn,Mm.0` |
| `bndstx` | 1 | legacy  | mpx | `Mm.0,Rn` |
| `cfcmovo` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovno` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovb` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovae` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmove` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovne` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovbe` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmova` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovs` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovns` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovp` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovnp` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovl` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovge` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovle` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `cfcmovg` | 9 | apx-evex  | apx | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `setzuo` | 1 | apx-evex  | apx | `Mb` |
| `setzuno` | 1 | apx-evex  | apx | `Mb` |
| `setzub` | 1 | apx-evex  | apx | `Mb` |
| `setzuae` | 1 | apx-evex  | apx | `Mb` |
| `setzue` | 1 | apx-evex  | apx | `Mb` |
| `setzune` | 1 | apx-evex  | apx | `Mb` |
| `setzube` | 1 | apx-evex  | apx | `Mb` |
| `setzua` | 1 | apx-evex  | apx | `Mb` |
| `setzus` | 1 | apx-evex  | apx | `Mb` |
| `setzuns` | 1 | apx-evex  | apx | `Mb` |
| `setzup` | 1 | apx-evex  | apx | `Mb` |
| `setzunp` | 1 | apx-evex  | apx | `Mb` |
| `setzul` | 1 | apx-evex  | apx | `Mb` |
| `setzuge` | 1 | apx-evex  | apx | `Mb` |
| `setzule` | 1 | apx-evex  | apx | `Mb` |
| `setzug` | 1 | apx-evex  | apx | `Mb` |
| `imulzu` | 2 | apx-evex  | apx | `Rw,Mw.16,Is; Rw,Mw.16,Izw` |
| `pushp` | 1 | legacy  | apx | `Oq` |
| `popp` | 1 | legacy  | apx | `Oq` |
| `hreset` | 1 | legacy  | hreset | `Ib` |
| `pconfig` | 1 | legacy  | pconfig | `-` |
| `encls` | 1 | legacy  | sgx | `-` |
| `enclu` | 1 | legacy  | sgx | `-` |
| `enclv` | 1 | legacy  | sgx | `-` |
| `prefetchit0` | 1 | legacy  | prefetchi | `Mm.0` |
| `prefetchit1` | 1 | legacy  | prefetchi | `Mm.0` |
| `aadd` | 2 | legacy  | raoint | `Mm.32,Rd; Mm.64,Rq` |
| `aand` | 2 | legacy  | raoint | `Mm.32,Rd; Mm.64,Rq` |
| `aor` | 2 | legacy  | raoint | `Mm.32,Rd; Mm.64,Rq` |
| `axor` | 2 | legacy  | raoint | `Mm.32,Rd; Mm.64,Rq` |
| `cmpoxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnoxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpbxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnbxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpzxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnzxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpbexadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnbexadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpsxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnsxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmppxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnpxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmplxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnlxadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmplexadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `cmpnlexadd` | 2 | vex  | cmpccxadd | `Mm.32,Rd,Vd; Mm.64,Rq,Vq` |
| `wrmsrns` | 1 | legacy  | wrmsrns | `-` |
| `rdmsrlist` | 1 | legacy  | msrlist | `-` |
| `wrmsrlist` | 1 | legacy  | msrlist | `-` |
| `lkgs` | 1 | legacy  | lkgs | `Mw.16` |
| `xresldtrk` | 1 | legacy  | tsxldtrk | `-` |
| `xsusldtrk` | 1 | legacy  | tsxldtrk | `-` |
| `invlpgb` | 1 | legacy  | invlpgb | `-` |
| `tlbsync` | 1 | legacy  | invlpgb | `-` |
| `rmpadjust` | 1 | legacy  | sevsnp | `-` |
| `rmpupdate` | 1 | legacy  | sevsnp | `-` |
| `psmash` | 1 | legacy  | sevsnp | `-` |
| `pvalidate` | 1 | legacy  | sevsnp | `-` |
| `rmpquery` | 1 | legacy  | sevsnp | `-` |
| `eretu` | 1 | legacy  | fred | `-` |
| `erets` | 1 | legacy  | fred | `-` |
| `ptwrite` | 2 | legacy  | ptwrite | `Md; Mq` |
| `addps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `addpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `addss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `addsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `mulps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `mulpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `mulss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `mulsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `subps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `subpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `subss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `subsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `minps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `minpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `minss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `minsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `divps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `divpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `divss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `divsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `maxps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `maxpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `maxss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `maxsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `sqrtps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `sqrtpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `sqrtss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `sqrtsd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `rsqrtps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `rsqrtss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `rcpps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `rcpss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `andps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `andpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `andnps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `andnpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `orps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `orpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `xorps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `xorpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `unpcklps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `unpcklpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `unpckhps` | 1 | legacy  | sse | `Rx,Mx.128` |
| `unpckhpd` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cmpps` | 1 | legacy  | sse | `Rx,Mx.128,Ib` |
| `cmppd` | 1 | legacy  | sse2 | `Rx,Mx.128,Ib` |
| `cmpss` | 1 | legacy  | sse | `Rx,Mx.32,Ib` |
| `shufps` | 1 | legacy  | sse | `Rx,Mx.128,Ib` |
| `shufpd` | 1 | legacy  | sse2 | `Rx,Mx.128,Ib` |
| `comiss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `comisd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `ucomiss` | 1 | legacy  | sse | `Rx,Mx.32` |
| `ucomisd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `cvtsi2ss` | 2 | legacy  | sse | `Rx,Md.32; Rx,Mq.64` |
| `cvtsi2sd` | 2 | legacy  | sse2 | `Rx,Md.32; Rx,Mq.64` |
| `cvttss2si` | 2 | legacy  | sse | `Rd,Mx.32; Rq,Mx.32` |
| `cvtss2si` | 2 | legacy  | sse | `Rd,Mx.32; Rq,Mx.32` |
| `cvttsd2si` | 2 | legacy  | sse2 | `Rd,Mx.64; Rq,Mx.64` |
| `cvtsd2si` | 2 | legacy  | sse2 | `Rd,Mx.64; Rq,Mx.64` |
| `cvtss2sd` | 1 | legacy  | sse2 | `Rx,Mx.32` |
| `cvtsd2ss` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `cvtps2pd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `cvtpd2ps` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cvtdq2ps` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cvtps2dq` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cvttps2dq` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cvtdq2pd` | 1 | legacy  | sse2 | `Rx,Mx.64` |
| `cvttpd2dq` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cvtpd2dq` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `cvtpi2ps` | 1 | legacy  | sse | `Rx,Mp.64` |
| `cvtpi2pd` | 1 | legacy  | sse2 | `Rx,Mp.64` |
| `cvtps2pi` | 1 | legacy  | sse | `Rp,Mx.64` |
| `cvttps2pi` | 1 | legacy  | sse | `Rp,Mx.64` |
| `cvtpd2pi` | 1 | legacy  | sse2 | `Rp,Mx.128` |
| `cvttpd2pi` | 1 | legacy  | sse2 | `Rp,Mx.128` |
| `movups` | 2 | legacy  | sse | `Rx,Mx.128; Mx.128,Rx` |
| `movupd` | 2 | legacy  | sse2 | `Rx,Mx.128; Mx.128,Rx` |
| `movaps` | 2 | legacy  | sse | `Rx,Mx.128; Mx.128,Rx` |
| `movapd` | 2 | legacy  | sse2 | `Rx,Mx.128; Mx.128,Rx` |
| `movdqa` | 2 | legacy  | sse2 | `Rx,Mx.128; Mx.128,Rx` |
| `movdqu` | 2 | legacy  | sse2 | `Rx,Mx.128; Mx.128,Rx` |
| `movss` | 2 | legacy  | sse | `Rx,Mx.32; Mx.32,Rx` |
| `movlps` | 2 | legacy  | sse | `Rx,Mm.64; Mm.64,Rx` |
| `movhps` | 2 | legacy  | sse | `Rx,Mm.64; Mm.64,Rx` |
| `movlpd` | 2 | legacy  | sse2 | `Rx,Mm.64; Mm.64,Rx` |
| `movhpd` | 2 | legacy  | sse2 | `Rx,Mm.64; Mm.64,Rx` |
| `movhlps` | 1 | legacy  | sse | `Rx,Mx` |
| `movlhps` | 1 | legacy  | sse | `Rx,Mx` |
| `movddup` | 1 | legacy  | sse3 | `Rx,Mx.64` |
| `movshdup` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `movsldup` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `movd` | 4 | legacy  | sse2 mmx | `Rx,Md.32; Md.32,Rx; Rp,Md.32` |
| `movq` | 8 | legacy  | sse2 mmx | `Rx,Mq; Mq,Rx; Rp,Mq` |
| `movq2dq` | 1 | legacy  | sse2 | `Rx,Mp` |
| `movdq2q` | 1 | legacy  | sse2 | `Rp,Mx` |
| `movntdq` | 1 | legacy  | sse2 | `Mm.128,Rx` |
| `movntps` | 1 | legacy  | sse | `Mm.128,Rx` |
| `movntpd` | 1 | legacy  | sse2 | `Mm.128,Rx` |
| `movntq` | 1 | legacy  | mmx | `Mm.64,Rp` |
| `movntdqa` | 1 | legacy  | sse41 | `Rx,Mm.128` |
| `lddqu` | 1 | legacy  | sse3 | `Rx,Mm.128` |
| `maskmovdqu` | 1 | legacy  | sse2 | `Rx,Mx` |
| `maskmovq` | 1 | legacy  | mmx | `Rp,Mp` |
| `movmskps` | 1 | legacy  | sse | `Rd,Mx` |
| `movmskpd` | 1 | legacy  | sse2 | `Rd,Mx` |
| `pmovmskb` | 2 | legacy  | sse2 mmx | `Rd,Mx; Rd,Mp` |
| `pextrw` | 3 | legacy  | sse2 mmx sse41 | `Rd,Mx,Ib; Rd,Mp,Ib; Md.16,Rx,Ib` |
| `pinsrw` | 2 | legacy  | sse2 mmx | `Rx,Md.16,Ib; Rp,Md.16,Ib` |
| `pshufw` | 1 | legacy  | mmx | `Rp,Mp.64,Ib` |
| `pshufd` | 1 | legacy  | sse2 | `Rx,Mx.128,Ib` |
| `pshufhw` | 1 | legacy  | sse2 | `Rx,Mx.128,Ib` |
| `pshuflw` | 1 | legacy  | sse2 | `Rx,Mx.128,Ib` |
| `punpcklbw` | 2 | legacy  | mmx sse2 | `Rp,Mp.32; Rx,Mx.128` |
| `punpcklwd` | 2 | legacy  | mmx sse2 | `Rp,Mp.32; Rx,Mx.128` |
| `punpckldq` | 2 | legacy  | mmx sse2 | `Rp,Mp.32; Rx,Mx.128` |
| `packsswb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pcmpgtb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pcmpgtw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pcmpgtd` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `packuswb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `punpckhbw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `punpckhwd` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `punpckhdq` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `packssdw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pcmpeqb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pcmpeqw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pcmpeqd` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psrlw` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `psrld` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `psrlq` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `paddq` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pmullw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubusb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubusw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pminub` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pand` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddusb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddusw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pmaxub` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pandn` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pavgb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psraw` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `psrad` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `pavgw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pmulhuw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pmulhw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubsb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubsw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pminsw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `por` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddsb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddsw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pmaxsw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pxor` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psllw` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `pslld` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `psllq` | 4 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128; Mp,Ib` |
| `pmuludq` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `pmaddwd` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psadbw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubd` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `psubq` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddb` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddw` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `paddd` | 2 | legacy  | mmx sse2 | `Rp,Mp.64; Rx,Mx.128` |
| `punpcklqdq` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `punpckhqdq` | 1 | legacy  | sse2 | `Rx,Mx.128` |
| `psrldq` | 1 | legacy  | sse2 | `Mx,Ib` |
| `pslldq` | 1 | legacy  | sse2 | `Mx,Ib` |
| `addsubps` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `addsubpd` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `haddps` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `haddpd` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `hsubps` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `hsubpd` | 1 | legacy  | sse3 | `Rx,Mx.128` |
| `pshufb` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `phaddw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `phaddd` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `phaddsw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `pmaddubsw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `phsubw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `phsubd` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `phsubsw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `psignb` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `psignw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `psignd` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `pmulhrsw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `pabsb` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `pabsw` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `pabsd` | 2 | legacy  | ssse3 | `Rp,Mp.64; Rx,Mx.128` |
| `palignr` | 2 | legacy  | ssse3 | `Rp,Mp.64,Ib; Rx,Mx.128,Ib` |
| `ptest` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pcmpeqq` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `packusdw` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pminsb` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pminsd` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pminuw` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pminud` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pmaxsb` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pmaxsd` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pmaxuw` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pmaxud` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pmulld` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pmuldq` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `phminposuw` | 1 | legacy  | sse41 | `Rx,Mx.128` |
| `pcmpgtq` | 1 | legacy  | sse42 | `Rx,Mx.128` |
| `pblendvb` | 1 | legacy  | sse41 | `Rx,Mx.128,Xx0` |
| `blendvps` | 1 | legacy  | sse41 | `Rx,Mx.128,Xx0` |
| `blendvpd` | 1 | legacy  | sse41 | `Rx,Mx.128,Xx0` |
| `pmovsxbw` | 1 | legacy  | sse41 | `Rx,Mx.64` |
| `pmovsxbd` | 1 | legacy  | sse41 | `Rx,Mx.32` |
| `pmovsxbq` | 1 | legacy  | sse41 | `Rx,Mx.16` |
| `pmovsxwd` | 1 | legacy  | sse41 | `Rx,Mx.64` |
| `pmovsxwq` | 1 | legacy  | sse41 | `Rx,Mx.32` |
| `pmovsxdq` | 1 | legacy  | sse41 | `Rx,Mx.64` |
| `pmovzxbw` | 1 | legacy  | sse41 | `Rx,Mx.64` |
| `pmovzxbd` | 1 | legacy  | sse41 | `Rx,Mx.32` |
| `pmovzxbq` | 1 | legacy  | sse41 | `Rx,Mx.16` |
| `pmovzxwd` | 1 | legacy  | sse41 | `Rx,Mx.64` |
| `pmovzxwq` | 1 | legacy  | sse41 | `Rx,Mx.32` |
| `pmovzxdq` | 1 | legacy  | sse41 | `Rx,Mx.64` |
| `roundps` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `roundpd` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `roundss` | 1 | legacy  | sse41 | `Rx,Mx.32,Ib` |
| `roundsd` | 1 | legacy  | sse41 | `Rx,Mx.64,Ib` |
| `blendps` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `blendpd` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `pblendw` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `pextrb` | 1 | legacy  | sse41 | `Md.8,Rx,Ib` |
| `pextrd` | 1 | legacy  | sse41 | `Md.32,Rx,Ib` |
| `pextrq` | 1 | legacy  | sse41 | `Mq.64,Rx,Ib` |
| `extractps` | 1 | legacy  | sse41 | `Md.32,Rx,Ib` |
| `pinsrb` | 1 | legacy  | sse41 | `Rx,Md.8,Ib` |
| `insertps` | 1 | legacy  | sse41 | `Rx,Mx.32,Ib` |
| `pinsrd` | 1 | legacy  | sse41 | `Rx,Md.32,Ib` |
| `pinsrq` | 1 | legacy  | sse41 | `Rx,Mq.64,Ib` |
| `dpps` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `dppd` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `mpsadbw` | 1 | legacy  | sse41 | `Rx,Mx.128,Ib` |
| `pcmpestrm` | 1 | legacy  | sse42 | `Rx,Mx.128,Ib` |
| `pcmpestri` | 1 | legacy  | sse42 | `Rx,Mx.128,Ib` |
| `pcmpistrm` | 1 | legacy  | sse42 | `Rx,Mx.128,Ib` |
| `pcmpistri` | 1 | legacy  | sse42 | `Rx,Mx.128,Ib` |
| `pclmulqdq` | 1 | legacy  | pclmul | `Rx,Mx.128,Ib` |
| `aesenc` | 1 | legacy  | aes | `Rx,Mx.128` |
| `aesenclast` | 1 | legacy  | aes | `Rx,Mx.128` |
| `aesdec` | 1 | legacy  | aes | `Rx,Mx.128` |
| `aesdeclast` | 1 | legacy  | aes | `Rx,Mx.128` |
| `aesimc` | 1 | legacy  | aes | `Rx,Mx.128` |
| `aeskeygenassist` | 1 | legacy  | aes | `Rx,Mx.128,Ib` |
| `sha1rnds4` | 1 | legacy  | sha | `Rx,Mx.128,Ib` |
| `sha1nexte` | 1 | legacy  | sha | `Rx,Mx.128` |
| `sha1msg1` | 1 | legacy  | sha | `Rx,Mx.128` |
| `sha1msg2` | 1 | legacy  | sha | `Rx,Mx.128` |
| `sha256rnds2` | 1 | legacy  | sha | `Rx,Mx.128,Xx0` |
| `sha256msg1` | 1 | legacy  | sha | `Rx,Mx.128` |
| `sha256msg2` | 1 | legacy  | sha | `Rx,Mx.128` |
| `gf2p8mulb` | 1 | legacy  | gfni | `Rx,Mx.128` |
| `gf2p8affineqb` | 1 | legacy  | gfni | `Rx,Mx.128,Ib` |
| `gf2p8affineinvqb` | 1 | legacy  | gfni | `Rx,Mx.128,Ib` |
| `endbr64` | 1 | legacy  | cet | `-` |
| `endbr32` | 1 | legacy  | cet | `-` |
| `incsspd` | 1 | legacy  | cet | `Md` |
| `incsspq` | 1 | legacy  | cet | `Mq` |
| `rdsspd` | 1 | legacy  | cet | `Md` |
| `rdsspq` | 1 | legacy  | cet | `Mq` |
| `saveprevssp` | 1 | legacy  | cet | `-` |
| `setssbsy` | 1 | legacy  | cet | `-` |
| `rstorssp` | 1 | legacy  | cet | `Mm.64` |
| `clrssbsy` | 1 | legacy  | cet | `Mm.64` |
| `wrssd` | 1 | legacy  | cet | `Mm.32,Rd` |
| `wrssq` | 1 | legacy  | cet | `Mm.64,Rq` |
| `wrussd` | 1 | legacy  | cet | `Mm.32,Rd` |
| `wrussq` | 1 | legacy  | cet | `Mm.64,Rq` |
| `xbegin` | 1 | legacy  | rtm | `J32` |
| `xabort` | 1 | legacy  | rtm | `Ib` |
| `iretd` | 1 | legacy  | base | `-` |
| `iretw` | 1 | legacy  | base | `-` |
| `lss` | 2 | legacy  | base | `Rd,Mm.48; Rw,Mm.32` |
| `lfs` | 2 | legacy  | base | `Rd,Mm.48; Rw,Mm.32` |
| `lgs` | 2 | legacy  | base | `Rd,Mm.48; Rw,Mm.32` |
| `aaa` | 1 | legacy  | base | `-` |
| `aas` | 1 | legacy  | base | `-` |
| `daa` | 1 | legacy  | base | `-` |
| `das` | 1 | legacy  | base | `-` |
| `aam` | 1 | legacy  | base | `Ib` |
| `aad` | 1 | legacy  | base | `Ib` |
| `into` | 1 | legacy  | base | `-` |
| `pushad` | 1 | legacy  | base | `-` |
| `popad` | 1 | legacy  | base | `-` |
| `les` | 1 | legacy  | base | `Rd,Mm.48` |
| `lds` | 1 | legacy  | base | `Rd,Mm.48` |
| `arpl` | 1 | legacy  | base | `Mw.16,Rw` |
| `bound` | 1 | legacy  | base | `Rd,Mm.64` |
| `vmcall` | 1 | legacy  | vmx | `-` |
| `vmlaunch` | 1 | legacy  | vmx | `-` |
| `vmresume` | 1 | legacy  | vmx | `-` |
| `vmxoff` | 1 | legacy  | vmx | `-` |
| `vmfunc` | 1 | legacy  | vmx | `-` |
| `vmptrld` | 1 | legacy  | vmx | `Mm.64` |
| `vmclear` | 1 | legacy  | vmx | `Mm.64` |
| `vmxon` | 1 | legacy  | vmx | `Mm.64` |
| `vmptrst` | 1 | legacy  | vmx | `Mm.64` |
| `vmread` | 1 | legacy  | vmx | `Mq.64,Rq` |
| `vmwrite` | 1 | legacy  | vmx | `Rq,Mq.64` |
| `invept` | 1 | legacy  | vmx | `Rq,Mm.128` |
| `invvpid` | 1 | legacy  | vmx | `Rq,Mm.128` |
| `invpcid` | 1 | legacy  | base | `Rq,Mm.128` |
| `vmrun` | 1 | legacy  | svm | `-` |
| `vmmcall` | 1 | legacy  | svm | `-` |
| `vmload` | 1 | legacy  | svm | `-` |
| `vmsave` | 1 | legacy  | svm | `-` |
| `stgi` | 1 | legacy  | svm | `-` |
| `clgi` | 1 | legacy  | svm | `-` |
| `skinit` | 1 | legacy  | svm | `-` |
| `invlpga` | 1 | legacy  | svm | `-` |
| `wbnoinvd` | 1 | legacy  | sys | `-` |
| `getsec` | 1 | legacy  | sys | `-` |
| `monitorx` | 1 | legacy  | sys | `-` |
| `mwaitx` | 1 | legacy  | sys | `-` |
| `clzero` | 1 | legacy  | sys | `-` |
| `rdpru` | 1 | legacy  | sys | `-` |
| `umonitor` | 1 | legacy  | waitpkg | `Mq` |
| `umwait` | 1 | legacy  | waitpkg | `Md` |
| `tpause` | 1 | legacy  | waitpkg | `Md` |
| `movdiri` | 2 | legacy  | movdiri | `Mm.32,Rd; Mm.64,Rq` |
| `movdir64b` | 1 | legacy  | movdir64b | `Rq,Mm.0` |
| `cldemote` | 1 | legacy  | cldemote | `Mm.8` |
| `enqcmd` | 1 | legacy  | enqcmd | `Rq,Mm.0` |
| `enqcmds` | 1 | legacy  | enqcmd | `Rq,Mm.0` |
| `senduipi` | 1 | legacy  | uintr | `Mq` |
| `uiret` | 1 | legacy  | uintr | `-` |
| `clui` | 1 | legacy  | uintr | `-` |
| `stui` | 1 | legacy  | uintr | `-` |
| `testui` | 1 | legacy  | uintr | `-` |
| `int1` | 1 | legacy  | base | `-` |
| `ud0` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `ud1` | 3 | legacy  | base | `Rw,Mw.16; Rd,Md.32; Rq,Mq.64` |
| `fld` | 4 | legacy  | x87 | `Mm.32; Mm.64; Mm.80` |
| `fst` | 3 | legacy  | x87 | `Mm.32; Mm.64; Ms` |
| `fstp` | 4 | legacy  | x87 | `Mm.32; Mm.64; Mm.80` |
| `fild` | 3 | legacy  | x87 | `Mm.16; Mm.32; Mm.64` |
| `fist` | 2 | legacy  | x87 | `Mm.16; Mm.32` |
| `fistp` | 3 | legacy  | x87 | `Mm.16; Mm.32; Mm.64` |
| `fisttp` | 3 | legacy  | sse3 | `Mm.16; Mm.32; Mm.64` |
| `fbld` | 1 | legacy  | x87 | `Mm.80` |
| `fbstp` | 1 | legacy  | x87 | `Mm.80` |
| `fxch` | 1 | legacy  | x87 | `Ms` |
| `fucom` | 1 | legacy  | x87 | `Ms` |
| `fucomp` | 1 | legacy  | x87 | `Ms` |
| `fcom` | 3 | legacy  | x87 | `Ms; Mm.32; Mm.64` |
| `fcomp` | 3 | legacy  | x87 | `Ms; Mm.32; Mm.64` |
| `fadd` | 4 | legacy  | x87 | `Mm.32; Mm.64; Xs0,Ms` |
| `fmul` | 4 | legacy  | x87 | `Mm.32; Mm.64; Xs0,Ms` |
| `fsub` | 4 | legacy  | x87 | `Mm.32; Mm.64; Xs0,Ms` |
| `fsubr` | 4 | legacy  | x87 | `Mm.32; Mm.64; Xs0,Ms` |
| `fdiv` | 4 | legacy  | x87 | `Mm.32; Mm.64; Xs0,Ms` |
| `fdivr` | 4 | legacy  | x87 | `Mm.32; Mm.64; Xs0,Ms` |
| `faddp` | 1 | legacy  | x87 | `Ms,Xs0` |
| `fmulp` | 1 | legacy  | x87 | `Ms,Xs0` |
| `fsubp` | 1 | legacy  | x87 | `Ms,Xs0` |
| `fsubrp` | 1 | legacy  | x87 | `Ms,Xs0` |
| `fdivp` | 1 | legacy  | x87 | `Ms,Xs0` |
| `fdivrp` | 1 | legacy  | x87 | `Ms,Xs0` |
| `fiadd` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `fimul` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `ficom` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `ficomp` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `fisub` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `fisubr` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `fidiv` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `fidivr` | 2 | legacy  | x87 | `Mm.32; Mm.16` |
| `fcmovb` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmove` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmovbe` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmovu` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmovnb` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmovne` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmovnbe` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcmovnu` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fucomi` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcomi` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fucomip` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fcomip` | 1 | legacy  | x87 | `Xs0,Ms` |
| `fchs` | 1 | legacy  | x87 | `-` |
| `fabs` | 1 | legacy  | x87 | `-` |
| `ftst` | 1 | legacy  | x87 | `-` |
| `fxam` | 1 | legacy  | x87 | `-` |
| `fld1` | 1 | legacy  | x87 | `-` |
| `fldl2t` | 1 | legacy  | x87 | `-` |
| `fldl2e` | 1 | legacy  | x87 | `-` |
| `fldpi` | 1 | legacy  | x87 | `-` |
| `fldlg2` | 1 | legacy  | x87 | `-` |
| `fldln2` | 1 | legacy  | x87 | `-` |
| `fldz` | 1 | legacy  | x87 | `-` |
| `f2xm1` | 1 | legacy  | x87 | `-` |
| `fyl2x` | 1 | legacy  | x87 | `-` |
| `fptan` | 1 | legacy  | x87 | `-` |
| `fpatan` | 1 | legacy  | x87 | `-` |
| `fxtract` | 1 | legacy  | x87 | `-` |
| `fprem1` | 1 | legacy  | x87 | `-` |
| `fdecstp` | 1 | legacy  | x87 | `-` |
| `fincstp` | 1 | legacy  | x87 | `-` |
| `fprem` | 1 | legacy  | x87 | `-` |
| `fyl2xp1` | 1 | legacy  | x87 | `-` |
| `fsqrt` | 1 | legacy  | x87 | `-` |
| `fsincos` | 1 | legacy  | x87 | `-` |
| `frndint` | 1 | legacy  | x87 | `-` |
| `fscale` | 1 | legacy  | x87 | `-` |
| `fsin` | 1 | legacy  | x87 | `-` |
| `fcos` | 1 | legacy  | x87 | `-` |
| `fnop` | 1 | legacy  | x87 | `-` |
| `fucompp` | 1 | legacy  | x87 | `-` |
| `fcompp` | 1 | legacy  | x87 | `-` |
| `fnstsw` | 2 | legacy  | x87 | `Xw0; Mm.16` |
| `fnclex` | 1 | legacy  | x87 | `-` |
| `fninit` | 1 | legacy  | x87 | `-` |
| `fnstcw` | 1 | legacy  | x87 | `Mm.16` |
| `fldcw` | 1 | legacy  | x87 | `Mm.16` |
| `fnstenv` | 1 | legacy  | x87 | `Mm.0` |
| `fldenv` | 1 | legacy  | x87 | `Mm.0` |
| `fnsave` | 1 | legacy  | x87 | `Mm.0` |
| `frstor` | 1 | legacy  | x87 | `Mm.0` |
