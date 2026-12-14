# VBF sections for machine programs

A container that mvc writes carries more than function bodies: the text of assembly blocks, the attributes and foreign names of symbols, and the description of the target. Three core sections hold them. They change what a program means, so none of them is optional: a reader that does not know a kind refuses the container.

| Kind | Name | Holds |
|------|------|-------|
| 1 | META | version, profile, width of the pointer, language, entry |
| 21 | VIRB | functions, string pool, data image, relocations |
| 22 | ASMB | the text of assembly blocks |
| 23 | SYMB | attributes of functions and data, names of other objects |
| 24 | TARG | the target: widths, byte order, isa, system, chip |

Kinds ascend in the section table. Numbers are unsigned LEB128 unless said otherwise. A string is a length, then that many bytes.

## META

The width of the pointer is any of 8, 16, 32 or 64. (META used to demand 64.) A back end reads the width of the target from TARG when there is one, and from META when there is not.

## ASMB, the text of assembly blocks

```
count
count x block:
    string isa          the isa the text is written for (as in TARG)
    byte   dialect      0 the assembler of the isa, 1 AT&T, 2 Intel
    uleb   flags        bit 0: registers are saved around the block
                        bit 1: the block leaves a value in the result register
                        bit 2: the block is a barrier (never moved, never removed)
    string text
```

A function body uses a block with the operation `VO_ASM` (61): `imm` is the index of the block, `b` the number of inputs, which stand in consecutive `VO_ARG` records just before it. The result is a 64-bit word: what the block leaves in the result register of the isa. A block that leaves nothing gives a temporary that nobody reads. Inputs are 64-bit integers or pointers. A back end puts them in the input registers of its isa; how many it can take is its own limit, and it refuses more by name.

The text goes into the output of the back end as it stands. A function that is all assembly (`naked`) holds only blocks.

## SYMB, attributes and names

```
count of functions
  per function: uleb index, uleb attributes, [section string], [uleb vector], [string name]
count of data
  per datum:    uleb offset in the data image, uleb attributes, uleb size, [section string], [uleb vector], [string name]
```

The optional fields follow the attributes in that order: the section name when `section` is set, the vector number when `interrupt` is set, the name outside when `extern` or `export` is set.

| Bit | Name | Meaning |
|-----|------|---------|
| 1 | naked | no prologue or epilogue: the body is assembly |
| 2 | interrupt | the function is entered by the hardware; saves and restores what it uses; leaves with the return of an interrupt |
| 4 | section | place in the named section |
| 8 | used | keep, even if nothing reaches it |
| 16 | weak | a weak symbol |
| 32 | win64 | the calling convention of x86_64 Windows |
| 64 | extern | no body here: the row stands for a function of another object, named by the string; its parameters are the parameters of the stub |
| 128 | export | visible to other objects under the given name |
| 256 | address | the function returns an address, which the convention of m68k keeps in an address register; a call of the function takes it from there |

A call through a pointer (`VO_CALLI`) carries its convention in `imm`: bit 1 win64, bit 2 an address result. A call by name takes both from the symbol of the callee.

A function with `extern` set has a stub body (it only returns) so that calls are checked like any other; a back end skips the body and uses the name.

## TARG, the target

```
uleb   word bits        8, 16, 32 or 64
uleb   pointer bits     8, 16, 24, 32 or 64
byte   byte order       0 little, 1 big
string isa              x86_64 arm64 riscv64 riscv32 powerpc x86 thumb avr msp430 mcs51 pic10 pic16 pic18 pic24 ... (the isas of pbc)
string system           linux freebsd netbsd openbsd macos windows none
string abi
string chip             a chip of the registry of pbc, or empty
string format           elf pe macho binary hex efi esp, or empty for the system's own
string entry symbol     empty: the entry of META
count, strings          features of the isa (m a c f d ...)
string startup text     empty: the back end writes it from the chip
string linker script    empty: the back end writes it from the chip
uleb   development      bit 0 the runtime of the development build is part of the program, bit 1 the record of exercised
                        functions (--exercised), bit 2 a production build
uleb   stack budget     bytes, 0 for the default of the back end (--budget-stack)
uleb   seconds budget   seconds, 0 for the default (--budget-seconds)
uleb   memory budget    bytes, 0 for the default (--budget-memory)
```

The last four fields are the development record. A container that ends after the linker script has none (all four are zero). pbc
reads them into the build context before it writes the program, so a build that asked for the record or for a budget writes the same
program from a container as it did when mvc wrote the program itself. `--null-below=` is checked by mvc while it reads the source and
needs no field.

## Faults

A container carries no handler for a fault. The operation `VO_TRAP` carries a kind, and pbc writes what happens: on a system it writes one line on descriptor 2 and leaves with status 101; on firmware with no system it halts. The kinds are 1 overflow, 2 division by zero, 3 no case matched, 4 unreachable, 5 index out of bounds, 6 store past reach, 7 shift out of range, 8 conversion out of range, 9 null pointer.

## Who writes and who reads

- mvc writes all five sections from its own intermediate form (`mvc/output/container.vtra`). What it cannot carry it refuses by name.
- pbc reads them (`pbc/compile/reader/native.vtra`), checks them, and lowers.
- compl writes none of the three. Its reader accepts the kinds (they are core kinds), and what it does not use it leaves alone.
