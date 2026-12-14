# mvc: its own assembler and object writer (design, 2026-12-05; built so far: Section 7)

> **Changed.** `mvc` writes the VBF container only. The options and verbs for assembly, objects, linking and running (`-S`, `-c`, `--link`, `run`, `--as`, `--ld`, `--clang`, `--pic`, `--format`, `--entry`, `-T`, `--gc-sections`, `--code-model`, `--startup-out`, `--script-out`, object arguments) are refused with `error[moved_to_pbc]`; `pbc` (pbc) makes assembly, objects, images and programs from the container. See `docs/cli/compl-pbc-split.md`. What this page says about those commands describes the behaviour before the change.

For the families whose instructions no tool on the build host can assemble: 8051, PIC10 to PIC18, PIC24 and dsPIC, STM8, RX, SuperH,
TriCore, ARC, C2000. Owner decision: `mvc` gets its own assembler and object writer; nothing is installed. The linker is
[35-mvc-linker.md](35-mvc-linker.md).

## 1. Where it sits

| Stage | As for every other target | New |
| :--- | :--- | :--- |
| front and middle | unchanged | |
| back end | writes assembly **text**, so `-S`, `$asm` blocks and `@naked` functions work as elsewhere | one back end for each family |
| assembler | another program (`clang`) | a stage inside `mvc`: text of that family in, relocatable object out |
| object writer | the same program | a stage inside `mvc` |
| linker | `--ld` | [35-mvc-linker.md](35-mvc-linker.md) |

Source files in `output/`: `assemble.vtra` (lines, labels, directives, expressions, passes), `object.vtra` (ELF writer), and one encoding table
per family (`assemble_<family>.vtra`). One instruction table row = mnemonic, operand pattern, fixed bits, fields, relocation kind, and the
document table it was copied from. No row without a table of a maker's manual.

## 2. The assembly language

mvc's own, one dialect for all families, with the maker's mnemonics and operand notation.

| Element | Form |
| :--- | :--- |
| line | `label:`, `mnemonic operands`, or a directive; `;` starts a comment (`#` marks immediates on several of these families) |
| directives | `.section name,"flags"`, `.globl`, `.weak`, `.type`, `.size`, `.p2align`, `.byte`, `.2byte`, `.4byte`, `.zero`, `.ascii` |
| expressions | numbers, symbols, `.`, `+`, `-`, and the family's part operators (high byte, low byte, bank, page) |
| refusals | every unknown directive, mnemonic, operand form or out of range value, by line; nothing is guessed or truncated |

Branches whose reach depends on the distance are chosen in repeated passes that only ever lengthen them, so the passes end; two runs give the same
bytes. A branch to another section or file takes the long form.

## 3. The object form

ELF relocatable files (the container of the System V gABI), machine numbers as the host's `elf.h` registers them:

| Family | `e_machine` | Class, data order |
| :--- | :--- | :--- |
| 8051 | 165 (`EM_8051`) | ELF32, most significant first (as the address fields of `LJMP` and `LCALL`) |
| PIC10 to PIC18 | 204 (`EM_MCHP_PIC`) | ELF32, least significant first |
| STM8 | 186 (`EM_STM8`) | ELF32, most significant first |
| PIC24, dsPIC | 118 (`EM_DSPIC30F`) | ELF32, least significant first |
| C2000 (TMS320C28x) | 141 (`EM_TI_C2000`) | ELF32, least significant first |
| SuperH (SH-4) | 42 (`EM_SH`) | ELF32, least significant first |
| Renesas RX (RXv1 / RXv2) | 173 (`EM_RX`) | ELF32, least significant first |
| Infineon TriCore (TC1.6.x / AURIX) | 44 (`EM_TRICORE`) | ELF32, least significant first |
| ARC (ARCv2 HS / EM) | 195 (`EM_ARC_COMPACT2`) | ELF32, least significant first (data); middle-endian halfword order for 32-bit instructions and `limm` words |

**Relocation numbers and meanings are mvc's own.** No ELF processor supplement of a maker or standard owner for these families was read, so
objects of this page are **not** to be mixed with objects of SDCC, of a maker's tools or of GNU tools, even where the machine number matches.
Every object carries a section `.note.mvc` naming the form and its version, and the linker refuses an object of these machines without it.
`SHT_RELA` entries only. Sections of separate address spaces are told apart by name (Section 5), their `sh_addr` is the address inside the space.

