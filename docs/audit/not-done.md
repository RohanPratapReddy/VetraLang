# Not done (2026-12-13)

What the pbc assembler, linker and `mvc` pass of 2026-12-13 left open, and what it lost. Nothing of that pass is committed. The full test pass has not been run (the owner calls it). Pages: [compl.md](compl.md), [mvc.md](mvc.md), [pbc.md](pbc.md), [vbf-and-dcvbf.md](vbf-and-dcvbf.md).

## Lost with the removal of mvc's native output

| Item | State |
| :--- | :--- |
| `--exercised`, `--budget-seconds`, `--budget-memory`, `--budget-stack`, `--null-below` of `mvc build` | accepted, but the container does not carry them (`mvc/output/container.vtra` reads none of the `X_EXERCISED` or `X_BUDGET` words); the program gets the development checks runtime (145 KB against 9 KB for production) and prints no exercised report. Checked with one program. |
| `mvc run` and the instrumented run of `mvc nano-debug` | gone; `nano-debug` gives the static findings only |
| `vetra/vdk/tools/mvc_testing` (the framework that builds and runs test programs) | edited to call `pbc` after `mvc`; built to a 12.9 MB container whose assembly is 154 MB, and the lowering had not finished when stopped. Never run. |
| 35 self-driving run tests, 3 helper modules, `link/own_linker_lld.vtra`, 20 refusal cases | moved to `.dmp/.vbf/mvc_retired_tests` (not in git; the originals are in git history). No ledger of the names was written. |
| the CI job "mvc's linker compared with LLD" | switched off (`&& false`) in `.github/workflows/targets.yml`; the comparison has to be rewritten against `pbc build --ld=mvc` |

## Open

| Item | State |
| :--- | :--- |
| mvc's unit still holds the pbc back ends | `mvc/vpi.vtra` and `mvc/output/vpi.vtra` name them because `pbc/build_pbc.sh` builds `pbc` from mvc's unit, and because cx constants and helpers (`X_DEBUG`, `X_BARE`, `development_has_token`, ...) lie in `pbc/compile/machine/common`. Dropping the back ends from the facade stopped mvc compiling (unknown names in `system`, `bare`, `threads`, `debug` and `artifact`); those constants and helpers have to be split out first. |
| the bootstrap of compl from mvc | `mvc_cmd/stages.vtra` and installer stage 4 now need a `pbc` beside `mvc`; nothing in the installer builds one (`build_lowering.sh` needs compl). The byte identity of "mvc builds compl core, which rebuilds itself and equals the seed route" is not shown on the new route. |
| `mvc_cmd/vsh_min.vtra` | does not compile (`mc_resolve_path` unknown, line 521); it did not before the pass either |
| the refusal cases of mvc | 414 of 636 failed against the new mvc; 106 of them for the missing `$sync` tag that the runner never wrote, many for targets mvc already refused before the pass. Not separated from what the pass changed. |
| `.github` workflows | edited, parsed as YAML, never run |
| mvc and pbc containers are different forms | `pbc` (the compl back end) refuses an mvc container (`E11302`, "this VIR operation"); only `pbc` reads it. See [vbf-and-dcvbf.md](vbf-and-dcvbf.md). |

## compl, pbc and mvc

