# mvc: its own linker (design, 2026-12-05)

Owner decision of 2026-12-05: `mvc` gets its own linker, checked against LLD on GitHub runners at the test stage. Until that comparison has
passed for a target, its images are **unverified** and the linker is used only when asked for: `--ld=mvc`. `--ld=PATH` keeps meaning another
linker. Section 7 states what is written.

## 1. Task

Static, non relocatable images (`ET_EXEC`) for firmware and kernels: the chips `mvc` describes first. No shared objects, no dynamic linking, no
position independent images, no link time optimization, no versioned symbols.

## 2. Inputs

| Input | Accepted | Refused by name |
| :--- | :--- | :--- |
| objects | ELF relocatable files of the machine of the build: ELF32 or ELF64 in the data order of the target; those `mvc` writes, those the build host's `clang` writes for the same target, and mvc's own forms ([34](34-mvc-assembler-and-objects.md), with their `.note.mvc`) | another machine, class or order; shared objects and executables; objects whose processor flags disagree (float calling convention, architecture) |
| archives (`ar`) | not at first | refused; give the member objects |
| sections | `PROGBITS`, `NOBITS`, `NOTE`; `SYMTAB`, `STRTAB`, `REL`, `RELA` | `GROUP` (COMDAT), `TLS`, `INIT_ARRAY` and `FINI_ARRAY` unless the script places them by name, compressed sections, `SYMTAB_SHNDX` |
| symbols | local, global, weak, common, absolute, undefined | indirect functions, `STB_GNU_UNIQUE` |
| debugging | `.debug_*` sections are kept and relocated | other debug formats |

Symbol rules: one strong definition (two are an error naming both objects); a strong one wins over weak and common; common takes the largest size
and alignment; an undefined weak symbol is 0; any other undefined symbol is an error naming the first object that wants it.

## 3. The linker script

The subset that `chip/script.vtra` and `chip/flash.vtra` write, so that a program's own script of the same words works too:

| Construct | Meaning |
| :--- | :--- |
| `/* */` comments, `ENTRY(symbol)` | |
| `MEMORY { name : ORIGIN = n, LENGTH = n }` | regions; overflow of a region is an error stating by how much |
| `SECTIONS { ... }` | in order |
| `.name [address] [(NOLOAD)] : [AT(address)] [ALIGN(n)] { ... } > region [AT> region]` | output section: run address, load address |
| `/DISCARD/ : { *(names) }` | dropped |
| `*(a b.* *x)`, `KEEP(*(...))`, `*(COMMON)` | input sections of every file; `*` in names; order of files then of sections as given |
| `. = expression;`, `name = expression;` | the location counter only moves forward |
| `ALIGN(n)`, `ALIGN(e, n)`, `ADDR`, `LOADADDR`, `SIZEOF`, `ORIGIN`, `LENGTH` | |
| `ASSERT(expression, "text")` | |
| expressions | decimal and `0x` numbers, `+ - * / &`, comparisons, parentheses, 64 bit |
| data words `BYTE`, `SHORT`, `LONG` | little or big endian as the target |

Everything else of GNU or LLD scripts (`PHDRS`, `PROVIDE`, `SORT*`, `OVERLAY`, `FILL`, `INCLUDE`, `EXCLUDE_FILE`, `OUTPUT_*`, file name
patterns before the parentheses, `INPUT`, `GROUP`) is refused by name. An input section that no pattern takes and that occupies memory is an
**error**, not an orphan placed by a rule of the linker's own. Nothing is garbage collected: every input section of a taken file is in the image
(`KEEP` is accepted and changes nothing).

## 4. Output

An ELF executable with program headers for the loaded segments (load address as physical address), section headers and the symbol table; the
existing image writers (`--format=bin`, `hex`, `esp`) read it as they read another linker's. Same inputs, same bytes.

An output section placed in a region starts at the largest alignment its input sections ask for (as GNU `ld` places it); one with an address
of its own starts there. Gaps between input sections are zero in every section, where GNU `ld` and LLD fill gaps of code with no operation or
trap bytes. Sections marked mergeable (`SHF_MERGE`) are taken whole: equal strings and constants are not merged, so images with such
sections differ in places from those of linkers that merge.

## 5. Relocations

A family is linked only when its relocations are taken from a published document of the owner of its ABI. The lists are what `mvc`'s objects
hold today (measured 2026-12-05 with `llvm-readelf` over kernel builds of the test sources; objects made from other code hold more).
Any other type is refused by its number, with the object and section. Every value is range and alignment checked; **no veneer or trampoline is
made**: a branch that does not reach is an error. No relaxation: RISC-V and AVR relaxation markers are ignored where the document allows it, and
`R_RISCV_ALIGN` (which requires removing bytes) is refused.