| Number | Name | Value (S symbol, A addend, P place) | Used by |
| :--- | :--- | :--- | :--- |
| 1 | `MVC_ABS8` | low 8 bits of S+A; refused if S+A does not fit | all |
| 2 | `MVC_ABS16` | S+A, 16 bits, in the data order of the object; range checked | all |
| 3 | `MVC_ABS24` | S+A, 24 bits | STM8 extended addresses |
| 4 | `MVC_ABS32` | S+A | data |
| 5 | `MVC_LOW8`, 6 `MVC_HIGH8`, 7 `MVC_UPPER8` | bits 7..0, 15..8, 23..16 of S+A, unchecked | immediates |
| 8 | `MVC_REL8` | S+A-P as a signed byte, P the address after the instruction; range checked | `SJMP`, STM8 relative jumps |
| 16 | `MVC_51_ADDR11` | the 11 bit field of `AJMP` and `ACALL`; refused outside the 2 KiB block | 8051 |
| 24 | `MVC_PIC_ADDR11` | the 11 bit field of mid range `CALL` and `GOTO`, with the page of the target checked | PIC |
| 25 | `MVC_PIC_ADDR20` | the two word fields of PIC18 `CALL` and `GOTO` | PIC18 |
| 26 | `MVC_PIC_FILE` | the file register field, with the bank of the target checked against the bank the code selected | PIC |
| 27 | `MVC_PIC24_ADDR23` | two-word PIC24 `CALL`/`GOTO` 23-bit PC address (`(S+A) >> 1`), 4-byte aligned | PIC24 / dsPIC |
| 28 | `MVC_PIC24_REL16` | one-word PIC24 `BRA`/`BRA cc`/`RCALL` signed 16-bit word offset (`(S+A-(P+4)) >> 2`) | PIC24 / dsPIC |
| 29 | `MVC_PIC24_IMM16` | one-word PIC24 `MOV #lit16, Wnd` 16-bit literal (`S+A` in bits 19..4) | PIC24 / dsPIC |
| 30 | `MVC_PIC24_PC24` | 4-byte PIC24 IVT program word (`(S+A) >> 1` with phantom `0x00`), written via `pc24(expr)` | PIC24 / dsPIC |
| 31 | `MVC_C2000_ADDR22` | 32-bit C28x `LCR #22bit`/`LB 22bit` 22-bit PC word address (`(S+A) >> 1`), 2-byte aligned | C2000 (TMS320C28x) |
| 32 | `MVC_C2000_IMM22` | 32-bit C28x `MOVL XARn, #22bit` raw 22-bit byte address (`S+A`) | C2000 (TMS320C28x) |
| 33 | `MVC_C2000_REL16` | 32-bit C28x `B target, COND` signed 16-bit word offset (`(S+A-P) >> 1`, relative to instruction PC) | C2000 (TMS320C28x) |
| 34 | `MVC_C2000_REL8` | 16-bit C28x `SB target, COND` signed 8-bit word offset (`(S+A-P) >> 1`, relative to instruction PC) | C2000 (TMS320C28x) |
| 35 | `MVC_C2000_VEC22` | 4-byte LE C28x CPU vector entry (`(S+A) >> 1` in bits 21..0), written via `pc22(expr)` | C2000 (TMS320C28x) |
| 36 | `MVC_SH_DISP12` | 16-bit LE SH-4 `BRA`/`BSR` signed 12-bit word offset (`(S+A-(P+4)) >> 1`) | SuperH (SH-4) |
| 37 | `MVC_SH_DISP8` | 16-bit LE SH-4 `BT`/`BF`/`BT/S`/`BF/S` signed 8-bit word offset (`(S+A-(P+4)) >> 1`) | SuperH (SH-4) |
| 38 | `MVC_SH_PCREL8L` | 16-bit LE SH-4 `MOV.L @(disp,PC),Rn`/`MOVA` unsigned 8-bit 4-byte-scaled offset (`(S+A-((P&~3)+4)) >> 2`) | SuperH (SH-4) |
| 39 | `MVC_SH_PCREL8W` | 16-bit LE SH-4 `MOV.W @(disp,PC),Rn` unsigned 8-bit 2-byte-scaled offset (`(S+A-(P+4)) >> 1`) | SuperH (SH-4) |
| 40 | `MVC_PIC10_CALL8` | 12-bit LE PIC10 `CALL` 8-bit word address (`(S+A) >> 1`, `0..510` even; hardware clears `PC<8>`) | PIC10 baseline |
| 41 | `MVC_PIC10_GOTO9` | 12-bit LE PIC10 `GOTO` 9-bit word address (`(S+A) >> 1`, `0..1022` even) | PIC10 baseline |
| 42 | `MVC_PIC10_FILE5` | 12-bit LE PIC10 5-bit file register field `f<4:0>` (`0..31` in byte 0 bits `4..0`) | PIC10 baseline |
| 43 | `MVC_RX_PCREL8` | 8-bit signed RX `BCnd.B`/`BRA.B` PC-relative displacement (`S+A-(P-1)`, `-128..127`) | Renesas RX |
| 44 | `MVC_RX_PCREL16` | 16-bit LE signed RX `BRA.W`/`BSR.W`/`BEQ.W`/`BNE.W` PC-relative displacement (`S+A-(P-1)`, `-32768..32767`) | Renesas RX |
| 45 | `MVC_RX_PCREL24` | 24-bit LE signed RX `BRA.A`/`BSR.A` PC-relative displacement (`S+A-(P-1)`, `-8388608..8388607`) | Renesas RX |
| 46 | `MVC_TC_DISP24` | 32-bit LE TriCore `B`-format (`CALL`/`J`) signed 24-bit halfword PC-relative displacement (`(S+A-P)>>1`, `disp24[23:16]` at `[15:8]`, `disp24[15:0]` at `[31:16]`) | Infineon TriCore |
| 47 | `MVC_TC_DISP15` | 32-bit LE TriCore `BRR`/`BRC`-format conditional branch signed 15-bit halfword displacement (`(S+A-P)>>1` at `[30:16]`) | Infineon TriCore |
| 48 | `MVC_TC_HI16` | 32-bit LE TriCore `RLC`-format (`MOVH`/`MOVH.A`) signed-adjusted high 16-bit immediate (`((S+A+0x8000)>>16)&0xFFFF` at `[27:12]`) | Infineon TriCore |
| 49 | `MVC_TC_LO16_RLC` | 32-bit LE TriCore `RLC`-format (`ADDI`) low 16-bit immediate (`(S+A)&0xFFFF` at `[27:12]`) | Infineon TriCore |
| 50 | `MVC_TC_LO16_BOL` | 32-bit LE TriCore `BOL`-format (`LEA`/`LD.*`/`ST.*`) split low 16-bit offset (`lo[5:0]` at `[21:16]`, `lo[15:10]` at `[27:22]`, `lo[9:6]` at `[31:28]`) | Infineon TriCore |
| 51 | `MVC_ARC_ME32` | 32-bit middle-endian ARCv2 `limm` word (`S+A`, high halfword LE first, low halfword LE second) | Synopsys ARC (ARCv2) |
| 52 | `MVC_ARC_S25W_PCREL` | 32-bit ME ARCv2 `BL s25` word-aligned PC-relative displacement (`(S+A)-(P&~3)`, `s[10:2]` at `[26:18]`, `s[20:11]` at `[15:6]`, `s[24:21]` at `[3:0]`) | Synopsys ARC (ARCv2) |
| 53 | `MVC_ARC_S25H_PCREL` | 32-bit ME ARCv2 `B s25` halfword-aligned PC-relative displacement (`(S+A)-(P&~3)`, `s[10:1]` at `[26:17]`, `s[20:11]` at `[15:6]`, `s[24:21]` at `[3:0]`) | Synopsys ARC (ARCv2) |
| 54 | `MVC_ARC_S21H_PCREL` | 32-bit ME ARCv2 `Bcc s21` halfword-aligned PC-relative displacement (`(S+A)-(P&~3)`, `s[10:1]` at `[26:17]`, `s[20:11]` at `[15:6]`) | Synopsys ARC (ARCv2) |

Further numbers are added with each family, on this page.

## 4. Encoding sources

Every table is copied by hand from the maker's own publication. Texts are kept in `.dmp/.chips/asmfam` (ignored, never committed).

