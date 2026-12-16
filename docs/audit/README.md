# Build audit (compl, mvc, pbc, VBF and DCVBF pages: 2026-12-13; the rest: 2026-12-03 to 2026-12-05)

Honest state of the `staging` branch, written for continuing the compile and fix work on a machine with more memory. Figures come from the builder reports (some are rough
name matches) and have not been recounted. **The libraries are not complete and most new library code has never been compiled.**

| Page | Content |
| :--- | :--- |
| [libraries.md](libraries.md) | `_base`, `stdlib`, `vndi`: what exists, what is missing |
| [engines-audit.md](engines-audit.md) | `vdk/tools/vetrac/engines`: what is real, partial, imitation or duplicate; removal table |
| [not-done.md](not-done.md) | what the pass of 2026-12-13 left open or lost (start here) |
| [compl.md](compl.md) | `compl`: options, build route, what was verified, switches and exemptions |
| [naming-enforcement.md](naming-enforcement.md) | how compl, mvc, pbc and vcmd enforce the naming rules, the codes E11112 to E11116 (2026-12-14) |
| [mvc.md](mvc.md) | `mvc` after it was cut to the VBF container only |
| [pbc.md](pbc.md) | `pbc` and `pbc`: the assembler, the linker, what was compared with LLVM |
| [vbf-and-dcvbf.md](vbf-and-dcvbf.md) | the container forms that exist, DCVBF, the mvc and compl split |
| [kernels.md](kernels.md) | the numeric and priority kernels: tags, move, state (2026-12-05) |
| [docs-and-data.md](docs-and-data.md) | design documents, ledger, math workbooks, work that is not in git |
| [syscall-common-operations.md](syscall-common-operations.md) | system calls that do the same job across Linux, the BSD family, macOS and Windows NT, with kernel neutral names |
| [library-plan.md](library-plan.md) | plan for all libraries: one operating system layer with Vetra above it, flush at exit, phases and decisions |
| [library-audit.md](library-audit.md) | one row per module of all libraries: kernel calls, buffers, repeated jobs, tests, design page gaps (a scan, 2026-12-04) |
| [structs-and-functions.md](structs-and-functions.md) | struct, function and class convention against `compl`: works, not accepted, wrong behaviour |
| [next-steps.md](next-steps.md) | ordered plan and open decisions |
| [notes/](notes/) | raw progress notes and the missing-name list, as written by the builders (dated snapshots) |

Scripts for the local run are in [`tools/local_compile/`](../../tools/local_compile/README.md).