| Order | Family | Relocations in mvc objects | Document | State |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Arm, 32 bit | `ABS32` (2), `THM_CALL` (10), `CALL` (28); to accept with them `NONE`, `REL32`, `JUMP24` (29), `THM_JUMP24` (30), `PREL31`, `TARGET1`, `V4BX` | `aaelf32.rst` of `ARM-software/abi-aa` | at hand |
| 2 | RISC-V 32 and 64 | `CALL_PLT` (19), `PCREL_HI20` (23), `PCREL_LO12_I` (24); with them `32`, `64`, `BRANCH`, `JAL`, `CALL`, `HI20`, `LO12_I`, `LO12_S`, `PCREL_LO12_S`, `RVC_BRANCH`, `RVC_JUMP`, `RELAX` (ignored), and for debugging sections `ADD8` to `SUB64`, `SUB6`, `SET6` to `SET32`, `32_PCREL`, `PLT32` | `riscv-elf.adoc` of `riscv-non-isa/riscv-elf-psabi-doc` | **written** |
| 3 | AArch64 | `ADR_PREL_PG_HI21` (275), `ADD_ABS_LO12_NC` (277), `CALL26` (283); with them `ABS16` to `ABS64`, `PREL16` to `PREL64`, `PLT32`, `MOVW_UABS_G0` to `G3` (263 to 269), `LD_PREL_LO19`, `ADR_PREL_LO21`, `ADR_PREL_PG_HI21_NC`, `TSTBR14`, `CONDBR19`, `JUMP26`, the `LDST*_ABS_LO12_NC` | `aaelf64.rst` of `ARM-software/abi-aa` | **written** |
| 4 | LoongArch64 | `B26`, `PCALA_HI20`, `PCALA_LO12`; with them `32`, `64`, `32_PCREL`, `64_PCREL`, `B16`, `B21`, `CALL36`, `PCREL20_S2`, the `ABS*` halves, `ADD*`/`SUB*` | `laelf.adoc` of `loongson/la-abi-specs`; the LoongArch reference manual, volume 1, for `CALL36` | **written** |
| 5 | x86_64, 32 bit x86 | `PC32`, `PLT32`; `32`, `PC32`; with them `64`, `PC64`, `32`, `32S`, the 16 and 8 bit types | `object-files.tex` of `x86-psABIs/x86-64-ABI` and `x86-psABIs/i386-ABI` | **written** |
| 6 | MSP430 | `16_BYTE`; with them `32`, `10_PCREL`, `16`, `16_PCREL`, `16_PCREL_BYTE`, `8` | published LLVM/GNU ELF definitions (`ELFRelocs/MSP430.def`, owner approved); verified against host `clang` objects | **written** |
| 7 | MIPS (PIC32) | `26`, `HI16`, `LO16`; with them `16`, `32` | System V ABI, MIPS RISC Processor Supplement, 3rd edition (the address of its publisher, `sco.com/developers/devspecs`) | **written** |
| 8 | PowerPC | `ADDR16_HA`, `ADDR16_LO`, `REL24`; with them `ADDR32`, `ADDR24`, `ADDR16`, `ADDR16_HI`, `ADDR14`, `REL14`, `UADDR32`, `UADDR16`, `REL32` | the maker's e500 ABI user's guide, Chapter 3 (it restates the 32 bit types; the base supplement was not found) | **written** |
| 8 | SPARC V8 | `HI22`, `LO10`, `WDISP30`; with them `8`, `16`, `32`, `DISP8` to `DISP32`, `WDISP22`, `22`, `13`, `PC10`, `PC22`, `UA32` | System V ABI, SPARC Processor Supplement, 3rd edition | **written** |
| 8 | Hexagon | `16_X`, `32_6_X`, `B22_PCREL`; with them `32`, `16`, `8`, `32_PCREL`, `LO16`, `HI16`, `B7` to `B15_PCREL`, `B32_PCREL_X`, `B7` to `B22_PCREL_X`, `6_PCREL_X` | the maker's ABI user guide, Section 12.4; two instruction encodings from the maker's programmer's reference manual | **written** (`16_X` and `6_PCREL_X` on one instruction each) |
| 9 | AVR | `16`, `16_PM`, `CALL`, `HI8_LDI`, `LO8_LDI`, `PORT6`, `LO8_LDI_GS`, `HI8_LDI_GS`; with them `32`, `7_PCREL`, `13_PCREL`, `HH8_LDI`, `MS8_LDI`, the `*_NEG` and `*_PM`/`*_PM_NEG` LDI forms, `LDI`, `6`, `6_ADIW`, `8`, `8_LO8`, `8_HI8`, `8_HLO8`, `PORT5` | published LLVM/GNU ELF definitions (`ELFRelocs/AVR.def`, owner approved); verified against host `clang` objects | **written** |
| 10 | Xtensa | `32`, `SLOT0_OP`; with them `32_PCREL`, and relaxation markers `ASM_EXPAND` and `ASM_SIMPLIFY` (ignored) | published LLVM/GNU ELF definitions (`ELFRelocs/Xtensa.def`, owner approved); slot-0 instruction encodings (`L32R`, `CALL0`–`CALL12`, `J`, `BZ`/`BI0`/`B1`/`LOOP`, `RRI8` branches) verified against host `clang` objects | **written** |
| 11 | m68k | `68K_32`; with them `16`, `8`, `PC32`, `PC16`, `PC8` | published LLVM/GNU ELF definitions (`ELFRelocs/M68k.def`, owner approved); verified against host `clang` objects | **written** |
| | mvc's own families | [34](34-mvc-assembler-and-objects.md) Section 3 | that page | 8051 **written** (`link_own.vtra`, reached by `mvc link`); the others with each assembler |

