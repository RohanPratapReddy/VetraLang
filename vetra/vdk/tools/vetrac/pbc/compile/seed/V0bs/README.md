# V0bs: the first bootstrap stage

Stage 0 turns a VBF or DCVBF container into machine code with tools that are not written in Vetra, so that the first program written in Vetra can be built from
nothing but a container. There are three routes and each one ends in a program:

| Route | Container to | Then | Needs |
| :--- | :--- | :--- | :--- |
| assembly | assembly text with `pbc emit-asm` (the table of the chip in `pbc/shared/reference` when the chip has no emitter) | an assembler and a linker (`as`, `ld`; the assembler and linker of pbc itself when they exist) | any one of them |
| c | C text with `pbc emit-c` | a C compiler | `cc` |
| llvm | LLVM IR text (the table `llvm` in `pbc/shared/reference`) | `llc` or `clang` | LLVM |

The program that stage 0 builds is the stage-1 program in `../V1bs` (all of it written in Vetra). Stage 1 is then built again by itself and the two results are
compared byte for byte; they must be equal. The assembly seeds that were there before stay in `vetrac/seed` until this one is complete: they are the
redundancy for the case that a route here fails.

`route.sh <container> <route> <target> -o <program>` runs one route. It refuses a route whose tool is not found, and it never falls back to another route by itself:
the caller names the route.