| Family | Document (retrieved 2026-12-05 from the maker's site) | Tables |
| :--- | :--- | :--- |
| 8051 | Atmel (Microchip) "8051 Microcontroller Instruction Set", 0509C-8051-07/06 | instruction definitions, each with its bytes |
| 8051, second source | Texas Instruments, MSC1210 user's guide, SBAU077 (the core is an 8052), from www.ti.com | appendix on the instructions; special function registers, interrupts, memory organization |
| PIC10 baseline | PIC10F200/202/204/206 data sheet, DS40001239F | Section 10, Table 10-2 |
| PIC16 mid range | PIC16F87XA data sheet, DS39582C | Section 15, Table 15-2 |
| PIC18 | PIC18(L)F2X/4XK22 data sheet, DS40001412G | Section 25, Table 25-2 |
| PIC24, dsPIC | 16 bit MCU and DSC Programmer's Reference Manual, DS70000157G | instruction descriptions |
| STM8 | PM0044, STM8 CPU programming manual, Doc ID 13590 Rev 3 | Section 7 |
| C2000 (C28x) | TMS320C28x CPU and Instruction Set Reference Guide, SPRU430F | instruction descriptions |
| SuperH | SH-4 Software Manual, Rev. 6.00 | instruction descriptions |
| RX | RX Family User's Manual: Software Rev. 1.20 (R01US0032EJ0120) and RX62N/RX621 Hardware Manual Rev. 1.30 (R01UH0033EJ0130) | Section 3.2, Section 4.2, Figs. 2.8 and 4.1 |
| TriCore | Infineon TriCore TC1.6.2 Core Architecture Manual - Instruction Set, Volume 2 (of 2), V1.2.2 (2020-01-15) | Section 1.2 (Table 6), Section 3.1 |
| ARC (ARCv2 HS / EM) | Synopsys ARCv2 ISA Public Programmer's Reference Manual for ARC HS Processors (Ver. 6359-004, Aug. 2024), ARCv2 System V ABI Supplement (Ver. 4092-006, Dec. 2018), and DesignWare ARC HSDK User Guide (Ver. 5793-002, Jan. 2018) | Chapters 4, 5, 6, 7; ABI Tables 2-3, 3-2; HSDK Section 4.1 Fig. 23 |

Not covered by these: the PIC12 and PIC16 "enhanced mid range" core (its data sheet is not yet read), PIC18 extended instruction set, the
register maps and device files needed for chip descriptions.

## 5. What each family needs from the language and the back end

**Accepted** (2026-12-05, under the owner's standing order to follow recommendations): the conventions, memory models and refusals of this
section are the ones the back ends are written to.

No calling convention of a maker or standard owner was read for any of them, and no compiler for them is on the host. **mvc therefore defines
its own convention for each; code of other compilers cannot be called.** These are the proposals the first back ends are written to; each is
recorded for the owner.

| Family | Stack and frames | Pointers and spaces | Refused |
| :--- | :--- | :--- | :--- |
| 8051 | `SP` in internal memory holds return addresses; frames on a software stack in external memory (`MOVX` through `DPTR`), its pointer in internal memory | pointers are 16 bit external addresses; constants in code memory are `@progmem` data read by `MOVC`, as on AVR; special function registers by their direct address through library words | parts without external or on chip auxiliary memory; register bank switching |
| PIC10, PIC12, PIC16 | no data stack exists and the return stack is 2 or 8 deep: every function's frame is placed at a fixed address worked out from the whole call graph; one object holds the whole program | one byte file addresses with banks selected by the back end; constants as `RETLW` tables | recursion, calls through function values, call depth beyond the return stack, a call from an interrupt and the main code to one function |
| PIC18 | return stack 31 deep (checked on the call graph); frames on a software stack through `FSR1` with indexed access | pointers are 12 bit data addresses; constants through table reads | recursion beyond what the return stack can be shown to hold |
| STM8 | the hardware stack, frames through `(offset,SP)` (reach 255; larger frames through `X`) | 16 bit pointers (the first 64 KiB); code above it only for jumps, by 24 bit instructions | the medium and large code models at first |

All values stay in memory, as in the other narrow back ends. 16, 32 and 64 bit arithmetic goes through helper functions of `library/core`.

## 6. Order and what remains unverifiable

Order: 8051, PIC (mid range, then PIC18, then baseline), STM8, then PIC24 and dsPIC, SuperH, C2000; RX, TriCore, ARC when manuals are there. One
commit for each family: table, assembler rows, back end.

**No independent assembler, disassembler or simulator for these families is on the host.** What this means:

| Cannot be checked here | What is done instead | What would settle it |
| :--- | :--- | :--- |
| every encoding | the worked bytes and opcode maps printed in the manuals are transcribed into test sources as expected bytes, from a second reading than the table | comparison on a GitHub runner at the test stage with packaged assemblers (SDCC's `sdas8051` and `sdasstm8`, `gpasm` for PIC); the owner decides on that |
| instruction behaviour, flags, timing | nothing | a simulator or a board |
| relocation meanings | mvc defines them; the linker is the only consumer | the same comparison, on linked images |
| the family's errata and configuration words | nothing is written into configuration memory without a chip description | maker documents per part |

Until such a comparison has been made, **code of these back ends is not to be put on hardware that can be damaged by wrong instructions.**

## 7. What is built (2026-12-05)

The assembler (`output/assemble.vtra`), the object writer (`output/object.vtra`), the relocations of Section 3 in the linker
(`output/link_own.vtra`) and the 8051: its table (`output/assemble_8051.vtra`) and its back end (`back/mcs51/`, Section 8). No other family
of this page has a table or a back end. The assembler is also reached by two verbs:

| Verb | Words |
| :--- | :--- |
| `mvc assemble` | `--target=8051 FILE -o FILE.o` |
| `mvc link` | `--target=8051 -T SCRIPT [--entry=SYM] [--format=binary] -o FILE FILE.o ...` |

| Point | As built |
| :--- | :--- |
| part operators | `lo8(expression)`, `hi8(expression)` around a whole operand of one byte |
| expressions | decimal and `0x` numbers and names joined by `+` and `-`; at most one name added and one subtracted; the difference of two places of one section is a number; `.` is the place where the line begins |
| sections | `.text` at the start and as a directive; `.section name,"awx"[,nobits or %nobits or %progbits]`; without flags, the names `.text`, `.data`, `.bss`, `.rodata` and those below them take the usual ones; the flag `R` is accepted and has no effect; a section without bytes takes `.zero` and `.p2align` |
| comments | `;` anywhere outside a text, `#` at the start of a line |
| operands | `a`, `c`, `ab`, `dptr`, `r0` to `r7`, `@r0`, `@r1`, `@dptr`, `@a+dptr`, `@a+pc`, `#expression`, `/bit`; direct bytes and bit addresses are expressions (no names of registers are built in) |
| jumps | `sjmp` and the conditional jumps name a label; within one section the byte is written, otherwise `MVC_REL8`. `ajmp` and `acall` always leave `MVC_51_ADDR11`. **No jump is lengthened**: the mnemonic written is the instruction assembled, so the passes of Section 2 that lengthen are not needed yet |
| `MOV direct,direct` | written `mov destination, source`, stored as `0x85`, **source address, destination address**. The two documents read disagree on paper: the Atmel definition prints the destination address first; SBAU077 states that "the operand bytes of the instruction are stored in reverse order" and gives the bytes `85H, 20H, 50H` as the move of location `0x20` to location `0x50`. The worked statement of the second source is followed. An independent assembler or a board would confirm it |
| refused | what the page's refusals name |
| linker | only objects with `.note.mvc` of the machine; flat images take the loaded bytes by load address, so data spaces are placed with `(NOLOAD)` or loaded `AT> code` |

Seen (nothing run): every instruction form once, assembled and linked, and the flat bytes compared by hand with the opcode maps. Test,
written and not yet run: `tests/vdk/tools/mvc/run/own_assembler.vtra`.

Enhanced mid-range PIC16 has no table and no back end; mid-range PIC16 is built in Section 14 and baseline PIC10 in Section 15.

## 8. The 8051 back end (written 2026-12-05; images linked and bytes read, nothing run)

`mvc build --target=8051` (firmware and kernel profiles) writes this assembly, assembles it with mvc's assembler and links with mvc's
linker, which is its default. `-S`, `-c`, `--format=binary` and `--chip` work; `--pic`, `--gc-sections`, `--thread-stack-limit` and `-g` are
refused.

| Point | As built |
| :--- | :--- |
| pointers and data | pointers, `usize` and `isize` are 16 bit addresses of the external data memory (`MOVX`); data lies there most significant byte first; address 0 is the null pointer |
| constants | copied with the initialised data from program memory into external memory at the start. `@progmem` data read by `MOVC` (Section 5) is **not built** |
| internal memory | `0x00` to `0x07` R0 to R7, bank 0; `0x08` to `0x0F` first operand and result; `0x10` to `0x17` second operand; `0x18` to `0x1F` product and remainder; `0x20`, `0x21` stack pointer of the frames; `0x22`, `0x23` scratch; the processor's stack from `0x30` |
| frames | in external memory, growing down: outgoing arguments, a slot of 8 bytes for each temporary, local variables; arguments are packed by their sizes; a result returns in internal `0x08` to `0x0F` |
| arithmetic | **routines of the back end** in assembly, weak, written into every unit (`back/mcs51/routines.vtra`), not functions of `library/core` as Section 5 expected; only the overflow test of 64 bit products comes from `library/core/wide.vtra`. Products and quotients take one bit in each of 64 rounds |
| speed and size | every operation moves through external memory: code is large and slow. Nothing was measured |
| interrupts | `@interrupt` functions take nothing; they save `ACC`, `B`, `PSW`, `DPTR` and internal `0x00` to `0x1F`, `0x22`, `0x23` (the last 33 bytes below the stack pointer of the frames) and select bank 0 |
| atomics | `IE` is saved, `EA` cleared, `IE` restored: one processor, no other bus master |
| volatile | accesses of 8 bits only (`access_too_wide`) |
| `$asm` | target `"8051"`; `@cfg(target_arch = "8051")`; up to four inputs of 16 bits in R6:R7, R4:R5, R2:R3, R0:R1; the output from R7 or R6:R7; the bank, `SP` and internal `0x20`, `0x21` stay |
| development checks | every check of the generated code; at every function entry the processor's stack against `__runtime_sp_limit` and the frames' against `__runtime_stack_limit`; reports reach `runtime_trap_report`. Production: a trap masks interrupts and stays |
| trap in an interrupt, recursion | allowed as elsewhere; the processor's stack holds at most 208 bytes, so depth is small |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.3. Tests, written and not yet run:
`tests/vdk/tools/mvc/run/own_assembler.vtra`, `tests/vdk/tools/mvc/run/mcs51_images.vtra`. **No simulator, board or independent assembler of
this family was used**: that the routines compute what they claim is not established (Section 6).

## 9. The STM8 back end (written 2026-12-05; images linked and bytes read, nothing run)

`mvc build --target=stm8` (firmware and kernel profiles), `mvc assemble --target=stm8`, and `mvc link --target=stm8` use `mvc`'s own
assembler (`output/assemble_stm8.vtra`, following ST PM0044 Rev 3 Section 7) and own linker (`EM_STM8 = 186`, big endian, `.note.mvc`,
`MVC_ABS24` for 24-bit vector/far addresses and `MVC_REL8` for relative branches). `-S`, `-c`, `--format=binary`, and `--chip` work;
`--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 16-bit pointers (`usize`/`isize` = 2 bytes), big endian, code and data within the first 64 KiB (`code.origin = 0x8000`) |
| scratch RAM | bytes `0x00` to `0x1F` of RAM belong to `mvc`'s back-end routines (`back/stm8/routines.vtra`); results return in `0x00`..`0x07` |
| frames | on the hardware stack (`SP`), addressed via `ldw x,sp; addw x,#offset`; outgoing arguments packed by size; max frame 32000 bytes |
| interrupts | `@interrupt` functions save `0x00`..`0x1F` across the handler and return with `iret`; `runtime_swi` handles `trap`, `runtime_irq_0`..`mvc_irq_29` handle interrupts |
| atomics | `push cc; sim; ...; pop cc` (single processor) |
| volatile | accesses of 8 bits only (`access_too_wide`) |
| `$asm` | target `"stm8"`; `@cfg(target_arch = "stm8")`; up to 2 inputs of 16 bits in `X` and `Y`; output from `A` (1 byte) or `X` (2 bytes); `sp` cannot be clobbered |
| assembler note | `MOV shortmem,shortmem` uses opcode `0x45` per PM0044 Section 7 detailed description; indirect pointer forms `[...]` are refused by name |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.4. **No simulator, board, or independent assembler (such as `sdasstm8`) was
used**: the vector table, startup sequence, and ELF/flat binary bytes were checked by hand against PM0044.

## 10. The PIC18 back end (written 2026-12-05; images linked and bytes read, nothing run)

`mvc build --target=pic18` (firmware and kernel profiles), `mvc assemble --target=pic18`, and `mvc link --target=pic18` use `mvc`'s own
assembler (`output/assemble_pic18.vtra`, following Microchip DS40001412G Section 25, Table 25-2 and Section 25.1.1) and own linker
(`EM_MCHP_PIC = 204`, ELF32 little endian, `.note.mvc`, `MVC_PIC_ADDR20 = 25` for two-word `CALL`/`GOTO`, `MVC_PIC_FILE = 26` for file
register fields, plus `MVC_LOW8`/`MVC_HIGH8`/`MVC_UPPER8`/`MVC_ABS8`/`MVC_ABS16`). `-S`, `-c`, `--format=binary`, and `--chip` work;
`--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 16-bit pointers (`usize`/`isize` = 2 bytes) holding 12-bit data addresses, little endian; code up to 64 KiB (`code.origin = 0x0000`) |
| constants | `.rodata` copied with `.data` from program memory into RAM via `TBLRD*+` at startup so all data pointers are uniform 12-bit RAM addresses |
| scratch RAM | Access Bank bytes `0x00` to `0x1F` belong to `mvc`'s back-end routines (`back/pic18/routines.vtra`); results return in `0x00`..`0x07` |
| frames | software data stack via `FSR1` (pointing to next free byte below frame, addressed via `FSR0 = FSR1 + 1 + offset`); hardware return stack (31 deep) holds return addresses; max frame 3800 bytes |
| interrupts | `@interrupt` functions (`runtime_irq_high` at `0x0008`, `runtime_irq_low` at `0x0018`) save core SFRs and `0x00`..`0x1F` via `POSTDEC1`, restore via `PREINC1`, and return with `retfie` |
| atomics | saves `INTCON`, clears `GIE/GIEH` (`bcf 0xf2,7,0`), restores previous `GIE` (single processor) |
| volatile | accesses of 8 bits only (`access_too_wide`) |
| `$asm` | target `"pic18"`; `@cfg(target_arch = "pic18")`; up to 2 inputs of 16 bits in `FSR0` and `FSR2`; output from `WREG` (1 byte) or `FSR0` (2 bytes); `fsr1`/`fsr1l`/`fsr1h`/`stkptr` cannot be clobbered |
| development checks | every check of generated code; at every function entry checks `STKPTR<4:0>` (<= 27) and `FSR1 - total` against `__runtime_stack_limit`; reports reach `runtime_trap_report` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.5. **No simulator, board, or independent assembler (such as `gpasm` or `mpasm`)
was used**: the ELF32 little-endian header (`EM_MCHP_PIC = 204`), vector table, startup sequence, and `.data` load bytes were checked by hand
against Microchip DS40001412G.

## 11. The PIC24 / dsPIC back end (written 2026-12-05; images linked and bytes read, nothing run)

`mvc build --target=pic24` (firmware and kernel profiles), `mvc assemble --target=pic24`, and `mvc link --target=pic24` use `mvc`'s own
assembler (`output/assemble_pic24.vtra`, following Microchip DS70000157G Section 5) and own linker (`EM_DSPIC30F = 118`, ELF32 little endian,
`.note.mvc`, `MVC_PIC24_ADDR23 = 27`, `MVC_PIC24_REL16 = 28`, `MVC_PIC24_IMM16 = 29`, `MVC_PIC24_PC24 = 30`). Each 24-bit instruction word
is stored as 4 little-endian bytes (`inst[7:0], inst[15:8], inst[23:16], 0x00` phantom byte) matching Microchip ELF/HEX conventions, where
`PC = section_byte_address >> 1`. `-S`, `-c`, `--format=binary`, and `--chip` work; `--pic`, `--gc-sections`, `--thread-stack-limit`, and
`-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 16-bit little-endian pointers (`usize`/`isize` = 2 bytes), RAM starting at `0x0800` or higher; code ELF image up to 64 KiB (16384 24-bit instruction words, PC `0x0000`..`0x7FFE`) |
| constants | `.rodata` copied with `.data` from program memory into RAM via `TBLRDL.B` (`TBLPAG = 0`) at startup so all data pointers are uniform 16-bit RAM addresses |
| registers | `W0`..`W3` 64-bit accumulator A and return value; `W4`..`W7` operand B; `W8`, `W9` address scratch; `W10`..`W13` working/remainder scratch; `W14` frame pointer; `W15` upward hardware stack pointer; zero scratch RAM bytes required |
| frames | hardware stack via `W15` (grows **upward**) and `W14` via `LNK #frame` / `ULNK` (even frame up to 16380 bytes); outgoing arguments pushed on `W15` before `CALL` and popped afterwards; incoming arguments sit at `W14 - 6 - arg_even + off` |
| interrupts | `@interrupt` functions (`runtime_oscillator_fail`, `runtime_address_error`, `runtime_stack_error`, `runtime_math_error`, `runtime_irq_0`..`runtime_irq_N`) save `W0`..`W13` via `push.d` / `pop.d` and return with `retfie` |
| atomics | `push 0x0042` (`SR`), sets `IPL<2:0> = 7` (`ior #0x00e0`), performs operation, `pop 0x0042` (single processor) |
| volatile | native 8-bit (`mov.b`) and 16-bit (`mov`) accesses (`access_too_wide` for wider) |
| `$asm` | target `"pic24"`; `@cfg(target_arch = "pic24")`; up to 4 inputs of 16 bits in `W0`..`W3`; output from `W0` (1 or 2 bytes); `w14`/`w15`/`fp`/`sp`/`splim` cannot be clobbered |
| development checks | every check of generated code; at every function entry checks `W15 + frame + max_outgoing + 8 < __runtime_stack_limit` (plus hardware `SPLIM` set to `__runtime_stack_top - 2` at startup); reports reach `runtime_trap_report` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.6. **No simulator, board, or independent assembler (such as `xc16-as`) was
used**: the ELF32 little-endian header (`EM_DSPIC30F = 118`), reset vector, IVT entries, 16-instruction startup sequence, `CALL main`, and
`.data` load bytes were checked by hand against Microchip DS70000157G.

## 12. The TI C2000 (TMS320C28x) back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=c2000` (firmware and kernel profiles), `mvc assemble --target=c2000`, and `mvc link --target=c2000` use `mvc`'s own
assembler (`output/assemble_c2000.vtra`, following Texas Instruments SPRU430F Chapters 5 and 6) and own linker (`EM_TI_C2000 = 141`, ELF32
little endian, `.note.mvc`, `MVC_C2000_ADDR22 = 31`, `MVC_C2000_IMM22 = 32`, `MVC_C2000_REL16 = 33`, `MVC_C2000_REL8 = 34`,
`MVC_C2000_VEC22 = 35`). Each 16-bit instruction word is stored as 2 little-endian bytes (32-bit instructions as Word 0 followed by Word 1),
where C28x 22-bit program `PC = section_byte_address >> 1`. `-S`, `-c`, `--format=binary`, and `--chip` work; `--pic`, `--gc-sections`,
`--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| 16-bit word memory & `CHAR_BIT = 8` | TMS320C28x hardware addresses 16-bit words, whereas `mvc` uses 8-bit bytes (`CHAR_BIT = 8`). Every `mvc` pointer (`usize`/`isize` = 4 bytes, little endian) holds a **32-bit byte address** `p`: the C28x 16-bit word address is `p >> 1` and the byte lane is `p & 1` (0 = bits 7..0, 1 = bits 15..8). Byte loads/stores mask and shift within the enclosing 16-bit word; 32-bit frame slots and `.data`/`.bss` sections are 4-byte aligned (even 16-bit word addresses per SPRU430F 1.4.3). Code pointers shift right by 1 before `LCR *XAR7`. |
| constants | `.rodata` copied with `.data` from program memory into RAM via unified 16-bit word moves at startup so all data pointers are uniform 32-bit byte addresses |
| registers | `ACC:P` 64-bit accumulator A and return value (`P` = bits 31..0, `ACC` = bits 63..32); `XAR1:XAR0` 64-bit operand B; `XAR2` frame pointer (16-bit word address); `XAR3:XT` working/remainder scratch; `XAR4`..`XAR7` address/call/helper scratch; `SP` upward 16-bit hardware stack pointer (even-word aligned); zero scratch RAM bytes required |
| frames | hardware stack via `SP` (grows **upward**, `ADDB SP`/`SUBB SP`) and `XAR2` frame pointer (4-byte-aligned frame up to 32000 bytes); `LCR` pushes 2-word `RPC`, prologue pushes 2-word `XAR2` (total 8 bytes); outgoing arguments sit below `RPC` and incoming arguments at `(XAR2 << 1) - 8 - arg_even4 + off` |
| arithmetic | weak routines (`back/c2000/routines.vtra`) using native C28x 64-bit `ACC:P` instructions (`ADDUL`/`ADDCL`, `SUBUL`/`SUBBL`, `NEG64`, `CMP64`, `LSL64`/`LSR64`/`ASR64`) plus 64-round shift-add multiply and restoring divide; signed comparisons handle C28x `LT` (`N=1`) combined with `V` (`OV`) |
| interrupts | `@interrupt` functions (`runtime_irq_1`..`runtime_irq_31`, with `runtime_nmi` on vector 18 and `runtime_illegal` on vector 19) save `RPC`, `AR1H:AR0H`, `XAR2`..`XAR7`, and `XT` (in addition to hardware-stacked `T:ST0`, `ACC`, `P`, `AR1:AR0`, `DP:ST1`, `DBGSTAT:IER`, `PC`), enforce `C28ADDR`/`CLRC SXM`/`CLRC OVM`, and return with `IRET` |
| atomics | `PUSH ST1`, `SETC INTM`, performs operation, `POP ST1` (preserves prior `ST1.INTM`; single processor) |
| volatile | 8-bit (byte-lane RMW), native 16-bit (`MOV`), and native 32-bit (`MOVL`) accesses (`access_too_wide` for 64-bit) |
| `$asm` | target `"c2000"`; `@cfg(target_arch = "c2000")`; up to 4 inputs of 32 bits in `XAR4`..`XAR7`; output from `P` (1, 2, or 4 bytes) or `ACC:P` (8 bytes); `xar2`/`ar2`/`sp`/`rpc`/`st1` cannot be clobbered |
| development checks | every check of generated code; at every function entry checks `SP + frame_words + max_out_words + 16 < (__runtime_stack_limit >> 1)`; reports reach `runtime_trap_report` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.7. **No simulator, board, or independent assembler (such as `cl2000`/`asm2000`)
was used**: the ELF32 little-endian header (`EM_TI_C2000 = 141`), CPU vector table, startup sequence (`C28OBJ`, `C28ADDR`, `C28MAP`,
`SETC INTM`, `CLRC SXM`, `CLRC OVM`, `SP` setup, `.data`/`.bss` loops, `LCR main`), and `.data` load bytes were checked by hand against
Texas Instruments SPRU430F.

## 13. The Renesas SuperH (SH-4) back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=sh4` (alias `--target=superh`, firmware and kernel profiles), `mvc assemble --target=sh4`, and `mvc link --target=sh4`
use `mvc`'s own assembler (`output/assemble_sh4.vtra`, following Renesas SH-4 Software Manual Rev. 6.00 Section 7, Tables 7.3–7.8) and own
linker (`EM_SH = 42`, ELF32 little endian, `.note.mvc`, `MVC_SH_DISP12 = 36`, `MVC_SH_DISP8 = 37`, `MVC_SH_PCREL8L = 38`,
`MVC_SH_PCREL8W = 39`, plus `MVC_ABS32 = 4` for 32-bit literal pools). Every instruction is a fixed 16-bit little-endian word; delayed
branches (`BRA`, `BSR`, `JMP`, `JSR`, `RTS`, `RTE`) emit an explicit delay-slot `NOP`. `-S`, `-c`, `--format=binary`, and `--chip` work;
`--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers & memory | 32-bit little-endian pointers (`word_bytes = 4`); general loads/stores (`runtime_sh4_load`/`runtime_sh4_store`) copy byte-by-byte so unaligned accesses never trigger an SH-4 Address Error; volatile accesses use native `MOV.B`/`MOV.W`/`MOV.L` |
| literal pools | 32-bit constants, symbol addresses, and branch/call targets load via `MOV.L @(disp,PC),Rn` from 4-byte-aligned literal pools automatically flushed within 512 bytes (well within the 1020-byte hardware limit) and at function end |
| registers | `r1:r0` 64-bit accumulator A and return value (`r0` = low 32 bits, `r1` = high 32 bits); `r3:r2` 64-bit operand B; `r5:r4` 64-bit working/remainder scratch; `r6` address scratch; `r7` count/indirect call target (`JSR @r7; NOP`); `r8`..`r13` helper scratch; `r14` frame pointer (bottom of frame); `r15` downward-growing hardware stack pointer (4-byte aligned); `pr` link register |
| frames | downward `r15` stack (`STS.L PR,@-R15`, `MOV.L R14,@-R15`, allocate frame, `MOV R15,R14`; up to 262144 bytes); temporaries `t=0..7` accessed directly via `MOV.L @(disp,R14)`; incoming arguments at `R14 + frame + 8 + at`; epilogue restores `R14`/`PR` and returns with `RTS; NOP` |
| arithmetic | weak routines (`back/sh4/routines.vtra`) using native `ADDC`/`SUBC`/`NEGC` 64-bit add/sub/negate, `DMULU.L`+`MUL.L` hardware 64-bit multiply, `SHLL`/`SHLR`/`SHAR`+`ROTCL`/`ROTCR` shifts, and 64-round restoring divide |
| interrupts | `@interrupt` functions (`runtime_irq`, `runtime_exception`, `runtime_tlb_miss`) save `PR`, `MACH`, `MACL`, and `r0`..`r13` (plus `r14` in the frame prologue) and return with `RTE; NOP` |
| atomics | saves `SR` (`STC.L SR,@-R15`), masks interrupts via `SR.IMASK = 15` (`STC SR,R0; OR #0xF0,R0; LDC R0,SR`), performs the operation, and restores `SR` via `LDC.L @R15+,SR` (single processor) |
| volatile | native 8-bit (`MOV.B`), 16-bit (`MOV.W`), and 32-bit (`MOV.L`) accesses (`access_too_wide` for 64-bit) |
| `$asm` | target `"sh4"` or `"superh"`; `@cfg(target_arch = "sh4")`; up to 4 inputs of 32 bits in `r4`..`r7`; output from `r0` (1, 2, or 4 bytes) or `r1:r0` (8 bytes); `r14`/`r15`/`fp`/`sp`/`pr`/`sr` cannot be clobbered |
| development checks | every check of generated code; at every function entry checks `R15 >= __runtime_stack_limit + frame + outgoing + 64`; reports reach `runtime_trap_report` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.8. **No simulator, board, or independent assembler (such as `sh-elf-as`)
was used**: the ELF32 little-endian header (`EM_SH = 42`), reset/`VBR` vector stubs (`+0x000`/`+0x100`/`+0x400`/`+0x600`), startup sequence
(`LDC R0,VBR`, `R15` setup, `.data`/`.bss` loops, `JSR @R7` to `main`), literal pools, `RTE; NOP`, and `.data` load bytes were checked by
hand against Renesas SH-4 Software Manual Rev. 6.00 (REJ09B0318-0600).

## 14. The PIC16 mid-range (14-bit core) back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=pic16` (firmware and kernel profiles), `mvc assemble --target=pic16`, and `mvc link --target=pic16` use `mvc`'s own
assembler (`output/assemble_pic16.vtra`, covering all 35 instructions of Microchip DS39582C Section 15, Table 15-2) and own linker
(`EM_MCHP_PIC = 204`, ELF32 little endian, `.note.mvc`, `MVC_PIC_ADDR11 = 24` for 11-bit word-addressed `CALL`/`GOTO` with 2K-word page
checking, `MVC_PIC_FILE = 26` for 7-bit file register fields, plus `MVC_LOW8`/`MVC_HIGH8`/`MVC_UPPER8`/`MVC_ABS8`). Each 14-bit instruction
word is stored as 2 little-endian bytes (bits 13..0, upper 2 bits 0), where program word address = byte offset `>> 1`. `-S`, `-c`,
`--format=binary`, and `--chip` work; `--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 16-bit little-endian pointers (`word_bytes = 2`) holding 9-bit data addresses (`STATUS.IRP` + `FSR`, `0x000..0x1FF` across all 4 banks) |
| Common RAM & scratch | Common RAM `0x70..0x7F` (accessible from all banks): `0x70..0x77` 64-bit accumulator A / return value, `0x78..0x7B` pointer/count/scratch, `0x7C..0x7F` IRQ context save (`W`, swapped `STATUS`, `PCLATH`, `FSR`); Bank 0 `.bss` holds `__runtime_p16_b` (8B), `__runtime_p16_r` (8B), `__runtime_p16_tmp` (4B) |
| static frames & call graph | no data stack; 8-deep hardware return stack; static whole-module call-graph analysis refuses recursion, indirect calls, call depth > 6 (or combined `main + @interrupt + 1 > 6`), and functions reachable from both `main` and `@interrupt`. Each function gets a static frame `.Lp16f_<idx>` (aliased `<name>__p16p` for incoming parameters) with loop-safe liveness-reused 8-byte temporary slots in `.p16frame` (Bank 1) or `.p16irqframe` (Bank 2) |
| arithmetic | strict leaf routines (`back/pic16/routines.vtra`, 0 nested `CALL`s so helpers consume at most 1 hardware return stack level) for 64-bit add, subtract, negate, bitwise, shifts, shift-and-add multiply, and unified restoring unsigned/signed/floor divide |
| interrupts | `@interrupt` (`runtime_irq` at word `0x0004` = byte `0x0008`) saves `W`/`STATUS`/`PCLATH`/`FSR` in Common RAM `0x7C..0x7F` per DS39582C Example 14-1, saves `A`/`S`/`B`/`R`/`tmp` into `__runtime_p16_irqsave` (`.p16irqframe`), restores on exit, and returns with `retfie` |
| atomics | saves `INTCON` (`0x0B`), clears `GIE` (`bcf 0x0b,7`), performs operation, restores prior `GIE` (single processor) |
| volatile | accesses of 8 bits only (`access_too_wide`) |
| `$asm` | target `"pic16"`; `@cfg(target_arch = "pic16")`; up to 2 inputs (`W` and `IRP:FSR`); output from `W` (1 byte) or `0x70:0x71` (2 bytes); `pcl`/`pclath` cannot be clobbered |
| development checks | every check of generated code plus static call-graph verification; trap stubs write `(kind, file, line)` to `runtime_trap_report__p16p` and jump to `runtime_p16_report` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.9. **No simulator, board, or independent assembler (such as `gpasm` or `mpasm`)
was used**: the ELF32 little-endian header (`EM_MCHP_PIC = 204`), reset (`0x0000`) and IRQ (`0x0004`) vectors, startup sequence, and `.data`
load bytes were checked by hand against Microchip DS39582C (PIC16F87XA Data Sheet).

## 15. The PIC10 baseline (12-bit core) back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=pic10` (firmware and kernel profiles), `mvc assemble --target=pic10`, and `mvc link --target=pic10` use `mvc`'s own
assembler (`output/assemble_pic10.vtra`, covering all 33 baseline 12-bit instructions of Microchip DS40001239F Section 10, Table 10-2) and
own linker (`EM_MCHP_PIC = 204`, ELF32 little endian, `.note.mvc`, `MVC_PIC10_CALL8 = 40` for 8-bit word-addressed `CALL` in `0x000..0x0FF`,
`MVC_PIC10_GOTO9 = 41` for 9-bit word-addressed `GOTO` in `0x000..0x1FF`, `MVC_PIC10_FILE5 = 42` for 5-bit file register fields `0..31`,
plus `MVC_LOW8`/`MVC_HIGH8`/`MVC_UPPER8`/`MVC_ABS8`). Each 12-bit instruction word is stored as 2 little-endian bytes (bits 11..0, upper 4
bits 0), where program word address = byte offset `>> 1`. `-S`, `-c`, `--format=binary`, and `--chip` work; `--pic`, `--gc-sections`,
`--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 16-bit little-endian pointers (`word_bytes = 2`) whose low byte holds a 5-bit single-bank file register address (`0x00..0x1F`, no banking); supports 8-bit and 16-bit integer operations (`>16-bit` operations and RAM string literals are cleanly refused with `unsupported_target`) |
| scratch RAM & globals | 6 bytes at `0x1A..0x1F` (`A0:A1`, `B0:B1`, `S0:S1`, valid on both PIC10F200 `0x10..0x1F` and PIC10F202 `0x08..0x1F`); initialized globals live in `.bss` and are populated at startup via `.runtime.data_init` (`movlw`/`movwf`) because baseline PIC10 has no `TBLRD`/`EEADR` instruction |
| static frames & call graph | no data stack; 2-deep hardware return stack; static whole-module analysis refuses `@interrupt`, recursion, indirect calls, and call depth > 1 from `main` (including any leaf helper, so total hardware depth `CALL main` + callee/helper <= 2). Every function gets a static frame `.Lp10f_<idx>` (aliased `<name>__p10p`) in `.p10frame` with 2-byte liveness-reused temp slots accessed directly by 5-bit file register address |
| arithmetic | load, store, add, sub, bitwise, negate, invert, compare, extend, copy, zero, and calls are fully inlined (0 `CALL`s) so `main` can call leaf user functions within the 2-deep stack; 16-bit multiply, restoring unsigned/signed/floor divide, and variable shifts call on-demand strict-leaf helpers (`back/pic10/routines.vtra`, ending in `retlw 0`) emitted only when referenced |
| interrupts & atomics | baseline PIC10 has no interrupt hardware (`@interrupt` refused by name); single-core with no interrupts makes atomic operations inherently atomic |
| volatile | accesses of 8 bits only (`access_too_wide`) |
| `$asm` | target `"pic10"`; `@cfg(target_arch = "pic10")`; up to 2 inputs (`W` and `FSR`); output from `W` (1 byte) or `0x1A:0x1B` (2 bytes); `pcl` cannot be clobbered |
| development checks | every 8/16-bit check of generated code plus static call-graph verification; compact 3-word trap stubs store trap kind in `0x1A` and jump to `runtime_p10_report` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.10. **No simulator, board, or independent assembler (such as `gpasm` or `mpasm`)
was used**: the ELF32 little-endian header (`EM_MCHP_PIC = 204`), all 33 12-bit instruction encodings, reset vector (`0x0000`), startup
`FSR`/`INDF` clear loop (`andlw 0x1f`), `.runtime.data_init`, and `CALL main` bytes were checked by hand against Microchip DS40001239F
(PIC10F200/202/204/206 Data Sheet).

## 16. The Renesas RX back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=rx` (firmware and kernel profiles) writes Renesas RXv1/RXv2 assembly, assembles it with `mvc`'s own RX assembler
(`output/assemble_rx.vtra`, variable-length 1..8 byte instructions, multi-byte immediates and displacements little endian), and links ELF32
little-endian objects (`EM_RX = 173`, relocations `MVC_ABS32`, `MVC_RX_PCREL8`, `MVC_RX_PCREL16`, `MVC_RX_PCREL24`) with `mvc`'s own linker.
`-S`, `-c`, `--format=binary`, and `--chip` work; `--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 32-bit little-endian pointers (`word_bytes = 4`), linear 4 GiB address space; `data.origin >= 4` keeps address 0 null |
| registers and frames | `r0` (`sp`) downward-growing hardware stack (4-byte aligned); `r14` (`fp`) frame pointer (bottom of frame, up to 262136 bytes via direct `disp[r14]` addressing); 64-bit accumulator A and return value in `r2:r1` (`r1` low, `r2` high), operand B in `r4:r3`, remainder/working in `r6:r5`, pointer scratch `r7`, count/indirect call `r8`, helper scratch `r9..r12`, atomic PSW save `r13` |
| arithmetic | weak helpers in `back/rx/routines.vtra`: native `add`/`adc` and `sub`/`sbb` (RX carry = no-borrow), `emulu`+`mul` 64-bit multiply, `shll`/`shlr`/`shar`+`rolc`/`rorc` 64-bit shifts, restoring 64-bit unsigned/signed/floor divide |
| interrupts & atomics | `@interrupt` saves/restores `r1..r15` via `pushm r1-r15` / `popm r1-r15` and returns with `rte`; single-processor atomics mask interrupts via `mvfc psw,r13` / `clrpsw i` / `mvtc r13,psw` |
| volatile | native 8/16/32-bit (`movu.b`/`movu.w`/`mov.l` and `mov.b`/`mov.w`/`mov.l`); accesses > 4 bytes refused with `access_too_wide` |
| `$asm` | target `"rx"`; `@cfg(target_arch = "rx")`; up to 4 inputs in `r1..r4`; output from `r1` (or `r2:r1`); `r0`/`sp`, `r14`/`fp`, and `psw` cannot be clobbered |
| development checks | downward hardware stack check (`r0 >= __runtime_stack_limit + frame + outgoing + 64`) at every function entry plus every overflow/divide/shift/bounds check, reporting `(kind, file, line)` in `r5..r7` to `runtime_rx_report(_stack)` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.11. **No simulator, board, or independent assembler was used**: the ELF32
little-endian header (`EM_RX = 173`), Fixed Vector Table (`0xFFFFFFD0..0xFFFFFFFF`, reset vector at `0xFFFFFFFC`), Relocatable Vector Table
(`INTB`), startup sequence (`mov.l`, `mvtc`, `.data` copy, `.bss` clear, `bsr.a main`), `@interrupt` (`pushm`/`popm`/`rte`), and `.data` load
bytes were checked by hand against Renesas R01US0032EJ0120 Rev. 1.20 and R01UH0033EJ0130 Rev. 1.30.

## 17. The Infineon TriCore back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=tricore` (firmware and kernel profiles) writes Infineon TriCore TC1.6.x 32-bit assembly, assembles it with `mvc`'s own TriCore assembler (`output/assemble_tricore.vtra`, 32-bit little-endian instruction words), and links ELF32 little-endian objects (`EM_TRICORE = 44`, relocations `MVC_ABS32`, `MVC_TC_DISP24`, `MVC_TC_DISP15`, `MVC_TC_HI16`, `MVC_TC_LO16_RLC`, `MVC_TC_LO16_BOL`) with `mvc`'s own linker. `-S`, `-c`, `--format=binary`, and `--chip` work; `--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 32-bit little-endian pointers (`word_bytes = 4`), linear 4 GiB address space; `data.origin >= 64` (64-byte aligned for CSA pool) keeps address 0 null |
| registers and frames | split data (`d0..d15`, pairs `e0..e14`) and address (`a0..a15`) registers; `a10` (`sp`) downward-growing hardware stack (4-byte aligned), `a14` (`fp`) frame pointer (bottom of frame, up to 262136 bytes); `CALL`/`RET` save and restore upper context (`PCXI`, `PSW`, `a10..a15`, `d8..d15`) in hardware CSAs; 64-bit accumulator A and return value in `d2:d3` (`e2`), operand B in `d4:d5` (`e4`), working/remainder in `d6:d7` (`e6`), helper status/flags in `d0`/`d1` (since `RET` restores caller `PSW`), pointers in `a2`/`a3`/`a4`, saved atomic `ICR.IE` in upper-context `d13` |
| arithmetic | weak helpers in `back/tricore/routines.vtra`: native `addx`/`addc` and `subx`/`subc` (reading `PSW.C`/`PSW.V` via `mfcr #0xFE04` before `ret`), `mul.u e8`+`mul` 64-bit multiply, `sh`/`sha` 64-bit shifts, restoring 64-bit unsigned/signed/floor divide using CSA-saved `d8..d12` |
| interrupts & atomics | `@interrupt` saves/restores lower context via `svlcx`/`rslcx` and returns with `rfe` (upper context saved/restored by hardware); single-processor atomics mask interrupts via `disable d13` / `restore d13` (preserved across helper calls by CSA) |
| volatile | native 8/16/32-bit (`ld.bu`/`ld.hu`/`ld.w` and `st.b`/`st.h`/`st.w`); accesses > 4 bytes refused with `access_too_wide` |
| `$asm` | target `"tricore"`; `@cfg(target_arch = "tricore")`; up to 4 inputs in `d4..d7`; output from `d2` (or `d2:d3`); `a10`/`sp`, `a11`/`ra`, `a14`/`fp`, `psw`, and `pcxi` cannot be clobbered |
| development checks | downward hardware stack check (`a10 >= __runtime_stack_limit + frame + outgoing + 64`) at every function entry plus every overflow/divide/shift/bounds check, reporting `(kind, file, line)` in `d4..d6` to `runtime_tc_report(_stack)` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.12. **No simulator, board, or independent assembler was used**: the ELF32 little-endian header (`EM_TRICORE = 44`), reset entry (`0x80000000`), CSA free-list init (`FCX`/`LCX`/`PCXI`), `BTV` `.traps` (256-byte aligned), `BIV` `.vectors` (8192-byte aligned), `call main`, `@interrupt` (`svlcx`/`rslcx`/`rfe`), atomics (`disable d13`/`restore d13`), and `.data` load bytes were checked by hand against Infineon TriCore TC1.6.2 Core Architecture Manual Vol. 2 V1.2.2 (2020-01-15).

## 18. The Synopsys ARC (ARCv2 HS / EM) back end (written 2026-12-06; images linked and bytes read, nothing run)

`mvc build --target=arc` (alias `--target=arcv2`; firmware and kernel profiles) writes Synopsys ARCv2 32-bit assembly, assembles it with `mvc`'s own ARCv2 assembler (`output/assemble_arc.vtra`, emitting 32-bit instructions and 32-bit `limm` words in Middle-Endian Storage: high halfword LE first, low halfword LE second), and links ELF32 little-endian objects (`EM_ARC_COMPACT2 = 195`, relocations `MVC_ABS32`, `MVC_ARC_ME32`, `MVC_ARC_S25W_PCREL`, `MVC_ARC_S25H_PCREL`, `MVC_ARC_S21H_PCREL`) with `mvc`'s own linker. `-S`, `-c`, `--format=binary`, and `--chip` work; `--pic`, `--gc-sections`, `--thread-stack-limit`, and `-g` are refused.

| Point | As built |
| :--- | :--- |
| pointers and data | 32-bit little-endian pointers (`word_bytes = 4`), linear 4 GiB address space; `data.origin >= 4` keeps address 0 null |
| registers and frames | `sp` (`r28`) downward-growing hardware stack (4-byte aligned), `fp` (`r27`) frame pointer (bottom of frame, up to 262136 bytes), `blink` (`r31`) link register saved/restored via `st.aw blink, [sp, -4]` / `ld.ab blink, [sp, 4]` and returned via `j [blink]`; 64-bit accumulator A and return value in `r0:r1`, operand B in `r2:r3`, working/remainder in `r4:r5`, pointer scratch `r6`, count/indirect-call target `r7` (`jl [r6]`), helper scratch `r8..r11`, saved atomic interrupt state in `r12` |
| arithmetic | weak helpers in `back/arc/routines.vtra`: native `add.f`/`adc.f` and `sub.f`/`sbc.f` (borrow-set carry polarity on ARCv2), `mpyu`+`mpymu`+`mpy` 64-bit multiply, `asl`/`lsr`/`asr` 64-bit shifts, restoring 64-bit unsigned/signed/floor divide |
| interrupts & atomics | `@interrupt` saves/restores `r0..r12`, `r30`, `blink`, and `fp` and returns with `rtie`; single-processor atomics mask and restore interrupts via `clri r12` / `seti r12` |
| volatile | native 8/16/32-bit (`ldb`/`ldh`/`ld` and `stb`/`sth`/`st`); accesses > 4 bytes refused with `access_too_wide` |
| `$asm` | target `"arc"` / `"arcv2"`; `@cfg(target_arch = "arc")`; up to 4 inputs in `r0..r3`; output from `r0` (or `r1:r0`); `sp`/`r28`, `fp`/`r27`, `blink`/`r31`, and `ilink`/`r29` cannot be clobbered |
| development checks | downward hardware stack check (`sp >= __runtime_stack_limit + frame + outgoing + 64`) at every function entry plus every overflow/divide/shift/bounds check, reporting `(kind, file, line)` in `r4..r6` to `runtime_arc_report(_stack)` |

Images of a chip: [29-mvc-chips.md](29-mvc-chips.md), Section 4.13. **No simulator, board, or independent assembler was used**: the ELF32 little-endian header (`EM_ARC_COMPACT2 = 195`), 1024-byte-aligned `.vectors` table (`INT_VECTOR_BASE` aux `0x25`), startup (`clri`, `mov sp`, `mov r0`, `sr r0, [0x25]`, `.data` copy, `.bss` clear, `bl main`), middle-endian `limm` halfword order, `rtie`, `clri r12`/`seti r12`, and `.data` load bytes were checked by hand against Synopsys ARCv2 ISA PRM Ver. 6359-004, ARCv2 ABI Ver. 4092-006, and HSDK User Guide Ver. 5793-002.