## 6. What the new object forms ask of the linker

| Family | Beyond placing and patching |
| :--- | :--- |
| 8051 | separate address spaces as separate regions (code, internal, external); `AJMP`/`ACALL` block check |
| PIC | pages and banks checked per relocation; the compiled stack is laid out by the compiler, so **one object holds the program** and the linker overlays nothing; configuration words from their own section |
| STM8 | 24 bit addresses; sections below 64 KiB checked for 16 bit references |
| PIC24, dsPIC | program addresses count words of 24 bits in a space where each takes two addresses |
| C2000 | addresses count 16 bit words |

For the last two the ELF byte offsets and the processor's addresses differ; their rules are written with their back ends.

## 7. What is written

`output/link.vtra` (objects of either class and data order, entries with or without addends, symbols), `output/link_script.vtra`
(Section 3, layout), `output/link_image.vtra` (families, relocation entries, debugging sections, image, order of the work) and one relocation
file for each family: `link_arm.vtra`, `link_riscv.vtra`, `link_aarch64.vtra`, `link_loongarch.vtra`, `link_x86.vtra`, `link_mips.vtra`, `link_powerpc.vtra`, `link_sparc.vtra`, `link_hexagon.vtra`, `link_msp430.vtra`, `link_avr.vtra`, `link_xtensa.vtra`, `link_m68k.vtra`. `--ld=mvc` selects it; every link prints `note[own_linker]`. Every other target is
refused by `--ld=mvc`.

| Point | As built |
| :--- | :--- |
| relocations | those of Section 5 row 1 and `MOVW_ABS_NC` (43), `MOVT_ABS` (44), `THM_MOVW_ABS_NC` (47), `THM_MOVT_ABS` (48), which `clang` writes for Armv7-M |
| weak references nothing defines | value 0; `THM_CALL` and `CALL` become no operations; relative words get the place; a jump to one is refused |
| image | one loaded segment for each output section; local (with the code and data marks) and global symbols; `--format=binary` writes the loaded bytes by load address, gaps zero |
| refused besides Section 3 | `--pic`, section garbage collection, `--format=efi` and `esp`, images without a script |
| `.ARM.exidx` | `clang` writes `SHT_ARM_EXIDX` (`0x70000001`) into C objects. Accepted on 32 bit Arm (`EM_ARM`): placed by the script if matched, auto-placed as `.ARM.exidx` (`SHF_ALLOC`, `SHT_ARM_EXIDX`) in the code region (or behind the last loaded section) if unmentioned, or dropped when matched under `/DISCARD/`. After `R_ARM_PREL31` / `R_ARM_NONE` relocation, its 8-byte entries are stably sorted in ascending order of resolved function address, recomputing each moved entry's `prel31` word0 (and word1 when word1 is a `prel31` offset into `.ARM.extab`, i.e., bit 31 = 0 and word1 != 1). Non-empty `.ARM.exidx` sections emit `SHT_ARM_EXIDX` (with `SHF_LINK_ORDER` and `sh_link` to the linked code section) and a `PT_ARM_EXIDX` (`0x70000001`, `PF_R`) program header; `__exidx_start` / `__exidx_end` from the script are preserved (and synthesized if referenced and undefined). Checked on 2026-12-06 by inspecting linked ELF32 images with `llvm-readelf-21 -h -l -S -u` (untested: nothing run on hardware or emulator; not yet compared with LLD) |
| other sections of C compilers | the scripts of the chips take `.sdata`, `.sbss` and `.srodata` with `.data`, `.bss` and `.rodata` |
| input | `STB_GNU_UNIQUE` is refused as an unknown binding |
| RISC-V | flags: compressed instructions and total store order are joined, all others have to agree. A low half finds its high half through the label's `R_RISCV_PCREL_HI20` entry. A weak reference that nothing defines is the address 0 and has to reach. Objects made with relaxation link, `R_RISCV_ALIGN` and `SET_ULEB128`/`SUB_ULEB128` are refused. The immediate fields of the instruction formats are taken from what the host's assembler writes, not from the psABI |

