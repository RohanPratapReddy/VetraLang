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