| Item | State |
| :--- | :--- |
| mvc's unit and the machine back ends | **done (2026-12-13)**: mvc's file lists no longer name the back ends. The 28 items that mvc's own files use (words of the build context, development checks, frame layout, flash and family tables) moved to `pbc/shared/machine_description/build_context.vtra`; `sha256` and `chip_description` are shared whole. The back ends are listed in `pbc/command/vpi.vtra` under the tag `native`; `build_pbc.sh` builds them with mvc's sources as one world whose colliding names get the prefix `native_`. mvc's program shrank (1.8 MB, built in 35 s instead of 3 min) and its container for the test program is byte for byte the same. |
| `pbc` keeps a second world | the native world (mvc's sources and the back ends that read mvc's intermediate form) is still renamed inside the pbc unit; merging it with the compl-side back ends (`compile/machine/*`) is a different job: the two read different intermediate forms |
| `pbc x.vbf` and mvc containers | **done**: a container with a target section (kind 24) is built as with `pbc build`; the compl-style target names (`x86_64-linux`) are accepted by the lowering |
| the translators (llvm, c, cpp, java, rust, go) | decided: they stay verbs of pbc in `pbc/translate` (one program, as the owner asked). They write a container, not machine code; if they are to leave pbc, they go to compl's tree as a second program, not into compl itself. |
| `build_front.sh` | edited (the pbc part skips what compl shares; the whole pbc replaces the front's `pbc`); not run |
| test layers of compl and the tests of mvc | not run after these changes; the chain, `pbc` on both container kinds, `emit-asm`, `assemble`, a translator, and `--ld=mvc` were run on one program each |

## Assembler and linker of pbc

| Item | State |
| :--- | :--- |
| XOP, APX and AMX instructions | not encoded |
| ARM32 relocations in `addr_patch/embedded.vtra` | not done |
| vsib index registers 16 and above | encoded, lightly tested |
| the default linker script | page-aligned sections from the usual base; only `x86_64` linked and ran (`t1`, same output as the system linker). The other ISAs link no program here. |
| the images of `--ld=mvc` | still marked by the linker as unverified against another linker |
| riscv compression | compared with clang for `rv64imac`, `rv64gc`, `rv32imac`, `rv32imafdc`, `rv32imafc`; Zcb, Zcmp and Zcmt forms are not compressed (Zca, Zcd and the single precision load and store of rv32 are) |
| `.p2align` fill | ISA nops in executable sections; `.balign` and `.align` with an explicit fill are as written |

## Not run

The whole of `tests/`, the CI workflows, the installer, `mvc_cmd`, `mvc_testing`, and any ISA but `x86_64` as a running program.

## Reference tables and the seed folders (2026-12-13)

| Item | State |
| :--- | :--- |
| the fallback hook in the back ends | **riscv32 floating point done** (see [pbc.md](pbc.md)); the other back ends have no "unsupported operation" path that a row could serve: powerpc refuses floating point by design, the 64 bit back ends have every operation, and the GPU back ends write their own text |
| tables for the other ISAs of `shared/machine_description` (arc, c2000, maxq, mcs51, pic10, pic16, pic18, pic24, pru, rx, sh4, stm8, tricore) | **facts only (2026-12-13)**, from the descriptors in `machine_description/isa_embedded.vtra` and from nothing else (`pbc/shared/reference/data/described.vtra`): word and pointer width, byte order, float level, comment and data directives, register names, and the twelve mnemonics the descriptor names; every row flagged unverified. **No instruction rows**: the descriptor has one mnemonic for signed and unsigned divide and one for logical and arithmetic shift right (`va_gen_ops`), so a row from it would convert wrongly, and no assembler on the machine can check one. Instruction rows follow when an assembler is available. hexagon and wasm32 now have instruction rows, assembled with clang (70 and 124 rows). A lowering that asks for an instruction of these targets gets "not found" and stops with an error |
| PTX and SPIR-V rows | unverified (no assembler). 166 PTX rows have every instruction name found in the PTX of LLVM's NVPTX back end, 65 SPIR-V rows have opcode and word count found in binaries of LLVM's SPIR-V back end (flag 16384); the operands are unchecked. The rows for mma of tf32, bf16 and int8, the derivatives and the subgroup operations are not in those programs |
| syscall numbers | Linux x86_64, x86_32, arm64, riscv64, riscv32: kernel headers; Linux arm32: golang.org/x/sys (also equals the libc crate). **FreeBSD, NetBSD, OpenBSD: now from the `sys/kern/syscalls.master` of each system** (current branch, 2026-12-13), checked by `tests/vdk/tools/pbc/reference/crosscheck_bsd.py` (86, 85 and 87 rows agree). macOS and Windows give function names (no stable numbers): macOS checked against the Darwin call list where the call exists, Windows against x/sys where it lists them; `SetFilePointerEx`, `QueryPerformanceCounter`, `WaitOnAddress` and `SystemFunction036` are not there (documented functions). The master files were fetched from the public source mirrors; a release of the system older than the current branch may number some calls differently |
| OpenBSD back end of pbc | **checked, correct**: `syscalls.master` of OpenBSD gives mmap 49, lseek 166, ftruncate 168, pread 169, pwrite 170 and pipe2 101, which are the numbers of `compile/machine/os/openbsd.vtra`. The earlier note that it looked wrong came from the x/sys tables, whose 197, 199, 201, 173 and 174 are the obsolete padded forms (`pad_mmap` and the like, marked OBSOL in the master); the table rows were regenerated from the master. fdatasync is not an OpenBSD call (the back end uses fsync, number 95) |
| rows that were run | only the x86_64 rows (natively) and the integer and float rows of the four language tables. No emulator ran the others (the owner said later) |
| `docs/cli/reference-tables.md` | written; update it with each new target |
| float policy of mvc and pbc | `mvc build --float=scalar` outside the user profile is accepted for riscv32 only, and only when the chip has the f or d extension (`riscv.isa`, or `--rv32-float`); every other target and profile is refused as before. `pbc` refuses floating point on riscv32 when the chip lacks the unit and always on powerpc. Kept as general rule pending the owner's decision on the redundancy work |
| routines (`common/routines.vtra`, `from_vbf/routines.vtra`) | built and tested on x86_64 (host); riscv32, arm64, riscv64 and powerpc are checked by the assembler only: see [../cli/pbc-routines.md](../cli/pbc-routines.md). Splits that need a temporary (float compare less or equal, negate, vector blocks) are written in the layer that makes the intermediate form; the table step exists on x86_64 (floating point, time counter), arm64 and riscv64 (floating point), riscv32 (floating point, time counter) and powerpc (time counter). **Open:** the translation does not call the soft float functions by itself: floating point on a core without a float unit needs a chip with one, or calls to `library/core/soft_float.vtra` written by the program (tested against hardware on x86_64, assembled for riscv32 and powerpc, not run there). Checked float to integer conversions and wide atomics (lock cell, interrupts masked on riscv32 and powerpc) are written and run on x86_64 only (assembled for the others); gather, scatter and masked block operations are split by the reader of the container, not by `from_vbf`. "Parallel" is a statement from the data the pieces read and write, and the back ends write one stream in order: nothing runs in parallel. Instruction rows of hexagon and wasm32 are checked by the assembler only, not run |

## What `compl` and `mvc` write (audited 2026-12-13)

- Both write nothing but the VBF container, or the container with its recovery sections (DCVBF, `--emit-dcvbf`), plus text reports of `compl` (`--bypass-report`, `--sync-report`). `mvc` has no assembly, object, link or run output: those options and the verbs `run`, `assemble`, `link` stop with an error that names pbc. The old assembler, linker and process-starting helpers of `mvc` (`output/artifact.vtra`, `run_program`) were dead code and are removed; the output of `mvc` is byte for byte the same.
- Both write header **major 2, minor 0**, 96 bytes, and a `DCVM` of **2.0**. That is the version the container reader of pbc accepts (it checks major 2 and does not read the minor).
- **Not the latest documented revisions.** `docs/platform/vbf` and `docs/platform/dcvbf` describe 2.1 (stream form), 2.2 (inode links), 2.3 (`GRAD`, `SEMH`), 2.4 (polyglot) and DCVBF 2.1 (`RSYM`, `RRNG`, `RTOK`, `RPAR`, per function emission), all marked DESIGN, and a v3 unified container draft in `.dmp/.vbf`. Neither compiler writes any of these, and the pbc reader implements none of them; raising the minor number alone would claim features that are not there.
- **`mvc` does not write the section set of the container document.** It writes private core kinds 21 (its intermediate code), 22, 23 and 24 (target), which the document keeps reserved ("kind 21 is claimed by a provisional compiler section"), instead of `TYPS`, `ENTY` and `FLOW`; its recovery form is a manifest with no recovery sections (`pbc --dcv-inspect` of it ends in the usage text). `compl` writes `META`, `IMPI`, `TYPS`, `CNST`, `DATA`, `ENTY` and `FLOW`, and the recovery sections 48 to 59.


## Correction (2026-12-14): the "dead" mvc helpers were shared with pbc

The commit that removed `run_program`, `run_tool`, `command_list`, `add_word`, `remove_file`, `remove_partial` and the `CF_*`, `FORMAT_*`, `OUTPUT_*`, `MODEL_*` constants from mvc was wrong to call them dead: `pbc/build_pbc.sh` builds pbc from mvc's unit, and the back ends of pbc (`compile/machine/common/artifact.vtra`, `shared/image/embedded`) use these definitions. The full pbc program no longer built from the seed chain (unknown name `add_word`). The two files are restored to their state before that commit; the help text and link message corrections stay. Moving these helpers into pbc is a task of its own (listed above with the other shared names).