RISC-V, seen on 2026-12-05 (builds only): the test program linked for the RISC-V chips of `library/chips` and as a 64 bit image placed at
`0xffffffc000000000`; hand written entries of the branch, jump, upper and low immediate types read back with `llvm-objdump` at the intended
targets; C objects of the host's `clang` with debug information for both classes (`llvm-dwarfdump --verify` reported no errors); the Arm
images of seven chips stayed byte identical through the rewrite.

AArch64: little endian only. A weak reference that nothing defines is 0 in absolute types; a `CALL26` becomes no operation and a relative
data word gets its own place; `JUMP26`, the load, address and branch types and the page pair are refused for such a symbol (the document
leaves the jump unspecified, and a page address cannot give 0). Seen: a firmware image with hand written entries of the types above and a C
object with debug information, read with `llvm-objdump` and `llvm-dwarfdump`; nothing run.

LoongArch64: the processor flags (base ABI, ABI version) of all objects have to be equal. `CALL36` is applied as the two instructions are
defined in the reference manual: the upper part takes the offset rounded by `0x20000`, because the second instruction sign extends its
part; the table of the ABI document writes the bits without that rounding. A weak reference that nothing defines is the address 0 (the
document says nothing more) and has to reach. `ALIGN` and the ULEB128 types are refused. Seen: a firmware image with hand written entries,
a C object of the host's `clang` with debug information and the reset chip's image; nothing run.

x86: seen on 2026-12-05 (builds only) against the build host's GNU `ld`: the test program for `x86_64` and, with the same script, for 32 bit
x86 and the `pc-multiboot` chip, and a `x86_64` C object of the host's `gcc` with debug information and without mergeable sections: section
addresses and sizes, global symbol values and the bytes of `.text`, `.rodata` and `.data` were equal except for the filling of gaps in code.
That is one comparison on the host, not the test against LLD.

MIPS: little endian, not position independent. A high half takes its low addend from the first later `R_MIPS_LO16` entry of the same
symbol; a jump has to stay in the 256 MiB region of its delay slot. The mark of unreordered code is joined, other flags have to be equal.
The script of the PIC32 chips discards `.MIPS.abiflags` with `.reginfo` and `.pdr`; a script of the program's own has to do the same or
place them. Seen: a PIC32 image with hand written entries and a C object with debug information; nothing run.

MIPS, the global offset table: the processor supplement gives it to position independent objects, and every relocation type mvc's linker
accepts for MIPS is one that does not refer to it, so mvc's images have none. The first comparison on a runner (Section 8) differed in the
MIPS case alone: LLD has a `.got` in the same link, which moved `.bss` and with it every address of a zeroed variable. The script of the
MIPS chips now places LLD's table as `(NOLOAD)` behind the zeroed memory and refuses one larger than the two reserved entries (8 bytes).
The comparison accepts exactly that section (unloaded, 8 bytes) as the one LLD has and mvc does not. A MIPS script of the program's own that
is given to LLD needs the same line. Not yet compared again.

PowerPC and SPARC (most significant byte first): processor flags of all objects have to be equal; a weak reference that nothing defines is
the address 0 and has to reach. Seen: images of the `mpc860` and `gr712rc` descriptions (memories given on the command line) with hand
written entries, and C objects of the host's `clang` with debug information; nothing run.

Hexagon: the six bit fields of `R_HEX_16_X` and `R_HEX_6_PCREL_X` depend on the instruction and the ABI guide gives no bitmap for
them, so each is taken on the one instruction whose encoding was read (`Rd=#s16` and `Rd=add(pc,#u6)`); loads, stores and other
arithmetic on extended constants, as C compilers write them, are refused. Seen: an image with hand written entries and a C object with
debug information, its branch and address values read with the host's disassembler; nothing run.

MSP430, AVR, Xtensa and m68k (written 2026-12-06 using published LLVM/GNU ELF relocation definitions per owner approval; untested: nothing run on hardware or emulator and not yet compared with LLD):
- MSP430 (`EM_MSP430 = 105`, ELF32 little endian, `RELA`): `R_MSP430_32`, `10_PCREL`, `16`, `16_PCREL`, `16_BYTE`, `16_PCREL_BYTE`, `8`. Seen on `--chip=msp430g2553 --ld=mvc` with `llvm-readelf-21` and `llvm-objdump-21`.
- AVR (`EM_AVR = 83`, ELF32 little endian, `RELA`): architecture bits (`e_flags & 0x7f`) must agree across objects while `EF_AVR_LINKRELAX_PREPARED` (`0x80`) is intersected; `R_AVR_16` accepts the `0x800000` SRAM virtual address bias; `R_AVR_LO8_LDI_GS`/`HI8_LDI_GS` encode word addresses within the first 128 KiB (no stub/trampoline). Seen on `--chip=atmega328p --ld=mvc` with `llvm-readelf-21` and `llvm-objdump-21 --mcpu=avr5` (0 unknown instructions).
- Xtensa (`EM_XTENSA = 94`, ELF32 little endian, `RELA`): `R_XTENSA_32`, `32_PCREL`, `ASM_EXPAND`/`ASM_SIMPLIFY` ignored, and `R_XTENSA_SLOT0_OP` decoding 24-bit slot-0 instructions (`L32R`, `CALL0`–`CALL12`, `J`, `BRI12`, `BRI8`, `LOOP*`/`BF`/`BT`, and `RRI8` branches). Seen on `--chip=esp32 --ld=mvc` and bare `--target=xtensa -T ... --ld=mvc` with `llvm-readelf-21` and `llvm-objdump-21`.
- m68k (`EM_68K = 4`, ELF32 big endian, `RELA`): `R_68K_32`, `16`, `8`, `PC32`, `PC16`, `PC8`. Seen on `--target=m68k -T ... --ld=mvc` with `llvm-readelf-21` and `llvm-objdump-21`.

Seen on 2026-12-05 for Arm (builds only, nothing run on a processor): a small program linked for the Arm chips of `library/chips`, with the settings a
board has to give where a description asks; one link with a `clang` object with debug information (`llvm-dwarfdump --verify` accepted the
image); for one chip the flat image equalled `llvm-objcopy -O binary` of the linked ELF. That is not a comparison with another linker.
The tests of what is written are `tests/vdk/tools/mvc/run/own_linker.vtra` and the comparison of Section 8 (neither yet run).

## 8. The comparison with LLD

`tests/vdk/tools/mvc/link/own_linker_lld.vtra` (written, not yet run: the build host has no LLD) builds one unit, a hand written object
and a C object for each of Armv7-M, RV32, RV64, AArch64, LoongArch64, x86_64, 32 bit x86, MIPS, PowerPC and Hexagon twice, with
`--ld=mvc` and with LLD, and compares the entry, the loaded sections (names, addresses, sizes, bytes), the values of global and weak
symbols and three debug sections. The one accepted difference is the filling of gaps in code outside sized symbols. The program is itself
the linker of the second build: it starts LLD with `--no-relax -O0`. SPARC is not compared (LLD does not link 32 bit SPARC).

A target stays unverified until its case has passed. The folder `mvc/link` is not run by the ordinary test step, so the comparison needs a
job of its own (the coordinating session owns the workflows): an `ubuntu-latest` runner with the packages `clang` and `lld`; the install
root prepared and `mvc` bootstrapped as in `testing.yml`; then

```
dir="$VETRA_ROOT/tests/vdk/tools/mvc/link"
"$VETRA_ROOT/bin/mvc" build "$dir/own_linker_lld.vtra" -o "$RUNNER_TEMP/lld/program"
cd "$RUNNER_TEMP/lld"
VETRA_TEST_DIR="$dir" VETRA_LLD="$(command -v ld.lld)" VETRA_CLANG="$(command -v clang)" ./program
```

The program prints each difference with the name of its case and exits 1 when there is one. The installed LLD and `clang` have to know
the targets (those of the distribution's LLVM packages do for all ten).
